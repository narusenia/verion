//! Vulkan 1.2 real-time backend for Aerion (Windows / Linux). Empty on macOS.
#![cfg(not(target_os = "macos"))]

mod graph;
mod image;
mod pipeline;
mod rc;
mod renderer;
mod scene;
pub mod shaders;

pub use aerion_core::RenderOptions;
pub use graph::{ExternalResource, GraphResources, PassContext, VulkanGraphExecutor};
pub use image::Image;
pub use renderer::AerionRenderer;
pub use scene::{EnvMapBuffers, VulkanRenderScene};
pub use shaders::SHADERS;
pub use verion_gpu_vulkan::{Error, VulkanContext};

use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu_vulkan::{Buffer, Upload, bytes_of};

/// Uploads `data` into a device-local Vulkan buffer (`STORAGE_BUFFER | TRANSFER_SRC | TRANSFER_DST`).
/// Empty slices allocate a 4-byte dummy buffer so every shader binding stays valid.
pub(crate) fn upload_device<T: Copy>(
    ctx: &VulkanContext,
    data: &[T],
    usage: vk::BufferUsageFlags,
    name: &'static str,
) -> Result<Buffer, Error> {
    let mut up = Upload::new(ctx);
    let buf = up.buffer(data, usage, name)?;
    up.flush()?;
    Ok(buf)
}

/// Allocates a host-visible `CpuToGpu` buffer initialized with `data` (used for small per-frame
/// parameter/uniform tables and readback-friendly counters).
pub(crate) fn upload_host<T: Copy>(
    ctx: &VulkanContext,
    data: &[T],
    usage: vk::BufferUsageFlags,
    name: &'static str,
) -> Result<Buffer, Error> {
    let bytes = bytes_of(data);
    let size = bytes.len().max(4) as u64;
    let mut buf = Buffer::new(ctx, size, usage, MemoryLocation::CpuToGpu, name)?;
    if !bytes.is_empty() {
        buf.mapped()[..bytes.len()].copy_from_slice(bytes);
        ctx.note_upload(bytes.len() as u64);
    }
    Ok(buf)
}
