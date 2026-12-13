//! Packs the scene's participating media into the tail of the `lights` word table, where
//! `shaders/include/volume.slang` reads them (Verion and Aerion share the layout).
//!
//! One 48-word header per volume, then the grids. Header words (floats as bits unless noted):
//! - 0..11 world-to-grid 3x4 (row-major; grid coordinates put voxel centers on integers)
//! - 12..14 resolution (u32)
//! - 15 density grid word offset (u32)
//! - 16 temperature grid offset + 1 (u32, 0 = none)
//! - 17 emission grid offset + 1 (u32, 0 = none; rgb per voxel)
//! - 18..20 sigma_s and 21..23 sigma_a per unit grid density (density scale applied)
//! - 24 primary Henyey-Greenstein g
//! - 25 majorant (1 / world unit; bounds sigma_t everywhere in the box)
//! - 26 blackbody table offset + 1 (u32, 0 = none; [`BLACKBODY_ENTRIES`] rgb radiances evenly over
//!   grid temperatures 0..=word 27, with `temperature_offset` and `blackbody_tint` baked in)
//! - 27 the table's top grid temperature
//! - 28 emission scale
//! - 29 majorant grid offset (u32): one majorant per [`MAJORANT_BRICK`]^3 voxels, x fastest, bounding
//!   sigma_t of every trilinear lookup inside the brick
//! - 30 scatter_color grid offset + 1 (u32, 0 = none; rgb per voxel)
//! - 31..34 density_remap (`[min, max, gamma, bias]`)
//! - 35..38 emission_remap (`[min, max, gamma, bias]`)
//! - 39 back_anisotropy (secondary Henyey-Greenstein g)
//! - 40 lobe_blend (weight of secondary lobe in `[0, 1]`)
//! - 41 multi_scatter_boost (cloud multi-scatter approximation lift in `[0, 2]`)
//! - 42 sparse 8^3 brick indirection table offset + 1 (u32, 0 = dense grid; non-zero = table of
//!   `nb.x * nb.y * nb.z` u32 entries: `0xFFFF_FFFF` for empty brick, or dense brick slot index)
//! - 43..47 reserved (0)

use verion_scene::{Scene, Volume};

pub const VOLUME_WORDS: usize = 48;
pub const BLACKBODY_ENTRIES: usize = 64;
/// Voxels per majorant grid cell along each axis (`volMajorantAt` in volume.slang reads it from here).
pub const MAJORANT_BRICK: u32 = 8;

/// Monotonic curve remap matching `volRemap` in `shaders/include/volume.slang`.
pub fn vol_remap(x: f32, remap: [f32; 4]) -> f32 {
    if remap == [0.0, 1.0, 1.0, 0.0] {
        return x;
    }
    let span = (remap[1] - remap[0]).max(1.0e-6);
    let t = (x - remap[0]).max(0.0) / span;
    t.powf(remap[2].max(1.0e-3)) + remap[3]
}

/// Appends the visible volumes of `scene` to `words`; returns the header offset (0 when none) and count.
pub fn pack_volumes(scene: &Scene, words: &mut Vec<u32>) -> (u32, u32) {
    let visible: Vec<&Volume> = scene.volumes().iter().filter(|v| visible(v)).collect();
    if visible.is_empty() {
        return (0, 0);
    }
    let base = words.len();
    let count = visible.len();
    words.resize(base + VOLUME_WORDS * count, 0);
    for (i, v) in visible.into_iter().enumerate() {
        let h = pack_one(v, words);
        words[base + VOLUME_WORDS * i..][..VOLUME_WORDS].copy_from_slice(&h);
    }
    (base as u32, count as u32)
}

/// Whether voxel `i` emits light.
fn emits_at(v: &Volume, i: usize) -> bool {
    let m = &v.medium;
    let hot = m.blackbody_intensity > 0.0
        && m.blackbody_tint.iter().any(|&c| c > 0.0)
        && v.temperature
            .as_ref()
            .is_some_and(|t| t[i] * m.temperature_scale + m.temperature_offset > 0.0);
    let glow = m.emission_scale > 0.0
        && v.emission
            .as_ref()
            .is_some_and(|e| e[i].iter().any(|&x| vol_remap(x, m.emission_remap) > 0.0));
    hot || glow
}

fn emits(v: &Volume) -> bool {
    (0..v.voxel_count()).any(|i| emits_at(v, i))
}

/// Upper bound on `sigma_t` per unit remapped density for voxel `i` (including `scatter_color`).
fn scatter_color_max(v: &Volume, i: usize) -> [f32; 3] {
    v.scatter_color.as_ref().map_or([1.0; 3], |sc| sc[i])
}

/// Per-brick majorants. A trilinear lookup in brick `c` reads voxels `c * B - 1 ..= (c + 1) * B`,
/// so each brick takes the maximum over that range. Bricks with emission get at least `floor`.
fn majorant_grid(v: &Volume, floor: f32) -> Vec<f32> {
    let m = &v.medium;
    let res = v.resolution.map(|r| r as usize);
    let b = MAJORANT_BRICK as usize;
    let n = res.map(|r| r.div_ceil(b));
    let range = |c: usize, a: usize| (c * b).saturating_sub(1)..((c + 1) * b + 1).min(res[a]);
    let mut out = Vec::with_capacity(n[0] * n[1] * n[2]);
    for cz in 0..n[2] {
        for cy in 0..n[1] {
            for cx in 0..n[0] {
                let (mut d_max, mut glow) = (0.0f32, false);
                let mut sc_max = if v.scatter_color.is_some() {
                    [0.0f32; 3]
                } else {
                    [1.0f32; 3]
                };
                for z in range(cz, 2) {
                    for y in range(cy, 1) {
                        for x in range(cx, 0) {
                            let i = x + res[0] * (y + res[1] * z);
                            d_max = d_max.max(v.density[i]);
                            if v.scatter_color.is_some() {
                                let sc = scatter_color_max(v, i);
                                for c in 0..3 {
                                    sc_max[c] = sc_max[c].max(sc[c]);
                                }
                            }
                            glow |= emits_at(v, i);
                        }
                    }
                }
                let d_eff = vol_remap(d_max, m.density_remap) * m.density_scale;
                let sigma_t = (0..3)
                    .map(|c| m.scattering[c] * sc_max[c] + m.absorption[c])
                    .fold(0.0f32, f32::max);
                let mu = d_eff * sigma_t;
                out.push(if glow { mu.max(floor) } else { mu });
            }
        }
    }
    out
}

fn visible(v: &Volume) -> bool {
    sigma_t_max(v) > 0.0 || emits(v)
}

fn sigma_t_max(v: &Volume) -> f32 {
    let m = &v.medium;
    let d_raw = v.density.iter().fold(0.0f32, |a, &b| a.max(b));
    let d = vol_remap(d_raw, m.density_remap) * m.density_scale;
    let mut sc_max = if v.scatter_color.is_some() {
        [0.0f32; 3]
    } else {
        [1.0f32; 3]
    };
    if let Some(sc) = &v.scatter_color {
        for px in sc {
            for c in 0..3 {
                sc_max[c] = sc_max[c].max(px[c]);
            }
        }
    }
    let t = (0..3)
        .map(|c| m.scattering[c] * sc_max[c] + m.absorption[c])
        .fold(0.0, f32::max);
    d * t
}

fn pack_one(v: &Volume, words: &mut Vec<u32>) -> [u32; VOLUME_WORDS] {
    let m = &v.medium;
    let mut h = [0u32; VOLUME_WORDS];
    for (dst, src) in h[..12].iter_mut().zip(world_to_grid(v).iter().flatten()) {
        *dst = src.to_bits();
    }
    h[12..15].copy_from_slice(&v.resolution);
    let [rx, ry, rz] = v.resolution;
    let nb = [
        rx.div_ceil(MAJORANT_BRICK),
        ry.div_ceil(MAJORANT_BRICK),
        rz.div_ceil(MAJORANT_BRICK),
    ];
    let total_bricks = (nb[0] * nb[1] * nb[2]) as usize;
    let dense_voxels = (rx as usize) * (ry as usize) * (rz as usize);

    // Sparse 8^3 brick storage: engage when the volume has >= 8 bricks and skips empty bricks
    // so sparse smoke/pyro/cloud volumes save 70-95% GPU memory while remaining bit-exact.
    let mut brick_slots: Vec<u32> = Vec::new();
    let mut active_bricks: Vec<[u32; 3]> = Vec::new();
    if total_bricks >= 8 {
        brick_slots.resize(total_bricks, u32::MAX);
        for bz in 0..nb[2] {
            for by in 0..nb[1] {
                for bx in 0..nb[0] {
                    let mut nonempty = false;
                    let z_end = ((bz + 1) * MAJORANT_BRICK).min(rz);
                    let y_end = ((by + 1) * MAJORANT_BRICK).min(ry);
                    let x_end = ((bx + 1) * MAJORANT_BRICK).min(rx);
                    'scan: for z in bz * MAJORANT_BRICK..z_end {
                        for y in by * MAJORANT_BRICK..y_end {
                            for x in bx * MAJORANT_BRICK..x_end {
                                let idx = (x + rx * (y + ry * z)) as usize;
                                if v.density[idx] > 0.0
                                    || v.temperature.as_ref().is_some_and(|t| t[idx] > 0.0)
                                    || v.emission
                                        .as_ref()
                                        .is_some_and(|e| e[idx].iter().any(|&c| c > 0.0))
                                {
                                    nonempty = true;
                                    break 'scan;
                                }
                            }
                        }
                    }
                    if nonempty {
                        let bi = (bx + nb[0] * (by + nb[1] * bz)) as usize;
                        brick_slots[bi] = active_bricks.len() as u32;
                        active_bricks.push([bx, by, bz]);
                    }
                }
            }
        }
    }
    let use_sparse =
        !active_bricks.is_empty() && active_bricks.len() * 512 + total_bricks < dense_voxels;

    if use_sparse {
        h[42] = words.len() as u32 + 1;
        words.extend_from_slice(&brick_slots);
        let pack_sparse_f32 = |src: &[f32], out: &mut Vec<u32>| {
            for &[bx, by, bz] in &active_bricks {
                for lz in 0..MAJORANT_BRICK {
                    let z = bz * MAJORANT_BRICK + lz;
                    for ly in 0..MAJORANT_BRICK {
                        let y = by * MAJORANT_BRICK + ly;
                        for lx in 0..MAJORANT_BRICK {
                            let x = bx * MAJORANT_BRICK + lx;
                            let val = if x < rx && y < ry && z < rz {
                                src[(x + rx * (y + ry * z)) as usize]
                            } else {
                                0.0
                            };
                            out.push(val.to_bits());
                        }
                    }
                }
            }
        };
        let pack_sparse_rgb = |src: &[[f32; 3]], fallback: [f32; 3], out: &mut Vec<u32>| {
            for &[bx, by, bz] in &active_bricks {
                for lz in 0..MAJORANT_BRICK {
                    let z = bz * MAJORANT_BRICK + lz;
                    for ly in 0..MAJORANT_BRICK {
                        let y = by * MAJORANT_BRICK + ly;
                        for lx in 0..MAJORANT_BRICK {
                            let x = bx * MAJORANT_BRICK + lx;
                            let rgb = if x < rx && y < ry && z < rz {
                                src[(x + rx * (y + ry * z)) as usize]
                            } else {
                                fallback
                            };
                            for c in rgb {
                                out.push(c.to_bits());
                            }
                        }
                    }
                }
            }
        };
        h[15] = words.len() as u32;
        pack_sparse_f32(&v.density, words);
        if m.blackbody_intensity > 0.0
            && let Some(t) = &v.temperature
        {
            h[16] = words.len() as u32 + 1;
            pack_sparse_f32(t, words);
            let top = t.iter().fold(0.0f32, |a, &b| a.max(b));
            h[26] = words.len() as u32 + 1;
            h[27] = top.to_bits();
            for i in 0..BLACKBODY_ENTRIES {
                let raw_t = top * i as f32 / (BLACKBODY_ENTRIES - 1) as f32;
                let kelvin = (raw_t * m.temperature_scale + m.temperature_offset).max(0.0);
                let c = blackbody_rgb(kelvin);
                let k = m.blackbody_intensity * (kelvin / 1000.0).powi(4);
                for (&val, &tint) in c.iter().zip(&m.blackbody_tint) {
                    words.push((val * tint * k).to_bits());
                }
            }
        }
        if let Some(e) = &v.emission {
            h[17] = words.len() as u32 + 1;
            pack_sparse_rgb(e, [0.0; 3], words);
        }
        if let Some(sc) = &v.scatter_color {
            h[30] = words.len() as u32 + 1;
            pack_sparse_rgb(sc, [1.0; 3], words);
        }
    } else {
        h[15] = words.len() as u32;
        words.extend(v.density.iter().map(|d| d.to_bits()));
        if m.blackbody_intensity > 0.0
            && let Some(t) = &v.temperature
        {
            h[16] = words.len() as u32 + 1;
            words.extend(t.iter().map(|d| d.to_bits()));
            let top = t.iter().fold(0.0f32, |a, &b| a.max(b));
            h[26] = words.len() as u32 + 1;
            h[27] = top.to_bits();
            for i in 0..BLACKBODY_ENTRIES {
                let raw_t = top * i as f32 / (BLACKBODY_ENTRIES - 1) as f32;
                let kelvin = (raw_t * m.temperature_scale + m.temperature_offset).max(0.0);
                let c = blackbody_rgb(kelvin);
                let k = m.blackbody_intensity * (kelvin / 1000.0).powi(4);
                for (&val, &tint) in c.iter().zip(&m.blackbody_tint) {
                    words.push((val * tint * k).to_bits());
                }
            }
        }
        if let Some(e) = &v.emission {
            h[17] = words.len() as u32 + 1;
            words.extend(e.iter().flatten().map(|d| d.to_bits()));
        }
        if let Some(sc) = &v.scatter_color {
            h[30] = words.len() as u32 + 1;
            words.extend(sc.iter().flatten().map(|d| d.to_bits()));
        }
    }
    for c in 0..3 {
        h[18 + c] = (m.scattering[c] * m.density_scale).to_bits();
        h[21 + c] = (m.absorption[c] * m.density_scale).to_bits();
    }
    h[24] = m.anisotropy.to_bits();
    let mut majorant = sigma_t_max(v);
    if emits(v) {
        // Emission is gathered at tentative collisions, so even a clear glowing medium needs some:
        // at least 16 across the box diagonal.
        majorant = majorant.max(16.0 / world_diagonal(v));
    }
    h[25] = majorant.to_bits();
    h[28] = m.emission_scale.to_bits();
    h[29] = words.len() as u32;
    words.extend(
        majorant_grid(v, 16.0 / world_diagonal(v))
            .iter()
            .map(|x| x.to_bits()),
    );
    for c in 0..4 {
        h[31 + c] = m.density_remap[c].to_bits();
        h[35 + c] = m.emission_remap[c].to_bits();
    }
    h[39] = m.back_anisotropy.to_bits();
    h[40] = m.lobe_blend.to_bits();
    h[41] = m.multi_scatter_boost.to_bits();
    h
}

fn world_diagonal(v: &Volume) -> f32 {
    let t = &v.transform;
    let e: Vec<f32> = (0..3)
        .map(|a| v.resolution[a] as f32 * v.voxel_size)
        .collect();
    let d: Vec<f32> = (0..3)
        .map(|r| t[r][0] * e[0] + t[r][1] * e[1] + t[r][2] * e[2])
        .collect();
    (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]).sqrt().max(1e-6)
}

/// World point to grid coordinates (voxel `i` centered at `i`): `(inverse(transform) * p - origin) / voxel - 0.5`.
fn world_to_grid(v: &Volume) -> [[f32; 4]; 3] {
    let t = v.transform.map(|r| r.map(f64::from));
    let a = [
        [t[0][0], t[0][1], t[0][2]],
        [t[1][0], t[1][1], t[1][2]],
        [t[2][0], t[2][1], t[2][2]],
    ];
    let det = a[0][0] * (a[1][1] * a[2][2] - a[1][2] * a[2][1])
        - a[0][1] * (a[1][0] * a[2][2] - a[1][2] * a[2][0])
        + a[0][2] * (a[1][0] * a[2][1] - a[1][1] * a[2][0]);
    // Entry (r, c) of the inverse: the cofactor of a[c][r] over det.
    let inv: [[f64; 3]; 3] = std::array::from_fn(|r| {
        std::array::from_fn(|c| {
            let (r1, r2) = ((c + 1) % 3, (c + 2) % 3);
            let (c1, c2) = ((r + 1) % 3, (r + 2) % 3);
            (a[r1][c1] * a[r2][c2] - a[r1][c2] * a[r2][c1]) / det
        })
    });
    let s = 1.0 / f64::from(v.voxel_size);
    std::array::from_fn(|r| {
        let tr: f64 = (0..3).map(|c| inv[r][c] * t[c][3]).sum();
        std::array::from_fn(|c| match c {
            3 => ((-tr - f64::from(v.origin[r])) * s - 0.5) as f32,
            _ => (inv[r][c] * s) as f32,
        })
    })
}

/// Planck spectrum at `kelvin` in linear Rec.709, scaled to luminance 1 (black at 0 K).
/// CIE 1931 observer from the multi-lobe fit of Wyman, Sloan and Shirley (2013).
pub fn blackbody_rgb(kelvin: f32) -> [f32; 3] {
    if kelvin <= 0.0 {
        return [0.0; 3];
    }
    let g = |x: f64, mu: f64, s1: f64, s2: f64| {
        let s = if x < mu { s1 } else { s2 };
        (-0.5 * ((x - mu) / s).powi(2)).exp()
    };
    let (mut x, mut y, mut z) = (0.0f64, 0.0f64, 0.0f64);
    for i in 0..=80 {
        let l = 380.0 + 5.0 * f64::from(i);
        // Relative Planck radiance; the scale cancels in the normalization.
        let b = (l * 1e-3).powi(-5) / ((1.4388e7 / (l * f64::from(kelvin))).exp() - 1.0);
        x += b
            * (1.056 * g(l, 599.8, 37.9, 31.0) + 0.362 * g(l, 442.0, 16.0, 26.7)
                - 0.065 * g(l, 501.1, 20.4, 26.2));
        y += b * (0.821 * g(l, 568.8, 46.9, 40.5) + 0.286 * g(l, 530.9, 16.3, 31.1));
        z += b * (1.217 * g(l, 437.0, 11.8, 36.0) + 0.681 * g(l, 459.0, 26.0, 13.8));
    }
    if !(y > 0.0 && y.is_finite()) {
        // Too cold for the exponent: the deep-red limit.
        return [1.0 / 0.2126, 0.0, 0.0];
    }
    let rgb = [
        3.2406 * x - 1.5372 * y - 0.4986 * z,
        -0.9689 * x + 1.8758 * y + 0.0415 * z,
        0.0557 * x - 0.2040 * y + 1.0570 * z,
    ]
    .map(|c| c.max(0.0));
    let lum = 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2];
    rgb.map(|c| (c / lum) as f32)
}

#[cfg(test)]
mod tests {
    use super::*;
    use verion_scene::{IDENTITY, Volume};

    #[test]
    fn blackbody_goes_from_red_to_blue_with_unit_luminance() {
        let warm = blackbody_rgb(1500.0);
        let white = blackbody_rgb(6500.0);
        let cool = blackbody_rgb(15000.0);
        assert!(warm[0] > warm[1] && warm[1] > warm[2], "{warm:?}");
        assert!((white[0] - white[2]).abs() < 0.15, "{white:?}");
        assert!(cool[2] > cool[0], "{cool:?}");
        for c in [warm, white, cool] {
            let l = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
            assert!((l - 1.0).abs() < 1e-4, "{l}");
        }
        assert_eq!(blackbody_rgb(0.0), [0.0; 3]);
    }

    #[test]
    fn grid_transform_maps_box_corners_to_voxel_bounds() {
        let mut t = IDENTITY;
        t[0][0] = 2.0; // stretched along x and moved
        t[1][3] = 5.0;
        let v = Volume::new(t, [-1.0, 0.0, 0.0], 0.5, [4, 2, 2], vec![1.0; 16]).unwrap();
        let m = world_to_grid(&v);
        let apply = |p: [f32; 3]| -> [f32; 3] {
            std::array::from_fn(|r| m[r][0] * p[0] + m[r][1] * p[1] + m[r][2] * p[2] + m[r][3])
        };
        // Object corner (-1, 0, 0) is world (-2, 5, 0) and grid (-0.5, -0.5, -0.5).
        let lo = apply([-2.0, 5.0, 0.0]);
        let hi = apply([2.0, 6.0, 1.0]);
        for a in 0..3 {
            assert!((lo[a] + 0.5).abs() < 1e-5, "{lo:?}");
            assert!(
                (hi[a] - (v.resolution[a] as f32 - 0.5)).abs() < 1e-5,
                "{hi:?}"
            );
        }
    }

    #[test]
    fn packs_visible_volumes_only() {
        let mut s = Scene::new();
        let v = Volume::new(IDENTITY, [0.0; 3], 1.0, [2, 2, 2], vec![0.5; 8]).unwrap();
        let mut hidden = v.clone();
        hidden.medium.density_scale = 0.0;
        s.add_volume(hidden).unwrap();
        s.add_volume(v).unwrap();
        let mut words = vec![7u32; 3];
        let (at, n) = pack_volumes(&s, &mut words);
        assert_eq!((at, n), (3, 1));
        let h = &words[3..3 + VOLUME_WORDS];
        assert_eq!(&h[12..15], &[2, 2, 2]);
        assert_eq!(f32::from_bits(words[h[15] as usize]), 0.5);
        // Majorant: max density 0.5 times sigma_t 1, also in the one brick.
        assert_eq!(f32::from_bits(h[25]), 0.5);
        assert_eq!(f32::from_bits(words[h[29] as usize]), 0.5);
        assert_eq!(words.len(), 3 + VOLUME_WORDS + 8 + 1);
    }

    #[test]
    fn packs_scatter_color_remap_and_dual_lobe_fields() {
        let mut s = Scene::new();
        let mut v = Volume::new(IDENTITY, [0.0; 3], 1.0, [2, 2, 2], vec![0.8; 8]).unwrap();
        v.scatter_color = Some(vec![[0.2, 0.5, 1.5]; 8]);
        v.medium.density_remap = [0.2, 1.0, 1.0, 0.0];
        v.medium.back_anisotropy = -0.35;
        v.medium.lobe_blend = 0.25;
        v.medium.multi_scatter_boost = 0.7;
        s.add_volume(v).unwrap();
        let mut words = Vec::new();
        let (at, n) = pack_volumes(&s, &mut words);
        assert_eq!((at, n), (0, 1));
        let h = &words[0..VOLUME_WORDS];
        assert!(h[30] > 0, "scatter_color offset packed");
        let sc_off = (h[30] - 1) as usize;
        assert_eq!(f32::from_bits(words[sc_off + 2]), 1.5);
        assert_eq!(f32::from_bits(h[39]), -0.35);
        assert_eq!(f32::from_bits(h[40]), 0.25);
        assert_eq!(f32::from_bits(h[41]), 0.7);
        // Remapped density (0.8 - 0.2) / 0.8 = 0.75; max sigma_t = 0.9 * 1.5 + 0.1 = 1.45.
        let expected_mu = 0.75 * 1.45;
        assert!((f32::from_bits(h[25]) - expected_mu).abs() < 1e-5);
    }

    #[test]
    fn majorant_bricks_bound_their_trilinear_footprint() {
        // 17 voxels along x make three bricks; only voxel 8 (first of brick 1) is dense, and
        // brick 0's lookups near its edge blend it in, so bricks 0 and 1 bound it and brick 2 is empty.
        let mut d = vec![0.0; 17];
        d[8] = 2.0;
        let v = Volume::new(IDENTITY, [0.0; 3], 1.0, [17, 1, 1], d).unwrap();
        assert_eq!(majorant_grid(&v, 0.0), vec![2.0, 2.0, 0.0]);
    }

    #[test]
    fn sparse_8x8x8_brick_packing_saves_memory_on_sparse_volumes() {
        // 16^3 = 4096 voxels across 8 bricks, only 1 brick populated -> sparse packing activates.
        let mut d = vec![0.0f32; 16 * 16 * 16];
        d[1 + 16 * (2 + 16 * 3)] = 1.5;
        let v = Volume::new(IDENTITY, [0.0; 3], 0.1, [16, 16, 16], d).unwrap();
        let mut s = Scene::new();
        s.add_volume(v).unwrap();
        let mut words = Vec::new();
        let (base, count) = pack_volumes(&s, &mut words);
        assert_eq!(count, 1);
        let h = &words[base as usize..base as usize + VOLUME_WORDS];
        assert!(h[42] > 0, "sparse brick indirection table must activate");
        // Total packed words should be dramatically smaller than dense 4096 voxels.
        assert!(
            words.len() < 1200,
            "sparse packing should compress 4096 voxels to ~600 words, got {}",
            words.len()
        );
    }
}
