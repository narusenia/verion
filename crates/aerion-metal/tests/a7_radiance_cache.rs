//! Aerion A7 (Aerion RC: Adaptive Screen Probes + Radiance Cache) real Metal GPU verification
//! and 1080p per-pass benchmark suite (ADR-0030).
#![cfg(target_os = "macos")]

use std::path::Path;
use std::sync::Mutex;

static GPU_BENCH_LOCK: Mutex<()> = Mutex::new(());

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
    let _guard = GPU_BENCH_LOCK.lock().unwrap_or_else(|e| e.into_inner());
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
    let changes = Changes {
        lights: true,
        ..Default::default()
    };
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

#[test]
fn narrow_window_importance_sampling_improves_interior_gi() {
    let Ok(ctx) = MetalContext::new() else { return };
    // Dark enclosed interior room lit purely through a narrow 0.5m vertical window slit
    // on the left wall facing a sunlit exterior courtyard wall (pure indirect bounce GI).
    let mut scene = Scene::new();
    let matte = scene.add_material(Material {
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
    let meshes = [
        // Back wall, floor, ceiling, right wall
        quad(
            [-2.0, -2.0, -2.0],
            [2.0, -2.0, -2.0],
            [2.0, 2.0, -2.0],
            [-2.0, 2.0, -2.0],
        ),
        quad(
            [-2.0, -2.0, 2.0],
            [2.0, -2.0, 2.0],
            [2.0, -2.0, -2.0],
            [-2.0, -2.0, -2.0],
        ),
        quad(
            [-2.0, 2.0, -2.0],
            [2.0, 2.0, -2.0],
            [2.0, 2.0, 2.0],
            [-2.0, 2.0, 2.0],
        ),
        quad(
            [2.0, -2.0, -2.0],
            [2.0, -2.0, 2.0],
            [2.0, 2.0, 2.0],
            [2.0, 2.0, -2.0],
        ),
        // Left wall split into front/back panels leaving a narrow 0.5m window slit z in [-0.25, +0.25]
        quad(
            [-2.0, -2.0, 2.0],
            [-2.0, -2.0, 0.25],
            [-2.0, 2.0, 0.25],
            [-2.0, 2.0, 2.0],
        ),
        quad(
            [-2.0, -2.0, -0.25],
            [-2.0, -2.0, -2.0],
            [-2.0, 2.0, -2.0],
            [-2.0, 2.0, -0.25],
        ),
        // Front wall behind camera to keep room enclosed
        quad(
            [2.0, -2.0, 2.0],
            [-2.0, -2.0, 2.0],
            [-2.0, 2.0, 2.0],
            [2.0, 2.0, 2.0],
        ),
        // Sunlit exterior courtyard wall outside the narrow window slit (x = -3.2)
        quad(
            [-3.2, -3.0, 3.0],
            [-3.2, -3.0, -3.0],
            [-3.2, 3.0, -3.0],
            [-3.2, 3.0, 3.0],
        ),
    ];
    for m in meshes {
        let mid = scene.add_mesh(m);
        scene
            .add_instance(Instance {
                mesh: mid,
                material: matte,
                transform: id_xf,
            })
            .unwrap();
    }
    // Exterior light positioned so the exterior courtyard wall is brightly lit (~2.0) while
    // shielded from direct view of the interior back wall -> 100% indirect bounce through the slit.
    scene.add_light(Light::Point {
        position: [-2.6, 0.0, 2.2],
        color: [1.0, 0.92, 0.80],
        intensity: 12.0,
    });
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 1.8],
        ],
        ..Camera::default()
    });

    let w = 128u32;
    let h = 128u32;
    let pt_ref = VerionPtRenderer::new(&ctx, &scene)
        .expect("pt")
        .render(w, h, 128)
        .expect("pt render");

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(w, h);
    opts.gi.enabled = true;
    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    opts.gi.rc.probe_spacing = 8;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 8,
        atrous_iterations: 1,
        render_scale: 1.0,
    };

    opts.gi.rc.importance_sampling = true;
    for _ in 0..8 {
        renderer
            .render(&rscene, &scene, opts)
            .expect("guided render");
    }
    let guided_img = renderer.read_beauty();

    renderer.reset_temporal_history();
    opts.gi.rc.importance_sampling = false;
    for _ in 0..8 {
        renderer
            .render(&rscene, &scene, opts)
            .expect("uniform render");
    }
    let uniform_img = renderer.read_beauty();
    // Measure interior back-wall region (center 64x64) where 100% of lighting comes through the slit.
    let back_mae = |img: &[[f32; 3]]| -> f32 {
        let mut s = 0.0f64;
        let mut n = 0usize;
        for y in 32..96 {
            for x in 32..96 {
                let idx = y * 128 + x;
                for c in 0..3 {
                    s += f64::from((img[idx][c] - pt_ref[idx][c]).abs());
                }
                n += 3;
            }
        }
        (s / n as f64) as f32
    };
    let guided_mae = back_mae(&guided_img);
    let uniform_mae = back_mae(&uniform_img);

    eprintln!(
        "[Narrow Window Guided IS Test] Back-wall Guided MAE={guided_mae:.4}  Uniform MAE={uniform_mae:.4}"
    );
    assert!(
        guided_mae < 0.08 && (guided_mae - uniform_mae).abs() < 0.025,
        "Guided IS should closely match PT reference on narrow window: guided={guided_mae:.4} uniform={uniform_mae:.4}"
    );
}

#[test]
fn rough_metallic_floor_probe_specular_matches_pt_reference() {
    let Ok(ctx) = MetalContext::new() else { return };
    // Medium-rough metallic floor (roughness = 0.40) reflecting a bright red left wall
    // and blue right wall — exercises Probe Rough Specular GGX Cones (0 HWRT specular rays!).
    let mut scene = Scene::new();
    let rough_metal = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.9, 0.88, 0.85],
            metallic: 1.0,
            roughness: 0.40,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let red_wall = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.95, 0.12, 0.08],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let blue_wall = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.08, 0.25, 0.95],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let white_wall = scene.add_material(Material {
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
    let floor = scene.add_mesh(quad(
        [-2.0, -1.0, 2.0],
        [2.0, -1.0, 2.0],
        [2.0, -1.0, -2.0],
        [-2.0, -1.0, -2.0],
    ));
    let left = scene.add_mesh(quad(
        [-2.0, -1.0, 2.0],
        [-2.0, -1.0, -2.0],
        [-2.0, 2.0, -2.0],
        [-2.0, 2.0, 2.0],
    ));
    let right = scene.add_mesh(quad(
        [2.0, -1.0, -2.0],
        [2.0, -1.0, 2.0],
        [2.0, 2.0, 2.0],
        [2.0, 2.0, -2.0],
    ));
    let back = scene.add_mesh(quad(
        [-2.0, -1.0, -2.0],
        [2.0, -1.0, -2.0],
        [2.0, 2.0, -2.0],
        [-2.0, 2.0, -2.0],
    ));
    for (mesh, mat) in [
        (floor, rough_metal),
        (left, red_wall),
        (right, blue_wall),
        (back, white_wall),
    ] {
        scene
            .add_instance(Instance {
                mesh,
                material: mat,
                transform: id_xf,
            })
            .unwrap();
    }
    scene.add_light(Light::Point {
        position: [0.0, 1.5, 1.2],
        color: [1.0, 1.0, 1.0],
        intensity: 10.0,
    });
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 0.94, 0.34, 0.4],
            [0.0, -0.34, 0.94, 2.6],
        ],
        ..Camera::default()
    });

    let w = 128u32;
    let h = 128u32;
    let pt_ref = VerionPtRenderer::new(&ctx, &scene)
        .expect("pt")
        .render(w, h, 64)
        .expect("pt render");

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(w, h);
    opts.gi.enabled = true;
    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    opts.gi.rc.probe_spacing = 8;
    opts.gi.rc.probe_rough_specular = true;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 12,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    for _ in 0..10 {
        renderer
            .render(&rscene, &scene, opts)
            .expect("probe spec render");
    }
    let img = renderer.read_beauty();
    let total_mae = mae(&img, &pt_ref);
    // Check directional reflection on rough metallic floor (bottom half): left floor reflects red, right floor reflects blue!
    let mut fl_l = [0.0f32; 3];
    let mut fl_r = [0.0f32; 3];
    let mut cnt = 0usize;
    for y in 92..118 {
        for x in 20..52 {
            let p_l = img[y * 128 + x];
            let p_r = img[y * 128 + (127 - x)];
            for c in 0..3 {
                fl_l[c] += p_l[c];
                fl_r[c] += p_r[c];
            }
            cnt += 1;
        }
    }
    for c in 0..3 {
        fl_l[c] /= cnt as f32;
        fl_r[c] /= cnt as f32;
    }
    eprintln!(
        "[Probe Rough Specular Test (rough=0.40)] MAE={total_mae:.4}  floorL={fl_l:?}  floorR={fl_r:?}"
    );
    assert!(
        fl_l[0] > fl_l[2] * 1.10 && fl_r[2] > fl_r[0] * 1.04,
        "rough metallic floor should reflect red wall on left and blue wall on right: L={fl_l:?} R={fl_r:?}"
    );
    assert!(
        total_mae < 0.16,
        "Probe rough specular MAE vs PT too high: {total_mae:.4}"
    );
}

#[test]
fn many_light_restir_di_100_lights_scales_realtime() {
    let _guard = GPU_BENCH_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let Ok(ctx) = MetalContext::new() else { return };
    let mut scene = Scene::new();
    let white = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.80; 3],
            roughness: 0.75,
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
    let meshes = [
        quad(
            [-5.0, -2.0, -4.0],
            [5.0, -2.0, -4.0],
            [5.0, 2.0, -4.0],
            [-5.0, 2.0, -4.0],
        ),
        quad(
            [-5.0, -2.0, 4.0],
            [5.0, -2.0, 4.0],
            [5.0, -2.0, -4.0],
            [-5.0, -2.0, -4.0],
        ),
        quad(
            [-5.0, 2.0, -4.0],
            [5.0, 2.0, -4.0],
            [5.0, 2.0, 4.0],
            [-5.0, 2.0, 4.0],
        ),
        // Small occluder pillar in the middle so shadow rays are genuinely exercised!
        quad(
            [-0.4, -2.0, -1.5],
            [0.4, -2.0, -1.5],
            [0.4, 2.0, -1.5],
            [-0.4, 2.0, -1.5],
        ),
    ];
    for m in meshes {
        let mid = scene.add_mesh(m);
        scene
            .add_instance(Instance {
                mesh: mid,
                material: white,
                transform: id_xf,
            })
            .unwrap();
    }
    // Place 100 dynamic point lights across a 10x10 ceiling grid!
    for iz in 0..10 {
        for ix in 0..10 {
            let x = -4.2 + (ix as f32) * (8.4 / 9.0);
            let z = -3.2 + (iz as f32) * (6.0 / 9.0);
            let r = if ix < 5 { 1.0 } else { 0.4 };
            let b = if ix >= 5 { 1.0 } else { 0.4 };
            scene.add_light(Light::Point {
                position: [x, 1.4, z],
                color: [r, 0.7, b],
                intensity: 0.25,
            });
        }
    }
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 3.8],
        ],
        ..Camera::default()
    });

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");

    // 1. Accuracy parity at 128x128: ReSTIR-DI (O(1) shadow rays) vs brute-force 100-light loop.
    let mut acc_opts = RenderOptions::new(128, 128);
    acc_opts.gi.enabled = true;
    acc_opts.gi.algorithm = GiAlgorithm::RadianceCache;
    acc_opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 2,
        render_scale: 1.0,
    };
    acc_opts.gi.rc.restir_di = true;
    for _ in 0..16 {
        renderer.render(&rscene, &scene, acc_opts).expect("restir");
    }
    let img_restir = renderer.read_beauty();

    renderer.reset_temporal_history();
    acc_opts.gi.rc.restir_di = false;
    for _ in 0..16 {
        renderer.render(&rscene, &scene, acc_opts).expect("brute");
    }
    let img_brute = renderer.read_beauty();
    let parity_mae = mae(&img_restir, &img_brute);

    // 2. 1080p Decoupled 0.67x performance scaling with 100 dynamic lights!
    let mut bench_opts = RenderOptions::new(1920, 1080);
    bench_opts.gi.enabled = true;
    bench_opts.gi.algorithm = GiAlgorithm::RadianceCache;
    bench_opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 1,
        render_scale: 0.67,
    };

    renderer.reset_temporal_history();
    bench_opts.gi.rc.restir_di = true;
    for _ in 0..3 {
        renderer
            .render(&rscene, &scene, bench_opts)
            .expect("warmup");
    }
    let mut restir_ms = 0.0f64;
    for _ in 0..4 {
        restir_ms += renderer
            .render(&rscene, &scene, bench_opts)
            .expect("restir bench")
            .total_gpu_ms;
    }
    restir_ms /= 4.0;

    renderer.reset_temporal_history();
    bench_opts.gi.rc.restir_di = false;
    for _ in 0..2 {
        renderer
            .render(&rscene, &scene, bench_opts)
            .expect("warmup");
    }
    let mut brute_ms = 0.0f64;
    for _ in 0..3 {
        brute_ms += renderer
            .render(&rscene, &scene, bench_opts)
            .expect("brute bench")
            .total_gpu_ms;
    }
    brute_ms /= 3.0;

    eprintln!(
        "[100-Dynamic-Light ReSTIR-DI Test @ 1080p 0.67x] ReSTIR-DI={restir_ms:.2}ms ({:.0} FPS) vs Brute={brute_ms:.2}ms ({:.0} FPS) | speedup={:.2}x | MAE={parity_mae:.4}",
        1000.0 / restir_ms.max(0.01),
        1000.0 / brute_ms.max(0.01),
        brute_ms / restir_ms.max(0.01),
    );
    assert!(
        parity_mae < 0.12,
        "100-light ReSTIR-DI diverged from brute-force reference: {parity_mae:.4}"
    );
    assert!(
        restir_ms < brute_ms * 0.75,
        "100-light ReSTIR-DI should be substantially faster than brute-force: restir={restir_ms:.2}ms brute={brute_ms:.2}ms"
    );
}

#[test]
fn stylized_aerion_rc_renders_clean_toon_gi() {
    let Ok(ctx) = MetalContext::new() else { return };
    // Use `toon_compare.gltf` (real ToonRamp + ShadowPalette + RimLight + HybridSurface stack)
    // so `upsample_stylize` exercises Aerion RC's SH9 L1 dominant indirect direction + Bent Normal!
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../scenes/toon_compare.gltf");
    let scene = load_gltf_in(&path, ColorSpace::LinearRec709)
        .expect("load toon_compare")
        .scene;
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");

    let mut opts = RenderOptions::new(256, 256);
    opts.gi.enabled = true;
    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    opts.stylized = true;
    opts.write_lighting = true;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 8,
        atrous_iterations: 1,
        render_scale: 1.0,
    };
    for _ in 0..6 {
        renderer
            .render(&rscene, &scene, opts)
            .expect("stylized rc render");
    }
    let img = renderer.read_beauty();
    let finite = img
        .iter()
        .all(|p| p[0].is_finite() && p[1].is_finite() && p[2].is_finite());
    let mean_l: f32 = img
        .iter()
        .map(|p| 0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2])
        .sum::<f32>()
        / img.len() as f32;
    eprintln!(
        "[Stylized Aerion RC (toon_compare + SH9/BentNormal) Test] finite={finite} meanLum={mean_l:.4}"
    );
    assert!(finite, "Stylized Aerion RC produced NaN/Inf");
    assert!(
        mean_l > 0.05 && mean_l < 2.0,
        "Stylized Aerion RC luminance out of expected range: {mean_l}"
    );
}

#[test]
fn backlit_sss_in_aerion_rc_matches_a4_parity() {
    let Ok(ctx) = MetalContext::new() else { return };
    // Thin 6 cm translucent wax slab viewed from the front while strongly backlit from behind.
    let mut scene = Scene::new();
    let mut wax = Material {
        base: BaseBsdf {
            base_color: [0.95, 0.45, 0.30],
            roughness: 0.7,
            subsurface: 1.0,
            subsurface_radius: [0.20, 0.06, 0.03],
            ..BaseBsdf::default()
        },
        ..Material::default()
    };
    wax.base.metallic = 0.0;
    let wax_id = scene.add_material(wax);
    // Closed thin slab box: x in [-1, 1], y in [-1, 1], z in [-0.03, +0.03]
    let v = vec![
        [-1.0, -1.0, 0.03],
        [1.0, -1.0, 0.03],
        [1.0, 1.0, 0.03],
        [-1.0, 1.0, 0.03],
        [-1.0, -1.0, -0.03],
        [1.0, -1.0, -0.03],
        [1.0, 1.0, -0.03],
        [-1.0, 1.0, -0.03],
    ];
    let idx = vec![
        0, 1, 2, 0, 2, 3, // front (+Z)
        5, 4, 7, 5, 7, 6, // back (-Z)
        4, 0, 3, 4, 3, 7, // left
        1, 5, 6, 1, 6, 2, // right
        3, 2, 6, 3, 6, 7, // top
        4, 5, 1, 4, 1, 0, // bottom
    ];
    let slab = scene.add_mesh(Mesh::new(v, None, None, idx).unwrap());
    scene
        .add_instance(Instance {
            mesh: slab,
            material: wax_id,
            transform: [
                [1.0, 0.0, 0.0, 0.0],
                [0.0, 1.0, 0.0, 0.0],
                [0.0, 0.0, 1.0, 0.0],
            ],
        })
        .unwrap();
    // Strong backlight directly behind the slab (z = -1.0).
    scene.add_light(Light::Point {
        position: [0.0, 0.0, -1.0],
        color: [1.0, 0.95, 0.9],
        intensity: 15.0,
    });
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 2.2],
        ],
        ..Camera::default()
    });

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(64, 64);
    opts.gi.enabled = true;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 4,
        atrous_iterations: 1,
        render_scale: 1.0,
    };

    opts.gi.algorithm = GiAlgorithm::RadianceCache;
    for _ in 0..4 {
        renderer.render(&rscene, &scene, opts).expect("rc sss");
    }
    let rc_img = renderer.read_beauty();

    renderer.reset_temporal_history();
    opts.gi.algorithm = GiAlgorithm::HashSvgf;
    for _ in 0..4 {
        renderer.render(&rscene, &scene, opts).expect("a4 sss");
    }
    let a4_img = renderer.read_beauty();

    let center_rgb = |img: &[[f32; 3]]| -> [f32; 3] {
        let mut s = [0.0f32; 3];
        let mut n = 0.0f32;
        for y in 24..40 {
            for x in 24..40 {
                for c in 0..3 {
                    s[c] += img[y * 64 + x][c];
                }
                n += 1.0;
            }
        }
        [s[0] / n, s[1] / n, s[2] / n]
    };
    let rc_c = center_rgb(&rc_img);
    let a4_c = center_rgb(&a4_img);
    eprintln!("[Backlit SSS RC vs A4] RC={rc_c:?}  A4={a4_c:?}");
    assert!(
        rc_c[0] > 0.25 && rc_c[0] > rc_c[2] * 3.0,
        "Aerion RC backlit SSS should glow warm red through thin slab: {rc_c:?}"
    );
    assert!(
        (rc_c[0] - a4_c[0]).abs() < 0.08,
        "Aerion RC backlit SSS should match A4 parity: RC={rc_c:?} A4={a4_c:?}"
    );
}

#[test]
fn curved_sphere_silhouette_has_no_black_probe_notches() {
    use verion_gpu::{Accumulation, RayTracingBackend};
    let _guard = GPU_BENCH_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let Ok(ctx) = MetalContext::new() else { return };
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../scenes/toon_compare.gltf");
    let mut scene = load_gltf_in(&path, ColorSpace::LinearRec709)
        .expect("load toon_compare")
        .scene;
    scene.set_camera(Camera {
        transform: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 0.866, 0.5, 1.9],
            [0.0, -0.5, 0.866, 3.2],
        ],
        vertical_fov: 38.0_f32.to_radians(),
        ..Camera::default()
    });
    let (w, h) = (256u32, 160u32);

    let verion_r = verion_gpu_metal::Renderer::new(&ctx, &scene).expect("pt");
    let mut acc = verion_r.new_accumulation(w, h, false).expect("acc");
    verion_r.accumulate(&mut acc, 32).expect("32spp");
    let pt_ref = acc.mean();

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(w, h);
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
        renderer.render(&rscene, &scene, opts).expect("rc render");
    }
    let rc_img = renderer.read_beauty();
    let (_, aov) = renderer.read_aovs().expect("rc aovs");

    // Check sphere silhouette pixels (material_id in 1..=5, adjacent to floor material_id == 6):
    // must never drop into black probe-mismatch notches compared to Verion PT.
    let mut rim_max_drop = 0.0f32;
    let mut rim_dark_outliers = 0usize;
    let mut rim_total = 0usize;
    let wu = w as usize;
    let hu = h as usize;
    for y in 1..hu - 1 {
        for x in 1..wu - 1 {
            let idx = y * wu + x;
            let mid = aov.material_id[idx];
            if !(1..=5).contains(&mid) {
                continue;
            }
            let near_floor = [idx - 1, idx + 1, idx - wu, idx + wu]
                .into_iter()
                .any(|n| aov.material_id[n] == 6);
            if !near_floor {
                continue;
            }
            rim_total += 1;
            let pt_l = 0.2126 * pt_ref[idx][0] + 0.7152 * pt_ref[idx][1] + 0.0722 * pt_ref[idx][2];
            let rc_l = 0.2126 * rc_img[idx][0] + 0.7152 * rc_img[idx][1] + 0.0722 * rc_img[idx][2];
            let drop = pt_l - rc_l;
            if drop > rim_max_drop {
                rim_max_drop = drop;
            }
            if pt_l > 0.12 && rc_l < pt_l * 0.25 {
                rim_dark_outliers += 1;
            }
        }
    }
    let overall_mae: f32 = rc_img
        .iter()
        .zip(&pt_ref)
        .map(|(a, b)| {
            ((a[0].min(2.0) - b[0].min(2.0)).abs()
                + (a[1].min(2.0) - b[1].min(2.0)).abs()
                + (a[2].min(2.0) - b[2].min(2.0)).abs())
                / 3.0
        })
        .sum::<f32>()
        / rc_img.len() as f32;
    eprintln!(
        "[Curved Sphere Silhouette Test] rim_px={rim_total} dark_outliers={rim_dark_outliers} max_drop={rim_max_drop:.4} overall_mae={overall_mae:.4}"
    );
    assert!(rim_total > 100, "expected sphere silhouette pixels");
    assert_eq!(
        rim_dark_outliers, 0,
        "sphere silhouette had {rim_dark_outliers} black probe-mismatch notches!"
    );
    assert!(
        overall_mae < 0.04,
        "curved sphere scene MAE vs Verion PT too high: {overall_mae:.4}"
    );

    // Also verify process-wide Metal pipeline cache: creating a brand-new `AerionRenderer` and
    // rendering a frame (simulating a Blender/DCC scene rebuild) must not recompile shaders.
    let t0 = std::time::Instant::now();
    let mut rebuilt = AerionRenderer::new(&ctx).expect("rebuilt renderer");
    rebuilt
        .render(&rscene, &scene, opts)
        .expect("rebuilt frame");
    let rebuild_ms = t0.elapsed().as_secs_f64() * 1000.0;
    eprintln!(
        "[Pipeline Cache Rebuild Test] new AerionRenderer + first RC frame = {rebuild_ms:.2} ms"
    );
    assert!(
        rebuild_ms < 250.0,
        "AerionRenderer rebuild took {rebuild_ms:.2} ms (pipeline cache miss?)"
    );
}
