# ACC Requirements (Acceleration)

Target crates: `verion-denoise` / `verion-restir` / `verion-neural` / `verion-cache`

Performance is pursued only insofar as it does not impede artistic expression (ADR-0005). Every acceleration feature can always be disabled in Reference mode.

## REQ-ACC-001: Denoising

| Field | Value |
|-------|-------|
| ID | REQ-ACC-001 |
| Priority | Must |
| Status | Draft |

### Description

Denoise using auxiliary AOVs such as Albedo and Normal. Start with OIDN; for Metal, compare OIDN and MetalFX before selecting.

### Acceptance Criteria

- [x] Does not erase Toon boundaries or intentional textures (`verion-denoise` dynamically loads OIDN at runtime; `render-cli --denoise` defaults to the input side of the Stylization Pass for Stylized mode, and Viewer offers "Denoise when done"; evaluated under REQ-QA-003)
- [x] Record the selection decision in an ADR (ADR-0013: adopt OIDN first, re-evaluate MetalFX in M5 or later)

### Dependencies

- REQ-STY-006

## REQ-ACC-002: ReSTIR

| Field | Value |
|-------|-------|
| ID | REQ-ACC-002 |
| Priority | Should |
| Status | Draft |

### Description

Implement and adopt DI followed by GI (including temporal reprojection for video via Motion Vectors). ReSTIR PT was rejected based on M8 video and multi-bounce interior measurements (ADR-0016, ADR-0025). Maintain consistency across visibility, PDFs, and reprojection.

### Acceptance Criteria

- [x] Measure improvement in Time to Quality (REQ-PERF-001: 1.8x–4.9x on Metal still images per ADR-0016; -38% MAE and -45% flicker vs. raw at 16 spp on video)
- [x] Fall back cleanly on specular, refractive, Motion Blur, and DoF paths (paths through glass are excluded from GI reuse; verified via Metal tests)
- [x] Works identically on Vulkan (GPU tests passing on RTX 3080)
- [x] Record the ReSTIR PT accept/reject decision based on measurements (ADR-0025: rejected)
- [ ] Compare Time to Quality against Octane (after Blender integration, build matching scenes using the free Blender edition of Octane)

### Dependencies

- REQ-GPU-005

## REQ-ACC-003: Incremental Update Engine

| Field | Value |
|-------|-------|
| ID | REQ-ACC-003 |
| Priority | Should |
| Status | Draft |

### Description

Perform partial updates for Camera, Material, Light, Transform, Mesh Deformation, and Resolution changes while retaining reusable BLASes and caches (ADR-0017). Control invalidation via revisions, confidence, and validation samples. M5.

### Acceptance Criteria

- [x] Reuse scope per change type behaves as specified (Metal; tracked via `UpdateReport`)
- [x] Includes validation samples for long-range indirect-light propagation (updating wall color produces bit-identical output to a full rebuild; ADR-0017)
- [x] Works identically on Vulkan (GPU tests passing on RTX 3080)

### Dependencies

- REQ-CORE-001

## REQ-ACC-004: Neural Radiance Cache

| Field | Value |
|-------|-------|
| ID | REQ-ACC-004 |
| Priority | Should |
| Status | Draft |

### Description

Opt-in feature (disabled by default; enabled via `--nrc`). Implemented on Metal and benchmarked on stills (ADR-0022) and continual video training (ADR-0026). Because net gains including training and inference overhead are limited to long-path static interior scenes, it is not enabled as a general default. Keep physical radiance separate from downstream stylization. M7–M8.

### Acceptance Criteria

- [x] Measure Time to Quality including training and inference time, and record the opt-in / off-by-default decision in ADRs (ADR-0022, ADR-0026)
- [x] Fall back to physical PT on specular surfaces, caustics, low-confidence tiles, and regions immediately after material/geometry edits (verified via `nrc_validate` and `tests/update.rs`)

### Dependencies

- REQ-ACC-002
- REQ-GPU-008

## REQ-ACC-005: Temporal Reuse and Motion Blur

| Field | Value |
|-------|-------|
| ID | REQ-ACC-005 |
| Priority | Should |
| Status | Draft |

### Description

Reprojection and history rejection using Motion Vectors, Depth, Normal, and ID buffers. Introduce Motion Blur at this stage. M8.

### Acceptance Criteria

- [ ] Quantitatively evaluate temporal flicker (REQ-QA-003)

### Dependencies

- REQ-ACC-003

## REQ-ACC-006: Adaptive Integrator (Research)

| Field | Value |
|-------|-------|
| ID | REQ-ACC-006 |
| Priority | Could |
| Status | Draft |

### Description

Select among Physical PT, ReSTIR, and NRC per image region. Start with heuristics.

### Acceptance Criteria

- [ ] Measure that per-region selection outperforms any single method alone

### Dependencies

- REQ-ACC-002
- REQ-ACC-004

## REQ-ACC-007: Per-Pixel Adaptive Sampling

| Field | Value |
|-------|-------|
| ID | REQ-ACC-007 |
| Priority | Should |
| Status | Draft |

### Description

Stop sampling converged pixels and redirect remaining GPU time to unconverged pixels. Track per-pixel luminance mean and variance, stopping a pixel when the standard error of the mean relative to the mean falls below a threshold. Because stopping depends on the pixel's own estimate, it introduces slight bias and is recorded as non-physical output. Distinct from REQ-ACC-006 (which selects the rendering algorithm); this requirement governs only sample allocation. ADR-0015.

### Acceptance Criteria

- [x] Works on both Megakernel and Wavefront with matching output images (`Renderer::set_adaptive`; threshold 0 is bit-identical to uniform sampling)
- [x] Recorded as non-physical output and exports per-pixel sample counts (EXR metadata `verion/adaptiveThreshold`, `verion/physical = false`, and `SampleCount` channel)
- [x] Compared against uniform sampling at equal GPU time (`scripts/eval_adaptive.sh`: improves PSNR on scenes with spatially varying difficulty, decreases on uniform scenes; ADR-0015)
- [x] Accessible from both CLI and Viewer (`render-cli --adaptive`, Viewer Render panel, and Samples view)

### Dependencies

- REQ-GPU-005
- REQ-IO-003
