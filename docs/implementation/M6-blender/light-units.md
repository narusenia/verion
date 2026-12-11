# Light Units (Blender Watts vs. Verion Intensity)

Verified analytically and against Cycles via `plugins/blender/tests/test_light_units.py` (illuminating a white diffuse plane with each light type and comparing center pixels).

| Light | Blender Value | Verion IR | Basis |
|---|---|---|---|
| Point | Power P [W] | Radiant intensity `I = P / (4 * pi)` | Cycles pixel = `(albedo / pi) * I / d^2` (matches 1.2662 at P=1000, d=4) |
| Spot | Power P [W] | Same (cone masks point light without focusing energy) | Matches Point |
| Sun | Strength E [W/m²] | Irradiance E (1:1) | Matches `0.7638 = (0.8 / pi) * 3` at strength 3 |
| Area | Power P [W], Area A | Surface radiance `L = P / (pi * A)` | Total hemispherical flux equals P; matches for square, rectangle, and disk |

Across all types, `Verion / Cycles = 0.972–0.974`. This ~2.7% offset comes from BSDF formulation (Verion layers dielectric specular over diffuse) rather than light units, matching direct Cycles Diffuse BSDF checks (unit errors would differ by > 3×).

## BSDF Differences (Reference, Item 14)

- Rough dielectric diffuse is darker in Verion at grazing angles: ~9% on a floor viewed at 17° elevation, 2–3% overhead.
- Full-scene mean ratios (`Verion / Cycles`) including floor bounce fall in 0.84–0.91 (rough dielectric 0.86, metal 0.90, emission 0.91).
- Glass spheres differ in refraction handling (block correlation 0.84: Cycles blends an inverted horizon inside the sphere while Verion preserves it). This is core Verion BSDF behavior and is intentionally left untouched by the adapter.
