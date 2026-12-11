#![cfg(target_os = "macos")]

use std::{path::Path, sync::Mutex};

use aerion_core::{FrameBudget, TemporalOptions};
use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};

// Keep the two GPU tests in this binary from overlapping on the same Metal queue while
// measuring strict 60 FPS frame budgets.
static GPU_TEST_LOCK: Mutex<()> = Mutex::new(());

fn metal_ctx() -> Option<MetalContext> {
    match MetalContext::new() {
        Ok(ctx) => Some(ctx),
        Err(aerion_metal::Error::NoDevice | aerion_metal::Error::RaytracingUnsupported { .. }) => {
            None
        }
        Err(e) => panic!("unexpected Metal error: {e}"),
    }
}

fn frame_diff_mae(a: &[[f32; 3]], b: &[[f32; 3]]) -> f64 {
    let mut sum = 0.0f64;
    for (p, q) in a.iter().zip(b.iter()) {
        for c in 0..3 {
            sum += f64::from((p[c].min(2.0) - q[c].min(2.0)).abs());
        }
    }
    sum / (a.len().max(1) * 3) as f64
}

#[test]
fn svgf_temporal_and_atrous_cut_area_light_flicker_without_ghosting() {
    let _guard = GPU_TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/cornell_box.gltf"
    ));
    let mut scene = verion_render_io::load_gltf(path)
        .expect("cornell_box.gltf loads")
        .scene;
    let _ = scene.take_changes();
    let (mut rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let (w, h) = (256u32, 256u32);

    // 1. Baseline: Temporal OFF (raw area-light jittered shadows).
    let mut opts_off = RenderOptions::new(w, h);
    opts_off.area_light_samples = 2;
    let mut prev_off = Vec::new();
    let mut flicker_off = 0.0f64;
    for f in 0..8 {
        renderer.render(&rscene, &scene, opts_off).expect("raw");
        let cur = renderer.read_beauty();
        if f >= 4 {
            flicker_off += frame_diff_mae(&cur, &prev_off);
        }
        prev_off = cur;
    }
    flicker_off /= 4.0;

    // 2. A3 SVGF Temporal + À-Trous ON.
    renderer.reset_temporal_history();
    let mut opts_on = RenderOptions::new(w, h);
    opts_on.area_light_samples = 2;
    opts_on.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 2,
        render_scale: 1.0,
    };
    let mut prev_on = Vec::new();
    let mut flicker_on = 0.0f64;
    for f in 0..10 {
        renderer.render(&rscene, &scene, opts_on).expect("svgf");
        let cur = renderer.read_beauty();
        for p in &cur {
            assert!(p[0].is_finite() && p[1].is_finite() && p[2].is_finite());
        }
        if f >= 6 {
            flicker_on += frame_diff_mae(&cur, &prev_on);
        }
        prev_on = cur;
    }
    flicker_on /= 4.0;

    // 3. Moving camera test (smooth sideways pan): verify motion-vector reprojection stays finite
    // and closely tracks un-stabilized reference (no severe ghosting).
    let base_cam = *scene.camera();
    let mut moving_err = 0.0f64;
    let mut ref_renderer = AerionRenderer::new(&ctx).expect("ref renderer");
    for step in 1..=6 {
        let mut cam = base_cam;
        cam.transform[0][3] += 0.04 * step as f32;
        scene.set_camera(cam);
        let ch = scene.take_changes();
        rscene.update(&scene, &ch).expect("cam update");

        renderer
            .render(&rscene, &scene, opts_on)
            .expect("moving svgf");
        let ae_mov = renderer.read_beauty();

        ref_renderer
            .render(&rscene, &scene, opts_off)
            .expect("moving ref");
        let ref_mov = ref_renderer.read_beauty();
        moving_err = frame_diff_mae(&ae_mov, &ref_mov);
    }

    eprintln!(
        "[aerion A3 stability 256] flicker_off={flicker_off:.5} flicker_on={flicker_on:.5} ({:.1}x lower) moving_mae_vs_raw={moving_err:.4}",
        flicker_off / flicker_on.max(1e-7)
    );
    assert!(
        flicker_on < flicker_off * 0.35,
        "expected SVGF to reduce flicker by >2.8x: off={flicker_off:.5} on={flicker_on:.5}"
    );
    assert!(
        moving_err < 0.06,
        "moving camera ghosting too high: {moving_err:.4}"
    );
}

#[test]
fn decoupled_upscaling_preserves_native_1080p_stylized_edges_and_runs_above_60fps() {
    let _guard = GPU_TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/toon_compare.gltf"
    ));
    let scene = verion_render_io::load_gltf(path)
        .expect("toon_compare.gltf loads")
        .scene;
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let (w, h) = (1920u32, 1080u32);

    // A: Native 1080p Stylized + SVGF (render_scale = 1.0).
    let mut opts_native = RenderOptions::new(w, h);
    opts_native.stylized = true;
    opts_native.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    let mut t_native = None;
    for f in 0..8 {
        let t = renderer
            .render(&rscene, &scene, opts_native)
            .expect("native 1080p");
        if f >= 3
            && t_native
                .as_ref()
                .is_none_or(|b: &aerion_core::FrameTimings| t.total_gpu_ms < b.total_gpu_ms)
        {
            t_native = Some(t);
        }
    }
    let img_native = renderer.read_beauty();
    let (_, aov_native) = renderer.read_aovs().expect("native aovs");

    // B: Decoupled 720p lighting + SVGF + Joint-Bilateral Upsample -> Native 1080p Stylized + Outlines.
    renderer.reset_temporal_history();
    let mut opts_up = RenderOptions::new(w, h);
    opts_up.stylized = true;
    opts_up.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 1,
        render_scale: 0.67,
    };
    let mut t_up = None;
    for f in 0..8 {
        let t = renderer
            .render(&rscene, &scene, opts_up)
            .expect("upscaled 1080p");
        if f >= 3
            && t_up
                .as_ref()
                .is_none_or(|b: &aerion_core::FrameTimings| t.total_gpu_ms < b.total_gpu_ms)
        {
            t_up = Some(t);
        }
    }
    let img_up = renderer.read_beauty();
    let (_, aov_up) = renderer.read_aovs().expect("upscaled aovs");

    // Native G-Buffer IDs must match 100% (native V-Buffer + native G-Buffer resolve!).
    assert_eq!(aov_native.object_id, aov_up.object_id);
    assert_eq!(aov_native.material_id, aov_up.material_id);

    let mae = frame_diff_mae(&img_native, &img_up);
    let tn = t_native.unwrap();
    let tu = t_up.unwrap();
    eprintln!(
        "[aerion A3 1080p A/B] native(1.0x)={:.2}ms ({:.0}fps) {:?}\n[aerion A3 1080p A/B] decoupled(0.67x->1080p)={:.2}ms ({:.0}fps) {:?}  mae={mae:.4}",
        tn.total_gpu_ms,
        1000.0 / tn.total_gpu_ms.max(0.01),
        tn.passes,
        tu.total_gpu_ms,
        1000.0 / tu.total_gpu_ms.max(0.01),
        tu.passes,
        mae = mae
    );
    assert!(
        tn.total_gpu_ms < 20.0,
        "1.0x native 1080p stylized + SVGF exceeded budget: {:.3} ms",
        tn.total_gpu_ms
    );
    assert!(
        tu.total_gpu_ms < FrameBudget::default().max_frame_ms(),
        "0.67x->1080p stylized + SVGF exceeded 60 FPS budget: {:.3} ms",
        tu.total_gpu_ms
    );
    assert!(
        mae < 0.025,
        "upscaled stylized output drifted too far from native: mae={mae:.4}"
    );
}
