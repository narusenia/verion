# GPU Requirements (Backends, Shaders, Scheduler)

Target crates: `verion-gpu` / `verion-gpu-metal` / `verion-gpu-vulkan` / `verion-scheduler`, `shaders/`

## REQ-GPU-001: Metal RT Backend

| Field | Value |
|-------|-------|
| ID | REQ-GPU-001 |
| Priority | Must |
| Status | Draft |

### Description

The first backend, using hardware ray tracing on Apple Silicon M3 or later (ADR-0001). Interfaced from Rust via `objc2-metal`.

### Acceptance Criteria

- [ ] BLAS / TLAS construction and ray tracing work on M4 Pro and M5 MacBook Pros
- [ ] Unsupported chips return an explicit error via capability detection

### Dependencies

- REQ-GPU-002

## REQ-GPU-002: Unified Shaders via Slang

| Field | Value |
|-------|-------|
| ID | REQ-GPU-002 |
| Priority | Must |
| Status | Draft |

### Description

Write shared BSDF, Integrator, and Stylization shaders once in Slang and compile them to MSL and SPIR-V (ADR-0002). Run a spike at the start of M1 verifying that Slang → MSL works with Metal RT; fall back to native MSL if infeasible.

### Acceptance Criteria

- [ ] Record the spike outcome (adopt / fall back) in an ADR
- [ ] Backend-specific differences are isolated

### Dependencies

None

## REQ-GPU-003: Minimal Backend Abstraction and Capabilities

| Field | Value |
|-------|-------|
| ID | REQ-GPU-003 |
| Priority | Must |
| Status | Draft |

### Description

Keep GPU API abstractions minimal. Select `RayTracingBackend` and `NeuralBackend` independently via Capabilities. Share data models, algorithm contracts, and tests while keeping buffers and synchronization backend-specific.

### Acceptance Criteria

- [ ] Fallback paths exist based on capability detection
- [ ] Adding the second backend (REQ-GPU-006) does not break the abstraction

### Dependencies

- REQ-GPU-001

## REQ-GPU-004: GPU Profiling

| Field | Value |
|-------|-------|
| ID | REQ-GPU-004 |
| Priority | Must |
| Status | Draft |

### Description

Measure trace, shade, and total GPU time using GPU timestamps. Add extended metrics (reservoir, neural, denoise, VRAM) as each feature is introduced.

### Acceptance Criteria

- [x] Export measurements as JSON (`render-cli --metrics`: total `gpu_s`, Wavefront `--stage-timing` for `extend_s` (trace) and `shade_s`, denoising `denoise_s`, VRAM `gpu_peak_bytes`, etc.; Megakernel reports total only per ADR-0014)

### Dependencies

- REQ-GPU-001

## REQ-GPU-005: Wavefront and Compaction

| Field | Value |
|-------|-------|
| ID | REQ-GPU-005 |
| Priority | Should |
| Status | Draft |

### Description

Store Path State in SoA layout and avoid CPU waits via indirect dispatches and queue counters. Decide adoption based on quantitative comparison against the Megakernel.

### Acceptance Criteria

- [x] Produces identical image quality to the Megakernel on the same scene (within REQ-QA-001 tolerances; actually bit-identical)
- [x] Record speed comparisons across scene scales (`docs/implementation/M3-wavefront/README.md`; decision recorded in ADR-0014: Megakernel remains default on Metal)

### Dependencies

- REQ-CORE-002
- REQ-PERF-001

## REQ-GPU-006: Vulkan RT Backend

| Field | Value |
|-------|-------|
| ID | REQ-GPU-006 |
| Priority | Must |
| Status | Draft |

### Description

Second backend targeting RTX 3080 (Windows). Enable SER dynamically when the extension is detected.

### Acceptance Criteria

- [ ] Both Metal and Vulkan render the same scene
- [ ] Missing extensions fall back gracefully

### Dependencies

- REQ-GPU-003

## REQ-GPU-007: Cross-Backend Image Parity

| Field | Value |
|-------|-------|
| ID | REQ-GPU-007 |
| Priority | Must |
| Status | Draft |

### Description

Metal and Vulkan produce matching visuals given the same scene and settings.

### Acceptance Criteria

- [x] Pixel differences are within threshold: `exr_diff` channel mean <= 0.1% and 4×4 block mean <= 0.5% (initial measurement comparing M4 Metal and RTX 3080 Vulkan at 4096 spp across 5 images gave worst-case 0.05% channel mean and 0.34% block mean; bit-exact parity is not required)
- [x] Stylization AOVs also match (compared on stylized outputs `toon_stylized` and `showcase_stylized` within the same thresholds)

### Dependencies

- REQ-GPU-006

## REQ-GPU-008: Render Graph

| Field | Value |
|-------|-------|
| ID | REQ-GPU-008 |
| Priority | Should |
| Status | Draft |

### Description

Manage pass dependencies, hazards, transient memory lifetimes, and asynchronous queues. Integrate NVIDIA external semaphore synchronization with NRC (REQ-ACC-004).

### Acceptance Criteria

- [ ] Transient buffers can be reused across passes

### Dependencies

- REQ-GPU-003
