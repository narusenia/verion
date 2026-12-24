# Stylization & Art-Directable Physical Rendering Reference

Verion implements **Art-Directable Physical Rendering**: every surface begins with a physically based metallic-roughness BSDF (`BaseBsdf`) integrated by hardware ray tracing, and non-physical stylization is applied exclusively as an isolated post-integration layer stack (`Material::stylization`) over decomposed first-hit lighting AOVs and G-Buffer attributes.

---

## 1. Core Architecture & Design Principles

### 1.1 Separation of Physical Base and Stylization

In `crates/verion-scene/src/material.rs`, the Material IR strictly separates physical transport properties from art-direction layers (ADR-0008):

```rust
pub struct Material {
    pub base: BaseBsdf,
    pub stylization: Vec<StylizationLayer>,
    pub outputs: OutputChannels,
}
```

- **GPU-independent crates**: `verion-scene` and `verion-stylization` have zero GPU API dependencies.
- **Independent change tracking**: Editing `Material::stylization` increments `Scene::revisions().stylization` (and `revisions().material`) without populating `Changes::materials`, because physical path-tracing buffers do not depend on stylization layers.
- **Layer execution order**:
  1. `StylizationLayer::HybridSurface` supplies per-component blend weights read by other layers (first occurrence is used; defaults to all `0.0` when omitted).
  2. `StylizationLayer::OutlineStyle` is deferred to the screen-space PostProcess pass (`shaders/postprocess.slang` / `verion_stylization::outline`).
  3. All remaining layers (`ToonRamp`, `ShadowPalette`, `RimLight`, `MatCap`, `StylizedSpecular`, `FaceShadow`, `HairHighlight`) execute sequentially in the exact order they appear in `Material::stylization`. Repeating a layer type composes them in order.

### 1.2 First-Hit Lighting AOV Decomposition

Rather than hacking the BSDF during recursive path tracing, the integrator records first-hit radiance split by lobe and per-light slot into a 65-float-per-pixel accumulation buffer (`LightingAovs`). Indirect bounces beyond the first hit remain physically simulated and are filed under the lobe selected at the primary bounce.

Before layer evaluation begins, the Stylization Pass performs two structural decompositions:

1. **Indirect GI flattening (`HybridSurface::gi`)**:
   Each material computes a frame-wide ambient ratio per RGB channel:
   $$\text{ambient}_m = \frac{\sum_{p \in m} \text{indirectDiffuse}_p}{\sum_{p \in m} \text{albedo}_p} \quad (\text{or } 0 \text{ where } \sum \text{albedo} \le 10^{-6})$$
   Indirect diffuse is flattened toward this uniform fill before any `ShadowPalette` grading runs:
   $$\text{indirect} = \operatorname{lerp}(\text{indirectDiffuse},\; \text{albedo} \cdot \text{ambient}_m,\; h_{\text{gi}})$$
2. **Direct Specular vs. Indirect Reflections**:
   Physical `specular` contains both direct highlights and bounced glossy reflections. Direct specular is reconstructed from the four light slots and clamped to physical specular:
   $$\text{directSpec} = \operatorname{clamp}\!\left(\sum_{s=0}^{3} \text{lightS}_s \cdot \max(\mathbf{N} \cdot \text{lightDir}_s,\, 0) \cdot \text{lightLit}_s,\; \mathbf{0},\; \max(\text{physSpecular},\, \mathbf{0})\right)$$
   $$\text{reflections} = \text{physSpecular} - \text{directSpec}$$
   Only `directSpec` is replaced by `StylizedSpecular` or `HairHighlight` (via `HybridSurface::specular`), while `reflections` is attenuated independently by `reflectionKept = 1.0 - HybridSurface::reflection`.

Final pixel composition after all per-pixel layers:

$$\mathbf{C}_{\text{out}} = \text{diffuse} + \text{indirect} + \text{specular} + \text{reflections} \cdot \text{reflectionKept} + \text{transmission} + \text{emission} + \text{added}$$

Background pixels (`material_id == 0` or `material_id > material_count`) bypass stylization completely and output the physical sum:
$$\mathbf{C}_{\text{bg}} = \text{directDiffuse} + \text{indirectDiffuse} + \text{physSpecular} + \text{transmission} + \text{emission}$$

### 1.3 Reference Mode Bypass & Non-Physical Metadata Marking

- **Strict bypass**: `verion_render::Mode::Reference` never invokes `stylize_image`, `render_stylized`, `outline`, or `color_grade`. `Settings::validate()` rejects non-identity `ColorGrade`, `Restir`, `NrcSettings`, `TemporalSettings`, and non-zero `indirect_clamp` in Reference Mode.
- **Metadata marking**: `verion_render_io::exr_out::write_exr` writes `verion/physical = "true"` **only** when `Mode::Reference` is used with no denoiser, no adaptive sampling, no ReSTIR, no NRC, no temporal reprojection, and an untouched scene-linear `OutputTransform` (`ToneMap::None` and `Oetf::Linear`). Every stylized render records `verion/physical = "false"` and embeds `verion/stylizationRevision` (matching `Revisions::stylization`).

### 1.4 CPU vs. GPU Parity & Aerion A2 Shared Pass

Verion maintains bit-equivalent algorithms between CPU (`crates/verion-stylization/src/lib.rs`, `postprocess.rs`) and GPU (`shaders/stylize_ambient.slang`, `shaders/stylize.slang`, `shaders/postprocess.slang`):

| Execution Path | When Used | Implementation | Readback Cost |
|---|---|---|---|
| **Verion GPU Stylize** | `Mode::Stylized` without OIDN denoising and without multi-slice shutter blur | `stylize_ambient.slang` → `stylize.slang` → `postprocess.slang` on Metal / Vulkan | 12 B/px (final beauty only; avoids 260 B/px `LightingAovs` readback) |
| **Verion CPU Stylize** | `Mode::Stylized` with OIDN (`DenoiseStage::Input` or `DenoiseStage::Output`) or `--shutter-steps > 1` | `verion_stylization::stylize_image` → `post_effects` → `outline` → `color_grade` → `vignette_and_grain` (multi-threaded up to 16 workers for `>= 4096` px) | Full `LightingAovs` + G-Buffer |
| **Aerion A2/A3 Shared Pass** | Real-time `AerionRenderer` with `RenderOptions::stylized = true` | Standalone path runs `stylize_ambient.metal` + `stylize.metal`; composed (SVGF / upscaled) path runs `stylize_ambient_tex.metal` + fused `upsample_stylize.metal` (sharing `shaders/include/stylize_core.slang`, eliminating the 540 MB 1080p `final_lighting` buffer). `postprocess.metal` runs only when `needs_outline` or post-effects/DoF/MB/FXAA are active. | Zero readback during presentation; optional beauty/AOV readback |

```mermaid
flowchart LR
    PT["Verion Path Tracer (pt_core.slang)"] --> LAOV["LightingAovs (65 f32/px)"]
    AE["Aerion Direct/GI + Upsample"] --> LAOV
    GB["Primary G-Buffer (gbuffer.slang / Aerion)"] --> STY["stylize.slang"]
    LAOV --> AMB["stylize_ambient.slang (if any hybrid.gi > 0)"]
    AMB --> STY
    LAOV --> STY
    STY --> PP["postprocess.slang (Outlines, Post FX, Grade)"]
    GB --> PP
    PP --> OUT["Final Linear HDR Beauty (3 f32/px)"]
```

---

## 2. Lighting AOVs & G-Buffer Layout

### 2.1 `LightingAovs` 65-Float Per-Pixel Buffer (`LIGHTING_STRIDE = 65`)

Defined identically in `crates/verion-gpu/src/readback.rs`, `shaders/include/pt_core.slang`, `shaders/stylize.slang`, `shaders/stylize_ambient.slang`, and `shaders/aerion/resolve_direct.slang` (260 bytes/pixel):

| Float Offset | Count | Field / Meaning | Resolution Formula (`invS = 1 / samples`) |
|---:|---:|---|---|
| `0..3` | 3 | `direct_diffuse` RGB running sum | `val * invS` |
| `3..6` | 3 | `indirect_diffuse` RGB running sum | `val * invS` |
| `6..9` | 3 | `specular` RGB running sum (direct + indirect reflections) | `val * invS` |
| `9..12` | 3 | `transmission` RGB running sum | `val * invS` |
| `12..15` | 3 | `emission` RGB running sum (sky radiance on miss) | `val * invS` |
| `15` | 1 | `visLit` — sum of unshadowed direct-light luminance | `visibility = visTotal > 0 ? visLit / visTotal : 1.0` |
| `16` | 1 | `visTotal` — sum of total direct-light luminance | Denominator for `visibility` |
| `17..29` | 12 | Light Slot 0 (`SLOT_WORDS = 12`) | Strongest punctual light |
| `29..41` | 12 | Light Slot 1 (`SLOT_WORDS = 12`) | 2nd strongest punctual light |
| `41..53` | 12 | Light Slot 2 (`SLOT_WORDS = 12`) | 3rd strongest punctual light (and pooled 4th+ punctual lights) |
| `53..65` | 12 | Light Slot 3 (`SLOT_WORDS = 12`) | Emissive triangles + environment map (or Virtual Main Light) |

#### Per-Light Slot Layout (`SLOT_WORDS = 12`, `LIGHT_SLOTS = 4`)

Each slot begins at `o = pixel * 65 + 17 + 12 * slot` and mirrors Aerion's `SlotAccum` struct (`shaders/aerion/resolve_direct.slang`) and Verion's `addSlot` helper (`shaders/include/pt_core.slang`):

| Relative Offset | `SlotAccum` Field | Accumulated Quantity | Resolved Per-Pixel Value |
|---:|---|---|---|
| `+0..3` | `float3 u` | Sum of unshadowed diffuse contribution divided by $\cos\theta$ | `light_u = u * invS` |
| `+3` | `float w` | Sum of $\operatorname{lum}(u)$ | Weight denominator for `light_response` |
| `+4` | `float wr` | Sum of $\operatorname{lum}(u) \cdot r$, where $r = \cos(\mathbf{N},\mathbf{L}) \cdot \text{visibility}$ | `light_response = w > 0 ? wr / w : 0` |
| `+5..8` | `float3 s` | Sum of unshadowed specular contribution divided by $\cos\theta$ | `light_s = s * invS` |
| `+8..11` | `float3 wdWi` | Sum of $w_d \cdot \mathbf{w}_i$, where $w_d = \operatorname{lum}(u) + \operatorname{lum}(s)$ | `light_dir = wd > 0 ? wdWi / wd : 0` |
| `+11` | `float wdLit` | Sum of $w_d \cdot \text{lit}$ ($\text{lit} \in \{0, 1\}$) | `light_lit = wd > 0 ? wdLit / wd : 0` |

Here $\operatorname{lum}(\mathbf{c}) = 0.2126\,c_r + 0.7152\,c_g + 0.0722\,c_b$. Non-finite (`NaN`/`Inf`) samples are dropped in `addSlot` / `accumSlot` before accumulation so a single bad sample cannot poison the running sum. For adaptive sampling (`stylizeParams[3] != 0`), `invS = 1.0 / max(pixelStats[3 * pixel], 1.0)`; otherwise `invS = 1.0 / max(samples, 1)`.

#### Light Slot Assignment & Virtual Main Light (ADR-0020)

In `verion_gpu::pack::pack_lights`:
- Punctual lights (`Point`, `Directional`, `Spot`) are ranked in stable descending order by `luminance(color) * intensity`. Light `rank` receives slot `min(rank, 2)`, so the two strongest lights own slots 0 and 1, while the 3rd and all weaker punctual lights share slot 2.
- Emissive mesh triangles and environment lighting populate slot 3.
- **Virtual Main Light (`Scene::stylization_world`, `StylizationWorld`)**:
  - `virtual_light: bool` (default `true`), `direction: Option<[f32; 3]>` (default `None`), `strength: f32` (default `1.0`).
  - When enabled and an `EnvironmentMap` is present, Verion locates the brightest 1% of texels above the solid-angle-weighted mean luminance. If the cluster's energy-weighted mean direction has normalized length $\ge 0.5$ and its mean luminance is $\ge 1.5\times$ the global map mean (or if `direction` is explicitly overridden), a synthetic directional light (`KIND_VIRTUAL`) with the whole environment's cosine-weighted irradiance along that direction (scaled by `strength`) owns slot 3 for stylization while leaving physical environment lighting unchanged.

### 2.2 Primary-Hit G-Buffer AOVs (`shaders/gbuffer.slang`, `verion_gpu::Aovs`)

Generated in a single primary-ray dispatch (`gbuffer.slang`) or by Aerion's visibility resolve passes:

| Buffer | Stride / Pixel | Type | Contents | Miss Value |
|---|---:|---|---|---|
| `normals` | 3 | `f32` | World-space unit shading normal (flipped to face incoming ray) | `(0, 0, 0)` |
| `albedoDepth` | 4 | `f32` | `albedo.rgb` (base color $\times$ base color texture, mip 0), `depth` (distance along camera forward axis, `rayT * -d.z`) | `(0, 0, 0, 0)` |
| `objectIds` | 1 | `u32` | `instance_index + 1` | `0` |
| `materialIds` | 1 | `u32` | `material_index + 1` | `0` |
| `coverage` | 1 | `f32` | Anti-aliased coverage from a 4×4 stratified sub-pixel grid (traces up to 8 translucent alpha layers when `has_translucent` is set) | `0.0` |
| `motion` | 2 | `f32` | Screen-space velocity `(prev_px.x - cur_px.x, prev_px.y - cur_px.y)` in pixels; sky misses project the ray direction through `prev_w2c` | `(0, 0)` (or sky rotation velocity) |
| `uvSdf` | 3 | `f32` | `(u, v, face_sdf)` — interpolated UV and per-vertex `Mesh::face_sdf` attribute | `(0, 0, -1.0)` |
| `tangents` | 3 | `f32` | World-space unit strand tangent along UV `+V` ($\partial \mathbf{P}/\partial v$), Gram-Schmidt orthogonalized to shading normal (falls back to world `+Y` or `+X`) | `(0, 0, 0)` |

---

## 3. `HybridSurface` Continuous Blend Parameters

`verion_scene::HybridSurface` (`REQ-STY-001`) provides continuous `[0.0, 1.0]` artistic sliders between physical PBR (`0.0`) and stylized shading (`1.0`). Every field validates within `0.0..=1.0` (NaN rejected).

| Field | Type | Range | `Default` | `HybridSurface::TOON` | Effect |
|---|---|---:|---:|---:|---|
| `diffuse` | `f32` | `0.0..=1.0` | `0.0` | `1.0` | Blends `directDiffuse` toward `ToonRamp` output (`lerp(diffuse, toon, hDiffuse)`) and scales `FaceShadow` blend (`hDiffuse * fs.strength`). |
| `specular` | `f32` | `0.0..=1.0` | `0.0` | `1.0` | Blends reconstructed direct specular toward `StylizedSpecular` or `HairHighlight` (`lerp(specular, st, hSpec)`). |
| `gi` | `f32` | `0.0..=1.0` | `0.0` | `1.0` | Flattens `indirectDiffuse` toward per-material uniform ambient fill (`lerp(indirectDiffuse, albedo * ambient, hGi)`) prior to `ShadowPalette`. |
| `shadow` | `f32` | `0.0..=1.0` | `0.0` | `1.0` | Scales `ShadowPalette` tinting weight (`wSh = shadowness * hShadow`) on both direct and indirect diffuse. |
| `outline` | `f32` | `0.0..=1.0` | `0.0` | `1.0` | Master opacity multiplier for `OutlineStyle` in `postprocess.slang`. If `0.0`, outlines are disabled even when `OutlineStyle` is present. |
| `reflection` | `f32` | `0.0..=1.0` | `0.0` | `0.0` | Removes indirect specular reflections (`reflectionKept = 1.0 - hRefl`). Kept at `0.0` in `TOON` so glossy materials preserve environment/scene reflections unless explicitly suppressed. |

---

## 4. `StylizationLayer` Complete Reference

All color parameters are linear RGB in the scene's working color space (`ColorSpace::LinearRec709` or `ColorSpace::AcesCg`), non-negative and finite. Angles are specified in degrees. Validation is enforced by `StylizationLayer::validate()`.

### 4.1 `ToonRamp` (`REQ-STY-002`)

Quantizes each light slot's diffuse response (`cos(N, L) * visibility`) independently into discrete or feathered cel bands.

| Field | Type | Range / Constraint | Default | Description |
|---|---|---|---|---|
| `thresholds` | `Vec<f32>` | Strictly increasing values in `0.0..=1.0` (may be empty for 1 band) | *(required)* | Band boundary positions on wrapped response. |
| `feather` | `f32` | `0.0..=1.0` | *(required; `0.0` in glTF)* | Smoothstep transition width centered on each threshold (`0.0` = hard step). |
| `palette` | `Vec<[f32; 3]>` | Length must equal `thresholds.len() + 1`; finite `>= 0.0` | *(required)* | Linear RGB multipliers per band, ordered from darkest to brightest. |
| `light_wrap` | `f32` | `0.0..=1.0` | *(required; `0.0` in glTF)* | Shifts light past the geometric terminator. |

**Evaluation formula**:
For each light slot $s \in \{0..3\}$ with response $r_s = \text{lightResp}[s]$:
$$r = \operatorname{clamp}\!\left(\frac{r_s + \text{light\_wrap}}{1 + \text{light\_wrap}},\; 0,\; 1\right)$$
Starting from $\mathbf{c} = \text{palette}[0]$, for each threshold $t_i$ and color $\mathbf{p}_{i+1} = \text{palette}[i+1]$:
$$w_i = \begin{cases} \operatorname{smoothstep}(t_i - 0.5\,\text{feather},\; t_i + 0.5\,\text{feather},\; r) & \text{if } \text{feather} > 0 \\ \mathbf{1}[r \ge t_i] & \text{otherwise} \end{cases}$$
$$\mathbf{c} \leftarrow \mathbf{c} + (\mathbf{p}_{i+1} - \mathbf{c})\,w_i$$
Then $\text{toon} = \sum_{s=0}^{3} \text{lightU}[s] \cdot \mathbf{c}(r_s)$ and $\text{diffuse} \leftarrow \operatorname{lerp}(\text{diffuse},\, \text{toon},\, h_{\text{diffuse}})$.

### 4.2 `ShadowPalette` (`REQ-STY-003`)

Applies separate HDR-preserving HSV color grades to shadowed regions of direct and indirect diffuse light.

| Field | Type | Range | Default | Description |
|---|---|---|---|---|
| `direct` | `ColorAdjust` | See below | Identity (`0.0, 1.0, 1.0`) | HSV adjustment applied to `diffuse` in shadow. |
| `indirect` | `ColorAdjust` | See below | Identity (`0.0, 1.0, 1.0`) | HSV adjustment applied to `indirect` (bounce fill) in shadow. |

`ColorAdjust` fields:

| Field | Type | Range | Default | Description |
|---|---|---|---|---|
| `hue_shift` | `f32` | `-180.0..=180.0` (deg) | `0.0` | Hue rotation in degrees (converted via `hue_shift / 60.0` in 6-sector HSV). |
| `saturation` | `f32` | `>= 0.0` (finite) | `1.0` | Saturation multiplier (resulting saturation clamped to `<= 1.0`). |
| `value` | `f32` | `>= 0.0` (finite) | `1.0` | Value (max-channel brightness) multiplier; preserves HDR dynamic range and keeps pure black (`v <= 0`) unchanged. |

**Shadowness & blending**:
$$\text{full} = \operatorname{lum}\!\left(\sum_{s=0}^{3} \text{lightU}[s]\right), \qquad w_{\text{sh}} = \begin{cases} \operatorname{clamp}\!\left(1 - \frac{\operatorname{lum}(\text{diffuse})}{\text{full}},\; 0,\; 1\right) \cdot h_{\text{shadow}} & \text{if } \text{full} > 10^{-6} \\ 0 & \text{otherwise} \end{cases}$$
$$\text{diffuse} \leftarrow \operatorname{lerp}(\text{diffuse},\, \operatorname{grade}(\text{diffuse},\, \text{direct}),\, w_{\text{sh}})$$
$$\text{indirect} \leftarrow \operatorname{lerp}(\text{indirect},\, \operatorname{grade}(\text{indirect},\, \text{indirect\_adj}),\, w_{\text{sh}})$$

### 4.3 `RimLight` (`REQ-STY-005`)

Adds a non-physical silhouette rim highlight directly into the additive `added` accumulator. Independent of `HybridSurface` and independent of absolute light intensity.

| Field | Type | Range | Default | Description |
|---|---|---|---|---|
| `color` | `[f32; 3]` | Finite `>= 0.0` | `[1.0, 1.0, 1.0]` | Linear RGB rim color. |
| `width` | `f32` | `0.0..=1.0` | `0.3` | Fresnel band thickness; starts where $1 - \max(\mathbf{N}\cdot\mathbf{V}, 0)$ crosses $1 - \text{width}$ (`0.0` disables Fresnel band when using pure depth-offset rim). |
| `feather` | `f32` | `0.0..=1.0` | `0.05` | Smoothstep edge softness (`0.0` = hard step). |
| `follow_light` | `f32` | `0.0..=1.0` | `1.0` | `0.0` = rim wraps all around the silhouette; `1.0` = restricted to light-facing side. |
| `strength` | `f32` | Finite `>= 0.0` | `1.0` | Additive multiplier (`0.0` disables). |
| `depth_width` | `f32` | `0.0..=16.0` (px) | `0.0` | Optional screen-space depth-offset anime rim width in pixels (`0.0` disables). Samples neighbor depth along the view-projected surface normal for uniform-pixel-width silhouettes even on flat or concave geometry. |
| `depth_threshold` | `f32` | `0.0..=1.0` | `0.05` | Relative depth jump `(nDepth - myDepth) / max(myDepth, 1e-6)` required to trigger the depth-offset rim. |

**Evaluation formula** (active when `strength > 0` and $|\mathbf{N}|^2 \ge 0.5$):
- **Fresnel band** (when `width > 0`): $x = 1 - \max(\mathbf{N}\cdot\mathbf{V},\, 0)$, $e = 1 - \text{width}$,
  $$\text{fresnelBand} = \begin{cases} \operatorname{smoothstep}(e - 0.5\,\text{feather},\; e + 0.5\,\text{feather},\; x) & \text{if } \text{feather} > 0 \\ \mathbf{1}[x \ge e] & \text{otherwise} \end{cases}$$
- **Screen-space depth-offset band** (when `depth_width > 0` and `myDepth > 0`): projects $\mathbf{N}$ into screen space $\mathbf{d}_2 = \operatorname{normalize}(n_{\text{view},x},\, -n_{\text{view},y})$, reads `nDepth` at pixel $\operatorname{clamp}(\operatorname{round}(\text{px} + \mathbf{d}_2 \cdot \text{depth\_width}))$, and sets `depthBand = 1.0` on background (`nDepth <= 0`) or ramps `(nDepth - myDepth) / myDepth` across `depth_threshold` (feathered by `max(depth_threshold * feather, 1e-4)` when `feather > 0`).
- Combined band: $\text{band} = \max(\text{fresnelBand},\, \text{depthBand})$.

Using per-slot contribution weight $w_s = \operatorname{lum}(\text{lightU}[s]) + \operatorname{lum}(\text{lightS}[s])$ and $W = \sum_{s=0}^{3} w_s > 0$:
$$\text{lit} = \sum_{s=0}^{3} \frac{w_s}{W} \cdot \operatorname{lerp}\!\left(1,\; \operatorname{clamp}(\mathbf{N}\cdot\text{lightDir}[s],\, 0,\, 1),\; \text{follow\_light}\right) \cdot \text{lightLit}[s]$$
$$\text{added} \mathrel{+}= \text{color} \cdot (\text{strength} \cdot \text{band} \cdot \text{lit})$$

### 4.4 `MatCap` (`REQ-STY-012`)

Replaces diffuse, indirect, specular, and reflection shading with a view-space spherical texture lookup. Independent of scene lights and `HybridSurface`; preserves `transmission`, `emission`, `added` (rim), and outlines.

| Field | Type | Range | Default | Description |
|---|---|---|---|---|
| `image` | `ImageId` | Valid scene image index | *(required)* | Square lit-sphere image in working space (bilinear clamped lookup). |
| `strength` | `f32` | `0.0..=1.0` | *(required; `1.0` in glTF)* | `0.0` = physical shading; `1.0` = full MatCap replacement. |
| `albedo` | `f32` | `0.0..=1.0` | *(required; `0.0` in glTF)* | Degree to which the sampled MatCap color is multiplied by the surface albedo. |

**Evaluation formula**:
With view-space normal $(n_x, n_y) = (\mathbf{N} \cdot \mathbf{R}_{\text{cam}},\, \mathbf{N} \cdot \mathbf{U}_{\text{cam}})$:
$$u = 0.5 + 0.5\,n_x, \qquad v = 0.5 - 0.5\,n_y$$
$$\mathbf{m} = \operatorname{bilinearTex}(\text{image},\, u,\, v) \cdot \operatorname{lerp}(\mathbf{1},\, \text{albedo},\, \text{mc.albedo})$$
$$\text{diffuse} \leftarrow \operatorname{lerp}(\text{diffuse},\, \mathbf{m},\, k), \quad \text{indirect} \mathrel{*}= (1 - k), \quad \text{specular} \mathrel{*}= (1 - k), \quad \text{reflectionKept} \mathrel{*}= (1 - k)$$
where $k = \text{mc.strength}$.

### 4.5 `StylizedSpecular` (`REQ-STY-004`)

Replaces direct specular with per-light geometric or hand-drawn highlights blended via `HybridSurface::specular`.

| Field | Type | Range | Default | Description |
|---|---|---|---|---|
| `shape` | `HighlightShape` | `Band`, `Ellipse`, `Image` | `HighlightShape::Band` | Highlight silhouette metric. |
| `size` | `f32` | `0.0..=1.0` | `0.05` | Highlight extent (`1 - N·H <= size` for `Band`). |
| `feather` | `f32` | `0.0..=1.0` | `0.02` | Soft edge width (ignored for `Image` or when `ramp` is `Some`). |
| `color` | `[f32; 3]` | Finite `>= 0.0` | `[1.0, 1.0, 1.0]` | Linear RGB highlight color. |
| `strength` | `f32` | Finite `>= 0.0` | `1.0` | Multiplier independent of light intensity. |
| `ramp` | `Option<ToonRamp>` | Valid `ToonRamp` | `None` | Optional multi-step highlight ramp (e.g., core + halo); `palette[0]` is outside the highlight. |

`HighlightShape` variants:

| Variant | Fields | Ranges | Description |
|---|---|---|---|
| `Band` | *(none)* | — | Circular highlight with metric $x = 1 - \mathbf{N}\cdot\mathbf{H}$. |
| `Ellipse` | `stretch: f32`, `angle: f32` | `stretch` in `0.1..=10.0` (glTF default `2.0`), `angle` in `-180.0..=180.0` (default `0.0`) | Elongated band rotated counter-clockwise from screen right by `angle` degrees. |
| `Image` | `image: ImageId`, `angle: f32` | Valid image, `angle` in `-180.0..=180.0` | Hand-drawn RGB highlight texture centered on the half-vector; black outside `[0, 1]^2`. Ignores `feather` and `ramp`. |

**Surface frame & shape formulas**:
A screen-aligned tangent basis $(\mathbf{t}_x, \mathbf{t}_y)$ is constructed by projecting `camRight` onto the tangent plane perpendicular to $\mathbf{N}$ (falling back to world $+X$ or $+Y$ if degenerate) and setting $\mathbf{t}_y = \mathbf{N} \times \mathbf{t}_x$. For each light slot $s$ with $\operatorname{lum}(\text{lightS}[s]) \ge 10^{-6}$, non-zero half-vector $\mathbf{H} = \operatorname{normalize}(\text{lightDir}[s] + \mathbf{V})$, and $\mathbf{N}\cdot\mathbf{H} > 0$:

Let $o_x = \mathbf{H}\cdot\mathbf{t}_x$, $o_y = \mathbf{H}\cdot\mathbf{t}_y$, and $(a, b) = (o_x \cos\theta + o_y \sin\theta,\; -o_x \sin\theta + o_y \cos\theta)$ with $\theta = \operatorname{radians}(\text{angle})$:
- **`Band`**: $x = 1 - \mathbf{N}\cdot\mathbf{H}$
- **`Ellipse`**: $x = \tfrac{1}{2}\!\left((a / \text{stretch})^2 + b^2\right)$
- **`Image`**: $r = \max(\sqrt{2\,\text{size}},\, 10^{-4})$, $u = 0.5 + 0.5\,a/r$, $v = 0.5 - 0.5\,b/r$; if $(u, v) \in [0, 1]^2$, adds $\operatorname{bilinearTex}(\text{image}, u, v) \cdot \text{lightLit}[s]$.

For `Band` and `Ellipse`:
- If `ramp` is `Some(r)`: response $\rho = \operatorname{clamp}(1 - x/\text{size},\, 0,\, 1)$ (or $\mathbf{1}[x \le 0]$ when $\text{size} = 0$), evaluated via `rampColor(r, \rho)`.
- Else if `feather > 0`: $\text{band} = 1 - \operatorname{smoothstep}(\text{size} - 0.5\,\text{feather},\; \text{size} + 0.5\,\text{feather},\; x)$.
- Else: $\text{band} = \mathbf{1}[x \le \text{size}]$.

All slots sum weighted by `lightLit[s]`, multiplied by `color * strength`, and blended via `specular = lerp(specular, st, hSpec)`.

### 4.6 `FaceShadow` (`REQ-STY-009`)

Replaces per-light diffuse response on character faces using a horizontal light-azimuth threshold against a 2D SDF texture or per-vertex `Mesh::face_sdf` attribute, ensuring artifact-free facial shadows under head, camera, and light motion.

| Field | Type | Range / Constraint | Default | Description |
|---|---|---|---|---|
| `sdf_texture` | `Option<ImageId>` | Linear grayscale image (red channel in `0..=1`) | `None` | 2D Face SDF authored for light on `+right`. When `None`, uses `Mesh::face_sdf` (`_VERION_FACE_SDF` in glTF). |
| `forward` | `[f32; 3]` | Finite, $\|\mathbf{f}\|^2 > 10^{-8}$ | `[0.0, 0.0, 1.0]` | Head forward axis in object space. |
| `right` | `[f32; 3]` | Finite, $\|\mathbf{f} \times \mathbf{r}\|^2 > 10^{-8}$ | `[1.0, 0.0, 0.0]` | Head right axis in object space (Gram-Schmidt orthogonalized to `forward`). |
| `shadow_color` | `[f32; 3]` | Finite `>= 0.0` | `[0.5, 0.45, 0.5]` | Linear RGB shadow tint multiplier. |
| `feather` | `f32` | `0.0..=1.0` | `0.05` | Soft edge width at the SDF threshold (`0.0` = hard step). |
| `offset` | `f32` | `-1.0..=1.0` | `0.0` | Threshold shift (positive expands shadow, negative shrinks it). |
| `strength` | `f32` | `0.0..=1.0` | `1.0` | Blend strength multiplied by `HybridSurface::diffuse`. |
| `flip` | `bool` | `true` / `false` | `false` | Reverses horizontal left/right light-side detection. |

**Evaluation formula**:
1. Transform `forward` and `right` by the hit instance's 3×3 linear transform (`object_transform` / `instances[(objId - 1) * 16 + 4..]`), normalize $\mathbf{w}_f$, orthogonalize and normalize $\mathbf{w}_r$.
2. For each light slot $s$:
   - If $|\text{lightDir}[s]|^2 < 10^{-6}$ (e.g., pooled omnidirectional environment without virtual light), fall back to $\text{lightU}[s] \cdot \text{lightResp}[s]$.
   - Project $\mathbf{L} = \text{lightDir}[s]$ onto the horizontal head plane: $l_x = \mathbf{L}\cdot\mathbf{w}_r$, $l_z = \mathbf{L}\cdot\mathbf{w}_f$, $f_{\text{dot}} = \operatorname{clamp}(l_z / \sqrt{l_x^2 + l_z^2},\, -1,\, 1)$.
   - Determine side: $\text{rightSide} = \text{flip} \;?\; (l_x < 0) : (l_x \ge 0)$.
   - Threshold: $\tau = \operatorname{clamp}(\arccos(f_{\text{dot}}) / \pi + \text{offset},\; 0,\; 1)$.
   - Sample SDF:
     - Texture mode: wrap UV to $[0, 1)$, sample $\operatorname{bilinearTex}(\text{tex}, \text{rightSide} ? u : 1 - u,\, v).r$.
     - Vertex mode (`hitFaceSdf >= 0`): $s_c = \operatorname{clamp}(\text{hitFaceSdf}, 0, 1)$, use $\text{rightSide} ? s_c : (1 - s_c)$.
   - Compute lit factor $f_{\text{lit}} = \text{feather} > 0 ? \operatorname{smoothstep}(\tau - 0.5\,\text{feather}, \tau + 0.5\,\text{feather}, \text{sdf}) : \mathbf{1}[\text{sdf} \ge \tau]$, modulated by ray-traced visibility $\text{lit} = f_{\text{lit}} \cdot \text{lightLit}[s]$.
   - Accumulate $\text{faceDiff} \mathrel{+}= \text{lightU}[s] \cdot \operatorname{lerp}(\text{shadow\_color},\, \mathbf{1},\, \text{lit})$.
3. Blend into diffuse: $\text{diffuse} \leftarrow \operatorname{lerp}(\text{diffuse},\, \text{faceDiff},\, h_{\text{diffuse}} \cdot \text{strength})$.

### 4.7 `HairHighlight` (`REQ-STY-009`)

Anisotropic Kajiya-Kay stylized hair highlight ("angel ring") with dual normal-shifted lobes derived from the mesh's UV `+V` strand tangent (`tangents` G-Buffer). Replaces direct specular blended by `HybridSurface::specular`.

| Field | Type | Range | Default | Description |
|---|---|---|---|---|
| `color` | `[f32; 3]` | Finite `>= 0.0` | `[1.0, 1.0, 1.0]` | Primary highlight linear RGB color. |
| `strength` | `f32` | Finite `>= 0.0` | `1.0` | Primary highlight intensity. |
| `size` | `f32` | `0.0..=1.0` | `0.05` | Band half-width on $1 - \sin(\mathbf{T}, \mathbf{H})$. |
| `feather` | `f32` | `0.0..=1.0` | `0.02` | Soft band edge width. |
| `shift` | `f32` | `-1.0..=1.0` | `0.0` | Primary lobe tangent shift along shading normal $\mathbf{N}$. |
| `shift_texture` | `Option<ImageId>` | Linear grayscale image (red channel, `0.5` neutral) | `None` | Per-strand shift variation map sampled at wrapped UV. |
| `shift_scale` | `f32` | `0.0..=2.0` | `0.2` | Amplitude scaling `(tex.r - 0.5) * shift_scale`. |
| `angle` | `f32` | `-180.0..=180.0` (deg) | `0.0` | Rotation of strand direction in the tangent plane (`0.0` = UV `+V`). |
| `secondary_color` | `[f32; 3]` | Finite `>= 0.0` | `[0.8, 0.7, 0.6]` | Secondary lobe linear RGB color. |
| `secondary_strength` | `f32` | Finite `>= 0.0` | `0.0` | Secondary lobe intensity (`0.0` disables secondary lobe). |
| `secondary_shift` | `f32` | `-1.0..=1.0` | `0.15` | Secondary lobe tangent shift along $\mathbf{N}$. |

**Evaluation formula**:
1. Orthogonalize `hitTangent` (falling back to world `+Y` or `+X` if missing/collinear) against $\mathbf{N}$ to get unit $\mathbf{T}$, form $\mathbf{B} = \mathbf{N} \times \mathbf{T}$, and rotate:
   $$\mathbf{T}_{\text{dir}} = \cos(\text{angle})\,\mathbf{T} + \sin(\text{angle})\,\mathbf{B}$$
2. Compute shifted strand tangents for primary and secondary lobes:
   $$\Delta_{\text{tex}} = (\operatorname{bilinearTex}(\text{shift\_texture}, u, v).r - 0.5) \cdot \text{shift\_scale}$$
   $$\mathbf{T}_1 = \operatorname{normalize}(\mathbf{T}_{\text{dir}} + (\text{shift} + \Delta_{\text{tex}})\,\mathbf{N}), \qquad \mathbf{T}_2 = \operatorname{normalize}(\mathbf{T}_{\text{dir}} + (\text{secondary\_shift} + \Delta_{\text{tex}})\,\mathbf{N})$$
3. For each light slot $s$ with $\operatorname{lum}(\text{lightS}[s]) \ge 10^{-6}$, unit half-vector $\mathbf{H}$, and $\mathbf{N}\cdot\mathbf{H} > 0$, evaluate each active lobe $i \in \{1, 2\}$:
   $$\sin(\mathbf{T}_i, \mathbf{H}) = \sqrt{\max(1 - (\mathbf{T}_i \cdot \mathbf{H})^2,\; 0)}, \qquad x_i = 1 - \sin(\mathbf{T}_i, \mathbf{H})$$
   $$b_i = \begin{cases} 1 - \operatorname{smoothstep}(\text{size} - 0.5\,\text{feather},\; \text{size} + 0.5\,\text{feather},\; x_i) & \text{if } \text{feather} > 0 \\ \mathbf{1}[x_i \le \text{size}] & \text{otherwise} \end{cases}$$
   $$\text{hairSp} \mathrel{+}= \text{col}_i \cdot (\text{str}_i \cdot b_i \cdot \text{lightLit}[s])$$
4. Blend into specular: $\text{specular} \leftarrow \operatorname{lerp}(\text{specular},\, \text{hairSp},\, h_{\text{specular}})$.

### 4.8 `OutlineStyle` (`REQ-STY-009`)

Screen-space silhouette, depth-discontinuity, and crease-angle ink outlines executed in `shaders/postprocess.slang` (and `verion_stylization::outline`). Lines always grow **into the nearer object** and never paint background pixels (`material_id == 0`).

| Field | Type | Range | Default | Description |
|---|---|---|---|---|
| `color` | `[f32; 3]` | Finite `>= 0.0` | `[0.0, 0.0, 0.0]` | Linear RGB ink color. |
| `width` | `f32` | `1.0..=8.0` (px) | `2.0` | Base line thickness in pixels. |
| `depth_threshold` | `f32` | `0.0..=1.0` | `0.05` | Relative depth jump `(nDepth - myDepth) / max(myDepth, 1e-6)` that triggers a depth edge. |
| `crease_angle` | `f32` | `0.0..=180.0` (deg) | `45.0` | Angle between neighboring normals on the same `object_id` that triggers an interior crease. |
| `smoothness` | `f32` | `0.0..=1.0` | `0.5` | Anti-aliasing ramp width across radial distance, depth, normal thresholds, and 4×4 `coverage` (`0.0` = hard binary). |
| `distance_fade` | `f32` | Finite `>= 0.0` (m) | `0.0` | World-space reference depth beyond which width scales by `clamp(distance_fade / myDepth, 0, 1)` (`0.0` disables). |
| `width_mask` | `Option<ImageId>` | Linear grayscale image (red channel in `0..=1`) | `None` | Per-UV multiplier on line width (sub-pixel widths gracefully fade via opacity). |
| `material_boundary` | `bool` | `true` / `false` | `false` | Draws crisp single-sided ink lines along boundaries between different materials even at equal depth and smooth normals (e.g., clothing seams, collars, hair-over-skin). |

**Detection & anti-aliasing algorithm**:
1. **Effective width**: Start at `effW = width`. Apply `effW *= clamp(distance_fade / myDepth, 0, 1)` if `distance_fade > 0 && myDepth > 0`, and `effW *= clamp(bilinearTex(mask, u, v).r, 0, 1)` if `width_mask` is set. Early-out if `effW <= 1e-4`.
2. **Sub-pixel thinning**: `widthAlpha = clamp(effW, 0, 1)`, `searchW = max(effW, 1.0)`, `maxD = searchW + smoothness`, scan integer neighborhood `dx, dy in -ceil(maxD)..=ceil(maxD)` with `dx^2 + dy^2 <= maxD^2` (skipping `sqrt` whenever `d2 <= searchW^2`, where `wRad = 1.0`).
3. **Sub-pixel silhouette coverage**: When `smoothness > 0` and `0 < coverage[pixel] < 1`, seed `edgeAlpha = clamp((1 - coverage[pixel]) * 2.0, 0, 1)`.
4. **Neighbor edge criteria** (each weighted by radial falloff `wRad = d2 <= searchW^2 ? 1 : (sm > 0 ? clamp((maxD - d) / sm, 0, 1) : 0)`):
   - **Silhouette**: `eSil = (neighbor_matId == 0) ? 1.0 : 0.0`
   - **Depth discontinuity**: `rel = (nDepth - myDepth) / max(myDepth, 1e-6)`; if `sm > 0`: `smoothstep(depthThresh, depthThresh + max(depthThresh * sm, 1e-4), rel)` else `rel > depthThresh`.
   - **Material boundary** (when `material_boundary` is `true` and `neighbor_matId != my_matId`): triggers `eMat = 1.0` when `rel > 0.005` (foreground side) or when coplanar (`|rel| <= 0.005`) and either `my_matId > neighbor_matId` or the neighbor material has no active outline—yielding a clean single-sided stroke with no double-thickness.
   - **Crease** (only when `neighbor_objId == my_objId` and `max(eDepth, eMat) < 1.0`): `ndot = dot(myN, nN)`, `minCos = cos(radians(crease_angle))`; if `sm > 0`: `smoothstep(minCos, minCos - 0.15 * sm, ndot)` else `ndot < minCos`.
   - Accumulate `edgeAlpha = max(edgeAlpha, max(eSil, max(eDepth, max(eMat, eCrease))) * wRad)` (early-exit loop once `edgeAlpha >= 1.0`).
5. **Composite**: `alpha = clamp(HybridSurface::outline * widthAlpha * edgeAlpha, 0, 1)`; `col = lerp(col, lineCol, alpha)`.

---

## 5. GPU Packing Layout & Shader Bindings

Host-side packing lives in `crates/verion-gpu/src/stylize.rs` (`pack_stylize`) and produces flat `u32`/`f32` tables consumed identically on Metal and Vulkan.

### 5.1 Material Header (`HEADER_WORDS = 20`)

Stored in `stylizeHeaders` with `20` `u32` words per material (`ho = (matId - 1) * 20`):

| Word | Type | Field | Notes |
|---:|---|---|---|
| `0` | `f32` bits | `hybrid.diffuse` | `0.0..=1.0` |
| `1` | `f32` bits | `hybrid.specular` | `0.0..=1.0` |
| `2` | `f32` bits | `hybrid.gi` | `0.0..=1.0`; triggers `needs_ambient` if `> 0.0` |
| `3` | `f32` bits | `hybrid.shadow` | `0.0..=1.0` |
| `4` | `f32` bits | `hybrid.outline` | Outline opacity (`0.0..=1.0`) |
| `5` | `f32` bits | `hybrid.reflection` | Indirect reflection removal (`0.0..=1.0`) |
| `6` | `u32` | `layer_offset` | First record index into `stylizeLayers` (in records, not words) |
| `7` | `u32` | `layer_count` | Number of per-pixel layer records for this material |
| `8` | `u32` | `outline_enabled` | `1` when `hybrid.outline > 0.0` and `OutlineStyle` exists, else `0` |
| `9..12` | `f32` bits | `outline.color` (RGB) | Populated when word `8 == 1` |
| `12` | `f32` bits | `outline.width` | Pixels (`1.0..=8.0`) |
| `13` | `f32` bits | `outline.depth_threshold` | Relative depth threshold |
| `14` | `f32` bits | `cos(radians(outline.crease_angle))` | Precomputed cosine threshold (`minCos`) |
| `15` | `f32` bits | `outline.smoothness` | AA ramp width (`0.0..=1.0`) |
| `16` | `f32` bits | `outline.distance_fade` | Reference fade distance (`>= 0.0`) |
| `17` | `u32` | `outline.width_mask` slot | 1-based index into `stylizeTexInfo` (`0` = none) |
| `18` | `u32` | `layer_flags` | Per-material demand bitmask (`0`: light slots, `1`: view/`normalView`, `2`: specular/reflection split, `3`: normals, `4`: albedo, `5`: any stylization active). When bit `5` is `0`, `stylize_core.slang` returns the physical sum immediately without reading G-Buffer or light-slot words. |
| `19` | `u32` | `outline.material_boundary` | `1` when material-boundary seam outlines are enabled, else `0` |

In addition, `stylizeParams[37]` carries `active_slot_mask(scene)` in bits `0..3` with validity bit `0x10` set, so `stylize_core.slang`, `upsample_stylize.slang`, and Aerion's `resolve_direct.slang` only read and write the light slots populated by the scene's active lights. `PackedStylize` also exposes `needs_outline` and `needs_uv_sdf_tangent` so backends skip `postprocess` and unused `uvSdf`/`tangent` G-Buffer writes when no material requires them.

### 5.2 Layer Records (`LAYER_WORDS = 16`)

Stored in `stylizeLayers` (`16` `u32` words per record). `HybridSurface` and `OutlineStyle` are hoisted into the material header and do not emit layer records.

| Opcode (`rec[0]`) | Variant | Packed Words (`rec[1..16]`) |
|---:|---|---|
| `0` (`LAYER_TOON_RAMP`) | `ToonRamp` | `1`: `feather`, `2`: `light_wrap`, `3`: `threshold_count` (`u32`), `4`: `data_offset` (`u32` into `stylizeData`) |
| `1` (`LAYER_SHADOW_PALETTE`) | `ShadowPalette` | `1..4`: `direct` (`hue_shift`, `saturation`, `value`), `4..7`: `indirect` (`hue_shift`, `saturation`, `value`) |
| `2` (`LAYER_RIM_LIGHT`) | `RimLight` | `1..4`: `color` RGB, `4`: `width`, `5`: `feather`, `6`: `follow_light`, `7`: `strength`, `8`: `depth_width`, `9`: `depth_threshold` |
| `3` (`LAYER_MATCAP`) | `MatCap` | `1`: 1-based `tex_slot` (`u32`), `2`: `strength`, `3`: `albedo` |
| `4` (`LAYER_STYLIZED_SPECULAR`) | `StylizedSpecular` | `1`: `shape` (`0`=`Band`, `1`=`Ellipse`, `2`=`Image`), `2`: `stretch` (`f32`) or `tex_slot` (`u32`), `3`: `angle`, `4`: `size`, `5`: `feather`, `6..9`: `color` RGB, `9`: `strength`, `10`: `has_ramp` (`0`/`1`), `11`: `ramp.feather`, `12`: `ramp.light_wrap`, `13`: `ramp.threshold_count`, `14`: `ramp.data_offset` |
| `5` (`LAYER_FACE_SHADOW`) | `FaceShadow` | `1`: 1-based `sdf_tex_slot` (`0` = vertex attribute), `2..5`: `forward` XYZ, `5..8`: `right` XYZ, `8..11`: `shadow_color` RGB, `11`: `feather`, `12`: `offset`, `13`: `strength`, `14`: `flip` (`0`/`1`) |
| `6` (`LAYER_HAIR_HIGHLIGHT`) | `HairHighlight` | `1`: 1-based `shift_tex_slot` (`0` = none), `2..5`: `color` RGB, `5`: `strength`, `6`: `size`, `7`: `feather`, `8`: `shift`, `9`: `shift_scale`, `10`: `angle`, `11..14`: `secondary_color` RGB, `14`: `secondary_strength`, `15`: `secondary_shift` |

**Auxiliary tables**:
- **`stylizeData` (`Vec<f32>`)**: Variable-length ramp payloads. Each ramp pushed at `data_offset` stores `count` threshold floats (`data[off .. off + count]`) immediately followed by `(count + 1) * 3` palette RGB floats (`data[off + count ..]`).
- **`stylizeTexInfo` (`Vec<u32>`)** & **`stylizeTexels` (`Vec<f32>`)**: Deduplicated textures referenced by `MatCap`, `HighlightShape::Image`, `OutlineStyle::width_mask`, `FaceShadow::sdf_texture`, and `HairHighlight::shift_texture`. Each 1-based `texSlot` stores 3 words at `(texSlot - 1) * 3`: `[rgb_pixel_offset, width, height]`, indexing flat level-0 RGB floats in `stylizeTexels`.

### 5.3 `stylize_ambient.slang` Reduction Pass

When `PackedStylize::needs_ambient` is `true` (at least one material has `HybridSurface::gi > 0.0`), the backend runs a zero-readback GPU reduction prior to `stylize.slang`:

1. **Buffer allocation & clear**: `ambientSums` holds `8 * max(material_count, 1) * 6` `u32` words (8 atomic contention banks × 6 floats per material: `sumInd.xyz`, `sumAlb.xyz`), zero-cleared via blit `fillBuffer`.
2. **Dispatch**: `[numthreads(64, 1, 1)]` with `ambient_groups = ceil(pixels / 64)` workgroups (`tid.x` processes a 64-pixel span `[tid.x * 64, min((tid.x + 1) * 64, pixels))`).
3. **Run-length coalescing & banked CAS atomics**: Adjacent pixels sharing the same `material_id` accumulate locally in registers before flushing to bank `tid.x & 7` using a compare-and-swap float addition loop (`InterlockedCompareExchange`).
4. **Consumption**: `stylize.slang` sums all 8 banks for `matId - 1` and divides `sumInd / sumAlb` per channel (when `sumAlb > 1e-6`).

### 5.4 Shader Buffer Bindings

| Binding | `stylize_ambient.slang` | `stylize.slang` |
|---:|---|---|
| `0` | `stylizeParams` (`uint[40]`) | `stylizeParams` (`uint[40]`) |
| `1` | `lighting` (`float[65 * px]`) | `lighting` (`float[65 * px]`) |
| `2` | `pixelStats` (`float[3 * px]`) | `pixelStats` (`float[3 * px]`) |
| `3` | `albedoDepth` (`float[4 * px]`) | `normals` (`float[3 * px]`) |
| `4` | `materialIds` (`uint[px]`) | `albedoDepth` (`float[4 * px]`) |
| `5` | `ambientSums` (`RW uint`) | `materialIds` (`uint[px]`) |
| `6` | — | `stylizeHeaders` (`uint[20 * mats]`) |
| `7` | — | `stylizeLayers` (`uint[16 * layers]`) |
| `8` | — | `stylizeData` (`float[]`) |
| `9` | — | `stylizeTexInfo` (`uint[3 * texs]`) |
| `10` | — | `stylizeTexels` (`float[]`) |
| `11` | — | `ambientSums` (`uint[]`) |
| `12` | — | `outColor` (`RW float[3 * px]`) |
| `13` | — | `objectIds` (`uint[px]`) |
| `14` | — | `instances` (`uint[16 * insts]`) |
| `15` | — | `uvSdf` (`float[3 * px]`) |
| `16` | — | `tangents` (`float[3 * px]`) |

---

## 6. glTF `VERION_materials_stylization` Extension Quick Reference

Full specification: [gltf-stylization-extension.md](../specifications/gltf-stylization-extension.md) | JSON Schema: [VERION_materials_stylization.schema.json](../specifications/schemas/VERION_materials_stylization.schema.json) | Importer: `crates/verion-render-io/src/stylization_ext.rs`.

### 6.1 Conventions & Validation

- **Placement**: Inside each glTF material's `extensions.VERION_materials_stylization`. Declare `"VERION_materials_stylization"` in root `extensionsUsed`, **never** in `extensionsRequired`, so non-Verion viewers fall back to standard glTF PBR.
- **Color space**: All RGB arrays in JSON are authored in **linear Rec.709** and automatically converted into `Scene::working_space()` on import.
- **Texture color space**: `matcap.texture` and `stylizedSpecular.texture` are decoded as **sRGB** into working space; `outlineStyle.widthMask`, `faceShadow.sdfTexture`, and `hairHighlight.shiftTexture` are loaded as **linear data** (no gamma or primary conversion).
- **Vertex attribute**: When `faceShadow.sdfTexture` is omitted, the mesh attribute `_VERION_FACE_SDF` (exported from Blender's `verion_face_sdf` attribute) supplies per-vertex SDF values.
- **Error handling**: Out-of-range values, invalid texture indices, unsorted thresholds, or mismatched palette lengths return a hard import error. Unknown properties emit non-fatal warnings and are ignored.

### 6.2 JSON-to-IR Key Mapping

| glTF Extension Object | Rust `StylizationLayer` Variant | Notable JSON Key Names (`camelCase`) |
|---|---|---|
| `hybridSurface` | `HybridSurface` | `diffuse`, `specular`, `gi`, `shadow`, `outline`, `reflection` |
| `toonRamp` | `ToonRamp` | `thresholds`, `feather`, `palette`, `lightWrap` |
| `shadowPalette` | `ShadowPalette` | `direct` / `indirect` → `{ hueShift, saturation, value }` |
| `rimLight` | `RimLight` | `color`, `width`, `feather`, `followLight`, `strength` |
| `stylizedSpecular` | `StylizedSpecular` | `shape` (`"band"` \| `"ellipse"` \| `"texture"`), `stretch`, `angle`, `texture`, `size`, `feather`, `color`, `strength`, `ramp` |
| `outlineStyle` | `OutlineStyle` | `color`, `width`, `depthThreshold`, `creaseAngle`, `smoothness`, `distanceFade`, `widthMask` |
| `matcap` | `MatCap` | `texture` (`{ "index": N }`, required), `strength`, `albedo` |
| `faceShadow` | `FaceShadow` | `sdfTexture`, `forward`, `right`, `shadowColor`, `feather`, `offset`, `strength`, `flip` |
| `hairHighlight` | `HairHighlight` | `color`, `strength`, `size`, `feather`, `shift`, `shiftTexture`, `shiftScale`, `angle`, `secondaryColor`, `secondaryStrength`, `secondaryShift` |

### 6.3 Complete Valid JSON Example

```json
{
  "asset": { "version": "2.0" },
  "extensionsUsed": ["VERION_materials_stylization"],
  "materials": [
    {
      "name": "AnimeCharacter_Face",
      "pbrMetallicRoughness": {
        "baseColorFactor": [0.95, 0.78, 0.72, 1.0],
        "metallicFactor": 0.0,
        "roughnessFactor": 0.6
      },
      "extensions": {
        "VERION_materials_stylization": {
          "hybridSurface": {
            "diffuse": 1.0,
            "specular": 1.0,
            "gi": 0.65,
            "shadow": 0.8,
            "outline": 1.0,
            "reflection": 0.0
          },
          "faceShadow": {
            "sdfTexture": { "index": 0 },
            "forward": [0.0, 0.0, 1.0],
            "right": [1.0, 0.0, 0.0],
            "shadowColor": [0.55, 0.42, 0.48],
            "feather": 0.06,
            "offset": 0.0,
            "strength": 1.0,
            "flip": false
          },
          "shadowPalette": {
            "direct": { "hueShift": -12.0, "saturation": 1.15, "value": 0.85 },
            "indirect": { "hueShift": -18.0, "saturation": 1.2, "value": 0.9 }
          },
          "rimLight": {
            "color": [1.0, 0.96, 0.9],
            "width": 0.22,
            "feather": 0.05,
            "followLight": 1.0,
            "strength": 0.7
          },
          "outlineStyle": {
            "color": [0.08, 0.04, 0.05],
            "width": 2.0,
            "depthThreshold": 0.05,
            "creaseAngle": 50.0,
            "smoothness": 0.5,
            "distanceFade": 6.0,
            "widthMask": { "index": 1 }
          }
        }
      }
    },
    {
      "name": "AnimeCharacter_Hair",
      "pbrMetallicRoughness": {
        "baseColorFactor": [0.18, 0.22, 0.42, 1.0],
        "metallicFactor": 0.0,
        "roughnessFactor": 0.35
      },
      "extensions": {
        "VERION_materials_stylization": {
          "hybridSurface": {
            "diffuse": 1.0,
            "specular": 1.0,
            "gi": 0.5,
            "shadow": 0.5,
            "outline": 1.0,
            "reflection": 0.25
          },
          "toonRamp": {
            "thresholds": [0.3, 0.72],
            "feather": 0.04,
            "palette": [
              [0.32, 0.3, 0.48],
              [0.72, 0.74, 0.85],
              [1.0, 1.0, 1.0]
            ],
            "lightWrap": 0.08
          },
          "hairHighlight": {
            "color": [0.95, 0.97, 1.0],
            "strength": 1.2,
            "size": 0.05,
            "feather": 0.02,
            "shift": 0.0,
            "shiftTexture": { "index": 2 },
            "shiftScale": 0.25,
            "angle": 0.0,
            "secondaryColor": [0.65, 0.72, 0.95],
            "secondaryStrength": 0.45,
            "secondaryShift": 0.18
          },
          "stylizedSpecular": {
            "shape": "ellipse",
            "stretch": 2.5,
            "angle": 15.0,
            "size": 0.04,
            "feather": 0.015,
            "color": [1.0, 1.0, 1.0],
            "strength": 0.3,
            "ramp": {
              "thresholds": [0.35, 0.75],
              "feather": 0.05,
              "palette": [
                [0.0, 0.0, 0.0],
                [0.45, 0.5, 0.7],
                [1.0, 1.0, 1.0]
              ],
              "lightWrap": 0.0
            }
          }
        }
      }
    }
  ]
}
```
