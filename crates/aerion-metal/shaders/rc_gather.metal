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


#line 46 "shaders/aerion/rc_gather.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::sample> curGuide_0;
    texture2d<float, access::read_write> texSpecOut_0;
    texture2d<float, access::read_write> texIndirectOut_0;
    float device* albedoDepth_0;
    float device* materials_0;
    uint device* lights_0;
    uint device* rcParams_0;
    texture2d<uint, access::sample> rcTileAdaptive_0;
    uint device* rcProbeHeaders_0;
    float device* rcProbeSh_0;
    uint device* hashKeys_0;
    uint device* hashAccum_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* envPixels_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* emitCdf_0;
    float device* emitters_0;
    float device* hashRadiance_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
};


#line 48
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 48
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 183
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 185
    float _S2 = pf_0(17U, kernelContext_1);

#line 185
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 186
    float _S4 = pf_0(18U, kernelContext_1);

#line 186
    float v_0 = (_S3 + _S4) * t_0;

#line 186
    float3 _S5;
    if(isOrtho_0)
    {

#line 187
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 187
    }
    else
    {

#line 187
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 187
    }

#line 187
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 188
        _S5 = float3(u_0, v_0, 0.0f);

#line 188
    }
    else
    {

#line 188
        _S5 = float3(0.0f) ;

#line 188
    }
    thread float3 worldDir_0;

#line 189
    uint r_0 = 0U;
    for(;;)
    {

#line 190
        if(r_0 < 3U)
        {
        }
        else
        {

#line 190
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 192
        uint _S6 = r_0;

#line 192
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 193
        uint _S9 = o_0 + 1U;

#line 193
        float _S10 = pf_0(_S9, kernelContext_1);

#line 193
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 193
        uint _S12 = o_0 + 2U;

#line 193
        float _S13 = pf_0(_S12, kernelContext_1);

#line 193
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 193
        uint _S14 = r_0;

#line 193
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 194
        float _S17 = pf_0(_S9, kernelContext_1);

#line 194
        float _S18 = _S16 + _S17 * _S5.y;

#line 194
        float _S19 = pf_0(_S12, kernelContext_1);

#line 194
        float _S20 = _S18 + _S19 * _S5.z;

#line 194
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 194
        (*org_0)[_S14] = _S20 + _S21;

#line 190
        r_0 = r_0 + 1U;

#line 190
    }

#line 196
    return normalize(worldDir_0);
}


#line 125
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 129
        return 1.0f;
    }

#line 130
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S22 = eta_0 * cost_0;

#line 131
    float rs_0 = (cosi_0 - _S22) / (cosi_0 + _S22);
    float _S23 = eta_0 * cosi_0;

#line 132
    float rp_0 = (_S23 - cost_0) / (_S23 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 52
float albedoAt_0(uint i_1, KernelContext_0 thread* kernelContext_2)
{

#line 52
    return (as_type<float>((kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 20U + i_1])));
}


#line 104
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_3)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 31.0f;
    float y_0 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S24 = min(uint(x_0), 30U);
    uint _S25 = min(uint(y_0), 30U);
    float fx_0 = x_0 - float(_S24);
    float fy_0 = y_0 - float(_S25);
    uint o_1 = _S25 * 32U + _S24;

#line 112
    float _S26 = albedoAt_0(o_1, kernelContext_3);

#line 112
    float _S27 = albedoAt_0(o_1 + 1U, kernelContext_3);
    float a_0 = mix(_S26, _S27, fx_0);
    uint _S28 = o_1 + 32U;

#line 114
    float _S29 = albedoAt_0(_S28, kernelContext_3);

#line 114
    float _S30 = albedoAt_0(_S28 + 1U, kernelContext_3);
    return mix(a_0, mix(_S29, _S30, fx_0), fy_0);
}


#line 207 "shaders/include/rc_common.slang"
float rcIgn_0(float2 p_0)
{
    return fract(52.982917785644531f * fract(dot(p_0, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 rcBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_0 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_0 * 5.5882377624511719f, f_0 * 1.6180340051651001f);
    float _S31 = float(dim_0);

    float n_0 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(rcIgn_0(fp_0 + float2(_S31 * 17.0f, _S31 * 31.0f)) + n_0 * 0.75487768650054932f), fract(rcIgn_0(fp_0 + float2(_S31 * 43.0f + 11.0f, _S31 * 23.0f + 7.0f)) + n_0 * 0.56984031200408936f));
}


#line 55
float3 rcOctDecode_0(float2 uv_0)
{
    float2 f_1 = uv_0 * float2(2.0f)  - float2(1.0f) ;
    float _S32 = f_1.x;

#line 58
    float _S33 = f_1.y;

#line 58
    float _S34 = 1.0f - abs(_S32) - abs(_S33);

#line 58
    thread float3 n_1 = float3(_S32, _S33, _S34);
    float t_1 = saturate(- _S34);
    float2 _S35 = float2(_S32, _S33);

#line 60
    float _S36;

#line 60
    if(_S32 >= 0.0f)
    {

#line 60
        _S36 = - t_1;

#line 60
    }
    else
    {

#line 60
        _S36 = t_1;

#line 60
    }

#line 60
    float _S37;

#line 60
    if((n_1.y) >= 0.0f)
    {

#line 60
        _S37 = - t_1;

#line 60
    }
    else
    {

#line 60
        _S37 = t_1;

#line 60
    }

#line 60
    n_1.xy = _S35 + float2(_S36, _S37);
    return normalize(n_1);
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
    uint o_2 = idx_0 * 8U;
    thread RcProbeHeader_0 h_1;
    (&h_1)->worldPos_0 = float3((as_type<float>((buf_0[o_2]))), (as_type<float>((buf_0[o_2 + 1U]))), (as_type<float>((buf_0[o_2 + 2U]))));
    (&h_1)->depth_0 = (as_type<float>((buf_0[o_2 + 3U])));
    (&h_1)->normal_0 = rcUnpackOct16x2_0(buf_0[o_2 + 4U]);
    uint px_2 = buf_0[o_2 + 5U];
    (&h_1)->pixel_0 = uint2(px_2 & 65535U, px_2 >> 16U);
    uint im_0 = buf_0[o_2 + 6U];
    (&h_1)->instId_0 = im_0 & 65535U;
    (&h_1)->matId_0 = im_0 >> 16U;
    (&h_1)->flags_0 = buf_0[o_2 + 7U];
    return h_1;
}


#line 143
void rcSh9Basis_0(float3 d_0, array<float, int(9)> thread* y_1)
{
    (*y_1)[int(0)] = 0.28209477663040161f;
    float _S38 = d_0.y;

#line 146
    (*y_1)[int(1)] = 0.48860251903533936f * _S38;
    float _S39 = d_0.z;

#line 147
    (*y_1)[int(2)] = 0.48860251903533936f * _S39;
    float _S40 = d_0.x;

#line 148
    (*y_1)[int(3)] = 0.48860251903533936f * _S40;
    float _S41 = 1.0925484895706177f * _S40;

#line 149
    (*y_1)[int(4)] = _S41 * _S38;
    (*y_1)[int(5)] = 1.0925484895706177f * _S38 * _S39;
    (*y_1)[int(6)] = 0.31539157032966614f * (3.0f * _S39 * _S39 - 1.0f);
    (*y_1)[int(7)] = _S41 * _S39;
    (*y_1)[int(8)] = 0.54627424478530884f * (_S40 * _S40 - _S38 * _S38);
    return;
}


float3 rcEvalSh9Irradiance_0(float device* shBuf_0, uint probeIdx_0, float3 n_2)
{
    uint _S42 = probeIdx_0 * 32U;
    thread array<float, int(9)> y_2;
    rcSh9Basis_0(n_2, &y_2);

    thread array<float, int(9)> w_1;
    w_1[int(0)] = y_2[int(0)];
    w_1[int(1)] = y_2[int(1)] * 0.66666668653488159f;
    w_1[int(2)] = y_2[int(2)] * 0.66666668653488159f;
    w_1[int(3)] = y_2[int(3)] * 0.66666668653488159f;
    w_1[int(4)] = y_2[int(4)] * 0.25f;
    w_1[int(5)] = y_2[int(5)] * 0.25f;
    w_1[int(6)] = y_2[int(6)] * 0.25f;
    w_1[int(7)] = y_2[int(7)] * 0.25f;
    w_1[int(8)] = y_2[int(8)] * 0.25f;

    float3 _S43 = float3(0.0f) ;

#line 175
    uint k_0 = 0U;

#line 175
    float3 sum_0 = _S43;
    for(;;)
    {

#line 176
        if(k_0 < 9U)
        {
        }
        else
        {

#line 176
            break;
        }
        uint _S44 = _S42 + 3U * k_0;
        float3 sum_1 = sum_0 + float3(shBuf_0[_S44], shBuf_0[_S44 + 1U], shBuf_0[_S44 + 2U]) * float3(w_1[k_0]) ;

#line 176
        k_0 = k_0 + 1U;

#line 176
        sum_0 = sum_1;

#line 176
    }

#line 181
    return max(sum_0, _S43);
}

float3 rcLoadBentNormal_0(float device* shBuf_1, uint probeIdx_1)
{
    uint o_3 = probeIdx_1 * 32U + 27U;
    return float3(shBuf_1[o_3], shBuf_1[o_3 + 1U], shBuf_1[o_3 + 2U]);
}


#line 49 "shaders/aerion/rc_gather.slang"
float lum_0(float3 c_0)
{

#line 49
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 228
float3 clampFirefly_0(float3 c_1, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 231
        return c_1;
    }

#line 232
    float l_0 = lum_0(c_1);

#line 232
    float3 _S45;
    if(l_0 > maxRad_0)
    {

#line 233
        _S45 = c_1 * float3((maxRad_0 / l_0)) ;

#line 233
    }
    else
    {

#line 233
        _S45 = c_1;

#line 233
    }

#line 233
    return _S45;
}


#line 200 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_1)
{
    uint state_0 = v_1 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 325 "shaders/aerion/rc_gather.slang"
uint hashCell_0(float3 pos_0, float3 n_3, float3 camOrg_0, float baseCell_0, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_0 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S46 = int3(floor(pos_0 / float3(max(baseCell_0 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_3);
    float _S47 = an_0.x;

#line 333
    float _S48 = an_0.y;

#line 333
    bool _S49;

#line 333
    if(_S47 >= _S48)
    {

#line 333
        _S49 = _S47 >= (an_0.z);

#line 333
    }
    else
    {

#line 333
        _S49 = false;

#line 333
    }

#line 333
    uint nq_0;

#line 333
    if(_S49)
    {

#line 333
        if((n_3.x) >= 0.0f)
        {

#line 333
            nq_0 = 0U;

#line 333
        }
        else
        {

#line 333
            nq_0 = 1U;

#line 333
        }

#line 333
    }
    else
    {

#line 334
        if(_S48 >= (an_0.z))
        {

#line 334
            if((n_3.y) >= 0.0f)
            {

#line 334
                nq_0 = 2U;

#line 334
            }
            else
            {

#line 334
                nq_0 = 3U;

#line 334
            }

#line 334
        }
        else
        {

#line 335
            if((n_3.z) >= 0.0f)
            {

#line 335
                nq_0 = 4U;

#line 335
            }
            else
            {

#line 335
                nq_0 = 5U;

#line 335
            }

#line 334
        }

#line 333
    }


    uint _S50 = (as_type<uint>((_S46.x)));

#line 336
    uint _S51 = (as_type<uint>((_S46.y)));

#line 336
    uint _S52 = (as_type<uint>((_S46.z)));

#line 336
    uint h1_0 = rcPcg_0(((((_S50 * 73856093U) ^ (_S51 * 19349663U)) ^ (_S52 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S50 * 2246822519U + _S51 * 3266489917U + _S52 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 370
void hashDeposit_0(float3 pos_1, float3 n_4, float3 camOrg_1, float baseCell_1, float3 rad_0, KernelContext_0 thread* kernelContext_4)
{

    float3 _S53 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_1;
    uint _S54 = hashCell_0(pos_1, n_4, camOrg_1, baseCell_1, &sig_1);

#line 375
    uint probe_0 = 0U;
    for(;;)
    {

#line 376
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 376
            break;
        }
        uint idx_1 = (_S54 + probe_0) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_4->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_1, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 380
        bool _S55;
        if(prev_0 == 0U)
        {

#line 381
            _S55 = true;

#line 381
        }
        else
        {

#line 381
            _S55 = prev_0 == sig_1;

#line 381
        }

#line 381
        if(_S55)
        {

            uint _S56 = 4U * idx_1;

#line 384
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_4->hashAccum_0+(_S56 + 3U))), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S57 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_4->hashAccum_0+_S56)), uint(_S53.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S58 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_4->hashAccum_0+(_S56 + 1U))), uint(_S53.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S59 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_4->hashAccum_0+(_S56 + 2U))), uint(_S53.z * 1024.0f + 0.5f), memory_order_relaxed);

#line 385
            }

#line 391
            return;
        }

#line 376
        probe_0 = probe_0 + 1U;

#line 376
    }

#line 394
    return;
}


#line 247
float evalMicroGtao_0(uint2 px_3, uint w_2, uint h_2, float3 p_1, float3 n_5, float z_0, float3 camOrg_2, float tanHalf_0, float aspect_1, float aoRadius_0, float aoStrength_0, uint frameIdx_0, KernelContext_0 thread* kernelContext_5)
{
    float _S60 = min(aoRadius_0, 0.34999999403953552f);

#line 249
    bool _S61;
    if(_S60 <= 0.0010000000474974513f)
    {

#line 250
        _S61 = true;

#line 250
    }
    else
    {

#line 250
        _S61 = aoStrength_0 <= 0.0010000000474974513f;

#line 250
    }

#line 250
    if(_S61)
    {

#line 250
        _S61 = true;

#line 250
    }
    else
    {

#line 250
        _S61 = z_0 <= 9.9999997473787516e-05f;

#line 250
    }

#line 250
    if(_S61)
    {

#line 251
        return 1.0f;
    }

#line 252
    float _S62 = float(h_2);

#line 252
    float _S63 = clamp(_S60 * _S62 / max(2.0f * z_0 * tanHalf_0, 0.0010000000474974513f), 1.5f, 16.0f);
    float2 _S64 = rcBlueNoise2_0(px_3, frameIdx_0, 2U);
    float _S65 = float(w_2);

#line 254
    float invW_0 = 1.0f / _S65;
    float invH_0 = 1.0f / _S62;

#line 255
    float _S66 = pf_0(21U, kernelContext_5);

#line 255
    float _S67 = pf_0(25U, kernelContext_5);

#line 255
    float _S68 = pf_0(29U, kernelContext_5);
    float3 _S69 = float3(_S66, _S67, _S68) * float3((2.0f * invW_0 * aspect_1 * tanHalf_0)) ;

#line 256
    float _S70 = pf_0(22U, kernelContext_5);

#line 256
    float _S71 = pf_0(26U, kernelContext_5);

#line 256
    float _S72 = pf_0(30U, kernelContext_5);
    float3 _S73 = float3(_S70, _S71, _S72) * float3((-2.0f * invH_0 * tanHalf_0)) ;

#line 257
    float _S74 = pf_0(21U, kernelContext_5);

#line 257
    float _S75 = pf_0(25U, kernelContext_5);

#line 257
    float _S76 = pf_0(29U, kernelContext_5);
    float3 _S77 = float3(_S74, _S75, _S76);

#line 258
    float _S78 = pf_0(17U, kernelContext_5);

#line 258
    float3 _S79 = _S77 * float3(((-1.0f + _S78) * aspect_1 * tanHalf_0)) ;

#line 258
    float _S80 = pf_0(22U, kernelContext_5);

#line 258
    float _S81 = pf_0(26U, kernelContext_5);

#line 258
    float _S82 = pf_0(30U, kernelContext_5);
    float3 _S83 = float3(_S80, _S81, _S82);

#line 259
    float _S84 = pf_0(18U, kernelContext_5);

#line 259
    float3 _S85 = _S79 + _S83 * float3(((1.0f + _S84) * tanHalf_0)) ;

#line 259
    float _S86 = pf_0(23U, kernelContext_5);

#line 259
    float _S87 = pf_0(27U, kernelContext_5);

#line 259
    float _S88 = pf_0(31U, kernelContext_5);
    float3 _S89 = _S85 - float3(_S86, _S87, _S88);

#line 260
    uint s_0 = 0U;

#line 260
    float occSum_0 = 0.0f;

    for(;;)
    {

#line 262
        if(s_0 < 2U)
        {
        }
        else
        {

#line 262
            break;
        }
        float ang_0 = (float(s_0) + _S64.x) * 1.5707963705062866f;
        float2 _S90 = float2(cos(ang_0), sin(ang_0));

#line 265
        float hPos_0 = 0.0f;

#line 265
        float hNeg_0 = 0.0f;

#line 265
        int side_0 = int(-1);


        for(;;)
        {

#line 268
            if(side_0 <= int(1))
            {
            }
            else
            {

#line 268
                break;
            }

#line 268
            float best_0 = 0.0f;

#line 268
            uint st_0 = 0U;



            for(;;)
            {

#line 272
                if(st_0 < 3U)
                {
                }
                else
                {

#line 272
                    break;
                }

#line 272
                float _S91;

                if(st_0 == 0U)
                {

#line 274
                    _S91 = 0.25f;

#line 274
                }
                else
                {

#line 274
                    if(st_0 == 1U)
                    {

#line 274
                        _S91 = 0.57999998331069946f;

#line 274
                    }
                    else
                    {

#line 274
                        _S91 = 1.0f;

#line 274
                    }

#line 274
                }
                float2 sp_0 = float2(px_3) + float2(0.5f)  + _S90 * float2((float(side_0) * _S63 * (_S91 * (0.64999997615814209f + 0.34999999403953552f * _S64.y)))) ;
                float _S92 = sp_0.x;

#line 276
                if(_S92 < 0.0f)
                {

#line 276
                    _S61 = true;

#line 276
                }
                else
                {

#line 276
                    _S61 = _S92 >= _S65;

#line 276
                }

#line 276
                bool _S93;

#line 276
                if(_S61)
                {

#line 276
                    _S93 = true;

#line 276
                }
                else
                {

#line 276
                    _S93 = (sp_0.y) < 0.0f;

#line 276
                }

#line 276
                bool _S94;

#line 276
                if(_S93)
                {

#line 276
                    _S94 = true;

#line 276
                }
                else
                {

#line 276
                    _S94 = (sp_0.y) >= _S62;

#line 276
                }

#line 276
                if(_S94)
                {

#line 277
                    st_0 = st_0 + 1U;

#line 272
                    continue;
                }

#line 278
                int2 _S95 = int2(sp_0);
                int3 _S96 = int3(_S95, int(0));

#line 279
                float sz_0 = ((kernelContext_5->curGuide_0).read(vec<uint,2>(((_S96)).xy), uint(((_S96)).z))).w;
                if(sz_0 <= 0.0f)
                {

#line 281
                    st_0 = st_0 + 1U;

#line 272
                    continue;
                }

#line 283
                float3 d_1 = camOrg_2 + (_S89 + float3((float(_S95.x) + 0.5f))  * _S69 + float3((float(_S95.y) + 0.5f))  * _S73) * float3(sz_0)  - p_1;
                float d2_0 = dot(d_1, d_1);

#line 284
                bool _S97;
                if(d2_0 < 9.99999997475242708e-07f)
                {

#line 285
                    _S97 = true;

#line 285
                }
                else
                {

#line 285
                    _S97 = d2_0 > (_S60 * _S60);

#line 285
                }

#line 285
                if(_S97)
                {

#line 286
                    st_0 = st_0 + 1U;

#line 272
                    continue;
                }

#line 272
                best_0 = max(best_0, saturate(dot(d_1, n_5) * rsqrt(d2_0) - 0.11999999731779099f) * saturate(1.0f - d2_0 / (_S60 * _S60)));

#line 272
                st_0 = st_0 + 1U;

#line 272
            }

#line 291
            if(side_0 > int(0))
            {

#line 291
                hPos_0 = best_0;

#line 291
            }
            else
            {

#line 291
                hNeg_0 = best_0;

#line 291
            }

#line 268
            side_0 = side_0 + int(2);

#line 268
        }

#line 293
        float occSum_1 = occSum_0 + (hPos_0 + hNeg_0);

#line 262
        s_0 = s_0 + 1U;

#line 262
        occSum_0 = occSum_1;

#line 262
    }

#line 295
    return pow(saturate(1.0f - occSum_0 * 0.2199999988079071f), aoStrength_0);
}


#line 236
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S98 = float3(ao_0) ;
    return clamp(max(_S98, ((_S98 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S98 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S98), float3(0.0f) , float3(1.0f) );
}


#line 95
void basis_0(float3 n_6, float3 thread* t_2, float3 thread* b_0)
{
    float _S99 = n_6.z;

#line 97
    float s_1;

#line 97
    if(_S99 >= 0.0f)
    {

#line 97
        s_1 = 1.0f;

#line 97
    }
    else
    {

#line 97
        s_1 = -1.0f;

#line 97
    }
    float a_1 = -1.0f / (s_1 + _S99);
    float _S100 = n_6.x;

#line 99
    float _S101 = n_6.y;

#line 99
    float k_1 = _S100 * _S101 * a_1;
    *t_2 = float3(1.0f + s_1 * _S100 * _S100 * a_1, s_1 * k_1, - s_1 * _S100);
    *b_0 = float3(k_1, s_1 + _S101 * _S101 * a_1, - _S101);
    return;
}


#line 143
float3 sampleVndfWorld_0(float3 wo_0, float3 n_7, float alpha_1, float u1_0, float u2_0)
{
    thread float3 t_3;

#line 145
    thread float3 b_1;
    basis_0(n_7, &t_3, &b_1);

    float3 vh_0 = normalize(float3(alpha_1 * dot(wo_0, t_3), alpha_1 * dot(wo_0, b_1), max(dot(wo_0, n_7), 9.9999997473787516e-05f)));
    float _S102 = vh_0.x;

#line 149
    float _S103 = vh_0.y;

#line 149
    float lensq_0 = _S102 * _S102 + _S103 * _S103;

#line 149
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 150
        t1_0 = float3(- _S103, _S102, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 150
    }
    else
    {

#line 150
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 150
    }

    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_0 = 6.2831854820251465f * u2_0;
    float a_2 = r_1 * cos(phi_0);

    float s_2 = 0.5f * (1.0f + vh_0.z);
    float _S104 = 1.0f - a_2 * a_2;

#line 157
    float bs_0 = (1.0f - s_2) * sqrt(max(_S104, 0.0f)) + s_2 * (r_1 * sin(phi_0));
    float3 nh_0 = float3(a_2)  * t1_0 + float3(bs_0)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S104 - bs_0 * bs_0)))  * vh_0;
    float3 hL_0 = normalize(float3(alpha_1 * nh_0.x, alpha_1 * nh_0.y, max(0.0f, nh_0.z)));
    return normalize(t_3 * float3(hL_0.x)  + b_1 * float3(hL_0.y)  + n_7 * float3(hL_0.z) );
}


#line 199
float3 envRadiance_0(float3 dir_0, KernelContext_0 thread* kernelContext_6)
{
    uint ew_0 = kernelContext_6->params_0[7U];
    uint eh_0 = kernelContext_6->params_0[8U];

#line 202
    bool _S105;
    if(ew_0 == 0U)
    {

#line 203
        _S105 = true;

#line 203
    }
    else
    {

#line 203
        _S105 = eh_0 == 0U;

#line 203
    }

#line 203
    if(_S105)
    {

#line 204
        return float3(0.0f) ;
    }

    float fx_1 = fract(atan2(dir_0.z, dir_0.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S106 = eh_0 - 1U;

#line 208
    float fy_1 = clamp(acos(clamp(dir_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S106));
    int x0_0 = int(floor(fx_1));
    int y0_0 = int(floor(fy_1));
    float tx_0 = fx_1 - float(x0_0);
    float ty_0 = fy_1 - float(y0_0);
    int _S107 = int(ew_0);

#line 213
    int _S108 = x0_0 % _S107;

#line 213
    int _S109 = (_S108 + _S107) % _S107;

#line 213
    uint ix0_0 = uint(_S109);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S110 = iy0_0 * ew_0;

#line 217
    uint o00_0 = (_S110 + ix0_0) * 3U;
    uint o10_0 = (_S110 + ix1_0) * 3U;
    uint _S111 = min(iy0_0 + 1U, _S106) * ew_0;

#line 219
    uint o01_0 = (_S111 + ix0_0) * 3U;
    uint o11_0 = (_S111 + ix1_0) * 3U;

#line 225
    float3 _S112 = float3(tx_0) ;

#line 225
    return mix(mix(float3(kernelContext_6->envPixels_0[o00_0], kernelContext_6->envPixels_0[o00_0 + 1U], kernelContext_6->envPixels_0[o00_0 + 2U]), float3(kernelContext_6->envPixels_0[o10_0], kernelContext_6->envPixels_0[o10_0 + 1U], kernelContext_6->envPixels_0[o10_0 + 2U]), _S112), mix(float3(kernelContext_6->envPixels_0[o01_0], kernelContext_6->envPixels_0[o01_0 + 1U], kernelContext_6->envPixels_0[o01_0 + 2U]), float3(kernelContext_6->envPixels_0[o11_0], kernelContext_6->envPixels_0[o11_0 + 1U], kernelContext_6->envPixels_0[o11_0 + 2U]), _S112), float3(ty_0) );
}


#line 56
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 59
InstXform_0 loadInstXform_0(uint o_4, KernelContext_0 thread* kernelContext_7)
{
    thread InstXform_0 x_1;
    (&x_1)->r0_0 = float4((as_type<float>((kernelContext_7->instances_0[o_4]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 1U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 2U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 3U]))));
    (&x_1)->r1_0 = float4((as_type<float>((kernelContext_7->instances_0[o_4 + 4U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 5U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 6U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 7U]))));
    (&x_1)->r2_0 = float4((as_type<float>((kernelContext_7->instances_0[o_4 + 8U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 9U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 10U]))), (as_type<float>((kernelContext_7->instances_0[o_4 + 11U]))));
    return x_1;
}


#line 50
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_8)
{

#line 50
    uint _S113 = 3U * v_2;

#line 50
    return float3(kernelContext_8->positions_0[_S113], kernelContext_8->positions_0[_S113 + 1U], kernelContext_8->positions_0[_S113 + 2U]);
}


#line 68
float3 xformPoint_0(const InstXform_0 thread* x_2, float3 v_3)
{
    return float3(dot(x_2->r0_0.xyz, v_3) + x_2->r0_0.w, dot(x_2->r1_0.xyz, v_3) + x_2->r1_0.w, dot(x_2->r2_0.xyz, v_3) + x_2->r2_0.w);
}


#line 51
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_9)
{

#line 51
    uint _S114 = 3U * v_4;

#line 51
    return float3(kernelContext_9->vnormals_0[_S114], kernelContext_9->vnormals_0[_S114 + 1U], kernelContext_9->vnormals_0[_S114 + 2U]);
}




struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 73
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_3)
{
    float3 r0_1 = x_3->r0_0.xyz;
    float3 r1_1 = x_3->r1_0.xyz;
    float3 r2_1 = x_3->r2_0.xyz;
    float3 c0_1 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_1);

#line 81
    float invDet_0;
    if((abs(det_0)) > 9.99999968265522539e-21f)
    {

#line 82
        invDet_0 = 1.0f / det_0;

#line 82
    }
    else
    {

#line 82
        invDet_0 = 1.0f;

#line 82
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = c0_1 * float3(invDet_0) ;
    (&nx_0)->c1_0 = c1_1 * float3(invDet_0) ;
    (&nx_0)->c2_0 = c2_1 * float3(invDet_0) ;
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_8)
{
    return normalize(nx_1->c0_0 * float3(n_8.x)  + nx_1->c1_0 * float3(n_8.y)  + nx_1->c2_0 * float3(n_8.z) );
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_2, float3 n_9)
{
    float l_1 = dot(n_9, n_9);
    if(l_1 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S115 = n_9 * float3(rsqrt(l_1)) ;
    return float3(- min(dot(d_2, _S115), 0.0f))  * _S115;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S116 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S117 = float3(b1_0) ;

#line 20
    float3 _S118 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S116 * n0_0 + _S117 * n1_0 + _S118 * n2_0, ng_0)) < 0.0f)
    {

#line 24
        s_3 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_3 = 1.0f;

#line 24
    }
    return p_2 + _S116 * terminatorLift_0(p_2 - p0_0, float3(s_3)  * n0_0) + _S117 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S118 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 176 "shaders/aerion/rc_gather.slang"
float dispersiveIor_0(float ior_0, float dispersion_0, float u_1)
{
    float lam_0 = 660.0f - 220.0f * u_1;

    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_0 * lam_0) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0010000467300415f);
}


#line 54
float hash01_0(uint seed_0)
{

#line 54
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 136
float3 schlick_0(float3 f0_0, float c_2)
{
    float m_0 = 1.0f - c_2;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 53
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_10)
{

#line 53
    return kernelContext_10->lights_0[kernelContext_10->params_0[5U] * 20U + 5888U + 2U * inst_0];
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 396 "shaders/aerion/rc_gather.slang"
float shadowSimple_0(float3 org_1, float3 dir_1, float maxT_0, KernelContext_0 thread* kernelContext_11)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
    (&ray_0)->TMax_0 = maxT_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_11->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
    bool _S119 = ((&q_0)->next());
    uint _S120 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 406
    float _S121;

#line 406
    if(_S120 == 1U)
    {

#line 406
        _S121 = 0.0f;

#line 406
    }
    else
    {

#line 406
        _S121 = 1.0f;

#line 406
    }

#line 406
    return _S121;
}


#line 298
uint sampleAlias_0(uint count_0, float u_2, KernelContext_0 thread* kernelContext_12)
{
    float s_4 = u_2 * float(count_0);
    uint _S122 = min(uint(s_4), count_0 - 1U);

    uint base_0 = 2U * _S122;

#line 303
    uint _S123;
    if((s_4 - float(_S122)) < (kernelContext_12->emitCdf_0)[base_0])
    {

#line 304
        _S123 = _S122;

#line 304
    }
    else
    {

#line 304
        _S123 = (as_type<uint>((kernelContext_12->emitCdf_0[base_0 + 1U])));

#line 304
    }

#line 304
    return _S123;
}

float emitterSpreadCos_0(float packed_1)
{

    return packed_1 - float((uint(floor(max(packed_1, 0.0f) * 0.5f)) & 7U) * 2U);
}

float areaSpreadFactor_0(float cosl_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 9.9999997473787516e-06f)
    {

#line 317
        return 1.0f;
    }

#line 318
    if(cosl_0 <= cosHalf_0)
    {

#line 319
        return 0.0f;
    }

#line 320
    float t_4 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_4 * t_4 * (3.0f - 2.0f * t_4) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 421
float3 shadeSpecDirectOnly_0(uint instIdx_0, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, bool includeEm_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 421
    float3 wi_0;

#line 421
    float dist_0;

#line 421
    bool _S124;

    float3 _S125 = float3(0.0f) ;
    float3 _S126 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 424
    uint _S127 = recvMask_0(instIdx_0, kernelContext_13);

    uint _S128 = kernelContext_13->params_0[5U];

#line 426
    uint li_0 = 0U;

#line 426
    float3 directIrr_0 = _S125;
    for(;;)
    {

#line 427
        if(li_0 < _S128)
        {
        }
        else
        {

#line 427
            break;
        }
        uint o_5 = li_0 * 20U;
        uint kind_0 = kernelContext_13->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 431
            _S124 = true;

#line 431
        }
        else
        {

#line 431
            _S124 = (kernelContext_13->lights_0[o_5 + 14U] & _S127) == 0U;

#line 431
        }

#line 431
        if(_S124)
        {

#line 432
            li_0 = li_0 + 1U;

#line 427
            continue;
        }

#line 433
        float3 col_0 = float3((as_type<float>((kernelContext_13->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 7U]))));

#line 434
        float3 liRad_0;



        if(kind_0 == 1U)
        {

#line 438
            wi_0 = - normalize(vec_0);

#line 438
            dist_0 = 1.00000001504746622e+30f;

#line 438
            liRad_0 = col_0;

#line 438
        }
        else
        {

#line 446
            float3 toL_0 = vec_0 - hitP_0;
            float _S129 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S129);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S129) ;
            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_5 + 12U]))));

#line 454
                wi_0 = liRad_1 * float3((att_0 * att_0)) ;

#line 451
            }
            else
            {

#line 451
                wi_0 = liRad_1;

#line 451
            }

#line 437
            float3 _S130 = wi_0;

#line 437
            wi_0 = wi_1;

#line 437
            dist_0 = dist_1;

#line 437
            liRad_0 = _S130;
        }

#line 458
        float c_3 = dot(hitN_0, wi_0);

#line 458
        float3 directIrr_1;
        if(c_3 > 0.0f)
        {

#line 459
            float _S131 = shadowSimple_0(_S126, wi_0, dist_0 * 0.99900001287460327f, kernelContext_13);


            if(_S131 > 0.0f)
            {

#line 462
                directIrr_1 = directIrr_0 + liRad_0 * float3((c_3 * _S131 / 3.1415927410125732f)) ;

#line 462
            }
            else
            {

#line 462
                directIrr_1 = directIrr_0;

#line 462
            }

#line 459
        }
        else
        {

#line 459
            directIrr_1 = directIrr_0;

#line 459
        }

#line 459
        directIrr_0 = directIrr_1;

#line 427
        li_0 = li_0 + 1U;

#line 427
    }

#line 466
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {
        bool _S132 = emitterCount_0 <= 4U;

#line 469
        if(_S132)
        {

#line 469
            li_0 = emitterCount_0;

#line 469
        }
        else
        {

#line 469
            li_0 = 1U;

#line 469
        }

#line 469
        uint ei_0 = 0U;
        for(;;)
        {

#line 470
            if(ei_0 < li_0)
            {
            }
            else
            {

#line 470
                break;
            }

#line 470
            uint lo_0;

            if(_S132)
            {

#line 472
                lo_0 = ei_0;

#line 472
            }
            else
            {

#line 472
                uint _S133 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), kernelContext_13);

#line 472
                lo_0 = _S133;

#line 472
            }
            uint e_0 = lo_0 * 16U;
            float3 a_3 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
            float3 b_2 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
            if(_S132)
            {

#line 479
                dist_0 = 1.0f;

#line 479
            }
            else
            {

#line 479
                dist_0 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 479
            }

            float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
            float u2_1 = hash01_0(seed_1 + 37U + ei_0 * 53U);

            float3 toL_1 = a_3 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S134 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
            float dist_2 = sqrt(_S134);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_1 = abs(dot(normalize(cross(b_2 - a_3, cTri_0 - a_3)), wi_2));
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_13->emitters_0[e_0 + 15U]);
            if(cosi_1 > 0.0f)
            {

#line 491
                _S124 = cosl_1 > 9.9999997473787516e-06f;

#line 491
            }
            else
            {

#line 491
                _S124 = false;

#line 491
            }

#line 491
            bool _S135;

#line 491
            if(_S124)
            {

#line 491
                _S135 = sp_1 > 0.0f;

#line 491
            }
            else
            {

#line 491
                _S135 = false;

#line 491
            }

#line 491
            if(_S135)
            {

#line 491
                float _S136 = shadowSimple_0(_S126, wi_2, dist_2 * 0.99900001287460327f, kernelContext_13);


                if(_S136 > 0.0f)
                {

#line 494
                    wi_0 = directIrr_0 + le_0 * float3((_S136 * area_0 * cosi_1 * cosl_1 * sp_1 / (3.1415927410125732f * _S134 * dist_0))) ;

#line 494
                }
                else
                {

#line 494
                    wi_0 = directIrr_0;

#line 494
                }

#line 494
                directIrr_0 = wi_0;

#line 491
            }

#line 470
            ei_0 = ei_0 + 1U;

#line 470
        }

#line 467
    }

#line 499
    if(includeEm_0)
    {

#line 499
        wi_0 = hitEm_0;

#line 499
    }
    else
    {

#line 499
        wi_0 = _S125;

#line 499
    }

#line 499
    return wi_0 + float3((1.0f - hitMetal_0))  * hitAlb_0 * directIrr_0;
}


#line 344
bool hashQuery_0(float3 pos_2, float3 n_10, float3 camOrg_3, float baseCell_2, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_14)
{
    thread uint sig_2;
    uint _S137 = hashCell_0(pos_2, n_10, camOrg_3, baseCell_2, &sig_2);

#line 347
    uint probe_1 = 0U;
    for(;;)
    {

#line 348
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 348
            break;
        }
        uint idx_2 = (_S137 + probe_1) & 262143U;
        uint device* _S138 = kernelContext_14->hashKeys_0+idx_2;

#line 351
        uint k_2 = *_S138;
        if((*_S138) == sig_2)
        {
            uint _S139 = 4U * idx_2;
            if(kernelContext_14->hashRadiance_0[_S139 + 3U] > 0.05000000074505806f)
            {
                *outRad_0 = float3(kernelContext_14->hashRadiance_0[_S139], kernelContext_14->hashRadiance_0[_S139 + 1U], kernelContext_14->hashRadiance_0[_S139 + 2U]);
                return true;
            }
            *outRad_0 = float3(0.0f) ;
            return false;
        }
        if(k_2 == 0U)
        {

#line 364
            break;
        }

#line 348
        probe_1 = probe_1 + 1U;

#line 348
    }

#line 366
    *outRad_0 = float3(0.0f) ;
    return false;
}


#line 409
float3 cosineHemisphere_0(float u1_1, float u2_2, float3 n_11)
{
    float r_2 = sqrt(max(u1_1, 0.0f));
    float phi_1 = 6.2831854820251465f * u2_2;
    float x_4 = r_2 * cos(phi_1);
    float y_3 = r_2 * sin(phi_1);
    float z_1 = sqrt(max(1.0f - u1_1, 0.0f));
    thread float3 t_5;

#line 416
    thread float3 b_3;
    basis_0(n_11, &t_5, &b_3);
    return normalize(t_5 * float3(x_4)  + b_3 * float3(y_3)  + n_11 * float3(z_1) );
}


#line 502
float3 shadeSpecOpaqueHit_0(uint instIdx_1, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, bool includeEm_1, float3 camOrg_4, float baseCell_3, bool useCache_0, uint seed_2, KernelContext_0 thread* kernelContext_15)
{

#line 502
    float3 _S140 = shadeSpecDirectOnly_0(instIdx_1, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, includeEm_1, seed_2, kernelContext_15);


    float3 _S141 = float3(0.0f) ;

#line 505
    thread float3 cached_0 = _S141;

#line 505
    bool cacheHit_0;
    if(useCache_0)
    {

#line 506
        bool _S142 = hashQuery_0(hitP_1, hitN_1, camOrg_4, baseCell_3, &cached_0, kernelContext_15);

#line 506
        cacheHit_0 = _S142;

#line 506
    }
    else
    {

#line 506
        cacheHit_0 = false;

#line 506
    }


    bool _S143 = !cacheHit_0;

#line 509
    if(_S143)
    {

#line 509
        cacheHit_0 = true;

#line 509
    }
    else
    {

#line 509
        cacheHit_0 = (hash01_0(seed_2 + 131U)) < 0.25f;

#line 509
    }

#line 509
    if(cacheHit_0)
    {
        float3 bDir_0 = cosineHemisphere_0(hash01_0(seed_2 + 137U), hash01_0(seed_2 + 149U), hitN_1);
        thread RayDesc_0 br_0;
        (&br_0)->Origin_0 = hitP_1 + nOut_1 * float3(max(baseCell_3 * 0.019999999552965164f, 0.0020000000949949026f)) ;
        (&br_0)->Direction_0 = bDir_0;
        (&br_0)->TMin_0 = 0.0010000000474974513f;
        (&br_0)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> bq_0;
        (&bq_0)->reset({ (br_0.Origin_0), (br_0.Direction_0), (br_0.TMin_0), (br_0.TMax_0) }, (kernelContext_15->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S144 = ((&bq_0)->next());

        uint _S145 = (_slang_committed_intersection_type_to_uint((&bq_0)->get_committed_intersection_type()));

#line 521
        float3 fresh_0;

#line 521
        if(_S145 != 1U)
        {

#line 521
            bool hasEnv_0;

            if(kernelContext_15->params_0[7U] > 0U)
            {

#line 523
                hasEnv_0 = kernelContext_15->params_0[8U] > 0U;

#line 523
            }
            else
            {

#line 523
                hasEnv_0 = false;

#line 523
            }
            if(hasEnv_0)
            {

#line 524
                float3 _S146 = envRadiance_0(bDir_0, kernelContext_15);

#line 524
                fresh_0 = _S146;

#line 524
            }
            else
            {

#line 524
                float _S147 = pf_0(14U, kernelContext_15);

#line 524
                float _S148 = pf_0(15U, kernelContext_15);

#line 524
                float _S149 = pf_0(16U, kernelContext_15);

#line 524
                fresh_0 = float3(_S147, _S148, _S149);

#line 524
            }

#line 521
        }
        else
        {

#line 528
            uint bi_0 = ((&bq_0)->get_committed_instance_id());
            uint bp_0 = ((&bq_0)->get_committed_primitive_id());
            float2 bb_0 = ((&bq_0)->get_committed_triangle_barycentric_coord());
            uint binst_0 = bi_0 * 16U;
            uint bvo_0 = kernelContext_15->instances_0[binst_0];
            uint btri_0 = kernelContext_15->instances_0[binst_0 + 1U] + 3U * bp_0;
            uint bmi_0 = kernelContext_15->instances_0[binst_0 + 2U] * 44U;
            uint bi0_0 = kernelContext_15->indices_0[btri_0] + bvo_0;
            uint bi1_0 = kernelContext_15->indices_0[btri_0 + 1U] + bvo_0;
            uint bi2_0 = kernelContext_15->indices_0[btri_0 + 2U] + bvo_0;

#line 537
            InstXform_0 _S150 = loadInstXform_0(binst_0 + 4U, kernelContext_15);

#line 537
            float3 _S151 = vertexPos_0(bi0_0, kernelContext_15);

#line 537
            thread InstXform_0 _S152 = _S150;

#line 537
            float3 _S153 = xformPoint_0(&_S152, _S151);

#line 537
            float3 _S154 = vertexPos_0(bi1_0, kernelContext_15);

#line 537
            thread InstXform_0 _S155 = _S150;

#line 537
            float3 _S156 = xformPoint_0(&_S155, _S154);

#line 537
            float3 _S157 = vertexPos_0(bi2_0, kernelContext_15);

#line 537
            thread InstXform_0 _S158 = _S150;

#line 537
            float3 _S159 = xformPoint_0(&_S158, _S157);

#line 542
            float _S160 = bb_0.x;

#line 542
            float _S161 = bb_0.y;

#line 542
            float3 bHitP_0 = float3((1.0f - _S160 - _S161))  * _S153 + float3(_S160)  * _S156 + float3(_S161)  * _S159;
            float3 bng_0 = normalize(cross(_S156 - _S153, _S159 - _S153));
            if((dot(bng_0, bDir_0)) <= 0.0f)
            {

#line 544
                fresh_0 = bng_0;

#line 544
            }
            else
            {

#line 544
                fresh_0 = - bng_0;

#line 544
            }
            float3 bAlb_0 = float3(kernelContext_15->materials_0[bmi_0], kernelContext_15->materials_0[bmi_0 + 1U], kernelContext_15->materials_0[bmi_0 + 2U]);
            float3 bEm_0 = float3(kernelContext_15->materials_0[bmi_0 + 3U], kernelContext_15->materials_0[bmi_0 + 4U], kernelContext_15->materials_0[bmi_0 + 5U]);
            float bMet_0 = kernelContext_15->materials_0[bmi_0 + 6U];
            thread float3 bCached_0 = _S141;
            if(useCache_0)
            {

#line 549
                bool _S162 = hashQuery_0(bHitP_0, fresh_0, camOrg_4, baseCell_3, &bCached_0, kernelContext_15);

#line 549
            }

#line 549
            float3 _S163 = shadeSpecDirectOnly_0(bi_0, bHitP_0, fresh_0, fresh_0, bAlb_0, bEm_0, bMet_0, false, seed_2 + 173U, kernelContext_15);

#line 549
            fresh_0 = _S163 + float3((1.0f - bMet_0))  * bAlb_0 * bCached_0;

#line 521
        }

#line 554
        if(useCache_0)
        {

#line 554
            hashDeposit_0(hitP_1, hitN_1, camOrg_4, baseCell_3, fresh_0, kernelContext_15);

#line 554
        }

        if(_S143)
        {

#line 557
            cached_0 = fresh_0;

#line 556
        }

#line 509
    }

#line 559
    return _S140 + float3((1.0f - hitMetal_1))  * hitAlb_1 * cached_0;
}


float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_5, float baseCell_4, bool useCache_1, uint seed_3, float lambda_0, bool includeEm0_0, KernelContext_0 thread* kernelContext_16)
{

#line 563
    bool incEm_0;

    if(kernelContext_16->params_0[7U] > 0U)
    {

#line 565
        incEm_0 = kernelContext_16->params_0[8U] > 0U;

#line 565
    }
    else
    {

#line 565
        incEm_0 = false;

#line 565
    }

#line 565
    float _S164 = pf_0(14U, kernelContext_16);

#line 565
    float _S165 = pf_0(15U, kernelContext_16);

#line 565
    float _S166 = pf_0(16U, kernelContext_16);
    float3 _S167 = float3(_S164, _S165, _S166);

#line 566
    float3 _S168 = curOrg_0;

#line 566
    float3 _S169 = curDir_0;

#line 566
    uint bounce_0 = 0U;

#line 566
    float3 _S170 = thr_0;

    for(;;)
    {

#line 568
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 568
            break;
        }
        if((max(_S170.x, max(_S170.y, _S170.z))) < 0.0010000000474974513f)
        {

#line 571
            return float3(0.0f) ;
        }

#line 572
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S168;
        (&ray_1)->Direction_0 = _S169;
        (&ray_1)->TMin_0 = 0.0010000000474974513f;
        (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_16->scene_0), (12U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S171 = ((&q_1)->next());
        uint _S172 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 580
        if(_S172 != 1U)
        {

#line 581
            if(incEm_0)
            {

#line 581
                float3 _S173 = envRadiance_0(_S169, kernelContext_16);

#line 581
                _S168 = _S173;

#line 581
            }
            else
            {

#line 581
                _S168 = _S167;

#line 581
            }

#line 581
            return _S170 * _S168;
        }
        uint instIdx_2 = ((&q_1)->get_committed_instance_id());
        uint prim_0 = ((&q_1)->get_committed_primitive_id());
        float2 bary_0 = ((&q_1)->get_committed_triangle_barycentric_coord());
        uint inst_1 = instIdx_2 * 16U;
        uint vo_0 = kernelContext_16->instances_0[inst_1];
        uint tri_0 = kernelContext_16->instances_0[inst_1 + 1U] + 3U * prim_0;
        uint mi_0 = kernelContext_16->instances_0[inst_1 + 2U] * 44U;
        uint i0_0 = kernelContext_16->indices_0[tri_0] + vo_0;
        uint i1_0 = kernelContext_16->indices_0[tri_0 + 1U] + vo_0;
        uint i2_0 = kernelContext_16->indices_0[tri_0 + 2U] + vo_0;

#line 592
        InstXform_0 _S174 = loadInstXform_0(inst_1 + 4U, kernelContext_16);

#line 592
        float3 _S175 = vertexPos_0(i0_0, kernelContext_16);

#line 592
        thread InstXform_0 _S176 = _S174;

#line 592
        float3 _S177 = xformPoint_0(&_S176, _S175);

#line 592
        float3 _S178 = vertexPos_0(i1_0, kernelContext_16);

#line 592
        thread InstXform_0 _S179 = _S174;

#line 592
        float3 _S180 = xformPoint_0(&_S179, _S178);

#line 592
        float3 _S181 = vertexPos_0(i2_0, kernelContext_16);

#line 592
        thread InstXform_0 _S182 = _S174;

#line 592
        float3 _S183 = xformPoint_0(&_S182, _S181);

#line 597
        float b1_1 = bary_0.x;
        float b2_1 = bary_0.y;
        float b0_0 = 1.0f - b1_1 - b2_1;

#line 599
        float3 _S184 = float3(b0_0) ;

#line 599
        float3 _S185 = float3(b1_1) ;

#line 599
        float3 _S186 = float3(b2_1) ;
        float3 hitP_2 = _S184 * _S177 + _S185 * _S180 + _S186 * _S183;
        float3 ng_1 = normalize(cross(_S180 - _S177, _S183 - _S177));
        bool outside_0 = (dot(ng_1, _S169)) <= 0.0f;

#line 602
        float3 ngFace_0;
        if(outside_0)
        {

#line 603
            ngFace_0 = ng_1;

#line 603
        }
        else
        {

#line 603
            ngFace_0 = - ng_1;

#line 603
        }

#line 603
        float3 _S187 = vertexNormal_0(i0_0, kernelContext_16);

#line 603
        float3 _S188 = vertexNormal_0(i1_0, kernelContext_16);

#line 603
        float3 _S189 = vertexNormal_0(i2_0, kernelContext_16);

#line 608
        float3 nsObj_0 = _S184 * _S187 + _S185 * _S188 + _S186 * _S189;

#line 608
        float3 nFace_0;

#line 608
        float3 hitAlb_2;

#line 608
        float3 hitP_3;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 609
            thread InstXform_0 _S190 = _S174;

#line 609
            NormalXform_0 _S191 = makeNormalXform_0(&_S190);

#line 609
            thread NormalXform_0 _S192 = _S191;

#line 609
            float3 _S193 = xformNormal_0(&_S192, _S187);

#line 609
            thread NormalXform_0 _S194 = _S191;

#line 609
            float3 _S195 = xformNormal_0(&_S194, _S188);

#line 609
            thread NormalXform_0 _S196 = _S191;

#line 609
            float3 _S197 = xformNormal_0(&_S196, _S189);

#line 615
            float3 ns_0 = normalize(_S184 * _S193 + _S185 * _S195 + _S186 * _S197);
            if((dot(ns_0, ng_1)) < 0.0f)
            {

#line 616
                nFace_0 = - ns_0;

#line 616
            }
            else
            {

#line 616
                nFace_0 = ns_0;

#line 616
            }
            if(outside_0)
            {

#line 617
                hitAlb_2 = nFace_0;

#line 617
            }
            else
            {

#line 617
                hitAlb_2 = - nFace_0;

#line 617
            }
            if(outside_0)
            {

#line 618
                hitP_3 = shadingPointOffset_0(hitP_2, _S177, _S180, _S183, _S193, _S195, _S197, b1_1, b2_1, ngFace_0);

#line 618
            }
            else
            {

#line 618
                hitP_3 = hitP_2;

#line 618
            }

#line 618
            nFace_0 = hitAlb_2;

#line 609
        }
        else
        {

#line 609
            nFace_0 = ngFace_0;

#line 609
            hitP_3 = hitP_2;

#line 609
        }

#line 621
        float3 hitAlb_3 = float3(kernelContext_16->materials_0[mi_0], kernelContext_16->materials_0[mi_0 + 1U], kernelContext_16->materials_0[mi_0 + 2U]);
        float3 hitEm_2 = float3(kernelContext_16->materials_0[mi_0 + 3U], kernelContext_16->materials_0[mi_0 + 4U], kernelContext_16->materials_0[mi_0 + 5U]);
        float hitMetal_2 = kernelContext_16->materials_0[mi_0 + 6U];
        float hitRough_0 = kernelContext_16->materials_0[mi_0 + 7U];
        uint texBase_0 = uint(kernelContext_16->materials_0[mi_0 + 10U]);
        uint texMR_0 = uint(kernelContext_16->materials_0[mi_0 + 11U]);
        uint texEm_0 = uint(kernelContext_16->materials_0[mi_0 + 12U]);
        bool _S198 = texBase_0 > 0U;

#line 628
        bool _S199;

#line 628
        if(_S198)
        {

#line 628
            _S199 = true;

#line 628
        }
        else
        {

#line 628
            _S199 = texMR_0 > 0U;

#line 628
        }

#line 628
        bool _S200;

#line 628
        if(_S199)
        {

#line 628
            _S200 = true;

#line 628
        }
        else
        {

#line 628
            _S200 = texEm_0 > 0U;

#line 628
        }

#line 628
        float3 hitEm_3;

#line 628
        float hitMetal_3;

#line 628
        float hitRough_1;

#line 628
        if(_S200)
        {
            uint _S201 = 8U * i0_0;
            uint _S202 = 8U * i1_0;
            uint _S203 = 8U * i2_0;

#line 632
            float2 uv_1 = float2(b0_0)  * float2(kernelContext_16->uvs_0[_S201], kernelContext_16->uvs_0[_S201 + 1U]) + float2(b1_1)  * float2(kernelContext_16->uvs_0[_S202], kernelContext_16->uvs_0[_S202 + 1U]) + float2(b2_1)  * float2(kernelContext_16->uvs_0[_S203], kernelContext_16->uvs_0[_S203 + 1U]);
            if(_S198)
            {

#line 633
                hitAlb_2 = hitAlb_3 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 633
            }
            else
            {

#line 633
                hitAlb_2 = hitAlb_3;

#line 633
            }



            if(texMR_0 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_16->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 642
                hitMetal_3 = hitMetal_2 * hRM_0.y;

#line 642
                hitRough_1 = hitRough_2;

#line 637
            }
            else
            {

#line 637
                hitMetal_3 = hitMetal_2;

#line 637
                hitRough_1 = hitRough_0;

#line 637
            }

#line 645
            if(texEm_0 > 0U)
            {

#line 645
                hitEm_3 = hitEm_2 * (((&kernelContext_16->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 645
            }
            else
            {

#line 645
                hitEm_3 = hitEm_2;

#line 645
            }

#line 628
        }
        else
        {

#line 628
            hitMetal_3 = hitMetal_2;

#line 628
            hitRough_1 = hitRough_0;

#line 628
            hitAlb_2 = hitAlb_3;

#line 628
            hitEm_3 = hitEm_2;

#line 628
        }

#line 650
        float hitTrans_0 = kernelContext_16->materials_0[mi_0 + 8U];
        float _S204 = max(kernelContext_16->materials_0[mi_0 + 9U], 1.0010000467300415f);
        float hitDisp_0 = kernelContext_16->materials_0[mi_0 + 21U];

#line 652
        bool _S205;
        if(lambda_0 >= 0.0f)
        {

#line 653
            _S205 = hitDisp_0 > 9.9999997473787516e-05f;

#line 653
        }
        else
        {

#line 653
            _S205 = false;

#line 653
        }

#line 653
        float hitIor_0;

#line 653
        if(_S205)
        {

#line 653
            hitIor_0 = dispersiveIor_0(_S204, hitDisp_0, lambda_0);

#line 653
        }
        else
        {

#line 653
            hitIor_0 = _S204;

#line 653
        }

        uint bSeed_0 = seed_3 + bounce_0 * 97U;

#line 655
        bool _S206;

        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 657
            _S206 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_3));

#line 657
        }
        else
        {

#line 657
            _S206 = false;

#line 657
        }

#line 657
        bool _S207;

#line 657
        float3 hHit_0;

#line 657
        float3 hHit_1;

#line 657
        float3 refl_0;

#line 657
        if(_S206)
        {

#line 657
            float eta_1;

            if(outside_0)
            {

#line 659
                eta_1 = hitIor_0;

#line 659
            }
            else
            {

#line 659
                eta_1 = 1.0f / hitIor_0;

#line 659
            }
            float3 woHit_0 = - _S169;
            float _S208 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 662
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S208, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 662
            }
            else
            {

#line 662
                hHit_0 = nFace_0;

#line 662
            }
            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 663
                hHit_1 = nFace_0;

#line 663
            }
            else
            {

#line 663
                hHit_1 = hHit_0;

#line 663
            }
            float _S209 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S209, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S210 = rHit_0 * rHit_0;

#line 667
            float kHit_0 = 1.0f - _S210 * (1.0f - _S209 * _S209);
            if(kHit_0 <= 0.0f)
            {

#line 668
                _S207 = true;

#line 668
            }
            else
            {

#line 668
                _S207 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 668
            }

#line 668
            float3 _S211;

#line 668
            float3 _S212;

#line 668
            if(_S207)
            {
                float3 refl_1 = normalize(reflect(_S169, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 671
                    refl_0 = normalize(reflect(_S169, ngFace_0));

#line 671
                }
                else
                {

#line 671
                    refl_0 = refl_1;

#line 671
                }

#line 670
                float3 _S213 = refl_0;

#line 670
                refl_0 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 670
                _S211 = _S213;

#line 670
                _S212 = _S170;

#line 668
            }
            else
            {

#line 677
                float3 _S214 = - woHit_0 * float3(rHit_0) ;

#line 677
                float3 refr_0 = normalize(_S214 + float3((rHit_0 * _S209 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S215 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S210 * (1.0f - _S215 * _S215);
                    if(kG_0 <= 0.0f)
                    {
                        float3 _S216 = normalize(reflect(_S169, ngFace_0));

#line 684
                        _S168 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 684
                        _S169 = _S216;

                        bounce_0 = bounce_0 + 1U;

#line 568
                        continue;
                    }

#line 568
                    refl_0 = normalize(_S214 + float3((rHit_0 * _S215 - sqrt(kG_0)))  * ngFace_0);

#line 678
                }
                else
                {

#line 678
                    refl_0 = refr_0;

#line 678
                }

#line 692
                float3 _S217 = _S170 * (hitAlb_2 * float3(_S210) );

#line 677
                float3 _S218 = refl_0;

#line 677
                refl_0 = hitP_3 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 677
                _S211 = _S218;

#line 677
                _S212 = _S217;

#line 668
            }

#line 668
            _S168 = refl_0;

#line 668
            _S169 = _S211;

#line 668
            _S170 = _S212;

#line 694
            bounce_0 = bounce_0 + 1U;

#line 568
            continue;
        }

#line 697
        if(hitMetal_3 > 0.69999998807907104f)
        {

#line 697
            _S207 = hitRough_1 < 0.34999999403953552f;

#line 697
        }
        else
        {

#line 697
            _S207 = false;

#line 697
        }

#line 697
        bool _S219;

#line 697
        if(_S207)
        {

#line 697
            _S219 = bounce_0 < 7U;

#line 697
        }
        else
        {

#line 697
            _S219 = false;

#line 697
        }

#line 697
        if(_S219)
        {
            float3 woHit_1 = - _S169;
            float _S220 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 701
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S220, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 701
            }
            else
            {

#line 701
                hHit_0 = nFace_0;

#line 701
            }
            if((dot(woHit_1, hHit_0)) <= 0.0f)
            {

#line 702
                hHit_1 = nFace_0;

#line 702
            }
            else
            {

#line 702
                hHit_1 = hHit_0;

#line 702
            }
            float3 refl_2 = normalize(reflect(_S169, hHit_1));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 704
                refl_0 = normalize(reflect(_S169, ngFace_0));

#line 704
            }
            else
            {

#line 704
                refl_0 = refl_2;

#line 704
            }

            float3 _S221 = _S170 * schlick_0(hitAlb_2, max(dot(woHit_1, hHit_1), 9.9999997473787516e-05f));

#line 706
            _S168 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 706
            _S169 = refl_0;

#line 706
            _S170 = _S221;


            bounce_0 = bounce_0 + 1U;

#line 568
            continue;
        }

#line 712
        if(bounce_0 > 0U)
        {

#line 712
            incEm_0 = true;

#line 712
        }
        else
        {

#line 712
            incEm_0 = includeEm0_0;

#line 712
        }

#line 712
        float3 _S222 = shadeSpecOpaqueHit_0(instIdx_2, hitP_3, ngFace_0, nFace_0, hitAlb_2, hitEm_3, hitMetal_3, incEm_0, camOrg_5, baseCell_4, useCache_1, bSeed_0, kernelContext_16);
        return _S170 * _S222;
    }
    return float3(0.0f) ;
}


#line 118
float G1_0(float cosT_0, float alpha_2)
{
    float a2_0 = alpha_2 * alpha_2;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_0 + (1.0f - a2_0) * (cosT_0 * cosT_0)));
}


#line 163
float3 spectralWeight_0(float u_3)
{
    float lam_1 = 660.0f - 220.0f * u_3;
    float dr_0 = (lam_1 - 615.0f) / 42.0f;
    float dv_0 = (lam_1 - 445.0f) / 16.0f;
    float dg_0 = (lam_1 - 540.0f) / 42.0f;
    float db_0 = (lam_1 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}


#line 720
[[kernel]] void rc_gather(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(3)]], texture2d<float, access::sample> curGuide_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(4)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], uint device* lights_1 [[buffer(6)]], uint device* rcParams_1 [[buffer(14)]], texture2d<uint, access::sample> rcTileAdaptive_1 [[texture(0)]], uint device* rcProbeHeaders_1 [[buffer(15)]], float device* rcProbeSh_1 [[buffer(16)]], uint device* hashKeys_1 [[buffer(17)]], uint device* hashAccum_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(9)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], float device* hashRadiance_1 [[buffer(19)]], float device* beautyOut_1 [[buffer(20)]], float device* lightingOut_1 [[buffer(21)]])
{

#line 720
    thread KernelContext_0 kernelContext_17;

#line 720
    (&kernelContext_17)->params_0 = params_1;

#line 720
    (&kernelContext_17)->curIds_0 = curIds_1;

#line 720
    (&kernelContext_17)->curGuide_0 = curGuide_1;

#line 720
    (&kernelContext_17)->texSpecOut_0 = texSpecOut_1;

#line 720
    (&kernelContext_17)->texIndirectOut_0 = texIndirectOut_1;

#line 720
    (&kernelContext_17)->albedoDepth_0 = albedoDepth_1;

#line 720
    (&kernelContext_17)->materials_0 = materials_1;

#line 720
    (&kernelContext_17)->lights_0 = lights_1;

#line 720
    (&kernelContext_17)->rcParams_0 = rcParams_1;

#line 720
    (&kernelContext_17)->rcTileAdaptive_0 = rcTileAdaptive_1;

#line 720
    (&kernelContext_17)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 720
    (&kernelContext_17)->rcProbeSh_0 = rcProbeSh_1;

#line 720
    (&kernelContext_17)->hashKeys_0 = hashKeys_1;

#line 720
    (&kernelContext_17)->hashAccum_0 = hashAccum_1;

#line 720
    (&kernelContext_17)->scene_0 = scene_1;

#line 720
    (&kernelContext_17)->envPixels_0 = envPixels_1;

#line 720
    (&kernelContext_17)->instances_0 = instances_1;

#line 720
    (&kernelContext_17)->indices_0 = indices_1;

#line 720
    (&kernelContext_17)->positions_0 = positions_1;

#line 720
    (&kernelContext_17)->vnormals_0 = vnormals_1;

#line 720
    (&kernelContext_17)->uvs_0 = uvs_1;

#line 720
    (&kernelContext_17)->texHeap_0 = texHeap_1;

#line 720
    (&kernelContext_17)->emitCdf_0 = emitCdf_1;

#line 720
    (&kernelContext_17)->emitters_0 = emitters_1;

#line 720
    (&kernelContext_17)->hashRadiance_0 = hashRadiance_1;

#line 720
    (&kernelContext_17)->beautyOut_0 = beautyOut_1;

#line 720
    (&kernelContext_17)->lightingOut_0 = lightingOut_1;

    uint w_3 = params_1[0U];
    uint h_3 = params_1[1U];
    uint _S223 = tid_0.x;

#line 724
    bool willTraceSpec_0;

#line 724
    if(_S223 >= w_3)
    {

#line 724
        willTraceSpec_0 = true;

#line 724
    }
    else
    {

#line 724
        willTraceSpec_0 = (tid_0.y) >= h_3;

#line 724
    }

#line 724
    if(willTraceSpec_0)
    {

#line 725
        return;
    }
    uint _S224 = tid_0.y;

#line 727
    uint pixel_1 = _S224 * w_3 + _S223;
    uint2 _S225 = tid_0.xy;

#line 728
    int3 _S226 = int3(uint3(_S225, 0U));

#line 728
    uint2 _S227 = (((&kernelContext_17)->curIds_0).read(vec<uint,2>(((_S226)).xy), uint(((_S226)).z)).xy);
    float4 _S228 = (((&kernelContext_17)->curGuide_0).read(vec<uint,2>(((_S226)).xy), uint(((_S226)).z)));
    int2 _S229 = int2(_S225);

#line 730
    float4 _S230 = (((&kernelContext_17)->texSpecOut_0).read(vec<uint,2>(((_S229)).xy)));
    float4 _S231 = (((&kernelContext_17)->texIndirectOut_0).read(vec<uint,2>(((_S229)).xy)));
    float giW_0 = _S231.w;
    uint _S232 = 4U * pixel_1;

#line 733
    float depth_1 = (&kernelContext_17)->albedoDepth_0[_S232 + 3U];
    uint _S233 = _S227.x;

#line 734
    if(_S233 == 0U)
    {

#line 734
        willTraceSpec_0 = true;

#line 734
    }
    else
    {

#line 734
        willTraceSpec_0 = depth_1 <= 0.0f;

#line 734
    }

#line 734
    if(willTraceSpec_0)
    {

#line 735
        return;
    }
    float3 n_12 = normalize(_S228.xyz);
    float3 albedo_1 = float3((&kernelContext_17)->albedoDepth_0[_S232], (&kernelContext_17)->albedoDepth_0[_S232 + 1U], (&kernelContext_17)->albedoDepth_0[_S232 + 2U]);
    uint mi_1 = (_S227.y - 1U) * 44U;
    float _S234 = (&kernelContext_17)->materials_0[mi_1 + 6U];
    float _S235 = (&kernelContext_17)->materials_0[mi_1 + 7U];
    float _S236 = _S230.w;

#line 742
    float rough_0;

#line 742
    float metallic_0;

#line 742
    if(_S236 >= 0.0f)
    {
        uint packedRM_0 = uint(round(_S236));

        float _S237 = float((packedRM_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 746
        rough_0 = float(packedRM_0 & 63U) * 0.01587301678955555f;

#line 746
        metallic_0 = _S237;

#line 742
    }
    else
    {

#line 742
        rough_0 = _S235;

#line 742
        metallic_0 = _S234;

#line 742
    }

#line 748
    float transmission_0 = (&kernelContext_17)->materials_0[mi_1 + 8U];
    float _S238 = max((&kernelContext_17)->materials_0[mi_1 + 9U], 1.0010000467300415f);
    float dispersion_1 = (&kernelContext_17)->materials_0[mi_1 + 21U];
    float coat_0 = (&kernelContext_17)->materials_0[mi_1 + 15U];
    float coatRough_0 = (&kernelContext_17)->materials_0[mi_1 + 16U];
    float sss_0 = (&kernelContext_17)->materials_0[mi_1 + 24U];
    float volDensity_0 = (&kernelContext_17)->materials_0[mi_1 + 31U];

#line 754
    float _S239 = pf_0(2U, &kernelContext_17);

#line 754
    float _S240 = pf_0(59U, &kernelContext_17);



    float aspect_2 = float(w_3) / float(h_3) * max(_S240, 9.9999997473787516e-05f);

#line 758
    float2 _S241 = float2(0.5f) ;



    float2 _S242 = float2(_S225) + _S241;

#line 760
    thread float3 rayOrg_0;
    thread float3 camDir_1;

#line 761
    float3 _S243 = pixelRay_0(_S242, w_3, h_3, _S239, aspect_2, ((&kernelContext_17)->params_0[58U] & 1U) != 0U, &rayOrg_0, &camDir_1, &kernelContext_17);


    float3 p_3 = rayOrg_0 + _S243 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S243;
    float _S244 = max(dot(wo_1, n_12), 9.9999997473787516e-05f);

    uint frameIdx_1 = (&kernelContext_17)->params_0[4U];
    uint giFlags_0 = (&kernelContext_17)->params_0[52U];
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_2 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 772
    float _S245 = pf_0(53U, &kernelContext_17);
    float _S246 = max(_S245, 0.05000000074505806f);

#line 773
    float _S247 = pf_0(54U, &kernelContext_17);

#line 773
    float _S248 = pf_0(56U, &kernelContext_17);

    float _S249 = max(_S248, 0.05000000074505806f);

#line 775
    float _S250 = pf_0(57U, &kernelContext_17);
    float _S251 = max(_S250, 0.0f);
    bool multiscatter_0 = (&kernelContext_17)->params_0[10U] != 0U;

#line 777
    float _S252 = pf_0(24U, &kernelContext_17);

#line 777
    float _S253 = pf_0(28U, &kernelContext_17);

#line 777
    float _S254 = pf_0(32U, &kernelContext_17);
    float3 camOrg_6 = float3(_S252, _S253, _S254);

    float _S255 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float _S256 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S244, _S238);
    if(multiscatter_0)
    {

#line 783
        willTraceSpec_0 = transmission_0 < 1.0f;

#line 783
    }
    else
    {

#line 783
        willTraceSpec_0 = false;

#line 783
    }

#line 783
    float fSelEval_0;
    if(willTraceSpec_0)
    {

#line 784
        float _S257 = ggxAlbedo_0(_S244, _S255, &kernelContext_17);

#line 784
        fSelEval_0 = fSel_0 * _S257;

#line 784
    }
    else
    {

#line 784
        fSelEval_0 = fSel_0;

#line 784
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S244, 1.5f);
    if(multiscatter_0)
    {

#line 787
        willTraceSpec_0 = coat_0 > 0.0f;

#line 787
    }
    else
    {

#line 787
        willTraceSpec_0 = false;

#line 787
    }

#line 787
    float coatAtten_0;
    if(willTraceSpec_0)
    {

#line 788
        float _S258 = ggxAlbedo_0(_S244, _S256, &kernelContext_17);

#line 788
        coatAtten_0 = coatP_0 * _S258;

#line 788
    }
    else
    {

#line 788
        coatAtten_0 = coatP_0;

#line 788
    }

    if(useSpec_0)
    {

#line 790
        if(rough_0 < 0.44999998807907104f)
        {

#line 790
            willTraceSpec_0 = true;

#line 790
        }
        else
        {

#line 790
            willTraceSpec_0 = metallic_0 > 0.25f;

#line 790
        }

#line 790
        if(willTraceSpec_0)
        {

#line 790
            willTraceSpec_0 = true;

#line 790
        }
        else
        {

#line 790
            willTraceSpec_0 = coat_0 > 0.10000000149011612f;

#line 790
        }

#line 790
        if(willTraceSpec_0)
        {

#line 790
            willTraceSpec_0 = true;

#line 790
        }
        else
        {

#line 790
            willTraceSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 790
        }

#line 790
    }
    else
    {

#line 790
        willTraceSpec_0 = false;

#line 790
    }
    float _S259 = 1.0f - metallic_0;

#line 791
    float _S260 = 1.0f - coatAtten_0;
    float3 diffBrdfWeight_0 = float3((_S259 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S260))  * albedo_1;

#line 792
    bool _S261;
    if(!willTraceSpec_0)
    {

#line 793
        _S261 = transmission_0 < 0.0099999997764825821f;

#line 793
    }
    else
    {

#line 793
        _S261 = false;

#line 793
    }

#line 793
    float3 diffBrdfWeight_1;

#line 793
    if(_S261)
    {

#line 793
        diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S259 * fSelEval_0 * _S260)) ;

#line 793
    }
    else
    {

#line 793
        diffBrdfWeight_1 = diffBrdfWeight_0;

#line 793
    }



    float3 _S262 = float3(0.0f) ;


    if(any(diffBrdfWeight_1 > (float3(0.0010000000474974513f) )))
    {

#line 800
        _S261 = giW_0 > 0.0010000000474974513f;

#line 800
    }
    else
    {

#line 800
        _S261 = false;

#line 800
    }

#line 800
    if(_S261)
    {

#line 800
        _S261 = volDensity_0 <= 0.0f;

#line 800
    }
    else
    {

#line 800
        _S261 = false;

#line 800
    }

#line 800
    float microAo_0;

#line 800
    float effRough_0;

#line 800
    float probeAo_0;

#line 800
    float gBase_0;

#line 800
    float gCoat_0;

#line 800
    float3 indirectDiffuse_0;

#line 800
    float3 hT_0;

#line 800
    float3 dispSum_0;

#line 800
    float3 addedSpec_0;

#line 800
    uint band_0;

#line 800
    if(_S261)
    {
        uint gridW_0 = (&kernelContext_17)->rcParams_0[2U];
        uint gridH_0 = (&kernelContext_17)->rcParams_0[3U];
        uint tileSize_0 = (&kernelContext_17)->rcParams_0[4U];
        uint maxProbes_0 = (&kernelContext_17)->rcParams_0[6U];

#line 805
        float2 jit_0;



        if(((&kernelContext_17)->rcParams_0[8U] & 64U) != 0U)
        {

#line 809
            jit_0 = float2(0.0f) ;

#line 809
        }
        else
        {

#line 809
            jit_0 = (rcBlueNoise2_0(_S225, frameIdx_1, 1U) - _S241) * _S241;

#line 809
        }
        float2 probeCoord_0 = _S242 / float2(float(tileSize_0))  - _S241 + jit_0;
        int2 _S263 = int2(floor(probeCoord_0));
        float2 _S264 = saturate(probeCoord_0 - float2(_S263));

#line 819
        float _S265 = max(0.029999999329447746f * depth_1, 0.02500000037252903f);


        uint2 _S266 = _S225 / uint2(max(tileSize_0 / 2U, 1U)) ;

#line 822
        uint2 _S267 = uint2(gridW_0 * 2U - 1U, gridH_0 * 2U - 1U);
        int3 _S268 = int3(uint3(min(_S266, _S267), 0U));

#line 823
        uint _S269 = (((&kernelContext_17)->rcTileAdaptive_0).read(vec<uint,2>(((_S268)).xy), uint(((_S268)).z)).x);
        if(_S269 != 4294967295U)
        {

#line 824
            _S261 = _S269 < maxProbes_0;

#line 824
        }
        else
        {

#line 824
            _S261 = false;

#line 824
        }

#line 824
        if(_S261)
        {
            RcProbeHeader_0 ah_0 = rcLoadProbeHeader_0((&kernelContext_17)->rcProbeHeaders_0, _S269);
            if(((ah_0.flags_0) & 2U) != 0U)
            {


                float wP_0 = exp(- abs(dot(n_12, ah_0.worldPos_0 - p_3)) / max(_S265, 0.0010000000474974513f)) * pow(saturate(dot(n_12, ah_0.normal_0)), 4.0f) * 2.0f;
                if(wP_0 > 0.0099999997764825821f)
                {

#line 832
                    float3 _S270 = float3(wP_0) ;


                    float3 _S271 = rcLoadBentNormal_0((&kernelContext_17)->rcProbeSh_0, _S269) * _S270;

#line 835
                    indirectDiffuse_0 = rcEvalSh9Irradiance_0((&kernelContext_17)->rcProbeSh_0, _S269, n_12) * _S270;

#line 835
                    hT_0 = _S271;

#line 835
                    microAo_0 = wP_0;

#line 832
                }
                else
                {

#line 832
                    indirectDiffuse_0 = _S262;

#line 832
                    hT_0 = _S262;

#line 832
                    microAo_0 = 0.0f;

#line 832
                }

#line 816
                float _S272 = microAo_0;

#line 816
                microAo_0 = wP_0;

#line 816
                band_0 = _S269;

#line 816
                effRough_0 = _S272;

#line 827
            }
            else
            {

#line 827
                microAo_0 = -1.0f;

#line 827
                band_0 = 4294967295U;

#line 827
                indirectDiffuse_0 = _S262;

#line 827
                hT_0 = _S262;

#line 827
                effRough_0 = 0.0f;

#line 827
            }

#line 824
        }
        else
        {

#line 824
            microAo_0 = -1.0f;

#line 824
            band_0 = 4294967295U;

#line 824
            indirectDiffuse_0 = _S262;

#line 824
            hT_0 = _S262;

#line 824
            effRough_0 = 0.0f;

#line 824
        }

#line 824
        uint c_4 = 0U;

#line 845
        for(;;)
        {

#line 845
            if(c_4 < 4U)
            {
            }
            else
            {

#line 845
                break;
            }
            uint _S273 = c_4 & 1U;

#line 847
            uint _S274 = c_4 >> 1U;

#line 847
            int2 tc_0 = clamp(_S263 + int2(int(_S273), int(_S274)), int2(int(0), int(0)), int2(int(gridW_0) - int(1), int(gridH_0) - int(1)));
            if(_S273 != 0U)
            {

#line 848
                fSelEval_0 = _S264.x;

#line 848
            }
            else
            {

#line 848
                fSelEval_0 = 1.0f - _S264.x;

#line 848
            }

#line 848
            if(_S274 != 0U)
            {

#line 848
                coatAtten_0 = _S264.y;

#line 848
            }
            else
            {

#line 848
                coatAtten_0 = 1.0f - _S264.y;

#line 848
            }

#line 848
            float bw_0 = fSelEval_0 * coatAtten_0;
            uint _S275 = uint(tc_0.y);

#line 849
            uint _S276 = uint(tc_0.x);

#line 849
            uint _S277 = _S275 * gridW_0 + _S276;


            uint2 _S278 = uint2(tc_0) * uint2(2U) ;

#line 852
            uint _S279;

#line 852
            if(_S223 >= (_S276 * tileSize_0 + tileSize_0 / 2U))
            {

#line 852
                _S279 = 1U;

#line 852
            }
            else
            {

#line 852
                _S279 = 0U;

#line 852
            }

#line 852
            uint _S280;
            if(_S224 >= (_S275 * tileSize_0 + tileSize_0 / 2U))
            {

#line 853
                _S280 = 1U;

#line 853
            }
            else
            {

#line 853
                _S280 = 0U;

#line 853
            }

            int3 _S281 = int3(uint3(min(_S278 + uint2(_S279, _S280), _S267), 0U));

#line 855
            uint _S282 = (((&kernelContext_17)->rcTileAdaptive_0).read(vec<uint,2>(((_S281)).xy), uint(((_S281)).z)).x);
            if(_S282 != 4294967295U)
            {

#line 856
                _S261 = _S282 < maxProbes_0;

#line 856
            }
            else
            {

#line 856
                _S261 = false;

#line 856
            }

#line 856
            uint pIdx_0;

#line 856
            if(_S261)
            {

#line 856
                pIdx_0 = _S282;

#line 856
            }
            else
            {

#line 856
                pIdx_0 = _S277;

#line 856
            }


            RcProbeHeader_0 ph_0 = rcLoadProbeHeader_0((&kernelContext_17)->rcProbeHeaders_0, pIdx_0);
            if(((ph_0.flags_0) & 1U) == 0U)
            {

#line 861
                c_4 = c_4 + 1U;

#line 845
                continue;
            }

#line 863
            float pDist_0 = abs(dot(n_12, ph_0.worldPos_0 - p_3));
            float nDot_0 = saturate(dot(n_12, ph_0.normal_0));
            if((ph_0.instId_0) == _S233)
            {

#line 865
                probeAo_0 = 1.25f;

#line 865
            }
            else
            {

#line 865
                probeAo_0 = 1.0f;

#line 865
            }
            float wGeom_0 = exp(- pDist_0 / max(_S265, 0.0010000000474974513f)) * pow(nDot_0, 4.0f) * probeAo_0;
            float w_4 = bw_0 * wGeom_0;

#line 867
            uint bestProbe_0;
            if(wGeom_0 > microAo_0)
            {

#line 868
                gBase_0 = wGeom_0;

#line 868
                bestProbe_0 = pIdx_0;

#line 868
            }
            else
            {

#line 868
                gBase_0 = microAo_0;

#line 868
                bestProbe_0 = band_0;

#line 868
            }

#line 873
            if(w_4 > 9.9999997473787516e-05f)
            {

#line 873
                float3 _S283 = float3(w_4) ;


                float3 bentSum_0 = hT_0 + rcLoadBentNormal_0((&kernelContext_17)->rcProbeSh_0, pIdx_0) * _S283;
                float wSum_0 = effRough_0 + w_4;

#line 877
                dispSum_0 = indirectDiffuse_0 + rcEvalSh9Irradiance_0((&kernelContext_17)->rcProbeSh_0, pIdx_0, n_12) * _S283;

#line 877
                addedSpec_0 = bentSum_0;

#line 877
                gCoat_0 = wSum_0;

#line 873
            }
            else
            {

#line 873
                dispSum_0 = indirectDiffuse_0;

#line 873
                addedSpec_0 = hT_0;

#line 873
                gCoat_0 = effRough_0;

#line 873
            }

#line 873
            microAo_0 = gBase_0;

#line 873
            band_0 = bestProbe_0;

#line 873
            indirectDiffuse_0 = dispSum_0;

#line 873
            hT_0 = addedSpec_0;

#line 873
            effRough_0 = gCoat_0;

#line 845
            c_4 = c_4 + 1U;

#line 845
        }

#line 882
        if(effRough_0 > 9.9999997473787516e-05f)
        {

            float _S284 = saturate(length(hT_0 / float3(effRough_0) ) * 1.1499999761581421f);

#line 885
            dispSum_0 = indirectDiffuse_0 / float3(effRough_0) ;

#line 885
            probeAo_0 = _S284;

#line 882
        }
        else
        {


            if(band_0 != 4294967295U)
            {

                float _S285 = saturate(length(rcLoadBentNormal_0((&kernelContext_17)->rcProbeSh_0, band_0)) * 1.1499999761581421f);

#line 890
                dispSum_0 = rcEvalSh9Irradiance_0((&kernelContext_17)->rcProbeSh_0, band_0, n_12);

#line 890
                probeAo_0 = _S285;

#line 887
            }
            else
            {

#line 887
                dispSum_0 = _S262;

#line 887
                probeAo_0 = 1.0f;

#line 887
            }

#line 882
        }

#line 893
        float3 clampedIrr_0 = clampFirefly_0(dispSum_0, _S247);
        float3 _S286 = diffBrdfWeight_1 * clampedIrr_0;



        if(useCache_2)
        {

#line 898
            _S261 = ((_S223 ^ _S224) & 1U) == (frameIdx_1 & 1U);

#line 898
        }
        else
        {

#line 898
            _S261 = false;

#line 898
        }

#line 898
        if(_S261)
        {

#line 898
            hashDeposit_0(p_3, n_12, camOrg_6, _S246, clampedIrr_0, &kernelContext_17);

#line 898
        }

#line 898
        indirectDiffuse_0 = _S286;

#line 800
    }
    else
    {

#line 800
        probeAo_0 = 1.0f;

#line 800
        indirectDiffuse_0 = _S262;

#line 800
    }

#line 906
    float effAoStrength_0 = _S251 * (1.0f - 0.55000001192092896f * saturate(sss_0));
    if(useAo_0)
    {

#line 907
        _S261 = effAoStrength_0 > 0.0010000000474974513f;

#line 907
    }
    else
    {

#line 907
        _S261 = false;

#line 907
    }

#line 907
    if(_S261)
    {

#line 907
        _S261 = giW_0 > 0.0010000000474974513f;

#line 907
    }
    else
    {

#line 907
        _S261 = false;

#line 907
    }

#line 907
    if(_S261)
    {

#line 907
        _S261 = volDensity_0 <= 0.0f;

#line 907
    }
    else
    {

#line 907
        _S261 = false;

#line 907
    }

#line 907
    if(_S261)
    {

#line 907
        _S261 = transmission_0 < 0.5f;

#line 907
    }
    else
    {

#line 907
        _S261 = false;

#line 907
    }
    if(_S261)
    {

#line 908
        float _S287 = evalMicroGtao_0(_S225, w_3, h_3, p_3, n_12, depth_1, camOrg_6, _S239, aspect_2, _S249, effAoStrength_0, frameIdx_1, &kernelContext_17);

#line 908
        microAo_0 = _S287;

#line 908
    }
    else
    {

#line 908
        microAo_0 = 1.0f;

#line 908
    }


    if(microAo_0 < 0.99900001287460327f)
    {

#line 911
        indirectDiffuse_0 = indirectDiffuse_0 * gtaoMultiBounce_0(microAo_0, albedo_1);

#line 911
    }

    float _S288 = min(microAo_0, mix(1.0f, probeAo_0, 0.44999998807907104f));

#line 913
    float3 _S289 = float3(giW_0) ;

    float3 finalInd_0 = _S231.xyz + _S289 * indirectDiffuse_0;
    (&kernelContext_17)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S225);



    float specMaxRad_0 = _S247 * 4.0f;
    uint seed_4 = pixel_1 * 1973U + frameIdx_1 * 9277U + 26699U;

    if(willTraceSpec_0)
    {

#line 923
        willTraceSpec_0 = giW_0 > 0.0010000000474974513f;

#line 923
    }
    else
    {

#line 923
        willTraceSpec_0 = false;

#line 923
    }

#line 923
    float3 wiTrans_0;

#line 923
    if(willTraceSpec_0)
    {
        if(coat_0 > 0.34999999403953552f)
        {

#line 925
            effRough_0 = min(rough_0, coatRough_0);

#line 925
        }
        else
        {

#line 925
            effRough_0 = rough_0;

#line 925
        }
        float _S290 = max(effRough_0 * effRough_0, 0.0010000000474974513f);
        float2 bnSpec_0 = rcBlueNoise2_0(_S225, frameIdx_1, 3U);
        if(effRough_0 < 0.02500000037252903f)
        {

#line 928
            hT_0 = n_12;

#line 928
        }
        else
        {

#line 928
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S290, bnSpec_0.x, bnSpec_0.y);

#line 928
        }
        float3 _S291 = - wo_1;

#line 929
        float3 wiSpec_0 = reflect(_S291, hT_0);
        if((dot(wiSpec_0, n_12)) <= 0.0f)
        {

#line 930
            dispSum_0 = reflect(_S291, n_12);

#line 930
        }
        else
        {

#line 930
            dispSum_0 = wiSpec_0;

#line 930
        }

        float wiN_0 = dot(dispSum_0, n_12);
        if(wiN_0 > 0.0f)
        {

#line 939
            float3 _S292 = float3(1.0f) ;

#line 939
            float3 _S293 = traceSpecularChain_0(p_3 + n_12 * float3(max(_S246 * 0.019999999552965164f, 0.0020000000949949026f)) , dispSum_0, _S292, camOrg_6, _S246, useCache_2, seed_4 + 53U, -1.0f, effRough_0 < 0.059999998658895493f, &kernelContext_17);
            float3 specRad_0 = clampFirefly_0(max(_S293, _S262), specMaxRad_0);

            float _S294 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
            if(rough_0 < 0.02500000037252903f)
            {

#line 943
                gBase_0 = 1.0f;

#line 943
            }
            else
            {

#line 943
                gBase_0 = G1_0(wiN_0, _S255);

#line 943
            }
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 944
                gCoat_0 = 1.0f;

#line 944
            }
            else
            {

#line 944
                gCoat_0 = G1_0(wiN_0, _S256);

#line 944
            }
            if(multiscatter_0)
            {

#line 945
                willTraceSpec_0 = metallic_0 > 0.0f;

#line 945
            }
            else
            {

#line 945
                willTraceSpec_0 = false;

#line 945
            }

#line 945
            if(willTraceSpec_0)
            {

#line 945
                willTraceSpec_0 = rough_0 >= 0.02500000037252903f;

#line 945
            }
            else
            {

#line 945
                willTraceSpec_0 = false;

#line 945
            }
            if(willTraceSpec_0)
            {

#line 946
                float _S295 = ggxAlbedo_0(_S244, _S255, &kernelContext_17);

#line 946
                addedSpec_0 = float3(1.0f)  + albedo_1 * float3((1.0f / max(_S295, 0.05000000074505806f) - 1.0f)) ;

#line 946
            }
            else
            {

#line 946
                addedSpec_0 = _S292;

#line 946
            }

            if(transmission_0 > 0.0010000000474974513f)
            {

#line 948
                willTraceSpec_0 = dispersion_1 > 9.9999997473787516e-05f;

#line 948
            }
            else
            {

#line 948
                willTraceSpec_0 = false;

#line 948
            }
            if(willTraceSpec_0)
            {

#line 949
                wiTrans_0 = float3(fresnelDielectric_0(_S294, dispersiveIor_0(_S238, dispersion_1, 0.25f)), fresnelDielectric_0(_S294, dispersiveIor_0(_S238, dispersion_1, 0.5f)), fresnelDielectric_0(_S294, dispersiveIor_0(_S238, dispersion_1, 0.77999997138977051f)));

#line 949
            }
            else
            {

#line 949
                wiTrans_0 = float3(fresnelDielectric_0(_S294, _S238)) ;

#line 949
            }

#line 956
            float3 F_0 = mix(wiTrans_0, schlick_0(albedo_1, _S294) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S260)  + float3((coat_0 * fresnelDielectric_0(_S294, 1.5f) * gCoat_0)) ;

#line 956
            float specAo_0;

            if(_S288 < 0.99900001287460327f)
            {

#line 958
                specAo_0 = mix(1.0f, saturate(pow(_S244 + _S288, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + _S288), clamp(_S251 * 0.64999997615814209f, 0.0f, 1.0f));

#line 958
            }
            else
            {

#line 958
                specAo_0 = 1.0f;

#line 958
            }

#line 958
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0) ;

#line 933
        }
        else
        {

#line 933
            addedSpec_0 = _S262;

#line 933
        }

#line 923
    }
    else
    {

#line 923
        addedSpec_0 = _S262;

#line 923
    }

#line 964
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 964
        willTraceSpec_0 = metallic_0 < 0.99900001287460327f;

#line 964
    }
    else
    {

#line 964
        willTraceSpec_0 = false;

#line 964
    }

#line 964
    if(willTraceSpec_0)
    {
        float2 bnTr_0 = rcBlueNoise2_0(_S225, frameIdx_1, 4U);
        if(rough_0 > 0.019999999552965164f)
        {

#line 967
            hT_0 = sampleVndfWorld_0(wo_1, n_12, _S255, bnTr_0.x, bnTr_0.y);

#line 967
        }
        else
        {

#line 967
            hT_0 = n_12;

#line 967
        }
        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 968
            hT_0 = n_12;

#line 968
        }
        float _S296 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float3 transOrg_0 = p_3 - n_12 * float3(max(_S246 * 0.019999999552965164f, 0.0020000000949949026f)) ;

        if(dispersion_1 > 9.9999997473787516e-05f)
        {
            float _S297 = fract(rcBlueNoise2_0(_S225, frameIdx_1, 5U).x + float(frameIdx_1) * 0.6180340051651001f);

#line 974
            band_0 = 0U;

#line 974
            dispSum_0 = _S262;

            for(;;)
            {

#line 976
                if(band_0 < 3U)
                {
                }
                else
                {

#line 976
                    break;
                }
                float uLam_0 = (float(band_0) + _S297) * 0.3333333432674408f;
                float iorL_0 = dispersiveIor_0(_S238, dispersion_1, uLam_0);
                float fEntry_0 = fresnelDielectric_0(_S296, iorL_0);
                float r_3 = 1.0f / iorL_0;
                float _S298 = r_3 * r_3;

#line 982
                float k_3 = 1.0f - _S298 * (1.0f - _S296 * _S296);
                if(k_3 > 0.0f)
                {
                    float3 _S299 = - wo_1 * float3(r_3) ;

#line 985
                    float3 wiTrans_1 = normalize(_S299 + float3((r_3 * _S296 - sqrt(k_3)))  * hT_0);
                    if((dot(wiTrans_1, n_12)) >= 0.0f)
                    {

#line 986
                        wiTrans_0 = normalize(_S299 + float3((r_3 * _S244 - sqrt(max(1.0f - _S298 * (1.0f - _S244 * _S244), 0.0f))))  * n_12);

#line 986
                    }
                    else
                    {

#line 986
                        wiTrans_0 = wiTrans_1;

#line 986
                    }

#line 986
                    float3 _S300 = traceSpecularChain_0(transOrg_0, wiTrans_0, albedo_1 * float3(_S259)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S298) , camOrg_6, _S246, useCache_2, seed_4 + 193U + band_0 * 71U, uLam_0, true, &kernelContext_17);

#line 986
                    dispSum_0 = dispSum_0 + spectralWeight_0(uLam_0) * float3(0.3333333432674408f)  * max(_S300, _S262);

#line 983
                }

#line 976
                band_0 = band_0 + 1U;

#line 976
            }

#line 976
            addedSpec_0 = addedSpec_0 + clampFirefly_0(dispSum_0, specMaxRad_0);

#line 972
        }
        else
        {

#line 1001
            float fEntry_1 = fresnelDielectric_0(_S296, _S238);
            float r_4 = 1.0f / _S238;
            float _S301 = r_4 * r_4;

#line 1003
            float k_4 = 1.0f - _S301 * (1.0f - _S296 * _S296);
            if(k_4 > 0.0f)
            {
                float3 _S302 = - wo_1 * float3(r_4) ;

#line 1006
                float3 wiTrans_2 = normalize(_S302 + float3((r_4 * _S296 - sqrt(k_4)))  * hT_0);
                if((dot(wiTrans_2, n_12)) >= 0.0f)
                {

#line 1007
                    dispSum_0 = normalize(_S302 + float3((r_4 * _S244 - sqrt(max(1.0f - _S301 * (1.0f - _S244 * _S244), 0.0f))))  * n_12);

#line 1007
                }
                else
                {

#line 1007
                    dispSum_0 = wiTrans_2;

#line 1007
                }

#line 1007
                float3 _S303 = traceSpecularChain_0(transOrg_0, dispSum_0, albedo_1 * float3(_S259)  * float3(transmission_0)  * float3((1.0f - fEntry_1))  * float3(_S301) , camOrg_6, _S246, useCache_2, seed_4 + 193U, -1.0f, true, &kernelContext_17);

#line 1007
                addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S303, _S262), specMaxRad_0);

#line 1004
            }

#line 972
        }

#line 964
    }

#line 1020
    float3 finalSpecAdd_0 = _S289 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S262))
    {

#line 1021
        willTraceSpec_0 = true;

#line 1021
    }
    else
    {

#line 1021
        willTraceSpec_0 = _S236 != 0.0f;

#line 1021
    }

#line 1021
    if(willTraceSpec_0)
    {

#line 1022
        (&kernelContext_17)->texSpecOut_0.write(float4(_S230.xyz + finalSpecAdd_0, 0.0f),_S225);

#line 1021
    }


    if((&kernelContext_17)->params_0[47U] == 0U)
    {
        uint _S304 = 3U * pixel_1;

#line 1026
        float device* _S305 = (&kernelContext_17)->beautyOut_0+_S304;

#line 1026
        float _S306 = finalSpecAdd_0.x;

#line 1026
        *_S305 = *_S305 + (giW_0 * indirectDiffuse_0.x + _S306);
        float device* _S307 = (&kernelContext_17)->beautyOut_0+(_S304 + 1U);

#line 1027
        float _S308 = finalSpecAdd_0.y;

#line 1027
        *_S307 = *_S307 + (giW_0 * indirectDiffuse_0.y + _S308);
        float device* _S309 = (&kernelContext_17)->beautyOut_0+(_S304 + 2U);

#line 1028
        float _S310 = finalSpecAdd_0.z;

#line 1028
        *_S309 = *_S309 + (giW_0 * indirectDiffuse_0.z + _S310);
        if((&kernelContext_17)->params_0[12U] != 0U)
        {
            uint lo_1 = 89U * pixel_1;
            *((&kernelContext_17)->lightingOut_0+(lo_1 + 3U)) = finalInd_0.x;
            *((&kernelContext_17)->lightingOut_0+(lo_1 + 4U)) = finalInd_0.y;
            *((&kernelContext_17)->lightingOut_0+(lo_1 + 5U)) = finalInd_0.z;
            float device* _S311 = (&kernelContext_17)->lightingOut_0+(lo_1 + 6U);

#line 1035
            *_S311 = *_S311 + _S306;
            float device* _S312 = (&kernelContext_17)->lightingOut_0+(lo_1 + 7U);

#line 1036
            *_S312 = *_S312 + _S308;
            float device* _S313 = (&kernelContext_17)->lightingOut_0+(lo_1 + 8U);

#line 1037
            *_S313 = *_S313 + _S310;

#line 1029
        }

#line 1024
    }

#line 1040
    return;
}

