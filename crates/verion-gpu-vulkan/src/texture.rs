//! Hardware 2D textures (`R16G16B16A16Sfloat`), GPU mipmap generation via `vkCmdBlitImage`,
//! and Descriptor Set 1 (`textures[1024]`, `linearSampler`) for `TexHeap`.

use std::sync::atomic::Ordering;

use ash::vk;
use gpu_allocator::{
    MemoryLocation,
    vulkan::{Allocation, AllocationCreateDesc, AllocationScheme},
};
use verion_gpu::pack::{MAX_TEXTURES, mip_level_count, pack_rgba16f};
use verion_scene::Scene;

use crate::{
    Error, VulkanContext,
    buffer::{Buffer, bytes_of},
};

struct GpuTexture {
    image: vk::Image,
    view: vk::ImageView,
    alloc: Option<Allocation>,
    memory: u64,
}

/// Uploaded material textures (up to `MAX_TEXTURES`) with their shared sampler and Set 1
/// descriptor set.
pub struct TextureSet {
    ctx: VulkanContext,
    textures: Vec<GpuTexture>,
    sampler: vk::Sampler,
    set_layout: vk::DescriptorSetLayout,
    pool: vk::DescriptorPool,
    pub set: vk::DescriptorSet,
    uploaded_bytes: usize,
}

impl TextureSet {
    /// Creates the Descriptor Set 1 layout matching `shaders/include/tex_heap.slang`.
    /// Allows both compute (Verion PT / Aerion resolve & GI) and fragment (Aerion V-Buffer cutout)
    /// stages so the same `TextureSet` descriptor set binds to both pipelines.
    pub fn create_set_layout(d: &ash::Device) -> Result<vk::DescriptorSetLayout, Error> {
        let stages = vk::ShaderStageFlags::COMPUTE | vk::ShaderStageFlags::FRAGMENT;
        let bindings = [
            vk::DescriptorSetLayoutBinding::default()
                .binding(0)
                .descriptor_type(vk::DescriptorType::SAMPLED_IMAGE)
                .descriptor_count(MAX_TEXTURES as u32)
                .stage_flags(stages),
            vk::DescriptorSetLayoutBinding::default()
                .binding(1)
                .descriptor_type(vk::DescriptorType::SAMPLER)
                .descriptor_count(1)
                .stage_flags(stages),
        ];
        let flags = [
            vk::DescriptorBindingFlags::PARTIALLY_BOUND,
            vk::DescriptorBindingFlags::empty(),
        ];
        let mut binding_flags =
            vk::DescriptorSetLayoutBindingFlagsCreateInfo::default().binding_flags(&flags);
        let info = vk::DescriptorSetLayoutCreateInfo::default()
            .bindings(&bindings)
            .push_next(&mut binding_flags);
        // SAFETY: `bindings` and `flags` live through the call; caller destroys the layout.
        Ok(unsafe { d.create_descriptor_set_layout(&info, None)? })
    }

    pub fn from_scene(
        ctx: &VulkanContext,
        scene: &Scene,
        texture_images: &[usize],
    ) -> Result<Self, Error> {
        if texture_images.len() > MAX_TEXTURES {
            return Err(Error::Scene(format!(
                "scene exceeds {MAX_TEXTURES} material textures"
            )));
        }
        let d = &ctx.0.device;
        // SAFETY: destroyed in `Drop` (or on error paths below).
        let sampler = unsafe {
            d.create_sampler(
                &vk::SamplerCreateInfo::default()
                    .mag_filter(vk::Filter::LINEAR)
                    .min_filter(vk::Filter::LINEAR)
                    .mipmap_mode(vk::SamplerMipmapMode::LINEAR)
                    .address_mode_u(vk::SamplerAddressMode::REPEAT)
                    .address_mode_v(vk::SamplerAddressMode::REPEAT)
                    .address_mode_w(vk::SamplerAddressMode::REPEAT)
                    .max_lod(vk::LOD_CLAMP_NONE),
                None,
            )?
        };
        let set_layout = match Self::create_set_layout(d) {
            Ok(l) => l,
            Err(e) => {
                // SAFETY: `sampler` was created above and is not in use.
                unsafe { d.destroy_sampler(sampler, None) };
                return Err(e);
            }
        };
        let pool_sizes = [
            vk::DescriptorPoolSize::default()
                .ty(vk::DescriptorType::SAMPLED_IMAGE)
                .descriptor_count(MAX_TEXTURES as u32),
            vk::DescriptorPoolSize::default()
                .ty(vk::DescriptorType::SAMPLER)
                .descriptor_count(1),
        ];
        let pool = match unsafe {
            d.create_descriptor_pool(
                &vk::DescriptorPoolCreateInfo::default()
                    .max_sets(1)
                    .pool_sizes(&pool_sizes),
                None,
            )
        } {
            Ok(p) => p,
            Err(e) => {
                // SAFETY: handles created above are not in use.
                unsafe {
                    d.destroy_descriptor_set_layout(set_layout, None);
                    d.destroy_sampler(sampler, None);
                }
                return Err(e.into());
            }
        };
        let layouts = [set_layout];
        let set = match unsafe {
            d.allocate_descriptor_sets(
                &vk::DescriptorSetAllocateInfo::default()
                    .descriptor_pool(pool)
                    .set_layouts(&layouts),
            )
        } {
            Ok(s) => s[0],
            Err(e) => {
                // SAFETY: handles created above are not in use.
                unsafe {
                    d.destroy_descriptor_pool(pool, None);
                    d.destroy_descriptor_set_layout(set_layout, None);
                    d.destroy_sampler(sampler, None);
                }
                return Err(e.into());
            }
        };

        let mut tex_set = Self {
            ctx: ctx.clone(),
            textures: Vec::with_capacity(texture_images.len()),
            sampler,
            set_layout,
            pool,
            set,
            uploaded_bytes: 0,
        };

        struct PendingUpload {
            staging: Buffer,
            image: vk::Image,
            width: u32,
            height: u32,
            levels: u32,
        }
        let mut pending = Vec::with_capacity(texture_images.len());

        for &img_idx in texture_images {
            let image_data = scene
                .images()
                .get(img_idx)
                .ok_or_else(|| Error::Scene("material refers to a missing image".into()))?;
            let (w, h) = (image_data.width(), image_data.height());
            let levels = mip_level_count(w, h);
            // SAFETY: destroyed in `TextureSet::drop` on any early error or drop.
            let vk_image = unsafe {
                d.create_image(
                    &vk::ImageCreateInfo::default()
                        .image_type(vk::ImageType::TYPE_2D)
                        .format(vk::Format::R16G16B16A16_SFLOAT)
                        .extent(vk::Extent3D {
                            width: w,
                            height: h,
                            depth: 1,
                        })
                        .mip_levels(levels)
                        .array_layers(1)
                        .samples(vk::SampleCountFlags::TYPE_1)
                        .tiling(vk::ImageTiling::OPTIMAL)
                        .usage(
                            vk::ImageUsageFlags::TRANSFER_DST
                                | vk::ImageUsageFlags::TRANSFER_SRC
                                | vk::ImageUsageFlags::SAMPLED,
                        )
                        .sharing_mode(vk::SharingMode::EXCLUSIVE)
                        .initial_layout(vk::ImageLayout::UNDEFINED),
                    None,
                )?
            };
            // SAFETY: `vk_image` was just created.
            let req = unsafe { d.get_image_memory_requirements(vk_image) };
            if let Err(e) = ctx.check_fits(req.size) {
                // SAFETY: `vk_image` has no bound memory yet.
                unsafe { d.destroy_image(vk_image, None) };
                return Err(e);
            }
            let alloc =
                ctx.0
                    .allocator
                    .lock()
                    .unwrap()
                    .as_mut()
                    .unwrap()
                    .allocate(&AllocationCreateDesc {
                        name: "texture 2d",
                        requirements: req,
                        location: MemoryLocation::GpuOnly,
                        linear: false,
                        allocation_scheme: AllocationScheme::GpuAllocatorManaged,
                    });
            let Ok(alloc) = alloc else {
                // SAFETY: `vk_image` has no bound memory yet.
                unsafe { d.destroy_image(vk_image, None) };
                return Err(Error::Resource("texture 2d"));
            };
            // SAFETY: memory matches `req`.
            if let Err(e) = unsafe { d.bind_image_memory(vk_image, alloc.memory(), alloc.offset()) }
            {
                // SAFETY: `vk_image` is destroyed and `alloc` freed on bind failure.
                unsafe { d.destroy_image(vk_image, None) };
                let _ = ctx
                    .0
                    .allocator
                    .lock()
                    .unwrap()
                    .as_mut()
                    .unwrap()
                    .free(alloc);
                return Err(e.into());
            }
            ctx.0.allocated.fetch_add(req.size, Ordering::Relaxed);

            // SAFETY: `vk_image` has `R16G16B16A16_SFLOAT` and `levels` mip levels.
            let view = unsafe {
                d.create_image_view(
                    &vk::ImageViewCreateInfo::default()
                        .image(vk_image)
                        .view_type(vk::ImageViewType::TYPE_2D)
                        .format(vk::Format::R16G16B16A16_SFLOAT)
                        .subresource_range(vk::ImageSubresourceRange {
                            aspect_mask: vk::ImageAspectFlags::COLOR,
                            base_mip_level: 0,
                            level_count: levels,
                            base_array_layer: 0,
                            layer_count: 1,
                        }),
                    None,
                )
            };
            let view = match view {
                Ok(v) => v,
                Err(e) => {
                    tex_set.textures.push(GpuTexture {
                        image: vk_image,
                        view: vk::ImageView::null(),
                        alloc: Some(alloc),
                        memory: req.size,
                    });
                    return Err(e.into());
                }
            };
            tex_set.textures.push(GpuTexture {
                image: vk_image,
                view,
                alloc: Some(alloc),
                memory: req.size,
            });

            let rgba = pack_rgba16f(image_data);
            let bytes = bytes_of(&rgba);
            let mut staging = Buffer::new(
                ctx,
                bytes.len() as u64,
                vk::BufferUsageFlags::TRANSFER_SRC,
                MemoryLocation::CpuToGpu,
                "texture staging",
            )?;
            staging.mapped()[..bytes.len()].copy_from_slice(bytes);
            ctx.note_upload(bytes.len() as u64);
            tex_set.uploaded_bytes += bytes.len();
            pending.push(PendingUpload {
                staging,
                image: vk_image,
                width: w,
                height: h,
                levels,
            });
        }

        if !pending.is_empty() {
            ctx.submit(|d, cmd| {
                // SAFETY: all images, staging buffers and barriers are valid through this waited submission.
                unsafe {
                    for p in &pending {
                        let barrier = vk::ImageMemoryBarrier::default()
                            .image(p.image)
                            .old_layout(vk::ImageLayout::UNDEFINED)
                            .new_layout(vk::ImageLayout::TRANSFER_DST_OPTIMAL)
                            .src_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                            .dst_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                            .src_access_mask(vk::AccessFlags::empty())
                            .dst_access_mask(vk::AccessFlags::TRANSFER_WRITE)
                            .subresource_range(vk::ImageSubresourceRange {
                                aspect_mask: vk::ImageAspectFlags::COLOR,
                                base_mip_level: 0,
                                level_count: p.levels,
                                base_array_layer: 0,
                                layer_count: 1,
                            });
                        d.cmd_pipeline_barrier(
                            cmd,
                            vk::PipelineStageFlags::TOP_OF_PIPE,
                            vk::PipelineStageFlags::TRANSFER,
                            vk::DependencyFlags::empty(),
                            &[],
                            &[],
                            &[barrier],
                        );
                        let copy = vk::BufferImageCopy::default()
                            .image_subresource(vk::ImageSubresourceLayers {
                                aspect_mask: vk::ImageAspectFlags::COLOR,
                                mip_level: 0,
                                base_array_layer: 0,
                                layer_count: 1,
                            })
                            .image_extent(vk::Extent3D {
                                width: p.width,
                                height: p.height,
                                depth: 1,
                            });
                        d.cmd_copy_buffer_to_image(
                            cmd,
                            p.staging.raw,
                            p.image,
                            vk::ImageLayout::TRANSFER_DST_OPTIMAL,
                            &[copy],
                        );

                        let mut mw = p.width as i32;
                        let mut mh = p.height as i32;
                        for level in 1..p.levels {
                            let to_src = vk::ImageMemoryBarrier::default()
                                .image(p.image)
                                .old_layout(vk::ImageLayout::TRANSFER_DST_OPTIMAL)
                                .new_layout(vk::ImageLayout::TRANSFER_SRC_OPTIMAL)
                                .src_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                                .dst_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                                .src_access_mask(vk::AccessFlags::TRANSFER_WRITE)
                                .dst_access_mask(vk::AccessFlags::TRANSFER_READ)
                                .subresource_range(vk::ImageSubresourceRange {
                                    aspect_mask: vk::ImageAspectFlags::COLOR,
                                    base_mip_level: level - 1,
                                    level_count: 1,
                                    base_array_layer: 0,
                                    layer_count: 1,
                                });
                            d.cmd_pipeline_barrier(
                                cmd,
                                vk::PipelineStageFlags::TRANSFER,
                                vk::PipelineStageFlags::TRANSFER,
                                vk::DependencyFlags::empty(),
                                &[],
                                &[],
                                &[to_src],
                            );
                            let nw = (mw / 2).max(1);
                            let nh = (mh / 2).max(1);
                            let blit = vk::ImageBlit::default()
                                .src_subresource(vk::ImageSubresourceLayers {
                                    aspect_mask: vk::ImageAspectFlags::COLOR,
                                    mip_level: level - 1,
                                    base_array_layer: 0,
                                    layer_count: 1,
                                })
                                .src_offsets([
                                    vk::Offset3D { x: 0, y: 0, z: 0 },
                                    vk::Offset3D { x: mw, y: mh, z: 1 },
                                ])
                                .dst_subresource(vk::ImageSubresourceLayers {
                                    aspect_mask: vk::ImageAspectFlags::COLOR,
                                    mip_level: level,
                                    base_array_layer: 0,
                                    layer_count: 1,
                                })
                                .dst_offsets([
                                    vk::Offset3D { x: 0, y: 0, z: 0 },
                                    vk::Offset3D { x: nw, y: nh, z: 1 },
                                ]);
                            d.cmd_blit_image(
                                cmd,
                                p.image,
                                vk::ImageLayout::TRANSFER_SRC_OPTIMAL,
                                p.image,
                                vk::ImageLayout::TRANSFER_DST_OPTIMAL,
                                &[blit],
                                vk::Filter::LINEAR,
                            );
                            let to_read = vk::ImageMemoryBarrier::default()
                                .image(p.image)
                                .old_layout(vk::ImageLayout::TRANSFER_SRC_OPTIMAL)
                                .new_layout(vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL)
                                .src_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                                .dst_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                                .src_access_mask(vk::AccessFlags::TRANSFER_READ)
                                .dst_access_mask(vk::AccessFlags::SHADER_READ)
                                .subresource_range(vk::ImageSubresourceRange {
                                    aspect_mask: vk::ImageAspectFlags::COLOR,
                                    base_mip_level: level - 1,
                                    level_count: 1,
                                    base_array_layer: 0,
                                    layer_count: 1,
                                });
                            d.cmd_pipeline_barrier(
                                cmd,
                                vk::PipelineStageFlags::TRANSFER,
                                vk::PipelineStageFlags::COMPUTE_SHADER,
                                vk::DependencyFlags::empty(),
                                &[],
                                &[],
                                &[to_read],
                            );
                            mw = nw;
                            mh = nh;
                        }
                        let last_to_read = vk::ImageMemoryBarrier::default()
                            .image(p.image)
                            .old_layout(vk::ImageLayout::TRANSFER_DST_OPTIMAL)
                            .new_layout(vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL)
                            .src_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                            .dst_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
                            .src_access_mask(vk::AccessFlags::TRANSFER_WRITE)
                            .dst_access_mask(vk::AccessFlags::SHADER_READ)
                            .subresource_range(vk::ImageSubresourceRange {
                                aspect_mask: vk::ImageAspectFlags::COLOR,
                                base_mip_level: p.levels - 1,
                                level_count: 1,
                                base_array_layer: 0,
                                layer_count: 1,
                            });
                        d.cmd_pipeline_barrier(
                            cmd,
                            vk::PipelineStageFlags::TRANSFER,
                            vk::PipelineStageFlags::COMPUTE_SHADER,
                            vk::DependencyFlags::empty(),
                            &[],
                            &[],
                            &[last_to_read],
                        );
                    }
                }
            })?;
        }

        let image_infos: Vec<vk::DescriptorImageInfo> = tex_set
            .textures
            .iter()
            .map(|t| {
                vk::DescriptorImageInfo::default()
                    .image_view(t.view)
                    .image_layout(vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL)
            })
            .collect();
        let sampler_info = [vk::DescriptorImageInfo::default().sampler(tex_set.sampler)];
        let mut writes = Vec::with_capacity(2);
        if !image_infos.is_empty() {
            writes.push(
                vk::WriteDescriptorSet::default()
                    .dst_set(tex_set.set)
                    .dst_binding(0)
                    .descriptor_type(vk::DescriptorType::SAMPLED_IMAGE)
                    .image_info(&image_infos),
            );
        }
        writes.push(
            vk::WriteDescriptorSet::default()
                .dst_set(tex_set.set)
                .dst_binding(1)
                .descriptor_type(vk::DescriptorType::SAMPLER)
                .image_info(&sampler_info),
        );
        // SAFETY: `writes` and its infos are valid and `tex_set.set` is allocated from `tex_set.pool`.
        unsafe { d.update_descriptor_sets(&writes, &[]) };

        Ok(tex_set)
    }

    pub fn uploaded_bytes(&self) -> usize {
        self.uploaded_bytes
    }
}

impl Drop for TextureSet {
    fn drop(&mut self) {
        let d = &self.ctx.0.device;
        // SAFETY: submissions using these resources wait before returning.
        unsafe {
            d.destroy_descriptor_pool(self.pool, None);
            d.destroy_descriptor_set_layout(self.set_layout, None);
            d.destroy_sampler(self.sampler, None);
            for t in &mut self.textures {
                if t.view != vk::ImageView::null() {
                    d.destroy_image_view(t.view, None);
                }
                d.destroy_image(t.image, None);
                if let Some(a) = t.alloc.take() {
                    let _ = self
                        .ctx
                        .0
                        .allocator
                        .lock()
                        .unwrap()
                        .as_mut()
                        .unwrap()
                        .free(a);
                }
                self.ctx.0.allocated.fetch_sub(t.memory, Ordering::Relaxed);
            }
        }
    }
}
