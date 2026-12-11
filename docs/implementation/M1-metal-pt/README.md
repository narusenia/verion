# M1: Metal RT Path Tracer

Goal: Render glTF PBR scenes on Metal and match physical reference images.
Dependencies: None. Policies: ADR-0001 / 0002 / 0003 / 0007.

| # | Item | REQ | Status |
|---|------|-----|--------|
| 1 | Spike running Metal RT via Slang -> MSL (record decision in ADR) | REQ-GPU-002 | In Progress (provisional adoption recorded in ADR-0002; see ADR for unverified edge cases) |
| 2 | Workspace, mise, CI, and deny scaffolding; define GPU CI execution setup | REQ-INFRA-001 / 002 / 003 | Done (CI runs GPU-free checks only; GPU tests run locally on dev machines) |
| 3 | Metal Device / Queue / BLAS / TLAS | REQ-GPU-001 / 003 | In Progress (verified in M5; additional hardware verification pending) |
| 4 | Scene IR and revisions | REQ-CORE-001 | Done |
| 5 | glTF import | REQ-IO-001 | Done (imports meshes, instances, PBR materials, textures [BaseColor, MetallicRoughness, Emissive, Normal], cameras, and `KHR_lights_punctual` [point / directional / spot]. Unsupported extensions warn and are ignored; occlusion textures not yet supported) |
| 6 | BSDF, Integrator, textures, HDRI, lights | REQ-CORE-002 / 003 / 004 | Done (Diffuse, GGX metal/dielectric [transmission], emissive meshes, point/directional/spot, uniform sky, importance-sampled HDRI. NEE + MIS [delta lights NEE-only]. Megakernel. Cornell Box, sphere + HDRI, Spot, and normal map cross-checked against Mitsuba 3 in Item 12. GGX was single-scattering only in M1; metal and rough glass compensation added in M2) |
| 7 | Color management | REQ-CORE-005 | Done (select working color space Linear Rec.709 / ACEScg via `render-cli --working-space`, converting glTF inputs on load. EXR output space via `--output-space`; display transform applies target space + Reinhard + sRGB OETF. OCIO deferred until needed) |
| 8 | Multi-channel EXR output | REQ-IO-003 | Done (Beauty + Normal AOV, physical/non-physical flag, spp, working color space metadata, chromaticities via `exr` crate. Albedo, Depth [distance along camera forward axis], and ObjectId [instance index + 1, 32-bit uint] also implemented and verified in external viewers) |
| 9 | render-cli | REQ-VIEW-001 | In Progress (`render-cli scene.gltf -o out.exr [--width --height --spp --hdri env.exr --metrics m.json]` works with 8-spp progress bar and automatic `+z` bounding-sphere camera placement when glTF has no camera or only the exact default camera. Metrics JSON logs CPU wall time and Beauty `gpu_s` [Item 10]. Stylization/mode flags await M2; CI invocation not wired) |
| 10 | GPU timing | REQ-GPU-004 | In Progress (`Accumulation::gpu_seconds` via command-buffer GPU timestamps and `render-cli --metrics` `gpu_s` are done. Single-kernel trace/shade separation requires Wavefront in REQ-GPU-005. AOV pass not yet timed) |
| 11 | Reference mode | REQ-CORE-006 | In Progress (before Stylization, NRC, and ReSTIR exist, the renderer is structurally Reference-only. `render-cli --mode reference` and mode-driven `physical` metadata are wired. Verification test asserting Stylization Pass bypass awaits the first `StylizationLayer` variants in REQ-STY-001) |
| 12 | Mitsuba 3 cross-check, white furnace tests, test-scene management | REQ-QA-001 / 002 / 004 | In Progress (Cornell Box [diffuse, metal, glass, point light, area light] cross-checked via `scripts/mitsuba_cornell.py`: pass threshold <= +/-1% worst-channel mean luminance, measured 0.19%. Sphere + procedural HDRI, Spot, and normal map [max tilt ~35°] cross-checked via `hdri` / `spot` / `normalmap` modes: worst-channel error 0.07% / 0.14% / 0.36%, worst 4×4 block mean 0.19% / 1.89% / 1.39%. Executed locally via `mise run crosscheck` [excluded from CI due to Metal GPU requirement]. Pass criteria: <= 1% worst-channel mean and <= 2% 4×4 block mean; PSNR and HDR-FLIP printed for reference only [noise-floor dominated]. White furnace tests pass for diffuse, rough metal [within 0.01 of numerical GGX single-scatter albedo at 8 points], dielectric, and rough glass spheres, treating single-scatter loss as tolerance. Real-world CC0 HDRIs pending asset selection) |
| 13 | Benchmark harness and baseline recording (revisit tentative scale floor) | REQ-PERF-001 / 002 / 003 | In Progress (`mise run bench` [`scripts/bench.sh`] renders `benchmarks/cube.gltf` and a generated scale scene [5M triangles, four 4K textures, `scripts/gen_scale_scene.py`] with fixed settings, failing on >10% `gpu_s` regression vs. `benchmarks/baseline/<chip>-<ac\|battery>.json`. Separate AC/battery baselines since battery is ~25% slower. Apple M5 recorded for both AC and battery [repeatability within +/-2%]. Scale scene peak memory ~4.5 GB. GPU OOM reports `Error::OutOfMemory` [threshold unit-tested; live hardware OOM unverified]. M4 Pro baseline not yet recorded. Excluded from CI) |

## Exit Criteria

- Cornell Box, metals, glass, and HDRI pass Mitsuba 3 cross-check thresholds.
- Baselines recorded on both Apple M4 Pro and Apple M5.

## Known Limitations (Excluded from M1 Exit Criteria; Evaluated in M2+ Based on Mitsuba 3 Cross-Checks)

- GGX is single-scattering only: white furnace darkens by up to 10% at roughness 0.5 metal, ~60% at roughness 1.0 metal, and ~25% at roughness 0.6 glass (multi-scattering compensation not yet implemented in M1).
- Direct lighting through glass (point/area lights) is not evaluated via NEE (refraction relies on BSDF sampling only).
- Closed dielectric meshes determine inside/outside by vertex winding order (CCW = outward).
- Normal AOV (`render_normals`) outputs interpolated vertex normals (geometric normal if absent) without normal maps, 1 sample un-antialiased.
- Normal-map tangents are derived per triangle from UV derivatives (glTF `TANGENT` attribute is not read, which can differ from MikkTSpace on some meshes).
- Samples bent behind the geometric surface by shading normals are terminated (minor energy loss).
- Shading normals are nudged toward the view direction so `dot(Ns, V) >= 0.05` (preventing grazing Fresnel = 1 diffuse drop-off under normal maps). Verified against Mitsuba 3 (insensitive across 0.01–0.2 with 0.28–0.46% deviation); extreme grazing BSDF values are approximate.
- Emission radiates double-sided; textured emissive materials are not NEE-sampled as area lights.
- Environment maps support a single lat-long image with nearest-neighbor sampling and no rotation. `.hdr` uses a custom parser (standard `-Y +X` orientation, flat/new RLE only; old RLE and XYZE unsupported); `.exr` uses the `exr` crate. `.hdr` assumes Rec.709; `.exr` distinguishes ACEScg vs. Rec.709 via chromaticities.
- Fixed ray offset of `1e-4` (scene-scale dependent).
- Supports only Linear Rec.709 and ACEScg color spaces. OCIO, ACES RRT/ODT, and Display P3 are unsupported (OCIO is intended to plug behind the same API later).
- All scene colors are in the working color space: glTF converts on import, while programmatic scenes, sky, and HDRIs expect working-space values from callers. `Scene::set_working_space` does not convert existing colors.
- ACEScg rendering runs in 3-channel RGB rather than spectral; display Reinhard tone mapping is non-physical (retrieve linear physical values via `OutputTransform::linear`).
- EXR AOVs include Beauty, Normal, Albedo, Depth, and ObjectId. Albedo, Depth, and ObjectId are 1-sample pixel-center without AA (to avoid blending IDs/depth). Albedo is `baseColorFactor * baseColorTexture` (mip 0 only), excluding emission and transmission. `exr` pulls unmaintained `paste` (RUSTSEC-2024-0436) via `pulp`, tracked as a documented exception in `deny.toml` pending upstream updates.
- GPU tests verified only on Apple M5; M4 Pro and non-GPU CI behavior beyond skipping remain unverified.
- Generated MSL vs. `.slang` consistency is checked in local pre-commit (`mise run shaders:check`) only, not in CI.
