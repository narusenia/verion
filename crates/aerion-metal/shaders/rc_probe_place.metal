#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 50 "shaders/aerion/rc_probe_place.slang"
struct KernelContext_0
{
    uint device* rcParams_0;
    texture2d<float, access::sample> curGuide_0;
    float device* albedoDepth_0;
    texture2d<uint, access::sample> curIds_0;
    uint device* giParams_0;
    uint device* rcProbeHeaders_0;
    texture2d<uint, access::read_write> rcTileAdaptive_0;
    uint device* rcIndirectArgs_0;
    uint threadgroup* gsBestDist_0;
    uint threadgroup* gsBestPacked_0;
    uint threadgroup* gsBaseValid_0;
    float3 threadgroup* gsBasePos_0;
    float3 threadgroup* gsBaseNormal_0;
    float threadgroup* gsBaseDepth_0;
    uint threadgroup* gsBaseInst_0;
};


#line 18
float gpf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 18
    return (as_type<float>((kernelContext_0->giParams_0[i_0])));
}


#line 20
float3 reconstructWorldPos_0(uint2 px_0, uint w_0, uint h_0, float linZ_0, KernelContext_0 thread* kernelContext_1)
{

#line 20
    float _S1 = gpf_0(2U, kernelContext_1);

#line 20
    float _S2 = gpf_0(59U, kernelContext_1);



    float _S3 = float(w_0);

#line 24
    float _S4 = float(h_0);

#line 24
    float aspect_0 = _S3 / _S4 * max(_S2, 9.9999997473787516e-05f);
    bool isOrtho_0 = (kernelContext_1->giParams_0[58U] & 1U) != 0U;
    float2 pxc_0 = float2(px_0) + float2(0.5f) ;
    float _S5 = 2.0f * pxc_0.x / _S3 - 1.0f;

#line 27
    float _S6 = gpf_0(17U, kernelContext_1);

#line 27
    float u_0 = (_S5 + _S6) * aspect_0 * _S1;
    float _S7 = 1.0f - 2.0f * pxc_0.y / _S4;

#line 28
    float _S8 = gpf_0(18U, kernelContext_1);

#line 28
    float v_0 = (_S7 + _S8) * _S1;

#line 28
    float3 camDir_0;
    if(isOrtho_0)
    {

#line 29
        camDir_0 = float3(0.0f, 0.0f, -1.0f);

#line 29
    }
    else
    {

#line 29
        camDir_0 = normalize(float3(u_0, v_0, -1.0f));

#line 29
    }

#line 29
    float3 _S9;
    if(isOrtho_0)
    {

#line 30
        _S9 = float3(u_0, v_0, 0.0f);

#line 30
    }
    else
    {

#line 30
        _S9 = float3(0.0f) ;

#line 30
    }
    thread float3 camOrg_0;
    thread float3 worldDir_0;

#line 32
    uint r_0 = 0U;
    for(;;)
    {

#line 33
        if(r_0 < 3U)
        {
        }
        else
        {

#line 33
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 35
        uint _S10 = r_0;

#line 35
        float _S11 = gpf_0(o_0, kernelContext_1);
        float _S12 = _S11 * camDir_0.x;

#line 36
        uint _S13 = o_0 + 1U;

#line 36
        float _S14 = gpf_0(_S13, kernelContext_1);

#line 36
        float _S15 = _S12 + _S14 * camDir_0.y;

#line 36
        uint _S16 = o_0 + 2U;

#line 36
        float _S17 = gpf_0(_S16, kernelContext_1);

#line 36
        worldDir_0[_S10] = _S15 + _S17 * camDir_0.z;

#line 36
        uint _S18 = r_0;

#line 36
        float _S19 = gpf_0(o_0, kernelContext_1);
        float _S20 = _S19 * _S9.x;

#line 37
        float _S21 = gpf_0(_S13, kernelContext_1);

#line 37
        float _S22 = _S20 + _S21 * _S9.y;

#line 37
        float _S23 = gpf_0(_S16, kernelContext_1);

#line 37
        float _S24 = _S22 + _S23 * _S9.z;

#line 37
        float _S25 = gpf_0(o_0 + 3U, kernelContext_1);

#line 37
        camOrg_0[_S18] = _S24 + _S25;

#line 33
        r_0 = r_0 + 1U;

#line 33
    }

#line 39
    float3 _S26 = normalize(worldDir_0);

#line 39
    worldDir_0 = _S26;

    return camOrg_0 + _S26 * float3((linZ_0 / max(- camDir_0.z, 9.9999997473787516e-05f))) ;
}


#line 43 "shaders/include/rc_common.slang"
float2 rcOctEncode_0(float3 n_0)
{
    float _S27 = n_0.z;
    float2 p_0 = n_0.xy / float2(max(abs(n_0.x) + abs(n_0.y) + abs(_S27), 1.00000001168609742e-07f)) ;

#line 46
    float2 p_1;
    if(_S27 < 0.0f)
    {
        float2 _S28 = float2(1.0f)  - abs(p_0.yx);

#line 49
        float _S29;

#line 49
        if((p_0.x) >= 0.0f)
        {

#line 49
            _S29 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S29 = -1.0f;

#line 49
        }

#line 49
        float _S30;

#line 49
        if((p_0.y) >= 0.0f)
        {

#line 49
            _S30 = 1.0f;

#line 49
        }
        else
        {

#line 49
            _S30 = -1.0f;

#line 49
        }

#line 49
        p_1 = _S28 * float2(_S29, _S30);

#line 47
    }
    else
    {

#line 47
        p_1 = p_0;

#line 47
    }

#line 47
    float2 _S31 = float2(0.5f) ;



    return p_1 * _S31 + _S31;
}


#line 76
uint rcPackOct16x2_0(float3 n_1)
{
    float2 uv_0 = saturate(rcOctEncode_0(n_1));


    return (uint(round(uv_0.x * 65535.0f)) & 65535U) | ((uint(round(uv_0.y * 65535.0f)) & 65535U) << 16U);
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


#line 97
void rcStoreProbeHeader_0(uint device* buf_0, uint idx_0, const RcProbeHeader_0 thread* h_1)
{
    uint o_1 = idx_0 * 8U;

#line 99
    float3 _S32 = h_1->worldPos_0;
    *(buf_0+o_1) = (as_type<uint>((h_1->worldPos_0.x)));
    *(buf_0+(o_1 + 1U)) = (as_type<uint>((_S32.y)));
    *(buf_0+(o_1 + 2U)) = (as_type<uint>((_S32.z)));
    *(buf_0+(o_1 + 3U)) = (as_type<uint>((h_1->depth_0)));
    *(buf_0+(o_1 + 4U)) = rcPackOct16x2_0(h_1->normal_0);
    *(buf_0+(o_1 + 5U)) = ((h_1->pixel_0.x) & 65535U) | (((h_1->pixel_0.y) & 65535U) << 16U);
    *(buf_0+(o_1 + 6U)) = ((h_1->instId_0) & 65535U) | (((h_1->matId_0) & 65535U) << 16U);
    *(buf_0+(o_1 + 7U)) = h_1->flags_0;
    return;
}


#line 54 "shaders/aerion/rc_probe_place.slang"
[[kernel]] void rc_probe_place(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcParams_1 [[buffer(2)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], float device* albedoDepth_1 [[buffer(0)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], uint device* giParams_1 [[buffer(1)]], uint device* rcProbeHeaders_1 [[buffer(3)]], texture2d<uint, access::read_write> rcTileAdaptive_1 [[texture(2)]], uint device* rcIndirectArgs_1 [[buffer(4)]])
{

#line 54
    thread KernelContext_0 kernelContext_2;

#line 54
    (&kernelContext_2)->rcParams_0 = rcParams_1;

#line 54
    (&kernelContext_2)->curGuide_0 = curGuide_1;

#line 54
    (&kernelContext_2)->albedoDepth_0 = albedoDepth_1;

#line 54
    (&kernelContext_2)->curIds_0 = curIds_1;

#line 54
    (&kernelContext_2)->giParams_0 = giParams_1;

#line 54
    (&kernelContext_2)->rcProbeHeaders_0 = rcProbeHeaders_1;

#line 54
    (&kernelContext_2)->rcTileAdaptive_0 = rcTileAdaptive_1;

#line 54
    (&kernelContext_2)->rcIndirectArgs_0 = rcIndirectArgs_1;

#line 54
    threadgroup uint gsBestDist_1;

#line 54
    (&kernelContext_2)->gsBestDist_0 = &gsBestDist_1;

#line 54
    threadgroup uint gsBestPacked_1;

#line 54
    (&kernelContext_2)->gsBestPacked_0 = &gsBestPacked_1;

#line 54
    threadgroup uint gsBaseValid_1;

#line 54
    (&kernelContext_2)->gsBaseValid_0 = &gsBaseValid_1;

#line 54
    threadgroup float3 gsBasePos_1;

#line 54
    (&kernelContext_2)->gsBasePos_0 = &gsBasePos_1;

#line 54
    threadgroup float3 gsBaseNormal_1;

#line 54
    (&kernelContext_2)->gsBaseNormal_0 = &gsBaseNormal_1;

#line 54
    threadgroup float gsBaseDepth_1;

#line 54
    (&kernelContext_2)->gsBaseDepth_0 = &gsBaseDepth_1;

#line 54
    threadgroup uint gsBaseInst_1;

#line 54
    (&kernelContext_2)->gsBaseInst_0 = &gsBaseInst_1;

    uint w_1 = rcParams_1[0U];
    uint h_2 = rcParams_1[1U];
    uint gridW_0 = rcParams_1[2U];
    uint gridH_0 = rcParams_1[3U];
    uint tileSize_0 = rcParams_1[4U];
    uint maxProbes_0 = rcParams_1[6U];
    uint frameIdx_0 = rcParams_1[7U];
    uint rcFlags_0 = rcParams_1[8U];
    bool adaptiveOn_0 = (rcFlags_0 & 1U) != 0U;
    bool staticFrame_0 = (rcFlags_0 & 64U) != 0U;

    uint tx_0 = gid_0.x;
    uint ty_0 = gid_0.y;

#line 68
    bool inTile_0;
    if(tx_0 >= gridW_0)
    {

#line 69
        inTile_0 = true;

#line 69
    }
    else
    {

#line 69
        inTile_0 = ty_0 >= gridH_0;

#line 69
    }

#line 69
    if(inTile_0)
    {

#line 70
        return;
    }
    uint baseIdx_0 = ty_0 * gridW_0 + tx_0;

    uint _S33 = ltid_0.x;

#line 74
    bool _S34 = _S33 == 0U;

#line 74
    if(_S34)
    {

#line 74
        inTile_0 = (ltid_0.y) == 0U;

#line 74
    }
    else
    {

#line 74
        inTile_0 = false;

#line 74
    }

#line 74
    if(inTile_0)
    {
        *(&kernelContext_2)->gsBestDist_0 = 4294967295U;
        *(&kernelContext_2)->gsBestPacked_0 = 0U;
        *(&kernelContext_2)->gsBaseValid_0 = 0U;

#line 74
    }

#line 80
    threadgroup_barrier(mem_flags::mem_threadgroup);

#line 80
    uint jPhase_0;


    if(staticFrame_0)
    {

#line 83
        jPhase_0 = 4U;

#line 83
    }
    else
    {

#line 83
        jPhase_0 = frameIdx_0 & 3U;

#line 83
    }

#line 83
    uint assigned_0;

#line 83
    uint2 jOff_0;

    if(jPhase_0 == 4U)
    {

#line 85
        jOff_0 = uint2(tileSize_0 / 2U, tileSize_0 / 2U);

#line 85
    }
    else
    {

#line 87
        bool _S35 = jPhase_0 == 0U;

#line 87
        if(_S35)
        {

#line 87
            inTile_0 = true;

#line 87
        }
        else
        {

#line 87
            inTile_0 = jPhase_0 == 3U;

#line 87
        }

#line 87
        if(inTile_0)
        {

#line 87
            assigned_0 = 6U;

#line 87
        }
        else
        {

#line 87
            assigned_0 = 10U;

#line 87
        }
        if(_S35)
        {

#line 88
            inTile_0 = true;

#line 88
        }
        else
        {

#line 88
            inTile_0 = jPhase_0 == 2U;

#line 88
        }

#line 88
        if(inTile_0)
        {

#line 88
            jPhase_0 = 6U;

#line 88
        }
        else
        {

#line 88
            jPhase_0 = 10U;

#line 88
        }

#line 88
        jOff_0 = uint2(assigned_0, jPhase_0);

#line 85
    }



    if(tileSize_0 == 8U)
    {

#line 89
        jOff_0 = uint2(4U, 4U);

#line 89
    }


    if(_S33 < tileSize_0)
    {

#line 92
        inTile_0 = (ltid_0.y) < tileSize_0;

#line 92
    }
    else
    {

#line 92
        inTile_0 = false;

#line 92
    }
    uint _S36 = tx_0 * tileSize_0;

#line 93
    uint _S37 = _S36 + _S33;

#line 93
    uint _S38 = ty_0 * tileSize_0;

#line 93
    uint _S39 = ltid_0.y;

#line 93
    uint _S40 = _S38 + _S39;

#line 93
    uint2 px_1 = uint2(_S37, _S40);

#line 93
    bool inBounds_0;
    if(inTile_0)
    {

#line 94
        if(_S37 < w_1)
        {

#line 94
            inTile_0 = _S40 < h_2;

#line 94
        }
        else
        {

#line 94
            inTile_0 = false;

#line 94
        }

#line 94
        inBounds_0 = inTile_0;

#line 94
    }
    else
    {

#line 94
        inBounds_0 = false;

#line 94
    }

#line 101
    if(inBounds_0)
    {
        int3 _S41 = int3(uint3(px_1, 0U));


        uint2 _S42 = (((&kernelContext_2)->curIds_0).read(vec<uint,2>(((_S41)).xy), uint(((_S41)).z)).xy);
        float3 _S43 = (((&kernelContext_2)->curGuide_0).read(vec<uint,2>(((_S41)).xy), uint(((_S41)).z))).xyz;

#line 107
        float nLen_0 = dot(_S43, _S43);
        if((&kernelContext_2)->albedoDepth_0[4U * (_S40 * w_1 + _S37) + 3U] > 0.0f)
        {

#line 108
            inTile_0 = (_S42.x) > 0U;

#line 108
        }
        else
        {

#line 108
            inTile_0 = false;

#line 108
        }

#line 108
        if(inTile_0)
        {

#line 108
            inTile_0 = nLen_0 > 9.9999997473787516e-05f;

#line 108
        }
        else
        {

#line 108
            inTile_0 = false;

#line 108
        }

#line 108
        if(inTile_0)
        {


            int dx_0 = int(_S33) - int(jOff_0.x);
            int dy_0 = int(_S39) - int(jOff_0.y);


            uint _S44 = atomic_fetch_min_explicit(((atomic_uint threadgroup*)((&kernelContext_2)->gsBestDist_0)), ((uint(dx_0 * dx_0 + dy_0 * dy_0) << 16U) | ((_S39 & 255U) << 8U)) | (_S33 & 255U), memory_order_relaxed);

#line 108
        }

#line 101
    }

#line 119
    threadgroup_barrier(mem_flags::mem_threadgroup);


    if(_S34)
    {

#line 122
        inTile_0 = _S39 == 0U;

#line 122
    }
    else
    {

#line 122
        inTile_0 = false;

#line 122
    }

#line 122
    if(inTile_0)
    {
        thread RcProbeHeader_0 hdr_0;
        (&hdr_0)->worldPos_0 = float3(0.0f) ;
        (&hdr_0)->depth_0 = 0.0f;
        (&hdr_0)->normal_0 = float3(0.0f, 1.0f, 0.0f);
        (&hdr_0)->pixel_0 = uint2(0U, 0U);
        (&hdr_0)->instId_0 = 0U;
        (&hdr_0)->matId_0 = 0U;
        (&hdr_0)->flags_0 = 0U;

        if((*(&kernelContext_2)->gsBestDist_0) != 4294967295U)
        {


            uint _S45 = _S36 + ((*(&kernelContext_2)->gsBestDist_0) & 255U);

#line 137
            uint _S46 = _S38 + (((*(&kernelContext_2)->gsBestDist_0) >> 8U) & 255U);

#line 137
            uint2 bpx_0 = uint2(_S45, _S46);

            float bd_0 = (&kernelContext_2)->albedoDepth_0[4U * (_S46 * w_1 + _S45) + 3U];
            int3 _S47 = int3(uint3(bpx_0, 0U));

#line 140
            float3 bn_0 = normalize((((&kernelContext_2)->curGuide_0).read(vec<uint,2>(((_S47)).xy), uint(((_S47)).z))).xyz);
            uint2 _S48 = (((&kernelContext_2)->curIds_0).read(vec<uint,2>(((_S47)).xy), uint(((_S47)).z)).xy);

#line 141
            float3 _S49 = reconstructWorldPos_0(bpx_0, w_1, h_2, bd_0, &kernelContext_2);


            (&hdr_0)->worldPos_0 = _S49;
            (&hdr_0)->depth_0 = bd_0;
            (&hdr_0)->normal_0 = bn_0;
            (&hdr_0)->pixel_0 = bpx_0;
            uint _S50 = _S48.x;

#line 148
            (&hdr_0)->instId_0 = _S50;
            (&hdr_0)->matId_0 = _S48.y;
            (&hdr_0)->flags_0 = 1U;

            *(&kernelContext_2)->gsBaseValid_0 = 1U;
            *(&kernelContext_2)->gsBasePos_0 = _S49;
            *(&kernelContext_2)->gsBaseNormal_0 = bn_0;
            *(&kernelContext_2)->gsBaseDepth_0 = bd_0;
            *(&kernelContext_2)->gsBaseInst_0 = _S50;

#line 133
        }

#line 133
        thread RcProbeHeader_0 _S51 = hdr_0;

#line 133
        rcStoreProbeHeader_0((&kernelContext_2)->rcProbeHeaders_0, baseIdx_0, &_S51);

#line 122
    }

#line 160
    threadgroup_barrier(mem_flags::mem_threadgroup);


    if(_S39 == 0U)
    {

#line 163
        inTile_0 = _S33 < 4U;

#line 163
    }
    else
    {

#line 163
        inTile_0 = false;

#line 163
    }

#line 163
    if(inTile_0)
    {
        uint qx_0 = _S33 & 1U;
        uint qy_0 = _S33 >> 1U;
        uint2 subTile_0 = uint2(tx_0 * 2U + qx_0, ty_0 * 2U + qy_0);

        if((*(&kernelContext_2)->gsBaseValid_0) == 0U)
        {
            (&kernelContext_2)->rcTileAdaptive_0.write(uint4(4294967295U, int(0), int(0), int(0)),subTile_0);
            return;
        }
        if(!adaptiveOn_0)
        {

#line 174
            inTile_0 = true;

#line 174
        }
        else
        {

#line 174
            inTile_0 = tileSize_0 < 16U;

#line 174
        }

#line 174
        if(inTile_0)
        {
            (&kernelContext_2)->rcTileAdaptive_0.write(uint4(baseIdx_0, int(0), int(0), int(0)),subTile_0);
            return;
        }


        uint2 _S52 = min(uint2(tx_0 * 16U + qx_0 * 8U + 4U, ty_0 * 16U + qy_0 * 8U + 4U), uint2(w_1 - 1U, h_2 - 1U));

        float qd_0 = (&kernelContext_2)->albedoDepth_0[4U * (_S52.y * w_1 + _S52.x) + 3U];
        int3 _S53 = int3(uint3(_S52, 0U));

#line 184
        float4 _S54 = (((&kernelContext_2)->curGuide_0).read(vec<uint,2>(((_S53)).xy), uint(((_S53)).z)));
        uint2 _S55 = (((&kernelContext_2)->curIds_0).read(vec<uint,2>(((_S53)).xy), uint(((_S53)).z)).xy);


        if(qd_0 > 0.0f)
        {

#line 188
            inTile_0 = (_S55.x) > 0U;

#line 188
        }
        else
        {

#line 188
            inTile_0 = false;

#line 188
        }

#line 188
        if(inTile_0)
        {

#line 188
            float3 _S56 = _S54.xyz;

#line 188
            inTile_0 = (dot(_S56, _S56)) > 9.9999997473787516e-05f;

#line 188
        }
        else
        {

#line 188
            inTile_0 = false;

#line 188
        }

#line 188
        if(inTile_0)
        {
            float3 qn_0 = normalize(_S54.xyz);

#line 190
            float3 _S57 = reconstructWorldPos_0(_S52, w_1, h_2, qd_0, &kernelContext_2);

#line 190
            bool discont_0;



            if((abs(dot(*(&kernelContext_2)->gsBaseNormal_0, _S57 - *(&kernelContext_2)->gsBasePos_0))) > (max(0.029999999329447746f * qd_0, 0.02500000037252903f)))
            {

#line 194
                discont_0 = true;

#line 194
            }
            else
            {

#line 194
                discont_0 = (dot(qn_0, *(&kernelContext_2)->gsBaseNormal_0)) < 0.72000002861022949f;

#line 194
            }
            if(discont_0)
            {

                uint slot_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_2)->rcIndirectArgs_0+0U)), 1U, memory_order_relaxed);
                if(slot_0 < maxProbes_0)
                {
                    uint _S58 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_2)->rcIndirectArgs_0+3U)), 1U, memory_order_relaxed);
                    thread RcProbeHeader_0 ah_0;
                    (&ah_0)->worldPos_0 = _S57;
                    (&ah_0)->depth_0 = qd_0;
                    (&ah_0)->normal_0 = qn_0;
                    (&ah_0)->pixel_0 = _S52;
                    (&ah_0)->instId_0 = _S55.x;
                    (&ah_0)->matId_0 = _S55.y;
                    (&ah_0)->flags_0 = 3U;

#line 209
                    thread RcProbeHeader_0 _S59 = ah_0;

#line 209
                    rcStoreProbeHeader_0((&kernelContext_2)->rcProbeHeaders_0, slot_0, &_S59);

#line 209
                    assigned_0 = slot_0;

#line 199
                }
                else
                {

#line 216
                    uint _S60 = atomic_fetch_min_explicit(((atomic_uint device*)((&kernelContext_2)->rcIndirectArgs_0+0U)), maxProbes_0, memory_order_relaxed);

#line 216
                    assigned_0 = baseIdx_0;

#line 199
                }

#line 195
            }
            else
            {

#line 195
                assigned_0 = baseIdx_0;

#line 195
            }

#line 188
        }
        else
        {

#line 188
            assigned_0 = baseIdx_0;

#line 188
        }

#line 220
        (&kernelContext_2)->rcTileAdaptive_0.write(uint4(assigned_0, int(0), int(0), int(0)),subTile_0);

#line 163
    }

#line 222
    return;
}

