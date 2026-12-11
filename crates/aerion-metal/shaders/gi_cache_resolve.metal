#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 12 "shaders/aerion/gi_cache_resolve.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* hashKeys_0;
    uint device* hashAccum_0;
    float device* hashRadiance_0;
};


#line 16
[[kernel]] void gi_cache_resolve(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], uint device* hashKeys_1 [[buffer(1)]], uint device* hashAccum_1 [[buffer(2)]], float device* hashRadiance_1 [[buffer(3)]])
{

#line 16
    thread KernelContext_0 kernelContext_0;

#line 16
    (&kernelContext_0)->params_0 = params_1;

#line 16
    (&kernelContext_0)->hashKeys_0 = hashKeys_1;

#line 16
    (&kernelContext_0)->hashAccum_0 = hashAccum_1;

#line 16
    (&kernelContext_0)->hashRadiance_0 = hashRadiance_1;


    uint idx_0 = tid_0.x;
    if(idx_0 >= params_1[0U])
    {

#line 21
        return;
    }
    uint base_0 = idx_0 * 4U;
    if((&kernelContext_0)->params_0[3U] != 0U)
    {
        *((&kernelContext_0)->hashKeys_0+idx_0) = 0U;
        *((&kernelContext_0)->hashAccum_0+base_0) = 0U;
        uint _S1 = base_0 + 1U;

#line 28
        *((&kernelContext_0)->hashAccum_0+_S1) = 0U;
        uint _S2 = base_0 + 2U;

#line 29
        *((&kernelContext_0)->hashAccum_0+_S2) = 0U;
        uint _S3 = base_0 + 3U;

#line 30
        *((&kernelContext_0)->hashAccum_0+_S3) = 0U;
        *((&kernelContext_0)->hashRadiance_0+base_0) = 0.0f;
        *((&kernelContext_0)->hashRadiance_0+_S1) = 0.0f;
        *((&kernelContext_0)->hashRadiance_0+_S2) = 0.0f;
        *((&kernelContext_0)->hashRadiance_0+_S3) = 0.0f;
        return;
    }

    uint rFix_0 = *((&kernelContext_0)->hashAccum_0+base_0);
    uint _S4 = base_0 + 1U;

#line 39
    uint gFix_0 = *((&kernelContext_0)->hashAccum_0+_S4);
    uint _S5 = base_0 + 2U;

#line 40
    uint bFix_0 = *((&kernelContext_0)->hashAccum_0+_S5);
    uint _S6 = base_0 + 3U;

#line 41
    uint device* _S7 = (&kernelContext_0)->hashAccum_0+_S6;

#line 41
    uint count_0 = *_S7;

    bool _S8 = (*_S7) > 0U;

#line 43
    if(_S8)
    {
        *((&kernelContext_0)->hashAccum_0+base_0) = 0U;
        *((&kernelContext_0)->hashAccum_0+_S4) = 0U;
        *((&kernelContext_0)->hashAccum_0+_S5) = 0U;
        *((&kernelContext_0)->hashAccum_0+_S6) = 0U;

#line 43
    }

#line 51
    float decay_0 = clamp((as_type<float>(((&kernelContext_0)->params_0[2U]))), 0.0f, 0.98000001907348633f);
    float3 prevRad_0 = float3(*((&kernelContext_0)->hashRadiance_0+base_0), *((&kernelContext_0)->hashRadiance_0+_S4), *((&kernelContext_0)->hashRadiance_0+_S5));
    float prevW_0 = *((&kernelContext_0)->hashRadiance_0+_S6);

    if(_S8)
    {
        float _S9 = float(count_0);
        float3 fresh_0 = float3(float(rFix_0), float(gFix_0), float(bFix_0)) * float3((1.0f / (_S9 * 1024.0f))) ;

        float _S10 = prevW_0 * decay_0 + _S9;

#line 60
        float _S11 = min(_S10, 64.0f);

#line 60
        float alpha_0;
        if(prevW_0 <= 0.0099999997764825821f)
        {

#line 61
            alpha_0 = 1.0f;

#line 61
        }
        else
        {

#line 61
            alpha_0 = clamp(max(1.0f - decay_0, _S9 / max(_S10, 1.0f)), 0.05000000074505806f, 1.0f);

#line 61
        }
        float3 nextRad_0 = mix(prevRad_0, fresh_0, float3(alpha_0) );
        *((&kernelContext_0)->hashRadiance_0+base_0) = nextRad_0.x;
        *((&kernelContext_0)->hashRadiance_0+_S4) = nextRad_0.y;
        *((&kernelContext_0)->hashRadiance_0+_S5) = nextRad_0.z;
        *((&kernelContext_0)->hashRadiance_0+_S6) = _S11;

#line 55
    }
    else
    {

#line 68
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

#line 71
            }
            else
            {

#line 81
                *((&kernelContext_0)->hashRadiance_0+_S6) = nextW_0;

#line 71
            }

#line 68
        }

#line 55
    }

#line 84
    return;
}

