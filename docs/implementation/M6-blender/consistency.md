# Cross-DCC Consistency and Cycles Comparison (Item 14)

Measured 2026-11-06 on Blender 5.2.3 LTS (same trend on 4.5.15 LTS), Metal. Reproducible via `scripts/blender_test.sh`.

## Blender Path vs. glTF Path (Pass/Fail Gate)

`plugins/blender/tests/test_consistency.py` renders an identical scene (floor, diffuse sphere, metal sphere, Sun, Point) directly through the Blender add-on and compares it against `render-cli` loading the geometry/materials/camera written by Blender's glTF exporter plus `KHR_lights_punctual` using the same light conversion.

| Metric | Result | Threshold |
|---|---|---|
| Mean ratio | 1.0000 | 0.97–1.03 |
| 4×4 block correlation | 1.00000 | > 0.995 |
| Max block diff (fraction of max) | 0.0001 | — |

Because both paths use the same RNG stream, identical conversion produces pixel-exact images; any drift indicates a regression in either the add-on converter or the glTF importer.

## Metal vs. Vulkan Image Equivalence (Item 16, REQ-GPU-007)

The `test_consistency.py` scene (128×96, 96 spp) was rendered on macOS (Metal, Blender 5.2.3 LTS) and Windows (RTX 3080, Vulkan; 5 runs across Blender 5.2.3 LTS and 4.5 LTS) and compared via `verion.read_image` for both Blender (`blender.exr`) and glTF (`cli.exr`) paths.

| Image | Vulkan / Metal Mean Ratio | Block Correlation | Max Pixel Diff | Mean Pixel Diff |
|---|---|---|---|---|
| Blender path | 1.0000 | 1.00000 | 0.0007 | ~1e-7 |
| glTF path | 1.0000 | 1.00000 | 0.0010 | ~1e-7 |

Identical across all 5 Windows runs, comfortably exceeding targets (mean ratio 0.99–1.01, block correlation >= 0.999). Roughly one quarter of pixels are bit-identical, with the rest within floating-point rounding tolerances.

## Cycles Comparison (Reference Only)

All ratios are `Verion / Cycles`. Matching Cycles exactly is not a goal; these numbers detect conversion mistakes (gated by per-test tolerances).

| Case | Mean Ratio | Block Correlation | Notes |
|---|---|---|---|
| Lights (Point, Spot, Sun, 3 Area shapes) | 0.972–0.974 | — | Measured on diffuse white floor; conversions in `light-units.md` |
| IES (downward narrow beam) | 0.965 | 0.9996 | Calibrated at 1 cd = 0.0707× light intensity |
| Light linking (Point) | Left 0.131 / Right 0.006 (matches Cycles) | — | Unlinked sphere stays dark |
| Light linking (Area) | Verion 0.466 / 0.018, Cycles 0.455 / 0.021 | — | Same |
| Diffuse / rough dielectric | 0.858 | 0.9886 | |
| Glossy dielectric | 0.888 | 0.9892 | |
| Rough metal | 0.899 | 0.9971 | |
| Mirror | 0.901 | 0.9677 | |
| Emission | 0.911 | 0.9828 | |
| Glass | 0.902 | 0.8391 | Solid sphere refraction differs, altering horizon appearance |
| UV-textured cube | 0.839 | 0.9893 | |
| Baked procedural (Checker & Math) | 0.861 | 0.9841 | |
| UDIM (2 tiles) | Color ratio ~0.96 | — | |
| Image-alpha cutout cube | 0.834 | 0.9913 | Matches opaque cube (0.839); no cutout-specific drift |

Material averages sit 10–15% darker than Cycles. Earlier measurements showed pure BSDF differences of ~2.7% at normal incidence and ~9% at grazing angles (Cycles Principled layers dielectric diffuse and specular via Fresnel with multi-scattering), compounded in full scenes by floor bounce differences (exact breakdown not isolated). Conversion bugs would surface in the Blender vs. glTF gate above, which matches exactly. Octane comparisons follow M6 (REQ-ACC-002).
