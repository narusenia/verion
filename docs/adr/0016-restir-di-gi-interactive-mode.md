# ADR-0016: Include ReSTIR DI and GI in Interactive Mode and Defer PT Until After M7

- Status: Accepted
- Date: 2026-11-06

## Context

The goal of M5 is to reduce time to equal quality (REQ-ACC-002). The requirement progresses in the order DI -> GI -> PT, with fallback on specular, refractive, motion blur, and DoF surfaces, and complete bypass in Reference mode.

## Decision

- **DI**: Select primary-hit emitter triangle light samples from a per-pixel reservoir. Draw initial candidates (default 4) proportional to emitter power, and combine with the previous frame's reservoir at the same pixel plus 2 neighbor pixels. Trace a shadow ray only for the single winning sample; if occluded, store it with weight 0 so shadows do not bleed. Environment maps are excluded from reservoirs and always sampled via standard light sampling.
- **Keep MIS**: Weight BSDF samples that hit emitters using the power heuristic against the light sampling PDF (the initial candidate PDF). Because the weight is a function of sample position alone, it applies directly to reservoir-selected samples as well. An earlier version that dropped MIS suffered `1/d^2` outliers near small ceiling panels and performed worse than standard path tracing.
- **GI**: Store the first-bounce hit position, normal, and outgoing radiance gathered by the remainder of the path in a reservoir. Reconnect neighbor samples from the previous frame to the current shading point while keeping their hit position and radiance, reweighting by the solid-angle Jacobian (accepted only within `[0.1, 10]`). Verify visibility for each reconnected ray individually. Add the pixel's own path candidate at path termination and select one winner. Pixels whose first bounce escapes to the sky keep the sky contribution directly.
- **Excluded from GI**: Depth-1 BSDF hits on emitters. Because their MIS weight depends on the source pixel's viewpoint, reusing them at another pixel double-counts DI. The initial version that included them plateaued at 40 dB PSNR (excluding them raised it to 45–49 dB).
- **Eligible surfaces**: Only surfaces with roughness (`alpha`) >= 0.15, no transmission, no sharp clearcoat, and no thin-lens DoF. All other pixels fall back per-pixel to standard light sampling and BSDF MIS. Because GI is incompatible with Lighting AOV separation, only DI runs in Stylized mode.
- **Excluded from GI (glass)**: Paths whose second hit is on a transmissive surface and paths that selected a single wavelength via dispersion are used only for their own pixel and never exported for reuse. Glass outgoing directions are locked to incoming directions so reconnection is invalid, and dispersed paths carry 3x energy in one channel, leaving color stains on borrowing pixels and subsequent frames. In Cornell Box with glass set to `ior 2.4` and `dispersion 20`, the max `8x8` block-average error on the walls dropped from `0.50` (red/blue balance diff `0.26`) to `0.18` (`0.08`), close to standard path tracing (`0.15` and `0.04`; test `gi_leaves_no_stains_on_the_cornell_box_walls`).
- **History cap (default 4)**: Maximum effective sample count (`M`) retained by reused reservoirs. Higher caps reuse longer but leave inter-frame correlation that prevents error from converging under accumulation (a scene that plateaued at 31 dB PSNR with cap 20 converged to 35–39 dB with caps 2–4).
- **Interactive mode**: `render-cli --mode interactive` (REQ-CORE-007). Enables ReSTIR DI and GI by default, disables the Stylization Pass, and outputs non-physical results. Tunable via `--restir` (DI), `--restir-gi[=false]`, `--restir-candidates`, and `--restir-history`. Combining with Reference mode returns an error.
- **Output**: Non-physical. Writes `verion/physical = false` and `verion/restir = di | di+gi` to EXR metadata.
- **History invalidation**: Discarded on scene edits (ADR-0017). Reservoirs reset whenever accumulation restarts from 0.
- Both integrators share the same code and produce bit-identical images (verified by tests). When ReSTIR is enabled, Megakernel runs 1 sample per dispatch because it reads neighboring pixels from the previous frame.

## Measurements

Apple M4 Pro, 512x384, 4096 spp reference; target error is Reference mode's 128 spp `mae/mean` (`exr_diff`). GPU time to reach that error (log-interpolated via `scripts/eval_restir.sh`; GPU timings vary by ~20% across runs):

| Scene | Reference (s) | DI only | DI + GI |
|---|---|---|---|
| `many_lights` (256 panels, indirect-dominated) | 0.903 | 0.932 s (0.97x) | 0.184 s (4.90x) |
| `many_lights_dark` (dark walls, direct-dominated) | 0.415 | 0.225 s (1.84x) | 0.222 s (1.87x) |
| `cornell_box` (1 emitter) | 0.610 | 0.822 s (0.74x) | 0.210 s (2.91x) |
| `showcase` (HDRI only) | 0.388 | 0.411 s (0.94x) | 0.436 s (0.89x) |

- DI helps only when many emitters exist and direct lighting dominates. On single-light Cornell Box or emitter-free scenes, it simply adds ~10% per-sample overhead.
- GI delivers 3x–5x speedups in indirect-dominated interiors, while adding pure overhead on emitter-free scenes.
- Per-sample GPU time increases by +10–25% for DI and +35–60% when GI is added.
- At high spp, bias and correlation floors appear (at 1024 spp PSNR: `cornell_box` 47.7 dB vs. 58.0 dB standard; `many_lights` 38.0 dB vs. 39.1 dB standard). ReSTIR is for fast clean previews at low spp; final quality comes from Reference mode.
- Memory footprint is 320 B/pixel (2 frames of reservoirs plus scratch space), or 252 MB at 1024x768.

NVIDIA GeForce RTX 3080 (Vulkan), 512x384, 16384 spp reference (`scripts/eval_restir.sh` default; Metal table used 4096 spp), same criterion. Measured on Windows; because GPU times differ by single-digit milliseconds, run-to-run variance is larger than on Metal:

| Scene | Reference (s) | DI only | DI + GI |
|---|---|---|---|
| `many_lights` | 0.053 | 0.074 s (0.72x) | 0.021 s (2.58x) |
| `many_lights_dark` | 0.032 | 0.025 s (1.27x) | 0.030 s (1.04x) |
| `cornell_box` | 0.047 | 0.071 s (0.66x) | 0.030 s (1.58x) |
| `showcase` | 0.036 | 0.044 s (0.81x) | 0.060 s (0.59x) |

- Trends match Metal (DI helps direct-dominated scenes, GI helps indirect-dominated interiors, and emitter-free scenes incur overhead only). GI speedup factors are smaller than on Metal (2.58x vs. 4.90x on `many_lights`); the root cause has not been investigated.

## On ReSTIR PT

Do not implement ReSTIR PT in M5. The reasons are missing measurement data and high risk of rework (not implementation size):

- PT's effectiveness hinges on full-path shift mapping (reconnection criteria and Jacobians). This overlaps with M7's NRC indirect radiance cache, and the optimal design depends on which mechanism handles indirect lighting. ADR-0011 stipulates evaluating NRC across Metal and CUDA after ReSTIR; locking down PT before measuring NRC risks rewriting it once NRC is tested.
- GI measurements showed that reuse benefits are limited to indirect-dominated scenes and introduce a correlation error floor. Because PT correlates entire paths, whether that floor is acceptable can only be judged on animation (temporal reuse in M8).
- PT's biggest payoff is in video, which is in M8's scope.

Therefore, decide whether PT is needed alongside M7's NRC evaluation. No evidence suggests starting PT in M5 pays off later. This decision awaits user confirmation (and implies revising REQ-ACC-002).

Update (2026-11-07): In M7's NRC evaluation (ADR-0022), NRC did not outperform ReSTIR GI, leaving indirect-lighting ownership open. Because PT's main value is in video, the decision is deferred to M8 (temporal reuse), as confirmed by the user.

## Consequences

- Added ReSTIR DI / GI toggles to the Viewer (disabled by default).
- The Vulkan port is carried out on the Windows machine using the same Slang shader (`pt_core.slang`), requiring binding 19 (`restir`), `PARAM_WORDS` (39 words), `Restir` settings, and `restir_bytes` on the host side (originally tracked in the M5 Windows handoff notes).
