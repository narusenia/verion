//! Screen-space temporal reprojection and EMA accumulation (M8 item 4, REQ-ACC-005).
//! Reprojects the previous frame along the G-Buffer motion vectors, rejects disocclusions using
//! ObjectId, Depth and Normal consistency, clamps history to the current 3x3 neighbourhood
//! variance to prevent ghosting, and blends with an exponential moving average.

use verion_gpu::{Aovs, LightingAovs};
use verion_scene::LIGHT_SLOTS;

/// User-tunable parameters for temporal reprojection (non-physical; rejected in Reference mode).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TemporalSettings {
    /// Current-frame EMA weight in `(0, 1]` (smaller = smoother, larger = faster response).
    pub alpha: f32,
    /// Maximum relative depth difference accepted during reprojection (e.g. `0.05` = 5%).
    pub depth_threshold: f32,
    /// Minimum dot product between previous and current world normals (e.g. `0.9` ~ 25 deg).
    pub normal_threshold: f32,
    /// 3x3 neighbourhood standard-deviation clamping multiplier (`0.0` disables clamping).
    pub clamp_gamma: f32,
}

impl Default for TemporalSettings {
    fn default() -> Self {
        Self {
            alpha: 0.2,
            depth_threshold: 0.05,
            normal_threshold: 0.9,
            clamp_gamma: 1.5,
        }
    }
}

impl TemporalSettings {
    pub fn validate(&self) -> Result<(), String> {
        if !(self.alpha.is_finite() && self.alpha > 0.0 && self.alpha <= 1.0) {
            return Err("temporal alpha must be in (0, 1]".into());
        }
        if !(self.depth_threshold.is_finite() && self.depth_threshold >= 0.0) {
            return Err("temporal depth_threshold must be 0 or more".into());
        }
        if !(self.normal_threshold.is_finite() && (-1.0..=1.0).contains(&self.normal_threshold)) {
            return Err("temporal normal_threshold must be in [-1, 1]".into());
        }
        if !(self.clamp_gamma.is_finite() && self.clamp_gamma >= 0.0) {
            return Err("temporal clamp_gamma must be 0 or more".into());
        }
        Ok(())
    }
}

struct PrevHistory {
    width: usize,
    height: usize,
    color: Vec<[f32; 3]>,
    normal: Vec<[f32; 3]>,
    depth: Vec<f32>,
    object_id: Vec<u32>,
}

struct PrevLightingHistory {
    width: usize,
    height: usize,
    direct_diffuse: Vec<[f32; 3]>,
    indirect_diffuse: Vec<[f32; 3]>,
    light_u: Vec<[[f32; 3]; LIGHT_SLOTS]>,
    normal: Vec<[f32; 3]>,
    depth: Vec<f32>,
    object_id: Vec<u32>,
}

/// Holds the previous frame's colour (or pre-OIDN lighting planes) and primary-hit G-Buffer for
/// temporal accumulation.
#[derive(Default)]
pub struct TemporalAccumulator {
    prev: Option<PrevHistory>,
    prev_lighting: Option<PrevLightingHistory>,
}

impl TemporalAccumulator {
    pub fn new() -> Self {
        Self {
            prev: None,
            prev_lighting: None,
        }
    }

    pub fn reset(&mut self) {
        self.prev = None;
        self.prev_lighting = None;
    }

    /// Records `color` and its primary-hit G-Buffer as history without blending (useful for
    /// progressive interactive viewers that snapshot the finished frame before moving the camera).
    pub fn record(
        &mut self,
        width: usize,
        height: usize,
        color: &[[f32; 3]],
        normals: &[[f32; 3]],
        aov: &Aovs,
    ) {
        let n = width * height;
        if n == 0
            || color.len() != n
            || normals.len() != n
            || aov.depth.len() != n
            || aov.object_id.len() != n
        {
            self.prev = None;
            return;
        }
        self.prev = Some(PrevHistory {
            width,
            height,
            color: color.to_vec(),
            normal: normals.to_vec(),
            depth: aov.depth.clone(),
            object_id: aov.object_id.clone(),
        });
    }

    /// Blends `beauty` against stored history without overwriting it (returns `true` if blended).
    #[allow(clippy::too_many_arguments)]
    pub fn blend_with_history(
        &self,
        width: usize,
        height: usize,
        beauty: &mut [[f32; 3]],
        normals: &[[f32; 3]],
        aov: &Aovs,
        settings: TemporalSettings,
        denoised: bool,
    ) -> bool {
        let n = width * height;
        if n == 0
            || beauty.len() != n
            || normals.len() != n
            || aov.depth.len() != n
            || aov.object_id.len() != n
            || aov.motion.len() != n
        {
            return false;
        }
        let Some(prev) = self
            .prev
            .as_ref()
            .filter(|p| p.width == width && p.height == height)
        else {
            return false;
        };
        let blended = Self::blend_plane(
            width,
            height,
            beauty,
            &prev.color,
            &prev.normal,
            &prev.depth,
            &prev.object_id,
            normals,
            aov,
            settings,
            denoised,
        );
        beauty.copy_from_slice(&blended);
        true
    }

    /// Reprojects and blends one RGB plane against `prev_color` using the shared G-Buffer
    /// disocclusion checks and log-radiance variance clamping with ghosting-aware adaptive alpha.
    /// When `denoised` is true (post-OIDN input), spatial noise is already removed so the
    /// log-radiance discrepancy guard reacts more tightly to sliding highlights and moving shadows.
    #[allow(clippy::too_many_arguments)]
    fn blend_plane(
        width: usize,
        height: usize,
        cur: &[[f32; 3]],
        prev_color: &[[f32; 3]],
        prev_normal: &[[f32; 3]],
        prev_depth: &[f32],
        prev_object_id: &[u32],
        normals: &[[f32; 3]],
        aov: &Aovs,
        settings: TemporalSettings,
        denoised: bool,
    ) -> Vec<[f32; 3]> {
        let n = width * height;
        let mut out = cur.to_vec();
        let process_row = |y: usize, row_out: &mut [[f32; 3]]| {
            for (x, dst) in row_out.iter_mut().enumerate() {
                let i = y * width + x;
                let c = cur[i];
                let mv = aov.motion[i];
                let px = x as f32 + mv[0];
                let py = y as f32 + mv[1];
                if px < -0.5 || py < -0.5 || px > (width as f32 - 0.5) || py > (height as f32 - 0.5)
                {
                    *dst = c;
                    continue;
                }
                let id = aov.object_id[i];
                let depth = aov.depth[i];
                let norm = normals[i];

                let x0 = px.floor() as isize;
                let y0 = py.floor() as isize;
                let fx = px - x0 as f32;
                let fy = py - y0 as f32;
                let weights = [
                    (x0, y0, (1.0 - fx) * (1.0 - fy)),
                    (x0 + 1, y0, fx * (1.0 - fy)),
                    (x0, y0 + 1, (1.0 - fx) * fy),
                    (x0 + 1, y0 + 1, fx * fy),
                ];
                let mut hist = [0.0f32; 3];
                let mut wsum = 0.0f32;
                for (sx, sy, w) in weights {
                    if sx < 0 || sy < 0 || sx >= width as isize || sy >= height as isize {
                        continue;
                    }
                    let j = sy as usize * width + sx as usize;
                    if prev_object_id[j] != id {
                        continue;
                    }
                    if id != 0 {
                        let d_diff = (prev_depth[j] - depth).abs();
                        if d_diff > settings.depth_threshold * depth.max(0.01) {
                            continue;
                        }
                        let pn = prev_normal[j];
                        let ndot = pn[0] * norm[0] + pn[1] * norm[1] + pn[2] * norm[2];
                        if ndot < settings.normal_threshold {
                            continue;
                        }
                    }
                    let pc = prev_color[j];
                    hist[0] += w * pc[0];
                    hist[1] += w * pc[1];
                    hist[2] += w * pc[2];
                    wsum += w;
                }

                if wsum <= 1e-5 {
                    *dst = c;
                    continue;
                }
                let mut h = [hist[0] / wsum, hist[1] / wsum, hist[2] / wsum];
                let mut a = settings.alpha;

                if settings.clamp_gamma > 0.0 {
                    // Per-channel log-radiance `ln(1 + x)` is strictly monotonic, preserves
                    // relative HDR contrast (unlike Reinhard `x/(1+x)` which squashes bright
                    // specular jumps), and can never diverge on saturated edges.
                    let compress = |v: [f32; 3]| -> [f32; 3] {
                        [
                            v[0].max(0.0).ln_1p(),
                            v[1].max(0.0).ln_1p(),
                            v[2].max(0.0).ln_1p(),
                        ]
                    };
                    let decompress = |v: [f32; 3]| -> [f32; 3] {
                        [
                            v[0].clamp(0.0, 20.0).exp_m1(),
                            v[1].clamp(0.0, 20.0).exp_m1(),
                            v[2].clamp(0.0, 20.0).exp_m1(),
                        ]
                    };
                    let mut m1 = [0.0f32; 3];
                    let mut m2 = [0.0f32; 3];
                    let mut lo = [f32::MAX; 3];
                    let mut hi = [f32::MIN; 3];
                    let mut cnt = 0.0f32;
                    let y_lo = y.saturating_sub(1);
                    let y_hi = (y + 1).min(height - 1);
                    let x_lo = x.saturating_sub(1);
                    let x_hi = (x + 1).min(width - 1);
                    for ny in y_lo..=y_hi {
                        for nx in x_lo..=x_hi {
                            let k = ny * width + nx;
                            if aov.object_id[k] != id {
                                continue;
                            }
                            let v = compress(cur[k]);
                            for ch in 0..3 {
                                m1[ch] += v[ch];
                                m2[ch] += v[ch] * v[ch];
                                lo[ch] = lo[ch].min(v[ch]);
                                hi[ch] = hi[ch].max(v[ch]);
                            }
                            cnt += 1.0;
                        }
                    }
                    if cnt > 0.0 {
                        let hc_raw = compress(h);
                        let cur_c = compress(c);
                        let mut hc = hc_raw;
                        let mut max_clamp = 0.0f32;
                        let mut max_diff = 0.0f32;
                        for ch in 0..3 {
                            let mean = m1[ch] / cnt;
                            let var = (m2[ch] / cnt - mean * mean).max(0.0);
                            let sd = var.sqrt() * settings.clamp_gamma;
                            let c_lo = (mean - sd).max(lo[ch]);
                            let c_hi = (mean + sd).min(hi[ch]).max(c_lo);
                            hc[ch] = hc_raw[ch].clamp(c_lo, c_hi);
                            max_clamp = max_clamp.max((hc_raw[ch] - hc[ch]).abs());
                            max_diff = max_diff.max((hc[ch] - cur_c[ch]).abs());
                        }
                        // Adaptive alpha fallback in log-radiance space: react to both
                        // neighbourhood clamping (moving shadows/lights) and large per-pixel
                        // log-radiance jumps (sliding HDR specular highlights whose reflection
                        // motion does not follow surface motion vectors).
                        let diff_scale = if denoised { 0.25 } else { 0.55 };
                        let diff_boost = (max_diff / diff_scale).powi(2);
                        let boost = (max_clamp * 3.0).max(diff_boost).clamp(0.0, 1.0);
                        a = (a + (1.0 - a) * boost).clamp(a, 1.0);
                        h = decompress(hc);
                    }
                }

                *dst = [
                    h[0] * (1.0 - a) + c[0] * a,
                    h[1] * (1.0 - a) + c[1] * a,
                    h[2] * (1.0 - a) + c[2] * a,
                ];
            }
        };

        if n >= 16_384 {
            let workers = std::thread::available_parallelism()
                .map(|c| c.get())
                .unwrap_or(1)
                .min(16);
            let rows_per = height.div_ceil(workers);
            std::thread::scope(|s| {
                for (ci, chunk) in out.chunks_mut(rows_per * width).enumerate() {
                    let y_start = ci * rows_per;
                    s.spawn(move || {
                        for (dy, row) in chunk.chunks_mut(width).enumerate() {
                            process_row(y_start + dy, row);
                        }
                    });
                }
            });
        } else {
            for (y, row) in out.chunks_mut(width).enumerate() {
                process_row(y, row);
            }
        }
        out
    }

    /// Reprojects stored history into `beauty` in place, then records the blended frame as the
    /// next frame's history.
    pub fn apply(
        &mut self,
        width: usize,
        height: usize,
        beauty: &mut [[f32; 3]],
        normals: &[[f32; 3]],
        aov: &Aovs,
        settings: TemporalSettings,
    ) {
        self.apply_inner(width, height, beauty, normals, aov, settings, false);
    }

    /// Post-OIDN temporal stabilization for denoised `beauty` (M8 item 6).
    pub fn apply_denoised(
        &mut self,
        width: usize,
        height: usize,
        beauty: &mut [[f32; 3]],
        normals: &[[f32; 3]],
        aov: &Aovs,
        settings: TemporalSettings,
    ) {
        self.apply_inner(width, height, beauty, normals, aov, settings, true);
    }

    #[allow(clippy::too_many_arguments)]
    fn apply_inner(
        &mut self,
        width: usize,
        height: usize,
        beauty: &mut [[f32; 3]],
        normals: &[[f32; 3]],
        aov: &Aovs,
        settings: TemporalSettings,
        denoised: bool,
    ) {
        let n = width * height;
        if n == 0
            || beauty.len() != n
            || normals.len() != n
            || aov.depth.len() != n
            || aov.object_id.len() != n
            || aov.motion.len() != n
        {
            self.reset();
            return;
        }

        let out = if let Some(prev) = self
            .prev
            .as_ref()
            .filter(|p| p.width == width && p.height == height)
        {
            let blended = Self::blend_plane(
                width,
                height,
                beauty,
                &prev.color,
                &prev.normal,
                &prev.depth,
                &prev.object_id,
                normals,
                aov,
                settings,
                denoised,
            );
            beauty.copy_from_slice(&blended);
            blended
        } else {
            beauty.to_vec()
        };

        self.prev = Some(PrevHistory {
            width,
            height,
            color: out,
            normal: normals.to_vec(),
            depth: aov.depth.clone(),
            object_id: aov.object_id.clone(),
        });
    }

    /// Temporal stabilization for stylized `LightingAovs` (M8 item 6): reprojects and blends
    /// diffuse radiance planes (`direct_diffuse`, `indirect_diffuse`, `light_u`) *before*
    /// Stylization so Toon bands and outlines are cut from temporally stabilized lighting without
    /// smearing sharp speculars, Toon edges, or outlines.
    #[allow(clippy::too_many_arguments)]
    pub fn apply_lighting(
        &mut self,
        width: usize,
        height: usize,
        lighting: &mut LightingAovs,
        normals: &[[f32; 3]],
        aov: &Aovs,
        settings: TemporalSettings,
        denoised: bool,
    ) {
        let n = width * height;
        if n == 0
            || lighting.direct_diffuse.len() != n
            || normals.len() != n
            || aov.depth.len() != n
            || aov.object_id.len() != n
            || aov.motion.len() != n
        {
            self.prev_lighting = None;
            return;
        }

        if let Some(prev) = self
            .prev_lighting
            .as_ref()
            .filter(|p| p.width == width && p.height == height)
        {
            lighting.direct_diffuse = Self::blend_plane(
                width,
                height,
                &lighting.direct_diffuse,
                &prev.direct_diffuse,
                &prev.normal,
                &prev.depth,
                &prev.object_id,
                normals,
                aov,
                settings,
                denoised,
            );
            lighting.indirect_diffuse = Self::blend_plane(
                width,
                height,
                &lighting.indirect_diffuse,
                &prev.indirect_diffuse,
                &prev.normal,
                &prev.depth,
                &prev.object_id,
                normals,
                aov,
                settings,
                denoised,
            );
            for slot in 0..LIGHT_SLOTS {
                let cur_slot: Vec<[f32; 3]> = lighting.light_u.iter().map(|s| s[slot]).collect();
                if cur_slot.iter().all(|c| *c == [0.0; 3]) {
                    continue;
                }
                let prev_slot: Vec<[f32; 3]> = prev.light_u.iter().map(|s| s[slot]).collect();
                let blended = Self::blend_plane(
                    width,
                    height,
                    &cur_slot,
                    &prev_slot,
                    &prev.normal,
                    &prev.depth,
                    &prev.object_id,
                    normals,
                    aov,
                    settings,
                    denoised,
                );
                for (dst, val) in lighting.light_u.iter_mut().zip(blended) {
                    dst[slot] = val;
                }
            }
        }

        self.prev_lighting = Some(PrevLightingHistory {
            width,
            height,
            direct_diffuse: lighting.direct_diffuse.clone(),
            indirect_diffuse: lighting.indirect_diffuse.clone(),
            light_u: lighting.light_u.clone(),
            normal: normals.to_vec(),
            depth: aov.depth.clone(),
            object_id: aov.object_id.clone(),
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn flat_aov(n: usize, id: u32, depth: f32, motion: [f32; 2]) -> Aovs {
        Aovs {
            albedo: vec![[1.0; 3]; n],
            depth: vec![depth; n],
            object_id: vec![id; n],
            material_id: vec![id; n],
            coverage: vec![1.0; n],
            motion: vec![motion; n],
            uv: vec![[0.0; 2]; n],
            face_sdf: vec![-1.0; n],
            tangent: vec![[0.0; 3]; n],
        }
    }

    #[test]
    fn reprojects_along_motion_and_rejects_disocclusion() {
        let mut acc = TemporalAccumulator::new();
        let settings = TemporalSettings {
            alpha: 0.25,
            clamp_gamma: 0.0,
            ..TemporalSettings::default()
        };
        let normals = vec![[0.0, 0.0, 1.0]; 16];

        // Frame 0: pixel (1, 1) has value 1.0, others 0.0
        let mut f0 = vec![[0.0; 3]; 16];
        f0[4 + 1] = [1.0, 1.0, 1.0];
        acc.apply(
            4,
            4,
            &mut f0,
            &normals,
            &flat_aov(16, 1, 2.0, [0.0, 0.0]),
            settings,
        );

        // Frame 1: object moved (+1, 0) -> motion is (-1, 0), so pixel (2, 1) looks up (1, 1)
        let mut f1 = vec![[0.0; 3]; 16];
        acc.apply(
            4,
            4,
            &mut f1,
            &normals,
            &flat_aov(16, 1, 2.0, [-1.0, 0.0]),
            settings,
        );
        assert!((f1[4 + 2][0] - 0.75).abs() < 1e-5, "{:?}", f1[4 + 2]);

        // Frame 2: different object id -> history rejected
        let mut f2 = vec![[0.2; 3]; 16];
        acc.apply(
            4,
            4,
            &mut f2,
            &normals,
            &flat_aov(16, 2, 2.0, [0.0, 0.0]),
            settings,
        );
        assert!((f2[4 + 2][0] - 0.2).abs() < 1e-5, "{:?}", f2[4 + 2]);
    }

    #[test]
    fn log_radiance_clamp_never_diverges_on_saturated_hdr_or_sliding_specular() {
        let mut acc = TemporalAccumulator::new();
        let settings = TemporalSettings::default();
        let normals = vec![[0.0, 0.0, 1.0]; 9];
        let aov = flat_aov(9, 1, 2.0, [0.0, 0.0]);

        // Frame 0: saturated pure-blue HDR edge + moderate value at center.
        let mut f0 = vec![[0.0, 0.0, 20.0]; 9];
        f0[4] = [10.0, 10.0, 10.0];
        acc.apply_denoised(3, 3, &mut f0, &normals, &aov, settings);

        // Frame 1: sharp sliding specular highlight jumps from 10 -> 48 at center, with dark blue edge.
        let mut f1 = vec![[0.0, 0.0, 20.0]; 9];
        f1[4] = [48.0, 48.0, 48.0];
        acc.apply_denoised(3, 3, &mut f1, &normals, &aov, settings);

        for px in &f1 {
            for &c in px {
                assert!(
                    c.is_finite() && (0.0..=50.0).contains(&c),
                    "diverged: {px:?}"
                );
            }
        }
        // Adaptive log-radiance fallback must prevent massive lag on a 10 -> 48 specular jump.
        assert!(
            f1[4][0] > 45.0,
            "sliding HDR specular lagged too much: {:?}",
            f1[4]
        );
    }

    #[test]
    fn apply_lighting_blends_diffuse_without_touching_specular() {
        let mut acc = TemporalAccumulator::new();
        let settings = TemporalSettings {
            alpha: 0.25,
            clamp_gamma: 0.0,
            ..TemporalSettings::default()
        };
        let normals = vec![[0.0, 0.0, 1.0]; 16];
        let mut l0 = LightingAovs {
            direct_diffuse: vec![[0.0; 3]; 16],
            indirect_diffuse: vec![[0.0; 3]; 16],
            specular: vec![[50.0; 3]; 16],
            transmission: vec![[0.0; 3]; 16],
            emission: vec![[0.0; 3]; 16],
            visibility: vec![1.0; 16],
            light_u: vec![[[0.0; 3]; LIGHT_SLOTS]; 16],
            light_response: vec![[0.0; LIGHT_SLOTS]; 16],
            light_s: vec![[[0.0; 3]; LIGHT_SLOTS]; 16],
            light_dir: vec![[[0.0; 3]; LIGHT_SLOTS]; 16],
            light_lit: vec![[0.0; LIGHT_SLOTS]; 16],
            light_groups: std::array::from_fn(|_| vec![[0.0; 3]; 16]),
        };
        l0.direct_diffuse[5] = [1.0, 1.0, 1.0];
        acc.apply_lighting(
            4,
            4,
            &mut l0,
            &normals,
            &flat_aov(16, 1, 2.0, [0.0, 0.0]),
            settings,
            true,
        );

        let mut l1 = l0.clone();
        l1.direct_diffuse = vec![[0.0; 3]; 16];
        l1.specular = vec![[2.0; 3]; 16];
        acc.apply_lighting(
            4,
            4,
            &mut l1,
            &normals,
            &flat_aov(16, 1, 2.0, [-1.0, 0.0]),
            settings,
            true,
        );
        // Diffuse reprojects along motion (-1, 0) from (1, 1) -> (2, 1).
        assert!(
            (l1.direct_diffuse[6][0] - 0.75).abs() < 1e-5,
            "{:?}",
            l1.direct_diffuse[6]
        );
        // Specular must remain untouched.
        assert_eq!(l1.specular[6], [2.0; 3]);
    }
}
