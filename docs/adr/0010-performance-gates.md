# ADR-0010: Bind v0.1 Performance to Measurement Infrastructure and Baselines Rather Than Absolute Targets

- Status: Accepted
- Date: 2026-11-04

## Context

The 2x / 3x speedup figures in the early draft are research hypotheses without supporting data. Hard-coded speed targets conflict with prioritizing expressiveness (ADR-0005).

## Decision

- Passing gates:
  - Analytical solution tests and Mitsuba reference checks stay within thresholds.
  - Metal GPU timings (trace / shade / total) are exported as JSON, warning on regressions worse than -10% vs. the previous run.
  - Scale floor: 5M triangles and multiple 4K textures fitting within M4 Pro / M5 unified memory. Exceeding memory fails with an explicit error; streaming is out of scope.
- The scale numbers are provisional and will be revisited based on M1 benchmarks.
- Absolute speed targets will be decided after the M3 Megakernel vs. Wavefront comparison (2026-11-06: ADR-0014 decided not to set absolute speed targets).

## Consequences

- Research speed targets (2x / 3x) remain in REQ-PERF-005 as a `Could` requirement.

## Addendum (2026-11-04)

- The v0.1 scale gate remains unchanged (streaming is out of scope; exceeding memory returns an explicit `Error::OutOfMemory`).
- Streaming will be phased: only textures will support out-of-core later (REQ-PERF-006, M10), while geometry remains fully resident.
- M1 measurement: 5M triangles with four 4K textures peaked at roughly 4.5 GB (M5). Revising the provisional figures awaits verification on M4 Pro.
