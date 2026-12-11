# M8: Temporal Reuse, Motion Blur, and Animation-Ready Stylization

Goal: Produce temporally stable, flicker-free animation renders (image sequences with moving cameras, objects, and lights) from fewer samples at equal GPU time. Add Temporal Reuse and physical Motion Blur, plus animation-stable outlines, facial shadows, hair highlights, bloom, and chromatic aberration.
Dependencies: M1–M7 (especially M5 incremental updates & ReSTIR, M2 Stylization & PostProcess, M6 Blender, M4 Vulkan). Policies: ADR-0013 / 0015 / 0016 / 0017. Requirements: REQ-ACC-005 (Temporal reuse & Motion Blur), REQ-STY-009 (Outlines, face shadow, hair), REQ-STY-011 (PostProcess), REQ-QA-003 (Temporal stability).

Because Verion previously supported only still frames with no concept of time, animation, motion vectors, or camera shutters, execution proceeds in order: video eval harness -> time representation -> Motion Vectors -> Motion Blur spike -> Temporal reuse -> animation-ready GPU Stylization -> DCC/Viewer integration -> final evaluation. As in M7, any feature that fails to show net benefit remains disabled by default with results recorded in an ADR.

## Pre-M8 & Parallel Foundations (Optimizations & C API)

- **Done (Waves 1–2)**: Batched Metal BLAS builds, `verion-denoise` filter/auxiliary buffer reuse with zero-plane skipping, single-pass `gbuffer.slang` merging Normal + AOVs, O(1) Alias Tables for HDRI & emitters, opaque-scene alpha-loop skipping, and CPU parallelization of `verion-stylization` & `mip_chain`.
- **Done (Wave 3)**:
  - GPU compute Stylization Pass & PostProcess (`shaders/stylize_ambient.slang`, `shaders/stylize.slang`, `shaders/postprocess.slang`) paired with GPU-cached G-Buffers on `Accumulation`, eliminating the 260 B/px `lighting` CPU readback and establishing the bloom/CA pipeline (Vulkan hardware verification awaiting Windows).
  - Hardware `Texture2D` heap (`ParameterBlock<TexHeap>` in `shaders/include/tex_heap.slang`; Metal `MTLTexture` + `MTLArgumentEncoder` + `generateMipmapsForTexture`, Vulkan Descriptor Set 1 + `vkCmdBlitImage` mips; Vulkan verification awaiting Windows).
- **Done (C API foundation)**:
  - Minimal `crates/verion-capi` (`VerionScene`, `VerionEngine`, `VerionJob`, `VerionLatest`, `VerionFrame` C ABI with `cbindgen`-generated `crates/verion-capi/include/verion.h`, supporting `cdylib` + `staticlib`) so M8 time and sequence APIs ship in parity across Python and C.

## Tasks

| # | Item | REQ | Status |
|---|------|-----|--------|
| 1 | Video evaluation harness: animation benchmark scene (moving camera, rigid translate/rotate, moving light, deforming character proxy), sequence output in `render-cli` (per-frame EXR), temporal stability metrics (motion-reprojected inter-frame RMS minus high-spp reference delta, outline popping, toon edge shimmer), and baseline recording (no history, OIDN only) via `scripts/eval_video.sh` | REQ-QA-003 / REQ-PERF-001 | Done (ADR-0023) |
| 2 | Time representation: define per-frame scene state (Camera, Transform, deformed meshes, lights, materials, shutter open/close) supporting both Blender sequence sync and glTF `animations` (`verion-render-io`); extend `Changes` and ADR-0017 invalidation to distinguish reprojectable motion from hard invalidations; write ADR | REQ-CORE-001 / REQ-ACC-003 / REQ-IO-001 | Done (ADR-0023) |
| 3 | Motion Vector AOV: reproject primary hits into previous-frame screen space (shared Slang across Metal & Vulkan) inside `gbuffer.slang`, holding previous-frame camera/transforms and exporting to EXR | REQ-ACC-005 / REQ-GPU-006 | Done (Vulkan hardware check awaiting Windows) |
| 4 | Temporal reuse framework: reproject via Motion Vector, Depth, Normal, and IDs with disocclusion/ID/normal rejection and exponential moving average across both sequences and Viewer | REQ-ACC-005 | Done (wired to sequences, Session, and Viewer; default OFF, per-channel log-space clamping) |
| 5 | ReSTIR (DI & GI) temporal reprojection: fetch previous-frame reservoirs via Motion Vectors with Item 4 rejection rules; evaluate whether inter-frame correlation error floor (from M5) is acceptable in animation | REQ-ACC-002 / REQ-ACC-005 | Done (`restir_reproject.slang` + unbiased DI visibility MIS, bounded-`m` GI normalization, temporal-only cross-frame sample 0; at 16 spp vs. raw PT: MAE -38%, flicker -45%; Vulkan hardware check awaiting Windows) |
| 6 | Temporal denoising: compare history-fed OIDN, temporal OIDN inputs, and MetalFX Temporal Denoiser (checking commercial redistribution terms) | REQ-ACC-005 / REQ-QA-003 | Done (kept Apache-2.0 OIDN, rejected Apple-only MetalFX; implemented post-OIDN pre-Stylize log-space clamped Temporal EMA; kept default OFF / `--temporal` opt-in since standalone OIDN slightly avoids ghosting on fast-moving lights) |
| 7 | Physical Motion Blur: spike hardware motion AS support on Metal and Vulkan; choose fallback/time-slice strategy; support Reference mode while falling back from ReSTIR and Temporal | REQ-ACC-005 / REQ-GPU-006 | Done (ADR-0024: Metal Motion BLAS/TLAS spike succeeded, but Slang/Vulkan compatibility led to stratified time-slice accumulation `--shutter-steps` supporting rigid, deformation, light, and camera Motion Blur with automatic ReSTIR/Temporal fallback) |
| 8 | ReSTIR PT decision (carried from M7, ADR-0016): weigh temporal benefit vs. shift-mapping cost alongside Item 5 and update REQ-ACC-002 | REQ-ACC-002 | Done (ADR-0025: rejected; ReSTIR complete at DI+GI; REQ-ACC-002 updated) |
| 9 | NRC in animation: compare post-edit discard (M7, ADR-0022) vs. continual learning on moving scenes (convergence time & brightness flicker) | REQ-ACC-004 | Done (ADR-0026: adopted motion-only continual learning cutting training time -68%, but animation flicker improved only -5%, so NRC remains opt-in / default OFF) |
| 10 | Temporally stable outlines: eliminate line popping and 1-spp primary-hit boundary shimmer (REQ-QA-003 toon aliasing) building on M2 `OutlineStyle` | REQ-STY-009 / REQ-QA-003 | Done (`smoothness` continuous ramp, 4×4 coverage AA, distance fade, UV width mask; Vulkan hardware check awaiting Windows) |
| 11 | `FaceShadowController` (Face SDF) and `HairHighlight`: dedicated passes, IR, glTF & Blender sync, Lighting AOV & non-physical tags; stable under camera/light/character motion | REQ-STY-009 | Done (2D SDF texture + vertex attribute support; UV `+V` hair tangents + shift map + secondary highlight; Vulkan hardware check awaiting Windows) |
| 12 | PostProcess: bloom and chromatic aberration as non-physical post-Stylization passes, disabled in Reference and logged in EXR metadata; verify flicker-free bloom thresholds | REQ-STY-011 | Done (GPU/CPU parity; soft-knee bloom, chromatic aberration, AgX/ACES/PBR Neutral tone mappers) |
| 13 | Integration: Blender sequence rendering (frame range, shutter Motion Blur, Cycles checks), Viewer playback/temporal/DoF/Motion Blur, IPR timeline scrubbing with conservative defaults | REQ-DCC-001 / REQ-DCC-002 / REQ-VIEW-003 | Done (Viewer DoF, Motion Blur, timeline, Temporal; Blender sequences, shutter Motion Blur, IPR scrubbing implemented) |
| 14 | Vulkan port (RTX 3080): run Items 3–5, 7, 10–12 from shared Slang shaders and verify Metal parity (REQ-GPU-007) | REQ-GPU-006 / REQ-GPU-007 | Code & SPIR-V complete (awaiting Windows RTX 3080 hardware verification) |
| 15 | Final evaluation: measure temporal stability, equal-quality convergence (with/without Temporal), extra GPU time/VRAM, and Reference bias; keep underperforming features OFF and record in ADR | REQ-QA-003 / REQ-PERF-001 / REQ-ACC-005 | Done (ADR-0027) |

## Design Decisions

- Motion Blur is physical and allowed in Reference mode; Temporal reuse, ReSTIR, NRC, bloom, chromatic aberration, and temporal denoising are non-physical, rejected in Reference mode, and mark EXRs non-physical (REQ-CORE-006, ADR-0008).
- History reuse falls back on specular, refraction, Motion Blur, and DoF (M5 criteria); refractive glass paths bypass reuse.
- Extends ADR-0017 invalidation for animation into reprojectable motion vs. hard-discard edits (materials, lights, geometry additions continue to discard).
- Supports both Blender sequence sync and glTF `animations` (decided 2026-12-10); `verion-scene` stores time/previous-frame state accessible from both `verion-py` and `verion-capi`.
- Migrated Stylization and PostProcess to GPU compute (Slang) as the foundation for bloom, CA, and temporal stabilization (decided 2026-12-10).
- ReSTIR PT decision carried from M7 (ADR-0016); resolved without speculative implementation.
- DELTA (ArcheRender sequence differential estimator) remains out of scope for M8 pending ArcheRender CPU S1 validation.
- Apple M1/M2 remain out of scope; Motion Blur acceleration structures evaluated on hardware-RT Metal (M3+) and Vulkan RT.
- Single-source Slang with Metal first (ADR-0001, ADR-0002); all new dependencies vetted for commercial redistribution via `mise run deny`.
- Measure before enabling by default: features failing Item 15 criteria stay disabled with documented ADR rationale.

## Maintainer Review Items

- Item 1 temporal stability pass threshold (calibrated after initial measurements, similar to REQ-PERF-003).
- ~~Item 2 animation input (glTF vs. Blender vs. both)~~ — Decided: both (2026-12-10).
- Item 7 backend differences for Vulkan GPUs without motion instances (resolved via stratified time slices in ADR-0024).
- Item 8 reflection in REQ-ACC-002 (completed via ADR-0025).
- ~~Item 11 Face SDF and hair tangent authoring format~~ — Decided (2026-12-10): Face SDF supports both 2D textures and vertex attributes; hair tangents derive from UV `+V` with optional angle offset and shift map.
- Documenting NRC as opt-in / default OFF in REQ-ACC-004 (carried from M7).
- Scheduling Octane equal-quality comparison (carried from M5).

## Exit Criteria

- [x] Flicker under moving camera, lights, and objects meets Item 1 criteria (REQ-ACC-005, REQ-QA-003, ADR-0027).
- [x] Temporal reuse equal-quality impact measured and recorded (ReSTIR reprojection adopted; screen-space EMA kept OFF by default; ADR-0027).
- [x] Motion Blur works in Reference mode and respects fallback rules (ADR-0024).
- [x] Outlines do not pop and facial shadows remain coherent under camera, light, and character motion (REQ-STY-009, REQ-QA-003).
- [x] Bloom and chromatic aberration tagged non-physical and disabled in Reference mode (REQ-STY-011).
- [ ] Metal and Vulkan parity verified (REQ-GPU-007; SPIR-V generated, awaiting Windows RTX 3080 hardware verification).
- [x] ReSTIR PT adoption decision recorded in ADR (REQ-ACC-002, ADR-0025).
