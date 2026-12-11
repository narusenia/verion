# ADR-0017: Drive Incremental Scene Updates by Change Type and Discard History on Edits

- Status: Accepted
- Date: 2026-11-06

## Context

This covers M5 IPR (REQ-VIEW-003) and the incremental scene update engine (REQ-ACC-003). Through M2, the Viewer rebuilt the entire backend (BLAS, TLAS, all tables, and shader compilation) whenever a single material or light was edited.

## Decision

- **`Scene` tracks changes**: `Scene::take_changes` returns `Changes` since the last call (added geometry, deformed meshes, instances with changed transforms or materials, materials with changed physical parameters, lights, and camera). There is a single consumer. Revision counters are retained for callers that only need comparisons.
- Track material changes only when `base` (physical parameters) changes. Stylization layers do not live on the GPU (they run in a downstream pass) and do not require re-accumulation.
- Mesh deformation means triangle indices and vertex counts are unchanged and only vertex data changed. Any other mesh edit is treated as a geometry change triggering a full rebuild.
- **Single source of truth for update scope**: Keep the update mapping table in one place (`verion-gpu::pack::UpdatePlan`, covered by unit tests). Backends follow this plan:

| Change | Reused | Updated |
|---|---|---|
| Camera | Everything | View |
| Material | BLAS, TLAS, vertex table | Material table, emitters, instance table (texture table only if images changed) |
| Light | BLAS, TLAS, geometry/material tables | Light table, sky, environment map (only if image or scale changed) |
| Instance Transform | All BLAS | Instance table, TLAS, emitters |
| Mesh Deformation | All other BLAS | Vertex table (in-place range overwrite), affected BLAS, TLAS, emitters |
| Geometry Addition | Pipelines | Everything else |
| Resolution | Scene and AS | Accumulation (not a scene update) |

- Rebuild deformed BLAS rather than refitting, avoiding BVH quality degradation and extra branching.
- **Discard history on edits**: Start a fresh accumulation after an update. ReSTIR reservoirs share the accumulation lifetime and reset simultaneously. Because indirect illumination propagates across the scene, invalidating only local caches is inaccurate. Persistent caches (NRC) will be handled in M7 with versions, confidence, and validation samples.
- **Verification**: Assert that an incrementally updated render is bit-identical to a renderer freshly built from the edited scene (`tests/update.rs`). Also verify that changing a wall's color updates indirect lighting on untouched surfaces. Track BLAS and TLAS rebuild counts via `UpdateReport`.

## Measurements

Apple M4 Pro (`update_bench`). On the 5M-triangle scale scene, a full rebuild takes 0.94 s. Incremental updates take ~0 s for material and light edits (the initial implementation rebuilt 4K texture mipmaps every time and took 0.48 s), 0.3 ms for instance transforms, and 0.19 s for deforming a single mesh (BLAS rebuild).

## Consequences

- The Viewer calls `update` instead of `rebuild`, and the Instances panel supports interactive repositioning.
- Vulkan's `update` path will be implemented on Windows following the same `UpdatePlan`.
