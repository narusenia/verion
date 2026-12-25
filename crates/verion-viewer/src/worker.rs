//! Dedicated background rendering worker for `verion-viewer`.
//!
//! Owns the Metal/Vulkan `Renderer`, `Accumulation`, `AerionRenderer`, `AerionRenderScene`,
//! `TemporalAccumulator`, and OIDN `Denoiser` exclusively on its own OS thread so the egui UI
//! main thread NEVER blocks on GPU synchronization (`waitUntilCompleted`), CPU readback, AgX
//! tone mapping, or OIDN denoising.
//!
//! Features:
//! - Command coalescing: bursts of camera drags, slider edits, or resize events collapse to the
//!   latest state before each render dispatch.
//! - Interactive half-resolution preview (`0.5x` width/height = `4x` fewer pixels) while the
//!   camera is moving in Verion PT / Verion RT, seamlessly returning to full resolution once
//!   motion settles.
//! - Instant display-only re-tonemap (exposure / tone map / view / color grade) without
//!   restarting accumulation.

use std::{
    sync::mpsc::{self, Receiver, Sender, TryRecvError},
    thread::{self, JoinHandle},
    time::{Duration, Instant},
};

use eframe::egui;
use verion_gpu::{
    Accumulation as _, Adaptive, Aovs, Integrator, LightingAovs, NrcSettings, PathConfig,
    RayTracingBackend, Restir, VcmConfig,
};
use verion_render_io::SceneAnimation;
use verion_scene::{
    Camera, FrameTime, Instance, InstanceId, Light, LightId, Material, MaterialId, Oetf,
    OutputTransform, Scene, ToneMap,
};
use verion_stylization::{ColorGrade, Frame, PostFrame};

#[cfg(target_os = "macos")]
type Backend = verion_gpu_metal::Renderer;
#[cfg(not(target_os = "macos"))]
type Backend = verion_gpu_vulkan::Renderer;
type Accumulation = <Backend as RayTracingBackend>::Accumulation;

#[cfg(target_os = "macos")]
use aerion_metal::{
    AerionRenderer, MetalContext as AerionContext, MetalRenderScene as AerionRenderScene,
};
#[cfg(not(target_os = "macos"))]
use aerion_vulkan::{
    AerionRenderer, VulkanContext as AerionContext, VulkanRenderScene as AerionRenderScene,
};

const AERION_SETTLE_FRAMES: u32 = 48;
const START_CHUNK: f32 = 2.0;
const MAX_CHUNK: f32 = 16.0;
const FRAME_BUDGET: f32 = 0.032;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Engine {
    VerionPt,
    VerionRt,
    Aerion,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum View {
    Beauty,
    Albedo,
    Normal,
    Depth,
    Samples,
}

/// Complete rendering & display parameters mirrored from the UI to the worker.
#[derive(Clone, Debug)]
pub struct WorkerConfig {
    pub width: u32,
    pub height: u32,
    pub max_spp: u32,
    pub engine: Engine,
    pub view: View,
    pub stylized: bool,
    pub multiscatter: bool,
    pub integrator: Integrator,
    pub adaptive: Option<Adaptive>,
    pub path_config: PathConfig,
    pub vcm_config: VcmConfig,
    pub restir: Option<Restir>,
    pub temporal: bool,
    pub temporal_cfg: verion_render::TemporalSettings,
    pub nrc: Option<NrcSettings>,
    pub denoise: bool,
    pub paused: bool,
    pub grade: ColorGrade,
    pub tone_map: ToneMap,
    pub exposure: f32,
    pub shutter: f32,
    pub anim_playing: bool,
    pub interactive_preview: bool,
    pub interactive: bool,
    pub aerion_temporal: aerion_core::TemporalOptions,
    pub aerion_gi: aerion_core::GiOptions,
    pub aerion_adaptive: aerion_core::AdaptiveQualityOptions,
    pub aerion_gpu_culling: bool,
}

/// Lightweight messages sent from the UI thread to the render worker.
pub enum WorkerCmd {
    SetContext(egui::Context),
    SetConfig(Box<WorkerConfig>),
    SetCamera {
        cam: Camera,
        prev_cam: Option<(Camera, FrameTime)>,
        frame_time: Option<FrameTime>,
        reset_aerion_temporal: bool,
        record_temporal: bool,
    },
    SetMaterial {
        id: MaterialId,
        material: Box<Material>,
        physical: bool,
    },
    SetLight(LightId, Light),
    SetInstance(InstanceId, Instance),
    SeekAnimation {
        time: f32,
        fps: f32,
        shutter: f32,
        lens_fov: f32,
        lens_aperture: f32,
        focus_locked: bool,
        focus_distance: f32,
    },
    SyncShutter {
        shutter: f32,
        fps: f32,
        clear_history: bool,
    },
    Restart,
    Shutdown,
}

/// Lightweight AOV subset sent back to the UI for hover readout and viewport picking.
pub struct PickBuffers {
    pub width: u32,
    pub height: u32,
    pub normals: Vec<[f32; 3]>,
    pub depth: Vec<f32>,
    pub material_id: Vec<u32>,
    pub object_id: Vec<u32>,
}

/// Completed frame + live status metrics sent from the worker to the UI thread.
pub struct FrameOutput {
    pub width: u32,
    pub height: u32,
    /// True when rendered at reduced interactive resolution (use bilinear filtering on display).
    pub is_preview: bool,
    /// Ready-to-upload sRGB8 pixels (`width * height * 3`), or `None` when only metrics changed.
    pub rgb: Option<Vec<u8>>,
    /// Linear working-space pixels matching `rgb` for the status-bar hover inspector.
    pub linear: Option<Vec<[f32; 3]>>,
    /// Updated pick/hover buffers whenever first-hit AOVs were freshly computed.
    pub pick: Option<PickBuffers>,
    pub samples: u32,
    pub gpu_seconds: f64,
    pub active_pixels: usize,
    pub spp_rate: f32,
    pub aerion_timings: Option<aerion_core::FrameTimings>,
    pub aerion_cull_stats: aerion_core::CullStats,
    pub aerion_render_scale: f32,
    pub nrc_error: Option<String>,
    pub denoise_error: Option<String>,
}

/// Handle held by the UI thread to drive the background worker without ever blocking.
pub struct RenderWorker {
    tx: Sender<WorkerCmd>,
    rx: Receiver<FrameOutput>,
    handle: Option<JoinHandle<()>>,
}

impl RenderWorker {
    pub fn spawn(
        scene: Scene,
        animation: Option<SceneAnimation>,
        cfg: WorkerConfig,
    ) -> Result<Self, String> {
        let (cmd_tx, cmd_rx) = mpsc::channel();
        let (out_tx, out_rx) = mpsc::channel();
        let (init_tx, init_rx) = mpsc::channel();

        let handle = thread::Builder::new()
            .name("verion-render-worker".into())
            .spawn(move || {
                let mut state = match WorkerState::new(scene, animation, cfg, out_tx) {
                    Ok(s) => {
                        let _ = init_tx.send(Ok(()));
                        s
                    }
                    Err(e) => {
                        let _ = init_tx.send(Err(e));
                        return;
                    }
                };
                state.run(cmd_rx);
            })
            .map_err(|e| format!("failed to spawn render worker: {e}"))?;

        match init_rx.recv() {
            Ok(Ok(())) => Ok(Self {
                tx: cmd_tx,
                rx: out_rx,
                handle: Some(handle),
            }),
            Ok(Err(e)) => {
                let _ = handle.join();
                Err(e)
            }
            Err(_) => {
                let _ = handle.join();
                Err("render worker terminated during initialization".into())
            }
        }
    }

    pub fn send(&self, cmd: WorkerCmd) {
        let _ = self.tx.send(cmd);
    }

    /// Drains all pending finished frames, preserving the latest image AND any pick buffers
    /// attached to intermediate messages.
    pub fn poll(&self) -> Option<FrameOutput> {
        let mut latest: Option<FrameOutput> = None;
        let mut latest_pick: Option<PickBuffers> = None;
        while let Ok(mut out) = self.rx.try_recv() {
            if let Some(p) = out.pick.take() {
                latest_pick = Some(p);
            }
            if out.rgb.is_none()
                && let Some(prev) = latest.take()
            {
                out.rgb = prev.rgb;
                out.linear = prev.linear;
                out.width = prev.width;
                out.height = prev.height;
                out.is_preview = prev.is_preview;
            }
            latest = Some(out);
        }
        if let Some(out) = latest.as_mut() {
            out.pick = latest_pick;
        }
        latest
    }
}

impl Drop for RenderWorker {
    fn drop(&mut self) {
        let _ = self.tx.send(WorkerCmd::Shutdown);
        if let Some(h) = self.handle.take() {
            let _ = h.join();
        }
    }
}

struct AerionWorker {
    ctx: AerionContext,
    scene: Option<AerionRenderScene>,
    renderer: Option<AerionRenderer>,
    scheduler: aerion_core::AdaptiveQualityScheduler,
    temporal: aerion_core::TemporalOptions,
    cull_stats: aerion_core::CullStats,
    timings: Option<aerion_core::FrameTimings>,
    beauty: Vec<[f32; 3]>,
    scene_dirty: bool,
    remaining_frames: u32,
}

impl AerionWorker {
    fn settle_frames(&self, gi_enabled: bool) -> u32 {
        if self.temporal.enabled || gi_enabled {
            AERION_SETTLE_FRAMES
        } else {
            1
        }
    }
}

struct WorkerState {
    egui_ctx: Option<egui::Context>,
    out_tx: Sender<FrameOutput>,
    scene: Scene,
    animation: Option<SceneAnimation>,
    cfg: WorkerConfig,
    renderer: Backend,
    acc: Accumulation,
    aerion: AerionWorker,
    render_w: u32,
    render_h: u32,
    is_preview: bool,
    normals: Vec<[f32; 3]>,
    aov: Aovs,
    aov_stale: bool,
    pick_dirty: bool,
    temporal_acc: verion_render::TemporalAccumulator,
    last_linear: Vec<[f32; 3]>,
    denoiser: Option<Result<verion_denoise::Denoiser, String>>,
    denoised: Option<(u32, Vec<[f32; 3]>, Option<LightingAovs>)>,
    active: usize,
    chunk: f32,
    spp_rate: f32,
    nrc_error: Option<String>,
    display_dirty: bool,
    last_publish: Instant,
}

impl WorkerState {
    fn new(
        scene: Scene,
        animation: Option<SceneAnimation>,
        cfg: WorkerConfig,
        out_tx: Sender<FrameOutput>,
    ) -> Result<Self, String> {
        let ctx = Backend::context().map_err(|e| format!("GPU ray tracing is required: {e}"))?;
        let mut renderer = Backend::new(&ctx, &scene).map_err(|e| format!("renderer: {e:?}"))?;
        renderer.set_multiscatter(cfg.multiscatter);
        renderer.set_path_config(cfg.path_config);
        renderer.set_vcm_config(cfg.vcm_config);
        renderer.set_adaptive(cfg.adaptive);
        renderer.set_restir(cfg.restir);
        let eff_integrator = match cfg.engine {
            Engine::VerionRt => Integrator::Vcm,
            _ => cfg.integrator,
        };
        renderer.set_integrator(eff_integrator);

        let aerion = AerionWorker {
            ctx,
            scene: None,
            renderer: None,
            scheduler: aerion_core::AdaptiveQualityScheduler::new(1.0, 1),
            temporal: cfg.aerion_temporal,
            cull_stats: aerion_core::CullStats::default(),
            timings: None,
            beauty: Vec::new(),
            scene_dirty: true,
            remaining_frames: if cfg.engine == Engine::Aerion {
                AERION_SETTLE_FRAMES
            } else {
                0
            },
        };

        let preview = cfg.engine != Engine::Aerion && cfg.interactive_preview && cfg.interactive;
        let (w, h) = if preview {
            (
                (cfg.width / 2).max(64).min(cfg.width).max(1),
                (cfg.height / 2).max(64).min(cfg.height).max(1),
            )
        } else {
            (cfg.width.max(1), cfg.height.max(1))
        };
        let mut acc = renderer
            .new_accumulation(w, h, cfg.stylized)
            .map_err(|e| format!("render: {e:?}"))?;
        let (normals, aov) = renderer
            .ensure_gbuffer(&mut acc)
            .map_err(|e| format!("gbuffer: {e:?}"))?;

        Ok(Self {
            egui_ctx: None,
            out_tx,
            scene,
            animation,
            cfg,
            renderer,
            acc,
            aerion,
            render_w: w,
            render_h: h,
            is_preview: preview,
            normals,
            aov,
            aov_stale: false,
            pick_dirty: true,
            temporal_acc: verion_render::TemporalAccumulator::new(),
            last_linear: Vec::new(),
            denoiser: None,
            denoised: None,
            active: (w * h) as usize,
            chunk: START_CHUNK,
            spp_rate: 0.0,
            nrc_error: None,
            display_dirty: true,
            last_publish: Instant::now() - Duration::from_secs(1),
        })
    }

    fn desired_render_size(&self) -> (u32, u32, bool) {
        let preview = self.cfg.engine != Engine::Aerion
            && self.cfg.interactive_preview
            && self.cfg.interactive;
        if preview {
            (
                (self.cfg.width / 2).max(64).min(self.cfg.width),
                (self.cfg.height / 2).max(64).min(self.cfg.height),
                true,
            )
        } else {
            (self.cfg.width.max(1), self.cfg.height.max(1), false)
        }
    }

    fn sync_render_size(&mut self) -> bool {
        let (w, h, preview) = self.desired_render_size();
        if w != self.render_w || h != self.render_h || preview != self.is_preview {
            self.render_w = w;
            self.render_h = h;
            self.is_preview = preview;
            self.restart_acc();
            return true;
        }
        false
    }

    fn effective_integrator(&self) -> Integrator {
        match self.cfg.engine {
            Engine::VerionRt => Integrator::Vcm,
            _ => self.cfg.integrator,
        }
    }

    fn restart_acc(&mut self) {
        if self.cfg.engine == Engine::Aerion {
            self.aerion.remaining_frames = self.aerion.settle_frames(self.cfg.aerion_gi.enabled);
            self.display_dirty = true;
            return;
        }
        match self
            .renderer
            .new_accumulation(self.render_w, self.render_h, self.cfg.stylized)
        {
            Ok(acc) => {
                self.active = acc.active_pixels();
                self.acc = acc;
            }
            Err(e) => eprintln!("render: {e:?}"),
        }
        self.denoised = None;
        self.aov_stale = true;
        self.display_dirty = true;
    }

    fn fetch_aovs(&mut self) {
        if self.cfg.engine == Engine::Aerion {
            if let Some(renderer) = self.aerion.renderer.as_ref()
                && let Some((n, a)) = renderer.read_aovs()
            {
                self.normals = n;
                self.aov = a;
                self.aov_stale = false;
                self.pick_dirty = true;
            } else {
                self.aerion.remaining_frames =
                    self.aerion.settle_frames(self.cfg.aerion_gi.enabled);
            }
            return;
        }
        match self.renderer.ensure_gbuffer(&mut self.acc) {
            Ok((n, a)) => {
                self.normals = n;
                self.aov = a;
                self.aov_stale = false;
                self.pick_dirty = true;
            }
            Err(e) => eprintln!("aovs: {e:?}"),
        }
    }

    fn sync_aerion_changes(&mut self, changes: &verion_scene::Changes) {
        if self.cfg.engine == Engine::Aerion {
            if let Some(rscene) = self.aerion.scene.as_mut() {
                if let Err(e) = rscene.update(&self.scene, changes) {
                    eprintln!("aerion update: {e:?}");
                    self.aerion.scene_dirty = true;
                }
            } else {
                self.aerion.scene_dirty = true;
            }
            self.aerion.remaining_frames = self.aerion.settle_frames(self.cfg.aerion_gi.enabled);
        } else if self.aerion.scene.is_some() {
            self.aerion.scene_dirty = true;
        }
    }

    fn done(&self) -> bool {
        self.acc.samples() >= self.cfg.max_spp || self.active == 0
    }

    fn denoise_ready(&self) -> bool {
        self.cfg.denoise && self.acc.samples() > 0 && (self.done() || self.cfg.paused)
    }

    fn has_work(&self) -> bool {
        if self.display_dirty {
            return true;
        }
        if self.cfg.engine == Engine::Aerion {
            return !self.cfg.paused && (self.aerion.remaining_frames > 0 || self.cfg.anim_playing);
        }
        if self.aov_stale && !self.cfg.interactive {
            return true;
        }
        !self.cfg.paused && !self.done()
    }

    fn run(&mut self, rx: Receiver<WorkerCmd>) {
        // Publish initial frame as soon as the UI context is ready.
        loop {
            if !self.has_work() {
                // Sleep with zero CPU usage until the UI sends a command.
                match rx.recv() {
                    Ok(cmd) => {
                        if !self.drain_and_apply(cmd, &rx) {
                            return;
                        }
                    }
                    Err(_) => return,
                }
            } else {
                // Non-blocking drain of any newly queued commands (coalescing bursts).
                match rx.try_recv() {
                    Ok(cmd) => {
                        if !self.drain_and_apply(cmd, &rx) {
                            return;
                        }
                    }
                    Err(TryRecvError::Empty) => {}
                    Err(TryRecvError::Disconnected) => return,
                }
            }

            if !self.has_work() {
                continue;
            }
            self.step_once();
        }
    }

    /// Drains all queued commands in one batch, collapsing redundant camera/config/animation
    /// messages so fast dragging always jumps straight to the newest state.
    fn drain_and_apply(&mut self, first: WorkerCmd, rx: &Receiver<WorkerCmd>) -> bool {
        let mut cmds = vec![first];
        while let Ok(c) = rx.try_recv() {
            cmds.push(c);
        }

        // Track last index of coalescable commands so older redundant ones are skipped.
        let mut last_cfg = None;
        let mut last_cam = None;
        let mut last_seek = None;
        let mut any_reset_aerion = false;
        for (i, c) in cmds.iter().enumerate() {
            match c {
                WorkerCmd::Shutdown => return false,
                WorkerCmd::SetConfig(_) => last_cfg = Some(i),
                WorkerCmd::SetCamera {
                    reset_aerion_temporal,
                    ..
                } => {
                    last_cam = Some(i);
                    any_reset_aerion |= *reset_aerion_temporal;
                }
                WorkerCmd::SeekAnimation { .. } => last_seek = Some(i),
                _ => {}
            }
        }

        for (i, cmd) in cmds.into_iter().enumerate() {
            match cmd {
                WorkerCmd::Shutdown => return false,
                WorkerCmd::SetContext(ctx) => {
                    self.egui_ctx = Some(ctx);
                }
                WorkerCmd::SetConfig(next) => {
                    if Some(i) == last_cfg {
                        self.apply_config(*next);
                    }
                }
                WorkerCmd::SetCamera {
                    cam,
                    prev_cam,
                    frame_time,
                    record_temporal,
                    ..
                } => {
                    if Some(i) == last_cam {
                        self.apply_camera(
                            cam,
                            prev_cam,
                            frame_time,
                            any_reset_aerion,
                            record_temporal,
                        );
                    }
                }
                WorkerCmd::SetMaterial {
                    id,
                    material,
                    physical,
                } => {
                    self.scene.set_material(id, *material);
                    let changes = self.scene.take_changes();
                    if physical {
                        self.apply_scene_changes(&changes);
                    } else {
                        self.sync_aerion_changes(&changes);
                        if !changes.is_empty()
                            && let Err(e) = self.renderer.update(&self.scene, &changes)
                        {
                            eprintln!("update: {e:?}");
                        }
                        self.display_dirty = true;
                    }
                }
                WorkerCmd::SetLight(id, light) => {
                    self.scene.set_light(id, light);
                    let changes = self.scene.take_changes();
                    self.apply_scene_changes(&changes);
                }
                WorkerCmd::SetInstance(id, inst) => {
                    if self.scene.set_instance(id, inst).is_ok() {
                        let changes = self.scene.take_changes();
                        self.apply_scene_changes(&changes);
                    }
                }
                WorkerCmd::SeekAnimation {
                    time,
                    fps,
                    shutter,
                    lens_fov,
                    lens_aperture,
                    focus_locked,
                    focus_distance,
                } => {
                    if Some(i) == last_seek {
                        self.apply_seek_animation(
                            time,
                            fps,
                            shutter,
                            lens_fov,
                            lens_aperture,
                            focus_locked,
                            focus_distance,
                        );
                    }
                }
                WorkerCmd::SyncShutter {
                    shutter,
                    fps,
                    clear_history,
                } => {
                    self.apply_sync_shutter(shutter, fps, clear_history);
                }
                WorkerCmd::Restart => {
                    self.restart_acc();
                }
            }
        }
        true
    }

    fn apply_scene_changes(&mut self, changes: &verion_scene::Changes) {
        if changes.is_empty() {
            return;
        }
        self.sync_aerion_changes(changes);
        if let Err(e) = self.renderer.update(&self.scene, changes) {
            eprintln!("update: {e:?}");
        }
        self.restart_acc();
    }

    fn apply_config(&mut self, next: WorkerConfig) {
        let prev = self.cfg.clone();
        self.cfg = next;

        let mut need_restart = false;
        let mut need_display = false;

        if prev.multiscatter != self.cfg.multiscatter {
            self.renderer.set_multiscatter(self.cfg.multiscatter);
            need_restart = true;
        }
        let prev_eff_int = match prev.engine {
            Engine::VerionRt => Integrator::Vcm,
            _ => prev.integrator,
        };
        let next_eff_int = self.effective_integrator();
        if prev_eff_int != next_eff_int {
            self.renderer.set_integrator(next_eff_int);
            need_restart = true;
        }
        if prev.vcm_config != self.cfg.vcm_config {
            self.renderer.set_vcm_config(self.cfg.vcm_config);
            need_restart = true;
        }
        if prev.path_config != self.cfg.path_config {
            self.renderer.set_path_config(self.cfg.path_config);
            need_restart = true;
        }
        if prev.adaptive != self.cfg.adaptive {
            self.renderer.set_adaptive(self.cfg.adaptive);
            need_restart = true;
        }
        if prev.nrc != self.cfg.nrc {
            self.nrc_error = self
                .renderer
                .set_nrc(self.cfg.nrc)
                .err()
                .map(|e| format!("Neural radiance cache unavailable: {e:?}"));
            if self.nrc_error.is_some() {
                self.cfg.nrc = None;
            }
            need_restart = true;
        }
        let eff_restir = if self.cfg.nrc.is_some() {
            None
        } else {
            self.cfg.restir
        };
        let prev_restir = if prev.nrc.is_some() {
            None
        } else {
            prev.restir
        };
        if prev_restir != eff_restir || prev.nrc != self.cfg.nrc {
            self.renderer.set_restir(eff_restir);
            need_restart = true;
        }
        if prev.stylized != self.cfg.stylized {
            need_restart = true;
        }
        if prev.temporal != self.cfg.temporal {
            self.temporal_acc.reset();
            self.last_linear.clear();
            need_display = true;
        }
        if prev.engine != self.cfg.engine {
            if self.cfg.engine == Engine::Aerion {
                self.aerion.remaining_frames =
                    self.aerion.settle_frames(self.cfg.aerion_gi.enabled);
                need_display = true;
            } else {
                need_restart = true;
            }
        }
        if prev.aerion_temporal != self.cfg.aerion_temporal
            || prev.aerion_gi != self.cfg.aerion_gi
            || prev.aerion_gpu_culling != self.cfg.aerion_gpu_culling
        {
            self.aerion.temporal = self.cfg.aerion_temporal;
            if let Some(r) = self.aerion.renderer.as_mut() {
                r.reset_temporal_history();
            }
            self.aerion.remaining_frames = self.aerion.settle_frames(self.cfg.aerion_gi.enabled);
            need_display = true;
        }
        if prev.view != self.cfg.view
            || prev.tone_map != self.cfg.tone_map
            || prev.exposure != self.cfg.exposure
            || prev.grade != self.cfg.grade
            || prev.denoise != self.cfg.denoise
            || prev.paused != self.cfg.paused
        {
            if prev.grade != self.cfg.grade && self.cfg.engine == Engine::Aerion {
                self.aerion.remaining_frames = self.aerion.remaining_frames.max(1);
            }
            need_display = true;
        }

        let resized = self.sync_render_size();
        if need_restart && !resized {
            self.restart_acc();
        } else if need_display {
            self.display_dirty = true;
        }
    }

    fn apply_camera(
        &mut self,
        cam: Camera,
        prev_cam: Option<(Camera, FrameTime)>,
        frame_time: Option<FrameTime>,
        reset_aerion_temporal: bool,
        record_temporal: bool,
    ) {
        if reset_aerion_temporal && let Some(r) = self.aerion.renderer.as_mut() {
            r.reset_temporal_history();
        }
        if record_temporal
            && self.cfg.temporal
            && self.cfg.shutter <= 0.0
            && !self.last_linear.is_empty()
            && !self.aov_stale
        {
            self.temporal_acc.record(
                self.render_w as usize,
                self.render_h as usize,
                &self.last_linear,
                &self.normals,
                &self.aov,
            );
        }

        if let (Some((pc, ft0)), Some(ft1)) = (prev_cam, frame_time) {
            self.scene.set_camera(pc);
            self.scene.set_frame_time(ft0);
            self.scene.advance_frame(ft1);
            self.scene.set_camera(cam);
            let changes = self.scene.take_changes();
            if let Err(e) = self.renderer.update(&self.scene, &changes) {
                eprintln!("update: {e:?}");
            }
            self.sync_aerion_changes(&changes);
            self.temporal_acc.reset();
        } else if let Some(ft1) = frame_time {
            self.scene.advance_frame(ft1);
            self.scene.set_camera(cam);
            let changes = self.scene.take_changes();
            if let Err(e) = self.renderer.update(&self.scene, &changes) {
                eprintln!("update: {e:?}");
            }
            self.sync_aerion_changes(&changes);
        } else {
            self.scene.set_camera(cam);
            self.renderer.set_camera(&cam);
            let changes = self.scene.take_changes();
            self.sync_aerion_changes(&changes);
        }

        let resized = self.sync_render_size();
        if !resized {
            self.restart_acc();
        }
    }

    #[allow(clippy::too_many_arguments)]
    fn apply_seek_animation(
        &mut self,
        time: f32,
        fps: f32,
        shutter: f32,
        lens_fov: f32,
        lens_aperture: f32,
        focus_locked: bool,
        focus_distance: f32,
    ) {
        let Some(anim) = self.animation.clone() else {
            return;
        };
        let dur = anim.duration();
        let t = if dur > 0.0 { time.clamp(0.0, dur) } else { 0.0 };
        let dt = 1.0 / fps.max(1.0);
        let frame = (t * fps).round() as u32;
        let restore_lens = |scene: &mut Scene| {
            let mut c = *scene.camera();
            c.vertical_fov = lens_fov;
            c.aperture_radius = lens_aperture;
            if !focus_locked {
                c.focus_distance = focus_distance.max(1e-3);
            }
            scene.set_camera(c);
        };
        if self.cfg.temporal && shutter <= 0.0 && !self.last_linear.is_empty() && !self.aov_stale {
            self.temporal_acc.record(
                self.render_w as usize,
                self.render_h as usize,
                &self.last_linear,
                &self.normals,
                &self.aov,
            );
        }
        if shutter > 0.0 {
            let half = 0.5 * shutter * dt;
            anim.apply(&mut self.scene, (t - half).max(0.0));
            restore_lens(&mut self.scene);
            self.scene
                .set_frame_time(FrameTime::at(frame, (t - half).max(0.0)));
            self.scene
                .advance_frame(FrameTime::at(frame, t).with_shutter(-half, half));
            anim.apply(&mut self.scene, (t + half).min(dur));
            restore_lens(&mut self.scene);
            self.temporal_acc.reset();
        } else if self.cfg.restir.is_some() || self.cfg.temporal {
            self.scene.advance_frame(FrameTime::at(frame, t));
            anim.apply(&mut self.scene, t);
            restore_lens(&mut self.scene);
        } else {
            self.scene.reset_temporal_history();
            self.scene.set_frame_time(FrameTime::at(frame, t));
            anim.apply(&mut self.scene, t);
            restore_lens(&mut self.scene);
        }
        let changes = self.scene.take_changes();
        let motion_only =
            !changes.geometry && !changes.instance_materials && changes.materials.is_empty();
        if !motion_only {
            self.temporal_acc.reset();
        }
        if let Err(e) = self.renderer.update(&self.scene, &changes) {
            eprintln!("update: {e:?}");
        }
        self.sync_aerion_changes(&changes);
        if self.cfg.engine == Engine::Aerion {
            return;
        }
        let resized = self.sync_render_size();
        if !resized
            && self.cfg.engine == Engine::VerionPt
            && self.cfg.restir.is_some()
            && self.cfg.nrc.is_none()
            && shutter <= 0.0
            && motion_only
            && self.acc.samples() > 0
            && let Ok(mut next) =
                self.renderer
                    .new_accumulation(self.render_w, self.render_h, self.cfg.stylized)
        {
            if let Err(e) = self.renderer.reproject_restir(&self.acc, &mut next) {
                eprintln!("restir reproject: {e:?}");
            }
            self.acc = next;
            self.denoised = None;
            self.active = (self.render_w * self.render_h) as usize;
            self.aov_stale = true;
            self.display_dirty = true;
            return;
        }
        if !resized {
            self.restart_acc();
        }
    }

    fn apply_sync_shutter(&mut self, shutter: f32, fps: f32, clear_history: bool) {
        if clear_history || shutter <= 0.0 {
            self.scene.reset_temporal_history();
            let ft = self.scene.frame_time();
            self.scene.set_frame_time(FrameTime::at(ft.frame, ft.time));
        } else if let Some(prev) = self.scene.prev_frame() {
            let dt = (self.scene.frame_time().time - prev.frame_time.time)
                .abs()
                .max(1.0 / fps.max(1.0));
            let ft = self.scene.frame_time();
            self.scene
                .set_frame_time(FrameTime::at(ft.frame, ft.time).with_shutter(0.0, shutter * dt));
        }
        let changes = self.scene.take_changes();
        self.apply_scene_changes(&changes);
    }

    fn step_once(&mut self) {
        if self.cfg.engine == Engine::Aerion {
            if !self.cfg.paused && (self.aerion.remaining_frames > 0 || self.cfg.anim_playing) {
                self.render_aerion_frame();
            } else if self.display_dirty {
                if self.cfg.view != View::Beauty && self.aov_stale {
                    self.fetch_aovs();
                }
                self.publish_frame();
            }
            return;
        }

        // Ensure first-hit AOVs when needed (after motion settles or for stylized / non-beauty views).
        if self.aov_stale
            && (!self.cfg.interactive || self.cfg.stylized || self.cfg.view != View::Beauty)
        {
            self.fetch_aovs();
        }

        let mut sampled = false;
        if !self.cfg.paused && !self.done() {
            let chunk = if self.cfg.interactive {
                1
            } else {
                self.chunk.round() as u32
            };
            let n = chunk.min(self.cfg.max_spp - self.acc.samples()).max(1);
            let started = Instant::now();
            match self.renderer.accumulate(&mut self.acc, n) {
                Ok(()) => {
                    self.active = self.acc.active_pixels();
                    sampled = true;
                }
                Err(e) => eprintln!("render: {e:?}"),
            }
            let took = started.elapsed().as_secs_f32().max(1e-4);
            if !self.cfg.interactive {
                let fit = n as f32 * FRAME_BUDGET / took;
                self.chunk = (self.chunk * 0.7 + fit * 0.3).clamp(1.0, MAX_CHUNK);
            }
            let inst_rate = n as f32 / took;
            self.spp_rate = if self.spp_rate <= 0.0 {
                inst_rate
            } else {
                self.spp_rate * 0.75 + inst_rate * 0.25
            };
        }

        let spp = self.acc.samples();
        let wait = Duration::from_millis((u64::from(spp) / 2).clamp(25, 350));
        let due = self.display_dirty
            || self.cfg.interactive
            || self.done()
            || self.cfg.paused
            || self.last_publish.elapsed() >= wait;

        if due && (sampled || self.display_dirty) {
            self.publish_frame();
        } else if sampled {
            // Send lightweight progress tick without full image readback.
            self.publish_metrics_only();
        }
    }

    fn render_aerion_frame(&mut self) {
        if self.aerion.renderer.is_none() {
            match AerionRenderer::new(&self.aerion.ctx) {
                Ok(r) => self.aerion.renderer = Some(r),
                Err(e) => {
                    eprintln!("aerion init: {e:?}");
                    self.aerion.remaining_frames = 0;
                    return;
                }
            }
        }
        if self.aerion.scene.is_none() || self.aerion.scene_dirty {
            match AerionRenderScene::from_scene(&self.aerion.ctx, &self.scene) {
                Ok((rs, _)) => {
                    self.aerion.scene = Some(rs);
                    self.aerion.scene_dirty = false;
                }
                Err(e) => {
                    eprintln!("aerion scene: {e:?}");
                    self.aerion.remaining_frames = 0;
                    return;
                }
            }
        }
        let Some(rscene) = self.aerion.scene.as_ref() else {
            return;
        };
        let Some(renderer) = self.aerion.renderer.as_mut() else {
            return;
        };
        let mut opts = aerion_core::RenderOptions::new(self.render_w, self.render_h);
        opts.stylized = self.cfg.stylized;
        opts.multiscatter = self.cfg.multiscatter;
        opts.temporal = self.aerion.temporal;
        opts.gi = self.cfg.aerion_gi;
        opts.gpu_culling = self.cfg.aerion_gpu_culling;
        opts.hiz_culling = self.cfg.aerion_gpu_culling;
        opts.anti_aliasing = true;
        opts.grade = post_grade(&self.cfg.grade);
        match renderer.render(rscene, &self.scene, opts) {
            Ok(timings) => {
                let gpu_ms = timings.total_gpu_ms;
                self.aerion.cull_stats = renderer.last_cull_stats();
                self.aerion.timings = Some(timings);
                self.aerion.beauty = renderer.read_beauty();
                if self.aerion.scheduler.record_and_adjust(
                    gpu_ms,
                    self.cfg.aerion_adaptive,
                    &mut self.aerion.temporal,
                ) {
                    let settle = if self.aerion.temporal.enabled || self.cfg.aerion_gi.enabled {
                        AERION_SETTLE_FRAMES
                    } else {
                        1
                    };
                    self.aerion.remaining_frames = self.aerion.remaining_frames.max(settle);
                }
                self.aerion.remaining_frames = self.aerion.remaining_frames.saturating_sub(1);
                let pixels = self.render_w as usize * self.render_h as usize;
                let need_aovs = self.cfg.view != View::Beauty
                    || self.aov.depth.len() != pixels
                    || self.aerion.remaining_frames == 0;
                if need_aovs {
                    if let Some((n, a)) = renderer.read_aovs() {
                        self.normals = n;
                        self.aov = a;
                        self.aov_stale = false;
                        self.pick_dirty = true;
                    }
                } else {
                    self.aov_stale = true;
                }
                self.publish_frame();
            }
            Err(e) => {
                eprintln!("aerion render: {e:?}");
                self.aerion.remaining_frames = 0;
            }
        }
    }

    fn beauty_inputs(&mut self) -> (Vec<[f32; 3]>, Option<LightingAovs>) {
        let lighting = || {
            if self.cfg.stylized {
                self.acc.lighting()
            } else {
                None
            }
        };
        if !self.denoise_ready() {
            return (self.acc.mean(), lighting());
        }
        let spp = self.acc.samples();
        if let Some((at, b, l)) = &self.denoised
            && *at == spp
        {
            return (b.clone(), l.clone());
        }
        let (mut beauty, mut light) = (self.acc.mean(), lighting());
        let d = self
            .denoiser
            .get_or_insert_with(|| verion_denoise::Denoiser::load().map_err(|e| e.to_string()));
        if let Ok(d) = d {
            let aux = verion_denoise::Aux {
                albedo: (!self.aov.albedo.is_empty()).then_some(&self.aov.albedo),
                normal: (!self.normals.is_empty()).then_some(&self.normals),
            };
            let (w, h) = (self.render_w as usize, self.render_h as usize);
            let result = match light.as_mut() {
                Some(l) => l.denoise_radiance(|planes| d.denoise_many(planes, aux, w, h)),
                None => d.denoise(&mut beauty, aux, w, h),
            };
            if let Err(e) = result {
                eprintln!("denoise: {e}");
            }
        }
        self.denoised = Some((spp, beauty.clone(), light.clone()));
        (beauty, light)
    }

    fn linear_image(&mut self) -> Vec<[f32; 3]> {
        let pixels = self.render_w as usize * self.render_h as usize;
        match self.cfg.view {
            View::Albedo => {
                if self.aov.albedo.len() == pixels {
                    self.aov.albedo.clone()
                } else {
                    vec![[0.0; 3]; pixels]
                }
            }
            View::Normal => {
                if self.normals.len() == pixels {
                    self.normals
                        .iter()
                        .map(|n| n.map(|v| v * 0.5 + 0.5))
                        .collect()
                } else {
                    vec![[0.5; 3]; pixels]
                }
            }
            View::Samples => {
                let max = self.cfg.max_spp.max(1) as f32;
                match self.acc.sample_counts() {
                    Some(n) if n.len() == pixels => {
                        n.iter().map(|&n| [n as f32 / max; 3]).collect()
                    }
                    _ => vec![[self.acc.samples() as f32 / max; 3]; pixels],
                }
            }
            View::Depth => {
                if self.aov.depth.len() == pixels {
                    let far = self.aov.depth.iter().copied().fold(0.0, f32::max).max(1e-6);
                    self.aov.depth.iter().map(|d| [d / far; 3]).collect()
                } else {
                    vec![[0.0; 3]; pixels]
                }
            }
            View::Beauty => {
                if self.cfg.engine == Engine::Aerion {
                    return if self.aerion.beauty.len() == pixels {
                        self.aerion.beauty.clone()
                    } else {
                        vec![[0.0; 3]; pixels]
                    };
                }
                if self.cfg.stylized && !self.denoise_ready() && self.acc.samples() > 0 {
                    let grade = post_grade(&self.cfg.grade);
                    match self
                        .renderer
                        .render_stylized(&mut self.acc, &self.scene, &grade)
                    {
                        Ok(mut b) => {
                            if self.cfg.temporal
                                && self.cfg.shutter <= 0.0
                                && !self.aov_stale
                                && self.acc.samples() <= 8
                            {
                                self.temporal_acc.blend_with_history(
                                    self.render_w as usize,
                                    self.render_h as usize,
                                    &mut b,
                                    &self.normals,
                                    &self.aov,
                                    self.cfg.temporal_cfg,
                                    false,
                                );
                            }
                            self.last_linear = b.clone();
                            return b;
                        }
                        Err(e) => eprintln!("stylize: {e:?}"),
                    }
                }
                let (mut beauty, lighting) = self.beauty_inputs();
                if let (true, Some(l)) = (self.cfg.stylized, lighting)
                    && self.normals.len() == pixels
                    && self.aov.depth.len() == pixels
                {
                    let instance_transforms: Vec<_> =
                        self.scene.instances().iter().map(|i| i.transform).collect();
                    beauty = verion_stylization::stylize_image(
                        self.scene.materials(),
                        &Frame {
                            direct_diffuse: &l.direct_diffuse,
                            indirect_diffuse: &l.indirect_diffuse,
                            specular: &l.specular,
                            transmission: &l.transmission,
                            emission: &l.emission,
                            light_u: &l.light_u,
                            light_response: &l.light_response,
                            light_s: &l.light_s,
                            light_dir: &l.light_dir,
                            light_lit: &l.light_lit,
                            normal: &self.normals,
                            albedo: &self.aov.albedo,
                            depth: &self.aov.depth,
                            material_id: &self.aov.material_id,
                            uv: &self.aov.uv,
                            face_sdf: &self.aov.face_sdf,
                            tangent: &self.aov.tangent,
                            object_id: &self.aov.object_id,
                            instance_transforms: &instance_transforms,
                            images: self.scene.images(),
                            camera: *self.scene.camera(),
                            width: self.render_w as usize,
                        },
                    );
                    verion_stylization::outline(
                        self.scene.materials(),
                        &PostFrame {
                            width: self.render_w as usize,
                            depth: &self.aov.depth,
                            normal: &self.normals,
                            object_id: &self.aov.object_id,
                            material_id: &self.aov.material_id,
                            coverage: &self.aov.coverage,
                            uv: &self.aov.uv,
                            images: self.scene.images(),
                        },
                        &mut beauty,
                    );
                    verion_stylization::color_grade(&mut beauty, &self.cfg.grade);
                }
                if self.cfg.temporal
                    && self.cfg.shutter <= 0.0
                    && !self.aov_stale
                    && self.acc.samples() > 0
                    && (self.acc.samples() <= 8 || self.cfg.anim_playing)
                {
                    self.temporal_acc.blend_with_history(
                        self.render_w as usize,
                        self.render_h as usize,
                        &mut beauty,
                        &self.normals,
                        &self.aov,
                        self.cfg.temporal_cfg,
                        self.denoise_ready(),
                    );
                }
                if self.acc.samples() > 0 {
                    self.last_linear = beauty.clone();
                }
                beauty
            }
        }
    }

    fn publish_frame(&mut self) {
        self.display_dirty = false;
        // Skip blank 0-sample beauty frames so the UI keeps showing the previous image until
        // sample 1 lands (no black flash while orbiting).
        if self.cfg.engine != Engine::Aerion
            && self.cfg.view == View::Beauty
            && self.acc.samples() == 0
        {
            self.publish_metrics_only();
            return;
        }
        let display = OutputTransform {
            target: verion_scene::ColorSpace::LinearRec709,
            tone_map: self.cfg.tone_map,
            oetf: Oetf::Srgb,
        };
        let space = self.scene.working_space();
        let mut lin = self.linear_image();
        if self.cfg.view == View::Beauty && self.cfg.exposure != 0.0 {
            let gain = self.cfg.exposure.exp2();
            for p in &mut lin {
                *p = p.map(|v| v * gain);
            }
        }
        let rgb: Vec<u8> = lin
            .iter()
            .flat_map(|p| display.apply(space, *p).map(|v| (v * 255.0 + 0.5) as u8))
            .collect();
        let pick = self.take_pick_buffers();
        let _ = self.out_tx.send(FrameOutput {
            width: self.render_w,
            height: self.render_h,
            is_preview: self.is_preview,
            rgb: Some(rgb),
            linear: Some(lin),
            pick,
            samples: self.acc.samples(),
            gpu_seconds: self.acc.gpu_seconds(),
            active_pixels: self.active,
            spp_rate: self.spp_rate,
            aerion_timings: self.aerion.timings.clone(),
            aerion_cull_stats: self.aerion.cull_stats,
            aerion_render_scale: self.aerion.temporal.render_scale,
            nrc_error: self.nrc_error.clone(),
            denoise_error: self
                .denoiser
                .as_ref()
                .and_then(|r| r.as_ref().err().cloned()),
        });
        self.last_publish = Instant::now();
        if let Some(ctx) = &self.egui_ctx {
            ctx.request_repaint();
        }
    }

    fn publish_metrics_only(&mut self) {
        let pick = self.take_pick_buffers();
        let _ = self.out_tx.send(FrameOutput {
            width: self.render_w,
            height: self.render_h,
            is_preview: self.is_preview,
            rgb: None,
            linear: None,
            pick,
            samples: self.acc.samples(),
            gpu_seconds: self.acc.gpu_seconds(),
            active_pixels: self.active,
            spp_rate: self.spp_rate,
            aerion_timings: self.aerion.timings.clone(),
            aerion_cull_stats: self.aerion.cull_stats,
            aerion_render_scale: self.aerion.temporal.render_scale,
            nrc_error: self.nrc_error.clone(),
            denoise_error: self
                .denoiser
                .as_ref()
                .and_then(|r| r.as_ref().err().cloned()),
        });
        if let Some(ctx) = &self.egui_ctx {
            ctx.request_repaint();
        }
    }

    fn take_pick_buffers(&mut self) -> Option<PickBuffers> {
        if !self.pick_dirty {
            return None;
        }
        let pixels = self.render_w as usize * self.render_h as usize;
        if self.normals.len() != pixels || self.aov.depth.len() != pixels {
            return None;
        }
        self.pick_dirty = false;
        Some(PickBuffers {
            width: self.render_w,
            height: self.render_h,
            normals: self.normals.clone(),
            depth: self.aov.depth.clone(),
            material_id: self.aov.material_id.clone(),
            object_id: self.aov.object_id.clone(),
        })
    }
}

fn post_grade(g: &ColorGrade) -> verion_gpu::PostGrade {
    verion_gpu::PostGrade {
        exposure: g.exposure,
        saturation: g.saturation,
        white_balance: g.white_balance,
        bloom_intensity: g.bloom_intensity,
        bloom_threshold: g.bloom_threshold,
        bloom_radius: g.bloom_radius,
        chromatic_aberration: g.chromatic_aberration,
        contrast: g.contrast,
        vignette_intensity: g.vignette_intensity,
        vignette_smoothness: g.vignette_smoothness,
        grain_intensity: g.grain_intensity,
        sharpen: g.sharpen,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use verion_scene::{BaseBsdf, IDENTITY, Mesh};

    #[test]
    fn worker_renders_preview_and_refines_to_full_resolution() {
        let mut scene = Scene::new();
        let mat = scene.add_material(Material {
            base: BaseBsdf {
                base_color: [0.8, 0.8, 0.8],
                ..BaseBsdf::default()
            },
            ..Material::default()
        });
        let quad = scene.add_mesh(
            Mesh::new(
                vec![
                    [-1.0, -1.0, 0.0],
                    [1.0, -1.0, 0.0],
                    [1.0, 1.0, 0.0],
                    [-1.0, 1.0, 0.0],
                ],
                None,
                None,
                vec![0, 1, 2, 0, 2, 3],
            )
            .unwrap(),
        );
        scene
            .add_instance(Instance {
                mesh: quad,
                material: mat,
                transform: IDENTITY,
            })
            .unwrap();
        scene.add_light(Light::Environment { color: [0.5; 3] });
        scene.set_camera(Camera {
            transform: [
                [1.0, 0.0, 0.0, 0.0],
                [0.0, 1.0, 0.0, 0.0],
                [0.0, 0.0, 1.0, 3.0],
            ],
            ..Camera::default()
        });

        let mut cfg = WorkerConfig {
            width: 128,
            height: 128,
            max_spp: 4,
            engine: Engine::VerionRt,
            view: View::Beauty,
            stylized: false,
            multiscatter: true,
            integrator: Integrator::Megakernel,
            adaptive: None,
            path_config: PathConfig::default(),
            vcm_config: VcmConfig::default(),
            restir: None,
            temporal: false,
            temporal_cfg: verion_render::TemporalSettings::default(),
            nrc: None,
            denoise: false,
            paused: false,
            grade: ColorGrade::default(),
            tone_map: ToneMap::AgX,
            exposure: 0.0,
            shutter: 0.0,
            anim_playing: false,
            interactive_preview: true,
            interactive: true,
            aerion_temporal: aerion_core::TemporalOptions::default(),
            aerion_gi: aerion_core::GiOptions::default(),
            aerion_adaptive: aerion_core::AdaptiveQualityOptions::default(),
            aerion_gpu_culling: true,
        };

        let worker = match RenderWorker::spawn(scene, None, cfg.clone()) {
            Ok(w) => w,
            Err(e) if e.contains("GPU ray tracing is required") => return,
            Err(e) => panic!("worker spawn failed: {e}"),
        };

        // 1) Interactive mode should produce a 0.5x preview frame (64x64).
        let deadline = Instant::now() + Duration::from_secs(10);
        let mut got_preview = false;
        while Instant::now() < deadline {
            if let Some(out) = worker.poll()
                && out.rgb.is_some()
                && out.is_preview
                && out.width == 64
                && out.height == 64
            {
                got_preview = true;
                break;
            }
            thread::sleep(Duration::from_millis(5));
        }
        assert!(got_preview, "expected 64x64 interactive preview frame");

        // 2) Settling interactive mode should refine at full 128x128 resolution.
        cfg.interactive = false;
        worker.send(WorkerCmd::SetConfig(Box::new(cfg)));
        let deadline = Instant::now() + Duration::from_secs(10);
        let mut got_full = false;
        while Instant::now() < deadline {
            if let Some(out) = worker.poll()
                && out.rgb.is_some()
                && !out.is_preview
                && out.width == 128
                && out.height == 128
                && out.samples >= 1
            {
                got_full = true;
                break;
            }
            thread::sleep(Duration::from_millis(5));
        }
        assert!(got_full, "expected 128x128 full-resolution refined frame");
    }
}
