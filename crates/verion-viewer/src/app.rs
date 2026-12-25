use std::{
    path::PathBuf,
    time::{Duration, Instant},
};

use eframe::egui::{self, Align, Align2, Color32, Key, Layout, PointerButton, RichText};
use egui_material_icons::icons::*;
use verion_gpu::{Adaptive, Integrator, NrcSettings, PathConfig, Restir, VcmConfig};

use verion_render_io::SceneAnimation;
use verion_scene::{Camera, FrameTime, Light, Material, OutputTransform, Scene, ToneMap};
use verion_stylization::ColorGrade;

use crate::{
    material_ui::{self, Clipboard},
    theme::{ACCENT, BACKGROUND, BORDER, MUTED, SUCCESS, WARNING},
    widgets::{self, kv, section},
    worker::{Engine, FrameOutput, PickBuffers, RenderWorker, View, WorkerCmd, WorkerConfig},
};

#[derive(clap::Parser, Debug)]
#[command(version, about = "Verion progressive viewer")]
pub struct Args {
    /// Input `.gltf` / `.glb`
    scene: PathBuf,
    /// Equirectangular environment map (`.hdr` / `.exr`) used as the sky light
    #[arg(long)]
    hdri: Option<PathBuf>,
    /// Initial render size; it follows the window afterwards
    #[arg(long, default_value_t = 512)]
    width: u32,
    #[arg(long, default_value_t = 384)]
    height: u32,
    /// Stop accumulating at this many samples per pixel
    #[arg(long, default_value_t = 1024)]
    max_spp: u32,
    /// Start in Verion RT bidirectional VCM caustic mode instead of Verion PT
    #[arg(long, default_value_t = false)]
    rt: bool,
    /// Start in Aerion real-time mode instead of Verion progressive path tracing
    #[arg(long, default_value_t = false)]
    aerion: bool,
}

/// Longest side of the render. The accumulation is read back to the CPU on the render worker, so
/// a bigger window does not mean a bigger render.
const MAX_SIDE: f32 = 1024.0;
const MIN_SIDE: f32 = 64.0;
/// A window resize re-renders only after the size has been stable this long.
const RESIZE_SETTLE: Duration = Duration::from_millis(300);
/// After this long without camera motion, interactive preview returns to full resolution and AOVs.
const MOTION_SETTLE: Duration = Duration::from_millis(180);
const DRAG_RAD_PER_PX: f32 = 0.005;

/// Orbit camera around `target`; the scene camera is rebuilt from it on every change.
#[derive(Clone, Copy)]
struct Orbit {
    target: [f32; 3],
    yaw: f32,
    pitch: f32,
    dist: f32,
}

type V3 = [f32; 3];

fn cross(a: V3, b: V3) -> V3 {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

fn normalize(v: V3) -> V3 {
    let n = v.iter().map(|c| c * c).sum::<f32>().sqrt().max(1e-12);
    v.map(|c| c / n)
}

impl Orbit {
    /// Orbits the point `focus_distance` ahead of the camera.
    fn from_camera(cam: &Camera) -> Self {
        let t = cam.transform;
        let z = [t[0][2], t[1][2], t[2][2]];
        let dist = cam.focus_distance.max(1e-3);
        Self {
            target: std::array::from_fn(|a| t[a][3] - z[a] * dist),
            yaw: z[0].atan2(z[2]),
            pitch: z[1].clamp(-1.0, 1.0).asin(),
            dist,
        }
    }

    /// Puts the pivot on the view axis at the depth of `center`, so orbiting keeps turning around
    /// the scene after the eye has moved. A center behind the camera leaves the pivot alone.
    fn repivot(&mut self, center: Option<V3>) {
        let Some(c) = center else { return };
        let (_, _, z) = self.axes();
        let eye = self.eye();
        let along: f32 = (0..3).map(|a| (eye[a] - c[a]) * z[a]).sum();
        if along > 1e-3 {
            self.target = std::array::from_fn(|a| eye[a] - z[a] * along);
            self.dist = along;
        }
    }

    /// Orbits the scene's bounding-box center, measured along the view.
    fn about(cam: &Camera, center: Option<V3>) -> Self {
        let mut o = Self::from_camera(cam);
        o.repivot(center);
        o
    }

    /// Right, up and back axes of the camera.
    fn axes(&self) -> (V3, V3, V3) {
        let (sy, cy) = self.yaw.sin_cos();
        let (sp, cp) = self.pitch.sin_cos();
        let z = [cp * sy, sp, cp * cy];
        let x = normalize([z[2], 0.0, -z[0]]); // up (0,1,0) x z
        (x, cross(z, x), z)
    }

    fn eye(&self) -> V3 {
        let (_, _, z) = self.axes();
        std::array::from_fn(|a| self.target[a] + z[a] * self.dist)
    }

    fn camera(&self, base: &Camera) -> Camera {
        let (x, y, z) = self.axes();
        let mut cam = *base;
        for a in 0..3 {
            cam.transform[a] = [x[a], y[a], z[a], self.target[a] + z[a] * self.dist];
        }
        cam.focus_distance = self.dist;
        cam
    }

    fn orbit(&mut self, dx: f32, dy: f32) {
        self.yaw -= dx * DRAG_RAD_PER_PX;
        self.pitch = (self.pitch + dy * DRAG_RAD_PER_PX).clamp(-1.5, 1.5);
    }

    /// Turns the view with the eye fixed.
    fn look(&mut self, dx: f32, dy: f32) {
        let eye = self.eye();
        self.orbit(dx, dy);
        let (_, _, z) = self.axes();
        self.target = std::array::from_fn(|a| eye[a] - z[a] * self.dist);
    }

    /// Slides along the image plane.
    fn pan(&mut self, right: f32, up: f32) {
        let (x, y, _) = self.axes();
        for a in 0..3 {
            self.target[a] += x[a] * right + y[a] * up;
        }
    }

    /// Fly: forward along the view, sideways, and along world up.
    fn walk(&mut self, forward: f32, right: f32, up: f32) {
        let (x, _, z) = self.axes();
        for a in 0..3 {
            self.target[a] += x[a] * right - z[a] * forward + if a == 1 { up } else { 0.0 };
        }
    }
}

const VIEWS: [(View, &str, &str); 5] = [
    (View::Beauty, "Beauty", "1"),
    (View::Albedo, "Albedo", "2"),
    (View::Normal, "Normal", "3"),
    (View::Depth, "Depth", "4"),
    (View::Samples, "Samples", "5"),
];

struct Stats {
    meshes: usize,
    instances: usize,
    triangles: usize,
    vertices: usize,
    images: usize,
}

struct AerionUiState {
    temporal: aerion_core::TemporalOptions,
    gi: aerion_core::GiOptions,
    adaptive: aerion_core::AdaptiveQualityOptions,
    gpu_culling: bool,
    cull_stats: aerion_core::CullStats,
    timings: Option<aerion_core::FrameTimings>,
}

pub struct App {
    scene: Scene,
    worker: RenderWorker,
    worker_ctx_sent: bool,
    config_dirty: bool,
    width: u32,
    height: u32,
    max_spp: u32,
    engine: Engine,
    aerion: AerionUiState,
    view: View,
    stylized: bool,
    multiscatter: bool,
    integrator: Integrator,
    /// Per-pixel adaptive sampling (REQ-ACC-007), with its threshold kept while off.
    adaptive: bool,
    adaptive_threshold: f32,
    adaptive_min_spp: u32,
    /// Path bounce & variance controls.
    path_config: PathConfig,
    vcm_config: VcmConfig,
    /// ReSTIR DI (REQ-ACC-002): faster to a clean image with many emitters; biased, so not physical.
    restir: bool,
    restir_cfg: Restir,
    /// Screen-space temporal stabilization (M8 item 4, opt-in, non-physical, disabled under shutter).
    temporal: bool,
    temporal_cfg: verion_render::TemporalSettings,
    /// Neural radiance cache (M7): learns the indirect light; opt-in, biased, excludes ReSTIR.
    nrc: bool,
    nrc_cfg: NrcSettings,
    nrc_error: Option<String>,
    /// Render at 0.5x resolution while orbiting/flying in Verion PT / RT for 4x faster feedback.
    interactive_preview: bool,
    was_interactive: bool,
    /// Progress mirrored from the render worker.
    samples: u32,
    gpu_seconds: f64,
    active: usize,
    /// Denoise the finished (or paused) accumulation with OIDN (ADR-0013) on the worker thread.
    denoise: bool,
    denoise_error: Option<String>,
    paused: bool,
    grade: ColorGrade,
    /// View-only tone mapper for display.
    tone_map: ToneMap,
    /// View-only gain in stops for the beauty pass.
    exposure: f32,
    texture: Option<egui::TextureHandle>,
    shown_w: u32,
    shown_h: u32,
    shown_is_preview: bool,
    /// What the texture shows, linear, for the pixel readout.
    shown: Vec<[f32; 3]>,
    /// Latest first-hit AOV subset for hover readout & click-to-pick.
    pick: Option<PickBuffers>,
    /// Normalized viewport hover UV `(u, v)` in `[0, 1)`.
    hover: Option<(f32, f32)>,
    orbit: Orbit,
    home: Camera,
    /// When true, `focus_distance` tracks `orbit.dist`; unlock for independent DoF focus.
    focus_locked: bool,
    focus_distance: f32,
    /// Shutter open fraction in `0..=1` for physical camera motion blur (0 = off, 0.5 = 180 deg).
    shutter: f32,
    /// Animation clip imported from glTF (if present), plus timeline playback state.
    animation: Option<SceneAnimation>,
    anim_time: f32,
    anim_fps: f32,
    anim_playing: bool,
    frame_counter: u32,
    /// Bounding-box center and half-diagonal of the instances.
    bounds: Option<(V3, f32)>,
    /// Last camera motion timestamp (drives interactive 0.5x preview & motion-blur settle).
    last_move: Instant,
    material: usize,
    instance: usize,
    original_materials: Vec<Material>,
    clipboard: Clipboard,
    /// A window size waiting to settle before the render follows it.
    pending_size: Option<((u32, u32), Instant)>,
    stats: Stats,
    /// Fly speed in view distances per second.
    speed: f32,
    show_panels: bool,
    show_help: bool,
    spp_rate: f32,
    last_tick: Instant,
    fps: f32,
}

fn resolve_hdri(scene: &mut Scene, args: &Args) -> Result<(), String> {
    if let Some(path) = &args.hdri {
        let image = verion_render_io::load_hdri(path, scene.working_space())
            .map_err(|e| format!("hdri {}: {e}", path.display()))?;
        let image = scene.add_image(image);
        scene.add_light(Light::EnvironmentMap { image, scale: 1.0 });
    }
    Ok(())
}

impl App {
    pub fn new(args: &Args) -> Result<Self, String> {
        if args.width == 0 || args.height == 0 {
            return Err("width and height must be at least 1".into());
        }
        let import =
            verion_render_io::load_gltf_in(&args.scene, verion_scene::ColorSpace::LinearRec709)
                .map_err(|e| format!("load {}: {e}", args.scene.display()))?;
        for w in &import.warnings {
            eprintln!("warning: {w}");
        }
        let mut scene = import.scene;
        let animation = import.animation;
        if *scene.camera() == Camera::default() {
            scene.frame_camera();
        }
        resolve_hdri(&mut scene, args)?;
        let engine = if args.aerion {
            Engine::Aerion
        } else if args.rt {
            Engine::VerionRt
        } else {
            Engine::VerionPt
        };
        let aerion = AerionUiState {
            temporal: aerion_core::TemporalOptions {
                enabled: true,
                jitter: false,
                max_history: 16,
                atrous_iterations: 1,
                render_scale: 1.0,
            },
            gi: aerion_core::GiOptions {
                enabled: true,
                ..aerion_core::GiOptions::default()
            },
            adaptive: aerion_core::AdaptiveQualityOptions::default(),
            gpu_culling: true,
            cull_stats: aerion_core::CullStats::default(),
            timings: None,
        };
        let (w, h) = (args.width, args.height);
        let init_cfg = WorkerConfig {
            width: w,
            height: h,
            max_spp: args.max_spp,
            engine,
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
            interactive: false,
            aerion_temporal: aerion.temporal,
            aerion_gi: aerion.gi,
            aerion_adaptive: aerion.adaptive,
            aerion_gpu_culling: aerion.gpu_culling,
        };
        let worker = RenderWorker::spawn(scene.clone(), animation.clone(), init_cfg)?;
        let orbit = Orbit::about(scene.camera(), Self::scene_bounds(&scene).map(|b| b.0));
        let focus_distance = scene.camera().focus_distance.max(0.01);
        let tris = |i: &verion_scene::Instance| scene.meshes()[i.mesh.index()].indices().len() / 3;
        let stats = Stats {
            meshes: scene.meshes().len(),
            instances: scene.instances().len(),
            triangles: scene.instances().iter().map(tris).sum(),
            vertices: scene
                .instances()
                .iter()
                .map(|i| scene.meshes()[i.mesh.index()].positions().len())
                .sum(),
            images: scene.images().len(),
        };
        Ok(Self {
            home: *scene.camera(),
            bounds: Self::scene_bounds(&scene),
            last_move: Instant::now() - MOTION_SETTLE,
            original_materials: scene.materials().to_vec(),
            scene,
            worker,
            worker_ctx_sent: false,
            config_dirty: false,
            width: w,
            height: h,
            max_spp: args.max_spp,
            engine,
            aerion,
            view: View::Beauty,
            stylized: false,
            multiscatter: true,
            integrator: Integrator::Megakernel,
            adaptive: false,
            adaptive_threshold: Adaptive::default().threshold,
            adaptive_min_spp: Adaptive::default().min_spp,
            path_config: PathConfig::default(),
            vcm_config: VcmConfig::default(),
            restir: false,
            restir_cfg: Restir::default(),
            temporal: false,
            temporal_cfg: verion_render::TemporalSettings::default(),
            nrc: false,
            nrc_cfg: NrcSettings::default(),
            nrc_error: None,
            interactive_preview: true,
            was_interactive: false,
            samples: 0,
            gpu_seconds: 0.0,
            active: (w * h) as usize,
            denoise: false,
            denoise_error: None,
            paused: false,
            grade: ColorGrade::default(),
            tone_map: ToneMap::AgX,
            exposure: 0.0,
            texture: None,
            shown_w: 0,
            shown_h: 0,
            shown_is_preview: false,
            shown: Vec::new(),
            pick: None,
            hover: None,
            orbit,
            focus_locked: true,
            focus_distance,
            shutter: 0.0,
            animation,
            anim_time: 0.0,
            anim_fps: 24.0,
            anim_playing: false,
            frame_counter: 0,
            material: 0,
            instance: 0,
            clipboard: None,
            pending_size: None,
            stats,
            speed: 1.0,
            show_panels: true,
            show_help: false,
            spp_rate: 0.0,
            last_tick: Instant::now(),
            fps: 60.0,
        })
    }

    fn is_aerion(&self) -> bool {
        self.engine == Engine::Aerion
    }

    fn worker_config(&self) -> WorkerConfig {
        WorkerConfig {
            width: self.width,
            height: self.height,
            max_spp: self.max_spp,
            engine: self.engine,
            view: self.view,
            stylized: self.stylized,
            multiscatter: self.multiscatter,
            integrator: self.integrator,
            adaptive: self.adaptive_setting(),
            path_config: self.path_config,
            vcm_config: self.vcm_config,
            restir: (self.restir && !self.nrc).then_some(self.restir_cfg),
            temporal: self.temporal,
            temporal_cfg: self.temporal_cfg,
            nrc: self.nrc.then_some(self.nrc_cfg),
            denoise: self.denoise,
            paused: self.paused,
            grade: self.grade,
            tone_map: self.tone_map,
            exposure: self.exposure,
            shutter: self.shutter,
            anim_playing: self.anim_playing,
            interactive_preview: self.interactive_preview,
            interactive: self.was_interactive,
            aerion_temporal: self.aerion.temporal,
            aerion_gi: self.aerion.gi,
            aerion_adaptive: self.aerion.adaptive,
            aerion_gpu_culling: self.aerion.gpu_culling,
        }
    }

    fn push_config(&mut self) {
        self.config_dirty = false;
        self.worker
            .send(WorkerCmd::SetConfig(Box::new(self.worker_config())));
    }

    fn flush_config(&mut self) {
        if self.config_dirty {
            self.push_config();
        }
    }

    fn set_engine(&mut self, engine: Engine) {
        if self.engine == engine {
            return;
        }
        self.engine = engine;
        self.samples = 0;
        self.config_dirty = true;
    }

    /// Extrapolates `prev_cam` backwards from `cur_cam` by `scale` while keeping the 3x3 rotation
    /// orthonormal, so high-refresh-rate interactive drags produce physical `1 / anim_fps` velocity.
    fn extrapolate_prev_camera(prev_cam: &Camera, cur_cam: &Camera, scale: f32) -> Camera {
        if scale <= 1.001 {
            return *prev_cam;
        }
        let mut out = *prev_cam;
        let col = |m: &[[f32; 4]; 3], c: usize| -> V3 { [m[0][c], m[1][c], m[2][c]] };
        let norm = |v: V3| -> V3 {
            let l = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt().max(1e-8);
            [v[0] / l, v[1] / l, v[2] / l]
        };
        let cross = |a: V3, b: V3| -> V3 {
            [
                a[1] * b[2] - a[2] * b[1],
                a[2] * b[0] - a[0] * b[2],
                a[0] * b[1] - a[1] * b[0],
            ]
        };
        let extrap = |c: usize| -> V3 {
            let p = col(&prev_cam.transform, c);
            let q = col(&cur_cam.transform, c);
            [
                q[0] - (q[0] - p[0]) * scale,
                q[1] - (q[1] - p[1]) * scale,
                q[2] - (q[2] - p[2]) * scale,
            ]
        };
        let z = norm(extrap(2));
        let y_raw = extrap(1);
        let x = norm(cross(y_raw, z));
        let y = cross(z, x);
        let pos = extrap(3);
        for r in 0..3 {
            out.transform[r][0] = x[r];
            out.transform[r][1] = y[r];
            out.transform[r][2] = z[r];
            out.transform[r][3] = pos[r];
        }
        out
    }

    /// Pushes the scene camera (orbit pose plus lens) asynchronously to the render worker.
    fn move_camera(&mut self) {
        let prev_cam = *self.scene.camera();
        let mut cam = self.orbit.camera(&prev_cam);
        if !self.focus_locked {
            cam.focus_distance = self.focus_distance.max(1e-3);
        } else {
            self.focus_distance = cam.focus_distance;
        }
        let mut reset_aerion_temporal = false;
        if self.engine == Engine::Aerion && self.shutter <= 0.0 {
            let cos_rot = prev_cam.transform[0][2] * cam.transform[0][2]
                + prev_cam.transform[1][2] * cam.transform[1][2]
                + prev_cam.transform[2][2] * cam.transform[2][2];
            let dx = cam.transform[0][3] - prev_cam.transform[0][3];
            let dy = cam.transform[1][3] - prev_cam.transform[1][3];
            let dz = cam.transform[2][3] - prev_cam.transform[2][3];
            let move_dist = (dx * dx + dy * dy + dz * dz).sqrt();
            if cos_rot < 0.992 || move_dist > self.orbit.dist.max(0.1) * 0.15 {
                reset_aerion_temporal = true;
            }
        }
        let (prev_pair, frame_time) = if self.shutter > 0.0 {
            let dt = 1.0 / self.anim_fps.max(1.0);
            let drag_dt = self
                .last_move
                .elapsed()
                .as_secs_f32()
                .clamp(1.0 / 240.0, dt);
            let vel_scale = (dt / drag_dt).clamp(1.0, 4.0);
            let scaled_prev = Self::extrapolate_prev_camera(&prev_cam, &cam, vel_scale);
            let f0 = self.frame_counter;
            let f1 = f0 + 1;
            self.frame_counter = f1;
            let ft0 = FrameTime::at(f0, f0 as f32 * dt);
            let ft1 = FrameTime::at(f1, f1 as f32 * dt).with_shutter(0.0, self.shutter * dt);
            self.scene.set_camera(scaled_prev);
            self.scene.set_frame_time(ft0);
            self.scene.advance_frame(ft1);
            self.scene.set_camera(cam);
            let _ = self.scene.take_changes();
            (Some((scaled_prev, ft0)), Some(ft1))
        } else if self.temporal || self.restir {
            let dt = 1.0 / self.anim_fps.max(1.0);
            let f1 = self.frame_counter + 1;
            self.frame_counter = f1;
            let ft1 = FrameTime::at(f1, f1 as f32 * dt);
            self.scene.advance_frame(ft1);
            self.scene.set_camera(cam);
            let _ = self.scene.take_changes();
            (None, Some(ft1))
        } else {
            self.scene.set_camera(cam);
            let _ = self.scene.take_changes();
            (None, None)
        };
        self.last_move = Instant::now();
        if !self.was_interactive {
            self.was_interactive = true;
            self.push_config();
        }
        self.samples = 0;
        self.worker.send(WorkerCmd::SetCamera {
            cam,
            prev_cam: prev_pair,
            frame_time,
            reset_aerion_temporal,
            record_temporal: self.temporal && self.shutter <= 0.0,
        });
    }

    /// Evaluates the glTF animation at `time` (seconds) on both UI scene copy and render worker.
    fn seek_animation(&mut self, time: f32) {
        let Some(anim) = self.animation.clone() else {
            return;
        };
        let dur = anim.duration();
        let t = if dur > 0.0 { time.clamp(0.0, dur) } else { 0.0 };
        self.anim_time = t;
        let lens = *self.scene.camera();
        anim.apply(&mut self.scene, t);
        let mut cam = *self.scene.camera();
        cam.vertical_fov = lens.vertical_fov;
        cam.aperture_radius = lens.aperture_radius;
        if !self.focus_locked {
            cam.focus_distance = self.focus_distance.max(1e-3);
        }
        self.scene.set_camera(cam);
        if cam.transform != lens.transform {
            self.orbit = Orbit::about(&cam, self.center());
        }
        let _ = self.scene.take_changes();
        self.samples = 0;
        self.worker.send(WorkerCmd::SeekAnimation {
            time: t,
            fps: self.anim_fps,
            shutter: self.shutter,
            lens_fov: lens.vertical_fov,
            lens_aperture: lens.aperture_radius,
            focus_locked: self.focus_locked,
            focus_distance: self.focus_distance,
        });
    }

    /// Updates the renderer's shutter fraction and clears `prev_frame` when motion blur is off.
    fn sync_shutter(&mut self) {
        if self.animation.is_some() {
            let t = self.anim_time;
            self.seek_animation(t);
            return;
        }
        let clear_history = self.shutter <= 0.0;
        if clear_history {
            self.scene.reset_temporal_history();
            let ft = self.scene.frame_time();
            self.scene.set_frame_time(FrameTime::at(ft.frame, ft.time));
        } else if let Some(prev) = self.scene.prev_frame() {
            let dt = (self.scene.frame_time().time - prev.frame_time.time)
                .abs()
                .max(1.0 / self.anim_fps.max(1.0));
            let ft = self.scene.frame_time();
            self.scene.set_frame_time(
                FrameTime::at(ft.frame, ft.time).with_shutter(0.0, self.shutter * dt),
            );
        }
        let _ = self.scene.take_changes();
        self.config_dirty = true;
        self.worker.send(WorkerCmd::SyncShutter {
            shutter: self.shutter,
            fps: self.anim_fps,
            clear_history,
        });
    }

    /// Center of the instances' bounding box in world space.
    fn scene_bounds(scene: &Scene) -> Option<(V3, f32)> {
        let (mut lo, mut hi) = ([f32::MAX; 3], [f32::MIN; 3]);
        for inst in scene.instances() {
            for p in scene.meshes()[inst.mesh.index()].positions() {
                for a in 0..3 {
                    let t = inst.transform[a];
                    let v = t[0] * p[0] + t[1] * p[1] + t[2] * p[2] + t[3];
                    lo[a] = lo[a].min(v);
                    hi[a] = hi[a].max(v);
                }
            }
        }
        (lo[0] <= hi[0]).then(|| {
            let center = std::array::from_fn(|a| (lo[a] + hi[a]) / 2.0);
            let radius = (0..3).map(|a| (hi[a] - lo[a]).powi(2)).sum::<f32>().sqrt() / 2.0;
            (center, radius)
        })
    }

    fn center(&self) -> Option<V3> {
        self.bounds.map(|b| b.0)
    }

    fn frame_scene(&mut self) {
        let lens = *self.scene.camera();
        self.scene.frame_camera();
        let mut cam = *self.scene.camera();
        (cam.vertical_fov, cam.aperture_radius) = (lens.vertical_fov, lens.aperture_radius);
        self.orbit = Orbit::about(&cam, self.center());
        self.scene.set_camera(cam);
        self.move_camera();
    }

    fn reset_camera(&mut self) {
        self.scene.set_camera(self.home);
        self.orbit = Orbit::about(&self.home, self.center());
        self.focus_locked = true;
        self.focus_distance = self.home.focus_distance.max(0.01);
        self.move_camera();
    }

    /// Follows the window once its size has been stable for `RESIZE_SETTLE`.
    fn follow_size(&mut self, ctx: &egui::Context, avail: egui::Vec2) {
        let max_side = if self.is_aerion() { 1920.0 } else { MAX_SIDE };
        let k = (max_side / avail.x.max(avail.y)).min(1.0);
        let size = (
            (avail.x * k).max(MIN_SIDE) as u32,
            (avail.y * k).max(MIN_SIDE) as u32,
        );
        if size == (self.width, self.height) {
            self.pending_size = None;
            return;
        }
        let since = match self.pending_size {
            Some((s, t)) if s == size => t,
            _ => Instant::now(),
        };
        self.pending_size = Some((size, since));
        if since.elapsed() >= RESIZE_SETTLE {
            (self.width, self.height) = size;
            self.pending_size = None;
            self.samples = 0;
            self.gpu_seconds = 0.0;
            self.config_dirty = true;
        } else {
            ctx.request_repaint_after(RESIZE_SETTLE / 3);
        }
    }

    fn restart(&mut self) {
        self.samples = 0;
        self.gpu_seconds = 0.0;
        self.flush_config();
        self.worker.send(WorkerCmd::Restart);
    }

    fn adaptive_setting(&self) -> Option<Adaptive> {
        self.adaptive.then_some(Adaptive {
            threshold: self.adaptive_threshold,
            min_spp: self.adaptive_min_spp,
        })
    }

    /// The accumulation reached the max spp, or adaptive sampling stopped every pixel.
    fn done(&self) -> bool {
        self.samples >= self.max_spp || self.active == 0
    }

    fn denoise_ready(&self) -> bool {
        self.denoise && self.samples > 0 && (self.done() || self.paused)
    }

    fn shown_len(&self) -> usize {
        self.width as usize * self.height as usize
    }

    /// Stylization needs the lighting buffers, so switching it starts a new accumulation.
    fn set_stylized(&mut self, on: bool) {
        self.stylized = on;
        self.samples = 0;
        self.gpu_seconds = 0.0;
        self.config_dirty = true;
    }

    /// Non-blocking drain of the latest completed frame from the background render worker.
    fn poll_worker(&mut self, ctx: &egui::Context) {
        let Some(out) = self.worker.poll() else {
            return;
        };
        self.apply_frame_output(ctx, out);
    }

    fn apply_frame_output(&mut self, ctx: &egui::Context, out: FrameOutput) {
        self.samples = out.samples;
        self.gpu_seconds = out.gpu_seconds;
        self.active = out.active_pixels;
        self.spp_rate = out.spp_rate;
        self.aerion.timings = out.aerion_timings;
        self.aerion.cull_stats = out.aerion_cull_stats;
        if self.aerion.adaptive.enabled {
            self.aerion.temporal.render_scale = out.aerion_render_scale;
        }
        self.nrc_error = out.nrc_error;
        if self.nrc_error.is_some() {
            self.nrc = false;
        }
        self.denoise_error = out.denoise_error;
        if let Some(pick) = out.pick {
            self.pick = Some(pick);
        }
        if let Some(rgb) = out.rgb {
            let filter = if out.is_preview {
                egui::TextureOptions::LINEAR
            } else {
                egui::TextureOptions::NEAREST
            };
            let image = egui::ColorImage::from_rgb([out.width as usize, out.height as usize], &rgb);
            match &mut self.texture {
                Some(t) => t.set(image, filter),
                None => {
                    self.texture = Some(ctx.load_texture("view", image, filter));
                }
            }
            self.shown_w = out.width;
            self.shown_h = out.height;
            self.shown_is_preview = out.is_preview;
            if let Some(lin) = out.linear {
                self.shown = lin;
            }
        }
    }

    /// Keyboard: WASD / arrows fly, Q / E down / up, Shift fast, Ctrl slow; the rest are toggles.
    fn keys(&mut self, ctx: &egui::Context) {
        if ctx.egui_wants_keyboard_input() {
            return;
        }
        let (dt, axis, fast, slow, cmd) = ctx.input(|i| {
            // A tap shorter than one frame still counts as a step.
            let k = |key| f32::from(u8::from(i.key_down(key) || i.key_pressed(key)));
            (
                i.stable_dt.min(0.05),
                [
                    k(Key::W) + k(Key::ArrowUp) - k(Key::S) - k(Key::ArrowDown),
                    k(Key::D) + k(Key::ArrowRight) - k(Key::A) - k(Key::ArrowLeft),
                    k(Key::E) - k(Key::Q),
                ],
                i.modifiers.shift,
                i.modifiers.ctrl,
                i.modifiers.command,
            )
        });
        if cmd {
            return;
        }
        let pressed = |key| ctx.input(|i| i.key_pressed(key));
        for (v, _, key) in VIEWS {
            let k = match key {
                "1" => Key::Num1,
                "2" => Key::Num2,
                "3" => Key::Num3,
                "4" => Key::Num4,
                _ => Key::Num5,
            };
            if pressed(k) {
                self.view = v;
                self.config_dirty = true;
            }
        }
        if pressed(Key::T) {
            self.set_stylized(!self.stylized);
        }
        if pressed(Key::Space) {
            self.paused = !self.paused;
            self.config_dirty = true;
        }
        if pressed(Key::Backspace) {
            self.restart();
        }
        if pressed(Key::F) {
            self.frame_scene();
        }
        if pressed(Key::R) {
            self.reset_camera();
        }
        if pressed(Key::Tab) {
            self.show_panels = !self.show_panels;
        }
        if pressed(Key::H) || pressed(Key::F1) {
            self.show_help = !self.show_help;
        }
        if axis != [0.0; 3] {
            let gear = if fast {
                4.0
            } else if slow {
                0.25
            } else {
                1.0
            };
            let reach = self.orbit.dist.max(self.bounds.map_or(0.0, |b| b.1 * 0.05));
            let step = reach * self.speed * gear * dt;
            self.orbit
                .walk(axis[0] * step, axis[1] * step, axis[2] * step);
            self.orbit.repivot(self.center());
            self.move_camera();
            ctx.request_repaint();
        }
    }

    fn toolbar(&mut self, ui: &mut egui::Ui) {
        egui::Panel::top("toolbar").show(ui, |ui| {
            ui.horizontal_centered(|ui| {
                for (v, name, key) in VIEWS {
                    let icon = match v {
                        View::Beauty => ICON_IMAGE,
                        View::Albedo => ICON_PALETTE,
                        View::Normal => ICON_TEXTURE,
                        View::Depth => ICON_LAYERS,
                        View::Samples => ICON_GRAIN,
                    };
                    let r = ui.selectable_label(self.view == v, (icon.rich_text(), name));
                    if r.on_hover_text(format!("Show {name} ({key})")).clicked() {
                        self.view = v;
                        self.config_dirty = true;
                    }
                }
                ui.separator();
                let r = ui
                    .selectable_label(self.stylized, (ICON_AUTO_FIX_HIGH.rich_text(), "Stylized"));
                if r.on_hover_text("Non-physical stylization (T)").clicked() {
                    self.set_stylized(!self.stylized);
                }
                {
                    ui.separator();
                    if ui
                        .selectable_label(self.engine == Engine::VerionPt, "Verion PT")
                        .on_hover_text("Progressive physical path tracer (Megakernel / Wavefront)")
                        .clicked()
                    {
                        self.set_engine(Engine::VerionPt);
                    }
                    if ui
                        .selectable_label(
                            self.engine == Engine::VerionRt,
                            (ICON_AUTO_AWESOME.rich_text(), "Verion RT"),
                        )
                        .on_hover_text(
                            "Bidirectional VCM + Progressive Photon Merging + Hero Spectral caustics",
                        )
                        .clicked()
                    {
                        self.set_engine(Engine::VerionRt);
                    }
                    if ui
                        .selectable_label(
                            self.engine == Engine::Aerion,
                            (ICON_BOLT.rich_text(), "Aerion"),
                        )
                        .on_hover_text("Real-time Visibility Buffer + RT Direct Lighting / Aerion RC GI")
                        .clicked()
                    {
                        self.set_engine(Engine::Aerion);
                    }
                }
                ui.separator();
                let (icon, label) = if self.paused {
                    (ICON_PLAY_ARROW, "Resume")
                } else {
                    (ICON_PAUSE, "Pause")
                };
                if ui
                    .button((icon.rich_text(), label))
                    .on_hover_text("Space")
                    .clicked()
                {
                    self.paused = !self.paused;
                    self.config_dirty = true;
                }
                if ui
                    .button((ICON_RESTART_ALT.rich_text(), "Restart"))
                    .on_hover_text("Backspace")
                    .clicked()
                {
                    self.restart();
                }
                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                    if ui
                        .button(ICON_HELP.rich_text())
                        .on_hover_text("Shortcuts (H)")
                        .clicked()
                    {
                        self.show_help = !self.show_help;
                    }
                    let panels = ui.selectable_label(
                        self.show_panels,
                        (ICON_VIEW_SIDEBAR.rich_text(), "Inspector"),
                    );
                    if panels.on_hover_text("Tab").clicked() {
                        self.show_panels = !self.show_panels;
                    }
                    let showed_aerion = if self.engine == Engine::Aerion {
                        let text = match &self.aerion.timings {
                            Some(t) => {
                                let parts: Vec<String> = t
                                    .passes
                                    .iter()
                                    .map(|p| {
                                        let short = match p.name.as_str() {
                                            "visibility" => "V",
                                            "resolve_gbuffer" => "G",
                                            "resolve_direct" => "R",
                                            "gi_trace" => "GI",
                                            "gi_cache_resolve" => "HC",
                                            "svgf_temporal" => "T",
                                            "svgf_atrous" => "A",
                                            "upsample_lighting" => "U",
                                            "stylize" => "S",
                                            "postprocess" => "P",
                                            other => other,
                                        };
                                        format!("{short}:{:.1}", p.gpu_ms)
                                    })
                                    .collect();
                                let fps = 1000.0 / t.total_gpu_ms.max(0.01);
                                format!(
                                    "Aerion {:.1}ms ({:.0}fps)  {}",
                                    t.total_gpu_ms,
                                    fps,
                                    parts.join(" ")
                                )
                            }
                            None => "Aerion ready".into(),
                        };
                        ui.label(RichText::new(text).monospace().color(SUCCESS));
                        true
                    } else {
                        false
                    };
                    if !showed_aerion {
                        let spp = self.samples;
                        let rate = if self.paused || self.done() {
                            String::new()
                        } else {
                            format!("  {:.1} spp/s", self.spp_rate)
                        };
                        ui.add(
                            egui::ProgressBar::new(spp as f32 / self.max_spp as f32)
                                .desired_width(190.0)
                                .text(format!("{spp} / {} spp{rate}", self.max_spp)),
                        );
                    }
                });
            });
        });
    }

    fn statusbar(&mut self, ui: &mut egui::Ui) {
        egui::Panel::bottom("status").show(ui, |ui| {
            ui.horizontal_centered(|ui| {
                let mono = |s: String| RichText::new(s).monospace().color(MUTED);
                match self
                    .hover
                    .filter(|_| !self.shown.is_empty() && self.shown_w > 0 && self.shown_h > 0)
                {
                    Some((u, v)) => {
                        let sx = ((u * self.shown_w as f32) as usize).min(self.shown_w as usize - 1);
                        let sy = ((v * self.shown_h as f32) as usize).min(self.shown_h as usize - 1);
                        let si = sy * self.shown_w as usize + sx;
                        let c = self.shown[si];
                        let swatch = OutputTransform::display()
                            .apply(self.scene.working_space(), c)
                            .map(|v| (v.clamp(0.0, 1.0) * 255.0 + 0.5) as u8);
                        let (rect, _) =
                            ui.allocate_exact_size(egui::vec2(12.0, 12.0), egui::Sense::hover());
                        ui.painter().rect_filled(
                            rect,
                            2.0,
                            Color32::from_rgb(swatch[0], swatch[1], swatch[2]),
                        );
                        let (z, n, mat, obj) = match &self.pick {
                            Some(p) if p.width > 0 && p.height > 0 => {
                                let px = ((u * p.width as f32) as usize).min(p.width as usize - 1);
                                let py =
                                    ((v * p.height as f32) as usize).min(p.height as usize - 1);
                                let pi = py * p.width as usize + px;
                                let mat = p.material_id[pi];
                                let mat = if mat == 0 {
                                    "-".into()
                                } else {
                                    format!("{}", mat - 1)
                                };
                                (
                                    p.depth[pi],
                                    p.normals[pi],
                                    mat,
                                    p.object_id[pi].saturating_sub(1),
                                )
                            }
                            _ => (0.0, [0.0; 3], "-".into(), 0),
                        };
                        ui.label(mono(format!(
                            "({sx},{sy})  RGB {:.3} {:.3} {:.3}  Z {z:.3}  N {:+.2} {:+.2} {:+.2}  mat {mat}  obj {obj}",
                            c[0], c[1], c[2], n[0], n[1], n[2],
                        )));
                    }
                    None => {
                        ui.label(mono("hover the image for pixel values".into()));
                    }
                }
                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                    let eye = self.orbit.eye();
                    let res = if self.shown_is_preview {
                        format!("{}x{} (0.5x)", self.shown_w, self.shown_h)
                    } else {
                        format!("{}x{}", self.width, self.height)
                    };
                    ui.label(mono(format!(
                        "{res}  eye {:.2} {:.2} {:.2}  {:.0} fps",
                        eye[0], eye[1], eye[2], self.fps
                    )));
                });
            });
        });
    }

    fn inspector(&mut self, ui: &mut egui::Ui) {
        egui::Panel::right("inspector")
            .default_size(290.0)
            .size_range(240.0..=480.0)
            .show(ui, |ui| {
                egui::ScrollArea::vertical().show(ui, |ui| {
                    ui.spacing_mut().item_spacing.y = 3.0;
                    section(ui, ICON_PHOTO_CAMERA, "Camera", true, |ui| {
                        self.camera_section(ui)
                    });
                    section(ui, ICON_MOTION_PHOTOS_ON, "Render", true, |ui| {
                        self.render_section(ui)
                    });
                    section(ui, ICON_EXPOSURE, "Display", true, |ui| {
                        self.display_section(ui)
                    });
                    section(ui, ICON_PALETTE, "Material", true, |ui| {
                        self.material_section(ui)
                    });
                    section(ui, ICON_LIGHTBULB, "Lights", false, |ui| {
                        self.lights_section(ui)
                    });
                    section(ui, ICON_LAYERS, "Instances", false, |ui| {
                        self.instances_section(ui)
                    });
                    section(ui, ICON_LAYERS, "Scene", false, |ui| self.scene_section(ui));
                });
            });
    }

    fn camera_section(&mut self, ui: &mut egui::Ui) {
        let mut cam = *self.scene.camera();
        let mut fov = cam.vertical_fov.to_degrees();
        let shown = fov;
        widgets::slider(ui, &mut fov, 10.0..=120.0, "fov deg");
        // The slider rounds to 2 decimals, which a radians round trip reports as a change.
        let mut changed = (fov - shown).abs() > 0.006;
        cam.vertical_fov = fov.to_radians();
        changed |= widgets::slider(ui, &mut cam.aperture_radius, 0.0..=0.5, "aperture");
        if widgets::checkbox(ui, &mut self.focus_locked, "Lock focus to orbit") {
            if self.focus_locked {
                self.focus_distance = self.orbit.dist;
            }
            changed = true;
        }
        let mut focus = if self.focus_locked {
            self.orbit.dist
        } else {
            self.focus_distance
        };
        if widgets::log_slider(ui, &mut focus, 0.01..=1000.0, "focus dist") {
            self.focus_locked = false;
            self.focus_distance = focus;
            changed = true;
        }
        ui.label(
            RichText::new("Alt+Click viewport to focus on a surface")
                .small()
                .color(MUTED),
        );
        let mut dist = self.orbit.dist;
        if widgets::log_slider(ui, &mut dist, 0.01..=1000.0, "distance") {
            self.orbit.dist = dist;
            changed = true;
        }
        widgets::log_slider(ui, &mut self.speed, 0.1..=10.0, "fly speed");
        let shutter_changed = widgets::slider(ui, &mut self.shutter, 0.0..=1.0, "shutter");
        if shutter_changed {
            self.sync_shutter();
        }
        if self.shutter > 0.0
            && self.animation.is_none()
            && self.scene.prev_frame().is_some()
            && ui.button("Clear motion blur").clicked()
        {
            self.scene.reset_temporal_history();
            let _ = self.scene.take_changes();
            self.worker.send(WorkerCmd::SyncShutter {
                shutter: self.shutter,
                fps: self.anim_fps,
                clear_history: true,
            });
        }
        if let Some(anim) = &self.animation
            && anim.duration() > 0.0
        {
            let dur = anim.duration();
            ui.separator();
            ui.horizontal(|ui| {
                let label = if self.anim_playing { "Pause" } else { "Play" };
                if ui.button(label).clicked() {
                    self.anim_playing = !self.anim_playing;
                }
                ui.add(
                    egui::DragValue::new(&mut self.anim_fps)
                        .range(1.0..=120.0)
                        .speed(1.0)
                        .suffix(" fps"),
                );
            });
            let mut t = self.anim_time;
            if widgets::slider(ui, &mut t, 0.0..=dur, "time s") {
                self.anim_playing = false;
                self.seek_animation(t);
            }
            kv(
                ui,
                "frame",
                format!(
                    "{} / {}",
                    (self.anim_time * self.anim_fps).round() as u64,
                    (dur * self.anim_fps).round() as u64
                ),
            );
        }
        let eye = self.orbit.eye();
        kv(
            ui,
            "eye",
            format!("{:.2} {:.2} {:.2}", eye[0], eye[1], eye[2]),
        );
        let t = self.orbit.target;
        kv(ui, "target", format!("{:.2} {:.2} {:.2}", t[0], t[1], t[2]));
        kv(
            ui,
            "yaw / pitch",
            format!(
                "{:.1} / {:.1} deg",
                self.orbit.yaw.to_degrees(),
                self.orbit.pitch.to_degrees()
            ),
        );
        ui.horizontal(|ui| {
            if ui
                .button((ICON_FIT_SCREEN.rich_text(), "Frame (F)"))
                .clicked()
            {
                self.frame_scene();
            }
            if ui.button((ICON_HOME.rich_text(), "Reset (R)")).clicked() {
                self.reset_camera();
            }
        });
        if changed {
            self.scene.set_camera(cam);
            self.move_camera();
        }
    }

    fn render_section(&mut self, ui: &mut egui::Ui) {
        if self.engine == Engine::Aerion {
            let before_t = self.aerion.temporal;
            let before_gi = self.aerion.gi;
            ui.checkbox(&mut self.aerion.gi.enabled, "Hybrid Dynamic GI")
                .on_hover_text(
                    "Lumen-like Screen-Space Trace + Hardware RayQuery + Spatial Hash Radiance Cache",
                );
            ui.add_enabled_ui(self.aerion.gi.enabled, |ui| {
                ui.horizontal(|ui| {
                    ui.label("GI engine");
                    ui.selectable_value(
                        &mut self.aerion.gi.algorithm,
                        aerion_core::GiAlgorithm::HashSvgf,
                        "Hash+SVGF",
                    );
                    ui.selectable_value(
                        &mut self.aerion.gi.algorithm,
                        aerion_core::GiAlgorithm::RadianceCache,
                        "Aerion RC",
                    );
                });
                if self.aerion.gi.algorithm == aerion_core::GiAlgorithm::RadianceCache {
                    ui.checkbox(
                        &mut self.aerion.gi.rc.adaptive_probes,
                        "Adaptive 8x8 edge probes",
                    );
                    ui.checkbox(
                        &mut self.aerion.gi.rc.world_radiance_cache,
                        "World radiance cache",
                    );
                    ui.checkbox(
                        &mut self.aerion.gi.rc.importance_sampling,
                        "Radiance-guided IS",
                    );
                    ui.checkbox(
                        &mut self.aerion.gi.rc.probe_rough_specular,
                        "Probe rough specular",
                    );
                    ui.checkbox(&mut self.aerion.gi.rc.restir_di, "Many-light ReSTIR-DI");
                }
                ui.checkbox(&mut self.aerion.gi.screen_space_trace, "Screen-space trace");
                ui.checkbox(
                    &mut self.aerion.gi.specular_reflections,
                    "Glossy reflections",
                );
                ui.checkbox(&mut self.aerion.gi.hash_cache, "Multi-bounce hash cache");
                ui.checkbox(&mut self.aerion.gi.ambient_occlusion, "Micro-crevice GTAO");
                ui.add_enabled_ui(self.aerion.gi.ambient_occlusion, |ui| {
                    widgets::slider(
                        ui,
                        &mut self.aerion.gi.ao_radius,
                        0.05..=2.0,
                        "AO radius (m)",
                    );
                    widgets::slider(
                        ui,
                        &mut self.aerion.gi.ao_strength,
                        0.0..=2.0,
                        "AO strength",
                    );
                });
            });
            ui.separator();
            ui.checkbox(&mut self.aerion.temporal.enabled, "SVGF temporal stabilizer")
                .on_hover_text(
                    "Motion-vector temporal reprojection + edge-avoiding A-Trous on lighting before stylization",
                );
            ui.add_enabled_ui(self.aerion.temporal.enabled, |ui| {
                ui.checkbox(&mut self.aerion.temporal.jitter, "Halton sub-pixel jitter");
                let mut iters = self.aerion.temporal.atrous_iterations as f32;
                widgets::slider(ui, &mut iters, 0.0..=3.0, "A-Trous passes");
                self.aerion.temporal.atrous_iterations = iters.round() as u32;
            });
            widgets::slider(
                ui,
                &mut self.aerion.temporal.render_scale,
                0.5..=1.0,
                "lighting scale",
            );
            ui.separator();
            ui.checkbox(&mut self.aerion.adaptive.enabled, "Auto 60 FPS quality")
                .on_hover_text(
                    "Automatically adjust lighting scale and A-Trous passes to hold 60 FPS",
                );
            let before_cull = self.aerion.gpu_culling;
            ui.checkbox(&mut self.aerion.gpu_culling, "GPU Frustum + Hi-Z culling");
            let cs = self.aerion.cull_stats;
            if cs.total_instances > 0 {
                kv(
                    ui,
                    "instances",
                    format!(
                        "{} / {} (frust -{}, hiz -{})",
                        cs.visible_instances, cs.total_instances, cs.frustum_culled, cs.hiz_culled
                    ),
                );
            }
            if before_t != self.aerion.temporal
                || before_gi != self.aerion.gi
                || before_cull != self.aerion.gpu_culling
            {
                self.config_dirty = true;
            }
            return;
        }
        let spp = self.samples;
        kv(ui, "samples", format!("{spp} / {}", self.max_spp));
        kv(ui, "gpu time", format!("{:.2} s", self.gpu_seconds));
        kv(ui, "size", format!("{} x {}", self.width, self.height));
        let max_before = self.max_spp;
        widgets::row(ui, "max spp", |ui| {
            ui.add(
                egui::DragValue::new(&mut self.max_spp)
                    .speed(16.0)
                    .range(1..=1_000_000),
            )
        });
        if self.max_spp != max_before {
            self.config_dirty = true;
        }
        if widgets::checkbox(
            ui,
            &mut self.interactive_preview,
            "Interactive 0.5x preview",
        ) {
            self.config_dirty = true;
        }
        if widgets::checkbox(
            ui,
            &mut self.multiscatter,
            "Multiple-scattering compensation",
        ) {
            self.config_dirty = true;
        }
        if self.engine == Engine::VerionPt {
            let mut integrator = self.integrator;
            widgets::row(ui, "execution", |ui| {
                ui.radio_value(&mut integrator, Integrator::Megakernel, "Megakernel")
                    | ui.radio_value(&mut integrator, Integrator::Wavefront, "Wavefront")
            })
            .on_hover_text(
                "Megakernel runs one thread per path; Wavefront splits each bounce into compacted GPU queues. Both give the same image",
            );
            if integrator != self.integrator {
                self.integrator = integrator;
                self.config_dirty = true;
            }
        }
        if self.engine == Engine::VerionRt {
            let mut vcm_changed = false;
            vcm_changed |= widgets::slider(
                ui,
                &mut self.vcm_config.merge_radius_scale,
                0.002..=0.06,
                "merge radius",
            );
            vcm_changed |= widgets::slider(
                ui,
                &mut self.vcm_config.caustic_radius_ratio,
                0.1..=1.0,
                "caustic ratio",
            );
            vcm_changed |=
                widgets::checkbox(ui, &mut self.vcm_config.enable_vm, "Photon merging (SDS)");
            vcm_changed |=
                widgets::checkbox(ui, &mut self.vcm_config.enable_guiding, "Caustic guiding");
            vcm_changed |=
                widgets::checkbox(ui, &mut self.vcm_config.enable_spectral, "Hero spectral");
            if vcm_changed {
                self.config_dirty = true;
            }
        }
        let mut path_changed = false;
        path_changed |= widgets::row(ui, "max depth", |ui| {
            ui.add(egui::Slider::new(&mut self.path_config.max_depth, 1..=32))
        })
        .changed();
        path_changed |= widgets::row(ui, "RR start", |ui| {
            ui.add(egui::Slider::new(
                &mut self.path_config.rr_start_depth,
                0..=16,
            ))
        })
        .changed();
        path_changed |= widgets::slider(
            ui,
            &mut self.path_config.indirect_clamp,
            0.0..=50.0,
            "indirect clamp",
        );
        if path_changed {
            self.config_dirty = true;
        }
        if self.engine == Engine::VerionPt {
            let mut adaptive_changed =
                widgets::checkbox(ui, &mut self.adaptive, "Adaptive sampling");
            ui.add_enabled_ui(self.adaptive, |ui| {
                adaptive_changed |= widgets::log_slider(
                    ui,
                    &mut self.adaptive_threshold,
                    0.005..=0.2,
                    "noise threshold",
                );
                adaptive_changed |= widgets::row(ui, "min spp", |ui| {
                    ui.add(egui::Slider::new(&mut self.adaptive_min_spp, 4..=256))
                })
                .changed();
                let pixels = self.shown_len().max(1);
                kv(
                    ui,
                    "active pixels",
                    format!("{:.1} %", 100.0 * self.active as f32 / pixels as f32),
                );
            })
            .response
            .on_hover_text(
                "Each pixel stops once its noise is under the threshold (relative standard error); \
                 view 5 shows the samples per pixel. Slightly biased, so not physical",
            );
            if adaptive_changed {
                self.config_dirty = true;
            }
            let mut restir_changed = ui
                .add_enabled_ui(!self.nrc, |ui| {
                    widgets::checkbox(ui, &mut self.restir, "ReSTIR DI (many emitters)")
                })
                .inner;
            ui.add_enabled_ui(self.restir && !self.nrc, |ui| {
                restir_changed |=
                    widgets::checkbox(ui, &mut self.restir_cfg.gi, "ReSTIR GI (indirect light)");
                restir_changed |= widgets::row(ui, "candidates", |ui| {
                    ui.add(egui::Slider::new(&mut self.restir_cfg.candidates, 1..=16))
                })
                .changed();
                restir_changed |= widgets::row(ui, "history cap", |ui| {
                    ui.add(egui::Slider::new(&mut self.restir_cfg.history, 1..=32))
                })
                .changed();
                restir_changed |= widgets::row(ui, "spatial radius", |ui| {
                    ui.add(egui::Slider::new(
                        &mut self.restir_cfg.spatial_radius,
                        0..=32,
                    ))
                })
                .changed();
                restir_changed |= widgets::row(ui, "spatial samples", |ui| {
                    ui.add(egui::Slider::new(
                        &mut self.restir_cfg.spatial_samples,
                        0..=8,
                    ))
                })
                .changed();
            });
            if restir_changed {
                self.config_dirty = true;
            }
        }
        let temporal_changed = ui
            .add_enabled_ui(self.shutter <= 0.0, |ui| {
                widgets::checkbox(ui, &mut self.temporal, "Temporal stabilization")
            })
            .inner;
        let mut alpha_changed = false;
        ui.add_enabled_ui(self.temporal && self.shutter <= 0.0, |ui| {
            alpha_changed |= widgets::row(ui, "temporal alpha", |ui| {
                ui.add(egui::Slider::new(&mut self.temporal_cfg.alpha, 0.05..=1.0))
            })
            .changed();
        });
        if temporal_changed || alpha_changed {
            self.config_dirty = true;
        }
        ui.label(
            RichText::new(
                "Reuses light samples between frames. Biased near shadow edges, so not physical",
            )
            .small()
            .color(MUTED),
        );
        if self.engine == Engine::VerionPt {
            let mut nrc_changed =
                widgets::checkbox(ui, &mut self.nrc, "Neural radiance cache (indirect light)");
            ui.add_enabled_ui(self.nrc, |ui| {
                nrc_changed |= widgets::row(ui, "NRC batch", |ui| {
                    ui.add(egui::Slider::new(&mut self.nrc_cfg.batch, 1024..=65536))
                })
                .changed();
                nrc_changed |= widgets::row(ui, "NRC warmup", |ui| {
                    ui.add(egui::Slider::new(&mut self.nrc_cfg.warmup_steps, 0..=512))
                })
                .changed();
                nrc_changed |= widgets::slider(ui, &mut self.nrc_cfg.trust, 0.1..=2.0, "NRC trust");
            });
            if nrc_changed {
                self.config_dirty = true;
            }
            ui.label(
                RichText::new(
                    "Learns the indirect light while rendering; helps long paths in indoor scenes. \
                     Replaces ReSTIR, and is biased, so not physical",
                )
                .small()
                .color(MUTED),
            );
            if let Some(e) = &self.nrc_error {
                ui.colored_label(WARNING, e);
            }
        }
        if widgets::checkbox(ui, &mut self.denoise, "Denoise when done (OIDN)") {
            self.config_dirty = true;
        }
        if self.denoise
            && let Some(e) = &self.denoise_error
        {
            ui.colored_label(WARNING, e);
        }
    }

    fn display_section(&mut self, ui: &mut egui::Ui) {
        let before = (self.exposure, self.grade, self.tone_map);
        widgets::row(ui, "tone map", |ui| {
            ui.horizontal_wrapped(|ui| {
                ui.radio_value(&mut self.tone_map, ToneMap::AgX, "AgX");
                ui.radio_value(&mut self.tone_map, ToneMap::Aces, "ACES");
                ui.radio_value(&mut self.tone_map, ToneMap::PbrNeutral, "Neutral");
                ui.radio_value(&mut self.tone_map, ToneMap::Reinhard, "Reinhard");
            })
            .response
        });
        widgets::slider(ui, &mut self.exposure, -6.0..=6.0, "exposure EV");
        let post_allowed = self.view == View::Beauty && (self.stylized || self.is_aerion());
        ui.add_enabled_ui(post_allowed, |ui| {
            let g = &mut self.grade;
            widgets::slider(ui, &mut g.exposure, -4.0..=4.0, "grade EV");
            widgets::slider(ui, &mut g.contrast, 0.25..=2.5, "contrast");
            widgets::slider(ui, &mut g.saturation, 0.0..=2.0, "saturation");
            for (w, name) in g.white_balance.iter_mut().zip(["wb R", "wb G", "wb B"]) {
                widgets::slider(ui, w, 0.0..=2.0, name);
            }
            ui.separator();
            widgets::slider(ui, &mut g.bloom_intensity, 0.0..=2.0, "bloom");
            widgets::slider(ui, &mut g.bloom_threshold, 0.0..=5.0, "bloom thresh");
            widgets::slider(ui, &mut g.bloom_radius, 0.5..=16.0, "bloom radius");
            widgets::slider(ui, &mut g.chromatic_aberration, 0.0..=8.0, "chroma aber");
            widgets::slider(ui, &mut g.vignette_intensity, 0.0..=1.0, "vignette");
            widgets::slider(ui, &mut g.vignette_smoothness, 0.05..=1.0, "vig smooth");
            widgets::slider(ui, &mut g.grain_intensity, 0.0..=0.25, "film grain");
            widgets::slider(ui, &mut g.sharpen, 0.0..=1.0, "sharpen");
        })
        .response
        .on_disabled_hover_text(
            "Post-process applies in Stylized mode or Aerion (Verion Reference stays physical)",
        );
        if ui
            .button((ICON_RESTORE.rich_text(), "Reset display"))
            .clicked()
        {
            (self.exposure, self.grade, self.tone_map) = (0.0, ColorGrade::default(), ToneMap::AgX);
        }
        if before != (self.exposure, self.grade, self.tone_map) {
            self.config_dirty = true;
        }
    }

    fn material_section(&mut self, ui: &mut egui::Ui) {
        let count = self.scene.materials().len();
        if count == 0 {
            return;
        }
        self.material = self.material.min(count - 1);
        let i = self.material;
        ui.horizontal(|ui| {
            egui::ComboBox::from_id_salt("material")
                .selected_text(format!("material {i}"))
                .show_ui(ui, |ui| {
                    for k in 0..count {
                        ui.selectable_value(&mut self.material, k, format!("material {k}"));
                    }
                });
            ui.label(
                RichText::new("click the image to pick")
                    .small()
                    .color(MUTED),
            );
        });
        let i = self.material;
        let current = self.scene.materials()[i].clone();
        let mut edited = current.clone();
        material_ui::edit(
            ui,
            &mut edited,
            &self.original_materials[i],
            &mut self.clipboard,
            &self.scene.image_ids(),
        );
        if edited != current
            && let Some(id) = self.scene.material_id(i)
        {
            let physical = edited.base != current.base;
            self.scene.set_material(id, edited.clone());
            let _ = self.scene.take_changes();
            if physical {
                self.samples = 0;
            }
            self.worker.send(WorkerCmd::SetMaterial {
                id,
                material: Box::new(edited),
                physical,
            });
        }
    }

    /// Moves an instance: only the top-level structure is rebuilt, not the meshes' own.
    fn instances_section(&mut self, ui: &mut egui::Ui) {
        let n = self.scene.instances().len();
        self.instance = self.instance.min(n.saturating_sub(1));
        egui::ComboBox::from_id_salt("instance")
            .selected_text(format!("instance {}", self.instance))
            .show_ui(ui, |ui| {
                for k in 0..n {
                    ui.selectable_value(&mut self.instance, k, format!("instance {k}"));
                }
            });
        let Some(id) = self.scene.instance_id(self.instance) else {
            return;
        };
        let mut inst = self.scene.instances()[self.instance];
        let mut at = [
            inst.transform[0][3],
            inst.transform[1][3],
            inst.transform[2][3],
        ];
        let step = self.bounds.map_or(0.05, |b| b.1 * 0.01);
        if widgets::vec3(ui, &mut at, "position", step) {
            for (row, v) in inst.transform.iter_mut().zip(at) {
                row[3] = v;
            }
            if self.scene.set_instance(id, inst).is_ok() {
                let _ = self.scene.take_changes();
                self.samples = 0;
                self.worker.send(WorkerCmd::SetInstance(id, inst));
            }
        }
    }

    fn lights_section(&mut self, ui: &mut egui::Ui) {
        let mut changed = false;
        for i in 0..self.scene.lights().len() {
            let mut light = self.scene.lights()[i];
            let title = match light {
                Light::Point { .. } => "Point",
                Light::Directional { .. } => "Directional",
                Light::Spot { .. } => "Spot",
                Light::Environment { .. } => "Environment (uniform)",
                Light::EnvironmentMap { .. } => "Environment (HDRI)",
            };
            egui::CollapsingHeader::new(format!("{i}  {title}"))
                .id_salt(("light", i))
                .default_open(true)
                .show(ui, |ui| match &mut light {
                    Light::Point {
                        position,
                        color,
                        intensity,
                    } => {
                        changed |= widgets::vec3(ui, position, "position", 0.05);
                        changed |= widgets::color(ui, color, "color");
                        changed |= widgets::log_slider(ui, intensity, 0.01..=10_000.0, "intensity");
                    }
                    Light::Directional {
                        direction,
                        color,
                        intensity,
                    } => {
                        changed |= widgets::vec3(ui, direction, "direction", 0.02);
                        changed |= widgets::color(ui, color, "color");
                        changed |= widgets::log_slider(ui, intensity, 0.01..=1000.0, "intensity");
                    }
                    Light::Spot {
                        position,
                        direction,
                        color,
                        intensity,
                        inner_cone,
                        outer_cone,
                    } => {
                        changed |= widgets::vec3(ui, position, "position", 0.05);
                        changed |= widgets::vec3(ui, direction, "direction", 0.02);
                        changed |= widgets::color(ui, color, "color");
                        changed |= widgets::log_slider(ui, intensity, 0.01..=10_000.0, "intensity");
                        let mut outer = outer_cone.to_degrees();
                        if widgets::slider(ui, &mut outer, 1.0..=90.0, "outer deg") {
                            *outer_cone = outer.to_radians();
                            *inner_cone = inner_cone.min(*outer_cone * 0.99);
                            changed = true;
                        }
                        let mut inner = inner_cone.to_degrees();
                        if widgets::slider(ui, &mut inner, 0.0..=outer * 0.99, "inner deg") {
                            *inner_cone = inner.to_radians();
                            changed = true;
                        }
                    }
                    Light::Environment { color } => {
                        changed |= widgets::hdr(ui, color, "color");
                    }
                    Light::EnvironmentMap { scale, .. } => {
                        changed |= widgets::log_slider(ui, scale, 0.01..=100.0, "scale");
                    }
                });
            if light != self.scene.lights()[i]
                && let Some(id) = self.scene.light_id(i)
            {
                self.scene.set_light(id, light);
                let _ = self.scene.take_changes();
                self.samples = 0;
                self.worker.send(WorkerCmd::SetLight(id, light));
            }
        }
        let _ = changed;
    }

    fn scene_section(&mut self, ui: &mut egui::Ui) {
        let s = &self.stats;
        kv(ui, "meshes", s.meshes.to_string());
        kv(ui, "instances", s.instances.to_string());
        kv(ui, "triangles", s.triangles.to_string());
        kv(ui, "vertices", s.vertices.to_string());
        kv(ui, "materials", self.scene.materials().len().to_string());
        kv(ui, "lights", self.scene.lights().len().to_string());
        kv(ui, "images", s.images.to_string());
        kv(
            ui,
            "color space",
            format!("{:?}", self.scene.working_space()),
        );
    }

    fn viewport(&mut self, ui: &mut egui::Ui, ctx: &egui::Context) {
        egui::CentralPanel::default()
            .frame(egui::Frame::new().fill(BACKGROUND))
            .show(ui, |ui| {
                let avail = ui.available_rect_before_wrap();
                self.follow_size(ctx, avail.size());
                let Some(tid) = self.texture.as_ref().map(egui::TextureHandle::id) else {
                    return;
                };
                let img = egui::vec2(self.width as f32, self.height as f32);
                let fit = (avail.width() / img.x).min(avail.height() / img.y);
                let rect = Align2::CENTER_CENTER.align_size_within_rect(img * fit, avail);
                let r = ui.allocate_rect(rect, egui::Sense::click_and_drag());
                let uv = egui::Rect::from_min_max(egui::pos2(0.0, 0.0), egui::pos2(1.0, 1.0));
                ui.painter().image(tid, rect, uv, Color32::WHITE);

                self.hover = r.hover_pos().map(|p| {
                    let u = ((p.x - rect.min.x) / rect.width()).clamp(0.0, 0.9999);
                    let v = ((p.y - rect.min.y) / rect.height()).clamp(0.0, 0.9999);
                    (u, v)
                });
                if r.clicked_by(PointerButton::Primary)
                    && let Some((u, v)) = self.hover
                    && let Some(pick) = &self.pick
                    && pick.width > 0
                    && pick.height > 0
                {
                    let px = ((u * pick.width as f32) as usize).min(pick.width as usize - 1);
                    let py = ((v * pick.height as f32) as usize).min(pick.height as usize - 1);
                    let idx = py * pick.width as usize + px;
                    if ctx.input(|i| i.modifiers.alt) {
                        let depth = pick.depth[idx];
                        if depth > 0.0 {
                            self.focus_locked = false;
                            self.focus_distance = depth;
                            self.move_camera();
                        }
                    } else {
                        let id = pick.material_id[idx];
                        if id > 0 {
                            self.material = id as usize - 1;
                        }
                    }
                }
                self.navigate(ctx, &r, rect);
                self.overlay(ui, rect);
            });
    }

    /// Mouse: left orbit, right look, middle or Shift+left pan, wheel dolly.
    fn navigate(&mut self, ctx: &egui::Context, r: &egui::Response, rect: egui::Rect) {
        let d = r.drag_delta();
        let shift = ctx.input(|i| i.modifiers.shift);
        let (scroll, pinch) = if r.hovered() {
            ctx.input(|i| (i.smooth_scroll_delta.y, i.zoom_delta()))
        } else {
            (0.0, 1.0)
        };
        let center = self.center();
        let mut moved = false;
        if d != egui::Vec2::ZERO {
            let o = &mut self.orbit;
            if r.dragged_by(PointerButton::Secondary) {
                o.look(d.x, d.y);
                o.repivot(center);
                ctx.set_cursor_icon(egui::CursorIcon::Crosshair);
            } else if r.dragged_by(PointerButton::Middle)
                || (shift && r.dragged_by(PointerButton::Primary))
            {
                let half = (self.scene.camera().vertical_fov / 2.0).tan();
                let k = 2.0 * o.dist * half / rect.height();
                o.pan(-d.x * k, d.y * k);
                ctx.set_cursor_icon(egui::CursorIcon::Move);
            } else if r.dragged_by(PointerButton::Primary) {
                o.orbit(d.x, d.y);
                ctx.set_cursor_icon(egui::CursorIcon::Grabbing);
            }
            moved = true;
        }
        if scroll != 0.0 || pinch != 1.0 {
            let o = &mut self.orbit;
            // One wheel burst never changes the distance by more than 2x.
            o.dist = (o.dist * (-scroll * 0.004).clamp(-0.7, 0.7).exp() / pinch).max(1e-3);
            moved = true;
        }
        if moved {
            self.move_camera();
        }
    }

    /// Corner readout and the axis gizmo over the image.
    fn overlay(&self, ui: &egui::Ui, rect: egui::Rect) {
        let p = ui.painter_at(rect);
        let name = VIEWS.iter().find(|v| v.0 == self.view).map_or("", |v| v.1);
        let beauty = self.view == View::Beauty;
        let mut mode = String::new();
        if beauty && self.stylized {
            mode.push_str(" · Stylized");
        }
        if beauty && self.denoise_ready() {
            mode.push_str(" · Denoised");
        }
        if beauty && self.temporal && self.shutter <= 0.0 {
            mode.push_str(" · Temporal");
        }
        let font = egui::FontId::monospace(11.0);
        p.text(
            rect.min + egui::vec2(8.0, 6.0),
            Align2::LEFT_TOP,
            format!("{name}{mode}"),
            font.clone(),
            Color32::from_white_alpha(170),
        );
        let (text, color) = if self.paused {
            ("PAUSED", WARNING)
        } else if self.done() {
            ("DONE", SUCCESS)
        } else {
            ("", ACCENT)
        };
        p.text(
            rect.right_top() + egui::vec2(-8.0, 6.0),
            Align2::RIGHT_TOP,
            text,
            font.clone(),
            color,
        );

        let (x, y, _) = self.orbit.axes();
        let origin = rect.left_bottom() + egui::vec2(34.0, -34.0);
        p.circle_filled(origin, 28.0, Color32::from_black_alpha(70));
        p.circle_stroke(origin, 28.0, egui::Stroke::new(1.0, BORDER));
        let mut axes = [
            ("X", [1.0, 0.0, 0.0], Color32::from_rgb(0xe8, 0x5a, 0x5a)),
            ("Y", [0.0, 1.0, 0.0], Color32::from_rgb(0x6c, 0xd0, 0x6c)),
            ("Z", [0.0, 0.0, 1.0], Color32::from_rgb(0x5a, 0x8c, 0xf0)),
        ]
        .map(|(n, a, c)| {
            let dot = |b: V3| a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
            (
                n,
                egui::vec2(dot(x), -dot(y)) * 20.0,
                c,
                dot(self.orbit.axes().2),
            )
        });
        // Far axes first so near ones draw over them.
        axes.sort_by(|a, b| a.3.total_cmp(&b.3));
        for (n, v, c, depth) in axes {
            let c = if depth < -0.05 {
                c.gamma_multiply(0.55)
            } else {
                c
            };
            p.line_segment([origin, origin + v], egui::Stroke::new(2.0, c));
            p.text(
                origin + v * 1.3,
                Align2::CENTER_CENTER,
                n,
                egui::FontId::monospace(10.0),
                c,
            );
        }
    }

    fn help(&mut self, ctx: &egui::Context) {
        let rows: [(&str, &str); 15] = [
            ("W A S D / arrows", "fly forward / left / back / right"),
            ("Q / E", "down / up"),
            ("Shift / Ctrl", "faster x4 / slower x0.25"),
            ("Left drag", "orbit"),
            ("Right drag", "look around"),
            ("Middle / Shift+left drag", "pan"),
            ("Wheel / pinch", "dolly"),
            ("Click", "pick the material under the cursor"),
            ("F / R", "frame the scene / reset the camera"),
            ("Alt + Click", "focus DoF on the clicked surface"),
            ("1 2 3 4 5", "Beauty / Albedo / Normal / Depth / Samples"),
            ("T", "toggle stylization"),
            ("Space / Backspace", "pause / restart accumulation"),
            ("Tab", "hide or show the inspector"),
            ("H / F1", "this help"),
        ];
        egui::Window::new("Shortcuts")
            .open(&mut self.show_help)
            .collapsible(false)
            .resizable(false)
            .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
            .show(ctx, |ui| {
                egui::Grid::new("help")
                    .num_columns(2)
                    .spacing([16.0, 4.0])
                    .show(ui, |ui| {
                        for (k, v) in rows {
                            ui.label(RichText::new(k).monospace().color(ACCENT));
                            ui.label(v);
                            ui.end_row();
                        }
                    });
            });
    }
}

impl eframe::App for App {
    fn logic(&mut self, ctx: &egui::Context, _: &mut eframe::Frame) {
        if !self.worker_ctx_sent {
            self.worker.send(WorkerCmd::SetContext(ctx.clone()));
            self.worker_ctx_sent = true;
        }
        let now = Instant::now();
        let dt = now.duration_since(self.last_tick).as_secs_f32().max(1e-4);
        self.last_tick = now;
        self.fps += (1.0 / dt - self.fps) * 0.1;

        if self.anim_playing
            && let Some(anim) = &self.animation
            && anim.duration() > 0.0
        {
            let next = (self.anim_time + dt) % anim.duration();
            self.seek_animation(next);
            ctx.request_repaint();
        }

        let moving = self.last_move.elapsed() < MOTION_SETTLE;
        let interactive = moving || self.anim_playing;
        if interactive != self.was_interactive {
            self.was_interactive = interactive;
            self.config_dirty = true;
        }
        if moving {
            ctx.request_repaint_after(MOTION_SETTLE / 2);
        }

        // On static scenes (no animation), auto-clear interactive camera motion blur once the
        // camera comes to rest so stopping after a fast drag never leaves a frozen afterimage.
        if self.shutter > 0.0 && self.animation.is_none() && self.scene.prev_frame().is_some() {
            if moving {
                ctx.request_repaint_after(MOTION_SETTLE / 2);
            } else {
                self.scene.reset_temporal_history();
                let ft = self.scene.frame_time();
                self.scene.set_frame_time(FrameTime::at(ft.frame, ft.time));
                let _ = self.scene.take_changes();
                self.worker.send(WorkerCmd::SyncShutter {
                    shutter: self.shutter,
                    fps: self.anim_fps,
                    clear_history: true,
                });
            }
        }

        self.poll_worker(ctx);
        self.flush_config();
    }

    fn ui(&mut self, ui: &mut egui::Ui, _: &mut eframe::Frame) {
        let ctx = ui.ctx().clone();
        self.poll_worker(&ctx);
        self.keys(&ctx);
        self.toolbar(ui);
        self.statusbar(ui);
        if self.show_panels {
            self.inspector(ui);
        }
        self.viewport(ui, &ctx);
        self.help(&ctx);
        self.flush_config();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn camera() -> Camera {
        Camera {
            transform: [
                [1.0, 0.0, 0.0, 1.0],
                [0.0, 1.0, 0.0, 2.0],
                [0.0, 0.0, 1.0, 5.0],
            ],
            focus_distance: 5.0,
            ..Camera::default()
        }
    }

    #[test]
    fn orbit_rebuilds_the_camera_it_came_from() {
        let cam = camera();
        let back = Orbit::from_camera(&cam).camera(&cam);
        for (a, b) in back
            .transform
            .iter()
            .flatten()
            .zip(cam.transform.iter().flatten())
        {
            assert!(
                (a - b).abs() < 1e-4,
                "{:?} vs {:?}",
                back.transform,
                cam.transform
            );
        }
    }

    #[test]
    fn about_keeps_the_view_and_pivots_at_the_scene_center() {
        let cam = camera();
        let o = Orbit::about(&cam, Some([1.0, 2.0, -3.0]));
        assert!((o.dist - 8.0).abs() < 1e-4, "{}", o.dist);
        let back = o.camera(&cam);
        assert!(
            back.transform
                .iter()
                .flatten()
                .zip(cam.transform.iter().flatten())
                .all(|(a, b)| (a - b).abs() < 1e-4)
        );
        // A center behind the camera keeps the glTF pivot.
        assert_eq!(Orbit::about(&cam, Some([0.0, 0.0, 20.0])).dist, 5.0);
    }

    #[test]
    fn walking_keeps_the_pivot_at_the_scene_depth() {
        let cam = camera();
        let center = Some([1.0, 2.0, -3.0]);
        let mut o = Orbit::about(&cam, center);
        o.walk(2.0, 0.5, 0.0);
        o.repivot(center);
        // 2 units closer, and the pivot sits on the view axis at that depth.
        assert!((o.dist - 6.0).abs() < 1e-4, "{}", o.dist);
        let (_, _, z) = o.axes();
        let eye = o.eye();
        assert!((0..3).all(|a| (o.target[a] - (eye[a] - z[a] * o.dist)).abs() < 1e-4));
    }

    #[test]
    fn look_keeps_the_eye_and_walk_moves_it_along_the_view() {
        let mut o = Orbit::from_camera(&camera());
        let eye = o.eye();
        o.look(120.0, -40.0);
        assert!(o.eye().iter().zip(eye).all(|(a, b)| (a - b).abs() < 1e-4));
        let (_, _, z) = o.axes();
        o.walk(1.0, 0.0, 0.0);
        let moved: Vec<f32> = o.eye().iter().zip(eye).map(|(a, b)| a - b).collect();
        assert!(
            moved.iter().zip(z).all(|(m, z)| (m + z).abs() < 1e-4),
            "{moved:?}"
        );
    }
}
