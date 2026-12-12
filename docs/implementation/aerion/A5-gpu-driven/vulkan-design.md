# Aerion Vulkan Backend (`crates/aerion-vulkan`) Design

## 1. Goal & Scope

Bring Aerion's real-time hybrid GI + Stylized PBR pipeline (`A1`–`A6`) to Windows and Linux Vulkan 1.2 hardware ray-tracing GPUs (`crates/aerion-vulkan`) and wire it into `verion-py` (Blender add-on), `verion-viewer`, and `verion-capi`.

### Architectural Invariants
- **Single-source Slang (ADR-0002)**: Compile `shaders/aerion/*.slang` verbatim into SPIR-V 1.5 (`crates/aerion-vulkan/shaders/*.spv` + `sources.cksum`) alongside Metal MSL (`crates/aerion-metal/shaders/*.metal`).
- **Crate dependency boundaries**: API-independent crates (`verion-scene`, `verion-gpu`, `aerion-core`) have zero Vulkan dependencies. Only `verion-gpu-vulkan` and `aerion-vulkan` allow `unsafe_code`.
- **Non-breaking Verion PT baseline**: Vulkan devices lacking Aerion-only features still initialize `VulkanContext` for Verion Path Tracer; `aerion_vulkan::AerionRenderer::new(&ctx)` checks `DeviceInfo::aerion_missing` and returns `Error::Unsupported` cleanly.

---

## 2. Verified Slang-to-SPIR-V & Vulkan Requirements

All 12 shaders in `shaders/aerion/*.slang` compile cleanly to SPIR-V 1.5 (`slangc 2026.21`) without source modifications:

- **`vbuffer.slang`**: Compiled with both entry points (`-entry vsMain -stage vertex -entry fsMain -stage fragment`) into a single `vbuffer.spv` module so `set=0` (`0..4`) and `set=1` (`TexHeap`) bindings align identically across vertex and fragment stages.
- **11 compute shaders**: Compiled with `-target spirv -profile spirv_1_5 -capability spvRayQueryKHR -entry <name> -stage compute`.
- **Shared Verion shaders**: `stylize_ambient.spv`, `stylize.spv`, and `postprocess.spv` are reused directly from `verion_gpu_vulkan::SHADERS`.

### Vulkan Device Features (Verified from SPIR-V Capabilities)
- `PhysicalDeviceFeatures::geometry_shader`: Required by fragment `SV_PrimitiveID` (`OpCapability Geometry` in `vbuffer.spv`).
- `PhysicalDeviceVulkan11Features::shader_draw_parameters`: Required by `SV_StartInstanceLocation` (`OpCapability DrawParameters` in `vbuffer.spv`).
- `PhysicalDeviceFeatures::draw_indirect_first_instance`: Required by `cull_indirect.slang` writing `VkDrawIndexedIndirectCommand::first_instance`.
- `PhysicalDeviceFeatures::shader_storage_image_write_without_format` and `shader_storage_image_read_without_format`: Required by `RWTexture2D` storage images without explicit format qualifiers.
- `PhysicalDeviceFeatures::multi_draw_indirect` (optional): When supported, V-Buffer rasterization issues a single `vkCmdDrawIndexedIndirect(cmd, buf, 0, draw_count, 20)` call; otherwise falls back to a per-instance loop.

### Coordinate System & V-Buffer RenderPass
- `aerion_core::CameraMatrices` emits Metal-compatible NDC (`+Y = up`, `Z ∈ [0, 1]`).
- `aerion-vulkan` uses Vulkan 1.1 core **Negative Viewport Height** (`y = height`, `height = -height`, `min_depth = 0.0`, `max_depth = 1.0`) with `CullModeFlags::NONE`, preserving 100% identical projection matrices, frustum planes, Hi-Z bounds, UV orientation, and motion vectors with zero shader changes.
- Uses a single static Vulkan 1.2 `VkRenderPass` (`Color0: R32G32_UINT`, `Depth: D32_SFLOAT`) + cached `VkFramebuffer` per resolution (no Vulkan 1.3 `dynamic_rendering` extension required).

---

## 3. Shared Core & Backend Boundaries

1. **`aerion-core`**: Hosts `RenderOptions` (shared by both `aerion-metal` and `aerion-vulkan`).
2. **`verion-gpu-vulkan`**:
   - Extends `reflect.rs` with `Kind::StorageImage` (`OpTypeImage` `Sampled == 2`) and `Kind::UniformBuffer` (`StorageClass::Uniform == 2`).
   - Records `DeviceInfo::aerion_missing` and `DeviceInfo::multi_draw_indirect` in `context.rs` and enables supported Aerion features on device creation.
   - Exposes `accel`, `buffer`, `texture`, `reflect`, `shaders`, and context accessors (`device`, `accel`, `physical`, `allocator`, `submit`, `check_fits`, `note_upload`) symmetrically to `verion-gpu-metal`.
3. **`aerion-vulkan`** (`#![cfg(not(target_os = "macos"))]`):
   - `shaders.rs`: Embedded `.spv` table + GPU-free SPIR-V reflection unit tests.
   - `image.rs`: `VkImage` + `gpu_allocator` wrapper with full/per-mip `VkImageView` and layout tracking.
   - `pipeline.rs`: Compute pipeline (supporting `writeLightingCompiled` specialization constant id `0`), V-Buffer graphics pipeline, and per-frame resettable `FrameDescriptorPool`.
   - `graph.rs`: `VulkanGraphExecutor` recording one `vk::CommandBuffer` per frame with automatic `vkCmdPipelineBarrier` transitions and `vk::QueryPool` (`TIMESTAMP`) per-pass GPU profiling.
   - `scene.rs`: `VulkanRenderScene` mirroring `MetalRenderScene` (differential `UpdatePlan`, BLAS/TLAS, `TextureSet`, `prev_positions`/`prev_instances`, `InstanceBounds`, GPU draw items, `active_slot_mask`).
   - `renderer.rs`: `AerionRenderer` mirroring `aerion-metal`'s exact public API (`new`, `render`, `last_cull_stats`, `read_beauty`, `read_aovs`, `read_lighting`, `reset_history`) and executing all A1–A5 passes including 2-dispatch 5-mip `groupshared` Hi-Z and fused `upsample_stylize`.

---

## 4. Frontend Wiring & Verification

- `verion-py`, `verion-capi`, and `verion-viewer` link `aerion-vulkan` under `cfg(not(target_os = "macos"))` via unified platform type aliases (`AerionContext`, `AerionRenderScene`, `AerionRenderer`).
- `verion_py::aerion_available()` and `verion_aerion_available()` return `true` on both macOS and Windows/Linux; unsupported Vulkan GPUs report `Error::Unsupported` when starting a session.
- `scripts/aerion_shaders.sh` gains `build` / `check` modes generating both `.metal` and `.spv` + `sources.cksum`, wired into `mise run shaders:check`.
- CI (`macos-latest` and `windows-latest`) verifies formatting, clippy, deny, and GPU-free SPIR-V reflection tests; `mise run test:gpu` runs `#[ignore]` GPU integration tests (`a1_direct` through `a5_culling`) on Vulkan RT hardware with `VERION_VULKAN_VALIDATION=1`.
