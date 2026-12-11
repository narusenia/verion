# ADR-0007: Use Mitsuba 3 Comparison and Analytical Tests as the Correctness Baseline

- Status: Accepted
- Date: 2026-11-04

## Context

Reference mode was described only as "comparison against another implementation," without defining the concrete baseline. Building an in-house CPU reference renderer would take significant effort and risks sharing the same bugs.

## Decision

- Use Mitsuba 3 as the primary reference and pbrt-v4 as a secondary reference. Automate FLIP / PSNR checks on small reproducible scenes in CI.
- Catch BSDF bugs without external dependencies using analytical tests such as the white furnace test.
- Do not build an in-house CPU reference renderer; add one later only if needed.
- Because stylization has no physical ground truth, evaluate it separately (REQ-QA-003).

## Consequences

- A mapping table from glTF materials to Mitsuba BSDFs is required.
- Pass/fail thresholds will be established from initial measurements.
