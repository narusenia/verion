//! glTF 2.0 animations (`translation`, `rotation`, `scale`, morph `weights`) evaluated into
//! `verion_scene::Scene` via incremental updates (`set_instance`, `set_mesh`, `set_camera`,
//! `set_light`).

use verion_scene::{
    Camera, IDENTITY, Instance, InstanceId, Light, LightId, MaterialId, Mesh, MeshId, Scene,
    Transform,
};

/// Column-major 4x4 matrix, matching glTF.
pub(crate) type Mat4 = [[f32; 4]; 4];

const MAT4_IDENTITY: Mat4 = [
    [1.0, 0.0, 0.0, 0.0],
    [0.0, 1.0, 0.0, 0.0],
    [0.0, 0.0, 1.0, 0.0],
    [0.0, 0.0, 0.0, 1.0],
];

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Interpolation {
    Step,
    Linear,
    CubicSpline,
}

#[derive(Clone, Debug)]
pub(crate) enum ChannelValues {
    Translation(Vec<[f32; 3]>),
    Rotation(Vec<[f32; 4]>),
    Scale(Vec<[f32; 3]>),
    Weights { values: Vec<f32>, targets: usize },
}

#[derive(Clone, Debug)]
pub(crate) struct Channel {
    pub node: usize,
    pub interpolation: Interpolation,
    pub times: Vec<f32>,
    pub values: ChannelValues,
}

#[derive(Clone, Debug)]
pub(crate) struct AnimNode {
    pub parent: Option<usize>,
    pub translation: [f32; 3],
    pub rotation: [f32; 4],
    pub scale: [f32; 3],
    pub weights: Vec<f32>,
}

pub(crate) type MorphTarget = (Vec<[f32; 3]>, Option<Vec<[f32; 3]>>);

#[derive(Clone, Debug)]
pub(crate) struct MorphMesh {
    pub node: usize,
    pub mesh_id: MeshId,
    pub base_positions: Vec<[f32; 3]>,
    pub base_normals: Option<Vec<[f32; 3]>>,
    pub uvs: Option<Vec<[f32; 2]>>,
    pub face_sdf: Option<Vec<f32>>,
    pub indices: Vec<u32>,
    pub targets: Vec<MorphTarget>,
}

#[derive(Clone, Debug)]
pub(crate) struct InstanceBinding {
    pub node: usize,
    pub instance_id: InstanceId,
    pub mesh_id: MeshId,
    pub material_id: MaterialId,
}

/// Evaluable glTF animation state (first animation clip when present).
#[derive(Clone, Debug)]
pub struct SceneAnimation {
    pub(crate) nodes: Vec<AnimNode>,
    /// Node indices in parent-before-child order.
    pub(crate) order: Vec<usize>,
    pub(crate) instances: Vec<InstanceBinding>,
    pub(crate) camera: Option<usize>,
    pub(crate) lights: Vec<(usize, LightId)>,
    pub(crate) morphs: Vec<MorphMesh>,
    pub(crate) channels: Vec<Channel>,
    pub(crate) duration: f32,
}

impl SceneAnimation {
    /// Duration of the animation clip in seconds (maximum keyframe timestamp).
    pub fn duration(&self) -> f32 {
        self.duration
    }

    /// Evaluates all channels at `time` (seconds) and updates `scene` in place.
    pub fn apply(&self, scene: &mut Scene, time: f32) {
        let mut trans: Vec<[f32; 3]> = self.nodes.iter().map(|n| n.translation).collect();
        let mut rot: Vec<[f32; 4]> = self.nodes.iter().map(|n| n.rotation).collect();
        let mut scale: Vec<[f32; 3]> = self.nodes.iter().map(|n| n.scale).collect();
        let mut weights: Vec<Vec<f32>> = self.nodes.iter().map(|n| n.weights.clone()).collect();

        for ch in &self.channels {
            if ch.times.is_empty() || ch.node >= self.nodes.len() {
                continue;
            }
            let (i0, i1, alpha, dt) = locate_keyframe(&ch.times, time);
            match &ch.values {
                ChannelValues::Translation(v) => {
                    trans[ch.node] = sample_vec3(v, i0, i1, alpha, dt, ch.interpolation);
                }
                ChannelValues::Scale(v) => {
                    scale[ch.node] = sample_vec3(v, i0, i1, alpha, dt, ch.interpolation);
                }
                ChannelValues::Rotation(v) => {
                    rot[ch.node] = sample_quat(v, i0, i1, alpha, dt, ch.interpolation);
                }
                ChannelValues::Weights { values, targets } => {
                    if *targets == 0 {
                        continue;
                    }
                    let dst = &mut weights[ch.node];
                    if dst.len() < *targets {
                        dst.resize(*targets, 0.0);
                    }
                    sample_weights(values, *targets, i0, i1, alpha, dt, ch.interpolation, dst);
                }
            }
        }

        let mut worlds = vec![MAT4_IDENTITY; self.nodes.len()];
        for &idx in &self.order {
            let local = trs_to_mat4(trans[idx], rot[idx], scale[idx]);
            worlds[idx] = match self.nodes[idx].parent {
                Some(p) => mul(&worlds[p], &local),
                None => local,
            };
        }

        for b in &self.instances {
            let transform = to_transform(&worlds[b.node]);
            let cur = scene.instances()[b.instance_id.index()];
            if cur.transform != transform {
                let _ = scene.set_instance(
                    b.instance_id,
                    Instance {
                        mesh: b.mesh_id,
                        material: b.material_id,
                        transform,
                    },
                );
            }
        }

        if let Some(cam_node) = self.camera {
            let transform = to_transform(&worlds[cam_node]);
            let cur = *scene.camera();
            if cur.transform != transform {
                scene.set_camera(Camera { transform, ..cur });
            }
        }

        for &(light_node, light_id) in &self.lights {
            let w = &worlds[light_node];
            let pos = [w[3][0], w[3][1], w[3][2]];
            let dir = [-w[2][0], -w[2][1], -w[2][2]];
            let cur = scene.lights()[light_id.index()];
            let next = match cur {
                Light::Point {
                    color, intensity, ..
                } => Light::Point {
                    position: pos,
                    color,
                    intensity,
                },
                Light::Directional {
                    color, intensity, ..
                } => Light::Directional {
                    direction: dir,
                    color,
                    intensity,
                },
                Light::Spot {
                    color,
                    intensity,
                    inner_cone,
                    outer_cone,
                    ..
                } => Light::Spot {
                    position: pos,
                    direction: dir,
                    color,
                    intensity,
                    inner_cone,
                    outer_cone,
                },
                other => other,
            };
            if next != cur {
                scene.set_light(light_id, next);
            }
        }

        for m in &self.morphs {
            let w = &weights[m.node];
            let mut positions = m.base_positions.clone();
            let mut normals = m.base_normals.clone();
            for (ti, (dp, dn)) in m.targets.iter().enumerate() {
                let weight = w.get(ti).copied().unwrap_or(0.0);
                if weight == 0.0 {
                    continue;
                }
                for (dst, d) in positions.iter_mut().zip(dp.iter()) {
                    dst[0] += weight * d[0];
                    dst[1] += weight * d[1];
                    dst[2] += weight * d[2];
                }
                if let (Some(n_dst), Some(n_delta)) = (normals.as_mut(), dn.as_ref()) {
                    for (dst, d) in n_dst.iter_mut().zip(n_delta.iter()) {
                        dst[0] += weight * d[0];
                        dst[1] += weight * d[1];
                        dst[2] += weight * d[2];
                    }
                }
            }
            if let Some(n_dst) = normals.as_mut() {
                for n in n_dst.iter_mut() {
                    let len = (n[0] * n[0] + n[1] * n[1] + n[2] * n[2]).sqrt();
                    if len > 1e-8 {
                        n[0] /= len;
                        n[1] /= len;
                        n[2] /= len;
                    }
                }
            }
            let cur = &scene.meshes()[m.mesh_id.index()];
            let unchanged =
                cur.positions() == positions.as_slice() && cur.normals() == normals.as_deref();
            if !unchanged
                && let Ok(mesh) = Mesh::new(positions, normals, m.uvs.clone(), m.indices.clone())
            {
                let mesh = match m.face_sdf.clone() {
                    Some(sdf) => mesh.with_face_sdf(sdf).unwrap_or_else(|_| {
                        Mesh::new(
                            cur.positions().to_vec(),
                            cur.normals().map(<[_]>::to_vec),
                            m.uvs.clone(),
                            m.indices.clone(),
                        )
                        .unwrap()
                    }),
                    None => mesh,
                };
                scene.set_mesh(m.mesh_id, mesh);
            }
        }
    }
}

fn locate_keyframe(times: &[f32], t: f32) -> (usize, usize, f32, f32) {
    let n = times.len();
    if n <= 1 || t <= times[0] {
        return (0, 0, 0.0, 0.0);
    }
    if t >= times[n - 1] {
        return (n - 1, n - 1, 0.0, 0.0);
    }
    let hi = times.partition_point(|&k| k <= t).clamp(1, n - 1);
    let lo = hi - 1;
    let dt = times[hi] - times[lo];
    let alpha = if dt > 0.0 { (t - times[lo]) / dt } else { 0.0 };
    (lo, hi, alpha, dt)
}

fn cubic_hermite(v0: f32, b0: f32, v1: f32, a1: f32, t: f32, dt: f32) -> f32 {
    let t2 = t * t;
    let t3 = t2 * t;
    (2.0 * t3 - 3.0 * t2 + 1.0) * v0
        + dt * (t3 - 2.0 * t2 + t) * b0
        + (-2.0 * t3 + 3.0 * t2) * v1
        + dt * (t3 - t2) * a1
}

fn sample_vec3(
    vals: &[[f32; 3]],
    i0: usize,
    i1: usize,
    alpha: f32,
    dt: f32,
    interp: Interpolation,
) -> [f32; 3] {
    if vals.is_empty() {
        return [0.0; 3];
    }
    match interp {
        Interpolation::Step => vals[i0.min(vals.len() - 1)],
        Interpolation::Linear => {
            let a = vals[i0.min(vals.len() - 1)];
            let b = vals[i1.min(vals.len() - 1)];
            std::array::from_fn(|k| a[k] + (b[k] - a[k]) * alpha)
        }
        Interpolation::CubicSpline => {
            let max_k = vals.len() / 3;
            if max_k == 0 {
                return [0.0; 3];
            }
            let k0 = i0.min(max_k - 1);
            let k1 = i1.min(max_k - 1);
            let v0 = vals[k0 * 3 + 1];
            let b0 = vals[k0 * 3 + 2];
            let a1 = vals[k1 * 3];
            let v1 = vals[k1 * 3 + 1];
            std::array::from_fn(|k| cubic_hermite(v0[k], b0[k], v1[k], a1[k], alpha, dt))
        }
    }
}

fn normalize_quat(q: [f32; 4]) -> [f32; 4] {
    let len = (q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3]).sqrt();
    if len > 1e-8 {
        [q[0] / len, q[1] / len, q[2] / len, q[3] / len]
    } else {
        [0.0, 0.0, 0.0, 1.0]
    }
}

fn slerp(a: [f32; 4], mut b: [f32; 4], t: f32) -> [f32; 4] {
    let mut dot = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3];
    if dot < 0.0 {
        dot = -dot;
        for c in &mut b {
            *c = -*c;
        }
    }
    if dot > 0.9995 {
        return normalize_quat(std::array::from_fn(|k| a[k] + (b[k] - a[k]) * t));
    }
    let theta = dot.clamp(-1.0, 1.0).acos();
    let sin_t = theta.sin();
    let wa = ((1.0 - t) * theta).sin() / sin_t;
    let wb = (t * theta).sin() / sin_t;
    normalize_quat(std::array::from_fn(|k| wa * a[k] + wb * b[k]))
}

fn sample_quat(
    vals: &[[f32; 4]],
    i0: usize,
    i1: usize,
    alpha: f32,
    dt: f32,
    interp: Interpolation,
) -> [f32; 4] {
    if vals.is_empty() {
        return [0.0, 0.0, 0.0, 1.0];
    }
    match interp {
        Interpolation::Step => normalize_quat(vals[i0.min(vals.len() - 1)]),
        Interpolation::Linear => slerp(
            normalize_quat(vals[i0.min(vals.len() - 1)]),
            normalize_quat(vals[i1.min(vals.len() - 1)]),
            alpha,
        ),
        Interpolation::CubicSpline => {
            let max_k = vals.len() / 3;
            if max_k == 0 {
                return [0.0, 0.0, 0.0, 1.0];
            }
            let k0 = i0.min(max_k - 1);
            let k1 = i1.min(max_k - 1);
            let v0 = vals[k0 * 3 + 1];
            let b0 = vals[k0 * 3 + 2];
            let a1 = vals[k1 * 3];
            let v1 = vals[k1 * 3 + 1];
            normalize_quat(std::array::from_fn(|k| {
                cubic_hermite(v0[k], b0[k], v1[k], a1[k], alpha, dt)
            }))
        }
    }
}

#[allow(clippy::too_many_arguments)]
fn sample_weights(
    vals: &[f32],
    targets: usize,
    i0: usize,
    i1: usize,
    alpha: f32,
    dt: f32,
    interp: Interpolation,
    out: &mut [f32],
) {
    match interp {
        Interpolation::Step => {
            let off = i0 * targets;
            if off + targets <= vals.len() {
                out[..targets].copy_from_slice(&vals[off..off + targets]);
            }
        }
        Interpolation::Linear => {
            let o0 = i0 * targets;
            let o1 = i1 * targets;
            if o0 + targets <= vals.len() && o1 + targets <= vals.len() {
                for k in 0..targets {
                    out[k] = vals[o0 + k] + (vals[o1 + k] - vals[o0 + k]) * alpha;
                }
            }
        }
        Interpolation::CubicSpline => {
            let stride = 3 * targets;
            let o0 = i0 * stride;
            let o1 = i1 * stride;
            if o0 + stride <= vals.len() && o1 + stride <= vals.len() {
                for k in 0..targets {
                    let v0 = vals[o0 + targets + k];
                    let b0 = vals[o0 + 2 * targets + k];
                    let a1 = vals[o1 + k];
                    let v1 = vals[o1 + targets + k];
                    out[k] = cubic_hermite(v0, b0, v1, a1, alpha, dt);
                }
            }
        }
    }
}

pub(crate) fn trs_to_mat4(t: [f32; 3], q: [f32; 4], s: [f32; 3]) -> Mat4 {
    let [x, y, z, w] = normalize_quat(q);
    let (xx, yy, zz) = (x * x, y * y, z * z);
    let (xy, xz, yz) = (x * y, x * z, y * z);
    let (wx, wy, wz) = (w * x, w * y, w * z);
    [
        [
            (1.0 - 2.0 * (yy + zz)) * s[0],
            2.0 * (xy + wz) * s[0],
            2.0 * (xz - wy) * s[0],
            0.0,
        ],
        [
            2.0 * (xy - wz) * s[1],
            (1.0 - 2.0 * (xx + zz)) * s[1],
            2.0 * (yz + wx) * s[1],
            0.0,
        ],
        [
            2.0 * (xz + wy) * s[2],
            2.0 * (yz - wx) * s[2],
            (1.0 - 2.0 * (xx + yy)) * s[2],
            0.0,
        ],
        [t[0], t[1], t[2], 1.0],
    ]
}

fn mul(a: &Mat4, b: &Mat4) -> Mat4 {
    let mut out = [[0.0; 4]; 4];
    for (c, col) in out.iter_mut().enumerate() {
        for (r, v) in col.iter_mut().enumerate() {
            *v = (0..4).map(|k| a[k][r] * b[c][k]).sum();
        }
    }
    out
}

fn to_transform(m: &Mat4) -> Transform {
    let mut t = IDENTITY;
    for (r, row) in t.iter_mut().enumerate() {
        for (c, v) in row.iter_mut().enumerate() {
            *v = m[c][r];
        }
    }
    t
}

/// Extracts the first glTF animation clip (when `doc.animations()` is non-empty) and binds it to
/// the imported `Scene` ids.
#[allow(clippy::too_many_arguments)]
pub(crate) fn extract_animation(
    doc: &gltf::Document,
    buffers: &[gltf::buffer::Data],
    order: Vec<usize>,
    parents: &[Option<usize>],
    instances: Vec<InstanceBinding>,
    camera: Option<usize>,
    lights: Vec<(usize, LightId)>,
    morphs: Vec<MorphMesh>,
) -> Option<SceneAnimation> {
    let anim = doc.animations().next()?;
    let mut nodes: Vec<AnimNode> = doc
        .nodes()
        .map(|n| {
            let (translation, rotation, scale) = n.transform().decomposed();
            let weights = n
                .weights()
                .map(|w| w.to_vec())
                .or_else(|| n.mesh().and_then(|m| m.weights()).map(|w| w.to_vec()))
                .unwrap_or_default();
            AnimNode {
                parent: parents.get(n.index()).copied().flatten(),
                translation,
                rotation,
                scale,
                weights,
            }
        })
        .collect();
    if nodes.is_empty() {
        return None;
    }

    let mut channels = Vec::new();
    let mut duration = 0.0f32;

    for ch in anim.channels() {
        let node = ch.target().node().index();
        if node >= nodes.len() {
            continue;
        }
        let interp = match ch.sampler().interpolation() {
            gltf::animation::Interpolation::Step => Interpolation::Step,
            gltf::animation::Interpolation::Linear => Interpolation::Linear,
            gltf::animation::Interpolation::CubicSpline => Interpolation::CubicSpline,
        };
        let reader = ch.reader(|b| Some(&buffers[b.index()]));
        let Some(inputs) = reader.read_inputs() else {
            continue;
        };
        let times: Vec<f32> = inputs.collect();
        if let Some(&last) = times.last() {
            duration = duration.max(last);
        }
        let Some(outputs) = reader.read_outputs() else {
            continue;
        };
        let values = match outputs {
            gltf::animation::util::ReadOutputs::Translations(it) => {
                ChannelValues::Translation(it.collect())
            }
            gltf::animation::util::ReadOutputs::Rotations(it) => {
                ChannelValues::Rotation(it.into_f32().collect())
            }
            gltf::animation::util::ReadOutputs::Scales(it) => ChannelValues::Scale(it.collect()),
            gltf::animation::util::ReadOutputs::MorphTargetWeights(it) => {
                let raw: Vec<f32> = it.into_f32().collect();
                let denom = times.len()
                    * if interp == Interpolation::CubicSpline {
                        3
                    } else {
                        1
                    };
                let targets = raw.len().checked_div(denom).unwrap_or(0);
                if nodes[node].weights.len() < targets {
                    nodes[node].weights.resize(targets, 0.0);
                }
                ChannelValues::Weights {
                    values: raw,
                    targets,
                }
            }
        };
        channels.push(Channel {
            node,
            interpolation: interp,
            times,
            values,
        });
    }

    if channels.is_empty() {
        return None;
    }
    Some(SceneAnimation {
        nodes,
        order,
        instances,
        camera,
        lights,
        morphs,
        channels,
        duration,
    })
}
