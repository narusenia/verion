# Architecture

This document defines the crate dependency direction for the workspace (REQ-INFRA-001). Crates live under `crates/`, prefixed with `verion-` for the path tracer and shared core or `aerion-` for the companion real-time hybrid engine. Originally derived from the early architecture draft §10, new crates are added only when a clear architectural boundary requires them.

## Dependency Direction

```mermaid
flowchart BT
    scene[verion-scene]
    denoise[verion-denoise]

    gpu[verion-gpu] --> scene
    stylize[verion-stylization] --> scene
    io[verion-render-io] --> scene

    render[verion-render] --> gpu
    render --> scene
    render --> stylize
    render --> denoise

    metal[verion-gpu-metal] --> gpu
    metal --> scene
    vulkan[verion-gpu-vulkan] --> gpu
    vulkan --> scene

    acore[aerion-core] --> gpu
    acore --> scene
    ametal[aerion-metal] --> acore
    ametal --> metal
    ametal --> gpu
    ametal --> scene

    cli[verion-render-cli] --> render
    cli --> io
    cli --> metal
    cli --> vulkan

    viewer[verion-viewer] --> render
    viewer --> io
    viewer --> metal
    viewer --> vulkan
    viewer --> ametal

    capi[verion-capi] --> render
    capi --> io
    capi --> metal
    capi --> vulkan
    capi --> ametal

    py[verion-py] --> render
    py --> io
    py --> metal
    py --> vulkan
    py --> ametal
```

Arrows indicate Cargo dependency direction (`A --> B` means `A` depends on `B`). Platform-specific backends (`verion-gpu-metal` and `aerion-metal` on macOS; `verion-gpu-vulkan` on non-macOS targets) are selected via `cfg(target_os = ...)` dependencies.

## Crates

### GPU-Independent Core & I/O

- **`verion-scene`**: Core Scene, Material, Light, Camera, Animation, and Stylization IR along with `Changes` diff tracking and revisions. Has no GPU API dependencies and does not expose input format types (such as glTF) in its public API.
- **`verion-stylization`**: Implements the CPU reference Stylization Pass and PostProcess pipeline (ADR-0008, REQ-STY-007). Depends only on `verion-scene` with no GPU API dependencies. Composites final colors from backend-produced AOVs and is bypassed in Reference mode.
- **`verion-denoise`**: Dynamically loads Intel OIDN (ADR-0013) at runtime via `libloading`. Calls the C API, so `unsafe` is permitted here. Depends on neither GPU APIs nor any other workspace crate. Builds cleanly even when OIDN is absent (denoising simply reports unavailable). Library search order: `VERION_OIDN_LIB`, default system paths, Homebrew paths.
- **`verion-render-io`**: Handles scene input (glTF 2.0 + `VERION_materials_stylization` + animations) and image I/O (EXR multi-channel output, PNG/HDR/EXR loading). Depends on `verion-scene`. Keeps glTF types private to this crate; `verion-scene` has no knowledge of `verion-render-io`.

### GPU Contract & Backends

- **`verion-gpu`**: Defines the minimal backend contract (`RayTracingBackend` and `Accumulation`) and cross-boundary types (`Integrator`, `Adaptive`, `Aovs`, `LightingAovs`, `MemoryUsage`, `UpdatePlan`, scene packing, readback, and GPU stylization uniforms). Depends only on `verion-scene`, not on any GPU API. Keeps abstractions thin without hiding buffer or synchronization differences; errors are backend-specific via `RayTracingBackend::Error`.
- **`verion-gpu-metal`**: Native Metal backend (`objc2-metal`, macOS). Implements `RayTracingBackend` (hardware ray tracing BLAS/TLAS, Megakernel, Wavefront, ReSTIR DI+GI, NRC, GPU Stylization & PostProcess). Depends on `verion-gpu` and `verion-scene`; never depends on `verion-gpu-vulkan`.
- **`verion-gpu-vulkan`**: Native Vulkan backend (`ash` + `gpu-allocator`, Windows/Linux). Implements `RayTracingBackend` from the same Slang shaders compiled to SPIR-V. Depends on `verion-gpu` and `verion-scene`; never depends on `verion-gpu-metal`.

### Render Orchestration & Companion Real-Time Engine (Aerion)

- **`verion-render`**: High-level render `Session`, Reference vs. Interactive/Stylized mode enforcement, temporal stabilization, OIDN orchestration, and progressive accumulation. Depends on `verion-gpu`, `verion-scene`, `verion-stylization`, and `verion-denoise`.
- **`aerion-core`**: GPU-independent core of the companion real-time hybrid renderer Aerion: Frame Graph (Pass DAG), camera/frustum matrices, `RenderScene` contracts, GI/SVGF/culling options, and `AdaptiveQualityScheduler`. Depends on `verion-gpu` and `verion-scene`.
- **`aerion-metal`**: Native Metal implementation of Aerion (macOS): Visibility Buffer rasterization, GPU-driven Frustum/Hi-Z indirect culling, Hardware RayQuery direct lighting & shadows, Screen-Space + Hardware RayQuery + Spatial Hash Grid dynamic GI, GTAO, SVGF temporal/spatial denoising, and direct reuse of Verion's `stylize.slang` and `postprocess.slang`. Depends on `aerion-core`, `verion-gpu-metal`, `verion-gpu`, and `verion-scene`.

### Frontends & Bindings

- **`verion-render-cli`**: Offline and sequence CLI renderer (`render-cli`). Programs against `verion-gpu` traits and `verion-render::Session`, selecting the backend per OS (`--backend metal|vulkan`).
- **`verion-viewer`**: Interactive desktop viewer (`winit` + `egui`, ADR-0012). Supports both Verion PT and Aerion (on macOS) with real-time AOV inspection, Stylization editing, DoF/Motion Blur controls, and glTF animation playback.
- **`verion-capi`**: C ABI library (`cdylib` + `staticlib`) with `cbindgen`-generated `include/verion.h` for external DCC integrations (Cinema 4D, Maya, etc.), exposing unified Verion PT and Aerion control. Permits `unsafe` for the `extern "C"` FFI boundary.
- **`verion-py`**: PyO3 (`abi3`) Python bindings used by the Blender add-on (`plugins/blender/verion_blender/`) and standalone Python scripts, supporting seamless Aerion viewport rendering and Verion PT final/handoff rendering.

### Shaders

- All GPU shaders are written once in Slang under `shaders/` (Verion path tracer/postprocess in `shaders/`, Aerion passes in `shaders/aerion/`, shared modules in `shaders/include/`) and compiled per backend to MSL (`crates/verion-gpu-metal/shaders/`, `crates/aerion-metal/shaders/`) and SPIR-V (`crates/verion-gpu-vulkan/shaders/`).
- Each shader file exposes a single entry point matching its filename. The path tracer shares `shaders/include/pt_core.slang` (bindings 0–18, path stages, Adaptive Sampling `pixelActive`) between Megakernel (`pathtrace.slang`) and Wavefront (`wf_*.slang`, with bindings 19+ defined in `shaders/include/wf_state.slang`).

## Enforcement

- The workspace lint sets `unsafe_code = "deny"`. Only crates that directly call GPU or C FFI APIs override this with `unsafe_code = "allow"`: `verion-gpu-metal`, `verion-gpu-vulkan`, `aerion-metal`, `verion-denoise`, and `verion-capi`.
- A mechanical `deps` verification task in `mise.toml` can be added to enforce crate dependency rules automatically as the workspace evolves.

## GPU Testing

GitHub-hosted CI runners have no GPU. CI runs GPU-independent checks (`mise run check`: fmt, clippy, deny, and unit tests), while GPU tests (`mise run test:gpu`) and benchmarks (`mise run bench`) run locally on development machines (Apple M4 Pro, Apple M5, NVIDIA RTX 3080).
