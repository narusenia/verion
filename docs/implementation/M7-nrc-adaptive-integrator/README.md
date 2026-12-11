# M7: NRC and Adaptive Integrator

Goal: Approximate indirect illumination with a Neural Radiance Cache (NRC) and measure whether equal-quality convergence improves once training and inference overhead are included. If it does not, keep it disabled and record the findings. Then evaluate whether an Adaptive Integrator selecting among Physical PT, ReSTIR, and NRC per region outperforms the best standalone method.
Dependencies: M1–M6 (especially M5 ReSTIR & incremental updates, M3 Wavefront, M4 Vulkan, M6 Blender). Policies: ADR-0001 / 0011 / 0016 / 0017. Requirements: REQ-ACC-004 (NRC), REQ-ACC-006 (Adaptive Integrator, Research).

Because M7 is a research milestone where a negative result is a valid outcome, execution proceeds in strict order: evaluation harness -> design decision -> minimal implementation -> confidence & fallback -> go/no-go evaluation -> Vulkan -> Adaptive Integrator, deferring integration and UI until evaluation completes.

## Prerequisite Before M7: Image-Alpha Cutouts

Carry-over from M6 (scheduled before M7 by maintainer on 2026-11-06) so material layout changes finish before M7 adds new buffers and shaders. Previously neither glTF nor Blender imported texture alpha (Blender warned and rendered foliage/fences/hair cards opaque).

| # | Item | REQ | Status |
|---|------|-----|--------|
| A1 | Add `opacity_texture` to materials, passing image alpha in the red channel of a grayscale image (keeping IR `Image` RGB); expand `MATERIAL_WORDS` to 24 and update packing | REQ-CORE-004 / REQ-CORE-003 | Done |
| A2 | Shaders: sample finest-mip opacity from UV at hit points (`opacityAt`) for stochastic transparency (`shadePath`, `occluded`) and coverage AOV, including shadow rays; shared Slang across Metal & Vulkan (no specialization constant stripping; ~2% cost on non-textured scenes, measured in A5) | REQ-ACC-003 / REQ-GPU-006 | Done |
| A3 | glTF import: map baseColor texture alpha to `BLEND` (opacity) and `MASK` (`alphaCutoff` -> 0 or 1) | REQ-CORE-004 | Done |
| A4 | Blender conversion: wire Principled `Alpha` from image alpha and Verion Surface `Opacity` from Verion Image `Alpha`; remove old warnings | REQ-DCC-003 | Done |
| A5 | Verification: foliage-card Cycles ratio (0.834, identical to opaque), Blender vs. glTF match (ratio 1.0000, correlation 1.00000), Metal benchmark (+2%), and Metal vs. Vulkan parity (Vulkan parity awaiting Windows verification) | REQ-QA / REQ-GPU-007 / REQ-PERF-002 | Partially Done |

## Tasks

| # | Item | REQ | Status |
|---|------|-----|--------|
| 1 | Evaluation harness: add indirect-dominated long-path scenes (interior, Cornell Box variants, multi-material), generate high-spp references, and record baseline equal-quality times for Physical PT and ReSTIR GI plus training time & memory metrics (`scripts/eval_nrc.sh`, 16 seeds with confidence intervals; baselines in ADR-0021) | REQ-ACC-004 / REQ-PERF-001 / REQ-GPU-004 | Done |
| 2 | Architecture decision (ADR): start with custom Slang compute kernels (hash encoding + small MLP); calibrate inputs (position, normal, direction, roughness, albedo), RGB radiance output, and per-frame training budget via a minimal Metal timing spike (`nrc_spike`, ADR-0021) | REQ-ACC-004 | Done |
| 3 | Training paths: trace short paths from a pixel subset with self-training targets from suffix path + cache query; restrict initially to indirect diffuse to preserve Lighting AOVs (`nrc_collect.slang`, unrolled to 4 bounces, ADR-0022) | REQ-ACC-004 | Done |
| 4 | Core cache (Metal): hash encoding + small MLP, per-frame training, path-termination inference in both Megakernel and Wavefront; compiled out via specialization constant `nrcCompiled` when disabled (M5 register lesson); disallowed in Reference mode. Megakernel/Wavefront match verified | REQ-ACC-004 / REQ-CORE-006 | Done |
| 5 | Confidence & fallback: estimate per-region error from validation samples against physical PT and fall back to PT above threshold; always fall back on specular, caustics, refraction, and right after edits (static diffuse eligibility, post-edit discard, tile validation `nrc_validate` with `--nrc-trust`, ADR-0022) | REQ-ACC-004 | Done |
| 6 | Interaction with edits (continuing ADR-0017): Version/Confidence tracking; verify cache update on Cornell Box wall-color change propagates indirect light (`tests/update.rs`). Chose full discard on edit; continual learning deferred to M8 | REQ-ACC-004 / REQ-ACC-003 | Done |
| 7 | Output & metrics: mark EXR non-physical (`verion/nrc`), log train/infer time and network/buffer memory (~9.2 MB total) to ensure fit on smaller VRAM machines | REQ-GPU-004 / REQ-CORE | Done |
| 8 | Go/no-go evaluation: equal-quality time including training/inference, warm-up (~150 ms), post-edit recovery, frame flicker, bias, and detail loss. Results in ADR-0022 (`indoor` 1.55×, `cornell_diffuse` 1.23×, `cornell_box` 1.02×, `many_lights` slower; ReSTIR GI outperformed NRC on all 4 scenes) | REQ-ACC-004 / REQ-PERF-001 / REQ-PERF-005 | Done (go/no-go decided: stop) |
| 9 | Vulkan port (RTX 3080) from the same Slang shaders; CUDA/Tensor paths only if training bottlenecks in Item 8; cross-backend parity (REQ-GPU-007) | REQ-ACC-004 / REQ-GPU-006 / REQ-GPU-007 | Not Done (maintainer decided 2026-11-07 based on Item 8) |
| 10 | ReSTIR PT decision alongside Item 8 measurements (ADR-0016; reflected in REQ-ACC-002) | REQ-ACC-002 | Done (maintainer decided 2026-11-07: defer to M8 alongside Temporal reuse; updated ADR-0016 & REQ-ACC-002) |
| 11 | Minimal Adaptive Integrator choosing Physical PT, ReSTIR, or NRC per tile from variance, roughness, trust, and measured GPU cost (`U(m) = error_reduction / gpu_time`), sharing pixel statistics with Adaptive Sampling (REQ-ACC-007) | REQ-ACC-006 | Not Done (maintainer decided 2026-11-07 based on Item 8) |
| 12 | Adaptive Integrator evaluation vs. best standalone integrator | REQ-ACC-006 / REQ-PERF-001 | Not Done (maintainer decided 2026-11-07 based on Item 8) |
| 13 | UI toggles (Viewer checkbox & Blender "Neural Radiance Cache" panel, default OFF, disabled in Reference, EXR `Verion NRC`) and M1/M2 (non-RT) support decision reflected in `overview.md` | REQ-VIEW / REQ-DCC-001 / REQ-INFRA-006 | Partially Done (maintainer 2026-11-07 requested toggles only; M1/M2 officially marked out of scope in `overview.md`) |

## Design Decisions

- NRC is opt-in and OFF by default; strictly forbidden in Reference mode (REQ-CORE-006); marks output non-physical because it introduces bias.
- Measure before expanding: if Item 8 shows no net gain including training, stop before Item 9 and leave disabled with findings documented (REQ-ACC-004).
- Custom Slang kernels first (decided 2026-11-06): single source across Metal/Vulkan with zero new dependencies. Render Graph (REQ-GPU-008) deferred until CUDA external-semaphore sync is actually needed.
- Cache stores physical radiance while Stylization stays downstream (REQ-ACC-004); NRC replaces indirect diffuse only so Lighting AOV separation stays intact, leaving specular and caustics to physical PT.
- Unbiased control-variate MORT `L0` approach was rejected after a 2026-11-07 Metal GPU spike (`experiments/mort-spike`, `mort_spike`): even an oracle `L0` grid (SH L2 and 8×8 octahedral) achieved only 0.25–0.69× efficiency vs. plain PT (0.42× diffuse-only: -18% variance at ~3× cost), far below ArcheRender's 4× S1 target despite verified unbiasedness (~1.000 mean). Proceeding with biased NRC + non-physical metadata instead.
- Upper-bound benchmark for Item 8: terminating paths at primary hit with `Le + NEE + L0` achieved ~6× efficiency on diffuse Cornell (excluding 4.5 s oracle bake, ~1% bias, 1 seed), setting a rough ceiling for trained NRC.

## Maintainer Review Items

- Item 8 go/no-go: Decided 2026-11-07 — do not continue; retain NRC as an opt-in feature disabled by default.
- Item 10 ReSTIR PT: Decided — moved to M8.
- REQ-ACC-006 (Could, Research): Decided — skipped following Item 8.
- Apple M1/M2 (no hardware RT): Decided — out of scope.
- Octane equal-quality comparison (carried from M5, REQ-ACC-002): aligned with NRC benchmark scenes.
- DELTA (sequence differential estimation + full recomputation from ArcheRender): out of scope for M7; to be planned as a separate milestone once sequence support exists and ArcheRender's CPU S1 experiment passes.

## Exit Criteria

- [ ] Image-alpha cutouts functional (A1–A5 complete on Metal; Vulkan image parity awaiting Windows check).
- [x] Equal-quality convergence including training/inference measured and documented; kept OFF by default (REQ-ACC-004, ADR-0022; gains only on select interiors).
- [x] Specular, caustics, refraction, and post-edit regions fall back to physical PT (REQ-ACC-004; static eligibility, post-edit discard, tile validation in `tests/update.rs`).
- [x] Cache discards and retrains cleanly on edits (ADR-0017; Cornell wall-color edit propagates to floor in `tests/update.rs`).
- [ ] Metal and Vulkan equivalence (REQ-GPU-007): NRC is Metal-only (Vulkan returns unsupported error); Reference mode rejects NRC (done); existing Vulkan parity awaiting Windows verification.
- [x] Adaptive Integrator not built (maintainer decision 2026-11-07; REQ-ACC-006 remains unstarted).
