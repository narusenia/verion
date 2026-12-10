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
            

#line 1368 "core.meta.slang"
float float_getPi_0()
{

#line 1368
    return 3.1415927410125732f;
}


#line 10545 "hlsl.meta.slang"
float degrees_0(float x_0)
{

#line 10556
    return x_0 * (180.0f / float_getPi_0());
}


#line 73 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}

struct Rng_0
{
    uint state_0;
};


#line 83
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S1 = pcg_0(this_0->state_0);

#line 85
    this_0->state_0 = _S1;
    return float(_S1 >> 8U) * 5.9604644775390625e-08f;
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


#line 59 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* nrcSamples_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* vnormals_0;
    float device* materials_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* lights_0;
    float device* emitCdf_0;
    float device* emitters_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* envPixels_0;
    float device* restir_0;
};


#line 90
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 90
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 476
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 604
struct PathState_0
{
    float3 org_0;
    float3 dir_0;
    float3 thr_0;
    uint rng_0;
    uint cls_0;
    int chan_0;
    float pathLen_0;
    bool misPrev_0;
    bool gi_0;
    bool restir_1;
    float qPrev_0;
    uint prevInst_0;
    float visLit_0;
    float visTotal_0;
    Parts_0 parts_0;
};


#line 633
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_1)
{
    uint w_1 = kernelContext_1->params_0[int(0)];
    uint h_0 = kernelContext_1->params_0[int(1)];

    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0((py_0 * w_1 + px_0) ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_1->params_0[int(43)] * 1759714724U)));

#line 639
    float _S2 = pf_0(2U, kernelContext_1);

    float _S3 = float(w_1);

#line 641
    float _S4 = float(h_0);

#line 641
    float aspect_0 = _S3 / _S4;
    float _S5 = float(px_0);

#line 642
    float _S6 = Rng_next_0(&rng_1);

#line 642
    float _S7 = 2.0f * (_S5 + _S6) / _S3 - 1.0f;

#line 642
    float _S8 = pf_0(39U, kernelContext_1);

#line 642
    float u_0 = (_S7 + _S8) * aspect_0 * _S2;
    float _S9 = float(py_0);

#line 643
    float _S10 = Rng_next_0(&rng_1);

#line 643
    float _S11 = 1.0f - 2.0f * (_S9 + _S10) / _S4;

#line 643
    float _S12 = pf_0(40U, kernelContext_1);
    float3 _S13 = float3(u_0, (_S11 + _S12) * _S2, -1.0f);

#line 644
    float _S14 = pf_0(4U, kernelContext_1);

#line 644
    float3 focal_0 = _S13 * float3(_S14) ;

#line 644
    float _S15 = pf_0(3U, kernelContext_1);
    float _S16 = Rng_next_0(&rng_1);

#line 645
    float lensR_0 = _S15 * sqrt(_S16);
    float _S17 = Rng_next_0(&rng_1);

#line 646
    float lensA_0 = 6.2831854820251465f * _S17;
    float _S18 = lensR_0 * cos(lensA_0);

#line 647
    float _S19 = lensR_0 * sin(lensA_0);
    float3 _S20 = normalize(focal_0 - float3(_S18, _S19, 0.0f));
    thread PathState_0 s_1;

#line 649
    uint r_0 = 0U;
    for(;;)
    {

#line 650
        if(r_0 < 3U)
        {
        }
        else
        {

#line 650
            break;
        }
        uint _S21 = 4U * r_0;

#line 652
        uint _S22 = 8U + _S21;

#line 652
        uint _S23 = 9U + _S21;

#line 652
        uint _S24 = 10U + _S21;

#line 652
        (&s_1)->org_0[r_0] = (as_type<float>((kernelContext_1->params_0[_S22]))) * _S18 + (as_type<float>((kernelContext_1->params_0[_S23]))) * _S19 + (as_type<float>((kernelContext_1->params_0[_S24]))) * 0.0f + (as_type<float>((kernelContext_1->params_0[11U + _S21])));
        (&s_1)->dir_0[r_0] = (as_type<float>((kernelContext_1->params_0[_S22]))) * _S20.x + (as_type<float>((kernelContext_1->params_0[_S23]))) * _S20.y + (as_type<float>((kernelContext_1->params_0[_S24]))) * _S20.z;

#line 650
        r_0 = r_0 + 1U;

#line 650
    }

#line 655
    (&s_1)->dir_0 = normalize((&s_1)->dir_0);
    (&s_1)->thr_0 = float3(1.0f) ;
    (&s_1)->rng_0 = (&rng_1)->state_0;
    (&s_1)->cls_0 = 0U;
    (&s_1)->chan_0 = int(-1);
    (&s_1)->pathLen_0 = 0.0f;
    (&s_1)->misPrev_0 = false;
    (&s_1)->restir_1 = false;
    (&s_1)->gi_0 = false;
    (&s_1)->qPrev_0 = 0.0f;
    (&s_1)->prevInst_0 = 0U;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S25 = float3(0.0f) ;

#line 668
    (&(&s_1)->parts_0)->total_0 = _S25;

#line 668
    (&(&s_1)->parts_0)->directDiffuse_0 = _S25;

#line 668
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S25;

#line 668
    (&(&s_1)->parts_0)->specular_0 = _S25;

#line 668
    (&(&s_1)->parts_0)->transmission_0 = _S25;

#line 668
    (&(&s_1)->parts_0)->emission_0 = _S25;
    return s_1;
}


#line 624
struct Hit_0
{
    bool hit_0;
    uint inst_0;
    uint prim_0;
    float t_0;
};


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 672 "shaders/include/pt_core.slang"
Hit_0 traceClosest_0(float3 org_1, float3 dir_1, KernelContext_0 thread* kernelContext_2)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = 0.0f;
    (&ray_0)->TMax_0 = 1.00000001504746622e+30f;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_0;
    (&q_0)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_2->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 681
        bool _S26 = ((&q_0)->next());

#line 681
        if(_S26)
        {
        }
        else
        {

#line 681
            break;
        }

#line 681
    }
    thread Hit_0 h_1;
    uint _S27 = (_slang_committed_intersection_type_to_uint((&q_0)->get_committed_intersection_type()));

#line 683
    bool _S28 = _S27 == 1U;

#line 683
    (&h_1)->hit_0 = _S28;

#line 683
    uint _S29;
    if(_S28)
    {

#line 684
        uint _S30 = ((&q_0)->get_committed_instance_id());

#line 684
        _S29 = _S30;

#line 684
    }
    else
    {

#line 684
        _S29 = 0U;

#line 684
    }

#line 684
    (&h_1)->inst_0 = _S29;
    if((&h_1)->hit_0)
    {

#line 685
        uint _S31 = ((&q_0)->get_committed_primitive_id());

#line 685
        _S29 = _S31;

#line 685
    }
    else
    {

#line 685
        _S29 = 0U;

#line 685
    }

#line 685
    (&h_1)->prim_0 = _S29;

#line 685
    float _S32;
    if((&h_1)->hit_0)
    {

#line 686
        float _S33 = ((&q_0)->get_committed_distance());

#line 686
        _S32 = _S33;

#line 686
    }
    else
    {

#line 686
        _S32 = 0.0f;

#line 686
    }

#line 686
    (&h_1)->t_0 = _S32;
    return h_1;
}


#line 118
float3 vertexPos_0(uint v_1, KernelContext_0 thread* kernelContext_3)
{

#line 118
    uint _S34 = 3U * v_1;

#line 118
    return float3(kernelContext_3->positions_0[_S34], kernelContext_3->positions_0[_S34 + 1U], kernelContext_3->positions_0[_S34 + 2U]);
}


#line 120
float3 transformPoint_0(uint base_0, float3 p_0, KernelContext_0 thread* kernelContext_4)
{
    thread float3 r_1;

#line 122
    uint row_0 = 0U;
    for(;;)
    {

#line 123
        if(row_0 < 3U)
        {
        }
        else
        {

#line 123
            break;
        }
        uint o_0 = base_0 + 4U * row_0;
        r_1[row_0] = (as_type<float>((kernelContext_4->instances_0[o_0]))) * p_0.x + (as_type<float>((kernelContext_4->instances_0[o_0 + 1U]))) * p_0.y + (as_type<float>((kernelContext_4->instances_0[o_0 + 2U]))) * p_0.z + (as_type<float>((kernelContext_4->instances_0[o_0 + 3U])));

#line 123
        row_0 = row_0 + 1U;

#line 123
    }

#line 128
    return r_1;
}


#line 143
float3 vertexNormal_0(uint v_2, KernelContext_0 thread* kernelContext_5)
{

#line 143
    uint _S35 = 3U * v_2;

#line 143
    return float3(kernelContext_5->vnormals_0[_S35], kernelContext_5->vnormals_0[_S35 + 1U], kernelContext_5->vnormals_0[_S35 + 2U]);
}


#line 133
float3 transformNormal_0(uint base_1, float3 n_0, KernelContext_0 thread* kernelContext_6)
{
    float3 r0_0 = float3((as_type<float>((kernelContext_6->instances_0[base_1]))), (as_type<float>((kernelContext_6->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_6->instances_0[base_1 + 2U]))));
    float3 r1_0 = float3((as_type<float>((kernelContext_6->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_6->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_6->instances_0[base_1 + 6U]))));
    float3 r2_0 = float3((as_type<float>((kernelContext_6->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_6->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_6->instances_0[base_1 + 10U]))));
    float3 c0_0 = cross(r1_0, r2_0);

#line 138
    float s_2;
    if((dot(r0_0, c0_0)) < 0.0f)
    {

#line 139
        s_2 = -1.0f;

#line 139
    }
    else
    {

#line 139
        s_2 = 1.0f;

#line 139
    }
    return float3(s_2)  * float3(dot(c0_0, n_0), dot(cross(r2_0, r0_0), n_0), dot(cross(r0_0, r1_0), n_0));
}


#line 328
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_7)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_7->texInfo_0[ti_0 + 1U], kernelContext_7->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_7->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_7->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_7->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 174
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 178
        return 1.0f;
    }

#line 179
    float cost_0 = sqrt(1.0f - s2_0);
    float _S36 = eta_0 * cost_0;

#line 180
    float rs_0 = (cosi_0 - _S36) / (cosi_0 + _S36);
    float _S37 = eta_0 * cosi_0;

#line 181
    float rp_0 = (_S37 - cost_0) / (_S37 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 4 "shaders/include/nrc_trace.slang"
struct NrcVertex_0
{
    float3 p_1;
    float3 n_1;
    float3 albedo_0;
    uint inst_1;
    bool eligible_0;
};

NrcVertex_0 nrcVertex_0(const Hit_0 thread* hq_0, float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_8)
{

#line 13
    uint _S38 = hq_0->inst_0;

    uint inst_2 = hq_0->inst_0 * 16U;
    uint tri_0 = kernelContext_8->instances_0[inst_2 + 1U] + 3U * hq_0->prim_0;
    uint vo_0 = kernelContext_8->instances_0[inst_2];
    uint _S39 = inst_2 + 4U;

#line 18
    float3 _S40 = vertexPos_0(kernelContext_8->indices_0[tri_0] + vo_0, kernelContext_8);

#line 18
    float3 _S41 = transformPoint_0(_S39, _S40, kernelContext_8);
    uint _S42 = tri_0 + 1U;

#line 19
    float3 _S43 = vertexPos_0(kernelContext_8->indices_0[_S42] + vo_0, kernelContext_8);

#line 19
    float3 _S44 = transformPoint_0(_S39, _S43, kernelContext_8);
    uint _S45 = tri_0 + 2U;

#line 20
    float3 _S46 = vertexPos_0(kernelContext_8->indices_0[_S45] + vo_0, kernelContext_8);

#line 20
    float3 _S47 = transformPoint_0(_S39, _S46, kernelContext_8);
    float3 _S48 = _S44 - _S41;

#line 21
    float3 _S49 = _S47 - _S41;

#line 21
    float3 nOut_0 = normalize(cross(_S48, _S49));
    float3 wo_0 = - dir_2;
    bool outside_0 = (dot(nOut_0, wo_0)) > 0.0f;

#line 23
    float3 ng_0;
    if(outside_0)
    {

#line 24
        ng_0 = nOut_0;

#line 24
    }
    else
    {

#line 24
        ng_0 = - nOut_0;

#line 24
    }
    float3 hit_1 = org_2 + dir_2 * float3(hq_0->t_0) ;


    float3 e3_0 = hit_1 - _S41;
    float d11_0 = dot(_S48, _S48);
    float d12_0 = dot(_S48, _S49);
    float d22_0 = dot(_S49, _S49);
    float _S50 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
    float _S51 = dot(e3_0, _S48);

#line 33
    float _S52 = dot(e3_0, _S49);

#line 33
    float b1_0 = (d22_0 * _S51 - d12_0 * _S52) / _S50;
    float b2_0 = (d11_0 * _S52 - d12_0 * _S51) / _S50;
    float _S53 = 1.0f - b1_0 - b2_0;

#line 35
    float3 _S54 = vertexNormal_0(kernelContext_8->indices_0[tri_0] + vo_0, kernelContext_8);

#line 35
    float3 _S55 = float3(_S53)  * _S54;

#line 35
    float3 _S56 = vertexNormal_0(kernelContext_8->indices_0[_S42] + vo_0, kernelContext_8);

#line 35
    float3 _S57 = _S55 + float3(b1_0)  * _S56;

#line 35
    float3 _S58 = vertexNormal_0(kernelContext_8->indices_0[_S45] + vo_0, kernelContext_8);

#line 35
    float3 nsObj_0 = _S57 + float3(b2_0)  * _S58;

#line 35
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 37
        float3 _S59 = transformNormal_0(_S39, nsObj_0, kernelContext_8);

        float3 ns_1 = normalize(_S59);
        if((dot(ns_1, nOut_0)) < 0.0f)
        {

#line 40
            ns_0 = - ns_1;

#line 40
        }
        else
        {

#line 40
            ns_0 = ns_1;

#line 40
        }

#line 37
    }
    else
    {

#line 37
        ns_0 = nOut_0;

#line 37
    }

#line 37
    float3 n_2;

#line 43
    if(outside_0)
    {

#line 43
        n_2 = ns_0;

#line 43
    }
    else
    {

#line 43
        n_2 = - ns_0;

#line 43
    }
    uint mi_0 = kernelContext_8->instances_0[inst_2 + 2U] * 24U;
    float3 albedo_1 = float3(kernelContext_8->materials_0[mi_0], kernelContext_8->materials_0[mi_0 + 1U], kernelContext_8->materials_0[mi_0 + 2U]);
    uint texBase_0 = uint(kernelContext_8->materials_0[mi_0 + 10U]);
    uint texMR_0 = uint(kernelContext_8->materials_0[mi_0 + 11U]);
    float metallic_0 = kernelContext_8->materials_0[mi_0 + 6U];

#line 48
    float3 albedo_2;

#line 48
    float metallic_1;
    if((texBase_0 + texMR_0) > 0U)
    {
        float2 uv0_0 = float2(kernelContext_8->uvs_0[2U * (kernelContext_8->indices_0[tri_0] + vo_0)], kernelContext_8->uvs_0[2U * (kernelContext_8->indices_0[tri_0] + vo_0) + 1U]);


        float2 uv_1 = uv0_0 + float2(b1_0)  * (float2(kernelContext_8->uvs_0[2U * (kernelContext_8->indices_0[_S42] + vo_0)], kernelContext_8->uvs_0[2U * (kernelContext_8->indices_0[_S42] + vo_0) + 1U]) - uv0_0) + float2(b2_0)  * (float2(kernelContext_8->uvs_0[2U * (kernelContext_8->indices_0[_S45] + vo_0)], kernelContext_8->uvs_0[2U * (kernelContext_8->indices_0[_S45] + vo_0) + 1U]) - uv0_0);

        if(texBase_0 > 0U)
        {

#line 56
            float3 _S60 = sampleTexture_0(texBase_0 - 1U, uv_1, 0.0f, kernelContext_8);

#line 56
            albedo_2 = albedo_1 * _S60;

#line 56
        }
        else
        {

#line 56
            albedo_2 = albedo_1;

#line 56
        }

        if(texMR_0 > 0U)
        {

#line 58
            float3 _S61 = sampleTexture_0(texMR_0 - 1U, uv_1, 0.0f, kernelContext_8);

#line 58
            metallic_1 = metallic_0 * _S61.z;

#line 58
        }
        else
        {

#line 58
            metallic_1 = metallic_0;

#line 58
        }

#line 49
    }
    else
    {

#line 49
        metallic_1 = metallic_0;

#line 49
        albedo_2 = albedo_1;

#line 49
    }

#line 61
    float _S62 = max(kernelContext_8->materials_0[mi_0 + 18U], max(kernelContext_8->materials_0[mi_0 + 19U], kernelContext_8->materials_0[mi_0 + 20U]));
    thread NrcVertex_0 v_3;
    (&v_3)->p_1 = hit_1 + ng_0 * float3(9.9999997473787516e-05f) ;
    (&v_3)->n_1 = n_2;
    (&v_3)->inst_1 = _S38;

#line 65
    bool _S63;
    if(metallic_1 == 0.0f)
    {

#line 66
        _S63 = kernelContext_8->materials_0[mi_0 + 8U] == 0.0f;

#line 66
    }
    else
    {

#line 66
        _S63 = false;

#line 66
    }

#line 66
    if(_S63)
    {

#line 66
        _S63 = kernelContext_8->materials_0[mi_0 + 15U] == 0.0f;

#line 66
    }
    else
    {

#line 66
        _S63 = false;

#line 66
    }

#line 66
    if(_S63)
    {

#line 66
        _S63 = _S62 == 0.0f;

#line 66
    }
    else
    {

#line 66
        _S63 = false;

#line 66
    }

#line 66
    (&v_3)->eligible_0 = _S63;



    (&v_3)->albedo_0 = albedo_2 * float3((1.0f - fresnelDielectric_0(max(dot(wo_0, n_2), 0.05000000074505806f), kernelContext_8->materials_0[mi_0 + 9U]))) ;
    return v_3;
}


#line 185 "shaders/include/pt_core.slang"
void basis_0(float3 n_3, float3 thread* t_1, float3 thread* b_0)
{

#line 185
    float3 a_0;

    if((abs(n_3.x)) > 0.89999997615814209f)
    {

#line 187
        a_0 = float3(0.0f, 1.0f, 0.0f);

#line 187
    }
    else
    {

#line 187
        a_0 = float3(1.0f, 0.0f, 0.0f);

#line 187
    }
    float3 _S64 = normalize(cross(n_3, a_0));

#line 188
    *b_0 = _S64;
    *t_1 = cross(_S64, n_3);
    return;
}


#line 145
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_2 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_2 * cos(phi_0), r_2 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 162 "shaders/include/nrc_trace.slang"
float3 cosineDir_0(float3 n_4, Rng_0 thread* rng_2)
{
    thread float3 t_2;

#line 164
    thread float3 b_1;
    basis_0(n_4, &t_2, &b_1);
    float _S65 = Rng_next_0(rng_2);

#line 166
    float _S66 = Rng_next_0(rng_2);

#line 166
    float3 l_0 = cosineLocal_0(_S65, _S66);
    return normalize(float3(l_0.x)  * t_2 + float3(l_0.y)  * b_1 + float3(l_0.z)  * n_4);
}


#line 224 "shaders/include/pt_core.slang"
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_9)
{

#line 224
    return kernelContext_9->lights_0[kernelContext_9->params_0[int(5)] * 16U + 5888U + 2U * inst_3];
}



float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_10)
{



    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_10->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_10->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_10->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));
    float ph_0 = degrees_0(atan2(dot(d_0, float3((as_type<float>((kernelContext_10->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_10->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_10->lights_0[po_0 + 5U]))))), dot(d_0, float3((as_type<float>((kernelContext_10->lights_0[po_0]))), (as_type<float>((kernelContext_10->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_10->lights_0[po_0 + 2U])))))));

#line 235
    float ph_1;
    if(ph_0 < 0.0f)
    {

#line 236
        ph_1 = ph_0 + 360.0f;

#line 236
    }
    else
    {

#line 236
        ph_1 = ph_0;

#line 236
    }

    uint _S67 = min(uint(th_0), 179U);
    uint _S68 = min(uint(ph_1), 359U);
    float ft_0 = th_0 - float(_S67);

    uint t_3 = po_0 + 9U;
    uint _S69 = t_3 + _S68 * 181U + _S67;
    uint _S70 = t_3 + (_S68 + 1U) * 181U + _S67;
    return mix(mix((as_type<float>((kernelContext_10->lights_0[_S69]))), (as_type<float>((kernelContext_10->lights_0[_S69 + 1U]))), ft_0), mix((as_type<float>((kernelContext_10->lights_0[_S70]))), (as_type<float>((kernelContext_10->lights_0[_S70 + 1U]))), ft_0), ph_1 - float(_S68));
}


#line 546
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_0, KernelContext_0 thread* kernelContext_11)
{
    uint _S71 = instIdx_0 * 16U;

#line 548
    uint mi_1 = kernelContext_11->instances_0[_S71 + 2U] * 24U;
    float op_0 = kernelContext_11->materials_0[mi_1 + 22U];
    uint tex_1 = uint(kernelContext_11->materials_0[mi_1 + 23U]);

#line 550
    bool _S72;
    if(tex_1 > 0U)
    {

#line 551
        _S72 = op_0 > 0.0f;

#line 551
    }
    else
    {

#line 551
        _S72 = false;

#line 551
    }

#line 551
    float op_1;

#line 551
    if(_S72)
    {
        uint tri_1 = kernelContext_11->instances_0[_S71 + 1U] + 3U * prim_1;
        uint vo_1 = kernelContext_11->instances_0[_S71];
        float2 uv0_1 = float2(kernelContext_11->uvs_0[2U * (kernelContext_11->indices_0[tri_1] + vo_1)], kernelContext_11->uvs_0[2U * (kernelContext_11->indices_0[tri_1] + vo_1) + 1U]);
        uint _S73 = tri_1 + 1U;
        uint _S74 = tri_1 + 2U;

#line 557
        float3 _S75 = sampleTexture_0(tex_1 - 1U, uv0_1 + float2(bary_0.x)  * (float2(kernelContext_11->uvs_0[2U * (kernelContext_11->indices_0[_S73] + vo_1)], kernelContext_11->uvs_0[2U * (kernelContext_11->indices_0[_S73] + vo_1) + 1U]) - uv0_1) + float2(bary_0.y)  * (float2(kernelContext_11->uvs_0[2U * (kernelContext_11->indices_0[_S74] + vo_1)], kernelContext_11->uvs_0[2U * (kernelContext_11->indices_0[_S74] + vo_1) + 1U]) - uv0_1), 0.0f, kernelContext_11);

#line 557
        op_1 = op_0 * _S75.x;

#line 551
    }
    else
    {

#line 551
        op_1 = op_0;

#line 551
    }

#line 560
    return op_1;
}



bool occluded_0(float3 o_1, float3 d_1, float tmax_0, KernelContext_0 thread* kernelContext_12)
{
    bool _S76 = kernelContext_12->params_0[int(81)] == 0U;

#line 567
    uint layer_0 = 0U;

#line 567
    float3 _S77 = o_1;

#line 567
    float _S78 = tmax_0;
    for(;;)
    {

#line 568
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 568
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S77;
        (&ray_1)->Direction_0 = d_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S78;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_12->scene_0), (255U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 577
            bool _S79 = ((&q_1)->next());

#line 577
            if(_S79)
            {
            }
            else
            {

#line 577
                break;
            }

#line 577
        }
        uint _S80 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 578
        if(_S80 != 1U)
        {

#line 579
            return false;
        }

#line 580
        if(_S76)
        {

#line 581
            return true;
        }

#line 582
        uint _S81 = ((&q_1)->get_committed_instance_id());

#line 582
        uint _S82 = ((&q_1)->get_committed_primitive_id());

#line 582
        float2 _S83 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 582
        float _S84 = opacityAt_0(_S81, _S82, _S83, kernelContext_12);
        if(_S84 >= 1.0f)
        {

#line 584
            return true;
        }
        uint h_2 = (((((((as_type<uint>((_S77.x))) * 73856093U) ^ ((as_type<uint>((_S77.y))) * 19349663U)) ^ ((as_type<uint>((_S77.z))) * 83492791U)) ^ ((as_type<uint>((d_1.x))) * 2654435761U)) ^ ((as_type<uint>((d_1.y))) * 40503U)) ^ ((as_type<uint>((d_1.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_3 = (h_2 ^ (h_2 >> 16U)) * 2146121005U;

        uint h_4 = (h_3 ^ (h_3 >> 15U)) * 2221713035U;

        if((float((h_4 ^ (h_4 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S84)
        {

#line 593
            return true;
        }

#line 594
        float _S85 = ((&q_1)->get_committed_distance());

#line 594
        float adv_0 = _S85 + 9.9999997473787516e-05f;
        float3 _S86 = _S77 + d_1 * float3(adv_0) ;
        float _S87 = _S78 - adv_0;
        if(_S87 <= 0.0f)
        {

#line 598
            return false;
        }

#line 568
        layer_0 = layer_0 + 1U;

#line 568
        _S77 = _S86;

#line 568
        _S78 = _S87;

#line 568
    }

#line 600
    return true;
}


#line 304
uint sampleAlias_0(float device* table_0, uint base_2, uint n_5, float u_1)
{
    float x_1 = u_1 * float(n_5);
    uint _S88 = min(uint(x_1), n_5 - 1U);

    uint _S89 = base_2 + 2U * _S88;

#line 309
    uint _S90;

#line 309
    if((x_1 - float(_S88)) < table_0[_S89])
    {

#line 309
        _S90 = _S88;

#line 309
    }
    else
    {

#line 309
        _S90 = (as_type<uint>((table_0[_S89 + 1U])));

#line 309
    }

#line 309
    return _S90;
}


#line 271
float3 envTexel_0(uint i_1, uint j_0, KernelContext_0 thread* kernelContext_13)
{
    uint o_2 = 3U * (j_0 * kernelContext_13->params_0[int(24)] + i_1);
    return float3(kernelContext_13->envPixels_0[o_2], kernelContext_13->envPixels_0[o_2 + 1U], kernelContext_13->envPixels_0[o_2 + 2U]);
}


#line 211
float lum_0(float3 c_0)
{

#line 211
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 312
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_14)
{
    uint w_2 = kernelContext_14->params_0[int(24)];
    uint h_5 = kernelContext_14->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_14->envMarginal_0, 0U, h_5, u1_1);
    uint i_2 = sampleAlias_0(kernelContext_14->envCond_0, j_1 * w_2 * 2U, w_2, u2_1);
    float phi_1 = ((float(i_2) + u3_0) / float(w_2) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_5) * 3.1415927410125732f;
    float st_0 = sin(theta_0);

#line 320
    float3 _S91 = envTexel_0(i_2, j_1, kernelContext_14);
    *le_0 = _S91;
    float _S92 = lum_0(_S91);

#line 322
    float _S93 = pf_0(26U, kernelContext_14);

#line 322
    *pdf_0 = _S92 * _S93;
    return float3(st_0 * sin(phi_1), cos(theta_0), - st_0 * cos(phi_1));
}


#line 76 "shaders/include/nrc_trace.slang"
float3 nrcDirect_0(const NrcVertex_0 thread* v_4, Rng_0 thread* rng_3, KernelContext_0 thread* kernelContext_15)
{

#line 76
    bool chooseEnv_0;

#line 76
    bool _S94;

#line 76
    float3 _S95 = v_4->p_1;

#line 76
    float3 _S96 = v_4->n_1;



    float3 _S97 = float3(0.0f) ;
    uint _S98 = kernelContext_15->params_0[int(5)];
    uint emitterCount_0 = kernelContext_15->params_0[int(23)];
    bool hasEnv_0 = kernelContext_15->params_0[int(24)] > 0U;

#line 83
    float pEnv_0;
    if(hasEnv_0)
    {

#line 84
        if(emitterCount_0 > 0U)
        {

#line 84
            pEnv_0 = 0.5f;

#line 84
        }
        else
        {

#line 84
            pEnv_0 = 1.0f;

#line 84
        }

#line 84
    }
    else
    {

#line 84
        pEnv_0 = 0.0f;

#line 84
    }

#line 84
    uint li_0 = 0U;

#line 84
    float3 sum_0 = _S97;
    for(;;)
    {

#line 85
        if(li_0 < _S98)
        {
        }
        else
        {

#line 85
            break;
        }
        uint o_3 = li_0 * 16U;
        if(kernelContext_15->lights_0[o_3] == 3U)
        {

#line 88
            chooseEnv_0 = true;

#line 88
        }
        else
        {

#line 88
            uint _S99 = kernelContext_15->lights_0[o_3 + 14U];

#line 88
            uint _S100 = recvMask_0(v_4->inst_1, kernelContext_15);

#line 88
            chooseEnv_0 = (_S99 & _S100) == 0U;

#line 88
        }

#line 88
        if(chooseEnv_0)
        {

#line 89
            li_0 = li_0 + 1U;

#line 85
            continue;
        }



        float3 col_0 = float3((as_type<float>((kernelContext_15->lights_0[o_3 + 1U]))), (as_type<float>((kernelContext_15->lights_0[o_3 + 2U]))), (as_type<float>((kernelContext_15->lights_0[o_3 + 3U])))) * float3((as_type<float>((kernelContext_15->lights_0[o_3 + 4U])))) ;
        float3 vec_0 = float3((as_type<float>((kernelContext_15->lights_0[o_3 + 5U]))), (as_type<float>((kernelContext_15->lights_0[o_3 + 6U]))), (as_type<float>((kernelContext_15->lights_0[o_3 + 7U]))));

#line 91
        float dist_0;

#line 91
        float3 wi_0;

#line 91
        float3 li_1;



        if(kernelContext_15->lights_0[o_3] == 1U)
        {

#line 95
            wi_0 = - normalize(vec_0);

#line 95
            dist_0 = 1.00000001504746622e+30f;

#line 95
            li_1 = col_0;

#line 95
        }
        else
        {

#line 103
            float3 toL_0 = vec_0 - _S95;
            float d2_0 = dot(toL_0, toL_0);
            float dist_1 = sqrt(d2_0);
            float3 wi_1 = toL_0 / float3(dist_1) ;
            float3 li_2 = col_0 / float3(d2_0) ;
            uint _S101 = o_3 + 15U;

#line 108
            if(kernelContext_15->lights_0[_S101] != 0U)
            {

#line 108
                float _S102 = iesFactor_0(kernelContext_15->lights_0[_S101] - 1U, - wi_1, kernelContext_15);

#line 108
                wi_0 = li_2 * float3(_S102) ;

#line 108
            }
            else
            {

#line 108
                wi_0 = li_2;

#line 108
            }

            if(kernelContext_15->lights_0[o_3] == 2U)
            {

                float att_0 = saturate(dot(float3((as_type<float>((kernelContext_15->lights_0[o_3 + 8U]))), (as_type<float>((kernelContext_15->lights_0[o_3 + 9U]))), (as_type<float>((kernelContext_15->lights_0[o_3 + 10U])))), - wi_1) * (as_type<float>((kernelContext_15->lights_0[o_3 + 11U]))) + (as_type<float>((kernelContext_15->lights_0[o_3 + 12U]))));

#line 113
                li_1 = wi_0 * float3((att_0 * att_0)) ;

#line 110
            }
            else
            {

#line 110
                li_1 = wi_0;

#line 110
            }

#line 110
            wi_0 = wi_1;

#line 110
            dist_0 = dist_1;

#line 95
        }

#line 117
        float c_1 = dot(_S96, wi_0);
        if(c_1 > 0.0f)
        {

#line 118
            bool _S103 = occluded_0(_S95, wi_0, dist_0 - 0.0010000000474974513f, kernelContext_15);

#line 118
            _S94 = !_S103;

#line 118
        }
        else
        {

#line 118
            _S94 = false;

#line 118
        }

#line 118
        float3 sum_1;

#line 118
        if(_S94)
        {

#line 118
            sum_1 = sum_0 + li_1 * float3(c_1)  / float3(3.1415927410125732f) ;

#line 118
        }
        else
        {

#line 118
            sum_1 = sum_0;

#line 118
        }

#line 118
        sum_0 = sum_1;

#line 85
        li_0 = li_0 + 1U;

#line 85
    }

#line 121
    if(hasEnv_0)
    {

#line 121
        float _S104 = Rng_next_0(rng_3);

#line 121
        chooseEnv_0 = _S104 < pEnv_0;

#line 121
    }
    else
    {

#line 121
        chooseEnv_0 = false;

#line 121
    }
    if(emitterCount_0 > 0U)
    {

#line 122
        _S94 = !chooseEnv_0;

#line 122
    }
    else
    {

#line 122
        _S94 = false;

#line 122
    }

#line 122
    if(_S94)
    {
        float ue_0 = Rng_next_0(rng_3);
        float ua_0 = Rng_next_0(rng_3);
        float ub_0 = Rng_next_0(rng_3);

        uint e_0 = sampleAlias_0(kernelContext_15->emitCdf_0, 0U, emitterCount_0, ue_0) * 16U;
        float3 a_1 = float3(kernelContext_15->emitters_0[e_0], kernelContext_15->emitters_0[e_0 + 1U], kernelContext_15->emitters_0[e_0 + 2U]);
        float3 b_2 = float3(kernelContext_15->emitters_0[e_0 + 3U], kernelContext_15->emitters_0[e_0 + 4U], kernelContext_15->emitters_0[e_0 + 5U]);
        float3 c_2 = float3(kernelContext_15->emitters_0[e_0 + 6U], kernelContext_15->emitters_0[e_0 + 7U], kernelContext_15->emitters_0[e_0 + 8U]);
        float su_0 = sqrt(ua_0);

        float3 toL_1 = a_1 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - ub_0)))  + c_2 * float3((su_0 * ub_0))  - _S95;
        float d2_1 = dot(toL_1, toL_1);
        float dist_2 = sqrt(d2_1);
        float3 wi_2 = toL_1 / float3(dist_2) ;
        float cosl_0 = abs(dot(normalize(cross(b_2 - a_1, c_2 - a_1)), wi_2));
        float cosi_1 = dot(_S96, wi_2);
        if(cosi_1 > 0.0f)
        {

#line 140
            _S94 = cosl_0 > 9.9999997473787516e-06f;

#line 140
        }
        else
        {

#line 140
            _S94 = false;

#line 140
        }

#line 140
        if(_S94)
        {

#line 140
            uint _S105 = (as_type<uint>((kernelContext_15->emitters_0[e_0 + 14U])));

#line 140
            uint _S106 = recvMask_0(v_4->inst_1, kernelContext_15);

#line 140
            _S94 = (_S105 & _S106) != 0U;

#line 140
        }
        else
        {

#line 140
            _S94 = false;

#line 140
        }

#line 140
        if(_S94)
        {

#line 140
            bool _S107 = occluded_0(_S95, wi_2, dist_2 * 0.99900001287460327f, kernelContext_15);

#line 140
            _S94 = !_S107;

#line 140
        }
        else
        {

#line 140
            _S94 = false;

#line 140
        }

#line 140
        if(_S94)
        {

#line 140
            sum_0 = sum_0 + float3(kernelContext_15->emitters_0[e_0 + 9U], kernelContext_15->emitters_0[e_0 + 10U], kernelContext_15->emitters_0[e_0 + 11U]) / float3(((1.0f - pEnv_0) * kernelContext_15->emitters_0[e_0 + 13U] * d2_1 / (kernelContext_15->emitters_0[e_0 + 12U] * cosl_0)))  * float3(cosi_1)  / float3(3.1415927410125732f) ;

#line 140
        }

#line 122
    }

#line 146
    if(chooseEnv_0)
    {
        float e1_0 = Rng_next_0(rng_3);
        float e2_0 = Rng_next_0(rng_3);
        float e3_1 = Rng_next_0(rng_3);
        float e4_0 = Rng_next_0(rng_3);
        thread float pdfE_0;
        thread float3 leE_0;

#line 153
        float3 _S108 = envSample_0(e1_0, e2_0, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_15);

        float cosi_2 = dot(_S96, _S108);
        if(pdfE_0 > 0.0f)
        {

#line 156
            chooseEnv_0 = cosi_2 > 0.0f;

#line 156
        }
        else
        {

#line 156
            chooseEnv_0 = false;

#line 156
        }

#line 156
        if(chooseEnv_0)
        {

#line 156
            bool _S109 = occluded_0(_S95, _S108, 1.00000001504746622e+30f, kernelContext_15);

#line 156
            chooseEnv_0 = !_S109;

#line 156
        }
        else
        {

#line 156
            chooseEnv_0 = false;

#line 156
        }

#line 156
        if(chooseEnv_0)
        {

#line 156
            sum_0 = sum_0 + leE_0 / float3((pEnv_0 * pdfE_0))  * float3(cosi_2)  / float3(3.1415927410125732f) ;

#line 156
        }

#line 146
    }

#line 159
    return sum_0;
}


#line 107 "shaders/include/pt_core.slang"
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_16)
{

#line 107
    float _S110 = pf_0(45U, kernelContext_16);

#line 107
    float _S111 = pf_0(46U, kernelContext_16);

#line 107
    float _S112 = pf_0(47U, kernelContext_16);

#line 107
    float _S113 = pf_0(48U, kernelContext_16);

#line 107
    return float4(_S110, _S111, _S112, _S113);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_2, KernelContext_0 thread* kernelContext_17)
{

#line 53
    float4 _S114 = nrcBounds_0(kernelContext_17);

#line 53
    return saturate((p_2 - _S114.xyz) * float3(_S114.w) );
}


#line 29
float nrcLevelRes_0(uint l_1)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_1)));
}


#line 24
uint nrcHash_0(uint3 c_3, uint level_0)
{
    return ((((c_3.x) ^ (c_3.y * 2654435761U)) ^ (c_3.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_2, uint level_1, uint k_0, uint thread* slot_0, float thread* w_3)
{

    float3 s_3 = u_2 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_3);
    float3 t_4 = s_3 - f_0;
    uint _S115 = k_0 & 1U;

#line 47
    uint _S116 = (k_0 >> 1U) & 1U;

#line 47
    uint _S117 = (k_0 >> 2U) & 1U;
    uint3 c_4 = uint3(f_0) + uint3(_S115, _S116, _S117);

#line 48
    float _S118;
    if(_S115 != 0U)
    {

#line 49
        _S118 = t_4.x;

#line 49
    }
    else
    {

#line 49
        _S118 = 1.0f - t_4.x;

#line 49
    }

#line 49
    float _S119;

#line 49
    if(_S116 != 0U)
    {

#line 49
        _S119 = t_4.y;

#line 49
    }
    else
    {

#line 49
        _S119 = 1.0f - t_4.y;

#line 49
    }

#line 49
    float _S120 = _S118 * _S119;

#line 49
    if(_S117 != 0U)
    {

#line 49
        _S118 = t_4.z;

#line 49
    }
    else
    {

#line 49
        _S118 = 1.0f - t_4.z;

#line 49
    }

#line 49
    *w_3 = _S120 * _S118;
    *slot_0 = (level_1 * 32768U + nrcHash_0(c_4, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_2)
{

#line 55
    float _S121;

#line 55
    if(x_2 > 20.0f)
    {

#line 55
        _S121 = x_2;

#line 55
    }
    else
    {

#line 55
        _S121 = log(1.0f + exp(x_2));

#line 55
    }

#line 55
    return _S121;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_3;
    array<float, int(32)> a1_0;
    array<float, int(32)> a2_0;
    array<float, int(3)> pre3_0;
    float3 y_0;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_3, float3 n_6, KernelContext_0 thread* kernelContext_18)
{

#line 57
    uint k_1;

#line 57
    float f0_0;

    thread NrcAct_0 a_2;

#line 59
    float3 _S122 = nrcUnit_0(p_3, kernelContext_18);

#line 59
    uint l_2 = 0U;

    for(;;)
    {

#line 61
        if(l_2 < 8U)
        {
        }
        else
        {

#line 61
            break;
        }

#line 61
        k_1 = 0U;

#line 61
        f0_0 = 0.0f;

#line 61
        float f1_0 = 0.0f;


        for(;;)
        {

#line 64
            if(k_1 < 8U)
            {
            }
            else
            {

#line 64
                break;
            }
            thread uint slot_1;
            thread float w_4;
            nrcCorner_0(_S122, l_2, k_1, &slot_1, &w_4);
            float f0_1 = f0_0 + w_4 * *(kernelContext_18->restir_0+slot_1);
            float f1_1 = f1_0 + w_4 * *(kernelContext_18->restir_0+(slot_1 + 1U));

#line 64
            k_1 = k_1 + 1U;

#line 64
            f0_0 = f0_1;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S123 = 2U * l_2;

#line 72
        (&a_2)->x_3[_S123] = f0_0;
        (&a_2)->x_3[_S123 + 1U] = f1_0;

#line 61
        l_2 = l_2 + 1U;

#line 61
    }

#line 61
    k_1 = 0U;

#line 75
    for(;;)
    {

#line 75
        if(k_1 < 3U)
        {
        }
        else
        {

#line 75
            break;
        }

#line 76
        (&a_2)->x_3[16U + k_1] = n_6[k_1];

#line 75
        k_1 = k_1 + 1U;

#line 75
    }

#line 75
    uint j_2 = 0U;

    for(;;)
    {

#line 77
        if(j_2 < 32U)
        {
        }
        else
        {

#line 77
            break;
        }
        float device* _S124 = kernelContext_18->restir_0+(524896U + j_2);

#line 79
        k_1 = 0U;

#line 79
        f0_0 = *_S124;
        for(;;)
        {

#line 80
            if(k_1 < 19U)
            {
            }
            else
            {

#line 80
                break;
            }

#line 81
            float s_4 = f0_0 + *(kernelContext_18->restir_0+(524288U + j_2 * 19U + k_1)) * (&a_2)->x_3[k_1];

#line 80
            k_1 = k_1 + 1U;

#line 80
            f0_0 = s_4;

#line 80
        }

        (&a_2)->a1_0[j_2] = max(f0_0, 0.0f);

#line 77
        j_2 = j_2 + 1U;

#line 77
    }

#line 77
    j_2 = 0U;

#line 84
    for(;;)
    {

#line 84
        if(j_2 < 32U)
        {
        }
        else
        {

#line 84
            break;
        }
        float device* _S125 = kernelContext_18->restir_0+(525952U + j_2);

#line 86
        k_1 = 0U;

#line 86
        f0_0 = *_S125;
        for(;;)
        {

#line 87
            if(k_1 < 32U)
            {
            }
            else
            {

#line 87
                break;
            }

#line 88
            float s_5 = f0_0 + *(kernelContext_18->restir_0+(524928U + j_2 * 32U + k_1)) * (&a_2)->a1_0[k_1];

#line 87
            k_1 = k_1 + 1U;

#line 87
            f0_0 = s_5;

#line 87
        }

        (&a_2)->a2_0[j_2] = max(f0_0, 0.0f);

#line 84
        j_2 = j_2 + 1U;

#line 84
    }

#line 84
    uint o_4 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_4 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S126 = kernelContext_18->restir_0+(526080U + o_4);

#line 93
        k_1 = 0U;

#line 93
        f0_0 = *_S126;
        for(;;)
        {

#line 94
            if(k_1 < 32U)
            {
            }
            else
            {

#line 94
                break;
            }

#line 95
            float s_6 = f0_0 + *(kernelContext_18->restir_0+(525984U + o_4 * 32U + k_1)) * (&a_2)->a2_0[k_1];

#line 94
            k_1 = k_1 + 1U;

#line 94
            f0_0 = s_6;

#line 94
        }

        (&a_2)->pre3_0[o_4] = f0_0;
        (&a_2)->y_0[o_4] = nrcSoftplus_0(f0_0);

#line 91
        o_4 = o_4 + 1U;

#line 91
    }

#line 99
    return a_2;
}

float3 nrcQuery_0(float3 p_4, float3 n_7, KernelContext_0 thread* kernelContext_19)
{

#line 102
    NrcAct_0 _S127 = nrcForward_0(p_4, n_7, kernelContext_19);

#line 102
    return _S127.y_0;
}


#line 19 "shaders/nrc_collect.slang"
[[kernel]] void nrc_collect(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* nrcSamples_1 [[buffer(20)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* emitCdf_1 [[buffer(10)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], float device* restir_2 [[buffer(19)]])
{

#line 19
    thread KernelContext_0 kernelContext_20;

#line 19
    (&kernelContext_20)->params_0 = params_1;

#line 19
    (&kernelContext_20)->nrcSamples_0 = nrcSamples_1;

#line 19
    (&kernelContext_20)->scene_0 = scene_1;

#line 19
    (&kernelContext_20)->instances_0 = instances_1;

#line 19
    (&kernelContext_20)->indices_0 = indices_1;

#line 19
    (&kernelContext_20)->positions_0 = positions_1;

#line 19
    (&kernelContext_20)->vnormals_0 = vnormals_1;

#line 19
    (&kernelContext_20)->materials_0 = materials_1;

#line 19
    (&kernelContext_20)->uvs_0 = uvs_1;

#line 19
    (&kernelContext_20)->texInfo_0 = texInfo_1;

#line 19
    (&kernelContext_20)->texHeap_0 = texHeap_1;

#line 19
    (&kernelContext_20)->lights_0 = lights_1;

#line 19
    (&kernelContext_20)->emitCdf_0 = emitCdf_1;

#line 19
    (&kernelContext_20)->emitters_0 = emitters_1;

#line 19
    (&kernelContext_20)->envMarginal_0 = envMarginal_1;

#line 19
    (&kernelContext_20)->envCond_0 = envCond_1;

#line 19
    (&kernelContext_20)->envPixels_0 = envPixels_1;

#line 19
    (&kernelContext_20)->restir_0 = restir_2;

    uint t_5 = tid_0.x;
    if(t_5 >= params_1[int(31)])
    {

#line 23
        return;
    }

#line 24
    uint o_5 = t_5 * 12U;
    uint _S128 = o_5 + 9U;

#line 25
    *((&kernelContext_20)->nrcSamples_0+_S128) = 0.0f;
    thread Rng_0 rng_4;
    (&rng_4)->state_0 = pcg_0(t_5 ^ (pcg_0((&kernelContext_20)->params_0[int(6)] * 2654435769U + (&kernelContext_20)->params_0[int(43)] * 1759714724U + 625341585U)));
    float _S129 = Rng_next_0(&rng_4);

#line 28
    uint _S130 = min(uint(_S129 * float((&kernelContext_20)->params_0[int(0)])), (&kernelContext_20)->params_0[int(0)] - 1U);
    float _S131 = Rng_next_0(&rng_4);

#line 29
    PathState_0 _S132 = generatePathFor_0(_S130, min(uint(_S131 * float((&kernelContext_20)->params_0[int(1)])), (&kernelContext_20)->params_0[int(1)] - 1U), (&kernelContext_20)->params_0[int(6)] * (&kernelContext_20)->params_0[int(31)] + t_5, &kernelContext_20);

#line 29
    Hit_0 _S133 = traceClosest_0(_S132.org_0, _S132.dir_0, &kernelContext_20);


    if(!_S133.hit_0)
    {

#line 33
        return;
    }

#line 33
    thread Hit_0 _S134 = _S133;

#line 33
    NrcVertex_0 _S135 = nrcVertex_0(&_S134, _S132.org_0, _S132.dir_0, &kernelContext_20);

    if(!_S135.eligible_0)
    {

#line 36
        return;
    }

#line 37
    float3 d1_0 = cosineDir_0(_S135.n_1, &rng_4);

#line 37
    Hit_0 _S136 = traceClosest_0(_S135.p_1, d1_0, &kernelContext_20);

    if(!_S136.hit_0)
    {

#line 40
        return;
    }

#line 40
    thread Hit_0 _S137 = _S136;

#line 40
    NrcVertex_0 _S138 = nrcVertex_0(&_S137, _S135.p_1, d1_0, &kernelContext_20);

    if(!_S138.eligible_0)
    {

#line 43
        return;
    }


    float3 _S139 = float3(0.0f) ;
    float3 _S140 = float3(1.0f) ;

#line 48
    float3 an_0 = _S138.n_1;

#line 48
    float3 at_0 = _S138.p_1;

#line 48
    uint j_3 = 0U;

#line 48
    float3 thr_1 = _S140;

#line 48
    float3 target_0 = _S139;


    for(;;)
    {

#line 51
        if(j_3 < 4U)
        {
        }
        else
        {

#line 51
            break;
        }
        float3 d_2 = cosineDir_0(an_0, &rng_4);

#line 53
        Hit_0 _S141 = traceClosest_0(at_0, d_2, &kernelContext_20);

        if(!_S141.hit_0)
        {

#line 55
            float _S142 = pf_0(20U, &kernelContext_20);

#line 55
            float _S143 = pf_0(21U, &kernelContext_20);

#line 55
            float _S144 = pf_0(22U, &kernelContext_20);

#line 55
            target_0 = target_0 + thr_1 * float3(_S142, _S143, _S144);


            break;
        }

#line 58
        thread Hit_0 _S145 = _S141;

#line 58
        NrcVertex_0 _S146 = nrcVertex_0(&_S145, at_0, d_2, &kernelContext_20);


        if(!_S146.eligible_0)
        {

#line 62
            return;
        }

#line 63
        float3 _S147 = thr_1 * _S146.albedo_0;

#line 63
        thread NrcVertex_0 _S148 = _S146;

#line 63
        float3 _S149 = nrcDirect_0(&_S148, &rng_4, &kernelContext_20);

#line 63
        float3 target_1 = target_0 + _S147 * _S149;



        uint _S150 = j_3 + 1U;

#line 67
        if(_S150 == 4U)
        {

#line 67
            float3 _S151 = nrcQuery_0(_S146.p_1, _S146.n_1, &kernelContext_20);

#line 67
            target_0 = target_1 + _S147 * _S151;

#line 67
        }
        else
        {

#line 67
            target_0 = target_1;

#line 67
        }

#line 51
        an_0 = _S146.n_1;

#line 51
        at_0 = _S146.p_1;

#line 51
        j_3 = _S150;

#line 51
        thr_1 = _S147;

#line 51
    }

#line 51
    uint k_2 = 0U;

#line 70
    for(;;)
    {

#line 70
        if(k_2 < 3U)
        {
        }
        else
        {

#line 70
            break;
        }
        *((&kernelContext_20)->nrcSamples_0+(o_5 + k_2)) = _S138.p_1[k_2];
        *((&kernelContext_20)->nrcSamples_0+(o_5 + 3U + k_2)) = _S138.n_1[k_2];
        *((&kernelContext_20)->nrcSamples_0+(o_5 + 6U + k_2)) = target_0[k_2];

#line 70
        k_2 = k_2 + 1U;

#line 70
    }

#line 76
    *((&kernelContext_20)->nrcSamples_0+_S128) = 1.0f;
    return;
}

