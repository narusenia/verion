//! Host-side scene packing shared by the backends: the flat word tables the Slang kernels read
//! (layouts documented next to the bindings in `shaders/include/pt_core.slang`) and the
//! per-dispatch parameter block. Nothing here touches a GPU API, so both backends upload the same
//! bytes and the images differ only by what the hardware does.

use std::collections::HashMap;

use verion_scene::{Camera, Image, ImageId, Light, Scene, Transform};

use crate::{Adaptive, Restir};

/// Path length limit. Radiance beyond it is dropped, so closed furnaces read slightly dark.
pub const MAX_DEPTH: u32 = 8;
/// Hard upper bound for `PathConfig::max_depth` (used to size wavefront count/arg buffers once).
pub const MAX_DEPTH_CAP: u32 = 32;
/// Maximum number of material textures in `TexHeap` (`shaders/include/tex_heap.slang`).
pub const MAX_TEXTURES: usize = 1024;
/// Words of the parameter block; must match `params` in `shaders/include/pt_core.slang`.
pub const PARAM_WORDS: usize = 128;
pub const MATERIAL_WORDS: usize = 56;
pub const LIGHT_WORDS: usize = 20;
/// Interleaved per-vertex UV & color attribute stride (`[u0, v0, u1, v1, r, g, b, a]`).
pub const VERTEX_UV_ATTR_FLOATS: usize = 8;

/// The directional-albedo tables of the BSDF (GGX, sheen, rough dielectric), little-endian float32, in the order
/// `pt_core.slang` expects. Written by `scripts/gen_*_albedo.py`. They live in the `lights` buffer, not in the shader:
/// a `static const` array in a shader becomes per-thread local memory.
const ALBEDO_TABLES: [&[u8]; 3] = [
    include_bytes!("../tables/ggx_albedo.f32"),
    include_bytes!("../tables/sheen_albedo.f32"),
    include_bytes!("../tables/dielectric_albedo.f32"),
];

/// Words of the albedo tables in `lights` (`ALBEDO_WORDS` in pt_core.slang).
pub const ALBEDO_WORDS: usize = 1024 + 256 + 4608;
/// Words per emissive triangle; must match `shaders/include/pt_core.slang`.
pub const EMITTER_WORDS: usize = 16;
/// Words per record in the instance table; must match `shaders/normals.slang`.
pub const INSTANCE_WORDS: usize = 16;

/// Environment map tables for importance sampling (empty when the scene has none).
#[derive(Default)]
pub struct Env {
    pub pixels: Vec<f32>,
    pub marginal: Vec<f32>,
    pub conditional: Vec<f32>,
    pub width: u32,
    pub height: u32,
    /// `w * h / (2 pi^2 W)`: turns a texel luminance into a solid-angle density.
    pub pdf_scale: f32,
    /// Average hemispherical irradiance `0.25 * integral(L dOmega)` for balancing against local lights.
    pub avg_irradiance: f32,
}

/// Where one mesh sits in the concatenated vertex and index tables.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct MeshRange {
    pub vertex_offset: u32,
    pub vertex_count: u32,
    pub index_offset: u32,
    pub index_count: u32,
}

/// The scene-wide constants of the parameter block.
#[derive(Clone, Copy, Debug)]
pub struct SceneInfo {
    pub light_count: u32,
    pub emitter_count: u32,
    pub env_width: u32,
    pub env_height: u32,
    pub env_pdf_scale: f32,
    /// Environment lights summed into one uniform sky.
    pub sky: [f32; 3],
    /// The light table ends with the virtual main light, which owns slot 3 instead of the environment map.
    pub virtual_light: bool,
    /// Camera rays that miss return black (`Scene::transparent_background`).
    pub transparent_background: bool,
    /// Light group (`0..8`) receiving environment/sky radiance.
    pub env_light_group: u8,
    /// Any material in the scene has `opacity < 1` or an opacity texture (skips `opacityAt` when false).
    pub has_translucent: bool,
    /// Any material in the scene has `transmission > 0` or `dispersion > 0`.
    pub has_transmission: bool,
    /// Any material in the scene uses clearcoat, sheen, iridescence, or anisotropy.
    pub has_layered: bool,
    /// Any material in the scene uses random-walk SSS or homogeneous volume absorption.
    pub has_sss: bool,
    /// Any instance in the scene is marked `instance_flags::SHADOW_CATCHER`.
    pub has_shadow_catcher: bool,
    /// Number of heterogeneous 3D volumes in `sceneExt`.
    pub volume_count: u32,
    /// Word offset of volume headers in `sceneExt`.
    pub volume_word_offset: u32,
    /// Word offset of procedural shader graph bytecode in `sceneExt`.
    pub shader_graph_word_offset: u32,
    /// Number of procedural shader graph instructions in `sceneExt`.
    pub shader_graph_count: u32,
    /// Number of SAOH Spatial Light Tree nodes appended after the emitter alias table in `emit_cdf`.
    pub light_tree_nodes: u32,
    /// Number of directional (`kind == 1`) analytic lights.
    pub distant_light_count: u32,
    /// Average hemispherical irradiance of the environment map (`0.0` when absent).
    pub env_avg_irradiance: f32,
}

/// The camera as the shaders read it, replaceable without touching the rest of the scene.
#[derive(Clone, Copy, Debug)]
pub struct View {
    /// `tan(fov/2)` (perspective) or `ortho_scale / 2` (orthographic) at 2, camera-to-world rows from 4.
    pub camera: [f32; 16],
    pub aperture: f32,
    pub focus: f32,
    /// Lens shift in half-image extents (`Camera::shift`).
    pub shift: [f32; 2],
    pub orthographic: bool,
    pub clip_near: f32,
    pub clip_far: f32,
    pub aperture_blades: u32,
    pub aperture_rotation: f32,
    pub pixel_aspect: f32,
}

impl View {
    pub fn new(cam: &Camera) -> Self {
        let mut camera = [0.0f32; 16];
        camera[2] = if cam.orthographic {
            (0.5 * cam.ortho_scale).max(1e-5)
        } else {
            (cam.vertical_fov * 0.5).tan()
        };
        for (dst, src) in camera[4..].iter_mut().zip(cam.transform.iter().flatten()) {
            *dst = *src;
        }
        Self {
            camera,
            aperture: cam.aperture_radius,
            focus: cam.focus_distance,
            shift: cam.shift,
            orthographic: cam.orthographic,
            clip_near: cam.clip_near.max(0.0),
            clip_far: cam.clip_far.max(0.0),
            aperture_blades: cam.aperture_blades,
            aperture_rotation: cam.aperture_rotation,
            pixel_aspect: if cam.pixel_aspect.is_finite() && cam.pixel_aspect > 0.0 {
                cam.pixel_aspect
            } else {
                1.0
            },
        }
    }

    /// The camera record of the normal and AOV kernels (26 floats).
    pub fn camera_record(&self, width: u32, height: u32) -> [f32; 26] {
        self.camera_record_with_translucent(width, height, true)
    }

    pub fn camera_record_with_translucent(
        &self,
        width: u32,
        height: u32,
        has_translucent: bool,
    ) -> [f32; 26] {
        self.camera_record_region(width, height, has_translucent, [0, 0, width, height])
    }

    /// Camera record with an explicit pixel render region `[x0, y0, full_w, full_h]`.
    pub fn camera_record_region(
        &self,
        width: u32,
        height: u32,
        has_translucent: bool,
        region: [u32; 4],
    ) -> [f32; 26] {
        let mut record = [0.0; 26];
        record[..16].copy_from_slice(&self.camera);
        record[0] = width as f32;
        record[1] = height as f32;
        record[3] = if has_translucent { 1.0 } else { 0.0 };
        record[16..18].copy_from_slice(&self.shift);
        record[18] = if self.orthographic { 1.0 } else { 0.0 };
        record[19] = self.clip_near;
        record[20] = self.clip_far;
        record[21] = self.pixel_aspect;
        record[22] = region[0] as f32;
        record[23] = region[1] as f32;
        record[24] = region[2].max(width) as f32;
        record[25] = region[3].max(height) as f32;
        record
    }

    /// Extended camera record for `shaders/gbuffer.slang` (43 floats):
    /// - `0..18`: current camera (`w, h, tan_or_half_h, has_translucent, c2w[12], shift[2]`)
    /// - `18`: `has_prev` (`1.0` when `prev` is `Some`, else `0.0`)
    /// - `19`: `prev_tan_or_half_h`
    /// - `20..32`: previous world-to-camera row-major 3x4 affine matrix
    /// - `32..34`: previous lens shift `(x, y)`
    /// - `34`: `orthographic` (`1.0` / `0.0`)
    /// - `35`: `clip_near`
    /// - `36`: `clip_far`
    /// - `37`: `pixel_aspect`
    /// - `38..42`: `region_x, region_y, full_width, full_height`
    /// - `42`: `prev_orthographic` (`1.0` / `0.0`)
    pub fn gbuffer_camera_record(
        &self,
        width: u32,
        height: u32,
        has_translucent: bool,
        prev: Option<&Self>,
    ) -> [f32; 43] {
        self.gbuffer_camera_record_region(
            width,
            height,
            has_translucent,
            prev,
            [0, 0, width, height],
        )
    }

    pub fn gbuffer_camera_record_region(
        &self,
        width: u32,
        height: u32,
        has_translucent: bool,
        prev: Option<&Self>,
        region: [u32; 4],
    ) -> [f32; 43] {
        let mut record = [0.0; 43];
        let base = self.camera_record_region(width, height, has_translucent, region);
        record[..18].copy_from_slice(&base[..18]);
        if let Some(p) = prev {
            record[18] = 1.0;
            record[19] = p.camera[2];
            let inv = invert_affine(&p.camera[4..16]);
            record[20..32].copy_from_slice(&inv);
            record[32..34].copy_from_slice(&p.shift);
            record[42] = if p.orthographic { 1.0 } else { 0.0 };
        }
        record[34..42].copy_from_slice(&base[18..26]);
        record
    }
}

/// Inverts a row-major 3x4 affine matrix `[r00..r03, r10..r13, r20..r23]`.
fn invert_affine(m: &[f32]) -> [f32; 12] {
    let (a, b, c, tx) = (m[0], m[1], m[2], m[3]);
    let (d, e, f, ty) = (m[4], m[5], m[6], m[7]);
    let (g, h, i, tz) = (m[8], m[9], m[10], m[11]);

    let c00 = e * i - f * h;
    let c01 = -(d * i - f * g);
    let c02 = d * h - e * g;
    let det = a * c00 + b * c01 + c * c02;
    if det.abs() < 1e-20 {
        return [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0];
    }
    let inv_det = 1.0 / det;
    let r00 = c00 * inv_det;
    let r01 = -(b * i - c * h) * inv_det;
    let r02 = (b * f - c * e) * inv_det;
    let r10 = c01 * inv_det;
    let r11 = (a * i - c * g) * inv_det;
    let r12 = -(a * f - c * d) * inv_det;
    let r20 = c02 * inv_det;
    let r21 = -(a * h - b * g) * inv_det;
    let r22 = (a * e - b * d) * inv_det;

    let itx = -(r00 * tx + r01 * ty + r02 * tz);
    let ity = -(r10 * tx + r11 * ty + r12 * tz);
    let itz = -(r20 * tx + r21 * ty + r22 * tz);
    [r00, r01, r02, itx, r10, r11, r12, ity, r20, r21, r22, itz]
}

/// Flattens previous-frame instance transforms (12 floats per instance) for `gbuffer.slang`.
/// Falls back to current transforms when `scene.prev_frame()` is absent or has a different count.
pub fn pack_prev_instances(scene: &Scene) -> Vec<f32> {
    let n = scene.instances().len();
    let mut out = Vec::with_capacity(n * 12);
    if let Some(prev) = scene.prev_frame()
        && prev.instance_transforms.len() == n
    {
        for t in &prev.instance_transforms {
            out.extend(t.iter().flatten().copied());
        }
    } else {
        for inst in scene.instances() {
            out.extend(inst.transform.iter().flatten().copied());
        }
    }
    out
}

/// A scene flattened into the tables the kernels read.
pub struct Packed {
    pub positions: Vec<f32>,
    pub indices: Vec<u32>,
    pub uvs: Vec<f32>,
    pub vnormals: Vec<f32>,
    /// Per-vertex Face SDF scalar (`-1.0` when the mesh has no `face_sdf` attribute).
    pub vface_sdf: Vec<f32>,
    /// `INSTANCE_WORDS` per instance.
    pub instances: Vec<u32>,
    pub materials: Vec<f32>,
    pub lights: Vec<u32>,
    pub emitters: Vec<f32>,
    pub emit_cdf: Vec<f32>,
    pub env: Env,
    /// 4 words per texture: 0, width, height, mip level count.
    pub tex_info: Vec<u32>,
    /// Image index per texture slot.
    pub texture_images: Vec<usize>,
    pub meshes: Vec<MeshRange>,
    /// Per instance, in table order: mesh index, object-to-world transform, and hardware ray mask.
    pub tlas: Vec<(usize, Transform, u8)>,
    /// Shared extension storage buffer (heterogeneous volumes + procedural shader graphs).
    pub scene_ext: Vec<u32>,
    pub info: SceneInfo,
    pub view: View,
}

fn world(t: &Transform, p: [f32; 3]) -> [f32; 3] {
    std::array::from_fn(|r| t[r][0] * p[0] + t[r][1] * p[1] + t[r][2] * p[2] + t[r][3])
}

fn luminance(c: [f32; 3]) -> f32 {
    0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
}

/// Vose's Alias Method table: `[prob, alias_bits]` pairs (2 floats per entry) for O(1) discrete sampling.
fn build_alias_table(weights: &[f64]) -> Vec<f32> {
    let n = weights.len();
    if n == 0 {
        return Vec::new();
    }
    let total: f64 = weights.iter().sum();
    if total <= 0.0 {
        let mut out = Vec::with_capacity(n * 2);
        for i in 0..n {
            out.push(1.0);
            out.push(f32::from_bits(i as u32));
        }
        return out;
    }
    let scale = n as f64 / total;
    let mut scaled: Vec<f64> = weights.iter().map(|&w| w * scale).collect();
    let mut small = Vec::new();
    let mut large = Vec::new();
    for (i, &p) in scaled.iter().enumerate() {
        if p < 1.0 {
            small.push(i);
        } else {
            large.push(i);
        }
    }
    let mut prob = vec![1.0f32; n];
    let mut alias = vec![0u32; n];
    while let (Some(l), Some(g)) = (small.pop(), large.pop()) {
        prob[l] = scaled[l] as f32;
        alias[l] = g as u32;
        scaled[g] = (scaled[g] + scaled[l]) - 1.0;
        if scaled[g] < 1.0 {
            small.push(g);
        } else {
            large.push(g);
        }
    }
    for g in large.into_iter().chain(small) {
        prob[g] = 1.0;
        alias[g] = g as u32;
    }
    let mut out = Vec::with_capacity(n * 2);
    for i in 0..n {
        out.push(prob[i]);
        out.push(f32::from_bits(alias[i]));
    }
    out
}

/// Sampling tables over `luminance * sin(theta)`: an alias table over rows and one per row.
fn build_env(scene: &Scene) -> Result<Env, String> {
    let mut maps = scene.lights().iter().filter_map(|l| match *l {
        Light::EnvironmentMap { image, scale } => Some((image, scale)),
        _ => None,
    });
    let first = maps.next();
    if maps.next().is_some() {
        return Err("only one environment map is supported".into());
    }
    let Some((id, scale)) = first else {
        return Ok(Env::default());
    };
    let image = scene
        .images()
        .get(id.index())
        .ok_or("environment map refers to a missing image")?;
    let (w, h) = (image.width() as usize, image.height() as usize);
    let pixels: Vec<f32> = image.pixels().iter().flatten().map(|v| v * scale).collect();

    let mut rows = vec![0.0f64; h];
    let mut conditional = Vec::with_capacity(w * h * 2);
    for (j, row) in rows.iter_mut().enumerate() {
        let sin_theta = (((j as f64) + 0.5) / h as f64 * std::f64::consts::PI).sin();
        let weights: Vec<f64> = (0..w)
            .map(|i| {
                f64::from(luminance([
                    pixels[3 * (j * w + i)],
                    pixels[3 * (j * w + i) + 1],
                    pixels[3 * (j * w + i) + 2],
                ])) * sin_theta
            })
            .collect();
        *row = weights.iter().sum();
        conditional.extend(build_alias_table(&weights));
    }
    let total: f64 = rows.iter().sum();
    if total <= 0.0 {
        return Ok(Env::default()); // an all-black map lights nothing
    }
    let marginal = build_alias_table(&rows);
    let pdf_scale = ((w * h) as f64 / (2.0 * std::f64::consts::PI.powi(2) * total)) as f32;
    let avg_irradiance = (total * 0.5 * std::f64::consts::PI.powi(2) / (w * h) as f64) as f32;
    Ok(Env {
        pixels,
        marginal,
        conditional,
        width: w as u32,
        height: h as u32,
        pdf_scale,
        avg_irradiance,
    })
}

/// Mipmap level count for a `w x h` texture (`floor(log2(max(w, h))) + 1`).
pub fn mip_level_count(w: u32, h: u32) -> u32 {
    w.max(h).max(1).ilog2() + 1
}

/// Converts an `f32` to IEEE 754 binary16 (round to nearest, ties to even).
pub fn f32_to_f16(v: f32) -> u16 {
    let bits = v.to_bits();
    let sign = ((bits >> 16) & 0x8000) as u16;
    let exp = ((bits >> 23) & 0xff) as i32;
    let mant = bits & 0x007f_ffff;
    if exp == 0xff {
        return sign | 0x7c00 | if mant != 0 { 0x0200 } else { 0 };
    }
    let unb = exp - 127 + 15;
    if unb >= 31 {
        return sign | 0x7c00;
    }
    if unb <= 0 {
        if unb < -10 {
            return sign;
        }
        let m = mant | 0x0080_0000;
        let shift = (14 - unb) as u32;
        let half_m = m >> shift;
        let round_bit = 1u32 << (shift - 1);
        let rem = m & ((1u32 << shift) - 1);
        let inc = u32::from(rem > round_bit || (rem == round_bit && (half_m & 1) != 0));
        return sign | ((half_m + inc) as u16);
    }
    let half_m = mant >> 13;
    let rem = mant & 0x1fff;
    let inc = u32::from(rem > 0x1000 || (rem == 0x1000 && (half_m & 1) != 0));
    sign | (((unb as u32) << 10) + half_m + inc) as u16
}

/// Packs an RGB `Image` as `RGBA16Float` (alpha = 1.0) for hardware 2D textures.
pub fn pack_rgba16f(image: &Image) -> Vec<u16> {
    let one = f32_to_f16(1.0);
    let mut out = Vec::with_capacity(image.pixels().len() * 4);
    for &[r, g, b] in image.pixels() {
        out.extend([f32_to_f16(r), f32_to_f16(g), f32_to_f16(b), one]);
    }
    out
}

/// Vertex tables of every mesh, concatenated.
pub struct Geometry {
    pub positions: Vec<f32>,
    pub indices: Vec<u32>,
    pub uvs: Vec<f32>,
    pub vnormals: Vec<f32>,
    pub vface_sdf: Vec<f32>,
    pub meshes: Vec<MeshRange>,
}

/// Packs per-vertex interleaved UV0, UV1, and linear vertex color (`8` floats per vertex).
pub fn pack_mesh_uv_attrs(mesh: &verion_scene::Mesh) -> Vec<f32> {
    let n = mesh.positions().len();
    let uv0 = mesh.uvs();
    let uv1 = mesh.uvs1();
    let col = mesh.colors();
    let mut out = Vec::with_capacity(n * VERTEX_UV_ATTR_FLOATS);
    for i in 0..n {
        let t0 = uv0.map_or([0.0, 0.0], |a| a[i]);
        let t1 = uv1.map_or(t0, |a| a[i]);
        let c = col.map_or([1.0, 1.0, 1.0, 1.0], |a| a[i]);
        out.extend([t0[0], t0[1], t1[0], t1[1], c[0], c[1], c[2], c[3]]);
    }
    out
}

pub fn pack_geometry(scene: &Scene) -> Geometry {
    let mut g = Geometry {
        positions: Vec::new(),
        indices: Vec::new(),
        uvs: Vec::new(),
        vnormals: Vec::new(),
        vface_sdf: Vec::new(),
        meshes: Vec::new(),
    };
    for mesh in scene.meshes() {
        g.meshes.push(MeshRange {
            vertex_offset: (g.positions.len() / 3) as u32,
            vertex_count: mesh.positions().len() as u32,
            index_offset: g.indices.len() as u32,
            index_count: mesh.indices().len() as u32,
        });
        g.positions.extend(mesh.positions().iter().flatten());
        g.uvs.extend(pack_mesh_uv_attrs(mesh));
        match mesh.normals() {
            Some(n) => g.vnormals.extend(n.iter().flatten()),
            None => g
                .vnormals
                .extend(std::iter::repeat_n(0.0, mesh.positions().len() * 3)),
        }
        match mesh.face_sdf() {
            Some(s) => g.vface_sdf.extend_from_slice(s),
            None => g
                .vface_sdf
                .extend(std::iter::repeat_n(-1.0, mesh.positions().len())),
        }
        g.indices.extend_from_slice(mesh.indices());
    }
    g
}

/// Emissive world-space triangles and their selection CDF.
pub struct Emitters {
    pub words: Vec<f32>,
    pub cdf: Vec<f32>,
    /// Per instance: its first emitter + 1, or 0 when it does not emit.
    pub bases: Vec<u32>,
}

impl Emitters {
    pub fn count(&self) -> u32 {
        (self.cdf.len() / 2) as u32
    }
}

pub fn pack_emitters(scene: &Scene) -> Emitters {
    let mut words: Vec<f32> = Vec::new();
    let mut powers: Vec<f32> = Vec::new(); // area * radiance per emissive triangle
    let mut bases = Vec::with_capacity(scene.instances().len());
    for (instance, inst) in scene.instances().iter().enumerate() {
        let base = &scene.materials()[inst.material.index()].base;
        let le = base.emission;
        let radiance = le[0] + le[1] + le[2];
        // A textured emitter has no constant radiance to sample, so only BSDF sampling finds it.
        if radiance <= 0.0 || base.emission_texture.is_some() {
            bases.push(0);
            continue;
        }
        let mesh = &scene.meshes()[inst.mesh.index()];
        bases.push(powers.len() as u32 + 1);
        for tri in mesh.indices().as_chunks::<3>().0 {
            let [a, b, c] =
                [0, 1, 2].map(|k| world(&inst.transform, mesh.positions()[tri[k] as usize]));
            let (e1, e2) = (
                [b[0] - a[0], b[1] - a[1], b[2] - a[2]],
                [c[0] - a[0], c[1] - a[1], c[2] - a[2]],
            );
            let cross = [
                e1[1] * e2[2] - e1[2] * e2[1],
                e1[2] * e2[0] - e1[0] * e2[2],
                e1[0] * e2[1] - e1[1] * e2[0],
            ];
            let area =
                0.5 * (cross[0] * cross[0] + cross[1] * cross[1] + cross[2] * cross[2]).sqrt();
            powers.push(area * radiance);
            let spread = scene.instance_emitter_spread(instance);
            let cos_half = if spread < std::f32::consts::PI - 1e-4 {
                (0.5 * spread).cos().clamp(0.0, 0.9999)
            } else {
                0.0
            };
            let group = u32::from(scene.instance_light_group(instance).min(7));
            let packed_spread_group = cos_half + (group * 2) as f32;
            // Degenerate triangles keep their slot (area 0) so primitive index maps to a record.
            words.extend(a.into_iter().chain(b).chain(c).chain(le));
            words.extend([
                area,
                0.0,
                f32::from_bits(scene.instance_emit_mask(instance)),
                packed_spread_group,
            ]);
        }
    }
    // Selection probability proportional to emitted power; the alias table drives O(1) light sampling.
    let total: f32 = powers.iter().sum();
    for (record, power) in words
        .as_chunks_mut::<EMITTER_WORDS>()
        .0
        .iter_mut()
        .zip(&powers)
    {
        record[13] = power / total;
    }
    let weights: Vec<f64> = powers.iter().map(|&p| f64::from(p)).collect();
    let cdf = build_alias_table(&weights);
    Emitters { words, cdf, bases }
}

/// The instance table and, per instance, its mesh index, transform and hardware ray mask for TLAS.
pub fn pack_instances(
    scene: &Scene,
    meshes: &[MeshRange],
    emitter_bases: &[u32],
) -> (Vec<u32>, Vec<(usize, Transform, u8)>) {
    let mut table = vec![0u32; scene.instances().len() * INSTANCE_WORDS];
    let mut tlas = Vec::with_capacity(scene.instances().len());
    for (idx, ((record, inst), base)) in table
        .chunks_mut(INSTANCE_WORDS)
        .zip(scene.instances())
        .zip(emitter_bases)
        .enumerate()
    {
        let flags = scene.instance_flags(idx);
        let range = meshes[inst.mesh.index()];
        record[0] = range.vertex_offset;
        record[1] = range.index_offset;
        record[2] = inst.material.index() as u32;
        record[3] = (*base & 0x00FF_FFFF) | ((flags as u32) << 24);
        for (word, v) in record[4..].iter_mut().zip(inst.transform.iter().flatten()) {
            *word = v.to_bits();
        }
        tlas.push((
            inst.mesh.index(),
            inst.transform,
            flags & verion_scene::instance_flags::RAY_MASK,
        ));
    }
    (table, tlas)
}

/// The material table and the textures it refers to.
pub struct Materials {
    pub materials: Vec<f32>,
    /// 4 words per texture: 0, width, height, mip level count.
    pub tex_info: Vec<u32>,
    /// Image index per texture slot, to tell whether the texture tables changed.
    pub images: Vec<usize>,
    /// Whether any material has `opacity < 1` or an opacity texture.
    pub has_translucent: bool,
    /// Whether any material has `transmission > 0`, a transmission texture, or `dispersion > 0`.
    pub has_transmission: bool,
    /// Whether any material uses clearcoat, sheen, iridescence, or anisotropy.
    pub has_layered: bool,
    /// Whether any material uses random-walk SSS or homogeneous volume absorption.
    pub has_sss: bool,
}

/// Packs material parameters and texture dimensions. Texture pixel upload and mipmap generation
/// happen on the GPU backend (`TextureSet`).
pub fn pack_materials(scene: &Scene, textures: bool) -> Result<Materials, String> {
    let mut texture_of: HashMap<usize, u32> = HashMap::new();
    let mut tex_info: Vec<u32> = Vec::new();
    let mut images: Vec<usize> = Vec::new();
    let mut texture = |id: Option<ImageId>| -> Result<f32, String> {
        let Some(id) = id else { return Ok(0.0) };
        let slot = match texture_of.get(&id.index()) {
            Some(&slot) => slot,
            None => {
                let image = scene
                    .images()
                    .get(id.index())
                    .ok_or("material refers to a missing image")?;
                let slot = texture_of.len() as u32;
                if slot as usize >= MAX_TEXTURES {
                    return Err(format!("scene exceeds {MAX_TEXTURES} material textures"));
                }
                if textures {
                    tex_info.extend([
                        0,
                        image.width(),
                        image.height(),
                        mip_level_count(image.width(), image.height()),
                    ]);
                }
                texture_of.insert(id.index(), slot);
                images.push(id.index());
                slot
            }
        };
        Ok(slot as f32 + 1.0)
    };
    let mut materials = Vec::with_capacity(scene.materials().len() * MATERIAL_WORDS);
    let mut has_translucent = false;
    let mut has_transmission = false;
    let mut has_layered = false;
    let mut has_sss = false;
    let mut sg_cursor = 0u32;
    for m in scene.materials() {
        let b = &m.base;
        if b.opacity < 1.0
            || b.opacity_texture.is_some()
            || (b.transparent_shadows && b.transmission > 0.0)
        {
            has_translucent = true;
        }
        if b.transmission > 0.0 || b.transmission_texture.is_some() || b.dispersion > 0.0 {
            has_transmission = true;
        }
        if b.clearcoat > 0.0
            || b.clearcoat_texture.is_some()
            || b.sheen_color.iter().any(|&c| c > 0.0)
            || b.sheen_color_texture.is_some()
            || b.iridescence > 0.0
            || b.iridescence_texture.is_some()
            || b.anisotropy > 1e-4
            || b.anisotropy_texture.is_some()
            || b.is_hair
        {
            has_layered = true;
        }
        if b.subsurface > 0.0 || b.subsurface_texture.is_some() || b.volume_density > 0.0 {
            has_sss = true;
        }
        let (c, e) = (b.base_color, b.emission);
        let tex = [
            texture(b.base_color_texture)?,
            texture(b.metallic_roughness_texture)?,
            texture(b.emission_texture)?,
        ];
        let normal_texture = texture(b.normal_texture)?;
        let opacity_texture = texture(b.opacity_texture)?;
        let anisotropy_texture = texture(b.anisotropy_texture)?;
        let clearcoat_texture = texture(b.clearcoat_texture)?;
        let clearcoat_roughness_texture = texture(b.clearcoat_roughness_texture)?;
        let sheen_color_texture = texture(b.sheen_color_texture)?;
        let sheen_roughness_texture = texture(b.sheen_roughness_texture)?;
        let transmission_texture = texture(b.transmission_texture)?;
        let subsurface_texture = texture(b.subsurface_texture)?;
        let iridescence_texture = texture(b.iridescence_texture)?;
        let iridescence_thickness_texture = texture(b.iridescence_thickness_texture)?;
        let occlusion_texture = texture(b.occlusion_texture)?;
        let (sg_rel_off, sg_op_count) = match b.shader_graph.as_ref() {
            Some(g) if !g.ops.is_empty() => {
                let count = g.ops.len().min(crate::volume::MAX_SHADER_OPS) as u32;
                let off = sg_cursor;
                sg_cursor += count * crate::volume::SHADER_OP_WORDS as u32;
                (off, count)
            }
            _ => (0u32, 0u32),
        };
        let mat_flags = u32::from(b.use_vertex_color)
            | (u32::from(b.base_color_uv_set == 1) << 1)
            | (u32::from(b.transparent_shadows) << 2)
            | (u32::from(b.is_hair) << 3);
        materials.extend([
            c[0],
            c[1],
            c[2],
            e[0],
            e[1],
            e[2],
            b.metallic,
            b.roughness,
            b.transmission,
            b.ior,
            tex[0],
            tex[1],
            tex[2],
            normal_texture,
            b.normal_scale,
            b.clearcoat,
            b.clearcoat_roughness,
            b.sheen_roughness,
            b.sheen_color[0],
            b.sheen_color[1],
            b.sheen_color[2],
            b.dispersion,
            b.opacity,
            opacity_texture,
            b.subsurface.clamp(0.0, 1.0),
            b.subsurface_radius[0].max(0.0),
            b.subsurface_radius[1].max(0.0),
            b.subsurface_radius[2].max(0.0),
            b.volume_absorption[0].clamp(0.0, 1.0),
            b.volume_absorption[1].clamp(0.0, 1.0),
            b.volume_absorption[2].clamp(0.0, 1.0),
            b.volume_density.max(0.0),
            b.anisotropy.clamp(0.0, 1.0),
            b.anisotropy_rotation,
            anisotropy_texture,
            f32::from_bits(mat_flags),
            clearcoat_texture,
            clearcoat_roughness_texture,
            sheen_color_texture,
            sheen_roughness_texture,
            transmission_texture,
            subsurface_texture,
            b.iridescence.clamp(0.0, 1.0),
            b.iridescence_ior.max(1.0),
            b.iridescence_thickness_min.max(0.0),
            b.iridescence_thickness_max.max(0.0),
            iridescence_texture,
            iridescence_thickness_texture,
            occlusion_texture,
            b.occlusion_strength.clamp(0.0, 1.0),
            f32::from_bits(sg_rel_off),
            f32::from_bits(sg_op_count),
            b.hair_melanin.clamp(0.0, 1.0),
            b.hair_melanin_redness.clamp(0.0, 1.0),
            b.hair_radial_roughness.clamp(0.02, 1.0),
            b.hair_coat.clamp(0.0, 1.0),
        ]);
    }
    debug_assert_eq!(materials.len(), scene.materials().len() * MATERIAL_WORDS);
    Ok(Materials {
        materials,
        tex_info,
        images,
        has_translucent,
        has_transmission,
        has_layered,
        has_sss,
    })
}

/// The next-event table of delta lights and the uniform sky.
pub struct LightTable {
    /// `LIGHT_WORDS` per light (`count` of them), then the albedo tables (`ALBEDO_WORDS`), then a light-link mask pair (receive, emit) per instance, then the IES
    /// profiles: nine frame floats and the table each, at the offsets the lights name in word 15.
    pub lights: Vec<u32>,
    /// Lights in the table, the virtual main light included.
    pub count: usize,
    pub sky: [f32; 3],
    pub virtual_light: bool,
    pub transparent_background: bool,
    pub env_light_group: u8,
}

/// Kind word of the virtual main light in the table: a directional light for the Stylization slot only.
const KIND_VIRTUAL: u32 = 3;

/// The virtual main light of ADR-0020: the direction toward the brightest part of the environment
/// map and the irradiance it delivers, or `None` when the map has no dominant direction (a uniform
/// sky) or the scene turns it off.
pub fn virtual_light(scene: &Scene) -> Option<([f32; 3], [f32; 3])> {
    let world = scene.stylization_world();
    if !world.virtual_light {
        return None;
    }
    let (id, scale) = scene.lights().iter().find_map(|l| match *l {
        Light::EnvironmentMap { image, scale } => Some((image, scale)),
        _ => None,
    })?;
    let image = scene.images().get(id.index())?;
    let (w, h) = (image.width() as usize, image.height() as usize);
    // Radiance, solid angle and direction per texel, matching `envCoords` (+y up, centre faces -z).
    let texel = |i: usize, j: usize| {
        let rgb = image.pixels()[j * w + i].map(|v| v * scale);
        let theta = (j as f32 + 0.5) / h as f32 * std::f32::consts::PI;
        let phi = ((i as f32 + 0.5) / w as f32 - 0.5) * 2.0 * std::f32::consts::PI;
        let omega =
            2.0 * std::f32::consts::PI * std::f32::consts::PI / (w * h) as f32 * theta.sin();
        let dir = [
            theta.sin() * phi.sin(),
            theta.cos(),
            -theta.sin() * phi.cos(),
        ];
        (rgb, omega, dir)
    };
    let lums: Vec<f32> = (0..w * h)
        .map(|k| luminance(image.pixels()[k].map(|v| v * scale)))
        .collect();
    let (mut total, mut area) = (0.0f64, 0.0f64);
    for j in 0..h {
        for i in 0..w {
            let omega = f64::from(texel(i, j).1);
            total += f64::from(lums[j * w + i]) * omega;
            area += omega;
        }
    }
    let mean = total / area;
    // The cluster is the brightest 1% of the texels; its energy-weighted mean direction is the light.
    let mut sorted = lums.clone();
    let cut = (sorted.len() / 100).max(1);
    sorted.select_nth_unstable_by(cut - 1, |a, b| b.total_cmp(a));
    let threshold = sorted[cut - 1];
    let (mut dir, mut energy, mut solid) = ([0.0f64; 3], 0.0f64, 0.0f64);
    for j in 0..h {
        for i in 0..w {
            let (rgb, omega, d) = texel(i, j);
            let l = luminance(rgb);
            // Texels tied with the threshold at or below the mean (a flat map) are no cluster.
            if l < threshold || f64::from(l) <= mean {
                continue;
            }
            let e = f64::from(l * omega);
            energy += e;
            solid += f64::from(omega);
            for k in 0..3 {
                dir[k] += e * f64::from(d[k]);
            }
        }
    }
    if energy <= 0.0 {
        return None;
    }
    let len = dir.iter().map(|c| c * c).sum::<f64>().sqrt() / energy;
    let cluster_mean = energy / solid;
    let auto = len >= 0.5 && cluster_mean >= 1.5 * mean;
    let toward = match world.direction {
        Some(d) => {
            let n = d.iter().map(|c| c * c).sum::<f32>().sqrt();
            (n > 0.0).then(|| d.map(|c| c / n))?
        }
        None if auto => dir.map(|c| (c / (len * energy)) as f32),
        None => return None,
    };
    // The whole map's irradiance on a surface facing the light, which is what the environment
    // slot would have summed up; the cluster alone would leave a soft sky nearly black.
    let mut e = [0.0f64; 3];
    for j in 0..h {
        for i in 0..w {
            let (rgb, omega, d) = texel(i, j);
            let cos = f64::from(d[0] * toward[0] + d[1] * toward[1] + d[2] * toward[2]).max(0.0);
            for k in 0..3 {
                e[k] += f64::from(rgb[k] * omega) * cos;
            }
        }
    }
    let e = e.map(|c| c as f32 * world.strength);
    Some((toward, e))
}

pub fn pack_lights(scene: &Scene) -> LightTable {
    // Environment lights are summed into one uniform sky; the rest go to the NEE table.
    let mut sky = [0.0f32; 3];
    let mut lights = Vec::new();
    let mut strengths = Vec::new(); // per light in `lights`, to rank them for the light slots
    let mut profiles: Vec<(usize, usize)> = Vec::new(); // (light table index, extra index)
    for (extra_index, light) in scene.lights().iter().enumerate() {
        let mut cone = [0.0f32; 4]; // axis xyz and the angular falloff scale, for spot lights
        let mut offset = 0.0;
        let (kind, color, intensity, vector) = match *light {
            Light::Point {
                position,
                color,
                intensity,
            } => (0u32, color, intensity, position),
            Light::Directional {
                direction,
                color,
                intensity,
            } => (1, color, intensity, direction),
            Light::Spot {
                position,
                direction,
                color,
                intensity,
                inner_cone,
                outer_cone,
            } => {
                let len = direction.iter().map(|c| c * c).sum::<f32>().sqrt();
                let axis = direction.map(|c| c / len);
                // glTF falloff: saturate(cos * scale + offset), squared in the shader.
                let scale = 1.0 / (inner_cone.cos() - outer_cone.cos()).max(1.0e-3);
                cone = [axis[0], axis[1], axis[2], scale];
                offset = -outer_cone.cos() * scale;
                (2, color, intensity, position)
            }
            Light::EnvironmentMap { .. } => continue, // see `build_env`
            Light::Environment { color } => {
                sky.iter_mut().zip(color).for_each(|(s, c)| *s += c);
                continue;
            }
        };
        let extra = scene
            .light_id(extra_index)
            .map(|id| scene.light_extra(id))
            .unwrap_or_default();
        if extra.ies.is_some() && kind != 1 {
            profiles.push((lights.len() / LIGHT_WORDS, extra_index));
        }
        let words: [u32; LIGHT_WORDS] = std::array::from_fn(|i| match i {
            0 => kind,
            1..=3 => color[i - 1].to_bits(),
            4 => intensity.to_bits(),
            5..=7 => vector[i - 5].to_bits(),
            8..=11 => cone[i - 8].to_bits(),
            12 => offset.to_bits(),
            14 => extra.link_mask,
            16 => extra.radius.max(0.0).to_bits(),
            17 => u32::from(extra.light_group.min(7)),
            _ => 0,
        });
        lights.extend(words);
        strengths.push(luminance(color) * intensity);
    }
    // The strongest lights get their own light slots whatever their order in the scene; the
    // weaker ones share the last of those slots (word 13). The sort is stable, so equals keep
    // their order. shortcut: strength is color times intensity, ignoring distance and cone.
    let mut ranked: Vec<usize> = (0..strengths.len()).collect();
    ranked.sort_by(|&a, &b| strengths[b].total_cmp(&strengths[a]));
    for (rank, &i) in ranked.iter().enumerate() {
        lights[i * LIGHT_WORDS + 13] = rank.min(2) as u32;
    }
    // The virtual main light comes last and owns slot 3, where the environment map would average out.
    let virtual_light = virtual_light(scene);
    if let Some((toward, e)) = virtual_light {
        let words: [u32; LIGHT_WORDS] = std::array::from_fn(|i| match i {
            0 => KIND_VIRTUAL,
            1..=3 => e[i - 1].to_bits(),
            4 => 1.0f32.to_bits(),
            5..=7 => (-toward[i - 5]).to_bits(), // the shader reads the direction the light travels
            13 => 3,
            14 => !0,
            _ => 0,
        });
        lights.extend(words);
    }
    let count = lights.len() / LIGHT_WORDS;
    // The albedo tables follow the light table (`albedoAt` in pt_core.slang reads them from here).
    lights.extend(
        ALBEDO_TABLES
            .iter()
            .flat_map(|t| t.as_chunks::<4>().0)
            .map(|b| u32::from_le_bytes(*b)),
    );
    // Per instance: the lights that shine on it, and the group it emits as when it is an area light.
    for i in 0..scene.instances().len() {
        lights.push(scene.instance_light_mask(i));
        lights.push(scene.instance_emit_mask(i));
    }
    for (light, extra_index) in profiles {
        let (profile, axes) = scene
            .light_id(extra_index)
            .and_then(|id| scene.light_extra(id).ies)
            .expect("a profile was listed");
        lights[light * LIGHT_WORDS + 15] = lights.len() as u32 + 1;
        lights.extend(axes.iter().flatten().map(|v| v.to_bits()));
        lights.extend(profile.table().iter().map(|v| v.to_bits()));
    }
    LightTable {
        lights,
        count,
        sky,
        virtual_light: virtual_light.is_some(),
        transparent_background: scene.transparent_background(),
        env_light_group: scene.env_light_group().min(7),
    }
}

/// The scene-wide constants for the current lights and emitters.
pub fn scene_info(
    scene: &Scene,
    light_table: &LightTable,
    emitters: &Emitters,
    env: &Env,
    materials: &Materials,
    tree: &crate::light_tree::LightTree,
) -> SceneInfo {
    SceneInfo {
        light_count: light_table.count as u32,
        emitter_count: emitters.count(),
        env_width: env.width,
        env_height: env.height,
        env_pdf_scale: env.pdf_scale,
        sky: light_table.sky,
        virtual_light: light_table.virtual_light,
        transparent_background: light_table.transparent_background,
        env_light_group: light_table.env_light_group,
        has_translucent: materials.has_translucent,
        has_transmission: materials.has_transmission,
        has_layered: materials.has_layered,
        has_sss: materials.has_sss,
        has_shadow_catcher: scene.has_shadow_catchers(),
        volume_count: scene.volumes().len() as u32,
        volume_word_offset: 0,
        shader_graph_word_offset: 0,
        shader_graph_count: 0,
        light_tree_nodes: tree.node_count,
        distant_light_count: tree.distant_count,
        env_avg_irradiance: env.avg_irradiance,
    }
}

/// Environment sampling tables of `scene` (empty without an environment map).
pub fn pack_env(scene: &Scene) -> Result<Env, String> {
    build_env(scene)
}

/// Identifies the environment map (image and scale), so an update can skip rebuilding its
/// sampling tables when only other lights changed.
pub fn env_key(scene: &Scene) -> Option<(usize, u32)> {
    scene.lights().iter().find_map(|l| match *l {
        Light::EnvironmentMap { image, scale } => Some((image.index(), scale.to_bits())),
        _ => None,
    })
}

/// Flattens `scene` into the kernel tables. The error is a message for the backend's scene error.
pub fn pack(scene: &Scene) -> Result<Packed, String> {
    if scene.instances().is_empty() {
        return Err("scene has no instances".into());
    }
    let g = pack_geometry(scene);
    let emitters = pack_emitters(scene);
    let (instances, tlas) = pack_instances(scene, &g.meshes, &emitters.bases);
    let m = pack_materials(scene, true)?;
    let light_table = pack_lights(scene);
    let env = build_env(scene)?;
    let tree = crate::light_tree::build_light_tree(&emitters, &light_table);
    let emit_cdf = crate::light_tree::pack_emit_cdf_with_tree(&emitters, &tree);
    let ext = crate::volume::pack_scene_ext(scene);
    let mut info = scene_info(scene, &light_table, &emitters, &env, &m, &tree);
    info.volume_count = ext.volume_count;
    info.volume_word_offset = ext.volume_word_offset;
    info.shader_graph_word_offset = ext.shader_graph_word_offset;
    info.shader_graph_count = ext.shader_graph_count;
    Ok(Packed {
        positions: g.positions,
        indices: g.indices,
        uvs: g.uvs,
        vnormals: g.vnormals,
        vface_sdf: g.vface_sdf,
        instances,
        materials: m.materials,
        lights: light_table.lights,
        emitters: emitters.words,
        emit_cdf,
        env,
        tex_info: m.tex_info,
        texture_images: m.images,
        meshes: g.meshes,
        tlas,
        scene_ext: ext.words,
        info,
        view: View::new(scene.camera()),
    })
}

/// What a batch of scene changes makes a backend redo (REQ-ACC-003). Each flag is a table to
/// repack and upload or a structure to rebuild; everything else is reused as it is.
///
/// | change | reused | redone |
/// |---|---|---|
/// | camera | everything | the view (and the history of the integrator) |
/// | material | BLAS, TLAS, vertex tables | material and texture tables, emitters, instance table |
/// | light | BLAS, TLAS, tables | light table, sky, environment map |
/// | instance transform | every BLAS | instance table, TLAS, emitters |
/// | mesh deformation | every other BLAS | vertex tables, that BLAS, TLAS, emitters |
/// | geometry | pipelines | everything else |
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct UpdatePlan {
    /// Meshes or instances were added or re-pointed: rebuild every table and structure.
    pub full: bool,
    pub materials: bool,
    pub lights: bool,
    pub emitters: bool,
    pub instances: bool,
    /// Vertex tables are rewritten in place (same sizes).
    pub vertices: bool,
    /// Mesh indices whose BLAS is rebuilt.
    pub blases: Vec<usize>,
    pub tlas: bool,
    pub camera: bool,
    pub scene_ext: bool,
}

impl UpdatePlan {
    pub fn new(changes: &verion_scene::Changes) -> Self {
        let mut p = Self {
            camera: changes.camera,
            lights: changes.lights,
            scene_ext: changes.volumes,
            ..Self::default()
        };
        if changes.geometry {
            p.full = true;
            p.materials = true;
            p.lights = true;
            p.emitters = true;
            p.instances = true;
            p.vertices = true;
            p.tlas = true;
            p.scene_ext = true;
            return p;
        }
        if !changes.materials.is_empty() {
            p.materials = true;
            p.emitters = true;
            p.scene_ext = true;
        }
        if !changes.instances.is_empty() {
            p.instances = true;
            p.tlas = true;
            p.emitters = true;
        }
        if !changes.deformed.is_empty() {
            p.vertices = true;
            p.blases = changes.deformed.iter().map(|m| m.index()).collect();
            p.tlas = true;
            p.emitters = true;
        }
        // Emitters carry the instance table's emitter bases.
        p.instances |= p.emitters;
        p
    }

    pub fn is_empty(&self) -> bool {
        *self == Self::default()
    }
}

/// The parameter block of an accumulation, with the per-dispatch words (6, 30, 31 and 35) zero.
pub fn base_params(
    info: &SceneInfo,
    view: &View,
    (width, height): (u32, u32),
    lighting: bool,
    multiscatter: bool,
    adaptive: Option<Adaptive>,
    restir: Option<Restir>,
) -> [u32; PARAM_WORDS] {
    let mut params = [0u32; PARAM_WORDS];
    params[0] = width;
    params[1] = height;
    params[2] = view.camera[2].to_bits();
    params[3] = view.aperture.to_bits();
    params[4] = view.focus.to_bits();
    params[5] = info.light_count;
    params[7] = MAX_DEPTH;
    for (dst, src) in params[8..20].iter_mut().zip(&view.camera[4..16]) {
        *dst = src.to_bits();
    }
    for (dst, src) in params[20..23].iter_mut().zip(info.sky) {
        *dst = src.to_bits();
    }
    params[23] = info.emitter_count;
    params[24] = info.env_width;
    params[25] = info.env_height;
    params[26] = info.env_pdf_scale.to_bits();
    // Footprint of one pixel per unit of travelled distance, for texture filtering.
    params[27] = (2.0 * view.camera[2] / height as f32).to_bits();
    params[41] = info.virtual_light as u32;
    params[42] = info.transparent_background as u32;
    params[39] = view.shift[0].to_bits();
    params[40] = view.shift[1].to_bits();
    params[28] = lighting as u32;
    params[29] = multiscatter as u32;
    params[81] = info.has_translucent as u32;
    params[82] = 2; // default Russian roulette start depth
    params[83] = 0.0f32.to_bits(); // indirect clamp disabled by default
    params[84] = 6; // default ReSTIR spatial radius
    params[85] = 2; // default ReSTIR spatial neighbours
    params[100] = u32::from(view.orthographic);
    params[101] = view.clip_near.to_bits();
    params[102] = view.clip_far.to_bits();
    params[103] = view.aperture_blades;
    params[104] = view.aperture_rotation.to_bits();
    params[105] = view.pixel_aspect.to_bits();
    params[106] = 0; // region_x
    params[107] = 0; // region_y
    params[108] = width; // full_width
    params[109] = height; // full_height
    params[110] = u32::from(info.env_light_group.min(7));
    params[111] = info.light_tree_nodes;
    params[112] = info.env_avg_irradiance.to_bits();
    params[113] = info.distant_light_count;
    params[116] = info.volume_count;
    params[117] = info.volume_word_offset;
    params[118] = info.shader_graph_word_offset;
    params[119] = info.shader_graph_count;
    if let Some(a) = adaptive {
        params[32] = 1;
        params[33] = a.threshold.to_bits();
        params[34] = a.min_spp;
    }
    if let Some(r) = restir {
        params[36] = u32::from(r.di) | (u32::from(r.gi) << 1);
        params[37] = r.candidates;
        params[38] = r.history;
        params[84] = r.spatial_radius;
        params[85] = r.spatial_samples;
    }
    params
}

/// Applies `PathConfig` overrides (`max_depth`, `rr_start_depth`, `indirect_clamp`) to a parameter block.
pub fn apply_path_config(params: &mut [u32; PARAM_WORDS], cfg: crate::PathConfig) {
    params[7] = cfg.max_depth.clamp(1, MAX_DEPTH_CAP);
    params[82] = cfg.rr_start_depth;
    params[83] = cfg.indirect_clamp.max(0.0).to_bits();
}

/// Applies a GPU render region `[origin_x, origin_y]` within full frame `[full_width, full_height]`.
pub fn apply_region(
    params: &mut [u32; PARAM_WORDS],
    view: &View,
    origin: [u32; 2],
    full_size: [u32; 2],
) {
    let fw = if full_size[0] > 0 {
        full_size[0]
    } else {
        params[0]
    };
    let fh = if full_size[1] > 0 {
        full_size[1]
    } else {
        params[1]
    };
    params[106] = origin[0];
    params[107] = origin[1];
    params[108] = fw;
    params[109] = fh;
    params[27] = (2.0 * view.camera[2] / fh.max(1) as f32).to_bits();
}

/// Computes the shutter fraction `(shutter_close - shutter_open) / (cur_time - prev_time)` in `[0, 1]`
/// from `scene.frame_time()` and `scene.prev_frame()`.
pub fn shutter_fraction(scene: &Scene) -> f32 {
    let ft = scene.frame_time();
    if !ft.has_shutter() {
        return 0.0;
    }
    let Some(prev) = scene.prev_frame() else {
        return 0.0;
    };
    let dt = (ft.time - prev.frame_time.time).abs();
    if dt <= 1e-6 {
        return 0.0;
    }
    ((ft.shutter_close - ft.shutter_open) / dt).clamp(0.0, 1.0)
}

/// Writes the previous camera matrix (`params[86..98]`) and `shutter_fraction` (`params[98]`) for
/// physical camera motion blur. When active, disables ReSTIR (`params[36] = 0`) per M5 fallback rules.
pub fn apply_camera_motion(
    params: &mut [u32; PARAM_WORDS],
    prev: Option<&View>,
    shutter_fraction: f32,
) {
    if shutter_fraction > 0.0
        && let Some(p) = prev
    {
        for (dst, src) in params[86..98].iter_mut().zip(&p.camera[4..16]) {
            *dst = src.to_bits();
        }
        params[98] = shutter_fraction.clamp(0.0, 1.0).to_bits();
        params[36] = 0; // Motion Blur falls back from ReSTIR to unbiased path tracing
    } else {
        params[98] = 0.0f32.to_bits();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn env_scene(f: impl Fn(usize, usize) -> f32) -> Scene {
        let (w, h) = (64usize, 32usize);
        let pixels = (0..h)
            .flat_map(|j| (0..w).map(move |i| (i, j)))
            .map(|(i, j)| [f(i, j); 3])
            .collect();
        let mut s = Scene::new();
        let image = s.add_image(Image::new(w as u32, h as u32, pixels).unwrap());
        s.add_light(Light::EnvironmentMap { image, scale: 1.0 });
        s
    }

    #[test]
    fn albedo_tables_follow_the_light_table_and_precede_the_masks() {
        let mut s = Scene::new();
        s.add_light(Light::Point {
            color: [1.0; 3],
            intensity: 1.0,
            position: [0.0; 3],
        });
        let t = pack_lights(&s);
        let at = t.count * LIGHT_WORDS;
        assert_eq!(
            ALBEDO_TABLES.iter().map(|b| b.len() / 4).sum::<usize>(),
            ALBEDO_WORDS
        );
        assert_eq!(t.lights.len(), at + ALBEDO_WORDS);
        assert_eq!(f32::from_bits(t.lights[at]), 1.0); // GGX albedo at cos = 0, alpha = 0
    }

    #[test]
    fn virtual_light_follows_the_brightest_patch() {
        // A soft light: a 4x4 patch on a dim sky. Texel (1, 9) lies at phi near -pi, theta ~ 0.3 pi.
        let s = env_scene(|i, j| {
            if (0..4).contains(&i) && (8..12).contains(&j) {
                50.0
            } else {
                0.1
            }
        });
        let (dir, e) = virtual_light(&s).expect("a soft light is a dominant direction");
        let phi = ((2.0f32 + 0.5) / 64.0 - 0.5) * 2.0 * std::f32::consts::PI;
        let theta = (10.0f32) / 32.0 * std::f32::consts::PI;
        let want = [
            theta.sin() * phi.sin(),
            theta.cos(),
            -theta.sin() * phi.cos(),
        ];
        let dot: f32 = dir.iter().zip(want).map(|(a, b)| a * b).sum();
        assert!(dot > 0.99, "direction {dir:?} vs {want:?}");
        assert!(e[0] > 0.1 && e[0] == e[1], "irradiance {e:?}");
        // A uniform sky has none; neither does a scene that turns it off.
        assert!(virtual_light(&env_scene(|_, _| 1.0)).is_none());
        let mut off = s.clone();
        off.set_stylization_world(verion_scene::StylizationWorld {
            virtual_light: false,
            ..Default::default()
        });
        assert!(virtual_light(&off).is_none());
        // An override takes the given direction.
        let mut fixed = s.clone();
        fixed.set_stylization_world(verion_scene::StylizationWorld {
            direction: Some([0.0, 0.0, 2.0]),
            ..Default::default()
        });
        assert_eq!(virtual_light(&fixed).unwrap().0, [0.0, 0.0, 1.0]);
    }

    #[test]
    fn plan_follows_the_reuse_table() {
        use verion_scene::Changes;
        let p = UpdatePlan::new(&Changes {
            camera: true,
            ..Changes::default()
        });
        assert!(p.camera && !p.materials && !p.tlas && p.blases.is_empty() && !p.full);
        let p = UpdatePlan::new(&Changes {
            lights: true,
            ..Changes::default()
        });
        assert!(p.lights && !p.emitters && !p.tlas && !p.vertices);
        let p = UpdatePlan::new(&Changes {
            geometry: true,
            ..Changes::default()
        });
        assert!(p.full && p.tlas && p.vertices);
        assert!(UpdatePlan::new(&Changes::default()).is_empty());
    }

    #[test]
    fn mip_level_count_and_f16_packing() {
        assert_eq!(mip_level_count(1, 1), 1);
        assert_eq!(mip_level_count(2, 2), 2);
        assert_eq!(mip_level_count(4096, 2048), 13);
        assert_eq!(f32_to_f16(0.0), 0x0000);
        assert_eq!(f32_to_f16(1.0), 0x3c00);
        assert_eq!(f32_to_f16(-1.0), 0xbc00);
        assert_eq!(f32_to_f16(0.5), 0x3800);
        let img = Image::new(2, 1, vec![[1.0, 0.5, 0.0], [0.25, 2.0, 0.0]]).unwrap();
        let packed = pack_rgba16f(&img);
        assert_eq!(packed.len(), 8);
        assert_eq!(packed[3], 0x3c00);
        assert_eq!(packed[4], f32_to_f16(0.25));
        assert_eq!(packed[5], f32_to_f16(2.0));
    }

    #[test]
    fn base_params_carry_the_view_and_leave_dispatch_words_clear() {
        let info = SceneInfo {
            light_count: 2,
            emitter_count: 5,
            env_width: 0,
            env_height: 0,
            env_pdf_scale: 0.0,
            sky: [0.1, 0.2, 0.3],
            virtual_light: false,
            transparent_background: false,
            has_translucent: false,
            has_transmission: false,
            has_layered: false,
            has_sss: false,
            has_shadow_catcher: false,
            volume_count: 0,
            volume_word_offset: 0,
            shader_graph_word_offset: 0,
            shader_graph_count: 0,
            light_tree_nodes: 0,
            distant_light_count: 0,
            env_avg_irradiance: 0.0,
            env_light_group: 0,
        };
        let view = View::new(&Camera::default());
        let p = base_params(
            &info,
            &view,
            (64, 32),
            true,
            false,
            Some(Adaptive::default()),
            Some(Restir::default()),
        );
        assert_eq!((p[0], p[1], p[5], p[23]), (64, 32, 2, 5));
        assert_eq!((p[28], p[29], p[32], p[34]), (1, 0, 1, 16));
        assert_eq!((p[6], p[30], p[31], p[35]), (0, 0, 0, 0));
        assert_eq!((p[36], p[37], p[38]), (1, 4, 4));
        let gi = Restir {
            gi: true,
            ..Restir::default()
        };
        let p = base_params(&info, &view, (64, 32), false, false, None, Some(gi));
        assert_eq!(p[36], 3);
        assert_eq!(f32::from_bits(p[21]), 0.2);
    }

    #[test]
    fn alias_table_reproduces_the_discrete_distribution() {
        let weights = [1.0, 2.0, 0.0, 7.0, 3.5];
        let table = build_alias_table(&weights);
        let n = weights.len();
        assert_eq!(table.len(), n * 2);
        let mut probs = vec![0.0f64; n];
        for i in 0..n {
            let p = f64::from(table[2 * i]);
            let a = table[2 * i + 1].to_bits() as usize;
            assert!((0.0..=1.0).contains(&p));
            assert!(a < n);
            probs[i] += p / n as f64;
            probs[a] += (1.0 - p) / n as f64;
        }
        let total: f64 = weights.iter().sum();
        for (got, w) in probs.iter().zip(weights) {
            assert!((got - w / total).abs() < 1e-6, "{got} vs {}", w / total);
        }
    }
}
