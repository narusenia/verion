# ADR-0001: Make Metal the Primary Backend

- Status: Accepted
- Date: 2026-11-04

## Context

The early architecture draft prioritized Vulkan RT as the common foundation. Our development machines are an M4 Pro MacBook Pro, an M5 MacBook Pro, and a Windows machine with an RTX 3080. MoltenVK on macOS does not support Vulkan RT.

## Decision

- The first backend is Metal RT (hardware RT on M3 and later).
- Vulkan will be added in M4. Implementing a second backend early exposes flaws in the GPU abstraction early.
- Octane comparisons are primarily run on Windows with the RTX 3080, so they will be conducted after the Vulkan backend is complete.

## Consequences

- M1 (Vulkan) and M7 (Metal) from the early draft are swapped.
- The CUDA path for NRC awaits work on the NVIDIA machine (M7).
