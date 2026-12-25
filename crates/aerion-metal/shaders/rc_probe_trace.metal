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


#line 803 "shaders/aerion/rc_probe_trace.slang"
struct KernelContext_0
{
    uint device* rcParams_0;
    uint device* rcProbeHeaders_0;
    texture2d<float, access::read_write> rcProbeRadianceOut_0;
    uint device* params_0;
    texture2d<float, access::sample> rcProbePdf_0;
    uint device* wrcParams_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::sample> curGuide_0;
    float device* curMotion_0;
    texture2d<float, access::sample> prevDirect_0;
    texture2d<float, access::sample> prevIndirect_0;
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
    array<float, int(64)> threadgroup* gsCellImp_0;
    array<uint, int(64)> threadgroup* gsCellActive_0;
    array<uint, int(64)> threadgroup* gsHelperTarget_0;
    array<uint, int(64)> threadgroup* gsHelperSubIdx_0;
    array<float3, int(64)> threadgroup* gsRayRad_0;
    array<float, int(64)> threadgroup* gsRayHit_0;
    array<float3, int(64)> threadgroup* gsIrrSum_0;
    array<float, int(64)> threadgroup* gsIrrW_0;
    array<float3, int(64)> threadgroup* gsDirSum_0;
    array<float, int(64)> threadgroup* gsLumW_0;
};


#line 52
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 52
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


#line 243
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
        int _S8 = rel_0.x;

#line 290
        bool _S9;

#line 290
        if(_S8 >= int(-7))
        {

#line 290
            _S9 = _S8 <= int(6);

#line 290
        }
        else
        {

#line 290
            _S9 = false;

#line 290
        }

#line 290
        bool _S10;

#line 290
        if(_S9)
        {

#line 290
            _S10 = (rel_0.y) >= int(-7);

#line 290
        }
        else
        {

#line 290
            _S10 = false;

#line 290
        }

#line 290
        bool _S11;

#line 290
        if(_S10)
        {

#line 290
            _S11 = (rel_0.y) <= int(6);

#line 290
        }
        else
        {

#line 290
            _S11 = false;

#line 290
        }

#line 290
        bool _S12;

#line 290
        if(_S11)
        {

#line 290
            _S12 = (rel_0.z) >= int(-7);

#line 290
        }
        else
        {

#line 290
            _S12 = false;

#line 290
        }

#line 290
        bool _S13;

#line 290
        if(_S12)
        {

#line 290
            _S13 = (rel_0.z) <= int(6);

#line 290
        }
        else
        {

#line 290
            _S13 = false;

#line 290
        }

#line 290
        if(_S13)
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


#line 183 "shaders/aerion/rc_probe_trace.slang"
bool projectCurScreen_0(float3 pWorld_0, float w_0, float h_1, float aspect_0, float tanHalf_0, float2 thread* px_2, float thread* linZ_0, KernelContext_0 thread* kernelContext_1)
{
    bool isOrtho_0 = (kernelContext_1->params_0[58U] & 1U) != 0U;
    thread float3 pc_0;

#line 186
    uint r_0 = 0U;
    for(;;)
    {

#line 187
        if(r_0 < 3U)
        {
        }
        else
        {

#line 187
            break;
        }
        uint o_1 = 33U + 4U * r_0;

#line 189
        uint _S14 = r_0;

#line 189
        float _S15 = pf_0(o_1, kernelContext_1);
        float _S16 = _S15 * pWorld_0.x;

#line 190
        float _S17 = pf_0(o_1 + 1U, kernelContext_1);

#line 190
        float _S18 = _S16 + _S17 * pWorld_0.y;

#line 190
        float _S19 = pf_0(o_1 + 2U, kernelContext_1);

#line 190
        float _S20 = _S18 + _S19 * pWorld_0.z;

#line 190
        float _S21 = pf_0(o_1 + 3U, kernelContext_1);

#line 190
        pc_0[_S14] = _S20 + _S21;

#line 187
        r_0 = r_0 + 1U;

#line 187
    }

#line 192
    float _S22 = - pc_0.z;

#line 192
    *linZ_0 = _S22;
    if(_S22 <= 9.9999997473787516e-05f)
    {
        *px_2 = float2(-1.0f) ;
        return false;
    }

#line 196
    float u_0;

    if(isOrtho_0)
    {

#line 198
        u_0 = pc_0.x;

#line 198
    }
    else
    {

#line 198
        u_0 = pc_0.x / *linZ_0;

#line 198
    }

#line 198
    float v_0;
    if(isOrtho_0)
    {

#line 199
        v_0 = pc_0.y;

#line 199
    }
    else
    {

#line 199
        v_0 = pc_0.y / *linZ_0;

#line 199
    }
    float _S23 = u_0 / (aspect_0 * tanHalf_0);

#line 200
    float _S24 = pf_0(17U, kernelContext_1);

#line 200
    float ndcX_0 = _S23 - _S24;
    float _S25 = v_0 / tanHalf_0;

#line 201
    float _S26 = pf_0(18U, kernelContext_1);
    float _S27 = 0.5f * (ndcX_0 + 1.0f) * w_0;

#line 202
    *px_2 = float2(_S27, 0.5f * (1.0f - (_S25 - _S26)) * h_1);

#line 202
    bool _S28;
    if(_S27 >= 0.0f)
    {

#line 203
        _S28 = ((*px_2).x) < w_0;

#line 203
    }
    else
    {

#line 203
        _S28 = false;

#line 203
    }

#line 203
    if(_S28)
    {

#line 203
        _S28 = ((*px_2).y) >= 0.0f;

#line 203
    }
    else
    {

#line 203
        _S28 = false;

#line 203
    }

#line 203
    if(_S28)
    {

#line 203
        _S28 = ((*px_2).y) < h_1;

#line 203
    }
    else
    {

#line 203
        _S28 = false;

#line 203
    }

#line 203
    return _S28;
}


#line 364
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_1, float h_2, float aspect_1, float tanHalf_1, float baseCell_0, float jitter_0, float3 thread* outRad_0, float thread* outHitT_0, KernelContext_0 thread* kernelContext_2)
{

#line 376
    *outRad_0 = float3(0.0f) ;
    *outHitT_0 = 0.0f;

    float _S29 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

    int _S30 = int(w_1);
    int _S31 = int(h_2);

#line 382
    float tPrev_0 = 0.0f;

#line 382
    uint s_0 = 0U;

#line 382
    float t_1 = _S29;
    for(;;)
    {

#line 383
        if(s_0 < 8U)
        {
        }
        else
        {

#line 383
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 387
        bool _S32 = projectCurScreen_0(origin_0 + dir_0 * float3(t_1) , w_1, h_2, aspect_1, tanHalf_1, &sp_0, &rayZ_0, kernelContext_2);
        if(!_S32)
        {

#line 389
            return false;
        }

#line 390
        int2 ip_0 = int2(int(sp_0.x), int(sp_0.y));
        int3 _S33 = int3(ip_0, int(0));
        if((((kernelContext_2->curIds_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_2->curGuide_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S34 = max(t_1 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 397
            bool _S35;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 398
                _S35 = dz_0 < _S34;

#line 398
            }
            else
            {

#line 398
                _S35 = false;

#line 398
            }

#line 398
            bool _S36;

#line 398
            if(_S35)
            {

#line 398
                _S36 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 398
            }
            else
            {

#line 398
                _S36 = false;

#line 398
            }

#line 398
            if(_S36)
            {

#line 398
                float lo_0 = tPrev_0;

#line 398
                float hi_0 = t_1;

#line 398
                int2 bestIp_0 = ip_0;

#line 398
                uint r_1 = 0U;

#line 403
                for(;;)
                {

#line 403
                    if(r_1 < 2U)
                    {
                    }
                    else
                    {

#line 403
                        break;
                    }
                    float mid_0 = 0.5f * (lo_0 + hi_0);
                    thread float2 msp_0;
                    thread float mZ_0;

#line 407
                    bool _S37 = projectCurScreen_0(origin_0 + dir_0 * float3(mid_0) , w_1, h_2, aspect_1, tanHalf_1, &msp_0, &mZ_0, kernelContext_2);
                    if(_S37)
                    {
                        int2 mip_0 = int2(int(msp_0.x), int(msp_0.y));
                        int3 _S38 = int3(mip_0, int(0));
                        if((((kernelContext_2->curIds_0).read(vec<uint,2>(((_S38)).xy), uint(((_S38)).z)).xy).x) != 0U)
                        {

                            if((mZ_0 - ((kernelContext_2->curGuide_0).read(vec<uint,2>(((_S38)).xy), uint(((_S38)).z))).w) > 0.004999999888241291f)
                            {

#line 415
                                hi_0 = mid_0;

#line 415
                                bestIp_0 = mip_0;



                                r_1 = r_1 + 1U;

#line 403
                                continue;
                            }

#line 412
                        }

#line 408
                    }

#line 408
                    lo_0 = mid_0;

#line 403
                    r_1 = r_1 + 1U;

#line 403
                }

#line 425
                int _S39 = bestIp_0.y;

#line 425
                int _S40 = bestIp_0.x;

#line 425
                uint hitPx_0 = uint(_S39) * uint(_S30) + uint(_S40);

#line 425
                float2 mv_0;

                if(kernelContext_2->params_0[3U] != 0U)
                {

#line 427
                    uint _S41 = 2U * hitPx_0;

#line 427
                    mv_0 = float2(kernelContext_2->curMotion_0[_S41], kernelContext_2->curMotion_0[_S41 + 1U]);

#line 427
                }
                else
                {

#line 427
                    mv_0 = float2(0.0f) ;

#line 427
                }

#line 433
                int3 _S42 = int3(bestIp_0, int(0));
                int3 _S43 = int3(int2(clamp(int(round(float(_S40) + mv_0.x)), int(0), _S30 - int(1)), clamp(int(round(float(_S39) + mv_0.y)), int(0), _S31 - int(1))), int(0));

#line 433
                *outRad_0 = ((kernelContext_2->prevDirect_0).read(vec<uint,2>(((_S42)).xy), uint(((_S42)).z))).xyz + ((kernelContext_2->prevIndirect_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z))).xyz;

                *outHitT_0 = hi_0;
                return true;
            }

#line 392
        }

#line 440
        float t_2 = t_1 * 1.5499999523162842f;

#line 383
        uint _S44 = s_0 + 1U;

#line 383
        tPrev_0 = t_1;

#line 383
        t_1 = t_2;

#line 383
        s_0 = _S44;

#line 383
    }

#line 442
    return false;
}


#line 303
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_3)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_3->instances_0[inst_0 + 2U] * 44U;
    float op_0 = kernelContext_3->materials_0[mi_0 + 22U];
    uint texOp_0 = uint(kernelContext_3->materials_0[mi_0 + 23U]);
    if(texOp_0 == 0U)
    {

#line 310
        return op_0;
    }

#line 311
    uint vo_0 = kernelContext_3->instances_0[inst_0];
    uint tri_0 = kernelContext_3->instances_0[inst_0 + 1U] + 3U * prim_0;



    uint _S45 = 8U * (kernelContext_3->indices_0[tri_0] + vo_0);
    uint _S46 = 8U * (kernelContext_3->indices_0[tri_0 + 1U] + vo_0);
    uint _S47 = 8U * (kernelContext_3->indices_0[tri_0 + 2U] + vo_0);
    float _S48 = bary_0.x;

#line 319
    float _S49 = bary_0.y;

#line 319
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


#line 57 "shaders/aerion/rc_probe_trace.slang"
float hash01_0(uint seed_0)
{

#line 57
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 145
float3 envRadiance_0(float3 dir_1, KernelContext_0 thread* kernelContext_4)
{
    uint ew_0 = kernelContext_4->params_0[7U];
    uint eh_0 = kernelContext_4->params_0[8U];

#line 148
    bool _S50;
    if(ew_0 == 0U)
    {

#line 149
        _S50 = true;

#line 149
    }
    else
    {

#line 149
        _S50 = eh_0 == 0U;

#line 149
    }

#line 149
    if(_S50)
    {

#line 150
        return float3(0.0f) ;
    }

    float fx_0 = fract(atan2(dir_1.z, dir_1.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S51 = eh_0 - 1U;

#line 154
    float fy_0 = clamp(acos(clamp(dir_1.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S51));
    int x0_0 = int(floor(fx_0));
    int y0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(x0_0);
    float ty_0 = fy_0 - float(y0_0);
    int _S52 = int(ew_0);

#line 159
    int _S53 = x0_0 % _S52;

#line 159
    int _S54 = (_S53 + _S52) % _S52;

#line 159
    uint ix0_0 = uint(_S54);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S55 = iy0_0 * ew_0;

#line 163
    uint o00_0 = (_S55 + ix0_0) * 3U;
    uint o10_0 = (_S55 + ix1_0) * 3U;
    uint _S56 = min(iy0_0 + 1U, _S51) * ew_0;

#line 165
    uint o01_0 = (_S56 + ix0_0) * 3U;
    uint o11_0 = (_S56 + ix1_0) * 3U;

#line 171
    float3 _S57 = float3(tx_0) ;

#line 171
    return mix(mix(float3(kernelContext_4->envPixels_0[o00_0], kernelContext_4->envPixels_0[o00_0 + 1U], kernelContext_4->envPixels_0[o00_0 + 2U]), float3(kernelContext_4->envPixels_0[o10_0], kernelContext_4->envPixels_0[o10_0 + 1U], kernelContext_4->envPixels_0[o10_0 + 2U]), _S57), mix(float3(kernelContext_4->envPixels_0[o01_0], kernelContext_4->envPixels_0[o01_0 + 1U], kernelContext_4->envPixels_0[o01_0 + 2U]), float3(kernelContext_4->envPixels_0[o11_0], kernelContext_4->envPixels_0[o11_0 + 1U], kernelContext_4->envPixels_0[o11_0 + 2U]), _S57), float3(ty_0) );
}


#line 59
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 62
InstXform_0 loadInstXform_0(uint o_2, KernelContext_0 thread* kernelContext_5)
{
    thread InstXform_0 x_0;
    (&x_0)->r0_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 1U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 2U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 3U]))));
    (&x_0)->r1_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2 + 4U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 5U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 6U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 7U]))));
    (&x_0)->r2_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2 + 8U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 9U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 10U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 11U]))));
    return x_0;
}


#line 54
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_6)
{

#line 54
    uint _S58 = 3U * v_2;

#line 54
    return float3(kernelContext_6->positions_0[_S58], kernelContext_6->positions_0[_S58 + 1U], kernelContext_6->positions_0[_S58 + 2U]);
}


#line 71
float3 xformPoint_0(const InstXform_0 thread* x_1, float3 v_3)
{
    return float3(dot(x_1->r0_0.xyz, v_3) + x_1->r0_0.w, dot(x_1->r1_0.xyz, v_3) + x_1->r1_0.w, dot(x_1->r2_0.xyz, v_3) + x_1->r2_0.w);
}


#line 55
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_7)
{

#line 55
    uint _S59 = 3U * v_4;

#line 55
    return float3(kernelContext_7->vnormals_0[_S59], kernelContext_7->vnormals_0[_S59 + 1U], kernelContext_7->vnormals_0[_S59 + 2U]);
}



struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 76
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_2)
{
    float3 r0_1 = x_2->r0_0.xyz;
    float3 r1_1 = x_2->r1_0.xyz;
    float3 r2_1 = x_2->r2_0.xyz;
    float3 c0_1 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_1);

#line 84
    float invDet_0;
    if((abs(det_0)) > 9.99999968265522539e-21f)
    {

#line 85
        invDet_0 = 1.0f / det_0;

#line 85
    }
    else
    {

#line 85
        invDet_0 = 1.0f;

#line 85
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


#line 225 "shaders/aerion/rc_probe_trace.slang"
float hashCellSize_0(float3 pos_0, float3 camOrg_0, float baseCell_1)
{



    return max(baseCell_1 * exp2(float(uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f)))), 0.0010000000474974513f);
}


#line 98
void basis_0(float3 n_4, float3 thread* t_3, float3 thread* b_0)
{
    float _S64 = n_4.z;

#line 100
    float s_2;

#line 100
    if(_S64 >= 0.0f)
    {

#line 100
        s_2 = 1.0f;

#line 100
    }
    else
    {

#line 100
        s_2 = -1.0f;

#line 100
    }
    float a_0 = -1.0f / (s_2 + _S64);
    float _S65 = n_4.x;

#line 102
    float _S66 = n_4.y;

#line 102
    float k_0 = _S65 * _S66 * a_0;
    *t_3 = float3(1.0f + s_2 * _S65 * _S65 * a_0, s_2 * k_0, - s_2 * _S65);
    *b_0 = float3(k_0, s_2 + _S66 * _S66 * a_0, - _S66);
    return;
}


#line 206
uint hashCell_0(float3 pos_1, float3 n_5, float3 camOrg_1, float baseCell_2, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_1) / max(baseCell_2 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S67 = int3(floor(pos_1 / float3(max(baseCell_2 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S68 = an_0.x;

#line 214
    float _S69 = an_0.y;

#line 214
    bool _S70;

#line 214
    if(_S68 >= _S69)
    {

#line 214
        _S70 = _S68 >= (an_0.z);

#line 214
    }
    else
    {

#line 214
        _S70 = false;

#line 214
    }

#line 214
    uint nq_0;

#line 214
    if(_S70)
    {

#line 214
        if((n_5.x) >= 0.0f)
        {

#line 214
            nq_0 = 0U;

#line 214
        }
        else
        {

#line 214
            nq_0 = 1U;

#line 214
        }

#line 214
    }
    else
    {

#line 215
        if(_S69 >= (an_0.z))
        {

#line 215
            if((n_5.y) >= 0.0f)
            {

#line 215
                nq_0 = 2U;

#line 215
            }
            else
            {

#line 215
                nq_0 = 3U;

#line 215
            }

#line 215
        }
        else
        {

#line 216
            if((n_5.z) >= 0.0f)
            {

#line 216
                nq_0 = 4U;

#line 216
            }
            else
            {

#line 216
                nq_0 = 5U;

#line 216
            }

#line 215
        }

#line 214
    }


    uint _S71 = (as_type<uint>((_S67.x)));

#line 217
    uint _S72 = (as_type<uint>((_S67.y)));

#line 217
    uint _S73 = (as_type<uint>((_S67.z)));

#line 217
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


#line 233 "shaders/aerion/rc_probe_trace.slang"
bool hashQueryDirectional_0(float3 pos_2, float3 n_6, float3 viewDir_0, float3 camOrg_2, float baseCell_3, float2 jitter2_0, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_8)
{
    float cell_0 = hashCellSize_0(pos_2, camOrg_2, baseCell_3);
    thread float3 t_4;

#line 236
    thread float3 b_1;
    basis_0(n_6, &t_4, &b_1);

    thread uint sig_1;
    uint _S75 = hashCell_0(pos_2 + (t_4 * float3((jitter2_0.x - 0.5f))  + b_1 * float3((jitter2_0.y - 0.5f)) ) * float3((cell_0 * 0.75f)) , n_6, camOrg_2, baseCell_3, &sig_1);

#line 240
    uint probe_0 = 0U;
    for(;;)
    {

#line 241
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 241
            break;
        }
        uint idx_1 = (_S75 + probe_0) & 262143U;
        uint device* _S76 = kernelContext_8->hashKeys_0+idx_1;

#line 244
        uint k_1 = *_S76;
        if((*_S76) == sig_1)
        {
            uint _S77 = 4U * idx_1;

#line 247
            uint _S78 = _S77 + 3U;
            if(kernelContext_8->hashRadiance_0[_S78] > 0.05000000074505806f)
            {
                uint _S79 = _S77 + 1U;

#line 250
                uint _S80 = _S77 + 2U;

                *outRad_1 = rcEvalSharcDirectional_0(float3(kernelContext_8->hashRadiance_0[_S77], kernelContext_8->hashRadiance_0[_S79], kernelContext_8->hashRadiance_0[_S80]), float4(kernelContext_8->sharcDir_0[_S77], kernelContext_8->sharcDir_0[_S79], kernelContext_8->sharcDir_0[_S80], kernelContext_8->sharcDir_0[_S78]), viewDir_0);
                return true;
            }
            *outRad_1 = float3(0.0f) ;
            return false;
        }
        if(k_1 == 0U)
        {

#line 259
            break;
        }

#line 241
        probe_0 = probe_0 + 1U;

#line 241
    }

#line 261
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 56
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_9)
{

#line 56
    return kernelContext_9->lights_0[kernelContext_9->params_0[5U] * 20U + 5888U + 2U * inst_1];
}


#line 107
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_10)
{

    float _S81 = d_1.x;

#line 110
    float _S82 = d_1.y;

#line 110
    float _S83 = d_1.z;


    float theta_0 = acos(clamp(- ((as_type<float>((kernelContext_10->lights_0[po_0 + 6U]))) * _S81 + (as_type<float>((kernelContext_10->lights_0[po_0 + 7U]))) * _S82 + (as_type<float>((kernelContext_10->lights_0[po_0 + 8U]))) * _S83), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((kernelContext_10->lights_0[po_0 + 3U]))) * _S81 + (as_type<float>((kernelContext_10->lights_0[po_0 + 4U]))) * _S82 + (as_type<float>((kernelContext_10->lights_0[po_0 + 5U]))) * _S83, (as_type<float>((kernelContext_10->lights_0[po_0]))) * _S81 + (as_type<float>((kernelContext_10->lights_0[po_0 + 1U]))) * _S82 + (as_type<float>((kernelContext_10->lights_0[po_0 + 2U]))) * _S83) * 57.2957763671875f;

#line 114
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 115
        phi_1 = phi_0 + 360.0f;

#line 115
    }
    else
    {

#line 115
        phi_1 = phi_0;

#line 115
    }

    uint _S84 = min(uint(theta_0), 179U);
    uint _S85 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S84);

    uint t_5 = po_0 + 9U;
    uint _S86 = t_5 + _S85 * 181U + _S84;
    uint _S87 = t_5 + (_S85 + 1U) * 181U + _S84;
    return mix(mix((as_type<float>((kernelContext_10->lights_0[_S86]))), (as_type<float>((kernelContext_10->lights_0[_S86 + 1U]))), ft_0), mix((as_type<float>((kernelContext_10->lights_0[_S87]))), (as_type<float>((kernelContext_10->lights_0[_S87 + 1U]))), ft_0), phi_1 - float(_S85));
}


#line 53
float lum_0(float3 c_1)
{

#line 53
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 325 "shaders/aerion/rc_probe_trace.slang"
float shadowTransmittance_0(float3 org_0, float3 dir_2, float maxT_0, KernelContext_0 thread* kernelContext_11)
{

#line 325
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

#line 337
        if(_S89 == 1U)
        {

#line 337
            tMin_0 = 0.0f;

#line 337
        }
        else
        {

#line 337
            tMin_0 = 1.0f;

#line 337
        }

#line 337
        return tMin_0;
    }

#line 337
    tMin_0 = 9.9999997473787516e-05f;

#line 337
    uint step_0 = 0U;

#line 337
    float trans_0 = 1.0f;



    for(;;)
    {

#line 341
        if(step_0 < 6U)
        {
        }
        else
        {

#line 341
            break;
        }

#line 341
        bool _S90;

        if(tMin_0 >= maxT_0)
        {

#line 343
            _S90 = true;

#line 343
        }
        else
        {

#line 343
            _S90 = trans_0 < 0.019999999552965164f;

#line 343
        }

#line 343
        if(_S90)
        {

#line 344
            break;
        }

#line 345
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = org_0;
        (&ray_1)->Direction_0 = dir_2;
        (&ray_1)->TMin_0 = tMin_0;
        (&ray_1)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_11->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S91 = ((&q_1)->next());
        uint _S92 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 353
        if(_S92 != 1U)
        {

#line 354
            break;
        }

#line 355
        uint _S93 = ((&q_1)->get_committed_instance_id());

#line 355
        uint _S94 = ((&q_1)->get_committed_primitive_id());

#line 355
        float2 _S95 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 355
        float _S96 = opacityAt_0(_S93, _S94, _S95, kernelContext_11);
        if(_S96 >= 0.99000000953674316f)
        {

#line 357
            return 0.0f;
        }

#line 358
        float trans_1 = trans_0 * (1.0f - _S96);
        float _S97 = ((&q_1)->get_committed_distance());

#line 359
        float _S98 = _S97 + 0.0010000000474974513f;

#line 341
        uint _S99 = step_0 + 1U;

#line 341
        tMin_0 = _S98;

#line 341
        step_0 = _S99;

#line 341
        trans_0 = trans_1;

#line 341
    }

#line 361
    return trans_0;
}


#line 174
uint sampleAlias_0(uint count_0, float u_1, KernelContext_0 thread* kernelContext_12)
{
    float s_3 = u_1 * float(count_0);
    uint _S100 = min(uint(s_3), count_0 - 1U);

    uint base_0 = 2U * _S100;

#line 179
    uint _S101;
    if((s_3 - float(_S100)) < (kernelContext_12->emitCdf_0)[base_0])
    {

#line 180
        _S101 = _S100;

#line 180
    }
    else
    {

#line 180
        _S101 = (as_type<uint>((kernelContext_12->emitCdf_0[base_0 + 1U])));

#line 180
    }

#line 180
    return _S101;
}


#line 127
float emitterSpreadCos_0(float packed_1)
{

    return packed_1 - float((uint(floor(max(packed_1, 0.0f) * 0.5f)) & 7U) * 2U);
}

float areaSpreadFactor_0(float cosl_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 9.9999997473787516e-06f)
    {

#line 137
        return 1.0f;
    }

#line 138
    if(cosl_0 <= cosHalf_0)
    {

#line 139
        return 0.0f;
    }

#line 140
    float t_6 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_6 * t_6 * (3.0f - 2.0f * t_6) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 445
float3 shadeSecondaryHit_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 456
    float3 directIrrOverPi_0 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 457
    uint _S102 = recvMask_0(instIdx_1, kernelContext_13);


    uint lightCount_0 = kernelContext_13->params_0[5U];

#line 460
    uint rSeed_0;

#line 460
    uint ei_0;

#line 460
    uint lo_1;

#line 460
    float3 directIrrOverPi_1;

#line 460
    float3 selContrib_0;

#line 460
    float3 wi_0;

#line 460
    float3 directIrrOverPi_2;

#line 460
    float selPdf_0;

#line 460
    bool _S103;

#line 460
    bool _S104;
    if(lightCount_0 > 8U)
    {


        uint _S105 = min(lightCount_0, 8U);


        float3 _S106 = float3(0.0f, 1.0f, 0.0f);

#line 468
        rSeed_0 = seed_1 ^ 1367130551U;

#line 468
        selPdf_0 = 0.0f;

#line 468
        directIrrOverPi_1 = _S106;

#line 468
        float selDist_0 = 0.0f;

#line 468
        selContrib_0 = directIrrOverPi_0;

#line 468
        ei_0 = 0U;

#line 468
        float wSum_0 = 0.0f;


        for(;;)
        {

#line 471
            if(ei_0 < _S105)
            {
            }
            else
            {

#line 471
                break;
            }
            uint rSeed_1 = rcPcg_0(rSeed_0 + ei_0 * 7919U);
            uint li_0 = rSeed_1 % lightCount_0;
            uint o_3 = li_0 * 20U;
            uint kind_0 = kernelContext_13->lights_0[o_3];
            if(kind_0 == 3U)
            {

#line 477
                _S103 = true;

#line 477
            }
            else
            {

#line 477
                _S103 = (kernelContext_13->lights_0[o_3 + 14U] & _S102) == 0U;

#line 477
            }

#line 477
            float3 selWi_0;

#line 477
            float3 selContrib_1;

#line 477
            float selPHat_0;

#line 477
            float selDist_1;

#line 477
            if(_S103)
            {

#line 477
                rSeed_0 = rSeed_1;

#line 477
                selPHat_0 = selPdf_0;

#line 477
                selWi_0 = directIrrOverPi_1;

#line 477
                selDist_1 = selDist_0;

#line 477
                selContrib_1 = selContrib_0;

#line 471
                uint _S107 = ei_0 + 1U;

#line 471
                selPdf_0 = selPHat_0;

#line 471
                directIrrOverPi_1 = selWi_0;

#line 471
                selDist_0 = selDist_1;

#line 471
                selContrib_0 = selContrib_1;

#line 471
                ei_0 = _S107;

#line 471
                continue;
            }

#line 479
            float3 col_1 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_3 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 7U]))));

#line 480
            float dist_0;



            if(kind_0 == 1U)
            {

#line 484
                wi_0 = - normalize(vec_0);

#line 484
                dist_0 = 1.00000001504746622e+30f;

#line 484
                directIrrOverPi_2 = col_1;

#line 484
            }
            else
            {

#line 492
                float3 toL_0 = vec_0 - hitP_0;
                float _S108 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
                float dist_1 = sqrt(_S108);
                float3 wi_1 = toL_0 / float3(dist_1) ;
                float3 liRad_0 = col_1 / float3(_S108) ;
                uint _S109 = o_3 + 15U;

#line 497
                if(kernelContext_13->lights_0[_S109] != 0U)
                {

#line 497
                    float _S110 = iesFactor_0(kernelContext_13->lights_0[_S109] - 1U, - wi_1, kernelContext_13);

#line 497
                    wi_0 = liRad_0 * float3(_S110) ;

#line 497
                }
                else
                {

#line 497
                    wi_0 = liRad_0;

#line 497
                }

                if(kind_0 == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_3 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_3 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_3 + 12U]))));

#line 502
                    directIrrOverPi_2 = wi_0 * float3((att_0 * att_0)) ;

#line 499
                }
                else
                {

#line 499
                    directIrrOverPi_2 = wi_0;

#line 499
                }

#line 499
                wi_0 = wi_1;

#line 499
                dist_0 = dist_1;

#line 484
            }

#line 506
            float c_2 = dot(hitN_0, wi_0);

#line 506
            float wSum_1;
            if(c_2 > 0.0f)
            {
                float3 contrib_0 = directIrrOverPi_2 * float3((c_2 / 3.1415927410125732f)) ;
                float pHat_0 = lum_0(contrib_0);
                float wCand_0 = pHat_0 * float(lightCount_0);
                float wSum_2 = wSum_0 + wCand_0;
                uint rSeed_2 = rcPcg_0(rSeed_1);
                float uSel_0 = float(rSeed_2 >> 8U) * 5.9604644775390625e-08f;
                if(wCand_0 > 0.0f)
                {

#line 515
                    _S104 = (uSel_0 * wSum_2) < wCand_0;

#line 515
                }
                else
                {

#line 515
                    _S104 = false;

#line 515
                }

#line 515
                if(_S104)
                {

#line 515
                    selPHat_0 = pHat_0;

#line 515
                    selWi_0 = wi_0;

#line 515
                    selDist_1 = dist_0;

#line 515
                    selContrib_1 = contrib_0;

#line 515
                }
                else
                {

#line 515
                    selPHat_0 = selPdf_0;

#line 515
                    selWi_0 = directIrrOverPi_1;

#line 515
                    selDist_1 = selDist_0;

#line 515
                    selContrib_1 = selContrib_0;

#line 515
                }

#line 515
                lo_1 = rSeed_2;

#line 515
                wSum_1 = wSum_2;

#line 507
            }
            else
            {

#line 507
                lo_1 = rSeed_1;

#line 507
                selPHat_0 = selPdf_0;

#line 507
                selWi_0 = directIrrOverPi_1;

#line 507
                selDist_1 = selDist_0;

#line 507
                selContrib_1 = selContrib_0;

#line 507
                wSum_1 = wSum_0;

#line 507
            }

#line 507
            rSeed_0 = lo_1;

#line 507
            wSum_0 = wSum_1;

#line 471
            uint _S107 = ei_0 + 1U;

#line 471
            selPdf_0 = selPHat_0;

#line 471
            directIrrOverPi_1 = selWi_0;

#line 471
            selDist_0 = selDist_1;

#line 471
            selContrib_0 = selContrib_1;

#line 471
            ei_0 = _S107;

#line 471
        }

#line 524
        if(selPdf_0 > 1.00000001168609742e-07f)
        {

#line 524
            _S103 = wSum_0 > 0.0f;

#line 524
        }
        else
        {

#line 524
            _S103 = false;

#line 524
        }

#line 524
        if(_S103)
        {

#line 524
            float _S111 = shadowTransmittance_0(shOrg_0, directIrrOverPi_1, selDist_0 * 0.99900001287460327f, kernelContext_13);


            if(_S111 > 0.0f)
            {

#line 527
                directIrrOverPi_2 = selContrib_0 * float3((_S111 * wSum_0 / (float(_S105) * selPdf_0))) ;

#line 527
            }
            else
            {

#line 527
                directIrrOverPi_2 = directIrrOverPi_0;

#line 527
            }

#line 524
        }
        else
        {

#line 524
            directIrrOverPi_2 = directIrrOverPi_0;

#line 524
        }

#line 461
    }
    else
    {

#line 461
        rSeed_0 = 0U;

#line 461
        directIrrOverPi_1 = directIrrOverPi_0;

#line 532
        for(;;)
        {

#line 532
            if(rSeed_0 < lightCount_0)
            {
            }
            else
            {

#line 532
                break;
            }
            uint o_4 = rSeed_0 * 20U;
            uint kind_1 = kernelContext_13->lights_0[o_4];
            if(kind_1 == 3U)
            {

#line 536
                directIrrOverPi_2 = directIrrOverPi_1;
                rSeed_0 = rSeed_0 + 1U;

#line 537
                directIrrOverPi_1 = directIrrOverPi_2;

#line 532
                continue;
            }

#line 538
            if((kernelContext_13->lights_0[o_4 + 14U] & _S102) == 0U)
            {

#line 538
                directIrrOverPi_2 = directIrrOverPi_1;
                rSeed_0 = rSeed_0 + 1U;

#line 539
                directIrrOverPi_1 = directIrrOverPi_2;

#line 532
                continue;
            }

#line 540
            float3 col_2 = float3((as_type<float>((kernelContext_13->lights_0[o_4 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_4 + 4U])))) ;
            float3 vec_1 = float3((as_type<float>((kernelContext_13->lights_0[o_4 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 7U]))));



            if(kind_1 == 1U)
            {

#line 545
                selContrib_0 = - normalize(vec_1);

#line 545
                selPdf_0 = 1.00000001504746622e+30f;

#line 545
                wi_0 = col_2;

#line 545
            }
            else
            {

#line 553
                float3 toL_1 = vec_1 - hitP_0;
                float _S112 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                float dist_2 = sqrt(_S112);
                float3 wi_2 = toL_1 / float3(dist_2) ;
                float3 liRad_1 = col_2 / float3(_S112) ;
                uint _S113 = o_4 + 15U;

#line 558
                if(kernelContext_13->lights_0[_S113] != 0U)
                {

#line 558
                    float _S114 = iesFactor_0(kernelContext_13->lights_0[_S113] - 1U, - wi_2, kernelContext_13);

#line 558
                    selContrib_0 = liRad_1 * float3(_S114) ;

#line 558
                }
                else
                {

#line 558
                    selContrib_0 = liRad_1;

#line 558
                }

                if(kind_1 == 2U)
                {

                    float att_1 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_4 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_4 + 10U])))), - wi_2) * (as_type<float>((kernelContext_13->lights_0[o_4 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_4 + 12U]))));

#line 563
                    wi_0 = selContrib_0 * float3((att_1 * att_1)) ;

#line 560
                }
                else
                {

#line 560
                    wi_0 = selContrib_0;

#line 560
                }

#line 560
                selContrib_0 = wi_2;

#line 560
                selPdf_0 = dist_2;

#line 545
            }

#line 567
            float c_3 = dot(hitN_0, selContrib_0);
            if(c_3 > 0.0f)
            {

#line 568
                float _S115 = shadowTransmittance_0(shOrg_0, selContrib_0, selPdf_0 * 0.99900001287460327f, kernelContext_13);


                if(_S115 > 0.0f)
                {

#line 571
                    directIrrOverPi_2 = directIrrOverPi_1 + wi_0 * float3((c_3 * _S115 / 3.1415927410125732f)) ;

#line 571
                }
                else
                {

#line 571
                    directIrrOverPi_2 = directIrrOverPi_1;

#line 571
                }

#line 568
            }
            else
            {

#line 568
                directIrrOverPi_2 = directIrrOverPi_1;

#line 568
            }

#line 532
            rSeed_0 = rSeed_0 + 1U;

#line 532
            directIrrOverPi_1 = directIrrOverPi_2;

#line 532
        }

#line 532
        directIrrOverPi_2 = directIrrOverPi_1;

#line 461
    }

#line 576
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {


        bool _S116 = emitterCount_0 <= 4U;

#line 581
        if(_S116)
        {

#line 581
            rSeed_0 = emitterCount_0;

#line 581
        }
        else
        {

#line 581
            rSeed_0 = 1U;

#line 581
        }

#line 581
        ei_0 = 0U;
        for(;;)
        {

#line 582
            if(ei_0 < rSeed_0)
            {
            }
            else
            {

#line 582
                break;
            }
            if(_S116)
            {

#line 584
                lo_1 = ei_0;

#line 584
            }
            else
            {

#line 584
                uint _S117 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), kernelContext_13);

#line 584
                lo_1 = _S117;

#line 584
            }
            uint e_0 = lo_1 * 16U;
            float3 a_1 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
            float3 b_2 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
            if(_S116)
            {

#line 591
                selPdf_0 = 1.0f;

#line 591
            }
            else
            {

#line 591
                selPdf_0 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 591
            }

            float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
            float u2_0 = hash01_0(seed_1 + 37U + ei_0 * 53U);

            float3 toL_2 = a_1 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - hitP_0;
            float _S118 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
            float dist_3 = sqrt(_S118);
            float3 wi_3 = toL_2 / float3(dist_3) ;
            float cosi_0 = dot(hitN_0, wi_3);
            float cosl_1 = abs(dot(normalize(cross(b_2 - a_1, cTri_0 - a_1)), wi_3));
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_13->emitters_0[e_0 + 15U]);
            if(cosi_0 > 0.0f)
            {

#line 603
                _S103 = cosl_1 > 9.9999997473787516e-06f;

#line 603
            }
            else
            {

#line 603
                _S103 = false;

#line 603
            }

#line 603
            if(_S103)
            {

#line 603
                _S104 = sp_1 > 0.0f;

#line 603
            }
            else
            {

#line 603
                _S104 = false;

#line 603
            }

#line 603
            if(_S104)
            {

#line 603
                float _S119 = shadowTransmittance_0(shOrg_0, wi_3, dist_3 * 0.99900001287460327f, kernelContext_13);


                if(_S119 > 0.0f)
                {

#line 606
                    directIrrOverPi_1 = directIrrOverPi_2 + le_0 * float3((_S119 * area_0 * cosi_0 * cosl_1 * sp_1 / (3.1415927410125732f * _S118 * selPdf_0))) ;

#line 606
                }
                else
                {

#line 606
                    directIrrOverPi_1 = directIrrOverPi_2;

#line 606
                }

#line 606
                directIrrOverPi_2 = directIrrOverPi_1;

#line 603
            }

#line 582
            ei_0 = ei_0 + 1U;

#line 582
        }

#line 577
    }

#line 613
    return float3((1.0f - hitMetal_0))  * hitAlb_0 * (directIrrOverPi_2 + cachedIndirect_0);
}

float3 traceRtProbeRay_0(float3 org_1, float3 dir_3, float minT_0, float maxT_1, float3 camOrg_3, float baseCell_4, bool useHashCache_0, uint seed_2, float thread* outHitT_1, bool thread* outHit_0, KernelContext_0 thread* kernelContext_14)
{

#line 626
    bool hasEnv_0;

    if(kernelContext_14->params_0[7U] > 0U)
    {

#line 628
        hasEnv_0 = kernelContext_14->params_0[8U] > 0U;

#line 628
    }
    else
    {

#line 628
        hasEnv_0 = false;

#line 628
    }

#line 628
    float _S120 = pf_0(14U, kernelContext_14);

#line 628
    float _S121 = pf_0(15U, kernelContext_14);

#line 628
    float _S122 = pf_0(16U, kernelContext_14);
    float3 sky_0 = float3(_S120, _S121, _S122);

#line 634
    float2 _S123 = float2(0.0f) ;

#line 634
    bool hitFound_0;

#line 634
    float hitMetal_1;

#line 634
    float hitT_0;

#line 634
    uint instIdx_2;

#line 634
    uint prim_1;

#line 634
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
        bool _S124 = ((&q_2)->next());
        uint _S125 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 647
        bool _S126 = _S125 == 1U;

#line 647
        if(_S126)
        {

            uint _S127 = ((&q_2)->get_committed_instance_id());
            uint _S128 = ((&q_2)->get_committed_primitive_id());
            float2 _S129 = ((&q_2)->get_committed_triangle_barycentric_coord());
            float _S130 = ((&q_2)->get_committed_distance());

#line 653
            hitT_0 = _S130;

#line 653
            instIdx_2 = _S127;

#line 653
            prim_1 = _S128;

#line 653
            bary_1 = _S129;

#line 647
        }
        else
        {

#line 647
            hitT_0 = 0.0f;

#line 647
            instIdx_2 = 0U;

#line 647
            prim_1 = 0U;

#line 647
            bary_1 = _S123;

#line 647
        }

#line 647
        hitFound_0 = _S126;

#line 637
    }
    else
    {

#line 637
        hitMetal_1 = minT_0;

#line 637
        uint step_1 = 0U;

#line 659
        for(;;)
        {

#line 659
            if(step_1 < 6U)
            {
            }
            else
            {

#line 659
                hitFound_0 = false;

#line 659
                hitT_0 = 0.0f;

#line 659
                instIdx_2 = 0U;

#line 659
                prim_1 = 0U;

#line 659
                bary_1 = _S123;

#line 659
                break;
            }
            thread RayDesc_0 ray_3;
            (&ray_3)->Origin_0 = org_1;
            (&ray_3)->Direction_0 = dir_3;
            (&ray_3)->TMin_0 = hitMetal_1;
            (&ray_3)->TMax_0 = maxT_1;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
            (&q_3)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_14->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
            bool _S131 = ((&q_3)->next());
            uint _S132 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 669
            if(_S132 != 1U)
            {

#line 669
                hitFound_0 = false;

#line 669
                hitT_0 = 0.0f;

#line 669
                instIdx_2 = 0U;

#line 669
                prim_1 = 0U;

#line 669
                bary_1 = _S123;
                break;
            }

#line 671
            uint cInst_0 = ((&q_3)->get_committed_instance_id());
            uint cPrim_0 = ((&q_3)->get_committed_primitive_id());
            float2 cBary_0 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 673
            float _S133 = opacityAt_0(cInst_0, cPrim_0, cBary_0, kernelContext_14);

            if(_S133 >= 0.99000000953674316f)
            {

#line 675
                hitFound_0 = true;

#line 675
            }
            else
            {

#line 675
                if(_S133 > 0.05000000074505806f)
                {

#line 675
                    hitFound_0 = (hash01_0(seed_2 + 101U + step_1 * 31U)) < _S133;

#line 675
                }
                else
                {

#line 675
                    hitFound_0 = false;

#line 675
                }

#line 675
            }

#line 675
            if(hitFound_0)
            {

#line 681
                float _S134 = ((&q_3)->get_committed_distance());

#line 681
                hitFound_0 = true;

#line 681
                hitT_0 = _S134;

#line 681
                instIdx_2 = cInst_0;

#line 681
                prim_1 = cPrim_0;

#line 681
                bary_1 = cBary_0;
                break;
            }
            float _S135 = ((&q_3)->get_committed_distance());

#line 684
            float _S136 = _S135 + 0.0010000000474974513f;

#line 659
            uint _S137 = step_1 + 1U;

#line 659
            hitMetal_1 = _S136;

#line 659
            step_1 = _S137;

#line 659
        }

#line 637
    }

#line 688
    *outHit_0 = hitFound_0;

#line 688
    float3 nOut_1;
    if(!hitFound_0)
    {
        *outHitT_1 = 1.0e+05f;
        if(hasEnv_0)
        {

#line 692
            float3 _S138 = envRadiance_0(dir_3, kernelContext_14);

#line 692
            nOut_1 = _S138;

#line 692
        }
        else
        {

#line 692
            nOut_1 = sky_0;

#line 692
        }

#line 692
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

#line 702
    InstXform_0 _S139 = loadInstXform_0(inst_2 + 4U, kernelContext_14);

#line 702
    float3 _S140 = vertexPos_0(i0_0, kernelContext_14);

#line 702
    thread InstXform_0 _S141 = _S139;

#line 702
    float3 _S142 = xformPoint_0(&_S141, _S140);

#line 702
    float3 _S143 = vertexPos_0(i1_0, kernelContext_14);

#line 702
    thread InstXform_0 _S144 = _S139;

#line 702
    float3 _S145 = xformPoint_0(&_S144, _S143);

#line 702
    float3 _S146 = vertexPos_0(i2_0, kernelContext_14);

#line 702
    thread InstXform_0 _S147 = _S139;

#line 702
    float3 _S148 = xformPoint_0(&_S147, _S146);

#line 707
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 709
    float3 _S149 = float3(b0_0) ;

#line 709
    float3 _S150 = float3(b1_1) ;

#line 709
    float3 _S151 = float3(b2_1) ;
    float3 hitP_1 = _S149 * _S142 + _S150 * _S145 + _S151 * _S148;

    float3 ng_1 = normalize(cross(_S145 - _S142, _S148 - _S142));
    bool outside_0 = (dot(ng_1, dir_3)) <= 0.0f;
    if(outside_0)
    {

#line 714
        nOut_1 = ng_1;

#line 714
    }
    else
    {

#line 714
        nOut_1 = - ng_1;

#line 714
    }

#line 714
    float3 _S152 = vertexNormal_0(i0_0, kernelContext_14);

#line 714
    float3 _S153 = vertexNormal_0(i1_0, kernelContext_14);

#line 714
    float3 _S154 = vertexNormal_0(i2_0, kernelContext_14);

#line 719
    float3 nsObj_0 = _S149 * _S152 + _S150 * _S153 + _S151 * _S154;

#line 719
    float3 hitN_1;

#line 719
    float3 hitP_2;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 720
        thread InstXform_0 _S155 = _S139;

#line 720
        NormalXform_0 _S156 = makeNormalXform_0(&_S155);

#line 720
        thread NormalXform_0 _S157 = _S156;

#line 720
        float3 _S158 = xformNormal_0(&_S157, _S152);

#line 720
        thread NormalXform_0 _S159 = _S156;

#line 720
        float3 _S160 = xformNormal_0(&_S159, _S153);

#line 720
        thread NormalXform_0 _S161 = _S156;

#line 720
        float3 _S162 = xformNormal_0(&_S161, _S154);

#line 726
        float3 ns_0 = normalize(_S149 * _S158 + _S150 * _S160 + _S151 * _S162);
        if((dot(ns_0, ng_1)) < 0.0f)
        {

#line 727
            hitN_1 = - ns_0;

#line 727
        }
        else
        {

#line 727
            hitN_1 = ns_0;

#line 727
        }

        if(outside_0)
        {
        }
        else
        {

#line 729
            hitN_1 = - hitN_1;

#line 729
        }
        if(outside_0)
        {

#line 730
            hitP_2 = shadingPointOffset_0(hitP_1, _S142, _S145, _S148, _S158, _S160, _S162, b1_1, b2_1, nOut_1);

#line 730
        }
        else
        {

#line 730
            hitP_2 = hitP_1;

#line 730
        }

#line 720
    }
    else
    {

#line 720
        hitP_2 = hitP_1;

#line 720
        hitN_1 = nOut_1;

#line 720
    }

#line 734
    float3 hitAlb_1 = float3(kernelContext_14->materials_0[mi_1], kernelContext_14->materials_0[mi_1 + 1U], kernelContext_14->materials_0[mi_1 + 2U]);
    float3 hitEm_1 = float3(kernelContext_14->materials_0[mi_1 + 3U], kernelContext_14->materials_0[mi_1 + 4U], kernelContext_14->materials_0[mi_1 + 5U]);
    float hitMetal_2 = kernelContext_14->materials_0[mi_1 + 6U];
    uint texBase_0 = uint(kernelContext_14->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_14->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_14->materials_0[mi_1 + 12U]);
    uint matFlags_0 = (as_type<uint>((kernelContext_14->materials_0[mi_1 + 35U])));

#line 740
    float3 hitAlb_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S163 = 8U * i0_0;
        uint _S164 = 8U * i1_0;
        uint _S165 = 8U * i2_0;

#line 745
        hitAlb_2 = hitAlb_1 * (_S149 * float3(kernelContext_14->uvs_0[_S163 + 4U], kernelContext_14->uvs_0[_S163 + 5U], kernelContext_14->uvs_0[_S163 + 6U]) + _S150 * float3(kernelContext_14->uvs_0[_S164 + 4U], kernelContext_14->uvs_0[_S164 + 5U], kernelContext_14->uvs_0[_S164 + 6U]) + _S151 * float3(kernelContext_14->uvs_0[_S165 + 4U], kernelContext_14->uvs_0[_S165 + 5U], kernelContext_14->uvs_0[_S165 + 6U]));

#line 741
    }
    else
    {

#line 741
        hitAlb_2 = hitAlb_1;

#line 741
    }

#line 748
    bool _S166 = texBase_0 > 0U;

#line 748
    if(_S166)
    {

#line 748
        hasEnv_0 = true;

#line 748
    }
    else
    {

#line 748
        hasEnv_0 = texMR_0 > 0U;

#line 748
    }

#line 748
    if(hasEnv_0)
    {

#line 748
        hasEnv_0 = true;

#line 748
    }
    else
    {

#line 748
        hasEnv_0 = texEm_0 > 0U;

#line 748
    }

#line 748
    float3 hitEm_2;

#line 748
    if(hasEnv_0)
    {
        uint _S167 = 8U * i0_0;
        uint _S168 = 8U * i1_0;
        uint _S169 = 8U * i2_0;

#line 752
        float2 _S170 = float2(b0_0) ;

#line 752
        float2 _S171 = float2(b1_1) ;

#line 752
        float2 _S172 = float2(b2_1) ;
        float2 uv_2 = _S170 * float2(kernelContext_14->uvs_0[_S167], kernelContext_14->uvs_0[_S167 + 1U]) + _S171 * float2(kernelContext_14->uvs_0[_S168], kernelContext_14->uvs_0[_S168 + 1U]) + _S172 * float2(kernelContext_14->uvs_0[_S169], kernelContext_14->uvs_0[_S169 + 1U]);
        if(_S166)
        {

#line 754
            float2 baseUv_0;


            if((matFlags_0 & 2U) != 0U)
            {

#line 757
                baseUv_0 = _S170 * float2(kernelContext_14->uvs_0[_S167 + 2U], kernelContext_14->uvs_0[_S167 + 3U]) + _S171 * float2(kernelContext_14->uvs_0[_S168 + 2U], kernelContext_14->uvs_0[_S168 + 3U]) + _S172 * float2(kernelContext_14->uvs_0[_S169 + 2U], kernelContext_14->uvs_0[_S169 + 3U]);

#line 757
            }
            else
            {

#line 757
                baseUv_0 = uv_2;

#line 757
            }

#line 757
            hitAlb_2 = hitAlb_2 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (baseUv_0), level((2.0f)))).xyz;

#line 754
        }

#line 768
        if(texMR_0 > 0U)
        {

#line 768
            hitMetal_1 = hitMetal_2 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).z;

#line 768
        }
        else
        {

#line 768
            hitMetal_1 = hitMetal_2;

#line 768
        }

#line 774
        if(texEm_0 > 0U)
        {

#line 774
            hitEm_2 = hitEm_1 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 774
        }
        else
        {

#line 774
            hitEm_2 = hitEm_1;

#line 774
        }

#line 748
    }
    else
    {

#line 748
        hitEm_2 = hitEm_1;

#line 748
        hitMetal_1 = hitMetal_2;

#line 748
    }

#line 782
    thread float3 cachedInd_0 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 783
        bool _S173 = hashQueryDirectional_0(hitP_2, hitN_1, - dir_3, camOrg_3, baseCell_4, float2(hash01_0(seed_2 + 41U), hash01_0(seed_2 + 59U)), &cachedInd_0, kernelContext_14);

#line 783
    }

#line 783
    float3 _S174 = shadeSecondaryHit_0(instIdx_2, hitP_2, nOut_1, hitN_1, hitAlb_2, hitEm_2, hitMetal_1, cachedInd_0, seed_2, kernelContext_14);

#line 789
    return _S174;
}


#line 43 "shaders/include/rc_common.slang"
float2 rcOctEncode_0(float3 n_7)
{
    float _S175 = n_7.z;
    float2 p_2 = n_7.xy / float2(max(abs(n_7.x) + abs(n_7.y) + abs(_S175), 1.00000001168609742e-07f)) ;

#line 46
    float2 p_3;
    if(_S175 < 0.0f)
    {
        float2 _S176 = float2(1.0f)  - abs(p_2.yx);

#line 49
        float _S177;

#line 49
        if((p_2.x) >= 0.0f)
        {

#line 49
            _S177 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S177 = -1.0f;

#line 49
        }

#line 49
        float _S178;

#line 49
        if((p_2.y) >= 0.0f)
        {

#line 49
            _S178 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S178 = -1.0f;

#line 49
        }

#line 49
        p_3 = _S176 * float2(_S177, _S178);

#line 47
    }
    else
    {

#line 47
        p_3 = p_2;

#line 47
    }

#line 47
    float2 _S179 = float2(0.5f) ;



    return p_3 * _S179 + _S179;
}


#line 253
uint rcWrcClipIndex_0(uint cascade_1, int3 worldCell_0)
{
    uint3 _S180 = uint3(worldCell_0 & int3(int(15), int(15), int(15)));
    return cascade_1 * 4096U + ((_S180.z * 16U + _S180.y) * 16U + _S180.x);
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
    float3 _S181 = float3(0.0f) ;

#line 309
    *outRad_2 = _S181;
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
    int2 _S182 = int2(int(7), int(7));

#line 322
    int2 o0_0 = clamp(int2(floor(octPos_0)), int2(int(0), int(0)), _S182);
    int2 _S183 = min(o0_0 + int2(int(1), int(1)), _S182);
    float2 _S184 = saturate(octPos_0 - float2(o0_0));

#line 324
    uint c_4 = startC_0;


    for(;;)
    {

#line 327
        if(c_4 < 4U)
        {
        }
        else
        {

#line 327
            break;
        }

        float3 gridF_0 = worldPos_2 / float3(rcWrcCellSize_0(baseSpacing_2, c_4))  - float3(0.5f) ;
        int3 _S185 = int3(floor(gridF_0));
        float3 _S186 = saturate(gridF_0 - float3(_S185));

#line 332
        uint corner_0 = 0U;

#line 332
        float3 radSum_0 = _S181;

#line 332
        float hitSum_0 = 0.0f;

#line 332
        float wSum_3 = 0.0f;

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
            int _S187 = int(corner_0 & 1U);

#line 341
            int _S188 = int((corner_0 >> 1U) & 1U);

#line 341
            int _S189 = int((corner_0 >> 2U) & 1U);
            int3 wc_0 = _S185 + int3(_S187, _S188, _S189);

            uint slot_0 = wrcClipmap_1[rcWrcClipIndex_0(c_4, wc_0)];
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
            bool _S190;
            if(any(int3((as_type<int>((wrcProbeMeta_1[mo_0]))), (as_type<int>((wrcProbeMeta_1[mo_0 + 1U]))), (as_type<int>((wrcProbeMeta_1[mo_0 + 2U])))) != wc_0))
            {

#line 351
                _S190 = true;

#line 351
            }
            else
            {

#line 351
                _S190 = (rcWrcMetaCascade_0(packed_5)) != c_4;

#line 351
            }

#line 351
            bool _S191;

#line 351
            if(_S190)
            {

#line 351
                _S191 = true;

#line 351
            }
            else
            {

#line 351
                _S191 = (rcWrcMetaSampleCount_0(packed_5)) == 0U;

#line 351
            }

#line 351
            if(_S191)
            {

#line 352
                corner_0 = corner_0 + 1U;

#line 339
                continue;
            }

#line 339
            float wx_0;

#line 354
            if(_S187 != int(0))
            {

#line 354
                wx_0 = _S186.x;

#line 354
            }
            else
            {

#line 354
                wx_0 = 1.0f - _S186.x;

#line 354
            }

#line 354
            float wy_0;
            if(_S188 != int(0))
            {

#line 355
                wy_0 = _S186.y;

#line 355
            }
            else
            {

#line 355
                wy_0 = 1.0f - _S186.y;

#line 355
            }

#line 355
            float wz_0;
            if(_S189 != int(0))
            {

#line 356
                wz_0 = _S186.z;

#line 356
            }
            else
            {

#line 356
                wz_0 = 1.0f - _S186.z;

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
            int2 _S192 = int2(rcWrcAtlasOrigin_0(slot_0));

#line 362
            int3 _S193 = int3(_S192 + o0_0, int(0));
            int3 _S194 = int3(_S192 + int2(_S183.x, o0_0.y), int(0));
            int3 _S195 = int3(_S192 + int2(o0_0.x, _S183.y), int(0));
            int3 _S196 = int3(_S192 + _S183, int(0));
            float4 _S197 = float4(_S184.x) ;

#line 366
            float4 s_4 = mix(mix(((wrcProbeAtlas_1).read(vec<uint,2>(((_S193)).xy), uint(((_S193)).z))), ((wrcProbeAtlas_1).read(vec<uint,2>(((_S194)).xy), uint(((_S194)).z))), _S197), mix(((wrcProbeAtlas_1).read(vec<uint,2>(((_S195)).xy), uint(((_S195)).z))), ((wrcProbeAtlas_1).read(vec<uint,2>(((_S196)).xy), uint(((_S196)).z))), _S197), float4(_S184.y) );


            float hitSum_1 = hitSum_0 + s_4.w * w_2;
            float wSum_4 = wSum_3 + w_2;

#line 370
            radSum_0 = radSum_0 + s_4.xyz * float3(w_2) ;

#line 370
            hitSum_0 = hitSum_1;

#line 370
            wSum_3 = wSum_4;

#line 339
            corner_0 = corner_0 + 1U;

#line 339
        }

#line 373
        if(wSum_3 > 0.05000000074505806f)
        {
            *outRad_2 = radSum_0 / float3(wSum_3) ;
            *outHitT_2 = hitSum_0 / wSum_3;
            return true;
        }

#line 327
        c_4 = c_4 + 1U;

#line 327
    }

#line 380
    return false;
}


#line 792 "shaders/aerion/rc_probe_trace.slang"
float3 clampFirefly_0(float3 c_5, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 795
        return c_5;
    }

#line 796
    float l_1 = lum_0(c_5);

#line 796
    float3 _S198;
    if(l_1 > maxRad_0)
    {

#line 797
        _S198 = c_5 * float3((maxRad_0 / l_1)) ;

#line 797
    }
    else
    {

#line 797
        _S198 = c_5;

#line 797
    }

#line 797
    return _S198;
}


#line 66 "shaders/include/rc_common.slang"
float rcOctCellSolidAngle_0(float2 uv_3)
{
    float2 f_2 = uv_3 * float2(2.0f)  - float2(1.0f) ;
    float _S199 = f_2.x;

#line 69
    float _S200 = f_2.y;

#line 69
    float _S201 = 1.0f - abs(_S199) - abs(_S200);

#line 69
    thread float3 p_4 = float3(_S199, _S200, _S201);
    float t_7 = saturate(- _S201);
    float2 _S202 = float2(_S199, _S200);

#line 71
    float _S203;

#line 71
    if(_S199 >= 0.0f)
    {

#line 71
        _S203 = - t_7;

#line 71
    }
    else
    {

#line 71
        _S203 = t_7;

#line 71
    }

#line 71
    float _S204;

#line 71
    if((p_4.y) >= 0.0f)
    {

#line 71
        _S204 = - t_7;

#line 71
    }
    else
    {

#line 71
        _S204 = t_7;

#line 71
    }

#line 71
    p_4.xy = _S202 + float2(_S203, _S204);
    float r2_2 = dot(p_4, p_4);
    return 0.0625f / max(r2_2 * sqrt(r2_2), 9.9999997473787516e-06f);
}


#line 265 "shaders/aerion/rc_probe_trace.slang"
void hashDepositDirectional_0(float3 pos_3, float3 n_8, float3 camOrg_4, float baseCell_5, float3 rad_0, float3 dirL1_1, bool hasDir_0, KernelContext_0 thread* kernelContext_15)
{

    float3 _S205 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_2;
    uint _S206 = hashCell_0(pos_3, n_8, camOrg_4, baseCell_5, &sig_2);

#line 270
    uint probe_1 = 0U;
    for(;;)
    {

#line 271
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 271
            break;
        }
        uint idx_2 = (_S206 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_15->hashKeys_0+idx_2)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 275
        bool _S207;
        if(prev_0 == 0U)
        {

#line 276
            _S207 = true;

#line 276
        }
        else
        {

#line 276
            _S207 = prev_0 == sig_2;

#line 276
        }

#line 276
        if(_S207)
        {

            uint _S208 = 4U * idx_2;

#line 279
            uint _S209 = _S208 + 3U;

#line 279
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+_S209)), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S210 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+_S208)), uint(_S205.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S211 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S208 + 1U))), uint(_S205.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S212 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S208 + 2U))), uint(_S205.z * 1024.0f + 0.5f), memory_order_relaxed);

#line 280
            }

#line 286
            if(hasDir_0)
            {

                uint prevDCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+_S209)), 1U, memory_order_relaxed);
                if(prevDCnt_0 < 16384U)
                {
                    float3 d_2 = clamp(dirL1_1, float3(-1.0f) , float3(1.0f) );
                    uint _S213 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+_S208)), uint(int(32768) + int(round(d_2.x * 512.0f))), memory_order_relaxed);
                    uint _S214 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+(_S208 + 1U))), uint(int(32768) + int(round(d_2.y * 512.0f))), memory_order_relaxed);
                    uint _S215 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->sharcDirAccum_0+(_S208 + 2U))), uint(int(32768) + int(round(d_2.z * 512.0f))), memory_order_relaxed);

#line 290
                }

#line 286
            }

#line 298
            return;
        }

#line 271
        probe_1 = probe_1 + 1U;

#line 271
    }

#line 301
    return;
}


#line 813
[[kernel]] void rc_probe_trace(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(13)]], uint device* rcProbeHeaders_1 [[buffer(14)]], texture2d<float, access::read_write> rcProbeRadianceOut_1 [[texture(6)]], uint device* params_1 [[buffer(12)]], texture2d<float, access::sample> rcProbePdf_1 [[texture(5)]], uint device* wrcParams_2 [[buffer(15)]], texture2d<uint, access::sample> curIds_1 [[texture(2)]], texture2d<float, access::sample> curGuide_1 [[texture(1)]], float device* curMotion_1 [[buffer(18)]], texture2d<float, access::sample> prevDirect_1 [[texture(3)]], texture2d<float, access::sample> prevIndirect_1 [[texture(4)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(19)]], float device* hashRadiance_1 [[buffer(21)]], float device* sharcDir_1 [[buffer(23)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* wrcClipmap_2 [[buffer(16)]], uint device* wrcProbeMeta_2 [[buffer(17)]], texture2d<float, access::sample> wrcProbeAtlas_2 [[texture(0)]], uint device* hashAccum_1 [[buffer(20)]], uint device* sharcDirAccum_1 [[buffer(22)]])
{

#line 813
    uint idleRank_0;

#line 813
    thread KernelContext_0 kernelContext_16;

#line 813
    (&kernelContext_16)->rcParams_0 = rcParams_1;

#line 813
    (&kernelContext_16)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 813
    (&kernelContext_16)->rcProbeRadianceOut_0 = rcProbeRadianceOut_1;

#line 813
    (&kernelContext_16)->params_0 = params_1;

#line 813
    (&kernelContext_16)->rcProbePdf_0 = rcProbePdf_1;

#line 813
    (&kernelContext_16)->wrcParams_0 = wrcParams_2;

#line 813
    (&kernelContext_16)->curIds_0 = curIds_1;

#line 813
    (&kernelContext_16)->curGuide_0 = curGuide_1;

#line 813
    (&kernelContext_16)->curMotion_0 = curMotion_1;

#line 813
    (&kernelContext_16)->prevDirect_0 = prevDirect_1;

#line 813
    (&kernelContext_16)->prevIndirect_0 = prevIndirect_1;

#line 813
    (&kernelContext_16)->scene_0 = scene_1;

#line 813
    (&kernelContext_16)->instances_0 = instances_1;

#line 813
    (&kernelContext_16)->materials_0 = materials_1;

#line 813
    (&kernelContext_16)->indices_0 = indices_1;

#line 813
    (&kernelContext_16)->uvs_0 = uvs_1;

#line 813
    (&kernelContext_16)->texHeap_0 = texHeap_1;

#line 813
    (&kernelContext_16)->envPixels_0 = envPixels_1;

#line 813
    (&kernelContext_16)->positions_0 = positions_1;

#line 813
    (&kernelContext_16)->vnormals_0 = vnormals_1;

#line 813
    (&kernelContext_16)->hashKeys_0 = hashKeys_1;

#line 813
    (&kernelContext_16)->hashRadiance_0 = hashRadiance_1;

#line 813
    (&kernelContext_16)->sharcDir_0 = sharcDir_1;

#line 813
    (&kernelContext_16)->lights_0 = lights_1;

#line 813
    (&kernelContext_16)->emitCdf_0 = emitCdf_1;

#line 813
    (&kernelContext_16)->emitters_0 = emitters_1;

#line 813
    (&kernelContext_16)->wrcClipmap_0 = wrcClipmap_2;

#line 813
    (&kernelContext_16)->wrcProbeMeta_0 = wrcProbeMeta_2;

#line 813
    (&kernelContext_16)->wrcProbeAtlas_0 = wrcProbeAtlas_2;

#line 813
    (&kernelContext_16)->hashAccum_0 = hashAccum_1;

#line 813
    (&kernelContext_16)->sharcDirAccum_0 = sharcDirAccum_1;

#line 813
    threadgroup array<float, int(64)> gsCellImp_1;

#line 813
    (&kernelContext_16)->gsCellImp_0 = &gsCellImp_1;

#line 813
    threadgroup array<uint, int(64)> gsCellActive_1;

#line 813
    (&kernelContext_16)->gsCellActive_0 = &gsCellActive_1;

#line 813
    threadgroup array<uint, int(64)> gsHelperTarget_1;

#line 813
    (&kernelContext_16)->gsHelperTarget_0 = &gsHelperTarget_1;

#line 813
    threadgroup array<uint, int(64)> gsHelperSubIdx_1;

#line 813
    (&kernelContext_16)->gsHelperSubIdx_0 = &gsHelperSubIdx_1;

#line 813
    threadgroup array<float3, int(64)> gsRayRad_1;

#line 813
    (&kernelContext_16)->gsRayRad_0 = &gsRayRad_1;

#line 813
    threadgroup array<float, int(64)> gsRayHit_1;

#line 813
    (&kernelContext_16)->gsRayHit_0 = &gsRayHit_1;

#line 813
    threadgroup array<float3, int(64)> gsIrrSum_1;

#line 813
    (&kernelContext_16)->gsIrrSum_0 = &gsIrrSum_1;

#line 813
    threadgroup array<float, int(64)> gsIrrW_1;

#line 813
    (&kernelContext_16)->gsIrrW_0 = &gsIrrW_1;

#line 813
    threadgroup array<float3, int(64)> gsDirSum_1;

#line 813
    (&kernelContext_16)->gsDirSum_0 = &gsDirSum_1;

#line 813
    threadgroup array<float, int(64)> gsLumW_1;

#line 813
    (&kernelContext_16)->gsLumW_0 = &gsLumW_1;

    uint probeIdx_1 = gid_0.x;

    if(probeIdx_1 >= rcParams_1[6U])
    {

#line 818
        return;
    }
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;
    uint atlasCols_1 = (&kernelContext_16)->rcParams_0[5U];
    uint2 _S216 = rcProbeAtlasOrigin_0(probeIdx_1, atlasCols_1);

#line 822
    uint2 _S217 = ltid_0.xy;

#line 822
    uint2 dstCoord_0 = _S216 + _S217;

    RcProbeHeader_0 h_3 = rcLoadProbeHeader_0((&kernelContext_16)->rcProbeHeaders_0, probeIdx_1);
    if(((h_3.flags_0) & 1U) == 0U)
    {
        (&kernelContext_16)->rcProbeRadianceOut_0.write(float4(0.0f) ,dstCoord_0);
        return;
    }

    uint lowW_0 = (&kernelContext_16)->params_0[0U];
    uint lowH_0 = (&kernelContext_16)->params_0[1U];

#line 832
    float _S218 = pf_0(2U, &kernelContext_16);

#line 832
    float _S219 = pf_0(59U, &kernelContext_16);


    float _S220 = float(lowW_0);

#line 835
    float _S221 = float(lowH_0);

#line 835
    float aspect_2 = _S220 / _S221 * max(_S219, 9.9999997473787516e-05f);
    uint frameIdx_0 = (&kernelContext_16)->params_0[4U];
    uint giFlags_0 = (&kernelContext_16)->params_0[52U];

#line 837
    bool useSS_0;
    if((giFlags_0 & 1U) != 0U)
    {

#line 838
        useSS_0 = (&kernelContext_16)->params_0[55U] != 0U;

#line 838
    }
    else
    {

#line 838
        useSS_0 = false;

#line 838
    }
    bool useCache_0 = (giFlags_0 & 4U) != 0U;

#line 839
    float _S222 = pf_0(53U, &kernelContext_16);
    float _S223 = max(_S222, 0.05000000074505806f);

#line 840
    float _S224 = pf_0(54U, &kernelContext_16);

#line 840
    float _S225 = pf_0(24U, &kernelContext_16);

#line 840
    float _S226 = pf_0(28U, &kernelContext_16);

#line 840
    float _S227 = pf_0(32U, &kernelContext_16);

    float3 camOrg_5 = float3(_S225, _S226, _S227);

#line 842
    float2 _S228 = float2(0.5f) ;

#line 842
    float2 _S229 = float2(0.125f) ;

    float2 cellCenterUv_0 = (float2(_S217) + _S228) * _S229;
    float3 centerDir_0 = rcOctDecode_0(cellCenterUv_0);
    float centerNd_0 = dot(centerDir_0, h_3.normal_0);

    bool useIs_0 = ((&kernelContext_16)->rcParams_0[8U] & 4U) != 0U;
    bool isActive_0 = centerNd_0 > -0.05000000074505806f;

#line 849
    bool useWrc_0;
    if(useIs_0)
    {

#line 850
        useWrc_0 = isActive_0;

#line 850
    }
    else
    {

#line 850
        useWrc_0 = false;

#line 850
    }

#line 850
    float cellImp_0;

#line 850
    if(useWrc_0)
    {

#line 850
        int3 _S230 = int3(uint3(dstCoord_0, 0U));

#line 850
        cellImp_0 = (((&kernelContext_16)->rcProbePdf_0).read(vec<uint,2>(((_S230)).xy), uint(((_S230)).z)).x);

#line 850
    }
    else
    {

#line 850
        cellImp_0 = 0.0f;

#line 850
    }
    (*(&kernelContext_16)->gsCellImp_0)[tid_0] = max(cellImp_0 - 1.6000000238418579f, 0.0f);

#line 851
    array<uint, int(64)> threadgroup* _S231 = (&kernelContext_16)->gsCellActive_0;

#line 851
    uint s_5;
    if(isActive_0)
    {

#line 852
        s_5 = 1U;

#line 852
    }
    else
    {

#line 852
        s_5 = 0U;

#line 852
    }

#line 852
    (*_S231)[tid_0] = s_5;

#line 852
    array<uint, int(64)> threadgroup* _S232 = (&kernelContext_16)->gsHelperTarget_0;
    if(isActive_0)
    {

#line 853
        s_5 = tid_0;

#line 853
    }
    else
    {

#line 853
        s_5 = 64U;

#line 853
    }

#line 853
    (*_S232)[tid_0] = s_5;

#line 853
    array<uint, int(64)> threadgroup* _S233 = (&kernelContext_16)->gsHelperSubIdx_0;
    (*_S233)[tid_0] = 0U;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 861
    if(useIs_0)
    {

#line 861
        useWrc_0 = !isActive_0;

#line 861
    }
    else
    {

#line 861
        useWrc_0 = false;

#line 861
    }

#line 861
    float hitT_1;

#line 861
    float rCnt_0;

#line 861
    if(useWrc_0)
    {

#line 861
        s_5 = 0U;

#line 861
        hitT_1 = 0.0f;

#line 861
        uint idleRank_1 = 0U;

#line 861
        uint idleTotal_0 = 0U;

#line 866
        for(;;)
        {

#line 866
            if(s_5 < 64U)
            {
            }
            else
            {

#line 866
                break;
            }
            float excessSum_0 = hitT_1 + (*(&kernelContext_16)->gsCellImp_0)[s_5];
            if(((*(&kernelContext_16)->gsCellActive_0)[s_5]) == 0U)
            {
                if(s_5 < tid_0)
                {

#line 871
                    idleRank_0 = idleRank_1 + 1U;

#line 871
                }
                else
                {

#line 871
                    idleRank_0 = idleRank_1;

#line 871
                }

                uint _S234 = idleTotal_0 + 1U;

#line 873
                idleRank_1 = idleRank_0;

#line 873
                idleTotal_0 = _S234;

#line 869
            }

#line 866
            s_5 = s_5 + 1U;

#line 866
            hitT_1 = excessSum_0;

#line 866
        }

#line 876
        if(hitT_1 > 0.25f)
        {

#line 876
            useWrc_0 = idleTotal_0 > 0U;

#line 876
        }
        else
        {

#line 876
            useWrc_0 = false;

#line 876
        }

#line 876
        if(useWrc_0)
        {

            float _S235 = (float(idleRank_1) + 0.5f) / float(idleTotal_0) * hitT_1;

#line 879
            s_5 = 0U;

#line 879
            rCnt_0 = 0.0f;


            for(;;)
            {

#line 882
                if(s_5 < 64U)
                {
                }
                else
                {

#line 882
                    idleRank_0 = 64U;

#line 882
                    break;
                }
                float w_3 = (*(&kernelContext_16)->gsCellImp_0)[s_5];
                if(((*(&kernelContext_16)->gsCellImp_0)[s_5]) > 0.0f)
                {
                    float acc_0 = rCnt_0 + w_3;
                    if(acc_0 >= _S235)
                    {

#line 888
                        idleRank_0 = s_5;


                        break;
                    }

#line 891
                    rCnt_0 = acc_0;

#line 885
                }

#line 882
                s_5 = s_5 + 1U;

#line 882
            }

#line 895
            if(idleRank_0 < 64U)
            {
                (*_S232)[tid_0] = idleRank_0;
                (*_S233)[tid_0] = 1U + (idleRank_1 & 7U);

#line 895
            }

#line 876
        }

#line 861
    }

#line 902
    threadgroup_barrier(mem_flags::mem_threadgroup);

    uint targetCell_0 = (*_S232)[tid_0];
    uint subIdx_0 = (*_S233)[tid_0];
    float3 _S236 = float3(0.0f) ;

#line 906
    thread float3 tracedRad_0 = _S236;
    thread float tracedHitT_0 = 0.0f;

#line 907
    float3 rad_1;

    if(targetCell_0 < 64U)
    {
        uint2 tCellXy_0 = uint2(targetCell_0 & 7U, targetCell_0 >> 3U);
        uint2 _S237 = rcProbeAtlasOrigin_0(probeIdx_1, atlasCols_1);

#line 912
        float2 bn_0 = rcBlueNoise2_0(_S237 + tCellXy_0, frameIdx_0 + subIdx_0 * 17U, subIdx_0);

#line 912
        float2 subOff_0;

        if(subIdx_0 == 0U)
        {

#line 914
            subOff_0 = mix(float2(0.15000000596046448f) , float2(0.85000002384185791f) , bn_0);

#line 914
        }
        else
        {

#line 921
            uint q_4 = (subIdx_0 - 1U) & 3U;

#line 921
            subOff_0 = float2(float(q_4 & 1U), float(q_4 >> 1U)) * _S228 + mix(float2(0.079999998211860657f) , float2(0.41999998688697815f) , bn_0);

#line 914
        }

#line 927
        float3 sDir_0 = rcOctDecode_0((float2(tCellXy_0) + subOff_0) * _S229);
        float sNd_0 = dot(sDir_0, h_3.normal_0);
        if(sNd_0 < 0.019999999552965164f)
        {
            float3 sDir_1 = normalize(sDir_0 + h_3.normal_0 * float3((0.019999999552965164f - sNd_0)) );

#line 931
            hitT_1 = dot(sDir_1, h_3.normal_0);

#line 931
            rad_1 = sDir_1;

#line 929
        }
        else
        {

#line 929
            hitT_1 = sNd_0;

#line 929
            rad_1 = sDir_0;

#line 929
        }

#line 935
        float3 rayOrg_0 = h_3.worldPos_0 + h_3.normal_0 * float3(max(_S223 * 0.019999999552965164f, 0.0024999999441206455f)) ;
        if(((&kernelContext_16)->rcParams_0[8U] & 2U) != 0U)
        {

#line 936
            useWrc_0 = (&kernelContext_16)->wrcParams_0[3U] == 0U;

#line 936
        }
        else
        {

#line 936
            useWrc_0 = false;

#line 936
        }

        if(useWrc_0)
        {
            float wrcBase_0 = (as_type<float>(((&kernelContext_16)->wrcParams_0[0U])));
            float _S238 = max((as_type<float>(((&kernelContext_16)->wrcParams_0[9U]))), 1.5f);
            uint wCascade_0 = rcWrcSelectCascade_0(h_3.worldPos_0, camOrg_5, wrcBase_0);
            if(wCascade_0 < 4U)
            {

#line 943
                rCnt_0 = max(rcWrcCellSize_0(wrcBase_0, wCascade_0) * _S238, 1.5f);

#line 943
            }
            else
            {

#line 943
                rCnt_0 = 1.00000001504746622e+30f;

#line 943
            }

#line 938
        }
        else
        {

#line 938
            rCnt_0 = 1.00000001504746622e+30f;

#line 938
        }

#line 947
        uint seed_3 = probeIdx_1 * 1973U + targetCell_0 * 97U + subIdx_0 * 4099U + frameIdx_0 * 9277U + 26699U;

        if(useSS_0)
        {

#line 949
            useSS_0 = hitT_1 > 0.11999999731779099f;

#line 949
        }
        else
        {

#line 949
            useSS_0 = false;

#line 949
        }

#line 949
        bool hitSS_0;

#line 949
        if(useSS_0)
        {

#line 949
            bool _S239 = screenSpaceTrace_0(rayOrg_0, rad_1, _S220, _S221, aspect_2, _S218, _S223, subOff_0.x, &tracedRad_0, &tracedHitT_0, &kernelContext_16);

#line 949
            hitSS_0 = _S239;

#line 949
        }
        else
        {

#line 949
            hitSS_0 = false;

#line 949
        }

#line 954
        if(!hitSS_0)
        {
            thread bool hitLocal_0 = false;

#line 956
            float3 _S240 = traceRtProbeRay_0(rayOrg_0, rad_1, 0.0010000000474974513f, rCnt_0, camOrg_5, _S223, useCache_0, seed_3, &tracedHitT_0, &hitLocal_0, &kernelContext_16);
            tracedRad_0 = _S240;
            if(!hitLocal_0)
            {

#line 958
                useSS_0 = useWrc_0;

#line 958
            }
            else
            {

#line 958
                useSS_0 = false;

#line 958
            }

#line 958
            if(useSS_0)
            {

#line 958
                useSS_0 = rCnt_0 < 1.00000002004087734e+20f;

#line 958
            }
            else
            {

#line 958
                useSS_0 = false;

#line 958
            }

#line 958
            if(useSS_0)
            {
                thread float3 wrcRad_0;
                thread float wrcHit_0;
                bool _S241 = rcSampleWorldRadianceCache_0(rayOrg_0 + rad_1 * float3(rCnt_0) , rad_1, (&kernelContext_16)->wrcParams_0, (&kernelContext_16)->wrcClipmap_0, (&kernelContext_16)->wrcProbeMeta_0, (&kernelContext_16)->wrcProbeAtlas_0, &wrcRad_0, &wrcHit_0);

#line 962
                if(_S241)
                {

#line 972
                    tracedRad_0 = wrcRad_0;
                    tracedHitT_0 = rCnt_0 + wrcHit_0;

#line 962
                }
                else
                {

#line 977
                    thread bool hitFar_0 = false;

#line 977
                    float3 _S242 = traceRtProbeRay_0(rayOrg_0, rad_1, rCnt_0, 1.00000001504746622e+30f, camOrg_5, _S223, useCache_0, seed_3 + 199U, &tracedHitT_0, &hitFar_0, &kernelContext_16);
                    tracedRad_0 = _S242;

#line 962
                }

#line 958
            }

#line 954
        }

#line 982
        tracedRad_0 = clampFirefly_0(max(tracedRad_0, _S236), _S224 * 2.0f);

#line 909
    }

#line 909
    array<float3, int(64)> threadgroup* _S243 = (&kernelContext_16)->gsRayRad_0;

#line 985
    (*_S243)[tid_0] = tracedRad_0;

#line 985
    array<float, int(64)> threadgroup* _S244 = (&kernelContext_16)->gsRayHit_0;
    (*_S244)[tid_0] = tracedHitT_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 994
    float _S245 = max(centerNd_0, 0.0f);
    if(isActive_0)
    {
        float3 _S246 = (*_S243)[tid_0];
        float _S247 = (*_S244)[tid_0];

        if(useIs_0)
        {

#line 1000
            s_5 = 0U;

#line 1000
            rad_1 = _S246;

#line 1000
            hitT_1 = _S247;

#line 1000
            rCnt_0 = 1.0f;

            for(;;)
            {

#line 1002
                if(s_5 < 64U)
                {
                }
                else
                {

#line 1002
                    break;
                }
                if(((*(&kernelContext_16)->gsCellActive_0)[s_5]) == 0U)
                {

#line 1004
                    useSS_0 = ((*(&kernelContext_16)->gsHelperTarget_0)[s_5]) == tid_0;

#line 1004
                }
                else
                {

#line 1004
                    useSS_0 = false;

#line 1004
                }

#line 1004
                if(useSS_0)
                {

                    float hSum_0 = hitT_1 + (*(&kernelContext_16)->gsRayHit_0)[s_5];
                    float rCnt_1 = rCnt_0 + 1.0f;

#line 1008
                    rad_1 = rad_1 + (*(&kernelContext_16)->gsRayRad_0)[s_5];

#line 1008
                    hitT_1 = hSum_0;

#line 1008
                    rCnt_0 = rCnt_1;

#line 1004
                }

#line 1002
                s_5 = s_5 + 1U;

#line 1002
            }

#line 1000
        }
        else
        {

#line 1000
            rad_1 = _S246;

#line 1000
            rCnt_0 = 1.0f;

#line 1000
            hitT_1 = _S247;

#line 1000
        }

#line 1013
        float _S248 = hitT_1 / rCnt_0;

#line 1013
        rad_1 = rad_1 / float3(rCnt_0) ;

#line 1013
        hitT_1 = _S248;

#line 995
    }
    else
    {

#line 995
        rad_1 = _S236;

#line 995
        hitT_1 = 0.0f;

#line 995
    }

#line 1016
    (&kernelContext_16)->rcProbeRadianceOut_0.write(float4(rad_1, hitT_1),dstCoord_0);



    float wCos_0 = max(_S245, 0.0f) * rcOctCellSolidAngle_0(cellCenterUv_0);
    float lRad_0 = lum_0(rad_1) * wCos_0;

#line 1021
    array<float3, int(64)> threadgroup* _S249 = (&kernelContext_16)->gsIrrSum_0;
    (*_S249)[tid_0] = rad_1 * float3(wCos_0) ;

#line 1022
    array<float, int(64)> threadgroup* _S250 = (&kernelContext_16)->gsIrrW_0;
    (*_S250)[tid_0] = wCos_0;

#line 1023
    array<float3, int(64)> threadgroup* _S251 = (&kernelContext_16)->gsDirSum_0;
    (*_S251)[tid_0] = centerDir_0 * float3(lRad_0) ;

#line 1024
    array<float, int(64)> threadgroup* _S252 = (&kernelContext_16)->gsLumW_0;
    (*_S252)[tid_0] = lRad_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 1026
    s_5 = 32U;

    for(;;)
    {

#line 1028
        if(s_5 > 0U)
        {
        }
        else
        {

#line 1028
            break;
        }
        if(tid_0 < s_5)
        {
            uint _S253 = tid_0 + s_5;

#line 1032
            (*_S249)[tid_0] = (*_S249)[tid_0] + (*(&kernelContext_16)->gsIrrSum_0)[_S253];
            (*_S250)[tid_0] = (*_S250)[tid_0] + (*(&kernelContext_16)->gsIrrW_0)[_S253];
            (*_S251)[tid_0] = (*_S251)[tid_0] + (*(&kernelContext_16)->gsDirSum_0)[_S253];
            (*_S252)[tid_0] = (*_S252)[tid_0] + (*(&kernelContext_16)->gsLumW_0)[_S253];

#line 1030
        }

#line 1037
        threadgroup_barrier(mem_flags::mem_threadgroup);

#line 1028
        s_5 = s_5 >> 1U;

#line 1028
    }

#line 1040
    if(tid_0 == 0U)
    {

#line 1040
        useSS_0 = useCache_0;

#line 1040
    }
    else
    {

#line 1040
        useSS_0 = false;

#line 1040
    }

#line 1040
    if(useSS_0)
    {

#line 1040
        useSS_0 = ((*(&kernelContext_16)->gsIrrW_0)[int(0)]) > 9.9999997473787516e-06f;

#line 1040
    }
    else
    {

#line 1040
        useSS_0 = false;

#line 1040
    }

#line 1040
    if(useSS_0)
    {
        float3 irrOverPi_0 = (*(&kernelContext_16)->gsIrrSum_0)[int(0)] / float3((*(&kernelContext_16)->gsIrrW_0)[int(0)]) ;

#line 1042
        array<float, int(64)> threadgroup* _S254 = (&kernelContext_16)->gsLumW_0;
        bool hasDir_1 = ((*_S254)[int(0)]) > 9.9999997473787516e-06f;

#line 1043
        float3 dirL1_2;
        if(hasDir_1)
        {

#line 1044
            dirL1_2 = (*(&kernelContext_16)->gsDirSum_0)[int(0)] / float3((*_S254)[int(0)]) ;

#line 1044
        }
        else
        {

#line 1044
            dirL1_2 = _S236;

#line 1044
        }

#line 1044
        hashDepositDirectional_0(h_3.worldPos_0, h_3.normal_0, camOrg_5, _S223, irrOverPi_0, dirL1_2, hasDir_1, &kernelContext_16);

#line 1040
    }

#line 1047
    return;
}

