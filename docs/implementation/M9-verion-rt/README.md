# Milestone M9: Verion RT — GPU VCM, Hero Wavelength Spectral, Thin-Film Iridescence & Volumetric Caustics

- Related ADR: [ADR-0031](../../adr/0031-verion-rt-vcm-spectral-architecture.md)
- Roadmap: [docs/implementation/roadmap.md](../roadmap.md)

## Status

| Phase | Scope | Exit Criteria (Automated GPU Tests) | Status |
|---|---|---|---|
| **Phase 1: GPU BDPT + Light Tracing (`t=1`)** | `Integrator::Vcm`, `VcmConfig`, `shaders/include/vcm_core.slang`, `vcm_light_trace.slang`, `vcm_camera_trace.slang`, `vcm_resolve.slang` (full Georgiev–Hachisuka `dVCM/dVC` MIS, adjoint normal correction, thin-lens/pinhole `t=1` camera splats, Point/Spot/Directional/Area/HDRI power sampling) | White-furnace error `< 1%`; Cornell Box `MAE < 0.008` vs Verion PT 512spp; point/spot light + glass sphere produces crisp caustic in 16 iterations | In Progress |
| **Phase 2: Counting-Sort Hash + Progressive Photon Merging + Caustic Guiding** | `vcm_grid_prefix.slang`, `vcm_grid_scatter.slang`, exact zero-overflow 262k-cell hash grid, `dVM`/`etaVCM` MIS, dual Caustic/GI progressive SPPM radius shrinking, Caustic Caster Cone Guiding + online visual-importance feedback | **SDS Pool Caustic Test** (underwater floor viewed through refractive glass water renders crisp caustics in 32 iters where PT/BDPT fail); Cornell Box parity maintained (`MAE < 0.008`); 10× faster small-glass caustic convergence with guiding | Pending |
| **Phase 3: Hero Wavelength 4-Wavelength Spectral + Thin-Film Iridescence** | `float4` Hero Wavelength transport + Wilkie MIS, Jakob–Hanika polynomial spectral upsampling, Belcour–Barla Airy thin-film iridescence (`KHR_materials_iridescence` in `verion-scene`, `verion-render-io`, `verion-gpu`, `pt_core.slang`, `vcm_core.slang`) | **Prism / Diamond Rainbow Caustic Test** (clear spatial R-G-B separation, low chromatic variance); **Thin-Film Soap Bubble / Oil Slick Test** (angle-dependent spectral interference shift); glTF `KHR_materials_iridescence` round-trip | Pending |
| **Phase 4: UPBP Volumetric Caustics & EARS Adaptive RR** | Homogeneous single-scatter volumetric light vertices / photon beams in transmissive media, Beer-Lambert spectral absorption on light & camera subpaths, EARS-inspired caustic-aware Russian Roulette | **Underwater God-Ray Caustic Shaft Test** (visible focused shafts in participating water medium); Beer-Lambert colored glass caustic test | Pending |
| **Phase 5: Vulkan, Stylized `LightingAovs`, CLI, Viewer, Python, C-API & Blender** | `verion-gpu-vulkan` VCM backend + SPIR-V reflection tests, `LightingAovs` first-hit split in `vcm_camera_trace`, `--integrator vcm` CLI, Viewer / Python / C-API / Blender UI exposure, ADR-0031 measured benchmarks | `mise run shaders:check` & `mise run check` pass 100%; Stylized Verion RT renders toon shading with crisp caustics; full DCC API parity | Pending |

---

## 1. Per-Iteration GPU Pipeline (Single CommandBuffer)

```mermaid
flowchart LR
    CLEAR["0. Clear grid counts & vertex counter"] --> LT["1. vcm_light_trace (N_light subpaths + t=1 splats + photon emit)"]
    LT --> PREFIX["2a. vcm_grid_prefix (GPU hierarchical scan on 262k cells)"]
    PREFIX --> SCATTER["2b. vcm_grid_scatter (sort photon indices into dense cell ranges)"]
    SCATTER --> CT["3. vcm_camera_trace (W x H paths: s=0, s=1 NEE, s>=2 BDPT, VM merge)"]
    CT --> MERGE["4. vcm_resolve (normalize t=1 light image + sum into Accumulation)"]
```

## 2. Exact VCM MIS Equations (Georgiev et al. 2012)

Given `N_light` light paths per iteration and progressive merge radius `r_i`:
- `etaVCM = PI * r_i^2 * N_light`
- `misVmWeightFactor = enableVM ? etaVCM : 0.0`
- `misVcWeightFactor = enableVC ? (1.0 / max(etaVCM, 1e-12)) : 0.0`
- Light subpath initialization at light vertex `y_0`:
  - `dVCM = pdf_direct / pdf_emit`
  - `dVC  = (isDeltaLight ? 0.0 : cosLight / pdf_emit)`
  - `dVM  = dVC * misVcWeightFactor`
- Camera subpath initialization at camera vertex `x_0`:
  - `dVCM = N_light / pdf_cam_dir`
  - `dVC  = 0.0`
  - `dVM  = 0.0`
- Propagation across non-delta edge `(prev -> cur)` of length `dist` with cosine `cosCur`:
  - `dVCM_next = (dist^2 / cosCur) * (1.0 / pdf_fwd)` (wait: exact form applies `dist^2 / cosCur` upon arrival, then multiplies by `1 / pdf_fwd` on scatter: `dVCM_after_hit = (prev_was_delta ? 0 : dVCM_prev) * dist^2 / cosCur`, then on specular scatter `dVCM = 0; dVC *= cosOut; dVM *= cosOut`, on non-delta scatter `dVC = (cosOut / pdf_fwd) * (dVC * pdf_rev + dVCM + misVmWeightFactor); dVM = (cosOut / pdf_fwd) * (dVM * pdf_rev + dVCM * misVcWeightFactor + 1.0); dVCM = 1.0 / pdf_fwd`).
- Exact balance-heuristic MIS weights:
  - Camera hits light (`s = 0`): `w = 1 / (1 + pdf_direct * dVCM + pdf_emit * dVC)`
  - NEE (`s = 1`): `w_light = pdf_bsdf_fwd / pdf_direct; w_cam = (pdf_emit * cosCam / (pdf_direct * cosLight)) * (misVmWeightFactor + dVCM + dVC * pdf_bsdf_rev); w = 1 / (w_light + 1 + w_cam)`
  - Light Tracing (`t = 1`): `w_light = (pdf_cam_a / N_light) * (misVmWeightFactor + dVCM_L + dVC_L * pdf_rev_L); w = 1 / (1 + w_light)`
  - Vertex Connection (`s >= 2, t >= 2`): `w_light = pdf_cam_to_light * (misVmWeightFactor + dVCM_L + dVC_L * pdf_rev_L); w_cam = pdf_light_to_cam * (misVmWeightFactor + dVCM_C + dVC_C * pdf_rev_C); w = 1 / (w_light + 1 + w_cam)`
  - Vertex Merging (`VM`): `w_light = dVCM_L * misVcWeightFactor + dVC_L * pdf_rev_L * misVcWeightFactor; w_cam = dVCM_C * misVcWeightFactor + dVC_C * pdf_rev_C * misVcWeightFactor; w = 1 / (w_light + 1 + w_cam)`

## 3. Compact GPU Light Vertex Layout (`VcmLightVertex`, 64 bytes / 16 words)

| Words | Fields |
|---|---|
| `0..2` | `float3 pos` (world position) |
| `3` | `uint packedNormal` (octahedral 16×2 shading normal) |
| `4..6` | `float3 wi` (incoming direction toward light) |
| `7` | `uint flagsMatInst` (bits `0..15`: instId, bits `16..27`: matId, bit `28`: caustic/hasSpecular, bit `29`: volumeVertex, bits `30..31`: pathLen/flags) |
| `8..11` | `float4 flux` (Hero Wavelength spectral flux or linear RGB + hero `uLam`) |
| `12` | `float dVCM` |
| `13` | `float dVC` |
| `14` | `float dVM` |
| `15` | `uint pathIdxAndDepth` (bits `0..23`: lightPathIdx, bits `24..31`: lightDepth `s`) |

64 bytes = exact 4 × `float4` cache-line aligned! At 1M light vertices (~256k paths × 4 avg vertices), total vertex pool is 64 MB `StorageModePrivate`.
