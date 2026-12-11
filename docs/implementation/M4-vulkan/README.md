# M4: Vulkan Backend and Cross-Backend Image Equivalence

Goal: Build the second GPU backend on Windows (RTX 3080) matching Metal output, evaluate SER, and establish the Octane comparison protocol.
Dependencies: M1–M3 (path tracer, Lighting AOVs, Wavefront, Adaptive Sampling). Policies: ADR-0001 / 0002 / 0010 / 0014 / 0015.

| # | Item | REQ | Status |
|---|------|-----|--------|
| 1 | Create `verion-gpu` extracting the `RayTracingBackend` contract used by CLI and Viewer (scene load, camera/settings, Accumulation, AOVs, memory); migrate Metal without breaking bit-identical output | REQ-GPU-003 | Done (`crates/verion-gpu`; traits `RayTracingBackend` and `Accumulation`; shared types `Integrator`, `Adaptive`, `Aovs`, `LightingAovs`, `MemoryUsage`; Context and Error as associated types. Stylized and Adaptive outputs match before/after extraction) |
| 2 | Add Slang -> SPIR-V generation and checks to `mise run shaders` / `shaders:check`; commit generated artifacts like MSL so builds do not require `slangc` | REQ-GPU-002 | Done (`crates/verion-gpu-vulkan/shaders/*.spv`; locked to SPIR-V 1.5 + ray query, validated by `slangc` at compile time; crate embeds SPIR-V and tests format/completeness) |
| 3 | `verion-gpu-vulkan`: Instance, Device, Queue, and feature detection (ray query, acceleration structure, SER, timestamps). Missing required features return explicit error; missing SER falls back cleanly | REQ-GPU-006 / REQ-INFRA-006 | Done (`context.rs`; ray query, acceleration structure, and bufferDeviceAddress required—missing ones named in `Error::Unsupported`. SER, timestamps, and `VK_EXT_memory_budget` optional. RTX 3080 runs Vulkan 1.4.351, driver 616.92, supporting ray query, AS, and EXT SER, though SER reorder hint is `NONE` [Ampere does not reorder]) |
| 4 | BLAS/TLAS builds and upload of meshes, materials, lights, textures, and environment maps | REQ-GPU-006 | Done (`accel.rs`, `buffer.rs`; BLAS reads the concatenated vertex/index buffers directly so geometry lives once on GPU. Uploads batched in a single submit. Allocated via `gpu-allocator`; BLAS compaction disabled) |
| 5 | Megakernel (compute + ray query), Accumulation, Normal and Albedo/Depth/ID AOVs sharing `pt_core.slang` with Metal | REQ-GPU-006 | Done (`renderer.rs`; parameter blocks stored in a storage buffer with per-dispatch regions selected via dynamic offset. One submit per `accumulate`. Descriptor layouts derived from SPIR-V reflection [`reflect.rs`]) |
| 6 | Wavefront and Adaptive Sampling, matching Megakernel bit-for-bit within Vulkan | REQ-GPU-005 / REQ-ACC-007 | Done (`renderer/wavefront.rs`; `tests/gpu.rs` checks bit-level pixel count and mean parity across Beauty, Lighting AOVs, and Adaptive. Full memory barriers separate dispatches including indirect dispatch arguments) |
| 7 | Lighting AOVs and Stylized mode reusing the shared CPU Stylization Pass | REQ-STY-006 / 007 | Done (`render-cli --mode stylized` runs on Vulkan with toon bands and outlines) |
| 8 | CLI and Viewer backend selection plus Windows build (`--backend metal\|vulkan`, OS-defaulted) | REQ-GPU-003 / REQ-VIEW | Done (CLI provides `--backend` and generic `run_with`; Viewer selects backend per OS at compile time since only one backend is built per OS. Verified Viewer launches and runs continuously on Windows) |
| 9 | Cross-backend image diff script and threshold calibration (recorded in REQ-GPU-007), covering both Beauty and Stylization AOVs | REQ-GPU-007 / REQ-QA-003 | Done (`scripts/backend_render.sh` renders identical suites per machine; `scripts/backend_diff.sh` diffs via `exr_diff` [Stylization AOVs compared via Stylized outputs]. Initial run: Mac M4 Pro Metal vs. RTX 3080 Vulkan at 4096 spp passed all 5 images, worst case 0.05% channel mean / 0.34% 4×4 block [`showcase_stylized`]. Thresholds set at 0.1% channel mean and 0.5% block in REQ-GPU-007) |
| 10 | SER: Ray-tracing pipeline Megakernel (`raygen` with `HitObject` + material `ReorderThread`) compared against compute + ray query; revisit ADR-0014 | REQ-GPU-006 / REQ-GPU-005 | Deferred (prototype on branch `experiment/ser-raygen`; RTX 3080 reports reorder hint `NONE` with no gain, and raygen + NEE hits driver 616.92 TDR. Details in ADR-0014 addendum) |
| 11 | GPU timing (timestamp queries) and memory metrics matching Metal's metrics schema | REQ-GPU-004 / REQ-PERF-006 | Done (per-`accumulate` timestamps; per-dispatch timestamp pairs for Wavefront stages. Memory uses `VK_EXT_memory_budget` with fallback tracking. `--metrics` matches Metal plus a `backend` field) |
| 12 | RTX 3080 benchmark baseline (`benchmarks/baseline/`) and regression gate | REQ-PERF-001 / 002 | Done (`benchmarks/baseline/nvidia-geforce-rtx-3080-ac.json`: cube 0.0506 s, scale 0.0923 s vs. Apple M5 0.335 s / 0.402 s under identical settings; `mise run bench` enforces 10% regression gate) |
| 13 | Windows OIDN (DLL discovery; compare CUDA device if available) | REQ-ACC-001 | Done (verified with OIDN 2.5.1 Windows zip. Cornell 16 spp denoise: CPU 0.34 s vs. CUDA 0.15 s with identical quality. `--denoise-device cpu\|cuda`. GPU device stages through OIDN buffers rather than host pointers. DLL located via `VERION_OIDN_LIB`) |
| 14 | Octane comparison protocol (hardware, resolution, scenes, equal-quality criterion, denoising) | REQ-PERF-004 | Protocol recorded below ("Octane Comparison Protocol"); Octane environment setup deferred by maintainer |
| 15 | Windows build and GPU-free tests in CI | REQ-INFRA-002 | Done (`ci.yml` already runs `mise run check` on `windows-latest`; Vulkan dependencies verified under the same CI) |

## Design Decisions

- Slang binding numbers map 1:1 to SPIR-V descriptor set 0 bindings and Metal buffer indices (verified in Item 2). Entry point name is `main`.
- Vulkan bindings use `ash` (MIT / Apache-2.0) and memory allocation uses `gpu-allocator` (MIT / Apache-2.0), both verified via `mise run deny`.
- Vulkan backend is not built on macOS; MoltenVK does not support ray tracing (ADR-0001).
- Metal and Vulkan differ in floating-point operation ordering and intersection rounding, so bit-exact equality is not required; comparisons use high-spp renders with M1's `exr_diff` channel-mean and 4×4 block metrics.
- SER requires a ray-tracing pipeline (`raygen`) rather than compute + ray query; compute + ray query establishes image equivalence first, with SER added as a separate entry point.
- No hard speed target is enforced here (ADR-0014); RTX 3080 baselines serve the regression gate and M5 equal-quality convergence comparisons.

## Implementation Decisions

- Parameter blocks (36 words) live in a storage buffer spanning all dispatches in one `accumulate`, selected via dynamic offset (avoiding push-constant shader divergence across backends).
- Wavefront inserts full memory barriers (compute, indirect arguments, transfers) between dispatches, ping-ponging two queues by depth parity with `wf_select` populating depth 0.
- `gpu-allocator` (MIT / Apache-2.0, passes `deny`) avoids allocation-count limits and page waste on mesh-heavy scenes.
- `scripts/shaders.sh check` does not byte-diff SPIR-V because `slangc` emits different constant orderings between macOS and Windows; SPIR-V staleness is checked via line-ending-agnostic Slang source checksums (`sources.cksum`), while MSL remains byte-compared.
- Host-side scene packing (vertices, materials, lights, envmaps, parameters, readback) was factored into `verion-gpu` (`pack`, `readback`, `wavefront`) so Metal and Vulkan consume identical byte layouts.

## Open Items

- Cross-backend image equivalence thresholds (Item 9): originally pending macOS reference generation; subsequently completed and recorded above (0.1% channel mean, 0.5% block).
- SER re-evaluation: resume from branch `experiment/ser-raygen` on Ada+ GPUs (non-`NONE` reorder hint) with updated drivers fixing the raygen hang.

## Octane Comparison Protocol (Item 14)

- **Hardware**: Same Windows machine (RTX 3080, driver 616.92); Octane running on CUDA / RTX.
- **Scenes**: `scenes/cornell_box.gltf` and `scenes/showcase.gltf` (Reference). Cameras, lights, and HDRIs matched in Octane with a documented Principled material mapping table.
- **Settings**: 1024×768, max 8 bounces, linear output without ambient or tone mapping, denoising OFF.
- **Quality matching**: Equal `mae/mean` (`exr_diff`) relative to each renderer's own >= 16384 spp ground truth. M4 records GPU time per spp (`gpu_s`); equal-quality convergence times follow in M5.
- **Denoising**: Primary comparison with denoising OFF; denoised comparison (Verion OIDN vs. Octane AI Denoiser) reported in a separate table.
- **Measurement**: Verion `--metrics` `gpu_s` vs. Octane render log time; discard 1 warm-up run and take the minimum of 5 runs (matching `scripts/bench.sh`).

## Maintainer Review Items

- Octane environment (deferred): awaiting Octane license/setup (C4D / Blender + Octane) to run the protocol above.
- Verion license: decided to finalize before first external release (ADR-0004, ADR-0018). No NVIDIA SDK dependencies.
- OIDN DLL distribution: decided to bundle CPU runtime only, with a GUI path for users to add GPU runtimes manually (ADR-0018).
- macOS verification: generate Metal reference set (Item 9) and confirm Metal output remained unchanged after refactoring.

## Exit Criteria

- [ ] Metal and Vulkan render identical scenes within calibrated thresholds for both Beauty and Stylization AOVs (Vulkan complete; final checkbox noted pending macOS run, subsequently passed in Item 9).
- [x] Unsupported extensions (such as SER) fall back cleanly (SER is optional and off by default).
- [x] SER performance impact measured and documented in ADR (no gain on RTX 3080 and raygen hang logged in ADR-0014).
- [x] RTX 3080 benchmark baseline and Octane comparison protocol recorded (Octane environment run deferred).
