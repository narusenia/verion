//! Wavefront path tracing (REQ-GPU-005): the megakernel's bounce loop split into extend (closest
//! hit), shade, and ultra-lean deferred shadow kernels passing paths through queues in GPU memory.
//! Shade appends live paths to the next depth's queue with an atomic counter (compaction) and
//! queues deferred NEE shadow rays when running without ReSTIR/NRC/SSS/LightingAOVs so `wf_shade`
//! executes with zero `RayQuery` register pressure and maximum SIMD occupancy.

use std::rc::Rc;

use objc2_metal::{
    MTLBuffer, MTLCommandBuffer, MTLCommandEncoder, MTLComputeCommandEncoder, MTLDevice,
    MTLResourceOptions, MTLSize,
};

use verion_gpu::{
    pack::{MAX_DEPTH_CAP, PARAM_WORDS},
    wavefront::{GROUP, SHADOW_ARGS_BYTE_OFFSET, Sizes},
};

use super::{
    Accumulation, CommandBuffer, Encoder, Obj, Pipeline, PipelineSpec, Renderer, pipeline,
    pipeline_spec,
};
use crate::{Error, MetalContext};

const ARGS_MSL: &str = include_str!("../../shaders/wf_args.metal");
const EXTEND_MSL: &str = include_str!("../../shaders/wf_extend.metal");
const SHADE_MSL: &str = include_str!("../../shaders/wf_shade.metal");
const SELECT_MSL: &str = include_str!("../../shaders/wf_select.metal");
const SHADOW_MSL: &str = include_str!("../../shaders/wf_shadow.metal");

pub(super) struct Pipelines {
    args: Pipeline,
    extend: Pipeline,
    shade: Pipeline,
    select: Pipeline,
    shadow: Pipeline,
}

impl Pipelines {
    pub(super) fn new(ctx: &MetalContext, spec: PipelineSpec) -> Result<Self, Error> {
        Ok(Self {
            args: pipeline(ctx, ARGS_MSL, "wf_args")?,
            extend: pipeline_spec(ctx, EXTEND_MSL, "wf_extend", spec)?,
            shade: pipeline_spec(ctx, SHADE_MSL, "wf_shade", spec)?,
            select: pipeline_spec(ctx, SELECT_MSL, "wf_select", spec)?,
            shadow: pipeline_spec(ctx, SHADOW_MSL, "wf_shadow", spec)?,
        })
    }
}

/// GPU-only buffers of one accumulation's wavefront.
pub(super) struct Buffers {
    state: Obj<dyn MTLBuffer>,
    hits: Obj<dyn MTLBuffer>,
    queues: [Obj<dyn MTLBuffer>; 2],
    counts: Obj<dyn MTLBuffer>,
    args: Obj<dyn MTLBuffer>,
    shadows: Obj<dyn MTLBuffer>,
}

impl Buffers {
    pub(super) fn new(ctx: &MetalContext, paths: usize, lighting: bool) -> Result<Self, Error> {
        let sizes = Sizes::new(paths, lighting);
        let private = |bytes: usize| -> Result<Obj<dyn MTLBuffer>, Error> {
            ctx.check_fits(bytes)?;
            ctx.device
                .newBufferWithLength_options(bytes.max(4), MTLResourceOptions::StorageModePrivate)
                .ok_or(Error::Resource("wavefront buffer"))
        };
        Ok(Self {
            state: private(sizes.state)?,
            hits: private(sizes.hits)?,
            queues: [private(sizes.queue)?, private(sizes.queue)?],
            counts: private(sizes.counts)?,
            args: private(sizes.args)?,
            shadows: private(sizes.shadows)?,
        })
    }

    /// Bytes of GPU memory, for the metrics.
    pub(super) fn bytes(&self) -> usize {
        [
            &self.state,
            &self.hits,
            &self.queues[0],
            &self.queues[1],
            &self.counts,
            &self.args,
            &self.shadows,
        ]
        .iter()
        .map(|b| b.length())
        .sum()
    }
}

impl Renderer {
    /// Runs `samples` wavefront samples into `acc` and waits for the GPU. `params` is the
    /// megakernel's parameter block; words 6, 30 and 31 are filled here. With stage timing on,
    /// every dispatch gets its own command buffer, so their GPU times split extend+shadow from shade.
    pub(super) fn run_wavefront(
        &self,
        acc: &mut Accumulation,
        params: &mut [u32; PARAM_WORDS],
        samples: u32,
    ) -> Result<(), Error> {
        let restir = self.restir.is_some();
        let nrc = self.nrc.is_some();
        let sss = self.has_sss;
        let lighting = acc.lighting.is_some();
        let deferred_shadow = !restir
            && !nrc
            && !sss
            && !lighting
            && !self.info.has_shadow_catcher
            && self.info.volume_count == 0;
        let spec = PipelineSpec {
            restir,
            nrc,
            sss,
            lighting,
            transmission: self.info.has_transmission,
            layered: self.info.has_layered,
            alpha: self.info.has_translucent,
            deferred_shadow,
            volumes: self.info.volume_count > 0,
            shader_graph: self.info.shader_graph_count > 0,
        };
        let key = spec.key();
        let p = {
            let mut map = self.wavefront.borrow_mut();
            if let Some(existing) = map.get(&key) {
                Rc::clone(existing)
            } else {
                let built = Rc::new(Pipelines::new(&self.ctx, spec)?);
                map.insert(key, Rc::clone(&built));
                built
            }
        };
        let timed = self.stage_timing;
        let (w, h) = (acc.width as usize, acc.height as usize);
        params[31] = (w * h) as u32;
        // (stage, command buffer) in submission order; stage 0 is extend+shadow (with args), 1 shade.
        let mut done: Vec<(usize, CommandBuffer)> = Vec::new();
        let (mut cb, mut enc) = self.open_encoder(acc, &p.shade)?;
        let mut stage_of_cb = 0;
        let b = acc
            .wavefront
            .as_ref()
            .ok_or(Error::Resource("wavefront buffers"))?;
        let max_depth = self.path_config.max_depth.clamp(1, MAX_DEPTH_CAP) as usize;
        for k in 0..samples {
            params[6] = acc.samples + k;
            for d in 0..max_depth {
                params[30] = d as u32;
                let select = (d == 0 && params[32] != 0).then_some((0usize, 0usize, &p.select));
                let shadow_stages: &[(usize, usize, &Pipeline)] = if deferred_shadow {
                    &[(0, 4, &p.args), (0, 5, &p.shadow)]
                } else {
                    &[]
                };
                // kind: 0 select, 1 args, 2 extend, 3 shade, 4 shadow_args, 5 shadow
                let core = [
                    (0usize, 1usize, &p.args),
                    (0, 2, &p.extend),
                    (1, 3, &p.shade),
                ];
                let stages = select
                    .into_iter()
                    .chain(core)
                    .chain(shadow_stages.iter().copied());
                for (n, (stage, kind, pipe)) in stages.enumerate() {
                    if timed && !(k == 0 && d == 0 && n == 0) {
                        enc.endEncoding();
                        cb.commit();
                        done.push((stage_of_cb, cb));
                        (cb, enc) = self.open_encoder(acc, &p.shade)?;
                    }
                    stage_of_cb = stage;
                    params[30] = if kind == 4 {
                        0x8000_0000 | (d as u32)
                    } else {
                        d as u32
                    };
                    bind(
                        &enc,
                        b,
                        acc.guide_grid.as_deref().unwrap_or(&self.no_lighting),
                        &self.scene_ext,
                        params,
                        d,
                    );
                    enc.setComputePipelineState(&pipe.state);
                    match kind {
                        0 => {
                            // The depth-0 queue is what wf_select writes.
                            // SAFETY: binding 23 is `queueOut` in wf_state.slang.
                            unsafe { enc.setBuffer_offset_atIndex(Some(&b.queues[0]), 0, 23) };
                            enc.dispatchThreads_threadsPerThreadgroup(
                                MTLSize {
                                    width: w,
                                    height: h,
                                    depth: 1,
                                },
                                MTLSize {
                                    width: 8,
                                    height: 8,
                                    depth: 1,
                                },
                            );
                        }
                        1 | 4 => {
                            enc.dispatchThreads_threadsPerThreadgroup(size(1), size(1));
                        }
                        5 => {
                            // SAFETY: `args` holds shadow dispatch args at `SHADOW_ARGS_BYTE_OFFSET`.
                            unsafe {
                                enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
                                    &b.args,
                                    SHADOW_ARGS_BYTE_OFFSET,
                                    size(GROUP as usize),
                                );
                            }
                        }
                        _ => {
                            // SAFETY: `args` holds 3 words per depth, written by the args dispatch above.
                            unsafe {
                                enc.dispatchThreadgroupsWithIndirectBuffer_indirectBufferOffset_threadsPerThreadgroup(
                                    &b.args,
                                    12 * d,
                                    size(GROUP as usize),
                                );
                            }
                        }
                    }
                }
            }
        }
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();
        done.push((stage_of_cb, cb));
        for (stage, cb) in &done {
            let t = cb.GPUEndTime() - cb.GPUStartTime();
            acc.gpu_seconds += t;
            if timed {
                acc.stage_seconds.get_or_insert([0.0; 2])[*stage] += t;
            }
        }
        Ok(())
    }
}

fn size(n: usize) -> MTLSize {
    MTLSize {
        width: n,
        height: 1,
        depth: 1,
    }
}

/// Binds the wavefront buffers (`shaders/include/wf_state.slang`, 20..26), `guideGrid` (27),
/// `sceneExt` (28), the queues of depth `d`, and the parameter block (`[[buffer(7)]]`).
fn bind(
    enc: &Encoder,
    b: &Buffers,
    guide_grid: &objc2::runtime::ProtocolObject<dyn MTLBuffer>,
    scene_ext: &objc2::runtime::ProtocolObject<dyn MTLBuffer>,
    params: &[u32; PARAM_WORDS],
    d: usize,
) {
    // SAFETY: the indices match the slang declarations; `params` outlives the call and Metal copies it.
    unsafe {
        enc.setBuffer_offset_atIndex(Some(&b.state), 0, 20);
        enc.setBuffer_offset_atIndex(Some(&b.hits), 0, 21);
        enc.setBuffer_offset_atIndex(Some(&b.queues[d % 2]), 0, 22);
        enc.setBuffer_offset_atIndex(Some(&b.queues[(d + 1) % 2]), 0, 23);
        enc.setBuffer_offset_atIndex(Some(&b.counts), 0, 24);
        enc.setBuffer_offset_atIndex(Some(&b.args), 0, 25);
        enc.setBuffer_offset_atIndex(Some(&b.shadows), 0, 26);
        enc.setBuffer_offset_atIndex(Some(guide_grid), 0, 27);
        enc.setBuffer_offset_atIndex(Some(scene_ext), 0, 28);
        enc.setBytes_length_atIndex(
            std::ptr::NonNull::from(params).cast(),
            size_of_val(params),
            7,
        );
    }
}
