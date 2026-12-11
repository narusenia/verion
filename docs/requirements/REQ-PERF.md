# PERF Requirements (Performance)

Policy is defined in ADR-0010. v0.1 sets no absolute speed targets; instead, it records baselines and detects regressions.

## REQ-PERF-001: Benchmark Harness

| Field | Value |
|-------|-------|
| ID | REQ-PERF-001 |
| Priority | Must |
| Status | Draft |

### Description

Store fixed-scene, fixed-configuration benchmarks under `benchmarks/`. Emit GPU measurements (REQ-GPU-004) as JSON.

### Acceptance Criteria

- [ ] Record separate baselines on M4 Pro and M5

### Dependencies

- REQ-GPU-004
- REQ-VIEW-001

## REQ-PERF-002: Regression Detection

| Field | Value |
|-------|-------|
| ID | REQ-PERF-002 |
| Priority | Must |
| Status | Draft |

### Description

Emit a warning on regressions exceeding −10% compared to the previous baseline.

### Acceptance Criteria

- [x] Benchmark comparison runs automatically (`mise run bench`, comparing `gpu_s` against per-chip baselines)

### Dependencies

- REQ-PERF-001

## REQ-PERF-003: Minimum Scale Baseline

| Field | Value |
|-------|-------|
| ID | REQ-PERF-003 |
| Priority | Must |
| Status | Draft |

### Description

Handle 5M triangles and multiple 4K textures within unified memory on M4 Pro / M5. These figures are provisional and revisited after M1 benchmarks. Exceeding VRAM produces an explicit error. Streaming is out of scope in v0.1; texture streaming is addressed later (REQ-PERF-006). Geometry remains fully resident and is never rendered partially missing.

### Acceptance Criteria

- [x] Minimum-scale scene runs (rendered 5M triangles + 4× 4K textures on M5 at ~4.5 GB peak; M4 Pro unverified)
- [x] Clear error message on overflow (`Error::OutOfMemory`; threshold check unit-tested, actual hardware overflow not yet verified)

### Dependencies

- REQ-PERF-001

## REQ-PERF-004: Octane Comparison

| Field | Value |
|-------|-------|
| ID | REQ-PERF-004 |
| Priority | Should |
| Status | Draft |

### Description

M4 onward. On RTX 3080, compare Time to Quality, Final Render Time, First Clean Preview, Animation Throughput, and GPU resources under identical hardware, resolution, effectively equivalent scenes, and comparable image quality. Include Octane's denoiser for a fair comparison.

### Acceptance Criteria

- [ ] Record comparison conditions and results

### Dependencies

- REQ-GPU-006

## REQ-PERF-005: Research Targets (Non-Guaranteed)

| Field | Value |
|-------|-------|
| ID | REQ-PERF-005 |
| Priority | Could |
| Status | Draft |

### Description

2x faster Time to Quality on still images and 3x lower total time on animations suitable for temporal reuse. These are research hypotheses rather than guaranteed targets, and gains do not multiply naively.

### Acceptance Criteria

- [ ] Record measured achievement or shortfall

### Dependencies

- REQ-ACC-002
- REQ-ACC-004

## REQ-PERF-006: Texture Out-of-Core

| Field | Value |
|-------|-------|
| ID | REQ-PERF-006 |
| Priority | Should |
| Status | Draft |

### Description

Phased policy (following the P0–P2 GPU memory residency stages):

1. Full residency with explicit out-of-memory errors (REQ-PERF-003). M1.
2. Memory Budget abstraction and usage metrics (VRAM peak, upload bytes) without changing runtime behavior. Implemented alongside M3 queue capacity sizing.
3. Texture-only Out-of-Core streaming (per-mip / per-tile). M10.
4. Geometry residency and BLAS management are treated as Research and excluded from the roadmap.

Stage 3 starts only when triggered by measurements: real assets exceed the GPU working set, or peak usage exceeds half of the working set. In Final quality, non-resident pages must wait for data rather than substituting lower LODs.

### Acceptance Criteria

- [x] Memory Budget and peak usage are exported in metrics (`gpu_budget_bytes`, `gpu_peak_bytes`, `upload_bytes`, `wavefront_bytes`; M3)
- [ ] Prepare a real asset or large-scale scene meeting the trigger condition and record the measurements
- [ ] On scenes both fitting within and exceeding VRAM, images with and without Out-of-Core match within REQ-QA-001 tolerances
- [ ] Measure overhead on scenes that fit entirely inside VRAM

### Dependencies

- REQ-PERF-003
- REQ-GPU-004
