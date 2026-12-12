//! Device-local Vulkan 2D images with full/per-mip `VkImageView`s and per-mip layout tracking.

use std::cell::RefCell;

use aerion_core::TextureFormat;
use ash::vk;
use gpu_allocator::{
    MemoryLocation,
    vulkan::{Allocation, AllocationCreateDesc, AllocationScheme},
};
use verion_gpu_vulkan::{Error, VulkanContext};

/// A device-local 2D Vulkan image with automatic memory management, per-mip views, and tracked
/// `vk::ImageLayout` per mip level so passes can emit exact layout transitions.
pub struct Image {
    ctx: VulkanContext,
    pub raw: vk::Image,
    pub view: vk::ImageView,
    mip_views: Vec<vk::ImageView>,
    alloc: Option<Allocation>,
    pub width: u32,
    pub height: u32,
    pub mip_levels: u32,
    pub format: vk::Format,
    pub aspect: vk::ImageAspectFlags,
    memory: u64,
    layouts: RefCell<Vec<vk::ImageLayout>>,
}

impl Image {
    pub fn new(
        ctx: &VulkanContext,
        width: u32,
        height: u32,
        mip_levels: u32,
        format: vk::Format,
        usage: vk::ImageUsageFlags,
        name: &'static str,
    ) -> Result<Self, Error> {
        let width = width.max(1);
        let height = height.max(1);
        let mip_levels = mip_levels.max(1);
        let aspect = aspect_for(format);
        let d = ctx.device();
        let info = vk::ImageCreateInfo::default()
            .image_type(vk::ImageType::TYPE_2D)
            .format(format)
            .extent(vk::Extent3D {
                width,
                height,
                depth: 1,
            })
            .mip_levels(mip_levels)
            .array_layers(1)
            .samples(vk::SampleCountFlags::TYPE_1)
            .tiling(vk::ImageTiling::OPTIMAL)
            .usage(usage)
            .sharing_mode(vk::SharingMode::EXCLUSIVE)
            .initial_layout(vk::ImageLayout::UNDEFINED);
        // SAFETY: resources are cleaned up on every error path and in `Drop`.
        unsafe {
            let raw = d.create_image(&info, None)?;
            let req = d.get_image_memory_requirements(raw);
            if let Err(e) = ctx.check_fits(req.size) {
                d.destroy_image(raw, None);
                return Err(e);
            }
            let alloc =
                ctx.allocator()
                    .lock()
                    .unwrap()
                    .as_mut()
                    .unwrap()
                    .allocate(&AllocationCreateDesc {
                        name,
                        requirements: req,
                        location: MemoryLocation::GpuOnly,
                        linear: false,
                        allocation_scheme: AllocationScheme::GpuAllocatorManaged,
                    });
            let Ok(alloc) = alloc else {
                d.destroy_image(raw, None);
                return Err(Error::Resource(name));
            };
            if let Err(e) = d.bind_image_memory(raw, alloc.memory(), alloc.offset()) {
                d.destroy_image(raw, None);
                let _ = ctx
                    .allocator()
                    .lock()
                    .unwrap()
                    .as_mut()
                    .unwrap()
                    .free(alloc);
                return Err(e.into());
            }
            let make_view = |base_mip: u32, level_count: u32| {
                d.create_image_view(
                    &vk::ImageViewCreateInfo::default()
                        .image(raw)
                        .view_type(vk::ImageViewType::TYPE_2D)
                        .format(format)
                        .subresource_range(vk::ImageSubresourceRange {
                            aspect_mask: aspect,
                            base_mip_level: base_mip,
                            level_count,
                            base_array_layer: 0,
                            layer_count: 1,
                        }),
                    None,
                )
            };
            let view = match make_view(0, mip_levels) {
                Ok(v) => v,
                Err(e) => {
                    d.destroy_image(raw, None);
                    let _ = ctx
                        .allocator()
                        .lock()
                        .unwrap()
                        .as_mut()
                        .unwrap()
                        .free(alloc);
                    return Err(e.into());
                }
            };
            let mut mip_views = Vec::with_capacity(mip_levels as usize);
            if mip_levels == 1 {
                mip_views.push(view);
            } else {
                for m in 0..mip_levels {
                    match make_view(m, 1) {
                        Ok(mv) => mip_views.push(mv),
                        Err(e) => {
                            for prev in mip_views {
                                d.destroy_image_view(prev, None);
                            }
                            d.destroy_image_view(view, None);
                            d.destroy_image(raw, None);
                            let _ = ctx
                                .allocator()
                                .lock()
                                .unwrap()
                                .as_mut()
                                .unwrap()
                                .free(alloc);
                            return Err(e.into());
                        }
                    }
                }
            }
            ctx.note_allocated(req.size);
            Ok(Self {
                ctx: ctx.clone(),
                raw,
                view,
                mip_views,
                alloc: Some(alloc),
                width,
                height,
                mip_levels,
                format,
                aspect,
                memory: req.size,
                layouts: RefCell::new(vec![vk::ImageLayout::UNDEFINED; mip_levels as usize]),
            })
        }
    }

    pub fn from_graph_format(
        ctx: &VulkanContext,
        format: TextureFormat,
        width: u32,
        height: u32,
        name: &'static str,
    ) -> Result<Self, Error> {
        Self::new(
            ctx,
            width,
            height,
            1,
            to_vk_format(format),
            graph_usage(format),
            name,
        )
    }

    pub fn mip_view(&self, mip: u32) -> vk::ImageView {
        self.mip_views[mip.min(self.mip_levels - 1) as usize]
    }

    /// Updates tracked layouts after a RenderPass `final_layout` transition without emitting a barrier.
    pub fn assume_layout(&self, layout: vk::ImageLayout) {
        for l in self.layouts.borrow_mut().iter_mut() {
            *l = layout;
        }
    }

    /// Transitions a single mip level (or emits an execution/memory barrier when staying in
    /// `GENERAL` between write and read/write).
    pub fn transition_mip(
        &self,
        d: &ash::Device,
        cmd: vk::CommandBuffer,
        mip: u32,
        new_layout: vk::ImageLayout,
        dst_stage: vk::PipelineStageFlags,
        dst_access: vk::AccessFlags,
    ) {
        let idx = mip as usize;
        let old_layout = self.layouts.borrow()[idx];
        if old_layout == new_layout && new_layout == vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL {
            return;
        }
        let (src_stage, src_access) = src_sync_for(old_layout);
        let barrier = vk::ImageMemoryBarrier::default()
            .old_layout(old_layout)
            .new_layout(new_layout)
            .src_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
            .dst_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
            .image(self.raw)
            .subresource_range(vk::ImageSubresourceRange {
                aspect_mask: self.aspect,
                base_mip_level: mip,
                level_count: 1,
                base_array_layer: 0,
                layer_count: 1,
            })
            .src_access_mask(src_access)
            .dst_access_mask(dst_access);
        // SAFETY: `self.raw` outlives the command buffer submission.
        unsafe {
            d.cmd_pipeline_barrier(
                cmd,
                src_stage,
                dst_stage,
                vk::DependencyFlags::empty(),
                &[],
                &[],
                &[barrier],
            );
        }
        self.layouts.borrow_mut()[idx] = new_layout;
    }

    /// Transitions all mip levels of this image to `new_layout`.
    pub fn transition_all(
        &self,
        d: &ash::Device,
        cmd: vk::CommandBuffer,
        new_layout: vk::ImageLayout,
        dst_stage: vk::PipelineStageFlags,
        dst_access: vk::AccessFlags,
    ) {
        let mut layouts = self.layouts.borrow_mut();
        let all_same = layouts.iter().all(|&l| l == layouts[0]);
        if all_same {
            let old_layout = layouts[0];
            if old_layout == new_layout && new_layout == vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL {
                return;
            }
            let (src_stage, src_access) = src_sync_for(old_layout);
            let barrier = vk::ImageMemoryBarrier::default()
                .old_layout(old_layout)
                .new_layout(new_layout)
                .src_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                .dst_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                .image(self.raw)
                .subresource_range(vk::ImageSubresourceRange {
                    aspect_mask: self.aspect,
                    base_mip_level: 0,
                    level_count: self.mip_levels,
                    base_array_layer: 0,
                    layer_count: 1,
                })
                .src_access_mask(src_access)
                .dst_access_mask(dst_access);
            // SAFETY: `self.raw` outlives the command buffer submission.
            unsafe {
                d.cmd_pipeline_barrier(
                    cmd,
                    src_stage,
                    dst_stage,
                    vk::DependencyFlags::empty(),
                    &[],
                    &[],
                    &[barrier],
                );
            }
            for l in layouts.iter_mut() {
                *l = new_layout;
            }
        } else {
            drop(layouts);
            for m in 0..self.mip_levels {
                self.transition_mip(d, cmd, m, new_layout, dst_stage, dst_access);
            }
        }
    }

    /// Transitions all mip levels for sampling in compute/fragment shaders (`SHADER_READ_ONLY_OPTIMAL`).
    pub fn prepare_sampled(&self, d: &ash::Device, cmd: vk::CommandBuffer) {
        self.transition_all(
            d,
            cmd,
            vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL,
            vk::PipelineStageFlags::COMPUTE_SHADER,
            vk::AccessFlags::SHADER_READ,
        );
    }

    /// Transitions all mip levels for compute storage writes (`GENERAL`).
    pub fn prepare_storage(&self, d: &ash::Device, cmd: vk::CommandBuffer) {
        self.transition_all(
            d,
            cmd,
            vk::ImageLayout::GENERAL,
            vk::PipelineStageFlags::COMPUTE_SHADER,
            vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE,
        );
    }
}

impl Drop for Image {
    fn drop(&mut self) {
        let d = self.ctx.device();
        // SAFETY: submissions wait on their fence before resources are dropped.
        unsafe {
            if self.mip_levels > 1 {
                for &mv in &self.mip_views {
                    d.destroy_image_view(mv, None);
                }
            }
            d.destroy_image_view(self.view, None);
            d.destroy_image(self.raw, None);
        }
        if let Some(alloc) = self.alloc.take() {
            let _ = self
                .ctx
                .allocator()
                .lock()
                .unwrap()
                .as_mut()
                .unwrap()
                .free(alloc);
        }
        self.ctx.note_freed(self.memory);
    }
}

pub fn to_vk_format(fmt: TextureFormat) -> vk::Format {
    match fmt {
        TextureFormat::Depth32Float => vk::Format::D32_SFLOAT,
        TextureFormat::Rg32Uint => vk::Format::R32G32_UINT,
        TextureFormat::Rgba16Float => vk::Format::R16G16B16A16_SFLOAT,
        TextureFormat::Rgba32Float => vk::Format::R32G32B32A32_SFLOAT,
        TextureFormat::Rg16Float => vk::Format::R16G16_SFLOAT,
        TextureFormat::R32Uint => vk::Format::R32_UINT,
    }
}

fn graph_usage(fmt: TextureFormat) -> vk::ImageUsageFlags {
    match fmt {
        TextureFormat::Depth32Float => {
            vk::ImageUsageFlags::DEPTH_STENCIL_ATTACHMENT | vk::ImageUsageFlags::SAMPLED
        }
        _ => {
            vk::ImageUsageFlags::COLOR_ATTACHMENT
                | vk::ImageUsageFlags::SAMPLED
                | vk::ImageUsageFlags::STORAGE
                | vk::ImageUsageFlags::TRANSFER_SRC
                | vk::ImageUsageFlags::TRANSFER_DST
        }
    }
}

fn aspect_for(fmt: vk::Format) -> vk::ImageAspectFlags {
    if fmt == vk::Format::D32_SFLOAT {
        vk::ImageAspectFlags::DEPTH
    } else {
        vk::ImageAspectFlags::COLOR
    }
}

fn src_sync_for(old: vk::ImageLayout) -> (vk::PipelineStageFlags, vk::AccessFlags) {
    match old {
        vk::ImageLayout::UNDEFINED => (
            vk::PipelineStageFlags::TOP_OF_PIPE,
            vk::AccessFlags::empty(),
        ),
        vk::ImageLayout::COLOR_ATTACHMENT_OPTIMAL => (
            vk::PipelineStageFlags::COLOR_ATTACHMENT_OUTPUT,
            vk::AccessFlags::COLOR_ATTACHMENT_WRITE,
        ),
        vk::ImageLayout::DEPTH_STENCIL_ATTACHMENT_OPTIMAL => (
            vk::PipelineStageFlags::LATE_FRAGMENT_TESTS,
            vk::AccessFlags::DEPTH_STENCIL_ATTACHMENT_WRITE,
        ),
        vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL => (
            vk::PipelineStageFlags::COMPUTE_SHADER,
            vk::AccessFlags::SHADER_READ,
        ),
        vk::ImageLayout::GENERAL => (
            vk::PipelineStageFlags::COMPUTE_SHADER,
            vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE,
        ),
        vk::ImageLayout::TRANSFER_SRC_OPTIMAL => (
            vk::PipelineStageFlags::TRANSFER,
            vk::AccessFlags::TRANSFER_READ,
        ),
        vk::ImageLayout::TRANSFER_DST_OPTIMAL => (
            vk::PipelineStageFlags::TRANSFER,
            vk::AccessFlags::TRANSFER_WRITE,
        ),
        _ => (
            vk::PipelineStageFlags::ALL_COMMANDS,
            vk::AccessFlags::MEMORY_READ | vk::AccessFlags::MEMORY_WRITE,
        ),
    }
}

/// Emits a full compute/transfer/indirect memory barrier on `cmd`.
pub fn memory_barrier(
    d: &ash::Device,
    cmd: vk::CommandBuffer,
    src_stage: vk::PipelineStageFlags,
    src_access: vk::AccessFlags,
    dst_stage: vk::PipelineStageFlags,
    dst_access: vk::AccessFlags,
) {
    let barrier = vk::MemoryBarrier::default()
        .src_access_mask(src_access)
        .dst_access_mask(dst_access);
    // SAFETY: valid command buffer in recording state.
    unsafe {
        d.cmd_pipeline_barrier(
            cmd,
            src_stage,
            dst_stage,
            vk::DependencyFlags::empty(),
            &[barrier],
            &[],
            &[],
        );
    }
}

/// Copies mip 0 of `src` into mip 0 of `dst` with automatic layout transitions.
pub fn copy_image(d: &ash::Device, cmd: vk::CommandBuffer, src: &Image, dst: &Image) {
    src.transition_all(
        d,
        cmd,
        vk::ImageLayout::TRANSFER_SRC_OPTIMAL,
        vk::PipelineStageFlags::TRANSFER,
        vk::AccessFlags::TRANSFER_READ,
    );
    dst.transition_all(
        d,
        cmd,
        vk::ImageLayout::TRANSFER_DST_OPTIMAL,
        vk::PipelineStageFlags::TRANSFER,
        vk::AccessFlags::TRANSFER_WRITE,
    );
    let region = vk::ImageCopy::default()
        .src_subresource(vk::ImageSubresourceLayers {
            aspect_mask: src.aspect,
            mip_level: 0,
            base_array_layer: 0,
            layer_count: 1,
        })
        .dst_subresource(vk::ImageSubresourceLayers {
            aspect_mask: dst.aspect,
            mip_level: 0,
            base_array_layer: 0,
            layer_count: 1,
        })
        .extent(vk::Extent3D {
            width: src.width.min(dst.width),
            height: src.height.min(dst.height),
            depth: 1,
        });
    // SAFETY: both images outlive the submission and have compatible extents.
    unsafe {
        d.cmd_copy_image(
            cmd,
            src.raw,
            vk::ImageLayout::TRANSFER_SRC_OPTIMAL,
            dst.raw,
            vk::ImageLayout::TRANSFER_DST_OPTIMAL,
            &[region],
        );
    }
}
