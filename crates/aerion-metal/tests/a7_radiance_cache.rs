//! Aerion A7 (Aerion RC: Adaptive Screen Probes + Radiance Cache) real Metal GPU verification
//! and 1080p per-pass benchmark suite (ADR-0030).
#![cfg(target_os = "macos")]

use std::path::Path;

use aerion_core::{GiAlgorithm, TemporalOptions};
use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};
use verion_gpu_metal::Renderer as VerionPtRenderer;
use verion_render_io::load_gltf_in;
use verion_scene::{BaseBsdf, Camera, Changes, ColorSpace, Instance, Light, Material, Mesh, Scene};

fn mae(a: &[[f32; 3]], b: &[[f32; 3]]) -> f32 {
    assert_eq!(a.len(), b.len());
    let mut sum = 0.0f64;
    for (p, q) in a.iter().zip(b.iter()) {
        for c in 0..3 {
            sum += f64::from((p[c] - q[c]).abs());
        }
    }
    (sum / (a.len() * 3) as f64) as f32
}

#[test]
fn cornell_box_rc_matches_verion_pt_reference() {
    let Ok(ctx) = MetalContext::new() else { return };
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../scenes/cornell_box.gltf");
    let loaded = load_gltf_in(&path, ColorSpace::LinearRec709).expect("load cornell_box");
    let scene = loaded.scene;

    let w = 256u32;
    let h = 256u32;
    let pt_ref = VerionPtRenderer::new(&ctx, &scene)
        .expect("pt renderer")
        .render(w, h, 64)
        .expect("pt render");

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("aerion scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("aerion renderer");

    // 1. Run Aerion RC (Phase 1: Adaptive Screen Probes + 3x3 Filter + L2 SH9 + Bilateral Gather).
    let mut opts = RenderOptions::new(w, h);
    opts.gi.enabled = true;
    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    opts.gi.rc.probe_spacing = 8;
    opts.gi.rc.adaptive_probes = true;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    for _ in 0..16 {
        renderer.render(&rscene, &scene, opts).expect("rc render");
    }
    let rc_img = renderer.read_beauty();
    let rc_mae = mae(&rc_img, &pt_ref);

    // Also measure Frame-1 (single frame, cold disocclusion) MAE!
    renderer.reset_temporal_history();
    renderer.render(&rscene, &scene, opts).expect("rc frame 1");
    let rc_f1_mae = mae(&renderer.read_beauty(), &pt_ref);

    // 2. Compare against A4 HashSvgf baseline on the exact same scene.
    renderer.reset_temporal_history();
    let mut a4_opts = opts;
    a4_opts.gi.algorithm = GiAlgorithm::HashSvgf;
    a4_opts.temporal.atrous_iterations = 2;
    renderer
        .render(&rscene, &scene, a4_opts)
        .expect("a4 frame 1");
    let a4_f1_mae = mae(&renderer.read_beauty(), &pt_ref);
    for _ in 0..15 {
        renderer
            .render(&rscene, &scene, a4_opts)
            .expect("a4 render");
    }
    let a4_mae = mae(&renderer.read_beauty(), &pt_ref);

    let mean_rgb = |img: &[[f32; 3]]| -> [f32; 3] {
        let mut s = [0.0f64; 3];
        for p in img {
            for c in 0..3 {
                s[c] += f64::from(p[c]);
            }
        }
        let inv = 1.0 / img.len() as f64;
        [
            (s[0] * inv) as f32,
            (s[1] * inv) as f32,
            (s[2] * inv) as f32,
        ]
    };
    let a4_img = renderer.read_beauty();
    // Print per-material MAE (walls/boxes vs metal vs glass) using object/material AOVs.
    let mut rc_wall = (0.0f64, 0usize);
    let mut a4_wall = (0.0f64, 0usize);
    let mut rc_spec = (0.0f64, 0usize);
    let mut a4_spec = (0.0f64, 0usize);
    if let Some((_, aov)) = renderer.read_aovs() {
        for (i, &mid) in aov.material_id.iter().enumerate() {
            let err_rc: f64 = (0..3)
                .map(|c| f64::from((rc_img[i][c] - pt_ref[i][c]).abs()))
                .sum();
            let err_a4: f64 = (0..3)
                .map(|c| f64::from((a4_img[i][c] - pt_ref[i][c]).abs()))
                .sum();
            if mid >= 5 {
                rc_spec.0 += err_rc;
                rc_spec.1 += 3;
                a4_spec.0 += err_a4;
                a4_spec.1 += 3;
            } else {
                rc_wall.0 += err_rc;
                rc_wall.1 += 3;
                a4_wall.0 += err_a4;
                a4_wall.1 += 3;
            }
        }
    }
    eprintln!(
        "[Aerion RC Phase 1 vs A4 @ 256x256 Cornell Box]\n  Frame 1  MAE: RC={rc_f1_mae:.4}  A4={a4_f1_mae:.4}\n  Frame 16 MAE: RC={rc_mae:.4}  A4={a4_mae:.4}\n  Walls    MAE: RC={:.4}  A4={:.4}\n  Spec/Gls MAE: RC={:.4}  A4={:.4}\n  Mean RGB: PT={:?}  RC={:?}  A4={:?}",
        rc_wall.0 / rc_wall.1.max(1) as f64,
        a4_wall.0 / a4_wall.1.max(1) as f64,
        rc_spec.0 / rc_spec.1.max(1) as f64,
        a4_spec.0 / a4_spec.1.max(1) as f64,
        mean_rgb(&pt_ref),
        mean_rgb(&rc_img),
        mean_rgb(&a4_img),
    );
    assert!(
        rc_mae < 0.055,
        "Aerion RC Cornell Box MAE too high: {rc_mae:.4} (A4={a4_mae:.4})"
    );
}

#[test]
fn thin_wall_separates_bright_and_dark_rooms_without_light_leak() {
    let Ok(ctx) = MetalContext::new() else { return };
    let mut scene = Scene::new();
    let white = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.85; 3],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let quad = |p0: [f32; 3], p1: [f32; 3], p2: [f32; 3], p3: [f32; 3]| {
        Mesh::new(vec![p0, p1, p2, p3], None, None, vec![0, 1, 2, 0, 2, 3]).unwrap()
    };
    let id_xf = [
        [1.0, 0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [0.0, 0.0, 1.0, 0.0],
    ];
    // Back wall spanning x in [-2, 2], z = -2 (viewed from z = +3):
    // Left half (x < -0.025) is bright room; right half (x > +0.025) is dark room,
    // separated by a thin 5 cm divider wall at x in [-0.025, +0.025], z in [-2.0, +0.5].
    let back = scene.add_mesh(quad(
        [-2.0, -2.0, -2.0],
        [2.0, -2.0, -2.0],
        [2.0, 2.0, -2.0],
        [-2.0, 2.0, -2.0],
    ));
    let div_l = scene.add_mesh(quad(
        [-0.025, -2.0, -2.0],
        [-0.025, -2.0, 0.5],
        [-0.025, 2.0, 0.5],
        [-0.025, 2.0, -2.0],
    ));
    let div_r = scene.add_mesh(quad(
        [0.025, -2.0, 0.5],
        [0.025, -2.0, -2.0],
        [0.025, 2.0, -2.0],
        [0.025, 2.0, 0.5],
    ));
    for mesh in [back, div_l, div_r] {
        scene
            .add_instance(Instance {
                mesh,
                material: white,
                transform: id_xf,
            })
            .unwrap();
    }
    // Strong point light ONLY in the left room (x = -1.0, y = 0.0, z = -1.0).
    scene.add_light(Light::Point {
        position: [-1.0, 0.0, -1.0],
        color: [1.0, 0.9, 0.8],
        intensity: 8.0,
    });
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 3.0],
        ],
        ..Camera::default()
    });

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(128, 128);
    opts.gi.enabled = true;
    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 8,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    for _ in 0..8 {
        renderer.render(&rscene, &scene, opts).expect("render");
    }
    let img = renderer.read_beauty();
    let mut left_sum = 0.0f32;
    let mut right_sum = 0.0f32;
    let mut cnt = 0usize;
    for y in 48..80 {
        for x in 20..48 {
            left_sum += img[y * 128 + x][0];
            right_sum += img[y * 128 + (127 - x)][0];
            cnt += 1;
        }
    }
    let left_mean = left_sum / cnt as f32;
    let right_mean = right_sum / cnt as f32;
    eprintln!("[Thin Wall Leak Test] left(lit)={left_mean:.4}  right(dark)={right_mean:.4}");
    assert!(left_mean > 0.3, "lit room should be bright: {left_mean}");
    assert!(
        right_mean < 0.015,
        "thin 5cm wall leaked light into dark room: {right_mean}"
    );
}

#[test]
fn benchmark_1080p_aerion_rc_per_pass_timings() {
    let Ok(ctx) = MetalContext::new() else { return };
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../scenes/cornell_box.gltf");
    let scene = load_gltf_in(&path, ColorSpace::LinearRec709)
        .expect("load cornell_box")
        .scene;
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");

    for (label, scale) in [("Native 1.0x", 1.0f32), ("Decoupled 0.67x", 0.67f32)] {
        renderer.reset_temporal_history();
        let mut opts = RenderOptions::new(1920, 1080);
        opts.gi.enabled = true;
        opts.gi.algorithm = GiAlgorithm::RadianceCache;
        opts.temporal = TemporalOptions {
            enabled: true,
            jitter: false,
            max_history: 16,
            atrous_iterations: 1,
            render_scale: scale,
        };
        // Warmup 4 frames, then average 6 frames.
        for _ in 0..4 {
            renderer.render(&rscene, &scene, opts).expect("warmup");
        }
        let mut sum_ms = 0.0f64;
        let mut last = None;
        for _ in 0..6 {
            let t = renderer.render(&rscene, &scene, opts).expect("bench");
            sum_ms += t.total_gpu_ms;
            last = Some(t);
        }
        let avg_ms = sum_ms / 6.0;
        let last = last.unwrap();
        let breakdown: Vec<String> = last
            .passes
            .iter()
            .map(|p| format!("{}:{:.2}ms", p.name, p.gpu_ms))
            .collect();
        eprintln!(
            "[1080p Aerion RC Phase 1 — {label}] avg={avg_ms:.2} ms ({:.0} FPS)\n  {}",
            1000.0 / avg_ms.max(0.01),
            breakdown.join(" | ")
        );
        assert!(
            avg_ms < 25.0,
            "1080p Aerion RC ({label}) exceeded frame budget: {avg_ms:.2} ms"
        );
    }
}

#[test]
fn instant_lighting_toggle_clears_rc_without_afterglow() {
    let Ok(ctx) = MetalContext::new() else { return };
    let mut scene = Scene::new();
    let white = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.85; 3],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let quad = |p0: [f32; 3], p1: [f32; 3], p2: [f32; 3], p3: [f32; 3]| {
        Mesh::new(vec![p0, p1, p2, p3], None, None, vec![0, 1, 2, 0, 2, 3]).unwrap()
    };
    let id_xf = [
        [1.0, 0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [0.0, 0.0, 1.0, 0.0],
    ];
    let back = scene.add_mesh(quad(
        [-2.0, -2.0, -2.0],
        [2.0, -2.0, -2.0],
        [2.0, 2.0, -2.0],
        [-2.0, 2.0, -2.0],
    ));
    let floor = scene.add_mesh(quad(
        [-2.0, -2.0, 1.0],
        [2.0, -2.0, 1.0],
        [2.0, -2.0, -2.0],
        [-2.0, -2.0, -2.0],
    ));
    for mesh in [back, floor] {
        scene
            .add_instance(Instance {
                mesh,
                material: white,
                transform: id_xf,
            })
            .unwrap();
    }
    let lid = scene.add_light(Light::Point {
        position: [0.0, 0.5, -0.5],
        color: [1.0, 0.95, 0.9],
        intensity: 10.0,
    });
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 2.5],
        ],
        ..Camera::default()
    });

    let (mut rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(128, 128);
    opts.gi.enabled = true;
    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    for _ in 0..8 {
        renderer.render(&rscene, &scene, opts).expect("lit render");
    }
    let lit_mean: f32 = renderer.read_beauty().iter().map(|p| p[0]).sum::<f32>() / (128.0 * 128.0);
    assert!(lit_mean > 0.3, "lit scene should be bright: {lit_mean}");

    // Turn off the light in-place and sync dynamic lights -> must flush RC + hash cache immediately!
    let mut dark_scene = scene.clone();
    dark_scene.set_light(
        lid,
        Light::Point {
            position: [0.0, 0.5, -0.5],
            color: [0.0, 0.0, 0.0],
            intensity: 0.0,
        },
    );
    let mut changes = Changes::default();
    changes.lights = true;
    rscene.update(&dark_scene, &changes).expect("update lights");
    for _ in 0..2 {
        renderer
            .render(&rscene, &dark_scene, opts)
            .expect("dark render");
    }
    let dark_mean: f32 = renderer.read_beauty().iter().map(|p| p[0]).sum::<f32>() / (128.0 * 128.0);
    eprintln!("[Lighting Toggle Test] lit={lit_mean:.4} -> dark(2 frames)={dark_mean:.6}");
    assert!(
        dark_mean < 0.005,
        "stale RC radiance persisted after lights turned off: {dark_mean}"
    );
}

#[test]
fn world_radiance_cache_merges_far_offscreen_bounce() {
    let Ok(ctx) = MetalContext::new() else { return };
    // Large 12m x 4m x 12m hall: camera at z=+5 looks at white back wall (z=-5).
    // Strong warm red-orange wall at x=-6 (behind/off-screen left) lit by a high-intensity
    // point light at (-5, 0, 0) that is shielded from direct camera view by a baffle at x=-2.
    let mut scene = Scene::new();
    let white = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.85; 3],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let warm_red = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.95, 0.2, 0.05],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let quad = |p0: [f32; 3], p1: [f32; 3], p2: [f32; 3], p3: [f32; 3]| {
        Mesh::new(vec![p0, p1, p2, p3], None, None, vec![0, 1, 2, 0, 2, 3]).unwrap()
    };
    let id_xf = [
        [1.0, 0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [0.0, 0.0, 1.0, 0.0],
    ];
    let back = scene.add_mesh(quad(
        [-6.0, -2.0, -5.0],
        [6.0, -2.0, -5.0],
        [6.0, 2.0, -5.0],
        [-6.0, 2.0, -5.0],
    ));
    let floor = scene.add_mesh(quad(
        [-6.0, -2.0, 6.0],
        [6.0, -2.0, 6.0],
        [6.0, -2.0, -5.0],
        [-6.0, -2.0, -5.0],
    ));
    let left_red = scene.add_mesh(quad(
        [-6.0, -2.0, 6.0],
        [-6.0, -2.0, -5.0],
        [-6.0, 2.0, -5.0],
        [-6.0, 2.0, 6.0],
    ));
    for (mesh, mat) in [(back, white), (floor, white), (left_red, warm_red)] {
        scene
            .add_instance(Instance {
                mesh,
                material: mat,
                transform: id_xf,
            })
            .unwrap();
    }
    scene.add_light(Light::Point {
        position: [-4.5, 0.5, 0.0],
        color: [1.0, 0.9, 0.8],
        intensity: 80.0,
    });
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 2.5],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 5.0],
        ],
        ..Camera::default()
    });

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(128, 128);
    opts.gi.enabled = true;
    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    opts.gi.rc.world_radiance_cache = true;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 12,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    for _ in 0..10 {
        renderer.render(&rscene, &scene, opts).expect("wrc render");
    }
    let img_wrc = renderer.read_beauty();

    renderer.reset_temporal_history();
    opts.gi.rc.world_radiance_cache = false;
    for _ in 0..10 {
        renderer
            .render(&rscene, &scene, opts)
            .expect("no-wrc render");
    }
    let img_direct_rt = renderer.read_beauty();

    let diff = mae(&img_wrc, &img_direct_rt);
    let mean_r_wrc: f32 = img_wrc.iter().map(|p| p[0]).sum::<f32>() / img_wrc.len() as f32;
    let mean_b_wrc: f32 = img_wrc.iter().map(|p| p[2]).sum::<f32>() / img_wrc.len() as f32;
    eprintln!(
        "[WRC Far-Field Merge Test] MAE(WRC vs full-RT)={diff:.4}  meanR={mean_r_wrc:.4}  meanB={mean_b_wrc:.4}"
    );
    assert!(
        mean_r_wrc > mean_b_wrc * 1.15,
        "expected warm red bounce from far off-screen wall via WRC: R={mean_r_wrc} B={mean_b_wrc}"
    );
    assert!(
        diff < 0.08,
        "WRC far-field interval merge diverged too far from full-RT reference: {diff:.4}"
    );
}
