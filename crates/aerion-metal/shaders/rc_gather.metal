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
            

#line 655 "shaders/aerion/rc_gather.slang"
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


#line 47 "shaders/aerion/rc_gather.slang"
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
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    texture2d<float, access::read_write> rcStylizeGuideOut_0;
    float device* envPixels_0;
    float device* vnormals_0;
    float device* emitCdf_0;
    float device* emitters_0;
    float device* hashRadiance_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
};


#line 49
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 49
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 184
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 186
    float _S2 = pf_0(17U, kernelContext_1);

#line 186
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 187
    float _S4 = pf_0(18U, kernelContext_1);

#line 187
    float v_0 = (_S3 + _S4) * t_0;

#line 187
    float3 _S5;
    if(isOrtho_0)
    {

#line 188
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 188
    }
    else
    {

#line 188
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 188
    }

#line 188
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 189
        _S5 = float3(u_0, v_0, 0.0f);

#line 189
    }
    else
    {

#line 189
        _S5 = float3(0.0f) ;

#line 189
    }
    thread float3 worldDir_0;

#line 190
    uint r_0 = 0U;
    for(;;)
    {

#line 191
        if(r_0 < 3U)
        {
        }
        else
        {

#line 191
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 193
        uint _S6 = r_0;

#line 193
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 194
        uint _S9 = o_0 + 1U;

#line 194
        float _S10 = pf_0(_S9, kernelContext_1);

#line 194
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 194
        uint _S12 = o_0 + 2U;

#line 194
        float _S13 = pf_0(_S12, kernelContext_1);

#line 194
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 194
        uint _S14 = r_0;

#line 194
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 195
        float _S17 = pf_0(_S9, kernelContext_1);

#line 195
        float _S18 = _S16 + _S17 * _S5.y;

#line 195
        float _S19 = pf_0(_S12, kernelContext_1);

#line 195
        float _S20 = _S18 + _S19 * _S5.z;

#line 195
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 195
        (*org_0)[_S14] = _S20 + _S21;

#line 191
        r_0 = r_0 + 1U;

#line 191
    }

#line 197
    return normalize(worldDir_0);
}


#line 126
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 130
        return 1.0f;
    }

#line 131
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S22 = eta_0 * cost_0;

#line 132
    float rs_0 = (cosi_0 - _S22) / (cosi_0 + _S22);
    float _S23 = eta_0 * cosi_0;

#line 133
    float rp_0 = (_S23 - cost_0) / (_S23 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 53
float albedoAt_0(uint i_1, KernelContext_0 thread* kernelContext_2)
{

#line 53
    return (as_type<float>((kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 20U + i_1])));
}


#line 105
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_3)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 31.0f;
    float y_0 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S24 = min(uint(x_0), 30U);
    uint _S25 = min(uint(y_0), 30U);
    float fx_0 = x_0 - float(_S24);
    float fy_0 = y_0 - float(_S25);
    uint o_1 = _S25 * 32U + _S24;

#line 113
    float _S26 = albedoAt_0(o_1, kernelContext_3);

#line 113
    float _S27 = albedoAt_0(o_1 + 1U, kernelContext_3);
    float a_0 = mix(_S26, _S27, fx_0);
    uint _S28 = o_1 + 32U;

#line 115
    float _S29 = albedoAt_0(_S28, kernelContext_3);

#line 115
    float _S30 = albedoAt_0(_S28 + 1U, kernelContext_3);
    return mix(a_0, mix(_S29, _S30, fx_0), fy_0);
}


#line 221 "shaders/include/rc_common.slang"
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


#line 96 "shaders/aerion/rc_gather.slang"
void basis_0(float3 n_3, float3 thread* t_2, float3 thread* b_0)
{
    float _S45 = n_3.z;

#line 98
    float s_0;

#line 98
    if(_S45 >= 0.0f)
    {

#line 98
        s_0 = 1.0f;

#line 98
    }
    else
    {

#line 98
        s_0 = -1.0f;

#line 98
    }
    float a_1 = -1.0f / (s_0 + _S45);
    float _S46 = n_3.x;

#line 100
    float _S47 = n_3.y;

#line 100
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


#line 633 "shaders/aerion/rc_gather.slang"
float3 sampleProbeOctBilinear_0(uint probeIdx_2, uint atlasCols_1, float3 dir_0, KernelContext_0 thread* kernelContext_4)
{
    uint2 origin_0 = rcProbeAtlasOrigin_0(probeIdx_2, atlasCols_1);

    float2 pos_0 = saturate(rcOctEncode_0(dir_0)) * float2(8.0f)  - float2(0.5f) ;
    int2 _S53 = int2(int(7), int(7));

#line 638
    int2 c0_0 = clamp(int2(floor(pos_0)), int2(int(0), int(0)), _S53);
    int2 _S54 = min(c0_0 + int2(int(1), int(1)), _S53);
    float2 f_2 = saturate(pos_0 - float2(c0_0));
    int2 _S55 = int2(origin_0);

#line 641
    int3 _S56 = int3(_S55 + c0_0, int(0));
    int3 _S57 = int3(_S55 + int2(_S54.x, c0_0.y), int(0));
    int3 _S58 = int3(_S55 + int2(c0_0.x, _S54.y), int(0));
    int3 _S59 = int3(_S55 + _S54, int(0));
    float3 _S60 = float3(f_2.x) ;

#line 645
    return mix(mix(((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S56)).xy), uint(((_S56)).z))).xyz, ((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S57)).xy), uint(((_S57)).z))).xyz, _S60), mix(((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S58)).xy), uint(((_S58)).z))).xyz, ((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S59)).xy), uint(((_S59)).z))).xyz, _S60), float3(f_2.y) );
}


float3 sampleProbeGgxCone_0(uint probeIdx_3, uint atlasCols_2, float3 reflDir_0, float3 surfN_0, float rough_0, KernelContext_0 thread* kernelContext_5)
{
    thread float3 t_3;

#line 651
    thread float3 b_1;
    basis_0(reflDir_0, &t_3, &b_1);

    float _S61 = clamp(rough_0 * rough_0 * 0.75f, 0.039999999105930328f, 0.55000001192092896f);

#line 654
    float3 _S62 = sampleProbeOctBilinear_0(probeIdx_3, atlasCols_2, reflDir_0, kernelContext_5);

#line 661
    float3 _S63 = _S62 * float3(0.40000000596046448f) ;

#line 661
    uint k_2 = 0U;

#line 661
    float3 sum_2 = _S63;

#line 661
    float wSum_0 = 0.40000000596046448f;


    for(;;)
    {

#line 664
        if(k_2 < 4U)
        {
        }
        else
        {

#line 664
            break;
        }
        float3 d_1 = normalize(reflDir_0 + (t_3 * float3(OFFSETS_0[k_2].x)  + b_1 * float3(OFFSETS_0[k_2].y) ) * float3(_S61) );
        float _S64 = dot(d_1, surfN_0);

#line 667
        float3 d_2;

#line 667
        if(_S64 < 0.019999999552965164f)
        {

#line 667
            d_2 = normalize(d_1 + surfN_0 * float3((0.019999999552965164f - _S64)) );

#line 667
        }
        else
        {

#line 667
            d_2 = d_1;

#line 667
        }

#line 667
        float3 _S65 = sampleProbeOctBilinear_0(probeIdx_3, atlasCols_2, d_2, kernelContext_5);

        float3 sum_3 = sum_2 + _S65 * float3(0.15000000596046448f) ;
        float wSum_1 = wSum_0 + 0.15000000596046448f;

#line 664
        k_2 = k_2 + 1U;

#line 664
        sum_2 = sum_3;

#line 664
        wSum_0 = wSum_1;

#line 664
    }

#line 672
    return sum_2 / float3(wSum_0) ;
}


#line 184 "shaders/include/rc_common.slang"
float3 rcLoadBentNormal_0(float device* shBuf_1, uint probeIdx_4)
{
    uint o_3 = probeIdx_4 * 32U + 27U;
    return float3(shBuf_1[o_3], shBuf_1[o_3 + 1U], shBuf_1[o_3 + 2U]);
}



float3 rcEvalSh9DominantDir_0(float device* shBuf_2, uint probeIdx_5)
{
    uint o_4 = probeIdx_5 * 32U;



    float3 luma_0 = float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f);
    float3 v_1 = float3(dot(float3(shBuf_2[o_4 + 9U], shBuf_2[o_4 + 10U], shBuf_2[o_4 + 11U]), luma_0), dot(float3(shBuf_2[o_4 + 3U], shBuf_2[o_4 + 4U], shBuf_2[o_4 + 5U]), luma_0), dot(float3(shBuf_2[o_4 + 6U], shBuf_2[o_4 + 7U], shBuf_2[o_4 + 8U]), luma_0));
    float len2_0 = dot(v_1, v_1);

#line 200
    float3 _S66;
    if(len2_0 > 9.99999993922529029e-09f)
    {

#line 201
        _S66 = v_1 * float3(rsqrt(len2_0)) ;

#line 201
    }
    else
    {

#line 201
        _S66 = float3(0.0f, 0.0f, 0.0f);

#line 201
    }

#line 201
    return _S66;
}


#line 50 "shaders/aerion/rc_gather.slang"
float lum_0(float3 c_0)
{

#line 50
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 229
float3 clampFirefly_0(float3 c_1, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 232
        return c_1;
    }

#line 233
    float l_0 = lum_0(c_1);

#line 233
    float3 _S67;
    if(l_0 > maxRad_0)
    {

#line 234
        _S67 = c_1 * float3((maxRad_0 / l_0)) ;

#line 234
    }
    else
    {

#line 234
        _S67 = c_1;

#line 234
    }

#line 234
    return _S67;
}


#line 214 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_2)
{
    uint state_0 = v_2 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 326 "shaders/aerion/rc_gather.slang"
uint hashCell_0(float3 pos_1, float3 n_5, float3 camOrg_0, float baseCell_0, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_0) / max(baseCell_0 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S68 = int3(floor(pos_1 / float3(max(baseCell_0 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S69 = an_0.x;

#line 334
    float _S70 = an_0.y;

#line 334
    bool _S71;

#line 334
    if(_S69 >= _S70)
    {

#line 334
        _S71 = _S69 >= (an_0.z);

#line 334
    }
    else
    {

#line 334
        _S71 = false;

#line 334
    }

#line 334
    uint nq_0;

#line 334
    if(_S71)
    {

#line 334
        if((n_5.x) >= 0.0f)
        {

#line 334
            nq_0 = 0U;

#line 334
        }
        else
        {

#line 334
            nq_0 = 1U;

#line 334
        }

#line 334
    }
    else
    {

#line 335
        if(_S70 >= (an_0.z))
        {

#line 335
            if((n_5.y) >= 0.0f)
            {

#line 335
                nq_0 = 2U;

#line 335
            }
            else
            {

#line 335
                nq_0 = 3U;

#line 335
            }

#line 335
        }
        else
        {

#line 336
            if((n_5.z) >= 0.0f)
            {

#line 336
                nq_0 = 4U;

#line 336
            }
            else
            {

#line 336
                nq_0 = 5U;

#line 336
            }

#line 335
        }

#line 334
    }


    uint _S72 = (as_type<uint>((_S68.x)));

#line 337
    uint _S73 = (as_type<uint>((_S68.y)));

#line 337
    uint _S74 = (as_type<uint>((_S68.z)));

#line 337
    uint h1_0 = rcPcg_0(((((_S72 * 73856093U) ^ (_S73 * 19349663U)) ^ (_S74 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S72 * 2246822519U + _S73 * 3266489917U + _S74 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 371
void hashDeposit_0(float3 pos_2, float3 n_6, float3 camOrg_1, float baseCell_1, float3 rad_0, KernelContext_0 thread* kernelContext_6)
{

    float3 _S75 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_1;
    uint _S76 = hashCell_0(pos_2, n_6, camOrg_1, baseCell_1, &sig_1);

#line 376
    uint probe_0 = 0U;
    for(;;)
    {

#line 377
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 377
            break;
        }
        uint idx_1 = (_S76 + probe_0) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_6->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_1, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 381
        bool _S77;
        if(prev_0 == 0U)
        {

#line 382
            _S77 = true;

#line 382
        }
        else
        {

#line 382
            _S77 = prev_0 == sig_1;

#line 382
        }

#line 382
        if(_S77)
        {

            uint _S78 = 4U * idx_1;

#line 385
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S78 + 3U))), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S79 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+_S78)), uint(_S75.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S80 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S78 + 1U))), uint(_S75.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S81 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S78 + 2U))), uint(_S75.z * 1024.0f + 0.5f), memory_order_relaxed);

#line 386
            }

#line 392
            return;
        }

#line 377
        probe_0 = probe_0 + 1U;

#line 377
    }

#line 395
    return;
}


#line 54
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_7)
{

#line 54
    return kernelContext_7->lights_0[kernelContext_7->params_0[5U] * 20U + 5888U + 2U * inst_0];
}


#line 397
float iesFactor_0(uint po_0, float3 d_3, KernelContext_0 thread* kernelContext_8)
{

    float _S82 = d_3.x;

#line 400
    float _S83 = d_3.y;

#line 400
    float _S84 = d_3.z;


    float theta_0 = acos(clamp(- ((as_type<float>((kernelContext_8->lights_0[po_0 + 6U]))) * _S82 + (as_type<float>((kernelContext_8->lights_0[po_0 + 7U]))) * _S83 + (as_type<float>((kernelContext_8->lights_0[po_0 + 8U]))) * _S84), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((kernelContext_8->lights_0[po_0 + 3U]))) * _S82 + (as_type<float>((kernelContext_8->lights_0[po_0 + 4U]))) * _S83 + (as_type<float>((kernelContext_8->lights_0[po_0 + 5U]))) * _S84, (as_type<float>((kernelContext_8->lights_0[po_0]))) * _S82 + (as_type<float>((kernelContext_8->lights_0[po_0 + 1U]))) * _S83 + (as_type<float>((kernelContext_8->lights_0[po_0 + 2U]))) * _S84) * 57.2957763671875f;

#line 404
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 405
        phi_1 = phi_0 + 360.0f;

#line 405
    }
    else
    {

#line 405
        phi_1 = phi_0;

#line 405
    }

    uint _S85 = min(uint(theta_0), 179U);
    uint _S86 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S85);

    uint t_4 = po_0 + 9U;
    uint _S87 = t_4 + _S86 * 181U + _S85;
    uint _S88 = t_4 + (_S86 + 1U) * 181U + _S85;
    return mix(mix((as_type<float>((kernelContext_8->lights_0[_S87]))), (as_type<float>((kernelContext_8->lights_0[_S87 + 1U]))), ft_0), mix((as_type<float>((kernelContext_8->lights_0[_S88]))), (as_type<float>((kernelContext_8->lights_0[_S88 + 1U]))), ft_0), phi_1 - float(_S86));
}


#line 57
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 60
InstXform_0 loadInstXform_0(uint o_5, KernelContext_0 thread* kernelContext_9)
{
    thread InstXform_0 x_1;
    (&x_1)->r0_0 = float4((as_type<float>((kernelContext_9->instances_0[o_5]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 1U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 2U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 3U]))));
    (&x_1)->r1_0 = float4((as_type<float>((kernelContext_9->instances_0[o_5 + 4U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 5U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 6U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 7U]))));
    (&x_1)->r2_0 = float4((as_type<float>((kernelContext_9->instances_0[o_5 + 8U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 9U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 10U]))), (as_type<float>((kernelContext_9->instances_0[o_5 + 11U]))));
    return x_1;
}


#line 51
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_10)
{

#line 51
    uint _S89 = 3U * v_3;

#line 51
    return float3(kernelContext_10->positions_0[_S89], kernelContext_10->positions_0[_S89 + 1U], kernelContext_10->positions_0[_S89 + 2U]);
}


#line 69
float3 xformPoint_0(const InstXform_0 thread* x_2, float3 v_4)
{
    return float3(dot(x_2->r0_0.xyz, v_4) + x_2->r0_0.w, dot(x_2->r1_0.xyz, v_4) + x_2->r1_0.w, dot(x_2->r2_0.xyz, v_4) + x_2->r2_0.w);
}


#line 417
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_11)
{
    uint inst_1 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_11->instances_0[inst_1 + 2U] * 44U;
    float op_0 = kernelContext_11->materials_0[mi_0 + 22U];
    uint texOp_0 = uint(kernelContext_11->materials_0[mi_0 + 23U]);
    if(texOp_0 == 0U)
    {

#line 424
        return op_0;
    }

#line 425
    uint vo_0 = kernelContext_11->instances_0[inst_1];
    uint tri_0 = kernelContext_11->instances_0[inst_1 + 1U] + 3U * prim_0;



    uint _S90 = 8U * (kernelContext_11->indices_0[tri_0] + vo_0);
    uint _S91 = 8U * (kernelContext_11->indices_0[tri_0 + 1U] + vo_0);
    uint _S92 = 8U * (kernelContext_11->indices_0[tri_0 + 2U] + vo_0);
    float _S93 = bary_0.x;

#line 433
    float _S94 = bary_0.y;

#line 433
    float2 uv_1 = float2((1.0f - _S93 - _S94))  * float2(kernelContext_11->uvs_0[_S90], kernelContext_11->uvs_0[_S90 + 1U]) + float2(_S93)  * float2(kernelContext_11->uvs_0[_S91], kernelContext_11->uvs_0[_S91 + 1U]) + float2(_S94)  * float2(kernelContext_11->uvs_0[_S92], kernelContext_11->uvs_0[_S92 + 1U]);
    return op_0 * (((&kernelContext_11->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample((kernelContext_11->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).x;
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 439 "shaders/aerion/rc_gather.slang"
float shadowSimple_0(float3 org_1, float3 dir_1, float maxT_0, KernelContext_0 thread* kernelContext_12)
{

#line 439
    float tMin_0;

    if(kernelContext_12->params_0[9U] == 0U)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = org_1;
        (&ray_0)->Direction_0 = dir_1;
        (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
        (&ray_0)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_12->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        bool _S95 = ((&q_0)->next());
        uint _S96 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 451
        if(_S96 == 1U)
        {

#line 451
            tMin_0 = 0.0f;

#line 451
        }
        else
        {

#line 451
            tMin_0 = 1.0f;

#line 451
        }

#line 451
        return tMin_0;
    }

#line 451
    tMin_0 = 9.9999997473787516e-05f;

#line 451
    uint step_0 = 0U;

#line 451
    float trans_0 = 1.0f;



    for(;;)
    {

#line 455
        if(step_0 < 6U)
        {
        }
        else
        {

#line 455
            break;
        }

#line 455
        bool _S97;

        if(tMin_0 >= maxT_0)
        {

#line 457
            _S97 = true;

#line 457
        }
        else
        {

#line 457
            _S97 = trans_0 < 0.019999999552965164f;

#line 457
        }

#line 457
        if(_S97)
        {

#line 458
            break;
        }

#line 459
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = org_1;
        (&ray_1)->Direction_0 = dir_1;
        (&ray_1)->TMin_0 = tMin_0;
        (&ray_1)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_12->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S98 = ((&q_1)->next());
        uint _S99 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 467
        if(_S99 != 1U)
        {

#line 468
            break;
        }

#line 469
        uint _S100 = ((&q_1)->get_committed_instance_id());

#line 469
        uint _S101 = ((&q_1)->get_committed_primitive_id());

#line 469
        float2 _S102 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 469
        float _S103 = opacityAt_0(_S100, _S101, _S102, kernelContext_12);
        if(_S103 >= 0.99000000953674316f)
        {

#line 471
            return 0.0f;
        }

#line 472
        float trans_1 = trans_0 * (1.0f - _S103);
        float _S104 = ((&q_1)->get_committed_distance());

#line 473
        float _S105 = _S104 + 0.0010000000474974513f;

#line 455
        uint _S106 = step_0 + 1U;

#line 455
        tMin_0 = _S105;

#line 455
        step_0 = _S106;

#line 455
        trans_0 = trans_1;

#line 455
    }

#line 475
    return trans_0;
}


#line 248
float evalMicroGtao_0(uint2 px_3, uint w_2, uint h_2, float3 p_3, float3 n_7, float z_0, float3 camOrg_2, float tanHalf_0, float aspect_1, float aoRadius_0, float aoStrength_0, uint frameIdx_0, KernelContext_0 thread* kernelContext_13)
{
    float _S107 = min(aoRadius_0, 0.34999999403953552f);

#line 250
    bool _S108;
    if(_S107 <= 0.0010000000474974513f)
    {

#line 251
        _S108 = true;

#line 251
    }
    else
    {

#line 251
        _S108 = aoStrength_0 <= 0.0010000000474974513f;

#line 251
    }

#line 251
    if(_S108)
    {

#line 251
        _S108 = true;

#line 251
    }
    else
    {

#line 251
        _S108 = z_0 <= 9.9999997473787516e-05f;

#line 251
    }

#line 251
    if(_S108)
    {

#line 252
        return 1.0f;
    }

#line 253
    float _S109 = float(h_2);

#line 253
    float _S110 = clamp(_S107 * _S109 / max(2.0f * z_0 * tanHalf_0, 0.0010000000474974513f), 1.5f, 16.0f);
    float2 _S111 = rcBlueNoise2_0(px_3, frameIdx_0, 2U);
    float _S112 = float(w_2);

#line 255
    float invW_0 = 1.0f / _S112;
    float invH_0 = 1.0f / _S109;

#line 256
    float _S113 = pf_0(21U, kernelContext_13);

#line 256
    float _S114 = pf_0(25U, kernelContext_13);

#line 256
    float _S115 = pf_0(29U, kernelContext_13);
    float3 _S116 = float3(_S113, _S114, _S115) * float3((2.0f * invW_0 * aspect_1 * tanHalf_0)) ;

#line 257
    float _S117 = pf_0(22U, kernelContext_13);

#line 257
    float _S118 = pf_0(26U, kernelContext_13);

#line 257
    float _S119 = pf_0(30U, kernelContext_13);
    float3 _S120 = float3(_S117, _S118, _S119) * float3((-2.0f * invH_0 * tanHalf_0)) ;

#line 258
    float _S121 = pf_0(21U, kernelContext_13);

#line 258
    float _S122 = pf_0(25U, kernelContext_13);

#line 258
    float _S123 = pf_0(29U, kernelContext_13);
    float3 _S124 = float3(_S121, _S122, _S123);

#line 259
    float _S125 = pf_0(17U, kernelContext_13);

#line 259
    float3 _S126 = _S124 * float3(((-1.0f + _S125) * aspect_1 * tanHalf_0)) ;

#line 259
    float _S127 = pf_0(22U, kernelContext_13);

#line 259
    float _S128 = pf_0(26U, kernelContext_13);

#line 259
    float _S129 = pf_0(30U, kernelContext_13);
    float3 _S130 = float3(_S127, _S128, _S129);

#line 260
    float _S131 = pf_0(18U, kernelContext_13);

#line 260
    float3 _S132 = _S126 + _S130 * float3(((1.0f + _S131) * tanHalf_0)) ;

#line 260
    float _S133 = pf_0(23U, kernelContext_13);

#line 260
    float _S134 = pf_0(27U, kernelContext_13);

#line 260
    float _S135 = pf_0(31U, kernelContext_13);
    float3 _S136 = _S132 - float3(_S133, _S134, _S135);

#line 261
    uint s_1 = 0U;

#line 261
    float occSum_0 = 0.0f;

    for(;;)
    {

#line 263
        if(s_1 < 2U)
        {
        }
        else
        {

#line 263
            break;
        }
        float ang_0 = (float(s_1) + _S111.x) * 1.5707963705062866f;
        float2 _S137 = float2(cos(ang_0), sin(ang_0));

#line 266
        float hPos_0 = 0.0f;

#line 266
        float hNeg_0 = 0.0f;

#line 266
        int side_0 = int(-1);


        for(;;)
        {

#line 269
            if(side_0 <= int(1))
            {
            }
            else
            {

#line 269
                break;
            }

#line 269
            float best_0 = 0.0f;

#line 269
            uint st_0 = 0U;



            for(;;)
            {

#line 273
                if(st_0 < 3U)
                {
                }
                else
                {

#line 273
                    break;
                }

#line 273
                float _S138;

                if(st_0 == 0U)
                {

#line 275
                    _S138 = 0.25f;

#line 275
                }
                else
                {

#line 275
                    if(st_0 == 1U)
                    {

#line 275
                        _S138 = 0.57999998331069946f;

#line 275
                    }
                    else
                    {

#line 275
                        _S138 = 1.0f;

#line 275
                    }

#line 275
                }
                float2 sp_0 = float2(px_3) + float2(0.5f)  + _S137 * float2((float(side_0) * _S110 * (_S138 * (0.64999997615814209f + 0.34999999403953552f * _S111.y)))) ;
                float _S139 = sp_0.x;

#line 277
                if(_S139 < 0.0f)
                {

#line 277
                    _S108 = true;

#line 277
                }
                else
                {

#line 277
                    _S108 = _S139 >= _S112;

#line 277
                }

#line 277
                bool _S140;

#line 277
                if(_S108)
                {

#line 277
                    _S140 = true;

#line 277
                }
                else
                {

#line 277
                    _S140 = (sp_0.y) < 0.0f;

#line 277
                }

#line 277
                bool _S141;

#line 277
                if(_S140)
                {

#line 277
                    _S141 = true;

#line 277
                }
                else
                {

#line 277
                    _S141 = (sp_0.y) >= _S109;

#line 277
                }

#line 277
                if(_S141)
                {

#line 278
                    st_0 = st_0 + 1U;

#line 273
                    continue;
                }

#line 279
                int2 _S142 = int2(sp_0);
                int3 _S143 = int3(_S142, int(0));

#line 280
                float sz_0 = ((kernelContext_13->curGuide_0).read(vec<uint,2>(((_S143)).xy), uint(((_S143)).z))).w;
                if(sz_0 <= 0.0f)
                {

#line 282
                    st_0 = st_0 + 1U;

#line 273
                    continue;
                }

#line 284
                float3 d_4 = camOrg_2 + (_S136 + float3((float(_S142.x) + 0.5f))  * _S116 + float3((float(_S142.y) + 0.5f))  * _S120) * float3(sz_0)  - p_3;
                float d2_0 = dot(d_4, d_4);

#line 285
                bool _S144;
                if(d2_0 < 9.99999997475242708e-07f)
                {

#line 286
                    _S144 = true;

#line 286
                }
                else
                {

#line 286
                    _S144 = d2_0 > (_S107 * _S107);

#line 286
                }

#line 286
                if(_S144)
                {

#line 287
                    st_0 = st_0 + 1U;

#line 273
                    continue;
                }

#line 273
                best_0 = max(best_0, saturate(dot(d_4, n_7) * rsqrt(d2_0) - 0.11999999731779099f) * saturate(1.0f - d2_0 / (_S107 * _S107)));

#line 273
                st_0 = st_0 + 1U;

#line 273
            }

#line 292
            if(side_0 > int(0))
            {

#line 292
                hPos_0 = best_0;

#line 292
            }
            else
            {

#line 292
                hNeg_0 = best_0;

#line 292
            }

#line 269
            side_0 = side_0 + int(2);

#line 269
        }

#line 294
        float occSum_1 = occSum_0 + (hPos_0 + hNeg_0);

#line 263
        s_1 = s_1 + 1U;

#line 263
        occSum_0 = occSum_1;

#line 263
    }

#line 296
    return pow(saturate(1.0f - occSum_0 * 0.2199999988079071f), aoStrength_0);
}


#line 237
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S145 = float3(ao_0) ;
    return clamp(max(_S145, ((_S145 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S145 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S145), float3(0.0f) , float3(1.0f) );
}


#line 144
float3 sampleVndfWorld_0(float3 wo_0, float3 n_8, float alpha_1, float u1_0, float u2_0)
{
    thread float3 t_5;

#line 146
    thread float3 b_2;
    basis_0(n_8, &t_5, &b_2);

    float3 vh_0 = normalize(float3(alpha_1 * dot(wo_0, t_5), alpha_1 * dot(wo_0, b_2), max(dot(wo_0, n_8), 9.9999997473787516e-05f)));
    float _S146 = vh_0.x;

#line 150
    float _S147 = vh_0.y;

#line 150
    float lensq_0 = _S146 * _S146 + _S147 * _S147;

#line 150
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 151
        t1_0 = float3(- _S147, _S146, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 151
    }
    else
    {

#line 151
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 151
    }

    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_2 = 6.2831854820251465f * u2_0;
    float a_2 = r_1 * cos(phi_2);

    float s_2 = 0.5f * (1.0f + vh_0.z);
    float _S148 = 1.0f - a_2 * a_2;

#line 158
    float bs_0 = (1.0f - s_2) * sqrt(max(_S148, 0.0f)) + s_2 * (r_1 * sin(phi_2));
    float3 nh_0 = float3(a_2)  * t1_0 + float3(bs_0)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S148 - bs_0 * bs_0)))  * vh_0;
    float3 hL_0 = normalize(float3(alpha_1 * nh_0.x, alpha_1 * nh_0.y, max(0.0f, nh_0.z)));
    return normalize(t_5 * float3(hL_0.x)  + b_2 * float3(hL_0.y)  + n_8 * float3(hL_0.z) );
}


#line 200
float3 envRadiance_0(float3 dir_2, KernelContext_0 thread* kernelContext_14)
{
    uint ew_0 = kernelContext_14->params_0[7U];
    uint eh_0 = kernelContext_14->params_0[8U];

#line 203
    bool _S149;
    if(ew_0 == 0U)
    {

#line 204
        _S149 = true;

#line 204
    }
    else
    {

#line 204
        _S149 = eh_0 == 0U;

#line 204
    }

#line 204
    if(_S149)
    {

#line 205
        return float3(0.0f) ;
    }

    float fx_1 = fract(atan2(dir_2.z, dir_2.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S150 = eh_0 - 1U;

#line 209
    float fy_1 = clamp(acos(clamp(dir_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S150));
    int x0_0 = int(floor(fx_1));
    int y0_0 = int(floor(fy_1));
    float tx_0 = fx_1 - float(x0_0);
    float ty_0 = fy_1 - float(y0_0);
    int _S151 = int(ew_0);

#line 214
    int _S152 = x0_0 % _S151;

#line 214
    int _S153 = (_S152 + _S151) % _S151;

#line 214
    uint ix0_0 = uint(_S153);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S154 = iy0_0 * ew_0;

#line 218
    uint o00_0 = (_S154 + ix0_0) * 3U;
    uint o10_0 = (_S154 + ix1_0) * 3U;
    uint _S155 = min(iy0_0 + 1U, _S150) * ew_0;

#line 220
    uint o01_0 = (_S155 + ix0_0) * 3U;
    uint o11_0 = (_S155 + ix1_0) * 3U;

#line 226
    float3 _S156 = float3(tx_0) ;

#line 226
    return mix(mix(float3(kernelContext_14->envPixels_0[o00_0], kernelContext_14->envPixels_0[o00_0 + 1U], kernelContext_14->envPixels_0[o00_0 + 2U]), float3(kernelContext_14->envPixels_0[o10_0], kernelContext_14->envPixels_0[o10_0 + 1U], kernelContext_14->envPixels_0[o10_0 + 2U]), _S156), mix(float3(kernelContext_14->envPixels_0[o01_0], kernelContext_14->envPixels_0[o01_0 + 1U], kernelContext_14->envPixels_0[o01_0 + 2U]), float3(kernelContext_14->envPixels_0[o11_0], kernelContext_14->envPixels_0[o11_0 + 1U], kernelContext_14->envPixels_0[o11_0 + 2U]), _S156), float3(ty_0) );
}


#line 52
float3 vertexNormal_0(uint v_5, KernelContext_0 thread* kernelContext_15)
{

#line 52
    uint _S157 = 3U * v_5;

#line 52
    return float3(kernelContext_15->vnormals_0[_S157], kernelContext_15->vnormals_0[_S157 + 1U], kernelContext_15->vnormals_0[_S157 + 2U]);
}




struct NormalXform_0
{
    float3 c0_1;
    float3 c1_0;
    float3 c2_0;
};


#line 74
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_3)
{
    float3 r0_1 = x_3->r0_0.xyz;
    float3 r1_1 = x_3->r1_0.xyz;
    float3 r2_1 = x_3->r2_0.xyz;
    float3 c0_2 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_2);

#line 82
    float invDet_0;
    if((abs(det_0)) > 9.99999968265522539e-21f)
    {

#line 83
        invDet_0 = 1.0f / det_0;

#line 83
    }
    else
    {

#line 83
        invDet_0 = 1.0f;

#line 83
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
float3 terminatorLift_0(float3 d_5, float3 n_10)
{
    float l_1 = dot(n_10, n_10);
    if(l_1 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S158 = n_10 * float3(rsqrt(l_1)) ;
    return float3(- min(dot(d_5, _S158), 0.0f))  * _S158;
}

float3 shadingPointOffset_0(float3 p_4, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S159 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S160 = float3(b1_0) ;

#line 20
    float3 _S161 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S159 * n0_0 + _S160 * n1_0 + _S161 * n2_0, ng_0)) < 0.0f)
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
    return p_4 + _S159 * terminatorLift_0(p_4 - p0_0, float3(s_3)  * n0_0) + _S160 * terminatorLift_0(p_4 - p1_0, float3(s_3)  * n1_0) + _S161 * terminatorLift_0(p_4 - p2_0, float3(s_3)  * n2_0);
}


#line 177 "shaders/aerion/rc_gather.slang"
float dispersiveIor_0(float ior_0, float dispersion_0, float u_1)
{
    float lam_0 = 660.0f - 220.0f * u_1;

    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_0 * lam_0) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0010000467300415f);
}


#line 55
float hash01_0(uint seed_0)
{

#line 55
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 137
float3 schlick_0(float3 f0_0, float c_2)
{
    float m_0 = 1.0f - c_2;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 299
uint sampleAlias_0(uint count_0, float u_2, KernelContext_0 thread* kernelContext_16)
{
    float s_4 = u_2 * float(count_0);
    uint _S162 = min(uint(s_4), count_0 - 1U);

    uint base_0 = 2U * _S162;

#line 304
    uint _S163;
    if((s_4 - float(_S162)) < (kernelContext_16->emitCdf_0)[base_0])
    {

#line 305
        _S163 = _S162;

#line 305
    }
    else
    {

#line 305
        _S163 = (as_type<uint>((kernelContext_16->emitCdf_0[base_0 + 1U])));

#line 305
    }

#line 305
    return _S163;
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

#line 318
        return 1.0f;
    }

#line 319
    if(cosl_0 <= cosHalf_0)
    {

#line 320
        return 0.0f;
    }

#line 321
    float t_6 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_6 * t_6 * (3.0f - 2.0f * t_6) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 490
float3 shadeSpecDirectOnly_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, bool includeEm_0, uint seed_1, KernelContext_0 thread* kernelContext_17)
{

#line 490
    float3 wi_0;

#line 490
    float dist_0;

#line 490
    bool _S164;

    float3 _S165 = float3(0.0f) ;
    float3 _S166 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 493
    uint _S167 = recvMask_0(instIdx_1, kernelContext_17);

    uint _S168 = kernelContext_17->params_0[5U];

#line 495
    uint li_0 = 0U;

#line 495
    float3 directIrr_0 = _S165;
    for(;;)
    {

#line 496
        if(li_0 < _S168)
        {
        }
        else
        {

#line 496
            break;
        }
        uint o_6 = li_0 * 20U;
        uint kind_0 = kernelContext_17->lights_0[o_6];
        if(kind_0 == 3U)
        {

#line 500
            _S164 = true;

#line 500
        }
        else
        {

#line 500
            _S164 = (kernelContext_17->lights_0[o_6 + 14U] & _S167) == 0U;

#line 500
        }

#line 500
        if(_S164)
        {

#line 501
            li_0 = li_0 + 1U;

#line 496
            continue;
        }

#line 502
        float3 col_1 = float3((as_type<float>((kernelContext_17->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_17->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_17->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_17->lights_0[o_6 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_17->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_17->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_17->lights_0[o_6 + 7U]))));

#line 503
        float3 liRad_0;



        if(kind_0 == 1U)
        {

#line 507
            wi_0 = - normalize(vec_0);

#line 507
            dist_0 = 1.00000001504746622e+30f;

#line 507
            liRad_0 = col_1;

#line 507
        }
        else
        {

#line 515
            float3 toL_0 = vec_0 - hitP_0;
            float _S169 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S169);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_1 / float3(_S169) ;
            uint _S170 = o_6 + 15U;

#line 520
            if(kernelContext_17->lights_0[_S170] != 0U)
            {

#line 520
                float _S171 = iesFactor_0(kernelContext_17->lights_0[_S170] - 1U, - wi_1, kernelContext_17);

#line 520
                wi_0 = liRad_1 * float3(_S171) ;

#line 520
            }
            else
            {

#line 520
                wi_0 = liRad_1;

#line 520
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_17->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_17->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_17->lights_0[o_6 + 10U])))), - wi_1) * (as_type<float>((kernelContext_17->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_17->lights_0[o_6 + 12U]))));

#line 525
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 522
            }
            else
            {

#line 522
                liRad_0 = wi_0;

#line 522
            }

#line 522
            wi_0 = wi_1;

#line 522
            dist_0 = dist_1;

#line 507
        }

#line 529
        float c_3 = dot(hitN_0, wi_0);

#line 529
        float3 directIrr_1;
        if(c_3 > 0.0f)
        {

#line 530
            float _S172 = shadowSimple_0(_S166, wi_0, dist_0 * 0.99900001287460327f, kernelContext_17);


            if(_S172 > 0.0f)
            {

#line 533
                directIrr_1 = directIrr_0 + liRad_0 * float3((c_3 * _S172 / 3.1415927410125732f)) ;

#line 533
            }
            else
            {

#line 533
                directIrr_1 = directIrr_0;

#line 533
            }

#line 530
        }
        else
        {

#line 530
            directIrr_1 = directIrr_0;

#line 530
        }

#line 530
        directIrr_0 = directIrr_1;

#line 496
        li_0 = li_0 + 1U;

#line 496
    }

#line 537
    uint emitterCount_0 = kernelContext_17->params_0[6U];
    if(emitterCount_0 > 0U)
    {
        bool _S173 = emitterCount_0 <= 4U;

#line 540
        if(_S173)
        {

#line 540
            li_0 = emitterCount_0;

#line 540
        }
        else
        {

#line 540
            li_0 = 1U;

#line 540
        }

#line 540
        uint ei_0 = 0U;
        for(;;)
        {

#line 541
            if(ei_0 < li_0)
            {
            }
            else
            {

#line 541
                break;
            }

#line 541
            uint lo_0;

            if(_S173)
            {

#line 543
                lo_0 = ei_0;

#line 543
            }
            else
            {

#line 543
                uint _S174 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), kernelContext_17);

#line 543
                lo_0 = _S174;

#line 543
            }
            uint e_0 = lo_0 * 16U;
            float3 a_3 = float3(kernelContext_17->emitters_0[e_0], kernelContext_17->emitters_0[e_0 + 1U], kernelContext_17->emitters_0[e_0 + 2U]);
            float3 b_3 = float3(kernelContext_17->emitters_0[e_0 + 3U], kernelContext_17->emitters_0[e_0 + 4U], kernelContext_17->emitters_0[e_0 + 5U]);
            float3 cTri_0 = float3(kernelContext_17->emitters_0[e_0 + 6U], kernelContext_17->emitters_0[e_0 + 7U], kernelContext_17->emitters_0[e_0 + 8U]);
            float3 le_0 = float3(kernelContext_17->emitters_0[e_0 + 9U], kernelContext_17->emitters_0[e_0 + 10U], kernelContext_17->emitters_0[e_0 + 11U]);
            float area_0 = kernelContext_17->emitters_0[e_0 + 12U];
            if(_S173)
            {

#line 550
                dist_0 = 1.0f;

#line 550
            }
            else
            {

#line 550
                dist_0 = max(kernelContext_17->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 550
            }

            float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
            float u2_1 = hash01_0(seed_1 + 37U + ei_0 * 53U);

            float3 toL_1 = a_3 * float3((1.0f - su_0))  + b_3 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
            float _S175 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
            float dist_2 = sqrt(_S175);
            float3 wi_2 = toL_1 / float3(dist_2) ;
            float cosi_1 = dot(hitN_0, wi_2);
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_3, cTri_0 - a_3)), wi_2));
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_17->emitters_0[e_0 + 15U]);
            if(cosi_1 > 0.0f)
            {

#line 562
                _S164 = cosl_1 > 9.9999997473787516e-06f;

#line 562
            }
            else
            {

#line 562
                _S164 = false;

#line 562
            }

#line 562
            bool _S176;

#line 562
            if(_S164)
            {

#line 562
                _S176 = sp_1 > 0.0f;

#line 562
            }
            else
            {

#line 562
                _S176 = false;

#line 562
            }

#line 562
            if(_S176)
            {

#line 562
                float _S177 = shadowSimple_0(_S166, wi_2, dist_2 * 0.99900001287460327f, kernelContext_17);


                if(_S177 > 0.0f)
                {

#line 565
                    wi_0 = directIrr_0 + le_0 * float3((_S177 * area_0 * cosi_1 * cosl_1 * sp_1 / (3.1415927410125732f * _S175 * dist_0))) ;

#line 565
                }
                else
                {

#line 565
                    wi_0 = directIrr_0;

#line 565
                }

#line 565
                directIrr_0 = wi_0;

#line 562
            }

#line 541
            ei_0 = ei_0 + 1U;

#line 541
        }

#line 538
    }

#line 570
    if(includeEm_0)
    {

#line 570
        wi_0 = hitEm_0;

#line 570
    }
    else
    {

#line 570
        wi_0 = _S165;

#line 570
    }

#line 570
    return wi_0 + float3((1.0f - hitMetal_0))  * hitAlb_0 * directIrr_0;
}


#line 345
bool hashQuery_0(float3 pos_3, float3 n_11, float3 camOrg_3, float baseCell_2, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_18)
{
    thread uint sig_2;
    uint _S178 = hashCell_0(pos_3, n_11, camOrg_3, baseCell_2, &sig_2);

#line 348
    uint probe_1 = 0U;
    for(;;)
    {

#line 349
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 349
            break;
        }
        uint idx_2 = (_S178 + probe_1) & 262143U;
        uint device* _S179 = kernelContext_18->hashKeys_0+idx_2;

#line 352
        uint k_3 = *_S179;
        if((*_S179) == sig_2)
        {
            uint _S180 = 4U * idx_2;
            if(kernelContext_18->hashRadiance_0[_S180 + 3U] > 0.05000000074505806f)
            {
                *outRad_0 = float3(kernelContext_18->hashRadiance_0[_S180], kernelContext_18->hashRadiance_0[_S180 + 1U], kernelContext_18->hashRadiance_0[_S180 + 2U]);
                return true;
            }
            *outRad_0 = float3(0.0f) ;
            return false;
        }
        if(k_3 == 0U)
        {

#line 365
            break;
        }

#line 349
        probe_1 = probe_1 + 1U;

#line 349
    }

#line 367
    *outRad_0 = float3(0.0f) ;
    return false;
}


#line 478
float3 cosineHemisphere_0(float u1_1, float u2_2, float3 n_12)
{
    float r_2 = sqrt(max(u1_1, 0.0f));
    float phi_3 = 6.2831854820251465f * u2_2;
    float x_4 = r_2 * cos(phi_3);
    float y_3 = r_2 * sin(phi_3);
    float z_1 = sqrt(max(1.0f - u1_1, 0.0f));
    thread float3 t_7;

#line 485
    thread float3 b_4;
    basis_0(n_12, &t_7, &b_4);
    return normalize(t_7 * float3(x_4)  + b_4 * float3(y_3)  + n_12 * float3(z_1) );
}


#line 573
float3 shadeSpecOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, bool includeEm_1, float3 camOrg_4, float baseCell_3, bool useCache_0, uint seed_2, KernelContext_0 thread* kernelContext_19)
{

#line 573
    float3 _S181 = shadeSpecDirectOnly_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, includeEm_1, seed_2, kernelContext_19);


    float3 _S182 = float3(0.0f) ;

#line 576
    thread float3 cached_0 = _S182;

#line 576
    bool cacheHit_0;
    if(useCache_0)
    {

#line 577
        bool _S183 = hashQuery_0(hitP_1, hitN_1, camOrg_4, baseCell_3, &cached_0, kernelContext_19);

#line 577
        cacheHit_0 = _S183;

#line 577
    }
    else
    {

#line 577
        cacheHit_0 = false;

#line 577
    }


    bool _S184 = !cacheHit_0;

#line 580
    if(_S184)
    {

#line 580
        cacheHit_0 = true;

#line 580
    }
    else
    {

#line 580
        cacheHit_0 = (hash01_0(seed_2 + 131U)) < 0.25f;

#line 580
    }

#line 580
    if(cacheHit_0)
    {
        float3 bDir_0 = cosineHemisphere_0(hash01_0(seed_2 + 137U), hash01_0(seed_2 + 149U), hitN_1);
        thread RayDesc_0 br_0;
        (&br_0)->Origin_0 = hitP_1 + nOut_1 * float3(max(baseCell_3 * 0.019999999552965164f, 0.0020000000949949026f)) ;
        (&br_0)->Direction_0 = bDir_0;
        (&br_0)->TMin_0 = 0.0010000000474974513f;
        (&br_0)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> bq_0;
        (&bq_0)->reset({ (br_0.Origin_0), (br_0.Direction_0), (br_0.TMin_0), (br_0.TMax_0) }, (kernelContext_19->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S185 = ((&bq_0)->next());

        uint _S186 = (_slang_committed_intersection_type_to_uint((&bq_0)->get_committed_intersection_type()));

#line 592
        float3 fresh_0;

#line 592
        if(_S186 != 1U)
        {

#line 592
            bool hasEnv_0;

            if(kernelContext_19->params_0[7U] > 0U)
            {

#line 594
                hasEnv_0 = kernelContext_19->params_0[8U] > 0U;

#line 594
            }
            else
            {

#line 594
                hasEnv_0 = false;

#line 594
            }
            if(hasEnv_0)
            {

#line 595
                float3 _S187 = envRadiance_0(bDir_0, kernelContext_19);

#line 595
                fresh_0 = _S187;

#line 595
            }
            else
            {

#line 595
                float _S188 = pf_0(14U, kernelContext_19);

#line 595
                float _S189 = pf_0(15U, kernelContext_19);

#line 595
                float _S190 = pf_0(16U, kernelContext_19);

#line 595
                fresh_0 = float3(_S188, _S189, _S190);

#line 595
            }

#line 592
        }
        else
        {

#line 599
            uint bi_0 = ((&bq_0)->get_committed_instance_id());
            uint bp_0 = ((&bq_0)->get_committed_primitive_id());
            float2 bb_0 = ((&bq_0)->get_committed_triangle_barycentric_coord());
            uint binst_0 = bi_0 * 16U;
            uint bvo_0 = kernelContext_19->instances_0[binst_0];
            uint btri_0 = kernelContext_19->instances_0[binst_0 + 1U] + 3U * bp_0;
            uint bmi_0 = kernelContext_19->instances_0[binst_0 + 2U] * 44U;
            uint bi0_0 = kernelContext_19->indices_0[btri_0] + bvo_0;
            uint bi1_0 = kernelContext_19->indices_0[btri_0 + 1U] + bvo_0;
            uint bi2_0 = kernelContext_19->indices_0[btri_0 + 2U] + bvo_0;

#line 608
            InstXform_0 _S191 = loadInstXform_0(binst_0 + 4U, kernelContext_19);

#line 608
            float3 _S192 = vertexPos_0(bi0_0, kernelContext_19);

#line 608
            thread InstXform_0 _S193 = _S191;

#line 608
            float3 _S194 = xformPoint_0(&_S193, _S192);

#line 608
            float3 _S195 = vertexPos_0(bi1_0, kernelContext_19);

#line 608
            thread InstXform_0 _S196 = _S191;

#line 608
            float3 _S197 = xformPoint_0(&_S196, _S195);

#line 608
            float3 _S198 = vertexPos_0(bi2_0, kernelContext_19);

#line 608
            thread InstXform_0 _S199 = _S191;

#line 608
            float3 _S200 = xformPoint_0(&_S199, _S198);

#line 613
            float _S201 = bb_0.x;

#line 613
            float _S202 = bb_0.y;

#line 613
            float3 bHitP_0 = float3((1.0f - _S201 - _S202))  * _S194 + float3(_S201)  * _S197 + float3(_S202)  * _S200;
            float3 bng_0 = normalize(cross(_S197 - _S194, _S200 - _S194));
            if((dot(bng_0, bDir_0)) <= 0.0f)
            {

#line 615
                fresh_0 = bng_0;

#line 615
            }
            else
            {

#line 615
                fresh_0 = - bng_0;

#line 615
            }
            float3 bAlb_0 = float3(kernelContext_19->materials_0[bmi_0], kernelContext_19->materials_0[bmi_0 + 1U], kernelContext_19->materials_0[bmi_0 + 2U]);
            float3 bEm_0 = float3(kernelContext_19->materials_0[bmi_0 + 3U], kernelContext_19->materials_0[bmi_0 + 4U], kernelContext_19->materials_0[bmi_0 + 5U]);
            float bMet_0 = kernelContext_19->materials_0[bmi_0 + 6U];
            thread float3 bCached_0 = _S182;
            if(useCache_0)
            {

#line 620
                bool _S203 = hashQuery_0(bHitP_0, fresh_0, camOrg_4, baseCell_3, &bCached_0, kernelContext_19);

#line 620
            }

#line 620
            float3 _S204 = shadeSpecDirectOnly_0(bi_0, bHitP_0, fresh_0, fresh_0, bAlb_0, bEm_0, bMet_0, false, seed_2 + 173U, kernelContext_19);

#line 620
            fresh_0 = _S204 + float3((1.0f - bMet_0))  * bAlb_0 * bCached_0;

#line 592
        }

#line 625
        if(useCache_0)
        {

#line 625
            hashDeposit_0(hitP_1, hitN_1, camOrg_4, baseCell_3, fresh_0, kernelContext_19);

#line 625
        }

        if(_S184)
        {

#line 628
            cached_0 = fresh_0;

#line 627
        }

#line 580
    }

#line 630
    return _S181 + float3((1.0f - hitMetal_1))  * hitAlb_1 * cached_0;
}


#line 676
float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_5, float baseCell_4, bool useCache_1, uint seed_3, float lambda_0, bool includeEm0_0, KernelContext_0 thread* kernelContext_20)
{

#line 676
    bool incEm_0;

    if(kernelContext_20->params_0[7U] > 0U)
    {

#line 678
        incEm_0 = kernelContext_20->params_0[8U] > 0U;

#line 678
    }
    else
    {

#line 678
        incEm_0 = false;

#line 678
    }

#line 678
    float _S205 = pf_0(14U, kernelContext_20);

#line 678
    float _S206 = pf_0(15U, kernelContext_20);

#line 678
    float _S207 = pf_0(16U, kernelContext_20);
    float3 _S208 = float3(_S205, _S206, _S207);

#line 679
    float3 _S209 = curOrg_0;

#line 679
    float3 _S210 = curDir_0;

#line 679
    uint bounce_0 = 0U;

#line 679
    float3 _S211 = thr_0;

    for(;;)
    {

#line 681
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 681
            break;
        }
        if((max(_S211.x, max(_S211.y, _S211.z))) < 0.0010000000474974513f)
        {

#line 684
            return float3(0.0f) ;
        }

#line 685
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S209;
        (&ray_2)->Direction_0 = _S210;
        (&ray_2)->TMin_0 = 0.0010000000474974513f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_20->scene_0), (12U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S212 = ((&q_2)->next());
        uint _S213 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 693
        if(_S213 != 1U)
        {

#line 694
            if(incEm_0)
            {

#line 694
                float3 _S214 = envRadiance_0(_S210, kernelContext_20);

#line 694
                _S209 = _S214;

#line 694
            }
            else
            {

#line 694
                _S209 = _S208;

#line 694
            }

#line 694
            return _S211 * _S209;
        }
        uint instIdx_3 = ((&q_2)->get_committed_instance_id());
        uint prim_1 = ((&q_2)->get_committed_primitive_id());
        float2 bary_1 = ((&q_2)->get_committed_triangle_barycentric_coord());
        uint inst_2 = instIdx_3 * 16U;
        uint vo_1 = kernelContext_20->instances_0[inst_2];
        uint tri_1 = kernelContext_20->instances_0[inst_2 + 1U] + 3U * prim_1;
        uint mi_1 = kernelContext_20->instances_0[inst_2 + 2U] * 44U;
        uint i0_0 = kernelContext_20->indices_0[tri_1] + vo_1;
        uint i1_0 = kernelContext_20->indices_0[tri_1 + 1U] + vo_1;
        uint i2_0 = kernelContext_20->indices_0[tri_1 + 2U] + vo_1;

#line 705
        InstXform_0 _S215 = loadInstXform_0(inst_2 + 4U, kernelContext_20);

#line 705
        float3 _S216 = vertexPos_0(i0_0, kernelContext_20);

#line 705
        thread InstXform_0 _S217 = _S215;

#line 705
        float3 _S218 = xformPoint_0(&_S217, _S216);

#line 705
        float3 _S219 = vertexPos_0(i1_0, kernelContext_20);

#line 705
        thread InstXform_0 _S220 = _S215;

#line 705
        float3 _S221 = xformPoint_0(&_S220, _S219);

#line 705
        float3 _S222 = vertexPos_0(i2_0, kernelContext_20);

#line 705
        thread InstXform_0 _S223 = _S215;

#line 705
        float3 _S224 = xformPoint_0(&_S223, _S222);

#line 710
        float b1_1 = bary_1.x;
        float b2_1 = bary_1.y;
        float b0_0 = 1.0f - b1_1 - b2_1;

#line 712
        float3 _S225 = float3(b0_0) ;

#line 712
        float3 _S226 = float3(b1_1) ;

#line 712
        float3 _S227 = float3(b2_1) ;
        float3 hitP_2 = _S225 * _S218 + _S226 * _S221 + _S227 * _S224;
        float3 ng_1 = normalize(cross(_S221 - _S218, _S224 - _S218));
        bool outside_0 = (dot(ng_1, _S210)) <= 0.0f;

#line 715
        float3 ngFace_0;
        if(outside_0)
        {

#line 716
            ngFace_0 = ng_1;

#line 716
        }
        else
        {

#line 716
            ngFace_0 = - ng_1;

#line 716
        }

#line 716
        float3 _S228 = vertexNormal_0(i0_0, kernelContext_20);

#line 716
        float3 _S229 = vertexNormal_0(i1_0, kernelContext_20);

#line 716
        float3 _S230 = vertexNormal_0(i2_0, kernelContext_20);

#line 721
        float3 nsObj_0 = _S225 * _S228 + _S226 * _S229 + _S227 * _S230;

#line 721
        float3 nFace_0;

#line 721
        float3 hitAlb_2;

#line 721
        float3 hitP_3;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 722
            thread InstXform_0 _S231 = _S215;

#line 722
            NormalXform_0 _S232 = makeNormalXform_0(&_S231);

#line 722
            thread NormalXform_0 _S233 = _S232;

#line 722
            float3 _S234 = xformNormal_0(&_S233, _S228);

#line 722
            thread NormalXform_0 _S235 = _S232;

#line 722
            float3 _S236 = xformNormal_0(&_S235, _S229);

#line 722
            thread NormalXform_0 _S237 = _S232;

#line 722
            float3 _S238 = xformNormal_0(&_S237, _S230);

#line 728
            float3 ns_0 = normalize(_S225 * _S234 + _S226 * _S236 + _S227 * _S238);
            if((dot(ns_0, ng_1)) < 0.0f)
            {

#line 729
                nFace_0 = - ns_0;

#line 729
            }
            else
            {

#line 729
                nFace_0 = ns_0;

#line 729
            }
            if(outside_0)
            {

#line 730
                hitAlb_2 = nFace_0;

#line 730
            }
            else
            {

#line 730
                hitAlb_2 = - nFace_0;

#line 730
            }
            if(outside_0)
            {

#line 731
                hitP_3 = shadingPointOffset_0(hitP_2, _S218, _S221, _S224, _S234, _S236, _S238, b1_1, b2_1, ngFace_0);

#line 731
            }
            else
            {

#line 731
                hitP_3 = hitP_2;

#line 731
            }

#line 731
            nFace_0 = hitAlb_2;

#line 722
        }
        else
        {

#line 722
            nFace_0 = ngFace_0;

#line 722
            hitP_3 = hitP_2;

#line 722
        }

#line 734
        float3 hitAlb_3 = float3(kernelContext_20->materials_0[mi_1], kernelContext_20->materials_0[mi_1 + 1U], kernelContext_20->materials_0[mi_1 + 2U]);
        float3 hitEm_2 = float3(kernelContext_20->materials_0[mi_1 + 3U], kernelContext_20->materials_0[mi_1 + 4U], kernelContext_20->materials_0[mi_1 + 5U]);
        float hitMetal_2 = kernelContext_20->materials_0[mi_1 + 6U];
        float hitRough_0 = kernelContext_20->materials_0[mi_1 + 7U];
        uint texBase_0 = uint(kernelContext_20->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_20->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_20->materials_0[mi_1 + 12U]);
        bool _S239 = texBase_0 > 0U;

#line 741
        bool _S240;

#line 741
        if(_S239)
        {

#line 741
            _S240 = true;

#line 741
        }
        else
        {

#line 741
            _S240 = texMR_0 > 0U;

#line 741
        }

#line 741
        bool _S241;

#line 741
        if(_S240)
        {

#line 741
            _S241 = true;

#line 741
        }
        else
        {

#line 741
            _S241 = texEm_0 > 0U;

#line 741
        }

#line 741
        float3 hitEm_3;

#line 741
        float hitMetal_3;

#line 741
        float hitRough_1;

#line 741
        if(_S241)
        {
            uint _S242 = 8U * i0_0;
            uint _S243 = 8U * i1_0;
            uint _S244 = 8U * i2_0;

#line 745
            float2 uv_2 = float2(b0_0)  * float2(kernelContext_20->uvs_0[_S242], kernelContext_20->uvs_0[_S242 + 1U]) + float2(b1_1)  * float2(kernelContext_20->uvs_0[_S243], kernelContext_20->uvs_0[_S243 + 1U]) + float2(b2_1)  * float2(kernelContext_20->uvs_0[_S244], kernelContext_20->uvs_0[_S244 + 1U]);
            if(_S239)
            {

#line 746
                hitAlb_2 = hitAlb_3 * (((&kernelContext_20->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_20->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 746
            }
            else
            {

#line 746
                hitAlb_2 = hitAlb_3;

#line 746
            }



            if(texMR_0 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_20->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_20->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 755
                hitMetal_3 = hitMetal_2 * hRM_0.y;

#line 755
                hitRough_1 = hitRough_2;

#line 750
            }
            else
            {

#line 750
                hitMetal_3 = hitMetal_2;

#line 750
                hitRough_1 = hitRough_0;

#line 750
            }

#line 758
            if(texEm_0 > 0U)
            {

#line 758
                hitEm_3 = hitEm_2 * (((&kernelContext_20->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_20->texHeap_0->linearSampler_0), (uv_2), level((2.0f)))).xyz;

#line 758
            }
            else
            {

#line 758
                hitEm_3 = hitEm_2;

#line 758
            }

#line 741
        }
        else
        {

#line 741
            hitMetal_3 = hitMetal_2;

#line 741
            hitRough_1 = hitRough_0;

#line 741
            hitAlb_2 = hitAlb_3;

#line 741
            hitEm_3 = hitEm_2;

#line 741
        }

#line 763
        float hitTrans_0 = kernelContext_20->materials_0[mi_1 + 8U];
        float _S245 = max(kernelContext_20->materials_0[mi_1 + 9U], 1.0010000467300415f);
        float hitDisp_0 = kernelContext_20->materials_0[mi_1 + 21U];

#line 765
        bool _S246;
        if(lambda_0 >= 0.0f)
        {

#line 766
            _S246 = hitDisp_0 > 9.9999997473787516e-05f;

#line 766
        }
        else
        {

#line 766
            _S246 = false;

#line 766
        }

#line 766
        float hitIor_0;

#line 766
        if(_S246)
        {

#line 766
            hitIor_0 = dispersiveIor_0(_S245, hitDisp_0, lambda_0);

#line 766
        }
        else
        {

#line 766
            hitIor_0 = _S245;

#line 766
        }

        uint bSeed_0 = seed_3 + bounce_0 * 97U;

#line 768
        bool _S247;

        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 770
            _S247 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_3));

#line 770
        }
        else
        {

#line 770
            _S247 = false;

#line 770
        }

#line 770
        bool _S248;

#line 770
        float3 hHit_0;

#line 770
        float3 hHit_1;

#line 770
        float3 refl_0;

#line 770
        if(_S247)
        {

#line 770
            float eta_1;

            if(outside_0)
            {

#line 772
                eta_1 = hitIor_0;

#line 772
            }
            else
            {

#line 772
                eta_1 = 1.0f / hitIor_0;

#line 772
            }
            float3 woHit_0 = - _S210;
            float _S249 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 775
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S249, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 775
            }
            else
            {

#line 775
                hHit_0 = nFace_0;

#line 775
            }
            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 776
                hHit_1 = nFace_0;

#line 776
            }
            else
            {

#line 776
                hHit_1 = hHit_0;

#line 776
            }
            float _S250 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S250, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S251 = rHit_0 * rHit_0;

#line 780
            float kHit_0 = 1.0f - _S251 * (1.0f - _S250 * _S250);
            if(kHit_0 <= 0.0f)
            {

#line 781
                _S248 = true;

#line 781
            }
            else
            {

#line 781
                _S248 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 781
            }

#line 781
            float3 _S252;

#line 781
            float3 _S253;

#line 781
            if(_S248)
            {
                float3 refl_1 = normalize(reflect(_S210, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 784
                    refl_0 = normalize(reflect(_S210, ngFace_0));

#line 784
                }
                else
                {

#line 784
                    refl_0 = refl_1;

#line 784
                }

#line 783
                float3 _S254 = refl_0;

#line 783
                refl_0 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 783
                _S252 = _S254;

#line 783
                _S253 = _S211;

#line 781
            }
            else
            {

#line 790
                float3 _S255 = - woHit_0 * float3(rHit_0) ;

#line 790
                float3 refr_0 = normalize(_S255 + float3((rHit_0 * _S250 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S256 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S251 * (1.0f - _S256 * _S256);
                    if(kG_0 <= 0.0f)
                    {
                        float3 _S257 = normalize(reflect(_S210, ngFace_0));

#line 797
                        _S209 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 797
                        _S210 = _S257;

                        bounce_0 = bounce_0 + 1U;

#line 681
                        continue;
                    }

#line 681
                    refl_0 = normalize(_S255 + float3((rHit_0 * _S256 - sqrt(kG_0)))  * ngFace_0);

#line 791
                }
                else
                {

#line 791
                    refl_0 = refr_0;

#line 791
                }

#line 805
                float3 _S258 = _S211 * (hitAlb_2 * float3(_S251) );

#line 790
                float3 _S259 = refl_0;

#line 790
                refl_0 = hitP_3 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 790
                _S252 = _S259;

#line 790
                _S253 = _S258;

#line 781
            }

#line 781
            _S209 = refl_0;

#line 781
            _S210 = _S252;

#line 781
            _S211 = _S253;

#line 807
            bounce_0 = bounce_0 + 1U;

#line 681
            continue;
        }

#line 810
        if(hitMetal_3 > 0.69999998807907104f)
        {

#line 810
            _S248 = hitRough_1 < 0.34999999403953552f;

#line 810
        }
        else
        {

#line 810
            _S248 = false;

#line 810
        }

#line 810
        bool _S260;

#line 810
        if(_S248)
        {

#line 810
            _S260 = bounce_0 < 7U;

#line 810
        }
        else
        {

#line 810
            _S260 = false;

#line 810
        }

#line 810
        if(_S260)
        {
            float3 woHit_1 = - _S210;
            float _S261 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 814
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S261, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 814
            }
            else
            {

#line 814
                hHit_0 = nFace_0;

#line 814
            }
            if((dot(woHit_1, hHit_0)) <= 0.0f)
            {

#line 815
                hHit_1 = nFace_0;

#line 815
            }
            else
            {

#line 815
                hHit_1 = hHit_0;

#line 815
            }
            float3 refl_2 = normalize(reflect(_S210, hHit_1));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 817
                refl_0 = normalize(reflect(_S210, ngFace_0));

#line 817
            }
            else
            {

#line 817
                refl_0 = refl_2;

#line 817
            }

            float3 _S262 = _S211 * schlick_0(hitAlb_2, max(dot(woHit_1, hHit_1), 9.9999997473787516e-05f));

#line 819
            _S209 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 819
            _S210 = refl_0;

#line 819
            _S211 = _S262;


            bounce_0 = bounce_0 + 1U;

#line 681
            continue;
        }

#line 825
        if(bounce_0 > 0U)
        {

#line 825
            incEm_0 = true;

#line 825
        }
        else
        {

#line 825
            incEm_0 = includeEm0_0;

#line 825
        }

#line 825
        float3 _S263 = shadeSpecOpaqueHit_0(instIdx_3, hitP_3, ngFace_0, nFace_0, hitAlb_2, hitEm_3, hitMetal_3, incEm_0, camOrg_5, baseCell_4, useCache_1, bSeed_0, kernelContext_20);
        return _S211 * _S263;
    }
    return float3(0.0f) ;
}


#line 119
float G1_0(float cosT_0, float alpha_2)
{
    float a2_0 = alpha_2 * alpha_2;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_0 + (1.0f - a2_0) * (cosT_0 * cosT_0)));
}


#line 164
float3 spectralWeight_0(float u_3)
{
    float lam_1 = 660.0f - 220.0f * u_3;
    float dr_0 = (lam_1 - 615.0f) / 42.0f;
    float dv_0 = (lam_1 - 445.0f) / 16.0f;
    float dg_0 = (lam_1 - 540.0f) / 42.0f;
    float db_0 = (lam_1 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}


#line 833
[[kernel]] void rc_gather(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(3)]], texture2d<float, access::sample> curGuide_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(4)]], float device* albedoDepth_1 [[buffer(12)]], float device* materials_1 [[buffer(5)]], uint device* lights_1 [[buffer(6)]], uint device* rcParams_1 [[buffer(14)]], texture2d<uint, access::sample> rcTileAdaptive_1 [[texture(0)]], uint device* rcProbeHeaders_1 [[buffer(15)]], float device* rcProbeSh_1 [[buffer(16)]], texture2d<float, access::sample> rcProbeFiltered_1 [[texture(1)]], uint device* hashKeys_1 [[buffer(17)]], uint device* hashAccum_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], texture2d<float, access::read_write> rcStylizeGuideOut_1 [[texture(6)]], float device* envPixels_1 [[buffer(9)]], float device* vnormals_1 [[buffer(11)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], float device* hashRadiance_1 [[buffer(19)]], float device* beautyOut_1 [[buffer(20)]], float device* lightingOut_1 [[buffer(21)]])
{

#line 833
    thread KernelContext_0 kernelContext_21;

#line 833
    (&kernelContext_21)->params_0 = params_1;

#line 833
    (&kernelContext_21)->curIds_0 = curIds_1;

#line 833
    (&kernelContext_21)->curGuide_0 = curGuide_1;

#line 833
    (&kernelContext_21)->texSpecOut_0 = texSpecOut_1;

#line 833
    (&kernelContext_21)->texIndirectOut_0 = texIndirectOut_1;

#line 833
    (&kernelContext_21)->albedoDepth_0 = albedoDepth_1;

#line 833
    (&kernelContext_21)->materials_0 = materials_1;

#line 833
    (&kernelContext_21)->lights_0 = lights_1;

#line 833
    (&kernelContext_21)->rcParams_0 = rcParams_1;

#line 833
    (&kernelContext_21)->rcTileAdaptive_0 = rcTileAdaptive_1;

#line 833
    (&kernelContext_21)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 833
    (&kernelContext_21)->rcProbeSh_0 = rcProbeSh_1;

#line 833
    (&kernelContext_21)->rcProbeFiltered_0 = rcProbeFiltered_1;

#line 833
    (&kernelContext_21)->hashKeys_0 = hashKeys_1;

#line 833
    (&kernelContext_21)->hashAccum_0 = hashAccum_1;

#line 833
    (&kernelContext_21)->scene_0 = scene_1;

#line 833
    (&kernelContext_21)->instances_0 = instances_1;

#line 833
    (&kernelContext_21)->indices_0 = indices_1;

#line 833
    (&kernelContext_21)->positions_0 = positions_1;

#line 833
    (&kernelContext_21)->uvs_0 = uvs_1;

#line 833
    (&kernelContext_21)->texHeap_0 = texHeap_1;

#line 833
    (&kernelContext_21)->rcStylizeGuideOut_0 = rcStylizeGuideOut_1;

#line 833
    (&kernelContext_21)->envPixels_0 = envPixels_1;

#line 833
    (&kernelContext_21)->vnormals_0 = vnormals_1;

#line 833
    (&kernelContext_21)->emitCdf_0 = emitCdf_1;

#line 833
    (&kernelContext_21)->emitters_0 = emitters_1;

#line 833
    (&kernelContext_21)->hashRadiance_0 = hashRadiance_1;

#line 833
    (&kernelContext_21)->beautyOut_0 = beautyOut_1;

#line 833
    (&kernelContext_21)->lightingOut_0 = lightingOut_1;

    uint w_3 = params_1[0U];
    uint h_3 = params_1[1U];
    uint _S264 = tid_0.x;

#line 837
    bool eligibleProbeSpec_0;

#line 837
    if(_S264 >= w_3)
    {

#line 837
        eligibleProbeSpec_0 = true;

#line 837
    }
    else
    {

#line 837
        eligibleProbeSpec_0 = (tid_0.y) >= h_3;

#line 837
    }

#line 837
    if(eligibleProbeSpec_0)
    {

#line 838
        return;
    }
    uint _S265 = tid_0.y;

#line 840
    uint pixel_1 = _S265 * w_3 + _S264;
    uint2 _S266 = tid_0.xy;

#line 841
    int3 _S267 = int3(uint3(_S266, 0U));

#line 841
    uint2 _S268 = (((&kernelContext_21)->curIds_0).read(vec<uint,2>(((_S267)).xy), uint(((_S267)).z)).xy);
    float4 _S269 = (((&kernelContext_21)->curGuide_0).read(vec<uint,2>(((_S267)).xy), uint(((_S267)).z)));
    int2 _S270 = int2(_S266);

#line 843
    float4 _S271 = (((&kernelContext_21)->texSpecOut_0).read(vec<uint,2>(((_S270)).xy)));
    float4 _S272 = (((&kernelContext_21)->texIndirectOut_0).read(vec<uint,2>(((_S270)).xy)));
    float giW_0 = _S272.w;
    uint _S273 = 4U * pixel_1;

#line 846
    float depth_1 = (&kernelContext_21)->albedoDepth_0[_S273 + 3U];
    uint _S274 = _S268.x;

#line 847
    if(_S274 == 0U)
    {

#line 847
        eligibleProbeSpec_0 = true;

#line 847
    }
    else
    {

#line 847
        eligibleProbeSpec_0 = depth_1 <= 0.0f;

#line 847
    }

#line 847
    if(eligibleProbeSpec_0)
    {

#line 848
        return;
    }
    float3 n_13 = normalize(_S269.xyz);
    float3 albedo_1 = float3((&kernelContext_21)->albedoDepth_0[_S273], (&kernelContext_21)->albedoDepth_0[_S273 + 1U], (&kernelContext_21)->albedoDepth_0[_S273 + 2U]);
    uint mi_2 = (_S268.y - 1U) * 44U;
    float _S275 = (&kernelContext_21)->materials_0[mi_2 + 6U];
    float _S276 = (&kernelContext_21)->materials_0[mi_2 + 7U];
    float _S277 = _S271.w;

#line 855
    float rough_1;

#line 855
    float metallic_0;

#line 855
    if(_S277 >= 0.0f)
    {
        uint packedRM_0 = uint(round(_S277));

        float _S278 = float((packedRM_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 859
        rough_1 = float(packedRM_0 & 63U) * 0.01587301678955555f;

#line 859
        metallic_0 = _S278;

#line 855
    }
    else
    {

#line 855
        rough_1 = _S276;

#line 855
        metallic_0 = _S275;

#line 855
    }

#line 861
    float transmission_0 = (&kernelContext_21)->materials_0[mi_2 + 8U];
    float _S279 = max((&kernelContext_21)->materials_0[mi_2 + 9U], 1.0010000467300415f);
    float dispersion_1 = (&kernelContext_21)->materials_0[mi_2 + 21U];
    float coat_0 = (&kernelContext_21)->materials_0[mi_2 + 15U];
    float coatRough_0 = (&kernelContext_21)->materials_0[mi_2 + 16U];
    float sss_0 = (&kernelContext_21)->materials_0[mi_2 + 24U];
    float volDensity_0 = (&kernelContext_21)->materials_0[mi_2 + 31U];

#line 867
    float _S280 = pf_0(2U, &kernelContext_21);

#line 867
    float _S281 = pf_0(59U, &kernelContext_21);



    float aspect_2 = float(w_3) / float(h_3) * max(_S281, 9.9999997473787516e-05f);

#line 871
    float2 _S282 = float2(0.5f) ;



    float2 _S283 = float2(_S266) + _S282;

#line 873
    thread float3 rayOrg_0;
    thread float3 camDir_1;

#line 874
    float3 _S284 = pixelRay_0(_S283, w_3, h_3, _S280, aspect_2, ((&kernelContext_21)->params_0[58U] & 1U) != 0U, &rayOrg_0, &camDir_1, &kernelContext_21);


    float3 p_5 = rayOrg_0 + _S284 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S284;
    float _S285 = max(dot(wo_1, n_13), 9.9999997473787516e-05f);

    uint frameIdx_1 = (&kernelContext_21)->params_0[4U];
    uint giFlags_0 = (&kernelContext_21)->params_0[52U];
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool useCache_2 = (giFlags_0 & 4U) != 0U;
    bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 885
    float _S286 = pf_0(53U, &kernelContext_21);
    float _S287 = max(_S286, 0.05000000074505806f);

#line 886
    float _S288 = pf_0(54U, &kernelContext_21);

#line 886
    float _S289 = pf_0(56U, &kernelContext_21);

    float _S290 = max(_S289, 0.05000000074505806f);

#line 888
    float _S291 = pf_0(57U, &kernelContext_21);
    float _S292 = max(_S291, 0.0f);
    bool multiscatter_0 = (&kernelContext_21)->params_0[10U] != 0U;

#line 890
    float _S293 = pf_0(24U, &kernelContext_21);

#line 890
    float _S294 = pf_0(28U, &kernelContext_21);

#line 890
    float _S295 = pf_0(32U, &kernelContext_21);
    float3 camOrg_6 = float3(_S293, _S294, _S295);

    float _S296 = max(rough_1 * rough_1, 0.0010000000474974513f);
    float _S297 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S285, _S279);
    if(multiscatter_0)
    {

#line 896
        eligibleProbeSpec_0 = transmission_0 < 1.0f;

#line 896
    }
    else
    {

#line 896
        eligibleProbeSpec_0 = false;

#line 896
    }

#line 896
    float fSelEval_0;
    if(eligibleProbeSpec_0)
    {

#line 897
        float _S298 = ggxAlbedo_0(_S285, _S296, &kernelContext_21);

#line 897
        fSelEval_0 = fSel_0 * _S298;

#line 897
    }
    else
    {

#line 897
        fSelEval_0 = fSel_0;

#line 897
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S285, 1.5f);
    if(multiscatter_0)
    {

#line 900
        eligibleProbeSpec_0 = coat_0 > 0.0f;

#line 900
    }
    else
    {

#line 900
        eligibleProbeSpec_0 = false;

#line 900
    }

#line 900
    float coatAtten_0;
    if(eligibleProbeSpec_0)
    {

#line 901
        float _S299 = ggxAlbedo_0(_S285, _S297, &kernelContext_21);

#line 901
        coatAtten_0 = coatP_0 * _S299;

#line 901
    }
    else
    {

#line 901
        coatAtten_0 = coatP_0;

#line 901
    }

    bool probeRoughSpecOn_0 = ((&kernelContext_21)->rcParams_0[8U] & 8U) != 0U;
    bool _S300 = coat_0 > 0.34999999403953552f;

#line 904
    float effRoughGlobal_0;

#line 904
    if(_S300)
    {

#line 904
        effRoughGlobal_0 = min(rough_1, coatRough_0);

#line 904
    }
    else
    {

#line 904
        effRoughGlobal_0 = rough_1;

#line 904
    }

#line 909
    if(useSpec_0)
    {

#line 909
        eligibleProbeSpec_0 = probeRoughSpecOn_0;

#line 909
    }
    else
    {

#line 909
        eligibleProbeSpec_0 = false;

#line 909
    }

#line 909
    if(eligibleProbeSpec_0)
    {

#line 909
        eligibleProbeSpec_0 = transmission_0 < 0.0099999997764825821f;

#line 909
    }
    else
    {

#line 909
        eligibleProbeSpec_0 = false;

#line 909
    }

#line 909
    if(eligibleProbeSpec_0)
    {

#line 909
        eligibleProbeSpec_0 = coat_0 <= 0.10000000149011612f;

#line 909
    }
    else
    {

#line 909
        eligibleProbeSpec_0 = false;

#line 909
    }

#line 909
    if(eligibleProbeSpec_0)
    {

#line 909
        eligibleProbeSpec_0 = effRoughGlobal_0 >= 0.23999999463558197f;

#line 909
    }
    else
    {

#line 909
        eligibleProbeSpec_0 = false;

#line 909
    }

#line 909
    if(eligibleProbeSpec_0)
    {

#line 909
        eligibleProbeSpec_0 = effRoughGlobal_0 < 0.81999999284744263f;

#line 909
    }
    else
    {

#line 909
        eligibleProbeSpec_0 = false;

#line 909
    }

#line 909
    float probeSpecBlend_0;
    if(eligibleProbeSpec_0)
    {

#line 910
        probeSpecBlend_0 = smoothstep(0.23999999463558197f, 0.36000001430511475f, effRoughGlobal_0);

#line 910
    }
    else
    {

#line 910
        probeSpecBlend_0 = 0.0f;

#line 910
    }
    if(useSpec_0)
    {

#line 911
        eligibleProbeSpec_0 = probeSpecBlend_0 < 0.99900001287460327f;

#line 911
    }
    else
    {

#line 911
        eligibleProbeSpec_0 = false;

#line 911
    }

#line 911
    bool willTraceSpec_0;

#line 911
    if(eligibleProbeSpec_0)
    {

#line 911
        if(rough_1 < 0.44999998807907104f)
        {

#line 911
            eligibleProbeSpec_0 = true;

#line 911
        }
        else
        {

#line 911
            eligibleProbeSpec_0 = metallic_0 > 0.25f;

#line 911
        }

#line 911
        if(eligibleProbeSpec_0)
        {

#line 911
            eligibleProbeSpec_0 = true;

#line 911
        }
        else
        {

#line 911
            eligibleProbeSpec_0 = coat_0 > 0.10000000149011612f;

#line 911
        }

#line 911
        if(eligibleProbeSpec_0)
        {

#line 911
            eligibleProbeSpec_0 = true;

#line 911
        }
        else
        {

#line 911
            eligibleProbeSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 911
        }

#line 911
        willTraceSpec_0 = eligibleProbeSpec_0;

#line 911
    }
    else
    {

#line 911
        willTraceSpec_0 = false;

#line 911
    }

#line 911
    bool willAnySpec_0;
    if(willTraceSpec_0)
    {

#line 912
        willAnySpec_0 = true;

#line 912
    }
    else
    {

#line 912
        willAnySpec_0 = probeSpecBlend_0 > 0.0010000000474974513f;

#line 912
    }
    float _S301 = 1.0f - metallic_0;

#line 913
    float _S302 = 1.0f - coatAtten_0;

#line 913
    float kD_0 = _S301 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S302;
    float3 diffBrdfWeight_0 = float3(kD_0)  * albedo_1;
    if(!willAnySpec_0)
    {

#line 915
        eligibleProbeSpec_0 = transmission_0 < 0.0099999997764825821f;

#line 915
    }
    else
    {

#line 915
        eligibleProbeSpec_0 = false;

#line 915
    }

#line 915
    float3 diffBrdfWeight_1;

#line 915
    if(eligibleProbeSpec_0)
    {

#line 915
        diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S301 * fSelEval_0 * _S302)) ;

#line 915
    }
    else
    {

#line 915
        diffBrdfWeight_1 = diffBrdfWeight_0;

#line 915
    }



    float3 _S303 = float3(0.0f) ;

#line 924
    float3 _S304 = float3(0.0010000000474974513f) ;

#line 924
    bool _S305 = any(diffBrdfWeight_1 > _S304);

#line 924
    if(_S305)
    {

#line 924
        eligibleProbeSpec_0 = true;

#line 924
    }
    else
    {

#line 924
        eligibleProbeSpec_0 = probeSpecBlend_0 > 0.0010000000474974513f;

#line 924
    }

#line 924
    if(eligibleProbeSpec_0)
    {

#line 924
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 924
    }
    else
    {

#line 924
        eligibleProbeSpec_0 = false;

#line 924
    }

#line 924
    bool needProbes_0;

#line 924
    if(eligibleProbeSpec_0)
    {

#line 924
        needProbes_0 = volDensity_0 <= 0.0f;

#line 924
    }
    else
    {

#line 924
        needProbes_0 = false;

#line 924
    }

#line 924
    float microAo_0;

#line 924
    float eO_0;

#line 924
    float probeAo_0;

#line 924
    float gBase_0;

#line 924
    float gCoat_0;

#line 924
    float3 indirectDiffuse_0;

#line 924
    float3 hT_0;

#line 924
    float3 dispSum_0;

#line 924
    float3 indirectDiffuse_1;

#line 924
    float3 addedSpec_0;

#line 924
    float3 probeRoughSpecRad_0;

#line 924
    float3 probeDomDir_0;

#line 924
    float3 wiTrans_0;

#line 924
    uint band_0;
    if(needProbes_0)
    {
        uint gridW_0 = (&kernelContext_21)->rcParams_0[2U];
        uint gridH_0 = (&kernelContext_21)->rcParams_0[3U];
        uint tileSize_0 = (&kernelContext_21)->rcParams_0[4U];
        uint atlasCols_3 = (&kernelContext_21)->rcParams_0[5U];
        uint maxProbes_0 = (&kernelContext_21)->rcParams_0[6U];
        bool staticFrame_0 = ((&kernelContext_21)->rcParams_0[8U] & 64U) != 0U;
        float3 reflDir_1 = normalize(reflect(- wo_1, n_13));
        float _S306 = dot(reflDir_1, n_13);

#line 934
        if(_S306 < 0.019999999552965164f)
        {

#line 934
            indirectDiffuse_0 = normalize(reflDir_1 + n_13 * float3((0.019999999552965164f - _S306)) );

#line 934
        }
        else
        {

#line 934
            indirectDiffuse_0 = reflDir_1;

#line 934
        }

#line 934
        float2 jit_0;



        if(staticFrame_0)
        {

#line 938
            jit_0 = float2(0.0f) ;

#line 938
        }
        else
        {

#line 938
            jit_0 = (rcBlueNoise2_0(_S266, frameIdx_1, 1U) - _S282) * _S282;

#line 938
        }
        float2 probeCoord_0 = _S283 / float2(float(tileSize_0))  - _S282 + jit_0;
        int2 _S307 = int2(floor(probeCoord_0));
        float2 _S308 = saturate(probeCoord_0 - float2(_S307));

#line 950
        float _S309 = max(0.029999999329447746f * depth_1, 0.02500000037252903f);


        uint2 _S310 = _S266 / uint2(max(tileSize_0 / 2U, 1U)) ;

#line 953
        uint2 _S311 = uint2(gridW_0 * 2U - 1U, gridH_0 * 2U - 1U);
        int3 _S312 = int3(uint3(min(_S310, _S311), 0U));

#line 954
        uint _S313 = (((&kernelContext_21)->rcTileAdaptive_0).read(vec<uint,2>(((_S312)).xy), uint(((_S312)).z)).x);
        if(_S313 != 4294967295U)
        {

#line 955
            eligibleProbeSpec_0 = _S313 < maxProbes_0;

#line 955
        }
        else
        {

#line 955
            eligibleProbeSpec_0 = false;

#line 955
        }

#line 955
        if(eligibleProbeSpec_0)
        {
            RcProbeHeader_0 ah_0 = rcLoadProbeHeader_0((&kernelContext_21)->rcProbeHeaders_0, _S313);
            if(((ah_0.flags_0) & 2U) != 0U)
            {


                float wP_0 = exp(- abs(dot(n_13, ah_0.worldPos_0 - p_5)) / max(_S309, 0.0010000000474974513f)) * pow(saturate(dot(n_13, ah_0.normal_0)), 4.0f) * 2.0f;
                if(wP_0 > 0.0099999997764825821f)
                {

#line 963
                    float3 _S314 = float3(wP_0) ;

                    float3 _S315 = rcEvalSh9Irradiance_0((&kernelContext_21)->rcProbeSh_0, _S313, n_13) * _S314;
                    if(probeSpecBlend_0 > 0.0010000000474974513f)
                    {

#line 966
                        float3 _S316 = sampleProbeGgxCone_0(_S313, atlasCols_3, indirectDiffuse_0, n_13, effRoughGlobal_0, &kernelContext_21);

#line 966
                        hT_0 = _S316 * _S314;

#line 966
                    }
                    else
                    {

#line 966
                        hT_0 = _S303;

#line 966
                    }

                    float3 _S317 = rcLoadBentNormal_0((&kernelContext_21)->rcProbeSh_0, _S313) * _S314;
                    float3 _S318 = rcEvalSh9DominantDir_0((&kernelContext_21)->rcProbeSh_0, _S313) * _S314;

#line 944
                    float3 _S319 = hT_0;

#line 944
                    hT_0 = _S315;

#line 944
                    dispSum_0 = _S319;

#line 944
                    indirectDiffuse_1 = _S317;

#line 944
                    addedSpec_0 = _S318;

#line 944
                    microAo_0 = wP_0;

#line 963
                }
                else
                {

#line 963
                    hT_0 = _S303;

#line 963
                    dispSum_0 = _S303;

#line 963
                    indirectDiffuse_1 = _S303;

#line 963
                    addedSpec_0 = _S303;

#line 963
                    microAo_0 = 0.0f;

#line 963
                }

#line 947
                float _S320 = microAo_0;

#line 947
                microAo_0 = wP_0;

#line 947
                band_0 = _S313;

#line 947
                eO_0 = _S320;

#line 958
            }
            else
            {

#line 958
                microAo_0 = -1.0f;

#line 958
                band_0 = 4294967295U;

#line 958
                hT_0 = _S303;

#line 958
                dispSum_0 = _S303;

#line 958
                indirectDiffuse_1 = _S303;

#line 958
                addedSpec_0 = _S303;

#line 958
                eO_0 = 0.0f;

#line 958
            }

#line 955
        }
        else
        {

#line 955
            microAo_0 = -1.0f;

#line 955
            band_0 = 4294967295U;

#line 955
            hT_0 = _S303;

#line 955
            dispSum_0 = _S303;

#line 955
            indirectDiffuse_1 = _S303;

#line 955
            addedSpec_0 = _S303;

#line 955
            eO_0 = 0.0f;

#line 955
        }

#line 955
        uint c_4 = 0U;

#line 979
        for(;;)
        {

#line 979
            if(c_4 < 4U)
            {
            }
            else
            {

#line 979
                break;
            }
            uint _S321 = c_4 & 1U;

#line 981
            uint _S322 = c_4 >> 1U;

#line 981
            int2 tc_0 = clamp(_S307 + int2(int(_S321), int(_S322)), int2(int(0), int(0)), int2(int(gridW_0) - int(1), int(gridH_0) - int(1)));
            if(_S321 != 0U)
            {

#line 982
                fSelEval_0 = _S308.x;

#line 982
            }
            else
            {

#line 982
                fSelEval_0 = 1.0f - _S308.x;

#line 982
            }

#line 982
            if(_S322 != 0U)
            {

#line 982
                coatAtten_0 = _S308.y;

#line 982
            }
            else
            {

#line 982
                coatAtten_0 = 1.0f - _S308.y;

#line 982
            }

#line 982
            float bw_0 = fSelEval_0 * coatAtten_0;
            uint _S323 = uint(tc_0.y);

#line 983
            uint _S324 = uint(tc_0.x);

#line 983
            uint _S325 = _S323 * gridW_0 + _S324;


            uint2 _S326 = uint2(tc_0) * uint2(2U) ;

#line 986
            uint _S327;

#line 986
            if(_S264 >= (_S324 * tileSize_0 + tileSize_0 / 2U))
            {

#line 986
                _S327 = 1U;

#line 986
            }
            else
            {

#line 986
                _S327 = 0U;

#line 986
            }

#line 986
            uint _S328;
            if(_S265 >= (_S323 * tileSize_0 + tileSize_0 / 2U))
            {

#line 987
                _S328 = 1U;

#line 987
            }
            else
            {

#line 987
                _S328 = 0U;

#line 987
            }

            int3 _S329 = int3(uint3(min(_S326 + uint2(_S327, _S328), _S311), 0U));

#line 989
            uint _S330 = (((&kernelContext_21)->rcTileAdaptive_0).read(vec<uint,2>(((_S329)).xy), uint(((_S329)).z)).x);
            if(_S330 != 4294967295U)
            {

#line 990
                eligibleProbeSpec_0 = _S330 < maxProbes_0;

#line 990
            }
            else
            {

#line 990
                eligibleProbeSpec_0 = false;

#line 990
            }

#line 990
            uint pIdx_0;

#line 990
            if(eligibleProbeSpec_0)
            {

#line 990
                pIdx_0 = _S330;

#line 990
            }
            else
            {

#line 990
                pIdx_0 = _S325;

#line 990
            }


            RcProbeHeader_0 ph_0 = rcLoadProbeHeader_0((&kernelContext_21)->rcProbeHeaders_0, pIdx_0);
            if(((ph_0.flags_0) & 1U) == 0U)
            {

#line 995
                c_4 = c_4 + 1U;

#line 979
                continue;
            }

#line 997
            float pDist_0 = abs(dot(n_13, ph_0.worldPos_0 - p_5));
            float nDot_0 = saturate(dot(n_13, ph_0.normal_0));
            if((ph_0.instId_0) == _S274)
            {

#line 999
                probeAo_0 = 1.25f;

#line 999
            }
            else
            {

#line 999
                probeAo_0 = 1.0f;

#line 999
            }
            float wGeom_0 = exp(- pDist_0 / max(_S309, 0.0010000000474974513f)) * pow(nDot_0, 4.0f) * probeAo_0;
            float w_4 = bw_0 * wGeom_0;

#line 1001
            uint bestProbe_0;
            if(wGeom_0 > microAo_0)
            {

#line 1002
                gBase_0 = wGeom_0;

#line 1002
                bestProbe_0 = pIdx_0;

#line 1002
            }
            else
            {

#line 1002
                gBase_0 = microAo_0;

#line 1002
                bestProbe_0 = band_0;

#line 1002
            }

#line 1002
            float3 domDirSum_0;

#line 1007
            if(w_4 > 9.9999997473787516e-05f)
            {

#line 1007
                float3 _S331 = float3(w_4) ;

                float3 irrSum_0 = hT_0 + rcEvalSh9Irradiance_0((&kernelContext_21)->rcProbeSh_0, pIdx_0, n_13) * _S331;
                if(probeSpecBlend_0 > 0.0010000000474974513f)
                {

#line 1010
                    float3 _S332 = sampleProbeGgxCone_0(pIdx_0, atlasCols_3, indirectDiffuse_0, n_13, effRoughGlobal_0, &kernelContext_21);

#line 1010
                    probeRoughSpecRad_0 = dispSum_0 + _S332 * _S331;

#line 1010
                }
                else
                {

#line 1010
                    probeRoughSpecRad_0 = dispSum_0;

#line 1010
                }

                float3 bentSum_0 = indirectDiffuse_1 + rcLoadBentNormal_0((&kernelContext_21)->rcProbeSh_0, pIdx_0) * _S331;
                float3 domDirSum_1 = addedSpec_0 + rcEvalSh9DominantDir_0((&kernelContext_21)->rcProbeSh_0, pIdx_0) * _S331;
                float wSum_2 = eO_0 + w_4;

#line 944
                float3 _S333 = probeRoughSpecRad_0;

#line 944
                probeRoughSpecRad_0 = irrSum_0;

#line 944
                probeDomDir_0 = _S333;

#line 944
                wiTrans_0 = bentSum_0;

#line 944
                domDirSum_0 = domDirSum_1;

#line 944
                gCoat_0 = wSum_2;

#line 1007
            }
            else
            {

#line 1007
                probeRoughSpecRad_0 = hT_0;

#line 1007
                probeDomDir_0 = dispSum_0;

#line 1007
                wiTrans_0 = indirectDiffuse_1;

#line 1007
                domDirSum_0 = addedSpec_0;

#line 1007
                gCoat_0 = eO_0;

#line 1007
            }

#line 1007
            microAo_0 = gBase_0;

#line 1007
            band_0 = bestProbe_0;

#line 1007
            hT_0 = probeRoughSpecRad_0;

#line 1007
            dispSum_0 = probeDomDir_0;

#line 1007
            indirectDiffuse_1 = wiTrans_0;

#line 1007
            addedSpec_0 = domDirSum_0;

#line 1007
            eO_0 = gCoat_0;

#line 979
            c_4 = c_4 + 1U;

#line 979
        }

#line 1019
        if(eO_0 > 9.9999997473787516e-05f)
        {
            float3 _S334 = hT_0 / float3(eO_0) ;
            if(probeSpecBlend_0 > 0.0010000000474974513f)
            {

#line 1022
                probeRoughSpecRad_0 = dispSum_0 / float3(eO_0) ;

#line 1022
            }
            else
            {

#line 1022
                probeRoughSpecRad_0 = _S303;

#line 1022
            }

            float _S335 = saturate(length(indirectDiffuse_1 / float3(eO_0) ) * 1.1499999761581421f);
            float dLen2_0 = dot(addedSpec_0, addedSpec_0);
            if(dLen2_0 > 9.99999993922529029e-09f)
            {

#line 1026
                indirectDiffuse_0 = addedSpec_0 * float3(rsqrt(dLen2_0)) ;

#line 1026
            }
            else
            {

#line 1026
                indirectDiffuse_0 = _S303;

#line 1026
            }

#line 920
            float3 _S336 = probeRoughSpecRad_0;

#line 920
            probeRoughSpecRad_0 = _S334;

#line 920
            probeAo_0 = _S335;

#line 920
            probeDomDir_0 = indirectDiffuse_0;

#line 920
            wiTrans_0 = _S336;

#line 1019
        }
        else
        {

#line 1028
            if(band_0 != 4294967295U)
            {
                float3 _S337 = rcEvalSh9Irradiance_0((&kernelContext_21)->rcProbeSh_0, band_0, n_13);
                if(probeSpecBlend_0 > 0.0010000000474974513f)
                {

#line 1031
                    float3 _S338 = sampleProbeGgxCone_0(band_0, atlasCols_3, indirectDiffuse_0, n_13, effRoughGlobal_0, &kernelContext_21);

#line 1031
                    probeRoughSpecRad_0 = _S338;

#line 1031
                }
                else
                {

#line 1031
                    probeRoughSpecRad_0 = _S303;

#line 1031
                }

                float _S339 = saturate(length(rcLoadBentNormal_0((&kernelContext_21)->rcProbeSh_0, band_0)) * 1.1499999761581421f);
                float3 _S340 = rcEvalSh9DominantDir_0((&kernelContext_21)->rcProbeSh_0, band_0);

#line 920
                float3 _S341 = probeRoughSpecRad_0;

#line 920
                probeRoughSpecRad_0 = _S337;

#line 920
                probeAo_0 = _S339;

#line 920
                probeDomDir_0 = _S340;

#line 920
                wiTrans_0 = _S341;

#line 1028
            }
            else
            {

#line 1028
                probeRoughSpecRad_0 = _S303;

#line 1028
                probeAo_0 = 1.0f;

#line 1028
                probeDomDir_0 = _S303;

#line 1028
                wiTrans_0 = _S303;

#line 1028
            }

#line 1019
        }

#line 1037
        float3 clampedIrr_0 = clampFirefly_0(probeRoughSpecRad_0, _S288);
        float3 _S342 = diffBrdfWeight_1 * clampedIrr_0;



        if(useCache_2)
        {

#line 1042
            eligibleProbeSpec_0 = _S305;

#line 1042
        }
        else
        {

#line 1042
            eligibleProbeSpec_0 = false;

#line 1042
        }

#line 1042
        if(eligibleProbeSpec_0)
        {

#line 1042
            eligibleProbeSpec_0 = ((_S264 ^ _S265) & 1U) == (frameIdx_1 & 1U);

#line 1042
        }
        else
        {

#line 1042
            eligibleProbeSpec_0 = false;

#line 1042
        }

#line 1042
        if(eligibleProbeSpec_0)
        {

#line 1042
            hashDeposit_0(p_5, n_13, camOrg_6, _S287, clampedIrr_0, &kernelContext_21);

#line 1042
        }

#line 1042
        probeRoughSpecRad_0 = wiTrans_0;

#line 1042
        indirectDiffuse_0 = _S342;

#line 925
    }
    else
    {

#line 925
        probeAo_0 = 1.0f;

#line 925
        probeDomDir_0 = _S303;

#line 925
        probeRoughSpecRad_0 = _S303;

#line 925
        indirectDiffuse_0 = _S303;

#line 925
    }

#line 1049
    if(sss_0 > 0.0010000000474974513f)
    {

#line 1049
        eligibleProbeSpec_0 = kD_0 > 0.0010000000474974513f;

#line 1049
    }
    else
    {

#line 1049
        eligibleProbeSpec_0 = false;

#line 1049
    }

#line 1049
    if(eligibleProbeSpec_0)
    {

#line 1049
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 1049
    }
    else
    {

#line 1049
        eligibleProbeSpec_0 = false;

#line 1049
    }

#line 1049
    if(eligibleProbeSpec_0)
    {

#line 1049
        eligibleProbeSpec_0 = volDensity_0 <= 0.0f;

#line 1049
    }
    else
    {

#line 1049
        eligibleProbeSpec_0 = false;

#line 1049
    }

#line 1049
    if(eligibleProbeSpec_0)
    {

        float3 aSss_0 = clamp(albedo_1, _S304, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_21)->materials_0[mi_2 + 25U], (&kernelContext_21)->materials_0[mi_2 + 26U], (&kernelContext_21)->materials_0[mi_2 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S343 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S343 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S274 - 1U;

#line 1058
            uint _S344 = recvMask_0(targetInst_0, &kernelContext_21);

            uint _S345 = (&kernelContext_21)->params_0[5U];

#line 1060
            band_0 = 0U;
            for(;;)
            {

#line 1061
                if(band_0 < _S345)
                {
                }
                else
                {

#line 1061
                    break;
                }
                uint o_7 = band_0 * 20U;
                uint kind_1 = (&kernelContext_21)->lights_0[o_7];
                if(kind_1 == 3U)
                {

#line 1065
                    eligibleProbeSpec_0 = true;

#line 1065
                }
                else
                {

#line 1065
                    eligibleProbeSpec_0 = ((&kernelContext_21)->lights_0[o_7 + 14U] & _S344) == 0U;

#line 1065
                }

#line 1065
                if(eligibleProbeSpec_0)
                {

#line 1065
                    indirectDiffuse_1 = indirectDiffuse_0;
                    band_0 = band_0 + 1U;

#line 1066
                    indirectDiffuse_0 = indirectDiffuse_1;

#line 1061
                    continue;
                }

#line 1067
                float3 col_2 = float3((as_type<float>(((&kernelContext_21)->lights_0[o_7 + 1U]))), (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 2U]))), (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 3U])))) * float3((as_type<float>(((&kernelContext_21)->lights_0[o_7 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_21)->lights_0[o_7 + 5U]))), (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 6U]))), (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 7U]))));



                if(kind_1 == 1U)
                {

#line 1072
                    hT_0 = - normalize(vec_1);

#line 1072
                    microAo_0 = 1.00000001504746622e+30f;

#line 1072
                    dispSum_0 = col_2;

#line 1072
                }
                else
                {

#line 1080
                    float3 toL_2 = vec_1 - p_5;
                    float d2_1 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_1);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_2 / float3(max(d2_1, 9.9999997473787516e-05f)) ;
                    uint _S346 = o_7 + 15U;

#line 1085
                    if((&kernelContext_21)->lights_0[_S346] != 0U)
                    {

#line 1085
                        float _S347 = iesFactor_0((&kernelContext_21)->lights_0[_S346] - 1U, - wi_3, &kernelContext_21);

#line 1085
                        hT_0 = liRad_2 * float3(_S347) ;

#line 1085
                    }
                    else
                    {

#line 1085
                        hT_0 = liRad_2;

#line 1085
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_21)->lights_0[o_7 + 8U]))), (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 9U]))), (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 11U]))) + (as_type<float>(((&kernelContext_21)->lights_0[o_7 + 12U]))));

#line 1090
                        dispSum_0 = hT_0 * float3((att_1 * att_1)) ;

#line 1087
                    }
                    else
                    {

#line 1087
                        dispSum_0 = hT_0;

#line 1087
                    }

#line 1087
                    hT_0 = wi_3;

#line 1087
                    microAo_0 = dist_3;

#line 1072
                }

#line 1094
                if((dot(n_13, hT_0)) < 0.05000000074505806f)
                {
                    thread RayDesc_0 sr_0;
                    (&sr_0)->Origin_0 = p_5 - n_13 * float3(0.0040000001899898052f) ;
                    (&sr_0)->Direction_0 = hT_0;
                    (&sr_0)->TMin_0 = 0.0f;
                    (&sr_0)->TMax_0 = _S343 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_21)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 1103
                        bool _S348 = ((&sq_0)->next());

#line 1103
                        if(_S348)
                        {
                        }
                        else
                        {

#line 1103
                            break;
                        }

#line 1103
                    }
                    uint _S349 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 1104
                    if(_S349 == 1U)
                    {

#line 1104
                        uint _S350 = ((&sq_0)->get_committed_instance_id());

#line 1104
                        willAnySpec_0 = _S350 == targetInst_0;

#line 1104
                    }
                    else
                    {

#line 1104
                        willAnySpec_0 = false;

#line 1104
                    }

#line 1104
                    if(willAnySpec_0)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_1 = targetInst_0 * 16U;
                            uint _S351 = (&kernelContext_21)->instances_0[ei_1 + 1U];

#line 1110
                            uint _S352 = ((&sq_0)->get_committed_primitive_id());

#line 1110
                            uint etri_0 = _S351 + 3U * _S352;
                            uint evo_0 = (&kernelContext_21)->instances_0[ei_1];

#line 1111
                            InstXform_0 _S353 = loadInstXform_0(ei_1 + 4U, &kernelContext_21);

#line 1111
                            float3 _S354 = vertexPos_0((&kernelContext_21)->indices_0[etri_0] + evo_0, &kernelContext_21);

#line 1111
                            thread InstXform_0 _S355 = _S353;

#line 1111
                            float3 _S356 = xformPoint_0(&_S355, _S354);

#line 1111
                            float3 _S357 = vertexPos_0((&kernelContext_21)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_21);

#line 1111
                            thread InstXform_0 _S358 = _S353;

#line 1111
                            float3 _S359 = xformPoint_0(&_S358, _S357);

#line 1111
                            float3 _S360 = vertexPos_0((&kernelContext_21)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_21);

#line 1111
                            thread InstXform_0 _S361 = _S353;

#line 1111
                            float3 _S362 = xformPoint_0(&_S361, _S360);

#line 1116
                            float3 nExit_0 = normalize(cross(_S359 - _S356, _S362 - _S356));
                            if((dot(hT_0, nExit_0)) > 0.0f)
                            {

#line 1117
                                float _S363 = shadowSimple_0((&sr_0)->Origin_0 + hT_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , hT_0, microAo_0 * 0.99900001287460327f, &kernelContext_21);



                                if(_S363 > 0.0f)
                                {

#line 1121
                                    indirectDiffuse_1 = indirectDiffuse_0 + diffBrdfWeight_0 / float3(3.1415927410125732f)  * float3(sss_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S304)) * float3(_S363)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, hT_0))))  * dispSum_0;

#line 1121
                                }
                                else
                                {

#line 1121
                                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1121
                                }

#line 1117
                            }
                            else
                            {

#line 1117
                                indirectDiffuse_1 = indirectDiffuse_0;

#line 1117
                            }

#line 1107
                        }
                        else
                        {

#line 1107
                            indirectDiffuse_1 = indirectDiffuse_0;

#line 1107
                        }

#line 1104
                    }
                    else
                    {

#line 1104
                        indirectDiffuse_1 = indirectDiffuse_0;

#line 1104
                    }

#line 1094
                }
                else
                {

#line 1094
                    indirectDiffuse_1 = indirectDiffuse_0;

#line 1094
                }

#line 1061
                band_0 = band_0 + 1U;

#line 1061
                indirectDiffuse_0 = indirectDiffuse_1;

#line 1061
            }

#line 1061
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1056
        }
        else
        {

#line 1056
            indirectDiffuse_1 = indirectDiffuse_0;

#line 1056
        }

#line 1049
    }
    else
    {

#line 1049
        indirectDiffuse_1 = indirectDiffuse_0;

#line 1049
    }

#line 1137
    float effAoStrength_0 = _S292 * (1.0f - 0.55000001192092896f * saturate(sss_0));
    if(useAo_0)
    {

#line 1138
        eligibleProbeSpec_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 1138
    }
    else
    {

#line 1138
        eligibleProbeSpec_0 = false;

#line 1138
    }

#line 1138
    if(eligibleProbeSpec_0)
    {

#line 1138
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 1138
    }
    else
    {

#line 1138
        eligibleProbeSpec_0 = false;

#line 1138
    }

#line 1138
    if(eligibleProbeSpec_0)
    {

#line 1138
        eligibleProbeSpec_0 = volDensity_0 <= 0.0f;

#line 1138
    }
    else
    {

#line 1138
        eligibleProbeSpec_0 = false;

#line 1138
    }

#line 1138
    if(eligibleProbeSpec_0)
    {

#line 1138
        eligibleProbeSpec_0 = transmission_0 < 0.5f;

#line 1138
    }
    else
    {

#line 1138
        eligibleProbeSpec_0 = false;

#line 1138
    }
    if(eligibleProbeSpec_0)
    {

#line 1139
        float _S364 = evalMicroGtao_0(_S266, w_3, h_3, p_5, n_13, depth_1, camOrg_6, _S280, aspect_2, _S290, effAoStrength_0, frameIdx_1, &kernelContext_21);

#line 1139
        microAo_0 = _S364;

#line 1139
    }
    else
    {

#line 1139
        microAo_0 = 1.0f;

#line 1139
    }


    if(microAo_0 < 0.99900001287460327f)
    {

#line 1142
        indirectDiffuse_1 = indirectDiffuse_1 * gtaoMultiBounce_0(microAo_0, albedo_1);

#line 1142
    }

    float _S365 = min(microAo_0, mix(1.0f, probeAo_0, 0.44999998807907104f));

#line 1144
    float3 _S366 = float3(giW_0) ;

    float3 finalInd_0 = _S272.xyz + _S366 * indirectDiffuse_1;
    (&kernelContext_21)->texIndirectOut_0.write(float4(finalInd_0, 0.0f),_S266);
    (&kernelContext_21)->rcStylizeGuideOut_0.write(float4(probeDomDir_0, probeAo_0),_S266);



    float specMaxRad_0 = _S288 * 4.0f;
    uint seed_4 = pixel_1 * 1973U + frameIdx_1 * 9277U + 26699U;

    if(willTraceSpec_0)
    {

#line 1155
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 1155
    }
    else
    {

#line 1155
        eligibleProbeSpec_0 = false;

#line 1155
    }

#line 1155
    float specAo_0;

#line 1155
    if(eligibleProbeSpec_0)
    {
        if(_S300)
        {

#line 1157
            eO_0 = min(rough_1, coatRough_0);

#line 1157
        }
        else
        {

#line 1157
            eO_0 = rough_1;

#line 1157
        }
        float _S367 = max(eO_0 * eO_0, 0.0010000000474974513f);
        float2 bnSpec_0 = rcBlueNoise2_0(_S266, frameIdx_1, 3U);
        if(eO_0 < 0.02500000037252903f)
        {

#line 1160
            hT_0 = n_13;

#line 1160
        }
        else
        {

#line 1160
            hT_0 = sampleVndfWorld_0(wo_1, n_13, _S367, bnSpec_0.x, bnSpec_0.y);

#line 1160
        }
        float3 _S368 = - wo_1;

#line 1161
        float3 wiSpec_0 = reflect(_S368, hT_0);
        if((dot(wiSpec_0, n_13)) <= 0.0f)
        {

#line 1162
            dispSum_0 = reflect(_S368, n_13);

#line 1162
        }
        else
        {

#line 1162
            dispSum_0 = wiSpec_0;

#line 1162
        }

        float wiN_0 = dot(dispSum_0, n_13);
        if(wiN_0 > 0.0f)
        {

#line 1171
            float3 _S369 = float3(1.0f) ;

#line 1171
            float3 _S370 = traceSpecularChain_0(p_5 + n_13 * float3(max(_S287 * 0.019999999552965164f, 0.0020000000949949026f)) , dispSum_0, _S369, camOrg_6, _S287, useCache_2, seed_4 + 53U, -1.0f, eO_0 < 0.059999998658895493f, &kernelContext_21);
            float3 specRad_0 = clampFirefly_0(max(_S370, _S303), specMaxRad_0);

            float _S371 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
            if(rough_1 < 0.02500000037252903f)
            {

#line 1175
                gBase_0 = 1.0f;

#line 1175
            }
            else
            {

#line 1175
                gBase_0 = G1_0(wiN_0, _S296);

#line 1175
            }
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 1176
                gCoat_0 = 1.0f;

#line 1176
            }
            else
            {

#line 1176
                gCoat_0 = G1_0(wiN_0, _S297);

#line 1176
            }
            if(multiscatter_0)
            {

#line 1177
                eligibleProbeSpec_0 = metallic_0 > 0.0f;

#line 1177
            }
            else
            {

#line 1177
                eligibleProbeSpec_0 = false;

#line 1177
            }

#line 1177
            if(eligibleProbeSpec_0)
            {

#line 1177
                eligibleProbeSpec_0 = rough_1 >= 0.02500000037252903f;

#line 1177
            }
            else
            {

#line 1177
                eligibleProbeSpec_0 = false;

#line 1177
            }
            if(eligibleProbeSpec_0)
            {

#line 1178
                float _S372 = ggxAlbedo_0(_S285, _S296, &kernelContext_21);

#line 1178
                addedSpec_0 = float3(1.0f)  + albedo_1 * float3((1.0f / max(_S372, 0.05000000074505806f) - 1.0f)) ;

#line 1178
            }
            else
            {

#line 1178
                addedSpec_0 = _S369;

#line 1178
            }

            if(transmission_0 > 0.0010000000474974513f)
            {

#line 1180
                eligibleProbeSpec_0 = dispersion_1 > 9.9999997473787516e-05f;

#line 1180
            }
            else
            {

#line 1180
                eligibleProbeSpec_0 = false;

#line 1180
            }
            if(eligibleProbeSpec_0)
            {

#line 1181
                wiTrans_0 = float3(fresnelDielectric_0(_S371, dispersiveIor_0(_S279, dispersion_1, 0.25f)), fresnelDielectric_0(_S371, dispersiveIor_0(_S279, dispersion_1, 0.5f)), fresnelDielectric_0(_S371, dispersiveIor_0(_S279, dispersion_1, 0.77999997138977051f)));

#line 1181
            }
            else
            {

#line 1181
                wiTrans_0 = float3(fresnelDielectric_0(_S371, _S279)) ;

#line 1181
            }

#line 1188
            float3 F_0 = mix(wiTrans_0, schlick_0(albedo_1, _S371) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S302)  + float3((coat_0 * fresnelDielectric_0(_S371, 1.5f) * gCoat_0)) ;

            if(_S365 < 0.99900001287460327f)
            {

#line 1190
                specAo_0 = mix(1.0f, saturate(pow(_S285 + _S365, exp2(-16.0f * eO_0 - 1.0f)) - 1.0f + _S365), clamp(_S292 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1190
            }
            else
            {

#line 1190
                specAo_0 = 1.0f;

#line 1190
            }

#line 1190
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0)  * float3((1.0f - probeSpecBlend_0)) ;

#line 1165
        }
        else
        {

#line 1165
            addedSpec_0 = _S303;

#line 1165
        }

#line 1155
    }
    else
    {

#line 1155
        addedSpec_0 = _S303;

#line 1155
    }

#line 1197
    if(probeSpecBlend_0 > 0.0010000000474974513f)
    {

#line 1197
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 1197
    }
    else
    {

#line 1197
        eligibleProbeSpec_0 = false;

#line 1197
    }

#line 1197
    if(eligibleProbeSpec_0)
    {
        float3 coneRad_0 = clampFirefly_0(max(probeRoughSpecRad_0, _S303), specMaxRad_0);
        if(multiscatter_0)
        {

#line 1200
            float _S373 = ggxAlbedo_0(_S285, _S296, &kernelContext_21);

#line 1200
            eO_0 = _S373;

#line 1200
        }
        else
        {

#line 1200
            eO_0 = 1.0f;

#line 1200
        }
        float3 _S374 = schlick_0(albedo_1, _S285);

#line 1201
        if(multiscatter_0)
        {

#line 1201
            diffBrdfWeight_1 = float3(eO_0)  + albedo_1 * float3((1.0f - eO_0)) ;

#line 1201
        }
        else
        {

#line 1201
            diffBrdfWeight_1 = float3(1.0f) ;

#line 1201
        }

        float3 fCone_0 = mix(float3((fSel_0 * eO_0)) , _S374 * diffBrdfWeight_1, float3(metallic_0) ) * float3(_S302) ;

        if(_S365 < 0.99900001287460327f)
        {

#line 1205
            specAo_0 = mix(1.0f, saturate(pow(_S285 + _S365, exp2(-16.0f * effRoughGlobal_0 - 1.0f)) - 1.0f + _S365), clamp(_S292 * 0.64999997615814209f, 0.0f, 1.0f));

#line 1205
        }
        else
        {

#line 1205
            specAo_0 = 1.0f;

#line 1205
        }

#line 1205
        addedSpec_0 = addedSpec_0 + fCone_0 * coneRad_0 * float3(specAo_0)  * float3(probeSpecBlend_0) ;

#line 1197
    }

#line 1210
    if(transmission_0 > 0.0010000000474974513f)
    {

#line 1210
        eligibleProbeSpec_0 = metallic_0 < 0.99900001287460327f;

#line 1210
    }
    else
    {

#line 1210
        eligibleProbeSpec_0 = false;

#line 1210
    }

#line 1210
    if(eligibleProbeSpec_0)
    {
        float2 bnTr_0 = rcBlueNoise2_0(_S266, frameIdx_1, 4U);
        if(rough_1 > 0.019999999552965164f)
        {

#line 1213
            hT_0 = sampleVndfWorld_0(wo_1, n_13, _S296, bnTr_0.x, bnTr_0.y);

#line 1213
        }
        else
        {

#line 1213
            hT_0 = n_13;

#line 1213
        }
        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 1214
            hT_0 = n_13;

#line 1214
        }
        float _S375 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float3 transOrg_0 = p_5 - n_13 * float3(max(_S287 * 0.019999999552965164f, 0.0020000000949949026f)) ;

        if(dispersion_1 > 9.9999997473787516e-05f)
        {
            float _S376 = fract(rcBlueNoise2_0(_S266, frameIdx_1, 5U).x + float(frameIdx_1) * 0.6180340051651001f);

#line 1220
            band_0 = 0U;

#line 1220
            dispSum_0 = _S303;

            for(;;)
            {

#line 1222
                if(band_0 < 3U)
                {
                }
                else
                {

#line 1222
                    break;
                }
                float uLam_0 = (float(band_0) + _S376) * 0.3333333432674408f;
                float iorL_0 = dispersiveIor_0(_S279, dispersion_1, uLam_0);
                float fEntry_0 = fresnelDielectric_0(_S375, iorL_0);
                float r_3 = 1.0f / iorL_0;
                float _S377 = r_3 * r_3;

#line 1228
                float k_4 = 1.0f - _S377 * (1.0f - _S375 * _S375);
                if(k_4 > 0.0f)
                {
                    float3 _S378 = - wo_1 * float3(r_3) ;

#line 1231
                    float3 wiTrans_1 = normalize(_S378 + float3((r_3 * _S375 - sqrt(k_4)))  * hT_0);
                    if((dot(wiTrans_1, n_13)) >= 0.0f)
                    {

#line 1232
                        wiTrans_0 = normalize(_S378 + float3((r_3 * _S285 - sqrt(max(1.0f - _S377 * (1.0f - _S285 * _S285), 0.0f))))  * n_13);

#line 1232
                    }
                    else
                    {

#line 1232
                        wiTrans_0 = wiTrans_1;

#line 1232
                    }

#line 1232
                    float3 _S379 = traceSpecularChain_0(transOrg_0, wiTrans_0, albedo_1 * float3(_S301)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S377) , camOrg_6, _S287, useCache_2, seed_4 + 193U + band_0 * 71U, uLam_0, true, &kernelContext_21);

#line 1232
                    dispSum_0 = dispSum_0 + spectralWeight_0(uLam_0) * float3(0.3333333432674408f)  * max(_S379, _S303);

#line 1229
                }

#line 1222
                band_0 = band_0 + 1U;

#line 1222
            }

#line 1222
            addedSpec_0 = addedSpec_0 + clampFirefly_0(dispSum_0, specMaxRad_0);

#line 1218
        }
        else
        {

#line 1247
            float fEntry_1 = fresnelDielectric_0(_S375, _S279);
            float r_4 = 1.0f / _S279;
            float _S380 = r_4 * r_4;

#line 1249
            float k_5 = 1.0f - _S380 * (1.0f - _S375 * _S375);
            if(k_5 > 0.0f)
            {
                float3 _S381 = - wo_1 * float3(r_4) ;

#line 1252
                float3 wiTrans_2 = normalize(_S381 + float3((r_4 * _S375 - sqrt(k_5)))  * hT_0);
                if((dot(wiTrans_2, n_13)) >= 0.0f)
                {

#line 1253
                    dispSum_0 = normalize(_S381 + float3((r_4 * _S285 - sqrt(max(1.0f - _S380 * (1.0f - _S285 * _S285), 0.0f))))  * n_13);

#line 1253
                }
                else
                {

#line 1253
                    dispSum_0 = wiTrans_2;

#line 1253
                }

#line 1253
                float3 _S382 = traceSpecularChain_0(transOrg_0, dispSum_0, albedo_1 * float3(_S301)  * float3(transmission_0)  * float3((1.0f - fEntry_1))  * float3(_S380) , camOrg_6, _S287, useCache_2, seed_4 + 193U, -1.0f, true, &kernelContext_21);

#line 1253
                addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S382, _S303), specMaxRad_0);

#line 1250
            }

#line 1218
        }

#line 1210
    }

#line 1266
    float3 finalSpecAdd_0 = _S366 * addedSpec_0;
    if(any(finalSpecAdd_0 > _S303))
    {

#line 1267
        eligibleProbeSpec_0 = true;

#line 1267
    }
    else
    {

#line 1267
        eligibleProbeSpec_0 = _S277 != 0.0f;

#line 1267
    }

#line 1267
    if(eligibleProbeSpec_0)
    {

#line 1268
        (&kernelContext_21)->texSpecOut_0.write(float4(_S271.xyz + finalSpecAdd_0, 0.0f),_S266);

#line 1267
    }


    if((&kernelContext_21)->params_0[47U] == 0U)
    {
        uint _S383 = 3U * pixel_1;

#line 1272
        float device* _S384 = (&kernelContext_21)->beautyOut_0+_S383;

#line 1272
        float _S385 = finalSpecAdd_0.x;

#line 1272
        *_S384 = *_S384 + (giW_0 * indirectDiffuse_1.x + _S385);
        float device* _S386 = (&kernelContext_21)->beautyOut_0+(_S383 + 1U);

#line 1273
        float _S387 = finalSpecAdd_0.y;

#line 1273
        *_S386 = *_S386 + (giW_0 * indirectDiffuse_1.y + _S387);
        float device* _S388 = (&kernelContext_21)->beautyOut_0+(_S383 + 2U);

#line 1274
        float _S389 = finalSpecAdd_0.z;

#line 1274
        *_S388 = *_S388 + (giW_0 * indirectDiffuse_1.z + _S389);
        if((&kernelContext_21)->params_0[12U] != 0U)
        {
            uint lo_1 = 89U * pixel_1;
            *((&kernelContext_21)->lightingOut_0+(lo_1 + 3U)) = finalInd_0.x;
            *((&kernelContext_21)->lightingOut_0+(lo_1 + 4U)) = finalInd_0.y;
            *((&kernelContext_21)->lightingOut_0+(lo_1 + 5U)) = finalInd_0.z;
            float device* _S390 = (&kernelContext_21)->lightingOut_0+(lo_1 + 6U);

#line 1281
            *_S390 = *_S390 + _S385;
            float device* _S391 = (&kernelContext_21)->lightingOut_0+(lo_1 + 7U);

#line 1282
            *_S391 = *_S391 + _S387;
            float device* _S392 = (&kernelContext_21)->lightingOut_0+(lo_1 + 8U);

#line 1283
            *_S392 = *_S392 + _S389;

#line 1275
        }

#line 1270
    }

#line 1286
    return;
}

