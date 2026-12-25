#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 8 "shaders/guide_resolve.slang"
struct KernelContext_0
{
    uint device* guideParams_0;
    uint device* guideGrid_0;
};


#line 12
[[kernel]] void guide_resolve(uint3 tid_0 [[thread_position_in_grid]], uint device* guideParams_1 [[buffer(0)]], uint device* guideGrid_1 [[buffer(1)]])
{

#line 12
    thread KernelContext_0 kernelContext_0;

#line 12
    (&kernelContext_0)->guideParams_0 = guideParams_1;

#line 12
    (&kernelContext_0)->guideGrid_0 = guideGrid_1;

    uint cell_0 = tid_0.x;
    if(cell_0 >= 16384U)
    {

#line 16
        return;
    }


    uint _S1 = max((&kernelContext_0)->guideParams_0[int(2)], 1U);

    uint _S2 = cell_0 * 76U;

#line 22
    uint wBase_0 = ((&kernelContext_0)->guideParams_0[int(0)] & 1U) * 1245184U + _S2;
    uint rBase_0 = ((&kernelContext_0)->guideParams_0[int(1)] & 1U) * 1245184U + _S2;

    uint _S3 = wBase_0 + 73U;

#line 25
    uint device* _S4 = (&kernelContext_0)->guideGrid_0+_S3;

#line 25
    uint wTag_0 = *_S4;
    uint _S5 = wBase_0 + 72U;

#line 26
    uint wSamples_0 = *((&kernelContext_0)->guideGrid_0+_S5);

#line 26
    bool mergeOld_0;
    if((*_S4) == 0U)
    {

#line 27
        mergeOld_0 = true;

#line 27
    }
    else
    {

#line 27
        mergeOld_0 = wSamples_0 < _S1;

#line 27
    }

#line 27
    uint i_0;

#line 27
    if(mergeOld_0)
    {

        if(wTag_0 != 0U)
        {

#line 30
            i_0 = 0U;

            for(;;)
            {

#line 32
                if(i_0 < 64U)
                {
                }
                else
                {

#line 32
                    break;
                }

#line 33
                *((&kernelContext_0)->guideGrid_0+(wBase_0 + i_0)) = 0U;

#line 32
                i_0 = i_0 + 1U;

#line 32
            }

            *((&kernelContext_0)->guideGrid_0+_S5) = 0U;
            *((&kernelContext_0)->guideGrid_0+_S3) = 0U;

#line 30
        }

#line 37
        return;
    }

    uint _S6 = rBase_0 + 73U;
    if((*((&kernelContext_0)->guideGrid_0+_S6)) == wTag_0)
    {

#line 41
        mergeOld_0 = (as_type<float>((*((&kernelContext_0)->guideGrid_0+(rBase_0 + 72U))))) > 0.0f;

#line 41
    }
    else
    {

#line 41
        mergeOld_0 = false;

#line 41
    }


    thread array<float, int(64)> newBins_0;

#line 44
    i_0 = 0U;

#line 44
    float wSum_0 = 0.0f;
    for(;;)
    {

#line 45
        if(i_0 < 64U)
        {
        }
        else
        {

#line 45
            break;
        }
        uint _S7 = wBase_0 + i_0;

#line 47
        float v_0 = float(*((&kernelContext_0)->guideGrid_0+_S7));
        newBins_0[i_0] = v_0;
        float wSum_1 = wSum_0 + v_0;
        *((&kernelContext_0)->guideGrid_0+_S7) = 0U;

#line 45
        i_0 = i_0 + 1U;

#line 45
        wSum_0 = wSum_1;

#line 45
    }

#line 52
    *((&kernelContext_0)->guideGrid_0+_S5) = 0U;
    *((&kernelContext_0)->guideGrid_0+_S3) = 0U;

    if(wSum_0 <= 0.0f)
    {

#line 56
        return;
    }
    float _S8 = 1.0f / wSum_0;

#line 58
    float oldTotal_0;
    if(mergeOld_0)
    {

#line 59
        oldTotal_0 = (as_type<float>((*((&kernelContext_0)->guideGrid_0+(rBase_0 + 72U)))));

#line 59
    }
    else
    {

#line 59
        oldTotal_0 = 0.0f;

#line 59
    }
    if(mergeOld_0)
    {

#line 60
        wSum_0 = 1.0f / max(oldTotal_0, 9.999999960041972e-13f);

#line 60
    }
    else
    {

#line 60
        wSum_0 = 0.0f;

#line 60
    }

#line 60
    uint y_0 = 0U;

#line 60
    float totalW_0 = 0.0f;

#line 65
    for(;;)
    {

#line 65
        if(y_0 < 8U)
        {
        }
        else
        {

#line 65
            break;
        }

#line 65
        uint x_0 = 0U;

#line 65
        float rowSum_0 = 0.0f;


        for(;;)
        {

#line 68
            if(x_0 < 8U)
            {
            }
            else
            {

#line 68
                break;
            }
            uint idx_0 = y_0 * 8U + x_0;
            float pNew_0 = newBins_0[idx_0] * _S8;

#line 71
            float p_0;

            if(mergeOld_0)
            {

#line 73
                p_0 = mix((as_type<float>((*((&kernelContext_0)->guideGrid_0+(rBase_0 + idx_0))))) * wSum_0, pNew_0, 0.34999999403953552f);

#line 73
            }
            else
            {

#line 73
                p_0 = pNew_0;

#line 73
            }

            float val_0 = p_0 * 0.97000002861022949f + 0.00046874998952262104f;
            *((&kernelContext_0)->guideGrid_0+(rBase_0 + idx_0)) = (as_type<uint>((val_0)));
            float rowSum_1 = rowSum_0 + val_0;

#line 68
            x_0 = x_0 + 1U;

#line 68
            rowSum_0 = rowSum_1;

#line 68
        }

#line 79
        *((&kernelContext_0)->guideGrid_0+(rBase_0 + 64U + y_0)) = (as_type<uint>((rowSum_0)));
        float totalW_1 = totalW_0 + rowSum_0;

#line 65
        y_0 = y_0 + 1U;

#line 65
        totalW_0 = totalW_1;

#line 65
    }

#line 82
    *((&kernelContext_0)->guideGrid_0+(rBase_0 + 72U)) = (as_type<uint>((totalW_0)));
    *((&kernelContext_0)->guideGrid_0+_S6) = wTag_0;
    return;
}

