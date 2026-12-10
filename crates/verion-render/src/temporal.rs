//! Screen-space temporal reprojection and EMA accumulation (M8 item 4, REQ-ACC-005).
//! Reprojects the previous frame along the G-Buffer motion vectors, rejects disocclusions using
//! ObjectId, Depth and Normal consistency, clamps history to the current 3x3 neighbourhood
//! variance to prevent ghosting, and blends with an exponential moving average.

use verion_gpu::Aovs;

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

/// Holds the previous frame's colour and primary-hit G-Buffer for temporal accumulation.
#[derive(Default)]
pub struct TemporalAccumulator {
    prev: Option<PrevHistory>,
}

impl TemporalAccumulator {
    pub fn new() -> Self {
        Self { prev: None }
    }

    pub fn reset(&mut self) {
        self.prev = None;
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

        let mut out = beauty.to_vec();
        if let Some(prev) = self
            .prev
            .as_ref()
            .filter(|p| p.width == width && p.height == height)
        {
            let cur: &[[f32; 3]] = beauty;
            let process_row = |y: usize, row_out: &mut [[f32; 3]]| {
                for (x, dst) in row_out.iter_mut().enumerate() {
                    let i = y * width + x;
                    let c = cur[i];
                    let mv = aov.motion[i];
                    let px = x as f32 + mv[0];
                    let py = y as f32 + mv[1];
                    if px < -0.5
                        || py < -0.5
                        || px > (width as f32 - 0.5)
                        || py > (height as f32 - 0.5)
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
                        if prev.object_id[j] != id {
                            continue;
                        }
                        if id != 0 {
                            let d_diff = (prev.depth[j] - depth).abs();
                            if d_diff > settings.depth_threshold * depth.max(0.01) {
                                continue;
                            }
                            let pn = prev.normal[j];
                            let ndot = pn[0] * norm[0] + pn[1] * norm[1] + pn[2] * norm[2];
                            if ndot < settings.normal_threshold {
                                continue;
                            }
                        }
                        let pc = prev.color[j];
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

                    if settings.clamp_gamma > 0.0 {
                        // Reinhard-compressed neighbourhood variance clipping prevents HDR specular
                        // highlights from inflating variance and leaving ghost trails.
                        let compress = |v: [f32; 3]| -> [f32; 3] {
                            let l = (0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]).max(0.0);
                            let s = 1.0 / (1.0 + l);
                            [v[0] * s, v[1] * s, v[2] * s]
                        };
                        let decompress = |v: [f32; 3]| -> [f32; 3] {
                            let l =
                                (0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]).clamp(0.0, 0.999);
                            let s = 1.0 / (1.0 - l);
                            [v[0] * s, v[1] * s, v[2] * s]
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
                            let mut hc = compress(h);
                            for ch in 0..3 {
                                let mean = m1[ch] / cnt;
                                let var = (m2[ch] / cnt - mean * mean).max(0.0);
                                let sd = var.sqrt() * settings.clamp_gamma;
                                let c_lo = (mean - sd).max(lo[ch]);
                                let c_hi = (mean + sd).min(hi[ch]).max(c_lo);
                                hc[ch] = hc[ch].clamp(c_lo, c_hi);
                            }
                            h = decompress(hc);
                        }
                    }

                    let a = settings.alpha;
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
            beauty.copy_from_slice(&out);
        }

        self.prev = Some(PrevHistory {
            width,
            height,
            color: out,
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
}
