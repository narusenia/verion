#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 55 "shaders/include/rc_common.slang"
float3 rcOctDecode_0(float2 uv_0)
{
    float2 f_0 = uv_0 * float2(2.0f)  - float2(1.0f) ;
    float _S1 = f_0.x;

#line 58
    float _S2 = f_0.y;

#line 58
    float _S3 = 1.0f - abs(_S1) - abs(_S2);

#line 58
    thread float3 n_0 = float3(_S1, _S2, _S3);
    float t_0 = saturate(- _S3);
    float2 _S4 = float2(_S1, _S2);

#line 60
    float _S5;

#line 60
    if(_S1 >= 0.0f)
    {

#line 60
        _S5 = - t_0;

#line 60
    }
    else
    {

#line 60
        _S5 = t_0;

#line 60
    }

#line 60
    float _S6;

#line 60
    if((n_0.y) >= 0.0f)
    {

#line 60
        _S6 = - t_0;

#line 60
    }
    else
    {

#line 60
        _S6 = t_0;

#line 60
    }

#line 60
    n_0.xy = _S4 + float2(_S5, _S6);
    return normalize(n_0);
}


#line 84
float3 rcUnpackOct16x2_0(uint packed_0)
{

    return rcOctDecode_0(float2(float(packed_0 & 65535U), float(packed_0 >> 16U)) * float2(1.5259021893143654e-05f) );
}


#line 31
struct RcProbeHeader_0
{
    float3 worldPos_0;
    float depth_0;
    float3 normal_0;
    uint2 pixel_0;
    uint instId_0;
    uint matId_0;
    uint flags_0;
};


#line 110
RcProbeHeader_0 rcLoadProbeHeader_0(uint device* buf_0, uint idx_0)
{
    uint o_0 = idx_0 * 8U;
    thread RcProbeHeader_0 h_0;
    (&h_0)->worldPos_0 = float3((as_type<float>((buf_0[o_0]))), (as_type<float>((buf_0[o_0 + 1U]))), (as_type<float>((buf_0[o_0 + 2U]))));
    (&h_0)->depth_0 = (as_type<float>((buf_0[o_0 + 3U])));
    (&h_0)->normal_0 = rcUnpackOct16x2_0(buf_0[o_0 + 4U]);
    uint px_0 = buf_0[o_0 + 5U];
    (&h_0)->pixel_0 = uint2(px_0 & 65535U, px_0 >> 16U);
    uint im_0 = buf_0[o_0 + 6U];
    (&h_0)->instId_0 = im_0 & 65535U;
    (&h_0)->matId_0 = im_0 >> 16U;
    (&h_0)->flags_0 = buf_0[o_0 + 7U];
    return h_0;
}


#line 243
float rcWrcCellSize_0(float baseSpacing_0, uint cascade_0)
{
    return max(baseSpacing_0, 0.25f) * exp2(float(cascade_0));
}

int3 rcWrcCamCell_0(float3 camPos_0, float cellSize_0)
{
    return int3(floor(camPos_0 / float3(cellSize_0) ));
}


#line 282
uint rcWrcSelectCascade_0(float3 worldPos_1, float3 camPos_1, float baseSpacing_1)
{

#line 282
    uint c_0 = 0U;

    for(;;)
    {

#line 284
        if(c_0 < 4U)
        {
        }
        else
        {

#line 284
            break;
        }
        float cs_0 = rcWrcCellSize_0(baseSpacing_1, c_0);


        int3 rel_0 = int3(floor(worldPos_1 / float3(cs_0)  - float3(0.5f) )) - rcWrcCamCell_0(camPos_1, cs_0);
        int _S7 = rel_0.x;

#line 290
        bool _S8;

#line 290
        if(_S7 >= int(-7))
        {

#line 290
            _S8 = _S7 <= int(6);

#line 290
        }
        else
        {

#line 290
            _S8 = false;

#line 290
        }

#line 290
        bool _S9;

#line 290
        if(_S8)
        {

#line 290
            _S9 = (rel_0.y) >= int(-7);

#line 290
        }
        else
        {

#line 290
            _S9 = false;

#line 290
        }

#line 290
        bool _S10;

#line 290
        if(_S9)
        {

#line 290
            _S10 = (rel_0.y) <= int(6);

#line 290
        }
        else
        {

#line 290
            _S10 = false;

#line 290
        }

#line 290
        bool _S11;

#line 290
        if(_S10)
        {

#line 290
            _S11 = (rel_0.z) >= int(-7);

#line 290
        }
        else
        {

#line 290
            _S11 = false;

#line 290
        }

#line 290
        bool _S12;

#line 290
        if(_S11)
        {

#line 290
            _S12 = (rel_0.z) <= int(6);

#line 290
        }
        else
        {

#line 290
            _S12 = false;

#line 290
        }

#line 290
        if(_S12)
        {

#line 291
            return c_0;
        }

#line 284
        c_0 = c_0 + 1U;

#line 284
    }

#line 293
    return 4U;
}


#line 253
uint rcWrcClipIndex_0(uint cascade_1, int3 worldCell_0)
{
    uint3 _S13 = uint3(worldCell_0 & int3(int(15), int(15), int(15)));
    return cascade_1 * 4096U + ((_S13.z * 16U + _S13.y) * 16U + _S13.x);
}


#line 276
uint rcWrcMetaCascade_0(uint packed_1)
{

#line 276
    return packed_1 & 7U;
}


#line 271
uint rcWrcPackMeta_0(uint cascade_2, uint lastFrame_0, uint sampleCount_0)
{
    return ((cascade_2 & 7U) | ((lastFrame_0 & 8191U) << 3U)) | (((min(sampleCount_0, 65535U)) & 65535U) << 16U);
}


uint rcWrcMetaLastFrame_0(uint packed_2)
{

#line 277
    return (packed_2 >> 3U) & 8191U;
}


#line 278
uint rcWrcMetaSampleCount_0(uint packed_3)
{

#line 278
    return (packed_3 >> 16U) & 65535U;
}


#line 15 "shaders/aerion/rc_world_mark.slang"
struct KernelContext_0
{
    uint device* wrcParams_0;
    uint device* wrcClipmap_0;
    uint device* wrcProbeMeta_0;
    uint device* rcIndirectArgs_0;
    uint device* rcParams_0;
    uint device* rcProbeHeaders_0;
    uint device* wrcUpdateQueue_0;
};


#line 17
void markWorldCell_0(uint cascade_3, int3 wc_0, uint frameTag_0, uint budget_0, KernelContext_0 thread* kernelContext_0)
{
    uint clipIdx_0 = rcWrcClipIndex_0(cascade_3, wc_0);
    uint device* _S14 = kernelContext_0->wrcClipmap_0+clipIdx_0;

#line 20
    uint slot_0 = *_S14;

#line 20
    bool needsAlloc_0;


    if((*_S14) < 4096U)
    {
        uint mo_0 = slot_0 * 4U;

        uint packed_4 = *(kernelContext_0->wrcProbeMeta_0+(mo_0 + 3U));
        if(all(int3((as_type<int>((*(kernelContext_0->wrcProbeMeta_0+mo_0)))), (as_type<int>((*(kernelContext_0->wrcProbeMeta_0+(mo_0 + 1U))))), (as_type<int>((*(kernelContext_0->wrcProbeMeta_0+(mo_0 + 2U)))))) == wc_0))
        {

#line 28
            needsAlloc_0 = (rcWrcMetaCascade_0(packed_4)) == cascade_3;

#line 28
        }
        else
        {

#line 28
            needsAlloc_0 = false;

#line 28
        }

#line 28
        needsAlloc_0 = !needsAlloc_0;

#line 23
    }
    else
    {

#line 23
        needsAlloc_0 = true;

#line 23
    }

#line 23
    uint slot_1;

#line 34
    if(needsAlloc_0)
    {

#line 40
        uint raw_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_0->wrcUpdateQueue_0+3U)), 1U, memory_order_relaxed);
        uint newSlot_0 = raw_0 & 4095U;
        uint nmo_0 = newSlot_0 * 4U;
        *(kernelContext_0->wrcProbeMeta_0+nmo_0) = (as_type<uint>((wc_0.x)));
        *(kernelContext_0->wrcProbeMeta_0+(nmo_0 + 1U)) = (as_type<uint>((wc_0.y)));
        *(kernelContext_0->wrcProbeMeta_0+(nmo_0 + 2U)) = (as_type<uint>((wc_0.z)));

        *(kernelContext_0->wrcProbeMeta_0+(nmo_0 + 3U)) = rcWrcPackMeta_0(cascade_3, (frameTag_0 + 1U) & 8191U, 0U);
        threadgroup_barrier(mem_flags::mem_device | mem_flags::mem_threadgroup | mem_flags::mem_texture | mem_flags::mem_threadgroup_imageblock);


        uint prevClip_0;
        {
        uint _metal_cas_comparand = slot_0;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_0->wrcClipmap_0+clipIdx_0)), &_metal_cas_comparand, newSlot_0, memory_order_relaxed, memory_order_relaxed);
        prevClip_0 = _metal_cas_comparand;
        }

#line 52
        if(prevClip_0 == slot_0)
        {

#line 52
            slot_1 = newSlot_0;

#line 52
        }
        else
        {

#line 52
            slot_1 = prevClip_0;

#line 52
        }

#line 34
    }
    else
    {

#line 34
        slot_1 = slot_0;

#line 34
    }

#line 55
    if(slot_1 >= 4096U)
    {

#line 56
        return;
    }

    uint _S15 = slot_1 * 4U + 3U;

#line 59
    uint device* _S16 = kernelContext_0->wrcProbeMeta_0+_S15;

#line 59
    uint curPacked_0 = *_S16;
    if((rcWrcMetaCascade_0(*_S16)) != cascade_3)
    {

#line 61
        return;
    }

    uint samples_0 = rcWrcMetaSampleCount_0(curPacked_0);
    if((rcWrcMetaLastFrame_0(curPacked_0)) == frameTag_0)
    {

#line 66
        return;
    }

    if(samples_0 >= 6U)
    {

#line 69
        needsAlloc_0 = ((slot_1 + frameTag_0) & 3U) != 0U;

#line 69
    }
    else
    {

#line 69
        needsAlloc_0 = false;

#line 69
    }

#line 69
    if(needsAlloc_0)
    {

#line 70
        return;
    }


    uint oldPacked_0;
    {
    uint _metal_cas_comparand = curPacked_0;
    atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_0->wrcProbeMeta_0+_S15)), &_metal_cas_comparand, rcWrcPackMeta_0(cascade_3, frameTag_0, samples_0), memory_order_relaxed, memory_order_relaxed);
    oldPacked_0 = _metal_cas_comparand;
    }

#line 75
    if(oldPacked_0 == curPacked_0)
    {

        uint qIdx_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_0->wrcUpdateQueue_0+0U)), 1U, memory_order_relaxed);
        if(qIdx_0 < budget_0)
        {
            *(kernelContext_0->wrcUpdateQueue_0+(4U + qIdx_0)) = slot_1;

#line 79
        }
        else
        {



            uint _S17 = atomic_fetch_min_explicit(((atomic_uint device*)(kernelContext_0->wrcUpdateQueue_0+0U)), budget_0, memory_order_relaxed);

#line 79
        }

#line 75
    }

#line 88
    return;
}


[[kernel]] void rc_world_mark(uint3 tid_0 [[thread_position_in_grid]], uint device* wrcParams_1 [[buffer(3)]], uint device* wrcClipmap_1 [[buffer(4)]], uint device* wrcProbeMeta_1 [[buffer(5)]], uint device* rcIndirectArgs_1 [[buffer(2)]], uint device* rcParams_1 [[buffer(0)]], uint device* rcProbeHeaders_1 [[buffer(1)]], uint device* wrcUpdateQueue_1 [[buffer(6)]])
{

#line 92
    thread KernelContext_0 kernelContext_1;

#line 92
    (&kernelContext_1)->wrcParams_0 = wrcParams_1;

#line 92
    (&kernelContext_1)->wrcClipmap_0 = wrcClipmap_1;

#line 92
    (&kernelContext_1)->wrcProbeMeta_0 = wrcProbeMeta_1;

#line 92
    (&kernelContext_1)->rcIndirectArgs_0 = rcIndirectArgs_1;

#line 92
    (&kernelContext_1)->rcParams_0 = rcParams_1;

#line 92
    (&kernelContext_1)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 92
    (&kernelContext_1)->wrcUpdateQueue_0 = wrcUpdateQueue_1;

    uint idx_1 = tid_0.x;

#line 94
    uint c_1;



    if(wrcParams_1[3U] != 0U)
    {

        uint _S18 = max((&kernelContext_1)->wrcParams_0[8U], 64U);

#line 101
        c_1 = idx_1;
        for(;;)
        {

#line 102
            if(c_1 < 16384U)
            {
            }
            else
            {

#line 102
                break;
            }
            *((&kernelContext_1)->wrcClipmap_0+c_1) = 4294967295U;

#line 102
            c_1 = c_1 + _S18;

#line 102
        }

#line 102
        uint p_0 = idx_1;



        for(;;)
        {

#line 106
            if(p_0 < 4096U)
            {
            }
            else
            {

#line 106
                break;
            }
            uint pmo_0 = p_0 * 4U;
            *((&kernelContext_1)->wrcProbeMeta_0+pmo_0) = 0U;
            *((&kernelContext_1)->wrcProbeMeta_0+(pmo_0 + 1U)) = 0U;
            *((&kernelContext_1)->wrcProbeMeta_0+(pmo_0 + 2U)) = 0U;
            *((&kernelContext_1)->wrcProbeMeta_0+(pmo_0 + 3U)) = 0U;

#line 106
            p_0 = p_0 + _S18;

#line 106
        }

#line 114
        return;
    }


    if(idx_1 >= (min((&kernelContext_1)->rcIndirectArgs_0[0U], (&kernelContext_1)->rcParams_0[6U])))
    {

#line 119
        return;
    }
    RcProbeHeader_0 h_1 = rcLoadProbeHeader_0((&kernelContext_1)->rcProbeHeaders_0, idx_1);
    if(((h_1.flags_0) & 1U) == 0U)
    {

#line 123
        return;
    }
    float baseSpacing_2 = (as_type<float>(((&kernelContext_1)->wrcParams_0[0U])));
    uint _S19 = min((&kernelContext_1)->wrcParams_0[1U], 4096U);
    uint frameTag_1 = (&kernelContext_1)->wrcParams_0[2U] & 8191U;


    uint cascade_4 = rcWrcSelectCascade_0(h_1.worldPos_0, float3((as_type<float>(((&kernelContext_1)->wrcParams_0[4U]))), (as_type<float>(((&kernelContext_1)->wrcParams_0[5U]))), (as_type<float>(((&kernelContext_1)->wrcParams_0[6U])))), baseSpacing_2);
    if(cascade_4 >= 4U)
    {

#line 132
        return;
    }
    float cs_1 = rcWrcCellSize_0(baseSpacing_2, cascade_4);

    float3 sampleP_0 = h_1.worldPos_0 + h_1.normal_0 * float3((cs_1 * 0.25f)) ;
    int3 _S20 = int3(floor(sampleP_0 / float3(cs_1)  - float3(0.5f) ));

#line 137
    c_1 = 0U;


    for(;;)
    {

#line 140
        if(c_1 < 8U)
        {
        }
        else
        {

#line 140
            break;
        }

#line 140
        markWorldCell_0(cascade_4, _S20 + int3(int(c_1 & 1U), int((c_1 >> 1U) & 1U), int((c_1 >> 2U) & 1U)), frameTag_1, _S19, &kernelContext_1);

#line 140
        c_1 = c_1 + 1U;

#line 140
    }

#line 147
    uint _S21 = cascade_4 + 1U;

#line 147
    bool _S22;

#line 147
    if(_S21 < 4U)
    {

#line 147
        _S22 = ((idx_1 + frameTag_1) & 3U) == 0U;

#line 147
    }
    else
    {

#line 147
        _S22 = false;

#line 147
    }

#line 147
    if(_S22)
    {

#line 147
        markWorldCell_0(_S21, int3(floor(sampleP_0 / float3(rcWrcCellSize_0(baseSpacing_2, _S21)) )), frameTag_1, _S19, &kernelContext_1);

#line 147
    }

#line 154
    return;
}

