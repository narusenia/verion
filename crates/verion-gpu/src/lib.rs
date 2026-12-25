//! The contract every GPU backend implements (REQ-GPU-003), and the plain data types that cross
//! it. No GPU API here: the backends (`verion-gpu-metal`, later `verion-gpu-vulkan`) depend on this
//! crate, and the CLI and the viewer pick one per platform and use it only through these traits.

pub mod guiding;
pub mod light_tree;
pub mod pack;
pub mod readback;
pub mod stylize;
pub mod vcm;
pub mod volume;
pub mod wavefront;

pub use stylize::PostGrade;
pub use vcm::VcmConfig;
use verion_scene::{Camera, Changes, LIGHT_SLOTS, Scene};

/// A ray-tracing path tracer on one GPU API.
pub trait RayTracingBackend: Sized {
    /// The device and queue, shared by renderers made from it.
    type Context;
    type Accumulation: Accumulation;
    type Error: std::error::Error + 'static;

    /// Opens the default device; fails when it has no hardware ray tracing.
    fn context() -> Result<Self::Context, Self::Error>;
    fn memory(ctx: &Self::Context) -> MemoryUsage;
    /// Uploads the scene and builds its acceleration structures.
    fn new(ctx: &Self::Context, scene: &Scene) -> Result<Self, Self::Error>;

    /// Applies the scene edits in `changes` (from `Scene::take_changes`) without rebuilding what
    /// they leave alone (REQ-ACC-003; the reuse table is on `pack::UpdatePlan`). Start a new
    /// accumulation afterwards: samples from before the edit no longer match the scene.
    fn update(&mut self, scene: &Scene, changes: &Changes) -> Result<UpdateReport, Self::Error>;
    /// Replaces the camera without rebuilding the acceleration structures. Start a new
    /// accumulation afterwards; samples gathered from the old camera no longer match.
    fn set_camera(&mut self, cam: &Camera);
    /// Multiple-scattering energy compensation for rough GGX lobes (on by default).
    fn set_multiscatter(&mut self, on: bool);
    /// Path bounce depth, Russian roulette start depth, and indirect radiance clamp.
    fn set_path_config(&mut self, _config: PathConfig) {}
    /// Enables unbiased online spatial-hash path guiding (defensive 50/50 BSDF + Guiding MIS).
    fn set_guiding(&mut self, _on: bool) {}
    /// Configuration for `Integrator::Vcm` (ADR-0031).
    fn set_vcm_config(&mut self, _config: VcmConfig) {}
    /// Pixel crop region `[origin_x, origin_y]` within full frame `[full_width, full_height]`.
    /// When `full_size` is `[0, 0]`, the accumulation size itself is the full frame.
    fn set_region(&mut self, _origin: [u32; 2], _full_size: [u32; 2]) {}
    fn set_integrator(&mut self, integrator: Integrator);
    fn integrator(&self) -> Integrator;
    /// Wavefront only: time the extend and shade stages apart (`Accumulation::stage_seconds`).
    fn set_stage_timing(&mut self, on: bool);
    /// Per-pixel adaptive sampling for accumulations started afterwards (REQ-ACC-007).
    fn set_adaptive(&mut self, adaptive: Option<Adaptive>);
    /// ReSTIR DI for accumulations started afterwards (REQ-ACC-002). `None` is the unbiased path
    /// tracer; Reference renders must leave it off.
    fn set_restir(&mut self, restir: Option<Restir>);
    /// Offsets the random streams of accumulations started afterwards (0 by default), so two renders of one
    /// scene are independent. The image's expectation does not change; evaluations take the spread over seeds.
    fn set_seed(&mut self, seed: u32);
    /// The neural radiance cache for accumulations started afterwards (REQ-ACC-004). `None` is the plain path
    /// tracer; it excludes ReSTIR, and Reference renders must leave it off (the cache is biased).
    fn set_nrc(&mut self, nrc: Option<NrcSettings>) -> Result<(), Self::Error>;

    /// An empty running sum; `lighting` adds the per-pixel buffers of the lighting split.
    fn new_accumulation(
        &self,
        width: u32,
        height: u32,
        lighting: bool,
    ) -> Result<Self::Accumulation, Self::Error>;
    /// Traces `samples` more paths per pixel into `acc` (at most, under adaptive sampling) and
    /// waits for the GPU.
    fn accumulate(&self, acc: &mut Self::Accumulation, samples: u32) -> Result<(), Self::Error>;

    /// World-space normal of the first hit per pixel, row-major from the top-left; misses are zero.
    fn render_normals(&self, width: u32, height: u32) -> Result<Vec<[f32; 3]>, Self::Error>;
    /// Albedo, depth and ids of the first hit through each pixel centre.
    fn render_aovs(&self, width: u32, height: u32) -> Result<Aovs, Self::Error>;
    /// Normals and primary-hit AOVs together in one pass.
    fn render_gbuffer(
        &self,
        width: u32,
        height: u32,
    ) -> Result<(Vec<[f32; 3]>, Aovs), Self::Error> {
        Ok((
            self.render_normals(width, height)?,
            self.render_aovs(width, height)?,
        ))
    }
    /// Ensures GPU-side primary-hit buffers are cached on `acc` and returns their host copies.
    fn ensure_gbuffer(
        &self,
        acc: &mut Self::Accumulation,
    ) -> Result<(Vec<[f32; 3]>, Aovs), Self::Error>;
    /// Runs the Stylization and PostProcess passes on the GPU directly from `acc`'s lighting AOVs
    /// and cached G-Buffer, reading back only the final beauty image.
    fn render_stylized(
        &self,
        acc: &mut Self::Accumulation,
        scene: &Scene,
        grade: &PostGrade,
    ) -> Result<Vec<[f32; 3]>, Self::Error>;
    /// Reprojects ReSTIR DI/GI reservoirs from `prev` into a fresh accumulation `cur` using the
    /// current frame's Motion Vector G-Buffer (M8 item 5). No-op when ReSTIR is off, Motion Blur
    /// or DoF is active, sizes differ, or `cur` already has samples.
    fn reproject_restir(
        &self,
        _prev: &Self::Accumulation,
        _cur: &mut Self::Accumulation,
    ) -> Result<(), Self::Error> {
        Ok(())
    }
}

/// The neural radiance cache (M7, REQ-ACC-004): the second vertex of a diffuse path asks a small network for the
/// light that reaches it after more scattering instead of tracing on. The network trains while the image
/// accumulates, from short paths of its own, so the first samples are rough; the result is biased and non-physical.
/// Surfaces that are not purely diffuse (metal, glass, coat, sheen) and every path whose first bounce is not
/// diffuse keep the physical path tracer.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct NrcSettings {
    /// Training paths per step.
    pub batch: u32,
    /// Training steps before the first sample (counted in the training time).
    pub warmup_steps: u32,
    /// Training steps per sample per pixel.
    pub steps_per_spp: u32,
    /// A tile of the image goes back to the physical path tracer when the cache's mean there differs from a physical
    /// estimate by more than this fraction of it. Infinite turns the check off (and its cost).
    pub trust: f32,
}

impl Default for NrcSettings {
    fn default() -> Self {
        Self {
            batch: 16384,
            warmup_steps: 128,
            steps_per_spp: 1,
            trust: 0.5,
        }
    }
}

/// Floats of ReSTIR reservoir data per pixel (two frames and the scratch of the current one).
pub const RESTIR_FLOATS_PER_PIXEL: usize = 80;

/// What one `update` redid.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct UpdateReport {
    /// Bottom-level structures built (every mesh after a geometry change).
    pub blases_built: usize,
    pub tlas_built: bool,
    /// Bytes written to GPU tables.
    pub bytes_uploaded: usize,
}

/// Running radiance sums of one image, read back as means.
pub trait Accumulation {
    /// Samples per pixel so far (the most any pixel took, under adaptive sampling).
    fn samples(&self) -> u32;
    /// GPU execution time of all `accumulate` calls so far.
    fn gpu_seconds(&self) -> f64;
    /// GPU seconds of the wavefront's extend and shade stages, when stage timing was on.
    fn stage_seconds(&self) -> Option<[f64; 2]>;
    /// GPU memory of the wavefront queues and path state (0 until a wavefront `accumulate`).
    fn wavefront_bytes(&self) -> usize;
    /// GPU memory of the ReSTIR reservoirs (0 when ReSTIR is off).
    fn restir_bytes(&self) -> usize;
    /// GPU seconds spent training the neural radiance cache so far (0 when it is off).
    fn train_seconds(&self) -> f64;
    /// GPU memory of the neural radiance cache and its training state (0 when it is off).
    fn nrc_bytes(&self) -> usize;
    /// Mean radiance per pixel, row-major from the top-left. All zero before the first sample.
    fn mean(&self) -> Vec<[f32; 3]>;
    /// Mean lighting split, or `None` unless made with `lighting`.
    fn lighting(&self) -> Option<LightingAovs>;
    /// Samples each pixel took, row-major from the top-left; `None` unless adaptive sampling ran.
    fn sample_counts(&self) -> Option<Vec<u32>>;
    /// Pixels the next sample would trace: all of them unless adaptive sampling stopped some.
    fn active_pixels(&self) -> usize;
}

/// Which form of the path tracer `RayTracingBackend::accumulate` runs.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Integrator {
    /// One thread runs a whole path.
    #[default]
    Megakernel,
    /// One kernel per stage and bounce, with path queues in between (REQ-GPU-005).
    Wavefront,
    /// Bidirectional Vertex Connection and Merging + Hero Wavelength spectral transport (ADR-0031).
    Vcm,
}

/// Per-pixel adaptive sampling (REQ-ACC-007): a pixel stops taking samples once it has `min_spp`
/// and the standard error of its luminance mean is at most `threshold` times the mean (with a
/// floor of 0.05 for dark pixels). Stopping on the pixel's own estimate biases it slightly, so
/// the result is non-physical. Works with both integrators.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Adaptive {
    pub threshold: f32,
    pub min_spp: u32,
}

impl Default for Adaptive {
    fn default() -> Self {
        Self {
            threshold: 0.02,
            min_spp: 16,
        }
    }
}

/// ReSTIR settings (REQ-ACC-002, ADR-0016). DI: the first hit's emissive-triangle light sample comes
/// from reservoirs that reuse the previous frame's samples of the pixel and its neighbours. GI: the
/// first bounce's indirect light is reused the same way (a second-hit point and its radiance,
/// reconnected to the new shading point). The reuse is biased, so the image is non-physical.
/// Surfaces that are sharp, transmissive or seen through a lens use plain sampling instead, and GI
/// is skipped when the lighting split is on (Stylized).
/// Path tracing bounce & variance controls.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PathConfig {
    /// Maximum path depth (`1..=32`, default `8`).
    pub max_depth: u32,
    /// Bounce depth where Russian roulette begins (default `2`).
    pub rr_start_depth: u32,
    /// Indirect (`depth >= 1`) sample radiance clamp to suppress fireflies; `0.0` disables clamping.
    /// Non-zero values bias the image, so Reference mode rejects them.
    pub indirect_clamp: f32,
}

impl Default for PathConfig {
    fn default() -> Self {
        Self {
            max_depth: pack::MAX_DEPTH,
            rr_start_depth: 2,
            indirect_clamp: 0.0,
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Restir {
    pub di: bool,
    pub gi: bool,
    /// DI: light samples drawn per pixel and frame before the reuse.
    pub candidates: u32,
    /// Most samples a reused reservoir (DI or GI) counts for; a larger cap reuses more but follows change slower.
    pub history: u32,
    /// Spatial reuse search radius in pixels (default `6`).
    pub spatial_radius: u32,
    /// Number of spatial neighbour pixels resampled per frame (default `2`).
    pub spatial_samples: u32,
}

impl Default for Restir {
    fn default() -> Self {
        Self {
            di: true,
            gi: false,
            candidates: 4,
            history: 4,
            spatial_radius: 6,
            spatial_samples: 2,
        }
    }
}

impl Adaptive {
    /// Whether a pixel with `n` samples, luminance sum `s` and square sum `s2` takes more samples.
    /// Mirrors `pixelActive` in `shaders/include/pt_core.slang`.
    pub fn active(&self, n: f32, s: f32, s2: f32) -> bool {
        if self.threshold <= 0.0 || n < self.min_spp as f32 {
            return true;
        }
        let mean = s / n;
        let var = (s2 / n - mean * mean).max(0.0) * n / (n - 1.0);
        (var / n).sqrt() > self.threshold * mean.max(0.05)
    }
}

/// Primary-ray AOVs, row-major from the top-left. Misses are zero in every field.
pub struct Aovs {
    /// Base color factor times the base color texture at the hit.
    pub albedo: Vec<[f32; 3]>,
    /// Distance along the camera's forward axis (not along the ray).
    pub depth: Vec<f32>,
    /// Instance index plus one.
    pub object_id: Vec<u32>,
    /// Material index plus one.
    pub material_id: Vec<u32>,
    /// Fraction of 16 stratified rays through the pixel that hit the scene (anti-aliased alpha).
    pub coverage: Vec<f32>,
    /// Screen-space motion vector `(prev_x - cur_x, prev_y - cur_y)` in pixels; zero when there is
    /// no previous frame or the hit projects behind the previous camera.
    pub motion: Vec<[f32; 2]>,
    /// Primary-hit UV coordinates (zero on misses or untextured meshes).
    pub uv: Vec<[f32; 2]>,
    /// Interpolated per-vertex Face SDF scalar (`-1.0` on misses or meshes without `face_sdf`).
    pub face_sdf: Vec<f32>,
    /// Primary-hit world-space unit strand tangent (UV `+V` orthogonalized to normal; zero on miss).
    pub tangent: Vec<[f32; 3]>,
}

/// First-hit lighting split (REQ-STY-006), mean per pixel, row-major from the top-left. Radiance
/// parts sum to the beauty image; indirect light is filed under the lobe taken at the first bounce.
/// Rays that miss the scene file the sky as `emission`.
#[derive(Clone)]
pub struct LightingAovs {
    pub direct_diffuse: Vec<[f32; 3]>,
    pub indirect_diffuse: Vec<[f32; 3]>,
    pub specular: Vec<[f32; 3]>,
    pub transmission: Vec<[f32; 3]>,
    pub emission: Vec<[f32; 3]>,
    /// Share of the direct light that is not shadowed, 0 to 1 (1 where no light reaches the point).
    pub visibility: Vec<f32>,
    /// Per light slot: the light's diffuse contribution without cos and without shadowing (`u`).
    /// The physical direct diffuse is `u * light_response`, summed over slots (see `LIGHT_SLOTS`).
    pub light_u: Vec<[[f32; 3]; LIGHT_SLOTS]>,
    /// Per light slot: cos(N, L) times visibility, averaged weighted by the light's contribution.
    /// 0 where the slot's light never reaches the pixel.
    pub light_response: Vec<[f32; LIGHT_SLOTS]>,
    /// Per light slot: the light's specular contribution without cos and without shadowing (`s`),
    /// the specular counterpart of `light_u`.
    pub light_s: Vec<[[f32; 3]; LIGHT_SLOTS]>,
    /// Per light slot: unit vector from the point toward the light, averaged weighted by the light's
    /// diffuse plus specular contribution. Zero where the slot's light never reaches the pixel; for a
    /// slot that pools several lights it is the mean direction, so it shortens (and is only
    /// approximate) when they disagree.
    pub light_dir: Vec<[[f32; 3]; LIGHT_SLOTS]>,
    /// Per light slot: share of the slot's contribution that is not shadowed, 0 to 1 (0 where the
    /// slot's light never reaches the pixel). The visibility that goes with `light_s`.
    pub light_lit: Vec<[f32; LIGHT_SLOTS]>,
    /// Per-light-group radiance AOVs (`0..8`) for compositing light relighting.
    pub light_groups: [Vec<[f32; 3]>; readback::LIGHT_GROUP_COUNT],
}

impl LightingAovs {
    /// Calls `f` on every non-zero radiance plane (the non-zero parts among the five, then
    /// `light_u` and `light_s` per used slot), writing back what it leaves, e.g. a denoiser.
    /// Zero planes stay zero without invoking `f`.
    pub fn for_each_radiance<E>(
        &mut self,
        mut f: impl FnMut(&mut [[f32; 3]]) -> Result<(), E>,
    ) -> Result<(), E> {
        self.denoise_radiance(|planes| {
            for p in planes {
                f(p)?;
            }
            Ok(())
        })
    }

    /// Calls `f` once with all non-zero radiance planes together, so a denoiser can reuse its
    /// filter and auxiliary buffers across them.
    pub fn denoise_radiance<E>(
        &mut self,
        f: impl FnOnce(&mut [&mut [[f32; 3]]]) -> Result<(), E>,
    ) -> Result<(), E> {
        let mut slot_planes: Vec<(bool, usize, Vec<[f32; 3]>)> = Vec::new();
        for (is_spec, slots) in [(false, &self.light_u), (true, &self.light_s)] {
            for k in 0..LIGHT_SLOTS {
                let plane: Vec<[f32; 3]> = slots.iter().map(|s| s[k]).collect();
                if plane.iter().any(|p| *p != [0.0; 3]) {
                    slot_planes.push((is_spec, k, plane));
                }
            }
        }
        let mut refs: Vec<&mut [[f32; 3]]> = Vec::new();
        for part in [
            &mut self.direct_diffuse,
            &mut self.indirect_diffuse,
            &mut self.specular,
            &mut self.transmission,
            &mut self.emission,
        ] {
            if part.iter().any(|p| *p != [0.0; 3]) {
                refs.push(part.as_mut_slice());
            }
        }
        for (_, _, plane) in &mut slot_planes {
            refs.push(plane.as_mut_slice());
        }
        if refs.is_empty() {
            return Ok(());
        }
        f(&mut refs)?;
        for (is_spec, k, plane) in slot_planes {
            let slots = if is_spec {
                &mut self.light_s
            } else {
                &mut self.light_u
            };
            slots.iter_mut().zip(plane).for_each(|(s, p)| s[k] = p);
        }
        Ok(())
    }
}

/// GPU memory against the budget (REQ-PERF-006, step 2: measured, behavior unchanged).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct MemoryUsage {
    /// The device's recommended working set; allocations past it fail with an out-of-memory error.
    pub budget: u64,
    /// Bytes the device has allocated now, all clients of the process included.
    pub allocated: u64,
    /// Bytes uploaded from the host through this context so far.
    pub uploaded: u64,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn adaptive_stops_after_the_minimum_once_the_error_is_small() {
        let a = Adaptive {
            threshold: 0.1,
            min_spp: 4,
        };
        // Below the minimum a pixel always continues, even with no variance.
        assert!(a.active(3.0, 3.0, 3.0));
        // Constant luminance 1: no error, so it stops.
        assert!(!a.active(4.0, 4.0, 4.0));
        // Luminance 0 or 2 alternating: mean 1, standard error sqrt(4/3 / 4) = 0.58 > 0.1.
        assert!(a.active(4.0, 4.0, 8.0));
        // Black pixels stop against the 0.05 floor instead of never.
        assert!(!a.active(16.0, 0.0, 0.0));
    }
}
