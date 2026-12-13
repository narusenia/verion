use crate::{Mesh, Transform};

/// Geometric primitive shape of a [`ParticleSet`].
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum ParticleShape {
    /// Camera-independent smooth 3D sphere.
    #[default]
    Sphere,
    /// Velocity-aligned smooth capsule (stretched along `vel` by `velocity_stretch`).
    Capsule,
}

/// One particle with per-particle HDR shading attributes.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Particle {
    pub pos: [f32; 3],
    pub radius: f32,
    pub vel: [f32; 3],
    /// Linear HDR albedo multiplier (unclamped `>= 0`).
    pub color: [f32; 3],
    /// Linear HDR additive self-emission radiance (unclamped `>= 0`).
    pub emission: [f32; 3],
    /// Normalized lifetime in `[0, 1]` (or `>= 0`).
    pub age_norm: f32,
    /// Per-particle opacity multiplier in `[0, 1]`.
    pub opacity: f32,
}

impl Default for Particle {
    fn default() -> Self {
        Self {
            pos: [0.0; 3],
            radius: 0.05,
            vel: [0.0; 3],
            color: [1.0; 3],
            emission: [0.0; 3],
            age_norm: 0.0,
            opacity: 1.0,
        }
    }
}

/// Packed per-instance HDR particle attributes read by Verion and Aerion shaders.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ParticleAttr {
    pub color: [f32; 3],
    pub opacity: f32,
    pub emission: [f32; 3],
    pub age_norm: f32,
}

impl From<&Particle> for ParticleAttr {
    fn from(p: &Particle) -> Self {
        Self {
            color: p
                .color
                .map(|c| if c.is_finite() { c.max(0.0) } else { 0.0 }),
            opacity: if p.opacity.is_finite() {
                p.opacity.clamp(0.0, 1.0)
            } else {
                1.0
            },
            emission: p
                .emission
                .map(|c| if c.is_finite() { c.max(0.0) } else { 0.0 }),
            age_norm: if p.age_norm.is_finite() {
                p.age_norm.max(0.0)
            } else {
                0.0
            },
        }
    }
}

/// A set of particles sharing one base [`crate::MaterialId`] and shape, each carrying independent
/// FP32 HDR color, emission, opacity, radius, and velocity-stretch orientation.
#[derive(Clone, Debug, PartialEq)]
pub struct ParticleSet {
    pub material: crate::MaterialId,
    pub shape: ParticleShape,
    /// Elongation factor along velocity in seconds of motion (`0` = no stretch).
    pub velocity_stretch: f32,
    pub particles: Vec<Particle>,
}

/// Builds a smooth unit-radius UV-mapped sphere mesh (low triangle count, smooth vertex normals)
/// shared across every sphere particle instance in the scene.
pub(crate) fn unit_sphere_mesh() -> Mesh {
    let segs = 12usize;
    let rings = 6usize;
    let mut positions = Vec::with_capacity((rings + 1) * (segs + 1));
    let mut normals = Vec::with_capacity((rings + 1) * (segs + 1));
    let mut uvs = Vec::with_capacity((rings + 1) * (segs + 1));
    let mut indices = Vec::with_capacity(rings * segs * 6);

    for r in 0..=rings {
        let v = r as f32 / rings as f32;
        let theta = v * std::f32::consts::PI;
        let sin_t = theta.sin();
        let cos_t = theta.cos();
        for s in 0..=segs {
            let u = s as f32 / segs as f32;
            let phi = u * std::f32::consts::TAU;
            let n = [sin_t * phi.cos(), cos_t, sin_t * phi.sin()];
            positions.push(n);
            normals.push(n);
            uvs.push([u, v]);
        }
    }
    let row = (segs + 1) as u32;
    for r in 0..rings as u32 {
        for s in 0..segs as u32 {
            let a = r * row + s;
            let b = a + 1;
            let c = a + row;
            let d = c + 1;
            if r > 0 {
                indices.extend_from_slice(&[a, c, b]);
            }
            if r + 1 < rings as u32 {
                indices.extend_from_slice(&[b, c, d]);
            }
        }
    }
    Mesh::new(positions, Some(normals), Some(uvs), indices).expect("valid unit sphere mesh")
}

/// Builds a smooth unit-radius capsule centered at the origin along the Y axis (total height = 2
/// when unstretched, scaled along Y by velocity stretch).
pub(crate) fn unit_capsule_mesh() -> Mesh {
    let segs = 12usize;
    let hemi_rings = 3usize;
    let total_rings = hemi_rings * 2 + 1; // top hemisphere + cylinder seam + bottom hemisphere
    let mut positions = Vec::with_capacity((total_rings + 1) * (segs + 1));
    let mut normals = Vec::with_capacity((total_rings + 1) * (segs + 1));
    let mut uvs = Vec::with_capacity((total_rings + 1) * (segs + 1));
    let mut indices = Vec::with_capacity(total_rings * segs * 6);

    let half_cyl = 0.5f32;
    for r in 0..=total_rings {
        let (y_off, theta) = if r <= hemi_rings {
            let f = r as f32 / hemi_rings as f32;
            (half_cyl, f * std::f32::consts::FRAC_PI_2)
        } else {
            let f = (r - hemi_rings - 1) as f32 / hemi_rings as f32;
            (
                -half_cyl,
                std::f32::consts::FRAC_PI_2 + f * std::f32::consts::FRAC_PI_2,
            )
        };
        let sin_t = theta.sin();
        let cos_t = theta.cos();
        let v = r as f32 / total_rings as f32;
        for s in 0..=segs {
            let u = s as f32 / segs as f32;
            let phi = u * std::f32::consts::TAU;
            let nx = sin_t * phi.cos();
            let ny = cos_t;
            let nz = sin_t * phi.sin();
            positions.push([nx, ny + y_off, nz]);
            normals.push([nx, ny, nz]);
            uvs.push([u, v]);
        }
    }
    let row = (segs + 1) as u32;
    for r in 0..total_rings as u32 {
        for s in 0..segs as u32 {
            let a = r * row + s;
            let b = a + 1;
            let c = a + row;
            let d = c + 1;
            if r > 0 {
                indices.extend_from_slice(&[a, c, b]);
            }
            if r + 1 < total_rings as u32 {
                indices.extend_from_slice(&[b, c, d]);
            }
        }
    }
    Mesh::new(positions, Some(normals), Some(uvs), indices).expect("valid unit capsule mesh")
}

/// Builds the 3x4 affine world transform for one particle.
///
/// For `Sphere` with `velocity_stretch == 0`, returns a uniform scale at `pos`.
/// For `Capsule` or `velocity_stretch > 0`, aligns local `+Y` with `vel` and stretches along `+Y`.
pub fn particle_transform(p: &Particle, shape: ParticleShape, velocity_stretch: f32) -> Transform {
    let r = if p.radius.is_finite() {
        p.radius.max(1e-5)
    } else {
        1e-5
    };
    let stretch = if velocity_stretch.is_finite() {
        velocity_stretch.max(0.0)
    } else {
        0.0
    };
    let speed = (p.vel[0] * p.vel[0] + p.vel[1] * p.vel[1] + p.vel[2] * p.vel[2]).sqrt();
    let use_orient = shape == ParticleShape::Capsule || (stretch > 0.0 && speed > 1e-4);
    if !use_orient || speed <= 1e-5 {
        return [
            [r, 0.0, 0.0, p.pos[0]],
            [0.0, r, 0.0, p.pos[1]],
            [0.0, 0.0, r, p.pos[2]],
        ];
    }
    let ay = [p.vel[0] / speed, p.vel[1] / speed, p.vel[2] / speed];
    let up = if ay[1].abs() < 0.99 {
        [0.0f32, 1.0, 0.0]
    } else {
        [1.0f32, 0.0, 0.0]
    };
    let ax = normalize3(cross3(up, ay));
    let az = normalize3(cross3(ax, ay));
    let ry = r + speed * stretch * 0.5;
    [
        [ax[0] * r, ay[0] * ry, az[0] * r, p.pos[0]],
        [ax[1] * r, ay[1] * ry, az[1] * r, p.pos[1]],
        [ax[2] * r, ay[2] * ry, az[2] * r, p.pos[2]],
    ]
}

fn cross3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

fn normalize3(v: [f32; 3]) -> [f32; 3] {
    let l = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt();
    if l > 1e-8 {
        [v[0] / l, v[1] / l, v[2] / l]
    } else {
        [1.0, 0.0, 0.0]
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn unit_meshes_are_valid_and_smooth() {
        let s = unit_sphere_mesh();
        assert!(s.positions().len() >= 40 && !s.indices().is_empty());
        assert!(s.normals().is_some());
        let c = unit_capsule_mesh();
        assert!(c.positions().len() >= 60 && !c.indices().is_empty());
        assert!(c.normals().is_some());
    }

    #[test]
    fn capsule_transform_stretches_along_velocity() {
        let p = Particle {
            pos: [1.0, 2.0, 3.0],
            radius: 0.1,
            vel: [10.0, 0.0, 0.0],
            ..Default::default()
        };
        let xf = particle_transform(&p, ParticleShape::Capsule, 0.1);
        // Column 1 is local +Y, which aligns with +X and stretches to r + 0.5 * speed * stretch = 0.6.
        assert!((xf[0][1] - 0.6).abs() < 1e-5, "{xf:?}");
        assert!((xf[0][3] - 1.0).abs() < 1e-5);
        assert!((xf[1][3] - 2.0).abs() < 1e-5);
        assert!((xf[2][3] - 3.0).abs() < 1e-5);
    }
}
