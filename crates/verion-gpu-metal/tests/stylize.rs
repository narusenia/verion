//! Compares GPU Stylization + PostProcess (`render_stylized`) against the CPU reference
//! (`verion-stylization::stylize_image`, `outline`, `color_grade`).
#![cfg(target_os = "macos")]

use verion_gpu::{Accumulation as _, PostGrade, RayTracingBackend as _};
use verion_gpu_metal::{Error, MetalContext, Renderer};
use verion_scene::{
    BaseBsdf, Camera, ColorAdjust, HighlightShape, HybridSurface, IDENTITY, Image, Instance, Light,
    MatCap, Material, Mesh, OutlineStyle, RimLight, Scene, ShadowPalette, StylizationLayer,
    StylizedSpecular, ToonRamp,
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
            None,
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
    };
    let gpu_grade = PostGrade {
        exposure: grade.exposure,
        saturation: grade.saturation,
        white_balance: grade.white_balance,
        bloom_intensity: grade.bloom_intensity,
        bloom_threshold: grade.bloom_threshold,
        bloom_radius: grade.bloom_radius,
        chromatic_aberration: grade.chromatic_aberration,
    };

    let (normals, aov) = r.ensure_gbuffer(&mut acc).unwrap();
    let gpu = r.render_stylized(&mut acc, &s, &gpu_grade).unwrap();

    let l = acc.lighting().unwrap();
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
        },
        &mut cpu,
    );
    color_grade(&mut cpu, &grade);

    let err = max_diff(&gpu, &cpu);
    assert!(err < 1.0e-4, "gpu vs cpu stylize max diff: {err}");
}
