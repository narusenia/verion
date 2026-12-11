# ADR-0022: NRC Evaluation Results (Metal) — Keep Disabled by Default; Vulkan Deferred Pending User Decision

- Status: Accepted (M7 items 3–8 results; provisional continuation threshold confirmed with user)
- Date: 2026-11-07

## Context

Evaluated NRC using the exact baseline protocol from ADR-0021 (`scripts/eval_nrc.sh`, 16 seeds, 95% confidence intervals, Apple M4 Pro on AC power, 512x384, 16384 spp reference).

## What Was Implemented (Metal, Megakernel and Wavefront)

- Cached quantity: indirect incident radiance (`E/pi`) at depth-1 diffuse hits `q`. When the first bounce is diffuse and `q` is a purely diffuse surface (no metallic, transmission, clearcoat, or sheen), the integrator terminates the path at `q` and adds `thr * albedo * (1 - F) * C(q)`. Direct lighting at `q` is still computed by standard light sampling (MIS weight 1). Specular, refraction, and caustics stay on physical PT. When disabled, the `nrcCompiled` specialization constant compiles NRC out of the kernel.
- Training: a dedicated `nrc_collect` kernel traces pixel -> diffuse bounce to `q` -> 4 additional bounces, adding direct light sampling at each vertex and querying the cache at the terminal vertex (self-training). Terminating after 1 bounce amplifies bias in high-albedo closed rooms by `1/(1 - rho)`, so training unrolls 4 bounces. Runs 1 step per sample, batch size 16384, with 128 warmup steps (included in training time).
- Scene edits: discard the cache and retrain (following ADR-0017's discard policy). Changing a wall color in a Cornell-like room tints indirect floor lighting red within 10% of physical PT (`tests/update.rs`). Continuous online adaptation without reset was not tested.
- Output: `--mode interactive --nrc` (replaces ReSTIR); rejected in Reference mode. Writes `verion/nrc` to EXR metadata and `train_s` / `nrc_bytes` to metrics. Total memory for weights, gradients, Adam state, and batch buffers is ~9.2 MB (8.4 MB + batch).

## Results (Time to Equal Quality: Matching 128 spp Physical PT Error, Including Training Time)

| Scene | ReSTIR GI | NRC |
|---|---|---|
| `cornell_box` | 2.26x | 1.02x |
| `cornell_diffuse` | 1.78x | 1.23x |
| `indoor` | 1.66x | 1.55x |
| `many_lights` | 3.87x | Does not reach target (residual bias) |

Final figures use default confidence validation (trust threshold 0.5, described below). Without validation, `indoor` reached 2.15x and beat ReSTIR GI, but validation overhead (`nrc_validate`) brought it down to 1.55x, leaving ReSTIR GI faster on all 4 scenes. Validation can be disabled with `--nrc-trust inf`. On direct-dominated `many_lights`, NRC's residual bias prevented it from reaching 128 spp Physical PT accuracy.

## Decision

- Keep NRC disabled by default and retain it as an opt-in feature (`--nrc`). Do not recommend it as a general accelerator; it only helps on indirect-dominated, long-path scenes.
- Under ADR-0021's provisional threshold (>= 2x), only 1 of 4 scenes passed (and only without validation). Following item 8's gate ("do not proceed to items 9+ if the threshold is not met"), we did not proceed to Vulkan (item 9), ReSTIR PT decision (10), Adaptive Integrator (11–12), or UI toggles (13). On 2026-11-07, the user confirmed not to continue further (keeping NRC as an opt-in disabled-by-default feature).
- Item 5: Added learned confidence fallback. `nrc_validate` compares the cache against a 6-bounce physical estimate per `32x32` tile; tiles whose relative error exceeds `NrcSettings.trust` (default `0.5`, infinity disables) fall back to physical PT via a bitmask in `params[49..81]`. Static surface eligibility checks and post-edit cache discard remain active. A threshold of `0.3` was too strict and slowed NRC down, so `0.5` was chosen.
- Item 8 detailed measurements: initial warmup takes ~150 ms (128 steps); subsequent training takes ~5 ms per 4 spp frame. Per-pixel flicker is lower with NRC, but global frame-to-frame brightness fluctuation is higher (1.6% vs. 0.8%). Post-edit convergence stays within 10% (`tests/update.rs`).
- On Vulkan, `set_nrc(Some)` returns an explicit unimplemented error.
