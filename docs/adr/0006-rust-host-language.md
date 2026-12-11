# ADR-0006: Keep Rust as the Host Language

- Status: Accepted
- Date: 2026-11-04

## Context

C++ has advantages for tracking new Metal APIs, OptiX, and Cinema 4D's C++ SDK. On the other hand, Rust excels at Render Graph lifetime/synchronization safety and maintainability for a solo project.

## Decision

- Keep the core codebase in Rust, following the monorepo layout from section 10 of the early draft.
- Isolate NVIDIA / OptiX and Cinema 4D behind thin C++ shims exposing a C ABI.
- If Rust bindings lag behind new Metal APIs, escape locally to C++ / Swift where needed.

## Consequences

- The Cinema 4D adapter in M9 will require a thin C++ shim with a C ABI.
