# ADR-0029: Aerion A4 Lumen-Style Hybrid Dynamic GI (Screen-Space + Hardware RayQuery + Spatial Hash Grid Radiance Cache)

- Date: 2026-12-11
- Status: Accepted
- Related: [docs/implementation/aerion/roadmap.md](../implementation/aerion/roadmap.md), [docs/implementation/aerion/A4-dynamic-gi/README.md](../implementation/aerion/A4-dynamic-gi/README.md), [ADR-0028](0028-aerion-temporal-upscaling.md)

## Context

Aerion A0–A3 established the Visibility Buffer, Hardware RayQuery direct lighting, Verion's shared Stylized PBR, and 2D-texture SVGF with decoupled upscaling. Delivering interior and character lighting close to Verion's Path Tracer Reference during real-time DCC look-dev requires multi-bounce dynamic GI and glossy reflections that immediately track un-UV-mapped meshes, deforming characters, and moving lights.

## Adopted Architecture

1. **World-Space Spatial Hash Grid Radiance Cache (`gi_cache_resolve.slang`)**:
   - 262,144 cells (`2^18`, ~20 MB total, `StorageModePrivate`) with camera-distance-adaptive LOD cell sizes, 6-axis principal normal quantization, and 4-slot linear probing.
   - Atomically accumulates fixed-point (`x1024`) indirect incident radiance `L_in(p, wi)` received at primary hit points `(p, n)` each frame, then runs `gi_cache_resolve` (**0.035–0.09 ms**) for temporal EMA resolution and stale-cell eviction.
   - At secondary hits `(q, nq)`, querying the previous frame's cache returns `albedo_q * (directIrr(q) + hashQuery(q, nq))`, delivering **energy-conserving multi-bounce GI without double counting at 1 GI ray/px**.
   - Detecting a change in `MetalRenderScene::lighting_rev` (a revision tracking light, material, and geometry edits separately from camera motion) clears the first-frame old-cache lookup and SVGF history so lighting updates immediately with zero afterglow.
2. **Hybrid Screen-Space Trace + Hardware RayQuery Fallback (`gi_trace.slang`)**:
   - Near-field bounces and glossy reflections first attempt an 8-step screen-space depth raymarch (reading current-frame direct light plus previous-frame stabilized indirect light with zero parallax lag), falling back immediately to Hardware `RayQuery` against Verion's shared TLAS on off-screen, back-face, or thickness-miss cases.
   - Traces an extra GGX reflection ray only on glossy, metallic, or clearcoated surfaces (`rough < 0.45 || metallic > 0.25 || coat > 0.1`), keeping matte surfaces at 1 diffuse GI ray/px. Pure glass and pure metal pixels (`kD <= 1e-3`) skip the unnecessary diffuse GI ray.
   - Transmissive materials (`transmission > 0`) run up to an 8-bounce `traceSpecularChain` implementing Snell's law, exact dielectric Fresnel, total internal reflection (TIR), and specular chains, reconstructing primary hit positions from FP32 depth in `albedoDepth` to prevent self-intersection. Cache misses on wall surfaces occluded behind glass from the camera are filled and populated via a 1-bounce GI fallback.
3. **Direct Coupling to A3 SVGF, Decoupled Upsampling, and Verion `stylize.slang`**:
   - `gi_trace` writes directly into internal-resolution 2D tiled `RGBA16Float` textures `texIndirectOut` / `texSpecOut`, so A3's SVGF Temporal + À-Trous + Joint-Bilateral Upsample + Verion `stylize.slang` operate with zero conversion passes.

## Measurements (Apple M4 Pro, `crates/aerion-metal/tests/a4_gi.rs`)

1. **Multi-bounce GI & glass refraction accuracy (`scenes/cornell_box.gltf`, 256x256, vs. Verion PT 64 spp reference)**:
   - Overall MAE vs. Verion Reference: Direct-Only `0.1195` -> **A4 Hybrid GI `0.0436` (2.74x improvement)**
   - Red-wall color bleed mean RGB near left ceiling: Direct-Only `[0.106, 0.101, 0.096]` -> **A4 Hybrid GI `[0.248, 0.186, 0.161]`** (Verion PT Reference: `[0.287, 0.217, 0.179]`)
   - Glass sphere region (3,508 px) mean RGB: **A4 Hybrid GI `[0.229, 0.260, 0.206]`** (Verion PT Reference: `[0.284, 0.319, 0.241]`, MAE **`0.0555`**)
2. **Dynamic lighting response (incremental update turning all lights off)**:
   - Lit mean `[0.446, 0.425, 0.367]` -> lights off **`[0.0000, 0.0000, 0.0000]`** (zero cache afterglow)
3. **1080p real-time performance (`scenes/cornell_box.gltf`, `render_scale = 0.67` -> `1920x1080` output)**:
   - **Physical Hybrid GI + Hash Cache + SVGF (2 À-Trous)**: **10.46 ms (96 FPS)** (`V:0.24 G:1.00 R:2.15 GI:2.92 HC:0.13 T:1.15 A:1.69 U:1.18`)
   - **Stylized + Outlines + Hybrid GI + Hash Cache + SVGF (1 À-Trous)**: **19.31 ms (52 FPS)** (`V:0.06 G:4.29 R:3.51 GI:2.94 HC:0.03 T:0.73 A:0.68 U:4.29 S:2.54 P:0.23`)

## Decision

Adopt the 3-tier hybrid GI architecture (Screen-Space Trace + Hardware RayQuery + World-Space Spatial Hash Grid Radiance Cache) as Aerion's standard dynamic GI foundation, enabled by default in `verion-viewer`'s Aerion mode.
