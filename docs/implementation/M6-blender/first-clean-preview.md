# First Clean Preview (Blender Viewport)

REQ-DCC-002: Elapsed time from a scene edit to reaching 16 spp, measured via `plugins/blender/tests/measure_fcp.py` (drives the `Viewport` class headless without a 3D View; image transfer via CPU buffer).

Conditions: macOS (Apple Silicon, Metal), Interactive mode (ReSTIR DI+GI), 1 area light, 7 spheres, floor, Blender 5.2.3.

| Edit | 960×540 First Image / 16 spp | 1920×1080 First Image / 16 spp |
|---|---|---|
| Initial build | 0.017 s / 0.079 s | 0.053 s / 0.266 s |
| Move light | 0.013 s / 0.068 s | 0.076 s / 0.299 s |
| Move instance | 0.013 s / 0.032 s | 0.036 s / 0.102 s |
| Change material color | 0.011 s / 0.029 s | 0.035 s / 0.100 s |
| Move camera | 0.130 s to 16 spp | 0.505 s to 16 spp |

`update` itself takes < 1 ms; total latency is dominated by re-accumulating samples (0.1–0.3 s for 16 spp at 1080p). CPU buffer transfer (RGBA float to texture) is ~32 MB at 1080p. Whether to add GPU texture sharing will be evaluated after interactive live-viewport feel (including draw cost) is tested.
