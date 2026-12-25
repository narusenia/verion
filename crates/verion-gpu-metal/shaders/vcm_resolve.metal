#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 8 "shaders/vcm_resolve.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* vcmParams_0;
    uint device* vcmLightImage_0;
    float device* accum_0;
    uint device* vcmCounters_0;
};


#line 12
[[kernel]] void vcm_resolve(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(1)]], uint device* vcmParams_1 [[buffer(0)]], uint device* vcmLightImage_1 [[buffer(2)]], float device* accum_1 [[buffer(3)]], uint device* vcmCounters_1 [[buffer(4)]])
{

#line 12
    thread KernelContext_0 kernelContext_0;

#line 12
    (&kernelContext_0)->params_0 = params_1;

#line 12
    (&kernelContext_0)->vcmParams_0 = vcmParams_1;

#line 12
    (&kernelContext_0)->vcmLightImage_0 = vcmLightImage_1;

#line 12
    (&kernelContext_0)->accum_0 = accum_1;

#line 12
    (&kernelContext_0)->vcmCounters_0 = vcmCounters_1;

    uint w_0 = params_1[int(0)];
    uint h_0 = params_1[int(1)];
    uint _S1 = tid_0.x;

#line 16
    bool _S2;

#line 16
    if(_S1 >= w_0)
    {

#line 16
        _S2 = true;

#line 16
    }
    else
    {

#line 16
        _S2 = (tid_0.y) >= h_0;

#line 16
    }

#line 16
    if(_S2)
    {

#line 17
        return;
    }
    uint pixel_0 = tid_0.y * w_0 + _S1;
    uint o_0 = 3U * pixel_0;

#line 25
    uint _S3 = o_0 + 1U;
    uint _S4 = o_0 + 2U;
    float3 lt_0 = float3((as_type<float>((*((&kernelContext_0)->vcmLightImage_0+o_0)))), (as_type<float>((*((&kernelContext_0)->vcmLightImage_0+_S3)))), (as_type<float>((*((&kernelContext_0)->vcmLightImage_0+_S4))))) * float3((as_type<float>(((&kernelContext_0)->vcmParams_0[int(23)])))) ;

    if(!any(isnan(lt_0)))
    {

#line 29
        _S2 = !any(isinf(lt_0));

#line 29
    }
    else
    {

#line 29
        _S2 = false;

#line 29
    }

#line 29
    if(_S2)
    {
        float device* _S5 = (&kernelContext_0)->accum_0+o_0;

#line 31
        *_S5 = *_S5 + lt_0.x;
        float device* _S6 = (&kernelContext_0)->accum_0+_S3;

#line 32
        *_S6 = *_S6 + lt_0.y;
        float device* _S7 = (&kernelContext_0)->accum_0+_S4;

#line 33
        *_S7 = *_S7 + lt_0.z;

#line 29
    }

#line 37
    *((&kernelContext_0)->vcmLightImage_0+o_0) = 0U;
    *((&kernelContext_0)->vcmLightImage_0+_S3) = 0U;
    *((&kernelContext_0)->vcmLightImage_0+_S4) = 0U;


    if(pixel_0 == 0U)
    {

#line 42
        uint i_0 = 0U;

        for(;;)
        {

#line 44
            if(i_0 < 16U)
            {
            }
            else
            {

#line 44
                break;
            }

#line 45
            *((&kernelContext_0)->vcmCounters_0+i_0) = 0U;

#line 44
            i_0 = i_0 + 1U;

#line 44
        }

#line 42
    }

#line 47
    return;
}

