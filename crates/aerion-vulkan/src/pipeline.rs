//! Vulkan Compute and V-Buffer Graphics pipelines built directly from SPIR-V reflection, plus a
//! per-frame resettable descriptor pool.

use ash::vk;
use verion_gpu_vulkan::{
    Error, TextureSet, VulkanContext,
    reflect::{self, Binding, Kind},
};

/// A compute pipeline whose Descriptor Set 0 layout is derived from its SPIR-V bindings.
pub struct ComputePipeline {
    ctx: VulkanContext,
    pub bindings: Vec<Binding>,
    pub set0_layout: vk::DescriptorSetLayout,
    set1_layout: Option<vk::DescriptorSetLayout>,
    pub has_set1: bool,
    pub layout: vk::PipelineLayout,
    pub raw: vk::Pipeline,
}

impl ComputePipeline {
    pub fn new(
        ctx: &VulkanContext,
        name: &str,
        spv: &[u8],
        spec_u32: &[(u32, u32)],
    ) -> Result<Self, Error> {
        let bindings = reflect::bindings(spv).map_err(|e| Error::Shader(format!("{name}: {e}")))?;
        let words = reflect::words(spv);
        let d = ctx.device();
        let set0_bindings: Vec<_> = bindings
            .iter()
            .filter(|b| b.set == 0)
            .map(|b| {
                vk::DescriptorSetLayoutBinding::default()
                    .binding(b.binding)
                    .descriptor_count(b.count)
                    .stage_flags(vk::ShaderStageFlags::COMPUTE)
                    .descriptor_type(descriptor_type(b.kind))
            })
            .collect();
        let has_set1 = bindings.iter().any(|b| b.set == 1);
        // SAFETY: every Vulkan object is destroyed in `Drop` or on error paths.
        unsafe {
            let set0_layout = d.create_descriptor_set_layout(
                &vk::DescriptorSetLayoutCreateInfo::default().bindings(&set0_bindings),
                None,
            )?;
            let set1_layout = if has_set1 {
                Some(TextureSet::create_set_layout(d).inspect_err(|_| {
                    d.destroy_descriptor_set_layout(set0_layout, None);
                })?)
            } else {
                None
            };
            let mut sets = vec![set0_layout];
            if let Some(l1) = set1_layout {
                sets.push(l1);
            }
            let layout = d
                .create_pipeline_layout(
                    &vk::PipelineLayoutCreateInfo::default().set_layouts(&sets),
                    None,
                )
                .inspect_err(|_| {
                    if let Some(l1) = set1_layout {
                        d.destroy_descriptor_set_layout(l1, None);
                    }
                    d.destroy_descriptor_set_layout(set0_layout, None);
                })?;
            let module = d
                .create_shader_module(&vk::ShaderModuleCreateInfo::default().code(&words), None)
                .inspect_err(|_| {
                    d.destroy_pipeline_layout(layout, None);
                    if let Some(l1) = set1_layout {
                        d.destroy_descriptor_set_layout(l1, None);
                    }
                    d.destroy_descriptor_set_layout(set0_layout, None);
                })?;

            let mut entries = Vec::with_capacity(spec_u32.len());
            let mut data = Vec::with_capacity(spec_u32.len() * 4);
            for (idx, &(id, val)) in spec_u32.iter().enumerate() {
                entries.push(
                    vk::SpecializationMapEntry::default()
                        .constant_id(id)
                        .offset((idx * 4) as u32)
                        .size(4),
                );
                data.extend_from_slice(&val.to_ne_bytes());
            }
            let spec = vk::SpecializationInfo::default()
                .map_entries(&entries)
                .data(&data);
            let mut stage = vk::PipelineShaderStageCreateInfo::default()
                .stage(vk::ShaderStageFlags::COMPUTE)
                .module(module)
                .name(c"main");
            if !entries.is_empty() {
                stage = stage.specialization_info(&spec);
            }
            let made = d.create_compute_pipelines(
                vk::PipelineCache::null(),
                &[vk::ComputePipelineCreateInfo::default()
                    .stage(stage)
                    .layout(layout)],
                None,
            );
            d.destroy_shader_module(module, None);
            match made {
                Ok(p) => Ok(Self {
                    ctx: ctx.clone(),
                    bindings,
                    set0_layout,
                    set1_layout,
                    has_set1,
                    layout,
                    raw: p[0],
                }),
                Err((_, e)) => {
                    d.destroy_pipeline_layout(layout, None);
                    if let Some(l1) = set1_layout {
                        d.destroy_descriptor_set_layout(l1, None);
                    }
                    d.destroy_descriptor_set_layout(set0_layout, None);
                    Err(Error::Shader(format!("{name}: {e}")))
                }
            }
        }
    }
}

impl Drop for ComputePipeline {
    fn drop(&mut self) {
        let d = self.ctx.device();
        // SAFETY: submissions wait on their fence before pipelines are dropped.
        unsafe {
            d.destroy_pipeline(self.raw, None);
            d.destroy_pipeline_layout(self.layout, None);
            if let Some(l1) = self.set1_layout {
                d.destroy_descriptor_set_layout(l1, None);
            }
            d.destroy_descriptor_set_layout(self.set0_layout, None);
        }
    }
}

/// Graphics pipeline and static `VkRenderPass` for the Visibility Buffer (`RG32Uint` + `D32_SFLOAT`).
pub struct VBufferPipeline {
    ctx: VulkanContext,
    pub bindings: Vec<Binding>,
    pub set0_layout: vk::DescriptorSetLayout,
    set1_layout: vk::DescriptorSetLayout,
    pub layout: vk::PipelineLayout,
    pub render_pass: vk::RenderPass,
    pub raw: vk::Pipeline,
}

impl VBufferPipeline {
    pub fn new(ctx: &VulkanContext, spv: &[u8]) -> Result<Self, Error> {
        let bindings =
            reflect::bindings(spv).map_err(|e| Error::Shader(format!("vbuffer: {e}")))?;
        let words = reflect::words(spv);
        let d = ctx.device();
        let stages = vk::ShaderStageFlags::VERTEX | vk::ShaderStageFlags::FRAGMENT;
        let set0_bindings: Vec<_> = bindings
            .iter()
            .filter(|b| b.set == 0)
            .map(|b| {
                vk::DescriptorSetLayoutBinding::default()
                    .binding(b.binding)
                    .descriptor_count(b.count)
                    .stage_flags(stages)
                    .descriptor_type(descriptor_type(b.kind))
            })
            .collect();

        // SAFETY: every Vulkan object is destroyed in `Drop` or on error paths.
        unsafe {
            let set0_layout = d.create_descriptor_set_layout(
                &vk::DescriptorSetLayoutCreateInfo::default().bindings(&set0_bindings),
                None,
            )?;
            let set1_layout = TextureSet::create_set_layout(d).inspect_err(|_| {
                d.destroy_descriptor_set_layout(set0_layout, None);
            })?;
            let sets = [set0_layout, set1_layout];
            let layout = d
                .create_pipeline_layout(
                    &vk::PipelineLayoutCreateInfo::default().set_layouts(&sets),
                    None,
                )
                .inspect_err(|_| {
                    d.destroy_descriptor_set_layout(set1_layout, None);
                    d.destroy_descriptor_set_layout(set0_layout, None);
                })?;

            // Attachment 0: RG32Uint V-Buffer; Attachment 1: D32_SFLOAT Depth.
            let attachments = [
                vk::AttachmentDescription::default()
                    .format(vk::Format::R32G32_UINT)
                    .samples(vk::SampleCountFlags::TYPE_1)
                    .load_op(vk::AttachmentLoadOp::CLEAR)
                    .store_op(vk::AttachmentStoreOp::STORE)
                    .stencil_load_op(vk::AttachmentLoadOp::DONT_CARE)
                    .stencil_store_op(vk::AttachmentStoreOp::DONT_CARE)
                    .initial_layout(vk::ImageLayout::UNDEFINED)
                    .final_layout(vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL),
                vk::AttachmentDescription::default()
                    .format(vk::Format::D32_SFLOAT)
                    .samples(vk::SampleCountFlags::TYPE_1)
                    .load_op(vk::AttachmentLoadOp::CLEAR)
                    .store_op(vk::AttachmentStoreOp::STORE)
                    .stencil_load_op(vk::AttachmentLoadOp::DONT_CARE)
                    .stencil_store_op(vk::AttachmentStoreOp::DONT_CARE)
                    .initial_layout(vk::ImageLayout::UNDEFINED)
                    .final_layout(vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL),
            ];
            let color_ref = [vk::AttachmentReference::default()
                .attachment(0)
                .layout(vk::ImageLayout::COLOR_ATTACHMENT_OPTIMAL)];
            let depth_ref = vk::AttachmentReference::default()
                .attachment(1)
                .layout(vk::ImageLayout::DEPTH_STENCIL_ATTACHMENT_OPTIMAL);
            let subpass = [vk::SubpassDescription::default()
                .pipeline_bind_point(vk::PipelineBindPoint::GRAPHICS)
                .color_attachments(&color_ref)
                .depth_stencil_attachment(&depth_ref)];
            let deps = [
                vk::SubpassDependency::default()
                    .src_subpass(vk::SUBPASS_EXTERNAL)
                    .dst_subpass(0)
                    .src_stage_mask(
                        vk::PipelineStageFlags::COMPUTE_SHADER
                            | vk::PipelineStageFlags::COLOR_ATTACHMENT_OUTPUT
                            | vk::PipelineStageFlags::EARLY_FRAGMENT_TESTS,
                    )
                    .dst_stage_mask(
                        vk::PipelineStageFlags::COLOR_ATTACHMENT_OUTPUT
                            | vk::PipelineStageFlags::EARLY_FRAGMENT_TESTS,
                    )
                    .src_access_mask(vk::AccessFlags::SHADER_READ)
                    .dst_access_mask(
                        vk::AccessFlags::COLOR_ATTACHMENT_WRITE
                            | vk::AccessFlags::DEPTH_STENCIL_ATTACHMENT_WRITE,
                    ),
                vk::SubpassDependency::default()
                    .src_subpass(0)
                    .dst_subpass(vk::SUBPASS_EXTERNAL)
                    .src_stage_mask(
                        vk::PipelineStageFlags::COLOR_ATTACHMENT_OUTPUT
                            | vk::PipelineStageFlags::LATE_FRAGMENT_TESTS,
                    )
                    .dst_stage_mask(vk::PipelineStageFlags::COMPUTE_SHADER)
                    .src_access_mask(
                        vk::AccessFlags::COLOR_ATTACHMENT_WRITE
                            | vk::AccessFlags::DEPTH_STENCIL_ATTACHMENT_WRITE,
                    )
                    .dst_access_mask(vk::AccessFlags::SHADER_READ),
            ];
            let render_pass = d
                .create_render_pass(
                    &vk::RenderPassCreateInfo::default()
                        .attachments(&attachments)
                        .subpasses(&subpass)
                        .dependencies(&deps),
                    None,
                )
                .inspect_err(|_| {
                    d.destroy_pipeline_layout(layout, None);
                    d.destroy_descriptor_set_layout(set1_layout, None);
                    d.destroy_descriptor_set_layout(set0_layout, None);
                })?;

            let module = d
                .create_shader_module(&vk::ShaderModuleCreateInfo::default().code(&words), None)
                .inspect_err(|_| {
                    d.destroy_render_pass(render_pass, None);
                    d.destroy_pipeline_layout(layout, None);
                    d.destroy_descriptor_set_layout(set1_layout, None);
                    d.destroy_descriptor_set_layout(set0_layout, None);
                })?;

            let shader_stages = [
                vk::PipelineShaderStageCreateInfo::default()
                    .stage(vk::ShaderStageFlags::VERTEX)
                    .module(module)
                    .name(c"vsMain"),
                vk::PipelineShaderStageCreateInfo::default()
                    .stage(vk::ShaderStageFlags::FRAGMENT)
                    .module(module)
                    .name(c"fsMain"),
            ];
            let vertex_input = vk::PipelineVertexInputStateCreateInfo::default();
            let input_assembly = vk::PipelineInputAssemblyStateCreateInfo::default()
                .topology(vk::PrimitiveTopology::TRIANGLE_LIST);
            let viewport_state = vk::PipelineViewportStateCreateInfo::default()
                .viewport_count(1)
                .scissor_count(1);
            let raster = vk::PipelineRasterizationStateCreateInfo::default()
                .polygon_mode(vk::PolygonMode::FILL)
                .cull_mode(vk::CullModeFlags::NONE)
                .front_face(vk::FrontFace::COUNTER_CLOCKWISE)
                .line_width(1.0);
            let multisample = vk::PipelineMultisampleStateCreateInfo::default()
                .rasterization_samples(vk::SampleCountFlags::TYPE_1);
            let depth_stencil = vk::PipelineDepthStencilStateCreateInfo::default()
                .depth_test_enable(true)
                .depth_write_enable(true)
                .depth_compare_op(vk::CompareOp::LESS);
            let blend_att = [vk::PipelineColorBlendAttachmentState::default()
                .blend_enable(false)
                .color_write_mask(vk::ColorComponentFlags::RGBA)];
            let color_blend =
                vk::PipelineColorBlendStateCreateInfo::default().attachments(&blend_att);
            let dyn_states = [vk::DynamicState::VIEWPORT, vk::DynamicState::SCISSOR];
            let dynamic = vk::PipelineDynamicStateCreateInfo::default().dynamic_states(&dyn_states);

            let made = d.create_graphics_pipelines(
                vk::PipelineCache::null(),
                &[vk::GraphicsPipelineCreateInfo::default()
                    .stages(&shader_stages)
                    .vertex_input_state(&vertex_input)
                    .input_assembly_state(&input_assembly)
                    .viewport_state(&viewport_state)
                    .rasterization_state(&raster)
                    .multisample_state(&multisample)
                    .depth_stencil_state(&depth_stencil)
                    .color_blend_state(&color_blend)
                    .dynamic_state(&dynamic)
                    .layout(layout)
                    .render_pass(render_pass)
                    .subpass(0)],
                None,
            );
            d.destroy_shader_module(module, None);
            match made {
                Ok(p) => Ok(Self {
                    ctx: ctx.clone(),
                    bindings,
                    set0_layout,
                    set1_layout,
                    layout,
                    render_pass,
                    raw: p[0],
                }),
                Err((_, e)) => {
                    d.destroy_render_pass(render_pass, None);
                    d.destroy_pipeline_layout(layout, None);
                    d.destroy_descriptor_set_layout(set1_layout, None);
                    d.destroy_descriptor_set_layout(set0_layout, None);
                    Err(Error::Shader(format!("vbuffer graphics pipeline: {e}")))
                }
            }
        }
    }
}

impl Drop for VBufferPipeline {
    fn drop(&mut self) {
        let d = self.ctx.device();
        // SAFETY: submissions wait on their fence before pipelines are dropped.
        unsafe {
            d.destroy_pipeline(self.raw, None);
            d.destroy_render_pass(self.render_pass, None);
            d.destroy_pipeline_layout(self.layout, None);
            d.destroy_descriptor_set_layout(self.set1_layout, None);
            d.destroy_descriptor_set_layout(self.set0_layout, None);
        }
    }
}

/// Resource bound to one Descriptor Set 0 slot.
#[derive(Clone, Copy)]
pub enum Res {
    Accel(vk::AccelerationStructureKHR),
    Buffer(vk::Buffer),
    Uniform(vk::Buffer),
    SampledImage(vk::ImageView),
    StorageImage(vk::ImageView),
}

/// Per-frame resettable descriptor pool used for all Set 0 bindings across Aerion's passes.
pub struct FrameDescriptors {
    ctx: VulkanContext,
    pool: vk::DescriptorPool,
}

impl FrameDescriptors {
    pub fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        let per = |ty, n| vk::DescriptorPoolSize::default().ty(ty).descriptor_count(n);
        let sizes = [
            per(vk::DescriptorType::STORAGE_BUFFER, 2048),
            per(vk::DescriptorType::UNIFORM_BUFFER, 64),
            per(vk::DescriptorType::SAMPLED_IMAGE, 512),
            per(vk::DescriptorType::STORAGE_IMAGE, 256),
            per(vk::DescriptorType::ACCELERATION_STRUCTURE_KHR, 64),
        ];
        // SAFETY: destroyed in `Drop`.
        let pool = unsafe {
            ctx.device().create_descriptor_pool(
                &vk::DescriptorPoolCreateInfo::default()
                    .max_sets(128)
                    .pool_sizes(&sizes),
                None,
            )?
        };
        Ok(Self {
            ctx: ctx.clone(),
            pool,
        })
    }

    pub fn reset(&self) -> Result<(), Error> {
        // SAFETY: previous frame submission waited on its fence.
        unsafe {
            self.ctx
                .device()
                .reset_descriptor_pool(self.pool, vk::DescriptorPoolResetFlags::empty())?;
        }
        Ok(())
    }

    pub fn allocate_set(
        &self,
        bindings: &[Binding],
        layout: vk::DescriptorSetLayout,
        resources: &[(u32, Res)],
    ) -> Result<vk::DescriptorSet, Error> {
        let d = self.ctx.device();
        let layouts = [layout];
        // SAFETY: pool and layout are alive; descriptor infos live through each update call.
        unsafe {
            let set = d.allocate_descriptor_sets(
                &vk::DescriptorSetAllocateInfo::default()
                    .descriptor_pool(self.pool)
                    .set_layouts(&layouts),
            )?[0];
            for b in bindings.iter().filter(|b| b.set == 0) {
                let res = resources
                    .iter()
                    .find(|(n, _)| *n == b.binding)
                    .ok_or_else(|| {
                        Error::Shader(format!("Aerion binding {} has no resource", b.binding))
                    })?
                    .1;
                let write = vk::WriteDescriptorSet::default()
                    .dst_set(set)
                    .dst_binding(b.binding)
                    .descriptor_type(descriptor_type(b.kind));
                match res {
                    Res::Accel(handle) => {
                        let handles = [handle];
                        let mut info = vk::WriteDescriptorSetAccelerationStructureKHR::default()
                            .acceleration_structures(&handles);
                        let mut write = write.push_next(&mut info);
                        write.descriptor_count = 1;
                        d.update_descriptor_sets(&[write], &[]);
                    }
                    Res::Buffer(buf) | Res::Uniform(buf) => {
                        let info = [vk::DescriptorBufferInfo {
                            buffer: buf,
                            offset: 0,
                            range: vk::WHOLE_SIZE,
                        }];
                        d.update_descriptor_sets(&[write.buffer_info(&info)], &[]);
                    }
                    Res::SampledImage(view) => {
                        let info = [vk::DescriptorImageInfo {
                            sampler: vk::Sampler::null(),
                            image_view: view,
                            image_layout: vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL,
                        }];
                        d.update_descriptor_sets(&[write.image_info(&info)], &[]);
                    }
                    Res::StorageImage(view) => {
                        let info = [vk::DescriptorImageInfo {
                            sampler: vk::Sampler::null(),
                            image_view: view,
                            image_layout: vk::ImageLayout::GENERAL,
                        }];
                        d.update_descriptor_sets(&[write.image_info(&info)], &[]);
                    }
                }
            }
            Ok(set)
        }
    }
}

impl Drop for FrameDescriptors {
    fn drop(&mut self) {
        // SAFETY: submissions wait on their fence before pool is dropped.
        unsafe { self.ctx.device().destroy_descriptor_pool(self.pool, None) };
    }
}

fn descriptor_type(kind: Kind) -> vk::DescriptorType {
    match kind {
        Kind::AccelerationStructure => vk::DescriptorType::ACCELERATION_STRUCTURE_KHR,
        Kind::UniformBuffer => vk::DescriptorType::UNIFORM_BUFFER,
        Kind::StorageBuffer => vk::DescriptorType::STORAGE_BUFFER,
        Kind::SampledImage => vk::DescriptorType::SAMPLED_IMAGE,
        Kind::StorageImage => vk::DescriptorType::STORAGE_IMAGE,
        Kind::Sampler => vk::DescriptorType::SAMPLER,
    }
}
