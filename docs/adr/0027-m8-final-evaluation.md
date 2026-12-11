# ADR-0027: M8 Final Evaluation (Video Temporal Stability, Performance, and Feature Adoption / Default-Off Summary)

- Status: Accepted (Apple M4 Pro / Metal measurements finalized; item 14 Windows / RTX 3080 Vulkan hardware verification to be run later)
- Date: 2026-12-11

## Context

Following our "measure before continuing" policy, M8 (REQ-ACC-005 / REQ-STY-009 / REQ-STY-011 / REQ-QA-003) measured temporal stability, added GPU time, added VRAM, and bias vs. Reference across video sequences to finalize defaults and adoption decisions for every feature.

## Comprehensive Measurements (Apple M4 Pro, 512x384, `video.gltf` 8 frames @ 24 fps, 16 spp vs. 256 spp reference)

| Configuration | `spatial_mae` | `flicker_rms` | `edge_flicker` | `flat_flicker` | GPU Time (8F) | Extra VRAM |
|---|---:|---:|---:|---:|---:|---:|
| Reference Raw (`raw_phys`) | 0.0903 | 0.21391 | 0.30104 | 0.20840 | 0.45 s | 0 MB |
| Reference + OIDN (`oidn_phys`) | 0.0337 | 0.06202 | 0.16600 | 0.05116 | 0.45 s (+OIDN) | 0 MB |
| Interactive ReSTIR DI+GI (`restir_phys`) | **0.0556 (-38%)** | **0.11698 (-45%)** | 0.25628 | **0.10483 (-50%)** | 0.61 s | +60 MB |
| Interactive ReSTIR + OIDN (`restir_oidn`) | 0.0424 | 0.06258 | 0.16599 | 0.05187 | 0.61 s (+OIDN) | +60 MB |
| Interactive ReSTIR + OIDN + Temporal | 0.0469 | 0.07192 | 0.22975 | 0.05201 | 0.61 s (+OIDN) | +60 MB |
| Stylized Raw (`raw_sty`) | 0.0780 | 0.21365 | 0.27318 | 0.20919 | 0.45 s | 0 MB |
| Stylized + OIDN Input (`oidn_sty_in`) | **0.0288** | **0.06187** | **0.14574** | 0.05191 | 0.53 s (+OIDN) | 0 MB |
| Stylized + OIDN Input + Temporal | 0.0296 | 0.06213 | 0.14677 | 0.05205 | 0.53 s (+OIDN) | 0 MB |
| NRC Continual Learning (`nrc_cont`, `trust=0.5`) | 0.0854 | 0.20423 | 0.29274 | 0.19857 | 0.39 s (+0.33 s train) | +9.2 MB |
| Physical Motion Blur (64 spp, 16 slices) | — | — | — | — | +0.5% (+21 ms AS) | +49 KB |

## Final Decisions by Feature

1. **ReSTIR DI + GI Motion-Vector Temporal Reprojection (Item 5) — Accepted (Default in Interactive Mode)**
   - Cuts raw (un-denoised) `spatial_mae` by -38%, `flicker_rms` by -45%, and `flat_flicker` by -50%. Isolating the first cross-frame sample as temporal-only and applying bounded-`m` GI normalization eliminated energy divergence on moving objects as well as corner glow/haze in Cornell Box.
2. **Screen-Space Temporal Accumulation + Post-OIDN Stabilization (Items 4 & 6) — Implemented, Off by Default (Opt-In)**
   - Log-space `ln(1+x)` variance clamping applied post-OIDN and pre-Stylize eliminated HDR specular ghosting (`edge_flicker` `2.06 -> 0.23`). However, on scenes with fast-moving lights, standalone OIDN wins narrowly, so temporal accumulation stays off by default and opt-in via `--temporal` or Viewer/Blender checkboxes. MetalFX was rejected because it is Apple-only.
3. **Physical Motion Blur (Item 7, ADR-0024) — Accepted (All Modes Including Reference)**
   - Continuous per-ray shutter interpolation for camera-only motion plus stratified time-sliced accumulation (`--shutter-steps`) for rigid bodies, deformations, and moving lights preserves single-source Slang, Metal/Vulkan parity, and Reference physical correctness. ReSTIR and temporal accumulation automatically fall back.
4. **ReSTIR PT (Item 8, ADR-0025) — Rejected**
   - Small net gain with OIDN on both video and interiors, high VRAM/compute cost, and incompatibility with Stylized `LightingAovs` (`REQ-ACC-002` updated).
5. **NRC Video Evaluation (Item 9, ADR-0026) — Continual Learning Adopted, Kept Off by Default**
   - Retaining weights across motion-only updates cuts training time by -68%, but video flicker drops only -5%, so NRC remains disabled by default (`REQ-ACC-004` updated).
6. **Video-Ready Stylization & PostProcess (Items 10–12) — Accepted (Standard)**
   - Smooth outlines (`smoothness` + 4x4 `coverage` AA + distance attenuation + UV width mask), `FaceShadow` (2D SDF + vertex attributes), `HairHighlight` (UV `+V` tangent + shift map), soft-knee bloom, and chromatic aberration match between CPU and GPU within `< 1e-4`, with tests confirming reduced outline flicker under sub-pixel camera motion.
7. **Integrations (Item 13) — Complete on macOS**
   - Implemented in Viewer (independent DoF focus, Alt+click autofocus, motion blur, glTF timeline playback, temporal stabilization) and Blender (sequence frame history retention, shutter motion blur, IPR timeline sync).

## Remaining Work (Awaiting Windows Hardware)

- **M8 Item 14 (Vulkan RTX 3080 Hardware Verification)**: All Slang shaders (`gbuffer` / `restir_reproject` / `stylize` / `postprocess` / `pathtrace` / `wf_shade`) and `verion-gpu-vulkan` host code are implemented, compiled to SPIR-V, and checksum-verified. Running `mise run test:gpu` and verifying image parity against Metal on the Windows RTX 3080 machine will complete all M8 items.
