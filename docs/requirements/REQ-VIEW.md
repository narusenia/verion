# VIEW Requirements (CLI & Viewer)

Target: `apps/render-cli` / `apps/render-viewer`

## REQ-VIEW-001: render-cli

| Field | Value |
|-------|-------|
| ID | REQ-VIEW-001 |
| Priority | Must |
| Status | Draft |

### Description

Headless rendering CLI invoked as `render-cli scene.gltf -o out.exr`, accepting sample count, mode, and Stylization parameters via arguments. Also serves as the entry point for QA and benchmarks.

### Acceptance Criteria

- [ ] Invocable from CI tests and benchmarks (pending: CI currently lacks a Metal GPU, so invocation is not yet wired; benchmark harness is M1 item 13)
- [x] Exports profiling JSON (`--metrics`: elapsed time, `gpu_s`, mode)

### Dependencies

- REQ-CORE-002
- REQ-IO-003

## REQ-VIEW-002: Minimal Viewer

| Field | Value |
|-------|-------|
| ID | REQ-VIEW-002 |
| Priority | Must |
| Status | Draft |

### Description

Displays progressive accumulation (rendered into an egui texture), supports AOV switching, and allows adjusting Stylization parameters via sliders with re-accumulation. Built with winit + egui (ADR-0012). Material parameters (PBR base values and Stylization layers) and light parameters are also editable in the UI, triggering re-accumulation. Navigation supports WASD/QE movement plus mouse orbit, look-around, pan, and zoom.

### Acceptance Criteria

- [x] Enables interactive continuous adjustment from photorealistic to Toon (per-material `hybridSurface` slider; because Stylization is a post-stage, updates apply without re-accumulation)
- [x] Supports switching between AOV views
- [ ] Does not include tracking external scene edits (covered by REQ-VIEW-003)

### Dependencies

- REQ-VIEW-001
- REQ-STY-007

## REQ-VIEW-003: IPR Editing

| Field | Value |
|-------|-------|
| ID | REQ-VIEW-003 |
| Priority | Should |
| Status | Draft |

### Description

Detect scene edits and apply partial updates by connecting to the M5 incremental update engine.

### Acceptance Criteria

- [x] Tracks Camera, Material, Light, and Transform edits (Viewer invokes `update`; measurements tracked in the M5 plan)

### Dependencies

- REQ-ACC-003
- REQ-VIEW-002
