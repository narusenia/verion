<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/banner_dark.png">
    <img alt="Verion: 3D Rendering Engine" src="assets/brand/banner_light.png" width="640">
  </picture>
</p>

# Verion

**Verion** is a GPU rendering suite written in Rust for DCC applications (Blender 4.5–5.2 LTS today; Cinema 4D and Maya planned via C-API). Its core philosophy is **Art-Directable Physical Rendering**: physically based light transport paired with continuous, per-material stylization inside a single engine.

The repository contains two engines that share one scene graph (`verion-scene`), one material & stylization model, and one Slang shader pipeline:

- **Verion Path Tracer** (`verion-gpu-metal`, `verion-gpu-vulkan`) — Unbiased GPU path tracer (Megakernel and Wavefront) with NEE + MIS, ReSTIR DI/GI, adaptive sampling, Intel OIDN denoising, volumetric Random-Walk SSS, Beer-Lambert water absorption, physical thin-lens DoF, and Motion Blur.
- **Aerion Real-Time Engine** (`aerion-core`, `aerion-metal`) — Lumen-inspired 60 FPS hybrid renderer on Metal featuring GPU-driven frustum/Hi-Z culling, Visibility Buffer + RayQuery direct lighting, Hybrid Multi-Bounce Dynamic GI (Spatial Hash Grid Radiance Cache), short-range multi-bounce GTAO, per-lobe SVGF + À-Trous denoising, decoupled joint-bilateral upsampling, and full parity with Verion's GPU Stylization and Post-Processing passes.

---

## Art-Directable Physical Rendering

Rather than splitting photorealistic and anime/stylized workflows into separate renderers, Verion decomposes first-hit lighting into physical AOVs (`LightingAovs`: direct diffuse, indirect GI, specular, transmission, emission, shadow visibility, and 4 ranked per-light slots) and lets each material blend continuously between physical PBR and stylized NPR layers.

| Capability | Description | Engine Support |
|---|---|---|
| **Principled PBR + Multiscattering** | Isotropic GGX VNDF, Kulla-Conty energy compensation, metallic, clearcoat, Charlie sheen, dispersion | Verion PT & Aerion |
| **Volumetric SSS & Water** | Chiang (2016) Volumetric Random-Walk SSS, Aerion backlit SSS, Beer-Lambert homogeneous volume absorption | Verion PT & Aerion |
| **Geometry & Textures** | Normal/RNM bump mapping, UDIM atlases, multi-layer alpha compositing, crack-free CPU geometric displacement | Verion PT & Aerion |
| **Hybrid NPR Stylization** | `HybridSurface` blend, `ToonRamp`, `ShadowPalette`, `RimLight`, `MatCap`, `StylizedSpecular`, `FaceShadow`, `HairHighlight`, `OutlineStyle` | Verion PT & Aerion |
| **Camera & Post-Processing** | Thin-lens optical Bokeh DoF (physical & adaptive 24/48/64-tap IGN), physical & 16-tap depth-aware Motion Blur, FXAA 3.11, HDR bloom, CA, color grade, vignette, grain, sharpen | Verion PT & Aerion |
| **Acceleration & Denoising** | ReSTIR DI/GI, per-pixel adaptive sampling, Intel OIDN 2.x, Aerion per-lobe SVGF + À-Trous + Hybrid GI cache | Verion PT / Aerion |
| **Reference Mode** | Strictly bypasses all stylization and AI approximations; non-physical outputs are tagged in OpenEXR metadata | Verion PT |

---

## Architecture Overview

| Layer | Technology | Notes |
|---|---|---|
| **Host Language** | Rust (Edition 2024, 14-crate workspace) | `unsafe_code = "deny"` workspace-wide; localized to GPU/FFI/OIDN crates |
| **GPU Backends** | Metal Ray Tracing (Apple Silicon M3+) & Vulkan Ray Tracing (RTX) | Unified `RayTracingBackend` / `Accumulation` traits in `verion-gpu` |
| **Shaders** | Slang (`shaders/*.slang`, `shaders/aerion/*.slang`) | Single source compiled to MSL and SPIR-V with checksum verification |
| **Scene & I/O** | glTF 2.0 + `VERION_materials_stylization` JSON extension, HDRI, OpenEXR | Multi-layer linear EXR output with beauty, lighting, G-Buffer AOVs, and metadata |
| **Tools & Bindings** | Blender Add-on (`verion-py`), Interactive Viewer (`egui`/`winit`), `render-cli`, C-API (`verion-capi`) | Full Blender 4.5 & 5.2 LTS extension packaging via `scripts/package_blender.sh` |

---

## Quick Start

Tools and tasks are managed with [mise](https://mise.jdx.dev):

```sh
# Install toolchain (Rust, Slang, Python, maturin, cargo-deny, lefthook)
mise install

# Canonical verification: rustfmt + clippy + cargo-deny + workspace tests
mise run check

# Verify compiled Metal & Vulkan shaders match Slang sources
mise run shaders:check

# Launch the interactive viewer (supports both Verion PT and Aerion)
cargo run --release -p verion-viewer -- scenes/cornell_box.gltf

# Render a scene from the CLI to OpenEXR
cargo run --release -p verion-render-cli -- scenes/cornell_box.gltf -o out.exr --samples 64

# Build and smoke-test the Blender extension zip
sh scripts/package_blender.sh
```

> **Optional OIDN Denoising**: Install Intel Open Image Denoise 2.x (`brew install open-image-denoise` on macOS, or set `VERION_OIDN_LIB`). Everything builds and runs without it; `--denoise` is enabled automatically when the library is present.

---

## Documentation

Start at the **[Documentation Index](docs/README.md)**, or jump directly to the **Reference Manual**:

- **[Architecture & Shader Pipeline](docs/reference/architecture.md)** — Workspace crates, dependency graph, backend contracts, Slang shader inventory, and build workflows
- **[Materials, BSDF, SSS, Water & Displacement](docs/reference/materials.md)** — `BaseBsdf`, GGX multiscattering, Random-Walk SSS, water volumes, alpha, UDIM, and displacement
- **[Stylization & Hybrid NPR](docs/reference/stylization.md)** — `LightingAovs`, `HybridSurface`, all 8 stylization layers, outlines, and glTF extension
- **[Camera, Bokeh DoF, Motion Blur & Post-Processing](docs/reference/camera-and-postprocess.md)** — Thin-lens camera, optical Bokeh DoF, Motion Blur, FXAA, `PostGrade`, and OpenEXR output
- **[Aerion Real-Time Engine](docs/reference/aerion.md)** — RenderGraph DAG, GPU culling, V-Buffer, Hybrid Dynamic GI, GTAO, SVGF, and decoupled upsampling
- **[Tools, Blender Add-on, Viewer, CLI & APIs](docs/reference/tools-and-api.md)** — Blender extension, Viewer shortcuts, CLI flags, Python bindings, and C-API

Additional documentation: [Rendering Techniques Guide](docs/guide/rendering-techniques.md) · [Specifications](docs/specifications/architecture.md) · [Requirements](docs/requirements/overview.md) · [Verion Roadmap](docs/implementation/roadmap.md) · [Aerion Roadmap](docs/implementation/aerion/roadmap.md) · [ADRs](docs/adr/)

---

## License

Undecided. External distribution (potentially an open-core model) is under consideration once third-party GPU SDK redistribution terms are finalized. Until then, all workspace dependencies are verified via `cargo-deny` to permit commercial redistribution. See [ADR-0004](docs/adr/0004-positioning-and-license-deferral.md).
