//! M8 item 7 hardware motion-AS spike (REQ-ACC-005 / REQ-GPU-006).
//!
//! Verifies Metal's native 2-keyframe Motion BLAS (deforming vertices) and Motion TLAS (rigid
//! instance transform) on Apple Silicon via `objc2-metal`, and measures AS size and build time
//! against static BLAS/TLAS so ADR-0024 can compare hardware motion AS against portable Slang
//! time-sliced accumulation.
#![cfg(target_os = "macos")]

use std::{ffi::c_void, ptr::NonNull, time::Instant};

use objc2::{rc::Retained, runtime::ProtocolObject};
use objc2_foundation::{NSArray, NSString};
use objc2_metal::{
    MTLAccelerationStructure, MTLAccelerationStructureCommandEncoder,
    MTLAccelerationStructureDescriptor, MTLAccelerationStructureInstanceDescriptorType,
    MTLAccelerationStructureInstanceOptions, MTLAccelerationStructureMotionInstanceDescriptor,
    MTLAccelerationStructureMotionTriangleGeometryDescriptor,
    MTLAccelerationStructureTriangleGeometryDescriptor, MTLBuffer, MTLCommandBuffer,
    MTLCommandEncoder, MTLCommandQueue, MTLComputeCommandEncoder, MTLDevice, MTLIndexType,
    MTLInstanceAccelerationStructureDescriptor, MTLLibrary, MTLMotionBorderMode,
    MTLMotionKeyframeData, MTLPackedFloat3, MTLPackedFloat4x3,
    MTLPrimitiveAccelerationStructureDescriptor, MTLResourceOptions, MTLResourceUsage, MTLSize,
};
use verion_gpu_metal::MetalContext;

const SPIKE_MSL: &str = r#"
#include <metal_stdlib>
using namespace metal;
using namespace metal::raytracing;

struct Params {
    float time;
    float ox;
    float oy;
};

kernel void trace_motion(
    acceleration_structure<instancing, primitive_motion, instance_motion> tlas [[buffer(0)]],
    constant Params& p [[buffer(1)]],
    device float* out_t [[buffer(2)]],
    uint tid [[thread_position_in_grid]]
) {
    if (tid > 0) return;
    intersector<triangle_data, instancing, world_space_data, primitive_motion, instance_motion> inter;
    inter.assume_geometry_type(geometry_type::triangle);
    inter.force_opacity(forced_opacity::opaque);
    ray r;
    r.origin = float3(p.ox, p.oy, 2.0);
    r.direction = float3(0.0, 0.0, -1.0);
    r.min_distance = 0.0;
    r.max_distance = 100.0;
    auto hit = inter.intersect(r, tlas, 0xFF, p.time);
    out_t[0] = (hit.type == intersection_type::triangle) ? hit.distance : -1.0;
}
"#;

fn shared_buf<T: Copy>(ctx: &MetalContext, data: &[T]) -> Retained<ProtocolObject<dyn MTLBuffer>> {
    let ptr = NonNull::new(data.as_ptr().cast_mut().cast::<c_void>()).unwrap();
    // SAFETY: `ptr` points to `size_of_val(data)` initialized bytes; Metal copies them.
    unsafe {
        ctx.device()
            .newBufferWithBytes_length_options(
                ptr,
                size_of_val(data),
                MTLResourceOptions::StorageModeShared,
            )
            .expect("buffer")
    }
}

fn build_as(
    ctx: &MetalContext,
    desc: &MTLAccelerationStructureDescriptor,
) -> (
    Retained<ProtocolObject<dyn MTLAccelerationStructure>>,
    usize,
    f64,
) {
    let t0 = Instant::now();
    let sizes = ctx.device().accelerationStructureSizesWithDescriptor(desc);
    let accel = ctx
        .device()
        .newAccelerationStructureWithSize(sizes.accelerationStructureSize)
        .expect("acceleration structure");
    let scratch = ctx
        .device()
        .newBufferWithLength_options(
            sizes.buildScratchBufferSize,
            MTLResourceOptions::StorageModePrivate,
        )
        .expect("scratch");
    let cb = ctx.queue().commandBuffer().expect("cb");
    let enc = cb.accelerationStructureCommandEncoder().expect("as enc");
    enc.buildAccelerationStructure_descriptor_scratchBuffer_scratchBufferOffset(
        &accel, desc, &scratch, 0,
    );
    enc.endEncoding();
    cb.commit();
    cb.waitUntilCompleted();
    (
        accel,
        sizes.accelerationStructureSize,
        t0.elapsed().as_secs_f64() * 1000.0,
    )
}

fn packed_translate(tx: f32, ty: f32, tz: f32) -> MTLPackedFloat4x3 {
    MTLPackedFloat4x3 {
        columns: [
            MTLPackedFloat3 {
                x: 1.0,
                y: 0.0,
                z: 0.0,
            },
            MTLPackedFloat3 {
                x: 0.0,
                y: 1.0,
                z: 0.0,
            },
            MTLPackedFloat3 {
                x: 0.0,
                y: 0.0,
                z: 1.0,
            },
            MTLPackedFloat3 {
                x: tx,
                y: ty,
                z: tz,
            },
        ],
    }
}

#[test]
fn metal_motion_blas_and_tlas_interpolate_rigid_and_deformed_geometry() {
    let Ok(ctx) = MetalContext::new() else {
        return;
    };

    // Base quad (2 triangles) centered at (0, 0, 0) with half-extent 0.5; keyframe 1 deforms
    // all vertices +1.0 along +Y while the rigid instance translates +2.0 along +X.
    let v0: [[f32; 3]; 4] = [
        [-0.5, -0.5, 0.0],
        [0.5, -0.5, 0.0],
        [0.5, 0.5, 0.0],
        [-0.5, 0.5, 0.0],
    ];
    let v1: [[f32; 3]; 4] = [
        [-0.5, 0.5, 0.0],
        [0.5, 0.5, 0.0],
        [0.5, 1.5, 0.0],
        [-0.5, 1.5, 0.0],
    ];
    let idx: [u32; 6] = [0, 1, 2, 0, 2, 3];
    let b_v0 = shared_buf(&ctx, &v0);
    let b_v1 = shared_buf(&ctx, &v1);
    let b_idx = shared_buf(&ctx, &idx);

    // 1. Static BLAS baseline size/time
    let static_tri = MTLAccelerationStructureTriangleGeometryDescriptor::descriptor();
    static_tri.setVertexBuffer(Some(&b_v0));
    static_tri.setVertexStride(size_of::<[f32; 3]>());
    static_tri.setIndexBuffer(Some(&b_idx));
    static_tri.setIndexType(MTLIndexType::UInt32);
    static_tri.setTriangleCount(2);
    let static_blas_desc = MTLPrimitiveAccelerationStructureDescriptor::descriptor();
    static_blas_desc.setGeometryDescriptors(Some(&NSArray::from_retained_slice(&[
        Retained::into_super(static_tri),
    ])));
    let (_static_blas, static_blas_bytes, static_blas_ms) = build_as(&ctx, &static_blas_desc);

    // 2. 2-keyframe Deformed Motion BLAS
    let kf0 = MTLMotionKeyframeData::data();
    let kf1 = MTLMotionKeyframeData::data();
    // SAFETY: `b_v0` and `b_v1` outlive the descriptor and build.
    unsafe {
        kf0.setBuffer(Some(&b_v0));
        kf1.setBuffer(Some(&b_v1));
    }
    let motion_tri = MTLAccelerationStructureMotionTriangleGeometryDescriptor::descriptor();
    motion_tri.setVertexBuffers(&NSArray::from_retained_slice(&[kf0, kf1]));
    motion_tri.setIndexType(MTLIndexType::UInt32);
    // SAFETY: `b_v0`/`b_v1` hold 4 packed `xyz` vertices and `b_idx` holds 6 `u32` indices (2 triangles).
    unsafe {
        motion_tri.setVertexStride(size_of::<[f32; 3]>());
        motion_tri.setIndexBuffer(Some(&b_idx));
        motion_tri.setTriangleCount(2);
    }

    let motion_blas_desc = MTLPrimitiveAccelerationStructureDescriptor::descriptor();
    motion_blas_desc.setGeometryDescriptors(Some(&NSArray::from_retained_slice(&[
        Retained::into_super(motion_tri),
    ])));
    motion_blas_desc.setMotionStartTime(0.0);
    motion_blas_desc.setMotionEndTime(1.0);
    motion_blas_desc.setMotionStartBorderMode(MTLMotionBorderMode::Clamp);
    motion_blas_desc.setMotionEndBorderMode(MTLMotionBorderMode::Clamp);
    // SAFETY: 2 keyframes match `kf0` and `kf1`.
    unsafe { motion_blas_desc.setMotionKeyframeCount(2) };
    let (motion_blas, motion_blas_bytes, motion_blas_ms) = build_as(&ctx, &motion_blas_desc);

    // 3. 2-keyframe Rigid Motion TLAS referencing the Deformed Motion BLAS
    let transforms = [
        packed_translate(0.0, 0.0, 0.0),
        packed_translate(2.0, 0.0, 0.0),
    ];
    let xf_buf = shared_buf(&ctx, &transforms);
    let inst = [MTLAccelerationStructureMotionInstanceDescriptor {
        options: MTLAccelerationStructureInstanceOptions::Opaque,
        mask: 0xFF,
        intersectionFunctionTableOffset: 0,
        accelerationStructureIndex: 0,
        userID: 0,
        motionTransformsStartIndex: 0,
        motionTransformsCount: 2,
        motionStartBorderMode: MTLMotionBorderMode::Clamp,
        motionEndBorderMode: MTLMotionBorderMode::Clamp,
        motionStartTime: 0.0,
        motionEndTime: 1.0,
    }];
    let inst_buf = shared_buf(&ctx, &inst);
    let tlas_desc = MTLInstanceAccelerationStructureDescriptor::descriptor();
    tlas_desc.setInstanceDescriptorType(MTLAccelerationStructureInstanceDescriptorType::Motion);
    tlas_desc.setInstanceDescriptorBuffer(Some(&inst_buf));
    tlas_desc.setInstanceCount(1);
    tlas_desc.setInstancedAccelerationStructures(Some(&NSArray::from_retained_slice(
        std::slice::from_ref(&motion_blas),
    )));
    // SAFETY: `xf_buf` contains 2 `MTLPackedFloat4x3` transforms and outlives the build.
    unsafe {
        tlas_desc.setMotionTransformBuffer(Some(&xf_buf));
        tlas_desc.setMotionTransformCount(2);
    }
    let (motion_tlas, motion_tlas_bytes, motion_tlas_ms) = build_as(&ctx, &tlas_desc);

    eprintln!(
        "metal motion AS spike: static_blas={static_blas_bytes}B ({static_blas_ms:.3}ms) \
         motion_blas={motion_blas_bytes}B ({motion_blas_ms:.3}ms) \
         motion_tlas={motion_tlas_bytes}B ({motion_tlas_ms:.3}ms)"
    );

    // 4. Trace rays at t = 0.0, 0.5, 1.0 using Metal's native motion intersector
    let lib = ctx
        .device()
        .newLibraryWithSource_options_error(&NSString::from_str(SPIKE_MSL), None)
        .expect("compile MSL");
    let func = lib
        .newFunctionWithName(&NSString::from_str("trace_motion"))
        .expect("fn");
    let pipe = ctx
        .device()
        .newComputePipelineStateWithFunction_error(&func)
        .expect("pipeline");
    let out_buf = ctx
        .device()
        .newBufferWithLength_options(size_of::<f32>(), MTLResourceOptions::StorageModeShared)
        .expect("out");

    #[repr(C)]
    #[derive(Clone, Copy)]
    struct Params {
        time: f32,
        ox: f32,
        oy: f32,
    }

    let trace = |time: f32, ox: f32, oy: f32| -> f32 {
        let p = Params { time, ox, oy };
        let cb = ctx.queue().commandBuffer().unwrap();
        let enc = cb.computeCommandEncoder().unwrap();
        enc.setComputePipelineState(&pipe);
        enc.useResource_usage(
            ProtocolObject::from_ref(&*motion_blas),
            MTLResourceUsage::Read,
        );
        // SAFETY: bindings match `trace_motion`.
        unsafe {
            enc.setAccelerationStructure_atBufferIndex(Some(&motion_tlas), 0);
            enc.setBytes_length_atIndex(NonNull::from(&p).cast(), size_of::<Params>(), 1);
            enc.setBuffer_offset_atIndex(Some(&out_buf), 0, 2);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: 1,
                height: 1,
                depth: 1,
            },
            MTLSize {
                width: 1,
                height: 1,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();
        // SAFETY: `out_buf` holds one `f32` and the GPU has completed.
        unsafe { *out_buf.contents().as_ptr().cast::<f32>() }
    };

    // At t=0.0: quad center is (0.0, 0.0, 0.0) -> hit at (0, 0), miss at (1, 0.5)
    assert!((trace(0.0, 0.0, 0.0) - 2.0).abs() < 1e-4);
    assert!(trace(0.0, 1.0, 0.5) < 0.0);
    // At t=0.5: rigid x=+1.0 + deform y=+0.5 -> quad center is (1.0, 0.5, 0.0) -> hit at (1, 0.5)
    assert!((trace(0.5, 1.0, 0.5) - 2.0).abs() < 1e-4);
    assert!(trace(0.5, 0.0, 0.0) < 0.0);
    // At t=1.0: rigid x=+2.0 + deform y=+1.0 -> quad center is (2.0, 1.0, 0.0) -> hit at (2, 1.0)
    assert!((trace(1.0, 2.0, 1.0) - 2.0).abs() < 1e-4);
    assert!(trace(1.0, 1.0, 0.5) < 0.0);
}
