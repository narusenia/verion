//! `render-cli scene.gltf -o out.exr`: headless render (REQ-VIEW-001).
//! `--mode reference` (default) is physical only (REQ-CORE-006); `--mode stylized` adds the Stylization Pass;
//! `--mode interactive` turns on ReSTIR for a faster clean image (REQ-CORE-007).

use std::{fs, path::PathBuf, time::Instant};

use clap::Parser;

/// Render mode. Approximations that bias the image (ReSTIR now, NRC later) live outside Reference.
#[derive(clap::ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
enum Mode {
    /// Physical path tracing only (REQ-CORE-006).
    Reference,
    /// Path tracing with ReSTIR DI and GI: a faster route to a clean image. Not physical (the
    /// reuse is biased); no Stylization Pass (ADR-0016).
    Interactive,
    /// Stylization Pass on the primary hit (REQ-STY-007). Not physical; needs the lighting AOVs,
    /// so it costs the extra GPU memory of `--lighting-aovs`.
    Stylized,
}

impl Mode {
    fn name(self) -> &'static str {
        match self {
            Mode::Reference => "reference",
            Mode::Interactive => "interactive",
            Mode::Stylized => "stylized",
        }
    }

    fn core(self) -> verion_render::Mode {
        match self {
            Mode::Reference => verion_render::Mode::Reference,
            Mode::Interactive => verion_render::Mode::Interactive,
            Mode::Stylized => verion_render::Mode::Stylized,
        }
    }

    /// No non-physical processing in the output.
    fn physical(self) -> bool {
        match self {
            Mode::Reference => true,
            Mode::Interactive | Mode::Stylized => false,
        }
    }
}

/// Form of the integrator (REQ-GPU-005, ADR-0031).
#[derive(clap::ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
enum IntegratorArg {
    /// One GPU thread per path
    Megakernel,
    /// One kernel per stage and bounce, with compacted path queues
    Wavefront,
    /// Verion RT: Bidirectional VCM + Progressive Photon Merging + Hero Spectral caustics
    Vcm,
}

/// The OIDN device `--denoise` runs on.
#[derive(clap::ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
enum DenoiseDevice {
    Cpu,
    /// NVIDIA GPU through OIDN's CUDA module
    Cuda,
    /// AMD GPU through OIDN's HIP module
    Hip,
    /// Apple GPU through OIDN's Metal module
    Metal,
}

/// Where `--denoise` filters a stylized render (ADR-0013). Reference renders denoise the beauty.
#[derive(clap::ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
enum DenoiseStage {
    /// The lighting AOVs the Stylization Pass reads, so Toon bands are cut after denoising.
    Input,
    /// The stylized beauty, before the outline and the color grade (for comparison, REQ-QA-003).
    Output,
}

/// Linear RGB primaries selectable for the working space and the EXR output (REQ-CORE-005).
#[derive(clap::ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
enum Space {
    Rec709,
    Acescg,
}

impl Space {
    fn color(self) -> verion_scene::ColorSpace {
        match self {
            Space::Rec709 => verion_scene::ColorSpace::LinearRec709,
            Space::Acescg => verion_scene::ColorSpace::AcesCg,
        }
    }
}

#[derive(Parser, Debug)]
#[command(version, about = "Headless Verion renderer")]
struct Args {
    /// Input `.gltf` / `.glb`
    scene: PathBuf,
    /// Output EXR
    #[arg(short, long)]
    output: PathBuf,
    #[arg(long, default_value_t = 512)]
    width: u32,
    #[arg(long, default_value_t = 384)]
    height: u32,
    #[arg(long, value_enum, default_value_t = Mode::Reference)]
    mode: Mode,
    /// GPU API (default: Metal on macOS, Vulkan elsewhere)
    #[arg(long, value_enum)]
    backend: Option<BackendArg>,
    /// Samples per pixel
    #[arg(long, default_value_t = 64)]
    spp: u32,
    /// Random stream of the render (evaluations average over several seeds)
    #[arg(long, default_value_t = 0)]
    seed: u32,
    /// Equirectangular environment map (`.hdr` / `.exr`) used as the sky light
    #[arg(long)]
    hdri: Option<PathBuf>,
    /// Primaries the scene is rendered in (glTF colors are converted into it)
    #[arg(long, value_enum, default_value_t = Space::Rec709)]
    working_space: Space,
    /// Primaries of the output EXR (default: the working space)
    #[arg(long, value_enum)]
    output_space: Option<Space>,
    /// Also write the first-hit lighting split (DirectDiffuse, IndirectDiffuse, Specular, Transmission,
    /// Emission, Visibility); costs about 260 bytes of GPU memory per pixel
    #[arg(long)]
    lighting_aovs: bool,
    /// Maximum path bounce depth (`1..=32`, default: 8)
    #[arg(long, default_value_t = 8)]
    max_depth: u32,
    /// Bounce depth at which Russian roulette begins (default: 2)
    #[arg(long, default_value_t = 2)]
    rr_start: u32,
    /// Clamps indirect (`depth >= 1`) radiance to suppress fireflies (`0` = off; rejected in reference mode)
    #[arg(long, default_value_t = 0.0)]
    indirect_clamp: f32,
    /// Enables unbiased online spatial-hash path guiding (defensive 50/50 BSDF + Guiding MIS)
    #[arg(long)]
    guiding: bool,
    /// Plain single-scattering GGX for rough metals, as other renderers (Mitsuba 3) do, instead of
    /// the default multiple-scattering compensation
    #[arg(long)]
    no_multiscatter: bool,
    /// Gain in stops, applied last (needs `--mode stylized`; write it as `--exposure=-1` for a negative value)
    #[arg(long, default_value_t = 0.0, allow_negative_numbers = true)]
    exposure: f32,
    /// Saturation multiplier, applied last (needs `--mode stylized`)
    #[arg(long, default_value_t = 1.0)]
    saturation: f32,
    /// White balance as per-channel multipliers `R,G,B`, applied last (needs `--mode stylized`)
    #[arg(long, value_delimiter = ',', default_values_t = [1.0, 1.0, 1.0])]
    white_balance: Vec<f32>,
    /// Additive bloom intensity (needs `--mode stylized`; `0` = off)
    #[arg(long, default_value_t = 0.0)]
    bloom_intensity: f32,
    /// Soft-knee bloom luminance threshold (default: 1.0)
    #[arg(long, default_value_t = 1.0)]
    bloom_threshold: f32,
    /// Bloom blur radius in pixels (`0.5..=16.0`, default: 4.0)
    #[arg(long, default_value_t = 4.0)]
    bloom_radius: f32,
    /// Radial RGB chromatic aberration shift in pixels at corners (needs `--mode stylized`; `0` = off)
    #[arg(long, default_value_t = 0.0)]
    chromatic_aberration: f32,
    /// Mid-gray pivot contrast (`0.1..=4.0`, default: 1.0)
    #[arg(long, default_value_t = 1.0)]
    contrast: f32,
    /// Optical corner vignette strength (`0.0..=1.0`, `0` = off)
    #[arg(long, default_value_t = 0.0)]
    vignette: f32,
    /// Vignette falloff smoothness (`0.05..=1.0`, default: 0.5)
    #[arg(long, default_value_t = 0.5)]
    vignette_smoothness: f32,
    /// Photographic midtone-weighted film grain (`0.0..=0.5`, `0` = off)
    #[arg(long, default_value_t = 0.0)]
    grain: f32,
    /// Contrast-adaptive unsharp sharpening (`0.0..=1.0`, `0` = off)
    #[arg(long, default_value_t = 0.0)]
    sharpen: f32,
    /// Denoise with Intel Open Image Denoise (loaded at run time; marks the output non-physical)
    #[arg(long)]
    denoise: bool,
    /// OIDN device for `--denoise`
    #[arg(long, value_enum, default_value_t = DenoiseDevice::Cpu)]
    denoise_device: DenoiseDevice,
    /// What `--denoise` filters in `--mode stylized`
    #[arg(long, value_enum, default_value_t = DenoiseStage::Input)]
    denoise_stage: DenoiseStage,
    /// Path tracer form
    #[arg(long, value_enum, default_value_t = IntegratorArg::Megakernel)]
    integrator: IntegratorArg,
    /// Split the GPU time into extend (closest hit) and shade in the metrics (wavefront only;
    /// submits each stage separately, so the total gets slower)
    #[arg(long)]
    stage_timing: bool,
    /// Neural radiance cache: the second vertex of a diffuse path asks a small network, trained while the image
    /// accumulates, for the light that reaches it instead of tracing on (REQ-ACC-004). Biased, so the output is
    /// marked non-physical; rejected in reference mode. Replaces ReSTIR, including the one `--mode interactive` turns
    /// on. Metal only for now
    #[arg(long)]
    nrc: bool,
    /// Training paths per `--nrc` step
    #[arg(long, default_value_t = 16384)]
    nrc_batch: u32,
    /// A tile of the image goes back to path tracing where the cache's mean differs from a physical estimate by more
    /// than this fraction (`inf` turns the check off)
    #[arg(long, default_value_t = 0.5)]
    nrc_trust: f32,
    /// Training steps `--nrc` takes before the first sample
    #[arg(long, default_value_t = 128)]
    nrc_warmup: u32,
    /// Per-pixel adaptive sampling: a pixel stops once the standard error of its mean is at most
    /// this fraction of the mean (e.g. 0.02). `--spp` becomes the most a pixel takes. The
    /// output is marked non-physical (stopping on the pixel's own estimate biases it)
    #[arg(long, value_name = "THRESHOLD")]
    adaptive: Option<f32>,
    /// Samples every pixel takes before `--adaptive` may stop it
    #[arg(long, default_value_t = 16)]
    adaptive_min_spp: u32,
    /// ReSTIR DI: the first hit's emissive-triangle light sample comes from reservoirs that reuse
    /// the previous samples of the pixel and its neighbours. Faster to a clean image in scenes with
    /// many emitters; the reuse is biased, so the output is marked non-physical. Always on in
    /// `--mode interactive`, rejected in reference mode. Sharp, transmissive and lens-blurred
    /// surfaces use plain light sampling
    #[arg(long)]
    restir: bool,
    /// ReSTIR GI on top of DI: the first bounce's indirect light is reused between frames and
    /// neighbouring pixels. Beauty only (skipped under the lighting split). Implies --restir;
    /// on by default in `--mode interactive`, where `--restir-gi=false` turns it off
    #[arg(long, num_args = 0..=1, default_missing_value = "true", value_name = "BOOL")]
    restir_gi: Option<bool>,
    /// Light samples drawn per pixel and frame before ReSTIR's reuse
    #[arg(long, default_value_t = 4)]
    restir_candidates: u32,
    /// Most samples a reused ReSTIR reservoir counts for
    #[arg(long, default_value_t = 4)]
    restir_history: u32,
    /// ReSTIR spatial reuse search radius in pixels (default: 6)
    #[arg(long, default_value_t = 6)]
    restir_spatial_radius: u32,
    /// Number of spatial neighbour pixels resampled per frame in ReSTIR (default: 2)
    #[arg(long, default_value_t = 2)]
    restir_spatial_samples: u32,
    /// Write timing metrics as JSON
    #[arg(long)]
    metrics: Option<PathBuf>,
    /// Dump progressive AgX-tonemapped PPM snapshots + `timeline.json` into this directory while rendering
    #[arg(long)]
    progressive_dir: Option<PathBuf>,
    /// Optional GPU time budget in seconds for `--progressive-dir` capture (stops once reached)
    #[arg(long)]
    progressive_budget: Option<f64>,
    /// Render an animation frame range `START..END` (exclusive) or `START..=END` (inclusive)
    #[arg(long, value_name = "RANGE")]
    frames: Option<String>,
    /// Frame rate in frames per second for `--frames` (default: 24)
    #[arg(long, default_value_t = 24.0)]
    fps: f32,
    /// Animation time in seconds for a single-frame render
    #[arg(long)]
    time: Option<f32>,
    /// Shutter fraction of one frame interval `[0, 1]` (recorded in `FrameTime`, default: 0)
    #[arg(long, default_value_t = 0.0)]
    shutter: f32,
    /// Number of stratified time slices across the shutter interval for rigid/deformed/light
    /// Motion Blur when `--shutter > 0` and the scene has animation (default: 8)
    #[arg(long, default_value_t = 8)]
    shutter_steps: u32,
    /// Enable screen-space temporal reprojection across sequence frames (non-physical; rejected in reference mode)
    #[arg(long)]
    temporal: bool,
    /// Temporal EMA current-frame weight in `(0, 1]` (default: 0.2)
    #[arg(long, default_value_t = 0.2)]
    temporal_alpha: f32,
    /// Temporal relative depth rejection threshold (default: 0.05)
    #[arg(long, default_value_t = 0.05)]
    temporal_depth: f32,
    /// Temporal normal dot-product rejection threshold (default: 0.9)
    #[arg(long, default_value_t = 0.9)]
    temporal_normal: f32,
    /// Temporal 3x3 neighbourhood variance clamp multiplier (`0` = off, default: 1.5)
    #[arg(long, default_value_t = 1.5)]
    temporal_clamp: f32,
}

impl Args {
    /// The color grade the flags ask for. Non-physical, so only `--mode stylized` may use it.
    fn color_grade(&self) -> Result<verion_stylization::ColorGrade, String> {
        let white_balance: [f32; 3] = self
            .white_balance
            .as_slice()
            .try_into()
            .map_err(|_| "--white-balance takes three values: R,G,B")?;
        let grade = verion_stylization::ColorGrade {
            exposure: self.exposure,
            saturation: self.saturation,
            white_balance,
            bloom_intensity: self.bloom_intensity,
            bloom_threshold: self.bloom_threshold,
            bloom_radius: self.bloom_radius,
            chromatic_aberration: self.chromatic_aberration,
            contrast: self.contrast,
            vignette_intensity: self.vignette,
            vignette_smoothness: self.vignette_smoothness,
            grain_intensity: self.grain,
            sharpen: self.sharpen,
        };
        grade.validate()?;
        if !grade.is_identity() && self.mode != Mode::Stylized {
            return Err(
                "--exposure, --saturation and --white-balance are non-physical; use --mode stylized"
                    .into(),
            );
        }
        Ok(grade)
    }
}

fn json_str(s: &str) -> String {
    let mut out = String::from("\"");
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

/// Samples per GPU dispatch; the progress bar advances once per dispatch.
const CHUNK_SPP: u32 = 8;

/// The GPU API to render with (REQ-GPU-003). Each platform builds one: Metal on macOS, Vulkan elsewhere.
#[derive(clap::ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
enum BackendArg {
    Metal,
    Vulkan,
}

impl BackendArg {
    /// The backend this platform builds.
    fn native() -> Self {
        if cfg!(target_os = "macos") {
            Self::Metal
        } else {
            Self::Vulkan
        }
    }
}

fn run(args: &Args) -> Result<(), String> {
    match args.backend.unwrap_or(BackendArg::native()) {
        #[cfg(target_os = "macos")]
        BackendArg::Metal => run_with::<verion_gpu_metal::Renderer>(args, "metal"),
        #[cfg(not(target_os = "macos"))]
        BackendArg::Vulkan => run_with::<verion_gpu_vulkan::Renderer>(args, "vulkan"),
        other => Err(format!(
            "the {other:?} backend is not built for this platform (use --backend {:?})",
            BackendArg::native()
        )),
    }
}

fn parse_frame_range(spec: &str) -> Result<std::ops::Range<u32>, String> {
    if let Some((a, b)) = spec.split_once("..=") {
        let start: u32 = a
            .parse()
            .map_err(|_| format!("invalid --frames start `{a}`"))?;
        let end: u32 = b
            .parse()
            .map_err(|_| format!("invalid --frames end `{b}`"))?;
        if end < start {
            return Err(format!("--frames range `{spec}` is empty"));
        }
        return Ok(start..end.saturating_add(1));
    }
    if let Some((a, b)) = spec.split_once("..") {
        let start: u32 = a
            .parse()
            .map_err(|_| format!("invalid --frames start `{a}`"))?;
        let end: u32 = b
            .parse()
            .map_err(|_| format!("invalid --frames end `{b}`"))?;
        if end <= start {
            return Err(format!("--frames range `{spec}` is empty"));
        }
        return Ok(start..end);
    }
    Err(format!(
        "invalid --frames `{spec}` (expected START..END or START..=END)"
    ))
}

fn frame_output_path(base: &std::path::Path, frame: u32) -> PathBuf {
    let s = base.to_string_lossy();
    let num = format!("{frame:04}");
    if s.contains("{frame}") {
        return PathBuf::from(s.replace("{frame}", &num));
    }
    if s.contains("%04d") {
        return PathBuf::from(s.replace("%04d", &num));
    }
    let stem = base
        .file_stem()
        .map(|s| s.to_string_lossy().into_owned())
        .unwrap_or_else(|| "frame".into());
    let ext = base
        .extension()
        .map(|e| format!(".{}", e.to_string_lossy()))
        .unwrap_or_default();
    let name = format!("{stem}_{num}{ext}");
    match base.parent() {
        Some(p) if !p.as_os_str().is_empty() => p.join(name),
        _ => PathBuf::from(name),
    }
}

fn run_with<Backend: verion_gpu::RayTracingBackend>(
    args: &Args,
    backend: &str,
) -> Result<(), String> {
    use indicatif::{ProgressBar, ProgressStyle};
    use verion_gpu::{Accumulation as _, Adaptive, Integrator, NrcSettings, PathConfig, Restir};
    use verion_render_io::{
        ExrAovs, ExrFrame, ExrLighting, GradeInfo, RenderInfo, load_gltf_in, load_hdri, write_exr,
    };
    use verion_scene::{Camera, FrameTime, Light, OutputTransform};

    if args.width == 0 || args.height == 0 || args.spp == 0 {
        return Err("width, height and spp must be at least 1".into());
    }
    if args.max_depth == 0 || args.max_depth > verion_gpu::pack::MAX_DEPTH_CAP {
        return Err(format!(
            "--max-depth must be between 1 and {}",
            verion_gpu::pack::MAX_DEPTH_CAP
        ));
    }
    if !(args.indirect_clamp.is_finite() && args.indirect_clamp >= 0.0) {
        return Err("--indirect-clamp must be 0 or more".into());
    }
    if args.mode.physical() && args.indirect_clamp > 0.0 {
        return Err(
            "--indirect-clamp is not allowed in reference mode (clamping is biased)".into(),
        );
    }
    let temporal_settings = if args.temporal {
        if args.mode.physical() {
            return Err("--temporal is not allowed in reference mode (non-physical)".into());
        }
        let ts = verion_render::TemporalSettings {
            alpha: args.temporal_alpha,
            depth_threshold: args.temporal_depth,
            normal_threshold: args.temporal_normal,
            clamp_gamma: args.temporal_clamp,
        };
        ts.validate()?;
        Some(ts)
    } else {
        None
    };
    if !(args.fps.is_finite() && args.fps > 0.0) {
        return Err("--fps must be positive".into());
    }
    if !(args.shutter.is_finite() && (0.0..=1.0).contains(&args.shutter)) {
        return Err("--shutter must be in [0, 1]".into());
    }
    if args.shutter_steps == 0 {
        return Err("--shutter-steps must be at least 1".into());
    }
    let frame_range = args.frames.as_deref().map(parse_frame_range).transpose()?;
    let grade = args.color_grade()?;
    let interactive = args.mode == Mode::Interactive;
    if args.nrc && args.mode.physical() {
        return Err("--nrc is not allowed in reference mode (the cache is biased)".into());
    }
    if args.nrc && (args.restir || args.restir_gi == Some(true)) {
        return Err("--nrc and --restir exclude each other".into());
    }
    if args.nrc && args.nrc_batch == 0 {
        return Err("--nrc-batch must be at least 1".into());
    }
    let restir_gi = !args.nrc && args.restir_gi.unwrap_or(interactive);
    let restir = !args.nrc && (args.restir || restir_gi || interactive);
    if restir && args.mode.physical() {
        return Err("--restir is not allowed in reference mode (its reuse is biased)".into());
    }
    if restir && (args.restir_candidates == 0 || args.restir_history == 0) {
        return Err("--restir-candidates and --restir-history must be at least 1".into());
    }
    if args.adaptive.is_some_and(|t| !(t.is_finite() && t >= 0.0)) {
        return Err("--adaptive takes a threshold of 0 or more".into());
    }
    let total = Instant::now();
    let t = Instant::now();
    let import = load_gltf_in(&args.scene, args.working_space.color())
        .map_err(|e| format!("load {}: {e}", args.scene.display()))?;
    for w in &import.warnings {
        eprintln!("warning: {w}");
    }
    let mut scene = import.scene;
    let animation = import.animation;
    let has_camera = *scene.camera() != Camera::default();
    if let Some(path) = &args.hdri {
        let image = load_hdri(path, scene.working_space())
            .map_err(|e| format!("hdri {}: {e}", path.display()))?;
        let image = scene.add_image(image);
        scene.add_light(Light::EnvironmentMap { image, scale: 1.0 });
    }

    let shutter_half = 0.5 * args.shutter / args.fps;
    let frame_list: Vec<(u32, f32, PathBuf)> = match &frame_range {
        Some(r) => r
            .clone()
            .map(|f| (f, f as f32 / args.fps, frame_output_path(&args.output, f)))
            .collect(),
        None => vec![(0, args.time.unwrap_or(0.0), args.output.clone())],
    };
    let sequence = frame_range.is_some();

    if let Some(anim) = &animation {
        let (f0, t0, _) = &frame_list[0];
        scene.set_frame_time(FrameTime::at(*f0, *t0).with_shutter(-shutter_half, shutter_half));
        anim.apply(&mut scene, *t0);
    } else if let Some((f0, t0, _)) = frame_list.first() {
        scene.set_frame_time(FrameTime::at(*f0, *t0).with_shutter(-shutter_half, shutter_half));
    }
    if !has_camera && *scene.camera() == Camera::default() {
        scene.frame_camera();
    }
    let _ = scene.take_changes();
    let load_s = t.elapsed().as_secs_f64();

    let t = Instant::now();
    let ctx = Backend::context().map_err(|e| format!("GPU ray tracing is required: {e}"))?;
    let mut renderer = Backend::new(&ctx, &scene).map_err(|e| format!("renderer: {e:?}"))?;
    renderer.set_multiscatter(!args.no_multiscatter);
    renderer.set_guiding(args.guiding);
    renderer.set_path_config(PathConfig {
        max_depth: args.max_depth,
        rr_start_depth: args.rr_start,
        indirect_clamp: args.indirect_clamp,
    });
    renderer.set_integrator(match args.integrator {
        IntegratorArg::Megakernel => Integrator::Megakernel,
        IntegratorArg::Wavefront => Integrator::Wavefront,
        IntegratorArg::Vcm => Integrator::Vcm,
    });
    renderer.set_vcm_config(verion_gpu::VcmConfig::default());
    renderer.set_stage_timing(args.stage_timing);
    renderer.set_restir(restir.then_some(Restir {
        di: true,
        gi: restir_gi,
        candidates: args.restir_candidates,
        history: args.restir_history,
        spatial_radius: args.restir_spatial_radius,
        spatial_samples: args.restir_spatial_samples,
    }));
    renderer
        .set_nrc(args.nrc.then_some(NrcSettings {
            batch: args.nrc_batch,
            warmup_steps: args.nrc_warmup,
            steps_per_spp: 1,
            trust: args.nrc_trust,
        }))
        .map_err(|e| format!("nrc: {e:?}"))?;
    if args.integrator == IntegratorArg::Vcm && args.adaptive.is_some() {
        eprintln!(
            "note: --adaptive is ignored by --integrator vcm (bidirectional VCM traces uniform samples per pixel)"
        );
    }
    renderer.set_adaptive(args.adaptive.map(|threshold| Adaptive {
        threshold,
        min_spp: args.adaptive_min_spp,
    }));
    // shortcut: the peak is the largest of the samples taken at stage boundaries, not a true high-water mark.
    let mut peak = Backend::memory(&ctx).allocated;
    let build_s = t.elapsed().as_secs_f64();

    let (w, h) = (args.width, args.height);
    let shutter_blur = args.shutter > 0.0 && animation.is_some() && args.shutter_steps > 1;
    let lighting_on = args.lighting_aovs || args.mode == Mode::Stylized;
    let gpu_stylize = args.mode == Mode::Stylized && !args.denoise && !shutter_blur;
    // M5/M8 acceptance criteria: Motion Blur falls back from ReSTIR and Temporal accumulation.
    let temporal_settings = if args.shutter > 0.0 {
        None
    } else {
        temporal_settings
    };
    if args.shutter > 0.0 {
        renderer.set_restir(None);
    }
    let mut denoiser = if args.denoise && !gpu_stylize {
        Some(
            verion_denoise::Denoiser::load_on(match args.denoise_device {
                DenoiseDevice::Cpu => verion_denoise::Device::Cpu,
                DenoiseDevice::Cuda => verion_denoise::Device::Cuda,
                DenoiseDevice::Hip => verion_denoise::Device::Hip,
                DenoiseDevice::Metal => verion_denoise::Device::Metal,
            })
            .map_err(|e| e.to_string())?,
        )
    } else {
        None
    };
    if args.mode == Mode::Stylized && scene.materials().iter().all(|m| m.stylization.is_empty()) {
        eprintln!("warning: no material has stylization layers; the output equals Reference");
    }

    let mut total_render_s = 0.0;
    let mut total_gpu_s = 0.0;
    let mut total_aov_s = 0.0;
    let mut total_denoise_s = 0.0;
    let mut total_stylize_s = 0.0;
    let mut total_write_s = 0.0;
    let mut total_train_s = 0.0;
    let mut last_mean_spp = 0.0;
    let mut last_nrc_bytes = 0usize;
    let mut last_wavefront_bytes = 0usize;
    let mut last_restir_bytes = 0usize;
    let mut last_stages = String::new();

    let mut temporal_acc = verion_render::TemporalAccumulator::new();
    let mut prev_restir_acc: Option<<Backend as verion_gpu::RayTracingBackend>::Accumulation> =
        None;

    for (idx, (frame_idx, time_s, out_path)) in frame_list.iter().enumerate() {
        if idx > 0 {
            scene.advance_frame(
                FrameTime::at(*frame_idx, *time_s).with_shutter(-shutter_half, shutter_half),
            );
            if let Some(anim) = &animation {
                anim.apply(&mut scene, *time_s);
            }
            let changes = scene.take_changes();
            if changes.geometry || changes.instance_materials || !changes.materials.is_empty() {
                temporal_acc.reset();
                prev_restir_acc = None;
            }
            if !changes.is_empty() {
                renderer
                    .update(&scene, &changes)
                    .map_err(|e| format!("update frame {frame_idx}: {e:?}"))?;
            }
        }
        renderer.set_seed(if sequence {
            args.seed.wrapping_add(*frame_idx)
        } else {
            args.seed
        });

        let t = Instant::now();
        let mut acc;
        let sample_count;
        let mut beauty;
        let mut lighting;

        if shutter_blur {
            let anim = animation.as_ref().unwrap();
            let steps = args.shutter_steps.min(args.spp.max(1));
            let base_spp = args.spp / steps;
            let rem_spp = args.spp % steps;
            let n_px = (w as usize) * (h as usize);
            let mut beauty_sum = vec![[0.0f32; 3]; n_px];
            let mut lighting_sum: Option<verion_gpu::LightingAovs> = None;
            let mut total_w = 0.0f32;
            let bar = ProgressBar::new(args.spp as u64).with_style(
                ProgressStyle::with_template("{bar:40} {pos}/{len} spp ({eta})").unwrap(),
            );
            let mut done_spp = 0u32;
            for step in 0..steps {
                let step_spp = base_spp + u32::from(step < rem_spp);
                if step_spp == 0 {
                    continue;
                }
                let u = (step as f32 + 0.5) / steps as f32;
                let t_sub = (*time_s - shutter_half + u * 2.0 * shutter_half).max(0.0);
                scene.reset_temporal_history();
                scene.set_frame_time(FrameTime::at(*frame_idx, t_sub));
                anim.apply(&mut scene, t_sub);
                let changes = scene.take_changes();
                if !changes.is_empty() {
                    renderer
                        .update(&scene, &changes)
                        .map_err(|e| format!("update shutter step {step}: {e:?}"))?;
                }
                renderer.set_seed(
                    args.seed
                        .wrapping_add((*frame_idx).wrapping_mul(1024))
                        .wrapping_add(step),
                );
                let mut sub = renderer
                    .new_accumulation(w, h, lighting_on)
                    .map_err(|e| format!("render: {e:?}"))?;
                while sub.samples() < step_spp {
                    let n = CHUNK_SPP.min(step_spp - sub.samples());
                    renderer
                        .accumulate(&mut sub, n)
                        .map_err(|e| format!("render: {e:?}"))?;
                    bar.set_position((done_spp + sub.samples()) as u64);
                    if sub.active_pixels() == 0 {
                        break;
                    }
                }
                done_spp += sub.samples();
                total_gpu_s += sub.gpu_seconds();
                peak = peak.max(Backend::memory(&ctx).allocated);
                let w_step = sub.samples() as f32;
                total_w += w_step;
                for (dst, src) in beauty_sum.iter_mut().zip(sub.mean()) {
                    dst[0] += src[0] * w_step;
                    dst[1] += src[1] * w_step;
                    dst[2] += src[2] * w_step;
                }
                if lighting_on && let Some(sub_l) = sub.lighting() {
                    match lighting_sum.as_mut() {
                        None => {
                            let mut acc_l = sub_l;
                            let scale3 = |v: &mut [[f32; 3]]| {
                                for p in v {
                                    p[0] *= w_step;
                                    p[1] *= w_step;
                                    p[2] *= w_step;
                                }
                            };
                            scale3(&mut acc_l.direct_diffuse);
                            scale3(&mut acc_l.indirect_diffuse);
                            scale3(&mut acc_l.specular);
                            scale3(&mut acc_l.transmission);
                            scale3(&mut acc_l.emission);
                            for s in &mut acc_l.light_u {
                                scale3(s);
                            }
                            for s in &mut acc_l.light_s {
                                scale3(s);
                            }
                            for g in &mut acc_l.light_groups {
                                scale3(g);
                            }
                            lighting_sum = Some(acc_l);
                        }
                        Some(acc_l) => {
                            let add3 = |dst: &mut [[f32; 3]], src: &[[f32; 3]]| {
                                for (d, s) in dst.iter_mut().zip(src) {
                                    d[0] += s[0] * w_step;
                                    d[1] += s[1] * w_step;
                                    d[2] += s[2] * w_step;
                                }
                            };
                            add3(&mut acc_l.direct_diffuse, &sub_l.direct_diffuse);
                            add3(&mut acc_l.indirect_diffuse, &sub_l.indirect_diffuse);
                            add3(&mut acc_l.specular, &sub_l.specular);
                            add3(&mut acc_l.transmission, &sub_l.transmission);
                            add3(&mut acc_l.emission, &sub_l.emission);
                            for (d, s) in acc_l.light_u.iter_mut().zip(&sub_l.light_u) {
                                add3(d, s);
                            }
                            for (d, s) in acc_l.light_s.iter_mut().zip(&sub_l.light_s) {
                                add3(d, s);
                            }
                            for (d, s) in acc_l.light_groups.iter_mut().zip(&sub_l.light_groups) {
                                add3(d, s);
                            }
                        }
                    }
                }
            }
            bar.finish_and_clear();
            let inv_w = 1.0 / total_w.max(1.0);
            for p in &mut beauty_sum {
                p[0] *= inv_w;
                p[1] *= inv_w;
                p[2] *= inv_w;
            }
            if let Some(acc_l) = lighting_sum.as_mut() {
                let scale3 = |v: &mut [[f32; 3]]| {
                    for p in v {
                        p[0] *= inv_w;
                        p[1] *= inv_w;
                        p[2] *= inv_w;
                    }
                };
                scale3(&mut acc_l.direct_diffuse);
                scale3(&mut acc_l.indirect_diffuse);
                scale3(&mut acc_l.specular);
                scale3(&mut acc_l.transmission);
                scale3(&mut acc_l.emission);
                for s in &mut acc_l.light_u {
                    scale3(s);
                }
                for s in &mut acc_l.light_s {
                    scale3(s);
                }
                for g in &mut acc_l.light_groups {
                    scale3(g);
                }
            }
            // Restore scene to the shutter-center time `time_s` for center-aligned AOVs & next frame.
            scene.reset_temporal_history();
            scene.set_frame_time(
                FrameTime::at(*frame_idx, *time_s).with_shutter(-shutter_half, shutter_half),
            );
            anim.apply(&mut scene, *time_s);
            let changes = scene.take_changes();
            if !changes.is_empty() {
                renderer
                    .update(&scene, &changes)
                    .map_err(|e| format!("restore frame {frame_idx}: {e:?}"))?;
            }
            acc = renderer
                .new_accumulation(w, h, false)
                .map_err(|e| format!("render: {e:?}"))?;
            sample_count = None;
            last_mean_spp = done_spp as f64;
            beauty = beauty_sum;
            lighting = lighting_sum;
        } else {
            acc = renderer
                .new_accumulation(w, h, lighting_on)
                .map_err(|e| format!("render: {e:?}"))?;
            if let Some(prev) = prev_restir_acc.as_ref() {
                renderer
                    .reproject_restir(prev, &mut acc)
                    .map_err(|e| format!("restir reproject frame {frame_idx}: {e:?}"))?;
            }
            let bar = ProgressBar::new(args.spp as u64).with_style(
                ProgressStyle::with_template("{bar:40} {pos}/{len} spp ({eta})").unwrap(),
            );
            if let Some(ref prog_dir) = args.progressive_dir {
                fs::create_dir_all(prog_dir)
                    .map_err(|e| format!("create {}: {e}", prog_dir.display()))?;
                let budget = args.progressive_budget.unwrap_or(f64::INFINITY);
                let mut timeline: Vec<String> = Vec::new();
                let mut snap_idx = 0u32;
                let mut step_spp = 1u32;
                let mut last_snap_t = -1.0f64;
                while acc.samples() < args.spp && acc.gpu_seconds() < budget {
                    let n = step_spp.min(args.spp - acc.samples());
                    renderer
                        .accumulate(&mut acc, n)
                        .map_err(|e| format!("render: {e:?}"))?;
                    bar.set_position(acc.samples() as u64);
                    let cur_t = acc.gpu_seconds();
                    if snap_idx == 0
                        || cur_t - last_snap_t >= 0.12
                        || acc.samples() >= args.spp
                        || cur_t >= budget
                    {
                        let mean = acc.mean();
                        let fname = format!("frame_{snap_idx:04}.ppm");
                        write_agx_ppm(&prog_dir.join(&fname), w, h, &mean)
                            .map_err(|e| format!("write {fname}: {e}"))?;
                        timeline.push(format!(
                            "{{\"frame\":\"{fname}\",\"spp\":{},\"gpu_s\":{:.6}}}",
                            acc.samples(),
                            cur_t
                        ));
                        snap_idx += 1;
                        last_snap_t = cur_t;
                    }
                    // Grow batch gently so fast scenes capture smoothly up to 10s without readback overhead.
                    if cur_t > 0.25 && step_spp < 16 {
                        let spp_per_sec = (acc.samples() as f64 / cur_t.max(1e-4)).max(1.0);
                        step_spp = ((spp_per_sec * 0.18).round() as u32).clamp(1, 16);
                    }
                    if acc.active_pixels() == 0 {
                        break;
                    }
                }
                let tl_json = format!("[\n  {}\n]\n", timeline.join(",\n  "));
                fs::write(prog_dir.join("timeline.json"), tl_json)
                    .map_err(|e| format!("write timeline.json: {e}"))?;
            } else {
                while acc.samples() < args.spp {
                    let n = CHUNK_SPP.min(args.spp - acc.samples());
                    renderer
                        .accumulate(&mut acc, n)
                        .map_err(|e| format!("render: {e:?}"))?;
                    bar.set_position(acc.samples() as u64);
                    if acc.active_pixels() == 0 {
                        break;
                    }
                }
            }
            bar.finish_and_clear();
            total_gpu_s += acc.gpu_seconds();
            last_wavefront_bytes = acc.wavefront_bytes();
            last_restir_bytes = acc.restir_bytes();
            total_train_s += acc.train_seconds();
            last_nrc_bytes = acc.nrc_bytes();
            peak = peak.max(Backend::memory(&ctx).allocated);
            last_stages = acc.stage_seconds().map_or(String::new(), |[e, s]| {
                format!("\"extend_s\":{e},\"shade_s\":{s},")
            });
            sample_count = acc.sample_counts();
            last_mean_spp = sample_count.as_ref().map_or(acc.samples() as f64, |n| {
                n.iter().map(|&n| n as f64).sum::<f64>() / n.len() as f64
            });
            beauty = if gpu_stylize { Vec::new() } else { acc.mean() };
            lighting = if args.lighting_aovs || (args.mode == Mode::Stylized && !gpu_stylize) {
                acc.lighting()
            } else {
                None
            };
        }
        total_render_s += t.elapsed().as_secs_f64();

        let t = Instant::now();
        let (normals, aov) = renderer
            .ensure_gbuffer(&mut acc)
            .map_err(|e| format!("gbuffer: {e:?}"))?;
        total_aov_s += t.elapsed().as_secs_f64();
        peak = peak.max(Backend::memory(&ctx).allocated);

        if gpu_stylize {
            let t = Instant::now();
            let post_grade = verion_gpu::PostGrade {
                exposure: grade.exposure,
                saturation: grade.saturation,
                white_balance: grade.white_balance,
                bloom_intensity: grade.bloom_intensity,
                bloom_threshold: grade.bloom_threshold,
                bloom_radius: grade.bloom_radius,
                chromatic_aberration: grade.chromatic_aberration,
                contrast: grade.contrast,
                vignette_intensity: grade.vignette_intensity,
                vignette_smoothness: grade.vignette_smoothness,
                grain_intensity: grade.grain_intensity,
                sharpen: grade.sharpen,
            };
            beauty = renderer
                .render_stylized(&mut acc, &scene, &post_grade)
                .map_err(|e| format!("stylize: {e:?}"))?;
            total_stylize_s += t.elapsed().as_secs_f64();
            if let Some(ts) = temporal_settings {
                temporal_acc.apply(w as usize, h as usize, &mut beauty, &normals, &aov, ts);
            }
        } else {
            let times = verion_render::finish(
                verion_render::PostInput {
                    scene: &scene,
                    mode: args.mode.core(),
                    width: w as usize,
                    height: h as usize,
                    normals: &normals,
                    aov: &aov,
                    grade: &grade,
                    denoise: denoiser.as_mut().map(|d| {
                        let stage = match args.denoise_stage {
                            DenoiseStage::Input => verion_render::DenoiseStage::Input,
                            DenoiseStage::Output => verion_render::DenoiseStage::Output,
                        };
                        (d, stage)
                    }),
                    temporal: temporal_settings.map(|ts| (&mut temporal_acc, ts)),
                },
                &mut beauty,
                lighting.as_mut(),
            )?;
            total_denoise_s += times.denoise_s;
            total_stylize_s += times.stylize_s;
        }

        let space = scene.working_space();
        let frame = ExrFrame {
            width: w,
            height: h,
            working_space: space,
            beauty: &beauty,
            normal: Some(&normals),
            aovs: ExrAovs {
                albedo: Some(&aov.albedo),
                depth: Some(&aov.depth),
                object_id: Some(&aov.object_id),
                material_id: Some(&aov.material_id),
                motion: Some(&aov.motion),
                sample_count: sample_count.as_deref(),
                lighting: lighting.as_ref().map(|l| ExrLighting {
                    direct_diffuse: &l.direct_diffuse,
                    indirect_diffuse: &l.indirect_diffuse,
                    specular: &l.specular,
                    transmission: &l.transmission,
                    emission: &l.emission,
                    visibility: &l.visibility,
                }),
                light_groups: lighting.as_ref().map(|l| &l.light_groups),
                cryptomatte: &[],
            },
            info: RenderInfo {
                physical: args.mode.physical(),
                samples: args.spp,
                stylization_revision: scene.revisions().stylization,
                grade: (!grade.is_identity()).then_some(GradeInfo {
                    exposure: grade.exposure,
                    saturation: grade.saturation,
                    white_balance: grade.white_balance,
                }),
                denoiser: args.denoise.then_some("oidn"),
                adaptive_threshold: args.adaptive,
                restir: restir.then_some(if restir_gi { "di+gi" } else { "di" }),
                nrc: args.nrc,
                temporal: args.temporal,
            },
        };
        let t = Instant::now();
        write_exr(
            out_path,
            &frame,
            &OutputTransform::linear(args.output_space.map_or(space, Space::color)),
        )
        .map_err(|e| format!("write {}: {e}", out_path.display()))?;
        total_write_s += t.elapsed().as_secs_f64();
        if sequence {
            prev_restir_acc = Some(acc);
        }
    }

    let memory = Backend::memory(&ctx);
    if let Some(path) = &args.metrics {
        let frames_field = if sequence {
            format!("\"frames\":{},", frame_list.len())
        } else {
            String::new()
        };
        let json = format!(
            "{{\"backend\":{},\"scene\":{},\"output\":{},{frames_field}\"width\":{w},\"height\":{h},\"spp\":{},\"mode\":{},\"integrator\":\"{:?}\",\"adaptive\":{},\"restir\":{},\"nrc\":{},\"mean_spp\":{last_mean_spp},\"train_s\":{total_train_s},\"nrc_bytes\":{last_nrc_bytes},\"wavefront_bytes\":{last_wavefront_bytes},\"restir_bytes\":{last_restir_bytes},\"gpu_budget_bytes\":{},\"gpu_peak_bytes\":{peak},\"upload_bytes\":{},\
\"load_s\":{load_s},\"build_s\":{build_s},\"render_s\":{total_render_s},\"gpu_s\":{total_gpu_s},{last_stages}\"aov_s\":{total_aov_s},\"denoise_s\":{total_denoise_s},\"stylize_s\":{total_stylize_s},\
\"write_s\":{total_write_s},\"total_s\":{}}}\n",
            json_str(backend),
            json_str(&args.scene.display().to_string()),
            json_str(&args.output.display().to_string()),
            args.spp,
            json_str(args.mode.name()),
            args.integrator,
            args.adaptive.map_or("null".into(), |t| t.to_string()),
            restir,
            args.nrc,
            memory.budget,
            memory.uploaded,
            total.elapsed().as_secs_f64(),
        );
        fs::write(path, json).map_err(|e| format!("write {}: {e}", path.display()))?;
    }
    Ok(())
}

fn main() {
    if let Err(e) = run(&Args::parse()) {
        eprintln!("error: {e}");
        std::process::exit(1);
    }
}

/// Writes a linear Rec.709 RGB image as an AgX + sRGB-encoded binary PPM (`P6`) for fast
/// zero-dependency live progressive capture (`--progressive-dir`).
fn write_agx_ppm(
    path: &std::path::Path,
    w: u32,
    h: u32,
    pixels: &[[f32; 3]],
) -> std::io::Result<()> {
    use std::io::Write;
    let header = format!("P6\n{w} {h}\n255\n");
    let mut bytes = Vec::with_capacity(header.len() + pixels.len() * 3);
    bytes.extend_from_slice(header.as_bytes());
    let xform = verion_scene::OutputTransform {
        target: verion_scene::ColorSpace::LinearRec709,
        tone_map: verion_scene::ToneMap::AgX,
        oetf: verion_scene::Oetf::Srgb,
    };
    for &p in pixels {
        let s = xform.apply(verion_scene::ColorSpace::LinearRec709, p);
        bytes.push((s[0].clamp(0.0, 1.0) * 255.0 + 0.5) as u8);
        bytes.push((s[1].clamp(0.0, 1.0) * 255.0 + 0.5) as u8);
        bytes.push((s[2].clamp(0.0, 1.0) * 255.0 + 0.5) as u8);
    }
    let mut f = fs::File::create(path)?;
    f.write_all(&bytes)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_required_and_defaults() {
        let a = Args::try_parse_from(["render-cli", "a.gltf", "-o", "o.exr"]).unwrap();
        assert_eq!((a.width, a.height, a.spp), (512, 384, 64));
        assert_eq!(a.mode, Mode::Reference);
        assert_eq!((a.working_space, a.output_space), (Space::Rec709, None));
        let a = Args::try_parse_from([
            "render-cli",
            "a.gltf",
            "-o",
            "o.exr",
            "--working-space",
            "acescg",
            "--output-space",
            "rec709",
        ])
        .unwrap();
        assert_eq!(
            (a.working_space, a.output_space),
            (Space::Acescg, Some(Space::Rec709))
        );
        assert!(Mode::Reference.physical());
        assert!(Args::try_parse_from(["render-cli", "a.gltf"]).is_err());
    }

    #[test]
    fn color_grade_flags_need_the_stylized_mode() {
        let parse = |extra: &[&str]| {
            let mut v = vec!["render-cli", "a.gltf", "-o", "o.exr"];
            v.extend_from_slice(extra);
            Args::try_parse_from(v).unwrap()
        };
        assert!(parse(&[]).color_grade().unwrap().is_identity());
        let g = parse(&[
            "--mode",
            "stylized",
            "--exposure=-1",
            "--saturation",
            "0.8",
            "--white-balance",
            "1.1,1,0.9",
        ])
        .color_grade()
        .unwrap();
        assert_eq!((g.exposure, g.saturation), (-1.0, 0.8));
        assert_eq!(g.white_balance, [1.1, 1.0, 0.9]);
        assert!(parse(&["--exposure", "1"]).color_grade().is_err()); // reference mode
        assert!(
            parse(&["--mode", "stylized", "--saturation=-1"])
                .color_grade()
                .is_err()
        );
        let two = parse(&["--mode", "stylized", "--white-balance", "1,1"]);
        assert!(two.color_grade().is_err()); // needs three values
    }

    #[test]
    fn escapes_json() {
        assert_eq!(json_str("a\"b\\c\n"), "\"a\\\"b\\\\c\\u000a\"");
    }

    #[test]
    fn parses_frame_ranges_and_formats_paths() {
        assert_eq!(parse_frame_range("0..8").unwrap(), 0..8);
        assert_eq!(parse_frame_range("1..=4").unwrap(), 1..5);
        assert!(parse_frame_range("4..4").is_err());
        assert!(parse_frame_range("5..2").is_err());
        assert_eq!(
            frame_output_path(std::path::Path::new("out/shot_%04d.exr"), 7),
            PathBuf::from("out/shot_0007.exr")
        );
        assert_eq!(
            frame_output_path(std::path::Path::new("out/shot_{frame}.exr"), 12),
            PathBuf::from("out/shot_0012.exr")
        );
        assert_eq!(
            frame_output_path(std::path::Path::new("out/shot.exr"), 3),
            PathBuf::from("out/shot_0003.exr")
        );
    }
}
