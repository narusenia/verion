# Requirements Specification: Verion

## Project Overview

Verion is a GPU renderer written in Rust for DCC applications such as Blender, Cinema 4D, and Maya.

- **Art-Directable Physical Rendering**: Enable artists to control looks ranging from photorealism to modern stylized games and cel shading while preserving physically based light transport (top priority; ADR-0005).
- **Physical Rendering**: Path tracing as the baseline for reference quality. Always maintain a Reference path free of AI approximations.
- **Acceleration**: Reduce Time to Quality using ReSTIR, neural caching, denoising, and incremental updates, pursued only to the extent that it does not compromise artistic expression.

This document is the canonical requirements specification. Architectural structure is documented in [architecture.md](../specifications/architecture.md), and design decisions are recorded in `docs/adr/`.

## Positioning

- Started as a personal research and development project, with external distribution as a product in mind (leaning open-core; ADR-0004).
- Verion's own license is undecided. Dependencies are restricted to those permitting commercial redistribution.
- Unrelated to any employer work.

## Scope

### v0.1 (M1–M2)

- Metal RT backend (Apple Silicon M3 or later)
- glTF 2.0 input and Stylization JSON extension
- PBR path tracing (NEE / MIS, textures, HDRI, basic lights, thin-lens DoF)
- Color management (OCIO / ACES)
- HybridSurface, ToonRamp, ShadowPalette, StylizedSpecular, and RimLight (primary-hit Hybrid approach)
- Expanded photorealistic materials (multiple-scattering compensation, clearcoat, sheen, RGB-approximated Dispersion)
- Separate Lighting AOV output, EXR output, and denoising
- PostProcess framework, minimal color grading, and minimal outlines
- `render-cli` and minimal Viewer (progressive accumulation display, AOV switching, Stylization parameter tweaking with re-accumulation)
- Reference validation (Mitsuba 3 cross-check, analytic tests), GPU profiling, and benchmarking

### Post-v0.1 (In Roadmap Order)

- Wavefront, Vulkan backend (RTX 3080), Octane comparison, ReSTIR, incremental updates, IPR editing
- Blender integration, NRC, temporal reuse, Motion Blur, Outline / face shadow / hair highlights
- Cinema 4D, Maya, and other DCCs (including USD / Hydra evaluation), OptiX comparison
- Volumes, SSS, hair/curves, displacement, out-of-core, multi-GPU

### Out of Scope

- Custom CPU reference renderer (replaced by Mitsuba 3 cross-checking; revisit if insufficient)
- Distributed / network rendering
- Stylization seen through reflections/refractions and stylization evaluated inside BSDF / MIS (Integrated Stylization) are treated as Research
- Automatic style estimation from reference images (Style-aware Neural Rendering) is treated as Research
- Spectral rendering (including spectral Dispersion) is treated as Research; RGB approximation is implemented first

## Requirements Index

| ID | Title | Priority | Status |
|----|-------|----------|--------|
| REQ-CORE-001 | Scene IR and Change Revisions | Must | Draft |
| REQ-CORE-002 | Path Tracing Integrator | Must | Draft |
| REQ-CORE-003 | Core BSDFs | Must | Draft |
| REQ-CORE-004 | Textures, HDRI, and Lights | Must | Draft |
| REQ-CORE-005 | Color Management | Must | Draft |
| REQ-CORE-006 | Reference Mode | Must | Draft |
| REQ-CORE-007 | Rendering Modes | Should | Draft |
| REQ-GPU-001 | Metal RT Backend | Must | Draft |
| REQ-GPU-002 | Unified Shaders via Slang | Must | Draft |
| REQ-GPU-003 | Minimal Backend Abstraction and Capabilities | Must | Draft |
| REQ-GPU-004 | GPU Profiling | Must | Draft |
| REQ-GPU-005 | Wavefront and Compaction | Should | Draft |
| REQ-GPU-006 | Vulkan RT Backend | Must | Draft |
| REQ-GPU-007 | Cross-Backend Image Parity | Must | Draft |
| REQ-GPU-008 | Render Graph | Should | Draft |
| REQ-STY-001 | HybridSurface | Must | Draft |
| REQ-STY-002 | ToonRamp | Must | Draft |
| REQ-STY-003 | ShadowPalette | Must | Draft |
| REQ-STY-004 | StylizedSpecular | Must | Draft |
| REQ-STY-005 | RimLight | Must | Draft |
| REQ-STY-006 | Separate Lighting AOV Output | Must | Draft |
| REQ-STY-007 | Stylization Pass (Primary-Hit Hybrid) | Must | Draft |
| REQ-STY-008 | Design Constraints for Future Extensibility | Must | Draft |
| REQ-STY-009 | Outline, Face Shadow, and Hair Highlight | Should | Draft |
| REQ-STY-010 | Integrated Stylization (Research) | Could | Draft |
| REQ-STY-011 | PostProcess | Should | Draft |
| REQ-STY-012 | MatCap | Should | Draft |
| REQ-IO-001 | glTF 2.0 Input | Must | Draft |
| REQ-IO-002 | glTF Extension for Stylization | Must | Draft |
| REQ-IO-003 | Multi-Channel EXR Output | Must | Draft |
| REQ-IO-004 | UDIM, Tiling, and On-Demand Loading | Should | Draft |
| REQ-IO-005 | USD Evaluation | Could | Draft |
| REQ-ACC-001 | Denoising | Must | Draft |
| REQ-ACC-002 | ReSTIR | Should | Draft |
| REQ-ACC-003 | Incremental Update Engine | Should | Draft |
| REQ-ACC-004 | Neural Radiance Cache | Should | Draft |
| REQ-ACC-005 | Temporal Reuse and Motion Blur | Should | Draft |
| REQ-ACC-006 | Adaptive Integrator (Research) | Could | Draft |
| REQ-ACC-007 | Per-Pixel Adaptive Sampling | Should | Draft |
| REQ-DCC-001 | Blender RenderEngine | Must | Draft |
| REQ-DCC-002 | Blender IPR | Must | Draft |
| REQ-DCC-003 | Material Conversion | Should | Draft |
| REQ-DCC-004 | Cinema 4D | Should | Draft |
| REQ-DCC-005 | Maya and Other DCCs | Could | Draft |
| REQ-VIEW-001 | render-cli | Must | Draft |
| REQ-VIEW-002 | Minimal Viewer | Must | Draft |
| REQ-VIEW-003 | IPR Editing | Should | Draft |
| REQ-QA-001 | Reference Renderer Cross-Check | Must | Draft |
| REQ-QA-002 | Analytic Tests | Must | Draft |
| REQ-QA-003 | Stylization Evaluation | Should | Draft |
| REQ-QA-004 | Test Scene Management | Must | Draft |
| REQ-PERF-001 | Benchmark Harness | Must | Draft |
| REQ-PERF-002 | Regression Detection | Must | Draft |
| REQ-PERF-003 | Minimum Scale Baseline | Must | Draft |
| REQ-PERF-004 | Octane Comparison | Should | Draft |
| REQ-PERF-005 | Research Targets (Non-Guaranteed) | Could | Draft |
| REQ-PERF-006 | Texture Out-of-Core | Should | Draft |
| REQ-INFRA-001 | Cargo Workspace and Crate Layout | Must | Draft |
| REQ-INFRA-002 | CI | Should | Draft |
| REQ-INFRA-003 | Licensing Policy and Dependency Auditing | Must | Draft |
| REQ-INFRA-004 | Documentation Layout and Status Tracking | Must | Draft |
| REQ-INFRA-005 | Agent Conventions and Language Policy | Must | Draft |
| REQ-INFRA-006 | Supported Platforms | Must | Draft |
| REQ-INFRA-007 | Development Toolchain (mise) | Should | Draft |

## Open Decisions

| Item | Decision Timing |
|------|-----------------|
| Verion license and open-core boundary | Before first external distribution (ADR-0004, ADR-0018) |
| Schema details for the Stylization glTF extension | At start of M2 (finalized in specification) |
| Viewer GUI technology | At start of M2 |
| ~~Metal denoiser selection (OIDN / MetalFX)~~ | Decided (ADR-0013) |
| ~~Absolute speed targets (deferred past M3 per ADR-0010)~~ | Decided (ADR-0014: no fixed absolute target; governed by regression gates and M5 Time to Quality) |
| M1/M2 chips (no hardware RT) | Out of scope (decided 2026-11-07); M3 and later only |
| Linux support | M4 or later |
| ~~Toon banding under environment-only lighting~~ | Decided and implemented (ADR-0020: extract virtual main light from HDRI in M6; glTF extension override omitted per ADR-0020) |

## Glossary

| Term | Definition |
|------|------------|
| Time to Quality | Time required to reach a specified image-quality error threshold |
| Scene IR | DCC-independent internal scene representation |
| HybridSurface | Material that blends PBR and Toon per lighting component |
| Lighting AOV | Per-component outputs such as Direct Diffuse, Indirect Diffuse, Specular, and Shadow |
| Stylization Pass | Post-stage that composites the final color from Lighting AOVs |
| Primary Hit | First surface hit by a camera ray; the target of stylization evaluation in v0.1 |
| Reference Mode | Physical path tracing with NPR and AI approximations disabled |
| NEE / MIS | Next Event Estimation (direct light sampling) / Multiple Importance Sampling |
| ReSTIR | Spatiotemporal resampling and reuse of light samples |
| NRC | Neural Radiance Cache; approximates indirect radiance with a neural network |
| IPR | Interactive Preview Rendering that responds live to scene edits |
