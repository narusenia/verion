# M6: Blender Integration

Goal: Enable editing, interactive previewing, and final rendering of real Blender scenes in Verion, including IES, light linking, Cryptomatte, Shadow Catcher, and UDIM.
Dependencies: M1–M5 (especially M5 `update` and Interactive mode). Policies: ADR-0003 / 0009 / 0011 / 0017 / 0018 / 0019.

Execution sequence: connect -> display -> track edits -> add features -> package. Keep the Blender adapter thin so logic lives in the Rust core (reused by Cinema 4D and Maya in M9).

| # | Item | REQ | Status |
|---|------|-----|--------|
| 1 | Prepare Blender runtimes (4.5 LTS and 5.x, capable of running Python via `blender -b`) | — | Done (4.5.15 LTS [Python 3.11.15, numpy 1.26.4] and 5.2.3 LTS [Python 3.13.13, numpy 2.3.4] installed under `~/Applications/Blender/stable/`) |
| 2 | `verion-py` (PyO3, `abi3`): Scene IR builder API accepting meshes, instances, materials, lights, and cameras via numpy; Renderer and Accumulation returning numpy arrays; built with `maturin`. Matches glTF output in standalone Python | REQ-DCC-001 | Done (`crates/verion-py`; single `abi3` wheel runs across Blender 4.5 [numpy 1.26], Blender 5.2 [numpy 2.3], and system Python; verified via `scripts/py_test.sh`, matching glTF importer output) |
| 3 | Add-on skeleton `plugins/blender/`: `RenderEngine` registration, properties (spp, mode, ReSTIR, Adaptive, denoise), native library loading & version checks; isolate 4.5 LTS vs. 5.x API differences in a thin layer | REQ-DCC-001 | Done (`plugins/blender/verion_blender`: RenderEngine, properties, version check in `native.py`, API compatibility in `compat.py`) |
| 4 | Scene sync (Final): extract meshes (triangulation, normals, UVs), instances (transforms, material assignments), camera (sensor fit, shift, DoF), lights (Point / Spot / Sun / Area), and world (color, HDRI, baked procedural Sky Texture) from depsgraph. Match Cycles watt conversions per light type and verify against glTF `render-cli` | REQ-DCC-001 / REQ-CORE-001 | Done (meshes, instances, camera [sensor fit, shift, DoF], all 4 light types, world [color, HDRI, procedural sky baked via Cycles]. Light conversions in `light-units.md`; glTF comparison verified in Item 14) |
| 5 | Material conversion: map Principled BSDF to Base BSDF (color, metallic, roughness, transmission, IOR, emission, coat, sheen, alpha, normal map, images); warn and substitute on unsupported nodes; bake procedural inputs | REQ-DCC-003 | Done (Principled, Diffuse, Glossy, Glass, Emission, Transparent, Mix, images, normal maps, UDIM; constant alpha maps to stochastic `opacity` [including shadow rays]. Procedural Base Color, Roughness, Metallic, and Emission bake via Cycles [`bake_material.py`; UV-less meshes warn and use defaults]. Dispersion exposed via Verion Surface material panel [`surface.py`]. Unsupported nodes warn. Image-alpha cutouts added prior to M7) |
| 6 | Final output: write Combined and AOVs (Lighting AOVs, Depth, Normal, Albedo, SampleCount) to Render Result; progress/cancel, OIDN denoising, EXR non-physical metadata | REQ-DCC-001 / REQ-ACC-001 | Done (Combined + AOVs, progress/cancel, OIDN, EXR non-physical tags, border render region) |
| 7 | Viewport rendering: translate `view_update` into `Changes` -> `update` and draw via `view_draw` in Interactive mode (ReSTIR) on a background thread with GIL released; measure First Clean Preview | REQ-DCC-002 / REQ-VIEW-003 | Done (`Viewport` logic tested headless; `view_draw` verified in macOS Metal and Windows Vulkan Blender 5.2.3 GUIs. Timings in `first-clean-preview.md`. Fixed two Windows GUI bugs: stale engine cyclic references leaking ~4.2 GB VRAM on Rendered -> Solid -> Rendered causing OOM, and silent job error exits. Also added Viewport Denoise [shared Device with Final], 1/4-res camera navigation restoring after 0.3 s idle, and aspect-preserving resize rebuilds; tested in `test_viewport.py`; Windows 4.5 LTS GUI unverified) |
| 8 | Stylization UI: edit Stylization layers (ToonRamp, ShadowPalette, etc.) in Blender converting to the same IR schema as the glTF extension | REQ-DCC-001 / REQ-STY | Done (Material-tab Stylization panel `stylization.py`: hybridSurface, Toon Ramp, Shadow Palette, Rim, Stylized Specular, Outline, MatCap—validated through the exact same native JSON validator as glTF. World-tab virtual key light overrides. `test_stylization.py`. Implemented as panels rather than Cycles shader nodes; see Design Decisions) |
| 9 | IES and light linking: `.ies` profiles for Spot/Point lights; per-light instance inclusion masks (TLAS masks) preserving NEE and MIS | REQ-CORE-004 / REQ-DCC-001 | Done (LM-63 Type C IES along Blender `-Z` for Point/Spot; receiver-collection light linking for Point, Spot, and Area lights [up to 31 linked lights]. Calibrated against Cycles [1 cd = 0.0707× intensity]: IES ratio 0.965 [block correlation 0.9996], linking matches. Area light linking filters both BSDF hits and NEE using previous-bounce `prevInst` and emitter group; blocker linking unsupported with warning. `test_light_extras.py`) |
| 10 | Cryptomatte: export spec-compliant hashed Object, Material, and Asset IDs to Render Result and EXR with manifest | REQ-DCC-001 | Done (`cryptomatte.py`; verified against reference hash vectors and EXR output in `test_final.py`) |
| 11 | Shadow Catcher and alpha compositing | REQ-DCC-001 | Done (Film Transparent outputs 16-ray stratified coverage alpha [weighted by opacity] with black sky; Shadow Catcher outputs black + shadow opacity via Visibility AOV. `test_alpha.py`) |
| 12 | UDIM and tiled textures | REQ-IO-004 | Done (packs UDIM tiles into a single atlas; `test_udim.py`) |
| 13 | Toon banding under environment-only lighting: extract virtual key light from HDRI (ADR-0020) with direction/strength/disable overrides and 1 shadow ray (disabled on uniform sky) | REQ-STY | Done (ADR-0020; `pack::virtual_light`, light kind 3, slot 3; physical beauty unchanged. Overrides in Scene IR, Python, and Blender World tab; glTF extension addition deferred per ADR-0020) |
| 14 | Cross-DCC consistency: Blender path and glTF path agree within thresholds; log Cycles comparisons as reference | REQ-QA | Done (`test_consistency.py`: pixel-exact match between Blender and glTF paths; Cycles reference ratios logged in `consistency.md`) |
| 15 | Packaging: add-on zip for macOS Apple Silicon and Windows x64 bundling native binaries and licenses (ADR-0018) with GUI GPU OIDN selection | REQ-INFRA-003 | Done (`scripts/package_blender.sh` builds extension zip with `abi3` wheel; verified clean-profile install & render on Blender 4.5 and 5.2 on macOS and Windows [Item 16]. Reuses Blender's bundled OIDN [ADR-0018 addendum] with Metal/CUDA/HIP device selector. Placeholder license metadata awaits ADR-0004 before public release) |
| 16 | Windows (Vulkan) verification: confirm Items 4–7 match Metal across Blender 5.x and 4.5 LTS | REQ-GPU-007 | Done (Windows RTX 3080 Vulkan passed `mise run check`, `shaders:check`, `test:gpu`, `py_test.sh`, `blender_test.sh`, and `package_blender.sh` on both Blender 5.2.3 LTS and 4.5.7 LTS. Cross-backend `test_consistency.py` parity: mean ratio 1.0000, block correlation 1.00000, max pixel diff <= 0.001 [`consistency.md`]) |
| 17 | Dedicated Verion Material Node Tree: `Verion Surface`, `Verion Image`, `Verion Output`, and Stylization layer nodes (Hybrid Surface, Toon Ramp, Shadow Palette, Rim Light, Stylized Specular, Outline Style, MatCap) replacing Blender nodes when linked to a material | REQ-DCC-003 | Done (separate `VerionNodeTree` type ignored by Cycles/EEVEE [`nodes.py`]; matches Principled BSDF image output and pushes live edits to viewport [`test_nodes.py`], verified in macOS & Windows GUIs. Stylization nodes pass Surface sockets and share `VerionStyle` JSON with panels, overriding panels when attached; GUI pass for Stylization nodes pending) |

## Design Decisions

- In-process Rust core via PyO3 (`abi3` single extension supporting Blender 4.5 LTS and 5.x, ADR-0019).
- Thin adapter reading Blender data and presenting images while keeping logic in Rust; builds Scene IR directly without round-tripping through glTF (glTF used only for consistency verification).
- Initial image transfer uses CPU buffers; GPU texture sharing deferred unless First Clean Preview measurements warrant it.
- Light watt conversions match Cycles; procedural skies bake to HDRIs; environment-only toon shading derives a virtual key light from the HDRI (ADR-0019, ADR-0020).
- Reuses Blender's bundled OIDN instead of bundling another copy in the add-on; GPU denoising selects Metal/CUDA/HIP via Device option. Standalone CLI/Viewer distribution retains ADR-0018 CPU bundling (ADR-0018 addendum approved).
- Dev machines run Blender 4.5.15 LTS (Python 3.11, numpy 1.26) and 5.2.3 LTS (Python 3.13, numpy 2.3); `numpy` crate compatibility across both ABIs confirmed in Item 2.
- Stylization editing uses Material/World property panels rather than custom Cycles shader nodes (which suffer heavy version churn and fragile serialization across Blender releases). Item 17's dedicated `VerionNodeTree` is an isolated tree type outside Cycles that shares `VerionStyle` properties and JSON with panels, overriding panels when assigned. Splitting it into a separate `verion-nodes` add-on is deferred until mature.
- New dependencies approved by maintainer: PyO3, maturin, and `numpy` crate only; any others require explicit review.

## Maintainer Review Items

- Extension manifest license field (currently placeholder Apache-2.0, pending ADR-0004) and light-linking blockers (currently unsupported with warning), noted during the 2026-11-06 M6 device checks.

## Decided (2026-11-06, Maintainer)

- Defer adding virtual key light overrides to the glTF extension; design as a scene-level extension if CLI/Viewer need it later (ADR-0020).
- Implement image-alpha cutouts (foliage, fences) immediately before M7 (`M7-nrc-adaptive-integrator/README.md`).
- Approved ADR-0018 addendum (use Blender's bundled OIDN).
- Run Octane comparison after M6 using the free Blender Octane edition (carried over from M5, REQ-ACC-002).

## Exit Criteria

- [x] Edit, preview, and final-render real scenes in Blender (REQ-DCC-001) — editing, Final, and viewport (`view_draw`) verified.
- [x] First Clean Preview after edits measured and recorded (REQ-DCC-002).
- [x] Principled BSDF converts cleanly, warning and falling back on unsupported nodes (REQ-DCC-003).
- [x] Stylization layers editable inside Blender (panels and dedicated Verion node tree).
- [x] IES, light linking, Cryptomatte, Shadow Catcher, and UDIM working.
- [x] Blender path and glTF path match within thresholds.
- [x] Runs on Blender 4.5 LTS and 5.x across Metal and Vulkan — Metal/Vulkan parity mean ratio 1.0000, block correlation 1.00000 (`consistency.md`).
