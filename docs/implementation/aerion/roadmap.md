# Aerion Roadmap (Real-Time Hybrid / Dynamic GI Engine for DCC)

The confirmed milestone plan for **Aerion**, the real-time hybrid renderer paired with Verion (high-quality GPU path tracer), agreed upon during the 2026-12-11 `/grill-me` design review (originally outlined in the early Aerion architecture draft).

## Positioning & Confirmed Architecture

- **Primary role & vision**: Verion's companion **real-time look-dev / viewport IPR engine for DCCs**—ultimately a **DCC-focused Unreal Engine Lumen-class dynamic GI + Stylized PBR engine** (large dynamic instance counts, instant response to character deformation and moving lights, 1080p 60 FPS). No game ECS, physics engine, or scripting layer; strictly focused on rendering and scene-sync quality and speed.
- **Repository layout**: Co-located in the same Cargo workspace under `crates/aerion-*` during early phases (A0–A3) to share `verion-scene`, `verion-render-io`, `shaders/stylize.slang`, and `shaders/postprocess.slang` directly, while preserving loosely coupled boundaries (a GPU-driven `RenderScene`) for potential future separation.
- **GPU backend & shaders**: Shares Verion's **single-source Slang (ADR-0002) + Native Metal (`objc2-metal`) first -> Native Vulkan (`ash`) second (ADR-0001)** strategy. **Assumes Hardware RT GPUs (Apple M3+ / Vulkan RT / RTX class)** as the baseline target.
- **Primary visibility**: **Visibility Buffer** (rasterizing only Depth + `uint64_t (instanceId, primId)` followed by Compute Resolve). Unpacks Normal, Albedo, UV, FaceSDF, Tangent, and Motion Vector directly from the exact same vertex, instance, material, and `TexHeap` buffers as Verion, naturally bridging into GPU-driven Indirect Draw and Meshlets.
- **Direct lighting & shadows**: **Hardware RayQuery Shadows** (plus Clustered Lighting / future ReSTIR DI). Eliminates shadow-map acne and cascade seams so toon shadow boundaries match Verion Reference.
- **Dynamic GI (Lumen-style core)**: **Screen-Space Hi-Z Trace + Hardware RayQuery + World-Space Spatial Hash Grid Radiance Cache**. Requires no precomputed UVs, handles deforming characters and live DCC edits immediately, and runs multi-bounce GI at 1 ray/px within 60 FPS.
- **Stylized PBR × Temporal / Upscaling**: **Split-resolution pipeline**—stabilize and denoise lighting components (Diffuse / GI / Shadow) temporally at internal resolution, then run Verion's shared `shaders/stylize.slang` (Toon / FaceShadow / HairHighlight), outlines, and post-processing at native output resolution (matching Verion's Input Stage design to keep toon edges and outlines razor sharp).

## Assets Directly Reused from Verion

| Asset | Existing Verion Crate / Shader | Role in Aerion |
|---|---|---|
| Scene / Material / Animation IR | `verion-scene`, `verion-render-io` | Mesh, Instance, Transform, Morph, Camera, Light, Stylization layers, `Changes` incremental sync |
| RT Acceleration Structures & Textures | `verion-gpu-metal::{accel, texture}`, `verion-gpu-vulkan::{accel, texture}` | BLAS/TLAS for Hardware RayQuery, `TexHeap` (`Texture2D` + mipmaps) |
| GPU Stylization & PostProcess | `shaders/stylize.slang`, `shaders/postprocess.slang`, `verion-gpu::stylize` | ToonRamp, ShadowPalette, FaceShadow, HairHighlight, smooth outlines, bloom, chromatic aberration, tone mapping |
| DCC Frontends & Video Eval Harness | `verion-py`, `verion-capi`, `plugins/blender`, `scripts/eval_video.sh` | Viewer / Blender engine switching, look parity vs. Verion Reference, temporal stability measurement |

## Milestones (`A0`–`A6`)

| Phase | Scope | Exit Criteria (Measured) | Status |
|---|---|---|---|
| **A0** (Foundation & Render Graph) | `crates/aerion-core` / `crates/aerion-metal` boundaries, Pass DAG Frame Graph with GPU timestamp profiling, GPU-driven `RenderScene` sync from `verion-scene` / `Changes` | Empty scene + Cornell Box run at >= 120 FPS @ 1080p with per-pass GPU timings | Done |
| **A1** (MVP 1: V-Buffer + RT Direct Lighting) | Metal Rasterizer Visibility Buffer (Depth + Instance/Prim ID), Compute Resolve (attributes, Motion Vectors, analytic mip derivatives), Hardware RayQuery direct lighting/shadows + Clustered Lights | `video.gltf` and Cornell Box render direct lighting + crisp shadows stably at 1080p 60 FPS (< 16.67 ms) | Done |
| **A2** (MVP 2: Shared Verion Stylized PBR) | Output `LightingAovs` from V-Buffer Compute Resolve and connect directly to Verion's `shaders/stylize.slang` / `postprocess.slang`; add `Verion PT / Aerion` toggle in `verion-viewer` | Primary look (Toon, FaceShadow, HairHighlight, Outlines) matches Verion Stylized on the same glTF while sustaining 1080p 60 FPS | Done |
| **A3** (Split Temporal Stabilization + Upscaling) | Halton jitter, Motion-Vector spatiotemporal stabilization (SVGF) on lighting components (Diffuse/GI/Shadow) -> native-resolution Stylization + outlines; A/B evaluation vs. MetalFX Spatial/Temporal Upscaler | Moving camera and deforming characters meet `video_eval` flicker criteria at 1080p output with zero bleeding of toon edges or outlines | Done |
| **A4** (Lumen-Style Hybrid Dynamic GI & Reflections) | Screen-Space Hi-Z Trace (near GI / SSR) + Hardware RayQuery (off-screen, glossy, behind-occluder, multi-bounce glass refraction) + World-Space Spatial Hash Grid Radiance Cache + short-range multi-bounce GTAO / Specular Occlusion | Indirect illumination and reflections on interiors, moving lights, and deforming characters approach Verion Reference at 1080p 60 FPS (30 FPS on heavy scenes); A/B metrics recorded in ADR | Done |
| **A5** (Vulkan Backend + GPU-Driven Scaling) | Part 1: GPU-driven Indirect Draw, Frustum & Hi-Z Occlusion Culling, frame-budget `AdaptiveQualityScheduler`. Part 2: `crates/aerion-vulkan` (Windows/Linux Vulkan 1.2) from the same Slang shaders, wired into Viewer / Python / C-API | Meets frame budget at high instance counts (1,000 instances @ 1080p in 7.84 ms / 128 FPS); `aerion-vulkan` compiled, wired, and verified via SPIR-V reflection + `a1`–`a5` GPU parity tests | Part 1 Done; Part 2 Implemented (awaiting RTX GPU run) |
| **A6** (DCC Integration & Verion Round-Trip) | Blender viewport / IPR integration (Aerion during edits -> automatic handoff to Verion PT when idle / F12 final), unified C API, thin-lens Bokeh DoF, cinematic post-process, FXAA 3.11, multi-layer transparency, SSS, Beer-Lambert water absorption, 3D vertex displacement | Verified look parity with EEVEE / Cycles and round-trip workflow on Blender 4.5 / 5.2 with production splash scene (`splash32.blend`) | Done |
| **A7** (Aerion RC: Next-Gen Radiance Cache GI) | Adaptive Screen Probes (`16×16` + `8×8` edges, `8×8` oct) + Radiance-Cascades-style near/far World Directional Radiance Cache merge (`rc_world_filter`) + cardless SHaRC v2 directional hash cache + constant-64-ray idle-lane CDF guided IS + RayQuery-free vectorized SH9 `rc_gather` + indirect tile-compacted HWRT `rc_gather_spec` + backlit SSS/IES parity + full spatiotemporal ReSTIR-DI (`rc_restir_init` + `rc_restir_spatial` Pairwise MIS) + Stylized SH9/BentNormal + full `aerion-vulkan` backend ([ADR-0030](../../adr/0030-aerion-rc-radiance-architecture.md), [A7-aerion-rc/README.md](A7-aerion-rc/README.md)) | 1080p `0.67×` Cornell `7.34 ms` (136 FPS), Native `1.0×` `13.68 ms` (73 FPS); 100 dynamic lights `10.40 ms` (96 FPS, `3.14×` speedup, `MAE = 0.0169`); backlit SSS matches A4 to 4 digits; thin-wall leak `0.0021`; instant lighting flush `0.000000`; all 10 Metal GPU tests pass + `aerion-vulkan` host & SPIR-V wired | Done (Metal verified; Vulkan implemented) |
| **Research** | Meshlet / Mesh Shader pipeline, hybrid heterogeneous volumes | Adopt only features showing measured net gains within the 1080p 60 FPS budget | Not Started |

## Execution Order (Confirmed 2026-12-11)

1. Author the Verion rendering techniques guide (`docs/guide/rendering-techniques.md`).
2. Complete remaining macOS tasks for Verion M8 (Viewer Temporal, Blender sequences, final M8 evaluation ADR, update `REQ-ACC-002` / `004`).
3. Execute **Aerion `A0`–`A2` (MVP)** (details: [A0-A2-mvp/README.md](A0-A2-mvp/README.md)).
