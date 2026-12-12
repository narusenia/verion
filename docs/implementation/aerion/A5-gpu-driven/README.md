# Aerion A5: GPU-Driven Scaling (Indirect Draw, Frustum/Hi-Z Culling, Adaptive Quality) + Vulkan Backend

Goal:
- **Part 1 (macOS / Metal first, shared core)**: Implement GPU-driven Compute Frustum & Hi-Z Occlusion Culling emitting 20-byte `MTLDrawIndexedPrimitivesIndirectArguments` (layout-compatible with Vulkan `VkDrawIndexedIndirectCommand`) plus a frame-budget `AdaptiveQualityScheduler` to hold 1080p 60 FPS under large instance counts.
- **Part 2 (RTX 3080 / Windows & Linux)**: Compile the same Slang shaders to SPIR-V and run A1–A5 in `crates/aerion-vulkan`, verifying Metal parity and performance.

Prerequisites: Aerion A0–A4 and A6 complete.

## Pipeline (A5 Part 1)

```mermaid
flowchart LR
    C["cull_indirect: Frustum 6-Plane + Prev-Frame Hi-Z Occlusion"] --> V["visibility: GPU Indirect Draw"]
    V --> HZ["hiz_downsample: R32Float Max-Depth Mip Pyramid"]
    V --> R["resolve_direct + gi_trace + SVGF + upsample_lighting"]
    R --> AQ["AdaptiveQualityScheduler: EMA Frame Time -> Scale / A-Trous"]
```

## Tasks

| # | Phase | Item | Status |
|---|---|---|---|
| 1 | A5 Part 1 | `aerion-core`: `InstanceBounds`, `CullStats`, `CameraMatrices::frustum_planes`, `AdaptiveQualityOptions`, `AdaptiveQualityScheduler`, plus unit tests | Done |
| 2 | A5 Part 1 | `shaders/aerion/cull_indirect.slang` and `hiz_downsample.slang` (6-plane frustum + previous-frame Hi-Z depth pyramid occlusion culling writing 20 B indirect draw args) | Done |
| 3 | A5 Part 1 | `MetalRenderScene` (world AABBs & GPU DrawItem sync), `AerionRenderer` (Indirect Draw, Hi-Z build, cull stats), and `verion-viewer` (Auto 60 FPS Quality UI) | Done |
| 4 | A5 Part 1 | `a5_culling.rs` verification (500-instance frustum culling MAE=0, 200-instance Hi-Z occlusion culling MAE=0, 1,000-instance 1080p load test) | Done |
| 5 | A5 Part 2 | `crates/aerion-vulkan` (SPIR-V 1.5 pipeline, `VulkanGraphExecutor`, `VulkanRenderScene`, `AerionRenderer`, frontend wiring, and GPU parity tests; design: [vulkan-design.md](vulkan-design.md)) | Implemented (ready for Vulkan RT GPU test) |

## Exit Criteria (A5 Part 1)

- [x] Out-of-frustum culling across 500 instances runs in GPU Compute matching unculled output with **MAE `0.000000`** (`frustum_culled=260/500`, `0.009 ms`).
- [x] Previous-frame Hi-Z occlusion culling discards 200 occluded instances behind an occluder wall matching unculled output with **MAE `0.000000`** (`hiz_culled=200/200`, `visible=1/201`).
- [x] `AdaptiveQualityScheduler` steps down `render_scale` / `atrous_iterations` when exceeding the 60 FPS (16.67 ms) budget and smoothly recovers when headroom returns.
- [x] 1,000-instance 1080p scene renders stably well inside real-time budget (**7.98 ms / 125 FPS**; `cull_indirect 0.01 ms`, `visibility 0.08 ms`, `hiz_downsample 0.17 ms`).
