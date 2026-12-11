# ADR-0024: Rigid-Body and Deforming-Mesh Motion Blur and Acceleration Structure Spike Results

- Status: Accepted
- Date: 2026-12-11

## Context

In M8 item 7 (REQ-ACC-005, REQ-GPU-006), beyond physical camera motion blur, we need to validate via a minimal spike how to handle rigid-body transform motion blur and vertex-deforming mesh motion blur while reconciling Metal/Vulkan capability gaps with our single-source Slang shader policy (ADR-0002, REQ-GPU-007).

## Spike Results

### 1. Motion Acceleration Structure Support Across Slang 2026.21 and GPU APIs

| Layer / Backend | Motion Acceleration Structure & Time-Parameterized RayQuery Status |
|---|---|
| **Slang 2026.21 (`RayQuery`)** | `RayQuery::TraceRayInline` accepts only 4 arguments; no API to pass ray `time` exists for either Metal or SPIR-V. |
| **Metal (`objc2-metal 0.3.2` / M4 Pro)** | Supports building `MTLAccelerationStructureMotionTriangleGeometryDescriptor` (deforming BLAS) and `MTLAccelerationStructureMotionInstanceDescriptor` (rigid-body TLAS). Native MSL `intersector<..., primitive_motion, instance_motion>` performs continuous interpolated intersection for `t ∈ [0, 1]`. |
| **Vulkan (`VK_KHR_ray_query`)** | No cross-vendor motion AS extension. `VK_NV_ray_tracing_motion_blur` is NVIDIA-only and restricted to `VK_KHR_ray_tracing_pipeline`; it cannot be used with `RayQuery` in compute shaders. |

### 2. Native Metal Motion AS Measurements (`crates/verion-gpu-metal/tests/motion_blur_spike.rs`)

Built a 2-keyframe deforming BLAS (+Y vertex deformation) plus rigid-body TLAS (+X translation) on Apple M4 Pro and verified continuous intersection at `t = 0.0 / 0.5 / 1.0`:

- Static BLAS: `472 B` (2 triangles)
- 2-keyframe Motion BLAS: `856 B` (1.81x static size, 8.1 ms build)
- 2-keyframe Motion TLAS: `480 B` (3.2 ms build)
- Confirmed exact intersection with the combined rigid-body + deformation position at `t = 0.0 / 0.5 / 1.0` within `< 1e-4` error.

### 3. Portable Time-Sliced Accumulation (`--shutter-steps`) Measurements

Measured on `target/video-eval/video.gltf` (moving camera, rigid metallic and toon spheres, morph-deforming pillar, moving point light; 512x384, 64 spp, Reference mode) by partitioning the shutter interval `[t - shutter/2, t + shutter/2]` into `N` stratified time slices accumulated into the same frame:

| Condition | `gpu_s` | `render_s` (incl. AS rebuild) | `gpu_peak_bytes` |
|---|---:|---:|---:|
| No shutter (64 spp) | 0.215 s | 0.227 s | 31.90 MB |
| `--shutter 1.0 --shutter-steps 16` (64 spp) | 0.216 s (+0.5%) | 0.248 s (+21 ms) | 31.95 MB (+49 KB) |

## Decision

1. **Adopt stratified time-sliced accumulation (`--shutter-steps`, default 8) as the default motion blur method for rigid bodies, deformations, and moving lights.**
   - Preserves single-source Slang shaders (ADR-0002) and exact Metal/Vulkan image parity (REQ-GPU-007) while handling rigid-body transforms, vertex deformation, moving light shadows, and camera motion physically in Reference mode.
   - Adds virtually zero extra VRAM and reuses the existing incremental update path (`renderer.update`) directly.
   - Per M5/M8 acceptance criteria, automatically fall back (disable) ReSTIR and temporal accumulation whenever `shutter > 0`.
2. **Retain per-ray continuous shutter interpolation (`params[86..98]`) for camera-only interactive motion blur (Viewer / single frame).**
3. **Keep native Metal Motion AS out of the production path for now** (validated in `tests/motion_blur_spike.rs`) until Slang adds `RayQuery` motion support or Vulkan gains a cross-vendor motion extension. Re-evaluate as a Metal-only optimization only if discrete time-slice stepping becomes problematic at very low spp on fast-moving scenes.
