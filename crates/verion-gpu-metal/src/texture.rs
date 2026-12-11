//! Hardware 2D textures (`RGBA16Float`), GPU mipmap generation and Metal argument-buffer encoding
//! for `TexHeap` (`shaders/include/tex_heap.slang`).

use std::ptr::NonNull;

use objc2::runtime::ProtocolObject;
use objc2_metal::{
    MTLArgumentEncoder, MTLBlitCommandEncoder, MTLBuffer, MTLCommandBuffer, MTLCommandEncoder,
    MTLCommandQueue, MTLComputeCommandEncoder, MTLDevice, MTLOrigin, MTLPixelFormat, MTLRegion,
    MTLRenderCommandEncoder, MTLRenderStages, MTLResource, MTLResourceOptions, MTLResourceUsage,
    MTLSamplerAddressMode, MTLSamplerDescriptor, MTLSamplerMinMagFilter, MTLSamplerMipFilter,
    MTLSamplerState, MTLSize, MTLStorageMode, MTLTexture, MTLTextureDescriptor, MTLTextureUsage,
};
use verion_gpu::pack::{MAX_TEXTURES, mip_level_count, pack_rgba16f};
use verion_scene::Scene;

use crate::{Error, MetalContext, Obj};

/// Uploaded material textures (up to `MAX_TEXTURES`) and the shared trilinear repeat sampler.
pub struct TextureSet {
    rev: u64,
    textures: Vec<Obj<dyn MTLTexture>>,
    sampler: Obj<dyn MTLSamplerState>,
    uploaded_bytes: usize,
}

impl TextureSet {
    pub fn from_scene(
        ctx: &MetalContext,
        scene: &Scene,
        texture_images: &[usize],
        rev: u64,
    ) -> Result<Self, Error> {
        if texture_images.len() > MAX_TEXTURES {
            return Err(Error::Scene(format!(
                "scene exceeds {MAX_TEXTURES} material textures"
            )));
        }
        let sampler_desc = MTLSamplerDescriptor::new();
        sampler_desc.setMinFilter(MTLSamplerMinMagFilter::Linear);
        sampler_desc.setMagFilter(MTLSamplerMinMagFilter::Linear);
        sampler_desc.setMipFilter(MTLSamplerMipFilter::Linear);
        sampler_desc.setSAddressMode(MTLSamplerAddressMode::Repeat);
        sampler_desc.setTAddressMode(MTLSamplerAddressMode::Repeat);
        sampler_desc.setSupportArgumentBuffers(true);
        let sampler = ctx
            .device
            .newSamplerStateWithDescriptor(&sampler_desc)
            .ok_or(Error::Resource("texture sampler"))?;

        let mut textures = Vec::with_capacity(texture_images.len());
        let mut needs_mips = Vec::new();
        let mut uploaded_bytes = 0usize;

        for &img_idx in texture_images {
            let image = scene
                .images()
                .get(img_idx)
                .ok_or_else(|| Error::Scene("material refers to a missing image".into()))?;
            let (w, h) = (image.width() as usize, image.height() as usize);
            let levels = mip_level_count(image.width(), image.height());
            // RGBA16Float = 8 bytes/texel at level 0, ~4/3x with full mip chain.
            ctx.check_fits((w * h * 8 * 4) / 3 + 4096)?;

            // SAFETY: `w > 0 && h > 0` (`Image::new` enforces non-zero dimensions).
            let desc = unsafe {
                MTLTextureDescriptor::texture2DDescriptorWithPixelFormat_width_height_mipmapped(
                    MTLPixelFormat::RGBA16Float,
                    w,
                    h,
                    true,
                )
            };
            desc.setUsage(MTLTextureUsage::ShaderRead);
            desc.setStorageMode(MTLStorageMode::Shared);

            let tex = ctx
                .device
                .newTextureWithDescriptor(&desc)
                .ok_or(Error::Resource("2D texture"))?;

            let rgba = pack_rgba16f(image);
            let bytes_per_row = w * 8;
            let region = MTLRegion {
                origin: MTLOrigin { x: 0, y: 0, z: 0 },
                size: MTLSize {
                    width: w,
                    height: h,
                    depth: 1,
                },
            };
            // SAFETY: `rgba` holds `w * h * 4` u16 values (`w * h * 8` bytes), matching `region`.
            unsafe {
                tex.replaceRegion_mipmapLevel_withBytes_bytesPerRow(
                    region,
                    0,
                    NonNull::from(rgba.as_slice()).cast(),
                    bytes_per_row,
                );
            }
            let len = size_of_val(rgba.as_slice());
            ctx.note_upload(len);
            uploaded_bytes += len;
            if levels > 1 {
                needs_mips.push(textures.len());
            }
            textures.push(tex);
        }

        if !needs_mips.is_empty() {
            let cb = ctx
                .queue
                .commandBuffer()
                .ok_or(Error::Resource("command buffer"))?;
            let blit = cb
                .blitCommandEncoder()
                .ok_or(Error::Resource("blit encoder"))?;
            for idx in needs_mips {
                blit.generateMipmapsForTexture(&textures[idx]);
            }
            blit.endEncoding();
            cb.commit();
            cb.waitUntilCompleted();
        }

        Ok(Self {
            rev,
            textures,
            sampler,
            uploaded_bytes,
        })
    }

    pub fn rev(&self) -> u64 {
        self.rev
    }

    pub fn uploaded_bytes(&self) -> usize {
        self.uploaded_bytes
    }

    /// Encodes `textures[0..N]` and `linearSampler` (`MAX_TEXTURES`) into a new argument buffer
    /// matching `encoder`'s layout for `[[buffer(0)]]`.
    pub fn encode_argument_buffer(
        &self,
        ctx: &MetalContext,
        encoder: &ProtocolObject<dyn MTLArgumentEncoder>,
    ) -> Result<Obj<dyn MTLBuffer>, Error> {
        let len = encoder.encodedLength().max(4);
        ctx.check_fits(len)?;
        let buf = ctx
            .device
            .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
            .ok_or(Error::Resource("texture argument buffer"))?;
        // SAFETY: `buf` is at least `encoder.encodedLength()` bytes; texture indices `< len <= MAX_TEXTURES`
        // and sampler index `MAX_TEXTURES` match `TexHeap_default_0` in Slang-generated MSL.
        unsafe {
            encoder.setArgumentBuffer_offset(Some(&buf), 0);
            for (slot, tex) in self.textures.iter().enumerate() {
                encoder.setTexture_atIndex(Some(tex), slot);
            }
            encoder.setSamplerState_atIndex(Some(&self.sampler), MAX_TEXTURES);
        }
        Ok(buf)
    }

    /// Declares all textures in this set as resident for `enc`.
    pub fn use_resources(&self, enc: &ProtocolObject<dyn MTLComputeCommandEncoder>) {
        if self.textures.is_empty() {
            return;
        }
        let resources: Vec<NonNull<ProtocolObject<dyn MTLResource>>> = self
            .textures
            .iter()
            .map(|t| NonNull::from(ProtocolObject::from_ref(&**t)))
            .collect();
        if let Some(first) = NonNull::new(resources.as_ptr().cast_mut()) {
            // SAFETY: each `NonNull<ProtocolObject<dyn MTLResource>>` points to a texture kept alive
            // by `self.textures` through the command buffer's execution.
            unsafe {
                enc.useResources_count_usage(first, resources.len(), MTLResourceUsage::Read);
            }
        }
    }

    /// Declares all textures in this set as resident for fragment reads in `enc`.
    pub fn use_resources_render(&self, enc: &ProtocolObject<dyn MTLRenderCommandEncoder>) {
        if self.textures.is_empty() {
            return;
        }
        let resources: Vec<NonNull<ProtocolObject<dyn MTLResource>>> = self
            .textures
            .iter()
            .map(|t| NonNull::from(ProtocolObject::from_ref(&**t)))
            .collect();
        if let Some(first) = NonNull::new(resources.as_ptr().cast_mut()) {
            // SAFETY: each `NonNull<ProtocolObject<dyn MTLResource>>` points to a texture kept alive
            // by `self.textures` through the command buffer's execution.
            unsafe {
                enc.useResources_count_usage_stages(
                    first,
                    resources.len(),
                    MTLResourceUsage::Read,
                    MTLRenderStages::Fragment,
                );
            }
        }
    }
}
