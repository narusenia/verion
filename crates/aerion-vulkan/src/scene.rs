//! GPU-resident scene representation synced differentially from `verion_scene::Scene` for Vulkan.

use aerion_core::{CameraMatrices, DrawItem, InstanceBounds, SceneSyncReport};
use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu::pack::{self, MeshRange, SceneInfo, View};
use verion_gpu_vulkan::{
    Accel, Buffer, Error, TextureSet, Upload, VulkanContext, build_blases, build_tlas, bytes_of,
};
use verion_scene::{Changes, Scene};

use crate::upload_device;

/// Environment map tables for direct/IBL lighting (empty when the scene has none).
pub struct EnvMapBuffers {
    pub pixels: Buffer,
    pub marginal: Buffer,
    pub conditional: Buffer,
}

/// GPU-resident geometry, material, texture, lighting, and ray-tracing AS tables shared between
/// Aerion's Raster Visibility Buffer pass and Compute Resolve / RayQuery passes on Vulkan.
pub struct VulkanRenderScene {
    ctx: VulkanContext,
    tlas: Accel,
    blases: Vec<Accel>,
    meshes: Vec<MeshRange>,
    mesh_bounds: Vec<([f32; 3], [f32; 3])>,
    draw_items: Vec<DrawItem>,
    gpu_draw_items: Buffer,
    instance_bounds: Buffer,
    triangle_count: usize,
    texture_images: Vec<usize>,
    env_key: Option<(usize, u32)>,
    positions: Buffer,
    prev_positions: Option<Buffer>,
    indices: Buffer,
    instances: Buffer,
    prev_instances: Buffer,
    materials: Buffer,
    lights: Buffer,
    emitters: Buffer,
    emit_cdf: Buffer,
    env: EnvMapBuffers,
    uvs: Buffer,
    vnormals: Buffer,
    vface_sdf: Buffer,
    textures: TextureSet,
    tex_info: Buffer,
    info: SceneInfo,
    active_slot_mask: u32,
    view: View,
    prev_view: Option<View>,
    camera_rev: u64,
    scene_rev: u64,
    lighting_rev: u64,
}

const SSBO: vk::BufferUsageFlags = vk::BufferUsageFlags::STORAGE_BUFFER;
const POS_USAGE: vk::BufferUsageFlags = vk::BufferUsageFlags::from_raw(
    vk::BufferUsageFlags::STORAGE_BUFFER.as_raw()
        | vk::BufferUsageFlags::TRANSFER_SRC.as_raw()
        | vk::BufferUsageFlags::TRANSFER_DST.as_raw()
        | vk::BufferUsageFlags::ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_KHR.as_raw(),
);
const IDX_USAGE: vk::BufferUsageFlags = vk::BufferUsageFlags::from_raw(
    vk::BufferUsageFlags::INDEX_BUFFER.as_raw()
        | vk::BufferUsageFlags::STORAGE_BUFFER.as_raw()
        | vk::BufferUsageFlags::TRANSFER_DST.as_raw()
        | vk::BufferUsageFlags::ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_KHR.as_raw(),
);

impl VulkanRenderScene {
    /// Uploads `scene` to Vulkan buffers, builds BLAS/TLAS, and generates indexed [`DrawItem`]s.
    pub fn from_scene(
        ctx: &VulkanContext,
        scene: &Scene,
    ) -> Result<(Self, SceneSyncReport), Error> {
        let before = ctx.memory().uploaded;
        let packed = pack::pack(scene).map_err(Error::Scene)?;

        let mesh_bounds = compute_mesh_bounds(scene);
        let (draw_items, triangle_count) = build_draw_items(scene, &packed.meshes);
        let prev_inst_table = pack::pack_prev_instances(scene);

        let mut up = Upload::new(ctx);
        let positions = up.buffer(&packed.positions, POS_USAGE, "aerion positions")?;
        let indices = up.buffer(&packed.indices, IDX_USAGE, "aerion indices")?;
        let instances = up.buffer(&packed.instances, SSBO, "aerion instances")?;
        let prev_instances = up.buffer(&prev_inst_table, SSBO, "aerion prev_instances")?;
        let materials = up.buffer(&packed.materials, SSBO, "aerion materials")?;
        let lights = up.buffer(&packed.lights, SSBO, "aerion lights")?;
        let emitters = up.buffer(&packed.emitters, SSBO, "aerion emitters")?;
        let emit_cdf = up.buffer(&packed.emit_cdf, SSBO, "aerion emit_cdf")?;
        let env_pixels = up.buffer(&packed.env.pixels, SSBO, "aerion env pixels")?;
        let env_marginal = up.buffer(&packed.env.marginal, SSBO, "aerion env marginal")?;
        let env_conditional = up.buffer(&packed.env.conditional, SSBO, "aerion env conditional")?;
        let uvs = up.buffer(&packed.uvs, SSBO, "aerion uvs")?;
        let vnormals = up.buffer(&packed.vnormals, SSBO, "aerion vnormals")?;
        let vface_sdf = up.buffer(&packed.vface_sdf, SSBO, "aerion vface_sdf")?;
        let tex_info = up.buffer(&packed.tex_info, SSBO, "aerion tex_info")?;
        let gpu_draw_items =
            up.buffer(&pack_gpu_draw_items(&draw_items), SSBO, "aerion draw_items")?;
        let instance_bounds = up.buffer(
            &build_instance_bounds(&draw_items, &mesh_bounds),
            SSBO,
            "aerion instance_bounds",
        )?;
        up.flush()?;

        let blases = build_blases(ctx, &positions, &indices, &packed.meshes)?;
        let tlas = build_tlas(ctx, &blases, &packed.tlas)?;
        let textures = TextureSet::from_scene(ctx, scene, &packed.texture_images)?;

        let blas_count = blases.len();
        let mesh_count = scene.meshes().len();
        let instance_count = draw_items.len();
        let active_slot_mask = compute_slot_mask(&packed.lights, &packed.info);

        let render_scene = Self {
            ctx: ctx.clone(),
            positions,
            prev_positions: None,
            indices,
            instances,
            prev_instances,
            tlas,
            blases,
            meshes: packed.meshes,
            mesh_bounds,
            draw_items,
            gpu_draw_items,
            instance_bounds,
            triangle_count,
            texture_images: packed.texture_images,
            env_key: pack::env_key(scene),
            materials,
            lights,
            emitters,
            emit_cdf,
            env: EnvMapBuffers {
                pixels: env_pixels,
                marginal: env_marginal,
                conditional: env_conditional,
            },
            uvs,
            vnormals,
            vface_sdf,
            textures,
            tex_info,
            info: packed.info,
            active_slot_mask,
            view: packed.view,
            prev_view: scene.prev_frame().map(|p| View::new(&p.camera)),
            camera_rev: 1,
            scene_rev: 1,
            lighting_rev: 1,
        };

        let bytes_uploaded = ctx.memory().uploaded.saturating_sub(before) as usize;
        let report = SceneSyncReport {
            meshes: mesh_count,
            instances: instance_count,
            triangles: triangle_count,
            blases_rebuilt: blas_count,
            tlas_rebuilt: true,
            materials_updated: true,
            bytes_uploaded,
        };
        Ok((render_scene, report))
    }

    /// Applies incremental `changes` from `scene`, rebuilding only what `pack::UpdatePlan` marks dirty.
    pub fn update(&mut self, scene: &Scene, changes: &Changes) -> Result<SceneSyncReport, Error> {
        let plan = pack::UpdatePlan::new(changes);
        if !changes.is_empty() {
            self.camera_rev += 1;
            self.scene_rev += 1;
        }
        if plan.full || plan.vertices || plan.materials || plan.lights || plan.emitters || plan.tlas
        {
            self.lighting_rev += 1;
        }
        if plan.camera {
            self.view = View::new(scene.camera());
        }
        self.prev_view = scene.prev_frame().map(|p| View::new(&p.camera));
        if scene.prev_frame().is_some() {
            let prev_inst = pack::pack_prev_instances(scene);
            self.prev_instances =
                upload_device(&self.ctx, &prev_inst, SSBO, "aerion prev_instances")?;
        }

        if plan.full {
            let (mut fresh, report) = Self::from_scene(&self.ctx, scene)?;
            fresh.camera_rev = self.camera_rev;
            fresh.scene_rev = self.scene_rev;
            fresh.lighting_rev = self.lighting_rev;
            *self = fresh;
            return Ok(report);
        }

        let before = self.ctx.memory().uploaded;
        let mut report = SceneSyncReport {
            meshes: scene.meshes().len(),
            instances: self.draw_items.len(),
            triangles: self.triangle_count,
            ..SceneSyncReport::default()
        };

        if plan.vertices {
            let pos_size = self.positions.size();
            let snap = Buffer::new(
                &self.ctx,
                pos_size,
                SSBO | vk::BufferUsageFlags::TRANSFER_DST,
                MemoryLocation::GpuOnly,
                "aerion prev_positions",
            )?;

            // Collect staged per-mesh vertex attribute updates and submit snapshot + copies in one batch.
            let ctx = &self.ctx;
            let mut staged: Vec<(Buffer, vk::Buffer, u64, u64)> = Vec::new();
            for &m in &plan.blases {
                let mesh = &scene.meshes()[m];
                let r = self.meshes[m];
                let base = u64::from(r.vertex_offset);
                let vc = r.vertex_count as usize;
                let mut push = |floats: Vec<f32>, dst: vk::Buffer, per: u64| -> Result<(), Error> {
                    let bytes = bytes_of(&floats);
                    let len = bytes.len() as u64;
                    if len == 0 {
                        return Ok(());
                    }
                    let mut stg = Buffer::new(
                        ctx,
                        len,
                        vk::BufferUsageFlags::TRANSFER_SRC,
                        MemoryLocation::CpuToGpu,
                        "aerion vertex staging",
                    )?;
                    stg.mapped()[..bytes.len()].copy_from_slice(bytes);
                    ctx.note_upload(len);
                    staged.push((stg, dst, base * per * 4, len));
                    Ok(())
                };
                let pos_f: Vec<f32> = mesh
                    .positions()
                    .iter()
                    .take(vc)
                    .flatten()
                    .copied()
                    .collect();
                let uv_f: Vec<f32> = match mesh.uvs() {
                    Some(uv) => uv.iter().take(vc).flatten().copied().collect(),
                    None => vec![0.0; vc * 2],
                };
                let nrm_f: Vec<f32> = match mesh.normals() {
                    Some(n) => n.iter().take(vc).flatten().copied().collect(),
                    None => vec![0.0; vc * 3],
                };
                let sdf_f: Vec<f32> = match mesh.face_sdf() {
                    Some(s) => s.iter().take(vc).copied().collect(),
                    None => vec![-1.0; vc],
                };
                push(pos_f, self.positions.raw, 3)?;
                push(uv_f, self.uvs.raw, 2)?;
                push(nrm_f, self.vnormals.raw, 3)?;
                push(sdf_f, self.vface_sdf.raw, 1)?;
            }

            self.ctx.submit(|d, cmd| {
                // SAFETY: all source/destination buffers outlive the submission.
                unsafe {
                    d.cmd_copy_buffer(
                        cmd,
                        self.positions.raw,
                        snap.raw,
                        &[vk::BufferCopy::default().size(pos_size)],
                    );
                    let bar = vk::MemoryBarrier::default()
                        .src_access_mask(vk::AccessFlags::TRANSFER_READ)
                        .dst_access_mask(vk::AccessFlags::TRANSFER_WRITE);
                    d.cmd_pipeline_barrier(
                        cmd,
                        vk::PipelineStageFlags::TRANSFER,
                        vk::PipelineStageFlags::TRANSFER,
                        vk::DependencyFlags::empty(),
                        &[bar],
                        &[],
                        &[],
                    );
                    for (stg, dst, dst_off, len) in &staged {
                        d.cmd_copy_buffer(
                            cmd,
                            stg.raw,
                            *dst,
                            &[vk::BufferCopy::default().dst_offset(*dst_off).size(*len)],
                        );
                    }
                }
            })?;
            self.prev_positions = Some(snap);

            if !plan.blases.is_empty() {
                let dirty_ranges: Vec<MeshRange> =
                    plan.blases.iter().map(|&m| self.meshes[m]).collect();
                let rebuilt =
                    build_blases(&self.ctx, &self.positions, &self.indices, &dirty_ranges)?;
                for (&m, blas) in plan.blases.iter().zip(rebuilt) {
                    self.blases[m] = blas;
                    self.mesh_bounds[m] = mesh_aabb(scene.meshes()[m].positions());
                    report.blases_rebuilt += 1;
                }
            }
            if !plan.instances {
                self.instance_bounds = upload_device(
                    &self.ctx,
                    &build_instance_bounds(&self.draw_items, &self.mesh_bounds),
                    SSBO,
                    "aerion instance_bounds",
                )?;
            }
        } else {
            self.prev_positions = None;
        }

        if plan.materials {
            let mut m = pack::pack_materials(scene, false).map_err(Error::Scene)?;
            self.materials = upload_device(&self.ctx, &m.materials, SSBO, "aerion materials")?;
            self.info.has_translucent = m.has_translucent;
            report.materials_updated = true;
            if m.images != self.texture_images {
                m = pack::pack_materials(scene, true).map_err(Error::Scene)?;
                self.textures = TextureSet::from_scene(&self.ctx, scene, &m.images)?;
                self.tex_info = upload_device(&self.ctx, &m.tex_info, SSBO, "aerion tex_info")?;
                self.texture_images = m.images;
            }
        }

        if plan.lights {
            let table = pack::pack_lights(scene);
            self.lights = upload_device(&self.ctx, &table.lights, SSBO, "aerion lights")?;
            self.info.light_count = table.count as u32;
            self.info.sky = table.sky;
            self.info.virtual_light = table.virtual_light;
            self.info.transparent_background = table.transparent_background;
            (self.info.volume_offset, self.info.volume_count) = table.volumes;
            self.info.particle_map_offset = table.particle_map_offset;
            self.active_slot_mask = compute_slot_mask(&table.lights, &self.info);
            let key = pack::env_key(scene);
            if key != self.env_key {
                let env = pack::pack_env(scene).map_err(Error::Scene)?;
                let mut up = Upload::new(&self.ctx);
                let pixels = up.buffer(&env.pixels, SSBO, "aerion env pixels")?;
                let marginal = up.buffer(&env.marginal, SSBO, "aerion env marginal")?;
                let conditional = up.buffer(&env.conditional, SSBO, "aerion env conditional")?;
                up.flush()?;
                self.env = EnvMapBuffers {
                    pixels,
                    marginal,
                    conditional,
                };
                self.info.env_width = env.width;
                self.info.env_height = env.height;
                self.info.env_pdf_scale = env.pdf_scale;
                self.env_key = key;
            }
        }

        let mut bases = None;
        if plan.emitters {
            let e = pack::pack_emitters(scene);
            let mut up = Upload::new(&self.ctx);
            self.emitters = up.buffer(&e.words, SSBO, "aerion emitters")?;
            self.emit_cdf = up.buffer(&e.cdf, SSBO, "aerion emit_cdf")?;
            up.flush()?;
            self.info.emitter_count = e.count();
            if self.info.emitter_count > 0 {
                self.active_slot_mask |= 1u32 << 3;
            }
            bases = Some(e.bases);
        }

        if plan.instances {
            let bases = match bases {
                Some(b) => b,
                None => pack::pack_emitters(scene).bases,
            };
            let (table, tlas_insts) = pack::pack_instances(scene, &self.meshes, &bases);
            let (items, tris) = build_draw_items(scene, &self.meshes);
            let mut up = Upload::new(&self.ctx);
            self.instances = up.buffer(&table, SSBO, "aerion instances")?;
            self.gpu_draw_items =
                up.buffer(&pack_gpu_draw_items(&items), SSBO, "aerion draw_items")?;
            self.instance_bounds = up.buffer(
                &build_instance_bounds(&items, &self.mesh_bounds),
                SSBO,
                "aerion instance_bounds",
            )?;
            up.flush()?;
            self.draw_items = items;
            self.triangle_count = tris;
            report.instances = self.draw_items.len();
            report.triangles = self.triangle_count;
            if plan.tlas {
                self.tlas = build_tlas(&self.ctx, &self.blases, &tlas_insts)?;
                report.tlas_rebuilt = true;
            }
        }

        report.bytes_uploaded = self.ctx.memory().uploaded.saturating_sub(before) as usize;
        Ok(report)
    }

    pub fn ctx(&self) -> &VulkanContext {
        &self.ctx
    }

    pub fn draw_items(&self) -> &[DrawItem] {
        &self.draw_items
    }

    pub fn gpu_draw_items(&self) -> &Buffer {
        &self.gpu_draw_items
    }

    pub fn instance_bounds(&self) -> &Buffer {
        &self.instance_bounds
    }

    pub fn mesh_count(&self) -> usize {
        self.meshes.len()
    }

    pub fn instance_count(&self) -> usize {
        self.draw_items.len()
    }

    pub fn triangle_count(&self) -> usize {
        self.triangle_count
    }

    pub fn tlas(&self) -> &Accel {
        &self.tlas
    }

    pub fn blases(&self) -> &[Accel] {
        &self.blases
    }

    pub fn positions(&self) -> &Buffer {
        &self.positions
    }

    pub fn prev_positions(&self) -> Option<&Buffer> {
        self.prev_positions.as_ref()
    }

    pub fn indices(&self) -> &Buffer {
        &self.indices
    }

    pub fn vnormals(&self) -> &Buffer {
        &self.vnormals
    }

    pub fn uvs(&self) -> &Buffer {
        &self.uvs
    }

    pub fn vface_sdf(&self) -> &Buffer {
        &self.vface_sdf
    }

    pub fn instances(&self) -> &Buffer {
        &self.instances
    }

    pub fn prev_instances(&self) -> &Buffer {
        &self.prev_instances
    }

    pub fn materials(&self) -> &Buffer {
        &self.materials
    }

    pub fn lights(&self) -> &Buffer {
        &self.lights
    }

    pub fn emitters(&self) -> &Buffer {
        &self.emitters
    }

    pub fn emit_cdf(&self) -> &Buffer {
        &self.emit_cdf
    }

    pub fn env(&self) -> &EnvMapBuffers {
        &self.env
    }

    pub fn textures(&self) -> &TextureSet {
        &self.textures
    }

    pub fn tex_info(&self) -> &Buffer {
        &self.tex_info
    }

    pub fn info(&self) -> &SceneInfo {
        &self.info
    }

    pub fn active_slot_mask(&self) -> u32 {
        self.active_slot_mask
    }

    pub fn view(&self) -> &View {
        &self.view
    }

    pub fn prev_view(&self) -> Option<&View> {
        self.prev_view.as_ref()
    }

    pub fn camera_rev(&self) -> u64 {
        self.camera_rev
    }

    pub fn scene_rev(&self) -> u64 {
        self.scene_rev
    }

    pub fn lighting_rev(&self) -> u64 {
        self.lighting_rev
    }

    pub fn camera_matrices(
        &self,
        scene: &Scene,
        width: u32,
        height: u32,
        near: f32,
        far: f32,
    ) -> CameraMatrices {
        CameraMatrices::from_camera(scene.camera(), width, height, near, far)
    }

    pub fn camera_matrices_jittered(
        &self,
        scene: &Scene,
        width: u32,
        height: u32,
        near: f32,
        far: f32,
        jitter_px: [f32; 2],
    ) -> CameraMatrices {
        CameraMatrices::from_camera_jittered(scene.camera(), width, height, near, far, jitter_px)
    }
}

fn compute_slot_mask(lights: &[u32], info: &SceneInfo) -> u32 {
    let mut mask = 0u32;
    for li in 0..info.light_count as usize {
        if let Some(&slot) = lights.get(li * 16 + 13) {
            mask |= 1u32 << slot.min(3);
        }
    }
    if info.emitter_count > 0 || info.virtual_light {
        mask |= 1u32 << 3;
    }
    mask
}

fn build_draw_items(scene: &Scene, meshes: &[MeshRange]) -> (Vec<DrawItem>, usize) {
    let mut items = Vec::with_capacity(scene.instances().len());
    let mut triangles = 0usize;
    for (idx, inst) in scene.instances().iter().enumerate() {
        let mesh_idx = inst.mesh.index();
        let range = meshes[mesh_idx];
        let index_count = scene.meshes()[mesh_idx].indices().len() as u32;
        triangles += (index_count / 3) as usize;
        items.push(DrawItem {
            instance_index: idx as u32,
            mesh_index: mesh_idx as u32,
            material_index: inst.material.index() as u32,
            vertex_offset: range.vertex_offset,
            index_offset: range.index_offset,
            index_count,
            transform: inst.transform,
        });
    }
    (items, triangles)
}

fn mesh_aabb(positions: &[[f32; 3]]) -> ([f32; 3], [f32; 3]) {
    if positions.is_empty() {
        return ([0.0; 3], [0.0; 3]);
    }
    let mut lo = [f32::INFINITY; 3];
    let mut hi = [f32::NEG_INFINITY; 3];
    for p in positions {
        for a in 0..3 {
            lo[a] = lo[a].min(p[a]);
            hi[a] = hi[a].max(p[a]);
        }
    }
    (lo, hi)
}

fn compute_mesh_bounds(scene: &Scene) -> Vec<([f32; 3], [f32; 3])> {
    scene
        .meshes()
        .iter()
        .map(|m| mesh_aabb(m.positions()))
        .collect()
}

fn pack_gpu_draw_items(items: &[DrawItem]) -> Vec<u32> {
    let mut out = Vec::with_capacity(items.len() * 4);
    for it in items {
        out.extend_from_slice(&[
            it.index_count,
            it.index_offset,
            it.vertex_offset,
            it.instance_index,
        ]);
    }
    out
}

fn build_instance_bounds(
    items: &[DrawItem],
    mesh_bounds: &[([f32; 3], [f32; 3])],
) -> Vec<InstanceBounds> {
    items
        .iter()
        .map(|it| {
            let (lo, hi) = mesh_bounds[it.mesh_index as usize];
            InstanceBounds::from_local_aabb(lo, hi, &it.transform)
        })
        .collect()
}
