//! Aerion Vulkan Renderer:
//! - A1: Raster Visibility Buffer (Negative Viewport Height, static VkRenderPass), Compute Resolve,
//!   and Hardware RayQuery Direct Lighting
//! - A2: Verion-shared GPU Stylization & PostProcess (`stylize.slang`, `postprocess.slang`)
//! - A3: Texture-packed SVGF Temporal Stabilization, Edge-Avoiding À-Trous, Joint-Bilateral
//!   Upsampling, and Fused `upsample_stylize`
//! - A4: Hybrid Dynamic GI & Reflections + Spatial Hash Grid Radiance Cache + GTAO
//! - A5: GPU-driven Indirect Draw + 6-plane Frustum & 2-dispatch 5-mip Hi-Z Occlusion Culling

use std::{cell::OnceCell, collections::HashMap};

use aerion_core::{
    CompiledGraph, CullStats, FrameTimings, PassId, PassKind, RenderGraph, RenderOptions,
    ResourceId, ResourceKind, TextureFormat, halton_jitter,
};
use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu::{
    Aovs, LightingAovs,
    pack::View,
    stylize::{self, STYLIZE_PARAM_WORDS},
};
use verion_gpu_vulkan::{Buffer, Error, VulkanContext};
use verion_scene::Scene;

use crate::{
    VulkanGraphExecutor, VulkanRenderScene,
    image::{Image, copy_image, memory_barrier},
    pipeline::{ComputePipeline, Res, VBufferPipeline},
    shaders, upload_device,
};

const CULL_PARAM_WORDS: usize = 48;
const RESOLVE_PARAM_WORDS: usize = 60;
const GI_PARAM_WORDS: usize = 60;
const GI_HASH_CAPACITY: u32 = 262_144;
const LIGHTING_STRIDE: usize = 89;

const SSBO_RW: vk::BufferUsageFlags = vk::BufferUsageFlags::from_raw(
    vk::BufferUsageFlags::STORAGE_BUFFER.as_raw()
        | vk::BufferUsageFlags::TRANSFER_SRC.as_raw()
        | vk::BufferUsageFlags::TRANSFER_DST.as_raw(),
);

#[repr(C)]
#[derive(Clone, Copy)]
struct VBufCameraUniform {
    view_proj: [[f32; 4]; 4],
    has_translucent: u32,
    _pad: [u32; 3],
}

#[derive(Clone, Copy, PartialEq, Eq)]
struct GraphKey {
    width: u32,
    height: u32,
    low_w: u32,
    low_h: u32,
    cull: bool,
    gi: bool,
    rc_gi: bool,
    restir_di: bool,
    temporal: bool,
    atrous: bool,
    upscale: bool,
    compose: bool,
    stylized: bool,
    post: bool,
}

struct FrameGraph {
    key: GraphKey,
    compiled: CompiledGraph,
    depth: ResourceId,
    vbuf: ResourceId,
    p_cull: Option<PassId>,
    p_vis: PassId,
    p_hiz: Option<PassId>,
    p_gbuf: Option<PassId>,
    p_resolve: PassId,
    p_rc_restir_init: Option<PassId>,
    p_rc_restir_spatial: Option<PassId>,
    p_gi_trace: Option<PassId>,
    p_rc_place: Option<PassId>,
    p_rc_world_mark: Option<PassId>,
    p_rc_world_trace: Option<PassId>,
    p_rc_world_filter: Option<PassId>,
    p_rc_probe_pdf: Option<PassId>,
    p_rc_trace: Option<PassId>,
    p_rc_filter: Option<PassId>,
    p_rc_sh: Option<PassId>,
    p_rc_gather: Option<PassId>,
    p_rc_gather_spec: Option<PassId>,
    p_gi_cache: Option<PassId>,
    p_temporal: Option<PassId>,
    p_atrous: Option<PassId>,
    p_upsample: Option<PassId>,
    p_stylize: Option<PassId>,
    p_post: Option<PassId>,
}

struct CachedFramebuffer {
    ctx: VulkanContext,
    raw: vk::Framebuffer,
    vbuf_view: vk::ImageView,
    depth_view: vk::ImageView,
    width: u32,
    height: u32,
}

impl Drop for CachedFramebuffer {
    fn drop(&mut self) {
        // SAFETY: previous submission waited on its fence before dropping.
        unsafe { self.ctx.device().destroy_framebuffer(self.raw, None) };
    }
}

struct HiZPyramid {
    image: Image,
    mips: Vec<(u32, u32)>,
    width: u32,
    height: u32,
}

impl HiZPyramid {
    fn allocate(ctx: &VulkanContext, screen_w: u32, screen_h: u32) -> Result<Self, Error> {
        let width = (screen_w / 2).max(1).next_power_of_two().min(512);
        let height = (screen_h / 2).max(1).next_power_of_two().min(256);
        let mip_count = width.max(height).ilog2() + 1;
        let image = Image::new(
            ctx,
            width,
            height,
            mip_count,
            vk::Format::R32_SFLOAT,
            vk::ImageUsageFlags::SAMPLED | vk::ImageUsageFlags::STORAGE,
            "aerion hiz pyramid",
        )?;
        let mut mips = Vec::with_capacity(mip_count as usize);
        for level in 0..mip_count {
            mips.push(((width >> level).max(1), (height >> level).max(1)));
        }
        Ok(Self {
            image,
            mips,
            width,
            height,
        })
    }
}

struct GbufSet {
    normals: Buffer,
    albedo_depth: Buffer,
    object_ids: Buffer,
    material_ids: Buffer,
    coverage: Buffer,
    motion: Buffer,
    uv_sdf: Buffer,
    tangents: Buffer,
    tex_guide: Image,
    tex_ids: Image,
}

impl GbufSet {
    fn allocate(ctx: &VulkanContext, width: u32, height: u32) -> Result<Self, Error> {
        let pixels = (width.max(1) as u64) * (height.max(1) as u64);
        Ok(Self {
            normals: alloc_gpu_buf(ctx, pixels * 3 * 4, "aerion gbuf normals")?,
            albedo_depth: alloc_gpu_buf(ctx, pixels * 4 * 4, "aerion gbuf albedo_depth")?,
            object_ids: alloc_gpu_buf(ctx, pixels * 4, "aerion gbuf object_ids")?,
            material_ids: alloc_gpu_buf(ctx, pixels * 4, "aerion gbuf material_ids")?,
            coverage: alloc_gpu_buf(ctx, pixels * 4, "aerion gbuf coverage")?,
            motion: alloc_gpu_buf(ctx, pixels * 2 * 4, "aerion gbuf motion")?,
            uv_sdf: alloc_gpu_buf(ctx, pixels * 3 * 4, "aerion gbuf uv_sdf")?,
            tangents: alloc_gpu_buf(ctx, pixels * 3 * 4, "aerion gbuf tangents")?,
            tex_guide: alloc_rw_image(
                ctx,
                vk::Format::R16G16B16A16_SFLOAT,
                width,
                height,
                "guide",
            )?,
            tex_ids: alloc_rw_image(ctx, vk::Format::R32G32_UINT, width, height, "ids")?,
        })
    }
}

struct IrradTextures {
    direct: Image,
    indirect: Image,
    spec: Image,
    moments: Image,
}

impl IrradTextures {
    fn allocate(ctx: &VulkanContext, width: u32, height: u32) -> Result<Self, Error> {
        let f = vk::Format::R16G16B16A16_SFLOAT;
        Ok(Self {
            direct: alloc_rw_image(ctx, f, width, height, "irrad direct")?,
            indirect: alloc_rw_image(ctx, f, width, height, "irrad indirect")?,
            spec: alloc_rw_image(ctx, f, width, height, "irrad spec")?,
            moments: alloc_rw_image(ctx, f, width, height, "irrad moments")?,
        })
    }
}

struct InternalSlot {
    gbuf: GbufSet,
    hist: Option<IrradTextures>,
}

struct FrameOutputs {
    width: u32,
    height: u32,
    low_w: u32,
    low_h: u32,
    write_lighting: bool,
    temporal_enabled: bool,
    stylized: bool,
    post: bool,
    raw_beauty: Buffer,
    raw_lighting: Buffer,
    raw_direct: Image,
    raw_indirect: Image,
    raw_spec: Image,
    raw_emissive: Image,
    /// 1x1 placeholder sampled image used when `gi_trace` has no previous temporal history so
    /// `prevIndirect`/`prevSpec` never alias `texIndirectOut`/`texSpecOut` in different layouts.
    dummy_tex: Image,
    slots: Vec<InternalSlot>,
    atrous: Option<[IrradTextures; 2]>,
    native_gbuf: Option<GbufSet>,
    final_beauty: Buffer,
    final_lighting: Buffer,
    out_color: Buffer,
    out_beauty: Buffer,
    hiz: HiZPyramid,
}

impl FrameOutputs {
    #[allow(clippy::too_many_arguments)]
    fn allocate(
        ctx: &VulkanContext,
        width: u32,
        height: u32,
        low_w: u32,
        low_h: u32,
        need_lighting: bool,
        temporal_enabled: bool,
        stylized: bool,
        post: bool,
    ) -> Result<Self, Error> {
        let hi_px = (width.max(1) as u64) * (height.max(1) as u64);
        let lo_px = (low_w.max(1) as u64) * (low_h.max(1) as u64);
        let upscaling = low_w != width || low_h != height;
        let compose = temporal_enabled || upscaling;

        let lo_lit_bytes = if need_lighting {
            lo_px * (LIGHTING_STRIDE as u64) * 4
        } else {
            4
        };
        let hi_lit_bytes = if upscaling && need_lighting && !stylized {
            hi_px * (LIGHTING_STRIDE as u64) * 4
        } else {
            4
        };

        let raw_beauty = alloc_gpu_buf(ctx, lo_px * 3 * 4, "aerion raw_beauty")?;
        let raw_lighting = ctx.zeroed(lo_lit_bytes, SSBO_RW, "aerion raw_lighting")?;
        let f = vk::Format::R16G16B16A16_SFLOAT;
        let raw_direct = alloc_rw_image(ctx, f, low_w, low_h, "aerion raw_direct")?;
        let raw_indirect = alloc_rw_image(ctx, f, low_w, low_h, "aerion raw_indirect")?;
        let raw_spec = alloc_rw_image(ctx, f, low_w, low_h, "aerion raw_spec")?;
        let raw_emissive = alloc_rw_image(ctx, f, low_w, low_h, "aerion raw_emissive")?;
        let dummy_tex = alloc_rw_image(ctx, f, 1, 1, "aerion dummy_tex")?;

        let n_slots = if temporal_enabled { 2 } else { 1 };
        let mut slots = Vec::with_capacity(n_slots);
        for _ in 0..n_slots {
            slots.push(InternalSlot {
                gbuf: GbufSet::allocate(ctx, low_w, low_h)?,
                hist: if temporal_enabled {
                    Some(IrradTextures::allocate(ctx, low_w, low_h)?)
                } else {
                    None
                },
            });
        }
        let atrous = if temporal_enabled {
            Some([
                IrradTextures::allocate(ctx, low_w, low_h)?,
                IrradTextures::allocate(ctx, low_w, low_h)?,
            ])
        } else {
            None
        };
        let native_gbuf = if upscaling {
            Some(GbufSet::allocate(ctx, width, height)?)
        } else {
            None
        };
        let final_beauty = alloc_gpu_buf(
            ctx,
            if compose { hi_px * 3 * 4 } else { 4 },
            "aerion final_beauty",
        )?;
        let final_lighting = alloc_gpu_buf(ctx, hi_lit_bytes, "aerion final_lighting")?;
        let sty_bytes = if stylized && post { hi_px * 3 * 4 } else { 4 };
        let post_bytes = if post || stylized { hi_px * 3 * 4 } else { 4 };
        let out_color = alloc_gpu_buf(ctx, sty_bytes, "aerion out_color")?;
        let out_beauty = alloc_gpu_buf(ctx, post_bytes, "aerion out_beauty")?;

        Ok(Self {
            width,
            height,
            low_w,
            low_h,
            write_lighting: need_lighting,
            temporal_enabled,
            stylized,
            post,
            raw_beauty,
            raw_lighting,
            raw_direct,
            raw_indirect,
            raw_spec,
            raw_emissive,
            dummy_tex,
            slots,
            atrous,
            native_gbuf,
            final_beauty,
            final_lighting,
            out_color,
            out_beauty,
            hiz: HiZPyramid::allocate(ctx, width, height)?,
        })
    }
}

struct StylizePipelines {
    ambient: ComputePipeline,
    ambient_tex: ComputePipeline,
    stylize: ComputePipeline,
    upsample_stylize: ComputePipeline,
    bloom_h: ComputePipeline,
    postprocess: ComputePipeline,
}

impl StylizePipelines {
    fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        Ok(Self {
            ambient: ComputePipeline::new(
                ctx,
                "stylize_ambient",
                verion_gpu_vulkan::spirv("stylize_ambient"),
                &[],
            )?,
            ambient_tex: ComputePipeline::new(
                ctx,
                "stylize_ambient_tex",
                shaders::spirv("stylize_ambient_tex"),
                &[],
            )?,
            stylize: ComputePipeline::new(
                ctx,
                "stylize",
                verion_gpu_vulkan::spirv("stylize"),
                &[],
            )?,
            upsample_stylize: ComputePipeline::new(
                ctx,
                "upsample_stylize",
                shaders::spirv("upsample_stylize"),
                &[],
            )?,
            bloom_h: ComputePipeline::new(
                ctx,
                "bloom_h",
                verion_gpu_vulkan::spirv("bloom_h"),
                &[],
            )?,
            postprocess: ComputePipeline::new(
                ctx,
                "postprocess",
                verion_gpu_vulkan::spirv("postprocess"),
                &[],
            )?,
        })
    }
}

struct TemporalPipelines {
    gbuffer: ComputePipeline,
    temporal: ComputePipeline,
    atrous: ComputePipeline,
    upsample: ComputePipeline,
}

impl TemporalPipelines {
    fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        Ok(Self {
            gbuffer: ComputePipeline::new(
                ctx,
                "resolve_gbuffer",
                shaders::spirv("resolve_gbuffer"),
                &[],
            )?,
            temporal: ComputePipeline::new(
                ctx,
                "svgf_temporal",
                shaders::spirv("svgf_temporal"),
                &[],
            )?,
            atrous: ComputePipeline::new(ctx, "svgf_atrous", shaders::spirv("svgf_atrous"), &[])?,
            upsample: ComputePipeline::new(
                ctx,
                "upsample_lighting",
                shaders::spirv("upsample_lighting"),
                &[],
            )?,
        })
    }
}

struct GiPipelines {
    trace: ComputePipeline,
    cache_resolve: ComputePipeline,
}

impl GiPipelines {
    fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        Ok(Self {
            trace: ComputePipeline::new(ctx, "gi_trace", shaders::spirv("gi_trace"), &[])?,
            cache_resolve: ComputePipeline::new(
                ctx,
                "gi_cache_resolve",
                shaders::spirv("gi_cache_resolve"),
                &[],
            )?,
        })
    }
}

struct CullPipelines {
    cull: ComputePipeline,
    hiz: ComputePipeline,
}

impl CullPipelines {
    fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        Ok(Self {
            cull: ComputePipeline::new(ctx, "cull_indirect", shaders::spirv("cull_indirect"), &[])?,
            hiz: ComputePipeline::new(
                ctx,
                "hiz_downsample",
                shaders::spirv("hiz_downsample"),
                &[],
            )?,
        })
    }
}

struct GiCacheBuffers {
    keys: Buffer,
    accum: Buffer,
    radiance: Buffer,
}

impl GiCacheBuffers {
    fn allocate(ctx: &VulkanContext) -> Result<Self, Error> {
        let cap = u64::from(GI_HASH_CAPACITY);
        Ok(Self {
            keys: ctx.zeroed(cap * 4, SSBO_RW, "aerion gi hash_keys")?,
            accum: ctx.zeroed(cap * 4 * 4, SSBO_RW, "aerion gi hash_accum")?,
            radiance: ctx.zeroed(cap * 4 * 4, SSBO_RW, "aerion gi hash_radiance")?,
        })
    }
}

struct StylizeTables {
    stylization_rev: u64,
    materials_rev: u64,
    headers: Buffer,
    layers: Buffer,
    data: Buffer,
    tex_info: Buffer,
    texels: Buffer,
    ambient_sums: Buffer,
    ambient_bytes: u64,
    needs_ambient: bool,
    needs_outline: bool,
    needs_uv_sdf_tangent: bool,
}

impl StylizeTables {
    fn from_scene(ctx: &VulkanContext, scene: &Scene) -> Result<Self, Error> {
        let rev = scene.revisions();
        let p = stylize::pack_stylize(scene);
        let ambient_words = 8 * (p.material_count.max(1) as u64) * 6;
        let ambient_bytes = ambient_words * 4;
        let ambient_sums = ctx.zeroed(ambient_bytes, SSBO_RW, "aerion ambient_sums")?;
        Ok(Self {
            stylization_rev: rev.stylization,
            materials_rev: rev.material,
            headers: upload_device(ctx, &p.headers, SSBO_RW, "aerion sty headers")?,
            layers: upload_device(ctx, &p.layers, SSBO_RW, "aerion sty layers")?,
            data: upload_device(ctx, &p.data, SSBO_RW, "aerion sty data")?,
            tex_info: upload_device(ctx, &p.tex_info, SSBO_RW, "aerion sty tex_info")?,
            texels: upload_device(ctx, &p.texels, SSBO_RW, "aerion sty texels")?,
            ambient_sums,
            ambient_bytes,
            needs_ambient: p.needs_ambient,
            needs_outline: p.needs_outline,
            needs_uv_sdf_tangent: p.needs_uv_sdf_tangent,
        })
    }
}

#[derive(Clone, Copy)]
enum InternalIrradSource {
    Raw,
    Hist(usize),
    Atrous(usize),
}

/// Real-time Vulkan renderer executing Aerion's Visibility Buffer + Compute Resolve + Hardware
/// RayQuery direct lighting + Hybrid GI + SVGF Temporal Stabilization + Joint-Bilateral Upsampling
/// + Verion-shared Stylization & PostProcess pipeline.
pub struct AerionRenderer {
    ctx: VulkanContext,
    executor: VulkanGraphExecutor,
    vbuf_pipe: VBufferPipeline,
    framebuffer: Option<CachedFramebuffer>,
    resolve_pipe_phys: ComputePipeline,
    resolve_pipe_lit: ComputePipeline,
    stylize_pipes: OnceCell<Result<StylizePipelines, Error>>,
    temporal_pipes: OnceCell<Result<TemporalPipelines, Error>>,
    gi_pipes: OnceCell<Result<GiPipelines, Error>>,
    cull_pipes: OnceCell<Result<CullPipelines, Error>>,
    indirect_args: Option<(usize, Buffer)>,
    cull_counters: Buffer,
    last_view_proj: Option<[[f32; 4]; 4]>,
    hiz_valid: bool,
    last_cull_stats: CullStats,
    gi_cache: Option<GiCacheBuffers>,
    rc_pipes: Option<crate::rc::RcPipelines>,
    rc_res: Option<crate::rc::RcResources>,
    clear_gi_cache: bool,
    gi_fast_decay_frames: u32,
    last_scene_rev: u64,
    last_full_scene_rev: u64,
    stylize_tables: Option<StylizeTables>,
    bloom_scratch: Option<(u32, u32, Buffer)>,
    dummy_stats: Buffer,
    graph: Option<FrameGraph>,
    outputs: Option<FrameOutputs>,
    cur_slot: usize,
    has_history: bool,
    last_view: Option<View>,
    last_composed: bool,
    last_gbuf_slot: usize,
    frame_index: u32,
}

impl AerionRenderer {
    pub fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        let info = ctx.info();
        if !info.aerion_missing.is_empty() {
            return Err(Error::Unsupported {
                device: info.name.clone(),
                missing: info.aerion_missing.clone(),
            });
        }
        let executor = VulkanGraphExecutor::new(ctx)?;
        let vbuf_pipe = VBufferPipeline::new(ctx, shaders::spirv("vbuffer"))?;
        let rd_spv = shaders::spirv("resolve_direct");
        let resolve_pipe_lit = ComputePipeline::new(ctx, "resolve_direct", rd_spv, &[(0, 1)])?;
        let resolve_pipe_phys = ComputePipeline::new(ctx, "resolve_direct", rd_spv, &[(0, 0)])?;
        let dummy_stats = ctx.zeroed(4, SSBO_RW, "aerion dummy_stats")?;
        let cull_counters = ctx.zeroed(16, SSBO_RW, "aerion cull_counters")?;

        Ok(Self {
            ctx: ctx.clone(),
            executor,
            vbuf_pipe,
            framebuffer: None,
            resolve_pipe_phys,
            resolve_pipe_lit,
            stylize_pipes: OnceCell::new(),
            temporal_pipes: OnceCell::new(),
            gi_pipes: OnceCell::new(),
            cull_pipes: OnceCell::new(),
            indirect_args: None,
            cull_counters,
            last_view_proj: None,
            hiz_valid: false,
            last_cull_stats: CullStats::default(),
            gi_cache: None,
            rc_pipes: None,
            rc_res: None,
            clear_gi_cache: true,
            gi_fast_decay_frames: 0,
            last_scene_rev: 0,
            last_full_scene_rev: 0,
            stylize_tables: None,
            bloom_scratch: None,
            dummy_stats,
            graph: None,
            outputs: None,
            cur_slot: 0,
            has_history: false,
            last_view: None,
            last_composed: false,
            last_gbuf_slot: 0,
            frame_index: 0,
        })
    }

    /// Drops accumulated SVGF temporal history and clears the GI Spatial Hash Grid Cache.
    pub fn reset_temporal_history(&mut self) {
        self.has_history = false;
        self.last_view = None;
        self.last_view_proj = None;
        self.last_full_scene_rev = 0;
        self.hiz_valid = false;
        self.clear_gi_cache = true;
        if let Some(rc) = self.rc_res.as_mut() {
            rc.reset_history();
        }
        self.frame_index = 0;
    }

    /// Returns the GPU frustum / Hi-Z occlusion culling counts recorded during the last frame.
    pub fn last_cull_stats(&self) -> CullStats {
        self.last_cull_stats
    }

    /// Executes one frame of Aerion's pipeline and returns per-pass GPU timings.
    pub fn render(
        &mut self,
        rscene: &VulkanRenderScene,
        scene: &Scene,
        mut opts: RenderOptions,
    ) -> Result<FrameTimings, Error> {
        let w = opts.width.max(1);
        let h = opts.height.max(1);
        if opts.stylized {
            opts.write_lighting = true;
        }
        let (low_w, low_h) = opts.temporal.internal_size(w, h);
        let upscaling = low_w != w || low_h != h;
        let cull_on = opts.gpu_culling && !rscene.draw_items().is_empty();
        let gi_on = opts.gi.enabled;
        let rc_on = gi_on && opts.gi.algorithm == aerion_core::GiAlgorithm::RadianceCache;
        let restir_di_on = rc_on && opts.gi.rc.restir_di && scene.lights().len() > 8;
        let temporal_on = opts.temporal.enabled;
        let compose = temporal_on || upscaling;
        let dof_coc = stylize::dof_coc_scale(scene, h);
        let shutter_frac = verion_gpu::pack::shutter_fraction(scene);
        let motion_blur_on = shutter_frac > 0.0 && rscene.prev_view().is_some();
        let aa_on = opts.anti_aliasing;
        let post_effects = opts.grade.has_effects() || dof_coc > 0.0 || motion_blur_on || aa_on;
        let need_sty_tables = opts.stylized || post_effects;
        if need_sty_tables {
            let rev = scene.revisions();
            let stale = self.stylize_tables.as_ref().is_none_or(|t| {
                t.stylization_rev != rev.stylization || t.materials_rev != rev.material
            });
            if stale {
                self.stylize_tables = Some(StylizeTables::from_scene(&self.ctx, scene)?);
            }
            let _ = self
                .stylize_pipes
                .get_or_init(|| StylizePipelines::new(&self.ctx))
                .as_ref()
                .map_err(Clone::clone)?;
        }
        let needs_outline = opts.stylized
            && self
                .stylize_tables
                .as_ref()
                .is_some_and(|t| t.needs_outline);
        let post_on = post_effects || needs_outline;
        let atrous_iters = if temporal_on {
            opts.temporal.atrous_iterations.min(3)
        } else {
            0
        };

        self.ensure_frame_resources(
            w,
            h,
            low_w,
            low_h,
            opts.write_lighting,
            cull_on,
            gi_on,
            rc_on,
            restir_di_on,
            temporal_on,
            atrous_iters > 0,
            opts.stylized,
            post_on,
        )?;

        if cull_on {
            let _ = self
                .cull_pipes
                .get_or_init(|| CullPipelines::new(&self.ctx))
                .as_ref()
                .map_err(Clone::clone)?;
            let inst_count = rscene.draw_items().len();
            let need_args = self
                .indirect_args
                .as_ref()
                .is_none_or(|(cap, _)| *cap < inst_count);
            if need_args {
                let cap = inst_count.next_power_of_two().max(64);
                let buf = Buffer::new(
                    &self.ctx,
                    (cap * 5 * 4) as u64,
                    vk::BufferUsageFlags::STORAGE_BUFFER | vk::BufferUsageFlags::INDIRECT_BUFFER,
                    MemoryLocation::GpuOnly,
                    "aerion indirect_args",
                )?;
                self.indirect_args = Some((cap, buf));
            }
        }
        if compose {
            let _ = self
                .temporal_pipes
                .get_or_init(|| TemporalPipelines::new(&self.ctx))
                .as_ref()
                .map_err(Clone::clone)?;
        }
        if gi_on {
            let _ = self
                .gi_pipes
                .get_or_init(|| GiPipelines::new(&self.ctx))
                .as_ref()
                .map_err(Clone::clone)?;
            if self.gi_cache.is_none() {
                self.gi_cache = Some(GiCacheBuffers::allocate(&self.ctx)?);
                self.clear_gi_cache = true;
            }
        }
        if rc_on {
            if self.rc_pipes.is_none() {
                self.rc_pipes = Some(crate::rc::RcPipelines::new(&self.ctx)?);
            }
            let tile = opts.gi.rc.probe_spacing;
            if self
                .rc_res
                .as_ref()
                .is_none_or(|r| !r.matches(low_w, low_h, tile))
            {
                self.rc_res = Some(crate::rc::RcResources::allocate(
                    &self.ctx, low_w, low_h, tile,
                )?);
            }
        }

        let jitter_px = if opts.temporal.jitter && temporal_on {
            halton_jitter(self.frame_index)
        } else {
            [0.0, 0.0]
        };
        let cam_mats = rscene.camera_matrices_jittered(scene, w, h, opts.near, opts.far, jitter_px);
        let vbuf_cam = VBufCameraUniform {
            view_proj: cam_mats.view_proj,
            has_translucent: u32::from(rscene.info().has_translucent),
            _pad: [0; 3],
        };

        let lighting_changed =
            self.last_scene_rev != 0 && self.last_scene_rev != rscene.lighting_rev();
        let static_frame =
            !lighting_changed && self.has_history && self.last_full_scene_rev == rscene.scene_rev();
        let prev_view = if motion_blur_on {
            rscene.prev_view()
        } else if static_frame {
            Some(rscene.view())
        } else {
            self.last_view.as_ref().or(rscene.prev_view())
        };

        let mut direct_opts = opts;
        if gi_on {
            direct_opts.env_diffuse_scale = 0.0;
        }
        let need_extra_gbuf = self
            .stylize_tables
            .as_ref()
            .is_some_and(|t| t.needs_uv_sdf_tangent);
        let resolve_params = build_resolve_params(
            rscene,
            prev_view,
            low_w,
            low_h,
            w,
            h,
            jitter_px,
            self.frame_index,
            direct_opts,
            false,
            need_extra_gbuf,
        );

        if lighting_changed {
            self.has_history = false;
            self.hiz_valid = false;
            self.clear_gi_cache = true;
            self.gi_fast_decay_frames = 4;
        }
        let cull_params: [u32; CULL_PARAM_WORDS] = if cull_on {
            let outs_ref = self.outputs.as_ref().unwrap();
            let use_hiz = opts.hiz_culling && self.hiz_valid && self.last_view_proj.is_some();
            let prev_vp = self.last_view_proj.unwrap_or(cam_mats.view_proj);
            build_cull_params(
                &cam_mats,
                &prev_vp,
                rscene.draw_items().len() as u32,
                true,
                use_hiz,
                outs_ref.hiz.width,
                outs_ref.hiz.height,
                outs_ref.hiz.mips.len() as u32,
                2.0e-5,
            )
        } else {
            [0; CULL_PARAM_WORDS]
        };
        let gi_cache_decay = if self.gi_fast_decay_frames > 0 {
            opts.gi.cache_decay.min(0.45)
        } else {
            opts.gi.cache_decay.clamp(0.0, 0.98)
        };
        let clear_gi = self.clear_gi_cache;

        let gi_params = if gi_on {
            let base_cell = if opts.gi.cell_size > 0.0 {
                opts.gi.cell_size
            } else {
                scene.bounds().map_or(0.1, |(lo, hi)| {
                    let ext = (0..3).map(|a| hi[a] - lo[a]).fold(0.5f32, f32::max);
                    (ext / 40.0).clamp(0.05, 0.5)
                })
            };
            let mut gi_opts = opts;
            if clear_gi {
                gi_opts.gi.hash_cache = false;
            }
            Some(build_gi_params(
                rscene,
                low_w,
                low_h,
                w,
                h,
                jitter_px,
                self.frame_index,
                gi_opts,
                compose,
                base_cell,
                temporal_on && self.has_history,
            ))
        } else {
            None
        };

        let gbuf_params = if upscaling {
            let gbuf_prev = if motion_blur_on {
                rscene.prev_view()
            } else {
                None
            };
            Some(build_resolve_params(
                rscene,
                gbuf_prev,
                w,
                h,
                w,
                h,
                jitter_px,
                self.frame_index,
                opts,
                true,
                need_extra_gbuf,
            ))
        } else {
            None
        };

        let (rc_params, wrc_params) = if rc_on {
            let rc = self.rc_res.as_mut().expect("rc res");
            let wrc_clear = rc.wrc_needs_clear || clear_gi;
            rc.reset_indirect_args(wrc_clear);
            let view = rscene.view();
            let rc_flags = u32::from(opts.gi.rc.adaptive_probes)
                | (u32::from(opts.gi.rc.world_radiance_cache) << 1)
                | (u32::from(opts.gi.rc.importance_sampling) << 2)
                | (u32::from(opts.gi.rc.probe_rough_specular) << 3)
                | (u32::from(rc.has_prev && !clear_gi) << 4)
                | (u32::from(clear_gi) << 5)
                | (u32::from(static_frame) << 6)
                | (u32::from(opts.stylized) << 7);
            let rp = rc.build_params(
                self.frame_index,
                rc_flags,
                view.camera[2],
                view.pixel_aspect,
                u32::from(view.orthographic),
                opts.gi.max_radiance,
            );
            let base_cell = if opts.gi.cell_size > 0.0 {
                opts.gi.cell_size
            } else {
                scene.bounds().map_or(0.1, |(lo, hi)| {
                    let ext = (0..3).map(|a| hi[a] - lo[a]).fold(0.5f32, f32::max);
                    (ext / 40.0).clamp(0.05, 0.5)
                })
            };
            let cam_xf = scene.camera().transform;
            let cam_pos = [cam_xf[0][3], cam_xf[1][3], cam_xf[2][3]];
            let wp = rc.build_wrc_params(
                (base_cell * 6.0).clamp(0.5, 4.0),
                opts.gi.rc.world_probe_budget,
                self.frame_index,
                wrc_clear,
                cam_pos,
                opts.gi.max_radiance,
                2.5,
            );
            (Some(rp), Some(wp))
        } else {
            (None, None)
        };

        let pixels = (w as usize) * (h as usize);
        let ambient_groups = (pixels as u32).div_ceil(64);
        let mut sty_params: [u32; STYLIZE_PARAM_WORDS] = if need_sty_tables {
            stylize::stylize_params(scene, w, h, 1, false, &opts.grade, ambient_groups)
        } else {
            [0; STYLIZE_PARAM_WORDS]
        };
        if need_sty_tables {
            sty_params[33] = dof_coc.to_bits();
            sty_params[35] = u32::from(needs_outline)
                | (u32::from(aa_on) << 1)
                | ((self.frame_index & 0x00FF_FFFF) << 8);
            sty_params[36] = if motion_blur_on {
                shutter_frac.to_bits()
            } else {
                0.0f32.to_bits()
            };
        }

        let cur_slot = if temporal_on { self.cur_slot } else { 0 };
        let prev_slot = if temporal_on { 1 - cur_slot } else { 0 };
        let has_history = temporal_on && self.has_history && (!motion_blur_on || static_frame);
        let irrad_src = if !temporal_on {
            InternalIrradSource::Raw
        } else if atrous_iters == 0 {
            InternalIrradSource::Hist(cur_slot)
        } else {
            InternalIrradSource::Atrous(((atrous_iters - 1) % 2) as usize)
        };

        let fg = self.graph.as_ref().unwrap();
        let outs = self.outputs.as_ref().unwrap();
        let slot_mask = rscene.active_slot_mask();
        let vbuf_pipe = &self.vbuf_pipe;
        let fb_cache = &mut self.framebuffer;
        let resolve_pipe_phys = &self.resolve_pipe_phys;
        let resolve_pipe_lit = &self.resolve_pipe_lit;
        let resolve_pipe = if opts.write_lighting {
            resolve_pipe_lit
        } else {
            resolve_pipe_phys
        };
        let gi_pipes = self.gi_pipes.get().and_then(|r| r.as_ref().ok());
        let gi_cache = self.gi_cache.as_ref();
        let rc_pipes = self.rc_pipes.as_ref();
        let rc_res = self.rc_res.as_ref();
        let cull_pipes = self.cull_pipes.get().and_then(|r| r.as_ref().ok());
        let indirect_args = self.indirect_args.as_ref().map(|(_, b)| b);
        let cull_counters = &self.cull_counters;
        let temp_pipes = self.temporal_pipes.get().and_then(|r| r.as_ref().ok());
        let sty_pipes = self.stylize_pipes.get().and_then(|r| r.as_ref().ok());
        let bloom_on = opts.grade.bloom_intensity > 0.0;
        if post_on && bloom_on {
            let need_alloc = !matches!(self.bloom_scratch, Some((bw, bh, _)) if bw == w && bh == h);
            if need_alloc {
                let bytes = (w as u64) * (h as u64) * 12;
                self.bloom_scratch = Some((
                    w,
                    h,
                    alloc_gpu_buf(&self.ctx, bytes, "aerion bloom_scratch")?,
                ));
            }
        }
        let bloom_scratch_ref = self.bloom_scratch.as_ref().map(|(_, _, b)| b);
        let sty_tables = self.stylize_tables.as_ref();
        let dummy_stats = &self.dummy_stats;
        let multi_draw = self.ctx.info().multi_draw_indirect;
        let empty_ext = HashMap::new();

        let timings = self.executor.execute(&fg.compiled, &empty_ext, |pass| {
            let d = pass.ctx.device();
            let cmd = pass.cmd;

            if Some(pass.pass_id) == fg.p_cull {
                let pipes = cull_pipes.ok_or(Error::Resource("cull pipelines"))?;
                let ind_buf = indirect_args.ok_or(Error::Resource("indirect args"))?;
                let inst_count = rscene.draw_items().len() as u32;
                // SAFETY: `cull_counters` is 16 bytes with TRANSFER_DST.
                unsafe { d.cmd_fill_buffer(cmd, cull_counters.raw, 0, 16, 0) };
                memory_barrier(
                    d,
                    cmd,
                    vk::PipelineStageFlags::TRANSFER,
                    vk::AccessFlags::TRANSFER_WRITE,
                    vk::PipelineStageFlags::COMPUTE_SHADER,
                    vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE,
                );
                outs.hiz.image.prepare_sampled(d, cmd);
                let pbuf = pass.push_storage(&cull_params, "cull params")?;
                let set0 = pass.descriptors.allocate_set(
                    &pipes.cull.bindings,
                    pipes.cull.set0_layout,
                    &[
                        (0, Res::Buffer(pbuf)),
                        (1, Res::Buffer(rscene.gpu_draw_items().raw)),
                        (2, Res::Buffer(rscene.instance_bounds().raw)),
                        (3, Res::SampledImage(outs.hiz.image.view)),
                        (4, Res::Buffer(ind_buf.raw)),
                        (5, Res::Buffer(cull_counters.raw)),
                    ],
                )?;
                dispatch_compute(
                    d,
                    cmd,
                    &pipes.cull,
                    set0,
                    None,
                    inst_count.max(1).div_ceil(64),
                    1,
                );
                memory_barrier(
                    d,
                    cmd,
                    vk::PipelineStageFlags::COMPUTE_SHADER,
                    vk::AccessFlags::SHADER_WRITE,
                    vk::PipelineStageFlags::DRAW_INDIRECT | vk::PipelineStageFlags::TRANSFER,
                    vk::AccessFlags::INDIRECT_COMMAND_READ | vk::AccessFlags::TRANSFER_READ,
                );
            } else if pass.pass_id == fg.p_vis {
                let vbuf_img = pass.resources.image(fg.vbuf)?;
                let depth_img = pass.resources.image(fg.depth)?;
                let fb = ensure_framebuffer(
                    pass.ctx,
                    fb_cache,
                    vbuf_pipe.render_pass,
                    vbuf_img,
                    depth_img,
                    w,
                    h,
                )?;
                let cam_buf = pass.push_uniform(&[vbuf_cam], "vbuf cam")?;
                let set0 = pass.descriptors.allocate_set(
                    &vbuf_pipe.bindings,
                    vbuf_pipe.set0_layout,
                    &[
                        (0, Res::Uniform(cam_buf)),
                        (1, Res::Buffer(rscene.positions().raw)),
                        (2, Res::Buffer(rscene.uvs().raw)),
                        (3, Res::Buffer(rscene.instances().raw)),
                        (4, Res::Buffer(rscene.materials().raw)),
                    ],
                )?;
                let clears = [
                    vk::ClearValue {
                        color: vk::ClearColorValue {
                            uint32: [u32::MAX, u32::MAX, 0, 0],
                        },
                    },
                    vk::ClearValue {
                        depth_stencil: vk::ClearDepthStencilValue {
                            depth: 1.0,
                            stencil: 0,
                        },
                    },
                ];
                let rp_begin = vk::RenderPassBeginInfo::default()
                    .render_pass(vbuf_pipe.render_pass)
                    .framebuffer(fb)
                    .render_area(vk::Rect2D {
                        offset: vk::Offset2D { x: 0, y: 0 },
                        extent: vk::Extent2D {
                            width: w,
                            height: h,
                        },
                    })
                    .clear_values(&clears);
                // Negative viewport height (Vulkan 1.1 core) matches Metal's Y-up NDC verbatim.
                let vp = [vk::Viewport {
                    x: 0.0,
                    y: h as f32,
                    width: w as f32,
                    height: -(h as f32),
                    min_depth: 0.0,
                    max_depth: 1.0,
                }];
                let scissor = [vk::Rect2D {
                    offset: vk::Offset2D { x: 0, y: 0 },
                    extent: vk::Extent2D {
                        width: w,
                        height: h,
                    },
                }];
                let sets = [set0, rscene.textures().set];
                // SAFETY: all handles, descriptor sets, and index/indirect buffers outlive submission.
                unsafe {
                    d.cmd_begin_render_pass(cmd, &rp_begin, vk::SubpassContents::INLINE);
                    d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::GRAPHICS, vbuf_pipe.raw);
                    d.cmd_set_viewport(cmd, 0, &vp);
                    d.cmd_set_scissor(cmd, 0, &scissor);
                    d.cmd_bind_descriptor_sets(
                        cmd,
                        vk::PipelineBindPoint::GRAPHICS,
                        vbuf_pipe.layout,
                        0,
                        &sets,
                        &[],
                    );
                    d.cmd_bind_index_buffer(cmd, rscene.indices().raw, 0, vk::IndexType::UINT32);
                    if cull_on {
                        let ind_buf = indirect_args.ok_or(Error::Resource("indirect args"))?;
                        let n = rscene.draw_items().len() as u32;
                        if multi_draw {
                            d.cmd_draw_indexed_indirect(cmd, ind_buf.raw, 0, n, 20);
                        } else {
                            for i in 0..n {
                                d.cmd_draw_indexed_indirect(
                                    cmd,
                                    ind_buf.raw,
                                    u64::from(i) * 20,
                                    1,
                                    20,
                                );
                            }
                        }
                    } else {
                        for item in rscene.draw_items() {
                            if item.index_count == 0 {
                                continue;
                            }
                            d.cmd_draw_indexed(
                                cmd,
                                item.index_count,
                                1,
                                item.index_offset,
                                0,
                                item.instance_index,
                            );
                        }
                    }
                    d.cmd_end_render_pass(cmd);
                }
                vbuf_img.assume_layout(vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL);
                depth_img.assume_layout(vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL);
            } else if Some(pass.pass_id) == fg.p_hiz {
                let pipes = cull_pipes.ok_or(Error::Resource("cull pipelines"))?;
                let depth_img = pass.resources.image(fg.depth)?;
                depth_img.prepare_sampled(d, cmd);
                let total_mips = outs.hiz.mips.len();
                let mut base = 0usize;
                let mut src_w = w;
                let mut src_h = h;
                while base < total_mips {
                    let count = (total_mips - base).min(5);
                    if base > 0 {
                        outs.hiz.image.transition_mip(
                            d,
                            cmd,
                            (base - 1) as u32,
                            vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL,
                            vk::PipelineStageFlags::COMPUTE_SHADER,
                            vk::AccessFlags::SHADER_READ,
                        );
                    }
                    for k in 0..count {
                        outs.hiz.image.transition_mip(
                            d,
                            cmd,
                            (base + k) as u32,
                            vk::ImageLayout::GENERAL,
                            vk::PipelineStageFlags::COMPUTE_SHADER,
                            vk::AccessFlags::SHADER_WRITE,
                        );
                    }
                    let src_view = if base == 0 {
                        depth_img.view
                    } else {
                        outs.hiz.image.mip_view((base - 1) as u32)
                    };
                    let (dst0_w, dst0_h) = outs.hiz.mips[base];
                    let hp: [u32; 8] = [
                        src_w,
                        src_h,
                        dst0_w,
                        dst0_h,
                        count as u32,
                        u32::from(base == 0),
                        0,
                        0,
                    ];
                    let pbuf = pass.push_storage(&hp, "hiz params")?;
                    let mv = |k: usize| {
                        outs.hiz
                            .image
                            .mip_view((base + k).min(total_mips - 1) as u32)
                    };
                    let set0 = pass.descriptors.allocate_set(
                        &pipes.hiz.bindings,
                        pipes.hiz.set0_layout,
                        &[
                            (0, Res::Buffer(pbuf)),
                            (1, Res::SampledImage(src_view)),
                            (2, Res::StorageImage(mv(0))),
                            (3, Res::StorageImage(mv(1))),
                            (4, Res::StorageImage(mv(2))),
                            (5, Res::StorageImage(mv(3))),
                            (6, Res::StorageImage(mv(4))),
                        ],
                    )?;
                    dispatch_compute(
                        d,
                        cmd,
                        &pipes.hiz,
                        set0,
                        None,
                        dst0_w.div_ceil(16),
                        dst0_h.div_ceil(16),
                    );
                    let last = base + count - 1;
                    src_w = outs.hiz.mips[last].0;
                    src_h = outs.hiz.mips[last].1;
                    base += count;
                }
                outs.hiz.image.prepare_sampled(d, cmd);
            } else if Some(pass.pass_id) == fg.p_gbuf {
                let ng = outs
                    .native_gbuf
                    .as_ref()
                    .ok_or(Error::Resource("native gbuf"))?;
                let gp = gbuf_params.ok_or(Error::Resource("gbuf params"))?;
                let vbuf_img = pass.resources.image(fg.vbuf)?;
                vbuf_img.prepare_sampled(d, cmd);
                let pbuf = pass.push_storage(&gp, "gbuf params")?;
                if motion_blur_on {
                    encode_resolve(
                        pass,
                        resolve_pipe_phys,
                        vbuf_img,
                        rscene,
                        pbuf,
                        outs,
                        ng,
                        w,
                        h,
                    )?;
                } else {
                    let pipes = temp_pipes.ok_or(Error::Resource("temporal pipelines"))?;
                    ng.tex_guide.prepare_storage(d, cmd);
                    ng.tex_ids.prepare_storage(d, cmd);
                    let set0 = pass.descriptors.allocate_set(
                        &pipes.gbuffer.bindings,
                        pipes.gbuffer.set0_layout,
                        &[
                            (0, Res::SampledImage(vbuf_img.view)),
                            (1, Res::Buffer(rscene.positions().raw)),
                            (3, Res::Buffer(rscene.indices().raw)),
                            (4, Res::Buffer(rscene.instances().raw)),
                            (6, Res::Buffer(rscene.materials().raw)),
                            (7, Res::Buffer(rscene.uvs().raw)),
                            (8, Res::Buffer(rscene.vnormals().raw)),
                            (9, Res::Buffer(rscene.vface_sdf().raw)),
                            (10, Res::Buffer(pbuf)),
                            (11, Res::Buffer(ng.normals.raw)),
                            (12, Res::Buffer(ng.albedo_depth.raw)),
                            (13, Res::Buffer(ng.object_ids.raw)),
                            (14, Res::Buffer(ng.material_ids.raw)),
                            (15, Res::Buffer(ng.coverage.raw)),
                            (17, Res::Buffer(ng.uv_sdf.raw)),
                            (18, Res::Buffer(ng.tangents.raw)),
                            (19, Res::StorageImage(ng.tex_guide.view)),
                            (20, Res::StorageImage(ng.tex_ids.view)),
                        ],
                    )?;
                    dispatch_compute(
                        d,
                        cmd,
                        &pipes.gbuffer,
                        set0,
                        Some(rscene.textures().set),
                        w.div_ceil(8),
                        h.div_ceil(8),
                    );
                    compute_barrier(d, cmd);
                }
            } else if pass.pass_id == fg.p_resolve {
                if lighting_changed && opts.write_lighting {
                    // SAFETY: `raw_lighting` has TRANSFER_DST.
                    unsafe {
                        d.cmd_fill_buffer(cmd, outs.raw_lighting.raw, 0, vk::WHOLE_SIZE, 0);
                    }
                    memory_barrier(
                        d,
                        cmd,
                        vk::PipelineStageFlags::TRANSFER,
                        vk::AccessFlags::TRANSFER_WRITE,
                        vk::PipelineStageFlags::COMPUTE_SHADER,
                        vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE,
                    );
                }
                let vbuf_img = pass.resources.image(fg.vbuf)?;
                vbuf_img.prepare_sampled(d, cmd);
                let pbuf = pass.push_storage(&resolve_params, "resolve params")?;
                encode_resolve(
                    pass,
                    resolve_pipe,
                    vbuf_img,
                    rscene,
                    pbuf,
                    outs,
                    &outs.slots[cur_slot].gbuf,
                    low_w,
                    low_h,
                )?;
            } else if Some(pass.pass_id) == fg.p_gi_trace {
                let pipes = gi_pipes.ok_or(Error::Resource("gi pipelines"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let cur = &outs.slots[cur_slot];
                let prev_hist = outs.slots[prev_slot].hist.as_ref();
                // Avoid aliasing `raw_indirect`/`raw_spec` as both sampled and storage images on
                // frame 0 (when `has_prev_screen == 0` so `prevIndirect`/`prevSpec` are unread).
                let (prev_ind, prev_spc) = match prev_hist {
                    Some(h) if has_history => (&h.indirect, &h.spec),
                    _ => (&outs.dummy_tex, &outs.dummy_tex),
                };
                cur.gbuf.tex_guide.prepare_sampled(d, cmd);
                cur.gbuf.tex_ids.prepare_sampled(d, cmd);
                outs.raw_direct.prepare_sampled(d, cmd);
                prev_ind.prepare_sampled(d, cmd);
                prev_spc.prepare_sampled(d, cmd);
                outs.raw_emissive.prepare_sampled(d, cmd);
                outs.raw_indirect.prepare_storage(d, cmd);
                outs.raw_spec.prepare_storage(d, cmd);
                let pbuf = pass.push_storage(&gp, "gi params")?;
                let set0 = pass.descriptors.allocate_set(
                    &pipes.trace.bindings,
                    pipes.trace.set0_layout,
                    &[
                        (0, Res::Accel(rscene.tlas().raw)),
                        (1, Res::Buffer(rscene.positions().raw)),
                        (2, Res::Buffer(rscene.indices().raw)),
                        (3, Res::Buffer(rscene.instances().raw)),
                        (4, Res::Buffer(rscene.materials().raw)),
                        (5, Res::Buffer(rscene.lights().raw)),
                        (6, Res::Buffer(rscene.emitters().raw)),
                        (7, Res::Buffer(rscene.emit_cdf().raw)),
                        (8, Res::Buffer(rscene.env().pixels.raw)),
                        (9, Res::Buffer(rscene.uvs().raw)),
                        (10, Res::Buffer(rscene.vnormals().raw)),
                        (11, Res::Buffer(cur.gbuf.albedo_depth.raw)),
                        (12, Res::Buffer(pbuf)),
                        (13, Res::SampledImage(cur.gbuf.tex_guide.view)),
                        (14, Res::SampledImage(cur.gbuf.tex_ids.view)),
                        (15, Res::SampledImage(outs.raw_direct.view)),
                        (16, Res::SampledImage(prev_ind.view)),
                        (17, Res::SampledImage(prev_spc.view)),
                        (18, Res::SampledImage(outs.raw_emissive.view)),
                        (19, Res::Buffer(cache.keys.raw)),
                        (20, Res::Buffer(cache.accum.raw)),
                        (21, Res::Buffer(cache.radiance.raw)),
                        (22, Res::StorageImage(outs.raw_indirect.view)),
                        (23, Res::StorageImage(outs.raw_spec.view)),
                        (24, Res::Buffer(outs.raw_beauty.raw)),
                        (25, Res::Buffer(outs.raw_lighting.raw)),
                        (26, Res::Buffer(cur.gbuf.motion.raw)),
                    ],
                )?;
                dispatch_compute(
                    d,
                    cmd,
                    &pipes.trace,
                    set0,
                    Some(rscene.textures().set),
                    low_w.div_ceil(8),
                    low_h.div_ceil(8),
                );
                compute_barrier(d, cmd);
            } else if Some(pass.pass_id) == fg.p_rc_restir_init {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let gbuf = pass.push_storage(&gp, "rc restir gi params")?;
                let rbuf = pass.push_storage(&rp, "rc restir rc params")?;
                let cur = &outs.slots[cur_slot];
                let prev = &outs.slots[prev_slot];
                crate::rc::encode_restir_init(
                    pass,
                    pipes,
                    rc,
                    rscene,
                    &cur.gbuf.tex_guide,
                    &cur.gbuf.tex_ids,
                    &prev.gbuf.tex_guide,
                    &prev.gbuf.tex_ids,
                    &outs.raw_spec,
                    &cur.gbuf.albedo_depth,
                    gbuf,
                    rbuf,
                    &cur.gbuf.motion,
                    low_w,
                    low_h,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_restir_spatial {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let gbuf = pass.push_storage(&gp, "rc restir spatial gi params")?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_restir_spatial(
                    pass,
                    pipes,
                    rc,
                    rscene,
                    &cur.gbuf.tex_guide,
                    &cur.gbuf.tex_ids,
                    &outs.raw_direct,
                    &outs.raw_spec,
                    &cur.gbuf.albedo_depth,
                    gbuf,
                    &outs.raw_beauty,
                    &outs.raw_lighting,
                    low_w,
                    low_h,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_place {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let gbuf = pass.push_storage(&gp, "rc place gi params")?;
                let rbuf = pass.push_storage(&rp, "rc place rc params")?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_place(
                    pass,
                    pipes,
                    rc,
                    &cur.gbuf.tex_guide,
                    &cur.gbuf.tex_ids,
                    &cur.gbuf.albedo_depth,
                    gbuf,
                    rbuf,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_world_mark {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let wp = wrc_params.ok_or(Error::Resource("wrc params"))?;
                let rbuf = pass.push_storage(&rp, "rc wmark rc params")?;
                let wbuf = pass.push_storage(&wp, "rc wmark wrc params")?;
                crate::rc::encode_world_mark(pass, pipes, rc, rbuf, wbuf)?;
            } else if Some(pass.pass_id) == fg.p_rc_world_trace {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let wp = wrc_params.ok_or(Error::Resource("wrc params"))?;
                let gbuf = pass.push_storage(&gp, "rc wtrace gi params")?;
                let wbuf = pass.push_storage(&wp, "rc wtrace wrc params")?;
                crate::rc::encode_world_trace(
                    pass,
                    pipes,
                    rc,
                    rscene,
                    gbuf,
                    wbuf,
                    &cache.keys,
                    &cache.radiance,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_world_filter {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let wp = wrc_params.ok_or(Error::Resource("wrc params"))?;
                let wbuf = pass.push_storage(&wp, "rc wfilt wrc params")?;
                crate::rc::encode_world_filter(pass, pipes, rc, wbuf)?;
            } else if Some(pass.pass_id) == fg.p_rc_probe_pdf {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let wp = wrc_params.ok_or(Error::Resource("wrc params"))?;
                let rbuf = pass.push_storage(&rp, "rc pdf rc params")?;
                let wbuf = pass.push_storage(&wp, "rc pdf wrc params")?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_probe_pdf(pass, pipes, rc, &cur.gbuf.motion, rbuf, wbuf)?;
            } else if Some(pass.pass_id) == fg.p_rc_trace {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let wp = wrc_params.ok_or(Error::Resource("wrc params"))?;
                let gbuf = pass.push_storage(&gp, "rc trace gi params")?;
                let rbuf = pass.push_storage(&rp, "rc trace rc params")?;
                let wbuf = pass.push_storage(&wp, "rc trace wrc params")?;
                let cur = &outs.slots[cur_slot];
                let prev_hist = outs.slots[prev_slot].hist.as_ref();
                let prev_ind = match prev_hist {
                    Some(h) if has_history => &h.indirect,
                    _ => &outs.raw_indirect,
                };
                crate::rc::encode_trace(
                    pass,
                    pipes,
                    rc,
                    rscene,
                    &cur.gbuf.tex_guide,
                    &cur.gbuf.tex_ids,
                    &outs.raw_direct,
                    prev_ind,
                    &cur.gbuf.motion,
                    gbuf,
                    rbuf,
                    wbuf,
                    &cache.keys,
                    &cache.accum,
                    &cache.radiance,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_filter {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let rbuf = pass.push_storage(&rp, "rc filter rc params")?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_filter(pass, pipes, rc, &cur.gbuf.motion, rbuf)?;
            } else if Some(pass.pass_id) == fg.p_rc_sh {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let gbuf = pass.push_storage(&gp, "rc sh gi params")?;
                let rbuf = pass.push_storage(&rp, "rc sh rc params")?;
                crate::rc::encode_sh(pass, pipes, rc, gbuf, rbuf)?;
            } else if Some(pass.pass_id) == fg.p_rc_gather {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let gbuf = pass.push_storage(&gp, "rc gather gi params")?;
                let rbuf = pass.push_storage(&rp, "rc gather rc params")?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_gather(
                    pass,
                    pipes,
                    rc,
                    rscene,
                    &cur.gbuf.tex_guide,
                    &cur.gbuf.tex_ids,
                    &outs.raw_indirect,
                    &outs.raw_spec,
                    &cur.gbuf.albedo_depth,
                    gbuf,
                    rbuf,
                    &cache.keys,
                    &cache.accum,
                    &outs.raw_beauty,
                    &outs.raw_lighting,
                    low_w,
                    low_h,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_gather_spec {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params.ok_or(Error::Resource("gi params"))?;
                let rp = rc_params.ok_or(Error::Resource("rc params"))?;
                let gbuf = pass.push_storage(&gp, "rc gather_spec gi params")?;
                let rbuf = pass.push_storage(&rp, "rc gather_spec rc params")?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_gather_spec(
                    pass,
                    pipes,
                    rc,
                    rscene,
                    &cur.gbuf.tex_guide,
                    &cur.gbuf.tex_ids,
                    &outs.raw_indirect,
                    &outs.raw_spec,
                    &cur.gbuf.albedo_depth,
                    gbuf,
                    rbuf,
                    &cache.keys,
                    &cache.accum,
                    &cache.radiance,
                    &outs.raw_beauty,
                    &outs.raw_lighting,
                )?;
            } else if Some(pass.pass_id) == fg.p_gi_cache {
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let cparams: [u32; 8] = [
                    GI_HASH_CAPACITY,
                    self.frame_index,
                    gi_cache_decay.to_bits(),
                    u32::from(clear_gi),
                    0,
                    0,
                    0,
                    0,
                ];
                if rc_on {
                    let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                    let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                    crate::rc::encode_sharc_resolve(
                        pass,
                        pipes,
                        rc,
                        &cparams,
                        &cache.keys,
                        &cache.accum,
                        &cache.radiance,
                    )?;
                } else {
                    let pipes = gi_pipes.ok_or(Error::Resource("gi pipelines"))?;
                    let pbuf = pass.push_storage(&cparams, "gi cache params")?;
                    let set0 = pass.descriptors.allocate_set(
                        &pipes.cache_resolve.bindings,
                        pipes.cache_resolve.set0_layout,
                        &[
                            (0, Res::Buffer(pbuf)),
                            (1, Res::Buffer(cache.keys.raw)),
                            (2, Res::Buffer(cache.accum.raw)),
                            (3, Res::Buffer(cache.radiance.raw)),
                        ],
                    )?;
                    dispatch_compute(
                        d,
                        cmd,
                        &pipes.cache_resolve,
                        set0,
                        None,
                        GI_HASH_CAPACITY.div_ceil(256),
                        1,
                    );
                    compute_barrier(d, cmd);
                }
            } else if Some(pass.pass_id) == fg.p_temporal {
                let pipes = temp_pipes.ok_or(Error::Resource("temporal pipelines"))?;
                let cur = &outs.slots[cur_slot];
                let prev = &outs.slots[prev_slot];
                let cur_hist = cur.hist.as_ref().ok_or(Error::Resource("cur hist"))?;
                let prev_hist = prev.hist.as_ref().ok_or(Error::Resource("prev hist"))?;
                let tparams: [u32; 8] = [
                    low_w,
                    low_h,
                    u32::from(has_history),
                    opts.temporal.max_history.max(1),
                    u32::from(static_frame),
                    u32::from(gi_on),
                    0,
                    0,
                ];
                outs.raw_direct.prepare_sampled(d, cmd);
                outs.raw_indirect.prepare_sampled(d, cmd);
                outs.raw_spec.prepare_sampled(d, cmd);
                cur.gbuf.tex_guide.prepare_sampled(d, cmd);
                cur.gbuf.tex_ids.prepare_sampled(d, cmd);
                prev_hist.direct.prepare_sampled(d, cmd);
                prev_hist.indirect.prepare_sampled(d, cmd);
                prev_hist.spec.prepare_sampled(d, cmd);
                prev_hist.moments.prepare_sampled(d, cmd);
                prev.gbuf.tex_guide.prepare_sampled(d, cmd);
                prev.gbuf.tex_ids.prepare_sampled(d, cmd);
                cur_hist.direct.prepare_storage(d, cmd);
                cur_hist.indirect.prepare_storage(d, cmd);
                cur_hist.spec.prepare_storage(d, cmd);
                cur_hist.moments.prepare_storage(d, cmd);
                let pbuf = pass.push_storage(&tparams, "svgf temporal params")?;
                let set0 = pass.descriptors.allocate_set(
                    &pipes.temporal.bindings,
                    pipes.temporal.set0_layout,
                    &[
                        (0, Res::Buffer(pbuf)),
                        (1, Res::Buffer(cur.gbuf.motion.raw)),
                        (2, Res::SampledImage(outs.raw_direct.view)),
                        (3, Res::SampledImage(outs.raw_indirect.view)),
                        (4, Res::SampledImage(outs.raw_spec.view)),
                        (5, Res::SampledImage(cur.gbuf.tex_guide.view)),
                        (6, Res::SampledImage(cur.gbuf.tex_ids.view)),
                        (7, Res::SampledImage(prev_hist.direct.view)),
                        (8, Res::SampledImage(prev_hist.indirect.view)),
                        (9, Res::SampledImage(prev_hist.spec.view)),
                        (10, Res::SampledImage(prev_hist.moments.view)),
                        (11, Res::SampledImage(prev.gbuf.tex_guide.view)),
                        (12, Res::SampledImage(prev.gbuf.tex_ids.view)),
                        (13, Res::StorageImage(cur_hist.direct.view)),
                        (14, Res::StorageImage(cur_hist.indirect.view)),
                        (15, Res::StorageImage(cur_hist.spec.view)),
                        (16, Res::StorageImage(cur_hist.moments.view)),
                    ],
                )?;
                dispatch_compute(
                    d,
                    cmd,
                    &pipes.temporal,
                    set0,
                    None,
                    low_w.div_ceil(8),
                    low_h.div_ceil(8),
                );
                compute_barrier(d, cmd);
            } else if Some(pass.pass_id) == fg.p_atrous {
                let pipes = temp_pipes.ok_or(Error::Resource("temporal pipelines"))?;
                let cur = &outs.slots[cur_slot];
                let cur_hist = cur.hist.as_ref().ok_or(Error::Resource("cur hist"))?;
                let atrous = outs.atrous.as_ref().ok_or(Error::Resource("atrous"))?;
                cur.gbuf.tex_guide.prepare_sampled(d, cmd);
                cur.gbuf.tex_ids.prepare_sampled(d, cmd);
                for iter in 0..atrous_iters {
                    let step = 1u32 << iter;
                    let src = if iter == 0 {
                        cur_hist
                    } else {
                        &atrous[((iter - 1) % 2) as usize]
                    };
                    let dst = &atrous[(iter % 2) as usize];
                    src.direct.prepare_sampled(d, cmd);
                    src.indirect.prepare_sampled(d, cmd);
                    src.spec.prepare_sampled(d, cmd);
                    src.moments.prepare_sampled(d, cmd);
                    dst.direct.prepare_storage(d, cmd);
                    dst.indirect.prepare_storage(d, cmd);
                    dst.spec.prepare_storage(d, cmd);
                    dst.moments.prepare_storage(d, cmd);
                    let aparams: [u32; 8] = [
                        low_w,
                        low_h,
                        step,
                        u32::from(gi_on),
                        4.0f32.to_bits(),
                        64.0f32.to_bits(),
                        0.02f32.to_bits(),
                        0,
                    ];
                    let pbuf = pass.push_storage(&aparams, "svgf atrous params")?;
                    let set0 = pass.descriptors.allocate_set(
                        &pipes.atrous.bindings,
                        pipes.atrous.set0_layout,
                        &[
                            (0, Res::Buffer(pbuf)),
                            (1, Res::SampledImage(src.direct.view)),
                            (2, Res::SampledImage(src.indirect.view)),
                            (3, Res::SampledImage(src.spec.view)),
                            (4, Res::SampledImage(src.moments.view)),
                            (5, Res::SampledImage(cur.gbuf.tex_guide.view)),
                            (6, Res::SampledImage(cur.gbuf.tex_ids.view)),
                            (7, Res::StorageImage(dst.direct.view)),
                            (8, Res::StorageImage(dst.indirect.view)),
                            (9, Res::StorageImage(dst.spec.view)),
                            (10, Res::StorageImage(dst.moments.view)),
                            (11, Res::Buffer(cur.gbuf.albedo_depth.raw)),
                        ],
                    )?;
                    dispatch_compute(
                        d,
                        cmd,
                        &pipes.atrous,
                        set0,
                        None,
                        low_w.div_ceil(8),
                        low_h.div_ceil(8),
                    );
                    compute_barrier(d, cmd);
                    if iter == 0 && gi_on {
                        // SVGF 1st-iteration Indirect GI feedback into `cur_hist.indirect`.
                        copy_image(d, cmd, &atrous[0].indirect, &cur_hist.indirect);
                        memory_barrier(
                            d,
                            cmd,
                            vk::PipelineStageFlags::TRANSFER,
                            vk::AccessFlags::TRANSFER_WRITE,
                            vk::PipelineStageFlags::COMPUTE_SHADER,
                            vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE,
                        );
                    }
                }
            } else if Some(pass.pass_id) == fg.p_upsample {
                let pipes = temp_pipes.ok_or(Error::Resource("temporal pipelines"))?;
                let (lo_dir, lo_ind, lo_spc) = select_irrad(outs, irrad_src);
                let low_gbuf = &outs.slots[cur_slot].gbuf;
                let hi_gbuf = select_native_gbuf(outs, cur_slot);
                lo_dir.prepare_sampled(d, cmd);
                lo_ind.prepare_sampled(d, cmd);
                lo_spc.prepare_sampled(d, cmd);
                outs.raw_emissive.prepare_sampled(d, cmd);
                low_gbuf.tex_guide.prepare_sampled(d, cmd);
                low_gbuf.tex_ids.prepare_sampled(d, cmd);
                hi_gbuf.tex_guide.prepare_sampled(d, cmd);
                hi_gbuf.tex_ids.prepare_sampled(d, cmd);
                let uparams: [u32; 8] = [
                    w,
                    h,
                    low_w,
                    low_h,
                    u32::from(opts.write_lighting),
                    slot_mask,
                    u32::from(opts.stylized),
                    u32::from(gi_on) | (u32::from(rscene.info().emitter_count > 0) << 1),
                ];
                let dst_lit = if upscaling {
                    &outs.final_lighting
                } else {
                    &outs.raw_lighting
                };
                let pbuf = pass.push_storage(&uparams, "upsample params")?;
                let set0 = pass.descriptors.allocate_set(
                    &pipes.upsample.bindings,
                    pipes.upsample.set0_layout,
                    &[
                        (0, Res::Buffer(pbuf)),
                        (1, Res::Buffer(outs.raw_lighting.raw)),
                        (2, Res::Buffer(low_gbuf.albedo_depth.raw)),
                        (3, Res::Buffer(hi_gbuf.albedo_depth.raw)),
                        (4, Res::SampledImage(lo_dir.view)),
                        (5, Res::SampledImage(lo_ind.view)),
                        (6, Res::SampledImage(lo_spc.view)),
                        (7, Res::SampledImage(outs.raw_emissive.view)),
                        (8, Res::SampledImage(low_gbuf.tex_guide.view)),
                        (9, Res::SampledImage(low_gbuf.tex_ids.view)),
                        (10, Res::SampledImage(hi_gbuf.tex_guide.view)),
                        (11, Res::SampledImage(hi_gbuf.tex_ids.view)),
                        (12, Res::Buffer(outs.final_beauty.raw)),
                        (13, Res::Buffer(dst_lit.raw)),
                    ],
                )?;
                dispatch_compute(
                    d,
                    cmd,
                    &pipes.upsample,
                    set0,
                    None,
                    w.div_ceil(8),
                    h.div_ceil(8),
                );
                compute_barrier(d, cmd);
            } else if Some(pass.pass_id) == fg.p_stylize {
                let pipes = sty_pipes.ok_or(Error::Resource("stylize pipelines"))?;
                let tables = sty_tables.ok_or(Error::Resource("stylize tables"))?;
                let fin_gbuf = select_native_gbuf(outs, cur_slot);
                let sty_dst = if post_on {
                    &outs.out_color
                } else {
                    &outs.out_beauty
                };

                if compose {
                    let (lo_dir, lo_ind, lo_spc) = select_irrad(outs, irrad_src);
                    let low_gbuf = &outs.slots[cur_slot].gbuf;
                    lo_dir.prepare_sampled(d, cmd);
                    lo_ind.prepare_sampled(d, cmd);
                    lo_spc.prepare_sampled(d, cmd);
                    outs.raw_emissive.prepare_sampled(d, cmd);
                    low_gbuf.tex_guide.prepare_sampled(d, cmd);
                    low_gbuf.tex_ids.prepare_sampled(d, cmd);
                    fin_gbuf.tex_guide.prepare_sampled(d, cmd);
                    fin_gbuf.tex_ids.prepare_sampled(d, cmd);

                    if tables.needs_ambient {
                        // SAFETY: `ambient_sums` has TRANSFER_DST.
                        unsafe {
                            d.cmd_fill_buffer(
                                cmd,
                                tables.ambient_sums.raw,
                                0,
                                tables.ambient_bytes,
                                0,
                            );
                        }
                        memory_barrier(
                            d,
                            cmd,
                            vk::PipelineStageFlags::TRANSFER,
                            vk::AccessFlags::TRANSFER_WRITE,
                            vk::PipelineStageFlags::COMPUTE_SHADER,
                            vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE,
                        );
                        let lo_px = (low_w as usize) * (low_h as usize);
                        let lo_groups = (lo_px as u32).div_ceil(64);
                        let aparams: [u32; 4] = [
                            low_w,
                            low_h,
                            scene.materials().len() as u32,
                            u32::from(gi_on),
                        ];
                        let abuf = pass.push_storage(&aparams, "ambient tex params")?;
                        let set0 = pass.descriptors.allocate_set(
                            &pipes.ambient_tex.bindings,
                            pipes.ambient_tex.set0_layout,
                            &[
                                (0, Res::Buffer(abuf)),
                                (1, Res::SampledImage(lo_ind.view)),
                                (2, Res::SampledImage(low_gbuf.tex_ids.view)),
                                (3, Res::Buffer(low_gbuf.albedo_depth.raw)),
                                (4, Res::Buffer(tables.ambient_sums.raw)),
                            ],
                        )?;
                        dispatch_compute(d, cmd, &pipes.ambient_tex, set0, None, lo_groups, 1);
                        compute_barrier(d, cmd);
                    }

                    let up_params: [u32; 8] = [
                        w,
                        h,
                        low_w,
                        low_h,
                        slot_mask,
                        u32::from(gi_on)
                            | (u32::from(rscene.info().emitter_count > 0) << 1)
                            | (u32::from(rc_on) << 2),
                        0,
                        0,
                    ];
                    if let Some(rc) = rc_res {
                        rc.stylize_guide.prepare_sampled(d, cmd);
                    }
                    let rc_sty_view = rc_res
                        .map(|r| r.stylize_guide.view)
                        .unwrap_or(low_gbuf.tex_guide.view);
                    let ubuf = pass.push_storage(&up_params, "upsample_stylize up_params")?;
                    let sbuf = pass.push_storage(&sty_params, "upsample_stylize sty_params")?;
                    let set0 = pass.descriptors.allocate_set(
                        &pipes.upsample_stylize.bindings,
                        pipes.upsample_stylize.set0_layout,
                        &[
                            (0, Res::Buffer(ubuf)),
                            (1, Res::Buffer(sbuf)),
                            (2, Res::Buffer(outs.raw_lighting.raw)),
                            (3, Res::Buffer(fin_gbuf.normals.raw)),
                            (4, Res::Buffer(fin_gbuf.albedo_depth.raw)),
                            (5, Res::Buffer(fin_gbuf.material_ids.raw)),
                            (6, Res::Buffer(tables.headers.raw)),
                            (7, Res::Buffer(tables.layers.raw)),
                            (8, Res::Buffer(tables.data.raw)),
                            (9, Res::Buffer(tables.tex_info.raw)),
                            (10, Res::Buffer(tables.texels.raw)),
                            (11, Res::Buffer(tables.ambient_sums.raw)),
                            (12, Res::Buffer(sty_dst.raw)),
                            (13, Res::Buffer(fin_gbuf.object_ids.raw)),
                            (14, Res::Buffer(rscene.instances().raw)),
                            (15, Res::Buffer(fin_gbuf.uv_sdf.raw)),
                            (16, Res::Buffer(fin_gbuf.tangents.raw)),
                            (17, Res::SampledImage(lo_dir.view)),
                            (18, Res::SampledImage(lo_ind.view)),
                            (19, Res::SampledImage(lo_spc.view)),
                            (20, Res::SampledImage(outs.raw_emissive.view)),
                            (21, Res::SampledImage(low_gbuf.tex_guide.view)),
                            (22, Res::SampledImage(low_gbuf.tex_ids.view)),
                            (23, Res::SampledImage(fin_gbuf.tex_guide.view)),
                            (24, Res::SampledImage(fin_gbuf.tex_ids.view)),
                            (25, Res::SampledImage(rc_sty_view)),
                        ],
                    )?;
                    dispatch_compute(
                        d,
                        cmd,
                        &pipes.upsample_stylize,
                        set0,
                        None,
                        w.div_ceil(8),
                        h.div_ceil(8),
                    );
                    compute_barrier(d, cmd);
                } else {
                    let fin_lit = &outs.raw_lighting;
                    let sbuf = pass.push_storage(&sty_params, "stylize params")?;
                    if tables.needs_ambient {
                        // SAFETY: `ambient_sums` has TRANSFER_DST.
                        unsafe {
                            d.cmd_fill_buffer(
                                cmd,
                                tables.ambient_sums.raw,
                                0,
                                tables.ambient_bytes,
                                0,
                            );
                        }
                        memory_barrier(
                            d,
                            cmd,
                            vk::PipelineStageFlags::TRANSFER,
                            vk::AccessFlags::TRANSFER_WRITE,
                            vk::PipelineStageFlags::COMPUTE_SHADER,
                            vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE,
                        );
                        let set0 = pass.descriptors.allocate_set(
                            &pipes.ambient.bindings,
                            pipes.ambient.set0_layout,
                            &[
                                (0, Res::Buffer(sbuf)),
                                (1, Res::Buffer(fin_lit.raw)),
                                (2, Res::Buffer(dummy_stats.raw)),
                                (3, Res::Buffer(fin_gbuf.albedo_depth.raw)),
                                (4, Res::Buffer(fin_gbuf.material_ids.raw)),
                                (5, Res::Buffer(tables.ambient_sums.raw)),
                            ],
                        )?;
                        dispatch_compute(d, cmd, &pipes.ambient, set0, None, ambient_groups, 1);
                        compute_barrier(d, cmd);
                    }
                    let set0 = pass.descriptors.allocate_set(
                        &pipes.stylize.bindings,
                        pipes.stylize.set0_layout,
                        &[
                            (0, Res::Buffer(sbuf)),
                            (1, Res::Buffer(fin_lit.raw)),
                            (2, Res::Buffer(dummy_stats.raw)),
                            (3, Res::Buffer(fin_gbuf.normals.raw)),
                            (4, Res::Buffer(fin_gbuf.albedo_depth.raw)),
                            (5, Res::Buffer(fin_gbuf.material_ids.raw)),
                            (6, Res::Buffer(tables.headers.raw)),
                            (7, Res::Buffer(tables.layers.raw)),
                            (8, Res::Buffer(tables.data.raw)),
                            (9, Res::Buffer(tables.tex_info.raw)),
                            (10, Res::Buffer(tables.texels.raw)),
                            (11, Res::Buffer(tables.ambient_sums.raw)),
                            (12, Res::Buffer(sty_dst.raw)),
                            (13, Res::Buffer(fin_gbuf.object_ids.raw)),
                            (14, Res::Buffer(rscene.instances().raw)),
                            (15, Res::Buffer(fin_gbuf.uv_sdf.raw)),
                            (16, Res::Buffer(fin_gbuf.tangents.raw)),
                        ],
                    )?;
                    dispatch_compute(
                        d,
                        cmd,
                        &pipes.stylize,
                        set0,
                        None,
                        w.div_ceil(8),
                        h.div_ceil(8),
                    );
                    compute_barrier(d, cmd);
                }
            } else if Some(pass.pass_id) == fg.p_post {
                let pipes = sty_pipes.ok_or(Error::Resource("stylize pipelines"))?;
                let tables = sty_tables.ok_or(Error::Resource("stylize tables"))?;
                let fin_gbuf = select_native_gbuf(outs, cur_slot);
                let post_in = if opts.stylized {
                    &outs.out_color
                } else if compose {
                    &outs.final_beauty
                } else {
                    &outs.raw_beauty
                };
                let sbuf = pass.push_storage(&sty_params, "postprocess params")?;
                let bloom_buf = bloom_scratch_ref.unwrap_or(post_in);
                if bloom_on {
                    let bset = pass.descriptors.allocate_set(
                        &pipes.bloom_h.bindings,
                        pipes.bloom_h.set0_layout,
                        &[
                            (0, Res::Buffer(sbuf)),
                            (1, Res::Buffer(post_in.raw)),
                            (2, Res::Buffer(bloom_buf.raw)),
                        ],
                    )?;
                    dispatch_compute(
                        d,
                        cmd,
                        &pipes.bloom_h,
                        bset,
                        None,
                        w.div_ceil(8),
                        h.div_ceil(8),
                    );
                    compute_barrier(d, cmd);
                }
                let set0 = pass.descriptors.allocate_set(
                    &pipes.postprocess.bindings,
                    pipes.postprocess.set0_layout,
                    &[
                        (0, Res::Buffer(sbuf)),
                        (1, Res::Buffer(post_in.raw)),
                        (2, Res::Buffer(fin_gbuf.normals.raw)),
                        (3, Res::Buffer(fin_gbuf.albedo_depth.raw)),
                        (4, Res::Buffer(fin_gbuf.object_ids.raw)),
                        (5, Res::Buffer(fin_gbuf.material_ids.raw)),
                        (6, Res::Buffer(tables.headers.raw)),
                        (7, Res::Buffer(outs.out_beauty.raw)),
                        (8, Res::Buffer(fin_gbuf.uv_sdf.raw)),
                        (9, Res::Buffer(fin_gbuf.coverage.raw)),
                        (10, Res::Buffer(tables.tex_info.raw)),
                        (11, Res::Buffer(tables.texels.raw)),
                        (12, Res::Buffer(fin_gbuf.motion.raw)),
                        (13, Res::Buffer(bloom_buf.raw)),
                    ],
                )?;
                dispatch_compute(
                    d,
                    cmd,
                    &pipes.postprocess,
                    set0,
                    None,
                    w.div_ceil(8),
                    h.div_ceil(8),
                );
                compute_barrier(d, cmd);
            }
            Ok(())
        })?;

        self.last_composed = compose;
        self.last_gbuf_slot = cur_slot;
        self.last_view = Some(*rscene.view());
        self.last_scene_rev = rscene.lighting_rev();
        self.last_full_scene_rev = rscene.scene_rev();
        if cull_on {
            let c = self.ctx.read_u32(&self.cull_counters, 4)?;
            self.last_cull_stats = CullStats {
                total_instances: c[0],
                visible_instances: c[1],
                frustum_culled: c[2],
                hiz_culled: c[3],
            };
            self.last_view_proj = Some(cam_mats.view_proj);
            self.hiz_valid = true;
        } else {
            let n = rscene.draw_items().len() as u32;
            self.last_cull_stats = CullStats {
                total_instances: n,
                visible_instances: n,
                frustum_culled: 0,
                hiz_culled: 0,
            };
            self.hiz_valid = false;
        }
        if gi_on {
            self.clear_gi_cache = false;
            self.gi_fast_decay_frames = self.gi_fast_decay_frames.saturating_sub(1);
        }
        if rc_on && let Some(rc) = self.rc_res.as_mut() {
            rc.advance();
        }
        if temporal_on {
            self.cur_slot = 1 - cur_slot;
            self.has_history = true;
        } else {
            self.has_history = false;
        }
        self.frame_index = self.frame_index.wrapping_add(1);
        Ok(timings)
    }

    /// Reads the last rendered linear HDR beauty image (`width * height` RGB pixels).
    pub fn read_beauty(&self) -> Vec<[f32; 3]> {
        let Some(outs) = self.outputs.as_ref() else {
            return Vec::new();
        };
        let pixels = (outs.width as usize) * (outs.height as usize);
        let src = if outs.post || outs.stylized {
            &outs.out_beauty
        } else if self.last_composed {
            &outs.final_beauty
        } else {
            &outs.raw_beauty
        };
        let Ok(raw) = self.ctx.read_f32(src, pixels * 3) else {
            return Vec::new();
        };
        raw.as_chunks::<3>().0.to_vec()
    }

    /// Reads the last rendered physical (pre-stylization) beauty image at native resolution.
    pub fn read_physical_beauty(&self) -> Vec<[f32; 3]> {
        let Some(outs) = self.outputs.as_ref() else {
            return Vec::new();
        };
        let pixels = (outs.width as usize) * (outs.height as usize);
        let src = if self.last_composed {
            &outs.final_beauty
        } else {
            &outs.raw_beauty
        };
        let Ok(raw) = self.ctx.read_f32(src, pixels * 3) else {
            return Vec::new();
        };
        raw.as_chunks::<3>().0.to_vec()
    }

    /// Reads the last rendered native-resolution G-Buffer (`normals` + Verion [`Aovs`]).
    pub fn read_aovs(&self) -> Option<(Vec<[f32; 3]>, Aovs)> {
        let outs = self.outputs.as_ref()?;
        let pixels = (outs.width as usize) * (outs.height as usize);
        let gb = select_native_gbuf(outs, self.last_gbuf_slot);
        let ns = self.ctx.read_f32(&gb.normals, pixels * 3).ok()?;
        let ad = self.ctx.read_f32(&gb.albedo_depth, pixels * 4).ok()?;
        let ids = self.ctx.read_u32(&gb.object_ids, pixels).ok()?;
        let mids = self.ctx.read_u32(&gb.material_ids, pixels).ok()?;
        let cov = self.ctx.read_f32(&gb.coverage, pixels).ok()?;
        let mot = self.ctx.read_f32(&gb.motion, pixels * 2).ok()?;
        let uvsdf = self.ctx.read_f32(&gb.uv_sdf, pixels * 3).ok()?;
        let tans = self.ctx.read_f32(&gb.tangents, pixels * 3).ok()?;
        let ad = ad.as_chunks::<4>().0;
        let uvsdf = uvsdf.as_chunks::<3>().0;
        Some((
            ns.as_chunks::<3>().0.to_vec(),
            Aovs {
                albedo: ad.iter().map(|p| [p[0], p[1], p[2]]).collect(),
                depth: ad.iter().map(|p| p[3]).collect(),
                object_id: ids,
                material_id: mids,
                coverage: cov,
                motion: mot.as_chunks::<2>().0.to_vec(),
                uv: uvsdf.iter().map(|p| [p[0], p[1]]).collect(),
                face_sdf: uvsdf.iter().map(|p| p[2]).collect(),
                tangent: tans.as_chunks::<3>().0.to_vec(),
            },
        ))
    }

    /// Reads the last rendered native-resolution [`LightingAovs`] when `write_lighting` or
    /// `stylized` was enabled.
    pub fn read_lighting(&self) -> Option<LightingAovs> {
        let outs = self.outputs.as_ref()?;
        if !outs.write_lighting {
            return None;
        }
        let pixels = (outs.width as usize) * (outs.height as usize);
        let upscaling = outs.low_w != outs.width || outs.low_h != outs.height;
        let src = if upscaling {
            &outs.final_lighting
        } else {
            &outs.raw_lighting
        };
        let raw = self.ctx.read_f32(src, pixels * LIGHTING_STRIDE).ok()?;
        let inv = vec![1.0f32; pixels];
        Some(verion_gpu::readback::lighting(&raw, &inv))
    }

    pub fn resolution(&self) -> Option<(u32, u32)> {
        self.outputs.as_ref().map(|o| (o.width, o.height))
    }

    #[allow(clippy::too_many_arguments)]
    fn ensure_frame_resources(
        &mut self,
        width: u32,
        height: u32,
        low_w: u32,
        low_h: u32,
        write_lighting: bool,
        cull: bool,
        gi: bool,
        rc_gi: bool,
        restir_di: bool,
        temporal: bool,
        atrous: bool,
        stylized: bool,
        post: bool,
    ) -> Result<(), Error> {
        let upscale = low_w != width || low_h != height;
        let compose = temporal || upscale;
        let key = GraphKey {
            width,
            height,
            low_w,
            low_h,
            cull,
            gi,
            rc_gi,
            restir_di,
            temporal,
            atrous,
            upscale,
            compose,
            stylized,
            post,
        };
        if self.graph.as_ref().is_none_or(|g| g.key != key) {
            let mut g = RenderGraph::new();
            let (p_cull, cull_tok) = if cull {
                let tok = g.add_transient("indirect_args", ResourceKind::Buffer { bytes: 4 });
                let p = g.add_pass("cull_indirect", PassKind::Compute, vec![], vec![tok]);
                (Some(p), Some(tok))
            } else {
                (None, None)
            };
            let depth = g.add_transient(
                "depth",
                ResourceKind::Texture {
                    format: TextureFormat::Depth32Float,
                    width,
                    height,
                },
            );
            let vbuf = g.add_transient(
                "vbuffer",
                ResourceKind::Texture {
                    format: TextureFormat::Rg32Uint,
                    width,
                    height,
                },
            );
            let vis_reads: Vec<_> = cull_tok.into_iter().collect();
            let p_vis = g.add_pass("visibility", PassKind::Raster, vis_reads, vec![depth, vbuf]);
            let p_hiz = if cull {
                Some(g.add_pass("hiz_downsample", PassKind::Compute, vec![depth], vec![]))
            } else {
                None
            };

            let hi_gbuf_tok = if upscale {
                Some(g.add_transient("hi_gbuf", ResourceKind::Buffer { bytes: 4 }))
            } else {
                None
            };
            let p_gbuf = hi_gbuf_tok.map(|tok| {
                g.add_pass(
                    "resolve_gbuffer",
                    PassKind::Compute,
                    vec![depth, vbuf],
                    vec![tok],
                )
            });

            let mut cur_tok = g.add_transient("raw_lighting", ResourceKind::Buffer { bytes: 4 });
            let p_resolve = g.add_pass(
                "resolve_direct",
                PassKind::Compute,
                vec![depth, vbuf],
                vec![cur_tok],
            );

            let (p_rc_restir_init, p_rc_restir_spatial) = if restir_di {
                let t_ri = g.add_transient("rc_restir_init", ResourceKind::Buffer { bytes: 4 });
                let t_rs = g.add_transient("rc_restir_out", ResourceKind::Buffer { bytes: 4 });
                let p_ri = g.add_pass(
                    "rc_restir_init",
                    PassKind::Compute,
                    vec![cur_tok],
                    vec![t_ri],
                );
                let p_rs = g.add_pass(
                    "rc_restir_spatial",
                    PassKind::Compute,
                    vec![cur_tok, t_ri],
                    vec![t_rs],
                );
                cur_tok = t_rs;
                (Some(p_ri), Some(p_rs))
            } else {
                (None, None)
            };

            let (
                p_gi_trace,
                p_rc_place,
                p_rc_world_mark,
                p_rc_world_trace,
                p_rc_world_filter,
                p_rc_probe_pdf,
                p_rc_trace,
                p_rc_filter,
                p_rc_sh,
                p_rc_gather,
                p_rc_gather_spec,
                p_gi_cache,
            ) = if rc_gi {
                let t_place = g.add_transient("rc_probes", ResourceKind::Buffer { bytes: 4 });
                let t_wmark = g.add_transient("rc_wrc_q", ResourceKind::Buffer { bytes: 4 });
                let t_wtrace = g.add_transient("rc_wrc_atlas", ResourceKind::Buffer { bytes: 4 });
                let t_wfilt = g.add_transient("rc_wrc_filt", ResourceKind::Buffer { bytes: 4 });
                let t_pdf = g.add_transient("rc_pdf", ResourceKind::Buffer { bytes: 4 });
                let t_trace = g.add_transient("rc_rad", ResourceKind::Buffer { bytes: 4 });
                let t_filt = g.add_transient("rc_filt", ResourceKind::Buffer { bytes: 4 });
                let t_sh = g.add_transient("rc_sh", ResourceKind::Buffer { bytes: 4 });
                let t_gather = g.add_transient("gi_irrad_diff", ResourceKind::Buffer { bytes: 4 });
                let t_gather_spec = g.add_transient("gi_irrad", ResourceKind::Buffer { bytes: 4 });
                let p_pl = g.add_pass(
                    "rc_probe_place",
                    PassKind::Compute,
                    vec![cur_tok],
                    vec![t_place],
                );
                let p_wm = g.add_pass(
                    "rc_world_mark",
                    PassKind::Compute,
                    vec![t_place],
                    vec![t_wmark],
                );
                let p_wt = g.add_pass(
                    "rc_world_trace",
                    PassKind::Compute,
                    vec![t_wmark],
                    vec![t_wtrace],
                );
                let p_wf = g.add_pass(
                    "rc_world_filter",
                    PassKind::Compute,
                    vec![t_wmark, t_wtrace],
                    vec![t_wfilt],
                );
                let p_pdf = g.add_pass(
                    "rc_probe_pdf",
                    PassKind::Compute,
                    vec![t_place, t_wfilt],
                    vec![t_pdf],
                );
                let p_tr = g.add_pass(
                    "rc_probe_trace",
                    PassKind::Compute,
                    vec![cur_tok, t_place, t_wfilt, t_pdf],
                    vec![t_trace],
                );
                let p_fi = g.add_pass(
                    "rc_probe_filter",
                    PassKind::Compute,
                    vec![t_place, t_trace],
                    vec![t_filt],
                );
                let p_sh = g.add_pass(
                    "rc_probe_sh",
                    PassKind::Compute,
                    vec![t_place, t_filt],
                    vec![t_sh],
                );
                let p_ga = g.add_pass(
                    "rc_gather",
                    PassKind::Compute,
                    vec![cur_tok, t_place, t_filt, t_sh],
                    vec![t_gather],
                );
                let p_gs = g.add_pass(
                    "rc_gather_spec",
                    PassKind::Compute,
                    vec![t_gather],
                    vec![t_gather_spec],
                );
                let p_gc = g.add_pass(
                    "rc_sharc_resolve",
                    PassKind::Compute,
                    vec![t_trace, t_gather_spec],
                    vec![],
                );
                cur_tok = t_gather_spec;
                (
                    None,
                    Some(p_pl),
                    Some(p_wm),
                    Some(p_wt),
                    Some(p_wf),
                    Some(p_pdf),
                    Some(p_tr),
                    Some(p_fi),
                    Some(p_sh),
                    Some(p_ga),
                    Some(p_gs),
                    Some(p_gc),
                )
            } else if gi {
                let gi_tok = g.add_transient("gi_irrad", ResourceKind::Buffer { bytes: 4 });
                let p_gt = g.add_pass("gi_trace", PassKind::Compute, vec![cur_tok], vec![gi_tok]);
                let p_gc = g.add_pass("gi_cache_resolve", PassKind::Compute, vec![gi_tok], vec![]);
                cur_tok = gi_tok;
                (
                    Some(p_gt),
                    None,
                    None,
                    None,
                    None,
                    None,
                    None,
                    None,
                    None,
                    None,
                    None,
                    Some(p_gc),
                )
            } else {
                (
                    None, None, None, None, None, None, None, None, None, None, None, None,
                )
            };

            let p_temporal = if temporal {
                let next = g.add_transient("svgf_temporal_out", ResourceKind::Buffer { bytes: 4 });
                let p = g.add_pass(
                    "svgf_temporal",
                    PassKind::Compute,
                    vec![cur_tok],
                    vec![next],
                );
                cur_tok = next;
                Some(p)
            } else {
                None
            };

            let p_atrous = if atrous {
                let next = g.add_transient("svgf_atrous_out", ResourceKind::Buffer { bytes: 4 });
                let p = g.add_pass("svgf_atrous", PassKind::Compute, vec![cur_tok], vec![next]);
                cur_tok = next;
                Some(p)
            } else {
                None
            };

            let p_upsample = if compose && !stylized {
                let next = g.add_transient("upsampled_lighting", ResourceKind::Buffer { bytes: 4 });
                let mut reads = vec![cur_tok];
                if let Some(hi_tok) = hi_gbuf_tok {
                    reads.push(hi_tok);
                }
                let p = g.add_pass("upsample_lighting", PassKind::Compute, reads, vec![next]);
                cur_tok = next;
                Some(p)
            } else {
                None
            };

            let p_stylize = if stylized {
                let sty_tok = g.add_transient("stylized_color", ResourceKind::Buffer { bytes: 4 });
                let mut reads = vec![cur_tok];
                if compose && let Some(hi_tok) = hi_gbuf_tok {
                    reads.push(hi_tok);
                }
                let name = if compose {
                    "upsample_stylize"
                } else {
                    "stylize"
                };
                let p_s = g.add_pass(name, PassKind::Compute, reads, vec![sty_tok]);
                cur_tok = sty_tok;
                Some(p_s)
            } else {
                None
            };
            let p_post = if post {
                Some(g.add_pass("postprocess", PassKind::Compute, vec![cur_tok], vec![]))
            } else {
                None
            };

            let compiled = g
                .compile()
                .map_err(|e| Error::Scene(format!("render graph error: {e}")))?;
            self.graph = Some(FrameGraph {
                key,
                compiled,
                depth,
                vbuf,
                p_cull,
                p_vis,
                p_hiz,
                p_gbuf,
                p_resolve,
                p_rc_restir_init,
                p_rc_restir_spatial,
                p_gi_trace,
                p_rc_place,
                p_rc_world_mark,
                p_rc_world_trace,
                p_rc_world_filter,
                p_rc_probe_pdf,
                p_rc_trace,
                p_rc_filter,
                p_rc_sh,
                p_rc_gather,
                p_rc_gather_spec,
                p_gi_cache,
                p_temporal,
                p_atrous,
                p_upsample,
                p_stylize,
                p_post,
            });
        }

        let need_lighting = write_lighting || stylized;
        let realloc = self.outputs.as_ref().is_none_or(|o| {
            o.width != width
                || o.height != height
                || o.low_w != low_w
                || o.low_h != low_h
                || o.write_lighting != need_lighting
                || o.temporal_enabled != temporal
                || o.stylized != stylized
                || o.post != post
        });
        if realloc {
            self.outputs = Some(FrameOutputs::allocate(
                &self.ctx,
                width,
                height,
                low_w,
                low_h,
                need_lighting,
                temporal,
                stylized,
                post,
            )?);
            self.has_history = false;
            self.hiz_valid = false;
            self.cur_slot = 0;
        }
        Ok(())
    }
}

#[allow(clippy::too_many_arguments)]
fn encode_resolve(
    pass: &crate::PassContext<'_>,
    pipe: &ComputePipeline,
    vbuf_img: &Image,
    rscene: &VulkanRenderScene,
    params_buf: vk::Buffer,
    outs: &FrameOutputs,
    gbuf: &GbufSet,
    w: u32,
    h: u32,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    outs.raw_direct.prepare_storage(d, cmd);
    outs.raw_indirect.prepare_storage(d, cmd);
    outs.raw_spec.prepare_storage(d, cmd);
    outs.raw_emissive.prepare_storage(d, cmd);
    gbuf.tex_guide.prepare_storage(d, cmd);
    gbuf.tex_ids.prepare_storage(d, cmd);

    let prev_pos = rscene
        .prev_positions()
        .unwrap_or_else(|| rscene.positions());
    let set0 = pass.descriptors.allocate_set(
        &pipe.bindings,
        pipe.set0_layout,
        &[
            (0, Res::SampledImage(vbuf_img.view)),
            (1, Res::Accel(rscene.tlas().raw)),
            (2, Res::Buffer(rscene.positions().raw)),
            (3, Res::Buffer(prev_pos.raw)),
            (4, Res::Buffer(rscene.indices().raw)),
            (5, Res::Buffer(rscene.instances().raw)),
            (6, Res::Buffer(rscene.prev_instances().raw)),
            (7, Res::Buffer(rscene.materials().raw)),
            (8, Res::Buffer(rscene.lights().raw)),
            (9, Res::Buffer(rscene.emitters().raw)),
            (10, Res::Buffer(rscene.emit_cdf().raw)),
            (11, Res::Buffer(rscene.env().pixels.raw)),
            (12, Res::Buffer(rscene.uvs().raw)),
            (13, Res::Buffer(rscene.vnormals().raw)),
            (14, Res::Buffer(rscene.vface_sdf().raw)),
            (15, Res::Buffer(params_buf)),
            (16, Res::Buffer(outs.raw_beauty.raw)),
            (17, Res::Buffer(outs.raw_lighting.raw)),
            (18, Res::Buffer(gbuf.normals.raw)),
            (19, Res::Buffer(gbuf.albedo_depth.raw)),
            (20, Res::Buffer(gbuf.object_ids.raw)),
            (21, Res::Buffer(gbuf.material_ids.raw)),
            (22, Res::Buffer(gbuf.coverage.raw)),
            (23, Res::Buffer(gbuf.motion.raw)),
            (24, Res::Buffer(gbuf.uv_sdf.raw)),
            (25, Res::Buffer(gbuf.tangents.raw)),
            (26, Res::StorageImage(outs.raw_direct.view)),
            (27, Res::StorageImage(outs.raw_indirect.view)),
            (28, Res::StorageImage(outs.raw_spec.view)),
            (29, Res::StorageImage(outs.raw_emissive.view)),
            (30, Res::StorageImage(gbuf.tex_guide.view)),
            (31, Res::StorageImage(gbuf.tex_ids.view)),
        ],
    )?;
    dispatch_compute(
        d,
        cmd,
        pipe,
        set0,
        Some(rscene.textures().set),
        w.div_ceil(8),
        h.div_ceil(8),
    );
    compute_barrier(d, cmd);
    Ok(())
}

fn ensure_framebuffer(
    ctx: &VulkanContext,
    cache: &mut Option<CachedFramebuffer>,
    render_pass: vk::RenderPass,
    vbuf: &Image,
    depth: &Image,
    width: u32,
    height: u32,
) -> Result<vk::Framebuffer, Error> {
    if let Some(fb) = cache.as_ref()
        && fb.vbuf_view == vbuf.view
        && fb.depth_view == depth.view
        && fb.width == width
        && fb.height == height
    {
        return Ok(fb.raw);
    }
    let attachments = [vbuf.view, depth.view];
    // SAFETY: `render_pass` and both image views are valid; old framebuffer is destroyed on drop.
    let raw = unsafe {
        ctx.device().create_framebuffer(
            &vk::FramebufferCreateInfo::default()
                .render_pass(render_pass)
                .attachments(&attachments)
                .width(width)
                .height(height)
                .layers(1),
            None,
        )?
    };
    *cache = Some(CachedFramebuffer {
        ctx: ctx.clone(),
        raw,
        vbuf_view: vbuf.view,
        depth_view: depth.view,
        width,
        height,
    });
    Ok(raw)
}

fn dispatch_compute(
    d: &ash::Device,
    cmd: vk::CommandBuffer,
    pipe: &ComputePipeline,
    set0: vk::DescriptorSet,
    set1: Option<vk::DescriptorSet>,
    gx: u32,
    gy: u32,
) {
    // SAFETY: pipeline, layouts, and descriptor sets outlive submission.
    unsafe {
        d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipe.raw);
        if let Some(s1) = set1.filter(|_| pipe.has_set1) {
            d.cmd_bind_descriptor_sets(
                cmd,
                vk::PipelineBindPoint::COMPUTE,
                pipe.layout,
                0,
                &[set0, s1],
                &[],
            );
        } else {
            d.cmd_bind_descriptor_sets(
                cmd,
                vk::PipelineBindPoint::COMPUTE,
                pipe.layout,
                0,
                &[set0],
                &[],
            );
        }
        d.cmd_dispatch(cmd, gx.max(1), gy.max(1), 1);
    }
}

fn compute_barrier(d: &ash::Device, cmd: vk::CommandBuffer) {
    memory_barrier(
        d,
        cmd,
        vk::PipelineStageFlags::COMPUTE_SHADER,
        vk::AccessFlags::SHADER_WRITE,
        vk::PipelineStageFlags::COMPUTE_SHADER | vk::PipelineStageFlags::TRANSFER,
        vk::AccessFlags::SHADER_READ
            | vk::AccessFlags::SHADER_WRITE
            | vk::AccessFlags::TRANSFER_READ,
    );
}

fn select_irrad(outs: &FrameOutputs, which: InternalIrradSource) -> (&Image, &Image, &Image) {
    match which {
        InternalIrradSource::Raw => (&outs.raw_direct, &outs.raw_indirect, &outs.raw_spec),
        InternalIrradSource::Hist(s) => {
            let h = outs.slots[s].hist.as_ref().unwrap();
            (&h.direct, &h.indirect, &h.spec)
        }
        InternalIrradSource::Atrous(i) => {
            let a = &outs.atrous.as_ref().unwrap()[i];
            (&a.direct, &a.indirect, &a.spec)
        }
    }
}

fn select_native_gbuf(outs: &FrameOutputs, cur_slot: usize) -> &GbufSet {
    outs.native_gbuf
        .as_ref()
        .unwrap_or(&outs.slots[cur_slot].gbuf)
}

fn alloc_gpu_buf(ctx: &VulkanContext, bytes: u64, name: &'static str) -> Result<Buffer, Error> {
    Buffer::new(ctx, bytes.max(4), SSBO_RW, MemoryLocation::GpuOnly, name)
}

fn alloc_rw_image(
    ctx: &VulkanContext,
    format: vk::Format,
    width: u32,
    height: u32,
    name: &'static str,
) -> Result<Image, Error> {
    Image::new(
        ctx,
        width,
        height,
        1,
        format,
        vk::ImageUsageFlags::SAMPLED
            | vk::ImageUsageFlags::STORAGE
            | vk::ImageUsageFlags::TRANSFER_SRC
            | vk::ImageUsageFlags::TRANSFER_DST,
        name,
    )
}

#[allow(clippy::too_many_arguments)]
fn build_cull_params(
    cam_mats: &aerion_core::CameraMatrices,
    prev_vp: &[[f32; 4]; 4],
    instance_count: u32,
    enable_frustum: bool,
    enable_hiz: bool,
    hiz_w: u32,
    hiz_h: u32,
    hiz_mips: u32,
    hiz_bias: f32,
) -> [u32; CULL_PARAM_WORDS] {
    let mut p = [0u32; CULL_PARAM_WORDS];
    let planes = cam_mats.frustum_planes();
    for (pi, pl) in planes.iter().enumerate() {
        for c in 0..4 {
            p[pi * 4 + c] = pl[c].to_bits();
        }
    }
    for (col, v) in prev_vp.iter().enumerate() {
        for row in 0..4 {
            p[24 + col * 4 + row] = v[row].to_bits();
        }
    }
    p[40] = instance_count;
    p[41] = u32::from(enable_frustum);
    p[42] = u32::from(enable_hiz);
    p[43] = hiz_w;
    p[44] = hiz_h;
    p[45] = hiz_mips;
    p[46] = hiz_bias.to_bits();
    p
}

#[allow(clippy::too_many_arguments)]
fn build_resolve_params(
    rscene: &VulkanRenderScene,
    prev_view: Option<&View>,
    width: u32,
    height: u32,
    vbuf_width: u32,
    vbuf_height: u32,
    jitter_px: [f32; 2],
    frame_index: u32,
    opts: RenderOptions,
    skip_lighting: bool,
    need_extra_gbuf: bool,
) -> [u32; RESOLVE_PARAM_WORDS] {
    let mut p = [0u32; RESOLVE_PARAM_WORDS];
    let info = rscene.info();
    let view = rscene.view();
    p[0] = width;
    p[1] = height;
    p[2] = view.camera[2].to_bits();
    p[3] = u32::from(prev_view.is_some());
    p[4] = frame_index;
    p[5] = info.light_count;
    p[6] = info.emitter_count;
    p[7] = info.env_width;
    p[8] = info.env_height;
    p[9] = u32::from(info.has_translucent);
    p[10] = u32::from(opts.multiscatter);
    p[11] = u32::from(info.transparent_background);
    p[12] = u32::from(opts.write_lighting && !skip_lighting);
    p[14] = info.sky[0].to_bits();
    p[15] = info.sky[1].to_bits();
    p[16] = info.sky[2].to_bits();
    p[17] = view.shift[0].to_bits();
    p[18] = view.shift[1].to_bits();
    for (i, &v) in view.camera[4..16].iter().enumerate() {
        p[21 + i] = v.to_bits();
    }
    if let Some(prev) = prev_view {
        p[13] = prev.camera[2].to_bits();
        p[19] = prev.shift[0].to_bits();
        p[20] = prev.shift[1].to_bits();
        let w2c = invert_rigid_3x4(&prev.camera[4..16]);
        for (i, v) in w2c.iter().flatten().enumerate() {
            p[33 + i] = v.to_bits();
        }
    }
    p[45] = opts.area_light_samples.max(1);
    p[46] = opts.env_diffuse_scale.to_bits();
    let use_restir_di = opts.gi.enabled
        && opts.gi.algorithm == aerion_core::GiAlgorithm::RadianceCache
        && opts.gi.rc.restir_di;
    p[47] = u32::from(skip_lighting)
        | (u32::from(need_extra_gbuf) << 1)
        | (u32::from(use_restir_di) << 2)
        | ((rscene.active_slot_mask() & 0xFu32) << 8);
    p[48] = vbuf_width;
    p[49] = vbuf_height;
    p[50] = jitter_px[0].to_bits();
    p[51] = jitter_px[1].to_bits();
    p[58] = u32::from(view.orthographic)
        | (u32::from(prev_view.is_some_and(|pv| pv.orthographic)) << 1);
    p[59] = view.pixel_aspect.to_bits();
    p
}

#[allow(clippy::too_many_arguments)]
fn build_gi_params(
    rscene: &VulkanRenderScene,
    width: u32,
    height: u32,
    vbuf_width: u32,
    vbuf_height: u32,
    jitter_px: [f32; 2],
    frame_index: u32,
    opts: RenderOptions,
    compose: bool,
    base_cell: f32,
    has_prev_screen: bool,
) -> [u32; GI_PARAM_WORDS] {
    let mut p = [0u32; GI_PARAM_WORDS];
    let base = build_resolve_params(
        rscene,
        None,
        width,
        height,
        vbuf_width,
        vbuf_height,
        jitter_px,
        frame_index,
        opts,
        compose,
        false,
    );
    p[..RESOLVE_PARAM_WORDS].copy_from_slice(&base);
    let cur_w2c = invert_rigid_3x4(&rscene.view().camera[4..16]);
    for (i, v) in cur_w2c.iter().flatten().enumerate() {
        p[33 + i] = v.to_bits();
    }
    let mut flags = 0u32;
    if opts.gi.screen_space_trace {
        flags |= 1u32;
    }
    if opts.gi.specular_reflections {
        flags |= 2u32;
    }
    if opts.gi.hash_cache {
        flags |= 4u32;
    }
    if opts.gi.ambient_occlusion {
        flags |= 8u32;
    }
    p[52] = flags;
    p[53] = base_cell.to_bits();
    p[54] = opts.gi.max_radiance.to_bits();
    p[55] = u32::from(has_prev_screen);
    p[56] = opts.gi.ao_radius.clamp(0.05, 8.0).to_bits();
    p[57] = opts.gi.ao_strength.clamp(0.0, 2.0).to_bits();
    p
}

fn invert_rigid_3x4(c2w: &[f32]) -> [[f32; 4]; 3] {
    let t = [c2w[3], c2w[7], c2w[11]];
    let mut out = [[0.0f32; 4]; 3];
    for r in 0..3 {
        out[r][0] = c2w[r];
        out[r][1] = c2w[4 + r];
        out[r][2] = c2w[8 + r];
        out[r][3] = -(c2w[r] * t[0] + c2w[4 + r] * t[1] + c2w[8 + r] * t[2]);
    }
    out
}
