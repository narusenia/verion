//! Aerion A1 Metal Renderer: Raster Visibility Buffer + Compute Resolve + Hardware RayQuery Direct Lighting.

use std::{collections::HashMap, ptr::NonNull};

use aerion_core::{
    CompiledGraph, FrameTimings, PassId, PassKind, RenderGraph, ResourceId, ResourceKind,
    TextureFormat,
};
use objc2::runtime::ProtocolObject;
use objc2_foundation::NSString;
use objc2_metal::{
    MTLArgumentEncoder, MTLBuffer, MTLClearColor, MTLCommandBuffer, MTLCommandEncoder,
    MTLCompareFunction, MTLComputeCommandEncoder, MTLComputePipelineState, MTLCullMode,
    MTLDepthStencilDescriptor, MTLDepthStencilState, MTLDevice, MTLFunction, MTLIndexType,
    MTLLibrary, MTLLoadAction, MTLPixelFormat, MTLPrimitiveType, MTLRenderCommandEncoder,
    MTLRenderPassDescriptor, MTLRenderPipelineDescriptor, MTLRenderPipelineState,
    MTLResourceOptions, MTLResourceUsage, MTLSize, MTLStoreAction,
};
use verion_gpu::{Aovs, LightingAovs};
use verion_scene::Scene;

use crate::{Error, MetalContext, MetalGraphExecutor, MetalRenderScene, Obj, upload_shared};

const VBUFFER_MSL: &str = include_str!("../shaders/vbuffer.metal");
const RESOLVE_DIRECT_MSL: &str = include_str!("../shaders/resolve_direct.metal");

const RESOLVE_PARAM_WORDS: usize = 48;
const LIGHTING_STRIDE: usize = 65;

/// Per-frame rendering configuration for [`AerionRenderer`].
#[derive(Clone, Copy, Debug)]
pub struct RenderOptions {
    pub width: u32,
    pub height: u32,
    pub near: f32,
    pub far: f32,
    /// When true, populates the 65-float-per-pixel Verion `LightingAovs` buffer for A2 stylization.
    pub write_lighting: bool,
    /// Alias-table sample count for large emissive triangle tables (> 8 emitters).
    pub area_light_samples: u32,
    /// Environment/sky ambient fill multiplier (`1.0` default; `0.0` disables sky/IBL ambient).
    pub env_diffuse_scale: f32,
    /// Enable GGX multiple-scattering energy compensation.
    pub multiscatter: bool,
}

impl RenderOptions {
    pub fn new(width: u32, height: u32) -> Self {
        Self {
            width,
            height,
            near: 0.01,
            far: 1000.0,
            write_lighting: false,
            area_light_samples: 2,
            env_diffuse_scale: 1.0,
            multiscatter: true,
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy)]
struct VBufCameraUniform {
    view_proj: [[f32; 4]; 4],
    has_translucent: u32,
    _pad: [u32; 3],
}

struct FrameGraph {
    width: u32,
    height: u32,
    compiled: CompiledGraph,
    depth: ResourceId,
    vbuf: ResourceId,
    p_vis: PassId,
    p_resolve: PassId,
}

struct FrameOutputs {
    width: u32,
    height: u32,
    write_lighting: bool,
    beauty: Obj<dyn MTLBuffer>,
    lighting: Obj<dyn MTLBuffer>,
    normals: Obj<dyn MTLBuffer>,
    albedo_depth: Obj<dyn MTLBuffer>,
    object_ids: Obj<dyn MTLBuffer>,
    material_ids: Obj<dyn MTLBuffer>,
    coverage: Obj<dyn MTLBuffer>,
    motion: Obj<dyn MTLBuffer>,
    uv_sdf: Obj<dyn MTLBuffer>,
    tangents: Obj<dyn MTLBuffer>,
}

impl FrameOutputs {
    fn allocate(
        ctx: &MetalContext,
        width: u32,
        height: u32,
        write_lighting: bool,
    ) -> Result<Self, Error> {
        let pixels = (width.max(1) as usize) * (height.max(1) as usize);
        let shared = |bytes: usize| -> Result<Obj<dyn MTLBuffer>, Error> {
            let len = bytes.max(4);
            ctx.check_fits(len)?;
            ctx.device()
                .newBufferWithLength_options(len, MTLResourceOptions::StorageModeShared)
                .ok_or(Error::Resource("aerion frame output"))
        };
        let lighting_bytes = if write_lighting {
            pixels * LIGHTING_STRIDE * size_of::<f32>()
        } else {
            4
        };
        Ok(Self {
            width,
            height,
            write_lighting,
            beauty: shared(pixels * 3 * size_of::<f32>())?,
            lighting: shared(lighting_bytes)?,
            normals: shared(pixels * 3 * size_of::<f32>())?,
            albedo_depth: shared(pixels * 4 * size_of::<f32>())?,
            object_ids: shared(pixels * size_of::<u32>())?,
            material_ids: shared(pixels * size_of::<u32>())?,
            coverage: shared(pixels * size_of::<f32>())?,
            motion: shared(pixels * 2 * size_of::<f32>())?,
            uv_sdf: shared(pixels * 3 * size_of::<f32>())?,
            tangents: shared(pixels * 3 * size_of::<f32>())?,
        })
    }
}

/// Real-time Metal renderer executing Aerion's Visibility Buffer + Compute Resolve + Hardware
/// RayQuery direct lighting pipeline via [`MetalGraphExecutor`].
pub struct AerionRenderer {
    ctx: MetalContext,
    executor: MetalGraphExecutor,
    vbuf_pipe: Obj<dyn MTLRenderPipelineState>,
    depth_state: Obj<dyn MTLDepthStencilState>,
    vbuf_tex_enc: Obj<dyn MTLArgumentEncoder>,
    vbuf_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    resolve_pipe: Obj<dyn MTLComputePipelineState>,
    resolve_tex_enc: Obj<dyn MTLArgumentEncoder>,
    resolve_tex_cache: Option<(u64, Obj<dyn MTLBuffer>)>,
    graph: Option<FrameGraph>,
    outputs: Option<FrameOutputs>,
    frame_index: u32,
}

impl AerionRenderer {
    pub fn new(ctx: &MetalContext) -> Result<Self, Error> {
        // 1. Visibility Buffer raster pipeline (Vertex + Fragment).
        let vlib = ctx
            .device()
            .newLibraryWithSource_options_error(&NSString::from_str(VBUFFER_MSL), None)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let vs = vlib
            .newFunctionWithName(&NSString::from_str("vsMain"))
            .ok_or_else(|| Error::Shader("vbuffer vsMain not found".into()))?;
        let fs = vlib
            .newFunctionWithName(&NSString::from_str("fsMain"))
            .ok_or_else(|| Error::Shader("vbuffer fsMain not found".into()))?;
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
        let vbuf_tex_enc = unsafe { fs.newArgumentEncoderWithBufferIndex(0) };

        let rdesc = MTLRenderPipelineDescriptor::new();
        rdesc.setVertexFunction(Some(&vs));
        rdesc.setFragmentFunction(Some(&fs));
        // SAFETY: color attachment 0 always exists on a newly allocated descriptor.
        let ca0 = unsafe { rdesc.colorAttachments().objectAtIndexedSubscript(0) };
        ca0.setPixelFormat(MTLPixelFormat::RG32Uint);
        rdesc.setDepthAttachmentPixelFormat(MTLPixelFormat::Depth32Float);
        let vbuf_pipe = ctx
            .device()
            .newRenderPipelineStateWithDescriptor_error(&rdesc)
            .map_err(|e| Error::Shader(e.to_string()))?;

        let ddesc = MTLDepthStencilDescriptor::new();
        ddesc.setDepthCompareFunction(MTLCompareFunction::Less);
        ddesc.setDepthWriteEnabled(true);
        let depth_state = ctx
            .device()
            .newDepthStencilStateWithDescriptor(&ddesc)
            .ok_or(Error::Resource("depth stencil state"))?;

        // 2. Compute Resolve + Hardware RayQuery Direct Lighting pipeline.
        let rlib = ctx
            .device()
            .newLibraryWithSource_options_error(&NSString::from_str(RESOLVE_DIRECT_MSL), None)
            .map_err(|e| Error::Shader(e.to_string()))?;
        let rfn = rlib
            .newFunctionWithName(&NSString::from_str("resolve_direct"))
            .ok_or_else(|| Error::Shader("resolve_direct entry point not found".into()))?;
        // SAFETY: `TexHeap_default_0` is compiled at `[[buffer(0)]]` by Slang.
        let resolve_tex_enc = unsafe { rfn.newArgumentEncoderWithBufferIndex(0) };
        let resolve_pipe = ctx
            .device()
            .newComputePipelineStateWithFunction_error(&rfn)
            .map_err(|e| Error::Shader(e.to_string()))?;

        Ok(Self {
            ctx: ctx.clone(),
            executor: MetalGraphExecutor::new(ctx),
            vbuf_pipe,
            depth_state,
            vbuf_tex_enc,
            vbuf_tex_cache: None,
            resolve_pipe,
            resolve_tex_enc,
            resolve_tex_cache: None,
            graph: None,
            outputs: None,
            frame_index: 0,
        })
    }

    /// Executes one frame of Aerion's A1 pipeline (`visibility` -> `resolve_direct`) and returns
    /// exact per-pass GPU timings.
    pub fn render(
        &mut self,
        rscene: &MetalRenderScene,
        scene: &Scene,
        opts: RenderOptions,
    ) -> Result<FrameTimings, Error> {
        let w = opts.width.max(1);
        let h = opts.height.max(1);
        self.ensure_frame_resources(w, h, opts.write_lighting)?;

        let tex_rev = rscene.textures().rev();
        if self
            .vbuf_tex_cache
            .as_ref()
            .is_none_or(|(rev, _)| *rev != tex_rev)
        {
            let buf = rscene
                .textures()
                .encode_argument_buffer(&self.ctx, &self.vbuf_tex_enc)?;
            self.vbuf_tex_cache = Some((tex_rev, buf));
        }
        if self
            .resolve_tex_cache
            .as_ref()
            .is_none_or(|(rev, _)| *rev != tex_rev)
        {
            let buf = rscene
                .textures()
                .encode_argument_buffer(&self.ctx, &self.resolve_tex_enc)?;
            self.resolve_tex_cache = Some((tex_rev, buf));
        }

        let cam_mats = rscene.camera_matrices(scene, w, h, opts.near, opts.far);
        let vbuf_cam = VBufCameraUniform {
            view_proj: cam_mats.view_proj,
            has_translucent: u32::from(rscene.info().has_translucent),
            _pad: [0; 3],
        };
        let params = build_resolve_params(rscene, w, h, self.frame_index, opts);
        let params_buf = upload_shared(&self.ctx, &params)?;

        let fg = self.graph.as_ref().unwrap();
        let outs = self.outputs.as_ref().unwrap();
        let vbuf_tex_arg = &self.vbuf_tex_cache.as_ref().unwrap().1;
        let resolve_tex_arg = &self.resolve_tex_cache.as_ref().unwrap().1;
        let vbuf_pipe = &self.vbuf_pipe;
        let depth_state = &self.depth_state;
        let resolve_pipe = &self.resolve_pipe;
        let empty_ext = HashMap::new();

        let timings = self.executor.execute(&fg.compiled, &empty_ext, |pass| {
            if pass.pass_id == fg.p_vis {
                let rpd = MTLRenderPassDescriptor::renderPassDescriptor();
                // SAFETY: color attachment 0 always exists on a newly allocated descriptor.
                let ca0 = unsafe { rpd.colorAttachments().objectAtIndexedSubscript(0) };
                ca0.setTexture(Some(pass.resources.texture(fg.vbuf)?));
                ca0.setLoadAction(MTLLoadAction::Clear);
                ca0.setStoreAction(MTLStoreAction::Store);
                ca0.setClearColor(MTLClearColor {
                    red: f64::from(u32::MAX),
                    green: f64::from(u32::MAX),
                    blue: 0.0,
                    alpha: 0.0,
                });
                let da = rpd.depthAttachment();
                da.setTexture(Some(pass.resources.texture(fg.depth)?));
                da.setLoadAction(MTLLoadAction::Clear);
                da.setStoreAction(MTLStoreAction::Store);
                da.setClearDepth(1.0);

                let enc = pass
                    .cmd
                    .renderCommandEncoderWithDescriptor(&rpd)
                    .ok_or(Error::Resource("render encoder"))?;
                enc.setRenderPipelineState(vbuf_pipe);
                enc.setDepthStencilState(Some(depth_state));
                enc.setCullMode(MTLCullMode::None);

                let cam_ptr = NonNull::from(&vbuf_cam).cast();
                let cam_len = size_of::<VBufCameraUniform>();
                // SAFETY: buffer indices 0..5 match `vbuffer.metal` (`vsMain` and `fsMain`).
                unsafe {
                    enc.setVertexBuffer_offset_atIndex(Some(vbuf_tex_arg), 0, 0);
                    enc.setVertexBytes_length_atIndex(cam_ptr, cam_len, 1);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.positions()), 0, 2);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.uvs()), 0, 3);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.instances()), 0, 4);
                    enc.setVertexBuffer_offset_atIndex(Some(rscene.materials()), 0, 5);

                    enc.setFragmentBuffer_offset_atIndex(Some(vbuf_tex_arg), 0, 0);
                    enc.setFragmentBytes_length_atIndex(cam_ptr, cam_len, 1);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.positions()), 0, 2);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.uvs()), 0, 3);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.instances()), 0, 4);
                    enc.setFragmentBuffer_offset_atIndex(Some(rscene.materials()), 0, 5);
                }
                rscene.textures().use_resources_render(&enc);

                let idx_buf = rscene.indices();
                for item in rscene.draw_items() {
                    if item.index_count == 0 {
                        continue;
                    }
                    // SAFETY: index range `[index_offset .. index_offset + index_count]` was
                    // packed from valid mesh indices; `baseVertex = 0` because `vsMain` adds
                    // `instances[iid * 16]` (`vertex_offset`) directly.
                    unsafe {
                        enc.drawIndexedPrimitives_indexCount_indexType_indexBuffer_indexBufferOffset_instanceCount_baseVertex_baseInstance(
                            MTLPrimitiveType::Triangle,
                            item.index_count as usize,
                            MTLIndexType::UInt32,
                            idx_buf,
                            (item.index_offset as usize) * size_of::<u32>(),
                            1,
                            0,
                            item.instance_index as usize,
                        );
                    }
                }
                enc.endEncoding();
            } else if pass.pass_id == fg.p_resolve {
                let enc = pass
                    .cmd
                    .computeCommandEncoder()
                    .ok_or(Error::Resource("compute encoder"))?;
                enc.setComputePipelineState(resolve_pipe);

                let prev_pos = rscene.prev_positions().unwrap_or_else(|| rscene.positions());
                // SAFETY: texture/buffer indices match `resolve_direct.metal`.
                unsafe {
                    enc.setTexture_atIndex(Some(pass.resources.texture(fg.vbuf)?), 0);
                    enc.setBuffer_offset_atIndex(Some(resolve_tex_arg), 0, 0);
                    enc.setAccelerationStructure_atBufferIndex(Some(rscene.tlas().raw()), 1);
                    enc.setBuffer_offset_atIndex(Some(rscene.positions()), 0, 2);
                    enc.setBuffer_offset_atIndex(Some(prev_pos), 0, 3);
                    enc.setBuffer_offset_atIndex(Some(rscene.indices()), 0, 4);
                    enc.setBuffer_offset_atIndex(Some(rscene.instances()), 0, 5);
                    enc.setBuffer_offset_atIndex(Some(rscene.prev_instances()), 0, 6);
                    enc.setBuffer_offset_atIndex(Some(rscene.materials()), 0, 7);
                    enc.setBuffer_offset_atIndex(Some(rscene.lights()), 0, 8);
                    enc.setBuffer_offset_atIndex(Some(rscene.emitters()), 0, 9);
                    enc.setBuffer_offset_atIndex(Some(rscene.emit_cdf()), 0, 10);
                    enc.setBuffer_offset_atIndex(Some(&rscene.env().pixels), 0, 11);
                    enc.setBuffer_offset_atIndex(Some(rscene.uvs()), 0, 12);
                    enc.setBuffer_offset_atIndex(Some(rscene.vnormals()), 0, 13);
                    enc.setBuffer_offset_atIndex(Some(rscene.vface_sdf()), 0, 14);
                    enc.setBuffer_offset_atIndex(Some(&params_buf), 0, 15);
                    enc.setBuffer_offset_atIndex(Some(&outs.beauty), 0, 16);
                    enc.setBuffer_offset_atIndex(Some(&outs.lighting), 0, 17);
                    enc.setBuffer_offset_atIndex(Some(&outs.normals), 0, 18);
                    enc.setBuffer_offset_atIndex(Some(&outs.albedo_depth), 0, 19);
                    enc.setBuffer_offset_atIndex(Some(&outs.object_ids), 0, 20);
                    enc.setBuffer_offset_atIndex(Some(&outs.material_ids), 0, 21);
                    enc.setBuffer_offset_atIndex(Some(&outs.coverage), 0, 22);
                    enc.setBuffer_offset_atIndex(Some(&outs.motion), 0, 23);
                    enc.setBuffer_offset_atIndex(Some(&outs.uv_sdf), 0, 24);
                    enc.setBuffer_offset_atIndex(Some(&outs.tangents), 0, 25);
                }
                rscene.textures().use_resources(&enc);
                for blas in rscene.tlas().blases() {
                    enc.useResource_usage(ProtocolObject::from_ref(&**blas), MTLResourceUsage::Read);
                }

                let tg = MTLSize {
                    width: 8,
                    height: 8,
                    depth: 1,
                };
                let grid = MTLSize {
                    width: (w as usize).div_ceil(8),
                    height: (h as usize).div_ceil(8),
                    depth: 1,
                };
                enc.dispatchThreadgroups_threadsPerThreadgroup(grid, tg);
                enc.endEncoding();
            }
            Ok(())
        })?;

        self.frame_index = self.frame_index.wrapping_add(1);
        Ok(timings)
    }

    /// Reads the last rendered linear HDR beauty image (`width * height` RGB pixels).
    pub fn read_beauty(&self) -> Vec<[f32; 3]> {
        let Some(outs) = self.outputs.as_ref() else {
            return Vec::new();
        };
        let pixels = (outs.width as usize) * (outs.height as usize);
        // SAFETY: `beauty` holds `pixels * 3` f32 values and the command buffer completed.
        let raw = unsafe {
            std::slice::from_raw_parts(outs.beauty.contents().as_ptr().cast::<f32>(), pixels * 3)
        };
        raw.as_chunks::<3>().0.to_vec()
    }

    /// Reads the last rendered G-Buffer (`normals` + Verion [`Aovs`]).
    pub fn read_aovs(&self) -> Option<(Vec<[f32; 3]>, Aovs)> {
        let outs = self.outputs.as_ref()?;
        let pixels = (outs.width as usize) * (outs.height as usize);
        // SAFETY: shared buffers hold `pixels` elements and GPU execution completed in `render`.
        let (ns, ad, ids, mids, cov, mot, uvsdf, tans) = unsafe {
            (
                std::slice::from_raw_parts(
                    outs.normals.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
                std::slice::from_raw_parts(
                    outs.albedo_depth.contents().as_ptr().cast::<f32>(),
                    pixels * 4,
                ),
                std::slice::from_raw_parts(
                    outs.object_ids.contents().as_ptr().cast::<u32>(),
                    pixels,
                ),
                std::slice::from_raw_parts(
                    outs.material_ids.contents().as_ptr().cast::<u32>(),
                    pixels,
                ),
                std::slice::from_raw_parts(outs.coverage.contents().as_ptr().cast::<f32>(), pixels),
                std::slice::from_raw_parts(
                    outs.motion.contents().as_ptr().cast::<f32>(),
                    pixels * 2,
                ),
                std::slice::from_raw_parts(
                    outs.uv_sdf.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
                std::slice::from_raw_parts(
                    outs.tangents.contents().as_ptr().cast::<f32>(),
                    pixels * 3,
                ),
            )
        };
        let ad = ad.as_chunks::<4>().0;
        let uvsdf = uvsdf.as_chunks::<3>().0;
        Some((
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
        ))
    }

    /// Reads the last rendered [`LightingAovs`] when `RenderOptions::write_lighting` was true.
    pub fn read_lighting(&self) -> Option<LightingAovs> {
        let outs = self.outputs.as_ref()?;
        if !outs.write_lighting {
            return None;
        }
        let pixels = (outs.width as usize) * (outs.height as usize);
        // SAFETY: `lighting` holds `pixels * 65` f32 values and GPU execution completed in `render`.
        let raw = unsafe {
            std::slice::from_raw_parts(
                outs.lighting.contents().as_ptr().cast::<f32>(),
                pixels * LIGHTING_STRIDE,
            )
        };
        let inv = vec![1.0f32; pixels];
        Some(verion_gpu::readback::lighting(raw, &inv))
    }

    pub fn resolution(&self) -> Option<(u32, u32)> {
        self.outputs.as_ref().map(|o| (o.width, o.height))
    }

    fn ensure_frame_resources(
        &mut self,
        width: u32,
        height: u32,
        write_lighting: bool,
    ) -> Result<(), Error> {
        if self
            .graph
            .as_ref()
            .is_none_or(|g| g.width != width || g.height != height)
        {
            let mut g = RenderGraph::new();
            let depth = g.add_transient(
                "depth",
                ResourceKind::Texture {
                    format: TextureFormat::Depth32Float,
                    width,
                    height,
                },
            );
            let vbuf = g.add_transient(
                "vbuffer",
                ResourceKind::Texture {
                    format: TextureFormat::Rg32Uint,
                    width,
                    height,
                },
            );
            let p_vis = g.add_pass("visibility", PassKind::Raster, vec![], vec![depth, vbuf]);
            let p_resolve = g.add_pass(
                "resolve_direct",
                PassKind::Compute,
                vec![depth, vbuf],
                vec![],
            );
            let compiled = g
                .compile()
                .map_err(|e| Error::Scene(format!("render graph error: {e}")))?;
            self.graph = Some(FrameGraph {
                width,
                height,
                compiled,
                depth,
                vbuf,
                p_vis,
                p_resolve,
            });
        }

        if self.outputs.as_ref().is_none_or(|o| {
            o.width != width || o.height != height || o.write_lighting != write_lighting
        }) {
            self.outputs = Some(FrameOutputs::allocate(
                &self.ctx,
                width,
                height,
                write_lighting,
            )?);
        }
        Ok(())
    }
}

fn build_resolve_params(
    rscene: &MetalRenderScene,
    width: u32,
    height: u32,
    frame_index: u32,
    opts: RenderOptions,
) -> [u32; RESOLVE_PARAM_WORDS] {
    let mut p = [0u32; RESOLVE_PARAM_WORDS];
    let info = rscene.info();
    let view = rscene.view();
    p[0] = width;
    p[1] = height;
    p[2] = view.camera[2].to_bits();
    p[3] = u32::from(rscene.prev_view().is_some());
    p[4] = frame_index;
    p[5] = info.light_count;
    p[6] = info.emitter_count;
    p[7] = info.env_width;
    p[8] = info.env_height;
    p[9] = u32::from(info.has_translucent);
    p[10] = u32::from(opts.multiscatter);
    p[11] = u32::from(info.transparent_background);
    p[12] = u32::from(opts.write_lighting);
    p[14] = info.sky[0].to_bits();
    p[15] = info.sky[1].to_bits();
    p[16] = info.sky[2].to_bits();
    p[17] = view.shift[0].to_bits();
    p[18] = view.shift[1].to_bits();
    for (i, &v) in view.camera[4..16].iter().enumerate() {
        p[21 + i] = v.to_bits();
    }
    if let Some(prev) = rscene.prev_view() {
        p[13] = prev.camera[2].to_bits();
        p[19] = prev.shift[0].to_bits();
        p[20] = prev.shift[1].to_bits();
        let w2c = invert_rigid_3x4(&prev.camera[4..16]);
        for (i, v) in w2c.iter().flatten().enumerate() {
            p[33 + i] = v.to_bits();
        }
    }
    p[45] = opts.area_light_samples.max(1);
    p[46] = opts.env_diffuse_scale.to_bits();
    p
}

fn invert_rigid_3x4(c2w: &[f32]) -> [[f32; 4]; 3] {
    let t = [c2w[3], c2w[7], c2w[11]];
    let mut out = [[0.0f32; 4]; 3];
    for r in 0..3 {
        out[r][0] = c2w[r];
        out[r][1] = c2w[4 + r];
        out[r][2] = c2w[8 + r];
        out[r][3] = -(c2w[r] * t[0] + c2w[4 + r] * t[1] + c2w[8 + r] * t[2]);
    }
    out
}
