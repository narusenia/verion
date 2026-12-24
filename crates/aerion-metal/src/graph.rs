//! Metal Render Graph executor with cached transient resources and per-pass GPU timing.

use std::{cell::RefCell, collections::HashMap, time::Instant};

use aerion_core::{
    CompiledGraph, FrameTimings, PassDesc, PassId, PassTiming, ResourceId, ResourceKind,
    TextureFormat,
};
use objc2::runtime::ProtocolObject;
use objc2_foundation::NSRange;
use objc2_metal::{
    MTLBlitCommandEncoder, MTLBlitPassDescriptor, MTLBuffer, MTLCommandBuffer, MTLCommandQueue,
    MTLCommonCounterSetTimestamp, MTLComputeCommandEncoder, MTLComputePassDescriptor,
    MTLCounterSampleBuffer, MTLCounterSampleBufferDescriptor, MTLCounterSamplingPoint, MTLDevice,
    MTLPixelFormat, MTLRenderCommandEncoder, MTLRenderPassDescriptor, MTLResourceOptions,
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

const MAX_TIMESTAMP_SAMPLES: usize = 128;

struct TimestampRecorder<'a> {
    buf: Option<&'a ProtocolObject<dyn MTLCounterSampleBuffer>>,
    next_slot: usize,
    /// `(pass_ordinal, start_slot, end_slot)` recorded for every encoder created via `PassContext`.
    ranges: Vec<(usize, usize, usize)>,
}

impl<'a> TimestampRecorder<'a> {
    fn alloc_pair(&mut self, pass_ord: usize) -> Option<(usize, usize)> {
        self.buf?;
        if self.next_slot + 2 > MAX_TIMESTAMP_SAMPLES {
            return None;
        }
        let s0 = self.next_slot;
        let s1 = s0 + 1;
        self.next_slot += 2;
        self.ranges.push((pass_ord, s0, s1));
        Some((s0, s1))
    }
}

/// Context handed to each pass callback while encoding a compiled Render Graph.
pub struct PassContext<'a> {
    pub pass_id: PassId,
    pub pass: &'a PassDesc,
    pub ctx: &'a MetalContext,
    pub cmd: &'a ProtocolObject<dyn MTLCommandBuffer>,
    pub resources: &'a GraphResources<'a>,
    pass_ord: usize,
    timestamps: &'a RefCell<TimestampRecorder<'a>>,
}

impl<'a> PassContext<'a> {
    /// Creates a compute command encoder on the shared frame command buffer, attaching hardware
    /// stage-boundary timestamp counters when supported by the GPU.
    pub fn compute_encoder(&self) -> Result<Obj<dyn MTLComputeCommandEncoder>, Error> {
        let mut rec = self.timestamps.borrow_mut();
        if let (Some(buf), Some((s0, s1))) = (rec.buf, rec.alloc_pair(self.pass_ord)) {
            let desc = MTLComputePassDescriptor::computePassDescriptor();
            // SAFETY: attachment index 0 and sample indices `s0, s1 < MAX_TIMESTAMP_SAMPLES`.
            unsafe {
                let att = desc.sampleBufferAttachments().objectAtIndexedSubscript(0);
                att.setSampleBuffer(Some(buf));
                att.setStartOfEncoderSampleIndex(s0);
                att.setEndOfEncoderSampleIndex(s1);
            }
            return self
                .cmd
                .computeCommandEncoderWithDescriptor(&desc)
                .ok_or(Error::Resource("compute encoder"));
        }
        self.cmd
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))
    }

    /// Creates a blit command encoder on the shared frame command buffer, attaching hardware
    /// stage-boundary timestamp counters when supported by the GPU.
    pub fn blit_encoder(&self) -> Result<Obj<dyn MTLBlitCommandEncoder>, Error> {
        let mut rec = self.timestamps.borrow_mut();
        if let (Some(buf), Some((s0, s1))) = (rec.buf, rec.alloc_pair(self.pass_ord)) {
            let desc = MTLBlitPassDescriptor::blitPassDescriptor();
            // SAFETY: attachment index 0 and sample indices `s0, s1 < MAX_TIMESTAMP_SAMPLES`.
            unsafe {
                let att = desc.sampleBufferAttachments().objectAtIndexedSubscript(0);
                att.setSampleBuffer(Some(buf));
                att.setStartOfEncoderSampleIndex(s0);
                att.setEndOfEncoderSampleIndex(s1);
            }
            return self
                .cmd
                .blitCommandEncoderWithDescriptor(&desc)
                .ok_or(Error::Resource("blit encoder"));
        }
        self.cmd
            .blitCommandEncoder()
            .ok_or(Error::Resource("blit encoder"))
    }

    /// Creates a render command encoder on the shared frame command buffer, attaching hardware
    /// vertex-start / fragment-end timestamp counters to `rpd` when supported by the GPU.
    pub fn render_encoder(
        &self,
        rpd: &MTLRenderPassDescriptor,
    ) -> Result<Obj<dyn MTLRenderCommandEncoder>, Error> {
        let mut rec = self.timestamps.borrow_mut();
        if let (Some(buf), Some((s0, s1))) = (rec.buf, rec.alloc_pair(self.pass_ord)) {
            // SAFETY: attachment index 0 and sample indices `s0, s1 < MAX_TIMESTAMP_SAMPLES`.
            unsafe {
                let att = rpd.sampleBufferAttachments().objectAtIndexedSubscript(0);
                att.setSampleBuffer(Some(buf));
                att.setStartOfVertexSampleIndex(s0);
                att.setEndOfFragmentSampleIndex(s1);
            }
        }
        self.cmd
            .renderCommandEncoderWithDescriptor(rpd)
            .ok_or(Error::Resource("render encoder"))
    }
}

/// Executes [`CompiledGraph`] passes on Metal inside a single pipelined `MTLCommandBuffer`,
/// caching transient textures/buffers across frames and recording exact per-pass GPU durations
/// via hardware `MTLCounterSampleBuffer` timestamps.
pub struct MetalGraphExecutor {
    ctx: MetalContext,
    /// Transient GPU allocations indexed by `ResourceId`. Reused across frames while descriptors match.
    transients: Vec<Option<AllocatedResource>>,
    /// Hardware GPU timestamp counter sample buffer (when `AtStageBoundary` sampling is supported).
    timestamp_buf: Option<Obj<dyn MTLCounterSampleBuffer>>,
}

impl MetalGraphExecutor {
    pub fn new(ctx: &MetalContext) -> Self {
        let timestamp_buf = create_timestamp_buffer(ctx);
        Self {
            ctx: ctx.clone(),
            transients: Vec::new(),
            timestamp_buf,
        }
    }

    pub fn ctx(&self) -> &MetalContext {
        &self.ctx
    }

    /// Allocates or reuses transient resources matching `graph`, encodes all passes into a single
    /// `MTLCommandBuffer` in topological order, waits for GPU completion, and returns exact
    /// per-pass GPU timings plus CPU wall time.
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

        let cmd = self
            .ctx
            .queue()
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let timestamps = RefCell::new(TimestampRecorder {
            buf: self.timestamp_buf.as_deref(),
            next_slot: 0,
            ranges: Vec::with_capacity(graph.order.len() * 2),
        });

        for (pass_ord, &pass_id) in graph.order.iter().enumerate() {
            let pass = graph.pass(pass_id);
            let mut pctx = PassContext {
                pass_id,
                pass,
                ctx: &self.ctx,
                cmd: &cmd,
                resources: &resources,
                pass_ord,
                timestamps: &timestamps,
            };
            encode_pass(&mut pctx)?;
        }

        cmd.commit();
        cmd.waitUntilCompleted();
        let cpu_ms = cpu_start.elapsed().as_secs_f64() * 1000.0;

        let cb_start = cmd.GPUStartTime();
        let cb_end = cmd.GPUEndTime();
        let cb_ms = if cb_end >= cb_start && cb_start > 0.0 {
            (cb_end - cb_start) * 1000.0
        } else {
            0.0
        };

        let mut pass_ms = vec![0.0f64; graph.order.len()];
        let rec = timestamps.borrow();
        if let Some(buf) = rec.buf
            && rec.next_slot > 0
        {
            // SAFETY: `0..rec.next_slot` was written by encoders in the completed command buffer.
            if let Some(data) = unsafe {
                buf.resolveCounterRange(NSRange {
                    location: 0,
                    length: rec.next_slot,
                })
            } {
                let bytes = unsafe { data.as_bytes_unchecked() };
                let raw: Vec<u64> = bytes
                    .as_chunks::<8>()
                    .0
                    .iter()
                    .map(|c| u64::from_le_bytes(*c))
                    .collect();
                for &(ord, s0, s1) in &rec.ranges {
                    if s1 < raw.len() {
                        let t0 = raw[s0];
                        let t1 = raw[s1];
                        if t0 != u64::MAX && t1 != u64::MAX && t1 >= t0 {
                            pass_ms[ord] += (t1 - t0) as f64 * 1.0e-6;
                        }
                    }
                }
            }
        }

        let mut passes = Vec::with_capacity(graph.order.len());
        for (ord, &pass_id) in graph.order.iter().enumerate() {
            let p = graph.pass(pass_id);
            passes.push(PassTiming {
                name: p.name.clone(),
                kind: p.kind,
                gpu_ms: pass_ms[ord],
            });
        }

        let sum_pass_ms: f64 = pass_ms.iter().sum();
        let total_gpu_ms = if cb_ms > 0.0 { cb_ms } else { sum_pass_ms };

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

fn create_timestamp_buffer(ctx: &MetalContext) -> Option<Obj<dyn MTLCounterSampleBuffer>> {
    use objc2_metal::MTLCounterSet;
    let dev = ctx.device();
    if !dev.supportsCounterSampling(MTLCounterSamplingPoint::AtStageBoundary) {
        return None;
    }
    let sets = dev.counterSets()?;
    // SAFETY: `MTLCommonCounterSetTimestamp` is a constant Foundation string provided by Metal.
    let target = unsafe { MTLCommonCounterSetTimestamp };
    let ts_set = sets.iter().find(|s| &*s.name() == target)?;
    let desc = MTLCounterSampleBufferDescriptor::new();
    desc.setCounterSet(Some(&ts_set));
    desc.setStorageMode(MTLStorageMode::Shared);
    // SAFETY: `MAX_TIMESTAMP_SAMPLES > 0`.
    unsafe { desc.setSampleCount(MAX_TIMESTAMP_SAMPLES) };
    dev.newCounterSampleBufferWithDescriptor_error(&desc).ok()
}
