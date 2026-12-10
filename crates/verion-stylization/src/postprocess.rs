//! PostProcess passes (REQ-STY-011): screen-space passes that run after the per-pixel
//! `stylize` and read neighboring pixels. Non-physical; Reference mode never calls them.

use verion_scene::{Material, StylizationLayer};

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
}

/// Draws each material's `OutlineStyle` (REQ-STY-009, minimal version) over `beauty`, with the
/// opacity `HybridSurface::outline`. A pixel is an outline pixel when a neighbor within `width`
/// pixels is background, is farther by more than `depth_threshold` (relative), or, on the same
/// object, has a normal more than `crease_angle` away. So the line lands on the nearer object and
/// the background is never touched. Panics when a slice length differs from `material_id.len()`
/// or an id is out of range.
///
/// shortcut: the line width is in pixels, so it thins out as the resolution grows, and thin faces
/// or shallow creases can be missed; scale it with the resolution when that matters.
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
        let (x, y) = ((i % f.width) as i32, (i / f.width) as i32);
        let r = style.width.ceil() as i32;
        let min_cos = style.crease_angle.to_radians().cos();
        let mut edge = false;
        'scan: for dy in -r..=r {
            for dx in -r..=r {
                let (nx, ny) = (x + dx, y + dy);
                let inside =
                    nx >= 0 && ny >= 0 && (nx as usize) < f.width && (ny as usize) < height;
                if (dx, dy) == (0, 0)
                    || !inside
                    || (dx * dx + dy * dy) as f32 > style.width * style.width
                {
                    continue;
                }
                let j = ny as usize * f.width + nx as usize;
                let same_object = f.object_id[j] == f.object_id[i];
                let cos = (0..3).map(|c| f.normal[i][c] * f.normal[j][c]).sum::<f32>();
                if f.material_id[j] == 0
                    || f.depth[j] > f.depth[i] * (1.0 + style.depth_threshold)
                    || (same_object && cos < min_cos)
                {
                    edge = true;
                    break 'scan;
                }
            }
        }
        if edge {
            std::array::from_fn(|c| px[c] + (style.color[c] - px[c]) * opacity)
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

/// Applies screen-space chromatic aberration and soft-knee Gaussian bloom (M8 item 12, non-physical).
/// Mirrors `shaders/postprocess.slang`.
pub fn post_effects(width: usize, beauty: &mut [[f32; 3]], grade: &ColorGrade) {
    if width == 0
        || beauty.is_empty()
        || (grade.bloom_intensity <= 0.0 && grade.chromatic_aberration <= 0.0)
    {
        return;
    }
    let height = beauty.len() / width;
    if height == 0 {
        return;
    }
    let src = beauty.to_vec();
    let r = if grade.bloom_intensity > 0.0 {
        grade.bloom_radius.ceil().clamp(1.0, 16.0) as i32
    } else {
        0
    };
    let sigma = (grade.bloom_radius * 0.5).max(0.5);
    let inv_2sig2 = 0.5 / (sigma * sigma);

    let eval_row = |y: usize, row: &mut [[f32; 3]]| {
        let ny = (y as f32 + 0.5) / height as f32 * 2.0 - 1.0;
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

            if grade.bloom_intensity > 0.0 {
                let mut sum = [0.0f32; 3];
                let mut wsum = 0.0f32;
                for dy in -r..=r {
                    let sy = y as i32 + dy;
                    if sy < 0 || sy >= height as i32 {
                        continue;
                    }
                    for dx in -r..=r {
                        let sx = x as i32 + dx;
                        if sx < 0 || sx >= width as i32 {
                            continue;
                        }
                        let d2 = (dx * dx + dy * dy) as f32;
                        let w = (-d2 * inv_2sig2).exp();
                        let b = soft_knee_bright(
                            src[sy as usize * width + sx as usize],
                            grade.bloom_threshold,
                        );
                        sum[0] += w * b[0];
                        sum[1] += w * b[1];
                        sum[2] += w * b[2];
                        wsum += w;
                    }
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

/// Applies `grade` to every pixel of `beauty`: white balance and gain first, then saturation
/// around the luminance. Values stay HDR (no upper clamp); a saturation above 1 cannot go below 0.
///
/// shortcut: the luminance uses Rec.709 weights even when the working space is wider (ACEScg), so
/// saturation 0 is only approximately grey there.
pub fn color_grade(beauty: &mut [[f32; 3]], grade: &ColorGrade) {
    if grade.is_identity() {
        return;
    }
    let gain = grade.exposure.exp2();
    let apply = |px: &mut [f32; 3]| {
        let c: [f32; 3] = std::array::from_fn(|i| px[i] * gain * grade.white_balance[i]);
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
        ] {
            assert!(bad.validate().is_err());
        }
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
}
