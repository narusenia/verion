# Verion Rendering Techniques Guide (M1–M8 & Aerion Overview)

A technical reference summarizing the rendering algorithms and GPU optimizations implemented, benchmarked, and adopted (or rejected) across Verion M1–M8 and its companion real-time hybrid engine Aerion, organized by **mechanism, implementation location, measured results, and rationale**. For individual architecture decision records, see [docs/adr/](../adr/).

---

## 1. Architectural Foundations (Cross-Platform & Physical Isolation)

### 1.1 Single-Source Slang Shaders + Metal-First / Vulkan-Second (ADR-0001 / ADR-0002)
- **Mechanism**: All GPU shaders (path tracing, G-Buffer, ReSTIR reprojection, NRC, Stylization, PostProcess, and Aerion passes) are written once in **Slang** under [shaders/](../../shaders/) and compiled via `scripts/shaders.sh` (`mise run shaders`) to both Metal (`.metal`) and Vulkan (`.spv`).
- **Verification**: `mise run shaders:check` verifies source checksums against committed outputs, and cross-backend tests confirm image equivalence between Metal (Apple Silicon) and Vulkan (NVIDIA RTX 3080).
- **Impact**: Eliminates dual-shader maintenance and brings Metal features to Vulkan with minimal backend-specific code.

### 1.2 Strict Separation of Physical (Reference) and Non-Physical (Interactive / Stylized) Modes (ADR-0008)
- **Reference mode**: Permits strictly unbiased physical path tracing only. Stylization, ReSTIR, NRC, Adaptive Sampling, Temporal accumulation, indirect clamping, bloom, and chromatic aberration are all rejected (`crates/verion-render/src/session.rs`).
- **Non-physical metadata**: Any EXR passing through a non-physical stage automatically records `verion/physical = false` along with active feature flags (`restir`, `nrc`, `denoiser`, `temporal`, `adaptiveThreshold`, etc.) in `crates/verion-render-io/`.
- **Value**: Bias and artifacts from any new acceleration or stylization technique can always be quantified against the engine's own Reference output (and Mitsuba 3 ground truth from M1).

---

## 2. Physically Based Path Tracing (M1–M2, M8+)

### 2.1 BSDF, Multi-Scattering Energy Compensation & Volumetric Random-Walk SSS (`shaders/include/pt_core.slang`)
- **Lobes**: Diffuse (Lambert) + GGX Microfacet Specular (metals and dielectrics) + Clearcoat + Sheen (Charlie) + Transmission/Refraction + Dispersion (wavelength-dependent Cauchy IOR with 3-channel importance sampling) + Subsurface Scattering.
- **Multi-scattering compensation**: Single-scattering GGX loses energy at high roughness and darkens. Precomputed directional albedo LUTs ([ggx_albedo.slang](../../shaders/include/ggx_albedo.slang), [dielectric_albedo.slang](../../shaders/include/dielectric_albedo.slang), [sheen_albedo.slang](../../shaders/include/sheen_albedo.slang)) add Kulla-Conty / Turquin multi-scattering terms so rough metals and rough glass pass white-furnace energy conservation tests.
- **Volumetric Random-Walk SSS (`randomWalkSss` in `shaders/include/pt_core.slang`)**: Physically based volumetric random-walk subsurface scattering (Chiang et al. 2016 / Cycles Random Walk). Maps target diffuse reflectance `A` to isotropic single-scattering albedo $\alpha(A)$, enters along a cosine-weighted inward hemisphere, and performs unbiased channel-MIS free-flight sampling (up to 48 steps) with same-instance exit ray tracing (`traceSameInstanceExit`) and exit shading-normal interpolation. In Aerion (`shaders/aerion/resolve_direct.slang`), a lightweight real-time counterpart applies scattering-radius-proportional normal softening and energy-conserving wrap diffuse.
- **Verification**: Furnace test suite in `crates/verion-gpu-metal/tests/pathtrace.rs` and Mitsuba 3 cross-checks validate physical accuracy (ADR-0007).

### 2.2 Light Sampling (NEE + MIS) and O(1) Alias Tables
- **NEE + Power Heuristic MIS**: Emissive triangles, point/spot/directional lights, and HDRI environment maps are sampled directly via Next Event Estimation and combined with BSDF sampling via the Power Heuristic ($\beta = 2$).
- **O(1) Alias Tables**: 2D HDRI luminance importance sampling and many-emitter selection use Walker/Vose **Alias Tables** (`crates/verion-gpu/src/pack.rs`, `sampleAlias` in `pt_core.slang`), replacing $O(\log N)$ binary search with $O(1)$ lookups.
- **Opaque fast path**: When a scene has no alpha-transparent materials (`params[81] == 0`), the alpha-cutout loop is skipped and hardware ray tracing runs with `RAY_FLAG_FORCE_OPAQUE`.

---

## 3. GPU Execution Architecture & Optimizations (M3–M4 / Pre-M8)

### 3.1 Megakernel vs. Wavefront (ADR-0014)
- **Implementation**: Path-tracing logic is factored into [pt_core.slang](../../shaders/include/pt_core.slang) and shared identically by Megakernel ([pathtrace.slang](../../shaders/pathtrace.slang)) and Wavefront ([wf_select.slang](../../shaders/wf_select.slang) -> [wf_extend.slang](../../shaders/wf_extend.slang) -> [wf_shade.slang](../../shaders/wf_shade.slang) + indirect dispatch [wf_args.slang](../../shaders/wf_args.slang)). Outputs match bit-for-bit across all scenes.
- **Measured results & decision**:
  - On Apple Silicon (Metal), Megakernel processing up to 8 samples per thread (`SAMPLES_PER_DISPATCH = 8`) is 7–37% faster; Wavefront is **1.25–2.71× slower** due to path-state memory bandwidth.
  - On RTX 3080 (Vulkan), Wavefront is **1.8–4.2× slower** on non-glass scenes (Ampere reports SER reorder hint `NONE`, providing no thread-reordering gain).
  - **Decision**: Keep **Megakernel as default**, retaining Wavefront for per-stage timing (`--stage-timing`) and future evaluation on Ada+ SER or heavy multi-material workloads.

### 3.2 Per-Pixel Adaptive Sampling (ADR-0015)
- **Mechanism**: Tracks per-pixel sample count $n$, luminance sum, and squared luminance sum. After the minimum sample threshold (default 16), stops sampling pixels once standard error $\sqrt{\mathrm{Var}/n} \le \text{threshold} \times \max(\text{mean}, 0.05)$ (`pixelActive` in `pt_core.slang`).
- **Measured results & decision**: Gains **+2.2 dB PSNR** at equal GPU time on sky-heavy scenes (`showcase`, `glass_compare`), but loses 1.0 dB on uniformly difficult interiors (`cornell_box`) due to SIMD lane underutilization. Kept **OFF by default** (opt-in via `--adaptive`).

### 3.3 Core Pre-M8 GPU / CPU Optimizations
- **Single-pass G-Buffer ([gbuffer.slang](../../shaders/gbuffer.slang))**: Merged the separate Normal and AOV passes into one dispatch outputting Normal, Albedo, Depth, ObjectID, MaterialID, 4×4 Coverage, Motion Vector, UV, FaceSDF, and HairTangent, cached on GPU in `Accumulation` to eliminate the 260 B/px CPU readback during GPU Stylize.
- **Hardware `Texture2D` heap ([tex_heap.slang](../../shaders/include/tex_heap.slang))**: Migrated from software-interpolated raw buffer reads to `ParameterBlock<TexHeap>` (Metal `MTLTexture` + `MTLArgumentEncoder` + hardware mip generation; Vulkan Descriptor Set 1 + `vkCmdBlitImage` mips) for ray-cone hardware LOD filtering.
- **Batched Metal BLAS builds**: Combines all mesh BLAS builds into a single command buffer (`crates/verion-gpu-metal/src/accel.rs`), reducing GPU synchronization stalls.
- **CPU parallelization & OIDN buffer reuse**: Parallelized `verion-stylization`, `mip_chain`, and `temporal.rs`; `verion-denoise` reuses filter/auxiliary buffers and skips zeroed planes.

---

## 4. Art-Directable Stylized PBR & PostProcess (M2 / M8 / A6)

Verion's core differentiator: primary-hit radiance is decomposed into **per-component and per-light-slot Lighting AOVs**, allowing a downstream Stylization Pass to blend continuously between physical PBR and stylized/anime shading (ADR-0005 / ADR-0008).

### 4.1 Lighting AOV Decomposition
- Primary-hit radiance splits into `direct_diffuse`, `indirect_diffuse`, `specular`, `transmission`, and `emission`, plus 4 key light slots carrying unoccluded diffuse `light_u[4]`, occluded diffuse `light_s[4]`, direction `light_dir[4]`, visibility `light_lit[4]`, and response `light_response[4]`.
- For HDRI-only scenes, the brightest top-1% region of the environment map synthesizes a virtual key light assigned to slot 3 so toon bands remain crisp and stable (ADR-0020).
- **OIDN ordering (ADR-0013)**: The default `DenoiseStage::Input` runs **OIDN on Lighting AOVs before Stylization**, preventing the denoiser from blurring crisp toon steps or outlines.

### 4.2 Stylization & PostProcess Layers (CPU [verion-stylization](../../crates/verion-stylization/) & GPU [stylize.slang](../../shaders/stylize.slang) / [postprocess.slang](../../shaders/postprocess.slang))
The CPU reference implementation and GPU compute shaders are verified to match within `< 1e-4`.

| Layer / Pass | Purpose & Key Implementation Details |
|---|---|
| **HybridSurface** | Continuous `0..1` physical-to-stylized blend across `diffuse`, `specular`, `gi`, `shadow`, `outline`, and `reflection` |
| **ToonRamp** | Multi-band toon shading with thresholds, feathering, palette colors, and light wrap (evaluated per light slot) |
| **ShadowPalette** | Independent HSV hue/saturation/value grading for direct and indirect shadowed regions |
| **StylizedSpecular** | Half-vector-based hard band, multi-band ramp, rotated ellipse, or hand-painted texture highlights |
| **RimLight** | View Fresnel rim light with light-direction alignment and shadow visibility masking |
| **FaceShadow (M8)** | Facial SDF shadow controller supporting both 2D SDF textures (flip/axis-aligned) and `Mesh::face_sdf` vertex attributes; stable under camera/light/head motion |
| **HairHighlight (M8)** | Kajiya-Kay anisotropic hair highlight ("angel ring") using UV `+V` tangents, strand shift maps, and secondary highlight |
| **MatCap** | View-space normal lookup into a MatCap sphere texture |
| **OutlineStyle (M8)** | Depth, normal crease, and Object/Material ID outlines enhanced with continuous ramp `smoothness`, 4×4 `coverage` sub-pixel AA, distance fade, and UV width mask to suppress temporal shimmer ([postprocess.slang](../../shaders/postprocess.slang)) |
| **Adaptive Optical Bokeh DoF (A6)** | Depth-aware adaptive 24 / 48 / 64-tap jittered Vogel-disk Bokeh Depth-of-Field matching Verion's thin-lens CoC, with per-pixel IGN rotation, radial jitter, bilinear taps, foreground-over-background bleeding prevention, and soft apodized aperture edges to avoid HDR rim stipple (`evalBokehDof`) |
| **Screen-Space Motion Blur (A6)** | Depth-aware 16-tap centered bidirectional screen-space Motion Blur driven by `motionBuf` (`prev_px - cur_px`) scaled by camera shutter fraction, with 8-probe foreground-velocity dilation so moving silhouettes feather cleanly over static backgrounds without full-screen tile passes (`evalMotionBlur`) |
| **Cinematic PostProcess & FXAA (M8 / A6)** | Soft-knee bloom (flicker-free threshold ramp), chromatic aberration, perceptual HDR FXAA 3.11 (`postFlags & 2`), exposure/saturation/white-balance grading, 0.18 log-pivot contrast, vignette, midtone-weighted film grain, CAS-style sharpen, and AgX / ACES / PBR Neutral / Reinhard tone mapping |

---

## 5. Convergence Acceleration Comparison & Decisions (M5 / M7 / M8)

### 5.1 ReSTIR DI + GI with Motion-Vector Temporal Reprojection (ADR-0016 / M8 Item 5)
- **Implementation**: [pt_core.slang](../../shaders/include/pt_core.slang) (`restirDI`, `restirGIPrepare`, `giFinish`) + [restir_reproject.slang](../../shaders/restir_reproject.slang).
- **Mechanism**:
  - **DI**: Draws initial candidates (default 4) via Alias Table and resamples with the previous sample's (or motion-reprojected previous frame's) pixel and 2 disk spatial neighbors. Performs winner visibility checks plus unbiased per-neighbor visibility MIS normalization (`zNorm`) to eliminate dark shadow-boundary halos. Avoids thread-local arrays via deterministic `nrng` replay to cut register pressure.
  - **GI**: Stores first-bounce hit `(x2, n2)` and outgoing radiance `l2` in reservoirs, reconnecting neighbors via solid-angle Jacobian (clamped to `[1/5, 5]`, `cos >= 0.05`). Automatically falls back on glass, mirrors, DoF, Motion Blur, and Stylized Lighting AOVs.
  - **Critical animation bug fixes & lessons**:
    1. *Corner glow & cloudy haze*: Adding neighbor visibility/Jacobian rejection into `giFinish`'s `zNorm` caused neighbors that contributed to `wsum` to drop out of `zNorm` at wall/ceiling corners, chain-amplifying weight `W` into glowing bands and cloudy OIDN artifacts. Switching GI to **bounded `m` normalization (0 extra shadow rays)** eliminated the artifact completely and cut GPU time by 10–17%.
    2. *Moving-object energy divergence*: Performing spatial neighbor reuse on cross-frame `sample 0` caused stale `p_prev` positions on moving/deforming meshes to fall inside the updated mesh, breaking visibility and driving 8-frame MAE up 6.4× at `history=20`. Separating `sample 0` to **temporal reprojection only (`k = 0`)** stabilized MAE from `6.395` to `0.062`.
- **Measured results**:
  - Still interiors (ADR-0016): **1.8–4.9×** (Metal) / **1.6–2.6×** (Vulkan RTX 3080) faster equal-error convergence on many-light and indirect-dominated scenes.
  - Animation (`video.gltf`, 16 spp, 8 frames): vs. standard PT, **`spatial_mae` -38% (`0.0903 -> 0.0556`), `flicker_rms` -45% (`0.2139 -> 0.1170`), `flat_flicker` -50%**.

### 5.2 ReSTIR PT — Not Adopted (ADR-0025)
- **Decision**: **Rejected (ReSTIR stops at DI + GI)**.
- **Rationale**: Combined with OIDN, DI+GI already achieves `flicker_rms 0.0626` on animation and `48.0 dB` on Cornell Box. Full-path Hybrid Shift incurs 2–3× VRAM, heavy GPU cost, and corner instability, and is fundamentally incompatible with Stylized PBR's `LightingAovs`.

### 5.3 Neural Radiance Cache (NRC) — Opt-In, Default OFF (ADR-0021 / 0022 / 0026)
- **Implementation**: Spatial hash encoding + small MLP ([nrc_net.slang](../../shaders/include/nrc_net.slang), [nrc_backward.slang](../../shaders/include/nrc_backward.slang), [nrc_adam.slang](../../shaders/nrc_adam.slang)), dedicated collection kernel ([nrc_collect.slang](../../shaders/nrc_collect.slang)), and 32×32 tile confidence validation with physical PT fallback ([nrc_validate.slang](../../shaders/nrc_validate.slang)). Total footprint ~9.2 MB.
- **Measured results & decision**:
  - Still images (ADR-0022): 1.55× speedup only on long-path interiors (`indoor`; 2.15× without validation), trailing ReSTIR GI on all 4 benchmark scenes.
  - Animation (ADR-0026): **Continual learning** (retaining weights on motion-only updates) cut training time by **-68%** (`1.039s -> 0.329s`), but reduced flicker by only `-5%` at 1.9× total time vs. standard PT.
  - **Decision**: Keep continual learning improvements while leaving NRC **OFF by default (opt-in via `--nrc` for long-path still interiors)**.

### 5.4 Incremental Update Engine (ADR-0017 / ADR-0023)
- `Changes` bitflags drive `UpdatePlan` (`crates/verion-gpu/src/pack.rs`): camera edits trigger zero AS rebuilds, transform edits rebuild TLAS only, vertex deformations rebuild only the affected mesh's BLAS + TLAS, and material/light edits swap GPU buffers in place.

---

## 6. Animation, Temporal Stability & Motion Blur (M8)

### 6.1 Animation Evaluation Harness (ADR-0023)
- Benchmark scene [scripts/gen_video_scene.py](../../scripts/gen_video_scene.py) (moving camera, rigid metal/toon spheres, morph-deforming pillar, moving point light) and [video_eval.rs](../../crates/verion-render-io/examples/video_eval.rs) ([eval_video.sh](../../scripts/eval_video.sh)) automatically measure pure temporal flicker RMS (overall `flicker_rms`, `edge_flicker`, `flat_flicker`) after subtracting high-spp reference frame deltas, plus `spatial_mae`.

### 6.2 Motion Vector AOV & Screen-Space Temporal Stabilization (M8 Items 3 / 4 / 6)
- **Motion Vectors**: [gbuffer.slang](../../shaders/gbuffer.slang) projects each primary hit's previous-frame vertex and transform through the previous camera, outputting per-pixel `(prev_x - cur_x, prev_y - cur_y)`.
- **Temporal Denoising evaluation & implementation ([temporal.rs](../../crates/verion-render/src/temporal.rs), [post.rs](../../crates/verion-render/src/post.rs))**:
  - Intel OIDN 2.x (Apache-2.0, commercially redistributable) has no temporal filter API; MetalFX Temporal Denoiser is Apple-only and incompatible with Vulkan equivalence (REQ-GPU-007).
  - **Two critical fixes**:
    1. *1000× divergence from luminance-coupled Reinhard clamping*: The initial `v / (1 + lum(v))` clamp diverged on saturated HDR edges and compressed `[10, 50]` specular jumps into `[0.91, 0.98]`, producing heavy highlight ghosting (`edge_flicker = 2.06`). Replacing it with **per-channel log-space `ln(1 + x) / exp(y) - 1`** variance clamping and adaptive alpha eliminated divergence and specular trails (`edge_flicker 2.06 -> 0.23`).
    2. *Post-OIDN, pre-Stylize placement*: Running temporal accumulation **after OIDN (and before Stylize on diffuse `LightingAovs` only in Stylized Input mode)** prevents blurring toon bands, outlines, and specular highlights.
  - **Decision**: Because standalone OIDN (`0.0619`) slightly edges out EMA on fast-moving point lights, `--temporal` is kept **opt-in (default OFF)**.

### 6.3 Physical Motion Blur: Metal Motion AS Spike vs. Stratified Time Slices (ADR-0024)
- **Hardware spike ([motion_blur_spike.rs](../../crates/verion-gpu-metal/tests/motion_blur_spike.rs))**: Verified 2-keyframe Metal Motion BLAS (deformation, 1.81× size) + Motion TLAS (rigid) with native MSL continuous-time intersection on M4 Pro. However, Slang 2026.21 `RayQuery` lacks a `time` argument, and Vulkan `VK_KHR_ray_query` has no cross-vendor motion extension.
- **Adopted design**:
  - **Single-frame / Viewer camera Motion Blur**: Continuous per-ray camera interpolation in shader (`params[86..98]`).
  - **Sequence Motion Blur (rigid, deforming, moving lights, camera)**: Stratified time-slice accumulation in `render-cli` (`--shutter-steps`, default 8). Preserves single-source Slang Metal/Vulkan equivalence, supports physical Reference mode, adds negligible VRAM (+49 KB), adds only +0.5% GPU time / +21 ms total at 16 slices, and automatically falls back from ReSTIR and Temporal.

---

## 7. DCC Integration, I/O & Ecosystem (M6 / M8)

- **Scene IR & glTF extension**: `verion-scene` is a pure Rust, GPU-independent crate. `verion-render-io` imports/exports glTF 2.0 with `VERION_materials_stylization` ([gltf-stylization-extension.md](../specifications/gltf-stylization-extension.md)), vertex attribute `_VERION_FACE_SDF`, and `animations` (TRS + Morph Targets).
- **Python / C ABI / Blender**: PyO3 bindings (`verion-py`) and a `cbindgen`-headered C ABI (`verion-capi`) power the Blender add-on (`plugins/blender/verion_blender/`) with IPR, final rendering, Stylization UI, and AOV output (ADR-0019).
- **Viewer (`verion-viewer`)**: Built on `winit` + `egui` (ADR-0012) with AOV switching, independent-focus DoF (Alt+click focus pick), Motion Blur shutter controls, glTF timeline playback, and live Stylization editing.

---

## 8. Summary of Adoption Decisions

| Technique | Status | Primary Rationale (ADR) |
|---|---|---|
| Single-source Slang / Metal-first -> Vulkan-second | **Adopted (Standard)** | Minimal maintenance & cross-backend equivalence (ADR-0001 / 0002) |
| GGX Multi-Scatter, Dispersion, Alias Tables, Random-Walk SSS | **Adopted (Standard)** | Furnace energy conservation, Mitsuba 3 match, O(1) light sampling, physical volumetric SSS (ADR-0007) |
| Megakernel (up to 8 spp/dispatch) | **Adopted (Default)** | Faster than Wavefront on both Metal and Vulkan (ADR-0014) |
| Wavefront + Queue Compaction | **Opt-in (Default OFF)** | 1.25–4.2× slower due to state bandwidth; kept for stage timing (ADR-0014) |
| Per-Pixel Adaptive Sampling | **Opt-in (Default OFF)** | +2.2 dB on sky scenes but worse on uniform interiors (ADR-0015) |
| ReSTIR DI + GI (Motion-Vector Reprojection) | **Adopted (Interactive Default)** | 1.8–4.9× faster interiors, -45% raw animation flicker (ADR-0016) |
| ReSTIR PT (Full-Path Shift Mapping) | **Rejected** | Small net gain with OIDN, high VRAM/cost, incompatible with Stylized AOVs (ADR-0025) |
| NRC (Continual Learning + Tile Trust) | **Opt-in (Default OFF)** | Continual learning cuts training -68%, but animation flicker improves only -5% (ADR-0022 / 0026) |
| Intel OIDN 2.x (Input Stage Default) | **Adopted (Apache-2.0)** | Preserves toon edges while cutting flat-region flicker by 4× (ADR-0013 / 0018) |
| Screen-Space Temporal EMA (Log-Space Clamp) | **Opt-in (Default OFF)** | Eliminated post-OIDN specular trails, but standalone OIDN slightly leads on fast-moving lights |
| MetalFX Temporal Denoiser | **Rejected** | Apple-only; conflicts with Vulkan image equivalence (REQ-GPU-007) |
| Stratified Time-Slice Motion Blur (`--shutter-steps`) | **Adopted (Standard)** | Slang/Vulkan compatible physical blur for rigid, deforming, and light motion (ADR-0024) |
| GPU Stylization & PostProcess (Slang Compute) | **Adopted (Standard)** | Eliminates 260 B/px readback; powers FaceSDF, Hair, smooth Outlines, Bokeh DoF, Screen-Space Motion Blur, Bloom |

---

## 9. From Verion to Aerion

The **Scene/Material/Stylization IR, `TexHeap`, BLAS/TLAS, GPU Stylization Pass (`stylize.slang` / `postprocess.slang`), and Lighting AOV pipeline** established in Verion M1–M8 serve directly as the foundation for **Aerion**, Verion's companion real-time hybrid engine ([docs/implementation/aerion/roadmap.md](../implementation/aerion/roadmap.md)).
Aerion replaces primary rays with a **Visibility Buffer (Raster)**, evaluates direct lighting and shadows via **Hardware RayQuery**, and computes multi-bounce dynamic GI via **Screen-Space Hi-Z Trace + Hardware RayQuery + World-Space Spatial Hash Grid Radiance Cache**, delivering 1080p 60 FPS interactive DCC look-dev with the same look contract as Verion.

### 9.1 GPU-Driven Culling, Short-Range Multi-Bounce GTAO, Anti-Aliasing & Post-Processing

- **GPU Frustum & Hi-Z Occlusion Culling (`shaders/aerion/cull_indirect.slang`, `hiz_downsample.slang`)**: Builds an `R32Float` max-depth Hi-Z pyramid from the previous frame's depth buffer and runs 6-plane frustum + screen-space AABB occlusion tests in GPU Compute, emitting 20-byte indirect draw commands. Sustains < 8 ms (125 FPS) at 1,000 instances / 1080p Hybrid GI, paired with `AdaptiveQualityScheduler` to dynamically scale internal resolution and À-Trous iterations within a 60 FPS frame budget.
- **Short-Range Multi-Bounce GTAO (`shaders/aerion/gi_trace.slang`)**: Computes Horizon-Based GTAO (`evalGtao`) from L1-cached `curGuide` depth and world normals using temporally rotated 4 slices × 3 steps (< 0.2 ms at 1080p), accumulated smoothly via SVGF. Pairs **Jimenez 2016 multi-bounce albedo-aware AO** (`gtaoMultiBounce`, keeping bright snow and white plaster crevices luminous instead of muddy black) with **Lagarde 2014 Specular Occlusion** to tighten micro-crevices and contact shadows that 1-spp GI would otherwise soften.
- **Multi-Layer Transparency & Continuous-Alpha GI (`shaders/aerion/resolve_direct.slang`, `gi_trace.slang`)**: Traces up to 4 transparent layers (clouds, mist, wakes, water) via Hardware RayQuery with analytic `SampleGrad` mipmapping and partial-transmission shadows, compositing foreground ambient GI and background transmission weight continuously via `texIndirectOut.w`.
- **Subsurface Scattering (SSS) & Beer-Lambert Water Volume Absorption (`shaders/include/pt_core.slang`, `shaders/aerion/resolve_direct.slang`)**: Encodes `subsurface` / `subsurface_radius` and `volume_absorption` / `volume_density` in `BaseBsdf` (32 GPU words). Verion runs physical volumetric Random-Walk SSS (`randomWalkSss`), while Aerion uses scattering-radius-proportional normal softening plus energy-conserving wrap diffuse for snow and skin. Water surfaces apply sunlit Beer-Lambert attenuation `exp(-sigma_a * stepT)` over true ray distance `stepT` for translucent shallows and deep emerald depths.
- **Adaptive Optical Bokeh DoF, Screen-Space Motion Blur, FXAA 3.11 & Cinematic PostProcess (`shaders/postprocess.slang`)**: Shares one unified post-process pass across Aerion and Verion Stylized/Interactive providing adaptive 24 / 48 / 64-tap jittered Vogel-disk optical Bokeh DoF matching Verion's thin-lens CoC, depth-aware 16-tap bidirectional screen-space Motion Blur with foreground-velocity dilation, perceptual HDR FXAA 3.11 (`postFlags & 2`), 0.18 log-pivot Contrast, Vignette, midtone-weighted Film Grain, and CAS-style Sharpen (Verion Reference mode remains strictly physical and bypasses all non-physical post-processing).
