//! Process-wide Metal library and pipeline state cache keyed by `(MTLDevice::registryID, key)`.
//!
//! `MTLComputePipelineState`, `MTLRenderPipelineState`, `MTLLibrary`, `MTLDepthStencilState`, and
//! `MTLArgumentEncoder` are immutable once created and thread-safe to share across `AerionRenderer`
//! instances on the same `MTLDevice`. Caching them process-wide makes scene rebuilds and viewport
//! restarts instantaneous (0 ms shader compilation instead of recompiling ~50k lines of MSL).

use std::{
    collections::HashMap,
    ptr::NonNull,
    sync::{Mutex, OnceLock},
};

use objc2_foundation::NSString;
use objc2_metal::{
    MTLArgumentEncoder, MTLCompareFunction, MTLComputePipelineState, MTLDataType,
    MTLDepthStencilDescriptor, MTLDepthStencilState, MTLDevice, MTLFunction,
    MTLFunctionConstantValues, MTLLibrary, MTLPixelFormat, MTLRenderPipelineDescriptor,
    MTLRenderPipelineState,
};

use crate::{Error, MetalContext, Obj};

struct SendObj<T: ?Sized>(Obj<T>);

// SAFETY: Metal immutable shader libraries, pipeline state objects, depth-stencil states, and
// argument encoders are documented thread-safe to share and retain across threads for the same
// `MTLDevice`.
unsafe impl<T: ?Sized> Send for SendObj<T> {}

impl<T: ?Sized> Clone for SendObj<T> {
    fn clone(&self) -> Self {
        Self(self.0.clone())
    }
}

pub(crate) type ComputeWithTex = (
    Obj<dyn MTLComputePipelineState>,
    Obj<dyn MTLArgumentEncoder>,
);

pub(crate) type VbufPipelines = (
    Obj<dyn MTLRenderPipelineState>,
    Obj<dyn MTLDepthStencilState>,
    Obj<dyn MTLArgumentEncoder>,
);

type CachedComputeWithTex = (
    SendObj<dyn MTLComputePipelineState>,
    SendObj<dyn MTLArgumentEncoder>,
);

type CachedVbuf = (
    SendObj<dyn MTLRenderPipelineState>,
    SendObj<dyn MTLDepthStencilState>,
    SendObj<dyn MTLArgumentEncoder>,
);

#[derive(Default)]
struct CacheStore {
    libraries: HashMap<(u64, &'static str), SendObj<dyn MTLLibrary>>,
    compute: HashMap<(u64, &'static str), SendObj<dyn MTLComputePipelineState>>,
    compute_tex: HashMap<(u64, &'static str), CachedComputeWithTex>,
    vbuf: HashMap<u64, CachedVbuf>,
}

static CACHE: OnceLock<Mutex<CacheStore>> = OnceLock::new();

fn store() -> std::sync::MutexGuard<'static, CacheStore> {
    CACHE
        .get_or_init(|| Mutex::new(CacheStore::default()))
        .lock()
        .unwrap_or_else(|e| e.into_inner())
}

fn device_id(ctx: &MetalContext) -> u64 {
    ctx.device().registryID()
}

pub(crate) fn get_or_compile_library(
    ctx: &MetalContext,
    key: &'static str,
    source: &str,
) -> Result<Obj<dyn MTLLibrary>, Error> {
    let dev = device_id(ctx);
    if let Some(lib) = store().libraries.get(&(dev, key)) {
        return Ok(lib.0.clone());
    }
    let lib = ctx
        .device()
        .newLibraryWithSource_options_error(&NSString::from_str(source), None)
        .map_err(|e| Error::Shader(format!("{key}: {e}")))?;
    store().libraries.insert((dev, key), SendObj(lib.clone()));
    Ok(lib)
}

pub(crate) fn get_or_compile_compute(
    ctx: &MetalContext,
    source: &str,
    entry: &'static str,
) -> Result<Obj<dyn MTLComputePipelineState>, Error> {
    let dev = device_id(ctx);
    if let Some(pipe) = store().compute.get(&(dev, entry)) {
        return Ok(pipe.0.clone());
    }
    let lib = get_or_compile_library(ctx, entry, source)?;
    let func = lib
        .newFunctionWithName(&NSString::from_str(entry))
        .ok_or_else(|| Error::Shader(format!("{entry} entry point not found")))?;
    let pipe = ctx
        .device()
        .newComputePipelineStateWithFunction_error(&func)
        .map_err(|e| Error::Shader(format!("{entry} PSO: {e}")))?;
    store().compute.insert((dev, entry), SendObj(pipe.clone()));
    Ok(pipe)
}

pub(crate) fn get_or_compile_compute_with_tex_heap(
    ctx: &MetalContext,
    source: &str,
    entry: &'static str,
) -> Result<ComputeWithTex, Error> {
    let dev = device_id(ctx);
    if let Some((pipe, enc)) = store().compute_tex.get(&(dev, entry)) {
        return Ok((pipe.0.clone(), enc.0.clone()));
    }
    let lib = get_or_compile_library(ctx, entry, source)?;
    let func = lib
        .newFunctionWithName(&NSString::from_str(entry))
        .ok_or_else(|| Error::Shader(format!("{entry} entry point not found")))?;
    // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
    let tex_enc = unsafe { func.newArgumentEncoderWithBufferIndex(0) };
    let pipe = ctx
        .device()
        .newComputePipelineStateWithFunction_error(&func)
        .map_err(|e| Error::Shader(format!("{entry} PSO: {e}")))?;
    store().compute_tex.insert(
        (dev, entry),
        (SendObj(pipe.clone()), SendObj(tex_enc.clone())),
    );
    Ok((pipe, tex_enc))
}

pub(crate) fn get_or_compile_specialized_with_tex_heap(
    ctx: &MetalContext,
    lib_key: &'static str,
    source: &str,
    entry: &'static str,
    variant_key: &'static str,
    bool_constants: &[(usize, bool)],
) -> Result<ComputeWithTex, Error> {
    let dev = device_id(ctx);
    if let Some((pipe, enc)) = store().compute_tex.get(&(dev, variant_key)) {
        return Ok((pipe.0.clone(), enc.0.clone()));
    }
    let lib = get_or_compile_library(ctx, lib_key, source)?;
    let fcv = MTLFunctionConstantValues::new();
    for &(idx, val) in bool_constants {
        // SAFETY: `idx` matches a `bool` `[[function_constant(idx)]]` in the Slang-compiled MSL.
        unsafe {
            fcv.setConstantValue_type_atIndex(NonNull::from(&val).cast(), MTLDataType::Bool, idx);
        }
    }
    let func: Obj<dyn MTLFunction> = lib
        .newFunctionWithName_constantValues_error(&NSString::from_str(entry), &fcv)
        .map_err(|e| Error::Shader(format!("{variant_key} fn: {e}")))?;
    // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
    let tex_enc = unsafe { func.newArgumentEncoderWithBufferIndex(0) };
    let pipe = ctx
        .device()
        .newComputePipelineStateWithFunction_error(&func)
        .map_err(|e| Error::Shader(format!("{variant_key} PSO: {e}")))?;
    store().compute_tex.insert(
        (dev, variant_key),
        (SendObj(pipe.clone()), SendObj(tex_enc.clone())),
    );
    Ok((pipe, tex_enc))
}

pub(crate) fn get_or_compile_vbuf(
    ctx: &MetalContext,
    source: &str,
) -> Result<VbufPipelines, Error> {
    let dev = device_id(ctx);
    if let Some((p, ds, enc)) = store().vbuf.get(&dev) {
        return Ok((p.0.clone(), ds.0.clone(), enc.0.clone()));
    }
    let vlib = get_or_compile_library(ctx, "vbuffer", source)?;
    let vs = vlib
        .newFunctionWithName(&NSString::from_str("vsMain"))
        .ok_or_else(|| Error::Shader("vsMain not found".into()))?;
    let fs = vlib
        .newFunctionWithName(&NSString::from_str("fsMain"))
        .ok_or_else(|| Error::Shader("fsMain not found".into()))?;
    // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang in `vbuffer.metal`.
    let vbuf_tex_enc = unsafe { fs.newArgumentEncoderWithBufferIndex(0) };
    let rdesc = MTLRenderPipelineDescriptor::new();
    rdesc.setVertexFunction(Some(&vs));
    rdesc.setFragmentFunction(Some(&fs));
    // SAFETY: color attachment 0 always exists on a newly allocated descriptor.
    let ca0 = unsafe { rdesc.colorAttachments().objectAtIndexedSubscript(0) };
    ca0.setPixelFormat(MTLPixelFormat::RG32Uint);
    rdesc.setDepthAttachmentPixelFormat(MTLPixelFormat::Depth32Float);
    let vbuf_pipe = ctx
        .device()
        .newRenderPipelineStateWithDescriptor_error(&rdesc)
        .map_err(|e| Error::Shader(e.to_string()))?;

    let ddesc = MTLDepthStencilDescriptor::new();
    ddesc.setDepthCompareFunction(MTLCompareFunction::Less);
    ddesc.setDepthWriteEnabled(true);
    let depth_state = ctx
        .device()
        .newDepthStencilStateWithDescriptor(&ddesc)
        .ok_or(Error::Resource("depth stencil state"))?;

    store().vbuf.insert(
        dev,
        (
            SendObj(vbuf_pipe.clone()),
            SendObj(depth_state.clone()),
            SendObj(vbuf_tex_enc.clone()),
        ),
    );
    Ok((vbuf_pipe, depth_state, vbuf_tex_enc))
}
