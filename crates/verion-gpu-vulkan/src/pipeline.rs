//! Compute pipelines whose descriptor set layout comes from the shader's own SPIR-V, and the
//! descriptor sets that bind buffers to them.

use ash::vk;

use crate::{
    Error, VulkanContext,
    buffer::Buffer,
    reflect::{self, Binding, Kind},
    texture::TextureSet,
};

/// Binding of the parameter block in the path tracer's kernels. It is a dynamic storage buffer:
/// every dispatch of one command buffer reads its own slice, so a whole accumulation is recorded
/// at once (Metal re-sends the block with `setBytes`).
pub const PARAMS_BINDING: u32 = 6;

pub struct Pipeline {
    ctx: VulkanContext,
    pub bindings: Vec<Binding>,
    dynamic: Vec<u32>,
    set_layout: vk::DescriptorSetLayout,
    set1_layout: Option<vk::DescriptorSetLayout>,
    pub has_set1: bool,
    pub layout: vk::PipelineLayout,
    pub raw: vk::Pipeline,
}

impl Pipeline {
    /// `dynamic` names the binding read through a dynamic offset, if any. `restir` is the
    /// specialization constant `restirCompiled` (id 0) of `pt_core.slang`; kernels without it ignore it.
    pub fn new(
        ctx: &VulkanContext,
        name: &str,
        spv: &[u8],
        dynamic: Option<u32>,
        restir: bool,
        sss: bool,
        lighting: bool,
    ) -> Result<Self, Error> {
        let dyn_slice: &[u32] = match &dynamic {
            Some(b) => std::slice::from_ref(b),
            None => &[],
        };
        Self::new_with_dynamic(ctx, name, spv, dyn_slice, restir, sss, lighting)
    }

    /// Like `new`, supporting multiple dynamic storage-buffer bindings (sorted ascending for
    /// `vkCmdBindDescriptorSets` dynamic offsets).
    pub fn new_with_dynamic(
        ctx: &VulkanContext,
        name: &str,
        spv: &[u8],
        dynamic: &[u32],
        restir: bool,
        sss: bool,
        lighting: bool,
    ) -> Result<Self, Error> {
        let bindings = reflect::bindings(spv).map_err(|e| Error::Shader(format!("{name}: {e}")))?;
        let words = reflect::words(spv);
        let d = &ctx.0.device;
        let set0_bindings: Vec<_> = bindings
            .iter()
            .filter(|b| b.set == 0)
            .map(|b| {
                vk::DescriptorSetLayoutBinding::default()
                    .binding(b.binding)
                    .descriptor_count(b.count)
                    .stage_flags(vk::ShaderStageFlags::COMPUTE)
                    .descriptor_type(descriptor_type(*b, dynamic))
            })
            .collect();
        let has_set1 = bindings.iter().any(|b| b.set == 1);
        // SAFETY: every object is destroyed in `drop` or on the error paths below.
        unsafe {
            let set_layout = d.create_descriptor_set_layout(
                &vk::DescriptorSetLayoutCreateInfo::default().bindings(&set0_bindings),
                None,
            )?;
            let set1_layout = if has_set1 {
                Some(TextureSet::create_set_layout(d).inspect_err(|_| {
                    d.destroy_descriptor_set_layout(set_layout, None);
                })?)
            } else {
                None
            };
            let mut sets = vec![set_layout];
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
                    d.destroy_descriptor_set_layout(set_layout, None);
                })?;
            let module = d
                .create_shader_module(&vk::ShaderModuleCreateInfo::default().code(&words), None)
                .inspect_err(|_| {
                    d.destroy_pipeline_layout(layout, None);
                    if let Some(l1) = set1_layout {
                        d.destroy_descriptor_set_layout(l1, None);
                    }
                    d.destroy_descriptor_set_layout(set_layout, None);
                })?;
            let entries = [
                vk::SpecializationMapEntry::default()
                    .constant_id(0)
                    .offset(0)
                    .size(4),
                vk::SpecializationMapEntry::default()
                    .constant_id(2)
                    .offset(4)
                    .size(4),
                vk::SpecializationMapEntry::default()
                    .constant_id(3)
                    .offset(8)
                    .size(4),
            ];
            let mut data = [0u8; 12];
            data[0..4].copy_from_slice(&u32::from(restir).to_ne_bytes());
            data[4..8].copy_from_slice(&u32::from(sss).to_ne_bytes());
            data[8..12].copy_from_slice(&u32::from(lighting).to_ne_bytes());
            let spec = vk::SpecializationInfo::default()
                .map_entries(&entries)
                .data(&data);
            let stage = vk::PipelineShaderStageCreateInfo::default()
                .stage(vk::ShaderStageFlags::COMPUTE)
                .module(module)
                .name(c"main")
                .specialization_info(&spec);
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
                    dynamic: dynamic.to_vec(),
                    set_layout,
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
                    d.destroy_descriptor_set_layout(set_layout, None);
                    Err(Error::Shader(format!("{name}: {e}")))
                }
            }
        }
    }
}

fn descriptor_type(b: Binding, dynamic: &[u32]) -> vk::DescriptorType {
    match b.kind {
        Kind::AccelerationStructure => vk::DescriptorType::ACCELERATION_STRUCTURE_KHR,
        Kind::UniformBuffer => vk::DescriptorType::UNIFORM_BUFFER,
        Kind::StorageBuffer if dynamic.contains(&b.binding) => {
            vk::DescriptorType::STORAGE_BUFFER_DYNAMIC
        }
        Kind::StorageBuffer => vk::DescriptorType::STORAGE_BUFFER,
        Kind::SampledImage => vk::DescriptorType::SAMPLED_IMAGE,
        Kind::StorageImage => vk::DescriptorType::STORAGE_IMAGE,
        Kind::Sampler => vk::DescriptorType::SAMPLER,
    }
}

impl Drop for Pipeline {
    fn drop(&mut self) {
        let d = &self.ctx.0.device;
        // SAFETY: no submission using the pipeline is pending: they all wait.
        unsafe {
            d.destroy_pipeline(self.raw, None);
            d.destroy_pipeline_layout(self.layout, None);
            if let Some(l1) = self.set1_layout {
                d.destroy_descriptor_set_layout(l1, None);
            }
            d.destroy_descriptor_set_layout(self.set_layout, None);
        }
    }
}

/// What a binding points at.
#[derive(Clone, Copy)]
pub enum Res<'a> {
    Accel(vk::AccelerationStructureKHR),
    Buffer(&'a Buffer),
    /// The first `range` bytes of a buffer (the dynamic parameter block).
    Slice(&'a Buffer, u64),
}

/// A pool whose sets live as long as one batch of work; dropping it frees them all.
pub struct Descriptors {
    ctx: VulkanContext,
    pool: vk::DescriptorPool,
}

impl Descriptors {
    pub fn new(ctx: &VulkanContext, max_sets: u32) -> Result<Self, Error> {
        let per = |ty, n| vk::DescriptorPoolSize::default().ty(ty).descriptor_count(n);
        let sizes = [
            per(vk::DescriptorType::STORAGE_BUFFER, max_sets * 32),
            per(vk::DescriptorType::STORAGE_BUFFER_DYNAMIC, max_sets * 2),
            per(vk::DescriptorType::ACCELERATION_STRUCTURE_KHR, max_sets),
        ];
        // SAFETY: destroyed in `drop`.
        let pool = unsafe {
            ctx.0.device.create_descriptor_pool(
                &vk::DescriptorPoolCreateInfo::default()
                    .max_sets(max_sets)
                    .pool_sizes(&sizes),
                None,
            )?
        };
        Ok(Self {
            ctx: ctx.clone(),
            pool,
        })
    }

    /// A set for `pipeline` with each of its bindings pointed at the resource of the same number.
    /// Resources the shader does not declare are ignored; a declared binding without one is an error.
    pub fn set(
        &self,
        pipeline: &Pipeline,
        resources: &[(u32, Res<'_>)],
    ) -> Result<vk::DescriptorSet, Error> {
        let d = &self.ctx.0.device;
        let layouts = [pipeline.set_layout];
        // SAFETY: the pool and layout are alive; the infos live through each update call.
        unsafe {
            let set = d.allocate_descriptor_sets(
                &vk::DescriptorSetAllocateInfo::default()
                    .descriptor_pool(self.pool)
                    .set_layouts(&layouts),
            )?[0];
            for b in pipeline.bindings.iter().filter(|b| b.set == 0) {
                let res = resources
                    .iter()
                    .find(|(n, _)| *n == b.binding)
                    .ok_or_else(|| Error::Shader(format!("binding {} has no resource", b.binding)))?
                    .1;
                let write = vk::WriteDescriptorSet::default()
                    .dst_set(set)
                    .dst_binding(b.binding)
                    .descriptor_type(descriptor_type(*b, &pipeline.dynamic));
                match res {
                    Res::Accel(handle) => {
                        let handles = [handle];
                        let mut info = vk::WriteDescriptorSetAccelerationStructureKHR::default()
                            .acceleration_structures(&handles);
                        let mut write = write.push_next(&mut info);
                        write.descriptor_count = 1;
                        d.update_descriptor_sets(&[write], &[]);
                    }
                    Res::Buffer(buf) | Res::Slice(buf, _) => {
                        let range = match res {
                            Res::Slice(_, r) => r,
                            _ => vk::WHOLE_SIZE,
                        };
                        let info = [vk::DescriptorBufferInfo {
                            buffer: buf.raw,
                            offset: 0,
                            range,
                        }];
                        d.update_descriptor_sets(&[write.buffer_info(&info)], &[]);
                    }
                }
            }
            Ok(set)
        }
    }
}

impl Drop for Descriptors {
    fn drop(&mut self) {
        // SAFETY: the sets are no longer in use: submissions wait before this drops.
        unsafe { self.ctx.0.device.destroy_descriptor_pool(self.pool, None) };
    }
}
