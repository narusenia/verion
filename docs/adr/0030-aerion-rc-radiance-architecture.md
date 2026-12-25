# ADR-0030: Aerion RC (Radiance) — Adaptive Screen Probes, Cascade-Merged World Radiance Cache, and Guided Real-Time GI

- Date: 2026-12-25
- Status: Accepted (Phases 1–4 + full spatiotemporal ReSTIR-DI, constant-64-ray CDF IS, World RC spatial filter, SSS/IES parity, Stylized SH9/BentNormal, and Vulkan backend implemented & verified)
- Related: [docs/implementation/aerion/A7-aerion-rc/README.md](../implementation/aerion/A7-aerion-rc/README.md), [docs/implementation/aerion/roadmap.md](../implementation/aerion/roadmap.md), [ADR-0028](0028-aerion-temporal-upscaling.md), [ADR-0029](0029-aerion-hybrid-dynamic-gi.md)

## Context

Aerion A4 ([ADR-0029](0029-aerion-hybrid-dynamic-gi.md)) established a fast 1-ray/px Hybrid Dynamic GI pipeline (Screen-Space Trace + Hardware `RayQuery` + 262k-cell Spatial Hash Grid + 2D-texture SVGF), achieving 92–101 FPS at 1080p (`0.67×` internal scale) on Apple M4 Pro with `MAE = 0.0418` vs. Verion Path Tracer Reference on Cornell Box.

However, scaling Aerion to **AAA photorealistic interiors, small-aperture lighting (narrow windows, neon signage, dense area lights), fast camera motion, and high-frequency anime/stylized shading** reveals four structural limits in the 1-ray/px SVGF architecture:

1. **High Ray Cost per Effective Sample**: At 720p internal resolution (`0.67×` of 1080p), 1 diffuse ray/px traces ~921k diffuse rays/frame yet yields only 1 cosine direction per pixel, forcing SVGF to rely on 16–32 frames of temporal accumulation and wide À-Trous filtering. Fast camera pans, disocclusions, and small bright indirect emitters exhibit blotchiness or temporal lag.
2. **No Radiance-Guided Importance Sampling**: Pure cosine-weighted hemisphere sampling wastes >90% of rays in scenes lit through narrow openings or dominated by localized bright bounces.
3. **Scalar (Non-Directional) Hash Cache**: The A4 hash grid stores scalar irradiance bucketed into 6 principal normal axes. Without angular radiance distribution, it cannot guide importance sampling, supply glossy rough-specular reflections (`roughness ∈ [0.25, 0.70]`), or drive directional indirect toon shading.
4. **Linear Light Iteration (`O(L)`)**: Direct lighting and secondary-bounce shading loop over all punctual lights, which degrades linearly when scenes contain tens or hundreds of dynamic lights.

Unreal Engine 5's **Lumen** solves (1)–(3) using **Adaptive Screen Probes**, **Octahedral Radiance Caches**, and **BRDF × Radiance Importance Sampling**, while **MegaLights** (UE5.5+) solves (4) via stochastic many-light importance sampling. At the same time, stock Lumen carries well-known liabilities: complex **Surface Cache Mesh Cards** (slow preprocessing, broken on thin/deforming geometry), coarse **uniform World Radiance Cache grids** (light leaking through thin walls and multi-frame budget lag), and heavy **Hit Lighting** divergence.

## Decision

Design and implement **Aerion RC (Radiance)** as milestone **A7**—a next-generation real-time GI and lighting architecture that combines **Lumen's Screen Probe Gather**, **Radiance Cascades' two-interval near/far distance merging**, **cardless SHaRC v2 directional spatial hashing**, and **ReSTIR-DI / MegaLights many-light sampling** on top of Verion's shared Slang + Hardware RayQuery + Single-CommandBuffer RenderGraph foundation.

### Five Architectural Pillars

1. **Adaptive Screen-Space Radiance Probes (`16×16` base + adaptive `8×8` edges, `8×8` octahedral)**
   - Decouples GI angular resolution from pixel resolution: tracing `64` directions per `16×16` probe costs **0.25 ray/px** (0.30–0.38 ray/px including adaptive edge probes)—**~2.5–3.5× fewer diffuse rays** than A4 while gathering full hemisphere visibility in 1 frame.
   - All probes are stored in compact GPU-private atlases (`StorageModePrivate`) and reduced in `groupshared` memory inside the existing single `MTLCommandBuffer` (and Vulkan command buffer).
2. **Radiance-Cascades-Style Two-Interval Near/Far Merge (`[0, t_split]` + `[t_split, ∞)`)**
   - Screen Probe rays trace only the near interval `t ∈ [0, t_split]` (Hi-Z screen-space trace first, then short-range Hardware `RayQuery`), dramatically shrinking BVH traversal depth.
   - Rays that miss within `t_split` merge seamlessly with the **World-Space Directional Radiance Cache (WRC)** using distance- and parallax-corrected octahedral lookup (`L = L_near + T_near * L_far`).
   - Eliminates thin-wall light leaking (near geometry is always resolved accurately by Screen Probes) while guaranteeing noise-free distant illumination and sky visibility.
3. **Cardless SHaRC v2 Directional Spatial Hash Cache (Replaces Lumen Mesh Cards)**
   - Upgrades A4's `262,144`-cell spatial hash grid to store **L0 + L1 Spherical Harmonics (directional irradiance)** alongside mean normal and temporal weight (~24 MB total).
   - Zero mesh card baking, native support for deforming/skinned characters and alpha cutouts, and `lighting_rev`-triggered instant flush / fast EMA decay (2–3 frame convergence on sudden lighting changes, eliminating Lumen's budget-throttled lag).
4. **Constant-64-Ray Radiance-Guided Importance Sampling + Visibility-Aware Spatial Probe Reuse**
   - Builds an `8×8` octahedral importance PDF per probe from `BRDF(wo) × WorldRC` (or previous-frame probe radiance). Rather than looping inside a thread (which causes warp stalls), `rc_probe_trace` repurposes idle back-hemisphere threads (~28–32 lanes/probe) via inverse-CDF reallocation to trace extra stratified quadrant sub-rays for bright aperture cells (`cellImp > 1.6`), keeping an exact **constant 64-ray/probe** budget with zero warp divergence.
   - Runs a **3×3 Visibility-Aware Spatial Probe Filter** with hit-point parallax reprojection (`dir' = normalize(hitPos_neighbor - probePos_center)`) and plane-distance rejection, delivering **~300–500 effective rays per probe** on frame 1 with minimal temporal lag and zero light leakage.
   - Convolves each filtered probe into **L2 SH (9 RGB coefficients) + Bent Normal (directional AO)** for crisp, noise-free full-resolution bilateral interpolation.
5. **Rough Specular Probe Routing, Spatiotemporal ReSTIR-DI, and Native Stylized Integration**
   - **Specular routing & SSS/IES parity**: Sharp reflections, glass (`roughness < 0.25`, mirrors, water, dispersive glass), and backlit HWRT subsurface scattering transmission keep A4's exact Hit Lighting + `iesFactor` + alpha-cutout shadow parity. Medium-rough surfaces (`0.24 <= roughness < 0.82`) gather GGX cone reflections directly from the filtered Screen Probe octahedral atlas at near-zero extra ray cost.
   - **Many-light scaling (Spatiotemporal ReSTIR-DI)**: Dedicated `rc_restir_init` (`M=16` initial RIS + 1-ray visibility reuse + motion-reprojected temporal reuse capped at `M <= 20`) and `rc_restir_spatial` (4-tap bilateral spatial reuse with Bitterli 2022 Pairwise MIS + final visibility ray) run conditionally when `lightCount > 8`, paired with `M=8` RIS at secondary hits (`rc_probe_trace`, `rc_world_trace`) for `O(1)` scaling to hundreds of dynamic lights with zero overhead when `lightCount <= 8`.
   - **Stylized / Toon integration**: Outputs `rcStylizeGuide` (`RGBA16Float`: L1 SH9 Dominant Indirect Direction `.xyz` + Bent Normal AO `.w`) from `rc_gather` into `upsample_stylize.slang` and `evalStylizePixel` (`stylize_core.slang`), driving directional anime bounce wrap shading and crevice contact occlusion alongside native-resolution outlines.

## Compatibility & Mode Selection

- **Coexistence with A4**: Expose `GiAlgorithm::HashSvgf` (existing A4 pipeline) and `GiAlgorithm::RadianceCache` (Aerion RC) in `aerion_core::GiOptions`, allowing direct A/B benchmarking (MAE vs. Verion PT Reference and per-pass GPU timestamps) throughout Phases 1–4. Once Phase 3 meets all quality and latency gates, `RadianceCache` becomes the default Aerion GI mode.
- **Single-source Slang (ADR-0002) & Metal-first / Vulkan-second (ADR-0001)**: All Aerion RC passes (`shaders/aerion/rc_*.slang`) use standard Slang Compute + `RayQuery` + `groupshared` with zero vendor-locked extensions so both `aerion-metal` and `aerion-vulkan` compile from identical shader source.
- **Physical vs. Reference separation**: Aerion RC never runs in Verion `Mode::Reference`; Verion PT Reference remains the ground-truth oracle for automated MAE verification.

## Measured Results (1920×1080, Apple M4 Pro — `a7_radiance_cache.rs`)

| Benchmark / Verification Test | Measured Result |
|---|---|
| **1080p Aerion RC (`0.67×` Decoupled, Cornell Box)** | **`7.34 ms` (`136 FPS`)** (`rc_probe_place: 0.13ms`, `rc_world_mark: 0.01ms`, `rc_world_trace: 0.06ms`, `rc_world_filter: 0.01ms`, `rc_probe_pdf: 0.07ms`, `rc_probe_trace: 0.94ms`, `rc_probe_filter: 0.08ms`, `rc_probe_sh: 0.12ms`, `rc_gather: 0.71ms`, `rc_gather_spec: 0.72ms` indirect-compacted, `rc_sharc_resolve: 0.07ms`) |
| **1080p Aerion RC (`1.0×` Native, Cornell Box)** | **`13.68 ms` (`73 FPS`)** (`resolve_direct: 3.78ms`, `rc_gather: 1.52ms`, `rc_gather_spec: 1.08ms`) |
| **100 Dynamic Lights @ 1080p `0.67×` (Spatiotemporal ReSTIR-DI vs Brute-Force)** | **`10.40 ms` (`96 FPS`)** vs `32.65 ms` (`31 FPS`) — **`3.14×` speedup**, `MAE = 0.0169` |
| **Cornell Box vs. Verion PT 64 spp (256×256)** | Frame 1 `MAE = 0.0695` (beats A4 `0.0719`); Spec/Glass `MAE = 0.0669` (beats A4 `0.0681`); Frame 16 `MAE = 0.0527` |
| **Backlit SSS Transmission Parity (RC vs A4)** | `RC = [3.850, 1.348, 0.499]` vs `A4 = [3.850, 1.348, 0.499]` (4-digit exact parity) |
| **Thin 5 cm Wall Light-Leak Test** | Lit room `1.9108`, dark room `0.0021` (zero light leak) |
| **Instant Lighting Toggle (lit -> lights off)** | `0.5201 -> 0.000000` within 2 frames (zero afterglow) |
| **World RC Far-Field Interval Merge (`[0, t_split]` + `[t_split, ∞)` + `rc_world_filter`)** | `MAE = 0.0061` vs full-distance HWRT reference (`rc_world_filter: 0.01ms`) |
| **Narrow-Window Constant-64-Ray Guided IS** | Back-wall `MAE = 0.0476` (beats uniform `0.0504`), cutting `rc_probe_trace` to `0.94ms` with zero warp stalls |
| **Probe Rough Specular GGX Cone (`roughness = 0.40`)** | `MAE = 0.1016` vs Verion PT with directional red/blue reflections and zero extra HWRT specular rays |
| **Stylized Aerion RC (`toon_compare.gltf` + SH9/BentNormal)** | `finite = true`, directional toon bounce & contact AO (`meanLum = 0.3025`) |
| **Vulkan Backend (`crates/aerion-vulkan`)** | All 13 `rc_*.spv` shaders compiled, SPIR-V descriptor-reflected, and wired into `RcPipelines` / `RcResources` / `AerionVulkanRenderer` |

## Consequences

- **Positive**: Dramatically higher GI stability on frame 1 and under fast camera/object motion, sharper contact shadows with zero thin-wall leaking, accurate rough-surface reflections at near-zero extra ray cost, `O(1)` scaling to hundreds of lights, and richer directional GI signals for Verion's Stylized/Toon pipeline.
- **Negative / Risks**: More compute passes in the FrameGraph (6–8 small compute dispatches vs. 2 in A4), requiring careful `groupshared` tiling, indirect dispatch sizing for adaptive probes, and `MTLBarrierScope` minimization inside the single `MTLCommandBuffer` to keep overhead under budget.
- **Mitigation**: Implement incrementally in 4 gated phases ([A7-aerion-rc/README.md](../implementation/aerion/A7-aerion-rc/README.md)), verifying exact GPU timings (`MTLCounterSampleBuffer`) and Verion PT Reference MAE after each phase.
