//! GPU-API-independent data structures, buffer sizing, and parameter packing for Verion RT
//! (Vertex Connection and Merging + Hero Wavelength spectral transport, ADR-0031).
//! Shared by both `verion-gpu-metal` and `verion-gpu-vulkan`.

use verion_scene::{Light, Scene};

use crate::pack::{SceneInfo, View};

/// Words per `VcmLightVertex` in `vcmLightVerts` (80 bytes = 5 × float4).
pub const VCM_VERTEX_WORDS: usize = 20;
/// Words in the `vcmParams` uniform buffer (64 × u32 = 256 bytes).
pub const VCM_PARAM_WORDS: usize = 64;
/// Words in `vcmCounters` (atomic vertex counters & diagnostics).
pub const VCM_COUNTER_WORDS: usize = 16;
/// Fixed power-of-two spatial hash grid size for counting-sort VCM photon merging (Phase 2).
pub const VCM_GRID_SIZE: usize = 262_144;
/// Number of 512-element scan blocks for `VCM_GRID_SIZE` (262,144 / 512 = 512).
pub const VCM_GRID_BLOCKS: usize = VCM_GRID_SIZE / 512;
/// Total u32 words in `vcmGridCounts`:
/// `[0..262144)` cell counts / scatter cursors, `[262144..=524288]` exclusive prefix sums,
/// `[524289..525313)` 512 block sums.
pub const VCM_GRID_TOTAL_WORDS: usize = VCM_GRID_SIZE * 2 + 1 + VCM_GRID_BLOCKS;
/// Maximum caustic-caster bounding spheres uploaded for cone guiding (Phase 2).
pub const VCM_MAX_CASTERS: usize = 64;
/// Online guiding histogram cells per light slot (16 × 16 octahedral = 256 bins).
pub const VCM_GUIDE_OCT_RES: usize = 16;
pub const VCM_GUIDE_BINS_PER_LIGHT: usize = VCM_GUIDE_OCT_RES * VCM_GUIDE_OCT_RES;
pub const VCM_GUIDE_LIGHT_SLOTS: usize = 16;
/// Words per double-buffered half of `vcmGuideHist`: 16×256 bins + 16 slot totals.
pub const VCM_GUIDE_HALF_WORDS: usize =
    VCM_GUIDE_LIGHT_SLOTS * VCM_GUIDE_BINS_PER_LIGHT + VCM_GUIDE_LIGHT_SLOTS;
pub const VCM_GUIDE_WORDS: usize = 2 * VCM_GUIDE_HALF_WORDS;

/// Configuration for the Verion RT Vertex Connection and Merging (VCM) integrator (ADR-0031).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct VcmConfig {
    /// Initial photon merge radius as a fraction of the scene bounding-sphere radius (default `0.015`).
    pub merge_radius_scale: f32,
    /// SPPM progressive radius decay exponent in `(0, 1]` (default `0.75`).
    pub radius_alpha: f32,
    /// Tighter merge radius multiplier for caustic-tagged photons (`hasSpecularAncestor`, default `0.35`).
    pub caustic_radius_ratio: f32,
    /// Enable Vertex Connection (BDPT `s >= 2, t >= 2` + NEE, default `true`).
    pub enable_vc: bool,
    /// Enable Vertex Merging (progressive photon mapping, default `true`).
    pub enable_vm: bool,
    /// Enable Light Tracing (`t = 1` camera splatting, default `true`).
    pub enable_light_tracing: bool,
    /// Enable Caustic-Targeted Photon Emission Guiding (default `true`).
    pub enable_guiding: bool,
    /// Enable Hero Wavelength 4-wavelength spectral transport (default `true`).
    pub enable_spectral: bool,
    /// Maximum light subpaths per iteration (`0` = match pixel count `width * height`).
    pub light_path_count: u32,
}

impl Default for VcmConfig {
    fn default() -> Self {
        Self {
            merge_radius_scale: 0.015,
            radius_alpha: 0.75,
            caustic_radius_ratio: 0.35,
            enable_vc: true,
            enable_vm: true,
            enable_light_tracing: true,
            enable_guiding: true,
            enable_spectral: true,
            light_path_count: 0,
        }
    }
}

/// Scene-derived light selection probabilities and scene bounding sphere for VCM light emission.
#[derive(Clone, Debug)]
pub struct VcmSceneData {
    /// Scene bounding sphere center.
    pub center: [f32; 3],
    /// Scene bounding sphere radius (always >= 0.1).
    pub radius: f32,
    /// Number of real analytic lights (excluding kind-3 virtual main light).
    pub real_light_count: u32,
    /// Category probabilities `(p_analytic, p_emitter, p_bg)` summing to 1.0 (or all 0 if dark).
    pub p_analytic: f32,
    pub p_emitter: f32,
    pub p_bg: f32,
    /// Per-analytic-light selection probabilities (len `real_light_count`) followed by alias table
    /// `[prob, alias_bits]` (len `2 * real_light_count`), then caustic-caster bounding spheres
    /// `[cx, cy, cz, r]` (`4 * caster_count` floats).
    pub light_weights: Vec<f32>,
    /// Word offset inside `light_weights` where the caustic-caster bounding spheres start.
    pub casters_offset: u32,
    /// Number of caustic-caster bounding spheres.
    pub caster_count: u32,
}

/// Byte sizes of the per-accumulation GPU buffers for VCM.
#[derive(Clone, Copy, Debug)]
pub struct Sizes {
    pub light_paths_count: u32,
    pub max_light_verts: u32,
    pub light_verts_bytes: usize,
    pub light_paths_bytes: usize,
    pub light_image_bytes: usize,
    pub counters_bytes: usize,
    pub grid_counts_bytes: usize,
    pub grid_sorted_bytes: usize,
    pub guide_hist_bytes: usize,
}

impl Sizes {
    pub fn new(width: u32, height: u32, config: VcmConfig, max_depth: u32) -> Self {
        let pixels = (width as usize).saturating_mul(height as usize).max(1);
        let light_paths_count = if config.light_path_count > 0 {
            config.light_path_count as usize
        } else if pixels >= 16_384 {
            // Decouple light subpath count from full HD pixel count (1/4x): cuts light-trace,
            // prefix/scatter, and spatial-hash bucket occupancy by 4x with exact 1/N_light MIS.
            (pixels / 4).max(16_384)
        } else {
            pixels
        };
        // Average ~2.5 stored connectable vertices per light path, capped conservatively to keep
        // high-resolution memory bounded while never overflowing on typical bounce depths.
        let avg_verts = (max_depth.saturating_sub(1) as usize).clamp(2, 6);
        let max_light_verts = light_paths_count
            .saturating_mul(avg_verts)
            .clamp(1024, 8 * 1024 * 1024);
        Self {
            light_paths_count: light_paths_count as u32,
            max_light_verts: max_light_verts as u32,
            light_verts_bytes: max_light_verts * VCM_VERTEX_WORDS * size_of::<u32>(),
            light_paths_bytes: light_paths_count * 2 * size_of::<u32>(),
            light_image_bytes: pixels * 3 * size_of::<u32>(),
            counters_bytes: VCM_COUNTER_WORDS * size_of::<u32>(),
            grid_counts_bytes: VCM_GRID_TOTAL_WORDS * size_of::<u32>(),
            grid_sorted_bytes: max_light_verts * size_of::<u32>(),
            guide_hist_bytes: VCM_GUIDE_WORDS * size_of::<u32>(),
        }
    }

    pub fn total_bytes(&self) -> usize {
        self.light_verts_bytes
            + self.light_paths_bytes
            + self.light_image_bytes
            + self.counters_bytes
            + self.grid_counts_bytes
            + self.grid_sorted_bytes
            + self.guide_hist_bytes
    }
}

fn luminance(c: [f32; 3]) -> f32 {
    0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
}

fn build_alias_table(weights: &[f64]) -> Vec<f32> {
    let n = weights.len();
    if n == 0 {
        return Vec::new();
    }
    let total: f64 = weights.iter().sum();
    if total <= 0.0 {
        let mut out = Vec::with_capacity(n * 2);
        for i in 0..n {
            out.push(1.0);
            out.push(f32::from_bits(i as u32));
        }
        return out;
    }
    let scale = n as f64 / total;
    let mut scaled: Vec<f64> = weights.iter().map(|&w| w * scale).collect();
    let mut small = Vec::new();
    let mut large = Vec::new();
    for (i, &p) in scaled.iter().enumerate() {
        if p < 1.0 {
            small.push(i);
        } else {
            large.push(i);
        }
    }
    let mut prob = vec![1.0f32; n];
    let mut alias = vec![0u32; n];
    while let (Some(l), Some(g)) = (small.pop(), large.pop()) {
        prob[l] = scaled[l] as f32;
        alias[l] = g as u32;
        scaled[g] = (scaled[g] + scaled[l]) - 1.0;
        if scaled[g] < 1.0 {
            small.push(g);
        } else {
            large.push(g);
        }
    }
    for g in large.into_iter().chain(small) {
        prob[g] = 1.0;
        alias[g] = g as u32;
    }
    let mut out = Vec::with_capacity(n * 2);
    for i in 0..n {
        out.push(prob[i]);
        out.push(f32::from_bits(alias[i]));
    }
    out
}

/// Computes the scene bounding sphere, power-weighted VCM light emission probabilities, and
/// caustic-caster bounding spheres (refractive or mirror instances).
pub fn pack_vcm_scene(scene: &Scene, info: &SceneInfo) -> VcmSceneData {
    let (center, radius) = match scene.bounds() {
        Some((lo, hi)) => {
            let c = [
                0.5 * (lo[0] + hi[0]),
                0.5 * (lo[1] + hi[1]),
                0.5 * (lo[2] + hi[2]),
            ];
            let dx = hi[0] - c[0];
            let dy = hi[1] - c[1];
            let dz = hi[2] - c[2];
            // Pad slightly so directional/env bounding-sphere disks cover every corner cleanly.
            let r = (dx * dx + dy * dy + dz * dz).sqrt().max(0.1) * 1.05;
            (c, r)
        }
        None => ([0.0; 3], 1.0),
    };

    let mut analytic_powers: Vec<f64> = Vec::new();
    let pi = std::f64::consts::PI;
    let disk_area = pi * f64::from(radius) * f64::from(radius);
    for light in scene.lights() {
        let power = match *light {
            Light::Point {
                color, intensity, ..
            } => 4.0 * pi * f64::from(luminance(color) * intensity.max(0.0)),
            Light::Directional {
                color, intensity, ..
            } => disk_area * f64::from(luminance(color) * intensity.max(0.0)),
            Light::Spot {
                color,
                intensity,
                outer_cone,
                ..
            } => {
                let solid = 2.0 * pi * (1.0 - f64::from(outer_cone.cos())).max(1.0e-4);
                solid * f64::from(luminance(color) * intensity.max(0.0))
            }
            Light::Environment { .. } | Light::EnvironmentMap { .. } => continue,
        };
        analytic_powers.push(power.max(1.0e-6));
    }

    let real_light_count = analytic_powers.len() as u32;
    let total_analytic: f64 = analytic_powers.iter().sum();

    // Estimate emitter power from emissive instances.
    let mut total_emitter = 0.0f64;
    if info.emitter_count > 0 {
        for inst in scene.instances() {
            let em = scene.materials()[inst.material.index()].base.emission;
            let lum = f64::from(luminance(em));
            if lum <= 0.0 {
                continue;
            }
            let mesh = &scene.meshes()[inst.mesh.index()];
            let pos = mesh.positions();
            let t = inst.transform;
            let xf = |p: [f32; 3]| -> [f64; 3] {
                [
                    f64::from(t[0][0] * p[0] + t[0][1] * p[1] + t[0][2] * p[2] + t[0][3]),
                    f64::from(t[1][0] * p[0] + t[1][1] * p[1] + t[1][2] * p[2] + t[1][3]),
                    f64::from(t[2][0] * p[0] + t[2][1] * p[1] + t[2][2] * p[2] + t[2][3]),
                ]
            };
            for tri in mesh.indices().as_chunks::<3>().0 {
                let a = xf(pos[tri[0] as usize]);
                let b = xf(pos[tri[1] as usize]);
                let c = xf(pos[tri[2] as usize]);
                let e1 = [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
                let e2 = [c[0] - a[0], c[1] - a[1], c[2] - a[2]];
                let cr = [
                    e1[1] * e2[2] - e1[2] * e2[1],
                    e1[2] * e2[0] - e1[0] * e2[2],
                    e1[0] * e2[1] - e1[1] * e2[0],
                ];
                let area = 0.5 * (cr[0] * cr[0] + cr[1] * cr[1] + cr[2] * cr[2]).sqrt();
                total_emitter += 2.0 * pi * area * lum;
            }
        }
        total_emitter = total_emitter.max(1.0e-6);
    }

    let has_env = info.env_width > 0 && info.env_height > 0;
    let sky_lum = f64::from(luminance(info.sky));
    let has_bg = has_env || sky_lum > 0.0;
    let total_bg = if has_bg {
        let bg_rad = if has_env {
            // Rough integral estimate from env_pdf_scale = W*H / (2*pi^2*W_sum)
            let w_sum = f64::from(info.env_width) * f64::from(info.env_height)
                / (2.0 * pi * pi * f64::from(info.env_pdf_scale).max(1.0e-12));
            (w_sum * 2.0 * pi * pi / (f64::from(info.env_width) * f64::from(info.env_height)))
                + 4.0 * pi * sky_lum
        } else {
            4.0 * pi * sky_lum
        };
        (disk_area * bg_rad).max(1.0e-6)
    } else {
        0.0
    };

    let cat_sum = total_analytic + total_emitter + total_bg;
    let (p_analytic, p_emitter, p_bg) = if cat_sum > 0.0 {
        // Keep a small floor (5% per active category) so dim secondary lights never starve.
        let mut pa = if total_analytic > 0.0 {
            (total_analytic / cat_sum).max(0.05)
        } else {
            0.0
        };
        let mut pe = if total_emitter > 0.0 {
            (total_emitter / cat_sum).max(0.05)
        } else {
            0.0
        };
        let mut pb = if total_bg > 0.0 {
            (total_bg / cat_sum).max(0.05)
        } else {
            0.0
        };
        let norm = pa + pe + pb;
        pa /= norm;
        pe /= norm;
        pb /= norm;
        (pa as f32, pe as f32, pb as f32)
    } else {
        (0.0, 0.0, 0.0)
    };

    let mut light_weights = Vec::with_capacity(analytic_powers.len() * 3 + 16);
    if !analytic_powers.is_empty() {
        for &p in &analytic_powers {
            light_weights.push((p / total_analytic) as f32);
        }
        light_weights.extend(build_alias_table(&analytic_powers));
    }

    // Collect bounding spheres of refractive (transmission > 0.1) or glossy mirror (metallic > 0.5, rough < 0.15)
    // instances for Caustic-Targeted Cone Guiding (Phase 2).
    let casters_offset = light_weights.len() as u32;
    let mut caster_count = 0u32;
    for inst in scene.instances() {
        if caster_count as usize >= VCM_MAX_CASTERS {
            break;
        }
        let mat = &scene.materials()[inst.material.index()].base;
        let is_caustic_caster =
            mat.transmission > 0.1 || (mat.metallic > 0.5 && mat.roughness < 0.15);
        if !is_caustic_caster {
            continue;
        }
        let mesh = &scene.meshes()[inst.mesh.index()];
        let pos = mesh.positions();
        if pos.is_empty() {
            continue;
        }
        let t = inst.transform;
        let mut lo = [f32::INFINITY; 3];
        let mut hi = [f32::NEG_INFINITY; 3];
        for p in pos {
            let wp = [
                t[0][0] * p[0] + t[0][1] * p[1] + t[0][2] * p[2] + t[0][3],
                t[1][0] * p[0] + t[1][1] * p[1] + t[1][2] * p[2] + t[1][3],
                t[2][0] * p[0] + t[2][1] * p[1] + t[2][2] * p[2] + t[2][3],
            ];
            for a in 0..3 {
                lo[a] = lo[a].min(wp[a]);
                hi[a] = hi[a].max(wp[a]);
            }
        }
        let cc = [
            0.5 * (lo[0] + hi[0]),
            0.5 * (lo[1] + hi[1]),
            0.5 * (lo[2] + hi[2]),
        ];
        let cr = ((hi[0] - cc[0]).powi(2) + (hi[1] - cc[1]).powi(2) + (hi[2] - cc[2]).powi(2))
            .sqrt()
            .max(1.0e-3);
        light_weights.extend([cc[0], cc[1], cc[2], cr]);
        caster_count += 1;
    }

    VcmSceneData {
        center,
        radius,
        real_light_count,
        p_analytic,
        p_emitter,
        p_bg,
        light_weights,
        casters_offset,
        caster_count,
    }
}

fn invert_affine(m: &[f32]) -> [f32; 12] {
    let (a, b, c, tx) = (m[0], m[1], m[2], m[3]);
    let (d, e, f, ty) = (m[4], m[5], m[6], m[7]);
    let (g, h, i, tz) = (m[8], m[9], m[10], m[11]);

    let c00 = e * i - f * h;
    let c01 = -(d * i - f * g);
    let c02 = d * h - e * g;
    let det = a * c00 + b * c01 + c * c02;
    if det.abs() < 1e-20 {
        return [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0];
    }
    let inv_det = 1.0 / det;
    let r00 = c00 * inv_det;
    let r01 = -(b * i - c * h) * inv_det;
    let r02 = (b * f - c * e) * inv_det;
    let r10 = c01 * inv_det;
    let r11 = (a * i - c * g) * inv_det;
    let r12 = -(a * f - c * d) * inv_det;
    let r20 = c02 * inv_det;
    let r21 = -(a * h - b * g) * inv_det;
    let r22 = (a * e - b * d) * inv_det;

    let itx = -(r00 * tx + r01 * ty + r02 * tz);
    let ity = -(r10 * tx + r11 * ty + r12 * tz);
    let itz = -(r20 * tx + r21 * ty + r22 * tz);
    [r00, r01, r02, itx, r10, r11, r12, ity, r20, r21, r22, itz]
}

/// Builds the 64-word `vcmParams` block for one VCM iteration `iteration`.
#[allow(clippy::too_many_arguments)]
pub fn vcm_params(
    scene_data: &VcmSceneData,
    view: &View,
    width: u32,
    height: u32,
    region: [u32; 4],
    config: VcmConfig,
    sizes: Sizes,
    iteration: u32,
    vm_active: bool,
) -> [u32; VCM_PARAM_WORDS] {
    let mut p = [0u32; VCM_PARAM_WORDS];
    let full_w = if region[2] > 0 { region[2] } else { width };
    let full_h = if region[3] > 0 { region[3] } else { height };
    let aspect = (full_w as f32 / full_h as f32) * view.pixel_aspect;
    let tan_half = view.camera[2];
    let plane_area = 4.0 * aspect * tan_half * tan_half;
    let pixel_area = plane_area / (full_w as f32 * full_h as f32);

    // Progressive SPPM shrinking radius: r_i = r_0 * (i + 1)^((alpha - 1) / 2)
    let alpha = config.radius_alpha.clamp(0.1, 1.0);
    let r0 = (scene_data.radius * config.merge_radius_scale.clamp(1.0e-4, 0.25)).max(1.0e-4);
    let shrink = ((iteration + 1) as f32).powf(0.5 * (alpha - 1.0));
    let merge_radius = (r0 * shrink).max(1.0e-5);
    let caustic_radius = (merge_radius * config.caustic_radius_ratio.clamp(0.05, 1.0)).max(1.0e-5);

    let n_light = sizes.light_paths_count as f32;
    let eta_vcm = std::f32::consts::PI * merge_radius * merge_radius * n_light;
    // Power heuristic mis(x) = x^2 (Georgiev 2012 Tech Report)
    let mis_vm_weight_factor = if vm_active && config.enable_vm {
        eta_vcm * eta_vcm
    } else {
        0.0
    };
    let mis_vc_weight_factor = if vm_active && config.enable_vm && eta_vcm > 1.0e-12 {
        1.0 / (eta_vcm * eta_vcm)
    } else {
        0.0
    };

    let flags = u32::from(config.enable_vc)
        | (u32::from(vm_active && config.enable_vm) << 1)
        | (u32::from(config.enable_light_tracing) << 2)
        | (u32::from(config.enable_guiding) << 3)
        | (u32::from(config.enable_spectral) << 4);

    p[0] = sizes.light_paths_count;
    p[1] = sizes.max_light_verts;
    p[2] = iteration;
    p[3] = flags;
    p[4] = scene_data.center[0].to_bits();
    p[5] = scene_data.center[1].to_bits();
    p[6] = scene_data.center[2].to_bits();
    p[7] = scene_data.radius.to_bits();
    p[8] = merge_radius.to_bits();
    p[9] = caustic_radius.to_bits();
    p[10] = eta_vcm.to_bits();
    p[11] = mis_vm_weight_factor.to_bits();
    p[12] = mis_vc_weight_factor.to_bits();
    p[13] = scene_data.p_analytic.to_bits();
    p[14] = scene_data.p_emitter.to_bits();
    p[15] = scene_data.p_bg.to_bits();
    p[16] = scene_data.real_light_count;
    p[17] = VCM_GRID_SIZE as u32;
    p[18] = (1.0 / (2.0 * merge_radius)).to_bits(); // gridInvCell
    p[19] = scene_data.casters_offset;
    p[20] = scene_data.caster_count;
    p[21] = pixel_area.to_bits();
    p[22] = plane_area.to_bits();
    p[23] = (1.0 / n_light).to_bits();
    // 24..31 reserved for Phase 2/3/4 (caustic etaVCM, guiding mix weight, etc.)
    let eta_caustic = std::f32::consts::PI * caustic_radius * caustic_radius * n_light;
    p[24] = eta_caustic.to_bits();
    p[25] = if vm_active && config.enable_vm {
        (eta_caustic * eta_caustic).to_bits()
    } else {
        0u32
    };
    p[26] = if vm_active && config.enable_vm && eta_caustic > 1.0e-12 {
        (1.0 / (eta_caustic * eta_caustic)).to_bits()
    } else {
        0u32
    };

    // 32..43: world-to-camera row-major 3x4 affine matrix
    let w2c = invert_affine(&view.camera[4..16]);
    for (dst, src) in p[32..44].iter_mut().zip(w2c) {
        *dst = src.to_bits();
    }
    p
}
