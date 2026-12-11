# ADR-0028: Aerion A3 Decoupled Temporal Stabilization (SVGF) and Internal-Resolution Upscaling Design

- Date: 2026-12-11
- Status: Accepted
- Related: [docs/implementation/aerion/roadmap.md](../implementation/aerion/roadmap.md), [docs/implementation/aerion/A3-temporal-upscaling/README.md](../implementation/aerion/A3-temporal-upscaling/README.md)

## Context

In Aerion A0–A2, we connected the Raster Visibility Buffer, Hardware RayQuery direct lighting, and Verion's shared `shaders/stylize.slang` / `postprocess.slang` running at 1080p 110 FPS. However, low-spp area-light shadows and the upcoming 1 ray/px dynamic GI in A4 exhibit inter-frame noise and flicker. Maintaining 1080p 60 FPS on heavier scenes and with GI enabled also requires internal-resolution scaling.

## Options Considered

1. **Option A (Apply MetalFX Temporal Upscaler to Final RGB)**
   - Insert MetalFX downstream of `stylize.slang` and `postprocess.slang`.
   - Drawbacks: (1) requires extra Metal-only dependencies such as `objc2-metal-fx` (diverging from Vulkan), and (2) temporal reprojection and upscaling after crisp outlines and hard toon ramp boundaries blurs and ghosts anime-style lines.
2. **Option B (Single-Source Slang 2D-Texture SVGF + Native V-Buffer Decoupled Joint-Bilateral Upsample -> Native Stylize/Outline)**
   - Always run V-Buffer (0.07 ms), G-Buffer, `stylize.slang`, and `postprocess.slang` at native output resolution.
   - Stabilize only the lighting components (`Direct` / `Indirect` / `Specular` + `Moments`) at internal resolution (`render_scale ∈ [0.5, 1.0]`) on tiled 2D `RGBA16Float` textures via SVGF (Motion-Vector reprojection + normal/depth/ID disocclusion rejection + log-radiance 3x3 variance clamping + edge-avoiding À-Trous), then perform a Joint-Bilateral upsample guided by the native-resolution G-Buffer before feeding `stylize.slang` and `postprocess.slang`.

## Measurements (Apple M4 Pro, `crates/aerion-metal/tests/a3_temporal.rs`)

1. **Temporal stability (`scenes/cornell_box.gltf`, 256x256, 2 area-light samples)**:
   - Inter-frame flicker with Temporal OFF: `0.01707`
   - With SVGF Temporal + À-Trous ON: `0.00043` (**39.6x reduction**)
   - MAE vs. unstabilized reference under camera motion: `0.0128` (no ghosting)
2. **Memory-layout optimization impact (`scenes/toon_compare.gltf`, 1080p Stylized + SVGF)**:
   - Initial direct filtering on a 65-float AoS buffer: Native 1080p **46.22 ms (22 FPS)** / 0.67x->1080p **37.10 ms (27 FPS)** (dominated by cache-line amplification from the 260 B stride).
   - **After moving to 2D tiled `RGBA16Float` textures + `StorageModePrivate` + dedicated `resolve_gbuffer` + inactive light-slot skipping**:
     - Native 1080p (`1.0x`): **16.02 ms (62 FPS)** (`V:0.07 R:6.04 T:1.84 A:1.61 U:3.05 S:2.75 P:0.67`)
     - Decoupled `0.67x->1080p` (`1280x720` lighting -> `1920x1080` Stylize/Outline): **15.86 ms (63 FPS)** (`V:0.07 G:3.49 R:3.26 T:0.85 A:0.73 U:3.99 S:2.79 P:0.68`)
     - Visual delta vs. Native: **`MAE = 0.0009`**, native `object_id` / `material_id` **100% identical** (zero blurring of outlines or toon boundaries).

## Decision

**Adopt Option B (Slang 2D-texture SVGF + decoupled Joint-Bilateral upsampling).**

- Adds no external crates and runs the identical Slang shaders unmodified on the upcoming A5 Vulkan backend.
- Using 2D tiled `RGBA16Float` textures keeps full SVGF (Temporal + À-Trous) at **1.58 ms** at 720p and **3.45 ms** at 1080p, directly serving as the denoising backbone for A4's 1 ray/px dynamic GI.
- Defer MetalFX evaluation to a future Research item if a dedicated photoreal mode ever requires ultra-aggressive upscaling (< 0.5x).
