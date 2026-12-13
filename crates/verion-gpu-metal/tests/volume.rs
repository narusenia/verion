//! Heterogeneous participating media against analytic results. Needs a Metal RT device; skips on
//! machines without one (e.g. CI runners).
#![cfg(target_os = "macos")]

use verion_gpu::{Accumulation as _, PathConfig, RayTracingBackend as _};
use verion_gpu_metal::{Error, Integrator, MetalContext, Renderer};
use verion_scene::{
    BaseBsdf, Camera, IDENTITY, Instance, Light, Material, Medium, Mesh, Particle, ParticleSet,
    ParticleShape, Scene, Transform, Volume,
};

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
            ..BaseBsdf::default()
        },
        ..Material::default()
    }
}

fn add_mesh(s: &mut Scene, mesh: Mesh, material: Material) {
    let mesh = s.add_mesh(mesh);
    let material = s.add_material(material);
    s.add_instance(Instance {
        mesh,
        material,
        transform: IDENTITY,
    })
    .unwrap();
}

/// Square in the plane z = `z`, `half` wide, centered on (`x`, 0).
fn plane(half: f32, x: f32, z: f32) -> Mesh {
    let h = half;
    Mesh::new(
        vec![[x - h, -h, z], [x + h, -h, z], [x + h, h, z], [x - h, h, z]],
        None,
        None,
        vec![0, 1, 2, 0, 2, 3],
    )
    .unwrap()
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
        0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4,
        2, 3, 7, 2, 7, 6, 1, 2, 6, 1, 6, 5, 0, 3, 7, 0, 7, 4,
    ];
    Mesh::new(positions, None, None, indices).unwrap()
}

/// Constant medium filling the box `lo..hi`: one voxel, stretched by the transform.
fn slab(lo: [f32; 3], hi: [f32; 3], medium: Medium) -> Volume {
    let mut t: Transform = IDENTITY;
    for a in 0..3 {
        t[a][a] = hi[a] - lo[a];
        t[a][3] = 0.5 * (lo[a] + hi[a]);
    }
    let mut v = Volume::new(t, [-0.5; 3], 1.0, [1, 1, 1], vec![1.0]).unwrap();
    v.medium = medium;
    v
}

fn absorbing(sigma_a: [f32; 3]) -> Medium {
    Medium {
        scattering: [0.0; 3],
        absorption: sigma_a,
        ..Medium::default()
    }
}

fn camera_at_z(z: f32) -> Camera {
    let mut cam = Camera::default();
    cam.transform[2][3] = z;
    cam
}

/// Mean of the central 9 x 9 pixels of a `size` square image.
fn center(img: &[[f32; 3]], size: usize) -> [f32; 3] {
    let c = size / 2;
    let mut sum = [0.0f32; 3];
    for y in c - 4..=c + 4 {
        for x in c - 4..=c + 4 {
            for k in 0..3 {
                sum[k] += img[y * size + x][k];
            }
        }
    }
    sum.map(|v| v / 81.0)
}

fn assert_near(got: [f32; 3], want: [f32; 3], rel: f32) {
    for k in 0..3 {
        assert!(
            (got[k] - want[k]).abs() <= rel * want[k].abs().max(1e-3),
            "got {got:?}, want {want:?}"
        );
    }
}

fn render(ctx: &MetalContext, s: &Scene, spp: u32, max_depth: u32) -> Vec<[f32; 3]> {
    let mut r = Renderer::new(ctx, s).unwrap();
    r.set_path_config(PathConfig {
        max_depth,
        ..PathConfig::default()
    });
    r.render(33, 33, spp).unwrap()
}

#[test]
fn absorbing_slab_follows_beer_lambert_per_channel() {
    let Some(ctx) = context() else { return };
    // An emitter of radiance 1 seen through a unit-thick colored absorber.
    let mut s = Scene::new();
    add_mesh(&mut s, plane(50.0, 0.0, -2.0), lambert([0.0; 3], [1.0; 3]));
    let sigma = [1.0, 0.5, 2.0];
    s.add_volume(slab(
        [-50.0, -50.0, -0.5],
        [50.0, 50.0, 0.5],
        absorbing(sigma),
    ))
    .unwrap();
    s.set_camera(camera_at_z(3.0));
    let got = center(&render(&ctx, &s, 1024, 8), 33);
    assert_near(got, sigma.map(|a| (-a).exp()), 0.03);
}

#[test]
fn surface_behind_a_volume_is_attenuated_on_camera_and_shadow_rays() {
    let Some(ctx) = context() else { return };
    // White floor lit straight down to radiance 1; the absorber lies between it and both the camera and the light.
    let mut s = Scene::new();
    add_mesh(&mut s, plane(50.0, 0.0, 0.0), lambert([1.0; 3], [0.0; 3]));
    s.add_light(Light::Directional {
        direction: [0.0, 0.0, -1.0],
        color: [1.0; 3],
        intensity: std::f32::consts::PI,
    });
    s.set_camera(camera_at_z(3.0));
    let clear = center(&render(&ctx, &s, 64, 8), 33);
    assert_near(clear, [1.0; 3], 0.01);
    s.add_volume(slab(
        [-50.0, -50.0, 1.0],
        [50.0, 50.0, 2.0],
        absorbing([0.5; 3]),
    ))
    .unwrap();
    let got = center(&render(&ctx, &s, 1024, 8), 33);
    assert_near(got, [(-1.0f32).exp(); 3], 0.03);
}

#[test]
fn emissive_volume_adds_radiance_per_unit_length() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    add_mesh(&mut s, plane(50.0, 0.0, -20.0), lambert([0.0; 3], [0.0; 3]));
    s.set_camera(camera_at_z(3.0));
    let e = [0.5, 1.0, 2.0];
    let mut glow = slab([-50.0, -50.0, -1.0], [50.0, 50.0, 1.0], absorbing([0.0; 3]));
    glow.emission = Some(vec![e]);
    let id = s.add_volume(glow.clone()).unwrap();
    let got = center(&render(&ctx, &s, 256, 8), 33);
    assert_near(got, e.map(|v| 2.0 * v), 0.02);

    // Blackbody at 1000 K with intensity 1 emits luminance 1 per unit length, warm colored.
    glow.emission = None;
    glow.temperature = Some(vec![1000.0]);
    glow.medium.blackbody_intensity = 1.0;
    s.set_volume(id, glow).unwrap();
    let got = center(&render(&ctx, &s, 256, 8), 33);
    let lum = 0.2126 * got[0] + 0.7152 * got[1] + 0.0722 * got[2];
    assert!((lum - 2.0).abs() < 0.04, "{got:?}");
    assert!(got[0] > got[1] && got[1] > got[2], "{got:?}");
}

#[test]
fn backlit_slab_single_scattering_matches_the_phase_function() {
    let Some(ctx) = context() else { return };
    // A directional light shines through the slab straight at the camera. Every single-scattered path
    // turns by angle 0 and crosses the slab once in total, so L = sigma_s * d * p(1) * E * exp(-sigma_t * d).
    let (sigma_s, sigma_a, g) = (0.3f32, 0.1f32, 0.5f32);
    let mut s = Scene::new();
    // Something to build the TLAS from, far outside the view and the light's path.
    add_mesh(&mut s, plane(0.5, 100.0, 0.0), lambert([0.0; 3], [0.0; 3]));
    s.add_light(Light::Directional {
        direction: [0.0, 0.0, 1.0],
        color: [1.0; 3],
        intensity: 1.0,
    });
    s.add_volume(slab(
        [-50.0, -50.0, -0.5],
        [50.0, 50.0, 0.5],
        Medium {
            scattering: [sigma_s; 3],
            absorption: [sigma_a; 3],
            anisotropy: g,
            ..Medium::default()
        },
    ))
    .unwrap();
    s.set_camera(camera_at_z(3.0));
    let phase = (1.0 + g) / (4.0 * std::f32::consts::PI * (1.0 - g) * (1.0 - g));
    let want = sigma_s * phase * (-(sigma_s + sigma_a)).exp();
    // Depth 1: the camera ray scatters once and samples the light; nothing bounces further.
    let got = center(&render(&ctx, &s, 2048, 1), 33);
    assert_near(got, [want; 3], 0.04);
}

#[test]
fn white_medium_around_a_white_cube_is_a_furnace() {
    let Some(ctx) = context() else { return };
    // Albedo-1 medium and surface under a uniform sky: every path carries the sky's radiance back.
    let mut s = Scene::new();
    add_mesh(&mut s, cube(0.4), lambert([1.0; 3], [0.0; 3]));
    s.add_light(Light::Environment { color: [1.0; 3] });
    s.add_volume(slab(
        [-1.0; 3],
        [1.0; 3],
        Medium {
            scattering: [1.0; 3],
            absorption: [0.0; 3],
            anisotropy: 0.3,
            ..Medium::default()
        },
    ))
    .unwrap();
    s.set_camera(camera_at_z(3.0));
    let img = render(&ctx, &s, 256, 32);
    let mean = img.iter().map(|p| p[0] + p[1] + p[2]).sum::<f32>() / (3.0 * img.len() as f32);
    assert!((mean - 1.0).abs() < 0.01, "{mean}");
}

#[test]
fn wavefront_matches_the_megakernel_through_volumes() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    add_mesh(&mut s, plane(50.0, 0.0, 0.0), lambert([0.8; 3], [0.0; 3]));
    s.add_light(Light::Point {
        position: [0.5, 0.5, 1.5],
        color: [1.0; 3],
        intensity: 10.0,
    });
    let mut smoke = Volume::new(
        IDENTITY,
        [-1.0, -1.0, 0.0],
        0.5,
        [4, 4, 4],
        (0..64).map(|i| (i % 5) as f32).collect(),
    )
    .unwrap();
    smoke.temperature = Some((0..64).map(|i| 200.0 * (i % 7) as f32).collect());
    smoke.medium.blackbody_intensity = 0.5;
    s.add_volume(smoke).unwrap();
    s.set_camera(camera_at_z(4.0));
    let mut r = Renderer::new(&ctx, &s).unwrap();
    let run = |r: &Renderer| {
        let mut acc = r.new_accumulation(16, 16, false).unwrap();
        r.accumulate(&mut acc, 8).unwrap();
        acc.mean()
    };
    let mega = run(&r);
    r.set_integrator(Integrator::Wavefront);
    assert_eq!(run(&r), mega);
    assert!(mega.iter().any(|p| p[0] > 0.0));
}

#[test]
fn heterogeneous_grid_transmittance_integrates_the_trilinear_density() {
    let Some(ctx) = context() else { return };
    // 24 voxels along z (three majorant bricks, the middle one empty), stretched wide in x and y:
    // the center ray sees exp(-sigma_a * integral of the interpolated density).
    let density: Vec<f32> = (0..24)
        .map(|i| {
            if (7..=16).contains(&i) {
                0.0
            } else {
                0.4 * (i % 5) as f32
            }
        })
        .collect();
    let mut t: Transform = IDENTITY;
    t[0][0] = 100.0;
    t[1][1] = 100.0;
    t[2][2] = 2.0 / 24.0;
    let mut v = Volume::new(t, [-0.5, -0.5, -12.0], 1.0, [1, 1, 24], density.clone()).unwrap();
    v.medium = absorbing([1.0, 2.0, 0.5]);
    let mut s = Scene::new();
    add_mesh(&mut s, plane(50.0, 0.0, -2.0), lambert([0.0; 3], [1.0; 3]));
    s.add_volume(v).unwrap();
    s.set_camera(camera_at_z(3.0));
    // Grid coordinate g in [-0.5, 23.5]; each grid unit is 2 / 24 world units.
    let at = |g: f32| {
        let g = g.clamp(0.0, 23.0);
        let i = (g as usize).min(22);
        density[i] + (density[i + 1] - density[i]) * (g - i as f32)
    };
    let steps = 24_000;
    let tau: f32 = (0..steps)
        .map(|k| at(-0.5 + 24.0 * (k as f32 + 0.5) / steps as f32))
        .sum::<f32>()
        * (2.0 / steps as f32);
    let got = center(&render(&ctx, &s, 1024, 8), 33);
    assert_near(got, [1.0, 2.0, 0.5].map(|a| (-a * tau).exp()), 0.03);
}

#[test]
fn colored_scatter_and_dual_lobe_volume_renders_per_voxel_color() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    // Backdrop needed so scene has at least one mesh instance.
    add_mesh(&mut s, plane(0.01, 0.0, -50.0), lambert([0.0; 3], [0.0; 3]));
    // Directional light over a black background so only scattered volume radiance is measured.
    s.add_light(Light::Directional {
        direction: [0.0, -1.0, -0.5],
        color: [1.0; 3],
        intensity: 4.0,
    });
    let mut v = slab(
        [-2.0, -2.0, -1.0],
        [2.0, 2.0, 1.0],
        Medium {
            scattering: [1.0; 3],
            absorption: [0.1; 3],
            anisotropy: 0.65,
            back_anisotropy: -0.35,
            lobe_blend: 0.3,
            multi_scatter_boost: 0.5,
            density_remap: [0.1, 1.0, 1.0, 0.0],
            ..Medium::default()
        },
    );
    v.scatter_color = Some(vec![[1.0, 0.1, 0.05]]);
    s.add_volume(v).unwrap();
    s.set_camera(camera_at_z(3.0));
    let got = center(&render(&ctx, &s, 128, 4), 33);
    assert!(got[0] > got[1] * 3.0 && got[0] > got[2] * 3.0, "{got:?}");
}

#[test]
fn native_gpu_particle_set_renders_per_particle_hdr_color_and_emission() {
    let Some(ctx) = context() else { return };
    let mut s = Scene::new();
    let mat = s.add_material(lambert([1.0; 3], [0.0; 3]));
    s.add_particles(ParticleSet {
        material: mat,
        shape: ParticleShape::Sphere,
        velocity_stretch: 0.0,
        particles: vec![Particle {
            pos: [0.0, 0.0, 0.0],
            radius: 0.8,
            vel: [0.0; 3],
            color: [0.0, 0.0, 0.0],
            emission: [4.0, 0.5, 0.1],
            age_norm: 0.5,
            opacity: 1.0,
        }],
    })
    .unwrap();
    s.set_camera(camera_at_z(3.0));
    let got = center(&render(&ctx, &s, 32, 2), 33);
    assert!(
        got[0] > 3.5 && got[0] < 4.5 && got[1] > 0.35 && got[1] < 0.65 && got[2] < 0.2,
        "expected HDR particle emission [4.0, 0.5, 0.1], got {got:?}"
    );
}
