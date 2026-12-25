#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 90 "shaders/include/rc_common.slang"
uint2 rcProbeAtlasOrigin_0(uint probeIdx_0, uint atlasCols_0)
{
    uint col_0 = probeIdx_0 % atlasCols_0;
    uint row_0 = probeIdx_0 / atlasCols_0;
    return uint2(col_0 * 8U, row_0 * 8U);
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


#line 16 "shaders/aerion/rc_probe_filter.slang"
struct KernelContext_0
{
    uint device* rcParams_0;
    uint device* rcProbeHeaders_0;
    texture2d<float, access::read_write> rcProbeFilteredOut_0;
    texture2d<float, access::sample> rcProbeRadiance_0;
    float device* curMotion_0;
    texture2d<uint, access::sample> rcPrevTileAdaptive_0;
    uint device* rcPrevProbeHeaders_0;
    texture2d<float, access::sample> rcPrevProbeFiltered_0;
};


#line 23
[[kernel]] void rc_probe_filter(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(0)]], uint device* rcProbeHeaders_1 [[buffer(1)]], texture2d<float, access::read_write> rcProbeFilteredOut_1 [[texture(4)]], texture2d<float, access::sample> rcProbeRadiance_1 [[texture(1)]], float device* curMotion_1 [[buffer(3)]], texture2d<uint, access::sample> rcPrevTileAdaptive_1 [[texture(2)]], uint device* rcPrevProbeHeaders_1 [[buffer(2)]], texture2d<float, access::sample> rcPrevProbeFiltered_1 [[texture(3)]])
{

#line 23
    float3 radSum_0;

#line 23
    float hitSum_0;

#line 23
    bool _S7;

#line 23
    thread KernelContext_0 kernelContext_0;

#line 23
    (&kernelContext_0)->rcParams_0 = rcParams_1;

#line 23
    (&kernelContext_0)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 23
    (&kernelContext_0)->rcProbeFilteredOut_0 = rcProbeFilteredOut_1;

#line 23
    (&kernelContext_0)->rcProbeRadiance_0 = rcProbeRadiance_1;

#line 23
    (&kernelContext_0)->curMotion_0 = curMotion_1;

#line 23
    (&kernelContext_0)->rcPrevTileAdaptive_0 = rcPrevTileAdaptive_1;

#line 23
    (&kernelContext_0)->rcPrevProbeHeaders_0 = rcPrevProbeHeaders_1;

#line 23
    (&kernelContext_0)->rcPrevProbeFiltered_0 = rcPrevProbeFiltered_1;

    uint probeIdx_1 = gid_0.x;
    uint maxProbes_0 = rcParams_1[6U];
    if(probeIdx_1 >= maxProbes_0)
    {

#line 28
        return;
    }
    uint atlasCols_1 = (&kernelContext_0)->rcParams_0[5U];
    uint2 _S8 = rcProbeAtlasOrigin_0(probeIdx_1, atlasCols_1);

#line 31
    uint2 _S9 = ltid_0.xy;

#line 31
    uint2 dstCoord_0 = _S8 + _S9;

    RcProbeHeader_0 h_1 = rcLoadProbeHeader_0((&kernelContext_0)->rcProbeHeaders_0, probeIdx_1);
    if(((h_1.flags_0) & 1U) == 0U)
    {
        (&kernelContext_0)->rcProbeFilteredOut_0.write(float4(0.0f) ,dstCoord_0);
        return;
    }

#line 37
    float2 _S10 = float2(0.5f) ;



    float3 dir_0 = rcOctDecode_0((float2(_S9) + _S10) * float2(0.125f) );


    if((dot(dir_0, h_1.normal_0)) < -0.10000000149011612f)
    {
        (&kernelContext_0)->rcProbeFilteredOut_0.write(float4(0.0f) ,dstCoord_0);
        return;
    }

    int3 _S11 = int3(uint3(dstCoord_0, 0U));

#line 50
    float4 _S12 = (((&kernelContext_0)->rcProbeRadiance_0).read(vec<uint,2>(((_S11)).xy), uint(((_S11)).z)));
    float3 _S13 = _S12.xyz;
    float3 _S14 = _S13 * _S13;
    float _S15 = _S12.w;


    uint _S16 = (&kernelContext_0)->rcParams_0[2U];
    uint _S17 = (&kernelContext_0)->rcParams_0[3U];
    uint tileSize_0 = (&kernelContext_0)->rcParams_0[4U];
    uint rcFlags_0 = (&kernelContext_0)->rcParams_0[8U];
    bool hasPrev_0 = (rcFlags_0 & 16U) != 0U;
    bool clearCache_0 = (rcFlags_0 & 32U) != 0U;
    uint lowW_0 = (&kernelContext_0)->rcParams_0[0U];
    uint lowH_0 = (&kernelContext_0)->rcParams_0[1U];

#line 63
    uint2 _S18 = uint2(tileSize_0) ;

    uint2 _S19 = h_1.pixel_0 / _S18;

#line 65
    int2 _S20 = int2(_S19);
    float _S21 = max(0.079999998211860657f * h_1.depth_0, 0.079999998211860657f);

#line 66
    int dy_0 = int(-1);

#line 66
    float3 radSum_1 = _S13;

#line 66
    float3 radSqSum_0 = _S14;

#line 66
    float hitSum_1 = _S15;

#line 66
    float wSum_0 = 1.0f;


    for(;;)
    {

#line 69
        if(dy_0 <= int(1))
        {
        }
        else
        {

#line 69
            break;
        }

#line 69
        int dx_0 = int(-1);

#line 69
        radSum_0 = radSum_1;

#line 69
        float3 radSqSum_1 = radSqSum_0;

#line 69
        hitSum_0 = hitSum_1;

#line 69
        float wSum_1 = wSum_0;

        for(;;)
        {

#line 71
            if(dx_0 <= int(1))
            {
            }
            else
            {

#line 71
                break;
            }
            if(dx_0 == int(0))
            {

#line 73
                _S7 = dy_0 == int(0);

#line 73
            }
            else
            {

#line 73
                _S7 = false;

#line 73
            }

#line 73
            if(_S7)
            {

#line 74
                dx_0 = dx_0 + int(1);

#line 71
                continue;
            }


            int2 nt_0 = _S20 + int2(dx_0, dy_0);
            int _S22 = nt_0.x;

#line 76
            bool _S23;

#line 76
            if(_S22 < int(0))
            {

#line 76
                _S23 = true;

#line 76
            }
            else
            {

#line 76
                _S23 = (nt_0.y) < int(0);

#line 76
            }

#line 76
            bool _S24;

#line 76
            if(_S23)
            {

#line 76
                _S24 = true;

#line 76
            }
            else
            {

#line 76
                _S24 = _S22 >= int(_S16);

#line 76
            }

#line 76
            bool _S25;

#line 76
            if(_S24)
            {

#line 76
                _S25 = true;

#line 76
            }
            else
            {

#line 76
                _S25 = (nt_0.y) >= int(_S17);

#line 76
            }

#line 76
            if(_S25)
            {

#line 77
                dx_0 = dx_0 + int(1);

#line 71
                continue;
            }

#line 79
            uint nIdx_0 = uint(nt_0.y) * _S16 + uint(_S22);
            if(nIdx_0 == probeIdx_1)
            {

#line 81
                dx_0 = dx_0 + int(1);

#line 71
                continue;
            }

#line 82
            RcProbeHeader_0 nh_0 = rcLoadProbeHeader_0((&kernelContext_0)->rcProbeHeaders_0, nIdx_0);
            if(((nh_0.flags_0) & 1U) == 0U)
            {

#line 84
                dx_0 = dx_0 + int(1);

#line 71
                continue;
            }

#line 87
            float pDist_0 = abs(dot(h_1.normal_0, nh_0.worldPos_0 - h_1.worldPos_0));
            float nDot_0 = dot(h_1.normal_0, nh_0.normal_0);

#line 88
            bool _S26;
            if(pDist_0 > _S21)
            {

#line 89
                _S26 = true;

#line 89
            }
            else
            {

#line 89
                _S26 = nDot_0 < 0.5f;

#line 89
            }

#line 89
            if(_S26)
            {

#line 90
                dx_0 = dx_0 + int(1);

#line 71
                continue;
            }

#line 92
            float wSpatial_0 = exp(- pDist_0 / max(_S21 * 0.44999998807907104f, 0.0010000000474974513f)) * saturate((nDot_0 - 0.5f) * 2.0f);
            if(wSpatial_0 < 0.019999999552965164f)
            {

#line 94
                dx_0 = dx_0 + int(1);

#line 71
                continue;
            }

#line 96
            uint2 _S27 = rcProbeAtlasOrigin_0(nIdx_0, atlasCols_1);
            int3 _S28 = int3(uint3(_S27 + _S9, 0U));

#line 97
            float4 _S29 = (((&kernelContext_0)->rcProbeRadiance_0).read(vec<uint,2>(((_S28)).xy), uint(((_S28)).z)));


            float nHitT_0 = _S29.w;

#line 100
            bool _S30;
            if((dot(dir_0, nh_0.normal_0)) <= 0.019999999552965164f)
            {

#line 101
                _S30 = true;

#line 101
            }
            else
            {

#line 101
                _S30 = nHitT_0 <= 9.9999997473787516e-06f;

#line 101
            }

#line 101
            if(_S30)
            {

#line 102
                dx_0 = dx_0 + int(1);

#line 71
                continue;
            }

#line 71
            bool _S31;

#line 107
            if(nHitT_0 > 0.0010000000474974513f)
            {

#line 107
                _S31 = nHitT_0 < 10000.0f;

#line 107
            }
            else
            {

#line 107
                _S31 = false;

#line 107
            }

#line 107
            float wVis_0;

#line 107
            if(_S31)
            {

                float3 toHit_0 = nh_0.worldPos_0 + dir_0 * float3(nHitT_0)  - h_1.worldPos_0;
                float dLen_0 = length(toHit_0);
                if(dLen_0 > 9.9999997473787516e-05f)
                {

#line 112
                    wVis_0 = smoothstep(0.80000001192092896f, 0.95999997854232788f, dot(dir_0, toHit_0 / float3(dLen_0) ));

#line 112
                }
                else
                {

#line 112
                    wVis_0 = 0.0f;

#line 112
                }

#line 112
                bool _S32;

#line 122
                if(_S15 > 0.0010000000474974513f)
                {

#line 122
                    _S32 = _S15 < 10000.0f;

#line 122
                }
                else
                {

#line 122
                    _S32 = false;

#line 122
                }

#line 122
                float wVis_1;

#line 122
                if(_S32)
                {

#line 122
                    wVis_1 = wVis_0 * smoothstep(0.34999999403953552f, 0.80000001192092896f, min(_S15, dLen_0) / max(_S15, dLen_0));

#line 122
                }
                else
                {

#line 122
                    wVis_1 = wVis_0;

#line 122
                }

#line 122
                wVis_0 = wVis_1;

#line 107
            }
            else
            {

#line 107
                wVis_0 = 1.0f;

#line 107
            }

#line 129
            float w_0 = wSpatial_0 * wVis_0 * 0.75f;
            float3 _S33 = _S29.xyz;

#line 130
            float3 _S34 = float3(w_0) ;
            float3 radSqSum_2 = radSqSum_1 + _S33 * _S33 * _S34;
            float hitSum_2 = hitSum_0 + nHitT_0 * w_0;
            float wSum_2 = wSum_1 + w_0;

#line 133
            radSum_0 = radSum_0 + _S33 * _S34;

#line 133
            radSqSum_1 = radSqSum_2;

#line 133
            hitSum_0 = hitSum_2;

#line 133
            wSum_1 = wSum_2;

#line 71
            dx_0 = dx_0 + int(1);

#line 71
        }

#line 69
        dy_0 = dy_0 + int(1);

#line 69
        radSum_1 = radSum_0;

#line 69
        radSqSum_0 = radSqSum_1;

#line 69
        hitSum_1 = hitSum_0;

#line 69
        wSum_0 = wSum_1;

#line 69
    }

#line 137
    float3 filteredRad_0 = radSum_1 / float3(wSum_0) ;

    float3 _S35 = float3(0.0f) ;

#line 139
    float3 sigma_0 = sqrt(max(radSqSum_0 / float3(wSum_0)  - filteredRad_0 * filteredRad_0, _S35));
    float filteredHit_0 = hitSum_1 / wSum_0;


    if(hasPrev_0)
    {

#line 143
        _S7 = !clearCache_0;

#line 143
    }
    else
    {

#line 143
        _S7 = false;

#line 143
    }

#line 143
    if(_S7)
    {

#line 143
        _S7 = (h_1.pixel_0.x) < lowW_0;

#line 143
    }
    else
    {

#line 143
        _S7 = false;

#line 143
    }

#line 143
    if(_S7)
    {

#line 143
        _S7 = (h_1.pixel_0.y) < lowH_0;

#line 143
    }
    else
    {

#line 143
        _S7 = false;

#line 143
    }

#line 143
    if(_S7)
    {

        uint _S36 = 2U * (h_1.pixel_0.y * lowW_0 + h_1.pixel_0.x);
        float2 prevPx_0 = float2(h_1.pixel_0) + _S10 + float2((&kernelContext_0)->curMotion_0[_S36], (&kernelContext_0)->curMotion_0[_S36 + 1U]);
        float _S37 = prevPx_0.x;

#line 148
        if(_S37 >= 0.0f)
        {

#line 148
            _S7 = _S37 < float(lowW_0);

#line 148
        }
        else
        {

#line 148
            _S7 = false;

#line 148
        }

#line 148
        if(_S7)
        {

#line 148
            _S7 = (prevPx_0.y) >= 0.0f;

#line 148
        }
        else
        {

#line 148
            _S7 = false;

#line 148
        }

#line 148
        if(_S7)
        {

#line 148
            _S7 = (prevPx_0.y) < float(lowH_0);

#line 148
        }
        else
        {

#line 148
            _S7 = false;

#line 148
        }

#line 148
        if(_S7)
        {
            uint prevGridW_0 = (&kernelContext_0)->rcParams_0[12U];
            uint prevGridH_0 = (&kernelContext_0)->rcParams_0[13U];
            uint prevAtlasCols_0 = (&kernelContext_0)->rcParams_0[14U];
            uint2 _S38 = uint2(prevPx_0);

#line 153
            uint2 prevSub_0 = _S38 / uint2(max(tileSize_0 / 2U, 1U)) ;

            int3 _S39 = int3(uint3(min(prevSub_0, uint2(prevGridW_0 * 2U - 1U, prevGridH_0 * 2U - 1U)), 0U));

#line 155
            uint _S40 = (((&kernelContext_0)->rcPrevTileAdaptive_0).read(vec<uint,2>(((_S39)).xy), uint(((_S39)).z)).x);

#line 155
            uint prevIdx_0;
            if(_S40 == 4294967295U)
            {
                uint2 _S41 = _S38 / _S18;

#line 158
                uint2 _S42 = min(_S41, uint2(prevGridW_0 - 1U, prevGridH_0 - 1U));

#line 158
                prevIdx_0 = _S42.y * prevGridW_0 + _S42.x;

#line 156
            }
            else
            {

#line 156
                prevIdx_0 = _S40;

#line 156
            }

#line 161
            if(prevIdx_0 < maxProbes_0)
            {
                RcProbeHeader_0 ph_0 = rcLoadProbeHeader_0((&kernelContext_0)->rcPrevProbeHeaders_0, prevIdx_0);
                if(((ph_0.flags_0) & 1U) != 0U)
                {


                    float nSim_0 = dot(ph_0.normal_0, h_1.normal_0);
                    if((length(ph_0.worldPos_0 - h_1.worldPos_0)) < (max(0.059999998658895493f * h_1.depth_0, 0.059999998658895493f)))
                    {

#line 169
                        _S7 = nSim_0 > 0.85000002384185791f;

#line 169
                    }
                    else
                    {

#line 169
                        _S7 = false;

#line 169
                    }

#line 169
                    if(_S7)
                    {
                        uint2 _S43 = rcProbeAtlasOrigin_0(prevIdx_0, prevAtlasCols_0);
                        int3 _S44 = int3(uint3(_S43 + _S9, 0U));

#line 172
                        float4 _S45 = (((&kernelContext_0)->rcPrevProbeFiltered_0).read(vec<uint,2>(((_S44)).xy), uint(((_S44)).z)));

                        float3 _S46 = max(sigma_0 * float3(2.5f) , filteredRad_0 * float3(0.44999998807907104f)  + float3(0.059999998658895493f) );

#line 180
                        float _S47 = mix(_S45.w, filteredHit_0, 0.34999999403953552f);

#line 180
                        radSum_0 = mix(clamp(_S45.xyz, max(filteredRad_0 - _S46, _S35), filteredRad_0 + _S46), filteredRad_0, float3(0.34999999403953552f) );

#line 180
                        hitSum_0 = _S47;

#line 169
                    }
                    else
                    {

#line 169
                        radSum_0 = filteredRad_0;

#line 169
                        hitSum_0 = filteredHit_0;

#line 169
                    }

#line 164
                }
                else
                {

#line 164
                    radSum_0 = filteredRad_0;

#line 164
                    hitSum_0 = filteredHit_0;

#line 164
                }

#line 161
            }
            else
            {

#line 161
                radSum_0 = filteredRad_0;

#line 161
                hitSum_0 = filteredHit_0;

#line 161
            }

#line 148
        }
        else
        {

#line 148
            radSum_0 = filteredRad_0;

#line 148
            hitSum_0 = filteredHit_0;

#line 148
        }

#line 143
    }
    else
    {

#line 143
        radSum_0 = filteredRad_0;

#line 143
        hitSum_0 = filteredHit_0;

#line 143
    }

#line 187
    (&kernelContext_0)->rcProbeFilteredOut_0.write(float4(max(radSum_0, _S35), hitSum_0),dstCoord_0);
    return;
}

