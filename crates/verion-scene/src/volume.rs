use std::fmt;

use crate::Transform;

/// Most voxels one grid may hold, so every grid word stays addressable with 32 bits on the GPU.
pub const MAX_VOXELS: u64 = 1 << 26;

/// What fills a [`Volume`]: per unit of density, coefficients in 1 / world unit.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Medium {
    /// Scattering coefficient sigma_s per unit density (rgb).
    pub scattering: [f32; 3],
    /// Absorption coefficient sigma_a per unit density (rgb).
    pub absorption: [f32; 3],
    /// Henyey-Greenstein g in (-1, 1): 0 isotropic, > 0 forward scattering.
    pub anisotropy: f32,
    /// Multiplies the density grid (and so both coefficients).
    pub density_scale: f32,
    /// Blackbody emission from the temperature grid: radiance per world unit of
    /// `blackbody_intensity * color(T) * (T / 1000 K)^4`, with `T = temperature * temperature_scale` in
    /// kelvin and `color(T)` the Planck spectrum in linear Rec.709 scaled to luminance 1. 0 = off.
    pub blackbody_intensity: f32,
    /// Grid temperature to kelvin.
    pub temperature_scale: f32,
    /// Multiplies the emission grid (radiance per world unit, rgb).
    pub emission_scale: f32,
    /// Multiplies the blackbody emission spectrum (rgb, >= 0) for art-directed fire/plasma tints.
    pub blackbody_tint: [f32; 3],
    /// Constant kelvin offset added to `temperature * temperature_scale` before blackbody evaluation.
    pub temperature_offset: f32,
    /// Density curve remap `[min, max, gamma, bias]`; `[0.0, 1.0, 1.0, 0.0]` is exact identity.
    pub density_remap: [f32; 4],
    /// Emission curve remap `[min, max, gamma, bias]`; `[0.0, 1.0, 1.0, 0.0]` is exact identity.
    pub emission_remap: [f32; 4],
    /// Secondary Henyey-Greenstein lobe g in (-1, 1) for dual-lobe cloud phase functions.
    pub back_anisotropy: f32,
    /// Blend weight in `[0, 1]` of `back_anisotropy` relative to `anisotropy` (`0` = single lobe).
    pub lobe_blend: f32,
    /// Multi-scatter cloud approximation lift in `[0, 2]` (`0` = off).
    pub multi_scatter_boost: f32,
}

impl Default for Medium {
    /// Grey smoke: albedo 0.9 with an optical thickness of 1 per world unit at density 1.
    fn default() -> Self {
        Self {
            scattering: [0.9; 3],
            absorption: [0.1; 3],
            anisotropy: 0.0,
            density_scale: 1.0,
            blackbody_intensity: 0.0,
            temperature_scale: 1.0,
            emission_scale: 1.0,
            blackbody_tint: [1.0; 3],
            temperature_offset: 0.0,
            density_remap: [0.0, 1.0, 1.0, 0.0],
            emission_remap: [0.0, 1.0, 1.0, 0.0],
            back_anisotropy: 0.0,
            lobe_blend: 0.0,
            multi_scatter_boost: 0.0,
        }
    }
}

/// A heterogeneous participating medium (smoke, fire) on a dense voxel grid.
///
/// The grid spans `origin .. origin + resolution * voxel_size` in object space and `transform`
/// places it in the world. Each value sits at its voxel's center and is filtered trilinearly;
/// outside the box the medium is empty. Grids are x fastest, then y, then z.
/// Overlapping volumes add up. Surfaces inside or behind a volume need no setup.
#[derive(Clone, Debug, PartialEq)]
pub struct Volume {
    /// Object-to-world.
    pub transform: Transform,
    pub origin: [f32; 3],
    /// Edge length of one cubic voxel in object units.
    pub voxel_size: f32,
    pub resolution: [u32; 3],
    /// Density per voxel, >= 0.
    pub density: Vec<f32>,
    /// Temperature per voxel (>= 0), for blackbody emission.
    pub temperature: Option<Vec<f32>>,
    /// Emitted radiance per world unit per voxel (rgb, >= 0).
    pub emission: Option<Vec<[f32; 3]>>,
    /// Per-voxel scattering color multiplier (rgb, >= 0) for colored smoke/pyro volumes.
    pub scatter_color: Option<Vec<[f32; 3]>>,
    pub medium: Medium,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum VolumeError {
    /// A resolution axis is 0, or the grid has more than [`MAX_VOXELS`] voxels.
    Resolution,
    /// A grid's length is not the voxel count.
    GridLength(&'static str),
    /// A grid holds a negative, NaN or infinite value.
    GridValue(&'static str),
    /// A medium or placement parameter is out of range.
    Parameter(&'static str),
}

impl fmt::Display for VolumeError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Resolution => write!(f, "volume resolution must be 1..={MAX_VOXELS} voxels"),
            Self::GridLength(g) => write!(f, "volume {g} grid length is not the voxel count"),
            Self::GridValue(g) => write!(f, "volume {g} grid has a negative or non-finite value"),
            Self::Parameter(p) => write!(f, "volume {p} is out of range"),
        }
    }
}

impl std::error::Error for VolumeError {}

fn non_negative(v: f32) -> bool {
    v.is_finite() && v >= 0.0
}

impl Volume {
    /// A volume with the default medium and no emission.
    pub fn new(
        transform: Transform,
        origin: [f32; 3],
        voxel_size: f32,
        resolution: [u32; 3],
        density: Vec<f32>,
    ) -> Result<Self, VolumeError> {
        let v = Self {
            transform,
            origin,
            voxel_size,
            resolution,
            density,
            temperature: None,
            emission: None,
            scatter_color: None,
            medium: Medium::default(),
        };
        v.validate()?;
        Ok(v)
    }

    pub fn voxel_count(&self) -> usize {
        self.resolution.iter().map(|&r| r as usize).product()
    }

    /// Checks everything a renderer relies on; `Scene::add_volume` and `set_volume` call it.
    pub fn validate(&self) -> Result<(), VolumeError> {
        let n: u64 = self.resolution.iter().map(|&r| u64::from(r)).product();
        if n == 0 || n > MAX_VOXELS {
            return Err(VolumeError::Resolution);
        }
        let n = n as usize;
        if self.density.len() != n {
            return Err(VolumeError::GridLength("density"));
        }
        if !self.density.iter().all(|&d| non_negative(d)) {
            return Err(VolumeError::GridValue("density"));
        }
        if let Some(t) = &self.temperature {
            if t.len() != n {
                return Err(VolumeError::GridLength("temperature"));
            }
            if !t.iter().all(|&v| non_negative(v)) {
                return Err(VolumeError::GridValue("temperature"));
            }
        }
        if let Some(e) = &self.emission {
            if e.len() != n {
                return Err(VolumeError::GridLength("emission"));
            }
            if !e.iter().flatten().all(|&v| non_negative(v)) {
                return Err(VolumeError::GridValue("emission"));
            }
        }
        if let Some(sc) = &self.scatter_color {
            if sc.len() != n {
                return Err(VolumeError::GridLength("scatter_color"));
            }
            if !sc.iter().flatten().all(|&v| non_negative(v)) {
                return Err(VolumeError::GridValue("scatter_color"));
            }
        }
        if !self.voxel_size.is_finite() || self.voxel_size <= 0.0 {
            return Err(VolumeError::Parameter("voxel_size"));
        }
        if !self
            .origin
            .iter()
            .chain(self.transform.iter().flatten())
            .all(|v| v.is_finite())
            || det3(&self.transform).abs() < 1e-12
        {
            return Err(VolumeError::Parameter("transform"));
        }
        let m = &self.medium;
        let coeffs = m.scattering.iter().chain(&m.absorption);
        if !coeffs.copied().all(non_negative) {
            return Err(VolumeError::Parameter("coefficients"));
        }
        if m.anisotropy.is_nan() || m.anisotropy.abs() >= 1.0 {
            return Err(VolumeError::Parameter("anisotropy"));
        }
        if m.back_anisotropy.is_nan() || m.back_anisotropy.abs() >= 1.0 {
            return Err(VolumeError::Parameter("back_anisotropy"));
        }
        if !m.lobe_blend.is_finite() || !(0.0..=1.0).contains(&m.lobe_blend) {
            return Err(VolumeError::Parameter("lobe_blend"));
        }
        if !m.multi_scatter_boost.is_finite() || !(0.0..=2.0).contains(&m.multi_scatter_boost) {
            return Err(VolumeError::Parameter("multi_scatter_boost"));
        }
        if !m.temperature_offset.is_finite() {
            return Err(VolumeError::Parameter("temperature_offset"));
        }
        if !m.blackbody_tint.iter().copied().all(non_negative) {
            return Err(VolumeError::Parameter("blackbody_tint"));
        }
        for (remap, name) in [
            (m.density_remap, "density_remap"),
            (m.emission_remap, "emission_remap"),
        ] {
            if !remap.iter().all(|v| v.is_finite())
                || remap[1] <= remap[0]
                || remap[2] <= 0.0
                || remap[3] < 0.0
            {
                return Err(VolumeError::Parameter(name));
            }
        }
        for (v, name) in [
            (m.density_scale, "density_scale"),
            (m.blackbody_intensity, "blackbody_intensity"),
            (m.temperature_scale, "temperature_scale"),
            (m.emission_scale, "emission_scale"),
        ] {
            if !non_negative(v) {
                return Err(VolumeError::Parameter(name));
            }
        }
        Ok(())
    }
}

fn det3(t: &Transform) -> f32 {
    t[0][0] * (t[1][1] * t[2][2] - t[1][2] * t[2][1])
        - t[0][1] * (t[1][0] * t[2][2] - t[1][2] * t[2][0])
        + t[0][2] * (t[1][0] * t[2][1] - t[1][1] * t[2][0])
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::IDENTITY;

    fn cube(n: u32) -> Volume {
        Volume::new(
            IDENTITY,
            [0.0; 3],
            1.0,
            [n; 3],
            vec![1.0; (n * n * n) as usize],
        )
        .unwrap()
    }

    #[test]
    fn rejects_bad_grids_and_parameters() {
        assert_eq!(
            Volume::new(IDENTITY, [0.0; 3], 1.0, [0, 1, 1], vec![]),
            Err(VolumeError::Resolution)
        );
        assert_eq!(
            Volume::new(IDENTITY, [0.0; 3], 1.0, [2, 1, 1], vec![1.0]),
            Err(VolumeError::GridLength("density"))
        );
        assert_eq!(
            Volume::new(IDENTITY, [0.0; 3], 1.0, [1, 1, 1], vec![f32::NAN]),
            Err(VolumeError::GridValue("density"))
        );
        assert_eq!(
            Volume::new(IDENTITY, [0.0; 3], 0.0, [1, 1, 1], vec![1.0]),
            Err(VolumeError::Parameter("voxel_size"))
        );
        let mut flat = IDENTITY;
        flat[2][2] = 0.0;
        assert_eq!(
            Volume::new(flat, [0.0; 3], 1.0, [1, 1, 1], vec![1.0]),
            Err(VolumeError::Parameter("transform"))
        );
        let mut v = cube(2);
        v.medium.anisotropy = 1.0;
        assert_eq!(v.validate(), Err(VolumeError::Parameter("anisotropy")));
        let mut v = cube(2);
        v.temperature = Some(vec![1.0; 7]);
        assert_eq!(v.validate(), Err(VolumeError::GridLength("temperature")));
        let mut v = cube(2);
        v.emission = Some(vec![[-1.0, 0.0, 0.0]; 8]);
        assert_eq!(v.validate(), Err(VolumeError::GridValue("emission")));
        let mut v = cube(2);
        v.medium.absorption[1] = -0.1;
        assert_eq!(v.validate(), Err(VolumeError::Parameter("coefficients")));
    }
}
