//! GPU Stylization and PostProcess passes (`shaders/stylize*.slang`, `shaders/postprocess.slang`).
//! Caches per-accumulation G-Buffer/output buffers on `Accumulation` and scene stylization tables
//! on `Renderer` so IPR frames and slider edits avoid host readbacks and rebuilds.

use objc2::runtime::ProtocolObject;
use objc2_metal::{
    MTLBlitCommandEncoder, MTLBuffer, MTLCommandBuffer, MTLCommandEncoder, MTLCommandQueue,
    MTLComputeCommandEncoder, MTLComputePipelineState, MTLDevice, MTLResourceOptions,
    MTLResourceUsage, MTLSize,
};
use verion_gpu::{
    Aovs, PostGrade,
    stylize::{self, STYLIZE_PARAM_WORDS},
};
use verion_scene::Scene;

use super::{Accumulation, GBUFFER_MSL, Obj, Renderer, pipeline, upload};
use crate::{Error, MetalContext};

const AMBIENT_MSL: &str = include_str!("../../shaders/stylize_ambient.metal");
const STYLIZE_MSL: &str = include_str!("../../shaders/stylize.metal");
const BLOOM_H_MSL: &str = include_str!("../../shaders/bloom_h.metal");
const POSTPROCESS_MSL: &str = include_str!("../../shaders/postprocess.metal");
const RESTIR_REPROJECT_MSL: &str = include_str!("../../shaders/restir_reproject.metal");

pub(super) struct Pipelines {
    ambient: Obj<dyn MTLComputePipelineState>,
    stylize: Obj<dyn MTLComputePipelineState>,
    bloom_h: Obj<dyn MTLComputePipelineState>,
    postprocess: Obj<dyn MTLComputePipelineState>,
    restir_reproject: Obj<dyn MTLComputePipelineState>,
}

impl Pipelines {
    fn new(ctx: &MetalContext) -> Result<Self, Error> {
        Ok(Self {
            ambient: pipeline(ctx, AMBIENT_MSL, "stylize_ambient")?.state,
            stylize: pipeline(ctx, STYLIZE_MSL, "stylize")?.state,
            bloom_h: pipeline(ctx, BLOOM_H_MSL, "bloom_h")?.state,
            postprocess: pipeline(ctx, POSTPROCESS_MSL, "postprocess")?.state,
            restir_reproject: pipeline(ctx, RESTIR_REPROJECT_MSL, "restir_reproject")?.state,
        })
    }
}

/// GPU G-Buffer and stylization output buffers cached on an `Accumulation`.
pub(super) struct GbufferBuffers {
    pub(super) camera_rev: u64,
    pub(super) normals: Obj<dyn MTLBuffer>,
    pub(super) albedo_depth: Obj<dyn MTLBuffer>,
    pub(super) object_ids: Obj<dyn MTLBuffer>,
    pub(super) material_ids: Obj<dyn MTLBuffer>,
    pub(super) coverage: Obj<dyn MTLBuffer>,
    pub(super) motion: Obj<dyn MTLBuffer>,
    pub(super) uv_sdf: Obj<dyn MTLBuffer>,
    pub(super) tangents: Obj<dyn MTLBuffer>,
    out_color: Obj<dyn MTLBuffer>,
    bloom_h: Option<Obj<dyn MTLBuffer>>,
    out_beauty: Obj<dyn MTLBuffer>,
}

impl GbufferBuffers {
    fn allocate(ctx: &MetalContext, pixels: usize, camera_rev: u64) -> Result<Self, Error> {
        let shared = |bytes: usize| -> Result<Obj<dyn MTLBuffer>, Error> {
            ctx.check_fits(bytes)?;
            ctx.device
                .newBufferWithLength_options(bytes.max(4), MTLResourceOptions::StorageModeShared)
                .ok_or(Error::Resource("gbuffer"))
        };
        let priv_buf = |bytes: usize| -> Result<Obj<dyn MTLBuffer>, Error> {
            ctx.check_fits(bytes)?;
            ctx.device
                .newBufferWithLength_options(bytes.max(4), MTLResourceOptions::StorageModePrivate)
                .ok_or(Error::Resource("stylize output"))
        };
        Ok(Self {
            camera_rev,
            normals: shared(pixels * size_of::<[f32; 3]>())?,
            albedo_depth: shared(pixels * size_of::<[f32; 4]>())?,
            object_ids: shared(pixels * size_of::<u32>())?,
            material_ids: shared(pixels * size_of::<u32>())?,
            coverage: shared(pixels * size_of::<f32>())?,
            motion: shared(pixels * size_of::<[f32; 2]>())?,
            uv_sdf: shared(pixels * size_of::<[f32; 3]>())?,
            tangents: shared(pixels * size_of::<[f32; 3]>())?,
            out_color: priv_buf(pixels * size_of::<[f32; 3]>())?,
            bloom_h: None,
            out_beauty: shared(pixels * size_of::<[f32; 3]>())?,
        })
    }

    pub(super) fn read_host(&self, pixels: usize) -> (Vec<[f32; 3]>, Aovs) {
        // SAFETY: buffers hold `pixels` elements and the command buffer writing them completed.
        let (ns, ad, ids, mids, cov, mot, uvsdf, tans) = unsafe {
            (
                std::slice::from_raw_parts(
                    self.normals.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
                std::slice::from_raw_parts(
                    self.albedo_depth.contents().as_ptr().cast::<f32>(),
                    pixels * 4,
                ),
                std::slice::from_raw_parts(
                    self.object_ids.contents().as_ptr().cast::<u32>(),
                    pixels,
                ),
                std::slice::from_raw_parts(
                    self.material_ids.contents().as_ptr().cast::<u32>(),
                    pixels,
                ),
                std::slice::from_raw_parts(self.coverage.contents().as_ptr().cast::<f32>(), pixels),
                std::slice::from_raw_parts(
                    self.motion.contents().as_ptr().cast::<f32>(),
                    pixels * 2,
                ),
                std::slice::from_raw_parts(
                    self.uv_sdf.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
                std::slice::from_raw_parts(
                    self.tangents.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
            )
        };
        let ad = ad.as_chunks::<4>().0;
        let uvsdf = uvsdf.as_chunks::<3>().0;
        (
            ns.as_chunks::<3>().0.to_vec(),
            Aovs {
                albedo: ad.iter().map(|p| [p[0], p[1], p[2]]).collect(),
                depth: ad.iter().map(|p| p[3]).collect(),
                object_id: ids.to_vec(),
                material_id: mids.to_vec(),
                coverage: cov.to_vec(),
                motion: mot.as_chunks::<2>().0.to_vec(),
                uv: uvsdf.iter().map(|p| [p[0], p[1]]).collect(),
                face_sdf: uvsdf.iter().map(|p| p[2]).collect(),
                tangent: tans.as_chunks::<3>().0.to_vec(),
            },
        )
    }
}

/// Packed stylization layers and textures cached on `Renderer`, refreshed only when stylization
/// or material revisions change.
pub(super) struct StylizeTables {
    stylization_rev: u64,
    materials_rev: u64,
    headers: Obj<dyn MTLBuffer>,
    layers: Obj<dyn MTLBuffer>,
    data: Obj<dyn MTLBuffer>,
    tex_info: Obj<dyn MTLBuffer>,
    texels: Obj<dyn MTLBuffer>,
    ambient_sums: Obj<dyn MTLBuffer>,
    ambient_bytes: usize,
    needs_ambient: bool,
}

impl StylizeTables {
    fn from_scene(ctx: &MetalContext, scene: &Scene) -> Result<Self, Error> {
        let rev = scene.revisions();
        let p = stylize::pack_stylize(scene);
        let ambient_bytes = 8 * p.material_count.max(1) as usize * 6 * size_of::<u32>();
        ctx.check_fits(ambient_bytes)?;
        let ambient_sums = ctx
            .device
            .newBufferWithLength_options(ambient_bytes, MTLResourceOptions::StorageModePrivate)
            .ok_or(Error::Resource("ambient sums"))?;
        Ok(Self {
            stylization_rev: rev.stylization,
            materials_rev: rev.material,
            headers: upload(ctx, &p.headers)?,
            layers: upload(ctx, &p.layers)?,
            data: upload(ctx, &p.data)?,
            tex_info: upload(ctx, &p.tex_info)?,
            texels: upload(ctx, &p.texels)?,
            ambient_sums,
            ambient_bytes,
            needs_ambient: p.needs_ambient,
        })
    }
}

impl Renderer {
    /// Runs `gbuffer` into `bufs` and waits for completion.
    pub(super) fn run_gbuffer_into(
        &self,
        width: u32,
        height: u32,
        bufs: &GbufferBuffers,
    ) -> Result<(), Error> {
        let pipe = self
            .gbuffer
            .get_or_init(|| pipeline(&self.ctx, GBUFFER_MSL, "gbuffer"))
            .as_ref()
            .map_err(Clone::clone)?;
        let camera = upload(
            &self.ctx,
            &self.view.gbuffer_camera_record_region(
                width,
                height,
                self.info.has_translucent,
                self.prev_view.as_ref(),
                self.region,
            ),
        )?;
        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        enc.setComputePipelineState(&pipe.state);
        for blas in self.tlas.blases() {
            enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
        }
        self.bind_tex_heap(&enc, pipe)?;
        let prev_pos = self.prev_positions.as_ref().unwrap_or(&self.positions);
        // SAFETY: indices match `shaders/gbuffer.slang`.
        unsafe {
            enc.setAccelerationStructure_atBufferIndex(Some(self.tlas.raw()), 1);
            enc.setBuffer_offset_atIndex(Some(&self.positions), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&self.indices), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&camera), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&self.materials), 0, 6);
            enc.setBuffer_offset_atIndex(Some(&self.uvs), 0, 7);
            enc.setBuffer_offset_atIndex(Some(&self.vnormals), 0, 8);
            enc.setBuffer_offset_atIndex(Some(&bufs.normals), 0, 9);
            enc.setBuffer_offset_atIndex(Some(&bufs.albedo_depth), 0, 10);
            enc.setBuffer_offset_atIndex(Some(&bufs.object_ids), 0, 11);
            enc.setBuffer_offset_atIndex(Some(&bufs.material_ids), 0, 12);
            enc.setBuffer_offset_atIndex(Some(&bufs.coverage), 0, 13);
            enc.setBuffer_offset_atIndex(Some(prev_pos), 0, 14);
            enc.setBuffer_offset_atIndex(Some(&self.prev_instances), 0, 15);
            enc.setBuffer_offset_atIndex(Some(&bufs.motion), 0, 16);
            enc.setBuffer_offset_atIndex(Some(&self.vface_sdf), 0, 17);
            enc.setBuffer_offset_atIndex(Some(&bufs.uv_sdf), 0, 18);
            enc.setBuffer_offset_atIndex(Some(&bufs.tangents), 0, 19);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: width as usize,
                height: height as usize,
                depth: 1,
            },
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();
        Ok(())
    }

    /// Ensures `acc.gbuffer` holds a G-Buffer matching `self.camera_rev`.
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
        let params: [u32; STYLIZE_PARAM_WORDS] = stylize::stylize_params(
            scene,
            acc.width,
            acc.height,
            acc.samples,
            acc.adaptive.is_some(),
            grade,
            ambient_groups,
        );
        let stats_buf = acc.pixel_stats.as_ref().unwrap_or(&self.no_lighting);

        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;

        if tables.needs_ambient {
            let blit = cb
                .blitCommandEncoder()
                .ok_or(Error::Resource("blit encoder"))?;
            blit.fillBuffer_range_value(
                &tables.ambient_sums,
                objc2_foundation::NSRange {
                    location: 0,
                    length: tables.ambient_bytes,
                },
                0,
            );
            blit.endEncoding();

            let enc = cb
                .computeCommandEncoder()
                .ok_or(Error::Resource("compute encoder"))?;
            enc.setComputePipelineState(&pipes.ambient);
            // SAFETY: bindings 0..5 match `shaders/stylize_ambient.slang`.
            unsafe {
                enc.setBytes_length_atIndex(
                    std::ptr::NonNull::from(&params).cast(),
                    size_of_val(&params),
                    0,
                );
                enc.setBuffer_offset_atIndex(Some(lighting_buf), 0, 1);
                enc.setBuffer_offset_atIndex(Some(stats_buf), 0, 2);
                enc.setBuffer_offset_atIndex(Some(&gb.albedo_depth), 0, 3);
                enc.setBuffer_offset_atIndex(Some(&gb.material_ids), 0, 4);
                enc.setBuffer_offset_atIndex(Some(&tables.ambient_sums), 0, 5);
            }
            enc.dispatchThreadgroups_threadsPerThreadgroup(
                MTLSize {
                    width: ambient_groups as usize,
                    height: 1,
                    depth: 1,
                },
                MTLSize {
                    width: 64,
                    height: 1,
                    depth: 1,
                },
            );
            enc.endEncoding();
        }

        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        enc.setComputePipelineState(&pipes.stylize);
        // SAFETY: bindings 0..16 match `shaders/stylize.slang`.
        unsafe {
            enc.setBytes_length_atIndex(
                std::ptr::NonNull::from(&params).cast(),
                size_of_val(&params),
                0,
            );
            enc.setBuffer_offset_atIndex(Some(lighting_buf), 0, 1);
            enc.setBuffer_offset_atIndex(Some(stats_buf), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&gb.normals), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&gb.albedo_depth), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&gb.material_ids), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&tables.headers), 0, 6);
            enc.setBuffer_offset_atIndex(Some(&tables.layers), 0, 7);
            enc.setBuffer_offset_atIndex(Some(&tables.data), 0, 8);
            enc.setBuffer_offset_atIndex(Some(&tables.tex_info), 0, 9);
            enc.setBuffer_offset_atIndex(Some(&tables.texels), 0, 10);
            enc.setBuffer_offset_atIndex(Some(&tables.ambient_sums), 0, 11);
            enc.setBuffer_offset_atIndex(Some(&gb.out_color), 0, 12);
            enc.setBuffer_offset_atIndex(Some(&gb.object_ids), 0, 13);
            enc.setBuffer_offset_atIndex(Some(&self.instances), 0, 14);
            enc.setBuffer_offset_atIndex(Some(&gb.uv_sdf), 0, 15);
            enc.setBuffer_offset_atIndex(Some(&gb.tangents), 0, 16);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: acc.width as usize,
                height: acc.height as usize,
                depth: 1,
            },
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );

        let bloom_on = grade.bloom_intensity > 0.0;
        if bloom_on && gb.bloom_h.is_none() {
            let bytes = pixels * size_of::<[f32; 3]>();
            self.ctx.check_fits(bytes)?;
            gb.bloom_h = Some(
                self.ctx
                    .device
                    .newBufferWithLength_options(
                        bytes.max(4),
                        MTLResourceOptions::StorageModePrivate,
                    )
                    .ok_or(Error::Resource("bloom scratch"))?,
            );
        }
        let bloom_buf: &ProtocolObject<dyn MTLBuffer> =
            gb.bloom_h.as_deref().unwrap_or(&gb.out_color);

        if bloom_on {
            enc.setComputePipelineState(&pipes.bloom_h);
            // SAFETY: bindings 0..2 match `shaders/bloom_h.slang`.
            unsafe {
                enc.setBytes_length_atIndex(
                    std::ptr::NonNull::from(&params).cast(),
                    size_of_val(&params),
                    0,
                );
                enc.setBuffer_offset_atIndex(Some(&gb.out_color), 0, 1);
                enc.setBuffer_offset_atIndex(Some(bloom_buf), 0, 2);
            }
            enc.dispatchThreads_threadsPerThreadgroup(
                MTLSize {
                    width: acc.width as usize,
                    height: acc.height as usize,
                    depth: 1,
                },
                MTLSize {
                    width: 8,
                    height: 8,
                    depth: 1,
                },
            );
        }

        enc.setComputePipelineState(&pipes.postprocess);
        // SAFETY: bindings 0..13 match `shaders/postprocess.slang`.
        unsafe {
            enc.setBytes_length_atIndex(
                std::ptr::NonNull::from(&params).cast(),
                size_of_val(&params),
                0,
            );
            enc.setBuffer_offset_atIndex(Some(&gb.out_color), 0, 1);
            enc.setBuffer_offset_atIndex(Some(&gb.normals), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&gb.albedo_depth), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&gb.object_ids), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&gb.material_ids), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&tables.headers), 0, 6);
            enc.setBuffer_offset_atIndex(Some(&gb.out_beauty), 0, 7);
            enc.setBuffer_offset_atIndex(Some(&gb.uv_sdf), 0, 8);
            enc.setBuffer_offset_atIndex(Some(&gb.coverage), 0, 9);
            enc.setBuffer_offset_atIndex(Some(&tables.tex_info), 0, 10);
            enc.setBuffer_offset_atIndex(Some(&tables.texels), 0, 11);
            enc.setBuffer_offset_atIndex(Some(&gb.motion), 0, 12);
            enc.setBuffer_offset_atIndex(Some(bloom_buf), 0, 13);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: acc.width as usize,
                height: acc.height as usize,
                depth: 1,
            },
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();

        // SAFETY: `out_beauty` holds `pixels` float3 entries and the command buffer has completed.
        let data = unsafe {
            std::slice::from_raw_parts(gb.out_beauty.contents().as_ptr().cast::<f32>(), pixels * 3)
        };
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
        // Motion Blur and DoF fall back from ReSTIR (M5/M8 acceptance criteria).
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
        let Some((prev_buf, _)) = prev.restir.as_ref() else {
            return Ok(());
        };
        self.ensure_gbuffer_gpu(cur)?;
        let len = cur.width as usize
            * cur.height as usize
            * verion_gpu::RESTIR_FLOATS_PER_PIXEL
            * size_of::<f32>();
        self.ctx.check_fits(len)?;
        let cur_buf = self
            .ctx
            .device
            .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
            .ok_or(Error::Resource("reservoir buffer"))?;

        let pipes = self
            .stylize_pipes
            .get_or_init(|| Pipelines::new(&self.ctx))
            .as_ref()
            .map_err(Clone::clone)?;
        let gb = cur.gbuffer.as_ref().unwrap();
        let params: [u32; 7] = [
            cur.width,
            cur.height,
            (prev.samples - 1) & 1,
            1, // sample 0 reads half `cur ^ 1 = 1`
            cfg.history.max(1),
            0.05f32.to_bits(),
            0.9f32.to_bits(),
        ];

        let cb = self
            .ctx
            .queue
            .commandBuffer()
            .ok_or(Error::Resource("command buffer"))?;
        let enc = cb
            .computeCommandEncoder()
            .ok_or(Error::Resource("compute encoder"))?;
        enc.setComputePipelineState(&pipes.restir_reproject);
        // SAFETY: bindings 0..7 match `shaders/restir_reproject.slang`.
        unsafe {
            enc.setBytes_length_atIndex(
                std::ptr::NonNull::from(&params).cast(),
                size_of_val(&params),
                0,
            );
            enc.setBuffer_offset_atIndex(Some(prev_buf), 0, 1);
            enc.setBuffer_offset_atIndex(Some(&cur_buf), 0, 2);
            enc.setBuffer_offset_atIndex(Some(&gb.motion), 0, 3);
            enc.setBuffer_offset_atIndex(Some(&gb.normals), 0, 4);
            enc.setBuffer_offset_atIndex(Some(&gb.albedo_depth), 0, 5);
            enc.setBuffer_offset_atIndex(Some(&gb.object_ids), 0, 6);
            enc.setBuffer_offset_atIndex(Some(&gb.material_ids), 0, 7);
        }
        enc.dispatchThreads_threadsPerThreadgroup(
            MTLSize {
                width: cur.width as usize,
                height: cur.height as usize,
                depth: 1,
            },
            MTLSize {
                width: 8,
                height: 8,
                depth: 1,
            },
        );
        enc.endEncoding();
        cb.commit();
        cb.waitUntilCompleted();

        cur.restir = Some((cur_buf, cfg));
        cur.restir_has_prev = true;
        Ok(())
    }
}
