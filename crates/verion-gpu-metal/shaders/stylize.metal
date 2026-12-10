#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 1368 "core.meta.slang"
float float_getPi_0()
{

#line 1368
    return 3.1415927410125732f;
}


#line 15386 "hlsl.meta.slang"
float radians_0(float x_0)
{

#line 15397
    return x_0 * (float_getPi_0() / 180.0f);
}


#line 34 "shaders/stylize.slang"
float lum_0(float3 c_0)
{

#line 34
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


float smoothstepRust_0(float e0_0, float e1_0, float x_1)
{
    float t_0 = clamp((x_1 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 14
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* pixelStats_0;
    float device* lighting_0;
    uint device* materialIds_0;
    float device* outColor_0;
    float device* normals_0;
    float device* albedoDepth_0;
    uint device* stylizeHeaders_0;
    uint device* ambientSums_0;
    uint device* stylizeLayers_0;
    float device* stylizeData_0;
    uint device* stylizeTexInfo_0;
    float device* stylizeTexels_0;
};


#line 69
float3 rampColor_0(float feather_0, float lightWrap_0, uint count_0, uint dataOff_0, float response_0, KernelContext_0 thread* kernelContext_0)
{
    float _S1 = clamp((response_0 + lightWrap_0) / (1.0f + lightWrap_0), 0.0f, 1.0f);
    uint palOff_0 = dataOff_0 + count_0;

#line 72
    float3 col_0 = float3(kernelContext_0->stylizeData_0[palOff_0], kernelContext_0->stylizeData_0[palOff_0 + 1U], kernelContext_0->stylizeData_0[palOff_0 + 2U]);

#line 72
    uint i_0 = 0U;

    for(;;)
    {

#line 74
        if(i_0 < count_0)
        {
        }
        else
        {

#line 74
            break;
        }
        float t_1 = kernelContext_0->stylizeData_0[dataOff_0 + i_0];
        uint _S2 = i_0 + 1U;

#line 77
        uint po_0 = palOff_0 + _S2 * 3U;
        float3 nextCol_0 = float3(kernelContext_0->stylizeData_0[po_0], kernelContext_0->stylizeData_0[po_0 + 1U], kernelContext_0->stylizeData_0[po_0 + 2U]);

#line 78
        float w_0;
        if(feather_0 > 0.0f)
        {

#line 79
            float _S3 = 0.5f * feather_0;

#line 79
            w_0 = smoothstepRust_0(t_1 - _S3, t_1 + _S3, _S1);

#line 79
        }
        else
        {

#line 79
            if(_S1 >= t_1)
            {

#line 79
                w_0 = 1.0f;

#line 79
            }
            else
            {

#line 79
                w_0 = 0.0f;

#line 79
            }

#line 79
        }
        float3 _S4 = col_0 + (nextCol_0 - col_0) * float3(w_0) ;

#line 74
        col_0 = _S4;

#line 74
        i_0 = _S2;

#line 74
    }

#line 82
    return col_0;
}


#line 36
float fmod6_0(float x_2)
{

#line 36
    return x_2 - 6.0f * floor(x_2 / 6.0f);
}


#line 44
float3 gradeColor_0(float3 c_1, float hueShift_0, float saturation_0, float value_0)
{
    float _S5 = c_1.x;

#line 46
    float _S6 = c_1.y;

#line 46
    float _S7 = c_1.z;

#line 46
    float _S8 = max(_S5, max(_S6, _S7));
    if(_S8 <= 0.0f)
    {

#line 48
        return c_1;
    }
    float chroma_0 = _S8 - min(_S5, min(_S6, _S7));
    float s_0 = chroma_0 / _S8;

#line 51
    float h_0;

    if(chroma_0 > 0.0f)
    {
        if(_S8 == _S5)
        {

#line 55
            h_0 = fmod6_0((_S6 - _S7) / chroma_0);

#line 55
        }
        else
        {

#line 57
            if(_S8 == _S6)
            {

#line 57
                h_0 = (_S7 - _S5) / chroma_0 + 2.0f;

#line 57
            }
            else
            {

#line 57
                h_0 = (_S5 - _S6) / chroma_0 + 4.0f;

#line 57
            }

#line 55
        }

#line 53
    }
    else
    {

#line 53
        h_0 = 0.0f;

#line 53
    }

#line 62
    float h_1 = fmod6_0(h_0 + hueShift_0 / 60.0f);


    float3 k_0 = float3(fmod6_0(5.0f + h_1), fmod6_0(3.0f + h_1), fmod6_0(1.0f + h_1));
    return float3((_S8 * value_0))  * (float3(1.0f)  - float3(min(s_0 * saturation_0, 1.0f))  * clamp(min(k_0, float3(4.0f)  - k_0), float3(0.0f) , float3(1.0f) ));
}


#line 85
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_1)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_1->stylizeTexInfo_0[ti_0];
    uint w_1 = kernelContext_1->stylizeTexInfo_0[ti_0 + 1U];
    uint h_2 = kernelContext_1->stylizeTexInfo_0[ti_0 + 2U];
    uint _S9 = w_1 - 1U;

#line 91
    float x_3 = clamp(u_0 * float(w_1) - 0.5f, 0.0f, float(_S9));
    uint _S10 = h_2 - 1U;

#line 92
    float y_0 = clamp(v_0 * float(h_2) - 0.5f, 0.0f, float(_S10));
    uint x0_0 = uint(x_3);
    uint y0_0 = uint(y_0);
    uint _S11 = min(x0_0 + 1U, _S9);



    uint _S12 = off_0 + y0_0 * w_1;

#line 99
    uint o00_0 = 3U * (_S12 + x0_0);
    uint o10_0 = 3U * (_S12 + _S11);
    uint _S13 = off_0 + min(y0_0 + 1U, _S10) * w_1;

#line 101
    uint o01_0 = 3U * (_S13 + x0_0);
    uint o11_0 = 3U * (_S13 + _S11);

#line 107
    float3 _S14 = float3((x_3 - float(x0_0))) ;

#line 107
    return mix(mix(float3(kernelContext_1->stylizeTexels_0[o00_0], kernelContext_1->stylizeTexels_0[o00_0 + 1U], kernelContext_1->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o10_0], kernelContext_1->stylizeTexels_0[o10_0 + 1U], kernelContext_1->stylizeTexels_0[o10_0 + 2U]), _S14), mix(float3(kernelContext_1->stylizeTexels_0[o01_0], kernelContext_1->stylizeTexels_0[o01_0 + 1U], kernelContext_1->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o11_0], kernelContext_1->stylizeTexels_0[o11_0 + 1U], kernelContext_1->stylizeTexels_0[o11_0 + 2U]), _S14), float3((y_0 - float(y0_0))) );
}



[[kernel]] void stylize(uint3 tid_0 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* pixelStats_1 [[buffer(2)]], float device* lighting_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], float device* outColor_1 [[buffer(12)]], float device* normals_1 [[buffer(3)]], float device* albedoDepth_1 [[buffer(4)]], uint device* stylizeHeaders_1 [[buffer(6)]], uint device* ambientSums_1 [[buffer(11)]], uint device* stylizeLayers_1 [[buffer(7)]], float device* stylizeData_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(9)]], float device* stylizeTexels_1 [[buffer(10)]])
{

#line 112
    float reflectionKept_0;

#line 112
    thread KernelContext_0 kernelContext_2;

#line 112
    (&kernelContext_2)->stylizeParams_0 = stylizeParams_1;

#line 112
    (&kernelContext_2)->pixelStats_0 = pixelStats_1;

#line 112
    (&kernelContext_2)->lighting_0 = lighting_1;

#line 112
    (&kernelContext_2)->materialIds_0 = materialIds_1;

#line 112
    (&kernelContext_2)->outColor_0 = outColor_1;

#line 112
    (&kernelContext_2)->normals_0 = normals_1;

#line 112
    (&kernelContext_2)->albedoDepth_0 = albedoDepth_1;

#line 112
    (&kernelContext_2)->stylizeHeaders_0 = stylizeHeaders_1;

#line 112
    (&kernelContext_2)->ambientSums_0 = ambientSums_1;

#line 112
    (&kernelContext_2)->stylizeLayers_0 = stylizeLayers_1;

#line 112
    (&kernelContext_2)->stylizeData_0 = stylizeData_1;

#line 112
    (&kernelContext_2)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 112
    (&kernelContext_2)->stylizeTexels_0 = stylizeTexels_1;

    uint w_2 = stylizeParams_1[int(0)];
    uint h_3 = stylizeParams_1[int(1)];
    uint _S15 = tid_0.x;

#line 116
    bool _S16;

#line 116
    if(_S15 >= w_2)
    {

#line 116
        _S16 = true;

#line 116
    }
    else
    {

#line 116
        _S16 = (tid_0.y) >= h_3;

#line 116
    }

#line 116
    if(_S16)
    {

#line 117
        return;
    }

#line 118
    uint _S17 = tid_0.y;

#line 118
    uint pixel_0 = _S17 * w_2 + _S15;
    uint lo_0 = pixel_0 * 65U;

#line 119
    float invS_0;


    if((&kernelContext_2)->stylizeParams_0[int(3)] != 0U)
    {

#line 122
        invS_0 = 1.0f / max((&kernelContext_2)->pixelStats_0[3U * pixel_0], 1.0f);

#line 122
    }
    else
    {

#line 122
        invS_0 = 1.0f / float(max((&kernelContext_2)->stylizeParams_0[int(2)], 1U));

#line 122
    }


    float3 directDiffuse_0 = float3((&kernelContext_2)->lighting_0[lo_0], (&kernelContext_2)->lighting_0[lo_0 + 1U], (&kernelContext_2)->lighting_0[lo_0 + 2U]) * float3(invS_0) ;
    float3 indirectDiffuse_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 3U], (&kernelContext_2)->lighting_0[lo_0 + 4U], (&kernelContext_2)->lighting_0[lo_0 + 5U]) * float3(invS_0) ;
    float3 physSpecular_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 6U], (&kernelContext_2)->lighting_0[lo_0 + 7U], (&kernelContext_2)->lighting_0[lo_0 + 8U]) * float3(invS_0) ;
    float3 transmission_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 9U], (&kernelContext_2)->lighting_0[lo_0 + 10U], (&kernelContext_2)->lighting_0[lo_0 + 11U]) * float3(invS_0) ;
    float3 emission_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 12U], (&kernelContext_2)->lighting_0[lo_0 + 13U], (&kernelContext_2)->lighting_0[lo_0 + 14U]) * float3(invS_0) ;

    uint matId_0 = (&kernelContext_2)->materialIds_0[pixel_0];
    if(matId_0 == 0U)
    {

#line 132
        _S16 = true;

#line 132
    }
    else
    {

#line 132
        _S16 = matId_0 > ((&kernelContext_2)->stylizeParams_0)[int(21)];

#line 132
    }

#line 132
    if(_S16)
    {
        float3 sum_0 = directDiffuse_0 + indirectDiffuse_0 + physSpecular_0 + transmission_0 + emission_0;
        uint _S18 = 3U * pixel_0;

#line 135
        *((&kernelContext_2)->outColor_0+_S18) = sum_0.x;
        *((&kernelContext_2)->outColor_0+(_S18 + 1U)) = sum_0.y;
        *((&kernelContext_2)->outColor_0+(_S18 + 2U)) = sum_0.z;
        return;
    }

    uint _S19 = 3U * pixel_0;

#line 141
    float _S20 = (&kernelContext_2)->normals_0[_S19];

#line 141
    uint _S21 = _S19 + 1U;

#line 141
    uint _S22 = _S19 + 2U;

#line 141
    float3 n_0 = float3(_S20, (&kernelContext_2)->normals_0[_S21], (&kernelContext_2)->normals_0[_S22]);
    uint _S23 = 4U * pixel_0;

#line 142
    float3 albedo_0 = float3((&kernelContext_2)->albedoDepth_0[_S23], (&kernelContext_2)->albedoDepth_0[_S23 + 1U], (&kernelContext_2)->albedoDepth_0[_S23 + 2U]);

    float tFov_0 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(4)])));
    float _S24 = float(w_2);

#line 145
    float _S25 = float(h_3);
    float3 dv_0 = float3((2.0f * (float(_S15) + 0.5f) / _S24 - 1.0f + (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(5)])))) * (_S24 / _S25) * tFov_0, (1.0f - 2.0f * (float(_S17) + 0.5f) / _S25 + (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(6)])))) * tFov_0, -1.0f);

#line 152
    float _S26 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(7)])));

#line 152
    float _S27 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(8)])));
    float _S28 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(10)])));

#line 153
    float _S29 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(11)])));
    float _S30 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(13)])));

#line 154
    float _S31 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(14)])));
    float3 _S32 = - float3(dot(float3(_S26, _S27, (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(9)])))), dv_0), dot(float3(_S28, _S29, (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(12)])))), dv_0), dot(float3(_S30, _S31, (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(15)])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;
    float3 camRight_0 = float3(_S26, _S28, _S30);

    float _S33 = dot(n_0, camRight_0);

#line 158
    float _S34 = dot(n_0, float3(_S27, _S29, _S31));

    thread array<float3, int(4)> lightU_0;
    thread array<float, int(4)> lightResp_0;
    thread array<float3, int(4)> lightS_0;
    thread array<float3, int(4)> lightDir_0;
    thread array<float, int(4)> lightLit_0;

#line 164
    uint s_1 = 0U;
    for(;;)
    {

#line 165
        if(s_1 < 4U)
        {
        }
        else
        {

#line 165
            break;
        }
        uint so_0 = lo_0 + 17U + 12U * s_1;
        lightU_0[s_1] = float3((&kernelContext_2)->lighting_0[so_0], (&kernelContext_2)->lighting_0[so_0 + 1U], (&kernelContext_2)->lighting_0[so_0 + 2U]) * float3(invS_0) ;
        float lu_0 = (&kernelContext_2)->lighting_0[so_0 + 3U];

#line 169
        uint _S35 = s_1;
        if(lu_0 > 0.0f)
        {

#line 170
            reflectionKept_0 = (&kernelContext_2)->lighting_0[so_0 + 4U] / lu_0;

#line 170
        }
        else
        {

#line 170
            reflectionKept_0 = 0.0f;

#line 170
        }

#line 170
        lightResp_0[_S35] = reflectionKept_0;
        uint _S36 = so_0 + 5U;

#line 171
        uint _S37 = so_0 + 6U;

#line 171
        uint _S38 = so_0 + 7U;

#line 171
        lightS_0[s_1] = float3((&kernelContext_2)->lighting_0[_S36], (&kernelContext_2)->lighting_0[_S37], (&kernelContext_2)->lighting_0[_S38]) * float3(invS_0) ;
        float wd_0 = lu_0 + lum_0(float3((&kernelContext_2)->lighting_0[_S36], (&kernelContext_2)->lighting_0[_S37], (&kernelContext_2)->lighting_0[_S38]));
        if(wd_0 > 0.0f)
        {
            lightDir_0[s_1] = float3((&kernelContext_2)->lighting_0[so_0 + 8U], (&kernelContext_2)->lighting_0[so_0 + 9U], (&kernelContext_2)->lighting_0[so_0 + 10U]) / float3(wd_0) ;
            lightLit_0[s_1] = (&kernelContext_2)->lighting_0[so_0 + 11U] / wd_0;

#line 173
        }
        else
        {

#line 180
            lightDir_0[s_1] = float3(0.0f) ;
            lightLit_0[s_1] = 0.0f;

#line 173
        }

#line 165
        s_1 = s_1 + 1U;

#line 165
    }

#line 185
    uint _S39 = matId_0 - 1U;

#line 185
    uint ho_0 = _S39 * 16U;
    float _S40 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0])));
    float _S41 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 2U])));
    float _S42 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 5U])));
    uint _S43 = (&kernelContext_2)->stylizeHeaders_0[ho_0 + 6U];
    uint _S44 = (&kernelContext_2)->stylizeHeaders_0[ho_0 + 7U];

    float3 _S45 = float3(0.0f) ;

#line 194
    float reflectionKept_1;

#line 194
    uint li_0;

#line 194
    float3 ambient_0;

#line 194
    float3 specular_0;
    if(hGi_0 > 0.0f)
    {
        uint _S46 = (&kernelContext_2)->stylizeParams_0[int(21)];

#line 197
        li_0 = 0U;

#line 197
        ambient_0 = _S45;

#line 197
        specular_0 = _S45;


        for(;;)
        {

#line 200
            if(li_0 < 8U)
            {
            }
            else
            {

#line 200
                break;
            }
            uint ab_0 = (li_0 * _S46 + _S39) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 1U]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = specular_0 + float3((as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 3U]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 4U]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 5U]))));

#line 200
            li_0 = li_0 + 1U;

#line 200
            ambient_0 = sumInd_0;

#line 200
            specular_0 = sumAlb_0;

#line 200
        }

#line 207
        float _S47 = specular_0.x;

#line 207
        if(_S47 > 9.99999997475242708e-07f)
        {

#line 207
            invS_0 = ambient_0.x / _S47;

#line 207
        }
        else
        {

#line 207
            invS_0 = 0.0f;

#line 207
        }
        float _S48 = specular_0.y;

#line 208
        if(_S48 > 9.99999997475242708e-07f)
        {

#line 208
            reflectionKept_0 = ambient_0.y / _S48;

#line 208
        }
        else
        {

#line 208
            reflectionKept_0 = 0.0f;

#line 208
        }
        float _S49 = specular_0.z;

#line 209
        if(_S49 > 9.99999997475242708e-07f)
        {

#line 209
            reflectionKept_1 = ambient_0.z / _S49;

#line 209
        }
        else
        {

#line 209
            reflectionKept_1 = 0.0f;

#line 209
        }

#line 209
        ambient_0 = float3(invS_0, reflectionKept_0, reflectionKept_1);

#line 195
    }
    else
    {

#line 195
        ambient_0 = _S45;

#line 195
    }

#line 214
    float3 _S50 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );

#line 214
    s_1 = 0U;

#line 214
    specular_0 = _S45;

    for(;;)
    {

#line 216
        if(s_1 < 4U)
        {
        }
        else
        {

#line 216
            break;
        }
        float3 specular_1 = specular_0 + lightS_0[s_1] * float3((max(dot(n_0, lightDir_0[s_1]), 0.0f) * lightLit_0[s_1])) ;

#line 216
        s_1 = s_1 + 1U;

#line 216
        specular_0 = specular_1;

#line 216
    }



    float3 specular_2 = clamp(specular_0, _S45, max(physSpecular_0, _S45));
    float3 reflections_0 = physSpecular_0 - specular_2;
    float _S51 = 1.0f - hRefl_0;

#line 222
    float3 diffuse_0 = directDiffuse_0;

#line 222
    li_0 = 0U;

#line 222
    float3 indirect_0 = _S50;

#line 222
    float3 added_0 = _S45;

#line 222
    specular_0 = specular_2;

#line 222
    reflectionKept_0 = _S51;


    for(;;)
    {

#line 225
        if(li_0 < _S44)
        {
        }
        else
        {

#line 225
            break;
        }
        uint lo2_0 = (_S43 + li_0) * 16U;
        uint kind_0 = (&kernelContext_2)->stylizeLayers_0[lo2_0];

#line 228
        float3 diffuse_1;

#line 228
        float3 indirect_1;

#line 228
        float3 added_1;
        if(kind_0 == 0U)
        {
            float _S52 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U])));
            float _S53 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U])));
            uint _S54 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U];
            uint _S55 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U];

#line 234
            s_1 = 0U;

#line 234
            diffuse_1 = _S45;

            for(;;)
            {

#line 236
                if(s_1 < 4U)
                {
                }
                else
                {

#line 236
                    break;
                }

#line 236
                uint _S56 = s_1;

#line 236
                float3 _S57 = rampColor_0(_S52, _S53, _S54, _S55, lightResp_0[s_1], &kernelContext_2);
                float3 toon_0 = diffuse_1 + lightU_0[_S56] * _S57;

#line 236
                s_1 = s_1 + 1U;

#line 236
                diffuse_1 = toon_0;

#line 236
            }

#line 236
            diffuse_1 = mix(diffuse_0, diffuse_1, float3(_S40) );

#line 236
            indirect_1 = indirect_0;

#line 236
            added_1 = added_0;

#line 236
            reflectionKept_1 = reflectionKept_0;

#line 229
        }
        else
        {

#line 229
            float3 specular_3;

#line 240
            if(kind_0 == 1U)
            {

                float full_0 = lum_0(lightU_0[int(0)] + lightU_0[int(1)] + lightU_0[int(2)] + lightU_0[int(3)]);
                if(full_0 > 9.99999997475242708e-07f)
                {

#line 244
                    invS_0 = clamp(1.0f - lum_0(diffuse_0) / full_0, 0.0f, 1.0f);

#line 244
                }
                else
                {

#line 244
                    invS_0 = 0.0f;

#line 244
                }


                float3 _S58 = float3((invS_0 * _S42)) ;
                float3 _S59 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U])))), _S58);

#line 248
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U])))), _S58);

#line 248
                indirect_1 = _S59;

#line 248
                added_1 = added_0;

#line 248
                specular_3 = specular_0;

#line 248
                reflectionKept_1 = reflectionKept_0;

#line 240
            }
            else
            {

#line 240
                float totalW_0;

#line 250
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U])));
                    float _S60 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 7U])));
                    if(rimStrength_0 > 0.0f)
                    {

#line 257
                        _S16 = (dot(n_0, n_0)) >= 0.5f;

#line 257
                    }
                    else
                    {

#line 257
                        _S16 = false;

#line 257
                    }

#line 257
                    if(_S16)
                    {
                        float x_4 = 1.0f - max(dot(n_0, _S32), 0.0f);
                        float edge_0 = 1.0f - rimWidth_0;
                        if(rimFeather_0 > 0.0f)
                        {

#line 261
                            float _S61 = 0.5f * rimFeather_0;

#line 261
                            reflectionKept_1 = smoothstepRust_0(edge_0 - _S61, edge_0 + _S61, x_4);

#line 261
                        }
                        else
                        {

#line 261
                            if(x_4 >= edge_0)
                            {

#line 261
                                invS_0 = 1.0f;

#line 261
                            }
                            else
                            {

#line 261
                                invS_0 = 0.0f;

#line 261
                            }

#line 261
                            reflectionKept_1 = invS_0;

#line 261
                        }

#line 261
                        s_1 = 0U;

#line 261
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 263
                            if(s_1 < 4U)
                            {
                            }
                            else
                            {

#line 263
                                break;
                            }

#line 264
                            float totalW_1 = totalW_0 + (lum_0(lightU_0[s_1]) + lum_0(lightS_0[s_1]));

#line 263
                            s_1 = s_1 + 1U;

#line 263
                            totalW_0 = totalW_1;

#line 263
                        }

                        if(totalW_0 > 0.0f)
                        {

#line 265
                            uint s_2 = 0U;

#line 265
                            float lit_0 = 0.0f;


                            for(;;)
                            {

#line 268
                                if(s_2 < 4U)
                                {
                                }
                                else
                                {

#line 268
                                    break;
                                }



                                float lit_1 = lit_0 + (lum_0(lightU_0[s_2]) + lum_0(lightS_0[s_2])) / totalW_0 * (1.0f + (clamp(dot(n_0, lightDir_0[s_2]), 0.0f, 1.0f) - 1.0f) * _S60) * lightLit_0[s_2];

#line 268
                                s_2 = s_2 + 1U;

#line 268
                                lit_0 = lit_1;

#line 268
                            }

#line 268
                            diffuse_1 = added_0 + rimCol_0 * float3((rimStrength_0 * reflectionKept_1 * lit_0)) ;

#line 265
                        }
                        else
                        {

#line 265
                            diffuse_1 = added_0;

#line 265
                        }

#line 257
                    }
                    else
                    {

#line 257
                        diffuse_1 = added_0;

#line 257
                    }

#line 223
                    float3 _S62 = diffuse_1;

#line 223
                    diffuse_1 = diffuse_0;

#line 223
                    indirect_1 = indirect_0;

#line 223
                    added_1 = _S62;

#line 223
                    specular_3 = specular_0;

#line 223
                    reflectionKept_1 = reflectionKept_0;

#line 250
                }
                else
                {

#line 279
                    if(kind_0 == 3U)
                    {
                        uint texSlot_1 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U])));

#line 285
                            float3 _S63 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * _S33, 0.5f - 0.5f * _S34, &kernelContext_2);

#line 285
                            float3 _S64 = float3(1.0f) ;



                            float _S65 = 1.0f - mcStrength_0;

#line 289
                            float3 _S66 = float3(_S65) ;

#line 289
                            float3 indirect_2 = indirect_0 * _S66;
                            float3 specular_4 = specular_0 * _S66;
                            float reflectionKept_2 = reflectionKept_0 * _S65;

#line 291
                            diffuse_1 = mix(diffuse_0, _S63 * (_S64 + (albedo_0 - _S64) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

#line 291
                            indirect_1 = indirect_2;

#line 291
                            added_1 = specular_4;

#line 291
                            reflectionKept_1 = reflectionKept_2;

#line 282
                        }
                        else
                        {

#line 282
                            diffuse_1 = diffuse_0;

#line 282
                            indirect_1 = indirect_0;

#line 282
                            added_1 = specular_0;

#line 282
                            reflectionKept_1 = reflectionKept_0;

#line 282
                        }

#line 279
                    }
                    else
                    {

#line 294
                        if(kind_0 == 4U)
                        {
                            uint _S67 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U];
                            uint _S68 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U])));
                            float _S69 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U])));
                            float _S70 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S71 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 10U];

                            if(spStrength_0 > 0.0f)
                            {

#line 305
                                _S16 = (dot(n_0, n_0)) >= 0.5f;

#line 305
                            }
                            else
                            {

#line 305
                                _S16 = false;

#line 305
                            }

#line 305
                            if(_S16)
                            {
                                if((dot(camRight_0, camRight_0)) > 0.5f)
                                {

#line 307
                                    diffuse_1 = camRight_0;

#line 307
                                }
                                else
                                {

#line 307
                                    diffuse_1 = float3(1.0f, 0.0f, 0.0f);

#line 307
                                }
                                float3 tx_0 = diffuse_1 - n_0 * float3(dot(diffuse_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(_S20)) < 0.89999997615814209f)
                                    {

#line 311
                                        indirect_1 = float3(1.0f, 0.0f, 0.0f);

#line 311
                                    }
                                    else
                                    {

#line 311
                                        indirect_1 = float3(0.0f, 1.0f, 0.0f);

#line 311
                                    }

#line 311
                                    indirect_1 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;

#line 309
                                }
                                else
                                {

#line 309
                                    indirect_1 = tx_0;

#line 309
                                }

#line 314
                                float3 tx_1 = normalize(indirect_1);
                                float3 _S72 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S73 = sin(rad_0);
                                float _S74 = cos(rad_0);

#line 318
                                s_1 = 0U;

#line 318
                                added_1 = _S45;

                                for(;;)
                                {

#line 320
                                    if(s_1 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 320
                                        break;
                                    }
                                    float3 hv_0 = lightDir_0[s_1] + _S32;
                                    float len2_0 = dot(hv_0, hv_0);

#line 323
                                    bool _S75;
                                    if((lum_0(lightS_0[s_1])) < 9.99999997475242708e-07f)
                                    {

#line 324
                                        _S75 = true;

#line 324
                                    }
                                    else
                                    {

#line 324
                                        _S75 = len2_0 < 9.99999993922529029e-09f;

#line 324
                                    }

#line 324
                                    if(_S75)
                                    {

#line 325
                                        s_1 = s_1 + 1U;

#line 320
                                        continue;
                                    }

#line 326
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_0)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 329
                                        s_1 = s_1 + 1U;

#line 320
                                        continue;
                                    }

#line 330
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S72);
                                    if(_S67 == 2U)
                                    {
                                        if(_S68 == 0U)
                                        {

#line 335
                                            s_1 = s_1 + 1U;

#line 320
                                            continue;
                                        }

#line 338
                                        float _S76 = max(sqrt(2.0f * _S69), 9.9999997473787516e-05f);
                                        float u_1 = 0.5f + 0.5f * (_S74 * ox_0 + _S73 * oy_0) / _S76;
                                        float v_1 = 0.5f - 0.5f * (- _S73 * ox_0 + _S74 * oy_0) / _S76;

#line 340
                                        bool _S77;
                                        if(u_1 < 0.0f)
                                        {

#line 341
                                            _S77 = true;

#line 341
                                        }
                                        else
                                        {

#line 341
                                            _S77 = u_1 > 1.0f;

#line 341
                                        }

#line 341
                                        bool _S78;

#line 341
                                        if(_S77)
                                        {

#line 341
                                            _S78 = true;

#line 341
                                        }
                                        else
                                        {

#line 341
                                            _S78 = v_1 < 0.0f;

#line 341
                                        }

#line 341
                                        bool _S79;

#line 341
                                        if(_S78)
                                        {

#line 341
                                            _S79 = true;

#line 341
                                        }
                                        else
                                        {

#line 341
                                            _S79 = v_1 > 1.0f;

#line 341
                                        }

#line 341
                                        if(_S79)
                                        {

#line 342
                                            s_1 = s_1 + 1U;

#line 320
                                            continue;
                                        }

#line 320
                                        float3 _S80 = bilinearTex_0(_S68, u_1, v_1, &kernelContext_2);

#line 320
                                        added_1 = added_1 + _S80 * float3(lightLit_0[s_1]) ;

#line 344
                                        s_1 = s_1 + 1U;

#line 320
                                        continue;
                                    }

#line 347
                                    if(_S67 == 0U)
                                    {

#line 347
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 347
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S68)));
                                        float a_0 = _S74 * ox_0 + _S73 * oy_0;
                                        float b_0 = - _S73 * ox_0 + _S74 * oy_0;

#line 355
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 347
                                    }

#line 359
                                    if(_S71 != 0U)
                                    {
                                        if(_S69 > 0.0f)
                                        {

#line 361
                                            totalW_0 = clamp(1.0f - reflectionKept_1 / _S69, 0.0f, 1.0f);

#line 361
                                        }
                                        else
                                        {

#line 361
                                            if(reflectionKept_1 <= 0.0f)
                                            {

#line 361
                                                invS_0 = 1.0f;

#line 361
                                            }
                                            else
                                            {

#line 361
                                                invS_0 = 0.0f;

#line 361
                                            }

#line 361
                                            totalW_0 = invS_0;

#line 361
                                        }

#line 361
                                        float3 _S81 = rampColor_0((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 12U]))), (&kernelContext_2)->stylizeLayers_0[lo2_0 + 13U], (&kernelContext_2)->stylizeLayers_0[lo2_0 + 14U], totalW_0, &kernelContext_2);

#line 361
                                        specular_3 = _S81;

#line 359
                                    }
                                    else
                                    {


                                        if(_S70 > 0.0f)
                                        {
                                            float _S82 = 0.5f * _S70;

#line 366
                                            specular_3 = float3((1.0f - smoothstepRust_0(_S69 - _S82, _S69 + _S82, reflectionKept_1))) ;

#line 364
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S69)
                                            {

#line 370
                                                invS_0 = 1.0f;

#line 370
                                            }
                                            else
                                            {

#line 370
                                                invS_0 = 0.0f;

#line 370
                                            }

#line 370
                                            specular_3 = float3(invS_0) ;

#line 364
                                        }

#line 359
                                    }

#line 359
                                    added_1 = added_1 + specular_3 * float3(lightLit_0[s_1]) ;

#line 320
                                    s_1 = s_1 + 1U;

#line 320
                                }

#line 320
                                diffuse_1 = spCol_0 * float3(spStrength_0)  * added_1;

#line 305
                            }
                            else
                            {

#line 305
                                diffuse_1 = _S45;

#line 305
                            }

#line 305
                            diffuse_1 = mix(specular_0, diffuse_1, float3(_S41) );

#line 294
                        }
                        else
                        {

#line 294
                            diffuse_1 = specular_0;

#line 294
                        }

#line 215
                        float3 _S83 = diffuse_1;

#line 215
                        diffuse_1 = diffuse_0;

#line 215
                        indirect_1 = indirect_0;

#line 215
                        added_1 = _S83;

#line 215
                        reflectionKept_1 = reflectionKept_0;

#line 279
                    }

#line 215
                    float3 _S84 = added_1;

#line 215
                    added_1 = added_0;

#line 215
                    specular_3 = _S84;

#line 250
                }

#line 240
            }

#line 240
            specular_0 = specular_3;

#line 229
        }

#line 225
        uint _S85 = li_0 + 1U;

#line 225
        diffuse_0 = diffuse_1;

#line 225
        li_0 = _S85;

#line 225
        indirect_0 = indirect_1;

#line 225
        added_0 = added_1;

#line 225
        reflectionKept_0 = reflectionKept_1;

#line 225
    }

#line 380
    float3 fin_0 = diffuse_0 + indirect_0 + specular_0 + reflections_0 * float3(reflectionKept_0)  + transmission_0 + emission_0 + added_0;
    *((&kernelContext_2)->outColor_0+_S19) = fin_0.x;
    *((&kernelContext_2)->outColor_0+_S21) = fin_0.y;
    *((&kernelContext_2)->outColor_0+_S22) = fin_0.z;
    return;
}

