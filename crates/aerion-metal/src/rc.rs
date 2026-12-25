//! Aerion RC (A7, ADR-0030): Adaptive Screen Probes + Octahedral Radiance Cache Metal backend.

use std::ptr::NonNull;

use objc2::runtime::ProtocolObject;
use objc2_foundation::NSString;
use objc2_metal::{
    MTLArgumentEncoder, MTLBuffer, MTLCommandEncoder, MTLComputeCommandEncoder,
    MTLComputePipelineState, MTLDataType, MTLDevice, MTLFunction, MTLFunctionConstantValues,
    MTLLibrary, MTLPixelFormat, MTLResourceOptions, MTLResourceUsage, MTLSize, MTLStorageMode,
    MTLTexture, MTLTextureDescriptor, MTLTextureUsage,
};

use crate::{Error, MetalContext, MetalRenderScene, Obj, PassContext, upload_shared};

const RC_RESTIR_INIT_MSL: &str = include_str!("../shaders/rc_restir_init.metal");
const RC_RESTIR_SPATIAL_MSL: &str = include_str!("../shaders/rc_restir_spatial.metal");
const RC_PROBE_PLACE_MSL: &str = include_str!("../shaders/rc_probe_place.metal");
const RC_WORLD_MARK_MSL: &str = include_str!("../shaders/rc_world_mark.metal");
const RC_WORLD_TRACE_MSL: &str = include_str!("../shaders/rc_world_trace.metal");
const RC_WORLD_FILTER_MSL: &str = include_str!("../shaders/rc_world_filter.metal");
const RC_PROBE_PDF_MSL: &str = include_str!("../shaders/rc_probe_pdf.metal");
const RC_PROBE_TRACE_MSL: &str = include_str!("../shaders/rc_probe_trace.metal");
const RC_PROBE_FILTER_MSL: &str = include_str!("../shaders/rc_probe_filter.metal");
const RC_PROBE_SH_MSL: &str = include_str!("../shaders/rc_probe_sh.metal");
const RC_GATHER_MSL: &str = include_str!("../shaders/rc_gather.metal");
const RC_GATHER_SPEC_MSL: &str = include_str!("../shaders/rc_gather_spec.metal");
const RC_SHARC_RESOLVE_MSL: &str = include_str!("../shaders/rc_sharc_resolve.metal");

const RC_OCT_RES: u32 = 8;
const RC_HEADER_WORDS: usize = 8;
const RC_SH_WORDS: usize = 32;
const RC_WRC_CASCADES: usize = 4;
const RC_WRC_CELLS_PER_CASCADE: usize = 4096;
const RC_WRC_POOL_SIZE: usize = 4096;
const RC_WRC_ATLAS_DIM: u32 = 512; // 64 * 8
const RC_SHARC_CAPACITY: usize = 262_144;

pub(crate) struct RcPipelines {
    restir_init: Obj<dyn MTLComputePipelineState>,
    restir_spatial: Obj<dyn MTLComputePipelineState>,
    place: Obj<dyn MTLComputePipelineState>,
    world_mark: Obj<dyn MTLComputePipelineState>,
    world_trace: Obj<dyn MTLComputePipelineState>,
    world_trace_tex_enc: Obj<dyn MTLArgumentEncoder>,
    world_filter: Obj<dyn MTLComputePipelineState>,
    probe_pdf: Obj<dyn MTLComputePipelineState>,
    trace: Obj<dyn MTLComputePipelineState>,
    trace_tex_enc: Obj<dyn MTLArgumentEncoder>,
    filter: Obj<dyn MTLComputePipelineState>,
    sh: Obj<dyn MTLComputePipelineState>,
    gather: Obj<dyn MTLComputePipelineState>,
    gather_spec_opaque: Obj<dyn MTLComputePipelineState>,
    gather_spec_trans: Obj<dyn MTLComputePipelineState>,
    gather_spec_tex_enc: Obj<dyn MTLArgumentEncoder>,
    sharc_resolve: Obj<dyn MTLComputePipelineState>,
    world_trace_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    trace_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    gather_spec_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
}

fn compile_compute(
    ctx: &MetalContext,
    source: &str,
    entry: &str,
) -> Result<Obj<dyn MTLComputePipelineState>, Error> {
    let lib = ctx
        .device()
        .newLibraryWithSource_options_error(&NSString::from_str(source), None)
        .map_err(|e| Error::Shader(format!("{entry}: {e}")))?;
    let func = lib
        .newFunctionWithName(&NSString::from_str(entry))
        .ok_or_else(|| Error::Shader(format!("{entry} entry point not found")))?;
    ctx.device()
        .newComputePipelineStateWithFunction_error(&func)
        .map_err(|e| Error::Shader(format!("{entry} PSO: {e}")))
}

type ComputeWithTexHeap = (
    Obj<dyn MTLComputePipelineState>,
    Obj<dyn MTLArgumentEncoder>,
);

fn compile_compute_with_tex_heap(
    ctx: &MetalContext,
    source: &str,
    entry: &str,
) -> Result<ComputeWithTexHeap, Error> {
    let lib = ctx
        .device()
        .newLibraryWithSource_options_error(&NSString::from_str(source), None)
        .map_err(|e| Error::Shader(format!("{entry}: {e}")))?;
    let func = lib
        .newFunctionWithName(&NSString::from_str(entry))
        .ok_or_else(|| Error::Shader(format!("{entry} entry point not found")))?;
    // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
    let tex_enc = unsafe { func.newArgumentEncoderWithBufferIndex(0) };
    let pipe = ctx
        .device()
        .newComputePipelineStateWithFunction_error(&func)
        .map_err(|e| Error::Shader(format!("{entry} PSO: {e}")))?;
    Ok((pipe, tex_enc))
}

impl RcPipelines {
    pub(crate) fn new(ctx: &MetalContext) -> Result<Self, Error> {
        let restir_init = compile_compute(ctx, RC_RESTIR_INIT_MSL, "rc_restir_init")?;
        let restir_spatial = compile_compute(ctx, RC_RESTIR_SPATIAL_MSL, "rc_restir_spatial")?;
        let place = compile_compute(ctx, RC_PROBE_PLACE_MSL, "rc_probe_place")?;
        let world_mark = compile_compute(ctx, RC_WORLD_MARK_MSL, "rc_world_mark")?;
        let (world_trace, world_trace_tex_enc) =
            compile_compute_with_tex_heap(ctx, RC_WORLD_TRACE_MSL, "rc_world_trace")?;
        let world_filter = compile_compute(ctx, RC_WORLD_FILTER_MSL, "rc_world_filter")?;
        let probe_pdf = compile_compute(ctx, RC_PROBE_PDF_MSL, "rc_probe_pdf")?;
        let (trace, trace_tex_enc) =
            compile_compute_with_tex_heap(ctx, RC_PROBE_TRACE_MSL, "rc_probe_trace")?;
        let filter = compile_compute(ctx, RC_PROBE_FILTER_MSL, "rc_probe_filter")?;
        let sh = compile_compute(ctx, RC_PROBE_SH_MSL, "rc_probe_sh")?;
        let gather = compile_compute(ctx, RC_GATHER_MSL, "rc_gather")?;
        let gs_lib = ctx
            .device()
            .newLibraryWithSource_options_error(&NSString::from_str(RC_GATHER_SPEC_MSL), None)
            .map_err(|e| Error::Shader(format!("rc_gather_spec: {e}")))?;
        let make_gs_fn = |has_trans: bool| -> Result<Obj<dyn MTLFunction>, Error> {
            let fcv = MTLFunctionConstantValues::new();
            // SAFETY: function constant 0 is `bool hasTranslucentCompiled` in `rc_gather_spec.metal`.
            unsafe {
                fcv.setConstantValue_type_atIndex(
                    NonNull::from(&has_trans).cast(),
                    MTLDataType::Bool,
                    0,
                );
            }
            gs_lib
                .newFunctionWithName_constantValues_error(
                    &NSString::from_str("rc_gather_spec"),
                    &fcv,
                )
                .map_err(|e| Error::Shader(format!("rc_gather_spec fn: {e}")))
        };
        let gs_fn_trans = make_gs_fn(true)?;
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
        let gather_spec_tex_enc = unsafe { gs_fn_trans.newArgumentEncoderWithBufferIndex(0) };
        let gather_spec_trans = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&gs_fn_trans)
            .map_err(|e| Error::Shader(format!("rc_gather_spec trans PSO: {e}")))?;
        let gs_fn_opaque = make_gs_fn(false)?;
        let gather_spec_opaque = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&gs_fn_opaque)
            .map_err(|e| Error::Shader(format!("rc_gather_spec opaque PSO: {e}")))?;
        let sharc_resolve = compile_compute(ctx, RC_SHARC_RESOLVE_MSL, "rc_sharc_resolve")?;
        Ok(Self {
            restir_init,
            restir_spatial,
            place,
            world_mark,
            world_trace,
            world_trace_tex_enc,
            world_filter,
            probe_pdf,
            trace,
            trace_tex_enc,
            filter,
            sh,
            gather,
            gather_spec_opaque,
            gather_spec_trans,
            gather_spec_tex_enc,
            sharc_resolve,
            world_trace_tex_cache: None,
            trace_tex_cache: None,
            gather_spec_tex_cache: None,
        })
    }

    pub(crate) fn ensure_tex_args(
        &mut self,
        ctx: &MetalContext,
        rscene: &MetalRenderScene,
    ) -> Result<(), Error> {
        let rev = rscene.textures().rev();
        if self
            .world_trace_tex_cache
            .as_ref()
            .is_none_or(|(r, _)| *r != rev)
        {
            let arg = rscene
                .textures()
                .encode_argument_buffer(ctx, &self.world_trace_tex_enc)?;
            self.world_trace_tex_cache = Some((rev, arg));
        }
        if self.trace_tex_cache.as_ref().is_none_or(|(r, _)| *r != rev) {
            let arg = rscene
                .textures()
                .encode_argument_buffer(ctx, &self.trace_tex_enc)?;
            self.trace_tex_cache = Some((rev, arg));
        }
        if self
            .gather_spec_tex_cache
            .as_ref()
            .is_none_or(|(r, _)| *r != rev)
        {
            let arg = rscene
                .textures()
                .encode_argument_buffer(ctx, &self.gather_spec_tex_enc)?;
            self.gather_spec_tex_cache = Some((rev, arg));
        }
        Ok(())
    }

    fn world_trace_tex_arg(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self
            .world_trace_tex_cache
            .as_ref()
            .expect("world trace tex arg")
            .1
    }

    fn trace_tex_arg(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.trace_tex_cache.as_ref().expect("trace tex arg").1
    }

    fn gather_spec_tex_arg(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self
            .gather_spec_tex_cache
            .as_ref()
            .expect("gather spec tex arg")
            .1
    }
}

fn alloc_private(ctx: &MetalContext, bytes: usize) -> Result<Obj<dyn MTLBuffer>, Error> {
    let len = bytes.max(16);
    ctx.check_fits(len)?;
    ctx.device()
        .newBufferWithLength_options(len, MTLResourceOptions::StorageModePrivate)
        .ok_or(Error::Resource("rc private buffer"))
}

fn alloc_tex(
    ctx: &MetalContext,
    format: MTLPixelFormat,
    width: u32,
    height: u32,
) -> Result<Obj<dyn MTLTexture>, Error> {
    let w = width.max(1) as usize;
    let h = height.max(1) as usize;
    let desc = unsafe {
        MTLTextureDescriptor::texture2DDescriptorWithPixelFormat_width_height_mipmapped(
            format, w, h, false,
        )
    };
    desc.setUsage(MTLTextureUsage::ShaderRead | MTLTextureUsage::ShaderWrite);
    desc.setStorageMode(MTLStorageMode::Private);
    ctx.device()
        .newTextureWithDescriptor(&desc)
        .ok_or(Error::Resource("rc texture"))
}

pub(crate) struct RcResources {
    pub low_w: u32,
    pub low_h: u32,
    pub tile_size: u32,
    pub grid_w: u32,
    pub grid_h: u32,
    pub atlas_cols: u32,
    pub base_count: u32,
    pub max_probes: u32,
    pub headers: [Obj<dyn MTLBuffer>; 2],
    pub tile_adaptive: [Obj<dyn MTLTexture>; 2],
    pub indirect_args: Obj<dyn MTLBuffer>,
    pub probe_pdf: Obj<dyn MTLTexture>,
    pub probe_radiance: Obj<dyn MTLTexture>,
    pub probe_filtered: [Obj<dyn MTLTexture>; 2],
    pub probe_sh: Obj<dyn MTLBuffer>,
    pub stylize_guide: Obj<dyn MTLTexture>,
    pub spec_tile_list: Obj<dyn MTLBuffer>,
    // Phase 2: World-Space Directional Radiance Cache (WRC) + SHaRC v2 directional buffers.
    pub wrc_clipmap: Obj<dyn MTLBuffer>,
    pub wrc_probe_meta: Obj<dyn MTLBuffer>,
    pub wrc_update_queue: Obj<dyn MTLBuffer>,
    pub wrc_probe_atlas: Obj<dyn MTLTexture>,
    pub wrc_probe_atlas_filtered: Obj<dyn MTLTexture>,
    pub sharc_dir_accum: Obj<dyn MTLBuffer>,
    pub sharc_dir: Obj<dyn MTLBuffer>,
    // Phase 4: Spatiotemporal ReSTIR-DI per-pixel reservoirs (16 bytes/px: prev/cur + temp).
    pub restir_reservoirs: [Obj<dyn MTLBuffer>; 2],
    pub restir_temp: Obj<dyn MTLBuffer>,
    pub wrc_needs_clear: bool,
    pub slot: usize,
    pub has_prev: bool,
}

impl RcResources {
    pub(crate) fn allocate(
        ctx: &MetalContext,
        low_w: u32,
        low_h: u32,
        tile_size: u32,
    ) -> Result<Self, Error> {
        let tile = if tile_size <= 8 { 8 } else { 16 };
        let grid_w = low_w.max(1).div_ceil(tile);
        let grid_h = low_h.max(1).div_ceil(tile);
        let base_count = grid_w * grid_h;
        // Reserve 50% extra slots for adaptive 8x8 edge sub-probes.
        let adaptive_rows = grid_h.div_ceil(2);
        let atlas_rows = grid_h + adaptive_rows;
        let atlas_cols = grid_w;
        let max_probes = atlas_cols * atlas_rows;

        let hdr_bytes = (max_probes as usize) * RC_HEADER_WORDS * size_of::<u32>();
        let sh_bytes = (max_probes as usize) * RC_SH_WORDS * size_of::<f32>();
        let atlas_w = atlas_cols * RC_OCT_RES;
        let atlas_h = atlas_rows * RC_OCT_RES;

        let headers = [
            alloc_private(ctx, hdr_bytes)?,
            alloc_private(ctx, hdr_bytes)?,
        ];
        let tile_adaptive = [
            alloc_tex(ctx, MTLPixelFormat::R32Uint, grid_w * 2, grid_h * 2)?,
            alloc_tex(ctx, MTLPixelFormat::R32Uint, grid_w * 2, grid_h * 2)?,
        ];
        let indirect_args = upload_shared(ctx, &[base_count, 1u32, 1u32, 0u32])?;
        let probe_pdf = alloc_tex(ctx, MTLPixelFormat::R16Float, atlas_w, atlas_h)?;
        let probe_radiance = alloc_tex(ctx, MTLPixelFormat::RGBA16Float, atlas_w, atlas_h)?;
        let probe_filtered = [
            alloc_tex(ctx, MTLPixelFormat::RGBA16Float, atlas_w, atlas_h)?,
            alloc_tex(ctx, MTLPixelFormat::RGBA16Float, atlas_w, atlas_h)?,
        ];
        let probe_sh = alloc_private(ctx, sh_bytes)?;
        let stylize_guide = alloc_tex(ctx, MTLPixelFormat::RGBA16Float, low_w, low_h)?;
        let spec_tiles = (low_w.max(1).div_ceil(8) as usize) * (low_h.max(1).div_ceil(8) as usize);
        let mut init_spec_tiles = vec![0u32; 4 + spec_tiles];
        init_spec_tiles[1] = 1;
        init_spec_tiles[2] = 1;
        let spec_tile_list = upload_shared(ctx, &init_spec_tiles)?;

        let wrc_clipmap = alloc_private(
            ctx,
            RC_WRC_CASCADES * RC_WRC_CELLS_PER_CASCADE * size_of::<u32>(),
        )?;
        let wrc_probe_meta = alloc_private(ctx, RC_WRC_POOL_SIZE * 4 * size_of::<u32>())?;
        let mut init_queue = vec![0u32; 4 + RC_WRC_POOL_SIZE];
        init_queue[1] = 1;
        init_queue[2] = 1;
        let wrc_update_queue = upload_shared(ctx, &init_queue)?;
        let wrc_probe_atlas = alloc_tex(
            ctx,
            MTLPixelFormat::RGBA16Float,
            RC_WRC_ATLAS_DIM,
            RC_WRC_ATLAS_DIM,
        )?;
        let wrc_probe_atlas_filtered = alloc_tex(
            ctx,
            MTLPixelFormat::RGBA16Float,
            RC_WRC_ATLAS_DIM,
            RC_WRC_ATLAS_DIM,
        )?;
        let sharc_dir_accum = alloc_private(ctx, RC_SHARC_CAPACITY * 4 * size_of::<u32>())?;
        let sharc_dir = alloc_private(ctx, RC_SHARC_CAPACITY * 4 * size_of::<f32>())?;
        let res_bytes = (low_w.max(1) as usize) * (low_h.max(1) as usize) * 4 * size_of::<u32>();
        let restir_reservoirs = [
            alloc_private(ctx, res_bytes)?,
            alloc_private(ctx, res_bytes)?,
        ];
        let restir_temp = alloc_private(ctx, res_bytes)?;

        Ok(Self {
            low_w,
            low_h,
            tile_size: tile,
            grid_w,
            grid_h,
            atlas_cols,
            base_count,
            max_probes,
            headers,
            tile_adaptive,
            indirect_args,
            probe_pdf,
            probe_radiance,
            probe_filtered,
            probe_sh,
            stylize_guide,
            spec_tile_list,
            wrc_clipmap,
            wrc_probe_meta,
            wrc_update_queue,
            wrc_probe_atlas,
            wrc_probe_atlas_filtered,
            sharc_dir_accum,
            sharc_dir,
            restir_reservoirs,
            restir_temp,
            wrc_needs_clear: true,
            slot: 0,
            has_prev: false,
        })
    }

    pub(crate) fn matches(&self, low_w: u32, low_h: u32, tile_size: u32) -> bool {
        let tile = if tile_size <= 8 { 8 } else { 16 };
        self.low_w == low_w && self.low_h == low_h && self.tile_size == tile
    }

    pub(crate) fn reset_history(&mut self) {
        self.has_prev = false;
        self.wrc_needs_clear = true;
    }

    pub(crate) fn reset_indirect_args(&self, reset_wrc_cursor: bool) {
        // SAFETY: `indirect_args` and `wrc_update_queue` are StorageModeShared written before encoding.
        unsafe {
            let ptr = self.indirect_args.contents().as_ptr().cast::<u32>();
            *ptr.add(0) = self.base_count;
            *ptr.add(1) = 1;
            *ptr.add(2) = 1;
            *ptr.add(3) = 0;

            let qptr = self.wrc_update_queue.contents().as_ptr().cast::<u32>();
            *qptr.add(0) = 0;
            *qptr.add(1) = 1;
            *qptr.add(2) = 1;
            if reset_wrc_cursor {
                *qptr.add(3) = 0;
            }

            let sptr = self.spec_tile_list.contents().as_ptr().cast::<u32>();
            *sptr.add(0) = 0;
            *sptr.add(1) = 1;
            *sptr.add(2) = 1;
            *sptr.add(3) = 0;
        }
    }

    pub(crate) fn cur_slot(&self) -> usize {
        self.slot
    }

    pub(crate) fn prev_slot(&self) -> usize {
        self.slot ^ 1
    }

    pub(crate) fn advance(&mut self) {
        self.has_prev = true;
        self.wrc_needs_clear = false;
        self.slot ^= 1;
    }

    #[allow(clippy::too_many_arguments)]
    pub(crate) fn build_wrc_params(
        &self,
        base_spacing: f32,
        probe_budget: u32,
        frame_index: u32,
        clear_all: bool,
        cam_pos: [f32; 3],
        max_radiance: f32,
        t_split_scale: f32,
    ) -> [u32; 16] {
        [
            base_spacing.max(0.25).to_bits(),
            probe_budget.clamp(64, RC_WRC_POOL_SIZE as u32),
            frame_index,
            u32::from(clear_all),
            cam_pos[0].to_bits(),
            cam_pos[1].to_bits(),
            cam_pos[2].to_bits(),
            max_radiance.to_bits(),
            self.max_probes,
            t_split_scale.to_bits(),
            0,
            0,
            0,
            0,
            0,
            0,
        ]
    }

    pub(crate) fn build_params(
        &self,
        frame_index: u32,
        rc_flags: u32,
        tan_half: f32,
        pixel_aspect: f32,
        cam_flags: u32,
        max_radiance: f32,
    ) -> [u32; 16] {
        [
            self.low_w,
            self.low_h,
            self.grid_w,
            self.grid_h,
            self.tile_size,
            self.atlas_cols,
            self.max_probes,
            frame_index,
            rc_flags,
            tan_half.to_bits(),
            pixel_aspect.to_bits(),
            cam_flags,
            self.grid_w,
            self.grid_h,
            self.atlas_cols,
            max_radiance.to_bits(),
        ]
    }
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_restir_init(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &MetalRenderScene,
    cur_guide: &ProtocolObject<dyn MTLTexture>,
    cur_ids: &ProtocolObject<dyn MTLTexture>,
    prev_guide: &ProtocolObject<dyn MTLTexture>,
    prev_ids: &ProtocolObject<dyn MTLTexture>,
    raw_spec: &ProtocolObject<dyn MTLTexture>,
    albedo_depth: &ProtocolObject<dyn MTLBuffer>,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
    cur_motion: &ProtocolObject<dyn MTLBuffer>,
    low_w: u32,
    low_h: u32,
) -> Result<(), Error> {
    let prev = rc.prev_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.restir_init);
    // SAFETY: texture(0..4) and buffer(0..8) match `rc_restir_init.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(cur_guide), 0);
        enc.setTexture_atIndex(Some(cur_ids), 1);
        enc.setTexture_atIndex(Some(prev_guide), 2);
        enc.setTexture_atIndex(Some(prev_ids), 3);
        enc.setTexture_atIndex(Some(raw_spec), 4);

        enc.setAccelerationStructure_atBufferIndex(Some(rscene.tlas().raw()), 0);
        enc.setBuffer_offset_atIndex(Some(rscene.materials()), 0, 1);
        enc.setBuffer_offset_atIndex(Some(rscene.lights()), 0, 2);
        enc.setBuffer_offset_atIndex(Some(albedo_depth), 0, 3);
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 4);
        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 5);
        enc.setBuffer_offset_atIndex(Some(cur_motion), 0, 6);
        enc.setBuffer_offset_atIndex(Some(&rc.restir_reservoirs[prev]), 0, 7);
        enc.setBuffer_offset_atIndex(Some(&rc.restir_temp), 0, 8);
    }
    for blas in rscene.tlas().blases() {
        enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
    }
    enc.dispatchThreadgroups_threadsPerThreadgroup(
        MTLSize {
            width: low_w.div_ceil(8) as usize,
            height: low_h.div_ceil(8) as usize,
            depth: 1,
        },
        MTLSize {
            width: 8,
            height: 8,
            depth: 1,
        },
    );
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_restir_spatial(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &MetalRenderScene,
    cur_guide: &ProtocolObject<dyn MTLTexture>,
    cur_ids: &ProtocolObject<dyn MTLTexture>,
    raw_direct: &ProtocolObject<dyn MTLTexture>,
    raw_spec: &ProtocolObject<dyn MTLTexture>,
    albedo_depth: &ProtocolObject<dyn MTLBuffer>,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    raw_beauty: &ProtocolObject<dyn MTLBuffer>,
    raw_lighting: &ProtocolObject<dyn MTLBuffer>,
    low_w: u32,
    low_h: u32,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.restir_spatial);
    // SAFETY: texture(0..3) and buffer(0..8) match `rc_restir_spatial.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(cur_guide), 0);
        enc.setTexture_atIndex(Some(cur_ids), 1);
        enc.setTexture_atIndex(Some(raw_direct), 2);
        enc.setTexture_atIndex(Some(raw_spec), 3);

        enc.setAccelerationStructure_atBufferIndex(Some(rscene.tlas().raw()), 0);
        enc.setBuffer_offset_atIndex(Some(rscene.materials()), 0, 1);
        enc.setBuffer_offset_atIndex(Some(rscene.lights()), 0, 2);
        enc.setBuffer_offset_atIndex(Some(albedo_depth), 0, 3);
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 4);
        enc.setBuffer_offset_atIndex(Some(&rc.restir_temp), 0, 5);
        enc.setBuffer_offset_atIndex(Some(&rc.restir_reservoirs[cur]), 0, 6);
        enc.setBuffer_offset_atIndex(Some(raw_beauty), 0, 7);
        enc.setBuffer_offset_atIndex(Some(raw_lighting), 0, 8);
    }
    for blas in rscene.tlas().blases() {
        enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
    }
    enc.dispatchThreadgroups_threadsPerThreadgroup(
        MTLSize {
            width: low_w.div_ceil(8) as usize,
            height: low_h.div_ceil(8) as usize,
            depth: 1,
        },
        MTLSize {
            width: 8,
            height: 8,
            depth: 1,
        },
    );
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_place(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cur_guide: &ProtocolObject<dyn MTLTexture>,
    cur_ids: &ProtocolObject<dyn MTLTexture>,
    albedo_depth: &ProtocolObject<dyn MTLBuffer>,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.place);
    // SAFETY: bindings match `rc_probe_place.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(cur_guide), 0);
        enc.setTexture_atIndex(Some(cur_ids), 1);
        enc.setTexture_atIndex(Some(&rc.tile_adaptive[cur]), 2);

        enc.setBuffer_offset_atIndex(Some(albedo_depth), 0, 0);
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 1);
        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 2);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 3);
        enc.setBuffer_offset_atIndex(Some(&rc.indirect_args), 0, 4);
    }
    enc.dispatchThreadgroups_threadsPerThreadgroup(
        MTLSize {
            width: rc.grid_w as usize,
            height: rc.grid_h as usize,
            depth: 1,
        },
        MTLSize {
            width: 16,
            height: 16,
            depth: 1,
        },
    );
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_world_mark(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
    wrc_params: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.world_mark);
    // SAFETY: buffer(0..6) match `rc_world_mark.metal`.
    unsafe {
        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 0);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 1);
        enc.setBuffer_offset_atIndex(Some(&rc.indirect_args), 0, 2);
        enc.setBuffer_offset_atIndex(Some(wrc_params), 0, 3);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_clipmap), 0, 4);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_probe_meta), 0, 5);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_update_queue), 0, 6);
    }
    let groups = rc.max_probes.max(64).div_ceil(64) as usize;
    enc.dispatchThreadgroups_threadsPerThreadgroup(
        MTLSize {
            width: groups,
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
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_world_trace(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &MetalRenderScene,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    wrc_params: &ProtocolObject<dyn MTLBuffer>,
    hash_keys: &ProtocolObject<dyn MTLBuffer>,
    hash_radiance: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.world_trace);
    // SAFETY: texture(0) and buffer(0..18) match `rc_world_trace.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(&rc.wrc_probe_atlas), 0);

        enc.setBuffer_offset_atIndex(Some(pipes.world_trace_tex_arg()), 0, 0);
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
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 12);
        enc.setBuffer_offset_atIndex(Some(wrc_params), 0, 13);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_update_queue), 0, 14);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_probe_meta), 0, 15);
        enc.setBuffer_offset_atIndex(Some(hash_keys), 0, 16);
        enc.setBuffer_offset_atIndex(Some(hash_radiance), 0, 17);
        enc.setBuffer_offset_atIndex(Some(&rc.sharc_dir), 0, 18);
    }
    rscene.textures().use_resources(&enc);
    for blas in rscene.tlas().blases() {
        enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
    }
    // SAFETY: `wrc_update_queue[0..3]` holds `[queuedProbes, 1, 1]` written by `rc_world_mark`.
    unsafe {
        enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
            &rc.wrc_update_queue,
            0,
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
    }
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_world_filter(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    wrc_params: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.world_filter);
    // SAFETY: texture(0..1) and buffer(0..3) match `rc_world_filter.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(&rc.wrc_probe_atlas), 0);
        enc.setTexture_atIndex(Some(&rc.wrc_probe_atlas_filtered), 1);

        enc.setBuffer_offset_atIndex(Some(wrc_params), 0, 0);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_clipmap), 0, 1);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_probe_meta), 0, 2);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_update_queue), 0, 3);
    }
    unsafe {
        enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
            &rc.wrc_update_queue,
            0,
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
    }
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_probe_pdf(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cur_motion: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
    wrc_params: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let prev = rc.prev_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.probe_pdf);
    // SAFETY: texture(0..3) and buffer(0..6) match `rc_probe_pdf.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(&rc.tile_adaptive[prev]), 0);
        enc.setTexture_atIndex(Some(&rc.probe_filtered[prev]), 1);
        enc.setTexture_atIndex(Some(&rc.wrc_probe_atlas_filtered), 2);
        enc.setTexture_atIndex(Some(&rc.probe_pdf), 3);

        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 0);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 1);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[prev]), 0, 2);
        enc.setBuffer_offset_atIndex(Some(cur_motion), 0, 3);
        enc.setBuffer_offset_atIndex(Some(wrc_params), 0, 4);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_clipmap), 0, 5);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_probe_meta), 0, 6);
    }
    // SAFETY: `indirect_args` holds `[totalProbes, 1, 1]` written by `rc_probe_place`.
    unsafe {
        enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
            &rc.indirect_args,
            0,
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
    }
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_trace(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &MetalRenderScene,
    cur_guide: &ProtocolObject<dyn MTLTexture>,
    cur_ids: &ProtocolObject<dyn MTLTexture>,
    prev_direct: &ProtocolObject<dyn MTLTexture>,
    prev_ind: &ProtocolObject<dyn MTLTexture>,
    cur_motion: &ProtocolObject<dyn MTLBuffer>,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
    wrc_params: &ProtocolObject<dyn MTLBuffer>,
    hash_keys: &ProtocolObject<dyn MTLBuffer>,
    hash_accum: &ProtocolObject<dyn MTLBuffer>,
    hash_radiance: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.trace);
    // SAFETY: texture(0..6) and buffer(0..23) match `rc_probe_trace.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(&rc.wrc_probe_atlas_filtered), 0);
        enc.setTexture_atIndex(Some(cur_guide), 1);
        enc.setTexture_atIndex(Some(cur_ids), 2);
        enc.setTexture_atIndex(Some(prev_direct), 3);
        enc.setTexture_atIndex(Some(prev_ind), 4);
        enc.setTexture_atIndex(Some(&rc.probe_pdf), 5);
        enc.setTexture_atIndex(Some(&rc.probe_radiance), 6);

        enc.setBuffer_offset_atIndex(Some(pipes.trace_tex_arg()), 0, 0);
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
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 12);
        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 13);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 14);
        enc.setBuffer_offset_atIndex(Some(wrc_params), 0, 15);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_clipmap), 0, 16);
        enc.setBuffer_offset_atIndex(Some(&rc.wrc_probe_meta), 0, 17);
        enc.setBuffer_offset_atIndex(Some(cur_motion), 0, 18);
        enc.setBuffer_offset_atIndex(Some(hash_keys), 0, 19);
        enc.setBuffer_offset_atIndex(Some(hash_accum), 0, 20);
        enc.setBuffer_offset_atIndex(Some(hash_radiance), 0, 21);
        enc.setBuffer_offset_atIndex(Some(&rc.sharc_dir_accum), 0, 22);
        enc.setBuffer_offset_atIndex(Some(&rc.sharc_dir), 0, 23);
    }
    rscene.textures().use_resources(&enc);
    for blas in rscene.tlas().blases() {
        enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
    }
    // SAFETY: `indirect_args` holds `[totalProbes, 1, 1]` written by `rc_probe_place`.
    unsafe {
        enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
            &rc.indirect_args,
            0,
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
    }
    enc.endEncoding();
    Ok(())
}

pub(crate) fn encode_filter(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cur_motion: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let prev = rc.prev_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.filter);
    // SAFETY: bindings match `rc_probe_filter.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(&rc.probe_radiance), 1);
        enc.setTexture_atIndex(Some(&rc.tile_adaptive[prev]), 2);
        enc.setTexture_atIndex(Some(&rc.probe_filtered[prev]), 3);
        enc.setTexture_atIndex(Some(&rc.probe_filtered[cur]), 4);

        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 0);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 1);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[prev]), 0, 2);
        enc.setBuffer_offset_atIndex(Some(cur_motion), 0, 3);
    }
    unsafe {
        enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
            &rc.indirect_args,
            0,
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
    }
    enc.endEncoding();
    Ok(())
}

pub(crate) fn encode_sh(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.sh);
    // SAFETY: bindings match `rc_probe_sh.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(&rc.probe_filtered[cur]), 0);

        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 0);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 1);
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 2);
        enc.setBuffer_offset_atIndex(Some(&rc.probe_sh), 0, 3);
    }
    unsafe {
        enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
            &rc.indirect_args,
            0,
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
    }
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_gather(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &MetalRenderScene,
    cur_guide: &ProtocolObject<dyn MTLTexture>,
    cur_ids: &ProtocolObject<dyn MTLTexture>,
    raw_indirect: &ProtocolObject<dyn MTLTexture>,
    raw_spec: &ProtocolObject<dyn MTLTexture>,
    albedo_depth: &ProtocolObject<dyn MTLBuffer>,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
    hash_keys: &ProtocolObject<dyn MTLBuffer>,
    hash_accum: &ProtocolObject<dyn MTLBuffer>,
    raw_beauty: &ProtocolObject<dyn MTLBuffer>,
    raw_lighting: &ProtocolObject<dyn MTLBuffer>,
    low_w: u32,
    low_h: u32,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.gather);
    // SAFETY: texture(0..6) and buffer(0..10) match `rc_gather.metal` (RayQuery-free).
    unsafe {
        enc.setTexture_atIndex(Some(&rc.tile_adaptive[cur]), 0);
        enc.setTexture_atIndex(Some(&rc.probe_filtered[cur]), 1);
        enc.setTexture_atIndex(Some(cur_guide), 2);
        enc.setTexture_atIndex(Some(cur_ids), 3);
        enc.setTexture_atIndex(Some(raw_indirect), 4);
        enc.setTexture_atIndex(Some(raw_spec), 5);
        enc.setTexture_atIndex(Some(&rc.stylize_guide), 6);

        enc.setBuffer_offset_atIndex(Some(rscene.materials()), 0, 0);
        enc.setBuffer_offset_atIndex(Some(rscene.lights()), 0, 1);
        enc.setBuffer_offset_atIndex(Some(albedo_depth), 0, 2);
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 3);
        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 4);
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 5);
        enc.setBuffer_offset_atIndex(Some(&rc.probe_sh), 0, 6);
        enc.setBuffer_offset_atIndex(Some(hash_keys), 0, 7);
        enc.setBuffer_offset_atIndex(Some(hash_accum), 0, 8);
        enc.setBuffer_offset_atIndex(Some(raw_beauty), 0, 9);
        enc.setBuffer_offset_atIndex(Some(raw_lighting), 0, 10);
        enc.setBuffer_offset_atIndex(Some(&rc.spec_tile_list), 0, 11);
    }
    enc.dispatchThreadgroups_threadsPerThreadgroup(
        MTLSize {
            width: low_w.div_ceil(8) as usize,
            height: low_h.div_ceil(8) as usize,
            depth: 1,
        },
        MTLSize {
            width: 8,
            height: 8,
            depth: 1,
        },
    );
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_gather_spec(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &MetalRenderScene,
    cur_guide: &ProtocolObject<dyn MTLTexture>,
    cur_ids: &ProtocolObject<dyn MTLTexture>,
    raw_indirect: &ProtocolObject<dyn MTLTexture>,
    raw_spec: &ProtocolObject<dyn MTLTexture>,
    albedo_depth: &ProtocolObject<dyn MTLBuffer>,
    gi_params: &ProtocolObject<dyn MTLBuffer>,
    rc_params: &ProtocolObject<dyn MTLBuffer>,
    hash_keys: &ProtocolObject<dyn MTLBuffer>,
    hash_accum: &ProtocolObject<dyn MTLBuffer>,
    hash_radiance: &ProtocolObject<dyn MTLBuffer>,
    raw_beauty: &ProtocolObject<dyn MTLBuffer>,
    raw_lighting: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let enc = pass.compute_encoder()?;
    let pipe = if rscene.info().has_translucent {
        &pipes.gather_spec_trans
    } else {
        &pipes.gather_spec_opaque
    };
    enc.setComputePipelineState(pipe);
    // SAFETY: texture(0..3) and buffer(0..20) match `rc_gather_spec.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(cur_guide), 0);
        enc.setTexture_atIndex(Some(cur_ids), 1);
        enc.setTexture_atIndex(Some(raw_indirect), 2);
        enc.setTexture_atIndex(Some(raw_spec), 3);

        enc.setBuffer_offset_atIndex(Some(pipes.gather_spec_tex_arg()), 0, 0);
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
        enc.setBuffer_offset_atIndex(Some(albedo_depth), 0, 12);
        enc.setBuffer_offset_atIndex(Some(gi_params), 0, 13);
        enc.setBuffer_offset_atIndex(Some(rc_params), 0, 14);
        enc.setBuffer_offset_atIndex(Some(hash_keys), 0, 15);
        enc.setBuffer_offset_atIndex(Some(hash_accum), 0, 16);
        enc.setBuffer_offset_atIndex(Some(hash_radiance), 0, 17);
        enc.setBuffer_offset_atIndex(Some(raw_beauty), 0, 18);
        enc.setBuffer_offset_atIndex(Some(raw_lighting), 0, 19);
        enc.setBuffer_offset_atIndex(Some(&rc.spec_tile_list), 0, 20);
    }
    rscene.textures().use_resources(&enc);
    for blas in rscene.tlas().blases() {
        enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
    }
    // SAFETY: `spec_tile_list[0..3]` holds `[activeSpecTiles, 1, 1]` populated by `rc_gather`.
    unsafe {
        enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
            &rc.spec_tile_list,
            0,
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
    }
    enc.endEncoding();
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_sharc_resolve(
    pass: &PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cparams: &[u32; 8],
    hash_keys: &ProtocolObject<dyn MTLBuffer>,
    hash_accum: &ProtocolObject<dyn MTLBuffer>,
    hash_radiance: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.sharc_resolve);
    // SAFETY: buffer(0..5) match `rc_sharc_resolve.metal`.
    unsafe {
        enc.setBytes_length_atIndex(NonNull::from(cparams).cast(), size_of_val(cparams), 0);
        enc.setBuffer_offset_atIndex(Some(hash_keys), 0, 1);
        enc.setBuffer_offset_atIndex(Some(hash_accum), 0, 2);
        enc.setBuffer_offset_atIndex(Some(hash_radiance), 0, 3);
        enc.setBuffer_offset_atIndex(Some(&rc.sharc_dir_accum), 0, 4);
        enc.setBuffer_offset_atIndex(Some(&rc.sharc_dir), 0, 5);
    }
    enc.dispatchThreadgroups_threadsPerThreadgroup(
        MTLSize {
            width: RC_SHARC_CAPACITY.div_ceil(256),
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
    Ok(())
}
