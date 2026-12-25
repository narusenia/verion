//! Verion RT (M9, ADR-0031): Vulkan backend for Vertex Connection and Merging (VCM).
//! Runs the exact same Slang-compiled SPIR-V 1.5 compute kernels as `verion-gpu-metal`:
//!   1. `vcm_light_trace`  — Light subpaths, vertex pool, cell counts, t=1 camera splats
//!   2. `vcm_grid_prefix`  — 2-level Blelloch exclusive prefix sum over 262,144 hash cells
//!   3. `vcm_grid_scatter` — Overflow-free counting-sort scatter into `vcmGridSorted`
//!   4. `vcm_camera_trace` — Camera subpaths, NEE, Direct Hits, BDPT VC, Dual-APPM VM, UPBP volumes
//!   5. `vcm_resolve`      — Normalize & add t=1 light image into `accum` (+ `lighting`), reset counters
//!   6. `vcm_grid_prefix` (mode 3) — Clear hash cell counts & finalize online guiding histogram

use std::time::Instant;

use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu::{
    pack::{MAX_DEPTH_CAP, PARAM_WORDS},
    vcm::{self, Sizes, VCM_GRID_BLOCKS, VCM_PARAM_WORDS, VcmConfig},
};

use super::{Accumulation, Renderer, STORAGE, align_up, groups};
use crate::{
    Error, VulkanContext,
    buffer::{Buffer, bytes_of},
    pipeline::{Descriptors, PARAMS_BINDING, Pipeline, Res},
    shaders::spirv,
};

/// In SPIR-V set 0 (`texHeap` lives in set 1), VCM buffers start at binding 19 (`vcmParams`).
const VCM_PARAMS_BINDING: u32 = 19;

pub(super) struct Pipelines {
    light_trace: Pipeline,
    grid_prefix: Pipeline,
    grid_scatter: Pipeline,
    camera_trace: Pipeline,
    resolve: Pipeline,
}

impl Pipelines {
    pub(super) fn new(ctx: &VulkanContext, sss: bool, lighting: bool) -> Result<Self, Error> {
        Ok(Self {
            light_trace: Pipeline::new_with_dynamic(
                ctx,
                "vcm_light_trace",
                spirv("vcm_light_trace"),
                &[PARAMS_BINDING, VCM_PARAMS_BINDING],
                false,
                sss,
                lighting,
            )?,
            grid_prefix: Pipeline::new_with_dynamic(
                ctx,
                "vcm_grid_prefix",
                spirv("vcm_grid_prefix"),
                &[0],
                false,
                false,
                false,
            )?,
            grid_scatter: Pipeline::new_with_dynamic(
                ctx,
                "vcm_grid_scatter",
                spirv("vcm_grid_scatter"),
                &[0],
                false,
                false,
                false,
            )?,
            camera_trace: Pipeline::new_with_dynamic(
                ctx,
                "vcm_camera_trace",
                spirv("vcm_camera_trace"),
                &[PARAMS_BINDING, VCM_PARAMS_BINDING],
                false,
                sss,
                lighting,
            )?,
            resolve: Pipeline::new_with_dynamic(
                ctx,
                "vcm_resolve",
                spirv("vcm_resolve"),
                &[0, 1],
                false,
                false,
                false,
            )?,
        })
    }
}

/// Per-accumulation GPU buffers for VCM on Vulkan (zero-initialized on creation).
pub(super) struct Buffers {
    pub(super) sizes: Sizes,
    light_verts: Buffer,
    light_paths: Buffer,
    light_image: Buffer,
    counters: Buffer,
    grid_counts: Buffer,
    grid_sorted: Buffer,
    guide_hist: Buffer,
}

impl Buffers {
    pub(super) fn new(
        ctx: &VulkanContext,
        width: u32,
        height: u32,
        config: VcmConfig,
        max_depth: u32,
    ) -> Result<Self, Error> {
        let sizes = Sizes::new(width, height, config, max_depth);
        let zeroed =
            |bytes: usize, name: &'static str| ctx.zeroed(bytes.max(4) as u64, STORAGE, name);
        Ok(Self {
            sizes,
            light_verts: zeroed(sizes.light_verts_bytes, "vcm light verts")?,
            light_paths: zeroed(sizes.light_paths_bytes, "vcm light paths")?,
            light_image: zeroed(sizes.light_image_bytes, "vcm light image")?,
            counters: zeroed(sizes.counters_bytes, "vcm counters")?,
            grid_counts: zeroed(sizes.grid_counts_bytes, "vcm grid counts")?,
            grid_sorted: zeroed(sizes.grid_sorted_bytes, "vcm grid sorted")?,
            guide_hist: zeroed(sizes.guide_hist_bytes, "vcm guide hist")?,
        })
    }
}

impl Renderer {
    /// Runs `samples` VCM iterations in a single Vulkan command-buffer submission and waits.
    pub(super) fn run_vcm(
        &self,
        acc: &mut Accumulation,
        base: &[u32; PARAM_WORDS],
        samples: u32,
    ) -> Result<(), Error> {
        if samples == 0 {
            return Ok(());
        }
        let sss = self.has_sss;
        let lighting = acc.lighting.is_some();
        let variant = usize::from(sss) | (usize::from(lighting) << 1);
        let pipes = self.vcm_pipes[variant]
            .get_or_init(|| Pipelines::new(&self.ctx, sss, lighting))
            .as_ref()
            .map_err(Clone::clone)?;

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
        let vm_active = self.vcm_config.enable_vm;
        let guide_active = self.vcm_config.enable_guiding;

        // Allocate dynamic parameter slices for all `samples` iterations:
        // - `params_buf`: 1 slice per iteration (`PARAM_WORDS` u32)
        // - `vcm_params_buf`: 4 mode slices per iteration (`mode = 0, 1, 2, 3`, `VCM_PARAM_WORDS` u32)
        let align = self.ctx.0.info.storage_alignment;
        let p_stride = align_up((PARAM_WORDS * 4) as u64, align);
        let vp_stride = align_up((VCM_PARAM_WORDS * 4) as u64, align);

        let mut params_buf = Buffer::new(
            &self.ctx,
            p_stride * samples as u64,
            STORAGE,
            MemoryLocation::CpuToGpu,
            "vcm params",
        )?;
        let mut vcm_params_buf = Buffer::new(
            &self.ctx,
            vp_stride * (samples as u64 * 4),
            STORAGE,
            MemoryLocation::CpuToGpu,
            "vcm iter params",
        )?;

        for k in 0..samples {
            let iter = acc.samples + k;
            let mut pb = *base;
            pb[6] = iter;
            let p_at = k as usize * p_stride as usize;
            params_buf.mapped()[p_at..p_at + PARAM_WORDS * 4].copy_from_slice(bytes_of(&pb));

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
            for mode in 0..4u32 {
                vp[27] = mode;
                let vp_at = (k as usize * 4 + mode as usize) * vp_stride as usize;
                vcm_params_buf.mapped()[vp_at..vp_at + VCM_PARAM_WORDS * 4]
                    .copy_from_slice(bytes_of(&vp));
            }
        }

        let desc = Descriptors::new(&self.ctx, 8)?;
        let mut full_res = self.path_resources(acc, &params_buf);
        full_res.extend_from_slice(&[
            (
                19,
                Res::Slice(&vcm_params_buf, (VCM_PARAM_WORDS * 4) as u64),
            ),
            (20, Res::Buffer(&b.light_verts)),
            (21, Res::Buffer(&b.light_paths)),
            (22, Res::Buffer(&b.light_image)),
            (23, Res::Buffer(&b.counters)),
            (24, Res::Buffer(&self.vcm_weights)),
            (25, Res::Buffer(&b.grid_counts)),
            (26, Res::Buffer(&b.grid_sorted)),
            (27, Res::Buffer(&b.guide_hist)),
        ]);

        let light_set = desc.set(&pipes.light_trace, &full_res)?;
        let camera_set = desc.set(&pipes.camera_trace, &full_res)?;
        let prefix_set = desc.set(
            &pipes.grid_prefix,
            &[
                (0, Res::Slice(&vcm_params_buf, (VCM_PARAM_WORDS * 4) as u64)),
                (1, Res::Buffer(&b.grid_counts)),
                (2, Res::Buffer(&b.guide_hist)),
            ],
        )?;
        let scatter_set = desc.set(
            &pipes.grid_scatter,
            &[
                (0, Res::Slice(&vcm_params_buf, (VCM_PARAM_WORDS * 4) as u64)),
                (1, Res::Buffer(&b.light_verts)),
                (2, Res::Buffer(&b.counters)),
                (3, Res::Buffer(&b.grid_counts)),
                (4, Res::Buffer(&b.grid_sorted)),
            ],
        )?;
        let lighting_buf = acc.lighting.as_ref().unwrap_or(&self.dummy);
        let resolve_set = desc.set(
            &pipes.resolve,
            &[
                (0, Res::Slice(&vcm_params_buf, (VCM_PARAM_WORDS * 4) as u64)),
                (1, Res::Slice(&params_buf, (PARAM_WORDS * 4) as u64)),
                (2, Res::Buffer(&b.light_image)),
                (3, Res::Buffer(&acc.buffer)),
                (4, Res::Buffer(&b.counters)),
                (5, Res::Buffer(lighting_buf)),
            ],
        )?;

        let (w, h) = (acc.width, acc.height);
        let light_groups = groups(b.sizes.light_paths_count, 64);
        let scatter_groups = groups(b.sizes.max_light_verts, 64);
        let wall = Instant::now();

        let barrier = |d: &ash::Device, cmd: vk::CommandBuffer| unsafe {
            d.cmd_pipeline_barrier(
                cmd,
                vk::PipelineStageFlags::COMPUTE_SHADER,
                vk::PipelineStageFlags::COMPUTE_SHADER | vk::PipelineStageFlags::TRANSFER,
                vk::DependencyFlags::empty(),
                &[vk::MemoryBarrier::default()
                    .src_access_mask(vk::AccessFlags::SHADER_WRITE)
                    .dst_access_mask(
                        vk::AccessFlags::SHADER_READ
                            | vk::AccessFlags::SHADER_WRITE
                            | vk::AccessFlags::TRANSFER_READ,
                    )],
                &[],
                &[],
            );
        };

        self.ctx.submit(|d, cmd| {
            // SAFETY: all pipelines, descriptor sets, and buffers outlive the waited submission.
            unsafe {
                for k in 0..samples {
                    let p_off = (k as u64 * p_stride) as u32;
                    let vp_off = |mode: u32| ((k as u64 * 4 + mode as u64) * vp_stride) as u32;

                    // 1) vcm_light_trace
                    d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipes.light_trace.raw);
                    if pipes.light_trace.has_set1 {
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.light_trace.layout,
                            0,
                            &[light_set, self.textures.set],
                            &[p_off, vp_off(0)],
                        );
                    } else {
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.light_trace.layout,
                            0,
                            &[light_set],
                            &[p_off, vp_off(0)],
                        );
                    }
                    d.cmd_dispatch(cmd, light_groups, 1, 1);
                    barrier(d, cmd);

                    // 2) Counting-Sort Spatial Hash Grid (2-level Blelloch scan + scatter)
                    if vm_active {
                        d.cmd_bind_pipeline(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.grid_prefix.raw,
                        );
                        for &(mode, grps) in &[
                            (0u32, VCM_GRID_BLOCKS as u32),
                            (1u32, 1u32),
                            (2u32, VCM_GRID_BLOCKS as u32),
                        ] {
                            d.cmd_bind_descriptor_sets(
                                cmd,
                                vk::PipelineBindPoint::COMPUTE,
                                pipes.grid_prefix.layout,
                                0,
                                &[prefix_set],
                                &[vp_off(mode)],
                            );
                            d.cmd_dispatch(cmd, grps, 1, 1);
                            barrier(d, cmd);
                        }

                        d.cmd_bind_pipeline(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.grid_scatter.raw,
                        );
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.grid_scatter.layout,
                            0,
                            &[scatter_set],
                            &[vp_off(0)],
                        );
                        d.cmd_dispatch(cmd, scatter_groups, 1, 1);
                        barrier(d, cmd);
                    }

                    // 3) vcm_camera_trace
                    d.cmd_bind_pipeline(
                        cmd,
                        vk::PipelineBindPoint::COMPUTE,
                        pipes.camera_trace.raw,
                    );
                    if pipes.camera_trace.has_set1 {
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.camera_trace.layout,
                            0,
                            &[camera_set, self.textures.set],
                            &[p_off, vp_off(0)],
                        );
                    } else {
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.camera_trace.layout,
                            0,
                            &[camera_set],
                            &[p_off, vp_off(0)],
                        );
                    }
                    d.cmd_dispatch(cmd, groups(w, 8), groups(h, 8), 1);
                    barrier(d, cmd);

                    // 4) vcm_resolve
                    d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipes.resolve.raw);
                    d.cmd_bind_descriptor_sets(
                        cmd,
                        vk::PipelineBindPoint::COMPUTE,
                        pipes.resolve.layout,
                        0,
                        &[resolve_set],
                        &[vp_off(0), p_off],
                    );
                    d.cmd_dispatch(cmd, groups(w, 8), groups(h, 8), 1);
                    barrier(d, cmd);

                    // 5) Clear hash counts + finalize online guiding histogram
                    if vm_active || guide_active {
                        d.cmd_bind_pipeline(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.grid_prefix.raw,
                        );
                        d.cmd_bind_descriptor_sets(
                            cmd,
                            vk::PipelineBindPoint::COMPUTE,
                            pipes.grid_prefix.layout,
                            0,
                            &[prefix_set],
                            &[vp_off(3)],
                        );
                        d.cmd_dispatch(cmd, VCM_GRID_BLOCKS as u32, 1, 1);
                        barrier(d, cmd);
                    }
                }
            }
        })?;
        acc.gpu_seconds += wall.elapsed().as_secs_f64();
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use crate::{reflect, shaders::spirv};

    #[test]
    fn vcm_spirv_bindings_match_vulkan_descriptor_wiring() {
        // Verify every VCM SPIR-V shader reflects cleanly and every declared set-0 binding is
        // present in the exact resource table wired by `Renderer::run_vcm`.
        let check = |name: &str, allowed_set0: &[u32]| {
            let bs = reflect::bindings(spirv(name)).expect(name);
            for b in bs.iter().filter(|b| b.set == 0) {
                assert!(
                    allowed_set0.contains(&b.binding),
                    "{name}: unexpected set 0 binding {} (allowed: {allowed_set0:?})",
                    b.binding
                );
            }
        };
        let full_vcm: Vec<u32> = (0..=27).collect();
        check("vcm_light_trace", &full_vcm);
        check("vcm_camera_trace", &full_vcm);
        check("vcm_grid_prefix", &[0, 1, 2]);
        check("vcm_grid_scatter", &[0, 1, 2, 3, 4]);
        check("vcm_resolve", &[0, 1, 2, 3, 4, 5]);
    }
}
