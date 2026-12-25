//! Catmull-Clark quad subdivision, Loop triangle subdivision, and true geometric micro-displacement.

use std::collections::HashMap;

use crate::{Image, Mesh, MeshError};

/// Performs `levels` iterations of exact Loop subdivision on a triangle `Mesh` (including boundary
/// crease preservation, UV/color interpolation, and recomputed area-weighted smooth normals).
pub fn subdivide_loop(mesh: &Mesh, levels: u32) -> Result<Mesh, MeshError> {
    let mut cur = mesh.clone();
    for _ in 0..levels {
        cur = subdivide_loop_once(&cur)?;
    }
    Ok(cur)
}

fn subdivide_loop_once(mesh: &Mesh) -> Result<Mesh, MeshError> {
    let pos = mesh.positions();
    let idx = mesh.indices();
    let uvs = mesh.uvs();
    let n_verts = pos.len();
    let n_tris = idx.len() / 3;

    // Edge -> list of opposite vertices (1 = boundary edge, 2 = interior manifold edge).
    let mut edge_opps: HashMap<(u32, u32), Vec<u32>> = HashMap::with_capacity(n_tris * 2);
    let mut vert_neighbors: Vec<Vec<u32>> = vec![Vec::new(); n_verts];

    let edge_key = |a: u32, b: u32| if a < b { (a, b) } else { (b, a) };

    for t in 0..n_tris {
        let a = idx[3 * t];
        let b = idx[3 * t + 1];
        let c = idx[3 * t + 2];
        for &(u, v, opp) in &[(a, b, c), (b, c, a), (c, a, b)] {
            edge_opps.entry(edge_key(u, v)).or_default().push(opp);
            if !vert_neighbors[u as usize].contains(&v) {
                vert_neighbors[u as usize].push(v);
            }
            if !vert_neighbors[v as usize].contains(&u) {
                vert_neighbors[v as usize].push(u);
            }
        }
    }

    // Track boundary neighbors per vertex for crease-preserving boundary smoothing.
    let mut boundary_neighbors: Vec<Vec<u32>> = vec![Vec::new(); n_verts];
    for (&(u, v), opps) in &edge_opps {
        if opps.len() == 1 {
            boundary_neighbors[u as usize].push(v);
            boundary_neighbors[v as usize].push(u);
        }
    }

    // 1. Update original (even) vertices using Loop masks.
    let mut new_pos = Vec::with_capacity(n_verts + edge_opps.len());
    let mut new_uvs = uvs.map(|_| Vec::with_capacity(n_verts + edge_opps.len()));

    for v in 0..n_verts {
        let p = pos[v];
        let b_nbrs = &boundary_neighbors[v];
        let np = if b_nbrs.len() == 2 {
            let p0 = pos[b_nbrs[0] as usize];
            let p1 = pos[b_nbrs[1] as usize];
            [
                0.75 * p[0] + 0.125 * (p0[0] + p1[0]),
                0.75 * p[1] + 0.125 * (p0[1] + p1[1]),
                0.75 * p[2] + 0.125 * (p0[2] + p1[2]),
            ]
        } else if !b_nbrs.is_empty() {
            // Corner or non-manifold boundary vertex: pin position.
            p
        } else {
            let nbrs = &vert_neighbors[v];
            let n = nbrs.len();
            if n == 0 {
                p
            } else {
                let beta = if n == 3 {
                    3.0 / 16.0
                } else {
                    let nf = n as f32;
                    let c = 0.375 + 0.25 * (std::f32::consts::TAU / nf).cos();
                    (0.625 - c * c) / nf
                };
                let self_w = 1.0 - n as f32 * beta;
                let mut sum = [p[0] * self_w, p[1] * self_w, p[2] * self_w];
                for &nb in nbrs {
                    let q = pos[nb as usize];
                    sum[0] += beta * q[0];
                    sum[1] += beta * q[1];
                    sum[2] += beta * q[2];
                }
                sum
            }
        };
        new_pos.push(np);
        if let (Some(src_uv), Some(dst_uv)) = (uvs, new_uvs.as_mut()) {
            dst_uv.push(src_uv[v]);
        }
    }

    // 2. Create odd (edge midpoint) vertices.
    let mut edge_mid: HashMap<(u32, u32), u32> = HashMap::with_capacity(edge_opps.len());
    for (&(u, v), opps) in &edge_opps {
        let id = new_pos.len() as u32;
        edge_mid.insert((u, v), id);
        let pu = pos[u as usize];
        let pv = pos[v as usize];
        let mp = if opps.len() == 2 {
            let po0 = pos[opps[0] as usize];
            let po1 = pos[opps[1] as usize];
            [
                0.375 * (pu[0] + pv[0]) + 0.125 * (po0[0] + po1[0]),
                0.375 * (pu[1] + pv[1]) + 0.125 * (po0[1] + po1[1]),
                0.375 * (pu[2] + pv[2]) + 0.125 * (po0[2] + po1[2]),
            ]
        } else {
            [
                0.5 * (pu[0] + pv[0]),
                0.5 * (pu[1] + pv[1]),
                0.5 * (pu[2] + pv[2]),
            ]
        };
        new_pos.push(mp);
        if let (Some(src_uv), Some(dst_uv)) = (uvs, new_uvs.as_mut()) {
            let uu = src_uv[u as usize];
            let uv = src_uv[v as usize];
            dst_uv.push([0.5 * (uu[0] + uv[0]), 0.5 * (uu[1] + uv[1])]);
        }
    }

    // 3. Subdivide each triangle into 4 child triangles.
    let mut new_idx = Vec::with_capacity(idx.len() * 4);
    for t in 0..n_tris {
        let a = idx[3 * t];
        let b = idx[3 * t + 1];
        let c = idx[3 * t + 2];
        let ab = edge_mid[&edge_key(a, b)];
        let bc = edge_mid[&edge_key(b, c)];
        let ca = edge_mid[&edge_key(c, a)];
        new_idx.extend_from_slice(&[a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca]);
    }

    let normals = recompute_smooth_normals(&new_pos, &new_idx);
    Mesh::new(new_pos, Some(normals), new_uvs, new_idx)
}

/// Performs `levels` iterations of exact **Catmull-Clark** subdivision on a quad cage
/// (`quads`: 4 vertex indices per quad) and returns a triangulated smooth `Mesh`.
pub fn subdivide_catmull_clark(
    positions: &[[f32; 3]],
    quads: &[[u32; 4]],
    uvs: Option<&[[f32; 2]]>,
    levels: u32,
) -> Result<Mesh, MeshError> {
    let mut cur_pos = positions.to_vec();
    let mut cur_quads = quads.to_vec();
    let mut cur_uvs = uvs.map(|u| u.to_vec());

    for _ in 0..levels {
        let (np, nq, nu) = catmull_clark_step(&cur_pos, &cur_quads, cur_uvs.as_deref());
        cur_pos = np;
        cur_quads = nq;
        cur_uvs = nu;
    }

    let mut indices = Vec::with_capacity(cur_quads.len() * 6);
    for &[a, b, c, d] in &cur_quads {
        indices.extend_from_slice(&[a, b, c, a, c, d]);
    }
    let normals = recompute_smooth_normals(&cur_pos, &indices);
    Mesh::new(cur_pos, Some(normals), cur_uvs, indices)
}

type QuadMeshStep = (Vec<[f32; 3]>, Vec<[u32; 4]>, Option<Vec<[f32; 2]>>);

fn catmull_clark_step(
    pos: &[[f32; 3]],
    quads: &[[u32; 4]],
    uvs: Option<&[[f32; 2]]>,
) -> QuadMeshStep {
    let nv = pos.len();
    let nf = quads.len();
    let edge_key = |a: u32, b: u32| if a < b { (a, b) } else { (b, a) };

    // 1. Face points.
    let mut face_pts = Vec::with_capacity(nf);
    let mut face_uvs = uvs.map(|_| Vec::with_capacity(nf));
    let mut edge_faces: HashMap<(u32, u32), Vec<usize>> = HashMap::with_capacity(nf * 2);
    let mut vert_faces: Vec<Vec<usize>> = vec![Vec::new(); nv];

    for (fi, &q) in quads.iter().enumerate() {
        let mut c = [0.0f32; 3];
        let mut cuv = [0.0f32; 2];
        for &vi in &q {
            let p = pos[vi as usize];
            c[0] += p[0] * 0.25;
            c[1] += p[1] * 0.25;
            c[2] += p[2] * 0.25;
            if let Some(su) = uvs {
                cuv[0] += su[vi as usize][0] * 0.25;
                cuv[1] += su[vi as usize][1] * 0.25;
            }
            vert_faces[vi as usize].push(fi);
        }
        face_pts.push(c);
        if let Some(fu) = face_uvs.as_mut() {
            fu.push(cuv);
        }
        for k in 0..4 {
            let a = q[k];
            let b = q[(k + 1) & 3];
            edge_faces.entry(edge_key(a, b)).or_default().push(fi);
        }
    }

    // 2. Edge points & per-vertex edge midpoints.
    let mut vert_edge_mids: Vec<Vec<[f32; 3]>> = vec![Vec::new(); nv];
    let mut vert_boundary_mids: Vec<Vec<[f32; 3]>> = vec![Vec::new(); nv];

    let mut new_pos = Vec::with_capacity(nv + nf + edge_faces.len());
    let mut new_uvs = uvs.map(|_| Vec::with_capacity(nv + nf + edge_faces.len()));

    // Reserve indices `0..nv` for updated original vertices.
    new_pos.resize(nv, [0.0; 3]);
    if let (Some(su), Some(du)) = (uvs, new_uvs.as_mut()) {
        du.extend_from_slice(su);
    }

    // Indices `nv..nv+nf` for face points.
    let face_base = nv as u32;
    new_pos.extend_from_slice(&face_pts);
    if let (Some(fu), Some(du)) = (face_uvs.as_ref(), new_uvs.as_mut()) {
        du.extend_from_slice(fu);
    }

    // Edge points follow.
    let mut edge_idx: HashMap<(u32, u32), u32> = HashMap::with_capacity(edge_faces.len());
    for (&(a, b), adj) in &edge_faces {
        let pa = pos[a as usize];
        let pb = pos[b as usize];
        let mid = [
            0.5 * (pa[0] + pb[0]),
            0.5 * (pa[1] + pb[1]),
            0.5 * (pa[2] + pb[2]),
        ];
        vert_edge_mids[a as usize].push(mid);
        vert_edge_mids[b as usize].push(mid);
        let ep = if adj.len() == 2 {
            let f0 = face_pts[adj[0]];
            let f1 = face_pts[adj[1]];
            [
                0.25 * (pa[0] + pb[0] + f0[0] + f1[0]),
                0.25 * (pa[1] + pb[1] + f0[1] + f1[1]),
                0.25 * (pa[2] + pb[2] + f0[2] + f1[2]),
            ]
        } else {
            vert_boundary_mids[a as usize].push(mid);
            vert_boundary_mids[b as usize].push(mid);
            mid
        };
        let id = new_pos.len() as u32;
        edge_idx.insert((a, b), id);
        new_pos.push(ep);
        if let (Some(su), Some(du)) = (uvs, new_uvs.as_mut()) {
            let ua = su[a as usize];
            let ub = su[b as usize];
            du.push([0.5 * (ua[0] + ub[0]), 0.5 * (ua[1] + ub[1])]);
        }
    }

    // 3. Update original vertices via Catmull-Clark `(F + 2R + (n - 3)P) / n` (or boundary crease).
    for v in 0..nv {
        let p = pos[v];
        let b_mids = &vert_boundary_mids[v];
        new_pos[v] = if b_mids.len() == 2 {
            [
                0.5 * p[0] + 0.25 * (b_mids[0][0] + b_mids[1][0]),
                0.5 * p[1] + 0.25 * (b_mids[0][1] + b_mids[1][1]),
                0.5 * p[2] + 0.25 * (b_mids[0][2] + b_mids[1][2]),
            ]
        } else if !b_mids.is_empty() {
            p
        } else {
            let f_list = &vert_faces[v];
            let e_list = &vert_edge_mids[v];
            let n = f_list.len().max(1) as f32;
            let mut f_avg = [0.0f32; 3];
            for &fi in f_list {
                let fp = face_pts[fi];
                f_avg[0] += fp[0] / n;
                f_avg[1] += fp[1] / n;
                f_avg[2] += fp[2] / n;
            }
            let en = e_list.len().max(1) as f32;
            let mut r_avg = [0.0f32; 3];
            for &em in e_list {
                r_avg[0] += em[0] / en;
                r_avg[1] += em[1] / en;
                r_avg[2] += em[2] / en;
            }
            [
                (f_avg[0] + 2.0 * r_avg[0] + (n - 3.0) * p[0]) / n,
                (f_avg[1] + 2.0 * r_avg[1] + (n - 3.0) * p[1]) / n,
                (f_avg[2] + 2.0 * r_avg[2] + (n - 3.0) * p[2]) / n,
            ]
        };
    }

    // 4. Emit 4 child quads per input quad.
    let mut new_quads = Vec::with_capacity(nf * 4);
    for (fi, &q) in quads.iter().enumerate() {
        let f_id = face_base + fi as u32;
        let e0 = edge_idx[&edge_key(q[0], q[1])];
        let e1 = edge_idx[&edge_key(q[1], q[2])];
        let e2 = edge_idx[&edge_key(q[2], q[3])];
        let e3 = edge_idx[&edge_key(q[3], q[0])];
        new_quads.push([q[0], e0, f_id, e3]);
        new_quads.push([e0, q[1], e1, f_id]);
        new_quads.push([f_id, e1, q[2], e2]);
        new_quads.push([e3, f_id, e2, q[3]]);
    }
    (new_pos, new_quads, new_uvs)
}

/// Applies true geometric displacement along vertex smooth normals using a procedural height
/// function `height(position, normal, uv)` and recomputes smooth geometric normals.
pub fn displace_mesh(
    mesh: &Mesh,
    height: impl Fn([f32; 3], [f32; 3], [f32; 2]) -> f32,
    scale: f32,
    midlevel: f32,
) -> Result<Mesh, MeshError> {
    let src_pos = mesh.positions();
    let idx = mesh.indices();
    let base_normals = mesh
        .normals()
        .map(|n| n.to_vec())
        .unwrap_or_else(|| recompute_smooth_normals(src_pos, idx));
    let uvs = mesh.uvs();

    let mut new_pos = Vec::with_capacity(src_pos.len());
    for (i, (&p, &n)) in src_pos.iter().zip(&base_normals).enumerate() {
        let uv = uvs.map_or([0.0, 0.0], |u| u[i]);
        let disp = (height(p, n, uv) - midlevel) * scale;
        new_pos.push([p[0] + n[0] * disp, p[1] + n[1] * disp, p[2] + n[2] * disp]);
    }
    let normals = recompute_smooth_normals(&new_pos, idx);
    Mesh::new(
        new_pos,
        Some(normals),
        uvs.map(|u| u.to_vec()),
        idx.to_vec(),
    )
}

/// Applies true geometric displacement using a heightmap `Image` (bilinear repeat-wrapped red channel).
pub fn displace_mesh_image(
    mesh: &Mesh,
    image: &Image,
    scale: f32,
    midlevel: f32,
) -> Result<Mesh, MeshError> {
    let w = image.width() as usize;
    let h = image.height() as usize;
    let px = image.pixels();
    displace_mesh(
        mesh,
        |_, _, uv| {
            let u = uv[0].rem_euclid(1.0) * w as f32 - 0.5;
            let v = uv[1].rem_euclid(1.0) * h as f32 - 0.5;
            let x0 = (u.floor() as isize).rem_euclid(w as isize) as usize;
            let y0 = (v.floor() as isize).rem_euclid(h as isize) as usize;
            let x1 = (x0 + 1) % w;
            let y1 = (y0 + 1) % h;
            let fx = u - u.floor();
            let fy = v - v.floor();
            let c00 = px[y0 * w + x0][0];
            let c10 = px[y0 * w + x1][0];
            let c01 = px[y1 * w + x0][0];
            let c11 = px[y1 * w + x1][0];
            let c0 = c00 + (c10 - c00) * fx;
            let c1 = c01 + (c11 - c01) * fx;
            c0 + (c1 - c0) * fy
        },
        scale,
        midlevel,
    )
}

/// Recomputes area-weighted smooth vertex normals for an indexed triangle mesh.
pub fn recompute_smooth_normals(positions: &[[f32; 3]], indices: &[u32]) -> Vec<[f32; 3]> {
    let mut acc = vec![[0.0f32; 3]; positions.len()];
    for tri in indices.as_chunks::<3>().0 {
        let (i0, i1, i2) = (tri[0] as usize, tri[1] as usize, tri[2] as usize);
        let p0 = positions[i0];
        let p1 = positions[i1];
        let p2 = positions[i2];
        let e1 = [p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]];
        let e2 = [p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]];
        let c = [
            e1[1] * e2[2] - e1[2] * e2[1],
            e1[2] * e2[0] - e1[0] * e2[2],
            e1[0] * e2[1] - e1[1] * e2[0],
        ];
        for &idx in &[i0, i1, i2] {
            acc[idx][0] += c[0];
            acc[idx][1] += c[1];
            acc[idx][2] += c[2];
        }
    }
    acc.into_iter()
        .map(|n| {
            let l = (n[0] * n[0] + n[1] * n[1] + n[2] * n[2]).sqrt();
            if l > 1e-12 {
                [n[0] / l, n[1] / l, n[2] / l]
            } else {
                [0.0, 1.0, 0.0]
            }
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn catmull_clark_cube_smooths_into_sphere_like_surface() {
        let pos = [
            [-1.0, -1.0, -1.0],
            [1.0, -1.0, -1.0],
            [1.0, 1.0, -1.0],
            [-1.0, 1.0, -1.0],
            [-1.0, -1.0, 1.0],
            [1.0, -1.0, 1.0],
            [1.0, 1.0, 1.0],
            [-1.0, 1.0, 1.0],
        ];
        let quads = [
            [4, 5, 6, 7],
            [1, 0, 3, 2],
            [0, 4, 7, 3],
            [5, 1, 2, 6],
            [3, 7, 6, 2],
            [0, 1, 5, 4],
        ];
        let mesh = subdivide_catmull_clark(&pos, &quads, None, 3).unwrap();
        assert_eq!(mesh.indices().len(), 6 * 64 * 6);
        // Every vertex radius converges tightly toward the Catmull-Clark limit sphere (~1.01..1.05).
        let radii: Vec<f32> = mesh
            .positions()
            .iter()
            .map(|p| (p[0] * p[0] + p[1] * p[1] + p[2] * p[2]).sqrt())
            .collect();
        let min_r = radii.iter().copied().fold(f32::MAX, f32::min);
        let max_r = radii.iter().copied().fold(0.0f32, f32::max);
        assert!(max_r - min_r < 0.12, "min={min_r}, max={max_r}");
    }

    #[test]
    fn loop_subdivision_and_displacement_increase_geometry_and_modify_silhouette() {
        let base = Mesh::new(
            vec![
                [-1.0, 0.0, 1.0],
                [1.0, 0.0, 1.0],
                [1.0, 0.0, -1.0],
                [-1.0, 0.0, -1.0],
            ],
            Some(vec![[0.0, 1.0, 0.0]; 4]),
            Some(vec![[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]]),
            vec![0, 1, 2, 0, 2, 3],
        )
        .unwrap();
        let sub = subdivide_loop(&base, 3).unwrap();
        assert_eq!(sub.indices().len(), 2 * 64 * 3);
        let disp = displace_mesh(
            &sub,
            |p, _, _| (p[0] * 3.0).cos() * (p[2] * 3.0).cos() * 0.5 + 0.5,
            0.4,
            0.5,
        )
        .unwrap();
        let max_y = disp
            .positions()
            .iter()
            .map(|p| p[1])
            .fold(f32::MIN, f32::max);
        let min_y = disp
            .positions()
            .iter()
            .map(|p| p[1])
            .fold(f32::MAX, f32::min);
        assert!(
            max_y > 0.15 && min_y < -0.15,
            "min_y={min_y}, max_y={max_y}"
        );
    }
}
