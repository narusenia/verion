#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 16 "shaders/aerion/stylize_ambient_tex.slang"
struct KernelContext_0
{
    uint device* params_0;
    texture2d<uint, access::sample> lowIds_0;
    texture2d<float, access::sample> lowIndirect_0;
    float device* lowAlbedoDepth_0;
    uint device* ambientSums_0;
};


#line 12
void atomicAddF32_0(uint idx_0, float val_0, KernelContext_0 thread* kernelContext_0)
{
    if(val_0 == 0.0f)
    {

#line 15
        return;
    }

#line 15
    uint oldVal_0 = *(kernelContext_0->ambientSums_0+idx_0);

    for(;;)
    {


        uint prev_0;
        {
        uint _metal_cas_comparand = oldVal_0;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_0->ambientSums_0+idx_0)), &_metal_cas_comparand, (as_type<uint>(((as_type<float>((oldVal_0))) + val_0))), memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 22
        if(prev_0 == oldVal_0)
        {

#line 23
            break;
        }

#line 23
        oldVal_0 = prev_0;

#line 17
    }

#line 26
    return;
}


#line 28
void flushMaterial_0(uint bank_0, uint matCount_0, uint matId_0, float3 ind_0, float3 alb_0, KernelContext_0 thread* kernelContext_1)
{

#line 28
    bool _S1;

    if(matId_0 == 0U)
    {

#line 30
        _S1 = true;

#line 30
    }
    else
    {

#line 30
        _S1 = matId_0 > matCount_0;

#line 30
    }

#line 30
    if(_S1)
    {

#line 31
        return;
    }

#line 32
    uint base_0 = (bank_0 * matCount_0 + (matId_0 - 1U)) * 6U;

#line 32
    atomicAddF32_0(base_0, ind_0.x, kernelContext_1);

#line 32
    atomicAddF32_0(base_0 + 1U, ind_0.y, kernelContext_1);

#line 32
    atomicAddF32_0(base_0 + 2U, ind_0.z, kernelContext_1);

#line 32
    atomicAddF32_0(base_0 + 3U, alb_0.x, kernelContext_1);

#line 32
    atomicAddF32_0(base_0 + 4U, alb_0.y, kernelContext_1);

#line 32
    atomicAddF32_0(base_0 + 5U, alb_0.z, kernelContext_1);

#line 39
    return;
}


[[kernel]] void stylize_ambient_tex(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], texture2d<uint, access::sample> lowIds_1 [[texture(1)]], texture2d<float, access::sample> lowIndirect_1 [[texture(0)]], float device* lowAlbedoDepth_1 [[buffer(1)]], uint device* ambientSums_1 [[buffer(2)]])
{

#line 43
    thread KernelContext_0 kernelContext_2;

#line 43
    (&kernelContext_2)->params_0 = params_1;

#line 43
    (&kernelContext_2)->lowIds_0 = lowIds_1;

#line 43
    (&kernelContext_2)->lowIndirect_0 = lowIndirect_1;

#line 43
    (&kernelContext_2)->lowAlbedoDepth_0 = lowAlbedoDepth_1;

#line 43
    (&kernelContext_2)->ambientSums_0 = ambientSums_1;

    uint w_0 = params_1[0U];

    uint pixels_0 = w_0 * params_1[1U];
    uint _S2 = tid_0.x;

#line 48
    uint start_0 = _S2 * 64U;
    if(start_0 >= pixels_0)
    {

#line 50
        return;
    }

#line 51
    uint _S3 = min(start_0 + 64U, pixels_0);
    uint matCount_1 = (&kernelContext_2)->params_0[2U];
    bool _S4 = (&kernelContext_2)->params_0[3U] != 0U;
    uint bank_1 = _S2 & 7U;


    float3 _S5 = float3(0.0f) ;

#line 57
    uint curMat_0 = 0U;

#line 57
    uint i_0 = start_0;

#line 57
    float3 accInd_0 = _S5;

#line 57
    float3 accAlb_0 = _S5;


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
        uint x_0 = i_0 % w_0;
        uint y_0 = i_0 / w_0;
        int3 _S6 = int3(int(x_0), int(y_0), int(0));

#line 64
        uint id_0 = (((&kernelContext_2)->lowIds_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z)).xy).y;
        if(id_0 == 0U)
        {

#line 66
            i_0 = i_0 + 1U;

#line 60
            continue;
        }

#line 60
        float3 ind_1;

#line 67
        if(_S4)
        {

#line 67
            ind_1 = (((&kernelContext_2)->lowIndirect_0).read(vec<uint,2>(((_S6)).xy), uint(((_S6)).z))).xyz;

#line 67
        }
        else
        {

#line 67
            ind_1 = _S5;

#line 67
        }
        uint _S7 = 4U * i_0;

#line 68
        float3 alb_1 = float3((&kernelContext_2)->lowAlbedoDepth_0[_S7], (&kernelContext_2)->lowAlbedoDepth_0[_S7 + 1U], (&kernelContext_2)->lowAlbedoDepth_0[_S7 + 2U]);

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

