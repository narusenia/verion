#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 244 "shaders/aerion/rc_gather.slang"
constant array<float2, int(4)> OFFSETS_0 = { { float2(0.86599999666213989f, 0.5f), float2(-0.86599999666213989f, 0.5f), float2(0.5f, -0.86599999666213989f), float2(-0.5f, -0.86599999666213989f) } };

#line 41
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    packed_float4 device* albedoDepth_0;
    texture2d<float, access::sample> curGuide_0;
    texture2d<float, access::read_write> texSpecOut_0;
    texture2d<float, access::read_write> texIndirectOut_0;
    float device* materials_0;
    uint device* rcParams_0;
    uint device* lights_0;
    texture2d<uint, access::sample> rcTileAdaptive_0;
    uint device* rcProbeHeaders_0;
    packed_float4 device* rcProbeSh_0;
    texture2d<float, access::sample> rcProbeFiltered_0;
    uint device* hashKeys_0;
    uint device* hashAccum_0;
    texture2d<float, access::read_write> rcStylizeGuideOut_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
    uint device* rcSpecTileList_0;
    uint threadgroup* gsTileNeedsSpec_0;
};


#line 43
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 43
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 88
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 90
    float _S2 = pf_0(17U, kernelContext_1);

#line 90
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 91
    float _S4 = pf_0(18U, kernelContext_1);

#line 91
    float v_0 = (_S3 + _S4) * t_0;

#line 91
    float3 _S5;
    if(isOrtho_0)
    {

#line 92
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 92
    }
    else
    {

#line 92
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 92
    }

#line 92
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 93
        _S5 = float3(u_0, v_0, 0.0f);

#line 93
    }
    else
    {

#line 93
        _S5 = float3(0.0f) ;

#line 93
    }
    thread float3 worldDir_0;

#line 94
    uint r_0 = 0U;
    for(;;)
    {

#line 95
        if(r_0 < 3U)
        {
        }
        else
        {

#line 95
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 97
        uint _S6 = r_0;

#line 97
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 98
        uint _S9 = o_0 + 1U;

#line 98
        float _S10 = pf_0(_S9, kernelContext_1);

#line 98
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 98
        uint _S12 = o_0 + 2U;

#line 98
        float _S13 = pf_0(_S12, kernelContext_1);

#line 98
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 98
        uint _S14 = r_0;

#line 98
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 99
        float _S17 = pf_0(_S9, kernelContext_1);

#line 99
        float _S18 = _S16 + _S17 * _S5.y;

#line 99
        float _S19 = pf_0(_S12, kernelContext_1);

#line 99
        float _S20 = _S18 + _S19 * _S5.z;

#line 99
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 99
        (*org_0)[_S14] = _S20 + _S21;

#line 95
        r_0 = r_0 + 1U;

#line 95
    }

#line 101
    return normalize(worldDir_0);
}


#line 70
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 74
        return 1.0f;
    }

#line 75
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S22 = eta_0 * cost_0;

#line 76
    float rs_0 = (cosi_0 - _S22) / (cosi_0 + _S22);
    float _S23 = eta_0 * cosi_0;

#line 77
    float rp_0 = (_S23 - cost_0) / (_S23 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 45
float albedoAt_0(uint i_1, KernelContext_0 thread* kernelContext_2)
{

#line 45
    return (as_type<float>((kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 20U + i_1])));
}


#line 56
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_3)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 31.0f;
    float y_0 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S24 = min(uint(x_0), 30U);
    uint _S25 = min(uint(y_0), 30U);
    float fx_0 = x_0 - float(_S24);
    float fy_0 = y_0 - float(_S25);
    uint o_1 = _S25 * 32U + _S24;

#line 64
    float _S26 = albedoAt_0(o_1, kernelContext_3);

#line 64
    float _S27 = albedoAt_0(o_1 + 1U, kernelContext_3);
    float a_0 = mix(_S26, _S27, fx_0);
    uint _S28 = o_1 + 32U;

#line 66
    float _S29 = albedoAt_0(_S28, kernelContext_3);

#line 66
    float _S30 = albedoAt_0(_S28 + 1U, kernelContext_3);
    return mix(a_0, mix(_S29, _S30, fx_0), fy_0);
}


#line 143 "shaders/include/rc_common.slang"
void rcSh9Basis_0(float3 d_0, array<float, int(9)> thread* y_1)
{
    (*y_1)[int(0)] = 0.28209477663040161f;
    float _S31 = d_0.y;

#line 146
    (*y_1)[int(1)] = 0.48860251903533936f * _S31;
    float _S32 = d_0.z;

#line 147
    (*y_1)[int(2)] = 0.48860251903533936f * _S32;
    float _S33 = d_0.x;

#line 148
    (*y_1)[int(3)] = 0.48860251903533936f * _S33;
    float _S34 = 1.0925484895706177f * _S33;

#line 149
    (*y_1)[int(4)] = _S34 * _S31;
    (*y_1)[int(5)] = 1.0925484895706177f * _S31 * _S32;
    (*y_1)[int(6)] = 0.31539157032966614f * (3.0f * _S32 * _S32 - 1.0f);
    (*y_1)[int(7)] = _S34 * _S32;
    (*y_1)[int(8)] = 0.54627424478530884f * (_S33 * _S33 - _S31 * _S31);
    return;
}


#line 269
float rcIgn_0(float2 p_0)
{
    return fract(52.982917785644531f * fract(dot(p_0, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 rcBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_0 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_0 * 5.5882377624511719f, f_0 * 1.6180340051651001f);
    float _S35 = float(dim_0);

    float n_0 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(rcIgn_0(fp_0 + float2(_S35 * 17.0f, _S35 * 31.0f)) + n_0 * 0.75487768650054932f), fract(rcIgn_0(fp_0 + float2(_S35 * 43.0f + 11.0f, _S35 * 23.0f + 7.0f)) + n_0 * 0.56984031200408936f));
}


#line 55
float3 rcOctDecode_0(float2 uv_0)
{
    float2 f_1 = uv_0 * float2(2.0f)  - float2(1.0f) ;
    float _S36 = f_1.x;

#line 58
    float _S37 = f_1.y;

#line 58
    float _S38 = 1.0f - abs(_S36) - abs(_S37);

#line 58
    thread float3 n_1 = float3(_S36, _S37, _S38);
    float t_1 = saturate(- _S38);
    float2 _S39 = float2(_S36, _S37);

#line 60
    float _S40;

#line 60
    if(_S36 >= 0.0f)
    {

#line 60
        _S40 = - t_1;

#line 60
    }
    else
    {

#line 60
        _S40 = t_1;

#line 60
    }

#line 60
    float _S41;

#line 60
    if((n_1.y) >= 0.0f)
    {

#line 60
        _S41 = - t_1;

#line 60
    }
    else
    {

#line 60
        _S41 = t_1;

#line 60
    }

#line 60
    n_1.xy = _S39 + float2(_S40, _S41);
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


#line 206
void rcEvalSh9Packed4_0(packed_float4 device* shBuf4_0, uint probeIdx_0, const array<float, int(9)> thread* w_1, bool needDomDir_0, float3 thread* outIrr_0, float3 thread* outBent_0, float3 thread* outDomDir_0)
{

#line 215
    uint o_3 = probeIdx_0 * 8U;

#line 215
    float4 _S42 = float4(*(shBuf4_0+o_3)) ;

#line 215
    float4 _S43 = float4(*(shBuf4_0+(o_3 + 1U))) ;

#line 215
    float4 _S44 = float4(*(shBuf4_0+(o_3 + 2U))) ;

#line 215
    float4 _S45 = float4(*(shBuf4_0+(o_3 + 3U))) ;

#line 215
    float4 _S46 = float4(*(shBuf4_0+(o_3 + 4U))) ;

#line 215
    float4 _S47 = float4(*(shBuf4_0+(o_3 + 5U))) ;

#line 215
    float4 _S48 = float4(*(shBuf4_0+(o_3 + 6U))) ;

#line 215
    float4 _S49 = float4(*(shBuf4_0+(o_3 + 7U))) ;

#line 226
    float3 c1_0 = float3(_S42.w, _S43.xy);
    float3 c2_0 = float3(_S43.zw, _S44.x);
    float3 c3_0 = _S44.yzw;

#line 237
    *outIrr_0 = max(_S42.xyz * float3((*w_1)[int(0)])  + c1_0 * float3((*w_1)[int(1)])  + c2_0 * float3((*w_1)[int(2)])  + c3_0 * float3((*w_1)[int(3)])  + _S45.xyz * float3((*w_1)[int(4)])  + float3(_S45.w, _S46.xy) * float3((*w_1)[int(5)])  + float3(_S46.zw, _S47.x) * float3((*w_1)[int(6)])  + _S47.yzw * float3((*w_1)[int(7)])  + _S48.xyz * float3((*w_1)[int(8)]) , float3(0.0f) );
    *outBent_0 = float3(_S48.w, _S49.xy);
    if(needDomDir_0)
    {
        float3 luma_0 = float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f);
        float3 v_1 = float3(dot(c3_0, luma_0), dot(c1_0, luma_0), dot(c2_0, luma_0));
        float len2_0 = dot(v_1, v_1);

#line 243
        float3 _S50;
        if(len2_0 > 9.99999993922529029e-09f)
        {

#line 244
            _S50 = v_1 * float3(rsqrt(len2_0)) ;

#line 244
        }
        else
        {

#line 244
            _S50 = float3(0.0f, 0.0f, 0.0f);

#line 244
        }

#line 244
        *outDomDir_0 = _S50;

#line 239
    }
    else
    {

#line 248
        *outDomDir_0 = float3(0.0f, 0.0f, 0.0f);

#line 239
    }

#line 250
    return;
}


#line 47 "shaders/aerion/rc_gather.slang"
void basis_0(float3 n_2, float3 thread* t_2, float3 thread* b_0)
{
    float _S51 = n_2.z;

#line 49
    float s_0;

#line 49
    if(_S51 >= 0.0f)
    {

#line 49
        s_0 = 1.0f;

#line 49
    }
    else
    {

#line 49
        s_0 = -1.0f;

#line 49
    }
    float a_1 = -1.0f / (s_0 + _S51);
    float _S52 = n_2.x;

#line 51
    float _S53 = n_2.y;

#line 51
    float k_0 = _S52 * _S53 * a_1;
    *t_2 = float3(1.0f + s_0 * _S52 * _S52 * a_1, s_0 * k_0, - s_0 * _S52);
    *b_0 = float3(k_0, s_0 + _S53 * _S53 * a_1, - _S53);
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
float2 rcOctEncode_0(float3 n_3)
{
    float _S54 = n_3.z;
    float2 p_1 = n_3.xy / float2(max(abs(n_3.x) + abs(n_3.y) + abs(_S54), 1.00000001168609742e-07f)) ;

#line 46
    float2 p_2;
    if(_S54 < 0.0f)
    {
        float2 _S55 = float2(1.0f)  - abs(p_1.yx);

#line 49
        float _S56;

#line 49
        if((p_1.x) >= 0.0f)
        {

#line 49
            _S56 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S56 = -1.0f;

#line 49
        }

#line 49
        float _S57;

#line 49
        if((p_1.y) >= 0.0f)
        {

#line 49
            _S57 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S57 = -1.0f;

#line 49
        }

#line 49
        p_2 = _S55 * float2(_S56, _S57);

#line 47
    }
    else
    {

#line 47
        p_2 = p_1;

#line 47
    }

#line 47
    float2 _S58 = float2(0.5f) ;



    return p_2 * _S58 + _S58;
}


#line 219 "shaders/aerion/rc_gather.slang"
float3 sampleProbeOctBilinear_0(uint probeIdx_2, uint atlasCols_1, float3 dir_0, KernelContext_0 thread* kernelContext_4)
{
    uint2 origin_0 = rcProbeAtlasOrigin_0(probeIdx_2, atlasCols_1);

    float2 pos_0 = saturate(rcOctEncode_0(dir_0)) * float2(8.0f)  - float2(0.5f) ;
    int2 _S59 = int2(int(7), int(7));

#line 224
    int2 c0_0 = clamp(int2(floor(pos_0)), int2(int(0), int(0)), _S59);
    int2 _S60 = min(c0_0 + int2(int(1), int(1)), _S59);
    float2 f_2 = saturate(pos_0 - float2(c0_0));
    int2 _S61 = int2(origin_0);

#line 227
    int3 _S62 = int3(_S61 + c0_0, int(0));
    int3 _S63 = int3(_S61 + int2(_S60.x, c0_0.y), int(0));
    int3 _S64 = int3(_S61 + int2(c0_0.x, _S60.y), int(0));
    int3 _S65 = int3(_S61 + _S60, int(0));
    float3 _S66 = float3(f_2.x) ;

#line 231
    return mix(mix(((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S62)).xy), uint(((_S62)).z))).xyz, ((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S63)).xy), uint(((_S63)).z))).xyz, _S66), mix(((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S64)).xy), uint(((_S64)).z))).xyz, ((kernelContext_4->rcProbeFiltered_0).read(vec<uint,2>(((_S65)).xy), uint(((_S65)).z))).xyz, _S66), float3(f_2.y) );
}


float3 sampleProbeGgxCone_0(uint probeIdx_3, uint atlasCols_2, float3 reflDir_0, float3 surfN_0, float3 probeN_0, float rough_0, KernelContext_0 thread* kernelContext_5)
{

    float pDot_0 = dot(reflDir_0, probeN_0);

#line 238
    float3 baseD_0;
    if(pDot_0 < 0.05000000074505806f)
    {

#line 239
        baseD_0 = normalize(reflDir_0 + probeN_0 * float3((0.05000000074505806f - pDot_0)) );

#line 239
    }
    else
    {

#line 239
        baseD_0 = reflDir_0;

#line 239
    }

    thread float3 t_3;

#line 241
    thread float3 b_1;
    basis_0(baseD_0, &t_3, &b_1);
    float _S67 = clamp(rough_0 * rough_0 * 0.75f, 0.039999999105930328f, 0.55000001192092896f);

#line 243
    float3 _S68 = sampleProbeOctBilinear_0(probeIdx_3, atlasCols_2, baseD_0, kernelContext_5);

#line 250
    float3 _S69 = _S68 * float3(0.40000000596046448f) ;

#line 250
    uint k_1 = 0U;

#line 250
    float3 sum_0 = _S69;

#line 250
    float wSum_0 = 0.40000000596046448f;


    for(;;)
    {

#line 253
        if(k_1 < 4U)
        {
        }
        else
        {

#line 253
            break;
        }
        float3 d_1 = normalize(baseD_0 + (t_3 * float3(OFFSETS_0[k_1].x)  + b_1 * float3(OFFSETS_0[k_1].y) ) * float3(_S67) );
        float _S70 = dot(d_1, surfN_0);

#line 256
        float3 d_2;

#line 256
        if(_S70 < 0.019999999552965164f)
        {

#line 256
            d_2 = normalize(d_1 + surfN_0 * float3((0.019999999552965164f - _S70)) );

#line 256
        }
        else
        {

#line 256
            d_2 = d_1;

#line 256
        }

        float dp_0 = dot(d_2, probeN_0);

#line 258
        float3 d_3;
        if(dp_0 < 0.05000000074505806f)
        {

#line 259
            d_3 = normalize(d_2 + probeN_0 * float3((0.05000000074505806f - dp_0)) );

#line 259
        }
        else
        {

#line 259
            d_3 = d_2;

#line 259
        }

#line 259
        float3 _S71 = sampleProbeOctBilinear_0(probeIdx_3, atlasCols_2, d_3, kernelContext_5);

        float3 sum_1 = sum_0 + _S71 * float3(0.15000000596046448f) ;
        float wSum_1 = wSum_0 + 0.15000000596046448f;

#line 253
        k_1 = k_1 + 1U;

#line 253
        sum_0 = sum_1;

#line 253
        wSum_0 = wSum_1;

#line 253
    }

#line 264
    return sum_0 / float3(wSum_0) ;
}


#line 44
float lum_0(float3 c_0)
{

#line 44
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 104
float3 clampFirefly_0(float3 c_1, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 107
        return c_1;
    }

#line 108
    float l_0 = lum_0(c_1);

#line 108
    float3 _S72;
    if(l_0 > maxRad_0)
    {

#line 109
        _S72 = c_1 * float3((maxRad_0 / l_0)) ;

#line 109
    }
    else
    {

#line 109
        _S72 = c_1;

#line 109
    }

#line 109
    return _S72;
}


#line 262 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_2)
{
    uint state_0 = v_2 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 174 "shaders/aerion/rc_gather.slang"
uint hashCell_0(float3 pos_1, float3 n_4, float3 camOrg_0, float baseCell_0, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_1 - camOrg_0) / max(baseCell_0 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S73 = int3(floor(pos_1 / float3(max(baseCell_0 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_4);
    float _S74 = an_0.x;

#line 182
    float _S75 = an_0.y;

#line 182
    bool _S76;

#line 182
    if(_S74 >= _S75)
    {

#line 182
        _S76 = _S74 >= (an_0.z);

#line 182
    }
    else
    {

#line 182
        _S76 = false;

#line 182
    }

#line 182
    uint nq_0;

#line 182
    if(_S76)
    {

#line 182
        if((n_4.x) >= 0.0f)
        {

#line 182
            nq_0 = 0U;

#line 182
        }
        else
        {

#line 182
            nq_0 = 1U;

#line 182
        }

#line 182
    }
    else
    {

#line 183
        if(_S75 >= (an_0.z))
        {

#line 183
            if((n_4.y) >= 0.0f)
            {

#line 183
                nq_0 = 2U;

#line 183
            }
            else
            {

#line 183
                nq_0 = 3U;

#line 183
            }

#line 183
        }
        else
        {

#line 184
            if((n_4.z) >= 0.0f)
            {

#line 184
                nq_0 = 4U;

#line 184
            }
            else
            {

#line 184
                nq_0 = 5U;

#line 184
            }

#line 183
        }

#line 182
    }


    uint _S77 = (as_type<uint>((_S73.x)));

#line 185
    uint _S78 = (as_type<uint>((_S73.y)));

#line 185
    uint _S79 = (as_type<uint>((_S73.z)));

#line 185
    uint h1_0 = rcPcg_0(((((_S77 * 73856093U) ^ (_S78 * 19349663U)) ^ (_S79 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S77 * 2246822519U + _S78 * 3266489917U + _S79 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

void hashDeposit_0(float3 pos_2, float3 n_5, float3 camOrg_1, float baseCell_1, float3 rad_0, KernelContext_0 thread* kernelContext_6)
{

    float3 _S80 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_1;
    uint _S81 = hashCell_0(pos_2, n_5, camOrg_1, baseCell_1, &sig_1);

#line 198
    uint probe_0 = 0U;
    for(;;)
    {

#line 199
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 199
            break;
        }
        uint idx_1 = (_S81 + probe_0) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_6->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_1, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 203
        bool _S82;
        if(prev_0 == 0U)
        {

#line 204
            _S82 = true;

#line 204
        }
        else
        {

#line 204
            _S82 = prev_0 == sig_1;

#line 204
        }

#line 204
        if(_S82)
        {

            uint _S83 = 4U * idx_1;

#line 207
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S83 + 3U))), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S84 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+_S83)), uint(_S80.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S85 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S83 + 1U))), uint(_S80.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S86 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_6->hashAccum_0+(_S83 + 2U))), uint(_S80.z * 1024.0f + 0.5f), memory_order_relaxed);

#line 208
            }

#line 214
            return;
        }

#line 199
        probe_0 = probe_0 + 1U;

#line 199
    }

#line 217
    return;
}


#line 123
float evalMicroGtao_0(uint2 px_3, uint w_2, uint h_2, float3 p_3, float3 n_6, float z_0, float3 camOrg_2, float tanHalf_0, float aspect_1, float aoRadius_0, float aoStrength_0, uint frameIdx_0, KernelContext_0 thread* kernelContext_7)
{
    float _S87 = min(aoRadius_0, 0.34999999403953552f);

#line 125
    bool _S88;
    if(_S87 <= 0.0010000000474974513f)
    {

#line 126
        _S88 = true;

#line 126
    }
    else
    {

#line 126
        _S88 = aoStrength_0 <= 0.0010000000474974513f;

#line 126
    }

#line 126
    if(_S88)
    {

#line 126
        _S88 = true;

#line 126
    }
    else
    {

#line 126
        _S88 = z_0 <= 9.9999997473787516e-05f;

#line 126
    }

#line 126
    if(_S88)
    {

#line 127
        return 1.0f;
    }

#line 128
    float _S89 = float(h_2);

#line 128
    float _S90 = clamp(_S87 * _S89 / max(2.0f * z_0 * tanHalf_0, 0.0010000000474974513f), 1.5f, 16.0f);
    float2 _S91 = rcBlueNoise2_0(px_3, frameIdx_0, 2U);
    float _S92 = float(w_2);

#line 130
    float invW_0 = 1.0f / _S92;
    float invH_0 = 1.0f / _S89;

#line 131
    float _S93 = pf_0(21U, kernelContext_7);

#line 131
    float _S94 = pf_0(25U, kernelContext_7);

#line 131
    float _S95 = pf_0(29U, kernelContext_7);
    float3 _S96 = float3(_S93, _S94, _S95) * float3((2.0f * invW_0 * aspect_1 * tanHalf_0)) ;

#line 132
    float _S97 = pf_0(22U, kernelContext_7);

#line 132
    float _S98 = pf_0(26U, kernelContext_7);

#line 132
    float _S99 = pf_0(30U, kernelContext_7);
    float3 _S100 = float3(_S97, _S98, _S99) * float3((-2.0f * invH_0 * tanHalf_0)) ;

#line 133
    float _S101 = pf_0(21U, kernelContext_7);

#line 133
    float _S102 = pf_0(25U, kernelContext_7);

#line 133
    float _S103 = pf_0(29U, kernelContext_7);
    float3 _S104 = float3(_S101, _S102, _S103);

#line 134
    float _S105 = pf_0(17U, kernelContext_7);

#line 134
    float3 _S106 = _S104 * float3(((-1.0f + _S105) * aspect_1 * tanHalf_0)) ;

#line 134
    float _S107 = pf_0(22U, kernelContext_7);

#line 134
    float _S108 = pf_0(26U, kernelContext_7);

#line 134
    float _S109 = pf_0(30U, kernelContext_7);
    float3 _S110 = float3(_S107, _S108, _S109);

#line 135
    float _S111 = pf_0(18U, kernelContext_7);

#line 135
    float3 _S112 = _S106 + _S110 * float3(((1.0f + _S111) * tanHalf_0)) ;

#line 135
    float _S113 = pf_0(23U, kernelContext_7);

#line 135
    float _S114 = pf_0(27U, kernelContext_7);

#line 135
    float _S115 = pf_0(31U, kernelContext_7);
    float3 _S116 = _S112 - float3(_S113, _S114, _S115);

#line 136
    uint s_1 = 0U;

#line 136
    float occSum_0 = 0.0f;

    for(;;)
    {

#line 138
        if(s_1 < 2U)
        {
        }
        else
        {

#line 138
            break;
        }
        float ang_0 = (float(s_1) + _S91.x) * 1.5707963705062866f;
        float2 _S117 = float2(cos(ang_0), sin(ang_0));

#line 141
        float hPos_0 = 0.0f;

#line 141
        float hNeg_0 = 0.0f;

#line 141
        int side_0 = int(-1);


        for(;;)
        {

#line 144
            if(side_0 <= int(1))
            {
            }
            else
            {

#line 144
                break;
            }

#line 144
            float best_0 = 0.0f;

#line 144
            uint st_0 = 0U;



            for(;;)
            {

#line 148
                if(st_0 < 3U)
                {
                }
                else
                {

#line 148
                    break;
                }

#line 148
                float _S118;

                if(st_0 == 0U)
                {

#line 150
                    _S118 = 0.25f;

#line 150
                }
                else
                {

#line 150
                    if(st_0 == 1U)
                    {

#line 150
                        _S118 = 0.57999998331069946f;

#line 150
                    }
                    else
                    {

#line 150
                        _S118 = 1.0f;

#line 150
                    }

#line 150
                }
                float2 sp_0 = float2(px_3) + float2(0.5f)  + _S117 * float2((float(side_0) * _S90 * (_S118 * (0.64999997615814209f + 0.34999999403953552f * _S91.y)))) ;
                float _S119 = sp_0.x;

#line 152
                if(_S119 < 0.0f)
                {

#line 152
                    _S88 = true;

#line 152
                }
                else
                {

#line 152
                    _S88 = _S119 >= _S92;

#line 152
                }

#line 152
                bool _S120;

#line 152
                if(_S88)
                {

#line 152
                    _S120 = true;

#line 152
                }
                else
                {

#line 152
                    _S120 = (sp_0.y) < 0.0f;

#line 152
                }

#line 152
                bool _S121;

#line 152
                if(_S120)
                {

#line 152
                    _S121 = true;

#line 152
                }
                else
                {

#line 152
                    _S121 = (sp_0.y) >= _S89;

#line 152
                }

#line 152
                if(_S121)
                {

#line 153
                    st_0 = st_0 + 1U;

#line 148
                    continue;
                }

#line 154
                int2 _S122 = int2(sp_0);
                int3 _S123 = int3(_S122, int(0));

#line 155
                float sz_0 = ((kernelContext_7->curGuide_0).read(vec<uint,2>(((_S123)).xy), uint(((_S123)).z))).w;
                if(sz_0 <= 0.0f)
                {

#line 157
                    st_0 = st_0 + 1U;

#line 148
                    continue;
                }

#line 159
                float3 d_4 = camOrg_2 + (_S116 + float3((float(_S122.x) + 0.5f))  * _S96 + float3((float(_S122.y) + 0.5f))  * _S100) * float3(sz_0)  - p_3;
                float d2_0 = dot(d_4, d_4);

#line 160
                bool _S124;
                if(d2_0 < 9.99999997475242708e-07f)
                {

#line 161
                    _S124 = true;

#line 161
                }
                else
                {

#line 161
                    _S124 = d2_0 > (_S87 * _S87);

#line 161
                }

#line 161
                if(_S124)
                {

#line 162
                    st_0 = st_0 + 1U;

#line 148
                    continue;
                }

#line 148
                best_0 = max(best_0, saturate(dot(d_4, n_6) * rsqrt(d2_0) - 0.11999999731779099f) * saturate(1.0f - d2_0 / (_S87 * _S87)));

#line 148
                st_0 = st_0 + 1U;

#line 148
            }

#line 167
            if(side_0 > int(0))
            {

#line 167
                hPos_0 = best_0;

#line 167
            }
            else
            {

#line 167
                hNeg_0 = best_0;

#line 167
            }

#line 144
            side_0 = side_0 + int(2);

#line 144
        }

#line 169
        float occSum_1 = occSum_0 + (hPos_0 + hNeg_0);

#line 138
        s_1 = s_1 + 1U;

#line 138
        occSum_0 = occSum_1;

#line 138
    }

#line 171
    return pow(saturate(1.0f - occSum_0 * 0.2199999988079071f), aoStrength_0);
}


#line 112
float3 gtaoMultiBounce_0(float ao_0, float3 albedo_0)
{



    float3 _S125 = float3(ao_0) ;
    return clamp(max(_S125, ((_S125 * (float3(2.0404000282287598f)  * albedo_0 - float3(0.33239999413490295f) ) + (float3(-4.795100212097168f)  * albedo_0 + float3(0.64170002937316895f) )) * _S125 + (float3(2.7551999092102051f)  * albedo_0 + float3(0.69029998779296875f) )) * _S125), float3(0.0f) , float3(1.0f) );
}


#line 81
float3 schlick_0(float3 f0_0, float c_2)
{
    float m_0 = 1.0f - c_2;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 269
[[kernel]] void rc_gather(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(3)]], texture2d<uint, access::sample> curIds_1 [[texture(3)]], packed_float4 device* albedoDepth_1 [[buffer(2)]], texture2d<float, access::sample> curGuide_1 [[texture(2)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(5)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(4)]], float device* materials_1 [[buffer(0)]], uint device* rcParams_1 [[buffer(4)]], uint device* lights_1 [[buffer(1)]], texture2d<uint, access::sample> rcTileAdaptive_1 [[texture(0)]], uint device* rcProbeHeaders_1 [[buffer(5)]], packed_float4 device* rcProbeSh_1 [[buffer(6)]], texture2d<float, access::sample> rcProbeFiltered_1 [[texture(1)]], uint device* hashKeys_1 [[buffer(7)]], uint device* hashAccum_1 [[buffer(8)]], texture2d<float, access::read_write> rcStylizeGuideOut_1 [[texture(6)]], float device* beautyOut_1 [[buffer(9)]], float device* lightingOut_1 [[buffer(10)]], uint device* rcSpecTileList_1 [[buffer(11)]])
{

#line 269
    thread KernelContext_0 kernelContext_8;

#line 269
    (&kernelContext_8)->params_0 = params_1;

#line 269
    (&kernelContext_8)->curIds_0 = curIds_1;

#line 269
    (&kernelContext_8)->albedoDepth_0 = albedoDepth_1;

#line 269
    (&kernelContext_8)->curGuide_0 = curGuide_1;

#line 269
    (&kernelContext_8)->texSpecOut_0 = texSpecOut_1;

#line 269
    (&kernelContext_8)->texIndirectOut_0 = texIndirectOut_1;

#line 269
    (&kernelContext_8)->materials_0 = materials_1;

#line 269
    (&kernelContext_8)->rcParams_0 = rcParams_1;

#line 269
    (&kernelContext_8)->lights_0 = lights_1;

#line 269
    (&kernelContext_8)->rcTileAdaptive_0 = rcTileAdaptive_1;

#line 269
    (&kernelContext_8)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 269
    (&kernelContext_8)->rcProbeSh_0 = rcProbeSh_1;

#line 269
    (&kernelContext_8)->rcProbeFiltered_0 = rcProbeFiltered_1;

#line 269
    (&kernelContext_8)->hashKeys_0 = hashKeys_1;

#line 269
    (&kernelContext_8)->hashAccum_0 = hashAccum_1;

#line 269
    (&kernelContext_8)->rcStylizeGuideOut_0 = rcStylizeGuideOut_1;

#line 269
    (&kernelContext_8)->beautyOut_0 = beautyOut_1;

#line 269
    (&kernelContext_8)->lightingOut_0 = lightingOut_1;

#line 269
    (&kernelContext_8)->rcSpecTileList_0 = rcSpecTileList_1;

#line 269
    threadgroup uint gsTileNeedsSpec_1;

#line 269
    (&kernelContext_8)->gsTileNeedsSpec_0 = &gsTileNeedsSpec_1;

    bool _S126 = (ltid_0.x) == 0U;

#line 271
    bool pxNeedsSpec_0;

#line 271
    if(_S126)
    {

#line 271
        pxNeedsSpec_0 = (ltid_0.y) == 0U;

#line 271
    }
    else
    {

#line 271
        pxNeedsSpec_0 = false;

#line 271
    }

#line 271
    if(pxNeedsSpec_0)
    {

#line 272
        *(&kernelContext_8)->gsTileNeedsSpec_0 = 0U;

#line 271
    }

    threadgroup_barrier(mem_flags::mem_threadgroup);

    uint w_3 = (&kernelContext_8)->params_0[0U];
    uint h_3 = (&kernelContext_8)->params_0[1U];


    uint _S127 = tid_0.x;

#line 279
    if(_S127 < w_3)
    {

#line 279
        pxNeedsSpec_0 = (tid_0.y) < h_3;

#line 279
    }
    else
    {

#line 279
        pxNeedsSpec_0 = false;

#line 279
    }

#line 279
    if(pxNeedsSpec_0)
    {
        uint _S128 = tid_0.y;

#line 281
        uint pixel_1 = _S128 * w_3 + _S127;
        uint2 _S129 = tid_0.xy;

#line 282
        int3 _S130 = int3(uint3(_S129, 0U));

#line 282
        uint2 _S131 = (((&kernelContext_8)->curIds_0).read(vec<uint,2>(((_S130)).xy), uint(((_S130)).z)).xy);
        uint _S132 = _S131.x;

#line 283
        bool _S133 = _S132 != 0U;

#line 283
        float4 ad_0;

#line 283
        if(_S133)
        {

#line 283
            ad_0 = float4(*((&kernelContext_8)->albedoDepth_0+pixel_1)) ;

#line 283
        }
        else
        {

#line 283
            ad_0 = float4(0.0f) ;

#line 283
        }
        float depth_1 = ad_0.w;
        if(_S133)
        {

#line 285
            pxNeedsSpec_0 = depth_1 > 0.0f;

#line 285
        }
        else
        {

#line 285
            pxNeedsSpec_0 = false;

#line 285
        }

#line 285
        if(pxNeedsSpec_0)
        {

            float4 _S134 = (((&kernelContext_8)->curGuide_0).read(vec<uint,2>(((_S130)).xy), uint(((_S130)).z)));
            int2 _S135 = int2(_S129);

#line 289
            float4 _S136 = (((&kernelContext_8)->texSpecOut_0).read(vec<uint,2>(((_S135)).xy)));
            float4 _S137 = (((&kernelContext_8)->texIndirectOut_0).read(vec<uint,2>(((_S135)).xy)));
            float giW_0 = _S137.w;

            float3 n_7 = normalize(_S134.xyz);
            float3 albedo_1 = ad_0.xyz;
            uint mi_0 = (_S131.y - 1U) * 44U;
            float _S138 = (&kernelContext_8)->materials_0[mi_0 + 6U];
            float _S139 = (&kernelContext_8)->materials_0[mi_0 + 7U];
            float _S140 = _S136.w;

#line 298
            float rough_1;

#line 298
            float metallic_0;

#line 298
            if(_S140 >= 0.0f)
            {
                uint packedRM_0 = uint(round(_S140));

                float _S141 = float((packedRM_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 302
                rough_1 = float(packedRM_0 & 63U) * 0.01587301678955555f;

#line 302
                metallic_0 = _S141;

#line 298
            }
            else
            {

#line 298
                rough_1 = _S139;

#line 298
                metallic_0 = _S138;

#line 298
            }

#line 304
            float transmission_0 = (&kernelContext_8)->materials_0[mi_0 + 8U];
            float _S142 = max((&kernelContext_8)->materials_0[mi_0 + 9U], 1.0010000467300415f);
            float coat_0 = (&kernelContext_8)->materials_0[mi_0 + 15U];
            float coatRough_0 = (&kernelContext_8)->materials_0[mi_0 + 16U];
            float sss_0 = (&kernelContext_8)->materials_0[mi_0 + 24U];
            float volDensity_0 = (&kernelContext_8)->materials_0[mi_0 + 31U];

#line 309
            float _S143 = pf_0(2U, &kernelContext_8);

#line 309
            float _S144 = pf_0(59U, &kernelContext_8);



            float aspect_2 = float(w_3) / float(h_3) * max(_S144, 9.9999997473787516e-05f);

#line 313
            float2 _S145 = float2(0.5f) ;



            float2 _S146 = float2(_S129) + _S145;

#line 315
            thread float3 rayOrg_0;
            thread float3 camDir_1;

#line 316
            float3 _S147 = pixelRay_0(_S146, w_3, h_3, _S143, aspect_2, ((&kernelContext_8)->params_0[58U] & 1U) != 0U, &rayOrg_0, &camDir_1, &kernelContext_8);


            float3 p_4 = rayOrg_0 + _S147 * float3((depth_1 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
            float3 wo_0 = - _S147;
            float _S148 = max(dot(wo_0, n_7), 9.9999997473787516e-05f);

            uint frameIdx_1 = (&kernelContext_8)->params_0[4U];
            uint giFlags_0 = (&kernelContext_8)->params_0[52U];
            bool useSpec_0 = (giFlags_0 & 2U) != 0U;
            bool useCache_0 = (giFlags_0 & 4U) != 0U;
            bool useAo_0 = (giFlags_0 & 8U) != 0U;

#line 327
            float _S149 = pf_0(53U, &kernelContext_8);
            float _S150 = max(_S149, 0.05000000074505806f);

#line 328
            float _S151 = pf_0(54U, &kernelContext_8);

#line 328
            float _S152 = pf_0(56U, &kernelContext_8);

            float _S153 = max(_S152, 0.05000000074505806f);

#line 330
            float _S154 = pf_0(57U, &kernelContext_8);
            float _S155 = max(_S154, 0.0f);
            bool multiscatter_0 = (&kernelContext_8)->params_0[10U] != 0U;

#line 332
            float _S156 = pf_0(24U, &kernelContext_8);

#line 332
            float _S157 = pf_0(28U, &kernelContext_8);

#line 332
            float _S158 = pf_0(32U, &kernelContext_8);
            float3 camOrg_3 = float3(_S156, _S157, _S158);
            bool needStylizeGuide_0 = ((&kernelContext_8)->rcParams_0[8U] & 128U) != 0U;

            float _S159 = max(rough_1 * rough_1, 0.0010000000474974513f);
            float _S160 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
            float fSel_0 = fresnelDielectric_0(_S148, _S142);
            if(multiscatter_0)
            {

#line 339
                pxNeedsSpec_0 = transmission_0 < 1.0f;

#line 339
            }
            else
            {

#line 339
                pxNeedsSpec_0 = false;

#line 339
            }

#line 339
            float fSelEval_0;
            if(pxNeedsSpec_0)
            {

#line 340
                float _S161 = ggxAlbedo_0(_S148, _S159, &kernelContext_8);

#line 340
                fSelEval_0 = fSel_0 * _S161;

#line 340
            }
            else
            {

#line 340
                fSelEval_0 = fSel_0;

#line 340
            }

            float coatP_0 = coat_0 * fresnelDielectric_0(_S148, 1.5f);
            if(multiscatter_0)
            {

#line 343
                pxNeedsSpec_0 = coat_0 > 0.0f;

#line 343
            }
            else
            {

#line 343
                pxNeedsSpec_0 = false;

#line 343
            }

#line 343
            float coatAtten_0;
            if(pxNeedsSpec_0)
            {

#line 344
                float _S162 = ggxAlbedo_0(_S148, _S160, &kernelContext_8);

#line 344
                coatAtten_0 = coatP_0 * _S162;

#line 344
            }
            else
            {

#line 344
                coatAtten_0 = coatP_0;

#line 344
            }

            bool probeRoughSpecOn_0 = ((&kernelContext_8)->rcParams_0[8U] & 8U) != 0U;

#line 346
            float effRoughGlobal_0;
            if(coat_0 > 0.34999999403953552f)
            {

#line 347
                effRoughGlobal_0 = min(rough_1, coatRough_0);

#line 347
            }
            else
            {

#line 347
                effRoughGlobal_0 = rough_1;

#line 347
            }
            if(useSpec_0)
            {

#line 348
                pxNeedsSpec_0 = probeRoughSpecOn_0;

#line 348
            }
            else
            {

#line 348
                pxNeedsSpec_0 = false;

#line 348
            }

#line 348
            if(pxNeedsSpec_0)
            {

#line 348
                pxNeedsSpec_0 = transmission_0 < 0.0099999997764825821f;

#line 348
            }
            else
            {

#line 348
                pxNeedsSpec_0 = false;

#line 348
            }

#line 348
            if(pxNeedsSpec_0)
            {

#line 348
                pxNeedsSpec_0 = coat_0 <= 0.10000000149011612f;

#line 348
            }
            else
            {

#line 348
                pxNeedsSpec_0 = false;

#line 348
            }

#line 348
            if(pxNeedsSpec_0)
            {

#line 348
                pxNeedsSpec_0 = effRoughGlobal_0 >= 0.23999999463558197f;

#line 348
            }
            else
            {

#line 348
                pxNeedsSpec_0 = false;

#line 348
            }

#line 348
            if(pxNeedsSpec_0)
            {

#line 348
                pxNeedsSpec_0 = effRoughGlobal_0 < 0.81999999284744263f;

#line 348
            }
            else
            {

#line 348
                pxNeedsSpec_0 = false;

#line 348
            }

#line 348
            float probeSpecBlend_0;
            if(pxNeedsSpec_0)
            {

#line 349
                probeSpecBlend_0 = smoothstep(0.23999999463558197f, 0.36000001430511475f, effRoughGlobal_0);

#line 349
            }
            else
            {

#line 349
                probeSpecBlend_0 = 0.0f;

#line 349
            }
            if(useSpec_0)
            {

#line 350
                pxNeedsSpec_0 = probeSpecBlend_0 < 0.99900001287460327f;

#line 350
            }
            else
            {

#line 350
                pxNeedsSpec_0 = false;

#line 350
            }

#line 350
            bool willTraceSpec_0;

#line 350
            if(pxNeedsSpec_0)
            {

#line 350
                if(rough_1 < 0.44999998807907104f)
                {

#line 350
                    pxNeedsSpec_0 = true;

#line 350
                }
                else
                {

#line 350
                    pxNeedsSpec_0 = metallic_0 > 0.25f;

#line 350
                }

#line 350
                if(pxNeedsSpec_0)
                {

#line 350
                    pxNeedsSpec_0 = true;

#line 350
                }
                else
                {

#line 350
                    pxNeedsSpec_0 = coat_0 > 0.10000000149011612f;

#line 350
                }

#line 350
                if(pxNeedsSpec_0)
                {

#line 350
                    pxNeedsSpec_0 = true;

#line 350
                }
                else
                {

#line 350
                    pxNeedsSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 350
                }

#line 350
                willTraceSpec_0 = pxNeedsSpec_0;

#line 350
            }
            else
            {

#line 350
                willTraceSpec_0 = false;

#line 350
            }

#line 350
            bool willAnySpec_0;
            if(willTraceSpec_0)
            {

#line 351
                willAnySpec_0 = true;

#line 351
            }
            else
            {

#line 351
                willAnySpec_0 = probeSpecBlend_0 > 0.0010000000474974513f;

#line 351
            }
            if(willTraceSpec_0)
            {

#line 352
                pxNeedsSpec_0 = giW_0 > 0.0010000000474974513f;

#line 352
            }
            else
            {

#line 352
                pxNeedsSpec_0 = false;

#line 352
            }
            if(pxNeedsSpec_0)
            {

#line 353
                pxNeedsSpec_0 = true;

#line 353
            }
            else
            {

#line 353
                if(transmission_0 > 0.0010000000474974513f)
                {

#line 353
                    pxNeedsSpec_0 = metallic_0 < 0.99900001287460327f;

#line 353
                }
                else
                {

#line 353
                    pxNeedsSpec_0 = false;

#line 353
                }

#line 353
            }
            if(pxNeedsSpec_0)
            {

#line 354
                pxNeedsSpec_0 = true;

#line 354
            }
            else
            {

#line 354
                if(sss_0 > 0.0010000000474974513f)
                {

#line 354
                    pxNeedsSpec_0 = volDensity_0 <= 0.0f;

#line 354
                }
                else
                {

#line 354
                    pxNeedsSpec_0 = false;

#line 354
                }

#line 354
                if(pxNeedsSpec_0)
                {

#line 354
                    pxNeedsSpec_0 = giW_0 > 0.0010000000474974513f;

#line 354
                }
                else
                {

#line 354
                    pxNeedsSpec_0 = false;

#line 354
                }

#line 354
            }
            float _S163 = 1.0f - metallic_0;

#line 355
            float _S164 = 1.0f - coatAtten_0;
            float3 diffBrdfWeight_0 = float3((_S163 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S164))  * albedo_1;
            if(!willAnySpec_0)
            {

#line 357
                willTraceSpec_0 = transmission_0 < 0.0099999997764825821f;

#line 357
            }
            else
            {

#line 357
                willTraceSpec_0 = false;

#line 357
            }

#line 357
            float3 diffBrdfWeight_1;

#line 357
            if(willTraceSpec_0)
            {

#line 357
                diffBrdfWeight_1 = diffBrdfWeight_0 + float3((_S163 * fSelEval_0 * _S164)) ;

#line 357
            }
            else
            {

#line 357
                diffBrdfWeight_1 = diffBrdfWeight_0;

#line 357
            }



            float3 _S165 = float3(0.0f) ;

#line 366
            bool _S166 = any(diffBrdfWeight_1 > (float3(0.0010000000474974513f) ));

#line 366
            if(_S166)
            {

#line 366
                willTraceSpec_0 = true;

#line 366
            }
            else
            {

#line 366
                willTraceSpec_0 = probeSpecBlend_0 > 0.0010000000474974513f;

#line 366
            }

#line 366
            if(willTraceSpec_0)
            {

#line 366
                willTraceSpec_0 = giW_0 > 0.0010000000474974513f;

#line 366
            }
            else
            {

#line 366
                willTraceSpec_0 = false;

#line 366
            }

#line 366
            bool needProbes_0;

#line 366
            if(willTraceSpec_0)
            {

#line 366
                needProbes_0 = volDensity_0 <= 0.0f;

#line 366
            }
            else
            {

#line 366
                needProbes_0 = false;

#line 366
            }

#line 366
            float probeAo_0;

#line 366
            float microAo_0;

#line 366
            float eO_0;

#line 366
            float specAo_0;

#line 366
            float3 indirectDiffuse_0;

#line 366
            float3 addedSpec_0;

#line 366
            float3 probeRoughSpecRad_0;

#line 366
            float3 probeDomDir_0;
            if(needProbes_0)
            {
                uint gridW_0 = (&kernelContext_8)->rcParams_0[2U];
                uint gridH_0 = (&kernelContext_8)->rcParams_0[3U];
                uint tileSize_0 = (&kernelContext_8)->rcParams_0[4U];
                uint atlasCols_3 = (&kernelContext_8)->rcParams_0[5U];
                uint maxProbes_0 = (&kernelContext_8)->rcParams_0[6U];
                bool staticFrame_0 = ((&kernelContext_8)->rcParams_0[8U] & 64U) != 0U;
                float3 reflDir_1 = normalize(reflect(- wo_0, n_7));
                float _S167 = dot(reflDir_1, n_7);

#line 376
                if(_S167 < 0.019999999552965164f)
                {

#line 376
                    indirectDiffuse_0 = normalize(reflDir_1 + n_7 * float3((0.019999999552965164f - _S167)) );

#line 376
                }
                else
                {

#line 376
                    indirectDiffuse_0 = reflDir_1;

#line 376
                }



                thread array<float, int(9)> shY_0;
                rcSh9Basis_0(n_7, &shY_0);
                thread array<float, int(9)> shW_0;
                shW_0[int(0)] = shY_0[int(0)];
                shW_0[int(1)] = shY_0[int(1)] * 0.66666668653488159f;
                shW_0[int(2)] = shY_0[int(2)] * 0.66666668653488159f;
                shW_0[int(3)] = shY_0[int(3)] * 0.66666668653488159f;
                shW_0[int(4)] = shY_0[int(4)] * 0.25f;
                shW_0[int(5)] = shY_0[int(5)] * 0.25f;
                shW_0[int(6)] = shY_0[int(6)] * 0.25f;
                shW_0[int(7)] = shY_0[int(7)] * 0.25f;
                shW_0[int(8)] = shY_0[int(8)] * 0.25f;

#line 391
                float2 jit_0;

                if(staticFrame_0)
                {

#line 393
                    jit_0 = float2(0.0f) ;

#line 393
                }
                else
                {

#line 393
                    jit_0 = (rcBlueNoise2_0(_S129, frameIdx_1, 1U) - _S145) * _S145;

#line 393
                }
                float2 probeCoord_0 = _S146 / float2(float(tileSize_0))  - _S145 + jit_0;
                int2 _S168 = int2(floor(probeCoord_0));
                float2 _S169 = saturate(probeCoord_0 - float2(_S168));

#line 406
                float _S170 = max(0.05000000074505806f * depth_1, 0.039999999105930328f);

                uint2 _S171 = _S129 / uint2(max(tileSize_0 / 2U, 1U)) ;

#line 408
                uint2 _S172 = uint2(gridW_0 * 2U - 1U, gridH_0 * 2U - 1U);
                int3 _S173 = int3(uint3(min(_S171, _S172), 0U));

#line 409
                uint _S174 = (((&kernelContext_8)->rcTileAdaptive_0).read(vec<uint,2>(((_S173)).xy), uint(((_S173)).z)).x);
                if(_S174 != 4294967295U)
                {

#line 410
                    willTraceSpec_0 = _S174 < maxProbes_0;

#line 410
                }
                else
                {

#line 410
                    willTraceSpec_0 = false;

#line 410
                }

#line 410
                float3 irrSum_0;

#line 410
                float3 bentSum_0;

#line 410
                float3 domDirSum_0;

#line 410
                float3 specConeSum_0;

#line 410
                uint bestProbe_0;

#line 410
                if(willTraceSpec_0)
                {
                    RcProbeHeader_0 ah_0 = rcLoadProbeHeader_0((&kernelContext_8)->rcProbeHeaders_0, _S174);
                    if(((ah_0.flags_0) & 2U) != 0U)
                    {
                        float pDist_0 = abs(dot(n_7, ah_0.worldPos_0 - p_4));
                        float nDot_0 = saturate(dot(n_7, ah_0.normal_0));
                        if((ah_0.instId_0) == _S132)
                        {

#line 417
                            probeAo_0 = 4.0f;

#line 417
                        }
                        else
                        {

#line 417
                            probeAo_0 = 0.25f;

#line 417
                        }
                        float wGeom_0 = exp(- pDist_0 / max(_S170, 0.0010000000474974513f)) * (nDot_0 * nDot_0) * probeAo_0;
                        float wP_0 = wGeom_0 * 1.5f;
                        bool _S175 = nDot_0 > 0.079999998211860657f;

#line 420
                        if(_S175)
                        {

#line 420
                            willTraceSpec_0 = wGeom_0 > -1.0f;

#line 420
                        }
                        else
                        {

#line 420
                            willTraceSpec_0 = false;

#line 420
                        }

#line 420
                        if(willTraceSpec_0)
                        {

#line 420
                            microAo_0 = wGeom_0;

#line 420
                            bestProbe_0 = _S174;

#line 420
                            addedSpec_0 = ah_0.normal_0;

#line 420
                        }
                        else
                        {

#line 420
                            microAo_0 = -1.0f;

#line 420
                            bestProbe_0 = 4294967295U;

#line 420
                            addedSpec_0 = n_7;

#line 420
                        }

#line 426
                        if(_S175)
                        {

#line 426
                            willTraceSpec_0 = wP_0 > 0.019999999552965164f;

#line 426
                        }
                        else
                        {

#line 426
                            willTraceSpec_0 = false;

#line 426
                        }

#line 426
                        if(willTraceSpec_0)
                        {

#line 426
                            thread array<float, int(9)> _S176 = shW_0;

                            thread float3 pIrr_0;

#line 428
                            thread float3 pBent_0;

#line 428
                            thread float3 pDom_0;

#line 428
                            rcEvalSh9Packed4_0((&kernelContext_8)->rcProbeSh_0, _S174, &_S176, needStylizeGuide_0, &pIrr_0, &pBent_0, &pDom_0);

#line 428
                            float3 _S177 = float3(wP_0) ;

                            float3 _S178 = pIrr_0 * _S177;
                            float3 _S179 = pBent_0 * _S177;
                            if(needStylizeGuide_0)
                            {

#line 432
                                irrSum_0 = pDom_0 * _S177;

#line 432
                            }
                            else
                            {

#line 432
                                irrSum_0 = _S165;

#line 432
                            }

                            if(probeSpecBlend_0 > 0.0010000000474974513f)
                            {

#line 434
                                float3 _S180 = sampleProbeGgxCone_0(_S174, atlasCols_3, indirectDiffuse_0, n_7, ah_0.normal_0, effRoughGlobal_0, &kernelContext_8);

#line 434
                                bentSum_0 = _S180 * _S177;

#line 434
                            }
                            else
                            {

#line 434
                                bentSum_0 = _S165;

#line 434
                            }

#line 401
                            float3 _S181 = irrSum_0;

#line 399
                            float3 _S182 = bentSum_0;

#line 399
                            irrSum_0 = _S178;

#line 399
                            bentSum_0 = _S179;

#line 399
                            domDirSum_0 = _S181;

#line 399
                            specConeSum_0 = _S182;

#line 399
                            eO_0 = wP_0;

#line 426
                        }
                        else
                        {

#line 426
                            irrSum_0 = _S165;

#line 426
                            bentSum_0 = _S165;

#line 426
                            domDirSum_0 = _S165;

#line 426
                            specConeSum_0 = _S165;

#line 426
                            eO_0 = 0.0f;

#line 426
                        }

#line 413
                    }
                    else
                    {

#line 413
                        microAo_0 = -1.0f;

#line 413
                        bestProbe_0 = 4294967295U;

#line 413
                        addedSpec_0 = n_7;

#line 413
                        irrSum_0 = _S165;

#line 413
                        bentSum_0 = _S165;

#line 413
                        domDirSum_0 = _S165;

#line 413
                        specConeSum_0 = _S165;

#line 413
                        eO_0 = 0.0f;

#line 413
                    }

#line 410
                }
                else
                {

#line 410
                    microAo_0 = -1.0f;

#line 410
                    bestProbe_0 = 4294967295U;

#line 410
                    addedSpec_0 = n_7;

#line 410
                    irrSum_0 = _S165;

#line 410
                    bentSum_0 = _S165;

#line 410
                    domDirSum_0 = _S165;

#line 410
                    specConeSum_0 = _S165;

#line 410
                    eO_0 = 0.0f;

#line 410
                }

#line 410
                uint c_3 = 0U;

#line 442
                for(;;)
                {

#line 442
                    if(c_3 < 4U)
                    {
                    }
                    else
                    {

#line 442
                        break;
                    }
                    uint _S183 = c_3 & 1U;

#line 444
                    uint _S184 = c_3 >> 1U;

#line 444
                    int2 tc_0 = clamp(_S168 + int2(int(_S183), int(_S184)), int2(int(0), int(0)), int2(int(gridW_0) - int(1), int(gridH_0) - int(1)));
                    if(_S183 != 0U)
                    {

#line 445
                        rough_1 = _S169.x;

#line 445
                    }
                    else
                    {

#line 445
                        rough_1 = 1.0f - _S169.x;

#line 445
                    }

#line 445
                    if(_S184 != 0U)
                    {

#line 445
                        fSelEval_0 = _S169.y;

#line 445
                    }
                    else
                    {

#line 445
                        fSelEval_0 = 1.0f - _S169.y;

#line 445
                    }

#line 445
                    float bw_0 = rough_1 * fSelEval_0;
                    uint _S185 = uint(tc_0.y);

#line 446
                    uint _S186 = uint(tc_0.x);

#line 446
                    uint baseIdx_0 = _S185 * gridW_0 + _S186;

#line 451
                    RcProbeHeader_0 ph_0 = rcLoadProbeHeader_0((&kernelContext_8)->rcProbeHeaders_0, baseIdx_0);

                    if(((ph_0.flags_0) & 1U) != 0U)
                    {
                        float pDist_1 = abs(dot(n_7, ph_0.worldPos_0 - p_4));
                        float nDot_1 = saturate(dot(n_7, ph_0.normal_0));
                        if((ph_0.instId_0) == _S132)
                        {

#line 457
                            probeAo_0 = 4.0f;

#line 457
                        }
                        else
                        {

#line 457
                            probeAo_0 = 0.25f;

#line 457
                        }
                        if(nDot_1 > 0.05000000074505806f)
                        {

#line 458
                            coatAtten_0 = exp(- pDist_1 / max(_S170, 0.0010000000474974513f)) * (nDot_1 * nDot_1) * probeAo_0;

#line 458
                        }
                        else
                        {

#line 458
                            coatAtten_0 = 0.0f;

#line 458
                        }

#line 458
                        probeAo_0 = coatAtten_0;

#line 453
                    }
                    else
                    {

#line 453
                        probeAo_0 = -1.0f;

#line 453
                    }

#line 461
                    uint2 _S187 = uint2(tc_0) * uint2(2U) ;

#line 461
                    uint _S188;

#line 461
                    if(_S127 >= (_S186 * tileSize_0 + tileSize_0 / 2U))
                    {

#line 461
                        _S188 = 1U;

#line 461
                    }
                    else
                    {

#line 461
                        _S188 = 0U;

#line 461
                    }

#line 461
                    uint _S189;
                    if(_S128 >= (_S185 * tileSize_0 + tileSize_0 / 2U))
                    {

#line 462
                        _S189 = 1U;

#line 462
                    }
                    else
                    {

#line 462
                        _S189 = 0U;

#line 462
                    }

                    int3 _S190 = int3(uint3(min(_S187 + uint2(_S188, _S189), _S172), 0U));

#line 464
                    uint _S191 = (((&kernelContext_8)->rcTileAdaptive_0).read(vec<uint,2>(((_S190)).xy), uint(((_S190)).z)).x);
                    if(_S191 != 4294967295U)
                    {

#line 465
                        willTraceSpec_0 = _S191 != baseIdx_0;

#line 465
                    }
                    else
                    {

#line 465
                        willTraceSpec_0 = false;

#line 465
                    }

#line 465
                    if(willTraceSpec_0)
                    {

#line 465
                        willAnySpec_0 = _S191 < maxProbes_0;

#line 465
                    }
                    else
                    {

#line 465
                        willAnySpec_0 = false;

#line 465
                    }

#line 465
                    float wSum_2;

#line 465
                    float bestCornerGeom_0;

#line 465
                    uint pIdx_0;

#line 465
                    RcProbeHeader_0 ph_1;

#line 465
                    if(willAnySpec_0)
                    {
                        RcProbeHeader_0 sh_0 = rcLoadProbeHeader_0((&kernelContext_8)->rcProbeHeaders_0, _S191);
                        if(((sh_0.flags_0) & 1U) != 0U)
                        {
                            float sDist_0 = abs(dot(n_7, sh_0.worldPos_0 - p_4));
                            float sDot_0 = saturate(dot(n_7, sh_0.normal_0));
                            if((sh_0.instId_0) == _S132)
                            {

#line 472
                                specAo_0 = 4.0f;

#line 472
                            }
                            else
                            {

#line 472
                                specAo_0 = 0.25f;

#line 472
                            }
                            if(sDot_0 > 0.05000000074505806f)
                            {

#line 473
                                wSum_2 = exp(- sDist_0 / max(_S170, 0.0010000000474974513f)) * (sDot_0 * sDot_0) * specAo_0;

#line 473
                            }
                            else
                            {

#line 473
                                wSum_2 = 0.0f;

#line 473
                            }
                            if(wSum_2 > probeAo_0)
                            {

#line 474
                                bestCornerGeom_0 = wSum_2;

#line 474
                                pIdx_0 = _S191;

#line 474
                                ph_1 = sh_0;

#line 474
                            }
                            else
                            {

#line 474
                                bestCornerGeom_0 = probeAo_0;

#line 474
                                pIdx_0 = baseIdx_0;

#line 474
                                ph_1 = ph_0;

#line 474
                            }

#line 468
                        }
                        else
                        {

#line 468
                            bestCornerGeom_0 = probeAo_0;

#line 468
                            pIdx_0 = baseIdx_0;

#line 468
                            ph_1 = ph_0;

#line 468
                        }

#line 465
                    }
                    else
                    {

#line 465
                        bestCornerGeom_0 = probeAo_0;

#line 465
                        pIdx_0 = baseIdx_0;

#line 465
                        ph_1 = ph_0;

#line 465
                    }

#line 483
                    if(bestCornerGeom_0 < 0.0f)
                    {

#line 484
                        c_3 = c_3 + 1U;

#line 442
                        continue;
                    }

#line 487
                    float w_4 = bw_0 * bestCornerGeom_0;

#line 487
                    uint bestProbe_1;
                    if(bestCornerGeom_0 > microAo_0)
                    {

#line 488
                        specAo_0 = bestCornerGeom_0;

#line 488
                        bestProbe_1 = pIdx_0;

#line 488
                        probeRoughSpecRad_0 = ph_1.normal_0;

#line 488
                    }
                    else
                    {

#line 488
                        specAo_0 = microAo_0;

#line 488
                        bestProbe_1 = bestProbe_0;

#line 488
                        probeRoughSpecRad_0 = addedSpec_0;

#line 488
                    }

#line 488
                    float3 bentSum_1;

#line 488
                    float3 domDirSum_1;

#line 488
                    float3 specConeSum_1;

#line 494
                    if(w_4 > 9.9999997473787516e-05f)
                    {

#line 494
                        thread array<float, int(9)> _S192 = shW_0;

                        thread float3 pIrr_1;

#line 496
                        thread float3 pBent_1;

#line 496
                        thread float3 pDom_1;

#line 496
                        rcEvalSh9Packed4_0((&kernelContext_8)->rcProbeSh_0, pIdx_0, &_S192, needStylizeGuide_0, &pIrr_1, &pBent_1, &pDom_1);

#line 496
                        float3 _S193 = float3(w_4) ;

                        float3 irrSum_1 = irrSum_0 + pIrr_1 * _S193;
                        float3 bentSum_2 = bentSum_0 + pBent_1 * _S193;
                        if(needStylizeGuide_0)
                        {

#line 500
                            probeDomDir_0 = domDirSum_0 + pDom_1 * _S193;

#line 500
                        }
                        else
                        {

#line 500
                            probeDomDir_0 = domDirSum_0;

#line 500
                        }

                        if(probeSpecBlend_0 > 0.0010000000474974513f)
                        {

#line 502
                            float3 _S194 = sampleProbeGgxCone_0(pIdx_0, atlasCols_3, indirectDiffuse_0, n_7, ph_1.normal_0, effRoughGlobal_0, &kernelContext_8);

#line 502
                            bentSum_1 = specConeSum_0 + _S194 * _S193;

#line 502
                        }
                        else
                        {

#line 502
                            bentSum_1 = specConeSum_0;

#line 502
                        }

                        float wSum_3 = eO_0 + w_4;

#line 401
                        float3 _S195 = probeDomDir_0;

#line 399
                        float3 _S196 = bentSum_1;

#line 399
                        probeDomDir_0 = irrSum_1;

#line 399
                        bentSum_1 = bentSum_2;

#line 399
                        domDirSum_1 = _S195;

#line 399
                        specConeSum_1 = _S196;

#line 399
                        wSum_2 = wSum_3;

#line 494
                    }
                    else
                    {

#line 494
                        probeDomDir_0 = irrSum_0;

#line 494
                        bentSum_1 = bentSum_0;

#line 494
                        domDirSum_1 = domDirSum_0;

#line 494
                        specConeSum_1 = specConeSum_0;

#line 494
                        wSum_2 = eO_0;

#line 494
                    }

#line 494
                    microAo_0 = specAo_0;

#line 494
                    bestProbe_0 = bestProbe_1;

#line 494
                    addedSpec_0 = probeRoughSpecRad_0;

#line 494
                    irrSum_0 = probeDomDir_0;

#line 494
                    bentSum_0 = bentSum_1;

#line 494
                    domDirSum_0 = domDirSum_1;

#line 494
                    specConeSum_0 = specConeSum_1;

#line 494
                    eO_0 = wSum_2;

#line 442
                    c_3 = c_3 + 1U;

#line 442
                }

#line 508
                thread float3 irrOverPi_0 = _S165;
                if(eO_0 > 9.9999997473787516e-05f)
                {

#line 509
                    float3 _S197 = float3((1.0f / eO_0)) ;


                    irrOverPi_0 = irrSum_0 * _S197;
                    if(probeSpecBlend_0 > 0.0010000000474974513f)
                    {

#line 513
                        probeRoughSpecRad_0 = specConeSum_0 * _S197;

#line 513
                    }
                    else
                    {

#line 513
                        probeRoughSpecRad_0 = _S165;

#line 513
                    }

                    float _S198 = saturate(length(bentSum_0 * _S197) * 1.1499999761581421f);
                    if(needStylizeGuide_0)
                    {
                        float dLen2_0 = dot(domDirSum_0, domDirSum_0);
                        if(dLen2_0 > 9.99999993922529029e-09f)
                        {

#line 519
                            indirectDiffuse_0 = domDirSum_0 * float3(rsqrt(dLen2_0)) ;

#line 519
                        }
                        else
                        {

#line 519
                            indirectDiffuse_0 = _S165;

#line 519
                        }

#line 519
                        probeDomDir_0 = indirectDiffuse_0;

#line 516
                    }
                    else
                    {

#line 516
                        probeDomDir_0 = _S165;

#line 516
                    }

#line 516
                    probeAo_0 = _S198;

#line 509
                }
                else
                {

#line 522
                    if(bestProbe_0 != 4294967295U)
                    {

#line 522
                        thread array<float, int(9)> _S199 = shW_0;

                        thread float3 pBent_2;

#line 524
                        thread float3 pDom_2;

#line 524
                        rcEvalSh9Packed4_0((&kernelContext_8)->rcProbeSh_0, bestProbe_0, &_S199, needStylizeGuide_0, &irrOverPi_0, &pBent_2, &pDom_2);

                        if(probeSpecBlend_0 > 0.0010000000474974513f)
                        {

#line 526
                            float3 _S200 = sampleProbeGgxCone_0(bestProbe_0, atlasCols_3, indirectDiffuse_0, n_7, addedSpec_0, effRoughGlobal_0, &kernelContext_8);

#line 526
                            probeRoughSpecRad_0 = _S200;

#line 526
                        }
                        else
                        {

#line 526
                            probeRoughSpecRad_0 = _S165;

#line 526
                        }

                        float _S201 = saturate(length(pBent_2) * 1.1499999761581421f);
                        if(needStylizeGuide_0)
                        {

#line 529
                            probeDomDir_0 = pDom_2;

#line 529
                        }
                        else
                        {

#line 529
                            probeDomDir_0 = _S165;

#line 529
                        }

#line 529
                        probeAo_0 = _S201;

#line 522
                    }
                    else
                    {

#line 522
                        probeAo_0 = 1.0f;

#line 522
                        probeDomDir_0 = _S165;

#line 522
                        probeRoughSpecRad_0 = _S165;

#line 522
                    }

#line 509
                }

#line 533
                float3 clampedIrr_0 = clampFirefly_0(irrOverPi_0, _S151);
                float3 _S202 = diffBrdfWeight_1 * clampedIrr_0;
                if(useCache_0)
                {

#line 535
                    willTraceSpec_0 = _S166;

#line 535
                }
                else
                {

#line 535
                    willTraceSpec_0 = false;

#line 535
                }

#line 535
                if(willTraceSpec_0)
                {

#line 535
                    willTraceSpec_0 = ((_S127 ^ _S128) & 1U) == (frameIdx_1 & 1U);

#line 535
                }
                else
                {

#line 535
                    willTraceSpec_0 = false;

#line 535
                }

#line 535
                if(willTraceSpec_0)
                {

#line 535
                    hashDeposit_0(p_4, n_7, camOrg_3, _S150, clampedIrr_0, &kernelContext_8);

#line 535
                }

#line 535
                indirectDiffuse_0 = _S202;

#line 367
            }
            else
            {

#line 367
                probeAo_0 = 1.0f;

#line 367
                probeDomDir_0 = _S165;

#line 367
                probeRoughSpecRad_0 = _S165;

#line 367
                indirectDiffuse_0 = _S165;

#line 367
            }

#line 542
            float effAoStrength_0 = _S155 * (1.0f - 0.55000001192092896f * saturate(sss_0));
            if(useAo_0)
            {

#line 543
                willTraceSpec_0 = effAoStrength_0 > 0.0010000000474974513f;

#line 543
            }
            else
            {

#line 543
                willTraceSpec_0 = false;

#line 543
            }

#line 543
            if(willTraceSpec_0)
            {

#line 543
                willTraceSpec_0 = giW_0 > 0.0010000000474974513f;

#line 543
            }
            else
            {

#line 543
                willTraceSpec_0 = false;

#line 543
            }

#line 543
            if(willTraceSpec_0)
            {

#line 543
                willTraceSpec_0 = volDensity_0 <= 0.0f;

#line 543
            }
            else
            {

#line 543
                willTraceSpec_0 = false;

#line 543
            }

#line 543
            if(willTraceSpec_0)
            {

#line 543
                willTraceSpec_0 = transmission_0 < 0.5f;

#line 543
            }
            else
            {

#line 543
                willTraceSpec_0 = false;

#line 543
            }
            if(willTraceSpec_0)
            {

#line 544
                float _S203 = evalMicroGtao_0(_S129, w_3, h_3, p_4, n_7, depth_1, camOrg_3, _S143, aspect_2, _S153, effAoStrength_0, frameIdx_1, &kernelContext_8);

#line 544
                microAo_0 = _S203;

#line 544
            }
            else
            {

#line 544
                microAo_0 = 1.0f;

#line 544
            }

            if(microAo_0 < 0.99900001287460327f)
            {

#line 546
                indirectDiffuse_0 = indirectDiffuse_0 * gtaoMultiBounce_0(microAo_0, albedo_1);

#line 546
            }

            float _S204 = min(microAo_0, mix(1.0f, probeAo_0, 0.44999998807907104f));

#line 548
            float3 _S205 = float3(giW_0) ;



            float3 finalInd_0 = _S137.xyz + _S205 * indirectDiffuse_0;
            (&kernelContext_8)->texIndirectOut_0.write(float4(finalInd_0, floor(saturate(giW_0) * 31.0f + 0.5f) * 32.0f + floor(saturate(_S204) * 31.0f + 0.5f)),_S129);
            if(needStylizeGuide_0)
            {

#line 555
                (&kernelContext_8)->rcStylizeGuideOut_0.write(float4(probeDomDir_0, probeAo_0),_S129);

#line 554
            }

#line 559
            if(probeSpecBlend_0 > 0.0010000000474974513f)
            {

#line 559
                willTraceSpec_0 = giW_0 > 0.0010000000474974513f;

#line 559
            }
            else
            {

#line 559
                willTraceSpec_0 = false;

#line 559
            }

#line 559
            if(willTraceSpec_0)
            {

                float3 coneRad_0 = clampFirefly_0(max(probeRoughSpecRad_0, _S165), _S151 * 4.0f);
                if(multiscatter_0)
                {

#line 563
                    float _S206 = ggxAlbedo_0(_S148, _S159, &kernelContext_8);

#line 563
                    eO_0 = _S206;

#line 563
                }
                else
                {

#line 563
                    eO_0 = 1.0f;

#line 563
                }
                float3 _S207 = schlick_0(albedo_1, _S148);

#line 564
                if(multiscatter_0)
                {

#line 564
                    diffBrdfWeight_1 = float3(eO_0)  + albedo_1 * float3((1.0f - eO_0)) ;

#line 564
                }
                else
                {

#line 564
                    diffBrdfWeight_1 = float3(1.0f) ;

#line 564
                }

                float3 fCone_0 = mix(float3((fSel_0 * eO_0)) , _S207 * diffBrdfWeight_1, float3(metallic_0) ) * float3(_S164) ;

                if(_S204 < 0.99900001287460327f)
                {

#line 568
                    specAo_0 = mix(1.0f, saturate(pow(_S148 + _S204, exp2(-16.0f * effRoughGlobal_0 - 1.0f)) - 1.0f + _S204), clamp(_S155 * 0.64999997615814209f, 0.0f, 1.0f));

#line 568
                }
                else
                {

#line 568
                    specAo_0 = 1.0f;

#line 568
                }

#line 568
                addedSpec_0 = fCone_0 * coneRad_0 * float3(specAo_0)  * float3(probeSpecBlend_0) ;

#line 559
            }
            else
            {

#line 559
                addedSpec_0 = _S165;

#line 559
            }

#line 573
            float3 finalSpecAdd_0 = _S205 * addedSpec_0;
            if(any(finalSpecAdd_0 > _S165))
            {

                (&kernelContext_8)->texSpecOut_0.write(float4(_S136.xyz + finalSpecAdd_0, _S140),_S129);

#line 574
            }

#line 580
            if((&kernelContext_8)->params_0[47U] == 0U)
            {
                uint _S208 = 3U * pixel_1;

#line 582
                float device* _S209 = (&kernelContext_8)->beautyOut_0+_S208;

#line 582
                float _S210 = finalSpecAdd_0.x;

#line 582
                *_S209 = *_S209 + (giW_0 * indirectDiffuse_0.x + _S210);
                float device* _S211 = (&kernelContext_8)->beautyOut_0+(_S208 + 1U);

#line 583
                float _S212 = finalSpecAdd_0.y;

#line 583
                *_S211 = *_S211 + (giW_0 * indirectDiffuse_0.y + _S212);
                float device* _S213 = (&kernelContext_8)->beautyOut_0+(_S208 + 2U);

#line 584
                float _S214 = finalSpecAdd_0.z;

#line 584
                *_S213 = *_S213 + (giW_0 * indirectDiffuse_0.z + _S214);
                if((&kernelContext_8)->params_0[12U] != 0U)
                {
                    uint lo_0 = 89U * pixel_1;
                    *((&kernelContext_8)->lightingOut_0+(lo_0 + 3U)) = finalInd_0.x;
                    *((&kernelContext_8)->lightingOut_0+(lo_0 + 4U)) = finalInd_0.y;
                    *((&kernelContext_8)->lightingOut_0+(lo_0 + 5U)) = finalInd_0.z;
                    float device* _S215 = (&kernelContext_8)->lightingOut_0+(lo_0 + 6U);

#line 591
                    *_S215 = *_S215 + _S210;
                    float device* _S216 = (&kernelContext_8)->lightingOut_0+(lo_0 + 7U);

#line 592
                    *_S216 = *_S216 + _S212;
                    float device* _S217 = (&kernelContext_8)->lightingOut_0+(lo_0 + 8U);

#line 593
                    *_S217 = *_S217 + _S214;

#line 585
                }

#line 580
            }

#line 285
        }
        else
        {

#line 285
            pxNeedsSpec_0 = false;

#line 285
        }

#line 279
    }
    else
    {

#line 279
        pxNeedsSpec_0 = false;

#line 279
    }

#line 599
    if(pxNeedsSpec_0)
    {

#line 600
        uint _S218 = atomic_fetch_or_explicit(((atomic_uint threadgroup*)((&kernelContext_8)->gsTileNeedsSpec_0)), 1U, memory_order_relaxed);

#line 599
    }

    threadgroup_barrier(mem_flags::mem_threadgroup);
    if(_S126)
    {

#line 602
        pxNeedsSpec_0 = (ltid_0.y) == 0U;

#line 602
    }
    else
    {

#line 602
        pxNeedsSpec_0 = false;

#line 602
    }

#line 602
    if(pxNeedsSpec_0)
    {

#line 602
        pxNeedsSpec_0 = (*(&kernelContext_8)->gsTileNeedsSpec_0) != 0U;

#line 602
    }
    else
    {

#line 602
        pxNeedsSpec_0 = false;

#line 602
    }

#line 602
    if(pxNeedsSpec_0)
    {

        uint slot_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_8)->rcSpecTileList_0+0U)), 1U, memory_order_relaxed);
        *((&kernelContext_8)->rcSpecTileList_0+(4U + slot_0)) = ((gid_0.x) & 65535U) | ((gid_0.y) << 16U);

#line 602
    }

#line 608
    return;
}

