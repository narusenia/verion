#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 61 "shaders/aerion/svgf_atrous.slang"
constant array<float, int(3)> gw_0 = { { 0.25f, 0.5f, 0.25f } };

#line 21
float lum_0(float3 c_0)
{

#line 21
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 13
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


#line 25
[[kernel]] void svgf_atrous(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<uint, access::sample> ids_1 [[texture(5)]], texture2d<float, access::sample> inDirect_1 [[texture(0)]], texture2d<float, access::sample> inIndirect_1 [[texture(1)]], texture2d<float, access::sample> inSpec_1 [[texture(2)]], texture2d<float, access::sample> inMoments_1 [[texture(3)]], texture2d<float, access::read_write> outDirect_1 [[texture(6)]], texture2d<float, access::read_write> outIndirect_1 [[texture(7)]], texture2d<float, access::read_write> outSpec_1 [[texture(8)]], texture2d<float, access::read_write> outMoments_1 [[texture(9)]], texture2d<float, access::sample> guide_1 [[texture(4)]])
{

#line 25
    int dx_0;

#line 25
    float varSum_0;

#line 25
    float varW_0;

#line 25
    thread KernelContext_0 kernelContext_0;

#line 25
    (&kernelContext_0)->params_0 = params_1;

#line 25
    (&kernelContext_0)->ids_0 = ids_1;

#line 25
    (&kernelContext_0)->inDirect_0 = inDirect_1;

#line 25
    (&kernelContext_0)->inIndirect_0 = inIndirect_1;

#line 25
    (&kernelContext_0)->inSpec_0 = inSpec_1;

#line 25
    (&kernelContext_0)->inMoments_0 = inMoments_1;

#line 25
    (&kernelContext_0)->outDirect_0 = outDirect_1;

#line 25
    (&kernelContext_0)->outIndirect_0 = outIndirect_1;

#line 25
    (&kernelContext_0)->outSpec_0 = outSpec_1;

#line 25
    (&kernelContext_0)->outMoments_0 = outMoments_1;

#line 25
    (&kernelContext_0)->guide_0 = guide_1;

    uint w_0 = params_1[0U];
    uint h_0 = params_1[1U];

#line 28
    bool _S1;
    if((tid_0.x) >= w_0)
    {

#line 29
        _S1 = true;

#line 29
    }
    else
    {

#line 29
        _S1 = (tid_0.y) >= h_0;

#line 29
    }

#line 29
    if(_S1)
    {

#line 30
        return;
    }
    uint2 _S2 = tid_0.xy;

#line 32
    int2 _S3 = int2(_S2);
    int step_0 = int(max((&kernelContext_0)->params_0[2U], 1U));
    float _S4 = max((as_type<float>(((&kernelContext_0)->params_0[4U]))), 0.10000000149011612f);
    float _S5 = max((as_type<float>(((&kernelContext_0)->params_0[5U]))), 1.0f);
    float _S6 = max((as_type<float>(((&kernelContext_0)->params_0[6U]))), 0.0010000000474974513f);

    int3 _S7 = int3(_S3, int(0));

#line 38
    uint2 pId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)).xy);
    float4 pDir_0 = (((&kernelContext_0)->inDirect_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));
    float4 pInd_0 = (((&kernelContext_0)->inIndirect_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));
    float4 pSpc_0 = (((&kernelContext_0)->inSpec_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));
    float4 pMom_0 = (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));

    uint _S8 = pId_0.x;

#line 44
    if(_S8 == 0U)
    {
        (&kernelContext_0)->outDirect_0.write(pDir_0,_S2);
        (&kernelContext_0)->outIndirect_0.write(pInd_0,_S2);
        (&kernelContext_0)->outSpec_0.write(pSpc_0,_S2);
        (&kernelContext_0)->outMoments_0.write(pMom_0,_S2);
        return;
    }

    float4 pG_0 = (((&kernelContext_0)->guide_0).read(vec<uint,2>(((_S7)).xy), uint(((_S7)).z)));
    float3 _S9 = pG_0.xyz;
    float pZ_0 = pG_0.w;
    float _S10 = lum_0(pDir_0.xyz + pInd_0.xyz + pSpc_0.xyz);

#line 56
    int dy_0 = int(-1);

#line 56
    float varSum_1 = 0.0f;

#line 56
    float varW_1 = 0.0f;

#line 62
    for(;;)
    {

#line 62
        if(dy_0 <= int(1))
        {
        }
        else
        {

#line 62
            break;
        }
        int _S11 = clamp(_S3.y + dy_0, int(0), int(h_0) - int(1));

#line 64
        dx_0 = int(-1);

#line 64
        varSum_0 = varSum_1;

#line 64
        varW_0 = varW_1;
        for(;;)
        {

#line 65
            if(dx_0 <= int(1))
            {
            }
            else
            {

#line 65
                break;
            }

            int3 _S12 = int3(clamp(_S3.x + dx_0, int(0), int(w_0) - int(1)), _S11, int(0));

#line 68
            uint2 nId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S12)).xy), uint(((_S12)).z)).xy);
            if((nId_0.x) != _S8)
            {

#line 69
                _S1 = true;

#line 69
            }
            else
            {

#line 69
                _S1 = (nId_0.y) != (pId_0.y);

#line 69
            }

#line 69
            if(_S1)
            {

#line 70
                dx_0 = dx_0 + int(1);

#line 65
                continue;
            }

#line 71
            float kw_0 = gw_0[dx_0 + int(1)] * gw_0[dy_0 + int(1)];

            float varW_2 = varW_0 + kw_0;

#line 73
            varSum_0 = varSum_0 + kw_0 * (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S12)).xy), uint(((_S12)).z))).w;

#line 73
            varW_0 = varW_2;

#line 65
            dx_0 = dx_0 + int(1);

#line 65
        }

#line 62
        dy_0 = dy_0 + int(1);

#line 62
        varSum_1 = varSum_0;

#line 62
        varW_1 = varW_0;

#line 62
    }

#line 77
    float _S13 = _S4 * sqrt(max(varSum_1 / max(varW_1, 9.9999997473787516e-06f), 0.0f)) + 9.9999997473787516e-05f;
    float _S14 = max(_S6 * pZ_0 * float(step_0), 9.9999997473787516e-05f);

    float4 _S15 = float4(0.0f) ;

#line 80
    dy_0 = int(-1);

#line 80
    float4 sumDir_0 = _S15;

#line 80
    float4 sumInd_0 = _S15;

#line 80
    float4 sumSpc_0 = _S15;

#line 80
    varSum_0 = 0.0f;

#line 80
    varW_0 = 0.0f;

#line 86
    for(;;)
    {

#line 86
        if(dy_0 <= int(1))
        {
        }
        else
        {

#line 86
            break;
        }
        int ny_0 = _S3.y + dy_0 * step_0;
        if(ny_0 < int(0))
        {

#line 89
            _S1 = true;

#line 89
        }
        else
        {

#line 89
            _S1 = ny_0 >= int(h_0);

#line 89
        }

#line 89
        float sumVar_0;

#line 89
        float sumW_0;

#line 89
        float4 sumDir_1;

#line 89
        float4 sumInd_1;

#line 89
        float4 sumSpc_1;

#line 89
        if(_S1)
        {

#line 89
            sumDir_1 = sumDir_0;

#line 89
            sumInd_1 = sumInd_0;

#line 89
            sumSpc_1 = sumSpc_0;

#line 89
            sumVar_0 = varSum_0;

#line 89
            sumW_0 = varW_0;
            dy_0 = dy_0 + int(1);

#line 90
            sumDir_0 = sumDir_1;

#line 90
            sumInd_0 = sumInd_1;

#line 90
            sumSpc_0 = sumSpc_1;

#line 90
            varSum_0 = sumVar_0;

#line 90
            varW_0 = sumW_0;

#line 86
            continue;
        }

#line 86
        dx_0 = int(-1);

#line 86
        sumDir_1 = sumDir_0;

#line 86
        sumInd_1 = sumInd_0;

#line 86
        sumSpc_1 = sumSpc_0;

#line 86
        sumVar_0 = varSum_0;

#line 86
        sumW_0 = varW_0;

#line 91
        for(;;)
        {

#line 91
            if(dx_0 <= int(1))
            {
            }
            else
            {

#line 91
                break;
            }
            int nx_0 = _S3.x + dx_0 * step_0;

#line 93
            bool _S16;
            if(nx_0 < int(0))
            {

#line 94
                _S16 = true;

#line 94
            }
            else
            {

#line 94
                _S16 = nx_0 >= int(w_0);

#line 94
            }

#line 94
            if(_S16)
            {

#line 95
                dx_0 = dx_0 + int(1);

#line 91
                continue;
            }



            int3 _S17 = int3(nx_0, ny_0, int(0));

#line 96
            uint2 qId_0 = (((&kernelContext_0)->ids_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z)).xy);

#line 96
            bool _S18;
            if((qId_0.x) != _S8)
            {

#line 97
                _S18 = true;

#line 97
            }
            else
            {

#line 97
                _S18 = (qId_0.y) != (pId_0.y);

#line 97
            }

#line 97
            if(_S18)
            {

#line 98
                dx_0 = dx_0 + int(1);

#line 91
                continue;
            }

#line 100
            float4 qDir_0 = (((&kernelContext_0)->inDirect_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z)));
            float4 qInd_0 = (((&kernelContext_0)->inIndirect_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z)));
            float4 qSpc_0 = (((&kernelContext_0)->inSpec_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z)));
            float wt_0 = gw_0[dx_0 + int(1)] * gw_0[dy_0 + int(1)];

#line 103
            bool _S19;
            if(dx_0 != int(0))
            {

#line 104
                _S19 = true;

#line 104
            }
            else
            {

#line 104
                _S19 = dy_0 != int(0);

#line 104
            }

#line 104
            float wt_1;

#line 104
            if(_S19)
            {
                float4 qG_0 = (((&kernelContext_0)->guide_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z)));

#line 106
                wt_1 = wt_0 * (pow(max(dot(_S9, qG_0.xyz), 0.0f), _S5) * exp(- abs(pZ_0 - qG_0.w) / _S14) * exp(- abs(_S10 - lum_0(qDir_0.xyz + qInd_0.xyz + qSpc_0.xyz)) / _S13));

#line 104
            }
            else
            {

#line 104
                wt_1 = wt_0;

#line 104
            }

#line 112
            if(wt_1 <= 9.99999997475242708e-07f)
            {

#line 113
                dx_0 = dx_0 + int(1);

#line 91
                continue;
            }

#line 116
            float4 sumInd_2 = sumInd_1 + float4(wt_1)  * qInd_0;
            float4 sumSpc_2 = sumSpc_1 + float4(wt_1)  * qSpc_0;
            float sumVar_1 = sumVar_0 + wt_1 * wt_1 * (((&kernelContext_0)->inMoments_0).read(vec<uint,2>(((_S17)).xy), uint(((_S17)).z))).w;
            float sumW_1 = sumW_0 + wt_1;

#line 119
            sumDir_1 = sumDir_1 + float4(wt_1)  * qDir_0;

#line 119
            sumInd_1 = sumInd_2;

#line 119
            sumSpc_1 = sumSpc_2;

#line 119
            sumVar_0 = sumVar_1;

#line 119
            sumW_0 = sumW_1;

#line 91
            dx_0 = dx_0 + int(1);

#line 91
        }

#line 86
        dy_0 = dy_0 + int(1);

#line 86
        sumDir_0 = sumDir_1;

#line 86
        sumInd_0 = sumInd_1;

#line 86
        sumSpc_0 = sumSpc_1;

#line 86
        varSum_0 = sumVar_0;

#line 86
        varW_0 = sumW_0;

#line 86
    }

#line 123
    float invW_0 = 1.0f / max(varW_0, 9.99999997475242708e-07f);

#line 123
    float4 _S20 = float4(invW_0) ;
    (&kernelContext_0)->outDirect_0.write(sumDir_0 * _S20,_S2);
    (&kernelContext_0)->outIndirect_0.write(sumInd_0 * _S20,_S2);
    (&kernelContext_0)->outSpec_0.write(sumSpc_0 * _S20,_S2);
    (&kernelContext_0)->outMoments_0.write(float4(pMom_0.xyz, varSum_0 * invW_0 * invW_0),_S2);
    return;
}

