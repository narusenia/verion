# ADR-0030: Aerion RC (Radiance) — Adaptive Screen Probes, Cascade-Merged World Radiance Cache, and Guided Real-Time GI

- Date: 2026-12-25
- Status: Proposed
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
4. **Radiance-Guided Importance Sampling + Visibility-Aware Spatial Probe Reuse**
   - Builds an `8×8` octahedral importance PDF per probe from `BRDF(wo) × WorldRC` (or previous-frame probe radiance), concentrating 2×2 / 4×4 supersampled rays onto bright openings and small emitters while coarsening dark directions.
   - Runs a **3×3 Visibility-Aware Spatial Probe Filter** with hit-point parallax reprojection (`dir' = normalize(hitPos_neighbor - probePos_center)`) and plane-distance rejection, delivering **~300–500 effective rays per probe** on frame 1 with minimal temporal lag and zero light leakage.
   - Convolves each filtered probe into **L2 SH (9 RGB coefficients) + Bent Normal (directional AO)** for crisp, noise-free full-resolution bilateral interpolation.
5. **Rough Specular Probe Routing, Many-Light ReSTIR-DI, and Native Stylized Integration**
   - **Specular routing**: Sharp reflections & glass (`roughness < 0.25`, mirrors, water, dispersive glass) keep A4's exact HWRT Hit Lighting + 8-bounce `traceSpecularChain`. Medium-rough surfaces (`0.25 <= roughness < 0.70`) gather GGX cone reflections directly from the filtered Screen Probe octahedral atlas at near-zero extra ray cost.
   - **Many-light scaling**: Replaces the linear punctual light loop with screen-space **ReSTIR-DI (MegaLights-style RIS + spatiotemporal visibility reuse)** in direct lighting and light-grid / alias sampling at secondary bounces for `O(1)` cost up to hundreds of dynamic lights.
   - **Stylized / Toon integration**: Feeds the Screen Probe's **L2 SH9, Dominant Indirect Direction, and Bent Normal** directly into `LightingAovs` and `stylize_core.slang`, enabling flicker-free directional bounce shading, colored anime rim fills, and crisp contact shadows.

## Compatibility & Mode Selection

- **Coexistence with A4**: Expose `GiAlgorithm::HashSvgf` (existing A4 pipeline) and `GiAlgorithm::RadianceCache` (Aerion RC) in `aerion_core::GiOptions`, allowing direct A/B benchmarking (MAE vs. Verion PT Reference and per-pass GPU timestamps) throughout Phases 1–4. Once Phase 3 meets all quality and latency gates, `RadianceCache` becomes the default Aerion GI mode.
- **Single-source Slang (ADR-0002) & Metal-first / Vulkan-second (ADR-0001)**: All Aerion RC passes (`shaders/aerion/rc_*.slang`) use standard Slang Compute + `RayQuery` + `groupshared` with zero vendor-locked extensions so both `aerion-metal` and `aerion-vulkan` compile from identical shader source.
- **Physical vs. Reference separation**: Aerion RC never runs in Verion `Mode::Reference`; Verion PT Reference remains the ground-truth oracle for automated MAE verification.

## Quantitative Targets (1920×1080, Apple M4 Pro)

| Metric | A4 Baseline (`HashSvgf`, `0.67×`) | Aerion RC Target (`1.0×` Native / `0.75×`) |
|---|---:|---:|
| **GI Subsystem GPU Time** (all RC passes combined) | `~3.05 ms` (GI + HC) + `2.84 ms` SVGF = `5.89 ms` | **`<= 3.5 ms` total** (GI + Filter + Gather + Light Polish) |
| **Total Frame GPU Time** (1080p Physical Cornell / Interior) | `9.87 ms` (101 FPS) | **`<= 8.5 ms` (>= 115 FPS)** on Cornell; **`<= 16.0 ms` (>= 60 FPS)** on complex multi-light interior |
| **Cornell Box MAE vs. Verion PT 64 spp** | `0.0418` | **`<= 0.025`** (multi-bounce + guided sampling) |
| **Narrow-Window / Small-Emitter Scene MAE (Frame 4)** | High blotch noise | **>= 2.5× lower MAE & >= 4× lower temporal flicker** |
| **100 Dynamic Lights Frame Time** | Scales linearly (`O(L)`) | **`O(1)`** (< 1.5 ms overhead vs. 4-light scene) |
| **Additional Persistent VRAM (1080p)** | `~20 MB` (Hash Cache) | **`<= 48 MB`** total (Probe Atlas + WRC + SHaRC v2 + Reservoirs) |

## Consequences

- **Positive**: Dramatically higher GI stability on frame 1 and under fast camera/object motion, sharper contact shadows with zero thin-wall leaking, accurate rough-surface reflections at near-zero extra ray cost, `O(1)` scaling to hundreds of lights, and richer directional GI signals for Verion's Stylized/Toon pipeline.
- **Negative / Risks**: More compute passes in the FrameGraph (6–8 small compute dispatches vs. 2 in A4), requiring careful `groupshared` tiling, indirect dispatch sizing for adaptive probes, and `MTLBarrierScope` minimization inside the single `MTLCommandBuffer` to keep overhead under budget.
- **Mitigation**: Implement incrementally in 4 gated phases ([A7-aerion-rc/README.md](../implementation/aerion/A7-aerion-rc/README.md)), verifying exact GPU timings (`MTLCounterSampleBuffer`) and Verion PT Reference MAE after each phase.
