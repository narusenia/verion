//! Aerion RC (A7, ADR-0030): Adaptive Screen Probes + World-Space Directional Radiance Cache
//! + SHaRC v2 + Spatiotemporal ReSTIR-DI Vulkan 1.2 backend.

use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu_vulkan::{Buffer, Error, VulkanContext};

use crate::{
    Image, PassContext, VulkanRenderScene,
    pipeline::{ComputePipeline, Res},
    shaders, upload_host,
};

const RC_OCT_RES: u32 = 8;
const RC_HEADER_WORDS: usize = 8;
const RC_SH_WORDS: usize = 32;
const RC_WRC_CASCADES: usize = 4;
const RC_WRC_CELLS_PER_CASCADE: usize = 4096;
const RC_WRC_POOL_SIZE: usize = 4096;
const RC_WRC_ATLAS_DIM: u32 = 512;
const RC_SHARC_CAPACITY: usize = 262_144;

pub(crate) struct RcPipelines {
    restir_init: ComputePipeline,
    restir_spatial: ComputePipeline,
    place: ComputePipeline,
    world_mark: ComputePipeline,
    world_trace: ComputePipeline,
    world_filter: ComputePipeline,
    probe_pdf: ComputePipeline,
    trace: ComputePipeline,
    filter: ComputePipeline,
    sh: ComputePipeline,
    gather: ComputePipeline,
    gather_spec: ComputePipeline,
    sharc_resolve: ComputePipeline,
}

impl RcPipelines {
    pub(crate) fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        let mk = |name: &'static str| ComputePipeline::new(ctx, name, shaders::spirv(name), &[]);
        Ok(Self {
            restir_init: mk("rc_restir_init")?,
            restir_spatial: mk("rc_restir_spatial")?,
            place: mk("rc_probe_place")?,
            world_mark: mk("rc_world_mark")?,
            world_trace: mk("rc_world_trace")?,
            world_filter: mk("rc_world_filter")?,
            probe_pdf: mk("rc_probe_pdf")?,
            trace: mk("rc_probe_trace")?,
            filter: mk("rc_probe_filter")?,
            sh: mk("rc_probe_sh")?,
            gather: mk("rc_gather")?,
            gather_spec: mk("rc_gather_spec")?,
            sharc_resolve: mk("rc_sharc_resolve")?,
        })
    }
}

fn alloc_gpu_buf(
    ctx: &VulkanContext,
    bytes: usize,
    usage: vk::BufferUsageFlags,
    name: &'static str,
) -> Result<Buffer, Error> {
    Buffer::new(
        ctx,
        bytes.max(16) as u64,
        usage,
        MemoryLocation::GpuOnly,
        name,
    )
}

fn alloc_rc_image(
    ctx: &VulkanContext,
    width: u32,
    height: u32,
    format: vk::Format,
    name: &'static str,
) -> Result<Image, Error> {
    Image::new(
        ctx,
        width,
        height,
        1,
        format,
        vk::ImageUsageFlags::STORAGE | vk::ImageUsageFlags::SAMPLED,
        name,
    )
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
    pub headers: [Buffer; 2],
    pub tile_adaptive: [Image; 2],
    pub indirect_args: Buffer,
    pub probe_pdf: Image,
    pub probe_radiance: Image,
    pub probe_filtered: [Image; 2],
    pub probe_sh: Buffer,
    pub stylize_guide: Image,
    pub spec_tile_list: Buffer,
    pub wrc_clipmap: Buffer,
    pub wrc_probe_meta: Buffer,
    pub wrc_update_queue: Buffer,
    pub wrc_probe_atlas: Image,
    pub wrc_probe_atlas_filtered: Image,
    pub sharc_dir_accum: Buffer,
    pub sharc_dir: Buffer,
    pub restir_reservoirs: [Buffer; 2],
    pub restir_temp: Buffer,
    pub wrc_needs_clear: bool,
    pub slot: usize,
    pub has_prev: bool,
}

impl RcResources {
    pub(crate) fn allocate(
        ctx: &VulkanContext,
        low_w: u32,
        low_h: u32,
        tile_size: u32,
    ) -> Result<Self, Error> {
        let tile = if tile_size <= 8 { 8 } else { 16 };
        let grid_w = low_w.max(1).div_ceil(tile);
        let grid_h = low_h.max(1).div_ceil(tile);
        let base_count = grid_w * grid_h;
        let adaptive_rows = grid_h.div_ceil(2);
        let atlas_rows = grid_h + adaptive_rows;
        let atlas_cols = grid_w;
        let max_probes = atlas_cols * atlas_rows;

        let hdr_bytes = (max_probes as usize) * RC_HEADER_WORDS * size_of::<u32>();
        let sh_bytes = (max_probes as usize) * RC_SH_WORDS * size_of::<f32>();
        let atlas_w = atlas_cols * RC_OCT_RES;
        let atlas_h = atlas_rows * RC_OCT_RES;
        let ssbo = vk::BufferUsageFlags::STORAGE_BUFFER;
        let ssbo_ind = vk::BufferUsageFlags::STORAGE_BUFFER | vk::BufferUsageFlags::INDIRECT_BUFFER;

        let headers = [
            alloc_gpu_buf(ctx, hdr_bytes, ssbo, "rc headers 0")?,
            alloc_gpu_buf(ctx, hdr_bytes, ssbo, "rc headers 1")?,
        ];
        let tile_adaptive = [
            alloc_rc_image(
                ctx,
                grid_w * 2,
                grid_h * 2,
                vk::Format::R32_UINT,
                "rc tile_adapt 0",
            )?,
            alloc_rc_image(
                ctx,
                grid_w * 2,
                grid_h * 2,
                vk::Format::R32_UINT,
                "rc tile_adapt 1",
            )?,
        ];
        let indirect_args = upload_host(
            ctx,
            &[base_count, 1u32, 1u32, 0u32],
            ssbo_ind,
            "rc indirect_args",
        )?;
        let probe_pdf = alloc_rc_image(
            ctx,
            atlas_w,
            atlas_h,
            vk::Format::R16_SFLOAT,
            "rc probe_pdf",
        )?;
        let probe_radiance = alloc_rc_image(
            ctx,
            atlas_w,
            atlas_h,
            vk::Format::R16G16B16A16_SFLOAT,
            "rc probe_rad",
        )?;
        let probe_filtered = [
            alloc_rc_image(
                ctx,
                atlas_w,
                atlas_h,
                vk::Format::R16G16B16A16_SFLOAT,
                "rc probe_filt 0",
            )?,
            alloc_rc_image(
                ctx,
                atlas_w,
                atlas_h,
                vk::Format::R16G16B16A16_SFLOAT,
                "rc probe_filt 1",
            )?,
        ];
        let probe_sh = alloc_gpu_buf(ctx, sh_bytes, ssbo, "rc probe_sh")?;
        let stylize_guide = alloc_rc_image(
            ctx,
            low_w.max(1),
            low_h.max(1),
            vk::Format::R16G16B16A16_SFLOAT,
            "rc stylize_guide",
        )?;
        let spec_tiles = (low_w.max(1).div_ceil(8) as usize) * (low_h.max(1).div_ceil(8) as usize);
        let mut init_spec_tiles = vec![0u32; 4 + spec_tiles];
        init_spec_tiles[1] = 1;
        init_spec_tiles[2] = 1;
        let spec_tile_list = upload_host(ctx, &init_spec_tiles, ssbo_ind, "rc spec_tiles")?;

        let wrc_clipmap = alloc_gpu_buf(
            ctx,
            RC_WRC_CASCADES * RC_WRC_CELLS_PER_CASCADE * size_of::<u32>(),
            ssbo,
            "rc wrc_clipmap",
        )?;
        let wrc_probe_meta = alloc_gpu_buf(
            ctx,
            RC_WRC_POOL_SIZE * 4 * size_of::<u32>(),
            ssbo,
            "rc wrc_meta",
        )?;
        let mut init_queue = vec![0u32; 4 + RC_WRC_POOL_SIZE];
        init_queue[1] = 1;
        init_queue[2] = 1;
        let wrc_update_queue = upload_host(ctx, &init_queue, ssbo_ind, "rc wrc_queue")?;
        let wrc_probe_atlas = alloc_rc_image(
            ctx,
            RC_WRC_ATLAS_DIM,
            RC_WRC_ATLAS_DIM,
            vk::Format::R16G16B16A16_SFLOAT,
            "rc wrc_atlas",
        )?;
        let wrc_probe_atlas_filtered = alloc_rc_image(
            ctx,
            RC_WRC_ATLAS_DIM,
            RC_WRC_ATLAS_DIM,
            vk::Format::R16G16B16A16_SFLOAT,
            "rc wrc_atlas_filt",
        )?;
        let sharc_dir_accum = alloc_gpu_buf(
            ctx,
            RC_SHARC_CAPACITY * 4 * size_of::<u32>(),
            ssbo,
            "rc sharc_dir_acc",
        )?;
        let sharc_dir = alloc_gpu_buf(
            ctx,
            RC_SHARC_CAPACITY * 4 * size_of::<f32>(),
            ssbo,
            "rc sharc_dir",
        )?;
        let res_bytes = (low_w.max(1) as usize) * (low_h.max(1) as usize) * 4 * size_of::<u32>();
        let restir_reservoirs = [
            alloc_gpu_buf(ctx, res_bytes, ssbo, "rc restir_res 0")?,
            alloc_gpu_buf(ctx, res_bytes, ssbo, "rc restir_res 1")?,
        ];
        let restir_temp = alloc_gpu_buf(ctx, res_bytes, ssbo, "rc restir_temp")?;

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

    pub(crate) fn reset_indirect_args(&mut self, reset_wrc_cursor: bool) {
        let m = self.indirect_args.mapped();
        m[0..4].copy_from_slice(&self.base_count.to_le_bytes());
        m[4..8].copy_from_slice(&1u32.to_le_bytes());
        m[8..12].copy_from_slice(&1u32.to_le_bytes());
        m[12..16].copy_from_slice(&0u32.to_le_bytes());

        let qm = self.wrc_update_queue.mapped();
        qm[0..4].copy_from_slice(&0u32.to_le_bytes());
        qm[4..8].copy_from_slice(&1u32.to_le_bytes());
        qm[8..12].copy_from_slice(&1u32.to_le_bytes());
        if reset_wrc_cursor {
            qm[12..16].copy_from_slice(&0u32.to_le_bytes());
        }

        let sm = self.spec_tile_list.mapped();
        sm[0..4].copy_from_slice(&0u32.to_le_bytes());
        sm[4..8].copy_from_slice(&1u32.to_le_bytes());
        sm[8..12].copy_from_slice(&1u32.to_le_bytes());
        sm[12..16].copy_from_slice(&0u32.to_le_bytes());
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
}

fn dispatch_direct(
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

fn dispatch_indirect(
    d: &ash::Device,
    cmd: vk::CommandBuffer,
    pipe: &ComputePipeline,
    set0: vk::DescriptorSet,
    set1: Option<vk::DescriptorSet>,
    indirect_buf: vk::Buffer,
) {
    // SAFETY: `indirect_buf` holds `[groupsX, 1, 1]` with `INDIRECT_BUFFER` usage.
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
        d.cmd_dispatch_indirect(cmd, indirect_buf, 0);
    }
}

fn barrier_compute(d: &ash::Device, cmd: vk::CommandBuffer, indirect_read: bool) {
    let mut dst_stage = vk::PipelineStageFlags::COMPUTE_SHADER | vk::PipelineStageFlags::TRANSFER;
    let mut dst_access = vk::AccessFlags::SHADER_READ
        | vk::AccessFlags::SHADER_WRITE
        | vk::AccessFlags::TRANSFER_READ;
    if indirect_read {
        dst_stage |= vk::PipelineStageFlags::DRAW_INDIRECT;
        dst_access |= vk::AccessFlags::INDIRECT_COMMAND_READ;
    }
    let mb = vk::MemoryBarrier::default()
        .src_access_mask(vk::AccessFlags::SHADER_WRITE)
        .dst_access_mask(dst_access);
    // SAFETY: valid command buffer in recording state.
    unsafe {
        d.cmd_pipeline_barrier(
            cmd,
            vk::PipelineStageFlags::COMPUTE_SHADER,
            dst_stage,
            vk::DependencyFlags::empty(),
            &[mb],
            &[],
            &[],
        );
    }
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_restir_init(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &VulkanRenderScene,
    cur_guide: &Image,
    cur_ids: &Image,
    prev_guide: &Image,
    prev_ids: &Image,
    raw_spec: &Image,
    albedo_depth: &Buffer,
    gi_params: vk::Buffer,
    rc_params: vk::Buffer,
    cur_motion: &Buffer,
    low_w: u32,
    low_h: u32,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let prev = rc.prev_slot();
    cur_guide.prepare_sampled(d, cmd);
    cur_ids.prepare_sampled(d, cmd);
    prev_guide.prepare_sampled(d, cmd);
    prev_ids.prepare_sampled(d, cmd);
    raw_spec.prepare_sampled(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.restir_init.bindings,
        pipes.restir_init.set0_layout,
        &[
            (0, Res::Accel(rscene.tlas().raw)),
            (1, Res::Buffer(rscene.materials().raw)),
            (2, Res::Buffer(rscene.lights().raw)),
            (3, Res::Buffer(albedo_depth.raw)),
            (4, Res::Buffer(gi_params)),
            (5, Res::Buffer(rc_params)),
            (6, Res::SampledImage(cur_guide.view)),
            (7, Res::SampledImage(cur_ids.view)),
            (8, Res::SampledImage(prev_guide.view)),
            (9, Res::SampledImage(prev_ids.view)),
            (10, Res::SampledImage(raw_spec.view)),
            (11, Res::Buffer(cur_motion.raw)),
            (12, Res::Buffer(rc.restir_reservoirs[prev].raw)),
            (13, Res::Buffer(rc.restir_temp.raw)),
        ],
    )?;
    dispatch_direct(
        d,
        cmd,
        &pipes.restir_init,
        set0,
        None,
        low_w.div_ceil(8),
        low_h.div_ceil(8),
    );
    barrier_compute(d, cmd, false);
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_restir_spatial(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &VulkanRenderScene,
    cur_guide: &Image,
    cur_ids: &Image,
    raw_direct: &Image,
    raw_spec: &Image,
    albedo_depth: &Buffer,
    gi_params: vk::Buffer,
    raw_beauty: &Buffer,
    raw_lighting: &Buffer,
    low_w: u32,
    low_h: u32,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    cur_guide.prepare_sampled(d, cmd);
    cur_ids.prepare_sampled(d, cmd);
    raw_direct.prepare_storage(d, cmd);
    raw_spec.prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.restir_spatial.bindings,
        pipes.restir_spatial.set0_layout,
        &[
            (0, Res::Accel(rscene.tlas().raw)),
            (1, Res::Buffer(rscene.materials().raw)),
            (2, Res::Buffer(rscene.lights().raw)),
            (3, Res::Buffer(albedo_depth.raw)),
            (4, Res::Buffer(gi_params)),
            (5, Res::SampledImage(cur_guide.view)),
            (6, Res::SampledImage(cur_ids.view)),
            (7, Res::Buffer(rc.restir_temp.raw)),
            (8, Res::Buffer(rc.restir_reservoirs[cur].raw)),
            (9, Res::StorageImage(raw_direct.view)),
            (10, Res::StorageImage(raw_spec.view)),
            (11, Res::Buffer(raw_beauty.raw)),
            (12, Res::Buffer(raw_lighting.raw)),
        ],
    )?;
    dispatch_direct(
        d,
        cmd,
        &pipes.restir_spatial,
        set0,
        None,
        low_w.div_ceil(8),
        low_h.div_ceil(8),
    );
    barrier_compute(d, cmd, false);
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_place(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cur_guide: &Image,
    cur_ids: &Image,
    albedo_depth: &Buffer,
    gi_params: vk::Buffer,
    rc_params: vk::Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    cur_guide.prepare_sampled(d, cmd);
    cur_ids.prepare_sampled(d, cmd);
    rc.tile_adaptive[cur].prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.place.bindings,
        pipes.place.set0_layout,
        &[
            (0, Res::SampledImage(cur_guide.view)),
            (1, Res::SampledImage(cur_ids.view)),
            (2, Res::Buffer(albedo_depth.raw)),
            (3, Res::Buffer(gi_params)),
            (4, Res::Buffer(rc_params)),
            (5, Res::Buffer(rc.headers[cur].raw)),
            (6, Res::StorageImage(rc.tile_adaptive[cur].view)),
            (7, Res::Buffer(rc.indirect_args.raw)),
        ],
    )?;
    dispatch_direct(d, cmd, &pipes.place, set0, None, rc.grid_w, rc.grid_h);
    barrier_compute(d, cmd, true);
    Ok(())
}

pub(crate) fn encode_world_mark(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rc_params: vk::Buffer,
    wrc_params: vk::Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    let set0 = pass.descriptors.allocate_set(
        &pipes.world_mark.bindings,
        pipes.world_mark.set0_layout,
        &[
            (0, Res::Buffer(rc_params)),
            (1, Res::Buffer(rc.headers[cur].raw)),
            (2, Res::Buffer(rc.indirect_args.raw)),
            (3, Res::Buffer(wrc_params)),
            (4, Res::Buffer(rc.wrc_clipmap.raw)),
            (5, Res::Buffer(rc.wrc_probe_meta.raw)),
            (6, Res::Buffer(rc.wrc_update_queue.raw)),
        ],
    )?;
    dispatch_direct(
        d,
        cmd,
        &pipes.world_mark,
        set0,
        None,
        rc.max_probes.max(64).div_ceil(64),
        1,
    );
    barrier_compute(d, cmd, true);
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_world_trace(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &VulkanRenderScene,
    gi_params: vk::Buffer,
    wrc_params: vk::Buffer,
    hash_keys: &Buffer,
    hash_radiance: &Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    rc.wrc_probe_atlas.prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.world_trace.bindings,
        pipes.world_trace.set0_layout,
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
            (11, Res::Buffer(gi_params)),
            (12, Res::Buffer(wrc_params)),
            (13, Res::Buffer(rc.wrc_update_queue.raw)),
            (14, Res::Buffer(rc.wrc_probe_meta.raw)),
            (15, Res::Buffer(hash_keys.raw)),
            (16, Res::Buffer(hash_radiance.raw)),
            (17, Res::Buffer(rc.sharc_dir.raw)),
            (18, Res::StorageImage(rc.wrc_probe_atlas.view)),
        ],
    )?;
    dispatch_indirect(
        d,
        cmd,
        &pipes.world_trace,
        set0,
        Some(rscene.textures().set),
        rc.wrc_update_queue.raw,
    );
    barrier_compute(d, cmd, false);
    Ok(())
}

pub(crate) fn encode_world_filter(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    wrc_params: vk::Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    rc.wrc_probe_atlas.prepare_sampled(d, cmd);
    rc.wrc_probe_atlas_filtered.prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.world_filter.bindings,
        pipes.world_filter.set0_layout,
        &[
            (0, Res::Buffer(wrc_params)),
            (1, Res::Buffer(rc.wrc_clipmap.raw)),
            (2, Res::Buffer(rc.wrc_probe_meta.raw)),
            (3, Res::Buffer(rc.wrc_update_queue.raw)),
            (4, Res::SampledImage(rc.wrc_probe_atlas.view)),
            (5, Res::StorageImage(rc.wrc_probe_atlas_filtered.view)),
        ],
    )?;
    dispatch_indirect(
        d,
        cmd,
        &pipes.world_filter,
        set0,
        None,
        rc.wrc_update_queue.raw,
    );
    barrier_compute(d, cmd, false);
    Ok(())
}

pub(crate) fn encode_probe_pdf(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cur_motion: &Buffer,
    rc_params: vk::Buffer,
    wrc_params: vk::Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    let prev = rc.prev_slot();
    rc.tile_adaptive[prev].prepare_sampled(d, cmd);
    rc.probe_filtered[prev].prepare_sampled(d, cmd);
    rc.wrc_probe_atlas_filtered.prepare_sampled(d, cmd);
    rc.probe_pdf.prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.probe_pdf.bindings,
        pipes.probe_pdf.set0_layout,
        &[
            (0, Res::Buffer(rc_params)),
            (1, Res::Buffer(rc.headers[cur].raw)),
            (2, Res::Buffer(rc.headers[prev].raw)),
            (3, Res::SampledImage(rc.tile_adaptive[prev].view)),
            (4, Res::SampledImage(rc.probe_filtered[prev].view)),
            (5, Res::Buffer(cur_motion.raw)),
            (6, Res::Buffer(wrc_params)),
            (7, Res::Buffer(rc.wrc_clipmap.raw)),
            (8, Res::Buffer(rc.wrc_probe_meta.raw)),
            (9, Res::SampledImage(rc.wrc_probe_atlas_filtered.view)),
            (10, Res::StorageImage(rc.probe_pdf.view)),
        ],
    )?;
    dispatch_indirect(d, cmd, &pipes.probe_pdf, set0, None, rc.indirect_args.raw);
    barrier_compute(d, cmd, false);
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_trace(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &VulkanRenderScene,
    cur_guide: &Image,
    cur_ids: &Image,
    prev_direct: &Image,
    prev_ind: &Image,
    cur_motion: &Buffer,
    gi_params: vk::Buffer,
    rc_params: vk::Buffer,
    wrc_params: vk::Buffer,
    hash_keys: &Buffer,
    hash_accum: &Buffer,
    hash_radiance: &Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    rc.wrc_probe_atlas_filtered.prepare_sampled(d, cmd);
    cur_guide.prepare_sampled(d, cmd);
    cur_ids.prepare_sampled(d, cmd);
    prev_direct.prepare_sampled(d, cmd);
    prev_ind.prepare_sampled(d, cmd);
    rc.probe_pdf.prepare_sampled(d, cmd);
    rc.probe_radiance.prepare_storage(d, cmd);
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
            (11, Res::Buffer(gi_params)),
            (12, Res::Buffer(rc_params)),
            (13, Res::Buffer(rc.headers[cur].raw)),
            (14, Res::Buffer(wrc_params)),
            (15, Res::Buffer(rc.wrc_clipmap.raw)),
            (16, Res::Buffer(rc.wrc_probe_meta.raw)),
            (17, Res::SampledImage(rc.wrc_probe_atlas_filtered.view)),
            (18, Res::SampledImage(cur_guide.view)),
            (19, Res::SampledImage(cur_ids.view)),
            (20, Res::SampledImage(prev_direct.view)),
            (21, Res::SampledImage(prev_ind.view)),
            (22, Res::SampledImage(rc.probe_pdf.view)),
            (23, Res::Buffer(cur_motion.raw)),
            (24, Res::Buffer(hash_keys.raw)),
            (25, Res::Buffer(hash_accum.raw)),
            (26, Res::Buffer(hash_radiance.raw)),
            (27, Res::Buffer(rc.sharc_dir_accum.raw)),
            (28, Res::Buffer(rc.sharc_dir.raw)),
            (29, Res::StorageImage(rc.probe_radiance.view)),
        ],
    )?;
    dispatch_indirect(
        d,
        cmd,
        &pipes.trace,
        set0,
        Some(rscene.textures().set),
        rc.indirect_args.raw,
    );
    barrier_compute(d, cmd, false);
    Ok(())
}

pub(crate) fn encode_filter(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cur_motion: &Buffer,
    rc_params: vk::Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    let prev = rc.prev_slot();
    rc.probe_radiance.prepare_sampled(d, cmd);
    rc.tile_adaptive[prev].prepare_sampled(d, cmd);
    rc.probe_filtered[prev].prepare_sampled(d, cmd);
    rc.probe_filtered[cur].prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.filter.bindings,
        pipes.filter.set0_layout,
        &[
            (0, Res::Buffer(rc_params)),
            (1, Res::Buffer(rc.headers[cur].raw)),
            (3, Res::SampledImage(rc.probe_radiance.view)),
            (4, Res::Buffer(rc.headers[prev].raw)),
            (5, Res::SampledImage(rc.tile_adaptive[prev].view)),
            (6, Res::SampledImage(rc.probe_filtered[prev].view)),
            (7, Res::Buffer(cur_motion.raw)),
            (8, Res::StorageImage(rc.probe_filtered[cur].view)),
        ],
    )?;
    dispatch_indirect(d, cmd, &pipes.filter, set0, None, rc.indirect_args.raw);
    barrier_compute(d, cmd, false);
    Ok(())
}

pub(crate) fn encode_sh(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    gi_params: vk::Buffer,
    rc_params: vk::Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    rc.probe_filtered[cur].prepare_sampled(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.sh.bindings,
        pipes.sh.set0_layout,
        &[
            (0, Res::Buffer(rc_params)),
            (1, Res::Buffer(rc.headers[cur].raw)),
            (2, Res::SampledImage(rc.probe_filtered[cur].view)),
            (3, Res::Buffer(gi_params)),
            (4, Res::Buffer(rc.probe_sh.raw)),
        ],
    )?;
    dispatch_indirect(d, cmd, &pipes.sh, set0, None, rc.indirect_args.raw);
    barrier_compute(d, cmd, false);
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_gather(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &VulkanRenderScene,
    cur_guide: &Image,
    cur_ids: &Image,
    raw_indirect: &Image,
    raw_spec: &Image,
    albedo_depth: &Buffer,
    gi_params: vk::Buffer,
    rc_params: vk::Buffer,
    hash_keys: &Buffer,
    hash_accum: &Buffer,
    raw_beauty: &Buffer,
    raw_lighting: &Buffer,
    low_w: u32,
    low_h: u32,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let cur = rc.cur_slot();
    rc.tile_adaptive[cur].prepare_sampled(d, cmd);
    rc.probe_filtered[cur].prepare_sampled(d, cmd);
    cur_guide.prepare_sampled(d, cmd);
    cur_ids.prepare_sampled(d, cmd);
    raw_indirect.prepare_storage(d, cmd);
    raw_spec.prepare_storage(d, cmd);
    rc.stylize_guide.prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.gather.bindings,
        pipes.gather.set0_layout,
        &[
            (0, Res::Buffer(rscene.materials().raw)),
            (1, Res::Buffer(rscene.lights().raw)),
            (2, Res::Buffer(albedo_depth.raw)),
            (3, Res::Buffer(gi_params)),
            (4, Res::Buffer(rc_params)),
            (5, Res::Buffer(rc.headers[cur].raw)),
            (6, Res::Buffer(rc.probe_sh.raw)),
            (7, Res::SampledImage(rc.tile_adaptive[cur].view)),
            (8, Res::SampledImage(rc.probe_filtered[cur].view)),
            (9, Res::SampledImage(cur_guide.view)),
            (10, Res::SampledImage(cur_ids.view)),
            (11, Res::Buffer(hash_keys.raw)),
            (12, Res::Buffer(hash_accum.raw)),
            (13, Res::StorageImage(raw_indirect.view)),
            (14, Res::StorageImage(raw_spec.view)),
            (15, Res::StorageImage(rc.stylize_guide.view)),
            (16, Res::Buffer(raw_beauty.raw)),
            (17, Res::Buffer(raw_lighting.raw)),
            (18, Res::Buffer(rc.spec_tile_list.raw)),
        ],
    )?;
    dispatch_direct(
        d,
        cmd,
        &pipes.gather,
        set0,
        None,
        low_w.div_ceil(8),
        low_h.div_ceil(8),
    );
    barrier_compute(d, cmd, true);
    Ok(())
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn encode_gather_spec(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    rscene: &VulkanRenderScene,
    cur_guide: &Image,
    cur_ids: &Image,
    raw_indirect: &Image,
    raw_spec: &Image,
    albedo_depth: &Buffer,
    gi_params: vk::Buffer,
    rc_params: vk::Buffer,
    hash_keys: &Buffer,
    hash_accum: &Buffer,
    hash_radiance: &Buffer,
    raw_beauty: &Buffer,
    raw_lighting: &Buffer,
) -> Result<(), Error> {
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    cur_guide.prepare_sampled(d, cmd);
    cur_ids.prepare_sampled(d, cmd);
    raw_indirect.prepare_storage(d, cmd);
    raw_spec.prepare_storage(d, cmd);
    let set0 = pass.descriptors.allocate_set(
        &pipes.gather_spec.bindings,
        pipes.gather_spec.set0_layout,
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
            (11, Res::Buffer(albedo_depth.raw)),
            (12, Res::Buffer(gi_params)),
            (13, Res::Buffer(rc_params)),
            (14, Res::SampledImage(cur_guide.view)),
            (15, Res::SampledImage(cur_ids.view)),
            (16, Res::Buffer(hash_keys.raw)),
            (17, Res::Buffer(hash_accum.raw)),
            (18, Res::Buffer(hash_radiance.raw)),
            (19, Res::StorageImage(raw_indirect.view)),
            (20, Res::StorageImage(raw_spec.view)),
            (21, Res::Buffer(raw_beauty.raw)),
            (22, Res::Buffer(raw_lighting.raw)),
            (23, Res::Buffer(rc.spec_tile_list.raw)),
        ],
    )?;
    dispatch_indirect(
        d,
        cmd,
        &pipes.gather_spec,
        set0,
        Some(rscene.textures().set),
        rc.spec_tile_list.raw,
    );
    barrier_compute(d, cmd, false);
    Ok(())
}

pub(crate) fn encode_sharc_resolve(
    pass: &mut PassContext<'_>,
    pipes: &RcPipelines,
    rc: &RcResources,
    cparams: &[u32; 8],
    hash_keys: &Buffer,
    hash_accum: &Buffer,
    hash_radiance: &Buffer,
) -> Result<(), Error> {
    let pbuf = pass.push_storage(cparams, "rc sharc params")?;
    let d = pass.ctx.device();
    let cmd = pass.cmd;
    let set0 = pass.descriptors.allocate_set(
        &pipes.sharc_resolve.bindings,
        pipes.sharc_resolve.set0_layout,
        &[
            (0, Res::Buffer(pbuf)),
            (1, Res::Buffer(hash_keys.raw)),
            (2, Res::Buffer(hash_accum.raw)),
            (3, Res::Buffer(hash_radiance.raw)),
            (4, Res::Buffer(rc.sharc_dir_accum.raw)),
            (5, Res::Buffer(rc.sharc_dir.raw)),
        ],
    )?;
    dispatch_direct(
        d,
        cmd,
        &pipes.sharc_resolve,
        set0,
        None,
        (RC_SHARC_CAPACITY as u32).div_ceil(256),
        1,
    );
    barrier_compute(d, cmd, false);
    Ok(())
}
