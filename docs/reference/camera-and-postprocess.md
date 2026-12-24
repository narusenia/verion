# Camera, Optics, Post-Processing & Color Management Reference

This manual documents Verion's thin-lens camera model, physical and real-time optical Depth of Field, physical and screen-space Motion Blur, the unified GPU/CPU Post-Processing pipeline, the `stylizeParams` uniform layout, linear color management, and multi-layer OpenEXR output.

---

## 1. Thin-Lens Camera Model

### 1.1 `verion_scene::Camera`

Defined in `crates/verion-scene/src/scene.rs`. Right-handed coordinate system with `+Y` up and camera forward along `-Z`.

| Field | Type | Units / Convention | Default | Description |
|---|---|---|---|---|
| `transform` | `Transform` (`[[f32; 4]; 3]`) | Row-major 3×4 affine matrix | `IDENTITY` | Camera-to-world transform. Columns 0, 1, 2 are right (`+X`), up (`+Y`), and backward (`+Z`); column 3 is camera world origin. |
| `vertical_fov` | `f32` | Radians | `0.8` ($\approx 45.84^\circ$) | Full vertical field of view (perspective mode). Shaders consume $\tan(\text{vertical\_fov} / 2)$. |
| `orthographic` | `bool` | Flag | `false` | Enables native orthographic projection (parallel rays across `ortho_scale`) across Verion PT, G-Buffer, and Aerion. |
| `ortho_scale` | `f32` | Scene meters (`> 0`) | `2.0` | Full vertical world height of the orthographic frustum. |
| `clip_near` | `f32` | Scene meters (`>= 0`) | `0.0` | Camera ray `TMin` / near clip distance. |
| `clip_far` | `f32` | Scene meters (`> clip_near`) | `1e30` | Camera ray `TMax` / far clip distance. |
| `focus_distance` | `f32` | Scene meters (`> 0`) | `1.0` | Distance from camera origin to the focal plane along `-Z`. |
| `aperture_radius` | `f32` | Scene meters (`>= 0`) | `0.0` | Thin-lens entrance pupil radius. `0.0` produces a sharp pinhole camera. |
| `aperture_blades` | `u32` | Blade count (`0` or `>= 3`) | `0` | Polygonal diaphragm blade count (`0` = circular disk; `>= 3` = exact area-uniform regular N-gon bokeh). |
| `aperture_rotation` | `f32` | Radians | `0.0` | Rotation angle of the polygonal aperture diaphragm. |
| `shift` | `[f32; 2]` | Half-image extents (`+x` right, `+y` up) | `[0.0, 0.0]` | Off-axis lens shift. NDC `(x, y)` traces through `(x + shift[0], y + shift[1])`. Blender's Shift X/Y (fraction of longer side) equals `2 * shift`. |
| `pixel_aspect` | `f32` | Ratio (`> 0`) | `1.0` | Non-square pixel aspect ratio (`pixel_width / pixel_height`) applied consistently across Verion PT, G-Buffer, and Aerion. |

#### Clipping Planes & True Render Region

`verion_scene::Camera::clip_near` and `clip_far` drive primary-ray `[TMin, TMax]` in Verion PT / G-Buffer and projection clip planes in Aerion (`aerion_core::CameraMatrices::from_camera_jittered`). True GPU Render Region (`Settings::region = Some([x0, y0, x1, y1])`) crops dispatch, accumulation, and readback to `[x0..x1, y0..y1]` while preserving full-frame projection via `params[106..110]` (`regionX`, `regionY`, `fullW`, `fullH`).

### 1.2 GPU Camera Packing (`verion_gpu::pack::View`)

- **Path tracer (`params` buffer, `PARAM_WORDS = 112` in `pt_core.slang`)**: `0`=`width`, `1`=`height`, `2`=`tan(fov/2)` (or `ortho_scale / 2`), `3`=`aperture_radius`, `4`=`focus_distance`, `8..19`=`camera_to_world`, `27`=`pixel_cone_angle`, `39..40`=`shift.xy`, `86..97`=`prev_camera_to_world`, `98`=`shutter_fraction`, `100`=`camFlags` (bit 0 = orthographic), `101`=`clipNear`, `102`=`clipFar`, `103`=`apertureBlades`, `104`=`apertureRotation`, `105`=`pixelAspect`, `106..109`=`regionX, regionY, fullW, fullH`, `110`=`envLightGroup`.
- **G-Buffer (`gbuffer_camera_record_region`, 43 floats in `gbuffer.slang`)**: carries full camera basis, orthographic flag, clip near/far, pixel aspect, render region `[regionX, regionY, fullW, fullH]`, and previous-frame projection for exact motion vectors.
- **2-Keyframe Rigid + Camera Motion Blur (`verion_render::motion`)**: `Session::step` detects moving rigid instances between `prev_frame` and the current frame and automatically stratifies samples across SLERP TRS-interpolated TLAS sub-steps (zero BLAS rebuild) while keeping GPU per-ray camera blur active inside each slice.
- **3D LUT & OCIO View Transforms (`verion_stylization::lut`)**: Pure-Rust `.cube` (1D/3D) parser with exact Sakamoto tetrahedral interpolation, optional ACEScct log2 shaper, and `.ocio` v1/v2 config discovery (`OcioConfig`). Applied after color grading in non-physical modes; strictly rejected in Reference mode.

---

## 2. Depth of Field (DoF)

### 2.1 Verion Path Tracer — Physical Thin-Lens Aperture Sampling

In `shaders/include/pt_core.slang` (`startPath`), every primary camera ray samples a physical thin-lens aperture:

1. Compute jittered image-plane coordinates for pixel `(px, py)`:
   $$u = \left(\frac{2(\text{px} + \xi_0)}{w} - 1 + \text{shift}_x\right)\cdot \text{aspect} \cdot \tan\!\frac{\text{fov}_y}{2}, \qquad v = \left(1 - \frac{2(\text{py} + \xi_1)}{h} + \text{shift}_y\right)\cdot \tan\!\frac{\text{fov}_y}{2}$$
2. Intersect the chief ray with the focal plane at $z = -\text{focus\_distance}$:
   $$\mathbf{P}_{\text{focal}} = (u,\, v,\, -1)\cdot \text{focus\_distance}$$
3. Sample a point uniformly on the circular aperture disk of radius $R = \text{aperture\_radius}$ via area-preserving polar mapping:
   $$r = R\sqrt{\xi_2}, \qquad \phi = 2\pi\,\xi_3, \qquad \mathbf{P}_{\text{lens}} = (r\cos\phi,\, r\sin\phi,\, 0)$$
4. Form the camera-space ray direction $\mathbf{d}_c = \operatorname{normalize}(\mathbf{P}_{\text{focal}} - \mathbf{P}_{\text{lens}})$ and transform $(\mathbf{P}_{\text{lens}}, \mathbf{d}_c)$ into world space using the camera-to-world matrix (or shutter-interpolated basis when camera Motion Blur is active).

#### Automatic ReSTIR Fallback

ReSTIR DI/GI reuse assumes a deterministic primary hit per pixel. When `aperture_radius > 0.0` (`pf(3) != 0.0`):
- `pt_core.slang` evaluates `suits = false`, disabling both ReSTIR DI and ReSTIR GI and clearing the pixel's reservoir so unbiased path tracing handles aperture integration cleanly.
- `RayTracingBackend::reproject_restir` immediately returns `Ok(())` without copying cross-frame reservoirs.

### 2.2 Aerion / GPU PostProcess — Optical Bokeh DoF

Because Aerion rasterizes a pinhole Visibility Buffer, Depth of Field is synthesized in `shaders/postprocess.slang` (`evalBokehDof`) using the exact Circle-of-Confusion (CoC) geometry of Verion's thin-lens model.

#### Circle-of-Confusion Scale

Host helper `verion_gpu::stylize::dof_coc_scale(scene, height)` writes `stylizeParams[33]`:
$$\text{cocScale} = \begin{cases} 0 & \text{if } \text{aperture\_radius} \le 0 \\ \dfrac{\text{aperture\_radius} \cdot \text{height}}{2\cdot \max(\tan(\text{vertical\_fov}/2),\, 10^{-5})} & \text{otherwise} \end{cases}$$

Per-pixel CoC radius in pixels (`cocPixels`, clamped to `[0.0, 32.0]`):
$$d = \begin{cases} \text{depth} & \text{if } \text{depth} > 10^{-5} \\ 10^6 & \text{otherwise (sky / miss)} \end{cases}, \qquad \text{CoC}(d) = \operatorname{clamp}\!\left(\text{cocScale}\cdot \frac{|d - f|}{\max(d \cdot f,\, 10^{-5})},\; 0,\; 32.0\right)$$
where $f = \max(\text{focus\_distance}, 10^{-3})$ (`stylizeParams[34]`).

#### Adaptive Vogel Disk Bokeh Kernel

1. **Foreground bleed probe**: `fgProbe = min(cocScale * 0.12, 18.0)`, `radius = max(c0, fgProbe)`. Pixels with `radius < 0.35` return immediately without gathering.
2. **In-focus FXAA integration**: When FXAA is enabled (`(postFlags & 2) != 0`) and the pixel is in focus (`c0 < 0.65`), `centerCol` is evaluated via `evalFxaa` before Bokeh gathering; out-of-focus pixels read raw `inColor`.
3. **Adaptive tap count**:
   - `radius <= 4.0 px` → **24 taps**
   - `4.0 < radius <= 10.0 px` → **48 taps**
   - `radius > 10.0 px` → **64 taps**
4. **IGN-jittered Vogel disk**: Each pixel rotates the spiral by `ang0 = ign(tid, 0) * 2*PI` (Jimenez 2014 Interleaved Gradient Noise) and applies per-tap golden-ratio radial jitter `rJit = frac(ign(tid + (17, 31), 0) + s * 0.61803399)`:
   $$r_{\text{norm}} = \sqrt{\frac{s + 0.25 + 0.5\,r_{\text{jit}}}{\text{taps}}}, \qquad \theta_s = \text{ang}_0 + s \cdot 2.39996323$$
   Tap colors are fetched via **bilinear interpolation** (`sampleColor`) at fractional coordinates `(sx, sy)` to prevent spiral dot aliasing and stair-stepping on bright HDR emitters.
5. **Center down-weighting**: `centerW = 1.0 / max(1.0, c0 * 0.35)` prevents sharp unblurred silhouettes from ghosting inside large bokeh disks.
6. **Foreground bleed protection**:
   - A sample is classified as foreground if `sZ < myZ * 0.98`.
   - `effCoc = isFg ? cS : min(c0, cS * 1.25 + 0.5)` — out-of-focus foreground bleeds smoothly across sharper backgrounds, while sharp foreground objects never leak into blurry backgrounds. Taps with `effCoc <= 0.25` are skipped.
7. **Apodized aperture edge roll-off & highlight preservation**:
   $$\text{edgeSoft} = \max(1.25,\; \text{effCoc} \cdot 0.28), \qquad w_t = \operatorname{smoothstep}(\text{dist} - 0.5,\; \text{dist} + \text{edgeSoft},\; \text{effCoc})$$
   $$w_{\text{bokeh}} = w_t \cdot \left(1.0 + \min(\operatorname{lum}(\mathbf{c}_s),\, 4.0) \cdot 0.06\right)$$

---

## 3. Motion Blur

### 3.1 Temporal Scene Model (`verion_scene`)

Motion tracking is driven by `FrameTime`, `PrevFrame`, and `Scene::advance_frame` (`crates/verion-scene/src/scene.rs`):

| Type / Method | Definition / Behavior |
|---|---|
| `FrameTime` | `{ frame: u32, time: f32, shutter_open: f32, shutter_close: f32 }`. Defaults to all `0` (instantaneous snapshot). `has_shutter()` returns `shutter_close > shutter_open`. |
| `PrevFrame` | `{ frame_time: FrameTime, camera: Camera, instance_transforms: Vec<Transform> }`. Returned by `Scene::prev_frame()`. |
| `Scene::advance_frame(next)` | Snapshots current `frame_time`, `camera`, and all `instances` transforms into `prev_frame`, then updates `frame_time = next`. Call **before** applying frame $N$'s animation edits. |
| `Scene::reset_temporal_history()` | Clears `prev_frame = None` (use on camera cuts or non-contiguous timeline seeks). |
| `Changes::temporal_reprojectable()` | `true` only when changes consist exclusively of camera motion, rigid instance transform updates, or vertex deformation (`!geometry && !instance_materials && materials.is_empty() && !lights`). |

#### Shutter Fraction

`verion_gpu::pack::shutter_fraction(scene)` maps the physical shutter interval onto `[0.0, 1.0]` relative to the frame delta:

$$\text{shutter\_fraction} = \operatorname{clamp}\!\left(\frac{\text{shutter\_close} - \text{shutter\_open}}{|\text{cur\_time} - \text{prev\_time}|},\; 0.0,\; 1.0\right)$$

Returns `0.0` when `!frame_time.has_shutter()`, `prev_frame()` is `None`, or `|cur_time - prev_time| <= 1e-6`.

### 3.2 Verion Path Tracer — Physical Camera & Geometry Motion Blur

#### Per-Ray Continuous Camera Motion Blur

When `shutter_fraction > 0` and `prev_view` is available, `pack::apply_camera_motion` writes the previous camera-to-world 3×4 matrix into `params[86..98]` and `shutter_fraction` into `params[98]`. In `shaders/include/pt_core.slang`, each primary ray draws a continuous shutter time $s_t = \xi \cdot \text{shutter\_fraction}$ and linearly interpolates camera basis vectors $(\mathbf{c}_x, \mathbf{c}_y, \mathbf{c}_z)$ and origin $\mathbf{c}_p$ between the current (`0`) and previous (`1`) camera transforms, followed by Gram-Schmidt re-orthonormalization:

$$\mathbf{c}_z = \operatorname{normalize}(\mathbf{c}_z), \qquad \mathbf{c}_x = \operatorname{normalize}(\mathbf{c}_y \times \mathbf{c}_z), \qquad \mathbf{c}_y = \mathbf{c}_z \times \mathbf{c}_x$$

#### Rigid, Deforming Geometry & Moving-Light Motion Blur (ADR-0024)

Verion supports full physical geometry and light motion blur via two documented mechanisms:

1. **Production portable path — Stratified Time-Sliced Accumulation (`--shutter-steps`)**:
   - Because Slang 2026.21 `RayQuery::TraceRayInline` does not yet accept a ray timestamp and Vulkan lacks a vendor-neutral compute `RayQuery` motion-AS extension, animated sequences (`verion-render-cli --shutter S --shutter-steps N`, default `N = 8`) divide the shutter window into $N$ stratified timestamps, incrementally update deformed BLASes / rigid TLAS / moving lights via `renderer.update`, and accumulate samples into a single frame.
   - Works identically across Metal and Vulkan in Reference Mode with virtually zero extra VRAM.
2. **Metal native 2-keyframe Motion BLAS / TLAS (validated hardware spike)**:
   - Verified on Apple Silicon in `crates/verion-gpu-metal/tests/motion_blur_spike.rs` using `MTLAccelerationStructureMotionTriangleGeometryDescriptor` (2-keyframe deforming vertices), `MTLAccelerationStructureMotionInstanceDescriptor` (2-keyframe rigid transforms), `MTLMotionBorderMode::Clamp`, and MSL `intersector<triangle_data, instancing, world_space_data, primitive_motion, instance_motion>` for continuous $t \in [0, 1]$ intersection.
   - Per ADR-0024, held out of the main production Slang `RayQuery` path until portable timed ray queries land in Slang/Vulkan.

#### Automatic ReSTIR & Temporal Fallback

- `pack::apply_camera_motion` forces `params[36] = 0`, automatically falling back from ReSTIR DI/GI to unbiased path tracing whenever `shutter_fraction > 0`.
- `reproject_restir` is a no-op when `shutter_fraction > 0`.
- `verion-render-cli` disables `TemporalAccumulator` whenever `--shutter > 0`.

### 3.3 Aerion — Screen-Space Motion Blur (`motionBuf`, Binding 12)

When `motion_blur_on = shutter_frac > 0.0 && rscene.prev_view().is_some()`, Aerion passes `mbScale = shutter_frac` in `stylizeParams[36]` and binds the native-resolution velocity buffer (`prev_px - cur_px`, 2 floats/px) at binding `12` (`motionBuf`) of `shaders/postprocess.slang` (`evalMotionBlur`):

1. **Foreground velocity dilation**: If the center pixel's scaled speed `length(ownVel) < 2.0 px`, an 8-tap sparse search at offsets `(±8, 0), (0, ±8), (-16, -8), (16, 8), (-8, 16), (8, -16)` inspects nearer neighbors (`nZ < myZ * 0.98`) and adopts the maximum foreground velocity so moving foreground silhouettes feather smoothly over static backgrounds without a full-screen tile pass.
2. **Threshold & clamp**: Early-out if `speed < 0.35 px`; velocity magnitude is capped at `48.0 px`.
3. **16-tap depth-aware centered bidirectional blur**:
   - Jitter `j = ign(tid, 1) - 0.5`; tap parameter $t = (s + 0.5 + j) / 16 - 0.5 \in [-0.5, 0.5]$; center pixel starts with weight `0.5`.
   - Smooth shutter open/close envelope prevents 1-pixel step cliffs on bright HDR emitters:
     $$w_{\text{shutter}} = \operatorname{smoothstep}(0.54,\; 0.16,\; |t|)$$
   - Depth-aware weight $w_t$ using `sameDepth = abs(sZ - myZ) <= max(myZ * 0.06, 0.05)` and `distPx = abs(t) * speed`:
     - **Same depth**: $w_t = w_{\text{shutter}}$
     - **Nearer foreground (`sZ < myZ * 0.98`)**: $w_t = w_{\text{shutter}} \cdot \operatorname{smoothstep}(0.25, 1.5, \text{sSpeed}) \cdot \operatorname{smoothstep}(\text{distPx} - 1, \text{distPx} + 1, 0.55\cdot\text{sSpeed} + 1)$ (static foreground never leaks)
     - **Farther background**: $w_t = w_{\text{shutter}} \cdot \operatorname{smoothstep}(0.25, 1.5, \text{ownSpeed}) \cdot 0.85$ (peeks through only when the center pixel itself moves)
4. **Decoupled native-resolution G-Buffer path**:
   - When internal upscaling is active (`low_w != w || low_h != h`) and `motion_blur_on` is `true`, Aerion's `p_gbuf` pass executes `resolve_direct` with `skip_lighting = true` instead of the lighter `resolve_gbuffer` kernel so full-resolution `native_gbuf.motion` is populated accurately for post-process Motion Blur while keeping `resolve_gbuffer` lean when Motion Blur is off.
   - SVGF temporal history blending is disabled for moving frames (`has_history = temporal_on && self.has_history && (!motion_blur_on || static_frame)`).

---

## 4. Post-Processing Pipeline (`shaders/postprocess.slang`)

All post-processing operates in scene-linear HDR working space prior to display tone mapping. The CPU mirror (`verion_stylization::post_effects`, `outline`, `color_grade`, `vignette_and_grain`) executes the same mathematical stages (minus Aerion-only Bokeh DoF, FXAA, and Screen-Space Motion Blur).

```mermaid
flowchart LR
    IN["inColor (Stylized or Raw HDR)"] --> OPT{"Optical / AA Stage"}
    OPT -->|"dofScale > 0"| DOF["Bokeh DoF (+ in-focus FXAA, + 65% CA)"]
    OPT -->|"dofScale == 0 & ca > 0"| CA["Chromatic Aberration"]
    OPT -->|"else if postFlags & 2"| FXAA["FXAA 3.11 (Perceptual HDR Luma)"]
    OPT -->|"else"| RAW["Pass-through"]
    DOF --> MB["Screen-Space Motion Blur (mbScale > 0)"]
    CA --> MB
    FXAA --> MB
    RAW --> MB
    MB --> SHP["Contrast-Adaptive Sharpen (sharpen > 0)"]
    SHP --> BLM["Soft-Knee HDR Bloom (bloomIntensity > 0)"]
    BLM --> OUTL["Screen-Space Outlines (postFlags & 1)"]
    OUTL --> GRD["Color Grade (Exposure, WB, Contrast, Sat)"]
    GRD --> VIG["Optical Vignette (vig > 0)"]
    VIG --> GRN["Mid-Tone Film Grain (grain > 0)"]
    GRN --> OUT["outBeauty (Linear HDR RGB)"]
```

### 4.1 Stage-by-Stage Formulas

1. **Optical / Anti-Aliasing Stage** (mutually exclusive primary fetch):
   - **Bokeh DoF** (`dofScale > 0`): `evalBokehDof` (Section 2.2). If `ca > 0`, shifts R by `+(nx, ny) * ca` and B by `-(nx, ny) * ca` (from `inColor`) and blends 65% (`lerp(col.x, cr, 0.65)`, `lerp(col.z, cb, 0.65)`).
   - **Chromatic Aberration** (`dofScale == 0 && ca > 0`): Bilinear radial channel shift from NDC `nx, ny in [-1, 1]`: R sampled at `+(nx, ny) * ca`, G untouched, B sampled at `-(nx, ny) * ca`.
   - **FXAA 3.11** (`(postFlags & 2) != 0` when DoF and CA are off, or on in-focus pixels inside DoF): Operates in perceptual tone-mapped luma $L_{\text{fxaa}} = \sqrt{L / (1 + L)}$ so HDR highlights do not over-blur while silhouette edges remain smooth. Local contrast threshold `max(0.0312, lMax * 0.125)`, up to 6 edge-search steps (`stepMul = 1` for `i < 3`, `2` for `i >= 3`), sub-pixel blending cap `0.65`.
2. **Screen-Space Motion Blur** (`mbScale > 0`): 16-tap depth-aware bidirectional blur (Section 3.3).
3. **Contrast-Adaptive Sharpen** (`sharpen > 0`): Samples the 4-connected cardinal neighbors `(cL, cR, cU, cD)` and center `c0` from `inColor`, computes `avg = 0.25 * (cL + cR + cU + cD)`, boosts `sharp = col + (col - avg) * (sharpen * 1.5)`, and clamps anti-ringing bounds to `[lo * 0.85, hi * 1.15]` (floored at `0.0`).
4. **Soft-Knee HDR Bloom** (`bloomIntensity > 0`): Exact 2-pass separable Gaussian blur over `[-ceil(radius), +ceil(radius)]` with `radius = clamp(bloom_radius, 0.5, 16.0)` and $\sigma = \max(0.5\,\text{radius}, 0.5)$ ($O(R)$ instead of $O(R^2)$, mathematically identical to the 2D Gaussian including border normalization). On GPU, `shaders/bloom_h.slang` extracts the soft-knee bright pass and runs the horizontal 1D Gaussian into a lazily allocated scratch buffer (`bloomH`, binding `13`), and `shaders/postprocess.slang` completes the vertical 1D reduction (mirrored on CPU in `verion_stylization::post_effects`). Bright-pass extraction uses a quadratic soft knee (`knee = max(threshold * 0.5, 1e-4)`):
   $$\text{soft} = \frac{\operatorname{clamp}(L - T + K,\, 0,\, 2K)^2}{4K}, \qquad \mathbf{b}(\mathbf{c}) = \mathbf{c} \cdot \max\!\left(\frac{\max(\text{soft},\; L - T)}{\max(L,\, 10^{-5})},\; 0\right)$$
   Added to `col` scaled by `bloomIntensity / wsum`.
5. **Screen-Space Outlines** (`(postFlags & 1) != 0`): Composites `OutlineStyle` lines from G-Buffer AOVs (see [stylization.md](stylization.md#48-outlinestyle-req-sty-009)).
6. **Color Grade** (`stylizeParams[23] != 0`):
   - Exposure & white balance: $\mathbf{c} = \text{col} \cdot 2^{\text{exposure}} \cdot \text{white\_balance}$
   - Mid-gray pivot contrast (when $|\text{contrast} - 1| > 10^{-5}$): $\mathbf{c} = 0.18 \cdot \max(\mathbf{c} / 0.18,\, \mathbf{0})^{\text{contrast}}$
   - Luminance-preserving saturation: $\text{col} = \max(\operatorname{lum}(\mathbf{c}) + (\mathbf{c} - \operatorname{lum}(\mathbf{c})) \cdot \text{saturation},\; \mathbf{0})$
7. **Optical Vignette** (`vignette_intensity > 0`):
   Using NDC distance $d = \sqrt{n_x^2 + n_y^2}$ (corners at $\sqrt{2}$), `smooth = clamp(vignette_smoothness, 0.05, 1.0)`:
   $$e_0 = \max(1.15 - \text{smooth},\; 0), \qquad e_1 = e_0 + \max(\text{smooth},\; 0.1)\cdot 0.9$$
   $$\text{col} \mathrel{*}= \max\bigl(1.0 - \text{vig} \cdot \operatorname{smoothstep}(e_0, e_1, d),\; 0\bigr)$$
8. **Film Grain** (`grain_intensity > 0`):
   Uses temporal frame seed `fSeed = postFlags >> 8`, PCG-style hash `grainNoise(pixel + fSeed * 16645251)` in `[-1, 1]`, and a photographic mid-tone response curve:
   $$\text{mid} = \frac{4L}{(1 + L)^2}, \qquad \text{col} = \max\bigl(\text{col} + n \cdot \text{grain} \cdot (0.25 + 0.75\,\text{mid}),\; \mathbf{0}\bigr)$$

### 4.2 `PostGrade` / `ColorGrade` Parameter Reference

Mirrored identically in `verion_gpu::PostGrade` (`crates/verion-gpu/src/stylize.rs`) and `verion_stylization::ColorGrade` (`crates/verion-stylization/src/postprocess.rs`):

| Field | Type | Valid Range | Default | Description |
|---|---|---:|---:|---|
| `exposure` | `f32` | Any finite value (stops) | `0.0` | Linear gain multiplier $2^{\text{exposure}}$. |
| `saturation` | `f32` | `>= 0.0` (finite) | `1.0` | Color saturation multiplier (`0.0` = grayscale). |
| `white_balance` | `[f32; 3]` | Each `>= 0.0` (finite) | `[1.0, 1.0, 1.0]` | Per-channel RGB white balance multiplier. |
| `bloom_intensity` | `f32` | `>= 0.0` (finite) | `0.0` | Additive HDR bloom strength (`0.0` disables). |
| `bloom_threshold` | `f32` | `>= 0.0` (finite) | `1.0` | Soft-knee luminance threshold. |
| `bloom_radius` | `f32` | `0.5..=16.0` (px) | `4.0` | Gaussian kernel radius in pixels. |
| `chromatic_aberration` | `f32` | `>= 0.0` (px) | `0.0` | Radial R/B channel shift in pixels at screen corners. |
| `contrast` | `f32` | `0.1..=4.0` | `1.0` | Power-curve contrast pivoted around `0.18` mid-gray. |
| `vignette_intensity` | `f32` | `0.0..=1.0` | `0.0` | Optical corner darkening strength (`0.0` disables). |
| `vignette_smoothness` | `f32` | `0.05..=1.0` | `0.5` | Vignette edge softness. |
| `grain_intensity` | `f32` | `0.0..=0.5` | `0.0` | Mid-tone weighted photographic film grain amplitude. |
| `sharpen` | `f32` | `0.0..=1.0` | `0.0` | Contrast-adaptive unsharp mask strength. |

### 4.3 `shaders/postprocess.slang` Buffer Bindings

| Binding | Buffer | Element Stride | Purpose |
|---:|---|---:|---|
| `0` | `stylizeParams` | `40` `u32` | Parameter block (Section 5) |
| `1` | `inColor` | `3` `f32`/px | Input linear HDR beauty (from `stylize` or raw Aerion beauty) |
| `2` | `normals` | `3` `f32`/px | World-space unit normals (creases) |
| `3` | `albedoDepth` | `4` `f32`/px | Depth at `+3` (DoF, Motion Blur, depth outlines) |
| `4` | `objectIds` | `1` `u32`/px | Instance ID + 1 (same-object crease check) |
| `5` | `materialIds` | `1` `u32`/px | Material ID + 1 (outline lookup & silhouette check) |
| `6` | `stylizeHeaders` | `20` `u32`/mat | Per-material outline parameters (`words 4, 8..18`) |
| `7` | `outBeauty` | `3` `f32`/px | Output linear HDR beauty (`RWStructuredBuffer`) |
| `8` | `uvSdf` | `3` `f32`/px | Primary UVs at `+0..2` (outline `width_mask` lookup) |
| `9` | `coverage` | `1` `f32`/px | 4×4 sub-pixel silhouette coverage (outline AA) |
| `10` | `stylizeTexInfo` | `3` `u32`/tex | Outline mask texture descriptors |
| `11` | `stylizeTexels` | `3` `f32`/texel | Outline mask texture texels |
| `12` | `motionBuf` | `2` `f32`/px | Screen-space motion vectors `(prev_px - cur_px)` |
| `13` | `bloomH` | `3` `f32`/px | Horizontal 1D Gaussian bright-pass output from `shaders/bloom_h.slang` (when `bloomIntensity > 0`) |

---

## 5. `stylizeParams` 40-Word Buffer Layout & `postFlags` Bitmask

Built by `verion_gpu::stylize::stylize_params` (`STYLIZE_PARAM_WORDS = 40`, 160 bytes) and shared across `stylize_ambient.slang`, `stylize.slang`, and `postprocess.slang`.

| Index | Encoding | Field / Value | Consumers |
|---:|---|---|---|
| `0` | `u32` | `width` | All |
| `1` | `u32` | `height` | All |
| `2` | `u32` | `samples.max(1)` (fixed sample count; `1` in Aerion) | `stylize_ambient`, `stylize` |
| `3` | `u32` | `adaptive` (`1` = read `pixelStats`, `0` = fixed `samples`) | `stylize_ambient`, `stylize` |
| `4` | `f32` bits | `tan(camera.vertical_fov * 0.5)` | `stylize` |
| `5` | `f32` bits | `camera.shift[0]` (horizontal lens shift) | `stylize` |
| `6` | `f32` bits | `camera.shift[1]` (vertical lens shift) | `stylize` |
| `7..16` | `f32` bits | Camera-to-world 3×3 rotation matrix (row-major 9 floats: `m[0][0..3]`, `m[1][0..3]`, `m[2][0..3]`) | `stylize` |
| `16` | `f32` bits | `exp2(grade.exposure)` (linear exposure gain) | `postprocess` |
| `17` | `f32` bits | `grade.saturation` | `postprocess` |
| `18..21` | `f32` bits | `grade.white_balance` RGB | `postprocess` |
| `21` | `u32` | `material_count` (`scene.materials().len()`) | All |
| `22` | `u32` | `ambient_groups` (`ceil(width * height / 64)`) | Host / diagnostics |
| `23` | `u32` | `grade_enabled` (`1` if `exposure != 0`, `saturation != 1`, `white_balance != [1; 3]`, or `|contrast - 1| > 1e-5`) | `postprocess` |
| `24` | `f32` bits | `max(grade.bloom_intensity, 0.0)` | `postprocess` |
| `25` | `f32` bits | `max(grade.bloom_threshold, 0.0)` | `postprocess` |
| `26` | `f32` bits | `clamp(grade.bloom_radius, 0.5, 16.0)` | `postprocess` |
| `27` | `f32` bits | `max(grade.chromatic_aberration, 0.0)` | `postprocess` |
| `28` | `f32` bits | `clamp(grade.contrast, 0.1, 4.0)` | `postprocess` |
| `29` | `f32` bits | `clamp(grade.vignette_intensity, 0.0, 1.0)` | `postprocess` |
| `30` | `f32` bits | `clamp(grade.vignette_smoothness, 0.05, 1.0)` | `postprocess` |
| `31` | `f32` bits | `clamp(grade.grain_intensity, 0.0, 0.5)` | `postprocess` |
| `32` | `f32` bits | `clamp(grade.sharpen, 0.0, 1.0)` | `postprocess` |
| `33` | `f32` bits | `dof_coc_scale` (`0.0` in Verion path tracer; set via `dof_coc_scale(scene, h)` in Aerion) | `postprocess` |
| `34` | `f32` bits | `max(camera.focus_distance, 1e-3)` | `postprocess` |
| `35` | `u32` | `postFlags` bitmask (see table below) | `postprocess` |
| `36` | `f32` bits | `motion_blur_scale` (`0.0` in Verion path tracer; set to `shutter_fraction` in Aerion when `motion_blur_on`) | `postprocess` |
| `37..40` | `u32` | *(reserved, zero-initialized)* | — |

### `postFlags` Bitmask (`stylizeParams[35]`)

| Bits | Mask | Meaning | Verion Default | Aerion Value |
|---|---|---|---:|---|
| `0` | `0x0000_0001` | `apply_outlines` — enables screen-space `OutlineStyle` pass | `1` | `u32::from(opts.stylized)` |
| `1` | `0x0000_0002` | `fxaa_enable` — enables perceptual-HDR FXAA 3.11 | `0` | `u32::from(opts.anti_aliasing)` |
| `2..7` | `0x0000_00FC` | *(reserved, `0`)* | `0` | `0` |
| `8..31` | `0xFFFF_FF00` | `grain_frame_seed` (24-bit unsigned seed `postFlags >> 8`) | `0` | `frame_index & 0x00FF_FFFF` |

---

## 6. Color Management & OpenEXR Multi-Layer AOV Output

### 6.1 Linear Working Spaces (`verion_scene::ColorSpace`)

Every color value inside `Scene` (BSDF factors, light colors, decoded color textures, sky, stylization palettes) is stored as scene-linear RGB in `Scene::working_space()` (`crates/verion-scene/src/color.rs`). Importers (`gltf_import`, `hdri`, `stylization_ext`) convert color inputs into this space while leaving non-color data maps (normals, roughness/metallic, opacity, Face SDF, hair shift, outline width mask) untouched.

| `ColorSpace` | Primaries & White Point | Luminance Weights $(Y_R, Y_G, Y_B)$ | CIE xy Chromaticities `(R, G, B, W)` |
|---|---|---|---|
| `LinearRec709` *(default)* | Rec.709 / sRGB, D65 | `(0.2126, 0.7152, 0.0722)` | `(0.64, 0.33)`, `(0.30, 0.60)`, `(0.15, 0.06)`, `(0.3127, 0.3290)` |
| `AcesCg` | AP1 primaries, D60 (Bradford-adapted) | `(0.272229, 0.674082, 0.053689)` | `(0.713, 0.293)`, `(0.165, 0.830)`, `(0.128, 0.044)`, `(0.32168, 0.33767)` |

Both conversion matrices (`REC709_TO_ACESCG` and its exact inverse `ACESCG_TO_REC709`) preserve equal-energy white `(1, 1, 1)` and retain negative out-of-gamut values without clamping.

### 6.2 Display & File `OutputTransform`

`OutputTransform { target: ColorSpace, tone_map: ToneMap, oetf: Oetf }` applies three stages in order:

1. **Primary conversion**: `working.convert(target, rgb)`
2. **Tone mapping (`ToneMap`)**:
   - `None` *(default)*: Identity pass-through (used for Reference output and scene-linear EXR).
   - `Reinhard`: Luminance-preserving `c / (1 + max(Y(c), 0))` (display only).
   - `Aces`: Narkowicz ACES Filmic curve `clamp((x * (2.51*x + 0.03)) / (x * (2.43*x + 0.59) + 0.14), 0, 1)` per channel (`x = max(v, 0)`).
   - `AgX`: Troy Sobotka / Blender 4+ filmic view transform (`AGX_INSET` 3×3 matrix → log2 encoding over `[-12.47393, 4.026069]` EV → 6th-order contrast polynomial → `AGX_OUTSET` 3×3 matrix → `pow(2.2)` linearization so `Oetf::Srgb` encodes cleanly).
   - `PbrNeutral`: Khronos PBR Neutral tone mapper (linear hue preservation below `0.76`, hyperbolic peak compression with `0.15` highlight desaturation).
3. **OETF (`Oetf`)**:
   - `Linear` *(default)*: Unchanged.
   - `Srgb`: Clamps to `[0, 1]` and applies the piecewise sRGB transfer function (`12.92 * c` for `c <= 0.0031308`, else `1.055 * c^(1/2.4) - 0.055`).

**Presets**: `OutputTransform::display()` (`LinearRec709`, `Reinhard`, `Srgb`) and `OutputTransform::linear(target)` (`target`, `None`, `Linear`).

> **OCIO Status**: External OpenColorIO (OCIO) configuration loading is not yet integrated; Rec.709 ↔ ACEScg transforms and view transforms (`Reinhard`, `Aces`, `AgX`, `PbrNeutral`) are implemented directly in `verion-scene::color`. Scene-linear EXR files embed standard CIE `chromaticities` and `verion/workingSpace` attributes for seamless ingestion into OCIO/ACES compositing pipelines.

### 6.3 OpenEXR Multi-Layer AOV Output (`verion_render_io::exr_out::write_exr`)

Writes a single-part multi-channel OpenEXR file using `Encoding::FAST_LOSSLESS` with standard header `chromaticities` matching `transform.target`.

#### Output Channels

| Channel Names | Sample Type | Source (`ExrFrame` / `ExrAovs`) | Color Transform Applied |
|---|---|---|---|
| `R`, `G`, `B` | `F32` | `frame.beauty` *(required)* | Full `transform.apply(working_space, rgb)` |
| `N.X`, `N.Y`, `N.Z` | `F32` | `frame.normal` | Untouched world-space vector |
| `Albedo.R`, `Albedo.G`, `Albedo.B` | `F32` | `aovs.albedo` | Primaries only (`OutputTransform::linear(transform.target)`) |
| `DirectDiffuse.R/G/B` | `F32` | `aovs.lighting.direct_diffuse` | Primaries only (`OutputTransform::linear(transform.target)`) |
| `IndirectDiffuse.R/G/B` | `F32` | `aovs.lighting.indirect_diffuse` | Primaries only (`OutputTransform::linear(transform.target)`) |
| `Specular.R/G/B` | `F32` | `aovs.lighting.specular` | Primaries only (`OutputTransform::linear(transform.target)`) |
| `Transmission.R/G/B` | `F32` | `aovs.lighting.transmission` | Primaries only (`OutputTransform::linear(transform.target)`) |
| `Emission.R/G/B` | `F32` | `aovs.lighting.emission` | Primaries only (`OutputTransform::linear(transform.target)`) |
| `Visibility.V` | `F32` | `aovs.lighting.visibility` | Untouched scalar (`0..=1`) |
| `Z` | `F32` | `aovs.depth` | Untouched camera-forward depth |
| `ObjectId` | `U32` | `aovs.object_id` | Untouched `instance_index + 1` (`0` = background) |
| `MaterialId` | `U32` | `aovs.material_id` | Untouched `material_index + 1` (`0` = background) |
| `Motion.X`, `Motion.Y` | `F32` | `aovs.motion` | Untouched pixel velocity `(prev_px - cur_px)` |
| `SampleCount` | `U32` | `aovs.sample_count` | Untouched per-pixel adaptive sample count |

#### Header Metadata Keys

| EXR Attribute Key | EXR Type | Presence | Meaning |
|---|---|---|---|
| `chromaticities` | `Chromaticities` | Always | Standard OpenEXR CIE xy primaries & white point of `transform.target` |
| `verion/physical` | `Text` (`"true"` / `"false"`) | Always | `"true"` iff `info.physical && transform.tone_map == None && transform.oetf == Linear && denoiser.is_none() && adaptive_threshold.is_none() && restir.is_none() && !nrc && !temporal` |
| `verion/samples` | `I32` | Always | Samples per pixel (maximum pixel count under adaptive sampling; clamped to `i32::MAX`) |
| `verion/stylizationRevision` | `Text` | Always | `Scene::revisions().stylization` counter |
| `verion/workingSpace` | `Text` | Always | Debug name of `frame.working_space` (`"LinearRec709"` or `"AcesCg"`) |
| `verion/outputTransform` | `Text` | Always | Debug representation of `OutputTransform` |
| `verion/denoiser` | `Text` | When `Some` | Denoiser name (e.g., `"oidn"`) |
| `verion/adaptiveThreshold` | `F32` | When `Some` | Adaptive sampling standard-error threshold |
| `verion/restir` | `Text` | When `Some` | `"di"` or `"di+gi"` |
| `verion/nrc` | `Text` (`"true"`) | When `true` | Neural Radiance Cache was active |
| `verion/temporal` | `Text` (`"true"`) | When `true` | Temporal reprojection was active |
| `verion/exposure` | `F32` | When `grade.is_some()` | Applied exposure gain in stops (`GradeInfo::exposure`) |
| `verion/saturation` | `F32` | When `grade.is_some()` | Applied saturation multiplier (`GradeInfo::saturation`) |
| `verion/whiteBalance` | `FloatVec3` | When `grade.is_some()` | Applied RGB white balance (`GradeInfo::white_balance`) |
