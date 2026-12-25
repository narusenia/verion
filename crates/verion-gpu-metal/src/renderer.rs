//! Uploads a Scene IR snapshot and renders AOVs with the Slang-generated kernels.

use std::{
    cell::{Cell, OnceCell, RefCell},
    collections::HashMap,
    ffi::c_void,
    ptr::NonNull,
    rc::Rc,
};

mod stylize;
mod vcm;
mod wavefront;

use objc2::runtime::ProtocolObject;
use objc2_foundation::NSString;
use objc2_metal::{
    MTLArgumentEncoder, MTLBuffer, MTLCommandBuffer, MTLCommandEncoder, MTLCommandQueue,
    MTLComputeCommandEncoder, MTLComputePipelineState, MTLDataType, MTLDevice, MTLFunction,
    MTLFunctionConstantValues, MTLLibrary, MTLResourceOptions, MTLResourceUsage, MTLSize,
};
use verion_scene::{Camera, Changes, Scene};

use verion_gpu::{
    Accumulation as _, Adaptive, Aovs, Integrator, LightingAovs, MemoryUsage, NrcSettings,
    PathConfig, PostGrade, RayTracingBackend, Restir, UpdateReport, VcmConfig,
    pack::{self, MeshRange, PARAM_WORDS, SceneInfo, View},
    readback, vcm as vcm_pack,
};

use crate::{Blas, Error, Instance, MetalContext, NrcNet, Obj, Tlas, texture::TextureSet};

const NORMALS_MSL: &str = include_str!("../shaders/normals.metal");
const AOV_MSL: &str = include_str!("../shaders/aov.metal");
const GBUFFER_MSL: &str = include_str!("../shaders/gbuffer.metal");
const PATHTRACE_MSL: &str = include_str!("../shaders/pathtrace.metal");
const GUIDE_RESOLVE_MSL: &str = include_str!("../shaders/guide_resolve.metal");
const COLLECT_MSL: &str = include_str!("../shaders/nrc_collect.metal");
const VALIDATE_MSL: &str = include_str!("../shaders/nrc_validate.metal");

/// Tiles of the validation grid (32 x 32 over the image) and the samples each takes per call.
const NRC_TILES: usize = 1024;
const NRC_VAL_SAMPLES: u32 = 32;

/// What the validation has seen so far, per tile (decayed sums of the cache's value, the physical value and the count).
struct Validation {
    sums: Vec<[f64; 3]>,
    mask: [u32; NRC_TILES / 32],
}

impl Default for Validation {
    fn default() -> Self {
        Self {
            sums: vec![[0.0; 3]; NRC_TILES],
            mask: [0; NRC_TILES / 32],
        }
    }
}

type CommandBuffer = Obj<dyn objc2_metal::MTLCommandBuffer>;
type Encoder = Obj<dyn MTLComputeCommandEncoder>;
/// Most samples one megakernel thread takes in a row. Fewer dispatches cut the launch cost and the
/// wait for each dispatch's slowest path; more would risk long-running command buffers.
const SAMPLES_PER_DISPATCH: u32 = 8;
pub(crate) fn upload<T: Copy>(ctx: &MetalContext, data: &[T]) -> Result<Obj<dyn MTLBuffer>, Error> {
    // Metal rejects zero-length buffers; a dummy word keeps empty tables bindable.
    let zero = [0u8; 4];
    let (ptr, len) = if data.is_empty() {
        (zero.as_ptr().cast::<c_void>(), zero.len())
    } else {
        (data.as_ptr().cast::<c_void>(), size_of_val(data))
    };
    ctx.check_fits(len)?;
    ctx.note_upload(len);
    // SAFETY: `ptr` is valid for `len` bytes; Metal copies them.
    unsafe {
        ctx.device.newBufferWithBytes_length_options(
            NonNull::new(ptr.cast_mut()).unwrap(),
            len,
            MTLResourceOptions::StorageModeShared,
        )
    }
    .ok_or(Error::Resource("buffer"))
}

pub(crate) struct Pipeline {
    pub(crate) state: Obj<dyn MTLComputePipelineState>,
    tex_encoder: Option<Obj<dyn MTLArgumentEncoder>>,
    tex_cache: RefCell<Option<(u64, Obj<dyn MTLBuffer>)>>,
}

/// Specialization constants (`function_constant(0..9)`) for path-tracing and VCM kernels.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash)]
pub(crate) struct PipelineSpec {
    pub(crate) restir: bool,
    pub(crate) nrc: bool,
    pub(crate) sss: bool,
    pub(crate) lighting: bool,
    pub(crate) transmission: bool,
    pub(crate) layered: bool,
    pub(crate) alpha: bool,
    pub(crate) deferred_shadow: bool,
    pub(crate) volumes: bool,
    pub(crate) shader_graph: bool,
}

impl PipelineSpec {
    pub(crate) fn key(self) -> u16 {
        u16::from(self.restir)
            | (u16::from(self.nrc) << 1)
            | (u16::from(self.sss) << 2)
            | (u16::from(self.lighting) << 3)
            | (u16::from(self.transmission) << 4)
            | (u16::from(self.layered) << 5)
            | (u16::from(self.alpha) << 6)
            | (u16::from(self.deferred_shadow) << 7)
            | (u16::from(self.volumes) << 8)
            | (u16::from(self.shader_graph) << 9)
    }
}

pub(crate) fn pipeline(ctx: &MetalContext, msl: &str, entry: &str) -> Result<Pipeline, Error> {
    pipeline_spec(
        ctx,
        msl,
        entry,
        PipelineSpec {
            restir: true,
            nrc: true,
            sss: true,
            lighting: true,
            transmission: true,
            layered: true,
            alpha: true,
            deferred_shadow: false,
            volumes: false,
            shader_graph: false,
        },
    )
}

/// Compiles `entry` from `msl` with function constants `0..9` so scenes pay zero register cost
/// for unused lobes, volumes, or procedural shader graphs.
pub(crate) fn pipeline_spec(
    ctx: &MetalContext,
    msl: &str,
    entry: &str,
    spec: PipelineSpec,
) -> Result<Pipeline, Error> {
    let lib = ctx
        .device()
        .newLibraryWithSource_options_error(&NSString::from_str(msl), None)
        .map_err(|e| Error::Shader(e.to_string()))?;
    let name = NSString::from_str(entry);
    let func = if msl.contains("function_constant(") {
        let values = MTLFunctionConstantValues::new();
        let flags = [
            (0usize, "function_constant(0)", spec.restir),
            (1, "function_constant(1)", spec.nrc),
            (2, "function_constant(2)", spec.sss),
            (3, "function_constant(3)", spec.lighting),
            (4, "function_constant(4)", spec.transmission),
            (5, "function_constant(5)", spec.layered),
            (6, "function_constant(6)", spec.alpha),
            (7, "function_constant(7)", spec.deferred_shadow),
            (8, "function_constant(8)", spec.volumes),
            (9, "function_constant(9)", spec.shader_graph),
        ];
        // SAFETY: each bool pointer is valid for the one byte Metal copies.
        unsafe {
            for (idx, needle, val) in flags {
                if msl.contains(needle) {
                    values.setConstantValue_type_atIndex(
                        NonNull::from(&val).cast(),
                        MTLDataType::Bool,
                        idx,
                    );
                }
            }
        }
        lib.newFunctionWithName_constantValues_error(&name, &values)
            .map_err(|e| Error::Shader(e.to_string()))?
    } else {
        lib.newFunctionWithName(&name)
            .ok_or_else(|| Error::Shader(format!("entry point `{entry}` not found")))?
    };
    let tex_encoder = msl
        .contains("TexHeap_default_0")
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang (`shaders/include/tex_heap.slang`).
        .then(|| unsafe { func.newArgumentEncoderWithBufferIndex(0) });
    let state = ctx
        .device
        .newComputePipelineStateWithFunction_error(&func)
        .map_err(|e| Error::Shader(e.to_string()))?;
    Ok(Pipeline {
        state,
        tex_encoder,
        tex_cache: RefCell::new(None),
    })
}

/// Environment map tables for importance sampling (empty when the scene has none).
struct EnvMap {
    pixels: Obj<dyn MTLBuffer>,
    marginal: Obj<dyn MTLBuffer>,
    conditional: Obj<dyn MTLBuffer>,
}

/// A scene snapshot ready to trace. Later scene edits are not reflected.
pub struct Renderer {
    ctx: MetalContext,
    tlas: Tlas,
    blases: Vec<Blas>,
    meshes: Vec<MeshRange>,
    /// Image per texture slot and the environment map identity the uploaded tables came from.
    texture_images: Vec<usize>,
    env_key: Option<(usize, u32)>,
    positions: Obj<dyn MTLBuffer>,
    prev_positions: Option<Obj<dyn MTLBuffer>>,
    indices: Obj<dyn MTLBuffer>,
    instances: Obj<dyn MTLBuffer>,
    prev_instances: Obj<dyn MTLBuffer>,
    materials: Obj<dyn MTLBuffer>,
    lights: Obj<dyn MTLBuffer>,
    emitters: Obj<dyn MTLBuffer>,
    emit_cdf: Obj<dyn MTLBuffer>,
    pub(crate) scene_ext: Obj<dyn MTLBuffer>,
    env: EnvMap,
    uvs: Obj<dyn MTLBuffer>,
    vnormals: Obj<dyn MTLBuffer>,
    vface_sdf: Obj<dyn MTLBuffer>,
    textures: TextureSet,
    tex_info: Obj<dyn MTLBuffer>,
    info: SceneInfo,
    view: View,
    prev_view: Option<View>,
    shutter_fraction: f32,
    multiscatter: bool,
    path_config: PathConfig,
    /// `[origin_x, origin_y, full_width, full_height]` for GPU render-region border crops.
    pub(crate) region: [u32; 4],
    normals: OnceCell<Result<Pipeline, Error>>,
    aov: OnceCell<Result<Pipeline, Error>>,
    gbuffer: OnceCell<Result<Pipeline, Error>>,
    /// Lazily compiled megakernel pipelines keyed by `PipelineSpec::key()`.
    pathtrace: RefCell<HashMap<u16, Rc<Pipeline>>>,
    /// True when any scene material uses subsurface scattering or volume absorption.
    has_sss: bool,
    /// Bound in place of the lighting buffer when an accumulation has none.
    no_lighting: Obj<dyn MTLBuffer>,
    integrator: Integrator,
    /// Wavefront only: time extend and shade separately (see `run_wavefront`).
    stage_timing: bool,
    adaptive: Option<Adaptive>,
    restir: Option<Restir>,
    seed: u32,
    /// Lazily compiled wavefront pipelines keyed by `PipelineSpec::key()`.
    wavefront: RefCell<HashMap<u16, Rc<wavefront::Pipelines>>>,
    vcm_config: VcmConfig,
    vcm_scene: vcm_pack::VcmSceneData,
    vcm_weights: Obj<dyn MTLBuffer>,
    /// Lazily compiled VCM pipelines keyed by `PipelineSpec::key()`.
    vcm_pipes: RefCell<HashMap<u16, Rc<vcm::Pipelines>>>,
    nrc: Option<NrcSettings>,
    /// The cache's network, made when the first accumulation needs it and dropped when the scene is edited.
    nrc_net: RefCell<Option<NrcNet>>,
    collect: OnceCell<Result<Pipeline, Error>>,
    validate: OnceCell<Result<Pipeline, Error>>,
    nrc_val: RefCell<Validation>,
    /// Corner of the cube around the scene and its side, for the cache's positions.
    bounds: ([f32; 3], f32),
    /// Incremented whenever the view or scene changes, to invalidate cached G-Buffers.
    camera_rev: Cell<u64>,
    stylize_pipes: OnceCell<Result<stylize::Pipelines, Error>>,
    stylize_tables: RefCell<Option<stylize::StylizeTables>>,
    /// Unbiased online spatial-hash path guiding enabled (defensive 50/50 BSDF + Guiding MIS).
    guiding: bool,
    guide_resolve: OnceCell<Result<Pipeline, Error>>,
}

impl Renderer {
    pub fn new(ctx: &MetalContext, scene: &Scene) -> Result<Self, Error> {
        Self::build(ctx, scene, None)
    }

    /// Uploads `scene`. With `reuse`, the compiled pipelines of that renderer are taken over, so
    /// a geometry update does not pay for shader compilation again.
    fn build(ctx: &MetalContext, scene: &Scene, reuse: Option<&mut Self>) -> Result<Self, Error> {
        let packed = pack::pack(scene).map_err(Error::Scene)?;
        let mesh_inputs: Vec<_> = scene
            .meshes()
            .iter()
            .map(|mesh| (mesh.positions(), mesh.indices()))
            .collect();
        let blases = Blas::build_all(ctx, &mesh_inputs)?;
        let tlas_instances: Vec<Instance> = packed
            .tlas
            .iter()
            .map(|&(mesh, transform, mask)| Instance {
                blas: mesh as u32,
                transform,
                mask,
            })
            .collect();
        let blas_refs: Vec<&Blas> = blases.iter().collect();
        let tlas = Tlas::build(ctx, &blas_refs, &tlas_instances)?;
        let tex_rev = reuse.as_ref().map_or(1, |old| old.textures.rev() + 1);
        let textures = TextureSet::from_scene(ctx, scene, &packed.texture_images, tex_rev)?;
        let pipelines = match reuse {
            Some(old) => (
                std::mem::take(&mut old.normals),
                std::mem::take(&mut old.aov),
                std::mem::take(&mut old.gbuffer),
                std::mem::take(&mut old.pathtrace),
                std::mem::take(&mut old.wavefront),
                std::mem::take(&mut old.vcm_pipes),
            ),
            None => (
                OnceCell::new(),
                OnceCell::new(),
                OnceCell::new(),
                Default::default(),
                Default::default(),
                Default::default(),
            ),
        };
        let vcm_scene = vcm_pack::pack_vcm_scene(scene, &packed.info);
        let vcm_weights = upload(ctx, &vcm_scene.light_weights)?;

        Ok(Self {
            ctx: ctx.clone(),
            positions: upload(ctx, &packed.positions)?,
            prev_positions: None,
            indices: upload(ctx, &packed.indices)?,
            instances: upload(ctx, &packed.instances)?,
            prev_instances: upload(ctx, &pack::pack_prev_instances(scene))?,
            tlas,
            blases,
            meshes: packed.meshes.clone(),
            texture_images: packed.texture_images.clone(),
            env_key: pack::env_key(scene),
            materials: upload(ctx, &packed.materials)?,
            lights: upload(ctx, &packed.lights)?,
            env: EnvMap {
                pixels: upload(ctx, &packed.env.pixels)?,
                marginal: upload(ctx, &packed.env.marginal)?,
                conditional: upload(ctx, &packed.env.conditional)?,
            },
            uvs: upload(ctx, &packed.uvs)?,
            vnormals: upload(ctx, &packed.vnormals)?,
            vface_sdf: upload(ctx, &packed.vface_sdf)?,
            textures,
            tex_info: upload(ctx, &packed.tex_info)?,
            emitters: upload(ctx, &packed.emitters)?,
            emit_cdf: upload(ctx, &packed.emit_cdf)?,
            scene_ext: upload(ctx, &packed.scene_ext)?,
            info: packed.info,
            view: packed.view,
            prev_view: scene.prev_frame().map(|p| View::new(&p.camera)),
            shutter_fraction: pack::shutter_fraction(scene),
            multiscatter: true,
            path_config: PathConfig::default(),
            region: [0; 4],
            normals: pipelines.0,
            aov: pipelines.1,
            gbuffer: pipelines.2,
            pathtrace: pipelines.3,
            has_sss: scene
                .materials()
                .iter()
                .any(|m| m.base.subsurface > 0.0 || m.base.volume_density > 0.0),
            no_lighting: upload::<f32>(ctx, &[])?,
            integrator: Integrator::default(),
            stage_timing: false,
            adaptive: None,
            restir: None,
            seed: 0,
            wavefront: pipelines.4,
            vcm_config: VcmConfig::default(),
            vcm_scene,
            vcm_weights,
            vcm_pipes: pipelines.5,
            nrc: None,
            nrc_net: RefCell::new(None),
            collect: OnceCell::new(),
            validate: OnceCell::new(),
            nrc_val: RefCell::default(),
            bounds: scene.bounds().map_or(([0.0; 3], 1.0), |(lo, hi)| {
                (lo, (0..3).map(|a| hi[a] - lo[a]).fold(1.0e-3, f32::max))
            }),
            camera_rev: Cell::new(1),
            stylize_pipes: OnceCell::new(),
            stylize_tables: RefCell::new(None),
            guiding: false,
            guide_resolve: OnceCell::new(),
        })
    }

    /// Resolves the write half of `acc.guide_grid` into the frozen read half (`guide_resolve.slang`).
    fn resolve_guiding(&self, acc: &mut Accumulation) -> Result<(), Error> {
        let Some(grid) = acc.guide_grid.as_ref() else {
            return Ok(());
        };
        let pipe = self
            .guide_resolve
            .get_or_init(|| pipeline(&self.ctx, GUIDE_RESOLVE_MSL, "guide_resolve"));
        let pipe = pipe.as_ref().map_err(Clone::clone)?;
        let write_half = acc.guide_read_half ^ 1;
        let read_half = acc.guide_read_half;
        let gparams: [u32; verion_gpu::guiding::GUIDE_RESOLVE_PARAMS_WORDS] =
            [write_half, read_half, 12, 0];
        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        enc.setComputePipelineState(&pipe.state);
        // SAFETY: binding 0 is `guideParams`, binding 1 is `guideGrid`.
        unsafe {
            enc.setBytes_length_atIndex(NonNull::from(&gparams).cast(), size_of_val(&gparams), 0);
            enc.setBuffer_offset_atIndex(Some(grid), 0, 1);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: verion_gpu::guiding::GUIDE_CELLS,
                height: 1,
                depth: 1,
            },
            MTLSize {
                width: 64,
                height: 1,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();
        acc.gpu_seconds += cb.GPUEndTime() - cb.GPUStartTime();
        Ok(())
    }

    pub fn adaptive(&self) -> Option<Adaptive> {
        self.adaptive
    }

    /// Applies scene edits, redoing only what `pack::UpdatePlan` says (REQ-ACC-003).
    pub fn update(&mut self, scene: &Scene, changes: &Changes) -> Result<UpdateReport, Error> {
        let plan = pack::UpdatePlan::new(changes);
        if !changes.is_empty() {
            if changes.geometry || changes.instance_materials || !changes.materials.is_empty() {
                *self.nrc_net.get_mut() = None;
                self.has_sss = scene
                    .materials()
                    .iter()
                    .any(|m| m.base.subsurface > 0.0 || m.base.volume_density > 0.0);
            }
            *self.nrc_val.get_mut() = Validation::default();
            self.camera_rev.set(self.camera_rev.get() + 1);
            *self.stylize_tables.get_mut() = None;
        }
        let mut report = UpdateReport::default();
        if plan.camera {
            self.view = View::new(scene.camera());
        }
        self.prev_view = scene.prev_frame().map(|p| View::new(&p.camera));
        self.shutter_fraction = pack::shutter_fraction(scene);
        if scene.prev_frame().is_some() {
            let prev_inst = pack::pack_prev_instances(scene);
            self.prev_instances = upload(&self.ctx, &prev_inst)?;
        }
        if plan.full {
            let ctx = self.ctx.clone();
            let mut fresh = Self::build(&ctx, scene, Some(self))?;
            fresh.view = self.view;
            fresh.prev_view = self.prev_view;
            fresh.multiscatter = self.multiscatter;
            fresh.path_config = self.path_config;
            fresh.integrator = self.integrator;
            fresh.vcm_config = self.vcm_config;
            fresh.stage_timing = self.stage_timing;
            fresh.adaptive = self.adaptive;
            fresh.restir = self.restir;
            fresh.seed = self.seed;
            fresh.nrc = self.nrc;
            report.blases_built = fresh.blases.len();
            report.tlas_built = true;
            *self = fresh;
            return Ok(report);
        }
        if plan.vertices {
            // Snapshot previous vertex positions before overwriting them so gbuffer can compute
            // accurate motion vectors for deformed meshes.
            let len = self.positions.length();
            let snap = self
                .ctx
                .device
                .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
                .ok_or(Error::Resource("prev positions"))?;
            // SAFETY: both buffers are `StorageModeShared` with length `len` and no GPU work is running.
            unsafe {
                std::ptr::copy_nonoverlapping(
                    self.positions.contents().as_ptr().cast::<u8>(),
                    snap.contents().as_ptr().cast::<u8>(),
                    len,
                );
            }
            self.prev_positions = Some(snap);
            for &m in &plan.blases {
                let mesh = &scene.meshes()[m];
                let r = self.meshes[m];
                // SAFETY: the buffers are shared-storage tables sized for these ranges when the
                // scene was uploaded (a mesh keeps its vertex count unless `Changes::geometry`),
                // and no GPU work runs between `accumulate` calls.
                unsafe {
                    let base = r.vertex_offset as usize;
                    let write =
                        |buf: &Obj<dyn MTLBuffer>,
                         per: usize,
                         data: &mut dyn Iterator<Item = f32>| {
                            let dst = buf.contents().as_ptr().cast::<f32>().add(base * per);
                            for (i, v) in data.take(r.vertex_count as usize * per).enumerate() {
                                *dst.add(i) = v;
                            }
                        };
                    write(
                        &self.positions,
                        3,
                        &mut mesh.positions().iter().flatten().copied(),
                    );
                    let uv_attrs = pack::pack_mesh_uv_attrs(mesh);
                    write(
                        &self.uvs,
                        pack::VERTEX_UV_ATTR_FLOATS,
                        &mut uv_attrs.into_iter(),
                    );
                    match mesh.normals() {
                        Some(n) => write(&self.vnormals, 3, &mut n.iter().flatten().copied()),
                        None => write(&self.vnormals, 3, &mut std::iter::repeat(0.0)),
                    }
                    match mesh.face_sdf() {
                        Some(s) => write(&self.vface_sdf, 1, &mut s.iter().copied()),
                        None => write(&self.vface_sdf, 1, &mut std::iter::repeat(-1.0)),
                    }
                }
                report.bytes_uploaded += r.vertex_count as usize * (3 + 8 + 3 + 1) * 4;
                self.blases[m] = Blas::build(&self.ctx, mesh.positions(), mesh.indices())?;
                report.blases_built += 1;
            }
        }
        if plan.materials {
            let mut m = pack::pack_materials(scene, false).map_err(Error::Scene)?;
            report.bytes_uploaded += size_of_val(&m.materials[..]);
            self.materials = upload(&self.ctx, &m.materials)?;
            self.info.has_translucent = m.has_translucent;
            self.info.has_transmission = m.has_transmission;
            self.info.has_layered = m.has_layered;
            self.info.has_sss = m.has_sss;
            self.has_sss = m.has_sss;
            if m.images != self.texture_images {
                m = pack::pack_materials(scene, true).map_err(Error::Scene)?;
                self.textures =
                    TextureSet::from_scene(&self.ctx, scene, &m.images, self.textures.rev() + 1)?;
                report.bytes_uploaded +=
                    self.textures.uploaded_bytes() + size_of_val(&m.tex_info[..]);
                self.tex_info = upload(&self.ctx, &m.tex_info)?;
                self.texture_images = m.images;
            }
        }
        let table = pack::pack_lights(scene);
        if plan.lights {
            report.bytes_uploaded += size_of_val(&table.lights[..]);
            self.lights = upload(&self.ctx, &table.lights)?;
            self.info.light_count = table.count as u32;
            self.info.sky = table.sky;
            self.info.virtual_light = table.virtual_light;
            self.info.transparent_background = table.transparent_background;
            let key = pack::env_key(scene);
            if key != self.env_key {
                let env = pack::pack_env(scene).map_err(Error::Scene)?;
                report.bytes_uploaded += size_of_val(&env.pixels[..]);
                self.env = EnvMap {
                    pixels: upload(&self.ctx, &env.pixels)?,
                    marginal: upload(&self.ctx, &env.marginal)?,
                    conditional: upload(&self.ctx, &env.conditional)?,
                };
                self.info.env_width = env.width;
                self.info.env_height = env.height;
                self.info.env_pdf_scale = env.pdf_scale;
                self.info.env_avg_irradiance = env.avg_irradiance;
                self.env_key = key;
            }
        }
        let mut bases = None;
        if plan.emitters || plan.lights {
            let e = pack::pack_emitters(scene);
            let tree = verion_gpu::light_tree::build_light_tree(&e, &table);
            let emit_cdf = verion_gpu::light_tree::pack_emit_cdf_with_tree(&e, &tree);
            if plan.emitters {
                report.bytes_uploaded += size_of_val(&e.words[..]);
                self.emitters = upload(&self.ctx, &e.words)?;
                self.info.emitter_count = e.count();
                bases = Some(e.bases);
            }
            report.bytes_uploaded += size_of_val(&emit_cdf[..]);
            self.emit_cdf = upload(&self.ctx, &emit_cdf)?;
            self.info.light_tree_nodes = tree.node_count;
            self.info.distant_light_count = tree.distant_count;
        }
        if plan.instances {
            let bases = match bases {
                Some(b) => b,
                None => pack::pack_emitters(scene).bases,
            };
            let (table, tlas) = pack::pack_instances(scene, &self.meshes, &bases);
            report.bytes_uploaded += size_of_val(&table[..]);
            self.instances = upload(&self.ctx, &table)?;
            self.info.has_shadow_catcher = scene.has_shadow_catchers();
            if plan.tlas {
                let insts: Vec<Instance> = tlas
                    .iter()
                    .map(|&(mesh, transform, mask)| Instance {
                        blas: mesh as u32,
                        transform,
                        mask,
                    })
                    .collect();
                let refs: Vec<&Blas> = self.blases.iter().collect();
                self.tlas = Tlas::build(&self.ctx, &refs, &insts)?;
                report.tlas_built = true;
            }
        }
        if plan.scene_ext {
            let ext = verion_gpu::volume::pack_scene_ext(scene);
            report.bytes_uploaded += size_of_val(&ext.words[..]);
            self.scene_ext = upload(&self.ctx, &ext.words)?;
            self.info.volume_count = ext.volume_count;
            self.info.volume_word_offset = ext.volume_word_offset;
            self.info.shader_graph_word_offset = ext.shader_graph_word_offset;
            self.info.shader_graph_count = ext.shader_graph_count;
        }
        if !plan.vertices {
            self.prev_positions = None;
        }
        if plan.lights || plan.emitters || plan.instances || plan.materials || plan.vertices {
            self.vcm_scene = vcm_pack::pack_vcm_scene(scene, &self.info);
            self.vcm_weights = upload(&self.ctx, &self.vcm_scene.light_weights)?;
        }
        Ok(report)
    }
}

/// Running radiance sum for progressive rendering; add samples until the noise is acceptable.
pub struct Accumulation {
    buffer: Obj<dyn MTLBuffer>,
    width: u32,
    height: u32,
    samples: u32,
    gpu_seconds: f64,
    /// Running sums of the lighting split, when requested.
    lighting: Option<Obj<dyn MTLBuffer>>,
    /// Path queues and state, made on the first wavefront `accumulate`.
    wavefront: Option<wavefront::Buffers>,
    /// VCM vertex pool, light image, and spatial hash grid, made on the first VCM `accumulate`.
    vcm: Option<vcm::Buffers>,
    /// GPU seconds of the extend and shade stages, when stage timing is on.
    stage_seconds: Option<[f64; 2]>,
    /// Adaptive sampling only: samples, luminance sum and luminance square sum per pixel.
    pixel_stats: Option<Obj<dyn MTLBuffer>>,
    /// The adaptive setting the accumulation started with; the stats are only valid under it.
    adaptive: Option<Adaptive>,
    /// ReSTIR DI only: the reservoirs of this frame and the last. Valid only under the setting the
    /// accumulation started with.
    restir: Option<(Obj<dyn MTLBuffer>, Restir)>,
    /// True when `restir` half 1 holds motion-reprojected history from the previous frame for sample 0.
    restir_has_prev: bool,
    /// GPU seconds of the neural radiance cache's training so far, and its memory.
    train_seconds: f64,
    nrc_bytes: usize,
    /// Double-buffered online spatial-hash path guiding table, allocated when guiding is enabled.
    guide_grid: Option<Obj<dyn MTLBuffer>>,
    /// Current read half (0 or 1) of `guide_grid`.
    guide_read_half: u32,
    gbuffer: Option<stylize::GbufferBuffers>,
}

impl Accumulation {
    fn stats(&self) -> Option<&[f32]> {
        let buffer = self.pixel_stats.as_ref()?;
        let n = self.width as usize * self.height as usize;
        // SAFETY: 3 floats per pixel, and `accumulate` waits for the GPU.
        Some(unsafe { std::slice::from_raw_parts(buffer.contents().as_ptr().cast::<f32>(), n * 3) })
    }

    /// 1 / samples per pixel, for turning the sums into means.
    fn inverse_samples(&self) -> Vec<f32> {
        let n = self.width as usize * self.height as usize;
        readback::inverse_samples(self.stats(), n, self.samples)
    }

    /// Read-only handle to the GPU radiance-sum buffer (`width * height * 3` `f32`) for zero-copy
    /// host GPU compositing without CPU readback.
    pub fn radiance_buffer(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.buffer
    }

    /// Width and height in pixels of this accumulation buffer.
    pub fn dimensions(&self) -> (u32, u32) {
        (self.width, self.height)
    }
}

impl Renderer {
    pub(crate) fn bind_tex_heap(
        &self,
        enc: &ProtocolObject<dyn MTLComputeCommandEncoder>,
        pipe: &Pipeline,
    ) -> Result<(), Error> {
        let Some(arg_enc) = &pipe.tex_encoder else {
            return Ok(());
        };
        let rev = self.textures.rev();
        let mut cache = pipe.tex_cache.borrow_mut();
        let needs_encode = cache.as_ref().is_none_or(|(r, _)| *r != rev);
        if needs_encode {
            *cache = Some((
                rev,
                self.textures.encode_argument_buffer(&self.ctx, arg_enc)?,
            ));
        }
        let buf = &cache.as_ref().unwrap().1;
        // SAFETY: `[[buffer(0)]]` is `texHeap` on every kernel that declares `TexHeap_default_0`.
        unsafe { enc.setBuffer_offset_atIndex(Some(buf), 0, 0) };
        self.textures.use_resources(enc);
        Ok(())
    }

    /// A command buffer and a compute encoder with the path tracer's bindings 0..19 set.
    fn open_encoder(
        &self,
        acc: &Accumulation,
        pipe: &Pipeline,
    ) -> Result<(CommandBuffer, Encoder), Error> {
        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        enc.setComputePipelineState(&pipe.state);
        let nrc_params = if self.nrc.is_some() {
            self.nrc_net.borrow().as_ref().map(|n| n.params().clone())
        } else {
            None
        };
        for blas in self.tlas.blases() {
            enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
        }
        self.bind_tex_heap(&enc, pipe)?;
        // SAFETY: indices match the `[[buffer(n)]]` order in the generated MSL (texHeap, scene,
        // positions, indices, instances, materials, lights, params, accum, emitters, emit_cdf, env
        // pixels, marginal, conditional, uvs, texInfo, vnormals, lighting, pixelStats, restir).
        // Dispatches in one encoder run in order, so the `+=` on `accum` never races.
        unsafe {
            enc.setAccelerationStructure_atBufferIndex(Some(self.tlas.raw()), 1);
            enc.setBuffer_offset_atIndex(Some(&self.positions), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&self.indices), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&self.materials), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&self.lights), 0, 6);
            enc.setBuffer_offset_atIndex(Some(&acc.buffer), 0, 8);
            enc.setBuffer_offset_atIndex(Some(&self.emitters), 0, 9);
            enc.setBuffer_offset_atIndex(Some(&self.emit_cdf), 0, 10);
            enc.setBuffer_offset_atIndex(Some(&self.env.pixels), 0, 11);
            enc.setBuffer_offset_atIndex(Some(&self.env.marginal), 0, 12);
            enc.setBuffer_offset_atIndex(Some(&self.env.conditional), 0, 13);
            enc.setBuffer_offset_atIndex(Some(&self.uvs), 0, 14);
            enc.setBuffer_offset_atIndex(Some(&self.tex_info), 0, 15);
            enc.setBuffer_offset_atIndex(Some(&self.vnormals), 0, 16);
            enc.setBuffer_offset_atIndex(
                Some(acc.lighting.as_ref().unwrap_or(&self.no_lighting)),
                0,
                17,
            );
            enc.setBuffer_offset_atIndex(
                Some(acc.pixel_stats.as_ref().unwrap_or(&self.no_lighting)),
                0,
                18,
            );
            // The neural radiance cache excludes ReSTIR and takes its binding.
            enc.setBuffer_offset_atIndex(
                Some(
                    nrc_params
                        .as_ref()
                        .or(acc.restir.as_ref().map(|r| &r.0))
                        .unwrap_or(&self.no_lighting),
                ),
                0,
                19,
            );
        }
        Ok((cb, enc))
    }

    /// Trains the neural radiance cache for `samples` more samples per pixel (and its warm-up when it is new):
    /// each step collects `batch` training paths on the GPU and takes one Adam step on them.
    fn train_nrc(
        &self,
        acc: &mut Accumulation,
        s: NrcSettings,
        params: &mut [u32; PARAM_WORDS],
        samples: u32,
    ) -> Result<(), Error> {
        params[49..49 + NRC_TILES / 32].copy_from_slice(&self.nrc_val.borrow().mask);
        let mut steps = s.steps_per_spp * samples;
        {
            let mut slot = self.nrc_net.borrow_mut();
            if slot.is_none() {
                *slot = Some(NrcNet::new(&self.ctx, self.bounds.0, self.bounds.1)?);
                steps += s.warmup_steps;
            }
        }
        let pipe = self.collect.get_or_init(|| {
            pipeline_spec(
                &self.ctx,
                COLLECT_MSL,
                "nrc_collect",
                PipelineSpec {
                    nrc: true,
                    transmission: true,
                    layered: true,
                    alpha: true,
                    ..PipelineSpec::default()
                },
            )
        });
        let pipe = pipe.as_ref().map_err(Clone::clone)?;
        let len = s.batch as usize * crate::NRC_SAMPLE_WORDS * size_of::<f32>();
        self.ctx.check_fits(len)?;
        let batch = self
            .ctx
            .device
            .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
            .ok_or(Error::Resource("nrc samples"))?;
        for _ in 0..steps {
            let mut p = *params;
            p[6] = self.nrc_net.borrow().as_ref().map_or(1, NrcNet::next_step);
            p[31] = s.batch;
            let (cb, enc) = self.open_encoder(acc, pipe)?;
            // SAFETY: 20 is `nrcSamples` and 7 is `params` of `shaders/nrc_collect.slang`; `p` outlives the call and Metal copies it.
            unsafe {
                enc.setBuffer_offset_atIndex(Some(&batch), 0, 20);
                enc.setBytes_length_atIndex(NonNull::from(&p).cast(), size_of_val(&p), 7);
            }
            enc.dispatchThreads_threadsPerThreadgroup(
                MTLSize {
                    width: s.batch as usize,
                    height: 1,
                    depth: 1,
                },
                MTLSize {
                    width: 64,
                    height: 1,
                    depth: 1,
                },
            );
            enc.endEncoding();
            cb.commit();
            cb.waitUntilCompleted();
            acc.train_seconds += cb.GPUEndTime() - cb.GPUStartTime();
            let mut slot = self.nrc_net.borrow_mut();
            let net = slot.as_mut().ok_or(Error::Resource("nrc network"))?;
            acc.train_seconds += net.train_buffer(&batch, s.batch as usize)?;
            acc.nrc_bytes = net.bytes() + len;
        }
        if s.trust.is_finite() {
            self.validate_nrc(acc, params, f64::from(s.trust))?;
        }
        Ok(())
    }

    /// Compares the cache with a physical estimate in every tile of the image and sets the fallback bits of `params`
    /// for the tiles where they disagree (`nrc_validate.slang`).
    fn validate_nrc(
        &self,
        acc: &mut Accumulation,
        params: &mut [u32; PARAM_WORDS],
        trust: f64,
    ) -> Result<(), Error> {
        let pipe = self.validate.get_or_init(|| {
            pipeline_spec(
                &self.ctx,
                VALIDATE_MSL,
                "nrc_validate",
                PipelineSpec {
                    nrc: true,
                    transmission: true,
                    layered: true,
                    alpha: true,
                    ..PipelineSpec::default()
                },
            )
        });
        let pipe = pipe.as_ref().map_err(Clone::clone)?;
        let out = self
            .ctx
            .device
            .newBufferWithLength_options(
                NRC_TILES * 3 * size_of::<f32>(),
                MTLResourceOptions::StorageModeShared,
            )
            .ok_or(Error::Resource("nrc validation"))?;
        let mut p = *params;
        p[6] = self.nrc_net.borrow().as_ref().map_or(1, NrcNet::next_step);
        p[31] = NRC_VAL_SAMPLES;
        let (cb, enc) = self.open_encoder(acc, pipe)?;
        // SAFETY: 20 is `nrcVal` and 7 is `params` of `shaders/nrc_validate.slang`; `p` outlives the call and Metal copies it.
        unsafe {
            enc.setBuffer_offset_atIndex(Some(&out), 0, 20);
            enc.setBytes_length_atIndex(NonNull::from(&p).cast(), size_of_val(&p), 7);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: NRC_TILES * NRC_VAL_SAMPLES as usize,
                height: 1,
                depth: 1,
            },
            MTLSize {
                width: 64,
                height: 1,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();
        acc.train_seconds += cb.GPUEndTime() - cb.GPUStartTime();
        // SAFETY: shared memory of 3 floats per tile, finished by the wait above.
        let seen = unsafe {
            std::slice::from_raw_parts(out.contents().as_ptr().cast::<f32>(), NRC_TILES * 3)
        };
        let mut val = self.nrc_val.borrow_mut();
        let Validation { sums, mask } = &mut *val;
        for (t, (sum, new)) in sums.iter_mut().zip(seen.chunks(3)).enumerate() {
            for (s, n) in sum.iter_mut().zip(new) {
                *s = *s * 0.9 + f64::from(*n);
            }
            // Too few comparable samples (background, or surfaces the cache does not cover): leave the tile to the cache.
            let bad = sum[2] >= 8.0 && {
                let (cache, phys) = (sum[0] / sum[2], sum[1] / sum[2]);
                (cache - phys).abs() > trust * phys.max(0.01)
            };
            if bad {
                mask[t / 32] |= 1 << (t % 32);
            } else {
                mask[t / 32] &= !(1 << (t % 32));
            }
        }
        params[49..49 + NRC_TILES / 32].copy_from_slice(mask);
        Ok(())
    }

    /// Tiles of the validation grid the cache is currently kept out of (the physical path tracer draws them).
    pub fn nrc_fallback_tiles(&self) -> usize {
        self.nrc_val
            .borrow()
            .mask
            .iter()
            .map(|w| w.count_ones() as usize)
            .sum()
    }

    /// # Safety
    /// `enc` must have bindings 0..19 of `shaders/pathtrace.slang` set.
    unsafe fn encode_megakernel(
        &self,
        enc: &ProtocolObject<dyn MTLComputeCommandEncoder>,
        acc: &Accumulation,
        params: &mut [u32; PARAM_WORDS],
        samples: u32,
    ) {
        let mut k = 0;
        while k < samples {
            params[6] = acc.samples + k;
            // ReSTIR reads the other pixels' last frame, so each dispatch is one sample.
            params[35] = (samples - k).min(if acc.restir.is_some() {
                1
            } else {
                SAMPLES_PER_DISPATCH
            });
            k += params[35];
            // SAFETY: the block outlives the call and Metal copies it; `params` is at `[[buffer(7)]]`.
            unsafe {
                enc.setBytes_length_atIndex(
                    NonNull::from(&*params).cast::<c_void>(),
                    size_of_val(params),
                    7,
                );
            }
            enc.dispatchThreads_threadsPerThreadgroup(
                MTLSize {
                    width: acc.width as usize,
                    height: acc.height as usize,
                    depth: 1,
                },
                MTLSize {
                    width: 8,
                    height: 8,
                    depth: 1,
                },
            );
        }
    }

    /// One-shot render: mean radiance over `samples` paths per pixel.
    pub fn render(&self, width: u32, height: u32, samples: u32) -> Result<Vec<[f32; 3]>, Error> {
        let mut acc = self.new_accumulation(width, height, false)?;
        self.accumulate(&mut acc, samples)?;
        Ok(acc.mean())
    }
}

impl verion_gpu::Accumulation for Accumulation {
    /// Mean lighting split, or `None` unless made with `new_accumulation_with_lighting`.
    fn lighting(&self) -> Option<LightingAovs> {
        let buffer = self.lighting.as_ref()?;
        let n = self.width as usize * self.height as usize;
        // SAFETY: the buffer holds `n` records of `LIGHTING_STRIDE` floats and `accumulate` waits for the GPU.
        let data = unsafe {
            std::slice::from_raw_parts(
                buffer.contents().as_ptr().cast::<f32>(),
                n * readback::LIGHTING_STRIDE,
            )
        };
        Some(readback::lighting(data, &self.inverse_samples()))
    }

    /// GPU execution time of all `accumulate` calls so far, from command-buffer timestamps.
    /// The trace / shade split is `stage_seconds` (wavefront only).
    fn gpu_seconds(&self) -> f64 {
        self.gpu_seconds
    }

    fn samples(&self) -> u32 {
        self.samples
    }

    fn restir_bytes(&self) -> usize {
        self.restir.as_ref().map_or(0, |r| r.0.length())
    }

    fn train_seconds(&self) -> f64 {
        self.train_seconds
    }

    fn nrc_bytes(&self) -> usize {
        self.nrc_bytes
    }

    /// GPU seconds spent in the wavefront's extend (closest hit, with the dispatch sizing) and shade
    /// (shading with its shadow rays) stages; `None` unless `Renderer::set_stage_timing` was on.
    fn stage_seconds(&self) -> Option<[f64; 2]> {
        self.stage_seconds
    }

    /// GPU memory of the wavefront queues and path state (0 until a wavefront `accumulate`).
    fn wavefront_bytes(&self) -> usize {
        self.wavefront.as_ref().map_or(0, wavefront::Buffers::bytes)
    }

    /// Mean radiance per pixel, row-major from the top-left. All zero before the first sample.
    fn mean(&self) -> Vec<[f32; 3]> {
        let n = self.width as usize * self.height as usize;
        // SAFETY: the buffer holds `n` packed float3 values and `accumulate` waits for the GPU.
        let data = unsafe {
            std::slice::from_raw_parts(self.buffer.contents().as_ptr().cast::<f32>(), n * 3)
        };
        readback::mean(data, &self.inverse_samples())
    }

    /// Samples each pixel took, row-major from the top-left; `None` unless adaptive sampling ran.
    fn sample_counts(&self) -> Option<Vec<u32>> {
        Some(readback::sample_counts(self.stats()?))
    }

    /// Pixels the next sample would trace: all of them unless adaptive sampling stopped some.
    /// 0 means every pixel has converged and more samples change nothing.
    fn active_pixels(&self) -> usize {
        let n = self.width as usize * self.height as usize;
        readback::active_pixels(self.stats(), self.adaptive, n)
    }
}

impl RayTracingBackend for Renderer {
    type Context = MetalContext;
    type Accumulation = Accumulation;
    type Error = Error;

    fn context() -> Result<MetalContext, Error> {
        MetalContext::new()
    }

    fn memory(ctx: &MetalContext) -> MemoryUsage {
        ctx.memory()
    }

    fn new(ctx: &MetalContext, scene: &Scene) -> Result<Self, Error> {
        Renderer::new(ctx, scene)
    }

    fn update(&mut self, scene: &Scene, changes: &Changes) -> Result<UpdateReport, Error> {
        Renderer::update(self, scene, changes)
    }

    /// Replaces the camera without rebuilding the acceleration structures. Start a new
    /// accumulation afterwards; samples gathered from the old camera no longer match.
    fn set_camera(&mut self, cam: &Camera) {
        self.view = View::new(cam);
        self.camera_rev.set(self.camera_rev.get() + 1);
    }

    /// Turns the multiple-scattering compensation of rough metals on (the default) or off. Off gives
    /// the plain single-scattering GGX that other renderers such as Mitsuba 3 use, which the
    /// cross-check against them needs.
    fn set_multiscatter(&mut self, on: bool) {
        self.multiscatter = on;
    }

    fn set_path_config(&mut self, config: PathConfig) {
        self.path_config = config;
    }

    fn set_guiding(&mut self, on: bool) {
        self.guiding = on;
    }

    fn set_vcm_config(&mut self, config: VcmConfig) {
        self.vcm_config = config;
    }

    fn set_region(&mut self, origin: [u32; 2], full_size: [u32; 2]) {
        let next = [origin[0], origin[1], full_size[0], full_size[1]];
        if self.region != next {
            self.region = next;
            self.camera_rev.set(self.camera_rev.get() + 1);
        }
    }

    /// Chooses the megakernel (the default) or the wavefront path tracer for later `accumulate`
    /// calls. Both run the same path code and give the same image (REQ-GPU-005).
    fn set_integrator(&mut self, integrator: Integrator) {
        self.integrator = integrator;
    }

    fn integrator(&self) -> Integrator {
        self.integrator
    }

    /// Wavefront only: submit each stage separately so `Accumulation::stage_seconds` splits the GPU
    /// time into extend (closest-hit tracing) and shade (REQ-GPU-004). Slows the render down.
    fn set_stage_timing(&mut self, on: bool) {
        self.stage_timing = on;
    }

    /// Turns per-pixel adaptive sampling on or off for accumulations started afterwards.
    /// `accumulate` then takes `samples` as the most each pixel gets, and
    /// `Accumulation::active_pixels` tells how many pixels still take samples.
    fn set_adaptive(&mut self, adaptive: Option<Adaptive>) {
        self.adaptive = adaptive;
    }

    fn set_seed(&mut self, seed: u32) {
        self.seed = seed;
    }

    fn set_nrc(&mut self, nrc: Option<NrcSettings>) -> Result<(), Error> {
        if nrc.is_some_and(|s| s.batch == 0) {
            return Err(Error::Scene("the NRC batch must be at least 1".into()));
        }
        self.nrc = nrc;
        Ok(())
    }

    /// Turns ReSTIR DI on or off for accumulations started afterwards. It needs emissive
    /// triangles to do anything; without them the image is the plain path tracer's.
    fn set_restir(&mut self, restir: Option<Restir>) {
        self.restir = restir;
    }

    /// World-space normal of the first hit per pixel, row-major from the top-left; misses are zero.
    /// Interpolated vertex normals (geometric normals for meshes without them), facing the viewer.
    fn render_normals(&self, width: u32, height: u32) -> Result<Vec<[f32; 3]>, Error> {
        if width == 0 || height == 0 {
            return Err(Error::Scene("image size must be non-zero".into()));
        }
        let camera = upload(
            &self.ctx,
            &self
                .view
                .camera_record_region(width, height, true, self.region),
        )?;

        let pixels = width as usize * height as usize;
        let out = self
            .ctx
            .device
            .newBufferWithLength_options(
                pixels * size_of::<[f32; 3]>(),
                MTLResourceOptions::StorageModeShared,
            )
            .ok_or(Error::Resource("output buffer"))?;

        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        let pipe = self
            .normals
            .get_or_init(|| pipeline(&self.ctx, NORMALS_MSL, "normals"))
            .as_ref()
            .map_err(Clone::clone)?;
        enc.setComputePipelineState(&pipe.state);
        for blas in self.tlas.blases() {
            enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
        }
        // SAFETY: indices match the `[[buffer(n)]]` order in the generated MSL (scene, positions,
        // indices, instances, camera, output, vnormals).
        unsafe {
            enc.setAccelerationStructure_atBufferIndex(Some(self.tlas.raw()), 0);
            enc.setBuffer_offset_atIndex(Some(&self.positions), 0, 1);
            enc.setBuffer_offset_atIndex(Some(&self.indices), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&camera), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&out), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&self.vnormals), 0, 6);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: width as usize,
                height: height as usize,
                depth: 1,
            },
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();

        // SAFETY: `out` holds `pixels` packed float3 values and the command buffer has completed.
        let data = unsafe {
            std::slice::from_raw_parts(out.contents().as_ptr().cast::<f32>(), pixels * 3)
        };
        Ok(data.as_chunks::<3>().0.to_vec())
    }

    /// Albedo, depth and instance id of the first hit through each pixel centre (one sample, so ids
    /// and depth are never blended).
    fn render_aovs(&self, width: u32, height: u32) -> Result<Aovs, Error> {
        if width == 0 || height == 0 {
            return Err(Error::Scene("image size must be non-zero".into()));
        }
        let camera = upload(
            &self.ctx,
            &self
                .view
                .camera_record_region(width, height, self.info.has_translucent, self.region),
        )?;

        let pixels = width as usize * height as usize;
        let buffer = |bytes: usize| {
            self.ctx
                .device
                .newBufferWithLength_options(bytes, MTLResourceOptions::StorageModeShared)
                .ok_or(Error::Resource("output buffer"))
        };
        let albedo_depth = buffer(pixels * size_of::<[f32; 4]>())?;
        let ids = buffer(pixels * size_of::<u32>())?;
        let material_ids = buffer(pixels * size_of::<u32>())?;
        let coverage = buffer(pixels * size_of::<f32>())?;

        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        let pipe = self
            .aov
            .get_or_init(|| pipeline(&self.ctx, AOV_MSL, "aov"))
            .as_ref()
            .map_err(Clone::clone)?;
        enc.setComputePipelineState(&pipe.state);
        for blas in self.tlas.blases() {
            enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
        }
        self.bind_tex_heap(&enc, pipe)?;
        // SAFETY: indices match the `[[buffer(n)]]` order in the generated MSL (texHeap, scene,
        // positions, indices, instances, camera, materials, uvs, albedoDepth, objectIds,
        // materialIds, coverage).
        unsafe {
            enc.setAccelerationStructure_atBufferIndex(Some(self.tlas.raw()), 1);
            enc.setBuffer_offset_atIndex(Some(&self.positions), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&self.indices), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&camera), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&self.materials), 0, 6);
            enc.setBuffer_offset_atIndex(Some(&self.uvs), 0, 7);
            enc.setBuffer_offset_atIndex(Some(&albedo_depth), 0, 8);
            enc.setBuffer_offset_atIndex(Some(&ids), 0, 9);
            enc.setBuffer_offset_atIndex(Some(&material_ids), 0, 10);
            enc.setBuffer_offset_atIndex(Some(&coverage), 0, 11);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: width as usize,
                height: height as usize,
                depth: 1,
            },
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();

        // SAFETY: the buffers hold `pixels` float4 and u32 values and the command buffer has completed.
        let (ad, ids, mids, cov) = unsafe {
            (
                std::slice::from_raw_parts(
                    albedo_depth.contents().as_ptr().cast::<f32>(),
                    pixels * 4,
                ),
                std::slice::from_raw_parts(ids.contents().as_ptr().cast::<u32>(), pixels),
                std::slice::from_raw_parts(material_ids.contents().as_ptr().cast::<u32>(), pixels),
                std::slice::from_raw_parts(coverage.contents().as_ptr().cast::<f32>(), pixels),
            )
        };
        let ad = ad.as_chunks::<4>().0;
        Ok(Aovs {
            albedo: ad.iter().map(|p| [p[0], p[1], p[2]]).collect(),
            depth: ad.iter().map(|p| p[3]).collect(),
            object_id: ids.to_vec(),
            material_id: mids.to_vec(),
            coverage: cov.to_vec(),
            motion: vec![[0.0; 2]; pixels],
            uv: vec![[0.0; 2]; pixels],
            face_sdf: vec![-1.0; pixels],
            tangent: vec![[0.0; 3]; pixels],
        })
    }

    fn render_gbuffer(&self, width: u32, height: u32) -> Result<(Vec<[f32; 3]>, Aovs), Error> {
        if width == 0 || height == 0 {
            return Err(Error::Scene("image size must be non-zero".into()));
        }
        let pipe = self
            .gbuffer
            .get_or_init(|| pipeline(&self.ctx, GBUFFER_MSL, "gbuffer"))
            .as_ref()
            .map_err(Clone::clone)?;
        let camera = upload(
            &self.ctx,
            &self.view.gbuffer_camera_record_region(
                width,
                height,
                self.info.has_translucent,
                self.prev_view.as_ref(),
                self.region,
            ),
        )?;

        let pixels = width as usize * height as usize;
        let buffer = |bytes: usize| {
            self.ctx
                .device
                .newBufferWithLength_options(bytes, MTLResourceOptions::StorageModeShared)
                .ok_or(Error::Resource("output buffer"))
        };
        let normals_out = buffer(pixels * size_of::<[f32; 3]>())?;
        let albedo_depth = buffer(pixels * size_of::<[f32; 4]>())?;
        let ids = buffer(pixels * size_of::<u32>())?;
        let material_ids = buffer(pixels * size_of::<u32>())?;
        let coverage = buffer(pixels * size_of::<f32>())?;
        let motion_out = buffer(pixels * size_of::<[f32; 2]>())?;
        let uv_sdf_out = buffer(pixels * size_of::<[f32; 3]>())?;
        let tangent_out = buffer(pixels * size_of::<[f32; 3]>())?;

        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        enc.setComputePipelineState(&pipe.state);
        for blas in self.tlas.blases() {
            enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
        }
        self.bind_tex_heap(&enc, pipe)?;
        let prev_pos = self.prev_positions.as_ref().unwrap_or(&self.positions);
        // SAFETY: indices match the `[[buffer(n)]]` order in `shaders/gbuffer.slang`.
        unsafe {
            enc.setAccelerationStructure_atBufferIndex(Some(self.tlas.raw()), 1);
            enc.setBuffer_offset_atIndex(Some(&self.positions), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&self.indices), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&camera), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&self.materials), 0, 6);
            enc.setBuffer_offset_atIndex(Some(&self.uvs), 0, 7);
            enc.setBuffer_offset_atIndex(Some(&self.vnormals), 0, 8);
            enc.setBuffer_offset_atIndex(Some(&normals_out), 0, 9);
            enc.setBuffer_offset_atIndex(Some(&albedo_depth), 0, 10);
            enc.setBuffer_offset_atIndex(Some(&ids), 0, 11);
            enc.setBuffer_offset_atIndex(Some(&material_ids), 0, 12);
            enc.setBuffer_offset_atIndex(Some(&coverage), 0, 13);
            enc.setBuffer_offset_atIndex(Some(prev_pos), 0, 14);
            enc.setBuffer_offset_atIndex(Some(&self.prev_instances), 0, 15);
            enc.setBuffer_offset_atIndex(Some(&motion_out), 0, 16);
            enc.setBuffer_offset_atIndex(Some(&self.vface_sdf), 0, 17);
            enc.setBuffer_offset_atIndex(Some(&uv_sdf_out), 0, 18);
            enc.setBuffer_offset_atIndex(Some(&tangent_out), 0, 19);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: width as usize,
                height: height as usize,
                depth: 1,
            },
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();

        // SAFETY: buffers hold `pixels` outputs and the command buffer has completed.
        let (ns, ad, ids, mids, cov, mot, uvsdf, tans) = unsafe {
            (
                std::slice::from_raw_parts(
                    normals_out.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
                std::slice::from_raw_parts(
                    albedo_depth.contents().as_ptr().cast::<f32>(),
                    pixels * 4,
                ),
                std::slice::from_raw_parts(ids.contents().as_ptr().cast::<u32>(), pixels),
                std::slice::from_raw_parts(material_ids.contents().as_ptr().cast::<u32>(), pixels),
                std::slice::from_raw_parts(coverage.contents().as_ptr().cast::<f32>(), pixels),
                std::slice::from_raw_parts(
                    motion_out.contents().as_ptr().cast::<f32>(),
                    pixels * 2,
                ),
                std::slice::from_raw_parts(
                    uv_sdf_out.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
                std::slice::from_raw_parts(
                    tangent_out.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
            )
        };
        let ad = ad.as_chunks::<4>().0;
        let uvsdf = uvsdf.as_chunks::<3>().0;
        Ok((
            ns.as_chunks::<3>().0.to_vec(),
            Aovs {
                albedo: ad.iter().map(|p| [p[0], p[1], p[2]]).collect(),
                depth: ad.iter().map(|p| p[3]).collect(),
                object_id: ids.to_vec(),
                material_id: mids.to_vec(),
                coverage: cov.to_vec(),
                motion: mot.as_chunks::<2>().0.to_vec(),
                uv: uvsdf.iter().map(|p| [p[0], p[1]]).collect(),
                face_sdf: uvsdf.iter().map(|p| p[2]).collect(),
                tangent: tans.as_chunks::<3>().0.to_vec(),
            },
        ))
    }

    fn ensure_gbuffer(&self, acc: &mut Accumulation) -> Result<(Vec<[f32; 3]>, Aovs), Error> {
        self.ensure_gbuffer_gpu(acc)?;
        let pixels = acc.width as usize * acc.height as usize;
        Ok(acc.gbuffer.as_ref().unwrap().read_host(pixels))
    }

    fn render_stylized(
        &self,
        acc: &mut Accumulation,
        scene: &Scene,
        grade: &PostGrade,
    ) -> Result<Vec<[f32; 3]>, Error> {
        self.run_stylized(acc, scene, grade)
    }

    fn reproject_restir(&self, prev: &Accumulation, cur: &mut Accumulation) -> Result<(), Error> {
        self.run_restir_reproject(prev, cur)
    }

    /// Traces `samples` more paths per pixel into `acc` and waits for the GPU.
    fn accumulate(&self, acc: &mut Accumulation, samples: u32) -> Result<(), Error> {
        let is_vcm = self.integrator == Integrator::Vcm;
        // Bidirectional VCM traces uniform samples per pixel (global t=1 light tracing and
        // photon merging splat across the full image), so PT-only per-pixel adaptive stopping,
        // ReSTIR, and NRC are bypassed on VCM accumulations.
        let effective_adaptive = if is_vcm { None } else { self.adaptive };
        let effective_restir = if is_vcm { None } else { self.restir };

        let mut params = pack::base_params(
            &self.info,
            &self.view,
            (acc.width, acc.height),
            acc.lighting.is_some(),
            self.multiscatter,
            effective_adaptive,
            effective_restir,
        );
        pack::apply_path_config(&mut params, self.path_config);
        pack::apply_region(
            &mut params,
            &self.view,
            [self.region[0], self.region[1]],
            [self.region[2], self.region[3]],
        );
        pack::apply_camera_motion(&mut params, self.prev_view.as_ref(), self.shutter_fraction);
        params[43] = self.seed;
        if !is_vcm && let Some(s) = self.nrc {
            if effective_restir.is_some() {
                return Err(Error::Scene(
                    "the neural radiance cache and ReSTIR exclude each other".into(),
                ));
            }
            params[44] = 1;
            for (dst, src) in params[45..48].iter_mut().zip(self.bounds.0) {
                *dst = src.to_bits();
            }
            params[48] = (1.0 / self.bounds.1).to_bits();
            self.train_nrc(acc, s, &mut params, samples)?;
        }

        if acc.samples == 0 {
            acc.adaptive = effective_adaptive;
        }
        if acc.pixel_stats.is_none() && acc.adaptive.is_some() {
            let len = acc.width as usize * acc.height as usize * 3 * size_of::<f32>();
            self.ctx.check_fits(len)?;
            acc.pixel_stats = Some(
                self.ctx
                    .device
                    .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
                    .ok_or(Error::Resource("pixel stats buffer"))?,
            );
        }
        // The stats count every sample from the first one on, or the means come out wrong.
        if acc.adaptive.is_some() != effective_adaptive.is_some() {
            return Err(Error::Scene(
                "adaptive sampling was switched mid-accumulation; start a new accumulation".into(),
            ));
        }
        if acc.samples == 0 {
            // Preserve a reservoir buffer already populated by `reproject_restir` when the setting matches.
            if acc.restir.as_ref().map(|r| r.1) != effective_restir {
                // Two frames of reservoirs and the scratch; Metal zero-fills them, which marks every pixel unusable.
                acc.restir = match effective_restir {
                    Some(r) => {
                        let len = acc.width as usize
                            * acc.height as usize
                            * verion_gpu::RESTIR_FLOATS_PER_PIXEL
                            * size_of::<f32>();
                        self.ctx.check_fits(len)?;
                        let buffer = self
                            .ctx
                            .device
                            .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
                            .ok_or(Error::Resource("reservoir buffer"))?;
                        Some((buffer, r))
                    }
                    None => None,
                };
                acc.restir_has_prev = false;
            }
        }
        params[99] = u32::from(acc.restir_has_prev);
        acc.restir_has_prev = false;
        if acc.restir.as_ref().map(|r| r.1) != effective_restir {
            return Err(Error::Scene(
                "ReSTIR was switched mid-accumulation; start a new accumulation".into(),
            ));
        }
        let wavefront = self.integrator == Integrator::Wavefront;

        if wavefront && acc.wavefront.is_none() {
            let paths = acc.width as usize * acc.height as usize;
            acc.wavefront = Some(wavefront::Buffers::new(
                &self.ctx,
                paths,
                acc.lighting.is_some(),
            )?);
        }

        let guiding_on = self.guiding && !is_vcm && self.restir.is_none() && self.nrc.is_none();
        if guiding_on && acc.guide_grid.is_none() {
            let bytes = verion_gpu::guiding::GUIDE_BYTES;
            self.ctx.check_fits(bytes)?;
            acc.guide_grid = Some(
                self.ctx
                    .device
                    .newBufferWithLength_options(bytes, MTLResourceOptions::StorageModePrivate)
                    .ok_or(Error::Resource("path guiding buffer"))?,
            );
        }

        if is_vcm {
            self.run_vcm(acc, &mut params, samples)?;
            acc.samples += samples;
        } else {
            // Split early samples at guiding training milestones so even one-shot `accumulate(acc, N)`
            // learns and activates the frozen read half progressively without any bias.
            let mut remaining = samples;
            while remaining > 0 {
                let cur = acc.samples;
                let batch = if guiding_on && cur < 64 {
                    let next_milestone = if cur < 4 {
                        4
                    } else if cur < 12 {
                        12
                    } else if cur < 28 {
                        28
                    } else {
                        64
                    };
                    remaining.min(next_milestone - cur)
                } else {
                    remaining
                };
                if guiding_on {
                    let train = cur < 64;
                    params[114] = 1u32 | (acc.guide_read_half << 1) | (u32::from(train) << 2);
                    params[115] = verion_gpu::guiding::inv_cell_size(self.bounds.1).to_bits();
                } else {
                    params[114] = 0;
                    params[115] = 0;
                }

                if wavefront {
                    self.run_wavefront(acc, &mut params, batch)?;
                } else {
                    let spec = PipelineSpec {
                        restir: self.restir.is_some(),
                        nrc: self.nrc.is_some(),
                        sss: self.has_sss,
                        lighting: acc.lighting.is_some(),
                        transmission: self.info.has_transmission,
                        layered: self.info.has_layered,
                        alpha: self.info.has_translucent,
                        deferred_shadow: false,
                        volumes: self.info.volume_count > 0,
                        shader_graph: self.info.shader_graph_count > 0,
                    };
                    let key = spec.key();
                    let pipe = {
                        let mut map = self.pathtrace.borrow_mut();
                        if let Some(p) = map.get(&key) {
                            Rc::clone(p)
                        } else {
                            let p = Rc::new(pipeline_spec(
                                &self.ctx,
                                PATHTRACE_MSL,
                                "pathtrace",
                                spec,
                            )?);
                            map.insert(key, Rc::clone(&p));
                            p
                        }
                    };
                    let (cb, enc) = self.open_encoder(acc, &pipe)?;
                    // SAFETY: binding 20 is `guideGrid`, binding 21 is `sceneExt` in `shaders/pathtrace.slang`.
                    unsafe {
                        enc.setBuffer_offset_atIndex(
                            Some(acc.guide_grid.as_deref().unwrap_or(&self.no_lighting)),
                            0,
                            20,
                        );
                        enc.setBuffer_offset_atIndex(Some(&self.scene_ext), 0, 21);
                        self.encode_megakernel(&enc, acc, &mut params, batch);
                    }
                    enc.endEncoding();
                    cb.commit();
                    cb.waitUntilCompleted();
                    acc.gpu_seconds += cb.GPUEndTime() - cb.GPUStartTime();
                }
                acc.samples += batch;
                remaining -= batch;
                if guiding_on && cur < 64 {
                    self.resolve_guiding(acc)?;
                }
            }
        }
        Ok(())
    }

    fn new_accumulation(
        &self,
        width: u32,
        height: u32,
        lighting: bool,
    ) -> Result<Accumulation, Error> {
        if width == 0 || height == 0 {
            return Err(Error::Scene("image size must be non-zero".into()));
        }
        // Metal zero-fills new buffers, which is the empty sum.
        let pixels = width as usize * height as usize;
        let buffer = self
            .ctx
            .device
            .newBufferWithLength_options(
                pixels * size_of::<[f32; 3]>(),
                MTLResourceOptions::StorageModeShared,
            )
            .ok_or(Error::Resource("accumulation buffer"))?;
        // The lighting split is 65 floats per pixel, about 260 bytes per pixel more.
        let lighting = if lighting {
            let len = pixels * readback::LIGHTING_STRIDE * size_of::<f32>();
            self.ctx.check_fits(len)?;
            Some(
                self.ctx
                    .device
                    .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
                    .ok_or(Error::Resource("lighting buffer"))?,
            )
        } else {
            None
        };
        Ok(Accumulation {
            buffer,
            width,
            height,
            samples: 0,
            gpu_seconds: 0.0,
            lighting,
            wavefront: None,
            vcm: None,
            stage_seconds: None,
            pixel_stats: None,
            adaptive: None,
            restir: None,
            restir_has_prev: false,
            train_seconds: 0.0,
            nrc_bytes: 0,
            guide_grid: None,
            guide_read_half: 0,
            gbuffer: None,
        })
    }
}
