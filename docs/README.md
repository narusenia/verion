# Verion Documentation

Welcome to the documentation for **Verion** (GPU path tracer for Metal and Vulkan) and **Aerion** (real-time hybrid rendering engine on Metal). All documentation in this repository is maintained in English and kept synchronized with the codebase.

---

## Reference Manual

Comprehensive, code-grounded reference manuals covering architecture, shading, stylization, post-processing, real-time rendering, and external tooling/APIs.

| Manual | Description |
|---|---|
| [Architecture & Shader Pipeline](reference/architecture.md) | 14-crate workspace graph, dual-engine overview, Metal & Vulkan backend contracts, complete Slang shader inventory, and build/test workflows |
| [Materials, BSDF, SSS, Water & Displacement](reference/materials.md) | `BaseBsdf` 32-float GPU layout, GGX + Kulla-Conty multiscattering, dielectric glass & Beer-Lambert volume absorption, Volumetric Random-Walk SSS, alpha compositing, normal/bump/UDIM, and crack-free geometric displacement |
| [Stylization & Hybrid NPR](reference/stylization.md) | First-hit AOV decomposition (`LightingAovs` 65-float layout), `HybridSurface` continuous blending, all 8 `StylizationLayer` types, `OutlineStyle`, Reference Mode bypass, and `VERION_materials_stylization` glTF extension |
| [Camera, Bokeh DoF, Motion Blur & Post-Processing](reference/camera-and-postprocess.md) | Thin-lens camera model, physical vs. adaptive 24/48/64-tap optical Bokeh DoF, physical & 16-tap depth-aware Motion Blur, FXAA 3.11, `PostGrade`, 40-word `stylizeParams` buffer, color management, and OpenEXR AOV output |
| [Aerion Real-Time Engine](reference/aerion.md) | RenderGraph DAG & lifetime compiler, GPU frustum/Hi-Z culling, Visibility Buffer + RayQuery direct lighting, Hybrid Dynamic GI & Spatial Hash Grid Cache, multi-bounce GTAO, per-lobe SVGF + À-Trous feedback, joint-bilateral upsampling, and Adaptive Quality Scheduler |
| [Tools, Blender Add-on, Viewer, CLI & APIs](reference/tools-and-api.md) | Blender 4.5–5.2 LTS extension & shader node translation, Interactive Viewer controls & shortcuts, `render-cli` options, Python `verion` bindings, and C-API (`verion.h`) reference |

---

## Technical Guide

- [Rendering Techniques Guide](guide/rendering-techniques.md) — Conceptual walkthrough of the rendering algorithms implemented across Verion and Aerion (path tracing, wavefront compaction, ReSTIR, NRC, Random-Walk SSS, Hybrid NPR, SVGF, GTAO, Bokeh DoF, and Motion Blur).

---

## Specifications

Formal contracts and interchange schemas:

- [Workspace Architecture & Dependency Rules](specifications/architecture.md) — Authoritative crate dependency DAG, `unsafe_code` policy, and CI/GPU test rules.
- [glTF Stylization Extension (`VERION_materials_stylization`)](specifications/gltf-stylization-extension.md) — Formal glTF 2.0 extension specification and validation rules.
- [JSON Schema](specifications/schemas/VERION_materials_stylization.schema.json) — Machine-readable schema for `VERION_materials_stylization`.

---

## Requirements

Requirements are identified as `REQ-{SCOPE}-{SEQ}` and track priorities, acceptance criteria, and completion state:

- [Requirements Overview](requirements/overview.md) — Scope, vision, glossary, and open decisions.
- Core & Shading: [REQ-CORE](requirements/REQ-CORE.md) · [REQ-STY](requirements/REQ-STY.md) · [REQ-ACC](requirements/REQ-ACC.md)
- Platform & Pipeline: [REQ-GPU](requirements/REQ-GPU.md) · [REQ-IO](requirements/REQ-IO.md) · [REQ-VIEW](requirements/REQ-VIEW.md) · [REQ-DCC](requirements/REQ-DCC.md)
- Quality & Infrastructure: [REQ-PERF](requirements/REQ-PERF.md) · [REQ-QA](requirements/REQ-QA.md) · [REQ-INFRA](requirements/REQ-INFRA.md)

---

## Implementation Roadmaps & Milestones

### Verion Path Tracer (`M1`–`M8`)
- [Verion Roadmap](implementation/roadmap.md)
- [M1: Metal Path Tracer](implementation/M1-metal-pt/README.md) · [M2: Stylization](implementation/M2-stylization/README.md) · [M3: Wavefront](implementation/M3-wavefront/README.md) · [M4: Vulkan](implementation/M4-vulkan/README.md)
- [M5: ReSTIR & Incremental Updates](implementation/M5-restir-incremental/README.md) · [M6: Blender Integration](implementation/M6-blender/README.md) · [M7: NRC & Adaptive Integrator](implementation/M7-nrc-adaptive-integrator/README.md) · [M8: Temporal & Motion Blur](implementation/M8-temporal-motion/README.md)

### Aerion Real-Time Engine (`A0`–`A6`)
- [Aerion Roadmap](implementation/aerion/roadmap.md)
- [A0–A2: RenderGraph, V-Buffer Direct & Shared Stylization](implementation/aerion/A0-A2-mvp/README.md) · [A3: Temporal Stabilization & Decoupled Upsampling](implementation/aerion/A3-temporal-upscaling/README.md) · [A4: Hybrid Dynamic GI](implementation/aerion/A4-dynamic-gi/README.md) · [A5: GPU-Driven Culling & Adaptive Quality](implementation/aerion/A5-gpu-driven/README.md) · [A6: DCC Integration](implementation/aerion/A6-dcc-integration/README.md)

---

## Architecture Decision Records (ADRs)

Design decisions, trade-offs, and benchmark evaluations are recorded in [`docs/adr/`](adr/):

- **Foundations**: [0001 Metal First](adr/0001-metal-first.md) · [0002 Slang Single Source](adr/0002-slang-single-shader-source.md) · [0003 glTF Input](adr/0003-gltf-input.md) · [0004 Positioning & License Deferral](adr/0004-positioning-and-license-deferral.md) · [0005 Stylization Core Priority](adr/0005-core-priority-stylization.md) · [0006 Rust Host Language](adr/0006-rust-host-language.md) · [0007 Reference Validation](adr/0007-reference-validation.md) · [0008 First-Hit Hybrid Stylization](adr/0008-hybrid-stylization-first-hit.md) · [0009 v0.1 Scope](adr/0009-v0-1-scope.md) · [0010 Performance Gates](adr/0010-performance-gates.md) · [0011 Roadmap](adr/0011-roadmap.md) · [0012 Viewer GUI (winit/egui)](adr/0012-viewer-gui-winit-egui.md)
- **Path Tracer & Acceleration**: [0013 OIDN Denoiser](adr/0013-denoiser-oidn-first.md) · [0014 Megakernel Default on Metal](adr/0014-megakernel-default-on-metal.md) · [0015 Per-Pixel Adaptive Sampling](adr/0015-per-pixel-adaptive-sampling.md) · [0016 ReSTIR DI/GI Interactive Mode](adr/0016-restir-di-gi-interactive-mode.md) · [0017 Incremental Scene Updates](adr/0017-incremental-scene-update.md) · [0018 OIDN Distribution](adr/0018-oidn-distribution.md) · [0019 Blender Integration](adr/0019-blender-integration.md) · [0020 Environment Main Light for Toon](adr/0020-environment-main-light-for-toon.md) · [0021 NRC Network & Baseline](adr/0021-nrc-network-and-baseline.md) · [0022 NRC Evaluation](adr/0022-nrc-evaluation-result.md) · [0023 Temporal Scene & Animation](adr/0023-temporal-scene-and-animation.md) · [0024 Motion Blur Spike](adr/0024-motion-blur-as-spike.md) · [0025 ReSTIR PT Decision](adr/0025-restir-pt-decision.md) · [0026 NRC Video Evaluation](adr/0026-nrc-video-evaluation.md) · [0027 M8 Final Evaluation](adr/0027-m8-final-evaluation.md)
- **Aerion Real-Time Engine**: [0028 Temporal Upscaling](adr/0028-aerion-temporal-upscaling.md) · [0029 Hybrid Dynamic GI](adr/0029-aerion-hybrid-dynamic-gi.md)
- **Template**: [0000 ADR Template](adr/0000-template.md)
