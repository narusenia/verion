# ADR-0023: Foundation for Time, Animation, and Frame-Sequence Evaluation, Plus Extended History Invalidation Rules

- Status: Accepted
- Date: 2026-12-10

## Context

Supporting temporal reuse, motion blur, and outline stabilization for animation in M8 (REQ-ACC-005, REQ-QA-003) requires adding time and previous-frame state to Scene IR, along with an evaluation scene, frame-sequence output, and a baseline measurement (no temporal history, OIDN only) to quantify improvements.

## Decision

### 1. Time and Previous-Frame State in Scene IR (`verion-scene`)

- Add `FrameTime { frame, time, shutter_open, shutter_close }` to `Scene` (defaulting to a still frame: `frame = 0, time = 0.0, shutter = [0.0, 0.0]`).
- `Scene::advance_frame(next: FrameTime)` snapshots the current `frame_time`, `Camera`, and every `Instance` `Transform` into `PrevFrame` before advancing `frame_time`. On camera cuts or discontinuous seeks, `Scene::reset_temporal_history()` discards previous-frame state.
- Expose `set_frame_time`, `advance_frame`, and `reset_temporal_history` consistently in both Python (`verion-py`) and C ABI (`verion-capi`) from the start so Blender sequence sync and future DCC plug-ins share the exact same contract.

### 2. Extended History Invalidation Rules (Extending ADR-0017)

- Refine ADR-0017's "discard history on edits" policy for animation by separating changes that can be temporally reprojected from changes that invalidate history.
- Add `instance_materials: bool` (material reassignment on an instance) to `Changes` and define `Changes::temporal_reprojectable(&self) -> bool`:
  - **Reprojectable (`true`)**: changes limited to `camera`, `instances` (transform changes only), and `deformed` (vertex deformations preserving vertex count and topology).
  - **History-invalidating (`false`)**: `geometry` (added geometry or topology changes), `instance_materials`, `materials` (physical material edits), and `lights` (light or environment edits).

### 3. Animation Entry Points

- **glTF `animations`** (`verion-render-io`): Add `animation: Option<SceneAnimation>` to `Import`, supporting node TRS (`translation` / `rotation` / `scale` with `Step` / `Linear` / `CubicSpline` interpolation), morph target `weights` vertex deformation, and animated camera/light nodes. `SceneAnimation::apply(&mut scene, time)` invokes `Scene::set_*` only on changed elements so the existing incremental update path (`Changes`) works unchanged.
- **Sequence output** (`render-cli`): Add `--frames START..END`, `--fps`, `--time`, and `--shutter` to render frame sequences to EXR while reusing a single `Renderer` and `Denoiser` with per-frame incremental updates.

### 4. Temporal Stability Metrics and Baseline (M8 Item 1)

- Build an evaluation scene (`scripts/gen_video_scene.py`) combining camera motion, rigid-body motion and rotation (metallic sphere and toon sphere), a moving point light, and character-like morph-target deformation (toon pillar with outlines).
- In the evaluation tool (`crates/verion-render-io/examples/video_eval.rs`, `scripts/eval_video.sh`), compute `flicker_rms`: the luminance RMS of the difference between consecutive-frame deltas of the test render and a high-spp reference, $\Delta_{\text{test},t} - \Delta_{\text{ref},t}$ across frames $(t-1, t)$. Subtracting true scene motion isolates pure noise, line jitter, and toon-boundary flicker. Partition pixels using reference spatial gradients to report edge (`edge_flicker`) and flat (`flat_flicker`) regions separately.

## Baseline Measurements (No Temporal History, OIDN Only)

Apple M4 Pro, 512x384, 8 frames (24 fps), 16 spp vs. 256 spp reference (`sh scripts/eval_video.sh`):

| Mode / Condition | `spatial_mae` | `flicker_rms` | `rel_flicker` | `edge_flicker` | `flat_flicker` |
|---|---:|---:|---:|---:|---:|
| Reference / Raw (16 spp) | 0.0903 | 0.21391 | 0.6939 | 0.30104 | 0.20840 |
| Reference / OIDN only (16 spp) | 0.0337 | 0.06202 | 0.2012 | 0.16602 | 0.05116 |
| Stylized / Raw (16 spp) | 0.0780 | 0.21357 | 0.6014 | 0.27313 | 0.20910 |
| Stylized / OIDN Input (16 spp) | 0.0288 | 0.06187 | 0.1742 | 0.14571 | 0.05191 |
| Stylized / OIDN Output (16 spp) | 0.0297 | 0.06210 | 0.1749 | 0.14991 | 0.05143 |

OIDN alone cuts flat-region flicker (`flat_flicker`) by roughly 4x, whereas edge regions containing outlines and toon boundaries (`edge_flicker`) retain roughly 3x the flicker of flat regions (`0.146–0.166`). M8's Motion Vectors (item 3), temporal reuse (item 4), and outline stabilization (item 10) target beating these baseline numbers.
