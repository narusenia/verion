//! C ABI enums, POD descriptors and status/error helpers.

use std::{
    cell::RefCell,
    ffi::{CStr, CString, c_char},
    ptr,
};

use aerion_core::{GiOptions, TemporalOptions};
use verion_gpu::{Adaptive, Integrator, NrcSettings, Restir};
use verion_render::{Denoise, DenoiseDevice, DenoiseStage, Mode, Settings};
use verion_scene::ColorSpace;
use verion_stylization::ColorGrade;

pub const VERION_CAPI_ABI_VERSION: u32 = 1;

pub const VERION_INSTANCE_VISIBLE_CAMERA: u8 = verion_scene::instance_flags::VISIBLE_CAMERA;
pub const VERION_INSTANCE_VISIBLE_DIFFUSE: u8 = verion_scene::instance_flags::VISIBLE_DIFFUSE;
pub const VERION_INSTANCE_VISIBLE_GLOSSY: u8 = verion_scene::instance_flags::VISIBLE_GLOSSY;
pub const VERION_INSTANCE_VISIBLE_TRANSMISSION: u8 =
    verion_scene::instance_flags::VISIBLE_TRANSMISSION;
pub const VERION_INSTANCE_VISIBLE_SHADOW: u8 = verion_scene::instance_flags::VISIBLE_SHADOW;
pub const VERION_INSTANCE_HOLDOUT: u8 = verion_scene::instance_flags::HOLDOUT;
pub const VERION_INSTANCE_SHADOW_CATCHER: u8 = verion_scene::instance_flags::SHADOW_CATCHER;
pub const VERION_INSTANCE_FLAGS_DEFAULT: u8 = verion_scene::instance_flags::DEFAULT;

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionBackendEngine {
    Verion = 0,
    Aerion = 1,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionStatus {
    Ok = 0,
    InvalidArgument = 1,
    NullPointer = 2,
    IndexOutOfRange = 3,
    Io = 4,
    Runtime = 5,
    AlreadyTaken = 6,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionColorSpace {
    LinearRec709 = 0,
    AcesCg = 1,
}

impl From<VerionColorSpace> for ColorSpace {
    fn from(cs: VerionColorSpace) -> Self {
        match cs {
            VerionColorSpace::LinearRec709 => Self::LinearRec709,
            VerionColorSpace::AcesCg => Self::AcesCg,
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionMode {
    Reference = 0,
    Interactive = 1,
    Stylized = 2,
}

impl From<VerionMode> for Mode {
    fn from(m: VerionMode) -> Self {
        match m {
            VerionMode::Reference => Self::Reference,
            VerionMode::Interactive => Self::Interactive,
            VerionMode::Stylized => Self::Stylized,
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionIntegrator {
    Megakernel = 0,
    Wavefront = 1,
    Vcm = 2,
}

impl From<VerionIntegrator> for Integrator {
    fn from(i: VerionIntegrator) -> Self {
        match i {
            VerionIntegrator::Megakernel => Self::Megakernel,
            VerionIntegrator::Wavefront => Self::Wavefront,
            VerionIntegrator::Vcm => Self::Vcm,
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionLightKind {
    Point = 0,
    Directional = 1,
    Spot = 2,
    Environment = 3,
    EnvironmentMap = 4,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionDenoiseDevice {
    None = 0,
    Cpu = 1,
    Cuda = 2,
    Hip = 3,
    Metal = 4,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerionDenoiseStage {
    Input = 0,
    Output = 1,
}

#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct VerionRenderSettings {
    pub mode: VerionMode,
    pub width: u32,
    pub height: u32,
    pub region_enabled: bool,
    /// Optional top-left crop rectangle `[x0, y0, x1, y1]` inside `width x height`.
    pub region: [u32; 4],
    pub spp: u32,
    pub integrator: VerionIntegrator,
    pub multiscatter: bool,
    pub max_depth: u32,
    pub rr_start_depth: u32,
    pub indirect_clamp: f32,
    pub lighting_aovs: bool,
    pub seed: u32,
    pub clean_spp: u32,
    pub adaptive_enabled: bool,
    pub adaptive_threshold: f32,
    pub adaptive_min_spp: u32,
    pub restir_enabled: bool,
    pub restir_di: bool,
    pub restir_gi: bool,
    pub restir_candidates: u32,
    pub restir_history: u32,
    pub restir_spatial_radius: u32,
    pub restir_spatial_samples: u32,
    pub nrc_enabled: bool,
    pub nrc_batch: u32,
    pub nrc_warmup_steps: u32,
    pub nrc_steps_per_spp: u32,
    pub nrc_trust: f32,
    pub denoise_device: VerionDenoiseDevice,
    pub denoise_stage: VerionDenoiseStage,
    pub temporal_enabled: bool,
    pub temporal_alpha: f32,
    pub temporal_depth_threshold: f32,
    pub temporal_normal_threshold: f32,
    pub temporal_clamp_gamma: f32,
    pub grade_exposure: f32,
    pub grade_saturation: f32,
    pub grade_white_balance: [f32; 3],
    pub grade_bloom_intensity: f32,
    pub grade_bloom_threshold: f32,
    pub grade_bloom_radius: f32,
    pub grade_chromatic_aberration: f32,
    pub grade_contrast: f32,
    pub grade_vignette_intensity: f32,
    pub grade_vignette_smoothness: f32,
    pub grade_grain_intensity: f32,
    pub grade_sharpen: f32,
    /// Optional path to a `.cube` 3D LUT or `.ocio` config file (`NULL` = disabled).
    pub lut_path: *const c_char,
    /// LUT blend strength in `0.0..=1.0` (default `1.0`).
    pub lut_strength: f32,
    /// When `true`, encodes linear HDR through ACEScct before 3D LUT lookup.
    pub lut_log_shaper: bool,
    /// Optional OCIO display name when `lut_path` points to a `.ocio` file (`NULL` = first view).
    pub ocio_display: *const c_char,
    /// Optional OCIO view name when `lut_path` points to a `.ocio` file (`NULL` = first view).
    pub ocio_view: *const c_char,
    /// Optional OCIO look name when `lut_path` points to a `.ocio` file (`NULL` = use view).
    pub ocio_look: *const c_char,
    /// Rigid 2-keyframe motion blur sub-steps (`0` = auto 8, `1` = camera-only, `2..=64` = explicit).
    pub motion_steps: u32,
    pub engine: VerionBackendEngine,
    pub aerion_gi: bool,
    /// `0` = HashSvgf (A4), `1` = RadianceCache (A7 Aerion RC).
    pub aerion_gi_algorithm: u32,
    pub aerion_rc_probe_spacing: u32,
    pub aerion_rc_adaptive_probes: bool,
    pub aerion_rc_world_radiance_cache: bool,
    pub aerion_rc_world_probe_budget: u32,
    pub aerion_rc_importance_sampling: bool,
    pub aerion_rc_probe_rough_specular: bool,
    pub aerion_rc_restir_di: bool,
    pub aerion_screen_space_trace: bool,
    pub aerion_specular_reflections: bool,
    pub aerion_hash_cache: bool,
    pub aerion_cell_size: f32,
    pub aerion_max_radiance: f32,
    pub aerion_cache_decay: f32,
    pub aerion_ao: bool,
    pub aerion_ao_radius: f32,
    pub aerion_ao_strength: f32,
    pub aerion_temporal: bool,
    pub aerion_jitter: bool,
    pub aerion_max_history: u32,
    pub aerion_atrous_iterations: u32,
    pub aerion_render_scale: f32,
    pub aerion_settle_frames: u32,
    pub aerion_anti_aliasing: bool,
    pub aerion_gpu_culling: bool,
    pub aerion_hiz_culling: bool,
    pub aerion_area_light_samples: u32,
    pub aerion_env_diffuse_scale: f32,
}

#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct VerionMaterialDesc {
    pub base_color: [f32; 3],
    pub metallic: f32,
    pub roughness: f32,
    pub transmission: f32,
    pub ior: f32,
    pub clearcoat: f32,
    pub clearcoat_roughness: f32,
    pub sheen_color: [f32; 3],
    pub sheen_roughness: f32,
    pub dispersion: f32,
    pub opacity: f32,
    pub emission: [f32; 3],
    pub normal_scale: f32,
    pub subsurface: f32,
    pub subsurface_radius: [f32; 3],
    pub volume_absorption: [f32; 3],
    pub volume_density: f32,
    pub anisotropy: f32,
    pub anisotropy_rotation: f32,
    /// Image index, or `-1` for none.
    pub base_color_texture: i32,
    /// Image index, or `-1` for none.
    pub metallic_roughness_texture: i32,
    /// Image index, or `-1` for none.
    pub emission_texture: i32,
    /// Image index, or `-1` for none.
    pub normal_texture: i32,
    /// Image index, or `-1` for none.
    pub opacity_texture: i32,
    /// Image index, or `-1` for none.
    pub anisotropy_texture: i32,
    /// Image index, or `-1` for none.
    pub clearcoat_texture: i32,
    /// Image index, or `-1` for none.
    pub clearcoat_roughness_texture: i32,
    /// Image index, or `-1` for none.
    pub sheen_color_texture: i32,
    /// Image index, or `-1` for none.
    pub sheen_roughness_texture: i32,
    /// Image index, or `-1` for none.
    pub transmission_texture: i32,
    /// Image index, or `-1` for none.
    pub subsurface_texture: i32,
    /// When `true`, multiplies `base_color` by mesh vertex color (`COLOR_0`).
    pub use_vertex_color: bool,
    /// UV channel (`0` or `1`) used to sample `base_color_texture`.
    pub base_color_uv_set: u8,
    /// Optional UTF-8 JSON string of `VERION_materials_stylization` (nullable).
    pub stylization_json: *const c_char,
    /// Optional array of image indices referenced by `stylization_json`.
    pub stylization_images: *const u32,
    pub stylization_image_count: usize,
}

#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct VerionLightDesc {
    pub kind: VerionLightKind,
    pub color: [f32; 3],
    pub intensity: f32,
    pub position: [f32; 3],
    pub direction: [f32; 3],
    pub inner_cone: f32,
    pub outer_cone: f32,
    /// Image index for `VERION_LIGHT_KIND_ENVIRONMENT_MAP`, or `-1`.
    pub image: i32,
}

#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct VerionCameraDesc {
    /// Camera-to-world 3x4 row-major matrix, looking down -Z.
    pub transform: [f32; 12],
    pub vertical_fov: f32,
    pub focus_distance: f32,
    pub aperture_radius: f32,
    pub shift: [f32; 2],
    pub orthographic: bool,
    pub ortho_scale: f32,
    pub clip_near: f32,
    pub clip_far: f32,
    pub aperture_blades: u32,
    pub aperture_rotation: f32,
    pub pixel_aspect: f32,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, Default)]
pub struct VerionFrameTime {
    pub frame: u32,
    pub time: f32,
    pub shutter_open: f32,
    pub shutter_close: f32,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, Default)]
pub struct VerionSceneStats {
    pub meshes: usize,
    pub images: usize,
    pub materials: usize,
    pub instances: usize,
    pub lights: usize,
    pub triangles: usize,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, Default)]
pub struct VerionJobStats {
    pub has_first_frame_s: bool,
    pub first_frame_s: f64,
    pub has_clean_s: bool,
    pub clean_s: f64,
    pub edits: u32,
    pub update_s: f64,
    pub has_gpu_ms: bool,
    pub gpu_ms: f64,
}

#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct VerionLatestView {
    pub version: u64,
    pub samples: u32,
    pub width: u32,
    pub height: u32,
    /// Row-major `(height, width, 4)` RGBA float32 pixels, valid until `verion_latest_destroy`.
    pub rgba: *const f32,
    pub pixel_count: usize,
}

/// Zero-copy GPU viewport texture handle (macOS `IOSurface` + `RGBA32Float` `MTLTexture`).
///
/// Pointers remain valid while the owning `VerionJob` (or `VerionLatest`) is alive and its
/// resolution does not change. On platforms without IOSurface sharing, `iosurface_id` is `0` and
/// the pointers are `NULL`.
#[repr(C)]
#[derive(Clone, Copy, Debug)]
pub struct VerionGpuSurfaceHandle {
    pub version: u64,
    pub samples: u32,
    pub width: u32,
    pub height: u32,
    /// Global macOS `IOSurfaceID` for `IOSurfaceLookup` / cross-API import (`0` if unavailable).
    pub iosurface_id: u32,
    /// Row stride in bytes of the linear `RGBA32Float` surface (`0` if unavailable).
    pub bytes_per_row: u32,
    /// Raw `id<MTLTexture>` pointer (`MTLPixelFormatRGBA32Float`, `NULL` if unavailable).
    pub mtl_texture: *const std::ffi::c_void,
    /// Raw `IOSurfaceRef` pointer (`NULL` if unavailable).
    pub iosurface: *const std::ffi::c_void,
}

pub(crate) struct ApiError {
    pub status: VerionStatus,
    pub message: String,
}

impl ApiError {
    pub(crate) fn new(status: VerionStatus, message: impl Into<String>) -> Self {
        Self {
            status,
            message: message.into(),
        }
    }

    pub(crate) fn invalid(msg: impl std::fmt::Display) -> Self {
        Self::new(VerionStatus::InvalidArgument, msg.to_string())
    }

    pub(crate) fn null(what: &str) -> Self {
        Self::new(VerionStatus::NullPointer, format!("{what} is null"))
    }

    pub(crate) fn index(msg: impl Into<String>) -> Self {
        Self::new(VerionStatus::IndexOutOfRange, msg)
    }

    pub(crate) fn runtime(msg: impl Into<String>) -> Self {
        Self::new(VerionStatus::Runtime, msg)
    }
}

thread_local! {
    static LAST_ERROR: RefCell<Option<CString>> = const { RefCell::new(None) };
}

pub(crate) fn clear_last_error() {
    LAST_ERROR.with(|e| *e.borrow_mut() = None);
}

pub(crate) fn set_last_error(msg: &str) {
    let clean = msg.replace('\0', " ");
    let c = CString::new(clean).unwrap_or_default();
    LAST_ERROR.with(|e| *e.borrow_mut() = Some(c));
}

pub(crate) fn run_ffi<F>(f: F) -> VerionStatus
where
    F: FnOnce() -> Result<(), ApiError>,
{
    clear_last_error();
    match std::panic::catch_unwind(std::panic::AssertUnwindSafe(f)) {
        Ok(Ok(())) => VerionStatus::Ok,
        Ok(Err(e)) => {
            set_last_error(&e.message);
            e.status
        }
        Err(_) => {
            set_last_error("unexpected panic inside verion-capi");
            VerionStatus::Runtime
        }
    }
}

pub(crate) unsafe fn cstr_to_str<'a>(p: *const c_char, what: &str) -> Result<&'a str, ApiError> {
    if p.is_null() {
        return Err(ApiError::null(what));
    }
    // SAFETY: caller guarantees `p` is a valid NUL-terminated string.
    unsafe { CStr::from_ptr(p) }
        .to_str()
        .map_err(|_| ApiError::invalid(format!("{what} is not valid UTF-8")))
}

pub(crate) unsafe fn opt_cstr_to_str<'a>(
    p: *const c_char,
    what: &str,
) -> Result<Option<&'a str>, ApiError> {
    if p.is_null() {
        Ok(None)
    } else {
        // SAFETY: `p` is non-null; caller guarantees NUL-terminated string.
        unsafe { cstr_to_str(p, what) }.map(Some)
    }
}

pub(crate) unsafe fn slice_from_raw<'a, T>(
    ptr: *const T,
    len: usize,
    what: &str,
) -> Result<&'a [T], ApiError> {
    if len == 0 {
        return Ok(&[]);
    }
    if ptr.is_null() {
        return Err(ApiError::null(what));
    }
    // SAFETY: caller guarantees `ptr` points to `len` initialized `T` elements.
    Ok(unsafe { std::slice::from_raw_parts(ptr, len) })
}

#[derive(Clone, Copy, Debug)]
#[cfg_attr(not(target_os = "macos"), allow(dead_code))]
pub(crate) struct AerionConfig {
    pub temporal: TemporalOptions,
    pub gi: GiOptions,
    pub settle_frames: u32,
    pub anti_aliasing: bool,
    pub gpu_culling: bool,
    pub hiz_culling: bool,
    pub area_light_samples: u32,
    pub env_diffuse_scale: f32,
}

pub(crate) struct ParsedSettings {
    pub engine: VerionBackendEngine,
    pub render: Settings,
    #[cfg_attr(not(target_os = "macos"), allow(dead_code))]
    pub aerion: AerionConfig,
    pub clean_spp: u32,
}

pub(crate) fn convert_settings(s: &VerionRenderSettings) -> Result<ParsedSettings, ApiError> {
    #[cfg(not(target_os = "macos"))]
    if s.engine == VerionBackendEngine::Aerion {
        return Err(ApiError::invalid(
            "aerion engine is currently macOS Metal only",
        ));
    }
    let mut out = Settings::new(s.mode.into(), s.width, s.height, s.spp);
    if s.region_enabled {
        out.region = Some(s.region);
    }
    out.integrator = s.integrator.into();
    out.multiscatter = s.multiscatter;
    out.path = verion_gpu::PathConfig {
        max_depth: s.max_depth,
        rr_start_depth: s.rr_start_depth,
        indirect_clamp: s.indirect_clamp,
    };
    out.lighting_aovs = s.lighting_aovs;
    out.seed = s.seed;
    if s.adaptive_enabled {
        out.adaptive = Some(Adaptive {
            threshold: s.adaptive_threshold,
            min_spp: s.adaptive_min_spp,
        });
    }
    if s.restir_enabled {
        out.restir = Some(Restir {
            di: s.restir_di,
            gi: s.restir_gi,
            candidates: s.restir_candidates,
            history: s.restir_history,
            spatial_radius: s.restir_spatial_radius,
            spatial_samples: s.restir_spatial_samples,
        });
    }
    if s.nrc_enabled {
        out.nrc = Some(NrcSettings {
            batch: s.nrc_batch,
            warmup_steps: s.nrc_warmup_steps,
            steps_per_spp: s.nrc_steps_per_spp,
            trust: s.nrc_trust,
        });
    }
    out.denoise = match s.denoise_device {
        VerionDenoiseDevice::None => None,
        dev => Some(Denoise {
            device: match dev {
                VerionDenoiseDevice::Cpu => DenoiseDevice::Cpu,
                VerionDenoiseDevice::Cuda => DenoiseDevice::Cuda,
                VerionDenoiseDevice::Hip => DenoiseDevice::Hip,
                VerionDenoiseDevice::Metal => DenoiseDevice::Metal,
                VerionDenoiseDevice::None => unreachable!(),
            },
            stage: match s.denoise_stage {
                VerionDenoiseStage::Input => DenoiseStage::Input,
                VerionDenoiseStage::Output => DenoiseStage::Output,
            },
        }),
    };
    if s.temporal_enabled {
        out.temporal = Some(verion_render::TemporalSettings {
            alpha: s.temporal_alpha,
            depth_threshold: s.temporal_depth_threshold,
            normal_threshold: s.temporal_normal_threshold,
            clamp_gamma: s.temporal_clamp_gamma,
        });
    }
    out.grade = ColorGrade {
        exposure: s.grade_exposure,
        saturation: s.grade_saturation,
        white_balance: s.grade_white_balance,
        bloom_intensity: s.grade_bloom_intensity,
        bloom_threshold: s.grade_bloom_threshold,
        bloom_radius: s.grade_bloom_radius,
        chromatic_aberration: s.grade_chromatic_aberration,
        contrast: s.grade_contrast,
        vignette_intensity: s.grade_vignette_intensity,
        vignette_smoothness: s.grade_vignette_smoothness,
        grain_intensity: s.grade_grain_intensity,
        sharpen: s.grade_sharpen,
    };
    out.motion_steps = s.motion_steps;
    // SAFETY: caller guarantees any non-null path/OCIO string is valid NUL-terminated UTF-8.
    if let Some(path) = unsafe { opt_cstr_to_str(s.lut_path, "lut_path") }?
        && !path.is_empty()
    {
        let display = unsafe { opt_cstr_to_str(s.ocio_display, "ocio_display") }?;
        let view = unsafe { opt_cstr_to_str(s.ocio_view, "ocio_view") }?;
        let look = unsafe { opt_cstr_to_str(s.ocio_look, "ocio_look") }?;
        let lut3d = if path.to_ascii_lowercase().ends_with(".ocio") {
            let cfg = verion_stylization::OcioConfig::from_file(std::path::Path::new(path))
                .map_err(ApiError::invalid)?;
            if let Some(lk) = look.filter(|v| !v.is_empty()) {
                cfg.resolve_look_lut(lk)
                    .map_err(ApiError::invalid)?
                    .ok_or_else(|| {
                        ApiError::invalid(format!("OCIO look '{lk}' has no .cube LUT"))
                    })?
            } else {
                let views = cfg.list_views();
                let (d_name, v_name) = match (
                    display.filter(|v| !v.is_empty()),
                    view.filter(|v| !v.is_empty()),
                ) {
                    (Some(dd), Some(vv)) => (dd.to_string(), vv.to_string()),
                    _ => views
                        .first()
                        .cloned()
                        .ok_or_else(|| ApiError::invalid("OCIO config has no views"))?,
                };
                cfg.resolve_view_lut(&d_name, &v_name)
                    .map_err(ApiError::invalid)?
                    .ok_or_else(|| {
                        ApiError::invalid(format!("OCIO view '{d_name}/{v_name}' has no .cube LUT"))
                    })?
            }
        } else {
            verion_stylization::Lut3D::from_file(std::path::Path::new(path))
                .map_err(ApiError::invalid)?
        };
        out.lut = Some(verion_stylization::LutConfig {
            lut: std::sync::Arc::new(lut3d),
            strength: s.lut_strength,
            log_shaper: s.lut_log_shaper,
        });
    }
    if s.engine == VerionBackendEngine::Aerion {
        if out.width == 0 || out.height == 0 || out.spp == 0 {
            return Err(ApiError::invalid(
                "width, height and spp must be at least 1",
            ));
        }
        out.grade.validate().map_err(ApiError::invalid)?;
        if let Some(lut) = &out.lut {
            lut.validate().map_err(ApiError::invalid)?;
        }
    } else {
        out.validate().map_err(ApiError::invalid)?;
    }
    let aerion = AerionConfig {
        temporal: TemporalOptions {
            enabled: s.aerion_temporal,
            jitter: s.aerion_jitter,
            max_history: s.aerion_max_history.clamp(1, 64),
            atrous_iterations: s.aerion_atrous_iterations.min(4),
            render_scale: s.aerion_render_scale.clamp(0.5, 1.0),
        },
        gi: GiOptions {
            enabled: s.aerion_gi,
            algorithm: if s.aerion_gi_algorithm == 1 {
                aerion_core::GiAlgorithm::RadianceCache
            } else {
                aerion_core::GiAlgorithm::HashSvgf
            },
            rc: aerion_core::RadianceCacheOptions {
                probe_spacing: if s.aerion_rc_probe_spacing == 8 {
                    8
                } else {
                    16
                },
                adaptive_probes: s.aerion_rc_adaptive_probes,
                world_radiance_cache: s.aerion_rc_world_radiance_cache,
                world_probe_budget: s.aerion_rc_world_probe_budget.clamp(64, 4096),
                importance_sampling: s.aerion_rc_importance_sampling,
                probe_rough_specular: s.aerion_rc_probe_rough_specular,
                restir_di: s.aerion_rc_restir_di,
            },
            screen_space_trace: s.aerion_screen_space_trace,
            specular_reflections: s.aerion_specular_reflections,
            hash_cache: s.aerion_hash_cache,
            cell_size: s.aerion_cell_size.clamp(0.02, 4.0),
            max_radiance: s.aerion_max_radiance.clamp(1.0, 256.0),
            cache_decay: s.aerion_cache_decay.clamp(0.5, 0.999),
            ambient_occlusion: s.aerion_ao,
            ao_radius: s.aerion_ao_radius.clamp(0.05, 8.0),
            ao_strength: s.aerion_ao_strength.clamp(0.0, 2.0),
        },
        settle_frames: s.aerion_settle_frames.clamp(1, 128),
        anti_aliasing: s.aerion_anti_aliasing,
        gpu_culling: s.aerion_gpu_culling,
        hiz_culling: s.aerion_hiz_culling,
        area_light_samples: s.aerion_area_light_samples.clamp(1, 32),
        env_diffuse_scale: s.aerion_env_diffuse_scale.clamp(0.0, 4.0),
    };
    Ok(ParsedSettings {
        engine: s.engine,
        render: out,
        aerion,
        clean_spp: s.clean_spp,
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn verion_abi_version() -> u32 {
    VERION_CAPI_ABI_VERSION
}

/// Returns `true` when the Aerion real-time hybrid GI engine is built into this library.
#[unsafe(no_mangle)]
pub extern "C" fn verion_aerion_available() -> bool {
    true
}

/// Returns a thread-local NUL-terminated UTF-8 string describing the last error on the calling
/// thread, or an empty string if the previous call succeeded.
#[unsafe(no_mangle)]
pub extern "C" fn verion_last_error() -> *const c_char {
    LAST_ERROR.with(|e| match &*e.borrow() {
        Some(c) => c.as_ptr(),
        None => c"".as_ptr(),
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn verion_render_settings_default(
    mode: VerionMode,
    width: u32,
    height: u32,
    spp: u32,
) -> VerionRenderSettings {
    let ad = Adaptive::default();
    let re = Restir::default();
    let nr = NrcSettings::default();
    let cg = ColorGrade::default();
    let pc = verion_gpu::PathConfig::default();
    let ts = verion_render::TemporalSettings::default();
    let gi = GiOptions::default();
    let ro = aerion_core::RenderOptions::new(1, 1);
    VerionRenderSettings {
        mode,
        width,
        height,
        region_enabled: false,
        region: [0, 0, width, height],
        spp,
        integrator: VerionIntegrator::Megakernel,
        multiscatter: true,
        max_depth: pc.max_depth,
        rr_start_depth: pc.rr_start_depth,
        indirect_clamp: pc.indirect_clamp,
        lighting_aovs: false,
        seed: 0,
        clean_spp: 16,
        adaptive_enabled: false,
        adaptive_threshold: ad.threshold,
        adaptive_min_spp: ad.min_spp,
        restir_enabled: false,
        restir_di: re.di,
        restir_gi: re.gi,
        restir_candidates: re.candidates,
        restir_history: re.history,
        restir_spatial_radius: re.spatial_radius,
        restir_spatial_samples: re.spatial_samples,
        nrc_enabled: false,
        nrc_batch: nr.batch,
        nrc_warmup_steps: nr.warmup_steps,
        nrc_steps_per_spp: nr.steps_per_spp,
        nrc_trust: nr.trust,
        denoise_device: VerionDenoiseDevice::None,
        denoise_stage: VerionDenoiseStage::Input,
        temporal_enabled: false,
        temporal_alpha: ts.alpha,
        temporal_depth_threshold: ts.depth_threshold,
        temporal_normal_threshold: ts.normal_threshold,
        temporal_clamp_gamma: ts.clamp_gamma,
        grade_exposure: cg.exposure,
        grade_saturation: cg.saturation,
        grade_white_balance: cg.white_balance,
        grade_bloom_intensity: cg.bloom_intensity,
        grade_bloom_threshold: cg.bloom_threshold,
        grade_bloom_radius: cg.bloom_radius,
        grade_chromatic_aberration: cg.chromatic_aberration,
        grade_contrast: cg.contrast,
        grade_vignette_intensity: cg.vignette_intensity,
        grade_vignette_smoothness: cg.vignette_smoothness,
        grade_grain_intensity: cg.grain_intensity,
        grade_sharpen: cg.sharpen,
        lut_path: std::ptr::null(),
        lut_strength: 1.0,
        lut_log_shaper: false,
        ocio_display: std::ptr::null(),
        ocio_view: std::ptr::null(),
        ocio_look: std::ptr::null(),
        motion_steps: 0,
        engine: VerionBackendEngine::Verion,
        aerion_gi: true,
        aerion_gi_algorithm: 0,
        aerion_rc_probe_spacing: gi.rc.probe_spacing,
        aerion_rc_adaptive_probes: gi.rc.adaptive_probes,
        aerion_rc_world_radiance_cache: gi.rc.world_radiance_cache,
        aerion_rc_world_probe_budget: gi.rc.world_probe_budget,
        aerion_rc_importance_sampling: gi.rc.importance_sampling,
        aerion_rc_probe_rough_specular: gi.rc.probe_rough_specular,
        aerion_rc_restir_di: gi.rc.restir_di,
        aerion_screen_space_trace: true,
        aerion_specular_reflections: true,
        aerion_hash_cache: true,
        aerion_cell_size: gi.cell_size,
        aerion_max_radiance: gi.max_radiance,
        aerion_cache_decay: gi.cache_decay,
        aerion_ao: true,
        aerion_ao_radius: gi.ao_radius,
        aerion_ao_strength: gi.ao_strength,
        aerion_temporal: true,
        aerion_jitter: false,
        aerion_max_history: 16,
        aerion_atrous_iterations: 1,
        aerion_render_scale: 0.67,
        aerion_settle_frames: 24,
        aerion_anti_aliasing: true,
        aerion_gpu_culling: ro.gpu_culling,
        aerion_hiz_culling: ro.hiz_culling,
        aerion_area_light_samples: ro.area_light_samples,
        aerion_env_diffuse_scale: ro.env_diffuse_scale,
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn verion_material_desc_default() -> VerionMaterialDesc {
    let b = verion_scene::BaseBsdf::default();
    VerionMaterialDesc {
        base_color: b.base_color,
        metallic: b.metallic,
        roughness: b.roughness,
        transmission: b.transmission,
        ior: b.ior,
        clearcoat: b.clearcoat,
        clearcoat_roughness: b.clearcoat_roughness,
        sheen_color: b.sheen_color,
        sheen_roughness: b.sheen_roughness,
        dispersion: b.dispersion,
        opacity: b.opacity,
        emission: b.emission,
        normal_scale: b.normal_scale,
        subsurface: b.subsurface,
        subsurface_radius: b.subsurface_radius,
        volume_absorption: b.volume_absorption,
        volume_density: b.volume_density,
        anisotropy: b.anisotropy,
        anisotropy_rotation: b.anisotropy_rotation,
        base_color_texture: -1,
        metallic_roughness_texture: -1,
        emission_texture: -1,
        normal_texture: -1,
        opacity_texture: -1,
        anisotropy_texture: -1,
        clearcoat_texture: -1,
        clearcoat_roughness_texture: -1,
        sheen_color_texture: -1,
        sheen_roughness_texture: -1,
        transmission_texture: -1,
        subsurface_texture: -1,
        use_vertex_color: false,
        base_color_uv_set: 0,
        stylization_json: ptr::null(),
        stylization_images: ptr::null(),
        stylization_image_count: 0,
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn verion_light_desc_default(kind: VerionLightKind) -> VerionLightDesc {
    VerionLightDesc {
        kind,
        color: [1.0; 3],
        intensity: 1.0,
        position: [0.0; 3],
        direction: [0.0, 0.0, -1.0],
        inner_cone: 0.0,
        outer_cone: std::f32::consts::FRAC_PI_4,
        image: -1,
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn verion_camera_desc_default() -> VerionCameraDesc {
    let c = verion_scene::Camera::default();
    VerionCameraDesc {
        transform: [
            c.transform[0][0],
            c.transform[0][1],
            c.transform[0][2],
            c.transform[0][3],
            c.transform[1][0],
            c.transform[1][1],
            c.transform[1][2],
            c.transform[1][3],
            c.transform[2][0],
            c.transform[2][1],
            c.transform[2][2],
            c.transform[2][3],
        ],
        vertical_fov: c.vertical_fov,
        focus_distance: c.focus_distance,
        aperture_radius: c.aperture_radius,
        shift: c.shift,
        orthographic: c.orthographic,
        ortho_scale: c.ortho_scale,
        clip_near: c.clip_near,
        clip_far: c.clip_far,
        aperture_blades: c.aperture_blades,
        aperture_rotation: c.aperture_rotation,
        pixel_aspect: c.pixel_aspect,
    }
}
