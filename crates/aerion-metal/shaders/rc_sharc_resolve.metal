#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 18 "shaders/aerion/rc_sharc_resolve.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* hashKeys_0;
    uint device* hashAccum_0;
    float device* hashRadiance_0;
    uint device* sharcDirAccum_0;
    float device* sharcDir_0;
};


#line 22
[[kernel]] void rc_sharc_resolve(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], uint device* hashKeys_1 [[buffer(1)]], uint device* hashAccum_1 [[buffer(2)]], float device* hashRadiance_1 [[buffer(3)]], uint device* sharcDirAccum_1 [[buffer(4)]], float device* sharcDir_1 [[buffer(5)]])
{

#line 22
    thread KernelContext_0 kernelContext_0;

#line 22
    (&kernelContext_0)->params_0 = params_1;

#line 22
    (&kernelContext_0)->hashKeys_0 = hashKeys_1;

#line 22
    (&kernelContext_0)->hashAccum_0 = hashAccum_1;

#line 22
    (&kernelContext_0)->hashRadiance_0 = hashRadiance_1;

#line 22
    (&kernelContext_0)->sharcDirAccum_0 = sharcDirAccum_1;

#line 22
    (&kernelContext_0)->sharcDir_0 = sharcDir_1;


    uint idx_0 = tid_0.x;
    if(idx_0 >= params_1[0U])
    {

#line 27
        return;
    }
    uint base_0 = idx_0 * 4U;
    if((&kernelContext_0)->params_0[3U] != 0U)
    {
        *((&kernelContext_0)->hashKeys_0+idx_0) = 0U;
        *((&kernelContext_0)->hashAccum_0+base_0) = 0U;
        uint _S1 = base_0 + 1U;

#line 34
        *((&kernelContext_0)->hashAccum_0+_S1) = 0U;
        uint _S2 = base_0 + 2U;

#line 35
        *((&kernelContext_0)->hashAccum_0+_S2) = 0U;
        uint _S3 = base_0 + 3U;

#line 36
        *((&kernelContext_0)->hashAccum_0+_S3) = 0U;
        *((&kernelContext_0)->hashRadiance_0+base_0) = 0.0f;
        *((&kernelContext_0)->hashRadiance_0+_S1) = 0.0f;
        *((&kernelContext_0)->hashRadiance_0+_S2) = 0.0f;
        *((&kernelContext_0)->hashRadiance_0+_S3) = 0.0f;
        *((&kernelContext_0)->sharcDirAccum_0+base_0) = 0U;
        *((&kernelContext_0)->sharcDirAccum_0+_S1) = 0U;
        *((&kernelContext_0)->sharcDirAccum_0+_S2) = 0U;
        *((&kernelContext_0)->sharcDirAccum_0+_S3) = 0U;
        *((&kernelContext_0)->sharcDir_0+base_0) = 0.0f;
        *((&kernelContext_0)->sharcDir_0+_S1) = 0.0f;
        *((&kernelContext_0)->sharcDir_0+_S2) = 0.0f;
        *((&kernelContext_0)->sharcDir_0+_S3) = 0.0f;
        return;
    }

    uint rFix_0 = *((&kernelContext_0)->hashAccum_0+base_0);
    uint _S4 = base_0 + 1U;

#line 53
    uint gFix_0 = *((&kernelContext_0)->hashAccum_0+_S4);
    uint _S5 = base_0 + 2U;

#line 54
    uint bFix_0 = *((&kernelContext_0)->hashAccum_0+_S5);
    uint _S6 = base_0 + 3U;

#line 55
    uint device* _S7 = (&kernelContext_0)->hashAccum_0+_S6;

#line 55
    uint count_0 = *_S7;
    bool _S8 = (*_S7) > 0U;

#line 56
    if(_S8)
    {
        *((&kernelContext_0)->hashAccum_0+base_0) = 0U;
        *((&kernelContext_0)->hashAccum_0+_S4) = 0U;
        *((&kernelContext_0)->hashAccum_0+_S5) = 0U;
        *((&kernelContext_0)->hashAccum_0+_S6) = 0U;

#line 56
    }

#line 64
    uint dxFix_0 = *((&kernelContext_0)->sharcDirAccum_0+base_0);
    uint dyFix_0 = *((&kernelContext_0)->sharcDirAccum_0+_S4);
    uint dzFix_0 = *((&kernelContext_0)->sharcDirAccum_0+_S5);
    uint device* _S9 = (&kernelContext_0)->sharcDirAccum_0+_S6;

#line 67
    uint dCount_0 = *_S9;
    bool _S10 = (*_S9) > 0U;

#line 68
    if(_S10)
    {
        *((&kernelContext_0)->sharcDirAccum_0+base_0) = 0U;
        *((&kernelContext_0)->sharcDirAccum_0+_S4) = 0U;
        *((&kernelContext_0)->sharcDirAccum_0+_S5) = 0U;
        *((&kernelContext_0)->sharcDirAccum_0+_S6) = 0U;

#line 68
    }

#line 76
    float decay_0 = clamp((as_type<float>(((&kernelContext_0)->params_0[2U]))), 0.0f, 0.98000001907348633f);
    float3 prevRad_0 = float3(*((&kernelContext_0)->hashRadiance_0+base_0), *((&kernelContext_0)->hashRadiance_0+_S4), *((&kernelContext_0)->hashRadiance_0+_S5));
    float prevW_0 = *((&kernelContext_0)->hashRadiance_0+_S6);

#line 78
    float alphaD_0;

    if(_S8)
    {
        float _S11 = float(count_0);
        float3 fresh_0 = float3(float(rFix_0), float(gFix_0), float(bFix_0)) * float3((1.0f / (_S11 * 1024.0f))) ;

        float _S12 = prevW_0 * decay_0 + _S11;

#line 85
        float _S13 = min(_S12, 64.0f);
        if(prevW_0 <= 0.0099999997764825821f)
        {

#line 86
            alphaD_0 = 1.0f;

#line 86
        }
        else
        {

#line 86
            alphaD_0 = clamp(max(1.0f - decay_0, _S11 / max(_S12, 1.0f)), 0.05000000074505806f, 1.0f);

#line 86
        }
        float3 nextRad_0 = mix(prevRad_0, fresh_0, float3(alphaD_0) );
        *((&kernelContext_0)->hashRadiance_0+base_0) = nextRad_0.x;
        *((&kernelContext_0)->hashRadiance_0+_S4) = nextRad_0.y;
        *((&kernelContext_0)->hashRadiance_0+_S5) = nextRad_0.z;
        *((&kernelContext_0)->hashRadiance_0+_S6) = _S13;

#line 80
    }
    else
    {

#line 93
        if(prevW_0 > 0.0f)
        {
            float nextW_0 = prevW_0 * decay_0;
            if(nextW_0 < 0.05000000074505806f)
            {
                *((&kernelContext_0)->hashKeys_0+idx_0) = 0U;
                *((&kernelContext_0)->hashRadiance_0+base_0) = 0.0f;
                *((&kernelContext_0)->hashRadiance_0+_S4) = 0.0f;
                *((&kernelContext_0)->hashRadiance_0+_S5) = 0.0f;
                *((&kernelContext_0)->hashRadiance_0+_S6) = 0.0f;
                *((&kernelContext_0)->sharcDir_0+base_0) = 0.0f;
                *((&kernelContext_0)->sharcDir_0+_S4) = 0.0f;
                *((&kernelContext_0)->sharcDir_0+_S5) = 0.0f;
                *((&kernelContext_0)->sharcDir_0+_S6) = 0.0f;
                return;
            }
            else
            {
                *((&kernelContext_0)->hashRadiance_0+_S6) = nextW_0;

#line 96
            }

#line 93
        }

#line 80
    }

#line 116
    float3 prevDir_0 = float3(*((&kernelContext_0)->sharcDir_0+base_0), *((&kernelContext_0)->sharcDir_0+_S4), *((&kernelContext_0)->sharcDir_0+_S5));
    float prevDW_0 = *((&kernelContext_0)->sharcDir_0+_S6);
    if(_S10)
    {
        float _S14 = float(dCount_0);

#line 120
        float fBias_0 = _S14 * 32768.0f;


        float3 freshDir_0 = clamp(float3(float(dxFix_0) - fBias_0, float(dyFix_0) - fBias_0, float(dzFix_0) - fBias_0) * float3((1.0f / (_S14 * 512.0f))) , float3(-1.0f) , float3(1.0f) );

        float _S15 = prevDW_0 * decay_0 + _S14;

#line 125
        float _S16 = min(_S15, 32.0f);
        if(prevDW_0 <= 0.0099999997764825821f)
        {

#line 126
            alphaD_0 = 1.0f;

#line 126
        }
        else
        {

#line 126
            alphaD_0 = clamp(max(1.0f - decay_0, _S14 / max(_S15, 1.0f)), 0.079999998211860657f, 1.0f);

#line 126
        }
        float3 nextDir_0 = mix(prevDir_0, freshDir_0, float3(alphaD_0) );
        *((&kernelContext_0)->sharcDir_0+base_0) = nextDir_0.x;
        *((&kernelContext_0)->sharcDir_0+_S4) = nextDir_0.y;
        *((&kernelContext_0)->sharcDir_0+_S5) = nextDir_0.z;
        *((&kernelContext_0)->sharcDir_0+_S6) = _S16;

#line 118
    }
    else
    {

#line 133
        if(prevDW_0 > 0.0f)
        {
            float nextDW_0 = prevDW_0 * decay_0;
            if(nextDW_0 < 0.05000000074505806f)
            {
                *((&kernelContext_0)->sharcDir_0+base_0) = 0.0f;
                *((&kernelContext_0)->sharcDir_0+_S4) = 0.0f;
                *((&kernelContext_0)->sharcDir_0+_S5) = 0.0f;
                *((&kernelContext_0)->sharcDir_0+_S6) = 0.0f;

#line 136
            }
            else
            {

#line 145
                *((&kernelContext_0)->sharcDir_0+_S6) = nextDW_0;

#line 136
            }

#line 133
        }

#line 118
    }

#line 148
    return;
}

