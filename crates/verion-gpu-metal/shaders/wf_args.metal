#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 18 "shaders/include/wf_state.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* args_0;
    uint device* counts_0;
};


#line 32
uint pathCount_0(KernelContext_0 thread* kernelContext_0)
{

#line 32
    return kernelContext_0->params_0[int(31)];
}


#line 10 "shaders/wf_args.slang"
[[kernel]] void wf_args(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* args_1 [[buffer(25)]], uint device* counts_1 [[buffer(24)]])
{

#line 10
    thread KernelContext_0 kernelContext_1;

#line 10
    (&kernelContext_1)->params_0 = params_1;

#line 10
    (&kernelContext_1)->args_0 = args_1;

#line 10
    (&kernelContext_1)->counts_0 = counts_1;

    uint mode_0 = params_1[int(30)];
    if((mode_0 & 2147483648U) != 0U)
    {
        *((&kernelContext_1)->args_0+96U) = (*((&kernelContext_1)->counts_0+33U) + 64U - 1U) / 64U;
        *((&kernelContext_1)->args_0+97U) = 1U;
        *((&kernelContext_1)->args_0+98U) = 1U;
        return;
    }

    if(mode_0 == 0U)
    {
        if((&kernelContext_1)->params_0[int(32)] == 0U)
        {

#line 24
            uint device* _S1 = (&kernelContext_1)->counts_0+int(0);

#line 24
            uint _S2 = pathCount_0(&kernelContext_1);

#line 24
            *_S1 = _S2;

#line 23
        }

#line 23
        uint k_0 = 1U;

        for(;;)
        {

#line 25
            if(k_0 <= ((&kernelContext_1)->params_0)[int(7)])
            {
            }
            else
            {

#line 25
                break;
            }

#line 26
            *((&kernelContext_1)->counts_0+k_0) = 0U;

#line 25
            k_0 = k_0 + 1U;

#line 25
        }

#line 21
    }

#line 28
    *((&kernelContext_1)->counts_0+33U) = 0U;
    uint _S3 = 3U * mode_0;

#line 29
    *((&kernelContext_1)->args_0+_S3) = (*((&kernelContext_1)->counts_0+mode_0) + 64U - 1U) / 64U;
    *((&kernelContext_1)->args_0+(_S3 + 1U)) = 1U;
    *((&kernelContext_1)->args_0+(_S3 + 2U)) = 1U;

#line 31
    bool _S4;
    if((mode_0 + 1U) == ((&kernelContext_1)->params_0)[int(7)])
    {

#line 32
        _S4 = (&kernelContext_1)->params_0[int(32)] != 0U;

#line 32
    }
    else
    {

#line 32
        _S4 = false;

#line 32
    }

#line 32
    if(_S4)
    {

#line 33
        *((&kernelContext_1)->counts_0+int(0)) = 0U;

#line 32
    }

    return;
}

