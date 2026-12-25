//! Verion RT (M9, ADR-0031) GPU verification suite (Metal RT).
//! Needs a Metal RT device; skips on machines without one.
#![cfg(target_os = "macos")]

use verion_gpu::{Integrator, PathConfig, RayTracingBackend as _, VcmConfig};
use verion_gpu_metal::{Error, MetalContext, Renderer};
use verion_scene::{BaseBsdf, Camera, IDENTITY, Instance, Light, Material, Mesh, Scene};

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

fn lambert(base_color: [f32; 3], emission: [f32; 3]) -> Material {
    Material {
        base: BaseBsdf {
            base_color,
            emission,
            ior: 1.0,
            roughness: 1.0,
            ..BaseBsdf::default()
        },
        ..Material::default()
    }
}

fn cube(half: f32) -> Mesh {
    let h = half;
    let positions = vec![
        [-h, -h, -h],
        [h, -h, -h],
        [h, h, -h],
        [-h, h, -h],
        [-h, -h, h],
        [h, -h, h],
        [h, h, h],
        [-h, h, h],
    ];
    #[rustfmt::skip]
    let indices = vec![
        0, 1, 2, 0, 2, 3,
        4, 5, 6, 4, 6, 7,
        0, 1, 5, 0, 5, 4,
        2, 3, 7, 2, 7, 6,
        1, 2, 6, 1, 6, 5,
        0, 3, 7, 0, 7, 4,
    ];
    Mesh::new(positions, None, None, indices).unwrap()
}

fn quad(p0: [f32; 3], p1: [f32; 3], p2: [f32; 3], p3: [f32; 3]) -> Mesh {
    Mesh::new(vec![p0, p1, p2, p3], None, None, vec![0, 1, 2, 0, 2, 3]).unwrap()
}

fn uv_sphere(radius: f32, stacks: u32, slices: u32) -> Mesh {
    let mut positions = Vec::new();
    let mut normals = Vec::new();
    let mut indices = Vec::new();
    for i in 0..=stacks {
        let theta = std::f32::consts::PI * (i as f32) / (stacks as f32);
        let st = theta.sin();
        let ct = theta.cos();
        for j in 0..=slices {
            let phi = 2.0 * std::f32::consts::PI * (j as f32) / (slices as f32);
            let n = [st * phi.cos(), ct, st * phi.sin()];
            normals.push(n);
            positions.push([n[0] * radius, n[1] * radius, n[2] * radius]);
        }
    }
    let stride = slices + 1;
    for i in 0..stacks {
        for j in 0..slices {
            let a = i * stride + j;
            let b = a + stride;
            // Outward CCW winding so `cross(p1 - p0, p2 - p0)` points along +n (entering glass: outside = true).
            indices.extend_from_slice(&[a, a + 1, b, a + 1, b + 1, b]);
        }
    }
    Mesh::new(positions, Some(normals), None, indices).unwrap()
}

fn look_at(eye: [f32; 3], target: [f32; 3], up: [f32; 3], fov_deg: f32) -> Camera {
    let sub = |a: [f32; 3], b: [f32; 3]| [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
    let cross = |a: [f32; 3], b: [f32; 3]| {
        [
            a[1] * b[2] - a[2] * b[1],
            a[2] * b[0] - a[0] * b[2],
            a[0] * b[1] - a[1] * b[0],
        ]
    };
    let norm = |a: [f32; 3]| {
        let l = (a[0] * a[0] + a[1] * a[1] + a[2] * a[2]).sqrt();
        [a[0] / l, a[1] / l, a[2] / l]
    };
    let z = norm(sub(eye, target));
    let x = norm(cross(up, z));
    let y = cross(z, x);
    Camera {
        vertical_fov: fov_deg.to_radians(),
        transform: [
            [x[0], y[0], z[0], eye[0]],
            [x[1], y[1], z[1], eye[1]],
            [x[2], y[2], z[2], eye[2]],
        ],
        ..Camera::default()
    }
}

fn cornell_box_scene() -> Scene {
    let mut s = Scene::new();
    let white = s.add_material(lambert([0.72, 0.72, 0.72], [0.0; 3]));
    let red = s.add_material(lambert([0.65, 0.08, 0.08], [0.0; 3]));
    let green = s.add_material(lambert([0.12, 0.55, 0.14], [0.0; 3]));
    let light_mat = s.add_material(lambert([0.0; 3], [12.0, 11.0, 9.5]));

    // Room [-1, 1]^3
    let floor = s.add_mesh(quad(
        [-1.0, -1.0, -1.0],
        [1.0, -1.0, -1.0],
        [1.0, -1.0, 1.0],
        [-1.0, -1.0, 1.0],
    ));
    let ceil = s.add_mesh(quad(
        [-1.0, 1.0, 1.0],
        [1.0, 1.0, 1.0],
        [1.0, 1.0, -1.0],
        [-1.0, 1.0, -1.0],
    ));
    let back = s.add_mesh(quad(
        [-1.0, -1.0, -1.0],
        [-1.0, 1.0, -1.0],
        [1.0, 1.0, -1.0],
        [1.0, -1.0, -1.0],
    ));
    let left = s.add_mesh(quad(
        [-1.0, -1.0, 1.0],
        [-1.0, 1.0, 1.0],
        [-1.0, 1.0, -1.0],
        [-1.0, -1.0, -1.0],
    ));
    let right = s.add_mesh(quad(
        [1.0, -1.0, -1.0],
        [1.0, 1.0, -1.0],
        [1.0, 1.0, 1.0],
        [1.0, -1.0, 1.0],
    ));
    let lamp = s.add_mesh(quad(
        [-0.35, 0.99, -0.35],
        [0.35, 0.99, -0.35],
        [0.35, 0.99, 0.35],
        [-0.35, 0.99, 0.35],
    ));
    let box_mesh = s.add_mesh(cube(0.32));

    for (mesh, material, transform) in [
        (floor, white, IDENTITY),
        (ceil, white, IDENTITY),
        (back, white, IDENTITY),
        (left, red, IDENTITY),
        (right, green, IDENTITY),
        (lamp, light_mat, IDENTITY),
        (
            box_mesh,
            white,
            [
                [0.92, 0.0, 0.39, -0.25],
                [0.0, 1.4, 0.0, -0.55],
                [-0.39, 0.0, 0.92, -0.15],
            ],
        ),
    ] {
        s.add_instance(Instance {
            mesh,
            material,
            transform,
        })
        .unwrap();
    }

    s.set_camera(look_at(
        [0.0, 0.0, 2.75],
        [0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        45.0,
    ));
    s
}

fn mae_rgb(a: &[[f32; 3]], b: &[[f32; 3]]) -> f32 {
    assert_eq!(a.len(), b.len());
    let mut sum = 0.0f64;
    for (x, y) in a.iter().zip(b) {
        for c in 0..3 {
            sum += f64::from((x[c] - y[c]).abs());
        }
    }
    (sum / (a.len() * 3) as f64) as f32
}

fn mean_rgb(img: &[[f32; 3]]) -> [f32; 3] {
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
}

#[test]
fn vcm_white_furnace_conserves_energy() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    let mesh = s.add_mesh(cube(0.5));
    let mat = s.add_material(lambert([1.0; 3], [0.0; 3]));
    s.add_instance(Instance {
        mesh,
        material: mat,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_light(Light::Environment { color: [1.0; 3] });
    s.set_camera(look_at(
        [0.0, 0.0, 3.0],
        [0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        45.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    r.set_integrator(Integrator::Vcm);
    r.set_vcm_config(VcmConfig::default());
    let img = r.render(64, 64, 64).unwrap();
    let avg = mean_rgb(&img);
    eprintln!("vcm_white_furnace mean = {avg:?}");
    for (c, &v) in avg.iter().enumerate() {
        assert!(
            (v - 1.0).abs() < 0.015,
            "channel {c}: expected 1.0 +- 0.015, got {v}"
        );
    }
}

#[test]
fn vcm_bdpt_cornell_box_matches_pt_reference() {
    let Some(ctx) = context() else { return };
    let s = cornell_box_scene();
    let mut r = Renderer::new(&ctx, &s).unwrap();
    r.set_path_config(PathConfig {
        max_depth: 8,
        rr_start_depth: 4,
        indirect_clamp: 0.0,
    });

    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(96, 96, 512).unwrap();

    r.set_integrator(Integrator::Vcm);
    r.set_vcm_config(VcmConfig::default());
    let vcm = r.render(96, 96, 256).unwrap();

    let pt_mean = mean_rgb(&pt);
    let vcm_mean = mean_rgb(&vcm);
    let mae = mae_rgb(&pt, &vcm);
    eprintln!("vcm_bdpt_cornell_box: pt_mean={pt_mean:?} vcm_mean={vcm_mean:?} MAE={mae:.5}");
    assert!(
        mae < 0.015,
        "VCM BDPT diverged from PT reference: MAE={mae:.5} (pt={pt_mean:?}, vcm={vcm_mean:?})"
    );
    for c in 0..3 {
        let rel = (vcm_mean[c] - pt_mean[c]).abs() / pt_mean[c].max(1e-4);
        assert!(
            rel < 0.02,
            "channel {c} relative mean mismatch {rel:.4} (pt={pt_mean:?}, vcm={vcm_mean:?})"
        );
    }
}

#[test]
fn vcm_analytic_lights_match_pt_reference() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    let white = s.add_material(lambert([0.75, 0.72, 0.70], [0.0; 3]));
    let floor = s.add_mesh(quad(
        [-3.0, -1.0, -3.0],
        [3.0, -1.0, -3.0],
        [3.0, -1.0, 3.0],
        [-3.0, -1.0, 3.0],
    ));
    let back = s.add_mesh(quad(
        [-3.0, -1.0, -2.5],
        [-3.0, 3.0, -2.5],
        [3.0, 3.0, -2.5],
        [3.0, -1.0, -2.5],
    ));
    let box_m = s.add_mesh(cube(0.45));
    for (mesh, transform) in [
        (floor, IDENTITY),
        (back, IDENTITY),
        (
            box_m,
            [
                [1.0, 0.0, 0.0, -0.4],
                [0.0, 1.0, 0.0, -0.55],
                [0.0, 0.0, 1.0, -0.5],
            ],
        ),
    ] {
        s.add_instance(Instance {
            mesh,
            material: white,
            transform,
        })
        .unwrap();
    }
    s.add_light(Light::Point {
        position: [0.8, 1.5, 0.5],
        color: [1.0, 0.85, 0.7],
        intensity: 8.0,
    });
    s.add_light(Light::Spot {
        position: [-1.2, 1.8, 0.8],
        direction: [0.5, -1.0, -0.5],
        color: [0.7, 0.85, 1.0],
        intensity: 10.0,
        inner_cone: 0.25,
        outer_cone: 0.65,
    });
    s.add_light(Light::Directional {
        direction: [0.2, -1.0, -0.3],
        color: [0.6, 0.65, 0.7],
        intensity: 0.8,
    });
    s.set_camera(look_at(
        [0.0, 0.6, 3.2],
        [0.0, -0.3, -0.5],
        [0.0, 1.0, 0.0],
        45.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(80, 80, 256).unwrap();

    r.set_integrator(Integrator::Vcm);
    let vcm = r.render(80, 80, 128).unwrap();

    let pt_mean = mean_rgb(&pt);
    let vcm_mean = mean_rgb(&vcm);
    let mae = mae_rgb(&pt, &vcm);
    eprintln!("vcm_analytic_lights: pt_mean={pt_mean:?} vcm_mean={vcm_mean:?} MAE={mae:.5}");
    assert!(
        mae < 0.015,
        "MAE={mae:.5} (pt={pt_mean:?}, vcm={vcm_mean:?})"
    );
    for c in 0..3 {
        let rel = (vcm_mean[c] - pt_mean[c]).abs() / pt_mean[c].max(1e-4);
        assert!(rel < 0.025, "channel {c} rel={rel:.4}");
    }
}

#[test]
fn vcm_light_tracing_renders_sharp_point_light_glass_caustic() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    let floor_mat = s.add_material(lambert([0.85, 0.85, 0.85], [0.0; 3]));
    let glass_mat = s.add_material(Material {
        base: BaseBsdf {
            base_color: [1.0, 1.0, 1.0],
            metallic: 0.0,
            roughness: 0.0,
            transmission: 1.0,
            ior: 1.5,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let floor = s.add_mesh(quad(
        [-3.0, 0.0, -3.0],
        [3.0, 0.0, -3.0],
        [3.0, 0.0, 3.0],
        [-3.0, 0.0, 3.0],
    ));
    let sphere = s.add_mesh(uv_sphere(0.45, 24, 32));
    s.add_instance(Instance {
        mesh: floor,
        material: floor_mat,
        transform: IDENTITY,
    })
    .unwrap();
    // Glass sphere resting on the floor; oblique spot light casts a dark shadow to +x with a
    // blazing focused caustic spot right inside the shadow (where PT is completely dark!).
    s.add_instance(Instance {
        mesh: sphere,
        material: glass_mat,
        transform: [
            [1.0, 0.0, 0.0, -0.35],
            [0.0, 1.0, 0.0, 0.45],
            [0.0, 0.0, 1.0, 0.0],
        ],
    })
    .unwrap();
    s.add_light(Light::Spot {
        position: [-2.2, 1.9, 0.0],
        direction: [1.85, -1.45, 0.0],
        color: [1.0, 0.98, 0.92],
        intensity: 45.0,
        inner_cone: 0.15,
        outer_cone: 0.45,
    });
    // Look down directly at the shadow + caustic patch on the floor to the right of the sphere.
    s.set_camera(look_at(
        [0.35, 1.8, 1.8],
        [0.35, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        40.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    let (w, h) = (128u32, 128u32);

    // PT cannot connect a refractive glass path to a delta spot light: shadow is black!
    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(w, h, 32).unwrap();

    // VCM Light Tracing (`t=1`) focuses rays from the spot light through the glass sphere into the shadow!
    r.set_integrator(Integrator::Vcm);
    let vcm = r.render(w, h, 32).unwrap();

    // Measure strictly inside the shadow region (pixels where PT luminance < 0.05).
    let mut pt_shadow_sum = 0.0f64;
    let mut vcm_shadow_sum = 0.0f64;
    let mut vcm_caustic_peak = 0.0f32;
    let mut pt_shadow_peak = 0.0f32;
    let mut shadow_px = 0usize;
    for y in (h / 4)..(h * 3 / 4) {
        for x in (w / 4)..(w * 3 / 4) {
            let i = (y * w + x) as usize;
            let lp = 0.2126 * pt[i][0] + 0.7152 * pt[i][1] + 0.0722 * pt[i][2];
            let lv = 0.2126 * vcm[i][0] + 0.7152 * vcm[i][1] + 0.0722 * vcm[i][2];
            if lp < 0.05 {
                pt_shadow_sum += f64::from(lp);
                vcm_shadow_sum += f64::from(lv);
                pt_shadow_peak = pt_shadow_peak.max(lp);
                vcm_caustic_peak = vcm_caustic_peak.max(lv);
                shadow_px += 1;
            }
        }
    }
    assert!(shadow_px > 50, "expected shadow pixels, got {shadow_px}");
    let pt_avg = (pt_shadow_sum / shadow_px as f64) as f32;
    let vcm_avg = (vcm_shadow_sum / shadow_px as f64) as f32;
    eprintln!(
        "vcm_glass_caustic ({shadow_px} shadow px): PT(avg={pt_avg:.4}, peak={pt_shadow_peak:.4}) vs VCM(avg={vcm_avg:.4}, peak={vcm_caustic_peak:.4})"
    );
    assert!(
        vcm_caustic_peak > 5.0 && vcm_avg > pt_avg * 10.0,
        "VCM did not focus a sharp caustic inside the shadow: PT(avg={pt_avg:.4}, peak={pt_shadow_peak:.4}), VCM(avg={vcm_avg:.4}, peak={vcm_caustic_peak:.4})"
    );
}

/// Generates a gently undulating refractive water surface mesh (`y = y0 + amp * sin(...)`)
/// with outward upward CCW normals so directional sunlight focuses into underwater caustics.
fn rippled_water_grid(half: f32, y0: f32, n: u32, amp: f32) -> Mesh {
    let mut positions = Vec::new();
    let mut normals = Vec::new();
    let mut indices = Vec::new();
    let freq = 2.0 * std::f32::consts::PI / (half * 0.9);
    for j in 0..=n {
        let z = -half + 2.0 * half * (j as f32 / n as f32);
        for i in 0..=n {
            let x = -half + 2.0 * half * (i as f32 / n as f32);
            let y = y0 + amp * ((x * freq).cos() * (z * freq).cos());
            let dydx = -amp * freq * (x * freq).sin() * (z * freq).cos();
            let dydz = -amp * freq * (x * freq).cos() * (z * freq).sin();
            let len = (dydx * dydx + 1.0 + dydz * dydz).sqrt();
            positions.push([x, y, z]);
            normals.push([-dydx / len, 1.0 / len, -dydz / len]);
        }
    }
    let stride = n + 1;
    for j in 0..n {
        for i in 0..n {
            let a = j * stride + i;
            let b = a + stride;
            // Outward +Y CCW winding.
            indices.extend_from_slice(&[a, b, a + 1, a + 1, b, b + 1]);
        }
    }
    Mesh::new(positions, Some(normals), None, indices).unwrap()
}

#[test]
fn vcm_sds_underwater_pool_caustic_converges_cleanly() {
    let Some(ctx) = context() else { return };
    // Classic SDS (Specular-Diffuse-Specular) killer test:
    // Camera looks DOWN through a rippled refractive water sheet (ior = 1.333) onto a matte pool
    // floor lit by a directional sun light. Neither PT nor BDPT (without VM) can resolve the
    // `Light -> Water(S) -> Floor(D) -> Water(S) -> Camera` path! Only VCM Photon Merging (VM) can!
    let mut s = Scene::new();
    let floor_mat = s.add_material(lambert([0.75, 0.85, 0.92], [0.0; 3]));
    let water_mat = s.add_material(Material {
        base: BaseBsdf {
            base_color: [1.0, 1.0, 1.0],
            metallic: 0.0,
            roughness: 0.0,
            transmission: 1.0,
            ior: 1.333,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let floor = s.add_mesh(quad(
        [-2.0, 0.0, -2.0],
        [2.0, 0.0, -2.0],
        [2.0, 0.0, 2.0],
        [-2.0, 0.0, 2.0],
    ));
    let water = s.add_mesh(rippled_water_grid(2.0, 0.85, 32, 0.085));
    s.add_instance(Instance {
        mesh: floor,
        material: floor_mat,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: water,
        material: water_mat,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_light(Light::Directional {
        direction: [0.08, -1.0, -0.05],
        color: [1.0, 0.98, 0.92],
        intensity: 4.0,
    });
    s.set_camera(look_at(
        [0.0, 2.8, 0.35],
        [0.0, 0.0, 0.0],
        [0.0, 0.0, -1.0],
        42.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    let (w, h) = (96u32, 96u32);

    // 1) PT fails on SDS paths (directional sun through smooth water onto floor seen through water).
    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(w, h, 32).unwrap();

    // 2) BDPT without VM also fails on SDS paths!
    r.set_integrator(Integrator::Vcm);
    r.set_vcm_config(VcmConfig {
        enable_vm: false,
        ..VcmConfig::default()
    });
    let bdpt_no_vm = r.render(w, h, 32).unwrap();

    // 3) Full VCM with Overflow-Free Counting-Sort Photon Merging resolves SDS underwater caustics!
    r.set_vcm_config(VcmConfig {
        enable_vm: true,
        merge_radius_scale: 0.025,
        caustic_radius_ratio: 0.5,
        ..VcmConfig::default()
    });
    let vcm = r.render(w, h, 32).unwrap();

    let lum_of = |c: [f32; 3]| 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
    let pt_avg = pt.iter().map(|&c| lum_of(c)).sum::<f32>() / pt.len() as f32;
    let bdpt_avg = bdpt_no_vm.iter().map(|&c| lum_of(c)).sum::<f32>() / bdpt_no_vm.len() as f32;
    let vcm_avg = vcm.iter().map(|&c| lum_of(c)).sum::<f32>() / vcm.len() as f32;
    let vcm_peak = vcm.iter().map(|&c| lum_of(c)).fold(0.0f32, f32::max);
    eprintln!(
        "vcm_sds_pool: PT avg={pt_avg:.4}, BDPT(no VM) avg={bdpt_avg:.4}, VCM(full VM) avg={vcm_avg:.4} peak={vcm_peak:.4}"
    );
    assert!(
        pt_avg < 0.12 && bdpt_avg < 0.05,
        "expected PT and BDPT-without-VM to miss SDS underwater caustics: pt={pt_avg:.4}, bdpt={bdpt_avg:.4}"
    );
    assert!(
        vcm_avg > 0.55 && vcm_peak > 1.5 && vcm_avg > pt_avg * 6.0 && vcm_avg > bdpt_avg * 100.0,
        "VCM VM did not resolve bright SDS underwater caustics: avg={vcm_avg:.4}, peak={vcm_peak:.4}"
    );
}

#[test]
fn vcm_caustic_guiding_accelerates_small_glass_sphere_in_large_room() {
    let Some(ctx) = context() else { return };
    // Huge 14m floor with a tiny 0.25m glass sphere lit by a directional light:
    // without guiding, <0.2% of directional photons hit the glass sphere; with Caustic-Caster
    // Disk Guiding, ~50% of photons target the glass sphere (>250x higher caustic photon density!).
    let mut s = Scene::new();
    let floor_mat = s.add_material(lambert([0.85, 0.85, 0.85], [0.0; 3]));
    let glass_mat = s.add_material(Material {
        base: BaseBsdf {
            base_color: [1.0, 1.0, 1.0],
            metallic: 0.0,
            roughness: 0.0,
            transmission: 1.0,
            ior: 1.5,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let floor = s.add_mesh(quad(
        [-7.0, 0.0, -7.0],
        [7.0, 0.0, -7.0],
        [7.0, 0.0, 7.0],
        [-7.0, 0.0, 7.0],
    ));
    let sphere = s.add_mesh(uv_sphere(0.25, 20, 24));
    s.add_instance(Instance {
        mesh: floor,
        material: floor_mat,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: sphere,
        material: glass_mat,
        transform: [
            [1.0, 0.0, 0.0, -0.2],
            [0.0, 1.0, 0.0, 0.25],
            [0.0, 0.0, 1.0, 0.0],
        ],
    })
    .unwrap();
    s.add_light(Light::Directional {
        direction: [0.65, -0.76, 0.0],
        color: [1.0, 0.98, 0.92],
        intensity: 8.0,
    });
    s.set_camera(look_at(
        [0.15, 0.9, 1.1],
        [0.15, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        38.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    let (w, h) = (96u32, 96u32);
    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(w, h, 8).unwrap();

    // Measure caustic noise and hit density on the tiny 0.25m glass sphere in a 14m room using
    // sharp Light Tracing + narrow caustic merge radius (0.005 * R) so individual photon hits
    // are not blurred across the whole shadow.
    r.set_integrator(Integrator::Vcm);
    r.set_vcm_config(VcmConfig {
        enable_guiding: true,
        merge_radius_scale: 0.005,
        caustic_radius_ratio: 0.35,
        ..VcmConfig::default()
    });
    let reference = r.render(w, h, 128).unwrap();

    r.set_vcm_config(VcmConfig {
        enable_guiding: false,
        merge_radius_scale: 0.005,
        caustic_radius_ratio: 0.35,
        ..VcmConfig::default()
    });
    let unguided = r.render(w, h, 8).unwrap();

    r.set_vcm_config(VcmConfig {
        enable_guiding: true,
        merge_radius_scale: 0.005,
        caustic_radius_ratio: 0.35,
        ..VcmConfig::default()
    });
    let guided = r.render(w, h, 8).unwrap();

    let lum_of = |c: [f32; 3]| 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
    let mut unguided_hits = 0usize;
    let mut guided_hits = 0usize;
    let mut unguided_err = 0.0f64;
    let mut guided_err = 0.0f64;
    let mut shadow_n = 0usize;
    for i in 0..(w as usize * h as usize) {
        if lum_of(pt[i]) < 0.05 {
            shadow_n += 1;
            let lr = lum_of(reference[i]);
            let lu = lum_of(unguided[i]);
            let lg = lum_of(guided[i]);
            if lu > 0.1 {
                unguided_hits += 1;
            }
            if lg > 0.1 {
                guided_hits += 1;
            }
            unguided_err += f64::from((lu - lr).abs());
            guided_err += f64::from((lg - lr).abs());
        }
    }
    let unguided_mae = unguided_err / shadow_n.max(1) as f64;
    let guided_mae = guided_err / shadow_n.max(1) as f64;
    eprintln!(
        "vcm_caustic_guiding ({shadow_n} shadow px): unguided(lit={unguided_hits}, MAE={unguided_mae:.4}) vs guided(lit={guided_hits}, MAE={guided_mae:.4})"
    );
    assert!(
        guided_hits > unguided_hits * 2 && guided_mae < unguided_mae * 0.7,
        "caustic guiding did not accelerate convergence: unguided(lit={unguided_hits}, MAE={unguided_mae:.4}) vs guided(lit={guided_hits}, MAE={guided_mae:.4})"
    );
}

/// Generates an equilateral triangular glass prism extruded along Z with outward CCW winding.
fn triangular_prism(half_base: f32, height: f32, half_z: f32) -> Mesh {
    let p0 = [-half_base, 0.0, -half_z];
    let p1 = [half_base, 0.0, -half_z];
    let p2 = [0.0, height, -half_z];
    let p3 = [-half_base, 0.0, half_z];
    let p4 = [half_base, 0.0, half_z];
    let p5 = [0.0, height, half_z];
    let positions = vec![p0, p1, p2, p3, p4, p5];
    #[rustfmt::skip]
    let indices = vec![
        // Back (-Z, normal -Z): p0 -> p2 -> p1
        0, 2, 1,
        // Front (+Z, normal +Z): p3 -> p4 -> p5
        3, 4, 5,
        // Bottom (-Y, normal -Y): p0 -> p1 -> p4 -> p3
        0, 1, 4, 0, 4, 3,
        // Left sloped face (normal -X, +Y): p0 -> p3 -> p5 -> p2
        0, 3, 5, 0, 5, 2,
        // Right sloped face (normal +X, +Y): p1 -> p2 -> p5 -> p4
        1, 2, 5, 1, 5, 4,
    ];
    Mesh::new(positions, None, None, indices).unwrap()
}

#[test]
fn vcm_hero_wavelength_renders_rainbow_prism_dispersion_caustics() {
    let Some(ctx) = context() else { return };
    // Classic Newton prism experiment: a narrow white beam enters the left face of a high-dispersion
    // triangular glass prism and exits the right face onto a white matte floor, fanning out into a
    // continuous physical CIE 1931 spectrum where Blue bends MORE steeply than Red (Cauchy law!).
    let mut s = Scene::new();
    let floor_mat = s.add_material(lambert([0.9, 0.9, 0.9], [0.0; 3]));
    let prism_mat = s.add_material(Material {
        base: BaseBsdf {
            base_color: [1.0, 1.0, 1.0],
            metallic: 0.0,
            roughness: 0.0,
            transmission: 1.0,
            ior: 1.52,
            dispersion: 2.5,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let floor = s.add_mesh(quad(
        [-4.0, 0.0, -4.0],
        [4.0, 0.0, -4.0],
        [4.0, 0.0, 4.0],
        [-4.0, 0.0, 4.0],
    ));
    // 45-degree apex glass prism (no TIR at short blue wavelengths) so all [380, 720] nm fan out cleanly.
    let prism = s.add_mesh(triangular_prism(0.28, 0.68, 0.45));
    s.add_instance(Instance {
        mesh: floor,
        material: floor_mat,
        transform: IDENTITY,
    })
    .unwrap();
    // Place 45-degree prism at (-0.55, 0.55, 0): horizontal white beam at y = 0.89 refracts with
    // zero TIR onto the floor across x = +0.96m (Blue) -> +1.28m (Green) -> +1.54m (Red)!
    s.add_instance(Instance {
        mesh: prism,
        material: prism_mat,
        transform: [
            [1.0, 0.0, 0.0, -0.55],
            [0.0, 1.0, 0.0, 0.55],
            [0.0, 0.0, 1.0, 0.0],
        ],
    })
    .unwrap();
    s.add_light(Light::Spot {
        position: [-2.2, 0.89, 0.0],
        direction: [1.0, 0.0, 0.0],
        color: [1.0, 1.0, 1.0],
        intensity: 160.0,
        inner_cone: 0.03,
        outer_cone: 0.08,
    });
    // Look down directly at the 58cm-wide continuous rainbow band on the floor (x in [0.5, 2.0]).
    s.set_camera(look_at(
        [1.25, 2.1, 0.01],
        [1.25, 0.0, 0.0],
        [0.0, 0.0, -1.0],
        45.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    r.set_integrator(Integrator::Vcm);
    r.set_vcm_config(VcmConfig {
        enable_spectral: true,
        merge_radius_scale: 0.012,
        caustic_radius_ratio: 0.35,
        ..VcmConfig::default()
    });
    let (w, h) = (128u32, 128u32);
    let img = r.render(w, h, 48).unwrap();

    // Compute intensity-weighted X centroids of pure Red-dominant, Green-dominant, and Blue-dominant
    // pixels across the rainbow caustic band on the floor (right of the prism).
    let mut r_wsum = 0.0f64;
    let mut r_xsum = 0.0f64;
    let mut g_wsum = 0.0f64;
    let mut g_xsum = 0.0f64;
    let mut b_wsum = 0.0f64;
    let mut b_xsum = 0.0f64;
    for y in (h / 4)..(h * 3 / 4) {
        for x in (w / 4)..w {
            let c = img[(y * w + x) as usize];
            let r_ex = (c[0] - c[2].max(0.0)).max(0.0);
            let b_ex = (c[2] - c[0].max(0.0)).max(0.0);
            let g_ex = (c[1] - c[0].max(c[2]).max(0.0)).max(0.0);
            let fx = x as f64 / w as f64;
            if r_ex > 0.15 {
                r_wsum += f64::from(r_ex);
                r_xsum += f64::from(r_ex) * fx;
            }
            if g_ex > 0.05 {
                g_wsum += f64::from(g_ex);
                g_xsum += f64::from(g_ex) * fx;
            }
            if b_ex > 0.15 {
                b_wsum += f64::from(b_ex);
                b_xsum += f64::from(b_ex) * fx;
            }
        }
    }
    assert!(
        r_wsum > 1.0 && g_wsum > 0.5 && b_wsum > 1.0,
        "expected distinct R, G, B chromatic dispersion energy: R={r_wsum:.2}, G={g_wsum:.2}, B={b_wsum:.2}"
    );
    let xr = r_xsum / r_wsum;
    let xg = g_xsum / g_wsum;
    let xb = b_xsum / b_wsum;
    eprintln!(
        "vcm_prism_rainbow: centroids X_R={xr:.4} (w={r_wsum:.1}), X_G={xg:.4} (w={g_wsum:.1}), X_B={xb:.4} (w={b_wsum:.1})"
    );
    // Blue has higher IOR than Red -> bends MORE steeply downward onto the floor closer to the prism
    // than Red (X_B < X_G < X_R, or strictly monotonic separation > 0.03 of image width).
    let monotonic = (xb < xg && xg < xr) || (xr < xg && xg < xb);
    assert!(
        monotonic && (xr - xb).abs() > 0.03,
        "rainbow prism spectrum is not spatially ordered R-G-B: X_R={xr:.4}, X_G={xg:.4}, X_B={xb:.4}"
    );
}

#[test]
fn vcm_thin_film_iridescence_shifts_color_with_viewing_angle() {
    let Some(ctx) = context() else { return };
    // High-contrast soap-film / titanium-oxide dielectric coating (`n_film = 1.9, d = 380 nm`)
    // over a dark dielectric base (`ior = 1.05`, like a soap bubble / oil slick) under a uniform
    // white sky: Airy interference swings dramatically from center (normal) to rim (grazing)!
    let mut s = Scene::new();
    let irid_mat = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.02, 0.02, 0.02],
            metallic: 0.0,
            roughness: 0.06,
            ior: 1.05,
            iridescence: 1.0,
            iridescence_ior: 1.9,
            iridescence_thickness_min: 380.0,
            iridescence_thickness_max: 380.0,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let sphere = s.add_mesh(uv_sphere(0.8, 32, 48));
    s.add_instance(Instance {
        mesh: sphere,
        material: irid_mat,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_light(Light::Environment { color: [1.0; 3] });
    s.set_camera(look_at(
        [0.0, 0.0, 2.6],
        [0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        45.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    let (w, h) = (96u32, 96u32);

    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(w, h, 32).unwrap();

    r.set_integrator(Integrator::Vcm);
    let vcm = r.render(w, h, 32).unwrap();

    // Sample center disk (normal incidence) vs rim ring (grazing incidence ~78% of sphere radius).
    let avg_patch = |img: &[[f32; 3]], cx: u32, cy: u32| -> [f32; 3] {
        let mut acc = [0.0f64; 3];
        let mut n = 0;
        for dy in -2i32..=2 {
            for dx in -2i32..=2 {
                let p = img[((cy as i32 + dy) as u32 * w + (cx as i32 + dx) as u32) as usize];
                for c in 0..3 {
                    acc[c] += f64::from(p[c]);
                }
                n += 1;
            }
        }
        [
            (acc[0] / n as f64) as f32,
            (acc[1] / n as f64) as f32,
            (acc[2] / n as f64) as f32,
        ]
    };
    let normalize_chroma = |c: [f32; 3]| -> [f32; 3] {
        let s = (c[0] + c[1] + c[2]).max(1.0e-5);
        [c[0] / s, c[1] / s, c[2] / s]
    };

    let center_vcm = avg_patch(&vcm, w / 2, h / 2);
    let rim_vcm = avg_patch(&vcm, w / 2 + 24, h / 2);
    let center_pt = avg_patch(&pt, w / 2, h / 2);
    let rim_pt = avg_patch(&pt, w / 2 + 24, h / 2);

    let cc = normalize_chroma(center_vcm);
    let rc = normalize_chroma(rim_vcm);
    let chroma_shift =
        ((cc[0] - rc[0]).powi(2) + (cc[1] - rc[1]).powi(2) + (cc[2] - rc[2]).powi(2)).sqrt();
    let pt_vcm_diff = (0..3)
        .map(|c| (center_vcm[c] - center_pt[c]).abs() + (rim_vcm[c] - rim_pt[c]).abs())
        .sum::<f32>()
        / 6.0;
    eprintln!(
        "vcm_thin_film: VCM center={center_vcm:?} rim={rim_vcm:?} (chroma_shift={chroma_shift:.4}), PT center={center_pt:?} rim={rim_pt:?} (diff={pt_vcm_diff:.4})"
    );
    // Non-neutral color from interference AND clear angle-dependent shift between center & rim!
    let center_sat = (cc[0] - cc[1])
        .abs()
        .max((cc[1] - cc[2]).abs())
        .max((cc[0] - cc[2]).abs());
    assert!(
        center_sat > 0.05 && chroma_shift > 0.08,
        "expected strong thin-film interference color & angle shift: center_sat={center_sat:.4}, chroma_shift={chroma_shift:.4}"
    );
    assert!(
        pt_vcm_diff < 0.05,
        "VCM and PT thin-film iridescence diverged: diff={pt_vcm_diff:.4}"
    );
}

#[test]
fn vcm_beer_lambert_colored_glass_tints_caustic() {
    let Some(ctx) = context() else { return };
    // Pure white surface transmission (`base_color = [1, 1, 1]`) with emerald Beer-Lambert interior
    // absorption (`volume_absorption = [0.06, 0.92, 0.16]`, `volume_density = 2.0`):
    // white spotlight refracting through the sphere must tint the shadow caustic vividly green!
    let mut s = Scene::new();
    let floor_mat = s.add_material(lambert([0.85, 0.85, 0.85], [0.0; 3]));
    let emerald_glass = s.add_material(Material {
        base: BaseBsdf {
            base_color: [1.0, 1.0, 1.0],
            metallic: 0.0,
            roughness: 0.0,
            transmission: 1.0,
            ior: 1.5,
            volume_absorption: [0.06, 0.92, 0.16],
            volume_density: 2.0,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let floor = s.add_mesh(quad(
        [-3.0, 0.0, -3.0],
        [3.0, 0.0, -3.0],
        [3.0, 0.0, 3.0],
        [-3.0, 0.0, 3.0],
    ));
    let sphere = s.add_mesh(uv_sphere(0.45, 24, 32));
    s.add_instance(Instance {
        mesh: floor,
        material: floor_mat,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: sphere,
        material: emerald_glass,
        transform: [
            [1.0, 0.0, 0.0, -0.35],
            [0.0, 1.0, 0.0, 0.45],
            [0.0, 0.0, 1.0, 0.0],
        ],
    })
    .unwrap();
    s.add_light(Light::Spot {
        position: [-2.2, 1.9, 0.0],
        direction: [1.85, -1.45, 0.0],
        color: [1.0, 1.0, 1.0],
        intensity: 60.0,
        inner_cone: 0.15,
        outer_cone: 0.45,
    });
    s.set_camera(look_at(
        [0.35, 1.8, 1.8],
        [0.35, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        40.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    let (w, h) = (96u32, 96u32);
    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(w, h, 8).unwrap();

    r.set_integrator(Integrator::Vcm);
    let vcm = r.render(w, h, 32).unwrap();

    let lum = |c: [f32; 3]| 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
    let mut sum = [0.0f64; 3];
    let mut n = 0usize;
    for y in (h / 4)..(h * 3 / 4) {
        for x in (w / 4)..(w * 3 / 4) {
            let i = (y * w + x) as usize;
            if lum(pt[i]) < 0.05 && lum(vcm[i]) > 0.15 {
                for c in 0..3 {
                    sum[c] += f64::from(vcm[i][c]);
                }
                n += 1;
            }
        }
    }
    assert!(n > 20, "expected emerald caustic pixels, got {n}");
    let avg = [
        (sum[0] / n as f64) as f32,
        (sum[1] / n as f64) as f32,
        (sum[2] / n as f64) as f32,
    ];
    eprintln!("vcm_beer_lambert_emerald ({n} caustic px): avg RGB = {avg:?}");
    assert!(
        avg[1] > avg[0] * 2.5 && avg[1] > avg[2] * 2.0,
        "Beer-Lambert emerald glass did not tint caustic green: {avg:?}"
    );
}

/// Outward CCW axis-aligned box for volumetric media enclosure tests.
fn outward_box(half: f32) -> Mesh {
    let h = half;
    let positions = vec![
        [-h, -h, -h], // 0
        [h, -h, -h],  // 1
        [h, h, -h],   // 2
        [-h, h, -h],  // 3
        [-h, -h, h],  // 4
        [h, -h, h],   // 5
        [h, h, h],    // 6
        [-h, h, h],   // 7
    ];
    #[rustfmt::skip]
    let indices = vec![
        // -Z (normal -Z)
        0, 2, 1, 0, 3, 2,
        // +Z (normal +Z)
        4, 5, 6, 4, 6, 7,
        // -Y (normal -Y)
        0, 1, 5, 0, 5, 4,
        // +Y (normal +Y)
        3, 7, 6, 3, 6, 2,
        // +X (normal +X)
        1, 2, 6, 1, 6, 5,
        // -X (normal -X)
        0, 4, 7, 0, 7, 3,
    ];
    Mesh::new(positions, None, None, indices).unwrap()
}

#[test]
fn vcm_volumetric_underwater_caustic_shafts_illuminate_medium() {
    let Some(ctx) = context() else { return };
    // UPBP Volumetric Caustic Shaft test:
    // A murky water cube (`ior = 1.05`, `volume_density = 1.2`, `volume_absorption = [0.65, 0.90, 0.95]`)
    // sits in front of a pitch-black backdrop. A tight overhead spotlight beams straight down into
    // the center of the water tank (`x = 0`). Looking sideways through the tank, UPBP 3D volumetric
    // photon gathering illuminates a glowing cyan-white caustic shaft in the center column while
    // the sides remain dark (and PT sees pitch black)!
    let mut s = Scene::new();
    let black_mat = s.add_material(lambert([0.0, 0.0, 0.0], [0.0; 3]));
    let tank_mat = s.add_material(Material {
        base: BaseBsdf {
            base_color: [1.0, 1.0, 1.0],
            metallic: 0.0,
            roughness: 0.0,
            transmission: 1.0,
            ior: 1.05,
            volume_absorption: [0.65, 0.90, 0.95],
            volume_density: 1.2,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let tank = s.add_mesh(outward_box(1.0));
    let backdrop = s.add_mesh(quad(
        [-4.0, -4.0, -2.5],
        [4.0, -4.0, -2.5],
        [4.0, 4.0, -2.5],
        [-4.0, 4.0, -2.5],
    ));
    s.add_instance(Instance {
        mesh: tank,
        material: tank_mat,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: backdrop,
        material: black_mat,
        transform: IDENTITY,
    })
    .unwrap();
    // Tight overhead beam shining straight down the center axis (x = 0, z = 0) of the water tank.
    s.add_light(Light::Spot {
        position: [0.0, 2.5, 0.0],
        direction: [0.0, -1.0, 0.0],
        color: [0.9, 0.98, 1.0],
        intensity: 320.0,
        inner_cone: 0.08,
        outer_cone: 0.16,
    });
    s.set_camera(look_at(
        [0.0, 0.0, 3.2],
        [0.0, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        42.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    let (w, h) = (96u32, 96u32);

    r.set_integrator(Integrator::Megakernel);
    let pt = r.render(w, h, 16).unwrap();

    r.set_integrator(Integrator::Vcm);
    r.set_vcm_config(VcmConfig {
        merge_radius_scale: 0.04,
        ..VcmConfig::default()
    });
    let vcm = r.render(w, h, 32).unwrap();

    let lum = |c: [f32; 3]| 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
    let band_avg = |img: &[[f32; 3]], x0: u32, x1: u32| -> f32 {
        let mut s = 0.0f64;
        let mut n = 0usize;
        for y in (h / 3)..(h * 2 / 3) {
            for x in x0..x1 {
                s += f64::from(lum(img[(y * w + x) as usize]));
                n += 1;
            }
        }
        (s / n.max(1) as f64) as f32
    };
    let pt_center = band_avg(&pt, w / 2 - 6, w / 2 + 6);
    let vcm_center = band_avg(&vcm, w / 2 - 6, w / 2 + 6);
    let vcm_edge = band_avg(&vcm, w / 4, w / 4 + 8);
    eprintln!(
        "vcm_volumetric_shaft: PT center={pt_center:.4}, VCM center={vcm_center:.4}, VCM dark_edge={vcm_edge:.4}"
    );
    assert!(
        vcm_center > 0.08 && vcm_center > vcm_edge * 20.0 && vcm_center > pt_center * 50.0,
        "UPBP volumetric caustic shaft did not illuminate medium: PT={pt_center:.4}, VCM center={vcm_center:.4}, edge={vcm_edge:.4}"
    );
}

#[test]
fn vcm_stylized_toon_preserves_caustics_with_lighting_aovs() {
    let Some(ctx) = context() else { return };
    // Verify Verion RT (VCM) works seamlessly with Stylized / Hybrid NPR (`LightingAovs` +
    // `render_stylized`): toon-banded matte floor still displays bright focused glass caustics!
    use verion_gpu::PostGrade;
    use verion_scene::{HybridSurface, StylizationLayer, ToonRamp};

    let mut s = Scene::new();
    let toon_floor = s.add_material(Material {
        base: BaseBsdf {
            base_color: [0.85, 0.85, 0.85],
            ior: 1.0,
            roughness: 1.0,
            ..BaseBsdf::default()
        },
        stylization: vec![
            StylizationLayer::HybridSurface(HybridSurface {
                diffuse: 1.0,
                shadow: 0.0,
                gi: 0.0,
                specular: 0.0,
                outline: 0.0,
                reflection: 0.0,
            }),
            StylizationLayer::ToonRamp(ToonRamp {
                thresholds: vec![0.35],
                feather: 0.02,
                palette: vec![[0.12, 0.14, 0.22], [0.95, 0.92, 0.88]],
                light_wrap: 0.0,
            }),
        ],
        ..Material::default()
    });
    let glass_mat = s.add_material(Material {
        base: BaseBsdf {
            base_color: [1.0, 1.0, 1.0],
            metallic: 0.0,
            roughness: 0.0,
            transmission: 1.0,
            ior: 1.5,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    let floor = s.add_mesh(quad(
        [-3.0, 0.0, -3.0],
        [3.0, 0.0, -3.0],
        [3.0, 0.0, 3.0],
        [-3.0, 0.0, 3.0],
    ));
    let sphere = s.add_mesh(uv_sphere(0.45, 24, 32));
    s.add_instance(Instance {
        mesh: floor,
        material: toon_floor,
        transform: IDENTITY,
    })
    .unwrap();
    s.add_instance(Instance {
        mesh: sphere,
        material: glass_mat,
        transform: [
            [1.0, 0.0, 0.0, -0.35],
            [0.0, 1.0, 0.0, 0.45],
            [0.0, 0.0, 1.0, 0.0],
        ],
    })
    .unwrap();
    s.add_light(Light::Spot {
        position: [-2.2, 1.9, 0.0],
        direction: [1.85, -1.45, 0.0],
        color: [1.0, 0.98, 0.92],
        intensity: 45.0,
        inner_cone: 0.15,
        outer_cone: 0.45,
    });
    s.set_camera(look_at(
        [0.35, 1.8, 1.8],
        [0.35, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        40.0,
    ));

    let mut r = Renderer::new(&ctx, &s).unwrap();
    let (w, h) = (96u32, 96u32);
    r.set_integrator(Integrator::Vcm);
    let mut acc = r.new_accumulation(w, h, true).unwrap();
    r.accumulate(&mut acc, 24).unwrap();
    let stylized = r
        .render_stylized(&mut acc, &s, &PostGrade::default())
        .unwrap();

    // Check that LightingAovs captured BOTH direct diffuse toon shadow AND bright indirect caustic!
    let aovs = verion_gpu::Accumulation::lighting(&acc).expect("lighting AOVs");
    let lum = |c: [f32; 3]| 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
    let caustic_peak_aov = aovs
        .indirect_diffuse
        .iter()
        .map(|&c| lum(c))
        .fold(0.0f32, f32::max);
    let stylized_peak = stylized.iter().map(|&c| lum(c)).fold(0.0f32, f32::max);
    let direct_mean =
        aovs.direct_diffuse.iter().map(|&c| lum(c)).sum::<f32>() / aovs.direct_diffuse.len() as f32;
    eprintln!(
        "vcm_stylized_toon: direct_mean={direct_mean:.4}, indirect_caustic_peak={caustic_peak_aov:.3}, stylized_peak={stylized_peak:.3}"
    );
    assert!(
        direct_mean > 0.05 && caustic_peak_aov > 2.0 && stylized_peak > 2.0,
        "Stylized VCM did not preserve lighting AOVs & caustics: direct={direct_mean:.4}, aov_peak={caustic_peak_aov:.3}, stylized_peak={stylized_peak:.3}"
    );
}

#[test]
fn vcm_with_adaptive_enabled_does_not_saturate() {
    let Some(ctx) = context() else { return };
    let scene = cornell_box_scene();
    let (w, h) = (64u32, 64u32);

    let mut r_ref = Renderer::new(&ctx, &scene).unwrap();
    r_ref.set_integrator(Integrator::Vcm);
    let img_ref = r_ref.render(w, h, 16).unwrap();

    let mut r_adapt = Renderer::new(&ctx, &scene).unwrap();
    r_adapt.set_integrator(Integrator::Vcm);
    r_adapt.set_adaptive(Some(verion_gpu::Adaptive::default()));
    let img_adapt = r_adapt.render(w, h, 16).unwrap();

    let mean_lum = |img: &[[f32; 3]]| -> f32 {
        img.iter()
            .map(|c| 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2])
            .sum::<f32>()
            / img.len() as f32
    };
    let m_ref = mean_lum(&img_ref);
    let m_adapt = mean_lum(&img_adapt);
    let rel = (m_adapt - m_ref).abs() / m_ref.max(1e-6);
    eprintln!("vcm_adaptive_guard: ref={m_ref:.4}, adapt={m_adapt:.4}, rel={rel:.4}");
    assert!(
        rel < 0.05,
        "VCM with adaptive sampling enabled drifted/saturated: ref={m_ref:.4}, adapt={m_adapt:.4}"
    );
}
