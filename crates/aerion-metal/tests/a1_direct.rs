#![cfg(target_os = "macos")]

use std::path::Path;

use aerion_core::FrameBudget;
use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};
use verion_gpu::RayTracingBackend;
use verion_scene::{Camera, IDENTITY, Instance, Light, Material, Mesh, Scene};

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
fn vbuffer_resolve_matches_verion_raytraced_gbuffer_on_cornell_box() {
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/cornell_box.gltf"
    ));
    let scene = verion_render_io::load_gltf(path)
        .expect("cornell_box.gltf loads")
        .scene;
    let (w, h) = (256u32, 256u32);

    // 1. Verion reference raytraced G-Buffer.
    let verion_r = verion_gpu_metal::Renderer::new(&ctx, &scene).expect("verion renderer");
    let (ref_normals, ref_aovs) = verion_r.render_gbuffer(w, h).expect("verion gbuffer");

    // 2. Aerion A1 Raster Visibility Buffer + Compute Resolve.
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("aerion scene");
    let mut aerion_r = AerionRenderer::new(&ctx).expect("aerion renderer");
    let mut opts = RenderOptions::new(w, h);
    opts.write_lighting = true;
    let timings = aerion_r
        .render(&rscene, &scene, opts)
        .expect("aerion render");
    let (ae_normals, ae_aovs) = aerion_r.read_aovs().expect("aerion aovs");
    let beauty = aerion_r.read_beauty();
    let lighting = aerion_r.read_lighting().expect("aerion lighting");

    let n_px = (w * h) as usize;
    let mut obj_match = 0usize;
    let mut mat_match = 0usize;
    let mut depth_ok = 0usize;
    let mut normal_ok = 0usize;
    let mut albedo_ok = 0usize;
    let mut hit_count = 0usize;
    let mut non_zero_beauty = 0usize;
    let mut non_zero_direct = 0usize;

    for i in 0..n_px {
        let b = beauty[i];
        assert!(
            b[0].is_finite()
                && b[1].is_finite()
                && b[2].is_finite()
                && b[0] >= 0.0
                && b[1] >= 0.0
                && b[2] >= 0.0,
            "invalid beauty pixel {i}: {b:?}"
        );
        if b[0] + b[1] + b[2] > 1e-4 {
            non_zero_beauty += 1;
        }
        let dd = lighting.direct_diffuse[i];
        if dd[0] + dd[1] + dd[2] > 1e-4 {
            non_zero_direct += 1;
        }

        if ae_aovs.object_id[i] == ref_aovs.object_id[i] {
            obj_match += 1;
        }
        if ae_aovs.material_id[i] == ref_aovs.material_id[i] {
            mat_match += 1;
        }
        if ae_aovs.object_id[i] != 0 && ae_aovs.object_id[i] == ref_aovs.object_id[i] {
            hit_count += 1;
            if (ae_aovs.depth[i] - ref_aovs.depth[i]).abs() < 2e-3 {
                depth_ok += 1;
            }
            let rn = ref_normals[i];
            let an = ae_normals[i];
            let dot = rn[0] * an[0] + rn[1] * an[1] + rn[2] * an[2];
            if dot > 0.998 {
                normal_ok += 1;
            }
            let ra = ref_aovs.albedo[i];
            let aa = ae_aovs.albedo[i];
            if (ra[0] - aa[0]).abs() < 2e-3
                && (ra[1] - aa[1]).abs() < 2e-3
                && (ra[2] - aa[2]).abs() < 2e-3
            {
                albedo_ok += 1;
            }
        }
    }

    let obj_ratio = obj_match as f64 / n_px as f64;
    let mat_ratio = mat_match as f64 / n_px as f64;
    let depth_ratio = depth_ok as f64 / hit_count.max(1) as f64;
    let normal_ratio = normal_ok as f64 / hit_count.max(1) as f64;
    let albedo_ratio = albedo_ok as f64 / hit_count.max(1) as f64;
    eprintln!(
        "[aerion A1 Cornell 256] obj={:.2}% mat={:.2}% depth={:.2}% normal={:.2}% albedo={:.2}% lit_px={}/{} gpu={:.3}ms",
        obj_ratio * 100.0,
        mat_ratio * 100.0,
        depth_ratio * 100.0,
        normal_ratio * 100.0,
        albedo_ratio * 100.0,
        non_zero_direct,
        n_px,
        timings.total_gpu_ms
    );

    assert!(
        obj_ratio > 0.99,
        "object_id agreement too low: {obj_ratio:.4}"
    );
    assert!(
        mat_ratio > 0.99,
        "material_id agreement too low: {mat_ratio:.4}"
    );
    assert!(
        depth_ratio > 0.99,
        "depth agreement too low: {depth_ratio:.4}"
    );
    assert!(
        normal_ratio > 0.99,
        "normal agreement too low: {normal_ratio:.4}"
    );
    assert!(
        albedo_ratio > 0.99,
        "albedo agreement too low: {albedo_ratio:.4}"
    );
    assert!(
        non_zero_beauty > n_px / 2,
        "expected mostly lit Cornell Box, got {non_zero_beauty}/{n_px}"
    );
    assert!(
        non_zero_direct > n_px / 2,
        "expected direct_diffuse populated, got {non_zero_direct}/{n_px}"
    );
}

#[test]
fn rayquery_directional_shadow_is_exact_and_acne_free() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::new();

    // Large matte white floor at y = 0.
    let floor = Mesh::new(
        vec![
            [-5.0, 0.0, -5.0],
            [5.0, 0.0, -5.0],
            [5.0, 0.0, 5.0],
            [-5.0, 0.0, 5.0],
        ],
        None,
        None,
        vec![0, 1, 2, 0, 2, 3],
    )
    .expect("floor mesh");
    let floor_id = scene.add_mesh(floor);

    // Small occluder floating at y = 2 directly over the left half of the view (x in [-1.5, -0.2]).
    let blocker = Mesh::new(
        vec![
            [-1.5, 2.0, -1.0],
            [-0.2, 2.0, -1.0],
            [-0.2, 2.0, 1.0],
            [-1.5, 2.0, 1.0],
        ],
        None,
        None,
        vec![0, 1, 2, 0, 2, 3],
    )
    .expect("blocker mesh");
    let blocker_id = scene.add_mesh(blocker);

    let mut mat = Material::default();
    mat.base.base_color = [0.8, 0.8, 0.8];
    mat.base.roughness = 1.0;
    mat.base.metallic = 0.0;
    let mat_id = scene.add_material(mat);

    scene
        .add_instance(Instance {
            mesh: floor_id,
            material: mat_id,
            transform: IDENTITY,
        })
        .expect("floor instance");
    scene
        .add_instance(Instance {
            mesh: blocker_id,
            material: mat_id,
            transform: IDENTITY,
        })
        .expect("blocker instance");

    // Straight-down directional light (direction = (0, -1, 0), intensity = pi so Lambertian = 0.8 * (1 - F0)).
    scene.add_light(Light::Directional {
        direction: [0.0, -1.0, 0.0],
        color: [1.0, 1.0, 1.0],
        intensity: std::f32::consts::PI,
    });

    // Camera at (0, 1.2, 3.0) looking slightly down at the floor (0, 0, 0) so blocker at y=2 is above camera!
    let mut cam = Camera::default();
    let eye = [0.0f32, 1.2, 3.0];
    let target = [0.0f32, 0.0, 0.0];
    let fwd = normalize([target[0] - eye[0], target[1] - eye[1], target[2] - eye[2]]);
    let right = normalize(cross(fwd, [0.0, 1.0, 0.0]));
    let up = cross(right, fwd);
    cam.transform = [
        [right[0], up[0], -fwd[0], eye[0]],
        [right[1], up[1], -fwd[1], eye[1]],
        [right[2], up[2], -fwd[2], eye[2]],
    ];
    scene.set_camera(cam);

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut aerion_r = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(128, 128);
    opts.env_diffuse_scale = 0.0;
    opts.write_lighting = true;
    aerion_r.render(&rscene, &scene, opts).expect("render");
    let beauty = aerion_r.read_beauty();
    let lighting = aerion_r.read_lighting().expect("lighting");

    // Sample the shadowed left region (x=40, y=64) vs unshadowed right region (x=96, y=64).
    let shadow_px = beauty[64 * 128 + 40];
    let lit_px = beauty[64 * 128 + 96];
    let lit_vis = lighting.visibility[64 * 128 + 96];
    let shadow_vis = lighting.visibility[64 * 128 + 40];
    eprintln!(
        "[aerion A1 shadow] shadow={shadow_px:?} (vis={shadow_vis:.4}) lit={lit_px:?} (vis={lit_vis:.4})"
    );
    assert!(
        shadow_px[0] < 1e-4,
        "shadowed pixel should be dark: {shadow_px:?}"
    );
    assert!(
        lit_px[0] > 0.65 && lit_px[0] < 0.85,
        "lit pixel should match Lambertian ~0.77: {lit_px:?}"
    );
    assert!(shadow_vis < 1e-4 && lit_vis > 0.5);
}

#[test]
fn smooth_shading_has_no_shadow_terminator_facets() {
    let Some(ctx) = metal_ctx() else { return };
    // A bare icosahedron whose vertex normals are the sphere's: shading normals tilt up to 37 degrees
    // from the facets. It is convex and alone, so wherever its shading normal faces the sun the light
    // must be fully visible; shadow rays leaving the flat facets would hit the mesh itself instead.
    let t = (1.0 + 5.0f32.sqrt()) / 2.0;
    let positions: Vec<[f32; 3]> = [
        [-1.0, t, 0.0],
        [1.0, t, 0.0],
        [-1.0, -t, 0.0],
        [1.0, -t, 0.0],
        [0.0, -1.0, t],
        [0.0, 1.0, t],
        [0.0, -1.0, -t],
        [0.0, 1.0, -t],
        [t, 0.0, -1.0],
        [t, 0.0, 1.0],
        [-t, 0.0, -1.0],
        [-t, 0.0, 1.0],
    ]
    .map(normalize)
    .to_vec();
    #[rustfmt::skip]
    let indices = vec![
        0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11,
        1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
        3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9,
        4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1,
    ];
    let mesh = Mesh::new(positions.clone(), Some(positions), None, indices).expect("mesh");
    let mut scene = Scene::new();
    let mesh = scene.add_mesh(mesh);
    let mut mat = Material::default();
    mat.base.roughness = 1.0;
    let mat = scene.add_material(mat);
    scene
        .add_instance(Instance {
            mesh,
            material: mat,
            transform: IDENTITY,
        })
        .expect("instance");
    // Off the icosahedron's symmetry axes, so some facets face away from the sun while their shading
    // normals still face it.
    scene.add_light(Light::Directional {
        direction: normalize([-1.0, -0.6, -0.3]),
        color: [1.0; 3],
        intensity: std::f32::consts::PI,
    });
    let mut cam = Camera::default();
    cam.transform[2][3] = 3.0;
    scene.set_camera(cam);

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut aerion_r = AerionRenderer::new(&ctx).expect("renderer");
    let mut opts = RenderOptions::new(64, 64);
    opts.env_diffuse_scale = 0.0;
    opts.write_lighting = true;
    aerion_r.render(&rscene, &scene, opts).expect("render");
    // Visibility is 1 where no light reaches the point, so a shadowed pixel is always a self-shadow.
    let vis = aerion_r.read_lighting().expect("lighting").visibility;
    let shadowed = vis.iter().filter(|&&v| v < 0.5).count();
    assert!(
        shadowed <= 10,
        "{shadowed} pixels are shadowed by the mesh's own facets"
    );
}

#[test]
fn renders_cornell_box_1080p_above_60fps_with_pass_timings() {
    let Some(ctx) = metal_ctx() else { return };
    let path = Path::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../scenes/cornell_box.gltf"
    ));
    let scene = verion_render_io::load_gltf(path)
        .expect("cornell_box.gltf loads")
        .scene;
    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut aerion_r = AerionRenderer::new(&ctx).expect("renderer");

    let mut opts = RenderOptions::new(1920, 1080);
    opts.write_lighting = true;

    let mut steady = None;
    for frame in 0..4 {
        let t = aerion_r
            .render(&rscene, &scene, opts)
            .expect("render 1080p");
        if frame == 3 {
            steady = Some(t);
        }
    }
    let t = steady.unwrap();
    eprintln!(
        "[aerion A1 1080p Cornell] total_gpu={:.3} ms ({:.0} FPS) cpu={:.3} ms passes={:?}",
        t.total_gpu_ms,
        1000.0 / t.total_gpu_ms.max(1e-3),
        t.cpu_ms,
        t.passes
    );
    assert_eq!(t.passes.len(), 4);
    assert!(
        t.total_gpu_ms > 0.0 && t.total_gpu_ms < FrameBudget::default().max_frame_ms(),
        "1080p A1 exceeded 60 FPS budget: {:.3} ms",
        t.total_gpu_ms
    );
}

fn cross(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    ]
}

fn normalize(v: [f32; 3]) -> [f32; 3] {
    let l = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt().max(1e-8);
    [v[0] / l, v[1] / l, v[2] / l]
}
