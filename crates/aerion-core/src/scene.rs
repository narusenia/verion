//! GPU-driven `RenderScene` contracts: camera projection matrices, draw items, frame budget, and
//! differential sync reports.

use verion_gpu::PostGrade;
use verion_scene::{Camera, Transform};

/// Per-frame rendering configuration shared by Metal and Vulkan Aerion renderers.
#[derive(Clone, Copy, Debug)]
pub struct RenderOptions {
    pub width: u32,
    pub height: u32,
    pub near: f32,
    pub far: f32,
    /// When true, populates the 89-float-per-pixel Verion `LightingAovs` buffer. Automatically
    /// enabled whenever `stylized` is true.
    pub write_lighting: bool,
    /// When true, runs Verion's GPU Stylization (`stylize.slang`) and PostProcess (`postprocess.slang`,
    /// including outlines and color grading) at native output resolution.
    pub stylized: bool,
    /// Color grading / bloom / chromatic aberration parameters used when `stylized` is true.
    pub grade: PostGrade,
    /// Decoupled spatiotemporal SVGF stabilization + internal-resolution upscaling settings (A3).
    pub temporal: TemporalOptions,
    /// Lumen-like Hybrid Dynamic GI & Reflections + Spatial Hash Grid Radiance Cache settings (A4).
    pub gi: GiOptions,
    /// Alias-table sample count for large emissive triangle tables (> 8 emitters) or target total
    /// samples across small emitter sets.
    pub area_light_samples: u32,
    /// Environment/sky ambient fill multiplier (`1.0` default; `0.0` disables sky/IBL ambient).
    pub env_diffuse_scale: f32,
    /// Enable GGX multiple-scattering energy compensation.
    pub multiscatter: bool,
    /// Enable GPU-driven frustum culling and Indirect Draw commands (A5).
    pub gpu_culling: bool,
    /// Enable previous-frame Hi-Z depth pyramid occlusion culling when `gpu_culling` is enabled (A5).
    pub hiz_culling: bool,
    /// Enable perceptual-luma FXAA 3.11 edge anti-aliasing in the postprocess pass.
    pub anti_aliasing: bool,
}

impl RenderOptions {
    pub fn new(width: u32, height: u32) -> Self {
        Self {
            width,
            height,
            near: 0.01,
            far: 1000.0,
            write_lighting: false,
            stylized: false,
            grade: PostGrade::default(),
            temporal: TemporalOptions::default(),
            gi: GiOptions::default(),
            area_light_samples: 2,
            env_diffuse_scale: 1.0,
            multiscatter: true,
            gpu_culling: true,
            hiz_culling: true,
            anti_aliasing: false,
        }
    }
}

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
            max_history: 32,
            atrous_iterations: 2,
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

/// Dynamic GI algorithm selection for Aerion.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub enum GiAlgorithm {
    /// A4 1-ray/px Screen-Space + Hardware RayQuery + Scalar Spatial Hash Grid + SVGF.
    #[default]
    HashSvgf,
    /// A7 Aerion RC: Adaptive Screen Probes + Cascade-Merged World Directional RC + SHaRC v2.
    RadianceCache,
}

/// Configuration for Aerion RC (A7, ADR-0030): Adaptive Screen Probes, Cascade-Merged World
/// Directional Radiance Cache, Guided Importance Sampling, and Rough-Specular Probe Cones.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RadianceCacheOptions {
    /// Base screen-probe tile spacing in pixels (`8` or `16`, default `16`).
    pub probe_spacing: u32,
    /// Enable adaptive `8x8` sub-tile probes on depth/normal discontinuities (default `true`).
    pub adaptive_probes: bool,
    /// Enable World-Space Directional Radiance Cache far-field cascade merge (default `true`).
    pub world_radiance_cache: bool,
    /// Max World RC probes traced per frame (default `1024`).
    pub world_probe_budget: u32,
    /// Enable BRDF × Radiance Cache guided importance sampling (default `true`).
    pub importance_sampling: bool,
    /// Enable medium-rough (`0.25..0.70`) specular cone gather from filtered Screen Probes (default `true`).
    pub probe_rough_specular: bool,
    /// Enable screen-space many-light ReSTIR-DI / MegaLights resampling (default `true`).
    pub restir_di: bool,
}

impl Default for RadianceCacheOptions {
    fn default() -> Self {
        Self {
            probe_spacing: 16,
            adaptive_probes: true,
            world_radiance_cache: true,
            world_probe_budget: 1024,
            importance_sampling: true,
            probe_rough_specular: true,
            restir_di: true,
        }
    }
}

/// Configuration for Aerion's Lumen-like Hybrid Dynamic GI & Reflections (A4 / A7).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct GiOptions {
    /// Enable Hybrid Dynamic GI.
    pub enabled: bool,
    /// Dynamic GI algorithm (`HashSvgf` A4 or `RadianceCache` A7 Aerion RC).
    pub algorithm: GiAlgorithm,
    /// Aerion RC (A7) tuning parameters (used when `algorithm == GiAlgorithm::RadianceCache`).
    pub rc: RadianceCacheOptions,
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
    /// Enable short-range Ground-Truth Ambient Occlusion (GTAO) + Jimenez multi-bounce AO + specular occlusion.
    pub ambient_occlusion: bool,
    /// World-space GTAO horizon search radius in meters (default `0.45`).
    pub ao_radius: f32,
    /// GTAO darkening intensity in `[0.0, 2.0]` (default `0.85`).
    pub ao_strength: f32,
}

impl Default for GiOptions {
    fn default() -> Self {
        Self {
            enabled: false,
            algorithm: GiAlgorithm::HashSvgf,
            rc: RadianceCacheOptions::default(),
            screen_space_trace: true,
            specular_reflections: true,
            hash_cache: true,
            cell_size: 0.0,
            max_radiance: 8.0,
            cache_decay: 0.90,
            ambient_occlusion: true,
            ao_radius: 0.45,
            ao_strength: 0.85,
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

/// World-space axis-aligned bounding box of one scene instance, padded to 32 bytes for GPU upload.
#[repr(C)]
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct InstanceBounds {
    pub min_xyz: [f32; 3],
    pub _pad0: f32,
    pub max_xyz: [f32; 3],
    pub _pad1: f32,
}

impl InstanceBounds {
    /// Computes the conservative world-space AABB of a local-space `[min, max]` box transformed by
    /// a row-major 3x4 affine `Transform`.
    pub fn from_local_aabb(local_min: [f32; 3], local_max: [f32; 3], xform: &Transform) -> Self {
        let mut wmin = [f32::INFINITY; 3];
        let mut wmax = [f32::NEG_INFINITY; 3];
        for i in 0..8 {
            let lx = if (i & 1) != 0 {
                local_max[0]
            } else {
                local_min[0]
            };
            let ly = if (i & 2) != 0 {
                local_max[1]
            } else {
                local_min[1]
            };
            let lz = if (i & 4) != 0 {
                local_max[2]
            } else {
                local_min[2]
            };
            for r in 0..3 {
                let v = xform[r][0] * lx + xform[r][1] * ly + xform[r][2] * lz + xform[r][3];
                wmin[r] = wmin[r].min(v);
                wmax[r] = wmax[r].max(v);
            }
        }
        Self {
            min_xyz: wmin,
            _pad0: 0.0,
            max_xyz: wmax,
            _pad1: 0.0,
        }
    }
}

/// GPU culling counters reported by the `cull_indirect` pass (A5).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct CullStats {
    pub total_instances: u32,
    pub visible_instances: u32,
    pub frustum_culled: u32,
    pub hiz_culled: u32,
}

/// Configuration for Aerion's Frame-Budget Adaptive Quality Scheduler (A5).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct AdaptiveQualityOptions {
    pub enabled: bool,
    pub target_fps: f32,
    pub min_render_scale: f32,
    pub max_render_scale: f32,
    pub allow_atrous_scaling: bool,
}

impl Default for AdaptiveQualityOptions {
    fn default() -> Self {
        Self {
            enabled: false,
            target_fps: 60.0,
            min_render_scale: 0.5,
            max_render_scale: 1.0,
            allow_atrous_scaling: true,
        }
    }
}

/// Smooth EMA + hysteresis scheduler that adjusts Aerion's internal lighting `render_scale` and
/// optional A-Trous pass count to hold the target frame budget without frame-to-frame oscillation.
#[derive(Clone, Debug)]
pub struct AdaptiveQualityScheduler {
    ema_gpu_ms: f64,
    cooldown: u32,
    current_scale: f32,
    current_atrous: u32,
    base_atrous: u32,
}

impl Default for AdaptiveQualityScheduler {
    fn default() -> Self {
        Self::new(1.0, 1)
    }
}

impl AdaptiveQualityScheduler {
    pub fn new(initial_scale: f32, base_atrous: u32) -> Self {
        Self {
            ema_gpu_ms: 0.0,
            cooldown: 0,
            current_scale: initial_scale.clamp(0.5, 1.0),
            current_atrous: base_atrous,
            base_atrous,
        }
    }

    pub fn ema_gpu_ms(&self) -> f64 {
        self.ema_gpu_ms
    }

    pub fn current_scale(&self) -> f32 {
        self.current_scale
    }

    pub fn current_atrous(&self) -> u32 {
        self.current_atrous
    }

    /// Feeds the measured GPU frame time (`gpu_ms`) and updates `temporal` when enabled.
    /// Returns `true` if `temporal` changed (caller should note internal resolution changes).
    pub fn record_and_adjust(
        &mut self,
        gpu_ms: f64,
        opts: AdaptiveQualityOptions,
        temporal: &mut TemporalOptions,
    ) -> bool {
        if !gpu_ms.is_finite() || gpu_ms <= 0.0 {
            return false;
        }
        self.ema_gpu_ms = if self.ema_gpu_ms <= 0.0 {
            gpu_ms
        } else {
            self.ema_gpu_ms * 0.75 + gpu_ms * 0.25
        };
        if !opts.enabled {
            return false;
        }
        let budget_ms = FrameBudget {
            target_fps: opts.target_fps,
        }
        .max_frame_ms();
        let min_s = opts.min_render_scale.clamp(0.5, 1.0);
        let max_s = opts.max_render_scale.clamp(min_s, 1.0);
        self.current_scale = temporal.render_scale.clamp(min_s, max_s);

        if self.cooldown > 0 {
            self.cooldown -= 1;
            return false;
        }

        let mut changed = false;
        if self.ema_gpu_ms > budget_ms * 1.06 {
            // Over budget: step internal lighting scale down first, then reduce A-Trous passes.
            let next_scale = ((self.current_scale - 0.08).max(min_s) * 100.0).round() / 100.0;
            if (next_scale - self.current_scale).abs() > 1e-3 {
                self.current_scale = next_scale;
                temporal.render_scale = next_scale;
                changed = true;
            } else if opts.allow_atrous_scaling && temporal.atrous_iterations > 0 {
                temporal.atrous_iterations -= 1;
                self.current_atrous = temporal.atrous_iterations;
                changed = true;
            }
            if changed {
                self.cooldown = 4;
            }
        } else if self.ema_gpu_ms < budget_ms * 0.78 {
            // Generous headroom: restore A-Trous passes first, then step lighting scale up.
            if opts.allow_atrous_scaling && temporal.atrous_iterations < self.base_atrous {
                temporal.atrous_iterations += 1;
                self.current_atrous = temporal.atrous_iterations;
                changed = true;
            } else {
                let next_scale = ((self.current_scale + 0.05).min(max_s) * 100.0).round() / 100.0;
                if (next_scale - self.current_scale).abs() > 1e-3 {
                    self.current_scale = next_scale;
                    temporal.render_scale = next_scale;
                    changed = true;
                }
            }
            if changed {
                self.cooldown = 8;
            }
        }
        changed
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
        let pixel_aspect = if cam.pixel_aspect.is_finite() && cam.pixel_aspect > 0.0 {
            cam.pixel_aspect
        } else {
            1.0
        };
        let aspect = (w / h) * pixel_aspect;
        let eff_near = if cam.clip_near > 0.0 {
            cam.clip_near
        } else {
            near
        };
        let eff_far = if cam.clip_far > eff_near {
            cam.clip_far
        } else {
            far.max(eff_near + 1e-3)
        };
        let view = invert_rigid_3x4(&cam.transform);
        let range = (eff_far - eff_near).max(1e-6);
        // Jitter shifts projected NDC by (+2*jx/w, -2*jy/h) so screen pixels shift by (+jx, +jy).
        let j_ndc_x = 2.0 * jitter_px[0] / w;
        let j_ndc_y = -2.0 * jitter_px[1] / h;
        let proj = if cam.orthographic {
            let half_h = (0.5 * cam.ortho_scale).max(1e-5);
            let half_w = half_h * aspect;
            [
                [1.0 / half_w, 0.0, 0.0, 0.0],
                [0.0, 1.0 / half_h, 0.0, 0.0],
                [0.0, 0.0, -1.0 / range, 0.0],
                [
                    -cam.shift[0] + j_ndc_x,
                    -cam.shift[1] + j_ndc_y,
                    -eff_near / range,
                    1.0,
                ],
            ]
        } else {
            let f = 1.0 / (0.5 * cam.vertical_fov).tan().max(1e-6);
            [
                [f / aspect, 0.0, 0.0, 0.0],
                [0.0, f, 0.0, 0.0],
                [
                    cam.shift[0] - j_ndc_x,
                    cam.shift[1] - j_ndc_y,
                    -eff_far / range,
                    -1.0,
                ],
                [0.0, 0.0, -(eff_far * eff_near) / range, 0.0],
            ]
        };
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
            near: eff_near,
            far: eff_far,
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

    /// Extracts the 6 inward-pointing normalized view-frustum planes `(a, b, c, d)` (`a*x+b*y+c*z+d >= 0`
    /// inside) from column-major `view_proj` for Metal/Vulkan `[0, 1]` Z NDC (Gribb-Hartmann).
    pub fn frustum_planes(&self) -> [[f32; 4]; 6] {
        let m = &self.view_proj;
        let row = |r: usize| [m[0][r], m[1][r], m[2][r], m[3][r]];
        let r0 = row(0);
        let r1 = row(1);
        let r2 = row(2);
        let r3 = row(3);
        let add = |a: [f32; 4], b: [f32; 4]| [a[0] + b[0], a[1] + b[1], a[2] + b[2], a[3] + b[3]];
        let sub = |a: [f32; 4], b: [f32; 4]| [a[0] - b[0], a[1] - b[1], a[2] - b[2], a[3] - b[3]];
        let norm = |p: [f32; 4]| {
            let len = (p[0] * p[0] + p[1] * p[1] + p[2] * p[2]).sqrt().max(1e-8);
            [p[0] / len, p[1] / len, p[2] / len, p[3] / len]
        };
        [
            norm(add(r3, r0)), // left:   x >= -w
            norm(sub(r3, r0)), // right:  x <=  w
            norm(add(r3, r1)), // bottom: y >= -w
            norm(sub(r3, r1)), // top:    y <=  w
            norm(r2),          // near:   z >=  0  (Metal/Vulkan [0, 1] depth)
            norm(sub(r3, r2)), // far:    z <=  w
        ]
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

    #[test]
    fn frustum_planes_accept_visible_points_and_reject_outside_points() {
        let mut cam = Camera::default();
        cam.transform[2][3] = 5.0; // eye at (0, 0, 5) looking down -Z
        let m = CameraMatrices::from_camera(&cam, 1920, 1080, 0.1, 100.0);
        let planes = m.frustum_planes();
        let inside = |p: [f32; 3]| {
            planes
                .iter()
                .all(|pl| pl[0] * p[0] + pl[1] * p[1] + pl[2] * p[2] + pl[3] >= 0.0)
        };
        assert!(inside([0.0, 0.0, 0.0]));
        assert!(inside([0.5, -0.5, -10.0]));
        assert!(!inside([0.0, 0.0, 6.0])); // behind camera
        assert!(!inside([0.0, 0.0, -100.0])); // beyond far plane
        assert!(!inside([50.0, 0.0, 0.0])); // far right of frustum
    }

    #[test]
    fn adaptive_quality_scheduler_scales_down_over_budget_and_recovers() {
        let mut sched = AdaptiveQualityScheduler::new(1.0, 2);
        let opts = AdaptiveQualityOptions {
            enabled: true,
            target_fps: 60.0,
            min_render_scale: 0.5,
            max_render_scale: 1.0,
            allow_atrous_scaling: true,
        };
        let mut temp = TemporalOptions {
            enabled: true,
            atrous_iterations: 2,
            render_scale: 1.0,
            ..TemporalOptions::default()
        };
        // Simulate sustained overload (25 ms > 16.67 ms budget)
        for _ in 0..40 {
            sched.record_and_adjust(25.0, opts, &mut temp);
        }
        assert!(temp.render_scale < 0.7, "scale={}", temp.render_scale);
        // Simulate generous headroom (6 ms < 16.67 ms * 0.78)
        for _ in 0..120 {
            sched.record_and_adjust(6.0, opts, &mut temp);
        }
        assert!(
            temp.render_scale > 0.9,
            "recovered scale={}",
            temp.render_scale
        );
        assert_eq!(temp.atrous_iterations, 2);
    }
}
