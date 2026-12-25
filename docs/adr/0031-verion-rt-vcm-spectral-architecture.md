# ADR-0031: Verion RT — GPU Vertex Connection & Merging (VCM), Hero Wavelength Spectral Transport, Thin-Film Iridescence, and Volumetric Caustics

- Date: 2026-12-25
- Status: Accepted (Implementation in progress — Phases 1–5)
- Related: [docs/implementation/M9-verion-rt/README.md](../implementation/M9-verion-rt/README.md), [docs/implementation/roadmap.md](../implementation/roadmap.md), [ADR-0002](0002-slang-single-shader-source.md), [ADR-0014](0014-megakernel-default-on-metal.md)

## Context

Verion's existing `Integrator::Megakernel` and `Integrator::Wavefront` implement unidirectional Monte Carlo Path Tracing (PT) with NEE + MIS, continuous Cauchy spectral dispersion (1 random wavelength per path), random-walk subsurface scattering, and Beer-Lambert volume absorption.

While unidirectional PT is fast and general, it exhibits fundamental structural failure modes on high-value photorealistic light transport:

1. **Refractive & Reflective Caustics (`L-S+-D-E`)**: Focused light through curved glass, diamonds, water waves, or concave mirrors from point, directional, spot, or small area lights has zero or near-zero probability of being sampled from the camera.
2. **Specular-Diffuse-Specular Paths (`L-S-D-S-E`, SDS)**: Viewing underwater pool caustics through a refractive water surface, or caustics inside a glass vessel, has zero probability in both unidirectional PT and pure Bidirectional Path Tracing (BDPT).
3. **Spectral Color Noise on Dispersion**: Tracing 1 random wavelength per dispersive path produces high-variance rainbow speckle on glass prisms and gemstones.
4. **Wave-Optics Thin-Film Iridescence & Volumetric Caustics**: Soap bubbles, oil slicks, AR-coated lenses, and underwater caustic light shafts (god rays) require wavelength-resolved interference and volumetric photon transport.

## Decision

Introduce **Verion RT** as `Integrator::Vcm` (Milestone **M9**) inside Verion's existing single-source Slang + Hardware `RayQuery` (`verion-gpu`, `verion-gpu-metal`, `verion-gpu-vulkan`) architecture, preserving full compatibility with `Mode::Reference` (strictly consistent, zero non-physical hacks) and `Mode::Stylized` (`LightingAovs`).

### Seven Architectural Pillars

1. **Exact Georgiev–Hachisuka VCM MIS Recursion (SIGGRAPH Asia 2012)**
   - Propagates the exact 3 MIS state variables `(dVCM, dVC, dVM)` on both light subpaths and camera subpaths to unify all 5 light-transport strategies via balance-heuristic MIS without double counting or energy loss:
     - `s = 0` (camera hits emitter / environment directly)
     - `s = 1` (Next Event Estimation)
     - `t = 1` (**Light Tracing**: light vertices connect directly to the thin-lens / pinhole camera sensor and splat into an FP32 light image—delivering blur-free sharp direct caustics and pinhole illumination)
     - `s >= 2, t >= 2` (**Bidirectional Vertex Connection**: connects camera vertices to paired light subpath vertices with exact geometry factor `G(x, y) · V(x, y)`)
     - `VM` (**Progressive Photon Merging**: merges camera vertices with all nearby light vertices in a GPU spatial hash grid, automatically taking MIS weight `1.0` on SDS paths where BDPT has zero probability).
   - Applies non-symmetric shading-normal adjoint correction (`|wo·ng| / |wo·ns|`) on light subpaths so smooth curved refractive meshes conserve energy exactly.

2. **Overflow-Free GPU Counting-Sort Spatial Hash Grid + Dual Progressive Radii (APPM)**
   - Builds an exact 2-pass GPU counting-sort hash grid (`vcm_grid_prefix` + `vcm_grid_scatter`, 262,144 cells) with zero bucket overflow or photon dropping.
   - Separates **Caustic-tagged photons** (`hasSpecularAncestor == true`) with a tighter merge radius (`r_caustic = 0.5 * r_i`) from general GI photons, shrinking both radii progressively across iterations via SPPM convergence (`r_i = r_0 · (i + 1)^((α - 1) / 2)`, `α = 0.75`) so caustics sharpen to unbiased physical ground truth as sample count increases.

3. **Caustic-Targeted Photon Emission Guiding (Hachisuka & Jensen 2011 / Online Guiding)**
   - Eliminates wasted photon emission in large scenes via two defensive (100% unbiased) MIS guiding mechanisms:
     1. **Caustic Caster Cone Guiding**: Extracts world bounding spheres of refractive/mirror instances (`transmission > 0.01` or `roughness < 0.15`) and directs 50% of light emission into their solid-angle cones with exact mixture PDF `0.5 * p_uniform + 0.5 * p_cone`.
     2. **Online Visual-Importance Feedback**: Records `(lightId, octDir)` of light subpaths that successfully connect or merge with camera paths into a compact GPU importance histogram, focusing subsequent iterations onto camera-visible caustic transport.

4. **Hero Wavelength 4-Wavelength Spectral Transport + Jakob–Hanika Upsampling (Wilkie 2014 / Jakob & Hanika 2019)**
   - Tracks 4 stratified wavelengths (`float4 lambda` = hero `λ_0` + 3 stratified companions) per light and camera path.
   - Non-dispersive interactions share rays across all 4 wavelengths (4× spectral convergence at ~1× ray cost); dispersive refraction follows `λ_0` and applies Wilkie MIS balance across wavelengths, eliminating chromatic speckle in rainbow caustics.
   - Converts existing RGB material/texture colors into smooth, energy-conserving reflectance spectra via Jakob–Hanika polynomial upsampling.

5. **Thin-Film Iridescence (Belcour & Barla, SIGGRAPH 2017 / `KHR_materials_iridescence`)**
   - Extends `Material` and packed GPU material tables with `iridescence`, `iridescence_ior`, `iridescence_thickness_min/max`, and optional textures.
   - Evaluates exact per-wavelength Airy thin-film interference (`Δφ = 4π n_film d cosθ / λ_k`) directly across the 4 Hero wavelengths (and analytic Belcour spectral integration in RGB PT).

6. **UPBP-Style Volumetric Caustics (Křivánek 2014 / Miller 2019)**
   - Deposits medium scatter vertices and homogeneous single-scatter photon contributions from light subpaths inside transmissive volumes (water/fog), rendering underwater caustic shafts (god rays) and colored Beer-Lambert glass/water caustics inside the unified VCM MIS framework.

7. **EARS-Inspired Adaptive Russian Roulette (Rath et al., SIGGRAPH 2022)**
   - Uses throughput- and caustic-chain-aware Russian Roulette survival probabilities on both light and camera subpaths to avoid wasting deep specular rays while preserving specular caustic chains.

## Alternatives Considered & Deferred

- **Specular Manifold Sampling (SMS / Zeltner 2020 / NVIDIA SIGGRAPH Asia 2025)**: Deferred as a future Phase 6 research extension. VCM's `t=1` Light Tracing + Caustic Cone Guiding already yields blur-free direct caustics, and Progressive Photon Merging solves complex wave/SDS paths where Newton manifold walks struggle to converge.
- **ReSTIR BDPT (Hedstrom et al., TOG 2025)**: Rejected for Verion RT `Mode::Reference` due to shift-mapping complexity and spatiotemporal correlation bias; noted as a future candidate for Aerion RC.

## Consequences

- **Positive**: Turns Verion into a true production-grade optical light-transport renderer capable of crisp caustics, underwater SDS, diamond/prism spectral rainbows, soap-bubble iridescence, and volumetric caustic shafts on both Metal and Vulkan from one Slang codebase.
- **Negative / Risks**: Higher per-iteration memory footprint (~32–64 MB GPU buffers for light vertices, spatial hash grid, and light-image splat buffer) and subtle MIS math sensitivity requiring strict quantitative verification.
- **Mitigation**: Gate every phase with automated GPU physical conservation tests (White-furnace, Cornell Box PT parity `MAE < 0.008`, Direct Caustic, SDS Pool Caustic, Rainbow Dispersion, Thin-Film Iridescence, Underwater God Rays).
