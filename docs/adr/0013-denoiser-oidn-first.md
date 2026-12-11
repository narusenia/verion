# ADR-0013: Adopt OIDN First as the Denoiser and Re-evaluate MetalFX for Video

- Status: Accepted (implemented on 2026-11-06)
- Date: 2026-11-05

## Context

REQ-ACC-001 requires choosing between OIDN and MetalFX as the Metal denoiser and recording the decision in an ADR. The constraints are:

- Dependencies must permit commercial redistribution (`AGENTS.md`).
- Auxiliary AOVs (Albedo and Normal) have been available since M1; Motion Vectors are deferred to M5 (REQ-STY-006).
- Initial targets are final still renders and Viewer progressive accumulation; video comes in M5 or later.
- Stylization runs as a post-accumulation CPU pass, and denoising must not erase toon boundaries or intentional textures (REQ-QA-003).
- Visual inspection showed that the remaining grain is ordinary path-tracing noise rather than something fixable by sampling tweaks (verified via sheen sampling experiments).

## Comparison

Primary sources are the OIDN README/changelog and Apple's MetalFX documentation (as of 2026-11-05).

| Criterion | OIDN | MetalFX (`MTLFXTemporalDenoisedScaler`) |
|---|---|---|
| License | Apache 2.0 (per README) | OS-bundled API; no redistribution issues |
| Apple support | ARM64 CPU and Apple silicon GPU (M1+, macOS Ventura+); v2.5.1 | macOS 26+ |
| Method | Single-frame denoiser taking Albedo and Normal as auxiliary inputs | Temporal; analyzes multiple frames, coupled with upscaling |
| Metal interop | Accepts `MTLBuffer` directly via `oidnNewSharedBufferFromMetal` | Native Metal API |
| Stills & accumulation | Works out of the box | Requires previous frame and Motion Vectors |
| Cross-platform | Also supports Linux, Windows, CUDA, HIP, SYCL (reusable for Vulkan) | Apple only |

- OptiX Denoiser is NVIDIA GPU (CUDA / OptiX) only and cannot run on Metal, so it was excluded from M2's comparison. It will be compared additionally on the M4 RTX 3080 / Vulkan path if OIDN (CUDA) is not fast enough; its SDK redistribution terms have not been checked yet and must be verified from primary text before adoption.
- MetalFX was evaluated at the overview level ("temporal, coupled with upscaling" and "macOS 26+") without reading all low-level input details (Motion Vector, exposure, jitter requirements).

## Decision

- Adopt OIDN first, targeting still renders and Viewer accumulation.
- Do not adopt MetalFX now; re-evaluate it for video and IPR once Motion Vectors are available in M5+.
- Implementation policy (finalized at implementation time):
  - Feed existing Albedo and Normal AOVs as auxiliary inputs.
  - To preserve toon boundaries, denoise the inputs to stylization (Lighting AOV components) while leaving outlines and color adjustments downstream. Compare against beauty-pass denoising under REQ-QA-003.
  - In Reference mode, record denoising in output metadata as a non-physical operation.
  - OIDN is a C++ library; choose Rust interop (existing binding crate vs. custom FFI) and shipping distribution strategy during implementation, passing `mise run deny`.

## Consequences

- Implemented on 2026-11-06 using a minimal custom FFI (`verion-denoise`, dynamically loaded at runtime via `libloading` under ISC). Builds succeed without OIDN installed and CI requires no C++ library. The development machine uses Homebrew's `open-image-denoise` 2.5.1 (CPU device only). Bundling strategy will be decided when finalizing the distribution format.
- Auxiliary Albedo and Normal AOVs come from a single primary hit at pixel center and are noise-free, so `cleanAux` is enabled. Because they differ slightly from antialiased color, silhouettes become slightly crisp; switch AOVs to accumulated if this becomes noticeable.
- For Stylized renders, OIDN runs on Lighting AOV radiance buffers (the 5 components plus per-light slot `u` and `s`), not on ratios (response, direction, visibility). Residual noise in area-light and environment slot responses appears as faint grain along band edges (within REQ-QA-003 retention tolerances).
- The Vulkan backend (ADR-0001) is expected to reuse the same denoiser.
- Still unverified: OIDN performance on Apple M4 Pro (tracked with M1 hardware verification) and exact degree of toon boundary degradation.
