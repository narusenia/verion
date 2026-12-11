# ADR-0003: Use glTF 2.0 Plus Custom Extensions for v0.1 Scene Input

- Status: Accepted
- Date: 2026-11-04

## Context

Before Blender integration (M6), we need a way to ingest scenes. Candidates are glTF, USD (+ MaterialX), and a custom format.

## Decision

- Use glTF 2.0 and HDRI as scene inputs. Attach stylization parameters to materials as JSON extensions under `extensions`.
- Keep Scene IR decoupled as an internal representation independent of glTF. Blender and C4D adapters will construct the IR directly.
- Do not make USD mandatory. Re-evaluate USD / Hydra delegates in M9.

## Consequences

- Cornell Box and existing test scenes can be used immediately.
- Material expressiveness is initially limited to glTF PBR plus extensions.
