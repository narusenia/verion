# IO Requirements (Input / Output)

Target crate: `verion-render-io`

## REQ-IO-001: glTF 2.0 Input

| Field | Value |
|-------|-------|
| ID | REQ-IO-001 |
| Priority | Must |
| Status | Draft |

### Description

Scene input for v0.1 is glTF 2.0 and HDRI (ADR-0003). Parse glTF into Scene IR without coupling Scene IR to glTF.

### Acceptance Criteria

- [x] Load meshes, instances, PBR materials, textures, cameras, and lights (`KHR_lights_punctual`)
- [x] Warn on and ignore unsupported extensions

### Dependencies

- REQ-CORE-001

## REQ-IO-002: glTF Extension for Stylization

| Field | Value |
|-------|-------|
| ID | REQ-IO-002 |
| Priority | Must |
| Status | Draft |

### Description

JSON extension carrying HybridSurface settings inside material `extensions`. Schema is specified in `docs/specifications/gltf-stylization-extension.md`.

### Acceptance Criteria

- [x] Publish the JSON Schema (`docs/specifications/schemas/`)
- [ ] Scenes without the extension render as standard PBR

### Dependencies

- REQ-IO-001
- REQ-STY-001

## REQ-IO-003: Multi-Channel EXR Output

| Field | Value |
|-------|-------|
| ID | REQ-IO-003 |
| Priority | Must |
| Status | Draft |

### Description

Write Beauty and AOVs into a single multi-channel EXR file. Embed physical/non-physical status and render settings in metadata.

### Acceptance Criteria

- [x] AOVs can be inspected in an external EXR viewer

### Dependencies

- REQ-CORE-005

## REQ-IO-004: UDIM, Tiling, and On-Demand Loading

| Field | Value |
|-------|-------|
| ID | REQ-IO-004 |
| Priority | Should |
| Status | Draft |

### Description

Required for production Blender scenes. M6.

### Acceptance Criteria

- [ ] Can render UDIM textures

### Dependencies

- REQ-DCC-001

## REQ-IO-005: USD Evaluation

| Field | Value |
|-------|-------|
| ID | REQ-IO-005 |
| Priority | Could |
| Status | Draft |

### Description

In M9, evaluate whether USD / MaterialX / Hydra delegate can cover multiple DCCs through a single integration. Assess Rust ecosystem support and licensing.

### Acceptance Criteria

- [ ] Record the accept/reject decision in an ADR

### Dependencies

- REQ-DCC-004
