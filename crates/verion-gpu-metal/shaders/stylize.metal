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


#line 41 "shaders/stylize.slang"
float lum_0(float3 c_0)
{

#line 41
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


float smoothstepRust_0(float e0_0, float e1_0, float x_1)
{
    float t_0 = clamp((x_1 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 18
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* pixelStats_0;
    float device* lighting_0;
    uint device* materialIds_0;
    float device* outColor_0;
    float device* normals_0;
    float device* albedoDepth_0;
    float device* uvSdf_0;
    float device* tangents_0;
    uint device* objectIds_0;
    uint device* stylizeHeaders_0;
    uint device* ambientSums_0;
    uint device* stylizeLayers_0;
    float device* stylizeData_0;
    uint device* stylizeTexInfo_0;
    float device* stylizeTexels_0;
    uint device* instances_0;
};


#line 76
float3 rampColor_0(float feather_0, float lightWrap_0, uint count_0, uint dataOff_0, float response_0, KernelContext_0 thread* kernelContext_0)
{
    float _S1 = clamp((response_0 + lightWrap_0) / (1.0f + lightWrap_0), 0.0f, 1.0f);
    uint palOff_0 = dataOff_0 + count_0;

#line 79
    float3 col_0 = float3(kernelContext_0->stylizeData_0[palOff_0], kernelContext_0->stylizeData_0[palOff_0 + 1U], kernelContext_0->stylizeData_0[palOff_0 + 2U]);

#line 79
    uint i_0 = 0U;

    for(;;)
    {

#line 81
        if(i_0 < count_0)
        {
        }
        else
        {

#line 81
            break;
        }
        float t_1 = kernelContext_0->stylizeData_0[dataOff_0 + i_0];
        uint _S2 = i_0 + 1U;

#line 84
        uint po_0 = palOff_0 + _S2 * 3U;
        float3 nextCol_0 = float3(kernelContext_0->stylizeData_0[po_0], kernelContext_0->stylizeData_0[po_0 + 1U], kernelContext_0->stylizeData_0[po_0 + 2U]);

#line 85
        float w_0;
        if(feather_0 > 0.0f)
        {

#line 86
            float _S3 = 0.5f * feather_0;

#line 86
            w_0 = smoothstepRust_0(t_1 - _S3, t_1 + _S3, _S1);

#line 86
        }
        else
        {

#line 86
            if(_S1 >= t_1)
            {

#line 86
                w_0 = 1.0f;

#line 86
            }
            else
            {

#line 86
                w_0 = 0.0f;

#line 86
            }

#line 86
        }
        float3 _S4 = col_0 + (nextCol_0 - col_0) * float3(w_0) ;

#line 81
        col_0 = _S4;

#line 81
        i_0 = _S2;

#line 81
    }

#line 89
    return col_0;
}


#line 43
float fmod6_0(float x_2)
{

#line 43
    return x_2 - 6.0f * floor(x_2 / 6.0f);
}


#line 51
float3 gradeColor_0(float3 c_1, float hueShift_0, float saturation_0, float value_0)
{
    float _S5 = c_1.x;

#line 53
    float _S6 = c_1.y;

#line 53
    float _S7 = c_1.z;

#line 53
    float _S8 = max(_S5, max(_S6, _S7));
    if(_S8 <= 0.0f)
    {

#line 55
        return c_1;
    }
    float chroma_0 = _S8 - min(_S5, min(_S6, _S7));
    float s_0 = chroma_0 / _S8;

#line 58
    float h_0;

    if(chroma_0 > 0.0f)
    {
        if(_S8 == _S5)
        {

#line 62
            h_0 = fmod6_0((_S6 - _S7) / chroma_0);

#line 62
        }
        else
        {

#line 64
            if(_S8 == _S6)
            {

#line 64
                h_0 = (_S7 - _S5) / chroma_0 + 2.0f;

#line 64
            }
            else
            {

#line 64
                h_0 = (_S5 - _S6) / chroma_0 + 4.0f;

#line 64
            }

#line 62
        }

#line 60
    }
    else
    {

#line 60
        h_0 = 0.0f;

#line 60
    }

#line 69
    float h_1 = fmod6_0(h_0 + hueShift_0 / 60.0f);


    float3 k_0 = float3(fmod6_0(5.0f + h_1), fmod6_0(3.0f + h_1), fmod6_0(1.0f + h_1));
    return float3((_S8 * value_0))  * (float3(1.0f)  - float3(min(s_0 * saturation_0, 1.0f))  * clamp(min(k_0, float3(4.0f)  - k_0), float3(0.0f) , float3(1.0f) ));
}


#line 92
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_1)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_1->stylizeTexInfo_0[ti_0];
    uint w_1 = kernelContext_1->stylizeTexInfo_0[ti_0 + 1U];
    uint h_2 = kernelContext_1->stylizeTexInfo_0[ti_0 + 2U];
    uint _S9 = w_1 - 1U;

#line 98
    float x_3 = clamp(u_0 * float(w_1) - 0.5f, 0.0f, float(_S9));
    uint _S10 = h_2 - 1U;

#line 99
    float y_0 = clamp(v_0 * float(h_2) - 0.5f, 0.0f, float(_S10));
    uint x0_0 = uint(x_3);
    uint y0_0 = uint(y_0);
    uint _S11 = min(x0_0 + 1U, _S9);



    uint _S12 = off_0 + y0_0 * w_1;

#line 106
    uint o00_0 = 3U * (_S12 + x0_0);
    uint o10_0 = 3U * (_S12 + _S11);
    uint _S13 = off_0 + min(y0_0 + 1U, _S10) * w_1;

#line 108
    uint o01_0 = 3U * (_S13 + x0_0);
    uint o11_0 = 3U * (_S13 + _S11);

#line 114
    float3 _S14 = float3((x_3 - float(x0_0))) ;

#line 114
    return mix(mix(float3(kernelContext_1->stylizeTexels_0[o00_0], kernelContext_1->stylizeTexels_0[o00_0 + 1U], kernelContext_1->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o10_0], kernelContext_1->stylizeTexels_0[o10_0 + 1U], kernelContext_1->stylizeTexels_0[o10_0 + 2U]), _S14), mix(float3(kernelContext_1->stylizeTexels_0[o01_0], kernelContext_1->stylizeTexels_0[o01_0 + 1U], kernelContext_1->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o11_0], kernelContext_1->stylizeTexels_0[o11_0 + 1U], kernelContext_1->stylizeTexels_0[o11_0 + 2U]), _S14), float3((y_0 - float(y0_0))) );
}



[[kernel]] void stylize(uint3 tid_0 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* pixelStats_1 [[buffer(2)]], float device* lighting_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], float device* outColor_1 [[buffer(12)]], float device* normals_1 [[buffer(3)]], float device* albedoDepth_1 [[buffer(4)]], float device* uvSdf_1 [[buffer(15)]], float device* tangents_1 [[buffer(16)]], uint device* objectIds_1 [[buffer(13)]], uint device* stylizeHeaders_1 [[buffer(6)]], uint device* ambientSums_1 [[buffer(11)]], uint device* stylizeLayers_1 [[buffer(7)]], float device* stylizeData_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(9)]], float device* stylizeTexels_1 [[buffer(10)]], uint device* instances_1 [[buffer(14)]])
{

#line 119
    float reflectionKept_0;

#line 119
    thread KernelContext_0 kernelContext_2;

#line 119
    (&kernelContext_2)->stylizeParams_0 = stylizeParams_1;

#line 119
    (&kernelContext_2)->pixelStats_0 = pixelStats_1;

#line 119
    (&kernelContext_2)->lighting_0 = lighting_1;

#line 119
    (&kernelContext_2)->materialIds_0 = materialIds_1;

#line 119
    (&kernelContext_2)->outColor_0 = outColor_1;

#line 119
    (&kernelContext_2)->normals_0 = normals_1;

#line 119
    (&kernelContext_2)->albedoDepth_0 = albedoDepth_1;

#line 119
    (&kernelContext_2)->uvSdf_0 = uvSdf_1;

#line 119
    (&kernelContext_2)->tangents_0 = tangents_1;

#line 119
    (&kernelContext_2)->objectIds_0 = objectIds_1;

#line 119
    (&kernelContext_2)->stylizeHeaders_0 = stylizeHeaders_1;

#line 119
    (&kernelContext_2)->ambientSums_0 = ambientSums_1;

#line 119
    (&kernelContext_2)->stylizeLayers_0 = stylizeLayers_1;

#line 119
    (&kernelContext_2)->stylizeData_0 = stylizeData_1;

#line 119
    (&kernelContext_2)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 119
    (&kernelContext_2)->stylizeTexels_0 = stylizeTexels_1;

#line 119
    (&kernelContext_2)->instances_0 = instances_1;

    uint w_2 = stylizeParams_1[int(0)];
    uint h_3 = stylizeParams_1[int(1)];
    uint _S15 = tid_0.x;

#line 123
    bool hasInput_0;

#line 123
    if(_S15 >= w_2)
    {

#line 123
        hasInput_0 = true;

#line 123
    }
    else
    {

#line 123
        hasInput_0 = (tid_0.y) >= h_3;

#line 123
    }

#line 123
    if(hasInput_0)
    {

#line 124
        return;
    }

#line 125
    uint _S16 = tid_0.y;

#line 125
    uint pixel_0 = _S16 * w_2 + _S15;
    uint lo_0 = pixel_0 * 65U;

#line 126
    float invS_0;


    if((&kernelContext_2)->stylizeParams_0[int(3)] != 0U)
    {

#line 129
        invS_0 = 1.0f / max((&kernelContext_2)->pixelStats_0[3U * pixel_0], 1.0f);

#line 129
    }
    else
    {

#line 129
        invS_0 = 1.0f / float(max((&kernelContext_2)->stylizeParams_0[int(2)], 1U));

#line 129
    }


    float3 directDiffuse_0 = float3((&kernelContext_2)->lighting_0[lo_0], (&kernelContext_2)->lighting_0[lo_0 + 1U], (&kernelContext_2)->lighting_0[lo_0 + 2U]) * float3(invS_0) ;
    float3 indirectDiffuse_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 3U], (&kernelContext_2)->lighting_0[lo_0 + 4U], (&kernelContext_2)->lighting_0[lo_0 + 5U]) * float3(invS_0) ;
    float3 physSpecular_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 6U], (&kernelContext_2)->lighting_0[lo_0 + 7U], (&kernelContext_2)->lighting_0[lo_0 + 8U]) * float3(invS_0) ;
    float3 transmission_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 9U], (&kernelContext_2)->lighting_0[lo_0 + 10U], (&kernelContext_2)->lighting_0[lo_0 + 11U]) * float3(invS_0) ;
    float3 emission_0 = float3((&kernelContext_2)->lighting_0[lo_0 + 12U], (&kernelContext_2)->lighting_0[lo_0 + 13U], (&kernelContext_2)->lighting_0[lo_0 + 14U]) * float3(invS_0) ;

    uint matId_0 = (&kernelContext_2)->materialIds_0[pixel_0];
    if(matId_0 == 0U)
    {

#line 139
        hasInput_0 = true;

#line 139
    }
    else
    {

#line 139
        hasInput_0 = matId_0 > ((&kernelContext_2)->stylizeParams_0)[int(21)];

#line 139
    }

#line 139
    if(hasInput_0)
    {
        float3 sum_0 = directDiffuse_0 + indirectDiffuse_0 + physSpecular_0 + transmission_0 + emission_0;
        uint _S17 = 3U * pixel_0;

#line 142
        *((&kernelContext_2)->outColor_0+_S17) = sum_0.x;
        *((&kernelContext_2)->outColor_0+(_S17 + 1U)) = sum_0.y;
        *((&kernelContext_2)->outColor_0+(_S17 + 2U)) = sum_0.z;
        return;
    }

    uint _S18 = 3U * pixel_0;

#line 148
    float _S19 = (&kernelContext_2)->normals_0[_S18];

#line 148
    uint _S20 = _S18 + 1U;

#line 148
    float _S21 = (&kernelContext_2)->normals_0[_S20];

#line 148
    uint _S22 = _S18 + 2U;

#line 148
    float3 n_0 = float3(_S19, _S21, (&kernelContext_2)->normals_0[_S22]);
    uint _S23 = 4U * pixel_0;

#line 149
    float3 albedo_0 = float3((&kernelContext_2)->albedoDepth_0[_S23], (&kernelContext_2)->albedoDepth_0[_S23 + 1U], (&kernelContext_2)->albedoDepth_0[_S23 + 2U]);
    float _S24 = (&kernelContext_2)->uvSdf_0[_S18];

#line 150
    float _S25 = (&kernelContext_2)->uvSdf_0[_S20];
    float _S26 = (&kernelContext_2)->uvSdf_0[_S22];
    float3 _S27 = float3((&kernelContext_2)->tangents_0[_S18], (&kernelContext_2)->tangents_0[_S20], (&kernelContext_2)->tangents_0[_S22]);
    uint _S28 = (&kernelContext_2)->objectIds_0[pixel_0];

    float tFov_0 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(4)])));
    float _S29 = float(w_2);

#line 156
    float _S30 = float(h_3);
    float3 dv_0 = float3((2.0f * (float(_S15) + 0.5f) / _S29 - 1.0f + (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(5)])))) * (_S29 / _S30) * tFov_0, (1.0f - 2.0f * (float(_S16) + 0.5f) / _S30 + (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(6)])))) * tFov_0, -1.0f);

#line 163
    float _S31 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(7)])));

#line 163
    float _S32 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(8)])));
    float _S33 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(10)])));

#line 164
    float _S34 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(11)])));
    float _S35 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(13)])));

#line 165
    float _S36 = (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(14)])));
    float3 _S37 = - float3(dot(float3(_S31, _S32, (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(9)])))), dv_0), dot(float3(_S33, _S34, (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(12)])))), dv_0), dot(float3(_S35, _S36, (as_type<float>(((&kernelContext_2)->stylizeParams_0[int(15)])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;
    float3 camRight_0 = float3(_S31, _S33, _S35);

    float _S38 = dot(n_0, camRight_0);

#line 169
    float _S39 = dot(n_0, float3(_S32, _S34, _S36));

    thread array<float3, int(4)> lightU_0;
    thread array<float, int(4)> lightResp_0;
    thread array<float3, int(4)> lightS_0;
    thread array<float3, int(4)> lightDir_0;
    thread array<float, int(4)> lightLit_0;

#line 175
    uint s_1 = 0U;
    for(;;)
    {

#line 176
        if(s_1 < 4U)
        {
        }
        else
        {

#line 176
            break;
        }
        uint so_0 = lo_0 + 17U + 12U * s_1;
        lightU_0[s_1] = float3((&kernelContext_2)->lighting_0[so_0], (&kernelContext_2)->lighting_0[so_0 + 1U], (&kernelContext_2)->lighting_0[so_0 + 2U]) * float3(invS_0) ;
        float lu_0 = (&kernelContext_2)->lighting_0[so_0 + 3U];

#line 180
        uint _S40 = s_1;
        if(lu_0 > 0.0f)
        {

#line 181
            reflectionKept_0 = (&kernelContext_2)->lighting_0[so_0 + 4U] / lu_0;

#line 181
        }
        else
        {

#line 181
            reflectionKept_0 = 0.0f;

#line 181
        }

#line 181
        lightResp_0[_S40] = reflectionKept_0;
        uint _S41 = so_0 + 5U;

#line 182
        uint _S42 = so_0 + 6U;

#line 182
        uint _S43 = so_0 + 7U;

#line 182
        lightS_0[s_1] = float3((&kernelContext_2)->lighting_0[_S41], (&kernelContext_2)->lighting_0[_S42], (&kernelContext_2)->lighting_0[_S43]) * float3(invS_0) ;
        float wd_0 = lu_0 + lum_0(float3((&kernelContext_2)->lighting_0[_S41], (&kernelContext_2)->lighting_0[_S42], (&kernelContext_2)->lighting_0[_S43]));
        if(wd_0 > 0.0f)
        {
            lightDir_0[s_1] = float3((&kernelContext_2)->lighting_0[so_0 + 8U], (&kernelContext_2)->lighting_0[so_0 + 9U], (&kernelContext_2)->lighting_0[so_0 + 10U]) / float3(wd_0) ;
            lightLit_0[s_1] = (&kernelContext_2)->lighting_0[so_0 + 11U] / wd_0;

#line 184
        }
        else
        {

#line 191
            lightDir_0[s_1] = float3(0.0f) ;
            lightLit_0[s_1] = 0.0f;

#line 184
        }

#line 176
        s_1 = s_1 + 1U;

#line 176
    }

#line 196
    uint _S44 = matId_0 - 1U;

#line 196
    uint ho_0 = _S44 * 20U;
    float _S45 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0])));
    float _S46 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 2U])));
    float _S47 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>(((&kernelContext_2)->stylizeHeaders_0[ho_0 + 5U])));
    uint _S48 = (&kernelContext_2)->stylizeHeaders_0[ho_0 + 6U];
    uint _S49 = (&kernelContext_2)->stylizeHeaders_0[ho_0 + 7U];

    float3 _S50 = float3(0.0f) ;

#line 205
    float reflectionKept_1;

#line 205
    uint li_0;

#line 205
    float3 ambient_0;

#line 205
    float3 specular_0;
    if(hGi_0 > 0.0f)
    {
        uint _S51 = (&kernelContext_2)->stylizeParams_0[int(21)];

#line 208
        li_0 = 0U;

#line 208
        ambient_0 = _S50;

#line 208
        specular_0 = _S50;


        for(;;)
        {

#line 211
            if(li_0 < 8U)
            {
            }
            else
            {

#line 211
                break;
            }
            uint ab_0 = (li_0 * _S51 + _S44) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 1U]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = specular_0 + float3((as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 3U]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 4U]))), (as_type<float>(((&kernelContext_2)->ambientSums_0[ab_0 + 5U]))));

#line 211
            li_0 = li_0 + 1U;

#line 211
            ambient_0 = sumInd_0;

#line 211
            specular_0 = sumAlb_0;

#line 211
        }

#line 218
        float _S52 = specular_0.x;

#line 218
        if(_S52 > 9.99999997475242708e-07f)
        {

#line 218
            invS_0 = ambient_0.x / _S52;

#line 218
        }
        else
        {

#line 218
            invS_0 = 0.0f;

#line 218
        }
        float _S53 = specular_0.y;

#line 219
        if(_S53 > 9.99999997475242708e-07f)
        {

#line 219
            reflectionKept_0 = ambient_0.y / _S53;

#line 219
        }
        else
        {

#line 219
            reflectionKept_0 = 0.0f;

#line 219
        }
        float _S54 = specular_0.z;

#line 220
        if(_S54 > 9.99999997475242708e-07f)
        {

#line 220
            reflectionKept_1 = ambient_0.z / _S54;

#line 220
        }
        else
        {

#line 220
            reflectionKept_1 = 0.0f;

#line 220
        }

#line 220
        ambient_0 = float3(invS_0, reflectionKept_0, reflectionKept_1);

#line 206
    }
    else
    {

#line 206
        ambient_0 = _S50;

#line 206
    }

#line 225
    float3 _S55 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );

#line 225
    s_1 = 0U;

#line 225
    specular_0 = _S50;

    for(;;)
    {

#line 227
        if(s_1 < 4U)
        {
        }
        else
        {

#line 227
            break;
        }
        float3 specular_1 = specular_0 + lightS_0[s_1] * float3((max(dot(n_0, lightDir_0[s_1]), 0.0f) * lightLit_0[s_1])) ;

#line 227
        s_1 = s_1 + 1U;

#line 227
        specular_0 = specular_1;

#line 227
    }



    float3 specular_2 = clamp(specular_0, _S50, max(physSpecular_0, _S50));
    float3 reflections_0 = physSpecular_0 - specular_2;
    float _S56 = 1.0f - hRefl_0;

#line 233
    float3 diffuse_0 = directDiffuse_0;

#line 233
    li_0 = 0U;

#line 233
    float3 indirect_0 = _S55;

#line 233
    float3 added_0 = _S50;

#line 233
    specular_0 = specular_2;

#line 233
    reflectionKept_0 = _S56;


    for(;;)
    {

#line 236
        if(li_0 < _S49)
        {
        }
        else
        {

#line 236
            break;
        }
        uint lo2_0 = (_S48 + li_0) * 16U;
        uint kind_0 = (&kernelContext_2)->stylizeLayers_0[lo2_0];

#line 239
        float3 indirect_1;

#line 239
        float3 added_1;

#line 239
        float3 diffuse_1;
        if(kind_0 == 0U)
        {
            float _S57 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U])));
            float _S58 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U])));
            uint _S59 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U];
            uint _S60 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U];

#line 245
            s_1 = 0U;

#line 245
            indirect_1 = _S50;

            for(;;)
            {

#line 247
                if(s_1 < 4U)
                {
                }
                else
                {

#line 247
                    break;
                }

#line 247
                uint _S61 = s_1;

#line 247
                float3 _S62 = rampColor_0(_S57, _S58, _S59, _S60, lightResp_0[s_1], &kernelContext_2);
                float3 toon_0 = indirect_1 + lightU_0[_S61] * _S62;

#line 247
                s_1 = s_1 + 1U;

#line 247
                indirect_1 = toon_0;

#line 247
            }

#line 247
            diffuse_1 = mix(diffuse_0, indirect_1, float3(_S45) );

#line 247
            indirect_1 = indirect_0;

#line 247
            added_1 = added_0;

#line 247
            reflectionKept_1 = reflectionKept_0;

#line 240
        }
        else
        {

#line 240
            float3 specular_3;

#line 251
            if(kind_0 == 1U)
            {

                float full_0 = lum_0(lightU_0[int(0)] + lightU_0[int(1)] + lightU_0[int(2)] + lightU_0[int(3)]);
                if(full_0 > 9.99999997475242708e-07f)
                {

#line 255
                    invS_0 = clamp(1.0f - lum_0(diffuse_0) / full_0, 0.0f, 1.0f);

#line 255
                }
                else
                {

#line 255
                    invS_0 = 0.0f;

#line 255
                }


                float3 _S63 = float3((invS_0 * _S47)) ;
                float3 _S64 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U])))), _S63);

#line 259
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U])))), _S63);

#line 259
                indirect_1 = _S64;

#line 259
                added_1 = added_0;

#line 259
                specular_3 = specular_0;

#line 259
                reflectionKept_1 = reflectionKept_0;

#line 251
            }
            else
            {

#line 251
                float totalW_0;

#line 251
                float lit_0;

#line 261
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U])));
                    float _S65 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 7U])));
                    if(rimStrength_0 > 0.0f)
                    {

#line 268
                        hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 268
                    }
                    else
                    {

#line 268
                        hasInput_0 = false;

#line 268
                    }

#line 268
                    if(hasInput_0)
                    {
                        float x_4 = 1.0f - max(dot(n_0, _S37), 0.0f);
                        float edge_0 = 1.0f - rimWidth_0;
                        if(rimFeather_0 > 0.0f)
                        {

#line 272
                            float _S66 = 0.5f * rimFeather_0;

#line 272
                            reflectionKept_1 = smoothstepRust_0(edge_0 - _S66, edge_0 + _S66, x_4);

#line 272
                        }
                        else
                        {

#line 272
                            if(x_4 >= edge_0)
                            {

#line 272
                                invS_0 = 1.0f;

#line 272
                            }
                            else
                            {

#line 272
                                invS_0 = 0.0f;

#line 272
                            }

#line 272
                            reflectionKept_1 = invS_0;

#line 272
                        }

#line 272
                        s_1 = 0U;

#line 272
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 274
                            if(s_1 < 4U)
                            {
                            }
                            else
                            {

#line 274
                                break;
                            }

#line 275
                            float totalW_1 = totalW_0 + (lum_0(lightU_0[s_1]) + lum_0(lightS_0[s_1]));

#line 274
                            s_1 = s_1 + 1U;

#line 274
                            totalW_0 = totalW_1;

#line 274
                        }

                        if(totalW_0 > 0.0f)
                        {

#line 276
                            uint s_2 = 0U;

#line 276
                            lit_0 = 0.0f;


                            for(;;)
                            {

#line 279
                                if(s_2 < 4U)
                                {
                                }
                                else
                                {

#line 279
                                    break;
                                }



                                float lit_1 = lit_0 + (lum_0(lightU_0[s_2]) + lum_0(lightS_0[s_2])) / totalW_0 * (1.0f + (clamp(dot(n_0, lightDir_0[s_2]), 0.0f, 1.0f) - 1.0f) * _S65) * lightLit_0[s_2];

#line 279
                                s_2 = s_2 + 1U;

#line 279
                                lit_0 = lit_1;

#line 279
                            }

#line 279
                            indirect_1 = added_0 + rimCol_0 * float3((rimStrength_0 * reflectionKept_1 * lit_0)) ;

#line 276
                        }
                        else
                        {

#line 276
                            indirect_1 = added_0;

#line 276
                        }

#line 268
                    }
                    else
                    {

#line 268
                        indirect_1 = added_0;

#line 268
                    }

#line 234
                    float3 _S67 = indirect_1;

#line 234
                    diffuse_1 = diffuse_0;

#line 234
                    indirect_1 = indirect_0;

#line 234
                    added_1 = _S67;

#line 234
                    specular_3 = specular_0;

#line 234
                    reflectionKept_1 = reflectionKept_0;

#line 261
                }
                else
                {

#line 290
                    if(kind_0 == 3U)
                    {
                        uint texSlot_1 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U])));

#line 296
                            float3 _S68 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * _S38, 0.5f - 0.5f * _S39, &kernelContext_2);

#line 296
                            float3 _S69 = float3(1.0f) ;



                            float _S70 = 1.0f - mcStrength_0;

#line 300
                            float3 _S71 = float3(_S70) ;

#line 300
                            float3 indirect_2 = indirect_0 * _S71;
                            float3 specular_4 = specular_0 * _S71;
                            float reflectionKept_2 = reflectionKept_0 * _S70;

#line 302
                            diffuse_1 = mix(diffuse_0, _S68 * (_S69 + (albedo_0 - _S69) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

#line 302
                            indirect_1 = indirect_2;

#line 302
                            added_1 = specular_4;

#line 302
                            reflectionKept_1 = reflectionKept_2;

#line 293
                        }
                        else
                        {

#line 293
                            diffuse_1 = diffuse_0;

#line 293
                            indirect_1 = indirect_0;

#line 293
                            added_1 = specular_0;

#line 293
                            reflectionKept_1 = reflectionKept_0;

#line 293
                        }

#line 290
                    }
                    else
                    {

#line 290
                        bool _S72;

#line 290
                        bool _S73;

#line 290
                        bool rightSide_0;

#line 305
                        if(kind_0 == 4U)
                        {
                            uint _S74 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U];
                            uint _S75 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U])));
                            float _S76 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U])));
                            float _S77 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S78 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 10U];

                            if(spStrength_0 > 0.0f)
                            {

#line 316
                                hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 316
                            }
                            else
                            {

#line 316
                                hasInput_0 = false;

#line 316
                            }

#line 316
                            if(hasInput_0)
                            {
                                if((dot(camRight_0, camRight_0)) > 0.5f)
                                {

#line 318
                                    indirect_1 = camRight_0;

#line 318
                                }
                                else
                                {

#line 318
                                    indirect_1 = float3(1.0f, 0.0f, 0.0f);

#line 318
                                }
                                float3 tx_0 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(_S19)) < 0.89999997615814209f)
                                    {

#line 322
                                        added_1 = float3(1.0f, 0.0f, 0.0f);

#line 322
                                    }
                                    else
                                    {

#line 322
                                        added_1 = float3(0.0f, 1.0f, 0.0f);

#line 322
                                    }

#line 322
                                    added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 320
                                }
                                else
                                {

#line 320
                                    added_1 = tx_0;

#line 320
                                }

#line 325
                                float3 tx_1 = normalize(added_1);
                                float3 _S79 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S80 = sin(rad_0);
                                float _S81 = cos(rad_0);

#line 329
                                s_1 = 0U;

#line 329
                                diffuse_1 = _S50;

                                for(;;)
                                {

#line 331
                                    if(s_1 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 331
                                        break;
                                    }
                                    float3 hv_0 = lightDir_0[s_1] + _S37;
                                    float len2_0 = dot(hv_0, hv_0);
                                    if((lum_0(lightS_0[s_1])) < 9.99999997475242708e-07f)
                                    {

#line 335
                                        _S72 = true;

#line 335
                                    }
                                    else
                                    {

#line 335
                                        _S72 = len2_0 < 9.99999993922529029e-09f;

#line 335
                                    }

#line 335
                                    if(_S72)
                                    {

#line 336
                                        s_1 = s_1 + 1U;

#line 331
                                        continue;
                                    }

#line 337
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_0)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 340
                                        s_1 = s_1 + 1U;

#line 331
                                        continue;
                                    }

#line 341
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S79);
                                    if(_S74 == 2U)
                                    {
                                        if(_S75 == 0U)
                                        {

#line 346
                                            s_1 = s_1 + 1U;

#line 331
                                            continue;
                                        }

#line 349
                                        float _S82 = max(sqrt(2.0f * _S76), 9.9999997473787516e-05f);
                                        float u_1 = 0.5f + 0.5f * (_S81 * ox_0 + _S80 * oy_0) / _S82;
                                        float v_1 = 0.5f - 0.5f * (- _S80 * ox_0 + _S81 * oy_0) / _S82;
                                        if(u_1 < 0.0f)
                                        {

#line 352
                                            _S73 = true;

#line 352
                                        }
                                        else
                                        {

#line 352
                                            _S73 = u_1 > 1.0f;

#line 352
                                        }

#line 352
                                        if(_S73)
                                        {

#line 352
                                            rightSide_0 = true;

#line 352
                                        }
                                        else
                                        {

#line 352
                                            rightSide_0 = v_1 < 0.0f;

#line 352
                                        }

#line 352
                                        bool _S83;

#line 352
                                        if(rightSide_0)
                                        {

#line 352
                                            _S83 = true;

#line 352
                                        }
                                        else
                                        {

#line 352
                                            _S83 = v_1 > 1.0f;

#line 352
                                        }

#line 352
                                        if(_S83)
                                        {

#line 353
                                            s_1 = s_1 + 1U;

#line 331
                                            continue;
                                        }

#line 331
                                        float3 _S84 = bilinearTex_0(_S75, u_1, v_1, &kernelContext_2);

#line 331
                                        diffuse_1 = diffuse_1 + _S84 * float3(lightLit_0[s_1]) ;

#line 355
                                        s_1 = s_1 + 1U;

#line 331
                                        continue;
                                    }

#line 358
                                    if(_S74 == 0U)
                                    {

#line 358
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 358
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S75)));
                                        float a_0 = _S81 * ox_0 + _S80 * oy_0;
                                        float b_0 = - _S80 * ox_0 + _S81 * oy_0;

#line 366
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 358
                                    }

#line 370
                                    if(_S78 != 0U)
                                    {
                                        if(_S76 > 0.0f)
                                        {

#line 372
                                            totalW_0 = clamp(1.0f - reflectionKept_1 / _S76, 0.0f, 1.0f);

#line 372
                                        }
                                        else
                                        {

#line 372
                                            if(reflectionKept_1 <= 0.0f)
                                            {

#line 372
                                                invS_0 = 1.0f;

#line 372
                                            }
                                            else
                                            {

#line 372
                                                invS_0 = 0.0f;

#line 372
                                            }

#line 372
                                            totalW_0 = invS_0;

#line 372
                                        }

#line 372
                                        float3 _S85 = rampColor_0((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 12U]))), (&kernelContext_2)->stylizeLayers_0[lo2_0 + 13U], (&kernelContext_2)->stylizeLayers_0[lo2_0 + 14U], totalW_0, &kernelContext_2);

#line 372
                                        specular_3 = _S85;

#line 370
                                    }
                                    else
                                    {


                                        if(_S77 > 0.0f)
                                        {
                                            float _S86 = 0.5f * _S77;

#line 377
                                            specular_3 = float3((1.0f - smoothstepRust_0(_S76 - _S86, _S76 + _S86, reflectionKept_1))) ;

#line 375
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S76)
                                            {

#line 381
                                                invS_0 = 1.0f;

#line 381
                                            }
                                            else
                                            {

#line 381
                                                invS_0 = 0.0f;

#line 381
                                            }

#line 381
                                            specular_3 = float3(invS_0) ;

#line 375
                                        }

#line 370
                                    }

#line 370
                                    diffuse_1 = diffuse_1 + specular_3 * float3(lightLit_0[s_1]) ;

#line 331
                                    s_1 = s_1 + 1U;

#line 331
                                }

#line 331
                                indirect_1 = spCol_0 * float3(spStrength_0)  * diffuse_1;

#line 316
                            }
                            else
                            {

#line 316
                                indirect_1 = _S50;

#line 316
                            }

#line 387
                            float3 _S87 = mix(specular_0, indirect_1, float3(_S46) );

#line 387
                            diffuse_1 = diffuse_0;

#line 387
                            indirect_1 = _S87;

#line 305
                        }
                        else
                        {

#line 389
                            if(kind_0 == 5U)
                            {
                                uint texSlot_2 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U];
                                float3 fwdLoc_0 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U]))));
                                float3 rgtLoc_0 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 7U]))));
                                float3 _S88 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 8U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 9U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 10U]))));
                                float _S89 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 11U])));
                                float _S90 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 12U])));
                                float fsStrength_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 13U])));
                                bool _S91 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 14U] != 0U;
                                bool _S92 = texSlot_2 > 0U;

#line 399
                                if(_S92)
                                {

#line 399
                                    hasInput_0 = true;

#line 399
                                }
                                else
                                {

#line 399
                                    hasInput_0 = _S26 >= 0.0f;

#line 399
                                }
                                if(fsStrength_0 > 0.0f)
                                {

#line 400
                                    _S72 = (dot(n_0, n_0)) >= 0.5f;

#line 400
                                }
                                else
                                {

#line 400
                                    _S72 = false;

#line 400
                                }

#line 400
                                if(_S72)
                                {

#line 400
                                    _S73 = hasInput_0;

#line 400
                                }
                                else
                                {

#line 400
                                    _S73 = false;

#line 400
                                }

#line 400
                                if(_S73)
                                {


                                    if(_S28 > 0U)
                                    {
                                        uint ib_0 = (_S28 - 1U) * 16U + 4U;
                                        float3 m0_0 = float3((as_type<float>(((&kernelContext_2)->instances_0[ib_0]))), (as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 1U]))), (as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 2U]))));
                                        float3 m1_0 = float3((as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 4U]))), (as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 5U]))), (as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 6U]))));
                                        float3 m2_0 = float3((as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 8U]))), (as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 9U]))), (as_type<float>(((&kernelContext_2)->instances_0[ib_0 + 10U]))));

                                        float3 _S93 = float3(dot(m0_0, rgtLoc_0), dot(m1_0, rgtLoc_0), dot(m2_0, rgtLoc_0));

#line 411
                                        indirect_1 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 411
                                        added_1 = _S93;

#line 404
                                    }
                                    else
                                    {

#line 404
                                        indirect_1 = fwdLoc_0;

#line 404
                                        added_1 = rgtLoc_0;

#line 404
                                    }

#line 413
                                    float wfLen2_0 = dot(indirect_1, indirect_1);
                                    if(wfLen2_0 >= 9.999999960041972e-13f)
                                    {
                                        float3 wf_0 = indirect_1 * float3(rsqrt(wfLen2_0)) ;
                                        float3 wr1_0 = added_1 - wf_0 * float3(dot(added_1, wf_0)) ;
                                        float wrLen2_0 = dot(wr1_0, wr1_0);
                                        if(wrLen2_0 >= 9.999999960041972e-13f)
                                        {
                                            float3 _S94 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S95 = _S24 - floor(_S24);
                                            float _S96 = _S25 - floor(_S25);

#line 423
                                            s_1 = 0U;

#line 423
                                            diffuse_1 = _S50;

                                            for(;;)
                                            {

#line 425
                                                if(s_1 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 425
                                                    break;
                                                }
                                                float3 ld_0 = lightDir_0[s_1];
                                                if((dot(lightDir_0[s_1], lightDir_0[s_1])) < 9.99999997475242708e-07f)
                                                {

#line 428
                                                    diffuse_1 = diffuse_1 + lightU_0[s_1] * float3(lightResp_0[s_1]) ;


                                                    s_1 = s_1 + 1U;

#line 425
                                                    continue;
                                                }

#line 433
                                                float lx_0 = dot(ld_0, _S94);
                                                float lz_0 = dot(ld_0, wf_0);
                                                float hlen2_0 = lx_0 * lx_0 + lz_0 * lz_0;
                                                if(hlen2_0 > 9.999999960041972e-13f)
                                                {

#line 436
                                                    reflectionKept_1 = clamp(lz_0 * rsqrt(hlen2_0), -1.0f, 1.0f);

#line 436
                                                }
                                                else
                                                {

#line 436
                                                    reflectionKept_1 = 0.0f;

#line 436
                                                }
                                                if(_S91)
                                                {

#line 437
                                                    rightSide_0 = lx_0 < 0.0f;

#line 437
                                                }
                                                else
                                                {

#line 437
                                                    rightSide_0 = lx_0 >= 0.0f;

#line 437
                                                }
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S90, 0.0f, 1.0f);

                                                if(_S92)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 442
                                                        totalW_0 = _S95;

#line 442
                                                    }
                                                    else
                                                    {

#line 442
                                                        totalW_0 = 1.0f - _S95;

#line 442
                                                    }

#line 442
                                                    float3 _S97 = bilinearTex_0(texSlot_2, totalW_0, _S96, &kernelContext_2);

#line 442
                                                    totalW_0 = _S97.x;

#line 440
                                                }
                                                else
                                                {

#line 447
                                                    float sc_0 = clamp(_S26, 0.0f, 1.0f);
                                                    if(rightSide_0)
                                                    {

#line 448
                                                        invS_0 = sc_0;

#line 448
                                                    }
                                                    else
                                                    {

#line 448
                                                        invS_0 = 1.0f - sc_0;

#line 448
                                                    }

#line 448
                                                    totalW_0 = invS_0;

#line 440
                                                }

#line 451
                                                if(_S89 > 0.0f)
                                                {

#line 451
                                                    float _S98 = 0.5f * _S89;

#line 451
                                                    lit_0 = smoothstepRust_0(thresh_0 - _S98, thresh_0 + _S98, totalW_0);

#line 451
                                                }
                                                else
                                                {

#line 452
                                                    if(totalW_0 >= thresh_0)
                                                    {

#line 452
                                                        invS_0 = 1.0f;

#line 452
                                                    }
                                                    else
                                                    {

#line 452
                                                        invS_0 = 0.0f;

#line 452
                                                    }

#line 452
                                                    lit_0 = invS_0;

#line 451
                                                }

#line 451
                                                diffuse_1 = diffuse_1 + lightU_0[s_1] * (_S88 + (float3(1.0f)  - _S88) * float3((lit_0 * lightLit_0[s_1])) );

#line 425
                                                s_1 = s_1 + 1U;

#line 425
                                            }

#line 425
                                            diffuse_1 = mix(diffuse_0, diffuse_1, float3((_S45 * fsStrength_0)) );

#line 419
                                        }
                                        else
                                        {

#line 419
                                            diffuse_1 = diffuse_0;

#line 419
                                        }

#line 414
                                    }
                                    else
                                    {

#line 414
                                        diffuse_1 = diffuse_0;

#line 414
                                    }

#line 400
                                }
                                else
                                {

#line 400
                                    diffuse_1 = diffuse_0;

#line 400
                                }

#line 400
                                indirect_1 = specular_0;

#line 389
                            }
                            else
                            {

#line 462
                                if(kind_0 == 6U)
                                {
                                    uint shiftTex_0 = (&kernelContext_2)->stylizeLayers_0[lo2_0 + 1U];
                                    float3 _S99 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 4U]))));
                                    float hStr_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 5U])));
                                    float _S100 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 6U])));
                                    float _S101 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 7U])));
                                    float hShift_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 8U])));
                                    float hShiftScale_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 9U])));
                                    float hAngle_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 10U])));
                                    float3 _S102 = float3((as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 12U]))), (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 13U]))));
                                    float secStr_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 14U])));
                                    float secShift_0 = (as_type<float>(((&kernelContext_2)->stylizeLayers_0[lo2_0 + 15U])));

                                    bool _S103 = hStr_0 > 0.0f;

#line 476
                                    if(_S103)
                                    {

#line 476
                                        hasInput_0 = true;

#line 476
                                    }
                                    else
                                    {

#line 476
                                        hasInput_0 = secStr_0 > 0.0f;

#line 476
                                    }

#line 476
                                    if(hasInput_0)
                                    {

#line 476
                                        _S72 = (dot(n_0, n_0)) >= 0.5f;

#line 476
                                    }
                                    else
                                    {

#line 476
                                        _S72 = false;

#line 476
                                    }

#line 476
                                    if(_S72)
                                    {

                                        if((dot(_S27, _S27)) > 0.25f)
                                        {

#line 479
                                            indirect_1 = _S27;

#line 479
                                        }
                                        else
                                        {

#line 480
                                            if((abs(_S21)) < 0.89999997615814209f)
                                            {

#line 480
                                                ambient_0 = float3(0.0f, 1.0f, 0.0f);

#line 480
                                            }
                                            else
                                            {

#line 480
                                                ambient_0 = float3(1.0f, 0.0f, 0.0f);

#line 480
                                            }

#line 480
                                            indirect_1 = ambient_0;

#line 479
                                        }

                                        float3 t_2 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;
                                        if((dot(t_2, t_2)) < 9.99999993922529029e-09f)
                                        {
                                            if((abs(_S19)) < 0.89999997615814209f)
                                            {

#line 484
                                                added_1 = float3(1.0f, 0.0f, 0.0f);

#line 484
                                            }
                                            else
                                            {

#line 484
                                                added_1 = float3(0.0f, 1.0f, 0.0f);

#line 484
                                            }

#line 484
                                            added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 482
                                        }
                                        else
                                        {

#line 482
                                            added_1 = t_2;

#line 482
                                        }

#line 487
                                        float3 t_3 = normalize(added_1);

                                        float rad_1 = radians_0(hAngle_0);
                                        float3 tDir_0 = float3(cos(rad_1))  * t_3 + float3(sin(rad_1))  * cross(n_0, t_3);


                                        if(shiftTex_0 > 0U)
                                        {

#line 493
                                            float3 _S104 = bilinearTex_0(shiftTex_0, _S24 - floor(_S24), _S25 - floor(_S25), &kernelContext_2);

#line 493
                                            reflectionKept_1 = (_S104.x - 0.5f) * hShiftScale_0;

#line 493
                                        }
                                        else
                                        {

#line 493
                                            reflectionKept_1 = 0.0f;

#line 493
                                        }

#line 499
                                        float3 t1v_0 = tDir_0 + n_0 * float3((hShift_0 + reflectionKept_1)) ;
                                        float3 _S105 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S106 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 502
                                        s_1 = 0U;

#line 502
                                        diffuse_1 = _S50;

                                        for(;;)
                                        {

#line 504
                                            if(s_1 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 504
                                                break;
                                            }
                                            float3 hv_1 = lightDir_0[s_1] + _S37;
                                            float len2_1 = dot(hv_1, hv_1);
                                            if((lum_0(lightS_0[s_1])) < 9.99999997475242708e-07f)
                                            {

#line 508
                                                _S73 = true;

#line 508
                                            }
                                            else
                                            {

#line 508
                                                _S73 = len2_1 < 9.99999993922529029e-09f;

#line 508
                                            }

#line 508
                                            if(_S73)
                                            {

#line 509
                                                s_1 = s_1 + 1U;

#line 504
                                                continue;
                                            }

#line 510
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_1)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 512
                                                s_1 = s_1 + 1U;

#line 504
                                                continue;
                                            }

#line 513
                                            if(_S103)
                                            {
                                                float td1_0 = clamp(dot(_S105, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S101 > 0.0f)
                                                {

#line 518
                                                    float _S107 = 0.5f * _S101;

#line 518
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S100 - _S107, _S100 + _S107, x1_0);

#line 518
                                                }
                                                else
                                                {

#line 519
                                                    if(x1_0 <= _S100)
                                                    {

#line 519
                                                        invS_0 = 1.0f;

#line 519
                                                    }
                                                    else
                                                    {

#line 519
                                                        invS_0 = 0.0f;

#line 519
                                                    }

#line 519
                                                    totalW_0 = invS_0;

#line 518
                                                }

#line 518
                                                specular_3 = diffuse_1 + _S99 * float3((hStr_0 * totalW_0 * lightLit_0[s_1])) ;

#line 513
                                            }
                                            else
                                            {

#line 513
                                                specular_3 = diffuse_1;

#line 513
                                            }

#line 513
                                            float3 hairSp_0;

#line 522
                                            if(secStr_0 > 0.0f)
                                            {
                                                float td2_0 = clamp(dot(_S106, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S101 > 0.0f)
                                                {

#line 527
                                                    float _S108 = 0.5f * _S101;

#line 527
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S100 - _S108, _S100 + _S108, x2_0);

#line 527
                                                }
                                                else
                                                {

#line 528
                                                    if(x2_0 <= _S100)
                                                    {

#line 528
                                                        invS_0 = 1.0f;

#line 528
                                                    }
                                                    else
                                                    {

#line 528
                                                        invS_0 = 0.0f;

#line 528
                                                    }

#line 528
                                                    totalW_0 = invS_0;

#line 527
                                                }

#line 527
                                                hairSp_0 = specular_3 + _S102 * float3((secStr_0 * totalW_0 * lightLit_0[s_1])) ;

#line 522
                                            }
                                            else
                                            {

#line 522
                                                hairSp_0 = specular_3;

#line 522
                                            }

#line 522
                                            diffuse_1 = hairSp_0;

#line 504
                                            s_1 = s_1 + 1U;

#line 504
                                        }

#line 476
                                    }
                                    else
                                    {

#line 476
                                        diffuse_1 = _S50;

#line 476
                                    }

#line 476
                                    indirect_1 = mix(specular_0, diffuse_1, float3(_S46) );

#line 462
                                }
                                else
                                {

#line 462
                                    indirect_1 = specular_0;

#line 462
                                }

#line 462
                                diffuse_1 = diffuse_0;

#line 389
                            }

#line 305
                        }

#line 226
                        float3 _S109 = indirect_1;

#line 226
                        indirect_1 = indirect_0;

#line 226
                        added_1 = _S109;

#line 226
                        reflectionKept_1 = reflectionKept_0;

#line 290
                    }

#line 226
                    float3 _S110 = added_1;

#line 226
                    added_1 = added_0;

#line 226
                    specular_3 = _S110;

#line 261
                }

#line 251
            }

#line 251
            specular_0 = specular_3;

#line 240
        }

#line 236
        uint _S111 = li_0 + 1U;

#line 236
        diffuse_0 = diffuse_1;

#line 236
        li_0 = _S111;

#line 236
        indirect_0 = indirect_1;

#line 236
        added_0 = added_1;

#line 236
        reflectionKept_0 = reflectionKept_1;

#line 236
    }

#line 537
    float3 fin_0 = diffuse_0 + indirect_0 + specular_0 + reflections_0 * float3(reflectionKept_0)  + transmission_0 + emission_0 + added_0;
    *((&kernelContext_2)->outColor_0+_S18) = fin_0.x;
    *((&kernelContext_2)->outColor_0+_S20) = fin_0.y;
    *((&kernelContext_2)->outColor_0+_S22) = fin_0.z;
    return;
}

