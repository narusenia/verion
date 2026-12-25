//! Embedded SPIR-V 1.5 shaders compiled by `scripts/aerion_shaders.sh` from `shaders/aerion/*.slang`.

/// SPIR-V of every Aerion shader by stem name.
/// `vbuffer` contains both `vsMain` (vertex) and `fsMain` (fragment); all others have a single
/// compute entry point named `main`.
pub const SHADERS: [(&str, &[u8]); 25] = [
    (
        "cull_indirect",
        include_bytes!("../shaders/cull_indirect.spv"),
    ),
    (
        "gi_cache_resolve",
        include_bytes!("../shaders/gi_cache_resolve.spv"),
    ),
    ("gi_trace", include_bytes!("../shaders/gi_trace.spv")),
    (
        "hiz_downsample",
        include_bytes!("../shaders/hiz_downsample.spv"),
    ),
    ("rc_gather", include_bytes!("../shaders/rc_gather.spv")),
    (
        "rc_gather_spec",
        include_bytes!("../shaders/rc_gather_spec.spv"),
    ),
    (
        "rc_probe_filter",
        include_bytes!("../shaders/rc_probe_filter.spv"),
    ),
    (
        "rc_probe_pdf",
        include_bytes!("../shaders/rc_probe_pdf.spv"),
    ),
    (
        "rc_probe_place",
        include_bytes!("../shaders/rc_probe_place.spv"),
    ),
    ("rc_probe_sh", include_bytes!("../shaders/rc_probe_sh.spv")),
    (
        "rc_probe_trace",
        include_bytes!("../shaders/rc_probe_trace.spv"),
    ),
    (
        "rc_restir_init",
        include_bytes!("../shaders/rc_restir_init.spv"),
    ),
    (
        "rc_restir_spatial",
        include_bytes!("../shaders/rc_restir_spatial.spv"),
    ),
    (
        "rc_sharc_resolve",
        include_bytes!("../shaders/rc_sharc_resolve.spv"),
    ),
    (
        "rc_world_filter",
        include_bytes!("../shaders/rc_world_filter.spv"),
    ),
    (
        "rc_world_mark",
        include_bytes!("../shaders/rc_world_mark.spv"),
    ),
    (
        "rc_world_trace",
        include_bytes!("../shaders/rc_world_trace.spv"),
    ),
    (
        "resolve_direct",
        include_bytes!("../shaders/resolve_direct.spv"),
    ),
    (
        "resolve_gbuffer",
        include_bytes!("../shaders/resolve_gbuffer.spv"),
    ),
    (
        "stylize_ambient_tex",
        include_bytes!("../shaders/stylize_ambient_tex.spv"),
    ),
    ("svgf_atrous", include_bytes!("../shaders/svgf_atrous.spv")),
    (
        "svgf_temporal",
        include_bytes!("../shaders/svgf_temporal.spv"),
    ),
    (
        "upsample_lighting",
        include_bytes!("../shaders/upsample_lighting.spv"),
    ),
    (
        "upsample_stylize",
        include_bytes!("../shaders/upsample_stylize.spv"),
    ),
    ("vbuffer", include_bytes!("../shaders/vbuffer.spv")),
];

/// Returns the committed SPIR-V bytes of the named Aerion shader.
pub fn spirv(name: &str) -> &'static [u8] {
    SHADERS
        .iter()
        .find(|(n, _)| *n == name)
        .unwrap_or_else(|| panic!("no Aerion shader named {name}"))
        .1
}

#[cfg(test)]
mod tests {
    use verion_gpu_vulkan::reflect::{self, Kind};

    use super::{SHADERS, spirv};

    #[test]
    fn every_aerion_shader_is_spirv_1_5() {
        for (name, spv) in SHADERS {
            assert_eq!(spv.len() % 4, 0, "{name}");
            let word = |i: usize| u32::from_le_bytes(spv[4 * i..4 * i + 4].try_into().unwrap());
            assert_eq!(word(0), 0x0723_0203, "{name}: magic");
            assert_eq!(word(1), 0x0001_0500, "{name}: version");
        }
    }

    #[test]
    fn every_aerion_slang_shader_has_its_spirv() {
        let dir = concat!(env!("CARGO_MANIFEST_DIR"), "/../../shaders/aerion");
        let mut names: Vec<String> = std::fs::read_dir(dir)
            .unwrap()
            .filter_map(|e| e.unwrap().file_name().into_string().ok())
            .filter_map(|f| f.strip_suffix(".slang").map(str::to_owned))
            .collect();
        names.sort();
        assert_eq!(names, SHADERS.map(|(n, _)| n));
    }

    #[test]
    fn every_aerion_shader_reflects_cleanly() {
        for (name, spv) in SHADERS {
            let b = reflect::bindings(spv).unwrap_or_else(|e| panic!("{name}: {e}"));
            assert!(!b.is_empty(), "{name}: no bindings");
        }
    }

    #[test]
    fn vbuffer_reflects_uniform_buffers_and_tex_heap() {
        let b = reflect::bindings(spirv("vbuffer")).unwrap();
        let set0: Vec<_> = b
            .iter()
            .filter(|x| x.set == 0)
            .map(|x| (x.binding, x.kind))
            .collect();
        assert_eq!(
            set0,
            vec![
                (0, Kind::UniformBuffer),
                (1, Kind::StorageBuffer),
                (2, Kind::StorageBuffer),
                (3, Kind::StorageBuffer),
                (4, Kind::StorageBuffer),
            ]
        );
        let set1: Vec<_> = b
            .iter()
            .filter(|x| x.set == 1)
            .map(|x| (x.binding, x.kind, x.count))
            .collect();
        assert_eq!(
            set1,
            vec![
                (0, Kind::SampledImage, verion_gpu::pack::MAX_TEXTURES as u32),
                (1, Kind::Sampler, 1),
            ]
        );
    }

    #[test]
    fn resolve_direct_and_hiz_reflect_storage_images() {
        let hiz = reflect::bindings(spirv("hiz_downsample")).unwrap();
        assert_eq!(
            hiz.iter().map(|x| (x.binding, x.kind)).collect::<Vec<_>>(),
            vec![
                (0, Kind::StorageBuffer),
                (1, Kind::SampledImage),
                (2, Kind::StorageImage),
                (3, Kind::StorageImage),
                (4, Kind::StorageImage),
                (5, Kind::StorageImage),
                (6, Kind::StorageImage),
            ]
        );
        let rd = reflect::bindings(spirv("resolve_direct")).unwrap();
        assert!(
            rd.iter()
                .any(|x| x.set == 0 && x.binding == 0 && x.kind == Kind::SampledImage)
        );
        assert!(
            rd.iter()
                .any(|x| x.set == 0 && x.binding == 1 && x.kind == Kind::AccelerationStructure)
        );
        for b in 26..=31 {
            assert!(
                rd.iter()
                    .any(|x| x.set == 0 && x.binding == b && x.kind == Kind::StorageImage),
                "resolve_direct missing storage image at binding {b}"
            );
        }
    }

    #[test]
    fn aerion_rc_shaders_reflect_expected_bindings() {
        for name in [
            "rc_restir_init",
            "rc_restir_spatial",
            "rc_probe_place",
            "rc_world_mark",
            "rc_world_trace",
            "rc_world_filter",
            "rc_probe_pdf",
            "rc_probe_trace",
            "rc_probe_filter",
            "rc_probe_sh",
            "rc_gather",
            "rc_gather_spec",
            "rc_sharc_resolve",
        ] {
            let b = reflect::bindings(spirv(name)).unwrap_or_else(|e| panic!("{name}: {e}"));
            assert!(!b.is_empty(), "{name}: empty descriptor reflection");
        }
        let gather = reflect::bindings(spirv("rc_gather")).unwrap();
        assert!(
            gather
                .iter()
                .any(|x| x.set == 0 && x.binding == 15 && x.kind == Kind::StorageImage)
        );
        let gather_spec = reflect::bindings(spirv("rc_gather_spec")).unwrap();
        assert!(
            gather_spec
                .iter()
                .any(|x| x.set == 0 && x.binding == 0 && x.kind == Kind::AccelerationStructure)
        );
        assert!(
            gather_spec
                .iter()
                .any(|x| x.set == 0 && x.binding == 23 && x.kind == Kind::StorageBuffer)
        );
    }
}
