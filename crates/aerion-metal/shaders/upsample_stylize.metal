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


#line 38
void loadLowSlots_0(uint lo_0, float visAlpha_0, uint slotMask_0, StySlots_0 thread* sl_0, KernelContext_0 thread* kernelContext_0)
{

#line 38
    uint s_1 = 0U;

    for(;;)
    {

#line 40
        if(s_1 < 4U)
        {
        }
        else
        {

#line 40
            break;
        }
        float3 _S1 = float3(0.0f) ;

#line 42
        sl_0->u_0[s_1] = _S1;
        sl_0->resp_0[s_1] = 0.0f;
        sl_0->s_0[s_1] = _S1;
        sl_0->dir_0[s_1] = _S1;
        sl_0->lit_0[s_1] = 0.0f;

#line 40
        s_1 = s_1 + 1U;

#line 40
    }

#line 48
    float visTot_0 = kernelContext_0->lowLighting_0[lo_0 + 16U];
    float rawVisLit_0 = kernelContext_0->lowLighting_0[lo_0 + 15U];

#line 49
    float rawRatio_0;
    if(visTot_0 > 9.99999997475242708e-07f)
    {

#line 50
        rawRatio_0 = clamp(rawVisLit_0 / visTot_0, 0.0f, 1.0f);

#line 50
    }
    else
    {

#line 50
        rawRatio_0 = 1.0f;

#line 50
    }
    bool rescale_0 = rawRatio_0 > 9.9999997473787516e-05f;
    if(rescale_0)
    {

#line 52
        rawRatio_0 = clamp(visAlpha_0 / rawRatio_0, 0.0f, 4.0f);

#line 52
    }
    else
    {

#line 52
        rawRatio_0 = 1.0f;

#line 52
    }

#line 52
    s_1 = 0U;

    for(;;)
    {

#line 54
        if(s_1 < 4U)
        {
        }
        else
        {

#line 54
            break;
        }
        if((slotMask_0 & (1U << s_1)) == 0U)
        {

#line 57
            s_1 = s_1 + 1U;

#line 54
            continue;
        }


        uint so_0 = lo_0 + 17U + 12U * s_1;
        sl_0->u_0[s_1] = float3(kernelContext_0->lowLighting_0[so_0], kernelContext_0->lowLighting_0[so_0 + 1U], kernelContext_0->lowLighting_0[so_0 + 2U]);
        float lu_0 = kernelContext_0->lowLighting_0[so_0 + 3U];
        float s4_0 = kernelContext_0->lowLighting_0[so_0 + 4U];

#line 61
        float s4_1;
        if(rescale_0)
        {

#line 62
            s4_1 = clamp(s4_0 * rawRatio_0, 0.0f, lu_0);

#line 62
        }
        else
        {

#line 62
            s4_1 = s4_0;

#line 62
        }

#line 62
        uint _S2 = s_1;

#line 62
        float _S3;

        if(lu_0 > 0.0f)
        {

#line 64
            _S3 = s4_1 / lu_0;

#line 64
        }
        else
        {

#line 64
            _S3 = 0.0f;

#line 64
        }

#line 64
        sl_0->resp_0[_S2] = _S3;
        float3 sp_0 = float3(kernelContext_0->lowLighting_0[so_0 + 5U], kernelContext_0->lowLighting_0[so_0 + 6U], kernelContext_0->lowLighting_0[so_0 + 7U]);
        sl_0->s_0[s_1] = sp_0;
        float wd_0 = lu_0 + styLum_0(sp_0);
        if(wd_0 > 0.0f)
        {
            float invWd_0 = 1.0f / wd_0;
            sl_0->dir_0[s_1] = float3(kernelContext_0->lowLighting_0[so_0 + 8U], kernelContext_0->lowLighting_0[so_0 + 9U], kernelContext_0->lowLighting_0[so_0 + 10U]) * float3(invWd_0) ;
            float s11_0 = kernelContext_0->lowLighting_0[so_0 + 11U];

#line 72
            float s11_1;
            if(rescale_0)
            {

#line 73
                s11_1 = s11_0 * rawRatio_0;

#line 73
            }
            else
            {

#line 73
                s11_1 = s11_0;

#line 73
            }

            sl_0->lit_0[s_1] = s11_1 * invWd_0;

#line 68
        }

#line 54
        s_1 = s_1 + 1U;

#line 54
    }

#line 78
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
float3 evalStylizePixel_0(uint2 tid_0, uint w_2, uint h_3, uint pixel_0, uint matId_0, uint layerFlags_0, uint slotMask_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 physSpecular_0, float3 transmission_0, float3 emission_0, const StySlots_0 thread* sl_1, KernelContext_0 thread* kernelContext_3)
{

#line 133
    uint _S18 = matId_0 - 1U;

#line 133
    uint ho_0 = _S18 * 20U;
    float _S19 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0])));
    float _S20 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 2U])));
    float _S21 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 5U])));
    uint _S22 = kernelContext_3->stylizeHeaders_0[ho_0 + 6U];
    uint _S23 = kernelContext_3->stylizeHeaders_0[ho_0 + 7U];

#line 140
    float3 n_0;


    if((layerFlags_0 & 8U) != 0U)
    {

#line 143
        uint _S24 = 3U * pixel_0;

#line 143
        n_0 = float3(kernelContext_3->normals_0[_S24], kernelContext_3->normals_0[_S24 + 1U], kernelContext_3->normals_0[_S24 + 2U]);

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
        uint _S25 = 4U * pixel_0;

#line 146
        albedo_0 = float3(kernelContext_3->albedoDepth_0[_S25], kernelContext_3->albedoDepth_0[_S25 + 1U], kernelContext_3->albedoDepth_0[_S25 + 2U]);

#line 146
    }
    else
    {

#line 146
        albedo_0 = float3(0.0f) ;

#line 146
    }


    float3 _S26 = float3(0.0f) ;
    float3 _S27 = float3(1.0f, 0.0f, 0.0f);
    float2 _S28 = float2(0.0f) ;

#line 151
    float3 view_0;

#line 151
    float3 camRight_0;

#line 151
    float2 normalView_0;
    if((layerFlags_0 & 2U) != 0U)
    {
        float tFov_0 = (as_type<float>((kernelContext_3->stylizeParams_0[4U])));
        float _S29 = float(w_2);

#line 155
        float _S30 = float(h_3);
        float3 dv_0 = float3((2.0f * (float(tid_0.x) + 0.5f) / _S29 - 1.0f + (as_type<float>((kernelContext_3->stylizeParams_0[5U])))) * (_S29 / _S30) * tFov_0, (1.0f - 2.0f * (float(tid_0.y) + 0.5f) / _S30 + (as_type<float>((kernelContext_3->stylizeParams_0[6U])))) * tFov_0, -1.0f);

#line 162
        float _S31 = (as_type<float>((kernelContext_3->stylizeParams_0[7U])));

#line 162
        float _S32 = (as_type<float>((kernelContext_3->stylizeParams_0[8U])));
        float _S33 = (as_type<float>((kernelContext_3->stylizeParams_0[10U])));

#line 163
        float _S34 = (as_type<float>((kernelContext_3->stylizeParams_0[11U])));
        float _S35 = (as_type<float>((kernelContext_3->stylizeParams_0[13U])));

#line 164
        float _S36 = (as_type<float>((kernelContext_3->stylizeParams_0[14U])));

        float3 camRight_1 = float3(_S31, _S33, _S35);

        float2 _S37 = float2(dot(n_0, camRight_1), dot(n_0, float3(_S32, _S34, _S36)));

#line 168
        view_0 = - float3(dot(float3(_S31, _S32, (as_type<float>((kernelContext_3->stylizeParams_0[9U])))), dv_0), dot(float3(_S33, _S34, (as_type<float>((kernelContext_3->stylizeParams_0[12U])))), dv_0), dot(float3(_S35, _S36, (as_type<float>((kernelContext_3->stylizeParams_0[15U])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;

#line 168
        normalView_0 = _S37;

#line 168
        camRight_0 = camRight_1;

#line 152
    }
    else
    {

#line 152
        view_0 = _S26;

#line 152
        normalView_0 = _S28;

#line 152
        camRight_0 = _S27;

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
        uint _S38 = kernelContext_3->stylizeParams_0[21U];

#line 174
        li_0 = 0U;

#line 174
        ambient_0 = _S26;

#line 174
        reflections_0 = _S26;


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
            uint ab_0 = (li_0 * _S38 + _S18) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>((kernelContext_3->ambientSums_0[ab_0]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 1U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = reflections_0 + float3((as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 3U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 4U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 5U]))));

#line 177
            li_0 = li_0 + 1U;

#line 177
            ambient_0 = sumInd_0;

#line 177
            reflections_0 = sumAlb_0;

#line 177
        }

#line 184
        float _S39 = reflections_0.x;

#line 184
        if(_S39 > 9.99999997475242708e-07f)
        {

#line 184
            reflectionKept_0 = ambient_0.x / _S39;

#line 184
        }
        else
        {

#line 184
            reflectionKept_0 = 0.0f;

#line 184
        }
        float _S40 = reflections_0.y;

#line 185
        if(_S40 > 9.99999997475242708e-07f)
        {

#line 185
            reflectionKept_1 = ambient_0.y / _S40;

#line 185
        }
        else
        {

#line 185
            reflectionKept_1 = 0.0f;

#line 185
        }
        float _S41 = reflections_0.z;

#line 186
        if(_S41 > 9.99999997475242708e-07f)
        {

#line 186
            depthBand_0 = ambient_0.z / _S41;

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
        ambient_0 = _S26;

#line 172
    }

#line 191
    float3 _S42 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );

#line 191
    float3 specular_0;


    if((layerFlags_0 & 4U) != 0U)
    {

#line 194
        li_0 = 0U;

#line 194
        reflections_0 = _S26;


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
            if((slotMask_1 & (1U << li_0)) == 0U)
            {

#line 200
                li_0 = li_0 + 1U;

#line 197
                continue;
            }

#line 197
            reflections_0 = reflections_0 + sl_1->s_0[li_0] * float3((max(dot(n_0, sl_1->dir_0[li_0]), 0.0f) * sl_1->lit_0[li_0])) ;

#line 197
            li_0 = li_0 + 1U;

#line 197
        }

#line 203
        float3 specular_1 = clamp(reflections_0, _S26, max(physSpecular_0, _S26));

#line 203
        reflections_0 = physSpecular_0 - specular_1;

#line 203
        specular_0 = specular_1;

#line 194
    }
    else
    {

#line 194
        reflections_0 = _S26;

#line 194
        specular_0 = physSpecular_0;

#line 194
    }

#line 206
    float _S43 = 1.0f - hRefl_0;

#line 206
    float3 diffuse_0 = directDiffuse_0;

#line 206
    li_0 = 0U;

#line 206
    float3 indirect_0 = _S42;

#line 206
    float3 added_0 = _S26;

#line 206
    reflectionKept_0 = _S43;


    for(;;)
    {

#line 209
        if(li_0 < _S23)
        {
        }
        else
        {

#line 209
            break;
        }
        uint lo2_0 = (_S22 + li_0) * 16U;
        uint kind_0 = kernelContext_3->stylizeLayers_0[lo2_0];

#line 212
        float3 indirect_1;

#line 212
        float3 added_1;

#line 212
        float3 diffuse_1;

#line 212
        uint s_3;
        if(kind_0 == 0U)
        {
            float _S44 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U])));
            float _S45 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U])));
            uint _S46 = kernelContext_3->stylizeLayers_0[lo2_0 + 3U];
            uint _S47 = kernelContext_3->stylizeLayers_0[lo2_0 + 4U];

#line 218
            s_3 = 0U;

#line 218
            indirect_1 = _S26;

            for(;;)
            {

#line 220
                if(s_3 < 4U)
                {
                }
                else
                {

#line 220
                    break;
                }
                if((slotMask_1 & (1U << s_3)) == 0U)
                {

#line 223
                    s_3 = s_3 + 1U;

#line 220
                    continue;
                }

#line 220
                float3 _S48 = sl_1->u_0[s_3];

#line 220
                float3 _S49 = rampColor_0(_S44, _S45, _S46, _S47, sl_1->resp_0[s_3], kernelContext_3);

#line 220
                indirect_1 = indirect_1 + _S48 * _S49;

#line 220
                s_3 = s_3 + 1U;

#line 220
            }

#line 220
            diffuse_1 = mix(diffuse_0, indirect_1, float3(_S19) );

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
                s_3 = 0U;

#line 228
                indirect_1 = _S26;


                for(;;)
                {

#line 231
                    if(s_3 < 4U)
                    {
                    }
                    else
                    {

#line 231
                        break;
                    }
                    if((slotMask_1 & (1U << s_3)) != 0U)
                    {

#line 233
                        indirect_1 = indirect_1 + sl_1->u_0[s_3];

#line 233
                    }

#line 231
                    s_3 = s_3 + 1U;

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


                float3 _S50 = float3((reflectionKept_1 * _S21)) ;
                float3 _S51 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])))), _S50);

#line 241
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])))), _S50);

#line 241
                indirect_1 = _S51;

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
                bool _S52;

#line 243
                if(kind_0 == 2U)
                {
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                    float _S53 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U])));
                    float depthWidth_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U])));
                    float depthThresh_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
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
                                float _S54 = 0.5f * rimFeather_0;

#line 260
                                reflectionKept_1 = smoothstepRust_0(edge_0 - _S54, edge_0 + _S54, x_4);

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
                            float myDepth_0 = kernelContext_3->albedoDepth_0[4U * pixel_0 + 3U];
                            float2 dir2_0 = float2(normalView_0.x, - normalView_0.y);
                            float len2_0 = dot(dir2_0, dir2_0);
                            if(myDepth_0 > 0.0f)
                            {

#line 269
                                _S52 = len2_0 > 9.99999997475242708e-07f;

#line 269
                            }
                            else
                            {

#line 269
                                _S52 = false;

#line 269
                            }

#line 269
                            if(_S52)
                            {
                                float2 stepPx_0 = dir2_0 * float2((rsqrt(len2_0) * depthWidth_0)) ;



                                float nDepth_0 = kernelContext_3->albedoDepth_0[4U * (uint(clamp(int(round(float(tid_0.y) + stepPx_0.y)), int(0), int(h_3) - int(1))) * w_2 + uint(clamp(int(round(float(tid_0.x) + stepPx_0.x)), int(0), int(w_2) - int(1)))) + 3U];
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
                        float _S55 = max(reflectionKept_1, depthBand_0);

#line 289
                        s_3 = 0U;

#line 289
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 291
                            if(s_3 < 4U)
                            {
                            }
                            else
                            {

#line 291
                                break;
                            }
                            if((slotMask_1 & (1U << s_3)) != 0U)
                            {

#line 293
                                totalW_0 = totalW_0 + (styLum_0(sl_1->u_0[s_3]) + styLum_0(sl_1->s_0[s_3]));

#line 293
                            }

#line 291
                            s_3 = s_3 + 1U;

#line 291
                        }

#line 296
                        if(totalW_0 > 0.0f)
                        {

#line 296
                            _S52 = _S55 > 0.0f;

#line 296
                        }
                        else
                        {

#line 296
                            _S52 = false;

#line 296
                        }

#line 296
                        if(_S52)
                        {

#line 296
                            uint s_4 = 0U;

#line 296
                            float lit_1 = 0.0f;


                            for(;;)
                            {

#line 299
                                if(s_4 < 4U)
                                {
                                }
                                else
                                {

#line 299
                                    break;
                                }
                                if((slotMask_1 & (1U << s_4)) == 0U)
                                {

#line 302
                                    s_4 = s_4 + 1U;

#line 299
                                    continue;
                                }

#line 299
                                lit_1 = lit_1 + (styLum_0(sl_1->u_0[s_4]) + styLum_0(sl_1->s_0[s_4])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_1->dir_0[s_4]), 0.0f, 1.0f) - 1.0f) * _S53) * sl_1->lit_0[s_4];

#line 299
                                s_4 = s_4 + 1U;

#line 299
                            }

#line 299
                            indirect_1 = added_0 + rimCol_0 * float3((rimStrength_0 * _S55 * lit_1)) ;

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
                    float3 _S56 = indirect_1;

#line 207
                    diffuse_1 = diffuse_0;

#line 207
                    indirect_1 = indirect_0;

#line 207
                    added_1 = _S56;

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
                        uint texSlot_1 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])));

#line 318
                            float3 _S57 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_3);

#line 318
                            float3 _S58 = float3(1.0f) ;



                            float _S59 = 1.0f - mcStrength_0;

#line 322
                            float3 _S60 = float3(_S59) ;

#line 322
                            float3 indirect_2 = indirect_0 * _S60;
                            float3 specular_3 = specular_0 * _S60;
                            float reflectionKept_2 = reflectionKept_0 * _S59;

#line 324
                            diffuse_1 = mix(diffuse_0, _S57 * (_S58 + (albedo_0 - _S58) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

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
                        bool _S61;

#line 312
                        bool rightSide_0;

#line 327
                        if(kind_0 == 4U)
                        {
                            uint _S62 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                            uint _S63 = kernelContext_3->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])));
                            float _S64 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U])));
                            float _S65 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S66 = kernelContext_3->stylizeLayers_0[lo2_0 + 10U];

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
                                    indirect_1 = _S27;

#line 340
                                }
                                float3 tx_0 = indirect_1 - n_0 * float3(dot(indirect_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 344
                                        added_1 = _S27;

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
                                float3 _S67 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S68 = sin(rad_0);
                                float _S69 = cos(rad_0);

#line 351
                                s_3 = 0U;

#line 351
                                diffuse_1 = _S26;

                                for(;;)
                                {

#line 353
                                    if(s_3 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 353
                                        break;
                                    }
                                    if((slotMask_1 & (1U << s_3)) == 0U)
                                    {

#line 356
                                        s_3 = s_3 + 1U;

#line 353
                                        continue;
                                    }


                                    float3 hv_0 = sl_1->dir_0[s_3] + view_0;
                                    float len2_1 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_1->s_0[s_3])) < 9.99999997475242708e-07f)
                                    {

#line 359
                                        _S52 = true;

#line 359
                                    }
                                    else
                                    {

#line 359
                                        _S52 = len2_1 < 9.99999993922529029e-09f;

#line 359
                                    }

#line 359
                                    if(_S52)
                                    {

#line 360
                                        s_3 = s_3 + 1U;

#line 353
                                        continue;
                                    }

#line 361
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_1)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 364
                                        s_3 = s_3 + 1U;

#line 353
                                        continue;
                                    }

#line 365
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S67);
                                    if(_S62 == 2U)
                                    {
                                        if(_S63 == 0U)
                                        {

#line 370
                                            s_3 = s_3 + 1U;

#line 353
                                            continue;
                                        }

#line 373
                                        float _S70 = max(sqrt(2.0f * _S64), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S69 * ox_0 + _S68 * oy_0) / _S70;
                                        float v_1 = 0.5f - 0.5f * (- _S68 * ox_0 + _S69 * oy_0) / _S70;
                                        if(u_2 < 0.0f)
                                        {

#line 376
                                            _S61 = true;

#line 376
                                        }
                                        else
                                        {

#line 376
                                            _S61 = u_2 > 1.0f;

#line 376
                                        }

#line 376
                                        if(_S61)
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
                                        bool _S71;

#line 376
                                        if(rightSide_0)
                                        {

#line 376
                                            _S71 = true;

#line 376
                                        }
                                        else
                                        {

#line 376
                                            _S71 = v_1 > 1.0f;

#line 376
                                        }

#line 376
                                        if(_S71)
                                        {

#line 377
                                            s_3 = s_3 + 1U;

#line 353
                                            continue;
                                        }

#line 353
                                        float3 _S72 = bilinearTex_0(_S63, u_2, v_1, kernelContext_3);

#line 353
                                        diffuse_1 = diffuse_1 + _S72 * float3(sl_1->lit_0[s_3]) ;

#line 379
                                        s_3 = s_3 + 1U;

#line 353
                                        continue;
                                    }

#line 382
                                    if(_S62 == 0U)
                                    {

#line 382
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 382
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S63)));
                                        float a_0 = _S69 * ox_0 + _S68 * oy_0;
                                        float b_0 = - _S68 * ox_0 + _S69 * oy_0;

#line 390
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 382
                                    }

#line 394
                                    if(_S66 != 0U)
                                    {
                                        if(_S64 > 0.0f)
                                        {

#line 396
                                            depthBand_0 = clamp(1.0f - reflectionKept_1 / _S64, 0.0f, 1.0f);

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
                                        float3 _S73 = rampColor_0((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_3->stylizeLayers_0[lo2_0 + 13U], kernelContext_3->stylizeLayers_0[lo2_0 + 14U], depthBand_0, kernelContext_3);

#line 396
                                        specular_2 = _S73;

#line 394
                                    }
                                    else
                                    {


                                        if(_S65 > 0.0f)
                                        {
                                            float _S74 = 0.5f * _S65;

#line 401
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S64 - _S74, _S64 + _S74, reflectionKept_1))) ;

#line 399
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S64)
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
                                    diffuse_1 = diffuse_1 + specular_2 * float3(sl_1->lit_0[s_3]) ;

#line 353
                                    s_3 = s_3 + 1U;

#line 353
                                }

#line 353
                                indirect_1 = spCol_0 * float3(spStrength_0)  * diffuse_1;

#line 338
                            }
                            else
                            {

#line 338
                                indirect_1 = _S26;

#line 338
                            }

#line 411
                            float3 _S75 = mix(specular_0, indirect_1, float3(_S20) );

#line 411
                            diffuse_1 = diffuse_0;

#line 411
                            indirect_1 = _S75;

#line 327
                        }
                        else
                        {

#line 413
                            if(kind_0 == 5U)
                            {
                                uint texSlot_2 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                                float3 fwdLoc_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))));
                                float3 rgtLoc_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U]))));
                                float3 _S76 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 10U]))));
                                float _S77 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U])));
                                float _S78 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U])));
                                float fsStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 13U])));
                                bool _S79 = kernelContext_3->stylizeLayers_0[lo2_0 + 14U] != 0U;
                                uint _S80 = 3U * pixel_0;

#line 423
                                float _S81 = kernelContext_3->uvSdf_0[_S80];

#line 423
                                float _S82 = kernelContext_3->uvSdf_0[_S80 + 1U];
                                float hitFaceSdf_0 = kernelContext_3->uvSdf_0[_S80 + 2U];
                                bool _S83 = texSlot_2 > 0U;

#line 425
                                if(_S83)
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
                                    _S52 = (dot(n_0, n_0)) >= 0.5f;

#line 426
                                }
                                else
                                {

#line 426
                                    _S52 = false;

#line 426
                                }

#line 426
                                if(_S52)
                                {

#line 426
                                    _S61 = hasInput_0;

#line 426
                                }
                                else
                                {

#line 426
                                    _S61 = false;

#line 426
                                }

#line 426
                                if(_S61)
                                {
                                    uint objId_0 = kernelContext_3->objectIds_0[pixel_0];


                                    if(objId_0 > 0U)
                                    {
                                        uint ib_0 = (objId_0 - 1U) * 16U + 4U;
                                        float3 m0_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 1U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 2U]))));
                                        float3 m1_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0 + 4U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 5U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 6U]))));
                                        float3 m2_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0 + 8U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 9U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 10U]))));

                                        float3 _S84 = float3(dot(m0_0, rgtLoc_0), dot(m1_0, rgtLoc_0), dot(m2_0, rgtLoc_0));

#line 438
                                        indirect_1 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 438
                                        added_1 = _S84;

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
                                            float3 _S85 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S86 = _S81 - floor(_S81);
                                            float _S87 = _S82 - floor(_S82);

#line 450
                                            s_3 = 0U;

#line 450
                                            diffuse_1 = _S26;

                                            for(;;)
                                            {

#line 452
                                                if(s_3 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 452
                                                    break;
                                                }
                                                if((slotMask_1 & (1U << s_3)) == 0U)
                                                {

#line 455
                                                    s_3 = s_3 + 1U;

#line 452
                                                    continue;
                                                }

#line 452
                                                float3 _S88 = sl_1->dir_0[s_3];

#line 457
                                                if((dot(sl_1->dir_0[s_3], sl_1->dir_0[s_3])) < 9.99999997475242708e-07f)
                                                {

#line 457
                                                    diffuse_1 = diffuse_1 + sl_1->u_0[s_3] * float3(sl_1->resp_0[s_3]) ;


                                                    s_3 = s_3 + 1U;

#line 452
                                                    continue;
                                                }

#line 462
                                                float lx_0 = dot(_S88, _S85);
                                                float lz_0 = dot(_S88, wf_0);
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
                                                if(_S79)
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
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S78, 0.0f, 1.0f);

                                                if(_S83)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 471
                                                        depthBand_0 = _S86;

#line 471
                                                    }
                                                    else
                                                    {

#line 471
                                                        depthBand_0 = 1.0f - _S86;

#line 471
                                                    }

#line 471
                                                    float3 _S89 = bilinearTex_0(texSlot_2, depthBand_0, _S87, kernelContext_3);

#line 471
                                                    depthBand_0 = _S89.x;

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
                                                if(_S77 > 0.0f)
                                                {

#line 480
                                                    float _S90 = 0.5f * _S77;

#line 480
                                                    totalW_0 = smoothstepRust_0(thresh_0 - _S90, thresh_0 + _S90, depthBand_0);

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
                                                diffuse_1 = diffuse_1 + sl_1->u_0[s_3] * (_S76 + (float3(1.0f)  - _S76) * float3((totalW_0 * sl_1->lit_0[s_3])) );

#line 452
                                                s_3 = s_3 + 1U;

#line 452
                                            }

#line 452
                                            diffuse_1 = mix(diffuse_0, diffuse_1, float3((_S19 * fsStrength_0)) );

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
                                    uint shiftTex_0 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                                    float3 _S91 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))));
                                    float hStr_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                                    float _S92 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])));
                                    float _S93 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U])));
                                    float hShift_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U])));
                                    float hShiftScale_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
                                    float hAngle_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 10U])));
                                    float3 _S94 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 13U]))));
                                    float secStr_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 14U])));
                                    float secShift_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 15U])));

                                    bool _S95 = hStr_0 > 0.0f;

#line 505
                                    if(_S95)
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
                                        _S52 = (dot(n_0, n_0)) >= 0.5f;

#line 505
                                    }
                                    else
                                    {

#line 505
                                        _S52 = false;

#line 505
                                    }

#line 505
                                    if(_S52)
                                    {
                                        uint _S96 = 3U * pixel_0;

#line 507
                                        uint _S97 = _S96 + 1U;

#line 507
                                        float3 hitTangent_0 = float3(kernelContext_3->tangents_0[_S96], kernelContext_3->tangents_0[_S97], kernelContext_3->tangents_0[_S96 + 2U]);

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
                                                ambient_0 = _S27;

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
                                                added_1 = _S27;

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
                                            float _S98 = kernelContext_3->uvSdf_0[_S96];

#line 525
                                            float _S99 = kernelContext_3->uvSdf_0[_S97];

#line 525
                                            float3 _S100 = bilinearTex_0(shiftTex_0, _S98 - floor(_S98), _S99 - floor(_S99), kernelContext_3);

#line 525
                                            reflectionKept_1 = (_S100.x - 0.5f) * hShiftScale_0;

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
                                        float3 _S101 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S102 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 533
                                        s_3 = 0U;

#line 533
                                        diffuse_1 = _S26;

                                        for(;;)
                                        {

#line 535
                                            if(s_3 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 535
                                                break;
                                            }
                                            if((slotMask_1 & (1U << s_3)) == 0U)
                                            {

#line 538
                                                s_3 = s_3 + 1U;

#line 535
                                                continue;
                                            }


                                            float3 hv_1 = sl_1->dir_0[s_3] + view_0;
                                            float len2_2 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_1->s_0[s_3])) < 9.99999997475242708e-07f)
                                            {

#line 541
                                                _S61 = true;

#line 541
                                            }
                                            else
                                            {

#line 541
                                                _S61 = len2_2 < 9.99999993922529029e-09f;

#line 541
                                            }

#line 541
                                            if(_S61)
                                            {

#line 542
                                                s_3 = s_3 + 1U;

#line 535
                                                continue;
                                            }

#line 543
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_2)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 545
                                                s_3 = s_3 + 1U;

#line 535
                                                continue;
                                            }

#line 546
                                            if(_S95)
                                            {
                                                float td1_0 = clamp(dot(_S101, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S93 > 0.0f)
                                                {

#line 551
                                                    float _S103 = 0.5f * _S93;

#line 551
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S92 - _S103, _S92 + _S103, x1_0);

#line 551
                                                }
                                                else
                                                {

#line 552
                                                    if(x1_0 <= _S92)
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
                                                specular_2 = diffuse_1 + _S91 * float3((hStr_0 * depthBand_0 * sl_1->lit_0[s_3])) ;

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
                                                float td2_0 = clamp(dot(_S102, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S93 > 0.0f)
                                                {

#line 560
                                                    float _S104 = 0.5f * _S93;

#line 560
                                                    depthBand_0 = 1.0f - smoothstepRust_0(_S92 - _S104, _S92 + _S104, x2_0);

#line 560
                                                }
                                                else
                                                {

#line 561
                                                    if(x2_0 <= _S92)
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
                                                hairSp_0 = specular_2 + _S94 * float3((secStr_0 * depthBand_0 * sl_1->lit_0[s_3])) ;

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
                                            s_3 = s_3 + 1U;

#line 535
                                        }

#line 505
                                    }
                                    else
                                    {

#line 505
                                        diffuse_1 = _S26;

#line 505
                                    }

#line 505
                                    indirect_1 = mix(specular_0, diffuse_1, float3(_S20) );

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
                        float3 _S105 = indirect_1;

#line 192
                        indirect_1 = indirect_0;

#line 192
                        added_1 = _S105;

#line 192
                        reflectionKept_1 = reflectionKept_0;

#line 312
                    }

#line 192
                    float3 _S106 = added_1;

#line 192
                    added_1 = added_0;

#line 192
                    specular_2 = _S106;

#line 243
                }

#line 228
            }

#line 228
            specular_0 = specular_2;

#line 213
        }

#line 209
        uint _S107 = li_0 + 1U;

#line 209
        diffuse_0 = diffuse_1;

#line 209
        li_0 = _S107;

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


#line 82 "shaders/aerion/upsample_stylize.slang"
[[kernel]] void upsample_stylize(uint3 tid_1 [[thread_position_in_grid]], uint device* upParams_1 [[buffer(0)]], texture2d<float, access::sample> lowDirect_1 [[texture(0)]], texture2d<float, access::sample> lowIndirect_1 [[texture(1)]], texture2d<float, access::sample> lowSpec_1 [[texture(2)]], texture2d<float, access::sample> lowEmissive_1 [[texture(3)]], texture2d<uint, access::sample> hiIds_1 [[texture(7)]], float device* outColor_1 [[buffer(12)]], texture2d<float, access::sample> hiGuide_1 [[texture(6)]], texture2d<uint, access::sample> lowIds_1 [[texture(5)]], texture2d<float, access::sample> lowGuide_1 [[texture(4)]], uint device* materialIds_1 [[buffer(5)]], uint device* stylizeParams_1 [[buffer(1)]], uint device* stylizeHeaders_1 [[buffer(6)]], float device* lowLighting_1 [[buffer(2)]], float device* normals_1 [[buffer(3)]], float device* albedoDepth_1 [[buffer(4)]], uint device* ambientSums_1 [[buffer(11)]], uint device* stylizeLayers_1 [[buffer(7)]], float device* stylizeData_1 [[buffer(8)]], uint device* stylizeTexInfo_1 [[buffer(9)]], float device* stylizeTexels_1 [[buffer(10)]], float device* uvSdf_1 [[buffer(15)]], uint device* objectIds_1 [[buffer(13)]], uint device* instances_1 [[buffer(14)]], float device* tangents_1 [[buffer(16)]])
{

#line 82
    thread KernelContext_0 kernelContext_4;

#line 82
    (&kernelContext_4)->upParams_0 = upParams_1;

#line 82
    (&kernelContext_4)->lowDirect_0 = lowDirect_1;

#line 82
    (&kernelContext_4)->lowIndirect_0 = lowIndirect_1;

#line 82
    (&kernelContext_4)->lowSpec_0 = lowSpec_1;

#line 82
    (&kernelContext_4)->lowEmissive_0 = lowEmissive_1;

#line 82
    (&kernelContext_4)->hiIds_0 = hiIds_1;

#line 82
    (&kernelContext_4)->outColor_0 = outColor_1;

#line 82
    (&kernelContext_4)->hiGuide_0 = hiGuide_1;

#line 82
    (&kernelContext_4)->lowIds_0 = lowIds_1;

#line 82
    (&kernelContext_4)->lowGuide_0 = lowGuide_1;

#line 82
    (&kernelContext_4)->materialIds_0 = materialIds_1;

#line 82
    (&kernelContext_4)->stylizeParams_0 = stylizeParams_1;

#line 82
    (&kernelContext_4)->stylizeHeaders_0 = stylizeHeaders_1;

#line 82
    (&kernelContext_4)->lowLighting_0 = lowLighting_1;

#line 82
    (&kernelContext_4)->normals_0 = normals_1;

#line 82
    (&kernelContext_4)->albedoDepth_0 = albedoDepth_1;

#line 82
    (&kernelContext_4)->ambientSums_0 = ambientSums_1;

#line 82
    (&kernelContext_4)->stylizeLayers_0 = stylizeLayers_1;

#line 82
    (&kernelContext_4)->stylizeData_0 = stylizeData_1;

#line 82
    (&kernelContext_4)->stylizeTexInfo_0 = stylizeTexInfo_1;

#line 82
    (&kernelContext_4)->stylizeTexels_0 = stylizeTexels_1;

#line 82
    (&kernelContext_4)->uvSdf_0 = uvSdf_1;

#line 82
    (&kernelContext_4)->objectIds_0 = objectIds_1;

#line 82
    (&kernelContext_4)->instances_0 = instances_1;

#line 82
    (&kernelContext_4)->tangents_0 = tangents_1;

    uint outW_0 = upParams_1[0U];
    uint outH_0 = upParams_1[1U];
    uint _S108 = tid_1.x;

#line 86
    bool _S109;

#line 86
    if(_S108 >= outW_0)
    {

#line 86
        _S109 = true;

#line 86
    }
    else
    {

#line 86
        _S109 = (tid_1.y) >= outH_0;

#line 86
    }

#line 86
    if(_S109)
    {

#line 87
        return;
    }
    uint lowW_0 = (&kernelContext_4)->upParams_0[2U];
    uint lowH_0 = (&kernelContext_4)->upParams_0[3U];
    uint slotMask_2 = (&kernelContext_4)->upParams_0[4U];
    bool hasIndirect_0 = ((&kernelContext_4)->upParams_0[5U] & 1U) != 0U;
    bool hasEmitters_0 = ((&kernelContext_4)->upParams_0[5U] & 2U) != 0U;
    uint _S110 = tid_1.y;

#line 94
    uint hiPx_0 = _S110 * outW_0 + _S108;
    uint2 _S111 = tid_1.xy;

#line 95
    int2 _S112 = int2(_S111);

#line 103
    if(outW_0 == lowW_0)
    {

#line 103
        _S109 = outH_0 == lowH_0;

#line 103
    }
    else
    {

#line 103
        _S109 = false;

#line 103
    }

#line 103
    uint loIdx_0;

#line 103
    float4 sumDir_0;

#line 103
    float4 fDir_0;

#line 103
    float4 fInd_0;

#line 103
    float4 fSpc_0;

#line 103
    float3 em_0;

#line 103
    if(_S109)
    {
        int3 _S113 = int3(_S112, int(0));

#line 105
        float4 _S114 = (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S113)).xy), uint(((_S113)).z)));
        if(hasIndirect_0)
        {

#line 106
            sumDir_0 = (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S113)).xy), uint(((_S113)).z)));

#line 106
        }
        else
        {

#line 106
            sumDir_0 = float4(0.0f) ;

#line 106
        }
        float4 _S115 = (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S113)).xy), uint(((_S113)).z)));
        float3 _S116 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S113)).xy), uint(((_S113)).z))).xyz;

#line 108
        fDir_0 = _S114;

#line 108
        fInd_0 = sumDir_0;

#line 108
        fSpc_0 = _S115;

#line 108
        em_0 = _S116;

#line 108
        loIdx_0 = hiPx_0;

#line 103
    }
    else
    {

#line 113
        int3 _S117 = int3(_S112, int(0));

#line 113
        uint2 hiId_0 = (((&kernelContext_4)->hiIds_0).read(vec<uint,2>(((_S117)).xy), uint(((_S117)).z)).xy);
        uint _S118 = hiId_0.x;

#line 114
        if(_S118 == 0U)
        {

            uint _S119 = _S108 * lowW_0 / outW_0;

#line 117
            int _S120 = int(min(_S119, lowW_0 - 1U));
            uint _S121 = _S110 * lowH_0 / outH_0;
            int3 _S122 = int3(int2(_S120, int(min(_S121, lowH_0 - 1U))), int(0));

#line 119
            float3 skyEm_0 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S122)).xy), uint(((_S122)).z))).xyz;
            uint _S123 = 3U * hiPx_0;

#line 120
            *((&kernelContext_4)->outColor_0+_S123) = skyEm_0.x;
            *((&kernelContext_4)->outColor_0+(_S123 + 1U)) = skyEm_0.y;
            *((&kernelContext_4)->outColor_0+(_S123 + 2U)) = skyEm_0.z;
            return;
        }

        float4 hiG_0 = (((&kernelContext_4)->hiGuide_0).read(vec<uint,2>(((_S117)).xy), uint(((_S117)).z)));
        float3 _S124 = hiG_0.xyz;
        float hiZ_0 = hiG_0.w;


        float _S125 = (float(_S108) + 0.5f) * float(lowW_0) / float(outW_0) - 0.5f;
        float _S126 = (float(_S110) + 0.5f) * float(lowH_0) / float(outH_0) - 0.5f;
        int x0_1 = int(floor(_S125));
        int y0_1 = int(floor(_S126));
        float fx_0 = saturate(_S125 - float(x0_1));
        float fy_0 = saturate(_S126 - float(y0_1));


        float _S127 = 1.0f - fx_0;

#line 139
        float _S128 = 1.0f - fy_0;

#line 138
        array<float, int(4)> _S129 = { { _S127 * _S128, fx_0 * _S128, _S127 * fy_0, fx_0 * fy_0 } };

#line 144
        array<int2, int(4)> _S130 = { { int2(int(0), int(0)), int2(int(1), int(0)), int2(int(0), int(1)), int2(int(1), int(1)) } };

        float4 _S131 = float4(0.0f) ;


        float3 _S132 = float3(0.0f) ;



        int _S133 = int(lowW_0) - int(1);
        int _S134 = int(lowH_0) - int(1);

#line 152
        int2 _S135 = int2(clamp(int(round(_S125)), int(0), _S133), clamp(int(round(_S126)), int(0), _S134));

#line 158
        float _S136 = 1.4426950216293335f / max(0.05000000074505806f * hiZ_0, 0.0010000000474974513f);
        float _S137 = 1.0f / max(hiZ_0, 1.0f);

#line 159
        float bestScore_0 = -1.0f;

#line 159
        int2 bestCoord_0 = _S135;

#line 159
        loIdx_0 = 0U;

#line 159
        float wSum_0 = 0.0f;

#line 159
        sumDir_0 = _S131;

#line 159
        float4 sumInd_1 = _S131;

#line 159
        float4 sumSpc_0 = _S131;

#line 159
        float3 sumEm_0 = _S132;

        for(;;)
        {

#line 161
            if(loIdx_0 < 4U)
            {
            }
            else
            {

#line 161
                break;
            }


            int2 lc_0 = int2(clamp(x0_1 + _S130[loIdx_0].x, int(0), _S133), clamp(y0_1 + _S130[loIdx_0].y, int(0), _S134));
            int3 _S138 = int3(lc_0, int(0));

#line 166
            uint2 loId_0 = (((&kernelContext_4)->lowIds_0).read(vec<uint,2>(((_S138)).xy), uint(((_S138)).z)).xy);
            float4 loG_0 = (((&kernelContext_4)->lowGuide_0).read(vec<uint,2>(((_S138)).xy), uint(((_S138)).z)));
            float _S139 = max(dot(_S124, loG_0.xyz), 0.0f);


            bool _S140 = (loId_0.x) == _S118;

#line 171
            if(_S140)
            {

#line 171
                _S109 = (loId_0.y) == (hiId_0.y);

#line 171
            }
            else
            {

#line 171
                _S109 = false;

#line 171
            }

#line 171
            float wt_0;

#line 171
            if(_S109)
            {
                float nd2_0 = _S139 * _S139;
                float nd4_0 = nd2_0 * nd2_0;
                float nd8_0 = nd4_0 * nd4_0;
                float nd16_0 = nd8_0 * nd8_0;

#line 176
                wt_0 = _S129[loIdx_0] * (nd16_0 * nd16_0) * exp2(- abs(hiZ_0 - loG_0.w) * _S136);

#line 171
            }
            else
            {

#line 171
                wt_0 = 0.0f;

#line 171
            }

#line 181
            if(wt_0 > 9.99999997475242708e-07f)
            {
                float wSum_1 = wSum_0 + wt_0;
                float4 sumDir_1 = sumDir_0 + float4(wt_0)  * (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S138)).xy), uint(((_S138)).z)));
                if(hasIndirect_0)
                {

#line 185
                    fDir_0 = sumInd_1 + float4(wt_0)  * (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S138)).xy), uint(((_S138)).z)));

#line 185
                }
                else
                {

#line 185
                    fDir_0 = sumInd_1;

#line 185
                }

                float4 sumSpc_1 = sumSpc_0 + float4(wt_0)  * (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S138)).xy), uint(((_S138)).z)));
                if(hasEmitters_0)
                {

#line 188
                    em_0 = sumEm_0 + float3(wt_0)  * (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S138)).xy), uint(((_S138)).z))).xyz;

#line 188
                }
                else
                {

#line 188
                    em_0 = sumEm_0;

#line 188
                }

#line 188
                wSum_0 = wSum_1;

#line 188
                sumDir_0 = sumDir_1;

#line 188
                sumInd_1 = fDir_0;

#line 188
                sumSpc_0 = sumSpc_1;

#line 188
                sumEm_0 = em_0;

#line 181
            }

#line 181
            float _S141;

#line 192
            if(_S140)
            {

#line 192
                _S141 = 2.0f;

#line 192
            }
            else
            {

#line 192
                _S141 = 0.0f;

#line 192
            }

#line 192
            float _S142;
            if((loId_0.y) == (hiId_0.y))
            {

#line 193
                _S142 = 1.0f;

#line 193
            }
            else
            {

#line 193
                _S142 = 0.0f;

#line 193
            }

            float score_0 = _S141 + _S142 + _S139 * 0.5f - abs(hiZ_0 - loG_0.w) * _S137;
            if(score_0 > bestScore_0)
            {

#line 196
                bestScore_0 = score_0;

#line 196
                bestCoord_0 = lc_0;

#line 196
            }

#line 161
            loIdx_0 = loIdx_0 + 1U;

#line 161
        }

#line 203
        if(wSum_0 > 9.9999997473787516e-06f)
        {
            float invW_0 = 1.0f / wSum_0;

#line 205
            float4 _S143 = float4(invW_0) ;
            float4 _S144 = sumDir_0 * _S143;
            if(hasIndirect_0)
            {

#line 207
                sumDir_0 = sumInd_1 * _S143;

#line 207
            }
            else
            {

#line 207
                sumDir_0 = _S131;

#line 207
            }
            float4 _S145 = sumSpc_0 * _S143;
            float3 _S146 = sumEm_0 * float3(invW_0) ;

#line 209
            fDir_0 = _S144;

#line 209
            fInd_0 = sumDir_0;

#line 209
            fSpc_0 = _S145;

#line 209
            em_0 = _S146;

#line 203
        }
        else
        {

#line 213
            int3 _S147 = int3(bestCoord_0, int(0));

#line 213
            float4 _S148 = (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S147)).xy), uint(((_S147)).z)));
            if(hasIndirect_0)
            {

#line 214
                sumDir_0 = (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S147)).xy), uint(((_S147)).z)));

#line 214
            }
            else
            {

#line 214
                sumDir_0 = _S131;

#line 214
            }
            float4 _S149 = (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S147)).xy), uint(((_S147)).z)));
            if(hasEmitters_0)
            {

#line 216
                sumEm_0 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S147)).xy), uint(((_S147)).z))).xyz;

#line 216
            }
            else
            {

#line 216
                sumEm_0 = _S132;

#line 216
            }

#line 216
            fDir_0 = _S148;

#line 216
            fInd_0 = sumDir_0;

#line 216
            fSpc_0 = _S149;

#line 216
            em_0 = sumEm_0;

#line 203
        }

#line 203
        loIdx_0 = uint(bestCoord_0.y) * lowW_0 + uint(bestCoord_0.x);

#line 103
    }

#line 221
    uint matId_1 = (&kernelContext_4)->materialIds_0[hiPx_0];
    if(matId_1 == 0U)
    {

#line 222
        _S109 = true;

#line 222
    }
    else
    {

#line 222
        _S109 = matId_1 > ((&kernelContext_4)->stylizeParams_0)[21U];

#line 222
    }

#line 222
    if(_S109)
    {
        float3 tot_0 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + em_0;
        uint _S150 = 3U * hiPx_0;

#line 225
        *((&kernelContext_4)->outColor_0+_S150) = tot_0.x;
        *((&kernelContext_4)->outColor_0+(_S150 + 1U)) = tot_0.y;
        *((&kernelContext_4)->outColor_0+(_S150 + 2U)) = tot_0.z;
        return;
    }


    uint layerFlags_1 = (&kernelContext_4)->stylizeHeaders_0[(matId_1 - 1U) * 20U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 tot_1 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + em_0;
        uint _S151 = 3U * hiPx_0;

#line 236
        *((&kernelContext_4)->outColor_0+_S151) = tot_1.x;
        *((&kernelContext_4)->outColor_0+(_S151 + 1U)) = tot_1.y;
        *((&kernelContext_4)->outColor_0+(_S151 + 2U)) = tot_1.z;
        return;
    }

    thread StySlots_0 sl_2;
    if((layerFlags_1 & 1U) != 0U)
    {

#line 243
        loadLowSlots_0(loIdx_0 * 89U, fDir_0.w, slotMask_2, &sl_2, &kernelContext_4);

#line 243
    }
    else
    {

#line 243
        uint s_5 = 0U;

#line 249
        for(;;)
        {

#line 249
            if(s_5 < 4U)
            {
            }
            else
            {

#line 249
                break;
            }
            float3 _S152 = float3(0.0f) ;

#line 251
            (&sl_2)->u_0[s_5] = _S152;
            (&sl_2)->resp_0[s_5] = 0.0f;
            (&sl_2)->s_0[s_5] = _S152;
            (&sl_2)->dir_0[s_5] = _S152;
            (&sl_2)->lit_0[s_5] = 0.0f;

#line 249
            s_5 = s_5 + 1U;

#line 249
        }

#line 243
    }

#line 261
    float3 _S153 = fDir_0.xyz;

#line 261
    float3 _S154 = fInd_0.xyz;

#line 261
    float3 _S155 = fSpc_0.xyz;

#line 261
    float3 _S156 = float3(0.0f) ;

#line 261
    thread StySlots_0 _S157 = sl_2;

#line 261
    float3 _S158 = evalStylizePixel_0(_S111, outW_0, outH_0, hiPx_0, matId_1, layerFlags_1, slotMask_2, _S153, _S154, _S155, _S156, em_0, &_S157, &kernelContext_4);
    uint _S159 = 3U * hiPx_0;

#line 262
    *((&kernelContext_4)->outColor_0+_S159) = _S158.x;
    *((&kernelContext_4)->outColor_0+(_S159 + 1U)) = _S158.y;
    *((&kernelContext_4)->outColor_0+(_S159 + 2U)) = _S158.z;
    return;
}

