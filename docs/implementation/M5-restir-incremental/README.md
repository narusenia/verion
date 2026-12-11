# M5: Incremental Updates, IPR Editing, and ReSTIR

Goal: Build an interactive preview responsive to live scene edits (incremental update engine and Viewer IPR) and accelerate equal-quality convergence on many-light scenes with ReSTIR.
Dependencies: M1–M4 (path tracer, Wavefront, Adaptive, dual backends). Policies: ADR-0011 / 0014 / 0016 / 0017.

Incremental updates come first because ReSTIR reservoir history must be invalidated whenever lights, materials, or geometry change, requiring fine-grained change tracking upfront.

| # | Item | REQ | Status |
|---|------|-----|--------|
| 1 | Scene change tracking (`Changes`): distinguish Camera, Material, Light, Transform, Mesh Deformation, and geometry additions; record Material edits only when physical `base` changes | REQ-ACC-003 / REQ-CORE-001 | Done (`Scene::take_changes`; unit-tested per change kind) |
| 2 | Split `pack` into per-table functions and add `UpdatePlan` in `verion-gpu` mapping `Changes` to minimal update scopes without altering `pack()` output | REQ-ACC-003 | Done (`pack_geometry`, `pack_emitters`, `pack_instances`, `pack_materials`, `pack_lights`, `UpdatePlan`) |
| 3 | `RayTracingBackend::update` (Metal): swap material/light/emitter/instance buffers in place, rebuild BLAS only for deformed meshes, rebuild TLAS on transform/deformation; geometry additions rebuild tables/AS while reusing pipelines | REQ-ACC-003 | Done (`tests/update.rs`: updated image matches full rebuild bit-for-bit; material/light edits trigger 0 BLAS/TLAS rebuilds, transform rebuilds TLAS only, deformation rebuilds target BLAS + TLAS) |
| 4 | Vulkan `update` following the same `UpdatePlan` | REQ-ACC-003 / REQ-GPU-006 | Done (21 GPU tests pass on RTX 3080 via `mise run test:gpu`, including ported `tests/update.rs`) |
| 5 | Verification: updated image matches full rebuild; editing a Cornell Box wall color propagates indirect light to opposite surfaces (long-range propagation) with zero BLAS rebuilds | REQ-ACC-003 | Done (`tests/update.rs` verifies bit-exact match with rebuild, confirms untouched faces change color, and counts BLAS/TLAS rebuilds via `UpdateReport`) |
| 6 | Viewer IPR: apply material, light, and instance transform edits via `update` and record First Clean Preview (edit to N spp) | REQ-VIEW-003 | Done (Viewer calls `update` instead of `rebuild` and supports moving instances in the Instances panel; timings in table below) |
| 7 | ReSTIR DI (emissive triangles): initial RIS candidates, temporal + spatial neighbor reuse, single winner shadow ray; falls back on specular/refraction/DoF and disallowed in Reference (envmaps keep standard sampling) | REQ-ACC-002 | Done (ADR-0016; `tests/restir.rs`: converges to reference within 3% mean, bit-identical across both integrators, sharp specular surfaces bit-identical with/without ReSTIR. Wired to `render-cli --mode interactive` and Viewer switch) |
| 8 | Vulkan ReSTIR DI (same Slang shaders) | REQ-ACC-002 / REQ-GPU-006 | Done (bindings 19 and 20–25, reservoirs, 1 sample/dispatch; `tests/restir.rs` passes; RTX 3080 convergence times recorded in ADR-0016) |
| 9 | Many-light benchmark scenes and equal-quality convergence measurement (`scripts/eval_restir.sh`) | REQ-ACC-002 / REQ-PERF-001 | Done (`scenes/many_lights*.gltf`; results below and in ADR-0016) |
| 10 | ReSTIR GI (first indirect bounce) | REQ-ACC-002 | Done (ADR-0016; reconnection with Jacobian and visibility check. Tests pass for convergence, integrator parity, and specular fallback. 3–5× equal-error speedup on indirect-dominated interiors) |
| 11 | ReSTIR PT policy decision | REQ-ACC-002 | Decided (ADR-0016: excluded from M5; evaluate alongside M7 NRC measurements. Confirmed update reflected in REQ-ACC-002) |
| 12 | Metrics for reservoir memory and EXR non-physical metadata for ReSTIR | REQ-GPU-004 / REQ-CORE | Done (`restir_bytes`, EXR `verion/restir`; reservoir execution is fused inside shade and counted in `gpu_s`) |

## Incremental Update Benchmarks (2026-11-06, Apple M4 Pro, `update_bench`, 512×384, 4 spp)

`cargo run --release -p verion-gpu-metal --example update_bench -- scene.gltf 4`

| Scene | Edit | Update (s) | Rebuilt BLAS / TLAS | Edit -> 4 spp (s) | Full Rebuild (s) |
|---|---|---|---|---|---|
| scale (5M tris, 4× 4K) | Material | 0.0000 | 0 / No | 0.123 | 0.94 |
| | Light | 0.0000 | 0 / No | 0.001 | |
| | Transform | 0.0003 | 0 / Yes | 0.002 | |
| | Deformation (single 5M-tri mesh) | 0.19 | 1 / Yes | 0.003 | |
| showcase (55k tris) | Material | 0.0000 | 0 / No | 0.014 | 0.014 |
| | Deformation | 0.0023 | 1 / Yes | 0.010 | |

Material edits avoid rebuilding mip chains unless referenced images change (the first prototype rebuilt 4K textures every edit, costing 0.48 s).

## Equal-Quality Convergence Time (2026-11-06, Apple M4 Pro, 512×384, 4096 spp reference)

`sh scripts/eval_restir.sh` — GPU time to match the `mae/mean` error of 128 spp Reference.

| Scene | Reference | ReSTIR DI Only | DI + GI |
|---|---|---|---|
| many_lights (indirect-dominated) | 0.903 s | 0.932 s (0.97×) | 0.184 s (4.90×) |
| many_lights_dark (direct-dominated) | 0.415 s | 0.225 s (1.84×) | 0.222 s (1.87×) |
| cornell_box (1 area light) | 0.610 s | 0.822 s (0.74×) | 0.210 s (2.91×) |
| showcase (HDRI only) | 0.388 s | 0.411 s (0.94×) | 0.436 s (0.89×) |

At high spp, bias and spatial correlation introduce an error floor (ADR-0016). ReSTIR targets fast low-spp convergence; final physical output uses Reference mode.

## Design Decisions

- History invalidates on scene edits (ADR-0017): changing lights, materials, or geometry clears reservoirs and accumulation. Persistent caches are explored in M7 NRC.
- ReSTIR is opt-in and off by default (enabled via `--mode interactive` for DI + GI). Disallowed in Reference mode (REQ-CORE); marks output non-physical because reuse introduces bias.
- Emissive hits found via BSDF sampling remain weighted by the Power Heuristic against light-sampling PDF (ADR-0016; removing them caused fireflies).
- ReSTIR shader code is compiled out when disabled via specialization constant `restirCompiled` (Metal function constant 0) because unused ReSTIR register pressure slowed Megakernel by +10–25% (measured on Vulkan). Separate pipelines are created lazily on demand; Metal regained baseline speed in interleaved checks (`cube` 0.36 s, `scale` 0.48 s).
- Deforming meshes rebuild BLAS rather than refitting, avoiding BVH quality degradation and extra code paths.

## Maintainer Review Items

- Octane equal-quality comparison: planned after Blender integration using the free Blender Octane edition on RTX 3080 under the protocol in REQ-ACC-002 and this README (equal quality definition, bounce count, no denoiser, license compliance).
- Confirmed Metal outputs with ReSTIR disabled remained unchanged across all 48 Metal tests and `mise run bench`.

## Exit Criteria

- [x] Per-change-kind reuse scopes match the table on Metal (verified via `UpdateReport`).
- [x] Long-range indirect-light propagation verified (wall-color update matches full rebuild bit-for-bit and alters untouched faces; ADR-0017).
- [x] Viewer tracks Camera, Material, Light, and Transform edits interactively.
- [x] Equal-quality convergence speedup verified (table above: 1.8–4.9× on many-light or indirect-dominated scenes).
- [x] Specular, refraction, and DoF fall back cleanly (tested).
- [x] Vulkan parity verified (21 GPU tests pass on RTX 3080, equal-quality times measured, benchmark regression resolved).
- [x] ReSTIR-enabled Metal and Vulkan outputs match at high spp (REQ-GPU-007; 512×384, 4096 spp, `--mode interactive`, passing existing thresholds [0.1% channel mean, 0.5% block]: `cornell_box` 0.00% / 0.03% / 75.9 dB, `many_lights` 0.01% / 0.12% / 61.6 dB).
