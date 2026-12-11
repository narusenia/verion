# QA Requirements (Verification)

## REQ-QA-001: Reference Renderer Cross-Check

| Field | Value |
|-------|-------|
| ID | REQ-QA-001 |
| Priority | Must |
| Status | Draft |

### Description

Use Mitsuba 3 as the primary reference renderer and pbrt-v4 as a secondary reference (ADR-0007). Run automated FLIP / PSNR checks in CI on small reproducible scenes (Cornell Box, sphere + HDRI, GGX metal / glass). Do not build a custom CPU reference implementation; revisit later only if needed.

### Acceptance Criteria

- [ ] Establish and record thresholds from initial measurements
- [ ] Maintain a mapping table from glTF materials to reference-renderer BSDFs

### Dependencies

- REQ-VIEW-001

## REQ-QA-002: Analytic Tests

| Field | Value |
|-------|-------|
| ID | REQ-QA-002 |
| Priority | Must |
| Status | Draft |

### Description

Detect BSDF bugs without external dependencies using analytic checks such as white-furnace tests (energy conservation).

### Acceptance Criteria

- [x] White-furnace test exists for each BSDF (diffuse, metal, dielectric, rough glass; loss without multiple-scattering compensation treated as within tolerance)

### Dependencies

- REQ-CORE-003

## REQ-QA-003: Stylization Evaluation

| Field | Value |
|-------|-------|
| ID | REQ-QA-003 |
| Priority | Should |
| Status | Draft |

### Description

Because stylization has no physical ground truth, evaluate it separately: Art Direction fidelity (shadow color, shadow bands, highlight shape, line width), temporal stability, consistency across character/background, backends, and DCCs, added GPU time and VRAM, and Toon boundary aliasing vs. denoiser smearing.

### Evaluation Methods (Initial Version, M2)

| Metric | Evaluation Method | Test Scenes | Status |
|--------|-------------------|-------------|--------|
| Art Direction fidelity (shadow color, shadow bands, highlight shape, line width) | Analytic tests in `verion-stylization` (verify band colors/boundaries, highlight shapes, ShadowPalette, and outline width numerically against known inputs) | Synthetic test inputs; visual inspection via `toon_compare` and `highlight_compare` | Initial done |
| Toon boundary preservation under denoising | `style_eval`: on a 1024 spp reference, identify band boundary pixels inside the same object where luminance changes sharply (relative gradient > 0.25), and compute retention as the mean of `min(grad_test / grad_ref, 1)`. Passes at >= 0.8 | `toon_compare` (`sunny`, `softbox`), `lights_compare` | Initial done (`scripts/eval_stylization.sh`) |
| Flat-region noise | `style_eval` `flat` metric (mean absolute error divided by mean over non-boundary object pixels) | Same as above | Initial done (report only) |
| Added GPU time and VRAM | `render-cli --metrics` (`gpu_s`, `stylize_s`, `denoise_s`). Lighting AOVs require ~260 bytes/pixel | Same as above | Initial done (report only) |
| Toon boundary aliasing | TBD. Because primary-hit AOVs sample a single ray at pixel center, evaluate boundary jaggies alongside temporal stability in M8 | — | M8 |
| Temporal stability | TBD (video evaluation) | — | M8 |
| Cross-backend and cross-DCC consistency | Metal vs. Vulkan same-scene comparison (REQ-GPU-007); cross-DCC in M6 and M9 | — | M4, M6 |

Initial measurements (16 spp vs. 1024 spp, 512×384, M5): band boundary retention is 0.93 without denoising, 0.95–0.97 with input-side denoising, and 0.92–0.94 with output-side denoising. Input-side denoising reduces flat-region error by 3x–6x. Because input-side denoising runs per Lighting AOV component, it takes ~1 s vs. ~0.1 s for output-side denoising; input-side is the default.

### Acceptance Criteria

- [ ] Every evaluation item has a defined method and test scene (M2 scope done; temporal stability and aliasing in M8, cross-backend in M4, cross-DCC in M6)

### Dependencies

- REQ-STY-007

## REQ-QA-004: Test Scene Management

| Field | Value |
|-------|-------|
| ID | REQ-QA-004 |
| Priority | Must |
| Status | Draft |

### Description

Manage test scenes and reference images. Host large assets outside the repository and document retrieval instructions.

### Acceptance Criteria

- [ ] Record the provenance and license of each scene

### Dependencies

None
