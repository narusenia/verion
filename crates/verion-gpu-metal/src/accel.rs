//! Bottom- and top-level acceleration structures.

use std::{ffi::c_void, ptr::NonNull};

use objc2::{rc::Retained, runtime::ProtocolObject};
use objc2_foundation::NSArray;
use objc2_metal::{
    MTLAccelerationStructure, MTLAccelerationStructureCommandEncoder,
    MTLAccelerationStructureDescriptor, MTLAccelerationStructureInstanceDescriptor,
    MTLAccelerationStructureInstanceOptions, MTLAccelerationStructureTriangleGeometryDescriptor,
    MTLBuffer, MTLCommandBuffer, MTLCommandEncoder, MTLCommandQueue, MTLDevice, MTLIndexType,
    MTLInstanceAccelerationStructureDescriptor, MTLPackedFloat3, MTLPackedFloat4x3,
    MTLPrimitiveAccelerationStructureDescriptor, MTLResourceOptions,
};

use crate::{Error, MetalContext, Obj};

fn shared_buffer<T: Copy>(ctx: &MetalContext, data: &[T]) -> Result<Obj<dyn MTLBuffer>, Error> {
    let ptr = NonNull::new(data.as_ptr().cast_mut().cast::<c_void>())
        .ok_or(Error::Resource("empty buffer"))?;
    ctx.check_fits(size_of_val(data))?;
    ctx.note_upload(size_of_val(data));
    // SAFETY: `ptr` points to `size_of_val(data)` readable bytes; Metal copies them.
    unsafe {
        ctx.device.newBufferWithBytes_length_options(
            ptr,
            size_of_val(data),
            MTLResourceOptions::StorageModeShared,
        )
    }
    .ok_or(Error::Resource("buffer"))
}

/// Builds on the GPU and blocks until the structure is ready.
fn build(
    ctx: &MetalContext,
    desc: &MTLAccelerationStructureDescriptor,
) -> Result<Obj<dyn MTLAccelerationStructure>, Error> {
    let sizes = ctx.device.accelerationStructureSizesWithDescriptor(desc);
    let accel = ctx
        .device
        .newAccelerationStructureWithSize(sizes.accelerationStructureSize)
        .ok_or(Error::Resource("acceleration structure"))?;
    let scratch = ctx
        .device
        .newBufferWithLength_options(
            sizes.buildScratchBufferSize,
            MTLResourceOptions::StorageModePrivate,
        )
        .ok_or(Error::Resource("build scratch buffer"))?;
    let cb = ctx
        .queue
        .commandBuffer()
        .ok_or(Error::Resource("command buffer"))?;
    let enc = cb
        .accelerationStructureCommandEncoder()
        .ok_or(Error::Resource("acceleration structure encoder"))?;
    enc.buildAccelerationStructure_descriptor_scratchBuffer_scratchBufferOffset(
        &accel, desc, &scratch, 0,
    );
    enc.endEncoding();
    cb.commit();
    cb.waitUntilCompleted();
    Ok(accel)
}

/// Triangle mesh acceleration structure.
pub struct Blas(pub(crate) Obj<dyn MTLAccelerationStructure>);

impl Blas {
    /// `positions` are tightly packed `xyz` floats; `indices` are triangle vertex indices (a multiple of 3).
    pub fn build(
        ctx: &MetalContext,
        positions: &[[f32; 3]],
        indices: &[u32],
    ) -> Result<Self, Error> {
        let mut built = Self::build_all(ctx, &[(positions, indices)])?;
        Ok(built.pop().unwrap())
    }

    /// Builds multiple BLASes in one command buffer so the GPU synchronizes once.
    pub fn build_all(
        ctx: &MetalContext,
        meshes: &[(&[[f32; 3]], &[u32])],
    ) -> Result<Vec<Self>, Error> {
        if meshes.is_empty() {
            return Ok(Vec::new());
        }
        struct Job {
            _vertices: Obj<dyn MTLBuffer>,
            _indices: Obj<dyn MTLBuffer>,
            desc: Retained<MTLPrimitiveAccelerationStructureDescriptor>,
            accel: Obj<dyn MTLAccelerationStructure>,
            orig_size: usize,
            scratch: Obj<dyn MTLBuffer>,
        }
        let mut jobs = Vec::with_capacity(meshes.len());
        for &(positions, indices) in meshes {
            if indices.is_empty() || !indices.len().is_multiple_of(3) {
                return Err(Error::Resource(
                    "index count must be a non-zero multiple of 3",
                ));
            }
            if indices.iter().any(|&i| i as usize >= positions.len()) {
                return Err(Error::Resource("index out of range"));
            }
            let vertices = shared_buffer(ctx, positions)?;
            let index_buf = shared_buffer(ctx, indices)?;
            let tri = MTLAccelerationStructureTriangleGeometryDescriptor::descriptor();
            tri.setVertexBuffer(Some(&vertices));
            tri.setVertexStride(size_of::<[f32; 3]>());
            tri.setIndexBuffer(Some(&index_buf));
            tri.setIndexType(MTLIndexType::UInt32);
            tri.setTriangleCount(indices.len() / 3);
            let desc = MTLPrimitiveAccelerationStructureDescriptor::descriptor();
            desc.setGeometryDescriptors(Some(&NSArray::from_retained_slice(&[
                Retained::into_super(tri),
            ])));
            let sizes = ctx.device.accelerationStructureSizesWithDescriptor(&desc);
            let accel = ctx
                .device
                .newAccelerationStructureWithSize(sizes.accelerationStructureSize)
                .ok_or(Error::Resource("acceleration structure"))?;
            let scratch = ctx
                .device
                .newBufferWithLength_options(
                    sizes.buildScratchBufferSize,
                    MTLResourceOptions::StorageModePrivate,
                )
                .ok_or(Error::Resource("build scratch buffer"))?;
            jobs.push(Job {
                _vertices: vertices,
                _indices: index_buf,
                desc,
                accel,
                orig_size: sizes.accelerationStructureSize,
                scratch,
            });
        }
        // Size query buffer: one 32-bit compacted byte size per BLAS.
        let size_buf = ctx
            .device
            .newBufferWithLength_options(
                (jobs.len() * size_of::<u32>()).max(4),
                MTLResourceOptions::StorageModeShared,
            )
            .ok_or(Error::Resource("compacted size buffer"))?;

        let cb = ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .accelerationStructureCommandEncoder()
            .ok_or(Error::Resource("acceleration structure encoder"))?;
        for (i, job) in jobs.iter().enumerate() {
            enc.buildAccelerationStructure_descriptor_scratchBuffer_scratchBufferOffset(
                &job.accel,
                &job.desc,
                &job.scratch,
                0,
            );
            enc.writeCompactedAccelerationStructureSize_toBuffer_offset(
                &job.accel,
                &size_buf,
                i * size_of::<u32>(),
            );
        }
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();

        // Compact BLASes whose compacted footprint is strictly smaller than the initial build,
        // freeing surplus VRAM and improving BVH cache density during ray traversal.
        // SAFETY: `cb` completed and `size_buf` holds `jobs.len()` `u32` byte counts.
        let compacted_sizes = unsafe {
            std::slice::from_raw_parts(size_buf.contents().as_ptr().cast::<u32>(), jobs.len())
        };
        let mut results: Vec<Obj<dyn MTLAccelerationStructure>> = Vec::with_capacity(jobs.len());
        let mut compact_pairs: Vec<(usize, Obj<dyn MTLAccelerationStructure>)> = Vec::new();
        for (i, job) in jobs.iter().enumerate() {
            let cs = compacted_sizes[i] as usize;
            if cs > 0
                && cs < job.orig_size
                && let Some(dst) = ctx.device.newAccelerationStructureWithSize(cs)
            {
                results.push(dst.clone());
                compact_pairs.push((i, dst));
            } else {
                results.push(job.accel.clone());
            }
        }
        if !compact_pairs.is_empty() {
            let cb2 = ctx
                .queue
                .commandBuffer()
                .ok_or(Error::Resource("compaction command buffer"))?;
            let enc2 = cb2
                .accelerationStructureCommandEncoder()
                .ok_or(Error::Resource("compaction encoder"))?;
            for (i, dst) in &compact_pairs {
                enc2.copyAndCompactAccelerationStructure_toAccelerationStructure(
                    &jobs[*i].accel,
                    dst,
                );
            }
            enc2.endEncoding();
            cb2.commit();
            cb2.waitUntilCompleted();
        }
        Ok(results.into_iter().map(Self).collect())
    }

    pub fn raw(&self) -> &ProtocolObject<dyn MTLAccelerationStructure> {
        &self.0
    }
}

/// One placed copy of a BLAS.
pub struct Instance {
    /// Index into the `blases` slice passed to [`Tlas::build`].
    pub blas: u32,
    /// Row-major 3x4 object-to-world transform.
    pub transform: [[f32; 4]; 3],
    /// 8-bit hardware ray visibility mask (`instance_flags::RAY_MASK`).
    pub mask: u8,
}

impl Instance {
    pub const IDENTITY: [[f32; 4]; 3] = [
        [1.0, 0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [0.0, 0.0, 1.0, 0.0],
    ];
}

/// Instance-level acceleration structure; keeps its BLASes alive.
pub struct Tlas {
    accel: Obj<dyn MTLAccelerationStructure>,
    blases: Vec<Obj<dyn MTLAccelerationStructure>>,
}

impl Tlas {
    pub fn build(
        ctx: &MetalContext,
        blases: &[&Blas],
        instances: &[Instance],
    ) -> Result<Self, Error> {
        if instances.is_empty() {
            return Err(Error::Resource("no instances"));
        }
        if instances.iter().any(|i| i.blas as usize >= blases.len()) {
            return Err(Error::Resource("instance references a missing BLAS"));
        }
        let descs: Vec<_> = instances
            .iter()
            .map(|i| {
                let col = |c: usize| MTLPackedFloat3 {
                    x: i.transform[0][c],
                    y: i.transform[1][c],
                    z: i.transform[2][c],
                };
                MTLAccelerationStructureInstanceDescriptor {
                    transformationMatrix: MTLPackedFloat4x3 {
                        columns: [col(0), col(1), col(2), col(3)],
                    },
                    options: MTLAccelerationStructureInstanceOptions::Opaque,
                    mask: u32::from(i.mask),
                    intersectionFunctionTableOffset: 0,
                    accelerationStructureIndex: i.blas,
                }
            })
            .collect();
        let inst_buf = shared_buffer(ctx, &descs)?;
        let raw: Vec<Obj<dyn MTLAccelerationStructure>> =
            blases.iter().map(|b| b.0.clone()).collect();
        let desc = MTLInstanceAccelerationStructureDescriptor::descriptor();
        desc.setInstanceDescriptorBuffer(Some(&inst_buf));
        desc.setInstanceCount(instances.len());
        desc.setInstancedAccelerationStructures(Some(&NSArray::from_retained_slice(&raw)));
        let accel = build(ctx, &desc)?;
        Ok(Self { accel, blases: raw })
    }

    pub fn raw(&self) -> &ProtocolObject<dyn MTLAccelerationStructure> {
        &self.accel
    }

    /// BLASes that must be passed to `useResource` when tracing against this TLAS.
    pub fn blases(&self) -> &[Obj<dyn MTLAccelerationStructure>] {
        &self.blases
    }
}
