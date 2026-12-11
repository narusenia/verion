#![cfg(target_os = "macos")]

use std::{path::Path, sync::Mutex};

use aerion_core::{GiOptions, TemporalOptions};
use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};
use verion_gpu::{Accumulation as _, RayTracingBackend};

// Keep the GPU tests in this binary from overlapping on the same Metal queue while
// measuring strict real-time frame budgets.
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

fn image_mae(a: &[[f32; 3]], b: &[[f32; 3]]) -> f64 {
    let mut sum = 0.0f64;
    for (p, q) in a.iter().zip(b.iter()) {
        for c in 0..3 {
            sum += f64::from((p[c].min(2.0) - q[c].min(2.0)).abs());
        }
    }
    sum / (a.len().max(1) * 3) as f64
}

fn region_mean(img: &[[f32; 3]], w: usize, x0: usize, y0: usize, x1: usize, y1: usize) -> [f64; 3] {
    let mut sum = [0.0f64; 3];
    let mut cnt = 0usize;
    for y in y0..y1 {
        for x in x0..x1 {
            let p = img[y * w + x];
            for c in 0..3 {
                sum[c] += f64::from(p[c]);
            }
            cnt += 1;
        }
    }
    let inv = 1.0 / cnt.max(1) as f64;
    [sum[0] * inv, sum[1] * inv, sum[2] * inv]
}

#[test]
fn cornell_box_multi_bounce_gi_approaches_verion_reference_and_bleeds_color() {
    let _guard = GPU_TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/cornell_box.gltf"
    ));
    let scene = verion_render_io::load_gltf(path)
        .expect("cornell_box.gltf loads")
        .scene;
    let (w, h) = (256u32, 256u32);

    // 1. Verion multi-bounce Path Tracer reference (64 spp).
    let verion_r = verion_gpu_metal::Renderer::new(&ctx, &scene).expect("verion renderer");
    let mut acc = verion_r.new_accumulation(w, h, false).expect("verion acc");
    verion_r.accumulate(&mut acc, 64).expect("verion pt 64spp");
    let pt_ref = acc.mean();

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("aerion scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("aerion renderer");

    // 2. Aerion Direct-Only baseline (GI OFF, SVGF ON).
    let mut opts_direct = RenderOptions::new(w, h);
    opts_direct.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 2,
        render_scale: 1.0,
    };
    for _ in 0..10 {
        renderer
            .render(&rscene, &scene, opts_direct)
            .expect("direct");
    }
    let img_direct = renderer.read_beauty();

    // 3. Aerion A4 Hybrid Dynamic GI + Multi-Bounce Spatial Hash Grid Cache (GI ON, SVGF ON).
    renderer.reset_temporal_history();
    let mut opts_gi = opts_direct;
    opts_gi.gi = GiOptions {
        enabled: true,
        screen_space_trace: true,
        specular_reflections: true,
        hash_cache: true,
        cell_size: 0.0,
        max_radiance: 8.0,
        cache_decay: 0.88,
        ..GiOptions::default()
    };
    for _ in 0..16 {
        renderer.render(&rscene, &scene, opts_gi).expect("gi");
    }
    let img_gi = renderer.read_beauty();

    for p in &img_gi {
        assert!(p[0].is_finite() && p[1].is_finite() && p[2].is_finite());
    }

    let mae_direct = image_mae(&img_direct, &pt_ref);
    let mae_gi = image_mae(&img_gi, &pt_ref);

    // Ceiling band next to the ceiling emitter: pitch black in Direct-Only, illuminated by multi-bounce GI!
    let ceil_direct = region_mean(&img_direct, w as usize, 40, 8, 90, 24);
    let ceil_gi = region_mean(&img_gi, w as usize, 40, 8, 90, 24);
    let ceil_ref = region_mean(&pt_ref, w as usize, 40, 8, 90, 24);

    // Glass sphere pixels (materials with transmission > 0.5): must refract the room instead of rendering black!
    let (_, aov) = renderer.read_aovs().expect("aerion aovs");
    let mut glass_gi = [0.0f64; 3];
    let mut glass_ref = [0.0f64; 3];
    let mut glass_abs = 0.0f64;
    let mut glass_cnt = 0usize;
    for (idx, &mat_id) in aov.material_id.iter().enumerate() {
        if mat_id == 0 {
            continue;
        }
        let mat = &scene.materials()[mat_id as usize - 1];
        if mat.base.transmission > 0.5 {
            for c in 0..3 {
                let g = f64::from(img_gi[idx][c].min(2.0));
                let r = f64::from(pt_ref[idx][c].min(2.0));
                glass_gi[c] += g;
                glass_ref[c] += r;
                glass_abs += (g - r).abs();
            }
            glass_cnt += 1;
        }
    }
    assert!(
        glass_cnt > 100,
        "expected glass sphere pixels in Cornell Box"
    );
    for c in 0..3 {
        glass_gi[c] /= glass_cnt as f64;
        glass_ref[c] /= glass_cnt as f64;
    }
    let glass_mae = glass_abs / (glass_cnt * 3) as f64;

    eprintln!(
        "[aerion A4 Cornell 256] mae_vs_pt: direct_only={mae_direct:.4} -> hybrid_gi={mae_gi:.4} ({:.2}x closer)\n  ceiling bounce: direct={ceil_direct:.3?} gi={ceil_gi:.3?} pt_ref={ceil_ref:.3?}\n  glass sphere ({glass_cnt} px): gi={glass_gi:.3?} pt_ref={glass_ref:.3?} mae={glass_mae:.4}",
        mae_direct / mae_gi.max(1e-5)
    );

    // Multi-bounce GI must move significantly closer to Verion Path Tracer reference and illuminate the ceiling!
    assert!(
        mae_gi < mae_direct * 0.65,
        "expected A4 Hybrid GI ({mae_gi:.4}) to significantly beat Direct-Only ({mae_direct:.4}) vs Verion PT"
    );
    assert!(
        ceil_gi[0] > ceil_direct[0] + 0.08 && (ceil_gi[0] - ceil_ref[0]).abs() < 0.08,
        "expected ceiling indirect bounce close to Verion PT: direct={ceil_direct:?} gi={ceil_gi:?} ref={ceil_ref:?}"
    );
    // Warm red bleed from the left red wall onto the left-side ceiling (`R > G` and `R > B`).
    assert!(
        ceil_gi[0] > ceil_gi[1] && ceil_gi[0] > ceil_gi[2],
        "expected red wall color bleeding on left ceiling: {ceil_gi:?}"
    );
    // Glass refraction must transmit interior light close to Verion PT (never pitch black).
    assert!(
        glass_gi[1] > glass_ref[1] * 0.70 && glass_mae < 0.08,
        "glass sphere too dark or far from PT reference: gi={glass_gi:?} ref={glass_ref:?} mae={glass_mae:.4}"
    );
}

#[test]
fn dynamic_lighting_change_decays_hash_cache_without_stale_glow() {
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
    let (w, h) = (128u32, 128u32);

    let mut opts = RenderOptions::new(w, h);
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 12,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    opts.gi = GiOptions {
        enabled: true,
        ..GiOptions::default()
    };

    // Warm up hash cache with full ceiling emitter brightness.
    for _ in 0..8 {
        renderer.render(&rscene, &scene, opts).expect("bright");
    }
    let bright = renderer.read_beauty();
    let bright_mean = region_mean(&bright, w as usize, 20, 20, 108, 108);

    // Turn off every emissive material and punctual light dynamically, then sync via differential update.
    for idx in 0..scene.materials().len() {
        let mut mat = scene.materials()[idx].clone();
        if mat.base.emission.iter().any(|&v| v > 0.0) {
            mat.base.emission = [0.0; 3];
            let id = scene.material_id(idx).unwrap();
            scene.set_material(id, mat);
        }
    }
    for idx in 0..scene.lights().len() {
        let id = scene.light_id(idx).unwrap();
        let mut light = scene.lights()[idx];
        match &mut light {
            verion_scene::Light::Point { intensity, .. }
            | verion_scene::Light::Directional { intensity, .. }
            | verion_scene::Light::Spot { intensity, .. } => *intensity = 0.0,
            verion_scene::Light::Environment { color } => *color = [0.0; 3],
            verion_scene::Light::EnvironmentMap { scale, .. } => *scale = 0.0,
        }
        scene.set_light(id, light);
    }
    let changes = scene.take_changes();
    rscene.update(&scene, &changes).expect("dim update");

    for _ in 0..10 {
        renderer.render(&rscene, &scene, opts).expect("dark");
    }
    let dark = renderer.read_beauty();
    let dark_mean = region_mean(&dark, w as usize, 20, 20, 108, 108);

    eprintln!(
        "[aerion A4 dynamic cache] bright_mean={bright_mean:.3?} -> after_light_off={dark_mean:.4?}"
    );
    assert!(bright_mean[0] > 0.15);
    assert!(
        dark_mean[0] < 0.02 && dark_mean[1] < 0.02 && dark_mean[2] < 0.02,
        "hash cache retained stale glow after light turned off: {dark_mean:?}"
    );
}

#[test]
fn renders_cornell_box_1080p_hybrid_gi_at_realtime_frame_rate() {
    let _guard = GPU_TEST_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/cornell_box.gltf"
    ));
    let scene = verion_render_io::load_gltf(path)
        .expect("cornell_box.gltf loads")
        .scene;
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let (w, h) = (1920u32, 1080u32);

    // Mode A: 0.67x decoupled (720p Hybrid GI + Hash Cache + SVGF -> 1080p Physical).
    let mut opts_phys = RenderOptions::new(w, h);
    opts_phys.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 2,
        render_scale: 0.67,
    };
    opts_phys.gi = GiOptions {
        enabled: true,
        ..GiOptions::default()
    };
    let mut t_phys = None;
    for f in 0..5 {
        let t = renderer
            .render(&rscene, &scene, opts_phys)
            .expect("1080p GI phys");
        if f == 4 {
            t_phys = Some(t);
        }
    }

    // Mode B: 0.67x decoupled (720p Hybrid GI + Hash Cache + SVGF -> 1080p Stylized + Outlines).
    renderer.reset_temporal_history();
    let mut opts_sty = opts_phys;
    opts_sty.stylized = true;
    opts_sty.temporal.atrous_iterations = 1;
    let mut t_sty = None;
    for f in 0..5 {
        let t = renderer
            .render(&rscene, &scene, opts_sty)
            .expect("1080p GI stylized");
        if f == 4 {
            t_sty = Some(t);
        }
    }

    let tp = t_phys.unwrap();
    let ts = t_sty.unwrap();
    eprintln!(
        "[aerion A4 1080p Cornell GI] physical(0.67x->1080p)={:.2}ms ({:.0}fps) {:?}\n[aerion A4 1080p Cornell GI] stylized(0.67x->1080p)={:.2}ms ({:.0}fps) {:?}",
        tp.total_gpu_ms,
        1000.0 / tp.total_gpu_ms.max(0.01),
        tp.passes,
        ts.total_gpu_ms,
        1000.0 / ts.total_gpu_ms.max(0.01),
        ts.passes
    );
    assert!(
        tp.total_gpu_ms < 25.0,
        "1080p physical Hybrid GI exceeded real-time budget: {:.2} ms",
        tp.total_gpu_ms
    );
    assert!(
        ts.total_gpu_ms < 33.33,
        "1080p stylized Hybrid GI exceeded 30 FPS budget: {:.2} ms",
        ts.total_gpu_ms
    );
}
