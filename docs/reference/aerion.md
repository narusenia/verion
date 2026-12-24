# Aerion Real-Time Hybrid Renderer Reference

Aerion is Verion's real-time hybrid look-development and viewport engine (`crates/aerion-core`, `crates/aerion-metal`, `shaders/aerion/`). Inspired by Unreal Engine Lumen and tailored specifically for DCC workflows (Blender, Cinema 4D, Maya, and `verion-viewer`), Aerion combines a GPU-driven Visibility Buffer, hardware `RayQuery` direct lighting and shadows, a three-tier Hybrid Multi-Bounce Dynamic GI pipeline (Screen-Space Trace, Hardware `RayQuery`, and a World-Space Spatial Hash Grid Radiance Cache), texture-packed SVGF spatiotemporal denoising, and decoupled joint-bilateral upsampling.

Crucially, Aerion shares the exact `verion_scene::Scene` IR, differential `Changes` synchronization, `TexHeap` mipmapped textures, Metal BLAS/TLAS acceleration structures (`verion-gpu-metal`), PBR BSDF equations, and native-resolution GPU Stylization (`shaders/stylize.slang`, `shaders/stylize_ambient.slang`) and PostProcess (`shaders/postprocess.slang`) passes with Verion's offline Path Tracer. Editing a scene in Aerion produces consistent silhouettes, shadow boundaries, toon ramps, and post-processing when handing off to Verion PT for final production frames.

> **Physical vs. Non-Physical Metadata**: Because Aerion employs real-time approximations (screen-space tracing, spatial hash radiance caching, SVGF spatiotemporal filtering, and screen-space bokeh/motion blur), Aerion outputs are always flagged as non-physical (`physical = false`) in metadata and C/Python APIs, whereas Verion Reference mode bypasses all stylization and approximations.

---

## 1. Architecture Overview

Aerion is partitioned into a GPU-API-independent core crate and backend-specific executors:

| Layer | Crate / Path | Responsibilities |
|---|---|---|
| Core Contracts & Graph | `crates/aerion-core` | Declarative `RenderGraph` DAG compiler, Kahn topological sort, resource lifetime intervals, `RenderOptions`, `CameraMatrices` (Metal/Vulkan `[0, 1]` Z NDC + Gribb-Hartmann frustum planes), `Halton(2, 3)` jitter, `InstanceBounds`, `DrawItem`, `TemporalOptions`, `GiOptions`, `FrameBudget`, `AdaptiveQualityScheduler`, `CullStats`, `FrameTimings`. |
| Metal Backend | `crates/aerion-metal` | `MetalRenderScene` (differential sync from `verion_scene::Scene` into shared GPU tables + compacted BLAS/TLAS + world-space AABBs), `MetalGraphExecutor` (cached transient allocation + single-`MTLCommandBuffer` frame batching with hardware `MTLCounterSampleBuffer` per-pass timestamps), `AerionRenderer` (pipeline management, history ping-pong, GI hash cache, Hi-Z pyramid). |
| Vulkan Backend | `crates/aerion-vulkan` | `VulkanRenderScene`, `VulkanGraphExecutor` (single command buffer per frame, automatic image-layout barriers, `vk::QueryPool` timestamp profiling), `AerionRenderer` (Negative Viewport Height V-Buffer `VkRenderPass`, SPIR-V 1.5 compute pipelines, per-frame resettable descriptor pool, optional `multiDrawIndirect`). |
| Unified Slang Shaders | `shaders/aerion/*.slang` | Single-source Slang shaders compiled to both MSL (`crates/aerion-metal/shaders`) and SPIR-V 1.5 (`crates/aerion-vulkan/shaders`): `cull_indirect`, `hiz_downsample`, `vbuffer`, `resolve_gbuffer`, `resolve_direct`, `gi_trace`, `gi_cache_resolve`, `svgf_temporal`, `svgf_atrous`, `upsample_lighting`, `stylize_ambient_tex`, `upsample_stylize`. |
| Shared Verion Shaders | `shaders/include/stylize_core.slang`, `shaders/{stylize_ambient,stylize,postprocess}.slang` | Native-resolution Stylized PBR (ToonRamp, ShadowPalette, FaceShadow SDF, HairHighlight, MatCap), screen-space outlines, optical Bokeh DoF, screen-space Motion Blur, FXAA 3.11, bloom, chromatic aberration, color grading, vignette, and film grain. |

### Differential Scene Synchronization (`MetalRenderScene`)

`MetalRenderScene::from_scene` packs geometry, materials, lights, emitters, environment map CDFs, and `TexHeap` via `verion_gpu::pack::pack`, builds Metal BLAS/TLAS structures, computes local mesh AABBs and world-space `InstanceBounds`, and generates packed 4-word GPU draw descriptors (`[index_count, index_offset, vertex_offset, instance_index]`).

Subsequent edits call `MetalRenderScene::update(scene, changes)`, which consults `pack::UpdatePlan::new(changes)` and tracks three monotonic revisions:
- `camera_rev` / `scene_rev`: Incremented on any non-empty `Changes`.
- `lighting_rev`: Incremented only when `full`, `vertices`, `materials`, `lights`, `emitters`, or `tlas` change (remains unchanged during camera-only movement).
- **Vertex deformation**: When `plan.vertices` triggers, `MetalRenderScene` snapshots the previous `positions` buffer into `prev_positions` for per-vertex skinning/morph motion vectors, updates `positions`/`uvs`/`vnormals`/`vface_sdf` in place, rebuilds only dirty BLASes, and refreshes `instance_bounds`.

---

## 2. RenderGraph DAG & Transient Resource Compiler

`aerion_core::RenderGraph` provides a lightweight, deterministic per-frame pass compiler (`crates/aerion-core/src/graph.rs`):

1. **Declaration**: Passes declare `PassKind` (`Raster`, `Compute`, `Blit`) along with `reads: Vec<ResourceId>` and `writes: Vec<ResourceId>`. Resources are registered via `add_transient` (eligible for lifetime tracking and executor caching) or `add_external` (caller-owned persistent resources).
2. **Hazard Edge Construction**: `RenderGraph::compile()` validates all `ResourceId`s (returning `GraphError::InvalidResource` on bad indices) and builds dependency edges in declaration order:
   - **RAW (Read-After-Write)**: edge from `last_writer[r]` to any reader of `r`.
   - **WAW (Write-After-Write)**: edge from `last_writer[w]` to the new writer of `w`.
   - **WAR (Write-After-Read)**: edge from every active reader in `last_readers[w]` to the new writer of `w`.
3. **Deterministic Topological Sort**: Kahn's algorithm resolves ties by selecting the lowest `PassId` first, guaranteeing stable scheduling. Any cycle yields `GraphError::CycleDetected`.
4. **Lifetime Intervals**: For each referenced resource, the compiler computes inclusive execution-order indices `ResourceLifetime { resource, first, last }`.
5. **Metal Execution (`MetalGraphExecutor`)**: Caches transient `MTLTexture` (`StorageModePrivate`) and `MTLBuffer` (`StorageModeShared`) allocations across frames while descriptors match, encodes all passes into a **single pipelined `MTLCommandBuffer`** (eliminating inter-command-buffer GPU drain stalls and allowing independent passes such as `resolve_gbuffer` and `resolve_direct` to overlap on Apple Silicon), waits once, and resolves exact nanosecond per-pass GPU durations via `MTLCounterSampleBuffer` (`AtStageBoundary` timestamps, with `MTLCommandBuffer::GPUStartTime()` / `GPUEndTime()` for exact wall-clock frame time).

`AerionRenderer` caches the compiled `FrameGraph` keyed by `GraphKey { width, height, low_w, low_h, cull, gi, temporal, atrous, upscale, compose, stylized, post }`, recompiling only when resolution or feature toggles change.

### Full Frame Pass DAG

```mermaid
flowchart TD
    CULL["cull_indirect [Compute, if gpu_culling and instances > 0] - Frustum 6-plane + Prev-frame Hi-Z -> indirect_args"]
    VIS["visibility [Raster, Native W x H] - Depth32Float + V-Buffer RG32Uint (instanceId, primId)"]
    HIZ["hiz_downsample [Compute, if gpu_culling] - 2-dispatch 5-mip groupshared max-depth R32Float pyramid"]
    GBUF["resolve_gbuffer [Compute, Native W x H, if render_scale < 1.0] - Lightweight native G-Buffer (or skip_lighting resolve_direct if Motion Blur)"]
    DIRECT["resolve_direct [Compute, Internal lowW x lowH] - V-Buffer barycentrics, SampleGrad, RayQuery shadows, multi-layer alpha and water"]
    GI["gi_trace [Compute, Internal lowW x lowH, if gi.enabled] - SS depth trace + RT fallback + 8-bounce glass/spec + backlit SSS + GTAO"]
    GICACHE["gi_cache_resolve [Compute, 262144 cells, if gi.enabled] - Fixed-point atomic decode, EMA decay and stale cell eviction"]
    TEMP["svgf_temporal [Compute, Internal lowW x lowH, if temporal.enabled] - Motion reprojection, static_frame fast path, per-lobe variance clamping"]
    ATROUS["svgf_atrous [Compute, Internal lowW x lowH, if temporal and atrous > 0] - 1..3 iterations (step 1/2/4) + Indirect GI feedback blit (iter 0 -> cur_hist)"]
    UPSAMPLE["upsample_lighting / upsample_stylize [Compute, Native W x H, if temporal or upscale] - Joint-bilateral lift (fused with stylize_core when stylized)"]
    STYLIZE["stylize [Compute, Native W x H, if stylized and !compose] - Optional stylize_ambient reduction + shared Verion stylize.slang"]
    POST["postprocess [Compute, Native W x H, if needs_outline/grade/DoF/MB/FXAA] - Bokeh DoF, FXAA 3.11, Motion Blur, Bloom, Outlines, Grade, Vignette, Grain"]

    CULL -->|indirect_args| VIS
    VIS -->|depth| HIZ
    VIS -->|depth, vbuffer| GBUF
    VIS -->|depth, vbuffer| DIRECT
    DIRECT -->|raw_lighting, raw_direct/indirect/spec/emissive| GI
    GI -->|gi_irrad, hashAccum| GICACHE
    DIRECT -.->|if !gi.enabled| TEMP
    GI -->|if gi.enabled| TEMP
    TEMP -->|cur_hist + moments| ATROUS
    DIRECT -.->|if !temporal and upscale| UPSAMPLE
    GI -.->|if !temporal and upscale| UPSAMPLE
    TEMP -.->|if atrous == 0| UPSAMPLE
    ATROUS -->|filtered textures| UPSAMPLE
    GBUF -->|hi_gbuf| UPSAMPLE
    DIRECT -.->|if !compose and stylized| STYLIZE
    GI -.->|if !compose and stylized| STYLIZE
    UPSAMPLE -->|final_beauty, final_lighting| STYLIZE
    DIRECT -.->|if !compose and !stylized and post| POST
    GI -.->|if !compose and !stylized and post| POST
    UPSAMPLE -.->|if !stylized and post| POST
    STYLIZE -->|out_color| POST
```

> **Note on `postprocess` activation**: `post_on` evaluates to `needs_outline || opts.grade.has_effects() || dof_coc > 0.0 || motion_blur_on || opts.anti_aliasing`, where `needs_outline` is `opts.stylized && tables.needs_outline`. Stylized scenes without active outlines or post effects skip `postprocess` entirely and write straight to `final_beauty`. When `stylized` is `true`, `write_lighting` is automatically forced to `true` so active light slots in `LightingAovs` are populated for `stylize_core.slang`.

---

## 3. Complete Options & Diagnostics Reference

### `RenderOptions` (`crates/aerion-metal/src/renderer.rs`)

Constructed via `RenderOptions::new(width, height)`.

| Field | Type | Default | Description |
|---|---|---|---|
| `width` | `u32` | *(arg)* | Native output width in pixels (clamped to `>= 1`). |
| `height` | `u32` | *(arg)* | Native output height in pixels (clamped to `>= 1`). |
| `near` | `f32` | `0.01` | Perspective camera near clip plane (meters). |
| `far` | `f32` | `1000.0` | Perspective camera far clip plane (meters). |
| `write_lighting` | `bool` | `false` | Populates Verion's 65-float/px `LightingAovs` buffer (`4` light slots + visibility). Auto-enabled when `stylized == true`. |
| `stylized` | `bool` | `false` | Executes Verion's GPU Stylization (`stylize_ambient`, `stylize`) and PostProcess outlines at native resolution. |
| `grade` | `PostGrade` | `PostGrade::default()` | Post-process grading & cinematic effects (`exposure: 0.0`, `saturation: 1.0`, `white_balance: [1.0; 3]`, `bloom_intensity: 0.0`, `bloom_threshold: 1.0`, `bloom_radius: 4.0`, `chromatic_aberration: 0.0`, `contrast: 1.0`, `vignette_intensity: 0.0`, `vignette_smoothness: 0.5`, `grain_intensity: 0.0`, `sharpen: 0.0`). |
| `temporal` | `TemporalOptions` | `TemporalOptions::default()` | SVGF temporal stabilization, Halton jitter, À-Trous filter, and internal lighting resolution scale (A3). |
| `gi` | `GiOptions` | `GiOptions::default()` | Hybrid Dynamic GI, glossy/glass specular reflections, Spatial Hash Cache, and GTAO settings (A4). |
| `area_light_samples` | `u32` | `2` | Area light RayQuery sample budget (`>= 1`). For `<= 8` emissive triangles (`emitter_count <= area_light_samples`), distributes samples across every triangle directly; otherwise uses `O(1)` alias table importance sampling. |
| `env_diffuse_scale` | `f32` | `1.0` | Placeholder sky/HDRI ambient fill multiplier in `resolve_direct`. Automatically overridden to `0.0` when `gi.enabled == true` to avoid double-counting indirect sky radiance. |
| `multiscatter` | `bool` | `true` | Enables Turquin/GGX multiple-scattering energy compensation using the precomputed `ggx_albedo` LUT. |
| `gpu_culling` | `bool` | `true` | Enables `cull_indirect` frustum culling, indirect draws (`MTLDrawIndexedPrimitivesIndirectArguments`), and `hiz_downsample` (A5). |
| `hiz_culling` | `bool` | `true` | Enables previous-frame Hi-Z depth pyramid occlusion testing inside `cull_indirect` (requires `gpu_culling == true`). |
| `anti_aliasing` | `bool` | `false` | Enables perceptual-luma FXAA 3.11 in `postprocess.slang`. |

### `TemporalOptions` (`crates/aerion-core/src/scene.rs`)

| Field | Type | Default | Description |
|---|---|---|---|
| `enabled` | `bool` | `false` | Enables `svgf_temporal` reprojection, ping-pong history slots, and `svgf_atrous` denoising. |
| `jitter` | `bool` | `false` | Enables 16-sample `Halton(2, 3)` sub-pixel camera jitter in `[-0.5, +0.5]` px (applied only when `enabled == true`). |
| `max_history` | `u32` | `32` | Maximum temporal accumulation length in frames; sets minimum blend factor `minAlpha = 1.0 / max_history`. |
| `atrous_iterations` | `u32` | `2` | Number of edge-avoiding À-Trous wavelet iterations (`0..=3`, clamped to `3` in `AerionRenderer`). Step sizes are `1, 2, 4`. |
| `render_scale` | `f32` | `1.0` | Internal lighting resolution scale clamped to `[0.5, 1.0]` (e.g., `0.67` maps 1080p to `1286×724` / ~720p). V-Buffer, native G-Buffer, Stylization, Outlines, and PostProcess always run at native resolution. |

`TemporalOptions::internal_size(width, height)` returns `(width, height)` directly if `(scale - 1.0).abs() < 1e-3`, otherwise rounds `width * scale` and `height * scale` clamped to `[1, native]`.

### `GiOptions` (`crates/aerion-core/src/scene.rs`)

| Field | Type | Default | Description |
|---|---|---|---|
| `enabled` | `bool` | `false` | Enables `gi_trace` (1 diffuse GI ray/px + glossy/glass reflections + GTAO) and `gi_cache_resolve`. |
| `screen_space_trace` | `bool` | `true` | Enables 8-step screen-space depth marching against the current G-Buffer before Hardware `RayQuery` fallback. |
| `specular_reflections` | `bool` | `true` | Enables hybrid glossy/metallic/clearcoat/glass specular reflection rays when `rough < 0.45 \|\| metallic > 0.25 \|\| coat > 0.1 \|\| transmission > 0.01`. |
| `hash_cache` | `bool` | `true` | Enables the 262,144-cell World-Space Spatial Hash Grid Radiance Cache for multi-bounce GI. |
| `cell_size` | `f32` | `0.0` | Base world-space hash cell size in meters near the camera. When `<= 0.0`, auto-scales from scene bounds as `(max_extent / 40.0).clamp(0.05, 0.5)` (fallback `0.1`). |
| `max_radiance` | `f32` | `8.0` | Indirect radiance luminance firefly clamp (`0.0` disables clamping). |
| `cache_decay` | `f32` | `0.90` | Per-frame temporal retention factor clamped to `[0.0, 0.98]` in `gi_cache_resolve`. |
| `ambient_occlusion` | `bool` | `true` | Enables short-range horizon-based GTAO + Jimenez multi-bounce AO + Lagarde specular occlusion. |
| `ao_radius` | `f32` | `0.45` | World-space GTAO horizon search radius in meters (clamped to `[0.05, 8.0]`). |
| `ao_strength` | `f32` | `0.85` | GTAO darkening exponent (clamped to `[0.0, 2.0]`). |

### `FrameBudget`, `AdaptiveQualityOptions`, & `AdaptiveQualityScheduler` (`crates/aerion-core/src/scene.rs`)

| Struct / Field | Type | Default | Description |
|---|---|---|---|
| `FrameBudget::target_fps` | `f32` | `60.0` | Target frame rate; `max_frame_ms()` returns `1000.0 / target_fps.max(1.0)` (`16.67 ms` at 60 FPS). |
| `AdaptiveQualityOptions::enabled` | `bool` | `false` | Enables dynamic adjustment of `TemporalOptions`. |
| `AdaptiveQualityOptions::target_fps` | `f32` | `60.0` | Frame budget target passed to `FrameBudget`. |
| `AdaptiveQualityOptions::min_render_scale` | `f32` | `0.5` | Lower bound for `temporal.render_scale` (clamped to `[0.5, 1.0]`). |
| `AdaptiveQualityOptions::max_render_scale` | `f32` | `1.0` | Upper bound for `temporal.render_scale` (clamped to `[min_render_scale, 1.0]`). |
| `AdaptiveQualityOptions::allow_atrous_scaling` | `bool` | `true` | Allows stepping `temporal.atrous_iterations` down to `0` once `min_render_scale` is reached. |

`AdaptiveQualityScheduler::record_and_adjust(gpu_ms, opts, &mut temporal)` smooths frame times with an exponential moving average (`ema = ema * 0.75 + gpu_ms * 0.25`) and uses asymmetric hysteresis with cooldowns to prevent oscillation:
- **Over budget (`ema_gpu_ms > budget_ms * 1.06`)**: First reduces `render_scale` in `-0.08` increments (rounded to `0.01`) down to `min_render_scale`. If already at `min_render_scale` and `allow_atrous_scaling` is enabled, decrements `atrous_iterations` by `1`. Sets a `4`-frame cooldown on change.
- **Generous headroom (`ema_gpu_ms < budget_ms * 0.78`)**: First restores `atrous_iterations` toward `base_atrous`, then increases `render_scale` in `+0.05` increments up to `max_render_scale`. Sets an `8`-frame cooldown on change.

### Diagnostic & Telemetry Structs

| Struct | Fields | Purpose |
|---|---|---|
| `CullStats` | `total_instances`, `visible_instances`, `frustum_culled`, `hiz_culled` (`u32`) | Atomic GPU culling counters read back after `cull_indirect` via `AerionRenderer::last_cull_stats()`. |
| `PassTiming` | `name: String`, `kind: PassKind`, `gpu_ms: f64` | Exact GPU execution duration of a single Render Graph pass. |
| `FrameTimings` | `passes: Vec<PassTiming>`, `total_gpu_ms: f64`, `cpu_ms: f64` | Full frame profiling breakdown returned by `AerionRenderer::render()`. |
| `SceneSyncReport` | `meshes`, `instances`, `triangles`, `blases_rebuilt`, `tlas_rebuilt`, `materials_updated`, `bytes_uploaded` | Differential upload statistics returned by `MetalRenderScene::from_scene()` and `update()`. |

---

## 4. Subsystem Deep Dives

### 4.1 GPU-Driven Visibility Buffer & Frustum / Hi-Z Occlusion Culling (`A5`)

#### `cull_indirect.slang` (`[numthreads(64, 1, 1)]`)
Evaluates one scene instance per thread against two stages and writes a 20-byte indexed indirect draw command (`indexCount`, `instanceCount` = `1` or `0`, `indexStart`, `baseVertex = 0`, `baseInstance`) compatible with both Metal (`MTLDrawIndexedPrimitivesIndirectArguments`) and Vulkan (`VkDrawIndexedIndirectCommand`):
1. **6-Plane Frustum Test**: Extracts 6 inward-pointing normalized Gribb-Hartmann planes from the current column-major `view_proj` matrix (`[0, 1]` Z NDC). For each plane, tests the positive-vertex (`p-vertex`) of the instance's conservative world-space AABB (`InstanceBounds`). Any negative signed distance culls the instance and increments `cullCounters[2]`.
2. **Previous-Frame Hi-Z Occlusion Test**: Active when `opts.hiz_culling && self.hiz_valid && self.last_view_proj.is_some()`. Projects all 8 corners of the world-space AABB through `prevViewProj`:
   - If any corner crosses or lies behind the near plane (`clip.w <= 1e-4`), has `minZ <= 0.0`, or projects outside `[0, 1]` screen bounds, the instance is kept conservatively visible.
   - Computes screen-space footprint `(spanX, spanY)` in Hi-Z mip-0 texels and selects `mip = clamp(ceil(log2(maxSpan)), 0, hizMips - 1)`.
   - Samples the 4 bounding texels `(x0, y0), (x1, y0), (x0, y1), (x1, y1)` of `prevHiZ` at `mip`, takes `hizMax = max(d00, d10, d01, d11)`, and culls if `minZ > hizMax + hizBias` (`hizBias = 2.0e-5`), incrementing `cullCounters[3]`.

#### `vbuffer.slang` (`vsMain` / `fsMain`)
Rasterizes all meshes with `MTLCullMode::None` and `MTLCompareFunction::Less` depth testing into:
- `depth`: `Depth32Float` (cleared to `1.0`).
- `vbuffer`: `RG32Uint` storing `(instanceId, primId)` (cleared to `(0xFFFFFFFF, 0xFFFFFFFF)`).

The vertex shader fetches positions directly from Verion's flat `positions` and `instances` buffers using `baseIid + relIid` (`SV_StartInstanceLocation + SV_InstanceID`) and transforms with the jittered `viewProj`. When `hasTranslucent != 0`, the fragment shader evaluates material opacity (`materials[mi + 22]`) and optional opacity texture (`materials[mi + 23]`) from `TexHeap`, discarding fragments with `op < 0.005` so alpha-cutout geometry writes accurate depth and visibility IDs.

#### `hiz_downsample.slang` (`[numthreads(16, 16, 1)]`)
Builds a power-of-two `R32Float` conservative max-depth mip pyramid (base clamped to power-of-two `<= 512×256` derived from `depth`, covering every source texel conservatively via ceiling footprint bounds) using a `groupshared` **5-mip-per-dispatch** reduction. Because Aerion uses standard `[0, 1]` depth (`0` = near, `1` = far), each mip stores the maximum (farthest) depth of its covered source footprint. A 1080p pyramid completes in **2 compute dispatches and 1 `MTLBarrierScope::Textures` barrier** (`~0.19–0.32 ms`, down from 11 serial barriers at `2.1–7.86 ms`).

---

### 4.2 Direct Lighting, Hardware RayQuery Shadows, Multi-Layer Transparency & Water (`A1` / `A6`)

`resolve_direct.slang` (`[numthreads(8, 8, 1)]`) runs at internal resolution `(low_w, low_h)` and decodes the native-resolution V-Buffer at pixel center `((tid * 2 + 1) * vbufDim) / (2 * lowDim)`. It compiles two pipeline variants via `[SpecializationConstant] const bool writeLightingCompiled` (`[[function_constant(0)]]`): physical mode strips all 48 `SlotAccum` registers and `LightingAovs` writes, while stylized mode writes only the slots enabled in `active_slot_mask`.

1. **Perspective-Correct Barycentrics, Single-Load Transforms & Shadow Terminator**: Loads each hit's instance matrix once (`InstXform` + `NormalXform`), skips neighbor ray-plane intersections and UV gradients when a material binds zero textures, otherwise intersects the primary ray and its `+X`/`+Y` neighbor rays with the triangle plane (`intersectTriPlane`) to compute exact screen-space UV partials `dUVdx` and `dUVdy` (clamped to max length `0.5`) for hardware `SampleGrad` lookups, and applies the Hanika (2021) smooth-shading shadow terminator offset (`shaders/include/terminator.slang`) to ray origins.
2. **G-Buffer, Motion Vectors & Textured Roughness/Metallic Packing**: Writes Verion-compatible `normals`, `albedo_depth`, `object_ids`, `material_ids`, `coverage`, and unjittered `motion` (`prev_px - cur_px` using `prevPositions` + `prevInstances` + `prev_world_to_camera`). `uv_sdf` (interpolated `vfaceSdf`) and hair `strandTangent` writes are gated on `PackedStylize::needs_uv_sdf_tangent`. Writes L1-cached 2D `texGuideOut` (`RGBA16Float`: `(normal.xyz, depth)`) and `texIdsOut` (`RG32Uint`: `(instance + 1, material + 1)`), and packs perceptual `(rough, metallic)` into an exact fp16 integer in `texSpecOut.a` (`0..=2047`, or `-1.0` when scalar factors suffice) so `gi_trace` evaluates textured metallic/roughness reflections with zero extra VRAM.
3. **Verion PBR BSDF**: Evaluates the exact anisotropic GGX (`KHR_materials_anisotropy`) microfacet specular + Lambertian diffuse + dielectric Fresnel + Charlie sheen (`sheen_albedo` LUT) + clearcoat (`IOR = 1.5`) + optional GGX multiple-scattering (`ggx_albedo` LUT with RMS effective roughness) lobes, plus bilinear HDRI lookup. For subsurface scattering (`sss > 0.001`), applies Chiang et al. (2016) single-scattering albedo and multi-scatter diffusion length to soften shading normals toward `nPreBump` and compute wrapped diffuse shading with radial color tinting.
4. **Hardware `RayQuery` Direct Shadows**:
   - **Delta lights** (Point, Directional, Spot with quadratic cone falloff, exact `361×181` 2D bilinear IES profiles with light-frame projection, light-linking `recvMask`, and Virtual Main lights for Toon `LightingAovs`).
   - **Emissive Area Lights**: Direct per-triangle evaluation for small emitter sets (`emitterCount <= 8 && emitterCount <= area_light_samples`), or `O(1)` alias table importance sampling (`emitCdf`) for larger emitter sets, driven by spatiotemporal Interleaved Gradient Noise + R2 quasirandom blue noise.
   - **Translucent Shadow Transmittance (`shadowTransmittance`)**: Uses a loop-free single-shot `RayQuery` fast path when `has_translucent == 0` (keeping RT register occupancy high), and loops up to 8 layers accumulating `trans *= (1.0 - opacity)` when translucent geometry is present.
5. **Noise-Free Multi-Layer Alpha Compositing & Beer-Lambert Water Absorption**:
   - Zero overhead on opaque pixels (`primOp >= 0.995`).
   - For semi-transparent primary hits (`primOp < 0.995`), traces up to **4 additional layers** along the primary camera ray via `RayQuery` while `max(remain) > 0.02`, evaluating full direct lighting, normal maps, SSS, and opacity at each hit and compositing front-to-back.
   - **Volume Water (`volDensity > 0.0 && outside`)**: Computes spectral absorption `waterSigmaA = ((1.0 - volAbs) * 0.34 + 0.05) * volDensity` and a shadowed directional-sun volume scatter term (`wSunScatter`). Over the underwater ray distance `stepT` to the seabed, applies Beer-Lambert transmittance `wTrans = exp(-waterSigmaA * stepT)` and adds emerald in-scattered volume body color `(1.0 - wTrans) * waterBodyColor`.
   - **Guide Promotion & Continuous Alpha GI**: Volume water keeps its primary guide (`giWeight = 1.0`) so `gi_trace` renders crisp rippled surface reflections; thin alpha cards (clouds, mist, wakes, birds) estimate continuous front-layer ambient GI and promote the first solid/water surface behind (`opL >= 0.35 || lVolDens > 0.0`) into `texGuideOut`/`texIdsOut` with appropriately attenuated `giWeight` stored in `texIndirectOut.w`.

---

### 4.3 Hybrid Multi-Bounce Dynamic GI & Reflections (`A4`)

Implemented in `gi_trace.slang` (`[numthreads(8, 8, 1)]`) and `gi_cache_resolve.slang` (`[numthreads(256, 1, 1)]`), Aerion's GI integrates 1 diffuse GI ray/px plus selective specular/glass chains:

#### 1. World-Space Spatial Hash Grid Radiance Cache
- **Capacity**: `HASH_CAPACITY = 262,144` cells (`2^18`), using three `StorageModePrivate` buffers (~20 MB total): `hashKeys` (`1 MB`), `hashAccum` (`4 MB`, 4 `uint`s/cell), and `hashRadiance` (`4 MB`, 4 `float`s/cell: `radR, radG, radB, weight`).
- **Adaptive LOD & Quantization (`hashCell`)**: Cell size scales with distance from the camera across 7 LOD levels (`0..=6`): `lod = clamp(floor(log2(max(dist / max(baseCell * 16.0, 0.5), 1.0))), 0, 6)`, `cell = baseCell * 2^lod`. Normals are quantized to 6 principal axis buckets (`±X, ±Y, ±Z`). Two PCG hashes generate the table slot (`h1 & HASH_MASK`) and a non-zero 32-bit signature `sig = max(h2, 1)`. Collisions resolve via 4-slot linear probing (`InterlockedCompareExchange` on `hashKeys`).
- **Fixed-Point Atomic Deposits**: Primary diffuse hits deposit incoming hemisphere radiance `clamp(rad, 0, 64)` scaled by `FIXED_SCALE = 1024.0` via `InterlockedAdd` (capped at `32,768` samples/cell/frame to prevent 32-bit overflow).
- **Temporal EMA Resolve & Eviction (`gi_cache_resolve.slang`)**: Converts accumulated fixed-point sums back to floating-point, clears `hashAccum`, blends into `hashRadiance` via `alpha = clamp(max(1 - decay, count / (prevW * decay + count)), 0.05, 1.0)` with weight capped at `64.0`, and decays/evicts unvisited cells once `nextW < 0.05`.
- **Dynamic Lighting Fast Decay**: Whenever `MetalRenderScene::lighting_rev` changes (light move/toggle, material edit, or geometry/TLAS update, excluding camera-only motion), `AerionRenderer` sets `clear_gi_cache = true` (forcing `gi_trace` to skip stale cache reads and `gi_cache_resolve` to zero all cells on frame 0), resets SVGF history, and activates `gi_fast_decay_frames = 4` (capping `cache_decay` to `<= 0.45` for 4 frames) so indirect illumination converges to new lighting with zero afterglow.

#### 2. Diffuse GI, Screen-Space Trace & Backlit SSS Probe
- **Diffuse GI Ray**: Skipped on pure specular/glass/volume-water pixels (`kD <= 1e-3 || giW <= 1e-3 || volDensity > 0`). Uses spatiotemporal blue noise (IGN + R2) to sample 1 cosine-weighted hemisphere ray `wiDiff` (folding untraced rough-matte dielectric Fresnel energy into the single hemisphere sample so rough walls conserve energy):
  1. **Screen-Space Trace (`screenSpaceTrace`)**: Marches 8 exponentially growing steps (`t = max(baseCell * 0.35, 0.02) * (0.5 + jitter)`, `stepMul = 1.55`) in world space, reprojecting into the current internal G-Buffer (`curGuide`). On a valid depth intersection (`0.01 < rayZ - bufZ < max(t * 0.35, baseCell * 0.75)` and front-facing `dot(hG.xyz, dir) < 0.15`), runs 2-step binary midpoint refinement for hit precision, reads current-frame `prevDirect`/`prevEmissive` at the refined pixel, and reprojects `prevIndirect`/`prevSpec` via `curMotion`.
  2. **Hardware `RayQuery` Fallback (`traceRtBounce`)**: Uses a loop-free single-shot `RayQuery` fast path on opaque scenes (or up to 6 stochastic alpha skip hops when `has_translucent != 0`). On sky miss, samples the bilinear HDRI/sky; on hit, samples `texBase`/`texMR`/`texEm`, shades the secondary vertex with delta lights (with 2D IES), 1 alias-sampled emissive area light, and `hashQuery(hitP, hitN)` with stochastic tangent-plane cell jitter (falling back to a 1-ray outdoor sky bounce on cold cache misses when `emitterCount == 0`) for energy-conserving multi-bounce indirect radiance.
  3. **Firefly Clamp & Deposit**: Clamps diffuse luminance to `max_radiance` and deposits `incomingDiff` at `(p, n)` for future bounces.
- **Backlit Subsurface Scattering Probe**: For `sss > 0.001` materials where a delta light lies behind the surface (`dot(n, wi) < 0.05`), traces a `RayQuery` straight through the mesh (`Origin = p - n * 4e-3`, `TMax = sssDiffMax * 3.0`) matching the same `targetInst`. On finding a back-facing exit triangle (`dot(wi, nExit) > 0`), verifies light visibility at `pExit` and adds Beer-Lambert translucent glow `(kD * albedo / PI) * sssMat * exp(-thick / sssDiffLen) * exitLit * (0.30 + 0.70 * saturate(dot(nExit, wi))) * liRad` into `indirectDiffuse`, where SVGF filters it smoothly.

#### 3. Glossy Reflections & Multi-Bounce Glass Refraction (`traceSpecularChain`)
- **Primary Depth & Textured MR Precision**: Reconstructs world position `p` from FP32 `albedoDepth.w` rather than `RGBA16Float` `texGuide.w` to avoid `~0.004` quantization self-intersection on glass entry rays, and decodes textured `(rough, metallic)` from `texSpecOut.a` when packed by `resolve_direct`.
- **Glossy / Metallic / Clearcoat Reflections**: Triggered only when `useSpec && (rough < 0.45 || metallic > 0.25 || coat > 0.1 || transmission > 0.01)`. Uses exact mirror reflection for `effRough < 0.025` or **Heitz (2018) VNDF** importance sampling (`sampleVndfWorld`) with exact Fresnel × `G1` × conductor multiscatter compensation (`ggxAlbedo` LUT) and clearcoat attenuation, trying screen-space trace first (disabled when `transmission >= 0.05`) before falling back to `traceSpecularChain` (with a `4×` higher specular/glass firefly ceiling so refracted emitters are not clipped).
- **Multi-Bounce Specular / Glass Chain (`traceSpecularChain`)**: Traces up to **8 bounces** through transmissive dielectrics (exact Snell refraction, Fresnel dielectric reflection, Total Internal Reflection, VNDF rough microfacet half-vectors, and `(1/eta)^2` radiance scaling) and smooth metallic mirrors (`hitMetal > 0.7 && hitRough < 0.35`, with `texMR`/`texEm` sampling and VNDF multiscatter). Because surfaces behind glass or mirrors never receive primary-camera hash deposits, opaque hits inside `traceSpecularChain` fill cache misses (and refresh 25% of hits) via a single cosine-hemisphere `traceRtBounce` and deposit the result into the hash cache.

---

### 4.4 Short-Range Multi-Bounce GTAO & Specular Occlusion

Executed inline inside `gi_trace.slang` (`evalGtao`, skipped on transmissive glass `transmission >= 0.5`) using the L1-cached `curGuide` texture:
- **Horizon Search**: Projects `ao_radius` into a screen-space pixel radius clamped to `[1.5, 28.0]` px and reconstructs neighbor view rays linearly (`rayBase + x * rayStepX + y * rayStepY`) without per-tap normalization. Traces **2 temporally rotated blue-noise azimuthal slices** (IGN + R2 per-pixel rotation `rot` + radial jitter `stepJit ∈ [0.65, 1.0]`), taking **3 positive + 3 negative steps** at fractions `{0.22, 0.55, 1.0}` along each slice (12 taps/px, converging cleanly through SVGF).
- **Distance Falloff & Angle Bias**: Reconstructs neighbor world positions from `curGuide.w`, computes `sinH = dot(d, n) / |d|`, applies a `0.05` bias (`saturate(sinH - 0.05)`) to avoid planar self-occlusion, multiplies by quadratic falloff `saturate(1 - d^2 / aoRadius^2)`, and converts to visibility `pow(saturate(1 - occSum * 0.38), effAoStrength)`.
- **SSS Softening**: Reduces effective AO strength on translucent/subsurface materials (`effAoStrength = aoStrength * (1 - 0.55 * sss)`) so snow, wax, and skin crevices stay luminous.
- **Jimenez 2016 Multi-Bounce Diffuse AO (`gtaoMultiBounce`)**: Evaluates the cubic polynomial fit in surface albedo `((ao * a + b) * ao + c) * ao` (clamped `>= ao`) to restore colored inter-reflection bounce energy inside crevices.
- **Lagarde 2014 Specular Occlusion**: Attenuates glossy reflection radiance by `lerp(1.0, saturate(pow(woN + gtao, exp2(-16 * effRough - 1)) - 1 + gtao), clamp(aoStrength * 0.65, 0, 1))` to eliminate bright reflection leaks in occluded corners.

---

### 4.5 SVGF Spatiotemporal Denoiser (`A3`)

Aerion stores internal irradiance in L1-tiled 2D `RGBA16Float` textures (`direct`, `indirect`, `spec`, `moments`) rather than AoS buffers—cutting 1080p SVGF overhead from >46 ms (strided AoS) down to ~1.58 ms at 720p / ~3.45 ms at 1080p (ADR-0028).

#### Temporal Reprojection & Per-Lobe Clamping (`svgf_temporal.slang`)
- **`static_frame` Zero-Drift Fast Path**: When `lighting_rev` and `scene_rev` are unchanged and history exists (`static_frame = true`), `svgf_temporal` performs an exact integer coordinate lookup at `ip` instead of bilinear interpolation—eliminating sub-pixel drift and allowing GI to converge cleanly in place (including on paused animation frames with shutter motion blur).
- **Moving-Frame Bilinear Reprojection**: Adds `curMotion` (`prev_px - cur_px`) to the pixel center and gathers up to 4 bilinear taps from the previous slot, rejecting taps that fail:
  - Exact `(objectId, materialId)` match (`pId == cId`)
  - Normal consistency: `dot(pG.xyz, curN) >= 0.80`
  - Relative depth consistency: `|pG.w - curZ| <= max(0.05 * curZ, 0.02)`
- **5-Tap Cross Per-Lobe Neighborhood Clamping**: Computes same-object/material min/max bounds (`dirLo/Hi`, `indLo/Hi`, `spcLo/Hi`) across the center + 4 cardinal neighbors and clamps each lobe with distinct tolerances:

| Lobe | Clamp Padding Formula | Adaptive Blend `alpha` Formula | Alpha Bounds | Goal |
|---|---|---|---|---|
| **Direct** | `0.55 * (hi - lo) + max(0.08 * hi, 0.03)` | `baseAlpha + min(dirDelta * 0.50, 0.55)` | `[minAlpha, 0.85]` | Crisp shadows, zero shadow ghosting |
| **Indirect GI** | `1.15 * (hi - lo) + max(0.18 * hi, 0.08)` | `baseAlpha + min(indDelta * 0.25, 0.35)` | `[minAlpha, 0.75]` | Smooth 32-frame 1-spp GI/GTAO convergence |
| **Specular** | `0.20 * (hi - lo) + max(0.04 * hi, 0.015)` | `baseAlpha + min(spcDelta * 0.65 + motionBoost, 0.78)` | `[minAlpha, 0.92]` | Zero reflection trails on fast camera swings |

- **Motion-Speed Decay**: Under camera/object motion (`motionSpeed > 1.0` px), history length is dynamically capped via `motionCap = max(2.0, maxHistory / (1.0 + motionSpeed * 0.45))`, and specular receives an extra responsiveness boost `motionBoost = clamp((motionSpeed - 0.75) * 0.14, 0.0, 0.65)`.
- **Moments & Variance**: Accumulates luminance moments `(m1, m2, historyLen, variance)`. While `newLen < 6.0`, takes `max(spatialVar, temporalVar)` so newly disoccluded pixels immediately receive stronger spatial filtering.

#### Variance-Guided Edge-Avoiding À-Trous Wavelet Filter (`svgf_atrous.slang`)
Runs `atrous_iterations` (`0..=3`) ping-pong passes with step sizes `1, 2, 4` using a `3×3` `[0.25, 0.5, 0.25]` separable kernel and pre-smoothed 5-tap cross center variance (`phi_color = 4.0`, `phi_normal = 64.0`, `phi_depth = 0.02`):
- **Albedo Demodulation / Remodulation**: Reads `albedoDepth` for the center pixel and each matching neighbor, dividing `direct` and `indirect` diffuse lobes by `max(albedo, 0.05)` prior to luminance edge-stopping and weighted accumulation, then multiplying back by the center albedo on writeout. This keeps high-frequency albedo textures razor-sharp across all À-Trous iterations while allowing shadows and GI to filter smoothly across texture edges.
- **Hard ID Gate**: Neighbors with mismatched `(objectId, materialId)` receive zero weight.
- **Depth Stopping**: `wZ = exp2(-|pZ - qZ| * LOG2_E / max(0.02 * pZ * step, 1e-4))`.
- **Separate Direct vs. Indirect Normal & Luminance Edge-Stopping**:
  - **Direct + Specular**: Strict normal power `nd^64` (`max(dot(pN, qN), 0)^64`) and tight luminance stopping (`max(4.0 * stdDev, 0.02 * pDirL + 1e-3)`), keeping hard shadows, bump detail, and reflections crisp.
  - **Indirect GI**: Relaxed normal power `nd^8` and wider luminance stopping (`max(4.0 * stdDev * 1.65, 0.22 * pIndL + 0.06)`), allowing 1-spp diffuse GI and GTAO to smooth cleanly across micro-bumped and textured surfaces.
- **1st-Iteration Indirect GI Feedback Blit**: After iteration `0` (`step = 1`), when `gi.enabled && atrous_iterations >= 1`, `AerionRenderer` executes a GPU blit copying `atrous[0].indirect` back into `cur_hist.indirect` so the next frame's `svgf_temporal` reprojects spatially pre-filtered GI while keeping `cur_hist.direct` and `cur_hist.spec` completely unblurred and razor-sharp.

---

### 4.6 Decoupled Joint-Bilateral Upsampling (`A3`)

When `render_scale < 1.0`, `resolve_gbuffer.slang` (or `resolve_direct` with `skip_lighting = true` when Motion Blur requires native motion vectors) decodes the native-resolution V-Buffer into `native_gbuf` without running RayQuery or BSDF shading. `upsample_lighting.slang` then lifts internal-resolution irradiance to native resolution:

- **1:1 Native Fast Path (`outW == lowW && outH == lowH`)**: Patches denoised `direct`, `indirect`, `spec`, and `visRatio` in place into `raw_lighting` (avoiding a 540 MB copy at 1080p) and writes `final_beauty`.
- **2×2 Joint-Bilateral Upsample (`render_scale < 1.0`)**:
  - Samples the 4 surrounding internal texels, weighting each matching `(objectId, materialId)` tap by `bw[t] * max(dot(hiN, loN), 0)^32 * exp2(-|hiZ - loZ| * LOG2_E / max(0.05 * hiZ, 1e-3))`.
  - Tracks a fallback `bestCoord` scored by object match (`+2.0`), material match (`+1.0`), normal similarity (`+0.5 * nd`), and normalized depth difference for thin sub-pixel geometry where all 4 bilateral weights vanish.
- **Safe Material-ID-Guarded Albedo Demodulation / Remodulation**: In physical mode (`!stylized`), preserves crisp native-resolution texture detail on diffuse lobes by scaling `fDir.rgb` and `fInd.rgb` by `clamp(hiAlb / max(loAlb, 0.02), 0.25, 4.0)`. This modulation is strictly gated on `bestId.y == hiId.y` (matching material ID) so translucent overlays (such as white birds or sea foam over teal water) are never erroneously demodulated against a background material's albedo.
- **`LightingAovs` Visibility Rescaling**: Scales per-slot visibility ratios `slot[s].wr` and `slot[s].wdLit` by `clamp(fDir.a / rawRatio, 0.0, 4.0)` across only `active_slot_mask` slots, ensuring native-resolution `stylize.slang` toon shadow boundaries remain flicker-free and razor-sharp.

---

### 4.7 Shared Verion Stylization, Optical Bokeh DoF, Motion Blur & FXAA 3.11 (`A2` / `A6`)

#### Shared & Fused Stylization (`stylize_core.slang`, `stylize.slang`, `upsample_stylize.slang`, `stylize_ambient_tex.slang`)
When `opts.stylized` is enabled:
- **Direct (non-composed) mode**: Runs Verion's `stylize_ambient.metal` (if `tables.needs_ambient`) followed by `stylize.metal` (`8×8` threadgroups).
- **Composed (SVGF / decoupled upscale) mode**: Runs `stylize_ambient_tex.metal` (if `tables.needs_ambient`, reading the filtered `indirect` texture directly) followed by the fused **`upsample_stylize.metal`** pass, which performs joint-bilateral upsampling (or 1:1 native fetch), visibility rescaling, and `evalStylizePixel` (`shaders/include/stylize_core.slang`) in a single dispatch—eliminating the **540 MB** 1080p intermediate `final_lighting` allocation and bandwidth.
- `StylizeTables` are cached by `(rev.stylization, rev.material)` and pack per-material `layer_flags` (`h[18]`), `active_slot_mask`, `needs_outline`, and `needs_uv_sdf_tangent` so unstylized materials exit immediately and unused G-Buffer channels and passes are skipped.

#### Unified PostProcess (`shaders/postprocess.slang`)
Runs at native resolution (`8×8` threadgroups) whenever `needs_outline`, `grade.has_effects()`, DoF, Motion Blur, or FXAA is active. Effects execute in the following deterministic order:

1. **Optical Bokeh Depth-of-Field (`evalBokehDof`)**: Triggered when `dof_coc > 0.0` (computed from camera aperture/focal length via `stylize::dof_coc_scale(scene, h)`). Computes thin-lens Circle of Confusion `coc = clamp(cocScale * |d - focus| / (d * focus), 0, 32)` px (sky at `1e6` m). Uses an adaptive **24 / 48 / 64-tap** (`radius <= 4`, `<= 10`, `> 10` px) Golden-Angle Vogel disk with per-pixel Interleaved Gradient Noise (Jimenez 2014) angular rotation and radial jitter, bilinear `sampleColor`, depth-aware foreground bleeding (`sZ < myZ * 0.98`), soft apodized aperture edges (`edgeSoft = max(1.25, effCoc * 0.28)`), and highlight energy preservation. When `FXAA` is enabled alongside DoF, in-focus pixels (`c0 < 0.65`) run `evalFxaa` for their center color.
2. **Chromatic Aberration**: Radial red/blue channel offset scaled by `chromatic_aberration`.
3. **FXAA 3.11 (`evalFxaa`)**: Active when `opts.anti_aliasing` is enabled (and not superseded by out-of-focus DoF). Evaluates edges in perceptual HDR luma space `sqrt(l / (1 + l))` (preventing HDR specular highlights from over-blurring), detects horizontal/vertical spans with threshold `max(0.0312, lMax * 0.125)`, marches up to 6 end-of-edge steps (`1, 1, 1, 2, 2, 2` px), and combines span offset with sub-pixel aliasing (`0.65` cap) at `< 0.15 ms` at 1080p with zero temporal ghosting.
4. **Screen-Space Motion Blur (`evalMotionBlur`)**: Active when camera `shutter_fraction > 0` and `rscene.prev_view().is_some()`. Scales `motionBuf` by `shutter_frac`, performs an 8-probe foreground velocity dilation (`±8/±16` px) when local speed `< 2.0` px so moving foreground silhouettes feather cleanly over static backgrounds, clamps max blur radius to `48.0` px, and gathers **16 IGN-jittered bidirectional taps** with smooth shutter open/close weighting (`smoothstep(0.54, 0.16, |t|)`) and depth-aware foreground/background separation.
5. **Contrast-Adaptive Sharpen**: 4-neighbor unsharp mask clamped to `[0.85 * lo, 1.15 * hi]`.
6. **Soft-Knee Bloom**: Exact 2-pass separable Gaussian bright-pass extraction (`shaders/bloom_h.slang` horizontal + `shaders/postprocess.slang` vertical, `radius ∈ [0.5, 16.0]`) with soft knee `threshold * 0.5`.
7. **Screen-Space Outlines**: Executed when `stylized` is enabled; detects silhouette, relative depth, optional single-sided material-boundary seams, and same-object normal-crease edges at native resolution with distance fade, UV mask texture modulation, and anti-aliased `coverage` blending.
8. **Color Grade, Vignette & Film Grain**: Exposure gain, white balance, pivot-`0.18` contrast, Rec.709 luminance saturation, smooth radial vignette, and temporally seeded midtone-weighted film grain.

---

## 5. Performance Targets & Measured GPU Pass Budgets

Aerion targets **1080p @ 60 FPS (`<= 16.67 ms`)** on Hardware RT GPUs (Apple M3/M4+ on Metal; RTX 3080+ for upcoming Vulkan), with **30 FPS (`<= 33.3 ms`)** as the budget floor for heavy multi-million-triangle production scenes.

### Measured Apple M4 Pro Benchmarks (1920×1080)

All timings below are exact `MTLCommandBuffer` GPU pass measurements recorded in the repository's integration test suites (`crates/aerion-metal/tests/`) and ADRs (`ADR-0028`, `ADR-0029`, `A0-A2`, `A5`):

| Workload & Configuration | Total GPU | FPS | Notes / Quality |
|---|---|---|---|
| **A1 Direct Physical** (`cornell_box.gltf`, Native `1.0×`) | **8.33 ms** | **120 FPS** | `writeLightingCompiled = false`, 2-dispatch Hi-Z, single-CB |
| **A2 Direct + Stylized + Outlines** (`toon_compare.gltf`, Native `1.0×`) | **9.84 ms** | **102 FPS** | `MAE = 0.0100` vs. Verion PT Stylized |
| **A3 SVGF + Stylized + Outlines** (`toon_compare.gltf`, Native `1.0×`) | **11.29 ms** | **89 FPS** | Fused `upsample_stylize` (`0.87 ms`); temporal flicker reduced **33.5×** |
| **A3 SVGF + Stylized + Outlines** (`toon_compare.gltf`, Decoupled `0.67× -> 1080p`) | **6.76 ms** | **148 FPS** | Single-CB pass overlap; `MAE = 0.0007` vs. Native `1.0×`; native IDs **100%** identical |
| **A4 Physical Hybrid GI + Hash Cache + SVGF (2 À-Trous)** (`cornell_box.gltf`, `0.67× -> 1080p`) | **9.87 ms** | **101 FPS** | `MAE = 0.0418` vs. Verion PT 64 spp (**2.85×** better than direct-only `0.1190`); albedo-demodulated SVGF |
| **A4 Stylized + Outlines + Hybrid GI + SVGF** (`cornell_box.gltf`, `0.67× -> 1080p`) | **10.90 ms** | **92 FPS** | Fused `upsample_stylize` + active-slot masking + single-CB overlap |
| **A5 GPU-Driven Culling** (1,000 instances @ 1080p, Frustum + Hi-Z + GI) | **4.48 ms** | **223 FPS** | `MAE = 0.000000` vs. unculled (`260/500` frustum; `200/200` Hi-Z culled) |

### Typical Per-Pass Subsystem Cost Ceilings (1080p, Apple M4 Pro)
- **GPU Culling + Visibility + Hi-Z**: `~0.35 ms` combined (`cull_indirect ~0.01 ms`, `visibility ~0.07–0.24 ms`, 2-dispatch `hiz_downsample ~0.19–0.32 ms`).
- **Spatial Hash Cache Resolve (`gi_cache_resolve`)**: `0.035–0.13 ms` across all `262,144` cells.
- **Short-Range GTAO** (inline in `gi_trace`): `< 0.20 ms`.
- **Fused `upsample_stylize`**: `~0.83 ms` at 1080p (replaces separate `upsample_lighting` + `stylize` and eliminates the 540 MB `final_lighting` buffer).
- **FXAA 3.11** (inline in `postprocess`): `< 0.15 ms`.
- **SVGF (`svgf_temporal` + `svgf_atrous`)**: `~1.58 ms` at 720p internal (`0.67×`), `~3.45 ms` at 1080p native (`1.0×`).
