//! Heterogeneous volumetric media (`VolumeGrid`): dense 3D density and optional RGB emission
//! grids with world-space bounding boxes and Henyey-Greenstein phase parameters.

use std::fmt;

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum VolumeError {
    ZeroDimension,
    LengthMismatch {
        field: &'static str,
        expected: usize,
        actual: usize,
    },
    InvalidBounds,
}

impl fmt::Display for VolumeError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::ZeroDimension => write!(f, "volume grid dimensions must all be >= 1"),
            Self::LengthMismatch {
                field,
                expected,
                actual,
            } => write!(
                f,
                "volume grid `{field}` has {actual} voxels, expected {expected}"
            ),
            Self::InvalidBounds => write!(f, "volume bounds_max must be strictly > bounds_min"),
        }
    }
}

impl std::error::Error for VolumeError {}

/// A 3D heterogeneous participating medium in world space.
///
/// Voxels are indexed row-major as `x + dims[0] * (y + dims[1] * z)` covering
/// `[bounds_min, bounds_max]` with trilinear interpolation.
#[derive(Clone, Debug, PartialEq)]
pub struct VolumeGrid {
    pub dims: [u32; 3],
    pub bounds_min: [f32; 3],
    pub bounds_max: [f32; 3],
    /// Extinction density field `>= 0` (multiplied by `density_scale` to give `sigma_t` in `m^-1`).
    pub density: Vec<f32>,
    /// Optional volumetric emission field in linear RGB (multiplied by `emission_scale`).
    pub emission: Option<Vec<[f32; 3]>>,
    /// Single-scattering albedo `sigma_s / sigma_t` in `[0, 1]^3`.
    pub albedo: [f32; 3],
    /// Henyey-Greenstein phase asymmetry `g` in `[-0.95, 0.95]` (`> 0` forward scattering).
    pub anisotropy: f32,
    /// Global multiplier for `density`.
    pub density_scale: f32,
    /// Global multiplier for `emission`.
    pub emission_scale: f32,
}

impl VolumeGrid {
    pub fn new(
        dims: [u32; 3],
        bounds_min: [f32; 3],
        bounds_max: [f32; 3],
        density: Vec<f32>,
        emission: Option<Vec<[f32; 3]>>,
    ) -> Result<Self, VolumeError> {
        if dims[0] == 0 || dims[1] == 0 || dims[2] == 0 {
            return Err(VolumeError::ZeroDimension);
        }
        for a in 0..3 {
            if !bounds_min[a].is_finite()
                || !bounds_max[a].is_finite()
                || bounds_max[a] <= bounds_min[a]
            {
                return Err(VolumeError::InvalidBounds);
            }
        }
        let expected = dims[0] as usize * dims[1] as usize * dims[2] as usize;
        if density.len() != expected {
            return Err(VolumeError::LengthMismatch {
                field: "density",
                expected,
                actual: density.len(),
            });
        }
        if let Some(ref em) = emission
            && em.len() != expected
        {
            return Err(VolumeError::LengthMismatch {
                field: "emission",
                expected,
                actual: em.len(),
            });
        }
        Ok(Self {
            dims,
            bounds_min,
            bounds_max,
            density,
            emission,
            albedo: [0.9, 0.9, 0.9],
            anisotropy: 0.0,
            density_scale: 1.0,
            emission_scale: 1.0,
        })
    }

    /// Creates a uniform (homogeneous) slab volume for exact Beer-Lambert verification or fog boxes.
    pub fn homogeneous(
        bounds_min: [f32; 3],
        bounds_max: [f32; 3],
        sigma_t: f32,
        albedo: [f32; 3],
        anisotropy: f32,
    ) -> Result<Self, VolumeError> {
        let mut v = Self::new([1, 1, 1], bounds_min, bounds_max, vec![1.0], None)?;
        v.density_scale = sigma_t.max(0.0);
        v.albedo = albedo;
        v.anisotropy = anisotropy.clamp(-0.95, 0.95);
        Ok(v)
    }

    /// Generates a billowy multi-octave cumulus cloud volume inside `[bounds_min, bounds_max]`.
    pub fn procedural_cloud(
        dims: [u32; 3],
        bounds_min: [f32; 3],
        bounds_max: [f32; 3],
        density_scale: f32,
        seed: u32,
    ) -> Result<Self, VolumeError> {
        let (nx, ny, nz) = (dims[0] as usize, dims[1] as usize, dims[2] as usize);
        let mut density = vec![0.0f32; nx * ny * nz];
        for z in 0..nz {
            let wz = (z as f32 + 0.5) / nz as f32 * 2.0 - 1.0;
            for y in 0..ny {
                let wy = (y as f32 + 0.5) / ny as f32 * 2.0 - 1.0;
                for x in 0..nx {
                    let wx = (x as f32 + 0.5) / nx as f32 * 2.0 - 1.0;
                    // Multi-lobe cumulus base silhouette (flatter bottom, puffy domes on top).
                    let d0 = length3([wx * 0.95, (wy + 0.15) * 1.35, wz * 1.05]);
                    let d1 = length3([(wx - 0.36) * 1.35, (wy - 0.12) * 1.35, (wz + 0.12) * 1.35]);
                    let d2 = length3([(wx + 0.38) * 1.4, (wy - 0.05) * 1.45, (wz - 0.14) * 1.4]);
                    let d3 = length3([wx * 1.55, (wy - 0.32) * 1.3, (wz + 0.05) * 1.5]);
                    let r = d0.min(d1).min(d2).min(d3);
                    let base_shape = (1.0 - r).clamp(0.0, 1.0);
                    // Flat cumulus underside cut.
                    let bottom_fade = ((wy + 0.62) / 0.25).clamp(0.0, 1.0);
                    let shape = base_shape * bottom_fade;
                    if shape > 0.0 {
                        let n = fbm3([wx * 2.6, wy * 2.6, wz * 2.6], seed, 5);
                        let billow = 1.0
                            - (fbm3([wx * 5.2 + 3.1, wy * 5.2, wz * 5.2 - 1.7], seed + 17, 4)
                                * 2.0
                                - 1.0)
                                .abs();
                        let fine =
                            fbm3([wx * 10.5 - 2.4, wy * 10.5 + 1.3, wz * 10.5], seed + 53, 3);
                        let eroded = (shape * 1.45
                            - (1.0 - n) * 0.56
                            - (1.0 - billow) * 0.24
                            - (1.0 - fine) * 0.10)
                            .max(0.0);
                        // Smooth border falloff so trilinear interpolation never clips at the AABB edge.
                        let border = (1.0 - wx.abs().max(wy.abs()).max(wz.abs())) * 8.0;
                        let val =
                            (eroded * 2.2).clamp(0.0, 1.0).powf(0.85) * border.clamp(0.0, 1.0);
                        density[x + nx * (y + ny * z)] = val;
                    }
                }
            }
        }
        let mut v = Self::new(dims, bounds_min, bounds_max, density, None)?;
        v.albedo = [0.96, 0.96, 0.97];
        v.anisotropy = 0.55;
        v.density_scale = density_scale.max(0.0);
        Ok(v)
    }

    /// Generates a rising fire-and-smoke plume with physical Planck blackbody emission at the core.
    pub fn procedural_plume(
        dims: [u32; 3],
        bounds_min: [f32; 3],
        bounds_max: [f32; 3],
        density_scale: f32,
        emission_scale: f32,
        seed: u32,
    ) -> Result<Self, VolumeError> {
        let (nx, ny, nz) = (dims[0] as usize, dims[1] as usize, dims[2] as usize);
        let mut density = vec![0.0f32; nx * ny * nz];
        let mut emission = vec![[0.0f32; 3]; nx * ny * nz];
        for z in 0..nz {
            let wz = (z as f32 + 0.5) / nz as f32 * 2.0 - 1.0;
            for y in 0..ny {
                let h = (y as f32 + 0.5) / ny as f32; // [0, 1] bottom to top
                for x in 0..nx {
                    let wx = (x as f32 + 0.5) / nx as f32 * 2.0 - 1.0;
                    // Swirl displacement that widens and curls as the plume rises.
                    let n1 = fbm3([wx * 2.8, h * 3.6 - 0.8, wz * 2.8], seed, 5) * 2.0 - 1.0;
                    let n2 =
                        fbm3([wx * 2.8 + 5.2, h * 3.6, wz * 2.8 - 3.7], seed + 31, 5) * 2.0 - 1.0;
                    let sx = wx + n1 * (0.28 + 0.36 * h);
                    let sz = wz + n2 * (0.28 + 0.36 * h);
                    let rad = (sx * sx + sz * sz).sqrt();
                    let radius_profile = 0.36 + 0.46 * h.powf(0.75);
                    let radial = (1.0 - rad / radius_profile).clamp(0.0, 1.0);
                    let vertical = (h * 7.0).clamp(0.0, 1.0) * ((1.0 - h) * 3.2).clamp(0.0, 1.0);
                    let billow = fbm3([wx * 5.8, h * 6.5, wz * 5.8], seed + 73, 4);
                    let smoke_raw = (radial * vertical * 1.65 - (1.0 - billow) * 0.42).max(0.0);
                    let smoke = (smoke_raw * 2.0).clamp(0.0, 1.0);

                    let idx = x + nx * (y + ny * z);
                    density[idx] = smoke;

                    // Hot turbulent flame tongues near the lower half of the plume.
                    let core_r = (sx * sx + sz * sz).sqrt() / (0.34 * (1.0 - 0.55 * h).max(0.16));
                    let core_h = ((0.64 - h) / 0.56).clamp(0.0, 1.0) * (h * 12.0).clamp(0.0, 1.0);
                    let flame_turb = fbm3([wx * 7.0, h * 8.0, wz * 7.0], seed + 109, 3);
                    let heat =
                        ((1.0 - core_r).clamp(0.0, 1.0) * core_h * (0.45 + 1.05 * flame_turb))
                            .clamp(0.0, 1.0);
                    if heat > 0.12 {
                        let temp_k = 1400.0 + heat * 2800.0;
                        let intensity = ((heat - 0.12) / 0.88).powf(1.8);
                        let col = blackbody_rgb(temp_k);
                        emission[idx] =
                            [col[0] * intensity, col[1] * intensity, col[2] * intensity];
                    }
                }
            }
        }
        let mut v = Self::new(dims, bounds_min, bounds_max, density, Some(emission))?;
        v.albedo = [0.42, 0.40, 0.40];
        v.anisotropy = 0.25;
        v.density_scale = density_scale.max(0.0);
        v.emission_scale = emission_scale.max(0.0);
        Ok(v)
    }
}

/// Physically inspired linear sRGB color for a Planckian blackbody radiator at `kelvin` K
/// (normalized so maximum channel is `1.0`).
pub fn blackbody_rgb(kelvin: f32) -> [f32; 3] {
    let t = kelvin.clamp(800.0, 15000.0);
    // Approximate Planck spectral radiance at red (650nm), green (540nm), blue (460nm).
    let planck = |wl_m: f64| -> f64 {
        let c2 = 1.438_776_877e-2; // h*c / k_B in m*K
        let x = c2 / (wl_m * f64::from(t));
        1.0 / (wl_m.powi(5) * x.exp_m1())
    };
    let r = planck(650e-9);
    let g = planck(540e-9);
    let b = planck(460e-9);
    let m = r.max(g).max(b).max(1e-30);
    [(r / m) as f32, (g / m) as f32, (b / m) as f32]
}

fn length3(v: [f32; 3]) -> f32 {
    (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt()
}

fn hash3(x: i32, y: i32, z: i32, seed: u32) -> f32 {
    let mut h = (x as u32)
        .wrapping_mul(374_761_393)
        .wrapping_add((y as u32).wrapping_mul(668_265_263))
        .wrapping_add((z as u32).wrapping_mul(2_147_483_647))
        .wrapping_add(seed.wrapping_mul(1_597_334_677));
    h = (h ^ (h >> 13)).wrapping_mul(1_274_126_177);
    h ^= h >> 16;
    (h & 0x00FF_FFFF) as f32 / 16_777_216.0
}

fn value_noise3(p: [f32; 3], seed: u32) -> f32 {
    let ix = p[0].floor() as i32;
    let iy = p[1].floor() as i32;
    let iz = p[2].floor() as i32;
    let fx = p[0] - ix as f32;
    let fy = p[1] - iy as f32;
    let fz = p[2] - iz as f32;
    let sx = fx * fx * (3.0 - 2.0 * fx);
    let sy = fy * fy * (3.0 - 2.0 * fy);
    let sz = fz * fz * (3.0 - 2.0 * fz);
    let lerp = |a: f32, b: f32, t: f32| a + (b - a) * t;
    let c000 = hash3(ix, iy, iz, seed);
    let c100 = hash3(ix + 1, iy, iz, seed);
    let c010 = hash3(ix, iy + 1, iz, seed);
    let c110 = hash3(ix + 1, iy + 1, iz, seed);
    let c001 = hash3(ix, iy, iz + 1, seed);
    let c101 = hash3(ix + 1, iy, iz + 1, seed);
    let c011 = hash3(ix, iy + 1, iz + 1, seed);
    let c111 = hash3(ix + 1, iy + 1, iz + 1, seed);
    let x00 = lerp(c000, c100, sx);
    let x10 = lerp(c010, c110, sx);
    let x01 = lerp(c001, c101, sx);
    let x11 = lerp(c011, c111, sx);
    lerp(lerp(x00, x10, sy), lerp(x01, x11, sy), sz)
}

fn fbm3(mut p: [f32; 3], seed: u32, octaves: u32) -> f32 {
    let mut sum = 0.0;
    let mut amp = 0.5;
    let mut norm = 0.0;
    for o in 0..octaves {
        sum += amp * value_noise3(p, seed.wrapping_add(o * 101));
        norm += amp;
        p = [p[0] * 2.03 + 1.7, p[1] * 2.03 - 2.3, p[2] * 2.03 + 0.9];
        amp *= 0.5;
    }
    if norm > 0.0 { sum / norm } else { 0.0 }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn cloud_and_plume_generators_produce_valid_bounded_fields() {
        let cloud =
            VolumeGrid::procedural_cloud([16, 16, 16], [-1.0, 0.0, -1.0], [1.0, 2.0, 1.0], 4.0, 7)
                .unwrap();
        assert!(cloud.density.iter().any(|&d| d > 0.1));
        assert!(cloud.density.iter().all(|&d| d.is_finite() && d >= 0.0));

        let plume = VolumeGrid::procedural_plume(
            [16, 24, 16],
            [-1.0, 0.0, -1.0],
            [1.0, 3.0, 1.0],
            5.0,
            12.0,
            11,
        )
        .unwrap();
        let em = plume.emission.as_ref().unwrap();
        assert!(em.iter().any(|c| c[0] > 0.1));
    }

    #[test]
    fn blackbody_shifts_from_warm_red_to_cool_blue() {
        let warm = blackbody_rgb(1800.0);
        let cool = blackbody_rgb(10000.0);
        assert!(warm[0] > warm[2] * 5.0);
        assert!(cool[2] > cool[0]);
    }
}
