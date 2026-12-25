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

float3 evalStylizePixel_0(uint2 tid_0, uint w_2, uint h_3, uint pixel_0, uint matId_0, uint layerFlags_0, uint slotMask_0, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 physSpecular_0, float3 transmission_0, float3 emission_0, const StySlots_0 thread* sl_0, float4 rcDomDirBent_0, KernelContext_0 thread* kernelContext_2)
{

#line 134
    uint _S15 = matId_0 - 1U;

#line 134
    uint ho_0 = _S15 * 20U;
    float _S16 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0])));
    float _S17 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 2U])));
    float _S18 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 5U])));
    uint _S19 = kernelContext_2->stylizeHeaders_0[ho_0 + 6U];
    uint _S20 = kernelContext_2->stylizeHeaders_0[ho_0 + 7U];

    bool _S21 = (layerFlags_0 & 8U) != 0U;

#line 143
    float3 n_0;
    if(_S21)
    {

#line 144
        uint _S22 = 3U * pixel_0;

#line 144
        n_0 = float3(kernelContext_2->normals_0[_S22], kernelContext_2->normals_0[_S22 + 1U], kernelContext_2->normals_0[_S22 + 2U]);

#line 144
    }
    else
    {

#line 144
        n_0 = float3(0.0f) ;

#line 144
    }

#line 144
    float3 albedo_0;


    if((layerFlags_0 & 16U) != 0U)
    {

#line 147
        uint _S23 = 4U * pixel_0;

#line 147
        albedo_0 = float3(kernelContext_2->albedoDepth_0[_S23], kernelContext_2->albedoDepth_0[_S23 + 1U], kernelContext_2->albedoDepth_0[_S23 + 2U]);

#line 147
    }
    else
    {

#line 147
        albedo_0 = float3(0.0f) ;

#line 147
    }


    float3 _S24 = float3(0.0f) ;
    float3 _S25 = float3(1.0f, 0.0f, 0.0f);
    float2 _S26 = float2(0.0f) ;

#line 152
    float3 view_0;

#line 152
    float3 camRight_0;

#line 152
    float2 normalView_0;
    if((layerFlags_0 & 2U) != 0U)
    {
        float tFov_0 = (as_type<float>((kernelContext_2->stylizeParams_0[4U])));
        float _S27 = float(w_2);

#line 156
        float _S28 = float(h_3);
        float3 dv_0 = float3((2.0f * (float(tid_0.x) + 0.5f) / _S27 - 1.0f + (as_type<float>((kernelContext_2->stylizeParams_0[5U])))) * (_S27 / _S28) * tFov_0, (1.0f - 2.0f * (float(tid_0.y) + 0.5f) / _S28 + (as_type<float>((kernelContext_2->stylizeParams_0[6U])))) * tFov_0, -1.0f);

#line 163
        float _S29 = (as_type<float>((kernelContext_2->stylizeParams_0[7U])));

#line 163
        float _S30 = (as_type<float>((kernelContext_2->stylizeParams_0[8U])));
        float _S31 = (as_type<float>((kernelContext_2->stylizeParams_0[10U])));

#line 164
        float _S32 = (as_type<float>((kernelContext_2->stylizeParams_0[11U])));
        float _S33 = (as_type<float>((kernelContext_2->stylizeParams_0[13U])));

#line 165
        float _S34 = (as_type<float>((kernelContext_2->stylizeParams_0[14U])));

        float3 camRight_1 = float3(_S29, _S31, _S33);

        float2 _S35 = float2(dot(n_0, camRight_1), dot(n_0, float3(_S30, _S32, _S34)));

#line 169
        view_0 = - float3(dot(float3(_S29, _S30, (as_type<float>((kernelContext_2->stylizeParams_0[9U])))), dv_0), dot(float3(_S31, _S32, (as_type<float>((kernelContext_2->stylizeParams_0[12U])))), dv_0), dot(float3(_S33, _S34, (as_type<float>((kernelContext_2->stylizeParams_0[15U])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;

#line 169
        normalView_0 = _S35;

#line 169
        camRight_0 = camRight_1;

#line 153
    }
    else
    {

#line 153
        view_0 = _S24;

#line 153
        normalView_0 = _S26;

#line 153
        camRight_0 = _S25;

#line 153
    }

#line 153
    float3 ambient_0;

#line 153
    float3 indirect_0;

#line 153
    uint li_0;

#line 153
    float reflectionKept_0;

#line 153
    float reflectionKept_1;

#line 153
    float depthBand_0;

#line 173
    if(hGi_0 > 0.0f)
    {
        uint _S36 = kernelContext_2->stylizeParams_0[21U];

#line 175
        li_0 = 0U;

#line 175
        ambient_0 = _S24;

#line 175
        indirect_0 = _S24;


        for(;;)
        {

#line 178
            if(li_0 < 8U)
            {
            }
            else
            {

#line 178
                break;
            }
            uint ab_0 = (li_0 * _S36 + _S15) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 1U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = indirect_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 3U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 4U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 5U]))));

#line 178
            li_0 = li_0 + 1U;

#line 178
            ambient_0 = sumInd_0;

#line 178
            indirect_0 = sumAlb_0;

#line 178
        }

#line 185
        float _S37 = indirect_0.x;

#line 185
        if(_S37 > 9.99999997475242708e-07f)
        {

#line 185
            reflectionKept_0 = ambient_0.x / _S37;

#line 185
        }
        else
        {

#line 185
            reflectionKept_0 = 0.0f;

#line 185
        }
        float _S38 = indirect_0.y;

#line 186
        if(_S38 > 9.99999997475242708e-07f)
        {

#line 186
            reflectionKept_1 = ambient_0.y / _S38;

#line 186
        }
        else
        {

#line 186
            reflectionKept_1 = 0.0f;

#line 186
        }
        float _S39 = indirect_0.z;

#line 187
        if(_S39 > 9.99999997475242708e-07f)
        {

#line 187
            depthBand_0 = ambient_0.z / _S39;

#line 187
        }
        else
        {

#line 187
            depthBand_0 = 0.0f;

#line 187
        }

#line 187
        ambient_0 = float3(reflectionKept_0, reflectionKept_1, depthBand_0);

#line 173
    }
    else
    {

#line 173
        ambient_0 = _S24;

#line 173
    }

#line 192
    float3 indirect_1 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );
    float3 _S40 = rcDomDirBent_0.xyz;

#line 193
    bool _S41 = (dot(_S40, _S40)) > 0.0099999997764825821f;
    float rcBentAo_0 = clamp(rcDomDirBent_0.w, 0.0f, 1.0f);
    if(rcBentAo_0 < 0.99900001287460327f)
    {

#line 195
        indirect_0 = indirect_1 * float3(mix(1.0f, rcBentAo_0, 0.34999999403953552f)) ;

#line 195
    }
    else
    {

#line 195
        indirect_0 = indirect_1;

#line 195
    }

#line 195
    float3 reflections_0;

#line 195
    float3 specular_0;

#line 202
    if((layerFlags_0 & 4U) != 0U)
    {

#line 202
        li_0 = 0U;

#line 202
        reflections_0 = _S24;


        for(;;)
        {

#line 205
            if(li_0 < 4U)
            {
            }
            else
            {

#line 205
                break;
            }
            if((slotMask_0 & (1U << li_0)) == 0U)
            {

#line 208
                li_0 = li_0 + 1U;

#line 205
                continue;
            }

#line 205
            reflections_0 = reflections_0 + sl_0->s_1[li_0] * float3((max(dot(n_0, sl_0->dir_0[li_0]), 0.0f) * sl_0->lit_0[li_0])) ;

#line 205
            li_0 = li_0 + 1U;

#line 205
        }

#line 211
        float3 specular_1 = clamp(reflections_0, _S24, max(physSpecular_0, _S24));

#line 211
        reflections_0 = physSpecular_0 - specular_1;

#line 211
        specular_0 = specular_1;

#line 202
    }
    else
    {

#line 202
        reflections_0 = _S24;

#line 202
        specular_0 = physSpecular_0;

#line 202
    }

#line 214
    float _S42 = 1.0f - hRefl_0;

#line 214
    float3 diffuse_0 = directDiffuse_0;

#line 214
    li_0 = 0U;

#line 214
    float3 added_0 = _S24;

#line 214
    reflectionKept_0 = _S42;


    for(;;)
    {

#line 217
        if(li_0 < _S20)
        {
        }
        else
        {

#line 217
            break;
        }
        uint lo2_0 = (_S19 + li_0) * 16U;
        uint kind_0 = kernelContext_2->stylizeLayers_0[lo2_0];

#line 220
        float3 indirect_2;

#line 220
        float3 added_1;

#line 220
        float3 diffuse_1;

#line 220
        uint s_2;

#line 220
        bool hasInput_0;
        if(kind_0 == 0U)
        {
            float _S43 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U])));
            float _S44 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
            uint _S45 = kernelContext_2->stylizeLayers_0[lo2_0 + 3U];
            uint _S46 = kernelContext_2->stylizeLayers_0[lo2_0 + 4U];

#line 226
            s_2 = 0U;

#line 226
            indirect_2 = _S24;

            for(;;)
            {

#line 228
                if(s_2 < 4U)
                {
                }
                else
                {

#line 228
                    break;
                }
                if((slotMask_0 & (1U << s_2)) == 0U)
                {

#line 231
                    s_2 = s_2 + 1U;

#line 228
                    continue;
                }

#line 228
                float3 _S47 = sl_0->u_1[s_2];

#line 228
                float3 _S48 = rampColor_0(_S43, _S44, _S45, _S46, sl_0->resp_0[s_2], kernelContext_2);

#line 228
                indirect_2 = indirect_2 + _S47 * _S48;

#line 228
                s_2 = s_2 + 1U;

#line 228
            }

#line 234
            float3 _S49 = mix(diffuse_0, indirect_2, float3(_S16) );
            if(_S41)
            {

#line 235
                hasInput_0 = _S21;

#line 235
            }
            else
            {

#line 235
                hasInput_0 = false;

#line 235
            }

#line 235
            if(hasInput_0)
            {

#line 235
                added_1 = indirect_0 * float3(mix(1.0f, mix(0.8399999737739563f, 1.1799999475479126f, smoothstepRust_0(-0.25f, 0.75f, dot(n_0, normalize(_S40)))), _S16 * (1.0f - hGi_0 * 0.5f))) ;

#line 235
            }
            else
            {

#line 235
                added_1 = indirect_0;

#line 235
            }

#line 235
            diffuse_1 = _S49;

#line 235
            indirect_2 = added_1;

#line 235
            added_1 = added_0;

#line 235
            reflectionKept_1 = reflectionKept_0;

#line 221
        }
        else
        {

#line 221
            float3 specular_2;

#line 243
            if(kind_0 == 1U)
            {

#line 243
                s_2 = 0U;

#line 243
                indirect_2 = _S24;


                for(;;)
                {

#line 246
                    if(s_2 < 4U)
                    {
                    }
                    else
                    {

#line 246
                        break;
                    }
                    if((slotMask_0 & (1U << s_2)) != 0U)
                    {

#line 248
                        indirect_2 = indirect_2 + sl_0->u_1[s_2];

#line 248
                    }

#line 246
                    s_2 = s_2 + 1U;

#line 246
                }

#line 251
                float full_0 = styLum_0(indirect_2);
                if(full_0 > 9.99999997475242708e-07f)
                {

#line 252
                    reflectionKept_1 = clamp(1.0f - styLum_0(diffuse_0) / full_0, 0.0f, 1.0f);

#line 252
                }
                else
                {

#line 252
                    reflectionKept_1 = 0.0f;

#line 252
                }

#line 257
                float3 _S50 = float3((clamp(max(reflectionKept_1, (1.0f - rcBentAo_0) * 0.34999999403953552f), 0.0f, 1.0f) * _S18)) ;
                float3 _S51 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])))), _S50);

#line 258
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])))), _S50);

#line 258
                indirect_2 = _S51;

#line 258
                added_1 = added_0;

#line 258
                specular_2 = specular_0;

#line 258
                reflectionKept_1 = reflectionKept_0;

#line 243
            }
            else
            {

#line 243
                float totalW_0;

#line 243
                bool _S52;

#line 260
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                    float _S53 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                    float depthWidth_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U])));
                    float depthThresh_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                    if(rimStrength_0 > 0.0f)
                    {

#line 269
                        hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 269
                    }
                    else
                    {

#line 269
                        hasInput_0 = false;

#line 269
                    }

#line 269
                    if(hasInput_0)
                    {

                        if(rimWidth_0 > 0.0f)
                        {
                            float x_4 = 1.0f - max(dot(n_0, view_0), 0.0f);
                            float edge_0 = 1.0f - rimWidth_0;

                            if(rimFeather_0 > 0.0f)
                            {

#line 277
                                float _S54 = 0.5f * rimFeather_0;

#line 277
                                reflectionKept_1 = smoothstepRust_0(edge_0 - _S54, edge_0 + _S54, x_4);

#line 277
                            }
                            else
                            {

#line 278
                                if(x_4 >= edge_0)
                                {

#line 278
                                    reflectionKept_1 = 1.0f;

#line 278
                                }
                                else
                                {

#line 278
                                    reflectionKept_1 = 0.0f;

#line 278
                                }

#line 277
                            }

#line 272
                        }
                        else
                        {

#line 272
                            reflectionKept_1 = 0.0f;

#line 272
                        }

#line 281
                        if(depthWidth_0 > 0.0f)
                        {
                            float myDepth_0 = kernelContext_2->albedoDepth_0[4U * pixel_0 + 3U];
                            float2 dir2_0 = float2(normalView_0.x, - normalView_0.y);
                            float len2_0 = dot(dir2_0, dir2_0);
                            if(myDepth_0 > 0.0f)
                            {

#line 286
                                _S52 = len2_0 > 9.99999997475242708e-07f;

#line 286
                            }
                            else
                            {

#line 286
                                _S52 = false;

#line 286
                            }

#line 286
                            if(_S52)
                            {
                                float2 stepPx_0 = dir2_0 * float2((rsqrt(len2_0) * depthWidth_0)) ;



                                float nDepth_0 = kernelContext_2->albedoDepth_0[4U * (uint(clamp(int(round(float(tid_0.y) + stepPx_0.y)), int(0), int(h_3) - int(1))) * w_2 + uint(clamp(int(round(float(tid_0.x) + stepPx_0.x)), int(0), int(w_2) - int(1)))) + 3U];
                                if(nDepth_0 <= 0.0f)
                                {

#line 293
                                    depthBand_0 = 1.0f;

#line 293
                                }
                                else
                                {



                                    float rel_0 = (nDepth_0 - myDepth_0) / max(myDepth_0, 9.99999997475242708e-07f);

                                    if(rimFeather_0 > 0.0f)
                                    {

#line 301
                                        depthBand_0 = smoothstepRust_0(depthThresh_0, depthThresh_0 + max(depthThresh_0 * rimFeather_0, 9.9999997473787516e-05f), rel_0);

#line 301
                                    }
                                    else
                                    {

#line 302
                                        if(rel_0 > depthThresh_0)
                                        {

#line 302
                                            depthBand_0 = 1.0f;

#line 302
                                        }
                                        else
                                        {

#line 302
                                            depthBand_0 = 0.0f;

#line 302
                                        }

#line 301
                                    }

#line 293
                                }

#line 286
                            }
                            else
                            {

#line 286
                                depthBand_0 = 0.0f;

#line 286
                            }

#line 281
                        }
                        else
                        {

#line 281
                            depthBand_0 = 0.0f;

#line 281
                        }

#line 306
                        float _S55 = max(reflectionKept_1, depthBand_0);

#line 306
                        s_2 = 0U;

#line 306
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 308
                            if(s_2 < 4U)
                            {
                            }
                            else
                            {

#line 308
                                break;
                            }
                            if((slotMask_0 & (1U << s_2)) != 0U)
                            {

#line 310
                                totalW_0 = totalW_0 + (styLum_0(sl_0->u_1[s_2]) + styLum_0(sl_0->s_1[s_2]));

#line 310
                            }

#line 308
                            s_2 = s_2 + 1U;

#line 308
                        }

#line 313
                        if(totalW_0 > 0.0f)
                        {

#line 313
                            _S52 = _S55 > 0.0f;

#line 313
                        }
                        else
                        {

#line 313
                            _S52 = false;

#line 313
                        }

#line 313
                        if(_S52)
                        {

#line 313
                            uint s_3 = 0U;

#line 313
                            float lit_1 = 0.0f;


                            for(;;)
                            {

#line 316
                                if(s_3 < 4U)
                                {
                                }
                                else
                                {

#line 316
                                    break;
                                }
                                if((slotMask_0 & (1U << s_3)) == 0U)
                                {

#line 319
                                    s_3 = s_3 + 1U;

#line 316
                                    continue;
                                }

#line 316
                                lit_1 = lit_1 + (styLum_0(sl_0->u_1[s_3]) + styLum_0(sl_0->s_1[s_3])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_0->dir_0[s_3]), 0.0f, 1.0f) - 1.0f) * _S53) * sl_0->lit_0[s_3];

#line 316
                                s_3 = s_3 + 1U;

#line 316
                            }

#line 316
                            indirect_2 = added_0 + rimCol_0 * float3((rimStrength_0 * _S55 * lit_1)) ;

#line 313
                        }
                        else
                        {

#line 313
                            indirect_2 = added_0;

#line 313
                        }

#line 269
                    }
                    else
                    {

#line 269
                        indirect_2 = added_0;

#line 269
                    }

#line 215
                    float3 _S56 = indirect_2;

#line 215
                    diffuse_1 = diffuse_0;

#line 215
                    indirect_2 = indirect_0;

#line 215
                    added_1 = _S56;

#line 215
                    specular_2 = specular_0;

#line 215
                    reflectionKept_1 = reflectionKept_0;

#line 260
                }
                else
                {

#line 329
                    if(kind_0 == 3U)
                    {
                        uint texSlot_1 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));

#line 335
                            float3 _S57 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_2);

#line 335
                            float3 _S58 = float3(1.0f) ;



                            float _S59 = 1.0f - mcStrength_0;

#line 339
                            float3 _S60 = float3(_S59) ;

#line 339
                            float3 indirect_3 = indirect_0 * _S60;
                            float3 specular_3 = specular_0 * _S60;
                            float reflectionKept_2 = reflectionKept_0 * _S59;

#line 341
                            diffuse_1 = mix(diffuse_0, _S57 * (_S58 + (albedo_0 - _S58) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

#line 341
                            indirect_2 = indirect_3;

#line 341
                            added_1 = specular_3;

#line 341
                            reflectionKept_1 = reflectionKept_2;

#line 332
                        }
                        else
                        {

#line 332
                            diffuse_1 = diffuse_0;

#line 332
                            indirect_2 = indirect_0;

#line 332
                            added_1 = specular_0;

#line 332
                            reflectionKept_1 = reflectionKept_0;

#line 332
                        }

#line 329
                    }
                    else
                    {

#line 329
                        bool _S61;

#line 329
                        bool rightSide_0;

#line 344
                        if(kind_0 == 4U)
                        {
                            uint _S62 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                            uint _S63 = kernelContext_2->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));
                            float _S64 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                            float _S65 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S66 = kernelContext_2->stylizeLayers_0[lo2_0 + 10U];

                            if(spStrength_0 > 0.0f)
                            {

#line 355
                                hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 355
                            }
                            else
                            {

#line 355
                                hasInput_0 = false;

#line 355
                            }

#line 355
                            if(hasInput_0)
                            {
                                if((dot(camRight_0, camRight_0)) > 0.5f)
                                {

#line 357
                                    indirect_2 = camRight_0;

#line 357
                                }
                                else
                                {

#line 357
                                    indirect_2 = _S25;

#line 357
                                }
                                float3 tx_0 = indirect_2 - n_0 * float3(dot(indirect_2, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 361
                                        added_1 = _S25;

#line 361
                                    }
                                    else
                                    {

#line 361
                                        added_1 = float3(0.0f, 1.0f, 0.0f);

#line 361
                                    }

#line 361
                                    added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 359
                                }
                                else
                                {

#line 359
                                    added_1 = tx_0;

#line 359
                                }

#line 364
                                float3 tx_1 = normalize(added_1);
                                float3 _S67 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S68 = sin(rad_0);
                                float _S69 = cos(rad_0);

#line 368
                                s_2 = 0U;

#line 368
                                diffuse_1 = _S24;

                                for(;;)
                                {

#line 370
                                    if(s_2 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 370
                                        break;
                                    }
                                    if((slotMask_0 & (1U << s_2)) == 0U)
                                    {

#line 373
                                        s_2 = s_2 + 1U;

#line 370
                                        continue;
                                    }


                                    float3 hv_0 = sl_0->dir_0[s_2] + view_0;
                                    float len2_1 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                    {

#line 376
                                        _S52 = true;

#line 376
                                    }
                                    else
                                    {

#line 376
                                        _S52 = len2_1 < 9.99999993922529029e-09f;

#line 376
                                    }

#line 376
                                    if(_S52)
                                    {

#line 377
                                        s_2 = s_2 + 1U;

#line 370
                                        continue;
                                    }

#line 378
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_1)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 381
                                        s_2 = s_2 + 1U;

#line 370
                                        continue;
                                    }

#line 382
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S67);
                                    if(_S62 == 2U)
                                    {
                                        if(_S63 == 0U)
                                        {

#line 387
                                            s_2 = s_2 + 1U;

#line 370
                                            continue;
                                        }

#line 390
                                        float _S70 = max(sqrt(2.0f * _S64), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S69 * ox_0 + _S68 * oy_0) / _S70;
                                        float v_1 = 0.5f - 0.5f * (- _S68 * ox_0 + _S69 * oy_0) / _S70;
                                        if(u_2 < 0.0f)
                                        {

#line 393
                                            _S61 = true;

#line 393
                                        }
                                        else
                                        {

#line 393
                                            _S61 = u_2 > 1.0f;

#line 393
                                        }

#line 393
                                        if(_S61)
                                        {

#line 393
                                            rightSide_0 = true;

#line 393
                                        }
                                        else
                                        {

#line 393
                                            rightSide_0 = v_1 < 0.0f;

#line 393
                                        }

#line 393
                                        bool _S71;

#line 393
                                        if(rightSide_0)
                                        {

#line 393
                                            _S71 = true;

#line 393
                                        }
                                        else
                                        {

#line 393
                                            _S71 = v_1 > 1.0f;

#line 393
                                        }

#line 393
                                        if(_S71)
                                        {

#line 394
                                            s_2 = s_2 + 1U;

#line 370
                                            continue;
                                        }

#line 370
                                        float3 _S72 = bilinearTex_0(_S63, u_2, v_1, kernelContext_2);

#line 370
                                        diffuse_1 = diffuse_1 + _S72 * float3(sl_0->lit_0[s_2]) ;

#line 396
                                        s_2 = s_2 + 1U;

#line 370
                                        continue;
                                    }

#line 399
                                    if(_S62 == 0U)
                                    {

#line 399
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 399
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S63)));
                                        float a_0 = _S69 * ox_0 + _S68 * oy_0;
                                        float b_0 = - _S68 * ox_0 + _S69 * oy_0;

#line 407
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 399
                                    }

#line 411
                                    if(_S66 != 0U)
                                    {
                                        if(_S64 > 0.0f)
                                        {

#line 413
                                            depthBand_0 = clamp(1.0f - reflectionKept_1 / _S64, 0.0f, 1.0f);

#line 413
                                        }
                                        else
                                        {

#line 413
                                            if(reflectionKept_1 <= 0.0f)
                                            {

#line 413
                                                depthBand_0 = 1.0f;

#line 413
                                            }
                                            else
                                            {

#line 413
                                                depthBand_0 = 0.0f;

#line 413
                                            }

#line 413
                                        }

#line 413
                                        float3 _S73 = rampColor_0((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_2->stylizeLayers_0[lo2_0 + 13U], kernelContext_2->stylizeLayers_0[lo2_0 + 14U], depthBand_0, kernelContext_2);

#line 413
                                        specular_2 = _S73;

#line 411
                                    }
                                    else
                                    {


                                        if(_S65 > 0.0f)
                                        {
                                            float _S74 = 0.5f * _S65;

#line 418
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S64 - _S74, _S64 + _S74, reflectionKept_1))) ;

#line 416
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S64)
                                            {

#line 422
                                                depthBand_0 = 1.0f;

#line 422
                                            }
                                            else
                                            {

#line 422
                                                depthBand_0 = 0.0f;

#line 422
                                            }

#line 422
                                            specular_2 = float3(depthBand_0) ;

#line 416
                                        }

#line 411
                                    }

#line 411
                                    diffuse_1 = diffuse_1 + specular_2 * float3(sl_0->lit_0[s_2]) ;

#line 370
                                    s_2 = s_2 + 1U;

#line 370
                                }

#line 370
                                indirect_2 = spCol_0 * float3(spStrength_0)  * diffuse_1;

#line 355
                            }
                            else
                            {

#line 355
                                indirect_2 = _S24;

#line 355
                            }

#line 428
                            float3 _S75 = mix(specular_0, indirect_2, float3(_S17) );

#line 428
                            diffuse_1 = diffuse_0;

#line 428
                            indirect_2 = _S75;

#line 344
                        }
                        else
                        {

#line 430
                            if(kind_0 == 5U)
                            {
                                uint texSlot_2 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                float3 fwdLoc_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))));
                                float3 rgtLoc_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U]))));
                                float3 _S76 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 10U]))));
                                float _S77 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U])));
                                float _S78 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U])));
                                float fsStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 13U])));
                                bool _S79 = kernelContext_2->stylizeLayers_0[lo2_0 + 14U] != 0U;
                                uint _S80 = 3U * pixel_0;

#line 440
                                float _S81 = kernelContext_2->uvSdf_0[_S80];

#line 440
                                float _S82 = kernelContext_2->uvSdf_0[_S80 + 1U];
                                float hitFaceSdf_0 = kernelContext_2->uvSdf_0[_S80 + 2U];
                                bool _S83 = texSlot_2 > 0U;

#line 442
                                if(_S83)
                                {

#line 442
                                    hasInput_0 = true;

#line 442
                                }
                                else
                                {

#line 442
                                    hasInput_0 = hitFaceSdf_0 >= 0.0f;

#line 442
                                }
                                if(fsStrength_0 > 0.0f)
                                {

#line 443
                                    _S52 = (dot(n_0, n_0)) >= 0.5f;

#line 443
                                }
                                else
                                {

#line 443
                                    _S52 = false;

#line 443
                                }

#line 443
                                if(_S52)
                                {

#line 443
                                    _S61 = hasInput_0;

#line 443
                                }
                                else
                                {

#line 443
                                    _S61 = false;

#line 443
                                }

#line 443
                                if(_S61)
                                {
                                    uint objId_0 = kernelContext_2->objectIds_0[pixel_0];


                                    if(objId_0 > 0U)
                                    {
                                        uint ib_0 = (objId_0 - 1U) * 16U + 4U;
                                        float3 m0_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 1U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 2U]))));
                                        float3 m1_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0 + 4U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 5U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 6U]))));
                                        float3 m2_0 = float3((as_type<float>((kernelContext_2->instances_0[ib_0 + 8U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 9U]))), (as_type<float>((kernelContext_2->instances_0[ib_0 + 10U]))));

                                        float3 _S84 = float3(dot(m0_0, rgtLoc_0), dot(m1_0, rgtLoc_0), dot(m2_0, rgtLoc_0));

#line 455
                                        indirect_2 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 455
                                        added_1 = _S84;

#line 448
                                    }
                                    else
                                    {

#line 448
                                        indirect_2 = fwdLoc_0;

#line 448
                                        added_1 = rgtLoc_0;

#line 448
                                    }

#line 457
                                    float wfLen2_0 = dot(indirect_2, indirect_2);
                                    if(wfLen2_0 >= 9.999999960041972e-13f)
                                    {
                                        float3 wf_0 = indirect_2 * float3(rsqrt(wfLen2_0)) ;
                                        float3 wr1_0 = added_1 - wf_0 * float3(dot(added_1, wf_0)) ;
                                        float wrLen2_0 = dot(wr1_0, wr1_0);
                                        if(wrLen2_0 >= 9.999999960041972e-13f)
                                        {
                                            float3 _S85 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S86 = _S81 - floor(_S81);
                                            float _S87 = _S82 - floor(_S82);

#line 467
                                            s_2 = 0U;

#line 467
                                            diffuse_1 = _S24;

                                            for(;;)
                                            {

#line 469
                                                if(s_2 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 469
                                                    break;
                                                }
                                                if((slotMask_0 & (1U << s_2)) == 0U)
                                                {

#line 472
                                                    s_2 = s_2 + 1U;

#line 469
                                                    continue;
                                                }

#line 469
                                                float3 _S88 = sl_0->dir_0[s_2];

#line 474
                                                if((dot(sl_0->dir_0[s_2], sl_0->dir_0[s_2])) < 9.99999997475242708e-07f)
                                                {

#line 474
                                                    diffuse_1 = diffuse_1 + sl_0->u_1[s_2] * float3(sl_0->resp_0[s_2]) ;


                                                    s_2 = s_2 + 1U;

#line 469
                                                    continue;
                                                }

#line 479
                                                float lx_0 = dot(_S88, _S85);
                                                float lz_0 = dot(_S88, wf_0);
                                                float hlen2_0 = lx_0 * lx_0 + lz_0 * lz_0;
                                                if(hlen2_0 > 9.999999960041972e-13f)
                                                {

#line 482
                                                    reflectionKept_1 = clamp(lz_0 * rsqrt(hlen2_0), -1.0f, 1.0f);

#line 482
                                                }
                                                else
                                                {

#line 482
                                                    reflectionKept_1 = 0.0f;

#line 482
                                                }
                                                if(_S79)
                                                {

#line 483
                                                    rightSide_0 = lx_0 < 0.0f;

#line 483
                                                }
                                                else
                                                {

#line 483
                                                    rightSide_0 = lx_0 >= 0.0f;

#line 483
                                                }
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S78, 0.0f, 1.0f);

                                                if(_S83)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 488
                                                        depthBand_0 = _S86;

#line 488
                                                    }
                                                    else
                                                    {

#line 488
                                                        depthBand_0 = 1.0f - _S86;

#line 488
                                                    }

#line 488
                                                    float3 _S89 = bilinearTex_0(texSlot_2, depthBand_0, _S87, kernelContext_2);

#line 488
                                                    depthBand_0 = _S89.x;

#line 486
                                                }
                                                else
                                                {

#line 493
                                                    float sc_0 = clamp(hitFaceSdf_0, 0.0f, 1.0f);
                                                    if(rightSide_0)
                                                    {

#line 494
                                                        depthBand_0 = sc_0;

#line 494
                                                    }
                                                    else
                                                    {

#line 494
                                                        depthBand_0 = 1.0f - sc_0;

#line 494
                                                    }

#line 486
                                                }

#line 497
                                                if(_S77 > 0.0f)
                                                {

#line 497
                                                    float _S90 = 0.5f * _S77;

#line 497
                                                    totalW_0 = smoothstepRust_0(thresh_0 - _S90, thresh_0 + _S90, depthBand_0);

#line 497
                                                }
                                                else
                                                {

#line 498
                                                    if(depthBand_0 >= thresh_0)
                                                    {

#line 498
                                                        totalW_0 = 1.0f;

#line 498
                                                    }
                                                    else
                                                    {

#line 498
                                                        totalW_0 = 0.0f;

#line 498
                                                    }

#line 497
                                                }

#line 497
                                                diffuse_1 = diffuse_1 + sl_0->u_1[s_2] * (_S76 + (float3(1.0f)  - _S76) * float3((totalW_0 * sl_0->lit_0[s_2])) );

#line 469
                                                s_2 = s_2 + 1U;

#line 469
                                            }

#line 469
                                            diffuse_1 = mix(diffuse_0, diffuse_1, float3((_S16 * fsStrength_0)) );

#line 463
                                        }
                                        else
                                        {

#line 463
                                            diffuse_1 = diffuse_0;

#line 463
                                        }

#line 458
                                    }
                                    else
                                    {

#line 458
                                        diffuse_1 = diffuse_0;

#line 458
                                    }

#line 443
                                }
                                else
                                {

#line 443
                                    diffuse_1 = diffuse_0;

#line 443
                                }

#line 443
                                indirect_2 = specular_0;

#line 430
                            }
                            else
                            {

#line 508
                                if(kind_0 == 6U)
                                {
                                    uint shiftTex_0 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                    float3 _S91 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))));
                                    float hStr_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                                    float _S92 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                                    float _S93 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                                    float hShift_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 8U])));
                                    float hShiftScale_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 9U])));
                                    float hAngle_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 10U])));
                                    float3 _S94 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 13U]))));
                                    float secStr_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 14U])));
                                    float secShift_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 15U])));

                                    bool _S95 = hStr_0 > 0.0f;

#line 522
                                    if(_S95)
                                    {

#line 522
                                        hasInput_0 = true;

#line 522
                                    }
                                    else
                                    {

#line 522
                                        hasInput_0 = secStr_0 > 0.0f;

#line 522
                                    }

#line 522
                                    if(hasInput_0)
                                    {

#line 522
                                        _S52 = (dot(n_0, n_0)) >= 0.5f;

#line 522
                                    }
                                    else
                                    {

#line 522
                                        _S52 = false;

#line 522
                                    }

#line 522
                                    if(_S52)
                                    {
                                        uint _S96 = 3U * pixel_0;

#line 524
                                        uint _S97 = _S96 + 1U;

#line 524
                                        float3 hitTangent_0 = float3(kernelContext_2->tangents_0[_S96], kernelContext_2->tangents_0[_S97], kernelContext_2->tangents_0[_S96 + 2U]);

                                        if((dot(hitTangent_0, hitTangent_0)) > 0.25f)
                                        {

#line 526
                                            indirect_2 = hitTangent_0;

#line 526
                                        }
                                        else
                                        {

#line 527
                                            if((abs(n_0.y)) < 0.89999997615814209f)
                                            {

#line 527
                                                ambient_0 = float3(0.0f, 1.0f, 0.0f);

#line 527
                                            }
                                            else
                                            {

#line 527
                                                ambient_0 = _S25;

#line 527
                                            }

#line 527
                                            indirect_2 = ambient_0;

#line 526
                                        }

                                        float3 t_2 = indirect_2 - n_0 * float3(dot(indirect_2, n_0)) ;
                                        if((dot(t_2, t_2)) < 9.99999993922529029e-09f)
                                        {
                                            if((abs(n_0.x)) < 0.89999997615814209f)
                                            {

#line 531
                                                added_1 = _S25;

#line 531
                                            }
                                            else
                                            {

#line 531
                                                added_1 = float3(0.0f, 1.0f, 0.0f);

#line 531
                                            }

#line 531
                                            added_1 = added_1 - n_0 * float3(dot(added_1, n_0)) ;

#line 529
                                        }
                                        else
                                        {

#line 529
                                            added_1 = t_2;

#line 529
                                        }

#line 534
                                        float3 t_3 = normalize(added_1);

                                        float rad_1 = radians_0(hAngle_0);
                                        float3 tDir_0 = float3(cos(rad_1))  * t_3 + float3(sin(rad_1))  * cross(n_0, t_3);


                                        if(shiftTex_0 > 0U)
                                        {
                                            float _S98 = kernelContext_2->uvSdf_0[_S96];

#line 542
                                            float _S99 = kernelContext_2->uvSdf_0[_S97];

#line 542
                                            float3 _S100 = bilinearTex_0(shiftTex_0, _S98 - floor(_S98), _S99 - floor(_S99), kernelContext_2);

#line 542
                                            reflectionKept_1 = (_S100.x - 0.5f) * hShiftScale_0;

#line 540
                                        }
                                        else
                                        {

#line 540
                                            reflectionKept_1 = 0.0f;

#line 540
                                        }

#line 547
                                        float3 t1v_0 = tDir_0 + n_0 * float3((hShift_0 + reflectionKept_1)) ;
                                        float3 _S101 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S102 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 550
                                        s_2 = 0U;

#line 550
                                        diffuse_1 = _S24;

                                        for(;;)
                                        {

#line 552
                                            if(s_2 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 552
                                                break;
                                            }
                                            if((slotMask_0 & (1U << s_2)) == 0U)
                                            {

#line 555
                                                s_2 = s_2 + 1U;

#line 552
                                                continue;
                                            }


                                            float3 hv_1 = sl_0->dir_0[s_2] + view_0;
                                            float len2_2 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                            {

#line 558
                                                _S61 = true;

#line 558
                                            }
                                            else
                                            {

#line 558
                                                _S61 = len2_2 < 9.99999993922529029e-09f;

#line 558
                                            }

#line 558
                                            if(_S61)
                                            {

#line 559
                                                s_2 = s_2 + 1U;

#line 552
                                                continue;
                                            }

#line 560
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_2)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 562
                                                s_2 = s_2 + 1U;

#line 552
                                                continue;
                                            }

#line 563
                                            if(_S95)
                                            {
                                                float td1_0 = clamp(dot(_S101, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S93 > 0.0f)
                                                {

#line 568
                                                    float _S103 = 0.5f * _S93;

#line 568
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S92 - _S103, _S92 + _S103, x1_0);

#line 568
                                                }
                                                else
                                                {

#line 569
                                                    if(x1_0 <= _S92)
                                                    {

#line 569
                                                        depthBand_0 = 1.0f;

#line 569
                                                    }
                                                    else
                                                    {

#line 569
                                                        depthBand_0 = 0.0f;

#line 569
                                                    }

#line 568
                                                }

#line 568
                                                specular_2 = diffuse_1 + _S91 * float3((hStr_0 * depthBand_0 * sl_0->lit_0[s_2])) ;

#line 563
                                            }
                                            else
                                            {

#line 563
                                                specular_2 = diffuse_1;

#line 563
                                            }

#line 563
                                            float3 hairSp_0;

#line 572
                                            if(secStr_0 > 0.0f)
                                            {
                                                float td2_0 = clamp(dot(_S102, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S93 > 0.0f)
                                                {

#line 577
                                                    float _S104 = 0.5f * _S93;

#line 577
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S92 - _S104, _S92 + _S104, x2_0);

#line 577
                                                }
                                                else
                                                {

#line 578
                                                    if(x2_0 <= _S92)
                                                    {

#line 578
                                                        depthBand_0 = 1.0f;

#line 578
                                                    }
                                                    else
                                                    {

#line 578
                                                        depthBand_0 = 0.0f;

#line 578
                                                    }

#line 577
                                                }

#line 577
                                                hairSp_0 = specular_2 + _S94 * float3((secStr_0 * depthBand_0 * sl_0->lit_0[s_2])) ;

#line 572
                                            }
                                            else
                                            {

#line 572
                                                hairSp_0 = specular_2;

#line 572
                                            }

#line 572
                                            diffuse_1 = hairSp_0;

#line 552
                                            s_2 = s_2 + 1U;

#line 552
                                        }

#line 522
                                    }
                                    else
                                    {

#line 522
                                        diffuse_1 = _S24;

#line 522
                                    }

#line 522
                                    indirect_2 = mix(specular_0, diffuse_1, float3(_S17) );

#line 508
                                }
                                else
                                {

#line 508
                                    indirect_2 = specular_0;

#line 508
                                }

#line 508
                                diffuse_1 = diffuse_0;

#line 430
                            }

#line 344
                        }

#line 200
                        float3 _S105 = indirect_2;

#line 200
                        indirect_2 = indirect_0;

#line 200
                        added_1 = _S105;

#line 200
                        reflectionKept_1 = reflectionKept_0;

#line 329
                    }

#line 200
                    float3 _S106 = added_1;

#line 200
                    added_1 = added_0;

#line 200
                    specular_2 = _S106;

#line 260
                }

#line 243
            }

#line 243
            specular_0 = specular_2;

#line 221
        }

#line 217
        uint _S107 = li_0 + 1U;

#line 217
        diffuse_0 = diffuse_1;

#line 217
        li_0 = _S107;

#line 217
        indirect_0 = indirect_2;

#line 217
        added_0 = added_1;

#line 217
        reflectionKept_0 = reflectionKept_1;

#line 217
    }

#line 587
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
    uint _S108 = tid_1.x;

#line 30
    bool _S109;

#line 30
    if(_S108 >= w_3)
    {

#line 30
        _S109 = true;

#line 30
    }
    else
    {

#line 30
        _S109 = (tid_1.y) >= h_4;

#line 30
    }

#line 30
    if(_S109)
    {

#line 31
        return;
    }

#line 32
    uint pixel_1 = tid_1.y * w_3 + _S108;
    uint lo_0 = pixel_1 * 89U;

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
        _S109 = true;

#line 46
    }
    else
    {

#line 46
        _S109 = matId_1 > ((&kernelContext_3)->stylizeParams_0)[21U];

#line 46
    }

#line 46
    if(_S109)
    {
        float3 sum_0 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S110 = 3U * pixel_1;

#line 49
        *((&kernelContext_3)->outColor_0+_S110) = sum_0.x;
        *((&kernelContext_3)->outColor_0+(_S110 + 1U)) = sum_0.y;
        *((&kernelContext_3)->outColor_0+(_S110 + 2U)) = sum_0.z;
        return;
    }



    uint layerFlags_1 = (&kernelContext_3)->stylizeHeaders_0[(matId_1 - 1U) * 20U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 sum_1 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S111 = 3U * pixel_1;

#line 61
        *((&kernelContext_3)->outColor_0+_S111) = sum_1.x;
        *((&kernelContext_3)->outColor_0+(_S111 + 1U)) = sum_1.y;
        *((&kernelContext_3)->outColor_0+(_S111 + 2U)) = sum_1.z;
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
        float3 _S112 = float3(0.0f) ;

#line 73
        (&sl_1)->u_1[s_4] = _S112;
        (&sl_1)->resp_0[s_4] = 0.0f;
        (&sl_1)->s_1[s_4] = _S112;
        (&sl_1)->dir_0[s_4] = _S112;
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
            uint _S113 = s_4;

#line 87
            float _S114;
            if(lu_0 > 0.0f)
            {

#line 88
                _S114 = (&kernelContext_3)->lighting_0[so_0 + 4U] / lu_0;

#line 88
            }
            else
            {

#line 88
                _S114 = 0.0f;

#line 88
            }

#line 88
            (&sl_1)->resp_0[_S113] = _S114;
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
    uint2 _S115 = tid_1.xy;

#line 132 "shaders/include/stylize_core.slang"
    float4 _S116 = float4(0.0f, 0.0f, 0.0f, 1.0f);

#line 132
    thread StySlots_0 _S117 = sl_1;

#line 132
    float3 _S118 = evalStylizePixel_0(_S115, w_3, h_4, pixel_1, matId_1, layerFlags_1, slotMask_1, directDiffuse_1, indirectDiffuse_1, physSpecular_1, transmission_1, emission_1, &_S117, _S116, &kernelContext_3);

#line 104 "shaders/stylize.slang"
    uint _S119 = 3U * pixel_1;

#line 104
    *((&kernelContext_3)->outColor_0+_S119) = _S118.x;
    *((&kernelContext_3)->outColor_0+(_S119 + 1U)) = _S118.y;
    *((&kernelContext_3)->outColor_0+(_S119 + 2U)) = _S118.z;
    return;
}

