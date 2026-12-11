# ADR-0011: Roadmap Reorganization

- Status: Accepted
- Date: 2026-11-04

## Context

Decisions in ADR-0001, ADR-0005, and ADR-0009 change the milestone order from section 11 of the early draft.

## Decision

Differences from the early draft:

- Move Stylization (early draft M2.5) forward to M2, and move Wavefront to M3.
- Add per-pixel Adaptive Sampling (the Pixel-level scheduler from the early adaptive sampling scheduler draft) to M3 (2026-11-06, ADR-0015).
- Create a dedicated M4 milestone for Vulkan (previously mixed across M1 and M2 in the early draft).
- Place NRC (M7) after ReSTIR (M5) and evaluate it across both Metal and CUDA.
- Place Blender integration in M6; place Cinema 4D, Maya, etc. (including USD / Hydra evaluation) in M9.
- Assign features absent from the early draft (color management, light types, Cryptomatte, Shadow Catcher, UDIM, volumes, SSS, hair/curves, out-of-core, multi-GPU) across M1, M6, and M10.

The full plan is in `docs/implementation/roadmap.md`.

## Consequences

- Distributed / network rendering is out of scope.
