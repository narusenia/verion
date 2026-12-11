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


#line 33 "shaders/include/stylize_core.slang"
float styLum_0(float3 c_0)
{

#line 33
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


#line 68 "shaders/include/stylize_core.slang"
float3 rampColor_0(float feather_0, float lightWrap_0, uint count_0, uint dataOff_0, float response_0, KernelContext_0 thread* kernelContext_0)
{
    float _S1 = clamp((response_0 + lightWrap_0) / (1.0f + lightWrap_0), 0.0f, 1.0f);
    uint palOff_0 = dataOff_0 + count_0;

#line 71
    float3 col_0 = float3(kernelContext_0->stylizeData_0[palOff_0], kernelContext_0->stylizeData_0[palOff_0 + 1U], kernelContext_0->stylizeData_0[palOff_0 + 2U]);

#line 71
    uint i_0 = 0U;

    for(;;)
    {

#line 73
        if(i_0 < count_0)
        {
        }
        else
        {

#line 73
            break;
        }
        float t_1 = kernelContext_0->stylizeData_0[dataOff_0 + i_0];
        uint _S2 = i_0 + 1U;

#line 76
        uint po_0 = palOff_0 + _S2 * 3U;
        float3 nextCol_0 = float3(kernelContext_0->stylizeData_0[po_0], kernelContext_0->stylizeData_0[po_0 + 1U], kernelContext_0->stylizeData_0[po_0 + 2U]);

#line 77
        float w_0;
        if(feather_0 > 0.0f)
        {

#line 78
            float _S3 = 0.5f * feather_0;

#line 78
            w_0 = smoothstepRust_0(t_1 - _S3, t_1 + _S3, _S1);

#line 78
        }
        else
        {

#line 78
            if(_S1 >= t_1)
            {

#line 78
                w_0 = 1.0f;

#line 78
            }
            else
            {

#line 78
                w_0 = 0.0f;

#line 78
            }

#line 78
        }
        float3 _S4 = col_0 + (nextCol_0 - col_0) * float3(w_0) ;

#line 73
        col_0 = _S4;

#line 73
        i_0 = _S2;

#line 73
    }

#line 81
    return col_0;
}


#line 35
float fmod6_0(float x_2)
{

#line 35
    return x_2 - 6.0f * floor(x_2 / 6.0f);
}


#line 43
float3 gradeColor_0(float3 c_1, float hueShift_0, float saturation_0, float value_0)
{
    float _S5 = c_1.x;

#line 45
    float _S6 = c_1.y;

#line 45
    float _S7 = c_1.z;

#line 45
    float _S8 = max(_S5, max(_S6, _S7));
    if(_S8 <= 0.0f)
    {

#line 47
        return c_1;
    }
    float chroma_0 = _S8 - min(_S5, min(_S6, _S7));
    float s_0 = chroma_0 / _S8;

#line 50
    float h_0;

    if(chroma_0 > 0.0f)
    {
        if(_S8 == _S5)
        {

#line 54
            h_0 = fmod6_0((_S6 - _S7) / chroma_0);

#line 54
        }
        else
        {

#line 56
            if(_S8 == _S6)
            {

#line 56
                h_0 = (_S7 - _S5) / chroma_0 + 2.0f;

#line 56
            }
            else
            {

#line 56
                h_0 = (_S5 - _S6) / chroma_0 + 4.0f;

#line 56
            }

#line 54
        }

#line 52
    }
    else
    {

#line 52
        h_0 = 0.0f;

#line 52
    }

#line 61
    float h_1 = fmod6_0(h_0 + hueShift_0 / 60.0f);


    float3 k_0 = float3(fmod6_0(5.0f + h_1), fmod6_0(3.0f + h_1), fmod6_0(1.0f + h_1));
    return float3((_S8 * value_0))  * (float3(1.0f)  - float3(min(s_0 * saturation_0, 1.0f))  * clamp(min(k_0, float3(4.0f)  - k_0), float3(0.0f) , float3(1.0f) ));
}


#line 84
float3 bilinearTex_0(uint texSlot_0, float u_0, float v_0, KernelContext_0 thread* kernelContext_1)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_1->stylizeTexInfo_0[ti_0];
    uint w_1 = kernelContext_1->stylizeTexInfo_0[ti_0 + 1U];
    uint h_2 = kernelContext_1->stylizeTexInfo_0[ti_0 + 2U];
    uint _S9 = w_1 - 1U;

#line 90
    float x_3 = clamp(u_0 * float(w_1) - 0.5f, 0.0f, float(_S9));
    uint _S10 = h_2 - 1U;

#line 91
    float y_0 = clamp(v_0 * float(h_2) - 0.5f, 0.0f, float(_S10));
    uint x0_0 = uint(x_3);
    uint y0_0 = uint(y_0);
    uint _S11 = min(x0_0 + 1U, _S9);



    uint _S12 = off_0 + y0_0 * w_1;

#line 98
    uint o00_0 = 3U * (_S12 + x0_0);
    uint o10_0 = 3U * (_S12 + _S11);
    uint _S13 = off_0 + min(y0_0 + 1U, _S10) * w_1;

#line 100
    uint o01_0 = 3U * (_S13 + x0_0);
    uint o11_0 = 3U * (_S13 + _S11);

#line 106
    float3 _S14 = float3((x_3 - float(x0_0))) ;

#line 106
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

#line 133
    uint _S15 = matId_0 - 1U;

#line 133
    uint ho_0 = _S15 * 20U;
    float _S16 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0])));
    float _S17 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 2U])));
    float _S18 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 5U])));
    uint _S19 = kernelContext_2->stylizeHeaders_0[ho_0 + 6U];
    uint _S20 = kernelContext_2->stylizeHeaders_0[ho_0 + 7U];

#line 140
    float3 n_0;


    if((layerFlags_0 & 8U) != 0U)
    {

#line 143
        uint _S21 = 3U * pixel_0;

#line 143
        n_0 = float3(kernelContext_2->normals_0[_S21], kernelContext_2->normals_0[_S21 + 1U], kernelContext_2->normals_0[_S21 + 2U]);

#line 143
    }
    else
    {

#line 143
        n_0 = float3(0.0f) ;

#line 143
    }

#line 143
    float3 albedo_0;


    if((layerFlags_0 & 16U) != 0U)
    {

#line 146
        uint _S22 = 4U * pixel_0;

#line 146
        albedo_0 = float3(kernelContext_2->albedoDepth_0[_S22], kernelContext_2->albedoDepth_0[_S22 + 1U], kernelContext_2->albedoDepth_0[_S22 + 2U]);

#line 146
    }
    else
    {

#line 146
        albedo_0 = float3(0.0f) ;

#line 146
    }


    float3 _S23 = float3(0.0f) ;
    float3 _S24 = float3(1.0f, 0.0f, 0.0f);
    float2 _S25 = float2(0.0f) ;

#line 151
    float3 view_0;

#line 151
    float3 camRight_0;

#line 151
    float2 normalView_0;
    if((layerFlags_0 & 2U) != 0U)
    {
        float tFov_0 = (as_type<float>((kernelContext_2->stylizeParams_0[4U])));
        float _S26 = float(w_2);

#line 155
        float _S27 = float(h_3);
        float3 dv_0 = float3((2.0f * (float(tid_0.x) + 0.5f) / _S26 - 1.0f + (as_type<float>((kernelContext_2->stylizeParams_0[5U])))) * (_S26 / _S27) * tFov_0, (1.0f - 2.0f * (float(tid_0.y) + 0.5f) / _S27 + (as_type<float>((kernelContext_2->stylizeParams_0[6U])))) * tFov_0, -1.0f);

#line 162
        float _S28 = (as_type<float>((kernelContext_2->stylizeParams_0[7U])));

#line 162
        float _S29 = (as_type<float>((kernelContext_2->stylizeParams_0[8U])));
        float _S30 = (as_type<float>((kernelContext_2->stylizeParams_0[10U])));

#line 163
        float _S31 = (as_type<float>((kernelContext_2->stylizeParams_0[11U])));
        float _S32 = (as_type<float>((kernelContext_2->stylizeParams_0[13U])));

#line 164
        float _S33 = (as_type<float>((kernelContext_2->stylizeParams_0[14U])));

        float3 camRight_1 = float3(_S28, _S30, _S32);

        float2 _S34 = float2(dot(n_0, camRight_1), dot(n_0, float3(_S29, _S31, _S33)));

#line 168
        view_0 = - float3(dot(float3(_S28, _S29, (as_type<float>((kernelContext_2->stylizeParams_0[9U])))), dv_0), dot(float3(_S30, _S31, (as_type<float>((kernelContext_2->stylizeParams_0[12U])))), dv_0), dot(float3(_S32, _S33, (as_type<float>((kernelContext_2->stylizeParams_0[15U])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;

#line 168
        normalView_0 = _S34;

#line 168
        camRight_0 = camRight_1;

#line 152
    }
    else
    {

#line 152
        view_0 = _S23;

#line 152
        normalView_0 = _S25;

#line 152
        camRight_0 = _S24;

#line 152
    }

#line 152
    float3 ambient_0;

#line 152
    float3 reflections_0;

#line 152
    uint li_0;

#line 152
    float reflectionKept_0;

#line 152
    float reflectionKept_1;

#line 152
    float totalW_0;

#line 172
    if(hGi_0 > 0.0f)
    {
        uint _S35 = kernelContext_2->stylizeParams_0[21U];

#line 174
        li_0 = 0U;

#line 174
        ambient_0 = _S23;

#line 174
        reflections_0 = _S23;


        for(;;)
        {

#line 177
            if(li_0 < 8U)
            {
            }
            else
            {

#line 177
                break;
            }
            uint ab_0 = (li_0 * _S35 + _S15) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 1U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = reflections_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 3U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 4U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 5U]))));

#line 177
            li_0 = li_0 + 1U;

#line 177
            ambient_0 = sumInd_0;

#line 177
            reflections_0 = sumAlb_0;

#line 177
        }

#line 184
        float _S36 = reflections_0.x;

#line 184
        if(_S36 > 9.99999997475242708e-07f)
        {

#line 184
            reflectionKept_0 = ambient_0.x / _S36;

#line 184
        }
        else
        {

#line 184
            reflectionKept_0 = 0.0f;

#line 184
        }
        float _S37 = reflections_0.y;

#line 185
        if(_S37 > 9.99999997475242708e-07f)
        {

#line 185
            reflectionKept_1 = ambient_0.y / _S37;

#line 185
        }
        else
        {

#line 185
            reflectionKept_1 = 0.0f;

#line 185
        }
        float _S38 = reflections_0.z;

#line 186
        if(_S38 > 9.99999997475242708e-07f)
        {

#line 186
            totalW_0 = ambient_0.z / _S38;

#line 186
        }
        else
        {

#line 186
            totalW_0 = 0.0f;

#line 186
        }

#line 186
        ambient_0 = float3(reflectionKept_0, reflectionKept_1, totalW_0);

#line 172
    }
    else
    {

#line 172
        ambient_0 = _S23;

#line 172
    }

#line 191
    float3 _S39 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );

#line 191
    float3 specular_0;


    if((layerFlags_0 & 4U) != 0U)
    {

#line 194
        li_0 = 0U;

#line 194
        reflections_0 = _S23;


        for(;;)
        {

#line 197
            if(li_0 < 4U)
            {
            }
            else
            {

#line 197
                break;
            }
            if((slotMask_0 & (1U << li_0)) == 0U)
            {

#line 200
                li_0 = li_0 + 1U;

#line 197
                continue;
            }

#line 197
            reflections_0 = reflections_0 + sl_0->s_1[li_0] * float3((max(dot(n_0, sl_0->dir_0[li_0]), 0.0f) * sl_0->lit_0[li_0])) ;

#line 197
            li_0 = li_0 + 1U;

#line 197
        }

#line 203
        float3 specular_1 = clamp(reflections_0, _S23, max(physSpecular_0, _S23));

#line 203
        reflections_0 = physSpecular_0 - specular_1;

#line 203
        specular_0 = specular_1;

#line 194
    }
    else
    {

#line 194
        reflections_0 = _S23;

#line 194
        specular_0 = physSpecular_0;

#line 194
    }

#line 206
    float _S40 = 1.0f - hRefl_0;

#line 206
    float3 diffuse_0 = directDiffuse_0;

#line 206
    li_0 = 0U;

#line 206
    float3 indirect_0 = _S39;

#line 206
    float3 added_0 = _S23;

#line 206
    reflectionKept_0 = _S40;


    for(;;)
    {

#line 209
        if(li_0 < _S20)
        {
        }
        else
        {

#line 209
            break;
        }
        uint lo2_0 = (_S19 + li_0) * 16U;
        uint kind_0 = kernelContext_2->stylizeLayers_0[lo2_0];

#line 212
        float3 indirect_1;

#line 212
        float3 added_1;

#line 212
        float3 diffuse_1;

#line 212
        uint s_2;
        if(kind_0 == 0U)
        {
            float _S41 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U])));
            float _S42 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
            uint _S43 = kernelContext_2->stylizeLayers_0[lo2_0 + 3U];
            uint _S44 = kernelContext_2->stylizeLayers_0[lo2_0 + 4U];

#line 218
            s_2 = 0U;

#line 218
            indirect_1 = _S23;

            for(;;)
            {

#line 220
                if(s_2 < 4U)
                {
                }
                else
                {

#line 220
                    break;
                }
                if((slotMask_0 & (1U << s_2)) == 0U)
                {

#line 223
                    s_2 = s_2 + 1U;

#line 220
                    continue;
                }

#line 220
                float3 _S45 = sl_0->u_1[s_2];

#line 220
                float3 _S46 = rampColor_0(_S41, _S42, _S43, _S44, sl_0->resp_0[s_2], kernelContext_2);

#line 220
                indirect_1 = indirect_1 + _S45 * _S46;

#line 220
                s_2 = s_2 + 1U;

#line 220
            }

#line 220
            diffuse_1 = mix(diffuse_0, indirect_1, float3(_S16) );

#line 220
            indirect_1 = indirect_0;

#line 220
            added_1 = added_0;

#line 220
            reflectionKept_1 = reflectionKept_0;

#line 213
        }
        else
        {

#line 213
            float3 specular_2;

#line 228
            if(kind_0 == 1U)
            {

#line 228
                s_2 = 0U;

#line 228
                indirect_1 = _S23;


                for(;;)
                {

#line 231
                    if(s_2 < 4U)
                    {
                    }
                    else
                    {

#line 231
                        break;
                    }
                    if((slotMask_0 & (1U << s_2)) != 0U)
                    {

#line 233
                        indirect_1 = indirect_1 + sl_0->u_1[s_2];

#line 233
                    }

#line 231
                    s_2 = s_2 + 1U;

#line 231
                }

#line 236
                float full_0 = styLum_0(indirect_1);
                if(full_0 > 9.99999997475242708e-07f)
                {

#line 237
                    reflectionKept_1 = clamp(1.0f - styLum_0(diffuse_0) / full_0, 0.0f, 1.0f);

#line 237
                }
                else
                {

#line 237
                    reflectionKept_1 = 0.0f;

#line 237
                }


                float3 _S47 = float3((reflectionKept_1 * _S18)) ;
                float3 _S48 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])))), _S47);

#line 241
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])))), _S47);

#line 241
                indirect_1 = _S48;

#line 241
                added_1 = added_0;

#line 241
                specular_2 = specular_0;

#line 241
                reflectionKept_1 = reflectionKept_0;

#line 228
            }
            else
            {

#line 228
                float lit_1;

#line 228
                bool hasInput_0;

#line 243
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                    float _S49 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                    if(rimStrength_0 > 0.0f)
                    {

#line 250
                        hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 250
                    }
                    else
                    {

#line 250
                        hasInput_0 = false;

#line 250
                    }

#line 250
                    if(hasInput_0)
                    {
                        float x_4 = 1.0f - max(dot(n_0, view_0), 0.0f);
                        float edge_0 = 1.0f - rimWidth_0;
                        if(rimFeather_0 > 0.0f)
                        {

#line 254
                            float _S50 = 0.5f * rimFeather_0;

#line 254
                            reflectionKept_1 = smoothstepRust_0(edge_0 - _S50, edge_0 + _S50, x_4);

#line 254
                        }
                        else
                        {

#line 254
                            if(x_4 >= edge_0)
                            {

#line 254
                                reflectionKept_1 = 1.0f;

#line 254
                            }
                            else
                            {

#line 254
                                reflectionKept_1 = 0.0f;

#line 254
                            }

#line 254
                        }

#line 254
                        s_2 = 0U;

#line 254
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 256
                            if(s_2 < 4U)
                            {
                            }
                            else
                            {

#line 256
                                break;
                            }
                            if((slotMask_0 & (1U << s_2)) != 0U)
                            {

#line 258
                                totalW_0 = totalW_0 + (styLum_0(sl_0->u_1[s_2]) + styLum_0(sl_0->s_1[s_2]));

#line 258
                            }

#line 256
                            s_2 = s_2 + 1U;

#line 256
                        }

#line 261
                        if(totalW_0 > 0.0f)
                        {

#line 261
                            uint s_3 = 0U;

#line 261
                            lit_1 = 0.0f;


                            for(;;)
                            {

#line 264
                                if(s_3 < 4U)
                                {
                                }
                                else
                                {

#line 264
                                    break;
                                }
                                if((slotMask_0 & (1U << s_3)) == 0U)
                                {

#line 267
                                    s_3 = s_3 + 1U;

#line 264
                                    continue;
                                }

#line 264
                                lit_1 = lit_1 + (styLum_0(sl_0->u_1[s_3]) + styLum_0(sl_0->s_1[s_3])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_0->dir_0[s_3]), 0.0f, 1.0f) - 1.0f) * _S49) * sl_0->lit_0[s_3];

#line 264
                                s_3 = s_3 + 1U;

#line 264
                            }

#line 264
                            indirect_1 = added_0 + rimCol_0 * float3((rimStrength_0 * reflectionKept_1 * lit_1)) ;

#line 261
                        }
                        else
                        {

#line 261
                            indirect_1 = added_0;

#line 261
                        }

#line 250
                    }
                    else
                    {

#line 250
                        indirect_1 = added_0;

#line 250
                    }

#line 207
                    float3 _S51 = indirect_1;

#line 207
                    diffuse_1 = diffuse_0;

#line 207
                    indirect_1 = indirect_0;

#line 207
                    added_1 = _S51;

#line 207
                    specular_2 = specular_0;

#line 207
                    reflectionKept_1 = reflectionKept_0;

#line 243
                }
                else
                {

#line 277
                    if(kind_0 == 3U)
                    {
                        uint texSlot_1 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));

#line 283
                            float3 _S52 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_2);

#line 283
                            float3 _S53 = float3(1.0f) ;



                            float _S54 = 1.0f - mcStrength_0;

#line 287
                            float3 _S55 = float3(_S54) ;

#line 287
                            float3 indirect_2 = indirect_0 * _S55;
                            float3 specular_3 = specular_0 * _S55;
                            float reflectionKept_2 = reflectionKept_0 * _S54;

#line 289
                            diffuse_1 = mix(diffuse_0, _S52 * (_S53 + (albedo_0 - _S53) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

#line 289
                            indirect_1 = indirect_2;

#line 289
                            added_1 = specular_3;

#line 289
                            reflectionKept_1 = reflectionKept_2;

#line 280
                        }
                        else
                        {

#line 280
                            diffuse_1 = diffuse_0;

#line 280
                            indirect_1 = indirect_0;

#line 280
                            added_1 = specular_0;

#line 280
                            reflectionKept_1 = reflectionKept_0;

#line 280
                        }

#line 277
                    }
                    else
                    {

#line 277
                        bool _S56;

#line 277
                        bool _S57;

#line 277
                        bool rightSide_0;

#line 292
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

#line 303
                                hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 303
                            }
                            else
                            {

#line 303
                                hasInput_0 = false;

#line 303
                            }

#line 303
                            if(hasInput_0)
                            {
                                if((dot(camRight_0, camRight_0)) > 0.5f)
                                {

#line 305
                                    indirect_1 = camRight_0;

#line 305
                                }
                                else
                                {

#line 305
                                    indirect_1 = _S24;

#line 305
                                }
                                float3 tx_0 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 309
                                        added_1 = _S24;

#line 309
                                    }
                                    else
                                    {

#line 309
                                        added_1 = float3(0.0f, 1.0f, 0.0f);

#line 309
                                    }

#line 309
                                    added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 307
                                }
                                else
                                {

#line 307
                                    added_1 = tx_0;

#line 307
                                }

#line 312
                                float3 tx_1 = normalize(added_1);
                                float3 _S63 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S64 = sin(rad_0);
                                float _S65 = cos(rad_0);

#line 316
                                s_2 = 0U;

#line 316
                                diffuse_1 = _S23;

                                for(;;)
                                {

#line 318
                                    if(s_2 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 318
                                        break;
                                    }
                                    if((slotMask_0 & (1U << s_2)) == 0U)
                                    {

#line 321
                                        s_2 = s_2 + 1U;

#line 318
                                        continue;
                                    }


                                    float3 hv_0 = sl_0->dir_0[s_2] + view_0;
                                    float len2_0 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                    {

#line 324
                                        _S56 = true;

#line 324
                                    }
                                    else
                                    {

#line 324
                                        _S56 = len2_0 < 9.99999993922529029e-09f;

#line 324
                                    }

#line 324
                                    if(_S56)
                                    {

#line 325
                                        s_2 = s_2 + 1U;

#line 318
                                        continue;
                                    }

#line 326
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_0)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 329
                                        s_2 = s_2 + 1U;

#line 318
                                        continue;
                                    }

#line 330
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S63);
                                    if(_S58 == 2U)
                                    {
                                        if(_S59 == 0U)
                                        {

#line 335
                                            s_2 = s_2 + 1U;

#line 318
                                            continue;
                                        }

#line 338
                                        float _S66 = max(sqrt(2.0f * _S60), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S65 * ox_0 + _S64 * oy_0) / _S66;
                                        float v_1 = 0.5f - 0.5f * (- _S64 * ox_0 + _S65 * oy_0) / _S66;
                                        if(u_2 < 0.0f)
                                        {

#line 341
                                            _S57 = true;

#line 341
                                        }
                                        else
                                        {

#line 341
                                            _S57 = u_2 > 1.0f;

#line 341
                                        }

#line 341
                                        if(_S57)
                                        {

#line 341
                                            rightSide_0 = true;

#line 341
                                        }
                                        else
                                        {

#line 341
                                            rightSide_0 = v_1 < 0.0f;

#line 341
                                        }

#line 341
                                        bool _S67;

#line 341
                                        if(rightSide_0)
                                        {

#line 341
                                            _S67 = true;

#line 341
                                        }
                                        else
                                        {

#line 341
                                            _S67 = v_1 > 1.0f;

#line 341
                                        }

#line 341
                                        if(_S67)
                                        {

#line 342
                                            s_2 = s_2 + 1U;

#line 318
                                            continue;
                                        }

#line 318
                                        float3 _S68 = bilinearTex_0(_S59, u_2, v_1, kernelContext_2);

#line 318
                                        diffuse_1 = diffuse_1 + _S68 * float3(sl_0->lit_0[s_2]) ;

#line 344
                                        s_2 = s_2 + 1U;

#line 318
                                        continue;
                                    }

#line 347
                                    if(_S58 == 0U)
                                    {

#line 347
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 347
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S59)));
                                        float a_0 = _S65 * ox_0 + _S64 * oy_0;
                                        float b_0 = - _S64 * ox_0 + _S65 * oy_0;

#line 355
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 347
                                    }

#line 359
                                    if(_S62 != 0U)
                                    {
                                        if(_S60 > 0.0f)
                                        {

#line 361
                                            totalW_0 = clamp(1.0f - reflectionKept_1 / _S60, 0.0f, 1.0f);

#line 361
                                        }
                                        else
                                        {

#line 361
                                            if(reflectionKept_1 <= 0.0f)
                                            {

#line 361
                                                totalW_0 = 1.0f;

#line 361
                                            }
                                            else
                                            {

#line 361
                                                totalW_0 = 0.0f;

#line 361
                                            }

#line 361
                                        }

#line 361
                                        float3 _S69 = rampColor_0((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_2->stylizeLayers_0[lo2_0 + 13U], kernelContext_2->stylizeLayers_0[lo2_0 + 14U], totalW_0, kernelContext_2);

#line 361
                                        specular_2 = _S69;

#line 359
                                    }
                                    else
                                    {


                                        if(_S61 > 0.0f)
                                        {
                                            float _S70 = 0.5f * _S61;

#line 366
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S60 - _S70, _S60 + _S70, reflectionKept_1))) ;

#line 364
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S60)
                                            {

#line 370
                                                totalW_0 = 1.0f;

#line 370
                                            }
                                            else
                                            {

#line 370
                                                totalW_0 = 0.0f;

#line 370
                                            }

#line 370
                                            specular_2 = float3(totalW_0) ;

#line 364
                                        }

#line 359
                                    }

#line 359
                                    diffuse_1 = diffuse_1 + specular_2 * float3(sl_0->lit_0[s_2]) ;

#line 318
                                    s_2 = s_2 + 1U;

#line 318
                                }

#line 318
                                indirect_1 = spCol_0 * float3(spStrength_0)  * diffuse_1;

#line 303
                            }
                            else
                            {

#line 303
                                indirect_1 = _S23;

#line 303
                            }

#line 376
                            float3 _S71 = mix(specular_0, indirect_1, float3(_S17) );

#line 376
                            diffuse_1 = diffuse_0;

#line 376
                            indirect_1 = _S71;

#line 292
                        }
                        else
                        {

#line 378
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

#line 388
                                float _S77 = kernelContext_2->uvSdf_0[_S76];

#line 388
                                float _S78 = kernelContext_2->uvSdf_0[_S76 + 1U];
                                float hitFaceSdf_0 = kernelContext_2->uvSdf_0[_S76 + 2U];
                                bool _S79 = texSlot_2 > 0U;

#line 390
                                if(_S79)
                                {

#line 390
                                    hasInput_0 = true;

#line 390
                                }
                                else
                                {

#line 390
                                    hasInput_0 = hitFaceSdf_0 >= 0.0f;

#line 390
                                }
                                if(fsStrength_0 > 0.0f)
                                {

#line 391
                                    _S56 = (dot(n_0, n_0)) >= 0.5f;

#line 391
                                }
                                else
                                {

#line 391
                                    _S56 = false;

#line 391
                                }

#line 391
                                if(_S56)
                                {

#line 391
                                    _S57 = hasInput_0;

#line 391
                                }
                                else
                                {

#line 391
                                    _S57 = false;

#line 391
                                }

#line 391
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

#line 403
                                        indirect_1 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 403
                                        added_1 = _S80;

#line 396
                                    }
                                    else
                                    {

#line 396
                                        indirect_1 = fwdLoc_0;

#line 396
                                        added_1 = rgtLoc_0;

#line 396
                                    }

#line 405
                                    float wfLen2_0 = dot(indirect_1, indirect_1);
                                    if(wfLen2_0 >= 9.999999960041972e-13f)
                                    {
                                        float3 wf_0 = indirect_1 * float3(rsqrt(wfLen2_0)) ;
                                        float3 wr1_0 = added_1 - wf_0 * float3(dot(added_1, wf_0)) ;
                                        float wrLen2_0 = dot(wr1_0, wr1_0);
                                        if(wrLen2_0 >= 9.999999960041972e-13f)
                                        {
                                            float3 _S81 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S82 = _S77 - floor(_S77);
                                            float _S83 = _S78 - floor(_S78);

#line 415
                                            s_2 = 0U;

#line 415
                                            diffuse_1 = _S23;

                                            for(;;)
                                            {

#line 417
                                                if(s_2 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 417
                                                    break;
                                                }
                                                if((slotMask_0 & (1U << s_2)) == 0U)
                                                {

#line 420
                                                    s_2 = s_2 + 1U;

#line 417
                                                    continue;
                                                }

#line 417
                                                float3 _S84 = sl_0->dir_0[s_2];

#line 422
                                                if((dot(sl_0->dir_0[s_2], sl_0->dir_0[s_2])) < 9.99999997475242708e-07f)
                                                {

#line 422
                                                    diffuse_1 = diffuse_1 + sl_0->u_1[s_2] * float3(sl_0->resp_0[s_2]) ;


                                                    s_2 = s_2 + 1U;

#line 417
                                                    continue;
                                                }

#line 427
                                                float lx_0 = dot(_S84, _S81);
                                                float lz_0 = dot(_S84, wf_0);
                                                float hlen2_0 = lx_0 * lx_0 + lz_0 * lz_0;
                                                if(hlen2_0 > 9.999999960041972e-13f)
                                                {

#line 430
                                                    reflectionKept_1 = clamp(lz_0 * rsqrt(hlen2_0), -1.0f, 1.0f);

#line 430
                                                }
                                                else
                                                {

#line 430
                                                    reflectionKept_1 = 0.0f;

#line 430
                                                }
                                                if(_S75)
                                                {

#line 431
                                                    rightSide_0 = lx_0 < 0.0f;

#line 431
                                                }
                                                else
                                                {

#line 431
                                                    rightSide_0 = lx_0 >= 0.0f;

#line 431
                                                }
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S74, 0.0f, 1.0f);

                                                if(_S79)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 436
                                                        totalW_0 = _S82;

#line 436
                                                    }
                                                    else
                                                    {

#line 436
                                                        totalW_0 = 1.0f - _S82;

#line 436
                                                    }

#line 436
                                                    float3 _S85 = bilinearTex_0(texSlot_2, totalW_0, _S83, kernelContext_2);

#line 436
                                                    totalW_0 = _S85.x;

#line 434
                                                }
                                                else
                                                {

#line 441
                                                    float sc_0 = clamp(hitFaceSdf_0, 0.0f, 1.0f);
                                                    if(rightSide_0)
                                                    {

#line 442
                                                        totalW_0 = sc_0;

#line 442
                                                    }
                                                    else
                                                    {

#line 442
                                                        totalW_0 = 1.0f - sc_0;

#line 442
                                                    }

#line 434
                                                }

#line 445
                                                if(_S73 > 0.0f)
                                                {

#line 445
                                                    float _S86 = 0.5f * _S73;

#line 445
                                                    lit_1 = smoothstepRust_0(thresh_0 - _S86, thresh_0 + _S86, totalW_0);

#line 445
                                                }
                                                else
                                                {

#line 446
                                                    if(totalW_0 >= thresh_0)
                                                    {

#line 446
                                                        lit_1 = 1.0f;

#line 446
                                                    }
                                                    else
                                                    {

#line 446
                                                        lit_1 = 0.0f;

#line 446
                                                    }

#line 445
                                                }

#line 445
                                                diffuse_1 = diffuse_1 + sl_0->u_1[s_2] * (_S72 + (float3(1.0f)  - _S72) * float3((lit_1 * sl_0->lit_0[s_2])) );

#line 417
                                                s_2 = s_2 + 1U;

#line 417
                                            }

#line 417
                                            diffuse_1 = mix(diffuse_0, diffuse_1, float3((_S16 * fsStrength_0)) );

#line 411
                                        }
                                        else
                                        {

#line 411
                                            diffuse_1 = diffuse_0;

#line 411
                                        }

#line 406
                                    }
                                    else
                                    {

#line 406
                                        diffuse_1 = diffuse_0;

#line 406
                                    }

#line 391
                                }
                                else
                                {

#line 391
                                    diffuse_1 = diffuse_0;

#line 391
                                }

#line 391
                                indirect_1 = specular_0;

#line 378
                            }
                            else
                            {

#line 456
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

#line 470
                                    if(_S91)
                                    {

#line 470
                                        hasInput_0 = true;

#line 470
                                    }
                                    else
                                    {

#line 470
                                        hasInput_0 = secStr_0 > 0.0f;

#line 470
                                    }

#line 470
                                    if(hasInput_0)
                                    {

#line 470
                                        _S56 = (dot(n_0, n_0)) >= 0.5f;

#line 470
                                    }
                                    else
                                    {

#line 470
                                        _S56 = false;

#line 470
                                    }

#line 470
                                    if(_S56)
                                    {
                                        uint _S92 = 3U * pixel_0;

#line 472
                                        uint _S93 = _S92 + 1U;

#line 472
                                        float3 hitTangent_0 = float3(kernelContext_2->tangents_0[_S92], kernelContext_2->tangents_0[_S93], kernelContext_2->tangents_0[_S92 + 2U]);

                                        if((dot(hitTangent_0, hitTangent_0)) > 0.25f)
                                        {

#line 474
                                            indirect_1 = hitTangent_0;

#line 474
                                        }
                                        else
                                        {

#line 475
                                            if((abs(n_0.y)) < 0.89999997615814209f)
                                            {

#line 475
                                                ambient_0 = float3(0.0f, 1.0f, 0.0f);

#line 475
                                            }
                                            else
                                            {

#line 475
                                                ambient_0 = _S24;

#line 475
                                            }

#line 475
                                            indirect_1 = ambient_0;

#line 474
                                        }

                                        float3 t_2 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;
                                        if((dot(t_2, t_2)) < 9.99999993922529029e-09f)
                                        {
                                            if((abs(n_0.x)) < 0.89999997615814209f)
                                            {

#line 479
                                                added_1 = _S24;

#line 479
                                            }
                                            else
                                            {

#line 479
                                                added_1 = float3(0.0f, 1.0f, 0.0f);

#line 479
                                            }

#line 479
                                            added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 477
                                        }
                                        else
                                        {

#line 477
                                            added_1 = t_2;

#line 477
                                        }

#line 482
                                        float3 t_3 = normalize(added_1);

                                        float rad_1 = radians_0(hAngle_0);
                                        float3 tDir_0 = float3(cos(rad_1))  * t_3 + float3(sin(rad_1))  * cross(n_0, t_3);


                                        if(shiftTex_0 > 0U)
                                        {
                                            float _S94 = kernelContext_2->uvSdf_0[_S92];

#line 490
                                            float _S95 = kernelContext_2->uvSdf_0[_S93];

#line 490
                                            float3 _S96 = bilinearTex_0(shiftTex_0, _S94 - floor(_S94), _S95 - floor(_S95), kernelContext_2);

#line 490
                                            reflectionKept_1 = (_S96.x - 0.5f) * hShiftScale_0;

#line 488
                                        }
                                        else
                                        {

#line 488
                                            reflectionKept_1 = 0.0f;

#line 488
                                        }

#line 495
                                        float3 t1v_0 = tDir_0 + n_0 * float3((hShift_0 + reflectionKept_1)) ;
                                        float3 _S97 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S98 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 498
                                        s_2 = 0U;

#line 498
                                        diffuse_1 = _S23;

                                        for(;;)
                                        {

#line 500
                                            if(s_2 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 500
                                                break;
                                            }
                                            if((slotMask_0 & (1U << s_2)) == 0U)
                                            {

#line 503
                                                s_2 = s_2 + 1U;

#line 500
                                                continue;
                                            }


                                            float3 hv_1 = sl_0->dir_0[s_2] + view_0;
                                            float len2_1 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                            {

#line 506
                                                _S57 = true;

#line 506
                                            }
                                            else
                                            {

#line 506
                                                _S57 = len2_1 < 9.99999993922529029e-09f;

#line 506
                                            }

#line 506
                                            if(_S57)
                                            {

#line 507
                                                s_2 = s_2 + 1U;

#line 500
                                                continue;
                                            }

#line 508
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_1)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 510
                                                s_2 = s_2 + 1U;

#line 500
                                                continue;
                                            }

#line 511
                                            if(_S91)
                                            {
                                                float td1_0 = clamp(dot(_S97, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S89 > 0.0f)
                                                {

#line 516
                                                    float _S99 = 0.5f * _S89;

#line 516
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S88 - _S99, _S88 + _S99, x1_0);

#line 516
                                                }
                                                else
                                                {

#line 517
                                                    if(x1_0 <= _S88)
                                                    {

#line 517
                                                        totalW_0 = 1.0f;

#line 517
                                                    }
                                                    else
                                                    {

#line 517
                                                        totalW_0 = 0.0f;

#line 517
                                                    }

#line 516
                                                }

#line 516
                                                specular_2 = diffuse_1 + _S87 * float3((hStr_0 * totalW_0 * sl_0->lit_0[s_2])) ;

#line 511
                                            }
                                            else
                                            {

#line 511
                                                specular_2 = diffuse_1;

#line 511
                                            }

#line 511
                                            float3 hairSp_0;

#line 520
                                            if(secStr_0 > 0.0f)
                                            {
                                                float td2_0 = clamp(dot(_S98, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S89 > 0.0f)
                                                {

#line 525
                                                    float _S100 = 0.5f * _S89;

#line 525
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S88 - _S100, _S88 + _S100, x2_0);

#line 525
                                                }
                                                else
                                                {

#line 526
                                                    if(x2_0 <= _S88)
                                                    {

#line 526
                                                        totalW_0 = 1.0f;

#line 526
                                                    }
                                                    else
                                                    {

#line 526
                                                        totalW_0 = 0.0f;

#line 526
                                                    }

#line 525
                                                }

#line 525
                                                hairSp_0 = specular_2 + _S90 * float3((secStr_0 * totalW_0 * sl_0->lit_0[s_2])) ;

#line 520
                                            }
                                            else
                                            {

#line 520
                                                hairSp_0 = specular_2;

#line 520
                                            }

#line 520
                                            diffuse_1 = hairSp_0;

#line 500
                                            s_2 = s_2 + 1U;

#line 500
                                        }

#line 470
                                    }
                                    else
                                    {

#line 470
                                        diffuse_1 = _S23;

#line 470
                                    }

#line 470
                                    indirect_1 = mix(specular_0, diffuse_1, float3(_S17) );

#line 456
                                }
                                else
                                {

#line 456
                                    indirect_1 = specular_0;

#line 456
                                }

#line 456
                                diffuse_1 = diffuse_0;

#line 378
                            }

#line 292
                        }

#line 192
                        float3 _S101 = indirect_1;

#line 192
                        indirect_1 = indirect_0;

#line 192
                        added_1 = _S101;

#line 192
                        reflectionKept_1 = reflectionKept_0;

#line 277
                    }

#line 192
                    float3 _S102 = added_1;

#line 192
                    added_1 = added_0;

#line 192
                    specular_2 = _S102;

#line 243
                }

#line 228
            }

#line 228
            specular_0 = specular_2;

#line 213
        }

#line 209
        uint _S103 = li_0 + 1U;

#line 209
        diffuse_0 = diffuse_1;

#line 209
        li_0 = _S103;

#line 209
        indirect_0 = indirect_1;

#line 209
        added_0 = added_1;

#line 209
        reflectionKept_0 = reflectionKept_1;

#line 209
    }

#line 535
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
    uint _S104 = tid_1.x;

#line 30
    bool _S105;

#line 30
    if(_S104 >= w_3)
    {

#line 30
        _S105 = true;

#line 30
    }
    else
    {

#line 30
        _S105 = (tid_1.y) >= h_4;

#line 30
    }

#line 30
    if(_S105)
    {

#line 31
        return;
    }

#line 32
    uint pixel_1 = tid_1.y * w_3 + _S104;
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
        _S105 = true;

#line 46
    }
    else
    {

#line 46
        _S105 = matId_1 > ((&kernelContext_3)->stylizeParams_0)[21U];

#line 46
    }

#line 46
    if(_S105)
    {
        float3 sum_0 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S106 = 3U * pixel_1;

#line 49
        *((&kernelContext_3)->outColor_0+_S106) = sum_0.x;
        *((&kernelContext_3)->outColor_0+(_S106 + 1U)) = sum_0.y;
        *((&kernelContext_3)->outColor_0+(_S106 + 2U)) = sum_0.z;
        return;
    }



    uint layerFlags_1 = (&kernelContext_3)->stylizeHeaders_0[(matId_1 - 1U) * 20U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 sum_1 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S107 = 3U * pixel_1;

#line 61
        *((&kernelContext_3)->outColor_0+_S107) = sum_1.x;
        *((&kernelContext_3)->outColor_0+(_S107 + 1U)) = sum_1.y;
        *((&kernelContext_3)->outColor_0+(_S107 + 2U)) = sum_1.z;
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
        float3 _S108 = float3(0.0f) ;

#line 73
        (&sl_1)->u_1[s_4] = _S108;
        (&sl_1)->resp_0[s_4] = 0.0f;
        (&sl_1)->s_1[s_4] = _S108;
        (&sl_1)->dir_0[s_4] = _S108;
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
            uint _S109 = s_4;

#line 87
            float _S110;
            if(lu_0 > 0.0f)
            {

#line 88
                _S110 = (&kernelContext_3)->lighting_0[so_0 + 4U] / lu_0;

#line 88
            }
            else
            {

#line 88
                _S110 = 0.0f;

#line 88
            }

#line 88
            (&sl_1)->resp_0[_S109] = _S110;
            float3 sp_0 = float3((&kernelContext_3)->lighting_0[so_0 + 5U], (&kernelContext_3)->lighting_0[so_0 + 6U], (&kernelContext_3)->lighting_0[so_0 + 7U]);
            (&sl_1)->s_1[s_4] = sp_0 * float3(invS_0) ;
            float wd_0 = lu_0 + styLum_0(sp_0);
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
    uint2 _S111 = tid_1.xy;

#line 102
    thread StySlots_0 _S112 = sl_1;

#line 102
    float3 _S113 = evalStylizePixel_0(_S111, w_3, h_4, pixel_1, matId_1, layerFlags_1, slotMask_1, directDiffuse_1, indirectDiffuse_1, physSpecular_1, transmission_1, emission_1, &_S112, &kernelContext_3);

    uint _S114 = 3U * pixel_1;

#line 104
    *((&kernelContext_3)->outColor_0+_S114) = _S113.x;
    *((&kernelContext_3)->outColor_0+(_S114 + 1U)) = _S113.y;
    *((&kernelContext_3)->outColor_0+(_S114 + 2U)) = _S113.z;
    return;
}

