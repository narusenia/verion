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


#line 25 "shaders/aerion/rc_probe_pdf.slang"
float lumPdf_0(float3 c_0)
{

#line 25
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 257 "shaders/include/rc_common.slang"
float rcWrcCellSize_0(float baseSpacing_0, uint cascade_0)
{
    return max(baseSpacing_0, 0.25f) * exp2(float(cascade_0));
}

int3 rcWrcCamCell_0(float3 camPos_0, float cellSize_0)
{
    return int3(floor(camPos_0 / float3(cellSize_0) ));
}


#line 296
uint rcWrcSelectCascade_0(float3 worldPos_1, float3 camPos_1, float baseSpacing_1)
{

#line 296
    uint c_1 = 0U;

    for(;;)
    {

#line 298
        if(c_1 < 4U)
        {
        }
        else
        {

#line 298
            break;
        }
        float cs_0 = rcWrcCellSize_0(baseSpacing_1, c_1);


        int3 rel_0 = int3(floor(worldPos_1 / float3(cs_0)  - float3(0.5f) )) - rcWrcCamCell_0(camPos_1, cs_0);
        int _S7 = rel_0.x;

#line 304
        bool _S8;

#line 304
        if(_S7 >= int(-7))
        {

#line 304
            _S8 = _S7 <= int(6);

#line 304
        }
        else
        {

#line 304
            _S8 = false;

#line 304
        }

#line 304
        bool _S9;

#line 304
        if(_S8)
        {

#line 304
            _S9 = (rel_0.y) >= int(-7);

#line 304
        }
        else
        {

#line 304
            _S9 = false;

#line 304
        }

#line 304
        bool _S10;

#line 304
        if(_S9)
        {

#line 304
            _S10 = (rel_0.y) <= int(6);

#line 304
        }
        else
        {

#line 304
            _S10 = false;

#line 304
        }

#line 304
        bool _S11;

#line 304
        if(_S10)
        {

#line 304
            _S11 = (rel_0.z) >= int(-7);

#line 304
        }
        else
        {

#line 304
            _S11 = false;

#line 304
        }

#line 304
        bool _S12;

#line 304
        if(_S11)
        {

#line 304
            _S12 = (rel_0.z) <= int(6);

#line 304
        }
        else
        {

#line 304
            _S12 = false;

#line 304
        }

#line 304
        if(_S12)
        {

#line 305
            return c_1;
        }

#line 298
        c_1 = c_1 + 1U;

#line 298
    }

#line 307
    return 4U;
}


#line 43
float2 rcOctEncode_0(float3 n_1)
{
    float _S13 = n_1.z;
    float2 p_0 = n_1.xy / float2(max(abs(n_1.x) + abs(n_1.y) + abs(_S13), 1.00000001168609742e-07f)) ;

#line 46
    float2 p_1;
    if(_S13 < 0.0f)
    {
        float2 _S14 = float2(1.0f)  - abs(p_0.yx);

#line 49
        float _S15;

#line 49
        if((p_0.x) >= 0.0f)
        {

#line 49
            _S15 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S15 = -1.0f;

#line 49
        }

#line 49
        float _S16;

#line 49
        if((p_0.y) >= 0.0f)
        {

#line 49
            _S16 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S16 = -1.0f;

#line 49
        }

#line 49
        p_1 = _S14 * float2(_S15, _S16);

#line 47
    }
    else
    {

#line 47
        p_1 = p_0;

#line 47
    }

#line 47
    float2 _S17 = float2(0.5f) ;



    return p_1 * _S17 + _S17;
}


#line 267
uint rcWrcClipIndex_0(uint cascade_1, int3 worldCell_0)
{
    uint3 _S18 = uint3(worldCell_0 & int3(int(15), int(15), int(15)));
    return cascade_1 * 4096U + ((_S18.z * 16U + _S18.y) * 16U + _S18.x);
}


#line 290
uint rcWrcMetaCascade_0(uint packed_1)
{

#line 290
    return packed_1 & 7U;
}


#line 292
uint rcWrcMetaSampleCount_0(uint packed_2)
{

#line 292
    return (packed_2 >> 16U) & 65535U;
}


#line 273
uint2 rcWrcAtlasOrigin_0(uint poolSlot_0)
{


    return uint2(poolSlot_0 % 64U * 8U, poolSlot_0 / 64U * 8U);
}


#line 313
bool rcSampleWorldRadianceCache_0(float3 worldPos_2, float3 dir_0, uint device* wrcParams_0, uint device* wrcClipmap_0, uint device* wrcProbeMeta_0, texture2d<float, access::sample> wrcProbeAtlas_0, float3 thread* outRad_0, float thread* outHitT_0)
{

#line 323
    float3 _S19 = float3(0.0f) ;

#line 323
    *outRad_0 = _S19;
    *outHitT_0 = 1.0e+05f;
    if(wrcParams_0[3U] != 0U)
    {

#line 326
        return false;
    }
    float baseSpacing_2 = (as_type<float>((wrcParams_0[0U])));

    uint startC_0 = rcWrcSelectCascade_0(worldPos_2, float3((as_type<float>((wrcParams_0[4U]))), (as_type<float>((wrcParams_0[5U]))), (as_type<float>((wrcParams_0[6U])))), baseSpacing_2);
    if(startC_0 >= 4U)
    {

#line 332
        return false;
    }

    float2 octPos_0 = saturate(rcOctEncode_0(dir_0)) * float2(8.0f)  - float2(0.5f) ;
    int2 _S20 = int2(int(7), int(7));

#line 336
    int2 o0_0 = clamp(int2(floor(octPos_0)), int2(int(0), int(0)), _S20);
    int2 _S21 = min(o0_0 + int2(int(1), int(1)), _S20);
    float2 _S22 = saturate(octPos_0 - float2(o0_0));

#line 338
    uint c_2 = startC_0;


    for(;;)
    {

#line 341
        if(c_2 < 4U)
        {
        }
        else
        {

#line 341
            break;
        }

        float3 gridF_0 = worldPos_2 / float3(rcWrcCellSize_0(baseSpacing_2, c_2))  - float3(0.5f) ;
        int3 _S23 = int3(floor(gridF_0));
        float3 _S24 = saturate(gridF_0 - float3(_S23));

#line 346
        uint corner_0 = 0U;

#line 346
        float3 radSum_0 = _S19;

#line 346
        float hitSum_0 = 0.0f;

#line 346
        float wSum_0 = 0.0f;

#line 353
        for(;;)
        {

#line 353
            if(corner_0 < 8U)
            {
            }
            else
            {

#line 353
                break;
            }
            int _S25 = int(corner_0 & 1U);

#line 355
            int _S26 = int((corner_0 >> 1U) & 1U);

#line 355
            int _S27 = int((corner_0 >> 2U) & 1U);
            int3 wc_0 = _S23 + int3(_S25, _S26, _S27);

            uint slot_0 = wrcClipmap_0[rcWrcClipIndex_0(c_2, wc_0)];
            if(slot_0 >= 4096U)
            {

#line 360
                corner_0 = corner_0 + 1U;

#line 353
                continue;
            }

#line 362
            uint mo_0 = slot_0 * 4U;

            uint packed_3 = wrcProbeMeta_0[mo_0 + 3U];

#line 364
            bool _S28;
            if(any(int3((as_type<int>((wrcProbeMeta_0[mo_0]))), (as_type<int>((wrcProbeMeta_0[mo_0 + 1U]))), (as_type<int>((wrcProbeMeta_0[mo_0 + 2U])))) != wc_0))
            {

#line 365
                _S28 = true;

#line 365
            }
            else
            {

#line 365
                _S28 = (rcWrcMetaCascade_0(packed_3)) != c_2;

#line 365
            }

#line 365
            bool _S29;

#line 365
            if(_S28)
            {

#line 365
                _S29 = true;

#line 365
            }
            else
            {

#line 365
                _S29 = (rcWrcMetaSampleCount_0(packed_3)) == 0U;

#line 365
            }

#line 365
            if(_S29)
            {

#line 366
                corner_0 = corner_0 + 1U;

#line 353
                continue;
            }

#line 353
            float wx_0;

#line 368
            if(_S25 != int(0))
            {

#line 368
                wx_0 = _S24.x;

#line 368
            }
            else
            {

#line 368
                wx_0 = 1.0f - _S24.x;

#line 368
            }

#line 368
            float wy_0;
            if(_S26 != int(0))
            {

#line 369
                wy_0 = _S24.y;

#line 369
            }
            else
            {

#line 369
                wy_0 = 1.0f - _S24.y;

#line 369
            }

#line 369
            float wz_0;
            if(_S27 != int(0))
            {

#line 370
                wz_0 = _S24.z;

#line 370
            }
            else
            {

#line 370
                wz_0 = 1.0f - _S24.z;

#line 370
            }
            float w_0 = wx_0 * wy_0 * wz_0;
            if(w_0 <= 9.9999997473787516e-06f)
            {

#line 373
                corner_0 = corner_0 + 1U;

#line 353
                continue;
            }

#line 376
            int2 _S30 = int2(rcWrcAtlasOrigin_0(slot_0));

#line 376
            int3 _S31 = int3(_S30 + o0_0, int(0));
            int3 _S32 = int3(_S30 + int2(_S21.x, o0_0.y), int(0));
            int3 _S33 = int3(_S30 + int2(o0_0.x, _S21.y), int(0));
            int3 _S34 = int3(_S30 + _S21, int(0));
            float4 _S35 = float4(_S22.x) ;

#line 380
            float4 s_0 = mix(mix(((wrcProbeAtlas_0).read(vec<uint,2>(((_S31)).xy), uint(((_S31)).z))), ((wrcProbeAtlas_0).read(vec<uint,2>(((_S32)).xy), uint(((_S32)).z))), _S35), mix(((wrcProbeAtlas_0).read(vec<uint,2>(((_S33)).xy), uint(((_S33)).z))), ((wrcProbeAtlas_0).read(vec<uint,2>(((_S34)).xy), uint(((_S34)).z))), _S35), float4(_S22.y) );


            float hitSum_1 = hitSum_0 + s_0.w * w_0;
            float wSum_1 = wSum_0 + w_0;

#line 384
            radSum_0 = radSum_0 + s_0.xyz * float3(w_0) ;

#line 384
            hitSum_0 = hitSum_1;

#line 384
            wSum_0 = wSum_1;

#line 353
            corner_0 = corner_0 + 1U;

#line 353
        }

#line 387
        if(wSum_0 > 0.05000000074505806f)
        {
            *outRad_0 = radSum_0 / float3(wSum_0) ;
            *outHitT_0 = hitSum_0 / wSum_0;
            return true;
        }

#line 341
        c_2 = c_2 + 1U;

#line 341
    }

#line 394
    return false;
}


#line 147 "shaders/aerion/rc_probe_pdf.slang"
struct KernelContext_0
{
    uint device* rcParams_0;
    uint device* rcProbeHeaders_0;
    texture2d<float, access::read_write> rcProbePdfOut_0;
    float device* curMotion_0;
    texture2d<uint, access::sample> rcPrevTileAdaptive_0;
    uint device* rcPrevProbeHeaders_0;
    texture2d<float, access::sample> rcPrevProbeFiltered_0;
    uint device* wrcParams_1;
    uint device* wrcClipmap_1;
    uint device* wrcProbeMeta_1;
    texture2d<float, access::sample> wrcProbeAtlas_1;
    uint threadgroup* gsPrevIdx_0;
    array<float, int(64)> threadgroup* gsImp_0;
};


#line 32
[[kernel]] void rc_probe_pdf(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(0)]], uint device* rcProbeHeaders_1 [[buffer(1)]], texture2d<float, access::read_write> rcProbePdfOut_1 [[texture(3)]], float device* curMotion_1 [[buffer(3)]], texture2d<uint, access::sample> rcPrevTileAdaptive_1 [[texture(0)]], uint device* rcPrevProbeHeaders_1 [[buffer(2)]], texture2d<float, access::sample> rcPrevProbeFiltered_1 [[texture(1)]], uint device* wrcParams_2 [[buffer(4)]], uint device* wrcClipmap_2 [[buffer(5)]], uint device* wrcProbeMeta_2 [[buffer(6)]], texture2d<float, access::sample> wrcProbeAtlas_2 [[texture(2)]])
{

#line 32
    thread KernelContext_0 kernelContext_0;

#line 32
    (&kernelContext_0)->rcParams_0 = rcParams_1;

#line 32
    (&kernelContext_0)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 32
    (&kernelContext_0)->rcProbePdfOut_0 = rcProbePdfOut_1;

#line 32
    (&kernelContext_0)->curMotion_0 = curMotion_1;

#line 32
    (&kernelContext_0)->rcPrevTileAdaptive_0 = rcPrevTileAdaptive_1;

#line 32
    (&kernelContext_0)->rcPrevProbeHeaders_0 = rcPrevProbeHeaders_1;

#line 32
    (&kernelContext_0)->rcPrevProbeFiltered_0 = rcPrevProbeFiltered_1;

#line 32
    (&kernelContext_0)->wrcParams_1 = wrcParams_2;

#line 32
    (&kernelContext_0)->wrcClipmap_1 = wrcClipmap_2;

#line 32
    (&kernelContext_0)->wrcProbeMeta_1 = wrcProbeMeta_2;

#line 32
    (&kernelContext_0)->wrcProbeAtlas_1 = wrcProbeAtlas_2;

#line 32
    threadgroup uint gsPrevIdx_1;

#line 32
    (&kernelContext_0)->gsPrevIdx_0 = &gsPrevIdx_1;

#line 32
    threadgroup array<float, int(64)> gsImp_1;

#line 32
    (&kernelContext_0)->gsImp_0 = &gsImp_1;

    uint probeIdx_1 = gid_0.x;
    uint maxProbes_0 = rcParams_1[6U];
    if(probeIdx_1 >= maxProbes_0)
    {

#line 37
        return;
    }
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;

    uint2 _S36 = rcProbeAtlasOrigin_0(probeIdx_1, (&kernelContext_0)->rcParams_0[5U]);

#line 41
    uint2 _S37 = ltid_0.xy;

#line 41
    uint2 dstCoord_0 = _S36 + _S37;

    RcProbeHeader_0 h_1 = rcLoadProbeHeader_0((&kernelContext_0)->rcProbeHeaders_0, probeIdx_1);
    if(((h_1.flags_0) & 1U) == 0U)
    {
        (&kernelContext_0)->rcProbePdfOut_0.write(float4(1.0f, int(0), int(0), int(0)),dstCoord_0);
        return;
    }

    uint rcFlags_0 = (&kernelContext_0)->rcParams_0[8U];

    if(!((rcFlags_0 & 4U) != 0U))
    {
        (&kernelContext_0)->rcProbePdfOut_0.write(float4(1.0f, int(0), int(0), int(0)),dstCoord_0);
        return;
    }

#line 55
    bool useWrc_0;

#line 55
    uint s_1;



    if(tid_0 == 0U)
    {


        bool clearCache_0 = (rcFlags_0 & 32U) != 0U;
        uint lowW_0 = (&kernelContext_0)->rcParams_0[0U];
        uint lowH_0 = (&kernelContext_0)->rcParams_0[1U];
        uint tileSize_0 = (&kernelContext_0)->rcParams_0[4U];
        if((rcFlags_0 & 16U) != 0U)
        {

#line 67
            useWrc_0 = !clearCache_0;

#line 67
        }
        else
        {

#line 67
            useWrc_0 = false;

#line 67
        }

#line 67
        if(useWrc_0)
        {

#line 67
            useWrc_0 = (h_1.pixel_0.x) < lowW_0;

#line 67
        }
        else
        {

#line 67
            useWrc_0 = false;

#line 67
        }

#line 67
        if(useWrc_0)
        {

#line 67
            useWrc_0 = (h_1.pixel_0.y) < lowH_0;

#line 67
        }
        else
        {

#line 67
            useWrc_0 = false;

#line 67
        }

#line 67
        uint found_0;

#line 67
        if(useWrc_0)
        {

            uint _S38 = 2U * (h_1.pixel_0.y * lowW_0 + h_1.pixel_0.x);
            float2 prevPx_0 = float2(h_1.pixel_0) + float2(0.5f)  + float2((&kernelContext_0)->curMotion_0[_S38], (&kernelContext_0)->curMotion_0[_S38 + 1U]);
            float _S39 = prevPx_0.x;

#line 72
            if(_S39 >= 0.0f)
            {

#line 72
                useWrc_0 = _S39 < float(lowW_0);

#line 72
            }
            else
            {

#line 72
                useWrc_0 = false;

#line 72
            }

#line 72
            if(useWrc_0)
            {

#line 72
                useWrc_0 = (prevPx_0.y) >= 0.0f;

#line 72
            }
            else
            {

#line 72
                useWrc_0 = false;

#line 72
            }

#line 72
            if(useWrc_0)
            {

#line 72
                useWrc_0 = (prevPx_0.y) < float(lowH_0);

#line 72
            }
            else
            {

#line 72
                useWrc_0 = false;

#line 72
            }

#line 72
            if(useWrc_0)
            {
                uint prevGridW_0 = (&kernelContext_0)->rcParams_0[12U];
                uint prevGridH_0 = (&kernelContext_0)->rcParams_0[13U];
                uint2 _S40 = uint2(prevPx_0);

#line 76
                uint2 _S41 = _S40 / uint2(max(tileSize_0 / 2U, 1U)) ;
                int3 _S42 = int3(uint3(min(_S41, uint2(prevGridW_0 * 2U - 1U, prevGridH_0 * 2U - 1U)), 0U));

#line 77
                uint _S43 = (((&kernelContext_0)->rcPrevTileAdaptive_0).read(vec<uint,2>(((_S42)).xy), uint(((_S42)).z)).x);
                if(_S43 == 4294967295U)
                {
                    uint2 _S44 = _S40 / uint2(tileSize_0) ;

#line 80
                    uint2 _S45 = min(_S44, uint2(prevGridW_0 - 1U, prevGridH_0 - 1U));

#line 80
                    s_1 = _S45.y * prevGridW_0 + _S45.x;

#line 78
                }
                else
                {

#line 78
                    s_1 = _S43;

#line 78
                }

#line 83
                if(s_1 < maxProbes_0)
                {
                    RcProbeHeader_0 ph_0 = rcLoadProbeHeader_0((&kernelContext_0)->rcPrevProbeHeaders_0, s_1);
                    if(((ph_0.flags_0) & 1U) != 0U)
                    {

                        if((length(ph_0.worldPos_0 - h_1.worldPos_0)) < (max(0.079999998211860657f * h_1.depth_0, 0.079999998211860657f)))
                        {

#line 89
                            useWrc_0 = (dot(ph_0.normal_0, h_1.normal_0)) > 0.80000001192092896f;

#line 89
                        }
                        else
                        {

#line 89
                            useWrc_0 = false;

#line 89
                        }

#line 89
                        if(useWrc_0)
                        {

#line 89
                            found_0 = s_1;

#line 89
                        }
                        else
                        {

#line 89
                            found_0 = 4294967295U;

#line 89
                        }

#line 86
                    }
                    else
                    {

#line 86
                        found_0 = 4294967295U;

#line 86
                    }

#line 83
                }
                else
                {

#line 83
                    found_0 = 4294967295U;

#line 83
                }

#line 72
            }
            else
            {

#line 72
                found_0 = 4294967295U;

#line 72
            }

#line 67
        }
        else
        {

#line 67
            found_0 = 4294967295U;

#line 67
        }

#line 95
        *(&kernelContext_0)->gsPrevIdx_0 = found_0;

#line 59
    }

#line 97
    threadgroup_barrier(mem_flags::mem_threadgroup);


    float3 dir_1 = rcOctDecode_0((float2(_S37) + float2(0.5f) ) * float2(0.125f) );
    float nd_0 = dot(dir_1, h_1.normal_0);


    bool _S46 = nd_0 > -0.05000000074505806f;

#line 104
    float rawPdf_0;

#line 104
    float normImp_0;

#line 104
    if(_S46)
    {

#line 110
        if((*(&kernelContext_0)->gsPrevIdx_0) != 4294967295U)
        {

            uint2 _S47 = rcProbeAtlasOrigin_0(*(&kernelContext_0)->gsPrevIdx_0, (&kernelContext_0)->rcParams_0[14U]);
            int3 _S48 = int3(uint3(_S47 + _S37, 0U));

#line 114
            rawPdf_0 = lumPdf_0((((&kernelContext_0)->rcPrevProbeFiltered_0).read(vec<uint,2>(((_S48)).xy), uint(((_S48)).z))).xyz) * 0.69999998807907104f;

#line 114
            normImp_0 = 0.69999998807907104f;

#line 110
        }
        else
        {

#line 110
            rawPdf_0 = 0.0f;

#line 110
            normImp_0 = 0.0f;

#line 110
        }

#line 120
        if((rcFlags_0 & 2U) != 0U)
        {

#line 120
            useWrc_0 = (&kernelContext_0)->wrcParams_1[3U] == 0U;

#line 120
        }
        else
        {

#line 120
            useWrc_0 = false;

#line 120
        }
        if(useWrc_0)
        {

            thread float3 wrcRad_0;
            thread float wrcHit_0;
            bool _S49 = rcSampleWorldRadianceCache_0(h_1.worldPos_0 + h_1.normal_0 * float3(((as_type<float>(((&kernelContext_0)->wrcParams_1[0U]))) * 0.25f)) , dir_1, (&kernelContext_0)->wrcParams_1, (&kernelContext_0)->wrcClipmap_1, (&kernelContext_0)->wrcProbeMeta_1, (&kernelContext_0)->wrcProbeAtlas_1, &wrcRad_0, &wrcHit_0);

#line 126
            if(_S49)
            {

#line 136
                float radPrior_0 = rawPdf_0 + lumPdf_0(wrcRad_0) * 0.30000001192092896f;

#line 136
                normImp_0 = normImp_0 + 0.30000001192092896f;

#line 136
                rawPdf_0 = radPrior_0;

#line 126
            }

#line 121
        }

#line 121
        float estLum_0;

#line 143
        if(normImp_0 > 9.9999997473787516e-05f)
        {

#line 143
            estLum_0 = rawPdf_0 / normImp_0;

#line 143
        }
        else
        {

#line 143
            estLum_0 = 0.0f;

#line 143
        }

#line 143
        rawPdf_0 = (estLum_0 + 0.019999999552965164f) * saturate(nd_0 * 2.5f + 0.15000000596046448f);

#line 104
    }
    else
    {

#line 104
        rawPdf_0 = 0.0f;

#line 104
    }

#line 104
    array<float, int(64)> threadgroup* _S50 = (&kernelContext_0)->gsImp_0;

#line 147
    (*_S50)[tid_0] = rawPdf_0;
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 148
    s_1 = 32U;


    for(;;)
    {

#line 151
        if(s_1 > 0U)
        {
        }
        else
        {

#line 151
            break;
        }
        if(tid_0 < s_1)
        {

#line 154
            (*_S50)[tid_0] = (*_S50)[tid_0] + (*(&kernelContext_0)->gsImp_0)[tid_0 + s_1];

#line 153
        }

        threadgroup_barrier(mem_flags::mem_threadgroup);

#line 151
        s_1 = s_1 >> 1U;

#line 151
    }

#line 157
    float sumPdf_0 = (*(&kernelContext_0)->gsImp_0)[int(0)];



    if(_S46)
    {

#line 161
        useWrc_0 = sumPdf_0 > 9.9999997473787516e-06f;

#line 161
    }
    else
    {

#line 161
        useWrc_0 = false;

#line 161
    }

#line 161
    if(useWrc_0)
    {

#line 161
        normImp_0 = mix(1.0f, clamp(rawPdf_0 / max(sumPdf_0 * 0.03125f, 9.9999997473787516e-06f), 0.15000000596046448f, 8.0f), 0.85000002384185791f);

#line 161
    }
    else
    {

#line 161
        normImp_0 = 1.0f;

#line 161
    }

#line 167
    (&kernelContext_0)->rcProbePdfOut_0.write(float4(normImp_0, int(0), int(0), int(0)),dstCoord_0);
    return;
}

