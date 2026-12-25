//! C ABI session, job, progressive preview and frame result types (`VerionEngine`, `VerionJob`,
//! `VerionLatest`, `VerionFrame`).

use std::{
    ffi::c_char,
    ptr,
    sync::{
        Arc, Condvar, Mutex,
        atomic::{AtomicU64, Ordering},
        mpsc,
    },
    thread,
    time::{Duration, Instant},
};

use verion_render::{Control, Frame, Session};

use crate::{
    scene::VerionScene,
    types::{
        ApiError, ParsedSettings, VerionBackendEngine, VerionGpuSurfaceHandle, VerionJobStats,
        VerionLatestView, VerionRenderSettings, VerionStatus, convert_settings, cstr_to_str,
        run_ffi,
    },
};

#[cfg(target_os = "macos")]
type Backend = verion_gpu_metal::Renderer;
#[cfg(not(target_os = "macos"))]
type Backend = verion_gpu_vulkan::Renderer;
#[cfg(target_os = "macos")]
use aerion_metal::{
    AerionRenderer, MetalContext as AerionContext, MetalRenderScene as AerionRenderScene,
};
#[cfg(not(target_os = "macos"))]
use aerion_vulkan::{
    AerionRenderer, VulkanContext as AerionContext, VulkanRenderScene as AerionRenderScene,
};

const PARTIAL_EVERY: Duration = Duration::from_millis(500);
const PUBLISH_EVERY: Duration = Duration::from_millis(40);
const PUBLISH_EVERY_AERION: Duration = Duration::from_millis(16);

pub struct VerionLatest {
    version: u64,
    samples: u32,
    width: u32,
    height: u32,
    rgba: Vec<f32>,
}

struct LightingBuffers {
    direct_diffuse: Vec<f32>,
    indirect_diffuse: Vec<f32>,
    specular: Vec<f32>,
    transmission: Vec<f32>,
    emission: Vec<f32>,
    visibility: Vec<f32>,
    light_groups: [Vec<f32>; verion_gpu::readback::LIGHT_GROUP_COUNT],
}

pub struct VerionFrame {
    width: u32,
    height: u32,
    samples: u32,
    physical: bool,
    denoise_s: f64,
    stylize_s: f64,
    combined: Vec<f32>,
    normal: Option<Vec<f32>>,
    albedo: Option<Vec<f32>>,
    depth: Option<Vec<f32>>,
    object_id: Option<Vec<u32>>,
    material_id: Option<Vec<u32>>,
    coverage: Option<Vec<f32>>,
    motion: Option<Vec<f32>>,
    sample_count: Option<Vec<u32>>,
    lighting: Option<LightingBuffers>,
}

fn flat3(v: &[[f32; 3]]) -> Vec<f32> {
    v.iter().flatten().copied().collect()
}

impl VerionFrame {
    fn from_core(f: Frame) -> Self {
        let has_aovs = !f.normal.is_empty();
        let lighting = f.lighting.map(|l| LightingBuffers {
            direct_diffuse: flat3(&l.direct_diffuse),
            indirect_diffuse: flat3(&l.indirect_diffuse),
            specular: flat3(&l.specular),
            transmission: flat3(&l.transmission),
            emission: flat3(&l.emission),
            visibility: l.visibility,
            light_groups: std::array::from_fn(|g| flat3(&l.light_groups[g])),
        });
        Self {
            width: f.width,
            height: f.height,
            samples: f.samples,
            physical: f.physical,
            denoise_s: f.times.denoise_s,
            stylize_s: f.times.stylize_s,
            combined: flat3(&f.beauty),
            normal: has_aovs.then(|| flat3(&f.normal)),
            albedo: has_aovs.then(|| flat3(&f.albedo)),
            depth: has_aovs.then_some(f.depth),
            object_id: has_aovs.then_some(f.object_id),
            material_id: has_aovs.then_some(f.material_id),
            coverage: has_aovs.then_some(f.coverage),
            motion: has_aovs.then(|| f.motion.iter().flatten().copied().collect()),
            sample_count: f.sample_count,
            lighting,
        }
    }
}

#[derive(Default)]
struct Stats {
    first_frame_s: Option<f64>,
    clean_s: Option<f64>,
    edits: u32,
    update_s: f64,
    gpu_ms: Option<f64>,
}

enum State {
    Running,
    Done(Box<Result<Frame, String>>),
    Taken,
}

#[cfg(target_os = "macos")]
struct GpuSurfaceSlot {
    surface: Arc<verion_gpu_metal::SharedSurface>,
    version: u64,
    samples: u32,
}

struct Shared {
    ctl: Control,
    latest: Mutex<Option<VerionLatest>>,
    #[cfg(target_os = "macos")]
    gpu_surface: Mutex<Option<GpuSurfaceSlot>>,
    version: AtomicU64,
    state: Mutex<State>,
    done: Condvar,
    stats: Mutex<Stats>,
}

fn lock<T>(m: &Mutex<T>) -> std::sync::MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|p| p.into_inner())
}

impl Shared {
    fn publish(&self, f: &Frame) -> u64 {
        self.publish_rgb(f.width, f.height, f.samples, &f.beauty)
    }

    fn publish_rgb(&self, width: u32, height: u32, samples: u32, beauty: &[[f32; 3]]) -> u64 {
        let mut rgba = Vec::with_capacity(beauty.len() * 4);
        for p in beauty {
            rgba.extend_from_slice(&[p[0], p[1], p[2], 1.0]);
        }
        let version = self.version.fetch_add(1, Ordering::Relaxed) + 1;
        *lock(&self.latest) = Some(VerionLatest {
            version,
            samples,
            width,
            height,
            rgba,
        });
        version
    }

    #[cfg(target_os = "macos")]
    fn publish_gpu_rgb(
        &self,
        ctx: &verion_gpu_metal::MetalContext,
        width: u32,
        height: u32,
        samples: u32,
        version: u64,
        beauty: &[[f32; 3]],
    ) {
        let mut slot = lock(&self.gpu_surface);
        let needs_new = slot
            .as_ref()
            .is_none_or(|s| s.surface.dimensions() != (width, height));
        if needs_new && let Ok(surf) = ctx.create_shared_surface(width, height) {
            *slot = Some(GpuSurfaceSlot {
                surface: Arc::new(surf),
                version,
                samples,
            });
        }
        if let Some(s) = slot.as_mut()
            && s.surface.write_rgb_f32(beauty).is_ok()
        {
            s.version = version;
            s.samples = samples;
        }
    }

    #[cfg(target_os = "macos")]
    fn publish_gpu_aerion(
        &self,
        ctx: &verion_gpu_metal::MetalContext,
        renderer: &AerionRenderer,
        width: u32,
        height: u32,
        samples: u32,
        version: u64,
    ) {
        let mut slot = lock(&self.gpu_surface);
        let needs_new = slot
            .as_ref()
            .is_none_or(|s| s.surface.dimensions() != (width, height));
        if needs_new && let Ok(surf) = ctx.create_shared_surface(width, height) {
            *slot = Some(GpuSurfaceSlot {
                surface: Arc::new(surf),
                version,
                samples,
            });
        }
        if let Some(s) = slot.as_mut()
            && renderer.present_to_surface(&s.surface).is_ok()
        {
            s.version = version;
            s.samples = samples;
        }
    }

    fn finish(&self, r: Result<Frame, String>) {
        *lock(&self.state) = State::Done(Box::new(r));
        self.done.notify_all();
    }

    fn cancelled(&self) -> bool {
        self.ctl.cancel.load(Ordering::Relaxed)
    }
}

enum Cmd {
    Start {
        settings: Box<ParsedSettings>,
        interactive: bool,
        shared: Arc<Shared>,
    },
    Quit,
}

struct AerionState {
    ctx: AerionContext,
    rscene: AerionRenderScene,
    renderer: AerionRenderer,
}

struct ThreadState {
    scene: Arc<Mutex<verion_scene::Scene>>,
    session: Session<Backend>,
    verion_pending: verion_scene::Changes,
    aerion: Option<AerionState>,
    aerion_pending: verion_scene::Changes,
}

impl ThreadState {
    fn drain_changes(&mut self) {
        let changes = lock(&self.scene).take_changes();
        if !changes.is_empty() {
            self.verion_pending.merge(&changes);
            if self.aerion.is_some() {
                self.aerion_pending.merge(&changes);
            }
        }
    }

    fn sync_verion(&mut self) -> Result<(), String> {
        self.drain_changes();
        let changes = std::mem::take(&mut self.verion_pending);
        self.session.apply_changes(&changes)?;
        Ok(())
    }

    fn verion_stale(&mut self) -> bool {
        self.drain_changes();
        !self.verion_pending.is_empty() || self.session.stale()
    }

    fn ensure_aerion(&mut self) -> Result<&mut AerionState, String> {
        if self.aerion.is_none() {
            #[cfg(target_os = "macos")]
            let ctx = self.session.context().clone();
            #[cfg(not(target_os = "macos"))]
            let ctx = AerionContext::new().map_err(|e| format!("aerion context: {e}"))?;
            let renderer =
                AerionRenderer::new(&ctx).map_err(|e| format!("aerion renderer: {e:?}"))?;
            self.drain_changes();
            let scene = lock(&self.scene);
            let (rscene, _) = AerionRenderScene::from_scene(&ctx, &scene)
                .map_err(|e| format!("aerion scene: {e:?}"))?;
            drop(scene);
            self.aerion_pending = verion_scene::Changes::default();
            self.aerion = Some(AerionState {
                ctx,
                rscene,
                renderer,
            });
        }
        Ok(self.aerion.as_mut().expect("initialized above"))
    }

    fn sync_aerion(&mut self) -> Result<bool, String> {
        self.drain_changes();
        let changes = std::mem::take(&mut self.aerion_pending);
        if changes.is_empty() {
            return Ok(false);
        }
        let scene = lock(&self.scene);
        if let Some(ae) = self.aerion.as_mut()
            && ae.rscene.update(&scene, &changes).is_err()
        {
            let (rs, _) = AerionRenderScene::from_scene(&ae.ctx, &scene)
                .map_err(|e| format!("aerion scene rebuild: {e:?}"))?;
            ae.rscene = rs;
            ae.renderer.reset_temporal_history();
        }
        Ok(true)
    }
}

fn run_final(state: &mut ThreadState, ps: &ParsedSettings, sh: &Shared) -> Result<Frame, String> {
    let t = Instant::now();
    state.sync_verion()?;
    lock(&sh.stats).update_s = t.elapsed().as_secs_f64();
    let s = &ps.render;
    let mut run = state.session.begin(s)?;
    let mut last = Instant::now();
    while run.samples() < s.spp && !sh.cancelled() {
        let n = 8.min(s.spp - run.samples());
        state.session.step(&mut run, n)?;
        sh.ctl.samples.store(run.samples(), Ordering::Relaxed);
        if !run.active() {
            break;
        }
        if last.elapsed() >= PARTIAL_EVERY {
            let f = state.session.frame(&mut run, false, false)?;
            let v = sh.publish(&f);
            #[cfg(target_os = "macos")]
            sh.publish_gpu_rgb(
                state.session.context(),
                f.width,
                f.height,
                f.samples,
                v,
                &f.beauty,
            );
            let _ = v;
            last = Instant::now();
        }
    }
    state.session.frame(&mut run, true, true)
}

fn run_interactive(
    state: &mut ThreadState,
    ps: &ParsedSettings,
    sh: &Shared,
) -> Result<Frame, String> {
    let s = &ps.render;
    state.sync_verion()?;
    let mut run = state.session.begin(s)?;
    let (mut edit_at, mut last) = (Instant::now(), Instant::now());
    let (mut got_first, mut got_clean, mut dirty) = (false, false, false);
    while !sh.cancelled() {
        if state.verion_stale() {
            let t = Instant::now();
            state.sync_verion()?;
            run = state.session.begin(s)?;
            edit_at = Instant::now();
            (got_first, got_clean) = (false, false);
            let mut st = lock(&sh.stats);
            st.edits += 1;
            st.update_s = t.elapsed().as_secs_f64();
            st.first_frame_s = None;
            st.clean_s = None;
        }
        if run.samples() < s.spp && run.active() {
            let n = run.samples().clamp(1, 8).min(s.spp - run.samples());
            state.session.step(&mut run, n)?;
            sh.ctl.samples.store(run.samples(), Ordering::Relaxed);
            dirty = true;
            let clean = run.samples() >= ps.clean_spp && !got_clean;
            if last.elapsed() >= PUBLISH_EVERY || !got_first || clean {
                let f = state.session.frame(&mut run, false, true)?;
                let v = sh.publish(&f);
                #[cfg(target_os = "macos")]
                sh.publish_gpu_rgb(
                    state.session.context(),
                    f.width,
                    f.height,
                    f.samples,
                    v,
                    &f.beauty,
                );
                let _ = v;
                last = Instant::now();
                dirty = false;
                let mut st = lock(&sh.stats);
                if !got_first {
                    got_first = true;
                    st.first_frame_s = Some(edit_at.elapsed().as_secs_f64());
                }
                if clean {
                    got_clean = true;
                    st.clean_s = Some(edit_at.elapsed().as_secs_f64());
                }
            }
        } else {
            if dirty {
                let f = state.session.frame(&mut run, false, true)?;
                let v = sh.publish(&f);
                #[cfg(target_os = "macos")]
                sh.publish_gpu_rgb(
                    state.session.context(),
                    f.width,
                    f.height,
                    f.samples,
                    v,
                    &f.beauty,
                );
                let _ = v;
                dirty = false;
            }
            thread::sleep(Duration::from_millis(5));
        }
    }
    state.session.frame(&mut run, true, true)
}

fn aerion_render_options(ps: &ParsedSettings) -> aerion_core::RenderOptions {
    let s = &ps.render;
    let mut opts = aerion_core::RenderOptions::new(s.width, s.height);
    opts.stylized = s.mode == verion_render::Mode::Stylized;
    opts.multiscatter = s.multiscatter;
    opts.temporal = ps.aerion.temporal;
    opts.gi = ps.aerion.gi;
    opts.anti_aliasing = ps.aerion.anti_aliasing;
    opts.gpu_culling = ps.aerion.gpu_culling;
    opts.hiz_culling = ps.aerion.hiz_culling;
    opts.area_light_samples = ps.aerion.area_light_samples;
    opts.env_diffuse_scale = ps.aerion.env_diffuse_scale;
    opts.grade = verion_gpu::PostGrade {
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
    opts
}

fn aerion_build_frame(
    renderer: &AerionRenderer,
    width: u32,
    height: u32,
    samples: u32,
    lut: Option<&verion_stylization::LutConfig>,
    include_aovs: bool,
) -> Frame {
    let pixels = (width as usize) * (height as usize);
    let mut beauty = renderer.read_beauty();
    if beauty.len() != pixels {
        beauty = vec![[0.0; 3]; pixels];
    }
    if let Some(l) = lut {
        l.lut.apply_image(&mut beauty, l.strength, l.log_shaper);
    }
    let (normal, albedo, depth, object_id, material_id, coverage, motion) = if include_aovs {
        match renderer.read_aovs() {
            Some((n, a)) if n.len() == pixels => (
                n,
                a.albedo,
                a.depth,
                a.object_id,
                a.material_id,
                a.coverage,
                a.motion,
            ),
            _ => Default::default(),
        }
    } else {
        Default::default()
    };
    Frame {
        width,
        height,
        samples,
        beauty,
        normal,
        albedo,
        depth,
        object_id,
        material_id,
        coverage,
        motion,
        sample_count: None,
        lighting: None,
        physical: false,
        times: Default::default(),
    }
}

fn run_aerion_final(
    state: &mut ThreadState,
    ps: &ParsedSettings,
    sh: &Shared,
) -> Result<Frame, String> {
    let t = Instant::now();
    state.ensure_aerion()?;
    state.sync_aerion()?;
    lock(&sh.stats).update_s = t.elapsed().as_secs_f64();
    let opts = aerion_render_options(ps);
    let settle = if opts.temporal.enabled || opts.gi.enabled {
        ps.aerion.settle_frames.min(ps.render.spp.max(1)).max(1)
    } else {
        1
    };
    let mut done = 0u32;
    while done < settle && !sh.cancelled() {
        let scene = lock(&state.scene);
        let ae = state.aerion.as_mut().expect("aerion initialized");
        let timings = ae
            .renderer
            .render(&ae.rscene, &scene, opts)
            .map_err(|e| format!("aerion render: {e:?}"))?;
        drop(scene);
        done += 1;
        sh.ctl.samples.store(done, Ordering::Relaxed);
        lock(&sh.stats).gpu_ms = Some(timings.total_gpu_ms);
    }
    let ae = state.aerion.as_ref().expect("aerion initialized");
    Ok(aerion_build_frame(
        &ae.renderer,
        ps.render.width,
        ps.render.height,
        done,
        ps.render.lut.as_ref(),
        true,
    ))
}

fn run_aerion_interactive(
    state: &mut ThreadState,
    ps: &ParsedSettings,
    sh: &Shared,
) -> Result<Frame, String> {
    let t = Instant::now();
    state.ensure_aerion()?;
    state.sync_aerion()?;
    lock(&sh.stats).update_s = t.elapsed().as_secs_f64();
    let opts = aerion_render_options(ps);
    let settle = if opts.temporal.enabled || opts.gi.enabled {
        ps.aerion.settle_frames.max(1)
    } else {
        1
    };
    let clean_target = ps.clean_spp.min(settle).max(1);
    let (mut edit_at, mut last_pub) = (Instant::now(), Instant::now());
    let (mut done, mut got_first, mut got_clean, mut dirty) = (0u32, false, false, false);
    while !sh.cancelled() {
        let t_upd = Instant::now();
        if state.sync_aerion()? {
            done = 0;
            edit_at = Instant::now();
            (got_first, got_clean) = (false, false);
            let mut st = lock(&sh.stats);
            st.edits += 1;
            st.update_s = t_upd.elapsed().as_secs_f64();
            st.first_frame_s = None;
            st.clean_s = None;
        }
        if done < settle {
            let scene = lock(&state.scene);
            let ae = state.aerion.as_mut().expect("aerion initialized");
            let timings = ae
                .renderer
                .render(&ae.rscene, &scene, opts)
                .map_err(|e| format!("aerion render: {e:?}"))?;
            drop(scene);
            done += 1;
            sh.ctl.samples.store(done, Ordering::Relaxed);
            dirty = true;
            let clean = done >= clean_target && !got_clean;
            if last_pub.elapsed() >= PUBLISH_EVERY_AERION || !got_first || clean || done == settle {
                let ae = state.aerion.as_ref().expect("aerion initialized");
                let mut beauty = ae.renderer.read_beauty();
                if let Some(l) = &ps.render.lut {
                    l.lut.apply_image(&mut beauty, l.strength, l.log_shaper);
                }
                let v = sh.publish_rgb(ps.render.width, ps.render.height, done, &beauty);
                #[cfg(target_os = "macos")]
                if ps.render.lut.is_some() {
                    sh.publish_gpu_rgb(
                        &ae.ctx,
                        ps.render.width,
                        ps.render.height,
                        done,
                        v,
                        &beauty,
                    );
                } else {
                    sh.publish_gpu_aerion(
                        &ae.ctx,
                        &ae.renderer,
                        ps.render.width,
                        ps.render.height,
                        done,
                        v,
                    );
                }
                let _ = v;
                last_pub = Instant::now();
                dirty = false;
                let mut st = lock(&sh.stats);
                st.gpu_ms = Some(timings.total_gpu_ms);
                if !got_first {
                    got_first = true;
                    st.first_frame_s = Some(edit_at.elapsed().as_secs_f64());
                }
                if clean {
                    got_clean = true;
                    st.clean_s = Some(edit_at.elapsed().as_secs_f64());
                }
            }
        } else {
            if dirty {
                let ae = state.aerion.as_ref().expect("aerion initialized");
                let mut beauty = ae.renderer.read_beauty();
                if let Some(l) = &ps.render.lut {
                    l.lut.apply_image(&mut beauty, l.strength, l.log_shaper);
                }
                let v = sh.publish_rgb(ps.render.width, ps.render.height, done, &beauty);
                #[cfg(target_os = "macos")]
                if ps.render.lut.is_some() {
                    sh.publish_gpu_rgb(
                        &ae.ctx,
                        ps.render.width,
                        ps.render.height,
                        done,
                        v,
                        &beauty,
                    );
                } else {
                    sh.publish_gpu_aerion(
                        &ae.ctx,
                        &ae.renderer,
                        ps.render.width,
                        ps.render.height,
                        done,
                        v,
                    );
                }
                let _ = v;
                dirty = false;
            }
            thread::sleep(Duration::from_millis(4));
        }
    }
    let ae = state.aerion.as_ref().expect("aerion initialized");
    Ok(aerion_build_frame(
        &ae.renderer,
        ps.render.width,
        ps.render.height,
        done,
        ps.render.lut.as_ref(),
        false,
    ))
}

fn engine_thread(
    scene: Arc<Mutex<verion_scene::Scene>>,
    rx: mpsc::Receiver<Cmd>,
    init: mpsc::Sender<Result<(), String>>,
) {
    let session = match Session::<Backend>::new(scene.clone()) {
        Ok(s) => {
            let _ = init.send(Ok(()));
            s
        }
        Err(e) => {
            let _ = init.send(Err(e));
            return;
        }
    };
    let mut state = ThreadState {
        scene,
        session,
        verion_pending: verion_scene::Changes::default(),
        aerion: None,
        aerion_pending: verion_scene::Changes::default(),
    };
    for cmd in rx {
        match cmd {
            Cmd::Quit => break,
            Cmd::Start {
                settings,
                interactive,
                shared,
            } => {
                let r = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
                    match settings.engine {
                        VerionBackendEngine::Verion => {
                            if interactive {
                                run_interactive(&mut state, &settings, &shared)
                            } else {
                                run_final(&mut state, &settings, &shared)
                            }
                        }
                        VerionBackendEngine::Aerion => {
                            if interactive {
                                run_aerion_interactive(&mut state, &settings, &shared)
                            } else {
                                run_aerion_final(&mut state, &settings, &shared)
                            }
                        }
                    }
                }))
                .unwrap_or_else(|_| Err("the render thread panicked".into()));
                shared.finish(r);
            }
        }
    }
}

pub struct VerionEngine {
    tx: mpsc::Sender<Cmd>,
    current: Mutex<Option<Arc<Shared>>>,
    thread: Mutex<Option<thread::JoinHandle<()>>>,
}

impl Drop for VerionEngine {
    fn drop(&mut self) {
        if let Some(old) = lock(&self.current).take() {
            old.ctl.cancel.store(true, Ordering::Relaxed);
        }
        let _ = self.tx.send(Cmd::Quit);
        if let Some(t) = lock(&self.thread).take() {
            let _ = t.join();
        }
    }
}

pub struct VerionJob {
    shared: Arc<Shared>,
}

fn wait_shared(shared: &Shared, timeout_ms: i64) -> bool {
    let mut state = lock(&shared.state);
    let deadline =
        (timeout_ms >= 0).then(|| Instant::now() + Duration::from_millis(timeout_ms as u64));
    while matches!(*state, State::Running) {
        let wait = match deadline {
            None => Duration::from_secs(3600),
            Some(d) => match d.checked_duration_since(Instant::now()) {
                Some(w) => w,
                None => return false,
            },
        };
        state = shared
            .done
            .wait_timeout(state, wait)
            .unwrap_or_else(|p| p.into_inner())
            .0;
    }
    true
}

/// Configures the Open Image Denoise shared library path (try before `VERION_OIDN_LIB`).
///
/// # Safety
/// `path` must be a valid NUL-terminated UTF-8 string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_set_oidn_library(path: *const c_char) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `path` is validated for null and valid UTF-8.
        let p = unsafe { cstr_to_str(path, "path") }?;
        verion_denoise::set_host_library(p);
        Ok(())
    })
}

/// Opens the GPU device, uploads `scene`, and starts the render thread.
///
/// # Safety
/// `scene` and `out_engine` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_engine_create(
    scene: *const VerionScene,
    out_engine: *mut *mut VerionEngine,
) -> VerionStatus {
    run_ffi(|| {
        if scene.is_null() {
            return Err(ApiError::null("scene"));
        }
        if out_engine.is_null() {
            return Err(ApiError::null("out_engine"));
        }
        // SAFETY: `scene` is non-null.
        let inner = unsafe { &*scene }.inner.clone();
        let (tx, rx) = mpsc::channel();
        let (init_tx, init_rx) = mpsc::channel();
        let thread = thread::Builder::new()
            .name("verion-capi-engine".into())
            .spawn(move || engine_thread(inner, rx, init_tx))
            .map_err(|e| ApiError::runtime(e.to_string()))?;
        match init_rx.recv() {
            Ok(Ok(())) => {
                let boxed = Box::new(VerionEngine {
                    tx,
                    current: Mutex::new(None),
                    thread: Mutex::new(Some(thread)),
                });
                // SAFETY: `out_engine` was checked above.
                unsafe { *out_engine = Box::into_raw(boxed) };
                Ok(())
            }
            Ok(Err(e)) => Err(ApiError::runtime(e)),
            Err(_) => Err(ApiError::runtime("the render thread stopped at start")),
        }
    })
}

/// Cancels any active job, stops the render thread, and releases the GPU context.
///
/// # Safety
/// `engine` must be `NULL` or a pointer returned by `verion_engine_create` that has not yet been destroyed.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_engine_destroy(engine: *mut VerionEngine) {
    if !engine.is_null() {
        // SAFETY: `engine` came from `Box::into_raw`; `Drop` cancels, quits and joins the thread.
        drop(unsafe { Box::from_raw(engine) });
    }
}

/// Starts a render job (cancelling any running job first).
///
/// # Safety
/// `engine`, `settings`, and `out_job` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_engine_start(
    engine: *const VerionEngine,
    settings: *const VerionRenderSettings,
    interactive: bool,
    out_job: *mut *mut VerionJob,
) -> VerionStatus {
    run_ffi(|| {
        if engine.is_null() {
            return Err(ApiError::null("engine"));
        }
        if settings.is_null() {
            return Err(ApiError::null("settings"));
        }
        if out_job.is_null() {
            return Err(ApiError::null("out_job"));
        }
        // SAFETY: `engine` and `settings` are non-null.
        let eng = unsafe { &*engine };
        let parsed = convert_settings(unsafe { &*settings })?;
        let shared = Arc::new(Shared {
            ctl: Control::default(),
            latest: Mutex::new(None),
            #[cfg(target_os = "macos")]
            gpu_surface: Mutex::new(None),
            version: AtomicU64::new(0),
            state: Mutex::new(State::Running),
            done: Condvar::new(),
            stats: Mutex::default(),
        });
        if let Some(old) = lock(&eng.current).replace(shared.clone()) {
            old.ctl.cancel.store(true, Ordering::Relaxed);
        }
        eng.tx
            .send(Cmd::Start {
                settings: Box::new(parsed),
                interactive,
                shared: shared.clone(),
            })
            .map_err(|_| ApiError::runtime("the render thread has stopped"))?;
        let boxed = Box::new(VerionJob { shared });
        // SAFETY: `out_job` was checked above.
        unsafe { *out_job = Box::into_raw(boxed) };
        Ok(())
    })
}

/// Destroys a `VerionJob` handle.
///
/// # Safety
/// `job` must be `NULL` or a pointer returned by `verion_engine_start` that has not yet been destroyed.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_destroy(job: *mut VerionJob) {
    if !job.is_null() {
        // SAFETY: `job` came from `Box::into_raw`.
        drop(unsafe { Box::from_raw(job) });
    }
}

/// Returns samples per pixel completed so far by `job`.
///
/// # Safety
/// `job` must be `NULL` or a valid `VerionJob` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_samples(job: *const VerionJob) -> u32 {
    if job.is_null() {
        return 0;
    }
    // SAFETY: `job` is non-null.
    unsafe { &*job }.shared.ctl.samples.load(Ordering::Relaxed)
}

/// Requests cancellation of `job` at the next dispatch boundary.
///
/// # Safety
/// `job` must be `NULL` or a valid `VerionJob` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_cancel(job: *const VerionJob) {
    if !job.is_null() {
        // SAFETY: `job` is non-null.
        unsafe { &*job }
            .shared
            .ctl
            .cancel
            .store(true, Ordering::Relaxed);
    }
}

/// Returns `true` when `job` has finished (or if `job` is `NULL`).
///
/// # Safety
/// `job` must be `NULL` or a valid `VerionJob` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_done(job: *const VerionJob) -> bool {
    if job.is_null() {
        return true;
    }
    // SAFETY: `job` is non-null.
    !matches!(*lock(&unsafe { &*job }.shared.state), State::Running)
}

/// Waits up to `timeout_ms` milliseconds for `job` to finish (`timeout_ms < 0` waits forever).
///
/// # Safety
/// `job` must be `NULL` or a valid `VerionJob` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_wait(job: *const VerionJob, timeout_ms: i64) -> bool {
    if job.is_null() {
        return true;
    }
    // SAFETY: `job` is non-null.
    wait_shared(&unsafe { &*job }.shared, timeout_ms)
}

/// Takes the newest published preview frame, or sets `*out_latest = NULL` when nothing new is ready.
///
/// # Safety
/// `job` and `out_latest` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_take_latest(
    job: *const VerionJob,
    out_latest: *mut *mut VerionLatest,
) -> VerionStatus {
    run_ffi(|| {
        if job.is_null() {
            return Err(ApiError::null("job"));
        }
        if out_latest.is_null() {
            return Err(ApiError::null("out_latest"));
        }
        // SAFETY: `job` and `out_latest` are non-null.
        let j = unsafe { &*job };
        let ptr = match lock(&j.shared.latest).take() {
            Some(l) => Box::into_raw(Box::new(l)),
            None => ptr::null_mut(),
        };
        unsafe { *out_latest = ptr };
        Ok(())
    })
}

/// Fills `out_view` with metadata and RGBA pointer for `latest`.
///
/// # Safety
/// `latest` and `out_view` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_latest_info(
    latest: *const VerionLatest,
    out_view: *mut VerionLatestView,
) -> VerionStatus {
    run_ffi(|| {
        if latest.is_null() {
            return Err(ApiError::null("latest"));
        }
        if out_view.is_null() {
            return Err(ApiError::null("out_view"));
        }
        // SAFETY: `latest` and `out_view` are non-null.
        let l = unsafe { &*latest };
        unsafe {
            *out_view = VerionLatestView {
                version: l.version,
                samples: l.samples,
                width: l.width,
                height: l.height,
                rgba: l.rgba.as_ptr(),
                pixel_count: l.width as usize * l.height as usize,
            };
        }
        Ok(())
    })
}

/// Destroys a `VerionLatest` handle.
///
/// # Safety
/// `latest` must be `NULL` or a pointer returned by `verion_job_take_latest` not yet destroyed.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_latest_destroy(latest: *mut VerionLatest) {
    if !latest.is_null() {
        // SAFETY: `latest` came from `Box::into_raw`.
        drop(unsafe { Box::from_raw(latest) });
    }
}

/// Fills `out_handle` with the latest zero-copy GPU viewport surface (macOS `IOSurface` +
/// `RGBA32Float` `MTLTexture`) for `job`. If no frame has been published yet or zero-copy sharing
/// is unavailable on this platform, `iosurface_id` is set to `0` and pointers to `NULL`.
///
/// # Safety
/// `job` and `out_handle` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_latest_gpu_surface(
    job: *const VerionJob,
    out_handle: *mut VerionGpuSurfaceHandle,
) -> VerionStatus {
    run_ffi(|| {
        if job.is_null() {
            return Err(ApiError::null("job"));
        }
        if out_handle.is_null() {
            return Err(ApiError::null("out_handle"));
        }
        // SAFETY: `job` and `out_handle` are non-null.
        let j = unsafe { &*job };
        let mut handle = VerionGpuSurfaceHandle {
            version: 0,
            samples: 0,
            width: 0,
            height: 0,
            iosurface_id: 0,
            bytes_per_row: 0,
            mtl_texture: ptr::null(),
            iosurface: ptr::null(),
        };
        #[cfg(target_os = "macos")]
        {
            let guard = lock(&j.shared.gpu_surface);
            if let Some(slot) = guard.as_ref() {
                let (w, h) = slot.surface.dimensions();
                handle = VerionGpuSurfaceHandle {
                    version: slot.version,
                    samples: slot.samples,
                    width: w,
                    height: h,
                    iosurface_id: slot.surface.iosurface_id(),
                    bytes_per_row: slot.surface.bytes_per_row() as u32,
                    mtl_texture: slot.surface.mtl_texture_ptr(),
                    iosurface: slot.surface.iosurface_ptr(),
                };
            }
        }
        let _ = j;
        unsafe { *out_handle = handle };
        Ok(())
    })
}

/// Reads timing and edit statistics for `job`.
///
/// # Safety
/// `job` and `out_stats` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_stats(
    job: *const VerionJob,
    out_stats: *mut VerionJobStats,
) -> VerionStatus {
    run_ffi(|| {
        if job.is_null() {
            return Err(ApiError::null("job"));
        }
        if out_stats.is_null() {
            return Err(ApiError::null("out_stats"));
        }
        // SAFETY: `job` and `out_stats` are non-null.
        let st = lock(&unsafe { &*job }.shared.stats);
        unsafe {
            *out_stats = VerionJobStats {
                has_first_frame_s: st.first_frame_s.is_some(),
                first_frame_s: st.first_frame_s.unwrap_or(0.0),
                has_clean_s: st.clean_s.is_some(),
                clean_s: st.clean_s.unwrap_or(0.0),
                edits: st.edits,
                update_s: st.update_s,
                has_gpu_ms: st.gpu_ms.is_some(),
                gpu_ms: st.gpu_ms.unwrap_or(0.0),
            };
        }
        Ok(())
    })
}

/// Waits for `job` to complete and takes its final `VerionFrame` (can be read once).
///
/// # Safety
/// `job` and `out_frame` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_job_result(
    job: *const VerionJob,
    out_frame: *mut *mut VerionFrame,
) -> VerionStatus {
    run_ffi(|| {
        if job.is_null() {
            return Err(ApiError::null("job"));
        }
        if out_frame.is_null() {
            return Err(ApiError::null("out_frame"));
        }
        // SAFETY: `job` is non-null.
        let j = unsafe { &*job };
        wait_shared(&j.shared, -1);
        let state = std::mem::replace(&mut *lock(&j.shared.state), State::Taken);
        let core = match state {
            State::Done(r) => r.map_err(ApiError::runtime)?,
            _ => {
                return Err(ApiError::new(
                    VerionStatus::AlreadyTaken,
                    "the result was already read",
                ));
            }
        };
        let frame = Box::new(VerionFrame::from_core(core));
        // SAFETY: `out_frame` was checked above.
        unsafe { *out_frame = Box::into_raw(frame) };
        Ok(())
    })
}

/// Destroys a `VerionFrame` handle (invalidating any buffer pointers obtained from it).
///
/// # Safety
/// `frame` must be `NULL` or a pointer returned by `verion_job_result` not yet destroyed.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_destroy(frame: *mut VerionFrame) {
    if !frame.is_null() {
        // SAFETY: `frame` came from `Box::into_raw`.
        drop(unsafe { Box::from_raw(frame) });
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_width(frame: *const VerionFrame) -> u32 {
    if frame.is_null() {
        0
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }.width
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_height(frame: *const VerionFrame) -> u32 {
    if frame.is_null() {
        0
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }.height
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_samples(frame: *const VerionFrame) -> u32 {
    if frame.is_null() {
        0
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }.samples
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_physical(frame: *const VerionFrame) -> bool {
    if frame.is_null() {
        false
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }.physical
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_denoise_seconds(frame: *const VerionFrame) -> f64 {
    if frame.is_null() {
        0.0
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }.denoise_s
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_stylize_seconds(frame: *const VerionFrame) -> f64 {
    if frame.is_null() {
        0.0
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }.stylize_s
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_combined(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }.combined.as_ptr()
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_normal(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .normal
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_albedo(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .albedo
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_depth(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .depth
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_object_id(frame: *const VerionFrame) -> *const u32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .object_id
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_material_id(frame: *const VerionFrame) -> *const u32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .material_id
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_coverage(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .coverage
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// Returns `(height, width, 2)` screen-space motion vectors `(prev_x - cur_x, prev_y - cur_y)` in
/// pixels, or `NULL` when G-Buffer AOVs were not captured.
///
/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_motion(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .motion
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_sample_count(frame: *const VerionFrame) -> *const u32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .sample_count
            .as_ref()
            .map_or(ptr::null(), Vec::as_ptr)
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_direct_diffuse(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .lighting
            .as_ref()
            .map_or(ptr::null(), |l| l.direct_diffuse.as_ptr())
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_indirect_diffuse(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .lighting
            .as_ref()
            .map_or(ptr::null(), |l| l.indirect_diffuse.as_ptr())
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_specular(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .lighting
            .as_ref()
            .map_or(ptr::null(), |l| l.specular.as_ptr())
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_transmission(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .lighting
            .as_ref()
            .map_or(ptr::null(), |l| l.transmission.as_ptr())
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_emission(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .lighting
            .as_ref()
            .map_or(ptr::null(), |l| l.emission.as_ptr())
    }
}

/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_visibility(frame: *const VerionFrame) -> *const f32 {
    if frame.is_null() {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null.
        unsafe { &*frame }
            .lighting
            .as_ref()
            .map_or(ptr::null(), |l| l.visibility.as_ptr())
    }
}

/// Returns RGB `(height, width, 3)` radiance for light group `group` (`0..8`), or `NULL`.
///
/// # Safety
/// `frame` must be `NULL` or a valid `VerionFrame` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_frame_light_group(
    frame: *const VerionFrame,
    group: u32,
) -> *const f32 {
    if frame.is_null() || group as usize >= verion_gpu::readback::LIGHT_GROUP_COUNT {
        ptr::null()
    } else {
        // SAFETY: `frame` is non-null and `group` is in bounds.
        unsafe { &*frame }
            .lighting
            .as_ref()
            .map_or(ptr::null(), |l| l.light_groups[group as usize].as_ptr())
    }
}

/// Computes the Cryptomatte v1.2 float32 ID hash for a NUL-terminated UTF-8 `name`.
///
/// # Safety
/// `name` must be a valid NUL-terminated UTF-8 string (returns `0.0` if `NULL`).
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_cryptomatte_hash(name: *const c_char) -> f32 {
    if name.is_null() {
        return 0.0;
    }
    match unsafe { cstr_to_str(name, "name") } {
        Ok(s) => verion_render_io::cryptomatte::hash_float(s),
        Err(_) => 0.0,
    }
}

/// Builds a 4-channel float32 Cryptomatte rank-0 buffer (`pixel_count * 4` floats) from 1-based
/// `ids` and `names`.
///
/// # Safety
/// `ids` (`pixel_count`), `names` (`name_count` valid UTF-8 strings), and `out_rgba` (`pixel_count * 4`)
/// must be valid pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_cryptomatte_layer(
    ids: *const u32,
    pixel_count: usize,
    names: *const *const c_char,
    name_count: usize,
    out_rgba: *mut f32,
) -> VerionStatus {
    run_ffi(|| {
        if out_rgba.is_null() && pixel_count > 0 {
            return Err(ApiError::null("out_rgba"));
        }
        let id_slice = unsafe { crate::types::slice_from_raw(ids, pixel_count, "ids") }?;
        let name_ptrs = unsafe { crate::types::slice_from_raw(names, name_count, "names") }?;
        let mut owned = Vec::with_capacity(name_count);
        for &p in name_ptrs {
            owned.push(unsafe { cstr_to_str(p, "name") }?);
        }
        let layer = verion_render_io::cryptomatte::build_layer(id_slice, &owned);
        if pixel_count > 0 {
            let dst = unsafe { std::slice::from_raw_parts_mut(out_rgba, pixel_count * 4) };
            for (i, px) in layer.iter().enumerate() {
                dst[4 * i..4 * i + 4].copy_from_slice(px);
            }
        }
        Ok(())
    })
}
