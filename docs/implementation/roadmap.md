# Roadmap

Progress for each milestone is tracked solely in the status table of its `M{n}-*/README.md`. Milestone ordering follows ADR-0011: expressive capability is built before raw performance, and Metal before Vulkan.

| Phase | Scope | Exit Criteria |
|-------|-------|---------------|
| M1 | Metal RT, glTF input, PBR path tracing, color management, EXR output, GPU timing, Mitsuba 3 cross-check | Cornell Box, metals, glass, and HDRI match reference images |
| M2 (v0.1) | HybridSurface, ToonRamp, ShadowPalette, StylizedSpecular, RimLight, expanded physical materials, Lighting AOVs, PostProcess framework with minimal outlines, denoising, minimal Viewer | Continuous blending from photoreal to toon with separated AOV output |
| M3 | Wavefront path tracing, Queue Compaction, per-pixel Adaptive Sampling | Performance comparison vs. Megakernel; equal-time comparison vs. uniform sampling |
| M4 | Vulkan Backend (RTX 3080), SER evaluation, Octane comparison baseline | Metal and Vulkan image equivalence |
| M5 | ReSTIR, incremental updates, IPR editing | Measured speedup in equal-quality convergence time |
| M6 | Blender integration (IPR, UDIM, IES, Cryptomatte, etc.) | Editing, previewing, and final rendering of real production scenes |
| M7 | NRC, Adaptive Integrator | Demonstrated net speedup including training/inference overhead |
| M8 | Temporal reuse, Motion Blur, outlines, face shadow, hair highlight, bloom, chromatic aberration | Temporally stable animation rendering |
| M9 | **Verion RT**: GPU VCM (BDPT + Progressive Photon Merging + `t=1` Light Tracing), Caustic Emission Guiding, Hero Wavelength 4-wavelength spectral dispersion, Belcour Thin-Film Iridescence (`KHR_materials_iridescence`), UPBP volumetric caustics ([ADR-0031](../adr/0031-verion-rt-vcm-spectral-architecture.md), [M9-verion-rt/README.md](M9-verion-rt/README.md)) | Cornell Box `MAE < 0.008` vs PT; crisp direct, SDS underwater, prism rainbow, thin-film, and volumetric caustics on Metal & Vulkan |
| M10 | Cinema 4D, Maya, etc. | Quality and performance comparison across multiple DCCs |
| M11 | Hair/curves, displacement, out-of-core, multi-GPU | Close remaining production feature gaps |
| Research | Integrated Stylization, Style-aware Neural Rendering, spectral rendering (Dispersion) | Gradual adoption gated by measured quality, stability, and performance |

For the companion real-time hybrid renderer **Aerion**, see [aerion/roadmap.md](aerion/roadmap.md).
