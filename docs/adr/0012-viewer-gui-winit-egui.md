# ADR-0012: Use winit + egui for the Minimal Viewer GUI

- Status: Accepted
- Date: 2026-11-05

## Context

The minimal Viewer in REQ-VIEW-002 displays the accumulated image, switches AOVs, and provides sliders for stylization parameters. GUI technology selection was deferred to the start of M2. The constraints are:

- Host language is Rust (ADR-0006); backends are Metal first, Vulkan second (ADR-0001).
- Dependencies must use licenses permitting commercial redistribution (`AGENTS.md`).
- The v0.1 Viewer is minimal and should not be over-engineered.

## Decision

- Use `winit` for windowing and events, and `egui` for UI controls (sliders and AOV switching).
- Display the accumulated image by uploading the renderer's output (CPU-side average) as an `egui` texture using `eframe` (`egui-wgpu`, running on Metal). The original plan of direct presentation to `CAMetalLayer` was dropped because it would require building a custom Metal painter for `egui` (changed on 2026-11-05 in item 10).
- Rejected alternatives: GPUI, direct AppKit / SwiftUI, and Slint / iced:
  - GPUI: No stable release, tends to require git dependencies, and has a rapidly changing API.
  - AppKit / SwiftUI: Departs from a single Rust host language (ADR-0006) and cannot be reused for the Vulkan backend.
  - Slint / iced: Weak support for embedding a Metal layer; Slint's licensing terms were unverified against our redistribution requirements.

## Consequences

- Adds `wgpu`-related dependencies and increases build times. Because the GPU accumulation buffer is read back to the CPU every frame, higher resolutions incur overhead; we will revisit direct presentation when performance demands it.
- Dependencies will be added in item 10 rather than in this ADR.
- Verified with `mise run deny`. Only `egui`'s bundled fonts (`OFL-1.1` and `Ubuntu-font-1.0`) were granted an individual exception in `deny.toml`; license notices must be bundled when shipping.
- Closing or omitting the Viewer does not affect the `render-cli` path. The GUI lives in a separate crate from `verion-render-cli`.
