#![cfg(target_os = "macos")]

use std::{collections::HashMap, path::Path};

use aerion_core::{FrameBudget, PassKind, RenderGraph, ResourceKind, TextureFormat};
use aerion_metal::{ExternalResource, MetalContext, MetalGraphExecutor, MetalRenderScene};
use objc2_foundation::NSString;
use objc2_metal::{
    MTLBlitCommandEncoder, MTLClearColor, MTLCommandBuffer, MTLCommandEncoder,
    MTLComputeCommandEncoder, MTLDevice, MTLLibrary, MTLLoadAction, MTLOrigin, MTLPixelFormat,
    MTLRenderPassDescriptor, MTLSize, MTLStorageMode, MTLStoreAction, MTLTextureDescriptor,
    MTLTextureUsage,
};

const CLEAR_LIGHTING_MSL: &str = r#"
#include <metal_stdlib>
using namespace metal;

kernel void clear_lighting(
    texture2d<uint, access::read> vbuf [[texture(0)]],
    texture2d<half, access::write> lighting [[texture(1)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= lighting.get_width() || gid.y >= lighting.get_height()) {
        return;
    }
    uint2 v = vbuf.read(gid).rg;
    half mask = (v.x == 0xFFFFFFFFu) ? half(0.1h) : half(1.0h);
    lighting.write(half4(mask, half(0.2h), half(0.3h), half(1.0h)), gid);
}
"#;

fn metal_ctx() -> Option<MetalContext> {
    match MetalContext::new() {
        Ok(ctx) => Some(ctx),
        Err(aerion_metal::Error::NoDevice | aerion_metal::Error::RaytracingUnsupported { .. }) => {
            None
        }
        Err(e) => panic!("unexpected Metal error: {e}"),
    }
}

#[test]
fn executes_1080p_render_graph_with_gpu_timestamps() {
    let Some(ctx) = metal_ctx() else { return };
    let (w, h) = (1920u32, 1080u32);

    let mut graph = RenderGraph::new();
    let depth = graph.add_transient(
        "depth",
        ResourceKind::Texture {
            format: TextureFormat::Depth32Float,
            width: w,
            height: h,
        },
    );
    let vbuf = graph.add_transient(
        "vbuffer",
        ResourceKind::Texture {
            format: TextureFormat::Rg32Uint,
            width: w,
            height: h,
        },
    );
    let lighting = graph.add_transient(
        "lighting",
        ResourceKind::Texture {
            format: TextureFormat::Rgba16Float,
            width: w,
            height: h,
        },
    );
    let output = graph.add_external(
        "output",
        ResourceKind::Texture {
            format: TextureFormat::Rgba16Float,
            width: w,
            height: h,
        },
    );

    let p_vis = graph.add_pass("visibility", PassKind::Raster, vec![], vec![depth, vbuf]);
    let p_res = graph.add_pass(
        "resolve",
        PassKind::Compute,
        vec![depth, vbuf],
        vec![lighting],
    );
    let p_out = graph.add_pass("present_copy", PassKind::Blit, vec![lighting], vec![output]);
    let compiled = graph.compile().expect("DAG compiles");

    // External output texture.
    // SAFETY: `w > 0 && h > 0`.
    let out_desc = unsafe {
        MTLTextureDescriptor::texture2DDescriptorWithPixelFormat_width_height_mipmapped(
            MTLPixelFormat::RGBA16Float,
            w as usize,
            h as usize,
            false,
        )
    };
    out_desc.setStorageMode(MTLStorageMode::Private);
    out_desc.setUsage(MTLTextureUsage::ShaderRead | MTLTextureUsage::ShaderWrite);
    let out_tex = ctx
        .device()
        .newTextureWithDescriptor(&out_desc)
        .expect("output texture");

    let mut external = HashMap::new();
    external.insert(output, ExternalResource::Texture(out_tex));

    // Compile the trivial compute kernel for the resolve smoke pass.
    let lib = ctx
        .device()
        .newLibraryWithSource_options_error(&NSString::from_str(CLEAR_LIGHTING_MSL), None)
        .expect("MSL compiles");
    let func = lib
        .newFunctionWithName(&NSString::from_str("clear_lighting"))
        .expect("entry point exists");
    let pipe = ctx
        .device()
        .newComputePipelineStateWithFunction_error(&func)
        .expect("compute pipeline");

    let mut exec = MetalGraphExecutor::new(&ctx);
    let mut steady_timings = None;
    for frame in 0..3 {
        let timings = exec
            .execute(&compiled, &external, |pass| {
                if pass.pass_id == p_vis {
                    let rpd = MTLRenderPassDescriptor::renderPassDescriptor();
                    let color = unsafe { rpd.colorAttachments().objectAtIndexedSubscript(0) };
                    color.setTexture(Some(pass.resources.texture(vbuf)?));
                    color.setLoadAction(MTLLoadAction::Clear);
                    color.setStoreAction(MTLStoreAction::Store);
                    color.setClearColor(MTLClearColor {
                        red: f64::from(u32::MAX),
                        green: f64::from(u32::MAX),
                        blue: 0.0,
                        alpha: 0.0,
                    });
                    let da = rpd.depthAttachment();
                    da.setTexture(Some(pass.resources.texture(depth)?));
                    da.setLoadAction(MTLLoadAction::Clear);
                    da.setStoreAction(MTLStoreAction::Store);
                    da.setClearDepth(1.0);
                    let enc = pass
                        .cmd
                        .renderCommandEncoderWithDescriptor(&rpd)
                        .expect("render encoder");
                    enc.endEncoding();
                } else if pass.pass_id == p_res {
                    let enc = pass.cmd.computeCommandEncoder().expect("compute encoder");
                    enc.setComputePipelineState(&pipe);
                    unsafe {
                        enc.setTexture_atIndex(Some(pass.resources.texture(vbuf)?), 0);
                        enc.setTexture_atIndex(Some(pass.resources.texture(lighting)?), 1);
                    }
                    let tg = MTLSize {
                        width: 16,
                        height: 16,
                        depth: 1,
                    };
                    let grid = MTLSize {
                        width: (w as usize).div_ceil(tg.width),
                        height: (h as usize).div_ceil(tg.height),
                        depth: 1,
                    };
                    enc.dispatchThreadgroups_threadsPerThreadgroup(grid, tg);
                    enc.endEncoding();
                } else if pass.pass_id == p_out {
                    let blit = pass.cmd.blitCommandEncoder().expect("blit encoder");
                    let origin = MTLOrigin { x: 0, y: 0, z: 0 };
                    let size = MTLSize {
                        width: w as usize,
                        height: h as usize,
                        depth: 1,
                    };
                    unsafe {
                        blit.copyFromTexture_sourceSlice_sourceLevel_sourceOrigin_sourceSize_toTexture_destinationSlice_destinationLevel_destinationOrigin(
                            pass.resources.texture(lighting)?,
                            0,
                            0,
                            origin,
                            size,
                            pass.resources.texture(output)?,
                            0,
                            0,
                            origin,
                        );
                    }
                    blit.endEncoding();
                }
                Ok(())
            })
            .expect("graph executes");
        if frame == 2 {
            steady_timings = Some(timings);
        }
    }

    let timings = steady_timings.unwrap();
    eprintln!(
        "[aerion A0 1080p] total_gpu={:.3} ms cpu={:.3} ms passes={:?}",
        timings.total_gpu_ms, timings.cpu_ms, timings.passes
    );
    assert_eq!(timings.passes.len(), 3);
    for p in &timings.passes {
        assert!(p.gpu_ms.is_finite() && p.gpu_ms >= 0.0, "pass {:?}", p);
    }
    assert!(
        timings.total_gpu_ms > 0.0 && timings.total_gpu_ms < FrameBudget::default().max_frame_ms(),
        "unexpected 1080p A0 frame time: {:.3} ms (passes: {:?})",
        timings.total_gpu_ms,
        timings.passes
    );
}

#[test]
fn syncs_cornell_box_and_applies_differential_updates() {
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/cornell_box.gltf"
    ));
    let mut scene = verion_render_io::load_gltf(path)
        .expect("cornell_box.gltf loads")
        .scene;
    let _ = scene.take_changes();

    let (mut rs, initial) = MetalRenderScene::from_scene(&ctx, &scene).expect("initial sync");
    assert!(initial.meshes > 0);
    assert!(initial.instances > 0);
    assert!(initial.triangles > 0);
    assert_eq!(initial.blases_rebuilt, initial.meshes);
    assert!(initial.tlas_rebuilt);
    assert_eq!(rs.draw_items().len(), initial.instances);

    // 1. Camera-only edit: zero AS rebuilds and zero buffer uploads.
    let mut cam = *scene.camera();
    cam.transform[0][3] += 0.25;
    scene.set_camera(cam);
    let changes = scene.take_changes();
    let r_cam = rs.update(&scene, &changes).expect("camera update");
    assert_eq!(r_cam.blases_rebuilt, 0);
    assert!(!r_cam.tlas_rebuilt);
    assert!(!r_cam.materials_updated);
    assert_eq!(r_cam.bytes_uploaded, 0);

    // 2. Material edit: updates material table only, zero AS rebuilds.
    let mat_id = scene.material_id(0).expect("at least one material");
    let mut mat = scene.materials()[0].clone();
    mat.base.roughness = (mat.base.roughness * 0.5).clamp(0.05, 0.95);
    scene.set_material(mat_id, mat);
    let changes = scene.take_changes();
    let r_mat = rs.update(&scene, &changes).expect("material update");
    assert_eq!(r_mat.blases_rebuilt, 0);
    assert!(!r_mat.tlas_rebuilt);
    assert!(r_mat.materials_updated);
    assert!(r_mat.bytes_uploaded > 0);

    // 3. Transform edit: rebuilds TLAS and instance table only, zero BLAS rebuilds.
    let inst_id = scene.instance_id(0).expect("at least one instance");
    let mut inst = scene.instances()[0];
    inst.transform[1][3] += 0.1;
    scene.set_instance(inst_id, inst).expect("set_instance");
    let changes = scene.take_changes();
    let r_xf = rs.update(&scene, &changes).expect("transform update");
    assert_eq!(r_xf.blases_rebuilt, 0);
    assert!(r_xf.tlas_rebuilt);
    assert!(!r_xf.materials_updated);
    assert!(
        (rs.draw_items()[0].transform[1][3] - scene.instances()[0].transform[1][3]).abs() < 1e-6
    );
}
