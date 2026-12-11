# ADR-0005: Make Stylization the Primary Differentiator

- Status: Accepted
- Date: 2026-11-04

## Context

The early architecture draft positioned three cores in parallel — physical rendering, AI acceleration, and stylization — alongside numeric targets to beat Octane. A solo developer cannot advance all three tracks simultaneously, and beating a heavily optimized renderer like Octane on raw speed at the MVP stage is unrealistic.

## Decision

- Priority order is expressiveness over speed. Speed still matters, but only insofar as it does not compromise expressiveness.
- v0.1 succeeds if it delivers PBR path tracing on Metal (matching Reference) plus continuous realistic-to-toon control via `HybridSurface` and separated AOV output.
- Exclude Octane comparisons from v0.1 success criteria; evaluate them after introducing ReSTIR / NRC.
- Schedule Stylization (M2.5 in the early draft) ahead of Wavefront (M2).

## Consequences

- The reorganized roadmap is recorded in ADR-0011.
