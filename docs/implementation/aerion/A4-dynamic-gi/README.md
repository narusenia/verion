# Aerion A4: Lumen-Style Hybrid Dynamic GI & Reflections

Goal: Build a **Screen-Space Trace (near GI & SSR) + Hardware RayQuery (off-screen, behind-occluder, and glossy fallback) + World-Space Spatial Hash Grid Radiance Cache (UV-free multi-bounce GI responding immediately to deforming characters and dynamic lights)** feeding directly into A3's 2D SVGF, Joint-Bilateral Upsample, and Verion `stylize.slang`.

Prerequisites: Aerion A0–A3 complete (`aerion-core`, `aerion-metal`, `shaders/aerion/*`). Single-source Slang (ADR-0002), zero new external dependencies.

## Pipeline (A4)

```mermaid
flowchart LR
    R["resolve_direct @ Internal"] --> GI["gi_trace: Screen-Space Trace + Hardware RayQuery + Hash Cache"]
    GI --> HC["gi_cache_resolve: 262K Spatial Hash Grid Decay & Multi-Bounce Resolve"]
    GI --> T["svgf_temporal @ Internal"]
    T --> A["svgf_atrous @ Internal"]
    A --> U["upsample_lighting -> Native"]
    U --> ST["Verion stylize.slang + postprocess.slang @ Native"]
```

## Tasks

| # | Phase | Item | Status |
|---|---|---|---|
| 1 | A4 | Define `GiOptions` and World-Space Spatial Hash Grid Radiance Cache (adaptive LOD cells, 6-direction normal quantization, fixed-point atomic accumulation, temporal decay in `gi_cache_resolve.slang`) | Done |
| 2 | A4 | Implement `gi_trace.slang` (Screen-Space depth raymarch + Hardware RayQuery fallback + multi-bounce Hash Cache lookup/injection + glossy reflections + multi-bounce glass refraction/TIR + occluded-surface cache fallback) | Done |
| 3 | A4 | Integrate A4 GI into `AerionRenderer` and `verion-viewer` (instant cache response tied to `lighting_rev` + UI toggle) | Done |
| 4 | A4 | Benchmark Cornell Box multi-bounce color bleeding & glass refraction vs. Verion Reference, dynamic light/object response, 1080p A/B timings, and record ADR-0029 | Done |

## Exit Criteria

- [x] On `scenes/cornell_box.gltf`, multi-bounce red/green wall color bleeding and glass sphere refraction converge closely toward Verion Path Tracer Reference (overall MAE `0.1195 -> 0.0436`, 2.74× improvement; left ceiling `[0.248, 0.186, 0.161]` vs. Reference `[0.287, 0.217, 0.179]`; glass sphere `[0.229, 0.260, 0.206]` vs. `[0.284, 0.319, 0.241]`, MAE `0.0555`).
- [x] Spatial Hash Grid Radiance Cache adapts cleanly to moving lights and material edits with zero lingering ghosts (all lights off converges to `[0.0000, 0.0000, 0.0000]`).
- [x] Meets real-time 1080p targets (`0.67×` internal GI + SVGF -> 1080p output: Physical 10.46 ms / 96 FPS, Stylized 19.31 ms / 52 FPS), with A/B metrics recorded in ADR-0029.
