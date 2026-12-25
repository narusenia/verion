# Verion Architecture Reference

Verion is a GPU-accelerated rendering system written in Rust (Edition 2024, MSRV `1.99`) for Blender, Cinema 4D, Maya, standalone CLI workflows, and interactive inspection. Its architecture separates a GPU-API-independent Scene Intermediate Representation (IR) and stylization pipeline from hardware ray-tracing backends, and provides two complementary rendering engines over the same scene tables and Slang shader codebase:

1. **Verion Path Tracer** — A physically based Monte Carlo path tracer supporting both **Megakernel** and **Wavefront** integrators, optional unbiased/biased accelerators (Adaptive Sampling, ReSTIR DI/GI, Neural Radiance Cache, Intel OIDN denoising), and an Art-Directable Stylized PBR / Hybrid NPR compositing stage.
2. **Aerion Real-Time Engine** — A GPU-driven raster + hardware RayQuery hybrid real-time renderer built on a DAG Render Graph, featuring Hi-Z occlusion culling, Visibility Buffer rasterization, Lumen-style Hybrid Dynamic GI & Reflections (Screen-Space Trace + Hardware RayQuery + World-Space Spatial Hash Grid Radiance Cache), texture-packed SVGF spatiotemporal stabilization, joint-bilateral upsampling, and full reuse of Verion's GPU stylization and post-processing passes.

---

## 1. Dual-Engine Overview

Both engines consume the exact same flat GPU tables packed by `verion-gpu::pack` (`positions`, `indices`, `uvs`, `vnormals`, `vface_sdf`, `instances`, `materials`, `lights`, `emitters`, `emit_cdf`, `env_*`, and the `TexHeap` bindless 2D texture array) and emit compatible G-Buffer and `LightingAovs` layouts so Verion's GPU stylization (`stylize_ambient.slang`, `stylize.slang`) and post-processing (`postprocess.slang`) run identically on both.

```mermaid
flowchart LR
    Scene["verion-scene (Scene IR)"] --> Pack["verion-gpu::pack (Flat GPU Tables + UpdatePlan)"]
    Pack --> PT["Verion Path Tracer"]
    Pack --> Aerion["Aerion Real-Time Engine"]

    subgraph PTGroup["Verion Path Tracer (Metal & Vulkan)"]
        PT --> Mega["Megakernel (pathtrace.slang)"]
        PT --> WF["Wavefront (wf_select -> wf_args -> wf_extend -> wf_shade)"]
        Mega --> Acc["Accumulation + LightingAovs (65 f32/px)"]
        WF --> Acc
        Acc --> OIDN["Optional OIDN Denoiser (verion-denoise)"]
    end

    subgraph AerionGroup["Aerion Real-Time Engine (Metal)"]
        Aerion --> Cull["GPU Frustum + Hi-Z Culling (cull_indirect)"]
        Cull --> VBuf["Visibility Buffer Raster (vbuffer) + Hi-Z"]
        VBuf --> Resolve["Compute Resolve + RayQuery Direct (resolve_direct)"]
        Resolve --> GI["Hybrid GI + Hash Cache + GTAO (gi_trace / gi_cache_resolve)"]
        GI --> SVGF["SVGF Temporal + A-Trous + Upsample"]
    end

    OIDN --> Style["Shared GPU Stylization & PostProcess"]
    SVGF --> Style
    Style --> Out["Beauty / EXR / Viewport Frame"]
```

### Engine Comparison

| Aspect | Verion Path Tracer (Megakernel) | Verion Path Tracer (Wavefront) | Aerion Real-Time Engine |
|---|---|---|---|
| **Primary Visibility** | Hardware `RayQuery` primary rays | Hardware `RayQuery` (`wf_extend`) | Rasterized Visibility Buffer (`RG32Uint` `instanceId, primId`) + `Depth32Float` |
| **Transport Core** | Single kernel (`pathtrace.slang`), `params[35]` spp per dispatch | Per-depth compacted SoA queues (`wf_select`, `wf_args`, `wf_extend`, `wf_shade`) | Direct RayQuery lighting + 1-bounce Hybrid SS/RT GI + Spatial Hash Grid multi-bounce cache |
| **Physical Reference Mode** | Yes (unbiased; bypasses Stylization, ReSTIR, NRC, adaptive, indirect clamp) | Yes (identical PRNG streams and output to Megakernel) | No (real-time hybrid approximations) |
| **Subsurface & Volumes** | Volumetric Random-Walk SSS + Beer-Lambert water absorption (`sssCompiled`) | Identical (`pt_core.slang`, `sssCompiled`) | Wrap + RayQuery backlit thickness probe + Beer-Lambert multi-layer water compositing |
| **Accelerators** | Adaptive Sampling, ReSTIR DI/GI, NRC (Metal), OIDN | Adaptive Sampling, ReSTIR DI/GI, NRC (Metal), OIDN | GPU Frustum/Hi-Z Culling, SVGF Temporal + A-Trous, Joint-Bilateral Upsampling, Adaptive Quality |
| **GPU Backends** | Metal (`verion-gpu-metal`), Vulkan (`verion-gpu-vulkan`) | Metal (`verion-gpu-metal`), Vulkan (`verion-gpu-vulkan`) | Metal (`aerion-metal`), Vulkan (`aerion-vulkan`); Render Graph & scene core (`aerion-core`) are API-independent |
| **Stylization Reuse** | Shared GPU `stylize_ambient`, `stylize`, `postprocess` | Shared GPU `stylize_ambient`, `stylize`, `postprocess` | Shared GPU `stylize_ambient`, `stylize`, `postprocess` |

### Megakernel, Wavefront & Verion RT (VCM) Execution

Both path-tracing integrators include `shaders/include/pt_core.slang` and execute the exact same `generatePathFor`, `tracePrimary`/`traceBounce`, `shadePathCoreGuided`, and `finishPath` functions with identical PCG / Cranley–Patterson R2 QMC streams, unified **SAOH Spatial Light Tree** (`crates/verion-gpu/src/light_tree.rs`, Conty Estevez & Kulla 2018), and optional **GPU Online Spatial-Hash Path Guiding** (`crates/verion-gpu/src/guiding.rs`, `shaders/guide_resolve.slang`, unbiased defensive 50/50 BSDF+Guiding MIS):

- **Megakernel (`Integrator::Megakernel`, default)**: Dispatches `[8, 8, 1]` compute threads over `(width, height)`. Each thread runs `params[35]` consecutive samples per pixel, looping up to `params[7]` (`max_depth`, default `8`, hard cap `32`) bounces in registers.
- **Wavefront (`Integrator::Wavefront`)**: Splits each sample and bounce depth into up to five stages using structure-of-arrays (SoA) path state (`WF_BASE = 20` words per path, plus `WF_SPLIT = 17` words when `LightingAovs` are active):
  1. `wf_select` (`[8, 8, 1]`): Under adaptive sampling (`params[32] != 0`), appends unconverged pixels (`pixelActive`) to the depth-0 queue (`counts[0]`).
  2. `wf_args` (`[1, 1, 1]`): Computes indirect compute dispatch counts `(counts[d] + 63) / 64` for depth `d` (and for deferred shadow rays) on the GPU with zero CPU synchronization.
  3. `wf_extend` (`[64, 1, 1]`): Traces closest-hit `RayQuery` intersections for all live paths at depth `d`, writing 5-word hit records (`inst`, `prim`, `t`, `bary.xy`).
  4. `wf_shade` (`[64, 1, 1]`): Evaluates materials, SAOH Light Tree NEE, optional Path Guiding, heterogeneous volumes, Chiang Hair BSDF, and GPU Procedural Shader Graphs; emits deferred shadow rays into `shadowQueue` when `deferredShadowCompiled` is active (zero inline `RayQuery` register overhead) and compacts surviving paths into `queueOut` (`counts[d + 1]`).
  5. `wf_shadow` (`[64, 1, 1]`): Ultra-lean deferred NEE shadow ray kernel (`shadowTransmittance`, supporting alpha cutouts and colored transparent glass shadows) running at maximum RT occupancy whenever `!restir && !nrc && !sss && !lighting && !has_shadow_catcher && volume_count == 0`.
- **Verion RT (`Integrator::Vcm`)**: Bidirectional Vertex Connection and Merging + Hero Wavelength Spectral Transport (`vcm_light_trace.slang`, `vcm_grid_prefix.slang`, `vcm_camera_trace.slang`), featuring 1/4 light-path count decoupling at HD resolutions with exact `1 / N_light` MIS scaling, 16-byte header early-reject for photon hash cells, unbiased Horvitz–Thompson stratified cell sub-sampling (`MAX_CELL_PROBES = 24`), and converged guiding-histogram freezing after 32 iterations.

---

## 2. Workspace Crate Reference

The workspace (`Cargo.toml`, `resolver = "3"`) enforces `#![deny(unsafe_code)]` globally via `[workspace.lints.rust] unsafe_code = "deny"`. Only the five FFI/GPU-API boundary crates override this locally with `unsafe_code = "allow"`.

| Crate | Type | Purpose | GPU API Dependency | `unsafe` Policy |
|---|---|---|---|---|
| `verion-scene` | lib | GPU- and format-independent Scene IR (`Scene`, `Mesh`, `Material`, `BaseBsdf`, `StylizationLayer`, `Light`, `Camera`, `Image`, `IesProfile`, `ColorSpace`, `Changes`, `Revisions`) | None | `deny` (workspace) |
| `verion-gpu` | lib | Backend trait contract (`RayTracingBackend`, `Accumulation`), host-side flat buffer packing (`pack`), incremental `UpdatePlan`, `Wavefront`, `Stylize` GPU table packing, readback helpers, and precomputed BSDF directional-albedo `.f32` LUTs | None | `deny` (workspace) |
| `verion-stylization` | lib | GPU-independent Stylization Pass reference evaluator (`HybridSurface`, `ToonRamp`, `ShadowPalette`, `RimLight`, `StylizedSpecular`, `OutlineStyle`, `MatCap`, `FaceShadow`, `HairHighlight`) and CPU post-process (`color_grade`, `outline`, `post_effects`) | None | `deny` (workspace) |
| `verion-denoise` | lib | Dynamic runtime loader (`libloading`) for Intel Open Image Denoise (OIDN 2.x) across `Cpu`, `Cuda`, `Hip`, and `Metal` devices; supports multi-plane `denoise_many` reusing auxiliary albedo/normal buffers | None (loads OIDN shared library at runtime) | `allow` (OIDN C API FFI) |
| `verion-render` | lib | Shared render pipeline (`Session`, `Settings`, `Mode`, `Denoise`, `finish`, `TemporalAccumulator`) orchestrating accumulation, denoising, stylization, and color transforms | None (generic over `RayTracingBackend`) | `deny` (workspace) |
| `verion-render-io` | lib | Scene import (`gltf` with KHR punctual lights, transmission, IOR, emissive strength; animation; `.hdr`/`.exr` HDRI loading; Verion stylization JSON extension) and OpenEXR output (`exr`) | None | `deny` (workspace) |
| `verion-gpu-metal` | lib | Metal hardware ray-tracing backend (`objc2`, `objc2-metal`, `objc2-foundation`): BLAS/TLAS acceleration structures, `TexHeap` argument buffers + mip generation, Megakernel & Wavefront integrators, ReSTIR DI/GI, NRC (`NrcNet`), GPU Stylization & PostProcess. Empty on non-macOS (`#![cfg(target_os = "macos")]`). | Metal (`objc2-metal`) | `allow` (Metal API calls) |
| `verion-gpu-vulkan` | lib | Vulkan 1.2 hardware ray-tracing backend (`ash`, `gpu-allocator`): SPIR-V 1.5 reflection, `VK_KHR_acceleration_structure` + `VK_KHR_ray_query`, Descriptor Set 1 `TexHeap` + `vkCmdBlitImage` mip generation, Megakernel & Wavefront, ReSTIR DI/GI, GPU Stylization & PostProcess. Empty on macOS (`#![cfg(not(target_os = "macos"))]`). | Vulkan (`ash`, `gpu-allocator`) | `allow` (Vulkan API calls) |
| `aerion-core` | lib | API-independent Render Graph (`RenderGraph`, `CompiledGraph`, pass DAG, resource lifetimes, timings) and GPU-driven scene contracts (`CameraMatrices`, `DrawItem`, `InstanceBounds`, `GiOptions`, `TemporalOptions`, `AdaptiveQualityScheduler`, `halton_jitter`) | None | `deny` (workspace) |
| `aerion-metal` | lib | Aerion Metal real-time renderer (`AerionRenderer`, `MetalGraphExecutor`, `MetalRenderScene`): GPU culling, Hi-Z pyramid, Visibility Buffer, RayQuery direct & hybrid GI, SVGF, upsampling, and Verion GPU stylization/post-processing. macOS only. | Metal (`objc2-metal`) + `verion-gpu-metal` | `allow` (Metal API calls) |
| `aerion-vulkan` | lib | Aerion Vulkan 1.2 real-time renderer (`AerionRenderer`, `VulkanGraphExecutor`, `VulkanRenderScene`): identical Slang SPIR-V 1.5 A1–A5 passes with Negative Viewport Height, static V-Buffer `VkRenderPass`, timestamp queries, and automatic image-layout barriers. Windows / Linux only. | Vulkan (`ash`, `gpu-allocator`) + `verion-gpu-vulkan` | `allow` (Vulkan API calls) |
| `verion-render-cli` | bin (`render-cli`) | Headless CLI renderer (`clap`, `indicatif`) supporting `--mode reference \| interactive \| stylized`, EXR export, and JSON performance metrics | Platform backend (`verion-gpu-metal` on macOS, `verion-gpu-vulkan` elsewhere) | `deny` (workspace) |
| `verion-viewer` | bin (`viewer`) | Interactive desktop previewer (`eframe` / `egui` over `wgpu`) with progressive rendering, live AOV inspection, material/stylization UI, and Aerion real-time mode (macOS) | Platform backend + `wgpu` UI + `aerion-metal` (macOS) | `deny` (workspace) |
| `verion-py` | cdylib / rlib | PyO3 (`abi3-py311`) + `numpy` Python extension (`verion`, `ABI_VERSION = 2`) powering the Blender add-on; isolates GPU execution onto a dedicated worker thread | Platform backend + `aerion-metal` (macOS) | `deny` (workspace) |
| `verion-capi` | cdylib / staticlib / rlib | C ABI (`include/verion.h`, generated via `cbindgen`) exposing Scene IR, Verion Path Tracer, and Aerion sessions for C/C++ DCC plugins (Cinema 4D, Maya) | Platform backend + `aerion-metal` (macOS) | `allow` (C FFI raw pointers) |

### Crate Dependency Graph

```mermaid
flowchart TD
    Scene["verion-scene"]
    Denoise["verion-denoise"]

    GPU["verion-gpu"] --> Scene
    Stylize["verion-stylization"] --> Scene
    IO["verion-render-io"] --> Scene
    AerionCore["aerion-core"] --> GPU
    AerionCore --> Scene

    Render["verion-render"] --> GPU
    Render --> Scene
    Render --> Stylize
    Render --> Denoise

    Metal["verion-gpu-metal (macOS)"] --> GPU
    Metal --> Scene
    Vulkan["verion-gpu-vulkan (non-macOS)"] --> GPU
    Vulkan --> Scene

    AerionMetal["aerion-metal (macOS)"] --> AerionCore
    AerionMetal --> GPU
    AerionMetal --> Metal
    AerionMetal --> Scene

    CLI["verion-render-cli"] --> Render
    CLI --> IO
    CLI --> Metal
    CLI --> Vulkan

    Viewer["verion-viewer"] --> Render
    Viewer --> IO
    Viewer --> Metal
    Viewer --> Vulkan
    Viewer --> AerionMetal

    Py["verion-py"] --> Render
    Py --> IO
    Py --> AerionCore
    Py --> Metal
    Py --> Vulkan
    Py --> AerionMetal

    CAPI["verion-capi"] --> Render
    CAPI --> IO
    CAPI --> AerionCore
    CAPI --> Metal
    CAPI --> Vulkan
    CAPI --> AerionMetal
```

> **Dependency invariant**: Core crates (`verion-scene`, `verion-gpu`, `verion-stylization`, `verion-render`, `verion-render-io`, `aerion-core`) have zero dependencies on any GPU API. Platform-specific backends (`verion-gpu-metal`, `verion-gpu-vulkan`, `aerion-metal`) are conditionally linked via Cargo target tables in the front-end crates.

---

## 3. GPU Backend Contract

All path-tracing front ends program exclusively against the traits in `crates/verion-gpu/src/lib.rs`: `RayTracingBackend` and `Accumulation`.

### `RayTracingBackend` Trait

| Method | Signature / Behavior |
|---|---|
| `context()` | Opens the default ray-tracing GPU device and command queue (`MetalContext` requiring Apple M3+ `supportsRaytracing()`, or `VulkanContext` requiring Vulkan 1.2 + ray query extensions). |
| `memory(ctx)` | Returns `MemoryUsage { budget, allocated, uploaded }` in bytes against the device's recommended working set / budget. |
| `new(ctx, scene)` | Packs the scene via `verion_gpu::pack::pack`, uploads flat buffers and textures (with GPU mipmap generation), and builds BLAS/TLAS acceleration structures. |
| `update(&mut self, scene, changes)` | Executes an incremental `pack::UpdatePlan` derived from `Scene::take_changes`, returning `UpdateReport { blases_built, tlas_built, bytes_uploaded }`. |
| `set_camera(&mut self, cam)` | Replaces `pack::View` without touching acceleration structures or geometry buffers. |
| `set_multiscatter(&mut self, on)` | Toggles GGX/dielectric multiple-scattering energy compensation (`params[29]`, default `true`). |
| `set_path_config(&mut self, config)` | Sets `PathConfig { max_depth: 8, rr_start_depth: 2, indirect_clamp: 0.0 }` (`max_depth` clamped to `1..=32`). Non-zero `indirect_clamp` is biased and rejected in Reference mode. |
| `set_guiding(&mut self, on)` | Enables unbiased GPU online spatial-hash path guiding (`guide_resolve.slang`, 16,384 cells × 8×8 equal-area octahedral bins, defensive 50/50 BSDF + Guiding MIS; allowed in Reference mode). |
| `set_vcm_config(&mut self, config)` | Configures `Integrator::Vcm` (light path ratio, photon merge radius/alpha, caustic guiding). |
| `set_integrator(&mut self, integrator)` | Selects `Integrator::Megakernel` (default), `Integrator::Wavefront`, or `Integrator::Vcm`. |
| `set_stage_timing(&mut self, on)` | Wavefront only: separates extend and shade GPU timing into `Accumulation::stage_seconds()`. |
| `set_adaptive(&mut self, adaptive)` | Enables `Option<Adaptive>` (`threshold: 0.02`, `min_spp: 16`) for subsequent accumulations. |
| `set_restir(&mut self, restir)` | Enables `Option<Restir>` (`di: true, gi: false, candidates: 4, history: 4, spatial_radius: 6, spatial_samples: 2`). Must be `None` in Reference mode. |
| `set_seed(&mut self, seed)` | Sets `params[43]` PRNG stream offset (`0` by default) for independent evaluation runs. |
| `set_nrc(&mut self, nrc)` | Enables `Option<NrcSettings>` (`batch: 16384, warmup_steps: 128, steps_per_spp: 1, trust: 0.5`). Excludes ReSTIR; must be `None` in Reference mode. |
| `new_accumulation(&self, w, h, lighting)` | Allocates running-sum radiance buffer (`accum`), optional 65-float/px `LightingAovs` buffer (`lighting`), optional `pixelStats` (adaptive), and optional 80-float/px `restir` reservoirs. |
| `accumulate(&self, acc, samples)` | Traces up to `samples` additional paths per pixel and synchronizes with the GPU. |
| `render_normals` / `render_aovs` / `render_gbuffer` | Traces primary-hit G-Buffer passes (`normals`, `albedo`, `depth`, `object_id`, `material_id`, 16-sample stratified `coverage`, `motion`, `uv`, `face_sdf`, `tangent`). |
| `ensure_gbuffer(&self, acc)` | Populates and caches GPU-side primary-hit buffers on `acc` and returns host copies. |
| `render_stylized(&self, acc, scene, grade)` | Runs `stylize_ambient`, `stylize`, and `postprocess` on the GPU directly from `acc`'s lighting AOVs and cached G-Buffer, reading back only the final `[f32; 3]` beauty buffer. |
| `reproject_restir(&self, prev, cur)` | Dispatches `restir_reproject.slang` to warp previous-frame DI/GI reservoirs into `cur` via the Motion Vector G-Buffer (skipped when ReSTIR is off, Motion Blur or DoF is active, sizes differ, or `cur` already has samples). |

### Incremental Scene Updates (`pack::UpdatePlan`)

When `Scene::take_changes()` produces a `Changes` mask, `UpdatePlan::new` minimizes GPU work:

| Scene Change | Reused on GPU | Rebuilt / Re-uploaded |
|---|---|---|
| Camera only | All geometry, textures, BLAS, TLAS | `View` (and reset accumulation) |
| Material edit | BLAS, TLAS, vertex/index buffers | Material table, `TextureSet` (if image list changed), emitters, instance table |
| Light edit | BLAS, TLAS, geometry/material tables | Light table, sky, environment alias tables (skipped if `env_key` unchanged) |
| Instance transform | Every BLAS, vertex/index buffers | Instance table, TLAS, emitters |
| Mesh deformation | Every other BLAS | Vertex tables (in-place), affected BLASes only, TLAS, emitters |
| Topology / add / remove (`geometry`) | Compiled pipelines | All tables, BLASes, TLAS |

### `Accumulation` Trait

Provides readback and telemetry for one render target:
- `samples() -> u32`: Maximum samples taken by any pixel.
- `gpu_seconds() -> f64` and `stage_seconds() -> Option<[f64; 2]>`: Total GPU execution time and optional wavefront `[extend, shade]` breakdown.
- `train_seconds() -> f64`: GPU time spent training the Neural Radiance Cache.
- `wavefront_bytes()`, `restir_bytes()`, `nrc_bytes()`: GPU memory footprints of auxiliary buffers.
- `mean() -> Vec<[f32; 3]>`: Per-pixel linear HDR mean radiance (row-major from top-left).
- `lighting() -> Option<LightingAovs>`: First-hit lighting split (`direct_diffuse`, `indirect_diffuse`, `specular`, `transmission`, `emission`, `visibility`, plus 4 per-light slots `light_u`, `light_response`, `light_s`, `light_dir`, `light_lit`).
- `sample_counts() -> Option<Vec<u32>>` and `active_pixels() -> usize`: Adaptive sampling convergence state.

### Accelerators & Denoising Subsystems

- **Adaptive Sampling (`Adaptive`)**: Stops tracing a pixel once `n >= min_spp` (`16`) and its luminance standard error satisfies $\sqrt{\text{Var} / n} \le \text{threshold} \cdot \max(\bar{L}, 0.05)$ (`threshold = 0.02`, 3 floats/px in `pixelStats`). Because stopping depends on the pixel's own sample estimate, adaptive renders are slightly biased and disallowed in Reference mode.
- **ReSTIR DI & GI (`Restir`, `RESTIR_FLOATS_PER_PIXEL = 80`)**: Uses two 28-float ping-pong reservoir halves (swapped by sample parity `params[6] & 1`) plus 24 floats of per-frame GI scratch:
  - **DI**: Draws `candidates` (default `4`) initial emitter candidates via O(1) Vose alias sampling, merges temporal and `spatial_samples` (`2`) neighbors within `spatial_radius` (`6` px) capped at `history` (`4`), and applies Bitterli 2020 Algorithm 6 visibility-checked unbiased MIS (`zNorm`).
  - **GI**: Reconnects second-hit points from temporal/spatial neighbors using Jacobian validation (`RESTIR_MAX_JACOBIAN = 5.0`), normal/roughness/position/object-material compatibility checks, and bounded `m` normalization in `giFinish`.
  - **Fallback rules**: Skipped when camera aperture > 0 (DoF), camera motion blur is active (`params[98] > 0`), transmission > 0, `sssEff > 0.01`, or roughness $\alpha < 0.15$ (`RESTIR_MIN_ALPHA`). ReSTIR GI is disabled when `LightingAovs` are active (Stylized mode).
- **Neural Radiance Cache (`NrcSettings`, `NrcNet`)**: An online-trained multiresolution hash grid (`8` levels, `32768` entries/level, `2` fp32 features/entry; resolution $\lfloor 16 \cdot 1.5^l \rfloor$) concatenated with the surface normal (`NRC_IN = 19`) feeding a 3-layer fp32 MLP (`19 -> 32 -> 32 -> 3`, ReLU hidden activations, Softplus output). Trained online via Adam (`lr = 1e-2`) on relative L2 loss $(y - t)^2 / (y^2 + 0.01)$ from self-bootstrapped short paths (`nrc_collect`, `nrc_train`, `nrc_adam`). At `depth == 1` on purely diffuse bounces, the path terminates and queries `nrcQuery(p, n)`. A 32×32 screen tile validator (`nrc_validate`, `NRC_VAL_BOUNCES = 6`) computes per-tile bias against physical bounces and sets fallback bits in `params[49..80]` whenever error exceeds `trust` (`0.5`).
- **Intel Open Image Denoise (`verion-denoise`)**: Loaded dynamically at runtime (`VERION_OIDN_LIB` -> host-registered library such as Blender's bundled OIDN -> platform system paths). Runs the OIDN 2.x `RT` filter with `hdr = true` and `cleanAux = true` (using noise-free primary-hit albedo and normal AOVs). `LightingAovs::denoise_radiance` batches all non-zero radiance planes through `Denoiser::denoise_many` to amortize filter setup and GPU auxiliary uploads.

### Pipeline Specialization Constants

To prevent unused feature paths from inflating shader register pressure and hurting GPU occupancy, `shaders/include/pt_core.slang` declares ten `[SpecializationConstant]` booleans (`PipelineSpec`, keyed by `u16`):

| Constant Name | Metal Function Constant | SPIR-V Spec Constant ID | Effect when `false` |
|---|---|---|---|
| `restirCompiled` | `[[function_constant(0)]]` | `0` | Compiles out ReSTIR DI/GI reservoir resampling and G-Buffer writes |
| `nrcCompiled` | `[[function_constant(1)]]` | `1` | Compiles out NRC hash-grid/MLP query and `depth == 1` path termination |
| `sssCompiled` | `[[function_constant(2)]]` | `2` | Compiles out Random-Walk SSS and Beer-Lambert water probing when the scene has no material with `subsurface > 0` or `volume_density > 0` |
| `lightingCompiled` | `[[function_constant(3)]]` | `3` | Compiles out the `LightingAovs` lobe split, visibility counters, and per-light slot writes in Physical / Reference mode |
| `transmissionCompiled` | `[[function_constant(4)]]` | `4` | Compiles out rough dielectric refraction, Walter BTDF NEE, and spectral dispersion when no material has `transmission > 0` or `dispersion > 0` |
| `layeredBsdfCompiled` | `[[function_constant(5)]]` | `5` | Compiles out clearcoat, Charlie sheen, thin-film iridescence, anisotropic GGX, and Chiang (2016) Hair BSDF when unused |
| `alphaCompiled` | `[[function_constant(6)]]` | `6` | Compiles out stochastic opacity lookups and transparent shadow loops when all materials are opaque |
| `deferredShadowCompiled` | `[[function_constant(7)]]` | `7` | Emits deferred NEE shadow rays from `wf_shade` into `wf_shadow` (zero `RayQuery` register pressure in `wf_shade`) |
| `volumesCompiled` | `[[function_constant(8)]]` | `8` | Compiles out heterogeneous 3D volume DDA Woodcock Delta Tracking and Ratio Tracking when `volume_count == 0` |
| `shaderGraphCompiled` | `[[function_constant(9)]]` | `9` | Compiles out the GPU Procedural Shader Node Graph VM (`shader_graph.slang`) when no material attaches a `ShaderGraph` |

The shared `sceneExt` storage buffer (Metal buffer `21` in `pathtrace` / `28` in `wf_shade`; Vulkan binding `20` / `27`) carries both heterogeneous 3D volume headers + padded conservative 16³ DDA majorant grids (`params[116..117]`) and compiled per-material procedural shader graph bytecode (`params[118..119]`).

### Metal vs. Vulkan Backend Parity

| Feature / Capability | `verion-gpu-metal` (macOS) | `verion-gpu-vulkan` (Windows / Linux) |
|---|---|---|
| **Hardware Requirement** | Apple Silicon M3 or later (`device.supportsRaytracing()`) | Vulkan 1.2 + `VK_KHR_acceleration_structure`, `VK_KHR_ray_query`, `VK_KHR_deferred_host_operations` |
| **Shader Artifact Format** | Compiled MSL (`.metal`) embedded via `include_str!` | Compiled SPIR-V 1.5 (`.spv`) embedded via `include_bytes!` + runtime SPIR-V binding reflection |
| **Texture Heap (`TexHeap`)** | Metal Argument Buffer at `[[buffer(0)]]` (`RGBA16Float`, `MTLBlitCommandEncoder::generateMipmapsForTexture`) | Descriptor Set 1 (`PARTIALLY_BOUND`, `R16G16B16A16Sfloat`, `vkCmdBlitImage` mip chain) |
| **Megakernel & Wavefront** | Full parity | Full parity |
| **Adaptive Sampling** | Full parity | Full parity |
| **ReSTIR DI / GI & Motion Reprojection** | Full parity | Full parity |
| **GPU Stylization & PostProcess** | Full parity | Full parity |
| **Specialization Constants** | `restirCompiled` (0), `nrcCompiled` (1), `sssCompiled` (2), `lightingCompiled` (3) | `restirCompiled` (0), `sssCompiled` (2), `lightingCompiled` (3) |
| **Neural Radiance Cache (NRC)** | Implemented (`NrcNet` + `nrc_*.metal`) | Not yet ported (`set_nrc(Some(_))` returns an error; `.spv` shaders are compiled and validated) |
| **Shader Execution Reordering (SER)** | N/A | Probed via `DeviceInfo::ser` (`VK_EXT` / `VK_NV`) and `ray_tracing_pipeline` for future use |
| **Aerion Real-Time Engine** | Implemented (`aerion-metal`) | Implemented (`aerion-vulkan`, SPIR-V 1.5, Negative Viewport Height, wired into Viewer/Python/C-API) |

---

## 4. Slang Shader Inventory

All GPU shaders are authored once in Slang (`slangc` `2026.21`, pinned in `mise.toml`) and precompiled into repository artifacts so Rust builds never require `slangc` at compile time.

### Compilation & `sources.cksum` Verification

- **Verion shaders (`scripts/shaders.sh` / `mise run shaders`)**: Iterates over every `shaders/*.slang` file (entry point name matches file stem, `-stage compute`) and compiles two targets:
  - **Metal MSL**: `slangc <src> -target metal -entry <name> -stage compute -o crates/verion-gpu-metal/shaders/<name>.metal`
  - **Vulkan SPIR-V**: `slangc <src> -target spirv -profile spirv_1_5 -capability spvRayQueryKHR -entry <name> -stage compute -o crates/verion-gpu-vulkan/shaders/<name>.spv`
  - **Staleness verification (`mise run shaders:check`)**: Recompiles all shaders into a temporary directory to confirm clean compilation. Generated `.metal` files are compared byte-for-byte against committed files. Because `slangc` orders SPIR-V constants differently between macOS and Windows, `.spv` staleness is verified by comparing a normalized (CR-stripped) `cksum` manifest of all `shaders/*.slang` and `shaders/include/*.slang` files against `crates/verion-gpu-vulkan/shaders/sources.cksum`.
- **Aerion shaders (`scripts/aerion_shaders.sh`)**: Compiles `shaders/aerion/vbuffer.slang` (`-entry vsMain -stage vertex -entry fsMain -stage fragment`) and all 11 Aerion compute shaders into both Metal MSL (`crates/aerion-metal/shaders/*.metal`) and Vulkan SPIR-V 1.5 (`crates/aerion-vulkan/shaders/*.spv` + `sources.cksum`), verified by `mise run shaders:check`.

### Verion Path Tracer & Shared Pass Shaders (`shaders/*.slang`)

| Shader File | Entry Point | Stage / Threads | Targets | Purpose |
|---|---|---|---|---|
| `pathtrace.slang` | `pathtrace` | Compute `[8, 8, 1]` | MSL, SPIR-V | Megakernel path tracer (`params[35]` spp/dispatch, adaptive exit, bounces via `pt_core`) |
| `wf_select.slang` | `wf_select` | Compute `[8, 8, 1]` | MSL, SPIR-V | Wavefront adaptive pixel compaction into depth-0 queue (`counts[0]`) |
| `wf_args.slang` | `wf_args` | Compute `[1, 1, 1]` | MSL, SPIR-V | Wavefront GPU-side indirect dispatch argument generator (`args[3*d]`) |
| `wf_extend.slang` | `wf_extend` | Compute `[64, 1, 1]` | MSL, SPIR-V | Wavefront closest-hit `RayQuery` stage writing 4-word `hits` records |
| `wf_shade.slang` | `wf_shade` | Compute `[64, 1, 1]` | MSL, SPIR-V | Wavefront shading, inline shadow rays, next-depth queue compaction, and `finishPath` |
| `gbuffer.slang` | `gbuffer` | Compute `[8, 8, 1]` | MSL, SPIR-V | Unified primary-ray G-Buffer: normals, albedo, depth, object/material IDs, 4×4 stratified coverage, motion vectors, UV, Face SDF, strand tangent |
| `normals.slang` | `normals` | Compute `[8, 8, 1]` | MSL, SPIR-V | Standalone primary-ray world-space normal AOV (no normal maps) |
| `aov.slang` | `aov` | Compute `[8, 8, 1]` | MSL, SPIR-V | Standalone primary-ray Albedo / Depth / ObjectId AOV pass |
| `restir_reproject.slang` | `restir_reproject` | Compute `[8, 8, 1]` | MSL, SPIR-V | Cross-frame motion-vector temporal reprojection of ReSTIR DI/GI reservoirs with depth/normal/ID disocclusion rejection |
| `nrc_collect.slang` | `nrc_collect` | Compute `[64, 1, 1]` | MSL, SPIR-V | Traces short self-bootstrapping training paths for the Neural Radiance Cache |
| `nrc_train.slang` | `nrc_train` | Compute `[64, 1, 1]` | MSL, SPIR-V | Forward + backward pass of one NRC batch; accumulates gradients into `nrcG` using wave sums + float atomics |
| `nrc_adam.slang` | `nrc_adam` | Compute `[64, 1, 1]` | MSL, SPIR-V | Adam optimizer step across all NRC hash-grid and MLP parameters; clears `nrcG` |
| `nrc_infer.slang` | `nrc_infer` | Compute `[64, 1, 1]` | MSL, SPIR-V | Standalone batch inference of NRC queries (position + normal -> diffuse indirect radiance) |
| `nrc_validate.slang` | `nrc_validate` | Compute `[64, 1, 1]` | MSL, SPIR-V | 32×32 screen-tile bias validation comparing NRC output against 6-bounce physical paths to populate fallback masks |
| `stylize_ambient.slang` | `stylize_ambient` | Compute `[64, 1, 1]` | MSL, SPIR-V | Per-material indirect diffuse & albedo reduction (8 atomic banks) for `HybridSurface::gi` (shared with Aerion) |
| `stylize.slang` | `stylize` | Compute `[8, 8, 1]` | MSL, SPIR-V | GPU Stylization Pass executing all `StylizationLayer` effects directly from `LightingAovs` and G-Buffer (shared with Aerion) |
| `bloom_h.slang` | `bloom_h` | Compute `[8, 8, 1]` | MSL, SPIR-V | Separable 1D horizontal soft-knee bright-extract and Gaussian bloom pass feeding `postprocess.slang` (shared with Aerion) |
| `postprocess.slang` | `postprocess` | Compute `[8, 8, 1]` | MSL, SPIR-V | GPU PostProcess pass: separable vertical bloom, screen-space outlines, color grading, chromatic aberration, FXAA, Bokeh DoF, Motion Blur (shared with Aerion) |

### Shared Include Modules (`shaders/include/*.slang`)

| Include File | Role |
|---|---|
| `pt_core.slang` | Core path tracer: bindings 0..17 + binding 19 (`restir`/`nrcP`), PCG + Cranley-Patterson R2 QMC sampler, alias sampling, anisotropic GGX BSDF evaluation/sampling (`evalLobes`, `evalTransmissive`, `reflectivePdf`), Random-Walk SSS (`randomWalkSss`), Beer-Lambert water attenuation, ReSTIR DI/GI (`restirDI`, `restirGIPrepare`, `giFinish`), and `generatePath` / `traceClosest` / `shadePath` / `finishPath` |
| `terminator.slang` | Scale-invariant ray-origin offset (`offsetRay`, `offsetRayT`) and Hanika (2021) smooth-shading shadow terminator shading-point offset (`shadingPointOffset`, `terminatorLift`), shared by Verion PT and Aerion |
| `stylize_core.slang` | Shared per-pixel GPU stylization evaluator (`evalStylizePixel`) with per-material `layer_flags` gating, lazy G-Buffer loads, and `active_slot_mask` filtering; included by `stylize.slang` and Aerion's fused `upsample_stylize.slang` |
| `wf_state.slang` | Wavefront SoA path state serialization (`storePath`, `loadPath`), queue buffers, and indirect arg bindings (20..25) |
| `tex_heap.slang` | `ParameterBlock<TexHeap>` declaring `Texture2D<float4> textures[1024]` and `SamplerState linearSampler` |
| `ggx_albedo.slang` | Constant `GGX_ALBEDO_N = 32` matching `crates/verion-gpu/tables/ggx_albedo.f32` (1024 floats) |
| `sheen_albedo.slang` | Constant `SHEEN_ALBEDO_N = 16` matching `crates/verion-gpu/tables/sheen_albedo.f32` (256 floats) |
| `dielectric_albedo.slang` | Constants `DIEL_ALBEDO_N = 16`, `DIEL_ALBEDO_N_IOR = 9` matching `crates/verion-gpu/tables/dielectric_albedo.f32` (4608 floats) |
| `nrc_net.slang` | NRC multiresolution hash grid + MLP layout constants, trilinear corner lookup, and forward pass (`nrcForward`, `nrcQuery`) |
| `nrc_backward.slang` | NRC backpropagation (`nrcTrainSample`) with wave-reduced gradient atomics (`nrcAddWave`) |
| `nrc_trace.slang` | Shared diffuse-bounce path traversal helper used by `nrc_collect.slang` and `nrc_validate.slang` |

### Aerion Real-Time Engine Shaders (`shaders/aerion/*.slang`)

| Shader File | Entry Point(s) | Stage / Threads | Target | Purpose |
|---|---|---|---|---|
| `cull_indirect.slang` | `cull_indirect` | Compute `[64, 1, 1]` | MSL | GPU-driven frustum + previous-frame Hi-Z occlusion culling; writes 20-byte indirect indexed draw commands |
| `vbuffer.slang` | `vsMain`, `fsMain` | Vertex + Fragment | MSL | Rasterizes `(instanceId, primId)` into `RG32Uint` V-Buffer with `Depth32Float` testing and `op < 0.005` alpha cutout |
| `hiz_downsample.slang` | `hiz_downsample` | Compute `[16, 16, 1]` | MSL | Power-of-two `groupshared` 5-mip-per-dispatch conservative max-depth Hi-Z pyramid reduction (2 dispatches, 1 barrier) |
| `resolve_gbuffer.slang` | `resolve_gbuffer` | Compute `[8, 8, 1]` | MSL | High-occupancy native-resolution G-Buffer decode from V-Buffer (no RayQuery/BSDF; optional `uvSdf`/`tangent` gated on stylization demand) |
| `resolve_direct.slang` | `resolve_direct` | Compute `[8, 8, 1]` | MSL | Perspective-correct barycentric + `SampleGrad` decode, `writeLightingCompiled` specialization constant, Hanika shadow terminator offset, Hardware RayQuery direct shadows (delta + area + IBL), SSS wrap shading, and 4-layer alpha + Beer-Lambert water compositing |
| `gi_trace.slang` | `gi_trace` | Compute `[8, 8, 1]` | MSL | Hybrid Dynamic GI & Reflections: 8-step Screen-Space Depth Trace, Hardware RayQuery fallback, 262,144-cell Spatial Hash Grid lookup/deposit, backlit SSS thickness probe, multi-bounce glass refraction, and linearized Horizon-Based GTAO |
| `gi_cache_resolve.slang` | `gi_cache_resolve` | Compute `[256, 1, 1]` | MSL | Decodes fixed-point (`1024x`) atomic hash-grid deposits into fp32 radiance, applies temporal EMA decay, and evicts stale cells |
| `svgf_temporal.slang` | `svgf_temporal` | Compute `[8, 8, 1]` | MSL | Motion-vector temporal reprojection and independent per-lobe variance clamping (Direct, Indirect GI, Specular) |
| `svgf_atrous.slang` | `svgf_atrous` | Compute `[8, 8, 1]` | MSL | Variance-guided edge-avoiding À-Trous wavelet filter with separate per-lobe edge-stopping functions |
| `upsample_lighting.slang` | `upsample_lighting` | Compute `[8, 8, 1]` | MSL | Joint-bilateral lift of filtered internal-resolution lighting textures to native resolution; writes native beauty (and optional 65-float `LightingAovs`) |
| `stylize_ambient_tex.slang` | `stylize_ambient_tex` | Compute `[64, 1, 1]` | MSL | Texture-backed ambient diffuse/albedo reduction directly from filtered Aerion `indirect` texture for fused composed stylization |
| `upsample_stylize.slang` | `upsample_stylize` | Compute `[8, 8, 1]` | MSL | Fused joint-bilateral upsample + `evalStylizePixel` in one pass, eliminating the 540 MB 1080p intermediate `final_lighting` buffer in composed Aerion Stylized mode |

---

## 5. Development, Build, Test, and Benchmark Workflows

Toolchains are managed via `mise.toml` (Rust `1.99` with `rustfmt` & `clippy`, `lefthook 2.1.5`, `jq 1.8`, `cargo-deny`, `slangc 2026.21`, Python `3.12`, `mitsuba 3.7.1`, `flip-evaluator 1.7`, and `maturin 1.16`).

### Canonical Verification (`mise`)

| Command | Scope | Requires GPU / `slangc`? | Description |
|---|---|---|---|
| `mise run check` | CI & pre-commit | No | Canonical verification: runs `fmt`, `clippy`, `deny`, and `test` in sequence |
| `mise run fmt` / `mise run fmt:fix` | Workspace | No | Checks or applies `cargo fmt --all` |
| `mise run clippy` | Workspace | No | Runs `cargo clippy --workspace --all-targets -- -D warnings` |
| `mise run deny` | Dependencies | No | Validates commercial-compatible licenses, bans, and sources against `deny.toml` |
| `mise run test` | Workspace | No | Runs all GPU-free unit and integration tests (`cargo test --workspace`) |
| `mise run hooks:install` | Git hooks | No | Installs `lefthook` pre-commit hooks |
| `mise run shaders` | Verion shaders | `slangc` | Recompiles `shaders/*.slang` to Metal MSL and Vulkan SPIR-V + updates `sources.cksum` |
| `mise run shaders:check` | Verion shaders | `slangc` | Fails if any committed `.metal` file or `sources.cksum` is stale or fails compilation |
| `sh scripts/aerion_shaders.sh` | Aerion shaders | `slangc` | Recompiles `shaders/aerion/*.slang` to `crates/aerion-metal/shaders/*.metal` |

### GPU, Cross-Check, Benchmark, and Blender Workflows

| Command | Platform / Requirements | Description |
|---|---|---|
| `mise run test:gpu` | Vulkan RT GPU (Windows/Linux) | Runs ignored GPU tests of `verion-gpu-vulkan` serially (`cargo test -p verion-gpu-vulkan --release -- --ignored --test-threads=1`) |
| `cargo test -p verion-gpu-metal --release -- --ignored` | Metal RT GPU (macOS M3+) | Runs hardware ray-tracing tests on Metal (`pathtrace`, `restir`, `stylize`, `aov`, `normals`, `update`, `motion_blur_spike`) |
| `mise run crosscheck` (`scripts/crosscheck.sh`) | Metal RT GPU + Mitsuba 3 + FLIP | Renders reference scenes (`box`, `walls`, `hdri`, `spot`, `normalmap`, `coat` at 512×384, 1024 spp) via `verion-gpu-metal`'s `render_ppm` example and compares quantitatively against Mitsuba 3 (reporting HDR-FLIP) |
| `mise run bench` (`scripts/bench.sh`) | Metal or Vulkan RT GPU | Builds release `render-cli`, generates the 5M-triangle / four-4K-texture scale scene (`scripts/gen_scale_scene.py`), renders each `benchmarks/*.gltf` + `scale.gltf` at 1024×768 @ 1024 spp (`5` runs, min `gpu_s`), and fails on >10% regression vs. `benchmarks/baseline/<chip>-<ac\|battery>.json`. Pass `record` to update baseline. |
| `mise run test:py` (`scripts/py_test.sh`) | RT GPU + `maturin` + Blender | Builds the release `abi3` Python extension (`scripts/py_build.sh` -> `target/py`) and executes `crates/verion-py/tests/test_*.py` under plain Python 3.12 and every Blender in `~/Applications/Blender/stable` (pass `blender-only` to skip plain Python) |
| `sh scripts/blender_test.sh [test.py ...]` | RT GPU + Blender 4.5+ / 5.x | Runs `plugins/blender/tests/test_*.py` under each discovered Blender binary, comparing Verion renders against Cycles |
| `sh scripts/package_blender.sh` | macOS arm64 or Windows x64 + Blender 4.5+ + `maturin` | Builds the release `verion` `abi3` wheel via `maturin`, re-tags it with monotonic version `0.1.<git-rev-count>`, stamps `blender_manifest.toml`, validates and builds `target/blender-extension/verion-<ver>-<platform>.zip`, and smoke-tests installation + rendering in an isolated temporary Blender profile |
