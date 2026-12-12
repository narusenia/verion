//! Vulkan Render Graph executor: caches transient images/buffers across frames, records all
//! passes into a single command buffer with per-pass `vk::QueryPool` timestamps, and holds
//! per-frame parameter buffers alive until GPU completion.

use std::{collections::HashMap, sync::Arc, time::Instant};

use aerion_core::{
    CompiledGraph, FrameTimings, PassDesc, PassId, PassTiming, ResourceId, ResourceKind,
    TextureFormat,
};
use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu_vulkan::{Buffer, Error, VulkanContext};

use crate::{image::Image, pipeline::FrameDescriptors, upload_host};

/// Caller-owned resource bound to an external [`ResourceId`] in the Render Graph.
#[derive(Clone)]
pub enum ExternalResource {
    Image(Arc<Image>),
    Buffer(Arc<Buffer>),
}

enum AllocatedResource {
    Image {
        format: TextureFormat,
        width: u32,
        height: u32,
        img: Image,
    },
    Buffer {
        bytes: usize,
        buf: Buffer,
    },
}

#[derive(Clone, Copy)]
enum ResourceRef<'a> {
    Image(&'a Image),
    Buffer(&'a Buffer),
}

/// Borrowed view of all transient and external resources resolved for the current frame.
pub struct GraphResources<'a> {
    slots: Vec<Option<ResourceRef<'a>>>,
}

impl<'a> GraphResources<'a> {
    pub fn image(&self, id: ResourceId) -> Result<&'a Image, Error> {
        match self.slots.get(id.0).and_then(|s| *s) {
            Some(ResourceRef::Image(img)) => Ok(img),
            _ => Err(Error::Resource("expected image render graph resource")),
        }
    }

    pub fn buffer(&self, id: ResourceId) -> Result<&'a Buffer, Error> {
        match self.slots.get(id.0).and_then(|s| *s) {
            Some(ResourceRef::Buffer(buf)) => Ok(buf),
            _ => Err(Error::Resource("expected buffer render graph resource")),
        }
    }
}

/// Context handed to each pass callback while encoding a compiled Render Graph into the frame's
/// command buffer.
pub struct PassContext<'a> {
    pub pass_id: PassId,
    pub pass: &'a PassDesc,
    pub ctx: &'a VulkanContext,
    pub cmd: vk::CommandBuffer,
    pub resources: &'a GraphResources<'a>,
    pub descriptors: &'a FrameDescriptors,
    scratch: &'a mut Vec<Buffer>,
}

impl<'a> PassContext<'a> {
    /// Uploads small per-pass storage parameters into a host-visible buffer kept alive until the
    /// frame's submission completes, returning its `vk::Buffer` handle.
    pub fn push_storage<T: Copy>(
        &mut self,
        data: &[T],
        name: &'static str,
    ) -> Result<vk::Buffer, Error> {
        let buf = upload_host(self.ctx, data, vk::BufferUsageFlags::STORAGE_BUFFER, name)?;
        let raw = buf.raw;
        self.scratch.push(buf);
        Ok(raw)
    }

    /// Uploads a small per-pass uniform block into a host-visible buffer kept alive until the
    /// frame's submission completes, returning its `vk::Buffer` handle.
    pub fn push_uniform<T: Copy>(
        &mut self,
        data: &[T],
        name: &'static str,
    ) -> Result<vk::Buffer, Error> {
        let buf = upload_host(self.ctx, data, vk::BufferUsageFlags::UNIFORM_BUFFER, name)?;
        let raw = buf.raw;
        self.scratch.push(buf);
        Ok(raw)
    }
}

/// Executes [`CompiledGraph`] passes on Vulkan into a single command buffer per frame, caching
/// transient images/buffers and measuring per-pass GPU durations via `TIMESTAMP` queries.
pub struct VulkanGraphExecutor {
    ctx: VulkanContext,
    transients: Vec<Option<AllocatedResource>>,
    descriptors: FrameDescriptors,
    query_pool: Option<(vk::QueryPool, u32)>,
}

impl VulkanGraphExecutor {
    pub fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        let descriptors = FrameDescriptors::new(ctx)?;
        Ok(Self {
            ctx: ctx.clone(),
            transients: Vec::new(),
            descriptors,
            query_pool: None,
        })
    }

    pub fn ctx(&self) -> &VulkanContext {
        &self.ctx
    }

    fn ensure_query_pool(&mut self, pass_count: u32) -> Result<Option<vk::QueryPool>, Error> {
        if self.ctx.info().timestamp_period_ns.is_none() || pass_count == 0 {
            return Ok(None);
        }
        let needed = pass_count * 2;
        if let Some((pool, cap)) = self.query_pool {
            if cap >= needed {
                return Ok(Some(pool));
            }
            // SAFETY: previous frame waited on its fence.
            unsafe { self.ctx.device().destroy_query_pool(pool, None) };
            self.query_pool = None;
        }
        let cap = needed.max(32);
        // SAFETY: destroyed on resize or in `Drop`.
        let pool = unsafe {
            self.ctx.device().create_query_pool(
                &vk::QueryPoolCreateInfo::default()
                    .query_type(vk::QueryType::TIMESTAMP)
                    .query_count(cap),
                None,
            )?
        };
        self.query_pool = Some((pool, cap));
        Ok(Some(pool))
    }

    pub fn execute<F>(
        &mut self,
        graph: &CompiledGraph,
        external: &HashMap<ResourceId, ExternalResource>,
        mut encode_pass: F,
    ) -> Result<FrameTimings, Error>
    where
        F: FnMut(&mut PassContext<'_>) -> Result<(), Error>,
    {
        let cpu_start = Instant::now();
        self.ensure_transients(graph)?;
        self.descriptors.reset()?;
        let qpool = self.ensure_query_pool(graph.order.len() as u32)?;

        let mut slots = vec![None; graph.resources.len()];
        for (i, desc) in graph.resources.iter().enumerate() {
            let rid = ResourceId(i);
            if desc.external {
                let ext = external
                    .get(&rid)
                    .ok_or(Error::Resource("missing external render graph resource"))?;
                slots[i] = Some(match ext {
                    ExternalResource::Image(img) => ResourceRef::Image(img),
                    ExternalResource::Buffer(buf) => ResourceRef::Buffer(buf),
                });
            } else if let Some(alloc) = self.transients.get(i).and_then(|s| s.as_ref()) {
                slots[i] = Some(match alloc {
                    AllocatedResource::Image { img, .. } => ResourceRef::Image(img),
                    AllocatedResource::Buffer { buf, .. } => ResourceRef::Buffer(buf),
                });
            }
        }
        let resources = GraphResources { slots };

        let mut scratch: Vec<Buffer> = Vec::new();
        let mut encode_err: Option<Error> = None;
        let pass_count = graph.order.len() as u32;

        self.ctx.submit(|d, cmd| {
            if let Some(pool) = qpool {
                // SAFETY: `pool` has at least `pass_count * 2` entries.
                unsafe { d.cmd_reset_query_pool(cmd, pool, 0, pass_count * 2) };
            }
            for (idx, &pass_id) in graph.order.iter().enumerate() {
                let pass = graph.pass(pass_id);
                if let Some(pool) = qpool {
                    // SAFETY: valid query index in recording command buffer.
                    unsafe {
                        d.cmd_write_timestamp(
                            cmd,
                            vk::PipelineStageFlags::TOP_OF_PIPE,
                            pool,
                            (idx * 2) as u32,
                        );
                    }
                }
                let mut pctx = PassContext {
                    pass_id,
                    pass,
                    ctx: &self.ctx,
                    cmd,
                    resources: &resources,
                    descriptors: &self.descriptors,
                    scratch: &mut scratch,
                };
                if let Err(e) = encode_pass(&mut pctx) {
                    encode_err = Some(e);
                    return;
                }
                if let Some(pool) = qpool {
                    // SAFETY: valid query index in recording command buffer.
                    unsafe {
                        d.cmd_write_timestamp(
                            cmd,
                            vk::PipelineStageFlags::BOTTOM_OF_PIPE,
                            pool,
                            (idx * 2 + 1) as u32,
                        );
                    }
                }
            }
        })?;
        drop(scratch);
        if let Some(e) = encode_err {
            return Err(e);
        }

        let cpu_ms = cpu_start.elapsed().as_secs_f64() * 1000.0;
        let mut passes = Vec::with_capacity(graph.order.len());
        let mut total_gpu_ms = 0.0;

        let timestamps =
            if let (Some(pool), Some(period_ns)) = (qpool, self.ctx.info().timestamp_period_ns) {
                let mut raw = vec![0u64; (pass_count * 2) as usize];
                // SAFETY: submission waited on its fence, so query results are ready.
                let ok = unsafe {
                    self.ctx.device().get_query_pool_results(
                        pool,
                        0,
                        &mut raw,
                        vk::QueryResultFlags::TYPE_64 | vk::QueryResultFlags::WAIT,
                    )
                };
                ok.ok().map(|()| (raw, period_ns))
            } else {
                None
            };

        let mask = match self.ctx.info().timestamp_bits {
            0 | 64 => u64::MAX,
            b => (1u64 << b) - 1,
        };
        for (idx, &pass_id) in graph.order.iter().enumerate() {
            let gpu_ms = if let Some((ref raw, period_ns)) = timestamps {
                let s = raw[idx * 2] & mask;
                let e = raw[idx * 2 + 1] & mask;
                let ticks = e.wrapping_sub(s) & mask;
                (ticks as f64) * period_ns * 1e-6
            } else {
                0.0
            };
            total_gpu_ms += gpu_ms;
            let p = graph.pass(pass_id);
            passes.push(PassTiming {
                name: p.name.clone(),
                kind: p.kind,
                gpu_ms,
            });
        }

        Ok(FrameTimings {
            passes,
            total_gpu_ms,
            cpu_ms,
        })
    }

    fn ensure_transients(&mut self, graph: &CompiledGraph) -> Result<(), Error> {
        if self.transients.len() < graph.resources.len() {
            self.transients.resize_with(graph.resources.len(), || None);
        } else {
            self.transients.truncate(graph.resources.len());
        }

        for (i, desc) in graph.resources.iter().enumerate() {
            if desc.external {
                self.transients[i] = None;
                continue;
            }
            let matches = match (&self.transients[i], desc.kind) {
                (
                    Some(AllocatedResource::Image {
                        format,
                        width,
                        height,
                        ..
                    }),
                    ResourceKind::Texture {
                        format: f,
                        width: w,
                        height: h,
                    },
                ) => *format == f && *width == w && *height == h,
                (
                    Some(AllocatedResource::Buffer { bytes, .. }),
                    ResourceKind::Buffer { bytes: b },
                ) => *bytes == b,
                _ => false,
            };
            if matches {
                continue;
            }

            self.transients[i] = Some(match desc.kind {
                ResourceKind::Texture {
                    format,
                    width,
                    height,
                } => AllocatedResource::Image {
                    format,
                    width,
                    height,
                    img: Image::from_graph_format(
                        &self.ctx,
                        format,
                        width,
                        height,
                        "aerion graph image",
                    )?,
                },
                ResourceKind::Buffer { bytes } => AllocatedResource::Buffer {
                    bytes,
                    buf: Buffer::new(
                        &self.ctx,
                        (bytes.max(4)) as u64,
                        vk::BufferUsageFlags::STORAGE_BUFFER
                            | vk::BufferUsageFlags::TRANSFER_SRC
                            | vk::BufferUsageFlags::TRANSFER_DST,
                        MemoryLocation::GpuOnly,
                        "aerion graph buffer",
                    )?,
                },
            });
        }
        Ok(())
    }
}

impl Drop for VulkanGraphExecutor {
    fn drop(&mut self) {
        if let Some((pool, _)) = self.query_pool.take() {
            // SAFETY: submissions wait on their fence before executor drops.
            unsafe { self.ctx.device().destroy_query_pool(pool, None) };
        }
    }
}
