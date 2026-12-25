//! Uploads a Scene IR snapshot and renders with the Slang-generated SPIR-V kernels (compute
//! shaders with ray query). One `accumulate` is one submission: every dispatch of it is recorded
//! up front, each reading its own slice of the parameter buffer through a dynamic offset.

use std::{
    cell::{Cell, OnceCell, RefCell},
    collections::HashMap,
    rc::Rc,
    time::Instant,
};

use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu::{
    Adaptive, Aovs, Integrator, LightingAovs, MemoryUsage, NrcSettings, PathConfig, PostGrade,
    RESTIR_FLOATS_PER_PIXEL, RayTracingBackend, Restir, UpdateReport, VcmConfig,
    pack::{self, MAX_DEPTH_CAP, PARAM_WORDS, SceneInfo, View},
    readback, vcm as vcm_pack,
    wavefront::{SHADOW_ARGS_BYTE_OFFSET, Stage},
};
use verion_scene::{Camera, Changes, Scene};

use crate::shaders::spirv;
use crate::{
    Error, VulkanContext,
    accel::{self, Accel},
    buffer::{Buffer, Upload, bytes_of},
    pipeline::{Descriptors, PARAMS_BINDING, Pipeline, PipelineSpec, Res},
    texture::TextureSet,
};

mod stylize;
mod vcm;
mod wavefront;

/// Most samples one megakernel thread takes in a row; the same as Metal's, see there.
const SAMPLES_PER_DISPATCH: u32 = 8;
const STORAGE: vk::BufferUsageFlags = vk::BufferUsageFlags::STORAGE_BUFFER;
/// Storage plus the copy-out of readbacks: the accumulation sums.
const RESULT: vk::BufferUsageFlags = vk::BufferUsageFlags::from_raw(
    vk::BufferUsageFlags::STORAGE_BUFFER.as_raw() | vk::BufferUsageFlags::TRANSFER_SRC.as_raw(),
);

fn groups(n: u32, size: u32) -> u32 {
    n.div_ceil(size)
}

/// One device-local buffer holding `data`.
fn put<T: Copy>(
    ctx: &VulkanContext,
    data: &[T],
    usage: vk::BufferUsageFlags,
    name: &'static str,
) -> Result<Buffer, Error> {
    let mut up = Upload::new(ctx);
    let buffer = up.buffer(data, usage, name)?;
    up.flush()?;
    Ok(buffer)
}

fn align_up(v: u64, a: u64) -> u64 {
    v.div_ceil(a) * a
}

/// A scene snapshot ready to trace. Later scene edits are not reflected.
pub struct Renderer {
    ctx: VulkanContext,
    tlas: Accel,
    blases: Vec<Accel>,
    meshes: Vec<pack::MeshRange>,
    /// Image per texture slot and the environment map's identity, to skip unchanged tables.
    texture_images: Vec<usize>,
    env_key: Option<(usize, u32)>,
    positions: Buffer,
    prev_positions: Option<Buffer>,
    indices: Buffer,
    instances: Buffer,
    prev_instances: Buffer,
    materials: Buffer,
    lights: Buffer,
    emitters: Buffer,
    emit_cdf: Buffer,
    scene_ext: Buffer,
    env_pixels: Buffer,
    env_marginal: Buffer,
    env_conditional: Buffer,
    uvs: Buffer,
    vnormals: Buffer,
    vface_sdf: Buffer,
    textures: TextureSet,
    tex_info: Buffer,
    /// Bound in place of the lighting and statistics buffers an accumulation does not have.
    dummy: Buffer,
    info: SceneInfo,
    view: View,
    prev_view: Option<View>,
    shutter_fraction: f32,
    multiscatter: bool,
    path_config: PathConfig,
    region: [u32; 4],
    normals: Pipeline,
    aov: Pipeline,
    gbuffer: Pipeline,
    /// Lazily compiled megakernel pipelines keyed by `PipelineSpec::key()`.
    pathtrace: RefCell<HashMap<u16, Rc<Pipeline>>>,
    has_sss: bool,
    integrator: Integrator,
    /// Wavefront only: time extend and shade separately.
    stage_timing: bool,
    adaptive: Option<Adaptive>,
    restir: Option<Restir>,
    seed: u32,
    /// Lazily compiled wavefront pipelines keyed by `PipelineSpec::key()`.
    wavefront: RefCell<HashMap<u16, Rc<wavefront::Pipelines>>>,
    vcm_config: VcmConfig,
    vcm_scene: vcm_pack::VcmSceneData,
    vcm_weights: Buffer,
    /// Indexed by `sss | (lighting << 1)`.
    vcm_pipes: [OnceCell<Result<vcm::Pipelines, Error>>; 4],
    camera_rev: Cell<u64>,
    stylize_pipes: OnceCell<Result<stylize::Pipelines, Error>>,
    stylize_tables: RefCell<Option<stylize::StylizeTables>>,
    guiding: bool,
    guide_resolve: OnceCell<Result<Pipeline, Error>>,
    bounds_extent: f32,
}

impl Renderer {
    pub fn new(ctx: &VulkanContext, scene: &Scene) -> Result<Self, Error> {
        let packed = pack::pack(scene).map_err(Error::Scene)?;
        let mut up = Upload::new(ctx);
        let geometry =
            STORAGE | vk::BufferUsageFlags::ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_KHR;
        let positions = up.buffer(&packed.positions, geometry, "positions")?;
        let indices = up.buffer(&packed.indices, geometry, "indices")?;
        let instances = up.buffer(&packed.instances, STORAGE, "instances")?;
        let prev_instances =
            up.buffer(&pack::pack_prev_instances(scene), STORAGE, "prev instances")?;
        let materials = up.buffer(&packed.materials, STORAGE, "materials")?;
        let lights = up.buffer(&packed.lights, STORAGE, "lights")?;
        let emitters = up.buffer(&packed.emitters, STORAGE, "emitters")?;
        let emit_cdf = up.buffer(&packed.emit_cdf, STORAGE, "emitter cdf")?;
        let env_pixels = up.buffer(&packed.env.pixels, STORAGE, "env pixels")?;
        let env_marginal = up.buffer(&packed.env.marginal, STORAGE, "env marginal")?;
        let env_conditional = up.buffer(&packed.env.conditional, STORAGE, "env conditional")?;
        let uvs = up.buffer(&packed.uvs, STORAGE, "uvs")?;
        let vnormals = up.buffer(&packed.vnormals, STORAGE, "vertex normals")?;
        let vface_sdf = up.buffer(&packed.vface_sdf, STORAGE, "vertex face sdf")?;
        let tex_info = up.buffer(&packed.tex_info, STORAGE, "texture info")?;
        up.flush()?;
        let textures = TextureSet::from_scene(ctx, scene, &packed.texture_images)?;
        let blases = accel::build_blases(ctx, &positions, &indices, &packed.meshes)?;
        let tlas = accel::build_tlas(ctx, &blases, &packed.tlas)?;
        let vcm_scene = vcm_pack::pack_vcm_scene(scene, &packed.info);
        let vcm_weights = put(ctx, &vcm_scene.light_weights, STORAGE, "vcm light weights")?;
        let pipe =
            |name, dynamic| Pipeline::new(ctx, name, spirv(name), dynamic, false, false, false);
        Ok(Self {
            ctx: ctx.clone(),
            tlas,
            blases,
            meshes: packed.meshes.clone(),
            texture_images: packed.texture_images.clone(),
            env_key: pack::env_key(scene),
            positions,
            prev_positions: None,
            indices,
            instances,
            prev_instances,
            materials,
            lights,
            emitters,
            emit_cdf,
            scene_ext: put(ctx, &packed.scene_ext, STORAGE, "scene ext")?,
            env_pixels,
            env_marginal,
            env_conditional,
            uvs,
            vnormals,
            vface_sdf,
            textures,
            tex_info,
            dummy: ctx.zeroed(16, STORAGE, "dummy")?,
            info: packed.info,
            view: packed.view,
            prev_view: scene.prev_frame().map(|p| View::new(&p.camera)),
            shutter_fraction: pack::shutter_fraction(scene),
            multiscatter: true,
            path_config: PathConfig::default(),
            region: [0; 4],
            normals: pipe("normals", None)?,
            aov: pipe("aov", None)?,
            gbuffer: pipe("gbuffer", None)?,
            pathtrace: Default::default(),
            has_sss: scene
                .materials()
                .iter()
                .any(|m| m.base.subsurface > 0.0 || m.base.volume_density > 0.0),
            integrator: Integrator::default(),
            stage_timing: false,
            adaptive: None,
            restir: None,
            seed: 0,
            wavefront: Default::default(),
            vcm_config: VcmConfig::default(),
            vcm_scene,
            vcm_weights,
            vcm_pipes: Default::default(),
            camera_rev: Cell::new(1),
            stylize_pipes: OnceCell::new(),
            stylize_tables: RefCell::new(None),
            guiding: false,
            guide_resolve: OnceCell::new(),
            bounds_extent: scene.bounds().map_or(1.0, |(lo, hi)| {
                (0..3).map(|a| hi[a] - lo[a]).fold(1.0e-3, f32::max)
            }),
        })
    }

    pub fn adaptive(&self) -> Option<Adaptive> {
        self.adaptive
    }

    /// Bindings 0..18 of the path tracer's kernels (`shaders/include/pt_core.slang`, Set 0).
    fn path_resources<'a>(
        &'a self,
        acc: &'a Accumulation,
        params: &'a Buffer,
    ) -> Vec<(u32, Res<'a>)> {
        vec![
            (0, Res::Accel(self.tlas.raw)),
            (1, Res::Buffer(&self.positions)),
            (2, Res::Buffer(&self.indices)),
            (3, Res::Buffer(&self.instances)),
            (4, Res::Buffer(&self.materials)),
            (5, Res::Buffer(&self.lights)),
            (PARAMS_BINDING, Res::Slice(params, (PARAM_WORDS * 4) as u64)),
            (7, Res::Buffer(&acc.buffer)),
            (8, Res::Buffer(&self.emitters)),
            (9, Res::Buffer(&self.emit_cdf)),
            (10, Res::Buffer(&self.env_pixels)),
            (11, Res::Buffer(&self.env_marginal)),
            (12, Res::Buffer(&self.env_conditional)),
            (13, Res::Buffer(&self.uvs)),
            (14, Res::Buffer(&self.tex_info)),
            (15, Res::Buffer(&self.vnormals)),
            (
                16,
                Res::Buffer(acc.lighting.as_ref().unwrap_or(&self.dummy)),
            ),
            (
                17,
                Res::Buffer(acc.pixel_stats.as_ref().unwrap_or(&self.dummy)),
            ),
            (
                18,
                Res::Buffer(acc.restir.as_ref().map_or(&self.dummy, |r| &r.0)),
            ),
        ]
    }

    /// Runs one dispatch of a one-shot kernel (the normal and AOV passes) and waits for it.
    fn run_once(
        &self,
        pipeline: &Pipeline,
        resources: &[(u32, Res<'_>)],
        (width, height): (u32, u32),
    ) -> Result<(), Error> {
        let desc = Descriptors::new(&self.ctx, 1)?;
        let set = desc.set(pipeline, resources)?;
        self.ctx.submit(|d, cmd| {
            // SAFETY: the pipeline, set and every buffer outlive the submission, which is waited for.
            unsafe {
                d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipeline.raw);
                if pipeline.has_set1 {
                    d.cmd_bind_descriptor_sets(
                        cmd,
                        vk::PipelineBindPoint::COMPUTE,
                        pipeline.layout,
                        0,
                        &[set, self.textures.set],
                        &[],
                    );
                } else {
                    d.cmd_bind_descriptor_sets(
                        cmd,
                        vk::PipelineBindPoint::COMPUTE,
                        pipeline.layout,
                        0,
                        &[set],
                        &[],
                    );
                }
                d.cmd_dispatch(cmd, groups(width, 8), groups(height, 8), 1);
            }
        })
    }

    fn gbuffer_camera_buffer(&self, width: u32, height: u32) -> Result<Buffer, Error> {
        let mut up = Upload::new(&self.ctx);
        let camera = up.buffer(
            &self.view.gbuffer_camera_record_region(
                width,
                height,
                self.info.has_translucent,
                self.prev_view.as_ref(),
                self.region,
            ),
            STORAGE,
            "gbuffer camera",
        )?;
        up.flush()?;
        Ok(camera)
    }

    fn camera_buffer(&self, width: u32, height: u32) -> Result<Buffer, Error> {
        let mut up = Upload::new(&self.ctx);
        let camera = up.buffer(
            &self
                .view
                .camera_record_region(width, height, self.info.has_translucent, self.region),
            STORAGE,
            "camera",
        )?;
        up.flush()?;
        Ok(camera)
    }
}

/// Running radiance sum for progressive rendering; add samples until the noise is acceptable.
pub struct Accumulation {
    ctx: VulkanContext,
    buffer: Buffer,
    width: u32,
    height: u32,
    samples: u32,
    gpu_seconds: f64,
    /// Running sums of the lighting split, when requested.
    lighting: Option<Buffer>,
    /// Path queues and state, made on the first wavefront `accumulate`.
    wavefront: Option<wavefront::Buffers>,
    /// VCM vertex pool, light image, and spatial hash grid, made on the first VCM `accumulate`.
    vcm: Option<vcm::Buffers>,
    /// GPU seconds of the extend and shade stages, when stage timing is on.
    stage_seconds: Option<[f64; 2]>,
    /// Adaptive sampling only: samples, luminance sum and luminance square sum per pixel.
    pixel_stats: Option<Buffer>,
    /// The adaptive setting the accumulation started with; the stats are only valid under it.
    adaptive: Option<Adaptive>,
    /// ReSTIR only: the reservoirs (80 floats per pixel, `RESTIR_FLOATS_PER_PIXEL`), the setting the
    /// accumulation started with, and their size in bytes.
    restir: Option<(Buffer, Restir, usize)>,
    restir_has_prev: bool,
    guide_grid: Option<Buffer>,
    guide_read_half: u32,
    gbuffer: Option<stylize::GbufferBuffers>,
}

impl Accumulation {
    fn pixels(&self) -> usize {
        self.width as usize * self.height as usize
    }

    // A failed readback means the device is lost, which the infallible `Accumulation` interface
    // (Metal reads shared memory) cannot report.
    fn read(&self, buf: &Buffer, floats: usize) -> Vec<f32> {
        self.ctx
            .read_f32(buf, floats)
            .expect("reading back an accumulation failed (device lost?)")
    }

    fn stats(&self) -> Option<Vec<f32>> {
        Some(self.read(self.pixel_stats.as_ref()?, self.pixels() * 3))
    }

    /// 1 / samples per pixel, for turning the sums into means.
    fn inverse_samples(&self) -> Vec<f32> {
        readback::inverse_samples(self.stats().as_deref(), self.pixels(), self.samples)
    }
}

impl verion_gpu::Accumulation for Accumulation {
    fn samples(&self) -> u32 {
        self.samples
    }

    fn gpu_seconds(&self) -> f64 {
        self.gpu_seconds
    }

    fn stage_seconds(&self) -> Option<[f64; 2]> {
        self.stage_seconds
    }

    fn wavefront_bytes(&self) -> usize {
        self.wavefront.as_ref().map_or(0, wavefront::Buffers::bytes)
    }

    fn restir_bytes(&self) -> usize {
        self.restir.as_ref().map_or(0, |r| r.2)
    }

    fn train_seconds(&self) -> f64 {
        0.0
    }

    fn nrc_bytes(&self) -> usize {
        0
    }

    fn mean(&self) -> Vec<[f32; 3]> {
        let sums = self.read(&self.buffer, self.pixels() * 3);
        readback::mean(&sums, &self.inverse_samples())
    }

    fn lighting(&self) -> Option<LightingAovs> {
        let data = self.read(
            self.lighting.as_ref()?,
            self.pixels() * readback::LIGHTING_STRIDE,
        );
        Some(readback::lighting(&data, &self.inverse_samples()))
    }

    fn sample_counts(&self) -> Option<Vec<u32>> {
        Some(readback::sample_counts(&self.stats()?))
    }

    fn active_pixels(&self) -> usize {
        readback::active_pixels(self.stats().as_deref(), self.adaptive, self.pixels())
    }
}

/// The path tracer's bindings plus the wavefront's (`shaders/include/wf_state.slang`, 19..24):
/// queue `parity` is read, `out` is written.
fn wf_resources<'a>(
    path: &[(u32, Res<'a>)],
    w: &'a wavefront::Buffers,
    parity: usize,
    out: &'a Buffer,
    guide_grid: &'a Buffer,
    scene_ext: &'a Buffer,
) -> Vec<(u32, Res<'a>)> {
    let mut r = path.to_vec();
    r.extend([
        (19, Res::Buffer(&w.state)),
        (20, Res::Buffer(&w.hits)),
        (21, Res::Buffer(&w.queues[parity])),
        (22, Res::Buffer(out)),
        (23, Res::Buffer(&w.counts)),
        (24, Res::Buffer(&w.args)),
        (25, Res::Buffer(&w.shadows)),
        (26, Res::Buffer(guide_grid)),
        (27, Res::Buffer(scene_ext)),
    ]);
    r
}

/// One dispatch to record: which kernel, which parameter block, and the bounce depth (which picks
/// the indirect arguments and the queue pair).
#[derive(Clone, Copy)]
struct Step {
    stage: Option<Stage>, // `None` is the megakernel
    block: usize,
    depth: usize,
}

impl RayTracingBackend for Renderer {
    type Context = VulkanContext;
    type Accumulation = Accumulation;
    type Error = Error;

    fn context() -> Result<VulkanContext, Error> {
        VulkanContext::new()
    }

    fn memory(ctx: &VulkanContext) -> MemoryUsage {
        ctx.memory()
    }

    fn new(ctx: &VulkanContext, scene: &Scene) -> Result<Self, Error> {
        Renderer::new(ctx, scene)
    }

    fn set_camera(&mut self, cam: &Camera) {
        self.view = View::new(cam);
        self.camera_rev.set(self.camera_rev.get() + 1);
    }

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

    fn set_integrator(&mut self, integrator: Integrator) {
        self.integrator = integrator;
    }

    fn integrator(&self) -> Integrator {
        self.integrator
    }

    /// Wavefront only: a timestamp pair around each dispatch splits the GPU time into extend
    /// (closest-hit tracing, with the dispatch sizing) and shade.
    fn set_stage_timing(&mut self, on: bool) {
        self.stage_timing = on;
    }

    fn set_adaptive(&mut self, adaptive: Option<Adaptive>) {
        self.adaptive = adaptive;
    }

    fn set_restir(&mut self, restir: Option<Restir>) {
        self.restir = restir;
    }

    fn set_seed(&mut self, seed: u32) {
        self.seed = seed;
    }

    /// The Vulkan port waits for the Metal evaluation (M7 item 8); until then asking for the cache is an error.
    fn set_nrc(&mut self, nrc: Option<NrcSettings>) -> Result<(), Error> {
        match nrc {
            None => Ok(()),
            Some(_) => Err(Error::Scene(
                "the neural radiance cache is not implemented on Vulkan yet".into(),
            )),
        }
    }

    /// Applies scene edits, redoing only what `pack::UpdatePlan` says (REQ-ACC-003). The pipelines
    /// and descriptors are untouched: descriptor sets are made per `accumulate` from the buffers
    /// held here, so replacing a buffer is enough.
    fn update(&mut self, scene: &Scene, changes: &Changes) -> Result<UpdateReport, Error> {
        let plan = pack::UpdatePlan::new(changes);
        if !changes.is_empty() {
            if changes.geometry || changes.instance_materials || !changes.materials.is_empty() {
                self.has_sss = scene
                    .materials()
                    .iter()
                    .any(|m| m.base.subsurface > 0.0 || m.base.volume_density > 0.0);
            }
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
            self.prev_instances = put(&self.ctx, &prev_inst, STORAGE, "prev instances")?;
        }
        let ctx = self.ctx.clone();
        let size = |n: usize| n * 4;
        if plan.vertices {
            let g = pack::pack_geometry(scene);
            let geometry =
                STORAGE | vk::BufferUsageFlags::ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_KHR;
            let mut up = Upload::new(&ctx);
            let new_positions = up.buffer(&g.positions, geometry, "positions")?;
            let old_positions = std::mem::replace(&mut self.positions, new_positions);
            self.prev_positions = (!plan.full).then_some(old_positions);
            self.uvs = up.buffer(&g.uvs, STORAGE, "uvs")?;
            self.vnormals = up.buffer(&g.vnormals, STORAGE, "vertex normals")?;
            self.vface_sdf = up.buffer(&g.vface_sdf, STORAGE, "vertex face sdf")?;
            report.bytes_uploaded +=
                size(g.positions.len() + g.uvs.len() + g.vnormals.len() + g.vface_sdf.len());
            if plan.full {
                self.indices = up.buffer(&g.indices, geometry, "indices")?;
                report.bytes_uploaded += size(g.indices.len());
            }
            up.flush()?;
            let ids: Vec<usize> = if plan.full {
                (0..g.meshes.len()).collect()
            } else {
                plan.blases.clone()
            };
            let ranges: Vec<pack::MeshRange> = ids.iter().map(|&m| g.meshes[m]).collect();
            // A built structure keeps its own copy of the triangles, so the BLASes of untouched
            // meshes stay valid although the position buffer is a new one.
            let built = accel::build_blases(&ctx, &self.positions, &self.indices, &ranges)?;
            report.blases_built = built.len();
            if plan.full {
                self.blases = built;
                self.meshes = g.meshes;
            } else {
                for (m, b) in ids.into_iter().zip(built) {
                    self.blases[m] = b;
                }
            }
        }
        if plan.materials {
            let mut m = pack::pack_materials(scene, false).map_err(Error::Scene)?;
            report.bytes_uploaded += size(m.materials.len());
            self.materials = put(&ctx, &m.materials, STORAGE, "materials")?;
            self.info.has_translucent = m.has_translucent;
            self.info.has_transmission = m.has_transmission;
            self.info.has_layered = m.has_layered;
            self.info.has_sss = m.has_sss;
            self.has_sss = m.has_sss;
            if m.images != self.texture_images {
                m = pack::pack_materials(scene, true).map_err(Error::Scene)?;
                self.textures = TextureSet::from_scene(&ctx, scene, &m.images)?;
                report.bytes_uploaded += self.textures.uploaded_bytes() + size(m.tex_info.len());
                self.tex_info = put(&ctx, &m.tex_info, STORAGE, "texture info")?;
                self.texture_images = m.images;
            }
        }
        let table = pack::pack_lights(scene);
        if plan.lights {
            report.bytes_uploaded += size(table.lights.len());
            self.lights = put(&ctx, &table.lights, STORAGE, "lights")?;
            self.info.light_count = table.count as u32;
            self.info.sky = table.sky;
            self.info.virtual_light = table.virtual_light;
            self.info.transparent_background = table.transparent_background;
            let key = pack::env_key(scene);
            if key != self.env_key {
                let env = pack::pack_env(scene).map_err(Error::Scene)?;
                report.bytes_uploaded +=
                    size(env.pixels.len() + env.marginal.len() + env.conditional.len());
                self.env_pixels = put(&ctx, &env.pixels, STORAGE, "env pixels")?;
                self.env_marginal = put(&ctx, &env.marginal, STORAGE, "env marginal")?;
                self.env_conditional = put(&ctx, &env.conditional, STORAGE, "env conditional")?;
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
                report.bytes_uploaded += size(e.words.len());
                self.emitters = put(&ctx, &e.words, STORAGE, "emitters")?;
                self.info.emitter_count = e.count();
                bases = Some(e.bases);
            }
            report.bytes_uploaded += size(emit_cdf.len());
            self.emit_cdf = put(&ctx, &emit_cdf, STORAGE, "emitter cdf")?;
            self.info.light_tree_nodes = tree.node_count;
            self.info.distant_light_count = tree.distant_count;
        }
        if plan.instances {
            let bases = match bases {
                Some(b) => b,
                None => pack::pack_emitters(scene).bases,
            };
            let (table, tlas) = pack::pack_instances(scene, &self.meshes, &bases);
            report.bytes_uploaded += size(table.len());
            self.instances = put(&ctx, &table, STORAGE, "instances")?;
            self.info.has_shadow_catcher = scene.has_shadow_catchers();
            if plan.tlas {
                self.tlas = accel::build_tlas(&ctx, &self.blases, &tlas)?;
                report.tlas_built = true;
            }
        }
        if plan.scene_ext {
            let ext = verion_gpu::volume::pack_scene_ext(scene);
            report.bytes_uploaded += size(ext.words.len());
            self.scene_ext = put(&ctx, &ext.words, STORAGE, "scene ext")?;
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
            self.vcm_weights = put(
                &self.ctx,
                &self.vcm_scene.light_weights,
                STORAGE,
                "vcm light weights",
            )?;
        }
        Ok(report)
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
        let pixels = width as u64 * height as u64;
        let lighting = if lighting {
            let len = pixels * readback::LIGHTING_STRIDE as u64 * 4;
            Some(self.ctx.zeroed(len, RESULT, "lighting buffer")?)
        } else {
            None
        };
        Ok(Accumulation {
            ctx: self.ctx.clone(),
            buffer: self
                .ctx
                .zeroed(pixels * 12, RESULT, "accumulation buffer")?,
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
            guide_grid: None,
            guide_read_half: 0,
            gbuffer: None,
        })
    }

    fn accumulate(&self, acc: &mut Accumulation, samples: u32) -> Result<(), Error> {
        let is_vcm = self.integrator == Integrator::Vcm;
        let effective_adaptive = if is_vcm { None } else { self.adaptive };
        let effective_restir = if is_vcm { None } else { self.restir };

        let mut base = pack::base_params(
            &self.info,
            &self.view,
            (acc.width, acc.height),
            acc.lighting.is_some(),
            self.multiscatter,
            effective_adaptive,
            effective_restir,
        );
        pack::apply_path_config(&mut base, self.path_config);
        pack::apply_region(
            &mut base,
            &self.view,
            [self.region[0], self.region[1]],
            [self.region[2], self.region[3]],
        );
        pack::apply_camera_motion(&mut base, self.prev_view.as_ref(), self.shutter_fraction);
        base[43] = self.seed;
        if acc.samples == 0 {
            acc.adaptive = effective_adaptive;
            if acc.restir.as_ref().map(|r| r.1) != effective_restir {
                acc.restir = match effective_restir {
                    Some(r) => {
                        let bytes = acc.pixels() * RESTIR_FLOATS_PER_PIXEL * 4;
                        Some((
                            self.ctx.zeroed(bytes as u64, RESULT, "reservoirs")?,
                            r,
                            bytes,
                        ))
                    }
                    None => None,
                };
                acc.restir_has_prev = false;
            }
        }
        base[99] = u32::from(acc.restir_has_prev);
        acc.restir_has_prev = false;
        if acc.restir.as_ref().map(|r| r.1) != effective_restir {
            return Err(Error::Scene(
                "ReSTIR was switched mid-accumulation; start a new accumulation".into(),
            ));
        }
        if acc.pixel_stats.is_none() && acc.adaptive.is_some() {
            acc.pixel_stats = Some(self.ctx.zeroed(
                acc.pixels() as u64 * 12,
                RESULT,
                "pixel stats",
            )?);
        }
        // The stats count every sample from the first one on, or the means come out wrong.
        if acc.adaptive.is_some() != effective_adaptive.is_some() {
            return Err(Error::Scene(
                "adaptive sampling was switched mid-accumulation; start a new accumulation".into(),
            ));
        }
        if is_vcm {
            self.run_vcm(acc, &base, samples)?;
            acc.samples += samples;
            return Ok(());
        }
        let wavefront = self.integrator == Integrator::Wavefront;
        if wavefront && acc.wavefront.is_none() {
            acc.wavefront = Some(wavefront::Buffers::new(
                &self.ctx,
                acc.pixels(),
                acc.lighting.is_some(),
            )?);
        }

        let guiding_on = self.guiding && !is_vcm && self.restir.is_none();
        if guiding_on && acc.guide_grid.is_none() {
            acc.guide_grid = Some(self.ctx.zeroed(
                verion_gpu::guiding::GUIDE_BYTES as u64,
                STORAGE,
                "path guiding buffer",
            )?);
        }
        if guiding_on {
            let train = acc.samples < 64;
            base[114] = 1u32 | (acc.guide_read_half << 1) | (u32::from(train) << 2);
            base[115] = verion_gpu::guiding::inv_cell_size(self.bounds_extent).to_bits();
        }
        let restir_on = self.restir.is_some();
        let sss_on = self.has_sss;
        let lighting_on = acc.lighting.is_some();
        let deferred_shadow = wavefront
            && !restir_on
            && !sss_on
            && !lighting_on
            && !self.info.has_shadow_catcher
            && self.info.volume_count == 0;

        // The plan: parameter blocks (words 6, 30, 31 and 35 differ) and the dispatches that read them.
        let mut blocks: Vec<[u32; PARAM_WORDS]> = Vec::new();
        let mut steps: Vec<Step> = Vec::new();
        if wavefront {
            let adaptive = base[32] != 0;
            let max_depth = self.path_config.max_depth.clamp(1, MAX_DEPTH_CAP) as usize;
            for k in 0..samples {
                for depth in 0..max_depth {
                    let mut b = base;
                    b[6] = acc.samples + k;
                    b[30] = depth as u32;
                    b[31] = acc.width * acc.height;
                    let main_block = blocks.len();
                    blocks.push(b);
                    let shadow_block = if deferred_shadow {
                        let mut bs = b;
                        bs[30] = 0x8000_0000 | (depth as u32);
                        let idx = blocks.len();
                        blocks.push(bs);
                        idx
                    } else {
                        main_block
                    };
                    steps.extend(
                        Stage::of_depth_with_shadow(depth, adaptive, deferred_shadow).map(|s| {
                            Step {
                                stage: Some(s),
                                block: if s == Stage::ShadowArgs {
                                    shadow_block
                                } else {
                                    main_block
                                },
                                depth,
                            }
                        }),
                    );
                }
            }
        } else {
            let mut k = 0;
            while k < samples {
                let mut b = base;
                b[6] = acc.samples + k;
                // ReSTIR reads other pixels' last frame, so each dispatch is one sample.
                b[35] = (samples - k).min(if acc.restir.is_some() {
                    1
                } else {
                    SAMPLES_PER_DISPATCH
                });
                k += b[35];
                blocks.push(b);
                steps.push(Step {
                    stage: None,
                    block: blocks.len() - 1,
                    depth: 0,
                });
            }
        }
        if steps.is_empty() {
            return Ok(());
        }

        let stride = align_up((PARAM_WORDS * 4) as u64, self.ctx.0.info.storage_alignment);
        let mut params = Buffer::new(
            &self.ctx,
            stride * blocks.len() as u64,
            STORAGE,
            MemoryLocation::CpuToGpu,
            "parameter blocks",
        )?;
        for (i, b) in blocks.iter().enumerate() {
            let at = i * stride as usize;
            params.mapped()[at..at + PARAM_WORDS * 4].copy_from_slice(bytes_of(b));
        }

        let desc = Descriptors::new(&self.ctx, 10)?;
        let path = self.path_resources(acc, &params);
        let spec = PipelineSpec {
            restir: restir_on,
            sss: sss_on,
            lighting: lighting_on,
            transmission: self.info.has_transmission,
            layered: self.info.has_layered,
            alpha: self.info.has_translucent,
            deferred_shadow,
            volumes: self.info.volume_count > 0,
            shader_graph: self.info.shader_graph_count > 0,
        };
        let key = spec.key();
        let mega_pipe = if wavefront {
            None
        } else {
            let mut map = self.pathtrace.borrow_mut();
            let p = if let Some(existing) = map.get(&key) {
                Rc::clone(existing)
            } else {
                let built = Rc::new(Pipeline::new_spec(
                    &self.ctx,
                    "pathtrace",
                    spirv("pathtrace"),
                    &[PARAMS_BINDING],
                    spec,
                )?);
                map.insert(key, Rc::clone(&built));
                built
            };
            Some(p)
        };
        let mut mega_set = vk::DescriptorSet::null();
        // Per queue parity, then per stage (args, extend, shade, shadow); the select set is apart.
        let mut wf_sets = [[vk::DescriptorSet::null(); 4]; 2];
        let mut select_set = vk::DescriptorSet::null();
        let wf_pipes = if wavefront {
            let mut map = self.wavefront.borrow_mut();
            let p = if let Some(existing) = map.get(&key) {
                Rc::clone(existing)
            } else {
                let built = Rc::new(wavefront::Pipelines::new(&self.ctx, spec)?);
                map.insert(key, Rc::clone(&built));
                built
            };
            Some(p)
        } else {
            None
        };
        let guide_buf = acc.guide_grid.as_ref().unwrap_or(&self.dummy);
        if let (Some(p), Some(w)) = (wf_pipes.as_ref(), acc.wavefront.as_ref()) {
            for (parity, sets) in wf_sets.iter_mut().enumerate() {
                let r = wf_resources(
                    &path,
                    w,
                    parity,
                    &w.queues[1 - parity],
                    guide_buf,
                    &self.scene_ext,
                );
                *sets = [
                    desc.set(&p.args, &r)?,
                    desc.set(&p.extend, &r)?,
                    desc.set(&p.shade, &r)?,
                    desc.set(&p.shadow, &r)?,
                ];
            }
            // wf_select fills the depth-0 queue, which depth 0 then reads as its input.
            select_set = desc.set(
                &p.select,
                &wf_resources(&path, w, 0, &w.queues[0], guide_buf, &self.scene_ext),
            )?;
        } else {
            let mut mega_res = path.clone();
            mega_res.push((19, Res::Buffer(guide_buf)));
            mega_res.push((20, Res::Buffer(&self.scene_ext)));
            mega_set = desc.set(
                mega_pipe
                    .as_deref()
                    .expect("the megakernel runs without the wavefront"),
                &mega_res,
            )?;
        }

        let pipe_and_set = |s: &Step| -> (&Pipeline, vk::DescriptorSet) {
            let parity = s.depth % 2;
            match (s.stage, wf_pipes.as_deref()) {
                (Some(Stage::Select), Some(p)) => (&p.select, select_set),
                (Some(Stage::Args | Stage::ShadowArgs), Some(p)) => (&p.args, wf_sets[parity][0]),
                (Some(Stage::Extend), Some(p)) => (&p.extend, wf_sets[parity][1]),
                (Some(Stage::Shade), Some(p)) => (&p.shade, wf_sets[parity][2]),
                (Some(Stage::Shadow), Some(p)) => (&p.shadow, wf_sets[parity][3]),
                _ => (
                    mega_pipe
                        .as_deref()
                        .expect("the megakernel runs without the wavefront"),
                    mega_set,
                ),
            }
        };

        let period = self.ctx.0.info.timestamp_period_ns;
        let timed = self.stage_timing && wavefront && period.is_some();
        let queries = if timed { 2 * steps.len() } else { 2 } as u32;
        let device = &self.ctx.0.device;
        // SAFETY: destroyed below, after the submission has completed.
        let pool = match period {
            Some(_) => Some(unsafe {
                device.create_query_pool(
                    &vk::QueryPoolCreateInfo::default()
                        .query_type(vk::QueryType::TIMESTAMP)
                        .query_count(queries),
                    None,
                )?
            }),
            None => None,
        };
        let wall = Instant::now();
        let (w, h) = (acc.width, acc.height);
        let ran = self.ctx.submit(|d, cmd| {
            let stamp = |stage, q| {
                if let Some(pool) = pool {
                    // SAFETY: `q` is below the pool's query count and was reset above.
                    unsafe { d.cmd_write_timestamp(cmd, stage, pool, q) };
                }
            };
            // SAFETY: the pipelines, sets and buffers outlive the submission, which is waited for;
            // dynamic offsets stay inside the parameter buffer.
            unsafe {
                if let Some(pool) = pool {
                    d.cmd_reset_query_pool(cmd, pool, 0, queries);
                }
                if !timed {
                    stamp(vk::PipelineStageFlags::TOP_OF_PIPE, 0);
                }
                for (i, s) in steps.iter().enumerate() {
                    let (pipe, set) = pipe_and_set(s);
                    if timed {
                        stamp(vk::PipelineStageFlags::TOP_OF_PIPE, 2 * i as u32);
                    }
                    d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipe.raw);
                    if pipe.has_set1 {
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipe.layout,
                            0,
                            &[set, self.textures.set],
                            &[(s.block as u64 * stride) as u32],
                        );
                    } else {
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipe.layout,
                            0,
                            &[set],
                            &[(s.block as u64 * stride) as u32],
                        );
                    }
                    match (s.stage, acc.wavefront.as_ref()) {
                        (None | Some(Stage::Select), _) => {
                            d.cmd_dispatch(cmd, groups(w, 8), groups(h, 8), 1)
                        }
                        (Some(Stage::Args | Stage::ShadowArgs), _) => d.cmd_dispatch(cmd, 1, 1, 1),
                        (Some(Stage::Shadow), Some(wf)) => d.cmd_dispatch_indirect(
                            cmd,
                            wf.args.raw,
                            SHADOW_ARGS_BYTE_OFFSET as u64,
                        ),
                        (_, Some(wf)) => {
                            d.cmd_dispatch_indirect(cmd, wf.args.raw, 12 * s.depth as u64)
                        }
                        _ => unreachable!("wavefront stages have wavefront buffers"),
                    }
                    if timed {
                        stamp(vk::PipelineStageFlags::BOTTOM_OF_PIPE, 2 * i as u32 + 1);
                    }
                    // Each dispatch reads what the one before wrote: sums, queues, counts and
                    // the indirect arguments. The transfer bit covers the readbacks after it.
                    d.cmd_pipeline_barrier(
                        cmd,
                        vk::PipelineStageFlags::COMPUTE_SHADER,
                        vk::PipelineStageFlags::COMPUTE_SHADER
                            | vk::PipelineStageFlags::DRAW_INDIRECT
                            | vk::PipelineStageFlags::TRANSFER,
                        vk::DependencyFlags::empty(),
                        &[vk::MemoryBarrier::default()
                            .src_access_mask(vk::AccessFlags::SHADER_WRITE)
                            .dst_access_mask(
                                vk::AccessFlags::SHADER_READ
                                    | vk::AccessFlags::SHADER_WRITE
                                    | vk::AccessFlags::INDIRECT_COMMAND_READ
                                    | vk::AccessFlags::TRANSFER_READ,
                            )],
                        &[],
                        &[],
                    );
                }
                if !timed {
                    stamp(vk::PipelineStageFlags::BOTTOM_OF_PIPE, 1);
                }
            }
        });
        let stamps = match (ran, pool) {
            (Ok(()), Some(pool)) => {
                let mut t = vec![0u64; queries as usize];
                // SAFETY: the submission has completed; the pool has `queries` results.
                let got = unsafe {
                    device.get_query_pool_results(
                        pool,
                        0,
                        &mut t,
                        vk::QueryResultFlags::TYPE_64 | vk::QueryResultFlags::WAIT,
                    )
                };
                got.map(|()| Some(t))
            }
            (Ok(()), None) => Ok(None),
            (Err(e), _) => {
                if let Some(pool) = pool {
                    // SAFETY: the submission failed or was waited for.
                    unsafe { device.destroy_query_pool(pool, None) };
                }
                return Err(e);
            }
        };
        if let Some(pool) = pool {
            // SAFETY: the submission has completed.
            unsafe { device.destroy_query_pool(pool, None) };
        }
        match (stamps?, period) {
            (Some(t), Some(ns)) => {
                let bits = self.ctx.0.info.timestamp_bits;
                let mask = if bits >= 64 {
                    u64::MAX
                } else {
                    (1u64 << bits) - 1
                };
                let seconds =
                    |a: usize, b: usize| (t[b].wrapping_sub(t[a]) & mask) as f64 * ns * 1e-9;
                if timed {
                    for (i, s) in steps.iter().enumerate() {
                        let dt = seconds(2 * i, 2 * i + 1);
                        acc.gpu_seconds += dt;
                        let slot = s.stage.map_or(0, Stage::timing_slot);
                        acc.stage_seconds.get_or_insert([0.0; 2])[slot] += dt;
                    }
                } else {
                    acc.gpu_seconds += seconds(0, 1);
                }
            }
            // No timestamps on this queue: the wall time of the submission stands in.
            _ => acc.gpu_seconds += wall.elapsed().as_secs_f64(),
        }
        acc.samples += samples;
        if guiding_on && acc.samples <= 64 {
            let resolve_pipe = self
                .guide_resolve
                .get_or_init(|| {
                    Pipeline::new(
                        &self.ctx,
                        "guide_resolve",
                        spirv("guide_resolve"),
                        None,
                        false,
                        false,
                        false,
                    )
                })
                .as_ref()
                .map_err(Clone::clone)?;
            let gparams: [u32; verion_gpu::guiding::GUIDE_RESOLVE_PARAMS_WORDS] =
                [acc.guide_read_half ^ 1, acc.guide_read_half, 12, 0];
            let gp_buf = put(&self.ctx, &gparams, STORAGE, "guide resolve params")?;
            let g_buf = acc.guide_grid.as_ref().expect("guide grid allocated");
            let rdesc = Descriptors::new(&self.ctx, 1)?;
            let rset = rdesc.set(
                resolve_pipe,
                &[(0, Res::Buffer(&gp_buf)), (1, Res::Buffer(g_buf))],
            )?;
            self.ctx.submit(|d, cmd| unsafe {
                d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, resolve_pipe.raw);
                d.cmd_bind_descriptor_sets(
                    cmd,
                    vk::PipelineBindPoint::COMPUTE,
                    resolve_pipe.layout,
                    0,
                    &[rset],
                    &[],
                );
                d.cmd_dispatch(
                    cmd,
                    groups(verion_gpu::guiding::GUIDE_CELLS as u32, 64),
                    1,
                    1,
                );
            })?;
        }
        Ok(())
    }

    fn render_normals(&self, width: u32, height: u32) -> Result<Vec<[f32; 3]>, Error> {
        if width == 0 || height == 0 {
            return Err(Error::Scene("image size must be non-zero".into()));
        }
        let camera = self.camera_buffer(width, height)?;
        let pixels = width as usize * height as usize;
        let out = self.ctx.zeroed(pixels as u64 * 12, RESULT, "normals")?;
        self.run_once(
            &self.normals,
            &[
                (0, Res::Accel(self.tlas.raw)),
                (1, Res::Buffer(&self.positions)),
                (2, Res::Buffer(&self.indices)),
                (3, Res::Buffer(&self.instances)),
                (4, Res::Buffer(&camera)),
                (5, Res::Buffer(&out)),
                (6, Res::Buffer(&self.vnormals)),
            ],
            (width, height),
        )?;
        let data = self.ctx.read_f32(&out, pixels * 3)?;
        Ok(data.as_chunks::<3>().0.to_vec())
    }

    fn render_aovs(&self, width: u32, height: u32) -> Result<Aovs, Error> {
        if width == 0 || height == 0 {
            return Err(Error::Scene("image size must be non-zero".into()));
        }
        let camera = self.camera_buffer(width, height)?;
        let pixels = width as usize * height as usize;
        let albedo_depth = self
            .ctx
            .zeroed(pixels as u64 * 16, RESULT, "albedo and depth")?;
        let ids = self.ctx.zeroed(pixels as u64 * 4, RESULT, "object ids")?;
        let material_ids = self.ctx.zeroed(pixels as u64 * 4, RESULT, "material ids")?;
        let coverage = self.ctx.zeroed(pixels as u64 * 4, RESULT, "coverage")?;
        self.run_once(
            &self.aov,
            &[
                (0, Res::Accel(self.tlas.raw)),
                (1, Res::Buffer(&self.positions)),
                (2, Res::Buffer(&self.indices)),
                (3, Res::Buffer(&self.instances)),
                (4, Res::Buffer(&camera)),
                (5, Res::Buffer(&self.materials)),
                (6, Res::Buffer(&self.uvs)),
                (7, Res::Buffer(&albedo_depth)),
                (8, Res::Buffer(&ids)),
                (9, Res::Buffer(&material_ids)),
                (10, Res::Buffer(&coverage)),
            ],
            (width, height),
        )?;
        let ad = self.ctx.read_f32(&albedo_depth, pixels * 4)?;
        let ad = ad.as_chunks::<4>().0;
        Ok(Aovs {
            albedo: ad.iter().map(|p| [p[0], p[1], p[2]]).collect(),
            depth: ad.iter().map(|p| p[3]).collect(),
            object_id: self.ctx.read_u32(&ids, pixels)?,
            material_id: self.ctx.read_u32(&material_ids, pixels)?,
            coverage: self.ctx.read_f32(&coverage, pixels)?,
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
        let camera = self.gbuffer_camera_buffer(width, height)?;
        let pixels = width as usize * height as usize;
        let normals_out = self.ctx.zeroed(pixels as u64 * 12, RESULT, "normals")?;
        let albedo_depth = self
            .ctx
            .zeroed(pixels as u64 * 16, RESULT, "albedo and depth")?;
        let ids = self.ctx.zeroed(pixels as u64 * 4, RESULT, "object ids")?;
        let material_ids = self.ctx.zeroed(pixels as u64 * 4, RESULT, "material ids")?;
        let coverage = self.ctx.zeroed(pixels as u64 * 4, RESULT, "coverage")?;
        let motion_out = self.ctx.zeroed(pixels as u64 * 8, RESULT, "motion")?;
        let uv_sdf_out = self.ctx.zeroed(pixels as u64 * 12, RESULT, "uv and sdf")?;
        let tangent_out = self.ctx.zeroed(pixels as u64 * 12, RESULT, "tangents")?;
        let prev_pos = self.prev_positions.as_ref().unwrap_or(&self.positions);
        self.run_once(
            &self.gbuffer,
            &[
                (0, Res::Accel(self.tlas.raw)),
                (1, Res::Buffer(&self.positions)),
                (2, Res::Buffer(&self.indices)),
                (3, Res::Buffer(&self.instances)),
                (4, Res::Buffer(&camera)),
                (5, Res::Buffer(&self.materials)),
                (6, Res::Buffer(&self.uvs)),
                (7, Res::Buffer(&self.vnormals)),
                (8, Res::Buffer(&normals_out)),
                (9, Res::Buffer(&albedo_depth)),
                (10, Res::Buffer(&ids)),
                (11, Res::Buffer(&material_ids)),
                (12, Res::Buffer(&coverage)),
                (13, Res::Buffer(prev_pos)),
                (14, Res::Buffer(&self.prev_instances)),
                (15, Res::Buffer(&motion_out)),
                (16, Res::Buffer(&self.vface_sdf)),
                (17, Res::Buffer(&uv_sdf_out)),
                (18, Res::Buffer(&tangent_out)),
            ],
            (width, height),
        )?;
        let ns = self.ctx.read_f32(&normals_out, pixels * 3)?;
        let ad = self.ctx.read_f32(&albedo_depth, pixels * 4)?;
        let ad = ad.as_chunks::<4>().0;
        let mot = self.ctx.read_f32(&motion_out, pixels * 2)?;
        let uvsdf = self.ctx.read_f32(&uv_sdf_out, pixels * 3)?;
        let uvsdf = uvsdf.as_chunks::<3>().0;
        let tans = self.ctx.read_f32(&tangent_out, pixels * 3)?;
        Ok((
            ns.as_chunks::<3>().0.to_vec(),
            Aovs {
                albedo: ad.iter().map(|p| [p[0], p[1], p[2]]).collect(),
                depth: ad.iter().map(|p| p[3]).collect(),
                object_id: self.ctx.read_u32(&ids, pixels)?,
                material_id: self.ctx.read_u32(&material_ids, pixels)?,
                coverage: self.ctx.read_f32(&coverage, pixels)?,
                motion: mot.as_chunks::<2>().0.to_vec(),
                uv: uvsdf.iter().map(|p| [p[0], p[1]]).collect(),
                face_sdf: uvsdf.iter().map(|p| p[2]).collect(),
                tangent: tans.as_chunks::<3>().0.to_vec(),
            },
        ))
    }

    fn ensure_gbuffer(&self, acc: &mut Accumulation) -> Result<(Vec<[f32; 3]>, Aovs), Error> {
        self.ensure_gbuffer_gpu(acc)?;
        let pixels = acc.pixels();
        acc.gbuffer.as_ref().unwrap().read_host(&self.ctx, pixels)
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
}
