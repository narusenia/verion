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


#line 109
struct StySlots_0
{
    array<float3, int(4)> u_0;
    array<float, int(4)> resp_0;
    array<float3, int(4)> s_0;
    array<float3, int(4)> dir_0;
    array<float, int(4)> lit_0;
};


#line 25 "shaders/aerion/upsample_stylize.slang"
struct KernelContext_0
{
    uint device* upParams_0;
    texture2d<float, access::sample> lowDirect_0;
    texture2d<float, access::sample> lowIndirect_0;
    texture2d<float, access::sample> lowSpec_0;
    texture2d<float, access::sample> lowEmissive_0;
    texture2d<uint, access::sample> hiIds_0;
    float device* outColor_0;
    texture2d<float, access::sample> hiGuide_0;
    texture2d<uint, access::sample> lowIds_0;
    texture2d<float, access::sample> lowGuide_0;
    uint device* materialIds_0;
    uint device* stylizeParams_0;
    uint device* stylizeHeaders_0;
    float device* lowLighting_0;
    texture2d<float, access::sample> rcStylizeGuide_0;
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


#line 39
void loadLowSlots_0(uint lo_0, float visAlpha_0, uint slotMask_0, StySlots_0 thread* sl_0, KernelContext_0 thread* kernelContext_0)
{

#line 39
    uint s_1 = 0U;

    for(;;)
    {

#line 41
        if(s_1 < 4U)
        {
        }
        else
        {

#line 41
            break;
        }
        float3 _S1 = float3(0.0f) ;

#line 43
        sl_0->u_0[s_1] = _S1;
        sl_0->resp_0[s_1] = 0.0f;
        sl_0->s_0[s_1] = _S1;
        sl_0->dir_0[s_1] = _S1;
        sl_0->lit_0[s_1] = 0.0f;

#line 41
        s_1 = s_1 + 1U;

#line 41
    }

#line 49
    float visTot_0 = kernelContext_0->lowLighting_0[lo_0 + 16U];
    float rawVisLit_0 = kernelContext_0->lowLighting_0[lo_0 + 15U];

#line 50
    float rawRatio_0;
    if(visTot_0 > 9.99999997475242708e-07f)
    {

#line 51
        rawRatio_0 = clamp(rawVisLit_0 / visTot_0, 0.0f, 1.0f);

#line 51
    }
    else
    {

#line 51
        rawRatio_0 = 1.0f;

#line 51
    }
    bool rescale_0 = rawRatio_0 > 9.9999997473787516e-05f;
    if(rescale_0)
    {

#line 53
        rawRatio_0 = clamp(visAlpha_0 / rawRatio_0, 0.0f, 4.0f);

#line 53
    }
    else
    {

#line 53
        rawRatio_0 = 1.0f;

#line 53
    }

#line 53
    s_1 = 0U;

    for(;;)
    {

#line 55
        if(s_1 < 4U)
        {
        }
        else
        {

#line 55
            break;
        }
        if((slotMask_0 & (1U << s_1)) == 0U)
        {

#line 58
            s_1 = s_1 + 1U;

#line 55
            continue;
        }


        uint so_0 = lo_0 + 17U + 12U * s_1;
        sl_0->u_0[s_1] = float3(kernelContext_0->lowLighting_0[so_0], kernelContext_0->lowLighting_0[so_0 + 1U], kernelContext_0->lowLighting_0[so_0 + 2U]);
        float lu_0 = kernelContext_0->lowLighting_0[so_0 + 3U];
        float s4_0 = kernelContext_0->lowLighting_0[so_0 + 4U];

#line 62
        float s4_1;
        if(rescale_0)
        {

#line 63
            s4_1 = clamp(s4_0 * rawRatio_0, 0.0f, lu_0);

#line 63
        }
        else
        {

#line 63
            s4_1 = s4_0;

#line 63
        }

#line 63
        uint _S2 = s_1;

#line 63
        float _S3;

        if(lu_0 > 0.0f)
        {

#line 65
            _S3 = s4_1 / lu_0;

#line 65
        }
        else
        {

#line 65
            _S3 = 0.0f;

#line 65
        }

#line 65
        sl_0->resp_0[_S2] = _S3;
        float3 sp_0 = float3(kernelContext_0->lowLighting_0[so_0 + 5U], kernelContext_0->lowLighting_0[so_0 + 6U], kernelContext_0->lowLighting_0[so_0 + 7U]);
        sl_0->s_0[s_1] = sp_0;
        float wd_0 = lu_0 + styLum_0(sp_0);
        if(wd_0 > 0.0f)
        {
            float invWd_0 = 1.0f / wd_0;
            sl_0->dir_0[s_1] = float3(kernelContext_0->lowLighting_0[so_0 + 8U], kernelContext_0->lowLighting_0[so_0 + 9U], kernelContext_0->lowLighting_0[so_0 + 10U]) * float3(invWd_0) ;
            float s11_0 = kernelContext_0->lowLighting_0[so_0 + 11U];

#line 73
            float s11_1;
            if(rescale_0)
            {

#line 74
                s11_1 = s11_0 * rawRatio_0;

#line 74
            }
            else
            {

#line 74
                s11_1 = s11_0;

#line 74
            }

            sl_0->lit_0[s_1] = s11_1 * invWd_0;

#line 69
        }

#line 55
        s_1 = s_1 + 1U;

#line 55
    }

#line 79
    return;
}


#line 37 "shaders/include/stylize_core.slang"
float smoothstepRust_0(float e0_0, float e1_0, float x_1)
{
    float t_0 = clamp((x_1 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 68
float3 rampColor_0(float feather_0, float lightWrap_0, uint count_0, uint dataOff_0, float response_0, KernelContext_0 thread* kernelContext_1)
{
    float _S4 = clamp((response_0 + lightWrap_0) / (1.0f + lightWrap_0), 0.0f, 1.0f);
    uint palOff_0 = dataOff_0 + count_0;

#line 71
    float3 col_0 = float3(kernelContext_1->stylizeData_0[palOff_0], kernelContext_1->stylizeData_0[palOff_0 + 1U], kernelContext_1->stylizeData_0[palOff_0 + 2U]);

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
        float t_1 = kernelContext_1->stylizeData_0[dataOff_0 + i_0];
        uint _S5 = i_0 + 1U;

#line 76
        uint po_0 = palOff_0 + _S5 * 3U;
        float3 nextCol_0 = float3(kernelContext_1->stylizeData_0[po_0], kernelContext_1->stylizeData_0[po_0 + 1U], kernelContext_1->stylizeData_0[po_0 + 2U]);

#line 77
        float w_0;
        if(feather_0 > 0.0f)
        {

#line 78
            float _S6 = 0.5f * feather_0;

#line 78
            w_0 = smoothstepRust_0(t_1 - _S6, t_1 + _S6, _S4);

#line 78
        }
        else
        {

#line 78
            if(_S4 >= t_1)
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
        float3 _S7 = col_0 + (nextCol_0 - col_0) * float3(w_0) ;

#line 73
        col_0 = _S7;

#line 73
        i_0 = _S5;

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
    float _S8 = c_1.x;

#line 45
    float _S9 = c_1.y;

#line 45
    float _S10 = c_1.z;

#line 45
    float _S11 = max(_S8, max(_S9, _S10));
    if(_S11 <= 0.0f)
    {

#line 47
        return c_1;
    }
    float chroma_0 = _S11 - min(_S8, min(_S9, _S10));
    float s_2 = chroma_0 / _S11;

#line 50
    float h_0;

    if(chroma_0 > 0.0f)
    {
        if(_S11 == _S8)
        {

#line 54
            h_0 = fmod6_0((_S9 - _S10) / chroma_0);

#line 54
        }
        else
        {

#line 56
            if(_S11 == _S9)
            {

#line 56
                h_0 = (_S10 - _S8) / chroma_0 + 2.0f;

#line 56
            }
            else
            {

#line 56
                h_0 = (_S8 - _S9) / chroma_0 + 4.0f;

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
    return float3((_S11 * value_0))  * (float3(1.0f)  - float3(min(s_2 * saturation_0, 1.0f))  * clamp(min(k_0, float3(4.0f)  - k_0), float3(0.0f) , float3(1.0f) ));
}


#line 84
float3 bilinearTex_0(uint texSlot_0, float u_1, float v_0, KernelContext_0 thread* kernelContext_2)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_2->stylizeTexInfo_0[ti_0];
    uint w_1 = kernelContext_2->stylizeTexInfo_0[ti_0 + 1U];
    uint h_2 = kernelContext_2->stylizeTexInfo_0[ti_0 + 2U];
    uint _S12 = w_1 - 1U;

#line 90
    float x_3 = clamp(u_1 * float(w_1) - 0.5f, 0.0f, float(_S12));
    uint _S13 = h_2 - 1U;

#line 91
    float y_0 = clamp(v_0 * float(h_2) - 0.5f, 0.0f, float(_S13));
    uint x0_0 = uint(x_3);
    uint y0_0 = uint(y_0);
    uint _S14 = min(x0_0 + 1U, _S12);



    uint _S15 = off_0 + y0_0 * w_1;

#line 98
    uint o00_0 = 3U * (_S15 + x0_0);
    uint o10_0 = 3U * (_S15 + _S14);
    uint _S16 = off_0 + min(y0_0 + 1U, _S13) * w_1;

#line 100
    uint o01_0 = 3U * (_S16 + x0_0);
    uint o11_0 = 3U * (_S16 + _S14);

#line 106
    float3 _S17 = float3((x_3 - float(x0_0))) ;

#line 106
    return mix(mix(float3(kernelContext_2->stylizeTexels_0[o00_0], kernelContext_2->stylizeTexels_0[o00_0 + 1U], kernelContext_2->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_2->stylizeTexels_0[o10_0], kernelContext_2->stylizeTexels_0[o10_0 + 1U], kernelContext_2->stylizeTexels_0[o10_0 + 2U]), _S17), mix(float3(kernelContext_2->stylizeTexels_0[o01_0], kernelContext_2->stylizeTexels_0[o01_0 + 1U], kernelContext_2->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_2->stylizeTexels_0[o11_0], kernelContext_2->stylizeTexels_0[o11_0 + 1U], kernelContext_2->stylizeTexels_0[o11_0 + 2U]), _S17), float3((y_0 - float(y0_0))) );
}


#line 118
float3 evalStylizePixel_0(uint2 tid_0, uint w_2, uint h_3, uint pixel_0, uint matId_0, uint layerFlags_0, uint slotMask_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 physSpecular_0, float3 transmission_0, float3 emission_0, const StySlots_0 thread* sl_1, float4 rcDomDirBent_0, KernelContext_0 thread* kernelContext_3)
{

#line 134
    uint _S18 = matId_0 - 1U;

#line 134
    uint ho_0 = _S18 * 20U;
    float _S19 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0])));
    float _S20 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 2U])));
    float _S21 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 5U])));
    uint _S22 = kernelContext_3->stylizeHeaders_0[ho_0 + 6U];
    uint _S23 = kernelContext_3->stylizeHeaders_0[ho_0 + 7U];

    bool _S24 = (layerFlags_0 & 8U) != 0U;

#line 143
    float3 n_0;
    if(_S24)
    {

#line 144
        uint _S25 = 3U * pixel_0;

#line 144
        n_0 = float3(kernelContext_3->normals_0[_S25], kernelContext_3->normals_0[_S25 + 1U], kernelContext_3->normals_0[_S25 + 2U]);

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
        uint _S26 = 4U * pixel_0;

#line 147
        albedo_0 = float3(kernelContext_3->albedoDepth_0[_S26], kernelContext_3->albedoDepth_0[_S26 + 1U], kernelContext_3->albedoDepth_0[_S26 + 2U]);

#line 147
    }
    else
    {

#line 147
        albedo_0 = float3(0.0f) ;

#line 147
    }


    float3 _S27 = float3(0.0f) ;
    float3 _S28 = float3(1.0f, 0.0f, 0.0f);
    float2 _S29 = float2(0.0f) ;

#line 152
    float3 view_0;

#line 152
    float3 camRight_0;

#line 152
    float2 normalView_0;
    if((layerFlags_0 & 2U) != 0U)
    {
        float tFov_0 = (as_type<float>((kernelContext_3->stylizeParams_0[4U])));
        float _S30 = float(w_2);

#line 156
        float _S31 = float(h_3);
        float3 dv_0 = float3((2.0f * (float(tid_0.x) + 0.5f) / _S30 - 1.0f + (as_type<float>((kernelContext_3->stylizeParams_0[5U])))) * (_S30 / _S31) * tFov_0, (1.0f - 2.0f * (float(tid_0.y) + 0.5f) / _S31 + (as_type<float>((kernelContext_3->stylizeParams_0[6U])))) * tFov_0, -1.0f);

#line 163
        float _S32 = (as_type<float>((kernelContext_3->stylizeParams_0[7U])));

#line 163
        float _S33 = (as_type<float>((kernelContext_3->stylizeParams_0[8U])));
        float _S34 = (as_type<float>((kernelContext_3->stylizeParams_0[10U])));

#line 164
        float _S35 = (as_type<float>((kernelContext_3->stylizeParams_0[11U])));
        float _S36 = (as_type<float>((kernelContext_3->stylizeParams_0[13U])));

#line 165
        float _S37 = (as_type<float>((kernelContext_3->stylizeParams_0[14U])));

        float3 camRight_1 = float3(_S32, _S34, _S36);

        float2 _S38 = float2(dot(n_0, camRight_1), dot(n_0, float3(_S33, _S35, _S37)));

#line 169
        view_0 = - float3(dot(float3(_S32, _S33, (as_type<float>((kernelContext_3->stylizeParams_0[9U])))), dv_0), dot(float3(_S34, _S35, (as_type<float>((kernelContext_3->stylizeParams_0[12U])))), dv_0), dot(float3(_S36, _S37, (as_type<float>((kernelContext_3->stylizeParams_0[15U])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;

#line 169
        normalView_0 = _S38;

#line 169
        camRight_0 = camRight_1;

#line 153
    }
    else
    {

#line 153
        view_0 = _S27;

#line 153
        normalView_0 = _S29;

#line 153
        camRight_0 = _S28;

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
        uint _S39 = kernelContext_3->stylizeParams_0[21U];

#line 175
        li_0 = 0U;

#line 175
        ambient_0 = _S27;

#line 175
        indirect_0 = _S27;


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
            uint ab_0 = (li_0 * _S39 + _S18) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>((kernelContext_3->ambientSums_0[ab_0]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 1U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = indirect_0 + float3((as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 3U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 4U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 5U]))));

#line 178
            li_0 = li_0 + 1U;

#line 178
            ambient_0 = sumInd_0;

#line 178
            indirect_0 = sumAlb_0;

#line 178
        }

#line 185
        float _S40 = indirect_0.x;

#line 185
        if(_S40 > 9.99999997475242708e-07f)
        {

#line 185
            reflectionKept_0 = ambient_0.x / _S40;

#line 185
        }
        else
        {

#line 185
            reflectionKept_0 = 0.0f;

#line 185
        }
        float _S41 = indirect_0.y;

#line 186
        if(_S41 > 9.99999997475242708e-07f)
        {

#line 186
            reflectionKept_1 = ambient_0.y / _S41;

#line 186
        }
        else
        {

#line 186
            reflectionKept_1 = 0.0f;

#line 186
        }
        float _S42 = indirect_0.z;

#line 187
        if(_S42 > 9.99999997475242708e-07f)
        {

#line 187
            depthBand_0 = ambient_0.z / _S42;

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
        ambient_0 = _S27;

#line 173
    }

#line 192
    float3 indirect_1 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );
    float3 _S43 = rcDomDirBent_0.xyz;

#line 193
    bool _S44 = (dot(_S43, _S43)) > 0.0099999997764825821f;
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
        reflections_0 = _S27;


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
            if((slotMask_1 & (1U << li_0)) == 0U)
            {

#line 208
                li_0 = li_0 + 1U;

#line 205
                continue;
            }

#line 205
            reflections_0 = reflections_0 + sl_1->s_0[li_0] * float3((max(dot(n_0, sl_1->dir_0[li_0]), 0.0f) * sl_1->lit_0[li_0])) ;

#line 205
            li_0 = li_0 + 1U;

#line 205
        }

#line 211
        float3 specular_1 = clamp(reflections_0, _S27, max(physSpecular_0, _S27));

#line 211
        reflections_0 = physSpecular_0 - specular_1;

#line 211
        specular_0 = specular_1;

#line 202
    }
    else
    {

#line 202
        reflections_0 = _S27;

#line 202
        specular_0 = physSpecular_0;

#line 202
    }

#line 214
    float _S45 = 1.0f - hRefl_0;

#line 214
    float3 diffuse_0 = directDiffuse_0;

#line 214
    li_0 = 0U;

#line 214
    float3 added_0 = _S27;

#line 214
    reflectionKept_0 = _S45;


    for(;;)
    {

#line 217
        if(li_0 < _S23)
        {
        }
        else
        {

#line 217
            break;
        }
        uint lo2_0 = (_S22 + li_0) * 16U;
        uint kind_0 = kernelContext_3->stylizeLayers_0[lo2_0];

#line 220
        float3 indirect_2;

#line 220
        float3 added_1;

#line 220
        float3 diffuse_1;

#line 220
        uint s_3;

#line 220
        bool hasInput_0;
        if(kind_0 == 0U)
        {
            float _S46 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U])));
            float _S47 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U])));
            uint _S48 = kernelContext_3->stylizeLayers_0[lo2_0 + 3U];
            uint _S49 = kernelContext_3->stylizeLayers_0[lo2_0 + 4U];

#line 226
            s_3 = 0U;

#line 226
            indirect_2 = _S27;

            for(;;)
            {

#line 228
                if(s_3 < 4U)
                {
                }
                else
                {

#line 228
                    break;
                }
                if((slotMask_1 & (1U << s_3)) == 0U)
                {

#line 231
                    s_3 = s_3 + 1U;

#line 228
                    continue;
                }

#line 228
                float3 _S50 = sl_1->u_0[s_3];

#line 228
                float3 _S51 = rampColor_0(_S46, _S47, _S48, _S49, sl_1->resp_0[s_3], kernelContext_3);

#line 228
                indirect_2 = indirect_2 + _S50 * _S51;

#line 228
                s_3 = s_3 + 1U;

#line 228
            }

#line 234
            float3 _S52 = mix(diffuse_0, indirect_2, float3(_S19) );
            if(_S44)
            {

#line 235
                hasInput_0 = _S24;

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
                added_1 = indirect_0 * float3(mix(1.0f, mix(0.8399999737739563f, 1.1799999475479126f, smoothstepRust_0(-0.25f, 0.75f, dot(n_0, normalize(_S43)))), _S19 * (1.0f - hGi_0 * 0.5f))) ;

#line 235
            }
            else
            {

#line 235
                added_1 = indirect_0;

#line 235
            }

#line 235
            diffuse_1 = _S52;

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
                s_3 = 0U;

#line 243
                indirect_2 = _S27;


                for(;;)
                {

#line 246
                    if(s_3 < 4U)
                    {
                    }
                    else
                    {

#line 246
                        break;
                    }
                    if((slotMask_1 & (1U << s_3)) != 0U)
                    {

#line 248
                        indirect_2 = indirect_2 + sl_1->u_0[s_3];

#line 248
                    }

#line 246
                    s_3 = s_3 + 1U;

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
                float3 _S53 = float3((clamp(max(reflectionKept_1, (1.0f - rcBentAo_0) * 0.34999999403953552f), 0.0f, 1.0f) * _S21)) ;
                float3 _S54 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])))), _S53);

#line 258
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])))), _S53);

#line 258
                indirect_2 = _S54;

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
                bool _S55;

#line 260
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                    float _S56 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U])));
                    float depthWidth_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U])));
                    float depthThresh_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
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
                                float _S57 = 0.5f * rimFeather_0;

#line 277
                                reflectionKept_1 = smoothstepRust_0(edge_0 - _S57, edge_0 + _S57, x_4);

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
                            float myDepth_0 = kernelContext_3->albedoDepth_0[4U * pixel_0 + 3U];
                            float2 dir2_0 = float2(normalView_0.x, - normalView_0.y);
                            float len2_0 = dot(dir2_0, dir2_0);
                            if(myDepth_0 > 0.0f)
                            {

#line 286
                                _S55 = len2_0 > 9.99999997475242708e-07f;

#line 286
                            }
                            else
                            {

#line 286
                                _S55 = false;

#line 286
                            }

#line 286
                            if(_S55)
                            {
                                float2 stepPx_0 = dir2_0 * float2((rsqrt(len2_0) * depthWidth_0)) ;



                                float nDepth_0 = kernelContext_3->albedoDepth_0[4U * (uint(clamp(int(round(float(tid_0.y) + stepPx_0.y)), int(0), int(h_3) - int(1))) * w_2 + uint(clamp(int(round(float(tid_0.x) + stepPx_0.x)), int(0), int(w_2) - int(1)))) + 3U];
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
                        float _S58 = max(reflectionKept_1, depthBand_0);

#line 306
                        s_3 = 0U;

#line 306
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 308
                            if(s_3 < 4U)
                            {
                            }
                            else
                            {

#line 308
                                break;
                            }
                            if((slotMask_1 & (1U << s_3)) != 0U)
                            {

#line 310
                                totalW_0 = totalW_0 + (styLum_0(sl_1->u_0[s_3]) + styLum_0(sl_1->s_0[s_3]));

#line 310
                            }

#line 308
                            s_3 = s_3 + 1U;

#line 308
                        }

#line 313
                        if(totalW_0 > 0.0f)
                        {

#line 313
                            _S55 = _S58 > 0.0f;

#line 313
                        }
                        else
                        {

#line 313
                            _S55 = false;

#line 313
                        }

#line 313
                        if(_S55)
                        {

#line 313
                            uint s_4 = 0U;

#line 313
                            float lit_1 = 0.0f;


                            for(;;)
                            {

#line 316
                                if(s_4 < 4U)
                                {
                                }
                                else
                                {

#line 316
                                    break;
                                }
                                if((slotMask_1 & (1U << s_4)) == 0U)
                                {

#line 319
                                    s_4 = s_4 + 1U;

#line 316
                                    continue;
                                }

#line 316
                                lit_1 = lit_1 + (styLum_0(sl_1->u_0[s_4]) + styLum_0(sl_1->s_0[s_4])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_1->dir_0[s_4]), 0.0f, 1.0f) - 1.0f) * _S56) * sl_1->lit_0[s_4];

#line 316
                                s_4 = s_4 + 1U;

#line 316
                            }

#line 316
                            indirect_2 = added_0 + rimCol_0 * float3((rimStrength_0 * _S58 * lit_1)) ;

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
                    float3 _S59 = indirect_2;

#line 215
                    diffuse_1 = diffuse_0;

#line 215
                    indirect_2 = indirect_0;

#line 215
                    added_1 = _S59;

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
                        uint texSlot_1 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])));

#line 335
                            float3 _S60 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_3);

#line 335
                            float3 _S61 = float3(1.0f) ;



                            float _S62 = 1.0f - mcStrength_0;

#line 339
                            float3 _S63 = float3(_S62) ;

#line 339
                            float3 indirect_3 = indirect_0 * _S63;
                            float3 specular_3 = specular_0 * _S63;
                            float reflectionKept_2 = reflectionKept_0 * _S62;

#line 341
                            diffuse_1 = mix(diffuse_0, _S60 * (_S61 + (albedo_0 - _S61) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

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
                        bool _S64;

#line 329
                        bool rightSide_0;

#line 344
                        if(kind_0 == 4U)
                        {
                            uint _S65 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                            uint _S66 = kernelContext_3->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])));
                            float _S67 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U])));
                            float _S68 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S69 = kernelContext_3->stylizeLayers_0[lo2_0 + 10U];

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
                                    indirect_2 = _S28;

#line 357
                                }
                                float3 tx_0 = indirect_2 - n_0 * float3(dot(indirect_2, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 361
                                        added_1 = _S28;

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
                                float3 _S70 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S71 = sin(rad_0);
                                float _S72 = cos(rad_0);

#line 368
                                s_3 = 0U;

#line 368
                                diffuse_1 = _S27;

                                for(;;)
                                {

#line 370
                                    if(s_3 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 370
                                        break;
                                    }
                                    if((slotMask_1 & (1U << s_3)) == 0U)
                                    {

#line 373
                                        s_3 = s_3 + 1U;

#line 370
                                        continue;
                                    }


                                    float3 hv_0 = sl_1->dir_0[s_3] + view_0;
                                    float len2_1 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_1->s_0[s_3])) < 9.99999997475242708e-07f)
                                    {

#line 376
                                        _S55 = true;

#line 376
                                    }
                                    else
                                    {

#line 376
                                        _S55 = len2_1 < 9.99999993922529029e-09f;

#line 376
                                    }

#line 376
                                    if(_S55)
                                    {

#line 377
                                        s_3 = s_3 + 1U;

#line 370
                                        continue;
                                    }

#line 378
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_1)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 381
                                        s_3 = s_3 + 1U;

#line 370
                                        continue;
                                    }

#line 382
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S70);
                                    if(_S65 == 2U)
                                    {
                                        if(_S66 == 0U)
                                        {

#line 387
                                            s_3 = s_3 + 1U;

#line 370
                                            continue;
                                        }

#line 390
                                        float _S73 = max(sqrt(2.0f * _S67), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S72 * ox_0 + _S71 * oy_0) / _S73;
                                        float v_1 = 0.5f - 0.5f * (- _S71 * ox_0 + _S72 * oy_0) / _S73;
                                        if(u_2 < 0.0f)
                                        {

#line 393
                                            _S64 = true;

#line 393
                                        }
                                        else
                                        {

#line 393
                                            _S64 = u_2 > 1.0f;

#line 393
                                        }

#line 393
                                        if(_S64)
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
                                        bool _S74;

#line 393
                                        if(rightSide_0)
                                        {

#line 393
                                            _S74 = true;

#line 393
                                        }
                                        else
                                        {

#line 393
                                            _S74 = v_1 > 1.0f;

#line 393
                                        }

#line 393
                                        if(_S74)
                                        {

#line 394
                                            s_3 = s_3 + 1U;

#line 370
                                            continue;
                                        }

#line 370
                                        float3 _S75 = bilinearTex_0(_S66, u_2, v_1, kernelContext_3);

#line 370
                                        diffuse_1 = diffuse_1 + _S75 * float3(sl_1->lit_0[s_3]) ;

#line 396
                                        s_3 = s_3 + 1U;

#line 370
                                        continue;
                                    }

#line 399
                                    if(_S65 == 0U)
                                    {

#line 399
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 399
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S66)));
                                        float a_0 = _S72 * ox_0 + _S71 * oy_0;
                                        float b_0 = - _S71 * ox_0 + _S72 * oy_0;

#line 407
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 399
                                    }

#line 411
                                    if(_S69 != 0U)
                                    {
                                        if(_S67 > 0.0f)
                                        {

#line 413
                                            depthBand_0 = clamp(1.0f - reflectionKept_1 / _S67, 0.0f, 1.0f);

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
                                        float3 _S76 = rampColor_0((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_3->stylizeLayers_0[lo2_0 + 13U], kernelContext_3->stylizeLayers_0[lo2_0 + 14U], depthBand_0, kernelContext_3);

#line 413
                                        specular_2 = _S76;

#line 411
                                    }
                                    else
                                    {


                                        if(_S68 > 0.0f)
                                        {
                                            float _S77 = 0.5f * _S68;

#line 418
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S67 - _S77, _S67 + _S77, reflectionKept_1))) ;

#line 416
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S67)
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
                                    diffuse_1 = diffuse_1 + specular_2 * float3(sl_1->lit_0[s_3]) ;

#line 370
                                    s_3 = s_3 + 1U;

#line 370
                                }

#line 370
                                indirect_2 = spCol_0 * float3(spStrength_0)  * diffuse_1;

#line 355
                            }
                            else
                            {

#line 355
                                indirect_2 = _S27;

#line 355
                            }

#line 428
                            float3 _S78 = mix(specular_0, indirect_2, float3(_S20) );

#line 428
                            diffuse_1 = diffuse_0;

#line 428
                            indirect_2 = _S78;

#line 344
                        }
                        else
                        {

#line 430
                            if(kind_0 == 5U)
                            {
                                uint texSlot_2 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                                float3 fwdLoc_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))));
                                float3 rgtLoc_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U]))));
                                float3 _S79 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 10U]))));
                                float _S80 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U])));
                                float _S81 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U])));
                                float fsStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 13U])));
                                bool _S82 = kernelContext_3->stylizeLayers_0[lo2_0 + 14U] != 0U;
                                uint _S83 = 3U * pixel_0;

#line 440
                                float _S84 = kernelContext_3->uvSdf_0[_S83];

#line 440
                                float _S85 = kernelContext_3->uvSdf_0[_S83 + 1U];
                                float hitFaceSdf_0 = kernelContext_3->uvSdf_0[_S83 + 2U];
                                bool _S86 = texSlot_2 > 0U;

#line 442
                                if(_S86)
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
                                    _S55 = (dot(n_0, n_0)) >= 0.5f;

#line 443
                                }
                                else
                                {

#line 443
                                    _S55 = false;

#line 443
                                }

#line 443
                                if(_S55)
                                {

#line 443
                                    _S64 = hasInput_0;

#line 443
                                }
                                else
                                {

#line 443
                                    _S64 = false;

#line 443
                                }

#line 443
                                if(_S64)
                                {
                                    uint objId_0 = kernelContext_3->objectIds_0[pixel_0];


                                    if(objId_0 > 0U)
                                    {
                                        uint ib_0 = (objId_0 - 1U) * 16U + 4U;
                                        float3 m0_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 1U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 2U]))));
                                        float3 m1_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0 + 4U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 5U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 6U]))));
                                        float3 m2_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0 + 8U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 9U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 10U]))));

                                        float3 _S87 = float3(dot(m0_0, rgtLoc_0), dot(m1_0, rgtLoc_0), dot(m2_0, rgtLoc_0));

#line 455
                                        indirect_2 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 455
                                        added_1 = _S87;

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
                                            float3 _S88 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S89 = _S84 - floor(_S84);
                                            float _S90 = _S85 - floor(_S85);

#line 467
                                            s_3 = 0U;

#line 467
                                            diffuse_1 = _S27;

                                            for(;;)
                                            {

#line 469
                                                if(s_3 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 469
                                                    break;
                                                }
                                                if((slotMask_1 & (1U << s_3)) == 0U)
                                                {

#line 472
                                                    s_3 = s_3 + 1U;

#line 469
                                                    continue;
                                                }

#line 469
                                                float3 _S91 = sl_1->dir_0[s_3];

#line 474
                                                if((dot(sl_1->dir_0[s_3], sl_1->dir_0[s_3])) < 9.99999997475242708e-07f)
                                                {

#line 474
                                                    diffuse_1 = diffuse_1 + sl_1->u_0[s_3] * float3(sl_1->resp_0[s_3]) ;


                                                    s_3 = s_3 + 1U;

#line 469
                                                    continue;
                                                }

#line 479
                                                float lx_0 = dot(_S91, _S88);
                                                float lz_0 = dot(_S91, wf_0);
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
                                                if(_S82)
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
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S81, 0.0f, 1.0f);

                                                if(_S86)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 488
                                                        depthBand_0 = _S89;

#line 488
                                                    }
                                                    else
                                                    {

#line 488
                                                        depthBand_0 = 1.0f - _S89;

#line 488
                                                    }

#line 488
                                                    float3 _S92 = bilinearTex_0(texSlot_2, depthBand_0, _S90, kernelContext_3);

#line 488
                                                    depthBand_0 = _S92.x;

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
                                                if(_S80 > 0.0f)
                                                {

#line 497
                                                    float _S93 = 0.5f * _S80;

#line 497
                                                    totalW_0 = smoothstepRust_0(thresh_0 - _S93, thresh_0 + _S93, depthBand_0);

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
                                                diffuse_1 = diffuse_1 + sl_1->u_0[s_3] * (_S79 + (float3(1.0f)  - _S79) * float3((totalW_0 * sl_1->lit_0[s_3])) );

#line 469
                                                s_3 = s_3 + 1U;

#line 469
                                            }

#line 469
                                            diffuse_1 = mix(diffuse_0, diffuse_1, float3((_S19 * fsStrength_0)) );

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
                                    uint shiftTex_0 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                                    float3 _S94 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))));
                                    float hStr_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                                    float _S95 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])));
                                    float _S96 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U])));
                                    float hShift_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U])));
                                    float hShiftScale_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
                                    float hAngle_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 10U])));
                                    float3 _S97 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 13U]))));
                                    float secStr_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 14U])));
                                    float secShift_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 15U])));

                                    bool _S98 = hStr_0 > 0.0f;

#line 522
                                    if(_S98)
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
                                        _S55 = (dot(n_0, n_0)) >= 0.5f;

#line 522
                                    }
                                    else
                                    {

#line 522
                                        _S55 = false;

#line 522
                                    }

#line 522
                                    if(_S55)
                                    {
                                        uint _S99 = 3U * pixel_0;

#line 524
                                        uint _S100 = _S99 + 1U;

#line 524
                                        float3 hitTangent_0 = float3(kernelContext_3->tangents_0[_S99], kernelContext_3->tangents_0[_S100], kernelContext_3->tangents_0[_S99 + 2U]);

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
                                                ambient_0 = _S28;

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
                                                added_1 = _S28;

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
                                            float _S101 = kernelContext_3->uvSdf_0[_S99];

#line 542
                                            float _S102 = kernelContext_3->uvSdf_0[_S100];

#line 542
                                            float3 _S103 = bilinearTex_0(shiftTex_0, _S101 - floor(_S101), _S102 - floor(_S102), kernelContext_3);

#line 542
                                            reflectionKept_1 = (_S103.x - 0.5f) * hShiftScale_0;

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
                                        float3 _S104 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S105 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 550
                                        s_3 = 0U;

#line 550
                                        diffuse_1 = _S27;

                                        for(;;)
                                        {

#line 552
                                            if(s_3 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 552
                                                break;
                                            }
                                            if((slotMask_1 & (1U << s_3)) == 0U)
                                            {

#line 555
                                                s_3 = s_3 + 1U;

#line 552
                                                continue;
                                            }


                                            float3 hv_1 = sl_1->dir_0[s_3] + view_0;
                                            float len2_2 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_1->s_0[s_3])) < 9.99999997475242708e-07f)
                                            {

#line 558
                                                _S64 = true;

#line 558
                                            }
                                            else
                                            {

#line 558
                                                _S64 = len2_2 < 9.99999993922529029e-09f;

#line 558
                                            }

#line 558
                                            if(_S64)
                                            {

#line 559
                                                s_3 = s_3 + 1U;

#line 552
                                                continue;
                                            }

#line 560
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_2)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 562
                                                s_3 = s_3 + 1U;

#line 552
                                                continue;
                                            }

#line 563
                                            if(_S98)
                                            {
                                                float td1_0 = clamp(dot(_S104, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S96 > 0.0f)
                                                {

#line 568
                                                    float _S106 = 0.5f * _S96;

#line 568
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S95 - _S106, _S95 + _S106, x1_0);

#line 568
                                                }
                                                else
                                                {

#line 569
                                                    if(x1_0 <= _S95)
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
                                                specular_2 = diffuse_1 + _S94 * float3((hStr_0 * depthBand_0 * sl_1->lit_0[s_3])) ;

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
                                                float td2_0 = clamp(dot(_S105, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S96 > 0.0f)
                                                {

#line 577
                                                    float _S107 = 0.5f * _S96;

#line 577
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S95 - _S107, _S95 + _S107, x2_0);

#line 577
                                                }
                                                else
                                                {

#line 578
                                                    if(x2_0 <= _S95)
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
                                                hairSp_0 = specular_2 + _S97 * float3((secStr_0 * depthBand_0 * sl_1->lit_0[s_3])) ;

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
                                            s_3 = s_3 + 1U;

#line 552
                                        }

#line 522
                                    }
                                    else
                                    {

#line 522
                                        diffuse_1 = _S27;

#line 522
                                    }

#line 522
                                    indirect_2 = mix(specular_0, diffuse_1, float3(_S20) );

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
                        float3 _S108 = indirect_2;

#line 200
                        indirect_2 = indirect_0;

#line 200
                        added_1 = _S108;

#line 200
                        reflectionKept_1 = reflectionKept_0;

#line 329
                    }

#line 200
                    float3 _S109 = added_1;

#line 200
                    added_1 = added_0;

#line 200
                    specular_2 = _S109;

#line 260
                }

#line 243
            }

#line 243
            specular_0 = specular_2;

#line 221
        }

#line 217
        uint _S110 = li_0 + 1U;

#line 217
        diffuse_0 = diffuse_1;

#line 217
        li_0 = _S110;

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


#line 83 "shaders/aerion/upsample_stylize.slang"
[[kernel]] void upsample_stylize(uint3 tid_1 [[thread_position_in_grid]], uint device* upParams_1 [[buffer(0)]], texture2d<float, access::sample> lowDirect_1 [[texture(0)]], texture2d<float, access::sample> lowIndirect_1 [[texture(1)]], texture2d<float, access::sample> lowSpec_1 [[texture(2)]], texture2d<float, access::sample> lowEmissive_1 [[texture(3)]], texture2d<uint, access::sample> hiIds_1 [[texture(7)]], float device* outColor_1 [[buffer(12)]], texture2d<float, access::sample> hiGuide_1 [[texture(6)]], texture2d<uint, access::sample> lowIds_1 [[texture(5)]], texture2d<float, access::sample> lowGuide_1 [[texture(4)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeParams_1 [[buffer(1)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* lowLighting_1 [[buffer(2)]], texture2d<float, access::sample> rcStylizeGuide_1 [[texture(8)]], float device* normals_1 [[buffer(3)]], float device* albedoDepth_1 [[buffer(4)]], uint device* ambientSums_1 [[buffer(11)]], uint device* stylizeLayers_1 [[buffer(7)]], float device* stylizeData_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(9)]], float device* stylizeTexels_1 [[buffer(10)]], float device* uvSdf_1 [[buffer(15)]], uint device* objectIds_1 [[buffer(13)]], uint device* instances_1 [[buffer(14)]], float device* tangents_1 [[buffer(16)]])
{

#line 83
    thread KernelContext_0 kernelContext_4;

#line 83
    (&kernelContext_4)->upParams_0 = upParams_1;

#line 83
    (&kernelContext_4)->lowDirect_0 = lowDirect_1;

#line 83
    (&kernelContext_4)->lowIndirect_0 = lowIndirect_1;

#line 83
    (&kernelContext_4)->lowSpec_0 = lowSpec_1;

#line 83
    (&kernelContext_4)->lowEmissive_0 = lowEmissive_1;

#line 83
    (&kernelContext_4)->hiIds_0 = hiIds_1;

#line 83
    (&kernelContext_4)->outColor_0 = outColor_1;

#line 83
    (&kernelContext_4)->hiGuide_0 = hiGuide_1;

#line 83
    (&kernelContext_4)->lowIds_0 = lowIds_1;

#line 83
    (&kernelContext_4)->lowGuide_0 = lowGuide_1;

#line 83
    (&kernelContext_4)->materialIds_0 = materialIds_1;

#line 83
    (&kernelContext_4)->stylizeParams_0 = stylizeParams_1;

#line 83
    (&kernelContext_4)->stylizeHeaders_0 = stylizeHeaders_1;

#line 83
    (&kernelContext_4)->lowLighting_0 = lowLighting_1;

#line 83
    (&kernelContext_4)->rcStylizeGuide_0 = rcStylizeGuide_1;

#line 83
    (&kernelContext_4)->normals_0 = normals_1;

#line 83
    (&kernelContext_4)->albedoDepth_0 = albedoDepth_1;

#line 83
    (&kernelContext_4)->ambientSums_0 = ambientSums_1;

#line 83
    (&kernelContext_4)->stylizeLayers_0 = stylizeLayers_1;

#line 83
    (&kernelContext_4)->stylizeData_0 = stylizeData_1;

#line 83
    (&kernelContext_4)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 83
    (&kernelContext_4)->stylizeTexels_0 = stylizeTexels_1;

#line 83
    (&kernelContext_4)->uvSdf_0 = uvSdf_1;

#line 83
    (&kernelContext_4)->objectIds_0 = objectIds_1;

#line 83
    (&kernelContext_4)->instances_0 = instances_1;

#line 83
    (&kernelContext_4)->tangents_0 = tangents_1;

    uint outW_0 = upParams_1[0U];
    uint outH_0 = upParams_1[1U];
    uint _S111 = tid_1.x;

#line 87
    bool _S112;

#line 87
    if(_S111 >= outW_0)
    {

#line 87
        _S112 = true;

#line 87
    }
    else
    {

#line 87
        _S112 = (tid_1.y) >= outH_0;

#line 87
    }

#line 87
    if(_S112)
    {

#line 88
        return;
    }
    uint lowW_0 = (&kernelContext_4)->upParams_0[2U];
    uint lowH_0 = (&kernelContext_4)->upParams_0[3U];
    uint slotMask_2 = (&kernelContext_4)->upParams_0[4U];
    bool hasIndirect_0 = ((&kernelContext_4)->upParams_0[5U] & 1U) != 0U;
    bool hasEmitters_0 = ((&kernelContext_4)->upParams_0[5U] & 2U) != 0U;
    uint _S113 = tid_1.y;

#line 95
    uint hiPx_0 = _S113 * outW_0 + _S111;
    uint2 _S114 = tid_1.xy;

#line 96
    int2 _S115 = int2(_S114);

#line 104
    if(outW_0 == lowW_0)
    {

#line 104
        _S112 = outH_0 == lowH_0;

#line 104
    }
    else
    {

#line 104
        _S112 = false;

#line 104
    }

#line 104
    uint loIdx_0;

#line 104
    float4 rcDomDirBent_1;

#line 104
    float4 fDir_0;

#line 104
    float4 fInd_0;

#line 104
    float4 fSpc_0;

#line 104
    float3 em_0;

#line 104
    if(_S112)
    {
        int3 _S116 = int3(_S115, int(0));

#line 106
        float4 _S117 = (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S116)).xy), uint(((_S116)).z)));
        if(hasIndirect_0)
        {

#line 107
            rcDomDirBent_1 = (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S116)).xy), uint(((_S116)).z)));

#line 107
        }
        else
        {

#line 107
            rcDomDirBent_1 = float4(0.0f) ;

#line 107
        }
        float4 _S118 = (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S116)).xy), uint(((_S116)).z)));
        float3 _S119 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S116)).xy), uint(((_S116)).z))).xyz;

#line 109
        fDir_0 = _S117;

#line 109
        fInd_0 = rcDomDirBent_1;

#line 109
        fSpc_0 = _S118;

#line 109
        em_0 = _S119;

#line 109
        loIdx_0 = hiPx_0;

#line 104
    }
    else
    {

#line 114
        int3 _S120 = int3(_S115, int(0));

#line 114
        uint2 hiId_0 = (((&kernelContext_4)->hiIds_0).read(vec<uint,2>(((_S120)).xy), uint(((_S120)).z)).xy);
        uint _S121 = hiId_0.x;

#line 115
        if(_S121 == 0U)
        {

            uint _S122 = _S111 * lowW_0 / outW_0;

#line 118
            int _S123 = int(min(_S122, lowW_0 - 1U));
            uint _S124 = _S113 * lowH_0 / outH_0;
            int3 _S125 = int3(int2(_S123, int(min(_S124, lowH_0 - 1U))), int(0));

#line 120
            float3 skyEm_0 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S125)).xy), uint(((_S125)).z))).xyz;
            uint _S126 = 3U * hiPx_0;

#line 121
            *((&kernelContext_4)->outColor_0+_S126) = skyEm_0.x;
            *((&kernelContext_4)->outColor_0+(_S126 + 1U)) = skyEm_0.y;
            *((&kernelContext_4)->outColor_0+(_S126 + 2U)) = skyEm_0.z;
            return;
        }

        float4 hiG_0 = (((&kernelContext_4)->hiGuide_0).read(vec<uint,2>(((_S120)).xy), uint(((_S120)).z)));
        float3 _S127 = hiG_0.xyz;
        float hiZ_0 = hiG_0.w;


        float _S128 = (float(_S111) + 0.5f) * float(lowW_0) / float(outW_0) - 0.5f;
        float _S129 = (float(_S113) + 0.5f) * float(lowH_0) / float(outH_0) - 0.5f;
        int x0_1 = int(floor(_S128));
        int y0_1 = int(floor(_S129));
        float fx_0 = saturate(_S128 - float(x0_1));
        float fy_0 = saturate(_S129 - float(y0_1));


        float _S130 = 1.0f - fx_0;

#line 140
        float _S131 = 1.0f - fy_0;

#line 139
        array<float, int(4)> _S132 = { { _S130 * _S131, fx_0 * _S131, _S130 * fy_0, fx_0 * fy_0 } };

#line 145
        array<int2, int(4)> _S133 = { { int2(int(0), int(0)), int2(int(1), int(0)), int2(int(0), int(1)), int2(int(1), int(1)) } };

        float4 _S134 = float4(0.0f) ;


        float3 _S135 = float3(0.0f) ;



        int _S136 = int(lowW_0) - int(1);
        int _S137 = int(lowH_0) - int(1);

#line 153
        int2 _S138 = int2(clamp(int(round(_S128)), int(0), _S136), clamp(int(round(_S129)), int(0), _S137));

#line 159
        float _S139 = 1.4426950216293335f / max(0.05000000074505806f * hiZ_0, 0.0010000000474974513f);
        float _S140 = 1.0f / max(hiZ_0, 1.0f);

#line 160
        float bestScore_0 = -1.0f;

#line 160
        int2 bestCoord_0 = _S138;

#line 160
        loIdx_0 = 0U;

#line 160
        float wSum_0 = 0.0f;

#line 160
        rcDomDirBent_1 = _S134;

#line 160
        float4 sumInd_1 = _S134;

#line 160
        float4 sumSpc_0 = _S134;

#line 160
        float3 sumEm_0 = _S135;

        for(;;)
        {

#line 162
            if(loIdx_0 < 4U)
            {
            }
            else
            {

#line 162
                break;
            }


            int2 lc_0 = int2(clamp(x0_1 + _S133[loIdx_0].x, int(0), _S136), clamp(y0_1 + _S133[loIdx_0].y, int(0), _S137));
            int3 _S141 = int3(lc_0, int(0));

#line 167
            uint2 loId_0 = (((&kernelContext_4)->lowIds_0).read(vec<uint,2>(((_S141)).xy), uint(((_S141)).z)).xy);
            float4 loG_0 = (((&kernelContext_4)->lowGuide_0).read(vec<uint,2>(((_S141)).xy), uint(((_S141)).z)));
            float _S142 = max(dot(_S127, loG_0.xyz), 0.0f);


            bool _S143 = (loId_0.x) == _S121;

#line 172
            if(_S143)
            {

#line 172
                _S112 = (loId_0.y) == (hiId_0.y);

#line 172
            }
            else
            {

#line 172
                _S112 = false;

#line 172
            }

#line 172
            float wt_0;

#line 172
            if(_S112)
            {
                float nd2_0 = _S142 * _S142;
                float nd4_0 = nd2_0 * nd2_0;
                float nd8_0 = nd4_0 * nd4_0;
                float nd16_0 = nd8_0 * nd8_0;

#line 177
                wt_0 = _S132[loIdx_0] * (nd16_0 * nd16_0) * exp2(- abs(hiZ_0 - loG_0.w) * _S139);

#line 172
            }
            else
            {

#line 172
                wt_0 = 0.0f;

#line 172
            }

#line 182
            if(wt_0 > 9.99999997475242708e-07f)
            {
                float wSum_1 = wSum_0 + wt_0;
                float4 sumDir_0 = rcDomDirBent_1 + float4(wt_0)  * (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S141)).xy), uint(((_S141)).z)));
                if(hasIndirect_0)
                {

#line 186
                    fDir_0 = sumInd_1 + float4(wt_0)  * (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S141)).xy), uint(((_S141)).z)));

#line 186
                }
                else
                {

#line 186
                    fDir_0 = sumInd_1;

#line 186
                }

                float4 sumSpc_1 = sumSpc_0 + float4(wt_0)  * (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S141)).xy), uint(((_S141)).z)));
                if(hasEmitters_0)
                {

#line 189
                    em_0 = sumEm_0 + float3(wt_0)  * (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S141)).xy), uint(((_S141)).z))).xyz;

#line 189
                }
                else
                {

#line 189
                    em_0 = sumEm_0;

#line 189
                }

#line 189
                wSum_0 = wSum_1;

#line 189
                rcDomDirBent_1 = sumDir_0;

#line 189
                sumInd_1 = fDir_0;

#line 189
                sumSpc_0 = sumSpc_1;

#line 189
                sumEm_0 = em_0;

#line 182
            }

#line 182
            float _S144;

#line 193
            if(_S143)
            {

#line 193
                _S144 = 2.0f;

#line 193
            }
            else
            {

#line 193
                _S144 = 0.0f;

#line 193
            }

#line 193
            float _S145;
            if((loId_0.y) == (hiId_0.y))
            {

#line 194
                _S145 = 1.0f;

#line 194
            }
            else
            {

#line 194
                _S145 = 0.0f;

#line 194
            }

            float score_0 = _S144 + _S145 + _S142 * 0.5f - abs(hiZ_0 - loG_0.w) * _S140;
            if(score_0 > bestScore_0)
            {

#line 197
                bestScore_0 = score_0;

#line 197
                bestCoord_0 = lc_0;

#line 197
            }

#line 162
            loIdx_0 = loIdx_0 + 1U;

#line 162
        }

#line 204
        if(wSum_0 > 9.9999997473787516e-06f)
        {
            float invW_0 = 1.0f / wSum_0;

#line 206
            float4 _S146 = float4(invW_0) ;
            float4 _S147 = rcDomDirBent_1 * _S146;
            if(hasIndirect_0)
            {

#line 208
                rcDomDirBent_1 = sumInd_1 * _S146;

#line 208
            }
            else
            {

#line 208
                rcDomDirBent_1 = _S134;

#line 208
            }
            float4 _S148 = sumSpc_0 * _S146;
            float3 _S149 = sumEm_0 * float3(invW_0) ;

#line 210
            fDir_0 = _S147;

#line 210
            fInd_0 = rcDomDirBent_1;

#line 210
            fSpc_0 = _S148;

#line 210
            em_0 = _S149;

#line 204
        }
        else
        {

#line 214
            int3 _S150 = int3(bestCoord_0, int(0));

#line 214
            float4 _S151 = (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S150)).xy), uint(((_S150)).z)));
            if(hasIndirect_0)
            {

#line 215
                rcDomDirBent_1 = (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S150)).xy), uint(((_S150)).z)));

#line 215
            }
            else
            {

#line 215
                rcDomDirBent_1 = _S134;

#line 215
            }
            float4 _S152 = (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S150)).xy), uint(((_S150)).z)));
            if(hasEmitters_0)
            {

#line 217
                sumEm_0 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S150)).xy), uint(((_S150)).z))).xyz;

#line 217
            }
            else
            {

#line 217
                sumEm_0 = _S135;

#line 217
            }

#line 217
            fDir_0 = _S151;

#line 217
            fInd_0 = rcDomDirBent_1;

#line 217
            fSpc_0 = _S152;

#line 217
            em_0 = sumEm_0;

#line 204
        }

#line 204
        loIdx_0 = uint(bestCoord_0.y) * lowW_0 + uint(bestCoord_0.x);

#line 104
    }

#line 222
    uint matId_1 = (&kernelContext_4)->materialIds_0[hiPx_0];
    if(matId_1 == 0U)
    {

#line 223
        _S112 = true;

#line 223
    }
    else
    {

#line 223
        _S112 = matId_1 > ((&kernelContext_4)->stylizeParams_0)[21U];

#line 223
    }

#line 223
    if(_S112)
    {
        float3 tot_0 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + em_0;
        uint _S153 = 3U * hiPx_0;

#line 226
        *((&kernelContext_4)->outColor_0+_S153) = tot_0.x;
        *((&kernelContext_4)->outColor_0+(_S153 + 1U)) = tot_0.y;
        *((&kernelContext_4)->outColor_0+(_S153 + 2U)) = tot_0.z;
        return;
    }


    uint layerFlags_1 = (&kernelContext_4)->stylizeHeaders_0[(matId_1 - 1U) * 20U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 tot_1 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + em_0;
        uint _S154 = 3U * hiPx_0;

#line 237
        *((&kernelContext_4)->outColor_0+_S154) = tot_1.x;
        *((&kernelContext_4)->outColor_0+(_S154 + 1U)) = tot_1.y;
        *((&kernelContext_4)->outColor_0+(_S154 + 2U)) = tot_1.z;
        return;
    }

    thread StySlots_0 sl_2;
    if((layerFlags_1 & 1U) != 0U)
    {

#line 244
        loadLowSlots_0(loIdx_0 * 89U, fDir_0.w, slotMask_2, &sl_2, &kernelContext_4);

#line 244
    }
    else
    {

#line 244
        uint s_5 = 0U;

#line 250
        for(;;)
        {

#line 250
            if(s_5 < 4U)
            {
            }
            else
            {

#line 250
                break;
            }
            float3 _S155 = float3(0.0f) ;

#line 252
            (&sl_2)->u_0[s_5] = _S155;
            (&sl_2)->resp_0[s_5] = 0.0f;
            (&sl_2)->s_0[s_5] = _S155;
            (&sl_2)->dir_0[s_5] = _S155;
            (&sl_2)->lit_0[s_5] = 0.0f;

#line 250
            s_5 = s_5 + 1U;

#line 250
        }

#line 244
    }

#line 261
    int2 bestCoordForGuide_0 = int2(clamp(int(floor((float(_S111) + 0.5f) * float(lowW_0) / float(outW_0))), int(0), int(lowW_0) - int(1)), clamp(int(floor((float(_S113) + 0.5f) * float(lowH_0) / float(outH_0))), int(0), int(lowH_0) - int(1)));



    if(((&kernelContext_4)->upParams_0[5U] & 4U) != 0U)
    {

#line 265
        int3 _S156 = int3(bestCoordForGuide_0, int(0));

#line 265
        rcDomDirBent_1 = (((&kernelContext_4)->rcStylizeGuide_0).read(vec<uint,2>(((_S156)).xy), uint(((_S156)).z)));

#line 265
    }
    else
    {

#line 265
        rcDomDirBent_1 = float4(0.0f, 0.0f, 0.0f, 1.0f);

#line 265
    }

#line 270
    float3 _S157 = fDir_0.xyz;

#line 270
    float3 _S158 = fInd_0.xyz;

#line 270
    float3 _S159 = fSpc_0.xyz;

#line 270
    float3 _S160 = float3(0.0f) ;

#line 270
    thread StySlots_0 _S161 = sl_2;

#line 270
    float3 _S162 = evalStylizePixel_0(_S114, outW_0, outH_0, hiPx_0, matId_1, layerFlags_1, slotMask_2, _S157, _S158, _S159, _S160, em_0, &_S161, rcDomDirBent_1, &kernelContext_4);
    uint _S163 = 3U * hiPx_0;

#line 271
    *((&kernelContext_4)->outColor_0+_S163) = _S162.x;
    *((&kernelContext_4)->outColor_0+(_S163 + 1U)) = _S162.y;
    *((&kernelContext_4)->outColor_0+(_S163 + 2U)) = _S162.z;
    return;
}

