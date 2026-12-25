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
            

#line 338 "shaders/include/rc_common.slang"
uint rcWrcMetaCascade_0(uint packed_0)
{

#line 338
    return packed_0 & 7U;
}


#line 339
uint rcWrcMetaLastFrame_0(uint packed_1)
{

#line 339
    return (packed_1 >> 3U) & 8191U;
}


#line 340
uint rcWrcMetaSampleCount_0(uint packed_2)
{

#line 340
    return (packed_2 >> 16U) & 65535U;
}


#line 305
float rcWrcCellSize_0(float baseSpacing_0, uint cascade_0)
{
    return max(baseSpacing_0, 0.25f) * exp2(float(cascade_0));
}


#line 328
float3 rcWrcCellCenter_0(int3 worldCell_0, float cellSize_0)
{
    return (float3(worldCell_0) + float3(0.5f) ) * float3(cellSize_0) ;
}


#line 321
uint2 rcWrcAtlasOrigin_0(uint poolSlot_0)
{


    return uint2(poolSlot_0 % 64U * 8U, poolSlot_0 / 64U * 8U);
}


#line 269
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
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* envPixels_0;
    float device* positions_0;
    float device* vnormals_0;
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


#line 207
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_1)
{
    uint inst_0 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_1->instances_0[inst_0 + 2U] * 44U;
    float op_0 = kernelContext_1->materials_0[mi_0 + 22U];
    uint texOp_0 = uint(kernelContext_1->materials_0[mi_0 + 23U]);
    if(texOp_0 == 0U)
    {

#line 214
        return op_0;
    }

#line 215
    uint vo_0 = kernelContext_1->instances_0[inst_0];
    uint tri_0 = kernelContext_1->instances_0[inst_0 + 1U] + 3U * prim_0;



    uint _S8 = 8U * (kernelContext_1->indices_0[tri_0] + vo_0);
    uint _S9 = 8U * (kernelContext_1->indices_0[tri_0 + 1U] + vo_0);
    uint _S10 = 8U * (kernelContext_1->indices_0[tri_0 + 2U] + vo_0);
    float _S11 = bary_0.x;

#line 223
    float _S12 = bary_0.y;

#line 223
    float2 uv_1 = float2((1.0f - _S11 - _S12))  * float2(kernelContext_1->uvs_0[_S8], kernelContext_1->uvs_0[_S8 + 1U]) + float2(_S11)  * float2(kernelContext_1->uvs_0[_S9], kernelContext_1->uvs_0[_S9 + 1U]) + float2(_S12)  * float2(kernelContext_1->uvs_0[_S10], kernelContext_1->uvs_0[_S10 + 1U]);
    return op_0 * (((&kernelContext_1->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample((kernelContext_1->texHeap_0->linearSampler_0), (uv_1), level((0.0f)))).x;
}


#line 262 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_0)
{
    uint state_0 = v_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 43 "shaders/aerion/rc_world_trace.slang"
float hash01_0(uint seed_0)
{

#line 43
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 102
float3 envRadiance_0(float3 dir_0, KernelContext_0 thread* kernelContext_2)
{
    uint ew_0 = kernelContext_2->params_0[7U];
    uint eh_0 = kernelContext_2->params_0[8U];

#line 105
    bool _S13;
    if(ew_0 == 0U)
    {

#line 106
        _S13 = true;

#line 106
    }
    else
    {

#line 106
        _S13 = eh_0 == 0U;

#line 106
    }

#line 106
    if(_S13)
    {

#line 107
        return float3(0.0f) ;
    }

    float fx_0 = fract(atan2(dir_0.z, dir_0.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S14 = eh_0 - 1U;

#line 111
    float fy_0 = clamp(acos(clamp(dir_0.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S14));
    int x0_0 = int(floor(fx_0));
    int y0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(x0_0);
    float ty_0 = fy_0 - float(y0_0);
    int _S15 = int(ew_0);

#line 116
    int _S16 = x0_0 % _S15;

#line 116
    int _S17 = (_S16 + _S15) % _S15;

#line 116
    uint ix0_0 = uint(_S17);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S18 = iy0_0 * ew_0;

#line 120
    uint o00_0 = (_S18 + ix0_0) * 3U;
    uint o10_0 = (_S18 + ix1_0) * 3U;
    uint _S19 = min(iy0_0 + 1U, _S14) * ew_0;

#line 122
    uint o01_0 = (_S19 + ix0_0) * 3U;
    uint o11_0 = (_S19 + ix1_0) * 3U;

#line 128
    float3 _S20 = float3(tx_0) ;

#line 128
    return mix(mix(float3(kernelContext_2->envPixels_0[o00_0], kernelContext_2->envPixels_0[o00_0 + 1U], kernelContext_2->envPixels_0[o00_0 + 2U]), float3(kernelContext_2->envPixels_0[o10_0], kernelContext_2->envPixels_0[o10_0 + 1U], kernelContext_2->envPixels_0[o10_0 + 2U]), _S20), mix(float3(kernelContext_2->envPixels_0[o01_0], kernelContext_2->envPixels_0[o01_0 + 1U], kernelContext_2->envPixels_0[o01_0 + 2U]), float3(kernelContext_2->envPixels_0[o11_0], kernelContext_2->envPixels_0[o11_0 + 1U], kernelContext_2->envPixels_0[o11_0 + 2U]), _S20), float3(ty_0) );
}


#line 45
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 48
InstXform_0 loadInstXform_0(uint o_0, KernelContext_0 thread* kernelContext_3)
{
    thread InstXform_0 x_0;
    (&x_0)->r0_0 = float4((as_type<float>((kernelContext_3->instances_0[o_0]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 1U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 2U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 3U]))));
    (&x_0)->r1_0 = float4((as_type<float>((kernelContext_3->instances_0[o_0 + 4U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 5U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 6U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 7U]))));
    (&x_0)->r2_0 = float4((as_type<float>((kernelContext_3->instances_0[o_0 + 8U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 9U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 10U]))), (as_type<float>((kernelContext_3->instances_0[o_0 + 11U]))));
    return x_0;
}


#line 40
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_4)
{

#line 40
    uint _S21 = 3U * v_1;

#line 40
    return float3(kernelContext_4->positions_0[_S21], kernelContext_4->positions_0[_S21 + 1U], kernelContext_4->positions_0[_S21 + 2U]);
}


#line 57
float3 xformPoint_0(const InstXform_0 thread* x_1, float3 v_2)
{
    return float3(dot(x_1->r0_0.xyz, v_2) + x_1->r0_0.w, dot(x_1->r1_0.xyz, v_2) + x_1->r1_0.w, dot(x_1->r2_0.xyz, v_2) + x_1->r2_0.w);
}


#line 41
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_5)
{

#line 41
    uint _S22 = 3U * v_3;

#line 41
    return float3(kernelContext_5->vnormals_0[_S22], kernelContext_5->vnormals_0[_S22 + 1U], kernelContext_5->vnormals_0[_S22 + 2U]);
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
    float3 _S23 = n_3 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_0, _S23), 0.0f))  * _S23;
}

float3 shadingPointOffset_0(float3 p_1, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S24 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S25 = float3(b1_0) ;

#line 20
    float3 _S26 = float3(b2_0) ;

#line 20
    float s_0;



    if((dot(_S24 * n0_0 + _S25 * n1_0 + _S26 * n2_0, ng_0)) < 0.0f)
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
    return p_1 + _S24 * terminatorLift_0(p_1 - p0_0, float3(s_0)  * n0_0) + _S25 * terminatorLift_0(p_1 - p1_0, float3(s_0)  * n1_0) + _S26 * terminatorLift_0(p_1 - p2_0, float3(s_0)  * n2_0);
}


#line 42 "shaders/aerion/rc_world_trace.slang"
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_6)
{

#line 42
    return kernelContext_6->lights_0[kernelContext_6->params_0[5U] * 20U + 5888U + 2U * inst_1];
}


#line 187
float iesFactor_0(uint po_0, float3 d_1, KernelContext_0 thread* kernelContext_7)
{

    float _S27 = d_1.x;

#line 190
    float _S28 = d_1.y;

#line 190
    float _S29 = d_1.z;


    float theta_0 = acos(clamp(- ((as_type<float>((kernelContext_7->lights_0[po_0 + 6U]))) * _S27 + (as_type<float>((kernelContext_7->lights_0[po_0 + 7U]))) * _S28 + (as_type<float>((kernelContext_7->lights_0[po_0 + 8U]))) * _S29), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((kernelContext_7->lights_0[po_0 + 3U]))) * _S27 + (as_type<float>((kernelContext_7->lights_0[po_0 + 4U]))) * _S28 + (as_type<float>((kernelContext_7->lights_0[po_0 + 5U]))) * _S29, (as_type<float>((kernelContext_7->lights_0[po_0]))) * _S27 + (as_type<float>((kernelContext_7->lights_0[po_0 + 1U]))) * _S28 + (as_type<float>((kernelContext_7->lights_0[po_0 + 2U]))) * _S29) * 57.2957763671875f;

#line 194
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 195
        phi_1 = phi_0 + 360.0f;

#line 195
    }
    else
    {

#line 195
        phi_1 = phi_0;

#line 195
    }

    uint _S30 = min(uint(theta_0), 179U);
    uint _S31 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S30);

    uint t_1 = po_0 + 9U;
    uint _S32 = t_1 + _S31 * 181U + _S30;
    uint _S33 = t_1 + (_S31 + 1U) * 181U + _S30;
    return mix(mix((as_type<float>((kernelContext_7->lights_0[_S32]))), (as_type<float>((kernelContext_7->lights_0[_S32 + 1U]))), ft_0), mix((as_type<float>((kernelContext_7->lights_0[_S33]))), (as_type<float>((kernelContext_7->lights_0[_S33 + 1U]))), ft_0), phi_1 - float(_S31));
}


#line 39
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


#line 229 "shaders/aerion/rc_world_trace.slang"
float shadowSimple_0(float3 org_0, float3 dir_1, float maxT_0, KernelContext_0 thread* kernelContext_8)
{

#line 229
    float tMin_0;

    if(kernelContext_8->params_0[9U] == 0U)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = org_0;
        (&ray_0)->Direction_0 = dir_1;
        (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
        (&ray_0)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_8->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        bool _S34 = ((&q_0)->next());
        uint _S35 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 241
        if(_S35 == 1U)
        {

#line 241
            tMin_0 = 0.0f;

#line 241
        }
        else
        {

#line 241
            tMin_0 = 1.0f;

#line 241
        }

#line 241
        return tMin_0;
    }

#line 241
    tMin_0 = 9.9999997473787516e-05f;

#line 241
    uint step_0 = 0U;

#line 241
    float trans_0 = 1.0f;



    for(;;)
    {

#line 245
        if(step_0 < 6U)
        {
        }
        else
        {

#line 245
            break;
        }

#line 245
        bool _S36;

        if(tMin_0 >= maxT_0)
        {

#line 247
            _S36 = true;

#line 247
        }
        else
        {

#line 247
            _S36 = trans_0 < 0.019999999552965164f;

#line 247
        }

#line 247
        if(_S36)
        {

#line 248
            break;
        }

#line 249
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = org_0;
        (&ray_1)->Direction_0 = dir_1;
        (&ray_1)->TMin_0 = tMin_0;
        (&ray_1)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_8->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S37 = ((&q_1)->next());
        uint _S38 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 257
        if(_S38 != 1U)
        {

#line 258
            break;
        }

#line 259
        uint _S39 = ((&q_1)->get_committed_instance_id());

#line 259
        uint _S40 = ((&q_1)->get_committed_primitive_id());

#line 259
        float2 _S41 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 259
        float _S42 = opacityAt_0(_S39, _S40, _S41, kernelContext_8);
        if(_S42 >= 0.99000000953674316f)
        {

#line 261
            return 0.0f;
        }

#line 262
        float trans_1 = trans_0 * (1.0f - _S42);
        float _S43 = ((&q_1)->get_committed_distance());

#line 263
        float _S44 = _S43 + 0.0010000000474974513f;

#line 245
        uint _S45 = step_0 + 1U;

#line 245
        tMin_0 = _S44;

#line 245
        step_0 = _S45;

#line 245
        trans_0 = trans_1;

#line 245
    }

#line 265
    return trans_0;
}


#line 131
uint sampleAlias_0(uint count_0, float u_0, KernelContext_0 thread* kernelContext_9)
{
    float s_1 = u_0 * float(count_0);
    uint _S46 = min(uint(s_1), count_0 - 1U);

    uint base_0 = 2U * _S46;

#line 136
    uint _S47;
    if((s_1 - float(_S46)) < (kernelContext_9->emitCdf_0)[base_0])
    {

#line 137
        _S47 = _S46;

#line 137
    }
    else
    {

#line 137
        _S47 = (as_type<uint>((kernelContext_9->emitCdf_0[base_0 + 1U])));

#line 137
    }

#line 137
    return _S47;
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
    float t_2 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_2 * t_2 * (3.0f - 2.0f * t_2) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 140
uint hashCell_0(float3 pos_0, float3 n_4, float3 camOrg_0, float baseCell_0, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_0 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S48 = int3(floor(pos_0 / float3(max(baseCell_0 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_4);
    float _S49 = an_0.x;

#line 148
    float _S50 = an_0.y;

#line 148
    bool _S51;

#line 148
    if(_S49 >= _S50)
    {

#line 148
        _S51 = _S49 >= (an_0.z);

#line 148
    }
    else
    {

#line 148
        _S51 = false;

#line 148
    }

#line 148
    uint nq_0;

#line 148
    if(_S51)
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
        if(_S50 >= (an_0.z))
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


    uint _S52 = (as_type<uint>((_S48.x)));

#line 151
    uint _S53 = (as_type<uint>((_S48.y)));

#line 151
    uint _S54 = (as_type<uint>((_S48.z)));

#line 151
    uint h1_0 = rcPcg_0(((((_S52 * 73856093U) ^ (_S53 * 19349663U)) ^ (_S54 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S52 * 2246822519U + _S53 * 3266489917U + _S54 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}


#line 447 "shaders/include/rc_common.slang"
float3 rcEvalSharcDirectional_0(float3 radL0_0, float4 dirL1_0, float3 queryDir_0)
{
    if((dirL1_0.w) <= 0.05000000074505806f)
    {

#line 450
        return radL0_0;
    }

#line 451
    float3 _S55 = dirL1_0.xyz;

#line 451
    float dLen_0 = length(_S55);
    if(dLen_0 <= 9.9999997473787516e-05f)
    {

#line 453
        return radL0_0;
    }

    return radL0_0 * float3(clamp(1.0f + 0.30000001192092896f * saturate(dLen_0) * dot(_S55 / float3(dLen_0) , queryDir_0), 0.64999997615814209f, 1.3500000238418579f)) ;
}


#line 159 "shaders/aerion/rc_world_trace.slang"
bool sharcQueryDirectional_0(float3 pos_1, float3 n_5, float3 viewDir_0, float3 camOrg_1, float baseCell_1, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_10)
{
    thread uint sig_1;
    uint _S56 = hashCell_0(pos_1, n_5, camOrg_1, baseCell_1, &sig_1);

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
        uint idx_0 = (_S56 + probe_0) & 262143U;
        uint k_0 = kernelContext_10->hashKeys_0[idx_0];
        if(k_0 == sig_1)
        {
            uint _S57 = 4U * idx_0;

#line 169
            uint _S58 = _S57 + 3U;
            if(kernelContext_10->hashRadiance_0[_S58] > 0.05000000074505806f)
            {
                uint _S59 = _S57 + 1U;

#line 172
                uint _S60 = _S57 + 2U;

                *outRad_0 = rcEvalSharcDirectional_0(float3(kernelContext_10->hashRadiance_0[_S57], kernelContext_10->hashRadiance_0[_S59], kernelContext_10->hashRadiance_0[_S60]), float4(kernelContext_10->sharcDir_0[_S57], kernelContext_10->sharcDir_0[_S59], kernelContext_10->sharcDir_0[_S60], kernelContext_10->sharcDir_0[_S58]), viewDir_0);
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


#line 268
float3 clampFirefly_0(float3 c_1, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 271
        return c_1;
    }

#line 272
    float l_1 = lum_0(c_1);

#line 272
    float3 _S61;
    if(l_1 > maxRad_0)
    {

#line 273
        _S61 = c_1 * float3((maxRad_0 / l_1)) ;

#line 273
    }
    else
    {

#line 273
        _S61 = c_1;

#line 273
    }

#line 273
    return _S61;
}


#line 333 "shaders/include/rc_common.slang"
uint rcWrcPackMeta_0(uint cascade_1, uint lastFrame_0, uint sampleCount_0)
{
    return ((cascade_1 & 7U) | ((lastFrame_0 & 8191U) << 3U)) | (((min(sampleCount_0, 65535U)) & 65535U) << 16U);
}


#line 278 "shaders/aerion/rc_world_trace.slang"
[[kernel]] void rc_world_trace(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* wrcUpdateQueue_1 [[buffer(14)]], uint device* wrcProbeMeta_1 [[buffer(15)]], uint device* wrcParams_1 [[buffer(13)]], uint device* params_1 [[buffer(12)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(11)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashKeys_1 [[buffer(16)]], float device* hashRadiance_1 [[buffer(17)]], float device* sharcDir_1 [[buffer(18)]], texture2d<float, access::read_write> wrcProbeAtlas_1 [[texture(0)]])
{

#line 278
    thread KernelContext_0 kernelContext_11;

#line 278
    (&kernelContext_11)->wrcUpdateQueue_0 = wrcUpdateQueue_1;

#line 278
    (&kernelContext_11)->wrcProbeMeta_0 = wrcProbeMeta_1;

#line 278
    (&kernelContext_11)->wrcParams_0 = wrcParams_1;

#line 278
    (&kernelContext_11)->params_0 = params_1;

#line 278
    (&kernelContext_11)->scene_0 = scene_1;

#line 278
    (&kernelContext_11)->instances_0 = instances_1;

#line 278
    (&kernelContext_11)->materials_0 = materials_1;

#line 278
    (&kernelContext_11)->indices_0 = indices_1;

#line 278
    (&kernelContext_11)->uvs_0 = uvs_1;

#line 278
    (&kernelContext_11)->texHeap_0 = texHeap_1;

#line 278
    (&kernelContext_11)->envPixels_0 = envPixels_1;

#line 278
    (&kernelContext_11)->positions_0 = positions_1;

#line 278
    (&kernelContext_11)->vnormals_0 = vnormals_1;

#line 278
    (&kernelContext_11)->lights_0 = lights_1;

#line 278
    (&kernelContext_11)->emitCdf_0 = emitCdf_1;

#line 278
    (&kernelContext_11)->emitters_0 = emitters_1;

#line 278
    (&kernelContext_11)->hashKeys_0 = hashKeys_1;

#line 278
    (&kernelContext_11)->hashRadiance_0 = hashRadiance_1;

#line 278
    (&kernelContext_11)->sharcDir_0 = sharcDir_1;

#line 278
    (&kernelContext_11)->wrcProbeAtlas_0 = wrcProbeAtlas_1;


    uint _S62 = gid_0.x;

#line 281
    if(_S62 >= (min(wrcUpdateQueue_1[0U], 4096U)))
    {

#line 282
        return;
    }
    uint slot_0 = (&kernelContext_11)->wrcUpdateQueue_0[4U + _S62];
    if(slot_0 >= 4096U)
    {

#line 286
        return;
    }
    uint mo_0 = slot_0 * 4U;

    uint _S63 = mo_0 + 3U;

#line 290
    uint device* _S64 = (&kernelContext_11)->wrcProbeMeta_0+_S63;
    uint cascade_2 = rcWrcMetaCascade_0(*_S64);
    uint lastFrame_1 = rcWrcMetaLastFrame_0(*_S64);
    uint sampleCount_1 = rcWrcMetaSampleCount_0(*_S64);


    uint frameIdx_0 = (&kernelContext_11)->wrcParams_0[2U];
    float maxRad_1 = (as_type<float>(((&kernelContext_11)->wrcParams_0[7U])));
    float cs_0 = rcWrcCellSize_0((as_type<float>(((&kernelContext_11)->wrcParams_0[0U]))), cascade_2);
    float3 probePos_0 = rcWrcCellCenter_0(int3((as_type<int>((*((&kernelContext_11)->wrcProbeMeta_0+mo_0)))), (as_type<int>((*((&kernelContext_11)->wrcProbeMeta_0+(mo_0 + 1U))))), (as_type<int>((*((&kernelContext_11)->wrcProbeMeta_0+(mo_0 + 2U)))))), cs_0);

    uint2 _S65 = ltid_0.xy;

#line 301
    uint2 atlasCoord_0 = rcWrcAtlasOrigin_0(slot_0) + _S65;
    uint tid_0 = ltid_0.y * 8U + ltid_0.x;


    float3 dir_2 = rcOctDecode_0((float2(_S65) + mix(float2(0.15000000596046448f) , float2(0.85000002384185791f) , rcBlueNoise2_0(atlasCoord_0, frameIdx_0, 6U))) * float2(0.125f) );

#line 305
    bool hasEnv_0;

    if((&kernelContext_11)->params_0[7U] > 0U)
    {

#line 307
        hasEnv_0 = (&kernelContext_11)->params_0[8U] > 0U;

#line 307
    }
    else
    {

#line 307
        hasEnv_0 = false;

#line 307
    }

#line 307
    float _S66 = pf_0(14U, &kernelContext_11);

#line 307
    float _S67 = pf_0(15U, &kernelContext_11);

#line 307
    float _S68 = pf_0(16U, &kernelContext_11);
    float3 sky_0 = float3(_S66, _S67, _S68);
    bool useCache_0 = ((&kernelContext_11)->params_0[52U] & 4U) != 0U;

#line 309
    float _S69 = pf_0(53U, &kernelContext_11);
    float _S70 = max(_S69, 0.05000000074505806f);

#line 310
    float _S71 = pf_0(24U, &kernelContext_11);

#line 310
    float _S72 = pf_0(28U, &kernelContext_11);

#line 310
    float _S73 = pf_0(32U, &kernelContext_11);
    float3 camOrg_2 = float3(_S71, _S72, _S73);
    uint seed_1 = slot_0 * 1973U + tid_0 * 97U + frameIdx_0 * 9277U + 41357U;

#line 319
    float2 _S74 = float2(0.0f) ;

#line 319
    bool hitFound_0;

#line 319
    float alpha_0;

#line 319
    float hitT_0;

#line 319
    uint rSeed_0;

#line 319
    uint instIdx_1;

#line 319
    uint prim_1;

#line 319
    float2 bary_1;


    if((&kernelContext_11)->params_0[9U] == 0U)
    {
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = probePos_0;
        (&ray_2)->Direction_0 = dir_2;
        (&ray_2)->TMin_0 = max(cs_0 * 0.15000000596046448f, 0.019999999552965164f);
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, ((&kernelContext_11)->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S75 = ((&q_2)->next());
        uint _S76 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 332
        bool _S77 = _S76 == 1U;

#line 332
        if(_S77)
        {

            uint _S78 = ((&q_2)->get_committed_instance_id());
            uint _S79 = ((&q_2)->get_committed_primitive_id());
            float2 _S80 = ((&q_2)->get_committed_triangle_barycentric_coord());
            float _S81 = ((&q_2)->get_committed_distance());

#line 338
            instIdx_1 = _S78;

#line 338
            prim_1 = _S79;

#line 338
            bary_1 = _S80;

#line 338
            hitT_0 = _S81;

#line 332
        }
        else
        {

#line 332
            instIdx_1 = 0U;

#line 332
            prim_1 = 0U;

#line 332
            bary_1 = _S74;

#line 332
            hitT_0 = 1.0e+05f;

#line 332
        }

#line 332
        hitFound_0 = _S77;

#line 322
    }
    else
    {

#line 322
        alpha_0 = max(cs_0 * 0.15000000596046448f, 0.019999999552965164f);

#line 322
        rSeed_0 = 0U;

#line 344
        for(;;)
        {

#line 344
            if(rSeed_0 < 6U)
            {
            }
            else
            {

#line 344
                hitFound_0 = false;

#line 344
                instIdx_1 = 0U;

#line 344
                prim_1 = 0U;

#line 344
                bary_1 = _S74;

#line 344
                hitT_0 = 1.0e+05f;

#line 344
                break;
            }
            thread RayDesc_0 ray_3;
            (&ray_3)->Origin_0 = probePos_0;
            (&ray_3)->Direction_0 = dir_2;
            (&ray_3)->TMin_0 = alpha_0;
            (&ray_3)->TMax_0 = 1.00000001504746622e+30f;
            thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
            (&q_3)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, ((&kernelContext_11)->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
            bool _S82 = ((&q_3)->next());
            uint _S83 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 354
            if(_S83 != 1U)
            {

#line 354
                hitFound_0 = false;

#line 354
                instIdx_1 = 0U;

#line 354
                prim_1 = 0U;

#line 354
                bary_1 = _S74;

#line 354
                hitT_0 = 1.0e+05f;
                break;
            }

#line 356
            uint cInst_0 = ((&q_3)->get_committed_instance_id());
            uint cPrim_0 = ((&q_3)->get_committed_primitive_id());
            float2 cBary_0 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 358
            float _S84 = opacityAt_0(cInst_0, cPrim_0, cBary_0, &kernelContext_11);

            if(_S84 >= 0.99000000953674316f)
            {

#line 360
                hitFound_0 = true;

#line 360
            }
            else
            {

#line 360
                if(_S84 > 0.05000000074505806f)
                {

#line 360
                    hitFound_0 = (hash01_0(seed_1 + 101U + rSeed_0 * 31U)) < _S84;

#line 360
                }
                else
                {

#line 360
                    hitFound_0 = false;

#line 360
                }

#line 360
            }

#line 360
            if(hitFound_0)
            {

#line 366
                float _S85 = ((&q_3)->get_committed_distance());

#line 366
                hitFound_0 = true;

#line 366
                instIdx_1 = cInst_0;

#line 366
                prim_1 = cPrim_0;

#line 366
                bary_1 = cBary_0;

#line 366
                hitT_0 = _S85;
                break;
            }
            float _S86 = ((&q_3)->get_committed_distance());

#line 369
            float _S87 = _S86 + 0.0010000000474974513f;

#line 344
            uint _S88 = rSeed_0 + 1U;

#line 344
            alpha_0 = _S87;

#line 344
            rSeed_0 = _S88;

#line 344
        }

#line 322
    }

#line 322
    float3 rad_0;

#line 374
    if(!hitFound_0)
    {
        if(hasEnv_0)
        {

#line 376
            float3 _S89 = envRadiance_0(dir_2, &kernelContext_11);

#line 376
            rad_0 = _S89;

#line 376
        }
        else
        {

#line 376
            rad_0 = sky_0;

#line 376
        }

#line 374
    }
    else
    {



        uint inst_2 = instIdx_1 * 16U;
        uint vo_1 = (&kernelContext_11)->instances_0[inst_2];
        uint tri_1 = (&kernelContext_11)->instances_0[inst_2 + 1U] + 3U * prim_1;
        uint mi_1 = (&kernelContext_11)->instances_0[inst_2 + 2U] * 44U;
        uint i0_0 = (&kernelContext_11)->indices_0[tri_1] + vo_1;
        uint i1_0 = (&kernelContext_11)->indices_0[tri_1 + 1U] + vo_1;
        uint i2_0 = (&kernelContext_11)->indices_0[tri_1 + 2U] + vo_1;

#line 386
        InstXform_0 _S90 = loadInstXform_0(inst_2 + 4U, &kernelContext_11);

#line 386
        float3 _S91 = vertexPos_0(i0_0, &kernelContext_11);

#line 386
        thread InstXform_0 _S92 = _S90;

#line 386
        float3 _S93 = xformPoint_0(&_S92, _S91);

#line 386
        float3 _S94 = vertexPos_0(i1_0, &kernelContext_11);

#line 386
        thread InstXform_0 _S95 = _S90;

#line 386
        float3 _S96 = xformPoint_0(&_S95, _S94);

#line 386
        float3 _S97 = vertexPos_0(i2_0, &kernelContext_11);

#line 386
        thread InstXform_0 _S98 = _S90;

#line 386
        float3 _S99 = xformPoint_0(&_S98, _S97);

#line 391
        float b1_1 = bary_1.x;
        float b2_1 = bary_1.y;
        float b0_0 = 1.0f - b1_1 - b2_1;

#line 393
        float3 _S100 = float3(b0_0) ;

#line 393
        float3 _S101 = float3(b1_1) ;

#line 393
        float3 _S102 = float3(b2_1) ;
        float3 hitP_0 = _S100 * _S93 + _S101 * _S96 + _S102 * _S99;

        float3 ng_1 = normalize(cross(_S96 - _S93, _S99 - _S93));
        bool outside_0 = (dot(ng_1, dir_2)) <= 0.0f;
        if(outside_0)
        {

#line 398
            rad_0 = ng_1;

#line 398
        }
        else
        {

#line 398
            rad_0 = - ng_1;

#line 398
        }

#line 398
        float3 _S103 = vertexNormal_0(i0_0, &kernelContext_11);

#line 398
        float3 _S104 = vertexNormal_0(i1_0, &kernelContext_11);

#line 398
        float3 _S105 = vertexNormal_0(i2_0, &kernelContext_11);

#line 403
        float3 nsObj_0 = _S100 * _S103 + _S101 * _S104 + _S102 * _S105;

#line 403
        float3 hitN_0;

#line 403
        float3 hitP_1;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 404
            thread InstXform_0 _S106 = _S90;

#line 404
            NormalXform_0 _S107 = makeNormalXform_0(&_S106);

#line 404
            thread NormalXform_0 _S108 = _S107;

#line 404
            float3 _S109 = xformNormal_0(&_S108, _S103);

#line 404
            thread NormalXform_0 _S110 = _S107;

#line 404
            float3 _S111 = xformNormal_0(&_S110, _S104);

#line 404
            thread NormalXform_0 _S112 = _S107;

#line 404
            float3 _S113 = xformNormal_0(&_S112, _S105);

#line 410
            float3 ns_0 = normalize(_S100 * _S109 + _S101 * _S111 + _S102 * _S113);
            if((dot(ns_0, ng_1)) < 0.0f)
            {

#line 411
                hitN_0 = - ns_0;

#line 411
            }
            else
            {

#line 411
                hitN_0 = ns_0;

#line 411
            }
            if(outside_0)
            {
            }
            else
            {

#line 412
                hitN_0 = - hitN_0;

#line 412
            }
            if(outside_0)
            {

#line 413
                hitP_1 = shadingPointOffset_0(hitP_0, _S93, _S96, _S99, _S109, _S111, _S113, b1_1, b2_1, rad_0);

#line 413
            }
            else
            {

#line 413
                hitP_1 = hitP_0;

#line 413
            }

#line 404
        }
        else
        {

#line 404
            hitP_1 = hitP_0;

#line 404
            hitN_0 = rad_0;

#line 404
        }

#line 417
        float3 hitAlb_0 = float3((&kernelContext_11)->materials_0[mi_1], (&kernelContext_11)->materials_0[mi_1 + 1U], (&kernelContext_11)->materials_0[mi_1 + 2U]);
        float hitMetal_0 = (&kernelContext_11)->materials_0[mi_1 + 6U];
        uint texBase_0 = uint((&kernelContext_11)->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint((&kernelContext_11)->materials_0[mi_1 + 11U]);
        uint matFlags_0 = (as_type<uint>(((&kernelContext_11)->materials_0[mi_1 + 35U])));

#line 421
        float3 hitAlb_1;
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S114 = 8U * i0_0;
            uint _S115 = 8U * i1_0;
            uint _S116 = 8U * i2_0;

#line 426
            hitAlb_1 = hitAlb_0 * (_S100 * float3((&kernelContext_11)->uvs_0[_S114 + 4U], (&kernelContext_11)->uvs_0[_S114 + 5U], (&kernelContext_11)->uvs_0[_S114 + 6U]) + _S101 * float3((&kernelContext_11)->uvs_0[_S115 + 4U], (&kernelContext_11)->uvs_0[_S115 + 5U], (&kernelContext_11)->uvs_0[_S115 + 6U]) + _S102 * float3((&kernelContext_11)->uvs_0[_S116 + 4U], (&kernelContext_11)->uvs_0[_S116 + 5U], (&kernelContext_11)->uvs_0[_S116 + 6U]));

#line 422
        }
        else
        {

#line 422
            hitAlb_1 = hitAlb_0;

#line 422
        }

#line 429
        bool _S117 = texBase_0 > 0U;

#line 429
        if(_S117)
        {

#line 429
            hasEnv_0 = true;

#line 429
        }
        else
        {

#line 429
            hasEnv_0 = texMR_0 > 0U;

#line 429
        }

#line 429
        if(hasEnv_0)
        {
            uint _S118 = 8U * i0_0;

#line 431
            float2 _S119 = float2(b0_0) ;
            uint _S120 = 8U * i1_0;

#line 432
            float2 _S121 = float2(b1_1) ;
            uint _S122 = 8U * i2_0;

#line 433
            float2 _S123 = float2(b2_1) ;

#line 433
            float2 uv_2 = _S119 * float2((&kernelContext_11)->uvs_0[_S118], (&kernelContext_11)->uvs_0[_S118 + 1U]) + _S121 * float2((&kernelContext_11)->uvs_0[_S120], (&kernelContext_11)->uvs_0[_S120 + 1U]) + _S123 * float2((&kernelContext_11)->uvs_0[_S122], (&kernelContext_11)->uvs_0[_S122 + 1U]);
            if(_S117)
            {

#line 434
                float2 baseUv_0;


                if((matFlags_0 & 2U) != 0U)
                {

#line 437
                    baseUv_0 = _S119 * float2((&kernelContext_11)->uvs_0[_S118 + 2U], (&kernelContext_11)->uvs_0[_S118 + 3U]) + _S121 * float2((&kernelContext_11)->uvs_0[_S120 + 2U], (&kernelContext_11)->uvs_0[_S120 + 3U]) + _S123 * float2((&kernelContext_11)->uvs_0[_S122 + 2U], (&kernelContext_11)->uvs_0[_S122 + 3U]);

#line 437
                }
                else
                {

#line 437
                    baseUv_0 = uv_2;

#line 437
                }

#line 437
                hitAlb_1 = hitAlb_1 * (((&(&kernelContext_11)->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample(((&kernelContext_11)->texHeap_0->linearSampler_0), (baseUv_0), level((3.0f)))).xyz;

#line 434
            }

#line 447
            if(texMR_0 > 0U)
            {

#line 447
                alpha_0 = hitMetal_0 * (((&(&kernelContext_11)->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample(((&kernelContext_11)->texHeap_0->linearSampler_0), (uv_2), level((3.0f)))).z;

#line 447
            }
            else
            {

#line 447
                alpha_0 = hitMetal_0;

#line 447
            }

#line 429
        }
        else
        {

#line 429
            alpha_0 = hitMetal_0;

#line 429
        }

#line 456
        float3 directIrr_0 = float3(0.0f) ;
        float3 shOrg_0 = hitP_1 + rad_0 * float3(9.9999997473787516e-05f) ;

#line 457
        uint _S124 = recvMask_0(instIdx_1, &kernelContext_11);

        uint lightCount_0 = (&kernelContext_11)->params_0[5U];

#line 459
        float selPdf_0;

#line 459
        uint ei_0;

#line 459
        uint lo_0;

#line 459
        float3 directIrr_1;

#line 459
        float3 selContrib_0;

#line 459
        float3 wi_0;

#line 459
        float3 directIrr_2;
        if(lightCount_0 > 8U)
        {

            uint _S125 = min(lightCount_0, 8U);


            float3 _S126 = float3(0.0f, 1.0f, 0.0f);

#line 466
            rSeed_0 = seed_1 ^ 2654435769U;

#line 466
            selPdf_0 = 0.0f;

#line 466
            directIrr_1 = _S126;

#line 466
            float selDist_0 = 0.0f;

#line 466
            selContrib_0 = directIrr_0;

#line 466
            ei_0 = 0U;

#line 466
            float wSum_0 = 0.0f;


            for(;;)
            {

#line 469
                if(ei_0 < _S125)
                {
                }
                else
                {

#line 469
                    break;
                }
                uint rSeed_1 = rcPcg_0(rSeed_0 + ei_0 * 7919U);
                uint li_0 = rSeed_1 % lightCount_0;
                uint o_1 = li_0 * 20U;
                uint kind_0 = (&kernelContext_11)->lights_0[o_1];
                if(kind_0 == 3U)
                {

#line 475
                    hasEnv_0 = true;

#line 475
                }
                else
                {

#line 475
                    hasEnv_0 = ((&kernelContext_11)->lights_0[o_1 + 14U] & _S124) == 0U;

#line 475
                }

#line 475
                float selPHat_0;

#line 475
                float selDist_1;

#line 475
                float3 selWi_0;

#line 475
                float3 selContrib_1;

#line 475
                if(hasEnv_0)
                {

#line 475
                    rSeed_0 = rSeed_1;

#line 475
                    selPHat_0 = selPdf_0;

#line 475
                    selWi_0 = directIrr_1;

#line 475
                    selDist_1 = selDist_0;

#line 475
                    selContrib_1 = selContrib_0;

#line 469
                    uint _S127 = ei_0 + 1U;

#line 469
                    selPdf_0 = selPHat_0;

#line 469
                    directIrr_1 = selWi_0;

#line 469
                    selDist_0 = selDist_1;

#line 469
                    selContrib_0 = selContrib_1;

#line 469
                    ei_0 = _S127;

#line 469
                    continue;
                }

#line 477
                float3 col_0 = float3((as_type<float>(((&kernelContext_11)->lights_0[o_1 + 1U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 2U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 3U])))) * float3((as_type<float>(((&kernelContext_11)->lights_0[o_1 + 4U])))) ;
                float3 vec_0 = float3((as_type<float>(((&kernelContext_11)->lights_0[o_1 + 5U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 6U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 7U]))));

#line 478
                float dist_0;



                if(kind_0 == 1U)
                {

#line 482
                    wi_0 = - normalize(vec_0);

#line 482
                    dist_0 = 1.00000001504746622e+30f;

#line 482
                    directIrr_2 = col_0;

#line 482
                }
                else
                {

#line 490
                    float3 toL_0 = vec_0 - hitP_1;
                    float _S128 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
                    float dist_1 = sqrt(_S128);
                    float3 wi_1 = toL_0 / float3(dist_1) ;
                    float3 liRad_0 = col_0 / float3(_S128) ;
                    uint _S129 = o_1 + 15U;

#line 495
                    if((&kernelContext_11)->lights_0[_S129] != 0U)
                    {

#line 495
                        float _S130 = iesFactor_0((&kernelContext_11)->lights_0[_S129] - 1U, - wi_1, &kernelContext_11);

#line 495
                        wi_0 = liRad_0 * float3(_S130) ;

#line 495
                    }
                    else
                    {

#line 495
                        wi_0 = liRad_0;

#line 495
                    }

                    if(kind_0 == 2U)
                    {

                        float att_0 = saturate(dot(float3((as_type<float>(((&kernelContext_11)->lights_0[o_1 + 8U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 9U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 10U])))), - wi_1) * (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 11U]))) + (as_type<float>(((&kernelContext_11)->lights_0[o_1 + 12U]))));

#line 500
                        directIrr_2 = wi_0 * float3((att_0 * att_0)) ;

#line 497
                    }
                    else
                    {

#line 497
                        directIrr_2 = wi_0;

#line 497
                    }

#line 497
                    wi_0 = wi_1;

#line 497
                    dist_0 = dist_1;

#line 482
                }

#line 504
                float c_2 = dot(hitN_0, wi_0);

#line 504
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

#line 513
                        hitFound_0 = (uSel_0 * wSum_2) < wCand_0;

#line 513
                    }
                    else
                    {

#line 513
                        hitFound_0 = false;

#line 513
                    }

#line 513
                    if(hitFound_0)
                    {

#line 513
                        selPHat_0 = pHat_0;

#line 513
                        selWi_0 = wi_0;

#line 513
                        selDist_1 = dist_0;

#line 513
                        selContrib_1 = contrib_0;

#line 513
                    }
                    else
                    {

#line 513
                        selPHat_0 = selPdf_0;

#line 513
                        selWi_0 = directIrr_1;

#line 513
                        selDist_1 = selDist_0;

#line 513
                        selContrib_1 = selContrib_0;

#line 513
                    }

#line 513
                    lo_0 = rSeed_2;

#line 513
                    wSum_1 = wSum_2;

#line 505
                }
                else
                {

#line 505
                    lo_0 = rSeed_1;

#line 505
                    selPHat_0 = selPdf_0;

#line 505
                    selWi_0 = directIrr_1;

#line 505
                    selDist_1 = selDist_0;

#line 505
                    selContrib_1 = selContrib_0;

#line 505
                    wSum_1 = wSum_0;

#line 505
                }

#line 505
                rSeed_0 = lo_0;

#line 505
                wSum_0 = wSum_1;

#line 469
                uint _S127 = ei_0 + 1U;

#line 469
                selPdf_0 = selPHat_0;

#line 469
                directIrr_1 = selWi_0;

#line 469
                selDist_0 = selDist_1;

#line 469
                selContrib_0 = selContrib_1;

#line 469
                ei_0 = _S127;

#line 469
            }

#line 522
            if(selPdf_0 > 1.00000001168609742e-07f)
            {

#line 522
                hasEnv_0 = wSum_0 > 0.0f;

#line 522
            }
            else
            {

#line 522
                hasEnv_0 = false;

#line 522
            }

#line 522
            if(hasEnv_0)
            {

#line 522
                float _S131 = shadowSimple_0(shOrg_0, directIrr_1, selDist_0 * 0.99900001287460327f, &kernelContext_11);


                if(_S131 > 0.0f)
                {

#line 525
                    directIrr_2 = selContrib_0 * float3((_S131 * wSum_0 / (float(_S125) * selPdf_0))) ;

#line 525
                }
                else
                {

#line 525
                    directIrr_2 = directIrr_0;

#line 525
                }

#line 522
            }
            else
            {

#line 522
                directIrr_2 = directIrr_0;

#line 522
            }

#line 460
        }
        else
        {

#line 460
            rSeed_0 = 0U;

#line 460
            directIrr_1 = directIrr_0;

#line 530
            for(;;)
            {

#line 530
                if(rSeed_0 < lightCount_0)
                {
                }
                else
                {

#line 530
                    break;
                }
                uint o_2 = rSeed_0 * 20U;
                uint kind_1 = (&kernelContext_11)->lights_0[o_2];
                if(kind_1 == 3U)
                {

#line 534
                    hasEnv_0 = true;

#line 534
                }
                else
                {

#line 534
                    hasEnv_0 = ((&kernelContext_11)->lights_0[o_2 + 14U] & _S124) == 0U;

#line 534
                }

#line 534
                if(hasEnv_0)
                {

#line 534
                    directIrr_2 = directIrr_1;
                    rSeed_0 = rSeed_0 + 1U;

#line 535
                    directIrr_1 = directIrr_2;

#line 530
                    continue;
                }

#line 536
                float3 col_1 = float3((as_type<float>(((&kernelContext_11)->lights_0[o_2 + 1U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 2U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 3U])))) * float3((as_type<float>(((&kernelContext_11)->lights_0[o_2 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_11)->lights_0[o_2 + 5U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 6U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 7U]))));



                if(kind_1 == 1U)
                {

#line 541
                    selContrib_0 = - normalize(vec_1);

#line 541
                    selPdf_0 = 1.00000001504746622e+30f;

#line 541
                    wi_0 = col_1;

#line 541
                }
                else
                {

#line 549
                    float3 toL_1 = vec_1 - hitP_1;
                    float _S132 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
                    float dist_2 = sqrt(_S132);
                    float3 wi_2 = toL_1 / float3(dist_2) ;
                    float3 liRad_1 = col_1 / float3(_S132) ;
                    uint _S133 = o_2 + 15U;

#line 554
                    if((&kernelContext_11)->lights_0[_S133] != 0U)
                    {

#line 554
                        float _S134 = iesFactor_0((&kernelContext_11)->lights_0[_S133] - 1U, - wi_2, &kernelContext_11);

#line 554
                        selContrib_0 = liRad_1 * float3(_S134) ;

#line 554
                    }
                    else
                    {

#line 554
                        selContrib_0 = liRad_1;

#line 554
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_11)->lights_0[o_2 + 8U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 9U]))), (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 10U])))), - wi_2) * (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 11U]))) + (as_type<float>(((&kernelContext_11)->lights_0[o_2 + 12U]))));

#line 559
                        wi_0 = selContrib_0 * float3((att_1 * att_1)) ;

#line 556
                    }
                    else
                    {

#line 556
                        wi_0 = selContrib_0;

#line 556
                    }

#line 556
                    selContrib_0 = wi_2;

#line 556
                    selPdf_0 = dist_2;

#line 541
                }

#line 563
                float c_3 = dot(hitN_0, selContrib_0);
                if(c_3 > 0.0f)
                {

#line 564
                    float _S135 = shadowSimple_0(shOrg_0, selContrib_0, selPdf_0 * 0.99900001287460327f, &kernelContext_11);


                    if(_S135 > 0.0f)
                    {

#line 567
                        directIrr_2 = directIrr_1 + wi_0 * float3((c_3 * _S135 / 3.1415927410125732f)) ;

#line 567
                    }
                    else
                    {

#line 567
                        directIrr_2 = directIrr_1;

#line 567
                    }

#line 564
                }
                else
                {

#line 564
                    directIrr_2 = directIrr_1;

#line 564
                }

#line 530
                rSeed_0 = rSeed_0 + 1U;

#line 530
                directIrr_1 = directIrr_2;

#line 530
            }

#line 530
            directIrr_2 = directIrr_1;

#line 460
        }

#line 572
        uint emitterCount_0 = (&kernelContext_11)->params_0[6U];
        if(emitterCount_0 > 0U)
        {
            bool _S136 = emitterCount_0 <= 4U;

#line 575
            if(_S136)
            {

#line 575
                rSeed_0 = emitterCount_0;

#line 575
            }
            else
            {

#line 575
                rSeed_0 = 1U;

#line 575
            }

#line 575
            ei_0 = 0U;
            for(;;)
            {

#line 576
                if(ei_0 < rSeed_0)
                {
                }
                else
                {

#line 576
                    break;
                }
                if(_S136)
                {

#line 578
                    lo_0 = ei_0;

#line 578
                }
                else
                {

#line 578
                    uint _S137 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), &kernelContext_11);

#line 578
                    lo_0 = _S137;

#line 578
                }
                uint e_0 = lo_0 * 16U;
                float3 a_0 = float3((&kernelContext_11)->emitters_0[e_0], (&kernelContext_11)->emitters_0[e_0 + 1U], (&kernelContext_11)->emitters_0[e_0 + 2U]);
                float3 b_0 = float3((&kernelContext_11)->emitters_0[e_0 + 3U], (&kernelContext_11)->emitters_0[e_0 + 4U], (&kernelContext_11)->emitters_0[e_0 + 5U]);
                float3 cTri_0 = float3((&kernelContext_11)->emitters_0[e_0 + 6U], (&kernelContext_11)->emitters_0[e_0 + 7U], (&kernelContext_11)->emitters_0[e_0 + 8U]);
                float3 le_0 = float3((&kernelContext_11)->emitters_0[e_0 + 9U], (&kernelContext_11)->emitters_0[e_0 + 10U], (&kernelContext_11)->emitters_0[e_0 + 11U]);
                float area_0 = (&kernelContext_11)->emitters_0[e_0 + 12U];
                if(_S136)
                {

#line 585
                    selPdf_0 = 1.0f;

#line 585
                }
                else
                {

#line 585
                    selPdf_0 = max((&kernelContext_11)->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 585
                }

                float su_0 = sqrt(hash01_0(seed_1 + 23U + ei_0 * 41U));
                float u2_0 = hash01_0(seed_1 + 37U + ei_0 * 53U);

                float3 toL_2 = a_0 * float3((1.0f - su_0))  + b_0 * float3((su_0 * (1.0f - u2_0)))  + cTri_0 * float3((su_0 * u2_0))  - hitP_1;
                float _S138 = max(dot(toL_2, toL_2), 9.99999997475242708e-07f);
                float dist_3 = sqrt(_S138);
                float3 wi_3 = toL_2 / float3(dist_3) ;
                float cosi_0 = dot(hitN_0, wi_3);
                float cosl_1 = abs(dot(normalize(cross(b_0 - a_0, cTri_0 - a_0)), wi_3));
                float sp_0 = areaSpreadFactor_0(cosl_1, (&kernelContext_11)->emitters_0[e_0 + 15U]);
                if(cosi_0 > 0.0f)
                {

#line 597
                    hasEnv_0 = cosl_1 > 9.9999997473787516e-06f;

#line 597
                }
                else
                {

#line 597
                    hasEnv_0 = false;

#line 597
                }

#line 597
                if(hasEnv_0)
                {

#line 597
                    hitFound_0 = sp_0 > 0.0f;

#line 597
                }
                else
                {

#line 597
                    hitFound_0 = false;

#line 597
                }

#line 597
                if(hitFound_0)
                {

#line 597
                    float _S139 = shadowSimple_0(shOrg_0, wi_3, dist_3 * 0.99900001287460327f, &kernelContext_11);


                    if(_S139 > 0.0f)
                    {

#line 600
                        directIrr_1 = directIrr_2 + le_0 * float3((_S139 * area_0 * cosi_0 * cosl_1 * sp_0 / (3.1415927410125732f * _S138 * selPdf_0))) ;

#line 600
                    }
                    else
                    {

#line 600
                        directIrr_1 = directIrr_2;

#line 600
                    }

#line 600
                    directIrr_2 = directIrr_1;

#line 597
                }

#line 576
                ei_0 = ei_0 + 1U;

#line 576
            }

#line 573
        }

#line 606
        thread float3 cachedInd_0 = directIrr_0;
        if(useCache_0)
        {

#line 607
            bool _S140 = sharcQueryDirectional_0(hitP_1, hitN_0, - dir_2, camOrg_2, _S70, &cachedInd_0, &kernelContext_11);

#line 607
        }

#line 607
        rad_0 = float3((1.0f - alpha_0))  * hitAlb_1 * (directIrr_2 + cachedInd_0);

#line 374
    }

#line 613
    float3 rad_1 = clampFirefly_0(max(rad_0, float3(0.0f) ), maxRad_1 * 2.0f);
    bool _S141 = sampleCount_1 == 0U;

#line 614
    float4 prevVal_0;

#line 614
    if(_S141)
    {

#line 614
        prevVal_0 = float4(rad_1, hitT_0);

#line 614
    }
    else
    {

#line 614
        float4 _S142 = (((&kernelContext_11)->wrcProbeAtlas_0).read(vec<uint,2>(((int2(atlasCoord_0))).xy)));

#line 614
        prevVal_0 = _S142;

#line 614
    }
    if(any(isnan(prevVal_0)))
    {

#line 615
        hasEnv_0 = true;

#line 615
    }
    else
    {

#line 615
        hasEnv_0 = any(isinf(prevVal_0));

#line 615
    }

#line 615
    if(hasEnv_0)
    {

#line 615
        prevVal_0 = float4(rad_1, hitT_0);

#line 615
    }

    if(_S141)
    {

#line 617
        alpha_0 = 1.0f;

#line 617
    }
    else
    {

#line 617
        alpha_0 = max(1.0f / float(sampleCount_1 + 1U), 0.15000000596046448f);

#line 617
    }


    (&kernelContext_11)->wrcProbeAtlas_0.write(float4(mix(prevVal_0.xyz, rad_1, float3(alpha_0) ), mix(prevVal_0.w, min(hitT_0, 65000.0f), alpha_0)),atlasCoord_0);

    if(tid_0 == 0U)
    {
        *((&kernelContext_11)->wrcProbeMeta_0+_S63) = rcWrcPackMeta_0(cascade_2, lastFrame_1, min(sampleCount_1 + 1U, 65535U));

#line 622
    }



    return;
}

