//! GPU-driven `RenderScene` contracts: camera projection matrices, draw items, frame budget, and
//! differential sync reports.

use verion_scene::{Camera, Transform};

/// Real-time frame budget target (default: 60 FPS = 16.67 ms).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FrameBudget {
    pub target_fps: f32,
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
        let aspect = (width.max(1) as f32) / (height.max(1) as f32);
        let view = invert_rigid_3x4(&cam.transform);
        let f = 1.0 / (0.5 * cam.vertical_fov).tan().max(1e-6);
        let range = (far - near).max(1e-6);
        // Column-major perspective matrix mapping camera `-Z` in `[near, far]` to NDC `z in [0, 1]`
        // and applying lens shift `(shift[0], shift[1])` consistently with `gbuffer.slang`.
        let proj = [
            [f / aspect, 0.0, 0.0, 0.0],
            [0.0, f, 0.0, 0.0],
            [-cam.shift[0], -cam.shift[1], -far / range, -1.0],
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
}
