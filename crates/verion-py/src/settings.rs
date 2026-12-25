//! The settings dict of `Engine.start`, checked key by key so a typo is an error, not a silent default.

use aerion_core::{GiOptions, TemporalOptions};
use pyo3::{prelude::*, types::PyDict};
use verion_gpu::{Adaptive, Integrator, NrcSettings, Restir};
use verion_render::{Denoise, DenoiseDevice, DenoiseStage, Mode, Settings};
use verion_stylization::ColorGrade;

use crate::scene::value_err;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum BackendEngine {
    Verion,
    Aerion,
}

#[derive(Clone, Copy, Debug)]
#[cfg_attr(not(target_os = "macos"), allow(dead_code))]
pub struct AerionConfig {
    pub temporal: TemporalOptions,
    pub gi: GiOptions,
    pub settle_frames: u32,
    pub anti_aliasing: bool,
    pub gpu_culling: bool,
    pub hiz_culling: bool,
    pub area_light_samples: u32,
    pub env_diffuse_scale: f32,
}

impl Default for AerionConfig {
    fn default() -> Self {
        let ro = aerion_core::RenderOptions::new(1, 1);
        Self {
            temporal: TemporalOptions {
                enabled: true,
                jitter: false,
                max_history: 16,
                atrous_iterations: 1,
                render_scale: 0.67,
            },
            gi: GiOptions {
                enabled: true,
                ..GiOptions::default()
            },
            settle_frames: 24,
            anti_aliasing: true,
            gpu_culling: ro.gpu_culling,
            hiz_culling: ro.hiz_culling,
            area_light_samples: ro.area_light_samples,
            env_diffuse_scale: ro.env_diffuse_scale,
        }
    }
}

pub struct JobSettings {
    pub engine: BackendEngine,
    pub render: Settings,
    #[cfg_attr(not(target_os = "macos"), allow(dead_code))]
    pub aerion: AerionConfig,
    /// Samples per pixel that count as a clean preview (for the First Clean Preview time).
    pub clean_spp: u32,
}

const KEYS: &[&str] = &[
    "engine",
    "aerion",
    "mode",
    "width",
    "height",
    "region",
    "spp",
    "integrator",
    "multiscatter",
    "max_depth",
    "rr_start_depth",
    "indirect_clamp",
    "adaptive",
    "restir",
    "nrc",
    "lighting_aovs",
    "denoise",
    "temporal",
    "grade",
    "lut",
    "motion_steps",
    "clean_spp",
];

const AERION_KEYS: &[&str] = &[
    "gi",
    "gi_algorithm",
    "rc_probe_spacing",
    "rc_adaptive_probes",
    "rc_world_radiance_cache",
    "rc_world_probe_budget",
    "rc_importance_sampling",
    "rc_probe_rough_specular",
    "rc_restir_di",
    "screen_space_trace",
    "specular_reflections",
    "hash_cache",
    "cell_size",
    "max_radiance",
    "cache_decay",
    "ambient_occlusion",
    "ao_radius",
    "ao_strength",
    "temporal",
    "jitter",
    "max_history",
    "atrous_iterations",
    "render_scale",
    "settle_frames",
    "anti_aliasing",
    "gpu_culling",
    "hiz_culling",
    "area_light_samples",
    "env_diffuse_scale",
];

fn get<'py, T>(d: &Bound<'py, PyDict>, key: &str) -> PyResult<Option<T>>
where
    T: for<'a> FromPyObject<'a, 'py>,
    for<'a> <T as FromPyObject<'a, 'py>>::Error: Into<PyErr>,
{
    d.get_item(key)?
        .filter(|v| !v.is_none())
        .map(|v| {
            v.extract::<T>()
                .map_err(|e| value_err(format!("{key}: {}", e.into())))
        })
        .transpose()
}

fn get_dict<'py>(d: &Bound<'py, PyDict>, key: &str) -> PyResult<Option<Bound<'py, PyDict>>> {
    d.get_item(key)?
        .filter(|v| !v.is_none())
        .map(|v| {
            v.cast_into::<PyDict>()
                .map_err(|_| value_err(format!("{key} must be a dict")))
        })
        .transpose()
}

fn choice<T: Copy>(name: &str, v: &str, options: &[(&str, T)]) -> PyResult<T> {
    options
        .iter()
        .find(|(n, _)| *n == v)
        .map(|(_, t)| *t)
        .ok_or_else(|| {
            let names: Vec<_> = options.iter().map(|(n, _)| *n).collect();
            value_err(format!("{name} is one of {}", names.join(", ")))
        })
}

pub fn parse(d: &Bound<'_, PyDict>) -> PyResult<JobSettings> {
    for (k, _) in d.iter() {
        let k: String = k.extract()?;
        if !KEYS.contains(&k.as_str()) {
            return Err(value_err(format!("unknown setting {k}")));
        }
    }
    let engine = choice(
        "engine",
        &get::<String>(d, "engine")?.unwrap_or_else(|| "verion".into()),
        &[
            ("verion", BackendEngine::Verion),
            ("aerion", BackendEngine::Aerion),
        ],
    )?;
    #[cfg(not(target_os = "macos"))]
    if engine == BackendEngine::Aerion {
        return Err(value_err("aerion engine is currently macOS Metal only"));
    }
    let mut aerion = AerionConfig::default();
    if let Some(a) = get_dict(d, "aerion")? {
        for (k, _) in a.iter() {
            let k: String = k.extract()?;
            if !AERION_KEYS.contains(&k.as_str()) {
                return Err(value_err(format!("unknown aerion setting {k}")));
            }
        }
        aerion.gi.enabled = get(&a, "gi")?.unwrap_or(aerion.gi.enabled);
        if let Some(alg) = get::<String>(&a, "gi_algorithm")? {
            aerion.gi.algorithm = match alg.as_str() {
                "hash_svgf" => aerion_core::GiAlgorithm::HashSvgf,
                "radiance_cache" | "rc" => aerion_core::GiAlgorithm::RadianceCache,
                other => {
                    return Err(value_err(format!(
                        "unknown aerion gi_algorithm {other} (expected 'hash_svgf' or 'radiance_cache')"
                    )));
                }
            };
        }
        if let Some(sp) = get::<u32>(&a, "rc_probe_spacing")? {
            aerion.gi.rc.probe_spacing = if sp <= 8 { 8 } else { 16 };
        }
        aerion.gi.rc.adaptive_probes =
            get(&a, "rc_adaptive_probes")?.unwrap_or(aerion.gi.rc.adaptive_probes);
        aerion.gi.rc.world_radiance_cache =
            get(&a, "rc_world_radiance_cache")?.unwrap_or(aerion.gi.rc.world_radiance_cache);
        aerion.gi.rc.world_probe_budget = get::<u32>(&a, "rc_world_probe_budget")?
            .unwrap_or(aerion.gi.rc.world_probe_budget)
            .clamp(64, 4096);
        aerion.gi.rc.importance_sampling =
            get(&a, "rc_importance_sampling")?.unwrap_or(aerion.gi.rc.importance_sampling);
        aerion.gi.rc.probe_rough_specular =
            get(&a, "rc_probe_rough_specular")?.unwrap_or(aerion.gi.rc.probe_rough_specular);
        aerion.gi.rc.restir_di = get(&a, "rc_restir_di")?.unwrap_or(aerion.gi.rc.restir_di);
        aerion.gi.screen_space_trace =
            get(&a, "screen_space_trace")?.unwrap_or(aerion.gi.screen_space_trace);
        aerion.gi.specular_reflections =
            get(&a, "specular_reflections")?.unwrap_or(aerion.gi.specular_reflections);
        aerion.gi.hash_cache = get(&a, "hash_cache")?.unwrap_or(aerion.gi.hash_cache);
        aerion.gi.cell_size = get::<f32>(&a, "cell_size")?
            .unwrap_or(aerion.gi.cell_size)
            .clamp(0.02, 4.0);
        aerion.gi.max_radiance = get::<f32>(&a, "max_radiance")?
            .unwrap_or(aerion.gi.max_radiance)
            .clamp(1.0, 256.0);
        aerion.gi.cache_decay = get::<f32>(&a, "cache_decay")?
            .unwrap_or(aerion.gi.cache_decay)
            .clamp(0.5, 0.999);
        aerion.gi.ambient_occlusion =
            get(&a, "ambient_occlusion")?.unwrap_or(aerion.gi.ambient_occlusion);
        aerion.gi.ao_radius = get(&a, "ao_radius")?
            .unwrap_or(aerion.gi.ao_radius)
            .clamp(0.05, 8.0);
        aerion.gi.ao_strength = get(&a, "ao_strength")?
            .unwrap_or(aerion.gi.ao_strength)
            .clamp(0.0, 2.0);
        aerion.temporal.enabled = get(&a, "temporal")?.unwrap_or(aerion.temporal.enabled);
        aerion.temporal.jitter = get(&a, "jitter")?.unwrap_or(aerion.temporal.jitter);
        aerion.temporal.max_history = get::<u32>(&a, "max_history")?
            .unwrap_or(aerion.temporal.max_history)
            .clamp(1, 64);
        aerion.temporal.atrous_iterations = get::<u32>(&a, "atrous_iterations")?
            .unwrap_or(aerion.temporal.atrous_iterations)
            .min(4);
        aerion.temporal.render_scale = get::<f32>(&a, "render_scale")?
            .unwrap_or(aerion.temporal.render_scale)
            .clamp(0.5, 1.0);
        aerion.settle_frames = get::<u32>(&a, "settle_frames")?
            .unwrap_or(aerion.settle_frames)
            .clamp(1, 128);
        aerion.anti_aliasing = get(&a, "anti_aliasing")?.unwrap_or(aerion.anti_aliasing);
        aerion.gpu_culling = get(&a, "gpu_culling")?.unwrap_or(aerion.gpu_culling);
        aerion.hiz_culling = get(&a, "hiz_culling")?.unwrap_or(aerion.hiz_culling);
        aerion.area_light_samples = get::<u32>(&a, "area_light_samples")?
            .unwrap_or(aerion.area_light_samples)
            .clamp(1, 32);
        aerion.env_diffuse_scale = get::<f32>(&a, "env_diffuse_scale")?
            .unwrap_or(aerion.env_diffuse_scale)
            .clamp(0.0, 4.0);
    }
    let mode = choice(
        "mode",
        &get::<String>(d, "mode")?.unwrap_or_else(|| "reference".into()),
        &[
            ("reference", Mode::Reference),
            ("interactive", Mode::Interactive),
            ("stylized", Mode::Stylized),
        ],
    )?;
    let mut s = Settings::new(
        mode,
        get(d, "width")?.ok_or_else(|| value_err("width is required"))?,
        get(d, "height")?.ok_or_else(|| value_err("height is required"))?,
        get(d, "spp")?.unwrap_or(64),
    );
    s.region = get::<[u32; 4]>(d, "region")?;
    if let Some(v) = get::<String>(d, "integrator")? {
        s.integrator = choice(
            "integrator",
            &v,
            &[
                ("megakernel", Integrator::Megakernel),
                ("wavefront", Integrator::Wavefront),
                ("vcm", Integrator::Vcm),
                ("rt", Integrator::Vcm),
                ("verion_rt", Integrator::Vcm),
            ],
        )?;
    }
    if let Some(v) = get_dict(d, "vcm")? {
        let def = verion_gpu::VcmConfig::default();
        s.vcm = verion_gpu::VcmConfig {
            merge_radius_scale: get(&v, "merge_radius_scale")?.unwrap_or(def.merge_radius_scale),
            radius_alpha: get(&v, "radius_alpha")?.unwrap_or(def.radius_alpha),
            caustic_radius_ratio: get(&v, "caustic_radius_ratio")?
                .unwrap_or(def.caustic_radius_ratio),
            enable_vc: get(&v, "enable_vc")?.unwrap_or(def.enable_vc),
            enable_vm: get(&v, "enable_vm")?.unwrap_or(def.enable_vm),
            enable_light_tracing: get(&v, "enable_light_tracing")?
                .unwrap_or(def.enable_light_tracing),
            enable_guiding: get(&v, "enable_guiding")?.unwrap_or(def.enable_guiding),
            enable_spectral: get(&v, "enable_spectral")?.unwrap_or(def.enable_spectral),
            light_path_count: get(&v, "light_path_count")?.unwrap_or(def.light_path_count),
        };
    }
    s.multiscatter = get(d, "multiscatter")?.unwrap_or(true);
    let def_path = verion_gpu::PathConfig::default();
    s.path = verion_gpu::PathConfig {
        max_depth: get(d, "max_depth")?.unwrap_or(def_path.max_depth),
        rr_start_depth: get(d, "rr_start_depth")?.unwrap_or(def_path.rr_start_depth),
        indirect_clamp: get(d, "indirect_clamp")?.unwrap_or(def_path.indirect_clamp),
    };
    s.lighting_aovs = get(d, "lighting_aovs")?.unwrap_or(false);
    if let Some(a) = get_dict(d, "adaptive")? {
        let def = Adaptive::default();
        s.adaptive = Some(Adaptive {
            threshold: get(&a, "threshold")?.unwrap_or(def.threshold),
            min_spp: get(&a, "min_spp")?.unwrap_or(def.min_spp),
        });
    }
    if let Some(r) = get_dict(d, "restir")? {
        let def = Restir::default();
        s.restir = Some(Restir {
            di: get(&r, "di")?.unwrap_or(def.di),
            gi: get(&r, "gi")?.unwrap_or(def.gi),
            candidates: get(&r, "candidates")?.unwrap_or(def.candidates),
            history: get(&r, "history")?.unwrap_or(def.history),
            spatial_radius: get(&r, "spatial_radius")?.unwrap_or(def.spatial_radius),
            spatial_samples: get(&r, "spatial_samples")?.unwrap_or(def.spatial_samples),
        });
    }
    if let Some(n) = get_dict(d, "nrc")? {
        let def = NrcSettings::default();
        s.nrc = Some(NrcSettings {
            batch: get(&n, "batch")?.unwrap_or(def.batch),
            warmup_steps: get(&n, "warmup_steps")?.unwrap_or(def.warmup_steps),
            steps_per_spp: get(&n, "steps_per_spp")?.unwrap_or(def.steps_per_spp),
            trust: get(&n, "trust")?.unwrap_or(def.trust),
        });
    }
    if let Some(n) = get_dict(d, "denoise")? {
        s.denoise = Some(Denoise {
            device: choice(
                "denoise device",
                &get::<String>(&n, "device")?.unwrap_or_else(|| "cpu".into()),
                &[
                    ("cpu", DenoiseDevice::Cpu),
                    ("cuda", DenoiseDevice::Cuda),
                    ("hip", DenoiseDevice::Hip),
                    ("metal", DenoiseDevice::Metal),
                ],
            )?,
            stage: choice(
                "denoise stage",
                &get::<String>(&n, "stage")?.unwrap_or_else(|| "input".into()),
                &[
                    ("input", DenoiseStage::Input),
                    ("output", DenoiseStage::Output),
                ],
            )?,
        });
    }
    if let Some(t) = get_dict(d, "temporal")? {
        let def = verion_render::TemporalSettings::default();
        s.temporal = Some(verion_render::TemporalSettings {
            alpha: get(&t, "alpha")?.unwrap_or(def.alpha),
            depth_threshold: get(&t, "depth_threshold")?.unwrap_or(def.depth_threshold),
            normal_threshold: get(&t, "normal_threshold")?.unwrap_or(def.normal_threshold),
            clamp_gamma: get(&t, "clamp_gamma")?.unwrap_or(def.clamp_gamma),
        });
    }
    if let Some(g) = get_dict(d, "grade")? {
        let def = ColorGrade::default();
        s.grade = ColorGrade {
            exposure: get(&g, "exposure")?.unwrap_or(def.exposure),
            saturation: get(&g, "saturation")?.unwrap_or(def.saturation),
            white_balance: get(&g, "white_balance")?.unwrap_or(def.white_balance),
            bloom_intensity: get(&g, "bloom_intensity")?.unwrap_or(def.bloom_intensity),
            bloom_threshold: get(&g, "bloom_threshold")?.unwrap_or(def.bloom_threshold),
            bloom_radius: get(&g, "bloom_radius")?.unwrap_or(def.bloom_radius),
            chromatic_aberration: get(&g, "chromatic_aberration")?
                .unwrap_or(def.chromatic_aberration),
            contrast: get(&g, "contrast")?.unwrap_or(def.contrast),
            vignette_intensity: get(&g, "vignette_intensity")?.unwrap_or(def.vignette_intensity),
            vignette_smoothness: get(&g, "vignette_smoothness")?.unwrap_or(def.vignette_smoothness),
            grain_intensity: get(&g, "grain_intensity")?.unwrap_or(def.grain_intensity),
            sharpen: get(&g, "sharpen")?.unwrap_or(def.sharpen),
        };
    }
    if let Some(l) = get_dict(d, "lut")? {
        let path: String = get(&l, "path")?.ok_or_else(|| value_err("lut.path is required"))?;
        let strength: f32 = get(&l, "strength")?.unwrap_or(1.0);
        let log_shaper: bool = get(&l, "log_shaper")?.unwrap_or(false);
        let display: Option<String> = get(&l, "ocio_display")?;
        let view: Option<String> = get(&l, "ocio_view")?;
        let look: Option<String> = get(&l, "ocio_look")?;
        let lut3d = if path.to_ascii_lowercase().ends_with(".ocio") {
            let cfg = verion_stylization::OcioConfig::from_file(std::path::Path::new(&path))
                .map_err(value_err)?;
            if let Some(lk) = look.as_deref() {
                cfg.resolve_look_lut(lk)
                    .map_err(value_err)?
                    .ok_or_else(|| value_err(format!("OCIO look '{lk}' has no .cube LUT")))?
            } else {
                let views = cfg.list_views();
                let (d_name, v_name) = match (display.as_deref(), view.as_deref()) {
                    (Some(dd), Some(vv)) => (dd.to_string(), vv.to_string()),
                    _ => views
                        .first()
                        .cloned()
                        .ok_or_else(|| value_err("OCIO config has no views"))?,
                };
                cfg.resolve_view_lut(&d_name, &v_name)
                    .map_err(value_err)?
                    .ok_or_else(|| {
                        value_err(format!("OCIO view '{d_name}/{v_name}' has no .cube LUT"))
                    })?
            }
        } else {
            verion_stylization::Lut3D::from_file(std::path::Path::new(&path)).map_err(value_err)?
        };
        s.lut = Some(verion_stylization::LutConfig {
            lut: std::sync::Arc::new(lut3d),
            strength,
            log_shaper,
        });
    }
    if let Some(ms) = get::<u32>(d, "motion_steps")? {
        s.motion_steps = ms;
    }
    if engine == BackendEngine::Aerion {
        if s.width == 0 || s.height == 0 || s.spp == 0 {
            return Err(value_err("width, height and spp must be at least 1"));
        }
        s.grade.validate().map_err(value_err)?;
        if let Some(lut) = &s.lut {
            lut.validate().map_err(value_err)?;
        }
    } else {
        s.validate().map_err(value_err)?;
    }
    Ok(JobSettings {
        engine,
        render: s,
        aerion,
        clean_spp: get(d, "clean_spp")?.unwrap_or(16),
    })
}
