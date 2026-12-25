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


#line 784 "shaders/aerion/rc_probe_trace.slang"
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
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashAccum_0;
    array<float3, int(64)> threadgroup* gsIrrSum_0;
    array<float, int(64)> threadgroup* gsIrrW_0;
};


#line 45
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 45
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


#line 176 "shaders/aerion/rc_probe_trace.slang"
bool projectCurScreen_0(float3 pWorld_0, float w_0, float h_1, float aspect_0, float tanHalf_0, float2 thread* px_2, float thread* linZ_0, KernelContext_0 thread* kernelContext_1)
{
    bool isOrtho_0 = (kernelContext_1->params_0[58U] & 1U) != 0U;
    thread float3 pc_0;

#line 179
    uint r_0 = 0U;
    for(;;)
    {

#line 180
        if(r_0 < 3U)
        {
        }
        else
        {

#line 180
            break;
        }
        uint o_1 = 33U + 4U * r_0;

#line 182
        uint _S8 = r_0;

#line 182
        float _S9 = pf_0(o_1, kernelContext_1);
        float _S10 = _S9 * pWorld_0.x;

#line 183
        float _S11 = pf_0(o_1 + 1U, kernelContext_1);

#line 183
        float _S12 = _S10 + _S11 * pWorld_0.y;

#line 183
        float _S13 = pf_0(o_1 + 2U, kernelContext_1);

#line 183
        float _S14 = _S12 + _S13 * pWorld_0.z;

#line 183
        float _S15 = pf_0(o_1 + 3U, kernelContext_1);

#line 183
        pc_0[_S8] = _S14 + _S15;

#line 180
        r_0 = r_0 + 1U;

#line 180
    }

#line 185
    float _S16 = - pc_0.z;

#line 185
    *linZ_0 = _S16;
    if(_S16 <= 9.9999997473787516e-05f)
    {
        *px_2 = float2(-1.0f) ;
        return false;
    }

#line 189
    float u_0;

    if(isOrtho_0)
    {

#line 191
        u_0 = pc_0.x;

#line 191
    }
    else
    {

#line 191
        u_0 = pc_0.x / *linZ_0;

#line 191
    }

#line 191
    float v_0;
    if(isOrtho_0)
    {

#line 192
        v_0 = pc_0.y;

#line 192
    }
    else
    {

#line 192
        v_0 = pc_0.y / *linZ_0;

#line 192
    }
    float _S17 = u_0 / (aspect_0 * tanHalf_0);

#line 193
    float _S18 = pf_0(17U, kernelContext_1);

#line 193
    float ndcX_0 = _S17 - _S18;
    float _S19 = v_0 / tanHalf_0;

#line 194
    float _S20 = pf_0(18U, kernelContext_1);
    float _S21 = 0.5f * (ndcX_0 + 1.0f) * w_0;

#line 195
    *px_2 = float2(_S21, 0.5f * (1.0f - (_S19 - _S20)) * h_1);

#line 195
    bool _S22;
    if(_S21 >= 0.0f)
    {

#line 196
        _S22 = ((*px_2).x) < w_0;

#line 196
    }
    else
    {

#line 196
        _S22 = false;

#line 196
    }

#line 196
    if(_S22)
    {

#line 196
        _S22 = ((*px_2).y) >= 0.0f;

#line 196
    }
    else
    {

#line 196
        _S22 = false;

#line 196
    }

#line 196
    if(_S22)
    {

#line 196
        _S22 = ((*px_2).y) < h_1;

#line 196
    }
    else
    {

#line 196
        _S22 = false;

#line 196
    }

#line 196
    return _S22;
}


#line 342
bool screenSpaceTrace_0(float3 origin_0, float3 dir_0, float w_1, float h_2, float aspect_1, float tanHalf_1, float baseCell_0, float jitter_0, float3 thread* outRad_0, float thread* outHitT_0, KernelContext_0 thread* kernelContext_2)
{

#line 354
    *outRad_0 = float3(0.0f) ;
    *outHitT_0 = 0.0f;

    float _S23 = max(baseCell_0 * 0.34999999403953552f, 0.019999999552965164f) * (0.5f + jitter_0);

    int _S24 = int(w_1);
    int _S25 = int(h_2);

#line 360
    float tPrev_0 = 0.0f;

#line 360
    uint s_0 = 0U;

#line 360
    float t_1 = _S23;
    for(;;)
    {

#line 361
        if(s_0 < 8U)
        {
        }
        else
        {

#line 361
            break;
        }

        thread float2 sp_0;
        thread float rayZ_0;

#line 365
        bool _S26 = projectCurScreen_0(origin_0 + dir_0 * float3(t_1) , w_1, h_2, aspect_1, tanHalf_1, &sp_0, &rayZ_0, kernelContext_2);
        if(!_S26)
        {

#line 367
            return false;
        }

#line 368
        int2 ip_0 = int2(int(sp_0.x), int(sp_0.y));
        int3 _S27 = int3(ip_0, int(0));
        if((((kernelContext_2->curIds_0).read(vec<uint,2>(((_S27)).xy), uint(((_S27)).z)).xy).x) != 0U)
        {
            float4 hG_0 = ((kernelContext_2->curGuide_0).read(vec<uint,2>(((_S27)).xy), uint(((_S27)).z)));

            float dz_0 = rayZ_0 - hG_0.w;
            float _S28 = max(t_1 * 0.34999999403953552f, baseCell_0 * 0.75f);

#line 375
            bool _S29;
            if(dz_0 > 0.0099999997764825821f)
            {

#line 376
                _S29 = dz_0 < _S28;

#line 376
            }
            else
            {

#line 376
                _S29 = false;

#line 376
            }

#line 376
            bool _S30;

#line 376
            if(_S29)
            {

#line 376
                _S30 = (dot(hG_0.xyz, dir_0)) < 0.15000000596046448f;

#line 376
            }
            else
            {

#line 376
                _S30 = false;

#line 376
            }

#line 376
            if(_S30)
            {

#line 376
                float lo_0 = tPrev_0;

#line 376
                float hi_0 = t_1;

#line 376
                int2 bestIp_0 = ip_0;

#line 376
                uint r_1 = 0U;

#line 381
                for(;;)
                {

#line 381
                    if(r_1 < 2U)
                    {
                    }
                    else
                    {

#line 381
                        break;
                    }
                    float mid_0 = 0.5f * (lo_0 + hi_0);
                    thread float2 msp_0;
                    thread float mZ_0;

#line 385
                    bool _S31 = projectCurScreen_0(origin_0 + dir_0 * float3(mid_0) , w_1, h_2, aspect_1, tanHalf_1, &msp_0, &mZ_0, kernelContext_2);
                    if(_S31)
                    {
                        int2 mip_0 = int2(int(msp_0.x), int(msp_0.y));
                        int3 _S32 = int3(mip_0, int(0));
                        if((((kernelContext_2->curIds_0).read(vec<uint,2>(((_S32)).xy), uint(((_S32)).z)).xy).x) != 0U)
                        {

                            if((mZ_0 - ((kernelContext_2->curGuide_0).read(vec<uint,2>(((_S32)).xy), uint(((_S32)).z))).w) > 0.004999999888241291f)
                            {

#line 393
                                hi_0 = mid_0;

#line 393
                                bestIp_0 = mip_0;



                                r_1 = r_1 + 1U;

#line 381
                                continue;
                            }

#line 390
                        }

#line 386
                    }

#line 386
                    lo_0 = mid_0;

#line 381
                    r_1 = r_1 + 1U;

#line 381
                }

#line 403
                int _S33 = bestIp_0.y;

#line 403
                int _S34 = bestIp_0.x;

#line 403
                uint hitPx_0 = uint(_S33) * uint(_S24) + uint(_S34);

#line 403
                float2 mv_0;

                if(kernelContext_2->params_0[3U] != 0U)
                {

#line 405
                    uint _S35 = 2U * hitPx_0;

#line 405
                    mv_0 = float2(kernelContext_2->curMotion_0[_S35], kernelContext_2->curMotion_0[_S35 + 1U]);

#line 405
                }
                else
                {

#line 405
                    mv_0 = float2(0.0f) ;

#line 405
                }

#line 411
                int3 _S36 = int3(bestIp_0, int(0));
                int3 _S37 = int3(int2(clamp(int(round(float(_S34) + mv_0.x)), int(0), _S24 - int(1)), clamp(int(round(float(_S33) + mv_0.y)), int(0), _S25 - int(1))), int(0));

#line 411
                *outRad_0 = ((kernelContext_2->prevDirect_0).read(vec<uint,2>(((_S36)).xy), uint(((_S36)).z))).xyz + ((kernelContext_2->prevIndirect_0).read(vec<uint,2>(((_S37)).xy), uint(((_S37)).z))).xyz;

                *outHitT_0 = hi_0;
                return true;
            }

#line 370
        }

#line 418
        float t_2 = t_1 * 1.5499999523162842f;

#line 361
        uint _S38 = s_0 + 1U;

#line 361
        tPrev_0 = t_1;

#line 361
        t_1 = t_2;

#line 361
        s_0 = _S38;

#line 361
    }

#line 420
    return false;
}


#line 281
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_3)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_3->instances_0[inst_0 + 2U] * 44U;
    float op_0 = kernelContext_3->materials_0[mi_0 + 22U];
    uint texOp_0 = uint(kernelContext_3->materials_0[mi_0 + 23U]);
    if(texOp_0 == 0U)
    {

#line 288
        return op_0;
    }

#line 289
    uint vo_0 = kernelContext_3->instances_0[inst_0];
    uint tri_0 = kernelContext_3->instances_0[inst_0 + 1U] + 3U * prim_0;



    uint _S39 = 8U * (kernelContext_3->indices_0[tri_0] + vo_0);
    uint _S40 = 8U * (kernelContext_3->indices_0[tri_0 + 1U] + vo_0);
    uint _S41 = 8U * (kernelContext_3->indices_0[tri_0 + 2U] + vo_0);
    float _S42 = bary_0.x;

#line 297
    float _S43 = bary_0.y;

#line 297
    float2 uv_1 = float2((1.0f - _S42 - _S43))  * float2(kernelContext_3->uvs_0[_S39], kernelContext_3->uvs_0[_S39 + 1U]) + float2(_S42)  * float2(kernelContext_3->uvs_0[_S40], kernelContext_3->uvs_0[_S40 + 1U]) + float2(_S43)  * float2(kernelContext_3->uvs_0[_S41], kernelContext_3->uvs_0[_S41 + 1U]);
    return op_0 * (((&kernelContext_3->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample((kernelContext_3->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).x;
}


#line 200 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_1)
{
    uint state_0 = v_1 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 50 "shaders/aerion/rc_probe_trace.slang"
float hash01_0(uint seed_0)
{

#line 50
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 138
float3 envRadiance_0(float3 dir_1, KernelContext_0 thread* kernelContext_4)
{
    uint ew_0 = kernelContext_4->params_0[7U];
    uint eh_0 = kernelContext_4->params_0[8U];

#line 141
    bool _S44;
    if(ew_0 == 0U)
    {

#line 142
        _S44 = true;

#line 142
    }
    else
    {

#line 142
        _S44 = eh_0 == 0U;

#line 142
    }

#line 142
    if(_S44)
    {

#line 143
        return float3(0.0f) ;
    }

    float fx_0 = fract(atan2(dir_1.z, dir_1.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S45 = eh_0 - 1U;

#line 147
    float fy_0 = clamp(acos(clamp(dir_1.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S45));
    int x0_0 = int(floor(fx_0));
    int y0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(x0_0);
    float ty_0 = fy_0 - float(y0_0);
    int _S46 = int(ew_0);

#line 152
    int _S47 = x0_0 % _S46;

#line 152
    int _S48 = (_S47 + _S46) % _S46;

#line 152
    uint ix0_0 = uint(_S48);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S49 = iy0_0 * ew_0;

#line 156
    uint o00_0 = (_S49 + ix0_0) * 3U;
    uint o10_0 = (_S49 + ix1_0) * 3U;
    uint _S50 = min(iy0_0 + 1U, _S45) * ew_0;

#line 158
    uint o01_0 = (_S50 + ix0_0) * 3U;
    uint o11_0 = (_S50 + ix1_0) * 3U;

#line 164
    float3 _S51 = float3(tx_0) ;

#line 164
    return mix(mix(float3(kernelContext_4->envPixels_0[o00_0], kernelContext_4->envPixels_0[o00_0 + 1U], kernelContext_4->envPixels_0[o00_0 + 2U]), float3(kernelContext_4->envPixels_0[o10_0], kernelContext_4->envPixels_0[o10_0 + 1U], kernelContext_4->envPixels_0[o10_0 + 2U]), _S51), mix(float3(kernelContext_4->envPixels_0[o01_0], kernelContext_4->envPixels_0[o01_0 + 1U], kernelContext_4->envPixels_0[o01_0 + 2U]), float3(kernelContext_4->envPixels_0[o11_0], kernelContext_4->envPixels_0[o11_0 + 1U], kernelContext_4->envPixels_0[o11_0 + 2U]), _S51), float3(ty_0) );
}


#line 52
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 55
InstXform_0 loadInstXform_0(uint o_2, KernelContext_0 thread* kernelContext_5)
{
    thread InstXform_0 x_0;
    (&x_0)->r0_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 1U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 2U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 3U]))));
    (&x_0)->r1_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2 + 4U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 5U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 6U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 7U]))));
    (&x_0)->r2_0 = float4((as_type<float>((kernelContext_5->instances_0[o_2 + 8U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 9U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 10U]))), (as_type<float>((kernelContext_5->instances_0[o_2 + 11U]))));
    return x_0;
}


#line 47
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_6)
{

#line 47
    uint _S52 = 3U * v_2;

#line 47
    return float3(kernelContext_6->positions_0[_S52], kernelContext_6->positions_0[_S52 + 1U], kernelContext_6->positions_0[_S52 + 2U]);
}


#line 64
float3 xformPoint_0(const InstXform_0 thread* x_1, float3 v_3)
{
    return float3(dot(x_1->r0_0.xyz, v_3) + x_1->r0_0.w, dot(x_1->r1_0.xyz, v_3) + x_1->r1_0.w, dot(x_1->r2_0.xyz, v_3) + x_1->r2_0.w);
}


#line 48
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_7)
{

#line 48
    uint _S53 = 3U * v_4;

#line 48
    return float3(kernelContext_7->vnormals_0[_S53], kernelContext_7->vnormals_0[_S53 + 1U], kernelContext_7->vnormals_0[_S53 + 2U]);
}



struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 69
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_2)
{
    float3 r0_1 = x_2->r0_0.xyz;
    float3 r1_1 = x_2->r1_0.xyz;
    float3 r2_1 = x_2->r2_0.xyz;
    float3 c0_1 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_1);

#line 77
    float invDet_0;
    if((abs(det_0)) > 9.99999968265522539e-21f)
    {

#line 78
        invDet_0 = 1.0f / det_0;

#line 78
    }
    else
    {

#line 78
        invDet_0 = 1.0f;

#line 78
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
    float3 _S54 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_0, _S54), 0.0f))  * _S54;
}

float3 shadingPointOffset_0(float3 p_1, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S55 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S56 = float3(b1_0) ;

#line 20
    float3 _S57 = float3(b2_0) ;

#line 20
    float s_1;



    if((dot(_S55 * n0_0 + _S56 * n1_0 + _S57 * n2_0, ng_0)) < 0.0f)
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
    return p_1 + _S55 * terminatorLift_0(p_1 - p0_0, float3(s_1)  * n0_0) + _S56 * terminatorLift_0(p_1 - p1_0, float3(s_1)  * n1_0) + _S57 * terminatorLift_0(p_1 - p2_0, float3(s_1)  * n2_0);
}


#line 218 "shaders/aerion/rc_probe_trace.slang"
float hashCellSize_0(float3 pos_0, float3 camOrg_0, float baseCell_1)
{



    return max(baseCell_1 * exp2(float(uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_1 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f)))), 0.0010000000474974513f);
}


#line 91
void basis_0(float3 n_4, float3 thread* t_3, float3 thread* b_0)
{
    float _S58 = n_4.z;

#line 93
    float s_2;

#line 93
    if(_S58 >= 0.0f)
    {

#line 93
        s_2 = 1.0f;

#line 93
    }
    else
    {

#line 93
        s_2 = -1.0f;

#line 93
    }
    float a_0 = -1.0f / (s_2 + _S58);
    float _S59 = n_4.x;

#line 95
    float _S60 = n_4.y;

#line 95
    float k_0 = _S59 * _S60 * a_0;
    *t_3 = float3(1.0f + s_2 * _S59 * _S59 * a_0, s_2 * k_0, - s_2 * _S59);
    *b_0 = float3(k_0, s_2 + _S60 * _S60 * a_0, - _S60);
    return;
}


#line 199
uint hashCell_0(float3 pos_1, float3 n_5, float3 camOrg_1, float baseCell_2, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_1) / max(baseCell_2 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S61 = int3(floor(pos_1 / float3(max(baseCell_2 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S62 = an_0.x;

#line 207
    float _S63 = an_0.y;

#line 207
    bool _S64;

#line 207
    if(_S62 >= _S63)
    {

#line 207
        _S64 = _S62 >= (an_0.z);

#line 207
    }
    else
    {

#line 207
        _S64 = false;

#line 207
    }

#line 207
    uint nq_0;

#line 207
    if(_S64)
    {

#line 207
        if((n_5.x) >= 0.0f)
        {

#line 207
            nq_0 = 0U;

#line 207
        }
        else
        {

#line 207
            nq_0 = 1U;

#line 207
        }

#line 207
    }
    else
    {

#line 208
        if(_S63 >= (an_0.z))
        {

#line 208
            if((n_5.y) >= 0.0f)
            {

#line 208
                nq_0 = 2U;

#line 208
            }
            else
            {

#line 208
                nq_0 = 3U;

#line 208
            }

#line 208
        }
        else
        {

#line 209
            if((n_5.z) >= 0.0f)
            {

#line 209
                nq_0 = 4U;

#line 209
            }
            else
            {

#line 209
                nq_0 = 5U;

#line 209
            }

#line 208
        }

#line 207
    }


    uint _S65 = (as_type<uint>((_S61.x)));

#line 210
    uint _S66 = (as_type<uint>((_S61.y)));

#line 210
    uint _S67 = (as_type<uint>((_S61.z)));

#line 210
    uint h1_0 = rcPcg_0(((((_S65 * 73856093U) ^ (_S66 * 19349663U)) ^ (_S67 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S65 * 2246822519U + _S66 * 3266489917U + _S67 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 226
bool hashQuery_0(float3 pos_2, float3 n_6, float3 camOrg_2, float baseCell_3, float2 jitter2_0, float3 thread* outRad_1, KernelContext_0 thread* kernelContext_8)
{
    float cell_0 = hashCellSize_0(pos_2, camOrg_2, baseCell_3);
    thread float3 t_4;

#line 229
    thread float3 b_1;
    basis_0(n_6, &t_4, &b_1);

    thread uint sig_1;
    uint _S68 = hashCell_0(pos_2 + (t_4 * float3((jitter2_0.x - 0.5f))  + b_1 * float3((jitter2_0.y - 0.5f)) ) * float3((cell_0 * 0.75f)) , n_6, camOrg_2, baseCell_3, &sig_1);

#line 233
    uint probe_0 = 0U;
    for(;;)
    {

#line 234
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 234
            break;
        }
        uint idx_1 = (_S68 + probe_0) & 262143U;
        uint device* _S69 = kernelContext_8->hashKeys_0+idx_1;

#line 237
        uint k_1 = *_S69;
        if((*_S69) == sig_1)
        {
            uint _S70 = 4U * idx_1;
            if(kernelContext_8->hashRadiance_0[_S70 + 3U] > 0.05000000074505806f)
            {
                *outRad_1 = float3(kernelContext_8->hashRadiance_0[_S70], kernelContext_8->hashRadiance_0[_S70 + 1U], kernelContext_8->hashRadiance_0[_S70 + 2U]);
                return true;
            }
            *outRad_1 = float3(0.0f) ;
            return false;
        }
        if(k_1 == 0U)
        {

#line 250
            break;
        }

#line 234
        probe_0 = probe_0 + 1U;

#line 234
    }

#line 252
    *outRad_1 = float3(0.0f) ;
    return false;
}


#line 49
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_9)
{

#line 49
    return kernelContext_9->lights_0[kernelContext_9->params_0[5U] * 20U + 5888U + 2U * inst_1];
}


#line 100
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_10)
{

    float _S71 = d_1.x;

#line 103
    float _S72 = d_1.y;

#line 103
    float _S73 = d_1.z;


    float theta_0 = acos(clamp(- ((as_type<float>((kernelContext_10->lights_0[po_0 + 6U]))) * _S71 + (as_type<float>((kernelContext_10->lights_0[po_0 + 7U]))) * _S72 + (as_type<float>((kernelContext_10->lights_0[po_0 + 8U]))) * _S73), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((kernelContext_10->lights_0[po_0 + 3U]))) * _S71 + (as_type<float>((kernelContext_10->lights_0[po_0 + 4U]))) * _S72 + (as_type<float>((kernelContext_10->lights_0[po_0 + 5U]))) * _S73, (as_type<float>((kernelContext_10->lights_0[po_0]))) * _S71 + (as_type<float>((kernelContext_10->lights_0[po_0 + 1U]))) * _S72 + (as_type<float>((kernelContext_10->lights_0[po_0 + 2U]))) * _S73) * 57.2957763671875f;

#line 107
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 108
        phi_1 = phi_0 + 360.0f;

#line 108
    }
    else
    {

#line 108
        phi_1 = phi_0;

#line 108
    }

    uint _S74 = min(uint(theta_0), 179U);
    uint _S75 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S74);

    uint t_5 = po_0 + 9U;
    uint _S76 = t_5 + _S75 * 181U + _S74;
    uint _S77 = t_5 + (_S75 + 1U) * 181U + _S74;
    return mix(mix((as_type<float>((kernelContext_10->lights_0[_S76]))), (as_type<float>((kernelContext_10->lights_0[_S76 + 1U]))), ft_0), mix((as_type<float>((kernelContext_10->lights_0[_S77]))), (as_type<float>((kernelContext_10->lights_0[_S77 + 1U]))), ft_0), phi_1 - float(_S75));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 303 "shaders/aerion/rc_probe_trace.slang"
float shadowTransmittance_0(float3 org_0, float3 dir_2, float maxT_0, KernelContext_0 thread* kernelContext_11)
{

#line 303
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
        bool _S78 = ((&q_0)->next());
        uint _S79 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 315
        if(_S79 == 1U)
        {

#line 315
            tMin_0 = 0.0f;

#line 315
        }
        else
        {

#line 315
            tMin_0 = 1.0f;

#line 315
        }

#line 315
        return tMin_0;
    }

#line 315
    tMin_0 = 9.9999997473787516e-05f;

#line 315
    uint step_0 = 0U;

#line 315
    float trans_0 = 1.0f;



    for(;;)
    {

#line 319
        if(step_0 < 6U)
        {
        }
        else
        {

#line 319
            break;
        }

#line 319
        bool _S80;

        if(tMin_0 >= maxT_0)
        {

#line 321
            _S80 = true;

#line 321
        }
        else
        {

#line 321
            _S80 = trans_0 < 0.019999999552965164f;

#line 321
        }

#line 321
        if(_S80)
        {

#line 322
            break;
        }

#line 323
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = org_0;
        (&ray_1)->Direction_0 = dir_2;
        (&ray_1)->TMin_0 = tMin_0;
        (&ray_1)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_11->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S81 = ((&q_1)->next());
        uint _S82 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 331
        if(_S82 != 1U)
        {

#line 332
            break;
        }

#line 333
        uint _S83 = ((&q_1)->get_committed_instance_id());

#line 333
        uint _S84 = ((&q_1)->get_committed_primitive_id());

#line 333
        float2 _S85 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 333
        float _S86 = opacityAt_0(_S83, _S84, _S85, kernelContext_11);
        if(_S86 >= 0.99000000953674316f)
        {

#line 335
            return 0.0f;
        }

#line 336
        float trans_1 = trans_0 * (1.0f - _S86);
        float _S87 = ((&q_1)->get_committed_distance());

#line 337
        float _S88 = _S87 + 0.0010000000474974513f;

#line 319
        uint _S89 = step_0 + 1U;

#line 319
        tMin_0 = _S88;

#line 319
        step_0 = _S89;

#line 319
        trans_0 = trans_1;

#line 319
    }

#line 339
    return trans_0;
}


#line 167
uint sampleAlias_0(uint count_0, float u_1, KernelContext_0 thread* kernelContext_12)
{
    float s_3 = u_1 * float(count_0);
    uint _S90 = min(uint(s_3), count_0 - 1U);

    uint base_0 = 2U * _S90;

#line 172
    uint _S91;
    if((s_3 - float(_S90)) < (kernelContext_12->emitCdf_0)[base_0])
    {

#line 173
        _S91 = _S90;

#line 173
    }
    else
    {

#line 173
        _S91 = (as_type<uint>((kernelContext_12->emitCdf_0[base_0 + 1U])));

#line 173
    }

#line 173
    return _S91;
}


#line 120
float emitterSpreadCos_0(float packed_1)
{

    return packed_1 - float((uint(floor(max(packed_1, 0.0f) * 0.5f)) & 7U) * 2U);
}

float areaSpreadFactor_0(float cosl_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 9.9999997473787516e-06f)
    {

#line 130
        return 1.0f;
    }

#line 131
    if(cosl_0 <= cosHalf_0)
    {

#line 132
        return 0.0f;
    }

#line 133
    float t_6 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_6 * t_6 * (3.0f - 2.0f * t_6) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 423
float3 shadeSecondaryHit_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, float3 cachedIndirect_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 432
    float3 wi_0;

#line 432
    float dist_0;

    float3 _S92 = float3(0.0f) ;
    float3 _S93 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 435
    uint _S94 = recvMask_0(instIdx_1, kernelContext_13);


    uint _S95 = kernelContext_13->params_0[5U];

#line 438
    uint li_0 = 0U;

#line 438
    float3 directIrrOverPi_0 = _S92;
    for(;;)
    {

#line 439
        if(li_0 < _S95)
        {
        }
        else
        {

#line 439
            break;
        }
        uint o_3 = li_0 * 20U;
        uint kind_0 = kernelContext_13->lights_0[o_3];
        if(kind_0 == 3U)
        {

#line 444
            li_0 = li_0 + 1U;

#line 439
            continue;
        }

#line 445
        if((kernelContext_13->lights_0[o_3 + 14U] & _S94) == 0U)
        {

#line 446
            li_0 = li_0 + 1U;

#line 439
            continue;
        }

#line 447
        float3 col_1 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_3 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 7U]))));

#line 448
        float3 liRad_0;



        if(kind_0 == 1U)
        {

#line 452
            wi_0 = - normalize(vec_0);

#line 452
            dist_0 = 1.00000001504746622e+30f;

#line 452
            liRad_0 = col_1;

#line 452
        }
        else
        {

#line 460
            float3 toL_0 = vec_0 - hitP_0;
            float _S96 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S96);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_1 / float3(_S96) ;
            uint _S97 = o_3 + 15U;

#line 465
            if(kernelContext_13->lights_0[_S97] != 0U)
            {

#line 465
                float _S98 = iesFactor_0(kernelContext_13->lights_0[_S97] - 1U, - wi_1, kernelContext_13);

#line 465
                wi_0 = liRad_1 * float3(_S98) ;

#line 465
            }
            else
            {

#line 465
                wi_0 = liRad_1;

#line 465
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_3 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_3 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_3 + 12U]))));

#line 470
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 467
            }
            else
            {

#line 467
                liRad_0 = wi_0;

#line 467
            }

#line 467
            wi_0 = wi_1;

#line 467
            dist_0 = dist_1;

#line 452
        }

#line 474
        float c_0 = dot(hitN_0, wi_0);

#line 474
        float3 directIrrOverPi_1;
        if(c_0 > 0.0f)
        {

#line 475
            float _S99 = shadowTransmittance_0(_S93, wi_0, dist_0 * 0.99900001287460327f, kernelContext_13);


            if(_S99 > 0.0f)
            {

#line 478
                directIrrOverPi_1 = directIrrOverPi_0 + liRad_0 * float3((c_0 * _S99 / 3.1415927410125732f)) ;

#line 478
            }
            else
            {

#line 478
                directIrrOverPi_1 = directIrrOverPi_0;

#line 478
            }

#line 475
        }
        else
        {

#line 475
            directIrrOverPi_1 = directIrrOverPi_0;

#line 475
        }

#line 475
        directIrrOverPi_0 = directIrrOverPi_1;

#line 439
        li_0 = li_0 + 1U;

#line 439
    }

#line 483
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {


        bool _S100 = emitterCount_0 <= 4U;

#line 488
        if(_S100)
        {

#line 488
            li_0 = emitterCount_0;

#line 488
        }
        else
        {

#line 488
            li_0 = 1U;

#line 488
        }

#line 488
        uint ei_0 = 0U;
        for(;;)
        {

#line 489
            if(ei_0 < li_0)
            {
            }
            else
            {

#line 489
                break;
            }

#line 489
            uint lo_1;

            if(_S100)
            {

#line 491
                lo_1 = ei_0;

#line 491
            }
            else
            {

#line 491
                uint _S101 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), kernelContext_13);

#line 491
                lo_1 = _S101;

#line 491
            }
            uint e_0 = lo_1 * 16U;
            float3 a_1 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
            float3 b_2 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
            if(_S100)
            {

#line 498
                dist_0 = 1.0f;

#line 498
            }
            else
            {

#line 498
                dist_0 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 498
            }

            float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
            float u2_0 = hash01_0(seed_1 + 37U + ei_0 * 53U);

            float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - hitP_0;
            float _S102 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
            float dist_2 = sqrt(_S102);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_0 = dot(hitN_0, wi_2);
            float cosl_1 = abs(dot(normalize(cross(b_2 - a_1, cTri_0 - a_1)), wi_2));
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_13->emitters_0[e_0 + 15U]);

#line 509
            bool _S103;
            if(cosi_0 > 0.0f)
            {

#line 510
                _S103 = cosl_1 > 9.9999997473787516e-06f;

#line 510
            }
            else
            {

#line 510
                _S103 = false;

#line 510
            }

#line 510
            bool _S104;

#line 510
            if(_S103)
            {

#line 510
                _S104 = sp_1 > 0.0f;

#line 510
            }
            else
            {

#line 510
                _S104 = false;

#line 510
            }

#line 510
            if(_S104)
            {

#line 510
                float _S105 = shadowTransmittance_0(_S93, wi_2, dist_2 * 0.99900001287460327f, kernelContext_13);


                if(_S105 > 0.0f)
                {

#line 513
                    wi_0 = directIrrOverPi_0 + le_0 * float3((_S105 * area_0 * cosi_0 * cosl_1 * sp_1 / (3.1415927410125732f * _S102 * dist_0))) ;

#line 513
                }
                else
                {

#line 513
                    wi_0 = directIrrOverPi_0;

#line 513
                }

#line 513
                directIrrOverPi_0 = wi_0;

#line 510
            }

#line 489
            ei_0 = ei_0 + 1U;

#line 489
        }

#line 484
    }

#line 520
    return float3((1.0f - hitMetal_0))  * hitAlb_0 * (directIrrOverPi_0 + cachedIndirect_0);
}

float3 traceRtProbeRay_0(float3 org_1, float3 dir_3, float maxT_1, float3 camOrg_3, float baseCell_4, bool useHashCache_0, uint seed_2, float thread* outHitT_1, KernelContext_0 thread* kernelContext_14)
{

#line 531
    bool hasEnv_0;

    if(kernelContext_14->params_0[7U] > 0U)
    {

#line 533
        hasEnv_0 = kernelContext_14->params_0[8U] > 0U;

#line 533
    }
    else
    {

#line 533
        hasEnv_0 = false;

#line 533
    }

#line 533
    float _S106 = pf_0(14U, kernelContext_14);

#line 533
    float _S107 = pf_0(15U, kernelContext_14);

#line 533
    float _S108 = pf_0(16U, kernelContext_14);
    float3 sky_0 = float3(_S106, _S107, _S108);

#line 539
    float2 _S109 = float2(0.0f) ;

#line 539
    bool hitFound_0;

#line 539
    float hitMetal_1;

#line 539
    float hitT_0;

#line 539
    uint instIdx_2;

#line 539
    uint prim_1;

#line 539
    float2 bary_1;


    if(kernelContext_14->params_0[9U] == 0U)
    {
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = org_1;
        (&ray_2)->Direction_0 = dir_3;
        (&ray_2)->TMin_0 = 0.0010000000474974513f;
        (&ray_2)->TMax_0 = maxT_1;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_14->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S110 = ((&q_2)->next());
        uint _S111 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 552
        bool _S112 = _S111 == 1U;

#line 552
        if(_S112)
        {

            uint _S113 = ((&q_2)->get_committed_instance_id());
            uint _S114 = ((&q_2)->get_committed_primitive_id());
            float2 _S115 = ((&q_2)->get_committed_triangle_barycentric_coord());
            float _S116 = ((&q_2)->get_committed_distance());

#line 558
            hitT_0 = _S116;

#line 558
            instIdx_2 = _S113;

#line 558
            prim_1 = _S114;

#line 558
            bary_1 = _S115;

#line 552
        }
        else
        {

#line 552
            hitT_0 = 0.0f;

#line 552
            instIdx_2 = 0U;

#line 552
            prim_1 = 0U;

#line 552
            bary_1 = _S109;

#line 552
        }

#line 552
        hitFound_0 = _S112;

#line 542
    }
    else
    {

#line 542
        hitMetal_1 = 0.0010000000474974513f;

#line 542
        uint step_1 = 0U;

#line 564
        for(;;)
        {

#line 564
            if(step_1 < 6U)
            {
            }
            else
            {

#line 564
                hitFound_0 = false;

#line 564
                hitT_0 = 0.0f;

#line 564
                instIdx_2 = 0U;

#line 564
                prim_1 = 0U;

#line 564
                bary_1 = _S109;

#line 564
                break;
            }
            thread RayDesc_0 ray_3;
            (&ray_3)->Origin_0 = org_1;
            (&ray_3)->Direction_0 = dir_3;
            (&ray_3)->TMin_0 = hitMetal_1;
            (&ray_3)->TMax_0 = maxT_1;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
            (&q_3)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_14->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
            bool _S117 = ((&q_3)->next());
            uint _S118 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 574
            if(_S118 != 1U)
            {

#line 574
                hitFound_0 = false;

#line 574
                hitT_0 = 0.0f;

#line 574
                instIdx_2 = 0U;

#line 574
                prim_1 = 0U;

#line 574
                bary_1 = _S109;
                break;
            }

#line 576
            uint cInst_0 = ((&q_3)->get_committed_instance_id());
            uint cPrim_0 = ((&q_3)->get_committed_primitive_id());
            float2 cBary_0 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 578
            float _S119 = opacityAt_0(cInst_0, cPrim_0, cBary_0, kernelContext_14);

            if(_S119 >= 0.99000000953674316f)
            {

#line 580
                hitFound_0 = true;

#line 580
            }
            else
            {

#line 580
                if(_S119 > 0.05000000074505806f)
                {

#line 580
                    hitFound_0 = (hash01_0(seed_2 + 101U + step_1 * 31U)) < _S119;

#line 580
                }
                else
                {

#line 580
                    hitFound_0 = false;

#line 580
                }

#line 580
            }

#line 580
            if(hitFound_0)
            {

#line 586
                float _S120 = ((&q_3)->get_committed_distance());

#line 586
                hitFound_0 = true;

#line 586
                hitT_0 = _S120;

#line 586
                instIdx_2 = cInst_0;

#line 586
                prim_1 = cPrim_0;

#line 586
                bary_1 = cBary_0;
                break;
            }
            float _S121 = ((&q_3)->get_committed_distance());

#line 589
            float _S122 = _S121 + 0.0010000000474974513f;

#line 564
            uint _S123 = step_1 + 1U;

#line 564
            hitMetal_1 = _S122;

#line 564
            step_1 = _S123;

#line 564
        }

#line 542
    }

#line 542
    float3 nOut_1;

#line 593
    if(!hitFound_0)
    {
        *outHitT_1 = 1.0e+05f;
        if(hasEnv_0)
        {

#line 596
            float3 _S124 = envRadiance_0(dir_3, kernelContext_14);

#line 596
            nOut_1 = _S124;

#line 596
        }
        else
        {

#line 596
            nOut_1 = sky_0;

#line 596
        }

#line 596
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

#line 606
    InstXform_0 _S125 = loadInstXform_0(inst_2 + 4U, kernelContext_14);

#line 606
    float3 _S126 = vertexPos_0(i0_0, kernelContext_14);

#line 606
    thread InstXform_0 _S127 = _S125;

#line 606
    float3 _S128 = xformPoint_0(&_S127, _S126);

#line 606
    float3 _S129 = vertexPos_0(i1_0, kernelContext_14);

#line 606
    thread InstXform_0 _S130 = _S125;

#line 606
    float3 _S131 = xformPoint_0(&_S130, _S129);

#line 606
    float3 _S132 = vertexPos_0(i2_0, kernelContext_14);

#line 606
    thread InstXform_0 _S133 = _S125;

#line 606
    float3 _S134 = xformPoint_0(&_S133, _S132);

#line 611
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 613
    float3 _S135 = float3(b0_0) ;

#line 613
    float3 _S136 = float3(b1_1) ;

#line 613
    float3 _S137 = float3(b2_1) ;
    float3 hitP_1 = _S135 * _S128 + _S136 * _S131 + _S137 * _S134;

    float3 ng_1 = normalize(cross(_S131 - _S128, _S134 - _S128));
    bool outside_0 = (dot(ng_1, dir_3)) <= 0.0f;
    if(outside_0)
    {

#line 618
        nOut_1 = ng_1;

#line 618
    }
    else
    {

#line 618
        nOut_1 = - ng_1;

#line 618
    }

#line 618
    float3 _S138 = vertexNormal_0(i0_0, kernelContext_14);

#line 618
    float3 _S139 = vertexNormal_0(i1_0, kernelContext_14);

#line 618
    float3 _S140 = vertexNormal_0(i2_0, kernelContext_14);

#line 623
    float3 nsObj_0 = _S135 * _S138 + _S136 * _S139 + _S137 * _S140;

#line 623
    float3 hitN_1;

#line 623
    float3 hitP_2;
    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 624
        thread InstXform_0 _S141 = _S125;

#line 624
        NormalXform_0 _S142 = makeNormalXform_0(&_S141);

#line 624
        thread NormalXform_0 _S143 = _S142;

#line 624
        float3 _S144 = xformNormal_0(&_S143, _S138);

#line 624
        thread NormalXform_0 _S145 = _S142;

#line 624
        float3 _S146 = xformNormal_0(&_S145, _S139);

#line 624
        thread NormalXform_0 _S147 = _S142;

#line 624
        float3 _S148 = xformNormal_0(&_S147, _S140);

#line 630
        float3 ns_0 = normalize(_S135 * _S144 + _S136 * _S146 + _S137 * _S148);
        if((dot(ns_0, ng_1)) < 0.0f)
        {

#line 631
            hitN_1 = - ns_0;

#line 631
        }
        else
        {

#line 631
            hitN_1 = ns_0;

#line 631
        }

        if(outside_0)
        {
        }
        else
        {

#line 633
            hitN_1 = - hitN_1;

#line 633
        }
        if(outside_0)
        {

#line 634
            hitP_2 = shadingPointOffset_0(hitP_1, _S128, _S131, _S134, _S144, _S146, _S148, b1_1, b2_1, nOut_1);

#line 634
        }
        else
        {

#line 634
            hitP_2 = hitP_1;

#line 634
        }

#line 624
    }
    else
    {

#line 624
        hitP_2 = hitP_1;

#line 624
        hitN_1 = nOut_1;

#line 624
    }

#line 638
    float3 hitAlb_1 = float3(kernelContext_14->materials_0[mi_1], kernelContext_14->materials_0[mi_1 + 1U], kernelContext_14->materials_0[mi_1 + 2U]);
    float3 hitEm_1 = float3(kernelContext_14->materials_0[mi_1 + 3U], kernelContext_14->materials_0[mi_1 + 4U], kernelContext_14->materials_0[mi_1 + 5U]);
    float hitMetal_2 = kernelContext_14->materials_0[mi_1 + 6U];
    uint texBase_0 = uint(kernelContext_14->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_14->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_14->materials_0[mi_1 + 12U]);
    uint matFlags_0 = (as_type<uint>((kernelContext_14->materials_0[mi_1 + 35U])));

#line 644
    float3 hitAlb_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S149 = 8U * i0_0;
        uint _S150 = 8U * i1_0;
        uint _S151 = 8U * i2_0;

#line 649
        hitAlb_2 = hitAlb_1 * (_S135 * float3(kernelContext_14->uvs_0[_S149 + 4U], kernelContext_14->uvs_0[_S149 + 5U], kernelContext_14->uvs_0[_S149 + 6U]) + _S136 * float3(kernelContext_14->uvs_0[_S150 + 4U], kernelContext_14->uvs_0[_S150 + 5U], kernelContext_14->uvs_0[_S150 + 6U]) + _S137 * float3(kernelContext_14->uvs_0[_S151 + 4U], kernelContext_14->uvs_0[_S151 + 5U], kernelContext_14->uvs_0[_S151 + 6U]));

#line 645
    }
    else
    {

#line 645
        hitAlb_2 = hitAlb_1;

#line 645
    }

#line 652
    bool _S152 = texBase_0 > 0U;

#line 652
    if(_S152)
    {

#line 652
        hasEnv_0 = true;

#line 652
    }
    else
    {

#line 652
        hasEnv_0 = texMR_0 > 0U;

#line 652
    }

#line 652
    if(hasEnv_0)
    {

#line 652
        hasEnv_0 = true;

#line 652
    }
    else
    {

#line 652
        hasEnv_0 = texEm_0 > 0U;

#line 652
    }

#line 652
    float3 hitEm_2;

#line 652
    if(hasEnv_0)
    {
        uint _S153 = 8U * i0_0;
        uint _S154 = 8U * i1_0;
        uint _S155 = 8U * i2_0;

#line 656
        float2 _S156 = float2(b0_0) ;

#line 656
        float2 _S157 = float2(b1_1) ;

#line 656
        float2 _S158 = float2(b2_1) ;
        float2 uv_2 = _S156 * float2(kernelContext_14->uvs_0[_S153], kernelContext_14->uvs_0[_S153 + 1U]) + _S157 * float2(kernelContext_14->uvs_0[_S154], kernelContext_14->uvs_0[_S154 + 1U]) + _S158 * float2(kernelContext_14->uvs_0[_S155], kernelContext_14->uvs_0[_S155 + 1U]);
        if(_S152)
        {

#line 658
            float2 baseUv_0;


            if((matFlags_0 & 2U) != 0U)
            {

#line 661
                baseUv_0 = _S156 * float2(kernelContext_14->uvs_0[_S153 + 2U], kernelContext_14->uvs_0[_S153 + 3U]) + _S157 * float2(kernelContext_14->uvs_0[_S154 + 2U], kernelContext_14->uvs_0[_S154 + 3U]) + _S158 * float2(kernelContext_14->uvs_0[_S155 + 2U], kernelContext_14->uvs_0[_S155 + 3U]);

#line 661
            }
            else
            {

#line 661
                baseUv_0 = uv_2;

#line 661
            }

#line 661
            hitAlb_2 = hitAlb_2 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (baseUv_0), level((2.0f)))).xyz;

#line 658
        }

#line 672
        if(texMR_0 > 0U)
        {

#line 672
            hitMetal_1 = hitMetal_2 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).z;

#line 672
        }
        else
        {

#line 672
            hitMetal_1 = hitMetal_2;

#line 672
        }

#line 678
        if(texEm_0 > 0U)
        {

#line 678
            hitEm_2 = hitEm_1 * (((&kernelContext_14->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_14->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 678
        }
        else
        {

#line 678
            hitEm_2 = hitEm_1;

#line 678
        }

#line 652
    }
    else
    {

#line 652
        hitEm_2 = hitEm_1;

#line 652
        hitMetal_1 = hitMetal_2;

#line 652
    }

#line 686
    thread float3 cachedInd_0 = float3(0.0f) ;
    if(useHashCache_0)
    {

#line 687
        bool _S159 = hashQuery_0(hitP_2, hitN_1, camOrg_3, baseCell_4, float2(hash01_0(seed_2 + 41U), hash01_0(seed_2 + 59U)), &cachedInd_0, kernelContext_14);

#line 687
    }

#line 687
    float3 _S160 = shadeSecondaryHit_0(instIdx_2, hitP_2, nOut_1, hitN_1, hitAlb_2, hitEm_2, hitMetal_1, cachedInd_0, seed_2, kernelContext_14);

#line 693
    return _S160;
}


#line 46
float lum_0(float3 c_1)
{

#line 46
    return dot(c_1, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 696
float3 clampFirefly_0(float3 c_2, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 699
        return c_2;
    }

#line 700
    float l_1 = lum_0(c_2);

#line 700
    float3 _S161;
    if(l_1 > maxRad_0)
    {

#line 701
        _S161 = c_2 * float3((maxRad_0 / l_1)) ;

#line 701
    }
    else
    {

#line 701
        _S161 = c_2;

#line 701
    }

#line 701
    return _S161;
}


#line 66 "shaders/include/rc_common.slang"
float rcOctCellSolidAngle_0(float2 uv_3)
{
    float2 f_2 = uv_3 * float2(2.0f)  - float2(1.0f) ;
    float _S162 = f_2.x;

#line 69
    float _S163 = f_2.y;

#line 69
    float _S164 = 1.0f - abs(_S162) - abs(_S163);

#line 69
    thread float3 p_2 = float3(_S162, _S163, _S164);
    float t_7 = saturate(- _S164);
    float2 _S165 = float2(_S162, _S163);

#line 71
    float _S166;

#line 71
    if(_S162 >= 0.0f)
    {

#line 71
        _S166 = - t_7;

#line 71
    }
    else
    {

#line 71
        _S166 = t_7;

#line 71
    }

#line 71
    float _S167;

#line 71
    if((p_2.y) >= 0.0f)
    {

#line 71
        _S167 = - t_7;

#line 71
    }
    else
    {

#line 71
        _S167 = t_7;

#line 71
    }

#line 71
    p_2.xy = _S165 + float2(_S166, _S167);
    float r2_2 = dot(p_2, p_2);
    return 0.0625f / max(r2_2 * sqrt(r2_2), 9.9999997473787516e-06f);
}


#line 256 "shaders/aerion/rc_probe_trace.slang"
void hashDeposit_0(float3 pos_3, float3 n_7, float3 camOrg_4, float baseCell_5, float3 rad_0, KernelContext_0 thread* kernelContext_15)
{
    float3 _S168 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_2;
    uint _S169 = hashCell_0(pos_3, n_7, camOrg_4, baseCell_5, &sig_2);

#line 260
    uint probe_1 = 0U;
    for(;;)
    {

#line 261
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 261
            break;
        }
        uint idx_2 = (_S169 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_15->hashKeys_0+idx_2)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 265
        bool _S170;
        if(prev_0 == 0U)
        {

#line 266
            _S170 = true;

#line 266
        }
        else
        {

#line 266
            _S170 = prev_0 == sig_2;

#line 266
        }

#line 266
        if(_S170)
        {

            uint _S171 = 4U * idx_2;

#line 269
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S171 + 3U))), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S172 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+_S171)), uint(_S168.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S173 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S171 + 1U))), uint(_S168.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S174 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S171 + 2U))), uint(_S168.z * 1024.0f + 0.5f), memory_order_relaxed);

#line 270
            }

#line 276
            return;
        }

#line 261
        probe_1 = probe_1 + 1U;

#line 261
    }

#line 279
    return;
}


#line 709
[[kernel]] void rc_probe_trace(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(13)]], uint device* rcProbeHeaders_1 [[buffer(14)]], texture2d<float, access::read_write> rcProbeRadianceOut_1 [[texture(4)]], uint device* params_1 [[buffer(12)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* curMotion_1 [[buffer(15)]], texture2d<float, access::sample> prevDirect_1 [[texture(2)]], texture2d<float, access::sample> prevIndirect_1 [[texture(3)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* hashKeys_1 [[buffer(16)]], float device* hashRadiance_1 [[buffer(18)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(17)]])
{

#line 709
    thread KernelContext_0 kernelContext_16;

#line 709
    (&kernelContext_16)->rcParams_0 = rcParams_1;

#line 709
    (&kernelContext_16)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 709
    (&kernelContext_16)->rcProbeRadianceOut_0 = rcProbeRadianceOut_1;

#line 709
    (&kernelContext_16)->params_0 = params_1;

#line 709
    (&kernelContext_16)->curIds_0 = curIds_1;

#line 709
    (&kernelContext_16)->curGuide_0 = curGuide_1;

#line 709
    (&kernelContext_16)->curMotion_0 = curMotion_1;

#line 709
    (&kernelContext_16)->prevDirect_0 = prevDirect_1;

#line 709
    (&kernelContext_16)->prevIndirect_0 = prevIndirect_1;

#line 709
    (&kernelContext_16)->scene_0 = scene_1;

#line 709
    (&kernelContext_16)->instances_0 = instances_1;

#line 709
    (&kernelContext_16)->materials_0 = materials_1;

#line 709
    (&kernelContext_16)->indices_0 = indices_1;

#line 709
    (&kernelContext_16)->uvs_0 = uvs_1;

#line 709
    (&kernelContext_16)->texHeap_0 = texHeap_1;

#line 709
    (&kernelContext_16)->envPixels_0 = envPixels_1;

#line 709
    (&kernelContext_16)->positions_0 = positions_1;

#line 709
    (&kernelContext_16)->vnormals_0 = vnormals_1;

#line 709
    (&kernelContext_16)->hashKeys_0 = hashKeys_1;

#line 709
    (&kernelContext_16)->hashRadiance_0 = hashRadiance_1;

#line 709
    (&kernelContext_16)->lights_0 = lights_1;

#line 709
    (&kernelContext_16)->emitCdf_0 = emitCdf_1;

#line 709
    (&kernelContext_16)->emitters_0 = emitters_1;

#line 709
    (&kernelContext_16)->hashAccum_0 = hashAccum_1;

#line 709
    threadgroup array<float3, int(64)> gsIrrSum_1;

#line 709
    (&kernelContext_16)->gsIrrSum_0 = &gsIrrSum_1;

#line 709
    threadgroup array<float, int(64)> gsIrrW_1;

#line 709
    (&kernelContext_16)->gsIrrW_0 = &gsIrrW_1;

    uint probeIdx_1 = gid_0.x;

    if(probeIdx_1 >= rcParams_1[6U])
    {

#line 714
        return;
    }
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;

    uint2 _S175 = rcProbeAtlasOrigin_0(probeIdx_1, (&kernelContext_16)->rcParams_0[5U]);

#line 718
    uint2 _S176 = ltid_0.xy;

#line 718
    uint2 dstCoord_0 = _S175 + _S176;

    RcProbeHeader_0 h_3 = rcLoadProbeHeader_0((&kernelContext_16)->rcProbeHeaders_0, probeIdx_1);
    if(((h_3.flags_0) & 1U) == 0U)
    {
        (&kernelContext_16)->rcProbeRadianceOut_0.write(float4(0.0f) ,dstCoord_0);
        return;
    }

    uint lowW_0 = (&kernelContext_16)->params_0[0U];
    uint lowH_0 = (&kernelContext_16)->params_0[1U];

#line 728
    float _S177 = pf_0(2U, &kernelContext_16);

#line 728
    float _S178 = pf_0(59U, &kernelContext_16);


    float _S179 = float(lowW_0);

#line 731
    float _S180 = float(lowH_0);

#line 731
    float aspect_2 = _S179 / _S180 * max(_S178, 9.9999997473787516e-05f);
    uint frameIdx_0 = (&kernelContext_16)->params_0[4U];
    uint giFlags_0 = (&kernelContext_16)->params_0[52U];

#line 733
    bool useSS_0;
    if((giFlags_0 & 1U) != 0U)
    {

#line 734
        useSS_0 = (&kernelContext_16)->params_0[55U] != 0U;

#line 734
    }
    else
    {

#line 734
        useSS_0 = false;

#line 734
    }
    bool useCache_0 = (giFlags_0 & 4U) != 0U;

#line 735
    float _S181 = pf_0(53U, &kernelContext_16);
    float _S182 = max(_S181, 0.05000000074505806f);

#line 736
    float _S183 = pf_0(54U, &kernelContext_16);

#line 736
    float _S184 = pf_0(24U, &kernelContext_16);

#line 736
    float _S185 = pf_0(28U, &kernelContext_16);

#line 736
    float _S186 = pf_0(32U, &kernelContext_16);

    float3 camOrg_5 = float3(_S184, _S185, _S186);

    float2 _S187 = float2(_S176);

#line 740
    float2 _S188 = float2(0.125f) ;

#line 740
    float2 cellCenterUv_0 = (_S187 + float2(0.5f) ) * _S188;

    float centerNd_0 = dot(rcOctDecode_0(cellCenterUv_0), h_3.normal_0);

    float2 bn_0 = rcBlueNoise2_0(dstCoord_0, frameIdx_0, 0U);

    float3 dir_4 = rcOctDecode_0((_S187 + mix(float2(0.15000000596046448f) , float2(0.85000002384185791f) , bn_0)) * _S188);
    float nd_0 = dot(dir_4, h_3.normal_0);

    float3 _S189 = float3(0.0f) ;

#line 749
    thread float3 rad_1 = _S189;
    thread float hitT_1 = 0.0f;

#line 750
    float nd_1;

    if(centerNd_0 > -0.05000000074505806f)
    {

#line 752
        float3 dir_5;


        if(nd_0 < 0.019999999552965164f)
        {
            float3 dir_6 = normalize(dir_4 + h_3.normal_0 * float3((0.019999999552965164f - nd_0)) );

#line 757
            nd_1 = dot(dir_6, h_3.normal_0);

#line 757
            dir_5 = dir_6;

#line 755
        }
        else
        {

#line 755
            nd_1 = nd_0;

#line 755
            dir_5 = dir_4;

#line 755
        }

#line 760
        float3 rayOrg_0 = h_3.worldPos_0 + h_3.normal_0 * float3(max(_S182 * 0.019999999552965164f, 0.0024999999441206455f)) ;
        uint seed_3 = probeIdx_1 * 1973U + tid_0 * 97U + frameIdx_0 * 9277U + 26699U;


        if(useSS_0)
        {

#line 764
            useSS_0 = nd_1 > 0.11999999731779099f;

#line 764
        }
        else
        {

#line 764
            useSS_0 = false;

#line 764
        }

#line 764
        bool hitSS_0;

#line 764
        if(useSS_0)
        {

#line 764
            bool _S190 = screenSpaceTrace_0(rayOrg_0, dir_5, _S179, _S180, aspect_2, _S177, _S182, bn_0.x, &rad_1, &hitT_1, &kernelContext_16);

#line 764
            hitSS_0 = _S190;

#line 764
        }
        else
        {

#line 764
            hitSS_0 = false;

#line 764
        }

#line 769
        if(!hitSS_0)
        {

#line 769
            float3 _S191 = traceRtProbeRay_0(rayOrg_0, dir_5, 1.00000001504746622e+30f, camOrg_5, _S182, useCache_0, seed_3, &hitT_1, &kernelContext_16);

            rad_1 = _S191;

#line 769
        }

#line 775
        rad_1 = clampFirefly_0(max(rad_1, _S189), _S183 * 2.0f);

#line 752
    }
    else
    {

#line 752
        nd_1 = nd_0;

#line 752
    }

#line 778
    (&kernelContext_16)->rcProbeRadianceOut_0.write(float4(rad_1, hitT_1),dstCoord_0);



    float wCos_0 = max(nd_1, 0.0f) * rcOctCellSolidAngle_0(cellCenterUv_0);

#line 782
    array<float3, int(64)> threadgroup* _S192 = (&kernelContext_16)->gsIrrSum_0;
    (*_S192)[tid_0] = rad_1 * float3(wCos_0) ;

#line 783
    array<float, int(64)> threadgroup* _S193 = (&kernelContext_16)->gsIrrW_0;
    (*_S193)[tid_0] = wCos_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 785
    uint s_4 = 32U;

    for(;;)
    {

#line 787
        if(s_4 > 0U)
        {
        }
        else
        {

#line 787
            break;
        }
        if(tid_0 < s_4)
        {
            uint _S194 = tid_0 + s_4;

#line 791
            (*_S192)[tid_0] = (*_S192)[tid_0] + (*(&kernelContext_16)->gsIrrSum_0)[_S194];
            (*_S193)[tid_0] = (*_S193)[tid_0] + (*(&kernelContext_16)->gsIrrW_0)[_S194];

#line 789
        }

#line 794
        threadgroup_barrier(mem_flags::mem_threadgroup);

#line 787
        s_4 = s_4 >> 1U;

#line 787
    }

#line 797
    if(tid_0 == 0U)
    {

#line 797
        useSS_0 = useCache_0;

#line 797
    }
    else
    {

#line 797
        useSS_0 = false;

#line 797
    }

#line 797
    if(useSS_0)
    {

#line 797
        useSS_0 = ((*(&kernelContext_16)->gsIrrW_0)[int(0)]) > 9.9999997473787516e-06f;

#line 797
    }
    else
    {

#line 797
        useSS_0 = false;

#line 797
    }

#line 797
    if(useSS_0)
    {

#line 797
        hashDeposit_0(h_3.worldPos_0, h_3.normal_0, camOrg_5, _S182, (*(&kernelContext_16)->gsIrrSum_0)[int(0)] / float3((*(&kernelContext_16)->gsIrrW_0)[int(0)]) , &kernelContext_16);

#line 797
    }

#line 802
    return;
}

