# ADR-0021: NRC Network Architecture and Continuation Baseline

- Status: Accepted (M7 items 1 and 2; core NRC implementation and evaluation follow)
- Date: 2026-11-07

## Context

M7 evaluates whether approximating indirect illumination with a Neural Radiance Cache (NRC) reduces time to equal quality including training and inference overhead (REQ-ACC-004). If it does not, NRC will remain disabled and the findings will be recorded. First we must establish: (1) the comparison baseline, and (2) network inputs, outputs, execution method, and training budget.

## Decision

### Baseline (Item 1)

Added two indirect-dominated, long-path scenes (`scripts/gen_indirect_scene.py`): `indoor` (two rooms lit solely through a doorway in a partition) and `cornell_diffuse` (purely diffuse Cornell Box with white boxes replacing the spheres). Across these two plus existing `cornell_box` and `many_lights`, `scripts/eval_nrc.sh` measures 16 seeds (`render-cli --seed`) with 95% confidence intervals against a 16384 spp reference rendered with an independent RNG sequence (`seed 1000`), at 512x384 on Metal (Apple M4 Pro, AC power).

GPU time to reach the same `mae/mean` error as 128 spp Physical PT (including `train_s` when training is used):

| Scene | Physical PT | ReSTIR GI (`interactive+gi`) | ReSTIR GI Speedup |
|---|---|---|---|
| `cornell_box` | 0.633 s | 0.280 s | 2.26x |
| `cornell_diffuse` | 0.451 s | 0.254 s | 1.78x |
| `indoor` | 0.724 s | 0.437 s | 1.66x |
| `many_lights` | 0.713 s | 0.184 s | 3.87x |

Confidence intervals are roughly ±1–3% per timing, narrow enough to evaluate speedup ratios. NRC only justifies itself if it beats the rightmost column. Because ReSTIR GI achieves 1.7x–3.9x, the provisional continuation threshold for NRC is set above ReSTIR GI's minimum — at least 2x (provisional, like REQ-PERF-003, to be reviewed with the user once NRC measurements arrive).

### Network (Item 2)

- Inputs: position (normalized to the scene's bounding cube) and surface normal. Output: cosine-averaged indirect incident radiance (`E/pi`, RGB, view-independent). Surface albedo is multiplied onto the output at query time (since only diffuse surfaces are queried, view direction and roughness are omitted from inputs).
- Encoding: multi-resolution hash grid (8 levels, resolution `16 * 1.5^l`, `2^15` entries per level, 2 features per entry). MLP: `19 -> 32 -> 32 -> 3` (ReLU hidden activations, softplus output).
- Execution: custom Slang kernels (`shaders/include/nrc_net.slang`) with zero added dependencies, in `fp32`. Gradients are accumulated via wave reductions and float atomics. Same source for Metal and Vulkan (SPIR-V compilation verified; Vulkan execution requires `VK_EXT_shader_atomic_float`, to be verified on Windows).
- Loss: relative L2 (denominator `pred^2 + 0.01`, treated as constant). Optimizer: Adam with learning rates `1e-2` for both the hash table and MLP (best in sweep, achieving `0.0012` relative error).
- Training budget: 16384 samples per frame (~8% of 512x384 pixels).

Measurements (`examples/nrc_spike`, M4 Pro, 300 steps on a smooth synthetic target): 0.68 ms per training step (forward + backward + Adam), 0.61–0.68 ms for full-frame 512x384 inference, and 8.4 MB total for weights, gradients, and Adam state. Runtime overhead is small enough not to negate cache savings; the bottleneck is training quality (target construction). CUDA or tensor-core backends will not be added unless measurements show training throughput is the bottleneck.

## Consequences

- Continuation will be decided in item 8 by benchmarking NRC with the identical protocol above, recording training time in metrics as `train_s`.
- Added `--seed` via `RayTracingBackend::set_seed` on both Metal and Vulkan (parameter block expanded to 44 words). Vulkan SPIR-V has been regenerated and needs verification on Windows.
