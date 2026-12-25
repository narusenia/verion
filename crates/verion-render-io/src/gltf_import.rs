//! glTF 2.0 -> Scene IR (REQ-IO-001). Unsupported features become warnings, not errors.

use std::{collections::HashMap, fmt, path::Path};

use crate::{
    gltf_anim::{InstanceBinding, MorphMesh, MorphTarget, SceneAnimation, extract_animation},
    stylization_ext,
};
use gltf::{Document, camera::Projection, khr_lights_punctual::Kind, mesh::Mode};
use verion_scene::{
    BaseBsdf, Camera, ColorSpace, CoordSpace, CurveSet, IDENTITY, Image, ImageId, Instance, Light,
    LightId, Material, MaterialId, MathOp, Mesh, MeshError, MeshId, MixMode, Scene, SceneError,
    ShaderGraph, ShaderOp, ShaderOutput, Transform, VolumeGrid, VoronoiMode, displace_mesh,
    instance_flags, subdivide_loop,
};

/// Extensions this importer understands; any other one in `extensionsUsed` is warned about.
const SUPPORTED: [&str; 11] = [
    stylization_ext::NAME,
    "KHR_lights_punctual",
    "KHR_materials_transmission",
    "KHR_materials_ior",
    "KHR_materials_emissive_strength",
    "KHR_materials_clearcoat",
    "KHR_materials_sheen",
    "KHR_materials_dispersion",
    "KHR_materials_anisotropy",
    "KHR_materials_iridescence",
    "KHR_materials_volume",
];

/// Parses optional per-node Verion ray-visibility & matte flags from glTF `node.extras`.
fn parse_node_visibility_flags(extras: &gltf::json::Extras) -> Option<u8> {
    let raw = extras.as_ref()?;
    let val: gltf::json::Value = gltf::json::deserialize::from_str(raw.get()).ok()?;
    let obj = val.as_object()?;
    let mut any = false;
    let mut flags = instance_flags::DEFAULT;
    let mut set_bit = |key: &str, bit: u8| {
        if let Some(b) = obj.get(key).and_then(|v| v.as_bool()) {
            any = true;
            if b {
                flags |= bit;
            } else {
                flags &= !bit;
            }
        }
    };
    set_bit("verion_visible_camera", instance_flags::VISIBLE_CAMERA);
    set_bit("verion_visible_diffuse", instance_flags::VISIBLE_DIFFUSE);
    set_bit("verion_visible_glossy", instance_flags::VISIBLE_GLOSSY);
    set_bit(
        "verion_visible_transmission",
        instance_flags::VISIBLE_TRANSMISSION,
    );
    set_bit("verion_visible_shadow", instance_flags::VISIBLE_SHADOW);
    set_bit("verion_holdout", instance_flags::HOLDOUT);
    set_bit("verion_shadow_catcher", instance_flags::SHADOW_CATCHER);
    any.then_some(flags)
}

pub struct Import {
    pub scene: Scene,
    pub animation: Option<SceneAnimation>,
    pub warnings: Vec<String>,
}

#[derive(Debug)]
pub enum Error {
    /// The file is not valid glTF, or an external buffer could not be read.
    Gltf(String),
    Mesh {
        node: usize,
        source: MeshError,
    },
    Scene(SceneError),
    /// `VERION_materials_stylization` holds an invalid value.
    Stylization {
        material: String,
        why: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Gltf(e) => write!(f, "glTF load failed: {e}"),
            Self::Mesh { node, source } => write!(f, "mesh on node {node}: {source}"),
            Self::Scene(e) => write!(f, "{e}"),
            Self::Stylization { material, why } => {
                write!(f, "material {material}: {}: {why}", stylization_ext::NAME)
            }
        }
    }
}

impl std::error::Error for Error {}

impl From<SceneError> for Error {
    fn from(e: SceneError) -> Self {
        Self::Scene(e)
    }
}

/// Loads a `.gltf` (with external buffers) or `.glb` file into a Linear Rec.709 scene.
pub fn load_gltf(path: &Path) -> Result<Import, Error> {
    load_gltf_in(path, ColorSpace::default())
}

/// Like [`load_gltf`], converting colors (glTF is Rec.709 linear) into `space`.
pub fn load_gltf_in(path: &Path, space: ColorSpace) -> Result<Import, Error> {
    let (doc, buffers, images) = gltf::import(path).map_err(|e| Error::Gltf(e.to_string()))?;
    convert(&doc, &buffers, &images, space, path.parent())
}

/// Loads a self-contained `.glb` or `.gltf` (embedded buffers) from memory.
pub fn load_gltf_slice(bytes: &[u8]) -> Result<Import, Error> {
    load_gltf_slice_in(bytes, ColorSpace::default())
}

/// Like [`load_gltf_slice`], converting colors into `space`.
pub fn load_gltf_slice_in(bytes: &[u8], space: ColorSpace) -> Result<Import, Error> {
    let (doc, buffers, images) =
        gltf::import_slice(bytes).map_err(|e| Error::Gltf(e.to_string()))?;
    convert(&doc, &buffers, &images, space, None)
}

/// Column-major 4x4, as glTF stores it.
type Mat4 = [[f32; 4]; 4];

const MAT4_IDENTITY: Mat4 = [
    [1.0, 0.0, 0.0, 0.0],
    [0.0, 1.0, 0.0, 0.0],
    [0.0, 0.0, 1.0, 0.0],
    [0.0, 0.0, 0.0, 1.0],
];

fn mul(a: &Mat4, b: &Mat4) -> Mat4 {
    let mut out = [[0.0; 4]; 4];
    for (c, col) in out.iter_mut().enumerate() {
        for (r, v) in col.iter_mut().enumerate() {
            *v = (0..4).map(|k| a[k][r] * b[c][k]).sum();
        }
    }
    out
}

/// Column-major 4x4 -> row-major 3x4 (the bottom row of an affine matrix is dropped).
fn to_transform(m: &Mat4) -> Transform {
    let mut t = IDENTITY;
    for (r, row) in t.iter_mut().enumerate() {
        for (c, v) in row.iter_mut().enumerate() {
            *v = m[c][r];
        }
    }
    t
}

struct Importer<'a> {
    buffers: &'a [gltf::buffer::Data],
    images: &'a [gltf::image::Data],
    /// (glTF image, sRGB-encoded) -> IR image, so one file used two ways becomes two linear images.
    image_cache: HashMap<(usize, bool), Option<ImageId>>,
    /// (glTF image, MASK threshold bits or `None` for BLEND) -> the alpha channel as a gray image.
    alpha_cache: HashMap<(usize, Option<u32>), Option<ImageId>>,
    /// glTF texture index -> glTF image index, for textures the extensions refer to by index.
    texture_sources: Vec<usize>,
    scene: Scene,
    warnings: Vec<String>,
    /// (glTF mesh, primitive) -> IR mesh + material, so shared meshes stay shared.
    meshes: HashMap<(usize, usize), (MeshId, MaterialId)>,
    materials: HashMap<Option<usize>, MaterialId>,
    camera_set: bool,
    camera_node: Option<usize>,
    space: ColorSpace,
    node_order: Vec<usize>,
    node_parents: Vec<Option<usize>>,
    instance_bindings: Vec<InstanceBinding>,
    light_bindings: Vec<(usize, LightId)>,
    morph_meshes: Vec<MorphMesh>,
}

fn parse_scene_volumes(
    extras: &gltf::json::Extras,
    base_dir: Option<&Path>,
    scene: &mut Scene,
    warnings: &mut Vec<String>,
) {
    let Some(raw) = extras.as_ref() else {
        return;
    };
    let Ok(val) = gltf::json::deserialize::from_str::<gltf::json::Value>(raw.get()) else {
        return;
    };
    let Some(list) = val.get("verion_volumes").and_then(|v| v.as_array()) else {
        return;
    };
    let read_vec3 = |item: &gltf::json::Value, key: &str, default: [f32; 3]| -> [f32; 3] {
        item.get(key)
            .and_then(|v| v.as_array())
            .filter(|a| a.len() == 3)
            .map(|a| {
                [
                    a[0].as_f64().unwrap_or(default[0] as f64) as f32,
                    a[1].as_f64().unwrap_or(default[1] as f64) as f32,
                    a[2].as_f64().unwrap_or(default[2] as f64) as f32,
                ]
            })
            .unwrap_or(default)
    };
    let read_u32_3 = |item: &gltf::json::Value, key: &str, default: [u32; 3]| -> [u32; 3] {
        item.get(key)
            .and_then(|v| v.as_array())
            .filter(|a| a.len() == 3)
            .map(|a| {
                [
                    a[0].as_u64().unwrap_or(default[0] as u64) as u32,
                    a[1].as_u64().unwrap_or(default[1] as u64) as u32,
                    a[2].as_u64().unwrap_or(default[2] as u64) as u32,
                ]
            })
            .unwrap_or(default)
    };
    for (idx, item) in list.iter().enumerate() {
        let Some(obj) = item.as_object() else {
            continue;
        };
        let kind = obj.get("kind").and_then(|v| v.as_str()).unwrap_or("cloud");
        let bmin = read_vec3(item, "bounds_min", [-1.0, 0.0, -1.0]);
        let bmax = read_vec3(item, "bounds_max", [1.0, 2.0, 1.0]);
        let dims = read_u32_3(item, "dims", [48, 48, 48]);
        let density_scale = obj
            .get("density_scale")
            .and_then(|v| v.as_f64())
            .unwrap_or(3.0) as f32;
        let emission_scale = obj
            .get("emission_scale")
            .and_then(|v| v.as_f64())
            .unwrap_or(0.0) as f32;
        let seed = obj.get("seed").and_then(|v| v.as_u64()).unwrap_or(1) as u32;

        let built = match kind {
            "file" => {
                let Some(rel) = obj.get("path").and_then(|v| v.as_str()) else {
                    warnings.push(format!("verion_volumes[{idx}]: missing `path`"));
                    continue;
                };
                let full = match base_dir {
                    Some(dir) if !Path::new(rel).is_absolute() => dir.join(rel),
                    _ => Path::new(rel).to_path_buf(),
                };
                crate::volume_io::load_volume(&full).map_err(|e| e.to_string())
            }
            "homogeneous" => VolumeGrid::homogeneous(
                bmin,
                bmax,
                density_scale,
                read_vec3(item, "albedo", [0.9, 0.9, 0.9]),
                obj.get("anisotropy")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.0) as f32,
            )
            .map_err(|e| e.to_string()),
            "plume" => VolumeGrid::procedural_plume(
                dims,
                bmin,
                bmax,
                density_scale,
                emission_scale.max(0.0),
                seed,
            )
            .map_err(|e| e.to_string()),
            _ => VolumeGrid::procedural_cloud(dims, bmin, bmax, density_scale, seed)
                .map_err(|e| e.to_string()),
        };

        match built {
            Ok(mut vol) => {
                if obj.contains_key("albedo") {
                    vol.albedo = read_vec3(item, "albedo", vol.albedo);
                }
                if let Some(g) = obj.get("anisotropy").and_then(|v| v.as_f64()) {
                    vol.anisotropy = (g as f32).clamp(-0.95, 0.95);
                }
                if obj.contains_key("density_scale") {
                    vol.density_scale = density_scale.max(0.0);
                }
                if obj.contains_key("emission_scale") {
                    vol.emission_scale = emission_scale.max(0.0);
                }
                scene.add_volume(vol);
            }
            Err(e) => warnings.push(format!("verion_volumes[{idx}]: {e}")),
        }
    }
}

fn parse_scene_curves(extras: &gltf::json::Extras, scene: &mut Scene, warnings: &mut Vec<String>) {
    let Some(raw) = extras.as_ref() else {
        return;
    };
    let Ok(val) = gltf::json::deserialize::from_str::<gltf::json::Value>(raw.get()) else {
        return;
    };
    let Some(list) = val.get("verion_curves").and_then(|v| v.as_array()) else {
        return;
    };
    for (idx, item) in list.iter().enumerate() {
        let Some(obj) = item.as_object() else {
            continue;
        };
        let center = item
            .get("center")
            .and_then(|v| v.as_array())
            .filter(|a| a.len() == 3)
            .map(|a| {
                [
                    a[0].as_f64().unwrap_or(0.0) as f32,
                    a[1].as_f64().unwrap_or(0.0) as f32,
                    a[2].as_f64().unwrap_or(0.0) as f32,
                ]
            })
            .unwrap_or([0.0, 0.5, 0.0]);
        let base_radius = obj
            .get("base_radius")
            .and_then(|v| v.as_f64())
            .unwrap_or(0.35) as f32;
        let strand_count = obj
            .get("strand_count")
            .and_then(|v| v.as_u64())
            .unwrap_or(1200) as usize;
        let strand_length = obj
            .get("strand_length")
            .and_then(|v| v.as_f64())
            .unwrap_or(0.55) as f32;
        let root_radius = obj
            .get("root_radius")
            .and_then(|v| v.as_f64())
            .unwrap_or(0.0055) as f32;
        let seed = obj.get("seed").and_then(|v| v.as_u64()).unwrap_or(1) as u32;
        let mut cs = CurveSet::procedural_hair_ball(
            center,
            base_radius,
            strand_count,
            strand_length,
            root_radius,
            seed,
        );
        if let Some(rs) = obj.get("radial_segments").and_then(|v| v.as_u64()) {
            cs.radial_segments = (rs as u32).clamp(3, 8);
        }
        if let Some(sub) = obj.get("subdivisions").and_then(|v| v.as_u64()) {
            cs.subdivisions = (sub as u32).clamp(1, 4);
        }
        match cs.to_mesh() {
            Ok(mesh) => {
                let mesh_id = scene.add_mesh(mesh);
                let mut mat = Material::default();
                mat.base.is_hair = true;
                mat.base.ior = obj.get("ior").and_then(|v| v.as_f64()).unwrap_or(1.55) as f32;
                mat.base.roughness = obj
                    .get("roughness")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.28) as f32;
                mat.base.hair_radial_roughness = obj
                    .get("radial_roughness")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.32) as f32;
                mat.base.hair_melanin =
                    obj.get("melanin").and_then(|v| v.as_f64()).unwrap_or(0.45) as f32;
                mat.base.hair_melanin_redness = obj
                    .get("melanin_redness")
                    .and_then(|v| v.as_f64())
                    .unwrap_or(0.5) as f32;
                mat.base.hair_coat = obj.get("coat").and_then(|v| v.as_f64()).unwrap_or(0.1) as f32;
                if let Some(bc) = item.get("base_color").and_then(|v| v.as_array())
                    && bc.len() == 3
                {
                    mat.base.base_color = [
                        bc[0].as_f64().unwrap_or(0.8) as f32,
                        bc[1].as_f64().unwrap_or(0.8) as f32,
                        bc[2].as_f64().unwrap_or(0.8) as f32,
                    ];
                }
                let mat_id = scene.add_material(mat);
                let _ = scene.add_instance(Instance {
                    mesh: mesh_id,
                    material: mat_id,
                    transform: IDENTITY,
                });
            }
            Err(e) => warnings.push(format!("verion_curves[{idx}]: {e}")),
        }
    }
}

fn parse_shader_graph_json(sg: &gltf::json::Value) -> Option<ShaderGraph> {
    let rgb = |v: Option<&gltf::json::Value>, def: [f32; 3]| -> [f32; 3] {
        v.and_then(|x| x.as_array())
            .filter(|a| a.len() >= 3)
            .map(|a| {
                [
                    a[0].as_f64().unwrap_or(def[0] as f64) as f32,
                    a[1].as_f64().unwrap_or(def[1] as f64) as f32,
                    a[2].as_f64().unwrap_or(def[2] as f64) as f32,
                ]
            })
            .unwrap_or(def)
    };
    if let Some(preset) = sg.get("preset").and_then(|v| v.as_str()) {
        let scale = sg.get("scale").and_then(|v| v.as_f64()).unwrap_or(4.0) as f32;
        return match preset {
            "marble" => Some(ShaderGraph::procedural_marble(
                rgb(sg.get("base_color"), [0.92, 0.90, 0.87]),
                rgb(sg.get("vein_color"), [0.18, 0.19, 0.22]),
                scale,
            )),
            "wood" => Some(ShaderGraph::procedural_wood(
                rgb(sg.get("light_color"), [0.58, 0.36, 0.18]),
                rgb(sg.get("dark_color"), [0.18, 0.09, 0.04]),
                scale,
            )),
            "voronoi_stone" => Some(ShaderGraph::procedural_voronoi_stone(
                rgb(sg.get("stone_color"), [0.52, 0.50, 0.47]),
                rgb(sg.get("crevice_color"), [0.08, 0.08, 0.09]),
                scale,
            )),
            "checker" => Some(ShaderGraph::procedural_checker(
                rgb(sg.get("color_a"), [0.85, 0.85, 0.85]),
                rgb(sg.get("color_b"), [0.12, 0.12, 0.14]),
                scale,
            )),
            _ => None,
        };
    }
    let ops_arr = sg.get("ops")?.as_array()?;
    let mut ops = Vec::with_capacity(ops_arr.len());
    for item in ops_arr {
        let kind = item.get("op").and_then(|v| v.as_str())?;
        let u8f = |k: &str, d: u8| item.get(k).and_then(|v| v.as_u64()).unwrap_or(d as u64) as u8;
        let f32f =
            |k: &str, d: f32| item.get(k).and_then(|v| v.as_f64()).unwrap_or(d as f64) as f32;
        let op = match kind {
            "tex_coord" => ShaderOp::TexCoord {
                dst: u8f("dst", 0),
                space: match item
                    .get("space")
                    .and_then(|v| v.as_str())
                    .unwrap_or("world")
                {
                    "object" => CoordSpace::ObjectPos,
                    "uv" => CoordSpace::Uv0,
                    "normal" => CoordSpace::Normal,
                    "incoming" => CoordSpace::Incoming,
                    _ => CoordSpace::WorldPos,
                },
            },
            "mapping" => ShaderOp::Mapping {
                dst: u8f("dst", 0),
                src: u8f("src", 0),
                scale: rgb(item.get("scale"), [1.0; 3]),
                offset: rgb(item.get("offset"), [0.0; 3]),
            },
            "const" => {
                let c = rgb(item.get("value"), [0.0; 3]);
                let w = item
                    .get("value")
                    .and_then(|v| v.as_array())
                    .and_then(|a| a.get(3))
                    .and_then(|x| x.as_f64())
                    .unwrap_or(1.0) as f32;
                ShaderOp::Const {
                    dst: u8f("dst", 0),
                    value: [c[0], c[1], c[2], w],
                }
            }
            "noise3d" => ShaderOp::Noise3D {
                dst: u8f("dst", 0),
                coord: u8f("coord", 0),
                scale: f32f("scale", 5.0),
                detail: f32f("detail", 4.0),
                roughness: f32f("roughness", 0.5),
                distortion: f32f("distortion", 0.0),
            },
            "voronoi3d" => ShaderOp::Voronoi3D {
                dst: u8f("dst", 0),
                coord: u8f("coord", 0),
                scale: f32f("scale", 5.0),
                randomness: f32f("randomness", 1.0),
                mode: match item.get("mode").and_then(|v| v.as_str()).unwrap_or("f1") {
                    "smooth_f1" => VoronoiMode::SmoothF1,
                    "distance_to_edge" => VoronoiMode::DistanceToEdge,
                    _ => VoronoiMode::F1,
                },
            },
            "wave" => ShaderOp::Wave {
                dst: u8f("dst", 0),
                coord: u8f("coord", 0),
                scale: f32f("scale", 5.0),
                distortion: f32f("distortion", 2.0),
                detail: f32f("detail", 3.0),
                rings: item.get("rings").and_then(|v| v.as_bool()).unwrap_or(false),
            },
            "checker" => ShaderOp::Checker {
                dst: u8f("dst", 0),
                coord: u8f("coord", 0),
                scale: f32f("scale", 4.0),
                color_a: rgb(item.get("color_a"), [0.8; 3]),
                color_b: rgb(item.get("color_b"), [0.2; 3]),
            },
            "color_ramp" => ShaderOp::ColorRamp {
                dst: u8f("dst", 0),
                src: u8f("src", 0),
                pos0: f32f("pos0", 0.0),
                color0: rgb(item.get("color0"), [0.0; 3]),
                pos1: f32f("pos1", 1.0),
                color1: rgb(item.get("color1"), [1.0; 3]),
                smooth: item.get("smooth").and_then(|v| v.as_bool()).unwrap_or(true),
            },
            "mix" => ShaderOp::Mix {
                dst: u8f("dst", 0),
                a: u8f("a", 0),
                b: u8f("b", 1),
                fac: u8f("fac", 255),
                fac_const: f32f("fac_const", 0.5),
                mode: match item.get("mode").and_then(|v| v.as_str()).unwrap_or("mix") {
                    "multiply" => MixMode::Multiply,
                    "add" => MixMode::Add,
                    "screen" => MixMode::Screen,
                    _ => MixMode::Mix,
                },
            },
            "math" => ShaderOp::Math {
                dst: u8f("dst", 0),
                a: u8f("a", 0),
                b: u8f("b", 255),
                val: f32f("val", 0.0),
                op: match item
                    .get("math_op")
                    .and_then(|v| v.as_str())
                    .unwrap_or("add")
                {
                    "sub" => MathOp::Sub,
                    "mul" => MathOp::Mul,
                    "div" => MathOp::Div,
                    "pow" => MathOp::Pow,
                    "sin" => MathOp::Sin,
                    "cos" => MathOp::Cos,
                    "abs" => MathOp::Abs,
                    "clamp01" => MathOp::Clamp01,
                    "one_minus" => MathOp::OneMinus,
                    "min" => MathOp::Min,
                    "max" => MathOp::Max,
                    "fract" => MathOp::Fract,
                    "splat_x" => MathOp::SplatX,
                    _ => MathOp::Add,
                },
            },
            "fresnel" => ShaderOp::Fresnel {
                dst: u8f("dst", 0),
                ior: f32f("ior", 1.45),
            },
            "light_path" => ShaderOp::LightPath { dst: u8f("dst", 0) },
            "bump_noise" => ShaderOp::BumpNoise {
                coord: u8f("coord", 0),
                scale: f32f("scale", 8.0),
                detail: f32f("detail", 3.0),
                strength: f32f("strength", 0.1),
            },
            "output" => ShaderOp::Output {
                target: match item
                    .get("target")
                    .and_then(|v| v.as_str())
                    .unwrap_or("base_color")
                {
                    "roughness" => ShaderOutput::Roughness,
                    "metallic" => ShaderOutput::Metallic,
                    "emission" => ShaderOutput::Emission,
                    _ => ShaderOutput::BaseColor,
                },
                src: u8f("src", 0),
                strength: f32f("strength", 1.0),
            },
            _ => continue,
        };
        ops.push(op);
    }
    (!ops.is_empty()).then_some(ShaderGraph::new(ops))
}

fn convert(
    doc: &Document,
    buffers: &[gltf::buffer::Data],
    images: &[gltf::image::Data],
    space: ColorSpace,
    base_dir: Option<&Path>,
) -> Result<Import, Error> {
    let node_count = doc.nodes().len();
    let mut imp = Importer {
        buffers,
        images,
        image_cache: HashMap::new(),
        alpha_cache: HashMap::new(),
        texture_sources: doc.textures().map(|t| t.source().index()).collect(),
        scene: {
            let mut scene = Scene::new();
            scene.set_working_space(space);
            scene
        },
        warnings: Vec::new(),
        meshes: HashMap::new(),
        materials: HashMap::new(),
        camera_set: false,
        camera_node: None,
        space,
        node_order: Vec::with_capacity(node_count),
        node_parents: vec![None; node_count],
        instance_bindings: Vec::new(),
        light_bindings: Vec::new(),
        morph_meshes: Vec::new(),
    };
    for ext in doc.extensions_used().filter(|e| !SUPPORTED.contains(e)) {
        imp.warnings
            .push(format!("extension {ext} is not supported and was ignored"));
    }
    match doc.default_scene().or_else(|| doc.scenes().next()) {
        Some(scene) => {
            parse_scene_volumes(scene.extras(), base_dir, &mut imp.scene, &mut imp.warnings);
            parse_scene_curves(scene.extras(), &mut imp.scene, &mut imp.warnings);
            for node in scene.nodes() {
                imp.node(&node, None, &MAT4_IDENTITY)?;
            }
        }
        None => imp.warnings.push("file contains no scene".into()),
    }
    let animation = extract_animation(
        doc,
        buffers,
        imp.node_order,
        &imp.node_parents,
        imp.instance_bindings,
        imp.camera_node,
        imp.light_bindings,
        imp.morph_meshes,
    );
    Ok(Import {
        scene: imp.scene,
        animation,
        warnings: imp.warnings,
    })
}

impl Importer<'_> {
    fn node(
        &mut self,
        node: &gltf::Node,
        parent_idx: Option<usize>,
        parent: &Mat4,
    ) -> Result<(), Error> {
        let idx = node.index();
        if idx < self.node_parents.len() {
            self.node_parents[idx] = parent_idx;
        }
        self.node_order.push(idx);

        let world = mul(parent, &node.transform().matrix());
        let transform = to_transform(&world);

        let node_flags = parse_node_visibility_flags(node.extras());
        let subdiv_cfg = node.extras().as_ref().and_then(|raw| {
            let val: gltf::json::Value = gltf::json::deserialize::from_str(raw.get()).ok()?;
            let sub = val.get("verion_subdiv")?;
            let levels = sub.get("levels").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
            let disp_scale = sub
                .get("displace_scale")
                .and_then(|v| v.as_f64())
                .unwrap_or(0.0) as f32;
            let disp_freq = sub
                .get("displace_freq")
                .and_then(|v| v.as_f64())
                .unwrap_or(6.0) as f32;
            (levels > 0 || disp_scale.abs() > 1e-6).then_some((
                levels.min(5),
                disp_scale,
                disp_freq,
            ))
        });
        if let Some(mesh) = node.mesh() {
            for prim in mesh.primitives() {
                if let Some((mut mesh_id, material_id)) = self.primitive(idx, &mesh, &prim)? {
                    if let Some((levels, disp_scale, disp_freq)) = subdiv_cfg {
                        let base_mesh = self.scene.meshes()[mesh_id.index()].clone();
                        let refined = if levels > 0 {
                            subdivide_loop(&base_mesh, levels)
                        } else {
                            Ok(base_mesh)
                        };
                        let displaced = refined.and_then(|m| {
                            if disp_scale.abs() > 1e-6 {
                                displace_mesh(
                                    &m,
                                    |p, _, _| {
                                        let a = (p[0] * disp_freq).sin()
                                            * (p[1] * disp_freq).cos()
                                            * (p[2] * disp_freq).sin();
                                        let b = (p[0] * disp_freq * 2.1 + 1.3).cos()
                                            * (p[2] * disp_freq * 2.1 - 0.7).sin()
                                            * 0.45;
                                        0.5 + 0.5 * (a + b)
                                    },
                                    disp_scale,
                                    0.5,
                                )
                            } else {
                                Ok(m)
                            }
                        });
                        match displaced {
                            Ok(new_mesh) => mesh_id = self.scene.add_mesh(new_mesh),
                            Err(e) => self.warnings.push(format!("node {idx} verion_subdiv: {e}")),
                        }
                    }
                    let instance_id = self.scene.add_instance(Instance {
                        mesh: mesh_id,
                        material: material_id,
                        transform,
                    })?;
                    if let Some(flags) = node_flags {
                        self.scene.set_instance_flags(instance_id, flags);
                    }
                    self.instance_bindings.push(InstanceBinding {
                        node: idx,
                        instance_id,
                        mesh_id,
                        material_id,
                    });
                }
            }
        }
        if let Some(camera) = node.camera() {
            self.camera(idx, &camera, transform);
        }
        if let Some(light) = node.light() {
            let light_id = self.light(&light, &world);
            self.light_bindings.push((idx, light_id));
        }
        for child in node.children() {
            self.node(&child, Some(idx), &world)?;
        }
        Ok(())
    }

    fn primitive(
        &mut self,
        node: usize,
        mesh: &gltf::Mesh,
        prim: &gltf::Primitive,
    ) -> Result<Option<(MeshId, MaterialId)>, Error> {
        let has_morphs = prim.morph_targets().len() > 0;
        let key = (mesh.index(), prim.index());
        if !has_morphs && let Some(&ids) = self.meshes.get(&key) {
            return Ok(Some(ids));
        }
        if prim.mode() != Mode::Triangles {
            self.warnings.push(format!(
                "mesh {} primitive {}: only triangle lists are supported",
                key.0, key.1
            ));
            return Ok(None);
        }
        let reader = prim.reader(|b| Some(&self.buffers[b.index()]));
        let Some(positions) = reader.read_positions().map(Iterator::collect::<Vec<_>>) else {
            self.warnings.push(format!(
                "mesh {} primitive {}: no POSITION attribute",
                key.0, key.1
            ));
            return Ok(None);
        };
        let normals: Option<Vec<[f32; 3]>> = reader.read_normals().map(Iterator::collect);
        let uvs: Option<Vec<[f32; 2]>> = reader.read_tex_coords(0).map(|t| t.into_f32().collect());
        let uvs1: Option<Vec<[f32; 2]>> = reader.read_tex_coords(1).map(|t| t.into_f32().collect());
        let colors: Option<Vec<[f32; 4]>> = reader.read_colors(0).map(|c| {
            c.into_rgba_f32()
                .map(|rgba| {
                    let rgb =
                        ColorSpace::LinearRec709.convert(self.space, [rgba[0], rgba[1], rgba[2]]);
                    [rgb[0], rgb[1], rgb[2], rgba[3]]
                })
                .collect()
        });
        let face_sdf: Option<Vec<f32>> = prim
            .get(&gltf::Semantic::Extras("_VERION_FACE_SDF".into()))
            .and_then(|acc| {
                if acc.data_type() == gltf::accessor::DataType::F32
                    && acc.dimensions() == gltf::accessor::Dimensions::Scalar
                {
                    gltf::accessor::Iter::<f32>::new(acc, |b| Some(&self.buffers[b.index()]))
                        .map(Iterator::collect)
                } else {
                    None
                }
            });
        let indices: Vec<u32> = match reader.read_indices() {
            Some(i) => i.into_u32().collect(),
            None => (0..positions.len() as u32).collect(),
        };
        let targets: Vec<MorphTarget> = if has_morphs {
            reader
                .read_morph_targets()
                .map(|(dp, dn, _dt)| {
                    let pos_delta = dp
                        .map(Iterator::collect)
                        .unwrap_or_else(|| vec![[0.0; 3]; positions.len()]);
                    let norm_delta = dn.map(Iterator::collect);
                    (pos_delta, norm_delta)
                })
                .collect()
        } else {
            Vec::new()
        };
        let mut ir = Mesh::new(
            positions.clone(),
            normals.clone(),
            uvs.clone(),
            indices.clone(),
        )
        .map_err(|source| Error::Mesh { node, source })?;
        if let Some(u1) = uvs1 {
            ir = ir
                .with_uvs1(u1)
                .map_err(|source| Error::Mesh { node, source })?;
        }
        if let Some(c0) = colors {
            ir = ir
                .with_colors(c0)
                .map_err(|source| Error::Mesh { node, source })?;
        }
        if let Some(sdf) = face_sdf.clone() {
            ir = ir
                .with_face_sdf(sdf)
                .map_err(|source| Error::Mesh { node, source })?;
        }
        let mesh_id = self.scene.add_mesh(ir);
        let material_id = self.material(&prim.material())?;
        if has_morphs {
            self.morph_meshes.push(MorphMesh {
                node,
                mesh_id,
                base_positions: positions,
                base_normals: normals,
                uvs,
                face_sdf,
                indices,
                targets,
            });
        } else {
            self.meshes.insert(key, (mesh_id, material_id));
        }
        Ok(Some((mesh_id, material_id)))
    }

    fn material(&mut self, m: &gltf::Material) -> Result<MaterialId, Error> {
        if let Some(&id) = self.materials.get(&m.index()) {
            return Ok(id);
        }
        let pbr = m.pbr_metallic_roughness();
        let [r, g, b, _] = pbr.base_color_factor();
        let space = self.space;
        let to_space = |c: [f32; 3]| ColorSpace::LinearRec709.convert(space, c);
        let mut emission = m.emissive_factor();
        let strength = m.emissive_strength().unwrap_or(1.0);
        emission = to_space(emission.map(|c| c * strength));
        let base = BaseBsdf {
            base_color: to_space([r, g, b]),
            metallic: pbr.metallic_factor(),
            roughness: pbr.roughness_factor(),
            transmission: m.transmission().map_or(0.0, |t| t.transmission_factor()),
            ior: m.ior().unwrap_or(1.5),
            emission,
            ..BaseBsdf::default()
        };

        let name = m.index().map_or("default".to_string(), |i| i.to_string());
        let mut base = base;
        // The gltf crate has no accessor for clearcoat, so read the raw extension (REQ-CORE-003).
        if let Some(cc) = m.extension_value("KHR_materials_clearcoat") {
            let get = |key: &str, default: f32| {
                cc.get(key)
                    .and_then(|v| v.as_f64())
                    .map_or(default, |v| v as f32)
            };
            base.clearcoat = get("clearcoatFactor", 0.0).clamp(0.0, 1.0);
            base.clearcoat_roughness = get("clearcoatRoughnessFactor", 0.0).clamp(0.0, 1.0);
            if let Some(ti) = cc.get("clearcoatTexture")
                && let Some(tex_idx) = ti.get("index").and_then(|v| v.as_u64())
            {
                let tc = ti.get("texCoord").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
                if let Some(&src_idx) = self.texture_sources.get(tex_idx as usize) {
                    base.clearcoat_texture = self.texture(&name, "clearcoat", tc, src_idx, false);
                }
            }
            if let Some(ti) = cc.get("clearcoatRoughnessTexture")
                && let Some(tex_idx) = ti.get("index").and_then(|v| v.as_u64())
            {
                let tc = ti.get("texCoord").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
                if let Some(&src_idx) = self.texture_sources.get(tex_idx as usize) {
                    base.clearcoat_roughness_texture =
                        self.texture(&name, "clearcoat roughness", tc, src_idx, false);
                }
            }
            if cc.get("clearcoatNormalTexture").is_some() {
                self.warnings.push(format!(
                    "material {name}: clearcoatNormalTexture is not supported yet and was ignored"
                ));
            }
        }
        if let Some(d) = m.extension_value("KHR_materials_dispersion") {
            base.dispersion = d
                .get("dispersion")
                .and_then(|v| v.as_f64())
                .map_or(0.0, |v| v.max(0.0) as f32);
        }
        if let Some(vol) = m.extension_value("KHR_materials_volume") {
            let thickness = vol
                .get("thicknessFactor")
                .and_then(|v| v.as_f64())
                .map_or(0.0, |v| v.max(0.0) as f32);
            if thickness > 0.0 {
                let atten_color = vol
                    .get("attenuationColor")
                    .and_then(|v| v.as_array())
                    .filter(|a| a.len() >= 3)
                    .map(|a| {
                        [
                            a[0].as_f64().unwrap_or(1.0).clamp(0.0, 1.0) as f32,
                            a[1].as_f64().unwrap_or(1.0).clamp(0.0, 1.0) as f32,
                            a[2].as_f64().unwrap_or(1.0).clamp(0.0, 1.0) as f32,
                        ]
                    })
                    .unwrap_or([1.0; 3]);
                let atten_dist = vol
                    .get("attenuationDistance")
                    .and_then(|v| v.as_f64())
                    .map_or(f32::INFINITY, |v| v as f32);
                if atten_dist.is_finite() && atten_dist > 1.0e-5 {
                    base.volume_absorption = to_space(atten_color);
                    base.volume_density = (1.0 / atten_dist).min(1.0e4);
                }
            }
        }
        if let Some(ir) = m.extension_value("KHR_materials_iridescence") {
            base.iridescence = ir
                .get("iridescenceFactor")
                .and_then(|v| v.as_f64())
                .map_or(0.0, |v| v.clamp(0.0, 1.0) as f32);
            base.iridescence_ior = ir
                .get("iridescenceIor")
                .and_then(|v| v.as_f64())
                .map_or(1.3, |v| v.max(1.0) as f32);
            base.iridescence_thickness_min = ir
                .get("iridescenceThicknessMinimum")
                .and_then(|v| v.as_f64())
                .map_or(100.0, |v| v.max(0.0) as f32);
            base.iridescence_thickness_max = ir
                .get("iridescenceThicknessMaximum")
                .and_then(|v| v.as_f64())
                .map_or(400.0, |v| v.max(0.0) as f32);
            if let Some(ti) = ir.get("iridescenceTexture")
                && let Some(tex_idx) = ti.get("index").and_then(|v| v.as_u64())
            {
                let tc = ti.get("texCoord").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
                if let Some(&src_idx) = self.texture_sources.get(tex_idx as usize) {
                    base.iridescence_texture =
                        self.texture(&name, "iridescence", tc, src_idx, false);
                }
            }
            if let Some(ti) = ir.get("iridescenceThicknessTexture")
                && let Some(tex_idx) = ti.get("index").and_then(|v| v.as_u64())
            {
                let tc = ti.get("texCoord").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
                if let Some(&src_idx) = self.texture_sources.get(tex_idx as usize) {
                    base.iridescence_thickness_texture =
                        self.texture(&name, "iridescence thickness", tc, src_idx, false);
                }
            }
        }
        if let Some(an) = m.extension_value("KHR_materials_anisotropy") {
            base.anisotropy = an
                .get("anisotropyStrength")
                .and_then(|v| v.as_f64())
                .map_or(0.0, |v| v.clamp(0.0, 1.0) as f32);
            base.anisotropy_rotation = an
                .get("anisotropyRotation")
                .and_then(|v| v.as_f64())
                .map_or(0.0, |v| v as f32);
            if let Some(ti) = an.get("anisotropyTexture")
                && let Some(tex_idx) = ti.get("index").and_then(|v| v.as_u64())
            {
                let tc = ti.get("texCoord").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
                if let Some(&src_idx) = self.texture_sources.get(tex_idx as usize) {
                    base.anisotropy_texture = self.texture(&name, "anisotropy", tc, src_idx, false);
                }
            }
        }
        if let Some(sh) = m.extension_value("KHR_materials_sheen") {
            let color = sh
                .get("sheenColorFactor")
                .and_then(|v| v.as_array())
                .filter(|a| a.len() == 3)
                .map_or([0.0; 3], |a| {
                    std::array::from_fn(|i| a[i].as_f64().unwrap_or(0.0).clamp(0.0, 1.0) as f32)
                });
            base.sheen_color = to_space(color);
            base.sheen_roughness = sh
                .get("sheenRoughnessFactor")
                .and_then(|v| v.as_f64())
                .map_or(0.0, |v| v.clamp(0.0, 1.0) as f32);
            if let Some(ti) = sh.get("sheenColorTexture")
                && let Some(tex_idx) = ti.get("index").and_then(|v| v.as_u64())
            {
                let tc = ti.get("texCoord").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
                if let Some(&src_idx) = self.texture_sources.get(tex_idx as usize) {
                    base.sheen_color_texture =
                        self.texture(&name, "sheen color", tc, src_idx, true);
                }
            }
            if let Some(ti) = sh.get("sheenRoughnessTexture")
                && let Some(tex_idx) = ti.get("index").and_then(|v| v.as_u64())
            {
                let tc = ti.get("texCoord").and_then(|v| v.as_u64()).unwrap_or(0) as u32;
                if let Some(&src_idx) = self.texture_sources.get(tex_idx as usize) {
                    base.sheen_roughness_texture =
                        self.texture(&name, "sheen roughness", tc, src_idx, false);
                }
            }
        }
        base.base_color_texture = pbr.base_color_texture().and_then(|t| {
            let tc = t.tex_coord();
            if tc == 1 {
                base.base_color_uv_set = 1;
            }
            self.texture(
                &name,
                "base color",
                if tc == 1 { 0 } else { tc },
                t.texture().source().index(),
                true,
            )
        });
        base.metallic_roughness_texture = pbr.metallic_roughness_texture().and_then(|t| {
            self.texture(
                &name,
                "metallic-roughness",
                t.tex_coord(),
                t.texture().source().index(),
                false,
            )
        });
        base.emission_texture = m.emissive_texture().and_then(|t| {
            self.texture(
                &name,
                "emissive",
                t.tex_coord(),
                t.texture().source().index(),
                true,
            )
        });
        if let Some(t) = m.normal_texture() {
            base.normal_scale = t.scale();
            base.normal_texture = self.texture(
                &name,
                "normal",
                t.tex_coord(),
                t.texture().source().index(),
                false,
            );
        }
        if let Some(tr) = m.transmission()
            && let Some(t) = tr.transmission_texture()
        {
            base.transmission_texture = self.texture(
                &name,
                "transmission",
                t.tex_coord(),
                t.texture().source().index(),
                false,
            );
        }
        if let Some(t) = m.occlusion_texture() {
            base.occlusion_strength = t.strength().clamp(0.0, 1.0);
            base.occlusion_texture = self.texture(
                &name,
                "occlusion",
                t.tex_coord(),
                t.texture().source().index(),
                false,
            );
        }
        if let Some(raw) = m.extras()
            && let Ok(val) = gltf::json::deserialize::from_str::<gltf::json::Value>(raw.get())
        {
            if val
                .get("verion_transparent_shadows")
                .and_then(|v| v.as_bool())
                .unwrap_or(false)
            {
                base.transparent_shadows = true;
            }
            if let Some(hair) = val.get("verion_hair") {
                base.is_hair = true;
                if let Some(v) = hair.get("melanin").and_then(|x| x.as_f64()) {
                    base.hair_melanin = (v as f32).clamp(0.0, 1.0);
                }
                if let Some(v) = hair.get("melanin_redness").and_then(|x| x.as_f64()) {
                    base.hair_melanin_redness = (v as f32).clamp(0.0, 1.0);
                }
                if let Some(v) = hair.get("radial_roughness").and_then(|x| x.as_f64()) {
                    base.hair_radial_roughness = (v as f32).clamp(0.02, 1.0);
                }
                if let Some(v) = hair.get("coat").and_then(|x| x.as_f64()) {
                    base.hair_coat = (v as f32).clamp(0.0, 1.0);
                }
            }
            if let Some(sg) = val.get("verion_shader_graph") {
                base.shader_graph = parse_shader_graph_json(sg);
            }
        }
        // Alpha: the base color factor times the base color texture's alpha. BLEND is the opacity, MASK is all or
        // nothing at the cutoff. A texture alpha becomes a gray image in `opacity_texture`.
        let alpha = m.pbr_metallic_roughness().base_color_factor()[3];
        let mode = m.alpha_mode();
        let threshold = (mode == gltf::material::AlphaMode::Mask).then(|| {
            let cutoff = m.alpha_cutoff().unwrap_or(0.5);
            if alpha > 0.0 {
                cutoff / alpha
            } else {
                f32::INFINITY
            }
        });
        let alpha_texture = match (mode, m.pbr_metallic_roughness().base_color_texture()) {
            (gltf::material::AlphaMode::Opaque, _) | (_, None) => None,
            (_, Some(info)) => self.alpha_texture(
                &name,
                info.tex_coord(),
                info.texture().source().index(),
                threshold,
            ),
        };
        base.opacity = match mode {
            gltf::material::AlphaMode::Opaque => 1.0,
            gltf::material::AlphaMode::Blend => alpha,
            // The texture holds the 0 or 1 already.
            gltf::material::AlphaMode::Mask if alpha_texture.is_some() => 1.0,
            gltf::material::AlphaMode::Mask => f32::from(alpha >= m.alpha_cutoff().unwrap_or(0.5)),
        };
        base.opacity_texture = alpha_texture;

        let mut stylization = Vec::new();
        if let Some(value) = m.extension_value(stylization_ext::NAME) {
            let space = self.space;
            let mut resolve = |index: usize, srgb: bool| {
                let source = *self
                    .texture_sources
                    .get(index)
                    .ok_or(format!("texture {index} does not exist"))?;
                Ok(self.texture(&name, "stylization", 0, source, srgb))
            };
            let (layers, warnings) = stylization_ext::parse_with(value, space, &mut resolve)
                .map_err(|why| Error::Stylization {
                    material: name.clone(),
                    why,
                })?;
            stylization = layers;
            self.warnings.extend(
                warnings
                    .into_iter()
                    .map(|w| format!("material {name}: {w}")),
            );
        }
        let id = self.scene.add_material(Material {
            base,
            stylization,
            ..Material::default()
        });
        self.materials.insert(m.index(), id);
        Ok(id)
    }

    /// The alpha channel of a base color image as a gray image (MASK: 0 or 1 at `threshold`); `None` when the
    /// image has no alpha channel (the factor alone then decides) or cannot be used.
    fn alpha_texture(
        &mut self,
        material: &str,
        tex_coord: u32,
        source: usize,
        threshold: Option<f32>,
    ) -> Option<ImageId> {
        if tex_coord != 0 {
            self.warnings.push(format!(
                "material {material}: the base color texture uses UV set {tex_coord}; only set 0 is supported, its alpha was ignored"
            ));
            return None;
        }
        let key = (source, threshold.map(f32::to_bits));
        if let Some(&cached) = self.alpha_cache.get(&key) {
            return cached;
        }
        let id = match to_alpha_image(&self.images[source], threshold) {
            Ok(image) => image.map(|image| self.scene.add_image(image)),
            Err(why) => {
                self.warnings.push(format!(
                    "material {material}: the alpha of the base color texture ignored: {why}"
                ));
                None
            }
        };
        self.alpha_cache.insert(key, id);
        id
    }

    /// Imports the texture's image as linear data; `None` (with a warning) when it cannot be used.
    fn texture(
        &mut self,
        material: &str,
        slot: &str,
        tex_coord: u32,
        source: usize,
        srgb: bool,
    ) -> Option<ImageId> {
        if tex_coord != 0 {
            self.warnings.push(format!(
                "material {material}: {slot} texture uses UV set {tex_coord}; only set 0 is supported"
            ));
            return None;
        }
        if let Some(&cached) = self.image_cache.get(&(source, srgb)) {
            return cached;
        }
        let id = match to_image(&self.images[source], srgb, self.space) {
            Ok(image) => Some(self.scene.add_image(image)),
            Err(why) => {
                self.warnings.push(format!(
                    "material {material}: {slot} texture ignored: {why}"
                ));
                None
            }
        };
        self.image_cache.insert((source, srgb), id);
        id
    }

    fn camera(&mut self, node: usize, camera: &gltf::Camera, transform: Transform) {
        if self.camera_set {
            self.warnings
                .push(format!("node {node}: only the first camera is used"));
            return;
        }
        let cam = match camera.projection() {
            Projection::Perspective(p) => Camera {
                transform,
                vertical_fov: p.yfov(),
                clip_near: p.znear().max(0.0),
                clip_far: p.zfar().unwrap_or(0.0).max(0.0),
                ..Camera::default()
            },
            Projection::Orthographic(o) => Camera {
                transform,
                orthographic: true,
                ortho_scale: (2.0 * o.ymag()).max(1e-4),
                clip_near: o.znear().max(0.0),
                clip_far: o.zfar().max(0.0),
                ..Camera::default()
            },
        };
        self.camera_set = true;
        self.camera_node = Some(node);
        self.scene.set_camera(cam);
    }

    fn light(&mut self, light: &gltf::khr_lights_punctual::Light, world: &Mat4) -> LightId {
        let (color, intensity) = (
            ColorSpace::LinearRec709.convert(self.space, light.color()),
            light.intensity(),
        );
        let ir = match light.kind() {
            Kind::Point => Light::Point {
                position: [world[3][0], world[3][1], world[3][2]],
                color,
                intensity,
            },
            // A directional light shines along its local -z axis.
            Kind::Directional => Light::Directional {
                direction: [-world[2][0], -world[2][1], -world[2][2]],
                color,
                intensity,
            },
            Kind::Spot {
                inner_cone_angle,
                outer_cone_angle,
            } => Light::Spot {
                position: [world[3][0], world[3][1], world[3][2]],
                direction: [-world[2][0], -world[2][1], -world[2][2]],
                color,
                intensity,
                inner_cone: inner_cone_angle,
                outer_cone: outer_cone_angle,
            },
        };
        self.scene.add_light(ir)
    }
}

fn srgb_to_linear(c: f32) -> f32 {
    if c <= 0.04045 {
        c / 12.92
    } else {
        ((c + 0.055) / 1.055).powf(2.4)
    }
}

/// Converts a decoded glTF image to linear RGB. One channel becomes grey, two become (r, g, 0).
/// Color data (`srgb`) also moves from Rec.709 into `space`; data textures are left alone.
fn to_image(data: &gltf::image::Data, srgb: bool, space: ColorSpace) -> Result<Image, String> {
    use gltf::image::Format::*;
    let (channels, bytes) = match data.format {
        R8 => (1, 1),
        R8G8 => (2, 1),
        R8G8B8 => (3, 1),
        R8G8B8A8 => (4, 1),
        R16 => (1, 2),
        R16G16 => (2, 2),
        R16G16B16 => (3, 2),
        R16G16B16A16 => (4, 2),
        R32G32B32FLOAT => (3, 4),
        R32G32B32A32FLOAT => (4, 4),
    };
    let stride = channels * bytes;
    let is_float = bytes == 4;
    let channel = |px: &[u8], c: usize| -> f32 {
        let at = &px[c * bytes..(c + 1) * bytes];
        let v = match bytes {
            1 => f32::from(at[0]) / 255.0,
            2 => f32::from(u16::from_le_bytes([at[0], at[1]])) / 65535.0,
            _ => f32::from_le_bytes([at[0], at[1], at[2], at[3]]),
        };
        if srgb && !is_float {
            srgb_to_linear(v)
        } else {
            v
        }
    };
    let pixels = data
        .pixels
        .chunks_exact(stride)
        .map(|px| {
            let rgb = match channels {
                1 => [channel(px, 0); 3],
                2 => [channel(px, 0), channel(px, 1), 0.0],
                _ => [channel(px, 0), channel(px, 1), channel(px, 2)],
            };
            if srgb {
                ColorSpace::LinearRec709.convert(space, rgb)
            } else {
                rgb
            }
        })
        .collect();
    Image::new(data.width, data.height, pixels).map_err(|e| e.to_string())
}

/// The alpha channel of a four-channel image as a gray image, or `None` when it has no alpha channel.
fn to_alpha_image(
    data: &gltf::image::Data,
    threshold: Option<f32>,
) -> Result<Option<Image>, String> {
    use gltf::image::Format::*;
    let bytes = match data.format {
        R8G8B8A8 => 1,
        R16G16B16A16 => 2,
        R32G32B32A32FLOAT => 4,
        _ => return Ok(None),
    };
    let pixels = data
        .pixels
        .chunks_exact(4 * bytes)
        .map(|px| {
            let at = &px[3 * bytes..];
            let a = match bytes {
                1 => f32::from(at[0]) / 255.0,
                2 => f32::from(u16::from_le_bytes([at[0], at[1]])) / 65535.0,
                _ => f32::from_le_bytes([at[0], at[1], at[2], at[3]]),
            };
            [threshold.map_or(a, |t| f32::from(a >= t)); 3]
        })
        .collect();
    Image::new(data.width, data.height, pixels)
        .map(Some)
        .map_err(|e| e.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    /// One triangle: node 0 (mesh, +2 x), node 1 (camera at z = 5), node 2 (point light at y = 3).
    const JSON: &str = r#"{
      "asset": {"version": "2.0"},
      "extensionsUsed": ["KHR_lights_punctual", "KHR_materials_variants"],
      "scene": 0,
      "scenes": [{"nodes": [0, 1, 2]}],
      "nodes": [
        {"mesh": 0, "translation": [2, 0, 0]},
        {"camera": 0, "translation": [0, 0, 5]},
        {"translation": [0, 3, 0], "extensions": {"KHR_lights_punctual": {"light": 0}}}
      ],
      "meshes": [{"primitives": [{"attributes": {"POSITION": 0}, "indices": 1, "material": 0}]}],
      "materials": [{
        "pbrMetallicRoughness": {"baseColorFactor": [1, 0, 0, 1], "metallicFactor": 0.5, "roughnessFactor": 0.25}
      }],
      "cameras": [{"type": "perspective", "perspective": {"yfov": 0.5, "znear": 0.1}}],
      "extensions": {"KHR_lights_punctual": {"lights": [{"type": "point", "color": [1, 1, 1], "intensity": 10}]}},
      "accessors": [
        {"bufferView": 0, "componentType": 5126, "count": 3, "type": "VEC3", "min": [0, 0, 0], "max": [1, 1, 0]},
        {"bufferView": 1, "componentType": 5123, "count": 3, "type": "SCALAR"}
      ],
      "bufferViews": [
        {"buffer": 0, "byteOffset": 0, "byteLength": 36},
        {"buffer": 0, "byteOffset": 36, "byteLength": 6}
      ],
      "buffers": [{"byteLength": 44}]
    }"#;

    /// Binary glTF: the triangle's buffer (44 bytes) followed by `extra` (an embedded image).
    fn glb(json: &str, extra: &[u8]) -> Vec<u8> {
        let mut bin: Vec<u8> = [0.0f32, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0]
            .iter()
            .flat_map(|f| f.to_le_bytes())
            .collect();
        bin.extend([0u16, 1, 2].iter().flat_map(|i| i.to_le_bytes()));
        bin.extend([0, 0]);
        bin.extend(extra);
        while !bin.len().is_multiple_of(4) {
            bin.push(0);
        }
        let mut j = json.as_bytes().to_vec();
        while !j.len().is_multiple_of(4) {
            j.push(b' ');
        }
        let total = 12 + 8 + j.len() + 8 + bin.len();
        let mut out = Vec::new();
        for v in [0x4654_6C67u32, 2, total as u32, j.len() as u32, 0x4E4F_534A] {
            out.extend(v.to_le_bytes());
        }
        out.extend(&j);
        for v in [bin.len() as u32, 0x004E_4942] {
            out.extend(v.to_le_bytes());
        }
        out.extend(&bin);
        out
    }

    #[test]
    fn imports_a_spot_light_along_local_minus_z() {
        let json = JSON.replace(
            r#"{"type": "point", "color": [1, 1, 1], "intensity": 10}"#,
            r#"{"type": "spot", "color": [1, 1, 1], "intensity": 10, "spot": {"innerConeAngle": 0.1, "outerConeAngle": 0.5}}"#,
        );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &[])).unwrap();
        assert_eq!(
            scene.lights(),
            [Light::Spot {
                position: [0.0, 3.0, 0.0],
                direction: [0.0, 0.0, -1.0],
                color: [1.0; 3],
                intensity: 10.0,
                inner_cone: 0.1,
                outer_cone: 0.5,
            }]
        );
        assert!(warnings.iter().all(|w| !w.contains("spot")), "{warnings:?}");
    }

    #[test]
    fn imports_mesh_material_camera_and_light() {
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(JSON, &[])).unwrap();

        assert_eq!(scene.meshes().len(), 1);
        assert_eq!(scene.meshes()[0].indices(), [0, 1, 2]);
        let inst = scene.instances()[0];
        assert_eq!(inst.transform[0][3], 2.0);
        let base = &scene.materials()[inst.material.index()].base;
        assert_eq!(
            (base.base_color, base.metallic, base.roughness),
            ([1.0, 0.0, 0.0], 0.5, 0.25)
        );
        assert_eq!(scene.camera().transform[2][3], 5.0);
        assert_eq!(scene.camera().vertical_fov, 0.5);
        assert_eq!(
            scene.lights(),
            [Light::Point {
                position: [0.0, 3.0, 0.0],
                color: [1.0; 3],
                intensity: 10.0
            }]
        );
        assert_eq!(
            warnings,
            ["extension KHR_materials_variants is not supported and was ignored"]
        );
    }

    fn with_stylization(ext: &str) -> String {
        JSON.replace(
            r#""pbrMetallicRoughness": {"baseColorFactor": [1, 0, 0, 1], "metallicFactor": 0.5, "roughnessFactor": 0.25}"#,
            &format!(
                r#""pbrMetallicRoughness": {{"baseColorFactor": [1, 0, 0, 1]}},
                "extensions": {{"VERION_materials_stylization": {ext}}}"#
            ),
        )
        .replace(
            r#""extensionsUsed": ["KHR_lights_punctual", "KHR_materials_variants"]"#,
            r#""extensionsUsed": ["KHR_lights_punctual", "VERION_materials_stylization"]"#,
        )
    }

    #[test]
    fn imports_clearcoat() {
        let json = JSON
            .replace("KHR_materials_variants", "KHR_materials_clearcoat")
            .replace(
                r#""roughnessFactor": 0.25}"#,
                r#""roughnessFactor": 0.25},
                "extensions": {"KHR_materials_clearcoat": {"clearcoatFactor": 1.5, "clearcoatRoughnessFactor": 0.2, "clearcoatTexture": {"index": 0}}}"#,
            );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &[])).unwrap();
        let base = &scene.materials()[0].base;
        assert_eq!((base.clearcoat, base.clearcoat_roughness), (1.0, 0.2)); // factor clamped to 1
        assert!(warnings.is_empty(), "{warnings:?}");
    }

    #[test]
    fn imports_sheen() {
        let json = JSON
            .replace("KHR_materials_variants", "KHR_materials_sheen")
            .replace(
                r#""roughnessFactor": 0.25}"#,
                r#""roughnessFactor": 0.25},
                "extensions": {"KHR_materials_sheen": {"sheenColorFactor": [1, 0.5, 2], "sheenRoughnessFactor": 0.3, "sheenRoughnessTexture": {"index": 0}}}"#,
            );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &[])).unwrap();
        let base = &scene.materials()[0].base;
        assert_eq!(base.sheen_color, [1.0, 0.5, 1.0]); // components clamped to 1
        assert_eq!(base.sheen_roughness, 0.3);
        assert!(warnings.is_empty(), "{warnings:?}");
    }

    #[test]
    fn imports_alpha_as_opacity() {
        let blend = JSON.replace(
            r#""baseColorFactor": [1, 0, 0, 1]"#,
            r#""baseColorFactor": [1, 0, 0, 0.25]"#,
        );
        let opacity = |json: &str| {
            let Import { scene, .. } = load_gltf_slice(&glb(json, &[])).unwrap();
            scene.materials()[0].base.opacity
        };
        assert_eq!(opacity(JSON), 1.0);
        assert_eq!(opacity(&blend), 1.0, "OPAQUE ignores the alpha");
        let json = blend.replace(
            r#""pbrMetallicRoughness""#,
            r#""alphaMode": "BLEND", "pbrMetallicRoughness""#,
        );
        assert_eq!(opacity(&json), 0.25);
        let json = blend.replace(
            r#""pbrMetallicRoughness""#,
            r#""alphaMode": "MASK", "pbrMetallicRoughness""#,
        );
        assert_eq!(opacity(&json), 0.0, "0.25 is under the default cutoff 0.5");
    }

    #[test]
    fn texture_alpha_becomes_a_gray_image() {
        use gltf::image::{Data, Format};
        let rgba = Data {
            pixels: vec![255, 0, 0, 255, 0, 255, 0, 128, 0, 0, 255, 0, 9, 9, 9, 200],
            format: Format::R8G8B8A8,
            width: 2,
            height: 2,
        };
        let blend = to_alpha_image(&rgba, None).unwrap().unwrap();
        assert_eq!((blend.width(), blend.height()), (2, 2));
        let r: Vec<f32> = blend.pixels().iter().map(|p| p[0]).collect();
        assert_eq!(r, [1.0, 128.0 / 255.0, 0.0, 200.0 / 255.0]);
        assert!(blend.pixels().iter().all(|p| p[0] == p[1] && p[1] == p[2]));
        let mask = to_alpha_image(&rgba, Some(0.5)).unwrap().unwrap();
        let r: Vec<f32> = mask.pixels().iter().map(|p| p[0]).collect();
        assert_eq!(r, [1.0, 1.0, 0.0, 1.0], "128/255 is just over the cutoff");
        let rgb = Data {
            pixels: vec![0; 12],
            format: Format::R8G8B8,
            width: 2,
            height: 2,
        };
        assert!(to_alpha_image(&rgb, None).unwrap().is_none());
    }

    #[test]
    fn imports_dispersion() {
        let json = JSON
            .replace("KHR_materials_variants", "KHR_materials_dispersion")
            .replace(
                r#""roughnessFactor": 0.25}"#,
                r#""roughnessFactor": 0.25},
                "extensions": {"KHR_materials_dispersion": {"dispersion": 0.36}}"#,
            );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &[])).unwrap();
        assert!(warnings.is_empty(), "{warnings:?}");
        assert_eq!(scene.materials()[0].base.dispersion, 0.36);
    }

    #[test]
    fn imports_iridescence() {
        let json = JSON
            .replace("KHR_materials_variants", "KHR_materials_iridescence")
            .replace(
                r#""roughnessFactor": 0.25}"#,
                r#""roughnessFactor": 0.25},
                "extensions": {"KHR_materials_iridescence": {
                    "iridescenceFactor": 0.85,
                    "iridescenceIor": 1.42,
                    "iridescenceThicknessMinimum": 180.0,
                    "iridescenceThicknessMaximum": 520.0
                }}"#,
            );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &[])).unwrap();
        assert!(warnings.is_empty(), "{warnings:?}");
        let b = &scene.materials()[0].base;
        assert_eq!(b.iridescence, 0.85);
        assert_eq!(b.iridescence_ior, 1.42);
        assert_eq!(b.iridescence_thickness_min, 180.0);
        assert_eq!(b.iridescence_thickness_max, 520.0);
    }

    #[test]
    fn imports_volume_attenuation() {
        let json = JSON
            .replace("KHR_materials_variants", "KHR_materials_volume")
            .replace(
                r#""roughnessFactor": 0.25}"#,
                r#""roughnessFactor": 0.25},
                "extensions": {"KHR_materials_volume": {
                    "thicknessFactor": 1.0,
                    "attenuationColor": [0.2, 0.85, 0.35],
                    "attenuationDistance": 0.25
                }}"#,
            );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &[])).unwrap();
        assert!(warnings.is_empty(), "{warnings:?}");
        let b = &scene.materials()[0].base;
        assert_eq!(b.volume_absorption, [0.2, 0.85, 0.35]);
        assert!((b.volume_density - 4.0).abs() < 1e-5);
    }

    #[test]
    fn imports_the_stylization_extension() {
        let json = with_stylization(
            r#"{"hybridSurface": {"diffuse": 1}, "toonRamp": {"thresholds": [0.5], "palette": [[0.2, 0.2, 0.2], [1, 1, 1]]}}"#,
        );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &[])).unwrap();
        assert!(warnings.is_empty(), "{warnings:?}");
        assert_eq!(scene.materials()[0].stylization.len(), 2);
        assert_eq!(scene.revisions().stylization, 1);
    }

    #[test]
    fn a_material_without_the_extension_has_no_layers() {
        let Import { scene, .. } = load_gltf_slice(&glb(JSON, &[])).unwrap();
        assert!(scene.materials()[0].stylization.is_empty());
        assert_eq!(scene.revisions().stylization, 0);
    }

    #[test]
    fn an_invalid_stylization_value_is_an_import_error() {
        let json = with_stylization(r#"{"hybridSurface": {"diffuse": 2}}"#);
        assert!(matches!(
            load_gltf_slice(&glb(&json, &[])),
            Err(Error::Stylization { .. })
        ));
    }

    #[test]
    fn invalid_file_is_an_error() {
        assert!(matches!(load_gltf_slice(b"not gltf"), Err(Error::Gltf(_))));
    }

    /// 2x2 RGB PNG: red, green / blue, grey (128).
    const PNG: [u8; 76] = [
        0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44,
        0x52, 0x00, 0x00, 0x00, 0x02, 0x00, 0x00, 0x00, 0x02, 0x08, 0x02, 0x00, 0x00, 0x00, 0xfd,
        0xd4, 0x9a, 0x73, 0x00, 0x00, 0x00, 0x13, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0xf8,
        0xcf, 0xc0, 0xc0, 0x00, 0xc2, 0x0c, 0xff, 0x1b, 0x1a, 0x1a, 0x00, 0x1c, 0xf4, 0x04, 0x7e,
        0x29, 0x80, 0x40, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae, 0x42, 0x60,
        0x82,
    ];

    fn textured_json(tex_coord: u32) -> String {
        format!(
            r#"{{
          "asset": {{"version": "2.0"}},
          "scene": 0,
          "scenes": [{{"nodes": [0]}}],
          "nodes": [{{"mesh": 0}}],
          "meshes": [{{"primitives": [{{"attributes": {{"POSITION": 0}}, "indices": 1, "material": 0}}]}}],
          "materials": [{{
            "pbrMetallicRoughness": {{
              "baseColorTexture": {{"index": 0, "texCoord": {tex_coord}}},
              "metallicRoughnessTexture": {{"index": 0}}
            }},
            "normalTexture": {{"index": 0}}
          }}],
          "textures": [{{"source": 0}}],
          "images": [{{"bufferView": 2, "mimeType": "image/png"}}],
          "accessors": [
            {{"bufferView": 0, "componentType": 5126, "count": 3, "type": "VEC3", "min": [0, 0, 0], "max": [1, 1, 0]}},
            {{"bufferView": 1, "componentType": 5123, "count": 3, "type": "SCALAR"}}
          ],
          "bufferViews": [
            {{"buffer": 0, "byteOffset": 0, "byteLength": 36}},
            {{"buffer": 0, "byteOffset": 36, "byteLength": 6}},
            {{"buffer": 0, "byteOffset": 44, "byteLength": 76}}
          ],
          "buffers": [{{"byteLength": 120}}]
        }}"#
        )
    }

    fn textured_matcap_json(matcap: &str) -> String {
        textured_json(0).replace(
            r#""normalTexture": {"index": 0}"#,
            &format!(
                r#""normalTexture": {{"index": 0}},
                "extensions": {{"VERION_materials_stylization": {{"matcap": {matcap}}}}}"#
            ),
        )
    }

    #[test]
    fn imports_a_matcap_texture_as_a_srgb_image() {
        let json =
            textured_matcap_json(r#"{"texture": {"index": 0}, "strength": 0.6, "albedo": 0.5}"#);
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &PNG)).unwrap();
        assert!(warnings.is_empty(), "{warnings:?}");
        let material = &scene.materials()[0];
        // The same image file read as sRGB colour is shared with the base color texture.
        assert_eq!(
            material.stylization,
            [verion_scene::StylizationLayer::MatCap(
                verion_scene::MatCap {
                    image: material.base.base_color_texture.unwrap(),
                    strength: 0.6,
                    albedo: 0.5,
                }
            )]
        );
    }

    #[test]
    fn a_matcap_needs_an_existing_texture() {
        for matcap in [r#"{"texture": {"index": 5}}"#, r#"{"strength": 1}"#] {
            let json = textured_matcap_json(matcap);
            assert!(
                matches!(
                    load_gltf_slice(&glb(&json, &PNG)),
                    Err(Error::Stylization { .. })
                ),
                "{matcap}"
            );
        }
    }

    #[test]
    fn imports_textures_as_linear_images() {
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&textured_json(0), &PNG)).unwrap();
        let base = &scene.materials()[0].base;
        let (color, mr) = (
            base.base_color_texture.unwrap(),
            base.metallic_roughness_texture.unwrap(),
        );
        let mr_id = mr;
        assert_ne!(
            color, mr,
            "sRGB and linear uses of one file are separate images"
        );

        let color = &scene.images()[color.index()];
        assert_eq!((color.width(), color.height()), (2, 2));
        assert_eq!(color.pixels()[0], [1.0, 0.0, 0.0]);
        // sRGB 128/255 decodes to about 0.2158.
        assert!(
            (color.pixels()[3][0] - 0.2158).abs() < 1e-3,
            "{:?}",
            color.pixels()[3]
        );
        // Metallic-roughness data is already linear.
        let mr = &scene.images()[mr.index()];
        assert!((mr.pixels()[3][0] - 128.0 / 255.0).abs() < 1e-6);
        assert_eq!(
            base.normal_texture,
            Some(mr_id),
            "normal maps are linear data"
        );
        assert_eq!(base.normal_scale, 1.0);
        assert!(warnings.is_empty(), "{warnings:?}");
    }

    const ACES_RED: [f32; 3] = [0.613_097, 0.070_194, 0.020_616];

    #[test]
    fn acescg_import_converts_color_factors() {
        let Import { scene, .. } = load_gltf_slice_in(&glb(JSON, &[]), ColorSpace::AcesCg).unwrap();
        assert_eq!(scene.working_space(), ColorSpace::AcesCg);
        let base = &scene.materials()[0].base;
        assert_eq!(base.base_color, ACES_RED);
        // Metallic and roughness are scalars, not colors.
        assert_eq!((base.metallic, base.roughness), (0.5, 0.25));
        // White light keeps its color in any space.
        let Light::Point { color, .. } = scene.lights()[0] else {
            panic!("expected a point light");
        };
        assert!(color.iter().all(|c| (c - 1.0).abs() < 1e-4), "{color:?}");
    }

    #[test]
    fn acescg_import_converts_color_textures_but_not_data_textures() {
        let Import { scene, .. } =
            load_gltf_slice_in(&glb(&textured_json(0), &PNG), ColorSpace::AcesCg).unwrap();
        let base = &scene.materials()[0].base;
        let color = &scene.images()[base.base_color_texture.unwrap().index()];
        let red = color.pixels()[0];
        assert!(
            red.iter().zip(ACES_RED).all(|(a, b)| (a - b).abs() < 1e-5),
            "{red:?}"
        );
        let mr = &scene.images()[base.metallic_roughness_texture.unwrap().index()];
        assert!((mr.pixels()[3][0] - 128.0 / 255.0).abs() < 1e-6);
    }

    #[test]
    fn texture_on_another_uv_set_is_ignored_with_a_warning() {
        // UV set 1 is supported for base color; UV set 2+ warns and is ignored.
        let Import {
            scene: s1,
            warnings: w1,
            ..
        } = load_gltf_slice(&glb(&textured_json(1), &PNG)).unwrap();
        assert!(s1.materials()[0].base.base_color_texture.is_some());
        assert_eq!(s1.materials()[0].base.base_color_uv_set, 1);
        assert!(w1.is_empty(), "{w1:?}");

        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&textured_json(2), &PNG)).unwrap();
        assert_eq!(scene.materials()[0].base.base_color_texture, None);
        assert!(
            scene.materials()[0]
                .base
                .metallic_roughness_texture
                .is_some()
        );
        assert!(
            warnings.iter().any(|w| w.contains("UV set 2")),
            "{warnings:?}"
        );
    }

    #[test]
    fn imports_and_evaluates_gltf_animation_trs_and_morph_targets() {
        let mut bin = Vec::new();
        let base_off = 44usize;
        let push_f32 = |buf: &mut Vec<u8>, vals: &[f32]| {
            let off = base_off + buf.len();
            for &v in vals {
                buf.extend_from_slice(&v.to_le_bytes());
            }
            (off, buf.len() + base_off - off)
        };
        // 0: base positions (3 verts)
        let (pos_off, pos_len) = push_f32(&mut bin, &[0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0]);
        // 1: morph target 0 position delta (+0, +1, +0 on top vertex)
        let (dp_off, dp_len) = push_f32(&mut bin, &[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0]);
        // 2: timestamps [0.0, 1.0]
        let (t_off, t_len) = push_f32(&mut bin, &[0.0, 1.0]);
        // 3: translations [0,0,0] -> [2,0,0]
        let (tr_off, tr_len) = push_f32(&mut bin, &[0.0, 0.0, 0.0, 2.0, 0.0, 0.0]);
        // 4: morph weights [0.0, 1.0]
        let (w_off, w_len) = push_f32(&mut bin, &[0.0, 1.0]);
        // 5: camera translation [0,0,5] -> [0,0,3]
        let (ct_off, ct_len) = push_f32(&mut bin, &[0.0, 0.0, 5.0, 0.0, 0.0, 3.0]);

        let json = format!(
            r#"{{
              "asset": {{ "version": "2.0" }},
              "scene": 0,
              "scenes": [{{ "nodes": [0, 1] }}],
              "nodes": [
                {{ "mesh": 0, "translation": [0, 0, 0] }},
                {{ "camera": 0, "translation": [0, 0, 5] }}
              ],
              "cameras": [{{ "type": "perspective", "perspective": {{ "yfov": 0.8, "znear": 0.1 }} }}],
              "meshes": [{{
                "weights": [0.0],
                "primitives": [{{
                  "attributes": {{ "POSITION": 0 }},
                  "targets": [{{ "POSITION": 1 }}]
                }}]
              }}],
              "animations": [{{
                "samplers": [
                  {{ "input": 2, "output": 3, "interpolation": "LINEAR" }},
                  {{ "input": 2, "output": 4, "interpolation": "LINEAR" }},
                  {{ "input": 2, "output": 5, "interpolation": "LINEAR" }}
                ],
                "channels": [
                  {{ "sampler": 0, "target": {{ "node": 0, "path": "translation" }} }},
                  {{ "sampler": 1, "target": {{ "node": 0, "path": "weights" }} }},
                  {{ "sampler": 2, "target": {{ "node": 1, "path": "translation" }} }}
                ]
              }}],
              "buffers": [{{ "byteLength": {} }}],
              "bufferViews": [
                {{ "buffer": 0, "byteOffset": {pos_off}, "byteLength": {pos_len} }},
                {{ "buffer": 0, "byteOffset": {dp_off}, "byteLength": {dp_len} }},
                {{ "buffer": 0, "byteOffset": {t_off}, "byteLength": {t_len} }},
                {{ "buffer": 0, "byteOffset": {tr_off}, "byteLength": {tr_len} }},
                {{ "buffer": 0, "byteOffset": {w_off}, "byteLength": {w_len} }},
                {{ "buffer": 0, "byteOffset": {ct_off}, "byteLength": {ct_len} }}
              ],
              "accessors": [
                {{ "bufferView": 0, "componentType": 5126, "count": 3, "type": "VEC3", "min": [0,0,0], "max": [1,1,0] }},
                {{ "bufferView": 1, "componentType": 5126, "count": 3, "type": "VEC3", "min": [0,0,0], "max": [0,1,0] }},
                {{ "bufferView": 2, "componentType": 5126, "count": 2, "type": "SCALAR", "min": [0], "max": [1] }},
                {{ "bufferView": 3, "componentType": 5126, "count": 2, "type": "VEC3" }},
                {{ "bufferView": 4, "componentType": 5126, "count": 2, "type": "SCALAR" }},
                {{ "bufferView": 5, "componentType": 5126, "count": 2, "type": "VEC3" }}
              ]
            }}"#,
            base_off + bin.len()
        );

        let Import {
            mut scene,
            animation,
            warnings,
        } = load_gltf_slice(&glb(&json, &bin)).unwrap();
        assert!(warnings.is_empty(), "{warnings:?}");
        let anim = animation.expect("animation clip present");
        assert!((anim.duration() - 1.0).abs() < 1e-6);
        let _ = scene.take_changes();

        anim.apply(&mut scene, 0.5);
        let changes = scene.take_changes();
        assert!(changes.temporal_reprojectable());
        assert!(changes.camera);
        assert_eq!(changes.instances.len(), 1);
        assert_eq!(changes.deformed.len(), 1);
        assert!((scene.instances()[0].transform[0][3] - 1.0).abs() < 1e-5);
        assert!((scene.meshes()[0].positions()[2][1] - 1.5).abs() < 1e-5);
        assert!((scene.camera().transform[2][3] - 4.0).abs() < 1e-5);
    }

    #[test]
    fn gltf_imports_khr_materials_anisotropy() {
        let json = textured_json(0).replace(
            r#""normalTexture": {"index": 0}"#,
            r#""normalTexture": {"index": 0},
            "extensions": {
              "KHR_materials_anisotropy": {
                "anisotropyStrength": 0.85,
                "anisotropyRotation": 0.7853982,
                "anisotropyTexture": {"index": 0}
              }
            }"#,
        );
        let Import {
            scene, warnings, ..
        } = load_gltf_slice(&glb(&json, &PNG)).unwrap();
        assert!(warnings.is_empty(), "{warnings:?}");
        let base = &scene.materials()[0].base;
        assert!((base.anisotropy - 0.85).abs() < 1e-5);
        assert!((base.anisotropy_rotation - std::f32::consts::FRAC_PI_4).abs() < 1e-5);
        assert!(base.anisotropy_texture.is_some());
    }
}
