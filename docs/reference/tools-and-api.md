# Verion Tools, DCC Integration & API Reference

This manual documents every user-facing tool and programmatic integration boundary in the Verion workspace:

1. **Blender Add-on** (`plugins/blender/verion_blender/`, packaged via `scripts/package_blender.sh`)
2. **Interactive Viewer** (`crates/verion-viewer`, binary `viewer`)
3. **Headless Command-Line Renderer** (`crates/verion-render-cli`, binary `render-cli`)
4. **Python Extension API** (`crates/verion-py`, module `verion`)
5. **C ABI for Native DCC Plugins** (`crates/verion-capi`, header `crates/verion-capi/include/verion.h`)

---

## 1. Blender Add-on (`plugins/blender/verion_blender/`)

The Verion Blender add-on registers the `VERION` custom `bpy.types.RenderEngine` (`VerionRenderEngine`), supporting interactive viewport IPR (with seamless Aerion real-time GI and Verion Path Tracer handoff) as well as F12 final renders, animation sequences, multi-pass AOVs, Cryptomatte, and per-material Stylization.

### 1.1 Supported Blender Versions, Building & Installation

- **Supported versions**: Blender **4.5 LTS** (Python 3.11) through **5.2 LTS** (Python 3.13); `blender_manifest.toml` declares `blender_version_min = "4.5.0"`. Version-specific API differences (such as `BLENDER_EEVEE` vs `BLENDER_EEVEE_NEXT` and `stamp_data_add_field` signature changes) are isolated in `compat.py`.
- **Native wheel & ABI**: `crates/verion-py` compiles a single `abi3-py311` wheel (`verion.abi3.so` / `.pyd`) that runs across both Python 3.11 and 3.13. On load, `native.py` enforces `verion.ABI_VERSION == EXPECTED_ABI` (`2`) and automatically registers Blender's own bundled Open Image Denoise shared library (`libOpenImageDenoise.dylib` / `OpenImageDenoise.dll` / `libOpenImageDenoise.so*`) via `verion.set_oidn_library(...)` so OIDN does not need to be re-bundled.
- **Building the extension zip**:

```sh
# Optional: point BLENDER to a specific Blender 4.5+ binary
BLENDER=/path/to/Blender sh scripts/package_blender.sh
```

`scripts/package_blender.sh` performs four steps:
1. Builds the release wheel via `maturin build --release -q -m crates/verion-py/Cargo.toml`.
2. Stamps a **monotonically increasing PEP 440 / SemVer version** `0.1.<git_commit_count>` into both the wheel (`dist-info/METADATA`, rehashed `RECORD`) and `blender_manifest.toml` alongside the host platform (`macos-arm64` or `windows-x64`) and `wheels = ["./wheels/..."]`. Monotonic versioning guarantees Blender overwrites previously installed native wheels on upgrade instead of leaving a stale binary behind.
3. Validates and packages the extension via `blender --factory-startup --command extension validate` and `extension build`, emitting `target/blender-extension/verion-0.1.<rev>-<platform>.zip`.
4. Runs an isolated headless smoke test (`plugins/blender/tests/smoke_installed.py`) in a temporary `BLENDER_USER_RESOURCES` profile.

- **Installing**: In Blender, open **Edit → Preferences → Get Extensions → Install from Disk...** and select the generated `.zip` (or install via CLI: `blender -b --command extension install-file -r user_default -e target/blender-extension/verion-*.zip`). For local source development without zipping, `native.py` also searches `$VERION_NATIVE_PATH` and `<repo>/target/py`.

---

### 1.2 Viewport Engine & Round-Trip IPR Workflow

In the 3D Viewport, `Viewport` (`viewport.py`) drives a background GPU thread so Blender's UI never blocks:
- **`AUTO` (default)**: Uses **Aerion** real-time Hybrid GI (`60 Hz` publish cadence) while orbiting, editing materials/lights, or scrubbing frames, then automatically hands off to **Verion Path Tracer** after `aerion_handoff_delay` seconds (`1.0 s` default) of stillness. Any subsequent edit or camera move immediately switches back to Aerion.
- **`AERION`**: Stays in Aerion real-time GI continuously at full viewport resolution (`settle_frames = 36`).
- **`VERION`**: Always uses Verion Path Tracer; when `viewport_fast_move` is enabled, drops resolution to `0.25×` (`MOVE_SCALE`) while moving and restores full resolution after `0.3 s` (`SETTLE_S`) of stillness.
- **Final renders (F12)**: Always execute on Verion Path Tracer (respecting `mode`, `samples`, AOVs, Cryptomatte, and physical `Motion Blur`).
- **Status bar**: Reports `Aerion <fps> fps (<gpu_ms> ms) | frame <n>` while in Aerion, or `Verion <spp> spp | clean preview <clean_s> s` while in Verion PT.

---

### 1.3 Complete Property Reference

#### Render Properties (`Scene.verion`, defined in `props.py` & `ui.py`)

| Panel | Property (`scene.verion.*`) | Type / Range | Default | Description |
|---|---|---|---|---|
| **Mode** | `mode` | Enum: `REFERENCE`, `INTERACTIVE`, `STYLIZED` | `REFERENCE` | Render mode. `REFERENCE` is strictly physical; `INTERACTIVE` uses ReSTIR; `STYLIZED` enables the Stylization & PostProcess pass (non-physical). |
| **Sampling** | `samples` | Int (`1..`, soft max `4096`) | `64` | Samples per pixel for final F12 renders. |
| | `integrator` | Enum: `MEGAKERNEL`, `WAVEFRONT` | `MEGAKERNEL` | GPU path tracer execution architecture. |
| | `multiscatter` | Bool | `True` | GGX multiple-scattering energy compensation. |
| | `max_depth` | Int (`1..32`) | `8` | Maximum path bounce depth. |
| | `rr_start_depth` | Int (`0..32`) | `2` | Bounce depth where Russian roulette begins. |
| | `indirect_clamp` | Float (`0.0..`, soft max `50.0`) | `0.0` | Indirect radiance firefly clamp (`0` = off; forced to `0.0` in `REFERENCE` and Aerion). |
| | `bake_size` | Enum: `512`, `1024`, `2048`, `4096` | `1024` | Texture resolution used when baking unsupported procedural shader inputs via Cycles. |
| **Viewport (Aerion)** | `viewport_engine` | Enum: `AUTO`, `AERION`, `VERION` | `AUTO` | Selects interactive viewport renderer and auto-handoff behavior. |
| | `aerion_handoff_delay` | Float (`0.05..10.0` s) | `1.0` | Stillness duration in `AUTO` mode before switching from Aerion to Verion PT. |
| | `aerion_gi` | Bool | `True` | Enables Aerion Hybrid Dynamic GI (SS Trace + RayQuery + Spatial Hash Cache). |
| | `aerion_ao` | Bool | `True` | Enables short-range multi-bounce GTAO + specular occlusion. |
| | `aerion_ao_strength` | Float (`0.0..2.0`) | `0.85` | GTAO darkening intensity. |
| | `aerion_temporal` | Bool | `True` | Enables SVGF temporal reprojection and À-Trous filtering. |
| | `aerion_render_scale` | Float (`0.5..1.0`) | `0.67` | Internal lighting scale prior to native-resolution bilateral upsampling & stylization. |
| | `aerion_atrous_iterations` | Int (`0..3`) | `2` | SVGF edge-avoiding À-Trous wavelet iterations. |
| **Viewport (Verion PT)** | `viewport_samples` | Int (`1..`, soft max `4096`) | `256` | Target samples per pixel in the Verion PT viewport. |
| | `viewport_scale` | Enum: `1.0`, `0.5`, `0.25` | `1.0` | Viewport resolution multiplier (`100%`, `50%`, `25%`). |
| | `viewport_fast_move` | Bool | `True` | Renders at `0.25×` resolution during camera drags in `VERION` viewport mode. |
| | `viewport_restir` | Bool | `True` | Upgrades `REFERENCE` mode to `INTERACTIVE` (ReSTIR) in the Verion viewport; turn off for a strictly physical viewport. |
| | `clean_samples` | Int (`1..`) | `16` | Sample count threshold reported as First Clean Preview (`clean_s`) in the status bar. |
| **Adaptive Sampling** | `adaptive` | Bool | `False` | Stops converged pixels early on final renders (non-physical). |
| | `adaptive_threshold` | Float (`>= 0.0`) | `0.02` | Relative standard error stopping threshold. |
| | `adaptive_min_samples` | Int (`>= 1`) | `16` | Minimum samples taken per pixel before adaptive stopping. |
| **ReSTIR** | `restir` | Bool | `False` | Enables ReSTIR DI/GI in `STYLIZED` mode (auto-enabled in `INTERACTIVE`; disabled in `REFERENCE` and under Motion Blur). |
| | `restir_gi` | Bool | `True` | Enables ReSTIR indirect bounce reuse. |
| | `restir_candidates` | Int (`>= 1`) | `4` | Initial light candidates drawn per pixel per frame. |
| | `restir_history` | Int (`>= 1`) | `4` | Maximum temporal reservoir history cap (`M`). |
| | `restir_spatial_radius` | Int (`0..32` px) | `6` | Spatial neighbor search radius. |
| | `restir_spatial_samples` | Int (`0..8`) | `2` | Spatial neighbors resampled per frame. |
| **Neural Radiance Cache** | `nrc` | Bool | `False` | Metal-only online NRC replacing ReSTIR (non-physical; disabled in `REFERENCE` and under Motion Blur). |
| | `nrc_batch` | Int (`256..65536`) | `16384` | Training paths per NRC step. |
| | `nrc_warmup` | Int (`0..512`) | `128` | Warmup training steps before frame 1. |
| | `nrc_trust` | Float (`0.05..`, soft max `2.0`) | `0.5` | Tile trust fallback threshold. |
| **Denoise** | `denoise` | Bool | `False` | Intel OIDN denoising on final renders (non-physical). |
| | `viewport_denoise` | Bool | `False` | Intel OIDN denoising on viewport renders. |
| | `denoise_device` | Enum: `CPU`, `METAL`, `CUDA`, `HIP` | `CPU` | OIDN execution device (uses Blender's bundled GPU modules). |
| | `denoise_stage` | Enum: `INPUT`, `OUTPUT` | `INPUT` | In `STYLIZED` mode: `INPUT` denoises lighting AOVs before Toon ramps; `OUTPUT` denoises post-stylized beauty. |
| **Temporal Reprojection** | `temporal` | Bool | `False` | Verion PT screen-space EMA reprojection across animation frames (non-physical; disabled in `REFERENCE` and under Motion Blur). |
| | `temporal_alpha` | Float (`0.01..1.0`) | `0.2` | Current-frame blend weight. |
| | `temporal_depth_threshold` | Float (`0.0..1.0`) | `0.05` | Relative depth rejection threshold. |
| | `temporal_normal_threshold` | Float (`-1.0..1.0`) | `0.9` | Normal dot-product rejection threshold. |
| | `temporal_clamp_gamma` | Float (`>= 0.0`, soft max `5.0`) | `1.5` | `3×3` neighborhood variance clamp multiplier. |
| **Motion Blur** | `motion_blur` | Bool | `False` | Physical motion blur across the shutter interval (forces `INTERACTIVE` to `REFERENCE` and disables ReSTIR/Temporal). |
| | `shutter` | Float (`0.0..1.0`) | `0.5` | Shutter duration as a fraction of one frame interval. |
| | `shutter_steps` | Int (`1..32`) | `8` | Stratified sub-frame slices (`1` = camera blur only; `> 1` = rigid, deformed, light, and camera motion blur). |
| **Post Process** | `post_exposure` | Float (`-4.0..4.0` EV) | `0.0` | Exposure gain in stops (applies in `STYLIZED` or Aerion). |
| | `post_contrast` | Float (`0.25..2.5`) | `1.0` | Mid-gray (`0.18`) pivot contrast. |
| | `post_saturation` | Float (`0.0..2.0`) | `1.0` | Rec.709 luminance saturation multiplier. |
| | `post_bloom` | Float (`>= 0.0`, soft max `2.0`) | `0.0` | Additive soft-knee bloom intensity. |
| | `post_bloom_threshold` | Float (`>= 0.0`, soft max `5.0`) | `1.0` | Bloom luminance threshold. |
| | `post_bloom_radius` | Float (`0.5..16.0` px) | `4.0` | Gaussian bloom blur radius. |
| | `post_chromatic_aberration` | Float (`>= 0.0`, soft max `8.0` px) | `0.0` | Corner radial RGB channel shift. |
| | `post_vignette` | Float (`0.0..1.0`) | `0.0` | Corner darkening strength. |
| | `post_vignette_smoothness` | Float (`0.05..1.0`) | `0.5` | Vignette radial falloff width. |
| | `post_grain` | Float (`0.0..0.5`) | `0.0` | Photographic midtone-weighted film grain. |
| | `post_sharpen` | Float (`0.0..1.0`) | `0.0` | Contrast-adaptive unsharp mask. |

#### Material & World Stylization / Surface Properties (`stylization.py`, `surface.py`, `nodes.py`)

- **`Material.verion_surface`**:
  - `dispersion` (`0.0..2.0`, default `0.0`): Abbe-number chromatic dispersion (`KHR_materials_dispersion`) for transmissive materials.
  - `node_tree`: Optional `VerionNodeTree` (**Verion Material** node editor) using `VerionNodeSurface`, `VerionNodeImage`, `VerionNodeOutput`, and pass-through `VerionNodeStyle_*` nodes. When assigned, overrides the standard Blender shader tree.
- **`Material.verion_style`**: Serializes directly to the `VERION_materials_stylization` JSON schema:
  - `enabled` (`False`) and `hybridSurface` blend factors (`diffuse`, `specular`, `gi`, `shadow`, `outline`, `reflection` in `[0, 1]`).
  - Layers: **Toon Ramp** (`bands`, `feather`, `light_wrap`), **Shadow Palette** (`direct` & `indirect` HSV shifts), **Rim Light** (`color`, `width`, `feather`, `follow_light`, `strength`), **Stylized Specular** (`band`/`ellipse`/`texture`, `stretch`, `angle`, `size`, `feather`, optional `ramp`), **Outline Style** (`color`, `width 1..8`, `depth`, `crease`, `smoothness`, `distance_fade`, optional `width_mask`), **MatCap** (`texture`, `strength`, `albedo`), **Face Shadow SDF** (`sdf_texture` or mesh attribute `verion_face_sdf`, `forward`, `right`, `shadow_color`, `feather`, `offset`, `strength`, `flip`), and **Hair Highlight** (`color`, `strength`, `size`, `feather`, `shift`, `shift_texture`, `shift_scale`, `angle`, secondary lobe).
- **`World.verion_style`**: Controls the Virtual Main Light extracted from HDRIs for Toon bands (`virtual_light = True`, `override_direction = False`, `direction = (0, 0, 1)`, `strength = 1.0`).

---

### 1.4 Scene, Shader Node, Light, World & Camera Translation

- **Shader Closures (`materials.py`)**:
  - **Principled BSDF**: Base Color, Metallic, Roughness, Transmission Weight, IOR, Coat Weight/Roughness, Sheen Weight/Tint/Roughness, Subsurface Weight + `Subsurface Radius * Subsurface Scale` (Blender 4.x world-space scaling), Emission Color/Strength, Alpha (constant or image/evaluated opacity texture), and Normal.
  - **Additional Closures**: `Diffuse BSDF`, `Glossy BSDF`, `Glass BSDF` / `Refraction BSDF`, `Emission`, `Transparent BSDF`, constant-factor `Mix Shader` (including mixing any closure with `Transparent BSDF` via opacity), and `ShaderNodeGroup` traversal (depth up to 8).
  - **Volume Shaders (`node_eval.extract_volume`)**: Supports `Principled Volume`, `Volume Absorption`, `Volume Scatter`, `Mix Shader`, and `Add Shader`. When attached alongside a translucent surface (e.g., ocean water), populates `volume_absorption` and `volume_density` for Beer-Lambert underwater attenuation; volume-only materials are approximated via opacity/emission (thin densities `<= 0.5` stay clear).
- **Fast NumPy Subgraph Evaluation & Cycles Baking (`node_eval.py`)**:
  - Image-driven node chains feeding `Base Color`, `Roughness`, `Metallic`, `Emission`, `Alpha`, `Normal`, `Bump`, or `Displacement` are evaluated natively in float32 NumPy without spawning Cycles: `ShaderNodeTexImage`, `ColorRamp` (`CONSTANT`, `LINEAR`, `EASE`, `B_SPLINE`, `CARDINAL`), `Mix` / `MixRGB` (`FLOAT` and `RGBA`: `MIX`, `MULTIPLY`, `ADD`, `SUBTRACT`, `SCREEN`, `DARKEN`, `LIGHTEN`, `OVERLAY`), `Math` (`ADD`, `SUBTRACT`, `MULTIPLY`, `DIVIDE`, `POWER`, `MINIMUM`, `MAXIMUM`, `LESS_THAN`, `GREATER_THAN`), `Map Range` (`LINEAR`/`SMOOTHSTEP`), `Invert`, `Gamma`, `Bright/Contrast`, `RGB to BW`, `Separate Color`/`RGB`, `Value`, and `RGB`.
  - Purely procedural graphs that cannot be evaluated directly in NumPy automatically fall back to a background Cycles bake at `scene.verion.bake_size`.
- **Bump, Normal Maps & True 3D Displacement**:
  - Tangent-space `ShaderNodeNormalMap` and chained `ShaderNodeBump` nodes (including procedural `ShaderNodeTexNoise` synthesized into a tileable `1024×1024` FBM height field) are combined using Reoriented Normal Mapping (`blend_normals_rnm`).
  - `Material Output → Displacement` (`ShaderNodeDisplacement`) applies **crack-free 3D geometric vertex displacement** (`displace_mesh_multi`) across shared material-slot vertices whenever `material.displacement_method in {'DISPLACEMENT', 'BOTH'}`, recomputes smooth normals, and layers sub-vertex micro-bump detail on top of existing normal maps.
- **UVs, Mapping, UDIMs & Attributes (`sync.py`)**:
  - Supports `Texture Coordinate` (`Generated`, `Object`, `UV`) + `Mapping` (Scale → XYZ Euler Rotation → Location) with `FLAT` and `BOX` (triplanar) projection; UV-less meshes automatically synthesize `[0, 1]` `Generated` UVs.
  - **UDIM (`source == "TILED"`)**: Packs all `<UDIM>` tiles into a single atlas image and rescales mesh UVs into `[0, 1]^2` (`atlas_uvs`).
  - Reads optional `POINT`/`CORNER` mesh attribute `verion_face_sdf` (`FLOAT` or `FLOAT_COLOR`/`BYTE_COLOR`) for SDF Face Shadows.
- **Light Units, IES & Light Linking (`units.py`, `lights.py`, `sync.py`)**:
  - Matches Cycles radiometry: Point & Spot `intensity = watts / (4 * pi)`; Sun `intensity = strength`; Area lights become emissive quads (`SQUARE`/`RECTANGLE`) or 48-segment disks (`DISK`/`ELLIPSE`) with radiance `watts / (pi * area)`. Light node trees with `ShaderNodeEmission` apply their Strength (with `0.28×` attenuation when a procedural color mask is linked).
  - Supports `ShaderNodeTexIES` (internal or external LM-63 files, `IES_PER_CANDELA = 0.0707`) and Receiver Light Linking (up to 31 linked light groups; bit 31 = unlinked).
- **World / HDRI (`world.py`)**: Uniform color, equirectangular `ShaderNodeTexEnvironment` (with `Mapping` Z-rotation and automatic `+90°` X-to-`-Z` alignment), or automatic Cycles HDRI baking for procedural Sky/node setups.
- **Camera DoF & Motion Blur (`camera.py`, `engine.py`)**:
  - Thin-lens DoF maps `focus_object` or `focus_distance` and `aperture_radius = (lens_mm * 1e-3) / (2 * aperture_fstop)` (also active in 3D Viewport camera view). Perspective lens shift maps directly to `Camera::shift`.
  - Motion Blur uses either 1-step previous-shutter camera snapshot (`shutter_steps == 1`) or stratified sub-frame slicing across `[frame - 0.5*shutter, frame + 0.5*shutter]` (`shutter_steps > 1`) for physical rigid, deformed, light, and camera blur.
- **Passes & Metadata (`engine.py`)**: Supports `Combined`, `Depth`, `Normal`, `DiffCol`, `Emit`, `DiffDir`, `DiffInd`, `IndexOB`, `IndexMA`, Cryptomatte (`CryptoObject00`, `CryptoMaterial00`, `CryptoAsset00`), Shadow Catcher (`film_transparent`), and EXR metadata stamping (`Verion Physical`, `Verion Mode`, `Verion Samples`, `Verion ReSTIR`, `Verion NRC`, `Verion Denoiser`, `Verion Temporal`, `Verion Shutter`).

---

## 2. Interactive Viewer (`verion-viewer`, binary `viewer`)

`verion-viewer` is a native `eframe`/`egui` desktop viewer (`crates/verion-viewer`) for live glTF look-development, AOV inspection, material/light editing, animation playback, and instant switching between Verion Path Tracer and Aerion Real-Time GI.

### 2.1 Launching & CLI Arguments

```sh
cargo run --release -p verion-viewer -- scenes/cornell_box.gltf --aerion --width 1280 --height 720
```

| Argument | Type | Default | Description |
|---|---|---|---|
| `SCENE` | `PathBuf` (required) | — | Input `.gltf` or `.glb` file. |
| `--hdri <PATH>` | `Option<PathBuf>` | `None` | Equirectangular `.hdr` / `.exr` environment map added as sky light. |
| `--width <N>` | `u32` | `512` | Initial render width (`>= 1`; dynamically follows viewport up to `MAX_SIDE = 1024 px` after `300 ms` resize settle). |
| `--height <N>` | `u32` | `384` | Initial render height (`>= 1`). |
| `--max-spp <N>` | `u32` | `1024` | Sample cap where Verion PT accumulation stops. |
| `--aerion` | `bool` flag | `false` | Start directly in Aerion real-time mode instead of Verion PT (macOS Metal only). |

### 2.2 Keyboard & Mouse Controls

| Input | Action |
|---|---|
| `W` `A` `S` `D` / Arrow keys | Fly forward / left / back / right (repivots orbit target to scene depth) |
| `Q` / `E` | Fly down / up along world Y |
| `Shift` / `Ctrl` (while flying) | Fly speed `×4.0` faster / `×0.25` slower |
| **Left drag** | Orbit around target |
| **Right drag** | Look around (fixed eye position) |
| **Middle drag** or **Shift + Left drag** | Pan along image plane |
| **Scroll wheel** / **Trackpad pinch** | Dolly in / out (clamped per burst to avoid extreme jumps) |
| **Left click** | Pick material under cursor in the Material inspector |
| **Alt + Left click** | Unlock DoF focus and set `focus_distance` to clicked surface depth |
| `F` / `R` | Frame scene bounds / Reset camera to home pose |
| `1` `2` `3` `4` `5` | Switch viewport AOV: **Beauty** (`1`), **Albedo** (`2`), **Normal** (`3`), **Depth** (`4`), **Samples** (`5`) |
| `T` | Toggle non-physical **Stylized** mode |
| `Space` / `Backspace` | Pause or resume accumulation / Restart accumulation |
| `Tab` | Hide or show the right-hand Inspector sidebar |
| `H` / `F1` | Toggle keyboard shortcuts help overlay |

### 2.3 Inspector Sections & Engine Controls

- **Toolbar**: AOV tabs (`1..5`), `Stylized (T)`, **Verion PT / Aerion** toggle (macOS), `Pause/Resume`, `Restart`, live sample progress bar (`Verion PT`) or per-pass GPU breakdown (`Aerion 10.4ms (96fps) V:0.2 G:1.0 R:2.1 GI:2.9 ...`), `Inspector (Tab)`, and `Help (H)`.
- **Statusbar**: Hover pixel inspector showing sRGB swatch, `(x, y)`, linear RGB, depth `Z`, world normal `N`, material & object IDs, plus resolution, camera eye coordinates, and UI FPS.
- **Inspector Sidebar (`Tab`)**:
  1. **Camera**: Vertical FOV (`10..120°`), DoF `aperture` (`0..0.5`), `Lock focus to orbit` toggle + `focus dist`, orbit `distance`, `fly speed`, `shutter` (`0..1`) + `Clear motion blur`, glTF **Animation Timeline** (`Play/Pause`, FPS `1..120`, time scrub slider, frame counter), eye/target/yaw/pitch readouts, and `Frame (F)` / `Reset (R)`.
  2. **Render**:
     - **In Aerion mode**: `Hybrid Dynamic GI` (`Screen-space trace`, `Glossy reflections`, `Multi-bounce hash cache`, `Micro-crevice GTAO` + `AO radius` + `AO strength`), `SVGF temporal stabilizer` (`Halton sub-pixel jitter`, `A-Trous passes 0..3`), `lighting scale` (`0.5..1.0`), `Auto 60 FPS quality` (`AdaptiveQualityScheduler`), and `GPU Frustum + Hi-Z culling` with live `visible / total (frust -X, hiz -Y)` stats. Aerion defaults to GI on, SVGF on (`max_history = 16`, `atrous_iterations = 1`, `render_scale = 1.0`), FXAA on, and converges for `AERION_SETTLE_FRAMES = 48` frames after each edit/camera stop before going idle.
     - **In Verion PT mode**: Sample/GPU time stats, `max spp`, `Multiple-scattering compensation`, `Megakernel / Wavefront` integrator switch, `max depth`, `RR start`, `indirect clamp`, `Adaptive sampling` (`noise threshold`, `min spp`, active pixels %), `ReSTIR DI` / `ReSTIR GI` (`candidates`, `history cap`, `spatial radius`, `spatial samples`), `Temporal stabilization` (`temporal alpha`, disabled when `shutter > 0`), `Neural radiance cache` (`batch`, `warmup`, `trust`, mutually exclusive with ReSTIR), and `Denoise when done (OIDN)`.
  3. **Display**: View-only tone mapper (`AgX`, `ACES`, `Neutral`, `Reinhard`), display `exposure EV`, and live PostProcess grading (`grade EV`, `contrast`, `saturation`, `wb R/G/B`, `bloom*`, `chroma aber`, `vignette*`, `film grain`, `sharpen` — active in Stylized mode or Aerion).
  4. **Material**: Live editor for Base BSDF and all Stylization layers with copy/paste clipboard and reset-to-original; stylization-only edits re-run the post pass without restarting PT accumulation.
  5. **Lights / Instances / Scene**: Live position/direction/color/intensity/cone editors for lights, instance translation nudging (rebuilds TLAS only), and scene geometry statistics.

### 2.4 Interactive Motion Blur & Camera Whip Handling

- When `shutter > 0.0` during interactive mouse/WASD moves without an animation clip, `move_camera()` computes an orthonormal extrapolated previous camera pose (`extrapolate_prev_camera`) scaled by `(dt / drag_dt).clamp(1.0, 4.0)` so high-refresh-rate drags exhibit realistic `1 / anim_fps` motion blur velocity; when scrubbing a glTF animation with `shutter > 0`, `seek_animation()` evaluates `t - dt` as the previous frame.
- In Aerion mode (`shutter == 0`), violent single-frame camera snaps (`cos_rot < 0.992` or translation `> 0.15 * orbit.dist`) automatically invoke `renderer.reset_temporal_history()` to eliminate specular/GI ghosting.

---

## 3. Command-Line Renderer (`verion-render-cli`, binary `render-cli`)

`render-cli` (`crates/verion-render-cli`) is Verion's headless batch renderer for single frames, glTF animation sequences, regression testing, and performance benchmarking.

### 3.1 CLI Flags & Defaults

#### Input, Output & Core Settings
| Flag | Type | Default | Description |
|---|---|---|---|
| `SCENE` | `PathBuf` (required) | — | Input `.gltf` or `.glb` file. |
| `-o, --output <PATH>` | `PathBuf` (required) | — | Output OpenEXR path (for `--frames`, supports `{frame}`, `%04d`, or appends `_0000` before extension). |
| `--width <N>` / `--height <N>` | `u32` | `512` / `384` | Output image dimensions (`>= 1`). |
| `--mode <MODE>` | `reference` \| `interactive` \| `stylized` | `reference` | Render mode. `reference` rejects biased/non-physical flags (`--indirect-clamp`, `--temporal`, `--restir`, `--nrc`, non-identity grade). |
| `--backend <API>` | `metal` \| `vulkan` | Platform native | GPU backend (`metal` on macOS, `vulkan` elsewhere). |
| `--spp <N>` | `u32` | `64` | Samples per pixel (`>= 1`). |
| `--seed <N>` | `u32` | `0` | RNG stream seed. |
| `--hdri <PATH>` | `Option<PathBuf>` | `None` | Equirectangular `.hdr` / `.exr` sky environment map. |
| `--working-space <SPACE>` | `rec709` \| `acescg` | `rec709` | Linear rendering working primaries. |
| `--output-space <SPACE>` | `rec709` \| `acescg` | Working space | Linear primaries written to the output EXR. |
| `--lighting-aovs` | flag | `false` | Writes `DirectDiffuse`, `IndirectDiffuse`, `Specular`, `Transmission`, `Emission`, `Visibility` EXR channels (~260 B/px GPU memory). |
| `--integrator <KIND>` | `megakernel` \| `wavefront` \| `vcm` | `megakernel` | Path tracer (`megakernel`/`wavefront`) or Verion RT bidirectional VCM (`vcm`). |
| `--guiding` | flag | `false` | Enables unbiased GPU online spatial-hash path guiding (defensive 50/50 BSDF + Guiding MIS). |
| `--stage-timing` | flag | `false` | Splits `extend_s` / `shade_s` in `--metrics` (wavefront only). |
| `--max-depth <N>` | `u32` (`1..=32`) | `8` | Maximum path bounce depth. |
| `--rr-start <N>` | `u32` | `2` | Bounce depth where Russian roulette starts. |
| `--indirect-clamp <F>` | `f32` (`>= 0`) | `0.0` | Indirect radiance clamp (`0` = off; rejected in `reference` mode). |
| `--no-multiscatter` | flag | `false` | Disables GGX multiple-scattering energy compensation. |
| `--metrics <PATH>` | `Option<PathBuf>` | `None` | Writes detailed JSON timing, memory, and sample-count metrics. |
| `--progressive-dir <DIR>` | `Option<PathBuf>` | `None` | Dumps AgX-tonemapped progressive `.ppm` snapshots + `timeline.json` with exact GPU timestamps during rendering. |
| `--progressive-budget <SEC>` | `Option<f64>` | `None` | Stops progressive capture once accumulated GPU time reaches `<SEC>` seconds. |

#### Post-Process & Color Grading (Requires `--mode stylized`)
| Flag | Type | Default | Description |
|---|---|---|---|
| `--exposure <EV>` | `f32` | `0.0` | Gain in stops (write `--exposure=-1` for negative values). |
| `--saturation <F>` | `f32` | `1.0` | Saturation multiplier. |
| `--white-balance <R,G,B>` | `f32,f32,f32` | `1.0,1.0,1.0` | Per-channel white balance multipliers. |
| `--contrast <F>` | `f32` (`0.1..=4.0`) | `1.0` | Mid-gray (`0.18`) pivot contrast. |
| `--bloom-intensity <F>` | `f32` | `0.0` | Additive soft-knee bloom strength (`0` = off). |
| `--bloom-threshold <F>` | `f32` | `1.0` | Bloom luminance threshold. |
| `--bloom-radius <F>` | `f32` (`0.5..=16.0`) | `4.0` | Bloom blur radius in pixels. |
| `--chromatic-aberration <F>` | `f32` | `0.0` | Corner radial RGB shift in pixels. |
| `--vignette <F>` | `f32` (`0..=1`) | `0.0` | Corner vignette strength. |
| `--vignette-smoothness <F>` | `f32` (`0.05..=1`) | `0.5` | Vignette falloff smoothness. |
| `--grain <F>` | `f32` (`0..=0.5`) | `0.0` | Midtone-weighted photographic film grain. |
| `--sharpen <F>` | `f32` (`0..=1`) | `0.0` | Contrast-adaptive unsharp sharpening. |

#### Acceleration, Denoising & Temporal / Animation
| Flag | Type | Default | Description |
|---|---|---|---|
| `--denoise` | flag | `false` | Runs Intel OIDN denoising (marks output non-physical). |
| `--denoise-device <DEV>` | `cpu` \| `cuda` \| `hip` \| `metal` | `cpu` | OIDN execution device. |
| `--denoise-stage <STAGE>` | `input` \| `output` | `input` | In `stylized` mode, filter before (`input`) or after (`output`) toon bands. |
| `--adaptive <THRESHOLD>` | `Option<f32>` | `None` | Per-pixel adaptive stopping threshold (e.g., `0.02`); `--spp` becomes max cap. |
| `--adaptive-min-spp <N>` | `u32` | `16` | Minimum samples before adaptive stopping. |
| `--restir` | flag | `false` | Enables ReSTIR DI (always on in `interactive`; rejected in `reference`). |
| `--restir-gi [BOOL]` | `Option<bool>` | `None` | Enables/disables ReSTIR GI (defaults `true` in `interactive`). |
| `--restir-candidates <N>` / `--restir-history <N>` | `u32` | `4` / `4` | ReSTIR candidate count and temporal history cap. |
| `--restir-spatial-radius <N>` / `--restir-spatial-samples <N>` | `u32` | `6` / `2` | ReSTIR spatial reuse radius (px) and neighbor count. |
| `--nrc` | flag | `false` | Metal-only Neural Radiance Cache (replaces ReSTIR; rejected in `reference`). |
| `--nrc-batch <N>` / `--nrc-warmup <N>` / `--nrc-trust <F>` | `u32` / `u32` / `f32` | `16384` / `128` / `0.5` | NRC training batch, warmup steps, and tile trust threshold. |
| `--frames <RANGE>` | `START..END` or `START..=END` | `None` | Renders an animation sequence across the given frame range. |
| `--fps <F>` | `f32` | `24.0` | Frame rate for `--frames`. |
| `--time <SEC>` | `Option<f32>` | `None` | Single-frame animation evaluation time in seconds. |
| `--shutter <F>` | `f32` (`0..=1`) | `0.0` | Shutter fraction of one frame interval. |
| `--shutter-steps <N>` | `u32` | `8` | Stratified sub-frame slices when `--shutter > 0` with animation. |
| `--temporal` | flag | `false` | Screen-space temporal reprojection across sequence frames (rejected in `reference`). |
| `--temporal-alpha <F>` / `--temporal-depth <F>` / `--temporal-normal <F>` / `--temporal-clamp <F>` | `f32` | `0.2` / `0.05` / `0.9` / `1.5` | Temporal EMA blend weight, depth/normal rejection thresholds, and `3×3` clamp gamma. |

### 3.2 Output Formats & Example Commands

`render-cli` writes **multi-channel linear OpenEXR (`.exr`)** files (`verion_render_io::write_exr`) containing beauty RGB, `normal`, `albedo`, `depth`, `object_id`, `material_id`, `motion`, optional `sample_count` (under `--adaptive`), optional 6-pass `lighting` split (under `--lighting-aovs` or `--mode stylized`), and `RenderInfo` header metadata (`physical`, `samples`, `stylization_revision`, `grade`, `denoiser`, `adaptive_threshold`, `restir`, `nrc`, `temporal`). To convert EXR outputs to tone-mapped PNGs for quick previewing, read them with `verion.read_image(path)` in Python or use `oiiotool`/ImageMagick.

```sh
# 1. Strictly physical Reference EXR in ACEScg
cargo run --release -p verion-render-cli -- \
  scenes/cornell_box.gltf -o out/ref.exr --width 1280 --height 720 --spp 256 --working-space acescg

# 2. Stylized PBR with bloom, contrast, and input-stage Metal OIDN denoising
cargo run --release -p verion-render-cli -- \
  scenes/toon_compare.gltf -o out/toon.exr --width 1920 --height 1080 --spp 64 \
  --mode stylized --denoise --denoise-device metal --denoise-stage input \
  --contrast 1.1 --bloom-intensity 0.25 --metrics out/toon_metrics.json

# 3. Animated sequence with physical 8-step Motion Blur
cargo run --release -p verion-render-cli -- \
  scenes/video.gltf -o "out/frame_{frame}.exr" --width 1280 --height 720 --spp 64 \
  --frames 0..24 --fps 24 --shutter 0.5 --shutter-steps 8
```

---

## 4. Python API (`crates/verion-py`, module `verion`)

The `verion` Python extension exposes Verion's Scene IR, GPU thread-managed `Engine`, and both **Verion Path Tracer** and **Aerion Real-Time GI** backends using zero-copy NumPy float32/uint32 arrays.

### 4.1 Building & Importing

```sh
# Build a release abi3 wheel (compatible with Python 3.11+ / Blender 4.5 & 5.x)
maturin build --release -m crates/verion-py/Cargo.toml -o target/wheels
pip install --force-reinstall target/wheels/verion-*.whl
```

### 4.2 Module-Level Symbols (`crates/verion-py/src/lib.rs`)

| Symbol | Signature / Value | Description |
|---|---|---|
| `verion.ABI_VERSION` | `2` (`int`) | ABI compatibility version verified by the Blender add-on. |
| `verion.__version__` | `str` | Package version from `Cargo.toml`. |
| `verion.aerion_available()` | `() -> bool` | Returns `True` when Aerion Metal is built into the module (macOS). |
| `verion.set_oidn_library(path)` | `(str) -> None` | Registers a host-provided Open Image Denoise library path (fallback after `VERION_OIDN_LIB`). |
| `verion.read_image(path)` | `(str) -> ndarray[(H, W, 3), float32]` | Reads `.hdr` or `.exr` RGB into linear Rec.709 (top row first). |
| `verion.cryptomatte_hash(name)` | `(str) -> float` | Cryptomatte v1.2 float32 ID (MurmurHash3_32 with finite exponent clamping). |
| `verion.cryptomatte_layer(ids, names)` | `(ndarray[uint32], list[str]) -> ndarray[..., 4]` | Builds a float32 Cryptomatte rank-0 RGBA layer from 1-based object/material IDs. |
| `verion.cryptomatte_manifest(names)` | `(list[str]) -> str` | Compact deterministic JSON Cryptomatte manifest mapping each name to its 8-hex-digit hash. |
| `verion.ocio_info(path)` | `(str) -> dict` | Parses an OpenColorIO `.ocio` config and returns `{"views": [(display, view), ...], "looks": [...]}`. |

### 4.3 Class & Method Reference

#### `verion.Scene`
Thread-safe Scene IR builder shared with `Engine` (supports in-place edits and differential GPU updates).
- `Scene(working_space="rec709")` — Creates an empty scene (`"rec709"` or `"acescg"`).
- `Scene.from_gltf(path, working_space="rec709") -> Scene` — Loads a `.gltf` / `.glb` file.
- `take_warnings() -> list[str]` — Drains accumulated importer/material warnings.
- `add_mesh(positions, indices, normals=None, uvs=None, face_sdf=None, uvs1=None, colors=None) -> int` — Adds an indexed mesh (`positions`: `(N, 3)` float32, `indices`: uint32; optional secondary UV set `uvs1` `(N, 2)` and vertex colors `colors` `(N, 4)` RGBA). `set_mesh(index, ...)` updates in place (same topology triggers deformation fast path).
- `add_mesh_corners(positions, tri_vertices, normals=None, uvs=None, face_sdf=None, uvs1=None, colors=None) -> int` — Welds DCC per-corner attributes into a Verion mesh; `set_mesh_corners(index, ...)` replaces in place.
- `add_image(pixels) -> int` — Adds a linear `(H, W, 3)` or `(H, W, 4)` float32 image (top row first).
- `add_hdri(path) -> int` — Loads an equirectangular `.hdr` / `.exr` into the working space.
- `add_material(**kw) -> int` / `set_material(index, **kw)` — Keywords: `base_color`, `metallic`, `roughness`, `transmission`, `ior`, `clearcoat`, `clearcoat_roughness`, `sheen_color`, `sheen_roughness`, `dispersion`, `opacity`, `emission`, `normal_scale`, `subsurface`, `subsurface_radius`, `volume_absorption`, `volume_density`, `anisotropy`, `anisotropy_rotation`, `base_color_texture`, `metallic_roughness_texture`, `emission_texture`, `normal_texture`, `opacity_texture`, `anisotropy_texture`, `clearcoat_texture`, `clearcoat_roughness_texture`, `sheen_color_texture`, `sheen_roughness_texture`, `transmission_texture`, `subsurface_texture`, `use_vertex_color`, `base_color_uv_set` (`0` or `1`), `stylization` (JSON string), `stylization_images` (list of image indices).
- `add_instance(mesh, material, transform) -> int` / `set_instance(index, mesh, material, transform)` — `transform` is row-major `3×4` or `4×4` float32 object-to-world.
- `set_instance_light_mask(index, mask)` / `set_instance_emit_mask(index, mask)` — 32-bit light-linking masks.
- `set_instance_flags(index, flags)` — Hardware TLAS 8-bit ray visibility & matte mask (`camera`, `diffuse`, `glossy`, `transmission`, `shadow`, `holdout`, `shadow_catcher`).
- `set_instance_emitter_spread(index, spread_radians)` / `set_instance_light_group(index, group)` — Area light spread beam angle and light group (`0..8`).
- `add_light(kind, color=[1,1,1], intensity=1.0, position=None, direction=None, inner_cone=0.0, outer_cone=pi/4, image=None) -> int` / `set_light(index, ...)` — `kind` is `"point"`, `"directional"`, `"spot"`, `"environment"`, or `"environment_map"`.
- `set_light_extra(index, link_mask=0xFFFFFFFF, ies=None, frame=None, ies_scale=1.0, radius=0.0, light_group=0)` — Attaches light linking, LM-63 IES profile, soft shadow radius (meters for Point/Spot, half-angle radians for Directional/Sun), and light group (`0..8`).
- `set_camera(transform, vertical_fov, focus_distance=1.0, aperture_radius=0.0, shift=[0.0, 0.0], orthographic=False, ortho_scale=2.0, clip_near=0.0, clip_far=1e30, aperture_blades=0, aperture_rotation=0.0, pixel_aspect=1.0)` — Camera-to-world `3×4` or `4×4` looking down `-Z`.
- `frame_camera()` — Frames camera on scene bounds from `+Z`.
- `set_transparent_background(on: bool)` / `set_env_light_group(group: int)` — Transparent film background and environment/sky light group (`0..8`).
- `set_stylization_world(virtual_light=True, direction=None, strength=1.0)` — Configures HDRI Virtual Main Light.
- `set_frame_time(frame, time, shutter_open=0.0, shutter_close=0.0)` / `advance_frame(...)` / `reset_temporal_history()` — Frame time and previous-frame motion snapshots.
- `stats() -> dict` — Returns `{"meshes", "images", "materials", "instances", "lights", "triangles"}`.

#### `verion.Engine` & `verion.Job`
- `Engine(scene)` — Spawns the dedicated GPU thread (`verion-engine`), uploads `scene`, and manages both Verion PT and lazy-initialized Aerion sessions with dual pending change tracking (`verion_pending`, `aerion_pending`) for zero-rebuild engine round-tripping.
- `Engine.start(settings: dict, interactive=False) -> Job` — Cancels any running job and starts a new one. Validated keys:
  - Core: `engine` (`"verion"` or `"aerion"`), `mode` (`"reference"`, `"interactive"`, `"stylized"`), `width` *(required)*, `height` *(required)*, `region` (`[x0, y0, x1, y1]` true GPU border render), `spp` (`64`), `integrator` (`"megakernel"` / `"wavefront"`), `multiscatter` (`True`), `max_depth`, `rr_start_depth`, `indirect_clamp`, `lighting_aovs` (`False`), `motion_steps` (`0` = auto 8 rigid 2-keyframe SLERP slices, `1` = camera-only, `2..=64`), `clean_spp` (`16`).
  - Optional nested dicts: `adaptive` (`threshold`, `min_spp`), `restir` (`di`, `gi`, `candidates`, `history`, `spatial_radius`, `spatial_samples`), `nrc` (`batch`, `warmup_steps`, `steps_per_spp`, `trust`), `denoise` (`device`, `stage`), `temporal` (`alpha`, `depth_threshold`, `normal_threshold`, `clamp_gamma`), `grade` (`exposure`, `saturation`, `white_balance`, `bloom_*`, `chromatic_aberration`, `contrast`, `vignette_*`, `grain_intensity`, `sharpen`), `lut` (`path` to `.cube`/`.ocio`, `strength`, `log_shaper`, `ocio_display`, `ocio_view`, `ocio_look`), `aerion` (full `TemporalOptions`, `GiOptions`, `anti_aliasing`, `gpu_culling`, `hiz_culling`, `area_light_samples`, `env_diffuse_scale`).
- `Job.latest_gpu_surface() -> dict | None` — Zero-copy macOS viewport handle (`iosurface_id`, `mtl_texture`, `iosurface`, `bytes_per_row`, `width`, `height`, `version`, `samples`) without CPU pixel readback.
- `Job.result() -> dict` — Returns `combined`, AOVs, `light_groups` `(8, H, W, 3)` when lighting AOVs are enabled, and `info`.), and **`aerion`** (`gi`, `screen_space_trace`, `specular_reflections`, `hash_cache`, `ambient_occlusion`, `ao_radius`, `ao_strength`, `temporal`, `jitter`, `max_history`, `atrous_iterations`, `render_scale`, `settle_frames`). Unknown keys raise `ValueError`.
- `Engine.close()` — Cancels active job, joins GPU thread, and frees GPU memory.
- `Job.samples() -> int`, `Job.cancel()`, `Job.done() -> bool`, `Job.wait(timeout=None) -> bool` (releases GIL).
- `Job.latest() -> tuple[int, int, ndarray] | None` — Returns unread `(version, samples, rgba_hw4)` preview frame (`40 ms` cadence for Verion PT, `16 ms` for Aerion).
- `Job.stats() -> dict` — `{"first_frame_s", "clean_s", "edits", "update_s", "gpu_ms"}`.
- `Job.result() -> dict` — Waits for completion and returns one-shot NumPy arrays (`combined`, `normal`, `albedo`, `depth`, `object_id`, `material_id`, `coverage`, `motion`, optional `sample_count`, optional 6 lighting AOVs) plus `info = {"samples", "physical", "denoise_s", "stylize_s"}`.

### 4.4 Working Python Example (Aerion Preview + Verion Reference Round-Trip)

```python
import numpy as np
import verion

scene = verion.Scene.from_gltf("scenes/cornell_box.gltf", working_space="rec709")
engine = verion.Engine(scene)

try:
    # 1. Fast real-time preview with Aerion Hybrid Dynamic GI (macOS Metal)
    if verion.aerion_available():
        job = engine.start({
            "engine": "aerion",
            "mode": "reference",
            "width": 1280,
            "height": 720,
            "spp": 24,
            "aerion": {
                "gi": True,
                "ambient_occlusion": True,
                "temporal": True,
                "render_scale": 0.67,
                "atrous_iterations": 2,
                "settle_frames": 24,
            },
        })
        aerion_res = job.result()
        print("Aerion:", aerion_res["combined"].shape, "physical=", aerion_res["info"]["physical"], "gpu_ms=", job.stats()["gpu_ms"])

    # 2. Edit a material in place and render a physical Verion PT final on the same Engine
    scene.set_material(0, base_color=[0.8, 0.2, 0.2], roughness=0.35)
    pt_job = engine.start({
        "engine": "verion",
        "mode": "reference",
        "width": 1280,
        "height": 720,
        "spp": 64,
        "lighting_aovs": True,
    })
    pt_res = pt_job.result()
    print("Verion PT:", pt_res["combined"].shape, "physical=", pt_res["info"]["physical"])
finally:
    engine.close()
```

---

## 5. C API (`crates/verion-capi`, `include/verion.h`)

`verion-capi` provides a stable C99/C++11 FFI (`cdylib`, `staticlib`, `rlib`) for native DCC plugins (Cinema 4D, Maya) and foreign-language bindings.

### 5.1 Header Generation & ABI Versioning

- **Autogenerated header**: `crates/verion-capi/build.rs` runs `cbindgen` (configured by `cbindgen.toml`) at build time and updates `crates/verion-capi/include/verion.h` only when the generated bytes change. Never edit `verion.h` manually.
- **ABI & capability queries**:
  - `#define VERION_CAPI_ABI_VERSION 1`
  - `uint32_t verion_abi_version(void);` — Host plugins should assert `verion_abi_version() == VERION_CAPI_ABI_VERSION` at load time.
  - `bool verion_aerion_available(void);` — Returns `true` when Aerion Metal is compiled in.
  - `VerionStatus verion_set_oidn_library(const char *path);` — Sets host OIDN dynamic library path.

### 5.2 Lifecycle, Ownership & Error-Handling Pattern

- **Status codes (`VerionStatus`)**: Every fallible function returns `VERION_STATUS_OK (0)`, `INVALID_ARGUMENT (1)`, `NULL_POINTER (2)`, `INDEX_OUT_OF_RANGE (3)`, `IO (4)`, `RUNTIME (5)`, or `ALREADY_TAKEN (6)`.
- **Thread-local error diagnostics**: All FFI entry points execute inside `run_ffi` (`std::panic::catch_unwind` + thread-local `LAST_ERROR`). On any non-OK status, call `const char *verion_last_error(void)` on the same thread for a NUL-terminated UTF-8 message (returns `""` after a successful call).
- **Explicit ownership**: Every `*_create`, `verion_scene_from_gltf`, `verion_engine_start`, `verion_job_take_latest`, and `verion_job_result` call returns an owned opaque pointer that must be freed with its matching `*_destroy` function (passing `NULL` to any `*_destroy` is a safe no-op). Data pointers returned by `VerionLatestView` or `verion_frame_*` remain valid until their owning handle is destroyed.

### 5.3 Opaque Handles & Key Functions (`verion.h`)

| Handle / Group | Key Symbols |
|---|---|
| **POD Defaults** | `verion_render_settings_default(mode, w, h, spp)` (initializes Verion PT, region, motion steps, ReSTIR, NRC, OIDN, Temporal, PostGrade, 3D LUT/OCIO, and Aerion fields), `verion_material_desc_default()`, `verion_light_desc_default(kind)`, `verion_camera_desc_default()`. |
| **`VerionScene`** | `verion_scene_create`, `verion_scene_from_gltf`, `verion_scene_destroy`, `verion_scene_warning_count/at/clear_warnings`, `verion_scene_add/set_mesh`, `verion_scene_add/set_mesh_corners`, `verion_scene_add_image`, `verion_scene_add_hdri`, `verion_scene_add/set_material`, `verion_scene_add/set_instance`, `verion_scene_set_instance_flags`, `verion_scene_set_instance_emitter_spread`, `verion_scene_set_instance_light_group`, `verion_scene_set_instance_light_mask/emit_mask`, `verion_scene_add/set_light`, `verion_scene_set_light_extra`, `verion_scene_set_transparent_background`, `verion_scene_set_env_light_group`, `verion_scene_set_stylization_world`, `verion_scene_set_camera`, `verion_scene_frame_camera`, `verion_scene_set_frame_time`, `verion_scene_advance_frame`, `verion_scene_reset_temporal_history`, `verion_scene_stats`. |
| **`VerionEngine`** | `verion_engine_create(scene, &engine)` (starts GPU worker thread with unified Verion PT + Aerion sync), `verion_engine_start(engine, &settings, interactive, &job)`, `verion_engine_destroy(engine)`. |
| **`VerionJob` & `VerionLatest`** | `verion_job_samples`, `verion_job_cancel`, `verion_job_done`, `verion_job_wait(job, timeout_ms)` (`< 0` waits forever), `verion_job_take_latest(job, &latest)`, `verion_latest_info(latest, &view)`, `verion_latest_destroy`, `verion_job_latest_gpu_surface(job, &handle)` (zero-copy macOS `IOSurface` + `MTLTexture`), `verion_job_stats(job, &stats)`, `verion_job_result(job, &frame)` (one-shot), `verion_job_destroy`. |
| **`VerionFrame` & Cryptomatte** | Metadata: `verion_frame_width`, `height`, `samples`, `physical`, `denoise_seconds`, `stylize_seconds`. Buffer views (NULL when unavailable): `verion_frame_combined`, `normal`, `albedo`, `depth`, `object_id`, `material_id`, `coverage`, `motion`, `sample_count`, `direct_diffuse`, `indirect_diffuse`, `specular`, `transmission`, `emission`, `visibility`, `verion_frame_light_group(frame, 0..8)`; `verion_cryptomatte_hash`, `verion_cryptomatte_layer`; `verion_frame_destroy`. |

### 5.4 Minimal C Plugin Lifecycle Example

```c
#include <assert.h>
#include <stdio.h>
#include "verion.h"

int main(void) {
    assert(verion_abi_version() == VERION_CAPI_ABI_VERSION);

    VerionScene *scene = NULL;
    if (verion_scene_from_gltf("scenes/cornell_box.gltf",
                               VERION_COLOR_SPACE_LINEAR_REC709,
                               &scene) != VERION_STATUS_OK) {
        fprintf(stderr, "load failed: %s\n", verion_last_error());
        return 1;
    }

    VerionEngine *engine = NULL;
    if (verion_engine_create(scene, &engine) != VERION_STATUS_OK) {
        fprintf(stderr, "engine failed: %s\n", verion_last_error());
        verion_scene_destroy(scene);
        return 1;
    }

    VerionRenderSettings cfg =
        verion_render_settings_default(VERION_MODE_REFERENCE, 1280, 720, 32);
    if (verion_aerion_available()) {
        cfg.engine = VERION_BACKEND_ENGINE_AERION;
        cfg.aerion_gi = true;
        cfg.aerion_temporal = true;
        cfg.aerion_render_scale = 0.67f;
    }

    VerionJob *job = NULL;
    VerionFrame *frame = NULL;
    if (verion_engine_start(engine, &cfg, false, &job) == VERION_STATUS_OK &&
        verion_job_result(job, &frame) == VERION_STATUS_OK) {
        const float *rgb = verion_frame_combined(frame);
        printf("Rendered %ux%u (%u samples, physical=%d), px0=(%.3f, %.3f, %.3f)\n",
               verion_frame_width(frame), verion_frame_height(frame),
               verion_frame_samples(frame), (int)verion_frame_physical(frame),
               rgb[0], rgb[1], rgb[2]);
    } else {
        fprintf(stderr, "render failed: %s\n", verion_last_error());
    }

    verion_frame_destroy(frame);
    verion_job_destroy(job);
    verion_engine_destroy(engine);
    verion_scene_destroy(scene);
    return 0;
}
```
