# ADR-0014: Keep Megakernel as the Default on Metal and Retain Wavefront as an Option

- Status: Accepted
- Date: 2026-11-06

## Context

REQ-GPU-005 requires implementing Wavefront path tracing with queue compaction and deciding whether to adopt it based on quantitative comparison against Megakernel. ADR-0010 deferred setting absolute speed targets until after this comparison.

In M3, path-tracing logic was factored into shared functions invoked by both integrators, and Wavefront (two stages: `extend` and `shade`, SoA path state, atomic queue compaction, indirect dispatch) was implemented. Output images are bit-identical to Megakernel across all scenes.

## Comparison

Apple M5, 1024x768, 256 spp (table in `docs/implementation/M3-wavefront/README.md`):

- Wavefront is 1.13x–1.70x slower. The gap shrinks on heavy scenes (glass, HDRI) and widens on lightweight scenes (`cube`) and state-heavy Stylized scenes (Lighting AOVs).
- The main overhead is reading and writing path state (proportional to resolution). Omitting depth-0 state and packing state into 16 words narrowed the slowdown from 1.5x–4.4x. SIMD-wide atomics showed no benefit.
- Apple GPUs lack SER (Shader Execution Reordering), reducing Wavefront's advantage in mitigating Megakernel control-flow divergence. Low material diversity in test scenes also works against Wavefront.

## Decision

- Keep Megakernel as the default on Metal.
- Retain Wavefront as `Integrator::Wavefront` (maintenance cost is low since both share the same code) and re-evaluate at these points:
  - M4: Vulkan (RTX 3080), comparing with SER.
  - M5+: When features operate across batches of paths between stages (such as ReSTIR or NRC), where stage separation pays off directly.
  - Production-like scenes with many material types (M6 Blender integration), where material sorting can be tested.
- Do not set absolute speed targets (resolving ADR-0010's deferral). Rationale: for an offline/progressive renderer, raw throughput is largely hardware-bound and the comparison revealed no major structural headroom. Instead, maintain the 10% regression gate against per-machine, per-power-mode baselines (`benchmarks/baseline/`), and express speed goals relatively as "time to equal quality" in M5 (REQ-PERF-005 and M5 exit criteria).

## Consequences

- Separating trace vs. shade timings (REQ-GPU-004) is obtained via Wavefront's per-stage timing (`--stage-timing`); Megakernel does not provide split timings.
- Addendum (2026-11-06, ADR-0015): Running up to 8 samples per thread in Megakernel sped it up by 7–37%, widening the gap over Wavefront to 1.25x–2.71x. The default remains unchanged.
- Wavefront state and queues consume ~69 MB at 1024x768 (~120 MB with Lighting AOVs). Queue capacity is fixed to pixel count (1 path per pixel); running multiple samples per wave was not adopted due to write contention on the same pixel.
- Addendum (2026-11-06, M4): Compared Megakernel vs. Wavefront on RTX 3080 (Vulkan, 1024x768, 256 spp, minimum GPU time of 3 runs): `cube` 0.0125 s vs. 0.0525 s, `Cornell` 0.285 s vs. 0.512 s, `glass` 0.514 s vs. 0.514 s, `showcase` 0.126 s vs. 0.290 s, `toon` (Stylized) 0.395 s vs. 0.781 s. Glass is tied; elsewhere Wavefront is 1.8x–4.2x slower. Images are bit-identical within Vulkan. The default remains unchanged.
- Addendum (2026-11-06, M4 SER): While RTX 3080 exposes `VK_EXT_ray_tracing_invocation_reorder`, `rayTracingInvocationReorderReorderingHint` is `NONE`, so `ReorderThread` performs no reordering on Ampere. Thus SER cannot be measured on this hardware. A raygen Megakernel variant (branch `experiment/ser-raygen`, Slang `HitObject` and `ReorderThread`) triggered a driver 616.92 TDR (`ERROR_DEVICE_LOST`) whenever NEE was enabled — persisting across ray-query/HitObject, optimization level, stack size, and scene changes — while the identical code works in compute. Revisit SER on a GPU whose reorder hint is not `NONE` (Ada or newer). In `slangc` 2026.21, `HitObject.GetRayTCurrent` is unavailable for SPIR-V, so the branch recomputes hit distance from the triangle plane.
