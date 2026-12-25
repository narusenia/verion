//! Cubic hair/fur curve primitives (`HairStrand`, `CurveSet`) with smooth Catmull-Rom
//! tessellation into hardware-raytraced tapered tubes carrying exact fiber tangents in UV `+V`.

use crate::{Mesh, MeshError};

/// One hair or fur strand defined by 3D control points and per-point fiber radii (in meters).
#[derive(Clone, Debug, PartialEq)]
pub struct HairStrand {
    pub points: Vec<[f32; 3]>,
    pub radii: Vec<f32>,
}

/// A collection of cubic hair/fur curves that tessellates into a single indexed `Mesh`
/// for full-speed Metal/Vulkan hardware BVH ray tracing with exact fiber tangents.
#[derive(Clone, Debug, PartialEq)]
pub struct CurveSet {
    pub strands: Vec<HairStrand>,
    /// Number of radial sides around each fiber cross-section (`>= 3`, default `4`).
    pub radial_segments: u32,
    /// Catmull-Rom subdivisions per control segment (`>= 1`, default `2`).
    pub subdivisions: u32,
}

impl CurveSet {
    pub fn new(strands: Vec<HairStrand>) -> Self {
        Self {
            strands,
            radial_segments: 4,
            subdivisions: 2,
        }
    }

    /// Generates a lush spherical hair/fur showcase ball with `strand_count` wavy tapered strands
    /// rooted on a sphere of radius `base_radius` and draped downward under gravity.
    pub fn procedural_hair_ball(
        center: [f32; 3],
        base_radius: f32,
        strand_count: usize,
        strand_length: f32,
        root_radius: f32,
        seed: u32,
    ) -> Self {
        let mut strands = Vec::with_capacity(strand_count);
        let golden = std::f32::consts::PI * (3.0 - 5.0f32.sqrt());
        for i in 0..strand_count {
            let t = (i as f32 + 0.5) / strand_count as f32;
            // Cover upper ~82% of the scalp sphere so strands cascade down gracefully.
            let y = 1.0 - t * 1.55;
            let r_xz = (1.0 - y * y).max(0.0).sqrt();
            let phi = golden * i as f32 + hash_f(i as u32, seed) * 0.15;
            let nx = r_xz * phi.cos();
            let ny = y;
            let nz = r_xz * phi.sin();

            let len_var = 0.78 + 0.44 * hash_f(i as u32 + 13, seed);
            let wave_phase = hash_f(i as u32 + 29, seed) * std::f32::consts::TAU;
            let wave_freq = 2.5 + 1.8 * hash_f(i as u32 + 47, seed);
            let wave_amp = 0.045 * strand_length * (0.6 + 0.8 * hash_f(i as u32 + 71, seed));

            let segs = 10usize;
            let mut pts = Vec::with_capacity(segs + 1);
            let mut radii = Vec::with_capacity(segs + 1);
            let mut pos = [
                center[0] + nx * base_radius,
                center[1] + ny * base_radius,
                center[2] + nz * base_radius,
            ];
            let mut dir = normalize3([nx, ny * 0.8 + 0.2, nz]);
            let side = normalize3([-nz, 0.0, nx]);
            let step = (strand_length * len_var) / segs as f32;
            for k in 0..=segs {
                let frac = k as f32 / segs as f32;
                let w =
                    (frac * wave_freq * std::f32::consts::PI + wave_phase).sin() * wave_amp * frac;
                pts.push([
                    pos[0] + side[0] * w,
                    pos[1] + side[1] * w,
                    pos[2] + side[2] * w,
                ]);
                // Smooth root-to-tip taper (thick root, crisp tapered tip).
                radii.push(root_radius * (1.0 - 0.82 * frac.powf(1.4)).max(0.0002));

                // Bend smoothly under gravity while staying outside the scalp sphere.
                dir = normalize3([dir[0] * 0.92, dir[1] * 0.92 - 0.34, dir[2] * 0.92]);
                pos = [
                    pos[0] + dir[0] * step,
                    pos[1] + dir[1] * step,
                    pos[2] + dir[2] * step,
                ];
                let rel = [pos[0] - center[0], pos[1] - center[1], pos[2] - center[2]];
                let d = len3(rel);
                if d < base_radius * 1.015 && d > 1e-6 {
                    let push = base_radius * 1.015 / d;
                    pos = [
                        center[0] + rel[0] * push,
                        center[1] + rel[1] * push,
                        center[2] + rel[2] * push,
                    ];
                }
            }
            strands.push(HairStrand { points: pts, radii });
        }
        Self {
            strands,
            radial_segments: 4,
            subdivisions: 2,
        }
    }

    /// Tessellates all strands into a single indexed `Mesh` where:
    /// - `uv.x` encodes fiber circumference `[0, 1]` (azimuthal lateral offset `h = cos(2pi*u)`),
    /// - `uv.y` runs strictly `[0, 1]` root-to-tip along the fiber axis so `dP/dv` is the exact
    ///   3D hair tangent `T` for Chiang (2016) hair shading!
    pub fn to_mesh(&self) -> Result<Mesh, MeshError> {
        let sides = self.radial_segments.max(3) as usize;
        let sub = self.subdivisions.max(1) as usize;
        let mut positions = Vec::new();
        let mut normals = Vec::new();
        let mut uvs = Vec::new();
        let mut indices = Vec::new();

        for strand in &self.strands {
            if strand.points.len() < 2 || strand.points.len() != strand.radii.len() {
                continue;
            }
            // Evaluate Catmull-Rom spline samples along this strand.
            let n_ctrl = strand.points.len();
            let mut samples_p = Vec::with_capacity((n_ctrl - 1) * sub + 1);
            let mut samples_r = Vec::with_capacity((n_ctrl - 1) * sub + 1);
            for seg in 0..(n_ctrl - 1) {
                let p0 = strand.points[seg.saturating_sub(1)];
                let p1 = strand.points[seg];
                let p2 = strand.points[seg + 1];
                let p3 = strand.points[(seg + 2).min(n_ctrl - 1)];
                let r1 = strand.radii[seg];
                let r2 = strand.radii[seg + 1];
                let steps = if seg + 1 == n_ctrl - 1 { sub + 1 } else { sub };
                for s in 0..steps {
                    let u = s as f32 / sub as f32;
                    samples_p.push(catmull_rom(p0, p1, p2, p3, u));
                    samples_r.push((r1 + (r2 - r1) * u).max(1e-5));
                }
            }

            let m = samples_p.len();
            if m < 2 {
                continue;
            }

            // Build parallel-transported orthonormal frames along the curve to prevent twisting.
            let mut tangents = Vec::with_capacity(m);
            for k in 0..m {
                let t = if k == 0 {
                    sub3(samples_p[1], samples_p[0])
                } else if k + 1 == m {
                    sub3(samples_p[m - 1], samples_p[m - 2])
                } else {
                    sub3(samples_p[k + 1], samples_p[k - 1])
                };
                tangents.push(normalize3(t));
            }

            let mut frame_n = any_perp(tangents[0]);
            let base_v = positions.len() as u32;
            let ring_stride = (sides + 1) as u32;

            for k in 0..m {
                let t = tangents[k];
                if k > 0 {
                    // Parallel transport previous normal onto the new normal plane.
                    let proj = sub3(frame_n, scale3(t, dot3(frame_n, t)));
                    frame_n = if len3(proj) > 1e-6 {
                        normalize3(proj)
                    } else {
                        any_perp(t)
                    };
                }
                let frame_b = cross3(t, frame_n);
                let v_coord = k as f32 / (m - 1) as f32;
                let r = samples_r[k];
                let center = samples_p[k];

                for s in 0..=sides {
                    let u_coord = s as f32 / sides as f32;
                    let ang = u_coord * std::f32::consts::TAU;
                    let (ca, sa) = (ang.cos(), ang.sin());
                    let n = normalize3([
                        frame_n[0] * ca + frame_b[0] * sa,
                        frame_n[1] * ca + frame_b[1] * sa,
                        frame_n[2] * ca + frame_b[2] * sa,
                    ]);
                    positions.push([
                        center[0] + n[0] * r,
                        center[1] + n[1] * r,
                        center[2] + n[2] * r,
                    ]);
                    normals.push(n);
                    uvs.push([u_coord, v_coord]);
                }
            }

            for k in 0..(m - 1) as u32 {
                let r0 = base_v + k * ring_stride;
                let r1 = r0 + ring_stride;
                for s in 0..sides as u32 {
                    let a = r0 + s;
                    let b = a + 1;
                    let c = r1 + s;
                    let d = c + 1;
                    // Winding produces outward normal consistent with `n = cross(dP/du, dP/dv)`.
                    indices.extend_from_slice(&[a, b, c, b, d, c]);
                }
            }
        }

        Mesh::new(positions, Some(normals), Some(uvs), indices)
    }
}

fn catmull_rom(p0: [f32; 3], p1: [f32; 3], p2: [f32; 3], p3: [f32; 3], t: f32) -> [f32; 3] {
    let t2 = t * t;
    let t3 = t2 * t;
    std::array::from_fn(|a| {
        0.5 * ((2.0 * p1[a])
            + (-p0[a] + p2[a]) * t
            + (2.0 * p0[a] - 5.0 * p1[a] + 4.0 * p2[a] - p3[a]) * t2
            + (-p0[a] + 3.0 * p1[a] - 3.0 * p2[a] + p3[a]) * t3)
    })
}

fn hash_f(mut x: u32, seed: u32) -> f32 {
    x = x
        .wrapping_mul(747_796_405)
        .wrapping_add(seed.wrapping_mul(2_891_336_453) + 1);
    let w = ((x >> ((x >> 28) + 4)) ^ x).wrapping_mul(277_803_737);
    (((w >> 22) ^ w) & 0x00FF_FFFF) as f32 / 16_777_216.0
}

fn sub3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
}

fn scale3(a: [f32; 3], s: f32) -> [f32; 3] {
    [a[0] * s, a[1] * s, a[2] * s]
}

fn dot3(a: [f32; 3], b: [f32; 3]) -> f32 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}

fn len3(a: [f32; 3]) -> f32 {
    dot3(a, a).sqrt()
}

fn cross3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

fn normalize3(a: [f32; 3]) -> [f32; 3] {
    let l = len3(a);
    if l > 1e-12 {
        scale3(a, 1.0 / l)
    } else {
        [0.0, 1.0, 0.0]
    }
}

fn any_perp(t: [f32; 3]) -> [f32; 3] {
    let ref_v = if t[1].abs() < 0.9 {
        [0.0, 1.0, 0.0]
    } else {
        [1.0, 0.0, 0.0]
    };
    normalize3(cross3(ref_v, t))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn curve_set_tessellates_into_valid_mesh_with_tapered_strands() {
        let cs = CurveSet::procedural_hair_ball([0.0, 1.0, 0.0], 0.5, 64, 0.6, 0.008, 7);
        let mesh = cs.to_mesh().unwrap();
        assert!(mesh.positions().len() > 2000);
        assert!(mesh.normals().is_some());
        assert!(mesh.uvs().is_some());
        assert!(mesh.indices().len().is_multiple_of(3));
    }
}
