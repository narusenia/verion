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


#line 35 "shaders/include/stylize_core.slang"
float styLum_0(float3 c_0)
{

#line 35
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


float smoothstepRust_0(float e0_0, float e1_0, float x_1)
{
    float t_0 = clamp((x_1 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 20 "shaders/stylize.slang"
struct KernelContext_0
{
    uint device* stylizeParams_0;
    float device* pixelStats_0;
    float device* lighting_0;
    uint device* materialIds_0;
    float device* outColor_0;
    uint device* stylizeHeaders_0;
    float device* normals_0;
    float device* albedoDepth_0;
    uint device* ambientSums_0;
    uint device* stylizeLayers_0;
    float device* stylizeData_0;
    uint device* stylizeTexInfo_0;
    float device* stylizeTexels_0;
    float device* uvSdf_0;
    uint device* objectIds_0;
    uint device* instances_0;
    float device* tangents_0;
};


#line 70 "shaders/include/stylize_core.slang"
float3 rampColor_0(float feather_0, float lightWrap_0, uint count_0, uint dataOff_0, float response_0, KernelContext_0 thread* kernelContext_0)
{
    float _S1 = clamp((response_0 + lightWrap_0) / (1.0f + lightWrap_0), 0.0f, 1.0f);
    uint palOff_0 = dataOff_0 + count_0;

#line 73
    float3 col_0 = float3(kernelContext_0->stylizeData_0[palOff_0], kernelContext_0->stylizeData_0[palOff_0 + 1U], kernelContext_0->stylizeData_0[palOff_0 + 2U]);

#line 73
    uint i_0 = 0U;

    for(;;)
    {

#line 75
        if(i_0 < count_0)
        {
        }
        else
        {

#line 75
            break;
        }
        float t_1 = kernelContext_0->stylizeData_0[dataOff_0 + i_0];
        uint _S2 = i_0 + 1U;

#line 78
        uint po_0 = palOff_0 + _S2 * 3U;
        float3 nextCol_0 = float3(kernelContext_0->stylizeData_0[po_0], kernelContext_0->stylizeData_0[po_0 + 1U], kernelContext_0->stylizeData_0[po_0 + 2U]);

#line 79
        float w_0;
        if(feather_0 > 0.0f)
        {

#line 80
            float _S3 = 0.5f * feather_0;

#line 80
            w_0 = smoothstepRust_0(t_1 - _S3, t_1 + _S3, _S1);

#line 80
        }
        else
        {

#line 80
            if(_S1 >= t_1)
            {

#line 80
                w_0 = 1.0f;

#line 80
            }
            else
            {

#line 80
                w_0 = 0.0f;

#line 80
            }

#line 80
        }
        float3 _S4 = col_0 + (nextCol_0 - col_0) * float3(w_0) ;

#line 75
        col_0 = _S4;

#line 75
        i_0 = _S2;

#line 75
    }

#line 83
    return col_0;
}


#line 37
float fmod6_0(float x_2)
{

#line 37
    return x_2 - 6.0f * floor(x_2 / 6.0f);
}


#line 45
float3 gradeColor_0(float3 c_1, float hueShift_0, float saturation_0, float value_0)
{
    float _S5 = c_1.x;

#line 47
    float _S6 = c_1.y;

#line 47
    float _S7 = c_1.z;

#line 47
    float _S8 = max(_S5, max(_S6, _S7));
    if(_S8 <= 0.0f)
    {

#line 49
        return c_1;
    }
    float chroma_0 = _S8 - min(_S5, min(_S6, _S7));
    float s_0 = chroma_0 / _S8;

#line 52
    float h_0;

    if(chroma_0 > 0.0f)
    {
        if(_S8 == _S5)
        {

#line 56
            h_0 = fmod6_0((_S6 - _S7) / chroma_0);

#line 56
        }
        else
        {

#line 58
            if(_S8 == _S6)
            {

#line 58
                h_0 = (_S7 - _S5) / chroma_0 + 2.0f;

#line 58
            }
            else
            {

#line 58
                h_0 = (_S5 - _S6) / chroma_0 + 4.0f;

#line 58
            }

#line 56
        }

#line 54
    }
    else
    {

#line 54
        h_0 = 0.0f;

#line 54
    }

#line 63
    float h_1 = fmod6_0(h_0 + hueShift_0 / 60.0f);


    float3 k_0 = float3(fmod6_0(5.0f + h_1), fmod6_0(3.0f + h_1), fmod6_0(1.0f + h_1));
    return float3((_S8 * value_0))  * (float3(1.0f)  - float3(min(s_0 * saturation_0, 1.0f))  * clamp(min(k_0, float3(4.0f)  - k_0), float3(0.0f) , float3(1.0f) ));
}


#line 86
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_1)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_1->stylizeTexInfo_0[ti_0];
    uint w_1 = kernelContext_1->stylizeTexInfo_0[ti_0 + 1U];
    uint h_2 = kernelContext_1->stylizeTexInfo_0[ti_0 + 2U];
    uint _S9 = w_1 - 1U;

#line 92
    float x_3 = clamp(u_0 * float(w_1) - 0.5f, 0.0f, float(_S9));
    uint _S10 = h_2 - 1U;

#line 93
    float y_0 = clamp(v_0 * float(h_2) - 0.5f, 0.0f, float(_S10));
    uint x0_0 = uint(x_3);
    uint y0_0 = uint(y_0);
    uint _S11 = min(x0_0 + 1U, _S9);



    uint _S12 = off_0 + y0_0 * w_1;

#line 100
    uint o00_0 = 3U * (_S12 + x0_0);
    uint o10_0 = 3U * (_S12 + _S11);
    uint _S13 = off_0 + min(y0_0 + 1U, _S10) * w_1;

#line 102
    uint o01_0 = 3U * (_S13 + x0_0);
    uint o11_0 = 3U * (_S13 + _S11);

#line 108
    float3 _S14 = float3((x_3 - float(x0_0))) ;

#line 108
    return mix(mix(float3(kernelContext_1->stylizeTexels_0[o00_0], kernelContext_1->stylizeTexels_0[o00_0 + 1U], kernelContext_1->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o10_0], kernelContext_1->stylizeTexels_0[o10_0 + 1U], kernelContext_1->stylizeTexels_0[o10_0 + 2U]), _S14), mix(float3(kernelContext_1->stylizeTexels_0[o01_0], kernelContext_1->stylizeTexels_0[o01_0 + 1U], kernelContext_1->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_1->stylizeTexels_0[o11_0], kernelContext_1->stylizeTexels_0[o11_0 + 1U], kernelContext_1->stylizeTexels_0[o11_0 + 2U]), _S14), float3((y_0 - float(y0_0))) );
}

struct StySlots_0
{
    array<float3, int(4)> u_1;
    array<float, int(4)> resp_0;
    array<float3, int(4)> s_1;
    array<float3, int(4)> dir_0;
    array<float, int(4)> lit_0;
};

float3 evalStylizePixel_0(uint2 tid_0, uint w_2, uint h_3, uint pixel_0, uint matId_0, uint layerFlags_0, uint slotMask_0, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 physSpecular_0, float3 transmission_0, float3 emission_0, const StySlots_0 thread* sl_0, KernelContext_0 thread* kernelContext_2)
{

#line 135
    uint _S15 = matId_0 - 1U;

#line 135
    uint ho_0 = _S15 * 28U;
    float _S16 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0])));
    float _S17 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 2U])));
    float _S18 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 5U])));
    uint _S19 = kernelContext_2->stylizeHeaders_0[ho_0 + 6U];
    uint _S20 = kernelContext_2->stylizeHeaders_0[ho_0 + 7U];

#line 142
    float3 n_0;


    if((layerFlags_0 & 8U) != 0U)
    {

#line 145
        uint _S21 = 3U * pixel_0;

#line 145
        n_0 = float3(kernelContext_2->normals_0[_S21], kernelContext_2->normals_0[_S21 + 1U], kernelContext_2->normals_0[_S21 + 2U]);

#line 145
    }
    else
    {

#line 145
        n_0 = float3(0.0f) ;

#line 145
    }

#line 145
    float3 albedo_0;


    if((layerFlags_0 & 16U) != 0U)
    {

#line 148
        uint _S22 = 4U * pixel_0;

#line 148
        albedo_0 = float3(kernelContext_2->albedoDepth_0[_S22], kernelContext_2->albedoDepth_0[_S22 + 1U], kernelContext_2->albedoDepth_0[_S22 + 2U]);

#line 148
    }
    else
    {

#line 148
        albedo_0 = float3(0.0f) ;

#line 148
    }


    float3 _S23 = float3(0.0f) ;
    float3 _S24 = float3(1.0f, 0.0f, 0.0f);
    float2 _S25 = float2(0.0f) ;

#line 153
    float3 view_0;

#line 153
    float3 camRight_0;

#line 153
    float2 normalView_0;
    if((layerFlags_0 & 2U) != 0U)
    {
        float tFov_0 = (as_type<float>((kernelContext_2->stylizeParams_0[4U])));
        float _S26 = float(w_2);

#line 157
        float _S27 = float(h_3);
        float3 dv_0 = float3((2.0f * (float(tid_0.x) + 0.5f) / _S26 - 1.0f + (as_type<float>((kernelContext_2->stylizeParams_0[5U])))) * (_S26 / _S27) * tFov_0, (1.0f - 2.0f * (float(tid_0.y) + 0.5f) / _S27 + (as_type<float>((kernelContext_2->stylizeParams_0[6U])))) * tFov_0, -1.0f);

#line 164
        float _S28 = (as_type<float>((kernelContext_2->stylizeParams_0[7U])));

#line 164
        float _S29 = (as_type<float>((kernelContext_2->stylizeParams_0[8U])));
        float _S30 = (as_type<float>((kernelContext_2->stylizeParams_0[10U])));

#line 165
        float _S31 = (as_type<float>((kernelContext_2->stylizeParams_0[11U])));
        float _S32 = (as_type<float>((kernelContext_2->stylizeParams_0[13U])));

#line 166
        float _S33 = (as_type<float>((kernelContext_2->stylizeParams_0[14U])));

        float3 camRight_1 = float3(_S28, _S30, _S32);

        float2 _S34 = float2(dot(n_0, camRight_1), dot(n_0, float3(_S29, _S31, _S33)));

#line 170
        view_0 = - float3(dot(float3(_S28, _S29, (as_type<float>((kernelContext_2->stylizeParams_0[9U])))), dv_0), dot(float3(_S30, _S31, (as_type<float>((kernelContext_2->stylizeParams_0[12U])))), dv_0), dot(float3(_S32, _S33, (as_type<float>((kernelContext_2->stylizeParams_0[15U])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;

#line 170
        normalView_0 = _S34;

#line 170
        camRight_0 = camRight_1;

#line 154
    }
    else
    {

#line 154
        view_0 = _S23;

#line 154
        normalView_0 = _S25;

#line 154
        camRight_0 = _S24;

#line 154
    }

#line 154
    float3 ambient_0;

#line 154
    float3 reflections_0;

#line 154
    uint li_0;

#line 154
    float reflectionKept_0;

#line 154
    float reflectionKept_1;

#line 154
    float totalW_0;

#line 174
    if(hGi_0 > 0.0f)
    {
        uint _S35 = kernelContext_2->stylizeParams_0[21U];

#line 176
        li_0 = 0U;

#line 176
        ambient_0 = _S23;

#line 176
        reflections_0 = _S23;


        for(;;)
        {

#line 179
            if(li_0 < 8U)
            {
            }
            else
            {

#line 179
                break;
            }
            uint ab_0 = (li_0 * _S35 + _S15) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 1U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = reflections_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 3U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 4U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 5U]))));

#line 179
            li_0 = li_0 + 1U;

#line 179
            ambient_0 = sumInd_0;

#line 179
            reflections_0 = sumAlb_0;

#line 179
        }

#line 186
        float _S36 = reflections_0.x;

#line 186
        if(_S36 > 9.99999997475242708e-07f)
        {

#line 186
            reflectionKept_0 = ambient_0.x / _S36;

#line 186
        }
        else
        {

#line 186
            reflectionKept_0 = 0.0f;

#line 186
        }
        float _S37 = reflections_0.y;

#line 187
        if(_S37 > 9.99999997475242708e-07f)
        {

#line 187
            reflectionKept_1 = ambient_0.y / _S37;

#line 187
        }
        else
        {

#line 187
            reflectionKept_1 = 0.0f;

#line 187
        }
        float _S38 = reflections_0.z;

#line 188
        if(_S38 > 9.99999997475242708e-07f)
        {

#line 188
            totalW_0 = ambient_0.z / _S38;

#line 188
        }
        else
        {

#line 188
            totalW_0 = 0.0f;

#line 188
        }

#line 188
        ambient_0 = float3(reflectionKept_0, reflectionKept_1, totalW_0);

#line 174
    }
    else
    {

#line 174
        ambient_0 = _S23;

#line 174
    }

#line 193
    float3 _S39 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );

#line 193
    float3 specular_0;


    if((layerFlags_0 & 4U) != 0U)
    {

#line 196
        li_0 = 0U;

#line 196
        reflections_0 = _S23;


        for(;;)
        {

#line 199
            if(li_0 < 4U)
            {
            }
            else
            {

#line 199
                break;
            }
            if((slotMask_0 & (1U << li_0)) == 0U)
            {

#line 202
                li_0 = li_0 + 1U;

#line 199
                continue;
            }

#line 199
            reflections_0 = reflections_0 + sl_0->s_1[li_0] * float3((max(dot(n_0, sl_0->dir_0[li_0]), 0.0f) * sl_0->lit_0[li_0])) ;

#line 199
            li_0 = li_0 + 1U;

#line 199
        }

#line 205
        float3 specular_1 = clamp(reflections_0, _S23, max(physSpecular_0, _S23));

#line 205
        reflections_0 = physSpecular_0 - specular_1;

#line 205
        specular_0 = specular_1;

#line 196
    }
    else
    {

#line 196
        reflections_0 = _S23;

#line 196
        specular_0 = physSpecular_0;

#line 196
    }

#line 208
    float _S40 = 1.0f - hRefl_0;

#line 208
    float3 diffuse_0 = directDiffuse_0;

#line 208
    li_0 = 0U;

#line 208
    float3 indirect_0 = _S39;

#line 208
    float3 added_0 = _S23;

#line 208
    reflectionKept_0 = _S40;


    for(;;)
    {

#line 211
        if(li_0 < _S20)
        {
        }
        else
        {

#line 211
            break;
        }
        uint lo2_0 = (_S19 + li_0) * 16U;
        uint kind_0 = kernelContext_2->stylizeLayers_0[lo2_0];

#line 214
        float3 diffuse_1;

#line 214
        float3 indirect_1;

#line 214
        float3 added_1;

#line 214
        uint s_2;
        if(kind_0 == 0U)
        {
            float _S41 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U])));
            float _S42 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
            uint _S43 = kernelContext_2->stylizeLayers_0[lo2_0 + 3U];
            uint _S44 = kernelContext_2->stylizeLayers_0[lo2_0 + 4U];

#line 220
            s_2 = 0U;

#line 220
            diffuse_1 = _S23;

            for(;;)
            {

#line 222
                if(s_2 < 4U)
                {
                }
                else
                {

#line 222
                    break;
                }
                if((slotMask_0 & (1U << s_2)) == 0U)
                {

#line 225
                    s_2 = s_2 + 1U;

#line 222
                    continue;
                }

#line 222
                float3 _S45 = sl_0->u_1[s_2];

#line 222
                float3 _S46 = rampColor_0(_S41, _S42, _S43, _S44, sl_0->resp_0[s_2], kernelContext_2);

#line 222
                diffuse_1 = diffuse_1 + _S45 * _S46;

#line 222
                s_2 = s_2 + 1U;

#line 222
            }

#line 222
            diffuse_1 = mix(diffuse_0, diffuse_1, float3(_S16) );

#line 222
            indirect_1 = indirect_0;

#line 222
            added_1 = added_0;

#line 222
            reflectionKept_1 = reflectionKept_0;

#line 215
        }
        else
        {

#line 215
            float3 specular_2;

#line 230
            if(kind_0 == 1U)
            {

#line 230
                s_2 = 0U;

#line 230
                diffuse_1 = _S23;


                for(;;)
                {

#line 233
                    if(s_2 < 4U)
                    {
                    }
                    else
                    {

#line 233
                        break;
                    }
                    if((slotMask_0 & (1U << s_2)) != 0U)
                    {

#line 235
                        diffuse_1 = diffuse_1 + sl_0->u_1[s_2];

#line 235
                    }

#line 233
                    s_2 = s_2 + 1U;

#line 233
                }

#line 238
                float full_0 = styLum_0(diffuse_1);
                if(full_0 > 9.99999997475242708e-07f)
                {

#line 239
                    reflectionKept_1 = clamp(1.0f - styLum_0(diffuse_0) / full_0, 0.0f, 1.0f);

#line 239
                }
                else
                {

#line 239
                    reflectionKept_1 = 0.0f;

#line 239
                }


                float3 _S47 = float3((reflectionKept_1 * _S18)) ;
                float3 _S48 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])))), _S47);

#line 243
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])))), _S47);

#line 243
                indirect_1 = _S48;

#line 243
                added_1 = added_0;

#line 243
                specular_2 = specular_0;

#line 243
                reflectionKept_1 = reflectionKept_0;

#line 230
            }
            else
            {

#line 230
                float lit_1;

#line 230
                bool hasInput_0;

#line 245
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                    float _S49 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                    if(rimStrength_0 > 0.0f)
                    {

#line 252
                        hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 252
                    }
                    else
                    {

#line 252
                        hasInput_0 = false;

#line 252
                    }

#line 252
                    if(hasInput_0)
                    {
                        float x_4 = 1.0f - max(dot(n_0, view_0), 0.0f);
                        float edge_0 = 1.0f - rimWidth_0;
                        if(rimFeather_0 > 0.0f)
                        {

#line 256
                            float _S50 = 0.5f * rimFeather_0;

#line 256
                            reflectionKept_1 = smoothstepRust_0(edge_0 - _S50, edge_0 + _S50, x_4);

#line 256
                        }
                        else
                        {

#line 256
                            if(x_4 >= edge_0)
                            {

#line 256
                                reflectionKept_1 = 1.0f;

#line 256
                            }
                            else
                            {

#line 256
                                reflectionKept_1 = 0.0f;

#line 256
                            }

#line 256
                        }

#line 256
                        s_2 = 0U;

#line 256
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 258
                            if(s_2 < 4U)
                            {
                            }
                            else
                            {

#line 258
                                break;
                            }
                            if((slotMask_0 & (1U << s_2)) != 0U)
                            {

#line 260
                                totalW_0 = totalW_0 + (styLum_0(sl_0->u_1[s_2]) + styLum_0(sl_0->s_1[s_2]));

#line 260
                            }

#line 258
                            s_2 = s_2 + 1U;

#line 258
                        }

#line 263
                        if(totalW_0 > 0.0f)
                        {

#line 263
                            uint s_3 = 0U;

#line 263
                            lit_1 = 0.0f;


                            for(;;)
                            {

#line 266
                                if(s_3 < 4U)
                                {
                                }
                                else
                                {

#line 266
                                    break;
                                }
                                if((slotMask_0 & (1U << s_3)) == 0U)
                                {

#line 269
                                    s_3 = s_3 + 1U;

#line 266
                                    continue;
                                }

#line 266
                                lit_1 = lit_1 + (styLum_0(sl_0->u_1[s_3]) + styLum_0(sl_0->s_1[s_3])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_0->dir_0[s_3]), 0.0f, 1.0f) - 1.0f) * _S49) * sl_0->lit_0[s_3];

#line 266
                                s_3 = s_3 + 1U;

#line 266
                            }

#line 266
                            diffuse_1 = added_0 + rimCol_0 * float3((rimStrength_0 * reflectionKept_1 * lit_1)) ;

#line 263
                        }
                        else
                        {

#line 263
                            diffuse_1 = added_0;

#line 263
                        }

#line 252
                    }
                    else
                    {

#line 252
                        diffuse_1 = added_0;

#line 252
                    }

#line 209
                    float3 _S51 = diffuse_1;

#line 209
                    diffuse_1 = diffuse_0;

#line 209
                    indirect_1 = indirect_0;

#line 209
                    added_1 = _S51;

#line 209
                    specular_2 = specular_0;

#line 209
                    reflectionKept_1 = reflectionKept_0;

#line 245
                }
                else
                {

#line 279
                    if(kind_0 == 3U)
                    {
                        uint texSlot_1 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));

#line 285
                            float3 _S52 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_2);

#line 285
                            float3 _S53 = float3(1.0f) ;



                            float _S54 = 1.0f - mcStrength_0;

#line 289
                            float3 _S55 = float3(_S54) ;

#line 289
                            float3 indirect_2 = indirect_0 * _S55;
                            float3 specular_3 = specular_0 * _S55;
                            float reflectionKept_2 = reflectionKept_0 * _S54;

#line 291
                            diffuse_1 = mix(diffuse_0, _S52 * (_S53 + (albedo_0 - _S53) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

#line 291
                            indirect_1 = indirect_2;

#line 291
                            added_1 = specular_3;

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

#line 279
                        bool _S56;

#line 279
                        bool _S57;

#line 279
                        bool rightSide_0;

#line 294
                        if(kind_0 == 4U)
                        {
                            uint _S58 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                            uint _S59 = kernelContext_2->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));
                            float _S60 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                            float _S61 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S62 = kernelContext_2->stylizeLayers_0[lo2_0 + 10U];

                            if(spStrength_0 > 0.0f)
                            {

#line 305
                                hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 305
                            }
                            else
                            {

#line 305
                                hasInput_0 = false;

#line 305
                            }

#line 305
                            if(hasInput_0)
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
                                    diffuse_1 = _S24;

#line 307
                                }
                                float3 tx_0 = diffuse_1 - n_0 * float3(dot(diffuse_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 311
                                        indirect_1 = _S24;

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
                                float3 _S63 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S64 = sin(rad_0);
                                float _S65 = cos(rad_0);

#line 318
                                s_2 = 0U;

#line 318
                                added_1 = _S23;

                                for(;;)
                                {

#line 320
                                    if(s_2 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 320
                                        break;
                                    }
                                    if((slotMask_0 & (1U << s_2)) == 0U)
                                    {

#line 323
                                        s_2 = s_2 + 1U;

#line 320
                                        continue;
                                    }


                                    float3 hv_0 = sl_0->dir_0[s_2] + view_0;
                                    float len2_0 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                    {

#line 326
                                        _S56 = true;

#line 326
                                    }
                                    else
                                    {

#line 326
                                        _S56 = len2_0 < 9.99999993922529029e-09f;

#line 326
                                    }

#line 326
                                    if(_S56)
                                    {

#line 327
                                        s_2 = s_2 + 1U;

#line 320
                                        continue;
                                    }

#line 328
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_0)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 331
                                        s_2 = s_2 + 1U;

#line 320
                                        continue;
                                    }

#line 332
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S63);
                                    if(_S58 == 2U)
                                    {
                                        if(_S59 == 0U)
                                        {

#line 337
                                            s_2 = s_2 + 1U;

#line 320
                                            continue;
                                        }

#line 340
                                        float _S66 = max(sqrt(2.0f * _S60), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S65 * ox_0 + _S64 * oy_0) / _S66;
                                        float v_1 = 0.5f - 0.5f * (- _S64 * ox_0 + _S65 * oy_0) / _S66;
                                        if(u_2 < 0.0f)
                                        {

#line 343
                                            _S57 = true;

#line 343
                                        }
                                        else
                                        {

#line 343
                                            _S57 = u_2 > 1.0f;

#line 343
                                        }

#line 343
                                        if(_S57)
                                        {

#line 343
                                            rightSide_0 = true;

#line 343
                                        }
                                        else
                                        {

#line 343
                                            rightSide_0 = v_1 < 0.0f;

#line 343
                                        }

#line 343
                                        bool _S67;

#line 343
                                        if(rightSide_0)
                                        {

#line 343
                                            _S67 = true;

#line 343
                                        }
                                        else
                                        {

#line 343
                                            _S67 = v_1 > 1.0f;

#line 343
                                        }

#line 343
                                        if(_S67)
                                        {

#line 344
                                            s_2 = s_2 + 1U;

#line 320
                                            continue;
                                        }

#line 320
                                        float3 _S68 = bilinearTex_0(_S59, u_2, v_1, kernelContext_2);

#line 320
                                        added_1 = added_1 + _S68 * float3(sl_0->lit_0[s_2]) ;

#line 346
                                        s_2 = s_2 + 1U;

#line 320
                                        continue;
                                    }

#line 349
                                    if(_S58 == 0U)
                                    {

#line 349
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 349
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S59)));
                                        float a_0 = _S65 * ox_0 + _S64 * oy_0;
                                        float b_0 = - _S64 * ox_0 + _S65 * oy_0;

#line 357
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 349
                                    }

#line 361
                                    if(_S62 != 0U)
                                    {
                                        if(_S60 > 0.0f)
                                        {

#line 363
                                            totalW_0 = clamp(1.0f - reflectionKept_1 / _S60, 0.0f, 1.0f);

#line 363
                                        }
                                        else
                                        {

#line 363
                                            if(reflectionKept_1 <= 0.0f)
                                            {

#line 363
                                                totalW_0 = 1.0f;

#line 363
                                            }
                                            else
                                            {

#line 363
                                                totalW_0 = 0.0f;

#line 363
                                            }

#line 363
                                        }

#line 363
                                        float3 _S69 = rampColor_0((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_2->stylizeLayers_0[lo2_0 + 13U], kernelContext_2->stylizeLayers_0[lo2_0 + 14U], totalW_0, kernelContext_2);

#line 363
                                        specular_2 = _S69;

#line 361
                                    }
                                    else
                                    {


                                        if(_S61 > 0.0f)
                                        {
                                            float _S70 = 0.5f * _S61;

#line 368
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S60 - _S70, _S60 + _S70, reflectionKept_1))) ;

#line 366
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S60)
                                            {

#line 372
                                                totalW_0 = 1.0f;

#line 372
                                            }
                                            else
                                            {

#line 372
                                                totalW_0 = 0.0f;

#line 372
                                            }

#line 372
                                            specular_2 = float3(totalW_0) ;

#line 366
                                        }

#line 361
                                    }

#line 361
                                    added_1 = added_1 + specular_2 * float3(sl_0->lit_0[s_2]) ;

#line 320
                                    s_2 = s_2 + 1U;

#line 320
                                }

#line 320
                                diffuse_1 = spCol_0 * float3(spStrength_0)  * added_1;

#line 305
                            }
                            else
                            {

#line 305
                                diffuse_1 = _S23;

#line 305
                            }

#line 378
                            float3 _S71 = mix(specular_0, diffuse_1, float3(_S17) );

#line 378
                            diffuse_1 = diffuse_0;

#line 378
                            indirect_1 = indirect_0;

#line 378
                            added_1 = _S71;

#line 294
                        }
                        else
                        {

#line 380
                            if(kind_0 == 5U)
                            {
                                uint texSlot_2 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                float3 fwdLoc_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))));
                                float3 rgtLoc_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U]))));
                                float3 _S72 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 10U]))));
                                float _S73 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U])));
                                float _S74 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U])));
                                float fsStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 13U])));
                                bool _S75 = kernelContext_2->stylizeLayers_0[lo2_0 + 14U] != 0U;
                                uint _S76 = 3U * pixel_0;

#line 390
                                float _S77 = kernelContext_2->uvSdf_0[_S76];

#line 390
                                float _S78 = kernelContext_2->uvSdf_0[_S76 + 1U];
                                float hitFaceSdf_0 = kernelContext_2->uvSdf_0[_S76 + 2U];
                                bool _S79 = texSlot_2 > 0U;

#line 392
                                if(_S79)
                                {

#line 392
                                    hasInput_0 = true;

#line 392
                                }
                                else
                                {

#line 392
                                    hasInput_0 = hitFaceSdf_0 >= 0.0f;

#line 392
                                }
                                if(fsStrength_0 > 0.0f)
                                {

#line 393
                                    _S56 = (dot(n_0, n_0)) >= 0.5f;

#line 393
                                }
                                else
                                {

#line 393
                                    _S56 = false;

#line 393
                                }

#line 393
                                if(_S56)
                                {

#line 393
                                    _S57 = hasInput_0;

#line 393
                                }
                                else
                                {

#line 393
                                    _S57 = false;

#line 393
                                }

#line 393
                                if(_S57)
                                {
                                    uint objId_0 = kernelContext_2->objectIds_0[pixel_0];


                                    if(objId_0 > 0U)
                                    {
                                        uint ib_0 = (objId_0 - 1U) * 16U + 4U;
                                        float3 m0_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 1U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 2U]))));
                                        float3 m1_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0 + 4U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 5U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 6U]))));
                                        float3 m2_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0 + 8U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 9U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 10U]))));

                                        float3 _S80 = float3(dot(m0_0, rgtLoc_0), dot(m1_0, rgtLoc_0), dot(m2_0, rgtLoc_0));

#line 405
                                        diffuse_1 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 405
                                        indirect_1 = _S80;

#line 398
                                    }
                                    else
                                    {

#line 398
                                        diffuse_1 = fwdLoc_0;

#line 398
                                        indirect_1 = rgtLoc_0;

#line 398
                                    }

#line 407
                                    float wfLen2_0 = dot(diffuse_1, diffuse_1);
                                    if(wfLen2_0 >= 9.999999960041972e-13f)
                                    {
                                        float3 wf_0 = diffuse_1 * float3(rsqrt(wfLen2_0)) ;
                                        float3 wr1_0 = indirect_1 - wf_0 * float3(dot(indirect_1, wf_0)) ;
                                        float wrLen2_0 = dot(wr1_0, wr1_0);
                                        if(wrLen2_0 >= 9.999999960041972e-13f)
                                        {
                                            float3 _S81 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S82 = _S77 - floor(_S77);
                                            float _S83 = _S78 - floor(_S78);

#line 417
                                            s_2 = 0U;

#line 417
                                            added_1 = _S23;

                                            for(;;)
                                            {

#line 419
                                                if(s_2 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 419
                                                    break;
                                                }
                                                if((slotMask_0 & (1U << s_2)) == 0U)
                                                {

#line 422
                                                    s_2 = s_2 + 1U;

#line 419
                                                    continue;
                                                }

#line 419
                                                float3 _S84 = sl_0->dir_0[s_2];

#line 424
                                                if((dot(sl_0->dir_0[s_2], sl_0->dir_0[s_2])) < 9.99999997475242708e-07f)
                                                {

#line 424
                                                    added_1 = added_1 + sl_0->u_1[s_2] * float3(sl_0->resp_0[s_2]) ;


                                                    s_2 = s_2 + 1U;

#line 419
                                                    continue;
                                                }

#line 429
                                                float lx_0 = dot(_S84, _S81);
                                                float lz_0 = dot(_S84, wf_0);
                                                float hlen2_0 = lx_0 * lx_0 + lz_0 * lz_0;
                                                if(hlen2_0 > 9.999999960041972e-13f)
                                                {

#line 432
                                                    reflectionKept_1 = clamp(lz_0 * rsqrt(hlen2_0), -1.0f, 1.0f);

#line 432
                                                }
                                                else
                                                {

#line 432
                                                    reflectionKept_1 = 0.0f;

#line 432
                                                }
                                                if(_S75)
                                                {

#line 433
                                                    rightSide_0 = lx_0 < 0.0f;

#line 433
                                                }
                                                else
                                                {

#line 433
                                                    rightSide_0 = lx_0 >= 0.0f;

#line 433
                                                }
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S74, 0.0f, 1.0f);

                                                if(_S79)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 438
                                                        totalW_0 = _S82;

#line 438
                                                    }
                                                    else
                                                    {

#line 438
                                                        totalW_0 = 1.0f - _S82;

#line 438
                                                    }

#line 438
                                                    float3 _S85 = bilinearTex_0(texSlot_2, totalW_0, _S83, kernelContext_2);

#line 438
                                                    totalW_0 = _S85.x;

#line 436
                                                }
                                                else
                                                {

#line 443
                                                    float sc_0 = clamp(hitFaceSdf_0, 0.0f, 1.0f);
                                                    if(rightSide_0)
                                                    {

#line 444
                                                        totalW_0 = sc_0;

#line 444
                                                    }
                                                    else
                                                    {

#line 444
                                                        totalW_0 = 1.0f - sc_0;

#line 444
                                                    }

#line 436
                                                }

#line 447
                                                if(_S73 > 0.0f)
                                                {

#line 447
                                                    float _S86 = 0.5f * _S73;

#line 447
                                                    lit_1 = smoothstepRust_0(thresh_0 - _S86, thresh_0 + _S86, totalW_0);

#line 447
                                                }
                                                else
                                                {

#line 448
                                                    if(totalW_0 >= thresh_0)
                                                    {

#line 448
                                                        lit_1 = 1.0f;

#line 448
                                                    }
                                                    else
                                                    {

#line 448
                                                        lit_1 = 0.0f;

#line 448
                                                    }

#line 447
                                                }

#line 447
                                                added_1 = added_1 + sl_0->u_1[s_2] * (_S72 + (float3(1.0f)  - _S72) * float3((lit_1 * sl_0->lit_0[s_2])) );

#line 419
                                                s_2 = s_2 + 1U;

#line 419
                                            }

#line 419
                                            added_1 = mix(diffuse_0, added_1, float3((_S16 * fsStrength_0)) );

#line 413
                                        }
                                        else
                                        {

#line 413
                                            added_1 = diffuse_0;

#line 413
                                        }

#line 408
                                    }
                                    else
                                    {

#line 408
                                        added_1 = diffuse_0;

#line 408
                                    }

#line 408
                                    diffuse_1 = added_1;

#line 393
                                }
                                else
                                {

#line 393
                                    diffuse_1 = diffuse_0;

#line 393
                                }

#line 393
                                indirect_1 = indirect_0;

#line 393
                                added_1 = specular_0;

#line 380
                            }
                            else
                            {

#line 458
                                if(kind_0 == 6U)
                                {
                                    uint shiftTex_0 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                    float3 _S87 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))));
                                    float hStr_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                                    float _S88 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                                    float _S89 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                                    float hShift_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U])));
                                    float hShiftScale_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                                    float hAngle_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 10U])));
                                    float3 _S90 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 13U]))));
                                    float secStr_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 14U])));
                                    float secShift_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 15U])));

                                    bool _S91 = hStr_0 > 0.0f;

#line 472
                                    if(_S91)
                                    {

#line 472
                                        hasInput_0 = true;

#line 472
                                    }
                                    else
                                    {

#line 472
                                        hasInput_0 = secStr_0 > 0.0f;

#line 472
                                    }

#line 472
                                    if(hasInput_0)
                                    {

#line 472
                                        _S56 = (dot(n_0, n_0)) >= 0.5f;

#line 472
                                    }
                                    else
                                    {

#line 472
                                        _S56 = false;

#line 472
                                    }

#line 472
                                    if(_S56)
                                    {
                                        uint _S92 = 3U * pixel_0;

#line 474
                                        uint _S93 = _S92 + 1U;

#line 474
                                        float3 hitTangent_0 = float3(kernelContext_2->tangents_0[_S92], kernelContext_2->tangents_0[_S93], kernelContext_2->tangents_0[_S92 + 2U]);

                                        if((dot(hitTangent_0, hitTangent_0)) > 0.25f)
                                        {

#line 476
                                            diffuse_1 = hitTangent_0;

#line 476
                                        }
                                        else
                                        {

#line 477
                                            if((abs(n_0.y)) < 0.89999997615814209f)
                                            {

#line 477
                                                ambient_0 = float3(0.0f, 1.0f, 0.0f);

#line 477
                                            }
                                            else
                                            {

#line 477
                                                ambient_0 = _S24;

#line 477
                                            }

#line 477
                                            diffuse_1 = ambient_0;

#line 476
                                        }

                                        float3 t_2 = diffuse_1 - n_0 * float3(dot(diffuse_1, n_0)) ;
                                        if((dot(t_2, t_2)) < 9.99999993922529029e-09f)
                                        {
                                            if((abs(n_0.x)) < 0.89999997615814209f)
                                            {

#line 481
                                                indirect_1 = _S24;

#line 481
                                            }
                                            else
                                            {

#line 481
                                                indirect_1 = float3(0.0f, 1.0f, 0.0f);

#line 481
                                            }

#line 481
                                            indirect_1 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;

#line 479
                                        }
                                        else
                                        {

#line 479
                                            indirect_1 = t_2;

#line 479
                                        }

#line 484
                                        float3 t_3 = normalize(indirect_1);

                                        float rad_1 = radians_0(hAngle_0);
                                        float3 tDir_0 = float3(cos(rad_1))  * t_3 + float3(sin(rad_1))  * cross(n_0, t_3);


                                        if(shiftTex_0 > 0U)
                                        {
                                            float _S94 = kernelContext_2->uvSdf_0[_S92];

#line 492
                                            float _S95 = kernelContext_2->uvSdf_0[_S93];

#line 492
                                            float3 _S96 = bilinearTex_0(shiftTex_0, _S94 - floor(_S94), _S95 - floor(_S95), kernelContext_2);

#line 492
                                            reflectionKept_1 = (_S96.x - 0.5f) * hShiftScale_0;

#line 490
                                        }
                                        else
                                        {

#line 490
                                            reflectionKept_1 = 0.0f;

#line 490
                                        }

#line 497
                                        float3 t1v_0 = tDir_0 + n_0 * float3((hShift_0 + reflectionKept_1)) ;
                                        float3 _S97 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S98 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 500
                                        s_2 = 0U;

#line 500
                                        added_1 = _S23;

                                        for(;;)
                                        {

#line 502
                                            if(s_2 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 502
                                                break;
                                            }
                                            if((slotMask_0 & (1U << s_2)) == 0U)
                                            {

#line 505
                                                s_2 = s_2 + 1U;

#line 502
                                                continue;
                                            }


                                            float3 hv_1 = sl_0->dir_0[s_2] + view_0;
                                            float len2_1 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                            {

#line 508
                                                _S57 = true;

#line 508
                                            }
                                            else
                                            {

#line 508
                                                _S57 = len2_1 < 9.99999993922529029e-09f;

#line 508
                                            }

#line 508
                                            if(_S57)
                                            {

#line 509
                                                s_2 = s_2 + 1U;

#line 502
                                                continue;
                                            }

#line 510
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_1)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 512
                                                s_2 = s_2 + 1U;

#line 502
                                                continue;
                                            }

#line 513
                                            if(_S91)
                                            {
                                                float td1_0 = clamp(dot(_S97, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S89 > 0.0f)
                                                {

#line 518
                                                    float _S99 = 0.5f * _S89;

#line 518
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S88 - _S99, _S88 + _S99, x1_0);

#line 518
                                                }
                                                else
                                                {

#line 519
                                                    if(x1_0 <= _S88)
                                                    {

#line 519
                                                        totalW_0 = 1.0f;

#line 519
                                                    }
                                                    else
                                                    {

#line 519
                                                        totalW_0 = 0.0f;

#line 519
                                                    }

#line 518
                                                }

#line 518
                                                specular_2 = added_1 + _S87 * float3((hStr_0 * totalW_0 * sl_0->lit_0[s_2])) ;

#line 513
                                            }
                                            else
                                            {

#line 513
                                                specular_2 = added_1;

#line 513
                                            }

#line 513
                                            float3 hairSp_0;

#line 522
                                            if(secStr_0 > 0.0f)
                                            {
                                                float td2_0 = clamp(dot(_S98, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S89 > 0.0f)
                                                {

#line 527
                                                    float _S100 = 0.5f * _S89;

#line 527
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S88 - _S100, _S88 + _S100, x2_0);

#line 527
                                                }
                                                else
                                                {

#line 528
                                                    if(x2_0 <= _S88)
                                                    {

#line 528
                                                        totalW_0 = 1.0f;

#line 528
                                                    }
                                                    else
                                                    {

#line 528
                                                        totalW_0 = 0.0f;

#line 528
                                                    }

#line 527
                                                }

#line 527
                                                hairSp_0 = specular_2 + _S90 * float3((secStr_0 * totalW_0 * sl_0->lit_0[s_2])) ;

#line 522
                                            }
                                            else
                                            {

#line 522
                                                hairSp_0 = specular_2;

#line 522
                                            }

#line 522
                                            added_1 = hairSp_0;

#line 502
                                            s_2 = s_2 + 1U;

#line 502
                                        }

#line 472
                                    }
                                    else
                                    {

#line 472
                                        added_1 = _S23;

#line 472
                                    }

#line 533
                                    float3 _S101 = mix(specular_0, added_1, float3(_S17) );

#line 533
                                    diffuse_1 = diffuse_0;

#line 533
                                    indirect_1 = indirect_0;

#line 533
                                    added_1 = _S101;

#line 458
                                }
                                else
                                {

#line 535
                                    if(kind_0 == 7U)
                                    {
                                        uint hStyle_0 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                        uint hProj_0 = kernelContext_2->stylizeLayers_0[lo2_0 + 2U];
                                        float3 inkCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))));

#line 544
                                        float hDensity_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                                        float hAngle_1 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                                        float hThick_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U])));
                                        float t0_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                                        float t1_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 10U])));
                                        float t2_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U])));
                                        float hStr_1 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U])));
                                        float paperBoost_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 13U])));
                                        if(hStr_1 > 0.0f)
                                        {

#line 552
                                            hasInput_0 = true;

#line 552
                                        }
                                        else
                                        {

#line 552
                                            hasInput_0 = paperBoost_0 > 0.0f;

#line 552
                                        }

#line 552
                                        if(hasInput_0)
                                        {
                                            float tone_0 = clamp(sqrt(max(styLum_0(diffuse_0 + indirect_0), 0.0f)), 0.0f, 1.0f);

#line 554
                                            float2 coord_0;

                                            if(hProj_0 == 1U)
                                            {

#line 556
                                                uint _S102 = 3U * pixel_0;

#line 556
                                                coord_0 = float2(kernelContext_2->uvSdf_0[_S102], kernelContext_2->uvSdf_0[_S102 + 1U]) * float2(hDensity_0) ;

#line 556
                                            }
                                            else
                                            {

#line 556
                                                coord_0 = float2(float(tid_0.x), float(tid_0.y)) * float2((hDensity_0 * 0.0099999997764825821f)) ;

#line 556
                                            }

                                            float rad_2 = radians_0(hAngle_1);
                                            float cs_0 = cos(rad_2);
                                            float sn_0 = sin(rad_2);
                                            float _S103 = coord_0.x;

#line 561
                                            float _S104 = coord_0.y;

#line 561
                                            float _S105 = cs_0 * _S103 - sn_0 * _S104;

#line 561
                                            float _S106 = sn_0 * _S103 + cs_0 * _S104;

#line 561
                                            float2 rp_0 = float2(_S105, _S106);

                                            if(hStyle_0 == 1U)
                                            {

#line 569
                                                float dotR_0 = clamp((t0_0 - tone_0) / max(t0_0 - t2_0, 0.05000000074505806f), 0.0f, 1.0f) * (0.55000001192092896f * (0.5f + hThick_0));

#line 569
                                                reflectionKept_1 = smoothstepRust_0(dotR_0 + 0.059999998658895493f, dotR_0 - 0.059999998658895493f, length(fract(rp_0) - float2(0.5f) ));

#line 563
                                            }
                                            else
                                            {

#line 577
                                                float w1_0 = hThick_0 * smoothstepRust_0(t0_0, max(t0_0 * 0.44999998807907104f, 0.0099999997764825821f), tone_0);
                                                float ink_0 = smoothstepRust_0(w1_0 + 0.079999998211860657f, max(w1_0 - 0.079999998211860657f, 0.0f), abs(fract(_S106) - 0.5f) * 2.0f);
                                                if(hStyle_0 == 0U)
                                                {

                                                    float w2_0 = hThick_0 * smoothstepRust_0(t1_0, max(t1_0 * 0.44999998807907104f, 0.0099999997764825821f), tone_0);



                                                    float w3_0 = hThick_0 * 0.89999997615814209f * smoothstepRust_0(t2_0, 0.0f, tone_0);

#line 586
                                                    reflectionKept_1 = max(ink_0, max(smoothstepRust_0(w2_0 + 0.079999998211860657f, max(w2_0 - 0.079999998211860657f, 0.0f), abs(fract(_S105) - 0.5f) * 2.0f), smoothstepRust_0(w3_0 + 0.079999998211860657f, max(w3_0 - 0.079999998211860657f, 0.0f), abs(fract((_S105 + _S106) * 0.70710676908493042f) - 0.5f) * 2.0f)));

#line 579
                                                }
                                                else
                                                {

#line 579
                                                    reflectionKept_1 = ink_0;

#line 579
                                                }

#line 563
                                            }

#line 591
                                            if(paperBoost_0 > 0.0f)
                                            {

#line 591
                                                diffuse_1 = mix(diffuse_0, max(diffuse_0, float3(0.94999998807907104f) ), float3((paperBoost_0 * smoothstepRust_0(t0_0, min(t0_0 + 0.20000000298023224f, 1.0f), tone_0))) );

#line 591
                                            }
                                            else
                                            {

#line 591
                                                diffuse_1 = diffuse_0;

#line 591
                                            }

#line 596
                                            float m_0 = clamp(reflectionKept_1 * hStr_1, 0.0f, 1.0f);

                                            float3 indirect_3 = indirect_0 * float3((1.0f - m_0)) ;

#line 598
                                            diffuse_1 = mix(diffuse_1, inkCol_0, float3(m_0) );

#line 598
                                            indirect_1 = indirect_3;

#line 552
                                        }
                                        else
                                        {

#line 552
                                            diffuse_1 = diffuse_0;

#line 552
                                            indirect_1 = indirect_0;

#line 552
                                        }

#line 535
                                    }
                                    else
                                    {

#line 601
                                        if(kind_0 == 8U)
                                        {
                                            float bScale_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U])));
                                            float bStr_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
                                            float wcEdge_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));
                                            float pGrain_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                                            float pBleed_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                                            float pOp_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                                            if(pOp_0 > 0.0f)
                                            {
                                                float2 _S107 = float2(float(tid_0.x), float(tid_0.y));

#line 611
                                                float2 sp_0 = _S107 * float2((bScale_0 * 0.0099999997764825821f)) ;
                                                float2 cell_0 = floor(sp_0);
                                                float h1_0 = fract(sin(dot(cell_0, float2(127.09999847412109f, 311.70001220703125f))) * 43758.546875f);

                                                float2 localP_0 = fract(sp_0) - float2(0.5f) ;
                                                float _S108 = h1_0 * 6.2831802368164062f;


                                                float3 lit_2 = diffuse_0 + indirect_0;
                                                float _S109 = max(styLum_0(lit_2), 9.9999997473787516e-06f);

#line 625
                                                float _S110 = (fract(sin(dot(cell_0 + float2(19.299999237060547f, 7.0999999046325684f), float2(269.5f, 183.30000305175781f))) * 43758.546875f) - 0.5f) * 0.18000000715255737f * pBleed_0;

#line 633
                                                float3 painted_0 = lit_2 * float3((mix(_S109, (floor(_S109 * 5.0f + 0.5f * h1_0) + 0.5f) / 5.0f, bStr_0 * 0.44999998807907104f) * (1.0f + (h1_0 - 0.5f) * 0.2800000011920929f * bStr_0 + sin((localP_0.x * cos(_S108) + localP_0.y * sin(_S108)) * 6.2831802368164062f) * 0.10000000149011612f * bStr_0) / _S109))  * float3(1.0f + _S110, 1.0f, 1.0f - _S110) * float3((1.0f - clamp((pow(clamp(1.0f - abs(dot(n_0, view_0)), 0.0f, 1.0f), 2.2000000476837158f) + max(0.0f, length(localP_0) - 0.34999999403953552f) * 0.89999997615814209f) * wcEdge_0 * 0.44999998807907104f, 0.0f, 0.55000001192092896f)))  * float3((1.0f + (fract(sin(dot(_S107, float2(12.989800453186035f, 78.233001708984375f))) * 43758.546875f) - 0.5f) * 0.2199999988079071f * pGrain_0)) ;

                                                float3 _S111 = float3(pOp_0) ;
                                                float3 _S112 = mix(indirect_0, painted_0 * float3(0.15000000596046448f) , _S111);

#line 636
                                                diffuse_1 = mix(diffuse_0, painted_0 * float3(0.85000002384185791f) , _S111);

#line 636
                                                indirect_1 = _S112;

#line 609
                                            }
                                            else
                                            {

#line 609
                                                diffuse_1 = diffuse_0;

#line 609
                                                indirect_1 = indirect_0;

#line 609
                                            }

#line 601
                                        }
                                        else
                                        {

#line 601
                                            diffuse_1 = diffuse_0;

#line 601
                                            indirect_1 = indirect_0;

#line 601
                                        }

#line 535
                                    }

#line 535
                                    added_1 = specular_0;

#line 458
                                }

#line 380
                            }

#line 294
                        }

#line 294
                        reflectionKept_1 = reflectionKept_0;

#line 279
                    }

#line 194
                    float3 _S113 = added_1;

#line 194
                    added_1 = added_0;

#line 194
                    specular_2 = _S113;

#line 245
                }

#line 230
            }

#line 230
            specular_0 = specular_2;

#line 215
        }

#line 211
        uint _S114 = li_0 + 1U;

#line 211
        diffuse_0 = diffuse_1;

#line 211
        li_0 = _S114;

#line 211
        indirect_0 = indirect_1;

#line 211
        added_0 = added_1;

#line 211
        reflectionKept_0 = reflectionKept_1;

#line 211
    }

#line 641
    return diffuse_0 + indirect_0 + specular_0 + reflections_0 * float3(reflectionKept_0)  + transmission_0 + emission_0 + added_0;
}


#line 26 "shaders/stylize.slang"
[[kernel]] void stylize(uint3 tid_1 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], float device* pixelStats_1 [[buffer(2)]], float device* lighting_1 [[buffer(1)]], uint device* materialIds_1 [[buffer(5)]], float device* outColor_1 [[buffer(12)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* normals_1 [[buffer(3)]], float device* albedoDepth_1 [[buffer(4)]], uint device* ambientSums_1 [[buffer(11)]], uint device* stylizeLayers_1 [[buffer(7)]], float device* stylizeData_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(9)]], float device* stylizeTexels_1 [[buffer(10)]], float device* uvSdf_1 [[buffer(15)]], uint device* objectIds_1 [[buffer(13)]], uint device* instances_1 [[buffer(14)]], float device* tangents_1 [[buffer(16)]])
{

#line 26
    thread KernelContext_0 kernelContext_3;

#line 26
    (&kernelContext_3)->stylizeParams_0 = stylizeParams_1;

#line 26
    (&kernelContext_3)->pixelStats_0 = pixelStats_1;

#line 26
    (&kernelContext_3)->lighting_0 = lighting_1;

#line 26
    (&kernelContext_3)->materialIds_0 = materialIds_1;

#line 26
    (&kernelContext_3)->outColor_0 = outColor_1;

#line 26
    (&kernelContext_3)->stylizeHeaders_0 = stylizeHeaders_1;

#line 26
    (&kernelContext_3)->normals_0 = normals_1;

#line 26
    (&kernelContext_3)->albedoDepth_0 = albedoDepth_1;

#line 26
    (&kernelContext_3)->ambientSums_0 = ambientSums_1;

#line 26
    (&kernelContext_3)->stylizeLayers_0 = stylizeLayers_1;

#line 26
    (&kernelContext_3)->stylizeData_0 = stylizeData_1;

#line 26
    (&kernelContext_3)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 26
    (&kernelContext_3)->stylizeTexels_0 = stylizeTexels_1;

#line 26
    (&kernelContext_3)->uvSdf_0 = uvSdf_1;

#line 26
    (&kernelContext_3)->objectIds_0 = objectIds_1;

#line 26
    (&kernelContext_3)->instances_0 = instances_1;

#line 26
    (&kernelContext_3)->tangents_0 = tangents_1;

    uint w_3 = stylizeParams_1[0U];
    uint h_4 = stylizeParams_1[1U];
    uint _S115 = tid_1.x;

#line 30
    bool _S116;

#line 30
    if(_S115 >= w_3)
    {

#line 30
        _S116 = true;

#line 30
    }
    else
    {

#line 30
        _S116 = (tid_1.y) >= h_4;

#line 30
    }

#line 30
    if(_S116)
    {

#line 31
        return;
    }

#line 32
    uint pixel_1 = tid_1.y * w_3 + _S115;
    uint lo_0 = pixel_1 * 65U;

#line 33
    float invS_0;


    if((&kernelContext_3)->stylizeParams_0[3U] != 0U)
    {

#line 36
        invS_0 = 1.0f / max((&kernelContext_3)->pixelStats_0[3U * pixel_1], 1.0f);

#line 36
    }
    else
    {

#line 36
        invS_0 = 1.0f / float(max((&kernelContext_3)->stylizeParams_0[2U], 1U));

#line 36
    }


    float3 directDiffuse_1 = float3((&kernelContext_3)->lighting_0[lo_0], (&kernelContext_3)->lighting_0[lo_0 + 1U], (&kernelContext_3)->lighting_0[lo_0 + 2U]) * float3(invS_0) ;
    float3 indirectDiffuse_1 = float3((&kernelContext_3)->lighting_0[lo_0 + 3U], (&kernelContext_3)->lighting_0[lo_0 + 4U], (&kernelContext_3)->lighting_0[lo_0 + 5U]) * float3(invS_0) ;
    float3 physSpecular_1 = float3((&kernelContext_3)->lighting_0[lo_0 + 6U], (&kernelContext_3)->lighting_0[lo_0 + 7U], (&kernelContext_3)->lighting_0[lo_0 + 8U]) * float3(invS_0) ;
    float3 transmission_1 = float3((&kernelContext_3)->lighting_0[lo_0 + 9U], (&kernelContext_3)->lighting_0[lo_0 + 10U], (&kernelContext_3)->lighting_0[lo_0 + 11U]) * float3(invS_0) ;
    float3 emission_1 = float3((&kernelContext_3)->lighting_0[lo_0 + 12U], (&kernelContext_3)->lighting_0[lo_0 + 13U], (&kernelContext_3)->lighting_0[lo_0 + 14U]) * float3(invS_0) ;

    uint matId_1 = (&kernelContext_3)->materialIds_0[pixel_1];
    if(matId_1 == 0U)
    {

#line 46
        _S116 = true;

#line 46
    }
    else
    {

#line 46
        _S116 = matId_1 > ((&kernelContext_3)->stylizeParams_0)[21U];

#line 46
    }

#line 46
    if(_S116)
    {
        float3 sum_0 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S117 = 3U * pixel_1;

#line 49
        *((&kernelContext_3)->outColor_0+_S117) = sum_0.x;
        *((&kernelContext_3)->outColor_0+(_S117 + 1U)) = sum_0.y;
        *((&kernelContext_3)->outColor_0+(_S117 + 2U)) = sum_0.z;
        return;
    }



    uint layerFlags_1 = (&kernelContext_3)->stylizeHeaders_0[(matId_1 - 1U) * 28U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 sum_1 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S118 = 3U * pixel_1;

#line 61
        *((&kernelContext_3)->outColor_0+_S118) = sum_1.x;
        *((&kernelContext_3)->outColor_0+(_S118 + 1U)) = sum_1.y;
        *((&kernelContext_3)->outColor_0+(_S118 + 2U)) = sum_1.z;
        return;
    }

    uint slotWord_0 = (&kernelContext_3)->stylizeParams_0[37U];

#line 67
    uint slotMask_1;
    if((slotWord_0 & 16U) != 0U)
    {

#line 68
        slotMask_1 = slotWord_0 & 15U;

#line 68
    }
    else
    {

#line 68
        slotMask_1 = 15U;

#line 68
    }

    thread StySlots_0 sl_1;

#line 70
    uint s_4 = 0U;
    for(;;)
    {

#line 71
        if(s_4 < 4U)
        {
        }
        else
        {

#line 71
            break;
        }
        float3 _S119 = float3(0.0f) ;

#line 73
        (&sl_1)->u_1[s_4] = _S119;
        (&sl_1)->resp_0[s_4] = 0.0f;
        (&sl_1)->s_1[s_4] = _S119;
        (&sl_1)->dir_0[s_4] = _S119;
        (&sl_1)->lit_0[s_4] = 0.0f;

#line 71
        s_4 = s_4 + 1U;

#line 71
    }

#line 79
    if((layerFlags_1 & 1U) != 0U)
    {

#line 79
        s_4 = 0U;

        for(;;)
        {

#line 81
            if(s_4 < 4U)
            {
            }
            else
            {

#line 81
                break;
            }
            if((slotMask_1 & (1U << s_4)) == 0U)
            {

#line 84
                s_4 = s_4 + 1U;

#line 81
                continue;
            }


            uint so_0 = lo_0 + 17U + 12U * s_4;
            (&sl_1)->u_1[s_4] = float3((&kernelContext_3)->lighting_0[so_0], (&kernelContext_3)->lighting_0[so_0 + 1U], (&kernelContext_3)->lighting_0[so_0 + 2U]) * float3(invS_0) ;
            float lu_0 = (&kernelContext_3)->lighting_0[so_0 + 3U];

#line 87
            uint _S120 = s_4;

#line 87
            float _S121;
            if(lu_0 > 0.0f)
            {

#line 88
                _S121 = (&kernelContext_3)->lighting_0[so_0 + 4U] / lu_0;

#line 88
            }
            else
            {

#line 88
                _S121 = 0.0f;

#line 88
            }

#line 88
            (&sl_1)->resp_0[_S120] = _S121;
            float3 sp_1 = float3((&kernelContext_3)->lighting_0[so_0 + 5U], (&kernelContext_3)->lighting_0[so_0 + 6U], (&kernelContext_3)->lighting_0[so_0 + 7U]);
            (&sl_1)->s_1[s_4] = sp_1 * float3(invS_0) ;
            float wd_0 = lu_0 + styLum_0(sp_1);
            if(wd_0 > 0.0f)
            {
                float invWd_0 = 1.0f / wd_0;
                (&sl_1)->dir_0[s_4] = float3((&kernelContext_3)->lighting_0[so_0 + 8U], (&kernelContext_3)->lighting_0[so_0 + 9U], (&kernelContext_3)->lighting_0[so_0 + 10U]) * float3(invWd_0) ;
                (&sl_1)->lit_0[s_4] = (&kernelContext_3)->lighting_0[so_0 + 11U] * invWd_0;

#line 92
            }

#line 81
            s_4 = s_4 + 1U;

#line 81
        }

#line 79
    }

#line 102
    uint2 _S122 = tid_1.xy;

#line 102
    thread StySlots_0 _S123 = sl_1;

#line 102
    float3 _S124 = evalStylizePixel_0(_S122, w_3, h_4, pixel_1, matId_1, layerFlags_1, slotMask_1, directDiffuse_1, indirectDiffuse_1, physSpecular_1, transmission_1, emission_1, &_S123, &kernelContext_3);

    uint _S125 = 3U * pixel_1;

#line 104
    *((&kernelContext_3)->outColor_0+_S125) = _S124.x;
    *((&kernelContext_3)->outColor_0+(_S125 + 1U)) = _S124.y;
    *((&kernelContext_3)->outColor_0+(_S125 + 2U)) = _S124.z;
    return;
}

