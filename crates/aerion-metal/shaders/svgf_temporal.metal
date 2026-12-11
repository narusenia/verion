#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 28 "shaders/aerion/svgf_temporal.slang"
float lum_0(float3 c_0)
{

#line 28
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 29
float3 toLog_0(float3 c_1)
{

#line 29
    return log(float3(1.0f)  + max(c_1, float3(0.0f) ));
}


#line 30
float3 fromLog_0(float3 y_0)
{

#line 30
    return max(exp(y_0) - float3(1.0f) , float3(0.0f) );
}


#line 19
struct KernelContext_0
{
    uint device* params_0;
    texture2d<float, access::sample> curDirect_0;
    texture2d<float, access::sample> curIndirect_0;
    texture2d<float, access::sample> curSpec_0;
    texture2d<float, access::sample> curGuide_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::read_write> outDirect_0;
    texture2d<float, access::read_write> outIndirect_0;
    texture2d<float, access::read_write> outSpec_0;
    texture2d<float, access::read_write> outMoments_0;
    float device* curMotion_0;
    texture2d<uint, access::sample> prevIds_0;
    texture2d<float, access::sample> prevGuide_0;
    texture2d<float, access::sample> prevDirect_0;
    texture2d<float, access::sample> prevIndirect_0;
    texture2d<float, access::sample> prevSpec_0;
    texture2d<float, access::sample> prevMoments_0;
};


#line 34
[[kernel]] void svgf_temporal(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<float, access::sample> curDirect_1 [[texture(0)]], texture2d<float, access::sample> curIndirect_1 [[texture(1)]], texture2d<float, access::sample> curSpec_1 [[texture(2)]], texture2d<float, access::sample> curGuide_1 [[texture(3)]], texture2d<uint, access::sample> curIds_1 [[texture(4)]], texture2d<float, access::read_write> outDirect_1 [[texture(11)]], texture2d<float, access::read_write> outIndirect_1 [[texture(12)]], texture2d<float, access::read_write> outSpec_1 [[texture(13)]], texture2d<float, access::read_write> outMoments_1 [[texture(14)]], float device* curMotion_1 [[buffer(1)]], texture2d<uint, access::sample> prevIds_1 [[texture(10)]], texture2d<float, access::sample> prevGuide_1 [[texture(9)]], texture2d<float, access::sample> prevDirect_1 [[texture(5)]], texture2d<float, access::sample> prevIndirect_1 [[texture(6)]], texture2d<float, access::sample> prevSpec_1 [[texture(7)]], texture2d<float, access::sample> prevMoments_1 [[texture(8)]])
{

#line 34
    float lM1_0;

#line 34
    thread KernelContext_0 kernelContext_0;

#line 34
    (&kernelContext_0)->params_0 = params_1;

#line 34
    (&kernelContext_0)->curDirect_0 = curDirect_1;

#line 34
    (&kernelContext_0)->curIndirect_0 = curIndirect_1;

#line 34
    (&kernelContext_0)->curSpec_0 = curSpec_1;

#line 34
    (&kernelContext_0)->curGuide_0 = curGuide_1;

#line 34
    (&kernelContext_0)->curIds_0 = curIds_1;

#line 34
    (&kernelContext_0)->outDirect_0 = outDirect_1;

#line 34
    (&kernelContext_0)->outIndirect_0 = outIndirect_1;

#line 34
    (&kernelContext_0)->outSpec_0 = outSpec_1;

#line 34
    (&kernelContext_0)->outMoments_0 = outMoments_1;

#line 34
    (&kernelContext_0)->curMotion_0 = curMotion_1;

#line 34
    (&kernelContext_0)->prevIds_0 = prevIds_1;

#line 34
    (&kernelContext_0)->prevGuide_0 = prevGuide_1;

#line 34
    (&kernelContext_0)->prevDirect_0 = prevDirect_1;

#line 34
    (&kernelContext_0)->prevIndirect_0 = prevIndirect_1;

#line 34
    (&kernelContext_0)->prevSpec_0 = prevSpec_1;

#line 34
    (&kernelContext_0)->prevMoments_0 = prevMoments_1;

    uint w_0 = params_1[0U];
    uint h_0 = params_1[1U];
    uint _S1 = tid_0.x;

#line 38
    bool valid_0;

#line 38
    if(_S1 >= w_0)
    {

#line 38
        valid_0 = true;

#line 38
    }
    else
    {

#line 38
        valid_0 = (tid_0.y) >= h_0;

#line 38
    }

#line 38
    if(valid_0)
    {

#line 39
        return;
    }
    uint2 _S2 = tid_0.xy;

#line 41
    int2 _S3 = int2(_S2);
    uint _S4 = tid_0.y;

#line 42
    uint pixel_0 = _S4 * w_0 + _S1;
    bool hasHistory_0 = (&kernelContext_0)->params_0[2U] != 0U;
    uint _S5 = max((&kernelContext_0)->params_0[3U], 1U);

    int3 _S6 = int3(_S3, int(0));

#line 46
    float4 cDir_0 = (((&kernelContext_0)->curDirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
    float4 cInd_0 = (((&kernelContext_0)->curIndirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
    float4 cSpc_0 = (((&kernelContext_0)->curSpec_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
    float4 cGuide_0 = (((&kernelContext_0)->curGuide_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
    uint2 cId_0 = (((&kernelContext_0)->curIds_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)).xy);


    float curL_0 = lum_0(cDir_0.xyz + cInd_0.xyz + cSpc_0.xyz);

    uint _S7 = cId_0.x;

#line 55
    if(_S7 == 0U)
    {
        (&kernelContext_0)->outDirect_0.write(cDir_0,_S2);
        (&kernelContext_0)->outIndirect_0.write(cInd_0,_S2);
        (&kernelContext_0)->outSpec_0.write(cSpc_0,_S2);
        (&kernelContext_0)->outMoments_0.write(float4(curL_0, curL_0 * curL_0, 1.0f, 0.0f),_S2);
        return;
    }


    float3 _S8 = float3(0.0f) ;

#line 65
    int dy_0 = int(-1);

#line 65
    float3 logM1_0 = _S8;

#line 65
    float3 logM2_0 = _S8;

#line 65
    float lM1_1 = 0.0f;

#line 65
    float lM2_0 = 0.0f;

#line 65
    float nCount_0 = 0.0f;

#line 70
    for(;;)
    {

#line 70
        if(dy_0 <= int(1))
        {
        }
        else
        {

#line 70
            break;
        }
        int _S9 = clamp(_S3.y + dy_0, int(0), int(h_0) - int(1));

#line 72
        int dx_0 = int(-1);

#line 72
        float3 logM1_1 = logM1_0;

#line 72
        float3 logM2_1 = logM2_0;

#line 72
        lM1_0 = lM1_1;

#line 72
        float lM2_1 = lM2_0;

#line 72
        float nCount_1 = nCount_0;
        for(;;)
        {

#line 73
            if(dx_0 <= int(1))
            {
            }
            else
            {

#line 73
                break;
            }

            int3 _S10 = int3(clamp(_S3.x + dx_0, int(0), int(w_0) - int(1)), _S9, int(0));

#line 76
            uint2 nId_0 = (((&kernelContext_0)->curIds_0).read(vec<uint,2>(((_S10)).xy), uint(((_S10)).z)).xy);
            if((nId_0.x) != _S7)
            {

#line 77
                valid_0 = true;

#line 77
            }
            else
            {

#line 77
                valid_0 = (nId_0.y) != (cId_0.y);

#line 77
            }

#line 77
            if(valid_0)
            {

#line 78
                dx_0 = dx_0 + int(1);

#line 73
                continue;
            }

#line 81
            float3 d_0 = (((&kernelContext_0)->curDirect_0).read(vec<uint,2>(((_S10)).xy), uint(((_S10)).z))).xyz + (((&kernelContext_0)->curIndirect_0).read(vec<uint,2>(((_S10)).xy), uint(((_S10)).z))).xyz + (((&kernelContext_0)->curSpec_0).read(vec<uint,2>(((_S10)).xy), uint(((_S10)).z))).xyz;
            float3 lc_0 = toLog_0(d_0);
            float ll_0 = lum_0(d_0);

            float3 logM2_2 = logM2_1 + lc_0 * lc_0;
            float lM1_2 = lM1_0 + ll_0;
            float lM2_2 = lM2_1 + ll_0 * ll_0;
            float nCount_2 = nCount_1 + 1.0f;

#line 88
            logM1_1 = logM1_1 + lc_0;

#line 88
            logM2_1 = logM2_2;

#line 88
            lM1_0 = lM1_2;

#line 88
            lM2_1 = lM2_2;

#line 88
            nCount_1 = nCount_2;

#line 73
            dx_0 = dx_0 + int(1);

#line 73
        }

#line 70
        dy_0 = dy_0 + int(1);

#line 70
        logM1_0 = logM1_1;

#line 70
        logM2_0 = logM2_1;

#line 70
        lM1_1 = lM1_0;

#line 70
        lM2_0 = lM2_1;

#line 70
        nCount_0 = nCount_1;

#line 70
    }

#line 91
    float _S11 = max(nCount_0, 1.0f);

#line 91
    float3 _S12 = float3(_S11) ;
    float3 logMean_0 = logM1_0 / _S12;
    float3 logStd_0 = sqrt(max(logM2_0 / _S12 - logMean_0 * logMean_0, _S8));
    float _S13 = max(lM2_0 / _S11 - lM1_1 / _S11 * (lM1_1 / _S11), 0.0f);


    thread float4 hDir_0 = cDir_0;
    thread float4 hInd_0 = cInd_0;
    thread float4 hSpc_0 = cSpc_0;
    float _S14 = curL_0 * curL_0;

#line 100
    float4 _S15 = float4(curL_0, _S14, 0.0f, 0.0f);

#line 100
    float4 hMom_0;

    if(hasHistory_0)
    {
        uint _S16 = 2U * pixel_0;

        float2 f_0 = float2(float(_S1) + 0.5f, float(_S4) + 0.5f) + float2((&kernelContext_0)->curMotion_0[_S16], (&kernelContext_0)->curMotion_0[_S16 + 1U]) - float2(0.5f, 0.5f);
        float _S17 = f_0.x;

#line 107
        int x0_0 = int(floor(_S17));
        float _S18 = f_0.y;

#line 108
        int y0_0 = int(floor(_S18));
        float fx_0 = _S17 - float(x0_0);
        float fy_0 = _S18 - float(y0_0);


        float _S19 = 1.0f - fx_0;

#line 113
        float _S20 = 1.0f - fy_0;

#line 112
        array<float, int(4)> _S21 = { { _S19 * _S20, fx_0 * _S20, _S19 * fy_0, fx_0 * fy_0 } };

#line 118
        array<int2, int(4)> _S22 = { { int2(int(0), int(0)), int2(int(1), int(0)), int2(int(0), int(1)), int2(int(1), int(1)) } };

        float4 _S23 = float4(0.0f) ;

#line 125
        float3 _S24 = cGuide_0.xyz;
        float _S25 = cGuide_0.w;

#line 126
        uint t_0 = 0U;

#line 126
        lM1_0 = 0.0f;

#line 126
        float4 accDir_0 = _S23;

#line 126
        float4 accInd_0 = _S23;

#line 126
        float4 accSpc_0 = _S23;

#line 126
        float4 accMom_0 = _S23;

        for(;;)
        {

#line 128
            if(t_0 < 4U)
            {
            }
            else
            {

#line 128
                break;
            }
            int px_0 = x0_0 + _S22[t_0].x;
            int py_0 = y0_0 + _S22[t_0].y;
            if(px_0 < int(0))
            {

#line 132
                valid_0 = true;

#line 132
            }
            else
            {

#line 132
                valid_0 = px_0 >= int(w_0);

#line 132
            }

#line 132
            bool _S26;

#line 132
            if(valid_0)
            {

#line 132
                _S26 = true;

#line 132
            }
            else
            {

#line 132
                _S26 = py_0 < int(0);

#line 132
            }

#line 132
            bool _S27;

#line 132
            if(_S26)
            {

#line 132
                _S27 = true;

#line 132
            }
            else
            {

#line 132
                _S27 = py_0 >= int(h_0);

#line 132
            }

#line 132
            if(_S27)
            {

#line 133
                t_0 = t_0 + 1U;

#line 128
                continue;
            }

#line 134
            int3 _S28 = int3(px_0, py_0, int(0));

#line 134
            uint2 pId_0 = (((&kernelContext_0)->prevIds_0).read(vec<uint,2>(((_S28)).xy), uint(((_S28)).z)).xy);

#line 134
            bool _S29;
            if((pId_0.x) != _S7)
            {

#line 135
                _S29 = true;

#line 135
            }
            else
            {

#line 135
                _S29 = (pId_0.y) != (cId_0.y);

#line 135
            }

#line 135
            if(_S29)
            {

#line 136
                t_0 = t_0 + 1U;

#line 128
                continue;
            }

#line 137
            float4 pG_0 = (((&kernelContext_0)->prevGuide_0).read(vec<uint,2>(((_S28)).xy), uint(((_S28)).z)));
            if((dot(pG_0.xyz, _S24)) < 0.89999997615814209f)
            {

#line 139
                t_0 = t_0 + 1U;

#line 128
                continue;
            }

#line 140
            if((abs(pG_0.w - _S25)) > (max(0.05000000074505806f * _S25, 0.019999999552965164f)))
            {

#line 141
                t_0 = t_0 + 1U;

#line 128
                continue;
            }

#line 128
            float4 _S30 = float4(_S21[t_0]) ;

#line 144
            float4 accDir_1 = accDir_0 + _S30 * (((&kernelContext_0)->prevDirect_0).read(vec<uint,2>(((_S28)).xy), uint(((_S28)).z)));
            float4 accInd_1 = accInd_0 + _S30 * (((&kernelContext_0)->prevIndirect_0).read(vec<uint,2>(((_S28)).xy), uint(((_S28)).z)));
            float4 accSpc_1 = accSpc_0 + _S30 * (((&kernelContext_0)->prevSpec_0).read(vec<uint,2>(((_S28)).xy), uint(((_S28)).z)));
            float4 accMom_1 = accMom_0 + _S30 * (((&kernelContext_0)->prevMoments_0).read(vec<uint,2>(((_S28)).xy), uint(((_S28)).z)));

#line 147
            lM1_0 = lM1_0 + _S21[t_0];

#line 147
            accDir_0 = accDir_1;

#line 147
            accInd_0 = accInd_1;

#line 147
            accSpc_0 = accSpc_1;

#line 147
            accMom_0 = accMom_1;

#line 128
            t_0 = t_0 + 1U;

#line 128
        }

#line 149
        bool _S31 = lM1_0 > 9.9999997473787516e-05f;

#line 149
        if(_S31)
        {

#line 149
            float4 _S32 = float4((1.0f / lM1_0)) ;


            hDir_0 = accDir_0 * _S32;
            hInd_0 = accInd_0 * _S32;
            hSpc_0 = accSpc_0 * _S32;

#line 154
            hMom_0 = accMom_0 * _S32;

#line 149
        }
        else
        {

#line 149
            hMom_0 = _S15;

#line 149
        }

#line 149
        valid_0 = _S31;

#line 102
    }
    else
    {

#line 102
        valid_0 = false;

#line 102
        hMom_0 = _S15;

#line 102
    }

#line 160
    if(!valid_0)
    {
        (&kernelContext_0)->outDirect_0.write(cDir_0,_S2);
        (&kernelContext_0)->outIndirect_0.write(cInd_0,_S2);
        (&kernelContext_0)->outSpec_0.write(cSpc_0,_S2);
        (&kernelContext_0)->outMoments_0.write(float4(curL_0, _S14, 1.0f, _S13),_S2);
        return;
    }


    float3 histTotal_0 = hDir_0.xyz + hInd_0.xyz + hSpc_0.xyz;
    float3 logHist_0 = toLog_0(histTotal_0);
    float3 _S33 = max(logStd_0 * float3(1.75f) , float3(0.039999999105930328f) );
    float3 clampedLog_0 = clamp(logHist_0, logMean_0 - _S33, logMean_0 + _S33);
    float clampDelta_0 = length(logHist_0 - clampedLog_0);

    thread float3 scale_0 = fromLog_0(clampedLog_0) / max(histTotal_0, float3(9.9999997473787516e-06f) );
    if((histTotal_0.x) <= 9.9999997473787516e-06f)
    {

#line 177
        scale_0.x = 1.0f;

#line 177
    }
    if((histTotal_0.y) <= 9.9999997473787516e-06f)
    {

#line 178
        scale_0.y = 1.0f;

#line 178
    }
    if((histTotal_0.z) <= 9.9999997473787516e-06f)
    {

#line 179
        scale_0.z = 1.0f;

#line 179
    }
    hDir_0.xyz = hDir_0.xyz * scale_0;
    hInd_0.xyz = hInd_0.xyz * scale_0;
    hSpc_0.xyz = hSpc_0.xyz * scale_0;

    float _S34 = float(_S5);

#line 184
    float _S35 = min(hMom_0.z + 1.0f, _S34);
    float minAlpha_0 = 1.0f / _S34;

    float alpha_0 = clamp(max(1.0f / _S35, minAlpha_0) + min(clampDelta_0 * 0.64999997615814209f, 0.5f), minAlpha_0, 0.85000002384185791f);

    float4 _S36 = float4(alpha_0) ;

#line 189
    float4 bDir_0 = mix(hDir_0, cDir_0, _S36);
    float4 bInd_0 = mix(hInd_0, cInd_0, _S36);
    float4 bSpc_0 = mix(hSpc_0, cSpc_0, _S36);
    float newM1_0 = mix(hMom_0.x, curL_0, alpha_0);
    float newM2_0 = mix(hMom_0.y, _S14, alpha_0);
    if(_S35 < 4.0f)
    {

#line 194
        lM1_0 = max(_S13, max(newM2_0 - newM1_0 * newM1_0, 0.0f));

#line 194
    }
    else
    {

#line 194
        lM1_0 = max(newM2_0 - newM1_0 * newM1_0, 0.0f);

#line 194
    }

    (&kernelContext_0)->outDirect_0.write(bDir_0,_S2);
    (&kernelContext_0)->outIndirect_0.write(bInd_0,_S2);
    (&kernelContext_0)->outSpec_0.write(bSpc_0,_S2);
    (&kernelContext_0)->outMoments_0.write(float4(newM1_0, newM2_0, _S35, lM1_0),_S2);
    return;
}

