//! `verion.Engine`: a GPU session on its own thread, and the `Job`s it runs. The thread owns every
//! GPU object (they are not `Send`); Python only waits on, polls and cancels jobs, with the GIL
//! released while it waits (ADR-0019).

use std::{
    sync::{
        Arc, Condvar, Mutex,
        atomic::{AtomicU64, Ordering},
        mpsc,
    },
    thread,
    time::{Duration, Instant},
};

use numpy::{IntoPyArray, PyArray1, PyArrayMethods};
use pyo3::{exceptions::PyRuntimeError, prelude::*, types::PyDict};
use verion_render::{Control, Frame, Session};

use crate::{
    scene::{Scene, value_err},
    settings::{self, BackendEngine, JobSettings},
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

/// Samples a progress image waits for at least between two reads of the GPU (Final).
const PARTIAL_EVERY: Duration = Duration::from_millis(500);
/// The least time between two published frames of an interactive job.
const PUBLISH_EVERY: Duration = Duration::from_millis(40);
/// Interactive viewport publish interval for Aerion (60 Hz).
const PUBLISH_EVERY_AERION: Duration = Duration::from_millis(16);

struct Latest {
    version: u64,
    samples: u32,
    width: u32,
    height: u32,
    rgba: Vec<f32>,
}

#[derive(Default)]
struct Stats {
    /// Seconds from the last edit (or the start) to the first image, and to `clean_spp` samples.
    first_frame_s: Option<f64>,
    clean_s: Option<f64>,
    /// Scene edits the job picked up and the seconds the last `update` took.
    edits: u32,
    update_s: f64,
    /// Last GPU frame time in milliseconds (populated by Aerion real-time jobs).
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
    latest: Mutex<Option<Latest>>,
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
        *lock(&self.latest) = Some(Latest {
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
        settings: Box<JobSettings>,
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

fn run_final(state: &mut ThreadState, js: &JobSettings, sh: &Shared) -> Result<Frame, String> {
    let t = Instant::now();
    state.sync_verion()?;
    lock(&sh.stats).update_s = t.elapsed().as_secs_f64();
    let s = &js.render;
    let mut run = state.session.begin(s)?;
    let mut last = Instant::now();
    while run.samples() < s.spp && !sh.cancelled() {
        let n = 8.min(s.spp - run.samples());
        state.session.step(&mut run, n)?;
        sh.ctl.samples.store(run.samples(), Ordering::Relaxed);
        if !run.active() {
            break; // adaptive sampling: every pixel converged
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

/// Accumulates until cancelled, starting over on every scene edit.
fn run_interactive(
    state: &mut ThreadState,
    js: &JobSettings,
    sh: &Shared,
) -> Result<Frame, String> {
    let s = &js.render;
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
            // Early frames are 1 sample each so the first image appears at once; later ones double.
            let n = run.samples().clamp(1, 8).min(s.spp - run.samples());
            state.session.step(&mut run, n)?;
            sh.ctl.samples.store(run.samples(), Ordering::Relaxed);
            dirty = true;
            let clean = run.samples() >= js.clean_spp && !got_clean;
            if last.elapsed() >= PUBLISH_EVERY || !got_first || clean {
                // The GPU work is finished (`accumulate` waits), so this is the image on screen.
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

fn aerion_render_options(js: &JobSettings) -> aerion_core::RenderOptions {
    let s = &js.render;
    let mut opts = aerion_core::RenderOptions::new(s.width, s.height);
    opts.stylized = s.mode == verion_render::Mode::Stylized;
    opts.multiscatter = s.multiscatter;
    opts.temporal = js.aerion.temporal;
    opts.gi = js.aerion.gi;
    opts.anti_aliasing = js.aerion.anti_aliasing;
    opts.gpu_culling = js.aerion.gpu_culling;
    opts.hiz_culling = js.aerion.hiz_culling;
    opts.area_light_samples = js.aerion.area_light_samples;
    opts.env_diffuse_scale = js.aerion.env_diffuse_scale;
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
    js: &JobSettings,
    sh: &Shared,
) -> Result<Frame, String> {
    let t = Instant::now();
    state.ensure_aerion()?;
    state.sync_aerion()?;
    lock(&sh.stats).update_s = t.elapsed().as_secs_f64();
    let opts = aerion_render_options(js);
    let settle = if opts.temporal.enabled || opts.gi.enabled {
        js.aerion.settle_frames.min(js.render.spp.max(1)).max(1)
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
        js.render.width,
        js.render.height,
        done,
        js.render.lut.as_ref(),
        true,
    ))
}

fn run_aerion_interactive(
    state: &mut ThreadState,
    js: &JobSettings,
    sh: &Shared,
) -> Result<Frame, String> {
    let t = Instant::now();
    state.ensure_aerion()?;
    state.sync_aerion()?;
    lock(&sh.stats).update_s = t.elapsed().as_secs_f64();
    let opts = aerion_render_options(js);
    let settle = if opts.temporal.enabled || opts.gi.enabled {
        js.aerion.settle_frames.max(1)
    } else {
        1
    };
    let clean_target = js.clean_spp.min(settle).max(1);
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
                if let Some(l) = &js.render.lut {
                    l.lut.apply_image(&mut beauty, l.strength, l.log_shaper);
                }
                let v = sh.publish_rgb(js.render.width, js.render.height, done, &beauty);
                #[cfg(target_os = "macos")]
                if js.render.lut.is_some() {
                    sh.publish_gpu_rgb(
                        &ae.ctx,
                        js.render.width,
                        js.render.height,
                        done,
                        v,
                        &beauty,
                    );
                } else {
                    sh.publish_gpu_aerion(
                        &ae.ctx,
                        &ae.renderer,
                        js.render.width,
                        js.render.height,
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
                if let Some(l) = &js.render.lut {
                    l.lut.apply_image(&mut beauty, l.strength, l.log_shaper);
                }
                let v = sh.publish_rgb(js.render.width, js.render.height, done, &beauty);
                #[cfg(target_os = "macos")]
                if js.render.lut.is_some() {
                    sh.publish_gpu_rgb(
                        &ae.ctx,
                        js.render.width,
                        js.render.height,
                        done,
                        v,
                        &beauty,
                    );
                } else {
                    sh.publish_gpu_aerion(
                        &ae.ctx,
                        &ae.renderer,
                        js.render.width,
                        js.render.height,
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
        js.render.width,
        js.render.height,
        done,
        js.render.lut.as_ref(),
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
                        BackendEngine::Verion => {
                            if interactive {
                                run_interactive(&mut state, &settings, &shared)
                            } else {
                                run_final(&mut state, &settings, &shared)
                            }
                        }
                        BackendEngine::Aerion => {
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

#[pyclass(module = "verion")]
pub struct Engine {
    tx: mpsc::Sender<Cmd>,
    current: Mutex<Option<Arc<Shared>>>,
    thread: Mutex<Option<thread::JoinHandle<()>>>,
}

#[pymethods]
impl Engine {
    /// Opens the GPU and uploads `scene`. Later edits to the scene reach the GPU on the next job
    /// (and during an interactive one).
    #[new]
    fn new(py: Python<'_>, scene: &Scene) -> PyResult<Self> {
        let (tx, rx) = mpsc::channel();
        let (init_tx, init_rx) = mpsc::channel();
        let inner = scene.inner.clone();
        let thread = thread::Builder::new()
            .name("verion-engine".into())
            .spawn(move || engine_thread(inner, rx, init_tx))
            .map_err(|e| PyRuntimeError::new_err(e.to_string()))?;
        let ready = py.detach(move || init_rx.recv());
        match ready {
            Ok(Ok(())) => Ok(Self {
                tx,
                current: Mutex::new(None),
                thread: Mutex::new(Some(thread)),
            }),
            Ok(Err(e)) => Err(PyRuntimeError::new_err(e)),
            Err(_) => Err(PyRuntimeError::new_err(
                "the render thread stopped at start",
            )),
        }
    }

    /// Starts a job and returns it. A job still running is cancelled first. `interactive` jobs
    /// keep accumulating (and restart on scene edits) until cancelled; the others stop at `spp`.
    #[pyo3(signature = (settings, interactive = false))]
    fn start(&self, settings: &Bound<'_, PyDict>, interactive: bool) -> PyResult<Job> {
        let settings = Box::new(settings::parse(settings)?);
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
        if let Some(old) = lock(&self.current).replace(shared.clone()) {
            old.ctl.cancel.store(true, Ordering::Relaxed);
        }
        self.tx
            .send(Cmd::Start {
                settings,
                interactive,
                shared: shared.clone(),
            })
            .map_err(|_| PyRuntimeError::new_err("the render thread has stopped"))?;
        Ok(Job { shared })
    }

    /// Cancels the running job, stops the thread and releases the GPU.
    fn close(&self, py: Python<'_>) {
        if let Some(old) = lock(&self.current).take() {
            old.ctl.cancel.store(true, Ordering::Relaxed);
        }
        let _ = self.tx.send(Cmd::Quit);
        if let Some(t) = lock(&self.thread).take() {
            py.detach(|| {
                let _ = t.join();
            });
        }
    }
}

impl Drop for Engine {
    fn drop(&mut self) {
        if let Some(old) = lock(&self.current).take() {
            old.ctl.cancel.store(true, Ordering::Relaxed);
        }
        let _ = self.tx.send(Cmd::Quit);
        // Not joined here: Drop can run with the GIL held; the thread ends on its own.
    }
}

#[pyclass(module = "verion")]
pub struct Job {
    shared: Arc<Shared>,
}

fn flat3(v: &[[f32; 3]]) -> Vec<f32> {
    v.iter().flatten().copied().collect()
}

fn put<'py, T: numpy::Element>(
    py: Python<'py>,
    d: &Bound<'py, PyDict>,
    key: &str,
    data: Vec<T>,
    shape: &[usize],
) -> PyResult<()> {
    d.set_item(key, PyArray1::from_vec(py, data).reshape(shape.to_vec())?)
}

/// `(version, samples, image)` of `Job.latest`.
type LatestImage<'py> = (u64, u32, Bound<'py, numpy::PyArrayDyn<f32>>);

#[pymethods]
impl Job {
    /// Samples per pixel taken so far.
    fn samples(&self) -> u32 {
        self.shared.ctl.samples.load(Ordering::Relaxed)
    }

    /// Asks the job to stop at the next dispatch. `result` then returns what was reached.
    fn cancel(&self) {
        self.shared.ctl.cancel.store(true, Ordering::Relaxed);
    }

    fn done(&self) -> bool {
        !matches!(*lock(&self.shared.state), State::Running)
    }

    /// Waits up to `timeout` seconds (forever when `None`) with the GIL released. True when done.
    #[pyo3(signature = (timeout = None))]
    fn wait(&self, py: Python<'_>, timeout: Option<f64>) -> bool {
        py.detach(|| {
            let mut state = lock(&self.shared.state);
            let deadline = timeout.map(|t| Instant::now() + Duration::from_secs_f64(t.max(0.0)));
            while matches!(*state, State::Running) {
                let wait = match deadline {
                    None => Duration::from_secs(3600),
                    Some(d) => match d.checked_duration_since(Instant::now()) {
                        Some(w) => w,
                        None => return false,
                    },
                };
                state = self
                    .shared
                    .done
                    .wait_timeout(state, wait)
                    .unwrap_or_else(|p| p.into_inner())
                    .0;
            }
            true
        })
    }

    /// The newest image the job published and nobody has read yet, as
    /// `(version, samples, array)` with an (height, width, 4) float32 array (first row on top),
    /// or `None` when there is nothing new.
    fn latest<'py>(&self, py: Python<'py>) -> PyResult<Option<LatestImage<'py>>> {
        let Some(l) = lock(&self.shared.latest).take() else {
            return Ok(None);
        };
        let shape = vec![l.height as usize, l.width as usize, 4];
        let a = l.rgba.into_pyarray(py).reshape(shape)?.to_dyn().clone();
        Ok(Some((l.version, l.samples, a)))
    }

    /// Zero-copy GPU viewport surface handle (macOS `IOSurface` + `RGBA32Float` `MTLTexture`) for
    /// the latest published frame, or `None` when unavailable or before the first frame.
    fn latest_gpu_surface<'py>(&self, py: Python<'py>) -> PyResult<Option<Bound<'py, PyDict>>> {
        #[cfg(target_os = "macos")]
        {
            let guard = lock(&self.shared.gpu_surface);
            if let Some(slot) = guard.as_ref() {
                let (w, h) = slot.surface.dimensions();
                let d = PyDict::new(py);
                d.set_item("version", slot.version)?;
                d.set_item("samples", slot.samples)?;
                d.set_item("width", w)?;
                d.set_item("height", h)?;
                d.set_item("iosurface_id", slot.surface.iosurface_id())?;
                d.set_item("bytes_per_row", slot.surface.bytes_per_row())?;
                d.set_item("mtl_texture", slot.surface.mtl_texture_ptr() as usize)?;
                d.set_item("iosurface", slot.surface.iosurface_ptr() as usize)?;
                return Ok(Some(d));
            }
        }
        let _ = py;
        Ok(None)
    }

    /// Timing the job measured: `first_frame_s` and `clean_s` (from the last scene edit, or the
    /// start, to the first image and to `clean_spp` samples: First Clean Preview), `edits`
    /// (scene edits picked up) and `update_s` (the last `update`).
    fn stats<'py>(&self, py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
        let st = lock(&self.shared.stats);
        let d = PyDict::new(py);
        d.set_item("first_frame_s", st.first_frame_s)?;
        d.set_item("clean_s", st.clean_s)?;
        d.set_item("edits", st.edits)?;
        d.set_item("update_s", st.update_s)?;
        d.set_item("gpu_ms", st.gpu_ms)?;
        Ok(d)
    }

    /// Waits for the job and returns its image and AOVs as numpy arrays (first row on top, in the
    /// scene's working space): `combined`, `normal`, `albedo`, `depth`, `object_id`, `material_id`, `coverage`,
    /// `sample_count` (adaptive sampling only), the lighting split (`direct_diffuse`,
    /// `indirect_diffuse`, `specular`, `transmission`, `emission`, `visibility`; Stylized mode or
    /// `lighting_aovs`) and `info`. Can be read once.
    fn result<'py>(&self, py: Python<'py>) -> PyResult<Bound<'py, PyDict>> {
        self.wait(py, None);
        let state = std::mem::replace(&mut *lock(&self.shared.state), State::Taken);
        let f = match state {
            State::Done(r) => r.map_err(PyRuntimeError::new_err)?,
            _ => return Err(value_err("the result was already read")),
        };
        let (h, w) = (f.height as usize, f.width as usize);
        let d = PyDict::new(py);
        put(py, &d, "combined", flat3(&f.beauty), &[h, w, 3])?;
        if !f.normal.is_empty() {
            put(py, &d, "normal", flat3(&f.normal), &[h, w, 3])?;
            put(py, &d, "albedo", flat3(&f.albedo), &[h, w, 3])?;
            put(py, &d, "depth", f.depth, &[h, w])?;
            put(py, &d, "object_id", f.object_id, &[h, w])?;
            put(py, &d, "material_id", f.material_id, &[h, w])?;
            put(py, &d, "coverage", f.coverage, &[h, w])?;
            put(
                py,
                &d,
                "motion",
                f.motion.iter().flatten().copied().collect(),
                &[h, w, 2],
            )?;
        }
        if let Some(c) = f.sample_count {
            put(py, &d, "sample_count", c, &[h, w])?;
        }
        if let Some(l) = &f.lighting {
            put(
                py,
                &d,
                "direct_diffuse",
                flat3(&l.direct_diffuse),
                &[h, w, 3],
            )?;
            put(
                py,
                &d,
                "indirect_diffuse",
                flat3(&l.indirect_diffuse),
                &[h, w, 3],
            )?;
            put(py, &d, "specular", flat3(&l.specular), &[h, w, 3])?;
            put(py, &d, "transmission", flat3(&l.transmission), &[h, w, 3])?;
            put(py, &d, "emission", flat3(&l.emission), &[h, w, 3])?;
            put(py, &d, "visibility", l.visibility.clone(), &[h, w])?;
            let lg_flat: Vec<f32> = l
                .light_groups
                .iter()
                .flat_map(|g| g.iter().flatten().copied())
                .collect();
            put(py, &d, "light_groups", lg_flat, &[8, h, w, 3])?;
        }
        let info = PyDict::new(py);
        info.set_item("samples", f.samples)?;
        info.set_item("physical", f.physical)?;
        info.set_item("denoise_s", f.times.denoise_s)?;
        info.set_item("stylize_s", f.times.stylize_s)?;
        d.set_item("info", info)?;
        Ok(d)
    }
}
