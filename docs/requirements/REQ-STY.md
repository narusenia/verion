# STY Requirements (Stylization)

Target crates/shaders: `verion-stylization`, `shaders/stylization/`

Uses the primary-hit Hybrid approach (ADR-0008). Distinguish physical and non-physical outputs in output metadata.

## REQ-STY-001: HybridSurface

| Field | Value |
|-------|-------|
| ID | REQ-STY-001 |
| Priority | Must |
| Status | Draft |

### Description

A material that blends PBR and Toon per lighting component (Diffuse, Specular, GI, Shadow, Outline), allowing independent photorealistic/stylized blend weights for each component. Indirect specular reflections are tracked separately as `Reflection` and preserved by default rather than replaced by toon highlights.

### Acceptance Criteria

- [ ] Supports continuous adjustment from photorealistic to Toon
- [ ] Per-component settings are stored in `Stylization Layers` of Material IR

### Dependencies

- REQ-CORE-001

## REQ-STY-002: ToonRamp

| Field | Value |
|-------|-------|
| ID | REQ-STY-002 |
| Priority | Must |
| Status | Draft |

### Description

Shadow band count, thresholds, feathering, color palette, and Light Wrap.

### Acceptance Criteria

- [ ] Can quantize per-light contributions into bands

### Dependencies

- REQ-STY-006

## REQ-STY-003: ShadowPalette

| Field | Value |
|-------|-------|
| ID | REQ-STY-003 |
| Priority | Must |
| Status | Draft |

### Description

Color grading for direct and indirect shadows (Hue Shift, saturation, value/brightness).

### Acceptance Criteria

- [ ] Direct shadows and indirect shadows can be adjusted independently

### Dependencies

- REQ-STY-006

## REQ-STY-004: StylizedSpecular

| Field | Value |
|-------|-------|
| ID | REQ-STY-004 |
| Priority | Must |
| Status | Draft |

### Description

Band, elliptical, and hand-painted highlight shapes.

### Acceptance Criteria

- [x] Shape type and size are configurable via parameters (circular band, ellipse via `stretch`/`angle`, hand-painted texture via `shape: "texture"`, and multi-step bands via `ramp`; demonstrated in `scenes/highlight_compare.gltf`)

### Dependencies

- REQ-STY-006

## REQ-STY-005: RimLight

| Field | Value |
|-------|-------|
| ID | REQ-STY-005 |
| Priority | Must |
| Status | Draft |

### Description

Rim lighting driven by surface normal, view direction, and light direction.

### Acceptance Criteria

- [x] Tracks light direction (`followLight`; averages directions when multiple lights share one slot)

### Dependencies

- REQ-STY-006

## REQ-STY-006: Separate Lighting AOV Output

| Field | Value |
|-------|-------|
| ID | REQ-STY-006 |
| Priority | Must |
| Status | Draft |

### Description

Preserve and output Direct Diffuse, Indirect Diffuse, Specular, Transmission, Shadow/Visibility, Emission, Normal, Depth, Material ID, Object ID, and Motion Vector without collapsing them into a single RGB buffer.

### Acceptance Criteria

- [ ] AOVs are written as separate channels in EXR
- [ ] Output Normal, Depth, and ID starting in v0.1 (preparation for outlines)

### Dependencies

- REQ-CORE-002
- REQ-IO-003

## REQ-STY-007: Stylization Pass (Primary-Hit Hybrid)

| Field | Value |
|-------|-------|
| ID | REQ-STY-007 |
| Priority | Must |
| Status | Draft |

### Description

Evaluate components separately at the primary hit and composite the final image in the Stylization Pass. Images seen through reflections and refractions remain physical. Denoising can run prior to Stylization, with Toon boundaries preserved via AOVs.

### Acceptance Criteria

- [ ] Shares the same path tracing stage as Reference mode
- [ ] When photorealistic and Toon materials coexist in the same scene, photorealistic materials match Reference output (mixing photorealism and Toon is a core focus from M3 onward; stylized reflections/refractions are covered by REQ-STY-010)
- [x] Denoising does not erase Toon boundaries or intentional textures (REQ-QA-003: OIDN runs on the Pass input side; `scripts/eval_stylization.sh` achieves 0.95–0.97 boundary retention against the 0.8 threshold; textures are preserved via the auxiliary Albedo input)

### Dependencies

- REQ-STY-001
- REQ-STY-006
- REQ-ACC-001

## REQ-STY-008: Design Constraints for Future Extensibility

| Field | Value |
|-------|-------|
| ID | REQ-STY-008 |
| Priority | Must |
| Status | Draft |

### Description

Enforce the following constraints from v0.1 to allow future extension to Integrated Stylization (REQ-STY-010).

### Acceptance Criteria

- [ ] Stylization functions accept a general `ShadingContext` (position, normal, per-light components, depth) rather than being hard-coded to primary hits
- [ ] Material IR keeps `Base BSDF`, `Stylization Layers`, and `Output Channels` separate
- [ ] AOVs and caches track a Stylization revision
- [ ] `Stylization Layers` supports an ordered stack of multiple layers per material (combining ToonRamp, StylizedSpecular, RimLight, etc.)

### Dependencies

- REQ-CORE-001

## REQ-STY-009: Outline, Face Shadow, and Hair Highlight

| Field | Value |
|-------|-------|
| ID | REQ-STY-009 |
| Priority | Should |
| Status | Draft |

### Description

`OutlineStyle`, `FaceShadowController` (Face SDF), and `HairHighlight`. Implemented as independent passes and evaluated for temporal stability in M8. A minimal `OutlineStyle` (screen-space still-image outlines from existing Normal, Depth, Object ID, and Material ID AOVs) ships in M2 as the first pass of REQ-STY-011.

### Acceptance Criteria

- [ ] No line popping or face-shadow artifacts under camera, light, or character motion (REQ-QA-003)

### Dependencies

- REQ-STY-007
- REQ-ACC-005

## REQ-STY-011: PostProcess

| Field | Value |
|-------|-------|
| ID | REQ-STY-011 |
| Priority | Should |
| Status | Draft |

### Description

Screen-space passes executed after the Stylization Pass. M2 provides the pass framework and minimal color grading (gain, saturation, white balance); bloom and chromatic aberration are addressed in M8. Background compositing is not performed internally—alpha and Object ID are exported for external compositing. PostProcess produces non-physical output, is disabled in Reference mode, and is recorded in metadata.

### Acceptance Criteria

- [x] PostProcess passes can be chained after Stylization (outline followed by color grading)
- [x] Color grading can be applied and is disabled in Reference mode (`render-cli` rejects it with an error in Reference mode)
- [x] Applied PostProcess passes are recorded in EXR metadata (in addition to the non-physical flag, color grading writes `verion/exposure`, `verion/saturation`, and `verion/whiteBalance`; outlines are per-material settings identified by `verion/stylizationRevision`)

### Dependencies

- REQ-STY-007

## REQ-STY-012: MatCap

| Field | Value |
|-------|-------|
| ID | REQ-STY-012 |
| Priority | Should |
| Status | Draft |

### Description

Light-independent shading sampled from an image using view-space normals, enabling rapid look-dev without scene lighting. Non-physical and disabled in Reference mode. v0.1 replaces both diffuse and specular shading with a single image; separate diffuse and specular MatCap images are deferred.

### Acceptance Criteria

- [x] Material IR includes a MatCap layer loaded from the glTF extension
- [x] Samples the image by view-space normal and blends shading by `strength` (analytic test verifying exact output on known image and normal)
- [x] `strength` is adjustable in the Viewer (verified via `material_ui` kittest that dragging the slider updates the layer value)
- [x] Includes a sample scene with procedurally generated MatCap images (clay, metal, toon) in `scenes/matcap_compare.gltf`

### Dependencies

- REQ-STY-007

## REQ-STY-010: Integrated Stylization (Research)

| Field | Value |
|-------|-------|
| ID | REQ-STY-010 |
| Priority | Could |
| Status | Draft |

### Description

Phase A: invoke Stylization functions on secondary hits behind specular/refractive chains. Phase B: evaluate stylization inside BSDF / PDF / MIS (a distinct algorithm because convergence and unbiasedness properties change).

### Acceptance Criteria

- [ ] Evaluate the feasibility of Phase A and record the findings in an ADR

### Dependencies

- REQ-STY-008
