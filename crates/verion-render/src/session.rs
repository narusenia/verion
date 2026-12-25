use std::sync::{
    Arc, Mutex,
    atomic::{AtomicBool, AtomicU32, Ordering},
};

use verion_denoise::{Denoiser, Device};
use verion_gpu::{
    Accumulation as _, Adaptive, Aovs, Integrator, LightingAovs, NrcSettings, PathConfig,
    RayTracingBackend, Restir, UpdateReport, VcmConfig,
};
use verion_scene::Scene;
use verion_stylization::ColorGrade;

use crate::{
    post::{DenoiseStage, Mode, PostInput, PostTimes, finish},
    temporal::{TemporalAccumulator, TemporalSettings},
};

/// Samples per GPU dispatch of `Session::render`; progress and cancellation are checked between them.
const CHUNK_SPP: u32 = 8;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Denoise {
    pub device: Device,
    pub stage: DenoiseStage,
}

/// What one render needs besides the scene.
#[derive(Clone, Debug)]
pub struct Settings {
    pub mode: Mode,
    pub width: u32,
    pub height: u32,
    /// Optional GPU render region `[x0, y0, x1, y1]` in top-left pixel coordinates within
    /// `0..width × 0..height`. Only pixels inside this rectangle are traced and returned.
    pub region: Option<[u32; 4]>,
    /// Samples per pixel to reach (the most a pixel takes, under adaptive sampling).
    pub spp: u32,
    pub integrator: Integrator,
    /// Configuration for `Integrator::Vcm` (Verion RT, ADR-0031).
    pub vcm: VcmConfig,
    pub multiscatter: bool,
    pub path: PathConfig,
    pub adaptive: Option<Adaptive>,
    /// ReSTIR. `None` is the plain path tracer, except in `Mode::Interactive`, which defaults to DI+GI.
    /// Rejected in Reference mode (its reuse is biased).
    pub restir: Option<Restir>,
    /// The neural radiance cache (non-physical, excludes ReSTIR).
    pub nrc: Option<NrcSettings>,
    /// Also read back the first-hit lighting split (always on in Stylized mode).
    pub lighting_aovs: bool,
    /// Random stream of the render; see `RayTracingBackend::set_seed`.
    pub seed: u32,
    pub denoise: Option<Denoise>,
    /// Temporal reprojection across consecutive frames (M8 item 4, non-physical; rejected in Reference mode).
    pub temporal: Option<TemporalSettings>,
    /// Applied last; non-physical, so only Stylized mode may use it.
    pub grade: ColorGrade,
    /// Optional 3D LUT (`.cube` / OCIO view or look transform); non-physical (rejected in Reference mode).
    pub lut: Option<verion_stylization::LutConfig>,
    /// Rigid 2-keyframe motion blur sub-steps across the shutter window (`0` = auto 8 steps when
    /// moving instances are detected, `1` = GPU camera-only blur, `2..=64` = explicit steps).
    pub motion_steps: u32,
}

impl Settings {
    pub fn new(mode: Mode, width: u32, height: u32, spp: u32) -> Self {
        Self {
            mode,
            width,
            height,
            region: None,
            spp,
            integrator: Integrator::Megakernel,
            vcm: VcmConfig::default(),
            multiscatter: true,
            path: PathConfig::default(),
            adaptive: None,
            restir: None,
            nrc: None,
            lighting_aovs: false,
            seed: 0,
            denoise: None,
            temporal: None,
            grade: ColorGrade::default(),
            lut: None,
            motion_steps: 0,
        }
    }

    fn restir(&self) -> Option<Restir> {
        match (self.mode, self.restir) {
            _ if self.nrc.is_some() => None,
            (Mode::Interactive, None) => Some(Restir {
                gi: true,
                ..Restir::default()
            }),
            (_, restir) => restir,
        }
    }

    /// Effective rendered dimensions `(width, height)`, cropped when `region` is set.
    pub fn effective_size(&self) -> (u32, u32) {
        match self.region {
            Some([x0, y0, x1, y1]) => (x1.saturating_sub(x0), y1.saturating_sub(y0)),
            None => (self.width, self.height),
        }
    }

    pub fn validate(&self) -> Result<(), String> {
        if self.width == 0 || self.height == 0 || self.spp == 0 {
            return Err("width, height and spp must be at least 1".into());
        }
        if let Some([x0, y0, x1, y1]) = self.region
            && (x0 >= x1 || y0 >= y1 || x1 > self.width || y1 > self.height)
        {
            return Err(format!(
                "render region [{x0}, {y0}, {x1}, {y1}] out of bounds for {}x{}",
                self.width, self.height
            ));
        }
        if self.path.max_depth == 0 || self.path.max_depth > verion_gpu::pack::MAX_DEPTH_CAP {
            return Err(format!(
                "max_depth must be between 1 and {}",
                verion_gpu::pack::MAX_DEPTH_CAP
            ));
        }
        if !(self.path.indirect_clamp.is_finite() && self.path.indirect_clamp >= 0.0) {
            return Err("indirect_clamp must be finite and 0 or more".into());
        }
        if self.mode.physical() && self.path.indirect_clamp > 0.0 {
            return Err(
                "indirect_clamp is not allowed in reference mode (clamping biases the image)"
                    .into(),
            );
        }
        if self.mode.physical() && self.nrc.is_some() {
            return Err(
                "the neural radiance cache is not allowed in reference mode (it is biased)".into(),
            );
        }
        if self.nrc.is_some() && self.restir.is_some() {
            return Err("the neural radiance cache and ReSTIR exclude each other".into());
        }
        if self.mode.physical() && self.restir.is_some() {
            return Err("ReSTIR is not allowed in reference mode (its reuse is biased)".into());
        }
        if let Some(r) = self.restir
            && (r.candidates == 0 || r.history == 0)
        {
            return Err("ReSTIR candidates and history must be at least 1".into());
        }
        if self
            .adaptive
            .is_some_and(|a| !(a.threshold.is_finite() && a.threshold >= 0.0))
        {
            return Err("the adaptive threshold must be 0 or more".into());
        }
        if self.mode.physical() && self.temporal.is_some() {
            return Err("temporal reprojection is not allowed in reference mode".into());
        }
        if let Some(t) = self.temporal {
            t.validate()?;
        }
        self.grade.validate()?;
        if !self.grade.is_identity() && self.mode != Mode::Stylized {
            return Err("the color grade is non-physical; use stylized mode".into());
        }
        if let Some(lut) = &self.lut {
            lut.validate()?;
            if self.mode.physical() && lut.strength > 0.0 {
                return Err("3D LUT / OCIO transform is not allowed in reference mode".into());
            }
        }
        if self.motion_steps > 64 {
            return Err("motion_steps must be between 0 and 64".into());
        }
        Ok(())
    }

    /// Whether the output is a physical image (nothing biased or stylized went into it).
    pub fn physical(&self) -> bool {
        self.mode.physical()
            && self.path.indirect_clamp == 0.0
            && self.restir.is_none()
            && self.nrc.is_none()
            && self.adaptive.is_none()
            && self.denoise.is_none()
            && self.temporal.is_none()
            && self.lut.as_ref().is_none_or(|l| l.strength <= 0.0)
    }
}

/// Shared between the thread that renders and the one that watches (progress bar, Cancel button).
#[derive(Default)]
pub struct Control {
    pub cancel: AtomicBool,
    /// Samples per pixel taken so far.
    pub samples: AtomicU32,
}

/// One finished or partial image with the AOVs that came with it. Pixels are row-major from the
/// top-left, in the scene's working space.
pub struct Frame {
    pub width: u32,
    pub height: u32,
    /// Samples per pixel taken (the most any pixel took, under adaptive sampling).
    pub samples: u32,
    /// Post-processed beauty (denoised and stylized as the settings ask).
    pub beauty: Vec<[f32; 3]>,
    /// The AOVs below are empty when the frame was read without them.
    pub normal: Vec<[f32; 3]>,
    pub albedo: Vec<[f32; 3]>,
    pub depth: Vec<f32>,
    pub object_id: Vec<u32>,
    pub material_id: Vec<u32>,
    /// Fraction of each pixel the scene covers (alpha when the background is transparent).
    pub coverage: Vec<f32>,
    /// Screen-space motion vector `(prev_x - cur_x, prev_y - cur_y)` in pixels.
    pub motion: Vec<[f32; 2]>,
    pub sample_count: Option<Vec<u32>>,
    pub lighting: Option<LightingAovs>,
    pub physical: bool,
    pub times: PostTimes,
}

/// Per-run rigid 2-keyframe motion blur state (stratified SLERP TLAS slices into one accumulation).
struct RigidMotionState {
    steps: u32,
    cursor: u32,
    shutter_frac: f32,
    moving: Vec<(usize, verion_scene::Transform, verion_scene::Transform)>,
    prev_cam: verion_scene::Camera,
    cur_cam: verion_scene::Camera,
    cur_ft: verion_scene::FrameTime,
    slice_changes: verion_scene::Changes,
    gpu_dirty: bool,
}

/// An accumulation in progress with the settings it was started with.
pub struct Run<B: RayTracingBackend> {
    pub settings: Settings,
    acc: B::Accumulation,
    /// Normals and primary-hit AOVs, read once: they follow the scene and the camera, not the samples.
    aovs: Option<(Vec<[f32; 3]>, Aovs)>,
    rigid_motion: Option<RigidMotionState>,
}

impl<B: RayTracingBackend> Run<B> {
    pub fn samples(&self) -> u32 {
        self.acc.samples()
    }

    /// Whether the next sample would trace any pixel (false once adaptive sampling converged).
    pub fn active(&self) -> bool {
        self.acc.active_pixels() > 0
    }

    /// Read-only access to the backend accumulation buffer (e.g. for zero-copy host GPU compositing).
    pub fn accumulation(&self) -> &B::Accumulation {
        &self.acc
    }
}

/// A scene on a GPU. Not `Send` (GPU objects stay on the thread that made them), so a front end
/// that renders in the background keeps the whole session on one thread.
pub struct Session<B: RayTracingBackend> {
    ctx: B::Context,
    renderer: B,
    scene: Arc<Mutex<Scene>>,
    denoiser: Option<(Device, Denoiser)>,
    temporal: TemporalAccumulator,
    applied: verion_scene::Revisions,
}

fn lock(scene: &Mutex<Scene>) -> std::sync::MutexGuard<'_, Scene> {
    // A panic while editing leaves a scene that is still consistent (each edit is one push or store).
    scene.lock().unwrap_or_else(|p| p.into_inner())
}

impl<B: RayTracingBackend> Session<B> {
    pub fn new(scene: Arc<Mutex<Scene>>) -> Result<Self, String> {
        let ctx = B::context().map_err(|e| format!("GPU ray tracing is required: {e}"))?;
        Self::with_context(ctx, scene)
    }

    /// Builds a session around a caller-owned GPU context (for host apps sharing a Metal device).
    pub fn with_context(ctx: B::Context, scene: Arc<Mutex<Scene>>) -> Result<Self, String> {
        let (renderer, applied) = {
            let mut s = lock(&scene);
            let r = B::new(&ctx, &s).map_err(|e| format!("renderer: {e:?}"))?;
            s.take_changes();
            (r, s.revisions())
        };
        Ok(Self {
            ctx,
            renderer,
            scene,
            denoiser: None,
            temporal: TemporalAccumulator::new(),
            applied,
        })
    }

    pub fn scene(&self) -> &Arc<Mutex<Scene>> {
        &self.scene
    }

    /// Read-only handle to the session's underlying GPU context (for zero-copy host GPU interop).
    pub fn context(&self) -> &B::Context {
        &self.ctx
    }

    pub fn memory(&self) -> verion_gpu::MemoryUsage {
        B::memory(&self.ctx)
    }

    /// Whether the scene was edited since the last `update`.
    pub fn stale(&self) -> bool {
        lock(&self.scene).revisions() != self.applied
    }

    /// Sends the scene edits made since the last call to the renderer. Start a new run afterwards.
    pub fn update(&mut self) -> Result<UpdateReport, String> {
        let changes = {
            let mut scene = lock(&self.scene);
            scene.take_changes()
        };
        self.apply_changes(&changes)
    }

    /// Applies pre-drained `changes` (used when another renderer such as Aerion shares the scene).
    pub fn apply_changes(
        &mut self,
        changes: &verion_scene::Changes,
    ) -> Result<UpdateReport, String> {
        let scene = lock(&self.scene);
        self.applied = scene.revisions();
        if changes.is_empty() {
            return Ok(UpdateReport::default());
        }
        if changes.geometry
            || changes.instance_materials
            || !changes.materials.is_empty()
            || scene.prev_frame().is_none()
        {
            self.temporal.reset();
        }
        self.renderer
            .update(&scene, changes)
            .map_err(|e| format!("update: {e:?}"))
    }

    pub fn begin(&mut self, settings: &Settings) -> Result<Run<B>, String> {
        settings.validate()?;
        self.renderer.set_multiscatter(settings.multiscatter);
        self.renderer.set_path_config(settings.path);
        self.renderer.set_integrator(settings.integrator);
        self.renderer.set_vcm_config(settings.vcm);
        self.renderer.set_adaptive(settings.adaptive);
        self.renderer.set_restir(settings.restir());
        self.renderer.set_seed(settings.seed);
        self.renderer
            .set_nrc(settings.nrc)
            .map_err(|e| format!("nrc: {e:?}"))?;
        if let Some(d) = settings.denoise
            && self
                .denoiser
                .as_ref()
                .is_none_or(|(dev, _)| *dev != d.device)
        {
            let loaded = Denoiser::load_on(d.device).map_err(|e| e.to_string())?;
            self.denoiser = Some((d.device, loaded));
        }
        let (origin, full_size, out_w, out_h) = match settings.region {
            Some([x0, y0, x1, y1]) => (
                [x0, y0],
                [settings.width, settings.height],
                x1 - x0,
                y1 - y0,
            ),
            None => (
                [0, 0],
                [settings.width, settings.height],
                settings.width,
                settings.height,
            ),
        };
        self.renderer.set_region(origin, full_size);
        let (has_catchers, rigid_motion) = {
            let s = lock(&self.scene);
            let catchers = s.transparent_background() && s.has_shadow_catchers();
            let rm = if settings.motion_steps != 1 && crate::motion::has_rigid_motion(&s) {
                let steps = if settings.motion_steps == 0 {
                    8
                } else {
                    settings.motion_steps.clamp(2, 64)
                };
                let prev = s.prev_frame().expect("checked by has_rigid_motion");
                let moving_idx = crate::motion::moving_instance_indices(&s);
                let moving: Vec<_> = moving_idx
                    .iter()
                    .map(|&i| (i, prev.instance_transforms[i], s.instances()[i].transform))
                    .collect();
                let slice_changes = verion_scene::Changes {
                    instances: moving_idx
                        .iter()
                        .filter_map(|&i| s.instance_id(i))
                        .collect(),
                    camera: true,
                    ..Default::default()
                };
                let shutter_frac = verion_gpu::pack::shutter_fraction(&s).clamp(1e-4, 1.0);
                Some(RigidMotionState {
                    steps,
                    cursor: 0,
                    shutter_frac,
                    moving,
                    prev_cam: prev.camera,
                    cur_cam: *s.camera(),
                    cur_ft: s.frame_time(),
                    slice_changes,
                    gpu_dirty: false,
                })
            } else {
                None
            };
            (catchers, rm)
        };
        let lighting = settings.lighting_aovs || settings.mode == Mode::Stylized || has_catchers;
        let acc = self
            .renderer
            .new_accumulation(out_w, out_h, lighting)
            .map_err(|e| format!("render: {e:?}"))?;
        Ok(Run {
            settings: settings.clone(),
            acc,
            aovs: None,
            rigid_motion,
        })
    }

    /// Reprojects ReSTIR DI/GI reservoirs from a finished previous frame `prev` into a fresh `cur`
    /// using the current frame's Motion Vector G-Buffer (M8 item 5).
    pub fn reproject_restir(&self, prev: &Run<B>, cur: &mut Run<B>) -> Result<(), String> {
        self.renderer
            .reproject_restir(&prev.acc, &mut cur.acc)
            .map_err(|e| format!("restir reproject: {e:?}"))
    }

    /// Traces `n` more samples per pixel. When the scene has 2-keyframe rigid object motion and an
    /// open shutter, automatically stratifies samples across SLERP-interpolated TLAS sub-steps into
    /// the same GPU accumulation buffer (zero BLAS rebuild).
    pub fn step(&mut self, run: &mut Run<B>, n: u32) -> Result<(), String> {
        let Some(rm) = run.rigid_motion.as_mut() else {
            return self
                .renderer
                .accumulate(&mut run.acc, n)
                .map_err(|e| format!("render: {e:?}"));
        };
        if n == 0 {
            return Ok(());
        }
        let slices_this_step = n.min(rm.steps);
        let base = n / slices_this_step;
        let rem = n % slices_this_step;
        let mut overrides = Vec::with_capacity(rm.moving.len());
        let inv_k = 1.0 / rm.steps as f32;
        let sub_shutter = rm.shutter_frac * inv_k;

        for i in 0..slices_this_step {
            let slice_n = base + u32::from(i < rem);
            if slice_n == 0 {
                continue;
            }
            let k = rm.cursor % rm.steps;
            rm.cursor = rm.cursor.wrapping_add(1);
            let u0 = k as f32 * inv_k;
            let u1 = (k + 1) as f32 * inv_k;
            let u_mid = 0.5 * (u0 + u1);
            let a0 = 1.0 - rm.shutter_frac * (1.0 - u0);
            let a1 = 1.0 - rm.shutter_frac * (1.0 - u1);
            let a_mid = 1.0 - rm.shutter_frac * (1.0 - u_mid);

            overrides.clear();
            for &(idx, ref t0, ref t1) in &rm.moving {
                overrides.push((idx, crate::motion::interpolate_transform(t0, t1, a_mid)));
            }
            let cam_prev = crate::motion::interpolate_camera(&rm.prev_cam, &rm.cur_cam, a0);
            let cam_cur = crate::motion::interpolate_camera(&rm.prev_cam, &rm.cur_cam, a1);
            let sub_ft = verion_scene::FrameTime::at(rm.cur_ft.frame, rm.cur_ft.time)
                .with_shutter(0.0, sub_shutter);

            let update_res = {
                let mut scene = lock(&self.scene);
                scene.with_temporary_motion_state(
                    &overrides,
                    cam_cur,
                    Some(cam_prev),
                    sub_ft,
                    |s| self.renderer.update(s, &rm.slice_changes),
                )
            };
            update_res.map_err(|e| format!("motion slice update: {e:?}"))?;
            rm.gpu_dirty = true;
            self.renderer
                .accumulate(&mut run.acc, slice_n)
                .map_err(|e| format!("render: {e:?}"))?;
        }
        Ok(())
    }

    /// Reads the image so far. `aovs` also reads the primary-hit AOVs (Stylized mode and denoising
    /// need them anyway); `post` runs the denoiser and the Stylization Pass.
    pub fn frame(&mut self, run: &mut Run<B>, aovs: bool, post: bool) -> Result<Frame, String> {
        let s = run.settings.clone();
        let (w, h) = s.effective_size();
        let stylize = post && s.mode == Mode::Stylized;
        let denoise = post.then_some(s.denoise).flatten();
        let gpu_stylize = stylize && denoise.is_none();

        if let Some(rm) = run.rigid_motion.as_mut()
            && rm.gpu_dirty
        {
            let scene = lock(&self.scene);
            self.renderer
                .update(&scene, &rm.slice_changes)
                .map_err(|e| format!("motion restore update: {e:?}"))?;
            rm.gpu_dirty = false;
        }

        if (aovs || (!gpu_stylize && (stylize || denoise.is_some()))) && run.aovs.is_none() {
            let (normals, a) = self
                .renderer
                .ensure_gbuffer(&mut run.acc)
                .map_err(|e| format!("gbuffer: {e:?}"))?;
            run.aovs = Some((normals, a));
        }

        let mut times = PostTimes::default();
        let mut beauty;
        let mut lighting;

        if gpu_stylize {
            let scene = lock(&self.scene);
            let grade = verion_gpu::PostGrade {
                exposure: s.grade.exposure,
                saturation: s.grade.saturation,
                white_balance: s.grade.white_balance,
                bloom_intensity: s.grade.bloom_intensity,
                bloom_threshold: s.grade.bloom_threshold,
                bloom_radius: s.grade.bloom_radius,
                chromatic_aberration: s.grade.chromatic_aberration,
                contrast: s.grade.contrast,
                vignette_intensity: s.grade.vignette_intensity,
                vignette_smoothness: s.grade.vignette_smoothness,
                grain_intensity: s.grade.grain_intensity,
                sharpen: s.grade.sharpen,
            };
            let t = std::time::Instant::now();
            beauty = self
                .renderer
                .render_stylized(&mut run.acc, &scene, &grade)
                .map_err(|e| format!("stylize: {e:?}"))?;
            times.stylize_s = t.elapsed().as_secs_f64();
            drop(scene);
            lighting = if s.lighting_aovs {
                run.acc.lighting()
            } else {
                None
            };
        } else {
            beauty = run.acc.mean();
            lighting = if s.lighting_aovs || stylize {
                run.acc.lighting()
            } else {
                None
            };
            if post && let Some((normals, a)) = &run.aovs {
                let scene = lock(&self.scene);
                let denoise = match (denoise, self.denoiser.as_mut()) {
                    (Some(d), Some((_, den))) => Some((den, d.stage)),
                    _ => None,
                };
                let temporal = s.temporal.map(|ts| (&mut self.temporal, ts));
                times = finish(
                    PostInput {
                        scene: &scene,
                        mode: s.mode,
                        width: w as usize,
                        height: h as usize,
                        normals,
                        aov: a,
                        grade: &s.grade,
                        denoise,
                        temporal,
                    },
                    &mut beauty,
                    lighting.as_mut(),
                )?;
            }
        }
        if gpu_stylize
            && post
            && let (Some(ts), Some((normals, a))) = (s.temporal, &run.aovs)
        {
            self.temporal
                .apply(w as usize, h as usize, &mut beauty, normals, a, ts);
        }
        if post
            && !s.mode.physical()
            && let Some(lut) = &s.lut
        {
            lut.lut
                .apply_image(&mut beauty, lut.strength, lut.log_shaper);
        }
        let (normal, albedo, depth, object_id, material_id, mut coverage, motion) =
            match run.aovs.as_ref() {
                Some((n, a)) => (
                    n.clone(),
                    a.albedo.clone(),
                    a.depth.clone(),
                    a.object_id.clone(),
                    a.material_id.clone(),
                    a.coverage.clone(),
                    a.motion.clone(),
                ),
                None => Default::default(),
            };
        // Native physical shadow catcher matte when transparent film is active.
        if !object_id.is_empty() && !coverage.is_empty() {
            let scene = lock(&self.scene);
            if scene.transparent_background() && scene.has_shadow_catchers() {
                let vis_buf = lighting
                    .as_ref()
                    .map(|l| l.visibility.clone())
                    .or_else(|| run.acc.lighting().map(|l| l.visibility));
                if let Some(vis) = vis_buf {
                    for i in 0..beauty.len().min(object_id.len()).min(vis.len()) {
                        let oid = object_id[i];
                        if oid > 0
                            && (scene.instance_flags((oid - 1) as usize)
                                & verion_scene::instance_flags::SHADOW_CATCHER)
                                != 0
                        {
                            let shadow = 1.0 - vis[i].clamp(0.0, 1.0);
                            beauty[i] = [0.0; 3];
                            coverage[i] *= shadow;
                        }
                    }
                }
            }
        }
        Ok(Frame {
            width: w,
            height: h,
            samples: run.acc.samples(),
            beauty,
            normal,
            albedo,
            depth,
            object_id,
            material_id,
            coverage,
            motion,
            sample_count: run.acc.sample_counts(),
            lighting,
            physical: s.physical(),
            times,
        })
    }

    /// Renders to `settings.spp`, checking `ctl.cancel` between dispatches and publishing the
    /// sample count in `ctl.samples`. A cancelled render returns the frame it had reached.
    pub fn render(&mut self, settings: &Settings, ctl: &Control) -> Result<Frame, String> {
        let mut run = self.begin(settings)?;
        ctl.samples.store(0, Ordering::Relaxed);
        while run.samples() < settings.spp && !ctl.cancel.load(Ordering::Relaxed) {
            let n = CHUNK_SPP.min(settings.spp - run.samples());
            self.step(&mut run, n)?;
            ctl.samples.store(run.samples(), Ordering::Relaxed);
            if !run.active() {
                break; // adaptive sampling: every pixel converged
            }
        }
        self.frame(&mut run, true, true)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn nrc_is_biased_so_it_stays_out_of_reference_mode_and_excludes_restir() {
        let mut s = Settings::new(Mode::Reference, 8, 8, 1);
        s.nrc = Some(NrcSettings::default());
        assert!(s.validate().is_err());
        s.mode = Mode::Interactive;
        assert!(s.validate().is_ok());
        assert_eq!(s.restir(), None); // interactive mode's default ReSTIR yields to the cache
        assert!(!s.physical());
        s.restir = Some(Restir::default());
        assert!(s.validate().is_err());
    }
}
