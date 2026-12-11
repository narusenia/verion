#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 81 "shaders/aerion/svgf_atrous.slang"
constant array<float, int(3)> gw_0 = { { 0.25f, 0.5f, 0.25f } };

#line 64
constant array<int2, int(4)> CROSS_0 = { { int2(int(-1), int(0)), int2(int(1), int(0)), int2(int(0), int(-1)), int2(int(0), int(1)) } };

#line 23
float lum_0(float3 c_0)
{

#line 23
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 15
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
};


#line 27
[[kernel]] void svgf_atrous(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<uint, access::sample> ids_1 [[texture(5)]], texture2d<float, access::sample> inDirect_1 [[texture(0)]], texture2d<float, access::sample> inIndirect_1 [[texture(1)]], texture2d<float, access::sample> inSpec_1 [[texture(2)]], texture2d<float, access::sample> inMoments_1 [[texture(3)]], texture2d<float, access::read_write> outDirect_1 [[texture(6)]], texture2d<float, access::read_write> outIndirect_1 [[texture(7)]], texture2d<float, access::read_write> outSpec_1 [[texture(8)]], texture2d<float, access::read_write> outMoments_1 [[texture(9)]], texture2d<float, access::sample> guide_1 [[texture(4)]])
{

#line 27
    thread KernelContext_0 kernelContext_0;

#line 27
    (&kernelContext_0)->params_0 = params_1;

#line 27
    (&kernelContext_0)->ids_0 = ids_1;

#line 27
    (&kernelContext_0)->inDirect_0 = inDirect_1;

#line 27
    (&kernelContext_0)->inIndirect_0 = inIndirect_1;

#line 27
    (&kernelContext_0)->inSpec_0 = inSpec_1;

#line 27
    (&kernelContext_0)->inMoments_0 = inMoments_1;

#line 27
    (&kernelContext_0)->outDirect_0 = outDirect_1;

#line 27
    (&kernelContext_0)->outIndirect_0 = outIndirect_1;

#line 27
    (&kernelContext_0)->outSpec_0 = outSpec_1;

#line 27
    (&kernelContext_0)->outMoments_0 = outMoments_1;

#line 27
    (&kernelContext_0)->guide_0 = guide_1;

    uint w_0 = params_1[0U];
    uint h_0 = params_1[1U];

#line 30
    bool _S1;
    if((tid_0.x) >= w_0)
    {

#line 31
        _S1 = true;

#line 31
    }
    else
    {

#line 31
        _S1 = (tid_0.y) >= h_0;

#line 31
    }

#line 31
    if(_S1)
    {

#line 32
        return;
    }
    uint2 _S2 = tid_0.xy;

#line 34
    int2 _S3 = int2(_S2);
    int step_0 = int(max((&kernelContext_0)->params_0[2U], 1U));
    bool hasIndirect_0 = ((&kernelContext_0)->params_0[3U] & 1U) != 0U;
    float _S4 = max((as_type<float>(((&kernelContext_0)->params_0[4U]))), 0.10000000149011612f);
    float _S5 = max((as_type<float>(((&kernelContext_0)->params_0[6U]))), 0.0010000000474974513f);

    int3 _S6 = int3(_S3, int(0));

#line 40
    uint2 pId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)).xy);
    float4 pDir_0 = (((&kernelContext_0)->inDirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

#line 41
    float4 pInd_0;
    if(hasIndirect_0)
    {

#line 42
        pInd_0 = (((&kernelContext_0)->inIndirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

#line 42
    }
    else
    {

#line 42
        pInd_0 = float4(0.0f) ;

#line 42
    }
    float4 pSpc_0 = (((&kernelContext_0)->inSpec_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
    float4 pMom_0 = (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

    uint _S7 = pId_0.x;

#line 46
    if(_S7 == 0U)
    {
        (&kernelContext_0)->outDirect_0.write(pDir_0,_S2);
        (&kernelContext_0)->outIndirect_0.write(pInd_0,_S2);
        (&kernelContext_0)->outSpec_0.write(pSpc_0,_S2);
        (&kernelContext_0)->outMoments_0.write(pMom_0,_S2);
        return;
    }

    float4 pG_0 = (((&kernelContext_0)->guide_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
    float3 _S8 = pG_0.xyz;
    float pZ_0 = pG_0.w;
    float pDirL_0 = lum_0(pDir_0.xyz + pSpc_0.xyz);

#line 58
    float pIndL_0;
    if(hasIndirect_0)
    {

#line 59
        pIndL_0 = lum_0(pInd_0.xyz);

#line 59
    }
    else
    {

#line 59
        pIndL_0 = 0.0f;

#line 59
    }


    float _S9 = pMom_0.w;

#line 62
    float _S10 = 0.5f * _S9;

#line 62
    uint k_0 = 0U;

#line 62
    float varSum_0 = _S10;

#line 62
    float varW_0 = 0.5f;


    for(;;)
    {

#line 65
        if(k_0 < 4U)
        {
        }
        else
        {

#line 65
            break;
        }


        int3 _S11 = int3(clamp(_S3.x + CROSS_0[k_0].x, int(0), int(w_0) - int(1)), clamp(_S3.y + CROSS_0[k_0].y, int(0), int(h_0) - int(1)), int(0));

#line 69
        uint2 nId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S11)).xy), uint(((_S11)).z)).xy);
        if((nId_0.x) != _S7)
        {

#line 70
            _S1 = true;

#line 70
        }
        else
        {

#line 70
            _S1 = (nId_0.y) != (pId_0.y);

#line 70
        }

#line 70
        if(_S1)
        {

#line 71
            k_0 = k_0 + 1U;

#line 65
            continue;
        }

#line 73
        float varW_1 = varW_0 + 0.125f;

#line 73
        varSum_0 = varSum_0 + 0.125f * (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S11)).xy), uint(((_S11)).z))).w;

#line 73
        varW_0 = varW_1;

#line 65
        k_0 = k_0 + 1U;

#line 65
    }

#line 77
    float _S12 = _S4 * sqrt(max(varSum_0 / max(varW_0, 9.9999997473787516e-06f), 0.0f));

#line 77
    float _S13 = 1.4426950216293335f / max(_S12, 0.019999999552965164f * pDirL_0 + 0.0010000000474974513f);
    float _S14 = 1.4426950216293335f / max(_S12 * 1.6499999761581421f, 0.2199999988079071f * pIndL_0 + 0.059999998658895493f);
    float _S15 = 1.4426950216293335f / max(_S5 * pZ_0 * float(step_0), 9.9999997473787516e-05f);

#line 79
    float4 _S16 = float4(0.25f) ;



    float4 _S17 = _S16 * pDir_0;
    float4 _S18 = _S16 * pSpc_0;
    float4 _S19 = _S16 * pInd_0;
    float _S20 = 0.0625f * _S9;

#line 86
    int dy_0 = int(-1);

#line 86
    float4 sumDir_0 = _S17;

#line 86
    float4 sumSpc_0 = _S18;

#line 86
    float wDirSum_0 = 0.25f;

#line 86
    float sumVar_0 = _S20;

#line 86
    float4 sumInd_0 = _S19;

#line 86
    float wIndSum_0 = 0.25f;



    for(;;)
    {

#line 90
        if(dy_0 <= int(1))
        {
        }
        else
        {

#line 90
            break;
        }
        int ny_0 = _S3.y + dy_0 * step_0;
        if(ny_0 < int(0))
        {

#line 93
            _S1 = true;

#line 93
        }
        else
        {

#line 93
            _S1 = ny_0 >= int(h_0);

#line 93
        }

#line 93
        float4 sumDir_1;

#line 93
        float4 sumSpc_1;

#line 93
        float4 sumInd_1;

#line 93
        float wDirSum_1;

#line 93
        float sumVar_1;

#line 93
        float wIndSum_1;

#line 93
        if(_S1)
        {

#line 93
            sumDir_1 = sumDir_0;

#line 93
            sumSpc_1 = sumSpc_0;

#line 93
            wDirSum_1 = wDirSum_0;

#line 93
            sumVar_1 = sumVar_0;

#line 93
            sumInd_1 = sumInd_0;

#line 93
            wIndSum_1 = wIndSum_0;
            dy_0 = dy_0 + int(1);

#line 94
            sumDir_0 = sumDir_1;

#line 94
            sumSpc_0 = sumSpc_1;

#line 94
            wDirSum_0 = wDirSum_1;

#line 94
            sumVar_0 = sumVar_1;

#line 94
            sumInd_0 = sumInd_1;

#line 94
            wIndSum_0 = wIndSum_1;

#line 90
            continue;
        }

#line 90
        int dx_0 = int(-1);

#line 90
        sumDir_1 = sumDir_0;

#line 90
        sumSpc_1 = sumSpc_0;

#line 90
        wDirSum_1 = wDirSum_0;

#line 90
        sumVar_1 = sumVar_0;

#line 90
        float4 sumInd_2 = sumInd_0;

#line 90
        float wIndSum_2 = wIndSum_0;

#line 95
        for(;;)
        {

#line 95
            if(dx_0 <= int(1))
            {
            }
            else
            {

#line 95
                break;
            }

#line 95
            bool _S21;

            if(dx_0 == int(0))
            {

#line 97
                _S21 = dy_0 == int(0);

#line 97
            }
            else
            {

#line 97
                _S21 = false;

#line 97
            }

#line 97
            if(_S21)
            {

#line 97
                sumInd_1 = sumInd_2;

#line 97
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 98
                sumInd_2 = sumInd_1;

#line 98
                wIndSum_2 = wIndSum_1;

#line 95
                continue;
            }


            int nx_0 = _S3.x + dx_0 * step_0;

#line 99
            bool _S22;
            if(nx_0 < int(0))
            {

#line 100
                _S22 = true;

#line 100
            }
            else
            {

#line 100
                _S22 = nx_0 >= int(w_0);

#line 100
            }

#line 100
            if(_S22)
            {

#line 100
                sumInd_1 = sumInd_2;

#line 100
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 101
                sumInd_2 = sumInd_1;

#line 101
                wIndSum_2 = wIndSum_1;

#line 95
                continue;
            }

#line 102
            int3 _S23 = int3(nx_0, ny_0, int(0));

#line 102
            uint2 qId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S23)).xy), uint(((_S23)).z)).xy);

#line 102
            bool _S24;
            if((qId_0.x) != _S7)
            {

#line 103
                _S24 = true;

#line 103
            }
            else
            {

#line 103
                _S24 = (qId_0.y) != (pId_0.y);

#line 103
            }

#line 103
            if(_S24)
            {

#line 103
                sumInd_1 = sumInd_2;

#line 103
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 104
                sumInd_2 = sumInd_1;

#line 104
                wIndSum_2 = wIndSum_1;

#line 95
                continue;
            }

#line 106
            float4 qG_0 = (((&kernelContext_0)->guide_0).read(vec<uint,2>(((_S23)).xy), uint(((_S23)).z)));
            float _S25 = max(dot(_S8, qG_0.xyz), 0.0f);
            float nd2_0 = _S25 * _S25;
            float nd4_0 = nd2_0 * nd2_0;
            float nd8_0 = nd4_0 * nd4_0;

            float kBase_0 = gw_0[dx_0 + int(1)] * gw_0[dy_0 + int(1)] * exp2(- abs(pZ_0 - qG_0.w) * _S15);
            float _S26 = kBase_0 * nd8_0;

#line 113
            if(_S26 <= 9.99999997475242708e-07f)
            {

#line 113
                sumInd_1 = sumInd_2;

#line 113
                wIndSum_1 = wIndSum_2;
                dx_0 = dx_0 + int(1);

#line 114
                sumInd_2 = sumInd_1;

#line 114
                wIndSum_2 = wIndSum_1;

#line 95
                continue;
            }

#line 116
            float nd16_0 = nd8_0 * nd8_0;
            float nd32_0 = nd16_0 * nd16_0;


            float4 qDir_0 = (((&kernelContext_0)->inDirect_0).read(vec<uint,2>(((_S23)).xy), uint(((_S23)).z)));
            float4 qSpc_0 = (((&kernelContext_0)->inSpec_0).read(vec<uint,2>(((_S23)).xy), uint(((_S23)).z)));
            float wD_0 = kBase_0 * (nd32_0 * nd32_0) * exp2(- abs(pDirL_0 - lum_0(qDir_0.xyz + qSpc_0.xyz)) * _S13);

#line 122
            float4 sumDir_2;

#line 122
            float4 sumSpc_2;

#line 122
            float wDirSum_2;

#line 122
            float sumVar_2;
            if(wD_0 > 9.99999997475242708e-07f)
            {

#line 123
                float4 _S27 = float4(wD_0) ;


                float4 sumSpc_3 = sumSpc_1 + _S27 * qSpc_0;
                float wDirSum_3 = wDirSum_1 + wD_0;
                float sumVar_3 = sumVar_1 + wD_0 * wD_0 * (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S23)).xy), uint(((_S23)).z))).w;

#line 128
                sumDir_2 = sumDir_1 + _S27 * qDir_0;

#line 128
                sumSpc_2 = sumSpc_3;

#line 128
                wDirSum_2 = wDirSum_3;

#line 128
                sumVar_2 = sumVar_3;

#line 123
            }
            else
            {

#line 123
                sumDir_2 = sumDir_1;

#line 123
                sumSpc_2 = sumSpc_1;

#line 123
                wDirSum_2 = wDirSum_1;

#line 123
                sumVar_2 = sumVar_1;

#line 123
            }

#line 130
            if(hasIndirect_0)
            {
                float4 qInd_0 = (((&kernelContext_0)->inIndirect_0).read(vec<uint,2>(((_S23)).xy), uint(((_S23)).z)));
                float wI_0 = _S26 * exp2(- abs(pIndL_0 - lum_0(qInd_0.xyz)) * _S14);
                if(wI_0 > 9.99999997475242708e-07f)
                {

                    float wIndSum_3 = wIndSum_2 + wI_0;

#line 137
                    sumInd_1 = sumInd_2 + float4(wI_0)  * qInd_0;

#line 137
                    wIndSum_1 = wIndSum_3;

#line 134
                }
                else
                {

#line 134
                    sumInd_1 = sumInd_2;

#line 134
                    wIndSum_1 = wIndSum_2;

#line 134
                }

#line 130
            }
            else
            {

#line 130
                sumInd_1 = sumInd_2;

#line 130
                wIndSum_1 = wIndSum_2;

#line 130
            }

#line 130
            sumDir_1 = sumDir_2;

#line 130
            sumSpc_1 = sumSpc_2;

#line 130
            wDirSum_1 = wDirSum_2;

#line 130
            sumVar_1 = sumVar_2;

#line 95
            dx_0 = dx_0 + int(1);

#line 95
            sumInd_2 = sumInd_1;

#line 95
            wIndSum_2 = wIndSum_1;

#line 95
        }

#line 95
        sumInd_1 = sumInd_2;

#line 95
        wIndSum_1 = wIndSum_2;

#line 90
        dy_0 = dy_0 + int(1);

#line 90
        sumDir_0 = sumDir_1;

#line 90
        sumSpc_0 = sumSpc_1;

#line 90
        wDirSum_0 = wDirSum_1;

#line 90
        sumVar_0 = sumVar_1;

#line 90
        sumInd_0 = sumInd_1;

#line 90
        wIndSum_0 = wIndSum_1;

#line 90
    }

#line 143
    float invD_0 = 1.0f / max(wDirSum_0, 9.99999997475242708e-07f);
    float invI_0 = 1.0f / max(wIndSum_0, 9.99999997475242708e-07f);

#line 144
    float4 _S28 = float4(invD_0) ;
    (&kernelContext_0)->outDirect_0.write(sumDir_0 * _S28,_S2);
    if(hasIndirect_0)
    {

#line 146
        pInd_0 = sumInd_0 * float4(invI_0) ;

#line 146
    }
    else
    {

#line 146
        pInd_0 = float4(0.0f) ;

#line 146
    }

#line 146
    (&kernelContext_0)->outIndirect_0.write(pInd_0,_S2);
    (&kernelContext_0)->outSpec_0.write(sumSpc_0 * _S28,_S2);
    (&kernelContext_0)->outMoments_0.write(float4(pMom_0.xyz, sumVar_0 * invD_0 * invD_0),_S2);
    return;
}

