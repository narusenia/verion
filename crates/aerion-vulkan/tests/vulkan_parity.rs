//! End-to-end Vulkan GPU parity tests for Aerion A1–A5.
//! Run on a Vulkan 1.2 Hardware RT GPU with:
//! `VERION_VULKAN_VALIDATION=1 cargo test -p aerion-vulkan --release -- --ignored --test-threads=1`
#![cfg(not(target_os = "macos"))]

use std::path::PathBuf;

use aerion_vulkan::{AerionRenderer, RenderOptions, VulkanContext, VulkanRenderScene};
use verion_gpu::RayTracingBackend;
use verion_gpu_vulkan::Renderer as PtRenderer;

fn scene_path(name: &str) -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../../scenes")
        .join(name)
}

fn mae(a: &[[f32; 3]], b: &[[f32; 3]]) -> f32 {
    assert_eq!(a.len(), b.len());
    let sum: f64 = a
        .iter()
        .zip(b)
        .map(|(x, y)| {
            f64::from((x[0] - y[0]).abs() + (x[1] - y[1]).abs() + (x[2] - y[2]).abs()) / 3.0
        })
        .sum();
    (sum / a.len().max(1) as f64) as f32
}

fn mean_luma(img: &[[f32; 3]]) -> f32 {
    let sum: f64 = img
        .iter()
        .map(|p| f64::from(0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2]))
        .sum();
    (sum / img.len().max(1) as f64) as f32
}

#[test]
#[ignore]
fn a1_cornell_direct_orientation_and_instance_ids() {
    let ctx = VulkanContext::new().expect("Vulkan RT context");
    let loaded = verion_render_io::gltf::load(&scene_path("cornell_box.gltf")).expect("load gltf");
    let scene = loaded.scene;
    let (rscene, report) = VulkanRenderScene::from_scene(&ctx, &scene).expect("scene sync");
    assert!(report.instances >= 2);

    let mut renderer = AerionRenderer::new(&ctx).expect("AerionRenderer");
    let mut opts = RenderOptions::new(320, 240);
    opts.gpu_culling = false;
    let timings = renderer.render(&rscene, &scene, opts).expect("render");
    assert!(!timings.passes.is_empty());

    let beauty = renderer.read_beauty();
    assert_eq!(beauty.len(), 320 * 240);
    assert!(
        beauty.iter().flatten().all(|v| v.is_finite() && *v >= 0.0),
        "non-finite or negative pixel in A1 beauty"
    );
    let avg = mean_luma(&beauty);
    assert!(avg > 0.02, "A1 beauty unexpectedly dark: {avg}");

    // Verify Negative Viewport Height matches Metal's Y-up orientation: ceiling emitter sits in the
    // top half (brighter top quarter than bottom quarter on Cornell Box).
    let top = mean_luma(&beauty[..320 * 60]);
    let bot = mean_luma(&beauty[320 * 180..]);
    assert!(
        top > bot,
        "unexpected Y-flip: top={top:.4} should exceed bottom={bot:.4}"
    );

    // Verify `SV_StartInstanceLocation + SV_InstanceID` writes distinct object IDs.
    let (_normals, aovs) = renderer.read_aovs().expect("read_aovs");
    let mut unique_ids: Vec<u32> = aovs
        .object_id
        .iter()
        .copied()
        .filter(|&id| id > 0)
        .collect();
    unique_ids.sort_unstable();
    unique_ids.dedup();
    assert!(
        unique_ids.len() >= 3,
        "expected >= 3 distinct object IDs, got {unique_ids:?}"
    );
}

#[test]
#[ignore]
fn a2_toon_compare_stylized_matches_verion_pt() {
    let ctx = VulkanContext::new().expect("Vulkan RT context");
    let loaded = verion_render_io::gltf::load(&scene_path("toon_compare.gltf")).expect("load gltf");
    let scene = loaded.scene;

    let (rscene, _) = VulkanRenderScene::from_scene(&ctx, &scene).expect("scene sync");
    let mut aerion = AerionRenderer::new(&ctx).expect("AerionRenderer");
    let mut opts = RenderOptions::new(320, 240);
    opts.stylized = true;
    opts.gpu_culling = false;
    aerion.render(&rscene, &scene, opts).expect("aerion render");
    let ae_img = aerion.read_beauty();

    let pt = PtRenderer::new(&ctx, &scene).expect("PtRenderer");
    let mut acc = pt.new_accumulation(320, 240, true).expect("acc");
    pt.accumulate(&mut acc, 64).expect("accumulate");
    let pt_img = pt
        .render_stylized(&mut acc, &scene, &verion_gpu::PostGrade::default())
        .expect("pt stylize");

    let err = mae(&ae_img, &pt_img);
    eprintln!("A2 Vulkan Stylized MAE vs Verion PT: {err:.5}");
    assert!(err < 0.05, "A2 Stylized MAE too high: {err:.5}");
}

#[test]
#[ignore]
fn a3_decoupled_temporal_and_fused_stylize() {
    let ctx = VulkanContext::new().expect("Vulkan RT context");
    let loaded = verion_render_io::gltf::load(&scene_path("toon_compare.gltf")).expect("load gltf");
    let scene = loaded.scene;
    let (rscene, _) = VulkanRenderScene::from_scene(&ctx, &scene).expect("scene sync");
    let mut renderer = AerionRenderer::new(&ctx).expect("AerionRenderer");

    let mut native_opts = RenderOptions::new(320, 240);
    native_opts.stylized = true;
    native_opts.temporal.enabled = true;
    native_opts.temporal.render_scale = 1.0;
    for _ in 0..4 {
        renderer
            .render(&rscene, &scene, native_opts)
            .expect("native temporal");
    }
    let native_img = renderer.read_beauty();

    renderer.reset_temporal_history();
    let mut dec_opts = native_opts;
    dec_opts.temporal.render_scale = 0.67;
    for _ in 0..4 {
        renderer
            .render(&rscene, &scene, dec_opts)
            .expect("decoupled temporal");
    }
    let dec_img = renderer.read_beauty();
    assert!(dec_img.iter().flatten().all(|v| v.is_finite()));
    let err = mae(&native_img, &dec_img);
    eprintln!("A3 Decoupled 0.67x vs Native 1.0x Fused Stylized MAE: {err:.5}");
    assert!(err < 0.05, "A3 decoupled MAE too high: {err:.5}");
}

#[test]
#[ignore]
fn a4_cornell_hybrid_gi_and_gtao() {
    let ctx = VulkanContext::new().expect("Vulkan RT context");
    let loaded = verion_render_io::gltf::load(&scene_path("cornell_box.gltf")).expect("load gltf");
    let scene = loaded.scene;
    let (rscene, _) = VulkanRenderScene::from_scene(&ctx, &scene).expect("scene sync");
    let mut renderer = AerionRenderer::new(&ctx).expect("AerionRenderer");

    let mut direct_opts = RenderOptions::new(320, 240);
    direct_opts.gi.enabled = false;
    renderer
        .render(&rscene, &scene, direct_opts)
        .expect("direct render");
    let direct_luma = mean_luma(&renderer.read_beauty());

    let mut gi_opts = RenderOptions::new(320, 240);
    gi_opts.gi.enabled = true;
    gi_opts.temporal.enabled = true;
    gi_opts.temporal.render_scale = 0.67;
    for _ in 0..12 {
        renderer
            .render(&rscene, &scene, gi_opts)
            .expect("gi render");
    }
    let gi_img = renderer.read_beauty();
    assert!(gi_img.iter().flatten().all(|v| v.is_finite()));
    let gi_luma = mean_luma(&gi_img);
    eprintln!("A4 Cornell mean luma: direct={direct_luma:.4}, hybrid_gi={gi_luma:.4}");
    assert!(
        gi_luma > direct_luma,
        "Hybrid GI should brighten indirect regions (direct={direct_luma:.4}, gi={gi_luma:.4})"
    );
}

#[test]
#[ignore]
fn a5_gpu_culling_and_hiz_matches_unculled() {
    let ctx = VulkanContext::new().expect("Vulkan RT context");
    let loaded = verion_render_io::gltf::load(&scene_path("cornell_box.gltf")).expect("load gltf");
    let scene = loaded.scene;
    let (rscene, _) = VulkanRenderScene::from_scene(&ctx, &scene).expect("scene sync");
    let mut renderer = AerionRenderer::new(&ctx).expect("AerionRenderer");

    let mut unculled_opts = RenderOptions::new(320, 240);
    unculled_opts.gpu_culling = false;
    renderer
        .render(&rscene, &scene, unculled_opts)
        .expect("unculled");
    let ref_img = renderer.read_beauty();

    let mut culled_opts = RenderOptions::new(320, 240);
    culled_opts.gpu_culling = true;
    culled_opts.hiz_culling = true;
    for _ in 0..3 {
        renderer
            .render(&rscene, &scene, culled_opts)
            .expect("culled");
    }
    let culled_img = renderer.read_beauty();
    let stats = renderer.last_cull_stats();
    assert_eq!(stats.total_instances as usize, rscene.instance_count());
    let err = mae(&ref_img, &culled_img);
    eprintln!("A5 Culling MAE vs unculled: {err:.6}, stats={stats:?}");
    assert!(err < 1e-4, "A5 culling diverged from unculled: {err:.6}");
}
