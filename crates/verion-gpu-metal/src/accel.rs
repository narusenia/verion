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

/// The acceleration structures of meshes built before, by what they were built from. A scene
/// that is built again (an object added to a large scene) then takes the structure of every
/// mesh it still has and builds only the new ones.
#[derive(Default)]
pub(crate) struct BlasCache {
    /// Keyed by [`mesh_key`], with the number of the build that last asked for the entry.
    entries: std::collections::HashMap<[u64; 2], (Obj<dyn MTLAccelerationStructure>, u64)>,
    builds: u64,
}

/// Two independent 64-bit hashes of a mesh's points and triangles: equal meshes get the same
/// key whichever scene they come from, and two different meshes sharing all 128 bits does not
/// happen in practice.
fn mesh_key(positions: &[[f32; 3]], indices: &[u32]) -> [u64; 2] {
    let mut a = 0x9E37_79B9_7F4A_7C15 ^ positions.len() as u64;
    let mut b = 0xC2B2_AE3D_27D4_EB4F ^ indices.len() as u64;
    let mut mix = |word: u64| {
        a = (a ^ word)
            .wrapping_mul(0x0000_0100_0000_01B3)
            .rotate_left(29);
        b = (b.rotate_left(31) ^ word).wrapping_mul(0x9FB2_1C65_1E98_DF25);
    };
    for p in positions {
        mix(u64::from(p[0].to_bits()) | u64::from(p[1].to_bits()) << 32);
        mix(u64::from(p[2].to_bits()));
    }
    for pair in indices.chunks(2) {
        mix(u64::from(pair[0]) | u64::from(pair.get(1).copied().unwrap_or(u32::MAX)) << 32);
    }
    [a, b]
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
        let mut built = Self::build_new(ctx, &[(positions, indices)])?;
        Ok(built.pop().unwrap())
    }

    /// The BLASes of a whole scene. A mesh this context built in one of its last two scenes
    /// gets the structure it had (a structure is never changed once built, so scenes may share
    /// it); the others are built in one command buffer.
    pub fn build_all(
        ctx: &MetalContext,
        meshes: &[(&[[f32; 3]], &[u32])],
    ) -> Result<Vec<Self>, Error> {
        let keys: Vec<[u64; 2]> = meshes.iter().map(|(p, i)| mesh_key(p, i)).collect();
        let mut out: Vec<Option<Self>> = {
            let mut cache = ctx.blas_cache.lock().unwrap_or_else(|e| e.into_inner());
            cache.builds += 1;
            let build = cache.builds;
            keys.iter()
                .map(|key| {
                    cache.entries.get_mut(key).map(|(accel, used)| {
                        *used = build;
                        Self(accel.clone())
                    })
                })
                .collect()
        };
        // The lock is not held while the GPU builds, so another thread can build meanwhile.
        let missing: Vec<usize> = (0..meshes.len()).filter(|i| out[*i].is_none()).collect();
        let inputs: Vec<_> = missing.iter().map(|i| meshes[*i]).collect();
        let built = Self::build_new(ctx, &inputs)?;
        let mut cache = ctx.blas_cache.lock().unwrap_or_else(|e| e.into_inner());
        let build = cache.builds;
        for (i, blas) in missing.into_iter().zip(built) {
            cache.entries.insert(keys[i], (blas.0.clone(), build));
            out[i] = Some(blas);
        }
        // A mesh neither this scene nor the one before it has is let go.
        cache.entries.retain(|_, (_, used)| *used + 1 >= build);
        Ok(out.into_iter().flatten().collect())
    }

    /// Builds multiple BLASes in one command buffer so the GPU synchronizes once.
    fn build_new(ctx: &MetalContext, meshes: &[(&[[f32; 3]], &[u32])]) -> Result<Vec<Self>, Error> {
        if meshes.is_empty() {
            return Ok(Vec::new());
        }
        struct Job {
            _vertices: Obj<dyn MTLBuffer>,
            _indices: Obj<dyn MTLBuffer>,
            desc: Retained<MTLPrimitiveAccelerationStructureDescriptor>,
            accel: Obj<dyn MTLAccelerationStructure>,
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
                scratch,
            });
        }
        let cb = ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .accelerationStructureCommandEncoder()
            .ok_or(Error::Resource("acceleration structure encoder"))?;
        for job in &jobs {
            enc.buildAccelerationStructure_descriptor_scratchBuffer_scratchBufferOffset(
                &job.accel,
                &job.desc,
                &job.scratch,
                0,
            );
        }
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();
        Ok(jobs.into_iter().map(|j| Self(j.accel)).collect())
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
                    mask: 0xFF,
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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_scene_built_again_keeps_the_structures_of_the_meshes_it_still_has() {
        let Ok(ctx) = MetalContext::new() else {
            return;
        };
        let tri = |z: f32| vec![[0.0, 0.0, z], [1.0, 0.0, z], [0.0, 1.0, z]];
        let (a, b, c) = (tri(0.0), tri(1.0), tri(2.0));
        let idx = [0u32, 1, 2];
        let same = |x: &Blas, y: &Blas| std::ptr::addr_eq(x.raw(), y.raw());

        let first = Blas::build_all(&ctx, &[(&a, &idx), (&b, &idx)]).unwrap();
        let second = Blas::build_all(&ctx, &[(&b, &idx), (&c, &idx)]).unwrap();
        assert!(same(&first[1], &second[0]), "the mesh both scenes have");
        assert!(!same(&first[0], &second[1]), "a new mesh is built");

        // A mesh missing from two scenes in a row is let go and built anew when it returns.
        let third = Blas::build_all(&ctx, &[(&c, &idx)]).unwrap();
        assert!(same(&second[1], &third[0]));
        let fourth = Blas::build_all(&ctx, &[(&a, &idx)]).unwrap();
        assert!(!same(&first[0], &fourth[0]));

        // One mesh built on its own (a deformed mesh, every frame) is not kept.
        let alone = Blas::build(&ctx, &a, &idx).unwrap();
        assert!(!same(&alone, &fourth[0]));
    }
}
