# ADR-0019: Integrate Blender In-Process via PyO3 Targeting 4.5 LTS and 5.x

- Status: Accepted (policy; implemented in M6)
- Date: 2026-11-06

## Context

M6 implements Blender integration (REQ-DCC-001 / 002 / 003). We need to decide how the Rust core connects to Blender, which Blender versions to support, and which new dependencies are allowed.

## Decision

- **Integration architecture**: A Blender add-on implementing `bpy.types.RenderEngine` calls a PyO3-built Python extension (new crate `verion-py`). It builds Scene IR directly inside Blender's process and calls `update` and `accumulate` (REQ-DCC-001, matching the early architecture draft).
- **Why in-process**: IPR responsiveness (avoiding IPC serialization of large scene payloads on every edit) and direct use of incremental `update` (ADR-0017). Trade-offs accepted: keep Blender's UI responsive during rendering (release the GIL and render on a worker thread), and accept that native crashes bring down Blender.
- **Supported Blender versions**: 4.5 LTS and 5.x (user's choice). Because Python versions differ, compile a single `abi3` (Python 3.11+) extension binary, isolate Blender API differences in a thin add-on shim, and test against both versions.
- **New dependencies** (user-approved): `pyo3`, `maturin` (build tool), and the `numpy` crate for array transfer. Verify commercial-redistribution-compatible licenses and pass `mise run deny`. Keep Python tests within standard-library `unittest` and do not add test packages.
- **Light units**: Match Blender light watts (W) to Cycles' conversion so existing Blender scenes preserve their exposure. Confirm conversion formulas per light type in M6 item 4 using official documentation and empirical brightness comparisons against Cycles.
- **Procedural sky (Sky Texture)**: Bake to an equirectangular HDRI (e.g. 2048x1024) at sync time and pass it as an environment map. Verify that importance sampling captures sun intensity accurately.
- **Toon banding under environment-only lighting**: See ADR-0020.
- **Distribution**: Package the native extension inside the add-on zip. For OIDN, bundle only the CPU build per ADR-0018 and let users add GPU modules.
- **Image transfer**: Pass CPU buffers to Blender initially. Explore direct GPU texture sharing only if First Clean Preview benchmarks prove CPU transfer insufficient.

## Consequences

- `verion-py` handles only Scene IR construction, rendering, and result retrieval. Core logic stays in Rust while the Python add-on only reads Blender data and displays output, keeping DCC adapters thin for M9 expansion.
- Development machine Blender versions under `~/Applications/Blender/stable/` are 4.5.15 LTS (Python 3.11.15, NumPy 1.26.4) and 5.2.3 LTS (Python 3.13.13, NumPy 2.3.4). Because the major NumPy version differs, verify `numpy` crate compatibility on both versions first when building `verion-py`.
