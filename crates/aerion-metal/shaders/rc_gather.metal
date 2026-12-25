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
            

#line 584 "shaders/aerion/rc_gather.slang"
constant array<float2, int(4)> OFFSETS_0 = { { float2(0.86599999666213989f, 0.5f), float2(-0.86599999666213989f, 0.5f), float2(0.5f, -0.86599999666213989f), float2(-0.5f, -0.86599999666213989f) } };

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
    texture2d<float, access::sample> rcProbeFiltered_0;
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


#line 95 "shaders/aerion/rc_gather.slang"
void basis_0(float3 n_3, float3 thread* t_2, float3 thread* b_0)
{
    float _S45 = n_3.z;

#line 97
    float s_0;

#line 97
    if(_S45 >= 0.0f)
    {

#line 97
        s_0 = 1.0f;

#line 97
    }
    else
    {

#line 97
        s_0 = -1.0f;

#line 97
    }
    float a_1 = -1.0f / (s_0 + _S45);
    float _S46 = n_3.x;

#line 99
    float _S47 = n_3.y;

#line 99
    float k_1 = _S46 * _S47 * a_1;
    *t_2 = float3(1.0f + s_0 * _S46 * _S46 * a_1, s_0 * k_1, - s_0 * _S46);
    *b_0 = float3(k_1, s_0 + _S47 * _S47 * a_1, - _S47);
    return;
}


#line 90 "shaders/include/rc_common.slang"
uint2 rcProbeAtlasOrigin_0(uint probeIdx_1, uint atlasCols_0)
{
    uint col_0 = probeIdx_1 % atlasCols_0;
    uint row_0 = probeIdx_1 / atlasCols_0;
    return uint2(col_0 * 8U, row_0 * 8U);
}


#line 43
float2 rcOctEncode_0(float3 n_4)
{
    float _S48 = n_4.z;
    float2 p_1 = n_4.xy / float2(max(abs(n_4.x) + abs(n_4.y) + abs(_S48), 1.00000001168609742e-07f)) ;

#line 46
    float2 p_2;
    if(_S48 < 0.0f)
    {
        float2 _S49 = float2(1.0f)  - abs(p_1.yx);

#line 49
        float _S50;

#line 49
        if((p_1.x) >= 0.0f)
        {

#line 49
            _S50 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S50 = -1.0f;

#line 49
        }

#line 49
        float _S51;

#line 49
        if((p_1.y) >= 0.0f)
        {

#line 49
            _S51 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S51 = -1.0f;

#line 49
        }

#line 49
        p_2 = _S49 * float2(_S50, _S51);

#line 47
    }
    else
    {

#line 47
        p_2 = p_1;

#line 47
    }

#line 47
    float2 _S52 = float2(0.5f) ;



    return p_2 * _S52 + _S52;
}


#line 562 "shaders/aerion/rc_gather.slang"
float3 sampleProbeOctBilinear_0(uint probeIdx_2, uint atlasCols_1, float3 dir_0, KernelContext_0 thread* kernelContext_4)
{
    uint2 origin_0 = rcProbeAtlasOrigin_0(probeIdx_2, atlasCols_1);

    float2 pos_0 = saturate(rcOctEncode_0(dir_0)) * float2(8.0f)  - float2(0.5f) ;
    int2 _S53 = int2(int(7), int(7));

#line 567
    int2 c0_0 = clamp(int2(floor(pos_0)), int2(int(0), int(0)), _S53);
    int2 _S54 = min(c0_0 + int2(int(1), int(1)), _S53);
    float2 f_2 = saturate(pos_0 - float2(c0_0));
    int2 _S55 = int2(origin_0);

#line 570
    int3 _S56 = int3(_S55 + c0_0, int(0));
    int3 _S57 = int3(_S55 + int2(_S54.x, c0_0.y), int(0));
    int3 _S58 = int3(_S55 + int2(c0_0.x, _S54.y), int(0));
    int3 _S59 = int3(_S55 + _S54, int(0));
    float3 _S60 = float3(f_2.x) ;

#line 574
    return mix(mix(((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S56)).xy), uint(((_S56)).z))).xyz, ((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S57)).xy), uint(((_S57)).z))).xyz, _S60), mix(((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S58)).xy), uint(((_S58)).z))).xyz, ((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S59)).xy), uint(((_S59)).z))).xyz, _S60), float3(f_2.y) );
}


float3 sampleProbeGgxCone_0(uint probeIdx_3, uint atlasCols_2, float3 reflDir_0, float3 surfN_0, float rough_0, KernelContext_0 thread* kernelContext_5)
{
    thread float3 t_3;

#line 580
    thread float3 b_1;
    basis_0(reflDir_0, &t_3, &b_1);

    float _S61 = clamp(rough_0 * rough_0 * 0.75f, 0.039999999105930328f, 0.55000001192092896f);

#line 583
    float3 _S62 = sampleProbeOctBilinear_0(probeIdx_3, atlasCols_2, reflDir_0, kernelContext_5);

#line 590
    float3 _S63 = _S62 * float3(0.40000000596046448f) ;

#line 590
    uint k_2 = 0U;

#line 590
    float3 sum_2 = _S63;

#line 590
    float wSum_0 = 0.40000000596046448f;


    for(;;)
    {

#line 593
        if(k_2 < 4U)
        {
        }
        else
        {

#line 593
            break;
        }
        float3 d_1 = normalize(reflDir_0 + (t_3 * float3(OFFSETS_0[k_2].x)  + b_1 * float3(OFFSETS_0[k_2].y) ) * float3(_S61) );
        float _S64 = dot(d_1, surfN_0);

#line 596
        float3 d_2;

#line 596
        if(_S64 < 0.019999999552965164f)
        {

#line 596
            d_2 = normalize(d_1 + surfN_0 * float3((0.019999999552965164f - _S64)) );

#line 596
        }
        else
        {

#line 596
            d_2 = d_1;

#line 596
        }

#line 596
        float3 _S65 = sampleProbeOctBilinear_0(probeIdx_3, atlasCols_2, d_2, kernelContext_5);

        float3 sum_3 = sum_2 + _S65 * float3(0.15000000596046448f) ;
        float wSum_1 = wSum_0 + 0.15000000596046448f;

#line 593
        k_2 = k_2 + 1U;

#line 593
        sum_2 = sum_3;

#line 593
        wSum_0 = wSum_1;

#line 593
    }

#line 601
    return sum_2 / float3(wSum_0) ;
}


#line 184 "shaders/include/rc_common.slang"
float3 rcLoadBentNormal_0(float device* shBuf_1, uint probeIdx_4)
{
    uint o_3 = probeIdx_4 * 32U + 27U;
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
    float3 _S66;
    if(l_0 > maxRad_0)
    {

#line 233
        _S66 = c_1 * float3((maxRad_0 / l_0)) ;

#line 233
    }
    else
    {

#line 233
        _S66 = c_1;

#line 233
    }

#line 233
    return _S66;
}


#line 200 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_1)
{
    uint state_0 = v_1 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 325 "shaders/aerion/rc_gather.slang"
uint hashCell_0(float3 pos_1, float3 n_5, float3 camOrg_0, float baseCell_0, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_0) / max(baseCell_0 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S67 = int3(floor(pos_1 / float3(max(baseCell_0 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S68 = an_0.x;

#line 333
    float _S69 = an_0.y;

#line 333
    bool _S70;

#line 333
    if(_S68 >= _S69)
    {

#line 333
        _S70 = _S68 >= (an_0.z);

#line 333
    }
    else
    {

#line 333
        _S70 = false;

#line 333
    }

#line 333
    uint nq_0;

#line 333
    if(_S70)
    {

#line 333
        if((n_5.x) >= 0.0f)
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
        if(_S69 >= (an_0.z))
        {

#line 334
            if((n_5.y) >= 0.0f)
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
            if((n_5.z) >= 0.0f)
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


    uint _S71 = (as_type<uint>((_S67.x)));

#line 336
    uint _S72 = (as_type<uint>((_S67.y)));

#line 336
    uint _S73 = (as_type<uint>((_S67.z)));

#line 336
    uint h1_0 = rcPcg_0(((((_S71 * 73856093U) ^ (_S72 * 19349663U)) ^ (_S73 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S71 * 2246822519U + _S72 * 3266489917U + _S73 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 370
void hashDeposit_0(float3 pos_2, float3 n_6, float3 camOrg_1, float baseCell_1, float3 rad_0, KernelContext_0 thread* kernelContext_6)
{

    float3 _S74 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_1;
    uint _S75 = hashCell_0(pos_2, n_6, camOrg_1, baseCell_1, &sig_1);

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
        uint idx_1 = (_S75 + probe_0) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_6->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_1, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 380
        bool _S76;
        if(prev_0 == 0U)
        {

#line 381
            _S76 = true;

#line 381
        }
        else
        {

#line 381
            _S76 = prev_0 == sig_1;

#line 381
        }

#line 381
        if(_S76)
        {

            uint _S77 = 4U * idx_1;

#line 384
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S77 + 3U))), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S78 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+_S77)), uint(_S74.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S79 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S77 + 1U))), uint(_S74.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S80 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S77 + 2U))), uint(_S74.z * 1024.0f + 0.5f), memory_order_relaxed);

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
float evalMicroGtao_0(uint2 px_3, uint w_2, uint h_2, float3 p_3, float3 n_7, float z_0, float3 camOrg_2, float tanHalf_0, float aspect_1, float aoRadius_0, float aoStrength_0, uint frameIdx_0, KernelContext_0 thread* kernelContext_7)
{
    float _S81 = min(aoRadius_0, 0.34999999403953552f);

#line 249
    bool _S82;
    if(_S81 <= 0.0010000000474974513f)
    {

#line 250
        _S82 = true;

#line 250
    }
    else
    {

#line 250
        _S82 = aoStrength_0 <= 0.0010000000474974513f;

#line 250
    }

#line 250
    if(_S82)
    {

#line 250
        _S82 = true;

#line 250
    }
    else
    {

#line 250
        _S82 = z_0 <= 9.9999997473787516e-05f;

#line 250
    }

#line 250
    if(_S82)
    {

#line 251
        return 1.0f;
    }

#line 252
    float _S83 = float(h_2);

#line 252
    float _S84 = clamp(_S81 * _S83 / max(2.0f * z_0 * tanHalf_0, 0.0010000000474974513f), 1.5f, 16.0f);
    float2 _S85 = rcBlueNoise2_0(px_3, frameIdx_0, 2U);
    float _S86 = float(w_2);

#line 254
    float invW_0 = 1.0f / _S86;
    float invH_0 = 1.0f / _S83;

#line 255
    float _S87 = pf_0(21U, kernelContext_7);

#line 255
    float _S88 = pf_0(25U, kernelContext_7);

#line 255
    float _S89 = pf_0(29U, kernelContext_7);
    float3 _S90 = float3(_S87, _S88, _S89) * float3((2.0f * invW_0 * aspect_1 * tanHalf_0)) ;

#line 256
    float _S91 = pf_0(22U, kernelContext_7);

#line 256
    float _S92 = pf_0(26U, kernelContext_7);

#line 256
    float _S93 = pf_0(30U, kernelContext_7);
    float3 _S94 = float3(_S91, _S92, _S93) * float3((-2.0f * invH_0 * tanHalf_0)) ;

#line 257
    float _S95 = pf_0(21U, kernelContext_7);

#line 257
    float _S96 = pf_0(25U, kernelContext_7);

#line 257
    float _S97 = pf_0(29U, kernelContext_7);
    float3 _S98 = float3(_S95, _S96, _S97);

#line 258
    float _S99 = pf_0(17U, kernelContext_7);

#line 258
    float3 _S100 = _S98 * float3(((-1.0f + _S99) * aspect_1 * tanHalf_0)) ;

#line 258
    float _S101 = pf_0(22U, kernelContext_7);

#line 258
    float _S102 = pf_0(26U, kernelContext_7);

#line 258
    float _S103 = pf_0(30U, kernelContext_7);
    float3 _S104 = float3(_S101, _S102, _S103);

#line 259
    float _S105 = pf_0(18U, kernelContext_7);

#line 259
    float3 _S106 = _S100 + _S104 * float3(((1.0f + _S105) * tanHalf_0)) ;

#line 259
    float _S107 = pf_0(23U, kernelContext_7);

#line 259
    float _S108 = pf_0(27U, kernelContext_7);

#line 259
    float _S109 = pf_0(31U, kernelContext_7);
    float3 _S110 = _S106 - float3(_S107, _S108, _S109);

#line 260
    uint s_1 = 0U;

#line 260
    float occSum_0 = 0.0f;

    for(;;)
    {

#line 262
        if(s_1 < 2U)
        {
        }
        else
        {

#line 262
            break;
        }
        float ang_0 = (float(s_1) + _S85.x) * 1.5707963705062866f;
        float2 _S111 = float2(cos(ang_0), sin(ang_0));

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
                float _S112;

                if(st_0 == 0U)
                {

#line 274
                    _S112 = 0.25f;

#line 274
                }
                else
                {

#line 274
                    if(st_0 == 1U)
                    {

#line 274
                        _S112 = 0.57999998331069946f;

#line 274
                    }
                    else
                    {

#line 274
                        _S112 = 1.0f;

#line 274
                    }

#line 274
                }
                float2 sp_0 = float2(px_3) + float2(0.5f)  + _S111 * float2((float(side_0) * _S84 * (_S112 * (0.64999997615814209f + 0.34999999403953552f * _S85.y)))) ;
                float _S113 = sp_0.x;

#line 276
                if(_S113 < 0.0f)
                {

#line 276
                    _S82 = true;

#line 276
                }
                else
                {

#line 276
                    _S82 = _S113 >= _S86;

#line 276
                }

#line 276
                bool _S114;

#line 276
                if(_S82)
                {

#line 276
                    _S114 = true;

#line 276
                }
                else
                {

#line 276
                    _S114 = (sp_0.y) < 0.0f;

#line 276
                }

#line 276
                bool _S115;

#line 276
                if(_S114)
                {

#line 276
                    _S115 = true;

#line 276
                }
                else
                {

#line 276
                    _S115 = (sp_0.y) >= _S83;

#line 276
                }

#line 276
                if(_S115)
                {

#line 277
                    st_0 = st_0 + 1U;

#line 272
                    continue;
                }

#line 278
                int2 _S116 = int2(sp_0);
                int3 _S117 = int3(_S116, int(0));

#line 279
                float sz_0 = ((kernelContext_7->curGuide_0).read(vec<uint,2>(((_S117)).xy), uint(((_S117)).z))).w;
                if(sz_0 <= 0.0f)
                {

#line 281
                    st_0 = st_0 + 1U;

#line 272
                    continue;
                }

#line 283
                float3 d_3 = camOrg_2 + (_S110 + float3((float(_S116.x) + 0.5f))  * _S90 + float3((float(_S116.y) + 0.5f))  * _S94) * float3(sz_0)  - p_3;
                float d2_0 = dot(d_3, d_3);

#line 284
                bool _S118;
                if(d2_0 < 9.99999997475242708e-07f)
                {

#line 285
                    _S118 = true;

#line 285
                }
                else
                {

#line 285
                    _S118 = d2_0 > (_S81 * _S81);

#line 285
                }

#line 285
                if(_S118)
                {

#line 286
                    st_0 = st_0 + 1U;

#line 272
                    continue;
                }

#line 272
                best_0 = max(best_0, saturate(dot(d_3, n_7) * rsqrt(d2_0) - 0.11999999731779099f) * saturate(1.0f - d2_0 / (_S81 * _S81)));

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
        s_1 = s_1 + 1U;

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



    float3 _S119 = float3(ao_0) ;
    return clamp(max(_S119, ((_S119 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S119 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S119), float3(0.0f) , float3(1.0f) );
}


#line 143
float3 sampleVndfWorld_0(float3 wo_0, float3 n_8, float alpha_1, float u1_0, float u2_0)
{
    thread float3 t_4;

#line 145
    thread float3 b_2;
    basis_0(n_8, &t_4, &b_2);

    float3 vh_0 = normalize(float3(alpha_1 * dot(wo_0, t_4), alpha_1 * dot(wo_0, b_2), max(dot(wo_0, n_8), 9.9999997473787516e-05f)));
    float _S120 = vh_0.x;

#line 149
    float _S121 = vh_0.y;

#line 149
    float lensq_0 = _S120 * _S120 + _S121 * _S121;

#line 149
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 150
        t1_0 = float3(- _S121, _S120, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S122 = 1.0f - a_2 * a_2;

#line 157
    float bs_0 = (1.0f - s_2) * sqrt(max(_S122, 0.0f)) + s_2 * (r_1 * sin(phi_0));
    float3 nh_0 = float3(a_2)  * t1_0 + float3(bs_0)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S122 - bs_0 * bs_0)))  * vh_0;
    float3 hL_0 = normalize(float3(alpha_1 * nh_0.x, alpha_1 * nh_0.y, max(0.0f, nh_0.z)));
    return normalize(t_4 * float3(hL_0.x)  + b_2 * float3(hL_0.y)  + n_8 * float3(hL_0.z) );
}


#line 199
float3 envRadiance_0(float3 dir_1, KernelContext_0 thread* kernelContext_8)
{
    uint ew_0 = kernelContext_8->params_0[7U];
    uint eh_0 = kernelContext_8->params_0[8U];

#line 202
    bool _S123;
    if(ew_0 == 0U)
    {

#line 203
        _S123 = true;

#line 203
    }
    else
    {

#line 203
        _S123 = eh_0 == 0U;

#line 203
    }

#line 203
    if(_S123)
    {

#line 204
        return float3(0.0f) ;
    }

    float fx_1 = fract(atan2(dir_1.z, dir_1.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S124 = eh_0 - 1U;

#line 208
    float fy_1 = clamp(acos(clamp(dir_1.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S124));
    int x0_0 = int(floor(fx_1));
    int y0_0 = int(floor(fy_1));
    float tx_0 = fx_1 - float(x0_0);
    float ty_0 = fy_1 - float(y0_0);
    int _S125 = int(ew_0);

#line 213
    int _S126 = x0_0 % _S125;

#line 213
    int _S127 = (_S126 + _S125) % _S125;

#line 213
    uint ix0_0 = uint(_S127);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S128 = iy0_0 * ew_0;

#line 217
    uint o00_0 = (_S128 + ix0_0) * 3U;
    uint o10_0 = (_S128 + ix1_0) * 3U;
    uint _S129 = min(iy0_0 + 1U, _S124) * ew_0;

#line 219
    uint o01_0 = (_S129 + ix0_0) * 3U;
    uint o11_0 = (_S129 + ix1_0) * 3U;

#line 225
    float3 _S130 = float3(tx_0) ;

#line 225
    return mix(mix(float3(kernelContext_8->envPixels_0[o00_0], kernelContext_8->envPixels_0[o00_0 + 1U], kernelContext_8->envPixels_0[o00_0 + 2U]), float3(kernelContext_8->envPixels_0[o10_0], kernelContext_8->envPixels_0[o10_0 + 1U], kernelContext_8->envPixels_0[o10_0 + 2U]), _S130), mix(float3(kernelContext_8->envPixels_0[o01_0], kernelContext_8->envPixels_0[o01_0 + 1U], kernelContext_8->envPixels_0[o01_0 + 2U]), float3(kernelContext_8->envPixels_0[o11_0], kernelContext_8->envPixels_0[o11_0 + 1U], kernelContext_8->envPixels_0[o11_0 + 2U]), _S130), float3(ty_0) );
}


#line 56
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 59
InstXform_0 loadInstXform_0(uint o_4, KernelContext_0 thread* kernelContext_9)
{
    thread InstXform_0 x_1;
    (&x_1)->r0_0 = float4((as_type<float>((kernelContext_9->instances_0[o_4]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 1U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 2U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 3U]))));
    (&x_1)->r1_0 = float4((as_type<float>((kernelContext_9->instances_0[o_4 + 4U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 5U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 6U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 7U]))));
    (&x_1)->r2_0 = float4((as_type<float>((kernelContext_9->instances_0[o_4 + 8U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 9U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 10U]))), (as_type<float>((kernelContext_9->instances_0[o_4 + 11U]))));
    return x_1;
}


#line 50
float3 vertexPos_0(uint v_2, KernelContext_0 thread* kernelContext_10)
{

#line 50
    uint _S131 = 3U * v_2;

#line 50
    return float3(kernelContext_10->positions_0[_S131], kernelContext_10->positions_0[_S131 + 1U], kernelContext_10->positions_0[_S131 + 2U]);
}


#line 68
float3 xformPoint_0(const InstXform_0 thread* x_2, float3 v_3)
{
    return float3(dot(x_2->r0_0.xyz, v_3) + x_2->r0_0.w, dot(x_2->r1_0.xyz, v_3) + x_2->r1_0.w, dot(x_2->r2_0.xyz, v_3) + x_2->r2_0.w);
}


#line 51
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_11)
{

#line 51
    uint _S132 = 3U * v_4;

#line 51
    return float3(kernelContext_11->vnormals_0[_S132], kernelContext_11->vnormals_0[_S132 + 1U], kernelContext_11->vnormals_0[_S132 + 2U]);
}




struct NormalXform_0
{
    float3 c0_1;
    float3 c1_0;
    float3 c2_0;
};


#line 73
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_3)
{
    float3 r0_1 = x_3->r0_0.xyz;
    float3 r1_1 = x_3->r1_0.xyz;
    float3 r2_1 = x_3->r2_0.xyz;
    float3 c0_2 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_2);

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
    (&nx_0)->c0_1 = c0_2 * float3(invDet_0) ;
    (&nx_0)->c1_0 = c1_1 * float3(invDet_0) ;
    (&nx_0)->c2_0 = c2_1 * float3(invDet_0) ;
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_9)
{
    return normalize(nx_1->c0_1 * float3(n_9.x)  + nx_1->c1_0 * float3(n_9.y)  + nx_1->c2_0 * float3(n_9.z) );
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_4, float3 n_10)
{
    float l_1 = dot(n_10, n_10);
    if(l_1 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S133 = n_10 * float3(rsqrt(l_1)) ;
    return float3(- min(dot(d_4, _S133), 0.0f))  * _S133;
}

float3 shadingPointOffset_0(float3 p_4, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S134 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S135 = float3(b1_0) ;

#line 20
    float3 _S136 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S134 * n0_0 + _S135 * n1_0 + _S136 * n2_0, ng_0)) < 0.0f)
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
    return p_4 + _S134 * terminatorLift_0(p_4 - p0_0, float3(s_3)  * n0_0) + _S135 * terminatorLift_0(p_4 - p1_0, float3(s_3)  * n1_0) + _S136 * terminatorLift_0(p_4 - p2_0, float3(s_3)  * n2_0);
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
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_12)
{

#line 53
    return kernelContext_12->lights_0[kernelContext_12->params_0[5U] * 20U + 5888U + 2U * inst_0];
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
float shadowSimple_0(float3 org_1, float3 dir_2, float maxT_0, KernelContext_0 thread* kernelContext_13)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_2;
    (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
    (&ray_0)->TMax_0 = maxT_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_13->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
    bool _S137 = ((&q_0)->next());
    uint _S138 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 406
    float _S139;

#line 406
    if(_S138 == 1U)
    {

#line 406
        _S139 = 0.0f;

#line 406
    }
    else
    {

#line 406
        _S139 = 1.0f;

#line 406
    }

#line 406
    return _S139;
}


#line 298
uint sampleAlias_0(uint count_0, float u_2, KernelContext_0 thread* kernelContext_14)
{
    float s_4 = u_2 * float(count_0);
    uint _S140 = min(uint(s_4), count_0 - 1U);

    uint base_0 = 2U * _S140;

#line 303
    uint _S141;
    if((s_4 - float(_S140)) < (kernelContext_14->emitCdf_0)[base_0])
    {

#line 304
        _S141 = _S140;

#line 304
    }
    else
    {

#line 304
        _S141 = (as_type<uint>((kernelContext_14->emitCdf_0[base_0 + 1U])));

#line 304
    }

#line 304
    return _S141;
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
    float t_5 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_5 * t_5 * (3.0f - 2.0f * t_5) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 421
float3 shadeSpecDirectOnly_0(uint instIdx_0, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, bool includeEm_0, uint seed_1, KernelContext_0 thread* kernelContext_15)
{

#line 421
    float3 wi_0;

#line 421
    float dist_0;

#line 421
    bool _S142;

    float3 _S143 = float3(0.0f) ;
    float3 _S144 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 424
    uint _S145 = recvMask_0(instIdx_0, kernelContext_15);

    uint _S146 = kernelContext_15->params_0[5U];

#line 426
    uint li_0 = 0U;

#line 426
    float3 directIrr_0 = _S143;
    for(;;)
    {

#line 427
        if(li_0 < _S146)
        {
        }
        else
        {

#line 427
            break;
        }
        uint o_5 = li_0 * 20U;
        uint kind_0 = kernelContext_15->lights_0[o_5];
        if(kind_0 == 3U)
        {

#line 431
            _S142 = true;

#line 431
        }
        else
        {

#line 431
            _S142 = (kernelContext_15->lights_0[o_5 + 14U] & _S145) == 0U;

#line 431
        }

#line 431
        if(_S142)
        {

#line 432
            li_0 = li_0 + 1U;

#line 427
            continue;
        }

#line 433
        float3 col_1 = float3((as_type<float>((kernelContext_15->lights_0[o_5 + 1U]))), (as_type<float>((kernelContext_15->lights_0[o_5 + 2U]))), (as_type<float>((kernelContext_15->lights_0[o_5 + 3U])))) * float3((as_type<float>((kernelContext_15->lights_0[o_5 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_15->lights_0[o_5 + 5U]))), (as_type<float>((kernelContext_15->lights_0[o_5 + 6U]))), (as_type<float>((kernelContext_15->lights_0[o_5 + 7U]))));

#line 434
        float3 liRad_0;



        if(kind_0 == 1U)
        {

#line 438
            wi_0 = - normalize(vec_0);

#line 438
            dist_0 = 1.00000001504746622e+30f;

#line 438
            liRad_0 = col_1;

#line 438
        }
        else
        {

#line 446
            float3 toL_0 = vec_0 - hitP_0;
            float _S147 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S147);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_1 / float3(_S147) ;
            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_15->lights_0[o_5 + 8U]))), (as_type<float>((kernelContext_15->lights_0[o_5 + 9U]))), (as_type<float>((kernelContext_15->lights_0[o_5 + 10U])))), - wi_1) * (as_type<float>((kernelContext_15->lights_0[o_5 + 11U]))) + (as_type<float>((kernelContext_15->lights_0[o_5 + 12U]))));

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
            float3 _S148 = wi_0;

#line 437
            wi_0 = wi_1;

#line 437
            dist_0 = dist_1;

#line 437
            liRad_0 = _S148;
        }

#line 458
        float c_3 = dot(hitN_0, wi_0);

#line 458
        float3 directIrr_1;
        if(c_3 > 0.0f)
        {

#line 459
            float _S149 = shadowSimple_0(_S144, wi_0, dist_0 * 0.99900001287460327f, kernelContext_15);


            if(_S149 > 0.0f)
            {

#line 462
                directIrr_1 = directIrr_0 + liRad_0 * float3((c_3 * _S149 / 3.1415927410125732f)) ;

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
    uint emitterCount_0 = kernelContext_15->params_0[6U];
    if(emitterCount_0 > 0U)
    {
        bool _S150 = emitterCount_0 <= 4U;

#line 469
        if(_S150)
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

            if(_S150)
            {

#line 472
                lo_0 = ei_0;

#line 472
            }
            else
            {

#line 472
                uint _S151 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), kernelContext_15);

#line 472
                lo_0 = _S151;

#line 472
            }
            uint e_0 = lo_0 * 16U;
            float3 a_3 = float3(kernelContext_15->emitters_0[e_0], kernelContext_15->emitters_0[e_0 + 1U], kernelContext_15->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_15->emitters_0[e_0 + 3U], kernelContext_15->emitters_0[e_0 + 4U], kernelContext_15->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_15->emitters_0[e_0 + 6U], kernelContext_15->emitters_0[e_0 + 7U], kernelContext_15->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_15->emitters_0[e_0 + 9U], kernelContext_15->emitters_0[e_0 + 10U], kernelContext_15->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_15->emitters_0[e_0 + 12U];
            if(_S150)
            {

#line 479
                dist_0 = 1.0f;

#line 479
            }
            else
            {

#line 479
                dist_0 = max(kernelContext_15->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 479
            }

            float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
            float u2_1 = hash01_0(seed_1 + 37U + ei_0 * 53U);

            float3 toL_1 = a_3 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S152 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
            float dist_2 = sqrt(_S152);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_3, cTri_0 - a_3)), wi_2));
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_15->emitters_0[e_0 + 15U]);
            if(cosi_1 > 0.0f)
            {

#line 491
                _S142 = cosl_1 > 9.9999997473787516e-06f;

#line 491
            }
            else
            {

#line 491
                _S142 = false;

#line 491
            }

#line 491
            bool _S153;

#line 491
            if(_S142)
            {

#line 491
                _S153 = sp_1 > 0.0f;

#line 491
            }
            else
            {

#line 491
                _S153 = false;

#line 491
            }

#line 491
            if(_S153)
            {

#line 491
                float _S154 = shadowSimple_0(_S144, wi_2, dist_2 * 0.99900001287460327f, kernelContext_15);


                if(_S154 > 0.0f)
                {

#line 494
                    wi_0 = directIrr_0 + le_0 * float3((_S154 * area_0 * cosi_1 * cosl_1 * sp_1 / (3.1415927410125732f * _S152 * dist_0))) ;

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
        wi_0 = _S143;

#line 499
    }

#line 499
    return wi_0 + float3((1.0f - hitMetal_0))  * hitAlb_0 * directIrr_0;
}


#line 344
bool hashQuery_0(float3 pos_3, float3 n_11, float3 camOrg_3, float baseCell_2, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_16)
{
    thread uint sig_2;
    uint _S155 = hashCell_0(pos_3, n_11, camOrg_3, baseCell_2, &sig_2);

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
        uint idx_2 = (_S155 + probe_1) & 262143U;
        uint device* _S156 = kernelContext_16->hashKeys_0+idx_2;

#line 351
        uint k_3 = *_S156;
        if((*_S156) == sig_2)
        {
            uint _S157 = 4U * idx_2;
            if(kernelContext_16->hashRadiance_0[_S157 + 3U] > 0.05000000074505806f)
            {
                *outRad_0 = float3(kernelContext_16->hashRadiance_0[_S157], kernelContext_16->hashRadiance_0[_S157 + 1U], kernelContext_16->hashRadiance_0[_S157 + 2U]);
                return true;
            }
            *outRad_0 = float3(0.0f) ;
            return false;
        }
        if(k_3 == 0U)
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
float3 cosineHemisphere_0(float u1_1, float u2_2, float3 n_12)
{
    float r_2 = sqrt(max(u1_1, 0.0f));
    float phi_1 = 6.2831854820251465f * u2_2;
    float x_4 = r_2 * cos(phi_1);
    float y_3 = r_2 * sin(phi_1);
    float z_1 = sqrt(max(1.0f - u1_1, 0.0f));
    thread float3 t_6;

#line 416
    thread float3 b_4;
    basis_0(n_12, &t_6, &b_4);
    return normalize(t_6 * float3(x_4)  + b_4 * float3(y_3)  + n_12 * float3(z_1) );
}


#line 502
float3 shadeSpecOpaqueHit_0(uint instIdx_1, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, bool includeEm_1, float3 camOrg_4, float baseCell_3, bool useCache_0, uint seed_2, KernelContext_0 thread* kernelContext_17)
{

#line 502
    float3 _S158 = shadeSpecDirectOnly_0(instIdx_1, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, includeEm_1, seed_2, kernelContext_17);


    float3 _S159 = float3(0.0f) ;

#line 505
    thread float3 cached_0 = _S159;

#line 505
    bool cacheHit_0;
    if(useCache_0)
    {

#line 506
        bool _S160 = hashQuery_0(hitP_1, hitN_1, camOrg_4, baseCell_3, &cached_0, kernelContext_17);

#line 506
        cacheHit_0 = _S160;

#line 506
    }
    else
    {

#line 506
        cacheHit_0 = false;

#line 506
    }


    bool _S161 = !cacheHit_0;

#line 509
    if(_S161)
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
        (&bq_0)->reset({ (br_0.Origin_0), (br_0.Direction_0), (br_0.TMin_0), (br_0.TMax_0) }, (kernelContext_17->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S162 = ((&bq_0)->next());

        uint _S163 = (_slang_committed_intersection_type_to_uint((&bq_0)->get_committed_intersection_type()));

#line 521
        float3 fresh_0;

#line 521
        if(_S163 != 1U)
        {

#line 521
            bool hasEnv_0;

            if(kernelContext_17->params_0[7U] > 0U)
            {

#line 523
                hasEnv_0 = kernelContext_17->params_0[8U] > 0U;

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
                float3 _S164 = envRadiance_0(bDir_0, kernelContext_17);

#line 524
                fresh_0 = _S164;

#line 524
            }
            else
            {

#line 524
                float _S165 = pf_0(14U, kernelContext_17);

#line 524
                float _S166 = pf_0(15U, kernelContext_17);

#line 524
                float _S167 = pf_0(16U, kernelContext_17);

#line 524
                fresh_0 = float3(_S165, _S166, _S167);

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
            uint bvo_0 = kernelContext_17->instances_0[binst_0];
            uint btri_0 = kernelContext_17->instances_0[binst_0 + 1U] + 3U * bp_0;
            uint bmi_0 = kernelContext_17->instances_0[binst_0 + 2U] * 44U;
            uint bi0_0 = kernelContext_17->indices_0[btri_0] + bvo_0;
            uint bi1_0 = kernelContext_17->indices_0[btri_0 + 1U] + bvo_0;
            uint bi2_0 = kernelContext_17->indices_0[btri_0 + 2U] + bvo_0;

#line 537
            InstXform_0 _S168 = loadInstXform_0(binst_0 + 4U, kernelContext_17);

#line 537
            float3 _S169 = vertexPos_0(bi0_0, kernelContext_17);

#line 537
            thread InstXform_0 _S170 = _S168;

#line 537
            float3 _S171 = xformPoint_0(&_S170, _S169);

#line 537
            float3 _S172 = vertexPos_0(bi1_0, kernelContext_17);

#line 537
            thread InstXform_0 _S173 = _S168;

#line 537
            float3 _S174 = xformPoint_0(&_S173, _S172);

#line 537
            float3 _S175 = vertexPos_0(bi2_0, kernelContext_17);

#line 537
            thread InstXform_0 _S176 = _S168;

#line 537
            float3 _S177 = xformPoint_0(&_S176, _S175);

#line 542
            float _S178 = bb_0.x;

#line 542
            float _S179 = bb_0.y;

#line 542
            float3 bHitP_0 = float3((1.0f - _S178 - _S179))  * _S171 + float3(_S178)  * _S174 + float3(_S179)  * _S177;
            float3 bng_0 = normalize(cross(_S174 - _S171, _S177 - _S171));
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
            float3 bAlb_0 = float3(kernelContext_17->materials_0[bmi_0], kernelContext_17->materials_0[bmi_0 + 1U], kernelContext_17->materials_0[bmi_0 + 2U]);
            float3 bEm_0 = float3(kernelContext_17->materials_0[bmi_0 + 3U], kernelContext_17->materials_0[bmi_0 + 4U], kernelContext_17->materials_0[bmi_0 + 5U]);
            float bMet_0 = kernelContext_17->materials_0[bmi_0 + 6U];
            thread float3 bCached_0 = _S159;
            if(useCache_0)
            {

#line 549
                bool _S180 = hashQuery_0(bHitP_0, fresh_0, camOrg_4, baseCell_3, &bCached_0, kernelContext_17);

#line 549
            }

#line 549
            float3 _S181 = shadeSpecDirectOnly_0(bi_0, bHitP_0, fresh_0, fresh_0, bAlb_0, bEm_0, bMet_0, false, seed_2 + 173U, kernelContext_17);

#line 549
            fresh_0 = _S181 + float3((1.0f - bMet_0))  * bAlb_0 * bCached_0;

#line 521
        }

#line 554
        if(useCache_0)
        {

#line 554
            hashDeposit_0(hitP_1, hitN_1, camOrg_4, baseCell_3, fresh_0, kernelContext_17);

#line 554
        }

        if(_S161)
        {

#line 557
            cached_0 = fresh_0;

#line 556
        }

#line 509
    }

#line 559
    return _S158 + float3((1.0f - hitMetal_1))  * hitAlb_1 * cached_0;
}


#line 605
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_5, float baseCell_4, bool useCache_1, uint seed_3, float lambda_0, bool includeEm0_0, KernelContext_0 thread* kernelContext_18)
{

#line 605
    bool incEm_0;

    if(kernelContext_18->params_0[7U] > 0U)
    {

#line 607
        incEm_0 = kernelContext_18->params_0[8U] > 0U;

#line 607
    }
    else
    {

#line 607
        incEm_0 = false;

#line 607
    }

#line 607
    float _S182 = pf_0(14U, kernelContext_18);

#line 607
    float _S183 = pf_0(15U, kernelContext_18);

#line 607
    float _S184 = pf_0(16U, kernelContext_18);
    float3 _S185 = float3(_S182, _S183, _S184);

#line 608
    float3 _S186 = curOrg_0;

#line 608
    float3 _S187 = curDir_0;

#line 608
    uint bounce_0 = 0U;

#line 608
    float3 _S188 = thr_0;

    for(;;)
    {

#line 610
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 610
            break;
        }
        if((max(_S188.x, max(_S188.y, _S188.z))) < 0.0010000000474974513f)
        {

#line 613
            return float3(0.0f) ;
        }

#line 614
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S186;
        (&ray_1)->Direction_0 = _S187;
        (&ray_1)->TMin_0 = 0.0010000000474974513f;
        (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_18->scene_0), (12U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S189 = ((&q_1)->next());
        uint _S190 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 622
        if(_S190 != 1U)
        {

#line 623
            if(incEm_0)
            {

#line 623
                float3 _S191 = envRadiance_0(_S187, kernelContext_18);

#line 623
                _S186 = _S191;

#line 623
            }
            else
            {

#line 623
                _S186 = _S185;

#line 623
            }

#line 623
            return _S188 * _S186;
        }
        uint instIdx_2 = ((&q_1)->get_committed_instance_id());
        uint prim_0 = ((&q_1)->get_committed_primitive_id());
        float2 bary_0 = ((&q_1)->get_committed_triangle_barycentric_coord());
        uint inst_1 = instIdx_2 * 16U;
        uint vo_0 = kernelContext_18->instances_0[inst_1];
        uint tri_0 = kernelContext_18->instances_0[inst_1 + 1U] + 3U * prim_0;
        uint mi_0 = kernelContext_18->instances_0[inst_1 + 2U] * 44U;
        uint i0_0 = kernelContext_18->indices_0[tri_0] + vo_0;
        uint i1_0 = kernelContext_18->indices_0[tri_0 + 1U] + vo_0;
        uint i2_0 = kernelContext_18->indices_0[tri_0 + 2U] + vo_0;

#line 634
        InstXform_0 _S192 = loadInstXform_0(inst_1 + 4U, kernelContext_18);

#line 634
        float3 _S193 = vertexPos_0(i0_0, kernelContext_18);

#line 634
        thread InstXform_0 _S194 = _S192;

#line 634
        float3 _S195 = xformPoint_0(&_S194, _S193);

#line 634
        float3 _S196 = vertexPos_0(i1_0, kernelContext_18);

#line 634
        thread InstXform_0 _S197 = _S192;

#line 634
        float3 _S198 = xformPoint_0(&_S197, _S196);

#line 634
        float3 _S199 = vertexPos_0(i2_0, kernelContext_18);

#line 634
        thread InstXform_0 _S200 = _S192;

#line 634
        float3 _S201 = xformPoint_0(&_S200, _S199);

#line 639
        float b1_1 = bary_0.x;
        float b2_1 = bary_0.y;
        float b0_0 = 1.0f - b1_1 - b2_1;

#line 641
        float3 _S202 = float3(b0_0) ;

#line 641
        float3 _S203 = float3(b1_1) ;

#line 641
        float3 _S204 = float3(b2_1) ;
        float3 hitP_2 = _S202 * _S195 + _S203 * _S198 + _S204 * _S201;
        float3 ng_1 = normalize(cross(_S198 - _S195, _S201 - _S195));
        bool outside_0 = (dot(ng_1, _S187)) <= 0.0f;

#line 644
        float3 ngFace_0;
        if(outside_0)
        {

#line 645
            ngFace_0 = ng_1;

#line 645
        }
        else
        {

#line 645
            ngFace_0 = - ng_1;

#line 645
        }

#line 645
        float3 _S205 = vertexNormal_0(i0_0, kernelContext_18);

#line 645
        float3 _S206 = vertexNormal_0(i1_0, kernelContext_18);

#line 645
        float3 _S207 = vertexNormal_0(i2_0, kernelContext_18);

#line 650
        float3 nsObj_0 = _S202 * _S205 + _S203 * _S206 + _S204 * _S207;

#line 650
        float3 nFace_0;

#line 650
        float3 hitAlb_2;

#line 650
        float3 hitP_3;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 651
            thread InstXform_0 _S208 = _S192;

#line 651
            NormalXform_0 _S209 = makeNormalXform_0(&_S208);

#line 651
            thread NormalXform_0 _S210 = _S209;

#line 651
            float3 _S211 = xformNormal_0(&_S210, _S205);

#line 651
            thread NormalXform_0 _S212 = _S209;

#line 651
            float3 _S213 = xformNormal_0(&_S212, _S206);

#line 651
            thread NormalXform_0 _S214 = _S209;

#line 651
            float3 _S215 = xformNormal_0(&_S214, _S207);

#line 657
            float3 ns_0 = normalize(_S202 * _S211 + _S203 * _S213 + _S204 * _S215);
            if((dot(ns_0, ng_1)) < 0.0f)
            {

#line 658
                nFace_0 = - ns_0;

#line 658
            }
            else
            {

#line 658
                nFace_0 = ns_0;

#line 658
            }
            if(outside_0)
            {

#line 659
                hitAlb_2 = nFace_0;

#line 659
            }
            else
            {

#line 659
                hitAlb_2 = - nFace_0;

#line 659
            }
            if(outside_0)
            {

#line 660
                hitP_3 = shadingPointOffset_0(hitP_2, _S195, _S198, _S201, _S211, _S213, _S215, b1_1, b2_1, ngFace_0);

#line 660
            }
            else
            {

#line 660
                hitP_3 = hitP_2;

#line 660
            }

#line 660
            nFace_0 = hitAlb_2;

#line 651
        }
        else
        {

#line 651
            nFace_0 = ngFace_0;

#line 651
            hitP_3 = hitP_2;

#line 651
        }

#line 663
        float3 hitAlb_3 = float3(kernelContext_18->materials_0[mi_0], kernelContext_18->materials_0[mi_0 + 1U], kernelContext_18->materials_0[mi_0 + 2U]);
        float3 hitEm_2 = float3(kernelContext_18->materials_0[mi_0 + 3U], kernelContext_18->materials_0[mi_0 + 4U], kernelContext_18->materials_0[mi_0 + 5U]);
        float hitMetal_2 = kernelContext_18->materials_0[mi_0 + 6U];
        float hitRough_0 = kernelContext_18->materials_0[mi_0 + 7U];
        uint texBase_0 = uint(kernelContext_18->materials_0[mi_0 + 10U]);
        uint texMR_0 = uint(kernelContext_18->materials_0[mi_0 + 11U]);
        uint texEm_0 = uint(kernelContext_18->materials_0[mi_0 + 12U]);
        bool _S216 = texBase_0 > 0U;

#line 670
        bool _S217;

#line 670
        if(_S216)
        {

#line 670
            _S217 = true;

#line 670
        }
        else
        {

#line 670
            _S217 = texMR_0 > 0U;

#line 670
        }

#line 670
        bool _S218;

#line 670
        if(_S217)
        {

#line 670
            _S218 = true;

#line 670
        }
        else
        {

#line 670
            _S218 = texEm_0 > 0U;

#line 670
        }

#line 670
        float3 hitEm_3;

#line 670
        float hitMetal_3;

#line 670
        float hitRough_1;

#line 670
        if(_S218)
        {
            uint _S219 = 8U * i0_0;
            uint _S220 = 8U * i1_0;
            uint _S221 = 8U * i2_0;

#line 674
            float2 uv_1 = float2(b0_0)  * float2(kernelContext_18->uvs_0[_S219], kernelContext_18->uvs_0[_S219 + 1U]) + float2(b1_1)  * float2(kernelContext_18->uvs_0[_S220], kernelContext_18->uvs_0[_S220 + 1U]) + float2(b2_1)  * float2(kernelContext_18->uvs_0[_S221], kernelContext_18->uvs_0[_S221 + 1U]);
            if(_S216)
            {

#line 675
                hitAlb_2 = hitAlb_3 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 675
            }
            else
            {

#line 675
                hitAlb_2 = hitAlb_3;

#line 675
            }



            if(texMR_0 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_18->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 684
                hitMetal_3 = hitMetal_2 * hRM_0.y;

#line 684
                hitRough_1 = hitRough_2;

#line 679
            }
            else
            {

#line 679
                hitMetal_3 = hitMetal_2;

#line 679
                hitRough_1 = hitRough_0;

#line 679
            }

#line 687
            if(texEm_0 > 0U)
            {

#line 687
                hitEm_3 = hitEm_2 * (((&kernelContext_18->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 687
            }
            else
            {

#line 687
                hitEm_3 = hitEm_2;

#line 687
            }

#line 670
        }
        else
        {

#line 670
            hitMetal_3 = hitMetal_2;

#line 670
            hitRough_1 = hitRough_0;

#line 670
            hitAlb_2 = hitAlb_3;

#line 670
            hitEm_3 = hitEm_2;

#line 670
        }

#line 692
        float hitTrans_0 = kernelContext_18->materials_0[mi_0 + 8U];
        float _S222 = max(kernelContext_18->materials_0[mi_0 + 9U], 1.0010000467300415f);
        float hitDisp_0 = kernelContext_18->materials_0[mi_0 + 21U];

#line 694
        bool _S223;
        if(lambda_0 >= 0.0f)
        {

#line 695
            _S223 = hitDisp_0 > 9.9999997473787516e-05f;

#line 695
        }
        else
        {

#line 695
            _S223 = false;

#line 695
        }

#line 695
        float hitIor_0;

#line 695
        if(_S223)
        {

#line 695
            hitIor_0 = dispersiveIor_0(_S222, hitDisp_0, lambda_0);

#line 695
        }
        else
        {

#line 695
            hitIor_0 = _S222;

#line 695
        }

        uint bSeed_0 = seed_3 + bounce_0 * 97U;

#line 697
        bool _S224;

        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 699
            _S224 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_3));

#line 699
        }
        else
        {

#line 699
            _S224 = false;

#line 699
        }

#line 699
        bool _S225;

#line 699
        float3 hHit_0;

#line 699
        float3 hHit_1;

#line 699
        float3 refl_0;

#line 699
        if(_S224)
        {

#line 699
            float eta_1;

            if(outside_0)
            {

#line 701
                eta_1 = hitIor_0;

#line 701
            }
            else
            {

#line 701
                eta_1 = 1.0f / hitIor_0;

#line 701
            }
            float3 woHit_0 = - _S187;
            float _S226 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 704
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S226, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 704
            }
            else
            {

#line 704
                hHit_0 = nFace_0;

#line 704
            }
            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 705
                hHit_1 = nFace_0;

#line 705
            }
            else
            {

#line 705
                hHit_1 = hHit_0;

#line 705
            }
            float _S227 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S227, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S228 = rHit_0 * rHit_0;

#line 709
            float kHit_0 = 1.0f - _S228 * (1.0f - _S227 * _S227);
            if(kHit_0 <= 0.0f)
            {

#line 710
                _S225 = true;

#line 710
            }
            else
            {

#line 710
                _S225 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 710
            }

#line 710
            float3 _S229;

#line 710
            float3 _S230;

#line 710
            if(_S225)
            {
                float3 refl_1 = normalize(reflect(_S187, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 713
                    refl_0 = normalize(reflect(_S187, ngFace_0));

#line 713
                }
                else
                {

#line 713
                    refl_0 = refl_1;

#line 713
                }

#line 712
                float3 _S231 = refl_0;

#line 712
                refl_0 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 712
                _S229 = _S231;

#line 712
                _S230 = _S188;

#line 710
            }
            else
            {

#line 719
                float3 _S232 = - woHit_0 * float3(rHit_0) ;

#line 719
                float3 refr_0 = normalize(_S232 + float3((rHit_0 * _S227 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S233 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S228 * (1.0f - _S233 * _S233);
                    if(kG_0 <= 0.0f)
                    {
                        float3 _S234 = normalize(reflect(_S187, ngFace_0));

#line 726
                        _S186 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 726
                        _S187 = _S234;

                        bounce_0 = bounce_0 + 1U;

#line 610
                        continue;
                    }

#line 610
                    refl_0 = normalize(_S232 + float3((rHit_0 * _S233 - sqrt(kG_0)))  * ngFace_0);

#line 720
                }
                else
                {

#line 720
                    refl_0 = refr_0;

#line 720
                }

#line 734
                float3 _S235 = _S188 * (hitAlb_2 * float3(_S228) );

#line 719
                float3 _S236 = refl_0;

#line 719
                refl_0 = hitP_3 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 719
                _S229 = _S236;

#line 719
                _S230 = _S235;

#line 710
            }

#line 710
            _S186 = refl_0;

#line 710
            _S187 = _S229;

#line 710
            _S188 = _S230;

#line 736
            bounce_0 = bounce_0 + 1U;

#line 610
            continue;
        }

#line 739
        if(hitMetal_3 > 0.69999998807907104f)
        {

#line 739
            _S225 = hitRough_1 < 0.34999999403953552f;

#line 739
        }
        else
        {

#line 739
            _S225 = false;

#line 739
        }

#line 739
        bool _S237;

#line 739
        if(_S225)
        {

#line 739
            _S237 = bounce_0 < 7U;

#line 739
        }
        else
        {

#line 739
            _S237 = false;

#line 739
        }

#line 739
        if(_S237)
        {
            float3 woHit_1 = - _S187;
            float _S238 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 743
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S238, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 743
            }
            else
            {

#line 743
                hHit_0 = nFace_0;

#line 743
            }
            if((dot(woHit_1, hHit_0)) <= 0.0f)
            {

#line 744
                hHit_1 = nFace_0;

#line 744
            }
            else
            {

#line 744
                hHit_1 = hHit_0;

#line 744
            }
            float3 refl_2 = normalize(reflect(_S187, hHit_1));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 746
                refl_0 = normalize(reflect(_S187, ngFace_0));

#line 746
            }
            else
            {

#line 746
                refl_0 = refl_2;

#line 746
            }

            float3 _S239 = _S188 * schlick_0(hitAlb_2, max(dot(woHit_1, hHit_1), 9.9999997473787516e-05f));

#line 748
            _S186 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 748
            _S187 = refl_0;

#line 748
            _S188 = _S239;


            bounce_0 = bounce_0 + 1U;

#line 610
            continue;
        }

#line 754
        if(bounce_0 > 0U)
        {

#line 754
            incEm_0 = true;

#line 754
        }
        else
        {

#line 754
            incEm_0 = includeEm0_0;

#line 754
        }

#line 754
        float3 _S240 = shadeSpecOpaqueHit_0(instIdx_2, hitP_3, ngFace_0, nFace_0, hitAlb_2, hitEm_3, hitMetal_3, incEm_0, camOrg_5, baseCell_4, useCache_1, bSeed_0, kernelContext_18);
        return _S188 * _S240;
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


#line 762
[[kernel]] void rc_gather(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(3)]], texture2d<float, access::sample> curGuide_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(4)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], uint device* lights_1 [[buffer(6)]], uint device* rcParams_1 [[buffer(14)]], texture2d<uint, access::sample> rcTileAdaptive_1 [[texture(0)]], uint device* rcProbeHeaders_1 [[buffer(15)]], float device* rcProbeSh_1 [[buffer(16)]], texture2d<float, access::sample> rcProbeFiltered_1 [[texture(1)]], uint device* hashKeys_1 [[buffer(17)]], uint device* hashAccum_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(9)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], float device* hashRadiance_1 [[buffer(19)]], float device* beautyOut_1 [[buffer(20)]], float device* lightingOut_1 [[buffer(21)]])
{

#line 762
    thread KernelContext_0 kernelContext_19;

#line 762
    (&kernelContext_19)->params_0 = params_1;

#line 762
    (&kernelContext_19)->curIds_0 = curIds_1;

#line 762
    (&kernelContext_19)->curGuide_0 = curGuide_1;

#line 762
    (&kernelContext_19)->texSpecOut_0 = texSpecOut_1;

#line 762
    (&kernelContext_19)->texIndirectOut_0 = texIndirectOut_1;

#line 762
    (&kernelContext_19)->albedoDepth_0 = albedoDepth_1;

#line 762
    (&kernelContext_19)->materials_0 = materials_1;

#line 762
    (&kernelContext_19)->lights_0 = lights_1;

#line 762
    (&kernelContext_19)->rcParams_0 = rcParams_1;

#line 762
    (&kernelContext_19)->rcTileAdaptive_0 = rcTileAdaptive_1;

#line 762
    (&kernelContext_19)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 762
    (&kernelContext_19)->rcProbeSh_0 = rcProbeSh_1;

#line 762
    (&kernelContext_19)->rcProbeFiltered_0 = rcProbeFiltered_1;

#line 762
    (&kernelContext_19)->hashKeys_0 = hashKeys_1;

#line 762
    (&kernelContext_19)->hashAccum_0 = hashAccum_1;

#line 762
    (&kernelContext_19)->scene_0 = scene_1;

#line 762
    (&kernelContext_19)->envPixels_0 = envPixels_1;

#line 762
    (&kernelContext_19)->instances_0 = instances_1;

#line 762
    (&kernelContext_19)->indices_0 = indices_1;

#line 762
    (&kernelContext_19)->positions_0 = positions_1;

#line 762
    (&kernelContext_19)->vnormals_0 = vnormals_1;

#line 762
    (&kernelContext_19)->uvs_0 = uvs_1;

#line 762
    (&kernelContext_19)->texHeap_0 = texHeap_1;

#line 762
    (&kernelContext_19)->emitCdf_0 = emitCdf_1;

#line 762
    (&kernelContext_19)->emitters_0 = emitters_1;

#line 762
    (&kernelContext_19)->hashRadiance_0 = hashRadiance_1;

#line 762
    (&kernelContext_19)->beautyOut_0 = beautyOut_1;

#line 762
    (&kernelContext_19)->lightingOut_0 = lightingOut_1;

    uint w_3 = params_1[0U];
    uint h_3 = params_1[1U];
    uint _S241 = tid_0.x;

#line 766
    bool eligibleProbeSpec_0;

#line 766
    if(_S241 >= w_3)
    {

#line 766
        eligibleProbeSpec_0 = true;

#line 766
    }
    else
    {

#line 766
        eligibleProbeSpec_0 = (tid_0.y) >= h_3;

#line 766
    }

#line 766
    if(eligibleProbeSpec_0)
    {

#line 767
        return;
    }
    uint _S242 = tid_0.y;

#line 769
    uint pixel_1 = _S242 * w_3 + _S241;
    uint2 _S243 = tid_0.xy;

#line 770
    int3 _S244 = int3(uint3(_S243, 0U));

#line 770
    uint2 _S245 = (((&kernelContext_19)->curIds_0).read(vec<uint,2>(((_S244)).xy), uint(((_S244)).z)).xy);
    float4 _S246 = (((&kernelContext_19)->curGuide_0).read(vec<uint,2>(((_S244)).xy), uint(((_S244)).z)));
    int2 _S247 = int2(_S243);

#line 772
    float4 _S248 = (((&kernelContext_19)->texSpecOut_0).read(vec<uint,2>(((_S247)).xy)));
    float4 _S249 = (((&kernelContext_19)->texIndirectOut_0).read(vec<uint,2>(((_S247)).xy)));
    float giW_0 = _S249.w;
    uint _S250 = 4U * pixel_1;

#line 775
    float depth_1 = (&kernelContext_19)->albedoDepth_0[_S250 + 3U];
    uint _S251 = _S245.x;

#line 776
    if(_S251 == 0U)
    {

#line 776
        eligibleProbeSpec_0 = true;

#line 776
    }
    else
    {

#line 776
        eligibleProbeSpec_0 = depth_1 <= 0.0f;

#line 776
    }

#line 776
    if(eligibleProbeSpec_0)
    {

#line 777
        return;
    }
    float3 n_13 = normalize(_S246.xyz);
    float3 albedo_1 = float3((&kernelContext_19)->albedoDepth_0[_S250], (&kernelContext_19)->albedoDepth_0[_S250 + 1U], (&kernelContext_19)->albedoDepth_0[_S250 + 2U]);
    uint mi_1 = (_S245.y - 1U) * 44U;
    float _S252 = (&kernelContext_19)->materials_0[mi_1 + 6U];
    float _S253 = (&kernelContext_19)->materials_0[mi_1 + 7U];
    float _S254 = _S248.w;

#line 784
    float rough_1;

#line 784
    float metallic_0;

#line 784
    if(_S254 >= 0.0f)
    {
        uint packedRM_0 = uint(round(_S254));

        float _S255 = float((packedRM_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 788
        rough_1 = float(packedRM_0 & 63U) * 0.01587301678955555f;

#line 788
        metallic_0 = _S255;

#line 784
    }
    else
    {

#line 784
        rough_1 = _S253;

#line 784
        metallic_0 = _S252;

#line 784
    }

#line 790
    float transmission_0 = (&kernelContext_19)->materials_0[mi_1 + 8U];
    float _S256 = max((&kernelContext_19)->materials_0[mi_1 + 9U], 1.0010000467300415f);
    float dispersion_1 = (&kernelContext_19)->materials_0[mi_1 + 21U];
    float coat_0 = (&kernelContext_19)->materials_0[mi_1 + 15U];
    float coatRough_0 = (&kernelContext_19)->materials_0[mi_1 + 16U];
    float sss_0 = (&kernelContext_19)->materials_0[mi_1 + 24U];
    float volDensity_0 = (&kernelContext_19)->materials_0[mi_1 + 31U];

#line 796
    float _S257 = pf_0(2U, &kernelContext_19);

#line 796
    float _S258 = pf_0(59U, &kernelContext_19);



    float aspect_2 = float(w_3) / float(h_3) * max(_S258, 9.9999997473787516e-05f);

#line 800
    float2 _S259 = float2(0.5f) ;



    float2 _S260 = float2(_S243) + _S259;

#line 802
    thread float3 rayOrg_0;
    thread float3 camDir_1;

#line 803
    float3 _S261 = pixelRay_0(_S260, w_3, h_3, _S257, aspect_2, ((&kernelContext_19)->params_0[58U] & 1U) != 0U, &rayOrg_0, &camDir_1, &kernelContext_19);


    float3 p_5 = rayOrg_0 + _S261 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S261;
    float _S262 = max(dot(wo_1, n_13), 9.9999997473787516e-05f);

    uint frameIdx_1 = (&kernelContext_19)->params_0[4U];
    uint giFlags_0 = (&kernelContext_19)->params_0[52U];
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_2 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 814
    float _S263 = pf_0(53U, &kernelContext_19);
    float _S264 = max(_S263, 0.05000000074505806f);

#line 815
    float _S265 = pf_0(54U, &kernelContext_19);

#line 815
    float _S266 = pf_0(56U, &kernelContext_19);

    float _S267 = max(_S266, 0.05000000074505806f);

#line 817
    float _S268 = pf_0(57U, &kernelContext_19);
    float _S269 = max(_S268, 0.0f);
    bool multiscatter_0 = (&kernelContext_19)->params_0[10U] != 0U;

#line 819
    float _S270 = pf_0(24U, &kernelContext_19);

#line 819
    float _S271 = pf_0(28U, &kernelContext_19);

#line 819
    float _S272 = pf_0(32U, &kernelContext_19);
    float3 camOrg_6 = float3(_S270, _S271, _S272);

    float _S273 = max(rough_1 * rough_1, 0.0010000000474974513f);
    float _S274 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S262, _S256);
    if(multiscatter_0)
    {

#line 825
        eligibleProbeSpec_0 = transmission_0 < 1.0f;

#line 825
    }
    else
    {

#line 825
        eligibleProbeSpec_0 = false;

#line 825
    }

#line 825
    float fSelEval_0;
    if(eligibleProbeSpec_0)
    {

#line 826
        float _S275 = ggxAlbedo_0(_S262, _S273, &kernelContext_19);

#line 826
        fSelEval_0 = fSel_0 * _S275;

#line 826
    }
    else
    {

#line 826
        fSelEval_0 = fSel_0;

#line 826
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S262, 1.5f);
    if(multiscatter_0)
    {

#line 829
        eligibleProbeSpec_0 = coat_0 > 0.0f;

#line 829
    }
    else
    {

#line 829
        eligibleProbeSpec_0 = false;

#line 829
    }

#line 829
    float coatAtten_0;
    if(eligibleProbeSpec_0)
    {

#line 830
        float _S276 = ggxAlbedo_0(_S262, _S274, &kernelContext_19);

#line 830
        coatAtten_0 = coatP_0 * _S276;

#line 830
    }
    else
    {

#line 830
        coatAtten_0 = coatP_0;

#line 830
    }

    bool probeRoughSpecOn_0 = ((&kernelContext_19)->rcParams_0[8U] & 8U) != 0U;
    bool _S277 = coat_0 > 0.34999999403953552f;

#line 833
    float effRoughGlobal_0;

#line 833
    if(_S277)
    {

#line 833
        effRoughGlobal_0 = min(rough_1, coatRough_0);

#line 833
    }
    else
    {

#line 833
        effRoughGlobal_0 = rough_1;

#line 833
    }

#line 838
    if(useSpec_0)
    {

#line 838
        eligibleProbeSpec_0 = probeRoughSpecOn_0;

#line 838
    }
    else
    {

#line 838
        eligibleProbeSpec_0 = false;

#line 838
    }

#line 838
    if(eligibleProbeSpec_0)
    {

#line 838
        eligibleProbeSpec_0 = transmission_0 < 0.0099999997764825821f;

#line 838
    }
    else
    {

#line 838
        eligibleProbeSpec_0 = false;

#line 838
    }

#line 838
    if(eligibleProbeSpec_0)
    {

#line 838
        eligibleProbeSpec_0 = coat_0 <= 0.10000000149011612f;

#line 838
    }
    else
    {

#line 838
        eligibleProbeSpec_0 = false;

#line 838
    }

#line 838
    if(eligibleProbeSpec_0)
    {

#line 838
        eligibleProbeSpec_0 = effRoughGlobal_0 >= 0.23999999463558197f;

#line 838
    }
    else
    {

#line 838
        eligibleProbeSpec_0 = false;

#line 838
    }

#line 838
    if(eligibleProbeSpec_0)
    {

#line 838
        eligibleProbeSpec_0 = effRoughGlobal_0 < 0.81999999284744263f;

#line 838
    }
    else
    {

#line 838
        eligibleProbeSpec_0 = false;

#line 838
    }

#line 838
    float probeSpecBlend_0;
    if(eligibleProbeSpec_0)
    {

#line 839
        probeSpecBlend_0 = smoothstep(0.23999999463558197f, 0.36000001430511475f, effRoughGlobal_0);

#line 839
    }
    else
    {

#line 839
        probeSpecBlend_0 = 0.0f;

#line 839
    }
    if(useSpec_0)
    {

#line 840
        eligibleProbeSpec_0 = probeSpecBlend_0 < 0.99900001287460327f;

#line 840
    }
    else
    {

#line 840
        eligibleProbeSpec_0 = false;

#line 840
    }

#line 840
    bool willTraceSpec_0;

#line 840
    if(eligibleProbeSpec_0)
    {

#line 840
        if(rough_1 < 0.44999998807907104f)
        {

#line 840
            eligibleProbeSpec_0 = true;

#line 840
        }
        else
        {

#line 840
            eligibleProbeSpec_0 = metallic_0 > 0.25f;

#line 840
        }

#line 840
        if(eligibleProbeSpec_0)
        {

#line 840
            eligibleProbeSpec_0 = true;

#line 840
        }
        else
        {

#line 840
            eligibleProbeSpec_0 = coat_0 > 0.10000000149011612f;

#line 840
        }

#line 840
        if(eligibleProbeSpec_0)
        {

#line 840
            eligibleProbeSpec_0 = true;

#line 840
        }
        else
        {

#line 840
            eligibleProbeSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 840
        }

#line 840
        willTraceSpec_0 = eligibleProbeSpec_0;

#line 840
    }
    else
    {

#line 840
        willTraceSpec_0 = false;

#line 840
    }

#line 840
    bool willAnySpec_0;
    if(willTraceSpec_0)
    {

#line 841
        willAnySpec_0 = true;

#line 841
    }
    else
    {

#line 841
        willAnySpec_0 = probeSpecBlend_0 > 0.0010000000474974513f;

#line 841
    }
    float _S278 = 1.0f - metallic_0;

#line 842
    float _S279 = 1.0f - coatAtten_0;
    float3 diffBrdfWeight_0 = float3((_S278 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S279))  * albedo_1;
    if(!willAnySpec_0)
    {

#line 844
        eligibleProbeSpec_0 = transmission_0 < 0.0099999997764825821f;

#line 844
    }
    else
    {

#line 844
        eligibleProbeSpec_0 = false;

#line 844
    }

#line 844
    float3 diffBrdfWeight_1;

#line 844
    if(eligibleProbeSpec_0)
    {

#line 844
        diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S278 * fSelEval_0 * _S279)) ;

#line 844
    }
    else
    {

#line 844
        diffBrdfWeight_1 = diffBrdfWeight_0;

#line 844
    }



    float3 _S280 = float3(0.0f) ;



    bool _S281 = any(diffBrdfWeight_1 > (float3(0.0010000000474974513f) ));

#line 852
    if(_S281)
    {

#line 852
        eligibleProbeSpec_0 = true;

#line 852
    }
    else
    {

#line 852
        eligibleProbeSpec_0 = probeSpecBlend_0 > 0.0010000000474974513f;

#line 852
    }

#line 852
    if(eligibleProbeSpec_0)
    {

#line 852
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 852
    }
    else
    {

#line 852
        eligibleProbeSpec_0 = false;

#line 852
    }

#line 852
    bool needProbes_0;

#line 852
    if(eligibleProbeSpec_0)
    {

#line 852
        needProbes_0 = volDensity_0 <= 0.0f;

#line 852
    }
    else
    {

#line 852
        needProbes_0 = false;

#line 852
    }

#line 852
    float microAo_0;

#line 852
    float eO_0;

#line 852
    float probeAo_0;

#line 852
    float gBase_0;

#line 852
    float gCoat_0;

#line 852
    float3 indirectDiffuse_0;

#line 852
    float3 hT_0;

#line 852
    float3 dispSum_0;

#line 852
    float3 addedSpec_0;

#line 852
    float3 probeRoughSpecRad_0;

#line 852
    float3 wiTrans_0;

#line 852
    uint band_0;
    if(needProbes_0)
    {
        uint gridW_0 = (&kernelContext_19)->rcParams_0[2U];
        uint gridH_0 = (&kernelContext_19)->rcParams_0[3U];
        uint tileSize_0 = (&kernelContext_19)->rcParams_0[4U];
        uint atlasCols_3 = (&kernelContext_19)->rcParams_0[5U];
        uint maxProbes_0 = (&kernelContext_19)->rcParams_0[6U];
        bool staticFrame_0 = ((&kernelContext_19)->rcParams_0[8U] & 64U) != 0U;
        float3 reflDir_1 = normalize(reflect(- wo_1, n_13));
        float _S282 = dot(reflDir_1, n_13);

#line 862
        if(_S282 < 0.019999999552965164f)
        {

#line 862
            indirectDiffuse_0 = normalize(reflDir_1 + n_13 * float3((0.019999999552965164f - _S282)) );

#line 862
        }
        else
        {

#line 862
            indirectDiffuse_0 = reflDir_1;

#line 862
        }

#line 862
        float2 jit_0;



        if(staticFrame_0)
        {

#line 866
            jit_0 = float2(0.0f) ;

#line 866
        }
        else
        {

#line 866
            jit_0 = (rcBlueNoise2_0(_S243, frameIdx_1, 1U) - _S259) * _S259;

#line 866
        }
        float2 probeCoord_0 = _S260 / float2(float(tileSize_0))  - _S259 + jit_0;
        int2 _S283 = int2(floor(probeCoord_0));
        float2 _S284 = saturate(probeCoord_0 - float2(_S283));

#line 877
        float _S285 = max(0.029999999329447746f * depth_1, 0.02500000037252903f);


        uint2 _S286 = _S243 / uint2(max(tileSize_0 / 2U, 1U)) ;

#line 880
        uint2 _S287 = uint2(gridW_0 * 2U - 1U, gridH_0 * 2U - 1U);
        int3 _S288 = int3(uint3(min(_S286, _S287), 0U));

#line 881
        uint _S289 = (((&kernelContext_19)->rcTileAdaptive_0).read(vec<uint,2>(((_S288)).xy), uint(((_S288)).z)).x);
        if(_S289 != 4294967295U)
        {

#line 882
            eligibleProbeSpec_0 = _S289 < maxProbes_0;

#line 882
        }
        else
        {

#line 882
            eligibleProbeSpec_0 = false;

#line 882
        }

#line 882
        if(eligibleProbeSpec_0)
        {
            RcProbeHeader_0 ah_0 = rcLoadProbeHeader_0((&kernelContext_19)->rcProbeHeaders_0, _S289);
            if(((ah_0.flags_0) & 2U) != 0U)
            {


                float wP_0 = exp(- abs(dot(n_13, ah_0.worldPos_0 - p_5)) / max(_S285, 0.0010000000474974513f)) * pow(saturate(dot(n_13, ah_0.normal_0)), 4.0f) * 2.0f;
                if(wP_0 > 0.0099999997764825821f)
                {

#line 890
                    float3 _S290 = float3(wP_0) ;

                    float3 _S291 = rcEvalSh9Irradiance_0((&kernelContext_19)->rcProbeSh_0, _S289, n_13) * _S290;
                    if(probeSpecBlend_0 > 0.0010000000474974513f)
                    {

#line 893
                        float3 _S292 = sampleProbeGgxCone_0(_S289, atlasCols_3, indirectDiffuse_0, n_13, effRoughGlobal_0, &kernelContext_19);

#line 893
                        hT_0 = _S292 * _S290;

#line 893
                    }
                    else
                    {

#line 893
                        hT_0 = _S280;

#line 893
                    }

                    float3 _S293 = rcLoadBentNormal_0((&kernelContext_19)->rcProbeSh_0, _S289) * _S290;

#line 872
                    float3 _S294 = hT_0;

#line 872
                    hT_0 = _S291;

#line 872
                    dispSum_0 = _S294;

#line 872
                    addedSpec_0 = _S293;

#line 872
                    microAo_0 = wP_0;

#line 890
                }
                else
                {

#line 890
                    hT_0 = _S280;

#line 890
                    dispSum_0 = _S280;

#line 890
                    addedSpec_0 = _S280;

#line 890
                    microAo_0 = 0.0f;

#line 890
                }

#line 874
                float _S295 = microAo_0;

#line 874
                microAo_0 = wP_0;

#line 874
                band_0 = _S289;

#line 874
                eO_0 = _S295;

#line 885
            }
            else
            {

#line 885
                microAo_0 = -1.0f;

#line 885
                band_0 = 4294967295U;

#line 885
                hT_0 = _S280;

#line 885
                dispSum_0 = _S280;

#line 885
                addedSpec_0 = _S280;

#line 885
                eO_0 = 0.0f;

#line 885
            }

#line 882
        }
        else
        {

#line 882
            microAo_0 = -1.0f;

#line 882
            band_0 = 4294967295U;

#line 882
            hT_0 = _S280;

#line 882
            dispSum_0 = _S280;

#line 882
            addedSpec_0 = _S280;

#line 882
            eO_0 = 0.0f;

#line 882
        }

#line 882
        uint c_4 = 0U;

#line 905
        for(;;)
        {

#line 905
            if(c_4 < 4U)
            {
            }
            else
            {

#line 905
                break;
            }
            uint _S296 = c_4 & 1U;

#line 907
            uint _S297 = c_4 >> 1U;

#line 907
            int2 tc_0 = clamp(_S283 + int2(int(_S296), int(_S297)), int2(int(0), int(0)), int2(int(gridW_0) - int(1), int(gridH_0) - int(1)));
            if(_S296 != 0U)
            {

#line 908
                fSelEval_0 = _S284.x;

#line 908
            }
            else
            {

#line 908
                fSelEval_0 = 1.0f - _S284.x;

#line 908
            }

#line 908
            if(_S297 != 0U)
            {

#line 908
                coatAtten_0 = _S284.y;

#line 908
            }
            else
            {

#line 908
                coatAtten_0 = 1.0f - _S284.y;

#line 908
            }

#line 908
            float bw_0 = fSelEval_0 * coatAtten_0;
            uint _S298 = uint(tc_0.y);

#line 909
            uint _S299 = uint(tc_0.x);

#line 909
            uint _S300 = _S298 * gridW_0 + _S299;


            uint2 _S301 = uint2(tc_0) * uint2(2U) ;

#line 912
            uint _S302;

#line 912
            if(_S241 >= (_S299 * tileSize_0 + tileSize_0 / 2U))
            {

#line 912
                _S302 = 1U;

#line 912
            }
            else
            {

#line 912
                _S302 = 0U;

#line 912
            }

#line 912
            uint _S303;
            if(_S242 >= (_S298 * tileSize_0 + tileSize_0 / 2U))
            {

#line 913
                _S303 = 1U;

#line 913
            }
            else
            {

#line 913
                _S303 = 0U;

#line 913
            }

            int3 _S304 = int3(uint3(min(_S301 + uint2(_S302, _S303), _S287), 0U));

#line 915
            uint _S305 = (((&kernelContext_19)->rcTileAdaptive_0).read(vec<uint,2>(((_S304)).xy), uint(((_S304)).z)).x);
            if(_S305 != 4294967295U)
            {

#line 916
                eligibleProbeSpec_0 = _S305 < maxProbes_0;

#line 916
            }
            else
            {

#line 916
                eligibleProbeSpec_0 = false;

#line 916
            }

#line 916
            uint pIdx_0;

#line 916
            if(eligibleProbeSpec_0)
            {

#line 916
                pIdx_0 = _S305;

#line 916
            }
            else
            {

#line 916
                pIdx_0 = _S300;

#line 916
            }


            RcProbeHeader_0 ph_0 = rcLoadProbeHeader_0((&kernelContext_19)->rcProbeHeaders_0, pIdx_0);
            if(((ph_0.flags_0) & 1U) == 0U)
            {

#line 921
                c_4 = c_4 + 1U;

#line 905
                continue;
            }

#line 923
            float pDist_0 = abs(dot(n_13, ph_0.worldPos_0 - p_5));
            float nDot_0 = saturate(dot(n_13, ph_0.normal_0));
            if((ph_0.instId_0) == _S251)
            {

#line 925
                probeAo_0 = 1.25f;

#line 925
            }
            else
            {

#line 925
                probeAo_0 = 1.0f;

#line 925
            }
            float wGeom_0 = exp(- pDist_0 / max(_S285, 0.0010000000474974513f)) * pow(nDot_0, 4.0f) * probeAo_0;
            float w_4 = bw_0 * wGeom_0;

#line 927
            uint bestProbe_0;
            if(wGeom_0 > microAo_0)
            {

#line 928
                gBase_0 = wGeom_0;

#line 928
                bestProbe_0 = pIdx_0;

#line 928
            }
            else
            {

#line 928
                gBase_0 = microAo_0;

#line 928
                bestProbe_0 = band_0;

#line 928
            }

#line 928
            float3 bentSum_0;

#line 933
            if(w_4 > 9.9999997473787516e-05f)
            {

#line 933
                float3 _S306 = float3(w_4) ;

                float3 irrSum_0 = hT_0 + rcEvalSh9Irradiance_0((&kernelContext_19)->rcProbeSh_0, pIdx_0, n_13) * _S306;
                if(probeSpecBlend_0 > 0.0010000000474974513f)
                {

#line 936
                    float3 _S307 = sampleProbeGgxCone_0(pIdx_0, atlasCols_3, indirectDiffuse_0, n_13, effRoughGlobal_0, &kernelContext_19);

#line 936
                    probeRoughSpecRad_0 = dispSum_0 + _S307 * _S306;

#line 936
                }
                else
                {

#line 936
                    probeRoughSpecRad_0 = dispSum_0;

#line 936
                }

                float3 bentSum_1 = addedSpec_0 + rcLoadBentNormal_0((&kernelContext_19)->rcProbeSh_0, pIdx_0) * _S306;
                float wSum_2 = eO_0 + w_4;

#line 872
                float3 _S308 = probeRoughSpecRad_0;

#line 872
                probeRoughSpecRad_0 = irrSum_0;

#line 872
                wiTrans_0 = _S308;

#line 872
                bentSum_0 = bentSum_1;

#line 872
                gCoat_0 = wSum_2;

#line 933
            }
            else
            {

#line 933
                probeRoughSpecRad_0 = hT_0;

#line 933
                wiTrans_0 = dispSum_0;

#line 933
                bentSum_0 = addedSpec_0;

#line 933
                gCoat_0 = eO_0;

#line 933
            }

#line 933
            microAo_0 = gBase_0;

#line 933
            band_0 = bestProbe_0;

#line 933
            hT_0 = probeRoughSpecRad_0;

#line 933
            dispSum_0 = wiTrans_0;

#line 933
            addedSpec_0 = bentSum_0;

#line 933
            eO_0 = gCoat_0;

#line 905
            c_4 = c_4 + 1U;

#line 905
        }

#line 944
        if(eO_0 > 9.9999997473787516e-05f)
        {
            float3 _S309 = hT_0 / float3(eO_0) ;
            if(probeSpecBlend_0 > 0.0010000000474974513f)
            {

#line 947
                probeRoughSpecRad_0 = dispSum_0 / float3(eO_0) ;

#line 947
            }
            else
            {

#line 947
                probeRoughSpecRad_0 = _S280;

#line 947
            }

            float _S310 = saturate(length(addedSpec_0 / float3(eO_0) ) * 1.1499999761581421f);

#line 849
            float3 _S311 = probeRoughSpecRad_0;

#line 849
            probeRoughSpecRad_0 = _S309;

#line 849
            probeAo_0 = _S310;

#line 849
            wiTrans_0 = _S311;

#line 944
        }
        else
        {

#line 951
            if(band_0 != 4294967295U)
            {
                float3 _S312 = rcEvalSh9Irradiance_0((&kernelContext_19)->rcProbeSh_0, band_0, n_13);
                if(probeSpecBlend_0 > 0.0010000000474974513f)
                {

#line 954
                    float3 _S313 = sampleProbeGgxCone_0(band_0, atlasCols_3, indirectDiffuse_0, n_13, effRoughGlobal_0, &kernelContext_19);

#line 954
                    probeRoughSpecRad_0 = _S313;

#line 954
                }
                else
                {

#line 954
                    probeRoughSpecRad_0 = _S280;

#line 954
                }

                float _S314 = saturate(length(rcLoadBentNormal_0((&kernelContext_19)->rcProbeSh_0, band_0)) * 1.1499999761581421f);

#line 849
                float3 _S315 = probeRoughSpecRad_0;

#line 849
                probeRoughSpecRad_0 = _S312;

#line 849
                probeAo_0 = _S314;

#line 849
                wiTrans_0 = _S315;

#line 951
            }
            else
            {

#line 951
                probeRoughSpecRad_0 = _S280;

#line 951
                probeAo_0 = 1.0f;

#line 951
                wiTrans_0 = _S280;

#line 951
            }

#line 944
        }

#line 959
        float3 clampedIrr_0 = clampFirefly_0(probeRoughSpecRad_0, _S265);
        float3 _S316 = diffBrdfWeight_1 * clampedIrr_0;



        if(useCache_2)
        {

#line 964
            eligibleProbeSpec_0 = _S281;

#line 964
        }
        else
        {

#line 964
            eligibleProbeSpec_0 = false;

#line 964
        }

#line 964
        if(eligibleProbeSpec_0)
        {

#line 964
            eligibleProbeSpec_0 = ((_S241 ^ _S242) & 1U) == (frameIdx_1 & 1U);

#line 964
        }
        else
        {

#line 964
            eligibleProbeSpec_0 = false;

#line 964
        }

#line 964
        if(eligibleProbeSpec_0)
        {

#line 964
            hashDeposit_0(p_5, n_13, camOrg_6, _S264, clampedIrr_0, &kernelContext_19);

#line 964
        }

#line 964
        probeRoughSpecRad_0 = wiTrans_0;

#line 964
        indirectDiffuse_0 = _S316;

#line 853
    }
    else
    {

#line 853
        probeAo_0 = 1.0f;

#line 853
        probeRoughSpecRad_0 = _S280;

#line 853
        indirectDiffuse_0 = _S280;

#line 853
    }

#line 972
    float effAoStrength_0 = _S269 * (1.0f - 0.55000001192092896f * saturate(sss_0));
    if(useAo_0)
    {

#line 973
        eligibleProbeSpec_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 973
    }
    else
    {

#line 973
        eligibleProbeSpec_0 = false;

#line 973
    }

#line 973
    if(eligibleProbeSpec_0)
    {

#line 973
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 973
    }
    else
    {

#line 973
        eligibleProbeSpec_0 = false;

#line 973
    }

#line 973
    if(eligibleProbeSpec_0)
    {

#line 973
        eligibleProbeSpec_0 = volDensity_0 <= 0.0f;

#line 973
    }
    else
    {

#line 973
        eligibleProbeSpec_0 = false;

#line 973
    }

#line 973
    if(eligibleProbeSpec_0)
    {

#line 973
        eligibleProbeSpec_0 = transmission_0 < 0.5f;

#line 973
    }
    else
    {

#line 973
        eligibleProbeSpec_0 = false;

#line 973
    }
    if(eligibleProbeSpec_0)
    {

#line 974
        float _S317 = evalMicroGtao_0(_S243, w_3, h_3, p_5, n_13, depth_1, camOrg_6, _S257, aspect_2, _S267, effAoStrength_0, frameIdx_1, &kernelContext_19);

#line 974
        microAo_0 = _S317;

#line 974
    }
    else
    {

#line 974
        microAo_0 = 1.0f;

#line 974
    }


    if(microAo_0 < 0.99900001287460327f)
    {

#line 977
        indirectDiffuse_0 = indirectDiffuse_0 * gtaoMultiBounce_0(microAo_0, albedo_1);

#line 977
    }

    float _S318 = min(microAo_0, mix(1.0f, probeAo_0, 0.44999998807907104f));

#line 979
    float3 _S319 = float3(giW_0) ;

    float3 finalInd_0 = _S249.xyz + _S319 * indirectDiffuse_0;
    (&kernelContext_19)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S243);



    float specMaxRad_0 = _S265 * 4.0f;
    uint seed_4 = pixel_1 * 1973U + frameIdx_1 * 9277U + 26699U;

    if(willTraceSpec_0)
    {

#line 989
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 989
    }
    else
    {

#line 989
        eligibleProbeSpec_0 = false;

#line 989
    }

#line 989
    float specAo_0;

#line 989
    if(eligibleProbeSpec_0)
    {
        if(_S277)
        {

#line 991
            eO_0 = min(rough_1, coatRough_0);

#line 991
        }
        else
        {

#line 991
            eO_0 = rough_1;

#line 991
        }
        float _S320 = max(eO_0 * eO_0, 0.0010000000474974513f);
        float2 bnSpec_0 = rcBlueNoise2_0(_S243, frameIdx_1, 3U);
        if(eO_0 < 0.02500000037252903f)
        {

#line 994
            hT_0 = n_13;

#line 994
        }
        else
        {

#line 994
            hT_0 = sampleVndfWorld_0(wo_1, n_13, _S320, bnSpec_0.x, bnSpec_0.y);

#line 994
        }
        float3 _S321 = - wo_1;

#line 995
        float3 wiSpec_0 = reflect(_S321, hT_0);
        if((dot(wiSpec_0, n_13)) <= 0.0f)
        {

#line 996
            dispSum_0 = reflect(_S321, n_13);

#line 996
        }
        else
        {

#line 996
            dispSum_0 = wiSpec_0;

#line 996
        }

        float wiN_0 = dot(dispSum_0, n_13);
        if(wiN_0 > 0.0f)
        {

#line 1005
            float3 _S322 = float3(1.0f) ;

#line 1005
            float3 _S323 = traceSpecularChain_0(p_5 + n_13 * float3(max(_S264 * 0.019999999552965164f, 0.0020000000949949026f)) , dispSum_0, _S322, camOrg_6, _S264, useCache_2, seed_4 + 53U, -1.0f, eO_0 < 0.059999998658895493f, &kernelContext_19);
            float3 specRad_0 = clampFirefly_0(max(_S323, _S280), specMaxRad_0);

            float _S324 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
            if(rough_1 < 0.02500000037252903f)
            {

#line 1009
                gBase_0 = 1.0f;

#line 1009
            }
            else
            {

#line 1009
                gBase_0 = G1_0(wiN_0, _S273);

#line 1009
            }
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 1010
                gCoat_0 = 1.0f;

#line 1010
            }
            else
            {

#line 1010
                gCoat_0 = G1_0(wiN_0, _S274);

#line 1010
            }
            if(multiscatter_0)
            {

#line 1011
                eligibleProbeSpec_0 = metallic_0 > 0.0f;

#line 1011
            }
            else
            {

#line 1011
                eligibleProbeSpec_0 = false;

#line 1011
            }

#line 1011
            if(eligibleProbeSpec_0)
            {

#line 1011
                eligibleProbeSpec_0 = rough_1 >= 0.02500000037252903f;

#line 1011
            }
            else
            {

#line 1011
                eligibleProbeSpec_0 = false;

#line 1011
            }
            if(eligibleProbeSpec_0)
            {

#line 1012
                float _S325 = ggxAlbedo_0(_S262, _S273, &kernelContext_19);

#line 1012
                addedSpec_0 = float3(1.0f)  + albedo_1 * float3((1.0f / max(_S325, 0.05000000074505806f) - 1.0f)) ;

#line 1012
            }
            else
            {

#line 1012
                addedSpec_0 = _S322;

#line 1012
            }

            if(transmission_0 > 0.0010000000474974513f)
            {

#line 1014
                eligibleProbeSpec_0 = dispersion_1 > 9.9999997473787516e-05f;

#line 1014
            }
            else
            {

#line 1014
                eligibleProbeSpec_0 = false;

#line 1014
            }
            if(eligibleProbeSpec_0)
            {

#line 1015
                wiTrans_0 = float3(fresnelDielectric_0(_S324, dispersiveIor_0(_S256, dispersion_1, 0.25f)), fresnelDielectric_0(_S324, dispersiveIor_0(_S256, dispersion_1, 0.5f)), fresnelDielectric_0(_S324, dispersiveIor_0(_S256, dispersion_1, 0.77999997138977051f)));

#line 1015
            }
            else
            {

#line 1015
                wiTrans_0 = float3(fresnelDielectric_0(_S324, _S256)) ;

#line 1015
            }

#line 1022
            float3 F_0 = mix(wiTrans_0, schlick_0(albedo_1, _S324) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S279)  + float3((coat_0 * fresnelDielectric_0(_S324, 1.5f) * gCoat_0)) ;

            if(_S318 < 0.99900001287460327f)
            {

#line 1024
                specAo_0 = mix(1.0f, saturate(pow(_S262 + _S318, exp2(-16.0f * eO_0 - 1.0f)) - 1.0f + _S318), clamp(_S269 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1024
            }
            else
            {

#line 1024
                specAo_0 = 1.0f;

#line 1024
            }

#line 1024
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0)  * float3((1.0f - probeSpecBlend_0)) ;

#line 999
        }
        else
        {

#line 999
            addedSpec_0 = _S280;

#line 999
        }

#line 989
    }
    else
    {

#line 989
        addedSpec_0 = _S280;

#line 989
    }

#line 1031
    if(probeSpecBlend_0 > 0.0010000000474974513f)
    {

#line 1031
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 1031
    }
    else
    {

#line 1031
        eligibleProbeSpec_0 = false;

#line 1031
    }

#line 1031
    if(eligibleProbeSpec_0)
    {
        float3 coneRad_0 = clampFirefly_0(max(probeRoughSpecRad_0, _S280), specMaxRad_0);
        if(multiscatter_0)
        {

#line 1034
            float _S326 = ggxAlbedo_0(_S262, _S273, &kernelContext_19);

#line 1034
            eO_0 = _S326;

#line 1034
        }
        else
        {

#line 1034
            eO_0 = 1.0f;

#line 1034
        }
        float3 _S327 = schlick_0(albedo_1, _S262);

#line 1035
        if(multiscatter_0)
        {

#line 1035
            diffBrdfWeight_1 = float3(eO_0)  + albedo_1 * float3((1.0f - eO_0)) ;

#line 1035
        }
        else
        {

#line 1035
            diffBrdfWeight_1 = float3(1.0f) ;

#line 1035
        }

        float3 fCone_0 = mix(float3((fSel_0 * eO_0)) , _S327 * diffBrdfWeight_1, float3(metallic_0) ) * float3(_S279) ;

        if(_S318 < 0.99900001287460327f)
        {

#line 1039
            specAo_0 = mix(1.0f, saturate(pow(_S262 + _S318, exp2(-16.0f * effRoughGlobal_0 - 1.0f)) - 1.0f + _S318), clamp(_S269 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1039
        }
        else
        {

#line 1039
            specAo_0 = 1.0f;

#line 1039
        }

#line 1039
        addedSpec_0 = addedSpec_0 + fCone_0 * coneRad_0 * float3(specAo_0)  * float3(probeSpecBlend_0) ;

#line 1031
    }

#line 1044
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1044
        eligibleProbeSpec_0 = metallic_0 < 0.99900001287460327f;

#line 1044
    }
    else
    {

#line 1044
        eligibleProbeSpec_0 = false;

#line 1044
    }

#line 1044
    if(eligibleProbeSpec_0)
    {
        float2 bnTr_0 = rcBlueNoise2_0(_S243, frameIdx_1, 4U);
        if(rough_1 > 0.019999999552965164f)
        {

#line 1047
            hT_0 = sampleVndfWorld_0(wo_1, n_13, _S273, bnTr_0.x, bnTr_0.y);

#line 1047
        }
        else
        {

#line 1047
            hT_0 = n_13;

#line 1047
        }
        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1048
            hT_0 = n_13;

#line 1048
        }
        float _S328 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float3 transOrg_0 = p_5 - n_13 * float3(max(_S264 * 0.019999999552965164f, 0.0020000000949949026f)) ;

        if(dispersion_1 > 9.9999997473787516e-05f)
        {
            float _S329 = fract(rcBlueNoise2_0(_S243, frameIdx_1, 5U).x + float(frameIdx_1) * 0.6180340051651001f);

#line 1054
            band_0 = 0U;

#line 1054
            dispSum_0 = _S280;

            for(;;)
            {

#line 1056
                if(band_0 < 3U)
                {
                }
                else
                {

#line 1056
                    break;
                }
                float uLam_0 = (float(band_0) + _S329) * 0.3333333432674408f;
                float iorL_0 = dispersiveIor_0(_S256, dispersion_1, uLam_0);
                float fEntry_0 = fresnelDielectric_0(_S328, iorL_0);
                float r_3 = 1.0f / iorL_0;
                float _S330 = r_3 * r_3;

#line 1062
                float k_4 = 1.0f - _S330 * (1.0f - _S328 * _S328);
                if(k_4 > 0.0f)
                {
                    float3 _S331 = - wo_1 * float3(r_3) ;

#line 1065
                    float3 wiTrans_1 = normalize(_S331 + float3((r_3 * _S328 - sqrt(k_4)))  * hT_0);
                    if((dot(wiTrans_1, n_13)) >= 0.0f)
                    {

#line 1066
                        wiTrans_0 = normalize(_S331 + float3((r_3 * _S262 - sqrt(max(1.0f - _S330 * (1.0f - _S262 * _S262), 0.0f))))  * n_13);

#line 1066
                    }
                    else
                    {

#line 1066
                        wiTrans_0 = wiTrans_1;

#line 1066
                    }

#line 1066
                    float3 _S332 = traceSpecularChain_0(transOrg_0, wiTrans_0, albedo_1 * float3(_S278)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S330) , camOrg_6, _S264, useCache_2, seed_4 + 193U + band_0 * 71U, uLam_0, true, &kernelContext_19);

#line 1066
                    dispSum_0 = dispSum_0 + spectralWeight_0(uLam_0) * float3(0.3333333432674408f)  * max(_S332, _S280);

#line 1063
                }

#line 1056
                band_0 = band_0 + 1U;

#line 1056
            }

#line 1056
            addedSpec_0 = addedSpec_0 + clampFirefly_0(dispSum_0, specMaxRad_0);

#line 1052
        }
        else
        {

#line 1081
            float fEntry_1 = fresnelDielectric_0(_S328, _S256);
            float r_4 = 1.0f / _S256;
            float _S333 = r_4 * r_4;

#line 1083
            float k_5 = 1.0f - _S333 * (1.0f - _S328 * _S328);
            if(k_5 > 0.0f)
            {
                float3 _S334 = - wo_1 * float3(r_4) ;

#line 1086
                float3 wiTrans_2 = normalize(_S334 + float3((r_4 * _S328 - sqrt(k_5)))  * hT_0);
                if((dot(wiTrans_2, n_13)) >= 0.0f)
                {

#line 1087
                    dispSum_0 = normalize(_S334 + float3((r_4 * _S262 - sqrt(max(1.0f - _S333 * (1.0f - _S262 * _S262), 0.0f))))  * n_13);

#line 1087
                }
                else
                {

#line 1087
                    dispSum_0 = wiTrans_2;

#line 1087
                }

#line 1087
                float3 _S335 = traceSpecularChain_0(transOrg_0, dispSum_0, albedo_1 * float3(_S278)  * float3(transmission_0)  * float3((1.0f - fEntry_1))  * float3(_S333) , camOrg_6, _S264, useCache_2, seed_4 + 193U, -1.0f, true, &kernelContext_19);

#line 1087
                addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S335, _S280), specMaxRad_0);

#line 1084
            }

#line 1052
        }

#line 1044
    }

#line 1100
    float3 finalSpecAdd_0 = _S319 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S280))
    {

#line 1101
        eligibleProbeSpec_0 = true;

#line 1101
    }
    else
    {

#line 1101
        eligibleProbeSpec_0 = _S254 != 0.0f;

#line 1101
    }

#line 1101
    if(eligibleProbeSpec_0)
    {

#line 1102
        (&kernelContext_19)->texSpecOut_0.write(float4(_S248.xyz + finalSpecAdd_0, 0.0f),_S243);

#line 1101
    }


    if((&kernelContext_19)->params_0[47U] == 0U)
    {
        uint _S336 = 3U * pixel_1;

#line 1106
        float device* _S337 = (&kernelContext_19)->beautyOut_0+_S336;

#line 1106
        float _S338 = finalSpecAdd_0.x;

#line 1106
        *_S337 = *_S337 + (giW_0 * indirectDiffuse_0.x + _S338);
        float device* _S339 = (&kernelContext_19)->beautyOut_0+(_S336 + 1U);

#line 1107
        float _S340 = finalSpecAdd_0.y;

#line 1107
        *_S339 = *_S339 + (giW_0 * indirectDiffuse_0.y + _S340);
        float device* _S341 = (&kernelContext_19)->beautyOut_0+(_S336 + 2U);

#line 1108
        float _S342 = finalSpecAdd_0.z;

#line 1108
        *_S341 = *_S341 + (giW_0 * indirectDiffuse_0.z + _S342);
        if((&kernelContext_19)->params_0[12U] != 0U)
        {
            uint lo_1 = 89U * pixel_1;
            *((&kernelContext_19)->lightingOut_0+(lo_1 + 3U)) = finalInd_0.x;
            *((&kernelContext_19)->lightingOut_0+(lo_1 + 4U)) = finalInd_0.y;
            *((&kernelContext_19)->lightingOut_0+(lo_1 + 5U)) = finalInd_0.z;
            float device* _S343 = (&kernelContext_19)->lightingOut_0+(lo_1 + 6U);

#line 1115
            *_S343 = *_S343 + _S338;
            float device* _S344 = (&kernelContext_19)->lightingOut_0+(lo_1 + 7U);

#line 1116
            *_S344 = *_S344 + _S340;
            float device* _S345 = (&kernelContext_19)->lightingOut_0+(lo_1 + 8U);

#line 1117
            *_S345 = *_S345 + _S342;

#line 1109
        }

#line 1104
    }

#line 1120
    return;
}

