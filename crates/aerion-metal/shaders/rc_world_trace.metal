#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

            raytracing::intersection_params _slang_ray_flags_to_intersection_params(uint flags){
                raytracing::intersection_params params;
                if (flags & 0x01) /* RAY_FLAG_FORCE_OPAQUE */
                    params.force_opacity(raytracing::forced_opacity::opaque);
                if (flags & 0x02) /* RAY_FLAG_FORCE_NON_OPAQUE */
                    params.force_opacity(raytracing::forced_opacity::non_opaque);
                if (flags & 0x10) /* RAY_FLAG_CULL_BACK_FACING_TRIANGLES */
                    params.set_triangle_cull_mode(raytracing::triangle_cull_mode::back);
                if (flags & 0x20) /* RAY_FLAG_CULL_FRONT_FACING_TRIANGLES */
                    params.set_triangle_cull_mode(raytracing::triangle_cull_mode::front);
                if (flags & 0x40) /* RAY_FLAG_CULL_OPAQUE */
                    params.set_opacity_cull_mode(raytracing::opacity_cull_mode::opaque);
                if (flags & 0x80) /* RAY_FLAG_CULL_NON_OPAQUE */
                    params.set_opacity_cull_mode(raytracing::opacity_cull_mode::non_opaque);
                if (flags & 0x100) /* RAY_FLAG_SKIP_TRIANGLES */
                    params.set_geometry_cull_mode(raytracing::geometry_cull_mode::triangle);
                if (flags & 0x200) /* RAY_FLAG_SKIP_PROCEDURAL_PRIMITIVES */
                    params.set_geometry_cull_mode(raytracing::geometry_cull_mode::bounding_box);
                return params;
            }
        

                uint _slang_committed_intersection_type_to_uint(raytracing::intersection_type type){
                    switch(type){
                        case raytracing::intersection_type::none:
                            return 0; /* COMMITTED_NOTHING */
                        case raytracing::intersection_type::triangle:
                            return 1; /* COMMITTED_TRIANGLE_HIT */
                        case raytracing::intersection_type::bounding_box:
                            return 2; /* COMMITTED_PROCEDURAL_PRIMITIVE_HIT */
                        default:
                            return 0xFFFFFFFF; // Invalid value to indicate error case, should never be returned by the API
                    }
                }
            

#line 276 "shaders/include/rc_common.slang"
uint rcWrcMetaCascade_0(uint packed_0)
{

#line 276
    return packed_0 & 7U;
}


#line 277
uint rcWrcMetaLastFrame_0(uint packed_1)
{

#line 277
    return (packed_1 >> 3U) & 8191U;
}


#line 278
uint rcWrcMetaSampleCount_0(uint packed_2)
{

#line 278
    return (packed_2 >> 16U) & 65535U;
}


#line 243
float rcWrcCellSize_0(float baseSpacing_0, uint cascade_0)
{
    return max(baseSpacing_0, 0.25f) * exp2(float(cascade_0));
}


#line 266
float3 rcWrcCellCenter_0(int3 worldCell_0, float cellSize_0)
{
    return (float3(worldCell_0) + float3(0.5f) ) * float3(cellSize_0) ;
}


#line 259
uint2 rcWrcAtlasOrigin_0(uint poolSlot_0)
{


    return uint2(poolSlot_0 % 64U * 8U, poolSlot_0 / 64U * 8U);
}


#line 207
float rcIgn_0(float2 p_0)
{
    return fract(52.982917785644531f * fract(dot(p_0, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 rcBlueNoise2_0(uint2 px_0, uint frame_0, uint dim_0)
{
    float f_0 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_0) + float2(f_0 * 5.5882377624511719f, f_0 * 1.6180340051651001f);
    float _S1 = float(dim_0);

    float n_0 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(rcIgn_0(fp_0 + float2(_S1 * 17.0f, _S1 * 31.0f)) + n_0 * 0.75487768650054932f), fract(rcIgn_0(fp_0 + float2(_S1 * 43.0f + 11.0f, _S1 * 23.0f + 7.0f)) + n_0 * 0.56984031200408936f));
}


#line 55
float3 rcOctDecode_0(float2 uv_0)
{
    float2 f_1 = uv_0 * float2(2.0f)  - float2(1.0f) ;
    float _S2 = f_1.x;

#line 58
    float _S3 = f_1.y;

#line 58
    float _S4 = 1.0f - abs(_S2) - abs(_S3);

#line 58
    thread float3 n_1 = float3(_S2, _S3, _S4);
    float t_0 = saturate(- _S4);
    float2 _S5 = float2(_S2, _S3);

#line 60
    float _S6;

#line 60
    if(_S2 >= 0.0f)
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
    float _S7;

#line 60
    if((n_1.y) >= 0.0f)
    {

#line 60
        _S7 = - t_0;

#line 60
    }
    else
    {

#line 60
        _S7 = t_0;

#line 60
    }

#line 60
    n_1.xy = _S5 + float2(_S6, _S7);
    return normalize(n_1);
}


#line 12 "shaders/include/tex_heap.slang"
struct _Array_default_Texture2D1024_0
{
    array<texture2d<float, access::sample>, int(1024)> data_0;
};


#line 12
struct TexHeap_default_0
{
    _Array_default_Texture2D1024_0 textures_0;
    sampler linearSampler_0;
};


#line 36 "shaders/aerion/rc_world_trace.slang"
struct KernelContext_0
{
    uint device* wrcUpdateQueue_0;
    uint device* wrcProbeMeta_0;
    uint device* wrcParams_0;
    uint device* params_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* envPixels_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* materials_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashKeys_0;
    float device* hashRadiance_0;
    float device* sharcDir_0;
    texture2d<float, access::read_write> wrcProbeAtlas_0;
};


#line 38
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 38
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 102
float3 envRadiance_0(float3 dir_0, KernelContext_0 thread* kernelContext_1)
{
    uint ew_0 = kernelContext_1->params_0[7U];
    uint eh_0 = kernelContext_1->params_0[8U];

#line 105
    bool _S8;
    if(ew_0 == 0U)
    {

#line 106
        _S8 = true;

#line 106
    }
    else
    {

#line 106
        _S8 = eh_0 == 0U;

#line 106
    }

#line 106
    if(_S8)
    {

#line 107
        return float3(0.0f) ;
    }

    float fx_0 = fract(atan2(dir_0.z, dir_0.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S9 = eh_0 - 1U;

#line 111
    float fy_0 = clamp(acos(clamp(dir_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S9));
    int x0_0 = int(floor(fx_0));
    int y0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(x0_0);
    float ty_0 = fy_0 - float(y0_0);
    int _S10 = int(ew_0);

#line 116
    int _S11 = x0_0 % _S10;

#line 116
    int _S12 = (_S11 + _S10) % _S10;

#line 116
    uint ix0_0 = uint(_S12);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S13 = iy0_0 * ew_0;

#line 120
    uint o00_0 = (_S13 + ix0_0) * 3U;
    uint o10_0 = (_S13 + ix1_0) * 3U;
    uint _S14 = min(iy0_0 + 1U, _S9) * ew_0;

#line 122
    uint o01_0 = (_S14 + ix0_0) * 3U;
    uint o11_0 = (_S14 + ix1_0) * 3U;

#line 128
    float3 _S15 = float3(tx_0) ;

#line 128
    return mix(mix(float3(kernelContext_1->envPixels_0[o00_0], kernelContext_1->envPixels_0[o00_0 + 1U], kernelContext_1->envPixels_0[o00_0 + 2U]), float3(kernelContext_1->envPixels_0[o10_0], kernelContext_1->envPixels_0[o10_0 + 1U], kernelContext_1->envPixels_0[o10_0 + 2U]), _S15), mix(float3(kernelContext_1->envPixels_0[o01_0], kernelContext_1->envPixels_0[o01_0 + 1U], kernelContext_1->envPixels_0[o01_0 + 2U]), float3(kernelContext_1->envPixels_0[o11_0], kernelContext_1->envPixels_0[o11_0 + 1U], kernelContext_1->envPixels_0[o11_0 + 2U]), _S15), float3(ty_0) );
}


#line 45
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 48
InstXform_0 loadInstXform_0(uint o_0, KernelContext_0 thread* kernelContext_2)
{
    thread InstXform_0 x_0;
    (&x_0)->r0_0 = float4((as_type<float>((kernelContext_2->instances_0[o_0]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 1U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 2U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 3U]))));
    (&x_0)->r1_0 = float4((as_type<float>((kernelContext_2->instances_0[o_0 + 4U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 5U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 6U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 7U]))));
    (&x_0)->r2_0 = float4((as_type<float>((kernelContext_2->instances_0[o_0 + 8U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 9U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 10U]))), (as_type<float>((kernelContext_2->instances_0[o_0 + 11U]))));
    return x_0;
}


#line 40
float3 vertexPos_0(uint v_0, KernelContext_0 thread* kernelContext_3)
{

#line 40
    uint _S16 = 3U * v_0;

#line 40
    return float3(kernelContext_3->positions_0[_S16], kernelContext_3->positions_0[_S16 + 1U], kernelContext_3->positions_0[_S16 + 2U]);
}


#line 57
float3 xformPoint_0(const InstXform_0 thread* x_1, float3 v_1)
{
    return float3(dot(x_1->r0_0.xyz, v_1) + x_1->r0_0.w, dot(x_1->r1_0.xyz, v_1) + x_1->r1_0.w, dot(x_1->r2_0.xyz, v_1) + x_1->r2_0.w);
}


#line 41
float3 vertexNormal_0(uint v_2, KernelContext_0 thread* kernelContext_4)
{

#line 41
    uint _S17 = 3U * v_2;

#line 41
    return float3(kernelContext_4->vnormals_0[_S17], kernelContext_4->vnormals_0[_S17 + 1U], kernelContext_4->vnormals_0[_S17 + 2U]);
}



struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 62
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_2)
{
    float3 r0_1 = x_2->r0_0.xyz;
    float3 r1_1 = x_2->r1_0.xyz;
    float3 r2_1 = x_2->r2_0.xyz;
    float3 c0_1 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_1);

#line 70
    float invDet_0;
    if((abs(det_0)) > 9.99999968265522539e-21f)
    {

#line 71
        invDet_0 = 1.0f / det_0;

#line 71
    }
    else
    {

#line 71
        invDet_0 = 1.0f;

#line 71
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = c0_1 * float3(invDet_0) ;
    (&nx_0)->c1_0 = c1_1 * float3(invDet_0) ;
    (&nx_0)->c2_0 = c2_1 * float3(invDet_0) ;
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_2)
{
    return normalize(nx_1->c0_0 * float3(n_2.x)  + nx_1->c1_0 * float3(n_2.y)  + nx_1->c2_0 * float3(n_2.z) );
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_0, float3 n_3)
{
    float l_0 = dot(n_3, n_3);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S18 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_0, _S18), 0.0f))  * _S18;
}

float3 shadingPointOffset_0(float3 p_1, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S19 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S20 = float3(b1_0) ;

#line 20
    float3 _S21 = float3(b2_0) ;

#line 20
    float s_0;



    if((dot(_S19 * n0_0 + _S20 * n1_0 + _S21 * n2_0, ng_0)) < 0.0f)
    {

#line 24
        s_0 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_0 = 1.0f;

#line 24
    }
    return p_1 + _S19 * terminatorLift_0(p_1 - p0_0, float3(s_0)  * n0_0) + _S20 * terminatorLift_0(p_1 - p1_0, float3(s_0)  * n1_0) + _S21 * terminatorLift_0(p_1 - p2_0, float3(s_0)  * n2_0);
}


#line 42 "shaders/aerion/rc_world_trace.slang"
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_5)
{

#line 42
    return kernelContext_5->lights_0[kernelContext_5->params_0[5U] * 20U + 5888U + 2U * inst_0];
}


#line 200 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_3)
{
    uint state_0 = v_3 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 39 "shaders/aerion/rc_world_trace.slang"
float lum_0(float3 c_0)
{

#line 39
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 187 "shaders/aerion/rc_world_trace.slang"
float shadowSimple_0(float3 org_0, float3 dir_1, float maxT_0, KernelContext_0 thread* kernelContext_6)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_0;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
    (&ray_0)->TMax_0 = maxT_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_6->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
    bool _S22 = ((&q_0)->next());
    uint _S23 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 197
    float _S24;

#line 197
    if(_S23 == 1U)
    {

#line 197
        _S24 = 0.0f;

#line 197
    }
    else
    {

#line 197
        _S24 = 1.0f;

#line 197
    }

#line 197
    return _S24;
}


#line 43
float hash01_0(uint seed_0)
{

#line 43
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 131
uint sampleAlias_0(uint count_0, float u_0, KernelContext_0 thread* kernelContext_7)
{
    float s_1 = u_0 * float(count_0);
    uint _S25 = min(uint(s_1), count_0 - 1U);

    uint base_0 = 2U * _S25;

#line 136
    uint _S26;
    if((s_1 - float(_S25)) < (kernelContext_7->emitCdf_0)[base_0])
    {

#line 137
        _S26 = _S25;

#line 137
    }
    else
    {

#line 137
        _S26 = (as_type<uint>((kernelContext_7->emitCdf_0[base_0 + 1U])));

#line 137
    }

#line 137
    return _S26;
}


#line 84
float emitterSpreadCos_0(float packed_3)
{

    return packed_3 - float((uint(floor(max(packed_3, 0.0f) * 0.5f)) & 7U) * 2U);
}

float areaSpreadFactor_0(float cosl_0, float packed_4)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_4);
    if(cosHalf_0 <= 9.9999997473787516e-06f)
    {

#line 94
        return 1.0f;
    }

#line 95
    if(cosl_0 <= cosHalf_0)
    {

#line 96
        return 0.0f;
    }

#line 97
    float t_1 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_1 * t_1 * (3.0f - 2.0f * t_1) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 140
uint hashCell_0(float3 pos_0, float3 n_4, float3 camOrg_0, float baseCell_0, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_0 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S27 = int3(floor(pos_0 / float3(max(baseCell_0 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_4);
    float _S28 = an_0.x;

#line 148
    float _S29 = an_0.y;

#line 148
    bool _S30;

#line 148
    if(_S28 >= _S29)
    {

#line 148
        _S30 = _S28 >= (an_0.z);

#line 148
    }
    else
    {

#line 148
        _S30 = false;

#line 148
    }

#line 148
    uint nq_0;

#line 148
    if(_S30)
    {

#line 148
        if((n_4.x) >= 0.0f)
        {

#line 148
            nq_0 = 0U;

#line 148
        }
        else
        {

#line 148
            nq_0 = 1U;

#line 148
        }

#line 148
    }
    else
    {

#line 149
        if(_S29 >= (an_0.z))
        {

#line 149
            if((n_4.y) >= 0.0f)
            {

#line 149
                nq_0 = 2U;

#line 149
            }
            else
            {

#line 149
                nq_0 = 3U;

#line 149
            }

#line 149
        }
        else
        {

#line 150
            if((n_4.z) >= 0.0f)
            {

#line 150
                nq_0 = 4U;

#line 150
            }
            else
            {

#line 150
                nq_0 = 5U;

#line 150
            }

#line 149
        }

#line 148
    }


    uint _S31 = (as_type<uint>((_S27.x)));

#line 151
    uint _S32 = (as_type<uint>((_S27.y)));

#line 151
    uint _S33 = (as_type<uint>((_S27.z)));

#line 151
    uint h1_0 = rcPcg_0(((((_S31 * 73856093U) ^ (_S32 * 19349663U)) ^ (_S33 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S31 * 2246822519U + _S32 * 3266489917U + _S33 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 385 "shaders/include/rc_common.slang"
float3 rcEvalSharcDirectional_0(float3 radL0_0, float4 dirL1_0, float3 queryDir_0)
{
    if((dirL1_0.w) <= 0.05000000074505806f)
    {

#line 388
        return radL0_0;
    }

#line 389
    float3 _S34 = dirL1_0.xyz;

#line 389
    float dLen_0 = length(_S34);
    if(dLen_0 <= 9.9999997473787516e-05f)
    {

#line 391
        return radL0_0;
    }

    return radL0_0 * float3(clamp(1.0f + 0.30000001192092896f * saturate(dLen_0) * dot(_S34 / float3(dLen_0) , queryDir_0), 0.64999997615814209f, 1.3500000238418579f)) ;
}


#line 159 "shaders/aerion/rc_world_trace.slang"
bool sharcQueryDirectional_0(float3 pos_1, float3 n_5, float3 viewDir_0, float3 camOrg_1, float baseCell_1, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_8)
{
    thread uint sig_1;
    uint _S35 = hashCell_0(pos_1, n_5, camOrg_1, baseCell_1, &sig_1);

#line 162
    uint probe_0 = 0U;
    for(;;)
    {

#line 163
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 163
            break;
        }
        uint idx_0 = (_S35 + probe_0) & 262143U;
        uint k_0 = kernelContext_8->hashKeys_0[idx_0];
        if(k_0 == sig_1)
        {
            uint _S36 = 4U * idx_0;

#line 169
            uint _S37 = _S36 + 3U;
            if(kernelContext_8->hashRadiance_0[_S37] > 0.05000000074505806f)
            {
                uint _S38 = _S36 + 1U;

#line 172
                uint _S39 = _S36 + 2U;

                *outRad_0 = rcEvalSharcDirectional_0(float3(kernelContext_8->hashRadiance_0[_S36], kernelContext_8->hashRadiance_0[_S38], kernelContext_8->hashRadiance_0[_S39]), float4(kernelContext_8->sharcDir_0[_S36], kernelContext_8->sharcDir_0[_S38], kernelContext_8->sharcDir_0[_S39], kernelContext_8->sharcDir_0[_S37]), viewDir_0);
                return true;
            }
            *outRad_0 = float3(0.0f) ;
            return false;
        }
        if(k_0 == 0U)
        {

#line 181
            break;
        }

#line 163
        probe_0 = probe_0 + 1U;

#line 163
    }

#line 183
    *outRad_0 = float3(0.0f) ;
    return false;
}


#line 200
float3 clampFirefly_0(float3 c_1, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 203
        return c_1;
    }

#line 204
    float l_1 = lum_0(c_1);

#line 204
    float3 _S40;
    if(l_1 > maxRad_0)
    {

#line 205
        _S40 = c_1 * float3((maxRad_0 / l_1)) ;

#line 205
    }
    else
    {

#line 205
        _S40 = c_1;

#line 205
    }

#line 205
    return _S40;
}


#line 271 "shaders/include/rc_common.slang"
uint rcWrcPackMeta_0(uint cascade_1, uint lastFrame_0, uint sampleCount_0)
{
    return ((cascade_1 & 7U) | ((lastFrame_0 & 8191U) << 3U)) | (((min(sampleCount_0, 65535U)) & 65535U) << 16U);
}


#line 210 "shaders/aerion/rc_world_trace.slang"
[[kernel]] void rc_world_trace(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* wrcUpdateQueue_1 [[buffer(14)]], uint device* wrcProbeMeta_1 [[buffer(15)]], uint device* wrcParams_1 [[buffer(13)]], uint device* params_1 [[buffer(12)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(9)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashKeys_1 [[buffer(16)]], float device* hashRadiance_1 [[buffer(17)]], float device* sharcDir_1 [[buffer(18)]], texture2d<float, access::read_write> wrcProbeAtlas_1 [[texture(0)]])
{

#line 210
    thread KernelContext_0 kernelContext_9;

#line 210
    (&kernelContext_9)->wrcUpdateQueue_0 = wrcUpdateQueue_1;

#line 210
    (&kernelContext_9)->wrcProbeMeta_0 = wrcProbeMeta_1;

#line 210
    (&kernelContext_9)->wrcParams_0 = wrcParams_1;

#line 210
    (&kernelContext_9)->params_0 = params_1;

#line 210
    (&kernelContext_9)->scene_0 = scene_1;

#line 210
    (&kernelContext_9)->envPixels_0 = envPixels_1;

#line 210
    (&kernelContext_9)->instances_0 = instances_1;

#line 210
    (&kernelContext_9)->indices_0 = indices_1;

#line 210
    (&kernelContext_9)->positions_0 = positions_1;

#line 210
    (&kernelContext_9)->vnormals_0 = vnormals_1;

#line 210
    (&kernelContext_9)->materials_0 = materials_1;

#line 210
    (&kernelContext_9)->uvs_0 = uvs_1;

#line 210
    (&kernelContext_9)->texHeap_0 = texHeap_1;

#line 210
    (&kernelContext_9)->lights_0 = lights_1;

#line 210
    (&kernelContext_9)->emitCdf_0 = emitCdf_1;

#line 210
    (&kernelContext_9)->emitters_0 = emitters_1;

#line 210
    (&kernelContext_9)->hashKeys_0 = hashKeys_1;

#line 210
    (&kernelContext_9)->hashRadiance_0 = hashRadiance_1;

#line 210
    (&kernelContext_9)->sharcDir_0 = sharcDir_1;

#line 210
    (&kernelContext_9)->wrcProbeAtlas_0 = wrcProbeAtlas_1;


    uint _S41 = gid_0.x;

#line 213
    if(_S41 >= (min(wrcUpdateQueue_1[0U], 4096U)))
    {

#line 214
        return;
    }
    uint slot_0 = (&kernelContext_9)->wrcUpdateQueue_0[4U + _S41];
    if(slot_0 >= 4096U)
    {

#line 218
        return;
    }
    uint mo_0 = slot_0 * 4U;

    uint _S42 = mo_0 + 3U;

#line 222
    uint device* _S43 = (&kernelContext_9)->wrcProbeMeta_0+_S42;
    uint cascade_2 = rcWrcMetaCascade_0(*_S43);
    uint lastFrame_1 = rcWrcMetaLastFrame_0(*_S43);
    uint sampleCount_1 = rcWrcMetaSampleCount_0(*_S43);


    uint frameIdx_0 = (&kernelContext_9)->wrcParams_0[2U];
    float maxRad_1 = (as_type<float>(((&kernelContext_9)->wrcParams_0[7U])));
    float cs_0 = rcWrcCellSize_0((as_type<float>(((&kernelContext_9)->wrcParams_0[0U]))), cascade_2);
    float3 probePos_0 = rcWrcCellCenter_0(int3((as_type<int>((*((&kernelContext_9)->wrcProbeMeta_0+mo_0)))), (as_type<int>((*((&kernelContext_9)->wrcProbeMeta_0+(mo_0 + 1U))))), (as_type<int>((*((&kernelContext_9)->wrcProbeMeta_0+(mo_0 + 2U)))))), cs_0);

    uint2 _S44 = ltid_0.xy;

#line 233
    uint2 atlasCoord_0 = rcWrcAtlasOrigin_0(slot_0) + _S44;
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;


    float3 dir_2 = rcOctDecode_0((float2(_S44) + mix(float2(0.15000000596046448f) , float2(0.85000002384185791f) , rcBlueNoise2_0(atlasCoord_0, frameIdx_0, 6U))) * float2(0.125f) );

#line 237
    bool hasEnv_0;

    if((&kernelContext_9)->params_0[7U] > 0U)
    {

#line 239
        hasEnv_0 = (&kernelContext_9)->params_0[8U] > 0U;

#line 239
    }
    else
    {

#line 239
        hasEnv_0 = false;

#line 239
    }

#line 239
    float _S45 = pf_0(14U, &kernelContext_9);

#line 239
    float _S46 = pf_0(15U, &kernelContext_9);

#line 239
    float _S47 = pf_0(16U, &kernelContext_9);
    float3 sky_0 = float3(_S45, _S46, _S47);
    bool useCache_0 = ((&kernelContext_9)->params_0[52U] & 4U) != 0U;

#line 241
    float _S48 = pf_0(53U, &kernelContext_9);
    float _S49 = max(_S48, 0.05000000074505806f);

#line 242
    float _S50 = pf_0(24U, &kernelContext_9);

#line 242
    float _S51 = pf_0(28U, &kernelContext_9);

#line 242
    float _S52 = pf_0(32U, &kernelContext_9);
    float3 camOrg_2 = float3(_S50, _S51, _S52);
    uint seed_1 = slot_0 * 1973U + tid_0 * 97U + frameIdx_0 * 9277U + 41357U;


    thread RayDesc_0 ray_1;
    (&ray_1)->Origin_0 = probePos_0;
    (&ray_1)->Direction_0 = dir_2;
    (&ray_1)->TMin_0 = max(cs_0 * 0.15000000596046448f, 0.019999999552965164f);
    (&ray_1)->TMax_0 = 1.00000001504746622e+30f;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
    (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, ((&kernelContext_9)->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
    bool _S53 = ((&q_1)->next());

#line 259
    uint _S54 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 259
    float3 rad_0;

#line 259
    float hitT_0;

#line 259
    float alpha_0;

#line 259
    if(_S54 != 1U)
    {
        if(hasEnv_0)
        {

#line 261
            float3 _S55 = envRadiance_0(dir_2, &kernelContext_9);

#line 261
            rad_0 = _S55;

#line 261
        }
        else
        {

#line 261
            rad_0 = sky_0;

#line 261
        }

#line 261
        hitT_0 = 1.0e+05f;

#line 259
    }
    else
    {



        float _S56 = ((&q_1)->get_committed_distance());
        uint instIdx_0 = ((&q_1)->get_committed_instance_id());
        uint prim_0 = ((&q_1)->get_committed_primitive_id());
        float2 bary_0 = ((&q_1)->get_committed_triangle_barycentric_coord());
        uint inst_1 = instIdx_0 * 16U;
        uint vo_0 = (&kernelContext_9)->instances_0[inst_1];
        uint tri_0 = (&kernelContext_9)->instances_0[inst_1 + 1U] + 3U * prim_0;
        uint mi_0 = (&kernelContext_9)->instances_0[inst_1 + 2U] * 44U;
        uint i0_0 = (&kernelContext_9)->indices_0[tri_0] + vo_0;
        uint i1_0 = (&kernelContext_9)->indices_0[tri_0 + 1U] + vo_0;
        uint i2_0 = (&kernelContext_9)->indices_0[tri_0 + 2U] + vo_0;

#line 275
        InstXform_0 _S57 = loadInstXform_0(inst_1 + 4U, &kernelContext_9);

#line 275
        float3 _S58 = vertexPos_0(i0_0, &kernelContext_9);

#line 275
        thread InstXform_0 _S59 = _S57;

#line 275
        float3 _S60 = xformPoint_0(&_S59, _S58);

#line 275
        float3 _S61 = vertexPos_0(i1_0, &kernelContext_9);

#line 275
        thread InstXform_0 _S62 = _S57;

#line 275
        float3 _S63 = xformPoint_0(&_S62, _S61);

#line 275
        float3 _S64 = vertexPos_0(i2_0, &kernelContext_9);

#line 275
        thread InstXform_0 _S65 = _S57;

#line 275
        float3 _S66 = xformPoint_0(&_S65, _S64);

#line 280
        float b1_1 = bary_0.x;
        float b2_1 = bary_0.y;
        float b0_0 = 1.0f - b1_1 - b2_1;

#line 282
        float3 _S67 = float3(b0_0) ;

#line 282
        float3 _S68 = float3(b1_1) ;

#line 282
        float3 _S69 = float3(b2_1) ;
        float3 hitP_0 = _S67 * _S60 + _S68 * _S63 + _S69 * _S66;

        float3 ng_1 = normalize(cross(_S63 - _S60, _S66 - _S60));
        bool outside_0 = (dot(ng_1, dir_2)) <= 0.0f;
        if(outside_0)
        {

#line 287
            rad_0 = ng_1;

#line 287
        }
        else
        {

#line 287
            rad_0 = - ng_1;

#line 287
        }

#line 287
        float3 _S70 = vertexNormal_0(i0_0, &kernelContext_9);

#line 287
        float3 _S71 = vertexNormal_0(i1_0, &kernelContext_9);

#line 287
        float3 _S72 = vertexNormal_0(i2_0, &kernelContext_9);

#line 292
        float3 nsObj_0 = _S67 * _S70 + _S68 * _S71 + _S69 * _S72;

#line 292
        float3 hitN_0;

#line 292
        float3 hitP_1;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 293
            thread InstXform_0 _S73 = _S57;

#line 293
            NormalXform_0 _S74 = makeNormalXform_0(&_S73);

#line 293
            thread NormalXform_0 _S75 = _S74;

#line 293
            float3 _S76 = xformNormal_0(&_S75, _S70);

#line 293
            thread NormalXform_0 _S77 = _S74;

#line 293
            float3 _S78 = xformNormal_0(&_S77, _S71);

#line 293
            thread NormalXform_0 _S79 = _S74;

#line 293
            float3 _S80 = xformNormal_0(&_S79, _S72);

#line 299
            float3 ns_0 = normalize(_S67 * _S76 + _S68 * _S78 + _S69 * _S80);
            if((dot(ns_0, ng_1)) < 0.0f)
            {

#line 300
                hitN_0 = - ns_0;

#line 300
            }
            else
            {

#line 300
                hitN_0 = ns_0;

#line 300
            }
            if(outside_0)
            {
            }
            else
            {

#line 301
                hitN_0 = - hitN_0;

#line 301
            }
            if(outside_0)
            {

#line 302
                hitP_1 = shadingPointOffset_0(hitP_0, _S60, _S63, _S66, _S76, _S78, _S80, b1_1, b2_1, rad_0);

#line 302
            }
            else
            {

#line 302
                hitP_1 = hitP_0;

#line 302
            }

#line 293
        }
        else
        {

#line 293
            hitP_1 = hitP_0;

#line 293
            hitN_0 = rad_0;

#line 293
        }

#line 306
        float3 hitAlb_0 = float3((&kernelContext_9)->materials_0[mi_0], (&kernelContext_9)->materials_0[mi_0 + 1U], (&kernelContext_9)->materials_0[mi_0 + 2U]);
        float hitMetal_0 = (&kernelContext_9)->materials_0[mi_0 + 6U];
        uint texBase_0 = uint((&kernelContext_9)->materials_0[mi_0 + 10U]);

#line 308
        float3 hitAlb_1;
        if(texBase_0 > 0U)
        {
            uint _S81 = 8U * i0_0;
            uint _S82 = 8U * i1_0;
            uint _S83 = 8U * i2_0;

#line 313
            float2 uv_1 = float2(b0_0)  * float2((&kernelContext_9)->uvs_0[_S81], (&kernelContext_9)->uvs_0[_S81 + 1U]) + float2(b1_1)  * float2((&kernelContext_9)->uvs_0[_S82], (&kernelContext_9)->uvs_0[_S82 + 1U]) + float2(b2_1)  * float2((&kernelContext_9)->uvs_0[_S83], (&kernelContext_9)->uvs_0[_S83 + 1U]);

#line 313
            hitAlb_1 = hitAlb_0 * (((&(&kernelContext_9)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_9)->texHeap_0->linearSampler_0), (uv_1), level((3.0f)))).xyz;

#line 309
        }
        else
        {

#line 309
            hitAlb_1 = hitAlb_0;

#line 309
        }

#line 320
        float3 directIrr_0 = float3(0.0f) ;
        float3 shOrg_0 = hitP_1 + rad_0 * float3(9.9999997473787516e-05f) ;

#line 321
        uint _S84 = recvMask_0(instIdx_0, &kernelContext_9);

        uint lightCount_0 = (&kernelContext_9)->params_0[5U];

#line 323
        bool _S85;

#line 323
        float3 directIrr_1;

#line 323
        float3 selContrib_0;

#line 323
        float3 wi_0;

#line 323
        float3 directIrr_2;

#line 323
        uint rSeed_0;

#line 323
        uint ei_0;

#line 323
        uint lo_0;
        if(lightCount_0 > 8U)
        {

            uint _S86 = min(lightCount_0, 8U);


            float3 _S87 = float3(0.0f, 1.0f, 0.0f);

#line 330
            rSeed_0 = seed_1 ^ 2654435769U;

#line 330
            hitT_0 = 0.0f;

#line 330
            directIrr_1 = _S87;

#line 330
            alpha_0 = 0.0f;

#line 330
            selContrib_0 = directIrr_0;

#line 330
            ei_0 = 0U;

#line 330
            float wSum_0 = 0.0f;


            for(;;)
            {

#line 333
                if(ei_0 < _S86)
                {
                }
                else
                {

#line 333
                    break;
                }
                uint rSeed_1 = rcPcg_0(rSeed_0 + ei_0 * 7919U);
                uint li_0 = rSeed_1 % lightCount_0;
                uint o_1 = li_0 * 20U;
                uint kind_0 = (&kernelContext_9)->lights_0[o_1];
                if(kind_0 == 3U)
                {

#line 339
                    hasEnv_0 = true;

#line 339
                }
                else
                {

#line 339
                    hasEnv_0 = ((&kernelContext_9)->lights_0[o_1 + 14U] & _S84) == 0U;

#line 339
                }

#line 339
                float3 selWi_0;

#line 339
                float3 selContrib_1;

#line 339
                float selPHat_0;

#line 339
                float selDist_0;

#line 339
                if(hasEnv_0)
                {

#line 339
                    rSeed_0 = rSeed_1;

#line 339
                    selPHat_0 = hitT_0;

#line 339
                    selWi_0 = directIrr_1;

#line 339
                    selDist_0 = alpha_0;

#line 339
                    selContrib_1 = selContrib_0;

#line 333
                    uint _S88 = ei_0 + 1U;

#line 333
                    hitT_0 = selPHat_0;

#line 333
                    directIrr_1 = selWi_0;

#line 333
                    alpha_0 = selDist_0;

#line 333
                    selContrib_0 = selContrib_1;

#line 333
                    ei_0 = _S88;

#line 333
                    continue;
                }

#line 341
                float3 col_0 = float3((as_type<float>(((&kernelContext_9)->lights_0[o_1 + 1U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 2U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 3U])))) * float3((as_type<float>(((&kernelContext_9)->lights_0[o_1 + 4U])))) ;
                float3 vec_0 = float3((as_type<float>(((&kernelContext_9)->lights_0[o_1 + 5U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 6U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 7U]))));

#line 342
                float dist_0;



                if(kind_0 == 1U)
                {

#line 346
                    wi_0 = - normalize(vec_0);

#line 346
                    dist_0 = 1.00000001504746622e+30f;

#line 346
                    directIrr_2 = col_0;

#line 346
                }
                else
                {

#line 354
                    float3 toL_0 = vec_0 - hitP_1;
                    float _S89 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
                    float dist_1 = sqrt(_S89);
                    float3 wi_1 = toL_0 / float3(dist_1) ;
                    float3 liRad_0 = col_0 / float3(_S89) ;
                    if(kind_0 == 2U)
                    {

                        float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_9)->lights_0[o_1 + 8U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 9U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 10U])))), - wi_1) * (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 11U]))) + (as_type<float>(((&kernelContext_9)->lights_0[o_1 + 12U]))));

#line 362
                        wi_0 = liRad_0 * float3((att_0 * att_0)) ;

#line 359
                    }
                    else
                    {

#line 359
                        wi_0 = liRad_0;

#line 359
                    }

#line 345
                    float3 _S90 = wi_0;

#line 345
                    wi_0 = wi_1;

#line 345
                    dist_0 = dist_1;

#line 345
                    directIrr_2 = _S90;
                }

#line 366
                float c_2 = dot(hitN_0, wi_0);

#line 366
                float wSum_1;
                if(c_2 > 0.0f)
                {
                    float3 contrib_0 = directIrr_2 * float3((c_2 / 3.1415927410125732f)) ;
                    float pHat_0 = lum_0(contrib_0);
                    float wCand_0 = pHat_0 * float(lightCount_0);
                    float wSum_2 = wSum_0 + wCand_0;
                    uint rSeed_2 = rcPcg_0(rSeed_1);
                    float uSel_0 = float(rSeed_2 >> 8U) * 5.9604644775390625e-08f;
                    if(wCand_0 > 0.0f)
                    {

#line 375
                        _S85 = (uSel_0 * wSum_2) < wCand_0;

#line 375
                    }
                    else
                    {

#line 375
                        _S85 = false;

#line 375
                    }

#line 375
                    if(_S85)
                    {

#line 375
                        selPHat_0 = pHat_0;

#line 375
                        selWi_0 = wi_0;

#line 375
                        selDist_0 = dist_0;

#line 375
                        selContrib_1 = contrib_0;

#line 375
                    }
                    else
                    {

#line 375
                        selPHat_0 = hitT_0;

#line 375
                        selWi_0 = directIrr_1;

#line 375
                        selDist_0 = alpha_0;

#line 375
                        selContrib_1 = selContrib_0;

#line 375
                    }

#line 375
                    lo_0 = rSeed_2;

#line 375
                    wSum_1 = wSum_2;

#line 367
                }
                else
                {

#line 367
                    lo_0 = rSeed_1;

#line 367
                    selPHat_0 = hitT_0;

#line 367
                    selWi_0 = directIrr_1;

#line 367
                    selDist_0 = alpha_0;

#line 367
                    selContrib_1 = selContrib_0;

#line 367
                    wSum_1 = wSum_0;

#line 367
                }

#line 367
                rSeed_0 = lo_0;

#line 367
                wSum_0 = wSum_1;

#line 333
                uint _S88 = ei_0 + 1U;

#line 333
                hitT_0 = selPHat_0;

#line 333
                directIrr_1 = selWi_0;

#line 333
                alpha_0 = selDist_0;

#line 333
                selContrib_0 = selContrib_1;

#line 333
                ei_0 = _S88;

#line 333
            }

#line 384
            if(hitT_0 > 1.00000001168609742e-07f)
            {

#line 384
                hasEnv_0 = wSum_0 > 0.0f;

#line 384
            }
            else
            {

#line 384
                hasEnv_0 = false;

#line 384
            }

#line 384
            if(hasEnv_0)
            {

#line 384
                float _S91 = shadowSimple_0(shOrg_0, directIrr_1, alpha_0 * 0.99900001287460327f, &kernelContext_9);


                if(_S91 > 0.0f)
                {

#line 387
                    directIrr_2 = selContrib_0 * float3((_S91 * wSum_0 / (float(_S86) * hitT_0))) ;

#line 387
                }
                else
                {

#line 387
                    directIrr_2 = directIrr_0;

#line 387
                }

#line 384
            }
            else
            {

#line 384
                directIrr_2 = directIrr_0;

#line 384
            }

#line 324
        }
        else
        {

#line 324
            rSeed_0 = 0U;

#line 324
            directIrr_1 = directIrr_0;

#line 392
            for(;;)
            {

#line 392
                if(rSeed_0 < lightCount_0)
                {
                }
                else
                {

#line 392
                    break;
                }
                uint o_2 = rSeed_0 * 20U;
                uint kind_1 = (&kernelContext_9)->lights_0[o_2];
                if(kind_1 == 3U)
                {

#line 396
                    hasEnv_0 = true;

#line 396
                }
                else
                {

#line 396
                    hasEnv_0 = ((&kernelContext_9)->lights_0[o_2 + 14U] & _S84) == 0U;

#line 396
                }

#line 396
                if(hasEnv_0)
                {

#line 396
                    directIrr_2 = directIrr_1;
                    rSeed_0 = rSeed_0 + 1U;

#line 397
                    directIrr_1 = directIrr_2;

#line 392
                    continue;
                }

#line 398
                float3 col_1 = float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 1U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 2U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 3U])))) * float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 5U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 6U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 7U]))));



                if(kind_1 == 1U)
                {

#line 403
                    selContrib_0 = - normalize(vec_1);

#line 403
                    hitT_0 = 1.00000001504746622e+30f;

#line 403
                    wi_0 = col_1;

#line 403
                }
                else
                {

#line 411
                    float3 toL_1 = vec_1 - hitP_1;
                    float _S92 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S92);
                    float3 wi_2 = toL_1 / float3(dist_2) ;
                    float3 liRad_1 = col_1 / float3(_S92) ;
                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_9)->lights_0[o_2 + 8U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 9U]))), (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 11U]))) + (as_type<float>(((&kernelContext_9)->lights_0[o_2 + 12U]))));

#line 419
                        selContrib_0 = liRad_1 * float3((att_1 * att_1)) ;

#line 416
                    }
                    else
                    {

#line 416
                        selContrib_0 = liRad_1;

#line 416
                    }

#line 402
                    float3 _S93 = selContrib_0;

#line 402
                    selContrib_0 = wi_2;

#line 402
                    hitT_0 = dist_2;

#line 402
                    wi_0 = _S93;
                }

#line 423
                float c_3 = dot(hitN_0, selContrib_0);
                if(c_3 > 0.0f)
                {

#line 424
                    float _S94 = shadowSimple_0(shOrg_0, selContrib_0, hitT_0 * 0.99900001287460327f, &kernelContext_9);


                    if(_S94 > 0.0f)
                    {

#line 427
                        directIrr_2 = directIrr_1 + wi_0 * float3((c_3 * _S94 / 3.1415927410125732f)) ;

#line 427
                    }
                    else
                    {

#line 427
                        directIrr_2 = directIrr_1;

#line 427
                    }

#line 424
                }
                else
                {

#line 424
                    directIrr_2 = directIrr_1;

#line 424
                }

#line 392
                rSeed_0 = rSeed_0 + 1U;

#line 392
                directIrr_1 = directIrr_2;

#line 392
            }

#line 392
            directIrr_2 = directIrr_1;

#line 324
        }

#line 432
        uint emitterCount_0 = (&kernelContext_9)->params_0[6U];
        if(emitterCount_0 > 0U)
        {
            bool _S95 = emitterCount_0 <= 4U;

#line 435
            if(_S95)
            {

#line 435
                rSeed_0 = emitterCount_0;

#line 435
            }
            else
            {

#line 435
                rSeed_0 = 1U;

#line 435
            }

#line 435
            ei_0 = 0U;
            for(;;)
            {

#line 436
                if(ei_0 < rSeed_0)
                {
                }
                else
                {

#line 436
                    break;
                }
                if(_S95)
                {

#line 438
                    lo_0 = ei_0;

#line 438
                }
                else
                {

#line 438
                    uint _S96 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), &kernelContext_9);

#line 438
                    lo_0 = _S96;

#line 438
                }
                uint e_0 = lo_0 * 16U;
                float3 a_0 = float3((&kernelContext_9)->emitters_0[e_0], (&kernelContext_9)->emitters_0[e_0 + 1U], (&kernelContext_9)->emitters_0[e_0 + 2U]);
                float3 b_0 = float3((&kernelContext_9)->emitters_0[e_0 + 3U], (&kernelContext_9)->emitters_0[e_0 + 4U], (&kernelContext_9)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_9)->emitters_0[e_0 + 6U], (&kernelContext_9)->emitters_0[e_0 + 7U], (&kernelContext_9)->emitters_0[e_0 + 8U]);
                float3 le_0 = float3((&kernelContext_9)->emitters_0[e_0 + 9U], (&kernelContext_9)->emitters_0[e_0 + 10U], (&kernelContext_9)->emitters_0[e_0 + 11U]);
                float area_0 = (&kernelContext_9)->emitters_0[e_0 + 12U];
                if(_S95)
                {

#line 445
                    hitT_0 = 1.0f;

#line 445
                }
                else
                {

#line 445
                    hitT_0 = max((&kernelContext_9)->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 445
                }

                float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
                float u2_0 = hash01_0(seed_1 + 37U + ei_0 * 53U);

                float3 toL_2 = a_0 * float3((1.0f - su_0))  + b_0 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - hitP_1;
                float _S97 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S97);
                float3 wi_3 = toL_2 / float3(dist_3) ;
                float cosi_0 = dot(hitN_0, wi_3);
                float cosl_1 = abs(dot(normalize(cross(b_0 - a_0, cTri_0 - a_0)), wi_3));
                float sp_0 = areaSpreadFactor_0(cosl_1, (&kernelContext_9)->emitters_0[e_0 + 15U]);
                if(cosi_0 > 0.0f)
                {

#line 457
                    hasEnv_0 = cosl_1 > 9.9999997473787516e-06f;

#line 457
                }
                else
                {

#line 457
                    hasEnv_0 = false;

#line 457
                }

#line 457
                if(hasEnv_0)
                {

#line 457
                    _S85 = sp_0 > 0.0f;

#line 457
                }
                else
                {

#line 457
                    _S85 = false;

#line 457
                }

#line 457
                if(_S85)
                {

#line 457
                    float _S98 = shadowSimple_0(shOrg_0, wi_3, dist_3 * 0.99900001287460327f, &kernelContext_9);


                    if(_S98 > 0.0f)
                    {

#line 460
                        directIrr_1 = directIrr_2 + le_0 * float3((_S98 * area_0 * cosi_0 * cosl_1 * sp_0 / (3.1415927410125732f * _S97 * hitT_0))) ;

#line 460
                    }
                    else
                    {

#line 460
                        directIrr_1 = directIrr_2;

#line 460
                    }

#line 460
                    directIrr_2 = directIrr_1;

#line 457
                }

#line 436
                ei_0 = ei_0 + 1U;

#line 436
            }

#line 433
        }

#line 466
        thread float3 cachedInd_0 = directIrr_0;
        if(useCache_0)
        {

#line 467
            bool _S99 = sharcQueryDirectional_0(hitP_1, hitN_0, - dir_2, camOrg_2, _S49, &cachedInd_0, &kernelContext_9);

#line 467
        }

#line 467
        rad_0 = float3((1.0f - hitMetal_0))  * hitAlb_1 * (directIrr_2 + cachedInd_0);

#line 467
        hitT_0 = _S56;

#line 259
    }

#line 473
    float3 rad_1 = clampFirefly_0(max(rad_0, float3(0.0f) ), maxRad_1 * 2.0f);
    bool _S100 = sampleCount_1 == 0U;

#line 474
    float4 prevVal_0;

#line 474
    if(_S100)
    {

#line 474
        prevVal_0 = float4(rad_1, hitT_0);

#line 474
    }
    else
    {

#line 474
        float4 _S101 = (((&kernelContext_9)->wrcProbeAtlas_0).read(vec<uint,2>(((int2(atlasCoord_0))).xy)));

#line 474
        prevVal_0 = _S101;

#line 474
    }
    if(any(isnan(prevVal_0)))
    {

#line 475
        hasEnv_0 = true;

#line 475
    }
    else
    {

#line 475
        hasEnv_0 = any(isinf(prevVal_0));

#line 475
    }

#line 475
    if(hasEnv_0)
    {

#line 475
        prevVal_0 = float4(rad_1, hitT_0);

#line 475
    }

    if(_S100)
    {

#line 477
        alpha_0 = 1.0f;

#line 477
    }
    else
    {

#line 477
        alpha_0 = max(1.0f / float(sampleCount_1 + 1U), 0.15000000596046448f);

#line 477
    }


    (&kernelContext_9)->wrcProbeAtlas_0.write(float4(mix(prevVal_0.xyz, rad_1, float3(alpha_0) ), mix(prevVal_0.w, min(hitT_0, 65000.0f), alpha_0)),atlasCoord_0);

    if(tid_0 == 0U)
    {
        *((&kernelContext_9)->wrcProbeMeta_0+_S42) = rcWrcPackMeta_0(cascade_2, lastFrame_1, min(sampleCount_1 + 1U, 65535U));

#line 482
    }



    return;
}

