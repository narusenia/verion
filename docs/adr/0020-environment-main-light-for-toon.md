# ADR-0020: Derive a Virtual Main Light from HDRI for Toon Banding Under Environment-Only Lighting

- Status: Accepted (implemented in M6)
- Date: 2026-11-06

## Context

When lighting a scene solely with a sunless diffuse HDRI or a flat World background color, `ToonRamp` fails to produce distinct bands and diffuse shading looks flat (a known limitation in `docs/specifications/gltf-stylization-extension.md`). This happens because the ramp input is the contribution-weighted average of `cos(theta) * occlusion` across samples, which varies little across pixels. New Blender scenes are frequently lit only by the World background, making toon materials appear flat out of the box.

## Options Considered

- **Option A**: Extract a single dominant light direction from the HDRI and treat it as a virtual main light.
- **Option B**: Status quo — require artists to place an explicit key light.
- **Option C**: Partition environment lighting into multiple directional slots (e.g., sun and sky). This increases slot count (currently 4) and memory, resembling an approach already rejected in M2.

## Decision

Adopt Option A.

- Compute the dominant direction as the energy-weighted mean direction of the highest-luminance pixels (weighted by `sin(theta)`) in the environment map. Determine the exact top-percentile cutoff during implementation using real test images (HDRI with sun, sunless diffuse HDRI, gradient, and single soft light).
- When no clear direction emerges (the energy-weighted mean vector is short, e.g. a uniform sky), emit no virtual main light.
- Compute occlusion by tracing a single shadow ray toward the virtual main light direction.
- Feed the virtual main light exclusively into Stylization light slots without altering physical illumination. Decide during implementation — verified visually — whether to subtract its contribution from the environment slot to avoid double counting.
- Allow user overrides for direction, intensity, and disable toggle under Stylization World settings (Blender's World tab). Do not extend the glTF schema for now (user decided to defer on 2026-11-06); design a backward-compatible optional scene-level extension later if `render-cli` or Viewer needs overrides.
- Reference mode is unaffected (Stylization is non-physical).

## Consequences

- Verification: sunless HDRIs (uniform, gradient, single soft light) produce toon bands while scenes with a sun HDRI or point/directional lights remain unchanged.
- Update the known-limitations section of the specification upon implementation.
- Implementation details: the cluster uses the top 1% luminance pixels whose luminance exceeds the cluster mean; intensity uses full-hemisphere irradiance toward the light direction (using only the cluster made soft skies too dark). The virtual main light replaces environment light in slot 3 (avoiding double counting), leaving the beauty pass unchanged (verified by tests).
