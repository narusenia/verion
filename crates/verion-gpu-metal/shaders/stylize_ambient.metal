#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 17 "shaders/stylize_ambient.slang"
struct KernelContext_0
{
    uint device* stylizeParams_0;
    uint device* materialIds_0;
    float device* pixelStats_0;
    float device* lighting_0;
    float device* albedoDepth_0;
    uint device* ambientSums_0;
};


#line 13
void atomicAddF32_0(uint idx_0, float val_0, KernelContext_0 thread* kernelContext_0)
{
    if(val_0 == 0.0f)
    {

#line 16
        return;
    }

#line 16
    uint oldVal_0 = *(kernelContext_0->ambientSums_0+idx_0);

    for(;;)
    {


        uint prev_0;
        {
        uint _metal_cas_comparand = oldVal_0;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_0->ambientSums_0+idx_0)), &_metal_cas_comparand, (as_type<uint>(((as_type<float>((oldVal_0))) + val_0))), memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 23
        if(prev_0 == oldVal_0)
        {

#line 24
            break;
        }

#line 24
        oldVal_0 = prev_0;

#line 18
    }

#line 27
    return;
}


#line 29
void flushMaterial_0(uint bank_0, uint matCount_0, uint matId_0, float3 ind_0, float3 alb_0, KernelContext_0 thread* kernelContext_1)
{

#line 29
    bool _S1;

    if(matId_0 == 0U)
    {

#line 31
        _S1 = true;

#line 31
    }
    else
    {

#line 31
        _S1 = matId_0 > matCount_0;

#line 31
    }

#line 31
    if(_S1)
    {

#line 32
        return;
    }

#line 33
    uint base_0 = (bank_0 * matCount_0 + (matId_0 - 1U)) * 6U;

#line 33
    atomicAddF32_0(base_0, ind_0.x, kernelContext_1);

#line 33
    atomicAddF32_0(base_0 + 1U, ind_0.y, kernelContext_1);

#line 33
    atomicAddF32_0(base_0 + 2U, ind_0.z, kernelContext_1);

#line 33
    atomicAddF32_0(base_0 + 3U, alb_0.x, kernelContext_1);

#line 33
    atomicAddF32_0(base_0 + 4U, alb_0.y, kernelContext_1);

#line 33
    atomicAddF32_0(base_0 + 5U, alb_0.z, kernelContext_1);

#line 40
    return;
}


[[kernel]] void stylize_ambient(uint3 tid_0 [[thread_position_in_grid]], uint device* stylizeParams_1 [[buffer(0)]], uint device* materialIds_1 [[buffer(4)]], float device* pixelStats_1 [[buffer(2)]], float device* lighting_1 [[buffer(1)]], float device* albedoDepth_1 [[buffer(3)]], uint device* ambientSums_1 [[buffer(5)]])
{

#line 44
    thread KernelContext_0 kernelContext_2;

#line 44
    (&kernelContext_2)->stylizeParams_0 = stylizeParams_1;

#line 44
    (&kernelContext_2)->materialIds_0 = materialIds_1;

#line 44
    (&kernelContext_2)->pixelStats_0 = pixelStats_1;

#line 44
    (&kernelContext_2)->lighting_0 = lighting_1;

#line 44
    (&kernelContext_2)->albedoDepth_0 = albedoDepth_1;

#line 44
    (&kernelContext_2)->ambientSums_0 = ambientSums_1;

    uint pixels_0 = stylizeParams_1[int(0)] * stylizeParams_1[int(1)];
    uint _S2 = tid_0.x;

#line 47
    uint start_0 = _S2 * 64U;
    if(start_0 >= pixels_0)
    {

#line 49
        return;
    }

#line 50
    uint _S3 = min(start_0 + 64U, pixels_0);
    uint matCount_1 = (&kernelContext_2)->stylizeParams_0[int(21)];
    uint bank_1 = _S2 & 7U;
    bool _S4 = (&kernelContext_2)->stylizeParams_0[int(3)] != 0U;
    float _S5 = 1.0f / float(max((&kernelContext_2)->stylizeParams_0[int(2)], 1U));


    float3 _S6 = float3(0.0f) ;

#line 57
    uint curMat_0 = 0U;

#line 57
    uint i_0 = start_0;

#line 57
    float3 accInd_0 = _S6;

#line 57
    float3 accAlb_0 = _S6;


    for(;;)
    {

#line 60
        if(i_0 < _S3)
        {
        }
        else
        {

#line 60
            break;
        }
        uint id_0 = (&kernelContext_2)->materialIds_0[i_0];
        if(id_0 == 0U)
        {

#line 64
            i_0 = i_0 + 1U;

#line 60
            continue;
        }

#line 60
        float invS_0;

#line 65
        if(_S4)
        {

#line 65
            invS_0 = 1.0f / max((&kernelContext_2)->pixelStats_0[3U * i_0], 1.0f);

#line 65
        }
        else
        {

#line 65
            invS_0 = _S5;

#line 65
        }
        uint lo_0 = i_0 * 65U;
        float3 ind_1 = float3((&kernelContext_2)->lighting_0[lo_0 + 3U], (&kernelContext_2)->lighting_0[lo_0 + 4U], (&kernelContext_2)->lighting_0[lo_0 + 5U]) * float3(invS_0) ;
        uint _S7 = 4U * i_0;

#line 68
        float3 alb_1 = float3((&kernelContext_2)->albedoDepth_0[_S7], (&kernelContext_2)->albedoDepth_0[_S7 + 1U], (&kernelContext_2)->albedoDepth_0[_S7 + 2U]);

#line 68
        uint curMat_1;

#line 68
        float3 accInd_1;

#line 68
        float3 accAlb_1;
        if(id_0 != curMat_0)
        {

#line 69
            flushMaterial_0(bank_1, matCount_1, curMat_0, accInd_0, accAlb_0, &kernelContext_2);

#line 69
            curMat_1 = id_0;

#line 69
            accInd_1 = ind_1;

#line 69
            accAlb_1 = alb_1;

#line 69
        }
        else
        {

#line 78
            float3 accInd_2 = accInd_0 + ind_1;
            float3 accAlb_2 = accAlb_0 + alb_1;

#line 79
            curMat_1 = curMat_0;

#line 79
            accInd_1 = accInd_2;

#line 79
            accAlb_1 = accAlb_2;

#line 69
        }

#line 69
        curMat_0 = curMat_1;

#line 69
        accInd_0 = accInd_1;

#line 69
        accAlb_0 = accAlb_1;

#line 60
        i_0 = i_0 + 1U;

#line 60
    }

#line 60
    flushMaterial_0(bank_1, matCount_1, curMat_0, accInd_0, accAlb_0, &kernelContext_2);

#line 83
    return;
}

