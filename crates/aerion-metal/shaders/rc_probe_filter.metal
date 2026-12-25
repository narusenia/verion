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


#line 66
float rcOctCellSolidAngle_0(float2 uv_1)
{
    float2 f_1 = uv_1 * float2(2.0f)  - float2(1.0f) ;
    float _S7 = f_1.x;

#line 69
    float _S8 = f_1.y;

#line 69
    float _S9 = 1.0f - abs(_S7) - abs(_S8);

#line 69
    thread float3 p_0 = float3(_S7, _S8, _S9);
    float t_1 = saturate(- _S9);
    float2 _S10 = float2(_S7, _S8);

#line 71
    float _S11;

#line 71
    if(_S7 >= 0.0f)
    {

#line 71
        _S11 = - t_1;

#line 71
    }
    else
    {

#line 71
        _S11 = t_1;

#line 71
    }

#line 71
    float _S12;

#line 71
    if((p_0.y) >= 0.0f)
    {

#line 71
        _S12 = - t_1;

#line 71
    }
    else
    {

#line 71
        _S12 = t_1;

#line 71
    }

#line 71
    p_0.xy = _S10 + float2(_S11, _S12);
    float r2_0 = dot(p_0, p_0);
    return 0.0625f / max(r2_0 * sqrt(r2_0), 9.9999997473787516e-06f);
}


#line 24 "shaders/aerion/rc_probe_filter.slang"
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
    array<float3, int(64)> threadgroup* gsRad_0;
    array<float, int(64)> threadgroup* gsHit_0;
    array<float3, int(64)> threadgroup* gsSumR_0;
    array<float, int(64)> threadgroup* gsSumW_0;
};


#line 28
[[kernel]] void rc_probe_filter(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(0)]], uint device* rcProbeHeaders_1 [[buffer(1)]], texture2d<float, access::read_write> rcProbeFilteredOut_1 [[texture(4)]], texture2d<float, access::sample> rcProbeRadiance_1 [[texture(1)]], float device* curMotion_1 [[buffer(3)]], texture2d<uint, access::sample> rcPrevTileAdaptive_1 [[texture(2)]], uint device* rcPrevProbeHeaders_1 [[buffer(2)]], texture2d<float, access::sample> rcPrevProbeFiltered_1 [[texture(3)]])
{

#line 28
    bool _S13;

#line 28
    thread KernelContext_0 kernelContext_0;

#line 28
    (&kernelContext_0)->rcParams_0 = rcParams_1;

#line 28
    (&kernelContext_0)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 28
    (&kernelContext_0)->rcProbeFilteredOut_0 = rcProbeFilteredOut_1;

#line 28
    (&kernelContext_0)->rcProbeRadiance_0 = rcProbeRadiance_1;

#line 28
    (&kernelContext_0)->curMotion_0 = curMotion_1;

#line 28
    (&kernelContext_0)->rcPrevTileAdaptive_0 = rcPrevTileAdaptive_1;

#line 28
    (&kernelContext_0)->rcPrevProbeHeaders_0 = rcPrevProbeHeaders_1;

#line 28
    (&kernelContext_0)->rcPrevProbeFiltered_0 = rcPrevProbeFiltered_1;

#line 28
    threadgroup array<float3, int(64)> gsRad_1;

#line 28
    (&kernelContext_0)->gsRad_0 = &gsRad_1;

#line 28
    threadgroup array<float, int(64)> gsHit_1;

#line 28
    (&kernelContext_0)->gsHit_0 = &gsHit_1;

#line 28
    threadgroup array<float3, int(64)> gsSumR_1;

#line 28
    (&kernelContext_0)->gsSumR_0 = &gsSumR_1;

#line 28
    threadgroup array<float, int(64)> gsSumW_1;

#line 28
    (&kernelContext_0)->gsSumW_0 = &gsSumW_1;

    uint probeIdx_1 = gid_0.x;
    uint maxProbes_0 = rcParams_1[6U];
    if(probeIdx_1 >= maxProbes_0)
    {

#line 33
        return;
    }
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;
    uint atlasCols_1 = (&kernelContext_0)->rcParams_0[5U];
    uint2 _S14 = rcProbeAtlasOrigin_0(probeIdx_1, atlasCols_1);

#line 37
    uint2 _S15 = ltid_0.xy;

#line 37
    uint2 dstCoord_0 = _S14 + _S15;

    RcProbeHeader_0 h_1 = rcLoadProbeHeader_0((&kernelContext_0)->rcProbeHeaders_0, probeIdx_1);
    if(((h_1.flags_0) & 1U) == 0U)
    {
        (&kernelContext_0)->rcProbeFilteredOut_0.write(float4(0.0f) ,dstCoord_0);
        return;
    }

#line 43
    float2 _S16 = float2(0.5f) ;


    float2 octUv_0 = (float2(_S15) + _S16) * float2(0.125f) ;
    float3 dir_0 = rcOctDecode_0(octUv_0);
    float nd_0 = dot(dir_0, h_1.normal_0);
    bool isUpper_0 = nd_0 >= -0.10000000149011612f;

    float3 _S17 = float3(0.0f) ;

#line 51
    float3 outRad_0;

#line 51
    float3 filteredRad_0;

#line 51
    float wUp_0;

#line 51
    float filteredHit_0;

#line 51
    uint s_0;

    if(isUpper_0)
    {
        int3 _S18 = int3(uint3(dstCoord_0, 0U));

#line 55
        float4 _S19 = (((&kernelContext_0)->rcProbeRadiance_0).read(vec<uint,2>(((_S18)).xy), uint(((_S18)).z)));
        float3 _S20 = _S19.xyz;
        float3 _S21 = _S20 * _S20;
        float _S22 = _S19.w;


        uint _S23 = (&kernelContext_0)->rcParams_0[2U];
        uint _S24 = (&kernelContext_0)->rcParams_0[3U];
        uint tileSize_0 = (&kernelContext_0)->rcParams_0[4U];
        uint rcFlags_0 = (&kernelContext_0)->rcParams_0[8U];
        bool hasPrev_0 = (rcFlags_0 & 16U) != 0U;
        bool clearCache_0 = (rcFlags_0 & 32U) != 0U;
        uint lowW_0 = (&kernelContext_0)->rcParams_0[0U];
        uint lowH_0 = (&kernelContext_0)->rcParams_0[1U];

#line 68
        uint2 _S25 = uint2(tileSize_0) ;

        uint2 _S26 = h_1.pixel_0 / _S25;

#line 70
        int2 _S27 = int2(_S26);
        float _S28 = max(0.079999998211860657f * h_1.depth_0, 0.079999998211860657f);

#line 71
        int dy_0 = int(-1);

#line 71
        outRad_0 = _S20;

#line 71
        float3 radSqSum_0 = _S21;

#line 71
        wUp_0 = _S22;

#line 71
        float wSum_0 = 1.0f;


        for(;;)
        {

#line 74
            if(dy_0 <= int(1))
            {
            }
            else
            {

#line 74
                break;
            }

#line 74
            int dx_0 = int(-1);

#line 74
            filteredRad_0 = outRad_0;

#line 74
            float3 radSqSum_1 = radSqSum_0;

#line 74
            filteredHit_0 = wUp_0;

#line 74
            float wSum_1 = wSum_0;

            for(;;)
            {

#line 76
                if(dx_0 <= int(1))
                {
                }
                else
                {

#line 76
                    break;
                }
                if(dx_0 == int(0))
                {

#line 78
                    _S13 = dy_0 == int(0);

#line 78
                }
                else
                {

#line 78
                    _S13 = false;

#line 78
                }

#line 78
                if(_S13)
                {

#line 79
                    dx_0 = dx_0 + int(1);

#line 76
                    continue;
                }


                int2 nt_0 = _S27 + int2(dx_0, dy_0);
                int _S29 = nt_0.x;

#line 81
                bool _S30;

#line 81
                if(_S29 < int(0))
                {

#line 81
                    _S30 = true;

#line 81
                }
                else
                {

#line 81
                    _S30 = (nt_0.y) < int(0);

#line 81
                }

#line 81
                bool _S31;

#line 81
                if(_S30)
                {

#line 81
                    _S31 = true;

#line 81
                }
                else
                {

#line 81
                    _S31 = _S29 >= int(_S23);

#line 81
                }

#line 81
                bool _S32;

#line 81
                if(_S31)
                {

#line 81
                    _S32 = true;

#line 81
                }
                else
                {

#line 81
                    _S32 = (nt_0.y) >= int(_S24);

#line 81
                }

#line 81
                if(_S32)
                {

#line 82
                    dx_0 = dx_0 + int(1);

#line 76
                    continue;
                }

#line 84
                uint nIdx_0 = uint(nt_0.y) * _S23 + uint(_S29);
                if(nIdx_0 == probeIdx_1)
                {

#line 86
                    dx_0 = dx_0 + int(1);

#line 76
                    continue;
                }

#line 87
                RcProbeHeader_0 nh_0 = rcLoadProbeHeader_0((&kernelContext_0)->rcProbeHeaders_0, nIdx_0);
                if(((nh_0.flags_0) & 1U) == 0U)
                {

#line 89
                    dx_0 = dx_0 + int(1);

#line 76
                    continue;
                }

#line 92
                float pDist_0 = abs(dot(h_1.normal_0, nh_0.worldPos_0 - h_1.worldPos_0));
                float nDot_0 = dot(h_1.normal_0, nh_0.normal_0);

#line 93
                bool _S33;
                if(pDist_0 > _S28)
                {

#line 94
                    _S33 = true;

#line 94
                }
                else
                {

#line 94
                    _S33 = nDot_0 < 0.5f;

#line 94
                }

#line 94
                if(_S33)
                {

#line 95
                    dx_0 = dx_0 + int(1);

#line 76
                    continue;
                }

#line 97
                float wSpatial_0 = exp(- pDist_0 / max(_S28 * 0.44999998807907104f, 0.0010000000474974513f)) * saturate((nDot_0 - 0.5f) * 2.0f);
                if(wSpatial_0 < 0.019999999552965164f)
                {

#line 99
                    dx_0 = dx_0 + int(1);

#line 76
                    continue;
                }

#line 101
                uint2 _S34 = rcProbeAtlasOrigin_0(nIdx_0, atlasCols_1);
                int3 _S35 = int3(uint3(_S34 + _S15, 0U));

#line 102
                float4 _S36 = (((&kernelContext_0)->rcProbeRadiance_0).read(vec<uint,2>(((_S35)).xy), uint(((_S35)).z)));


                float nHitT_0 = _S36.w;

#line 105
                bool _S37;
                if((dot(dir_0, nh_0.normal_0)) <= 0.019999999552965164f)
                {

#line 106
                    _S37 = true;

#line 106
                }
                else
                {

#line 106
                    _S37 = nHitT_0 <= 9.9999997473787516e-06f;

#line 106
                }

#line 106
                if(_S37)
                {

#line 107
                    dx_0 = dx_0 + int(1);

#line 76
                    continue;
                }

#line 76
                bool _S38;

#line 112
                if(nHitT_0 > 0.0010000000474974513f)
                {

#line 112
                    _S38 = nHitT_0 < 10000.0f;

#line 112
                }
                else
                {

#line 112
                    _S38 = false;

#line 112
                }

#line 112
                float wVis_0;

#line 112
                if(_S38)
                {

                    float3 toHit_0 = nh_0.worldPos_0 + dir_0 * float3(nHitT_0)  - h_1.worldPos_0;
                    float dLen_0 = length(toHit_0);
                    if(dLen_0 > 9.9999997473787516e-05f)
                    {

#line 117
                        wVis_0 = smoothstep(0.80000001192092896f, 0.95999997854232788f, dot(dir_0, toHit_0 / float3(dLen_0) ));

#line 117
                    }
                    else
                    {

#line 117
                        wVis_0 = 0.0f;

#line 117
                    }

#line 117
                    bool _S39;

#line 127
                    if(_S22 > 0.0010000000474974513f)
                    {

#line 127
                        _S39 = _S22 < 10000.0f;

#line 127
                    }
                    else
                    {

#line 127
                        _S39 = false;

#line 127
                    }

#line 127
                    float wVis_1;

#line 127
                    if(_S39)
                    {

#line 127
                        wVis_1 = wVis_0 * smoothstep(0.34999999403953552f, 0.80000001192092896f, min(_S22, dLen_0) / max(_S22, dLen_0));

#line 127
                    }
                    else
                    {

#line 127
                        wVis_1 = wVis_0;

#line 127
                    }

#line 127
                    wVis_0 = wVis_1;

#line 112
                }
                else
                {

#line 112
                    wVis_0 = 1.0f;

#line 112
                }

#line 134
                float w_0 = wSpatial_0 * wVis_0 * 0.75f;
                float3 _S40 = _S36.xyz;

#line 135
                float3 _S41 = float3(w_0) ;
                float3 radSqSum_2 = radSqSum_1 + _S40 * _S40 * _S41;
                float hitSum_0 = filteredHit_0 + nHitT_0 * w_0;
                float wSum_2 = wSum_1 + w_0;

#line 138
                filteredRad_0 = filteredRad_0 + _S40 * _S41;

#line 138
                radSqSum_1 = radSqSum_2;

#line 138
                filteredHit_0 = hitSum_0;

#line 138
                wSum_1 = wSum_2;

#line 76
                dx_0 = dx_0 + int(1);

#line 76
            }

#line 74
            dy_0 = dy_0 + int(1);

#line 74
            outRad_0 = filteredRad_0;

#line 74
            radSqSum_0 = radSqSum_1;

#line 74
            wUp_0 = filteredHit_0;

#line 74
            wSum_0 = wSum_1;

#line 74
        }

#line 142
        float3 filteredRad_1 = outRad_0 / float3(wSum_0) ;

        float3 sigma_0 = sqrt(max(radSqSum_0 / float3(wSum_0)  - filteredRad_1 * filteredRad_1, _S17));
        float filteredHit_1 = wUp_0 / wSum_0;


        if(hasPrev_0)
        {

#line 148
            _S13 = !clearCache_0;

#line 148
        }
        else
        {

#line 148
            _S13 = false;

#line 148
        }

#line 148
        if(_S13)
        {

#line 148
            _S13 = (h_1.pixel_0.x) < lowW_0;

#line 148
        }
        else
        {

#line 148
            _S13 = false;

#line 148
        }

#line 148
        if(_S13)
        {

#line 148
            _S13 = (h_1.pixel_0.y) < lowH_0;

#line 148
        }
        else
        {

#line 148
            _S13 = false;

#line 148
        }

#line 148
        if(_S13)
        {

            uint _S42 = 2U * (h_1.pixel_0.y * lowW_0 + h_1.pixel_0.x);
            float2 prevPx_0 = float2(h_1.pixel_0) + _S16 + float2((&kernelContext_0)->curMotion_0[_S42], (&kernelContext_0)->curMotion_0[_S42 + 1U]);
            float _S43 = prevPx_0.x;

#line 153
            if(_S43 >= 0.0f)
            {

#line 153
                _S13 = _S43 < float(lowW_0);

#line 153
            }
            else
            {

#line 153
                _S13 = false;

#line 153
            }

#line 153
            if(_S13)
            {

#line 153
                _S13 = (prevPx_0.y) >= 0.0f;

#line 153
            }
            else
            {

#line 153
                _S13 = false;

#line 153
            }

#line 153
            if(_S13)
            {

#line 153
                _S13 = (prevPx_0.y) < float(lowH_0);

#line 153
            }
            else
            {

#line 153
                _S13 = false;

#line 153
            }

#line 153
            if(_S13)
            {
                uint prevGridW_0 = (&kernelContext_0)->rcParams_0[12U];
                uint prevGridH_0 = (&kernelContext_0)->rcParams_0[13U];
                uint prevAtlasCols_0 = (&kernelContext_0)->rcParams_0[14U];
                uint2 _S44 = uint2(prevPx_0);

#line 158
                uint2 prevSub_0 = _S44 / uint2(max(tileSize_0 / 2U, 1U)) ;

                int3 _S45 = int3(uint3(min(prevSub_0, uint2(prevGridW_0 * 2U - 1U, prevGridH_0 * 2U - 1U)), 0U));

#line 160
                uint _S46 = (((&kernelContext_0)->rcPrevTileAdaptive_0).read(vec<uint,2>(((_S45)).xy), uint(((_S45)).z)).x);
                if(_S46 == 4294967295U)
                {
                    uint2 _S47 = _S44 / _S25;

#line 163
                    uint2 _S48 = min(_S47, uint2(prevGridW_0 - 1U, prevGridH_0 - 1U));

#line 163
                    s_0 = _S48.y * prevGridW_0 + _S48.x;

#line 161
                }
                else
                {

#line 161
                    s_0 = _S46;

#line 161
                }

#line 166
                if(s_0 < maxProbes_0)
                {
                    RcProbeHeader_0 ph_0 = rcLoadProbeHeader_0((&kernelContext_0)->rcPrevProbeHeaders_0, s_0);
                    if(((ph_0.flags_0) & 1U) != 0U)
                    {


                        float nSim_0 = dot(ph_0.normal_0, h_1.normal_0);
                        if((length(ph_0.worldPos_0 - h_1.worldPos_0)) < (max(0.059999998658895493f * h_1.depth_0, 0.059999998658895493f)))
                        {

#line 174
                            _S13 = nSim_0 > 0.85000002384185791f;

#line 174
                        }
                        else
                        {

#line 174
                            _S13 = false;

#line 174
                        }

#line 174
                        if(_S13)
                        {
                            uint2 _S49 = rcProbeAtlasOrigin_0(s_0, prevAtlasCols_0);
                            int3 _S50 = int3(uint3(_S49 + _S15, 0U));

#line 177
                            float4 _S51 = (((&kernelContext_0)->rcPrevProbeFiltered_0).read(vec<uint,2>(((_S50)).xy), uint(((_S50)).z)));

                            float3 _S52 = max(sigma_0 * float3(2.5f) , filteredRad_1 * float3(0.44999998807907104f)  + float3(0.059999998658895493f) );

#line 185
                            float _S53 = mix(_S51.w, filteredHit_1, 0.34999999403953552f);

#line 185
                            filteredRad_0 = mix(clamp(_S51.xyz, max(filteredRad_1 - _S52, _S17), filteredRad_1 + _S52), filteredRad_1, float3(0.34999999403953552f) );

#line 185
                            filteredHit_0 = _S53;

#line 174
                        }
                        else
                        {

#line 174
                            filteredRad_0 = filteredRad_1;

#line 174
                            filteredHit_0 = filteredHit_1;

#line 174
                        }

#line 169
                    }
                    else
                    {

#line 169
                        filteredRad_0 = filteredRad_1;

#line 169
                        filteredHit_0 = filteredHit_1;

#line 169
                    }

#line 166
                }
                else
                {

#line 166
                    filteredRad_0 = filteredRad_1;

#line 166
                    filteredHit_0 = filteredHit_1;

#line 166
                }

#line 153
            }
            else
            {

#line 153
                filteredRad_0 = filteredRad_1;

#line 153
                filteredHit_0 = filteredHit_1;

#line 153
            }

#line 148
        }
        else
        {

#line 148
            filteredRad_0 = filteredRad_1;

#line 148
            filteredHit_0 = filteredHit_1;

#line 148
        }

#line 53
    }
    else
    {

#line 53
        filteredRad_0 = _S17;

#line 53
        filteredHit_0 = 0.0f;

#line 53
    }

#line 195
    float dOmega_0 = rcOctCellSolidAngle_0(octUv_0);
    if(nd_0 > 0.0f)
    {

#line 196
        wUp_0 = nd_0 * dOmega_0;

#line 196
    }
    else
    {

#line 196
        wUp_0 = 0.0f;

#line 196
    }

#line 196
    array<float3, int(64)> threadgroup* _S54 = (&kernelContext_0)->gsRad_0;
    float3 _S55 = max(filteredRad_0, _S17);

#line 197
    (*_S54)[tid_0] = _S55;

#line 197
    array<float, int(64)> threadgroup* _S56 = (&kernelContext_0)->gsHit_0;
    (*_S56)[tid_0] = filteredHit_0;

#line 198
    array<float3, int(64)> threadgroup* _S57 = (&kernelContext_0)->gsSumR_0;
    (*_S57)[tid_0] = _S55 * float3(wUp_0) ;

#line 199
    array<float, int(64)> threadgroup* _S58 = (&kernelContext_0)->gsSumW_0;
    (*_S58)[tid_0] = wUp_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 201
    s_0 = 32U;

    for(;;)
    {

#line 203
        if(s_0 > 0U)
        {
        }
        else
        {

#line 203
            break;
        }
        if(tid_0 < s_0)
        {
            uint _S59 = tid_0 + s_0;

#line 207
            (*_S57)[tid_0] = (*_S57)[tid_0] + (*(&kernelContext_0)->gsSumR_0)[_S59];
            (*_S58)[tid_0] = (*_S58)[tid_0] + (*(&kernelContext_0)->gsSumW_0)[_S59];

#line 205
        }

#line 210
        threadgroup_barrier(mem_flags::mem_threadgroup);

#line 203
        s_0 = s_0 >> 1U;

#line 203
    }

#line 213
    float3 hemiAvg_0 = (*(&kernelContext_0)->gsSumR_0)[int(0)] / float3(max((*(&kernelContext_0)->gsSumW_0)[int(0)], 9.9999997473787516e-06f)) ;
    if(isUpper_0)
    {

#line 214
        outRad_0 = (*_S54)[tid_0];

#line 214
    }
    else
    {

#line 214
        outRad_0 = hemiAvg_0;

#line 214
    }
    if(isUpper_0)
    {

#line 215
        wUp_0 = (*_S56)[tid_0];

#line 215
    }
    else
    {

#line 215
        wUp_0 = 0.0f;

#line 215
    }

#line 215
    (&kernelContext_0)->rcProbeFilteredOut_0.write(float4(outRad_0, wUp_0),dstCoord_0);
    return;
}

