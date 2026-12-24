//! Exact 2-keyframe TRS (Translation + Rotation Quaternion SLERP + Scale LERP) interpolation for
//! rigid-body and camera motion blur.

use verion_scene::{Camera, Scene, Transform};

/// Returns `true` when `scene` has an open shutter window and at least one instance whose
/// transform moved between `prev_frame` and the current frame.
pub fn has_rigid_motion(scene: &Scene) -> bool {
    if !scene.frame_time().has_shutter() {
        return false;
    }
    let Some(prev) = scene.prev_frame() else {
        return false;
    };
    let cur = scene.instances();
    if prev.instance_transforms.len() != cur.len() {
        return false;
    }
    prev.instance_transforms
        .iter()
        .zip(cur.iter())
        .any(|(a, b)| !transforms_close(a, &b.transform))
}

/// Indices of instances whose transform differs between `prev_frame` and the current frame.
pub fn moving_instance_indices(scene: &Scene) -> Vec<usize> {
    let Some(prev) = scene.prev_frame() else {
        return Vec::new();
    };
    let cur = scene.instances();
    if prev.instance_transforms.len() != cur.len() {
        return Vec::new();
    }
    prev.instance_transforms
        .iter()
        .zip(cur.iter())
        .enumerate()
        .filter_map(|(i, (a, b))| (!transforms_close(a, &b.transform)).then_some(i))
        .collect()
}

fn transforms_close(a: &Transform, b: &Transform) -> bool {
    for r in 0..3 {
        for c in 0..4 {
            if (a[r][c] - b[r][c]).abs() > 1e-6 {
                return false;
            }
        }
    }
    true
}

/// Interpolates between two affine 3×4 transforms using exact TRS decomposition (SLERP for rotation,
/// LERP for scale and translation) so spinning rigid bodies blur along circular arcs without shear
/// or shrinkage.
pub fn interpolate_transform(t0: &Transform, t1: &Transform, alpha: f32) -> Transform {
    if transforms_close(t0, t1) {
        return *t1;
    }
    let a = alpha.clamp(0.0, 1.0);
    if a <= 0.0 {
        return *t0;
    }
    if a >= 1.0 {
        return *t1;
    }

    let (p0, q0, s0) = decompose_trs(t0);
    let (p1, q1, s1) = decompose_trs(t1);

    let p = [
        p0[0] + (p1[0] - p0[0]) * a,
        p0[1] + (p1[1] - p0[1]) * a,
        p0[2] + (p1[2] - p0[2]) * a,
    ];
    let s = [
        s0[0] + (s1[0] - s0[0]) * a,
        s0[1] + (s1[1] - s0[1]) * a,
        s0[2] + (s1[2] - s0[2]) * a,
    ];
    let q = slerp(q0, q1, a);
    compose_trs(p, q, s)
}

/// Interpolates all camera parameters (SLERP orientation, LERP position & optics) at `alpha` in `[0, 1]`.
pub fn interpolate_camera(c0: &Camera, c1: &Camera, alpha: f32) -> Camera {
    let a = alpha.clamp(0.0, 1.0);
    let lerp = |x: f32, y: f32| x + (y - x) * a;
    Camera {
        transform: interpolate_transform(&c0.transform, &c1.transform, a),
        vertical_fov: lerp(c0.vertical_fov, c1.vertical_fov),
        orthographic: c1.orthographic,
        ortho_scale: lerp(c0.ortho_scale, c1.ortho_scale),
        clip_near: lerp(c0.clip_near, c1.clip_near),
        clip_far: lerp(c0.clip_far, c1.clip_far),
        focus_distance: lerp(c0.focus_distance, c1.focus_distance),
        aperture_radius: lerp(c0.aperture_radius, c1.aperture_radius),
        aperture_blades: c1.aperture_blades,
        aperture_rotation: lerp(c0.aperture_rotation, c1.aperture_rotation),
        shift: [lerp(c0.shift[0], c1.shift[0]), lerp(c0.shift[1], c1.shift[1])],
        pixel_aspect: lerp(c0.pixel_aspect, c1.pixel_aspect),
    }
}

fn decompose_trs(t: &Transform) -> ([f32; 3], [f32; 4], [f32; 3]) {
    let m = t;
    let p = [m[0][3], m[1][3], m[2][3]];

    let mut c0 = [m[0][0], m[1][0], m[2][0]];
    let mut c1 = [m[0][1], m[1][1], m[2][1]];
    let mut c2 = [m[0][2], m[1][2], m[2][2]];

    let mut sx = len3(c0);
    let mut sy = len3(c1);
    let mut sz = len3(c2);

    if sx > 1e-8 {
        c0 = scale3(c0, 1.0 / sx);
    } else {
        c0 = [1.0, 0.0, 0.0];
        sx = 0.0;
    }
    if sy > 1e-8 {
        // Gram-Schmidt orthogonalize in case of slight numerical shear
        let d01 = dot3(c0, c1);
        c1 = sub3(c1, scale3(c0, d01));
        let l1 = len3(c1);
        if l1 > 1e-8 {
            c1 = scale3(c1, 1.0 / l1);
        } else {
            c1 = [0.0, 1.0, 0.0];
        }
    } else {
        c1 = [0.0, 1.0, 0.0];
        sy = 0.0;
    }
    if sz > 1e-8 {
        let d02 = dot3(c0, c2);
        let d12 = dot3(c1, c2);
        c2 = sub3(sub3(c2, scale3(c0, d02)), scale3(c1, d12));
        let l2 = len3(c2);
        if l2 > 1e-8 {
            c2 = scale3(c2, 1.0 / l2);
        } else {
            c2 = cross3(c0, c1);
        }
    } else {
        c2 = cross3(c0, c1);
        sz = 0.0;
    }

    // Preserve reflection sign in `sx` so the rotation matrix stays proper (`det == +1`).
    if dot3(cross3(c0, c1), c2) < 0.0 {
        sx = -sx;
        c0 = scale3(c0, -1.0);
    }

    let r = [
        [c0[0], c1[0], c2[0]],
        [c0[1], c1[1], c2[1]],
        [c0[2], c1[2], c2[2]],
    ];
    (p, mat3_to_quat(r), [sx, sy, sz])
}

fn compose_trs(p: [f32; 3], q: [f32; 4], s: [f32; 3]) -> Transform {
    let r = quat_to_mat3(q);
    [
        [r[0][0] * s[0], r[0][1] * s[1], r[0][2] * s[2], p[0]],
        [r[1][0] * s[0], r[1][1] * s[1], r[1][2] * s[2], p[1]],
        [r[2][0] * s[0], r[2][1] * s[1], r[2][2] * s[2], p[2]],
    ]
}

fn mat3_to_quat(m: [[f32; 3]; 3]) -> [f32; 4] {
    let tr = m[0][0] + m[1][1] + m[2][2];
    let q = if tr > 0.0 {
        let s = (tr + 1.0).sqrt() * 2.0;
        [
            0.25 * s,
            (m[2][1] - m[1][2]) / s,
            (m[0][2] - m[2][0]) / s,
            (m[1][0] - m[0][1]) / s,
        ]
    } else if m[0][0] > m[1][1] && m[0][0] > m[2][2] {
        let s = (1.0 + m[0][0] - m[1][1] - m[2][2]).max(1e-12).sqrt() * 2.0;
        [
            (m[2][1] - m[1][2]) / s,
            0.25 * s,
            (m[0][1] + m[1][0]) / s,
            (m[0][2] + m[2][0]) / s,
        ]
    } else if m[1][1] > m[2][2] {
        let s = (1.0 + m[1][1] - m[0][0] - m[2][2]).max(1e-12).sqrt() * 2.0;
        [
            (m[0][2] - m[2][0]) / s,
            (m[0][1] + m[1][0]) / s,
            0.25 * s,
            (m[1][2] + m[2][1]) / s,
        ]
    } else {
        let s = (1.0 + m[2][2] - m[0][0] - m[1][1]).max(1e-12).sqrt() * 2.0;
        [
            (m[1][0] - m[0][1]) / s,
            (m[0][2] + m[2][0]) / s,
            (m[1][2] + m[2][1]) / s,
            0.25 * s,
        ]
    };
    normalize_quat(q)
}

fn quat_to_mat3(q: [f32; 4]) -> [[f32; 3]; 3] {
    let [w, x, y, z] = normalize_quat(q);
    [
        [
            1.0 - 2.0 * (y * y + z * z),
            2.0 * (x * y - z * w),
            2.0 * (x * z + y * w),
        ],
        [
            2.0 * (x * y + z * w),
            1.0 - 2.0 * (x * x + z * z),
            2.0 * (y * z - x * w),
        ],
        [
            2.0 * (x * z - y * w),
            2.0 * (y * z + x * w),
            1.0 - 2.0 * (x * x + y * y),
        ],
    ]
}

fn slerp(q0: [f32; 4], mut q1: [f32; 4], t: f32) -> [f32; 4] {
    let mut dot = q0[0] * q1[0] + q0[1] * q1[1] + q0[2] * q1[2] + q0[3] * q1[3];
    if dot < 0.0 {
        dot = -dot;
        q1 = [-q1[0], -q1[1], -q1[2], -q1[3]];
    }
    if dot > 0.9995 {
        return normalize_quat([
            q0[0] + (q1[0] - q0[0]) * t,
            q0[1] + (q1[1] - q0[1]) * t,
            q0[2] + (q1[2] - q0[2]) * t,
            q0[3] + (q1[3] - q0[3]) * t,
        ]);
    }
    let theta = dot.clamp(-1.0, 1.0).acos();
    let sin_t = theta.sin();
    let w0 = ((1.0 - t) * theta).sin() / sin_t;
    let w1 = (t * theta).sin() / sin_t;
    normalize_quat([
        q0[0] * w0 + q1[0] * w1,
        q0[1] * w0 + q1[1] * w1,
        q0[2] * w0 + q1[2] * w1,
        q0[3] * w0 + q1[3] * w1,
    ])
}

fn normalize_quat(q: [f32; 4]) -> [f32; 4] {
    let l = (q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3]).sqrt();
    if l > 1e-12 {
        [q[0] / l, q[1] / l, q[2] / l, q[3] / l]
    } else {
        [1.0, 0.0, 0.0, 0.0]
    }
}

#[inline]
fn dot3(a: [f32; 3], b: [f32; 3]) -> f32 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}
#[inline]
fn len3(a: [f32; 3]) -> f32 {
    dot3(a, a).sqrt()
}
#[inline]
fn scale3(a: [f32; 3], s: f32) -> [f32; 3] {
    [a[0] * s, a[1] * s, a[2] * s]
}
#[inline]
fn sub3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
}
#[inline]
fn cross3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::f32::consts::FRAC_PI_2;

    fn rot_z(angle: f32) -> Transform {
        let (s, c) = angle.sin_cos();
        [
            [c, -s, 0.0, 0.0],
            [s, c, 0.0, 0.0],
            [0.0, 0.0, 1.0, 0.0],
        ]
    }

    #[test]
    fn slerp_preserves_rigid_rotation_without_shrinkage() {
        let t0 = rot_z(0.0);
        let t1 = rot_z(FRAC_PI_2);
        let mid = interpolate_transform(&t0, &t1, 0.5);
        let expected = std::f32::consts::FRAC_1_SQRT_2;
        assert!((mid[0][0] - expected).abs() < 1e-5);
        assert!((mid[0][1] + expected).abs() < 1e-5);
        assert!((mid[1][0] - expected).abs() < 1e-5);
        assert!((mid[1][1] - expected).abs() < 1e-5);
        // Column length must stay 1.0 (unlike linear matrix lerp which shrinks to sqrt(0.5)).
        let col0_len = (mid[0][0].powi(2) + mid[1][0].powi(2) + mid[2][0].powi(2)).sqrt();
        assert!((col0_len - 1.0).abs() < 1e-5);
    }

    #[test]
    fn trs_interpolates_translation_and_scale() {
        let t0: Transform = [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 2.0],
            [0.0, 0.0, 1.0, -4.0],
        ];
        let t1: Transform = [
            [3.0, 0.0, 0.0, 10.0],
            [0.0, 5.0, 0.0, 6.0],
            [0.0, 0.0, 2.0, 0.0],
        ];
        let mid = interpolate_transform(&t0, &t1, 0.5);
        assert!((mid[0][0] - 2.0).abs() < 1e-5);
        assert!((mid[1][1] - 3.0).abs() < 1e-5);
        assert!((mid[2][2] - 1.5).abs() < 1e-5);
        assert!((mid[0][3] - 5.0).abs() < 1e-5);
        assert!((mid[1][3] - 4.0).abs() < 1e-5);
        assert!((mid[2][3] + 2.0).abs() < 1e-5);
    }
}
