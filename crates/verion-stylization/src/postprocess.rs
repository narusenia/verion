//! PostProcess passes (REQ-STY-011): screen-space passes that run after the per-pixel
//! `stylize` and read neighboring pixels. Non-physical; Reference mode never calls them.

use verion_scene::{Image, Material, StylizationLayer};

/// Primary-hit AOVs a post pass reads. Every slice has `width * height` entries, row-major from
/// the top-left, and a miss is zero in every field (see the renderer's `Aovs`).
#[derive(Clone, Copy, Debug)]
pub struct PostFrame<'a> {
    pub width: usize,
    /// Distance along the camera's forward axis.
    pub depth: &'a [f32],
    /// World-space unit normals.
    pub normal: &'a [[f32; 3]],
    /// Instance index plus one.
    pub object_id: &'a [u32],
    /// Material index plus one; 0 is the background.
    pub material_id: &'a [u32],
    /// Sub-pixel silhouette coverage in `0..=1` (`&[]` when unused, treated as 1.0).
    pub coverage: &'a [f32],
    /// Primary-hit UVs for outline width masks (`&[]` when unused).
    pub uv: &'a [[f32; 2]],
    /// Scene images for `OutlineStyle::width_mask` (`&[]` when unused).
    pub images: &'a [Image],
}

/// Draws each material's `OutlineStyle` (REQ-STY-009, M8 item 10) over `beauty`, with the opacity
/// `HybridSurface::outline`. Supports temporal anti-aliasing (`smoothness` ramps on depth, normal,
/// radial distance and sub-pixel `coverage`), perspective `distance_fade` with sub-pixel opacity
/// thinning, and per-UV `width_mask` textures. The line lands on the nearer object and never
/// touches the background.
pub fn outline(materials: &[Material], f: &PostFrame, beauty: &mut [[f32; 3]]) {
    let n = f.material_id.len();
    if n == 0 {
        return;
    }
    let height = n / f.width;
    let mat_styles: Vec<Option<(f32, &verion_scene::OutlineStyle)>> = materials
        .iter()
        .map(|m| {
            let opacity = m.stylization.iter().find_map(|l| match l {
                StylizationLayer::HybridSurface(h) => Some(h.outline),
                _ => None,
            })?;
            if opacity <= 0.0 {
                return None;
            }
            let style = m.stylization.iter().find_map(|l| match l {
                StylizationLayer::OutlineStyle(o) => Some(o),
                _ => None,
            })?;
            Some((opacity, style))
        })
        .collect();
    if mat_styles.iter().all(Option::is_none) {
        return;
    }
    let eval = |i: usize, px: [f32; 3]| -> [f32; 3] {
        let id = f.material_id[i];
        if id == 0 {
            return px;
        }
        let Some((opacity, style)) = mat_styles[id as usize - 1] else {
            return px;
        };
        let my_depth = f.depth[i];
        let mut eff_w = style.width;
        if style.distance_fade > 0.0 && my_depth > 0.0 {
            eff_w *= (style.distance_fade / my_depth).clamp(0.0, 1.0);
        }
        if let Some(mask_id) = style.width_mask
            && let Some(img) = f.images.get(mask_id.index())
        {
            let uv = f.uv.get(i).copied().unwrap_or([0.0; 2]);
            let u = uv[0] - uv[0].floor();
            let v = uv[1] - uv[1].floor();
            eff_w *= super::bilinear(img, u, v)[0].clamp(0.0, 1.0);
        }
        if eff_w <= 1.0e-4 {
            return px;
        }
        let width_alpha = eff_w.clamp(0.0, 1.0);
        let search_w = eff_w.max(1.0);
        let search_w2 = search_w * search_w;
        let sm = style.smoothness;
        let max_d = search_w + sm;
        let max_d2 = max_d * max_d;
        let r = max_d.ceil() as i32;
        let min_cos = style.crease_angle.to_radians().cos();
        let (x, y) = ((i % f.width) as i32, (i / f.width) as i32);

        let mut edge_alpha = 0.0f32;
        if sm > 0.0
            && let Some(&cov) = f.coverage.get(i)
            && cov > 0.0
            && cov < 1.0
        {
            edge_alpha = ((1.0 - cov) * 2.0).clamp(0.0, 1.0);
        }

        'scan: for dy in -r..=r {
            let ny = y + dy;
            if ny < 0 || (ny as usize) >= height {
                continue;
            }
            for dx in -r..=r {
                if (dx, dy) == (0, 0) {
                    continue;
                }
                let d2 = (dx * dx + dy * dy) as f32;
                if d2 > max_d2 {
                    continue;
                }
                let nx = x + dx;
                if nx < 0 || (nx as usize) >= f.width {
                    continue;
                }
                let w_rad = if d2 <= search_w2 {
                    1.0
                } else if sm > 0.0 {
                    let w = ((max_d - d2.sqrt()) / sm).clamp(0.0, 1.0);
                    if w <= 0.0 {
                        continue;
                    }
                    w
                } else {
                    continue;
                };
                let j = ny as usize * f.width + nx as usize;
                let n_mat = f.material_id[j];
                let e = if n_mat == 0 {
                    w_rad
                } else {
                    let rel = (f.depth[j] - my_depth) / my_depth.max(1.0e-6);
                    let e_depth = if sm > 0.0 {
                        let band = (style.depth_threshold * sm).max(1.0e-4);
                        super::smoothstep(style.depth_threshold, style.depth_threshold + band, rel)
                    } else {
                        (rel > style.depth_threshold) as u8 as f32
                    };
                    let e_mat = if style.material_boundary && n_mat != id && e_depth < 1.0 {
                        let n_has_outline = mat_styles
                            .get(n_mat as usize - 1)
                            .and_then(|o| *o)
                            .is_some();
                        if rel > 0.005 || (rel.abs() <= 0.005 && (id > n_mat || !n_has_outline)) {
                            1.0
                        } else {
                            0.0
                        }
                    } else {
                        0.0
                    };
                    let e_max = e_depth.max(e_mat);
                    let e_crease = if e_max < 1.0 && f.object_id[j] == f.object_id[i] {
                        let cos = (0..3).map(|c| f.normal[i][c] * f.normal[j][c]).sum::<f32>();
                        if sm > 0.0 {
                            let band = 0.15 * sm;
                            super::smoothstep(min_cos, min_cos - band, cos)
                        } else {
                            (cos < min_cos) as u8 as f32
                        }
                    } else {
                        0.0
                    };
                    e_max.max(e_crease) * w_rad
                };
                edge_alpha = edge_alpha.max(e);
                if edge_alpha >= 1.0 {
                    break 'scan;
                }
            }
        }
        let alpha = (opacity * width_alpha * edge_alpha).clamp(0.0, 1.0);
        if alpha > 0.0 {
            std::array::from_fn(|c| px[c] + (style.color[c] - px[c]) * alpha)
        } else {
            px
        }
    };
    let workers = if n >= 4096 {
        std::thread::available_parallelism()
            .map(|c| c.get())
            .unwrap_or(1)
            .min(16)
    } else {
        1
    };
    if workers <= 1 {
        for (i, px) in beauty.iter_mut().enumerate() {
            *px = eval(i, *px);
        }
    } else {
        let chunk = n.div_ceil(workers);
        std::thread::scope(|s| {
            for (ci, slice) in beauty.chunks_mut(chunk).enumerate() {
                let base = ci * chunk;
                s.spawn(move || {
                    for (off, px) in slice.iter_mut().enumerate() {
                        *px = eval(base + off, *px);
                    }
                });
            }
        });
    }
}

/// Whole-image color grade (REQ-STY-011): gain in stops, saturation and white balance. The
/// default changes nothing.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ColorGrade {
    /// Gain in stops: the image is multiplied by `2^exposure`.
    pub exposure: f32,
    /// Multiplier on the distance from the luminance; 0 is grey, 1 keeps the color.
    pub saturation: f32,
    /// Per-channel multiplier (a warm shift raises red and lowers blue).
    pub white_balance: [f32; 3],
    /// Additive bloom strength (`0.0` disables bloom; M8 item 12, non-physical).
    pub bloom_intensity: f32,
    /// Luminance threshold for soft-knee bloom extraction (default `1.0`).
    pub bloom_threshold: f32,
    /// Bloom blur radius in pixels (`0.5..=16.0`, default `4.0`).
    pub bloom_radius: f32,
    /// Radial RGB channel shift in pixels at screen corners (`0.0` disables; non-physical).
    pub chromatic_aberration: f32,
    /// Mid-gray pivot contrast (`1.0` = neutral; `< 1.0` softer, `> 1.0` punchier).
    pub contrast: f32,
    /// Optical corner darkening strength (`0.0..=1.0`, `0.0` disables).
    pub vignette_intensity: f32,
    /// Vignette falloff softness (`0.1..=1.0`, default `0.5`).
    pub vignette_smoothness: f32,
    /// Photographic midtone-weighted film grain strength (`0.0..=0.5`, `0.0` disables).
    pub grain_intensity: f32,
    /// Contrast-adaptive unsharp sharpening (`0.0..=1.0`, `0.0` disables).
    pub sharpen: f32,
}

impl Default for ColorGrade {
    fn default() -> Self {
        Self {
            exposure: 0.0,
            saturation: 1.0,
            white_balance: [1.0; 3],
            bloom_intensity: 0.0,
            bloom_threshold: 1.0,
            bloom_radius: 4.0,
            chromatic_aberration: 0.0,
            contrast: 1.0,
            vignette_intensity: 0.0,
            vignette_smoothness: 0.5,
            grain_intensity: 0.0,
            sharpen: 0.0,
        }
    }
}

impl ColorGrade {
    pub fn is_identity(&self) -> bool {
        self.exposure == 0.0
            && self.saturation == 1.0
            && self.white_balance == [1.0; 3]
            && self.bloom_intensity == 0.0
            && self.chromatic_aberration == 0.0
            && self.contrast == 1.0
            && self.vignette_intensity == 0.0
            && self.grain_intensity == 0.0
            && self.sharpen == 0.0
    }

    pub fn validate(&self) -> Result<(), String> {
        if !self.exposure.is_finite() {
            return Err("exposure must be finite".into());
        }
        if !(self.saturation.is_finite() && self.saturation >= 0.0) {
            return Err("saturation must be 0 or more".into());
        }
        if !self
            .white_balance
            .iter()
            .all(|w| w.is_finite() && *w >= 0.0)
        {
            return Err("white balance must be 0 or more per channel".into());
        }
        if !(self.bloom_intensity.is_finite() && self.bloom_intensity >= 0.0) {
            return Err("bloom_intensity must be 0 or more".into());
        }
        if !(self.bloom_threshold.is_finite() && self.bloom_threshold >= 0.0) {
            return Err("bloom_threshold must be 0 or more".into());
        }
        if !(self.bloom_radius.is_finite() && (0.5..=16.0).contains(&self.bloom_radius)) {
            return Err("bloom_radius must be in [0.5, 16.0]".into());
        }
        if !(self.chromatic_aberration.is_finite() && self.chromatic_aberration >= 0.0) {
            return Err("chromatic_aberration must be 0 or more".into());
        }
        if !(self.contrast.is_finite() && (0.1..=4.0).contains(&self.contrast)) {
            return Err("contrast must be in [0.1, 4.0]".into());
        }
        if !(self.vignette_intensity.is_finite() && (0.0..=1.0).contains(&self.vignette_intensity))
        {
            return Err("vignette_intensity must be in [0.0, 1.0]".into());
        }
        if !(self.vignette_smoothness.is_finite()
            && (0.05..=1.0).contains(&self.vignette_smoothness))
        {
            return Err("vignette_smoothness must be in [0.05, 1.0]".into());
        }
        if !(self.grain_intensity.is_finite() && (0.0..=0.5).contains(&self.grain_intensity)) {
            return Err("grain_intensity must be in [0.0, 0.5]".into());
        }
        if !(self.sharpen.is_finite() && (0.0..=1.0).contains(&self.sharpen)) {
            return Err("sharpen must be in [0.0, 1.0]".into());
        }
        Ok(())
    }
}

fn sample_bilinear(src: &[[f32; 3]], width: usize, height: usize, x: f32, y: f32) -> [f32; 3] {
    let cx = x.clamp(0.0, (width - 1) as f32);
    let cy = y.clamp(0.0, (height - 1) as f32);
    let x0 = cx.floor() as usize;
    let y0 = cy.floor() as usize;
    let x1 = (x0 + 1).min(width - 1);
    let y1 = (y0 + 1).min(height - 1);
    let fx = cx - x0 as f32;
    let fy = cy - y0 as f32;
    let c00 = src[y0 * width + x0];
    let c10 = src[y0 * width + x1];
    let c01 = src[y1 * width + x0];
    let c11 = src[y1 * width + x1];
    std::array::from_fn(|k| {
        let a = c00[k] + (c10[k] - c00[k]) * fx;
        let b = c01[k] + (c11[k] - c01[k]) * fx;
        a + (b - a) * fy
    })
}

fn soft_knee_bright(c: [f32; 3], threshold: f32) -> [f32; 3] {
    let l = super::lum(c).max(0.0);
    let knee = (threshold * 0.5).max(1e-4);
    let soft = (l - threshold + knee).clamp(0.0, 2.0 * knee);
    let soft = (soft * soft) / (4.0 * knee);
    let contrib = (soft.max(l - threshold) / l.max(1e-5)).max(0.0);
    [c[0] * contrib, c[1] * contrib, c[2] * contrib]
}

/// Applies screen-space chromatic aberration, soft-knee Gaussian bloom, and contrast-adaptive
/// sharpening (non-physical). Mirrors `shaders/postprocess.slang`.
pub fn post_effects(width: usize, beauty: &mut [[f32; 3]], grade: &ColorGrade) {
    if width == 0
        || beauty.is_empty()
        || (grade.bloom_intensity <= 0.0
            && grade.chromatic_aberration <= 0.0
            && grade.sharpen <= 0.0)
    {
        return;
    }
    let height = beauty.len() / width;
    if height == 0 {
        return;
    }
    let src = beauty.to_vec();
    let r = if grade.bloom_intensity > 0.0 {
        grade.bloom_radius.ceil().clamp(1.0, 16.0) as usize
    } else {
        0
    };
    let sigma = (grade.bloom_radius * 0.5).max(0.5);
    let inv_2sig2 = 0.5 / (sigma * sigma);

    // Precompute 1D Gaussian kernel weights and separable horizontal bright-extract pass.
    // Because the 2D Gaussian weight factors cleanly into w(dx) * w(dy) and every row shares the
    // same horizontal border normalization, this matches the full 2D kernel identically in O(R).
    let weights: Vec<f32> = if grade.bloom_intensity > 0.0 {
        (0..=r)
            .map(|d| (-((d * d) as f32) * inv_2sig2).exp())
            .collect()
    } else {
        Vec::new()
    };
    let bloom_h: Vec<[f32; 3]> = if grade.bloom_intensity > 0.0 {
        let bright: Vec<[f32; 3]> = src
            .iter()
            .map(|&c| soft_knee_bright(c, grade.bloom_threshold))
            .collect();
        let mut hbuf = vec![[0.0f32; 3]; beauty.len()];
        let eval_h_row = |y: usize, dst_row: &mut [[f32; 3]]| {
            let row = &bright[y * width..(y + 1) * width];
            for (x, dst) in dst_row.iter_mut().enumerate() {
                let x0 = x.saturating_sub(r);
                let x1 = (x + r).min(width - 1);
                let mut sum = [0.0f32; 3];
                let mut wsum = 0.0f32;
                for (sx, b) in row[x0..=x1].iter().enumerate() {
                    let w = weights[x.abs_diff(x0 + sx)];
                    sum[0] += w * b[0];
                    sum[1] += w * b[1];
                    sum[2] += w * b[2];
                    wsum += w;
                }
                if wsum > 0.0 {
                    let inv = 1.0 / wsum;
                    *dst = [sum[0] * inv, sum[1] * inv, sum[2] * inv];
                }
            }
        };
        if beauty.len() >= 4096 {
            let workers = std::thread::available_parallelism()
                .map(|c| c.get())
                .unwrap_or(1)
                .min(16);
            let rows_per = height.div_ceil(workers);
            std::thread::scope(|s| {
                for (ci, chunk) in hbuf.chunks_mut(rows_per * width).enumerate() {
                    let y0 = ci * rows_per;
                    s.spawn(move || {
                        for (dy, row) in chunk.chunks_mut(width).enumerate() {
                            eval_h_row(y0 + dy, row);
                        }
                    });
                }
            });
        } else {
            for (y, row) in hbuf.chunks_mut(width).enumerate() {
                eval_h_row(y, row);
            }
        }
        hbuf
    } else {
        Vec::new()
    };

    let eval_row = |y: usize, row: &mut [[f32; 3]]| {
        let ny = (y as f32 + 0.5) / height as f32 * 2.0 - 1.0;
        let y0 = y.saturating_sub(r);
        let y1 = (y + r).min(height - 1);
        for (x, dst) in row.iter_mut().enumerate() {
            let mut col = if grade.chromatic_aberration > 0.0 {
                let nx = (x as f32 + 0.5) / width as f32 * 2.0 - 1.0;
                let sx = nx * grade.chromatic_aberration;
                let sy = ny * grade.chromatic_aberration;
                let cr = sample_bilinear(&src, width, height, x as f32 + sx, y as f32 + sy)[0];
                let cg = src[y * width + x][1];
                let cb = sample_bilinear(&src, width, height, x as f32 - sx, y as f32 - sy)[2];
                [cr, cg, cb]
            } else {
                src[y * width + x]
            };

            if grade.sharpen > 0.0 {
                let xm = x.saturating_sub(1);
                let xp = (x + 1).min(width - 1);
                let ym = y.saturating_sub(1);
                let yp = (y + 1).min(height - 1);
                let c_l = src[y * width + xm];
                let c_r = src[y * width + xp];
                let c_u = src[ym * width + x];
                let c_d = src[yp * width + x];
                let c_0 = src[y * width + x];
                for ch in 0..3 {
                    let avg = 0.25 * (c_l[ch] + c_r[ch] + c_u[ch] + c_d[ch]);
                    let lo = c_0[ch].min(c_l[ch]).min(c_r[ch]).min(c_u[ch]).min(c_d[ch]);
                    let hi = c_0[ch].max(c_l[ch]).max(c_r[ch]).max(c_u[ch]).max(c_d[ch]);
                    let sharpened = col[ch] + (col[ch] - avg) * (grade.sharpen * 1.5);
                    col[ch] = sharpened.clamp(lo * 0.85, hi * 1.15).max(0.0);
                }
            }

            if grade.bloom_intensity > 0.0 {
                let mut sum = [0.0f32; 3];
                let mut wsum = 0.0f32;
                for sy in y0..=y1 {
                    let w = weights[y.abs_diff(sy)];
                    let bh = bloom_h[sy * width + x];
                    sum[0] += w * bh[0];
                    sum[1] += w * bh[1];
                    sum[2] += w * bh[2];
                    wsum += w;
                }
                if wsum > 0.0 {
                    let s = grade.bloom_intensity / wsum;
                    col[0] += sum[0] * s;
                    col[1] += sum[1] * s;
                    col[2] += sum[2] * s;
                }
            }
            *dst = col;
        }
    };

    if beauty.len() >= 4096 {
        let workers = std::thread::available_parallelism()
            .map(|c| c.get())
            .unwrap_or(1)
            .min(16);
        let rows_per = height.div_ceil(workers);
        std::thread::scope(|s| {
            for (ci, chunk) in beauty.chunks_mut(rows_per * width).enumerate() {
                let y0 = ci * rows_per;
                s.spawn(move || {
                    for (dy, row) in chunk.chunks_mut(width).enumerate() {
                        eval_row(y0 + dy, row);
                    }
                });
            }
        });
    } else {
        for (y, row) in beauty.chunks_mut(width).enumerate() {
            eval_row(y, row);
        }
    }
}

fn grain_noise(idx: u32) -> f32 {
    let state = idx.wrapping_mul(747_796_405).wrapping_add(2_891_336_453);
    let word = ((state >> ((state >> 28) + 4)) ^ state).wrapping_mul(277_803_737);
    let h = (word >> 22) ^ word;
    (h >> 8) as f32 * (1.0 / 16_777_216.0) * 2.0 - 1.0
}

/// Applies `grade` to every pixel of `beauty`: white balance, gain, mid-gray contrast, saturation,
/// and (via `color_grade_2d` when dimensions are known) optical vignette and film grain.
/// Values stay HDR (no upper clamp); a saturation above 1 cannot go below 0.
pub fn color_grade(beauty: &mut [[f32; 3]], grade: &ColorGrade) {
    if grade.is_identity() {
        return;
    }
    let gain = grade.exposure.exp2();
    let contrast = grade.contrast;
    let apply = |px: &mut [f32; 3]| {
        let mut c: [f32; 3] = std::array::from_fn(|i| px[i] * gain * grade.white_balance[i]);
        if (contrast - 1.0).abs() > 1e-5 {
            for ch in &mut c {
                *ch = 0.18 * (*ch / 0.18).max(0.0).powf(contrast);
            }
        }
        let l = super::lum(c);
        *px = std::array::from_fn(|i| (l + (c[i] - l) * grade.saturation).max(0.0));
    };
    let n = beauty.len();
    if n < 4096 {
        for px in beauty {
            apply(px);
        }
        return;
    }
    let workers = std::thread::available_parallelism()
        .map(|c| c.get())
        .unwrap_or(1)
        .min(16);
    let chunk = n.div_ceil(workers);
    std::thread::scope(|s| {
        for slice in beauty.chunks_mut(chunk) {
            s.spawn(move || {
                for px in slice {
                    apply(px);
                }
            });
        }
    });
}

/// Applies 2D optical vignette and midtone-weighted photographic film grain matching
/// `shaders/postprocess.slang`.
pub fn vignette_and_grain(width: usize, beauty: &mut [[f32; 3]], grade: &ColorGrade, seed: u32) {
    if width == 0
        || beauty.is_empty()
        || (grade.vignette_intensity <= 0.0 && grade.grain_intensity <= 0.0)
    {
        return;
    }
    let height = beauty.len() / width;
    if height == 0 {
        return;
    }
    let vig = grade.vignette_intensity;
    let smooth = grade.vignette_smoothness.clamp(0.05, 1.0);
    let grain = grade.grain_intensity;
    for (idx, px) in beauty.iter_mut().enumerate() {
        if vig > 0.0 {
            let x = idx % width;
            let y = idx / width;
            let nx = (x as f32 + 0.5) / width as f32 * 2.0 - 1.0;
            let ny = (y as f32 + 0.5) / height as f32 * 2.0 - 1.0;
            let dist = (nx * nx + ny * ny).sqrt();
            let edge0 = (1.15 - smooth).max(0.0);
            let edge1 = edge0 + smooth.max(0.1) * 0.9;
            let v = super::smoothstep(edge0, edge1, dist);
            let att = (1.0 - vig * v).max(0.0);
            for ch in px.iter_mut() {
                *ch *= att;
            }
        }
        if grain > 0.0 {
            let l = super::lum(*px).max(0.0);
            let mid = 4.0 * l / ((1.0 + l) * (1.0 + l));
            let n = grain_noise((idx as u32).wrapping_add(seed.wrapping_mul(16_645_251)));
            let delta = n * grain * (0.25 + 0.75 * mid);
            for ch in px.iter_mut() {
                *ch = (*ch + delta).max(0.0);
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use verion_scene::{HybridSurface, OutlineStyle};

    #[test]
    fn color_grade_gain_saturation_and_white_balance() {
        let base = [[0.5, 0.25, 0.125]; 2];
        let run = |g: ColorGrade| {
            let mut img = base;
            color_grade(&mut img, &g);
            img[0]
        };
        assert_eq!(run(ColorGrade::default()), base[0]);
        assert_eq!(
            run(ColorGrade {
                exposure: 1.0,
                ..Default::default()
            }),
            [1.0, 0.5, 0.25]
        );
        assert_eq!(
            run(ColorGrade {
                white_balance: [2.0, 1.0, 0.0],
                ..Default::default()
            }),
            [1.0, 0.25, 0.0]
        );
        let grey = run(ColorGrade {
            saturation: 0.0,
            ..Default::default()
        });
        assert!(grey.iter().all(|c| (c - grey[0]).abs() < 1e-6));
        assert!((grey[0] - super::super::lum(base[0])).abs() < 1e-6);
        // Over-saturating a dark, strongly colored pixel cannot push a channel below zero.
        let mut dark = [[0.4, 0.0, 0.0]];
        color_grade(
            &mut dark,
            &ColorGrade {
                saturation: 4.0,
                ..Default::default()
            },
        );
        assert!(dark[0].iter().all(|c| *c >= 0.0));
    }

    #[test]
    fn color_grade_validation() {
        assert!(ColorGrade::default().validate().is_ok());
        assert!(ColorGrade::default().is_identity());
        for bad in [
            ColorGrade {
                exposure: f32::NAN,
                ..Default::default()
            },
            ColorGrade {
                saturation: -1.0,
                ..Default::default()
            },
            ColorGrade {
                white_balance: [1.0, -1.0, 1.0],
                ..Default::default()
            },
            ColorGrade {
                contrast: 0.0,
                ..Default::default()
            },
            ColorGrade {
                vignette_intensity: 1.5,
                ..Default::default()
            },
            ColorGrade {
                vignette_smoothness: 0.01,
                ..Default::default()
            },
            ColorGrade {
                grain_intensity: 0.8,
                ..Default::default()
            },
            ColorGrade {
                sharpen: -0.1,
                ..Default::default()
            },
        ] {
            assert!(bad.validate().is_err());
        }
    }

    #[test]
    fn contrast_vignette_grain_and_sharpen_behave_as_expected() {
        // Contrast pivots around 0.18: 0.18 stays invariant, brighter gets brighter, darker gets darker.
        let mut px = [[0.09; 3], [0.18; 3], [0.54; 3]];
        let g = ColorGrade {
            contrast: 1.5,
            ..Default::default()
        };
        assert!(!g.is_identity());
        color_grade(&mut px, &g);
        assert!(px[0][0] < 0.09);
        assert!((px[1][0] - 0.18).abs() < 1e-6);
        assert!(px[2][0] > 0.54);

        // Vignette darkens corners more than the center.
        let mut img = vec![[1.0; 3]; 16 * 16];
        let vig = ColorGrade {
            vignette_intensity: 0.8,
            vignette_smoothness: 0.6,
            ..Default::default()
        };
        vignette_and_grain(16, &mut img, &vig, 0);
        let center = img[8 * 16 + 8][0];
        let corner = img[0][0];
        assert!(
            center > 0.95 && corner < center * 0.5,
            "center={center} corner={corner}"
        );

        // Film grain introduces non-zero variation that changes with seed.
        let mut g0 = vec![[0.5; 3]; 64];
        let mut g1 = g0.clone();
        let gr = ColorGrade {
            grain_intensity: 0.1,
            ..Default::default()
        };
        vignette_and_grain(8, &mut g0, &gr, 0);
        vignette_and_grain(8, &mut g1, &gr, 1);
        assert!(g0.iter().any(|p| (p[0] - 0.5).abs() > 1e-4));
        assert_ne!(g0, g1);

        // Sharpen boosts a bright center pixel relative to its darker neighbors.
        let mut sharp = vec![[0.2; 3]; 9];
        sharp[4] = [0.6; 3];
        post_effects(
            3,
            &mut sharp,
            &ColorGrade {
                sharpen: 0.6,
                ..Default::default()
            },
        );
        assert!(sharp[4][0] > 0.6 && sharp[4][0] <= 0.6 * 1.15 + 1e-5);
    }

    fn material(opacity: f32, style: OutlineStyle) -> Material {
        Material {
            stylization: vec![
                StylizationLayer::HybridSurface(HybridSurface {
                    outline: opacity,
                    ..Default::default()
                }),
                StylizationLayer::OutlineStyle(style),
            ],
            ..Default::default()
        }
    }

    fn style(width: f32) -> OutlineStyle {
        OutlineStyle {
            color: [0.0; 3],
            width,
            ..Default::default()
        }
    }

    /// One row of pixels with the given depth, object id, normal x-tilt (degrees) and material id.
    fn run(materials: &[Material], px: &[(f32, u32, f32, u32)], beauty: f32) -> Vec<f32> {
        let depth: Vec<f32> = px.iter().map(|p| p.0).collect();
        let object_id: Vec<u32> = px.iter().map(|p| p.1).collect();
        let normal: Vec<[f32; 3]> = px
            .iter()
            .map(|p| {
                let a = p.2.to_radians();
                if p.3 == 0 {
                    [0.0; 3]
                } else {
                    [a.sin(), 0.0, a.cos()]
                }
            })
            .collect();
        let material_id: Vec<u32> = px.iter().map(|p| p.3).collect();
        let mut img = vec![[beauty; 3]; px.len()];
        let frame = PostFrame {
            width: px.len(),
            depth: &depth,
            normal: &normal,
            object_id: &object_id,
            material_id: &material_id,
            coverage: &[],
            uv: &[],
            images: &[],
        };
        outline(materials, &frame, &mut img);
        img.iter().map(|c| c[0]).collect()
    }

    const BG: (f32, u32, f32, u32) = (0.0, 0, 0.0, 0);
    const OBJ: (f32, u32, f32, u32) = (1.0, 1, 0.0, 1);

    #[test]
    fn silhouette_line_grows_into_the_object_by_its_width() {
        let row = [BG, BG, OBJ, OBJ, OBJ, OBJ];
        let one = run(&[material(1.0, style(1.0))], &row, 1.0);
        assert_eq!(one, [1.0, 1.0, 0.0, 1.0, 1.0, 1.0]); // background untouched
        let two = run(&[material(1.0, style(2.0))], &row, 1.0);
        assert_eq!(two, [1.0, 1.0, 0.0, 0.0, 1.0, 1.0]);
    }

    #[test]
    fn the_nearer_object_gets_the_line_at_a_depth_jump() {
        let near = (1.0, 1, 0.0, 1);
        let far = (2.0, 2, 0.0, 1); // 2 > 1 * 1.05
        let out = run(&[material(1.0, style(1.0))], &[near, near, far, far], 1.0);
        assert_eq!(out, [1.0, 0.0, 1.0, 1.0]);
        // A jump below the threshold is not an outline.
        let close = (1.02, 2, 0.0, 1);
        let out = run(
            &[material(1.0, style(1.0))],
            &[near, near, close, close],
            1.0,
        );
        assert_eq!(out, [1.0; 4]);
    }

    #[test]
    fn creases_need_the_same_object_and_a_wide_enough_angle() {
        let flat = (1.0, 1, 0.0, 1);
        let bent = (1.0, 1, 90.0, 1);
        let mat = |angle| {
            material(
                1.0,
                OutlineStyle {
                    crease_angle: angle,
                    ..style(1.0)
                },
            )
        };
        assert_eq!(
            run(&[mat(45.0)], &[flat, flat, bent, bent], 1.0),
            [1.0, 0.0, 0.0, 1.0]
        );
        assert_eq!(run(&[mat(120.0)], &[flat, flat, bent, bent], 1.0), [1.0; 4]);
        // The same bend between two objects is not a crease.
        let other = (1.0, 2, 90.0, 1);
        assert_eq!(
            run(&[mat(45.0)], &[flat, flat, other, other], 1.0),
            [1.0; 4]
        );
    }

    #[test]
    fn opacity_blends_and_a_material_without_the_style_stays_clean() {
        let row = [BG, OBJ, OBJ, OBJ];
        let half = run(&[material(0.5, style(1.0))], &row, 1.0);
        assert_eq!(half, [1.0, 0.5, 1.0, 1.0]);
        assert_eq!(run(&[material(0.0, style(1.0))], &row, 1.0), [1.0; 4]);
        let none = Material {
            stylization: vec![StylizationLayer::HybridSurface(HybridSurface {
                outline: 1.0,
                ..Default::default()
            })],
            ..Default::default()
        };
        assert_eq!(run(&[none], &row, 1.0), [1.0; 4]);
    }

    #[test]
    fn outline_distance_fade_width_mask_and_smooth_ramps_prevent_popping() {
        // Distance fade: at depth=4 with distance_fade=2, width=1 attenuates to 0.5 -> opacity 0.5.
        let far_obj = (4.0, 1, 0.0, 1);
        let faded_mat = material(
            1.0,
            OutlineStyle {
                distance_fade: 2.0,
                ..style(1.0)
            },
        );
        let out = run(&[faded_mat], &[BG, far_obj, far_obj], 1.0);
        assert!((out[1] - 0.5).abs() < 1e-5, "{out:?}");

        // Width mask: 0.0 suppresses the outline completely, 0.5 halves sub-pixel opacity.
        let mask_img = Image::new(2, 1, vec![[0.0; 3], [0.5; 3]]).unwrap();
        let mut s = verion_scene::Scene::new();
        let mask_id = s.add_image(mask_img.clone());
        let masked_mat = material(
            1.0,
            OutlineStyle {
                width_mask: Some(mask_id),
                ..style(1.0)
            },
        );
        let mut img = vec![[1.0; 3]; 3];
        outline(
            &[masked_mat],
            &PostFrame {
                width: 3,
                depth: &[0.0, 1.0, 1.0],
                normal: &[[0.0; 3], [0.0, 0.0, 1.0], [0.0, 0.0, 1.0]],
                object_id: &[0, 1, 1],
                material_id: &[0, 1, 1],
                coverage: &[],
                uv: &[[0.0; 2], [0.0, 0.5], [1.0, 0.5]],
                images: std::slice::from_ref(&mask_img),
            },
            &mut img,
        );
        assert!(
            (img[1][0] - 1.0).abs() < 1e-5,
            "mask=0 suppresses line: {img:?}"
        );

        // Smoothness ramp: depth jump just above threshold ramps smoothly instead of popping to 1.
        let near = (1.0, 1, 0.0, 1);
        let mid = (1.06, 2, 0.0, 1); // rel=0.06, within [0.05, 0.075] for smoothness=0.5
        let smooth_out = run(&[material(1.0, style(1.0))], &[near, mid], 1.0);
        assert!(
            smooth_out[0] > 0.1 && smooth_out[0] < 0.9,
            "smooth depth ramp should be partial, got {}",
            smooth_out[0]
        );
    }

    #[test]
    fn separable_bloom_matches_naive_2d_gaussian_including_borders() {
        let (w, h) = (19usize, 15usize);
        let mut src = vec![[0.2, 0.1, 0.05]; w * h];
        // Bright impulses at corner, edge, and interior.
        src[0] = [10.0, 2.0, 0.5];
        src[w - 1] = [0.5, 8.0, 3.0];
        src[(h / 2) * w + (w / 2)] = [12.0, 9.0, 6.0];
        src[(h - 1) * w + 3] = [4.0, 4.0, 11.0];

        let grade = ColorGrade {
            bloom_intensity: 0.75,
            bloom_threshold: 0.8,
            bloom_radius: 11.5,
            ..ColorGrade::default()
        };

        let mut sep = src.clone();
        post_effects(w, &mut sep, &grade);

        // Reference O(R^2) 2D Gaussian.
        let r = grade.bloom_radius.ceil() as i32;
        let sigma = (grade.bloom_radius * 0.5).max(0.5);
        let inv = 0.5 / (sigma * sigma);
        let mut max_err = 0.0f32;
        for y in 0..h {
            for x in 0..w {
                let mut sum = [0.0f32; 3];
                let mut wsum = 0.0f32;
                for dy in -r..=r {
                    let sy = y as i32 + dy;
                    if sy < 0 || sy >= h as i32 {
                        continue;
                    }
                    for dx in -r..=r {
                        let sx = x as i32 + dx;
                        if sx < 0 || sx >= w as i32 {
                            continue;
                        }
                        let wt = (-((dx * dx + dy * dy) as f32) * inv).exp();
                        let b = soft_knee_bright(
                            src[sy as usize * w + sx as usize],
                            grade.bloom_threshold,
                        );
                        for ch in 0..3 {
                            sum[ch] += wt * b[ch];
                        }
                        wsum += wt;
                    }
                }
                for ch in 0..3 {
                    let expected = src[y * w + x][ch] + sum[ch] * (grade.bloom_intensity / wsum);
                    max_err = max_err.max((sep[y * w + x][ch] - expected).abs());
                }
            }
        }
        assert!(
            max_err < 1e-5,
            "separable bloom diverged from 2D Gaussian: max_err={max_err}"
        );
    }

    #[test]
    fn material_boundary_outline_draws_single_sided_seam_at_equal_depth() {
        let mut st = style(1.0);
        st.smoothness = 0.0;
        let off = [material(1.0, st), material(1.0, st)];
        let m1 = (1.0, 1, 0.0, 1);
        let m2 = (1.0, 1, 0.0, 2);
        // With material_boundary = false, coplanar different materials have no seam line.
        assert_eq!(run(&off, &[m1, m1, m2, m2], 1.0), [1.0; 4]);

        st.material_boundary = true;
        let on = [material(1.0, st), material(1.0, st)];
        // With material_boundary = true, single-sided tie-breaker draws a 1px crisp line on id=2 (index 2).
        assert_eq!(run(&on, &[m1, m1, m2, m2], 1.0), [1.0, 1.0, 0.0, 1.0]);
    }
}
