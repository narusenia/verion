#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 20 "shaders/aerion/cull_indirect.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* drawItems_0;
    uint device* cullCounters_0;
    packed_float4 device* instanceBounds_0;
    texture2d<float, access::sample> prevHiZ_0;
    uint device* indirectArgs_0;
};


#line 23
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 23
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 34
bool frustumVisible_0(float3 bmin_0, float3 bmax_0, KernelContext_0 thread* kernelContext_1)
{

#line 34
    uint p_0 = 0U;

    for(;;)
    {

#line 36
        if(p_0 < 6U)
        {
        }
        else
        {

#line 36
            break;
        }
        uint o_0 = p_0 * 4U;

#line 38
        float _S1 = pf_0(o_0, kernelContext_1);

#line 38
        float _S2 = pf_0(o_0 + 1U, kernelContext_1);

#line 38
        float _S3 = pf_0(o_0 + 2U, kernelContext_1);

#line 38
        float _S4 = pf_0(o_0 + 3U, kernelContext_1);

#line 38
        float _S5;


        if(_S1 >= 0.0f)
        {

#line 41
            _S5 = bmax_0.x;

#line 41
        }
        else
        {

#line 41
            _S5 = bmin_0.x;

#line 41
        }

#line 41
        float _S6;
        if(_S2 >= 0.0f)
        {

#line 42
            _S6 = bmax_0.y;

#line 42
        }
        else
        {

#line 42
            _S6 = bmin_0.y;

#line 42
        }

#line 42
        float _S7;
        if(_S3 >= 0.0f)
        {

#line 43
            _S7 = bmax_0.z;

#line 43
        }
        else
        {

#line 43
            _S7 = bmin_0.z;

#line 43
        }
        if((dot(float3(_S1, _S2, _S3), float3(_S5, _S6, _S7)) + _S4) < 0.0f)
        {

#line 45
            return false;
        }

#line 36
        p_0 = p_0 + 1U;

#line 36
    }

#line 47
    return true;
}


#line 25
float4 mulColMajor_0(uint base_0, float4 v_0, KernelContext_0 thread* kernelContext_2)
{

#line 25
    float _S8 = pf_0(base_0, kernelContext_2);

#line 25
    float _S9 = pf_0(base_0 + 1U, kernelContext_2);

#line 25
    float _S10 = pf_0(base_0 + 2U, kernelContext_2);

#line 25
    float _S11 = pf_0(base_0 + 3U, kernelContext_2);

    float4 c0_0 = float4(_S8, _S9, _S10, _S11);

#line 27
    float _S12 = pf_0(base_0 + 4U, kernelContext_2);

#line 27
    float _S13 = pf_0(base_0 + 5U, kernelContext_2);

#line 27
    float _S14 = pf_0(base_0 + 6U, kernelContext_2);

#line 27
    float _S15 = pf_0(base_0 + 7U, kernelContext_2);
    float4 c1_0 = float4(_S12, _S13, _S14, _S15);

#line 28
    float _S16 = pf_0(base_0 + 8U, kernelContext_2);

#line 28
    float _S17 = pf_0(base_0 + 9U, kernelContext_2);

#line 28
    float _S18 = pf_0(base_0 + 10U, kernelContext_2);

#line 28
    float _S19 = pf_0(base_0 + 11U, kernelContext_2);
    float4 c2_0 = float4(_S16, _S17, _S18, _S19);

#line 29
    float _S20 = pf_0(base_0 + 12U, kernelContext_2);

#line 29
    float _S21 = pf_0(base_0 + 13U, kernelContext_2);

#line 29
    float _S22 = pf_0(base_0 + 14U, kernelContext_2);

#line 29
    float _S23 = pf_0(base_0 + 15U, kernelContext_2);

    return c0_0 * float4(v_0.x)  + c1_0 * float4(v_0.y)  + c2_0 * float4(v_0.z)  + float4(_S20, _S21, _S22, _S23) * float4(v_0.w) ;
}


#line 50
bool hizOccluded_0(float3 bmin_1, float3 bmax_1, uint hizW_0, uint hizH_0, uint hizMips_0, float bias_0, KernelContext_0 thread* kernelContext_3)
{

    float2 _S24 = float2(0.0f, 0.0f);

#line 53
    float2 uvMin_0 = float2(1.0f, 1.0f);

#line 53
    float2 uvMax_0 = _S24;

#line 53
    float minZ_0 = 1.0f;

#line 53
    uint i_1 = 0U;


    for(;;)
    {

#line 56
        if(i_1 < 8U)
        {
        }
        else
        {

#line 56
            break;
        }

#line 56
        float _S25;


        if((i_1 & 1U) != 0U)
        {

#line 59
            _S25 = bmax_1.x;

#line 59
        }
        else
        {

#line 59
            _S25 = bmin_1.x;

#line 59
        }

#line 59
        float _S26;
        if((i_1 & 2U) != 0U)
        {

#line 60
            _S26 = bmax_1.y;

#line 60
        }
        else
        {

#line 60
            _S26 = bmin_1.y;

#line 60
        }

#line 60
        float _S27;
        if((i_1 & 4U) != 0U)
        {

#line 61
            _S27 = bmax_1.z;

#line 61
        }
        else
        {

#line 61
            _S27 = bmin_1.z;

#line 61
        }

#line 61
        float4 _S28 = mulColMajor_0(24U, float4(float3(_S25, _S26, _S27), 1.0f), kernelContext_3);

        float _S29 = _S28.w;

#line 63
        if(_S29 <= 9.9999997473787516e-05f)
        {

#line 64
            return false;
        }

#line 65
        float3 ndc_0 = _S28.xyz / float3(_S29) ;
        float2 uv_0 = float2(0.5f * (ndc_0.x + 1.0f), 0.5f * (1.0f - ndc_0.y));
        float2 _S30 = min(uvMin_0, uv_0);
        float2 _S31 = max(uvMax_0, uv_0);
        float _S32 = min(minZ_0, ndc_0.z);

#line 56
        uint _S33 = i_1 + 1U;

#line 56
        uvMin_0 = _S30;

#line 56
        uvMax_0 = _S31;

#line 56
        minZ_0 = _S32;

#line 56
        i_1 = _S33;

#line 56
    }

#line 72
    if(minZ_0 <= 0.0f)
    {

#line 73
        return false;
    }

#line 73
    bool _S34;

    if((uvMin_0.x) < 0.0f)
    {

#line 75
        _S34 = true;

#line 75
    }
    else
    {

#line 75
        _S34 = (uvMin_0.y) < 0.0f;

#line 75
    }

#line 75
    if(_S34)
    {

#line 75
        _S34 = true;

#line 75
    }
    else
    {

#line 75
        _S34 = (uvMax_0.x) > 1.0f;

#line 75
    }

#line 75
    if(_S34)
    {

#line 75
        _S34 = true;

#line 75
    }
    else
    {

#line 75
        _S34 = (uvMax_0.y) > 1.0f;

#line 75
    }

#line 75
    if(_S34)
    {

#line 76
        return false;
    }
    float2 uvMin_1 = saturate(uvMin_0);
    float2 uvMax_1 = saturate(uvMax_0);
    float _S35 = uvMax_1.x;

#line 80
    float _S36 = uvMin_1.x;
    float _S37 = uvMax_1.y;

#line 81
    float _S38 = uvMin_1.y;

    uint mip_0 = uint(clamp(ceil(log2(max(max((_S35 - _S36) * float(hizW_0), 1.0f), max((_S37 - _S38) * float(hizH_0), 1.0f)))), 0.0f, float(max(hizMips_0, 1U) - 1U)));

    uint _S39 = max(hizW_0 >> mip_0, 1U);
    uint _S40 = max(hizH_0 >> mip_0, 1U);
    float _S41 = float(_S39);

#line 87
    int _S42 = int(_S39) - int(1);

#line 87
    int x0_0 = clamp(int(floor(_S36 * _S41)), int(0), _S42);
    float _S43 = float(_S40);

#line 88
    int _S44 = int(_S40) - int(1);

#line 88
    int y0_0 = clamp(int(floor(_S38 * _S43)), int(0), _S44);
    int x1_0 = clamp(int(floor(_S35 * _S41)), int(0), _S42);
    int y1_0 = clamp(int(floor(_S37 * _S43)), int(0), _S44);

    int _S45 = int(mip_0);

#line 92
    int3 _S46 = int3(x0_0, y0_0, _S45);
    int3 _S47 = int3(x1_0, y0_0, _S45);
    int3 _S48 = int3(x0_0, y1_0, _S45);
    int3 _S49 = int3(x1_0, y1_0, _S45);

    return minZ_0 > (max(max(((kernelContext_3->prevHiZ_0).read(vec<uint,2>(((_S46)).xy), uint(((_S46)).z)).x), ((kernelContext_3->prevHiZ_0).read(vec<uint,2>(((_S47)).xy), uint(((_S47)).z)).x)), max(((kernelContext_3->prevHiZ_0).read(vec<uint,2>(((_S48)).xy), uint(((_S48)).z)).x), ((kernelContext_3->prevHiZ_0).read(vec<uint,2>(((_S49)).xy), uint(((_S49)).z)).x))) + bias_0);
}



[[kernel]] void cull_indirect(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(0)]], uint device* drawItems_1 [[buffer(1)]], uint device* cullCounters_1 [[buffer(4)]], packed_float4 device* instanceBounds_1 [[buffer(2)]], texture2d<float, access::sample> prevHiZ_1 [[texture(0)]], uint device* indirectArgs_1 [[buffer(3)]])
{

#line 102
    thread KernelContext_0 kernelContext_4;

#line 102
    (&kernelContext_4)->params_0 = params_1;

#line 102
    (&kernelContext_4)->drawItems_0 = drawItems_1;

#line 102
    (&kernelContext_4)->cullCounters_0 = cullCounters_1;

#line 102
    (&kernelContext_4)->instanceBounds_0 = instanceBounds_1;

#line 102
    (&kernelContext_4)->prevHiZ_0 = prevHiZ_1;

#line 102
    (&kernelContext_4)->indirectArgs_0 = indirectArgs_1;

    uint idx_0 = tid_0.x;

    if(idx_0 >= params_1[40U])
    {

#line 107
        return;
    }
    uint dBase_0 = idx_0 * 4U;
    uint indexCount_0 = (&kernelContext_4)->drawItems_0[dBase_0];
    uint indexOffset_0 = (&kernelContext_4)->drawItems_0[dBase_0 + 1U];
    uint instanceIndex_0 = (&kernelContext_4)->drawItems_0[dBase_0 + 3U];


    uint _S50 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_4)->cullCounters_0+0U)), 1U, memory_order_relaxed);

    bool visible_0 = indexCount_0 > 0U;

#line 117
    bool visible_1;
    if(visible_0)
    {
        uint _S51 = 2U * idx_0;

#line 120
        float3 bmin_2 = (float4(*((&kernelContext_4)->instanceBounds_0+_S51)) ).xyz;
        float3 bmax_2 = (float4(*((&kernelContext_4)->instanceBounds_0+(_S51 + 1U))) ).xyz;
        if((&kernelContext_4)->params_0[41U] != 0U)
        {

#line 122
            bool _S52 = frustumVisible_0(bmin_2, bmax_2, &kernelContext_4);

#line 122
            visible_1 = !_S52;

#line 122
        }
        else
        {

#line 122
            visible_1 = false;

#line 122
        }

#line 122
        if(visible_1)
        {

            uint _S53 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_4)->cullCounters_0+2U)), 1U, memory_order_relaxed);

#line 125
            visible_1 = false;

#line 122
        }
        else
        {


            if((&kernelContext_4)->params_0[42U] != 0U)
            {

#line 127
                uint _S54 = (&kernelContext_4)->params_0[43U];

#line 127
                uint _S55 = (&kernelContext_4)->params_0[44U];

#line 127
                uint _S56 = (&kernelContext_4)->params_0[45U];

#line 127
                float _S57 = pf_0(46U, &kernelContext_4);

#line 127
                bool _S58 = hizOccluded_0(bmin_2, bmax_2, _S54, _S55, _S56, _S57, &kernelContext_4);

#line 127
                visible_1 = _S58;

#line 127
            }
            else
            {

#line 127
                visible_1 = false;

#line 127
            }

#line 127
            if(visible_1)
            {

                uint _S59 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_4)->cullCounters_0+3U)), 1U, memory_order_relaxed);

#line 130
                visible_1 = false;

#line 127
            }
            else
            {

#line 127
                visible_1 = visible_0;

#line 127
            }

#line 122
        }

#line 118
    }
    else
    {

#line 118
        visible_1 = visible_0;

#line 118
    }

#line 134
    if(visible_1)
    {

#line 135
        uint _S60 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_4)->cullCounters_0+1U)), 1U, memory_order_relaxed);

#line 134
    }


    uint aBase_0 = idx_0 * 5U;
    *((&kernelContext_4)->indirectArgs_0+aBase_0) = indexCount_0;
    uint device* _S61 = (&kernelContext_4)->indirectArgs_0+(aBase_0 + 1U);

#line 139
    uint _S62;

#line 139
    if(visible_1)
    {

#line 139
        _S62 = 1U;

#line 139
    }
    else
    {

#line 139
        _S62 = 0U;

#line 139
    }

#line 139
    *_S61 = _S62;
    *((&kernelContext_4)->indirectArgs_0+(aBase_0 + 2U)) = indexOffset_0;
    *((&kernelContext_4)->indirectArgs_0+(aBase_0 + 3U)) = 0U;
    *((&kernelContext_4)->indirectArgs_0+(aBase_0 + 4U)) = instanceIndex_0;
    return;
}

