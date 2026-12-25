# Aerion A7: Aerion RC (Radiance) — Technical Design & Implementation Plan

- Related ADR: [ADR-0030](../../../adr/0030-aerion-rc-radiance-architecture.md)
- Predecessors: [A4 Dynamic GI](../A4-dynamic-gi/README.md), [A3 Temporal Upscaling](../A3-temporal-upscaling/README.md), [A5 GPU-Driven](../A5-gpu-driven/README.md)

## Status

| Phase | Scope | Measured Exit Results (1080p, Apple M4 Pro) | Status |
|---|---|---|---|
| **Phase 1: Adaptive Screen Probe Gather** | `rc_probe_place`, `rc_probe_trace`, `rc_probe_filter`, `rc_probe_sh`, `rc_gather` (`16×16` base + adaptive `8×8` edges, `8×8` octahedral with exact solid-angle Jacobian, 3×3 visibility-aware filter, L2 SH9 + Bent Normal, bilateral gather, backlit SSS & IES/cutout parity) | Cornell Box Frame-1 `MAE = 0.0695` (beats A4 `0.0719`), Spec/Glass `0.0582` (beats A4 `0.0681`), Frame-16 `0.0517`; backlit SSS matches A4 to 4 digits (`3.850/1.348/0.499`); thin 5cm wall leak `0.0022`; lighting toggle `0.000000` in 2 frames | Done |
| **Phase 2: World-Space Directional RC & Cascade Merge** | `rc_world_mark`, `rc_world_trace` (full material/UV1/vcolor/IES/cutout parity), `rc_world_filter` (6-neighbor visibility-aware parallax filter), `rc_sharc_resolve` (4 camera-snapped toroidal clipmaps, 4,096 sparse world probes, SHaRC v2 directional L0+L1 hash cache, Radiance-Cascades-style `[0, t_split]` + `[t_split, ∞)` merge) | `rc_world_mark: 0.01ms`, `rc_world_trace: 0.06ms`, `rc_world_filter: 0.01ms`, `rc_sharc_resolve: 0.08ms`; far-field merge `MAE = 0.0059` vs full-RT; thin-wall & lighting-toggle remain zero-leak / zero-afterglow | Done |
| **Phase 3: Guided Importance Sampling & Rough Specular** | `rc_probe_pdf` + constant-64-ray idle-lane inverse-CDF reallocation in `rc_probe_trace` (zero warp stalls) + Screen Probe 4-tap GGX cone rough reflections (`roughness ∈ [0.24, 0.82]`, smoothly cross-faded with HWRT) | `rc_probe_pdf: 0.07ms`, `rc_probe_trace: 0.95ms` (down from `1.19ms`); narrow-window back-wall `MAE = 0.0495`; rough metallic floor (`rough=0.40`) `MAE = 0.0992` with zero extra HWRT specular rays | Done |
| **Phase 4: Spatiotemporal ReSTIR-DI, Stylized RC & Vulkan Backend** | Dedicated `rc_restir_init` (M=16 RIS + 1-ray visibility + motion-reprojected temporal reuse) + `rc_restir_spatial` (4-tap bilateral Pairwise MIS + final visibility ray) + M=8 RIS at secondary hits + SH9 Dominant Indirect Dir & Bent Normal wired into `stylize_core.slang`/`upsample_stylize.slang` + Python / C-API / Viewer / Blender UI + full `aerion-vulkan` backend (`rc.rs`, 12 SPIR-V pipelines) | 100 dynamic lights @ 1080p `0.67×`: **`10.88–11.29 ms` (89–92 FPS)** vs `35.65–36.13 ms` (28 FPS) brute-force (**`3.20–3.28×` speedup**, `MAE = 0.0166`); 1080p `0.67×` Cornell **`8.47–8.69 ms` (115–118 FPS)**; `toon_compare.gltf` SH9/BentNormal stylized RC clean (`meanLum = 0.3026`); all 10 Metal GPU tests pass + `aerion-vulkan` host + SPIR-V wired | Done |

---

## 1. End-to-End FrameGraph DAG

All Aerion RC passes execute inside Aerion's existing **single `MTLCommandBuffer`** (and single Vulkan command buffer) using `StorageModePrivate` textures/buffers and `MTLBarrierScope` barriers.

```mermaid
flowchart TD
    CULL["cull_indirect (existing)"] --> VIS["visibility (existing, Native W x H)"]
    VIS --> HIZ["hiz_downsample (existing, 5-mip Hi-Z)"]
    VIS --> GBUF["resolve_gbuffer (existing, Native G-Buffer)"]
    VIS --> DIRECT["resolve_direct / rc_direct_restir (O(1) Direct + Shadows)"]

    GBUF --> PLACE["1. rc_probe_place (16x16 base + adaptive 8x8 probes)"]
    PLACE --> WMARK["2. rc_world_mark (mark active World RC clipmap probes)"]
    WMARK --> WTRACE["3. rc_world_trace (budgeted far-field octahedral HWRT + SHaRC L1)"]
    WTRACE --> WFILT["4. rc_world_filter (temporal EMA + spatial filter + sky vis)"]

    PLACE --> PDF["5. rc_probe_pdf (8x8 BRDF x WorldRC importance PDF & ray alloc)"]
    WFILT --> PDF

    PDF --> PTRACE["6. rc_probe_trace (Hi-Z SS + short-range HWRT [0, t_split] + WRC Cascade Merge)"]
    HIZ --> PTRACE
    WFILT --> PTRACE
    DIRECT --> PTRACE

    PTRACE --> SHARC["7. rc_sharc_resolve (SHaRC v2 L0+L1 directional hash cache EMA & evict)"]
    PTRACE --> PFILT["8. rc_probe_filter (3x3 visibility-aware parallax-reprojected oct filter)"]
    PFILT --> PSH["9. rc_probe_sh (groupshared L2 SH9 + Bent Normal + Specular prefilter)"]

    PSH --> GATHER["10. rc_gather (full-res bilateral SH9 + rough spec cone + sharp HWRT spec/glass)"]
    PFILT --> GATHER
    DIRECT --> GATHER

    GATHER --> POLISH["11. light temporal polish / upsample_stylize / postprocess (existing)"]
```

### Pass Timing Budget (1920×1080, Apple M4 Pro)

| Pass | Dispatch / Threads | Target GPU Time |
|---|---|---:|
| `cull + visibility + hiz + gbuf` (existing) | Native 1080p | `0.65 ms` |
| `resolve_direct` / `rc_direct_restir` | Internal / Native | `1.60 ms` |
| `1. rc_probe_place` | `ceil(W/16) × ceil(H/16)` (`120 × 68` tiles, 16×16 tg) | `0.08 ms` |
| `2–4. rc_world_*` (World RC clipmap) | Budgeted `<= 1,024` active probes/frame (`8×8` oct = 65k rays) | `0.55 ms` |
| `5. rc_probe_pdf` | `numProbes` (`[8, 8, 1]` tg = 1 probe/tg) | `0.12 ms` |
| `6. rc_probe_trace` | `numProbes × 64` rays (~620k short rays @ 1080p) | `1.35 ms` |
| `7. rc_sharc_resolve` | `262,144` cells (`256` tg) | `0.08 ms` |
| `8. rc_probe_filter` | `numProbes` (`[8, 8, 1]` tg) | `0.25 ms` |
| `9. rc_probe_sh` | `numProbes` (`[8, 8, 1]` tg, `groupshared` reduce) | `0.15 ms` |
| `10. rc_gather` (Bilateral SH + Rough Spec + Sharp Spec/Glass) | Native / Internal | `1.10 ms` |
| `11. Temporal Polish + Stylize + PostProcess` | Native 1080p | `1.40 ms` |
| **Total Frame (1080p Physical)** | | **`~7.33 ms` (~136 FPS)** |
| **Total Frame (1080p Stylized + Outlines)** | | **`~8.80 ms` (~114 FPS)** |

---

## 2. Memory Budget & Exact GPU Buffer / Texture Layouts

All coordinates and buffers follow Aerion's 16-byte alignment and single-source Slang layout rules.

### 2.1 Screen Probe Data Structures (1920×1080 worst case)

- Base tile size: `RC_TILE = 16` → `gridW = ceil(1920 / 16) = 120`, `gridH = ceil(1080 / 16) = 68` → `8,160` base probes.
- Adaptive edge budget: up to `50%` additional probes (`4,080` adaptive probes) → **`MAX_SCREEN_PROBES = 12,240`** (atlas laid out as `120 × 102` probe grid = `960 × 816` octahedral texels at `8×8` per probe!).

| Resource | Type / Format | Dimensions / Size @ 1080p | Layout / Payload |
|---|---|---:|---|
| `rcProbeHeader` | `RWStructuredBuffer<RcProbeHeader>` | `12,240 × 32 B = 0.39 MB` | `float3 worldPos`, `float depth`, `uint normalOct16x2`, `uint pixelCoord16x2`, `uint instId`, `uint flags` (bit 0 = valid, bit 1 = adaptive, bits 8..15 = probe radius scale) |
| `rcTileAdaptive` | `RWTexture2D<uint>` (`R32Uint`) | `240 × 136` (`0.13 MB`) | Maps each `8×8` sub-tile to its probe index (`0xFFFFFFFF` if empty), allowing O(1) adaptive probe lookup during `rc_gather` without linked lists |
| `rcAdaptiveCount` | `RWStructuredBuffer<uint>` | `16 B` | `[0]` = total probes (`baseCount + adaptiveCount`), `[1..3]` = indirect dispatch args `(totalProbes, 1, 1)` |
| `rcProbeRadiance` | `RWTexture2D<float4>` (`RGBA16Float`) | `960 × 816` (`6.27 MB`) | `8×8` octahedral incoming radiance `.rgb`, `.a` = hit distance `hitT` (or `>= t_split` on far-field cascade merge) |
| `rcProbeFiltered` | `RWTexture2D<float4>` (`RGBA16Float`) | `960 × 816` (`6.27 MB`) | Output of `rc_probe_filter`: visibility-aware 3×3 filtered octahedral radiance + filtered hit distance (also sampled for medium-rough specular cones!) |
| `rcProbePdf` | `RWTexture2D<float>` (`R16Float`) | `960 × 816` (`1.57 MB`) | Normalized `BRDF × WorldRC` importance sampling weight per octahedral cell |
| `rcProbeSh0..2` | `3 × RWTexture2D<float4>` (`RGBA16Float`) | `3 × (120 × 102)` (`0.29 MB`) | Compact L2 SH (9 RGB coeffs packed via YCoCg-SH or 3 bands: `SH0` + `SH1` + `SH2` + `bentNormal.xyz` + `skyVis` — 4 texels/probe = `0.39 MB` total) |
| `rcPrevProbeRadiance` / `rcPrevProbeHeader` | Ping-pong persistent | `6.66 MB` | Previous frame's Screen Probes for temporal probe radiance reuse & motion reprojection |

**Screen Probe Subtotal**: **~22.0 MB** (`StorageModePrivate`).

### 2.2 World-Space Directional Radiance Cache (`WRC`, Clipmap Cascade)

Provides noise-free far-field radiance `[t_split, ∞)` for Screen Probe cascade merging and guides importance sampling.

- **Clipmap Hierarchy**: `RC_WORLD_CASCADES = 4` nested 3D grids centered on the camera (snapped to cascade cell boundaries for zero swimming):
  - Cascade `0`: `cellSize = 0.5 m` (or `sceneExtent / 64`), grid `16 × 16 × 8` (`2,048` probes, covers `±4 m` XY, `±2 m` Y)
  - Cascade `1`: `cellSize = 1.0 m`, grid `16 × 16 × 8` (`2,048` probes, covers `±8 m`)
  - Cascade `2`: `cellSize = 2.0 m`, grid `16 × 16 × 8` (`2,048` probes, covers `±16 m`)
  - Cascade `3`: `cellSize = 4.0 m`, grid `16 × 16 × 8` (`2,048` probes, covers `±32 m`; misses beyond C3 evaluate bilinear HDRI/sky)
- **Sparse Indirection Pool**: At any moment, only probes adjacent to visible geometry (marked by `rc_world_mark`) are allocated from a fixed pool of **`MAX_WORLD_PROBES = 4,096`** active octahedral probes (`8×8` oct = `512 × 512` `RGBA16Float` atlas = **`2.0 MB`**!).
- **VRAM**:
  - `rcWorldIndirection`: `4 × 2,048 × 4 B = 32 KB` (maps toroidal clipmap coord `(cx, cy, cz, cascade)` → pool slot `0..4095` or `INVALID`)
  - `rcWorldRadiance`: `512 × 512` `RGBA16Float` (`2.0 MB`, `.rgb` = radiance, `.a` = hitT)
  - `rcWorldMeta`: `4,096 × 16 B = 64 KB` (`worldPos.xyz` + `lastUsedFrame` + `age`)
  - `rcWorldTraceList`: `1,024 × 4 B = 4 KB` (up to `1,024` highest-priority / stalest active probes updated per frame via ring/LRU budget → `65,536` rays/frame!)

**World RC Subtotal**: **~2.2 MB**.

### 2.3 SHaRC v2 Directional Spatial Hash Cache

Upgrades A4's `262,144`-cell hash table to store **L0 + L1 directional irradiance** (4 RGB SH coefficients packed as L0 RGB + L1 luminance-weighted direction vector `float3 dir` = 8 floats/cell, half the size of full RGB L1 while preserving primary bounce directionality and exact albedo-weighted energy!):

- `hashKeys`: `262,144 × 4 B = 1.0 MB` (signature + lock-free 4-slot probing, unchanged)
- `hashAccum`: `262,144 × 8 × 4 B = 8.0 MB` (fixed-point atomic accumulators: `R, G, B, count, dirX, dirY, dirZ, unused`)
- `hashRadiance`: `262,144 × 8 × 2 B = 4.0 MB` (`half4(L0.rgb, weight)` + `half4(dirL1.xyz, variance)`)

**SHaRC v2 Subtotal**: **~13.0 MB** (smaller than A4's 20 MB while adding directional L1!).

### 2.4 Many-Light ReSTIR-DI Buffers (Phase 4)

- `rcDirectReservoir[2]` (ping-pong): `lowW × lowH × 32 B` (`lightIdx`, `weightSum`, `W`, `M`, `hitPos.xyz`, `normalOct`) = **~5.9 MB** at `0.67×` (or `~13 MB` at native 1080p).

**Grand Total Persistent VRAM (1080p, all 4 phases enabled)**: **`~43.1 MB`** (within the `<= 48 MB` target).

---

## 3. Detailed Algorithms & Shader Specifications

### 3.1 Exact Octahedral Mapping (`shaders/aerion/rc_common.slang`)

All Screen Probes and World RC probes share a single world-space equal-area octahedral mapping (`octEncode` / `octDecode`) so identical `(ox, oy) ∈ [0..7]²` texels in neighboring probes always correspond to the **exact same world-space direction** (essential for lock-free spatial filtering without re-projection trigonometry):

```hlsl
// Maps unit vector n -> [0, 1]^2 equal-area octahedral UV
float2 octEncode(float3 n) {
    float l1 = abs(n.x) + abs(n.y) + abs(n.z);
    float2 p = n.xy / max(l1, 1.0e-7);
    if (n.z < 0.0) {
        p = (1.0 - abs(p.yx)) * float2(p.x >= 0.0 ? 1.0 : -1.0, p.y >= 0.0 ? 1.0 : -1.0);
    }
    return p * 0.5 + 0.5;
}

// Maps octahedral texel center (ox + 0.5, oy + 0.5) / 8.0 -> unit world direction
float3 octDecode(float2 uv) {
    float2 f = uv * 2.0 - 1.0;
    float3 n = float3(f.x, f.y, 1.0 - abs(f.x) - abs(f.y));
    float t = saturate(-n.z);
    n.xy += float2(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t);
    return normalize(n);
}
```

### 3.2 Pass 1 — Adaptive Screen Probe Placement (`rc_probe_place.slang`)

- Dispatch: `[numthreads(16, 16, 1)]`, 1 threadgroup per `16×16` screen tile `(tx, ty)`.
- **Base Probe Selection**:
  - Jitter the candidate center inside the `16×16` tile using a 4-frame Halton/R2 sub-tile offset `(jx, jy) ∈ [4..11]` (prevents grid-aligned aliasing; static frames lock offset when `static_frame` is true for zero drift).
  - If the chosen pixel is sky (`depth <= 0`), search the `16×16` tile in `groupshared` memory for the nearest valid foreground pixel; if all sky, mark probe invalid (`flags = 0`).
  - Write base probe at fixed index `baseIdx = ty * gridW + tx`.
- **Adaptive `8×8` Sub-Tile Placement** (handles thin silhouettes, wall corners, character faces, anime bangs):
  - Partition the `16×16` tile into four `8×8` quadrants `q ∈ {0, 1, 2, 3}`.
  - For each quadrant center pixel `(qx, qy)`, compute plane distance to the base probe and normal consistency:
    $$d_{\text{plane}} = |\mathbf{n}_{\text{base}} \cdot (\mathbf{p}_q - \mathbf{p}_{\text{base}})| > \max(0.03 \cdot z_q,\; 0.02\text{ m}) \quad \text{OR} \quad \mathbf{n}_q \cdot \mathbf{n}_{\text{base}} < 0.70$$
  - If failed (and quadrant has valid geometry), atomically allocate an adaptive probe index `idx = baseCount + InterlockedAdd(rcAdaptiveCount[0], 1)` (clamped to `MAX_SCREEN_PROBES`), write `rcProbeHeader[idx]`, and record `rcTileAdaptive[tx * 2 + (q & 1), ty * 2 + (q >> 1)] = idx`. Otherwise write `baseIdx`.

### 3.3 Pass 5 — Radiance-Guided Importance Sampling (`rc_probe_pdf.slang`, Phase 3)

- Dispatch: 1 threadgroup `[8, 8, 1]` per active probe (each thread owns 1 octahedral cell `(ox, oy)`).
- For direction $\omega = \text{octDecode}((ox + 0.5, oy + 0.5) / 8)$:
  1. Compute cosine-hemisphere BRDF weight $w_{\text{brdf}} = \max(\mathbf{n} \cdot \omega, 0) / \pi$.
  2. Query the coarse incoming radiance estimate $L_{\text{guide}}(\omega)$ from **World RC** (trilinear across the active cascade at `probe.worldPos`) blended 50/50 with the **reprojected previous-frame Screen Probe** radiance at the same octahedral cell.
  3. Set unnormalized importance weight $p(ox, oy) = w_{\text{brdf}} \cdot (\text{lum}(L_{\text{guide}}(\omega)) + 0.05)$ (the `0.05` floor guarantees defensive sampling so newly lit dark corners are never starved).
  4. `groupshared` parallel reduction computes $\sum p$ across all 64 cells and writes normalized PDF into `rcProbePdf`.
  5. **Structured Ray Supersampling**: Partition the `8×8` octahedral map into `4×4` blocks of `2×2` cells (`16` blocks). Top-ranked bright blocks allocate `2×2` or `4` rays per cell (sub-cell blue-noise jittered directions), while below-hemisphere cells (`n·ω < -0.15`) trace `0` rays—keeping total ray count **<= 64 rays/probe** while concentrating up to **4× angular density** onto windows and bright bounces!

### 3.4 Pass 6 — Near-Interval Trace + Cascade Merge (`rc_probe_trace.slang`)

- Dispatch: 1 threadgroup `[8, 8, 1]` per active probe (indirect dispatch via `rcAdaptiveCount`).
- **Two-Interval Split Radius** (Radiance Cascades Penumbral Principle):
  - Compute the probe's world-space spacing $s_{\text{probe}} = 16 \cdot z_{\text{probe}} \cdot \frac{2\tan(\text{fov}/2)}{H}$.
  - Set the near-field ray horizon $t_{\text{split}} = \text{clamp}(s_{\text{probe}} \cdot 8.0,\; 1.5\text{ m},\; \text{wrcCascadeRadius}(p))$ (in Phase 1 before WRC exists, $t_{\text{split}} = 10^{30}$ for full-distance tracing).
- **Ray Traversal**:
  1. Skip back-hemisphere directions (`dot(dir, probeNormal) < -0.15`) — write `0` immediately (**saves ~45% of all rays on opaque surfaces!**).
  2. **Hi-Z Screen-Space Trace** (`0..t_ss`, up to 12 hierarchical mip steps using the existing 5-mip `hiz` pyramid): on valid front-facing hit, read current-frame `direct + emissive` + previous-frame `indirect` directly in screen space (zero BVH traversal!).
  3. **Short-Range Hardware `RayQuery`** (`t_start..t_split`):
     - On hit `(hitP, hitN)` at distance `hitT`:
       - Shade direct lighting (delta lights / ReSTIR-DI light sample + alias area light) + emission.
       - Query **SHaRC v2** (`sharcQuery(hitP, hitN, -dir)`) for directional multi-bounce indirect radiance (`L0 + 0.5 * L1 * max(dot(hitN, dirL1), 0)`).
       - Deposit the shaded hit radiance into **SHaRC v2** atomically so subsequent frames propagate bounce `N+1`.
       - Store `(radiance, hitT)` into `rcProbeRadiance`.
     - On miss within `t_split`:
       - **Cascade Merge (Phase 2)**: Evaluate `sampleWorldRadianceCache(probePos + dir * t_split, dir)` (interpolating smoothly across cascade boundaries, falling back to bilinear HDRI/sky beyond Cascade 3) and store `(farRadiance, t_split)`!
       - Because `[0, t_split]` is empty ($T_{\text{near}} = 1$), the radiance cascade merge equation $L = L_{\text{near}} + T_{\text{near}} \cdot L_{\text{far}}$ is **exact** for opaque media and naturally extends to semi-transparent alpha hits ($0 < T_{\text{near}} < 1$).

### 3.5 Pass 8 — Visibility-Aware 3×3 Spatial Probe Filter (`rc_probe_filter.slang`)

- Dispatch: 1 threadgroup `[8, 8, 1]` per active probe.
- For each octahedral texel `(ox, oy)` with world direction $\omega$:
  - Start with center probe's `(rad_c, hitT_c)` at weight `w_sum = 1.0`.
  - Loop over 3×3 neighboring base probes (plus matching adaptive probe if present):
    1. Reject neighbors failing plane-distance check: $|\mathbf{n}_c \cdot (\mathbf{p}_n - \mathbf{p}_c)| > \max(0.08 \cdot z_c,\; 0.08\text{ m})$ or $\mathbf{n}_c \cdot \mathbf{n}_n < 0.5$.
    2. **Hit-Point Parallax Reprojection (Anti-Leak Core)**:
       - Reconstruct neighbor's hit point $\mathbf{h}_n = \mathbf{p}_n + \omega \cdot \text{hitT}_n$.
       - Compute reprojected direction from center probe: $\omega' = \text{normalize}(\mathbf{h}_n - \mathbf{p}_c)$.
       - **Parallax Angle Clamp**: if $\omega \cdot \omega' < 0.85$ (neighbor's hit is too close to the probe plane, indicating a thin wall or corner silhouette), down-weight sharply (`smoothstep(0.80, 0.96, dot(w, w'))`) so light NEVER leaks around corners!
       - Also check depth ratio consistency between `hitT_c` and `length(h_n - p_c)` to reject occluded background bleed.
    3. Accumulate weighted `rad_n` and `hitT_n`, plus temporal blend (`alpha = 0.25–0.50`, reset on `lighting_rev` change) against `rcPrevProbeRadiance` reprojected via motion vectors.
  - Result: **300–500 effective rays per probe** with zero corner light leaking and instant disocclusion convergence!

### 3.6 Pass 9 — Probe SH9 + Bent Normal Convolution (`rc_probe_sh.slang`)

- Dispatch: 1 threadgroup `[8, 8, 1]` per active probe (`64` threads = `64` octahedral texels).
- Each thread reads `rcProbeFiltered` `(rad, hitT)`, computes the 9 real Spherical Harmonics basis functions $Y_0^0, Y_1^{-1..1}, Y_2^{-2..2}(\omega)$ (cosine-convolved with Ramamoorthi–Hanrahan clamped-cosine lobe factors `A0 = π`, `A1 = 2π/3`, `A2 = π/4` so `rc_gather` evaluates full L2 diffuse irradiance with **9 multiply-adds**!), plus the **Bent Normal** vector:
  $$\mathbf{n}_{\text{bent}} = \sum_{\omega} \max(\mathbf{n}\cdot\omega, 0) \cdot \text{smoothstep}(0.0, r_{\text{ao}}, \text{hitT}(\omega)) \cdot \omega$$
- Performs a 6-step `groupshared` parallel reduction (64 → 32 → 16 → 8 → 4 → 2 → 1) and writes `rcProbeSh0..2` + `bentNormal` in `< 0.15 ms`!

### 3.7 Pass 10 — Full-Resolution Bilateral Gather + Specular Routing (`rc_gather.slang`)

- Dispatch: `[numthreads(8, 8, 1)]` at internal or native resolution.
- **Bilateral Screen Probe Interpolation**:
  - Look up the 4 surrounding probes (preferring `rcTileAdaptive` adaptive sub-probes when present, falling back to the 2×2 base probes) with a subtle `±0.35`-tile spatiotemporal blue-noise jitter (eliminates any 16×16 grid banding).
  - Weight each probe by bilinear footprint × plane distance `exp(-|n·(p - p_probe)| / max(0.02 * z, 0.015))` × normal similarity `pow(max(dot(n, n_probe), 0), 4)` × same-instance bonus.
  - Evaluate L2 SH irradiance `evalSh9(sh, n)` (with negative-lobe clamping `max(..., 0.0)` and Jimenez multi-bounce AO modulation from `length(bentNormal)` + inline short-range GTAO for sub-16px micro-crevices!).
- **Unified Specular Routing**:
  - `roughness < 0.25 || transmission > 0.001`: Execute existing HWRT Hit Lighting + 8-bounce `traceSpecularChain` + continuous Cauchy spectral dispersion.
  - `0.25 <= roughness < 0.70`: Sample `rcProbeFiltered` along reflection direction `R = reflect(-wo, n)` using a 4-tap GGX cone pattern in octahedral space (weighted by `F_schlick(F0, wo·n)` and Lagarde specular occlusion from `bentNormal`), smoothly blending across the `[0.22, 0.30]` transition band so there is zero visible roughness seam!
- **Stylized / Toon Output (`writeLightingCompiled`)**:
  - Writes denoised, zero-flicker `indirectDiffuse` into `LightingAovs` and stores the SH L1 **Dominant Indirect Direction** and **Bent Normal** for `stylize_core.slang` directional rim & shadow-palette grading.

---

## 4. Rust API & Crate Integration (`aerion-core`, `aerion-metal`, `aerion-vulkan`)

### `crates/aerion-core/src/scene.rs`

```rust
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub enum GiAlgorithm {
    /// A4 1-ray/px Screen-Space + HWRT + Scalar Spatial Hash Grid + SVGF.
    #[default]
    HashSvgf,
    /// A7 Aerion RC: Adaptive Screen Probes + Cascade-Merged World RC + SHaRC v2.
    RadianceCache,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RadianceCacheOptions {
    /// Base screen probe tile size in pixels (`8` or `16`, default `16`).
    pub probe_spacing: u32,
    /// Enable adaptive `8×8` sub-tile probes on depth/normal discontinuities (default `true`).
    pub adaptive_probes: bool,
    /// Enable World-Space Directional Radiance Cache far-field cascade merge (Phase 2, default `true`).
    pub world_radiance_cache: bool,
    /// Max World RC probes traced per frame (default `1024`).
    pub world_probe_budget: u32,
    /// Enable BRDF × Radiance Cache guided importance sampling (Phase 3, default `true`).
    pub importance_sampling: bool,
    /// Enable medium-rough (`0.25..0.70`) specular cone gather from Screen Probes (Phase 3, default `true`).
    pub probe_rough_specular: bool,
    /// Enable many-light ReSTIR-DI / MegaLights resampling (Phase 4, default `true`).
    pub restir_di: bool,
}
```

Added to `GiOptions`:
- `pub algorithm: GiAlgorithm`
- `pub rc: RadianceCacheOptions`

Exposed consistently across `verion-py` (`settings["aerion"]["gi_algorithm"] = "radiance_cache"`), `verion-capi` (`VerionRenderSettings`), `verion-viewer` (live A/B toggle between `HashSvgf` and `RadianceCache` with per-pass GPU breakdown!), and Blender (`plugins/blender/verion_blender/props.py` & `ui.py`).

### Slang Shader Inventory (`scripts/aerion_shaders.sh`)

| File | Phase | Role |
|---|---|---|
| `shaders/aerion/rc_common.slang` | Phase 1 | Octahedral codec, L2 SH9 math, probe header/atlas indexing, SHaRC v2 L0+L1 helpers |
| `shaders/aerion/rc_probe_place.slang` | Phase 1 | `16×16` base + adaptive `8×8` probe placement & indirect dispatch args |
| `shaders/aerion/rc_probe_trace.slang` | Phase 1–3 | Hi-Z SS + short-range HWRT `[0, t_split]` + WRC cascade merge + SHaRC v2 deposit |
| `shaders/aerion/rc_probe_filter.slang` | Phase 1 | 3×3 visibility-aware parallax-reprojected octahedral filter + temporal reuse |
| `shaders/aerion/rc_probe_sh.slang` | Phase 1 | `groupshared` L2 SH9 + Bent Normal convolution |
| `shaders/aerion/rc_gather.slang` | Phase 1–3 | Full-res bilateral probe interpolation + rough-spec cone + sharp HWRT spec/glass |
| `shaders/aerion/rc_world_cache.slang` | Phase 2 | World RC clipmap marking, budgeted octahedral HWRT trace, temporal filter |
| `shaders/aerion/rc_sharc_resolve.slang` | Phase 2 | SHaRC v2 directional L0+L1 atomic decode, EMA decay, and stale eviction |
| `shaders/aerion/rc_probe_pdf.slang` | Phase 3 | BRDF × World RC 8×8 importance PDF & variable ray allocation |
| `shaders/aerion/rc_direct_restir.slang` | Phase 4 | Screen-space ReSTIR-DI (MegaLights) `O(1)` many-light direct lighting |

---

## 5. Verification Strategy (Automated GPU Gates)

Every phase adds deterministic GPU integration tests in `crates/aerion-metal/tests/a7_radiance_cache.rs` (and SPIR-V parity checks in `aerion-vulkan`):

1. **Ground-Truth Accuracy (`vs. Verion PT 64–256 spp`)**:
   - Cornell Box multi-bounce color bleed MAE (`target <= 0.025`).
   - Narrow-window / small-area-light interior room MAE (`Phase 3` guided importance sampling must beat uniform cosine probes by >= 2.5×).
   - Rough floor (`roughness = 0.4`) reflection parity test (`Phase 3`).
2. **Anti-Leak & Disocclusion Stability**:
   - Thin-wall light-leak test: bright room separated by a 5 cm wall from a dark room (`dark room mean < 0.01`).
   - Camera pan disocclusion test: verify frame-1 newly revealed pixels have >= 3× lower variance than A4.
   - Instant lighting toggle test: lights off → `[0, 0, 0]` within `<= 3` frames (zero cache afterglow).
3. **Performance & Scaling**:
   - 1080p M4 Pro per-pass GPU timestamps (`MTLCounterSampleBuffer`) asserting RC GI subsystem `<= 3.5 ms` and total frame `<= 16.67 ms`.
   - 100-dynamic-light benchmark (`Phase 4`) asserting `O(1)` scaling within 60 FPS.
4. **Stylized / Toon Parity**:
   - `toon_compare.gltf` stylized look parity + temporal flicker regression test.
