//! GPU-driven `RenderScene` contracts: camera projection matrices, draw items, frame budget, and
//! differential sync reports.

use verion_scene::{Camera, Transform};

/// Real-time frame budget target (default: 60 FPS = 16.67 ms).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FrameBudget {
    pub target_fps: f32,
}

/// Configuration for Aerion's decoupled spatiotemporal lighting stabilizer and upscaler (A3).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TemporalOptions {
    /// Enable motion-vector SVGF temporal reprojection + edge-avoiding À-Trous filtering.
    pub enabled: bool,
    /// Apply 16-sample Halton(2, 3) sub-pixel camera jitter (requires `enabled` for AA stability).
    pub jitter: bool,
    /// Maximum temporal accumulation history length in frames (`1.0 / max_history` sets min alpha).
    pub max_history: u32,
    /// Number of edge-avoiding À-Trous spatial wavelet iterations (`0..=3`, default `2`).
    pub atrous_iterations: u32,
    /// Internal lighting resolution scale in `[0.5, 1.0]` (`1.0` = native; `0.67` = 720p->1080p).
    /// V-Buffer, G-Buffer, Stylization and Outlines always execute at native output resolution.
    pub render_scale: f32,
}

impl Default for TemporalOptions {
    fn default() -> Self {
        Self {
            enabled: false,
            jitter: false,
            max_history: 16,
            atrous_iterations: 1,
            render_scale: 1.0,
        }
    }
}

impl TemporalOptions {
    /// Computes the internal lighting resolution `(lw, lh)` clamped to `[1, native]`.
    pub fn internal_size(self, width: u32, height: u32) -> (u32, u32) {
        let s = self.render_scale.clamp(0.5, 1.0);
        if (s - 1.0).abs() < 1e-3 {
            return (width.max(1), height.max(1));
        }
        let lw = ((width as f32 * s).round() as u32).clamp(1, width.max(1));
        let lh = ((height as f32 * s).round() as u32).clamp(1, height.max(1));
        (lw, lh)
    }
}

/// Configuration for Aerion's Lumen-like Hybrid Dynamic GI & Reflections (A4).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct GiOptions {
    /// Enable 1-ray/px Hybrid Diffuse GI (Screen-Space Trace + Hardware RayQuery + Spatial Hash Cache).
    pub enabled: bool,
    /// Attempt fast screen-space depth trace before Hardware RayQuery fallback.
    pub screen_space_trace: bool,
    /// Enable hybrid glossy/metallic specular reflection rays on smooth surfaces (`rough < 0.45` or metallic).
    pub specular_reflections: bool,
    /// Enable the world-space Spatial Hash Grid Radiance Cache for multi-bounce GI.
    pub hash_cache: bool,
    /// Base world-space cell size (meters) for the Spatial Hash Grid near the camera (auto-scaled with scene extent if `<= 0`).
    pub cell_size: f32,
    /// Indirect radiance firefly clamp (`0.0` = disabled, default `8.0`).
    pub max_radiance: f32,
    /// Temporal retention factor `[0.0, 0.98]` for the Spatial Hash Grid across frames (default `0.90`).
    pub cache_decay: f32,
}

impl Default for GiOptions {
    fn default() -> Self {
        Self {
            enabled: false,
            screen_space_trace: true,
            specular_reflections: true,
            hash_cache: true,
            cell_size: 0.0,
            max_radiance: 8.0,
            cache_decay: 0.90,
        }
    }
}

/// Low-discrepancy 16-sample Halton(2, 3) sub-pixel offset centered in `[-0.5, +0.5]` pixels.
pub fn halton_jitter(frame_index: u32) -> [f32; 2] {
    let n = (frame_index % 16) + 1;
    [halton(n, 2) - 0.5, halton(n, 3) - 0.5]
}

fn halton(mut index: u32, base: u32) -> f32 {
    let mut f = 1.0f32;
    let mut r = 0.0f32;
    let inv_b = 1.0 / (base as f32);
    while index > 0 {
        f *= inv_b;
        r += f * (index % base) as f32;
        index /= base;
    }
    r
}

impl Default for FrameBudget {
    fn default() -> Self {
        Self { target_fps: 60.0 }
    }
}

impl FrameBudget {
    pub fn max_frame_ms(self) -> f64 {
        1000.0 / f64::from(self.target_fps.max(1.0))
    }
}

/// One indexed mesh instance draw item (ready for both direct indexed draws in A1 and indirect
/// GPU-driven draws / frustum culling in A5).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DrawItem {
    pub instance_index: u32,
    pub mesh_index: u32,
    pub material_index: u32,
    pub vertex_offset: u32,
    pub index_offset: u32,
    pub index_count: u32,
    pub transform: Transform,
}

/// Counters returned by syncing a `verion_scene::Scene` into Aerion's GPU `RenderScene`.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct SceneSyncReport {
    pub meshes: usize,
    pub instances: usize,
    pub triangles: usize,
    pub blases_rebuilt: usize,
    pub tlas_rebuilt: bool,
    pub materials_updated: bool,
    pub bytes_uploaded: usize,
}

/// Column-major 4x4 matrices (`m[col][row]`) matching Metal/Vulkan NDC (`z in [0, 1]`, right-handed
/// camera looking along `-Z`, Y-up matching `verion-scene`).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CameraMatrices {
    pub view: [[f32; 4]; 4],
    pub proj: [[f32; 4]; 4],
    pub view_proj: [[f32; 4]; 4],
    pub eye: [f32; 3],
    pub near: f32,
    pub far: f32,
}

impl CameraMatrices {
    /// Builds right-handed view and `[0, 1]` Z-depth perspective matrices from a `verion_scene::Camera`.
    pub fn from_camera(cam: &Camera, width: u32, height: u32, near: f32, far: f32) -> Self {
        Self::from_camera_jittered(cam, width, height, near, far, [0.0, 0.0])
    }

    /// Builds view and projection matrices with sub-pixel jitter `jitter_px` in pixels (`[-0.5, 0.5]`).
    pub fn from_camera_jittered(
        cam: &Camera,
        width: u32,
        height: u32,
        near: f32,
        far: f32,
        jitter_px: [f32; 2],
    ) -> Self {
        let w = width.max(1) as f32;
        let h = height.max(1) as f32;
        let aspect = w / h;
        let view = invert_rigid_3x4(&cam.transform);
        let f = 1.0 / (0.5 * cam.vertical_fov).tan().max(1e-6);
        let range = (far - near).max(1e-6);
        // Jitter shifts projected NDC by (+2*jx/w, -2*jy/h) so screen pixels shift by (+jx, +jy).
        let j_ndc_x = 2.0 * jitter_px[0] / w;
        let j_ndc_y = -2.0 * jitter_px[1] / h;
        let proj = [
            [f / aspect, 0.0, 0.0, 0.0],
            [0.0, f, 0.0, 0.0],
            [
                cam.shift[0] - j_ndc_x,
                cam.shift[1] - j_ndc_y,
                -far / range,
                -1.0,
            ],
            [0.0, 0.0, -(far * near) / range, 0.0],
        ];
        let view_proj = mul4(proj, view);
        let eye = [
            cam.transform[0][3],
            cam.transform[1][3],
            cam.transform[2][3],
        ];
        Self {
            view,
            proj,
            view_proj,
            eye,
            near,
            far,
        }
    }

    /// Projects a world-space point into `(ndc_x, ndc_y, ndc_z)` (column-major `view_proj * [p, 1]`).
    pub fn project_ndc(&self, p: [f32; 3]) -> [f32; 3] {
        let m = &self.view_proj;
        let x = m[0][0] * p[0] + m[1][0] * p[1] + m[2][0] * p[2] + m[3][0];
        let y = m[0][1] * p[0] + m[1][1] * p[1] + m[2][1] * p[2] + m[3][1];
        let z = m[0][2] * p[0] + m[1][2] * p[1] + m[2][2] * p[2] + m[3][2];
        let w = m[0][3] * p[0] + m[1][3] * p[1] + m[2][3] * p[2] + m[3][3];
        let iw = 1.0 / w;
        [x * iw, y * iw, z * iw]
    }
}

/// Inverts a row-major 3x4 rigid camera-to-world transform into a column-major 4x4 world-to-camera matrix.
fn invert_rigid_3x4(c2w: &Transform) -> [[f32; 4]; 4] {
    let r = [
        [c2w[0][0], c2w[0][1], c2w[0][2]],
        [c2w[1][0], c2w[1][1], c2w[1][2]],
        [c2w[2][0], c2w[2][1], c2w[2][2]],
    ];
    let t = [c2w[0][3], c2w[1][3], c2w[2][3]];
    // Orthonormal inverse: R^T and -R^T * t.
    let tx = -(r[0][0] * t[0] + r[1][0] * t[1] + r[2][0] * t[2]);
    let ty = -(r[0][1] * t[0] + r[1][1] * t[1] + r[2][1] * t[2]);
    let tz = -(r[0][2] * t[0] + r[1][2] * t[1] + r[2][2] * t[2]);
    // Column-major: col c holds row 0..4 of column c.
    [
        [r[0][0], r[0][1], r[0][2], 0.0],
        [r[1][0], r[1][1], r[1][2], 0.0],
        [r[2][0], r[2][1], r[2][2], 0.0],
        [tx, ty, tz, 1.0],
    ]
}

fn mul4(a: [[f32; 4]; 4], b: [[f32; 4]; 4]) -> [[f32; 4]; 4] {
    let mut out = [[0.0f32; 4]; 4];
    for c in 0..4 {
        for r in 0..4 {
            out[c][r] =
                a[0][r] * b[c][0] + a[1][r] * b[c][1] + a[2][r] * b[c][2] + a[3][r] * b[c][3];
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn projects_near_and_far_planes_into_zero_to_one_ndc() {
        let mut cam = Camera::default();
        cam.transform[2][3] = 5.0; // camera at (0, 0, 5) looking down -Z
        let m = CameraMatrices::from_camera(&cam, 1920, 1080, 0.1, 100.0);
        let p_near = m.project_ndc([0.0, 0.0, 4.9]);
        let p_far = m.project_ndc([0.0, 0.0, -95.0]);
        assert!(p_near[0].abs() < 1e-5 && p_near[1].abs() < 1e-5);
        assert!(p_near[2].abs() < 1e-4, "near z={}", p_near[2]);
        assert!((p_far[2] - 1.0).abs() < 1e-4, "far z={}", p_far[2]);
    }

    #[test]
    fn halton_jitter_stays_centered_and_shifts_projected_pixel_consistently() {
        for f in 0..32 {
            let j = halton_jitter(f);
            assert!(j[0] >= -0.5 && j[0] <= 0.5, "jx={}", j[0]);
            assert!(j[1] >= -0.5 && j[1] <= 0.5, "jy={}", j[1]);
        }
        let mut cam = Camera::default();
        cam.transform[2][3] = 5.0;
        let (w, h) = (1920u32, 1080u32);
        let j = [0.25f32, -0.35f32];
        let m0 = CameraMatrices::from_camera(&cam, w, h, 0.1, 100.0);
        let mj = CameraMatrices::from_camera_jittered(&cam, w, h, 0.1, 100.0, j);
        let ndc0 = m0.project_ndc([0.3, -0.2, 1.0]);
        let ndcj = mj.project_ndc([0.3, -0.2, 1.0]);
        let px0 = [
            0.5 * (ndc0[0] + 1.0) * w as f32,
            0.5 * (1.0 - ndc0[1]) * h as f32,
        ];
        let pxj = [
            0.5 * (ndcj[0] + 1.0) * w as f32,
            0.5 * (1.0 - ndcj[1]) * h as f32,
        ];
        assert!((pxj[0] - px0[0] - j[0]).abs() < 1e-3);
        assert!((pxj[1] - px0[1] - j[1]).abs() < 1e-3);
    }
}
