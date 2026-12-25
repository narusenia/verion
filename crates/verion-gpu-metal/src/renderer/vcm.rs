//! Verion RT (M9, ADR-0031): Metal host driver for Vertex Connection and Merging (VCM).
//! Orchestrates per-iteration:
//!   1. `vcm_light_trace`  — Light subpaths, vertex pool, cell counts, t=1 camera splats
//!   2. `vcm_grid_prefix`  — 2-level Blelloch exclusive prefix sum over 262,144 hash cells
//!   3. `vcm_grid_scatter` — Overflow-free counting-sort scatter into `vcmGridSorted`
//!   4. `vcm_camera_trace` — Camera subpaths, NEE, Direct Hits, BDPT VC, Dual-APPM VM
//!   5. `vcm_resolve`      — Normalize & add t=1 light image into `accum`, reset counters
//!   6. `vcm_grid_prefix` (mode 3) — Clear hash cell counts & finalize online guiding histogram

use std::{ffi::c_void, ptr::NonNull, rc::Rc};

use objc2_metal::{
    MTLBuffer, MTLCommandBuffer, MTLCommandEncoder, MTLComputeCommandEncoder, MTLDevice,
    MTLResourceOptions, MTLSize,
};

use verion_gpu::{
    pack::{MAX_DEPTH_CAP, PARAM_WORDS},
    vcm::{self, Sizes, VCM_GRID_BLOCKS, VcmConfig},
};

use super::{Accumulation, Obj, Pipeline, PipelineSpec, Renderer, pipeline, pipeline_spec};
use crate::{Error, MetalContext};

const LIGHT_TRACE_MSL: &str = include_str!("../../shaders/vcm_light_trace.metal");
const GRID_PREFIX_MSL: &str = include_str!("../../shaders/vcm_grid_prefix.metal");
const GRID_SCATTER_MSL: &str = include_str!("../../shaders/vcm_grid_scatter.metal");
const CAMERA_TRACE_MSL: &str = include_str!("../../shaders/vcm_camera_trace.metal");
const RESOLVE_MSL: &str = include_str!("../../shaders/vcm_resolve.metal");

pub(super) struct Pipelines {
    light_trace: Pipeline,
    grid_prefix: Pipeline,
    grid_scatter: Pipeline,
    camera_trace: Pipeline,
    resolve: Pipeline,
}

impl Pipelines {
    pub(super) fn new(ctx: &MetalContext, spec: PipelineSpec) -> Result<Self, Error> {
        Ok(Self {
            light_trace: pipeline_spec(ctx, LIGHT_TRACE_MSL, "vcm_light_trace", spec)?,
            grid_prefix: pipeline(ctx, GRID_PREFIX_MSL, "vcm_grid_prefix")?,
            grid_scatter: pipeline(ctx, GRID_SCATTER_MSL, "vcm_grid_scatter")?,
            camera_trace: pipeline_spec(ctx, CAMERA_TRACE_MSL, "vcm_camera_trace", spec)?,
            resolve: pipeline(ctx, RESOLVE_MSL, "vcm_resolve")?,
        })
    }
}

/// Per-accumulation GPU buffers for VCM (vertex pool, light path ranges, atomic light image,
/// counters, counting-sort spatial hash grid, and double-buffered online guiding histogram).
pub(super) struct Buffers {
    pub(super) sizes: Sizes,
    light_verts: Obj<dyn MTLBuffer>,
    light_paths: Obj<dyn MTLBuffer>,
    light_image: Obj<dyn MTLBuffer>,
    counters: Obj<dyn MTLBuffer>,
    grid_counts: Obj<dyn MTLBuffer>,
    grid_sorted: Obj<dyn MTLBuffer>,
    guide_hist: Obj<dyn MTLBuffer>,
}

impl Buffers {
    pub(super) fn new(
        ctx: &MetalContext,
        width: u32,
        height: u32,
        config: VcmConfig,
        max_depth: u32,
    ) -> Result<Self, Error> {
        let sizes = Sizes::new(width, height, config, max_depth);
        let alloc = |bytes: usize| -> Result<Obj<dyn MTLBuffer>, Error> {
            ctx.check_fits(bytes)?;
            ctx.device
                .newBufferWithLength_options(bytes.max(4), MTLResourceOptions::StorageModeShared)
                .ok_or(Error::Resource("vcm buffer"))
        };
        // Metal zero-fills newly allocated buffers, so `light_image`, `counters`, `grid_counts`,
        // and `guide_hist` start cleanly at zero on iteration 0.
        Ok(Self {
            sizes,
            light_verts: alloc(sizes.light_verts_bytes)?,
            light_paths: alloc(sizes.light_paths_bytes)?,
            light_image: alloc(sizes.light_image_bytes)?,
            counters: alloc(sizes.counters_bytes)?,
            grid_counts: alloc(sizes.grid_counts_bytes)?,
            grid_sorted: alloc(sizes.grid_sorted_bytes)?,
            guide_hist: alloc(sizes.guide_hist_bytes)?,
        })
    }
}

impl Renderer {
    /// Runs `samples` VCM iterations into `acc` and waits for the GPU.
    pub(super) fn run_vcm(
        &self,
        acc: &mut Accumulation,
        params: &mut [u32; PARAM_WORDS],
        samples: u32,
    ) -> Result<(), Error> {
        let spec = PipelineSpec {
            sss: self.has_sss,
            lighting: acc.lighting.is_some(),
            transmission: self.info.has_transmission,
            layered: self.info.has_layered,
            alpha: self.info.has_translucent,
            ..PipelineSpec::default()
        };
        let key = spec.key();
        let pipes = {
            let mut map = self.vcm_pipes.borrow_mut();
            if let Some(existing) = map.get(&key) {
                Rc::clone(existing)
            } else {
                let built = Rc::new(Pipelines::new(&self.ctx, spec)?);
                map.insert(key, Rc::clone(&built));
                built
            }
        };

        let max_depth = self.path_config.max_depth.clamp(1, MAX_DEPTH_CAP);
        if acc.vcm.is_none() {
            acc.vcm = Some(Buffers::new(
                &self.ctx,
                acc.width,
                acc.height,
                self.vcm_config,
                max_depth,
            )?);
        }
        let b = acc.vcm.as_ref().ok_or(Error::Resource("vcm buffers"))?;
        let (w, h) = (acc.width as usize, acc.height as usize);
        let light_paths = b.sizes.light_paths_count as usize;
        let max_light_verts = b.sizes.max_light_verts as usize;
        let vm_active = self.vcm_config.enable_vm;
        let guide_active = self.vcm_config.enable_guiding;

        let (cb, enc) = self.open_encoder(acc, &pipes.light_trace)?;
        for k in 0..samples {
            let iter = acc.samples + k;
            params[6] = iter;
            let mut vp = vcm::vcm_params(
                &self.vcm_scene,
                &self.view,
                acc.width,
                acc.height,
                self.region,
                self.vcm_config,
                b.sizes,
                iter,
                vm_active,
            );

            // Stage 1: Light subpath tracing + vertex pool + hash cell counting + t=1 splats.
            enc.setComputePipelineState(&pipes.light_trace.state);
            self.bind_tex_heap(&enc, &pipes.light_trace)?;
            // SAFETY: bindings match `shaders/include/vcm_core.slang` (0..19 set by open_encoder,
            // 7 = params, 20..28 = VCM buffers). Metal copies `setBytes` inline.
            unsafe {
                enc.setBytes_length_atIndex(
                    NonNull::from(&*params).cast::<c_void>(),
                    size_of_val(params),
                    7,
                );
                enc.setBytes_length_atIndex(
                    NonNull::from(&vp).cast::<c_void>(),
                    size_of_val(&vp),
                    20,
                );
                enc.setBuffer_offset_atIndex(Some(&b.light_verts), 0, 21);
                enc.setBuffer_offset_atIndex(Some(&b.light_paths), 0, 22);
                enc.setBuffer_offset_atIndex(Some(&b.light_image), 0, 23);
                enc.setBuffer_offset_atIndex(Some(&b.counters), 0, 24);
                enc.setBuffer_offset_atIndex(Some(&self.vcm_weights), 0, 25);
                enc.setBuffer_offset_atIndex(Some(&b.grid_counts), 0, 26);
                enc.setBuffer_offset_atIndex(Some(&b.grid_sorted), 0, 27);
                enc.setBuffer_offset_atIndex(Some(&b.guide_hist), 0, 28);
            }
            enc.dispatchThreads_threadsPerThreadgroup(
                MTLSize {
                    width: light_paths,
                    height: 1,
                    depth: 1,
                },
                MTLSize {
                    width: 64,
                    height: 1,
                    depth: 1,
                },
            );

            // Stage 2: Overflow-Free GPU Counting-Sort Spatial Hash Grid (2-level Blelloch scan + scatter).
            if vm_active {
                enc.setComputePipelineState(&pipes.grid_prefix.state);
                // SAFETY: bindings 0..2 match `shaders/vcm_grid_prefix.slang`.
                unsafe {
                    enc.setBuffer_offset_atIndex(Some(&b.grid_counts), 0, 1);
                    enc.setBuffer_offset_atIndex(Some(&b.guide_hist), 0, 2);
                }
                for &(mode, groups) in &[
                    (0u32, VCM_GRID_BLOCKS),
                    (1u32, 1usize),
                    (2u32, VCM_GRID_BLOCKS),
                ] {
                    vp[27] = mode;
                    // SAFETY: `vp` outlives call; Metal copies inline.
                    unsafe {
                        enc.setBytes_length_atIndex(
                            NonNull::from(&vp).cast::<c_void>(),
                            size_of_val(&vp),
                            0,
                        );
                    }
                    enc.dispatchThreadgroups_threadsPerThreadgroup(
                        MTLSize {
                            width: groups,
                            height: 1,
                            depth: 1,
                        },
                        MTLSize {
                            width: 256,
                            height: 1,
                            depth: 1,
                        },
                    );
                }

                // Scatter all light vertices into `vcmGridSorted`.
                enc.setComputePipelineState(&pipes.grid_scatter.state);
                // SAFETY: bindings 0..4 match `shaders/vcm_grid_scatter.slang`.
                unsafe {
                    enc.setBytes_length_atIndex(
                        NonNull::from(&vp).cast::<c_void>(),
                        size_of_val(&vp),
                        0,
                    );
                    enc.setBuffer_offset_atIndex(Some(&b.light_verts), 0, 1);
                    enc.setBuffer_offset_atIndex(Some(&b.counters), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(&b.grid_counts), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(&b.grid_sorted), 0, 4);
                }
                enc.dispatchThreads_threadsPerThreadgroup(
                    MTLSize {
                        width: max_light_verts,
                        height: 1,
                        depth: 1,
                    },
                    MTLSize {
                        width: 64,
                        height: 1,
                        depth: 1,
                    },
                );

                // Restore scene bindings 1..4 overwritten by grid passes before camera trace.
                // SAFETY: matches `open_encoder` bindings 1..5.
                unsafe {
                    enc.setAccelerationStructure_atBufferIndex(Some(self.tlas.raw()), 1);
                    enc.setBuffer_offset_atIndex(Some(&self.positions), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(&self.indices), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 4);
                    enc.setBuffer_offset_atIndex(Some(&self.materials), 0, 5);
                }
            }

            // Stage 3: Camera subpath tracing + NEE + direct hits + BDPT VC + Dual-APPM VM.
            enc.setComputePipelineState(&pipes.camera_trace.state);
            self.bind_tex_heap(&enc, &pipes.camera_trace)?;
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

            // Stage 4: Resolve t=1 light image into accum and reset atomic counters/splats.
            enc.setComputePipelineState(&pipes.resolve.state);
            // SAFETY: bindings 0..4 match `shaders/vcm_resolve.slang`.
            unsafe {
                enc.setBytes_length_atIndex(
                    NonNull::from(&vp).cast::<c_void>(),
                    size_of_val(&vp),
                    0,
                );
                enc.setBytes_length_atIndex(
                    NonNull::from(&*params).cast::<c_void>(),
                    size_of_val(params),
                    1,
                );
                enc.setBuffer_offset_atIndex(Some(&b.light_image), 0, 2);
                enc.setBuffer_offset_atIndex(Some(&acc.buffer), 0, 3);
                enc.setBuffer_offset_atIndex(Some(&b.counters), 0, 4);
                enc.setBuffer_offset_atIndex(
                    Some(acc.lighting.as_ref().unwrap_or(&self.no_lighting)),
                    0,
                    5,
                );
            }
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

            // Stage 5: Clear grid cell counts and finalize double-buffered online guiding histogram.
            if vm_active || guide_active {
                vp[27] = 3u32;
                enc.setComputePipelineState(&pipes.grid_prefix.state);
                // SAFETY: bindings 0..2 match `shaders/vcm_grid_prefix.slang`.
                unsafe {
                    enc.setBytes_length_atIndex(
                        NonNull::from(&vp).cast::<c_void>(),
                        size_of_val(&vp),
                        0,
                    );
                    enc.setBuffer_offset_atIndex(Some(&b.grid_counts), 0, 1);
                    enc.setBuffer_offset_atIndex(Some(&b.guide_hist), 0, 2);
                }
                enc.dispatchThreadgroups_threadsPerThreadgroup(
                    MTLSize {
                        width: VCM_GRID_BLOCKS,
                        height: 1,
                        depth: 1,
                    },
                    MTLSize {
                        width: 256,
                        height: 1,
                        depth: 1,
                    },
                );
            }

            // Re-bind scene buffers 1..4 for the next iteration (overwritten by resolve/prefix).
            if k + 1 < samples {
                // SAFETY: matches `open_encoder` bindings 1..5.
                unsafe {
                    enc.setAccelerationStructure_atBufferIndex(Some(self.tlas.raw()), 1);
                    enc.setBuffer_offset_atIndex(Some(&self.positions), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(&self.indices), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 4);
                    enc.setBuffer_offset_atIndex(Some(&self.materials), 0, 5);
                }
            }
        }
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();
        acc.gpu_seconds += cb.GPUEndTime() - cb.GPUStartTime();
        Ok(())
    }
}
