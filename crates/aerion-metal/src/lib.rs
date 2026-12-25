//! Metal real-time backend for Aerion. Empty on non-macOS targets.
#![cfg(target_os = "macos")]

mod cache;
mod graph;
mod rc;
mod renderer;
mod scene;

pub use graph::{ExternalResource, GraphResources, MetalGraphExecutor, PassContext};
pub use renderer::{AerionRenderer, RenderOptions};
pub use scene::MetalRenderScene;
pub use verion_gpu_metal::{Error, MetalContext};

use std::{ffi::c_void, ptr::NonNull};

use objc2::{rc::Retained, runtime::ProtocolObject};
use objc2_metal::{MTLBuffer, MTLDevice, MTLResourceOptions};

pub(crate) type Obj<T> = Retained<ProtocolObject<T>>;

/// Uploads `data` into a `StorageModeShared` Metal buffer. Empty slices allocate a 4-byte dummy
/// buffer so every shader table stays bindable.
pub(crate) fn upload_shared<T: Copy>(
    ctx: &MetalContext,
    data: &[T],
) -> Result<Obj<dyn MTLBuffer>, Error> {
    let zero = [0u8; 4];
    let (ptr, len) = if data.is_empty() {
        (zero.as_ptr().cast::<c_void>(), zero.len())
    } else {
        (data.as_ptr().cast::<c_void>(), size_of_val(data))
    };
    ctx.check_fits(len)?;
    ctx.note_upload(len);
    // SAFETY: `ptr` is valid for `len` bytes and Metal copies the bytes synchronously.
    unsafe {
        ctx.device().newBufferWithBytes_length_options(
            NonNull::new(ptr.cast_mut()).unwrap(),
            len,
            MTLResourceOptions::StorageModeShared,
        )
    }
    .ok_or(Error::Resource("buffer"))
}
