#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 9 "shaders/vcm_resolve.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* vcmParams_0;
    uint device* vcmLightImage_0;
    float device* accum_0;
    float device* lighting_0;
    uint device* vcmCounters_0;
};


#line 16
[[kernel]] void vcm_resolve(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(1)]], uint device* vcmParams_1 [[buffer(0)]], uint device* vcmLightImage_1 [[buffer(2)]], float device* accum_1 [[buffer(3)]], float device* lighting_1 [[buffer(5)]], uint device* vcmCounters_1 [[buffer(4)]])
{

#line 16
    thread KernelContext_0 kernelContext_0;

#line 16
    (&kernelContext_0)->params_0 = params_1;

#line 16
    (&kernelContext_0)->vcmParams_0 = vcmParams_1;

#line 16
    (&kernelContext_0)->vcmLightImage_0 = vcmLightImage_1;

#line 16
    (&kernelContext_0)->accum_0 = accum_1;

#line 16
    (&kernelContext_0)->lighting_0 = lighting_1;

#line 16
    (&kernelContext_0)->vcmCounters_0 = vcmCounters_1;

    uint w_0 = params_1[int(0)];
    uint h_0 = params_1[int(1)];
    uint _S1 = tid_0.x;

#line 20
    bool _S2;

#line 20
    if(_S1 >= w_0)
    {

#line 20
        _S2 = true;

#line 20
    }
    else
    {

#line 20
        _S2 = (tid_0.y) >= h_0;

#line 20
    }

#line 20
    if(_S2)
    {

#line 21
        return;
    }
    uint pixel_0 = tid_0.y * w_0 + _S1;
    uint o_0 = 3U * pixel_0;

#line 29
    uint _S3 = o_0 + 1U;
    uint _S4 = o_0 + 2U;
    float3 lt_0 = float3((as_type<float>((*((&kernelContext_0)->vcmLightImage_0+o_0)))), (as_type<float>((*((&kernelContext_0)->vcmLightImage_0+_S3)))), (as_type<float>((*((&kernelContext_0)->vcmLightImage_0+_S4))))) * float3((as_type<float>(((&kernelContext_0)->vcmParams_0[int(23)])))) ;

    if(!any(isnan(lt_0)))
    {

#line 33
        _S2 = !any(isinf(lt_0));

#line 33
    }
    else
    {

#line 33
        _S2 = false;

#line 33
    }

#line 33
    if(_S2)
    {
        float device* _S5 = (&kernelContext_0)->accum_0+o_0;

#line 35
        float _S6 = lt_0.x;

#line 35
        *_S5 = *_S5 + _S6;
        float device* _S7 = (&kernelContext_0)->accum_0+_S3;

#line 36
        float _S8 = lt_0.y;

#line 36
        *_S7 = *_S7 + _S8;
        float device* _S9 = (&kernelContext_0)->accum_0+_S4;

#line 37
        float _S10 = lt_0.z;

#line 37
        *_S9 = *_S9 + _S10;
        if((&kernelContext_0)->params_0[int(28)] != 0U)
        {

#line 38
            _S2 = (abs(_S6) + abs(_S8) + abs(_S10)) > 0.0f;

#line 38
        }
        else
        {

#line 38
            _S2 = false;

#line 38
        }

#line 38
        if(_S2)
        {

            uint lo_0 = 89U * pixel_0;
            float device* _S11 = (&kernelContext_0)->lighting_0+(lo_0 + 3U);

#line 42
            *_S11 = *_S11 + _S6;
            float device* _S12 = (&kernelContext_0)->lighting_0+(lo_0 + 4U);

#line 43
            *_S12 = *_S12 + _S8;
            float device* _S13 = (&kernelContext_0)->lighting_0+(lo_0 + 5U);

#line 44
            *_S13 = *_S13 + _S10;

#line 38
        }

#line 33
    }

#line 49
    *((&kernelContext_0)->vcmLightImage_0+o_0) = 0U;
    *((&kernelContext_0)->vcmLightImage_0+_S3) = 0U;
    *((&kernelContext_0)->vcmLightImage_0+_S4) = 0U;


    if(pixel_0 == 0U)
    {

#line 54
        uint i_0 = 0U;

        for(;;)
        {

#line 56
            if(i_0 < 16U)
            {
            }
            else
            {

#line 56
                break;
            }

#line 57
            *((&kernelContext_0)->vcmCounters_0+i_0) = 0U;

#line 56
            i_0 = i_0 + 1U;

#line 56
        }

#line 54
    }

#line 59
    return;
}

