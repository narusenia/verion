#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 161 "shaders/aerion/svgf_temporal.slang"
constant array<int2, int(4)> CROSS_0 = { { int2(int(-1), int(0)), int2(int(1), int(0)), int2(int(0), int(-1)), int2(int(0), int(1)) } };

#line 29
float lum_0(float3 c_0)
{

#line 29
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 9
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::sample> curDirect_0;
    texture2d<float, access::sample> curIndirect_0;
    texture2d<float, access::sample> curSpec_0;
    texture2d<float, access::read_write> outDirect_0;
    texture2d<float, access::read_write> outIndirect_0;
    texture2d<float, access::read_write> outSpec_0;
    texture2d<float, access::read_write> outMoments_0;
    texture2d<float, access::sample> curGuide_0;
    texture2d<uint, access::sample> prevIds_0;
    texture2d<float, access::sample> prevGuide_0;
    texture2d<float, access::sample> prevDirect_0;
    texture2d<float, access::sample> prevIndirect_0;
    texture2d<float, access::sample> prevSpec_0;
    texture2d<float, access::sample> prevMoments_0;
    float device* curMotion_0;
};




[[kernel]] void svgf_temporal(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<uint, access::sample> curIds_1 [[texture(4)]], texture2d<float, access::sample> curDirect_1 [[texture(0)]], texture2d<float, access::sample> curIndirect_1 [[texture(1)]], texture2d<float, access::sample> curSpec_1 [[texture(2)]], texture2d<float, access::read_write> outDirect_1 [[texture(11)]], texture2d<float, access::read_write> outIndirect_1 [[texture(12)]], texture2d<float, access::read_write> outSpec_1 [[texture(13)]], texture2d<float, access::read_write> outMoments_1 [[texture(14)]], texture2d<float, access::sample> curGuide_1 [[texture(3)]], texture2d<uint, access::sample> prevIds_1 [[texture(10)]], texture2d<float, access::sample> prevGuide_1 [[texture(9)]], texture2d<float, access::sample> prevDirect_1 [[texture(5)]], texture2d<float, access::sample> prevIndirect_1 [[texture(6)]], texture2d<float, access::sample> prevSpec_1 [[texture(7)]], texture2d<float, access::sample> prevMoments_1 [[texture(8)]], float device* curMotion_1 [[buffer(1)]])
{

#line 33
    thread KernelContext_0 kernelContext_0;

#line 33
    (&kernelContext_0)->params_0 = params_1;

#line 33
    (&kernelContext_0)->curIds_0 = curIds_1;

#line 33
    (&kernelContext_0)->curDirect_0 = curDirect_1;

#line 33
    (&kernelContext_0)->curIndirect_0 = curIndirect_1;

#line 33
    (&kernelContext_0)->curSpec_0 = curSpec_1;

#line 33
    (&kernelContext_0)->outDirect_0 = outDirect_1;

#line 33
    (&kernelContext_0)->outIndirect_0 = outIndirect_1;

#line 33
    (&kernelContext_0)->outSpec_0 = outSpec_1;

#line 33
    (&kernelContext_0)->outMoments_0 = outMoments_1;

#line 33
    (&kernelContext_0)->curGuide_0 = curGuide_1;

#line 33
    (&kernelContext_0)->prevIds_0 = prevIds_1;

#line 33
    (&kernelContext_0)->prevGuide_0 = prevGuide_1;

#line 33
    (&kernelContext_0)->prevDirect_0 = prevDirect_1;

#line 33
    (&kernelContext_0)->prevIndirect_0 = prevIndirect_1;

#line 33
    (&kernelContext_0)->prevSpec_0 = prevSpec_1;

#line 33
    (&kernelContext_0)->prevMoments_0 = prevMoments_1;

#line 33
    (&kernelContext_0)->curMotion_0 = curMotion_1;

    uint w_0 = params_1[0U];
    uint h_0 = params_1[1U];
    uint _S1 = tid_0.x;

#line 37
    bool valid_0;

#line 37
    if(_S1 >= w_0)
    {

#line 37
        valid_0 = true;

#line 37
    }
    else
    {

#line 37
        valid_0 = (tid_0.y) >= h_0;

#line 37
    }

#line 37
    if(valid_0)
    {

#line 38
        return;
    }
    uint2 _S2 = tid_0.xy;

#line 40
    int2 _S3 = int2(_S2);
    uint _S4 = tid_0.y;

#line 41
    uint pixel_0 = _S4 * w_0 + _S1;
    bool hasHistory_0 = (&kernelContext_0)->params_0[2U] != 0U;
    uint _S5 = max((&kernelContext_0)->params_0[3U], 1U);
    bool staticFrame_0 = (&kernelContext_0)->params_0[4U] != 0U;
    bool hasIndirect_0 = (&kernelContext_0)->params_0[5U] != 0U;

    int3 _S6 = int3(_S3, int(0));

#line 47
    uint2 cId_0 = (((&kernelContext_0)->curIds_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)).xy);
    float4 cDir_0 = (((&kernelContext_0)->curDirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

#line 48
    float4 cInd_0;
    if(hasIndirect_0)
    {

#line 49
        cInd_0 = (((&kernelContext_0)->curIndirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

#line 49
    }
    else
    {

#line 49
        cInd_0 = float4(0.0f) ;

#line 49
    }
    float4 cSpc_0 = (((&kernelContext_0)->curSpec_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

    float3 _S7 = cDir_0.xyz;

#line 52
    float3 _S8 = cInd_0.xyz;

#line 52
    float3 _S9 = cSpc_0.xyz;

#line 52
    float curL_0 = lum_0(_S7 + _S8 + _S9);

    uint _S10 = cId_0.x;

#line 54
    if(_S10 == 0U)
    {
        (&kernelContext_0)->outDirect_0.write(cDir_0,_S2);
        (&kernelContext_0)->outIndirect_0.write(cInd_0,_S2);
        (&kernelContext_0)->outSpec_0.write(cSpc_0,_S2);
        (&kernelContext_0)->outMoments_0.write(float4(curL_0, curL_0 * curL_0, 1.0f, 0.0f),_S2);
        return;
    }

    float4 cGuide_0 = (((&kernelContext_0)->curGuide_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

    thread float4 hDir_0 = cDir_0;
    thread float4 hInd_0 = cInd_0;
    thread float4 hSpc_0 = cSpc_0;
    float _S11 = curL_0 * curL_0;

#line 68
    float4 _S12 = float4(curL_0, _S11, 0.0f, 0.0f);

#line 68
    bool _S13;

#line 68
    float4 bInd_0;

#line 68
    float4 hMom_0;

#line 68
    uint k_0;

#line 68
    float motionSpeed_0;


    if(hasHistory_0)
    {
        float3 curN_0 = cGuide_0.xyz;
        float curZ_0 = cGuide_0.w;
        if(staticFrame_0)
        {
            uint2 pId_0 = (((&kernelContext_0)->prevIds_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)).xy);
            if((pId_0.x) == _S10)
            {

#line 78
                valid_0 = (pId_0.y) == (cId_0.y);

#line 78
            }
            else
            {

#line 78
                valid_0 = false;

#line 78
            }

#line 78
            if(valid_0)
            {
                float4 pG_0 = (((&kernelContext_0)->prevGuide_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
                if((dot(pG_0.xyz, curN_0)) >= 0.80000001192092896f)
                {

#line 81
                    valid_0 = (abs(pG_0.w - curZ_0)) <= (max(0.05000000074505806f * curZ_0, 0.019999999552965164f));

#line 81
                }
                else
                {

#line 81
                    valid_0 = false;

#line 81
                }

#line 81
                if(valid_0)
                {
                    hDir_0 = (((&kernelContext_0)->prevDirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
                    if(hasIndirect_0)
                    {

#line 85
                        hInd_0 = (((&kernelContext_0)->prevIndirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

#line 84
                    }

                    hSpc_0 = (((&kernelContext_0)->prevSpec_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));
                    float4 _S14 = (((&kernelContext_0)->prevMoments_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)));

#line 87
                    valid_0 = true;

#line 87
                    hMom_0 = _S14;

#line 81
                }
                else
                {

#line 81
                    valid_0 = false;

#line 81
                    hMom_0 = _S12;

#line 81
                }

#line 78
            }
            else
            {

#line 78
                valid_0 = false;

#line 78
                hMom_0 = _S12;

#line 78
            }

#line 78
            motionSpeed_0 = 0.0f;

#line 75
        }
        else
        {

#line 94
            uint _S15 = 2U * pixel_0;

#line 94
            float2 motion_0 = float2((&kernelContext_0)->curMotion_0[_S15], (&kernelContext_0)->curMotion_0[_S15 + 1U]);
            float _S16 = length(motion_0);

            float2 f_0 = float2(float(_S1) + 0.5f, float(_S4) + 0.5f) + motion_0 - float2(0.5f, 0.5f);
            float _S17 = f_0.x;

#line 98
            int x0_0 = int(floor(_S17));
            float _S18 = f_0.y;

#line 99
            int y0_0 = int(floor(_S18));
            float fx_0 = _S17 - float(x0_0);
            float fy_0 = _S18 - float(y0_0);


            float _S19 = 1.0f - fx_0;

#line 104
            float _S20 = 1.0f - fy_0;

#line 103
            array<float, int(4)> _S21 = { { _S19 * _S20, fx_0 * _S20, _S19 * fy_0, fx_0 * fy_0 } };

#line 109
            array<int2, int(4)> _S22 = { { int2(int(0), int(0)), int2(int(1), int(0)), int2(int(0), int(1)), int2(int(1), int(1)) } };

            float4 _S23 = float4(0.0f) ;

#line 111
            k_0 = 0U;

#line 111
            motionSpeed_0 = 0.0f;

#line 111
            bInd_0 = _S23;

#line 111
            float4 accInd_0 = _S23;

#line 111
            float4 accSpc_0 = _S23;

#line 111
            float4 accMom_0 = _S23;

#line 117
            for(;;)
            {

#line 117
                if(k_0 < 4U)
                {
                }
                else
                {

#line 117
                    break;
                }

#line 117
                uint _S24 = k_0;


                if((_S21[k_0]) <= 9.9999997473787516e-06f)
                {

#line 121
                    k_0 = k_0 + 1U;

#line 117
                    continue;
                }



                int px_0 = x0_0 + _S22[k_0].x;
                int py_0 = y0_0 + _S22[k_0].y;
                if(px_0 < int(0))
                {

#line 124
                    valid_0 = true;

#line 124
                }
                else
                {

#line 124
                    valid_0 = px_0 >= int(w_0);

#line 124
                }

#line 124
                if(valid_0)
                {

#line 124
                    _S13 = true;

#line 124
                }
                else
                {

#line 124
                    _S13 = py_0 < int(0);

#line 124
                }

#line 124
                bool _S25;

#line 124
                if(_S13)
                {

#line 124
                    _S25 = true;

#line 124
                }
                else
                {

#line 124
                    _S25 = py_0 >= int(h_0);

#line 124
                }

#line 124
                if(_S25)
                {

#line 125
                    k_0 = k_0 + 1U;

#line 117
                    continue;
                }

#line 126
                int3 _S26 = int3(px_0, py_0, int(0));

#line 126
                uint2 pId_1 = (((&kernelContext_0)->prevIds_0).read(vec<uint,2>(((_S26)).xy), uint(((_S26)).z)).xy);

#line 126
                bool _S27;
                if((pId_1.x) != _S10)
                {

#line 127
                    _S27 = true;

#line 127
                }
                else
                {

#line 127
                    _S27 = (pId_1.y) != (cId_0.y);

#line 127
                }

#line 127
                if(_S27)
                {

#line 128
                    k_0 = k_0 + 1U;

#line 117
                    continue;
                }

#line 129
                float4 pG_1 = (((&kernelContext_0)->prevGuide_0).read(vec<uint,2>(((_S26)).xy), uint(((_S26)).z)));
                if((dot(pG_1.xyz, curN_0)) < 0.80000001192092896f)
                {

#line 131
                    k_0 = k_0 + 1U;

#line 117
                    continue;
                }

#line 132
                if((abs(pG_1.w - curZ_0)) > (max(0.05000000074505806f * curZ_0, 0.019999999552965164f)))
                {

#line 133
                    k_0 = k_0 + 1U;

#line 117
                    continue;
                }

#line 134
                float wSum_0 = motionSpeed_0 + _S21[_S24];

#line 134
                float4 _S28 = float4(_S21[_S24]) ;
                float4 accDir_0 = bInd_0 + _S28 * (((&kernelContext_0)->prevDirect_0).read(vec<uint,2>(((_S26)).xy), uint(((_S26)).z)));
                if(hasIndirect_0)
                {

#line 136
                    hMom_0 = accInd_0 + _S28 * (((&kernelContext_0)->prevIndirect_0).read(vec<uint,2>(((_S26)).xy), uint(((_S26)).z)));

#line 136
                }
                else
                {

#line 136
                    hMom_0 = accInd_0;

#line 136
                }

                float4 accSpc_1 = accSpc_0 + _S28 * (((&kernelContext_0)->prevSpec_0).read(vec<uint,2>(((_S26)).xy), uint(((_S26)).z)));
                float4 accMom_1 = accMom_0 + _S28 * (((&kernelContext_0)->prevMoments_0).read(vec<uint,2>(((_S26)).xy), uint(((_S26)).z)));

#line 139
                motionSpeed_0 = wSum_0;

#line 139
                bInd_0 = accDir_0;

#line 139
                accInd_0 = hMom_0;

#line 139
                accSpc_0 = accSpc_1;

#line 139
                accMom_0 = accMom_1;

#line 117
                k_0 = k_0 + 1U;

#line 117
            }

#line 141
            if(motionSpeed_0 > 9.9999997473787516e-05f)
            {

#line 141
                float4 _S29 = float4((1.0f / motionSpeed_0)) ;


                hDir_0 = bInd_0 * _S29;
                if(hasIndirect_0)
                {

#line 146
                    hInd_0 = accInd_0 * _S29;

#line 145
                }

                hSpc_0 = accSpc_0 * _S29;
                float4 _S30 = accMom_0 * _S29;

#line 148
                valid_0 = true;

#line 148
                hMom_0 = _S30;

#line 141
            }
            else
            {

#line 141
                valid_0 = false;

#line 141
                hMom_0 = _S12;

#line 141
            }

#line 141
            motionSpeed_0 = _S16;

#line 75
        }

#line 71
    }
    else
    {

#line 71
        valid_0 = false;

#line 71
        motionSpeed_0 = 0.0f;

#line 71
        hMom_0 = _S12;

#line 71
    }

#line 71
    float3 dirLo_0 = _S7;

#line 71
    float3 dirHi_0 = _S7;

#line 71
    float3 indLo_0 = _S8;

#line 71
    float3 indHi_0 = _S8;

#line 71
    float3 spcLo_0 = _S9;

#line 71
    float3 spcHi_0 = _S9;

#line 71
    k_0 = 0U;

#line 71
    float lM1_0 = curL_0;

#line 71
    float lM2_0 = _S11;

#line 71
    float nCount_0 = 1.0f;

#line 162
    for(;;)
    {

#line 162
        if(k_0 < 4U)
        {
        }
        else
        {

#line 162
            break;
        }


        int3 _S31 = int3(clamp(_S3.x + CROSS_0[k_0].x, int(0), int(w_0) - int(1)), clamp(_S3.y + CROSS_0[k_0].y, int(0), int(h_0) - int(1)), int(0));

#line 166
        uint2 nId_0 = (((&kernelContext_0)->curIds_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z)).xy);
        if((nId_0.x) != _S10)
        {

#line 167
            _S13 = true;

#line 167
        }
        else
        {

#line 167
            _S13 = (nId_0.y) != (cId_0.y);

#line 167
        }

#line 167
        if(_S13)
        {

#line 168
            k_0 = k_0 + 1U;

#line 162
            continue;
        }

#line 169
        float3 nD_0 = (((&kernelContext_0)->curDirect_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))).xyz;

#line 169
        float3 nI_0;
        if(hasIndirect_0)
        {

#line 170
            nI_0 = (((&kernelContext_0)->curIndirect_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))).xyz;

#line 170
        }
        else
        {

#line 170
            nI_0 = float3(0.0f) ;

#line 170
        }
        float3 nS_0 = (((&kernelContext_0)->curSpec_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))).xyz;
        float3 _S32 = min(dirLo_0, nD_0);

#line 172
        float3 _S33 = max(dirHi_0, nD_0);

#line 172
        float3 indLo_1;

#line 172
        float3 indHi_1;
        if(hasIndirect_0)
        {
            float3 _S34 = max(indHi_0, nI_0);

#line 175
            indLo_1 = min(indLo_0, nI_0);

#line 175
            indHi_1 = _S34;

#line 173
        }
        else
        {

#line 173
            indLo_1 = indLo_0;

#line 173
            indHi_1 = indHi_0;

#line 173
        }



        float3 _S35 = min(spcLo_0, nS_0);

#line 177
        float3 _S36 = max(spcHi_0, nS_0);
        float ll_0 = lum_0(nD_0 + nI_0 + nS_0);
        float lM1_1 = lM1_0 + ll_0;
        float lM2_1 = lM2_0 + ll_0 * ll_0;
        float nCount_1 = nCount_0 + 1.0f;

#line 181
        dirLo_0 = _S32;

#line 181
        dirHi_0 = _S33;

#line 181
        indLo_0 = indLo_1;

#line 181
        indHi_0 = indHi_1;

#line 181
        spcLo_0 = _S35;

#line 181
        spcHi_0 = _S36;

#line 181
        lM1_0 = lM1_1;

#line 181
        lM2_0 = lM2_1;

#line 181
        nCount_0 = nCount_1;

#line 162
        k_0 = k_0 + 1U;

#line 162
    }

#line 183
    float invN_0 = 1.0f / nCount_0;
    float _S37 = lM1_0 * invN_0;

#line 184
    float _S38 = max(lM2_0 * invN_0 - _S37 * _S37, 0.0f);

    if(!valid_0)
    {
        (&kernelContext_0)->outDirect_0.write(cDir_0,_S2);
        (&kernelContext_0)->outIndirect_0.write(cInd_0,_S2);
        (&kernelContext_0)->outSpec_0.write(cSpc_0,_S2);
        (&kernelContext_0)->outMoments_0.write(float4(curL_0, _S11, 1.0f, _S38),_S2);
        return;
    }

#line 199
    float3 dirPad_0 = (dirHi_0 - dirLo_0) * float3(0.55000001192092896f)  + max(dirHi_0 * float3(0.079999998211860657f) , float3(0.029999999329447746f) );
    float3 _S39 = float3(0.0f) ;

#line 200
    float3 dirClamped_0 = clamp(hDir_0.xyz, max(dirLo_0 - dirPad_0, _S39), dirHi_0 + dirPad_0);
    float dirDelta_0 = length(hDir_0.xyz - dirClamped_0) / max(lum_0(dirHi_0) + 0.25f, 0.25f);
    hDir_0.xyz = dirClamped_0;

#line 202
    float indDelta_0;


    if(hasIndirect_0)
    {
        float3 indPad_0 = (indHi_0 - indLo_0) * float3(1.1499999761581421f)  + max(indHi_0 * float3(0.18000000715255737f) , float3(0.079999998211860657f) );
        float3 indClamped_0 = clamp(hInd_0.xyz, max(indLo_0 - indPad_0, _S39), indHi_0 + indPad_0);
        float _S40 = length(hInd_0.xyz - indClamped_0) / max(lum_0(indHi_0) + 0.25f, 0.25f);
        hInd_0.xyz = indClamped_0;

#line 210
        indDelta_0 = _S40;

#line 205
    }
    else
    {

#line 205
        indDelta_0 = 0.0f;

#line 205
    }

#line 213
    float3 spcPad_0 = (spcHi_0 - spcLo_0) * float3(0.20000000298023224f)  + max(spcHi_0 * float3(0.039999999105930328f) , float3(0.014999999664723873f) );
    float3 spcClamped_0 = clamp(hSpc_0.xyz, max(spcLo_0 - spcPad_0, _S39), spcHi_0 + spcPad_0);
    float spcDelta_0 = length(hSpc_0.xyz - spcClamped_0) / max(lum_0(spcHi_0) + 0.25f, 0.25f);
    hSpc_0.xyz = spcClamped_0;

#line 216
    float motionCap_0;


    if(motionSpeed_0 > 1.0f)
    {

#line 219
        motionCap_0 = max(2.0f, float(_S5) / (1.0f + motionSpeed_0 * 0.44999998807907104f));

#line 219
    }
    else
    {

#line 219
        motionCap_0 = float(_S5);

#line 219
    }
    float _S41 = min(hMom_0.z + 1.0f, motionCap_0);
    float minAlpha_0 = 1.0f / float(_S5);
    float _S42 = max(1.0f / max(_S41, 1.0f), minAlpha_0);

    float dirAlpha_0 = clamp(_S42 + min(dirDelta_0 * 0.5f, 0.55000001192092896f), minAlpha_0, 0.85000002384185791f);
    float indAlpha_0 = clamp(_S42 + min(indDelta_0 * 0.25f, 0.34999999403953552f), minAlpha_0, 0.75f);

    float spcAlpha_0 = clamp(_S42 + min(spcDelta_0 * 0.64999997615814209f + clamp((motionSpeed_0 - 0.75f) * 0.14000000059604645f, 0.0f, 0.64999997615814209f), 0.77999997138977051f), minAlpha_0, 0.92000001668930054f);

    float4 bDir_0 = mix(hDir_0, cDir_0, float4(dirAlpha_0) );
    if(hasIndirect_0)
    {

#line 230
        bInd_0 = mix(hInd_0, cInd_0, float4(indAlpha_0) );

#line 230
    }
    else
    {

#line 230
        bInd_0 = float4(0.0f) ;

#line 230
    }
    float4 bSpc_0 = mix(hSpc_0, cSpc_0, float4(spcAlpha_0) );
    float _S43 = max(dirAlpha_0, indAlpha_0);
    float newM1_0 = mix(hMom_0.x, curL_0, _S43);
    float newM2_0 = mix(hMom_0.y, _S11, _S43);

#line 234
    float var_0;
    if(_S41 < 6.0f)
    {

#line 235
        var_0 = max(_S38, max(newM2_0 - newM1_0 * newM1_0, 0.0f));

#line 235
    }
    else
    {

#line 235
        var_0 = max(newM2_0 - newM1_0 * newM1_0, 0.0f);

#line 235
    }

    (&kernelContext_0)->outDirect_0.write(bDir_0,_S2);
    (&kernelContext_0)->outIndirect_0.write(bInd_0,_S2);
    (&kernelContext_0)->outSpec_0.write(bSpc_0,_S2);
    (&kernelContext_0)->outMoments_0.write(float4(newM1_0, newM2_0, _S41, var_0),_S2);
    return;
}

