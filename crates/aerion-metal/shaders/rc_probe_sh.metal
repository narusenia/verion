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


#line 90
uint2 rcProbeAtlasOrigin_0(uint probeIdx_0, uint atlasCols_0)
{
    uint col_0 = probeIdx_0 % atlasCols_0;
    uint row_0 = probeIdx_0 / atlasCols_0;
    return uint2(col_0 * 8U, row_0 * 8U);
}


#line 143
void rcSh9Basis_0(float3 d_0, array<float, int(9)> thread* y_0)
{
    (*y_0)[int(0)] = 0.28209477663040161f;
    float _S13 = d_0.y;

#line 146
    (*y_0)[int(1)] = 0.48860251903533936f * _S13;
    float _S14 = d_0.z;

#line 147
    (*y_0)[int(2)] = 0.48860251903533936f * _S14;
    float _S15 = d_0.x;

#line 148
    (*y_0)[int(3)] = 0.48860251903533936f * _S15;
    float _S16 = 1.0925484895706177f * _S15;

#line 149
    (*y_0)[int(4)] = _S16 * _S13;
    (*y_0)[int(5)] = 1.0925484895706177f * _S13 * _S14;
    (*y_0)[int(6)] = 0.31539157032966614f * (3.0f * _S14 * _S14 - 1.0f);
    (*y_0)[int(7)] = _S16 * _S14;
    (*y_0)[int(8)] = 0.54627424478530884f * (_S15 * _S15 - _S13 * _S13);
    return;
}


#line 24 "shaders/aerion/rc_probe_sh.slang"
struct KernelContext_0
{
    uint device* rcParams_0;
    uint device* rcProbeHeaders_0;
    float device* rcProbeShOut_0;
    texture2d<float, access::sample> rcProbeFiltered_0;
    uint device* giParams_0;
    array<float3, int(64)> threadgroup* gsRad_0;
    array<float, int(64)> threadgroup* gsHit_0;
    array<float, int(64)> threadgroup* gsNd_0;
    array<float3, int(64)> threadgroup* gsSumR_0;
    array<float, int(64)> threadgroup* gsSumW_0;
    array<float3, int(9)> threadgroup* gsSh_0;
    float3 threadgroup* gsBent_0;
    float threadgroup* gsSky_0;
    float threadgroup* gsAvgHit_0;
};


#line 26
float gpf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 26
    return (as_type<float>((kernelContext_0->giParams_0[i_0])));
}


[[kernel]] void rc_probe_sh(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(0)]], uint device* rcProbeHeaders_1 [[buffer(1)]], float device* rcProbeShOut_1 [[buffer(3)]], texture2d<float, access::sample> rcProbeFiltered_1 [[texture(0)]], uint device* giParams_1 [[buffer(2)]])
{

#line 30
    thread KernelContext_0 kernelContext_1;

#line 30
    (&kernelContext_1)->rcParams_0 = rcParams_1;

#line 30
    (&kernelContext_1)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 30
    (&kernelContext_1)->rcProbeShOut_0 = rcProbeShOut_1;

#line 30
    (&kernelContext_1)->rcProbeFiltered_0 = rcProbeFiltered_1;

#line 30
    (&kernelContext_1)->giParams_0 = giParams_1;

#line 30
    threadgroup array<float3, int(64)> gsRad_1;

#line 30
    (&kernelContext_1)->gsRad_0 = &gsRad_1;

#line 30
    threadgroup array<float, int(64)> gsHit_1;

#line 30
    (&kernelContext_1)->gsHit_0 = &gsHit_1;

#line 30
    threadgroup array<float, int(64)> gsNd_1;

#line 30
    (&kernelContext_1)->gsNd_0 = &gsNd_1;

#line 30
    threadgroup array<float3, int(64)> gsSumR_1;

#line 30
    (&kernelContext_1)->gsSumR_0 = &gsSumR_1;

#line 30
    threadgroup array<float, int(64)> gsSumW_1;

#line 30
    (&kernelContext_1)->gsSumW_0 = &gsSumW_1;

#line 30
    threadgroup array<float3, int(9)> gsSh_1;

#line 30
    (&kernelContext_1)->gsSh_0 = &gsSh_1;

#line 30
    threadgroup float3 gsBent_1;

#line 30
    (&kernelContext_1)->gsBent_0 = &gsBent_1;

#line 30
    threadgroup float gsSky_1;

#line 30
    (&kernelContext_1)->gsSky_0 = &gsSky_1;

#line 30
    threadgroup float gsAvgHit_1;

#line 30
    (&kernelContext_1)->gsAvgHit_0 = &gsAvgHit_1;

    uint probeIdx_1 = gid_0.x;

    if(probeIdx_1 >= rcParams_1[6U])
    {

#line 35
        return;
    }
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;
    uint atlasCols_1 = (&kernelContext_1)->rcParams_0[5U];

    RcProbeHeader_0 h_1 = rcLoadProbeHeader_0((&kernelContext_1)->rcProbeHeaders_0, probeIdx_1);
    if(((h_1.flags_0) & 1U) == 0U)
    {
        if(tid_0 < 32U)
        {

#line 44
            *((&kernelContext_1)->rcProbeShOut_0+(probeIdx_1 * 32U + tid_0)) = 0.0f;

#line 43
        }

        return;
    }

    uint2 _S17 = ltid_0.xy;

#line 48
    float2 _S18 = float2(0.5f) ;

#line 48
    float2 _S19 = float2(0.125f) ;

#line 48
    float2 octUv_0 = (float2(_S17) + _S18) * _S19;
    float3 dir_0 = rcOctDecode_0(octUv_0);
    float dOmega_0 = rcOctCellSolidAngle_0(octUv_0);
    uint2 _S20 = rcProbeAtlasOrigin_0(probeIdx_1, atlasCols_1);
    int3 _S21 = int3(uint3(_S20 + _S17, 0U));

#line 52
    float4 _S22 = (((&kernelContext_1)->rcProbeFiltered_0).read(vec<uint,2>(((_S21)).xy), uint(((_S21)).z)));

    float nd_0 = dot(dir_0, h_1.normal_0);

#line 54
    array<float3, int(64)> threadgroup* _S23 = (&kernelContext_1)->gsRad_0;
    float3 _S24 = _S22.xyz;

#line 55
    (*_S23)[tid_0] = _S24;
    (*(&kernelContext_1)->gsHit_0)[tid_0] = _S22.w;
    (*(&kernelContext_1)->gsNd_0)[tid_0] = nd_0;


    float wUp_0 = max(nd_0, 0.0f) * dOmega_0;

#line 60
    array<float3, int(64)> threadgroup* _S25 = (&kernelContext_1)->gsSumR_0;
    (*_S25)[tid_0] = _S24 * float3(wUp_0) ;

#line 61
    array<float, int(64)> threadgroup* _S26 = (&kernelContext_1)->gsSumW_0;
    (*_S26)[tid_0] = wUp_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 63
    uint s_0 = 32U;

    for(;;)
    {

#line 65
        if(s_0 > 0U)
        {
        }
        else
        {

#line 65
            break;
        }
        if(tid_0 < s_0)
        {
            uint _S27 = tid_0 + s_0;

#line 69
            (*_S25)[tid_0] = (*_S25)[tid_0] + (*(&kernelContext_1)->gsSumR_0)[_S27];
            (*_S26)[tid_0] = (*_S26)[tid_0] + (*(&kernelContext_1)->gsSumW_0)[_S27];

#line 67
        }

#line 72
        threadgroup_barrier(mem_flags::mem_threadgroup);

#line 65
        s_0 = s_0 >> 1U;

#line 65
    }

#line 75
    float3 hemiAvg_0 = (*(&kernelContext_1)->gsSumR_0)[int(0)] / float3(max((*(&kernelContext_1)->gsSumW_0)[int(0)], 9.9999997473787516e-06f)) ;

#line 75
    float3 rad_0;
    if(nd_0 > 0.0f)
    {

#line 76
        rad_0 = (*_S23)[tid_0];

#line 76
    }
    else
    {

#line 76
        rad_0 = hemiAvg_0;

#line 76
    }


    (*_S23)[tid_0] = rad_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 80
    uint i_1;

#line 80
    float3 acc_0;

    if(tid_0 < 9U)
    {
        float3 _S28 = float3(0.0f) ;

#line 84
        i_1 = 0U;

#line 84
        acc_0 = _S28;
        for(;;)
        {

#line 85
            if(i_1 < 64U)
            {
            }
            else
            {

#line 85
                break;
            }


            float2 cuv_0 = (float2(float(i_1 & 7U), float(i_1 >> 3U)) + _S18) * _S19;

            float cw_0 = rcOctCellSolidAngle_0(cuv_0);
            thread array<float, int(9)> by_0;
            rcSh9Basis_0(rcOctDecode_0(cuv_0), &by_0);
            float3 acc_1 = acc_0 + (*(&kernelContext_1)->gsRad_0)[i_1] * float3((by_0[tid_0] * cw_0)) ;

#line 85
            i_1 = i_1 + 1U;

#line 85
            acc_0 = acc_1;

#line 85
        }

#line 96
        (*(&kernelContext_1)->gsSh_0)[tid_0] = acc_0;

#line 82
    }
    else
    {

#line 98
        if(tid_0 == 9U)
        {

#line 98
            float _S29 = gpf_0(56U, &kernelContext_1);


            float _S30 = max(_S29, 0.25f);
            float3 _S31 = float3(0.0f) ;

#line 102
            i_1 = 0U;

#line 102
            acc_0 = _S31;

#line 102
            float bentW_0 = 0.0f;

#line 102
            float skySum_0 = 0.0f;

#line 102
            float hitSum_0 = 0.0f;

#line 102
            float upCnt_0 = 0.0f;

#line 107
            for(;;)
            {

#line 107
                if(i_1 < 64U)
                {
                }
                else
                {

#line 107
                    break;
                }
                float cnd_0 = (*(&kernelContext_1)->gsNd_0)[i_1];
                if(((*(&kernelContext_1)->gsNd_0)[i_1]) > 0.0f)
                {


                    float3 d_1 = rcOctDecode_0((float2(float(i_1 & 7U), float(i_1 >> 3U)) + _S18) * _S19);
                    float ht_0 = (*(&kernelContext_1)->gsHit_0)[i_1];

#line 115
                    bool _S32;
                    if(((*(&kernelContext_1)->gsHit_0)[i_1]) <= 0.0f)
                    {

#line 116
                        _S32 = true;

#line 116
                    }
                    else
                    {

#line 116
                        _S32 = ht_0 >= 10000.0f;

#line 116
                    }

#line 116
                    float vis_0;

#line 116
                    if(_S32)
                    {

#line 116
                        vis_0 = 1.0f;

#line 116
                    }
                    else
                    {

#line 116
                        vis_0 = smoothstep(0.0f, _S30, ht_0);

#line 116
                    }
                    float3 bent_0 = acc_0 + d_1 * float3((cnd_0 * vis_0)) ;
                    float bentW_1 = bentW_0 + cnd_0;

#line 118
                    float skySum_1;
                    if(ht_0 >= 10000.0f)
                    {

#line 119
                        skySum_1 = skySum_0 + cnd_0;

#line 119
                    }
                    else
                    {

#line 119
                        skySum_1 = skySum_0;

#line 119
                    }

                    float hitSum_1 = hitSum_0 + min(ht_0, 100.0f);
                    float upCnt_1 = upCnt_0 + 1.0f;

#line 122
                    acc_0 = bent_0;

#line 122
                    bentW_0 = bentW_1;

#line 122
                    skySum_0 = skySum_1;

#line 122
                    hitSum_0 = hitSum_1;

#line 122
                    upCnt_0 = upCnt_1;

#line 110
                }

#line 107
                i_1 = i_1 + 1U;

#line 107
            }

#line 126
            bool _S33 = bentW_0 > 9.9999997473787516e-06f;

#line 126
            if(_S33)
            {

#line 126
                rad_0 = acc_0 / float3(bentW_0) ;

#line 126
            }
            else
            {

#line 126
                rad_0 = h_1.normal_0;

#line 126
            }

#line 126
            *(&kernelContext_1)->gsBent_0 = rad_0;
            if(_S33)
            {

#line 127
                bentW_0 = skySum_0 / bentW_0;

#line 127
            }
            else
            {

#line 127
                bentW_0 = 0.0f;

#line 127
            }

#line 127
            *(&kernelContext_1)->gsSky_0 = bentW_0;
            if(upCnt_0 > 0.0f)
            {

#line 128
                bentW_0 = hitSum_0 / upCnt_0;

#line 128
            }
            else
            {

#line 128
                bentW_0 = 100.0f;

#line 128
            }

#line 128
            *(&kernelContext_1)->gsAvgHit_0 = bentW_0;

#line 98
        }

#line 82
    }

#line 130
    threadgroup_barrier(mem_flags::mem_threadgroup);


    if(tid_0 < 27U)
    {
        uint k_0 = tid_0 / 3U;

        *((&kernelContext_1)->rcProbeShOut_0+(probeIdx_1 * 32U + tid_0)) = (*(&kernelContext_1)->gsSh_0)[k_0][tid_0 - k_0 * 3U];

#line 133
    }
    else
    {



        if(tid_0 < 30U)
        {
            *((&kernelContext_1)->rcProbeShOut_0+(probeIdx_1 * 32U + tid_0)) = (*(&kernelContext_1)->gsBent_0)[tid_0 - 27U];

#line 139
        }
        else
        {

            if(tid_0 == 30U)
            {
                *((&kernelContext_1)->rcProbeShOut_0+(probeIdx_1 * 32U + 30U)) = *(&kernelContext_1)->gsSky_0;

#line 143
            }
            else
            {

                if(tid_0 == 31U)
                {
                    *((&kernelContext_1)->rcProbeShOut_0+(probeIdx_1 * 32U + 31U)) = *(&kernelContext_1)->gsAvgHit_0;

#line 147
                }

#line 143
            }

#line 139
        }

#line 133
    }

#line 151
    return;
}

