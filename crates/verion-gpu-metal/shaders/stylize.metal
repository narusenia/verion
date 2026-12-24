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
    float depthBand_0;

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
            depthBand_0 = ambient_0.z / _S38;

#line 186
        }
        else
        {

#line 186
            depthBand_0 = 0.0f;

#line 186
        }

#line 186
        ambient_0 = float3(reflectionKept_0, reflectionKept_1, depthBand_0);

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
                float totalW_0;

#line 228
                bool hasInput_0;

#line 228
                bool _S49;

#line 243
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                    float _S50 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                    float depthWidth_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U])));
                    float depthThresh_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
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

                        if(rimWidth_0 > 0.0f)
                        {
                            float x_4 = 1.0f - max(dot(n_0, view_0), 0.0f);
                            float edge_0 = 1.0f - rimWidth_0;

                            if(rimFeather_0 > 0.0f)
                            {

#line 260
                                float _S51 = 0.5f * rimFeather_0;

#line 260
                                reflectionKept_1 = smoothstepRust_0(edge_0 - _S51, edge_0 + _S51, x_4);

#line 260
                            }
                            else
                            {

#line 261
                                if(x_4 >= edge_0)
                                {

#line 261
                                    reflectionKept_1 = 1.0f;

#line 261
                                }
                                else
                                {

#line 261
                                    reflectionKept_1 = 0.0f;

#line 261
                                }

#line 260
                            }

#line 255
                        }
                        else
                        {

#line 255
                            reflectionKept_1 = 0.0f;

#line 255
                        }

#line 264
                        if(depthWidth_0 > 0.0f)
                        {
                            float myDepth_0 = kernelContext_2->albedoDepth_0[4U * pixel_0 + 3U];
                            float2 dir2_0 = float2(normalView_0.x, - normalView_0.y);
                            float len2_0 = dot(dir2_0, dir2_0);
                            if(myDepth_0 > 0.0f)
                            {

#line 269
                                _S49 = len2_0 > 9.99999997475242708e-07f;

#line 269
                            }
                            else
                            {

#line 269
                                _S49 = false;

#line 269
                            }

#line 269
                            if(_S49)
                            {
                                float2 stepPx_0 = dir2_0 * float2((rsqrt(len2_0) * depthWidth_0)) ;



                                float nDepth_0 = kernelContext_2->albedoDepth_0[4U * (uint(clamp(int(round(float(tid_0.y) + stepPx_0.y)), int(0), int(h_3) - int(1))) * w_2 + uint(clamp(int(round(float(tid_0.x) + stepPx_0.x)), int(0), int(w_2) - int(1)))) + 3U];
                                if(nDepth_0 <= 0.0f)
                                {

#line 276
                                    depthBand_0 = 1.0f;

#line 276
                                }
                                else
                                {



                                    float rel_0 = (nDepth_0 - myDepth_0) / max(myDepth_0, 9.99999997475242708e-07f);

                                    if(rimFeather_0 > 0.0f)
                                    {

#line 284
                                        depthBand_0 = smoothstepRust_0(depthThresh_0, depthThresh_0 + max(depthThresh_0 * rimFeather_0, 9.9999997473787516e-05f), rel_0);

#line 284
                                    }
                                    else
                                    {

#line 285
                                        if(rel_0 > depthThresh_0)
                                        {

#line 285
                                            depthBand_0 = 1.0f;

#line 285
                                        }
                                        else
                                        {

#line 285
                                            depthBand_0 = 0.0f;

#line 285
                                        }

#line 284
                                    }

#line 276
                                }

#line 269
                            }
                            else
                            {

#line 269
                                depthBand_0 = 0.0f;

#line 269
                            }

#line 264
                        }
                        else
                        {

#line 264
                            depthBand_0 = 0.0f;

#line 264
                        }

#line 289
                        float _S52 = max(reflectionKept_1, depthBand_0);

#line 289
                        s_2 = 0U;

#line 289
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 291
                            if(s_2 < 4U)
                            {
                            }
                            else
                            {

#line 291
                                break;
                            }
                            if((slotMask_0 & (1U << s_2)) != 0U)
                            {

#line 293
                                totalW_0 = totalW_0 + (styLum_0(sl_0->u_1[s_2]) + styLum_0(sl_0->s_1[s_2]));

#line 293
                            }

#line 291
                            s_2 = s_2 + 1U;

#line 291
                        }

#line 296
                        if(totalW_0 > 0.0f)
                        {

#line 296
                            _S49 = _S52 > 0.0f;

#line 296
                        }
                        else
                        {

#line 296
                            _S49 = false;

#line 296
                        }

#line 296
                        if(_S49)
                        {

#line 296
                            uint s_3 = 0U;

#line 296
                            float lit_1 = 0.0f;


                            for(;;)
                            {

#line 299
                                if(s_3 < 4U)
                                {
                                }
                                else
                                {

#line 299
                                    break;
                                }
                                if((slotMask_0 & (1U << s_3)) == 0U)
                                {

#line 302
                                    s_3 = s_3 + 1U;

#line 299
                                    continue;
                                }

#line 299
                                lit_1 = lit_1 + (styLum_0(sl_0->u_1[s_3]) + styLum_0(sl_0->s_1[s_3])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_0->dir_0[s_3]), 0.0f, 1.0f) - 1.0f) * _S50) * sl_0->lit_0[s_3];

#line 299
                                s_3 = s_3 + 1U;

#line 299
                            }

#line 299
                            indirect_1 = added_0 + rimCol_0 * float3((rimStrength_0 * _S52 * lit_1)) ;

#line 296
                        }
                        else
                        {

#line 296
                            indirect_1 = added_0;

#line 296
                        }

#line 252
                    }
                    else
                    {

#line 252
                        indirect_1 = added_0;

#line 252
                    }

#line 207
                    float3 _S53 = indirect_1;

#line 207
                    diffuse_1 = diffuse_0;

#line 207
                    indirect_1 = indirect_0;

#line 207
                    added_1 = _S53;

#line 207
                    specular_2 = specular_0;

#line 207
                    reflectionKept_1 = reflectionKept_0;

#line 243
                }
                else
                {

#line 312
                    if(kind_0 == 3U)
                    {
                        uint texSlot_1 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));

#line 318
                            float3 _S54 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_2);

#line 318
                            float3 _S55 = float3(1.0f) ;



                            float _S56 = 1.0f - mcStrength_0;

#line 322
                            float3 _S57 = float3(_S56) ;

#line 322
                            float3 indirect_2 = indirect_0 * _S57;
                            float3 specular_3 = specular_0 * _S57;
                            float reflectionKept_2 = reflectionKept_0 * _S56;

#line 324
                            diffuse_1 = mix(diffuse_0, _S54 * (_S55 + (albedo_0 - _S55) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

#line 324
                            indirect_1 = indirect_2;

#line 324
                            added_1 = specular_3;

#line 324
                            reflectionKept_1 = reflectionKept_2;

#line 315
                        }
                        else
                        {

#line 315
                            diffuse_1 = diffuse_0;

#line 315
                            indirect_1 = indirect_0;

#line 315
                            added_1 = specular_0;

#line 315
                            reflectionKept_1 = reflectionKept_0;

#line 315
                        }

#line 312
                    }
                    else
                    {

#line 312
                        bool _S58;

#line 312
                        bool rightSide_0;

#line 327
                        if(kind_0 == 4U)
                        {
                            uint _S59 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                            uint _S60 = kernelContext_2->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));
                            float _S61 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                            float _S62 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S63 = kernelContext_2->stylizeLayers_0[lo2_0 + 10U];

                            if(spStrength_0 > 0.0f)
                            {

#line 338
                                hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 338
                            }
                            else
                            {

#line 338
                                hasInput_0 = false;

#line 338
                            }

#line 338
                            if(hasInput_0)
                            {
                                if((dot(camRight_0, camRight_0)) > 0.5f)
                                {

#line 340
                                    indirect_1 = camRight_0;

#line 340
                                }
                                else
                                {

#line 340
                                    indirect_1 = _S24;

#line 340
                                }
                                float3 tx_0 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 344
                                        added_1 = _S24;

#line 344
                                    }
                                    else
                                    {

#line 344
                                        added_1 = float3(0.0f, 1.0f, 0.0f);

#line 344
                                    }

#line 344
                                    added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 342
                                }
                                else
                                {

#line 342
                                    added_1 = tx_0;

#line 342
                                }

#line 347
                                float3 tx_1 = normalize(added_1);
                                float3 _S64 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S65 = sin(rad_0);
                                float _S66 = cos(rad_0);

#line 351
                                s_2 = 0U;

#line 351
                                diffuse_1 = _S23;

                                for(;;)
                                {

#line 353
                                    if(s_2 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 353
                                        break;
                                    }
                                    if((slotMask_0 & (1U << s_2)) == 0U)
                                    {

#line 356
                                        s_2 = s_2 + 1U;

#line 353
                                        continue;
                                    }


                                    float3 hv_0 = sl_0->dir_0[s_2] + view_0;
                                    float len2_1 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                    {

#line 359
                                        _S49 = true;

#line 359
                                    }
                                    else
                                    {

#line 359
                                        _S49 = len2_1 < 9.99999993922529029e-09f;

#line 359
                                    }

#line 359
                                    if(_S49)
                                    {

#line 360
                                        s_2 = s_2 + 1U;

#line 353
                                        continue;
                                    }

#line 361
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_1)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 364
                                        s_2 = s_2 + 1U;

#line 353
                                        continue;
                                    }

#line 365
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S64);
                                    if(_S59 == 2U)
                                    {
                                        if(_S60 == 0U)
                                        {

#line 370
                                            s_2 = s_2 + 1U;

#line 353
                                            continue;
                                        }

#line 373
                                        float _S67 = max(sqrt(2.0f * _S61), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S66 * ox_0 + _S65 * oy_0) / _S67;
                                        float v_1 = 0.5f - 0.5f * (- _S65 * ox_0 + _S66 * oy_0) / _S67;
                                        if(u_2 < 0.0f)
                                        {

#line 376
                                            _S58 = true;

#line 376
                                        }
                                        else
                                        {

#line 376
                                            _S58 = u_2 > 1.0f;

#line 376
                                        }

#line 376
                                        if(_S58)
                                        {

#line 376
                                            rightSide_0 = true;

#line 376
                                        }
                                        else
                                        {

#line 376
                                            rightSide_0 = v_1 < 0.0f;

#line 376
                                        }

#line 376
                                        bool _S68;

#line 376
                                        if(rightSide_0)
                                        {

#line 376
                                            _S68 = true;

#line 376
                                        }
                                        else
                                        {

#line 376
                                            _S68 = v_1 > 1.0f;

#line 376
                                        }

#line 376
                                        if(_S68)
                                        {

#line 377
                                            s_2 = s_2 + 1U;

#line 353
                                            continue;
                                        }

#line 353
                                        float3 _S69 = bilinearTex_0(_S60, u_2, v_1, kernelContext_2);

#line 353
                                        diffuse_1 = diffuse_1 + _S69 * float3(sl_0->lit_0[s_2]) ;

#line 379
                                        s_2 = s_2 + 1U;

#line 353
                                        continue;
                                    }

#line 382
                                    if(_S59 == 0U)
                                    {

#line 382
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 382
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S60)));
                                        float a_0 = _S66 * ox_0 + _S65 * oy_0;
                                        float b_0 = - _S65 * ox_0 + _S66 * oy_0;

#line 390
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 382
                                    }

#line 394
                                    if(_S63 != 0U)
                                    {
                                        if(_S61 > 0.0f)
                                        {

#line 396
                                            depthBand_0 = clamp(1.0f - reflectionKept_1 / _S61, 0.0f, 1.0f);

#line 396
                                        }
                                        else
                                        {

#line 396
                                            if(reflectionKept_1 <= 0.0f)
                                            {

#line 396
                                                depthBand_0 = 1.0f;

#line 396
                                            }
                                            else
                                            {

#line 396
                                                depthBand_0 = 0.0f;

#line 396
                                            }

#line 396
                                        }

#line 396
                                        float3 _S70 = rampColor_0((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_2->stylizeLayers_0[lo2_0 + 13U], kernelContext_2->stylizeLayers_0[lo2_0 + 14U], depthBand_0, kernelContext_2);

#line 396
                                        specular_2 = _S70;

#line 394
                                    }
                                    else
                                    {


                                        if(_S62 > 0.0f)
                                        {
                                            float _S71 = 0.5f * _S62;

#line 401
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S61 - _S71, _S61 + _S71, reflectionKept_1))) ;

#line 399
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S61)
                                            {

#line 405
                                                depthBand_0 = 1.0f;

#line 405
                                            }
                                            else
                                            {

#line 405
                                                depthBand_0 = 0.0f;

#line 405
                                            }

#line 405
                                            specular_2 = float3(depthBand_0) ;

#line 399
                                        }

#line 394
                                    }

#line 394
                                    diffuse_1 = diffuse_1 + specular_2 * float3(sl_0->lit_0[s_2]) ;

#line 353
                                    s_2 = s_2 + 1U;

#line 353
                                }

#line 353
                                indirect_1 = spCol_0 * float3(spStrength_0)  * diffuse_1;

#line 338
                            }
                            else
                            {

#line 338
                                indirect_1 = _S23;

#line 338
                            }

#line 411
                            float3 _S72 = mix(specular_0, indirect_1, float3(_S17) );

#line 411
                            diffuse_1 = diffuse_0;

#line 411
                            indirect_1 = _S72;

#line 327
                        }
                        else
                        {

#line 413
                            if(kind_0 == 5U)
                            {
                                uint texSlot_2 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                float3 fwdLoc_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))));
                                float3 rgtLoc_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U]))));
                                float3 _S73 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 10U]))));
                                float _S74 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U])));
                                float _S75 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U])));
                                float fsStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 13U])));
                                bool _S76 = kernelContext_2->stylizeLayers_0[lo2_0 + 14U] != 0U;
                                uint _S77 = 3U * pixel_0;

#line 423
                                float _S78 = kernelContext_2->uvSdf_0[_S77];

#line 423
                                float _S79 = kernelContext_2->uvSdf_0[_S77 + 1U];
                                float hitFaceSdf_0 = kernelContext_2->uvSdf_0[_S77 + 2U];
                                bool _S80 = texSlot_2 > 0U;

#line 425
                                if(_S80)
                                {

#line 425
                                    hasInput_0 = true;

#line 425
                                }
                                else
                                {

#line 425
                                    hasInput_0 = hitFaceSdf_0 >= 0.0f;

#line 425
                                }
                                if(fsStrength_0 > 0.0f)
                                {

#line 426
                                    _S49 = (dot(n_0, n_0)) >= 0.5f;

#line 426
                                }
                                else
                                {

#line 426
                                    _S49 = false;

#line 426
                                }

#line 426
                                if(_S49)
                                {

#line 426
                                    _S58 = hasInput_0;

#line 426
                                }
                                else
                                {

#line 426
                                    _S58 = false;

#line 426
                                }

#line 426
                                if(_S58)
                                {
                                    uint objId_0 = kernelContext_2->objectIds_0[pixel_0];


                                    if(objId_0 > 0U)
                                    {
                                        uint ib_0 = (objId_0 - 1U) * 16U + 4U;
                                        float3 m0_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 1U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 2U]))));
                                        float3 m1_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0 + 4U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 5U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 6U]))));
                                        float3 m2_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0 + 8U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 9U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 10U]))));

                                        float3 _S81 = float3(dot(m0_0, rgtLoc_0), dot(m1_0, rgtLoc_0), dot(m2_0, rgtLoc_0));

#line 438
                                        indirect_1 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 438
                                        added_1 = _S81;

#line 431
                                    }
                                    else
                                    {

#line 431
                                        indirect_1 = fwdLoc_0;

#line 431
                                        added_1 = rgtLoc_0;

#line 431
                                    }

#line 440
                                    float wfLen2_0 = dot(indirect_1, indirect_1);
                                    if(wfLen2_0 >= 9.999999960041972e-13f)
                                    {
                                        float3 wf_0 = indirect_1 * float3(rsqrt(wfLen2_0)) ;
                                        float3 wr1_0 = added_1 - wf_0 * float3(dot(added_1, wf_0)) ;
                                        float wrLen2_0 = dot(wr1_0, wr1_0);
                                        if(wrLen2_0 >= 9.999999960041972e-13f)
                                        {
                                            float3 _S82 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S83 = _S78 - floor(_S78);
                                            float _S84 = _S79 - floor(_S79);

#line 450
                                            s_2 = 0U;

#line 450
                                            diffuse_1 = _S23;

                                            for(;;)
                                            {

#line 452
                                                if(s_2 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 452
                                                    break;
                                                }
                                                if((slotMask_0 & (1U << s_2)) == 0U)
                                                {

#line 455
                                                    s_2 = s_2 + 1U;

#line 452
                                                    continue;
                                                }

#line 452
                                                float3 _S85 = sl_0->dir_0[s_2];

#line 457
                                                if((dot(sl_0->dir_0[s_2], sl_0->dir_0[s_2])) < 9.99999997475242708e-07f)
                                                {

#line 457
                                                    diffuse_1 = diffuse_1 + sl_0->u_1[s_2] * float3(sl_0->resp_0[s_2]) ;


                                                    s_2 = s_2 + 1U;

#line 452
                                                    continue;
                                                }

#line 462
                                                float lx_0 = dot(_S85, _S82);
                                                float lz_0 = dot(_S85, wf_0);
                                                float hlen2_0 = lx_0 * lx_0 + lz_0 * lz_0;
                                                if(hlen2_0 > 9.999999960041972e-13f)
                                                {

#line 465
                                                    reflectionKept_1 = clamp(lz_0 * rsqrt(hlen2_0), -1.0f, 1.0f);

#line 465
                                                }
                                                else
                                                {

#line 465
                                                    reflectionKept_1 = 0.0f;

#line 465
                                                }
                                                if(_S76)
                                                {

#line 466
                                                    rightSide_0 = lx_0 < 0.0f;

#line 466
                                                }
                                                else
                                                {

#line 466
                                                    rightSide_0 = lx_0 >= 0.0f;

#line 466
                                                }
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S75, 0.0f, 1.0f);

                                                if(_S80)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 471
                                                        depthBand_0 = _S83;

#line 471
                                                    }
                                                    else
                                                    {

#line 471
                                                        depthBand_0 = 1.0f - _S83;

#line 471
                                                    }

#line 471
                                                    float3 _S86 = bilinearTex_0(texSlot_2, depthBand_0, _S84, kernelContext_2);

#line 471
                                                    depthBand_0 = _S86.x;

#line 469
                                                }
                                                else
                                                {

#line 476
                                                    float sc_0 = clamp(hitFaceSdf_0, 0.0f, 1.0f);
                                                    if(rightSide_0)
                                                    {

#line 477
                                                        depthBand_0 = sc_0;

#line 477
                                                    }
                                                    else
                                                    {

#line 477
                                                        depthBand_0 = 1.0f - sc_0;

#line 477
                                                    }

#line 469
                                                }

#line 480
                                                if(_S74 > 0.0f)
                                                {

#line 480
                                                    float _S87 = 0.5f * _S74;

#line 480
                                                    totalW_0 = smoothstepRust_0(thresh_0 - _S87, thresh_0 + _S87, depthBand_0);

#line 480
                                                }
                                                else
                                                {

#line 481
                                                    if(depthBand_0 >= thresh_0)
                                                    {

#line 481
                                                        totalW_0 = 1.0f;

#line 481
                                                    }
                                                    else
                                                    {

#line 481
                                                        totalW_0 = 0.0f;

#line 481
                                                    }

#line 480
                                                }

#line 480
                                                diffuse_1 = diffuse_1 + sl_0->u_1[s_2] * (_S73 + (float3(1.0f)  - _S73) * float3((totalW_0 * sl_0->lit_0[s_2])) );

#line 452
                                                s_2 = s_2 + 1U;

#line 452
                                            }

#line 452
                                            diffuse_1 = mix(diffuse_0, diffuse_1, float3((_S16 * fsStrength_0)) );

#line 446
                                        }
                                        else
                                        {

#line 446
                                            diffuse_1 = diffuse_0;

#line 446
                                        }

#line 441
                                    }
                                    else
                                    {

#line 441
                                        diffuse_1 = diffuse_0;

#line 441
                                    }

#line 426
                                }
                                else
                                {

#line 426
                                    diffuse_1 = diffuse_0;

#line 426
                                }

#line 426
                                indirect_1 = specular_0;

#line 413
                            }
                            else
                            {

#line 491
                                if(kind_0 == 6U)
                                {
                                    uint shiftTex_0 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                    float3 _S88 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))));
                                    float hStr_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                                    float _S89 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                                    float _S90 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                                    float hShift_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U])));
                                    float hShiftScale_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                                    float hAngle_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 10U])));
                                    float3 _S91 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 13U]))));
                                    float secStr_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 14U])));
                                    float secShift_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 15U])));

                                    bool _S92 = hStr_0 > 0.0f;

#line 505
                                    if(_S92)
                                    {

#line 505
                                        hasInput_0 = true;

#line 505
                                    }
                                    else
                                    {

#line 505
                                        hasInput_0 = secStr_0 > 0.0f;

#line 505
                                    }

#line 505
                                    if(hasInput_0)
                                    {

#line 505
                                        _S49 = (dot(n_0, n_0)) >= 0.5f;

#line 505
                                    }
                                    else
                                    {

#line 505
                                        _S49 = false;

#line 505
                                    }

#line 505
                                    if(_S49)
                                    {
                                        uint _S93 = 3U * pixel_0;

#line 507
                                        uint _S94 = _S93 + 1U;

#line 507
                                        float3 hitTangent_0 = float3(kernelContext_2->tangents_0[_S93], kernelContext_2->tangents_0[_S94], kernelContext_2->tangents_0[_S93 + 2U]);

                                        if((dot(hitTangent_0, hitTangent_0)) > 0.25f)
                                        {

#line 509
                                            indirect_1 = hitTangent_0;

#line 509
                                        }
                                        else
                                        {

#line 510
                                            if((abs(n_0.y)) < 0.89999997615814209f)
                                            {

#line 510
                                                ambient_0 = float3(0.0f, 1.0f, 0.0f);

#line 510
                                            }
                                            else
                                            {

#line 510
                                                ambient_0 = _S24;

#line 510
                                            }

#line 510
                                            indirect_1 = ambient_0;

#line 509
                                        }

                                        float3 t_2 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;
                                        if((dot(t_2, t_2)) < 9.99999993922529029e-09f)
                                        {
                                            if((abs(n_0.x)) < 0.89999997615814209f)
                                            {

#line 514
                                                added_1 = _S24;

#line 514
                                            }
                                            else
                                            {

#line 514
                                                added_1 = float3(0.0f, 1.0f, 0.0f);

#line 514
                                            }

#line 514
                                            added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 512
                                        }
                                        else
                                        {

#line 512
                                            added_1 = t_2;

#line 512
                                        }

#line 517
                                        float3 t_3 = normalize(added_1);

                                        float rad_1 = radians_0(hAngle_0);
                                        float3 tDir_0 = float3(cos(rad_1))  * t_3 + float3(sin(rad_1))  * cross(n_0, t_3);


                                        if(shiftTex_0 > 0U)
                                        {
                                            float _S95 = kernelContext_2->uvSdf_0[_S93];

#line 525
                                            float _S96 = kernelContext_2->uvSdf_0[_S94];

#line 525
                                            float3 _S97 = bilinearTex_0(shiftTex_0, _S95 - floor(_S95), _S96 - floor(_S96), kernelContext_2);

#line 525
                                            reflectionKept_1 = (_S97.x - 0.5f) * hShiftScale_0;

#line 523
                                        }
                                        else
                                        {

#line 523
                                            reflectionKept_1 = 0.0f;

#line 523
                                        }

#line 530
                                        float3 t1v_0 = tDir_0 + n_0 * float3((hShift_0 + reflectionKept_1)) ;
                                        float3 _S98 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S99 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 533
                                        s_2 = 0U;

#line 533
                                        diffuse_1 = _S23;

                                        for(;;)
                                        {

#line 535
                                            if(s_2 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 535
                                                break;
                                            }
                                            if((slotMask_0 & (1U << s_2)) == 0U)
                                            {

#line 538
                                                s_2 = s_2 + 1U;

#line 535
                                                continue;
                                            }


                                            float3 hv_1 = sl_0->dir_0[s_2] + view_0;
                                            float len2_2 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                            {

#line 541
                                                _S58 = true;

#line 541
                                            }
                                            else
                                            {

#line 541
                                                _S58 = len2_2 < 9.99999993922529029e-09f;

#line 541
                                            }

#line 541
                                            if(_S58)
                                            {

#line 542
                                                s_2 = s_2 + 1U;

#line 535
                                                continue;
                                            }

#line 543
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_2)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 545
                                                s_2 = s_2 + 1U;

#line 535
                                                continue;
                                            }

#line 546
                                            if(_S92)
                                            {
                                                float td1_0 = clamp(dot(_S98, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S90 > 0.0f)
                                                {

#line 551
                                                    float _S100 = 0.5f * _S90;

#line 551
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S89 - _S100, _S89 + _S100, x1_0);

#line 551
                                                }
                                                else
                                                {

#line 552
                                                    if(x1_0 <= _S89)
                                                    {

#line 552
                                                        depthBand_0 = 1.0f;

#line 552
                                                    }
                                                    else
                                                    {

#line 552
                                                        depthBand_0 = 0.0f;

#line 552
                                                    }

#line 551
                                                }

#line 551
                                                specular_2 = diffuse_1 + _S88 * float3((hStr_0 * depthBand_0 * sl_0->lit_0[s_2])) ;

#line 546
                                            }
                                            else
                                            {

#line 546
                                                specular_2 = diffuse_1;

#line 546
                                            }

#line 546
                                            float3 hairSp_0;

#line 555
                                            if(secStr_0 > 0.0f)
                                            {
                                                float td2_0 = clamp(dot(_S99, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S90 > 0.0f)
                                                {

#line 560
                                                    float _S101 = 0.5f * _S90;

#line 560
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S89 - _S101, _S89 + _S101, x2_0);

#line 560
                                                }
                                                else
                                                {

#line 561
                                                    if(x2_0 <= _S89)
                                                    {

#line 561
                                                        depthBand_0 = 1.0f;

#line 561
                                                    }
                                                    else
                                                    {

#line 561
                                                        depthBand_0 = 0.0f;

#line 561
                                                    }

#line 560
                                                }

#line 560
                                                hairSp_0 = specular_2 + _S91 * float3((secStr_0 * depthBand_0 * sl_0->lit_0[s_2])) ;

#line 555
                                            }
                                            else
                                            {

#line 555
                                                hairSp_0 = specular_2;

#line 555
                                            }

#line 555
                                            diffuse_1 = hairSp_0;

#line 535
                                            s_2 = s_2 + 1U;

#line 535
                                        }

#line 505
                                    }
                                    else
                                    {

#line 505
                                        diffuse_1 = _S23;

#line 505
                                    }

#line 505
                                    indirect_1 = mix(specular_0, diffuse_1, float3(_S17) );

#line 491
                                }
                                else
                                {

#line 491
                                    indirect_1 = specular_0;

#line 491
                                }

#line 491
                                diffuse_1 = diffuse_0;

#line 413
                            }

#line 327
                        }

#line 192
                        float3 _S102 = indirect_1;

#line 192
                        indirect_1 = indirect_0;

#line 192
                        added_1 = _S102;

#line 192
                        reflectionKept_1 = reflectionKept_0;

#line 312
                    }

#line 192
                    float3 _S103 = added_1;

#line 192
                    added_1 = added_0;

#line 192
                    specular_2 = _S103;

#line 243
                }

#line 228
            }

#line 228
            specular_0 = specular_2;

#line 213
        }

#line 209
        uint _S104 = li_0 + 1U;

#line 209
        diffuse_0 = diffuse_1;

#line 209
        li_0 = _S104;

#line 209
        indirect_0 = indirect_1;

#line 209
        added_0 = added_1;

#line 209
        reflectionKept_0 = reflectionKept_1;

#line 209
    }

#line 570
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
    uint _S105 = tid_1.x;

#line 30
    bool _S106;

#line 30
    if(_S105 >= w_3)
    {

#line 30
        _S106 = true;

#line 30
    }
    else
    {

#line 30
        _S106 = (tid_1.y) >= h_4;

#line 30
    }

#line 30
    if(_S106)
    {

#line 31
        return;
    }

#line 32
    uint pixel_1 = tid_1.y * w_3 + _S105;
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
        _S106 = true;

#line 46
    }
    else
    {

#line 46
        _S106 = matId_1 > ((&kernelContext_3)->stylizeParams_0)[21U];

#line 46
    }

#line 46
    if(_S106)
    {
        float3 sum_0 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S107 = 3U * pixel_1;

#line 49
        *((&kernelContext_3)->outColor_0+_S107) = sum_0.x;
        *((&kernelContext_3)->outColor_0+(_S107 + 1U)) = sum_0.y;
        *((&kernelContext_3)->outColor_0+(_S107 + 2U)) = sum_0.z;
        return;
    }



    uint layerFlags_1 = (&kernelContext_3)->stylizeHeaders_0[(matId_1 - 1U) * 20U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 sum_1 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S108 = 3U * pixel_1;

#line 61
        *((&kernelContext_3)->outColor_0+_S108) = sum_1.x;
        *((&kernelContext_3)->outColor_0+(_S108 + 1U)) = sum_1.y;
        *((&kernelContext_3)->outColor_0+(_S108 + 2U)) = sum_1.z;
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
        float3 _S109 = float3(0.0f) ;

#line 73
        (&sl_1)->u_1[s_4] = _S109;
        (&sl_1)->resp_0[s_4] = 0.0f;
        (&sl_1)->s_1[s_4] = _S109;
        (&sl_1)->dir_0[s_4] = _S109;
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
            uint _S110 = s_4;

#line 87
            float _S111;
            if(lu_0 > 0.0f)
            {

#line 88
                _S111 = (&kernelContext_3)->lighting_0[so_0 + 4U] / lu_0;

#line 88
            }
            else
            {

#line 88
                _S111 = 0.0f;

#line 88
            }

#line 88
            (&sl_1)->resp_0[_S110] = _S111;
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
    uint2 _S112 = tid_1.xy;

#line 102
    thread StySlots_0 _S113 = sl_1;

#line 102
    float3 _S114 = evalStylizePixel_0(_S112, w_3, h_4, pixel_1, matId_1, layerFlags_1, slotMask_1, directDiffuse_1, indirectDiffuse_1, physSpecular_1, transmission_1, emission_1, &_S113, &kernelContext_3);

    uint _S115 = 3U * pixel_1;

#line 104
    *((&kernelContext_3)->outColor_0+_S115) = _S114.x;
    *((&kernelContext_3)->outColor_0+(_S115 + 1U)) = _S114.y;
    *((&kernelContext_3)->outColor_0+(_S115 + 2U)) = _S114.z;
    return;
}

