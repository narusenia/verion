//! Compares GPU Stylization + PostProcess (`render_stylized`) against the CPU reference
//! (`verion-stylization::stylize_image`, `outline`, `color_grade`).
#![cfg(target_os = "macos")]

use verion_gpu::{Accumulation as _, PostGrade, RayTracingBackend as _};
use verion_gpu_metal::{Error, MetalContext, Renderer};
use verion_scene::{
    BaseBsdf, Camera, ColorAdjust, FaceShadow, HairHighlight, HighlightShape, HybridSurface,
    IDENTITY, Image, Instance, Light, MatCap, Material, Mesh, OutlineStyle, RimLight, Scene,
    ShadowPalette, StylizationLayer, StylizedSpecular, ToonRamp,
};
use verion_stylization::{ColorGrade, Frame, PostFrame, color_grade, outline, stylize_image};

fn context() -> Option<MetalContext> {
    match MetalContext::new() {
        Ok(ctx) => Some(ctx),
        Err(e @ (Error::NoDevice | Error::RaytracingUnsupported { .. })) => {
            eprintln!("skipped: {e}");
            None
        }
        Err(e) => panic!("{e}"),
    }
}

fn max_diff(a: &[[f32; 3]], b: &[[f32; 3]]) -> f32 {
    a.iter()
        .zip(b)
        .flat_map(|(x, y)| (0..3).map(move |c| (x[c] - y[c]).abs()))
        .fold(0.0f32, f32::max)
}

#[test]
fn gpu_stylization_matches_cpu_across_all_layers_and_postprocess() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();

    // 4x4 bright gradient matcap / highlight image
    let mut img_px = Vec::with_capacity(16);
    for y in 0..4 {
        for x in 0..4 {
            img_px.push([(x + 1) as f32 * 0.2, (y + 1) as f32 * 0.2, 0.5]);
        }
    }
    let tex = s.add_image(Image::new(4, 4, img_px).unwrap());

    // Material 0: ToonRamp + ShadowPalette + RimLight + StylizedSpecular(Ellipse+Ramp) + HybridSurface(gi=0.6) + Outline
    let mat0 = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.8, 0.4, 0.3],
            roughness: 0.4,
            ..Default::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface {
                diffuse: 0.9,
                specular: 1.0,
                gi: 0.6,
                shadow: 0.8,
                outline: 0.7,
                reflection: 0.2,
            }),
            StylizationLayer::ToonRamp(ToonRamp {
                thresholds: vec![0.25, 0.6],
                feather: 0.1,
                palette: vec![[0.15, 0.12, 0.25], [0.55, 0.45, 0.4], [1.0, 0.95, 0.9]],
                light_wrap: 0.1,
            }),
            StylizationLayer::ShadowPalette(ShadowPalette {
                direct: ColorAdjust {
                    hue_shift: -25.0,
                    saturation: 1.2,
                    value: 0.9,
                },
                indirect: ColorAdjust {
                    hue_shift: 15.0,
                    saturation: 0.8,
                    value: 1.1,
                },
            }),
            StylizationLayer::RimLight(RimLight {
                color: [1.0, 0.85, 0.6],
                width: 0.35,
                feather: 0.05,
                follow_light: 0.7,
                strength: 0.8,
            }),
            StylizationLayer::StylizedSpecular(StylizedSpecular {
                shape: HighlightShape::Ellipse {
                    stretch: 2.0,
                    angle: 30.0,
                },
                size: 0.12,
                feather: 0.03,
                color: [1.0, 0.9, 0.7],
                strength: 1.2,
                ramp: Some(ToonRamp {
                    thresholds: vec![0.5],
                    feather: 0.05,
                    palette: vec![[0.0; 3], [1.0; 3]],
                    light_wrap: 0.0,
                }),
            }),
            StylizationLayer::OutlineStyle(OutlineStyle {
                color: [0.05, 0.02, 0.08],
                width: 2.0,
                depth_threshold: 0.05,
                crease_angle: 45.0,
                smoothness: 0.5,
                distance_fade: 3.0,
                width_mask: Some(tex),
                ..Default::default()
            }),
        ],
        ..Default::default()
    });

    // Material 1: MatCap + Image highlight
    let mat1 = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.6, 0.7, 0.8],
            roughness: 0.3,
            ..Default::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface::TOON),
            StylizationLayer::MatCap(MatCap {
                image: tex,
                strength: 0.75,
                albedo: 0.8,
            }),
            StylizationLayer::StylizedSpecular(StylizedSpecular {
                shape: HighlightShape::Image {
                    image: tex,
                    angle: -15.0,
                },
                size: 0.1,
                feather: 0.02,
                color: [1.0; 3],
                strength: 0.9,
                ramp: None,
            }),
        ],
        ..Default::default()
    });

    let quad = |z: f32, half: f32| {
        Mesh::new(
            vec![
                [-half, -half, z],
                [half, -half, z],
                [half, half, z],
                [-half, half, z],
            ],
            Some(vec![[0.0, 0.0, 1.0]; 4]),
            Some(vec![[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]]),
            vec![0, 1, 2, 0, 2, 3],
        )
        .unwrap()
    };
    let m0 = s.add_mesh(quad(0.0, 0.7));
    let m1 = s.add_mesh(quad(-1.5, 3.0));
    s.add_instance(Instance {
        mesh: m0,
        material: mat0,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: m1,
        material: mat1,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_light(Light::Directional {
        direction: [-0.4, -0.5, -0.7],
        color: [1.0, 0.95, 0.9],
        intensity: 3.0,
    });
    s.add_light(Light::Environment { color: [0.2; 3] });
    let mut cam = Camera::default();
    cam.transform[2][3] = 2.5;
    s.set_camera(cam);

    let (w, h) = (64, 48);
    let r = Renderer::new(&ctx, &s).unwrap();
    let mut acc = r.new_accumulation(w, h, true).unwrap();
    r.accumulate(&mut acc, 8).unwrap();

    let grade = ColorGrade {
        exposure: 0.3,
        saturation: 1.15,
        white_balance: [1.05, 1.0, 0.92],
        bloom_intensity: 0.25,
        bloom_threshold: 0.4,
        bloom_radius: 3.0,
        chromatic_aberration: 1.5,
        contrast: 1.2,
        vignette_intensity: 0.45,
        vignette_smoothness: 0.55,
        grain_intensity: 0.05,
        sharpen: 0.35,
    };
    let gpu_grade = PostGrade {
        exposure: grade.exposure,
        saturation: grade.saturation,
        white_balance: grade.white_balance,
        bloom_intensity: grade.bloom_intensity,
        bloom_threshold: grade.bloom_threshold,
        bloom_radius: grade.bloom_radius,
        chromatic_aberration: grade.chromatic_aberration,
        contrast: grade.contrast,
        vignette_intensity: grade.vignette_intensity,
        vignette_smoothness: grade.vignette_smoothness,
        grain_intensity: grade.grain_intensity,
        sharpen: grade.sharpen,
    };

    let (normals, aov) = r.ensure_gbuffer(&mut acc).unwrap();
    let gpu = r.render_stylized(&mut acc, &s, &gpu_grade).unwrap();

    let l = acc.lighting().unwrap();
    let instance_transforms: Vec<_> = s.instances().iter().map(|i| i.transform).collect();
    let mut cpu = stylize_image(
        s.materials(),
        &Frame {
            direct_diffuse: &l.direct_diffuse,
            indirect_diffuse: &l.indirect_diffuse,
            specular: &l.specular,
            transmission: &l.transmission,
            emission: &l.emission,
            light_u: &l.light_u,
            light_response: &l.light_response,
            light_s: &l.light_s,
            light_dir: &l.light_dir,
            light_lit: &l.light_lit,
            normal: &normals,
            albedo: &aov.albedo,
            material_id: &aov.material_id,
            uv: &aov.uv,
            face_sdf: &aov.face_sdf,
            tangent: &aov.tangent,
            object_id: &aov.object_id,
            instance_transforms: &instance_transforms,
            images: s.images(),
            camera: *s.camera(),
            width: w as usize,
        },
    );
    verion_stylization::post_effects(w as usize, &mut cpu, &grade);
    outline(
        s.materials(),
        &PostFrame {
            width: w as usize,
            depth: &aov.depth,
            normal: &normals,
            object_id: &aov.object_id,
            material_id: &aov.material_id,
            coverage: &aov.coverage,
            uv: &aov.uv,
            images: s.images(),
        },
        &mut cpu,
    );
    color_grade(&mut cpu, &grade);
    verion_stylization::vignette_and_grain(w as usize, &mut cpu, &grade, 0);

    let err = max_diff(&gpu, &cpu);
    assert!(err < 1.0e-4, "gpu vs cpu stylize max diff: {err}");
}

#[test]
fn gpu_face_shadow_and_hair_highlight_match_cpu_and_stay_smooth_under_motion() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();

    // 8x4 horizontal SDF texture (0 on left, 1 on right) and 4x4 strand shift noise texture.
    let sdf_px: Vec<[f32; 3]> = (0..4)
        .flat_map(|_| (0..8).map(|x| [x as f32 / 7.0; 3]))
        .collect();
    let sdf_tex = s.add_image(Image::new(8, 4, sdf_px).unwrap());
    let shift_px: Vec<[f32; 3]> = (0..16)
        .map(|i| [0.2 + 0.6 * ((i * 7) % 16) as f32 / 15.0; 3])
        .collect();
    let shift_tex = s.add_image(Image::new(4, 4, shift_px).unwrap());

    // Material 0: FaceShadow with 2D SDF texture
    let mat_face_tex = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.95, 0.82, 0.74],
            roughness: 0.7,
            ..Default::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface::TOON),
            StylizationLayer::FaceShadow(FaceShadow {
                sdf_texture: Some(sdf_tex),
                shadow_color: [0.45, 0.35, 0.42],
                feather: 0.08,
                offset: 0.02,
                strength: 1.0,
                ..Default::default()
            }),
        ],
        ..Default::default()
    });

    // Material 1: FaceShadow with per-vertex SDF attribute
    let mat_face_vtx = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.92, 0.8, 0.72],
            roughness: 0.7,
            ..Default::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface::TOON),
            StylizationLayer::FaceShadow(FaceShadow {
                sdf_texture: None,
                shadow_color: [0.4, 0.32, 0.4],
                feather: 0.06,
                ..Default::default()
            }),
        ],
        ..Default::default()
    });

    // Material 2: HairHighlight with shift texture, angle rotation and secondary lobe
    let mat_hair = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.25, 0.18, 0.35],
            roughness: 0.25,
            ..Default::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface::TOON),
            StylizationLayer::HairHighlight(HairHighlight {
                color: [1.0, 0.92, 0.85],
                strength: 1.4,
                size: 0.08,
                feather: 0.03,
                shift: -0.05,
                shift_texture: Some(shift_tex),
                shift_scale: 0.35,
                angle: 12.0,
                secondary_color: [0.7, 0.55, 0.85],
                secondary_strength: 0.6,
                secondary_shift: 0.2,
            }),
        ],
        ..Default::default()
    });

    let quad = |cx: f32, cy: f32, half: f32, with_sdf: bool| {
        let m = Mesh::new(
            vec![
                [cx - half, cy - half, 0.0],
                [cx + half, cy - half, 0.0],
                [cx + half, cy + half, 0.0],
                [cx - half, cy + half, 0.0],
            ],
            Some(vec![[0.0, 0.0, 1.0]; 4]),
            Some(vec![[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]]),
            vec![0, 1, 2, 0, 2, 3],
        )
        .unwrap();
        if with_sdf {
            m.with_face_sdf(vec![0.1, 0.9, 0.9, 0.1]).unwrap()
        } else {
            m
        }
    };

    let m_tex = s.add_mesh(quad(-0.85, 0.0, 0.38, false));
    let m_vtx = s.add_mesh(quad(0.0, 0.0, 0.38, true));
    let m_hair = s.add_mesh(quad(0.85, 0.0, 0.38, false));

    // Rotate the textured face slightly around Y to exercise instance transform handling.
    let a = 15.0f32.to_radians();
    let (sn, cs) = a.sin_cos();
    let rot_y = [
        [cs, 0.0, sn, 0.0],
        [0.0, 1.0, 0.0, 0.0],
        [-sn, 0.0, cs, 0.0],
    ];
    let inst_tex = s
        .add_instance(Instance {
            mesh: m_tex,
            material: mat_face_tex,
            transform: rot_y,
        })
        .unwrap();
    s.add_instance(Instance {
        mesh: m_vtx,
        material: mat_face_vtx,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: m_hair,
        material: mat_hair,
        transform: IDENTITY,
    })
    .unwrap();
    let light = s.add_light(Light::Directional {
        direction: [-0.5, -0.2, -0.8],
        color: [1.0, 0.98, 0.95],
        intensity: 3.0,
    });
    let mut cam = Camera::default();
    cam.transform[2][3] = 2.6;
    s.set_camera(cam);

    let (w, h) = (64, 32);
    let mut r = Renderer::new(&ctx, &s).unwrap();
    let mut acc = r.new_accumulation(w, h, true).unwrap();
    r.accumulate(&mut acc, 8).unwrap();

    let (normals, aov) = r.ensure_gbuffer(&mut acc).unwrap();
    let gpu = r
        .render_stylized(&mut acc, &s, &PostGrade::default())
        .unwrap();
    let l = acc.lighting().unwrap();
    let instance_transforms: Vec<_> = s.instances().iter().map(|i| i.transform).collect();
    let cpu = stylize_image(
        s.materials(),
        &Frame {
            direct_diffuse: &l.direct_diffuse,
            indirect_diffuse: &l.indirect_diffuse,
            specular: &l.specular,
            transmission: &l.transmission,
            emission: &l.emission,
            light_u: &l.light_u,
            light_response: &l.light_response,
            light_s: &l.light_s,
            light_dir: &l.light_dir,
            light_lit: &l.light_lit,
            normal: &normals,
            albedo: &aov.albedo,
            material_id: &aov.material_id,
            uv: &aov.uv,
            face_sdf: &aov.face_sdf,
            tangent: &aov.tangent,
            object_id: &aov.object_id,
            instance_transforms: &instance_transforms,
            images: s.images(),
            camera: *s.camera(),
            width: w as usize,
        },
    );
    let err = max_diff(&gpu, &cpu);
    assert!(
        err < 1.0e-4,
        "gpu vs cpu face_shadow/hair_highlight max diff: {err}"
    );

    // Physical beauty (`acc.mean()`) is unaffected by FaceShadow / HairHighlight (Reference invariant).
    let phys = acc.mean();
    assert!(
        max_diff(&phys, &gpu) > 0.01,
        "stylized layers should visibly alter beauty"
    );

    // Small light + head motion produces a small, smooth change without NaN or popping.
    let b = 17.0f32.to_radians();
    let (sn2, cs2) = b.sin_cos();
    s.set_instance(
        inst_tex,
        Instance {
            mesh: m_tex,
            material: mat_face_tex,
            transform: [
                [cs2, 0.0, sn2, 0.0],
                [0.0, 1.0, 0.0, 0.0],
                [-sn2, 0.0, cs2, 0.0],
            ],
        },
    )
    .unwrap();
    s.set_light(
        light,
        Light::Directional {
            direction: [-0.47, -0.2, -0.82],
            color: [1.0, 0.98, 0.95],
            intensity: 3.0,
        },
    );
    let changes = s.take_changes();
    r.update(&s, &changes).unwrap();
    let mut acc2 = r.new_accumulation(w, h, true).unwrap();
    r.accumulate(&mut acc2, 8).unwrap();
    let gpu2 = r
        .render_stylized(&mut acc2, &s, &PostGrade::default())
        .unwrap();
    assert!(gpu2.iter().flatten().all(|v| v.is_finite()));
    let frame_rms = (gpu
        .iter()
        .zip(&gpu2)
        .flat_map(|(a, b)| (0..3).map(move |c| (a[c] - b[c]).powi(2)))
        .sum::<f32>()
        / (gpu.len() * 3) as f32)
        .sqrt();
    assert!(
        frame_rms < 0.25,
        "small light/head motion should change smoothly, rms={frame_rms}"
    );
}

#[test]
fn smooth_outline_reduces_temporal_flicker_under_subpixel_camera_motion() {
    let Some(ctx) = context() else { return };
    let run_seq = |smoothness: f32| -> f32 {
        let mut s = Scene::new();
        let mat = s.add_material(Material {
            base: BaseBsdf {
                base_color: [0.85; 3],
                roughness: 0.8,
                ..Default::default()
            },
            stylization: vec![
                StylizationLayer::HybridSurface(HybridSurface::TOON),
                StylizationLayer::OutlineStyle(OutlineStyle {
                    color: [0.0; 3],
                    width: 1.5,
                    depth_threshold: 0.05,
                    crease_angle: 35.0,
                    smoothness,
                    distance_fade: 3.0,
                    width_mask: None,
                    ..Default::default()
                }),
            ],
            ..Default::default()
        });
        // Two angled quads meeting at a 40-degree crease near the crease_angle threshold,
        // plus a background plane to produce both silhouette and crease edges.
        let tilt = 40.0f32.to_radians();
        let (sn, cs) = tilt.sin_cos();
        let mesh = s.add_mesh(
            Mesh::new(
                vec![
                    [-0.6, -0.5, 0.0],
                    [0.0, -0.5, 0.0],
                    [0.0, 0.5, 0.0],
                    [-0.6, 0.5, 0.0],
                    [0.0, -0.5, 0.0],
                    [0.6 * cs, -0.5, -0.6 * sn],
                    [0.6 * cs, 0.5, -0.6 * sn],
                    [0.0, 0.5, 0.0],
                ],
                Some(vec![
                    [0.0, 0.0, 1.0],
                    [0.0, 0.0, 1.0],
                    [0.0, 0.0, 1.0],
                    [0.0, 0.0, 1.0],
                    [sn, 0.0, cs],
                    [sn, 0.0, cs],
                    [sn, 0.0, cs],
                    [sn, 0.0, cs],
                ]),
                None,
                vec![0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7],
            )
            .unwrap(),
        );
        s.add_instance(Instance {
            mesh,
            material: mat,
            transform: IDENTITY,
        })
        .unwrap();
        s.add_light(Light::Environment { color: [0.8; 3] });
        let mut cam = Camera::default();
        cam.transform[2][3] = 2.8;
        s.set_camera(cam);

        let (w, h) = (64, 48);
        let mut r = Renderer::new(&ctx, &s).unwrap();
        let mut prev: Option<Vec<[f32; 3]>> = None;
        let mut sum_sq = 0.0f64;
        let mut count = 0usize;
        for f in 0..5 {
            let mut c = cam;
            // Sub-pixel horizontal + depth camera drift across 5 frames.
            c.transform[0][3] = f as f32 * 0.012;
            c.transform[2][3] = 2.8 + f as f32 * 0.08;
            s.set_camera(c);
            r.set_camera(&c);
            let mut acc = r.new_accumulation(w, h, true).unwrap();
            r.accumulate(&mut acc, 4).unwrap();
            let img = r
                .render_stylized(&mut acc, &s, &PostGrade::default())
                .unwrap();
            if let Some(p) = &prev {
                for (a, b) in p.iter().zip(&img) {
                    for ch in 0..3 {
                        let d = f64::from(a[ch] - b[ch]);
                        sum_sq += d * d;
                        count += 1;
                    }
                }
            }
            prev = Some(img);
        }
        (sum_sq / count as f64).sqrt() as f32
    };

    let binary_rms = run_seq(0.0);
    let smooth_rms = run_seq(0.6);
    assert!(
        smooth_rms < binary_rms,
        "smooth outline should reduce frame-to-frame edge flicker: smooth={smooth_rms} vs binary={binary_rms}"
    );
}

#[test]
fn hatch_and_pencil_lineart_render_on_metal() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    let mat_hatch = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.85, 0.82, 0.78],
            roughness: 0.7,
            ..Default::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface::TOON),
            StylizationLayer::Hatch(verion_scene::HatchLayer {
                style: verion_scene::HatchStyle::CrossHatch,
                projection: verion_scene::HatchProjection::Screen,
                ink_color: [0.02, 0.02, 0.04],
                density: 24.0,
                angle: 45.0,
                thickness: 0.45,
                thresholds: [0.85, 0.55, 0.25],
                strength: 0.9,
                paper_boost: 0.2,
            }),
            StylizationLayer::OutlineStyle(OutlineStyle {
                color: [0.05, 0.02, 0.02],
                width: 2.0,
                material_boundary_weight: 1.0,
                taper: 0.4,
                wobble_amplitude: 0.75,
                wobble_frequency: 0.1,
                grain_strength: 0.2,
                ..Default::default()
            }),
        ],
        ..Default::default()
    });
    let mat_halftone = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.85, 0.85, 0.85],
            roughness: 0.7,
            ..Default::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface::TOON),
            StylizationLayer::Hatch(verion_scene::HatchLayer {
                style: verion_scene::HatchStyle::Halftone,
                projection: verion_scene::HatchProjection::Screen,
                ink_color: [0.03, 0.03, 0.05],
                density: 20.0,
                angle: 30.0,
                thickness: 0.55,
                thresholds: [0.9, 0.5, 0.15],
                strength: 0.95,
                paper_boost: 0.0,
            }),
        ],
        ..Default::default()
    });

    let quad = |x0: f32, x1: f32| {
        Mesh::new(
            vec![
                [x0, -0.5, 0.0],
                [x1, -0.5, 0.0],
                [x1, 0.5, 0.0],
                [x0, 0.5, 0.0],
            ],
            Some(vec![[0.0, 0.0, 1.0]; 4]),
            None,
            vec![0, 1, 2, 0, 2, 3],
        )
        .unwrap()
    };
    let m0 = s.add_mesh(quad(-0.8, 0.0));
    let m1 = s.add_mesh(quad(0.0, 0.8));
    s.add_instance(Instance {
        mesh: m0,
        material: mat_hatch,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: m1,
        material: mat_halftone,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_light(Light::Directional {
        direction: [-0.4, -0.5, -0.75],
        color: [0.9, 0.9, 0.9],
        intensity: 1.4,
    });
    let mut cam = Camera::default();
    cam.transform[2][3] = 2.6;
    s.set_camera(cam);

    let (w, h) = (64usize, 48usize);
    let r = Renderer::new(&ctx, &s).unwrap();
    let frame = r.render(w as u32, h as u32, 4).unwrap();
    // Both CrossHatch (left) and Halftone (right) must introduce tonal ink variation (not flat).
    let mut left_min = f32::INFINITY;
    let mut left_max = 0.0f32;
    let mut right_min = f32::INFINITY;
    let mut right_max = 0.0f32;
    for y in 14..34 {
        for x in 14..28 {
            let l = frame[y * w + x][0];
            left_min = left_min.min(l);
            left_max = left_max.max(l);
        }
        for x in 36..50 {
            let l = frame[y * w + x][0];
            right_min = right_min.min(l);
            right_max = right_max.max(l);
        }
    }
    assert!(
        left_max - left_min > 0.15,
        "CrossHatch should create ink contrast: min={left_min} max={left_max}"
    );
    assert!(
        right_max - right_min > 0.15,
        "Halftone should create dot contrast: min={right_min} max={right_max}"
    );
}
