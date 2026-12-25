//! Aerion RC (A7, ADR-0030): Adaptive Screen Probes + Octahedral Radiance Cache Metal backend.

use std::ptr::NonNull;

use objc2::runtime::ProtocolObject;
use objc2_foundation::NSString;
use objc2_metal::{
    MTLArgumentEncoder, MTLBuffer, MTLCommandEncoder, MTLComputeCommandEncoder,
    MTLComputePipelineState, MTLDevice, MTLFunction, MTLLibrary, MTLPixelFormat,
    MTLResourceOptions, MTLResourceUsage, MTLSize, MTLStorageMode, MTLTexture,
    MTLTextureDescriptor, MTLTextureUsage,
};

use crate::{Error, MetalContext, MetalRenderScene, Obj, PassContext, upload_shared};

const RC_PROBE_PLACE_MSL: &str = include_str!("../shaders/rc_probe_place.metal");
const RC_PROBE_TRACE_MSL: &str = include_str!("../shaders/rc_probe_trace.metal");
const RC_PROBE_FILTER_MSL: &str = include_str!("../shaders/rc_probe_filter.metal");
const RC_PROBE_SH_MSL: &str = include_str!("../shaders/rc_probe_sh.metal");
const RC_GATHER_MSL: &str = include_str!("../shaders/rc_gather.metal");

const RC_OCT_RES: u32 = 8;
const RC_HEADER_WORDS: usize = 8;
const RC_SH_WORDS: usize = 32;

pub(crate) struct RcPipelines {
    place: Obj<dyn MTLComputePipelineState>,
    trace: Obj<dyn MTLComputePipelineState>,
    trace_tex_enc: Obj<dyn MTLArgumentEncoder>,
    filter: Obj<dyn MTLComputePipelineState>,
    sh: Obj<dyn MTLComputePipelineState>,
    gather: Obj<dyn MTLComputePipelineState>,
    gather_tex_enc: Obj<dyn MTLArgumentEncoder>,
    trace_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    gather_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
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

fn compile_compute_with_tex_heap(
    ctx: &MetalContext,
    source: &str,
    entry: &str,
) -> Result<
    (
        Obj<dyn MTLComputePipelineState>,
        Obj<dyn MTLArgumentEncoder>,
    ),
    Error,
> {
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
        let place = compile_compute(ctx, RC_PROBE_PLACE_MSL, "rc_probe_place")?;
        let (trace, trace_tex_enc) =
            compile_compute_with_tex_heap(ctx, RC_PROBE_TRACE_MSL, "rc_probe_trace")?;
        let filter = compile_compute(ctx, RC_PROBE_FILTER_MSL, "rc_probe_filter")?;
        let sh = compile_compute(ctx, RC_PROBE_SH_MSL, "rc_probe_sh")?;
        let (gather, gather_tex_enc) =
            compile_compute_with_tex_heap(ctx, RC_GATHER_MSL, "rc_gather")?;
        Ok(Self {
            place,
            trace,
            trace_tex_enc,
            filter,
            sh,
            gather,
            gather_tex_enc,
            trace_tex_cache: None,
            gather_tex_cache: None,
        })
    }

    pub(crate) fn ensure_tex_args(
        &mut self,
        ctx: &MetalContext,
        rscene: &MetalRenderScene,
    ) -> Result<(), Error> {
        let rev = rscene.textures().rev();
        if self.trace_tex_cache.as_ref().is_none_or(|(r, _)| *r != rev) {
            let arg = rscene
                .textures()
                .encode_argument_buffer(ctx, &self.trace_tex_enc)?;
            self.trace_tex_cache = Some((rev, arg));
        }
        if self
            .gather_tex_cache
            .as_ref()
            .is_none_or(|(r, _)| *r != rev)
        {
            let arg = rscene
                .textures()
                .encode_argument_buffer(ctx, &self.gather_tex_enc)?;
            self.gather_tex_cache = Some((rev, arg));
        }
        Ok(())
    }

    fn trace_tex_arg(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.trace_tex_cache.as_ref().expect("trace tex arg").1
    }

    fn gather_tex_arg(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.gather_tex_cache.as_ref().expect("gather tex arg").1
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
    pub probe_radiance: Obj<dyn MTLTexture>,
    pub probe_filtered: [Obj<dyn MTLTexture>; 2],
    pub probe_sh: Obj<dyn MTLBuffer>,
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
        let probe_radiance = alloc_tex(ctx, MTLPixelFormat::RGBA16Float, atlas_w, atlas_h)?;
        let probe_filtered = [
            alloc_tex(ctx, MTLPixelFormat::RGBA16Float, atlas_w, atlas_h)?,
            alloc_tex(ctx, MTLPixelFormat::RGBA16Float, atlas_w, atlas_h)?,
        ];
        let probe_sh = alloc_private(ctx, sh_bytes)?;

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
            probe_radiance,
            probe_filtered,
            probe_sh,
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
    }

    pub(crate) fn reset_indirect_args(&self) {
        // SAFETY: `indirect_args` is a 16-byte StorageModeShared buffer written before command encoding.
        unsafe {
            let ptr = self.indirect_args.contents().as_ptr().cast::<u32>();
            *ptr.add(0) = self.base_count;
            *ptr.add(1) = 1;
            *ptr.add(2) = 1;
            *ptr.add(3) = 0;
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
        self.slot ^= 1;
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
    hash_keys: &ProtocolObject<dyn MTLBuffer>,
    hash_accum: &ProtocolObject<dyn MTLBuffer>,
    hash_radiance: &ProtocolObject<dyn MTLBuffer>,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.trace);
    // SAFETY: texture(0..4) and buffer(0..18) match `rc_probe_trace.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(cur_guide), 0);
        enc.setTexture_atIndex(Some(cur_ids), 1);
        enc.setTexture_atIndex(Some(prev_direct), 2);
        enc.setTexture_atIndex(Some(prev_ind), 3);
        enc.setTexture_atIndex(Some(&rc.probe_radiance), 4);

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
        enc.setBuffer_offset_atIndex(Some(cur_motion), 0, 15);
        enc.setBuffer_offset_atIndex(Some(hash_keys), 0, 16);
        enc.setBuffer_offset_atIndex(Some(hash_accum), 0, 17);
        enc.setBuffer_offset_atIndex(Some(hash_radiance), 0, 18);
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
    hash_radiance: &ProtocolObject<dyn MTLBuffer>,
    raw_beauty: &ProtocolObject<dyn MTLBuffer>,
    raw_lighting: &ProtocolObject<dyn MTLBuffer>,
    low_w: u32,
    low_h: u32,
) -> Result<(), Error> {
    let cur = rc.cur_slot();
    let enc = pass.compute_encoder()?;
    enc.setComputePipelineState(&pipes.gather);
    // SAFETY: texture and buffer indices match `rc_gather.metal`.
    unsafe {
        enc.setTexture_atIndex(Some(&rc.tile_adaptive[cur]), 0);
        enc.setTexture_atIndex(Some(cur_guide), 2);
        enc.setTexture_atIndex(Some(cur_ids), 3);
        enc.setTexture_atIndex(Some(raw_indirect), 4);
        enc.setTexture_atIndex(Some(raw_spec), 5);

        enc.setBuffer_offset_atIndex(Some(pipes.gather_tex_arg()), 0, 0);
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
        enc.setBuffer_offset_atIndex(Some(&rc.headers[cur]), 0, 15);
        enc.setBuffer_offset_atIndex(Some(&rc.probe_sh), 0, 16);
        enc.setBuffer_offset_atIndex(Some(hash_keys), 0, 17);
        enc.setBuffer_offset_atIndex(Some(hash_accum), 0, 18);
        enc.setBuffer_offset_atIndex(Some(hash_radiance), 0, 19);
        enc.setBuffer_offset_atIndex(Some(raw_beauty), 0, 20);
        enc.setBuffer_offset_atIndex(Some(raw_lighting), 0, 21);
    }
    rscene.textures().use_resources(&enc);
    for blas in rscene.tlas().blases() {
        enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
    }
    let _ = NonNull::<u8>::dangling();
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
