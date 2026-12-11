# Aerion A6: DCC Integration & Verion Round-Trip Workflow

Goal: Deliver **real-time Aerion viewport/IPR rendering inside Blender (60 FPS Aerion during interactive edits -> seamless handoff to Verion Reference/Stylized when idle or on F12 final render)** and **unified Verion/Aerion control via the C API (`verion-capi`) for Cinema 4D, Maya, and other DCCs**.

Prerequisites: Aerion A0–A4 complete (`aerion-core`, `aerion-metal`, `shaders/aerion/*`); Verion M6 (Blender integration) and M8 (Temporal / Motion Blur) complete.

## Architecture (Round-Trip Workflow)

```mermaid
flowchart LR
    S["verion_scene::Scene"] -->|"take_changes + merge"| VP["verion_pending"]
    S -->|"take_changes + merge"| AP["aerion_pending"]
    AP -->|"Interactive Edits 60 FPS"| AE["AerionRenderer: V-Buf + RT + GI + SVGF"]
    VP -->|"Idle Auto-Handoff / F12 Final"| VE["Verion Session: PT Reference / Stylized"]
    AE --> OUT["Blender Viewport / C API Frame"]
    VE --> OUT
```

## Tasks

| # | Phase | Item | Status |
|---|---|---|---|
| 1 | A6 | Shared-scene dual incremental sync via `verion_scene::Changes::merge` and `verion_render::Session::apply_changes` | Done |
| 2 | A6 | Integrate Aerion into `verion-py` (`engine="aerion"`, `aerion={...}`, `aerion_available()`, round-trip Aerion <-> Verion switching on one `Engine`, verified in `test_render.py`) | Done |
| 3 | A6 | Integrate unified Aerion controls into `verion-capi` (`VerionBackendEngine`, extended `VerionRenderSettings`, `verion_aerion_available()`, updated `verion.h`, round-trip tests in `capi.rs`) | Done |
| 4 | A6 | Blender add-on integration (`viewport_engine`: `AUTO` / `AERION` / `VERION`, automatic idle handoff to Verion, Aerion GI/SVGF/GTAO UI, status-bar GPU time readout, F12 final switch to Verion, live tests on Blender 4.5 / 5.2) | Done |
| 5 | A6 | Camera DoF (Aerion adaptive Vogel-disk thin-lens Bokeh DoF synced with Blender camera view), cinematic post-processing (Contrast, Vignette, Film Grain, Sharpen), screen-space Motion Blur, and Aerion FXAA 3.11 | Done |
| 6 | A6 | Production scene quality pass (benchmarked directly against EEVEE / Cycles on `splash32.blend`): fast NumPy node evaluation (`ColorRamp`, `Mix`, `Math` Alpha, etc.), `ShaderNodeBump` & 3D vertex displacement, automatic `Generated`/`Mapping` UV synthesis, native SSS (`subsurface`, `subsurface_radius`), sunlit Beer-Lambert water volume absorption, Aerion multi-layer transparency, continuous-alpha GI, and short-range multi-bounce GTAO | Done |

## Exit Criteria

- [x] `verion-py` round-trips cleanly between real-time Aerion and Verion Reference / Stylized on a single `verion.Engine` with incremental updates (`scripts/py_test.sh` passes 10/10 across Python 3.12, Blender 4.5.15 LTS, and Blender 5.2.3 LTS).
- [x] `verion-capi` runs Aerion and Verion Reference round-trips via C ABI with proper `physical` metadata separation (Aerion = `false`, Verion Reference = `true`; `cargo test -p verion-capi` passes).
- [x] Blender 4.5 LTS and 5.2 execute `AUTO` (Aerion while interacting -> Verion PT handoff when idle), `AERION` (continuous real-time GI), and F12 final renders (Verion PT) without artifacts (`scripts/blender_test.sh` passes).
- [x] Official Blender 3.2 splash scene (1.8M polygons, cloud/bird/wake alpha cards, displaced glacier, snow SSS, water volume) converts with 0 warnings and achieves look quality matching or exceeding EEVEE / Cycles GPU baselines in both Verion PT and Aerion.
