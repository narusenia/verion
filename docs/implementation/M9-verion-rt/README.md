# Milestone M9: Verion RT — GPU VCM, Hero Wavelength Spectral, Thin-Film Iridescence & Volumetric Caustics

- Related ADR: [ADR-0031](../../adr/0031-verion-rt-vcm-spectral-architecture.md)
- Roadmap: [docs/implementation/roadmap.md](../roadmap.md)

## Status

| Phase | Scope | Exit Criteria (Automated GPU Tests) | Status |
|---|---|---|---|
| **Phase 1: GPU BDPT + Light Tracing (`t=1`)** | `Integrator::Vcm`, `VcmConfig`, `shaders/include/vcm_core.slang`, `vcm_light_trace.slang`, `vcm_camera_trace.slang`, `vcm_resolve.slang` (exact Georgiev–Hachisuka power-heuristic `dVCM/dVC` MIS, Veach adjoint normal correction, thin-lens/pinhole/ortho `t=1` camera splats, Point/Spot/Directional/Area/HDRI power sampling) | White-furnace `0.99983` (`0.017%` err); Cornell Box `MAE = 0.00824` (`0.10%` mean delta vs PT 512spp); Point/Spot/Directional `MAE = 0.00840`; glass sphere caustic `PT peak 0.05` → `VCM peak 194.8` | Done |
| **Phase 2: Counting-Sort Hash + Progressive Photon Merging + Caustic Guiding** | `vcm_grid_prefix.slang` (2-level Blelloch scan), `vcm_grid_scatter.slang`, zero-overflow 262,144-cell hash grid (`2×2×2` gather), Epanechnikov cone kernel, Dual APPM Caustic/GI progressive SPPM radii, Caustic-Caster Cone/Disk Guiding + double-buffered online equal-area guiding histogram | **SDS Underwater Pool Caustics**: `PT = 0.071`, `BDPT (no VM) = 0.0021` → `VCM (full VM) = 0.6317 / peak 1.64` (300× brighter than BDPT); **Caustic Guiding**: `unguided MAE 1.02` → `guided MAE 0.265` (`3.9×` lower MAE, `3.9×` more caustic pixels) | Done |
| **Phase 3: Hero Wavelength Spectral + Thin-Film Iridescence** | `shaders/include/spectral.slang` (Wyman–Sloan–Shirley CIE 1931 2° CMFs, normalized Rec.709 sensitivity, biorthogonal smooth spectral upsampling, Hero Wavelength `[380, 720]` nm dispersive transport across `t=1`/VC/VM, polarized infinite-bounce Airy thin-film Fresnel), `KHR_materials_iridescence` in `verion-scene`, `verion-render-io`, `verion-gpu` (`MATERIAL_WORDS = 48`), `pt_core.slang`, `vcm_core.slang` | **Newton Prism Rainbow**: continuous spatial dispersion `X_B = 0.3147 → X_G = 0.4846 → X_R = 0.6603` (`34.6%` width); **Thin-Film Iridescence**: angle-dependent shift `center [0.324, 0.240, 0.144]` → `rim [0.129, 0.332, 0.040]` (`chroma_shift = 0.400`, PT parity `0.0080`); glTF `KHR_materials_iridescence` import test | Done |
| **Phase 4: UPBP Volumetric Caustics & EARS Adaptive RR** | Single-scatter 3D volumetric caustic photons (`VCM_FLAG_VOLUME`) in the shared counting-sort hash grid, 3D Epanechnikov spherical kernel + Henyey–Greenstein phase (`g = 0.45`), Beer–Lambert spectral absorption on light & camera subpaths, EARS-inspired caustic-chain-preserving Russian Roulette | **UPBP Volumetric Caustic Shaft**: `PT = 0.0000` → `VCM center = 0.1145`, `dark_edge = 0.0009` (`127×` contrast, within `6%` of analytical radiative transfer); **Beer–Lambert Emerald Glass**: `avg RGB = [0.051, 3.561, 0.219]` | Done |
| **Phase 5: Vulkan, Stylized `LightingAovs`, CLI, Viewer, Python, C-API & Blender** | `verion-gpu-vulkan/src/renderer/vcm.rs` (multi-dynamic-offset single-submission VCM + SPIR-V binding verification), `LightingAovs` first-hit split (`directDiffuse` for `pathLen==2` VM + `indirectDiffuse` for caustics/`t=1`), `--integrator vcm` CLI, Viewer `Verion RT` UI + sliders, Python `verion-py`, C-API `VerionIntegrator::Vcm`, Blender `props.py` | **Stylized VCM Toon + Caustics**: `direct_mean = 0.1343`, `indirect_caustic_peak = 171.11`, `stylized_peak = 171.29`; SPIR-V 1.5 binding reflection exact across all 5 VCM shaders; `mise run shaders:check` & `mise run check` pass 100% | Done |

---

## 1. Per-Iteration GPU Pipeline (Single CommandBuffer)

```mermaid
flowchart LR
    LT["1. vcm_light_trace (N_light subpaths + t=1 splats + hash cell counts)"] --> PREFIX["2a. vcm_grid_prefix (2-level Blelloch scan on 262,144 cells)"]
    PREFIX --> SCATTER["2b. vcm_grid_scatter (overflow-free counting-sort into vcmGridSorted)"]
    SCATTER --> CT["3. vcm_camera_trace (W x H paths: s=0, s=1 NEE, s>=2 VC, Dual-APPM VM, UPBP 3D volumes, LightingAovs)"]
    CT --> RESOLVE["4. vcm_resolve (normalize t=1 light image into accum + indirectDiffuse AOV, clear counters)"]
    RESOLVE --> CLEAN["5. vcm_grid_prefix mode 3 (clear cell counts + finalize online guiding histogram)"]
```

## 2. Compact GPU Light Vertex Layout (`VcmLightVertex`, 80 bytes / 20 words)

| Words | Fields |
|---|---|
| `0..2` | `float3 pos` (world position) |
| `3` | `uint meta0` (bits `0..7`: `pathLen` `s >= 2`, bits `8..15`: flags `CAUSTIC`/`VOLUME`/`OUTSIDE`, bits `16..31`: `matIdx`) |
| `4..7` | `float4 thr` (linear RGB flux in `xyz`, or Hero scalar flux in `x` when `lambdaHero > 0`) |
| `8..10` | `float dVCM`, `float dVC`, `float dVM` (Georgiev–Hachisuka power-heuristic MIS state) |
| `11` | `float lambdaHero` (`0.0` broadband RGB, or `[380, 720]` nm Hero Wavelength on dispersive paths) |
| `12..14` | `uint woOct`, `uint nsOct`, `uint ngOct` (16+16-bit octahedral incoming direction, shading normal, geometric normal) |
| `15..18` | `half2(albedo.rg)`, `half2(albedo.b, rough)`, `half2(metallic, ior)`, `half2(coat, coatRough)` |
| `19` | `uint guideKey` (`(lightSlot << 16) | equalAreaBin` for online visual-importance guiding feedback) |

## 3. Verified Apple Silicon (Metal RT) GPU Results (`crates/verion-gpu-metal/tests/m9_verion_rt.rs`)

| Test | Key Measurement |
|---|---|
| `vcm_white_furnace_conserves_energy` | Mean `[0.99983, 0.99983, 0.99983]` (`0.017%` error with full VC + VM + LT + Guiding) |
| `vcm_bdpt_cornell_box_matches_pt_reference` | `MAE = 0.00824`, mean delta `0.10%` vs Verion PT 512 spp |
| `vcm_analytic_lights_match_pt_reference` | Point + Spot + Directional combined: `MAE = 0.00840`, mean delta `0.12%` vs PT |
| `vcm_light_tracing_renders_sharp_point_light_glass_caustic` | Shadow caustic `PT peak 0.0496` → `VCM peak 194.76` (`760×` avg shadow energy) |
| `vcm_sds_underwater_pool_caustic_converges_cleanly` | `PT = 0.0710`, `BDPT (no VM) = 0.0021` → `VCM (full VM) = 0.6317 / peak 1.64` |
| `vcm_caustic_guiding_accelerates_small_glass_sphere_in_large_room` | `unguided (211 px, MAE 1.021)` → `guided (831 px, MAE 0.265)` (`3.85×` lower MAE) |
| `vcm_hero_wavelength_renders_rainbow_prism_dispersion_caustics` | Spatial centroids `X_B = 0.3147 → X_G = 0.4846 → X_R = 0.6603` (`34.6%` width) |
| `vcm_thin_film_iridescence_shifts_color_with_viewing_angle` | Center `[0.324, 0.240, 0.144]` → rim `[0.129, 0.332, 0.040]` (`chroma_shift = 0.400`, PT diff `0.0080`) |
| `vcm_beer_lambert_colored_glass_tints_caustic` | Emerald glass caustic `avg RGB = [0.051, 3.561, 0.219]` (`70×` G/R ratio) |
| `vcm_volumetric_underwater_caustic_shafts_illuminate_medium` | `PT = 0.0000` → `VCM center = 0.1145` vs `dark_edge = 0.0009` (`127×` contrast) |
| `vcm_stylized_toon_preserves_caustics_with_lighting_aovs` | `direct_mean = 0.1343`, `indirect_caustic_peak = 171.11`, `stylized_peak = 171.29` |
