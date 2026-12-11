# ADR-0026: NRC Video Evaluation (Continual Learning vs. Per-Frame Retraining) — Adopt Continual Learning, Keep Disabled by Default

- Status: Accepted
- Date: 2026-12-11

## Context

In M7 (ADR-0022), NRC was kept as an opt-in, disabled-by-default feature for still images. In M8 item 9 (REQ-ACC-004), we benchmarked two video strategies — discarding and retraining the cache every frame (M7 default) vs. retaining weights for continual learning across motion-only updates — to decide how NRC should behave for video.

## Measurements (Apple M4 Pro, 512x384, `video.gltf` 8 frames @ 24 fps, 16 spp vs. 256 spp reference)

| Condition | `spatial_mae` | `flicker_rms` | `edge_flicker` | `flat_flicker` | `train_s` | `gpu_s` | `render_s` (8F) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Reference Raw (`raw_phys`) | 0.0903 | 0.21391 | 0.30104 | 0.20840 | 0 | 0.45 s | 0.47 s |
| Interactive ReSTIR DI+GI (`restir_phys`) | **0.0556 (-38%)** | **0.11698 (-45%)** | 0.25628 | **0.10483 (-50%)** | 0 | 0.61 s | 0.67 s |
| NRC Per-Frame Retrain (`nrc_retrain`) | 0.0854 (-5%) | 0.20390 (-5%) | 0.29224 | 0.19826 | 1.039 s | 0.40 s | 2.31 s |
| NRC Continual Learning (`nrc_cont`, `trust=0.5`) | 0.0854 (-5%) | 0.20423 (-5%) | 0.29274 | 0.19857 | **0.329 s (-68%)** | 0.39 s | **0.89 s (-61%)** |
| NRC Continual Learning (`nrc_cont_notrust`, `trust=inf`) | 0.0841 (-7%) | 0.20208 (-6%) | 0.29179 | 0.19632 | 0.230 s | 0.39 s | 0.76 s |
| Reference + OIDN (`oidn_phys`) | 0.0337 | 0.06202 | 0.16600 | 0.05116 | 0 | 0.45 s | 0.89 s (incl. OIDN) |
| NRC Continual Learning + OIDN (`nrc_cont_oidn`) | 0.0336 | 0.06207 | 0.16666 | 0.05112 | 0.329 s | 0.39 s | 1.31 s (incl. OIDN) |

## Decision

1. **Adopt continual learning in the Metal backend (`crates/verion-gpu-metal/src/renderer.rs`)**:
   - On frame updates involving only camera, transform, vertex deformation, or light motion, retain `nrc_net` weights and re-validate only the confidence tile mask (`nrc_val`). Avoiding the 128-step warmup every frame cuts training time by **-68%** (1.039 s -> 0.329 s) and total render time by **-61%** (2.31 s -> 0.89 s).
   - On geometry/topology additions (`geometry`) or material edits (`materials` / `instance_materials`), discard weights and retrain as before (preserving the <=10% edit-tracking test in `tests/update.rs`).
2. **Keep NRC disabled by default (opt-in via `--nrc`, mainly for long-path interior stills)**:
   - Even with continual learning, on the 16 spp video sequence NRC reduces `flicker_rms` by only ~5% vs. `raw_phys` while running 1.9x slower overall, and with OIDN it cannot beat `oidn_phys` (`0.06202`).
   - Standard video acceleration remains M8 item 5's ReSTIR DI+GI (MAE -38% / flicker -45% vs. raw) plus OIDN.
