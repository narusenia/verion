# Verion Materials & Shading Reference

Verion separates physical light transport from artistic stylization at the IR level (ADR-0008). Every `Material` in `verion-scene` carries an immutable physical `BaseBsdf` alongside an ordered `Vec<StylizationLayer>` that Reference mode completely bypasses. This manual documents the physical material IR, GPU memory packing, BSDF evaluation and importance sampling, volumetric media and subsurface scattering, alpha compositing, texture/normal/UDIM pipelines, and Blender geometric displacement.

---

## 1. Material IR & GPU Packed Layout

### `Material` Structure (`crates/verion-scene/src/material.rs`)

```rust
pub struct Material {
    pub base: BaseBsdf,
    pub stylization: Vec<StylizationLayer>, // Ignored in Reference mode
    pub outputs: OutputChannels,
}
```

### Complete `BaseBsdf` Parameter Reference

Each `BaseBsdf` packs into `MATERIAL_WORDS = 56` consecutive `f32` words (`224` bytes) in the GPU `materials` structured buffer (`crates/verion-gpu/src/pack.rs::pack_materials`). Texture indices are stored as `slot + 1.0` (`0.0` = no texture).

| Rust Field (`BaseBsdf`) | Type | Valid Range | Default | Physical Meaning | GPU Slot (`materials[mi + ...]`) |
|---|---|---|---|---|---|
| `base_color` | `[f32; 3]` | `[0, 1]` (linear RGB) | `[0.8, 0.8, 0.8]` | Diffuse albedo (dielectric), `F0` specular reflectance (metal), or tint for transmission/SSS | `0..=2` (`r, g, b`) |
| `emission` | `[f32; 3]` | `[0, ∞)` (linear RGB) | `[0.0, 0.0, 0.0]` | Emitted radiance $L_e$ (multiplied by `emission_texture` if set) | `3..=5` (`r, g, b`) |
| `metallic` | `f32` | `[0, 1]` | `0.0` | Linear blend between dielectric base (`0`) and conductor metal (`1`); multiplied by `metallic_roughness_texture.b` | `6` |
| `roughness` | `f32` | `[0, 1]` | `0.5` | Perceptual roughness; squared to GGX $\alpha = \max(r^2, 10^{-3})$; multiplied by `metallic_roughness_texture.g` | `7` |
| `transmission` | `f32` | `[0, 1]` | `0.0` | Share of the dielectric base that refracts (`0` = opaque diffuse+spec, `1` = transmissive dielectric) | `8` |
| `ior` | `f32` | `[1, ∞)` | `1.5` | Dielectric index of refraction $\eta$ (drives exact Fresnel and Snell refraction) | `9` |
| `base_color_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Linear RGB texture multiplying `base_color` | `10` (`slot + 1`, `0` = none) |
| `metallic_roughness_texture` | `Option<ImageId>` | `0..1024` slots | `None` | glTF packed texture: green (`y`) multiplies `roughness`, blue (`z`) multiplies `metallic` | `11` (`slot + 1`, `0` = none) |
| `emission_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Linear RGB texture multiplying `emission` (disables NEE emitter table sampling; found via BSDF sampling) | `12` (`slot + 1`, `0` = none) |
| `normal_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Tangent-space normal map (`+Y` up, glTF convention), stored in `[0, 1]` and decoded via `2 * rgb - 1` | `13` (`slot + 1`, `0` = none) |
| `normal_scale` | `f32` | `[0, ∞)` | `1.0` | Multiplier on tangent-space `x` and `y` components before renormalization | `14` |
| `clearcoat` | `f32` | `[0, 1]` | `0.0` | Clearcoat layer weight (dielectric GGX at fixed IOR `1.5`, outer-facing side only; `KHR_materials_clearcoat`) | `15` |
| `clearcoat_roughness` | `f32` | `[0, 1]` | `0.0` | Clearcoat perceptual roughness; $\alpha_c = \max(r_c^2, 10^{-3})$ | `16` |
| `sheen_roughness` | `f32` | `[0, 1]` | `0.0` | Sheen perceptual roughness; clamped to $r_s = \max(r_{\text{sheen}}, 0.07)$, $\alpha_s = r_s^2$ | `17` |
| `sheen_color` | `[f32; 3]` | `[0, 1]` (linear RGB) | `[0.0, 0.0, 0.0]` | Fabric Charlie sheen reflectance (`KHR_materials_sheen`; outer-facing side only; `[0; 3]` disables lobe) | `18..=20` (`r, g, b`) |
| `dispersion` | `f32` | `[0, ∞)` | `0.0` | Chromatic dispersion strength $20 / V_d$ (`KHR_materials_dispersion`); spreads RGB transmission IOR | `21` |
| `opacity` | `f32` | `[0, 1]` | `1.0` | Surface alpha opacity (`1` = opaque; `< 1` = stochastic pass-through in Verion PT or layered compositing in Aerion) | `22` |
| `opacity_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Grayscale texture whose red channel (`x`) multiplies `opacity` | `23` (`slot + 1`, `0` = none) |
| `subsurface` | `f32` | `[0, 1]` | `0.0` | Subsurface scattering blend weight (`0` = surface diffuse, `1` = full subsurface diffusion); clamped on pack | `24` |
| `subsurface_radius` | `[f32; 3]` | `[0, ∞)` (meters) | `[0.05, 0.05, 0.05]` | Per-channel mean free path / scattering radius in scene meters; clamped $\ge 0$ on pack | `25..=27` (`r, g, b`) |
| `volume_absorption` | `[f32; 3]` | `[0, 1]` (linear RGB) | `[0.0, 0.0, 0.0]` | Interior medium absorption / body tint color for translucent media (e.g., water); clamped `[0, 1]` on pack | `28..=30` (`r, g, b`) |
| `volume_density` | `f32` | `[0, ∞)` | `0.0` | Interior medium optical density (`0` = disabled); drives Beer-Lambert attenuation and in-scattered body color | `31` |
| `anisotropy` | `f32` | `[0, 1]` | `0.0` | Brushed-metal / directional microfacet anisotropy strength (`KHR_materials_anisotropy`); stretches $\alpha_x$ toward `1.0` along the tangent axis | `32` |
| `anisotropy_rotation` | `f32` | `(-∞, ∞)` (radians) | `0.0` | Counter-clockwise rotation of the anisotropy tangent direction around the shading normal | `33` |
| `anisotropy_texture` | `Option<ImageId>` | `0..1024` slots | `None` | glTF packed anisotropy map: RG encodes tangent-space direction (`2*rg - 1`), B multiplies `anisotropy` strength | `34` (`slot + 1`, `0` = none) |
| `use_vertex_color` / `base_color_uv_set` / `transparent_shadows` / `is_hair` | bitmask (`matFlags`) | Bits `0..=3` | `0` | Word `35`: bit `0` multiplies `base_color` by `COLOR_0`; bit `1` samples `base_color_texture` from `UV1`; bit `2` enables colored Fresnel Transparent Shadows on transmissive panes; bit `3` selects the Chiang (2016) Hair BSDF | `35` (`asfloat(flags)`) |
| `clearcoat_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Red channel (`x`) multiplies `clearcoat` (`KHR_materials_clearcoat`) | `36` (`slot + 1`, `0` = none) |
| `clearcoat_roughness_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Green channel (`y`) multiplies `clearcoat_roughness` | `37` (`slot + 1`, `0` = none) |
| `sheen_color_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Linear RGB multiplies `sheen_color` (`KHR_materials_sheen`) | `38` (`slot + 1`, `0` = none) |
| `sheen_roughness_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Alpha/red channel multiplies `sheen_roughness` | `39` (`slot + 1`, `0` = none) |
| `transmission_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Red channel (`x`) multiplies `transmission` (`KHR_materials_transmission`) | `40` (`slot + 1`, `0` = none) |
| `subsurface_texture` | `Option<ImageId>` | `0..1024` slots | `None` | Red channel (`x`) multiplies `subsurface` weight | `41` (`slot + 1`, `0` = none) |
| `iridescence` / `iridescence_ior` / `iridescence_thickness_{min,max}` / textures | `f32`, `Option<ImageId>` | Belcour & Barla (2017) | `0.0`, `1.3`, `100..400 nm` | Thin-film interference (`KHR_materials_iridescence`) | `42..=47` |
| `occlusion_texture` / `occlusion_strength` | `Option<ImageId>`, `f32` | `[0, 1]` | `None`, `1.0` | glTF 2.0 `occlusionTexture` (modulates indirect diffuse illumination at `depth >= 1`) | `48..=49` |
| `shader_graph` | `Option<ShaderGraph>` | Bytecode slice in `sceneExt` | `None` | Relative word offset (`50`) and instruction count (`51`, max `64`) in `sceneExt` (`params[118]`) | `50..=51` (`asfloat(u32)`) |
| `hair_melanin` / `hair_melanin_redness` / `hair_radial_roughness` / `hair_coat` | `f32[4]` | `[0, 1]` (`beta_n >= 0.02`) | `0.0`, `0.5`, `0.3`, `0.0` | Chiang et al. (2016) Hair BSDF melanin/pheomelanin absorption, azimuthal roughness, and cuticle coat | `52..=55` |

---

## 2. Surface BSDF Model

The layered physical surface BSDF is implemented identically in `shaders/include/pt_core.slang` (`evalLobes`, `reflectivePdf`, `shadePath`) and mirrored for direct lighting in `shaders/aerion/resolve_direct.slang`.

### Layer Stack & Energy Coupling

Layers are composed bottom-to-top so outer layers attenuate inner layers without gaining energy:

```mermaid
flowchart TD
    In["Incident Light"] --> Coat["Clearcoat Layer (Dielectric GGX, IOR 1.5, weight coatP)"]
    Coat -->|"1 - coatP"| Sheen["Sheen Layer (Charlie Fabric Lobe, weight sheenP)"]
    Sheen -->|"1 - sheenP"| Base{"Base Surface (metallic)"}
    Base -->|"metallic"| Metal["Conductor Metal (Schlick F0=albedo, GGX + Multiscatter)"]
    Base -->|"1 - metallic"| Diel{"Dielectric Base (transmission)"}
    Diel -->|"transmission"| Glass["Rough Dielectric Reflection & Refraction (Exact Fresnel + tComp)"]
    Diel -->|"1 - transmission"| Opaque{"Opaque Dielectric (fSel = Fresnel(wo.z, ior))"}
    Opaque -->|"fSel"| DSpec["Dielectric GGX Specular"]
    Opaque -->|"1 - fSel"| DiffSSS{"Diffuse / SSS Split (subsurface)"}
    DiffSSS -->|"1 - subsurface"| Diff["Lambertian Diffuse (albedo / pi)"]
    DiffSSS -->|"subsurface"| SSS["Random-Walk SSS (Verion PT) / Wrap + Backlit Probe (Aerion)"]
```

### Diffuse Model

Verion uses an energy-conserving **Lambertian** diffuse lobe coupled to the dielectric view Fresnel term $f_{\text{sel}} = F_{\text{dielectric}}(\cos\theta_o, \text{ior})$ (no Disney/Burley retro-reflection term is used):

$$f_{\text{diffuse}}(\omega_o, \omega_i) \cos\theta_i = (1 - m)(1 - t)(1 - f_{\text{sel}}) \frac{\text{albedo}}{\pi} \cos\theta_i$$

where $m = \text{metallic}$ and $t = \text{transmission}$. Importance sampling draws $\omega_i$ from a cosine-weighted hemisphere (`cosineLocal`), giving sampling weight $w = \text{albedo}$.

### Anisotropic GGX Microfacet Specular & VNDF Sampling (`KHR_materials_anisotropy`)

Specular reflection and rough refraction use the anisotropic Trowbridge-Reitz (GGX) NDF with Smith height-uncorrelated masking-shadowing $G_1(\omega_o) G_1(\omega_i)$ and base roughness $\alpha = \max(\text{roughness}^2, 10^{-3})$. Following `KHR_materials_anisotropy`, the UV-derived tangent frame $(\mathbf{T}, \mathbf{B})$ is rotated by `anisotropy_rotation` (composed with `anisotropy_texture.xy` when bound) and sets:

$$\alpha_x = \max\!\big(\operatorname{lerp}(\alpha,\, 1.0,\, a^2),\, 10^{-3}\big), \qquad \alpha_y = \alpha$$

where $a = \operatorname{clamp}(\text{anisotropy} \cdot \text{anisotropy\_texture.b},\, 0,\, 1)$ (reducing identically to isotropic GGX when $a = 0$):

$$D_{\text{aniso}}(h, \alpha_x, \alpha_y) = \frac{1}{\pi\,\alpha_x\alpha_y \left(\frac{h_x^2}{\alpha_x^2} + \frac{h_y^2}{\alpha_y^2} + h_z^2\right)^2}, \qquad G_1(v, \alpha_x, \alpha_y) = \frac{2|v_z|}{|v_z| + \sqrt{\alpha_x^2 v_x^2 + \alpha_y^2 v_y^2 + v_z^2}}$$

Evaluating $f \cos\theta_i$ cancels $\cos\theta_i$ against the microfacet denominator $4 \cos\theta_o \cos\theta_i$:

$$\text{core} = \frac{D_{\text{aniso}}(h, \alpha_x, \alpha_y)\, G_1(\omega_o, \alpha_x, \alpha_y)\, G_1(\omega_i, \alpha_x, \alpha_y)}{4\, \omega_o.z}$$

Directions are importance-sampled using **Heitz (2018) Anisotropic Visible Normal Distribution Function (VNDF)** sampling (`sampleVndfAniso`), yielding reflection PDF:

$$p_{\text{spec}}(\omega_i) = \frac{G_1(\omega_o, \alpha_x, \alpha_y)\, D_{\text{aniso}}(h, \alpha_x, \alpha_y)}{4\, \omega_o.z}$$

### Metallic Workflow & Multiscattering Energy Conservation

- **Conductors (`metallic`)**: Fresnel reflectance uses the Schlick approximation $F_{\text{Schlick}}(\text{albedo}, \omega_o \cdot h) = F_0 + (1 - F_0)(1 - \omega_o \cdot h)^5$ with $F_0 = \text{albedo}$.
- **Dielectrics (`1 - metallic`)**: Fresnel reflectance uses exact unpolarized dielectric Fresnel `fresnelDielectric(cosi, eta)` (returning `1.0` under total internal reflection).
- **Kulla-Conty / Fdez-Agüera Multiscattering Compensation (`params[29] != 0`, on by default)**:
  Single-scattering GGX darkens rough surfaces because inter-microfacet bounces are lost. Verion embeds three precomputed float32 directional-albedo lookup tables (`crates/verion-gpu/tables/*.f32`, totaling `ALBEDO_WORDS = 5888` floats) directly inside the GPU `lights` buffer immediately after the light records (avoiding per-thread local-memory register spills). For anisotropic surfaces, the LUT lookup uses the RMS effective roughness $\alpha_{\text{eff}} = \sqrt{\tfrac{1}{2}(\alpha_x^2 + \alpha_y^2)}$:
  1. **Metal GGX LUT (`ggx_albedo.f32`, $32 \times 32$ over $\cos\theta_o \times \sqrt{\alpha}$)**: Scales the metallic lobe by the Fdez-Agüera (2019) factor:
     $$M(\omega_o) = 1 + \text{albedo} \cdot \left(\frac{1}{\max(E_{\text{GGX}}(\omega_o.z, \alpha_{\text{eff}}),\, 0.05)} - 1\right)$$
     (Aerion's `resolve_direct.slang` clamps the denominator floor at `0.1`.) For opaque dielectrics and clearcoat in Verion PT, the diffuse and base attenuation shares also use multiscatter-aware directional albedo (`fSelEval = fSel * E_GGX(wo.z, alphaEff)`, `coatAtten = coatP * E_GGX(wo.z, coatAlpha)`) so rough dielectrics conserve energy in a white furnace.
  2. **Rough Dielectric LUT (`dielectric_albedo.f32`, $16 \times 16 \times 9 \times 2$ over $\cos\theta_o \times \text{roughness} \times \text{IOR} \in [1, 3]$ for outside/inside)**: Scales both rough dielectric reflection and transmission by:
     $$t_{\text{comp}} = \frac{1}{\max(E_{\text{diel}}(\omega_o.z, r, \text{ior}, \text{outside}),\, 0.1)}$$
     restoring white-furnace energy conservation while preserving the reflection-to-transmission ratio.
  3. **Sheen Directional Albedo LUT (`sheen_albedo.f32`, $16 \times 16$ over $\cos\theta_o \times r_s$)**: Used to compute `sheenP` for energy-conserving base attenuation.

### Clearcoat Layer (`KHR_materials_clearcoat`)

Applied only on front-facing (`outside`) hits when `clearcoat > 0`:
- Fixed dielectric IOR `1.5`, roughness $\alpha_c = \max(\text{clearcoat\_roughness}^2, 10^{-3})$.
- View-angle selection probability: $\text{coatP} = \text{clearcoat} \cdot F_{\text{dielectric}}(\omega_o.z, 1.5)$.
- Underlying diffuse and specular lobes are scaled by $(1 - \text{coatP})$, and the coat adds its own VNDF-sampled GGX lobe $\text{coat} \cdot F_{\text{dielectric}}(\omega_o \cdot h, 1.5) \cdot \text{core}(\alpha_c)$.

### Sheen Layer (`KHR_materials_sheen`)

Applied on front-facing (`outside`) hits underneath clearcoat and above the base when `max(sheen_color) > 0`:
- Uses the **Charlie microfacet distribution** (Estevez & Kulla 2017) with **Neubelt visibility** and clamped roughness $r_s = \max(\text{sheen\_roughness}, 0.07)$, $\alpha_s = r_s^2$:
  $$D_{\text{Charlie}}(h_z, \alpha_s) = \frac{2 + 1/\alpha_s}{2\pi} \left(\sqrt{1 - h_z^2}\right)^{1/\alpha_s}, \qquad V_{\text{Neubelt}} = \frac{1}{4(\omega_i.z + \omega_o.z - \omega_i.z \omega_o.z)}$$
- Selection probability and energy-conserving base attenuation: $\text{sheenP} = \max(c_r, c_g, c_b) \cdot E_{\text{sheen}}(\omega_o.z, r_s)$.
- Importance sampled by cosine-weighted hemisphere (`cosineLocal`).

---

## 3. Transmission, Dielectric Glass, Dispersion & Beer-Lambert Volumes

### Dielectric Glass & Spectral Dispersion

When `transmission > 0`, the relative index of refraction is $\eta = \text{ior}$ when entering (`outside`) and $\eta = 1 / \text{ior}$ when exiting.
- **VNDF Microfacet Refraction & Rough Transmission NEE**: A half-vector $h$ is drawn from `sampleVndfAniso(woL, alphaX, alphaY)`. With probability $F_{\text{dielectric}}(\omega_o \cdot h, \eta)$ (or upon total internal reflection $k \le 0$), the ray reflects; otherwise it refracts via Snell's law with $r = 1 / \eta$ and radiance scaling factor $r^2$ (non-symmetric adjoint scaling across the interface), throughput weight $\text{albedo} \cdot G_1(\omega_i, \alpha_x, \alpha_y) \cdot r^2 \cdot t_{\text{comp}}$, and lobe class `2` (`transmission`). For backlit delta lights (`Point`, `Directional`, `Spot` with $\mathbf{n}\cdot\omega_i < 0$) on rough transmissive surfaces (`transmission > 0`), Verion PT also evaluates the Walter et al. (2007) rough microfacet BTDF directly via NEE (`evalTransmissive`).
- **Continuous Spectral Dispersion (`KHR_materials_dispersion`)**: When `dispersion > 0` and `transmission > 0`, Verion PT draws a golden-ratio stratified continuous wavelength $\lambda \in [440, 660]\text{ nm}$ ($u \in [0, 1]$) on the first dispersive hit, multiplies path throughput by energy-conserving smooth non-negative spectral sensitivity curves $W(u)$ ($\int_0^1 W(u)\,du = (1, 1, 1)$), and locks $\lambda$ for all subsequent entry, TIR, and exit bounces using the Fraunhofer C/e/F Cauchy dispersion law:
  $$n(\lambda) = \max\!\left(\text{ior} + (\text{ior} - 1)\cdot 0.05 \cdot \text{dispersion}\cdot \frac{\lambda^{-2} - \lambda_e^{-2}}{\lambda_F^{-2} - \lambda_C^{-2}},\; 1.0\right)$$
  (Paths with `lambda >= 0` are stored in full `f32` precision in Wavefront state and excluded from ReSTIR GI neighbor reuse so spectral samples never tint neighbors.)
- **Aerion Real-Time Glass & Dispersion (`gi_trace.slang`, `resolve_direct.slang`)**: Traces an up-to-8-bounce specular refraction/reflection chain (`traceSpecularChain`) using exact dielectric Fresnel, Snell refraction, TIR, and smooth metallic mirror bounces. When `dispersion > 0`, `gi_trace.slang` traces 3 temporally golden-ratio-jittered continuous spectral bands using the same Fraunhofer Cauchy law and `spectralWeight(u)` (giving noise-free RGB dispersion on frame 1 and a continuous rainbow through SVGF accumulation), while `resolve_direct.slang` evaluates chromatic dielectric Fresnel on direct specular highlights.

### Beer-Lambert Homogeneous Volume Absorption (Water & Translucent Media)

When a material has both `opacity < 1.0` and `volume_density > 0.0` (e.g., ocean water translated from Blender Surface + Volume shaders):
1. **Absorption Coefficient**: Derived identically in Verion PT (`pt_core.slang`) and Aerion (`resolve_direct.slang`) from `volume_absorption` ($\mathbf{a}_{\text{vol}} \in [0, 1]^3$) and `volume_density` ($\rho$):
   $$\boldsymbol{\sigma}_a = \big((1 - \mathbf{a}_{\text{vol}}) \cdot 0.34 + 0.05\big) \cdot \rho$$
2. **Depth Measurement & Beer-Lambert Attenuation**:
   - In **Verion PT** (compiled in only when `sssCompiled == true`): When an entering (`outside`) ray stochastically passes through the translucent surface (`rng.next() >= opacity`), it traces up to 6 inline `RayQuery` hops to find the submerged floor/seabed distance `wDist`, skipping near-transparent layers (`opacity < 0.005`). Transmittance is $\mathbf{T} = \exp(-\boldsymbol{\sigma}_a \cdot d)$ (`0` if the ray misses into deep water).
   - In **Aerion** (`resolve_direct.slang`): Multi-layer compositing tracks `inWater = true` upon entering a volume layer and multiplies remaining transmittance by $\mathbf{T} = \exp(-\boldsymbol{\sigma}_a \cdot \text{stepT})$ upon hitting the next layer behind the surface.
3. **In-Scattered Volume Body Color**: Both engines shadow-test the primary directional sun light at the water entry point (`sunScatter = clamp(sunCol * 0.012 * sWi.y * tr, 0, 0.28)`) and add depth-weighted volume in-scattering:
   $$\mathbf{L}_{\text{body}} = \mathbf{a}_{\text{vol}} \cdot \big(0.045\, \mathbf{L}_{\text{env}}(0, 1, 0) + \mathbf{L}_{\text{sunScatter}} + 0.045\big)$$
   contributing $(1 - \mathbf{T}) \cdot \mathbf{L}_{\text{body}}$ while attenuating the seabed radiance by $\mathbf{T}$.

---

## 4. Subsurface Scattering (SSS)

### Verion Path Tracer: Volumetric Random-Walk SSS (`pt_core.slang`)

Controlled by specialization constant `sssCompiled` (function constant 2 / SPIR-V spec ID 2), which is enabled automatically whenever any scene material has `subsurface > 0` or `volume_density > 0` (`has_sss`), so scenes without SSS or volumes pay zero register overhead.

1. **Pre-NEE Diffuse/SSS Partitioning**: On `outside` hits where `subsurface > 0.001`, `max(subsurface_radius) > 1e-5`, `metallic < 0.999`, and `transmission < 0.999`, the diffuse share $p_{\text{diff}} = (1 - \text{coatP})(1 - \text{sheenP})(1 - m)(1 - t)(1 - f_{\text{sel}})$ is split with probability $p_{\text{SSS}} = p_{\text{diff}} \cdot \text{subsurface}$.
   - If the **SSS branch** is selected, `randomWalkSss` executes immediately and relocates `(hit, ng, n, p)` to the exit surface with throughput `thr *= rwThr` and unit diffuse albedo `[1, 1, 1]`, reusing the single downstream NEE and bounce loop with zero duplicated `RayQuery` code.
   - If the **surface branch** is selected, diffuse NEE is scaled by `diffSurfaceShare = 1 - subsurface` and overall NEE by `1 / (1 - pSssBranch)`, and surface lobe selection renormalizes over the remaining $1 - p_{\text{SSS}}$ probability mass.
2. **Chiang et al. (2016) Single-Scattering Albedo Inversion**:
   For clamped albedo $\mathbf{a} \in [0.001, 0.999]^3$:
   $$\boldsymbol{\alpha}_{\text{SSS}} = 1 - \exp\!\Big(\mathbf{a} \cdot \big(-5.09406 + \mathbf{a} \cdot (2.61188 - 4.31805\,\mathbf{a})\big)\Big), \qquad \boldsymbol{\sigma}_t = \frac{1}{\max(\text{subsurface\_radius},\, 10^{-4})}$$
3. **Unbiased Channel-MIS Random Walk (`randomWalkSss`)**:
   - Enters $5 \times 10^{-4}$ inside `-ngIn` along a cosine-weighted inward hemisphere direction.
   - Iterates up to `48` scattering steps with isotropic phase sampling (`cosT = 1 - 2u`).
   - Each step selects a hero color channel `ch` proportional to current throughput `rwThr`, samples free-flight distance $t_{\text{step}} = -\ln(\max(1 - u, 10^{-6})) / \sigma_{t,\text{ch}}$, and traces `traceSameInstanceExit` (up to 4 hops, filtering strictly for `CommittedInstanceIndex() == targetInst` and outward crossing `dot(rd, ngOut) > 0` so open terrain over water never exits prematurely into the water plane).
   - **Exit**: Updates throughput by MIS weight $\text{tr} / (\mathbf{p}_{\text{ch}} \cdot \text{tr})$ and exits.
   - **Scatter**: Updates throughput by $(\boldsymbol{\sigma}_t \odot \boldsymbol{\alpha}_{\text{SSS}} \odot \text{tr}) / (\mathbf{p}_{\text{ch}} \cdot (\boldsymbol{\sigma}_t \odot \text{tr}))$, applying Russian roulette starting at step `6` (`pr = clamp(max(rwThr), 0.05, 0.96)`).
4. **Exit Shading Normal (`sssExitShadingNormal`)**: Interpolates smooth vertex normals at the exit triangle and optionally blends in the material's tangent-space normal map attenuated by `bumpW = clamp(1.0 - avgR * 9.0, 0.20, 0.55)`, preserving fine micro-relief on ice/snow/skin while light diffuses volumetrically underneath.

### Aerion Real-Time SSS (`resolve_direct.slang` + `gi_trace.slang`)

Aerion approximates volumetric SSS in real time across two passes that feed SVGF denoising:
1. **Direct Pass (`resolve_direct.slang`) — Normal Softening & Wrap Lighting**:
   - Computes Chiang et al. (2016) $\boldsymbol{\alpha}_{\text{SSS}}$ and multi-scatter diffusion length:
     $$\mathbf{d}_{\text{diff}} = 1.15 \cdot \text{subsurface\_radius} \cdot \left(\max(1 - \boldsymbol{\alpha}_{\text{SSS}},\, 0.015)\right)^{-1/2}$$
   - Softens the shading normal toward the pre-bump normal (`nSss = normalize(lerp(n, nPreBump, sssSoft))`) and applies energy-normalized wrap diffuse lighting (`sssWrap = clamp(sss * (0.22 + 0.55 * sssDiffMax), 0, 0.55)`) with chromatic terminator tinting proportional to `sssRadNorm = sssDiffLen / sssDiffMax`.
2. **GI Pass (`gi_trace.slang`) — Backlit RayQuery Thickness Probe**:
   - For lights behind the surface (`dot(n, wi) < 0.05`), traces a single hardware `RayQuery` from `p - n * 4e-3` toward `wi` up to `3 * sssDiffMax`.
   - When it hits the opposite outward face of the same instance (`CommittedInstanceIndex() == targetInst`, `dot(wi, nExit) > 0`, `thick > 4e-3`), tests shadow visibility from `pExit` toward the light (`exitLit`) and adds Beer-Lambert backlit transmission into `indirectDiffuse` (which SVGF then denoises smoothly):
     $$\Delta \mathbf{L}_{\text{ind}} = \frac{k_D \cdot \text{albedo}}{\pi} \cdot \text{sss} \cdot \exp\!\left(-\frac{\text{thick}}{\max(\mathbf{d}_{\text{diff}}, 10^{-3})}\right) \cdot \text{exitLit} \cdot \big(0.30 + 0.70 \operatorname{sat}(\mathbf{n}_{\text{exit}} \cdot \omega_i)\big) \cdot \mathbf{L}_i$$
   - Also scales down GTAO strength (`aoStrength * (1 - 0.55 * sss)`) so crevices on translucent materials stay luminous.

---

## 5. Alpha Opacity, Cutout & Multi-Layer Compositing

Scene packing sets `SceneInfo::has_translucent` (`params[81]` in Verion PT, `params[9]` in Aerion) whenever any material has `opacity < 1.0` or `opacity_texture.is_some()`. When `false`, both engines skip opacity texture lookups completely.

### Verion Path Tracer (Stochastic Alpha)

- **Primary / Bounce Rays (`pt_core.slang`)**: Evaluates `opacityAt` at LOD `0.0` (finest mip so cutouts stay razor-sharp). If `opacity < 1.0 && rng.next() >= opacity`, the ray passes straight through (`org = hit + dir * 1e-4`) without shading (applying Beer-Lambert water absorption first if `volume_density > 0 && outside`).
- **Shadow Rays (`occluded`)**: Iterates up to `8` translucent layers using deterministic ray-origin/direction hashing (`pcg`-style avalanche hash) so partial opacity converges to smooth, soft translucent shadows without consuming the path's main PRNG stream.

### Aerion Real-Time Engine (Cutout + Deterministic Multi-Layer Compositing)

1. **Visibility Buffer Cutout (`vbuffer.slang`)**: Fragment shader `fsMain` samples `opacity * opacity_texture.x` and calls `discard` when `op < 0.005`, letting geometry behind fully transparent alpha-card borders write directly into the V-Buffer.
2. **Primary Multi-Layer Compositing (`resolve_direct.slang`)**: For translucent primary hits (`primOp < 0.995`), scales front-layer lighting by `primOp` and traces up to `4` hardware `RayQuery` layers behind it while `max(remain) > 0.02`, evaluating full textures (`SampleGrad`), normal maps, direct delta lighting, environment fill, and Beer-Lambert water attenuation per layer.
   - **G-Buffer / GI Guide Promotion**: For thin alpha cards (clouds, mist, wakes), once an opaque or dense layer behind (`opL >= 0.35` or `lVolDens > 0`) is hit, Aerion promotes that behind-layer's normal/depth/ID into `texGuideOut` and `texIdsOut` so `gi_trace` and SVGF stabilize the underlying surface rather than the thin card. Volume water keeps its own surface guide (`giWeight = 1.0`) so rippled reflections remain crisp.
3. **Shadow Rays (`shadowTransmittance`)**: Accumulates continuous deterministic transmittance `trans *= (1 - op)` across up to `8` layers (early exit below `0.005`). Secondary GI/reflection rays (`gi_trace.slang`) use up to `6` stochastic alpha skip hops (`opacityAtGi` at mip `1.0`).

---

## 6. Normal Mapping, Bump Mapping, Textures & UDIMs

### Texture Storage, Filtering & Color Spaces

- **IR & Color Space (`verion-scene::Image`, `plugins/blender/verion_blender/images.py`)**: All IR images store top-row-first linear RGB `f32` pixels. On import from Blender, images are vertically flipped (Blender is bottom-row-first), and images whose `colorspace_settings.name == "sRGB"` are converted to linear Rec.709 via `convert.srgb_to_linear`; `Non-Color` (normal, roughness, metallic, displacement, alpha) and linear images are copied verbatim.
- **GPU Format & Mipmaps (`TexHeap`)**: Up to `MAX_TEXTURES = 1024` material textures are packed to IEEE-754 `RGBA16Float` (`pack_rgba16f`) and uploaded with full mip chains ($\lfloor \log_2(\max(w, h)) \rfloor + 1$ levels) generated on the GPU (`MTLBlitCommandEncoder::generateMipmapsForTexture` on Metal, `vkCmdBlitImage` on Vulkan). The shared `linearSampler` uses hardware trilinear filtering (`Linear` min/mag/mip) with `Repeat` wrap addressing.
- **Filtering Mode**:
  - **Verion Path Tracer**: Uses ray-cone width estimation (`footprint = pathLen * pixelConeAngle / max(|dot(nOut, dir)|, 0.1) * uvPerWorld`) to compute explicit mip LOD via `SampleLevel` (except `opacityAt` and `sssExitShadingNormal`, which sample LOD `0.0`).
  - **Aerion (`resolve_direct.slang`)**: Computes analytic screen-space partial derivatives (`dUVdx`, `dUVdy`, clamped to length `0.5`) by intersecting neighbor pixel rays with the triangle plane, feeding hardware anisotropic/trilinear `SampleGrad`.

### Tangent-Space Normal Mapping

Both engines derive per-triangle tangent frames analytically from UV partial derivatives (`dPdu`, `dPdv`) orthogonalized against the interpolated vertex normal `ns` (`tg = normalize(dPdu - ns * dot(ns, dPdu))`), using glTF `+Y` up tangent convention (`bt = cross(ns, tg)`, flipped if `dot(bt, dPdv) > 0`). Decoded normals `nt = tex * 2 - 1` are scaled by `normal_scale` on X/Y and renormalized:

$$\mathbf{n}_s' = \operatorname{normalize}\!\big(n_{t,x} \cdot s \cdot \mathbf{T} + n_{t,y} \cdot s \cdot \mathbf{B} + n_{t,z} \cdot \mathbf{n}_s\big)$$

Both engines clamp grazing bent normals (`if dot(n, wo) < 0.05`, bend `n` toward `wo`) so specular/diffuse horizons never black out.

### Blender Bridge: Principled BSDF, Fast NumPy Node Evaluation & Bump/Normal Blending

`plugins/blender/verion_blender/materials.py` and `node_eval.py` translate Blender shader trees into Verion's `BaseBsdf`:
- **Supported Closures**: `Principled BSDF` (base color, metallic, roughness, IOR, transmission, coat, sheen, subsurface weight/radius/scale, emission, alpha, normal), `Diffuse`, `Glossy`, `Glass`, `Refraction`, `Emission`, `Transparent`, `ShaderNodeGroup`, and constant-factor `Mix Shader` (mixing with `Transparent BSDF` multiplies `opacity`).
- **Fast NumPy Subgraph Evaluator (`node_eval.py`)**: Before falling back to Cycles baking, image-driven subgraphs using `TexImage`, `ColorRamp` (`CONSTANT`, `LINEAR`, `EASE`, `B_SPLINE`/`CARDINAL`), `RGBToBW`, `Invert`, `Gamma`, `BrightContrast`, `SeparateColor`/`RGB`, `Math`, `MapRange`, `Mix`/`MixRGB`, `Value`, and `RGB` are evaluated at native resolution directly in NumPy. Only unsupported procedural subgraphs fall back to Cycles baking (`bake_material.py`, default `bake_size = 1024`).
- **Bump & Procedural Noise Conversion**:
  - `ShaderNodeBump` height images are converted to tangent-space normal maps (`height_to_normal`) via periodic central differences (`slope = distance * max(H, W) * 0.08`), normalized first, then blended with `(0, 0, 1)` by `strength` to match Blender's Bump law.
  - Procedural `ShaderNodeTexNoise -> Bump` chains synthesize a tileable `1024×1024` FBM height field (`tileable_noise_height`) with automatic UV tiling (`tile_repeat = max(1.0, Noise.Scale / 64.0)`).
  - Chained `Normal Map -> Bump` and `Material Output.Displacement` micro-detail are combined using **Reoriented Normal Mapping (`blend_normals_rnm`)**.
- **UV / Coordinate Mapping (`find_uv_mapping`)**: Extracts `ShaderNodeTexCoord` (`Generated`, `Object`, `UV`) + `ShaderNodeMapping` (scale -> XYZ Euler rotation -> translation) and supports both `FLAT` and `BOX` projections. Meshes without UV layers automatically receive normalized `Generated` `[0, 1]` planar UVs.
- **Volume Subgraph Extraction (`extract_volume`)**: Extracts `PrincipledVolume`, `VolumeAbsorption`, `VolumeScatter`, `MixShader`, and `AddShader`. Dense Surface + Volume shaders (`density > 0.5`, translucent/transmissive surface) wire into `volume_absorption` and `volume_density` with tinted water surface parameters (`opacity` clamped to `[0.22, 0.42]`).

### UDIM Tile Sets (`materials.py::udim_index`, `atlas_uvs`)

---

## 7. Production Rendering Extensions (Volumes, Hair, Subdivision & GPU Shader Graph)

### 7.1 Ray Visibility, Holdout, Shadow Catcher & Transparent Shadows
- **Per-instance ray visibility (`instance_flags`)**: Hardware TLAS masks (`VISIBLE_CAMERA`, `VISIBLE_DIFFUSE`, `VISIBLE_GLOSSY`, `VISIBLE_TRANSMISSION`, `VISIBLE_SHADOW`) plus matte flags (`HOLDOUT`, `SHADOW_CATCHER`), importable via glTF `node.extras.verion_*` and exported by `scripts/blend_to_glb.py`.
- **Shadow Catcher (`SHADOW_CATCHER`)**: Composites direct/HDRI shadow attenuation ratio onto the background plate on primary hits while remaining physically active for indirect GI bounces (`depth >= 1`).
- **Colored Transparent Shadows (`BaseBsdf::transparent_shadows`)**: Evaluates colored Fresnel transmittance through transmissive glass panes along NEE shadow rays (`shadowTransmittance`) in both Megakernel and Wavefront (`wf_shadow`).

### 7.2 Heterogeneous 3D Volumes (`VolumeGrid`, `shaders/include/volume.slang`)
- **Scene IR & I/O**: `VolumeGrid` (`verion-scene/src/volume.rs`) stores 3D extinction density, optional linear RGB emission (with Planckian `blackbody_rgb`), single-scattering albedo, Henyey–Greenstein anisotropy `g`, and world AABB. `verion-render-io/src/volume_io.rs` loads native `.vvol` files and uncompressed NanoVDB (`NanoVDB0` Float32) `.nvdb` files, and glTF `scene.extras.verion_volumes` supports file or procedural cloud/plume/homogeneous grids.
- **Unbiased Transport**: `verion-gpu/src/volume.rs` builds a conservative `+-1`-voxel-padded coarse `<= 16^3` DDA majorant macro-grid packed into `sceneExt`. `volume.slang` performs 3D DDA traversal with **Woodcock Delta Tracking** (free-flight + unbiased `L_e / sigma_maj` volumetric emission), **Ratio Tracking** (Novák et al. 2014) for volumetric shadows, exact **Henyey–Greenstein** phase sampling/evaluation, and **Volumetric NEE** via the SAOH Light Tree + Distant Lights + Environment Map. Compiled out completely via `volumesCompiled` when unused.

### 7.3 Hair Curves (`CurveSet`), Chiang (2016) Hair BSDF & Subdivision / Displacement
- **Hair Geometry (`verion-scene/src/curve.rs`)**: `CurveSet` tessellates Catmull–Rom cubic strands with parallel-transported frames into tapered tubes whose UV `+V` derivative (`dP/dv`) encodes the exact 3D fiber tangent `T`.
- **Chiang et al. (2016) Hair BSDF (`shaders/include/hair_bsdf.slang`)**: Full 4-lobe spherical fiber scattering (`R`, `TT`, `TRT`, and infinite internal bounce `TR^2T+` for exact 1.0 white-furnace energy conservation), supporting both physical eumelanin/pheomelanin absorption (`hair_melanin`, `hair_melanin_redness`) and direct color parameterization, cuticle scale tilt (`2°`), analytic inverse-CDF importance sampling, and Light Tree NEE.
- **Subdivision & True Displacement (`verion-scene/src/subdiv.rs`)**: Exact **Catmull–Clark** quad subdivision (`subdivide_catmull_clark`), **Loop** triangle subdivision (`subdivide_loop`) with boundary crease preservation, and true geometric vertex displacement (`displace_mesh`, `displace_mesh_image`) with smooth normal recomputation (also triggerable via glTF `node.extras.verion_subdiv`).

### 7.4 GPU Procedural Shader Node Graph VM (`ShaderGraph`, `shaders/include/shader_graph.slang`)
- Compact 16-register (`float4`) fixed 8-word bytecode VM stored in `sceneExt` and compiled out via `shaderGraphCompiled` on scenes without procedural graphs.
- Supported ops: `TexCoord` (`WorldPos`, `ObjectPos`, `Uv0`, `Normal`, `Incoming`), `Mapping`, `Const`, `Noise3D` (fBm + domain warping), `Voronoi3D` (`F1`, `SmoothF1`, `DistanceToEdge`), `Wave` (bands/rings), `Checker`, `ColorRamp`, `Mix`, `Math`, `Fresnel`, `LightPath` (`isCameraRay`, `isDiffuseRay`, `isGlossyRay`, `isTransmissionRay`), `BumpNoise` (3D central finite-difference tangent-plane normal perturbation), and `Output` (`BaseColor`, `Roughness`, `Metallic`, `Emission`).
- Importable via glTF `material.extras.verion_shader_graph` (presets or custom op graphs) and exported from Cycles procedural chains by `scripts/blend_to_glb.py`.

Verion supports UDIM textures transparently without requiring tiled hardware texture arrays in shaders:
1. `udim_layout` inspects `ShaderNodeTexImage` nodes with `image.source == "TILED"`, mapping each tile number $N$ to grid cell `(col, row) = ((N - 1001) % 10, (N - 1001) // 10)` and computing grid extents `(cols, rows)`.
2. `udim_index` loads every existing `<UDIM>` tile file from disk, applies the image's color space (`sRGB` -> linear or `Non-Color`), resizes mismatched tiles to `(max_tw, max_th)`, and packs all tiles into a single contiguous float32 atlas image `(rows * th, cols * tw, 4)` (placing tile row `r` from the bottom at `y0 = (rows - 1 - r) * th`).
3. During mesh sync (`sync.py`), `atlas_uvs` divides the mesh's UVs by `[cols, rows]` before the vertical `1.0 - v` flip, mapping Blender's `[c, c+1] × [r, r+1]` UDIM coordinates cleanly into `[0, 1]^2` atlas space.
4. *Limitation*: UDIM alpha channels (`opacity_texture`) are currently unsupported (`alpha_of` warns and renders opaque).

---

## 7. True Geometric Displacement (Blender Bridge)

When a Blender material sets `displacement_method` to `'DISPLACEMENT'` or `'BOTH'` and links an image-driven height graph into `Material Output -> Displacement -> ShaderNodeDisplacement (Height, Midlevel, Scale)` with `|Scale| > 1e-6`, Verion performs **true CPU geometric vertex displacement** during mesh extraction (`plugins/blender/verion_blender/sync.py::mesh_parts` and `node_eval.py::displace_mesh_multi`):

1. **Whole-Mesh Shared-Vertex Accumulation (Seam-Free Multi-Slot Displacement)**:
   Multi-material meshes (such as cliffs and islands where a steep cliff slot meets a plateau snow slot along shared vertices) would crack if each material slot displaced its triangles independently. Instead, `sync.py` first resolves per-slot UVs (including `Mapping` and UDIM atlas transforms) for every material slot on the object, collects all `(part_tv, part_uvs, height_2d, midlevel, scale)` tuples into `slot_disps`, and calls `displace_mesh_multi` once over the whole mesh's shared vertex array `co`:
   - For each slot, `sample_height_bilinear` performs repeat-wrapped bilinear lookup at top-row-first corner UVs.
   - Scalar displacements $(h - \text{midlevel}) \cdot \text{scale}$ are accumulated into shared per-vertex arrays `disp_sum` and `disp_cnt` via `np.add.at`, then averaged (`disp_sum / disp_cnt`) so shared vertices along slot boundaries move identically with zero seams or cracks.
   - Smooth vertex normals `v_norm` are averaged from all incident corner normals across the entire mesh, and vertices are displaced along `v_norm`:
     $$\mathbf{p}'_v = \mathbf{p}_v + \hat{\mathbf{n}}_v \cdot \bar{d}_v$$
2. **Smooth Normal Recomputation**: After displacement, area-weighted face cross products are accumulated across all displaced triangles (`np.add.at(new_vn, tris[:, k], fn)`), normalized per shared vertex, and scattered back to triangle corners (`new_vn[tv]`).
3. **Sub-Vertex Micro-Relief Preservation**: Because `materials.py::_apply_displacement_bump` still converts the displacement height map into a tangent-space normal map (scaled by `detail_mult = 0.85` when geometric displacement ran, RNM-blended with any existing normal map), 2K/4K displacement maps retain crisp grooves finer than the underlying vertex density on top of the true displaced silhouette.
4. **Corner Welding in Scene IR (`verion-scene::Mesh::from_corners_with_face_sdf`)**: Displaced parts are passed to `Scene::add_mesh_corners`, which hashes `(vertex_index, normal_bits, uv_bits, face_sdf_bits)` to weld smooth shared edges while preserving UV seams and hard edges cleanly in the GPU vertex buffers.
