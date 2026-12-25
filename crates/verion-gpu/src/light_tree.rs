//! SAOH Spatial Light Tree (Conty Estevez & Kulla, HPG 2018) over local lights:
//! both emissive mesh triangles and local analytic lights (point and spot).
//!
//! Each node stores a world-space AABB, bounding orientation cone `(axis, theta_o, theta_e)`,
//! and total radiant intensity `energy` (in consistent `W/sr` units so point/spot lights and
//! emissive triangles share one unified hierarchy). Every leaf holds a single light, and
//! every emissive triangle receives a 32-bit `bit_trail` from root to leaf so the GPU can
//! evaluate the exact MIS selection PDF `O(depth)` with zero stack and zero bias.

use std::f32::consts::{FRAC_PI_2, PI};

use crate::pack::{EMITTER_WORDS, Emitters, LIGHT_WORDS, LightTable};

/// Floats per packed `LightTreeNode` in the GPU buffer (64 bytes = 4 × float4).
///
/// Layout:
/// - `0..3`: `bmin.xyz`
/// - `3`: `energy` (`f32`)
/// - `4..7`: `bmax.xyz`
/// - `7`: `cos_theta_o` (`f32`)
/// - `8..11`: `axis.xyz` (unit orientation axis)
/// - `11`: `cos_theta_e` (`f32`)
/// - `12`: `left_or_id` (`u32` bits): left child node index, or leaf id (`tri_idx` if bit 31 = 0,
///   `0x8000_0000 | analytic_light_idx` if bit 31 = 1)
/// - `13`: `right_or_leaf` (`u32` bits): right child node index (`bit 31 = 0`), or `0x8000_0000`
///   sentinel on leaf nodes
/// - `14`: `flags` (`u32` bits): bit 0 = `is_omni` (omnidirectional orientation cone)
/// - `15`: `sin_theta_o` (`f32`, precomputed `sin(theta_o)`)
pub const LIGHT_TREE_NODE_WORDS: usize = 16;

const LEAF_SENTINEL: u32 = 0x8000_0000;
const ANALYTIC_TAG: u32 = 0x8000_0000;
const FLAG_OMNI: u32 = 1;
const FLAG_TWO_SIDED: u32 = 2;
const SAOH_BUCKETS: usize = 12;
const MAX_TREE_DEPTH: u32 = 32;

/// Packed SAOH Spatial Light Tree ready to be appended after the emitter alias table in `emit_cdf`.
#[derive(Clone, Debug, Default)]
pub struct LightTree {
    /// Flat node array (`node_count * LIGHT_TREE_NODE_WORDS` floats).
    pub nodes: Vec<f32>,
    /// Per emissive triangle (`len == emitter_count`): 32-bit root-to-leaf path (`bit k`: 0=left, 1=right).
    pub bit_trails: Vec<u32>,
    /// Number of tree nodes (`0` when there are no local lights).
    pub node_count: u32,
    /// Number of directional (`kind == 1`) lights in `lights`.
    pub distant_count: u32,
}

#[derive(Clone, Copy, Debug)]
struct Aabb {
    min: [f32; 3],
    max: [f32; 3],
}

impl Aabb {
    fn empty() -> Self {
        Self {
            min: [f32::INFINITY; 3],
            max: [f32::NEG_INFINITY; 3],
        }
    }

    fn from_point(p: [f32; 3]) -> Self {
        Self { min: p, max: p }
    }

    fn grow_point(&mut self, p: [f32; 3]) {
        for (k, &v) in p.iter().enumerate() {
            self.min[k] = self.min[k].min(v);
            self.max[k] = self.max[k].max(v);
        }
    }

    fn union(self, other: Self) -> Self {
        Self {
            min: [
                self.min[0].min(other.min[0]),
                self.min[1].min(other.min[1]),
                self.min[2].min(other.min[2]),
            ],
            max: [
                self.max[0].max(other.max[0]),
                self.max[1].max(other.max[1]),
                self.max[2].max(other.max[2]),
            ],
        }
    }

    fn centroid(self) -> [f32; 3] {
        [
            0.5 * (self.min[0] + self.max[0]),
            0.5 * (self.min[1] + self.max[1]),
            0.5 * (self.min[2] + self.max[2]),
        ]
    }

    fn surface_area(self) -> f32 {
        if self.min[0] > self.max[0] {
            return 0.0;
        }
        let dx = (self.max[0] - self.min[0]).max(0.0);
        let dy = (self.max[1] - self.min[1]).max(0.0);
        let dz = (self.max[2] - self.min[2]).max(0.0);
        2.0 * (dx * dy + dy * dz + dz * dx)
    }

    fn extent(self) -> [f32; 3] {
        [
            (self.max[0] - self.min[0]).max(0.0),
            (self.max[1] - self.min[1]).max(0.0),
            (self.max[2] - self.min[2]).max(0.0),
        ]
    }
}

#[derive(Clone, Copy, Debug)]
struct DirCone {
    axis: [f32; 3],
    theta_o: f32,
    theta_e: f32,
    two_sided: bool,
    empty: bool,
}

impl DirCone {
    fn empty() -> Self {
        Self {
            axis: [0.0, 1.0, 0.0],
            theta_o: 0.0,
            theta_e: 0.0,
            two_sided: false,
            empty: true,
        }
    }

    fn omni() -> Self {
        Self {
            axis: [0.0, 1.0, 0.0],
            theta_o: PI,
            theta_e: FRAC_PI_2,
            two_sided: false,
            empty: false,
        }
    }

    fn is_omni(self) -> bool {
        self.theta_o >= PI - 1e-4
    }

    /// Bounding cone union (Conty Estevez & Kulla 2018, Section 4.1), extended for two-sided area emitters.
    fn union(self, other: Self) -> Self {
        if self.empty {
            return other;
        }
        if other.empty {
            return self;
        }
        let theta_e = self.theta_e.max(other.theta_e);
        // Mixing one-sided and two-sided emitters conservatively widens to omnidirectional.
        if self.is_omni() || other.is_omni() || self.two_sided != other.two_sided {
            return Self {
                axis: [0.0, 1.0, 0.0],
                theta_o: PI,
                theta_e,
                two_sided: false,
                empty: false,
            };
        }
        let two_sided = self.two_sided;
        let (a, mut b) = if self.theta_o >= other.theta_o {
            (self, other)
        } else {
            (other, self)
        };
        if two_sided && dot3(a.axis, b.axis) < 0.0 {
            b.axis = [-b.axis[0], -b.axis[1], -b.axis[2]];
        }
        let cos_d = dot3(a.axis, b.axis).clamp(-1.0, 1.0);
        let theta_d = cos_d.acos();
        if (theta_d + b.theta_o).min(PI) <= a.theta_o {
            return Self {
                axis: a.axis,
                theta_o: a.theta_o,
                theta_e,
                two_sided,
                empty: false,
            };
        }
        let theta_o = 0.5 * (a.theta_o + theta_d + b.theta_o);
        if theta_o >= PI || (two_sided && theta_o >= FRAC_PI_2) {
            return Self {
                axis: [0.0, 1.0, 0.0],
                theta_o: PI,
                theta_e,
                two_sided: false,
                empty: false,
            };
        }
        let theta_r = theta_o - a.theta_o;
        let axis = rotate_toward(a.axis, b.axis, theta_d, theta_r);
        Self {
            axis,
            theta_o,
            theta_e,
            two_sided,
            empty: false,
        }
    }

    /// Orientation measure `M_omega` (Conty Estevez & Kulla 2018, Eq. 2).
    fn measure(self) -> f32 {
        if self.empty {
            return 0.0;
        }
        if self.is_omni() {
            return 4.0 * PI;
        }
        let theta_w = (self.theta_o + self.theta_e).min(PI);
        let (sin_o, cos_o) = self.theta_o.sin_cos();
        let m = 2.0 * PI * (1.0 - cos_o)
            + FRAC_PI_2
                * (2.0 * theta_w * sin_o
                    - (self.theta_o - 2.0 * theta_w).cos()
                    - 2.0 * self.theta_o * sin_o
                    + cos_o);
        m.max(1e-4)
    }
}

#[derive(Clone, Copy)]
struct LightItem {
    bounds: Aabb,
    centroid: [f32; 3],
    cone: DirCone,
    energy: f32,
    /// `tri_idx` (bit 31 = 0) or `ANALYTIC_TAG | analytic_idx` (bit 31 = 1).
    tagged_id: u32,
}

#[derive(Clone, Copy)]
struct NodeData {
    bounds: Aabb,
    cone: DirCone,
    energy: f32,
    left_or_id: u32,
    right_or_leaf: u32,
    flags: u32,
}

/// Builds the SAOH Spatial Light Tree covering all emissive triangles and local analytic lights
/// (point and spot). Directional (`kind == 1`) and virtual (`kind == 3`) lights are excluded from
/// the spatial tree and counted in `distant_count` (`kind == 1` only).
pub fn build_light_tree(emitters: &Emitters, light_table: &LightTable) -> LightTree {
    let emitter_count = emitters.count() as usize;
    let mut items: Vec<LightItem> = Vec::with_capacity(emitter_count + light_table.count);

    // 1. Emissive triangles (world space, one-sided outward normal).
    for (tri_idx, rec) in emitters
        .words
        .as_chunks::<EMITTER_WORDS>()
        .0
        .iter()
        .enumerate()
    {
        let area = rec[12];
        if area <= 0.0 {
            continue;
        }
        let le = [rec[9], rec[10], rec[11]];
        let lum = luminance(le);
        if lum <= 0.0 || !lum.is_finite() {
            continue;
        }
        let a = [rec[0], rec[1], rec[2]];
        let b = [rec[3], rec[4], rec[5]];
        let c = [rec[6], rec[7], rec[8]];
        let e1 = sub3(b, a);
        let e2 = sub3(c, a);
        let nl = normalize3(cross3(e1, e2));
        let mut bounds = Aabb::from_point(a);
        bounds.grow_point(b);
        bounds.grow_point(c);

        // Spread packed as `cos_half + 2 * group` in `rec[15]`.
        let cos_half = (rec[15] - (rec[15] * 0.5).floor() * 2.0).clamp(0.0, 0.9999);
        let theta_e = if cos_half > 1e-4 {
            cos_half.acos().min(FRAC_PI_2)
        } else {
            FRAC_PI_2
        };

        items.push(LightItem {
            bounds,
            centroid: bounds.centroid(),
            cone: DirCone {
                axis: nl,
                theta_o: 0.0,
                theta_e,
                two_sided: true,
                empty: false,
            },
            energy: area * lum,
            tagged_id: tri_idx as u32,
        });
    }

    // 2. Analytic lights: Point (kind 0) and Spot (kind 2) go into the tree; Directional (kind 1)
    // is counted separately in `distant_count`. Virtual (kind 3) is Stylized-only.
    let mut distant_count = 0u32;
    for li in 0..light_table.count {
        let o = li * LIGHT_WORDS;
        let kind = light_table.lights[o];
        if kind == 1 {
            distant_count += 1;
            continue;
        }
        if kind != 0 && kind != 2 {
            continue;
        }
        let col = [
            f32::from_bits(light_table.lights[o + 1]),
            f32::from_bits(light_table.lights[o + 2]),
            f32::from_bits(light_table.lights[o + 3]),
        ];
        let intensity = f32::from_bits(light_table.lights[o + 4]);
        let lum = luminance([col[0] * intensity, col[1] * intensity, col[2] * intensity]);
        if lum <= 0.0 || !lum.is_finite() {
            continue;
        }
        let pos = [
            f32::from_bits(light_table.lights[o + 5]),
            f32::from_bits(light_table.lights[o + 6]),
            f32::from_bits(light_table.lights[o + 7]),
        ];
        let radius = f32::from_bits(light_table.lights[o + 16]).max(0.0);
        let bounds = Aabb {
            min: [pos[0] - radius, pos[1] - radius, pos[2] - radius],
            max: [pos[0] + radius, pos[1] + radius, pos[2] + radius],
        };
        let cone = if kind == 0 {
            DirCone::omni()
        } else {
            // Spot light: `att = saturate(dot(axis, -wi) * scale + offset)`,
            // so light is active when `dot(axis, -wi) > -offset / scale`.
            let axis = normalize3([
                f32::from_bits(light_table.lights[o + 8]),
                f32::from_bits(light_table.lights[o + 9]),
                f32::from_bits(light_table.lights[o + 10]),
            ]);
            let scale = f32::from_bits(light_table.lights[o + 11]);
            let offset = f32::from_bits(light_table.lights[o + 12]);
            let cos_outer = if scale.abs() > 1e-6 {
                (-offset / scale).clamp(-1.0, 1.0)
            } else {
                0.0
            };
            let theta_e = cos_outer.acos();
            // If spot outer angle exceeds PI/2, clamp theta_e <= PI/2 and widen theta_o accordingly.
            if theta_e <= FRAC_PI_2 {
                DirCone {
                    axis,
                    theta_o: 0.0,
                    theta_e,
                    two_sided: false,
                    empty: false,
                }
            } else {
                DirCone {
                    axis,
                    theta_o: (theta_e - FRAC_PI_2).min(PI),
                    theta_e: FRAC_PI_2,
                    two_sided: false,
                    empty: false,
                }
            }
        };
        items.push(LightItem {
            bounds,
            centroid: pos,
            cone,
            energy: lum,
            tagged_id: ANALYTIC_TAG | (li as u32),
        });
    }

    let mut bit_trails = vec![0u32; emitter_count];
    if items.is_empty() {
        return LightTree {
            nodes: Vec::new(),
            bit_trails,
            node_count: 0,
            distant_count,
        };
    }

    let mut nodes: Vec<NodeData> = Vec::with_capacity(items.len() * 2);
    build_node(&mut items, 0, 0, &mut nodes, &mut bit_trails);

    let mut flat = Vec::with_capacity(nodes.len() * LIGHT_TREE_NODE_WORDS);
    for n in &nodes {
        let padded_o = (n.cone.theta_o + 1e-3).min(PI);
        let is_omni = n.cone.is_omni() || padded_o >= PI - 1e-4;
        let (sin_o, cos_o) = if is_omni {
            (0.0f32, -1.0f32)
        } else {
            padded_o.sin_cos()
        };
        let cos_e = (n.cone.theta_e + 1e-3).min(FRAC_PI_2).cos().clamp(0.0, 1.0);
        let mut flags = n.flags;
        if is_omni {
            flags |= FLAG_OMNI;
        }
        if n.cone.two_sided && !is_omni {
            flags |= FLAG_TWO_SIDED;
        }
        flat.extend([
            n.bounds.min[0],
            n.bounds.min[1],
            n.bounds.min[2],
            n.energy,
            n.bounds.max[0],
            n.bounds.max[1],
            n.bounds.max[2],
            cos_o,
            n.cone.axis[0],
            n.cone.axis[1],
            n.cone.axis[2],
            cos_e,
            f32::from_bits(n.left_or_id),
            f32::from_bits(n.right_or_leaf),
            f32::from_bits(flags),
            sin_o,
        ]);
    }

    LightTree {
        node_count: nodes.len() as u32,
        nodes: flat,
        bit_trails,
        distant_count,
    }
}

/// Concatenates the emitter alias table, Light Tree nodes, and per-emitter bit trails into the
/// single GPU buffer uploaded to `emit_cdf`.
pub fn pack_emit_cdf_with_tree(emitters: &Emitters, tree: &LightTree) -> Vec<f32> {
    let mut buf = Vec::with_capacity(emitters.cdf.len() + tree.nodes.len() + tree.bit_trails.len());
    buf.extend_from_slice(&emitters.cdf);
    buf.extend_from_slice(&tree.nodes);
    buf.extend(tree.bit_trails.iter().map(|&t| f32::from_bits(t)));
    buf
}

fn build_node(
    items: &mut [LightItem],
    depth: u32,
    trail: u32,
    nodes: &mut Vec<NodeData>,
    bit_trails: &mut [u32],
) -> u32 {
    let node_idx = nodes.len() as u32;
    if items.len() == 1 {
        let it = items[0];
        if (it.tagged_id & ANALYTIC_TAG) == 0 {
            let tri_idx = it.tagged_id as usize;
            if tri_idx < bit_trails.len() {
                bit_trails[tri_idx] = trail;
            }
        }
        nodes.push(NodeData {
            bounds: it.bounds,
            cone: it.cone,
            energy: it.energy,
            left_or_id: it.tagged_id,
            right_or_leaf: LEAF_SENTINEL,
            flags: if it.cone.is_omni() { FLAG_OMNI } else { 0 },
        });
        return node_idx;
    }

    // Compute parent bounds, cone, energy, and centroid bounds.
    let mut bounds = Aabb::empty();
    let mut cbounds = Aabb::empty();
    let mut cone = DirCone::empty();
    let mut energy = 0.0f32;
    for it in items.iter() {
        bounds = bounds.union(it.bounds);
        cbounds.grow_point(it.centroid);
        cone = cone.union(it.cone);
        energy += it.energy;
    }

    // Reserve slot for this internal node before recursing so root stays at index 0.
    nodes.push(NodeData {
        bounds,
        cone,
        energy,
        left_or_id: 0,
        right_or_leaf: 0,
        flags: if cone.is_omni() { FLAG_OMNI } else { 0 },
    });

    // Guarantee depth <= MAX_TREE_DEPTH (32) by switching to balanced median splits whenever
    // remaining bit budget approaches ceil(log2(len)).
    let min_levels_needed = usize::BITS - (items.len() - 1).leading_zeros();
    let remaining_depth = MAX_TREE_DEPTH.saturating_sub(depth);
    let force_median = remaining_depth <= min_levels_needed + 1;

    let split_idx = if force_median {
        median_split(items, cbounds)
    } else {
        saoh_split(items, bounds, cbounds, cone).unwrap_or_else(|| median_split(items, cbounds))
    };

    let (left_items, right_items) = items.split_at_mut(split_idx);
    let left_child = build_node(left_items, depth + 1, trail, nodes, bit_trails);
    let right_trail = if depth < MAX_TREE_DEPTH {
        trail | (1u32 << depth)
    } else {
        trail
    };
    let right_child = build_node(right_items, depth + 1, right_trail, nodes, bit_trails);

    nodes[node_idx as usize].left_or_id = left_child;
    nodes[node_idx as usize].right_or_leaf = right_child;
    node_idx
}

fn median_split(items: &mut [LightItem], cbounds: Aabb) -> usize {
    let ext = cbounds.extent();
    let axis = if ext[0] >= ext[1] && ext[0] >= ext[2] {
        0
    } else if ext[1] >= ext[2] {
        1
    } else {
        2
    };
    let mid = items.len() / 2;
    items.select_nth_unstable_by(mid, |a, b| a.centroid[axis].total_cmp(&b.centroid[axis]));
    mid.max(1)
}

fn saoh_split(
    items: &mut [LightItem],
    parent_bounds: Aabb,
    cbounds: Aabb,
    parent_cone: DirCone,
) -> Option<usize> {
    let ext = cbounds.extent();
    let max_ext = ext[0].max(ext[1]).max(ext[2]);
    if max_ext <= 1e-6 {
        return None;
    }
    let parent_area = parent_bounds.surface_area().max(1e-6);
    let parent_measure = parent_cone.measure().max(1e-4);

    let mut best_cost = f32::INFINITY;
    let mut best_axis = 0usize;
    let mut best_bucket = 0usize;

    #[derive(Clone, Copy)]
    struct Bucket {
        bounds: Aabb,
        cone: DirCone,
        energy: f32,
        count: usize,
    }
    impl Bucket {
        fn empty() -> Self {
            Self {
                bounds: Aabb::empty(),
                cone: DirCone::empty(),
                energy: 0.0,
                count: 0,
            }
        }
    }

    for (axis, &axis_ext) in ext.iter().enumerate() {
        if axis_ext <= 1e-6 {
            continue;
        }
        let inv_ext = SAOH_BUCKETS as f32 / axis_ext;
        let mut buckets = [Bucket::empty(); SAOH_BUCKETS];
        for it in items.iter() {
            let b = (((it.centroid[axis] - cbounds.min[axis]) * inv_ext) as usize)
                .min(SAOH_BUCKETS - 1);
            buckets[b].bounds = buckets[b].bounds.union(it.bounds);
            buckets[b].cone = buckets[b].cone.union(it.cone);
            buckets[b].energy += it.energy;
            buckets[b].count += 1;
        }

        // Prefix (left) and suffix (right) scans over split planes 1..SAOH_BUCKETS.
        let mut left_prefix = [Bucket::empty(); SAOH_BUCKETS - 1];
        let mut acc = Bucket::empty();
        for i in 0..(SAOH_BUCKETS - 1) {
            if buckets[i].count > 0 {
                acc.bounds = acc.bounds.union(buckets[i].bounds);
                acc.cone = acc.cone.union(buckets[i].cone);
                acc.energy += buckets[i].energy;
                acc.count += buckets[i].count;
            }
            left_prefix[i] = acc;
        }

        let kr = max_ext / axis_ext;
        let mut right_acc = Bucket::empty();
        for i in (1..SAOH_BUCKETS).rev() {
            if buckets[i].count > 0 {
                right_acc.bounds = right_acc.bounds.union(buckets[i].bounds);
                right_acc.cone = right_acc.cone.union(buckets[i].cone);
                right_acc.energy += buckets[i].energy;
                right_acc.count += buckets[i].count;
            }
            let l = left_prefix[i - 1];
            if l.count == 0 || right_acc.count == 0 {
                continue;
            }
            let l_cost = l.energy * l.bounds.surface_area().max(1e-6) * l.cone.measure();
            let r_cost = right_acc.energy
                * right_acc.bounds.surface_area().max(1e-6)
                * right_acc.cone.measure();
            let cost = kr * (l_cost + r_cost) / (parent_area * parent_measure);
            if cost < best_cost {
                best_cost = cost;
                best_axis = axis;
                best_bucket = i;
            }
        }
    }

    if !best_cost.is_finite() {
        return None;
    }

    let inv_ext = SAOH_BUCKETS as f32 / ext[best_axis];
    let min_c = cbounds.min[best_axis];
    let mut left = 0usize;
    let mut right = items.len();
    while left < right {
        let b =
            (((items[left].centroid[best_axis] - min_c) * inv_ext) as usize).min(SAOH_BUCKETS - 1);
        if b < best_bucket {
            left += 1;
        } else {
            right -= 1;
            items.swap(left, right);
        }
    }
    if left == 0 || left == items.len() {
        None
    } else {
        Some(left)
    }
}

fn luminance(rgb: [f32; 3]) -> f32 {
    0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]
}

fn sub3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
}

fn dot3(a: [f32; 3], b: [f32; 3]) -> f32 {
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
}

fn cross3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

fn normalize3(v: [f32; 3]) -> [f32; 3] {
    let l2 = dot3(v, v);
    if l2 > 1e-20 {
        let inv = l2.sqrt().recip();
        [v[0] * inv, v[1] * inv, v[2] * inv]
    } else {
        [0.0, 1.0, 0.0]
    }
}

fn rotate_toward(a: [f32; 3], b: [f32; 3], theta_d: f32, theta_r: f32) -> [f32; 3] {
    let sin_d = theta_d.sin();
    if sin_d < 1e-5 {
        return a;
    }
    let t = (theta_r / theta_d).clamp(0.0, 1.0);
    let w0 = ((1.0 - t) * theta_d).sin() / sin_d;
    let w1 = (t * theta_d).sin() / sin_d;
    normalize3([
        w0 * a[0] + w1 * b[0],
        w0 * a[1] + w1 * b[1],
        w0 * a[2] + w1 * b[2],
    ])
}

/// CPU mirror of `lightTreeImportance` in `shaders/include/pt_core.slang`, used by unit tests to
/// verify exact PDF normalization and unbiasedness.
#[cfg(test)]
fn eval_node_importance(
    nodes: &[f32],
    node_idx: u32,
    p: [f32; 3],
    n: [f32; 3],
    is_transmissive: bool,
) -> f32 {
    let o = node_idx as usize * LIGHT_TREE_NODE_WORDS;
    let bmin = [nodes[o], nodes[o + 1], nodes[o + 2]];
    let energy = nodes[o + 3];
    let bmax = [nodes[o + 4], nodes[o + 5], nodes[o + 6]];
    let cos_theta_o = nodes[o + 7];
    let axis = [nodes[o + 8], nodes[o + 9], nodes[o + 10]];
    let cos_theta_e = nodes[o + 11];
    let flags = nodes[o + 14].to_bits();
    let sin_theta_o = nodes[o + 15];

    if energy <= 0.0 {
        return 0.0;
    }
    let c = [
        0.5 * (bmin[0] + bmax[0]),
        0.5 * (bmin[1] + bmax[1]),
        0.5 * (bmin[2] + bmax[2]),
    ];
    let ext = [
        0.5 * (bmax[0] - bmin[0]),
        0.5 * (bmax[1] - bmin[1]),
        0.5 * (bmax[2] - bmin[2]),
    ];
    let r = (dot3(ext, ext)).sqrt() * 1.002 + 1e-4;
    let dvec = sub3(c, p);
    let dist2 = dot3(dvec, dvec);
    let dist = dist2.max(1e-12).sqrt();
    let inv_dist = 1.0 / dist;
    let ddir = [dvec[0] * inv_dist, dvec[1] * inv_dist, dvec[2] * inv_dist];
    let d_min2 = dist2.max(r * r);

    let (sin_u, cos_u) = if dist > r {
        let su = (r * inv_dist).min(1.0);
        (su, (1.0 - su * su).max(0.0).sqrt())
    } else {
        (1.0, 0.0)
    };

    // Receiver cosine term.
    let cos_i_prime = if is_transmissive || dist <= r {
        1.0
    } else {
        let cos_i = dot3(n, ddir).clamp(-1.0, 1.0);
        if cos_i >= cos_u {
            1.0
        } else {
            let sin_i = (1.0 - cos_i * cos_i).max(0.0).sqrt();
            (cos_i * cos_u + sin_i * sin_u).max(0.0)
        }
    };
    if cos_i_prime <= 0.0 {
        return 0.0;
    }

    // Emitter orientation cone term.
    let emit_factor = if (flags & FLAG_OMNI) != 0 || dist <= r {
        1.0
    } else {
        let cos_t = if (flags & FLAG_TWO_SIDED) != 0 {
            dot3(axis, ddir).abs().clamp(0.0, 1.0)
        } else {
            (-dot3(axis, ddir)).clamp(-1.0, 1.0)
        };
        // Subtract theta_u from theta.
        let (cos_t1, sin_t1) = if cos_t >= cos_u {
            (1.0f32, 0.0f32)
        } else {
            let sin_t = (1.0 - cos_t * cos_t).max(0.0).sqrt();
            let ct1 = (cos_t * cos_u + sin_t * sin_u).clamp(-1.0, 1.0);
            (ct1, (1.0 - ct1 * ct1).max(0.0).sqrt())
        };
        // Subtract theta_o from theta_1.
        let cos_t_prime = if cos_t1 >= cos_theta_o {
            1.0
        } else {
            (cos_t1 * cos_theta_o + sin_t1 * sin_theta_o).clamp(-1.0, 1.0)
        };
        if cos_t_prime <= cos_theta_e {
            0.0
        } else {
            cos_t_prime.max(1e-4)
        }
    };
    if emit_factor <= 0.0 {
        return 0.0;
    }
    energy * cos_i_prime * emit_factor / d_min2
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::pack::{pack_emitters, pack_lights};
    use verion_scene::{Instance, Light, Material, Mesh, Scene, Transform};

    fn emissive_mat(emission: [f32; 3]) -> Material {
        let mut m = Material::default();
        m.base.emission = emission;
        m
    }

    fn quad_mesh(size: f32) -> Mesh {
        let h = 0.5 * size;
        // CCW winding gives outward normal +Y.
        Mesh::new(
            vec![[-h, 0.0, h], [h, 0.0, h], [h, 0.0, -h], [-h, 0.0, -h]],
            None,
            None,
            vec![0, 1, 2, 0, 2, 3],
        )
        .unwrap()
    }

    fn pdf_via_trail(tree: &LightTree, tri_idx: usize, p: [f32; 3], n: [f32; 3]) -> f32 {
        let mut node = 0u32;
        let mut trail = tree.bit_trails[tri_idx];
        let mut pdf = 1.0f32;
        loop {
            let o = node as usize * LIGHT_TREE_NODE_WORDS;
            let right_or_leaf = tree.nodes[o + 13].to_bits();
            if (right_or_leaf & LEAF_SENTINEL) != 0 {
                assert_eq!(tree.nodes[o + 12].to_bits(), tri_idx as u32);
                return pdf;
            }
            let left = tree.nodes[o + 12].to_bits();
            let right = right_or_leaf;
            let wl = eval_node_importance(&tree.nodes, left, p, n, false);
            let wr = eval_node_importance(&tree.nodes, right, p, n, false);
            let sum = wl + wr;
            if sum <= 0.0 {
                return 0.0;
            }
            let go_right = (trail & 1) != 0;
            trail >>= 1;
            if go_right {
                pdf *= wr / sum;
                node = right;
            } else {
                pdf *= wl / sum;
                node = left;
            }
        }
    }

    fn sample_tree(tree: &LightTree, p: [f32; 3], n: [f32; 3], mut u: f32) -> Option<(u32, f32)> {
        if tree.node_count == 0 {
            return None;
        }
        let mut node = 0u32;
        let mut pdf = 1.0f32;
        loop {
            let o = node as usize * LIGHT_TREE_NODE_WORDS;
            let right_or_leaf = tree.nodes[o + 13].to_bits();
            if (right_or_leaf & LEAF_SENTINEL) != 0 {
                let imp = eval_node_importance(&tree.nodes, node, p, n, false);
                return (imp > 0.0).then_some((tree.nodes[o + 12].to_bits(), pdf));
            }
            let left = tree.nodes[o + 12].to_bits();
            let right = right_or_leaf;
            let wl = eval_node_importance(&tree.nodes, left, p, n, false);
            let wr = eval_node_importance(&tree.nodes, right, p, n, false);
            let sum = wl + wr;
            if sum <= 0.0 {
                return None;
            }
            let pl = wl / sum;
            if u < pl {
                u = (u / pl).min(0.999_999);
                pdf *= pl;
                node = left;
            } else {
                u = ((u - pl) / (1.0 - pl)).min(0.999_999);
                pdf *= 1.0 - pl;
                node = right;
            }
        }
    }

    #[test]
    fn pdf_sums_to_one_and_favors_nearby_emitters() {
        let mut scene = Scene::new();
        let mesh = scene.add_mesh(quad_mesh(0.5));
        let mat_bright = scene.add_material(emissive_mat([10.0, 10.0, 10.0]));
        let mat_dim = scene.add_material(emissive_mat([1.0, 1.0, 1.0]));

        // Place 16 ceiling emitters across a 20m hall (normals facing -Y via 180° X rotation).
        let rot_down: Transform = [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, -1.0, 0.0, 0.0],
            [0.0, 0.0, -1.0, 0.0],
        ];
        for i in 0..16 {
            let mut xf = rot_down;
            xf[0][3] = (i as f32 - 7.5) * 1.5;
            xf[1][3] = 3.0;
            xf[2][3] = if i % 2 == 0 { -1.0 } else { 1.0 };
            let m = if i == 12 { mat_bright } else { mat_dim };
            scene
                .add_instance(Instance {
                    mesh,
                    material: m,
                    transform: xf,
                })
                .unwrap();
        }

        let emitters = pack_emitters(&scene);
        let lights = pack_lights(&scene);
        let tree = build_light_tree(&emitters, &lights);
        assert_eq!(tree.node_count, emitters.count() * 2 - 1);

        // Shading point right beneath emitter 12, facing +Y.
        let p = [(12.0 - 7.5) * 1.5, 0.0, -1.0];
        let n = [0.0, 1.0, 0.0];
        let mut pdf_sum = 0.0f32;
        for tri in 0..emitters.count() as usize {
            pdf_sum += pdf_via_trail(&tree, tri, p, n);
        }
        assert!(
            (pdf_sum - 1.0).abs() < 1e-4,
            "PDF over all triangles must sum to 1.0, got {pdf_sum}"
        );

        // Nearby bright emitter (triangles 24, 25) should have much higher PDF than far dim emitter (0, 1).
        let p_near = pdf_via_trail(&tree, 24, p, n) + pdf_via_trail(&tree, 25, p, n);
        let p_far = pdf_via_trail(&tree, 0, p, n) + pdf_via_trail(&tree, 1, p, n);
        assert!(
            p_near > 20.0 * p_far,
            "nearby bright emitter ({p_near}) must strongly dominate far dim emitter ({p_far})"
        );

        // Sampling must match bit-trail PDFs.
        for k in 0..64 {
            let u = (k as f32 + 0.5) / 64.0;
            let (id, s_pdf) = sample_tree(&tree, p, n, u).expect("sample must succeed");
            let t_pdf = pdf_via_trail(&tree, id as usize, p, n);
            assert!(
                (s_pdf - t_pdf).abs() < 1e-5,
                "sampled pdf {s_pdf} != bit-trail pdf {t_pdf} for tri {id}"
            );
        }

        // A floor normal pointing -Y cannot see any ceiling emitter above it: total PDF == 0.
        let mut back_sum = 0.0f32;
        for tri in 0..emitters.count() as usize {
            back_sum += pdf_via_trail(&tree, tri, p, [0.0, -1.0, 0.0]);
        }
        assert_eq!(back_sum, 0.0);
    }

    #[test]
    fn mixed_analytic_and_emissive_lights_build_cleanly() {
        let mut scene = Scene::new();
        let mesh = scene.add_mesh(quad_mesh(1.0));
        let mat = scene.add_material(emissive_mat([4.0, 4.0, 4.0]));
        scene
            .add_instance(Instance {
                mesh,
                material: mat,
                transform: [
                    [1.0, 0.0, 0.0, 0.0],
                    [0.0, -1.0, 0.0, 4.0],
                    [0.0, 0.0, -1.0, 0.0],
                ],
            })
            .unwrap();
        scene.add_light(Light::Point {
            position: [2.0, 2.0, 0.0],
            color: [1.0, 1.0, 1.0],
            intensity: 20.0,
        });
        scene.add_light(Light::Directional {
            direction: [0.0, -1.0, 0.0],
            color: [1.0, 1.0, 1.0],
            intensity: 3.0,
        });

        let emitters = pack_emitters(&scene);
        let lights = pack_lights(&scene);
        let tree = build_light_tree(&emitters, &lights);
        assert_eq!(tree.distant_count, 1);
        // 2 emitter tris + 1 point light = 3 leaves -> 5 nodes.
        assert_eq!(tree.node_count, 5);

        let p = [1.8, 0.0, 0.0];
        let n = [0.0, 1.0, 0.0];
        let mut hit_analytic = false;
        let mut hit_tri = false;
        for k in 0..32 {
            let (id, pdf) = sample_tree(&tree, p, n, (k as f32 + 0.5) / 32.0).unwrap();
            assert!(pdf > 0.0);
            if (id & ANALYTIC_TAG) != 0 {
                hit_analytic = true;
            } else {
                hit_tri = true;
            }
        }
        assert!(hit_analytic && hit_tri);
    }
}
