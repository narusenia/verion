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


#line 110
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


#line 38 "shaders/include/stylize_core.slang"
float smoothstepRust_0(float e0_0, float e1_0, float x_1)
{
    float t_0 = clamp((x_1 - e0_0) / (e1_0 - e0_0), 0.0f, 1.0f);
    return t_0 * t_0 * (3.0f - 2.0f * t_0);
}


#line 69
float3 rampColor_0(float feather_0, float lightWrap_0, uint count_0, uint dataOff_0, float response_0, KernelContext_0 thread* kernelContext_1)
{
    float _S4 = clamp((response_0 + lightWrap_0) / (1.0f + lightWrap_0), 0.0f, 1.0f);
    uint palOff_0 = dataOff_0 + count_0;

#line 72
    float3 col_0 = float3(kernelContext_1->stylizeData_0[palOff_0], kernelContext_1->stylizeData_0[palOff_0 + 1U], kernelContext_1->stylizeData_0[palOff_0 + 2U]);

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
        float t_1 = kernelContext_1->stylizeData_0[dataOff_0 + i_0];
        uint _S5 = i_0 + 1U;

#line 77
        uint po_0 = palOff_0 + _S5 * 3U;
        float3 nextCol_0 = float3(kernelContext_1->stylizeData_0[po_0], kernelContext_1->stylizeData_0[po_0 + 1U], kernelContext_1->stylizeData_0[po_0 + 2U]);

#line 78
        float w_0;
        if(feather_0 > 0.0f)
        {

#line 79
            float _S6 = 0.5f * feather_0;

#line 79
            w_0 = smoothstepRust_0(t_1 - _S6, t_1 + _S6, _S4);

#line 79
        }
        else
        {

#line 79
            if(_S4 >= t_1)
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
        float3 _S7 = col_0 + (nextCol_0 - col_0) * float3(w_0) ;

#line 74
        col_0 = _S7;

#line 74
        i_0 = _S5;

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
    float _S8 = c_1.x;

#line 46
    float _S9 = c_1.y;

#line 46
    float _S10 = c_1.z;

#line 46
    float _S11 = max(_S8, max(_S9, _S10));
    if(_S11 <= 0.0f)
    {

#line 48
        return c_1;
    }
    float chroma_0 = _S11 - min(_S8, min(_S9, _S10));
    float s_2 = chroma_0 / _S11;

#line 51
    float h_0;

    if(chroma_0 > 0.0f)
    {
        if(_S11 == _S8)
        {

#line 55
            h_0 = fmod6_0((_S9 - _S10) / chroma_0);

#line 55
        }
        else
        {

#line 57
            if(_S11 == _S9)
            {

#line 57
                h_0 = (_S10 - _S8) / chroma_0 + 2.0f;

#line 57
            }
            else
            {

#line 57
                h_0 = (_S8 - _S9) / chroma_0 + 4.0f;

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
    return float3((_S11 * value_0))  * (float3(1.0f)  - float3(min(s_2 * saturation_0, 1.0f))  * clamp(min(k_0, float3(4.0f)  - k_0), float3(0.0f) , float3(1.0f) ));
}


#line 85
float3 bilinearTex_0(uint texSlot_0, float u_1, float v_0, KernelContext_0 thread* kernelContext_2)
{
    uint ti_0 = (texSlot_0 - 1U) * 3U;
    uint off_0 = kernelContext_2->stylizeTexInfo_0[ti_0];
    uint w_1 = kernelContext_2->stylizeTexInfo_0[ti_0 + 1U];
    uint h_2 = kernelContext_2->stylizeTexInfo_0[ti_0 + 2U];
    uint _S12 = w_1 - 1U;

#line 91
    float x_3 = clamp(u_1 * float(w_1) - 0.5f, 0.0f, float(_S12));
    uint _S13 = h_2 - 1U;

#line 92
    float y_0 = clamp(v_0 * float(h_2) - 0.5f, 0.0f, float(_S13));
    uint x0_0 = uint(x_3);
    uint y0_0 = uint(y_0);
    uint _S14 = min(x0_0 + 1U, _S12);



    uint _S15 = off_0 + y0_0 * w_1;

#line 99
    uint o00_0 = 3U * (_S15 + x0_0);
    uint o10_0 = 3U * (_S15 + _S14);
    uint _S16 = off_0 + min(y0_0 + 1U, _S13) * w_1;

#line 101
    uint o01_0 = 3U * (_S16 + x0_0);
    uint o11_0 = 3U * (_S16 + _S14);

#line 107
    float3 _S17 = float3((x_3 - float(x0_0))) ;

#line 107
    return mix(mix(float3(kernelContext_2->stylizeTexels_0[o00_0], kernelContext_2->stylizeTexels_0[o00_0 + 1U], kernelContext_2->stylizeTexels_0[o00_0 + 2U]), float3(kernelContext_2->stylizeTexels_0[o10_0], kernelContext_2->stylizeTexels_0[o10_0 + 1U], kernelContext_2->stylizeTexels_0[o10_0 + 2U]), _S17), mix(float3(kernelContext_2->stylizeTexels_0[o01_0], kernelContext_2->stylizeTexels_0[o01_0 + 1U], kernelContext_2->stylizeTexels_0[o01_0 + 2U]), float3(kernelContext_2->stylizeTexels_0[o11_0], kernelContext_2->stylizeTexels_0[o11_0 + 1U], kernelContext_2->stylizeTexels_0[o11_0 + 2U]), _S17), float3((y_0 - float(y0_0))) );
}


#line 119
float3 evalStylizePixel_0(uint2 tid_0, uint w_2, uint h_3, uint pixel_0, uint matId_0, uint layerFlags_0, uint slotMask_1, float3 directDiffuse_0, float3 indirectDiffuse_0, float3 physSpecular_0, float3 transmission_0, float3 emission_0, const StySlots_0 thread* sl_1, KernelContext_0 thread* kernelContext_3)
{

#line 134
    uint _S18 = matId_0 - 1U;

#line 134
    uint ho_0 = _S18 * 28U;
    float _S19 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0])));
    float _S20 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 1U])));
    float hGi_0 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 2U])));
    float _S21 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 3U])));
    float hRefl_0 = (as_type<float>((kernelContext_3->stylizeHeaders_0[ho_0 + 5U])));
    uint _S22 = kernelContext_3->stylizeHeaders_0[ho_0 + 6U];
    uint _S23 = kernelContext_3->stylizeHeaders_0[ho_0 + 7U];

#line 141
    float3 n_0;


    if((layerFlags_0 & 8U) != 0U)
    {

#line 144
        uint _S24 = 3U * pixel_0;

#line 144
        n_0 = float3(kernelContext_3->normals_0[_S24], kernelContext_3->normals_0[_S24 + 1U], kernelContext_3->normals_0[_S24 + 2U]);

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
        uint _S25 = 4U * pixel_0;

#line 147
        albedo_0 = float3(kernelContext_3->albedoDepth_0[_S25], kernelContext_3->albedoDepth_0[_S25 + 1U], kernelContext_3->albedoDepth_0[_S25 + 2U]);

#line 147
    }
    else
    {

#line 147
        albedo_0 = float3(0.0f) ;

#line 147
    }


    float3 _S26 = float3(0.0f) ;
    float3 _S27 = float3(1.0f, 0.0f, 0.0f);
    float2 _S28 = float2(0.0f) ;

#line 152
    float3 view_0;

#line 152
    float3 camRight_0;

#line 152
    float2 normalView_0;
    if((layerFlags_0 & 2U) != 0U)
    {
        float tFov_0 = (as_type<float>((kernelContext_3->stylizeParams_0[4U])));
        float _S29 = float(w_2);

#line 156
        float _S30 = float(h_3);
        float3 dv_0 = float3((2.0f * (float(tid_0.x) + 0.5f) / _S29 - 1.0f + (as_type<float>((kernelContext_3->stylizeParams_0[5U])))) * (_S29 / _S30) * tFov_0, (1.0f - 2.0f * (float(tid_0.y) + 0.5f) / _S30 + (as_type<float>((kernelContext_3->stylizeParams_0[6U])))) * tFov_0, -1.0f);

#line 163
        float _S31 = (as_type<float>((kernelContext_3->stylizeParams_0[7U])));

#line 163
        float _S32 = (as_type<float>((kernelContext_3->stylizeParams_0[8U])));
        float _S33 = (as_type<float>((kernelContext_3->stylizeParams_0[10U])));

#line 164
        float _S34 = (as_type<float>((kernelContext_3->stylizeParams_0[11U])));
        float _S35 = (as_type<float>((kernelContext_3->stylizeParams_0[13U])));

#line 165
        float _S36 = (as_type<float>((kernelContext_3->stylizeParams_0[14U])));

        float3 camRight_1 = float3(_S31, _S33, _S35);

        float2 _S37 = float2(dot(n_0, camRight_1), dot(n_0, float3(_S32, _S34, _S36)));

#line 169
        view_0 = - float3(dot(float3(_S31, _S32, (as_type<float>((kernelContext_3->stylizeParams_0[9U])))), dv_0), dot(float3(_S33, _S34, (as_type<float>((kernelContext_3->stylizeParams_0[12U])))), dv_0), dot(float3(_S35, _S36, (as_type<float>((kernelContext_3->stylizeParams_0[15U])))), dv_0)) * float3(rsqrt(dot(dv_0, dv_0))) ;

#line 169
        normalView_0 = _S37;

#line 169
        camRight_0 = camRight_1;

#line 153
    }
    else
    {

#line 153
        view_0 = _S26;

#line 153
        normalView_0 = _S28;

#line 153
        camRight_0 = _S27;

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
        uint _S38 = kernelContext_3->stylizeParams_0[21U];

#line 175
        li_0 = 0U;

#line 175
        ambient_0 = _S26;

#line 175
        reflections_0 = _S26;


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
            uint ab_0 = (li_0 * _S38 + _S18) * 6U;
            float3 sumInd_0 = ambient_0 + float3((as_type<float>((kernelContext_3->ambientSums_0[ab_0]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 1U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 2U]))));
            float3 sumAlb_0 = reflections_0 + float3((as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 3U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 4U]))), (as_type<float>((kernelContext_3->ambientSums_0[ab_0 + 5U]))));

#line 178
            li_0 = li_0 + 1U;

#line 178
            ambient_0 = sumInd_0;

#line 178
            reflections_0 = sumAlb_0;

#line 178
        }

#line 185
        float _S39 = reflections_0.x;

#line 185
        if(_S39 > 9.99999997475242708e-07f)
        {

#line 185
            reflectionKept_0 = ambient_0.x / _S39;

#line 185
        }
        else
        {

#line 185
            reflectionKept_0 = 0.0f;

#line 185
        }
        float _S40 = reflections_0.y;

#line 186
        if(_S40 > 9.99999997475242708e-07f)
        {

#line 186
            reflectionKept_1 = ambient_0.y / _S40;

#line 186
        }
        else
        {

#line 186
            reflectionKept_1 = 0.0f;

#line 186
        }
        float _S41 = reflections_0.z;

#line 187
        if(_S41 > 9.99999997475242708e-07f)
        {

#line 187
            totalW_0 = ambient_0.z / _S41;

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
        ambient_0 = _S26;

#line 173
    }

#line 192
    float3 _S42 = mix(indirectDiffuse_0, albedo_0 * ambient_0, float3(hGi_0) );

#line 192
    float3 specular_0;


    if((layerFlags_0 & 4U) != 0U)
    {

#line 195
        li_0 = 0U;

#line 195
        reflections_0 = _S26;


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
            if((slotMask_1 & (1U << li_0)) == 0U)
            {

#line 201
                li_0 = li_0 + 1U;

#line 198
                continue;
            }

#line 198
            reflections_0 = reflections_0 + sl_1->s_0[li_0] * float3((max(dot(n_0, sl_1->dir_0[li_0]), 0.0f) * sl_1->lit_0[li_0])) ;

#line 198
            li_0 = li_0 + 1U;

#line 198
        }

#line 204
        float3 specular_1 = clamp(reflections_0, _S26, max(physSpecular_0, _S26));

#line 204
        reflections_0 = physSpecular_0 - specular_1;

#line 204
        specular_0 = specular_1;

#line 195
    }
    else
    {

#line 195
        reflections_0 = _S26;

#line 195
        specular_0 = physSpecular_0;

#line 195
    }

#line 207
    float _S43 = 1.0f - hRefl_0;

#line 207
    float3 diffuse_0 = directDiffuse_0;

#line 207
    li_0 = 0U;

#line 207
    float3 indirect_0 = _S42;

#line 207
    float3 added_0 = _S26;

#line 207
    reflectionKept_0 = _S43;


    for(;;)
    {

#line 210
        if(li_0 < _S23)
        {
        }
        else
        {

#line 210
            break;
        }
        uint lo2_0 = (_S22 + li_0) * 16U;
        uint kind_0 = kernelContext_3->stylizeLayers_0[lo2_0];

#line 213
        float3 diffuse_1;

#line 213
        float3 indirect_1;

#line 213
        float3 added_1;

#line 213
        uint s_3;
        if(kind_0 == 0U)
        {
            float _S44 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U])));
            float _S45 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U])));
            uint _S46 = kernelContext_3->stylizeLayers_0[lo2_0 + 3U];
            uint _S47 = kernelContext_3->stylizeLayers_0[lo2_0 + 4U];

#line 219
            s_3 = 0U;

#line 219
            diffuse_1 = _S26;

            for(;;)
            {

#line 221
                if(s_3 < 4U)
                {
                }
                else
                {

#line 221
                    break;
                }
                if((slotMask_1 & (1U << s_3)) == 0U)
                {

#line 224
                    s_3 = s_3 + 1U;

#line 221
                    continue;
                }

#line 221
                float3 _S48 = sl_1->u_0[s_3];

#line 221
                float3 _S49 = rampColor_0(_S44, _S45, _S46, _S47, sl_1->resp_0[s_3], kernelContext_3);

#line 221
                diffuse_1 = diffuse_1 + _S48 * _S49;

#line 221
                s_3 = s_3 + 1U;

#line 221
            }

#line 221
            diffuse_1 = mix(diffuse_0, diffuse_1, float3(_S19) );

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
                s_3 = 0U;

#line 229
                diffuse_1 = _S26;


                for(;;)
                {

#line 232
                    if(s_3 < 4U)
                    {
                    }
                    else
                    {

#line 232
                        break;
                    }
                    if((slotMask_1 & (1U << s_3)) != 0U)
                    {

#line 234
                        diffuse_1 = diffuse_1 + sl_1->u_0[s_3];

#line 234
                    }

#line 232
                    s_3 = s_3 + 1U;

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


                float3 _S50 = float3((reflectionKept_1 * _S21)) ;
                float3 _S51 = mix(indirect_0, gradeColor_0(indirect_0, (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])))), _S50);

#line 242
                diffuse_1 = mix(diffuse_0, gradeColor_0(diffuse_0, (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])))), _S50);

#line 242
                indirect_1 = _S51;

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
                    float3 rimCol_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 1U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))));
                    float rimWidth_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U])));
                    float rimFeather_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                    float _S52 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])));
                    float rimStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U])));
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
                            float _S53 = 0.5f * rimFeather_0;

#line 255
                            reflectionKept_1 = smoothstepRust_0(edge_0 - _S53, edge_0 + _S53, x_4);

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
                        s_3 = 0U;

#line 255
                        totalW_0 = 0.0f;

                        for(;;)
                        {

#line 257
                            if(s_3 < 4U)
                            {
                            }
                            else
                            {

#line 257
                                break;
                            }
                            if((slotMask_1 & (1U << s_3)) != 0U)
                            {

#line 259
                                totalW_0 = totalW_0 + (styLum_0(sl_1->u_0[s_3]) + styLum_0(sl_1->s_0[s_3]));

#line 259
                            }

#line 257
                            s_3 = s_3 + 1U;

#line 257
                        }

#line 262
                        if(totalW_0 > 0.0f)
                        {

#line 262
                            uint s_4 = 0U;

#line 262
                            lit_1 = 0.0f;


                            for(;;)
                            {

#line 265
                                if(s_4 < 4U)
                                {
                                }
                                else
                                {

#line 265
                                    break;
                                }
                                if((slotMask_1 & (1U << s_4)) == 0U)
                                {

#line 268
                                    s_4 = s_4 + 1U;

#line 265
                                    continue;
                                }

#line 265
                                lit_1 = lit_1 + (styLum_0(sl_1->u_0[s_4]) + styLum_0(sl_1->s_0[s_4])) / totalW_0 * (1.0f + (clamp(dot(n_0, sl_1->dir_0[s_4]), 0.0f, 1.0f) - 1.0f) * _S52) * sl_1->lit_0[s_4];

#line 265
                                s_4 = s_4 + 1U;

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
                    float3 _S54 = diffuse_1;

#line 208
                    diffuse_1 = diffuse_0;

#line 208
                    indirect_1 = indirect_0;

#line 208
                    added_1 = _S54;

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
                        uint texSlot_1 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                        if(texSlot_1 > 0U)
                        {
                            float mcStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U])));
                            float mcAlbedo_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])));

#line 284
                            float3 _S55 = bilinearTex_0(texSlot_1, 0.5f + 0.5f * normalView_0.x, 0.5f - 0.5f * normalView_0.y, kernelContext_3);

#line 284
                            float3 _S56 = float3(1.0f) ;



                            float _S57 = 1.0f - mcStrength_0;

#line 288
                            float3 _S58 = float3(_S57) ;

#line 288
                            float3 indirect_2 = indirect_0 * _S58;
                            float3 specular_3 = specular_0 * _S58;
                            float reflectionKept_2 = reflectionKept_0 * _S57;

#line 290
                            diffuse_1 = mix(diffuse_0, _S55 * (_S56 + (albedo_0 - _S56) * float3(mcAlbedo_0) ), float3(mcStrength_0) );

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
                        bool _S59;

#line 278
                        bool _S60;

#line 278
                        bool rightSide_0;

#line 293
                        if(kind_0 == 4U)
                        {
                            uint _S61 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                            uint _S62 = kernelContext_3->stylizeLayers_0[lo2_0 + 2U];
                            float angle_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U])));
                            float _S63 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U])));
                            float _S64 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                            float3 spCol_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U]))));
                            float spStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
                            uint _S65 = kernelContext_3->stylizeLayers_0[lo2_0 + 10U];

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
                                    diffuse_1 = _S27;

#line 306
                                }
                                float3 tx_0 = diffuse_1 - n_0 * float3(dot(diffuse_1, n_0)) ;
                                if((dot(tx_0, tx_0)) < 9.99999993922529029e-09f)
                                {
                                    if((abs(n_0.x)) < 0.89999997615814209f)
                                    {

#line 310
                                        indirect_1 = _S27;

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
                                float3 _S66 = cross(n_0, tx_1);
                                float rad_0 = radians_0(angle_0);
                                float _S67 = sin(rad_0);
                                float _S68 = cos(rad_0);

#line 317
                                s_3 = 0U;

#line 317
                                added_1 = _S26;

                                for(;;)
                                {

#line 319
                                    if(s_3 < 4U)
                                    {
                                    }
                                    else
                                    {

#line 319
                                        break;
                                    }
                                    if((slotMask_1 & (1U << s_3)) == 0U)
                                    {

#line 322
                                        s_3 = s_3 + 1U;

#line 319
                                        continue;
                                    }


                                    float3 hv_0 = sl_1->dir_0[s_3] + view_0;
                                    float len2_0 = dot(hv_0, hv_0);
                                    if((styLum_0(sl_1->s_0[s_3])) < 9.99999997475242708e-07f)
                                    {

#line 325
                                        _S59 = true;

#line 325
                                    }
                                    else
                                    {

#line 325
                                        _S59 = len2_0 < 9.99999993922529029e-09f;

#line 325
                                    }

#line 325
                                    if(_S59)
                                    {

#line 326
                                        s_3 = s_3 + 1U;

#line 319
                                        continue;
                                    }

#line 327
                                    float3 hn_0 = hv_0 * float3(rsqrt(len2_0)) ;
                                    float nDotH_0 = dot(n_0, hn_0);
                                    if(nDotH_0 <= 0.0f)
                                    {

#line 330
                                        s_3 = s_3 + 1U;

#line 319
                                        continue;
                                    }

#line 331
                                    float ox_0 = dot(hn_0, tx_1);
                                    float oy_0 = dot(hn_0, _S66);
                                    if(_S61 == 2U)
                                    {
                                        if(_S62 == 0U)
                                        {

#line 336
                                            s_3 = s_3 + 1U;

#line 319
                                            continue;
                                        }

#line 339
                                        float _S69 = max(sqrt(2.0f * _S63), 9.9999997473787516e-05f);
                                        float u_2 = 0.5f + 0.5f * (_S68 * ox_0 + _S67 * oy_0) / _S69;
                                        float v_1 = 0.5f - 0.5f * (- _S67 * ox_0 + _S68 * oy_0) / _S69;
                                        if(u_2 < 0.0f)
                                        {

#line 342
                                            _S60 = true;

#line 342
                                        }
                                        else
                                        {

#line 342
                                            _S60 = u_2 > 1.0f;

#line 342
                                        }

#line 342
                                        if(_S60)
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
                                        bool _S70;

#line 342
                                        if(rightSide_0)
                                        {

#line 342
                                            _S70 = true;

#line 342
                                        }
                                        else
                                        {

#line 342
                                            _S70 = v_1 > 1.0f;

#line 342
                                        }

#line 342
                                        if(_S70)
                                        {

#line 343
                                            s_3 = s_3 + 1U;

#line 319
                                            continue;
                                        }

#line 319
                                        float3 _S71 = bilinearTex_0(_S62, u_2, v_1, kernelContext_3);

#line 319
                                        added_1 = added_1 + _S71 * float3(sl_1->lit_0[s_3]) ;

#line 345
                                        s_3 = s_3 + 1U;

#line 319
                                        continue;
                                    }

#line 348
                                    if(_S61 == 0U)
                                    {

#line 348
                                        reflectionKept_1 = 1.0f - nDotH_0;

#line 348
                                    }
                                    else
                                    {



                                        float stretch_0 = (as_type<float>((_S62)));
                                        float a_0 = _S68 * ox_0 + _S67 * oy_0;
                                        float b_0 = - _S67 * ox_0 + _S68 * oy_0;

#line 356
                                        reflectionKept_1 = 0.5f * (a_0 / stretch_0 * (a_0 / stretch_0) + b_0 * b_0);

#line 348
                                    }

#line 360
                                    if(_S65 != 0U)
                                    {
                                        if(_S63 > 0.0f)
                                        {

#line 362
                                            totalW_0 = clamp(1.0f - reflectionKept_1 / _S63, 0.0f, 1.0f);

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
                                        float3 _S72 = rampColor_0((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U]))), kernelContext_3->stylizeLayers_0[lo2_0 + 13U], kernelContext_3->stylizeLayers_0[lo2_0 + 14U], totalW_0, kernelContext_3);

#line 362
                                        specular_2 = _S72;

#line 360
                                    }
                                    else
                                    {


                                        if(_S64 > 0.0f)
                                        {
                                            float _S73 = 0.5f * _S64;

#line 367
                                            specular_2 = float3((1.0f - smoothstepRust_0(_S63 - _S73, _S63 + _S73, reflectionKept_1))) ;

#line 365
                                        }
                                        else
                                        {



                                            if(reflectionKept_1 <= _S63)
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
                                    added_1 = added_1 + specular_2 * float3(sl_1->lit_0[s_3]) ;

#line 319
                                    s_3 = s_3 + 1U;

#line 319
                                }

#line 319
                                diffuse_1 = spCol_0 * float3(spStrength_0)  * added_1;

#line 304
                            }
                            else
                            {

#line 304
                                diffuse_1 = _S26;

#line 304
                            }

#line 377
                            float3 _S74 = mix(specular_0, diffuse_1, float3(_S20) );

#line 377
                            diffuse_1 = diffuse_0;

#line 377
                            indirect_1 = indirect_0;

#line 377
                            added_1 = _S74;

#line 293
                        }
                        else
                        {

#line 379
                            if(kind_0 == 5U)
                            {
                                uint texSlot_2 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                                float3 fwdLoc_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))));
                                float3 rgtLoc_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U]))));
                                float3 _S75 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 10U]))));
                                float _S76 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U])));
                                float _S77 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U])));
                                float fsStrength_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 13U])));
                                bool _S78 = kernelContext_3->stylizeLayers_0[lo2_0 + 14U] != 0U;
                                uint _S79 = 3U * pixel_0;

#line 389
                                float _S80 = kernelContext_3->uvSdf_0[_S79];

#line 389
                                float _S81 = kernelContext_3->uvSdf_0[_S79 + 1U];
                                float hitFaceSdf_0 = kernelContext_3->uvSdf_0[_S79 + 2U];
                                bool _S82 = texSlot_2 > 0U;

#line 391
                                if(_S82)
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
                                    _S59 = (dot(n_0, n_0)) >= 0.5f;

#line 392
                                }
                                else
                                {

#line 392
                                    _S59 = false;

#line 392
                                }

#line 392
                                if(_S59)
                                {

#line 392
                                    _S60 = hasInput_0;

#line 392
                                }
                                else
                                {

#line 392
                                    _S60 = false;

#line 392
                                }

#line 392
                                if(_S60)
                                {
                                    uint objId_0 = kernelContext_3->objectIds_0[pixel_0];


                                    if(objId_0 > 0U)
                                    {
                                        uint ib_0 = (objId_0 - 1U) * 16U + 4U;
                                        float3 m0_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 1U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 2U]))));
                                        float3 m1_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0 + 4U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 5U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 6U]))));
                                        float3 m2_0 = float3((as_type<float>((kernelContext_3->instances_0[ib_0 + 8U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 9U]))), (as_type<float>((kernelContext_3->instances_0[ib_0 + 10U]))));

                                        float3 _S83 = float3(dot(m0_0, rgtLoc_0), dot(m1_0, rgtLoc_0), dot(m2_0, rgtLoc_0));

#line 404
                                        diffuse_1 = float3(dot(m0_0, fwdLoc_0), dot(m1_0, fwdLoc_0), dot(m2_0, fwdLoc_0));

#line 404
                                        indirect_1 = _S83;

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
                                            float3 _S84 = wr1_0 * float3(rsqrt(wrLen2_0)) ;
                                            float _S85 = _S80 - floor(_S80);
                                            float _S86 = _S81 - floor(_S81);

#line 416
                                            s_3 = 0U;

#line 416
                                            added_1 = _S26;

                                            for(;;)
                                            {

#line 418
                                                if(s_3 < 4U)
                                                {
                                                }
                                                else
                                                {

#line 418
                                                    break;
                                                }
                                                if((slotMask_1 & (1U << s_3)) == 0U)
                                                {

#line 421
                                                    s_3 = s_3 + 1U;

#line 418
                                                    continue;
                                                }

#line 418
                                                float3 _S87 = sl_1->dir_0[s_3];

#line 423
                                                if((dot(sl_1->dir_0[s_3], sl_1->dir_0[s_3])) < 9.99999997475242708e-07f)
                                                {

#line 423
                                                    added_1 = added_1 + sl_1->u_0[s_3] * float3(sl_1->resp_0[s_3]) ;


                                                    s_3 = s_3 + 1U;

#line 418
                                                    continue;
                                                }

#line 428
                                                float lx_0 = dot(_S87, _S84);
                                                float lz_0 = dot(_S87, wf_0);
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
                                                if(_S78)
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
                                                float thresh_0 = clamp(acos(reflectionKept_1) / 3.1415927410125732f + _S77, 0.0f, 1.0f);

                                                if(_S82)
                                                {
                                                    if(rightSide_0)
                                                    {

#line 437
                                                        totalW_0 = _S85;

#line 437
                                                    }
                                                    else
                                                    {

#line 437
                                                        totalW_0 = 1.0f - _S85;

#line 437
                                                    }

#line 437
                                                    float3 _S88 = bilinearTex_0(texSlot_2, totalW_0, _S86, kernelContext_3);

#line 437
                                                    totalW_0 = _S88.x;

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
                                                if(_S76 > 0.0f)
                                                {

#line 446
                                                    float _S89 = 0.5f * _S76;

#line 446
                                                    lit_1 = smoothstepRust_0(thresh_0 - _S89, thresh_0 + _S89, totalW_0);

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
                                                added_1 = added_1 + sl_1->u_0[s_3] * (_S75 + (float3(1.0f)  - _S75) * float3((lit_1 * sl_1->lit_0[s_3])) );

#line 418
                                                s_3 = s_3 + 1U;

#line 418
                                            }

#line 418
                                            added_1 = mix(diffuse_0, added_1, float3((_S19 * fsStrength_0)) );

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
                                    uint shiftTex_0 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                                    float3 _S90 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 2U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))));
                                    float hStr_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U])));
                                    float _S91 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])));
                                    float _S92 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U])));
                                    float hShift_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U])));
                                    float hShiftScale_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
                                    float hAngle_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 10U])));
                                    float3 _S93 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 13U]))));
                                    float secStr_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 14U])));
                                    float secShift_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 15U])));

                                    bool _S94 = hStr_0 > 0.0f;

#line 471
                                    if(_S94)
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
                                        _S59 = (dot(n_0, n_0)) >= 0.5f;

#line 471
                                    }
                                    else
                                    {

#line 471
                                        _S59 = false;

#line 471
                                    }

#line 471
                                    if(_S59)
                                    {
                                        uint _S95 = 3U * pixel_0;

#line 473
                                        uint _S96 = _S95 + 1U;

#line 473
                                        float3 hitTangent_0 = float3(kernelContext_3->tangents_0[_S95], kernelContext_3->tangents_0[_S96], kernelContext_3->tangents_0[_S95 + 2U]);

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
                                                ambient_0 = _S27;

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
                                                indirect_1 = _S27;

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
                                            float _S97 = kernelContext_3->uvSdf_0[_S95];

#line 491
                                            float _S98 = kernelContext_3->uvSdf_0[_S96];

#line 491
                                            float3 _S99 = bilinearTex_0(shiftTex_0, _S97 - floor(_S97), _S98 - floor(_S98), kernelContext_3);

#line 491
                                            reflectionKept_1 = (_S99.x - 0.5f) * hShiftScale_0;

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
                                        float3 _S100 = t1v_0 / float3(max(length(t1v_0), 9.99999997475242708e-07f)) ;
                                        float3 t2v_0 = tDir_0 + n_0 * float3((secShift_0 + reflectionKept_1)) ;
                                        float3 _S101 = t2v_0 / float3(max(length(t2v_0), 9.99999997475242708e-07f)) ;

#line 499
                                        s_3 = 0U;

#line 499
                                        added_1 = _S26;

                                        for(;;)
                                        {

#line 501
                                            if(s_3 < 4U)
                                            {
                                            }
                                            else
                                            {

#line 501
                                                break;
                                            }
                                            if((slotMask_1 & (1U << s_3)) == 0U)
                                            {

#line 504
                                                s_3 = s_3 + 1U;

#line 501
                                                continue;
                                            }


                                            float3 hv_1 = sl_1->dir_0[s_3] + view_0;
                                            float len2_1 = dot(hv_1, hv_1);
                                            if((styLum_0(sl_1->s_0[s_3])) < 9.99999997475242708e-07f)
                                            {

#line 507
                                                _S60 = true;

#line 507
                                            }
                                            else
                                            {

#line 507
                                                _S60 = len2_1 < 9.99999993922529029e-09f;

#line 507
                                            }

#line 507
                                            if(_S60)
                                            {

#line 508
                                                s_3 = s_3 + 1U;

#line 501
                                                continue;
                                            }

#line 509
                                            float3 hn_1 = hv_1 * float3(rsqrt(len2_1)) ;
                                            if((dot(n_0, hn_1)) <= 0.0f)
                                            {

#line 511
                                                s_3 = s_3 + 1U;

#line 501
                                                continue;
                                            }

#line 512
                                            if(_S94)
                                            {
                                                float td1_0 = clamp(dot(_S100, hn_1), -1.0f, 1.0f);
                                                float x1_0 = 1.0f - sqrt(max(1.0f - td1_0 * td1_0, 0.0f));

                                                if(_S92 > 0.0f)
                                                {

#line 517
                                                    float _S102 = 0.5f * _S92;

#line 517
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S91 - _S102, _S91 + _S102, x1_0);

#line 517
                                                }
                                                else
                                                {

#line 518
                                                    if(x1_0 <= _S91)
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
                                                specular_2 = added_1 + _S90 * float3((hStr_0 * totalW_0 * sl_1->lit_0[s_3])) ;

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
                                                float td2_0 = clamp(dot(_S101, hn_1), -1.0f, 1.0f);
                                                float x2_0 = 1.0f - sqrt(max(1.0f - td2_0 * td2_0, 0.0f));

                                                if(_S92 > 0.0f)
                                                {

#line 526
                                                    float _S103 = 0.5f * _S92;

#line 526
                                                    totalW_0 = 1.0f - smoothstepRust_0(_S91 - _S103, _S91 + _S103, x2_0);

#line 526
                                                }
                                                else
                                                {

#line 527
                                                    if(x2_0 <= _S91)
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
                                                hairSp_0 = specular_2 + _S93 * float3((secStr_0 * totalW_0 * sl_1->lit_0[s_3])) ;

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
                                            s_3 = s_3 + 1U;

#line 501
                                        }

#line 471
                                    }
                                    else
                                    {

#line 471
                                        added_1 = _S26;

#line 471
                                    }

#line 532
                                    float3 _S104 = mix(specular_0, added_1, float3(_S20) );

#line 532
                                    diffuse_1 = diffuse_0;

#line 532
                                    indirect_1 = indirect_0;

#line 532
                                    added_1 = _S104;

#line 457
                                }
                                else
                                {

#line 534
                                    if(kind_0 == 7U)
                                    {
                                        uint hStyle_0 = kernelContext_3->stylizeLayers_0[lo2_0 + 1U];
                                        uint hProj_0 = kernelContext_3->stylizeLayers_0[lo2_0 + 2U];
                                        float3 inkCol_0 = float3((as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 3U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 4U]))), (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 5U]))));

#line 543
                                        float hDensity_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 6U])));
                                        float hAngle_1 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 7U])));
                                        float hThick_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 8U])));
                                        float t0_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 9U])));
                                        float t1_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 10U])));
                                        float t2_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 11U])));
                                        float hStr_1 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 12U])));
                                        float paperBoost_0 = (as_type<float>((kernelContext_3->stylizeLayers_0[lo2_0 + 13U])));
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
                                                uint _S105 = 3U * pixel_0;

#line 555
                                                coord_0 = float2(kernelContext_3->uvSdf_0[_S105], kernelContext_3->uvSdf_0[_S105 + 1U]) * float2(hDensity_0) ;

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
                                            float _S106 = coord_0.x;

#line 560
                                            float _S107 = coord_0.y;

#line 560
                                            float _S108 = cs_0 * _S106 - sn_0 * _S107;

#line 560
                                            float _S109 = sn_0 * _S106 + cs_0 * _S107;

#line 560
                                            float2 rp_0 = float2(_S108, _S109);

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
                                                float ink_0 = smoothstepRust_0(w1_0 + 0.079999998211860657f, max(w1_0 - 0.079999998211860657f, 0.0f), abs(fract(_S109) - 0.5f) * 2.0f);
                                                if(hStyle_0 == 0U)
                                                {

                                                    float w2_0 = hThick_0 * smoothstepRust_0(t1_0, max(t1_0 * 0.44999998807907104f, 0.0099999997764825821f), tone_0);



                                                    float w3_0 = hThick_0 * 0.89999997615814209f * smoothstepRust_0(t2_0, 0.0f, tone_0);

#line 585
                                                    reflectionKept_1 = max(ink_0, max(smoothstepRust_0(w2_0 + 0.079999998211860657f, max(w2_0 - 0.079999998211860657f, 0.0f), abs(fract(_S108) - 0.5f) * 2.0f), smoothstepRust_0(w3_0 + 0.079999998211860657f, max(w3_0 - 0.079999998211860657f, 0.0f), abs(fract((_S108 + _S109) * 0.70710676908493042f) - 0.5f) * 2.0f)));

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
                    float3 _S110 = added_1;

#line 193
                    added_1 = added_0;

#line 193
                    specular_2 = _S110;

#line 244
                }

#line 229
            }

#line 229
            specular_0 = specular_2;

#line 214
        }

#line 210
        uint _S111 = li_0 + 1U;

#line 210
        diffuse_0 = diffuse_1;

#line 210
        li_0 = _S111;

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
    uint _S112 = tid_1.x;

#line 86
    bool _S113;

#line 86
    if(_S112 >= outW_0)
    {

#line 86
        _S113 = true;

#line 86
    }
    else
    {

#line 86
        _S113 = (tid_1.y) >= outH_0;

#line 86
    }

#line 86
    if(_S113)
    {

#line 87
        return;
    }
    uint lowW_0 = (&kernelContext_4)->upParams_0[2U];
    uint lowH_0 = (&kernelContext_4)->upParams_0[3U];
    uint slotMask_2 = (&kernelContext_4)->upParams_0[4U];
    bool hasIndirect_0 = ((&kernelContext_4)->upParams_0[5U] & 1U) != 0U;
    bool hasEmitters_0 = ((&kernelContext_4)->upParams_0[5U] & 2U) != 0U;
    uint _S114 = tid_1.y;

#line 94
    uint hiPx_0 = _S114 * outW_0 + _S112;
    uint2 _S115 = tid_1.xy;

#line 95
    int2 _S116 = int2(_S115);

#line 103
    if(outW_0 == lowW_0)
    {

#line 103
        _S113 = outH_0 == lowH_0;

#line 103
    }
    else
    {

#line 103
        _S113 = false;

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
    if(_S113)
    {
        int3 _S117 = int3(_S116, int(0));

#line 105
        float4 _S118 = (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S117)).xy), uint(((_S117)).z)));
        if(hasIndirect_0)
        {

#line 106
            sumDir_0 = (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S117)).xy), uint(((_S117)).z)));

#line 106
        }
        else
        {

#line 106
            sumDir_0 = float4(0.0f) ;

#line 106
        }
        float4 _S119 = (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S117)).xy), uint(((_S117)).z)));
        float3 _S120 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S117)).xy), uint(((_S117)).z))).xyz;

#line 108
        fDir_0 = _S118;

#line 108
        fInd_0 = sumDir_0;

#line 108
        fSpc_0 = _S119;

#line 108
        em_0 = _S120;

#line 108
        loIdx_0 = hiPx_0;

#line 103
    }
    else
    {

#line 113
        int3 _S121 = int3(_S116, int(0));

#line 113
        uint2 hiId_0 = (((&kernelContext_4)->hiIds_0).read(vec<uint,2>(((_S121)).xy), uint(((_S121)).z)).xy);
        uint _S122 = hiId_0.x;

#line 114
        if(_S122 == 0U)
        {

            uint _S123 = _S112 * lowW_0 / outW_0;

#line 117
            int _S124 = int(min(_S123, lowW_0 - 1U));
            uint _S125 = _S114 * lowH_0 / outH_0;
            int3 _S126 = int3(int2(_S124, int(min(_S125, lowH_0 - 1U))), int(0));

#line 119
            float3 skyEm_0 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S126)).xy), uint(((_S126)).z))).xyz;
            uint _S127 = 3U * hiPx_0;

#line 120
            *((&kernelContext_4)->outColor_0+_S127) = skyEm_0.x;
            *((&kernelContext_4)->outColor_0+(_S127 + 1U)) = skyEm_0.y;
            *((&kernelContext_4)->outColor_0+(_S127 + 2U)) = skyEm_0.z;
            return;
        }

        float4 hiG_0 = (((&kernelContext_4)->hiGuide_0).read(vec<uint,2>(((_S121)).xy), uint(((_S121)).z)));
        float3 _S128 = hiG_0.xyz;
        float hiZ_0 = hiG_0.w;


        float _S129 = (float(_S112) + 0.5f) * float(lowW_0) / float(outW_0) - 0.5f;
        float _S130 = (float(_S114) + 0.5f) * float(lowH_0) / float(outH_0) - 0.5f;
        int x0_1 = int(floor(_S129));
        int y0_1 = int(floor(_S130));
        float fx_0 = saturate(_S129 - float(x0_1));
        float fy_0 = saturate(_S130 - float(y0_1));


        float _S131 = 1.0f - fx_0;

#line 139
        float _S132 = 1.0f - fy_0;

#line 138
        array<float, int(4)> _S133 = { { _S131 * _S132, fx_0 * _S132, _S131 * fy_0, fx_0 * fy_0 } };

#line 144
        array<int2, int(4)> _S134 = { { int2(int(0), int(0)), int2(int(1), int(0)), int2(int(0), int(1)), int2(int(1), int(1)) } };

        float4 _S135 = float4(0.0f) ;


        float3 _S136 = float3(0.0f) ;



        int _S137 = int(lowW_0) - int(1);
        int _S138 = int(lowH_0) - int(1);

#line 152
        int2 _S139 = int2(clamp(int(round(_S129)), int(0), _S137), clamp(int(round(_S130)), int(0), _S138));

#line 158
        float _S140 = 1.4426950216293335f / max(0.05000000074505806f * hiZ_0, 0.0010000000474974513f);
        float _S141 = 1.0f / max(hiZ_0, 1.0f);

#line 159
        float bestScore_0 = -1.0f;

#line 159
        int2 bestCoord_0 = _S139;

#line 159
        loIdx_0 = 0U;

#line 159
        float wSum_0 = 0.0f;

#line 159
        sumDir_0 = _S135;

#line 159
        float4 sumInd_1 = _S135;

#line 159
        float4 sumSpc_0 = _S135;

#line 159
        float3 sumEm_0 = _S136;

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


            int2 lc_0 = int2(clamp(x0_1 + _S134[loIdx_0].x, int(0), _S137), clamp(y0_1 + _S134[loIdx_0].y, int(0), _S138));
            int3 _S142 = int3(lc_0, int(0));

#line 166
            uint2 loId_0 = (((&kernelContext_4)->lowIds_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z)).xy);
            float4 loG_0 = (((&kernelContext_4)->lowGuide_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z)));
            float _S143 = max(dot(_S128, loG_0.xyz), 0.0f);


            bool _S144 = (loId_0.x) == _S122;

#line 171
            if(_S144)
            {

#line 171
                _S113 = (loId_0.y) == (hiId_0.y);

#line 171
            }
            else
            {

#line 171
                _S113 = false;

#line 171
            }

#line 171
            float wt_0;

#line 171
            if(_S113)
            {
                float nd2_0 = _S143 * _S143;
                float nd4_0 = nd2_0 * nd2_0;
                float nd8_0 = nd4_0 * nd4_0;
                float nd16_0 = nd8_0 * nd8_0;

#line 176
                wt_0 = _S133[loIdx_0] * (nd16_0 * nd16_0) * exp2(- abs(hiZ_0 - loG_0.w) * _S140);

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
                float4 sumDir_1 = sumDir_0 + float4(wt_0)  * (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z)));
                if(hasIndirect_0)
                {

#line 185
                    fDir_0 = sumInd_1 + float4(wt_0)  * (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z)));

#line 185
                }
                else
                {

#line 185
                    fDir_0 = sumInd_1;

#line 185
                }

                float4 sumSpc_1 = sumSpc_0 + float4(wt_0)  * (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z)));
                if(hasEmitters_0)
                {

#line 188
                    em_0 = sumEm_0 + float3(wt_0)  * (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S142)).xy), uint(((_S142)).z))).xyz;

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
            float _S145;

#line 192
            if(_S144)
            {

#line 192
                _S145 = 2.0f;

#line 192
            }
            else
            {

#line 192
                _S145 = 0.0f;

#line 192
            }

#line 192
            float _S146;
            if((loId_0.y) == (hiId_0.y))
            {

#line 193
                _S146 = 1.0f;

#line 193
            }
            else
            {

#line 193
                _S146 = 0.0f;

#line 193
            }

            float score_0 = _S145 + _S146 + _S143 * 0.5f - abs(hiZ_0 - loG_0.w) * _S141;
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
            float4 _S147 = float4(invW_0) ;
            float4 _S148 = sumDir_0 * _S147;
            if(hasIndirect_0)
            {

#line 207
                sumDir_0 = sumInd_1 * _S147;

#line 207
            }
            else
            {

#line 207
                sumDir_0 = _S135;

#line 207
            }
            float4 _S149 = sumSpc_0 * _S147;
            float3 _S150 = sumEm_0 * float3(invW_0) ;

#line 209
            fDir_0 = _S148;

#line 209
            fInd_0 = sumDir_0;

#line 209
            fSpc_0 = _S149;

#line 209
            em_0 = _S150;

#line 203
        }
        else
        {

#line 213
            int3 _S151 = int3(bestCoord_0, int(0));

#line 213
            float4 _S152 = (((&kernelContext_4)->lowDirect_0).read(vec<uint,2>(((_S151)).xy), uint(((_S151)).z)));
            if(hasIndirect_0)
            {

#line 214
                sumDir_0 = (((&kernelContext_4)->lowIndirect_0).read(vec<uint,2>(((_S151)).xy), uint(((_S151)).z)));

#line 214
            }
            else
            {

#line 214
                sumDir_0 = _S135;

#line 214
            }
            float4 _S153 = (((&kernelContext_4)->lowSpec_0).read(vec<uint,2>(((_S151)).xy), uint(((_S151)).z)));
            if(hasEmitters_0)
            {

#line 216
                sumEm_0 = (((&kernelContext_4)->lowEmissive_0).read(vec<uint,2>(((_S151)).xy), uint(((_S151)).z))).xyz;

#line 216
            }
            else
            {

#line 216
                sumEm_0 = _S136;

#line 216
            }

#line 216
            fDir_0 = _S152;

#line 216
            fInd_0 = sumDir_0;

#line 216
            fSpc_0 = _S153;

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
        _S113 = true;

#line 222
    }
    else
    {

#line 222
        _S113 = matId_1 > ((&kernelContext_4)->stylizeParams_0)[21U];

#line 222
    }

#line 222
    if(_S113)
    {
        float3 tot_0 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + em_0;
        uint _S154 = 3U * hiPx_0;

#line 225
        *((&kernelContext_4)->outColor_0+_S154) = tot_0.x;
        *((&kernelContext_4)->outColor_0+(_S154 + 1U)) = tot_0.y;
        *((&kernelContext_4)->outColor_0+(_S154 + 2U)) = tot_0.z;
        return;
    }


    uint layerFlags_1 = (&kernelContext_4)->stylizeHeaders_0[(matId_1 - 1U) * 28U + 18U];
    if((layerFlags_1 & 32U) == 0U)
    {
        float3 tot_1 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + em_0;
        uint _S155 = 3U * hiPx_0;

#line 236
        *((&kernelContext_4)->outColor_0+_S155) = tot_1.x;
        *((&kernelContext_4)->outColor_0+(_S155 + 1U)) = tot_1.y;
        *((&kernelContext_4)->outColor_0+(_S155 + 2U)) = tot_1.z;
        return;
    }

    thread StySlots_0 sl_2;
    if((layerFlags_1 & 1U) != 0U)
    {

#line 243
        loadLowSlots_0(loIdx_0 * 65U, fDir_0.w, slotMask_2, &sl_2, &kernelContext_4);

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
            float3 _S156 = float3(0.0f) ;

#line 251
            (&sl_2)->u_0[s_5] = _S156;
            (&sl_2)->resp_0[s_5] = 0.0f;
            (&sl_2)->s_0[s_5] = _S156;
            (&sl_2)->dir_0[s_5] = _S156;
            (&sl_2)->lit_0[s_5] = 0.0f;

#line 249
            s_5 = s_5 + 1U;

#line 249
        }

#line 243
    }

#line 261
    float3 _S157 = fDir_0.xyz;

#line 261
    float3 _S158 = fInd_0.xyz;

#line 261
    float3 _S159 = fSpc_0.xyz;

#line 261
    float3 _S160 = float3(0.0f) ;

#line 261
    thread StySlots_0 _S161 = sl_2;

#line 261
    float3 _S162 = evalStylizePixel_0(_S115, outW_0, outH_0, hiPx_0, matId_1, layerFlags_1, slotMask_2, _S157, _S158, _S159, _S160, em_0, &_S161, &kernelContext_4);
    uint _S163 = 3U * hiPx_0;

#line 262
    *((&kernelContext_4)->outColor_0+_S163) = _S162.x;
    *((&kernelContext_4)->outColor_0+(_S163 + 1U)) = _S162.y;
    *((&kernelContext_4)->outColor_0+(_S163 + 2U)) = _S162.z;
    return;
}

