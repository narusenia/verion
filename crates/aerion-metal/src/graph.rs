//! Metal Render Graph executor with cached transient resources and per-pass GPU timing.

use std::{collections::HashMap, time::Instant};

use aerion_core::{
    CompiledGraph, FrameTimings, PassDesc, PassId, PassTiming, ResourceId, ResourceKind,
    TextureFormat,
};
use objc2::runtime::ProtocolObject;
use objc2_metal::{
    MTLBuffer, MTLCommandBuffer, MTLCommandQueue, MTLDevice, MTLPixelFormat, MTLResourceOptions,
    MTLStorageMode, MTLTexture, MTLTextureDescriptor, MTLTextureUsage,
};

use crate::{Error, MetalContext, Obj};

/// Caller-owned resource bound to an external [`ResourceId`] in the Render Graph.
#[derive(Clone)]
pub enum ExternalResource {
    Texture(Obj<dyn MTLTexture>),
    Buffer(Obj<dyn MTLBuffer>),
}

enum AllocatedResource {
    Texture {
        format: TextureFormat,
        width: u32,
        height: u32,
        tex: Obj<dyn MTLTexture>,
    },
    Buffer {
        bytes: usize,
        buf: Obj<dyn MTLBuffer>,
    },
}

/// Borrowed view of all transient and external resources resolved for the current frame.
pub struct GraphResources<'a> {
    slots: Vec<Option<ResourceRef<'a>>>,
}

#[derive(Clone, Copy)]
enum ResourceRef<'a> {
    Texture(&'a ProtocolObject<dyn MTLTexture>),
    Buffer(&'a ProtocolObject<dyn MTLBuffer>),
}

impl<'a> GraphResources<'a> {
    pub fn texture(&self, id: ResourceId) -> Result<&'a ProtocolObject<dyn MTLTexture>, Error> {
        match self.slots.get(id.0).and_then(|s| *s) {
            Some(ResourceRef::Texture(t)) => Ok(t),
            _ => Err(Error::Resource("expected texture render graph resource")),
        }
    }

    pub fn buffer(&self, id: ResourceId) -> Result<&'a ProtocolObject<dyn MTLBuffer>, Error> {
        match self.slots.get(id.0).and_then(|s| *s) {
            Some(ResourceRef::Buffer(b)) => Ok(b),
            _ => Err(Error::Resource("expected buffer render graph resource")),
        }
    }
}

/// Context handed to each pass callback while encoding a compiled Render Graph.
pub struct PassContext<'a> {
    pub pass_id: PassId,
    pub pass: &'a PassDesc,
    pub ctx: &'a MetalContext,
    pub cmd: &'a ProtocolObject<dyn MTLCommandBuffer>,
    pub resources: &'a GraphResources<'a>,
}

/// Executes [`CompiledGraph`] passes on Metal, caching transient textures/buffers across frames
/// and recording per-pass GPU durations via `MTLCommandBuffer::GPUStartTime` / `GPUEndTime`.
pub struct MetalGraphExecutor {
    ctx: MetalContext,
    /// Transient GPU allocations indexed by `ResourceId`. Reused across frames while descriptors match.
    transients: Vec<Option<AllocatedResource>>,
}

impl MetalGraphExecutor {
    pub fn new(ctx: &MetalContext) -> Self {
        Self {
            ctx: ctx.clone(),
            transients: Vec::new(),
        }
    }

    pub fn ctx(&self) -> &MetalContext {
        &self.ctx
    }

    /// Allocates or reuses transient resources matching `graph`, runs each pass in topological
    /// order, waits for GPU completion, and returns exact per-pass GPU timings plus CPU wall time.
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

        // Resolve a flat lookup table of all transient + external resource references for this frame.
        let mut slots = vec![None; graph.resources.len()];
        for (i, desc) in graph.resources.iter().enumerate() {
            let rid = ResourceId(i);
            if desc.external {
                let ext = external
                    .get(&rid)
                    .ok_or(Error::Resource("missing external render graph resource"))?;
                slots[i] = Some(match ext {
                    ExternalResource::Texture(t) => ResourceRef::Texture(t),
                    ExternalResource::Buffer(b) => ResourceRef::Buffer(b),
                });
            } else if let Some(alloc) = self.transients.get(i).and_then(|s| s.as_ref()) {
                slots[i] = Some(match alloc {
                    AllocatedResource::Texture { tex, .. } => ResourceRef::Texture(tex),
                    AllocatedResource::Buffer { buf, .. } => ResourceRef::Buffer(buf),
                });
            }
        }
        let resources = GraphResources { slots };

        // Submit one pipelined command buffer per pass so Metal reports exact per-pass GPU times
        // while keeping execution asynchronous until the final pass completes.
        let mut submitted: Vec<(PassId, Obj<dyn MTLCommandBuffer>)> =
            Vec::with_capacity(graph.order.len());
        for &pass_id in &graph.order {
            let pass = graph.pass(pass_id);
            let cmd = self
                .ctx
                .queue()
                .commandBuffer()
                .ok_or(Error::Resource("command buffer"))?;
            let mut pctx = PassContext {
                pass_id,
                pass,
                ctx: &self.ctx,
                cmd: &cmd,
                resources: &resources,
            };
            encode_pass(&mut pctx)?;
            cmd.commit();
            submitted.push((pass_id, cmd));
        }

        if let Some((_, last)) = submitted.last() {
            last.waitUntilCompleted();
        }
        let cpu_ms = cpu_start.elapsed().as_secs_f64() * 1000.0;

        let mut passes = Vec::with_capacity(submitted.len());
        let mut total_gpu_ms = 0.0;
        for (pass_id, cmd) in &submitted {
            let start = cmd.GPUStartTime();
            let end = cmd.GPUEndTime();
            let gpu_ms = if end >= start && start > 0.0 {
                (end - start) * 1000.0
            } else {
                0.0
            };
            total_gpu_ms += gpu_ms;
            let p = graph.pass(*pass_id);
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
                    Some(AllocatedResource::Texture {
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
                } => {
                    let w = width.max(1) as usize;
                    let h = height.max(1) as usize;
                    let bpp = bytes_per_pixel(format);
                    self.ctx.check_fits(w * h * bpp + 4096)?;
                    // SAFETY: `w > 0 && h > 0`.
                    let tdesc = unsafe {
                        MTLTextureDescriptor::texture2DDescriptorWithPixelFormat_width_height_mipmapped(
                            to_metal_format(format),
                            w,
                            h,
                            false,
                        )
                    };
                    tdesc.setStorageMode(MTLStorageMode::Private);
                    tdesc.setUsage(texture_usage(format));
                    let tex = self
                        .ctx
                        .device()
                        .newTextureWithDescriptor(&tdesc)
                        .ok_or(Error::Resource("render graph texture"))?;
                    AllocatedResource::Texture {
                        format,
                        width,
                        height,
                        tex,
                    }
                }
                ResourceKind::Buffer { bytes } => {
                    let alloc_len = bytes.max(4);
                    self.ctx.check_fits(alloc_len)?;
                    let buf = self
                        .ctx
                        .device()
                        .newBufferWithLength_options(
                            alloc_len,
                            MTLResourceOptions::StorageModeShared,
                        )
                        .ok_or(Error::Resource("render graph buffer"))?;
                    AllocatedResource::Buffer { bytes, buf }
                }
            });
        }
        Ok(())
    }
}

fn to_metal_format(fmt: TextureFormat) -> MTLPixelFormat {
    match fmt {
        TextureFormat::Depth32Float => MTLPixelFormat::Depth32Float,
        TextureFormat::Rg32Uint => MTLPixelFormat::RG32Uint,
        TextureFormat::Rgba16Float => MTLPixelFormat::RGBA16Float,
        TextureFormat::Rgba32Float => MTLPixelFormat::RGBA32Float,
        TextureFormat::Rg16Float => MTLPixelFormat::RG16Float,
        TextureFormat::R32Uint => MTLPixelFormat::R32Uint,
    }
}

fn bytes_per_pixel(fmt: TextureFormat) -> usize {
    match fmt {
        TextureFormat::Depth32Float | TextureFormat::Rg16Float | TextureFormat::R32Uint => 4,
        TextureFormat::Rg32Uint | TextureFormat::Rgba16Float => 8,
        TextureFormat::Rgba32Float => 16,
    }
}

fn texture_usage(fmt: TextureFormat) -> MTLTextureUsage {
    match fmt {
        // Depth textures on Metal cannot have ShaderWrite usage.
        TextureFormat::Depth32Float => MTLTextureUsage::RenderTarget | MTLTextureUsage::ShaderRead,
        _ => {
            MTLTextureUsage::RenderTarget
                | MTLTextureUsage::ShaderRead
                | MTLTextureUsage::ShaderWrite
        }
    }
}
