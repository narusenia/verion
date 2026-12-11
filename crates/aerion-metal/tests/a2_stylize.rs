#![cfg(target_os = "macos")]

use std::path::Path;

use aerion_core::FrameBudget;
use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};
use verion_gpu::{PostGrade, RayTracingBackend};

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
fn stylized_toon_compare_matches_verion_direct_stylized_look() {
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/toon_compare.gltf"
    ));
    let scene = verion_render_io::load_gltf(path)
        .expect("toon_compare.gltf loads")
        .scene;
    let (w, h) = (256u32, 256u32);

    // 1. Verion reference GPU Stylized render (max_depth = 1 matches direct-lighting-only A2).
    let mut verion_r = verion_gpu_metal::Renderer::new(&ctx, &scene).expect("verion renderer");
    let pcfg = verion_gpu::PathConfig {
        max_depth: 1,
        ..Default::default()
    };
    verion_r.set_path_config(pcfg);
    let mut acc = verion_r.new_accumulation(w, h, true).expect("verion acc");
    verion_r.accumulate(&mut acc, 16).expect("verion accum");
    let ref_img = verion_r
        .render_stylized(&mut acc, &scene, &PostGrade::default())
        .expect("verion stylized");

    // 2. Aerion A2 4-pass Stylized render.
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("aerion scene");
    let mut aerion_r = AerionRenderer::new(&ctx).expect("aerion renderer");
    let mut opts = RenderOptions::new(w, h);
    opts.stylized = true;
    opts.env_diffuse_scale = 0.0;
    let timings = aerion_r
        .render(&rscene, &scene, opts)
        .expect("aerion stylized render");
    let ae_img = aerion_r.read_beauty();
    let phys_img = aerion_r.read_physical_beauty();

    assert_eq!(timings.passes.len(), 6);
    let mut mae_sum = 0.0f64;
    let mut stylize_diff_sum = 0.0f64;
    let mut non_zero = 0usize;
    for i in 0..(w * h) as usize {
        let a = ae_img[i];
        let r = ref_img[i];
        let p = phys_img[i];
        assert!(a[0].is_finite() && a[1].is_finite() && a[2].is_finite());
        if a[0] + a[1] + a[2] > 1e-3 {
            non_zero += 1;
        }
        for c in 0..3 {
            mae_sum += f64::from((a[c].min(2.0) - r[c].min(2.0)).abs());
            stylize_diff_sum += f64::from((a[c].min(2.0) - p[c].min(2.0)).abs());
        }
    }
    let denom = (w * h * 3) as f64;
    let mae = mae_sum / denom;
    let sty_delta = stylize_diff_sum / denom;
    eprintln!(
        "[aerion A2 toon_compare 256] mae_vs_verion={mae:.4} sty_delta={sty_delta:.4} lit_px={non_zero} gpu={:.3}ms passes={:?}",
        timings.total_gpu_ms, timings.passes
    );
    assert!(non_zero > (w * h) as usize / 4);
    assert!(
        sty_delta > 0.01,
        "stylization pass had no visible effect: {sty_delta:.4}"
    );
    assert!(
        mae < 0.08,
        "Aerion stylized diverged too far from Verion stylized: mae={mae:.4}"
    );
}

#[test]
fn renders_toon_compare_1080p_stylized_above_60fps() {
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/toon_compare.gltf"
    ));
    let scene = verion_render_io::load_gltf(path)
        .expect("toon_compare.gltf loads")
        .scene;
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("aerion scene");
    let mut aerion_r = AerionRenderer::new(&ctx).expect("aerion renderer");

    let mut opts = RenderOptions::new(1920, 1080);
    opts.stylized = true;

    let mut steady = None;
    for frame in 0..4 {
        let t = aerion_r
            .render(&rscene, &scene, opts)
            .expect("aerion 1080p stylized");
        if frame == 3 {
            steady = Some(t);
        }
    }
    let t = steady.unwrap();
    eprintln!(
        "[aerion A2 1080p stylized] total_gpu={:.3} ms ({:.0} FPS) cpu={:.3} ms passes={:?}",
        t.total_gpu_ms,
        1000.0 / t.total_gpu_ms.max(1e-3),
        t.cpu_ms,
        t.passes
    );
    let names: Vec<&str> = t.passes.iter().map(|p| p.name.as_str()).collect();
    assert_eq!(
        names,
        [
            "cull_indirect",
            "visibility",
            "hiz_downsample",
            "resolve_direct",
            "stylize",
            "postprocess",
        ]
    );
    assert!(
        t.total_gpu_ms > 0.0 && t.total_gpu_ms < FrameBudget::default().max_frame_ms(),
        "1080p stylized exceeded 60 FPS budget: {:.3} ms",
        t.total_gpu_ms
    );
}
