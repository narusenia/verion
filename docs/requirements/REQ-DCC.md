# DCC Requirements (Integrations)

Target: `plugins/blender` / `plugins/cinema4d` / `plugins/maya`, etc. Keep adapters thin and have them construct Scene IR directly.

## REQ-DCC-001: Blender RenderEngine

| Field | Value |
|-------|-------|
| ID | REQ-DCC-001 |
| Priority | Must |
| Status | Draft |

### Description

Register as a `bpy.types.RenderEngine` supporting both final renders and viewport rendering. Bridge Python and Rust via PyO3. M6. IES profiles, light linking, Cryptomatte, and Shadow Catcher / alpha compositing are also addressed at this stage.

### Acceptance Criteria

- [ ] Real scenes can be edited, previewed, and final-rendered
- [ ] Stylization nodes can be edited inside Blender

### Dependencies

- REQ-CORE-001
- REQ-STY-001

## REQ-DCC-002: Blender IPR

| Field | Value |
|-------|-------|
| ID | REQ-DCC-002 |
| Priority | Must |
| Status | Draft |

### Description

Connect `view_update` to the incremental update engine.

### Acceptance Criteria

- [ ] Measure time from edit to usable preview (First Clean Preview)

### Dependencies

- REQ-DCC-001
- REQ-ACC-003

## REQ-DCC-003: Material Conversion

| Field | Value |
|-------|-------|
| ID | REQ-DCC-003 |
| Priority | Should |
| Status | Draft |

### Description

Convert Blender shader nodes into Material IR. Handle procedural textures via baking for now.

### Acceptance Criteria

- [ ] Unsupported nodes emit a warning and fall back to default values

### Dependencies

- REQ-DCC-001

## REQ-DCC-004: Cinema 4D

| Field | Value |
|-------|-------|
| ID | REQ-DCC-004 |
| Priority | Should |
| Status | Draft |

### Description

Invoke the Rust core across a C ABI from a thin C++ SDK layer. M9.

### Acceptance Criteria

- [ ] Identical scenes match the visual output produced from Blender

### Dependencies

- REQ-DCC-001

## REQ-DCC-005: Maya and Other DCCs

| Field | Value |
|-------|-------|
| ID | REQ-DCC-005 |
| Priority | Could |
| Status | Draft |

### Description

Evaluate whether per-DCC SDK plugins or a USD / Hydra render delegate is more practical before starting implementation. M9.

### Acceptance Criteria

- [ ] Record the chosen integration strategy in an ADR

### Dependencies

- REQ-IO-005
