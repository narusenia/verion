#![cfg(target_os = "macos")]

use aerion_core::{AdaptiveQualityOptions, AdaptiveQualityScheduler, GiOptions, TemporalOptions};
use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};
use verion_scene::{BaseBsdf, Camera, Instance, Light, Material, Mesh, Scene, Transform};

fn metal_ctx() -> Option<MetalContext> {
    match MetalContext::new() {
        Ok(ctx) => Some(ctx),
        Err(aerion_metal::Error::NoDevice | aerion_metal::Error::RaytracingUnsupported { .. }) => {
            None
        }
        Err(e) => panic!("unexpected Metal error: {e}"),
    }
}

fn unit_box_mesh() -> Mesh {
    let p = vec![
        [-0.5, -0.5, 0.5],
        [0.5, -0.5, 0.5],
        [0.5, 0.5, 0.5],
        [-0.5, 0.5, 0.5],
        [-0.5, -0.5, -0.5],
        [0.5, -0.5, -0.5],
        [0.5, 0.5, -0.5],
        [-0.5, 0.5, -0.5],
    ];
    let idx = vec![
        0, 1, 2, 0, 2, 3, // +Z
        5, 4, 7, 5, 7, 6, // -Z
        4, 0, 3, 4, 3, 7, // -X
        1, 5, 6, 1, 6, 2, // +X
        3, 2, 6, 3, 6, 7, // +Y
        4, 5, 1, 4, 1, 0, // -Y
    ];
    Mesh::new(p, None, None, idx).expect("valid box mesh")
}

fn xform_trs(t: [f32; 3], s: [f32; 3]) -> Transform {
    [
        [s[0], 0.0, 0.0, t[0]],
        [0.0, s[1], 0.0, t[1]],
        [0.0, 0.0, s[2], t[2]],
    ]
}

fn phys_mat(base_color: [f32; 3], roughness: f32) -> Material {
    Material {
        base: BaseBsdf {
            base_color,
            roughness,
            ..BaseBsdf::default()
        },
        ..Material::default()
    }
}

fn mk_inst(
    mesh: verion_scene::MeshId,
    material: verion_scene::MaterialId,
    transform: Transform,
) -> Instance {
    Instance {
        mesh,
        material,
        transform,
    }
}

fn image_mae(a: &[[f32; 3]], b: &[[f32; 3]]) -> f64 {
    let mut sum = 0.0f64;
    for (p, q) in a.iter().zip(b.iter()) {
        for c in 0..3 {
            sum += f64::from((p[c] - q[c]).abs());
        }
    }
    sum / (a.len().max(1) * 3) as f64
}

#[test]
fn frustum_culling_matches_unculled_output_and_culls_offscreen_instances() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();
    let mesh = scene.add_mesh(unit_box_mesh());
    let mat = scene.add_material(phys_mat([0.7, 0.5, 0.3], 0.6));

    // 250 boxes inside the view frustum (z = -6..-16), 250 boxes behind the camera (z = +8..+18).
    for i in 0..250 {
        let gx = (i % 10) as f32 - 4.5;
        let gy = ((i / 10) % 5) as f32 - 2.0;
        let gz = -6.0 - (i / 50) as f32 * 2.0;
        scene
            .add_instance(mk_inst(
                mesh,
                mat,
                xform_trs([gx * 0.9, gy * 0.9, gz], [0.5; 3]),
            ))
            .unwrap();
    }
    for i in 0..250 {
        let gx = (i % 10) as f32 - 4.5;
        let gy = ((i / 10) % 5) as f32 - 2.0;
        let gz = 8.0 + (i / 50) as f32 * 2.0;
        scene
            .add_instance(mk_inst(
                mesh,
                mat,
                xform_trs([gx * 0.9, gy * 0.9, gz], [0.5; 3]),
            ))
            .unwrap();
    }
    scene.add_light(Light::Directional {
        color: [1.0, 0.95, 0.9],
        intensity: 3.0,
        direction: [-0.4, -0.8, -0.4],
    });
    scene.add_light(Light::Environment {
        color: [0.1, 0.12, 0.16],
    });
    let mut cam = Camera::default();
    cam.transform[2][3] = 2.0;
    cam.vertical_fov = 0.8;
    scene.set_camera(cam);

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");

    let mut opts_off = RenderOptions::new(256, 256);
    opts_off.gpu_culling = false;
    opts_off.hiz_culling = false;
    renderer.render(&rscene, &scene, opts_off).expect("no cull");
    let img_ref = renderer.read_beauty();

    let mut opts_on = RenderOptions::new(256, 256);
    opts_on.gpu_culling = true;
    opts_on.hiz_culling = false;
    renderer
        .render(&rscene, &scene, opts_on)
        .expect("frustum cull");
    let img_cull = renderer.read_beauty();
    let stats = renderer.last_cull_stats();

    let mae = image_mae(&img_ref, &img_cull);
    eprintln!("[aerion A5 frustum] stats={stats:?} mae_vs_unculled={mae:.6}");
    assert_eq!(stats.total_instances, 500);
    assert!(
        stats.frustum_culled >= 250,
        "expected >=250 offscreen instances culled, got {stats:?}"
    );
    assert!(
        mae < 1e-4,
        "frustum culling altered visible pixels: mae={mae}"
    );
}

#[test]
fn hiz_occlusion_culling_culls_instances_hidden_behind_occluder_wall() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();
    let mesh = scene.add_mesh(unit_box_mesh());
    let wall_mat = scene.add_material(phys_mat([0.6, 0.6, 0.65], 0.8));
    let hidden_mat = scene.add_material(phys_mat([0.9, 0.1, 0.1], 0.5));

    // Large opaque occluder wall covering the view at z = -3.
    scene
        .add_instance(mk_inst(
            mesh,
            wall_mat,
            xform_trs([0.0, 0.0, -3.0], [8.0, 8.0, 0.4]),
        ))
        .unwrap();
    // 200 small cubes strictly behind the wall at z = -8..-12.
    for i in 0..200 {
        let gx = ((i % 20) as f32 - 9.5) * 0.25;
        let gy = ((i / 20) as f32 - 4.5) * 0.25;
        let gz = -8.0 - (i % 5) as f32 * 0.8;
        scene
            .add_instance(mk_inst(mesh, hidden_mat, xform_trs([gx, gy, gz], [0.2; 3])))
            .unwrap();
    }
    scene.add_light(Light::Directional {
        color: [1.0; 3],
        intensity: 3.0,
        direction: [0.0, -0.3, -1.0],
    });
    let mut cam = Camera::default();
    cam.transform[2][3] = 2.0;
    cam.vertical_fov = 0.8;
    scene.set_camera(cam);

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");

    let mut opts_off = RenderOptions::new(256, 256);
    opts_off.gpu_culling = false;
    opts_off.hiz_culling = false;
    renderer.render(&rscene, &scene, opts_off).expect("no cull");
    let img_ref = renderer.read_beauty();

    let mut opts_hiz = RenderOptions::new(256, 256);
    opts_hiz.gpu_culling = true;
    opts_hiz.hiz_culling = true;
    // Frame 0 populates the Hi-Z pyramid; Frame 1 uses it to occlusion-cull the hidden cubes.
    renderer.render(&rscene, &scene, opts_hiz).expect("frame 0");
    renderer.render(&rscene, &scene, opts_hiz).expect("frame 1");
    let img_hiz = renderer.read_beauty();
    let stats = renderer.last_cull_stats();

    let mae = image_mae(&img_ref, &img_hiz);
    eprintln!("[aerion A5 Hi-Z] stats={stats:?} mae_vs_unculled={mae:.6}");
    assert_eq!(stats.total_instances, 201);
    assert!(
        stats.hiz_culled >= 180,
        "expected >=180 hidden cubes culled by Hi-Z, got {stats:?}"
    );
    assert!(
        mae < 1e-4,
        "Hi-Z occlusion culling altered visible pixels: mae={mae}"
    );
}

#[test]
fn thousand_instances_1080p_with_gpu_culling_and_adaptive_quality_scheduler() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();
    let mesh = scene.add_mesh(unit_box_mesh());
    let mat = scene.add_material(phys_mat([0.65, 0.7, 0.75], 0.5));
    // 1,000 instances spread across 360 degrees around the camera (roughly 25% visible).
    for i in 0..1000 {
        let angle = (i as f32) * 0.17;
        let radius = 6.0 + (i % 15) as f32 * 1.4;
        let y = ((i / 15) % 10) as f32 * 0.7 - 3.0;
        scene
            .add_instance(mk_inst(
                mesh,
                mat,
                xform_trs([angle.cos() * radius, y, angle.sin() * radius], [0.45; 3]),
            ))
            .unwrap();
    }
    scene.add_light(Light::Directional {
        color: [1.0, 0.96, 0.9],
        intensity: 3.0,
        direction: [-0.4, -0.8, -0.4],
    });
    scene.add_light(Light::Environment {
        color: [0.12, 0.14, 0.18],
    });
    let cam = Camera {
        vertical_fov: 0.85,
        ..Camera::default()
    };
    scene.set_camera(cam);

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");

    let mut opts = RenderOptions::new(1920, 1080);
    opts.gpu_culling = true;
    opts.hiz_culling = true;
    opts.temporal = TemporalOptions {
        enabled: true,
        jitter: false,
        max_history: 16,
        atrous_iterations: 1,
        render_scale: 0.67,
    };
    opts.gi = GiOptions {
        enabled: true,
        ..GiOptions::default()
    };

    let aq_opts = AdaptiveQualityOptions {
        enabled: true,
        target_fps: 60.0,
        min_render_scale: 0.5,
        max_render_scale: 1.0,
        allow_atrous_scaling: true,
    };
    let mut sched = AdaptiveQualityScheduler::new(opts.temporal.render_scale, 1);

    let mut last_t = None;
    for _ in 0..6 {
        let t = renderer.render(&rscene, &scene, opts).expect("1080p 1k");
        sched.record_and_adjust(t.total_gpu_ms, aq_opts, &mut opts.temporal);
        last_t = Some(t);
    }
    let t = last_t.unwrap();
    let stats = renderer.last_cull_stats();
    eprintln!(
        "[aerion A5 1080p 1k instances] total={:.2}ms ({:.0}fps) scale={:.2} stats={stats:?} passes={:?}",
        t.total_gpu_ms,
        1000.0 / t.total_gpu_ms.max(0.01),
        opts.temporal.render_scale,
        t.passes
    );
    assert_eq!(stats.total_instances, 1000);
    assert!(
        stats.frustum_culled + stats.hiz_culled >= 500,
        "expected >50% instances culled in 360-degree field: {stats:?}"
    );
    assert!(
        t.total_gpu_ms < 25.0,
        "1080p 1,000-instance scene exceeded real-time budget: {:.2} ms",
        t.total_gpu_ms
    );
}
