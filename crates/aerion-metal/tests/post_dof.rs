#![cfg(target_os = "macos")]

use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};
use verion_gpu::PostGrade;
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

fn quad_mesh(half_w: f32, half_h: f32) -> Mesh {
    Mesh::new(
        vec![
            [-half_w, -half_h, 0.0],
            [half_w, -half_h, 0.0],
            [half_w, half_h, 0.0],
            [-half_w, half_h, 0.0],
        ],
        Some(vec![[0.0, 0.0, 1.0]; 4]),
        None,
        vec![0, 1, 2, 0, 2, 3],
    )
    .expect("valid quad")
}

fn translate(x: f32, y: f32, z: f32) -> Transform {
    [[1.0, 0.0, 0.0, x], [0.0, 1.0, 0.0, y], [0.0, 0.0, 1.0, z]]
}

fn lum(c: [f32; 3]) -> f32 {
    0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
}

fn horizontal_gradient_energy(
    img: &[[f32; 3]],
    w: usize,
    x0: usize,
    x1: usize,
    y0: usize,
    y1: usize,
) -> f64 {
    let mut sum = 0.0f64;
    let mut n = 0usize;
    for y in y0..y1 {
        for x in x0..(x1.saturating_sub(1)) {
            let a = lum(img[y * w + x]);
            let b = lum(img[y * w + x + 1]);
            let d = f64::from(a - b);
            sum += d * d;
            n += 1;
        }
    }
    sum / n.max(1) as f64
}

#[test]
fn aerion_physical_bokeh_dof_blurs_background_and_keeps_focus_plane_sharp() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();

    let white = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.95; 3],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let dark = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.05; 3],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let fg_bright = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.9, 0.25, 0.2],
            roughness: 0.7,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let fg_dark = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.1, 0.2, 0.85],
            roughness: 0.7,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });

    // High-contrast vertical stripes on the far background plane (z = -10).
    let bg_strip = scene.add_mesh(quad_mesh(0.25, 6.0));
    for i in -12..=12 {
        let mat = if i % 2 == 0 { white } else { dark };
        scene
            .add_instance(Instance {
                mesh: bg_strip,
                material: mat,
                transform: translate(i as f32 * 0.5, 0.0, -10.0),
            })
            .unwrap();
    }

    // Four high-contrast foreground stripes at the focus plane (z = -2, left half of screen).
    let fg_panel = scene.add_mesh(quad_mesh(0.14, 0.55));
    for i in 0..4 {
        let mat = if i % 2 == 0 { fg_bright } else { fg_dark };
        scene
            .add_instance(Instance {
                mesh: fg_panel,
                material: mat,
                transform: translate(-0.82 + i as f32 * 0.28, 0.0, -2.0),
            })
            .unwrap();
    }

    scene.add_light(Light::Directional {
        color: [1.0; 3],
        intensity: 3.0,
        direction: [0.0, 0.0, -1.0],
    });
    scene.add_light(Light::Environment { color: [0.15; 3] });

    // Pinhole camera first.
    let mut cam = Camera {
        vertical_fov: 0.8,
        focus_distance: 2.0,
        aperture_radius: 0.0,
        ..Camera::default()
    };
    scene.set_camera(cam);

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");

    let (w, h) = (256u32, 192u32);
    let opts = RenderOptions::new(w, h); // Physical mode (`stylized = false`)
    let t_pin = renderer.render(&rscene, &scene, opts).expect("pinhole");
    let img_pin = renderer.read_beauty();
    assert!(
        !t_pin.passes.iter().any(|p| p.name == "postprocess"),
        "pinhole physical with identity grade should skip postprocess"
    );

    // Enable thin-lens aperture focused at z = -2 (distance = 2.0).
    cam.aperture_radius = 0.14;
    scene.set_camera(cam);
    let t_dof = renderer.render(&rscene, &scene, opts).expect("dof");
    let img_dof = renderer.read_beauty();
    assert!(
        t_dof.passes.iter().any(|p| p.name == "postprocess"),
        "physical Aerion with aperture > 0 must run postprocess DoF pass"
    );
    assert!(img_dof.iter().flatten().all(|v| v.is_finite() && *v >= 0.0));

    // Right half shows the far striped background (z = -10): DoF should blur high-frequency edges strongly.
    let bg_pin = horizontal_gradient_energy(&img_pin, w as usize, 150, 240, 48, 144);
    let bg_dof = horizontal_gradient_energy(&img_dof, w as usize, 150, 240, 48, 144);
    // Left half interior strictly on the in-focus foreground stripes (z = -2): energy should remain sharp.
    let fg_pin = horizontal_gradient_energy(&img_pin, w as usize, 36, 120, 64, 128);
    let fg_dof = horizontal_gradient_energy(&img_dof, w as usize, 36, 120, 64, 128);

    eprintln!(
        "[aerion DoF] bg_edge pin={bg_pin:.5} dof={bg_dof:.5} (ratio={:.2}) | fg_edge pin={fg_pin:.5} dof={fg_dof:.5} (ratio={:.2})",
        bg_dof / bg_pin.max(1e-9),
        fg_dof / fg_pin.max(1e-9),
    );
    assert!(
        bg_dof < bg_pin * 0.4,
        "out-of-focus background stripes should blur significantly: bg_pin={bg_pin} bg_dof={bg_dof}"
    );
    assert!(
        fg_dof > fg_pin * 0.65,
        "in-focus foreground edge should stay sharp: fg_pin={fg_pin} fg_dof={fg_dof}"
    );
}

#[test]
fn aerion_physical_postprocess_applies_vignette_contrast_and_bloom_without_outlines() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();
    let wall = scene.add_mesh(quad_mesh(6.0, 6.0));
    let mat = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.55, 0.55, 0.55],
            roughness: 0.8,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    scene
        .add_instance(Instance {
            mesh: wall,
            material: mat,
            transform: translate(0.0, 0.0, -3.0),
        })
        .unwrap();
    scene.add_light(Light::Directional {
        color: [1.0; 3],
        intensity: 3.0,
        direction: [0.0, 0.0, -1.0],
    });
    scene.set_camera(Camera::default());

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let (w, h) = (128u32, 128u32);

    let mut opts = RenderOptions::new(w, h);
    opts.stylized = false;
    opts.grade = PostGrade {
        contrast: 1.35,
        vignette_intensity: 0.85,
        vignette_smoothness: 0.6,
        bloom_intensity: 0.25,
        bloom_threshold: 0.5,
        sharpen: 0.4,
        grain_intensity: 0.04,
        ..PostGrade::default()
    };
    let t = renderer.render(&rscene, &scene, opts).expect("post");
    let img = renderer.read_beauty();
    assert!(t.passes.iter().any(|p| p.name == "postprocess"));
    assert!(img.iter().flatten().all(|v| v.is_finite() && *v >= 0.0));

    let center = lum(img[(h as usize / 2) * w as usize + (w as usize / 2)]);
    let corner = lum(img[2 * w as usize + 2]);
    assert!(
        center > corner * 2.0,
        "vignette should darken corners in physical Aerion: center={center} corner={corner}"
    );
}

#[test]
fn aerion_multi_layer_alpha_composites_semitransparent_cards_without_cutoff() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();
    let quad = scene.add_mesh(quad_mesh(4.0, 4.0));
    let back_red = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.9, 0.05, 0.05],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let front_green = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.05, 0.9, 0.1],
            roughness: 0.9,
            opacity: 0.4, // below old 0.5 binary cutoff!
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    scene
        .add_instance(Instance {
            mesh: quad,
            material: back_red,
            transform: translate(0.0, 0.0, -4.0),
        })
        .unwrap();
    scene
        .add_instance(Instance {
            mesh: quad,
            material: front_green,
            transform: translate(0.0, 0.0, -2.0),
        })
        .unwrap();
    scene.add_light(Light::Directional {
        color: [1.0; 3],
        intensity: 3.0,
        direction: [0.0, 0.0, -1.0],
    });
    scene.set_camera(Camera::default());

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let (w, h) = (64u32, 64u32);
    renderer
        .render(&rscene, &scene, RenderOptions::new(w, h))
        .expect("render");
    let img = renderer.read_beauty();
    let px = img[(h as usize / 2) * w as usize + (w as usize / 2)];
    eprintln!("[aerion alpha composite] center rgb={px:?}");
    assert!(
        px[0] > 0.2 && px[1] > 0.15,
        "opacity=0.4 green card over red backdrop must composite both colors: {px:?}"
    );
}

#[test]
fn aerion_fxaa_smooths_high_contrast_diagonal_silhouettes() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();
    // Tilted bright quad against dark sky produces a high-contrast diagonal silhouette edge.
    let tilt = 22.0f32.to_radians();
    let (sn, cs) = tilt.sin_cos();
    let mesh = scene.add_mesh(quad_mesh(0.9, 0.9));
    let mat = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.95; 3],
            roughness: 0.8,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    scene
        .add_instance(Instance {
            mesh,
            material: mat,
            transform: [
                [cs, -sn, 0.0, 0.0],
                [sn, cs, 0.0, 0.0],
                [0.0, 0.0, 1.0, -3.0],
            ],
        })
        .unwrap();
    scene.add_light(Light::Directional {
        color: [1.0; 3],
        intensity: 3.0,
        direction: [0.0, 0.0, -1.0],
    });
    scene.set_camera(Camera::default());

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let (w, h) = (128u32, 128u32);

    let mut opts_off = RenderOptions::new(w, h);
    opts_off.anti_aliasing = false;
    renderer.render(&rscene, &scene, opts_off).expect("no aa");
    let img_off = renderer.read_beauty();

    let mut opts_on = RenderOptions::new(w, h);
    opts_on.anti_aliasing = true;
    let t_aa = renderer.render(&rscene, &scene, opts_on).expect("fxaa");
    let img_on = renderer.read_beauty();
    assert!(t_aa.passes.iter().any(|p| p.name == "postprocess"));
    assert!(img_on.iter().flatten().all(|v| v.is_finite() && *v >= 0.0));

    // FXAA introduces smooth intermediate transition pixels along the diagonal silhouette
    // compared to hard 0/1 aliased rasterization.
    let mid_count = |img: &[[f32; 3]]| -> usize {
        img.iter()
            .filter(|c| {
                let l = lum(**c);
                l > 0.05 && l < 0.75
            })
            .count()
    };
    let m_off = mid_count(&img_off);
    let m_on = mid_count(&img_on);
    eprintln!("[aerion FXAA] edge mid-tone pixels: off={m_off} on={m_on}");
    assert!(
        m_on > m_off + 20,
        "FXAA should produce smooth transition pixels along diagonal silhouette: off={m_off} on={m_on}"
    );
}

#[test]
fn aerion_gtao_darkens_concave_corner_while_keeping_open_flat_surface_bright() {
    let Some(ctx) = metal_ctx() else { return };
    let mut scene = Scene::default();
    let mat = scene.add_material(Material {
        base: BaseBsdf {
            base_color: [0.65; 3],
            roughness: 0.9,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    // Back wall at z = -3.0 and perpendicular right wall at x = 0.0 (forming a 90-degree concave corner).
    let back_wall = scene.add_mesh(quad_mesh(3.0, 3.0));
    let side_wall = scene.add_mesh(
        Mesh::new(
            vec![
                [0.0, -3.0, -3.0],
                [0.0, -3.0, 0.0],
                [0.0, 3.0, 0.0],
                [0.0, 3.0, -3.0],
            ],
            Some(vec![[-1.0, 0.0, 0.0]; 4]),
            None,
            vec![0, 1, 2, 0, 2, 3],
        )
        .unwrap(),
    );
    scene
        .add_instance(Instance {
            mesh: back_wall,
            material: mat,
            transform: translate(-1.5, 0.0, -3.0),
        })
        .unwrap();
    scene
        .add_instance(Instance {
            mesh: side_wall,
            material: mat,
            transform: translate(0.0, 0.0, 0.0),
        })
        .unwrap();
    scene.add_light(Light::Environment { color: [1.0; 3] });
    let mut cam = Camera {
        vertical_fov: 0.85,
        ..Camera::default()
    };
    cam.transform[0][3] = -0.75;
    scene.set_camera(cam);

    let (rscene, _) = MetalRenderScene::from_scene(&ctx, &scene).expect("scene");
    let mut renderer = AerionRenderer::new(&ctx).expect("renderer");
    let (w, h) = (128u32, 128u32);

    let mut opts_no_ao = RenderOptions::new(w, h);
    opts_no_ao.gi.enabled = true;
    opts_no_ao.gi.ambient_occlusion = false;
    opts_no_ao.temporal.enabled = true;
    for _ in 0..8 {
        renderer.render(&rscene, &scene, opts_no_ao).expect("no ao");
    }
    let img_no_ao = renderer.read_beauty();

    let mut renderer_ao = AerionRenderer::new(&ctx).expect("renderer ao");
    let mut opts_ao = opts_no_ao;
    opts_ao.gi.ambient_occlusion = true;
    opts_ao.gi.ao_radius = 0.8;
    opts_ao.gi.ao_strength = 1.5;
    for _ in 0..8 {
        renderer_ao.render(&rscene, &scene, opts_ao).expect("ao");
    }
    let img_ao = renderer_ao.read_beauty();

    // Sample near the concave 90-degree crease (x ~ 82..90, just left of x=0 wall) vs open wall (x ~ 20..30).
    let avg_roi = |img: &[[f32; 3]], x0: usize, x1: usize| -> f32 {
        let mut s = 0.0f32;
        let mut n = 0usize;
        for y in 48..80 {
            for x in x0..x1 {
                s += lum(img[y * w as usize + x]);
                n += 1;
            }
        }
        s / n.max(1) as f32
    };
    let crease_no_ao = avg_roi(&img_no_ao, 80, 92);
    let crease_ao = avg_roi(&img_ao, 80, 92);
    let open_no_ao = avg_roi(&img_no_ao, 16, 32);
    let open_ao = avg_roi(&img_ao, 16, 32);
    eprintln!(
        "[aerion GTAO] crease: no_ao={crease_no_ao:.4} ao={crease_ao:.4} (ratio={:.3}) | open: no_ao={open_no_ao:.4} ao={open_ao:.4} (ratio={:.3})",
        crease_ao / crease_no_ao.max(1e-5),
        open_ao / open_no_ao.max(1e-5),
    );
    assert!(
        crease_ao < crease_no_ao * 0.92,
        "GTAO should noticeably darken concave corner: no_ao={crease_no_ao} ao={crease_ao}"
    );
    assert!(
        open_ao > open_no_ao * 0.90,
        "GTAO should leave open flat wall nearly unchanged: no_ao={open_no_ao} ao={open_ao}"
    );
}
