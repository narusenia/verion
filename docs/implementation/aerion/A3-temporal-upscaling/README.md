# Aerion A3: Split Temporal Stabilization (SVGF) + Internal-Resolution Upscaling

Goal: Implement and benchmark a split-resolution pipeline that stabilizes only lighting components (`directDiffuse`, `indirectDiffuse`, `specular`, `LightingAovs`) at **internal resolution via Motion-Vector reprojection + variance clamping + Edge-Avoiding À-Trous filtering**, then **Joint-Bilateral upsamples to native output resolution before running Verion's shared `stylize.slang` and `postprocess.slang`**.

Prerequisites: Aerion A0–A2 complete (`aerion-core`, `aerion-metal`, `shaders/aerion/{vbuffer,resolve_direct}.slang`). Implemented purely in cross-backend Slang shaders with zero new external crates (ADR-0002, ADR-0028).

## Pipeline (A3)

```mermaid
flowchart LR
    V["Raster V-Buffer @ Native"] --> G["G-Buffer Resolve @ Native"]
    V --> R["Direct RT Resolve @ Internal"]
    R --> T["SVGF Temporal Reprojection + Log-Radiance Clamp @ Internal"]
    T --> A["Edge-Avoiding A-Trous Filter @ Internal"]
    A --> U["Joint-Bilateral Lighting Upsample -> Native"]
    G --> U
    U --> ST["Verion stylize.slang + postprocess.slang @ Native"]
```

## Tasks

| # | Phase | Item | Status |
|---|---|---|---|
| 1 | A3 | Halton(2, 3) sub-pixel jitter reconciled with unjittered Motion Vectors (`aerion-core`, `vbuffer.slang`, `resolve_direct.slang`) | Done |
| 2 | A3 | SVGF spatiotemporal stabilization passes (`svgf_temporal.slang`: normal/depth/ID disocclusion rejection + 3×3 log-radiance clamp + luminance moments; `svgf_atrous.slang`: variance-guided Edge-Avoiding À-Trous) | Done |
| 3 | A3 | Split-resolution pipeline (native G-Buffer Resolve + `upsample_lighting.slang` Joint-Bilateral upsample -> native `stylize.slang` / `postprocess.slang`) | Done |
| 4 | A3 | Wire Aerion Temporal / Render Scale UI into `verion-viewer`, benchmark at 1080p (Native vs. 0.67× upscale, Temporal OFF vs. ON, toon/outline preservation), and record ADR-0028 | Done |

## Exit Criteria

- [x] SVGF Temporal + À-Trous dramatically reduces inter-frame noise and flicker on moving cameras and area lights (Cornell Box: 39.6× reduction) without ghosting (motion MAE 0.0128).
- [x] `render_scale = 0.67` (720p lighting -> 1080p native Stylize/Outline) sustains >= 60 FPS @ 1080p (15.86 ms / 63 FPS) while keeping toon edges and outlines crisp at native resolution (MAE 0.0009, 100% ID parity).
- [x] A/B benchmarks and MetalFX comparison rationale recorded in ADR-0028; `mise run check` passes.
