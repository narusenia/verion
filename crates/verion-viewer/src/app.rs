use std::{
    path::PathBuf,
    time::{Duration, Instant},
};

use eframe::egui::{self, Align, Align2, Color32, Key, Layout, PointerButton, RichText};
use egui_material_icons::icons::*;
use verion_gpu::{
    Accumulation as _, Adaptive, Aovs, Integrator, LightingAovs, NrcSettings, PathConfig,
    RayTracingBackend, Restir, VcmConfig,
};

/// The GPU backend of this platform (REQ-GPU-003): each platform builds exactly one.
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

use verion_render_io::SceneAnimation;
use verion_scene::{Camera, FrameTime, Light, Material, Oetf, OutputTransform, Scene, ToneMap};
use verion_stylization::{ColorGrade, Frame, PostFrame};

use crate::{
    material_ui::{self, Clipboard},
    theme::{ACCENT, BACKGROUND, BORDER, MUTED, SUCCESS, WARNING},
    widgets::{self, kv, section},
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

#[derive(Clone, Copy, PartialEq, Eq)]
enum Engine {
    VerionPt,
    VerionRt,
    Aerion,
}

const AERION_SETTLE_FRAMES: u32 = 48;

struct AerionState {
    ctx: AerionContext,
    scene: Option<AerionRenderScene>,
    renderer: Option<AerionRenderer>,
    temporal: aerion_core::TemporalOptions,
    gi: aerion_core::GiOptions,
    adaptive: aerion_core::AdaptiveQualityOptions,
    scheduler: aerion_core::AdaptiveQualityScheduler,
    gpu_culling: bool,
    cull_stats: aerion_core::CullStats,
    beauty: Vec<[f32; 3]>,
    timings: Option<aerion_core::FrameTimings>,
    scene_dirty: bool,
    remaining_frames: u32,
}

impl AerionState {
    fn settle_frames(&self) -> u32 {
        if self.temporal.enabled || self.gi.enabled {
            AERION_SETTLE_FRAMES
        } else {
            1
        }
    }
}

/// Samples per GPU dispatch start here and adapt: a dispatch blocks the UI, so each one is sized to
/// take about `FRAME_BUDGET`.
const START_CHUNK: f32 = 4.0;
const MAX_CHUNK: f32 = 16.0;
const FRAME_BUDGET: f32 = 0.014;

/// Longest side of the render. The accumulation is read back to the CPU every frame, so a bigger
/// window does not mean a bigger render.
const MAX_SIDE: f32 = 1024.0;
const MIN_SIDE: f32 = 64.0;
/// A window resize re-renders only after the size has been stable this long.
const RESIZE_SETTLE: Duration = Duration::from_millis(300);
/// After this long without camera motion the first-hit AOVs are redone.
const MOTION_SETTLE: Duration = Duration::from_millis(150);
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

#[derive(Clone, Copy, PartialEq)]
enum View {
    Beauty,
    Albedo,
    Normal,
    Depth,
    /// Samples per pixel, white at the max spp (adaptive sampling).
    Samples,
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

pub struct App {
    scene: Scene,
    renderer: Backend,
    acc: Accumulation,
    normals: Vec<[f32; 3]>,
    aov: Aovs,
    width: u32,
    height: u32,
    max_spp: u32,
    engine: Engine,
    aerion: AerionState,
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
    temporal_acc: verion_render::TemporalAccumulator,
    last_linear: Vec<[f32; 3]>,
    /// Neural radiance cache (M7): learns the indirect light; opt-in, biased, excludes ReSTIR. `nrc_error` is why the
    /// backend refused it (the Vulkan backend has none yet).
    nrc: bool,
    nrc_cfg: NrcSettings,
    nrc_error: Option<String>,
    /// Pixels that still take samples, counted after each accumulate.
    active: usize,
    /// Denoise the finished (or paused) accumulation with OIDN (ADR-0013).
    denoise: bool,
    /// Loaded on first use; the error is shown when OIDN is missing.
    denoiser: Option<Result<verion_denoise::Denoiser, String>>,
    /// Denoised beauty and lighting split for the accumulation at this sample count.
    denoised: Option<(u32, Vec<[f32; 3]>, Option<LightingAovs>)>,
    paused: bool,
    grade: ColorGrade,
    /// View-only tone mapper for display.
    tone_map: ToneMap,
    /// View-only gain in stops for the beauty pass.
    exposure: f32,
    /// The texture is stale: samples, view or a parameter changed.
    dirty: bool,
    texture: Option<egui::TextureHandle>,
    /// What the texture shows, linear, for the pixel readout.
    shown: Vec<[f32; 3]>,
    hover: Option<(usize, usize)>,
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
    /// The camera moved recently: samples are kept small and the AOVs wait.
    last_move: Instant,
    aov_stale: bool,
    /// New samples wait here until the picture may be rebuilt (see `upload_due`).
    samples_dirty: bool,
    chunk: f32,
    last_upload: Instant,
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
        let ctx = Backend::context().map_err(|e| format!("GPU ray tracing is required: {e}"))?;
        let mut renderer = Backend::new(&ctx, &scene).map_err(|e| format!("renderer: {e:?}"))?;
        let engine = if args.aerion {
            Engine::Aerion
        } else if args.rt {
            Engine::VerionRt
        } else {
            Engine::VerionPt
        };
        if engine == Engine::VerionRt {
            renderer.set_integrator(Integrator::Vcm);
        }
        let aerion = AerionState {
            ctx,
            scene: None,
            renderer: None,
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
            scheduler: aerion_core::AdaptiveQualityScheduler::new(1.0, 1),
            gpu_culling: true,
            cull_stats: aerion_core::CullStats::default(),
            beauty: Vec::new(),
            timings: None,
            scene_dirty: true,
            remaining_frames: if engine == Engine::Aerion {
                AERION_SETTLE_FRAMES
            } else {
                0
            },
        };
        let (w, h) = (args.width, args.height);
        let mut acc = renderer
            .new_accumulation(w, h, false)
            .map_err(|e| format!("render: {e:?}"))?;
        let (normals, aov) = renderer
            .ensure_gbuffer(&mut acc)
            .map_err(|e| format!("gbuffer: {e:?}"))?;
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
            aov_stale: false,
            samples_dirty: false,
            chunk: START_CHUNK,
            last_upload: Instant::now(),
            original_materials: scene.materials().to_vec(),
            scene,
            renderer,
            acc,
            normals,
            aov,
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
            temporal_acc: verion_render::TemporalAccumulator::new(),
            last_linear: Vec::new(),
            nrc: false,
            nrc_cfg: NrcSettings::default(),
            nrc_error: None,
            active: (w * h) as usize,
            denoise: false,
            denoiser: None,
            denoised: None,
            paused: false,
            grade: ColorGrade::default(),
            tone_map: ToneMap::AgX,
            exposure: 0.0,
            dirty: true,
            texture: None,
            shown: Vec::new(),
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

    fn mark_aerion_dirty(&mut self) {
        self.aerion.remaining_frames = self.aerion.settle_frames();
    }

    fn sync_aerion_changes(&mut self, changes: &verion_scene::Changes) {
        if self.engine == Engine::Aerion {
            if let Some(rscene) = self.aerion.scene.as_mut() {
                if let Err(e) = rscene.update(&self.scene, changes) {
                    eprintln!("aerion update: {e:?}");
                    self.aerion.scene_dirty = true;
                }
            } else {
                self.aerion.scene_dirty = true;
            }
            self.aerion.remaining_frames = self.aerion.settle_frames();
        } else if self.aerion.scene.is_some() {
            self.aerion.scene_dirty = true;
        }
    }

    fn set_engine(&mut self, engine: Engine) {
        if self.engine == engine {
            return;
        }
        let was_aerion = self.engine == Engine::Aerion;
        self.engine = engine;
        match engine {
            Engine::Aerion => {
                self.aerion.remaining_frames = self.aerion.settle_frames();
                self.dirty = true;
            }
            Engine::VerionPt => {
                self.renderer.set_integrator(self.integrator);
                if was_aerion {
                    self.refresh_aovs();
                } else {
                    self.restart();
                }
            }
            Engine::VerionRt => {
                self.renderer.set_integrator(Integrator::Vcm);
                if was_aerion {
                    self.refresh_aovs();
                } else {
                    self.restart();
                }
            }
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
        let mut opts = aerion_core::RenderOptions::new(self.width, self.height);
        opts.stylized = self.stylized;
        opts.multiscatter = self.multiscatter;
        opts.temporal = self.aerion.temporal;
        opts.gi = self.aerion.gi;
        opts.gpu_culling = self.aerion.gpu_culling;
        opts.hiz_culling = self.aerion.gpu_culling;
        opts.anti_aliasing = true;
        opts.grade = verion_gpu::PostGrade {
            exposure: self.grade.exposure,
            saturation: self.grade.saturation,
            white_balance: self.grade.white_balance,
            bloom_intensity: self.grade.bloom_intensity,
            bloom_threshold: self.grade.bloom_threshold,
            bloom_radius: self.grade.bloom_radius,
            chromatic_aberration: self.grade.chromatic_aberration,
            contrast: self.grade.contrast,
            vignette_intensity: self.grade.vignette_intensity,
            vignette_smoothness: self.grade.vignette_smoothness,
            grain_intensity: self.grade.grain_intensity,
            sharpen: self.grade.sharpen,
        };
        match renderer.render(rscene, &self.scene, opts) {
            Ok(timings) => {
                let gpu_ms = timings.total_gpu_ms;
                self.aerion.cull_stats = renderer.last_cull_stats();
                self.aerion.timings = Some(timings);
                self.aerion.beauty = renderer.read_beauty();
                if self.aerion.scheduler.record_and_adjust(
                    gpu_ms,
                    self.aerion.adaptive,
                    &mut self.aerion.temporal,
                ) {
                    let settle = if self.aerion.temporal.enabled || self.aerion.gi.enabled {
                        AERION_SETTLE_FRAMES
                    } else {
                        1
                    };
                    self.aerion.remaining_frames = self.aerion.remaining_frames.max(settle);
                }
                self.aerion.remaining_frames = self.aerion.remaining_frames.saturating_sub(1);
                let pixels = self.width as usize * self.height as usize;
                let need_aovs = self.view != View::Beauty
                    || self.aov.depth.len() != pixels
                    || self.aerion.remaining_frames == 0;
                if need_aovs {
                    if let Some((n, a)) = renderer.read_aovs() {
                        self.normals = n;
                        self.aov = a;
                        self.aov_stale = false;
                    }
                } else {
                    self.aov_stale = true;
                }
                self.dirty = true;
            }
            Err(e) => {
                eprintln!("aerion render: {e:?}");
                self.aerion.remaining_frames = 0;
            }
        }
    }

    /// The first-hit AOVs belong to the camera and the size.
    fn fetch_aovs(&mut self) {
        if self.engine == Engine::Aerion {
            if let Some(renderer) = self.aerion.renderer.as_ref()
                && let Some((n, a)) = renderer.read_aovs()
            {
                self.normals = n;
                self.aov = a;
                self.aov_stale = false;
            } else {
                self.mark_aerion_dirty();
            }
            return;
        }
        match self.renderer.ensure_gbuffer(&mut self.acc) {
            Ok((n, a)) => (self.normals, self.aov) = (n, a),
            Err(e) => eprintln!("aovs: {e:?}"),
        }
        self.aov_stale = false;
    }

    /// New AOVs and a new accumulation, for a change of size, scene or renderer.
    fn refresh_aovs(&mut self) {
        self.restart();
        self.fetch_aovs();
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

    /// Pushes the scene camera (orbit pose plus lens) to the renderer. The AOVs only matter to the
    /// stylized and AOV views, so for the beauty pass they are redone once the camera settles;
    /// reading them back every frame is what makes flying choppy.
    fn move_camera(&mut self) {
        let prev_cam = *self.scene.camera();
        let mut cam = self.orbit.camera(&prev_cam);
        if !self.focus_locked {
            cam.focus_distance = self.focus_distance.max(1e-3);
        } else {
            self.focus_distance = cam.focus_distance;
        }
        // Reset Aerion SVGF history on violent single-frame camera snaps/whips so rapid swings
        // never leave lingering specular/GI ghosting after stopping.
        if self.engine == Engine::Aerion && self.shutter <= 0.0 {
            let cos_rot = prev_cam.transform[0][2] * cam.transform[0][2]
                + prev_cam.transform[1][2] * cam.transform[1][2]
                + prev_cam.transform[2][2] * cam.transform[2][2];
            let dx = cam.transform[0][3] - prev_cam.transform[0][3];
            let dy = cam.transform[1][3] - prev_cam.transform[1][3];
            let dz = cam.transform[2][3] - prev_cam.transform[2][3];
            let move_dist = (dx * dx + dy * dy + dz * dz).sqrt();
            if (cos_rot < 0.992 || move_dist > self.orbit.dist.max(0.1) * 0.15)
                && let Some(renderer) = self.aerion.renderer.as_mut()
            {
                renderer.reset_temporal_history();
            }
        }
        if self.temporal && self.shutter <= 0.0 && !self.last_linear.is_empty() && !self.aov_stale {
            self.temporal_acc.record(
                self.width as usize,
                self.height as usize,
                &self.last_linear,
                &self.normals,
                &self.aov,
            );
        }
        if self.shutter > 0.0 {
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
            self.scene.set_camera(scaled_prev);
            self.scene.set_frame_time(FrameTime::at(f0, f0 as f32 * dt));
            self.scene.advance_frame(
                FrameTime::at(f1, f1 as f32 * dt).with_shutter(0.0, self.shutter * dt),
            );
            self.scene.set_camera(cam);
            let changes = self.scene.take_changes();
            if let Err(e) = self.renderer.update(&self.scene, &changes) {
                eprintln!("update: {e:?}");
            }
            self.sync_aerion_changes(&changes);
            self.temporal_acc.reset();
        } else if self.temporal || self.restir {
            let dt = 1.0 / self.anim_fps.max(1.0);
            let f1 = self.frame_counter + 1;
            self.frame_counter = f1;
            self.scene.advance_frame(FrameTime::at(f1, f1 as f32 * dt));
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
        self.last_move = Instant::now();
        if self.view == View::Beauty && !self.stylized && !self.temporal {
            self.aov_stale = true;
            self.restart();
        } else {
            self.refresh_aovs();
        }
    }

    /// Evaluates the glTF animation at `time` (seconds), optionally populating `prev_frame` for
    /// physical camera motion blur when `self.shutter > 0`.
    fn seek_animation(&mut self, time: f32) {
        let Some(anim) = self.animation.clone() else {
            return;
        };
        let dur = anim.duration();
        let t = if dur > 0.0 { time.clamp(0.0, dur) } else { 0.0 };
        self.anim_time = t;
        let dt = 1.0 / self.anim_fps.max(1.0);
        let frame = (t * self.anim_fps).round() as u32;
        let lens = *self.scene.camera();
        let restore_lens = |scene: &mut Scene, focus_locked: bool, focus_distance: f32| {
            let mut c = *scene.camera();
            c.vertical_fov = lens.vertical_fov;
            c.aperture_radius = lens.aperture_radius;
            if !focus_locked {
                c.focus_distance = focus_distance.max(1e-3);
            }
            scene.set_camera(c);
        };
        if self.temporal && self.shutter <= 0.0 && !self.last_linear.is_empty() && !self.aov_stale {
            self.temporal_acc.record(
                self.width as usize,
                self.height as usize,
                &self.last_linear,
                &self.normals,
                &self.aov,
            );
        }
        if self.shutter > 0.0 && t > 0.0 {
            let prev_t = (t - dt).max(0.0);
            anim.apply(&mut self.scene, prev_t);
            restore_lens(&mut self.scene, self.focus_locked, self.focus_distance);
            self.scene
                .set_frame_time(FrameTime::at(frame.saturating_sub(1), prev_t));
            self.scene
                .advance_frame(FrameTime::at(frame, t).with_shutter(0.0, self.shutter * dt));
            anim.apply(&mut self.scene, t);
            restore_lens(&mut self.scene, self.focus_locked, self.focus_distance);
            self.temporal_acc.reset();
        } else if self.temporal || self.restir {
            self.scene.advance_frame(FrameTime::at(frame, t));
            anim.apply(&mut self.scene, t);
            restore_lens(&mut self.scene, self.focus_locked, self.focus_distance);
        } else {
            self.scene.reset_temporal_history();
            self.scene.set_frame_time(FrameTime::at(frame, t));
            anim.apply(&mut self.scene, t);
            restore_lens(&mut self.scene, self.focus_locked, self.focus_distance);
        }
        let cam = *self.scene.camera();
        if cam.transform != lens.transform {
            self.orbit = Orbit::about(&cam, self.center());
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
        if self.is_aerion() {
            self.dirty = true;
            return;
        }
        if self.restir && self.shutter <= 0.0 && motion_only && self.acc.samples() > 0 {
            match self
                .renderer
                .new_accumulation(self.width, self.height, self.stylized)
            {
                Ok(mut next) => {
                    if let Err(e) = self.renderer.reproject_restir(&self.acc, &mut next) {
                        eprintln!("restir reproject: {e:?}");
                    }
                    self.acc = next;
                    self.denoised = None;
                    self.active = (self.width * self.height) as usize;
                    self.dirty = true;
                    self.fetch_aovs();
                    return;
                }
                Err(e) => eprintln!("restart: {e:?}"),
            }
        }
        self.refresh_aovs();
    }

    /// Updates the renderer's shutter fraction and clears `prev_frame` when motion blur is off.
    fn sync_shutter(&mut self) {
        if self.animation.is_some() {
            let t = self.anim_time;
            self.seek_animation(t);
            return;
        }
        if self.shutter <= 0.0 {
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
        let changes = self.scene.take_changes();
        if let Err(e) = self.renderer.update(&self.scene, &changes) {
            eprintln!("update: {e:?}");
        }
        self.sync_aerion_changes(&changes);
        self.restart();
    }

    /// Sends the scene edits made since the last call to the renderer, which redoes only what they
    /// touch (REQ-ACC-003), and starts the accumulation over (IPR, REQ-VIEW-003).
    fn apply_edits(&mut self) {
        let changes = self.scene.take_changes();
        if changes.is_empty() {
            return;
        }
        self.sync_aerion_changes(&changes);
        match self.renderer.update(&self.scene, &changes) {
            Ok(_) => self.refresh_aovs(),
            Err(e) => eprintln!("update: {e:?}"),
        }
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
            self.refresh_aovs();
        } else {
            ctx.request_repaint_after(RESIZE_SETTLE / 3);
        }
    }

    /// Only the stylized beauty reads the per-component lighting buffers, which are ~65 floats per
    /// pixel; skipping them keeps a restart per frame cheap while the camera moves.
    fn restart(&mut self) {
        if self.is_aerion() {
            self.mark_aerion_dirty();
            self.dirty = true;
            return;
        }
        let (w, h) = (self.width, self.height);
        let acc = self.renderer.new_accumulation(w, h, self.stylized);
        match acc {
            Ok(acc) => {
                self.active = acc.active_pixels();
                self.acc = acc;
            }
            Err(e) => eprintln!("render: {e:?}"),
        }
        self.denoised = None;
        self.dirty = true;
    }

    fn adaptive_setting(&self) -> Option<Adaptive> {
        self.adaptive.then_some(Adaptive {
            threshold: self.adaptive_threshold,
            min_spp: self.adaptive_min_spp,
        })
    }

    /// The accumulation reached the max spp, or adaptive sampling stopped every pixel.
    fn done(&self) -> bool {
        self.acc.samples() >= self.max_spp || self.active == 0
    }

    /// Denoising takes about a second, so it runs once the accumulation is done or paused.
    fn denoise_ready(&self) -> bool {
        self.denoise && self.acc.samples() > 0 && (self.done() || self.paused)
    }

    /// Beauty and (stylized only) lighting split, denoised when `denoise_ready`. A stylized frame
    /// denoises the Pass input, so Toon bands are cut after the denoiser (as `render-cli` does).
    fn beauty_inputs(&mut self) -> (Vec<[f32; 3]>, Option<LightingAovs>) {
        let lighting = || {
            if self.stylized {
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
                albedo: Some(&self.aov.albedo),
                normal: Some(&self.normals),
            };
            let (w, h) = (self.width as usize, self.height as usize);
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

    /// The displayed image in the working space (linear), before the display transform.
    fn linear_image(&mut self) -> Vec<[f32; 3]> {
        match self.view {
            View::Albedo => self.aov.albedo.clone(),
            View::Normal => self
                .normals
                .iter()
                .map(|n| n.map(|v| v * 0.5 + 0.5))
                .collect(),
            View::Samples => {
                let max = self.max_spp.max(1) as f32;
                match self.acc.sample_counts() {
                    Some(n) => n.iter().map(|&n| [n as f32 / max; 3]).collect(),
                    None => vec![[self.acc.samples() as f32 / max; 3]; self.shown_len()],
                }
            }
            View::Depth => {
                let far = self.aov.depth.iter().copied().fold(0.0, f32::max).max(1e-6);
                self.aov.depth.iter().map(|d| [d / far; 3]).collect()
            }
            View::Beauty => {
                if self.engine == Engine::Aerion {
                    return self.aerion.beauty.clone();
                }
                if self.stylized && !self.denoise_ready() && self.acc.samples() > 0 {
                    let grade = verion_gpu::PostGrade {
                        exposure: self.grade.exposure,
                        saturation: self.grade.saturation,
                        white_balance: self.grade.white_balance,
                        bloom_intensity: self.grade.bloom_intensity,
                        bloom_threshold: self.grade.bloom_threshold,
                        bloom_radius: self.grade.bloom_radius,
                        chromatic_aberration: self.grade.chromatic_aberration,
                        contrast: self.grade.contrast,
                        vignette_intensity: self.grade.vignette_intensity,
                        vignette_smoothness: self.grade.vignette_smoothness,
                        grain_intensity: self.grade.grain_intensity,
                        sharpen: self.grade.sharpen,
                    };
                    match self
                        .renderer
                        .render_stylized(&mut self.acc, &self.scene, &grade)
                    {
                        Ok(mut b) => {
                            if self.temporal
                                && self.shutter <= 0.0
                                && !self.aov_stale
                                && self.acc.samples() <= 8
                            {
                                self.temporal_acc.blend_with_history(
                                    self.width as usize,
                                    self.height as usize,
                                    &mut b,
                                    &self.normals,
                                    &self.aov,
                                    self.temporal_cfg,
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
                if let (true, Some(l)) = (self.stylized, lighting) {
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
                            width: self.width as usize,
                        },
                    );
                    verion_stylization::outline(
                        self.scene.materials(),
                        &PostFrame {
                            width: self.width as usize,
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
                    verion_stylization::color_grade(&mut beauty, &self.grade);
                }
                if self.temporal
                    && self.shutter <= 0.0
                    && !self.aov_stale
                    && self.acc.samples() > 0
                    && (self.acc.samples() <= 8 || self.anim_playing)
                {
                    self.temporal_acc.blend_with_history(
                        self.width as usize,
                        self.height as usize,
                        &mut beauty,
                        &self.normals,
                        &self.aov,
                        self.temporal_cfg,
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

    fn shown_len(&self) -> usize {
        self.width as usize * self.height as usize
    }

    /// Rebuilding the picture reads the whole accumulation back and converts every pixel, so it is
    /// done often while the image is rough (few samples) and rarely once it has converged.
    fn upload_due(&self) -> bool {
        let spp = self.acc.samples();
        let wait = Duration::from_millis((u64::from(spp) / 2).clamp(30, 500));
        let moving = self.last_move.elapsed() < MOTION_SETTLE;
        moving || self.done() || self.paused || self.last_upload.elapsed() >= wait
    }

    /// Stylization needs the lighting buffers, so switching it starts a new accumulation.
    fn set_stylized(&mut self, on: bool) {
        self.stylized = on;
        self.restart();
    }

    fn refresh_picture(&mut self, ctx: &egui::Context) {
        if self.engine == Engine::Aerion {
            let pixels = self.width as usize * self.height as usize;
            if self.aerion.remaining_frames > 0 && self.aerion.beauty.len() != pixels {
                self.render_aerion_frame();
            }
            if self.view != View::Beauty && self.aov_stale {
                self.fetch_aovs();
                self.dirty = true;
            }
        }
        if self.samples_dirty && self.upload_due() {
            self.dirty = true;
        }
        if self.dirty {
            self.upload(ctx);
        }
    }

    fn upload(&mut self, ctx: &egui::Context) {
        // A fresh accumulation has no samples and averages to black; keep the last picture until
        // the first samples land. After a resize the old picture no longer fits, so show black then.
        let fits = self.shown.len() == self.width as usize * self.height as usize;
        if !self.is_aerion() && self.view == View::Beauty && self.acc.samples() == 0 && fits {
            return;
        }
        let display = OutputTransform {
            target: verion_scene::ColorSpace::LinearRec709,
            tone_map: self.tone_map,
            oetf: Oetf::Srgb,
        };
        let space = self.scene.working_space();
        let mut lin = self.linear_image();
        if self.view == View::Beauty && self.exposure != 0.0 {
            let gain = self.exposure.exp2();
            for p in &mut lin {
                *p = p.map(|v| v * gain);
            }
        }
        let rgb: Vec<u8> = lin
            .iter()
            .flat_map(|p| display.apply(space, *p).map(|v| (v * 255.0 + 0.5) as u8))
            .collect();
        self.shown = lin;
        let image = egui::ColorImage::from_rgb([self.width as usize, self.height as usize], &rgb);
        match &mut self.texture {
            Some(t) => t.set(image, egui::TextureOptions::NEAREST),
            None => {
                self.texture = Some(ctx.load_texture("view", image, egui::TextureOptions::NEAREST));
            }
        }
        self.dirty = false;
        self.samples_dirty = false;
        self.last_upload = Instant::now();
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
                self.dirty = true;
            }
        }
        if pressed(Key::T) {
            self.set_stylized(!self.stylized);
        }
        if pressed(Key::Space) {
            self.paused = !self.paused;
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
                        self.dirty = true;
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
                        let spp = self.acc.samples();
                        let rate = if self.paused || self.done() {
                            String::new()
                        } else {
                            format!("  {:.0} spp/s", self.spp_rate)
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
                match self.hover.filter(|_| !self.shown.is_empty()) {
                    Some((x, y)) => {
                        let i = y * self.width as usize + x;
                        let c = self.shown[i];
                        let n = self.normals[i];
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
                        let mat = self.aov.material_id[i];
                        let mat = if mat == 0 { "-".into() } else { format!("{}", mat - 1) };
                        ui.label(mono(format!(
                            "({x},{y})  RGB {:.3} {:.3} {:.3}  Z {:.3}  N {:+.2} {:+.2} {:+.2}  mat {mat}  obj {}",
                            c[0], c[1], c[2], self.aov.depth[i], n[0], n[1], n[2],
                            self.aov.object_id[i].saturating_sub(1),
                        )));
                    }
                    None => {
                        ui.label(mono("hover the image for pixel values".into()));
                    }
                }
                ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                    let eye = self.orbit.eye();
                    ui.label(mono(format!(
                        "{}x{}  eye {:.2} {:.2} {:.2}  {:.0} fps",
                        self.width, self.height, eye[0], eye[1], eye[2], self.fps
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
            let changes = self.scene.take_changes();
            let _ = self.renderer.update(&self.scene, &changes);
            self.sync_aerion_changes(&changes);
            self.restart();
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
                if let Some(r) = self.aerion.renderer.as_mut() {
                    r.reset_temporal_history();
                }
                self.aerion.remaining_frames = self.aerion.settle_frames();
                self.dirty = true;
            }
            return;
        }
        let spp = self.acc.samples();
        kv(ui, "samples", format!("{spp} / {}", self.max_spp));
        kv(ui, "gpu time", format!("{:.2} s", self.acc.gpu_seconds()));
        kv(ui, "size", format!("{} x {}", self.width, self.height));
        widgets::row(ui, "max spp", |ui| {
            ui.add(
                egui::DragValue::new(&mut self.max_spp)
                    .speed(16.0)
                    .range(1..=1_000_000),
            )
        });
        if widgets::checkbox(
            ui,
            &mut self.multiscatter,
            "Multiple-scattering compensation",
        ) {
            self.renderer.set_multiscatter(self.multiscatter);
            self.restart();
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
                self.renderer.set_integrator(integrator);
                self.restart();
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
                self.renderer.set_vcm_config(self.vcm_config);
                self.restart();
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
            self.renderer.set_path_config(self.path_config);
            self.restart();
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
                self.renderer.set_adaptive(self.adaptive_setting());
                self.restart();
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
                self.renderer
                    .set_restir(self.restir.then_some(self.restir_cfg));
                self.restart();
            }
        }
        let temporal_changed = ui
            .add_enabled_ui(self.shutter <= 0.0, |ui| {
                widgets::checkbox(ui, &mut self.temporal, "Temporal stabilization")
            })
            .inner;
        if temporal_changed {
            self.temporal_acc.reset();
            self.last_linear.clear();
            if self.temporal {
                self.refresh_aovs();
            }
        }
        ui.add_enabled_ui(self.temporal && self.shutter <= 0.0, |ui| {
            widgets::row(ui, "temporal alpha", |ui| {
                ui.add(egui::Slider::new(&mut self.temporal_cfg.alpha, 0.05..=1.0))
            });
        });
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
                self.apply_nrc();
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
            self.dirty = true;
        }
        if self.denoise
            && let Some(Err(e)) = &self.denoiser
        {
            ui.colored_label(WARNING, e);
        }
    }

    /// Sends the cache switch (and ReSTIR, which it replaces) to the backend; a refusal turns the switch back off.
    fn apply_nrc(&mut self) {
        let nrc = self.nrc.then_some(self.nrc_cfg);
        self.nrc_error = self
            .renderer
            .set_nrc(nrc)
            .err()
            .map(|e| format!("Neural radiance cache unavailable: {e:?}"));
        if self.nrc_error.is_some() {
            self.nrc = false;
        }
        self.renderer
            .set_restir((self.restir && !self.nrc).then_some(self.restir_cfg));
        self.restart();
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
        if before.1 != self.grade {
            self.mark_aerion_dirty();
        }
        self.dirty |= before != (self.exposure, self.grade, self.tone_map);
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
            self.scene.set_material(id, edited);
            if physical {
                self.apply_edits();
            } else {
                // Stylization is a post pass: no new samples are needed.
                self.dirty = true;
            }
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
                self.apply_edits();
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
            }
        }
        if changed {
            self.apply_edits();
        }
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
                    (
                        (u * self.width as f32) as usize,
                        (v * self.height as f32) as usize,
                    )
                });
                if r.clicked_by(PointerButton::Primary)
                    && let Some((x, y)) = self.hover
                {
                    if self.aov_stale {
                        self.fetch_aovs();
                    }
                    let idx = y * self.width as usize + x;
                    if ctx.input(|i| i.modifiers.alt) {
                        let depth = self.aov.depth[idx];
                        if depth > 0.0 {
                            self.focus_locked = false;
                            self.focus_distance = depth;
                            self.move_camera();
                        }
                    } else {
                        let id = self.aov.material_id[idx];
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
        // On static scenes (no animation), auto-clear interactive camera motion blur once the
        // camera comes to rest so stopping after a fast drag never leaves a frozen afterimage.
        if self.shutter > 0.0 && self.animation.is_none() && self.scene.prev_frame().is_some() {
            if moving {
                ctx.request_repaint_after(MOTION_SETTLE / 2);
            } else {
                self.scene.reset_temporal_history();
                let ft = self.scene.frame_time();
                self.scene.set_frame_time(FrameTime::at(ft.frame, ft.time));
                let changes = self.scene.take_changes();
                if let Err(e) = self.renderer.update(&self.scene, &changes) {
                    eprintln!("update: {e:?}");
                }
                self.sync_aerion_changes(&changes);
                if !self.is_aerion() {
                    self.restart();
                }
                ctx.request_repaint();
            }
        }
        if self.is_aerion() {
            if !self.paused && (self.aerion.remaining_frames > 0 || self.anim_playing) {
                self.render_aerion_frame();
                if self.aerion.remaining_frames > 0 || self.anim_playing {
                    ctx.request_repaint();
                }
            }
            return;
        }
        if self.aov_stale {
            if moving {
                ctx.request_repaint_after(MOTION_SETTLE / 3);
            } else {
                self.fetch_aovs();
            }
        }
        if !self.paused && !self.done() {
            let chunk = if moving { 1 } else { self.chunk.round() as u32 };
            let n = chunk.min(self.max_spp - self.acc.samples());
            let started = Instant::now();
            match self.renderer.accumulate(&mut self.acc, n) {
                Ok(()) => {
                    self.active = self.acc.active_pixels();
                    self.samples_dirty = true;
                }
                Err(e) => eprintln!("render: {e:?}"),
            }
            let took = started.elapsed().as_secs_f32().max(1e-4);
            let fit = n as f32 * FRAME_BUDGET / took;
            self.chunk = (self.chunk * 0.7 + fit * 0.3).clamp(1.0, MAX_CHUNK);
            self.spp_rate += (n as f32 / dt - self.spp_rate) * 0.1;
            ctx.request_repaint();
        }
    }

    fn ui(&mut self, ui: &mut egui::Ui, _: &mut eframe::Frame) {
        let ctx = ui.ctx().clone();
        // Show the samples `logic` just gathered before input can restart the accumulation;
        // the other way round, a camera that moves every frame would never reach the screen.
        self.refresh_picture(&ctx);
        self.keys(&ctx);
        self.toolbar(ui);
        self.statusbar(ui);
        if self.show_panels {
            self.inspector(ui);
        }
        self.refresh_picture(&ctx);
        self.viewport(ui, &ctx);
        self.help(&ctx);
        // `logic()` runs before `ui()`, so camera zoom/orbit or inspector edits handled in `ui()`
        // after a converged frame must explicitly schedule the next repaint for both engines.
        let needs_repaint = if self.is_aerion() {
            !self.paused && (self.aerion.remaining_frames > 0 || self.anim_playing)
        } else {
            (!self.paused && !self.done()) || self.aov_stale || self.samples_dirty || self.dirty
        };
        if needs_repaint {
            ctx.request_repaint();
        }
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
