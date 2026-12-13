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


#line 34 "shaders/include/stylize_core.slang"
float styLum_0(float3 c_0)
{

#line 34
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


#line 69 "shaders/include/stylize_core.slang"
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

#line 134
    uint _S15 = matId_0 - 1U;

#line 134
    uint ho_0 = _S15 * 28U;
    float _S16 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0])));
    float _S17 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 2U])));
    float _S18 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>((kernelContext_2->stylizeHeaders_0[ho_0 + 5U])));
    uint _S19 = kernelContext_2->stylizeHeaders_0[ho_0 + 6U];
    uint _S20 = kernelContext_2->stylizeHeaders_0[ho_0 + 7U];

#line 141
    float3 n_0;


    if((layerFlags_0 & 8U) != 0U)
    {

#line 144
        uint _S21 = 3U * pixel_0;

#line 144
        n_0 = float3(kernelContext_2->normals_0[_S21], kernelContext_2->normals_0[_S21 + 1U], kernelContext_2->normals_0[_S21 + 2U]);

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
        uint _S22 = 4U * pixel_0;

#line 147
        albedo_0 = float3(kernelContext_2->albedoDepth_0[_S22], kernelContext_2->albedoDepth_0[_S22 + 1U], kernelContext_2->albedoDepth_0[_S22 + 2U]);

#line 147
    }
    else
    {

#line 147
        albedo_0 = float3(0.0f) ;

#line 147
    }


    float3 _S23 = float3(0.0f) ;
    float3 _S24 = float3(1.0f, 0.0f, 0.0f);
    float2 _S25 = float2(0.0f) ;

#line 152
    float3 view_0;

#line 152
    float3 camRight_0;

#line 152
    float2 normalView_0;
    if((layerFlags_0 & 2U) != 0U)
    {
        float tFov_0 = (as_type<float>((kernelContext_2->stylizeParams_0[4U])));
        float _S26 = float(w_2);

#line 156
        float _S27 = float(h_3);
        float3 dv_0 = float3((2.0f * (float(tid_0.x) + 0.5f) / _S26 - 1.0f + (as_type<float>((kernelContext_2->stylizeParams_0[5U])))) * (_S26 / _S27) * tFov_0, (1.0f - 2.0f * (float(tid_0.y) + 0.5f) / _S27 + (as_type<float>((kernelContext_2->stylizeParams_0[6U])))) * tFov_0, -1.0f);

#line 163
        float _S28 = (as_type<float>((kernelContext_2->stylizeParams_0[7U])));

#line 163
        float _S29 = (as_type<float>((kernelContext_2->stylizeParams_0[8U])));
        float _S30 = (as_type<float>((kernelContext_2->stylizeParams_0[10U])));

#line 164
        float _S31 = (as_type<float>((kernelContext_2->stylizeParams_0[11U])));
        float _S32 = (as_type<float>((kernelContext_2->stylizeParams_0[13U])));

#line 165
        float _S33 = (as_type<float>((kernelContext_2->stylizeParams_0[14U])));

        float3 camRight_1 = float3(_S28, _S30, _S32);

        float2 _S34 = float2(dot(n_0, camRight_1), dot(n_0, float3(_S29, _S31, _S33)));

#line 169
        view_0 = - float3(dot(float3(_S28, _S29, (as_type<float>((kernelContext_2->stylizeParams_0[9U])))), dv_0), dot(float3(_S30, _S31, (as_type<float>((kernelContext_2->stylizeParams_0[12U])))), dv_0), dot(float3(_S32, _S33, (as_type<float>((kernelContext_2->stylizeParams_0[15U])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;

#line 169
        normalView_0 = _S34;

#line 169
        camRight_0 = camRight_1;

#line 153
    }
    else
    {

#line 153
        view_0 = _S23;

#line 153
        normalView_0 = _S25;

#line 153
        camRight_0 = _S24;

#line 153
    }

#line 153
    float3 ambient_0;

#line 153
    float3 reflections_0;

#line 153
    uint li_0;

#line 153
    float reflectionKept_0;

#line 153
    float reflectionKept_1;

#line 153
    float totalW_0;

#line 173
    if(hGi_0 > 0.0f)
    {
        uint _S35 = kernelContext_2->stylizeParams_0[21U];

#line 175
        li_0 = 0U;

#line 175
        ambient_0 = _S23;

#line 175
        reflections_0 = _S23;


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
            uint ab_0 = (li_0 * _S35 + _S15) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 1U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = reflections_0 + float3((as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 3U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 4U]))), (as_type<float>((kernelContext_2->ambientSums_0[ab_0 + 5U]))));

#line 178
            li_0 = li_0 + 1U;

#line 178
            ambient_0 = sumInd_0;

#line 178
            reflections_0 = sumAlb_0;

#line 178
        }

#line 185
        float _S36 = reflections_0.x;

#line 185
        if(_S36 > 9.99999997475242708e-07f)
        {

#line 185
            reflectionKept_0 = ambient_0.x / _S36;

#line 185
        }
        else
        {

#line 185
            reflectionKept_0 = 0.0f;

#line 185
        }
        float _S37 = reflections_0.y;

#line 186
        if(_S37 > 9.99999997475242708e-07f)
        {

#line 186
            reflectionKept_1 = ambient_0.y / _S37;

#line 186
        }
        else
        {

#line 186
            reflectionKept_1 = 0.0f;

#line 186
        }
        float _S38 = reflections_0.z;

#line 187
        if(_S38 > 9.99999997475242708e-07f)
        {

#line 187
            totalW_0 = ambient_0.z / _S38;

#line 187
        }
        else
        {

#line 187
            totalW_0 = 0.0f;

#line 187
        }

#line 187
        ambient_0 = float3(reflectionKept_0, reflectionKept_1, totalW_0);

#line 173
    }
    else
    {

#line 173
        ambient_0 = _S23;

#line 173
    }

#line 192
    float3 _S39 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );

#line 192
    float3 specular_0;


    if((layerFlags_0 & 4U) != 0U)
    {

#line 195
        li_0 = 0U;

#line 195
        reflections_0 = _S23;


        for(;;)
        {

#line 198
            if(li_0 < 4U)
            {
            }
            else
            {

#line 198
                break;
            }
            if((slotMask_0 & (1U << li_0)) == 0U)
            {

#line 201
                li_0 = li_0 + 1U;

#line 198
                continue;
            }

#line 198
            reflections_0 = reflections_0 + sl_0->s_1[li_0] * float3((max(dot(n_0, sl_0->dir_0[li_0]), 0.0f) * sl_0->lit_0[li_0])) ;

#line 198
            li_0 = li_0 + 1U;

#line 198
        }

#line 204
        float3 specular_1 = clamp(reflections_0, _S23, max(physSpecular_0, _S23));

#line 204
        reflections_0 = physSpecular_0 - specular_1;

#line 204
        specular_0 = specular_1;

#line 195
    }
    else
    {

#line 195
        reflections_0 = _S23;

#line 195
        specular_0 = physSpecular_0;

#line 195
    }

#line 207
    float _S40 = 1.0f - hRefl_0;

#line 207
    float3 diffuse_0 = directDiffuse_0;

#line 207
    li_0 = 0U;

#line 207
    float3 indirect_0 = _S39;

#line 207
    float3 added_0 = _S23;

#line 207
    reflectionKept_0 = _S40;


    for(;;)
    {

#line 210
        if(li_0 < _S20)
        {
        }
        else
        {

#line 210
            break;
        }
        uint lo2_0 = (_S19 + li_0) * 16U;
        uint kind_0 = kernelContext_2->stylizeLayers_0[lo2_0];

#line 213
        float3 diffuse_1;

#line 213
        float3 indirect_1;

#line 213
        float3 added_1;

#line 213
        uint s_2;
        if(kind_0 == 0U)
        {
            float _S41 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U])));
            float _S42 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
            uint _S43 = kernelContext_2->stylizeLayers_0[lo2_0 + 3U];
            uint _S44 = kernelContext_2->stylizeLayers_0[lo2_0 + 4U];

#line 219
            s_2 = 0U;

#line 219
            diffuse_1 = _S23;

            for(;;)
            {

#line 221
                if(s_2 < 4U)
                {
                }
                else
                {

#line 221
                    break;
                }
                if((slotMask_0 & (1U << s_2)) == 0U)
                {

#line 224
                    s_2 = s_2 + 1U;

#line 221
                    continue;
                }

#line 221
                float3 _S45 = sl_0->u_1[s_2];

#line 221
                float3 _S46 = rampColor_0(_S41, _S42, _S43, _S44, sl_0->resp_0[s_2], kernelContext_2);

#line 221
                diffuse_1 = diffuse_1 + _S45 * _S46;

#line 221
                s_2 = s_2 + 1U;

#line 221
            }

#line 221
            diffuse_1 = mix(diffuse_0, diffuse_1, float3(_S16) );

#line 221
            indirect_1 = indirect_0;

#line 221
            added_1 = added_0;

#line 221
            reflectionKept_1 = reflectionKept_0;

#line 214
        }
        else
        {

#line 214
            float3 specular_2;

#line 229
            if(kind_0 == 1U)
            {

#line 229
                s_2 = 0U;

#line 229
                diffuse_1 = _S23;


                for(;;)
                {

#line 232
                    if(s_2 < 4U)
                    {
                    }
                    else
                    {

#line 232
                        break;
                    }
                    if((slotMask_0 & (1U << s_2)) != 0U)
                    {

#line 234
                        diffuse_1 = diffuse_1 + sl_0->u_1[s_2];

#line 234
                    }

#line 232
                    s_2 = s_2 + 1U;

#line 232
                }

#line 237
                float full_0 = styLum_0(diffuse_1);
                if(full_0 > 9.99999997475242708e-07f)
                {

#line 238
                    reflectionKept_1 = clamp(1.0f - styLum_0(diffuse_0) / full_0, 0.0f, 1.0f);

#line 238
                }
                else
                {

#line 238
                    reflectionKept_1 = 0.0f;

#line 238
                }


                float3 _S47 = float3((reflectionKept_1 * _S18)) ;
                float3 _S48 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])))), _S47);

#line 242
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])))), _S47);

#line 242
                indirect_1 = _S48;

#line 242
                added_1 = added_0;

#line 242
                specular_2 = specular_0;

#line 242
                reflectionKept_1 = reflectionKept_0;

#line 229
            }
            else
            {

#line 229
                float lit_1;

#line 229
                bool hasInput_0;

#line 244
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U])));
                    float _S49 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 7U])));
                    if(rimStrength_0 > 0.0f)
                    {

#line 251
                        hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 251
                    }
                    else
                    {

#line 251
                        hasInput_0 = false;

#line 251
                    }

#line 251
                    if(hasInput_0)
                    {
                        float x_4 = 1.0f - max(dot(n_0, view_0), 0.0f);
                        float edge_0 = 1.0f - rimWidth_0;
                        if(rimFeather_0 > 0.0f)
                        {

#line 255
                            float _S50 = 0.5f * rimFeather_0;

#line 255
                            reflectionKept_1 = smoothstepRust_0(edge_0 - _S50, edge_0 + _S50, x_4);

#line 255
                        }
                        else
                        {

#line 255
                            if(x_4 >= edge_0)
                            {

#line 255
                                reflectionKept_1 = 1.0f;

#line 255
                            }
                            else
                            {

#line 255
                                reflectionKept_1 = 0.0f;

#line 255
                            }

#line 255
                        }

#line 255
                        s_2 = 0U;

#line 255
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 257
                            if(s_2 < 4U)
                            {
                            }
                            else
                            {

#line 257
                                break;
                            }
                            if((slotMask_0 & (1U << s_2)) != 0U)
                            {

#line 259
                                totalW_0 = totalW_0 + (styLum_0(sl_0->u_1[s_2]) + styLum_0(sl_0->s_1[s_2]));

#line 259
                            }

#line 257
                            s_2 = s_2 + 1U;

#line 257
                        }

#line 262
                        if(totalW_0 > 0.0f)
                        {

#line 262
                            uint s_3 = 0U;

#line 262
                            lit_1 = 0.0f;


                            for(;;)
                            {

#line 265
                                if(s_3 < 4U)
                                {
                                }
                                else
                                {

#line 265
                                    break;
                                }
                                if((slotMask_0 & (1U << s_3)) == 0U)
                                {

#line 268
                                    s_3 = s_3 + 1U;

#line 265
                                    continue;
                                }

#line 265
                                lit_1 = lit_1 + (styLum_0(sl_0->u_1[s_3]) + styLum_0(sl_0->s_1[s_3])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_0->dir_0[s_3]), 0.0f, 1.0f) - 1.0f) * _S49) * sl_0->lit_0[s_3];

#line 265
                                s_3 = s_3 + 1U;

#line 265
                            }

#line 265
                            diffuse_1 = added_0 + rimCol_0 * float3((rimStrength_0 * reflectionKept_1 * lit_1)) ;

#line 262
                        }
                        else
                        {

#line 262
                            diffuse_1 = added_0;

#line 262
                        }

#line 251
                    }
                    else
                    {

#line 251
                        diffuse_1 = added_0;

#line 251
                    }

#line 208
                    float3 _S51 = diffuse_1;

#line 208
                    diffuse_1 = diffuse_0;

#line 208
                    indirect_1 = indirect_0;

#line 208
                    added_1 = _S51;

#line 208
                    specular_2 = specular_0;

#line 208
                    reflectionKept_1 = reflectionKept_0;

#line 244
                }
                else
                {

#line 278
                    if(kind_0 == 3U)
                    {
                        uint texSlot_1 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U])));

#line 284
                            float3 _S52 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_2);

#line 284
                            float3 _S53 = float3(1.0f) ;



                            float _S54 = 1.0f - mcStrength_0;

#line 288
                            float3 _S55 = float3(_S54) ;

#line 288
                            float3 indirect_2 = indirect_0 * _S55;
                            float3 specular_3 = specular_0 * _S55;
                            float reflectionKept_2 = reflectionKept_0 * _S54;

#line 290
                            diffuse_1 = mix(diffuse_0, _S52 * (_S53 + (albedo_0 - _S53) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

#line 290
                            indirect_1 = indirect_2;

#line 290
                            added_1 = specular_3;

#line 290
                            reflectionKept_1 = reflectionKept_2;

#line 281
                        }
                        else
                        {

#line 281
                            diffuse_1 = diffuse_0;

#line 281
                            indirect_1 = indirect_0;

#line 281
                            added_1 = specular_0;

#line 281
                            reflectionKept_1 = reflectionKept_0;

#line 281
                        }

#line 278
                    }
                    else
                    {

#line 278
                        bool _S56;

#line 278
                        bool _S57;

#line 278
                        bool rightSide_0;

#line 293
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

#line 304
                                hasInput_0 = (dot(n_0, n_0)) >= 0.5f;

#line 304
                            }
                            else
                            {

#line 304
                                hasInput_0 = false;

#line 304
                            }

#line 304
                            if(hasInput_0)
                            {
                                if((dot(camRight_0, camRight_0)) > 0.5f)
                                {

#line 306
                                    diffuse_1 = camRight_0;

#line 306
                                }
                                else
                                {

#line 306
                                    diffuse_1 = _S24;

#line 306
                                }
                                float3 tx_0 = diffuse_1 - n_0 * float3(dot(diffuse_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 310
                                        indirect_1 = _S24;

#line 310
                                    }
                                    else
                                    {

#line 310
                                        indirect_1 = float3(0.0f, 1.0f, 0.0f);

#line 310
                                    }

#line 310
                                    indirect_1 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;

#line 308
                                }
                                else
                                {

#line 308
                                    indirect_1 = tx_0;

#line 308
                                }

#line 313
                                float3 tx_1 = normalize(indirect_1);
                                float3 _S63 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S64 = sin(rad_0);
                                float _S65 = cos(rad_0);

#line 317
                                s_2 = 0U;

#line 317
                                added_1 = _S23;

                                for(;;)
                                {

#line 319
                                    if(s_2 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 319
                                        break;
                                    }
                                    if((slotMask_0 & (1U << s_2)) == 0U)
                                    {

#line 322
                                        s_2 = s_2 + 1U;

#line 319
                                        continue;
                                    }


                                    float3 hv_0 = sl_0->dir_0[s_2] + view_0;
                                    float len2_0 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                    {

#line 325
                                        _S56 = true;

#line 325
                                    }
                                    else
                                    {

#line 325
                                        _S56 = len2_0 < 9.99999993922529029e-09f;

#line 325
                                    }

#line 325
                                    if(_S56)
                                    {

#line 326
                                        s_2 = s_2 + 1U;

#line 319
                                        continue;
                                    }

#line 327
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_0)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 330
                                        s_2 = s_2 + 1U;

#line 319
                                        continue;
                                    }

#line 331
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S63);
                                    if(_S58 == 2U)
                                    {
                                        if(_S59 == 0U)
                                        {

#line 336
                                            s_2 = s_2 + 1U;

#line 319
                                            continue;
                                        }

#line 339
                                        float _S66 = max(sqrt(2.0f * _S60), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S65 * ox_0 + _S64 * oy_0) / _S66;
                                        float v_1 = 0.5f - 0.5f * (- _S64 * ox_0 + _S65 * oy_0) / _S66;
                                        if(u_2 < 0.0f)
                                        {

#line 342
                                            _S57 = true;

#line 342
                                        }
                                        else
                                        {

#line 342
                                            _S57 = u_2 > 1.0f;

#line 342
                                        }

#line 342
                                        if(_S57)
                                        {

#line 342
                                            rightSide_0 = true;

#line 342
                                        }
                                        else
                                        {

#line 342
                                            rightSide_0 = v_1 < 0.0f;

#line 342
                                        }

#line 342
                                        bool _S67;

#line 342
                                        if(rightSide_0)
                                        {

#line 342
                                            _S67 = true;

#line 342
                                        }
                                        else
                                        {

#line 342
                                            _S67 = v_1 > 1.0f;

#line 342
                                        }

#line 342
                                        if(_S67)
                                        {

#line 343
                                            s_2 = s_2 + 1U;

#line 319
                                            continue;
                                        }

#line 319
                                        float3 _S68 = bilinearTex_0(_S59, u_2, v_1, kernelContext_2);

#line 319
                                        added_1 = added_1 + _S68 * float3(sl_0->lit_0[s_2]) ;

#line 345
                                        s_2 = s_2 + 1U;

#line 319
                                        continue;
                                    }

#line 348
                                    if(_S58 == 0U)
                                    {

#line 348
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 348
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S59)));
                                        float a_0 = _S65 * ox_0 + _S64 * oy_0;
                                        float b_0 = - _S64 * ox_0 + _S65 * oy_0;

#line 356
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 348
                                    }

#line 360
                                    if(_S62 != 0U)
                                    {
                                        if(_S60 > 0.0f)
                                        {

#line 362
                                            totalW_0 = clamp(1.0f - reflectionKept_1 / _S60, 0.0f, 1.0f);

#line 362
                                        }
                                        else
                                        {

#line 362
                                            if(reflectionKept_1 <= 0.0f)
                                            {

#line 362
                                                totalW_0 = 1.0f;

#line 362
                                            }
                                            else
                                            {

#line 362
                                                totalW_0 = 0.0f;

#line 362
                                            }

#line 362
                                        }

#line 362
                                        float3 _S69 = rampColor_0((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_2->stylizeLayers_0[lo2_0 + 13U], kernelContext_2->stylizeLayers_0[lo2_0 + 14U], totalW_0, kernelContext_2);

#line 362
                                        specular_2 = _S69;

#line 360
                                    }
                                    else
                                    {


                                        if(_S61 > 0.0f)
                                        {
                                            float _S70 = 0.5f * _S61;

#line 367
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S60 - _S70, _S60 + _S70, reflectionKept_1))) ;

#line 365
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S60)
                                            {

#line 371
                                                totalW_0 = 1.0f;

#line 371
                                            }
                                            else
                                            {

#line 371
                                                totalW_0 = 0.0f;

#line 371
                                            }

#line 371
                                            specular_2 = float3(totalW_0) ;

#line 365
                                        }

#line 360
                                    }

#line 360
                                    added_1 = added_1 + specular_2 * float3(sl_0->lit_0[s_2]) ;

#line 319
                                    s_2 = s_2 + 1U;

#line 319
                                }

#line 319
                                diffuse_1 = spCol_0 * float3(spStrength_0)  * added_1;

#line 304
                            }
                            else
                            {

#line 304
                                diffuse_1 = _S23;

#line 304
                            }

#line 377
                            float3 _S71 = mix(specular_0, diffuse_1, float3(_S17) );

#line 377
                            diffuse_1 = diffuse_0;

#line 377
                            indirect_1 = indirect_0;

#line 377
                            added_1 = _S71;

#line 293
                        }
                        else
                        {

#line 379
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

#line 389
                                float _S77 = kernelContext_2->uvSdf_0[_S76];

#line 389
                                float _S78 = kernelContext_2->uvSdf_0[_S76 + 1U];
                                float hitFaceSdf_0 = kernelContext_2->uvSdf_0[_S76 + 2U];
                                bool _S79 = texSlot_2 > 0U;

#line 391
                                if(_S79)
                                {

#line 391
                                    hasInput_0 = true;

#line 391
                                }
                                else
                                {

#line 391
                                    hasInput_0 = hitFaceSdf_0 >= 0.0f;

#line 391
                                }
                                if(fsStrength_0 > 0.0f)
                                {

#line 392
                                    _S56 = (dot(n_0, n_0)) >= 0.5f;

#line 392
                                }
                                else
                                {

#line 392
                                    _S56 = false;

#line 392
                                }

#line 392
                                if(_S56)
                                {

#line 392
                                    _S57 = hasInput_0;

#line 392
                                }
                                else
                                {

#line 392
                                    _S57 = false;

#line 392
                                }

#line 392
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

#line 404
                                        diffuse_1 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 404
                                        indirect_1 = _S80;

#line 397
                                    }
                                    else
                                    {

#line 397
                                        diffuse_1 = fwdLoc_0;

#line 397
                                        indirect_1 = rgtLoc_0;

#line 397
                                    }

#line 406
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

#line 416
                                            s_2 = 0U;

#line 416
                                            added_1 = _S23;

                                            for(;;)
                                            {

#line 418
                                                if(s_2 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 418
                                                    break;
                                                }
                                                if((slotMask_0 & (1U << s_2)) == 0U)
                                                {

#line 421
                                                    s_2 = s_2 + 1U;

#line 418
                                                    continue;
                                                }

#line 418
                                                float3 _S84 = sl_0->dir_0[s_2];

#line 423
                                                if((dot(sl_0->dir_0[s_2], sl_0->dir_0[s_2])) < 9.99999997475242708e-07f)
                                                {

#line 423
                                                    added_1 = added_1 + sl_0->u_1[s_2] * float3(sl_0->resp_0[s_2]) ;


                                                    s_2 = s_2 + 1U;

#line 418
                                                    continue;
                                                }

#line 428
                                                float lx_0 = dot(_S84, _S81);
                                                float lz_0 = dot(_S84, wf_0);
                                                float hlen2_0 = lx_0 * lx_0 + lz_0 * lz_0;
                                                if(hlen2_0 > 9.999999960041972e-13f)
                                                {

#line 431
                                                    reflectionKept_1 = clamp(lz_0 * rsqrt(hlen2_0), -1.0f, 1.0f);

#line 431
                                                }
                                                else
                                                {

#line 431
                                                    reflectionKept_1 = 0.0f;

#line 431
                                                }
                                                if(_S75)
                                                {

#line 432
                                                    rightSide_0 = lx_0 < 0.0f;

#line 432
                                                }
                                                else
                                                {

#line 432
                                                    rightSide_0 = lx_0 >= 0.0f;

#line 432
                                                }
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S74, 0.0f, 1.0f);

                                                if(_S79)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 437
                                                        totalW_0 = _S82;

#line 437
                                                    }
                                                    else
                                                    {

#line 437
                                                        totalW_0 = 1.0f - _S82;

#line 437
                                                    }

#line 437
                                                    float3 _S85 = bilinearTex_0(texSlot_2, totalW_0, _S83, kernelContext_2);

#line 437
                                                    totalW_0 = _S85.x;

#line 435
                                                }
                                                else
                                                {

#line 442
                                                    float sc_0 = clamp(hitFaceSdf_0, 0.0f, 1.0f);
                                                    if(rightSide_0)
                                                    {

#line 443
                                                        totalW_0 = sc_0;

#line 443
                                                    }
                                                    else
                                                    {

#line 443
                                                        totalW_0 = 1.0f - sc_0;

#line 443
                                                    }

#line 435
                                                }

#line 446
                                                if(_S73 > 0.0f)
                                                {

#line 446
                                                    float _S86 = 0.5f * _S73;

#line 446
                                                    lit_1 = smoothstepRust_0(thresh_0 - _S86, thresh_0 + _S86, totalW_0);

#line 446
                                                }
                                                else
                                                {

#line 447
                                                    if(totalW_0 >= thresh_0)
                                                    {

#line 447
                                                        lit_1 = 1.0f;

#line 447
                                                    }
                                                    else
                                                    {

#line 447
                                                        lit_1 = 0.0f;

#line 447
                                                    }

#line 446
                                                }

#line 446
                                                added_1 = added_1 + sl_0->u_1[s_2] * (_S72 + (float3(1.0f)  - _S72) * float3((lit_1 * sl_0->lit_0[s_2])) );

#line 418
                                                s_2 = s_2 + 1U;

#line 418
                                            }

#line 418
                                            added_1 = mix(diffuse_0, added_1, float3((_S16 * fsStrength_0)) );

#line 412
                                        }
                                        else
                                        {

#line 412
                                            added_1 = diffuse_0;

#line 412
                                        }

#line 407
                                    }
                                    else
                                    {

#line 407
                                        added_1 = diffuse_0;

#line 407
                                    }

#line 407
                                    diffuse_1 = added_1;

#line 392
                                }
                                else
                                {

#line 392
                                    diffuse_1 = diffuse_0;

#line 392
                                }

#line 392
                                indirect_1 = indirect_0;

#line 392
                                added_1 = specular_0;

#line 379
                            }
                            else
                            {

#line 457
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

#line 471
                                    if(_S91)
                                    {

#line 471
                                        hasInput_0 = true;

#line 471
                                    }
                                    else
                                    {

#line 471
                                        hasInput_0 = secStr_0 > 0.0f;

#line 471
                                    }

#line 471
                                    if(hasInput_0)
                                    {

#line 471
                                        _S56 = (dot(n_0, n_0)) >= 0.5f;

#line 471
                                    }
                                    else
                                    {

#line 471
                                        _S56 = false;

#line 471
                                    }

#line 471
                                    if(_S56)
                                    {
                                        uint _S92 = 3U * pixel_0;

#line 473
                                        uint _S93 = _S92 + 1U;

#line 473
                                        float3 hitTangent_0 = float3(kernelContext_2->tangents_0[_S92], kernelContext_2->tangents_0[_S93], kernelContext_2->tangents_0[_S92 + 2U]);

                                        if((dot(hitTangent_0, hitTangent_0)) > 0.25f)
                                        {

#line 475
                                            diffuse_1 = hitTangent_0;

#line 475
                                        }
                                        else
                                        {

#line 476
                                            if((abs(n_0.y)) < 0.89999997615814209f)
                                            {

#line 476
                                                ambient_0 = float3(0.0f, 1.0f, 0.0f);

#line 476
                                            }
                                            else
                                            {

#line 476
                                                ambient_0 = _S24;

#line 476
                                            }

#line 476
                                            diffuse_1 = ambient_0;

#line 475
                                        }

                                        float3 t_2 = diffuse_1 - n_0 * float3(dot(diffuse_1, n_0)) ;
                                        if((dot(t_2, t_2)) < 9.99999993922529029e-09f)
                                        {
                                            if((abs(n_0.x)) < 0.89999997615814209f)
                                            {

#line 480
                                                indirect_1 = _S24;

#line 480
                                            }
                                            else
                                            {

#line 480
                                                indirect_1 = float3(0.0f, 1.0f, 0.0f);

#line 480
                                            }

#line 480
                                            indirect_1 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;

#line 478
                                        }
                                        else
                                        {

#line 478
                                            indirect_1 = t_2;

#line 478
                                        }

#line 483
                                        float3 t_3 = normalize(indirect_1);

                                        float rad_1 = radians_0(hAngle_0);
                                        float3 tDir_0 = float3(cos(rad_1))  * t_3 + float3(sin(rad_1))  * cross(n_0, t_3);


                                        if(shiftTex_0 > 0U)
                                        {
                                            float _S94 = kernelContext_2->uvSdf_0[_S92];

#line 491
                                            float _S95 = kernelContext_2->uvSdf_0[_S93];

#line 491
                                            float3 _S96 = bilinearTex_0(shiftTex_0, _S94 - floor(_S94), _S95 - floor(_S95), kernelContext_2);

#line 491
                                            reflectionKept_1 = (_S96.x - 0.5f) * hShiftScale_0;

#line 489
                                        }
                                        else
                                        {

#line 489
                                            reflectionKept_1 = 0.0f;

#line 489
                                        }

#line 496
                                        float3 t1v_0 = tDir_0 + n_0 * float3((hShift_0 + reflectionKept_1)) ;
                                        float3 _S97 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S98 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 499
                                        s_2 = 0U;

#line 499
                                        added_1 = _S23;

                                        for(;;)
                                        {

#line 501
                                            if(s_2 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 501
                                                break;
                                            }
                                            if((slotMask_0 & (1U << s_2)) == 0U)
                                            {

#line 504
                                                s_2 = s_2 + 1U;

#line 501
                                                continue;
                                            }


                                            float3 hv_1 = sl_0->dir_0[s_2] + view_0;
                                            float len2_1 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_0->s_1[s_2])) < 9.99999997475242708e-07f)
                                            {

#line 507
                                                _S57 = true;

#line 507
                                            }
                                            else
                                            {

#line 507
                                                _S57 = len2_1 < 9.99999993922529029e-09f;

#line 507
                                            }

#line 507
                                            if(_S57)
                                            {

#line 508
                                                s_2 = s_2 + 1U;

#line 501
                                                continue;
                                            }

#line 509
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_1)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 511
                                                s_2 = s_2 + 1U;

#line 501
                                                continue;
                                            }

#line 512
                                            if(_S91)
                                            {
                                                float td1_0 = clamp(dot(_S97, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S89 > 0.0f)
                                                {

#line 517
                                                    float _S99 = 0.5f * _S89;

#line 517
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S88 - _S99, _S88 + _S99, x1_0);

#line 517
                                                }
                                                else
                                                {

#line 518
                                                    if(x1_0 <= _S88)
                                                    {

#line 518
                                                        totalW_0 = 1.0f;

#line 518
                                                    }
                                                    else
                                                    {

#line 518
                                                        totalW_0 = 0.0f;

#line 518
                                                    }

#line 517
                                                }

#line 517
                                                specular_2 = added_1 + _S87 * float3((hStr_0 * totalW_0 * sl_0->lit_0[s_2])) ;

#line 512
                                            }
                                            else
                                            {

#line 512
                                                specular_2 = added_1;

#line 512
                                            }

#line 512
                                            float3 hairSp_0;

#line 521
                                            if(secStr_0 > 0.0f)
                                            {
                                                float td2_0 = clamp(dot(_S98, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S89 > 0.0f)
                                                {

#line 526
                                                    float _S100 = 0.5f * _S89;

#line 526
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S88 - _S100, _S88 + _S100, x2_0);

#line 526
                                                }
                                                else
                                                {

#line 527
                                                    if(x2_0 <= _S88)
                                                    {

#line 527
                                                        totalW_0 = 1.0f;

#line 527
                                                    }
                                                    else
                                                    {

#line 527
                                                        totalW_0 = 0.0f;

#line 527
                                                    }

#line 526
                                                }

#line 526
                                                hairSp_0 = specular_2 + _S90 * float3((secStr_0 * totalW_0 * sl_0->lit_0[s_2])) ;

#line 521
                                            }
                                            else
                                            {

#line 521
                                                hairSp_0 = specular_2;

#line 521
                                            }

#line 521
                                            added_1 = hairSp_0;

#line 501
                                            s_2 = s_2 + 1U;

#line 501
                                        }

#line 471
                                    }
                                    else
                                    {

#line 471
                                        added_1 = _S23;

#line 471
                                    }

#line 532
                                    float3 _S101 = mix(specular_0, added_1, float3(_S17) );

#line 532
                                    diffuse_1 = diffuse_0;

#line 532
                                    indirect_1 = indirect_0;

#line 532
                                    added_1 = _S101;

#line 457
                                }
                                else
                                {

#line 534
                                    if(kind_0 == 7U)
                                    {
                                        uint hStyle_0 = kernelContext_2->stylizeLayers_0[lo2_0 + 1U];
                                        uint hProj_0 = kernelContext_2->stylizeLayers_0[lo2_0 + 2U];
                                        float3 inkCol_0 = float3((as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_2->stylizeLayers_0[lo2_0 + 5U]))));

#line 543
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

#line 551
                                            hasInput_0 = true;

#line 551
                                        }
                                        else
                                        {

#line 551
                                            hasInput_0 = paperBoost_0 > 0.0f;

#line 551
                                        }

#line 551
                                        if(hasInput_0)
                                        {
                                            float tone_0 = clamp(sqrt(max(styLum_0(diffuse_0 + indirect_0), 0.0f)), 0.0f, 1.0f);

#line 553
                                            float2 coord_0;

                                            if(hProj_0 == 1U)
                                            {

#line 555
                                                uint _S102 = 3U * pixel_0;

#line 555
                                                coord_0 = float2(kernelContext_2->uvSdf_0[_S102], kernelContext_2->uvSdf_0[_S102 + 1U]) * float2(hDensity_0) ;

#line 555
                                            }
                                            else
                                            {

#line 555
                                                coord_0 = float2(float(tid_0.x), float(tid_0.y)) * float2((hDensity_0 * 0.0099999997764825821f)) ;

#line 555
                                            }

                                            float rad_2 = radians_0(hAngle_1);
                                            float cs_0 = cos(rad_2);
                                            float sn_0 = sin(rad_2);
                                            float _S103 = coord_0.x;

#line 560
                                            float _S104 = coord_0.y;

#line 560
                                            float _S105 = cs_0 * _S103 - sn_0 * _S104;

#line 560
                                            float _S106 = sn_0 * _S103 + cs_0 * _S104;

#line 560
                                            float2 rp_0 = float2(_S105, _S106);

                                            if(hStyle_0 == 1U)
                                            {

#line 568
                                                float dotR_0 = clamp((t0_0 - tone_0) / max(t0_0 - t2_0, 0.05000000074505806f), 0.0f, 1.0f) * (0.55000001192092896f * (0.5f + hThick_0));

#line 568
                                                reflectionKept_1 = smoothstepRust_0(dotR_0 + 0.059999998658895493f, dotR_0 - 0.059999998658895493f, length(fract(rp_0) - float2(0.5f) ));

#line 562
                                            }
                                            else
                                            {

#line 576
                                                float w1_0 = hThick_0 * smoothstepRust_0(t0_0, max(t0_0 * 0.44999998807907104f, 0.0099999997764825821f), tone_0);
                                                float ink_0 = smoothstepRust_0(w1_0 + 0.079999998211860657f, max(w1_0 - 0.079999998211860657f, 0.0f), abs(fract(_S106) - 0.5f) * 2.0f);
                                                if(hStyle_0 == 0U)
                                                {

                                                    float w2_0 = hThick_0 * smoothstepRust_0(t1_0, max(t1_0 * 0.44999998807907104f, 0.0099999997764825821f), tone_0);



                                                    float w3_0 = hThick_0 * 0.89999997615814209f * smoothstepRust_0(t2_0, 0.0f, tone_0);

#line 585
                                                    reflectionKept_1 = max(ink_0, max(smoothstepRust_0(w2_0 + 0.079999998211860657f, max(w2_0 - 0.079999998211860657f, 0.0f), abs(fract(_S105) - 0.5f) * 2.0f), smoothstepRust_0(w3_0 + 0.079999998211860657f, max(w3_0 - 0.079999998211860657f, 0.0f), abs(fract((_S105 + _S106) * 0.70710676908493042f) - 0.5f) * 2.0f)));

#line 578
                                                }
                                                else
                                                {

#line 578
                                                    reflectionKept_1 = ink_0;

#line 578
                                                }

#line 562
                                            }

#line 590
                                            if(paperBoost_0 > 0.0f)
                                            {

#line 590
                                                diffuse_1 = mix(diffuse_0, max(diffuse_0, float3(0.94999998807907104f) ), float3((paperBoost_0 * smoothstepRust_0(t0_0, min(t0_0 + 0.20000000298023224f, 1.0f), tone_0))) );

#line 590
                                            }
                                            else
                                            {

#line 590
                                                diffuse_1 = diffuse_0;

#line 590
                                            }

#line 595
                                            float m_0 = clamp(reflectionKept_1 * hStr_1, 0.0f, 1.0f);

                                            float3 indirect_3 = indirect_0 * float3((1.0f - m_0)) ;

#line 597
                                            diffuse_1 = mix(diffuse_1, inkCol_0, float3(m_0) );

#line 597
                                            indirect_1 = indirect_3;

#line 551
                                        }
                                        else
                                        {

#line 551
                                            diffuse_1 = diffuse_0;

#line 551
                                            indirect_1 = indirect_0;

#line 551
                                        }

#line 534
                                    }
                                    else
                                    {

#line 534
                                        diffuse_1 = diffuse_0;

#line 534
                                        indirect_1 = indirect_0;

#line 534
                                    }

#line 534
                                    added_1 = specular_0;

#line 457
                                }

#line 379
                            }

#line 293
                        }

#line 293
                        reflectionKept_1 = reflectionKept_0;

#line 278
                    }

#line 193
                    float3 _S107 = added_1;

#line 193
                    added_1 = added_0;

#line 193
                    specular_2 = _S107;

#line 244
                }

#line 229
            }

#line 229
            specular_0 = specular_2;

#line 214
        }

#line 210
        uint _S108 = li_0 + 1U;

#line 210
        diffuse_0 = diffuse_1;

#line 210
        li_0 = _S108;

#line 210
        indirect_0 = indirect_1;

#line 210
        added_0 = added_1;

#line 210
        reflectionKept_0 = reflectionKept_1;

#line 210
    }

#line 602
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
    uint _S109 = tid_1.x;

#line 30
    bool _S110;

#line 30
    if(_S109 >= w_3)
    {

#line 30
        _S110 = true;

#line 30
    }
    else
    {

#line 30
        _S110 = (tid_1.y) >= h_4;

#line 30
    }

#line 30
    if(_S110)
    {

#line 31
        return;
    }

#line 32
    uint pixel_1 = tid_1.y * w_3 + _S109;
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
        _S110 = true;

#line 46
    }
    else
    {

#line 46
        _S110 = matId_1 > ((&kernelContext_3)->stylizeParams_0)[21U];

#line 46
    }

#line 46
    if(_S110)
    {
        float3 sum_0 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S111 = 3U * pixel_1;

#line 49
        *((&kernelContext_3)->outColor_0+_S111) = sum_0.x;
        *((&kernelContext_3)->outColor_0+(_S111 + 1U)) = sum_0.y;
        *((&kernelContext_3)->outColor_0+(_S111 + 2U)) = sum_0.z;
        return;
    }



    uint layerFlags_1 = (&kernelContext_3)->stylizeHeaders_0[(matId_1 - 1U) * 28U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 sum_1 = directDiffuse_1 + indirectDiffuse_1 + physSpecular_1 + transmission_1 + emission_1;
        uint _S112 = 3U * pixel_1;

#line 61
        *((&kernelContext_3)->outColor_0+_S112) = sum_1.x;
        *((&kernelContext_3)->outColor_0+(_S112 + 1U)) = sum_1.y;
        *((&kernelContext_3)->outColor_0+(_S112 + 2U)) = sum_1.z;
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
        float3 _S113 = float3(0.0f) ;

#line 73
        (&sl_1)->u_1[s_4] = _S113;
        (&sl_1)->resp_0[s_4] = 0.0f;
        (&sl_1)->s_1[s_4] = _S113;
        (&sl_1)->dir_0[s_4] = _S113;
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
            uint _S114 = s_4;

#line 87
            float _S115;
            if(lu_0 > 0.0f)
            {

#line 88
                _S115 = (&kernelContext_3)->lighting_0[so_0 + 4U] / lu_0;

#line 88
            }
            else
            {

#line 88
                _S115 = 0.0f;

#line 88
            }

#line 88
            (&sl_1)->resp_0[_S114] = _S115;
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
    uint2 _S116 = tid_1.xy;

#line 102
    thread StySlots_0 _S117 = sl_1;

#line 102
    float3 _S118 = evalStylizePixel_0(_S116, w_3, h_4, pixel_1, matId_1, layerFlags_1, slotMask_1, directDiffuse_1, indirectDiffuse_1, physSpecular_1, transmission_1, emission_1, &_S117, &kernelContext_3);

    uint _S119 = 3U * pixel_1;

#line 104
    *((&kernelContext_3)->outColor_0+_S119) = _S118.x;
    *((&kernelContext_3)->outColor_0+(_S119 + 1U)) = _S118.y;
    *((&kernelContext_3)->outColor_0+(_S119 + 2U)) = _S118.z;
    return;
}

