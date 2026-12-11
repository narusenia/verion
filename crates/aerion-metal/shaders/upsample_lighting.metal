#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 11 "shaders/aerion/upsample_lighting.slang"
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

#line 30
    float3 sumAlb_0;

#line 30
    thread KernelContext_0 kernelContext_0;

#line 30
    (&kernelContext_0)->params_0 = params_1;

#line 30
    (&kernelContext_0)->lowDirect_0 = lowDirect_1;

#line 30
    (&kernelContext_0)->lowIndirect_0 = lowIndirect_1;

#line 30
    (&kernelContext_0)->lowSpec_0 = lowSpec_1;

#line 30
    (&kernelContext_0)->lowEmissive_0 = lowEmissive_1;

#line 30
    (&kernelContext_0)->hiBeauty_0 = hiBeauty_1;

#line 30
    (&kernelContext_0)->hiIds_0 = hiIds_1;

#line 30
    (&kernelContext_0)->hiLighting_0 = hiLighting_1;

#line 30
    (&kernelContext_0)->hiGuide_0 = hiGuide_1;

#line 30
    (&kernelContext_0)->hiAlbedoDepth_0 = hiAlbedoDepth_1;

#line 30
    (&kernelContext_0)->lowIds_0 = lowIds_1;

#line 30
    (&kernelContext_0)->lowGuide_0 = lowGuide_1;

#line 30
    (&kernelContext_0)->lowAlbedoDepth_0 = lowAlbedoDepth_1;

#line 30
    (&kernelContext_0)->lowLighting_0 = lowLighting_1;

    uint outW_0 = params_1[0U];
    uint outH_0 = params_1[1U];
    uint _S1 = tid_0.x;

#line 34
    bool _S2;

#line 34
    if(_S1 >= outW_0)
    {

#line 34
        _S2 = true;

#line 34
    }
    else
    {

#line 34
        _S2 = (tid_0.y) >= outH_0;

#line 34
    }

#line 34
    if(_S2)
    {

#line 35
        return;
    }
    uint lowW_0 = (&kernelContext_0)->params_0[2U];
    uint lowH_0 = (&kernelContext_0)->params_0[3U];
    bool writeLighting_0 = (&kernelContext_0)->params_0[4U] != 0U;
    uint _S3 = (&kernelContext_0)->params_0[5U];
    bool writeBeauty_0 = (&kernelContext_0)->params_0[6U] == 0U;
    uint _S4 = tid_0.y;

#line 42
    uint hiPx_0 = _S4 * outW_0 + _S1;
    int2 _S5 = int2(tid_0.xy);



    if(outW_0 == lowW_0)
    {

#line 47
        _S2 = outH_0 == lowH_0;

#line 47
    }
    else
    {

#line 47
        _S2 = false;

#line 47
    }

#line 47
    float bestScore_0;

#line 47
    float rawRatio_0;

#line 47
    uint s_0;

#line 47
    if(_S2)
    {
        int3 _S6 = int3(_S5, int(0));

#line 49
        float4 fDir_0 = (((&kernelContext_0)->lowDirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
        float4 fInd_0 = (((&kernelContext_0)->lowIndirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
        float4 fSpc_0 = (((&kernelContext_0)->lowSpec_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

        float3 tot_0 = fDir_0.xyz + fInd_0.xyz + fSpc_0.xyz + (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z))).xyz;
        if(writeBeauty_0)
        {
            uint _S7 = 3U * hiPx_0;

#line 56
            *((&kernelContext_0)->hiBeauty_0+_S7) = tot_0.x;
            *((&kernelContext_0)->hiBeauty_0+(_S7 + 1U)) = tot_0.y;
            *((&kernelContext_0)->hiBeauty_0+(_S7 + 2U)) = tot_0.z;

#line 54
        }

#line 60
        if(writeLighting_0)
        {

#line 60
            _S2 = ((((&kernelContext_0)->hiIds_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)).xy).x) != 0U;

#line 60
        }
        else
        {

#line 60
            _S2 = false;

#line 60
        }

#line 60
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

#line 72
            float visTot_0 = *_S8;
            uint _S9 = lo_0 + 15U;

#line 73
            float rawVisLit_0 = *((&kernelContext_0)->hiLighting_0+_S9);
            if((*_S8) > 9.99999997475242708e-07f)
            {

#line 74
                rawRatio_0 = clamp(rawVisLit_0 / visTot_0, 0.0f, 1.0f);

#line 74
            }
            else
            {

#line 74
                rawRatio_0 = 1.0f;

#line 74
            }
            bool _S10 = rawRatio_0 > 9.9999997473787516e-05f;

#line 75
            if(_S10)
            {

#line 75
                bestScore_0 = clamp(fDir_0.w / rawRatio_0, 0.0f, 4.0f);

#line 75
            }
            else
            {

#line 75
                bestScore_0 = 1.0f;

#line 75
            }
            *((&kernelContext_0)->hiLighting_0+_S9) = fDir_0.w * visTot_0;
            if(_S10)
            {

#line 77
                s_0 = 0U;

                for(;;)
                {

#line 79
                    if(s_0 < 4U)
                    {
                    }
                    else
                    {

#line 79
                        break;
                    }
                    if((_S3 & (1U << s_0)) == 0U)
                    {

#line 82
                        s_0 = s_0 + 1U;

#line 79
                        continue;
                    }


                    uint so_0 = lo_0 + 17U + 12U * s_0;
                    uint _S11 = so_0 + 4U;

#line 84
                    *((&kernelContext_0)->hiLighting_0+_S11) = clamp(*((&kernelContext_0)->hiLighting_0+_S11) * bestScore_0, 0.0f, *((&kernelContext_0)->hiLighting_0+(so_0 + 3U)));
                    float device* _S12 = (&kernelContext_0)->hiLighting_0+(so_0 + 11U);

#line 85
                    *_S12 = *_S12 * bestScore_0;

#line 79
                    s_0 = s_0 + 1U;

#line 79
                }

#line 77
            }

#line 60
        }

#line 89
        return;
    }


    int3 _S13 = int3(_S5, int(0));

#line 93
    uint2 hiId_0 = (((&kernelContext_0)->hiIds_0).read(vec<uint,2>(((_S13)).xy), uint(((_S13)).z)).xy);
    uint _S14 = hiId_0.x;

#line 94
    bool _S15 = _S14 == 0U;

#line 94
    if(_S15)
    {

        uint _S16 = _S1 * lowW_0 / outW_0;

#line 97
        int _S17 = int(min(_S16, lowW_0 - 1U));
        uint _S18 = _S4 * lowH_0 / outH_0;
        int3 _S19 = int3(int2(_S17, int(min(_S18, lowH_0 - 1U))), int(0));

#line 99
        float3 em_0 = (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S19)).xy), uint(((_S19)).z))).xyz;
        if(writeBeauty_0)
        {
            uint _S20 = 3U * hiPx_0;

#line 102
            *((&kernelContext_0)->hiBeauty_0+_S20) = em_0.x;
            *((&kernelContext_0)->hiBeauty_0+(_S20 + 1U)) = em_0.y;
            *((&kernelContext_0)->hiBeauty_0+(_S20 + 2U)) = em_0.z;

#line 100
        }

#line 106
        if(writeLighting_0)
        {
            uint ho_0 = 65U * hiPx_0;
            *((&kernelContext_0)->hiLighting_0+(ho_0 + 12U)) = em_0.x;
            *((&kernelContext_0)->hiLighting_0+(ho_0 + 13U)) = em_0.y;
            *((&kernelContext_0)->hiLighting_0+(ho_0 + 14U)) = em_0.z;

#line 106
        }

#line 113
        return;
    }

    float4 hiG_0 = (((&kernelContext_0)->hiGuide_0).read(vec<uint,2>(((_S13)).xy), uint(((_S13)).z)));
    float3 _S21 = hiG_0.xyz;
    float _S22 = hiG_0.w;

#line 118
    float3 hiAlb_0;

    if(writeBeauty_0)
    {

#line 120
        uint _S23 = 4U * hiPx_0;

#line 120
        hiAlb_0 = float3((&kernelContext_0)->hiAlbedoDepth_0[_S23], (&kernelContext_0)->hiAlbedoDepth_0[_S23 + 1U], (&kernelContext_0)->hiAlbedoDepth_0[_S23 + 2U]);

#line 120
    }
    else
    {

#line 120
        hiAlb_0 = float3(1.0f) ;

#line 120
    }



    float _S24 = (float(_S1) + 0.5f) * float(lowW_0) / float(outW_0) - 0.5f;
    float _S25 = (float(_S4) + 0.5f) * float(lowH_0) / float(outH_0) - 0.5f;
    int x0_0 = int(floor(_S24));
    int y0_0 = int(floor(_S25));
    float fx_0 = saturate(_S24 - float(x0_0));
    float fy_0 = saturate(_S25 - float(y0_0));


    float _S26 = 1.0f - fx_0;

#line 132
    float _S27 = 1.0f - fy_0;

#line 131
    array<float, int(4)> _S28 = { { _S26 * _S27, fx_0 * _S27, _S26 * fy_0, fx_0 * fy_0 } };

#line 137
    array<int2, int(4)> _S29 = { { int2(int(0), int(0)), int2(int(1), int(0)), int2(int(0), int(1)), int2(int(1), int(1)) } };

    float4 _S30 = float4(0.0f) ;


    float3 _S31 = float3(0.0f) ;

#line 147
    int _S32 = int(lowW_0) - int(1);
    int _S33 = int(lowH_0) - int(1);

#line 146
    int2 _S34 = int2(clamp(int(round(_S24)), int(0), _S32), clamp(int(round(_S25)), int(0), _S33));

#line 146
    bestScore_0 = -1.0f;

#line 146
    int2 bestCoord_0 = _S34;

#line 146
    uint t_0 = 0U;

#line 146
    float wSum_0 = 0.0f;

#line 146
    float4 sumDir_0 = _S30;

#line 146
    float4 sumInd_0 = _S30;

#line 146
    float4 sumSpc_0 = _S30;

#line 146
    float3 sumEm_0 = _S31;

#line 146
    float3 sumAlb_1 = _S31;

#line 151
    for(;;)
    {

#line 151
        if(t_0 < 4U)
        {
        }
        else
        {

#line 151
            break;
        }
        int lx_0 = clamp(x0_0 + _S29[t_0].x, int(0), _S32);
        int ly_0 = clamp(y0_0 + _S29[t_0].y, int(0), _S33);
        int2 lc_0 = int2(lx_0, ly_0);
        int3 _S35 = int3(lc_0, int(0));

#line 156
        uint2 loId_0 = (((&kernelContext_0)->lowIds_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)).xy);
        float4 loG_0 = (((&kernelContext_0)->lowGuide_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));


        if(_S15)
        {
            if((loId_0.x) == 0U)
            {

#line 162
                rawRatio_0 = _S28[t_0];

#line 162
            }
            else
            {

#line 162
                rawRatio_0 = 0.0f;

#line 162
            }

#line 160
        }
        else
        {


            if((loId_0.x) == _S14)
            {

#line 165
                _S2 = (loId_0.y) == (hiId_0.y);

#line 165
            }
            else
            {

#line 165
                _S2 = false;

#line 165
            }

#line 165
            if(_S2)
            {

#line 165
                rawRatio_0 = _S28[t_0] * pow(max(dot(_S21, loG_0.xyz), 0.0f), 32.0f) * exp(- abs(_S22 - loG_0.w) / max(0.05000000074505806f * _S22, 0.0010000000474974513f));

#line 165
            }
            else
            {

#line 165
                rawRatio_0 = 0.0f;

#line 165
            }

#line 160
        }

#line 171
        if(rawRatio_0 > 0.0f)
        {
            float wSum_1 = wSum_0 + rawRatio_0;
            float4 sumDir_1 = sumDir_0 + float4(rawRatio_0)  * (((&kernelContext_0)->lowDirect_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));
            float4 sumInd_1 = sumInd_0 + float4(rawRatio_0)  * (((&kernelContext_0)->lowIndirect_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));
            float4 sumSpc_1 = sumSpc_0 + float4(rawRatio_0)  * (((&kernelContext_0)->lowSpec_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));
            float3 sumEm_1 = sumEm_0 + float3(rawRatio_0)  * (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z))).xyz;
            if(writeBeauty_0)
            {

                uint _S36 = 4U * (uint(ly_0) * lowW_0 + uint(lx_0));

#line 181
                sumAlb_0 = sumAlb_1 + float3(rawRatio_0)  * float3((&kernelContext_0)->lowAlbedoDepth_0[_S36], (&kernelContext_0)->lowAlbedoDepth_0[_S36 + 1U], (&kernelContext_0)->lowAlbedoDepth_0[_S36 + 2U]);

#line 178
            }
            else
            {

#line 178
                sumAlb_0 = sumAlb_1;

#line 178
            }

#line 178
            wSum_0 = wSum_1;

#line 178
            sumDir_0 = sumDir_1;

#line 178
            sumInd_0 = sumInd_1;

#line 178
            sumSpc_0 = sumSpc_1;

#line 178
            sumEm_0 = sumEm_1;

#line 178
            sumAlb_1 = sumAlb_0;

#line 171
        }

#line 171
        float _S37;

#line 185
        if((loId_0.x) == _S14)
        {

#line 185
            _S37 = 2.0f;

#line 185
        }
        else
        {

#line 185
            _S37 = 0.0f;

#line 185
        }

#line 185
        float _S38;
        if((loId_0.y) == (hiId_0.y))
        {

#line 186
            _S38 = 1.0f;

#line 186
        }
        else
        {

#line 186
            _S38 = 0.0f;

#line 186
        }

        float score_0 = _S37 + _S38 + max(dot(_S21, loG_0.xyz), 0.0f) * 0.5f - abs(_S22 - loG_0.w) / max(_S22, 1.0f);
        if(score_0 > bestScore_0)
        {

#line 189
            bestScore_0 = score_0;

#line 189
            bestCoord_0 = lc_0;

#line 189
        }

#line 151
        t_0 = t_0 + 1U;

#line 151
    }

#line 196
    thread float4 fDir_1;
    thread float4 fInd_1;

#line 197
    float3 em_1;

#line 197
    float4 fSpc_1;



    if(wSum_0 > 9.9999997473787516e-06f)
    {
        float invW_0 = 1.0f / wSum_0;

#line 203
        float4 _S39 = float4(invW_0) ;
        fDir_1 = sumDir_0 * _S39;
        fInd_1 = sumInd_0 * _S39;
        float4 _S40 = sumSpc_0 * _S39;

#line 206
        float3 _S41 = float3(invW_0) ;
        float3 _S42 = sumEm_0 * _S41;

#line 207
        sumAlb_0 = sumAlb_1 * _S41;

#line 207
        fSpc_1 = _S40;

#line 207
        em_1 = _S42;

#line 201
    }
    else
    {

#line 212
        int3 _S43 = int3(bestCoord_0, int(0));

#line 212
        fDir_1 = (((&kernelContext_0)->lowDirect_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z)));
        fInd_1 = (((&kernelContext_0)->lowIndirect_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z)));
        float4 _S44 = (((&kernelContext_0)->lowSpec_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z)));
        float3 _S45 = (((&kernelContext_0)->lowEmissive_0).read(vec<uint,2>(((_S43)).xy), uint(((_S43)).z))).xyz;
        if(writeBeauty_0)
        {

            uint _S46 = 4U * (uint(bestCoord_0.y) * lowW_0 + uint(bestCoord_0.x));

#line 219
            sumAlb_0 = float3((&kernelContext_0)->lowAlbedoDepth_0[_S46], (&kernelContext_0)->lowAlbedoDepth_0[_S46 + 1U], (&kernelContext_0)->lowAlbedoDepth_0[_S46 + 2U]);

#line 216
        }
        else
        {

#line 216
            sumAlb_0 = float3(1.0f) ;

#line 216
        }

#line 216
        fSpc_1 = _S44;

#line 216
        em_1 = _S45;

#line 201
    }

#line 230
    if(writeBeauty_0)
    {

#line 230
        _S2 = _S14 != 0U;

#line 230
    }
    else
    {

#line 230
        _S2 = false;

#line 230
    }

#line 230
    if(_S2)
    {

#line 230
        if((sumAlb_0.x) > 0.019999999552965164f)
        {

#line 230
            _S2 = true;

#line 230
        }
        else
        {

#line 230
            _S2 = (sumAlb_0.y) > 0.019999999552965164f;

#line 230
        }

#line 230
        if(_S2)
        {

#line 230
            _S2 = true;

#line 230
        }
        else
        {

#line 230
            _S2 = (sumAlb_0.z) > 0.019999999552965164f;

#line 230
        }

#line 230
    }
    else
    {

#line 230
        _S2 = false;

#line 230
    }

#line 230
    if(_S2)
    {
        int3 _S47 = int3(bestCoord_0, int(0));
        if(((((&kernelContext_0)->lowIds_0).read(vec<uint,2>(((_S47)).xy), uint(((_S47)).z)).xy).y) == (hiId_0.y))
        {
            float3 ratio_0 = clamp(hiAlb_0 / max(sumAlb_0, float3(0.019999999552965164f) ), float3(0.25f) , float3(4.0f) );
            fDir_1.xyz = fDir_1.xyz * ratio_0;
            fInd_1.xyz = fInd_1.xyz * ratio_0;

#line 233
        }

#line 230
    }

#line 241
    float3 tot_1 = fDir_1.xyz + fInd_1.xyz + fSpc_1.xyz + em_1;
    if(writeBeauty_0)
    {
        uint _S48 = 3U * hiPx_0;

#line 244
        *((&kernelContext_0)->hiBeauty_0+_S48) = tot_1.x;
        *((&kernelContext_0)->hiBeauty_0+(_S48 + 1U)) = tot_1.y;
        *((&kernelContext_0)->hiBeauty_0+(_S48 + 2U)) = tot_1.z;

#line 242
    }

#line 249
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
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 6U)) = fSpc_1.x;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 7U)) = fSpc_1.y;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 8U)) = fSpc_1.z;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 12U)) = em_1.x;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 13U)) = em_1.y;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 14U)) = em_1.z;
        float visTot_1 = (&kernelContext_0)->lowLighting_0[lo_1 + 16U];
        float rawVisLit_1 = (&kernelContext_0)->lowLighting_0[lo_1 + 15U];
        if(visTot_1 > 9.99999997475242708e-07f)
        {

#line 268
            rawRatio_0 = clamp(rawVisLit_1 / visTot_1, 0.0f, 1.0f);

#line 268
        }
        else
        {

#line 268
            rawRatio_0 = 1.0f;

#line 268
        }
        bool _S49 = rawRatio_0 > 9.9999997473787516e-05f;

#line 269
        if(_S49)
        {

#line 269
            bestScore_0 = clamp(fDir_1.w / rawRatio_0, 0.0f, 4.0f);

#line 269
        }
        else
        {

#line 269
            bestScore_0 = 1.0f;

#line 269
        }
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 15U)) = fDir_1.w * visTot_1;
        *((&kernelContext_0)->hiLighting_0+(ho_1 + 16U)) = visTot_1;

#line 271
        s_0 = 0U;
        for(;;)
        {

#line 272
            if(s_0 < 4U)
            {
            }
            else
            {

#line 272
                break;
            }
            if((_S3 & (1U << s_0)) == 0U)
            {

#line 275
                s_0 = s_0 + 1U;

#line 272
                continue;
            }


            uint so_1 = 17U + 12U * s_0;

#line 276
            uint k_0 = 0U;
            for(;;)
            {

#line 277
                if(k_0 < 12U)
                {
                }
                else
                {

#line 277
                    break;
                }

#line 278
                *((&kernelContext_0)->hiLighting_0+(ho_1 + so_1 + k_0)) = (&kernelContext_0)->lowLighting_0[lo_1 + so_1 + k_0];

#line 277
                k_0 = k_0 + 1U;

#line 277
            }

            if(_S49)
            {
                uint _S50 = ho_1 + so_1;

#line 281
                uint _S51 = lo_1 + so_1;

#line 281
                *((&kernelContext_0)->hiLighting_0+(_S50 + 4U)) = clamp((&kernelContext_0)->lowLighting_0[_S51 + 4U] * bestScore_0, 0.0f, (&kernelContext_0)->lowLighting_0[_S51 + 3U]);
                float device* _S52 = (&kernelContext_0)->hiLighting_0+(_S50 + 11U);

#line 282
                *_S52 = *_S52 * bestScore_0;

#line 279
            }

#line 272
            s_0 = s_0 + 1U;

#line 272
        }

#line 249
    }

#line 286
    return;
}

