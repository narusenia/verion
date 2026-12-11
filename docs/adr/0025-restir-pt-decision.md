# ADR-0025: Do Not Adopt ReSTIR PT; Consider ReSTIR Complete with DI + GI (Including Motion-Vector Temporal Reprojection)

- Status: Accepted (revision of `REQ-ACC-002` pending user confirmation)
- Date: 2026-12-11

## Context

ReSTIR PT (Lin et al. 2022, full-path reuse via Hybrid Shift Mapping) was deferred from M5 in ADR-0016, carried past M7 (ADR-0022), and moved to M8 item 8. We now make the final go/no-go decision using M8 item 5 measurements (ReSTIR DI+GI with Motion-Vector temporal reprojection) alongside multi-bounce interior scene benchmarks.

## Empirical Comparison (Apple M4 Pro, 512x384)

### 1. Video Scene (`target/video-eval/video.gltf`, 8 frames @ 24 fps, 16 spp vs. 256 spp reference)

| Condition | `spatial_mae` | `flicker_rms` | `edge_flicker` | `flat_flicker` | GPU Time (8F total) |
|---|---:|---:|---:|---:|---:|
| Reference Raw (16 spp) | 0.0903 | 0.21391 | 0.30104 | 0.20840 | 0.45 s |
| Reference + OIDN (16 spp) | 0.0337 | 0.06202 | 0.16600 | 0.05116 | 0.45 s (+OIDN) |
| Interactive ReSTIR DI+GI Raw (16 spp) | 0.0556 (-38%) | 0.11698 (-45%) | 0.25628 | 0.10483 (-50%) | 0.61 s |
| Interactive ReSTIR DI+GI + OIDN (16 spp) | 0.0424 | 0.06258 | 0.16599 | 0.05187 | 0.61 s (+OIDN) |

### 2. Multi-Bounce Interior with Metal & Glass Spheres (`scenes/cornell_box.gltf`, 16 spp vs. 512 spp reference)

| Condition | `mae/mean` | `PSNR` | GPU Time | ReSTIR VRAM |
|---|---:|---:|---:|---:|
| Reference Raw (16 spp) | 0.1056 | 40.7 dB | 75.8 ms | 0 MB |
| Interactive ReSTIR DI+GI Raw (16 spp) | 0.0843 | 41.6 dB | 119.0 ms (+57%) | 60 MB (320 B/px) |
| Reference + OIDN (16 spp) | 0.0422 | 48.1 dB | 85.8 ms | 0 MB |
| Interactive ReSTIR DI+GI + OIDN (16 spp) | 0.0465 | 48.0 dB | 122.1 ms | 60 MB |

## Rationale

1. **Limited headroom when paired with OIDN**: At 16 spp on video, existing ReSTIR DI+GI + OIDN and Reference + OIDN already reach `flicker_rms ~ 0.062` and `48.0 dB` on Cornell Box. Net temporal stability gains from adding a much more expensive full-path shift mapping (ReSTIR PT) would be marginal.
2. **High compute, VRAM, and corner-stability costs**:
   - Even current ReSTIR DI+GI takes 320 B/px (~663 MB at 1080p) and +35–60% GPU time per sample. Storing reconnection vertices, replay RNG seeds, prefix/suffix radiance, and Hybrid Shift state for ReSTIR PT would require ~2–3x the VRAM and substantial extra per-sample ray tracing for shift replays.
   - During M8 item 5 testing, adding strict unbiased visibility/Jacobian `zNorm` to GI triggered cascading weight `W` amplification in wall/ceiling corners, hazy artifacts after OIDN, and +10–17% GPU overhead. Maintaining full-path shift mapping across both Megakernel and Wavefront integrators and both Metal and Vulkan backends carries steep complexity.
3. **Incompatible with Verion's core Stylized PBR**:
   - Stylized mode requires per-light-slot and per-component (Diffuse / Specular / Shadow) separation at the primary hit (`LightingAovs`). Collapsing an entire path into a single reservoir weight prevents ReSTIR PT from feeding the Stylization Pass (the same structural constraint that excludes ReSTIR GI from Stylized mode in ADR-0016).
   - For physical reference output (Reference mode), ReSTIR is forbidden as non-physical (REQ-CORE-006).

## Decision

- **Do not add ReSTIR PT to Verion.** Consider ReSTIR complete with **DI + GI (Motion-Vector temporal reprojection, isolated cross-frame temporal reuse, unbiased DI visibility MIS, and bounded-`m` GI normalization)**.
- Update `docs/requirements/REQ-ACC.md` to remove the ReSTIR PT evaluation clause from `REQ-ACC-002` once confirmed by the user.
