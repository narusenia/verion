# glTF Extension: `VERION_materials_stylization`

A glTF 2.0 extension that attaches Stylization settings to materials (REQ-IO-002). It imports into the `Stylization Layers` section of the Material IR (ADR-0003, ADR-0008). The machine-readable schema is defined in [JSON Schema](schemas/VERION_materials_stylization.schema.json).

## Placement and Declaration

- Placed under a material's `extensions.VERION_materials_stylization`.
- Files using this extension MUST declare it in `extensionsUsed`. Do NOT add it to `extensionsRequired` (implementations unaware of the extension can fall back to standard PBR rendering).
- Materials without this extension behave as standard PBR with an empty Stylization layer list.

## Properties

All top-level properties are optional.

### `hybridSurface` (REQ-STY-001)

Per-component blend between physical and stylized shading. `0` is fully physical; `1` is fully stylized/toon. Omitted components default to `0`.

| Property | Type | Range | Default |
|---|---|---|---|
| `diffuse` | number | 0–1 | 0 |
| `specular` | number | 0–1 | 0 |
| `gi` | number | 0–1 | 0 |
| `shadow` | number | 0–1 | 0 |
| `outline` | number | 0–1 | 0 |
| `reflection` | number | 0–1 | 0 |

`reflection` controls how much indirect specular (mirror/environment reflections) is suppressed: `0` preserves full reflections, `1` suppresses them completely. While `specular` governs only direct-light highlights, reflections are controlled independently via `reflection`.

Omitting `hybridSurface` altogether is equivalent to setting all components to `0`.

### `toonRamp` (REQ-STY-002)

Quantizes light contribution into discrete bands. The number of bands is `thresholds.length + 1`, ordered from darkest to brightest.

| Property | Type | Description |
|---|---|---|
| `thresholds` | array of number | Band boundary values. Each element is in 0–1 and strictly increasing. An empty array defines a single band. |
| `feather` | number (0–1, default 0) | Transition softness width at each boundary. `0` produces a hard step. |
| `palette` | array of number[3] | Per-band linear RGB multiplier. Length MUST equal `thresholds.length + 1`. All components must be finite and >= 0. |
| `lightWrap` | number (0–1, default 0) | Amount of light wrapping past the terminator boundary. |

- Both `thresholds` and `palette` are required.
- The ramp response value evaluated against `thresholds` is per-light `cos(theta) * visibility` (in 0–1), independent of light intensity. Increasing light power does not shift band boundaries, and shadowed lights fall into the darkest band. Each light is quantized individually and summed.
- Point, directional, and spot lights are handled per light; area lights (emissive meshes) and environment lighting are grouped into a single shared slot. The grouped response is a contribution-weighted sample average, softening area-light boundaries. When 4 or more point/directional/spot lights exist, the 3rd and weaker lights share a slot (`LIGHT_SLOTS`).

### `shadowPalette` (REQ-STY-003)

Color grading applied to shadowed regions. Direct and indirect shadows are configured independently. Omitted blocks or fields apply no adjustment.

| Property | Type | Description |
|---|---|---|
| `direct` | object | Color grading for direct diffuse shadows |
| `indirect` | object | Color grading for indirect diffuse (fill/bounce light in shadows) |

`direct` and `indirect` share the same schema; every field is optional:

| Property | Type | Range | Default |
|---|---|---|---|
| `hueShift` | number | -180 to 180 (degrees) | 0 |
| `saturation` | number | >= 0 (saturation multiplier) | 1 |
| `value` | number | >= 0 (value/brightness multiplier) | 1 |

### `rimLight` (REQ-STY-005)

Edge highlight appearing near silhouette grazing angles. Non-physical; color and intensity do not depend on light power.

| Property | Type | Range | Default | Description |
|---|---|---|---|---|
| `color` | number[3] | finite, >= 0 per channel | [1, 1, 1] | Rim color (linear Rec.709) |
| `width` | number | 0–1 | 0.3 | Width of the rim band |
| `feather` | number | 0–1 | 0.05 | Softness width at the band edge |
| `followLight` | number | 0–1 | 1 | `0` wraps the entire silhouette; `1` restricts rim to the lit side |
| `strength` | number | finite, >= 0 | 1 | Additive intensity; `0` disables the layer |
| `depthWidth` | number | 0–16 (pixels) | 0 | Optional screen-space depth-offset anime rim width along the view-projected surface normal (`0` disables) |
| `depthThreshold` | number | 0–1 | 0.05 | Relative depth difference threshold triggering the depth-offset rim |

- All properties are optional; including an empty `rimLight` object enables the rim with defaults.
- Independent of `hybridSurface` (`strength` directly controls intensity).

### `stylizedSpecular` (REQ-STY-004)

Replaces physical specular highlights with per-light stylized shapes (band, ellipse, or textured brush). Non-physical.

| Property | Type | Range | Default | Description |
|---|---|---|---|---|
| `shape` | string | `"band"`, `"ellipse"`, `"texture"` | `"band"` | Shape mode. Any other value is an import error. |
| `stretch` | number | 0.1–10 | 2 | Aspect ratio (major / minor axis) for `"ellipse"` |
| `angle` | number | -180 to 180 (degrees) | 0 | Orientation of `"ellipse"` major axis or `"texture"` image, counter-clockwise from screen right |
| `texture` | textureInfo | `index` required (`texCoord` ignored) | none | Hand-painted highlight shape image for `"texture"` mode (sRGB, converted to working color space) |
| `size` | number | 0–1 | 0.05 | Highlight radius; covers `1 - N·H <= size` |
| `feather` | number | 0–1 | 0.02 | Softness width at the edge |
| `color` | number[3] | finite, >= 0 per channel | [1, 1, 1] | Highlight color (linear Rec.709) |
| `strength` | number | finite, >= 0 | 1 | Highlight intensity (independent of light power) |
| `ramp` | object | same schema as `toonRamp` | none | Multi-band highlight (e.g., core + halo); omitting produces a single band |

- All properties are optional. Takes effect only when `hybridSurface.specular > 0`.
- Shape evaluation: `"band"` evaluates `1 - N·H`. `"ellipse"` and `"texture"` project the half-vector `H` onto the surface tangent frame aligned with screen right and screen up to obtain `(x, y)` (near the center, `0.5 * (x² + y²) ≈ 1 - N·H`). `"ellipse"` rotates `(x, y)` by `angle` and uses `0.5 * ((x / stretch)² + y²)` in place of `1 - N·H` (`size`, `feather`, and `ramp` work identically).
- `"texture"` centers the image so its width matches the diameter of the circular band (`size`), rotated by `angle`. The image color directly supplies the highlight (0 outside image bounds); `feather` and `ramp` do not apply. If the image is unavailable, a warning is emitted and the layer is ignored.
- When `ramp` is present, it replaces the single band. Its response is `clamp(1 - (1 - N·H) / size, 0, 1)` (1 at the highlight center, 0 at the `size` boundary), with `thresholds` evaluated against this value. `palette` multiplies the highlight color, where `palette[0]` is the exterior value (typically `[0, 0, 0]`). `feather` and `lightWrap` behave as in `toonRamp`, while `size` defines the response extent.

### `outlineStyle` (REQ-STY-009, M8 Item 10)

Draws contour and crease lines around objects. Non-physical; computed in screen space during PostProcess using neighbor pixels.

| Property | Type | Range | Default | Description |
|---|---|---|---|---|
| `color` | number[3] | finite, >= 0 per channel | [0, 0, 0] | Line color (linear Rec.709) |
| `width` | number | 1–8 (pixels) | 2 | Stroke thickness, extending inward from object boundaries |
| `depthThreshold` | number | 0–1 | 0.05 | Relative depth difference threshold for silhouette detection |
| `creaseAngle` | number | 0–180 (degrees) | 45 | Normal angle difference threshold for interior creases |
| `smoothness` | number | 0–1 | 0.5 | Continuous ramp width for thresholds/radius plus 4×4 coverage sub-pixel interpolation (`0` is binary; suppresses temporal flicker) |
| `distanceFade` | number | >= 0 | 0 | Reference distance at which line width begins to attenuate (`0` disables; beyond this distance width scales as `distanceFade / depth`, fading opacity below 1 px) |
| `widthMask` | textureInfo | `index` required (linear) | none | UV-mapped grayscale multiplier for line width (red channel 0–1) |
| `materialBoundary` | boolean | true / false | false | Draws single-sided ink lines along boundaries between different materials even at equal depth and smooth normals |

- All properties are optional. Line opacity is controlled by `hybridSurface.outline` (`0` = no outline, `1` = full opacity). Defining `outlineStyle` has no effect while `hybridSurface.outline == 0`.

### `faceShadow` (REQ-STY-009, M8 Item 11)

Signed Distance Field (SDF) facial shadow controller. Compares light azimuth against an SDF value to replace direct diffuse shading, preventing facial shadow artifacts as the camera, lights, or head move. Non-physical.

| Property | Type | Range | Default | Description |
|---|---|---|---|---|
| `sdfTexture` | textureInfo | `index` required (linear) | none | 2D grayscale SDF map (authored for `+right` lighting; red channel 0–1). When omitted, falls back to mesh vertex attribute `_VERION_FACE_SDF` (`verion_face_sdf` in Blender). |
| `forward` | number[3] | finite, non-zero | [0, 0, 1] | Face forward axis in object space (transformed to world space via instance transform) |
| `right` | number[3] | finite, non-parallel to `forward` | [1, 0, 0] | Face right axis in object space |
| `shadowColor` | number[3] | finite, >= 0 per channel | [0.5, 0.45, 0.5] | Shadow multiplier color (linear Rec.709) |
| `feather` | number | 0–1 | 0.05 | Softness width at the SDF threshold |
| `offset` | number | -1 to 1 | 0 | Threshold offset (positive expands the shadow) |
| `strength` | number | 0–1 | 1 | Blend strength (multiplied by `hybridSurface.diffuse`) |
| `flip` | boolean | true / false | false | Inverts left/right azimuth evaluation |

### `hairHighlight` (REQ-STY-009, M8 Item 11)

Kajiya-Kay anisotropic hair highlight ("angel ring") using hair-flow tangents derived from UV `+V`. Replaces direct specular blended by `hybridSurface.specular`. Non-physical.

| Property | Type | Range | Default | Description |
|---|---|---|---|---|
| `color` | number[3] | finite, >= 0 per channel | [1, 1, 1] | Primary highlight color (linear Rec.709) |
| `strength` | number | finite, >= 0 | 1 | Primary highlight intensity |
| `size` | number | 0–1 | 0.05 | Band width against `1 - sin(T, H)` |
| `feather` | number | 0–1 | 0.02 | Softness width at the band edge |
| `shift` | number | -1 to 1 | 0 | Tangent shift along the normal for the primary highlight |
| `shiftTexture` | textureInfo | `index` required (linear) | none | Grayscale strand shift map (centered at 0.5) |
| `shiftScale` | number | 0–2 | 0.2 | Amplitude of `shiftTexture` |
| `angle` | number | -180 to 180 (degrees) | 0 | Hair-flow rotation angle in the tangent plane (`0` aligns with UV `+V`) |
| `secondaryColor` | number[3] | finite, >= 0 per channel | [0.8, 0.7, 0.6] | Secondary highlight color (linear Rec.709) |
| `secondaryStrength` | number | finite, >= 0 | 0 | Secondary highlight intensity (`0` disables) |
| `secondaryShift` | number | -1 to 1 | 0.15 | Tangent shift for the secondary highlight |

### `matcap` (REQ-STY-012)

Samples a square sphere-capture image using view-space normals to replace diffuse and specular shading. Light-independent and non-physical.

| Property | Type | Range | Default | Description |
|---|---|---|---|---|
| `texture` | textureInfo | `index` required (`texCoord` ignored) | none | Square front-facing MatCap sphere image (sRGB, converted to working color space) |
| `strength` | number | 0–1 | 1 | Blend against physical shading (`0` = physical, `1` = full MatCap) |
| `albedo` | number | 0–1 | 0 | Degree to multiply the MatCap color by the material base color |

- Sampled with view-space normal `n = (N·right, N·up)` from the Normal AOV (including normal maps): `u = 0.5 + 0.5 * n_x`, `v = 0.5 - 0.5 * n_y` (image top is `+y`), bilinearly filtered.
- Replaces diffuse (direct and indirect) and specular (direct and reflections) while preserving emission, transmission, rim light, and outlines: `physical + (matcap - physical) * strength`.
- Layers execute in declaration order. Independent of `hybridSurface`; disabled in Reference mode.
- Future extension (separate diffuse/specular MatCaps): adding an optional `specularTexture` will restrict `texture` to diffuse only and use `specularTexture` for specular. Omitting it retains the behavior above.

## Evaluation Semantics

- **Outlines** run in PostProcess after per-pixel Stylization, reading Depth, Normal, Object ID, and Material ID AOVs. For each pixel, neighbors within radius `width` trigger an outline when any of the following hold:
  - A neighbor is background (Material ID == 0).
  - A neighbor's depth exceeds the current pixel's depth by more than `depthThreshold` (relative ratio), regardless of whether it belongs to the same or another object.
  - A neighbor on the same object differs in normal angle by more than `creaseAngle` (interior crease).
  - When `materialBoundary` is `true`, a neighbor has a different Material ID on the nearer side (`rel > 0.005`) or at equal depth (`|rel| <= 0.005`) using the deterministic single-sided tie-breaker (`my_matId > neighbor_matId` or the neighbor has no active outline).
- Outlines are drawn onto the closer object's pixels; background pixels are left untouched. Line color comes from that pixel's material `outlineStyle` (materials without `outlineStyle` produce no line). The beauty color blends toward `outlineStyle.color` by `hybridSurface.outline`.
- **`stylizedSpecular`** blends physical direct specular toward stylized highlights using `hybridSurface.specular`. Each light slot computes the half-vector `H` from light direction and view direction:
  - Light `k` highlight: `color * strength * band(1 - N·H) * visibility`, where `band` is the inverted smoothstep of `size` and `feather` (`1` inside the edge). If `ramp` is specified, its evaluated color multiplier replaces `band`.
  - Slots with negligible specular contribution (e.g., pure Lambertian surfaces) emit no highlight.
  - Highlights are summed across all slots and blended with physical direct specular via `physical + (stylized - physical) * specular`.
  - Physical specular is split into **direct specular** (sum of per-slot `specular * cos * visibility`, clamped by total physical specular) and **reflections** (the remainder: object and environment reflections). `specular` blends only direct specular; reflections remain scaled by `1 - hybridSurface.reflection` (default `0` retains all reflections).
  - Approximation: because the area-light/environment slot aggregates multiple lights, `cos` uses the average direction. BSDF-sampled hits on those two light types remain in the reflection portion, so a bright sun disk can leave a slight residual glint (point, spot, and directional lights have dedicated slots and are exact).
- **`rimLight`** adds a rim term to the final color using normal `N`, view vector `V`, and per-slot light direction `L`:
  - Fresnel band (when `width > 0`): `smoothstep` of `x = 1 - max(N·V, 0)` with threshold `1 - width` and softness `feather`. Larger `width` extends further inward.
  - Screen-space depth-offset band (when `depthWidth > 0`): steps `depthWidth` pixels along the view-projected surface normal `(N·right, -N·up)` in the Depth AOV and triggers when the neighbor is background or exceeds `depthThreshold` relative depth difference. Combined band is `max(fresnelBand, depthBand)`.
  - Light alignment: `lerp(1, saturate(N·L), followLight)`.
  - Light share: per-slot luminance contribution (diffuse + specular) divided by total contribution across slots (sums to `1`, so multiple lights do not over-brighten the rim).
  - Additive output: `color * strength * band * sum(share * alignment * visibility)`. Shadowed lights (low visibility) do not contribute rim light.
- **`toonRamp`** is active only when `hybridSurface.diffuse > 0`, blending physical diffuse with toon-quantized diffuse by `diffuse`.
- **`shadowPalette`** is active only when `hybridSurface.shadow > 0`, scaling its grading strength by `shadow`:
  - Shadow weight `w` measures how much direct diffuse falls short of unoccluded illumination (`0` = fully lit, `1` = deep shadow). Direct and indirect diffuse are each blended via `before + (graded - before) * w * shadow`.
  - Hue, saturation, and value operate in HSV with `V = max(R, G, B)`. Pure black remains black after grading (for materials with pure black direct shadows, tint shadows via the darkest band of `toonRamp`).
- **`hybridSurface.gi`** flattens indirect diffuse by blending it toward `albedo * constant_material_ambient` with weight `gi`. The per-material constant ambient is computed per frame across all pixels of that material as `sum(indirect_diffuse) / sum(albedo)` per channel, applied before downstream layers (`shadowPalette`, etc.). Objects sharing a material share this value, and it varies with camera view (temporal stabilization is handled in M8).
- Active features are all `hybridSurface` components (`outline` paired with `outlineStyle`), `toonRamp`, `shadowPalette`, `rimLight`, `stylizedSpecular`, `outlineStyle`, `faceShadow`, `hairHighlight`, and `matcap`.
- Layers execute in the order authored on the material. Multiple layers of the same type execute sequentially in IR (the glTF extension allows one per type).
- Palette and tint colors are authored in linear Rec.709 (matching glTF color factors) and converted to the working color space on import.
- Reference mode loads the extension without applying it (ADR-0008); Reference output is identical whether or not the extension is present.
- Adding a material with this extension increments the Scene's `stylization` revision.

## Validation

Import validates using the same rules as `StylizationLayer::validate`, including constraints that cannot be expressed in JSON Schema:

- `thresholds` must be strictly increasing.
- `palette.length` must equal `thresholds.length + 1`.
- `rimLight.color` and `rimLight.strength` must be finite and >= 0.
- `stylizedSpecular.color` and `stylizedSpecular.strength` must be finite and >= 0; `stylizedSpecular.shape` must be `"band"`, `"ellipse"`, or `"texture"` (requiring `texture.index` for `"texture"`); `stretch` in 0.1–10; `angle` in -180 to 180.
- `stylizedSpecular.ramp` must pass the same validation rules as `toonRamp`.
- `outlineStyle.color` must be finite and >= 0.

Out-of-range values or constraint violations fail import with an error (never silently clamped). Unknown properties emit a warning and are ignored.

## Example

```json
{
  "materials": [{
    "pbrMetallicRoughness": {"baseColorFactor": [0.8, 0.5, 0.4, 1]},
    "extensions": {
      "VERION_materials_stylization": {
        "hybridSurface": {"diffuse": 1.0, "specular": 0.0},
        "toonRamp": {
          "thresholds": [0.3, 0.7],
          "feather": 0.05,
          "palette": [[0.35, 0.3, 0.5], [0.75, 0.7, 0.8], [1, 1, 1]],
          "lightWrap": 0.1
        },
        "rimLight": {"color": [0.9, 0.95, 1.0], "width": 0.25, "followLight": 1.0}
      }
    }
  }],
  "extensionsUsed": ["VERION_materials_stylization"]
}
```

## Open Items

- Historical note: elliptical and hand-painted highlight shapes (REQ-STY-004) were originally listed as open pending tangent/texture support and have since been implemented above (`"ellipse"` and `"texture"`).

## Decided Approximations

- **Indirect shadows**: Color grading is applied directly to indirect diffuse weighted by shadow factor rather than computing a separate indirect occlusion/AO pass (separate indirect AO is outside M2 scope).
- **Light slots**: Fixed at 4 slots (`LIGHT_SLOTS`). Point, directional, and spot lights are sorted descending by power (`luminance(color) * intensity`) into slots 0–2, with the 4th and weaker lights merged into slot 2 (preserving original order on ties). Assignment is scene-wide rather than per-pixel so band boundaries never jump across pixels. Power ranking approximates importance without distance or cone attenuation. Emissive triangles and environment light share slot 3.
- **Area lights and environment lighting**: Slot 3's ramp input is the contribution-weighted sample average of `cos(theta) * occlusion`; it does not store a single representative direction.
- **Visibility AOV**: Unoccluded fraction (`lit / total`) weighted by direct-light luminance.

## Known Limitations

- Each light slot stores diffuse `u`, specular `s`, light direction, and visibility. When multiple lights merge into one slot (4+ punctual lights, or area + environment), the stored direction is an average; `rimLight` direction becomes ambiguous and weakens if opposing directions cancel.
- When an HDRI environment map is present, the energy-weighted average of the top 1% brightest pixels synthesizes a virtual key light (direction and irradiance on a facing surface) that replaces the environment entry in slot 3 (ADR-0020) without altering physical illumination. If no clear direction exists (short mean vector or top-1% luminance below 1.5× the overall mean, e.g., uniform sky), no virtual key light is emitted and slot 3 falls back to the standard average. Solid background colors without an HDRI never generate a virtual key light. The 1% cutoff is fixed; multiple widely separated bright sources average to a direction between them. Sharp highlight bands can appear noisy at low spp (increase `feather`, raise spp, or enable denoising). Overrides for direction, strength, and disabling exist in Scene IR (`StylizationWorld`) and Python; adding them to the glTF extension remains deferred pending schema review.
- `outlineStyle.width` is specified in pixels, so lines appear thinner at higher resolutions unless scaled. Thin slivers or shallow same-object creases may not always trigger. Temporal stability is addressed in M8 (REQ-STY-009).
- With 4 or more punctual lights, all lights past the strongest two merge into slot 2 and mix their ramp inputs. Slot assignment is order-independent, but 4+ equal-power lights cannot produce distinct per-light bands.
- Per-pixel importance-ranked slot assignment, a dedicated environment slot, and expanding to 8 slots (increasing storage from 260 B/px to 452 B/px) were rejected due to per-pixel band popping and memory overhead.
