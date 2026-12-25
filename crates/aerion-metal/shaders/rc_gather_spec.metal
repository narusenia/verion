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
            

#line 17 "shaders/aerion/rc_gather_spec.slang"
constant bool fc_hasTranslucentCompiled_0 [[function_constant(0)]];
constant bool hasTranslucentCompiled_0 = is_function_constant_defined(fc_hasTranslucentCompiled_0) ? fc_hasTranslucentCompiled_0 : true;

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


#line 43 "shaders/aerion/rc_gather_spec.slang"
struct KernelContext_0
{
    uint device* rcSpecTileList_0;
    uint device* params_0;
    texture2d<uint, access::sample> curIds_0;
    texture2d<float, access::read_write> texSpecOut_0;
    float device* materials_0;
    uint device* rcParams_0;
    packed_float4 device* albedoDepth_0;
    texture2d<float, access::read_write> texIndirectOut_0;
    texture2d<float, access::sample> curGuide_0;
    uint device* lights_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* uvs_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* envPixels_0;
    float device* vnormals_0;
    float device* emitCdf_0;
    float device* emitters_0;
    uint device* hashKeys_0;
    float device* hashRadiance_0;
    uint device* hashAccum_0;
    float device* beautyOut_0;
    float device* lightingOut_0;
};


#line 46
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 46
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 181
float3 pixelRay_0(float2 px_0, uint w_0, uint h_0, float t_0, float aspect_0, bool isOrtho_0, float3 thread* org_0, float3 thread* camDir_0, KernelContext_0 thread* kernelContext_1)
{
    float _S1 = 2.0f * px_0.x / float(w_0) - 1.0f;

#line 183
    float _S2 = pf_0(17U, kernelContext_1);

#line 183
    float u_0 = (_S1 + _S2) * aspect_0 * t_0;
    float _S3 = 1.0f - 2.0f * px_0.y / float(h_0);

#line 184
    float _S4 = pf_0(18U, kernelContext_1);

#line 184
    float v_0 = (_S3 + _S4) * t_0;

#line 184
    float3 _S5;
    if(isOrtho_0)
    {

#line 185
        _S5 = float3(0.0f, 0.0f, -1.0f);

#line 185
    }
    else
    {

#line 185
        _S5 = normalize(float3(u_0, v_0, -1.0f));

#line 185
    }

#line 185
    *camDir_0 = _S5;
    if(isOrtho_0)
    {

#line 186
        _S5 = float3(u_0, v_0, 0.0f);

#line 186
    }
    else
    {

#line 186
        _S5 = float3(0.0f) ;

#line 186
    }
    thread float3 worldDir_0;

#line 187
    uint r_0 = 0U;
    for(;;)
    {

#line 188
        if(r_0 < 3U)
        {
        }
        else
        {

#line 188
            break;
        }
        uint o_0 = 21U + 4U * r_0;

#line 190
        uint _S6 = r_0;

#line 190
        float _S7 = pf_0(o_0, kernelContext_1);
        float _S8 = _S7 * (*camDir_0).x;

#line 191
        uint _S9 = o_0 + 1U;

#line 191
        float _S10 = pf_0(_S9, kernelContext_1);

#line 191
        float _S11 = _S8 + _S10 * (*camDir_0).y;

#line 191
        uint _S12 = o_0 + 2U;

#line 191
        float _S13 = pf_0(_S12, kernelContext_1);

#line 191
        worldDir_0[_S6] = _S11 + _S13 * (*camDir_0).z;

#line 191
        uint _S14 = r_0;

#line 191
        float _S15 = pf_0(o_0, kernelContext_1);
        float _S16 = _S15 * _S5.x;

#line 192
        float _S17 = pf_0(_S9, kernelContext_1);

#line 192
        float _S18 = _S16 + _S17 * _S5.y;

#line 192
        float _S19 = pf_0(_S12, kernelContext_1);

#line 192
        float _S20 = _S18 + _S19 * _S5.z;

#line 192
        float _S21 = pf_0(o_0 + 3U, kernelContext_1);

#line 192
        (*org_0)[_S14] = _S20 + _S21;

#line 188
        r_0 = r_0 + 1U;

#line 188
    }

#line 194
    return normalize(worldDir_0);
}


#line 123
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 127
        return 1.0f;
    }

#line 128
    float cost_0 = sqrt(max(1.0f - s2_0, 0.0f));
    float _S22 = eta_0 * cost_0;

#line 129
    float rs_0 = (cosi_0 - _S22) / (cosi_0 + _S22);
    float _S23 = eta_0 * cosi_0;

#line 130
    float rp_0 = (_S23 - cost_0) / (_S23 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 50
float albedoAt_0(uint i_1, KernelContext_0 thread* kernelContext_2)
{

#line 50
    return (as_type<float>((kernelContext_2->lights_0[kernelContext_2->params_0[5U] * 20U + i_1])));
}


#line 102
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_3)
{
    float x_0 = clamp(cosO_0, 0.0f, 1.0f) * 31.0f;
    float y_0 = clamp(sqrt(alpha_0), 0.0f, 1.0f) * 31.0f;
    uint _S24 = min(uint(x_0), 30U);
    uint _S25 = min(uint(y_0), 30U);
    float fx_0 = x_0 - float(_S24);
    float fy_0 = y_0 - float(_S25);
    uint o_1 = _S25 * 32U + _S24;

#line 110
    float _S26 = albedoAt_0(o_1, kernelContext_3);

#line 110
    float _S27 = albedoAt_0(o_1 + 1U, kernelContext_3);
    float a_0 = mix(_S26, _S27, fx_0);
    uint _S28 = o_1 + 32U;

#line 112
    float _S29 = albedoAt_0(_S28, kernelContext_3);

#line 112
    float _S30 = albedoAt_0(_S28 + 1U, kernelContext_3);
    return mix(a_0, mix(_S29, _S30, fx_0), fy_0);
}


#line 51
uint recvMask_0(uint inst_0, KernelContext_0 thread* kernelContext_4)
{

#line 51
    return kernelContext_4->lights_0[kernelContext_4->params_0[5U] * 20U + 5888U + 2U * inst_0];
}


#line 332
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_5)
{

    float _S31 = d_0.x;

#line 335
    float _S32 = d_0.y;

#line 335
    float _S33 = d_0.z;


    float theta_0 = acos(clamp(- ((as_type<float>((kernelContext_5->lights_0[po_0 + 6U]))) * _S31 + (as_type<float>((kernelContext_5->lights_0[po_0 + 7U]))) * _S32 + (as_type<float>((kernelContext_5->lights_0[po_0 + 8U]))) * _S33), -1.0f, 1.0f)) * 57.2957763671875f;
    float phi_0 = atan2((as_type<float>((kernelContext_5->lights_0[po_0 + 3U]))) * _S31 + (as_type<float>((kernelContext_5->lights_0[po_0 + 4U]))) * _S32 + (as_type<float>((kernelContext_5->lights_0[po_0 + 5U]))) * _S33, (as_type<float>((kernelContext_5->lights_0[po_0]))) * _S31 + (as_type<float>((kernelContext_5->lights_0[po_0 + 1U]))) * _S32 + (as_type<float>((kernelContext_5->lights_0[po_0 + 2U]))) * _S33) * 57.2957763671875f;

#line 339
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 340
        phi_1 = phi_0 + 360.0f;

#line 340
    }
    else
    {

#line 340
        phi_1 = phi_0;

#line 340
    }

    uint _S34 = min(uint(theta_0), 179U);
    uint _S35 = min(uint(phi_1), 359U);
    float ft_0 = theta_0 - float(_S34);

    uint t_1 = po_0 + 9U;
    uint _S36 = t_1 + _S35 * 181U + _S34;
    uint _S37 = t_1 + (_S35 + 1U) * 181U + _S34;
    return mix(mix((as_type<float>((kernelContext_5->lights_0[_S36]))), (as_type<float>((kernelContext_5->lights_0[_S36 + 1U]))), ft_0), mix((as_type<float>((kernelContext_5->lights_0[_S37]))), (as_type<float>((kernelContext_5->lights_0[_S37 + 1U]))), ft_0), phi_1 - float(_S35));
}


#line 54
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 57
InstXform_0 loadInstXform_0(uint o_2, KernelContext_0 thread* kernelContext_6)
{
    thread InstXform_0 x_1;
    (&x_1)->r0_0 = float4((as_type<float>((kernelContext_6->instances_0[o_2]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 1U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 2U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 3U]))));
    (&x_1)->r1_0 = float4((as_type<float>((kernelContext_6->instances_0[o_2 + 4U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 5U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 6U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 7U]))));
    (&x_1)->r2_0 = float4((as_type<float>((kernelContext_6->instances_0[o_2 + 8U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 9U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 10U]))), (as_type<float>((kernelContext_6->instances_0[o_2 + 11U]))));
    return x_1;
}


#line 48
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_7)
{

#line 48
    uint _S38 = 3U * v_1;

#line 48
    return float3(kernelContext_7->positions_0[_S38], kernelContext_7->positions_0[_S38 + 1U], kernelContext_7->positions_0[_S38 + 2U]);
}


#line 66
float3 xformPoint_0(const InstXform_0 thread* x_2, float3 v_2)
{
    return float3(dot(x_2->r0_0.xyz, v_2) + x_2->r0_0.w, dot(x_2->r1_0.xyz, v_2) + x_2->r1_0.w, dot(x_2->r2_0.xyz, v_2) + x_2->r2_0.w);
}


#line 352
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_8)
{
    uint inst_1 = instIdx_0 * 16U;
    uint mi_0 = kernelContext_8->instances_0[inst_1 + 2U] * 48U;
    float op_0 = kernelContext_8->materials_0[mi_0 + 22U];
    uint texOp_0 = uint(kernelContext_8->materials_0[mi_0 + 23U]);
    if(texOp_0 == 0U)
    {

#line 359
        return op_0;
    }

#line 360
    uint vo_0 = kernelContext_8->instances_0[inst_1];
    uint tri_0 = kernelContext_8->instances_0[inst_1 + 1U] + 3U * prim_0;



    uint _S39 = 8U * (kernelContext_8->indices_0[tri_0] + vo_0);
    uint _S40 = 8U * (kernelContext_8->indices_0[tri_0 + 1U] + vo_0);
    uint _S41 = 8U * (kernelContext_8->indices_0[tri_0 + 2U] + vo_0);
    float _S42 = bary_0.x;

#line 368
    float _S43 = bary_0.y;

#line 368
    float2 uv_0 = float2((1.0f - _S42 - _S43))  * float2(kernelContext_8->uvs_0[_S39], kernelContext_8->uvs_0[_S39 + 1U]) + float2(_S42)  * float2(kernelContext_8->uvs_0[_S40], kernelContext_8->uvs_0[_S40 + 1U]) + float2(_S43)  * float2(kernelContext_8->uvs_0[_S41], kernelContext_8->uvs_0[_S41 + 1U]);
    return op_0 * (((&kernelContext_8->texHeap_0->textures_0)->data_0[texOp_0 - 1U]).sample((kernelContext_8->texHeap_0->linearSampler_0), (uv_0), level((0.0f)))).x;
}


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 374 "shaders/aerion/rc_gather_spec.slang"
float shadowSimple_0(float3 org_1, float3 dir_0, float maxT_0, KernelContext_0 thread* kernelContext_9)
{

#line 374
    bool _S44;

    if(!hasTranslucentCompiled_0)
    {

#line 376
        _S44 = true;

#line 376
    }
    else
    {

#line 376
        _S44 = kernelContext_9->params_0[9U] == 0U;

#line 376
    }

#line 376
    float tMin_0;

#line 376
    if(_S44)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = org_1;
        (&ray_0)->Direction_0 = dir_0;
        (&ray_0)->TMin_0 = 9.9999997473787516e-05f;
        (&ray_0)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
        (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_9->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        bool _S45 = ((&q_0)->next());
        uint _S46 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 386
        if(_S46 == 1U)
        {

#line 386
            tMin_0 = 0.0f;

#line 386
        }
        else
        {

#line 386
            tMin_0 = 1.0f;

#line 386
        }

#line 386
        return tMin_0;
    }

#line 386
    tMin_0 = 9.9999997473787516e-05f;

#line 386
    uint step_0 = 0U;

#line 386
    float trans_0 = 1.0f;



    for(;;)
    {

#line 390
        if(step_0 < 6U)
        {
        }
        else
        {

#line 390
            break;
        }
        if(tMin_0 >= maxT_0)
        {

#line 392
            _S44 = true;

#line 392
        }
        else
        {

#line 392
            _S44 = trans_0 < 0.019999999552965164f;

#line 392
        }

#line 392
        if(_S44)
        {

#line 393
            break;
        }

#line 394
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = org_1;
        (&ray_1)->Direction_0 = dir_0;
        (&ray_1)->TMin_0 = tMin_0;
        (&ray_1)->TMax_0 = maxT_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_9->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S47 = ((&q_1)->next());
        uint _S48 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 402
        if(_S48 != 1U)
        {

#line 403
            break;
        }

#line 404
        uint _S49 = ((&q_1)->get_committed_instance_id());

#line 404
        uint _S50 = ((&q_1)->get_committed_primitive_id());

#line 404
        float2 _S51 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 404
        float _S52 = opacityAt_0(_S49, _S50, _S51, kernelContext_9);
        if(_S52 >= 0.99000000953674316f)
        {

#line 406
            return 0.0f;
        }

#line 407
        float trans_1 = trans_0 * (1.0f - _S52);
        float _S53 = ((&q_1)->get_committed_distance());

#line 408
        float _S54 = _S53 + 0.0010000000474974513f;

#line 390
        uint _S55 = step_0 + 1U;

#line 390
        tMin_0 = _S54;

#line 390
        step_0 = _S55;

#line 390
        trans_0 = trans_1;

#line 390
    }

#line 410
    return trans_0;
}


#line 269 "shaders/include/rc_common.slang"
float rcIgn_0(float2 p_0)
{
    return fract(52.982917785644531f * fract(dot(p_0, float2(0.067110560834407806f, 0.0058371499180793762f))));
}

float2 rcBlueNoise2_0(uint2 px_1, uint frame_0, uint dim_0)
{
    float f_0 = float(frame_0 & 63U);
    float2 fp_0 = float2(px_1) + float2(f_0 * 5.5882377624511719f, f_0 * 1.6180340051651001f);
    float _S56 = float(dim_0);

    float n_0 = float((frame_0 + dim_0 * 13U) & 4095U);
    return float2(fract(rcIgn_0(fp_0 + float2(_S56 * 17.0f, _S56 * 31.0f)) + n_0 * 0.75487768650054932f), fract(rcIgn_0(fp_0 + float2(_S56 * 43.0f + 11.0f, _S56 * 23.0f + 7.0f)) + n_0 * 0.56984031200408936f));
}


#line 93 "shaders/aerion/rc_gather_spec.slang"
void basis_0(float3 n_1, float3 thread* t_2, float3 thread* b_0)
{
    float _S57 = n_1.z;

#line 95
    float s_0;

#line 95
    if(_S57 >= 0.0f)
    {

#line 95
        s_0 = 1.0f;

#line 95
    }
    else
    {

#line 95
        s_0 = -1.0f;

#line 95
    }
    float a_1 = -1.0f / (s_0 + _S57);
    float _S58 = n_1.x;

#line 97
    float _S59 = n_1.y;

#line 97
    float k_0 = _S58 * _S59 * a_1;
    *t_2 = float3(1.0f + s_0 * _S58 * _S58 * a_1, s_0 * k_0, - s_0 * _S58);
    *b_0 = float3(k_0, s_0 + _S59 * _S59 * a_1, - _S59);
    return;
}


#line 141
float3 sampleVndfWorld_0(float3 wo_0, float3 n_2, float alpha_1, float u1_0, float u2_0)
{
    thread float3 t_3;

#line 143
    thread float3 b_1;
    basis_0(n_2, &t_3, &b_1);

    float3 vh_0 = normalize(float3(alpha_1 * dot(wo_0, t_3), alpha_1 * dot(wo_0, b_1), max(dot(wo_0, n_2), 9.9999997473787516e-05f)));
    float _S60 = vh_0.x;

#line 147
    float _S61 = vh_0.y;

#line 147
    float lensq_0 = _S60 * _S60 + _S61 * _S61;

#line 147
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 148
        t1_0 = float3(- _S61, _S60, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 148
    }
    else
    {

#line 148
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 148
    }

    float r_1 = sqrt(max(u1_0, 0.0f));
    float phi_2 = 6.2831854820251465f * u2_0;
    float a_2 = r_1 * cos(phi_2);

    float s_1 = 0.5f * (1.0f + vh_0.z);
    float _S62 = 1.0f - a_2 * a_2;

#line 155
    float bs_0 = (1.0f - s_1) * sqrt(max(_S62, 0.0f)) + s_1 * (r_1 * sin(phi_2));
    float3 nh_0 = float3(a_2)  * t1_0 + float3(bs_0)  * cross(vh_0, t1_0) + float3(sqrt(max(0.0f, _S62 - bs_0 * bs_0)))  * vh_0;
    float3 hL_0 = normalize(float3(alpha_1 * nh_0.x, alpha_1 * nh_0.y, max(0.0f, nh_0.z)));
    return normalize(t_3 * float3(hL_0.x)  + b_1 * float3(hL_0.y)  + n_2 * float3(hL_0.z) );
}


#line 197
float3 envRadiance_0(float3 dir_1, KernelContext_0 thread* kernelContext_10)
{
    uint ew_0 = kernelContext_10->params_0[7U];
    uint eh_0 = kernelContext_10->params_0[8U];

#line 200
    bool _S63;
    if(ew_0 == 0U)
    {

#line 201
        _S63 = true;

#line 201
    }
    else
    {

#line 201
        _S63 = eh_0 == 0U;

#line 201
    }

#line 201
    if(_S63)
    {

#line 202
        return float3(0.0f) ;
    }

    float fx_1 = fract(atan2(dir_1.z, dir_1.x) / 6.2831854820251465f + 0.5f) * float(ew_0) - 0.5f;
    uint _S64 = eh_0 - 1U;

#line 206
    float fy_1 = clamp(acos(clamp(dir_1.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(eh_0) - 0.5f, 0.0f, float(_S64));
    int x0_0 = int(floor(fx_1));
    int y0_0 = int(floor(fy_1));
    float tx_0 = fx_1 - float(x0_0);
    float ty_0 = fy_1 - float(y0_0);
    int _S65 = int(ew_0);

#line 211
    int _S66 = x0_0 % _S65;

#line 211
    int _S67 = (_S66 + _S65) % _S65;

#line 211
    uint ix0_0 = uint(_S67);
    uint ix1_0 = (ix0_0 + 1U) % ew_0;
    uint iy0_0 = uint(clamp(y0_0, int(0), int(eh_0) - int(1)));

    uint _S68 = iy0_0 * ew_0;

#line 215
    uint o00_0 = (_S68 + ix0_0) * 3U;
    uint o10_0 = (_S68 + ix1_0) * 3U;
    uint _S69 = min(iy0_0 + 1U, _S64) * ew_0;

#line 217
    uint o01_0 = (_S69 + ix0_0) * 3U;
    uint o11_0 = (_S69 + ix1_0) * 3U;

#line 223
    float3 _S70 = float3(tx_0) ;

#line 223
    return mix(mix(float3(kernelContext_10->envPixels_0[o00_0], kernelContext_10->envPixels_0[o00_0 + 1U], kernelContext_10->envPixels_0[o00_0 + 2U]), float3(kernelContext_10->envPixels_0[o10_0], kernelContext_10->envPixels_0[o10_0 + 1U], kernelContext_10->envPixels_0[o10_0 + 2U]), _S70), mix(float3(kernelContext_10->envPixels_0[o01_0], kernelContext_10->envPixels_0[o01_0 + 1U], kernelContext_10->envPixels_0[o01_0 + 2U]), float3(kernelContext_10->envPixels_0[o11_0], kernelContext_10->envPixels_0[o11_0 + 1U], kernelContext_10->envPixels_0[o11_0 + 2U]), _S70), float3(ty_0) );
}


#line 49
float3 vertexNormal_0(uint v_3, KernelContext_0 thread* kernelContext_11)
{

#line 49
    uint _S71 = 3U * v_3;

#line 49
    return float3(kernelContext_11->vnormals_0[_S71], kernelContext_11->vnormals_0[_S71 + 1U], kernelContext_11->vnormals_0[_S71 + 2U]);
}




struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 71
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* x_3)
{
    float3 r0_1 = x_3->r0_0.xyz;
    float3 r1_1 = x_3->r1_0.xyz;
    float3 r2_1 = x_3->r2_0.xyz;
    float3 c0_1 = cross(r1_1, r2_1);
    float3 c1_1 = cross(r2_1, r0_1);
    float3 c2_1 = cross(r0_1, r1_1);
    float det_0 = dot(r0_1, c0_1);

#line 79
    float invDet_0;
    if((abs(det_0)) > 9.99999968265522539e-21f)
    {

#line 80
        invDet_0 = 1.0f / det_0;

#line 80
    }
    else
    {

#line 80
        invDet_0 = 1.0f;

#line 80
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = c0_1 * float3(invDet_0) ;
    (&nx_0)->c1_0 = c1_1 * float3(invDet_0) ;
    (&nx_0)->c2_0 = c2_1 * float3(invDet_0) ;
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_3)
{
    return normalize(nx_1->c0_0 * float3(n_3.x)  + nx_1->c1_0 * float3(n_3.y)  + nx_1->c2_0 * float3(n_3.z) );
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_1, float3 n_4)
{
    float l_0 = dot(n_4, n_4);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S72 = n_4 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_1, _S72), 0.0f))  * _S72;
}

float3 shadingPointOffset_0(float3 p_1, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_0)
{

#line 20
    float3 _S73 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S74 = float3(b1_0) ;

#line 20
    float3 _S75 = float3(b2_0) ;

#line 20
    float s_2;



    if((dot(_S73 * n0_0 + _S74 * n1_0 + _S75 * n2_0, ng_0)) < 0.0f)
    {

#line 24
        s_2 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_2 = 1.0f;

#line 24
    }
    return p_1 + _S73 * terminatorLift_0(p_1 - p0_0, float3(s_2)  * n0_0) + _S74 * terminatorLift_0(p_1 - p1_0, float3(s_2)  * n1_0) + _S75 * terminatorLift_0(p_1 - p2_0, float3(s_2)  * n2_0);
}


#line 174 "shaders/aerion/rc_gather_spec.slang"
float dispersiveIor_0(float ior_0, float dispersion_0, float u_1)
{
    float lam_0 = 660.0f - 220.0f * u_1;

    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_0 * lam_0) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0010000467300415f);
}


#line 262 "shaders/include/rc_common.slang"
uint rcPcg_0(uint v_4)
{
    uint state_0 = v_4 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    return (word_0 >> 22U) ^ word_0;
}


#line 52 "shaders/aerion/rc_gather_spec.slang"
float hash01_0(uint seed_0)
{

#line 52
    return float((rcPcg_0(seed_0)) >> 8U) * 5.9604644775390625e-08f;
}


#line 134
float3 schlick_0(float3 f0_0, float c_0)
{
    float m_0 = 1.0f - c_0;
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 234
uint sampleAlias_0(uint count_0, float u_2, KernelContext_0 thread* kernelContext_12)
{
    float s_3 = u_2 * float(count_0);
    uint _S76 = min(uint(s_3), count_0 - 1U);

    uint base_0 = 2U * _S76;

#line 239
    uint _S77;
    if((s_3 - float(_S76)) < (kernelContext_12->emitCdf_0)[base_0])
    {

#line 240
        _S77 = _S76;

#line 240
    }
    else
    {

#line 240
        _S77 = (as_type<uint>((kernelContext_12->emitCdf_0[base_0 + 1U])));

#line 240
    }

#line 240
    return _S77;
}

float emitterSpreadCos_0(float packed_0)
{

    return packed_0 - float((uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U) * 2U);
}

float areaSpreadFactor_0(float cosl_0, float packed_1)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_1);
    if(cosHalf_0 <= 9.9999997473787516e-06f)
    {

#line 253
        return 1.0f;
    }

#line 254
    if(cosl_0 <= cosHalf_0)
    {

#line 255
        return 0.0f;
    }

#line 256
    float t_4 = saturate((cosl_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f));

    return t_4 * t_4 * (3.0f - 2.0f * t_4) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 425
float3 shadeSpecDirectOnly_0(uint instIdx_1, float3 hitP_0, float3 nOut_0, float3 hitN_0, float3 hitAlb_0, float3 hitEm_0, float hitMetal_0, bool includeEm_0, uint seed_1, KernelContext_0 thread* kernelContext_13)
{

#line 425
    float3 wi_0;

#line 425
    float dist_0;

#line 425
    bool _S78;

    float3 _S79 = float3(0.0f) ;
    float3 shOrg_0 = hitP_0 + nOut_0 * float3(9.9999997473787516e-05f) ;

#line 428
    uint _S80 = recvMask_0(instIdx_1, kernelContext_13);

    uint _S81 = kernelContext_13->params_0[5U];

#line 430
    uint li_0 = 0U;

#line 430
    float3 directIrr_0 = _S79;
    for(;;)
    {

#line 431
        if(li_0 < _S81)
        {
        }
        else
        {

#line 431
            break;
        }
        uint o_3 = li_0 * 20U;
        uint kind_0 = kernelContext_13->lights_0[o_3];
        if(kind_0 == 3U)
        {

#line 435
            _S78 = true;

#line 435
        }
        else
        {

#line 435
            _S78 = (kernelContext_13->lights_0[o_3 + 14U] & _S80) == 0U;

#line 435
        }

#line 435
        if(_S78)
        {

#line 436
            li_0 = li_0 + 1U;

#line 431
            continue;
        }

#line 437
        float3 col_0 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 1U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 2U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 3U])))) * float3((as_type<float>((kernelContext_13->lights_0[o_3 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_13->lights_0[o_3 + 5U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 6U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 7U]))));

#line 438
        float3 liRad_0;



        if(kind_0 == 1U)
        {

#line 442
            wi_0 = - normalize(vec_0);

#line 442
            dist_0 = 1.00000001504746622e+30f;

#line 442
            liRad_0 = col_0;

#line 442
        }
        else
        {

#line 450
            float3 toL_0 = vec_0 - hitP_0;
            float _S82 = max(dot(toL_0, toL_0), 9.99999997475242708e-07f);
            float dist_1 = sqrt(_S82);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 liRad_1 = col_0 / float3(_S82) ;
            uint _S83 = o_3 + 15U;

#line 455
            if(kernelContext_13->lights_0[_S83] != 0U)
            {

#line 455
                float _S84 = iesFactor_0(kernelContext_13->lights_0[_S83] - 1U, - wi_1, kernelContext_13);

#line 455
                wi_0 = liRad_1 * float3(_S84) ;

#line 455
            }
            else
            {

#line 455
                wi_0 = liRad_1;

#line 455
            }

            if(kind_0 == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_13->lights_0[o_3 + 8U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 9U]))), (as_type<float>((kernelContext_13->lights_0[o_3 + 10U])))), - wi_1) * (as_type<float>((kernelContext_13->lights_0[o_3 + 11U]))) + (as_type<float>((kernelContext_13->lights_0[o_3 + 12U]))));

#line 460
                liRad_0 = wi_0 * float3((att_0 * att_0)) ;

#line 457
            }
            else
            {

#line 457
                liRad_0 = wi_0;

#line 457
            }

#line 457
            wi_0 = wi_1;

#line 457
            dist_0 = dist_1;

#line 442
        }

#line 464
        float c_1 = dot(hitN_0, wi_0);

#line 464
        float3 directIrr_1;
        if(c_1 > 0.0f)
        {

#line 465
            float _S85 = shadowSimple_0(shOrg_0, wi_0, dist_0 * 0.99900001287460327f, kernelContext_13);


            if(_S85 > 0.0f)
            {

#line 468
                directIrr_1 = directIrr_0 + liRad_0 * float3((c_1 * _S85 / 3.1415927410125732f)) ;

#line 468
            }
            else
            {

#line 468
                directIrr_1 = directIrr_0;

#line 468
            }

#line 465
        }
        else
        {

#line 465
            directIrr_1 = directIrr_0;

#line 465
        }

#line 465
        directIrr_0 = directIrr_1;

#line 431
        li_0 = li_0 + 1U;

#line 431
    }

#line 472
    uint emitterCount_0 = kernelContext_13->params_0[6U];
    if(emitterCount_0 > 0U)
    {
        bool _S86 = emitterCount_0 == 1U;

#line 475
        uint lo_0;

#line 475
        if(_S86)
        {

#line 475
            lo_0 = 0U;

#line 475
        }
        else
        {

#line 475
            uint _S87 = sampleAlias_0(emitterCount_0, hash01_0(seed_1 + 11U), kernelContext_13);

#line 475
            lo_0 = _S87;

#line 475
        }
        uint e_0 = lo_0 * 16U;
        float3 a_3 = float3(kernelContext_13->emitters_0[e_0], kernelContext_13->emitters_0[e_0 + 1U], kernelContext_13->emitters_0[e_0 + 2U]);
        float3 b_2 = float3(kernelContext_13->emitters_0[e_0 + 3U], kernelContext_13->emitters_0[e_0 + 4U], kernelContext_13->emitters_0[e_0 + 5U]);
        float3 cTri_0 = float3(kernelContext_13->emitters_0[e_0 + 6U], kernelContext_13->emitters_0[e_0 + 7U], kernelContext_13->emitters_0[e_0 + 8U]);
        float3 le_0 = float3(kernelContext_13->emitters_0[e_0 + 9U], kernelContext_13->emitters_0[e_0 + 10U], kernelContext_13->emitters_0[e_0 + 11U]);
        float area_0 = kernelContext_13->emitters_0[e_0 + 12U];
        if(_S86)
        {

#line 482
            dist_0 = 1.0f;

#line 482
        }
        else
        {

#line 482
            dist_0 = max(kernelContext_13->emitters_0[e_0 + 13U], 9.99999993922529029e-09f);

#line 482
        }

        float su_0 = sqrt(hash01_0(seed_1 + 23U));
        float u2_1 = hash01_0(seed_1 + 37U);

        float3 toL_1 = a_3 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - u2_1)))  + cTri_0 * float3((su_0 * u2_1))  - hitP_0;
        float _S88 = max(dot(toL_1, toL_1), 9.99999997475242708e-07f);
        float dist_2 = sqrt(_S88);
        float3 wi_2 = toL_1 / float3(dist_2) ;
        float cosi_1 = dot(hitN_0, wi_2);
        float cosl_1 = abs(dot(normalize(cross(b_2 - a_3, cTri_0 - a_3)), wi_2));
        float sp_0 = areaSpreadFactor_0(cosl_1, kernelContext_13->emitters_0[e_0 + 15U]);
        if(cosi_1 > 0.0f)
        {

#line 494
            _S78 = cosl_1 > 9.9999997473787516e-06f;

#line 494
        }
        else
        {

#line 494
            _S78 = false;

#line 494
        }

#line 494
        if(_S78)
        {

#line 494
            _S78 = sp_0 > 0.0f;

#line 494
        }
        else
        {

#line 494
            _S78 = false;

#line 494
        }

#line 494
        if(_S78)
        {

#line 494
            float _S89 = shadowSimple_0(shOrg_0, wi_2, dist_2 * 0.99900001287460327f, kernelContext_13);


            if(_S89 > 0.0f)
            {

#line 497
                directIrr_0 = directIrr_0 + le_0 * float3((_S89 * area_0 * cosi_1 * cosl_1 * sp_0 / (3.1415927410125732f * _S88 * dist_0))) ;

#line 497
            }

#line 494
        }

#line 473
    }

#line 501
    if(includeEm_0)
    {

#line 501
        wi_0 = hitEm_0;

#line 501
    }
    else
    {

#line 501
        wi_0 = _S79;

#line 501
    }

#line 501
    return wi_0 + float3((1.0f - hitMetal_0))  * hitAlb_0 * directIrr_0;
}


#line 261
uint hashCell_0(float3 pos_0, float3 n_5, float3 camOrg_0, float baseCell_0, uint thread* sig_0)
{


    uint lod_0 = uint(clamp(floor(log2(max(length(pos_0 - camOrg_0) / max(baseCell_0 * 16.0f, 0.5f), 1.0f))), 0.0f, 6.0f));

    int3 _S90 = int3(floor(pos_0 / float3(max(baseCell_0 * exp2(float(lod_0)), 0.0010000000474974513f)) ));
    float3 an_0 = abs(n_5);
    float _S91 = an_0.x;

#line 269
    float _S92 = an_0.y;

#line 269
    bool _S93;

#line 269
    if(_S91 >= _S92)
    {

#line 269
        _S93 = _S91 >= (an_0.z);

#line 269
    }
    else
    {

#line 269
        _S93 = false;

#line 269
    }

#line 269
    uint nq_0;

#line 269
    if(_S93)
    {

#line 269
        if((n_5.x) >= 0.0f)
        {

#line 269
            nq_0 = 0U;

#line 269
        }
        else
        {

#line 269
            nq_0 = 1U;

#line 269
        }

#line 269
    }
    else
    {

#line 270
        if(_S92 >= (an_0.z))
        {

#line 270
            if((n_5.y) >= 0.0f)
            {

#line 270
                nq_0 = 2U;

#line 270
            }
            else
            {

#line 270
                nq_0 = 3U;

#line 270
            }

#line 270
        }
        else
        {

#line 271
            if((n_5.z) >= 0.0f)
            {

#line 271
                nq_0 = 4U;

#line 271
            }
            else
            {

#line 271
                nq_0 = 5U;

#line 271
            }

#line 270
        }

#line 269
    }


    uint _S94 = (as_type<uint>((_S90.x)));

#line 272
    uint _S95 = (as_type<uint>((_S90.y)));

#line 272
    uint _S96 = (as_type<uint>((_S90.z)));

#line 272
    uint h1_0 = rcPcg_0(((((_S94 * 73856093U) ^ (_S95 * 19349663U)) ^ (_S96 * 83492791U)) ^ (nq_0 * 2654435761U)) ^ (lod_0 * 40503U));



    *sig_0 = max(rcPcg_0(h1_0 ^ (_S94 * 2246822519U + _S95 * 3266489917U + _S96 * 668265263U + nq_0 * 374761393U + lod_0 * 97U)), 1U);
    return h1_0 & 262143U;
}

bool hashQuery_0(float3 pos_1, float3 n_6, float3 camOrg_1, float baseCell_1, float3 thread* outRad_0, KernelContext_0 thread* kernelContext_14)
{
    thread uint sig_1;
    uint _S97 = hashCell_0(pos_1, n_6, camOrg_1, baseCell_1, &sig_1);

#line 283
    uint probe_0 = 0U;
    for(;;)
    {

#line 284
        if(probe_0 < 4U)
        {
        }
        else
        {

#line 284
            break;
        }
        uint idx_0 = (_S97 + probe_0) & 262143U;
        uint device* _S98 = kernelContext_14->hashKeys_0+idx_0;

#line 287
        uint k_1 = *_S98;
        if((*_S98) == sig_1)
        {
            uint _S99 = 4U * idx_0;
            if(kernelContext_14->hashRadiance_0[_S99 + 3U] > 0.05000000074505806f)
            {
                *outRad_0 = float3(kernelContext_14->hashRadiance_0[_S99], kernelContext_14->hashRadiance_0[_S99 + 1U], kernelContext_14->hashRadiance_0[_S99 + 2U]);
                return true;
            }
            *outRad_0 = float3(0.0f) ;
            return false;
        }
        if(k_1 == 0U)
        {

#line 300
            break;
        }

#line 284
        probe_0 = probe_0 + 1U;

#line 284
    }

#line 302
    *outRad_0 = float3(0.0f) ;
    return false;
}


#line 413
float3 cosineHemisphere_0(float u1_1, float u2_2, float3 n_7)
{
    float r_2 = sqrt(max(u1_1, 0.0f));
    float phi_3 = 6.2831854820251465f * u2_2;
    float x_4 = r_2 * cos(phi_3);
    float y_1 = r_2 * sin(phi_3);
    float z_0 = sqrt(max(1.0f - u1_1, 0.0f));
    thread float3 t_5;

#line 420
    thread float3 b_3;
    basis_0(n_7, &t_5, &b_3);
    return normalize(t_5 * float3(x_4)  + b_3 * float3(y_1)  + n_7 * float3(z_0) );
}


#line 306
void hashDeposit_0(float3 pos_2, float3 n_8, float3 camOrg_2, float baseCell_2, float3 rad_0, KernelContext_0 thread* kernelContext_15)
{

    float3 _S100 = clamp(rad_0, float3(0.0f) , float3(64.0f) );
    thread uint sig_2;
    uint _S101 = hashCell_0(pos_2, n_8, camOrg_2, baseCell_2, &sig_2);

#line 311
    uint probe_1 = 0U;
    for(;;)
    {

#line 312
        if(probe_1 < 4U)
        {
        }
        else
        {

#line 312
            break;
        }
        uint idx_1 = (_S101 + probe_1) & 262143U;

        uint prev_0;
        {
        uint _metal_cas_comparand = 0U;
        atomic_compare_exchange_weak_explicit(((atomic_uint device*)(kernelContext_15->hashKeys_0+idx_1)), &_metal_cas_comparand, sig_2, memory_order_relaxed, memory_order_relaxed);
        prev_0 = _metal_cas_comparand;
        }

#line 316
        bool _S102;
        if(prev_0 == 0U)
        {

#line 317
            _S102 = true;

#line 317
        }
        else
        {

#line 317
            _S102 = prev_0 == sig_2;

#line 317
        }

#line 317
        if(_S102)
        {

            uint _S103 = 4U * idx_1;

#line 320
            uint prevCnt_0 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S103 + 3U))), 1U, memory_order_relaxed);
            if(prevCnt_0 < 32768U)
            {
                uint _S104 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+_S103)), uint(_S100.x * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S105 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S103 + 1U))), uint(_S100.y * 1024.0f + 0.5f), memory_order_relaxed);
                uint _S106 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_15->hashAccum_0+(_S103 + 2U))), uint(_S100.z * 1024.0f + 0.5f), memory_order_relaxed);

#line 321
            }

#line 327
            return;
        }

#line 312
        probe_1 = probe_1 + 1U;

#line 312
    }

#line 330
    return;
}


#line 504
float3 shadeSpecOpaqueHit_0(uint instIdx_2, float3 hitP_1, float3 nOut_1, float3 hitN_1, float3 hitAlb_1, float3 hitEm_1, float hitMetal_1, bool includeEm_1, float3 camOrg_3, float baseCell_3, bool useCache_0, uint seed_2, KernelContext_0 thread* kernelContext_16)
{

#line 504
    float3 _S107 = shadeSpecDirectOnly_0(instIdx_2, hitP_1, nOut_1, hitN_1, hitAlb_1, hitEm_1, hitMetal_1, includeEm_1, seed_2, kernelContext_16);


    float3 _S108 = float3(0.0f) ;

#line 507
    thread float3 cached_0 = _S108;

#line 507
    bool cacheHit_0;
    if(useCache_0)
    {

#line 508
        bool _S109 = hashQuery_0(hitP_1, hitN_1, camOrg_3, baseCell_3, &cached_0, kernelContext_16);

#line 508
        cacheHit_0 = _S109;

#line 508
    }
    else
    {

#line 508
        cacheHit_0 = false;

#line 508
    }



    bool _S110 = !cacheHit_0;

#line 512
    if(_S110)
    {

#line 512
        cacheHit_0 = true;

#line 512
    }
    else
    {

#line 512
        cacheHit_0 = (hash01_0(seed_2 + 131U)) < 0.029999999329447746f;

#line 512
    }

#line 512
    if(cacheHit_0)
    {
        float3 bDir_0 = cosineHemisphere_0(hash01_0(seed_2 + 137U), hash01_0(seed_2 + 149U), hitN_1);
        thread RayDesc_0 br_0;
        (&br_0)->Origin_0 = hitP_1 + nOut_1 * float3(max(baseCell_3 * 0.019999999552965164f, 0.0020000000949949026f)) ;
        (&br_0)->Direction_0 = bDir_0;
        (&br_0)->TMin_0 = 0.0010000000474974513f;
        (&br_0)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> bq_0;
        (&bq_0)->reset({ (br_0.Origin_0), (br_0.Direction_0), (br_0.TMin_0), (br_0.TMax_0) }, (kernelContext_16->scene_0), (2U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S111 = ((&bq_0)->next());

        uint _S112 = (_slang_committed_intersection_type_to_uint((&bq_0)->get_committed_intersection_type()));

#line 524
        float3 fresh_0;

#line 524
        if(_S112 != 1U)
        {

#line 524
            bool hasEnv_0;

            if(kernelContext_16->params_0[7U] > 0U)
            {

#line 526
                hasEnv_0 = kernelContext_16->params_0[8U] > 0U;

#line 526
            }
            else
            {

#line 526
                hasEnv_0 = false;

#line 526
            }
            if(hasEnv_0)
            {

#line 527
                float3 _S113 = envRadiance_0(bDir_0, kernelContext_16);

#line 527
                fresh_0 = _S113;

#line 527
            }
            else
            {

#line 527
                float _S114 = pf_0(14U, kernelContext_16);

#line 527
                float _S115 = pf_0(15U, kernelContext_16);

#line 527
                float _S116 = pf_0(16U, kernelContext_16);

#line 527
                fresh_0 = float3(_S114, _S115, _S116);

#line 527
            }

#line 524
        }
        else
        {

#line 531
            uint bi_0 = ((&bq_0)->get_committed_instance_id());
            uint bp_0 = ((&bq_0)->get_committed_primitive_id());
            float2 bb_0 = ((&bq_0)->get_committed_triangle_barycentric_coord());
            uint binst_0 = bi_0 * 16U;
            uint bvo_0 = kernelContext_16->instances_0[binst_0];
            uint btri_0 = kernelContext_16->instances_0[binst_0 + 1U] + 3U * bp_0;
            uint bmi_0 = kernelContext_16->instances_0[binst_0 + 2U] * 48U;
            uint bi0_0 = kernelContext_16->indices_0[btri_0] + bvo_0;
            uint bi1_0 = kernelContext_16->indices_0[btri_0 + 1U] + bvo_0;
            uint bi2_0 = kernelContext_16->indices_0[btri_0 + 2U] + bvo_0;

#line 540
            InstXform_0 _S117 = loadInstXform_0(binst_0 + 4U, kernelContext_16);

#line 540
            float3 _S118 = vertexPos_0(bi0_0, kernelContext_16);

#line 540
            thread InstXform_0 _S119 = _S117;

#line 540
            float3 _S120 = xformPoint_0(&_S119, _S118);

#line 540
            float3 _S121 = vertexPos_0(bi1_0, kernelContext_16);

#line 540
            thread InstXform_0 _S122 = _S117;

#line 540
            float3 _S123 = xformPoint_0(&_S122, _S121);

#line 540
            float3 _S124 = vertexPos_0(bi2_0, kernelContext_16);

#line 540
            thread InstXform_0 _S125 = _S117;

#line 540
            float3 _S126 = xformPoint_0(&_S125, _S124);

#line 545
            float _S127 = bb_0.x;

#line 545
            float _S128 = bb_0.y;

#line 545
            float3 bHitP_0 = float3((1.0f - _S127 - _S128))  * _S120 + float3(_S127)  * _S123 + float3(_S128)  * _S126;
            float3 bng_0 = normalize(cross(_S123 - _S120, _S126 - _S120));
            if((dot(bng_0, bDir_0)) <= 0.0f)
            {

#line 547
                fresh_0 = bng_0;

#line 547
            }
            else
            {

#line 547
                fresh_0 = - bng_0;

#line 547
            }
            float3 bAlb_0 = float3(kernelContext_16->materials_0[bmi_0], kernelContext_16->materials_0[bmi_0 + 1U], kernelContext_16->materials_0[bmi_0 + 2U]);
            float3 bEm_0 = float3(kernelContext_16->materials_0[bmi_0 + 3U], kernelContext_16->materials_0[bmi_0 + 4U], kernelContext_16->materials_0[bmi_0 + 5U]);
            float bMet_0 = kernelContext_16->materials_0[bmi_0 + 6U];
            thread float3 bCached_0 = _S108;
            if(useCache_0)
            {

#line 552
                bool _S129 = hashQuery_0(bHitP_0, fresh_0, camOrg_3, baseCell_3, &bCached_0, kernelContext_16);

#line 552
            }

#line 552
            float3 _S130 = shadeSpecDirectOnly_0(bi_0, bHitP_0, fresh_0, fresh_0, bAlb_0, bEm_0, bMet_0, false, seed_2 + 173U, kernelContext_16);

#line 552
            fresh_0 = _S130 + float3((1.0f - bMet_0))  * bAlb_0 * bCached_0;

#line 524
        }

#line 557
        if(useCache_0)
        {

#line 557
            hashDeposit_0(hitP_1, hitN_1, camOrg_3, baseCell_3, fresh_0, kernelContext_16);

#line 557
        }

        if(_S110)
        {

#line 560
            cached_0 = fresh_0;

#line 559
        }

#line 512
    }

#line 562
    return _S107 + float3((1.0f - hitMetal_1))  * hitAlb_1 * cached_0;
}

float3 traceSpecularChain_0(float3 curOrg_0, float3 curDir_0, float3 thr_0, float3 camOrg_4, float baseCell_4, bool useCache_1, uint seed_3, float lambda_0, bool includeEm0_0, KernelContext_0 thread* kernelContext_17)
{

#line 565
    bool incEm_0;

    if(kernelContext_17->params_0[7U] > 0U)
    {

#line 567
        incEm_0 = kernelContext_17->params_0[8U] > 0U;

#line 567
    }
    else
    {

#line 567
        incEm_0 = false;

#line 567
    }

#line 567
    float _S131 = pf_0(14U, kernelContext_17);

#line 567
    float _S132 = pf_0(15U, kernelContext_17);

#line 567
    float _S133 = pf_0(16U, kernelContext_17);
    float3 _S134 = float3(_S131, _S132, _S133);

#line 568
    float3 _S135 = curOrg_0;

#line 568
    float3 _S136 = curDir_0;

#line 568
    uint bounce_0 = 0U;

#line 568
    float3 _S137 = thr_0;

    for(;;)
    {

#line 570
        if(bounce_0 < 8U)
        {
        }
        else
        {

#line 570
            break;
        }
        if((max(_S137.x, max(_S137.y, _S137.z))) < 0.0010000000474974513f)
        {

#line 573
            return float3(0.0f) ;
        }

#line 574
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S135;
        (&ray_2)->Direction_0 = _S136;
        (&ray_2)->TMin_0 = 0.0010000000474974513f;
        (&ray_2)->TMax_0 = 1.00000001504746622e+30f;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_17->scene_0), (12U), _slang_ray_flags_to_intersection_params((1U)));
        bool _S138 = ((&q_2)->next());
        uint _S139 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 582
        if(_S139 != 1U)
        {

#line 583
            if(incEm_0)
            {

#line 583
                float3 _S140 = envRadiance_0(_S136, kernelContext_17);

#line 583
                _S135 = _S140;

#line 583
            }
            else
            {

#line 583
                _S135 = _S134;

#line 583
            }

#line 583
            return _S137 * _S135;
        }
        uint instIdx_3 = ((&q_2)->get_committed_instance_id());
        uint prim_1 = ((&q_2)->get_committed_primitive_id());
        float2 bary_1 = ((&q_2)->get_committed_triangle_barycentric_coord());
        uint inst_2 = instIdx_3 * 16U;
        uint vo_1 = kernelContext_17->instances_0[inst_2];
        uint tri_1 = kernelContext_17->instances_0[inst_2 + 1U] + 3U * prim_1;
        uint mi_1 = kernelContext_17->instances_0[inst_2 + 2U] * 48U;
        uint i0_0 = kernelContext_17->indices_0[tri_1] + vo_1;
        uint i1_0 = kernelContext_17->indices_0[tri_1 + 1U] + vo_1;
        uint i2_0 = kernelContext_17->indices_0[tri_1 + 2U] + vo_1;

#line 594
        InstXform_0 _S141 = loadInstXform_0(inst_2 + 4U, kernelContext_17);

#line 594
        float3 _S142 = vertexPos_0(i0_0, kernelContext_17);

#line 594
        thread InstXform_0 _S143 = _S141;

#line 594
        float3 _S144 = xformPoint_0(&_S143, _S142);

#line 594
        float3 _S145 = vertexPos_0(i1_0, kernelContext_17);

#line 594
        thread InstXform_0 _S146 = _S141;

#line 594
        float3 _S147 = xformPoint_0(&_S146, _S145);

#line 594
        float3 _S148 = vertexPos_0(i2_0, kernelContext_17);

#line 594
        thread InstXform_0 _S149 = _S141;

#line 594
        float3 _S150 = xformPoint_0(&_S149, _S148);

#line 599
        float b1_1 = bary_1.x;
        float b2_1 = bary_1.y;
        float b0_0 = 1.0f - b1_1 - b2_1;

#line 601
        float3 _S151 = float3(b0_0) ;

#line 601
        float3 _S152 = float3(b1_1) ;

#line 601
        float3 _S153 = float3(b2_1) ;
        float3 hitP_2 = _S151 * _S144 + _S152 * _S147 + _S153 * _S150;
        float3 ng_1 = normalize(cross(_S147 - _S144, _S150 - _S144));
        bool outside_0 = (dot(ng_1, _S136)) <= 0.0f;

#line 604
        float3 ngFace_0;
        if(outside_0)
        {

#line 605
            ngFace_0 = ng_1;

#line 605
        }
        else
        {

#line 605
            ngFace_0 = - ng_1;

#line 605
        }

#line 605
        float3 _S154 = vertexNormal_0(i0_0, kernelContext_17);

#line 605
        float3 _S155 = vertexNormal_0(i1_0, kernelContext_17);

#line 605
        float3 _S156 = vertexNormal_0(i2_0, kernelContext_17);

#line 610
        float3 nsObj_0 = _S151 * _S154 + _S152 * _S155 + _S153 * _S156;

#line 610
        float3 nFace_0;

#line 610
        float3 hitAlb_2;

#line 610
        float3 hitP_3;
        if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
        {

#line 611
            thread InstXform_0 _S157 = _S141;

#line 611
            NormalXform_0 _S158 = makeNormalXform_0(&_S157);

#line 611
            thread NormalXform_0 _S159 = _S158;

#line 611
            float3 _S160 = xformNormal_0(&_S159, _S154);

#line 611
            thread NormalXform_0 _S161 = _S158;

#line 611
            float3 _S162 = xformNormal_0(&_S161, _S155);

#line 611
            thread NormalXform_0 _S163 = _S158;

#line 611
            float3 _S164 = xformNormal_0(&_S163, _S156);

#line 617
            float3 ns_0 = normalize(_S151 * _S160 + _S152 * _S162 + _S153 * _S164);
            if((dot(ns_0, ng_1)) < 0.0f)
            {

#line 618
                nFace_0 = - ns_0;

#line 618
            }
            else
            {

#line 618
                nFace_0 = ns_0;

#line 618
            }
            if(outside_0)
            {

#line 619
                hitAlb_2 = nFace_0;

#line 619
            }
            else
            {

#line 619
                hitAlb_2 = - nFace_0;

#line 619
            }
            if(outside_0)
            {

#line 620
                hitP_3 = shadingPointOffset_0(hitP_2, _S144, _S147, _S150, _S160, _S162, _S164, b1_1, b2_1, ngFace_0);

#line 620
            }
            else
            {

#line 620
                hitP_3 = hitP_2;

#line 620
            }

#line 620
            nFace_0 = hitAlb_2;

#line 611
        }
        else
        {

#line 611
            nFace_0 = ngFace_0;

#line 611
            hitP_3 = hitP_2;

#line 611
        }

#line 623
        float3 hitAlb_3 = float3(kernelContext_17->materials_0[mi_1], kernelContext_17->materials_0[mi_1 + 1U], kernelContext_17->materials_0[mi_1 + 2U]);
        float3 hitEm_2 = float3(kernelContext_17->materials_0[mi_1 + 3U], kernelContext_17->materials_0[mi_1 + 4U], kernelContext_17->materials_0[mi_1 + 5U]);
        float hitMetal_2 = kernelContext_17->materials_0[mi_1 + 6U];
        float hitRough_0 = kernelContext_17->materials_0[mi_1 + 7U];
        uint texBase_0 = uint(kernelContext_17->materials_0[mi_1 + 10U]);
        uint texMR_0 = uint(kernelContext_17->materials_0[mi_1 + 11U]);
        uint texEm_0 = uint(kernelContext_17->materials_0[mi_1 + 12U]);
        bool _S165 = texBase_0 > 0U;

#line 630
        bool _S166;

#line 630
        if(_S165)
        {

#line 630
            _S166 = true;

#line 630
        }
        else
        {

#line 630
            _S166 = texMR_0 > 0U;

#line 630
        }

#line 630
        bool _S167;

#line 630
        if(_S166)
        {

#line 630
            _S167 = true;

#line 630
        }
        else
        {

#line 630
            _S167 = texEm_0 > 0U;

#line 630
        }

#line 630
        float3 hitEm_3;

#line 630
        float hitMetal_3;

#line 630
        float hitRough_1;

#line 630
        if(_S167)
        {
            uint _S168 = 8U * i0_0;
            uint _S169 = 8U * i1_0;
            uint _S170 = 8U * i2_0;

#line 634
            float2 uv_1 = float2(b0_0)  * float2(kernelContext_17->uvs_0[_S168], kernelContext_17->uvs_0[_S168 + 1U]) + float2(b1_1)  * float2(kernelContext_17->uvs_0[_S169], kernelContext_17->uvs_0[_S169 + 1U]) + float2(b2_1)  * float2(kernelContext_17->uvs_0[_S170], kernelContext_17->uvs_0[_S170 + 1U]);
            if(_S165)
            {

#line 635
                hitAlb_2 = hitAlb_3 * (((&kernelContext_17->texHeap_0->textures_0)->data_0[texBase_0 - 1U]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 635
            }
            else
            {

#line 635
                hitAlb_2 = hitAlb_3;

#line 635
            }



            if(texMR_0 > 0U)
            {


                float2 hRM_0 = (((&kernelContext_17->texHeap_0->textures_0)->data_0[texMR_0 - 1U]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).yz;
                float hitRough_2 = hitRough_0 * hRM_0.x;

#line 644
                hitMetal_3 = hitMetal_2 * hRM_0.y;

#line 644
                hitRough_1 = hitRough_2;

#line 639
            }
            else
            {

#line 639
                hitMetal_3 = hitMetal_2;

#line 639
                hitRough_1 = hitRough_0;

#line 639
            }

#line 647
            if(texEm_0 > 0U)
            {

#line 647
                hitEm_3 = hitEm_2 * (((&kernelContext_17->texHeap_0->textures_0)->data_0[texEm_0 - 1U]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_1), level((2.0f)))).xyz;

#line 647
            }
            else
            {

#line 647
                hitEm_3 = hitEm_2;

#line 647
            }

#line 630
        }
        else
        {

#line 630
            hitMetal_3 = hitMetal_2;

#line 630
            hitRough_1 = hitRough_0;

#line 630
            hitAlb_2 = hitAlb_3;

#line 630
            hitEm_3 = hitEm_2;

#line 630
        }

#line 652
        float hitTrans_0 = kernelContext_17->materials_0[mi_1 + 8U];
        float _S171 = max(kernelContext_17->materials_0[mi_1 + 9U], 1.0010000467300415f);
        float hitDisp_0 = kernelContext_17->materials_0[mi_1 + 21U];

#line 654
        bool _S172;
        if(lambda_0 >= 0.0f)
        {

#line 655
            _S172 = hitDisp_0 > 9.9999997473787516e-05f;

#line 655
        }
        else
        {

#line 655
            _S172 = false;

#line 655
        }

#line 655
        float hitIor_0;

#line 655
        if(_S172)
        {

#line 655
            hitIor_0 = dispersiveIor_0(_S171, hitDisp_0, lambda_0);

#line 655
        }
        else
        {

#line 655
            hitIor_0 = _S171;

#line 655
        }

        uint bSeed_0 = seed_3 + bounce_0 * 97U;

#line 657
        bool _S173;

        if(hitTrans_0 > 0.0099999997764825821f)
        {

#line 659
            _S173 = (hash01_0(bSeed_0 + 19U)) < (hitTrans_0 * (1.0f - hitMetal_3));

#line 659
        }
        else
        {

#line 659
            _S173 = false;

#line 659
        }

#line 659
        bool _S174;

#line 659
        float3 hHit_0;

#line 659
        float3 hHit_1;

#line 659
        float3 refl_0;

#line 659
        if(_S173)
        {

#line 659
            float eta_1;

            if(outside_0)
            {

#line 661
                eta_1 = hitIor_0;

#line 661
            }
            else
            {

#line 661
                eta_1 = 1.0f / hitIor_0;

#line 661
            }
            float3 woHit_0 = - _S136;
            float _S175 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 664
                hHit_0 = sampleVndfWorld_0(woHit_0, nFace_0, _S175, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 664
            }
            else
            {

#line 664
                hHit_0 = nFace_0;

#line 664
            }
            if((dot(woHit_0, hHit_0)) <= 0.0f)
            {

#line 665
                hHit_1 = nFace_0;

#line 665
            }
            else
            {

#line 665
                hHit_1 = hHit_0;

#line 665
            }
            float _S176 = max(dot(woHit_0, hHit_1), 9.9999997473787516e-05f);
            float fHit_0 = fresnelDielectric_0(_S176, eta_1);
            float rHit_0 = 1.0f / eta_1;
            float _S177 = rHit_0 * rHit_0;

#line 669
            float kHit_0 = 1.0f - _S177 * (1.0f - _S176 * _S176);
            if(kHit_0 <= 0.0f)
            {

#line 670
                _S174 = true;

#line 670
            }
            else
            {

#line 670
                _S174 = (hash01_0(bSeed_0 + 67U)) < fHit_0;

#line 670
            }

#line 670
            float3 _S178;

#line 670
            float3 _S179;

#line 670
            if(_S174)
            {
                float3 refl_1 = normalize(reflect(_S136, hHit_1));
                if((dot(refl_1, ngFace_0)) <= 0.0f)
                {

#line 673
                    refl_0 = normalize(reflect(_S136, ngFace_0));

#line 673
                }
                else
                {

#line 673
                    refl_0 = refl_1;

#line 673
                }

#line 672
                float3 _S180 = refl_0;

#line 672
                refl_0 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 672
                _S178 = _S180;

#line 672
                _S179 = _S137;

#line 670
            }
            else
            {

#line 679
                float3 _S181 = - woHit_0 * float3(rHit_0) ;

#line 679
                float3 refr_0 = normalize(_S181 + float3((rHit_0 * _S176 - sqrt(kHit_0)))  * hHit_1);
                if((dot(refr_0, ngFace_0)) >= 0.0f)
                {
                    float _S182 = max(dot(woHit_0, ngFace_0), 9.9999997473787516e-05f);
                    float kG_0 = 1.0f - _S177 * (1.0f - _S182 * _S182);
                    if(kG_0 <= 0.0f)
                    {
                        float3 _S183 = normalize(reflect(_S136, ngFace_0));

#line 686
                        _S135 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 686
                        _S136 = _S183;

                        bounce_0 = bounce_0 + 1U;

#line 570
                        continue;
                    }

#line 570
                    refl_0 = normalize(_S181 + float3((rHit_0 * _S182 - sqrt(kG_0)))  * ngFace_0);

#line 680
                }
                else
                {

#line 680
                    refl_0 = refr_0;

#line 680
                }

#line 694
                float3 _S184 = _S137 * (hitAlb_2 * float3(_S177) );

#line 679
                float3 _S185 = refl_0;

#line 679
                refl_0 = hitP_3 - ngFace_0 * float3(0.0010000000474974513f) ;

#line 679
                _S178 = _S185;

#line 679
                _S179 = _S184;

#line 670
            }

#line 670
            _S135 = refl_0;

#line 670
            _S136 = _S178;

#line 670
            _S137 = _S179;

#line 696
            bounce_0 = bounce_0 + 1U;

#line 570
            continue;
        }

#line 699
        if(hitMetal_3 > 0.69999998807907104f)
        {

#line 699
            _S174 = hitRough_1 < 0.34999999403953552f;

#line 699
        }
        else
        {

#line 699
            _S174 = false;

#line 699
        }

#line 699
        bool _S186;

#line 699
        if(_S174)
        {

#line 699
            _S186 = bounce_0 < 7U;

#line 699
        }
        else
        {

#line 699
            _S186 = false;

#line 699
        }

#line 699
        if(_S186)
        {
            float3 woHit_1 = - _S136;
            float _S187 = max(hitRough_1 * hitRough_1, 0.0010000000474974513f);
            if(hitRough_1 > 0.019999999552965164f)
            {

#line 703
                hHit_0 = sampleVndfWorld_0(woHit_1, nFace_0, _S187, hash01_0(bSeed_0 + 31U), hash01_0(bSeed_0 + 47U));

#line 703
            }
            else
            {

#line 703
                hHit_0 = nFace_0;

#line 703
            }
            if((dot(woHit_1, hHit_0)) <= 0.0f)
            {

#line 704
                hHit_1 = nFace_0;

#line 704
            }
            else
            {

#line 704
                hHit_1 = hHit_0;

#line 704
            }
            float3 refl_2 = normalize(reflect(_S136, hHit_1));
            if((dot(refl_2, ngFace_0)) <= 0.0f)
            {

#line 706
                refl_0 = normalize(reflect(_S136, ngFace_0));

#line 706
            }
            else
            {

#line 706
                refl_0 = refl_2;

#line 706
            }

            float3 _S188 = _S137 * schlick_0(hitAlb_2, max(dot(woHit_1, hHit_1), 9.9999997473787516e-05f));

#line 708
            _S135 = hitP_3 + ngFace_0 * float3(0.0010000000474974513f) ;

#line 708
            _S136 = refl_0;

#line 708
            _S137 = _S188;


            bounce_0 = bounce_0 + 1U;

#line 570
            continue;
        }

#line 714
        if(bounce_0 > 0U)
        {

#line 714
            incEm_0 = true;

#line 714
        }
        else
        {

#line 714
            incEm_0 = includeEm0_0;

#line 714
        }

#line 714
        float3 _S189 = shadeSpecOpaqueHit_0(instIdx_3, hitP_3, ngFace_0, nFace_0, hitAlb_2, hitEm_3, hitMetal_3, incEm_0, camOrg_4, baseCell_4, useCache_1, bSeed_0, kernelContext_17);
        return _S137 * _S189;
    }
    return float3(0.0f) ;
}


#line 47
float lum_0(float3 c_2)
{

#line 47
    return dot(c_2, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 226
float3 clampFirefly_0(float3 c_3, float maxRad_0)
{
    if(maxRad_0 <= 0.0f)
    {

#line 229
        return c_3;
    }

#line 230
    float l_1 = lum_0(c_3);

#line 230
    float3 _S190;
    if(l_1 > maxRad_0)
    {

#line 231
        _S190 = c_3 * float3((maxRad_0 / l_1)) ;

#line 231
    }
    else
    {

#line 231
        _S190 = c_3;

#line 231
    }

#line 231
    return _S190;
}


#line 116
float G1_0(float cosT_0, float alpha_2)
{
    float a2_0 = alpha_2 * alpha_2;

    return 2.0f * cosT_0 / (cosT_0 + sqrt(a2_0 + (1.0f - a2_0) * (cosT_0 * cosT_0)));
}


#line 161
float3 spectralWeight_0(float u_3)
{
    float lam_1 = 660.0f - 220.0f * u_3;
    float dr_0 = (lam_1 - 615.0f) / 42.0f;
    float dv_0 = (lam_1 - 445.0f) / 16.0f;
    float dg_0 = (lam_1 - 540.0f) / 42.0f;
    float db_0 = (lam_1 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}


#line 722
[[kernel]] void rc_gather_spec(uint3 gid_0 [[threadgroup_position_in_grid]], uint3 ltid_0 [[thread_position_in_threadgroup]], uint device* rcSpecTileList_1 [[buffer(20)]], uint device* params_1 [[buffer(13)]], texture2d<uint, access::sample> curIds_1 [[texture(1)]], texture2d<float, access::read_write> texSpecOut_1 [[texture(3)]], float device* materials_1 [[buffer(5)]], uint device* rcParams_1 [[buffer(14)]], packed_float4 device* albedoDepth_1 [[buffer(12)]], texture2d<float, access::read_write> texIndirectOut_1 [[texture(2)]], texture2d<float, access::sample> curGuide_1 [[texture(0)]], uint device* lights_1 [[buffer(6)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(10)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* envPixels_1 [[buffer(9)]], float device* vnormals_1 [[buffer(11)]], float device* emitCdf_1 [[buffer(8)]], float device* emitters_1 [[buffer(7)]], uint device* hashKeys_1 [[buffer(15)]], float device* hashRadiance_1 [[buffer(17)]], uint device* hashAccum_1 [[buffer(16)]], float device* beautyOut_1 [[buffer(18)]], float device* lightingOut_1 [[buffer(19)]])
{

#line 722
    thread KernelContext_0 kernelContext_18;

#line 722
    (&kernelContext_18)->rcSpecTileList_0 = rcSpecTileList_1;

#line 722
    (&kernelContext_18)->params_0 = params_1;

#line 722
    (&kernelContext_18)->curIds_0 = curIds_1;

#line 722
    (&kernelContext_18)->texSpecOut_0 = texSpecOut_1;

#line 722
    (&kernelContext_18)->materials_0 = materials_1;

#line 722
    (&kernelContext_18)->rcParams_0 = rcParams_1;

#line 722
    (&kernelContext_18)->albedoDepth_0 = albedoDepth_1;

#line 722
    (&kernelContext_18)->texIndirectOut_0 = texIndirectOut_1;

#line 722
    (&kernelContext_18)->curGuide_0 = curGuide_1;

#line 722
    (&kernelContext_18)->lights_0 = lights_1;

#line 722
    (&kernelContext_18)->scene_0 = scene_1;

#line 722
    (&kernelContext_18)->instances_0 = instances_1;

#line 722
    (&kernelContext_18)->indices_0 = indices_1;

#line 722
    (&kernelContext_18)->positions_0 = positions_1;

#line 722
    (&kernelContext_18)->uvs_0 = uvs_1;

#line 722
    (&kernelContext_18)->texHeap_0 = texHeap_1;

#line 722
    (&kernelContext_18)->envPixels_0 = envPixels_1;

#line 722
    (&kernelContext_18)->vnormals_0 = vnormals_1;

#line 722
    (&kernelContext_18)->emitCdf_0 = emitCdf_1;

#line 722
    (&kernelContext_18)->emitters_0 = emitters_1;

#line 722
    (&kernelContext_18)->hashKeys_0 = hashKeys_1;

#line 722
    (&kernelContext_18)->hashRadiance_0 = hashRadiance_1;

#line 722
    (&kernelContext_18)->hashAccum_0 = hashAccum_1;

#line 722
    (&kernelContext_18)->beautyOut_0 = beautyOut_1;

#line 722
    (&kernelContext_18)->lightingOut_0 = lightingOut_1;

    uint packedTile_0 = rcSpecTileList_1[4U + gid_0.x];
    uint2 tid_0 = uint2(packedTile_0 & 65535U, packedTile_0 >> 16U) * uint2(8U)  + ltid_0.xy;
    uint w_1 = params_1[0U];
    uint h_1 = params_1[1U];
    uint _S191 = tid_0.x;

#line 728
    bool eligibleProbeSpec_0;

#line 728
    if(_S191 >= w_1)
    {

#line 728
        eligibleProbeSpec_0 = true;

#line 728
    }
    else
    {

#line 728
        eligibleProbeSpec_0 = (tid_0.y) >= h_1;

#line 728
    }

#line 728
    if(eligibleProbeSpec_0)
    {

#line 729
        return;
    }

    uint2 _S192 = tid_0.xy;

#line 732
    int3 _S193 = int3(uint3(_S192, 0U));

#line 732
    uint2 _S194 = (((&kernelContext_18)->curIds_0).read(vec<uint,2>(((_S193)).xy), uint(((_S193)).z)).xy);
    uint _S195 = _S194.x;

#line 733
    if(_S195 == 0U)
    {

#line 734
        return;
    }

#line 735
    uint mi_2 = (_S194.y - 1U) * 48U;
    int2 _S196 = int2(_S192);

#line 736
    float4 _S197 = (((&kernelContext_18)->texSpecOut_0).read(vec<uint,2>(((_S196)).xy)));
    float _S198 = (&kernelContext_18)->materials_0[mi_2 + 6U];
    float _S199 = (&kernelContext_18)->materials_0[mi_2 + 7U];
    float _S200 = _S197.w;

#line 739
    float rough_0;

#line 739
    float metallic_0;

#line 739
    if(_S200 >= 0.0f)
    {
        uint packedRM_0 = uint(round(_S200));

        float _S201 = float((packedRM_0 >> 6U) & 31U) * 0.032258063554763794f;

#line 743
        rough_0 = float(packedRM_0 & 63U) * 0.01587301678955555f;

#line 743
        metallic_0 = _S201;

#line 739
    }
    else
    {

#line 739
        rough_0 = _S199;

#line 739
        metallic_0 = _S198;

#line 739
    }

#line 745
    float transmission_0 = (&kernelContext_18)->materials_0[mi_2 + 8U];
    float coat_0 = (&kernelContext_18)->materials_0[mi_2 + 15U];
    float coatRough_0 = (&kernelContext_18)->materials_0[mi_2 + 16U];
    float sss_0 = (&kernelContext_18)->materials_0[mi_2 + 24U];
    float volDensity_0 = (&kernelContext_18)->materials_0[mi_2 + 31U];

    uint giFlags_0 = (&kernelContext_18)->params_0[52U];
    bool useSpec_0 = (giFlags_0 & 2U) != 0U;
    bool probeRoughSpecOn_0 = ((&kernelContext_18)->rcParams_0[8U] & 8U) != 0U;
    bool _S202 = coat_0 > 0.34999999403953552f;

#line 754
    float effRoughGlobal_0;

#line 754
    if(_S202)
    {

#line 754
        effRoughGlobal_0 = min(rough_0, coatRough_0);

#line 754
    }
    else
    {

#line 754
        effRoughGlobal_0 = rough_0;

#line 754
    }
    if(useSpec_0)
    {

#line 755
        eligibleProbeSpec_0 = probeRoughSpecOn_0;

#line 755
    }
    else
    {

#line 755
        eligibleProbeSpec_0 = false;

#line 755
    }

#line 755
    if(eligibleProbeSpec_0)
    {

#line 755
        eligibleProbeSpec_0 = transmission_0 < 0.0099999997764825821f;

#line 755
    }
    else
    {

#line 755
        eligibleProbeSpec_0 = false;

#line 755
    }

#line 755
    if(eligibleProbeSpec_0)
    {

#line 755
        eligibleProbeSpec_0 = coat_0 <= 0.10000000149011612f;

#line 755
    }
    else
    {

#line 755
        eligibleProbeSpec_0 = false;

#line 755
    }

#line 755
    if(eligibleProbeSpec_0)
    {

#line 755
        eligibleProbeSpec_0 = effRoughGlobal_0 >= 0.23999999463558197f;

#line 755
    }
    else
    {

#line 755
        eligibleProbeSpec_0 = false;

#line 755
    }

#line 755
    if(eligibleProbeSpec_0)
    {

#line 755
        eligibleProbeSpec_0 = effRoughGlobal_0 < 0.81999999284744263f;

#line 755
    }
    else
    {

#line 755
        eligibleProbeSpec_0 = false;

#line 755
    }

#line 755
    float probeSpecBlend_0;
    if(eligibleProbeSpec_0)
    {

#line 756
        probeSpecBlend_0 = smoothstep(0.23999999463558197f, 0.36000001430511475f, effRoughGlobal_0);

#line 756
    }
    else
    {

#line 756
        probeSpecBlend_0 = 0.0f;

#line 756
    }
    if(useSpec_0)
    {

#line 757
        eligibleProbeSpec_0 = probeSpecBlend_0 < 0.99900001287460327f;

#line 757
    }
    else
    {

#line 757
        eligibleProbeSpec_0 = false;

#line 757
    }

#line 757
    bool willTraceSpec_0;

#line 757
    if(eligibleProbeSpec_0)
    {

#line 757
        if(rough_0 < 0.44999998807907104f)
        {

#line 757
            eligibleProbeSpec_0 = true;

#line 757
        }
        else
        {

#line 757
            eligibleProbeSpec_0 = metallic_0 > 0.25f;

#line 757
        }

#line 757
        if(eligibleProbeSpec_0)
        {

#line 757
            eligibleProbeSpec_0 = true;

#line 757
        }
        else
        {

#line 757
            eligibleProbeSpec_0 = coat_0 > 0.10000000149011612f;

#line 757
        }

#line 757
        if(eligibleProbeSpec_0)
        {

#line 757
            eligibleProbeSpec_0 = true;

#line 757
        }
        else
        {

#line 757
            eligibleProbeSpec_0 = transmission_0 > 0.0099999997764825821f;

#line 757
        }

#line 757
        willTraceSpec_0 = eligibleProbeSpec_0;

#line 757
    }
    else
    {

#line 757
        willTraceSpec_0 = false;

#line 757
    }
    bool _S203 = transmission_0 > 0.0010000000474974513f;

#line 758
    bool needTrans_0;

#line 758
    if(_S203)
    {

#line 758
        needTrans_0 = metallic_0 < 0.99900001287460327f;

#line 758
    }
    else
    {

#line 758
        needTrans_0 = false;

#line 758
    }

#line 758
    bool needSss_0;
    if(sss_0 > 0.0010000000474974513f)
    {

#line 759
        needSss_0 = volDensity_0 <= 0.0f;

#line 759
    }
    else
    {

#line 759
        needSss_0 = false;

#line 759
    }
    if(!willTraceSpec_0)
    {

#line 760
        eligibleProbeSpec_0 = !needTrans_0;

#line 760
    }
    else
    {

#line 760
        eligibleProbeSpec_0 = false;

#line 760
    }

#line 760
    if(eligibleProbeSpec_0)
    {

#line 760
        eligibleProbeSpec_0 = !needSss_0;

#line 760
    }
    else
    {

#line 760
        eligibleProbeSpec_0 = false;

#line 760
    }

#line 760
    if(eligibleProbeSpec_0)
    {

#line 761
        return;
    }
    uint pixel_0 = tid_0.y * w_1 + _S191;

#line 763
    float4 _S204 = float4(*((&kernelContext_18)->albedoDepth_0+pixel_0)) ;

    float depth_0 = _S204.w;
    if(depth_0 <= 0.0f)
    {

#line 767
        return;
    }
    float4 _S205 = (((&kernelContext_18)->texIndirectOut_0).read(vec<uint,2>(((_S196)).xy)));
    uint packedAux_0 = uint(max(_S205.w, 0.0f) + 0.5f);
    float giW_0 = float((packedAux_0 >> 5U) & 31U) * 0.032258063554763794f;
    float specBentAo_0 = float(packedAux_0 & 31U) * 0.032258063554763794f;
    if(giW_0 <= 0.0010000000474974513f)
    {

#line 773
        eligibleProbeSpec_0 = !needTrans_0;

#line 773
    }
    else
    {

#line 773
        eligibleProbeSpec_0 = false;

#line 773
    }

#line 773
    if(eligibleProbeSpec_0)
    {

#line 774
        return;
    }

    float3 n_9 = normalize((((&kernelContext_18)->curGuide_0).read(vec<uint,2>(((_S193)).xy), uint(((_S193)).z))).xyz);
    float3 albedo_0 = _S204.xyz;
    float _S206 = max((&kernelContext_18)->materials_0[mi_2 + 9U], 1.0010000467300415f);
    float dispersion_1 = (&kernelContext_18)->materials_0[mi_2 + 21U];

#line 780
    float _S207 = pf_0(2U, &kernelContext_18);

#line 780
    float _S208 = pf_0(59U, &kernelContext_18);

#line 786
    thread float3 rayOrg_0;
    thread float3 camDir_1;

#line 787
    float3 _S209 = pixelRay_0(float2(_S192) + float2(0.5f) , w_1, h_1, _S207, float(w_1) / float(h_1) * max(_S208, 9.9999997473787516e-05f), ((&kernelContext_18)->params_0[58U] & 1U) != 0U, &rayOrg_0, &camDir_1, &kernelContext_18);


    float3 p_2 = rayOrg_0 + _S209 * float3((depth_0 / max(- camDir_1.z, 9.9999997473787516e-05f))) ;
    float3 wo_1 = - _S209;
    float _S210 = max(dot(wo_1, n_9), 9.9999997473787516e-05f);

    uint frameIdx_0 = (&kernelContext_18)->params_0[4U];
    bool useCache_2 = (giFlags_0 & 4U) != 0U;

#line 795
    float _S211 = pf_0(53U, &kernelContext_18);
    float _S212 = max(_S211, 0.05000000074505806f);

#line 796
    float _S213 = pf_0(54U, &kernelContext_18);

#line 796
    float _S214 = pf_0(57U, &kernelContext_18);

    float _S215 = max(_S214, 0.0f);
    bool multiscatter_0 = (&kernelContext_18)->params_0[10U] != 0U;

#line 799
    float _S216 = pf_0(24U, &kernelContext_18);

#line 799
    float _S217 = pf_0(28U, &kernelContext_18);

#line 799
    float _S218 = pf_0(32U, &kernelContext_18);
    float3 camOrg_5 = float3(_S216, _S217, _S218);

    float _S219 = max(rough_0 * rough_0, 0.0010000000474974513f);
    float _S220 = max(coatRough_0 * coatRough_0, 0.0010000000474974513f);
    float fSel_0 = fresnelDielectric_0(_S210, _S206);
    if(multiscatter_0)
    {

#line 805
        eligibleProbeSpec_0 = transmission_0 < 1.0f;

#line 805
    }
    else
    {

#line 805
        eligibleProbeSpec_0 = false;

#line 805
    }

#line 805
    float fSelEval_0;
    if(eligibleProbeSpec_0)
    {

#line 806
        float _S221 = ggxAlbedo_0(_S210, _S219, &kernelContext_18);

#line 806
        fSelEval_0 = fSel_0 * _S221;

#line 806
    }
    else
    {

#line 806
        fSelEval_0 = fSel_0;

#line 806
    }

    float coatP_0 = coat_0 * fresnelDielectric_0(_S210, 1.5f);
    if(multiscatter_0)
    {

#line 809
        eligibleProbeSpec_0 = coat_0 > 0.0f;

#line 809
    }
    else
    {

#line 809
        eligibleProbeSpec_0 = false;

#line 809
    }

#line 809
    float coatAtten_0;
    if(eligibleProbeSpec_0)
    {

#line 810
        float _S222 = ggxAlbedo_0(_S210, _S220, &kernelContext_18);

#line 810
        coatAtten_0 = coatP_0 * _S222;

#line 810
    }
    else
    {

#line 810
        coatAtten_0 = coatP_0;

#line 810
    }

    float _S223 = 1.0f - metallic_0;

#line 812
    float _S224 = 1.0f - coatAtten_0;

#line 812
    float kD_0 = _S223 * (1.0f - transmission_0) * (1.0f - fSelEval_0) * _S224;


    float3 _S225 = float3(0.0f) ;
    if(needSss_0)
    {

#line 816
        eligibleProbeSpec_0 = kD_0 > 0.0010000000474974513f;

#line 816
    }
    else
    {

#line 816
        eligibleProbeSpec_0 = false;

#line 816
    }

#line 816
    if(eligibleProbeSpec_0)
    {

#line 816
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 816
    }
    else
    {

#line 816
        eligibleProbeSpec_0 = false;

#line 816
    }

#line 816
    float effRough_0;

#line 816
    uint band_0;

#line 816
    float3 hT_0;

#line 816
    float3 dispSum_0;

#line 816
    float3 addedSpec_0;

#line 816
    float3 sssAdd_0;

#line 816
    if(eligibleProbeSpec_0)
    {

        float3 _S226 = float3(0.0010000000474974513f) ;

#line 819
        float3 aSss_0 = clamp(albedo_0, _S226, float3(0.99900001287460327f) );

        float3 sssDiffLen_0 = float3((&kernelContext_18)->materials_0[mi_2 + 25U], (&kernelContext_18)->materials_0[mi_2 + 26U], (&kernelContext_18)->materials_0[mi_2 + 27U]) * rsqrt(max(float3(1.0f)  - (float3(1.0f)  - exp(aSss_0 * (float3(-5.094059944152832f)  + aSss_0 * (float3(2.6118800640106201f)  - aSss_0 * float3(4.3180499076843262f) )))), float3(0.014999999664723873f) )) * float3(1.1499999761581421f) ;
        float _S227 = max(sssDiffLen_0.x, max(sssDiffLen_0.y, sssDiffLen_0.z));
        if(_S227 > 9.9999997473787516e-05f)
        {
            uint targetInst_0 = _S195 - 1U;

#line 825
            uint _S228 = recvMask_0(targetInst_0, &kernelContext_18);

            uint _S229 = (&kernelContext_18)->params_0[5U];

#line 827
            band_0 = 0U;

#line 827
            hT_0 = _S225;
            for(;;)
            {

#line 828
                if(band_0 < _S229)
                {
                }
                else
                {

#line 828
                    break;
                }
                uint o_4 = band_0 * 20U;
                uint kind_1 = (&kernelContext_18)->lights_0[o_4];
                if(kind_1 == 3U)
                {

#line 832
                    eligibleProbeSpec_0 = true;

#line 832
                }
                else
                {

#line 832
                    eligibleProbeSpec_0 = ((&kernelContext_18)->lights_0[o_4 + 14U] & _S228) == 0U;

#line 832
                }

#line 832
                if(eligibleProbeSpec_0)
                {

#line 832
                    sssAdd_0 = hT_0;
                    band_0 = band_0 + 1U;

#line 833
                    hT_0 = sssAdd_0;

#line 828
                    continue;
                }

#line 834
                float3 col_1 = float3((as_type<float>(((&kernelContext_18)->lights_0[o_4 + 1U]))), (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 2U]))), (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 3U])))) * float3((as_type<float>(((&kernelContext_18)->lights_0[o_4 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>(((&kernelContext_18)->lights_0[o_4 + 5U]))), (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 6U]))), (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 7U]))));



                if(kind_1 == 1U)
                {

#line 839
                    dispSum_0 = - normalize(vec_1);

#line 839
                    effRough_0 = 1.00000001504746622e+30f;

#line 839
                    addedSpec_0 = col_1;

#line 839
                }
                else
                {

#line 847
                    float3 toL_2 = vec_1 - p_2;
                    float d2_0 = dot(toL_2, toL_2);
                    float dist_3 = sqrt(d2_0);
                    float3 wi_3 = toL_2 / float3(max(dist_3, 9.9999997473787516e-06f)) ;
                    float3 liRad_2 = col_1 / float3(max(d2_0, 9.9999997473787516e-05f)) ;
                    uint _S230 = o_4 + 15U;

#line 852
                    if((&kernelContext_18)->lights_0[_S230] != 0U)
                    {

#line 852
                        float _S231 = iesFactor_0((&kernelContext_18)->lights_0[_S230] - 1U, - wi_3, &kernelContext_18);

#line 852
                        dispSum_0 = liRad_2 * float3(_S231) ;

#line 852
                    }
                    else
                    {

#line 852
                        dispSum_0 = liRad_2;

#line 852
                    }

                    if(kind_1 == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>(((&kernelContext_18)->lights_0[o_4 + 8U]))), (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 9U]))), (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 10U])))), - wi_3) * (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 11U]))) + (as_type<float>(((&kernelContext_18)->lights_0[o_4 + 12U]))));

#line 857
                        addedSpec_0 = dispSum_0 * float3((att_1 * att_1)) ;

#line 854
                    }
                    else
                    {

#line 854
                        addedSpec_0 = dispSum_0;

#line 854
                    }

#line 854
                    dispSum_0 = wi_3;

#line 854
                    effRough_0 = dist_3;

#line 839
                }

#line 861
                if((dot(n_9, dispSum_0)) < 0.05000000074505806f)
                {
                    thread RayDesc_0 sr_0;
                    (&sr_0)->Origin_0 = p_2 - n_9 * float3(0.0040000001899898052f) ;
                    (&sr_0)->Direction_0 = dispSum_0;
                    (&sr_0)->TMin_0 = 0.0f;
                    (&sr_0)->TMax_0 = _S227 * 3.0f;
                    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> sq_0;
                    (&sq_0)->reset({ (sr_0.Origin_0), (sr_0.Direction_0), (sr_0.TMin_0), (sr_0.TMax_0) }, ((&kernelContext_18)->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                    for(;;)
                    {

#line 870
                        bool _S232 = ((&sq_0)->next());

#line 870
                        if(_S232)
                        {
                        }
                        else
                        {

#line 870
                            break;
                        }

#line 870
                    }
                    uint _S233 = (_slang_committed_intersection_type_to_uint((&sq_0)->get_committed_intersection_type()));

#line 871
                    if(_S233 == 1U)
                    {

#line 871
                        uint _S234 = ((&sq_0)->get_committed_instance_id());

#line 871
                        needSss_0 = _S234 == targetInst_0;

#line 871
                    }
                    else
                    {

#line 871
                        needSss_0 = false;

#line 871
                    }

#line 871
                    if(needSss_0)
                    {
                        float thick_0 = ((&sq_0)->get_committed_distance());
                        if(thick_0 > 0.0040000001899898052f)
                        {
                            uint ei_0 = targetInst_0 * 16U;
                            uint _S235 = (&kernelContext_18)->instances_0[ei_0 + 1U];

#line 877
                            uint _S236 = ((&sq_0)->get_committed_primitive_id());

#line 877
                            uint etri_0 = _S235 + 3U * _S236;
                            uint evo_0 = (&kernelContext_18)->instances_0[ei_0];

#line 878
                            InstXform_0 _S237 = loadInstXform_0(ei_0 + 4U, &kernelContext_18);

#line 878
                            float3 _S238 = vertexPos_0((&kernelContext_18)->indices_0[etri_0] + evo_0, &kernelContext_18);

#line 878
                            thread InstXform_0 _S239 = _S237;

#line 878
                            float3 _S240 = xformPoint_0(&_S239, _S238);

#line 878
                            float3 _S241 = vertexPos_0((&kernelContext_18)->indices_0[etri_0 + 1U] + evo_0, &kernelContext_18);

#line 878
                            thread InstXform_0 _S242 = _S237;

#line 878
                            float3 _S243 = xformPoint_0(&_S242, _S241);

#line 878
                            float3 _S244 = vertexPos_0((&kernelContext_18)->indices_0[etri_0 + 2U] + evo_0, &kernelContext_18);

#line 878
                            thread InstXform_0 _S245 = _S237;

#line 878
                            float3 _S246 = xformPoint_0(&_S245, _S244);

#line 883
                            float3 nExit_0 = normalize(cross(_S243 - _S240, _S246 - _S240));
                            if((dot(dispSum_0, nExit_0)) > 0.0f)
                            {

#line 884
                                float _S247 = shadowSimple_0((&sr_0)->Origin_0 + dispSum_0 * float3(thick_0)  + nExit_0 * float3(0.0030000000260770321f) , dispSum_0, effRough_0 * 0.99900001287460327f, &kernelContext_18);



                                if(_S247 > 0.0f)
                                {

#line 888
                                    sssAdd_0 = hT_0 + float3(kD_0)  * albedo_0 / float3(3.1415927410125732f)  * float3(sss_0)  * exp(float3(- thick_0)  / max(sssDiffLen_0, _S226)) * float3(_S247)  * float3((0.30000001192092896f + 0.69999998807907104f * saturate(dot(nExit_0, dispSum_0))))  * addedSpec_0;

#line 888
                                }
                                else
                                {

#line 888
                                    sssAdd_0 = hT_0;

#line 888
                                }

#line 884
                            }
                            else
                            {

#line 884
                                sssAdd_0 = hT_0;

#line 884
                            }

#line 874
                        }
                        else
                        {

#line 874
                            sssAdd_0 = hT_0;

#line 874
                        }

#line 871
                    }
                    else
                    {

#line 871
                        sssAdd_0 = hT_0;

#line 871
                    }

#line 861
                }
                else
                {

#line 861
                    sssAdd_0 = hT_0;

#line 861
                }

#line 828
                band_0 = band_0 + 1U;

#line 828
                hT_0 = sssAdd_0;

#line 828
            }

#line 828
            sssAdd_0 = hT_0;

#line 823
        }
        else
        {

#line 823
            sssAdd_0 = _S225;

#line 823
        }

#line 900
        if(any(sssAdd_0 > _S225))
        {

#line 901
            (&kernelContext_18)->texIndirectOut_0.write(float4(_S205.xyz + float3(giW_0)  * sssAdd_0, 0.0f),_S192);

#line 900
        }

#line 816
    }
    else
    {

#line 816
        sssAdd_0 = _S225;

#line 816
    }

#line 906
    float specMaxRad_0 = _S213 * 4.0f;
    uint seed_4 = pixel_0 * 1973U + frameIdx_0 * 9277U + 26699U;

    if(willTraceSpec_0)
    {

#line 909
        eligibleProbeSpec_0 = giW_0 > 0.0010000000474974513f;

#line 909
    }
    else
    {

#line 909
        eligibleProbeSpec_0 = false;

#line 909
    }

#line 909
    float3 wiTrans_0;

#line 909
    if(eligibleProbeSpec_0)
    {
        if(_S202)
        {

#line 911
            effRough_0 = min(rough_0, coatRough_0);

#line 911
        }
        else
        {

#line 911
            effRough_0 = rough_0;

#line 911
        }
        float _S248 = max(effRough_0 * effRough_0, 0.0010000000474974513f);
        float2 bnSpec_0 = rcBlueNoise2_0(_S192, frameIdx_0, 3U);
        if(effRough_0 < 0.02500000037252903f)
        {

#line 914
            hT_0 = n_9;

#line 914
        }
        else
        {

#line 914
            hT_0 = sampleVndfWorld_0(wo_1, n_9, _S248, bnSpec_0.x, bnSpec_0.y);

#line 914
        }
        float3 _S249 = - wo_1;

#line 915
        float3 wiSpec_0 = reflect(_S249, hT_0);
        if((dot(wiSpec_0, n_9)) <= 0.0f)
        {

#line 916
            dispSum_0 = reflect(_S249, n_9);

#line 916
        }
        else
        {

#line 916
            dispSum_0 = wiSpec_0;

#line 916
        }

        float wiN_0 = dot(dispSum_0, n_9);
        if(wiN_0 > 0.0f)
        {


            float3 _S250 = float3(1.0f) ;

#line 923
            float3 _S251 = traceSpecularChain_0(p_2 + n_9 * float3(max(_S212 * 0.019999999552965164f, 0.0020000000949949026f)) , dispSum_0, _S250, camOrg_5, _S212, useCache_2, seed_4 + 53U, -1.0f, effRough_0 < 0.059999998658895493f, &kernelContext_18);
            float3 specRad_0 = clampFirefly_0(max(_S251, _S225), specMaxRad_0);

            float _S252 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);

#line 926
            float gBase_0;
            if(rough_0 < 0.02500000037252903f)
            {

#line 927
                gBase_0 = 1.0f;

#line 927
            }
            else
            {

#line 927
                gBase_0 = G1_0(wiN_0, _S219);

#line 927
            }

#line 927
            float gCoat_0;
            if(coatRough_0 < 0.02500000037252903f)
            {

#line 928
                gCoat_0 = 1.0f;

#line 928
            }
            else
            {

#line 928
                gCoat_0 = G1_0(wiN_0, _S220);

#line 928
            }
            if(multiscatter_0)
            {

#line 929
                eligibleProbeSpec_0 = metallic_0 > 0.0f;

#line 929
            }
            else
            {

#line 929
                eligibleProbeSpec_0 = false;

#line 929
            }

#line 929
            if(eligibleProbeSpec_0)
            {

#line 929
                eligibleProbeSpec_0 = rough_0 >= 0.02500000037252903f;

#line 929
            }
            else
            {

#line 929
                eligibleProbeSpec_0 = false;

#line 929
            }
            if(eligibleProbeSpec_0)
            {

#line 930
                float _S253 = ggxAlbedo_0(_S210, _S219, &kernelContext_18);

#line 930
                addedSpec_0 = float3(1.0f)  + albedo_0 * float3((1.0f / max(_S253, 0.05000000074505806f) - 1.0f)) ;

#line 930
            }
            else
            {

#line 930
                addedSpec_0 = _S250;

#line 930
            }

            if(_S203)
            {

#line 932
                eligibleProbeSpec_0 = dispersion_1 > 9.9999997473787516e-05f;

#line 932
            }
            else
            {

#line 932
                eligibleProbeSpec_0 = false;

#line 932
            }
            if(eligibleProbeSpec_0)
            {

#line 933
                wiTrans_0 = float3(fresnelDielectric_0(_S252, dispersiveIor_0(_S206, dispersion_1, 0.25f)), fresnelDielectric_0(_S252, dispersiveIor_0(_S206, dispersion_1, 0.5f)), fresnelDielectric_0(_S252, dispersiveIor_0(_S206, dispersion_1, 0.77999997138977051f)));

#line 933
            }
            else
            {

#line 933
                wiTrans_0 = float3(fresnelDielectric_0(_S252, _S206)) ;

#line 933
            }

#line 940
            float3 F_0 = mix(wiTrans_0, schlick_0(albedo_0, _S252) * addedSpec_0, float3(metallic_0) ) * float3(gBase_0)  * float3(_S224)  + float3((coat_0 * fresnelDielectric_0(_S252, 1.5f) * gCoat_0)) ;

#line 940
            float specAo_0;

            if(specBentAo_0 < 0.99900001287460327f)
            {

#line 942
                specAo_0 = mix(1.0f, saturate(pow(_S210 + specBentAo_0, exp2(-16.0f * effRough_0 - 1.0f)) - 1.0f + specBentAo_0), clamp(_S215 * 0.64999997615814209f, 0.0f, 1.0f));

#line 942
            }
            else
            {

#line 942
                specAo_0 = 1.0f;

#line 942
            }

#line 942
            addedSpec_0 = F_0 * specRad_0 * float3(specAo_0)  * float3((1.0f - probeSpecBlend_0)) ;

#line 919
        }
        else
        {

#line 919
            addedSpec_0 = _S225;

#line 919
        }

#line 909
    }
    else
    {

#line 909
        addedSpec_0 = _S225;

#line 909
    }

#line 948
    if(needTrans_0)
    {
        float2 bnTr_0 = rcBlueNoise2_0(_S192, frameIdx_0, 4U);
        if(rough_0 > 0.019999999552965164f)
        {

#line 951
            hT_0 = sampleVndfWorld_0(wo_1, n_9, _S219, bnTr_0.x, bnTr_0.y);

#line 951
        }
        else
        {

#line 951
            hT_0 = n_9;

#line 951
        }
        if((dot(wo_1, hT_0)) <= 0.0f)
        {

#line 952
            hT_0 = n_9;

#line 952
        }
        float _S254 = max(dot(wo_1, hT_0), 9.9999997473787516e-05f);
        float3 transOrg_0 = p_2 - n_9 * float3(max(_S212 * 0.019999999552965164f, 0.0020000000949949026f)) ;

        if(dispersion_1 > 9.9999997473787516e-05f)
        {
            float _S255 = fract(rcBlueNoise2_0(_S192, frameIdx_0, 5U).x + float(frameIdx_0) * 0.6180340051651001f);

#line 958
            band_0 = 0U;

#line 958
            dispSum_0 = _S225;

            for(;;)
            {

#line 960
                if(band_0 < 3U)
                {
                }
                else
                {

#line 960
                    break;
                }
                float uLam_0 = (float(band_0) + _S255) * 0.3333333432674408f;
                float iorL_0 = dispersiveIor_0(_S206, dispersion_1, uLam_0);
                float fEntry_0 = fresnelDielectric_0(_S254, iorL_0);
                float r_3 = 1.0f / iorL_0;
                float _S256 = r_3 * r_3;

#line 966
                float k_2 = 1.0f - _S256 * (1.0f - _S254 * _S254);
                if(k_2 > 0.0f)
                {
                    float3 _S257 = - wo_1 * float3(r_3) ;

#line 969
                    float3 wiTrans_1 = normalize(_S257 + float3((r_3 * _S254 - sqrt(k_2)))  * hT_0);
                    if((dot(wiTrans_1, n_9)) >= 0.0f)
                    {

#line 970
                        wiTrans_0 = normalize(_S257 + float3((r_3 * _S210 - sqrt(max(1.0f - _S256 * (1.0f - _S210 * _S210), 0.0f))))  * n_9);

#line 970
                    }
                    else
                    {

#line 970
                        wiTrans_0 = wiTrans_1;

#line 970
                    }

#line 970
                    float3 _S258 = traceSpecularChain_0(transOrg_0, wiTrans_0, albedo_0 * float3(_S223)  * float3(transmission_0)  * float3((1.0f - fEntry_0))  * float3(_S256) , camOrg_5, _S212, useCache_2, seed_4 + 193U + band_0 * 71U, uLam_0, true, &kernelContext_18);

#line 970
                    dispSum_0 = dispSum_0 + spectralWeight_0(uLam_0) * float3(0.3333333432674408f)  * max(_S258, _S225);

#line 967
                }

#line 960
                band_0 = band_0 + 1U;

#line 960
            }

#line 960
            addedSpec_0 = addedSpec_0 + clampFirefly_0(dispSum_0, specMaxRad_0);

#line 956
        }
        else
        {

#line 985
            float fEntry_1 = fresnelDielectric_0(_S254, _S206);
            float r_4 = 1.0f / _S206;
            float _S259 = r_4 * r_4;

#line 987
            float k_3 = 1.0f - _S259 * (1.0f - _S254 * _S254);
            if(k_3 > 0.0f)
            {
                float3 _S260 = - wo_1 * float3(r_4) ;

#line 990
                float3 wiTrans_2 = normalize(_S260 + float3((r_4 * _S254 - sqrt(k_3)))  * hT_0);
                if((dot(wiTrans_2, n_9)) >= 0.0f)
                {

#line 991
                    dispSum_0 = normalize(_S260 + float3((r_4 * _S210 - sqrt(max(1.0f - _S259 * (1.0f - _S210 * _S210), 0.0f))))  * n_9);

#line 991
                }
                else
                {

#line 991
                    dispSum_0 = wiTrans_2;

#line 991
                }

#line 991
                float3 _S261 = traceSpecularChain_0(transOrg_0, dispSum_0, albedo_0 * float3(_S223)  * float3(transmission_0)  * float3((1.0f - fEntry_1))  * float3(_S259) , camOrg_5, _S212, useCache_2, seed_4 + 193U, -1.0f, true, &kernelContext_18);

#line 991
                addedSpec_0 = addedSpec_0 + clampFirefly_0(max(_S261, _S225), specMaxRad_0);

#line 988
            }

#line 956
        }

#line 948
    }

#line 1004
    float3 finalSpecAdd_0 = float3(giW_0)  * addedSpec_0;
    bool _S262 = any(finalSpecAdd_0 > _S225);

#line 1005
    if(_S262)
    {

#line 1006
        (&kernelContext_18)->texSpecOut_0.write(float4(_S197.xyz + finalSpecAdd_0, 0.0f),_S192);

#line 1005
    }


    if((&kernelContext_18)->params_0[47U] == 0U)
    {

#line 1008
        if(any(sssAdd_0 > _S225))
        {

#line 1008
            eligibleProbeSpec_0 = true;

#line 1008
        }
        else
        {

#line 1008
            eligibleProbeSpec_0 = _S262;

#line 1008
        }

#line 1008
    }
    else
    {

#line 1008
        eligibleProbeSpec_0 = false;

#line 1008
    }

#line 1008
    if(eligibleProbeSpec_0)
    {
        uint _S263 = 3U * pixel_0;

#line 1010
        float device* _S264 = (&kernelContext_18)->beautyOut_0+_S263;

#line 1010
        float _S265 = giW_0 * sssAdd_0.x;

#line 1010
        float _S266 = finalSpecAdd_0.x;

#line 1010
        *_S264 = *_S264 + (_S265 + _S266);
        float device* _S267 = (&kernelContext_18)->beautyOut_0+(_S263 + 1U);

#line 1011
        float _S268 = giW_0 * sssAdd_0.y;

#line 1011
        float _S269 = finalSpecAdd_0.y;

#line 1011
        *_S267 = *_S267 + (_S268 + _S269);
        float device* _S270 = (&kernelContext_18)->beautyOut_0+(_S263 + 2U);

#line 1012
        float _S271 = giW_0 * sssAdd_0.z;

#line 1012
        float _S272 = finalSpecAdd_0.z;

#line 1012
        *_S270 = *_S270 + (_S271 + _S272);
        if((&kernelContext_18)->params_0[12U] != 0U)
        {
            uint lo_1 = 89U * pixel_0;
            float device* _S273 = (&kernelContext_18)->lightingOut_0+(lo_1 + 3U);

#line 1016
            *_S273 = *_S273 + _S265;
            float device* _S274 = (&kernelContext_18)->lightingOut_0+(lo_1 + 4U);

#line 1017
            *_S274 = *_S274 + _S268;
            float device* _S275 = (&kernelContext_18)->lightingOut_0+(lo_1 + 5U);

#line 1018
            *_S275 = *_S275 + _S271;
            float device* _S276 = (&kernelContext_18)->lightingOut_0+(lo_1 + 6U);

#line 1019
            *_S276 = *_S276 + _S266;
            float device* _S277 = (&kernelContext_18)->lightingOut_0+(lo_1 + 7U);

#line 1020
            *_S277 = *_S277 + _S269;
            float device* _S278 = (&kernelContext_18)->lightingOut_0+(lo_1 + 8U);

#line 1021
            *_S278 = *_S278 + _S272;

#line 1013
        }

#line 1008
    }

#line 1024
    return;
}

