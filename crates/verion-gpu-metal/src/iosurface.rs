//! Zero-copy macOS `IOSurface` + `MTLTexture` viewport sharing.
//!
//! Creates a hardware-shareable `IOSurface` backed by linear `RGBA32Float` memory and wraps it as
//! an `MTLTexture` on the renderer's `MTLDevice`. External DCC viewports (Blender Metal/OpenGL,
//! Vulkan `VK_EXT_metal_objects`, Syphon, or another Metal device) can import the surface directly
//! via its global [`IOSurfaceID`](SharedSurface::iosurface_id), `IOSurfaceRef`, or `id<MTLTexture>`
//! without CPU readback.

use std::ffi::c_void;

use objc2::{
    encode::{Encoding, RefEncode},
    msg_send,
    rc::Retained,
    runtime::ProtocolObject,
};
use objc2_foundation::{NSDictionary, NSNumber, NSString};
use objc2_metal::{
    MTLBuffer, MTLPixelFormat, MTLStorageMode, MTLTexture, MTLTextureDescriptor, MTLTextureUsage,
};

use crate::{Error, MetalContext, Obj};

/// Opaque CoreFoundation/IOSurface type with exact Objective-C encoding `^{__IOSurface=}`.
#[repr(C)]
struct IoSurfaceOpaque {
    _opaque: [u8; 0],
}

// SAFETY: Matches Apple's `IOSurfaceRef` (`struct __IOSurface *`) Objective-C type encoding.
unsafe impl RefEncode for IoSurfaceOpaque {
    const ENCODING_REF: Encoding = Encoding::Pointer(&Encoding::Struct("__IOSurface", &[]));
}

type IoSurfaceRef = *mut IoSurfaceOpaque;

/// `kCVPixelFormatType_128RGBAFloat` (`'RGfA'`).
const PIXEL_FORMAT_128_RGBA_FLOAT: u32 = u32::from_be_bytes(*b"RGfA");

#[link(name = "IOSurface", kind = "framework")]
unsafe extern "C" {
    fn IOSurfaceCreate(properties: *const c_void) -> IoSurfaceRef;
    fn IOSurfaceGetID(buffer: IoSurfaceRef) -> u32;
    fn IOSurfaceGetBytesPerRow(buffer: IoSurfaceRef) -> usize;
    fn IOSurfaceGetBaseAddress(buffer: IoSurfaceRef) -> *mut c_void;
    fn IOSurfaceLock(buffer: IoSurfaceRef, options: u32, seed: *mut u32) -> i32;
    fn IOSurfaceUnlock(buffer: IoSurfaceRef, options: u32, seed: *mut u32) -> i32;
}

#[link(name = "CoreFoundation", kind = "framework")]
unsafe extern "C" {
    fn CFRelease(cf: *const c_void);
}

/// An `IOSurface`-backed `RGBA32Float` `MTLTexture` suitable for zero-copy viewport presentation.
pub struct SharedSurface {
    surface: IoSurfaceRef,
    texture: Obj<dyn MTLTexture>,
    iosurface_id: u32,
    width: u32,
    height: u32,
    bytes_per_row: usize,
}

// SAFETY: `IOSurfaceRef` and `id<MTLTexture>` are reference-counted, thread-safe kernel/Metal
// objects; all CPU writes are bracketed by `IOSurfaceLock` / `IOSurfaceUnlock`.
unsafe impl Send for SharedSurface {}
unsafe impl Sync for SharedSurface {}

impl Drop for SharedSurface {
    fn drop(&mut self) {
        if !self.surface.is_null() {
            // SAFETY: `self.surface` was returned by `IOSurfaceCreate` with +1 ownership.
            unsafe { CFRelease(self.surface.cast()) };
            self.surface = std::ptr::null_mut();
        }
    }
}

impl SharedSurface {
    /// Allocates a new `width x height` linear `RGBA32Float` `IOSurface` and binds an `MTLTexture`
    /// to it on `ctx.device()`.
    pub fn new(ctx: &MetalContext, width: u32, height: u32) -> Result<Self, Error> {
        if width == 0 || height == 0 {
            return Err(Error::Resource(
                "shared surface dimensions must be non-zero",
            ));
        }
        let bytes_per_element: usize = 16; // 4 * sizeof(f32)
        // Metal requires linear IOSurface rows to be at least 16-byte aligned; 64-byte alignment
        // satisfies Apple Silicon cache-line and texture-pitch rules across all GPUs.
        let bytes_per_row = (width as usize * bytes_per_element).next_multiple_of(64);
        let alloc_size = bytes_per_row
            .checked_mul(height as usize)
            .ok_or(Error::Resource("shared surface size overflow"))?;

        let k_width = NSString::from_str("IOSurfaceWidth");
        let k_height = NSString::from_str("IOSurfaceHeight");
        let k_bpe = NSString::from_str("IOSurfaceBytesPerElement");
        let k_bpr = NSString::from_str("IOSurfaceBytesPerRow");
        let k_alloc = NSString::from_str("IOSurfaceAllocSize");
        let k_fmt = NSString::from_str("IOSurfacePixelFormat");

        let v_width = NSNumber::new_u32(width);
        let v_height = NSNumber::new_u32(height);
        let v_bpe = NSNumber::new_usize(bytes_per_element);
        let v_bpr = NSNumber::new_usize(bytes_per_row);
        let v_alloc = NSNumber::new_usize(alloc_size);
        let v_fmt = NSNumber::new_u32(PIXEL_FORMAT_128_RGBA_FLOAT);

        let keys: [&NSString; 6] = [&k_width, &k_height, &k_bpe, &k_bpr, &k_alloc, &k_fmt];
        let vals: [&NSNumber; 6] = [&v_width, &v_height, &v_bpe, &v_bpr, &v_alloc, &v_fmt];
        let dict = NSDictionary::from_slices(&keys, &vals);

        // SAFETY: `NSDictionary` is toll-free bridged to `CFDictionaryRef`.
        let surface = unsafe { IOSurfaceCreate((&*dict as *const NSDictionary<_, _>).cast()) };
        if surface.is_null() {
            return Err(Error::Resource("IOSurfaceCreate"));
        }

        // SAFETY: `surface` is a valid non-null `IOSurfaceRef`.
        let iosurface_id = unsafe { IOSurfaceGetID(surface) };
        let actual_bpr = unsafe { IOSurfaceGetBytesPerRow(surface) };

        let desc = unsafe {
            MTLTextureDescriptor::texture2DDescriptorWithPixelFormat_width_height_mipmapped(
                MTLPixelFormat::RGBA32Float,
                width as usize,
                height as usize,
                false,
            )
        };
        desc.setUsage(MTLTextureUsage::ShaderRead | MTLTextureUsage::ShaderWrite);
        desc.setStorageMode(MTLStorageMode::Shared);

        // SAFETY: `newTextureWithDescriptor:iosurface:plane:` returns an owned (+1) `MTLTexture`
        // backed by `surface`. `objc2::msg_send!` adopts the +1 retain from `new*` selectors.
        let texture: Option<Retained<ProtocolObject<dyn MTLTexture>>> = unsafe {
            msg_send![
                ctx.device(),
                newTextureWithDescriptor: &*desc,
                iosurface: surface,
                plane: 0usize
            ]
        };
        let Some(texture) = texture else {
            unsafe { CFRelease(surface.cast()) };
            return Err(Error::Resource("newTextureWithDescriptor:iosurface:plane:"));
        };

        Ok(Self {
            surface,
            texture,
            iosurface_id,
            width,
            height,
            bytes_per_row: actual_bpr,
        })
    }

    /// Global macOS `IOSurfaceID` for cross-API / cross-process import (`IOSurfaceLookup`).
    pub fn iosurface_id(&self) -> u32 {
        self.iosurface_id
    }

    /// The zero-copy `RGBA32Float` `MTLTexture` backed by this `IOSurface`.
    pub fn mtl_texture(&self) -> &ProtocolObject<dyn MTLTexture> {
        &self.texture
    }

    /// Raw `id<MTLTexture>` pointer valid for the lifetime of this [`SharedSurface`].
    pub fn mtl_texture_ptr(&self) -> *const c_void {
        Retained::as_ptr(&self.texture).cast()
    }

    /// Raw `IOSurfaceRef` pointer valid for the lifetime of this [`SharedSurface`].
    pub fn iosurface_ptr(&self) -> *const c_void {
        self.surface.cast()
    }

    pub fn dimensions(&self) -> (u32, u32) {
        (self.width, self.height)
    }

    pub fn bytes_per_row(&self) -> usize {
        self.bytes_per_row
    }

    /// Writes `width * height` linear RGB pixels (`alpha = 1.0`) directly into the `IOSurface`'s
    /// unified memory.
    pub fn write_rgb_f32(&self, rgb: &[[f32; 3]]) -> Result<(), Error> {
        let w = self.width as usize;
        let h = self.height as usize;
        if rgb.len() != w * h {
            return Err(Error::Scene(format!(
                "shared surface write_rgb_f32 expected {} pixels, got {}",
                w * h,
                rgb.len()
            )));
        }
        // SAFETY: `self.surface` is valid and locked exclusively before writing.
        unsafe {
            if IOSurfaceLock(self.surface, 0, std::ptr::null_mut()) != 0 {
                return Err(Error::Resource("IOSurfaceLock"));
            }
            let base = IOSurfaceGetBaseAddress(self.surface).cast::<u8>();
            for y in 0..h {
                let row_dst = base.add(y * self.bytes_per_row).cast::<[f32; 4]>();
                let row_src = &rgb[y * w..(y + 1) * w];
                for (x, p) in row_src.iter().enumerate() {
                    row_dst.add(x).write([p[0], p[1], p[2], 1.0]);
                }
            }
            IOSurfaceUnlock(self.surface, 0, std::ptr::null_mut());
        }
        Ok(())
    }

    /// Copies a shared GPU `MTLBuffer` holding `width * height * 3` packed `f32` values (scaled by
    /// `scale`, e.g. `1.0` for Aerion beauty or `1.0 / samples` for a Verion accumulation buffer)
    /// directly into the `IOSurface` unified memory with zero intermediate heap allocation.
    pub fn copy_from_rgb_buffer(
        &self,
        buf: &ProtocolObject<dyn MTLBuffer>,
        scale: f32,
    ) -> Result<(), Error> {
        let w = self.width as usize;
        let h = self.height as usize;
        let needed_bytes = w * h * 3 * std::mem::size_of::<f32>();
        if buf.length() < needed_bytes {
            return Err(Error::Scene(format!(
                "source Metal buffer ({} bytes) smaller than {}x{} RGB32F ({needed_bytes} bytes)",
                buf.length(),
                self.width,
                self.height
            )));
        }
        // SAFETY: `buf` is a shared Metal buffer whose length >= `needed_bytes`, and `self.surface`
        // is locked before writing into its unified backing store.
        unsafe {
            let src = std::slice::from_raw_parts(buf.contents().as_ptr().cast::<f32>(), w * h * 3);
            if IOSurfaceLock(self.surface, 0, std::ptr::null_mut()) != 0 {
                return Err(Error::Resource("IOSurfaceLock"));
            }
            let base = IOSurfaceGetBaseAddress(self.surface).cast::<u8>();
            for y in 0..h {
                let row_dst = base.add(y * self.bytes_per_row).cast::<[f32; 4]>();
                let row_off = y * w * 3;
                for x in 0..w {
                    let i = row_off + x * 3;
                    row_dst.add(x).write([
                        src[i] * scale,
                        src[i + 1] * scale,
                        src[i + 2] * scale,
                        1.0,
                    ]);
                }
            }
            IOSurfaceUnlock(self.surface, 0, std::ptr::null_mut());
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use objc2_metal::{MTLOrigin, MTLRegion, MTLSize};

    #[test]
    fn shared_surface_creates_iosurface_and_mtl_texture() {
        let Ok(ctx) = MetalContext::new() else {
            return; // skip cleanly on headless CI without Metal RT GPU
        };
        let surf = SharedSurface::new(&ctx, 8, 4).expect("create SharedSurface");
        assert_ne!(surf.iosurface_id(), 0);
        assert!(!surf.mtl_texture_ptr().is_null());
        assert!(!surf.iosurface_ptr().is_null());
        assert_eq!(surf.dimensions(), (8, 4));
        assert!(surf.bytes_per_row() >= 8 * 16);

        let pixels: Vec<[f32; 3]> = (0..32)
            .map(|i| [i as f32 * 0.25, 1.5, (31 - i) as f32])
            .collect();
        surf.write_rgb_f32(&pixels).expect("write_rgb_f32");

        // Verify Metal reads the exact float32 pixels from the IOSurface-backed MTLTexture.
        let mut out = vec![[0.0f32; 4]; 32];
        let region = MTLRegion {
            origin: MTLOrigin { x: 0, y: 0, z: 0 },
            size: MTLSize {
                width: 8,
                height: 4,
                depth: 1,
            },
        };
        unsafe {
            surf.mtl_texture()
                .getBytes_bytesPerRow_fromRegion_mipmapLevel(
                    std::ptr::NonNull::new(out.as_mut_ptr().cast()).unwrap(),
                    8 * 16,
                    region,
                    0,
                );
        }
        for (i, (got, exp)) in out.iter().zip(&pixels).enumerate() {
            assert_eq!(got[0], exp[0], "pixel {i} R mismatch");
            assert_eq!(got[1], exp[1], "pixel {i} G mismatch");
            assert_eq!(got[2], exp[2], "pixel {i} B mismatch");
            assert_eq!(got[3], 1.0, "pixel {i} A mismatch");
        }
    }
}
