//! GPU-resident scene representation synced differentially from `verion_scene::Scene`.

use aerion_core::{CameraMatrices, DrawItem, InstanceBounds, SceneSyncReport};
use objc2::runtime::ProtocolObject;
use objc2_metal::{MTLBuffer, MTLDevice, MTLResourceOptions};
use verion_gpu::pack::{self, MeshRange, SceneInfo, View};
use verion_gpu_metal::{Blas, Error, Instance, MetalContext, TextureSet, Tlas};
use verion_scene::{Changes, Scene};

use crate::{Obj, upload_shared};

/// Environment map tables for direct/IBL lighting (empty when the scene has none).
pub struct EnvMapBuffers {
    pub pixels: Obj<dyn MTLBuffer>,
    pub marginal: Obj<dyn MTLBuffer>,
    pub conditional: Obj<dyn MTLBuffer>,
}

/// GPU-resident geometry, material, texture, lighting, and ray-tracing AS tables shared between
/// Aerion's Raster Visibility Buffer pass and Compute Resolve / RayQuery passes.
pub struct MetalRenderScene {
    ctx: MetalContext,
    tlas: Tlas,
    blases: Vec<Blas>,
    meshes: Vec<MeshRange>,
    mesh_bounds: Vec<([f32; 3], [f32; 3])>,
    draw_items: Vec<DrawItem>,
    gpu_draw_items: Obj<dyn MTLBuffer>,
    instance_bounds: Obj<dyn MTLBuffer>,
    triangle_count: usize,
    texture_images: Vec<usize>,
    env_key: Option<(usize, u32)>,
    positions: Obj<dyn MTLBuffer>,
    prev_positions: Option<Obj<dyn MTLBuffer>>,
    indices: Obj<dyn MTLBuffer>,
    instances: Obj<dyn MTLBuffer>,
    prev_instances: Obj<dyn MTLBuffer>,
    materials: Obj<dyn MTLBuffer>,
    lights: Obj<dyn MTLBuffer>,
    emitters: Obj<dyn MTLBuffer>,
    emit_cdf: Obj<dyn MTLBuffer>,
    env: EnvMapBuffers,
    uvs: Obj<dyn MTLBuffer>,
    vnormals: Obj<dyn MTLBuffer>,
    vface_sdf: Obj<dyn MTLBuffer>,
    textures: TextureSet,
    tex_info: Obj<dyn MTLBuffer>,
    info: SceneInfo,
    active_slot_mask: u32,
    view: View,
    prev_view: Option<View>,
    camera_rev: u64,
    scene_rev: u64,
    lighting_rev: u64,
}

impl MetalRenderScene {
    /// Uploads `scene` to Metal buffers, builds BLAS/TLAS, and generates indexed [`DrawItem`]s.
    pub fn from_scene(ctx: &MetalContext, scene: &Scene) -> Result<(Self, SceneSyncReport), Error> {
        Self::build(ctx, scene, 1)
    }

    fn build(
        ctx: &MetalContext,
        scene: &Scene,
        tex_rev: u64,
    ) -> Result<(Self, SceneSyncReport), Error> {
        let before = ctx.memory().uploaded;
        let packed = pack::pack(scene).map_err(Error::Scene)?;
        let mesh_inputs: Vec<_> = scene
            .meshes()
            .iter()
            .map(|mesh| (mesh.positions(), mesh.indices()))
            .collect();
        let blases = Blas::build_all(ctx, &mesh_inputs)?;
        let tlas_instances: Vec<Instance> = packed
            .tlas
            .iter()
            .map(|&(mesh, transform, mask)| Instance {
                blas: mesh as u32,
                transform,
                mask,
            })
            .collect();
        let blas_refs: Vec<&Blas> = blases.iter().collect();
        let tlas = Tlas::build(ctx, &blas_refs, &tlas_instances)?;
        let textures = TextureSet::from_scene(ctx, scene, &packed.texture_images, tex_rev)?;

        let mesh_bounds = compute_mesh_bounds(scene);
        let (draw_items, triangle_count) = build_draw_items(scene, &packed.meshes);
        let gpu_draw_items = upload_shared(ctx, &pack_gpu_draw_items(&draw_items))?;
        let instance_bounds =
            upload_shared(ctx, &build_instance_bounds(&draw_items, &mesh_bounds))?;
        let blas_count = blases.len();
        let mesh_count = scene.meshes().len();
        let instance_count = draw_items.len();

        let active_slot_mask = compute_slot_mask(&packed.lights, &packed.info);

        let render_scene = Self {
            ctx: ctx.clone(),
            positions: upload_shared(ctx, &packed.positions)?,
            prev_positions: None,
            indices: upload_shared(ctx, &packed.indices)?,
            instances: upload_shared(ctx, &packed.instances)?,
            prev_instances: upload_shared(ctx, &pack::pack_prev_instances(scene))?,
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
            materials: upload_shared(ctx, &packed.materials)?,
            lights: upload_shared(ctx, &packed.lights)?,
            emitters: upload_shared(ctx, &packed.emitters)?,
            emit_cdf: upload_shared(ctx, &packed.emit_cdf)?,
            env: EnvMapBuffers {
                pixels: upload_shared(ctx, &packed.env.pixels)?,
                marginal: upload_shared(ctx, &packed.env.marginal)?,
                conditional: upload_shared(ctx, &packed.env.conditional)?,
            },
            uvs: upload_shared(ctx, &packed.uvs)?,
            vnormals: upload_shared(ctx, &packed.vnormals)?,
            vface_sdf: upload_shared(ctx, &packed.vface_sdf)?,
            textures,
            tex_info: upload_shared(ctx, &packed.tex_info)?,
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
            self.prev_instances = upload_shared(&self.ctx, &prev_inst)?;
        }

        if plan.full {
            let next_tex_rev = self.textures.rev() + 1;
            let (mut fresh, report) = Self::build(&self.ctx, scene, next_tex_rev)?;
            fresh.camera_rev = self.camera_rev;
            fresh.scene_rev = self.scene_rev;
            fresh.lighting_rev = self.lighting_rev;
            *self = fresh;
            return Ok(report);
        }

        let mut report = SceneSyncReport {
            meshes: scene.meshes().len(),
            instances: self.draw_items.len(),
            triangles: self.triangle_count,
            ..SceneSyncReport::default()
        };

        if plan.vertices {
            let len = self.positions.length();
            let snap = self
                .ctx
                .device()
                .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
                .ok_or(Error::Resource("prev positions"))?;
            // SAFETY: both buffers are `StorageModeShared` with length `len` and no GPU work is active.
            unsafe {
                std::ptr::copy_nonoverlapping(
                    self.positions.contents().as_ptr().cast::<u8>(),
                    snap.contents().as_ptr().cast::<u8>(),
                    len,
                );
            }
            self.prev_positions = Some(snap);

            for &m in &plan.blases {
                let mesh = &scene.meshes()[m];
                let r = self.meshes[m];
                // SAFETY: shared-storage buffers sized for each mesh range when uploaded; vertex
                // count is unchanged unless `Changes::geometry` triggered `plan.full`.
                unsafe {
                    let base = r.vertex_offset as usize;
                    let write =
                        |buf: &Obj<dyn MTLBuffer>,
                         per: usize,
                         data: &mut dyn Iterator<Item = f32>| {
                            let dst = buf.contents().as_ptr().cast::<f32>().add(base * per);
                            for (i, v) in data.take(r.vertex_count as usize * per).enumerate() {
                                *dst.add(i) = v;
                            }
                        };
                    write(
                        &self.positions,
                        3,
                        &mut mesh.positions().iter().flatten().copied(),
                    );
                    let uv_attrs = pack::pack_mesh_uv_attrs(mesh);
                    write(
                        &self.uvs,
                        pack::VERTEX_UV_ATTR_FLOATS,
                        &mut uv_attrs.into_iter(),
                    );
                    match mesh.normals() {
                        Some(n) => write(&self.vnormals, 3, &mut n.iter().flatten().copied()),
                        None => write(&self.vnormals, 3, &mut std::iter::repeat(0.0)),
                    }
                    match mesh.face_sdf() {
                        Some(s) => write(&self.vface_sdf, 1, &mut s.iter().copied()),
                        None => write(&self.vface_sdf, 1, &mut std::iter::repeat(-1.0)),
                    }
                }
                report.bytes_uploaded += r.vertex_count as usize * (3 + 8 + 3 + 1) * 4;
                self.blases[m] = Blas::build(&self.ctx, mesh.positions(), mesh.indices())?;
                self.mesh_bounds[m] = mesh_aabb(mesh.positions());
                report.blases_rebuilt += 1;
            }
            if !plan.instances {
                self.instance_bounds = upload_shared(
                    &self.ctx,
                    &build_instance_bounds(&self.draw_items, &self.mesh_bounds),
                )?;
            }
        } else {
            self.prev_positions = None;
        }

        if plan.materials {
            let mut m = pack::pack_materials(scene, false).map_err(Error::Scene)?;
            report.bytes_uploaded += size_of_val(&m.materials[..]);
            self.materials = upload_shared(&self.ctx, &m.materials)?;
            self.info.has_translucent = m.has_translucent;
            report.materials_updated = true;
            if m.images != self.texture_images {
                m = pack::pack_materials(scene, true).map_err(Error::Scene)?;
                self.textures =
                    TextureSet::from_scene(&self.ctx, scene, &m.images, self.textures.rev() + 1)?;
                report.bytes_uploaded +=
                    self.textures.uploaded_bytes() + size_of_val(&m.tex_info[..]);
                self.tex_info = upload_shared(&self.ctx, &m.tex_info)?;
                self.texture_images = m.images;
            }
        }

        if plan.lights {
            let table = pack::pack_lights(scene);
            report.bytes_uploaded += size_of_val(&table.lights[..]);
            self.lights = upload_shared(&self.ctx, &table.lights)?;
            self.info.light_count = table.count as u32;
            self.info.sky = table.sky;
            self.info.virtual_light = table.virtual_light;
            self.info.transparent_background = table.transparent_background;
            self.active_slot_mask = compute_slot_mask(&table.lights, &self.info);
            let key = pack::env_key(scene);
            if key != self.env_key {
                let env = pack::pack_env(scene).map_err(Error::Scene)?;
                report.bytes_uploaded += size_of_val(&env.pixels[..]);
                self.env = EnvMapBuffers {
                    pixels: upload_shared(&self.ctx, &env.pixels)?,
                    marginal: upload_shared(&self.ctx, &env.marginal)?,
                    conditional: upload_shared(&self.ctx, &env.conditional)?,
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
            report.bytes_uploaded += size_of_val(&e.words[..]) + size_of_val(&e.cdf[..]);
            self.emitters = upload_shared(&self.ctx, &e.words)?;
            self.emit_cdf = upload_shared(&self.ctx, &e.cdf)?;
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
            let (table, tlas) = pack::pack_instances(scene, &self.meshes, &bases);
            report.bytes_uploaded += size_of_val(&table[..]);
            self.instances = upload_shared(&self.ctx, &table)?;
            let (items, tris) = build_draw_items(scene, &self.meshes);
            self.gpu_draw_items = upload_shared(&self.ctx, &pack_gpu_draw_items(&items))?;
            self.instance_bounds =
                upload_shared(&self.ctx, &build_instance_bounds(&items, &self.mesh_bounds))?;
            self.draw_items = items;
            self.triangle_count = tris;
            report.instances = self.draw_items.len();
            report.triangles = self.triangle_count;
            if plan.tlas {
                let insts: Vec<Instance> = tlas
                    .iter()
                    .map(|&(mesh, transform, mask)| Instance {
                        blas: mesh as u32,
                        transform,
                        mask,
                    })
                    .collect();
                let refs: Vec<&Blas> = self.blases.iter().collect();
                self.tlas = Tlas::build(&self.ctx, &refs, &insts)?;
                report.tlas_rebuilt = true;
            }
        }

        Ok(report)
    }

    pub fn ctx(&self) -> &MetalContext {
        &self.ctx
    }

    pub fn draw_items(&self) -> &[DrawItem] {
        &self.draw_items
    }

    /// Packed 4-word GPU draw descriptors (`[index_count, index_offset, vertex_offset, instance_index]`).
    pub fn gpu_draw_items(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.gpu_draw_items
    }

    /// Conservative world-space AABBs (`InstanceBounds`, 32 bytes/instance) for GPU frustum/Hi-Z culling.
    pub fn instance_bounds(&self) -> &ProtocolObject<dyn MTLBuffer> {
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

    pub fn tlas(&self) -> &Tlas {
        &self.tlas
    }

    pub fn blases(&self) -> &[Blas] {
        &self.blases
    }

    pub fn positions(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.positions
    }

    pub fn prev_positions(&self) -> Option<&ProtocolObject<dyn MTLBuffer>> {
        self.prev_positions.as_deref()
    }

    pub fn indices(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.indices
    }

    pub fn vnormals(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.vnormals
    }

    pub fn uvs(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.uvs
    }

    pub fn vface_sdf(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.vface_sdf
    }

    pub fn instances(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.instances
    }

    pub fn prev_instances(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.prev_instances
    }

    pub fn materials(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.materials
    }

    pub fn lights(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.lights
    }

    pub fn emitters(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.emitters
    }

    pub fn emit_cdf(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.emit_cdf
    }

    pub fn env(&self) -> &EnvMapBuffers {
        &self.env
    }

    pub fn textures(&self) -> &TextureSet {
        &self.textures
    }

    pub fn tex_info(&self) -> &ProtocolObject<dyn MTLBuffer> {
        &self.tex_info
    }

    pub fn info(&self) -> &SceneInfo {
        &self.info
    }

    /// Bitmask (`bits 0..4`) of Verion light slots that actually contain a light or emitter.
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

    /// Incremented on lighting, material, emitter, or geometry/transform edits (unchanged on camera-only moves).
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
        if let Some(&slot) = lights.get(li * pack::LIGHT_WORDS + 13) {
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
        if (scene.instance_flags(idx) & verion_scene::instance_flags::VISIBLE_CAMERA) == 0 {
            continue;
        }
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
