# M3: Wavefront Path Tracing and Queue Compaction

Goal: Implement a Wavefront integrator producing bit-identical output to Megakernel, benchmark performance, and decide adoption.
Dependencies: M1 (path tracer), M2 (Lighting AOVs). Policies: ADR-0010 / 0014.

| # | Item | REQ | Status |
|---|------|-----|--------|
| 1 | Factor path-tracing stages into shared functions (generate, closest-hit, shade, terminate) so Megakernel and Wavefront share code and RNG streams | REQ-GPU-005 | Done (`shaders/include/pt_core.slang`; Megakernel matches pre-refactor bit-for-bit with identical performance measured in interleaved runs) |
| 2 | Path State SoA and queues | REQ-GPU-005 | Done (`shaders/include/wf_state.slang`; 16 words/path [33 words with Lighting AOVs]. Depth 0 skips state storage and regenerates camera rays from pixel coordinates [cheaper than memory round-trip]. ~69 MB at 1024×768) |
| 3 | Queue Compaction and indirect dispatch | REQ-GPU-005 | Done (`shade` atomically compacts surviving paths into the next depth's queue; `wf_args` computes GPU dispatch dimensions from queue length with zero CPU stalls between depths. SIMD-aggregated atomics showed no speedup and were dropped) |
| 4 | Image equivalence | REQ-GPU-005 | Done (bit-identical to Megakernel across all scenes [`exr_diff` PSNR ∞], including Lighting AOVs and Stylized) |
| 5 | Performance comparison across scene scales | REQ-GPU-005 | Done (`scripts/bench_integrators.sh`; table below) |
| 6 | Separate trace / shade timing | REQ-GPU-004 | Done (`render-cli --integrator wavefront --stage-timing` logs `extend_s` and `shade_s` in metrics; splitting command buffers per stage adds ~10% total overhead) |
| 7 | Memory Budget usage metrics | REQ-PERF-006 | Done (Step 2: `MetalContext::memory()` and metrics fields `gpu_budget_bytes`, `gpu_peak_bytes`, `upload_bytes`, `wavefront_bytes`. No behavioral change; peak measured at stage boundaries) |
| 8 | Adoption decision | REQ-GPU-005 | Done (ADR-0014: keep Megakernel as Metal default; retain Wavefront as an option for M4 Vulkan SER evaluation and future multi-stage separation) |
| 9 | Viewer and CLI switcher | (Auxiliary) | Done (`render-cli --integrator`, Viewer Render panel "integrator" selector) |
| 10 | Per-pixel Adaptive Sampling | REQ-ACC-007 | Done (ADR-0015; convergence test in `pt_core.slang::pixelActive`. Wavefront builds the depth-0 queue in `wf_select`, Megakernel early-returns on converged pixels—bit-identical between both. Wired to `render-cli --adaptive`, EXR `SampleCount`, and Viewer Render panel / Samples view) |
| 11 | Equal-time comparison vs. uniform sampling | REQ-ACC-007 | Done (`scripts/eval_adaptive.sh`: +2.2 dB PSNR on sky-heavy scenes, -1.0 dB on uniform `cornell_box`; default OFF) |
| 12 | Multi-sample-per-thread Megakernel | REQ-GPU-005 | Done (processes up to 8 consecutive samples per thread; identical output, 7–37% faster; re-measured in table below) |

## Speed Comparison (2026-11-06, Apple M5, AC Power, 1024×768, 256 spp, min of 3 runs)

| Scene | Triangles | Lighting | Megakernel (s) | Wavefront (s) | Ratio |
|---|---|---|---|---|---|
| cube | 14 | Uniform sky | 0.173 | 0.294 | 1.70× |
| cornell_box | 18,444 | Area light | 2.931 | 3.577 | 1.22× |
| showcase | 55,298 | Sunny HDRI | 2.003 | 2.304 | 1.15× |
| glass_compare | 55,298 | Sunny HDRI | 2.518 | 2.835 | 1.13× |
| toon_compare (Stylized) | 55,298 | Sunny HDRI | 2.498 | 3.907 | 1.56× |
| scale | 5,000,002 | Uniform sky | 0.226 | 0.364 | 1.61× |

Re-measurement (2026-11-06, after Item 12, min of 2 runs):

| Scene | Megakernel (s) | Wavefront (s) | Ratio |
|---|---|---|---|
| cube | 0.110 | 0.298 | 2.71× |
| cornell_box | 2.708 | 3.688 | 1.36× |
| showcase | 1.836 | 2.386 | 1.30× |
| glass_compare | 2.266 | 2.827 | 1.25× |
| toon_compare (Stylized) | 2.046 | 3.722 | 1.82× |
| scale | 0.142 | 0.332 | 2.34× |

- Stage breakdown (64 spp): `showcase` spends 0.18 s in `extend` and 0.48 s in `shade`; `scale` spends 0.05 s in `extend` and 0.06 s in `shade`.
- Overhead is dominated by path-state memory bandwidth and scales with resolution (on `cube`, 1.5× at 256w and 4.2× at 2048w shrank to 1.7× after eliding depth-0 state). Scenes with deeper bounces and heavier per-path shading show smaller gaps.
- Enabling Lighting AOVs doubles path state size and widens the gap (`toon_compare`).

## Exit Criteria

- [x] Performance comparison vs. Megakernel (table above; decision in ADR-0014).
- [x] Equal-time comparison of per-pixel Adaptive Sampling vs. uniform sampling (ADR-0015).
