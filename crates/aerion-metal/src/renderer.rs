//! Aerion Metal Renderer:
//! - A1: Raster Visibility Buffer + Compute Resolve + Hardware RayQuery Direct Lighting
//! - A2: Verion-shared GPU Stylization & PostProcess (`stylize.slang`, `postprocess.slang`)
//! - A3: Texture-packed SVGF Temporal Stabilization + Edge-Avoiding À-Trous + Joint-Bilateral Upsampling

use std::{cell::OnceCell, collections::HashMap, ptr::NonNull};

use aerion_core::{
    CompiledGraph, CullStats, FrameTimings, PassId, PassKind, RenderGraph, ResourceId,
    ResourceKind, TextureFormat, halton_jitter,
};
use objc2::runtime::ProtocolObject;
use objc2_foundation::{NSRange, NSString};
use objc2_metal::{
    MTLArgumentEncoder, MTLBarrierScope, MTLBlitCommandEncoder, MTLBuffer, MTLClearColor,
    MTLCommandBuffer, MTLCommandEncoder, MTLCommandQueue, MTLCompareFunction,
    MTLComputeCommandEncoder, MTLComputePipelineState, MTLCullMode, MTLDataType,
    MTLDepthStencilDescriptor, MTLDepthStencilState, MTLDevice, MTLFunction,
    MTLFunctionConstantValues, MTLIndexType, MTLLibrary, MTLLoadAction, MTLOrigin, MTLPixelFormat,
    MTLPrimitiveType, MTLRenderCommandEncoder, MTLRenderPassDescriptor,
    MTLRenderPipelineDescriptor, MTLRenderPipelineState, MTLResourceOptions, MTLResourceUsage,
    MTLSize, MTLStorageMode, MTLStoreAction, MTLTexture, MTLTextureDescriptor, MTLTextureType,
    MTLTextureUsage,
};
use verion_gpu::{
    Aovs, LightingAovs,
    pack::View,
    stylize::{self, STYLIZE_PARAM_WORDS},
};
use verion_scene::Scene;

use crate::{
    Error, MetalContext, MetalGraphExecutor, MetalRenderScene, Obj, PassContext, upload_shared,
};

const CULL_INDIRECT_MSL: &str = include_str!("../shaders/cull_indirect.metal");
const HIZ_DOWNSAMPLE_MSL: &str = include_str!("../shaders/hiz_downsample.metal");
const VBUFFER_MSL: &str = include_str!("../shaders/vbuffer.metal");
const RESOLVE_GBUFFER_MSL: &str = include_str!("../shaders/resolve_gbuffer.metal");
const RESOLVE_DIRECT_MSL: &str = include_str!("../shaders/resolve_direct.metal");
const GI_TRACE_MSL: &str = include_str!("../shaders/gi_trace.metal");
const GI_CACHE_RESOLVE_MSL: &str = include_str!("../shaders/gi_cache_resolve.metal");
const SVGF_TEMPORAL_MSL: &str = include_str!("../shaders/svgf_temporal.metal");
const SVGF_ATROUS_MSL: &str = include_str!("../shaders/svgf_atrous.metal");
const UPSAMPLE_LIGHTING_MSL: &str = include_str!("../shaders/upsample_lighting.metal");
const UPSAMPLE_STYLIZE_MSL: &str = include_str!("../shaders/upsample_stylize.metal");
const STYLIZE_AMBIENT_TEX_MSL: &str = include_str!("../shaders/stylize_ambient_tex.metal");
const STYLIZE_AMBIENT_MSL: &str =
    include_str!("../../verion-gpu-metal/shaders/stylize_ambient.metal");
const STYLIZE_MSL: &str = include_str!("../../verion-gpu-metal/shaders/stylize.metal");
const BLOOM_H_MSL: &str = include_str!("../../verion-gpu-metal/shaders/bloom_h.metal");
const POSTPROCESS_MSL: &str = include_str!("../../verion-gpu-metal/shaders/postprocess.metal");

const CULL_PARAM_WORDS: usize = 48;
const RESOLVE_PARAM_WORDS: usize = 60;
const GI_PARAM_WORDS: usize = 60;
const GI_HASH_CAPACITY: u32 = 262_144;
const LIGHTING_STRIDE: usize = 89;

pub use aerion_core::RenderOptions;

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

struct CullPipelines {
    cull: Obj<dyn MTLComputePipelineState>,
    hiz: Obj<dyn MTLComputePipelineState>,
}

impl CullPipelines {
    fn new(ctx: &MetalContext) -> Result<Self, Error> {
        Ok(Self {
            cull: compile_compute(ctx, CULL_INDIRECT_MSL, "cull_indirect")?,
            hiz: compile_compute(ctx, HIZ_DOWNSAMPLE_MSL, "hiz_downsample")?,
        })
    }
}

/// Conservative max-depth `R32Float` Hi-Z mip pyramid built from the Visibility Buffer depth.
struct HiZPyramid {
    tex: Obj<dyn MTLTexture>,
    mips: Vec<(u32, u32, Obj<dyn MTLTexture>)>,
    width: u32,
    height: u32,
}

impl HiZPyramid {
    fn allocate(ctx: &MetalContext, screen_w: u32, screen_h: u32) -> Result<Self, Error> {
        // Power-of-two Hi-Z dimensions (max 512x256 -> 10 mips = 2 dispatches / 1 barrier) so
        // every mip reduces cleanly in groupshared 16x16 tiles while mip 0 takes the exact
        // conservative max depth across each screen footprint.
        let width = (screen_w / 2).max(1).next_power_of_two().min(512);
        let height = (screen_h / 2).max(1).next_power_of_two().min(256);
        let mip_count = (width.max(height).ilog2() + 1) as usize;
        let desc = MTLTextureDescriptor::new();
        desc.setPixelFormat(MTLPixelFormat::R32Float);
        // SAFETY: `width`, `height`, and `mip_count` are positive (`>= 1`).
        unsafe {
            desc.setWidth(width as usize);
            desc.setHeight(height as usize);
            desc.setMipmapLevelCount(mip_count);
        }
        desc.setStorageMode(MTLStorageMode::Private);
        desc.setUsage(MTLTextureUsage::ShaderRead | MTLTextureUsage::ShaderWrite);
        let tex = ctx
            .device()
            .newTextureWithDescriptor(&desc)
            .ok_or(Error::Resource("hiz pyramid"))?;
        let mut mips = Vec::with_capacity(mip_count);
        for level in 0..mip_count {
            let mw = (width >> level).max(1);
            let mh = (height >> level).max(1);
            // SAFETY: `level < mip_count` and single slice `0..1` on a 2D texture.
            let view = unsafe {
                tex.newTextureViewWithPixelFormat_textureType_levels_slices(
                    MTLPixelFormat::R32Float,
                    MTLTextureType::Type2D,
                    NSRange::new(level, 1),
                    NSRange::new(0, 1),
                )
            }
            .ok_or(Error::Resource("hiz mip view"))?;
            mips.push((mw, mh, view));
        }
        Ok(Self {
            tex,
            mips,
            width,
            height,
        })
    }
}

struct GbufSet {
    normals: Obj<dyn MTLBuffer>,
    albedo_depth: Obj<dyn MTLBuffer>,
    object_ids: Obj<dyn MTLBuffer>,
    material_ids: Obj<dyn MTLBuffer>,
    coverage: Obj<dyn MTLBuffer>,
    motion: Obj<dyn MTLBuffer>,
    uv_sdf: Obj<dyn MTLBuffer>,
    tangents: Obj<dyn MTLBuffer>,
    tex_guide: Obj<dyn MTLTexture>,
    tex_ids: Obj<dyn MTLTexture>,
}

impl GbufSet {
    fn allocate(ctx: &MetalContext, width: u32, height: u32) -> Result<Self, Error> {
        let pixels = (width.max(1) as usize) * (height.max(1) as usize);
        Ok(Self {
            normals: alloc_private(ctx, pixels * 3 * size_of::<f32>())?,
            albedo_depth: alloc_private(ctx, pixels * 4 * size_of::<f32>())?,
            object_ids: alloc_private(ctx, pixels * size_of::<u32>())?,
            material_ids: alloc_private(ctx, pixels * size_of::<u32>())?,
            coverage: alloc_private(ctx, pixels * size_of::<f32>())?,
            motion: alloc_private(ctx, pixels * 2 * size_of::<f32>())?,
            uv_sdf: alloc_private(ctx, pixels * 3 * size_of::<f32>())?,
            tangents: alloc_private(ctx, pixels * 3 * size_of::<f32>())?,
            tex_guide: alloc_tex(ctx, MTLPixelFormat::RGBA16Float, width, height)?,
            tex_ids: alloc_tex(ctx, MTLPixelFormat::RG32Uint, width, height)?,
        })
    }
}

/// 2D tiled `RGBA16Float` irradiance set for ultra-fast L1-cached SVGF & À-Trous filtering.
struct IrradTextures {
    direct: Obj<dyn MTLTexture>,
    indirect: Obj<dyn MTLTexture>,
    spec: Obj<dyn MTLTexture>,
    moments: Obj<dyn MTLTexture>,
}

impl IrradTextures {
    fn allocate(ctx: &MetalContext, width: u32, height: u32) -> Result<Self, Error> {
        Ok(Self {
            direct: alloc_tex(ctx, MTLPixelFormat::RGBA16Float, width, height)?,
            indirect: alloc_tex(ctx, MTLPixelFormat::RGBA16Float, width, height)?,
            spec: alloc_tex(ctx, MTLPixelFormat::RGBA16Float, width, height)?,
            moments: alloc_tex(ctx, MTLPixelFormat::RGBA16Float, width, height)?,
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
    /// Raw single-frame resolve outputs at internal `(low_w, low_h)`.
    raw_beauty: Obj<dyn MTLBuffer>,
    raw_lighting: Obj<dyn MTLBuffer>,
    raw_direct: Obj<dyn MTLTexture>,
    raw_indirect: Obj<dyn MTLTexture>,
    raw_spec: Obj<dyn MTLTexture>,
    raw_emissive: Obj<dyn MTLTexture>,
    /// Current + previous internal slots (slot 1 allocated when `temporal_enabled`).
    slots: Vec<InternalSlot>,
    /// À-Trous 2D texture ping-pong buffers at internal `(low_w, low_h)`.
    atrous: Option<[IrradTextures; 2]>,
    /// Native-resolution G-Buffer (when upscaling) and composed/upsampled beauty+lighting.
    native_gbuf: Option<GbufSet>,
    final_beauty: Obj<dyn MTLBuffer>,
    final_lighting: Obj<dyn MTLBuffer>,
    /// Stylization scratch (`StorageModePrivate`) and final postprocessed output.
    out_color: Obj<dyn MTLBuffer>,
    out_beauty: Obj<dyn MTLBuffer>,
    /// Conservative max-depth Hi-Z pyramid for GPU occlusion culling (A5).
    hiz: HiZPyramid,
}

impl FrameOutputs {
    #[allow(clippy::too_many_arguments)]
    fn allocate(
        ctx: &MetalContext,
        width: u32,
        height: u32,
        low_w: u32,
        low_h: u32,
        need_lighting: bool,
        temporal_enabled: bool,
        stylized: bool,
        post: bool,
    ) -> Result<Self, Error> {
        let hi_px = (width.max(1) as usize) * (height.max(1) as usize);
        let lo_px = (low_w.max(1) as usize) * (low_h.max(1) as usize);
        let upscaling = low_w != width || low_h != height;
        let compose = temporal_enabled || upscaling;

        let lo_lit_bytes = if need_lighting {
            lo_px * LIGHTING_STRIDE * size_of::<f32>()
        } else {
            4
        };
        let hi_lit_bytes = if need_lighting && compose {
            hi_px * LIGHTING_STRIDE * size_of::<f32>()
        } else {
            4
        };

        let raw_beauty = if compose {
            alloc_private(ctx, lo_px * 3 * size_of::<f32>())?
        } else {
            alloc_shared(ctx, lo_px * 3 * size_of::<f32>())?
        };
        let raw_lighting = alloc_private(ctx, lo_lit_bytes)?;
        let raw_direct = alloc_tex(ctx, MTLPixelFormat::RGBA16Float, low_w, low_h)?;
        let raw_indirect = alloc_tex(ctx, MTLPixelFormat::RGBA16Float, low_w, low_h)?;
        let raw_spec = alloc_tex(ctx, MTLPixelFormat::RGBA16Float, low_w, low_h)?;
        let raw_emissive = alloc_tex(ctx, MTLPixelFormat::RGBA16Float, low_w, low_h)?;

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
        let final_beauty = if compose {
            alloc_shared(ctx, hi_px * 3 * size_of::<f32>())?
        } else {
            alloc_shared(ctx, 4)?
        };
        let final_lighting = if upscaling && need_lighting && !stylized {
            alloc_private(ctx, hi_lit_bytes)?
        } else {
            alloc_private(ctx, 4)?
        };
        let sty_bytes = if stylized && post {
            hi_px * 3 * size_of::<f32>()
        } else {
            4
        };
        let post_bytes = if post || stylized {
            hi_px * 3 * size_of::<f32>()
        } else {
            4
        };
        let out_color = alloc_private(ctx, sty_bytes)?;
        let out_beauty = alloc_shared(ctx, post_bytes)?;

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
    ambient: Obj<dyn MTLComputePipelineState>,
    ambient_tex: Obj<dyn MTLComputePipelineState>,
    stylize: Obj<dyn MTLComputePipelineState>,
    upsample_stylize: Obj<dyn MTLComputePipelineState>,
    bloom_h: Obj<dyn MTLComputePipelineState>,
    postprocess: Obj<dyn MTLComputePipelineState>,
}

impl StylizePipelines {
    fn new(ctx: &MetalContext) -> Result<Self, Error> {
        Ok(Self {
            ambient: compile_compute(ctx, STYLIZE_AMBIENT_MSL, "stylize_ambient")?,
            ambient_tex: compile_compute(ctx, STYLIZE_AMBIENT_TEX_MSL, "stylize_ambient_tex")?,
            stylize: compile_compute(ctx, STYLIZE_MSL, "stylize")?,
            upsample_stylize: compile_compute(ctx, UPSAMPLE_STYLIZE_MSL, "upsample_stylize")?,
            bloom_h: compile_compute(ctx, BLOOM_H_MSL, "bloom_h")?,
            postprocess: compile_compute(ctx, POSTPROCESS_MSL, "postprocess")?,
        })
    }
}

struct TemporalPipelines {
    gbuffer: Obj<dyn MTLComputePipelineState>,
    gbuffer_tex_enc: Obj<dyn MTLArgumentEncoder>,
    temporal: Obj<dyn MTLComputePipelineState>,
    atrous: Obj<dyn MTLComputePipelineState>,
    upsample: Obj<dyn MTLComputePipelineState>,
}

impl TemporalPipelines {
    fn new(ctx: &MetalContext) -> Result<Self, Error> {
        let glib = ctx
            .device()
            .newLibraryWithSource_options_error(&NSString::from_str(RESOLVE_GBUFFER_MSL), None)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let gfn = glib
            .newFunctionWithName(&NSString::from_str("resolve_gbuffer"))
            .ok_or_else(|| Error::Shader("resolve_gbuffer entry point not found".into()))?;
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
        let gbuffer_tex_enc = unsafe { gfn.newArgumentEncoderWithBufferIndex(0) };
        let gbuffer = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&gfn)
            .map_err(|e| Error::Shader(e.to_string()))?;
        Ok(Self {
            gbuffer,
            gbuffer_tex_enc,
            temporal: compile_compute(ctx, SVGF_TEMPORAL_MSL, "svgf_temporal")?,
            atrous: compile_compute(ctx, SVGF_ATROUS_MSL, "svgf_atrous")?,
            upsample: compile_compute(ctx, UPSAMPLE_LIGHTING_MSL, "upsample_lighting")?,
        })
    }
}

struct GiPipelines {
    trace: Obj<dyn MTLComputePipelineState>,
    trace_tex_enc: Obj<dyn MTLArgumentEncoder>,
    cache_resolve: Obj<dyn MTLComputePipelineState>,
}

impl GiPipelines {
    fn new(ctx: &MetalContext) -> Result<Self, Error> {
        let lib = ctx
            .device()
            .newLibraryWithSource_options_error(&NSString::from_str(GI_TRACE_MSL), None)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let tfn = lib
            .newFunctionWithName(&NSString::from_str("gi_trace"))
            .ok_or_else(|| Error::Shader("gi_trace entry point not found".into()))?;
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
        let trace_tex_enc = unsafe { tfn.newArgumentEncoderWithBufferIndex(0) };
        let trace = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&tfn)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let cache_resolve = compile_compute(ctx, GI_CACHE_RESOLVE_MSL, "gi_cache_resolve")?;
        Ok(Self {
            trace,
            trace_tex_enc,
            cache_resolve,
        })
    }
}

struct GiCacheBuffers {
    keys: Obj<dyn MTLBuffer>,
    accum: Obj<dyn MTLBuffer>,
    radiance: Obj<dyn MTLBuffer>,
}

impl GiCacheBuffers {
    fn allocate(ctx: &MetalContext) -> Result<Self, Error> {
        let cap = GI_HASH_CAPACITY as usize;
        Ok(Self {
            keys: alloc_private(ctx, cap * size_of::<u32>())?,
            accum: alloc_private(ctx, cap * 4 * size_of::<u32>())?,
            radiance: alloc_private(ctx, cap * 4 * size_of::<f32>())?,
        })
    }
}

struct StylizeTables {
    stylization_rev: u64,
    materials_rev: u64,
    headers: Obj<dyn MTLBuffer>,
    layers: Obj<dyn MTLBuffer>,
    data: Obj<dyn MTLBuffer>,
    tex_info: Obj<dyn MTLBuffer>,
    texels: Obj<dyn MTLBuffer>,
    ambient_sums: Obj<dyn MTLBuffer>,
    ambient_bytes: usize,
    needs_ambient: bool,
    needs_outline: bool,
    needs_uv_sdf_tangent: bool,
}

impl StylizeTables {
    fn from_scene(ctx: &MetalContext, scene: &Scene) -> Result<Self, Error> {
        let rev = scene.revisions();
        let p = stylize::pack_stylize(scene);
        let ambient_bytes = 8 * p.material_count.max(1) as usize * 6 * size_of::<u32>();
        ctx.check_fits(ambient_bytes)?;
        let ambient_sums = ctx
            .device()
            .newBufferWithLength_options(ambient_bytes, MTLResourceOptions::StorageModePrivate)
            .ok_or(Error::Resource("ambient sums"))?;
        Ok(Self {
            stylization_rev: rev.stylization,
            materials_rev: rev.material,
            headers: upload_shared(ctx, &p.headers)?,
            layers: upload_shared(ctx, &p.layers)?,
            data: upload_shared(ctx, &p.data)?,
            tex_info: upload_shared(ctx, &p.tex_info)?,
            texels: upload_shared(ctx, &p.texels)?,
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

/// Real-time Metal renderer executing Aerion's Visibility Buffer + Compute Resolve + Hardware
/// RayQuery direct lighting + SVGF Temporal Stabilization + Joint-Bilateral Upsampling +
/// Verion-shared Stylization & PostProcess pipeline.
pub struct AerionRenderer {
    ctx: MetalContext,
    executor: MetalGraphExecutor,
    vbuf_pipe: Obj<dyn MTLRenderPipelineState>,
    depth_state: Obj<dyn MTLDepthStencilState>,
    vbuf_tex_enc: Obj<dyn MTLArgumentEncoder>,
    vbuf_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    resolve_pipe_phys_opaque: Obj<dyn MTLComputePipelineState>,
    resolve_pipe_phys_trans: Obj<dyn MTLComputePipelineState>,
    resolve_pipe_lit_opaque: Obj<dyn MTLComputePipelineState>,
    resolve_pipe_lit_trans: Obj<dyn MTLComputePipelineState>,
    resolve_tex_enc: Obj<dyn MTLArgumentEncoder>,
    resolve_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    gbuf_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    gi_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    stylize_pipes: OnceCell<Result<StylizePipelines, Error>>,
    temporal_pipes: OnceCell<Result<TemporalPipelines, Error>>,
    gi_pipes: OnceCell<Result<GiPipelines, Error>>,
    cull_pipes: OnceCell<Result<CullPipelines, Error>>,
    indirect_args: Option<(usize, Obj<dyn MTLBuffer>)>,
    cull_counters: Obj<dyn MTLBuffer>,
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
    bloom_scratch: Option<(u32, u32, Obj<dyn MTLBuffer>)>,
    dummy_stats: Obj<dyn MTLBuffer>,
    graph: Option<FrameGraph>,
    outputs: Option<FrameOutputs>,
    cur_slot: usize,
    has_history: bool,
    last_view: Option<View>,
    last_composed: bool,
    last_gbuf_slot: usize,
    last_gbuf_minimal: bool,
    frame_index: u32,
}

impl AerionRenderer {
    pub fn new(ctx: &MetalContext) -> Result<Self, Error> {
        let vlib = ctx
            .device()
            .newLibraryWithSource_options_error(&NSString::from_str(VBUFFER_MSL), None)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let vs = vlib
            .newFunctionWithName(&NSString::from_str("vsMain"))
            .ok_or_else(|| Error::Shader("vbuffer vsMain not found".into()))?;
        let fs = vlib
            .newFunctionWithName(&NSString::from_str("fsMain"))
            .ok_or_else(|| Error::Shader("vbuffer fsMain not found".into()))?;
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
        let vbuf_tex_enc = unsafe { fs.newArgumentEncoderWithBufferIndex(0) };

        let rdesc = MTLRenderPipelineDescriptor::new();
        rdesc.setVertexFunction(Some(&vs));
        rdesc.setFragmentFunction(Some(&fs));
        // SAFETY: color attachment 0 always exists on a newly allocated descriptor.
        let ca0 = unsafe { rdesc.colorAttachments().objectAtIndexedSubscript(0) };
        ca0.setPixelFormat(MTLPixelFormat::RG32Uint);
        rdesc.setDepthAttachmentPixelFormat(MTLPixelFormat::Depth32Float);
        let vbuf_pipe = ctx
            .device()
            .newRenderPipelineStateWithDescriptor_error(&rdesc)
            .map_err(|e| Error::Shader(e.to_string()))?;

        let ddesc = MTLDepthStencilDescriptor::new();
        ddesc.setDepthCompareFunction(MTLCompareFunction::Less);
        ddesc.setDepthWriteEnabled(true);
        let depth_state = ctx
            .device()
            .newDepthStencilStateWithDescriptor(&ddesc)
            .ok_or(Error::Resource("depth stencil state"))?;

        let rlib = ctx
            .device()
            .newLibraryWithSource_options_error(&NSString::from_str(RESOLVE_DIRECT_MSL), None)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let make_resolve_fn =
            |write_lit: bool, has_trans: bool| -> Result<Obj<dyn MTLFunction>, Error> {
                let fcv = MTLFunctionConstantValues::new();
                // SAFETY: function constants 0 and 1 are `bool writeLightingCompiled` and
                // `bool hasTranslucentCompiled` in `resolve_direct.metal`.
                unsafe {
                    fcv.setConstantValue_type_atIndex(
                        NonNull::from(&write_lit).cast(),
                        MTLDataType::Bool,
                        0,
                    );
                    fcv.setConstantValue_type_atIndex(
                        NonNull::from(&has_trans).cast(),
                        MTLDataType::Bool,
                        1,
                    );
                }
                rlib.newFunctionWithName_constantValues_error(
                    &NSString::from_str("resolve_direct"),
                    &fcv,
                )
                .map_err(|e| Error::Shader(e.to_string()))
            };
        let rfn_lit_trans = make_resolve_fn(true, true)?;
        let resolve_pipe_lit_trans = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&rfn_lit_trans)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let rfn_lit_opaque = make_resolve_fn(true, false)?;
        let resolve_pipe_lit_opaque = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&rfn_lit_opaque)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let rfn_phys_trans = make_resolve_fn(false, true)?;
        let resolve_pipe_phys_trans = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&rfn_phys_trans)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let rfn_phys_opaque = make_resolve_fn(false, false)?;
        let resolve_pipe_phys_opaque = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&rfn_phys_opaque)
            .map_err(|e| Error::Shader(e.to_string()))?;
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
        let resolve_tex_enc = unsafe { rfn_lit_trans.newArgumentEncoderWithBufferIndex(0) };

        let dummy_stats = upload_shared::<u32>(ctx, &[])?;
        let cull_counters = upload_shared::<u32>(ctx, &[0u32; 4])?;

        Ok(Self {
            ctx: ctx.clone(),
            executor: MetalGraphExecutor::new(ctx),
            vbuf_pipe,
            depth_state,
            vbuf_tex_enc,
            vbuf_tex_cache: None,
            resolve_pipe_phys_opaque,
            resolve_pipe_phys_trans,
            resolve_pipe_lit_opaque,
            resolve_pipe_lit_trans,
            resolve_tex_enc,
            resolve_tex_cache: None,
            gbuf_tex_cache: None,
            gi_tex_cache: None,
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
            last_gbuf_minimal: false,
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

    /// Executes one frame of Aerion's pipeline and returns exact per-pass GPU timings.
    pub fn render(
        &mut self,
        rscene: &MetalRenderScene,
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
            self.cull_pipes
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
                let buf = alloc_private(&self.ctx, cap * 5 * size_of::<u32>())?;
                self.indirect_args = Some((cap, buf));
            }
            // SAFETY: `cull_counters` is a 16-byte `StorageModeShared` buffer and no GPU work is active.
            unsafe {
                std::ptr::write_bytes(self.cull_counters.contents().as_ptr().cast::<u32>(), 0, 4);
            }
        }

        let tex_rev = rscene.textures().rev();
        if self
            .vbuf_tex_cache
            .as_ref()
            .is_none_or(|(rev, _)| *rev != tex_rev)
        {
            let buf = rscene
                .textures()
                .encode_argument_buffer(&self.ctx, &self.vbuf_tex_enc)?;
            self.vbuf_tex_cache = Some((tex_rev, buf));
        }
        if self
            .resolve_tex_cache
            .as_ref()
            .is_none_or(|(rev, _)| *rev != tex_rev)
        {
            let buf = rscene
                .textures()
                .encode_argument_buffer(&self.ctx, &self.resolve_tex_enc)?;
            self.resolve_tex_cache = Some((tex_rev, buf));
        }

        if compose {
            let tp = self
                .temporal_pipes
                .get_or_init(|| TemporalPipelines::new(&self.ctx))
                .as_ref()
                .map_err(Clone::clone)?;
            if upscaling
                && self
                    .gbuf_tex_cache
                    .as_ref()
                    .is_none_or(|(rev, _)| *rev != tex_rev)
            {
                let buf = rscene
                    .textures()
                    .encode_argument_buffer(&self.ctx, &tp.gbuffer_tex_enc)?;
                self.gbuf_tex_cache = Some((tex_rev, buf));
            }
        }
        if gi_on {
            let gp = self
                .gi_pipes
                .get_or_init(|| GiPipelines::new(&self.ctx))
                .as_ref()
                .map_err(Clone::clone)?;
            if self
                .gi_tex_cache
                .as_ref()
                .is_none_or(|(rev, _)| *rev != tex_rev)
            {
                let buf = rscene
                    .textures()
                    .encode_argument_buffer(&self.ctx, &gp.trace_tex_enc)?;
                self.gi_tex_cache = Some((tex_rev, buf));
            }
            if self.gi_cache.is_none() {
                self.gi_cache = Some(GiCacheBuffers::allocate(&self.ctx)?);
                self.clear_gi_cache = true;
            }
        }
        if rc_on {
            if self.rc_pipes.is_none() {
                self.rc_pipes = Some(crate::rc::RcPipelines::new(&self.ctx)?);
            }
            self.rc_pipes
                .as_mut()
                .expect("rc pipes")
                .ensure_tex_args(&self.ctx, rscene)?;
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
        let _ = need_sty_tables;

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
        // When A4 Hybrid GI is active, it integrates exact sky/HDRI indirect light physically,
        // so disable resolve_direct's placeholder ambient fill to prevent double counting.
        if gi_on {
            direct_opts.env_diffuse_scale = 0.0;
        }
        let need_extra_gbuf = self
            .stylize_tables
            .as_ref()
            .is_some_and(|t| t.needs_uv_sdf_tangent);
        // When composing in physical mode without postprocess/lighting AOVs, `upsample_lighting`
        // only reads `albedoDepth`, `tex_guide`, and `tex_ids` — skipping 50 MB of redundant
        // `normalsOut`/`objectIds`/`materialIds`/`coverage` buffer stores (restored on demand in
        // `read_aovs()`).
        let minimal_gbuf = compose && !opts.stylized && !post_on && !opts.write_lighting;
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
            minimal_gbuf,
            compose,
        );
        let resolve_params_buf = upload_shared(&self.ctx, &resolve_params)?;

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

        let gi_params_buf = if gi_on {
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
            let gp = build_gi_params(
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
            );
            Some(upload_shared(&self.ctx, &gp)?)
        } else {
            None
        };

        let (rc_params_buf, wrc_params_buf) = if rc_on {
            let rc = self.rc_res.as_ref().expect("rc res");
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
            (
                Some(upload_shared(&self.ctx, &rp)?),
                Some(upload_shared(&self.ctx, &wp)?),
            )
        } else {
            (None, None)
        };

        let gbuf_params_buf = if upscaling {
            // Native-res G-Buffer only needs motion vectors when screen-space Motion Blur is active.
            let gbuf_prev = if motion_blur_on {
                rscene.prev_view()
            } else {
                None
            };
            let gp = build_resolve_params(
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
                minimal_gbuf,
                true,
            );
            Some(upload_shared(&self.ctx, &gp)?)
        } else {
            None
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
        // On a moving shutter frame, `curMotion` holds shutter velocity rather than frame-to-frame
        // reprojection, so start fresh temporal history; once static (e.g. paused animation frame),
        // `static_frame` accumulates GI cleanly in-place with zero motion drift.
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
        let vbuf_tex_arg = &self.vbuf_tex_cache.as_ref().unwrap().1;
        let resolve_tex_arg = &self.resolve_tex_cache.as_ref().unwrap().1;
        let gbuf_tex_arg = self.gbuf_tex_cache.as_ref().map(|(_, b)| b);
        let gi_tex_arg = self.gi_tex_cache.as_ref().map(|(_, b)| b);
        let slot_mask = rscene.active_slot_mask();
        let vbuf_pipe = &self.vbuf_pipe;
        let depth_state = &self.depth_state;
        let has_trans = rscene.info().has_translucent;
        let resolve_pipe_phys = if has_trans {
            &self.resolve_pipe_phys_trans
        } else {
            &self.resolve_pipe_phys_opaque
        };
        let resolve_pipe_lit = if has_trans {
            &self.resolve_pipe_lit_trans
        } else {
            &self.resolve_pipe_lit_opaque
        };
        let resolve_pipe_gbuf_mb = &self.resolve_pipe_phys_opaque;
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
                let bytes = (w as usize) * (h as usize) * 3 * size_of::<f32>();
                self.bloom_scratch = Some((w, h, alloc_private(&self.ctx, bytes)?));
            }
        }
        let bloom_scratch_ref = self.bloom_scratch.as_ref().map(|(_, _, b)| &**b);
        let sty_tables = self.stylize_tables.as_ref();
        let dummy_stats = &self.dummy_stats;
        let empty_ext = HashMap::new();

        let timings = self.executor.execute(&fg.compiled, &empty_ext, |pass| {
            if Some(pass.pass_id) == fg.p_cull {
                let pipes = cull_pipes.ok_or(Error::Resource("cull pipelines"))?;
                let ind_buf = indirect_args.ok_or(Error::Resource("indirect args"))?;
                let inst_count = rscene.draw_items().len();
                let enc = pass.compute_encoder()?;
                enc.setComputePipelineState(&pipes.cull);
                // SAFETY: buffer(0..4) and texture(0) match `cull_indirect.metal`.
                unsafe {
                    enc.setBytes_length_atIndex(
                        NonNull::from(&cull_params).cast(),
                        size_of_val(&cull_params),
                        0,
                    );
                    enc.setBuffer_offset_atIndex(Some(rscene.gpu_draw_items()), 0, 1);
                    enc.setBuffer_offset_atIndex(Some(rscene.instance_bounds()), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(ind_buf), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(cull_counters), 0, 4);
                    enc.setTexture_atIndex(Some(&outs.hiz.tex), 0);
                }
                enc.dispatchThreads_threadsPerThreadgroup(
                    MTLSize {
                        width: inst_count.max(1),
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
            } else if pass.pass_id == fg.p_vis {
                let rpd = MTLRenderPassDescriptor::renderPassDescriptor();
                // SAFETY: color attachment 0 always exists on a newly allocated descriptor.
                let ca0 = unsafe { rpd.colorAttachments().objectAtIndexedSubscript(0) };
                ca0.setTexture(Some(pass.resources.texture(fg.vbuf)?));
                ca0.setLoadAction(MTLLoadAction::Clear);
                ca0.setStoreAction(MTLStoreAction::Store);
                ca0.setClearColor(MTLClearColor {
                    red: f64::from(u32::MAX),
                    green: f64::from(u32::MAX),
                    blue: 0.0,
                    alpha: 0.0,
                });
                let da = rpd.depthAttachment();
                da.setTexture(Some(pass.resources.texture(fg.depth)?));
                da.setLoadAction(MTLLoadAction::Clear);
                da.setStoreAction(MTLStoreAction::Store);
                da.setClearDepth(1.0);

                let enc = pass.render_encoder(&rpd)?;
                enc.setRenderPipelineState(vbuf_pipe);
                enc.setDepthStencilState(Some(depth_state));
                enc.setCullMode(MTLCullMode::None);

                let cam_ptr = NonNull::from(&vbuf_cam).cast();
                let cam_len = size_of::<VBufCameraUniform>();
                // SAFETY: buffer indices 0..5 match `vbuffer.metal` (`vsMain` and `fsMain`).
                unsafe {
                    enc.setVertexBuffer_offset_atIndex(Some(vbuf_tex_arg), 0, 0);
                    enc.setVertexBytes_length_atIndex(cam_ptr, cam_len, 1);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.positions()), 0, 2);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.uvs()), 0, 3);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.instances()), 0, 4);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.materials()), 0, 5);

                    enc.setFragmentBuffer_offset_atIndex(Some(vbuf_tex_arg), 0, 0);
                    enc.setFragmentBytes_length_atIndex(cam_ptr, cam_len, 1);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.positions()), 0, 2);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.uvs()), 0, 3);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.instances()), 0, 4);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.materials()), 0, 5);
                }
                rscene.textures().use_resources_render(&enc);

                let idx_buf = rscene.indices();
                if cull_on {
                    let ind_buf = indirect_args.ok_or(Error::Resource("indirect args"))?;
                    let n = rscene.draw_items().len();
                    for i in 0..n {
                        // SAFETY: `ind_buf` holds `n` valid 20-byte `MTLDrawIndexedPrimitivesIndirectArguments`
                        // entries populated by `cull_indirect`, referencing valid ranges of `idx_buf`.
                        unsafe {
                            enc.drawIndexedPrimitives_indexType_indexBuffer_indexBufferOffset_indirectBuffer_indirectBufferOffset(
                                MTLPrimitiveType::Triangle,
                                MTLIndexType::UInt32,
                                idx_buf,
                                0,
                                ind_buf,
                                i * 5 * size_of::<u32>(),
                            );
                        }
                    }
                } else {
                    for item in rscene.draw_items() {
                        if item.index_count == 0 {
                            continue;
                        }
                        // SAFETY: index ranges were packed from valid mesh indices.
                        unsafe {
                            enc.drawIndexedPrimitives_indexCount_indexType_indexBuffer_indexBufferOffset_instanceCount_baseVertex_baseInstance(
                                MTLPrimitiveType::Triangle,
                                item.index_count as usize,
                                MTLIndexType::UInt32,
                                idx_buf,
                                (item.index_offset as usize) * size_of::<u32>(),
                                1,
                                0,
                                item.instance_index as usize,
                            );
                        }
                    }
                }
                enc.endEncoding();
            } else if Some(pass.pass_id) == fg.p_hiz {
                let pipes = cull_pipes.ok_or(Error::Resource("cull pipelines"))?;
                let depth_tex = pass.resources.texture(fg.depth)?;
                let enc = pass.compute_encoder()?;
                enc.setComputePipelineState(&pipes.hiz);
                let total_mips = outs.hiz.mips.len();
                let mut base = 0usize;
                let mut src_w = w;
                let mut src_h = h;
                while base < total_mips {
                    let count = (total_mips - base).min(5);
                    let src_tex: &ProtocolObject<dyn MTLTexture> = if base == 0 {
                        depth_tex
                    } else {
                        &outs.hiz.mips[base - 1].2
                    };
                    let (dst0_w, dst0_h, _) = outs.hiz.mips[base];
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
                    // SAFETY: buffer(0) and texture(0..5) match `hiz_downsample.metal`.
                    unsafe {
                        enc.setBytes_length_atIndex(
                            NonNull::from(&hp).cast(),
                            size_of_val(&hp),
                            0,
                        );
                        enc.setTexture_atIndex(Some(src_tex), 0);
                        for k in 0..5usize {
                            let idx = (base + k).min(total_mips - 1);
                            enc.setTexture_atIndex(Some(&outs.hiz.mips[idx].2), k + 1);
                        }
                    }
                    enc.dispatchThreadgroups_threadsPerThreadgroup(
                        MTLSize {
                            width: (dst0_w as usize).div_ceil(16),
                            height: (dst0_h as usize).div_ceil(16),
                            depth: 1,
                        },
                        MTLSize {
                            width: 16,
                            height: 16,
                            depth: 1,
                        },
                    );
                    let last = base + count - 1;
                    src_w = outs.hiz.mips[last].0;
                    src_h = outs.hiz.mips[last].1;
                    base += count;
                    if base < total_mips {
                        enc.memoryBarrierWithScope(MTLBarrierScope::Textures);
                    }
                }
                enc.endEncoding();
            } else if Some(pass.pass_id) == fg.p_gbuf {
                let ng = outs
                    .native_gbuf
                    .as_ref()
                    .ok_or(Error::Resource("native gbuf"))?;
                let gp = gbuf_params_buf
                    .as_ref()
                    .ok_or(Error::Resource("gbuf params"))?;
                if motion_blur_on {
                    // Use `resolve_direct` with `skip_lighting = true` so native `ng.motion` is
                    // populated for decoupled Motion Blur while keeping `resolve_gbuffer` lean.
                    encode_resolve(pass,
                        resolve_pipe_gbuf_mb,
                        resolve_tex_arg,
                        pass.resources.texture(fg.vbuf)?,
                        rscene,
                        gp,
                        outs,
                        ng,
                        w,
                        h,
                    )?;
                } else {
                    let pipes = temp_pipes.ok_or(Error::Resource("temporal pipelines"))?;
                    let tex_arg = gbuf_tex_arg.ok_or(Error::Resource("gbuf tex arg"))?;
                    encode_gbuffer(pass,
                        &pipes.gbuffer,
                        tex_arg,
                        pass.resources.texture(fg.vbuf)?,
                        rscene,
                        gp,
                        ng,
                        w,
                        h,
                    )?;
                }
            } else if pass.pass_id == fg.p_resolve {
                if lighting_changed && opts.write_lighting {
                    let blit = pass.blit_encoder()?;
                    blit.fillBuffer_range_value(
                        &outs.raw_lighting,
                        NSRange {
                            location: 0,
                            length: outs.raw_lighting.length(),
                        },
                        0,
                    );
                    blit.endEncoding();
                }
                encode_resolve(pass,
                    resolve_pipe,
                    resolve_tex_arg,
                    pass.resources.texture(fg.vbuf)?,
                    rscene,
                    &resolve_params_buf,
                    outs,
                    &outs.slots[cur_slot].gbuf,
                    low_w,
                    low_h,
                )?;
            } else if Some(pass.pass_id) == fg.p_gi_trace {
                let pipes = gi_pipes.ok_or(Error::Resource("gi pipelines"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params_buf
                    .as_ref()
                    .ok_or(Error::Resource("gi params"))?;
                let tex_arg = gi_tex_arg.ok_or(Error::Resource("gi tex arg"))?;
                let cur = &outs.slots[cur_slot];
                let prev_hist = outs.slots[prev_slot].hist.as_ref();
                let (prev_ind, prev_spc) = match prev_hist {
                    Some(h) if has_history => (&h.indirect, &h.spec),
                    _ => (&outs.raw_indirect, &outs.raw_spec),
                };

                let enc = pass.compute_encoder()?;
                enc.setComputePipelineState(&pipes.trace);
                // SAFETY: texture(0..7) and buffer(0..18) match `gi_trace.metal`.
                unsafe {
                    enc.setTexture_atIndex(Some(&cur.gbuf.tex_guide), 0);
                    enc.setTexture_atIndex(Some(&cur.gbuf.tex_ids), 1);
                    enc.setTexture_atIndex(Some(&outs.raw_direct), 2);
                    enc.setTexture_atIndex(Some(prev_ind), 3);
                    enc.setTexture_atIndex(Some(prev_spc), 4);
                    enc.setTexture_atIndex(Some(&outs.raw_emissive), 5);
                    enc.setTexture_atIndex(Some(&outs.raw_indirect), 6);
                    enc.setTexture_atIndex(Some(&outs.raw_spec), 7);

                    enc.setBuffer_offset_atIndex(Some(tex_arg), 0, 0);
                    enc.setAccelerationStructure_atBufferIndex(Some(rscene.tlas().raw()), 1);
                    enc.setBuffer_offset_atIndex(Some(rscene.positions()), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(rscene.indices()), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(rscene.instances()), 0, 4);
                    enc.setBuffer_offset_atIndex(Some(rscene.materials()), 0, 5);
                    enc.setBuffer_offset_atIndex(Some(rscene.lights()), 0, 6);
                    enc.setBuffer_offset_atIndex(Some(rscene.emitters()), 0, 7);
                    enc.setBuffer_offset_atIndex(Some(rscene.emit_cdf()), 0, 8);
                    enc.setBuffer_offset_atIndex(Some(&rscene.env().pixels), 0, 9);
                    enc.setBuffer_offset_atIndex(Some(rscene.uvs()), 0, 10);
                    enc.setBuffer_offset_atIndex(Some(rscene.vnormals()), 0, 11);
                    enc.setBuffer_offset_atIndex(Some(&cur.gbuf.albedo_depth), 0, 12);
                    enc.setBuffer_offset_atIndex(Some(gp), 0, 13);
                    enc.setBuffer_offset_atIndex(Some(&cache.keys), 0, 14);
                    enc.setBuffer_offset_atIndex(Some(&cache.accum), 0, 15);
                    enc.setBuffer_offset_atIndex(Some(&cache.radiance), 0, 16);
                    enc.setBuffer_offset_atIndex(Some(&outs.raw_beauty), 0, 17);
                    enc.setBuffer_offset_atIndex(Some(&outs.raw_lighting), 0, 18);
                    enc.setBuffer_offset_atIndex(Some(&cur.gbuf.motion), 0, 19);
                }
                rscene.textures().use_resources(&enc);
                for blas in rscene.tlas().blases() {
                    enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
                }
                dispatch_2d(&enc, low_w, low_h);
                enc.endEncoding();
            } else if Some(pass.pass_id) == fg.p_rc_restir_init {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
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
                    gp,
                    rp,
                    &cur.gbuf.motion,
                    low_w,
                    low_h,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_restir_spatial {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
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
                    gp,
                    &outs.raw_beauty,
                    &outs.raw_lighting,
                    low_w,
                    low_h,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_place {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_place(
                    pass,
                    pipes,
                    rc,
                    &cur.gbuf.tex_guide,
                    &cur.gbuf.tex_ids,
                    &cur.gbuf.albedo_depth,
                    gp,
                    rp,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_world_mark {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
                let wp = wrc_params_buf
                    .as_ref()
                    .ok_or(Error::Resource("wrc params"))?;
                crate::rc::encode_world_mark(pass, pipes, rc, rp, wp)?;
            } else if Some(pass.pass_id) == fg.p_rc_world_trace {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
                let wp = wrc_params_buf
                    .as_ref()
                    .ok_or(Error::Resource("wrc params"))?;
                crate::rc::encode_world_trace(
                    pass,
                    pipes,
                    rc,
                    rscene,
                    gp,
                    wp,
                    &cache.keys,
                    &cache.radiance,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_world_filter {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let wp = wrc_params_buf
                    .as_ref()
                    .ok_or(Error::Resource("wrc params"))?;
                crate::rc::encode_world_filter(pass, pipes, rc, wp)?;
            } else if Some(pass.pass_id) == fg.p_rc_probe_pdf {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
                let wp = wrc_params_buf
                    .as_ref()
                    .ok_or(Error::Resource("wrc params"))?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_probe_pdf(pass, pipes, rc, &cur.gbuf.motion, rp, wp)?;
            } else if Some(pass.pass_id) == fg.p_rc_trace {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
                let wp = wrc_params_buf
                    .as_ref()
                    .ok_or(Error::Resource("wrc params"))?;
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
                    gp,
                    rp,
                    wp,
                    &cache.keys,
                    &cache.accum,
                    &cache.radiance,
                )?;
            } else if Some(pass.pass_id) == fg.p_rc_filter {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
                let cur = &outs.slots[cur_slot];
                crate::rc::encode_filter(pass, pipes, rc, &cur.gbuf.motion, rp)?;
            } else if Some(pass.pass_id) == fg.p_rc_sh {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
                crate::rc::encode_sh(pass, pipes, rc, gp, rp)?;
            } else if Some(pass.pass_id) == fg.p_rc_gather {
                let pipes = rc_pipes.ok_or(Error::Resource("rc pipes"))?;
                let rc = rc_res.ok_or(Error::Resource("rc res"))?;
                let cache = gi_cache.ok_or(Error::Resource("gi cache"))?;
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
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
                    gp,
                    rp,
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
                let gp = gi_params_buf.as_ref().ok_or(Error::Resource("gi params"))?;
                let rp = rc_params_buf.as_ref().ok_or(Error::Resource("rc params"))?;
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
                    gp,
                    rp,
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
                    let enc = pass.compute_encoder()?;
                    enc.setComputePipelineState(&pipes.cache_resolve);
                    // SAFETY: bindings 0..3 match `gi_cache_resolve.metal`.
                    unsafe {
                        enc.setBytes_length_atIndex(
                            NonNull::from(&cparams).cast(),
                            size_of_val(&cparams),
                            0,
                        );
                        enc.setBuffer_offset_atIndex(Some(&cache.keys), 0, 1);
                        enc.setBuffer_offset_atIndex(Some(&cache.accum), 0, 2);
                        enc.setBuffer_offset_atIndex(Some(&cache.radiance), 0, 3);
                    }
                    enc.dispatchThreadgroups_threadsPerThreadgroup(
                        MTLSize {
                            width: (GI_HASH_CAPACITY as usize).div_ceil(256),
                            height: 1,
                            depth: 1,
                        },
                        MTLSize {
                            width: 256,
                            height: 1,
                            depth: 1,
                        },
                    );
                    enc.endEncoding();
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
                let enc = pass.compute_encoder()?;
                enc.setComputePipelineState(&pipes.temporal);
                // SAFETY: buffer(0..1) and texture(0..14) match `svgf_temporal.metal`.
                unsafe {
                    enc.setBytes_length_atIndex(
                        NonNull::from(&tparams).cast(),
                        size_of_val(&tparams),
                        0,
                    );
                    enc.setBuffer_offset_atIndex(Some(&cur.gbuf.motion), 0, 1);

                    enc.setTexture_atIndex(Some(&outs.raw_direct), 0);
                    enc.setTexture_atIndex(Some(&outs.raw_indirect), 1);
                    enc.setTexture_atIndex(Some(&outs.raw_spec), 2);
                    enc.setTexture_atIndex(Some(&cur.gbuf.tex_guide), 3);
                    enc.setTexture_atIndex(Some(&cur.gbuf.tex_ids), 4);

                    enc.setTexture_atIndex(Some(&prev_hist.direct), 5);
                    enc.setTexture_atIndex(Some(&prev_hist.indirect), 6);
                    enc.setTexture_atIndex(Some(&prev_hist.spec), 7);
                    enc.setTexture_atIndex(Some(&prev_hist.moments), 8);
                    enc.setTexture_atIndex(Some(&prev.gbuf.tex_guide), 9);
                    enc.setTexture_atIndex(Some(&prev.gbuf.tex_ids), 10);

                    enc.setTexture_atIndex(Some(&cur_hist.direct), 11);
                    enc.setTexture_atIndex(Some(&cur_hist.indirect), 12);
                    enc.setTexture_atIndex(Some(&cur_hist.spec), 13);
                    enc.setTexture_atIndex(Some(&cur_hist.moments), 14);
                }
                dispatch_2d(&enc, low_w, low_h);
                enc.endEncoding();
            } else if Some(pass.pass_id) == fg.p_atrous {
                let pipes = temp_pipes.ok_or(Error::Resource("temporal pipelines"))?;
                let cur = &outs.slots[cur_slot];
                let cur_hist = cur.hist.as_ref().ok_or(Error::Resource("cur hist"))?;
                let atrous = outs.atrous.as_ref().ok_or(Error::Resource("atrous"))?;
                let run_atrous_iter = |enc: &ProtocolObject<dyn MTLComputeCommandEncoder>,
                                       iter: u32| {
                    let step = 1u32 << iter;
                    let src = if iter == 0 {
                        cur_hist
                    } else {
                        &atrous[((iter - 1) % 2) as usize]
                    };
                    let dst = &atrous[(iter % 2) as usize];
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
                    // SAFETY: buffer(0..1) and texture(0..9) match `svgf_atrous.metal`.
                    unsafe {
                        enc.setBytes_length_atIndex(
                            NonNull::from(&aparams).cast(),
                            size_of_val(&aparams),
                            0,
                        );
                        enc.setBuffer_offset_atIndex(Some(&cur.gbuf.albedo_depth), 0, 1);
                        enc.setTexture_atIndex(Some(&src.direct), 0);
                        enc.setTexture_atIndex(Some(&src.indirect), 1);
                        enc.setTexture_atIndex(Some(&src.spec), 2);
                        enc.setTexture_atIndex(Some(&src.moments), 3);
                        enc.setTexture_atIndex(Some(&cur.gbuf.tex_guide), 4);
                        enc.setTexture_atIndex(Some(&cur.gbuf.tex_ids), 5);
                        enc.setTexture_atIndex(Some(&dst.direct), 6);
                        enc.setTexture_atIndex(Some(&dst.indirect), 7);
                        enc.setTexture_atIndex(Some(&dst.spec), 8);
                        enc.setTexture_atIndex(Some(&dst.moments), 9);
                    }
                    dispatch_2d(enc, low_w, low_h);
                };
                let blit_indirect_feedback = || -> Result<(), Error> {
                    // SVGF 1st-iteration Indirect GI feedback: copy lightly filtered indirect GI
                    // back into `cur_hist.indirect` for next frame's temporal input while leaving
                    // Direct shadows and Specular reflections razor-sharp.
                    let blit = pass.blit_encoder()?;
                    let origin = MTLOrigin { x: 0, y: 0, z: 0 };
                    let size = MTLSize {
                        width: low_w as usize,
                        height: low_h as usize,
                        depth: 1,
                    };
                    // SAFETY: both textures are RGBA16Float of identical `(low_w, low_h)` size.
                    unsafe {
                        blit.copyFromTexture_sourceSlice_sourceLevel_sourceOrigin_sourceSize_toTexture_destinationSlice_destinationLevel_destinationOrigin(
                            &atrous[0].indirect,
                            0,
                            0,
                            origin,
                            size,
                            &cur_hist.indirect,
                            0,
                            0,
                            origin,
                        );
                    }
                    blit.endEncoding();
                    Ok(())
                };

                if atrous_iters <= 2 || !gi_on {
                    let enc = pass.compute_encoder()?;
                    enc.setComputePipelineState(&pipes.atrous);
                    for iter in 0..atrous_iters {
                        run_atrous_iter(&enc, iter);
                    }
                    enc.endEncoding();
                    if gi_on && atrous_iters >= 1 {
                        blit_indirect_feedback()?;
                    }
                } else {
                    let enc = pass.compute_encoder()?;
                    enc.setComputePipelineState(&pipes.atrous);
                    run_atrous_iter(&enc, 0);
                    enc.endEncoding();
                    blit_indirect_feedback()?;

                    let enc2 = pass.compute_encoder()?;
                    enc2.setComputePipelineState(&pipes.atrous);
                    for iter in 1..atrous_iters {
                        run_atrous_iter(&enc2, iter);
                    }
                    enc2.endEncoding();
                }
            } else if Some(pass.pass_id) == fg.p_upsample {
                let pipes = temp_pipes.ok_or(Error::Resource("temporal pipelines"))?;
                let (lo_dir, lo_ind, lo_spc) = select_irrad(outs, irrad_src);
                let low_gbuf = &outs.slots[cur_slot].gbuf;
                let hi_gbuf = select_native_gbuf(outs, cur_slot);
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
                let enc = pass.compute_encoder()?;
                enc.setComputePipelineState(&pipes.upsample);
                // SAFETY: buffer(0..5) and texture(0..7) match `upsample_lighting.metal`.
                unsafe {
                    enc.setBytes_length_atIndex(
                        NonNull::from(&uparams).cast(),
                        size_of_val(&uparams),
                        0,
                    );
                    enc.setBuffer_offset_atIndex(Some(&outs.raw_lighting), 0, 1);
                    enc.setBuffer_offset_atIndex(Some(&low_gbuf.albedo_depth), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(&hi_gbuf.albedo_depth), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(&outs.final_beauty), 0, 4);
                    let dst_lit = if upscaling {
                        &outs.final_lighting
                    } else {
                        &outs.raw_lighting
                    };
                    enc.setBuffer_offset_atIndex(Some(dst_lit), 0, 5);

                    enc.setTexture_atIndex(Some(lo_dir), 0);
                    enc.setTexture_atIndex(Some(lo_ind), 1);
                    enc.setTexture_atIndex(Some(lo_spc), 2);
                    enc.setTexture_atIndex(Some(&outs.raw_emissive), 3);
                    enc.setTexture_atIndex(Some(&low_gbuf.tex_guide), 4);
                    enc.setTexture_atIndex(Some(&low_gbuf.tex_ids), 5);
                    enc.setTexture_atIndex(Some(&hi_gbuf.tex_guide), 6);
                    enc.setTexture_atIndex(Some(&hi_gbuf.tex_ids), 7);
                }
                dispatch_2d(&enc, w, h);
                enc.endEncoding();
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
                    if tables.needs_ambient {
                        let blit = pass.blit_encoder()?;
                        blit.fillBuffer_range_value(
                            &tables.ambient_sums,
                            NSRange {
                                location: 0,
                                length: tables.ambient_bytes,
                            },
                            0,
                        );
                        blit.endEncoding();

                        let lo_px = (low_w as usize) * (low_h as usize);
                        let lo_groups = (lo_px as u32).div_ceil(64);
                        let aparams: [u32; 4] = [
                            low_w,
                            low_h,
                            scene.materials().len() as u32,
                            u32::from(gi_on),
                        ];
                        let enc = pass.compute_encoder()?;
                        enc.setComputePipelineState(&pipes.ambient_tex);
                        // SAFETY: buffer(0..2) and texture(0..1) match `stylize_ambient_tex.metal`.
                        unsafe {
                            enc.setBytes_length_atIndex(
                                NonNull::from(&aparams).cast(),
                                size_of_val(&aparams),
                                0,
                            );
                            enc.setBuffer_offset_atIndex(Some(&low_gbuf.albedo_depth), 0, 1);
                            enc.setBuffer_offset_atIndex(Some(&tables.ambient_sums), 0, 2);
                            enc.setTexture_atIndex(Some(lo_ind), 0);
                            enc.setTexture_atIndex(Some(&low_gbuf.tex_ids), 1);
                        }
                        enc.dispatchThreadgroups_threadsPerThreadgroup(
                            MTLSize {
                                width: lo_groups as usize,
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
                    let enc = pass.compute_encoder()?;
                    enc.setComputePipelineState(&pipes.upsample_stylize);
                    // SAFETY: buffer(0..16) and texture(0..7) match `upsample_stylize.metal`.
                    unsafe {
                        enc.setBytes_length_atIndex(
                            NonNull::from(&up_params).cast(),
                            size_of_val(&up_params),
                            0,
                        );
                        enc.setBytes_length_atIndex(
                            NonNull::from(&sty_params).cast(),
                            size_of_val(&sty_params),
                            1,
                        );
                        enc.setBuffer_offset_atIndex(Some(&outs.raw_lighting), 0, 2);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.normals), 0, 3);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.albedo_depth), 0, 4);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.material_ids), 0, 5);
                        enc.setBuffer_offset_atIndex(Some(&tables.headers), 0, 6);
                        enc.setBuffer_offset_atIndex(Some(&tables.layers), 0, 7);
                        enc.setBuffer_offset_atIndex(Some(&tables.data), 0, 8);
                        enc.setBuffer_offset_atIndex(Some(&tables.tex_info), 0, 9);
                        enc.setBuffer_offset_atIndex(Some(&tables.texels), 0, 10);
                        enc.setBuffer_offset_atIndex(Some(&tables.ambient_sums), 0, 11);
                        enc.setBuffer_offset_atIndex(Some(sty_dst), 0, 12);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.object_ids), 0, 13);
                        enc.setBuffer_offset_atIndex(Some(rscene.instances()), 0, 14);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.uv_sdf), 0, 15);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.tangents), 0, 16);

                        enc.setTexture_atIndex(Some(lo_dir), 0);
                        enc.setTexture_atIndex(Some(lo_ind), 1);
                        enc.setTexture_atIndex(Some(lo_spc), 2);
                        enc.setTexture_atIndex(Some(&outs.raw_emissive), 3);
                        enc.setTexture_atIndex(Some(&low_gbuf.tex_guide), 4);
                        enc.setTexture_atIndex(Some(&low_gbuf.tex_ids), 5);
                        enc.setTexture_atIndex(Some(&fin_gbuf.tex_guide), 6);
                        enc.setTexture_atIndex(Some(&fin_gbuf.tex_ids), 7);
                        let rc_sty_tex = rc_res
                            .map(|r| &r.stylize_guide)
                            .unwrap_or(&low_gbuf.tex_guide);
                        enc.setTexture_atIndex(Some(rc_sty_tex), 8);
                    }
                    dispatch_2d(&enc, w, h);
                    enc.endEncoding();
                } else {
                    let fin_lit = &outs.raw_lighting;
                    if tables.needs_ambient {
                        let blit = pass.blit_encoder()?;
                        blit.fillBuffer_range_value(
                            &tables.ambient_sums,
                            NSRange {
                                location: 0,
                                length: tables.ambient_bytes,
                            },
                            0,
                        );
                        blit.endEncoding();

                        let enc = pass.compute_encoder()?;
                        enc.setComputePipelineState(&pipes.ambient);
                        // SAFETY: bindings 0..5 match `shaders/stylize_ambient.slang`.
                        unsafe {
                            enc.setBytes_length_atIndex(
                                NonNull::from(&sty_params).cast(),
                                size_of_val(&sty_params),
                                0,
                            );
                            enc.setBuffer_offset_atIndex(Some(fin_lit), 0, 1);
                            enc.setBuffer_offset_atIndex(Some(dummy_stats), 0, 2);
                            enc.setBuffer_offset_atIndex(Some(&fin_gbuf.albedo_depth), 0, 3);
                            enc.setBuffer_offset_atIndex(Some(&fin_gbuf.material_ids), 0, 4);
                            enc.setBuffer_offset_atIndex(Some(&tables.ambient_sums), 0, 5);
                        }
                        enc.dispatchThreadgroups_threadsPerThreadgroup(
                            MTLSize {
                                width: ambient_groups as usize,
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
                    }

                    let enc = pass.compute_encoder()?;
                    enc.setComputePipelineState(&pipes.stylize);
                    // SAFETY: bindings 0..16 match `shaders/stylize.slang`.
                    unsafe {
                        enc.setBytes_length_atIndex(
                            NonNull::from(&sty_params).cast(),
                            size_of_val(&sty_params),
                            0,
                        );
                        enc.setBuffer_offset_atIndex(Some(fin_lit), 0, 1);
                        enc.setBuffer_offset_atIndex(Some(dummy_stats), 0, 2);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.normals), 0, 3);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.albedo_depth), 0, 4);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.material_ids), 0, 5);
                        enc.setBuffer_offset_atIndex(Some(&tables.headers), 0, 6);
                        enc.setBuffer_offset_atIndex(Some(&tables.layers), 0, 7);
                        enc.setBuffer_offset_atIndex(Some(&tables.data), 0, 8);
                        enc.setBuffer_offset_atIndex(Some(&tables.tex_info), 0, 9);
                        enc.setBuffer_offset_atIndex(Some(&tables.texels), 0, 10);
                        enc.setBuffer_offset_atIndex(Some(&tables.ambient_sums), 0, 11);
                        enc.setBuffer_offset_atIndex(Some(sty_dst), 0, 12);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.object_ids), 0, 13);
                        enc.setBuffer_offset_atIndex(Some(rscene.instances()), 0, 14);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.uv_sdf), 0, 15);
                        enc.setBuffer_offset_atIndex(Some(&fin_gbuf.tangents), 0, 16);
                    }
                    dispatch_2d(&enc, w, h);
                    enc.endEncoding();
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

                let enc = pass.compute_encoder()?;
                let bloom_buf: &ProtocolObject<dyn MTLBuffer> =
                    bloom_scratch_ref.unwrap_or(post_in);
                if bloom_on {
                    enc.setComputePipelineState(&pipes.bloom_h);
                    // SAFETY: bindings 0..2 match `shaders/bloom_h.slang`.
                    unsafe {
                        enc.setBytes_length_atIndex(
                            NonNull::from(&sty_params).cast(),
                            size_of_val(&sty_params),
                            0,
                        );
                        enc.setBuffer_offset_atIndex(Some(post_in), 0, 1);
                        enc.setBuffer_offset_atIndex(Some(bloom_buf), 0, 2);
                    }
                    enc.dispatchThreads_threadsPerThreadgroup(
                        MTLSize {
                            width: w as usize,
                            height: h as usize,
                            depth: 1,
                        },
                        MTLSize {
                            width: 8,
                            height: 8,
                            depth: 1,
                        },
                    );
                }

                enc.setComputePipelineState(&pipes.postprocess);
                // SAFETY: bindings 0..13 match `shaders/postprocess.slang`.
                unsafe {
                    enc.setBytes_length_atIndex(
                        NonNull::from(&sty_params).cast(),
                        size_of_val(&sty_params),
                        0,
                    );
                    enc.setBuffer_offset_atIndex(Some(post_in), 0, 1);
                    enc.setBuffer_offset_atIndex(Some(&fin_gbuf.normals), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(&fin_gbuf.albedo_depth), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(&fin_gbuf.object_ids), 0, 4);
                    enc.setBuffer_offset_atIndex(Some(&fin_gbuf.material_ids), 0, 5);
                    enc.setBuffer_offset_atIndex(Some(&tables.headers), 0, 6);
                    enc.setBuffer_offset_atIndex(Some(&outs.out_beauty), 0, 7);
                    enc.setBuffer_offset_atIndex(Some(&fin_gbuf.uv_sdf), 0, 8);
                    enc.setBuffer_offset_atIndex(Some(&fin_gbuf.coverage), 0, 9);
                    enc.setBuffer_offset_atIndex(Some(&tables.tex_info), 0, 10);
                    enc.setBuffer_offset_atIndex(Some(&tables.texels), 0, 11);
                    enc.setBuffer_offset_atIndex(Some(&fin_gbuf.motion), 0, 12);
                    enc.setBuffer_offset_atIndex(Some(bloom_buf), 0, 13);
                }
                enc.dispatchThreads_threadsPerThreadgroup(
                    MTLSize {
                        width: w as usize,
                        height: h as usize,
                        depth: 1,
                    },
                    MTLSize {
                        width: 8,
                        height: 8,
                        depth: 1,
                    },
                );
                enc.endEncoding();
            }
            Ok(())
        })?;

        self.last_composed = compose;
        self.last_gbuf_slot = cur_slot;
        self.last_gbuf_minimal = minimal_gbuf;
        self.last_view = Some(*rscene.view());
        self.last_scene_rev = rscene.lighting_rev();
        self.last_full_scene_rev = rscene.scene_rev();
        if cull_on {
            // SAFETY: `cull_counters` is 16 bytes `StorageModeShared` and command buffer completed.
            let c = unsafe {
                std::slice::from_raw_parts(self.cull_counters.contents().as_ptr().cast::<u32>(), 4)
            };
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

    /// Read-only handle to the last rendered linear HDR beauty GPU buffer (`width * height * 3`
    /// `f32`) for zero-copy host GPU compositing without CPU readback.
    pub fn beauty_buffer(&self) -> Option<&ProtocolObject<dyn MTLBuffer>> {
        let outs = self.outputs.as_ref()?;
        Some(if outs.post || outs.stylized {
            &outs.out_beauty
        } else if self.last_composed {
            &outs.final_beauty
        } else {
            &outs.raw_beauty
        })
    }

    /// Copies the last rendered beauty GPU buffer directly into a zero-copy macOS `IOSurface`
    /// (`SharedSurface`) with no intermediate CPU `Vec` allocation.
    pub fn present_to_surface(
        &self,
        surface: &verion_gpu_metal::SharedSurface,
    ) -> Result<(), Error> {
        let buf = self
            .beauty_buffer()
            .ok_or_else(|| Error::Scene("Aerion has not rendered a frame yet".into()))?;
        surface.copy_from_rgb_buffer(buf, 1.0)
    }

    /// Reads the last rendered linear HDR beauty image (`width * height` RGB pixels).
    /// Returns the stylized + postprocessed image when `RenderOptions::stylized` was enabled.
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
        // SAFETY: `src` holds `pixels * 3` f32 values and the command buffer completed.
        let raw = unsafe {
            std::slice::from_raw_parts(src.contents().as_ptr().cast::<f32>(), pixels * 3)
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
        // SAFETY: `src` holds `pixels * 3` f32 values and the command buffer completed.
        let raw = unsafe {
            std::slice::from_raw_parts(src.contents().as_ptr().cast::<f32>(), pixels * 3)
        };
        raw.as_chunks::<3>().0.to_vec()
    }

    /// Reads the last rendered native-resolution G-Buffer (`normals` + Verion [`Aovs`]).
    pub fn read_aovs(&self) -> Option<(Vec<[f32; 3]>, Aovs)> {
        let outs = self.outputs.as_ref()?;
        let (w, h) = (outs.width, outs.height);
        let pixels = (w as usize) * (h as usize);
        let gb = select_native_gbuf(outs, self.last_gbuf_slot);
        let ad: Vec<f32> = readback_private(&self.ctx, &gb.albedo_depth, pixels * 4)?;
        let (normals, ids, mids, cov) = if self.last_gbuf_minimal {
            let guide_u16: Vec<u16> = readback_tex_private(&self.ctx, &gb.tex_guide, w, h, 8)?;
            let ids_raw: Vec<u32> = readback_tex_private(&self.ctx, &gb.tex_ids, w, h, 8)?;
            let mut ns = Vec::with_capacity(pixels);
            for chunk in guide_u16.as_chunks::<4>().0 {
                ns.push([
                    f16_to_f32(chunk[0]),
                    f16_to_f32(chunk[1]),
                    f16_to_f32(chunk[2]),
                ]);
            }
            let mut obj = Vec::with_capacity(pixels);
            let mut mat = Vec::with_capacity(pixels);
            let mut cv = Vec::with_capacity(pixels);
            for chunk in ids_raw.as_chunks::<2>().0 {
                obj.push(chunk[0]);
                mat.push(chunk[1]);
                cv.push(if chunk[0] != 0 { 1.0 } else { 0.0 });
            }
            (ns, obj, mat, cv)
        } else {
            let ns: Vec<f32> = readback_private(&self.ctx, &gb.normals, pixels * 3)?;
            let ids: Vec<u32> = readback_private(&self.ctx, &gb.object_ids, pixels)?;
            let mids: Vec<u32> = readback_private(&self.ctx, &gb.material_ids, pixels)?;
            let cov: Vec<f32> = readback_private(&self.ctx, &gb.coverage, pixels)?;
            (ns.as_chunks::<3>().0.to_vec(), ids, mids, cov)
        };
        let mot: Vec<f32> = readback_private(&self.ctx, &gb.motion, pixels * 2)?;
        let uvsdf: Vec<f32> = readback_private(&self.ctx, &gb.uv_sdf, pixels * 3)?;
        let tans: Vec<f32> = readback_private(&self.ctx, &gb.tangents, pixels * 3)?;
        let ad = ad.as_chunks::<4>().0;
        let uvsdf = uvsdf.as_chunks::<3>().0;
        Some((
            normals,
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
        let raw: Vec<f32> = readback_private(&self.ctx, src, pixels * LIGHTING_STRIDE)?;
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
fn encode_gbuffer(
    pass: &PassContext<'_>,
    pipe: &ProtocolObject<dyn MTLComputePipelineState>,
    tex_arg: &ProtocolObject<dyn MTLBuffer>,
    vbuf: &ProtocolObject<dyn MTLTexture>,
    rscene: &MetalRenderScene,
    params_buf: &ProtocolObject<dyn MTLBuffer>,
    gbuf: &GbufSet,
    w: u32,
    h: u32,
) -> Result<(), Error> {
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(pipe);
    let prev_pos = rscene
        .prev_positions()
        .unwrap_or_else(|| rscene.positions());
    // SAFETY: texture(0..2) and buffer(0..18) match `resolve_gbuffer.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(vbuf), 0);
        enc.setTexture_atIndex(Some(&gbuf.tex_guide), 1);
        enc.setTexture_atIndex(Some(&gbuf.tex_ids), 2);
        enc.setBuffer_offset_atIndex(Some(tex_arg), 0, 0);
        enc.setBuffer_offset_atIndex(Some(rscene.positions()), 0, 1);
        enc.setBuffer_offset_atIndex(Some(prev_pos), 0, 2);
        enc.setBuffer_offset_atIndex(Some(rscene.indices()), 0, 3);
        enc.setBuffer_offset_atIndex(Some(rscene.instances()), 0, 4);
        enc.setBuffer_offset_atIndex(Some(rscene.prev_instances()), 0, 5);
        enc.setBuffer_offset_atIndex(Some(rscene.materials()), 0, 6);
        enc.setBuffer_offset_atIndex(Some(rscene.uvs()), 0, 7);
        enc.setBuffer_offset_atIndex(Some(rscene.vnormals()), 0, 8);
        enc.setBuffer_offset_atIndex(Some(rscene.vface_sdf()), 0, 9);
        enc.setBuffer_offset_atIndex(Some(params_buf), 0, 10);
        enc.setBuffer_offset_atIndex(Some(&gbuf.normals), 0, 11);
        enc.setBuffer_offset_atIndex(Some(&gbuf.albedo_depth), 0, 12);
        enc.setBuffer_offset_atIndex(Some(&gbuf.object_ids), 0, 13);
        enc.setBuffer_offset_atIndex(Some(&gbuf.material_ids), 0, 14);
        enc.setBuffer_offset_atIndex(Some(&gbuf.coverage), 0, 15);
        enc.setBuffer_offset_atIndex(Some(&gbuf.motion), 0, 16);
        enc.setBuffer_offset_atIndex(Some(&gbuf.uv_sdf), 0, 17);
        enc.setBuffer_offset_atIndex(Some(&gbuf.tangents), 0, 18);
    }
    rscene.textures().use_resources(&enc);
    dispatch_2d(&enc, w, h);
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
fn encode_resolve(
    pass: &PassContext<'_>,
    pipe: &ProtocolObject<dyn MTLComputePipelineState>,
    tex_arg: &ProtocolObject<dyn MTLBuffer>,
    vbuf: &ProtocolObject<dyn MTLTexture>,
    rscene: &MetalRenderScene,
    params_buf: &ProtocolObject<dyn MTLBuffer>,
    outs: &FrameOutputs,
    gbuf: &GbufSet,
    w: u32,
    h: u32,
) -> Result<(), Error> {
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(pipe);

    let prev_pos = rscene
        .prev_positions()
        .unwrap_or_else(|| rscene.positions());
    // SAFETY: texture(0..6) and buffer(0..25) match `resolve_direct.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(vbuf), 0);
        enc.setTexture_atIndex(Some(&outs.raw_direct), 1);
        enc.setTexture_atIndex(Some(&outs.raw_indirect), 2);
        enc.setTexture_atIndex(Some(&outs.raw_spec), 3);
        enc.setTexture_atIndex(Some(&outs.raw_emissive), 4);
        enc.setTexture_atIndex(Some(&gbuf.tex_guide), 5);
        enc.setTexture_atIndex(Some(&gbuf.tex_ids), 6);

        enc.setBuffer_offset_atIndex(Some(tex_arg), 0, 0);
        enc.setAccelerationStructure_atBufferIndex(Some(rscene.tlas().raw()), 1);
        enc.setBuffer_offset_atIndex(Some(rscene.positions()), 0, 2);
        enc.setBuffer_offset_atIndex(Some(prev_pos), 0, 3);
        enc.setBuffer_offset_atIndex(Some(rscene.indices()), 0, 4);
        enc.setBuffer_offset_atIndex(Some(rscene.instances()), 0, 5);
        enc.setBuffer_offset_atIndex(Some(rscene.prev_instances()), 0, 6);
        enc.setBuffer_offset_atIndex(Some(rscene.materials()), 0, 7);
        enc.setBuffer_offset_atIndex(Some(rscene.lights()), 0, 8);
        enc.setBuffer_offset_atIndex(Some(rscene.emitters()), 0, 9);
        enc.setBuffer_offset_atIndex(Some(rscene.emit_cdf()), 0, 10);
        enc.setBuffer_offset_atIndex(Some(&rscene.env().pixels), 0, 11);
        enc.setBuffer_offset_atIndex(Some(rscene.uvs()), 0, 12);
        enc.setBuffer_offset_atIndex(Some(rscene.vnormals()), 0, 13);
        enc.setBuffer_offset_atIndex(Some(rscene.vface_sdf()), 0, 14);
        enc.setBuffer_offset_atIndex(Some(params_buf), 0, 15);
        enc.setBuffer_offset_atIndex(Some(&outs.raw_beauty), 0, 16);
        enc.setBuffer_offset_atIndex(Some(&outs.raw_lighting), 0, 17);
        enc.setBuffer_offset_atIndex(Some(&gbuf.normals), 0, 18);
        enc.setBuffer_offset_atIndex(Some(&gbuf.albedo_depth), 0, 19);
        enc.setBuffer_offset_atIndex(Some(&gbuf.object_ids), 0, 20);
        enc.setBuffer_offset_atIndex(Some(&gbuf.material_ids), 0, 21);
        enc.setBuffer_offset_atIndex(Some(&gbuf.coverage), 0, 22);
        enc.setBuffer_offset_atIndex(Some(&gbuf.motion), 0, 23);
        enc.setBuffer_offset_atIndex(Some(&gbuf.uv_sdf), 0, 24);
        enc.setBuffer_offset_atIndex(Some(&gbuf.tangents), 0, 25);
    }
    rscene.textures().use_resources(&enc);
    for blas in rscene.tlas().blases() {
        enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
    }
    dispatch_2d(&enc, w, h);
    enc.endEncoding();
    Ok(())
}

type TexRef<'a> = &'a ProtocolObject<dyn MTLTexture>;

fn select_irrad(
    outs: &FrameOutputs,
    which: InternalIrradSource,
) -> (TexRef<'_>, TexRef<'_>, TexRef<'_>) {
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

fn dispatch_2d(enc: &ProtocolObject<dyn MTLComputeCommandEncoder>, w: u32, h: u32) {
    let tg = MTLSize {
        width: 8,
        height: 8,
        depth: 1,
    };
    let grid = MTLSize {
        width: (w as usize).div_ceil(8),
        height: (h as usize).div_ceil(8),
        depth: 1,
    };
    enc.dispatchThreadgroups_threadsPerThreadgroup(grid, tg);
}

fn alloc_tex(
    ctx: &MetalContext,
    format: MTLPixelFormat,
    width: u32,
    height: u32,
) -> Result<Obj<dyn MTLTexture>, Error> {
    let w = width.max(1) as usize;
    let h = height.max(1) as usize;
    let bpp = match format {
        MTLPixelFormat::RGBA32Float => 16,
        _ => 8,
    };
    ctx.check_fits(w * h * bpp + 4096)?;
    // SAFETY: `w > 0 && h > 0`.
    let desc = unsafe {
        MTLTextureDescriptor::texture2DDescriptorWithPixelFormat_width_height_mipmapped(
            format, w, h, false,
        )
    };
    desc.setStorageMode(MTLStorageMode::Private);
    desc.setUsage(MTLTextureUsage::ShaderRead | MTLTextureUsage::ShaderWrite);
    ctx.device()
        .newTextureWithDescriptor(&desc)
        .ok_or(Error::Resource("aerion 2D texture"))
}

fn alloc_shared(ctx: &MetalContext, bytes: usize) -> Result<Obj<dyn MTLBuffer>, Error> {
    let len = bytes.max(4);
    ctx.check_fits(len)?;
    ctx.device()
        .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
        .ok_or(Error::Resource("aerion shared buffer"))
}

fn alloc_private(ctx: &MetalContext, bytes: usize) -> Result<Obj<dyn MTLBuffer>, Error> {
    let len = bytes.max(4);
    ctx.check_fits(len)?;
    ctx.device()
        .newBufferWithLength_options(len, MTLResourceOptions::StorageModePrivate)
        .ok_or(Error::Resource("aerion private buffer"))
}

fn readback_private<T: Copy>(
    ctx: &MetalContext,
    src: &ProtocolObject<dyn MTLBuffer>,
    count: usize,
) -> Option<Vec<T>> {
    let bytes = count * size_of::<T>();
    if bytes == 0 {
        return Some(Vec::new());
    }
    let staging = ctx
        .device()
        .newBufferWithLength_options(bytes, MTLResourceOptions::StorageModeShared)?;
    let cb = ctx.queue().commandBuffer()?;
    let blit = cb.blitCommandEncoder()?;
    // SAFETY: `src` and `staging` both hold at least `bytes` bytes.
    unsafe {
        blit.copyFromBuffer_sourceOffset_toBuffer_destinationOffset_size(
            src, 0, &staging, 0, bytes,
        );
    }
    blit.endEncoding();
    cb.commit();
    cb.waitUntilCompleted();
    // SAFETY: `staging` is `StorageModeShared`, holds `count` elements of `T`, and blit finished.
    let slice =
        unsafe { std::slice::from_raw_parts(staging.contents().as_ptr().cast::<T>(), count) };
    Some(slice.to_vec())
}

fn readback_tex_private<T: Copy>(
    ctx: &MetalContext,
    src: &ProtocolObject<dyn MTLTexture>,
    width: u32,
    height: u32,
    bytes_per_pixel: usize,
) -> Option<Vec<T>> {
    let row_bytes = (width as usize) * bytes_per_pixel;
    let total_bytes = row_bytes * (height as usize);
    let count = total_bytes / size_of::<T>();
    if total_bytes == 0 {
        return Some(Vec::new());
    }
    let staging = ctx
        .device()
        .newBufferWithLength_options(total_bytes, MTLResourceOptions::StorageModeShared)?;
    let cb = ctx.queue().commandBuffer()?;
    let blit = cb.blitCommandEncoder()?;
    // SAFETY: `staging` holds `total_bytes = width * height * bytes_per_pixel`.
    unsafe {
        blit.copyFromTexture_sourceSlice_sourceLevel_sourceOrigin_sourceSize_toBuffer_destinationOffset_destinationBytesPerRow_destinationBytesPerImage(
            src,
            0,
            0,
            MTLOrigin { x: 0, y: 0, z: 0 },
            MTLSize {
                width: width as usize,
                height: height as usize,
                depth: 1,
            },
            &staging,
            0,
            row_bytes,
            total_bytes,
        );
    }
    blit.endEncoding();
    cb.commit();
    cb.waitUntilCompleted();
    // SAFETY: `staging` is `StorageModeShared` and blit completed.
    let slice =
        unsafe { std::slice::from_raw_parts(staging.contents().as_ptr().cast::<T>(), count) };
    Some(slice.to_vec())
}

fn f16_to_f32(bits: u16) -> f32 {
    let sign = u32::from(bits >> 15) << 31;
    let exp = u32::from((bits >> 10) & 0x1F);
    let mant = u32::from(bits & 0x3FF);
    let out = if exp == 0 {
        if mant == 0 {
            sign
        } else {
            let mut m = mant;
            let mut e = 127i32 - 14;
            while (m & 0x400) == 0 {
                m <<= 1;
                e -= 1;
            }
            sign | ((e as u32) << 23) | ((m & 0x3FF) << 13)
        }
    } else if exp == 31 {
        sign | 0x7F80_0000 | (mant << 13)
    } else {
        sign | ((exp + 112) << 23) | (mant << 13)
    };
    f32::from_bits(out)
}

fn compile_compute(
    ctx: &MetalContext,
    msl: &str,
    entry: &str,
) -> Result<Obj<dyn MTLComputePipelineState>, Error> {
    let lib = ctx
        .device()
        .newLibraryWithSource_options_error(&NSString::from_str(msl), None)
        .map_err(|e| Error::Shader(e.to_string()))?;
    let func = lib
        .newFunctionWithName(&NSString::from_str(entry))
        .ok_or_else(|| Error::Shader(format!("entry point `{entry}` not found")))?;
    ctx.device()
        .newComputePipelineStateWithFunction_error(&func)
        .map_err(|e| Error::Shader(e.to_string()))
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
    rscene: &MetalRenderScene,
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
    skip_aux_gbuf: bool,
    skip_beauty: bool,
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
        | (u32::from(skip_aux_gbuf) << 3)
        | (u32::from(skip_beauty) << 4)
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
    rscene: &MetalRenderScene,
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
        false,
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
