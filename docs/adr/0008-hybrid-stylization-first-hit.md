# ADR-0008: Start Stylization with a First-Hit Hybrid Approach

- Status: Accepted
- Date: 2026-11-04

## Context

Where each P0 stylization node should be evaluated was undecided. Candidates were pure Post (post-compositing AOVs), Hybrid (per-component evaluation at the first hit plus AOV compositing), and Integrated (evaluation inside BSDF / MIS).

## Decision

- Evaluate per-light components at the primary hit, emit them to AOVs, and composite the final color in a Stylization Pass.
- Images seen through reflection and refraction remain physically based (a v0.1 limitation).
- To keep the door open for Integrated stylization, uphold the following from v0.1 (REQ-STY-008):
  - Stylization functions accept a generic `ShadingContext` so they can be called at any bounce.
  - Split Material IR into `Base BSDF`, `Stylization Layers`, and `Output Channels`.
  - Tag AOVs and caches with a stylization revision.
- Future extension happens in two stages: Stage A calls stylization functions on secondary hits and writes to AOVs (plumbing only). Stage B evaluates stylization inside BSDF / PDF / MIS, which alters convergence properties and is treated as a separate research algorithm.

## Consequences

- Path tracing can be shared directly with Reference mode.
- Stage B may make parts of the v0.1 compositing pass obsolete; zero rework is not guaranteed.
