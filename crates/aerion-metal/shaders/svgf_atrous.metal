#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 92 "shaders/aerion/svgf_atrous.slang"
constant array<float, int(3)> gw_0 = { { 0.25f, 0.5f, 0.25f } };

#line 72
constant array<int2, int(4)> CROSS_0 = { { int2(int(-1), int(0)), int2(int(1), int(0)), int2(int(0), int(-1)), int2(int(0), int(1)) } };

#line 24
float lum_0(float3 c_0)
{

#line 24
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 22
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> ids_0;
    texture2d<float, access::sample> inDirect_0;
    texture2d<float, access::sample> inIndirect_0;
    texture2d<float, access::sample> inSpec_0;
    texture2d<float, access::sample> inMoments_0;
    texture2d<float, access::read_write> outDirect_0;
    texture2d<float, access::read_write> outIndirect_0;
    texture2d<float, access::read_write> outSpec_0;
    texture2d<float, access::read_write> outMoments_0;
    texture2d<float, access::sample> guide_0;
    float device* albedoDepth_0;
};


#line 28
[[kernel]] void svgf_atrous(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<uint, access::sample> ids_1 [[texture(5)]], texture2d<float, access::sample> inDirect_1 [[texture(0)]], texture2d<float, access::sample> inIndirect_1 [[texture(1)]], texture2d<float, access::sample> inSpec_1 [[texture(2)]], texture2d<float, access::sample> inMoments_1 [[texture(3)]], texture2d<float, access::read_write> outDirect_1 [[texture(6)]], texture2d<float, access::read_write> outIndirect_1 [[texture(7)]], texture2d<float, access::read_write> outSpec_1 [[texture(8)]], texture2d<float, access::read_write> outMoments_1 [[texture(9)]], texture2d<float, access::sample> guide_1 [[texture(4)]], float device* albedoDepth_1 [[buffer(1)]])
{

#line 28
    thread KernelContext_0 kernelContext_0;

#line 28
    (&kernelContext_0)->params_0 = params_1;

#line 28
    (&kernelContext_0)->ids_0 = ids_1;

#line 28
    (&kernelContext_0)->inDirect_0 = inDirect_1;

#line 28
    (&kernelContext_0)->inIndirect_0 = inIndirect_1;

#line 28
    (&kernelContext_0)->inSpec_0 = inSpec_1;

#line 28
    (&kernelContext_0)->inMoments_0 = inMoments_1;

#line 28
    (&kernelContext_0)->outDirect_0 = outDirect_1;

#line 28
    (&kernelContext_0)->outIndirect_0 = outIndirect_1;

#line 28
    (&kernelContext_0)->outSpec_0 = outSpec_1;

#line 28
    (&kernelContext_0)->outMoments_0 = outMoments_1;

#line 28
    (&kernelContext_0)->guide_0 = guide_1;

#line 28
    (&kernelContext_0)->albedoDepth_0 = albedoDepth_1;

    uint w_0 = params_1[0U];
    uint h_0 = params_1[1U];
    uint _S1 = tid_0.x;

#line 32
    bool _S2;

#line 32
    if(_S1 >= w_0)
    {

#line 32
        _S2 = true;

#line 32
    }
    else
    {

#line 32
        _S2 = (tid_0.y) >= h_0;

#line 32
    }

#line 32
    if(_S2)
    {

#line 33
        return;
    }
    uint2 _S3 = tid_0.xy;

#line 35
    int2 _S4 = int2(_S3);
    int step_0 = int(max((&kernelContext_0)->params_0[2U], 1U));
    bool hasIndirect_0 = ((&kernelContext_0)->params_0[3U] & 1U) != 0U;
    float _S5 = max((as_type<float>(((&kernelContext_0)->params_0[4U]))), 0.10000000149011612f);
    float _S6 = max((as_type<float>(((&kernelContext_0)->params_0[6U]))), 0.0010000000474974513f);

    int3 _S7 = int3(_S4, int(0));

#line 41
    uint2 pId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)).xy);
    float4 pDir_0 = (((&kernelContext_0)->inDirect_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));

#line 42
    float4 pInd_0;
    if(hasIndirect_0)
    {

#line 43
        pInd_0 = (((&kernelContext_0)->inIndirect_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));

#line 43
    }
    else
    {

#line 43
        pInd_0 = float4(0.0f) ;

#line 43
    }
    float4 pSpc_0 = (((&kernelContext_0)->inSpec_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));
    float4 pMom_0 = (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));

    uint _S8 = pId_0.x;

#line 47
    if(_S8 == 0U)
    {
        (&kernelContext_0)->outDirect_0.write(pDir_0,_S3);
        (&kernelContext_0)->outIndirect_0.write(pInd_0,_S3);
        (&kernelContext_0)->outSpec_0.write(pSpc_0,_S3);
        (&kernelContext_0)->outMoments_0.write(pMom_0,_S3);
        return;
    }

    float4 pG_0 = (((&kernelContext_0)->guide_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));
    float3 _S9 = pG_0.xyz;
    float pZ_0 = pG_0.w;

    uint _S10 = 4U * (tid_0.y * w_0 + _S1);

#line 60
    float _S11 = (&kernelContext_0)->albedoDepth_0[_S10];

#line 60
    float _S12 = (&kernelContext_0)->albedoDepth_0[_S10 + 1U];

#line 60
    float _S13 = (&kernelContext_0)->albedoDepth_0[_S10 + 2U];

#line 60
    float3 pAlb_0 = float3(_S11, _S12, _S13);
    bool useDemod_0 = (max(_S11, max(_S12, _S13))) > 0.029999999329447746f;

#line 61
    float3 pDemod_0;
    if(useDemod_0)
    {

#line 62
        pDemod_0 = max(pAlb_0, float3(0.05000000074505806f) );

#line 62
    }
    else
    {

#line 62
        pDemod_0 = float3(1.0f) ;

#line 62
    }
    float3 _S14 = float3(1.0f) ;

#line 63
    float3 pInvDemod_0 = _S14 / pDemod_0;
    float4 pDirIrr_0 = float4(pDir_0.xyz * pInvDemod_0, pDir_0.w);

#line 64
    float4 pIndIrr_0;
    if(hasIndirect_0)
    {

#line 65
        pIndIrr_0 = float4(pInd_0.xyz * pInvDemod_0, pInd_0.w);

#line 65
    }
    else
    {

#line 65
        pIndIrr_0 = float4(0.0f) ;

#line 65
    }
    float pDirL_0 = lum_0(pDirIrr_0.xyz + pSpc_0.xyz);

#line 66
    float pIndL_0;
    if(hasIndirect_0)
    {

#line 67
        pIndL_0 = lum_0(pIndIrr_0.xyz);

#line 67
    }
    else
    {

#line 67
        pIndL_0 = 0.0f;

#line 67
    }


    float _S15 = pMom_0.w;

#line 70
    float _S16 = 0.5f * _S15;

#line 70
    uint k_0 = 0U;

#line 70
    float varSum_0 = _S16;

#line 70
    float varW_0 = 0.5f;


    for(;;)
    {

#line 73
        if(k_0 < 4U)
        {
        }
        else
        {

#line 73
            break;
        }


        int3 _S17 = int3(clamp(_S4.x + CROSS_0[k_0].x, int(0), int(w_0) - int(1)), clamp(_S4.y + CROSS_0[k_0].y, int(0), int(h_0) - int(1)), int(0));

#line 77
        uint2 nId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z)).xy);
        if((nId_0.x) != _S8)
        {

#line 78
            _S2 = true;

#line 78
        }
        else
        {

#line 78
            _S2 = (nId_0.y) != (pId_0.y);

#line 78
        }

#line 78
        if(_S2)
        {

#line 79
            k_0 = k_0 + 1U;

#line 73
            continue;
        }

#line 81
        float varW_1 = varW_0 + 0.125f;

#line 81
        varSum_0 = varSum_0 + 0.125f * (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z))).w;

#line 81
        varW_0 = varW_1;

#line 73
        k_0 = k_0 + 1U;

#line 73
    }

#line 83
    float stdDev_0 = sqrt(max(varSum_0 / max(varW_0, 9.9999997473787516e-06f), 0.0f));

    float _S18 = max(lum_0(pDemod_0), 0.15000000596046448f);

#line 85
    float stdDevIrr_0;
    if(useDemod_0)
    {

#line 86
        stdDevIrr_0 = stdDev_0 / _S18;

#line 86
    }
    else
    {

#line 86
        stdDevIrr_0 = stdDev_0;

#line 86
    }

    float _S19 = _S5 * stdDevIrr_0;

#line 88
    float _S20 = 1.4426950216293335f / max(_S19, 0.019999999552965164f * pDirL_0 + 0.0010000000474974513f);
    float _S21 = 1.4426950216293335f / max(_S19 * 1.6499999761581421f, 0.2199999988079071f * pIndL_0 + 0.059999998658895493f);
    float _S22 = 1.4426950216293335f / max(_S6 * pZ_0 * float(step_0), 9.9999997473787516e-05f);

#line 90
    float4 _S23 = float4(0.25f) ;



    float4 _S24 = _S23 * pDirIrr_0;
    float4 _S25 = _S23 * pSpc_0;
    float4 _S26 = _S23 * pIndIrr_0;
    float _S27 = 0.0625f * _S15;

#line 97
    int dy_0 = int(-1);

#line 97
    float4 sumDir_0 = _S24;

#line 97
    float4 sumSpc_0 = _S25;

#line 97
    float wDirSum_0 = 0.25f;

#line 97
    float sumVar_0 = _S27;

#line 97
    float4 sumInd_0 = _S26;

#line 97
    float wIndSum_0 = 0.25f;



    for(;;)
    {

#line 101
        if(dy_0 <= int(1))
        {
        }
        else
        {

#line 101
            break;
        }
        int ny_0 = _S4.y + dy_0 * step_0;
        if(ny_0 < int(0))
        {

#line 104
            _S2 = true;

#line 104
        }
        else
        {

#line 104
            _S2 = ny_0 >= int(h_0);

#line 104
        }

#line 104
        float4 sumDir_1;

#line 104
        float4 sumSpc_1;

#line 104
        float4 sumInd_1;

#line 104
        float wDirSum_1;

#line 104
        float sumVar_1;

#line 104
        float wIndSum_1;

#line 104
        if(_S2)
        {

#line 104
            sumDir_1 = sumDir_0;

#line 104
            sumSpc_1 = sumSpc_0;

#line 104
            wDirSum_1 = wDirSum_0;

#line 104
            sumVar_1 = sumVar_0;

#line 104
            sumInd_1 = sumInd_0;

#line 104
            wIndSum_1 = wIndSum_0;
            dy_0 = dy_0 + int(1);

#line 105
            sumDir_0 = sumDir_1;

#line 105
            sumSpc_0 = sumSpc_1;

#line 105
            wDirSum_0 = wDirSum_1;

#line 105
            sumVar_0 = sumVar_1;

#line 105
            sumInd_0 = sumInd_1;

#line 105
            wIndSum_0 = wIndSum_1;

#line 101
            continue;
        }

#line 101
        int dx_0 = int(-1);

#line 101
        sumDir_1 = sumDir_0;

#line 101
        sumSpc_1 = sumSpc_0;

#line 101
        wDirSum_1 = wDirSum_0;

#line 101
        sumVar_1 = sumVar_0;

#line 101
        float4 sumInd_2 = sumInd_0;

#line 101
        float wIndSum_2 = wIndSum_0;

#line 106
        for(;;)
        {

#line 106
            if(dx_0 <= int(1))
            {
            }
            else
            {

#line 106
                break;
            }

#line 106
            bool _S28;

            if(dx_0 == int(0))
            {

#line 108
                _S28 = dy_0 == int(0);

#line 108
            }
            else
            {

#line 108
                _S28 = false;

#line 108
            }

#line 108
            if(_S28)
            {

#line 108
                sumInd_1 = sumInd_2;

#line 108
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 109
                sumInd_2 = sumInd_1;

#line 109
                wIndSum_2 = wIndSum_1;

#line 106
                continue;
            }


            int nx_0 = _S4.x + dx_0 * step_0;

#line 110
            bool _S29;
            if(nx_0 < int(0))
            {

#line 111
                _S29 = true;

#line 111
            }
            else
            {

#line 111
                _S29 = nx_0 >= int(w_0);

#line 111
            }

#line 111
            if(_S29)
            {

#line 111
                sumInd_1 = sumInd_2;

#line 111
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 112
                sumInd_2 = sumInd_1;

#line 112
                wIndSum_2 = wIndSum_1;

#line 106
                continue;
            }

#line 113
            int3 _S30 = int3(nx_0, ny_0, int(0));

#line 113
            uint2 qId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S30)).xy), uint(((_S30)).z)).xy);

#line 113
            bool _S31;
            if((qId_0.x) != _S8)
            {

#line 114
                _S31 = true;

#line 114
            }
            else
            {

#line 114
                _S31 = (qId_0.y) != (pId_0.y);

#line 114
            }

#line 114
            if(_S31)
            {

#line 114
                sumInd_1 = sumInd_2;

#line 114
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 115
                sumInd_2 = sumInd_1;

#line 115
                wIndSum_2 = wIndSum_1;

#line 106
                continue;
            }

#line 117
            float4 qG_0 = (((&kernelContext_0)->guide_0).read(vec<uint,2>(((_S30)).xy), uint(((_S30)).z)));
            float _S32 = max(dot(_S9, qG_0.xyz), 0.0f);
            float nd2_0 = _S32 * _S32;
            float nd4_0 = nd2_0 * nd2_0;
            float nd8_0 = nd4_0 * nd4_0;

            float kBase_0 = gw_0[dx_0 + int(1)] * gw_0[dy_0 + int(1)] * exp2(- abs(pZ_0 - qG_0.w) * _S22);
            float _S33 = kBase_0 * nd8_0;

#line 124
            if(_S33 <= 9.99999997475242708e-07f)
            {

#line 124
                sumInd_1 = sumInd_2;

#line 124
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 125
                sumInd_2 = sumInd_1;

#line 125
                wIndSum_2 = wIndSum_1;

#line 106
                continue;
            }

#line 127
            float nd16_0 = nd8_0 * nd8_0;
            float nd32_0 = nd16_0 * nd16_0;
            float nd64_0 = nd32_0 * nd32_0;

#line 129
            float3 qInvDemod_0;


            if(useDemod_0)
            {

                uint _S34 = 4U * (uint(ny_0) * w_0 + uint(nx_0));

#line 135
                qInvDemod_0 = _S14 / max(float3((&kernelContext_0)->albedoDepth_0[_S34], (&kernelContext_0)->albedoDepth_0[_S34 + 1U], (&kernelContext_0)->albedoDepth_0[_S34 + 2U]), float3(0.05000000074505806f) );

#line 132
            }
            else
            {

#line 132
                qInvDemod_0 = _S14;

#line 132
            }

#line 139
            float4 qDir_0 = (((&kernelContext_0)->inDirect_0).read(vec<uint,2>(((_S30)).xy), uint(((_S30)).z)));
            float4 qDirIrr_0 = float4(qDir_0.xyz * qInvDemod_0, qDir_0.w);
            float4 qSpc_0 = (((&kernelContext_0)->inSpec_0).read(vec<uint,2>(((_S30)).xy), uint(((_S30)).z)));
            float wD_0 = kBase_0 * nd64_0 * exp2(- abs(pDirL_0 - lum_0(qDirIrr_0.xyz + qSpc_0.xyz)) * _S20);

#line 142
            float4 sumDir_2;

#line 142
            float4 sumSpc_2;

#line 142
            float wDirSum_2;

#line 142
            float sumVar_2;
            if(wD_0 > 9.99999997475242708e-07f)
            {

#line 143
                float4 _S35 = float4(wD_0) ;


                float4 sumSpc_3 = sumSpc_1 + _S35 * qSpc_0;
                float wDirSum_3 = wDirSum_1 + wD_0;
                float sumVar_3 = sumVar_1 + wD_0 * wD_0 * (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S30)).xy), uint(((_S30)).z))).w;

#line 148
                sumDir_2 = sumDir_1 + _S35 * qDirIrr_0;

#line 148
                sumSpc_2 = sumSpc_3;

#line 148
                wDirSum_2 = wDirSum_3;

#line 148
                sumVar_2 = sumVar_3;

#line 143
            }
            else
            {

#line 143
                sumDir_2 = sumDir_1;

#line 143
                sumSpc_2 = sumSpc_1;

#line 143
                wDirSum_2 = wDirSum_1;

#line 143
                sumVar_2 = sumVar_1;

#line 143
            }

#line 150
            if(hasIndirect_0)
            {
                float4 qInd_0 = (((&kernelContext_0)->inIndirect_0).read(vec<uint,2>(((_S30)).xy), uint(((_S30)).z)));
                float4 qIndIrr_0 = float4(qInd_0.xyz * qInvDemod_0, qInd_0.w);
                float wI_0 = _S33 * exp2(- abs(pIndL_0 - lum_0(qIndIrr_0.xyz)) * _S21);
                if(wI_0 > 9.99999997475242708e-07f)
                {

                    float wIndSum_3 = wIndSum_2 + wI_0;

#line 158
                    sumInd_1 = sumInd_2 + float4(wI_0)  * qIndIrr_0;

#line 158
                    wIndSum_1 = wIndSum_3;

#line 155
                }
                else
                {

#line 155
                    sumInd_1 = sumInd_2;

#line 155
                    wIndSum_1 = wIndSum_2;

#line 155
                }

#line 150
            }
            else
            {

#line 150
                sumInd_1 = sumInd_2;

#line 150
                wIndSum_1 = wIndSum_2;

#line 150
            }

#line 150
            sumDir_1 = sumDir_2;

#line 150
            sumSpc_1 = sumSpc_2;

#line 150
            wDirSum_1 = wDirSum_2;

#line 150
            sumVar_1 = sumVar_2;

#line 106
            dx_0 = dx_0 + int(1);

#line 106
            sumInd_2 = sumInd_1;

#line 106
            wIndSum_2 = wIndSum_1;

#line 106
        }

#line 106
        sumInd_1 = sumInd_2;

#line 106
        wIndSum_1 = wIndSum_2;

#line 101
        dy_0 = dy_0 + int(1);

#line 101
        sumDir_0 = sumDir_1;

#line 101
        sumSpc_0 = sumSpc_1;

#line 101
        wDirSum_0 = wDirSum_1;

#line 101
        sumVar_0 = sumVar_1;

#line 101
        sumInd_0 = sumInd_1;

#line 101
        wIndSum_0 = wIndSum_1;

#line 101
    }

#line 164
    float invD_0 = 1.0f / max(wDirSum_0, 9.99999997475242708e-07f);
    float invI_0 = 1.0f / max(wIndSum_0, 9.99999997475242708e-07f);

#line 165
    float4 _S36 = float4(invD_0) ;
    float4 _S37 = sumDir_0 * _S36;

#line 166
    thread float4 outD_0 = _S37;
    outD_0.xyz = _S37.xyz * pDemod_0;
    thread float4 outI_0;

#line 168
    if(hasIndirect_0)
    {

#line 168
        pInd_0 = sumInd_0 * float4(invI_0) ;

#line 168
    }
    else
    {

#line 168
        pInd_0 = float4(0.0f) ;

#line 168
    }

#line 168
    outI_0 = pInd_0;
    outI_0.xyz = pInd_0.xyz * pDemod_0;
    (&kernelContext_0)->outDirect_0.write(outD_0,_S3);
    (&kernelContext_0)->outIndirect_0.write(outI_0,_S3);
    (&kernelContext_0)->outSpec_0.write(sumSpc_0 * _S36,_S3);
    (&kernelContext_0)->outMoments_0.write(float4(pMom_0.xyz, sumVar_0 * invD_0 * invD_0),_S3);
    return;
}

