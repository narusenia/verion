//! Aerion's ray-marched volume composite. Needs a Metal RT device; skips on machines without one.
#![cfg(target_os = "macos")]

use aerion_metal::{AerionRenderer, MetalContext, MetalRenderScene, RenderOptions};
use verion_scene::{
    BaseBsdf, Camera, IDENTITY, Instance, Light, Material, Medium, Mesh, Scene, Transform, Volume,
};

fn metal_ctx() -> Option<MetalContext> {
    match MetalContext::new() {
        Ok(ctx) => Some(ctx),
        Err(aerion_metal::Error::NoDevice | aerion_metal::Error::RaytracingUnsupported { .. }) => {
            None
        }
        Err(e) => panic!("unexpected Metal error: {e}"),
    }
}

const SIZE: u32 = 64;

/// A wall at z = -2 (emitting `emission`, diffuse `albedo`) seen from z = 3.
fn wall_scene(albedo: f32, emission: f32) -> Scene {
    let mut s = Scene::new();
    let h = 50.0;
    let mesh = s.add_mesh(
        Mesh::new(
            vec![[-h, -h, -2.0], [h, -h, -2.0], [h, h, -2.0], [-h, h, -2.0]],
            None,
            None,
            vec![0, 1, 2, 0, 2, 3],
        )
        .unwrap(),
    );
    let material = s.add_material(Material {
        base: BaseBsdf {
            base_color: [albedo; 3],
            emission: [emission; 3],
            ior: 1.0,
            ..BaseBsdf::default()
        },
        ..Material::default()
    });
    s.add_instance(Instance {
        mesh,
        material,
        transform: IDENTITY,
    })
    .unwrap();
    let mut cam = Camera::default();
    cam.transform[2][3] = 3.0;
    s.set_camera(cam);
    s
}

/// Constant medium filling `lo..hi`: one voxel stretched by the transform.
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

fn render(ctx: &MetalContext, s: &Scene) -> (Vec<[f32; 3]>, f64) {
    let (rscene, _) = MetalRenderScene::from_scene(ctx, s).unwrap();
    let mut r = AerionRenderer::new(ctx).unwrap();
    let t = r
        .render(&rscene, s, RenderOptions::new(SIZE, SIZE))
        .unwrap();
    let ms = t
        .passes
        .iter()
        .filter(|p| p.name == "volume_march")
        .map(|p| p.gpu_ms)
        .sum();
    (r.read_beauty(), ms)
}

fn center(img: &[[f32; 3]]) -> [f32; 3] {
    img[(SIZE / 2 * SIZE + SIZE / 2) as usize]
}

#[test]
fn absorbing_slab_dims_the_wall_by_beer_lambert() {
    let Some(ctx) = metal_ctx() else { return };
    let mut s = wall_scene(0.0, 1.0);
    let (clear, ms) = render(&ctx, &s);
    assert_eq!(ms, 0.0, "no volume pass without volumes");
    let sigma = [1.0, 0.5, 2.0];
    s.add_volume(slab(
        [-50.0, -50.0, -0.5],
        [50.0, 50.0, 0.5],
        Medium {
            scattering: [0.0; 3],
            absorption: sigma,
            ..Medium::default()
        },
    ))
    .unwrap();
    let (img, ms) = render(&ctx, &s);
    assert!(ms > 0.0);
    let (a, b) = (center(&clear), center(&img));
    for k in 0..3 {
        let want = a[k] * (-sigma[k]).exp();
        assert!((b[k] - want).abs() < 0.01 * a[k], "{b:?} vs {a:?}");
    }
}

#[test]
fn emissive_volume_adds_radiance_per_unit_length() {
    let Some(ctx) = metal_ctx() else { return };
    let mut s = wall_scene(0.0, 0.0);
    let mut glow = slab(
        [-50.0, -50.0, -1.0],
        [50.0, 50.0, 1.0],
        Medium {
            scattering: [0.0; 3],
            absorption: [0.0; 3],
            ..Medium::default()
        },
    );
    glow.emission = Some(vec![[0.5, 1.0, 2.0]]);
    s.add_volume(glow).unwrap();
    let got = center(&render(&ctx, &s).0);
    for (g, w) in got.iter().zip([1.0, 2.0, 4.0]) {
        assert!((g - w).abs() < 0.01 * w, "{got:?}");
    }
}

#[test]
fn lit_smoke_scatters_the_key_light_and_is_finite() {
    let Some(ctx) = metal_ctx() else { return };
    let mut s = wall_scene(0.0, 0.0);
    s.add_light(Light::Directional {
        direction: [0.3, -1.0, -0.2],
        color: [1.0; 3],
        intensity: 3.0,
    });
    let n = 16u32;
    let density = (0..n * n * n)
        .map(|i| ((i * 7919) % 13) as f32 / 13.0)
        .collect();
    let mut smoke = Volume::new(IDENTITY, [-0.5; 3], 1.0 / n as f32, [n; 3], density).unwrap();
    smoke.medium.density_scale = 4.0;
    s.add_volume(smoke).unwrap();
    let (img, ms) = render(&ctx, &s);
    assert!(img.iter().flatten().all(|c| c.is_finite() && *c >= 0.0));
    let c = center(&img);
    assert!(c[0] > 0.01, "{c:?}");
    // Corners look past the cube at the black wall.
    assert!(img[0].iter().all(|&v| v < 1e-6), "{:?}", img[0]);
    eprintln!("volume_march {ms:.3} ms at {SIZE}x{SIZE}");
}
