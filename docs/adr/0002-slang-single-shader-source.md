# ADR-0002: Standardize Shaders on Slang and Validate with an M1 Spike

- Status: Accepted
- Date: 2026-11-04

## Context

Because Metal comes first and Vulkan follows later, writing BSDFs, integrators, and stylization twice would cause visual divergence between backends (risk 4 in the early draft).

## Decision

- Write shaders in Slang and compile them to both MSL and SPIR-V.
- At the start of M1, run a spike verifying that "Slang -> MSL runs on Metal RT." If this fails, switch to native MSL and record the conclusion in an ADR.
- Target `objc2-metal` for Rust Metal bindings.

## Spike Results (2026-11-04, Provisionally Accepted)

- Test environment: `slangc` 2026.21 (Apache-2.0 with LLVM Exceptions), Metal Toolchain 27B47.
- Single-triangle ray intersection worked as expected on Metal RT (`verion-spike-rt`):
  - Slang `RayQuery` / `TraceRayInline` translated to MSL `metal::raytracing::intersection_query`.
  - `RaytracingAccelerationStructure` translated to `acceleration_structure<instancing>`.
  - Offline compilation succeeded through `.air` / `.metallib`.
- Observations: The entry point name is renamed to `main_0`. Resources are assigned to `[[buffer(n)]]` in declaration order.
- Conclusion: Provisionally accepted. Falling back to native MSL is unnecessary at this time.

### Reasons for Provisional Status (Unverified)

- Shader structures requiring multiple materials or intersection function tables.
- Binding Slang parameters containing multiple buffers and structs.
- Debuggability, the SPIR-V target, and execution on both M4 Pro and M5 hardware.

These items will be verified from M1 item 3 onward, and this ADR will be updated if issues arise.

### Addendum (2026-11-04)

- Verified: Binding multiple buffers and structs, and multiple materials (`shaders/pathtrace.slang` passed Mitsuba 3 validation for a path tracer using 10+ buffers).
- Still unverified: Intersection function tables (unused), the SPIR-V target, execution on M4 Pro, and debuggability.

### Addendum (2026-11-06)

- SPIR-V target: All 7 shaders compiled to SPIR-V 1.5 (ray query) and passed `slangc` validation. Binding indices match Metal. Runtime verification will be performed on the Windows machine in M4.

## Consequences

- Shader development is bound by Slang's constraints.
