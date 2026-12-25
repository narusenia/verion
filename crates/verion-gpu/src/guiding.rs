//! GPU Online Spatial-Hash Path Guiding (unbiased defensive BSDF + Guiding MIS).
//!
//! Double-buffered 16,384-cell spatial hash table where each cell stores an 8x8 = 64-bin
//! equal-area octahedral directional distribution (Clarberg / pbrt-v4 equal-area square-to-sphere
//! mapping, exact constant Jacobian `1 / (4 pi)`). Read half is strictly frozen from prior
//! iterations so guiding remains 100% unbiased even in Reference mode.

use std::f32::consts::PI;

/// Number of spatial hash cells (power of two, ~5 MB per half -> fits in Apple Silicon L2).
pub const GUIDE_CELLS: usize = 16_384;
/// Directional resolution per axis (8 x 8 = 64 equal-area bins per cell).
pub const GUIDE_OCT_RES: usize = 8;
pub const GUIDE_BINS: usize = GUIDE_OCT_RES * GUIDE_OCT_RES;
/// Words per cell: 64 bins + 8 row marginal sums + 1 total/count + 1 tag + 2 pad = 76 words (304 B).
pub const GUIDE_CELL_WORDS: usize = 76;
/// Words per half of the double-buffered guiding table.
pub const GUIDE_HALF_WORDS: usize = GUIDE_CELLS * GUIDE_CELL_WORDS;
/// Total u32 words in `guideGrid` (both halves, ~9.96 MB).
pub const GUIDE_TOTAL_WORDS: usize = 2 * GUIDE_HALF_WORDS;
/// Byte size of the `guideGrid` GPU buffer.
pub const GUIDE_BYTES: usize = GUIDE_TOTAL_WORDS * size_of::<u32>();
/// Uniform parameters for `guide_resolve.slang` (4 u32 words: writeHalf, readHalf, minSamples, pad).
pub const GUIDE_RESOLVE_PARAMS_WORDS: usize = 4;

/// Computes inverse spatial voxel size from the scene bounding extent (target ~24 cells across
/// the scene so indoor rooms resolve distinct spatial regions without sparse hash misses).
pub fn inv_cell_size(scene_extent: f32) -> f32 {
    let cell = (scene_extent / 24.0).clamp(0.02, 20.0);
    1.0 / cell
}

/// CPU mirror of `equalAreaSquareToSphere` (Clarberg 2008 / pbrt-v4): maps `[0, 1]^2` to unit
/// sphere with exact constant Jacobian `4 pi`.
pub fn equal_area_square_to_sphere(uv: [f32; 2]) -> [f32; 3] {
    let u = 2.0 * uv[0] - 1.0;
    let v = 2.0 * uv[1] - 1.0;
    let up = u.abs();
    let vp = v.abs();
    let signed_dist = 1.0 - (up + vp);
    let d = signed_dist.abs();
    let r = 1.0 - d;
    let phi = if r == 0.0 {
        1.0
    } else {
        ((vp - up) / r + 1.0) * (PI * 0.25)
    };
    let z = (1.0 - r * r).copysign(signed_dist);
    let (sin_phi, cos_phi) = phi.sin_cos();
    let rad = r * (2.0 - r * r).max(0.0).sqrt();
    let x = cos_phi.abs().copysign(u) * rad;
    let y = sin_phi.abs().copysign(v) * rad;
    [x, y, z]
}

/// Inverse of `equal_area_square_to_sphere`: maps unit vector to `[0, 1]^2`.
pub fn equal_area_sphere_to_square(d: [f32; 3]) -> [f32; 2] {
    let x = d[0].abs();
    let y = d[1].abs();
    let z = d[2].abs();
    let r = (1.0 - z.min(1.0)).max(0.0).sqrt();
    let a = x.max(y);
    let b = x.min(y);
    let b = if a == 0.0 { 0.0 } else { b / a };
    // Exact atan(b) * (2 / PI)
    let mut phi = b.atan() * (2.0 / PI);
    if x < y {
        phi = 1.0 - phi;
    }
    let mut v = phi * r;
    let mut u = r - v;
    if d[2] < 0.0 {
        let tmp = u;
        u = 1.0 - v;
        v = 1.0 - tmp;
    }
    u = u.copysign(d[0]);
    v = v.copysign(d[1]);
    [0.5 * (u + 1.0), 0.5 * (v + 1.0)]
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn equal_area_mapping_round_trips_and_is_area_preserving() {
        let n = 32;
        let mut max_err = 0.0f32;
        let mut mean_z2 = 0.0f64;
        for j in 0..n {
            for i in 0..n {
                let uv = [(i as f32 + 0.5) / n as f32, (j as f32 + 0.5) / n as f32];
                let dir = equal_area_square_to_sphere(uv);
                let len = (dir[0] * dir[0] + dir[1] * dir[1] + dir[2] * dir[2]).sqrt();
                assert!((len - 1.0).abs() < 1e-5);
                let uv2 = equal_area_sphere_to_square(dir);
                max_err = max_err
                    .max((uv[0] - uv2[0]).abs())
                    .max((uv[1] - uv2[1]).abs());
                mean_z2 += f64::from(dir[2] * dir[2]);
            }
        }
        assert!(max_err < 1e-4, "round-trip error {max_err}");
        // For uniform area on the unit sphere, E[z^2] = 1/3.
        mean_z2 /= (n * n) as f64;
        assert!(
            (mean_z2 - 1.0 / 3.0).abs() < 5e-3,
            "expected E[z^2]=1/3 for equal-area mapping, got {mean_z2}"
        );
    }
}
