# ADR-0015: Add Per-Pixel Adaptive Sampling in M3, Disabled by Default

- Status: Accepted
- Date: 2026-11-06

## Context

With Wavefront queues implemented in M3, the scheduler can choose which pixels receive the next sample. This corresponds to the Pixel / Tile level in the early adaptive sampling scheduler draft. It is distinct from M7's REQ-ACC-006 (selecting PT / ReSTIR / NRC per region) and was previously unscheduled. Adding it before M4's Vulkan comparison lets us evaluate the same mechanism on both backends.

## Decision

- Add per-pixel adaptive sampling to M3 as REQ-ACC-007 (recorded in ADR-0011's roadmap).
- Stopping criterion: track per-pixel sample count, sum of luminance, and sum of squared luminance. Once the minimum sample count (default 16) is reached, stop when the standard error of the mean is at or below `threshold * max(mean, 0.05)`. Place the predicate in one location (`pixelActive` in `pt_core.slang`), mirrored by `Adaptive::active` on the CPU to count active pixels.
- Support both integrators: in Wavefront, `wf_select` enqueues only active pixels at depth 0; in Megakernel, threads for converged pixels return immediately. Output images are bit-identical between the two.
- In Megakernel, each thread processes up to 8 consecutive samples for its pixel (`SAMPLES_PER_DISPATCH`). Because only that thread touches the pixel's running sum, output is identical to 1 sample per dispatch. Dispatch launch overhead and tail-latency waiting per dispatch drop by 8x, improving even uniform sampling by 7–37% (see M3 README table).
- Because stopping depends on a pixel's own estimate, a slight bias is introduced. Mark output as non-physical (`verion/physical = false`) and write `verion/adaptiveThreshold` and per-pixel `SampleCount` into EXR metadata/channels.
- Keep it disabled by default; enable via `render-cli --adaptive <threshold>` (with `--spp` as the cap) or the Viewer's Render panel.

## Comparison

Apple M5, 512x384, threshold 0.02, cap 2048 spp, 8192 spp reference. Compared against uniform Megakernel sampling given the same GPU time (`scripts/eval_adaptive.sh`):

| Scene | Adaptive mean spp | Equal-time uniform spp | Adaptive mae/mean · PSNR | Uniform mae/mean · PSNR |
|---|---|---|---|---|
| cornell_box | 1180 | 1871 | 0.0205 · 57.6 dB | 0.0166 · 58.6 dB |
| showcase | 582 | 1235 | 0.0222 · 68.2 dB | 0.0214 · 66.0 dB |
| glass_compare | 542 | 1288 | 0.0357 · 58.4 dB | 0.0383 · 56.2 dB |

- On scenes where many pixels converge early on sky or flat surfaces (`showcase`, `glass_compare`), PSNR improves by 2.2 dB. On `cornell_box`, where difficulty is uniform across the frame, PSNR drops.
- Cost per sample is roughly 1.6x–2x that of uniform sampling, because unconverged pixels scatter across SIMD lanes and leave converged lanes idle. Compacting via Wavefront queues did not beat Megakernel because state read/write overhead offset the compaction gain (`cornell_box`: 5.76 s vs. 5.27 s).

## Consequences

- Remains off by default because it can regress equal-time quality on uniformly hard scenes; use it for previews or frames with large sky/background areas.
- Stopping refinements (tile-level criteria, revised variance weighting, time-sliced allocation) will be evaluated alongside M5's time-to-equal-quality target (REQ-PERF-005), following the early adaptive sampling scheduler draft.
- M4 Vulkan will reuse `pixelActive` and measure its cost alongside SER.
