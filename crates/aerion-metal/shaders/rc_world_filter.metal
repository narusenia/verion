#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 49 "shaders/aerion/rc_world_filter.slang"
constant array<int3, int(6)> NEIGHBORS_0 = { { int3(int(1), int(0), int(0)), int3(int(-1), int(0), int(0)), int3(int(0), int(1), int(0)), int3(int(0), int(-1), int(0)), int3(int(0), int(0), int(1)), int3(int(0), int(0), int(-1)) } };

#line 290 "shaders/include/rc_common.slang"
uint rcWrcMetaCascade_0(uint packed_0)
{

#line 290
    return packed_0 & 7U;
}


#line 292
uint rcWrcMetaSampleCount_0(uint packed_1)
{

#line 292
    return (packed_1 >> 16U) & 65535U;
}


#line 257
float rcWrcCellSize_0(float baseSpacing_0, uint cascade_0)
{
    return max(baseSpacing_0, 0.25f) * exp2(float(cascade_0));
}


#line 280
float3 rcWrcCellCenter_0(int3 worldCell_0, float cellSize_0)
{
    return (float3(worldCell_0) + float3(0.5f) ) * float3(cellSize_0) ;
}


#line 55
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


#line 273
uint2 rcWrcAtlasOrigin_0(uint poolSlot_0)
{


    return uint2(poolSlot_0 % 64U * 8U, poolSlot_0 / 64U * 8U);
}


#line 267
uint rcWrcClipIndex_0(uint cascade_1, int3 worldCell_1)
{
    uint3 _S7 = uint3(worldCell_1 & int3(int(15), int(15), int(15)));
    return cascade_1 * 4096U + ((_S7.z * 16U + _S7.y) * 16U + _S7.x);
}


#line 15 "shaders/aerion/rc_world_filter.slang"
struct KernelContext_0
{
    uint device* wrcUpdateQueue_0;
    uint device* wrcProbeMeta_0;
    uint device* wrcParams_0;
    texture2d<float, access::sample> wrcProbeAtlas_0;
    uint device* wrcClipmap_0;
    texture2d<float, access::read_write> wrcProbeAtlasFiltered_0;
};


#line 19
[[kernel]] void rc_world_filter(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* wrcUpdateQueue_1 [[buffer(3)]], uint device* wrcProbeMeta_1 [[buffer(2)]], uint device* wrcParams_1 [[buffer(0)]], texture2d<float, access::sample> wrcProbeAtlas_1 [[texture(0)]], uint device* wrcClipmap_1 [[buffer(1)]], texture2d<float, access::read_write> wrcProbeAtlasFiltered_1 [[texture(1)]])
{

#line 19
    thread KernelContext_0 kernelContext_0;

#line 19
    (&kernelContext_0)->wrcUpdateQueue_0 = wrcUpdateQueue_1;

#line 19
    (&kernelContext_0)->wrcProbeMeta_0 = wrcProbeMeta_1;

#line 19
    (&kernelContext_0)->wrcParams_0 = wrcParams_1;

#line 19
    (&kernelContext_0)->wrcProbeAtlas_0 = wrcProbeAtlas_1;

#line 19
    (&kernelContext_0)->wrcClipmap_0 = wrcClipmap_1;

#line 19
    (&kernelContext_0)->wrcProbeAtlasFiltered_0 = wrcProbeAtlasFiltered_1;


    uint _S8 = gid_0.x;

#line 22
    if(_S8 >= (min(wrcUpdateQueue_1[0U], 4096U)))
    {

#line 23
        return;
    }
    uint slot_0 = (&kernelContext_0)->wrcUpdateQueue_0[4U + _S8];
    if(slot_0 >= 4096U)
    {

#line 27
        return;
    }
    uint mo_0 = slot_0 * 4U;
    int3 wc_0 = int3((as_type<int>(((&kernelContext_0)->wrcProbeMeta_0[mo_0]))), (as_type<int>(((&kernelContext_0)->wrcProbeMeta_0[mo_0 + 1U]))), (as_type<int>(((&kernelContext_0)->wrcProbeMeta_0[mo_0 + 2U]))));
    uint packed_2 = (&kernelContext_0)->wrcProbeMeta_0[mo_0 + 3U];
    uint cascade_2 = rcWrcMetaCascade_0(packed_2);

#line 32
    bool _S9;
    if(cascade_2 >= 4U)
    {

#line 33
        _S9 = true;

#line 33
    }
    else
    {

#line 33
        _S9 = (rcWrcMetaSampleCount_0(packed_2)) == 0U;

#line 33
    }

#line 33
    if(_S9)
    {

#line 34
        return;
    }

    float cs_0 = rcWrcCellSize_0((as_type<float>(((&kernelContext_0)->wrcParams_0[0U]))), cascade_2);
    float3 _S10 = rcWrcCellCenter_0(wc_0, cs_0);

    uint2 _S11 = ltid_0.xy;
    float3 _S12 = rcOctDecode_0((float2(_S11) + float2(0.5f) ) * float2(0.125f) );

    uint2 dstCoord_0 = rcWrcAtlasOrigin_0(slot_0) + _S11;
    int3 _S13 = int3(int2(dstCoord_0), int(0));

#line 44
    float4 center_0 = (((&kernelContext_0)->wrcProbeAtlas_0).read(vec<uint,2>(((_S13)).xy), uint(((_S13)).z)));
    float3 _S14 = center_0.xyz;
    float _S15 = center_0.w;

#line 46
    uint k_0 = 0U;

#line 46
    float3 radSum_0 = _S14;

#line 46
    float hitSum_0 = _S15;

#line 46
    float wSum_0 = 1.0f;

#line 55
    for(;;)
    {

#line 55
        if(k_0 < 6U)
        {
        }
        else
        {

#line 55
            break;
        }
        int3 nwc_0 = wc_0 + NEIGHBORS_0[k_0];

        uint nSlot_0 = (&kernelContext_0)->wrcClipmap_0[rcWrcClipIndex_0(cascade_2, nwc_0)];
        if(nSlot_0 >= 4096U)
        {

#line 60
            _S9 = true;

#line 60
        }
        else
        {

#line 60
            _S9 = nSlot_0 == slot_0;

#line 60
        }

#line 60
        if(_S9)
        {

#line 61
            k_0 = k_0 + 1U;

#line 55
            continue;
        }

#line 63
        uint nmo_0 = nSlot_0 * 4U;

        uint nPacked_0 = (&kernelContext_0)->wrcProbeMeta_0[nmo_0 + 3U];

#line 65
        bool _S16;
        if(any(int3((as_type<int>(((&kernelContext_0)->wrcProbeMeta_0[nmo_0]))), (as_type<int>(((&kernelContext_0)->wrcProbeMeta_0[nmo_0 + 1U]))), (as_type<int>(((&kernelContext_0)->wrcProbeMeta_0[nmo_0 + 2U])))) != nwc_0))
        {

#line 66
            _S16 = true;

#line 66
        }
        else
        {

#line 66
            _S16 = (rcWrcMetaCascade_0(nPacked_0)) != cascade_2;

#line 66
        }

#line 66
        bool _S17;

#line 66
        if(_S16)
        {

#line 66
            _S17 = true;

#line 66
        }
        else
        {

#line 66
            _S17 = (rcWrcMetaSampleCount_0(nPacked_0)) == 0U;

#line 66
        }

#line 66
        if(_S17)
        {

#line 67
            k_0 = k_0 + 1U;

#line 55
            continue;
        }

#line 69
        float3 nPos_0 = rcWrcCellCenter_0(nwc_0, cs_0);

        int3 _S18 = int3(int2(rcWrcAtlasOrigin_0(nSlot_0) + _S11), int(0));

#line 71
        float4 nVal_0 = (((&kernelContext_0)->wrcProbeAtlas_0).read(vec<uint,2>(((_S18)).xy), uint(((_S18)).z)));
        float nHitT_0 = nVal_0.w;

#line 72
        bool _S19;



        if(nHitT_0 > 0.0010000000474974513f)
        {

#line 76
            _S19 = nHitT_0 < 10000.0f;

#line 76
        }
        else
        {

#line 76
            _S19 = false;

#line 76
        }

#line 76
        bool _S20;

#line 76
        float wVis_0;

#line 76
        if(_S19)
        {

            float3 toHit_0 = nPos_0 + _S12 * float3(nHitT_0)  - _S10;
            float dLen_0 = length(toHit_0);
            if(dLen_0 > 9.9999997473787516e-05f)
            {

#line 81
                wVis_0 = smoothstep(0.77999997138977051f, 0.94999998807907104f, dot(_S12, toHit_0 / float3(dLen_0) ));

#line 81
            }
            else
            {

#line 81
                wVis_0 = 0.0f;

#line 81
            }

#line 90
            if(_S15 > 0.0010000000474974513f)
            {

#line 90
                _S20 = _S15 < 10000.0f;

#line 90
            }
            else
            {

#line 90
                _S20 = false;

#line 90
            }

#line 90
            float wVis_1;

#line 90
            if(_S20)
            {

#line 90
                wVis_1 = wVis_0 * smoothstep(0.34999999403953552f, 0.80000001192092896f, min(_S15, dLen_0) / max(_S15, dLen_0));

#line 90
            }
            else
            {

#line 90
                wVis_1 = wVis_0;

#line 90
            }

#line 90
            wVis_0 = wVis_1;

#line 76
        }
        else
        {

#line 96
            if(_S15 > 0.0010000000474974513f)
            {

#line 96
                _S20 = _S15 < 10000.0f;

#line 96
            }
            else
            {

#line 96
                _S20 = false;

#line 96
            }

#line 96
            if(_S20)
            {

#line 96
                wVis_0 = 0.0f;

#line 96
            }
            else
            {

#line 96
                wVis_0 = 1.0f;

#line 96
            }

#line 76
        }

#line 102
        float w_0 = wVis_0 * 0.44999998807907104f;

        float hitSum_1 = hitSum_0 + nHitT_0 * w_0;
        float wSum_1 = wSum_0 + w_0;

#line 105
        radSum_0 = radSum_0 + nVal_0.xyz * float3(w_0) ;

#line 105
        hitSum_0 = hitSum_1;

#line 105
        wSum_0 = wSum_1;

#line 55
        k_0 = k_0 + 1U;

#line 55
    }

#line 108
    (&kernelContext_0)->wrcProbeAtlasFiltered_0.write(float4(max(radSum_0 / float3(wSum_0) , float3(0.0f) ), hitSum_0 / wSum_0),dstCoord_0);
    return;
}

