#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 12 "shaders/aerion/upsample_lighting.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<float, access::sample> lowDirect_0;
    texture2d<float, access::sample> lowIndirect_0;
    texture2d<float, access::sample> lowSpec_0;
    texture2d<float, access::sample> lowEmissive_0;
    float device* hiBeauty_0;
    texture2d<uint, access::sample> hiIds_0;
    float device* hiLighting_0;
    texture2d<float, access::sample> hiGuide_0;
    float device* hiAlbedoDepth_0;
    texture2d<uint, access::sample> lowIds_0;
    texture2d<float, access::sample> lowGuide_0;
    float device* lowAlbedoDepth_0;
    float device* lowLighting_0;
};


[[kernel]] void upsample_lighting(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<float, access::sample> lowDirect_1 [[texture(0)]], texture2d<float, access::sample> lowIndirect_1 [[texture(1)]], texture2d<float, access::sample> lowSpec_1 [[texture(2)]], texture2d<float, access::sample> lowEmissive_1 [[texture(3)]], float device* hiBeauty_1 [[buffer(4)]], texture2d<uint, access::sample> hiIds_1 [[texture(7)]], float device* hiLighting_1 [[buffer(5)]], texture2d<float, access::sample> hiGuide_1 [[texture(6)]], float device* hiAlbedoDepth_1 [[buffer(3)]], texture2d<uint, access::sample> lowIds_1 [[texture(5)]], texture2d<float, access::sample> lowGuide_1 [[texture(4)]], float device* lowAlbedoDepth_1 [[buffer(2)]], float device* lowLighting_1 [[buffer(1)]])
{

#line 31
    float3 sumEm_0;

#line 31
    float3 sumAlb_0;

#line 31
    float4 sumInd_0;

#line 31
    thread KernelContext_0 kernelContext_0;

#line 31
    (&kernelContext_0)->params_0 = params_1;

#line 31
    (&kernelContext_0)->lowDirect_0 = lowDirect_1;

#line 31
    (&kernelContext_0)->lowIndirect_0 = lowIndirect_1;

#line 31
    (&kernelContext_0)->lowSpec_0 = lowSpec_1;

#line 31
    (&kernelContext_0)->lowEmissive_0 = lowEmissive_1;

#line 31
    (&kernelContext_0)->hiBeauty_0 = hiBeauty_1;

#line 31
    (&kernelContext_0)->hiIds_0 = hiIds_1;

#line 31
    (&kernelContext_0)->hiLighting_0 = hiLighting_1;

#line 31
    (&kernelContext_0)->hiGuide_0 = hiGuide_1;

#line 31
    (&kernelContext_0)->hiAlbedoDepth_0 = hiAlbedoDepth_1;

#line 31
    (&kernelContext_0)->lowIds_0 = lowIds_1;

#line 31
    (&kernelContext_0)->lowGuide_0 = lowGuide_1;

#line 31
    (&kernelContext_0)->lowAlbedoDepth_0 = lowAlbedoDepth_1;

#line 31
    (&kernelContext_0)->lowLighting_0 = lowLighting_1;

    uint outW_0 = params_1[0U];
    uint outH_0 = params_1[1U];
    uint _S1 = tid_0.x;

#line 35
    bool _S2;

#line 35
    if(_S1 >= outW_0)
    {

#line 35
        _S2 = true;

#line 35
    }
    else
    {

#line 35
        _S2 = (tid_0.y) >= outH_0;

#line 35
    }

#line 35
    if(_S2)
    {

#line 36
        return;
    }
    uint lowW_0 = (&kernelContext_0)->params_0[2U];
    uint lowH_0 = (&kernelContext_0)->params_0[3U];
    bool writeLighting_0 = (&kernelContext_0)->params_0[4U] != 0U;
    uint _S3 = (&kernelContext_0)->params_0[5U];
    bool writeBeauty_0 = (&kernelContext_0)->params_0[6U] == 0U;
    bool hasIndirect_0 = ((&kernelContext_0)->params_0[7U] & 1U) != 0U;
    bool hasEmitters_0 = ((&kernelContext_0)->params_0[7U] & 2U) != 0U;
    uint _S4 = tid_0.y;

#line 45
    uint hiPx_0 = _S4 * outW_0 + _S1;
    int2 _S5 = int2(tid_0.xy);



    if(outW_0 == lowW_0)
    {

#line 50
        _S2 = outH_0 == lowH_0;

#line 50
    }
    else
    {

#line 50
        _S2 = false;

#line 50
    }

#line 50
    float bestScore_0;

#line 50
    float rawRatio_0;

#line 50
    uint s_0;

#line 50
    float4 fInd_0;

#line 50
    if(_S2)
    {
        int3 _S6 = int3(_S5, int(0));

#line 52
        float4 fDir_0 = (((&kernelContext_0)->lowDirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
        if(hasIndirect_0)
        {

#line 53
            fInd_0 = (((&kernelContext_0)->lowIndirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

#line 53
        }
        else
        {

#line 53
            fInd_0 = float4(0.0f) ;

#line 53
        }
        float4 fSpc_0 = (((&kernelContext_0)->lowSpec_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

        float3 tot_0 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z))).xyz;
        if(writeBeauty_0)
        {
            uint _S7 = 3U * hiPx_0;

#line 59
            *((&kernelContext_0)->hiBeauty_0+_S7) = tot_0.x;
            *((&kernelContext_0)->hiBeauty_0+(_S7 + 1U)) = tot_0.y;
            *((&kernelContext_0)->hiBeauty_0+(_S7 + 2U)) = tot_0.z;

#line 57
        }

#line 63
        if(writeLighting_0)
        {

#line 63
            _S2 = ((((&kernelContext_0)->hiIds_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)).xy).x) != 0U;

#line 63
        }
        else
        {

#line 63
            _S2 = false;

#line 63
        }

#line 63
        if(_S2)
        {
            uint lo_0 = 65U * hiPx_0;
            *((&kernelContext_0)->hiLighting_0+lo_0) = fDir_0.x;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 1U)) = fDir_0.y;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 2U)) = fDir_0.z;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 3U)) = fInd_0.x;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 4U)) = fInd_0.y;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 5U)) = fInd_0.z;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 6U)) = fSpc_0.x;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 7U)) = fSpc_0.y;
            *((&kernelContext_0)->hiLighting_0+(lo_0 + 8U)) = fSpc_0.z;
            float device* _S8 = (&kernelContext_0)->hiLighting_0+(lo_0 + 16U);

#line 75
            float visTot_0 = *_S8;
            uint _S9 = lo_0 + 15U;

#line 76
            float rawVisLit_0 = *((&kernelContext_0)->hiLighting_0+_S9);
            if((*_S8) > 9.99999997475242708e-07f)
            {

#line 77
                rawRatio_0 = clamp(rawVisLit_0 / visTot_0, 0.0f, 1.0f);

#line 77
            }
            else
            {

#line 77
                rawRatio_0 = 1.0f;

#line 77
            }
            bool _S10 = rawRatio_0 > 9.9999997473787516e-05f;

#line 78
            if(_S10)
            {

#line 78
                bestScore_0 = clamp(fDir_0.w / rawRatio_0, 0.0f, 4.0f);

#line 78
            }
            else
            {

#line 78
                bestScore_0 = 1.0f;

#line 78
            }
            *((&kernelContext_0)->hiLighting_0+_S9) = fDir_0.w * visTot_0;
            if(_S10)
            {

#line 80
                s_0 = 0U;

                for(;;)
                {

#line 82
                    if(s_0 < 4U)
                    {
                    }
                    else
                    {

#line 82
                        break;
                    }
                    if((_S3 & (1U << s_0)) == 0U)
                    {

#line 85
                        s_0 = s_0 + 1U;

#line 82
                        continue;
                    }


                    uint so_0 = lo_0 + 17U + 12U * s_0;
                    uint _S11 = so_0 + 4U;

#line 87
                    *((&kernelContext_0)->hiLighting_0+_S11) = clamp(*((&kernelContext_0)->hiLighting_0+_S11) * bestScore_0, 0.0f, *((&kernelContext_0)->hiLighting_0+(so_0 + 3U)));
                    float device* _S12 = (&kernelContext_0)->hiLighting_0+(so_0 + 11U);

#line 88
                    *_S12 = *_S12 * bestScore_0;

#line 82
                    s_0 = s_0 + 1U;

#line 82
                }

#line 80
            }

#line 63
        }

#line 92
        return;
    }


    int3 _S13 = int3(_S5, int(0));

#line 96
    uint2 hiId_0 = (((&kernelContext_0)->hiIds_0).read(vec<uint,2>(((_S13)).xy), uint(((_S13)).z)).xy);
    uint _S14 = hiId_0.x;

#line 97
    if(_S14 == 0U)
    {

        uint _S15 = _S1 * lowW_0 / outW_0;

#line 100
        int _S16 = int(min(_S15, lowW_0 - 1U));
        uint _S17 = _S4 * lowH_0 / outH_0;
        int3 _S18 = int3(int2(_S16, int(min(_S17, lowH_0 - 1U))), int(0));

#line 102
        float3 em_0 = (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S18)).xy), uint(((_S18)).z))).xyz;
        if(writeBeauty_0)
        {
            uint _S19 = 3U * hiPx_0;

#line 105
            *((&kernelContext_0)->hiBeauty_0+_S19) = em_0.x;
            *((&kernelContext_0)->hiBeauty_0+(_S19 + 1U)) = em_0.y;
            *((&kernelContext_0)->hiBeauty_0+(_S19 + 2U)) = em_0.z;

#line 103
        }

#line 109
        if(writeLighting_0)
        {
            uint ho_0 = 65U * hiPx_0;
            *((&kernelContext_0)->hiLighting_0+(ho_0 + 12U)) = em_0.x;
            *((&kernelContext_0)->hiLighting_0+(ho_0 + 13U)) = em_0.y;
            *((&kernelContext_0)->hiLighting_0+(ho_0 + 14U)) = em_0.z;

#line 109
        }

#line 116
        return;
    }

    float4 hiG_0 = (((&kernelContext_0)->hiGuide_0).read(vec<uint,2>(((_S13)).xy), uint(((_S13)).z)));
    float3 _S20 = hiG_0.xyz;
    float hiZ_0 = hiG_0.w;

#line 121
    float3 hiAlb_0;

    if(writeBeauty_0)
    {

#line 123
        uint _S21 = 4U * hiPx_0;

#line 123
        hiAlb_0 = float3((&kernelContext_0)->hiAlbedoDepth_0[_S21], (&kernelContext_0)->hiAlbedoDepth_0[_S21 + 1U], (&kernelContext_0)->hiAlbedoDepth_0[_S21 + 2U]);

#line 123
    }
    else
    {

#line 123
        hiAlb_0 = float3(1.0f) ;

#line 123
    }



    float _S22 = (float(_S1) + 0.5f) * float(lowW_0) / float(outW_0) - 0.5f;
    float _S23 = (float(_S4) + 0.5f) * float(lowH_0) / float(outH_0) - 0.5f;
    int x0_0 = int(floor(_S22));
    int y0_0 = int(floor(_S23));
    float fx_0 = saturate(_S22 - float(x0_0));
    float fy_0 = saturate(_S23 - float(y0_0));


    float _S24 = 1.0f - fx_0;

#line 135
    float _S25 = 1.0f - fy_0;

#line 134
    array<float, int(4)> _S26 = { { _S24 * _S25, fx_0 * _S25, _S24 * fy_0, fx_0 * fy_0 } };

#line 140
    array<int2, int(4)> _S27 = { { int2(int(0), int(0)), int2(int(1), int(0)), int2(int(0), int(1)), int2(int(1), int(1)) } };

    float4 _S28 = float4(0.0f) ;


    float3 _S29 = float3(0.0f) ;

#line 150
    int _S30 = int(lowW_0) - int(1);
    int _S31 = int(lowH_0) - int(1);

#line 149
    int2 _S32 = int2(clamp(int(round(_S22)), int(0), _S30), clamp(int(round(_S23)), int(0), _S31));

#line 155
    float _S33 = 1.4426950216293335f / max(0.05000000074505806f * hiZ_0, 0.0010000000474974513f);
    float _S34 = 1.0f / max(hiZ_0, 1.0f);

#line 156
    bestScore_0 = -1.0f;

#line 156
    int2 bestCoord_0 = _S32;

#line 156
    uint t_0 = 0U;

#line 156
    float wSum_0 = 0.0f;

#line 156
    fInd_0 = _S28;

#line 156
    float4 sumInd_1 = _S28;

#line 156
    float4 sumSpc_0 = _S28;

#line 156
    float3 sumEm_1 = _S29;

#line 156
    float3 sumAlb_1 = _S29;

    for(;;)
    {

#line 158
        if(t_0 < 4U)
        {
        }
        else
        {

#line 158
            break;
        }
        int lx_0 = clamp(x0_0 + _S27[t_0].x, int(0), _S30);
        int ly_0 = clamp(y0_0 + _S27[t_0].y, int(0), _S31);
        int2 lc_0 = int2(lx_0, ly_0);
        int3 _S35 = int3(lc_0, int(0));

#line 163
        uint2 loId_0 = (((&kernelContext_0)->lowIds_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)).xy);
        float4 loG_0 = (((&kernelContext_0)->lowGuide_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));
        float _S36 = max(dot(_S20, loG_0.xyz), 0.0f);


        bool _S37 = (loId_0.x) == _S14;

#line 168
        if(_S37)
        {

#line 168
            _S2 = (loId_0.y) == (hiId_0.y);

#line 168
        }
        else
        {

#line 168
            _S2 = false;

#line 168
        }

#line 168
        if(_S2)
        {
            float nd2_0 = _S36 * _S36;
            float nd4_0 = nd2_0 * nd2_0;
            float nd8_0 = nd4_0 * nd4_0;
            float nd16_0 = nd8_0 * nd8_0;

#line 173
            rawRatio_0 = _S26[t_0] * (nd16_0 * nd16_0) * exp2(- abs(hiZ_0 - loG_0.w) * _S33);

#line 168
        }
        else
        {

#line 168
            rawRatio_0 = 0.0f;

#line 168
        }

#line 178
        if(rawRatio_0 > 9.99999997475242708e-07f)
        {
            float wSum_1 = wSum_0 + rawRatio_0;
            float4 sumDir_0 = fInd_0 + float4(rawRatio_0)  * (((&kernelContext_0)->lowDirect_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));
            if(hasIndirect_0)
            {

#line 182
                sumInd_0 = sumInd_1 + float4(rawRatio_0)  * (((&kernelContext_0)->lowIndirect_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));

#line 182
            }
            else
            {

#line 182
                sumInd_0 = sumInd_1;

#line 182
            }

            float4 sumSpc_1 = sumSpc_0 + float4(rawRatio_0)  * (((&kernelContext_0)->lowSpec_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));
            if(hasEmitters_0)
            {

#line 185
                sumEm_0 = sumEm_1 + float3(rawRatio_0)  * (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z))).xyz;

#line 185
            }
            else
            {

#line 185
                sumEm_0 = sumEm_1;

#line 185
            }

            if(writeBeauty_0)
            {

                uint _S38 = 4U * (uint(ly_0) * lowW_0 + uint(lx_0));

#line 190
                sumAlb_0 = sumAlb_1 + float3(rawRatio_0)  * float3((&kernelContext_0)->lowAlbedoDepth_0[_S38], (&kernelContext_0)->lowAlbedoDepth_0[_S38 + 1U], (&kernelContext_0)->lowAlbedoDepth_0[_S38 + 2U]);

#line 187
            }
            else
            {

#line 187
                sumAlb_0 = sumAlb_1;

#line 187
            }

#line 187
            wSum_0 = wSum_1;

#line 187
            fInd_0 = sumDir_0;

#line 187
            sumInd_1 = sumInd_0;

#line 187
            sumSpc_0 = sumSpc_1;

#line 187
            sumEm_1 = sumEm_0;

#line 187
            sumAlb_1 = sumAlb_0;

#line 178
        }

#line 178
        float _S39;

#line 194
        if(_S37)
        {

#line 194
            _S39 = 2.0f;

#line 194
        }
        else
        {

#line 194
            _S39 = 0.0f;

#line 194
        }

#line 194
        float _S40;
        if((loId_0.y) == (hiId_0.y))
        {

#line 195
            _S40 = 1.0f;

#line 195
        }
        else
        {

#line 195
            _S40 = 0.0f;

#line 195
        }

        float score_0 = _S39 + _S40 + _S36 * 0.5f - abs(hiZ_0 - loG_0.w) * _S34;
        if(score_0 > bestScore_0)
        {

#line 198
            bestScore_0 = score_0;

#line 198
            bestCoord_0 = lc_0;

#line 198
        }

#line 158
        t_0 = t_0 + 1U;

#line 158
    }

#line 205
    thread float4 fDir_1;
    thread float4 fInd_1;



    if(wSum_0 > 9.9999997473787516e-06f)
    {
        float invW_0 = 1.0f / wSum_0;

#line 212
        float4 _S41 = float4(invW_0) ;
        fDir_1 = fInd_0 * _S41;
        if(hasIndirect_0)
        {

#line 214
            fInd_0 = sumInd_1 * _S41;

#line 214
        }
        else
        {

#line 214
            fInd_0 = _S28;

#line 214
        }

#line 214
        fInd_1 = fInd_0;
        float4 _S42 = sumSpc_0 * _S41;

#line 215
        float3 _S43 = float3(invW_0) ;
        float3 _S44 = sumEm_1 * _S43;

#line 216
        sumEm_0 = sumAlb_1 * _S43;

#line 216
        sumInd_0 = _S42;

#line 216
        sumAlb_0 = _S44;

#line 210
    }
    else
    {

#line 221
        int3 _S45 = int3(bestCoord_0, int(0));

#line 221
        fDir_1 = (((&kernelContext_0)->lowDirect_0).read(vec<uint,2>(((_S45)).xy), uint(((_S45)).z)));
        if(hasIndirect_0)
        {

#line 222
            fInd_0 = (((&kernelContext_0)->lowIndirect_0).read(vec<uint,2>(((_S45)).xy), uint(((_S45)).z)));

#line 222
        }
        else
        {

#line 222
            fInd_0 = _S28;

#line 222
        }

#line 222
        fInd_1 = fInd_0;
        float4 _S46 = (((&kernelContext_0)->lowSpec_0).read(vec<uint,2>(((_S45)).xy), uint(((_S45)).z)));
        if(hasEmitters_0)
        {

#line 224
            sumEm_1 = (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S45)).xy), uint(((_S45)).z))).xyz;

#line 224
        }
        else
        {

#line 224
            sumEm_1 = _S29;

#line 224
        }
        if(writeBeauty_0)
        {

            uint _S47 = 4U * (uint(bestCoord_0.y) * lowW_0 + uint(bestCoord_0.x));

#line 228
            sumEm_0 = float3((&kernelContext_0)->lowAlbedoDepth_0[_S47], (&kernelContext_0)->lowAlbedoDepth_0[_S47 + 1U], (&kernelContext_0)->lowAlbedoDepth_0[_S47 + 2U]);

#line 225
        }
        else
        {

#line 225
            sumEm_0 = float3(1.0f) ;

#line 225
        }

#line 225
        sumInd_0 = _S46;

#line 225
        sumAlb_0 = sumEm_1;

#line 210
    }

#line 239
    if(writeBeauty_0)
    {

#line 239
        _S2 = _S14 != 0U;

#line 239
    }
    else
    {

#line 239
        _S2 = false;

#line 239
    }

#line 239
    if(_S2)
    {

#line 239
        if((sumEm_0.x) > 0.019999999552965164f)
        {

#line 239
            _S2 = true;

#line 239
        }
        else
        {

#line 239
            _S2 = (sumEm_0.y) > 0.019999999552965164f;

#line 239
        }

#line 239
        if(_S2)
        {

#line 239
            _S2 = true;

#line 239
        }
        else
        {

#line 239
            _S2 = (sumEm_0.z) > 0.019999999552965164f;

#line 239
        }

#line 239
    }
    else
    {

#line 239
        _S2 = false;

#line 239
    }

#line 239
    if(_S2)
    {
        int3 _S48 = int3(bestCoord_0, int(0));
        if(((((&kernelContext_0)->lowIds_0).read(vec<uint,2>(((_S48)).xy), uint(((_S48)).z)).xy).y) == (hiId_0.y))
        {
            float3 ratio_0 = clamp(hiAlb_0 / max(sumEm_0, float3(0.019999999552965164f) ), float3(0.25f) , float3(4.0f) );
            fDir_1.xyz = fDir_1.xyz * ratio_0;
            fInd_1.xyz = fInd_1.xyz * ratio_0;

#line 242
        }

#line 239
    }

#line 250
    float3 tot_1 = fDir_1.xyz + fInd_1.xyz + sumInd_0.xyz + sumAlb_0;
    if(writeBeauty_0)
    {
        uint _S49 = 3U * hiPx_0;

#line 253
        *((&kernelContext_0)->hiBeauty_0+_S49) = tot_1.x;
        *((&kernelContext_0)->hiBeauty_0+(_S49 + 1U)) = tot_1.y;
        *((&kernelContext_0)->hiBeauty_0+(_S49 + 2U)) = tot_1.z;

#line 251
    }

#line 258
    if(writeLighting_0)
    {
        uint ho_1 = 65U * hiPx_0;

        uint lo_1 = 65U * (uint(bestCoord_0.y) * lowW_0 + uint(bestCoord_0.x));
        *((&kernelContext_0)->hiLighting_0+ho_1) = fDir_1.x;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 1U)) = fDir_1.y;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 2U)) = fDir_1.z;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 3U)) = fInd_1.x;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 4U)) = fInd_1.y;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 5U)) = fInd_1.z;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 6U)) = sumInd_0.x;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 7U)) = sumInd_0.y;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 8U)) = sumInd_0.z;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 12U)) = sumAlb_0.x;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 13U)) = sumAlb_0.y;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 14U)) = sumAlb_0.z;
        float visTot_1 = (&kernelContext_0)->lowLighting_0[lo_1 + 16U];
        float rawVisLit_1 = (&kernelContext_0)->lowLighting_0[lo_1 + 15U];
        if(visTot_1 > 9.99999997475242708e-07f)
        {

#line 277
            rawRatio_0 = clamp(rawVisLit_1 / visTot_1, 0.0f, 1.0f);

#line 277
        }
        else
        {

#line 277
            rawRatio_0 = 1.0f;

#line 277
        }
        bool _S50 = rawRatio_0 > 9.9999997473787516e-05f;

#line 278
        if(_S50)
        {

#line 278
            bestScore_0 = clamp(fDir_1.w / rawRatio_0, 0.0f, 4.0f);

#line 278
        }
        else
        {

#line 278
            bestScore_0 = 1.0f;

#line 278
        }
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 15U)) = fDir_1.w * visTot_1;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 16U)) = visTot_1;

#line 280
        s_0 = 0U;
        for(;;)
        {

#line 281
            if(s_0 < 4U)
            {
            }
            else
            {

#line 281
                break;
            }
            if((_S3 & (1U << s_0)) == 0U)
            {

#line 284
                s_0 = s_0 + 1U;

#line 281
                continue;
            }


            uint so_1 = 17U + 12U * s_0;
            uint _S51 = lo_1 + so_1;

#line 286
            float s3_0 = (&kernelContext_0)->lowLighting_0[_S51 + 3U];
            float s4_0 = (&kernelContext_0)->lowLighting_0[_S51 + 4U];
            float s11_0 = (&kernelContext_0)->lowLighting_0[_S51 + 11U];
            uint _S52 = ho_1 + so_1;

#line 289
            *((&kernelContext_0)->hiLighting_0+_S52) = (&kernelContext_0)->lowLighting_0[_S51];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 1U)) = (&kernelContext_0)->lowLighting_0[_S51 + 1U];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 2U)) = (&kernelContext_0)->lowLighting_0[_S51 + 2U];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 3U)) = s3_0;
            float device* _S53 = (&kernelContext_0)->hiLighting_0+(_S52 + 4U);

#line 293
            if(_S50)
            {

#line 293
                wSum_0 = clamp(s4_0 * bestScore_0, 0.0f, s3_0);

#line 293
            }
            else
            {

#line 293
                wSum_0 = s4_0;

#line 293
            }

#line 293
            *_S53 = wSum_0;
            *((&kernelContext_0)->hiLighting_0+(_S52 + 5U)) = (&kernelContext_0)->lowLighting_0[_S51 + 5U];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 6U)) = (&kernelContext_0)->lowLighting_0[_S51 + 6U];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 7U)) = (&kernelContext_0)->lowLighting_0[_S51 + 7U];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 8U)) = (&kernelContext_0)->lowLighting_0[_S51 + 8U];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 9U)) = (&kernelContext_0)->lowLighting_0[_S51 + 9U];
            *((&kernelContext_0)->hiLighting_0+(_S52 + 10U)) = (&kernelContext_0)->lowLighting_0[_S51 + 10U];
            float device* _S54 = (&kernelContext_0)->hiLighting_0+(_S52 + 11U);

#line 300
            if(_S50)
            {

#line 300
                rawRatio_0 = s11_0 * bestScore_0;

#line 300
            }
            else
            {

#line 300
                rawRatio_0 = s11_0;

#line 300
            }

#line 300
            *_S54 = rawRatio_0;

#line 281
            s_0 = s_0 + 1U;

#line 281
        }

#line 258
    }

#line 303
    return;
}

