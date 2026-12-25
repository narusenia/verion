#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

            raytracing::intersection_params _slang_ray_flags_to_intersection_params(uint flags){
                raytracing::intersection_params params;
                if (flags & 0x01) /* RAY_FLAG_FORCE_OPAQUE */
                    params.force_opacity(raytracing::forced_opacity::opaque);
                if (flags & 0x02) /* RAY_FLAG_FORCE_NON_OPAQUE */
                    params.force_opacity(raytracing::forced_opacity::non_opaque);
                if (flags & 0x10) /* RAY_FLAG_CULL_BACK_FACING_TRIANGLES */
                    params.set_triangle_cull_mode(raytracing::triangle_cull_mode::back);
                if (flags & 0x20) /* RAY_FLAG_CULL_FRONT_FACING_TRIANGLES */
                    params.set_triangle_cull_mode(raytracing::triangle_cull_mode::front);
                if (flags & 0x40) /* RAY_FLAG_CULL_OPAQUE */
                    params.set_opacity_cull_mode(raytracing::opacity_cull_mode::opaque);
                if (flags & 0x80) /* RAY_FLAG_CULL_NON_OPAQUE */
                    params.set_opacity_cull_mode(raytracing::opacity_cull_mode::non_opaque);
                if (flags & 0x100) /* RAY_FLAG_SKIP_TRIANGLES */
                    params.set_geometry_cull_mode(raytracing::geometry_cull_mode::triangle);
                if (flags & 0x200) /* RAY_FLAG_SKIP_PROCEDURAL_PRIMITIVES */
                    params.set_geometry_cull_mode(raytracing::geometry_cull_mode::bounding_box);
                return params;
            }
        

                uint _slang_committed_intersection_type_to_uint(raytracing::intersection_type type){
                    switch(type){
                        case raytracing::intersection_type::none:
                            return 0; /* COMMITTED_NOTHING */
                        case raytracing::intersection_type::triangle:
                            return 1; /* COMMITTED_TRIANGLE_HIT */
                        case raytracing::intersection_type::bounding_box:
                            return 2; /* COMMITTED_PROCEDURAL_PRIMITIVE_HIT */
                        default:
                            return 0xFFFFFFFF; // Invalid value to indicate error case, should never be returned by the API
                    }
                }
            

#line 90 "shaders/include/rc_common.slang"
uint2 rcProbeAtlasOrigin_0(uint probeIdx_0, uint atlasCols_0)
{
    uint col_0 = probeIdx_0 % atlasCols_0;
    uint row_0 = probeIdx_0 / atlasCols_0;
    return uint2(col_0 * 8U, row_0 * 8U);
}


#line 55
float3 rcOctDecode_0(float2 uv_0)
{
    float2 f_0 = uv_0 * float2(2.0f)  - float2(1.0f) ;
    float _S1 = f_0.x;

#line 58
    float _S2 = f_0.y;

#line 58
    float _S3 = 1.0f - abs(_S1) - abs(_S2);

#line 58
    thread float3 n_0 = float3(_S1, _S2, _S3);
    float t_0 = saturate(- _S3);
    float2 _S4 = float2(_S1, _S2);

#line 60
    float _S5;

#line 60
    if(_S1 >= 0.0f)
    {

#line 60
        _S5 = - t_0;

#line 60
    }
    else
    {

#line 60
        _S5 = t_0;

#line 60
    }

#line 60
    float _S6;

#line 60
    if((n_0.y) >= 0.0f)
    {

#line 60
        _S6 = - t_0;

#line 60
    }
    else
    {

#line 60
        _S6 = t_0;

#line 60
    }

#line 60
    n_0.xy = _S4 + float2(_S5, _S6);
    return normalize(n_0);
}


#line 84
float3 rcUnpackOct16x2_0(uint packed_0)
{

    return rcOctDecode_0(float2(float(packed_0 & 65535U), float(packed_0 >> 16U)) * float2(1.5259021893143654e-05f) );
}


#line 31
struct RcProbeHeader_0
{
    float3 worldPos_0;
    float depth_0;
    float3 normal_0;
    uint2 pixel_0;
    uint instId_0;
    uint matId_0;
    uint flags_0;
};


#line 110
RcProbeHeader_0 rcLoadProbeHeader_0(uint device* buf_0, uint idx_0)
{
    uint o_0 = idx_0 * 8U;
    thread RcProbeHeader_0 h_0;
    (&h_0)->worldPos_0 = float3((as_type<float>((buf_0[o_0]))), (as_type<float>((buf_0[o_0 + 1U]))), (as_type<float>((buf_0[o_0 + 2U]))));
    (&h_0)->depth_0 = (as_type<float>((buf_0[o_0 + 3U])));
    (&h_0)->normal_0 = rcUnpackOct16x2_0(buf_0[o_0 + 4U]);
    uint px_0 = buf_0[o_0 + 5U];
    (&h_0)->pixel_0 = uint2(px_0 & 65535U, px_0 >> 16U);
    uint im_0 = buf_0[o_0 + 6U];
    (&h_0)->instId_0 = im_0 & 65535U;
    (&h_0)->matId_0 = im_0 >> 16U;
    (&h_0)->flags_0 = buf_0[o_0 + 7U];
    return h_0;
}


#line 12 "shaders/include/tex_heap.slang"
struct _Array_default_Texture2D1024_0
{
    array<texture2d<float, access::sample>, int(1024)> data_0;
};


#line 12
struct TexHeap_default_0
{
    _Array_default_Texture2D1024_0 textures_0;
    sampler linearSampler_0;
};


#line 731 "shaders/aerion/rc_probe_trace.slang"
struct KernelContext_0
{
    uint device* rcParams_0;
    uint device* rcProbeHeaders_0;
    texture2d<float, access::read_write> rcProbeRadianceOut_0;
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::sample> curGuide_0;
    float device* curMotion_0;
    texture2d<float, access::sample> prevDirect_0;
    texture2d<float, access::sample> prevIndirect_0;
    uint device* wrcParams_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* envPixels_0;
    float device* positions_0;
    float device* vnormals_0;
    uint device* hashKeys_0;
    float device* hashRadiance_0;
    float device* sharcDir_0;
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* wrcClipmap_0;
    uint device* wrcProbeMeta_0;
    texture2d<float, access::sample> wrcProbeAtlas_0;
    uint device* hashAccum_0;
    uint device* sharcDirAccum_0;
    array<float3, int(64)> threadgroup* gsIrrSum_0;
    array<float, int(64)> threadgroup* gsIrrW_0;
    array<float3, int(64)> threadgroup* gsDirSum_0;
    array<float, int(64)> threadgroup* gsLumW_0;
};


#line 51
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 51
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 207 "shaders/include/rc_common.slang"
float rcIgn_0(float2 p_0)
{
    return fract(52.982917785644531f * fract(dot(p_0, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 rcBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_1 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_1 * 5.5882377624511719f, f_1 * 1.6180340051651001f);
    float _S7 = float(dim_0);

    float n_1 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(rcIgn_0(fp_0 + float2(_S7 * 17.0f, _S7 * 31.0f)) + n_1 * 0.75487768650054932f), fract(rcIgn_0(fp_0 + float2(_S7 * 43.0f + 11.0f, _S7 * 23.0f + 7.0f)) + n_1 * 0.56984031200408936f));
}


#line 182 "shaders/aerion/rc_probe_trace.slang"
bool projectCurScreen_0(float3 pWorld_0, float w_0, float h_1, float aspect_0, float tanHalf_0, float2 thread* px_2, float thread* linZ_0, KernelContext_0 thread* kernelContext_1)
{
    bool isOrtho_0 = (kernelContext_1->params_0[58U] & 1U) != 0U;
    thread float3 pc_0;

#line 185
    uint r_0 = 0U;
    for(;;)
    {

#line 186
        if(r_0 < 3U)
        {
        }
        else
        {

#line 186
            break;
        }
        uint o_1 = 33U + 4U * r_0;

#line 188
        uint _S8 = r_0;

#line 188
        float _S9 = pf_0(o_1, kernelContext_1);
        float _S10 = _S9 * pWorld_0.x;

#line 189
        float _S11 = pf_0(o_1 + 1U, kernelContext_1);

#line 189
        float _S12 = _S10 + _S11 * pWorld_0.y;

#line 189
        float _S13 = pf_0(o_1 + 2U, kernelContext_1);

#line 189
        float _S14 = _S12 + _S13 * pWorld_0.z;

#line 189
        float _S15 = pf_0(o_1 + 3U, kernelContext_1);

#line 189
        pc_0[_S8] = _S14 + _S15;

#line 186
        r_0 = r_0 + 1U;

#line 186
    }

#line 191
    float _S16 = - pc_0.z;

#line 191
    *linZ_0 = _S16;
    if(_S16 <= 9.9999997473787516e-05f)
    {
        *px_2 = float2(-1.0f) ;
        return false;
    }

#line 195
    float u_0;

    if(isOrtho_0)
    {

#line 197
        u_0 = pc_0.x;

#line 197
    }
    else
    {

#line 197
        u_0 = pc_0.x / *linZ_0;

#line 197
    }

#line 197
    float v_0;
    if(isOrtho_0)
    {

#line 198
        v_0 = pc_0.y;

#line 198
    }
    else
    {

#line 198
        v_0 = pc_0.y / *linZ_0;

#line 198
    }
    float _S17 = u_0 / (aspect_0 * tanHalf_0);

#line 199
    float _S18 = pf_0(17U, kernelContext_1);

#line 199
    float ndcX_0 = _S17 - _S18;
    float _S19 = v_0 / tanHalf_0;

#line 200
    float _S20 = pf_0(18U, kernelContext_1);
    float _S21 = 0.5f * (ndcX_0 + 1.0f) * w_0;

#line 201
    *px_2 = float2(_S21, 0.5f * (1.0f - (_S19 - _S20)) * h_1);

#line 201
    bool _S22;
    if(_S21 >= 0.0f)
    {

#line 202
        _S22 = ((*px_2).x) < w_0;

#line 202
    }
    else
    {

#line 202
        _S22 = false;

#line 202
    }

#line 202
    if(_S22)
    {

#line 202
        _S22 = ((*px_2).y) >= 0.0f;

#line 202
    }
    else
    {

#line 202
        _S22 = false;

#line 202
    }

#line 202
    if(_S22)
    {

#line 202
        _S22 = ((*px_2).y) < h_1;

#line 202
    }
    else
    {

#line 202
        _S22 = false;

#line 202
    }

#line 202
    return _S22;
}


#line 363
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_1, float h_2, float aspect_1, float tanHalf_1, float baseCell_0, float jitter_0, float3 thread* outRad_0, float thread* outHitT_0, KernelContext_0 thread* kernelContext_2)
{

#line 375
    *outRad_0 = float3(0.0f) ;
    *outHitT_0 = 0.0f;

    float _S23 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

    int _S24 = int(w_1);
    int _S25 = int(h_2);

#line 381
    float tPrev_0 = 0.0f;

#line 381
    uint s_0 = 0U;

#line 381
    float t_1 = _S23;
    for(;;)
    {

#line 382
        if(s_0 < 8U)
        {
        }
        else
        {

#line 382
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 386
        bool _S26 = projectCurScreen_0(origin_0 + dir_0 * float3(t_1) , w_1, h_2, aspect_1, tanHalf_1, &sp_0, &rayZ_0, kernelContext_2);
        if(!_S26)
        {

#line 388
            return false;
        }

#line 389
        int2 ip_0 = int2(int(sp_0.x), int(sp_0.y));
        int3 _S27 = int3(ip_0, int(0));
        if((((kernelContext_2->curIds_0).read(vec<uint,2>(((_S27)).xy), uint(((_S27)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_2->curGuide_0).read(vec<uint,2>(((_S27)).xy), uint(((_S27)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S28 = max(t_1 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 396
            bool _S29;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 397
                _S29 = dz_0 < _S28;

#line 397
            }
            else
            {

#line 397
                _S29 = false;

#line 397
            }

#line 397
            bool _S30;

#line 397
            if(_S29)
            {

#line 397
                _S30 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 397
            }
            else
            {

#line 397
                _S30 = false;

#line 397
            }

#line 397
            if(_S30)
            {

#line 397
                float lo_0 = tPrev_0;

#line 397
                float hi_0 = t_1;

#line 397
                int2 bestIp_0 = ip_0;

#line 397
                uint r_1 = 0U;

#line 402
                for(;;)
                {

#line 402
                    if(r_1 < 2U)
                    {
                    }
                    else
                    {

#line 402
                        break;
                    }
                    float mid_0 = 0.5f * (lo_0 + hi_0);
                    thread float2 msp_0;
                    thread float mZ_0;

#line 406
                    bool _S31 = projectCurScreen_0(origin_0 + dir_0 * float3(mid_0) , w_1, h_2, aspect_1, tanHalf_1, &msp_0, &mZ_0, kernelContext_2);
                    if(_S31)
                    {
                        int2 mip_0 = int2(int(msp_0.x), int(msp_0.y));
                        int3 _S32 = int3(mip_0, int(0));
                        if((((kernelContext_2->curIds_0).read(vec<uint,2>(((_S32)).xy), uint(((_S32)).z)).xy).x) != 0U)
                        {

                            if((mZ_0 - ((kernelContext_2->curGuide_0).read(vec<uint,2>(((_S32)).xy), uint(((_S32)).z))).w) > 0.004999999888241291f)
                            {

#line 414
                                hi_0 = mid_0;

#line 414
                                bestIp_0 = mip_0;



                                r_1 = r_1 + 1U;

#line 402
                                continue;
                            }

#line 411
                        }

#line 407
                    }

#line 407
                    lo_0 = mid_0;

#line 402
                    r_1 = r_1 + 1U;

#line 402
                }

#line 424
                int _S33 = bestIp_0.y;

#line 424
                int _S34 = bestIp_0.x;

#line 424
                uint hitPx_0 = uint(_S33) * uint(_S24) + uint(_S34);

#line 424
                float2 mv_0;

                if(kernelContext_2->params_0[3U] != 0U)
                {

#line 426
                    uint _S35 = 2U * hitPx_0;

#line 426
                    mv_0 = float2(kernelContext_2->curMotion_0[_S35], kernelContext_2->curMotion_0[_S35 + 1U]);

#line 426
                }
                else
                {

#line 426
                    mv_0 = float2(0.0f) ;

#line 426
                }

#line 432
                int3 _S36 = int3(bestIp_0, int(0));
                int3 _S37 = int3(int2(clamp(int(round(float(_S34) + mv_0.x)), int(0), _S24 - int(1)), clamp(int(round(float(_S33) + mv_0.y)), int(0), _S25 - int(1))), int(0));

#line 432
                *outRad_0 = ((kernelContext_2->prevDirect_0).read(vec<uint,2>(((_S36)).xy), uint(((_S36)).z))).xyz + ((kernelContext_2->prevIndirect_0).read(vec<uint,2>(((_S37)).xy), uint(((_S37)).z))).xyz;

                *outHitT_0 = hi_0;
                return true;
            }

#line 391
        }

#line 439
        float t_2 = t_1 * 1.5499999523162842f;

#line 382
        uint _S38 = s_0 + 1U;

#line 382
        tPrev_0 = t_1;

#line 382
        t_1 = t_2;

#line 382
        s_0 = _S38;

#line 382
    }

#line 441
    return false;
}


#line 243 "shaders/include/rc_common.slang"
float rcWrcCellSize_0(float baseSpacing_0, uint cascade_0)
{
    return max(baseSpacing_0, 0.25f) * exp2(float(cascade_0));
}

int3 rcWrcCamCell_0(float3 camPos_0, float cellSize_0)
{
    return int3(floor(camPos_0 / float3(cellSize_0) ));
}


#line 282
uint rcWrcSelectCascade_0(float3 worldPos_1, float3 camPos_1, float baseSpacing_1)
{

#line 282
    uint c_0 = 0U;

    for(;;)
    {

#line 284
        if(c_0 < 4U)
        {
        }
        else
        {

#line 284
            break;
        }
        float cs_0 = rcWrcCellSize_0(baseSpacing_1, c_0);


        int3 rel_0 = int3(floor(worldPos_1 / float3(cs_0)  - float3(0.5f) )) - rcWrcCamCell_0(camPos_1, cs_0);
        int _S39 = rel_0.x;

#line 290
        bool _S40;

#line 290
        if(_S39 >= int(-7))
        {

#line 290
            _S40 = _S39 <= int(6);

#line 290
        }
        else
        {

#line 290
            _S40 = false;

#line 290
        }

#line 290
        bool _S41;

#line 290
        if(_S40)
        {

#line 290
            _S41 = (rel_0.y) >= int(-7);

#line 290
        }
        else
        {

#line 290
            _S41 = false;

#line 290
        }

#line 290
        bool _S42;

#line 290
        if(_S41)
        {

#line 290
            _S42 = (rel_0.y) <= int(6);

#line 290
        }
        else
        {

#line 290
            _S42 = false;

#line 290
        }

#line 290
        bool _S43;

#line 290
        if(_S42)
        {

#line 290
            _S43 = (rel_0.z) >= int(-7);

#line 290
        }
        else
        {

#line 290
            _S43 = false;

#line 290
        }

#line 290
        bool _S44;

#line 290
        if(_S43)
        {

#line 290
            _S44 = (rel_0.z) <= int(6);

#line 290
        }
        else
        {

#line 290
            _S44 = false;

#line 290
        }

#line 290
        if(_S44)
        {

#line 291
            return c_0;
        }

#line 284
        c_0 = c_0 + 1U;

#line 284
    }

#line 293
    return 4U;
}


#line 302 "shaders/aerion/rc_probe_trace.slang"
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_3)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_3->instances_0[inst_0 + 2U] * 44U;
    float op_0 = kernelContext_3->materials_0[mi_0 + 22U];
    uint texOp_0 = uint(kernelContext_3->materials_0[mi_0 + 23U]);
    if(texOp_0 == 0U)
    {

#line 309
        return op_0;
    }

#line 310
    uint vo_0 = kernelContext_3->instances_0[inst_0];
    uint tri_0 = kernelContext_3->instances_0[inst_0 + 1U] + 3U * prim_0;



    uint _S45 = 8U * (kernelContext_3->indices_0[tri_0] + vo_0);
    uint _S46 = 8U * (kernelContext_3->indices_0[tri_0 + 1U] + vo_0);
    uint _S47 = 8U * (kernelContext_3->indices_0[tri_0 + 2U] + vo_0);
    float _S48 = bary_0.x;

#line 318
    float _S49 = bary_0.y;

#line 318
    float2 uv_1 = float2((1.0f - _S48 - _S49))  * float2(kernelContext_3->uvs_0[_S45], kernelContext_3->uvs_0[_S45 + 1U]) + float2(_S48)  * float2(kernelContext_3->uvs_0[_S46], kernelContext_3->uvs_0[_S46 + 1U]) + float2(_S49)  * float2(kernelContext_3->uvs_0[_S47], kernelContext_3->uvs_0[_S47 + 1U]);
    return op_0 * (((&kernelContext_3->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample((kernelContext_3->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).x;
}


#line 200 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_1)
{
    uint state_0 = v_1 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 56 "shaders/aerion/rc_probe_trace.slang"
float hash01_0(uint seed_0)
{

#line 56
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 144
float3 envRadiance_0(float3 dir_1, KernelContext_0 thread* kernelContext_4)
{
    uint ew_0 = kernelContext_4->params_0[7U];
    uint eh_0 = kernelContext_4->params_0[8U];

#line 147
    bool _S50;
    if(ew_0 == 0U)
    {

#line 148
        _S50 = true;

#line 148
    }
    else
    {

#line 148
        _S50 = eh_0 == 0U;

#line 148
    }

#line 148
    if(_S50)
    {

#line 149
        return float3(0.0f) ;
    }

    float fx_0 = fract(atan2(dir_1.z, dir_1.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S51 = eh_0 - 1U;

#line 153
    float fy_0 = clamp(acos(clamp(dir_1.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S51));
    int x0_0 = int(floor(fx_0));
    int y0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(x0_0);
    float ty_0 = fy_0 - float(y0_0);
    int _S52 = int(ew_0);

#line 158
    int _S53 = x0_0 % _S52;

#line 158
    int _S54 = (_S53 + _S52) % _S52;

#line 158
    uint ix0_0 = uint(_S54);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S55 = iy0_0 * ew_0;

#line 162
    uint o00_0 = (_S55 + ix0_0) * 3U;
    uint o10_0 = (_S55 + ix1_0) * 3U;
    uint _S56 = min(iy0_0 + 1U, _S51) * ew_0;

#line 164
    uint o01_0 = (_S56 + ix0_0) * 3U;
    uint o11_0 = (_S56 + ix1_0) * 3U;

#line 170
    float3 _S57 = float3(tx_0) ;

#line 170
    return mix(mix(float3(kernelContext_4->envPixels_0[o00_0], kernelContext_4->envPixels_0[o00_0 + 1U], kernelContext_4->envPixels_0[o00_0 + 2U]), float3(kernelContext_4->envPixels_0[o10_0], kernelContext_4->envPixels_0[o10_0 + 1U], kernelContext_4->envPixels_0[o10_0 + 2U]), _S57), mix(float3(kernelContext_4->envPixels_0[o01_0], kernelContext_4->envPixels_0[o01_0 + 1U], kernelContext_4->envPixels_0[o01_0 + 2U]), float3(kernelContext_4->envPixels_0[o11_0], kernelContext_4->envPixels_0[o11_0 + 1U], kernelContext_4->envPixels_0[o11_0 + 2U]), _S57), float3(ty_0) );
}


#line 58
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 61
InstXform_0 loadInstXform_0(uint o_2, KernelContext_0 thread* kernelContext_5)
{
    thread InstXform_0 x_0;
    (&x_0)->r0_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 1U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 2U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 3U]))));
    (&x_0)->r1_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2 + 4U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 5U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 6U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 7U]))));
    (&x_0)->r2_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2 + 8U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 9U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 10U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 11U]))));
    return x_0;
}


#line 53
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_6)
{

#line 53
    uint _S58 = 3U * v_2;

#line 53
    return float3(kernelContext_6->positions_0[_S58], kernelContext_6->positions_0[_S58 + 1U], kernelContext_6->positions_0[_S58 + 2U]);
}


#line 70
float3 xformPoint_0(const InstXform_0 thread* x_1, float3 v_3)
{
    return float3(dot(x_1->r0_0.xyz, v_3) + x_1->r0_0.w, dot(x_1->r1_0.xyz, v_3) + x_1->r1_0.w, dot(x_1->r2_0.xyz, v_3) + x_1->r2_0.w);
}


#line 54
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_7)
{

#line 54
    uint _S59 = 3U * v_4;

#line 54
    return float3(kernelContext_7->vnormals_0[_S59], kernelContext_7->vnormals_0[_S59 + 1U], kernelContext_7->vnormals_0[_S59 + 2U]);
}



struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 75
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_2)
{
    float3 r0_1 = x_2->r0_0.xyz;
    float3 r1_1 = x_2->r1_0.xyz;
    float3 r2_1 = x_2->r2_0.xyz;
    float3 c0_1 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_1);

#line 83
    float invDet_0;
    if((abs(det_0)) > 9.99999968265522539e-21f)
    {

#line 84
        invDet_0 = 1.0f / det_0;

#line 84
    }
    else
    {

#line 84
        invDet_0 = 1.0f;

#line 84
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = c0_1 * float3(invDet_0) ;
    (&nx_0)->c1_0 = c1_1 * float3(invDet_0) ;
    (&nx_0)->c2_0 = c2_1 * float3(invDet_0) ;
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_2)
{
    return normalize(nx_1->c0_0 * float3(n_2.x)  + nx_1->c1_0 * float3(n_2.y)  + nx_1->c2_0 * float3(n_2.z) );
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_0, float3 n_3)
{
    float l_0 = dot(n_3, n_3);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S60 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_0, _S60), 0.0f))  * _S60;
}

float3 shadingPointOffset_0(float3 p_1, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S61 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S62 = float3(b1_0) ;

#line 20
    float3 _S63 = float3(b2_0) ;

#line 20
    float s_1;



    if((dot(_S61 * n0_0 + _S62 * n1_0 + _S63 * n2_0, ng_0)) < 0.0f)
    {

#line 24
        s_1 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_1 = 1.0f;

#line 24
    }
    return p_1 + _S61 * terminatorLift_0(p_1 - p0_0, float3(s_1)  * n0_0) + _S62 * terminatorLift_0(p_1 - p1_0, float3(s_1)  * n1_0) + _S63 * terminatorLift_0(p_1 - p2_0, float3(s_1)  * n2_0);
}


#line 224 "shaders/aerion/rc_probe_trace.slang"
float hashCellSize_0(float3 pos_0, float3 camOrg_0, float baseCell_1)
{



    return max(baseCell_1 * exp2(float(uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f)))), 0.0010000000474974513f);
}


#line 97
void basis_0(float3 n_4, float3 thread* t_3, float3 thread* b_0)
{
    float _S64 = n_4.z;

#line 99
    float s_2;

#line 99
    if(_S64 >= 0.0f)
    {

#line 99
        s_2 = 1.0f;

#line 99
    }
    else
    {

#line 99
        s_2 = -1.0f;

#line 99
    }
    float a_0 = -1.0f / (s_2 + _S64);
    float _S65 = n_4.x;

#line 101
    float _S66 = n_4.y;

#line 101
    float k_0 = _S65 * _S66 * a_0;
    *t_3 = float3(1.0f + s_2 * _S65 * _S65 * a_0, s_2 * k_0, - s_2 * _S65);
    *b_0 = float3(k_0, s_2 + _S66 * _S66 * a_0, - _S66);
    return;
}


#line 205
uint hashCell_0(float3 pos_1, float3 n_5, float3 camOrg_1, float baseCell_2, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_1) / max(baseCell_2 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S67 = int3(floor(pos_1 / float3(max(baseCell_2 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S68 = an_0.x;

#line 213
    float _S69 = an_0.y;

#line 213
    bool _S70;

#line 213
    if(_S68 >= _S69)
    {

#line 213
        _S70 = _S68 >= (an_0.z);

#line 213
    }
    else
    {

#line 213
        _S70 = false;

#line 213
    }

#line 213
    uint nq_0;

#line 213
    if(_S70)
    {

#line 213
        if((n_5.x) >= 0.0f)
        {

#line 213
            nq_0 = 0U;

#line 213
        }
        else
        {

#line 213
            nq_0 = 1U;

#line 213
        }

#line 213
    }
    else
    {

#line 214
        if(_S69 >= (an_0.z))
        {

#line 214
            if((n_5.y) >= 0.0f)
            {

#line 214
                nq_0 = 2U;

#line 214
            }
            else
            {

#line 214
                nq_0 = 3U;

#line 214
            }

#line 214
        }
        else
        {

#line 215
            if((n_5.z) >= 0.0f)
            {

#line 215
                nq_0 = 4U;

#line 215
            }
            else
            {

#line 215
                nq_0 = 5U;

#line 215
            }

#line 214
        }

#line 213
    }


    uint _S71 = (as_type<uint>((_S67.x)));

#line 216
    uint _S72 = (as_type<uint>((_S67.y)));

#line 216
    uint _S73 = (as_type<uint>((_S67.z)));

#line 216
    uint h1_0 = rcPcg_0(((((_S71 * 73856093U) ^ (_S72 * 19349663U)) ^ (_S73 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S71 * 2246822519U + _S72 * 3266489917U + _S73 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 385 "shaders/include/rc_common.slang"
float3 rcEvalSharcDirectional_0(float3 radL0_0, float4 dirL1_0, float3 queryDir_0)
{
    if((dirL1_0.w) <= 0.05000000074505806f)
    {

#line 388
        return radL0_0;
    }

#line 389
    float3 _S74 = dirL1_0.xyz;

#line 389
    float dLen_0 = length(_S74);
    if(dLen_0 <= 9.9999997473787516e-05f)
    {

#line 391
        return radL0_0;
    }

    return radL0_0 * float3(clamp(1.0f + 0.30000001192092896f * saturate(dLen_0) * dot(_S74 / float3(dLen_0) , queryDir_0), 0.64999997615814209f, 1.3500000238418579f)) ;
}


#line 232 "shaders/aerion/rc_probe_trace.slang"
bool hashQueryDirectional_0(float3 pos_2, float3 n_6, float3 viewDir_0, float3 camOrg_2, float baseCell_3, float2 jitter2_0, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_8)
{
    float cell_0 = hashCellSize_0(pos_2, camOrg_2, baseCell_3);
    thread float3 t_4;

#line 235
    thread float3 b_1;
    basis_0(n_6, &t_4, &b_1);

    thread uint sig_1;
    uint _S75 = hashCell_0(pos_2 + (t_4 * float3((jitter2_0.x - 0.5f))  + b_1 * float3((jitter2_0.y - 0.5f)) ) * float3((cell_0 * 0.75f)) , n_6, camOrg_2, baseCell_3, &sig_1);

#line 239
    uint probe_0 = 0U;
    for(;;)
    {

#line 240
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 240
            break;
        }
        uint idx_1 = (_S75 + probe_0) & 262143U;
        uint device* _S76 = kernelContext_8->hashKeys_0+idx_1;

#line 243
        uint k_1 = *_S76;
        if((*_S76) == sig_1)
        {
            uint _S77 = 4U * idx_1;

#line 246
            uint _S78 = _S77 + 3U;
            if(kernelContext_8->hashRadiance_0[_S78] > 0.05000000074505806f)
            {
                uint _S79 = _S77 + 1U;

#line 249
                uint _S80 = _S77 + 2U;

                *outRad_1 = rcEvalSharcDirectional_0(float3(kernelContext_8->hashRadiance_0[_S77], kernelContext_8->hashRadiance_0[_S79], kernelContext_8->hashRadiance_0[_S80]), float4(kernelContext_8->sharcDir_0[_S77], kernelContext_8->sharcDir_0[_S79], kernelContext_8->sharcDir_0[_S80], kernelContext_8->sharcDir_0[_S78]), viewDir_0);
                return true;
            }
            *outRad_1 = float3(0.0f) ;
            return false;
        }
        if(k_1 == 0U)
        {

#line 258
            break;
        }

#line 240
        probe_0 = probe_0 + 1U;

#line 240
    }

#line 260
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 55
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_9)
{

#line 55
    return kernelContext_9->lights_0[kernelContext_9->params_0[5U] * 20U + 5888U + 2U * inst_1];
}


#line 106
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_10)
{

    float _S81 = d_1.x;

#line 109
    float _S82 = d_1.y;

#line 109
    float _S83 = d_1.z;


    float theta_0 = acos(clamp(- ((as_type<float>((kernelContext_10->lights_0[po_0 + 6U]))) * _S81 + (as_type<float>((kernelContext_10->lights_0[po_0 + 7U]))) * _S82 + (as_type<float>((kernelContext_10->lights_0[po_0 + 8U]))) * _S83), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((kernelContext_10->lights_0[po_0 + 3U]))) * _S81 + (as_type<float>((kernelContext_10->lights_0[po_0 + 4U]))) * _S82 + (as_type<float>((kernelContext_10->lights_0[po_0 + 5U]))) * _S83, (as_type<float>((kernelContext_10->lights_0[po_0]))) * _S81 + (as_type<float>((kernelContext_10->lights_0[po_0 + 1U]))) * _S82 + (as_type<float>((kernelContext_10->lights_0[po_0 + 2U]))) * _S83) * 57.2957763671875f;

#line 113
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 114
        phi_1 = phi_0 + 360.0f;

#line 114
    }
    else
    {

#line 114
        phi_1 = phi_0;

#line 114
    }

    uint _S84 = min(uint(theta_0), 179U);
    uint _S85 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S84);

    uint t_5 = po_0 + 9U;
    uint _S86 = t_5 + _S85 * 181U + _S84;
    uint _S87 = t_5 + (_S85 + 1U) * 181U + _S84;
    return mix(mix((as_type<float>((kernelContext_10->lights_0[_S86]))), (as_type<float>((kernelContext_10->lights_0[_S86 + 1U]))), ft_0), mix((as_type<float>((kernelContext_10->lights_0[_S87]))), (as_type<float>((kernelContext_10->lights_0[_S87 + 1U]))), ft_0), phi_1 - float(_S85));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 324 "shaders/aerion/rc_probe_trace.slang"
float shadowTransmittance_0(float3 org_0, float3 dir_2, float maxT_0, KernelContext_0 thread* kernelContext_11)
{

#line 324
    float tMin_0;

    if(kernelContext_11->params_0[9U] == 0U)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = org_0;
        (&ray_0)->Direction_0 = dir_2;
        (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
        (&ray_0)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_11->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        bool _S88 = ((&q_0)->next());
        uint _S89 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 336
        if(_S89 == 1U)
        {

#line 336
            tMin_0 = 0.0f;

#line 336
        }
        else
        {

#line 336
            tMin_0 = 1.0f;

#line 336
        }

#line 336
        return tMin_0;
    }

#line 336
    tMin_0 = 9.9999997473787516e-05f;

#line 336
    uint step_0 = 0U;

#line 336
    float trans_0 = 1.0f;



    for(;;)
    {

#line 340
        if(step_0 < 6U)
        {
        }
        else
        {

#line 340
            break;
        }

#line 340
        bool _S90;

        if(tMin_0 >= maxT_0)
        {

#line 342
            _S90 = true;

#line 342
        }
        else
        {

#line 342
            _S90 = trans_0 < 0.019999999552965164f;

#line 342
        }

#line 342
        if(_S90)
        {

#line 343
            break;
        }

#line 344
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = org_0;
        (&ray_1)->Direction_0 = dir_2;
        (&ray_1)->TMin_0 = tMin_0;
        (&ray_1)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_11->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S91 = ((&q_1)->next());
        uint _S92 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 352
        if(_S92 != 1U)
        {

#line 353
            break;
        }

#line 354
        uint _S93 = ((&q_1)->get_committed_instance_id());

#line 354
        uint _S94 = ((&q_1)->get_committed_primitive_id());

#line 354
        float2 _S95 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 354
        float _S96 = opacityAt_0(_S93, _S94, _S95, kernelContext_11);
        if(_S96 >= 0.99000000953674316f)
        {

#line 356
            return 0.0f;
        }

#line 357
        float trans_1 = trans_0 * (1.0f - _S96);
        float _S97 = ((&q_1)->get_committed_distance());

#line 358
        float _S98 = _S97 + 0.0010000000474974513f;

#line 340
        uint _S99 = step_0 + 1U;

#line 340
        tMin_0 = _S98;

#line 340
        step_0 = _S99;

#line 340
        trans_0 = trans_1;

#line 340
    }

#line 360
    return trans_0;
}


#line 173
uint sampleAlias_0(uint count_0, float u_1, KernelContext_0 thread* kernelContext_12)
{
    float s_3 = u_1 * float(count_0);
    uint _S100 = min(uint(s_3), count_0 - 1U);

    uint base_0 = 2U * _S100;

#line 178
    uint _S101;
    if((s_3 - float(_S100)) < (kernelContext_12->emitCdf_0)[base_0])
    {

#line 179
        _S101 = _S100;

#line 179
    }
    else
    {

#line 179
        _S101 = (as_type<uint>((kernelContext_12->emitCdf_0[base_0 + 1U])));

#line 179
    }

#line 179
    return _S101;
}


#line 126
float emitterSpreadCos_0(float packed_1)
{

    return packed_1 - float((uint(floor(max(packed_1, 0.0f) * 0.5f)) & 7U) * 2U);
}

float areaSpreadFactor_0(float cosl_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 9.9999997473787516e-06f)
    {

#line 136
        return 1.0f;
    }

#line 137
    if(cosl_0 <= cosHalf_0)
    {

#line 138
        return 0.0f;
    }

#line 139
    float t_6 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_6 * t_6 * (3.0f - 2.0f * t_6) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 444
float3 shadeSecondaryHit_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 453
    float3 wi_0;

#line 453
    float dist_0;

    float3 _S102 = float3(0.0f) ;
    float3 _S103 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 456
    uint _S104 = recvMask_0(instIdx_1, kernelContext_13);


    uint _S105 = kernelContext_13->params_0[5U];

#line 459
    uint li_0 = 0U;

#line 459
    float3 directIrrOverPi_0 = _S102;
    for(;;)
    {

#line 460
        if(li_0 < _S105)
        {
        }
        else
        {

#line 460
            break;
        }
        uint o_3 = li_0 * 20U;
        uint kind_0 = kernelContext_13->lights_0[o_3];
        if(kind_0 == 3U)
        {

#line 465
            li_0 = li_0 + 1U;

#line 460
            continue;
        }

#line 466
        if((kernelContext_13->lights_0[o_3 + 14U] & _S104) == 0U)
        {

#line 467
            li_0 = li_0 + 1U;

#line 460
            continue;
        }

#line 468
        float3 col_1 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_3 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 7U]))));

#line 469
        float3 liRad_0;



        if(kind_0 == 1U)
        {

#line 473
            wi_0 = - normalize(vec_0);

#line 473
            dist_0 = 1.00000001504746622e+30f;

#line 473
            liRad_0 = col_1;

#line 473
        }
        else
        {

#line 481
            float3 toL_0 = vec_0 - hitP_0;
            float _S106 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S106);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_1 / float3(_S106) ;
            uint _S107 = o_3 + 15U;

#line 486
            if(kernelContext_13->lights_0[_S107] != 0U)
            {

#line 486
                float _S108 = iesFactor_0(kernelContext_13->lights_0[_S107] - 1U, - wi_1, kernelContext_13);

#line 486
                wi_0 = liRad_1 * float3(_S108) ;

#line 486
            }
            else
            {

#line 486
                wi_0 = liRad_1;

#line 486
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_3 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_3 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_3 + 12U]))));

#line 491
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 488
            }
            else
            {

#line 488
                liRad_0 = wi_0;

#line 488
            }

#line 488
            wi_0 = wi_1;

#line 488
            dist_0 = dist_1;

#line 473
        }

#line 495
        float c_1 = dot(hitN_0, wi_0);

#line 495
        float3 directIrrOverPi_1;
        if(c_1 > 0.0f)
        {

#line 496
            float _S109 = shadowTransmittance_0(_S103, wi_0, dist_0 * 0.99900001287460327f, kernelContext_13);


            if(_S109 > 0.0f)
            {

#line 499
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_1 * _S109 / 3.1415927410125732f)) ;

#line 499
            }
            else
            {

#line 499
                directIrrOverPi_1 = directIrrOverPi_0;

#line 499
            }

#line 496
        }
        else
        {

#line 496
            directIrrOverPi_1 = directIrrOverPi_0;

#line 496
        }

#line 496
        directIrrOverPi_0 = directIrrOverPi_1;

#line 460
        li_0 = li_0 + 1U;

#line 460
    }

#line 504
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {


        bool _S110 = emitterCount_0 <= 4U;

#line 509
        if(_S110)
        {

#line 509
            li_0 = emitterCount_0;

#line 509
        }
        else
        {

#line 509
            li_0 = 1U;

#line 509
        }

#line 509
        uint ei_0 = 0U;
        for(;;)
        {

#line 510
            if(ei_0 < li_0)
            {
            }
            else
            {

#line 510
                break;
            }

#line 510
            uint lo_1;

            if(_S110)
            {

#line 512
                lo_1 = ei_0;

#line 512
            }
            else
            {

#line 512
                uint _S111 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), kernelContext_13);

#line 512
                lo_1 = _S111;

#line 512
            }
            uint e_0 = lo_1 * 16U;
            float3 a_1 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
            float3 b_2 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
            if(_S110)
            {

#line 519
                dist_0 = 1.0f;

#line 519
            }
            else
            {

#line 519
                dist_0 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 519
            }

            float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
            float u2_0 = hash01_0(seed_1 + 37U + ei_0 * 53U);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - hitP_0;
            float _S112 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
            float dist_2 = sqrt(_S112);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_0 = dot(hitN_0, wi_2);
            float cosl_1 = abs(dot(normalize(cross(b_2 - a_1, cTri_0 - a_1)), wi_2));
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_13->emitters_0[e_0 + 15U]);

#line 530
            bool _S113;
            if(cosi_0 > 0.0f)
            {

#line 531
                _S113 = cosl_1 > 9.9999997473787516e-06f;

#line 531
            }
            else
            {

#line 531
                _S113 = false;

#line 531
            }

#line 531
            bool _S114;

#line 531
            if(_S113)
            {

#line 531
                _S114 = sp_1 > 0.0f;

#line 531
            }
            else
            {

#line 531
                _S114 = false;

#line 531
            }

#line 531
            if(_S114)
            {

#line 531
                float _S115 = shadowTransmittance_0(_S103, wi_2, dist_2 * 0.99900001287460327f, kernelContext_13);


                if(_S115 > 0.0f)
                {

#line 534
                    wi_0 = directIrrOverPi_0 + le_0 * float3((_S115 * area_0 * cosi_0 * cosl_1 * sp_1 / (3.1415927410125732f * _S112 * dist_0))) ;

#line 534
                }
                else
                {

#line 534
                    wi_0 = directIrrOverPi_0;

#line 534
                }

#line 534
                directIrrOverPi_0 = wi_0;

#line 531
            }

#line 510
            ei_0 = ei_0 + 1U;

#line 510
        }

#line 505
    }

#line 541
    return float3((1.0f - hitMetal_0))  * hitAlb_0 * (directIrrOverPi_0 + cachedIndirect_0);
}

float3 traceRtProbeRay_0(float3 org_1, float3 dir_3, float minT_0, float maxT_1, float3 camOrg_3, float baseCell_4, bool useHashCache_0, uint seed_2, float thread* outHitT_1, bool thread* outHit_0, KernelContext_0 thread* kernelContext_14)
{

#line 554
    bool hasEnv_0;

    if(kernelContext_14->params_0[7U] > 0U)
    {

#line 556
        hasEnv_0 = kernelContext_14->params_0[8U] > 0U;

#line 556
    }
    else
    {

#line 556
        hasEnv_0 = false;

#line 556
    }

#line 556
    float _S116 = pf_0(14U, kernelContext_14);

#line 556
    float _S117 = pf_0(15U, kernelContext_14);

#line 556
    float _S118 = pf_0(16U, kernelContext_14);
    float3 sky_0 = float3(_S116, _S117, _S118);

#line 562
    float2 _S119 = float2(0.0f) ;

#line 562
    bool hitFound_0;

#line 562
    float hitMetal_1;

#line 562
    float hitT_0;

#line 562
    uint instIdx_2;

#line 562
    uint prim_1;

#line 562
    float2 bary_1;


    if(kernelContext_14->params_0[9U] == 0U)
    {
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = org_1;
        (&ray_2)->Direction_0 = dir_3;
        (&ray_2)->TMin_0 = minT_0;
        (&ray_2)->TMax_0 = maxT_1;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_14->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S120 = ((&q_2)->next());
        uint _S121 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 575
        bool _S122 = _S121 == 1U;

#line 575
        if(_S122)
        {

            uint _S123 = ((&q_2)->get_committed_instance_id());
            uint _S124 = ((&q_2)->get_committed_primitive_id());
            float2 _S125 = ((&q_2)->get_committed_triangle_barycentric_coord());
            float _S126 = ((&q_2)->get_committed_distance());

#line 581
            hitT_0 = _S126;

#line 581
            instIdx_2 = _S123;

#line 581
            prim_1 = _S124;

#line 581
            bary_1 = _S125;

#line 575
        }
        else
        {

#line 575
            hitT_0 = 0.0f;

#line 575
            instIdx_2 = 0U;

#line 575
            prim_1 = 0U;

#line 575
            bary_1 = _S119;

#line 575
        }

#line 575
        hitFound_0 = _S122;

#line 565
    }
    else
    {

#line 565
        hitMetal_1 = minT_0;

#line 565
        uint step_1 = 0U;

#line 587
        for(;;)
        {

#line 587
            if(step_1 < 6U)
            {
            }
            else
            {

#line 587
                hitFound_0 = false;

#line 587
                hitT_0 = 0.0f;

#line 587
                instIdx_2 = 0U;

#line 587
                prim_1 = 0U;

#line 587
                bary_1 = _S119;

#line 587
                break;
            }
            thread RayDesc_0 ray_3;
            (&ray_3)->Origin_0 = org_1;
            (&ray_3)->Direction_0 = dir_3;
            (&ray_3)->TMin_0 = hitMetal_1;
            (&ray_3)->TMax_0 = maxT_1;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
            (&q_3)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_14->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
            bool _S127 = ((&q_3)->next());
            uint _S128 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 597
            if(_S128 != 1U)
            {

#line 597
                hitFound_0 = false;

#line 597
                hitT_0 = 0.0f;

#line 597
                instIdx_2 = 0U;

#line 597
                prim_1 = 0U;

#line 597
                bary_1 = _S119;
                break;
            }

#line 599
            uint cInst_0 = ((&q_3)->get_committed_instance_id());
            uint cPrim_0 = ((&q_3)->get_committed_primitive_id());
            float2 cBary_0 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 601
            float _S129 = opacityAt_0(cInst_0, cPrim_0, cBary_0, kernelContext_14);

            if(_S129 >= 0.99000000953674316f)
            {

#line 603
                hitFound_0 = true;

#line 603
            }
            else
            {

#line 603
                if(_S129 > 0.05000000074505806f)
                {

#line 603
                    hitFound_0 = (hash01_0(seed_2 + 101U + step_1 * 31U)) < _S129;

#line 603
                }
                else
                {

#line 603
                    hitFound_0 = false;

#line 603
                }

#line 603
            }

#line 603
            if(hitFound_0)
            {

#line 609
                float _S130 = ((&q_3)->get_committed_distance());

#line 609
                hitFound_0 = true;

#line 609
                hitT_0 = _S130;

#line 609
                instIdx_2 = cInst_0;

#line 609
                prim_1 = cPrim_0;

#line 609
                bary_1 = cBary_0;
                break;
            }
            float _S131 = ((&q_3)->get_committed_distance());

#line 612
            float _S132 = _S131 + 0.0010000000474974513f;

#line 587
            uint _S133 = step_1 + 1U;

#line 587
            hitMetal_1 = _S132;

#line 587
            step_1 = _S133;

#line 587
        }

#line 565
    }

#line 616
    *outHit_0 = hitFound_0;

#line 616
    float3 nOut_1;
    if(!hitFound_0)
    {
        *outHitT_1 = 1.0e+05f;
        if(hasEnv_0)
        {

#line 620
            float3 _S134 = envRadiance_0(dir_3, kernelContext_14);

#line 620
            nOut_1 = _S134;

#line 620
        }
        else
        {

#line 620
            nOut_1 = sky_0;

#line 620
        }

#line 620
        return nOut_1;
    }

    *outHitT_1 = hitT_0;
    uint inst_2 = instIdx_2 * 16U;
    uint vo_1 = kernelContext_14->instances_0[inst_2];
    uint tri_1 = kernelContext_14->instances_0[inst_2 + 1U] + 3U * prim_1;
    uint mi_1 = kernelContext_14->instances_0[inst_2 + 2U] * 44U;
    uint i0_0 = kernelContext_14->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_14->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_14->indices_0[tri_1 + 2U] + vo_1;

#line 630
    InstXform_0 _S135 = loadInstXform_0(inst_2 + 4U, kernelContext_14);

#line 630
    float3 _S136 = vertexPos_0(i0_0, kernelContext_14);

#line 630
    thread InstXform_0 _S137 = _S135;

#line 630
    float3 _S138 = xformPoint_0(&_S137, _S136);

#line 630
    float3 _S139 = vertexPos_0(i1_0, kernelContext_14);

#line 630
    thread InstXform_0 _S140 = _S135;

#line 630
    float3 _S141 = xformPoint_0(&_S140, _S139);

#line 630
    float3 _S142 = vertexPos_0(i2_0, kernelContext_14);

#line 630
    thread InstXform_0 _S143 = _S135;

#line 630
    float3 _S144 = xformPoint_0(&_S143, _S142);

#line 635
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 637
    float3 _S145 = float3(b0_0) ;

#line 637
    float3 _S146 = float3(b1_1) ;

#line 637
    float3 _S147 = float3(b2_1) ;
    float3 hitP_1 = _S145 * _S138 + _S146 * _S141 + _S147 * _S144;

    float3 ng_1 = normalize(cross(_S141 - _S138, _S144 - _S138));
    bool outside_0 = (dot(ng_1, dir_3)) <= 0.0f;
    if(outside_0)
    {

#line 642
        nOut_1 = ng_1;

#line 642
    }
    else
    {

#line 642
        nOut_1 = - ng_1;

#line 642
    }

#line 642
    float3 _S148 = vertexNormal_0(i0_0, kernelContext_14);

#line 642
    float3 _S149 = vertexNormal_0(i1_0, kernelContext_14);

#line 642
    float3 _S150 = vertexNormal_0(i2_0, kernelContext_14);

#line 647
    float3 nsObj_0 = _S145 * _S148 + _S146 * _S149 + _S147 * _S150;

#line 647
    float3 hitN_1;

#line 647
    float3 hitP_2;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 648
        thread InstXform_0 _S151 = _S135;

#line 648
        NormalXform_0 _S152 = makeNormalXform_0(&_S151);

#line 648
        thread NormalXform_0 _S153 = _S152;

#line 648
        float3 _S154 = xformNormal_0(&_S153, _S148);

#line 648
        thread NormalXform_0 _S155 = _S152;

#line 648
        float3 _S156 = xformNormal_0(&_S155, _S149);

#line 648
        thread NormalXform_0 _S157 = _S152;

#line 648
        float3 _S158 = xformNormal_0(&_S157, _S150);

#line 654
        float3 ns_0 = normalize(_S145 * _S154 + _S146 * _S156 + _S147 * _S158);
        if((dot(ns_0, ng_1)) < 0.0f)
        {

#line 655
            hitN_1 = - ns_0;

#line 655
        }
        else
        {

#line 655
            hitN_1 = ns_0;

#line 655
        }

        if(outside_0)
        {
        }
        else
        {

#line 657
            hitN_1 = - hitN_1;

#line 657
        }
        if(outside_0)
        {

#line 658
            hitP_2 = shadingPointOffset_0(hitP_1, _S138, _S141, _S144, _S154, _S156, _S158, b1_1, b2_1, nOut_1);

#line 658
        }
        else
        {

#line 658
            hitP_2 = hitP_1;

#line 658
        }

#line 648
    }
    else
    {

#line 648
        hitP_2 = hitP_1;

#line 648
        hitN_1 = nOut_1;

#line 648
    }

#line 662
    float3 hitAlb_1 = float3(kernelContext_14->materials_0[mi_1], kernelContext_14->materials_0[mi_1 + 1U], kernelContext_14->materials_0[mi_1 + 2U]);
    float3 hitEm_1 = float3(kernelContext_14->materials_0[mi_1 + 3U], kernelContext_14->materials_0[mi_1 + 4U], kernelContext_14->materials_0[mi_1 + 5U]);
    float hitMetal_2 = kernelContext_14->materials_0[mi_1 + 6U];
    uint texBase_0 = uint(kernelContext_14->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_14->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_14->materials_0[mi_1 + 12U]);
    uint matFlags_0 = (as_type<uint>((kernelContext_14->materials_0[mi_1 + 35U])));

#line 668
    float3 hitAlb_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S159 = 8U * i0_0;
        uint _S160 = 8U * i1_0;
        uint _S161 = 8U * i2_0;

#line 673
        hitAlb_2 = hitAlb_1 * (_S145 * float3(kernelContext_14->uvs_0[_S159 + 4U], kernelContext_14->uvs_0[_S159 + 5U], kernelContext_14->uvs_0[_S159 + 6U]) + _S146 * float3(kernelContext_14->uvs_0[_S160 + 4U], kernelContext_14->uvs_0[_S160 + 5U], kernelContext_14->uvs_0[_S160 + 6U]) + _S147 * float3(kernelContext_14->uvs_0[_S161 + 4U], kernelContext_14->uvs_0[_S161 + 5U], kernelContext_14->uvs_0[_S161 + 6U]));

#line 669
    }
    else
    {

#line 669
        hitAlb_2 = hitAlb_1;

#line 669
    }

#line 676
    bool _S162 = texBase_0 > 0U;

#line 676
    if(_S162)
    {

#line 676
        hasEnv_0 = true;

#line 676
    }
    else
    {

#line 676
        hasEnv_0 = texMR_0 > 0U;

#line 676
    }

#line 676
    if(hasEnv_0)
    {

#line 676
        hasEnv_0 = true;

#line 676
    }
    else
    {

#line 676
        hasEnv_0 = texEm_0 > 0U;

#line 676
    }

#line 676
    float3 hitEm_2;

#line 676
    if(hasEnv_0)
    {
        uint _S163 = 8U * i0_0;
        uint _S164 = 8U * i1_0;
        uint _S165 = 8U * i2_0;

#line 680
        float2 _S166 = float2(b0_0) ;

#line 680
        float2 _S167 = float2(b1_1) ;

#line 680
        float2 _S168 = float2(b2_1) ;
        float2 uv_2 = _S166 * float2(kernelContext_14->uvs_0[_S163], kernelContext_14->uvs_0[_S163 + 1U]) + _S167 * float2(kernelContext_14->uvs_0[_S164], kernelContext_14->uvs_0[_S164 + 1U]) + _S168 * float2(kernelContext_14->uvs_0[_S165], kernelContext_14->uvs_0[_S165 + 1U]);
        if(_S162)
        {

#line 682
            float2 baseUv_0;


            if((matFlags_0 & 2U) != 0U)
            {

#line 685
                baseUv_0 = _S166 * float2(kernelContext_14->uvs_0[_S163 + 2U], kernelContext_14->uvs_0[_S163 + 3U]) + _S167 * float2(kernelContext_14->uvs_0[_S164 + 2U], kernelContext_14->uvs_0[_S164 + 3U]) + _S168 * float2(kernelContext_14->uvs_0[_S165 + 2U], kernelContext_14->uvs_0[_S165 + 3U]);

#line 685
            }
            else
            {

#line 685
                baseUv_0 = uv_2;

#line 685
            }

#line 685
            hitAlb_2 = hitAlb_2 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (baseUv_0), level((2.0f)))).xyz;

#line 682
        }

#line 696
        if(texMR_0 > 0U)
        {

#line 696
            hitMetal_1 = hitMetal_2 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).z;

#line 696
        }
        else
        {

#line 696
            hitMetal_1 = hitMetal_2;

#line 696
        }

#line 702
        if(texEm_0 > 0U)
        {

#line 702
            hitEm_2 = hitEm_1 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 702
        }
        else
        {

#line 702
            hitEm_2 = hitEm_1;

#line 702
        }

#line 676
    }
    else
    {

#line 676
        hitEm_2 = hitEm_1;

#line 676
        hitMetal_1 = hitMetal_2;

#line 676
    }

#line 710
    thread float3 cachedInd_0 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 711
        bool _S169 = hashQueryDirectional_0(hitP_2, hitN_1, - dir_3, camOrg_3, baseCell_4, float2(hash01_0(seed_2 + 41U), hash01_0(seed_2 + 59U)), &cachedInd_0, kernelContext_14);

#line 711
    }

#line 711
    float3 _S170 = shadeSecondaryHit_0(instIdx_2, hitP_2, nOut_1, hitN_1, hitAlb_2, hitEm_2, hitMetal_1, cachedInd_0, seed_2, kernelContext_14);

#line 717
    return _S170;
}


#line 43 "shaders/include/rc_common.slang"
float2 rcOctEncode_0(float3 n_7)
{
    float _S171 = n_7.z;
    float2 p_2 = n_7.xy / float2(max(abs(n_7.x) + abs(n_7.y) + abs(_S171), 1.00000001168609742e-07f)) ;

#line 46
    float2 p_3;
    if(_S171 < 0.0f)
    {
        float2 _S172 = float2(1.0f)  - abs(p_2.yx);

#line 49
        float _S173;

#line 49
        if((p_2.x) >= 0.0f)
        {

#line 49
            _S173 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S173 = -1.0f;

#line 49
        }

#line 49
        float _S174;

#line 49
        if((p_2.y) >= 0.0f)
        {

#line 49
            _S174 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S174 = -1.0f;

#line 49
        }

#line 49
        p_3 = _S172 * float2(_S173, _S174);

#line 47
    }
    else
    {

#line 47
        p_3 = p_2;

#line 47
    }

#line 47
    float2 _S175 = float2(0.5f) ;



    return p_3 * _S175 + _S175;
}


#line 253
uint rcWrcClipIndex_0(uint cascade_1, int3 worldCell_0)
{
    uint3 _S176 = uint3(worldCell_0 & int3(int(15), int(15), int(15)));
    return cascade_1 * 4096U + ((_S176.z * 16U + _S176.y) * 16U + _S176.x);
}


#line 276
uint rcWrcMetaCascade_0(uint packed_3)
{

#line 276
    return packed_3 & 7U;
}


#line 278
uint rcWrcMetaSampleCount_0(uint packed_4)
{

#line 278
    return (packed_4 >> 16U) & 65535U;
}


#line 259
uint2 rcWrcAtlasOrigin_0(uint poolSlot_0)
{


    return uint2(poolSlot_0 % 64U * 8U, poolSlot_0 / 64U * 8U);
}


#line 299
bool rcSampleWorldRadianceCache_0(float3 worldPos_2, float3 dir_4, uint device* wrcParams_1, uint device* wrcClipmap_1, uint device* wrcProbeMeta_1, texture2d<float, access::sample> wrcProbeAtlas_1, float3 thread* outRad_2, float thread* outHitT_2)
{

#line 309
    float3 _S177 = float3(0.0f) ;

#line 309
    *outRad_2 = _S177;
    *outHitT_2 = 1.0e+05f;
    if(wrcParams_1[3U] != 0U)
    {

#line 312
        return false;
    }
    float baseSpacing_2 = (as_type<float>((wrcParams_1[0U])));

    uint startC_0 = rcWrcSelectCascade_0(worldPos_2, float3((as_type<float>((wrcParams_1[4U]))), (as_type<float>((wrcParams_1[5U]))), (as_type<float>((wrcParams_1[6U])))), baseSpacing_2);
    if(startC_0 >= 4U)
    {

#line 318
        return false;
    }

    float2 octPos_0 = saturate(rcOctEncode_0(dir_4)) * float2(8.0f)  - float2(0.5f) ;
    int2 _S178 = int2(int(7), int(7));

#line 322
    int2 o0_0 = clamp(int2(floor(octPos_0)), int2(int(0), int(0)), _S178);
    int2 _S179 = min(o0_0 + int2(int(1), int(1)), _S178);
    float2 _S180 = saturate(octPos_0 - float2(o0_0));

#line 324
    uint c_2 = startC_0;


    for(;;)
    {

#line 327
        if(c_2 < 4U)
        {
        }
        else
        {

#line 327
            break;
        }

        float3 gridF_0 = worldPos_2 / float3(rcWrcCellSize_0(baseSpacing_2, c_2))  - float3(0.5f) ;
        int3 _S181 = int3(floor(gridF_0));
        float3 _S182 = saturate(gridF_0 - float3(_S181));

#line 332
        uint corner_0 = 0U;

#line 332
        float3 radSum_0 = _S177;

#line 332
        float hitSum_0 = 0.0f;

#line 332
        float wSum_0 = 0.0f;

#line 339
        for(;;)
        {

#line 339
            if(corner_0 < 8U)
            {
            }
            else
            {

#line 339
                break;
            }
            int _S183 = int(corner_0 & 1U);

#line 341
            int _S184 = int((corner_0 >> 1U) & 1U);

#line 341
            int _S185 = int((corner_0 >> 2U) & 1U);
            int3 wc_0 = _S181 + int3(_S183, _S184, _S185);

            uint slot_0 = wrcClipmap_1[rcWrcClipIndex_0(c_2, wc_0)];
            if(slot_0 >= 4096U)
            {

#line 346
                corner_0 = corner_0 + 1U;

#line 339
                continue;
            }

#line 348
            uint mo_0 = slot_0 * 4U;

            uint packed_5 = wrcProbeMeta_1[mo_0 + 3U];

#line 350
            bool _S186;
            if(any(int3((as_type<int>((wrcProbeMeta_1[mo_0]))), (as_type<int>((wrcProbeMeta_1[mo_0 + 1U]))), (as_type<int>((wrcProbeMeta_1[mo_0 + 2U])))) != wc_0))
            {

#line 351
                _S186 = true;

#line 351
            }
            else
            {

#line 351
                _S186 = (rcWrcMetaCascade_0(packed_5)) != c_2;

#line 351
            }

#line 351
            bool _S187;

#line 351
            if(_S186)
            {

#line 351
                _S187 = true;

#line 351
            }
            else
            {

#line 351
                _S187 = (rcWrcMetaSampleCount_0(packed_5)) == 0U;

#line 351
            }

#line 351
            if(_S187)
            {

#line 352
                corner_0 = corner_0 + 1U;

#line 339
                continue;
            }

#line 339
            float wx_0;

#line 354
            if(_S183 != int(0))
            {

#line 354
                wx_0 = _S182.x;

#line 354
            }
            else
            {

#line 354
                wx_0 = 1.0f - _S182.x;

#line 354
            }

#line 354
            float wy_0;
            if(_S184 != int(0))
            {

#line 355
                wy_0 = _S182.y;

#line 355
            }
            else
            {

#line 355
                wy_0 = 1.0f - _S182.y;

#line 355
            }

#line 355
            float wz_0;
            if(_S185 != int(0))
            {

#line 356
                wz_0 = _S182.z;

#line 356
            }
            else
            {

#line 356
                wz_0 = 1.0f - _S182.z;

#line 356
            }
            float w_2 = wx_0 * wy_0 * wz_0;
            if(w_2 <= 9.9999997473787516e-06f)
            {

#line 359
                corner_0 = corner_0 + 1U;

#line 339
                continue;
            }

#line 362
            int2 _S188 = int2(rcWrcAtlasOrigin_0(slot_0));

#line 362
            int3 _S189 = int3(_S188 + o0_0, int(0));
            int3 _S190 = int3(_S188 + int2(_S179.x, o0_0.y), int(0));
            int3 _S191 = int3(_S188 + int2(o0_0.x, _S179.y), int(0));
            int3 _S192 = int3(_S188 + _S179, int(0));
            float4 _S193 = float4(_S180.x) ;

#line 366
            float4 s_4 = mix(mix(((wrcProbeAtlas_1).read(vec<uint,2>(((_S189)).xy), uint(((_S189)).z))), ((wrcProbeAtlas_1).read(vec<uint,2>(((_S190)).xy), uint(((_S190)).z))), _S193), mix(((wrcProbeAtlas_1).read(vec<uint,2>(((_S191)).xy), uint(((_S191)).z))), ((wrcProbeAtlas_1).read(vec<uint,2>(((_S192)).xy), uint(((_S192)).z))), _S193), float4(_S180.y) );


            float hitSum_1 = hitSum_0 + s_4.w * w_2;
            float wSum_1 = wSum_0 + w_2;

#line 370
            radSum_0 = radSum_0 + s_4.xyz * float3(w_2) ;

#line 370
            hitSum_0 = hitSum_1;

#line 370
            wSum_0 = wSum_1;

#line 339
            corner_0 = corner_0 + 1U;

#line 339
        }

#line 373
        if(wSum_0 > 0.05000000074505806f)
        {
            *outRad_2 = radSum_0 / float3(wSum_0) ;
            *outHitT_2 = hitSum_0 / wSum_0;
            return true;
        }

#line 327
        c_2 = c_2 + 1U;

#line 327
    }

#line 380
    return false;
}


#line 52 "shaders/aerion/rc_probe_trace.slang"
float lum_0(float3 c_3)
{

#line 52
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 720
float3 clampFirefly_0(float3 c_4, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 723
        return c_4;
    }

#line 724
    float l_1 = lum_0(c_4);

#line 724
    float3 _S194;
    if(l_1 > maxRad_0)
    {

#line 725
        _S194 = c_4 * float3((maxRad_0 / l_1)) ;

#line 725
    }
    else
    {

#line 725
        _S194 = c_4;

#line 725
    }

#line 725
    return _S194;
}


#line 66 "shaders/include/rc_common.slang"
float rcOctCellSolidAngle_0(float2 uv_3)
{
    float2 f_2 = uv_3 * float2(2.0f)  - float2(1.0f) ;
    float _S195 = f_2.x;

#line 69
    float _S196 = f_2.y;

#line 69
    float _S197 = 1.0f - abs(_S195) - abs(_S196);

#line 69
    thread float3 p_4 = float3(_S195, _S196, _S197);
    float t_7 = saturate(- _S197);
    float2 _S198 = float2(_S195, _S196);

#line 71
    float _S199;

#line 71
    if(_S195 >= 0.0f)
    {

#line 71
        _S199 = - t_7;

#line 71
    }
    else
    {

#line 71
        _S199 = t_7;

#line 71
    }

#line 71
    float _S200;

#line 71
    if((p_4.y) >= 0.0f)
    {

#line 71
        _S200 = - t_7;

#line 71
    }
    else
    {

#line 71
        _S200 = t_7;

#line 71
    }

#line 71
    p_4.xy = _S198 + float2(_S199, _S200);
    float r2_2 = dot(p_4, p_4);
    return 0.0625f / max(r2_2 * sqrt(r2_2), 9.9999997473787516e-06f);
}


#line 264 "shaders/aerion/rc_probe_trace.slang"
void hashDepositDirectional_0(float3 pos_3, float3 n_8, float3 camOrg_4, float baseCell_5, float3 rad_0, float3 dirL1_1, bool hasDir_0, KernelContext_0 thread* kernelContext_15)
{

    float3 _S201 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_2;
    uint _S202 = hashCell_0(pos_3, n_8, camOrg_4, baseCell_5, &sig_2);

#line 269
    uint probe_1 = 0U;
    for(;;)
    {

#line 270
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 270
            break;
        }
        uint idx_2 = (_S202 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_15->hashKeys_0+idx_2)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 274
        bool _S203;
        if(prev_0 == 0U)
        {

#line 275
            _S203 = true;

#line 275
        }
        else
        {

#line 275
            _S203 = prev_0 == sig_2;

#line 275
        }

#line 275
        if(_S203)
        {

            uint _S204 = 4U * idx_2;

#line 278
            uint _S205 = _S204 + 3U;

#line 278
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+_S205)), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S206 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+_S204)), uint(_S201.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S207 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S204 + 1U))), uint(_S201.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S208 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S204 + 2U))), uint(_S201.z * 1024.0f + 0.5f), memory_order_relaxed);

#line 279
            }

#line 285
            if(hasDir_0)
            {

                uint prevDCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+_S205)), 1U, memory_order_relaxed);
                if(prevDCnt_0 < 16384U)
                {
                    float3 d_2 = clamp(dirL1_1, float3(-1.0f) , float3(1.0f) );
                    uint _S209 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+_S204)), uint(int(32768) + int(round(d_2.x * 512.0f))), memory_order_relaxed);
                    uint _S210 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+(_S204 + 1U))), uint(int(32768) + int(round(d_2.y * 512.0f))), memory_order_relaxed);
                    uint _S211 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+(_S204 + 2U))), uint(int(32768) + int(round(d_2.z * 512.0f))), memory_order_relaxed);

#line 289
                }

#line 285
            }

#line 297
            return;
        }

#line 270
        probe_1 = probe_1 + 1U;

#line 270
    }

#line 300
    return;
}


#line 735
[[kernel]] void rc_probe_trace(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(13)]], uint device* rcProbeHeaders_1 [[buffer(14)]], texture2d<float, access::read_write> rcProbeRadianceOut_1 [[texture(5)]], uint device* params_1 [[buffer(12)]], texture2d<uint, access::sample> curIds_1 [[texture(2)]], texture2d<float, access::sample> curGuide_1 [[texture(1)]], float device* curMotion_1 [[buffer(18)]], texture2d<float, access::sample> prevDirect_1 [[texture(3)]], texture2d<float, access::sample> prevIndirect_1 [[texture(4)]], uint device* wrcParams_2 [[buffer(15)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(19)]], float device* hashRadiance_1 [[buffer(21)]], float device* sharcDir_1 [[buffer(23)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* wrcClipmap_2 [[buffer(16)]], uint device* wrcProbeMeta_2 [[buffer(17)]], texture2d<float, access::sample> wrcProbeAtlas_2 [[texture(0)]], uint device* hashAccum_1 [[buffer(20)]], uint device* sharcDirAccum_1 [[buffer(22)]])
{

#line 735
    thread KernelContext_0 kernelContext_16;

#line 735
    (&kernelContext_16)->rcParams_0 = rcParams_1;

#line 735
    (&kernelContext_16)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 735
    (&kernelContext_16)->rcProbeRadianceOut_0 = rcProbeRadianceOut_1;

#line 735
    (&kernelContext_16)->params_0 = params_1;

#line 735
    (&kernelContext_16)->curIds_0 = curIds_1;

#line 735
    (&kernelContext_16)->curGuide_0 = curGuide_1;

#line 735
    (&kernelContext_16)->curMotion_0 = curMotion_1;

#line 735
    (&kernelContext_16)->prevDirect_0 = prevDirect_1;

#line 735
    (&kernelContext_16)->prevIndirect_0 = prevIndirect_1;

#line 735
    (&kernelContext_16)->wrcParams_0 = wrcParams_2;

#line 735
    (&kernelContext_16)->scene_0 = scene_1;

#line 735
    (&kernelContext_16)->instances_0 = instances_1;

#line 735
    (&kernelContext_16)->materials_0 = materials_1;

#line 735
    (&kernelContext_16)->indices_0 = indices_1;

#line 735
    (&kernelContext_16)->uvs_0 = uvs_1;

#line 735
    (&kernelContext_16)->texHeap_0 = texHeap_1;

#line 735
    (&kernelContext_16)->envPixels_0 = envPixels_1;

#line 735
    (&kernelContext_16)->positions_0 = positions_1;

#line 735
    (&kernelContext_16)->vnormals_0 = vnormals_1;

#line 735
    (&kernelContext_16)->hashKeys_0 = hashKeys_1;

#line 735
    (&kernelContext_16)->hashRadiance_0 = hashRadiance_1;

#line 735
    (&kernelContext_16)->sharcDir_0 = sharcDir_1;

#line 735
    (&kernelContext_16)->lights_0 = lights_1;

#line 735
    (&kernelContext_16)->emitCdf_0 = emitCdf_1;

#line 735
    (&kernelContext_16)->emitters_0 = emitters_1;

#line 735
    (&kernelContext_16)->wrcClipmap_0 = wrcClipmap_2;

#line 735
    (&kernelContext_16)->wrcProbeMeta_0 = wrcProbeMeta_2;

#line 735
    (&kernelContext_16)->wrcProbeAtlas_0 = wrcProbeAtlas_2;

#line 735
    (&kernelContext_16)->hashAccum_0 = hashAccum_1;

#line 735
    (&kernelContext_16)->sharcDirAccum_0 = sharcDirAccum_1;

#line 735
    threadgroup array<float3, int(64)> gsIrrSum_1;

#line 735
    (&kernelContext_16)->gsIrrSum_0 = &gsIrrSum_1;

#line 735
    threadgroup array<float, int(64)> gsIrrW_1;

#line 735
    (&kernelContext_16)->gsIrrW_0 = &gsIrrW_1;

#line 735
    threadgroup array<float3, int(64)> gsDirSum_1;

#line 735
    (&kernelContext_16)->gsDirSum_0 = &gsDirSum_1;

#line 735
    threadgroup array<float, int(64)> gsLumW_1;

#line 735
    (&kernelContext_16)->gsLumW_0 = &gsLumW_1;

    uint probeIdx_1 = gid_0.x;

    if(probeIdx_1 >= rcParams_1[6U])
    {

#line 740
        return;
    }
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;

    uint2 _S212 = rcProbeAtlasOrigin_0(probeIdx_1, (&kernelContext_16)->rcParams_0[5U]);

#line 744
    uint2 _S213 = ltid_0.xy;

#line 744
    uint2 dstCoord_0 = _S212 + _S213;

    RcProbeHeader_0 h_3 = rcLoadProbeHeader_0((&kernelContext_16)->rcProbeHeaders_0, probeIdx_1);
    if(((h_3.flags_0) & 1U) == 0U)
    {
        (&kernelContext_16)->rcProbeRadianceOut_0.write(float4(0.0f) ,dstCoord_0);
        return;
    }

    uint lowW_0 = (&kernelContext_16)->params_0[0U];
    uint lowH_0 = (&kernelContext_16)->params_0[1U];

#line 754
    float _S214 = pf_0(2U, &kernelContext_16);

#line 754
    float _S215 = pf_0(59U, &kernelContext_16);


    float _S216 = float(lowW_0);

#line 757
    float _S217 = float(lowH_0);

#line 757
    float aspect_2 = _S216 / _S217 * max(_S215, 9.9999997473787516e-05f);
    uint frameIdx_0 = (&kernelContext_16)->params_0[4U];
    uint giFlags_0 = (&kernelContext_16)->params_0[52U];

#line 759
    bool useSS_0;
    if((giFlags_0 & 1U) != 0U)
    {

#line 760
        useSS_0 = (&kernelContext_16)->params_0[55U] != 0U;

#line 760
    }
    else
    {

#line 760
        useSS_0 = false;

#line 760
    }
    bool useCache_0 = (giFlags_0 & 4U) != 0U;

#line 761
    float _S218 = pf_0(53U, &kernelContext_16);
    float _S219 = max(_S218, 0.05000000074505806f);

#line 762
    float _S220 = pf_0(54U, &kernelContext_16);

#line 762
    float _S221 = pf_0(24U, &kernelContext_16);

#line 762
    float _S222 = pf_0(28U, &kernelContext_16);

#line 762
    float _S223 = pf_0(32U, &kernelContext_16);

    float3 camOrg_5 = float3(_S221, _S222, _S223);

    float2 _S224 = float2(_S213);

#line 766
    float2 _S225 = float2(0.125f) ;

#line 766
    float2 cellCenterUv_0 = (_S224 + float2(0.5f) ) * _S225;

    float centerNd_0 = dot(rcOctDecode_0(cellCenterUv_0), h_3.normal_0);

    float2 bn_0 = rcBlueNoise2_0(dstCoord_0, frameIdx_0, 0U);

    float3 dir_5 = rcOctDecode_0((_S224 + mix(float2(0.15000000596046448f) , float2(0.85000002384185791f) , bn_0)) * _S225);
    float nd_0 = dot(dir_5, h_3.normal_0);

    float3 _S226 = float3(0.0f) ;

#line 775
    thread float3 rad_1 = _S226;
    thread float hitT_1 = 0.0f;

#line 776
    float nd_1;

#line 776
    float3 dir_6;

    if(centerNd_0 > -0.05000000074505806f)
    {

        if(nd_0 < 0.019999999552965164f)
        {
            float3 dir_7 = normalize(dir_5 + h_3.normal_0 * float3((0.019999999552965164f - nd_0)) );

#line 783
            nd_1 = dot(dir_7, h_3.normal_0);

#line 783
            dir_6 = dir_7;

#line 781
        }
        else
        {

#line 781
            nd_1 = nd_0;

#line 781
            dir_6 = dir_5;

#line 781
        }

#line 786
        float3 rayOrg_0 = h_3.worldPos_0 + h_3.normal_0 * float3(max(_S219 * 0.019999999552965164f, 0.0024999999441206455f)) ;
        uint seed_3 = probeIdx_1 * 1973U + tid_0 * 97U + frameIdx_0 * 9277U + 26699U;


        if(useSS_0)
        {

#line 790
            useSS_0 = nd_1 > 0.11999999731779099f;

#line 790
        }
        else
        {

#line 790
            useSS_0 = false;

#line 790
        }

#line 790
        bool hitSS_0;

#line 790
        if(useSS_0)
        {

#line 790
            bool _S227 = screenSpaceTrace_0(rayOrg_0, dir_6, _S216, _S217, aspect_2, _S214, _S219, bn_0.x, &rad_1, &hitT_1, &kernelContext_16);

#line 790
            hitSS_0 = _S227;

#line 790
        }
        else
        {

#line 790
            hitSS_0 = false;

#line 790
        }

#line 795
        if(!hitSS_0)
        {

#line 795
            bool useWrc_0;

#line 800
            if(((&kernelContext_16)->rcParams_0[8U] & 2U) != 0U)
            {

#line 800
                useWrc_0 = (&kernelContext_16)->wrcParams_0[3U] == 0U;

#line 800
            }
            else
            {

#line 800
                useWrc_0 = false;

#line 800
            }

#line 800
            float tSplit_0;

            if(useWrc_0)
            {
                float wrcBase_0 = (as_type<float>(((&kernelContext_16)->wrcParams_0[0U])));
                float _S228 = max((as_type<float>(((&kernelContext_16)->wrcParams_0[9U]))), 1.5f);
                uint wCascade_0 = rcWrcSelectCascade_0(h_3.worldPos_0, camOrg_5, wrcBase_0);
                if(wCascade_0 < 4U)
                {

#line 807
                    tSplit_0 = max(rcWrcCellSize_0(wrcBase_0, wCascade_0) * _S228, 1.5f);

#line 807
                }
                else
                {

#line 807
                    tSplit_0 = 1.00000001504746622e+30f;

#line 807
                }

#line 802
            }
            else
            {

#line 802
                tSplit_0 = 1.00000001504746622e+30f;

#line 802
            }

#line 811
            thread bool hitLocal_0 = false;

#line 811
            float3 _S229 = traceRtProbeRay_0(rayOrg_0, dir_6, 0.0010000000474974513f, tSplit_0, camOrg_5, _S219, useCache_0, seed_3, &hitT_1, &hitLocal_0, &kernelContext_16);
            rad_1 = _S229;
            if(!hitLocal_0)
            {

#line 813
                useSS_0 = useWrc_0;

#line 813
            }
            else
            {

#line 813
                useSS_0 = false;

#line 813
            }

#line 813
            if(useSS_0)
            {

#line 813
                useSS_0 = tSplit_0 < 1.00000002004087734e+20f;

#line 813
            }
            else
            {

#line 813
                useSS_0 = false;

#line 813
            }

#line 813
            if(useSS_0)
            {
                thread float3 wrcRad_0;
                thread float wrcHit_0;
                bool _S230 = rcSampleWorldRadianceCache_0(rayOrg_0 + dir_6 * float3(tSplit_0) , dir_6, (&kernelContext_16)->wrcParams_0, (&kernelContext_16)->wrcClipmap_0, (&kernelContext_16)->wrcProbeMeta_0, (&kernelContext_16)->wrcProbeAtlas_0, &wrcRad_0, &wrcHit_0);

#line 817
                if(_S230)
                {

#line 827
                    rad_1 = wrcRad_0;
                    hitT_1 = tSplit_0 + wrcHit_0;

#line 817
                }
                else
                {

#line 833
                    thread bool hitFar_0 = false;

#line 833
                    float3 _S231 = traceRtProbeRay_0(rayOrg_0, dir_6, tSplit_0, 1.00000001504746622e+30f, camOrg_5, _S219, useCache_0, seed_3 + 199U, &hitT_1, &hitFar_0, &kernelContext_16);
                    rad_1 = _S231;

#line 817
                }

#line 813
            }

#line 795
        }

#line 840
        rad_1 = clampFirefly_0(max(rad_1, _S226), _S220 * 2.0f);

#line 778
    }
    else
    {

#line 778
        nd_1 = nd_0;

#line 778
        dir_6 = dir_5;

#line 778
    }

#line 843
    (&kernelContext_16)->rcProbeRadianceOut_0.write(float4(rad_1, hitT_1),dstCoord_0);



    float wCos_0 = max(nd_1, 0.0f) * rcOctCellSolidAngle_0(cellCenterUv_0);
    float lRad_0 = lum_0(rad_1) * wCos_0;

#line 848
    array<float3, int(64)> threadgroup* _S232 = (&kernelContext_16)->gsIrrSum_0;
    (*_S232)[tid_0] = rad_1 * float3(wCos_0) ;

#line 849
    array<float, int(64)> threadgroup* _S233 = (&kernelContext_16)->gsIrrW_0;
    (*_S233)[tid_0] = wCos_0;

#line 850
    array<float3, int(64)> threadgroup* _S234 = (&kernelContext_16)->gsDirSum_0;
    (*_S234)[tid_0] = dir_6 * float3(lRad_0) ;

#line 851
    array<float, int(64)> threadgroup* _S235 = (&kernelContext_16)->gsLumW_0;
    (*_S235)[tid_0] = lRad_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 853
    uint s_5 = 32U;

    for(;;)
    {

#line 855
        if(s_5 > 0U)
        {
        }
        else
        {

#line 855
            break;
        }
        if(tid_0 < s_5)
        {
            uint _S236 = tid_0 + s_5;

#line 859
            (*_S232)[tid_0] = (*_S232)[tid_0] + (*(&kernelContext_16)->gsIrrSum_0)[_S236];
            (*_S233)[tid_0] = (*_S233)[tid_0] + (*(&kernelContext_16)->gsIrrW_0)[_S236];
            (*_S234)[tid_0] = (*_S234)[tid_0] + (*(&kernelContext_16)->gsDirSum_0)[_S236];
            (*_S235)[tid_0] = (*_S235)[tid_0] + (*(&kernelContext_16)->gsLumW_0)[_S236];

#line 857
        }

#line 864
        threadgroup_barrier(mem_flags::mem_threadgroup);

#line 855
        s_5 = s_5 >> 1U;

#line 855
    }

#line 867
    if(tid_0 == 0U)
    {

#line 867
        useSS_0 = useCache_0;

#line 867
    }
    else
    {

#line 867
        useSS_0 = false;

#line 867
    }

#line 867
    if(useSS_0)
    {

#line 867
        useSS_0 = ((*(&kernelContext_16)->gsIrrW_0)[int(0)]) > 9.9999997473787516e-06f;

#line 867
    }
    else
    {

#line 867
        useSS_0 = false;

#line 867
    }

#line 867
    if(useSS_0)
    {
        float3 irrOverPi_0 = (*(&kernelContext_16)->gsIrrSum_0)[int(0)] / float3((*(&kernelContext_16)->gsIrrW_0)[int(0)]) ;

#line 869
        array<float, int(64)> threadgroup* _S237 = (&kernelContext_16)->gsLumW_0;
        bool hasDir_1 = ((*_S237)[int(0)]) > 9.9999997473787516e-06f;

#line 870
        float3 dirL1_2;
        if(hasDir_1)
        {

#line 871
            dirL1_2 = (*(&kernelContext_16)->gsDirSum_0)[int(0)] / float3((*_S237)[int(0)]) ;

#line 871
        }
        else
        {

#line 871
            dirL1_2 = _S226;

#line 871
        }

#line 871
        hashDepositDirectional_0(h_3.worldPos_0, h_3.normal_0, camOrg_5, _S219, irrOverPi_0, dirL1_2, hasDir_1, &kernelContext_16);

#line 867
    }

#line 874
    return;
}

