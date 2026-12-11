# Aerion A0–A2 (MVP): Metal Visibility Buffer + RT Direct Lighting + Shared Verion Stylized PBR

Goal: Directly reuse Verion's `Scene` / `Material` / `Stylization` IR, BLAS/TLAS, `TexHeap`, and `shaders/stylize.slang` to achieve 1080p 60 FPS real-time rendering via **Visibility Buffer (Raster) + Hardware RayQuery Direct Shadows + Shared Verion Stylized PBR**.

Prerequisites: Verion M1–M8 (`verion-scene`, `verion-gpu-metal`, `shaders/stylize.slang`, `shaders/postprocess.slang`, `verion-viewer`). Policies: Metal first (ADR-0001), single-source Slang (ADR-0002), hardware-RT GPU baseline (M3+ / Vulkan RT).

## Pipeline (A0–A2)

```mermaid
flowchart LR
    S["Verion Scene + Changes"] --> R["RenderScene GPU Tables + BLAS/TLAS"]
    R --> V["Raster Visibility Buffer: Depth + InstanceID/PrimID"]
    V --> G["Compute Resolve: G-Buffer + Motion Vector + RayQuery Direct Shadows"]
    G --> L["LightingAovs + G-Buffer"]
    L --> ST["Verion shaders/stylize.slang + postprocess.slang"]
    ST --> P["Present in Viewer / Viewport"]
```

## Tasks

| # | Phase | Item | Status |
|---|---|---|---|
| 1 | A0 | `crates/aerion-core` / `crates/aerion-metal` scaffolding and Render Graph (Pass DAG, resource lifetimes, GPU timestamp profiling) | Done |
| 2 | A0 | `RenderScene` synchronization from Verion `Scene` / `Changes` (shared incremental updates for vertices, indices, instances, materials, `TexHeap`, and BLAS/TLAS) | Done |
| 3 | A1 | Raster Visibility Buffer pass (combined depth prepass writing `instanceId, primId` to `R32G32_UINT` with backface culling and alpha testing) | Done |
| 4 | A1 | Compute Resolve pass (Slang: barycentrics, screen-space analytic mip derivatives, Normal / Albedo / Roughness / Metallic / UV / FaceSDF / Tangent / Motion Vector unpacking) | Done |
| 5 | A1 | Hardware RayQuery direct lighting & shadows + Clustered Light evaluation (Point / Directional / Area / HDRI environment lighting; acne-free shadows matching Verion boundaries) | Done |
| 6 | A2 | Output `LightingAovs` (`direct_diffuse`, `indirect_diffuse`, `specular`, `light_u[4]`, `light_s[4]`) and connect directly to Verion's `shaders/stylize.slang` and `postprocess.slang` | Done |
| 7 | A2 | Add `Verion PT` / `Aerion` engine toggle to `verion-viewer` and verify 1080p 60 FPS plus Verion Stylized look parity | Done |

## Exit Criteria

- [x] `scenes/cornell_box.gltf` and `toon_compare.gltf` (Toon + Specular Band + Rim + Outline) render at >= 60 FPS @ 1080p on Apple M4 Pro (GPU time < 16.67 ms; measured 9.12 ms / 110 FPS).
- [x] Per-pass GPU timings (`visibility`, `resolve_direct`, `stylize`, `postprocess`) are measured and displayed.
- [x] Direct lighting, toon bands, and outlines match Verion Stylized on identical glTF scenes (`toon_compare.gltf` MAE 0.0015) with instant toggling in Viewer.
