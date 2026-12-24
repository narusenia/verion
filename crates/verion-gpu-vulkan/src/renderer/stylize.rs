//! GPU Stylization and PostProcess passes (`shaders/stylize*.slang`, `shaders/postprocess.slang`)
//! on Vulkan, mirroring the Metal implementation.

use ash::vk;
use gpu_allocator::MemoryLocation;
use verion_gpu::{
    Aovs, PostGrade,
    stylize::{self, STYLIZE_PARAM_WORDS},
};
use verion_scene::Scene;

use super::{Accumulation, RESULT, Renderer, STORAGE, groups};
use crate::{
    Error, VulkanContext,
    buffer::{Buffer, Upload, bytes_of},
    pipeline::{Descriptors, Pipeline, Res},
    shaders::spirv,
};

pub(super) struct Pipelines {
    ambient: Pipeline,
    stylize: Pipeline,
    bloom_h: Pipeline,
    postprocess: Pipeline,
    restir_reproject: Pipeline,
}

impl Pipelines {
    pub(super) fn new(ctx: &VulkanContext) -> Result<Self, Error> {
        let make = |name: &str| Pipeline::new(ctx, name, spirv(name), None, false, false, false);
        Ok(Self {
            ambient: make("stylize_ambient")?,
            stylize: make("stylize")?,
            bloom_h: make("bloom_h")?,
            postprocess: make("postprocess")?,
            restir_reproject: make("restir_reproject")?,
        })
    }
}

pub(super) struct GbufferBuffers {
    pub(super) camera_rev: u64,
    pub(super) normals: Buffer,
    pub(super) albedo_depth: Buffer,
    pub(super) object_ids: Buffer,
    pub(super) material_ids: Buffer,
    pub(super) coverage: Buffer,
    pub(super) motion: Buffer,
    pub(super) uv_sdf: Buffer,
    pub(super) tangents: Buffer,
    out_color: Buffer,
    bloom_h: Option<Buffer>,
    out_beauty: Buffer,
}

impl GbufferBuffers {
    fn allocate(ctx: &VulkanContext, pixels: usize, camera_rev: u64) -> Result<Self, Error> {
        let p = pixels as u64;
        let buf =
            |bytes: u64, usage, name| Buffer::new(ctx, bytes, usage, MemoryLocation::GpuOnly, name);
        Ok(Self {
            camera_rev,
            normals: buf(p * 12, RESULT, "gbuffer normals")?,
            albedo_depth: buf(p * 16, RESULT, "gbuffer albedo depth")?,
            object_ids: buf(p * 4, RESULT, "gbuffer object ids")?,
            material_ids: buf(p * 4, RESULT, "gbuffer material ids")?,
            coverage: buf(p * 4, RESULT, "gbuffer coverage")?,
            motion: buf(p * 8, RESULT, "gbuffer motion")?,
            uv_sdf: buf(p * 12, RESULT, "gbuffer uv sdf")?,
            tangents: buf(p * 12, RESULT, "gbuffer tangents")?,
            out_color: buf(p * 12, STORAGE, "stylize color")?,
            bloom_h: None,
            out_beauty: buf(p * 12, RESULT, "stylize beauty")?,
        })
    }

    pub(super) fn read_host(
        &self,
        ctx: &VulkanContext,
        pixels: usize,
    ) -> Result<(Vec<[f32; 3]>, Aovs), Error> {
        let ns = ctx.read_f32(&self.normals, pixels * 3)?;
        let ad = ctx.read_f32(&self.albedo_depth, pixels * 4)?;
        let ad = ad.as_chunks::<4>().0;
        let mot = ctx.read_f32(&self.motion, pixels * 2)?;
        let uvsdf = ctx.read_f32(&self.uv_sdf, pixels * 3)?;
        let uvsdf = uvsdf.as_chunks::<3>().0;
        let tans = ctx.read_f32(&self.tangents, pixels * 3)?;
        Ok((
            ns.as_chunks::<3>().0.to_vec(),
            Aovs {
                albedo: ad.iter().map(|p| [p[0], p[1], p[2]]).collect(),
                depth: ad.iter().map(|p| p[3]).collect(),
                object_id: ctx.read_u32(&self.object_ids, pixels)?,
                material_id: ctx.read_u32(&self.material_ids, pixels)?,
                coverage: ctx.read_f32(&self.coverage, pixels)?,
                motion: mot.as_chunks::<2>().0.to_vec(),
                uv: uvsdf.iter().map(|p| [p[0], p[1]]).collect(),
                face_sdf: uvsdf.iter().map(|p| p[2]).collect(),
                tangent: tans.as_chunks::<3>().0.to_vec(),
            },
        ))
    }
}

pub(super) struct StylizeTables {
    stylization_rev: u64,
    materials_rev: u64,
    headers: Buffer,
    layers: Buffer,
    data: Buffer,
    tex_info: Buffer,
    texels: Buffer,
    ambient_sums: Buffer,
    needs_ambient: bool,
}

impl StylizeTables {
    fn from_scene(ctx: &VulkanContext, scene: &Scene) -> Result<Self, Error> {
        let rev = scene.revisions();
        let p = stylize::pack_stylize(scene);
        let mut up = Upload::new(ctx);
        let headers = up.buffer(&p.headers, STORAGE, "stylize headers")?;
        let layers = up.buffer(&p.layers, STORAGE, "stylize layers")?;
        let data = up.buffer(&p.data, STORAGE, "stylize data")?;
        let tex_info = up.buffer(&p.tex_info, STORAGE, "stylize tex info")?;
        let texels = up.buffer(&p.texels, STORAGE, "stylize texels")?;
        up.flush()?;
        let ambient_bytes = 8 * p.material_count.max(1) as u64 * 6 * 4;
        let ambient_sums = Buffer::new(
            ctx,
            ambient_bytes,
            STORAGE | vk::BufferUsageFlags::TRANSFER_DST,
            MemoryLocation::GpuOnly,
            "ambient sums",
        )?;
        Ok(Self {
            stylization_rev: rev.stylization,
            materials_rev: rev.material,
            headers,
            layers,
            data,
            tex_info,
            texels,
            ambient_sums,
            needs_ambient: p.needs_ambient,
        })
    }
}

impl Renderer {
    pub(super) fn run_gbuffer_into(
        &self,
        width: u32,
        height: u32,
        bufs: &GbufferBuffers,
    ) -> Result<(), Error> {
        let camera = self.gbuffer_camera_buffer(width, height)?;
        let prev_pos = self.prev_positions.as_ref().unwrap_or(&self.positions);
        self.run_once(
            &self.gbuffer,
            &[
                (0, Res::Accel(self.tlas.raw)),
                (1, Res::Buffer(&self.positions)),
                (2, Res::Buffer(&self.indices)),
                (3, Res::Buffer(&self.instances)),
                (4, Res::Buffer(&camera)),
                (5, Res::Buffer(&self.materials)),
                (6, Res::Buffer(&self.uvs)),
                (7, Res::Buffer(&self.vnormals)),
                (8, Res::Buffer(&bufs.normals)),
                (9, Res::Buffer(&bufs.albedo_depth)),
                (10, Res::Buffer(&bufs.object_ids)),
                (11, Res::Buffer(&bufs.material_ids)),
                (12, Res::Buffer(&bufs.coverage)),
                (13, Res::Buffer(prev_pos)),
                (14, Res::Buffer(&self.prev_instances)),
                (15, Res::Buffer(&bufs.motion)),
                (16, Res::Buffer(&self.vface_sdf)),
                (17, Res::Buffer(&bufs.uv_sdf)),
                (18, Res::Buffer(&bufs.tangents)),
            ],
            (width, height),
        )
    }

    pub(super) fn ensure_gbuffer_gpu(&self, acc: &mut Accumulation) -> Result<(), Error> {
        let rev = self.camera_rev.get();
        let valid = acc.gbuffer.as_ref().is_some_and(|g| g.camera_rev == rev);
        if !valid {
            let pixels = acc.width as usize * acc.height as usize;
            let bufs = GbufferBuffers::allocate(&self.ctx, pixels, rev)?;
            self.run_gbuffer_into(acc.width, acc.height, &bufs)?;
            acc.gbuffer = Some(bufs);
        }
        Ok(())
    }

    pub(super) fn run_stylized(
        &self,
        acc: &mut Accumulation,
        scene: &Scene,
        grade: &PostGrade,
    ) -> Result<Vec<[f32; 3]>, Error> {
        if acc.lighting.is_none() {
            return Err(Error::Scene(
                "stylized render requires lighting AOVs".into(),
            ));
        }
        self.ensure_gbuffer_gpu(acc)?;
        let lighting_buf = acc.lighting.as_ref().unwrap();
        let gb = acc.gbuffer.as_mut().unwrap();

        let rev = scene.revisions();
        {
            let mut cache = self.stylize_tables.borrow_mut();
            let stale = cache.as_ref().is_none_or(|c| {
                c.stylization_rev != rev.stylization || c.materials_rev != rev.material
            });
            if stale {
                *cache = Some(StylizeTables::from_scene(&self.ctx, scene)?);
            }
        }
        let tables = self.stylize_tables.borrow();
        let tables = tables.as_ref().unwrap();

        let pipes = self
            .stylize_pipes
            .get_or_init(|| Pipelines::new(&self.ctx))
            .as_ref()
            .map_err(Clone::clone)?;

        let pixels = acc.width as usize * acc.height as usize;
        let ambient_groups = (pixels as u32).div_ceil(64);
        let params_words: [u32; STYLIZE_PARAM_WORDS] = stylize::stylize_params(
            scene,
            acc.width,
            acc.height,
            acc.samples,
            acc.adaptive.is_some(),
            grade,
            ambient_groups,
        );
        let mut params_buf = Buffer::new(
            &self.ctx,
            size_of_val(&params_words) as u64,
            STORAGE,
            MemoryLocation::CpuToGpu,
            "stylize params",
        )?;
        params_buf.mapped()[..size_of_val(&params_words)].copy_from_slice(bytes_of(&params_words));

        let bloom_on = grade.bloom_intensity > 0.0;
        if bloom_on && gb.bloom_h.is_none() {
            gb.bloom_h = Some(Buffer::new(
                &self.ctx,
                (pixels as u64) * 12,
                STORAGE,
                MemoryLocation::GpuOnly,
                "bloom scratch",
            )?);
        }
        let bloom_buf = gb.bloom_h.as_ref().unwrap_or(&gb.out_color);

        let stats_buf = acc.pixel_stats.as_ref().unwrap_or(&self.dummy);
        let desc = Descriptors::new(&self.ctx, 4)?;
        let amb_set = if tables.needs_ambient {
            Some(desc.set(
                &pipes.ambient,
                &[
                    (0, Res::Buffer(&params_buf)),
                    (1, Res::Buffer(lighting_buf)),
                    (2, Res::Buffer(stats_buf)),
                    (3, Res::Buffer(&gb.albedo_depth)),
                    (4, Res::Buffer(&gb.material_ids)),
                    (5, Res::Buffer(&tables.ambient_sums)),
                ],
            )?)
        } else {
            None
        };
        let sty_set = desc.set(
            &pipes.stylize,
            &[
                (0, Res::Buffer(&params_buf)),
                (1, Res::Buffer(lighting_buf)),
                (2, Res::Buffer(stats_buf)),
                (3, Res::Buffer(&gb.normals)),
                (4, Res::Buffer(&gb.albedo_depth)),
                (5, Res::Buffer(&gb.material_ids)),
                (6, Res::Buffer(&tables.headers)),
                (7, Res::Buffer(&tables.layers)),
                (8, Res::Buffer(&tables.data)),
                (9, Res::Buffer(&tables.tex_info)),
                (10, Res::Buffer(&tables.texels)),
                (11, Res::Buffer(&tables.ambient_sums)),
                (12, Res::Buffer(&gb.out_color)),
                (13, Res::Buffer(&gb.object_ids)),
                (14, Res::Buffer(&self.instances)),
                (15, Res::Buffer(&gb.uv_sdf)),
                (16, Res::Buffer(&gb.tangents)),
            ],
        )?;
        let bloom_set = if bloom_on {
            Some(desc.set(
                &pipes.bloom_h,
                &[
                    (0, Res::Buffer(&params_buf)),
                    (1, Res::Buffer(&gb.out_color)),
                    (2, Res::Buffer(bloom_buf)),
                ],
            )?)
        } else {
            None
        };
        let post_set = desc.set(
            &pipes.postprocess,
            &[
                (0, Res::Buffer(&params_buf)),
                (1, Res::Buffer(&gb.out_color)),
                (2, Res::Buffer(&gb.normals)),
                (3, Res::Buffer(&gb.albedo_depth)),
                (4, Res::Buffer(&gb.object_ids)),
                (5, Res::Buffer(&gb.material_ids)),
                (6, Res::Buffer(&tables.headers)),
                (7, Res::Buffer(&gb.out_beauty)),
                (8, Res::Buffer(&gb.uv_sdf)),
                (9, Res::Buffer(&gb.coverage)),
                (10, Res::Buffer(&tables.tex_info)),
                (11, Res::Buffer(&tables.texels)),
                (12, Res::Buffer(&gb.motion)),
                (13, Res::Buffer(bloom_buf)),
            ],
        )?;

        let (w, h) = (acc.width, acc.height);
        self.ctx.submit(|d, cmd| {
            let compute_barrier = || {
                let mb = vk::MemoryBarrier::default()
                    .src_access_mask(
                        vk::AccessFlags::SHADER_WRITE | vk::AccessFlags::TRANSFER_WRITE,
                    )
                    .dst_access_mask(vk::AccessFlags::SHADER_READ | vk::AccessFlags::SHADER_WRITE);
                // SAFETY: valid barrier inside an active command buffer.
                unsafe {
                    d.cmd_pipeline_barrier(
                        cmd,
                        vk::PipelineStageFlags::COMPUTE_SHADER | vk::PipelineStageFlags::TRANSFER,
                        vk::PipelineStageFlags::COMPUTE_SHADER,
                        vk::DependencyFlags::empty(),
                        &[mb],
                        &[],
                        &[],
                    );
                }
            };
            // SAFETY: pipelines, sets and buffers outlive this submission, which is waited for.
            unsafe {
                if let Some(set) = amb_set {
                    d.cmd_fill_buffer(cmd, tables.ambient_sums.raw, 0, vk::WHOLE_SIZE, 0);
                    compute_barrier();
                    d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipes.ambient.raw);
                    d.cmd_bind_descriptor_sets(
                        cmd,
                        vk::PipelineBindPoint::COMPUTE,
                        pipes.ambient.layout,
                        0,
                        &[set],
                        &[],
                    );
                    d.cmd_dispatch(cmd, ambient_groups, 1, 1);
                    compute_barrier();
                }
                d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipes.stylize.raw);
                d.cmd_bind_descriptor_sets(
                    cmd,
                    vk::PipelineBindPoint::COMPUTE,
                    pipes.stylize.layout,
                    0,
                    &[sty_set],
                    &[],
                );
                d.cmd_dispatch(cmd, groups(w, 8), groups(h, 8), 1);
                compute_barrier();

                if let Some(bset) = bloom_set {
                    d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipes.bloom_h.raw);
                    d.cmd_bind_descriptor_sets(
                        cmd,
                        vk::PipelineBindPoint::COMPUTE,
                        pipes.bloom_h.layout,
                        0,
                        &[bset],
                        &[],
                    );
                    d.cmd_dispatch(cmd, groups(w, 8), groups(h, 8), 1);
                    compute_barrier();
                }

                d.cmd_bind_pipeline(cmd, vk::PipelineBindPoint::COMPUTE, pipes.postprocess.raw);
                d.cmd_bind_descriptor_sets(
                    cmd,
                    vk::PipelineBindPoint::COMPUTE,
                    pipes.postprocess.layout,
                    0,
                    &[post_set],
                    &[],
                );
                d.cmd_dispatch(cmd, groups(w, 8), groups(h, 8), 1);
            }
        })?;

        let data = self.ctx.read_f32(&gb.out_beauty, pixels * 3)?;
        Ok(data.as_chunks::<3>().0.to_vec())
    }

    pub(super) fn run_restir_reproject(
        &self,
        prev: &Accumulation,
        cur: &mut Accumulation,
    ) -> Result<(), Error> {
        let Some(cfg) = self.restir else {
            return Ok(());
        };
        if self.shutter_fraction > 0.0 || self.view.aperture > 0.0 {
            return Ok(());
        }
        if prev.width != cur.width
            || prev.height != cur.height
            || prev.samples == 0
            || cur.samples != 0
        {
            return Ok(());
        }
        let Some((prev_buf, _, _)) = prev.restir.as_ref() else {
            return Ok(());
        };
        self.ensure_gbuffer_gpu(cur)?;
        let bytes = cur.pixels() * verion_gpu::RESTIR_FLOATS_PER_PIXEL * 4;
        let cur_buf = self.ctx.zeroed(bytes as u64, RESULT, "reservoirs")?;

        let pipes = self
            .stylize_pipes
            .get_or_init(|| Pipelines::new(&self.ctx))
            .as_ref()
            .map_err(Clone::clone)?;
        let gb = cur.gbuffer.as_ref().unwrap();
        let params_words: [u32; 7] = [
            cur.width,
            cur.height,
            (prev.samples - 1) & 1,
            1,
            cfg.history.max(1),
            0.05f32.to_bits(),
            0.9f32.to_bits(),
        ];
        let mut params_buf = Buffer::new(
            &self.ctx,
            size_of_val(&params_words) as u64,
            STORAGE,
            MemoryLocation::CpuToGpu,
            "restir reproject params",
        )?;
        params_buf.mapped()[..size_of_val(&params_words)].copy_from_slice(bytes_of(&params_words));

        let desc = Descriptors::new(&self.ctx, 1)?;
        let set = desc.set(
            &pipes.restir_reproject,
            &[
                (0, Res::Buffer(&params_buf)),
                (1, Res::Buffer(prev_buf)),
                (2, Res::Buffer(&cur_buf)),
                (3, Res::Buffer(&gb.motion)),
                (4, Res::Buffer(&gb.normals)),
                (5, Res::Buffer(&gb.albedo_depth)),
                (6, Res::Buffer(&gb.object_ids)),
                (7, Res::Buffer(&gb.material_ids)),
            ],
        )?;
        let (w, h) = (cur.width, cur.height);
        self.ctx.submit(|d, cmd| {
            // SAFETY: pipeline, set and buffers outlive this submission, which is waited for.
            unsafe {
                d.cmd_bind_pipeline(
                    cmd,
                    vk::PipelineBindPoint::COMPUTE,
                    pipes.restir_reproject.raw,
                );
                d.cmd_bind_descriptor_sets(
                    cmd,
                    vk::PipelineBindPoint::COMPUTE,
                    pipes.restir_reproject.layout,
                    0,
                    &[set],
                    &[],
                );
                d.cmd_dispatch(cmd, groups(w, 8), groups(h, 8), 1);
            }
        })?;
        cur.restir = Some((cur_buf, cfg, bytes));
        cur.restir_has_prev = true;
        Ok(())
    }
}
