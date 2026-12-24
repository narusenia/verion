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


#line 109 "shaders/include/pt_core.slang"
constant array<uint2, int(8)> LATTICE_0 = { { uint2(3242174889U, 2447445413U), uint2(2654435769U, 1779033703U), uint2(3144134277U, 1013904242U), uint2(2773480762U, 1359893119U), uint2(2600822924U, 528734635U), uint2(1541459225U, 3518319154U), uint2(2734261102U, 1313084713U), uint2(1899447441U, 3049323471U) } };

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


#line 43 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* accum_0;
    float device* pixelStats_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* restir_0;
    float device* lighting_0;
    float device* envPixels_0;
    uint device* instances_0;
    uint device* indices_0;
    float device* positions_0;
    float device* materials_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* lights_0;
    float device* vnormals_0;
    float device* emitters_0;
    float device* emitCdf_0;
    float device* envMarginal_0;
    float device* envCond_0;
};


#line 127
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 127
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 2619
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 2619
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 2622
        return true;
    }

#line 2623
    uint _S2 = 3U * p_0;

#line 2623
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 2623
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2625
        return true;
    }

#line 2626
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2628
    float _S5 = pf_0(33U, kernelContext_1);

#line 2628
    return _S4 > (_S5 * max(mean_0, 0.05000000074505806f));
}


#line 86
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 107
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 119
    uint _S6 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S6].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S6].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}


#line 845
float2 sampleAperture_0(float2 q_0, float aperture_0, uint blades_0, float rot_0)
{
    if(blades_0 < 3U)
    {
        float r_0 = aperture_0 * sqrt(q_0.x);
        float a_0 = 6.2831854820251465f * q_0.y;
        return float2(r_0 * cos(a_0), r_0 * sin(a_0));
    }
    float fn_0 = float(blades_0);
    float _S7 = q_0.y * fn_0;

#line 854
    float _S8 = min(floor(_S7), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S8 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S7 - _S8)) );
}


#line 93
struct Rng_0
{
    uint state_0;
};


#line 96
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S9 = pcg_0(this_0->state_0);

#line 98
    this_0->state_0 = _S9;
    return float(_S9 >> 8U) * 5.9604644775390625e-08f;
}


#line 653
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 814
struct PathState_0
{
    float3 org_0;
    float3 dir_0;
    float3 thr_0;
    uint rng_0;
    uint cls_0;
    float lambda_0;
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


#line 865
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 869
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 870
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 870
    }
    else
    {

#line 870
        fullW_0 = w_1;

#line 870
    }

#line 870
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 871
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 871
    }
    else
    {

#line 871
        fullH_0 = h_0;

#line 871
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 877
    float _S10 = pf_0(2U, kernelContext_2);

#line 877
    float _S11 = pf_0(105U, kernelContext_2);

#line 877
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 879
        float _S12 = pf_0(105U, kernelContext_2);

#line 879
        pixelAspect_0 = _S12;

#line 879
    }
    else
    {

#line 879
        pixelAspect_0 = 1.0f;

#line 879
    }
    float _S13 = float(fullW_0);

#line 880
    float _S14 = float(fullH_0);

#line 880
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 881
    float _S16 = pf_0(39U, kernelContext_2);

#line 881
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 882
    float _S18 = pf_0(40U, kernelContext_2);

#line 882
    float v_1 = (_S17 + _S18) * _S10;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 883
    float3 lens_0;
    if(isOrtho_0)
    {

#line 884
        lens_0 = float3(u_0, v_1, 0.0f);

#line 884
    }
    else
    {

#line 884
        lens_0 = float3(0.0f) ;

#line 884
    }

#line 884
    float _S19 = pf_0(3U, kernelContext_2);

#line 884
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 890
        float _S21 = pf_0(104U, kernelContext_2);

#line 890
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 891
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 895
            lens_0 = lens_1;

#line 895
            dc_0 = _S23;

#line 891
        }
        else
        {

#line 899
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 899
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 901
            lens_0 = lens_2;

#line 901
            dc_0 = _S26;

#line 891
        }

#line 887
    }
    else
    {

#line 906
        if(isOrtho_0)
        {

#line 906
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 906
        }
        else
        {

#line 906
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 906
        }

#line 887
    }

#line 908
    thread PathState_0 s_1;

#line 908
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 912
        float st_0 = _S28 * _S27;

#line 912
        float _S29 = pf_0(9U, kernelContext_2);

#line 912
        float _S30 = pf_0(13U, kernelContext_2);

#line 912
        float _S31 = pf_0(17U, kernelContext_2);

#line 919
        float3 _S32 = float3(_S29, _S30, _S31);

#line 919
        float _S33 = pf_0(87U, kernelContext_2);

#line 919
        float _S34 = pf_0(91U, kernelContext_2);

#line 919
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 918
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 918
        float _S37 = pf_0(10U, kernelContext_2);

#line 918
        float _S38 = pf_0(14U, kernelContext_2);

#line 918
        float _S39 = pf_0(18U, kernelContext_2);

#line 924
        float3 _S40 = float3(_S37, _S38, _S39);

#line 924
        float _S41 = pf_0(88U, kernelContext_2);

#line 924
        float _S42 = pf_0(92U, kernelContext_2);

#line 924
        float _S43 = pf_0(96U, kernelContext_2);

#line 923
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 923
        float _S44 = pf_0(11U, kernelContext_2);

#line 923
        float _S45 = pf_0(15U, kernelContext_2);

#line 923
        float _S46 = pf_0(19U, kernelContext_2);

#line 929
        float3 _S47 = float3(_S44, _S45, _S46);

#line 929
        float _S48 = pf_0(89U, kernelContext_2);

#line 929
        float _S49 = pf_0(93U, kernelContext_2);

#line 929
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 910
    }
    else
    {

#line 910
        uint r_1 = 0U;

#line 941
        for(;;)
        {

#line 941
            if(r_1 < 3U)
            {
            }
            else
            {

#line 941
                break;
            }
            uint _S51 = 4U * r_1;

#line 943
            uint _S52 = 8U + _S51;

#line 943
            uint _S53 = 9U + _S51;

#line 943
            uint _S54 = 10U + _S51;

#line 943
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

#line 941
            r_1 = r_1 + 1U;

#line 941
        }

#line 946
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 910
    }

#line 948
    (&s_1)->thr_0 = float3(1.0f) ;
    (&s_1)->rng_0 = (&rng_1)->state_0;
    (&s_1)->cls_0 = 0U;
    (&s_1)->lambda_0 = -1.0f;
    (&s_1)->pathLen_0 = 0.0f;
    (&s_1)->misPrev_0 = false;
    (&s_1)->restir_1 = false;
    (&s_1)->gi_0 = false;
    (&s_1)->qPrev_0 = 0.0f;
    (&s_1)->prevInst_0 = 0U;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S55 = float3(0.0f) ;

#line 960
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 960
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 960
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 960
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 960
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 960
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 834
struct Hit_0
{
    bool hit_0;
    uint inst_0;
    uint prim_0;
    float t_0;
    float2 bary_0;
    bool hasBary_0;
};


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 964 "shaders/include/pt_core.slang"
Hit_0 traceClosestMasked_0(float3 org_1, float3 dir_1, float tMin_0, float tMax_0, uint rayMask_0, KernelContext_0 thread* kernelContext_3)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = tMin_0;
    (&ray_0)->TMax_0 = tMax_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
    (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_3->scene_0), (rayMask_0), _slang_ray_flags_to_intersection_params((1U)));
    for(;;)
    {

#line 973
        bool _S56 = ((&q_1)->next());

#line 973
        if(_S56)
        {
        }
        else
        {

#line 973
            break;
        }

#line 973
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 975
    bool _S58 = _S57 == 1U;

#line 975
    (&h_1)->hit_0 = _S58;

#line 975
    uint _S59;
    if(_S58)
    {

#line 976
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 976
        _S59 = _S60;

#line 976
    }
    else
    {

#line 976
        _S59 = 0U;

#line 976
    }

#line 976
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 977
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 977
        _S59 = _S61;

#line 977
    }
    else
    {

#line 977
        _S59 = 0U;

#line 977
    }

#line 977
    (&h_1)->prim_0 = _S59;

#line 977
    float _S62;
    if((&h_1)->hit_0)
    {

#line 978
        float _S63 = ((&q_1)->get_committed_distance());

#line 978
        _S62 = _S63;

#line 978
    }
    else
    {

#line 978
        _S62 = 0.0f;

#line 978
    }

#line 978
    (&h_1)->t_0 = _S62;

#line 978
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 979
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 979
        _S64 = _S65;

#line 979
    }
    else
    {

#line 979
        _S64 = float2(0.0f) ;

#line 979
    }

#line 979
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1000
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 1000
    float _S66 = pf_0(101U, kernelContext_4);

#line 1000
    float _S67 = pf_0(102U, kernelContext_4);

#line 1000
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1004
        _S68 = _S67 <= 0.0f;

#line 1004
    }
    else
    {

#line 1004
        _S68 = false;

#line 1004
    }

#line 1004
    if(_S68)
    {

#line 1004
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 1005
    float _S70 = pf_0(10U, kernelContext_4);

#line 1005
    float _S71 = pf_0(14U, kernelContext_4);

#line 1005
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1007
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1008
        tMin_1 = _S66 / _S73;

#line 1008
    }
    else
    {

#line 1008
        tMin_1 = 0.0f;

#line 1008
    }

#line 1008
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1009
        tMax_1 = _S67 / _S73;

#line 1009
    }
    else
    {

#line 1009
        tMax_1 = 1.00000001504746622e+30f;

#line 1009
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1013
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 994
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 994
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 996
        rayMask_1 = 2U;

#line 996
    }
    else
    {

#line 996
        if(cls_1 == 1U)
        {

#line 996
            rayMask_1 = 4U;

#line 996
        }
        else
        {

#line 996
            rayMask_1 = 8U;

#line 996
        }

#line 996
    }

#line 996
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 69
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1241
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1241
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1629
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1632
    *(kernelContext_6->restir_0+(co_0 + 14U)) = _S76;
    *(kernelContext_6->restir_0+(co_0 + 27U)) = _S76;
    return;
}


#line 129
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_7)
{
    float limit_0 = (as_type<float>((kernelContext_7->params_0[int(83)])));

#line 131
    bool _S77;
    if(depth_0 > 0U)
    {

#line 132
        _S77 = limit_0 > 0.0f;

#line 132
    }
    else
    {

#line 132
        _S77 = false;

#line 132
    }

#line 132
    float3 _S78;

#line 132
    if(_S77)
    {
        float _S79 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S79 > limit_0)
        {

#line 135
            _S78 = c_0 * float3((limit_0 / _S79)) ;

#line 135
        }
        else
        {

#line 135
            _S78 = c_0;

#line 135
        }

#line 132
    }
    else
    {

#line 132
        _S78 = c_0;

#line 132
    }

#line 138
    return _S78;
}


#line 692
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_1)
{
    if(depth_1 == 0U)
    {

#line 695
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 694
    }
    else
    {

#line 696
        if(cls_2 == 0U)
        {

#line 697
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 696
        }
        else
        {

#line 698
            if(cls_2 == 1U)
            {

#line 699
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 698
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 698
            }

#line 696
        }

#line 694
    }

#line 702
    return;
}


#line 663
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_2, KernelContext_0 thread* kernelContext_8)
{

#line 663
    float3 _S80 = clampIndirect_0(depth_2, c_2, kernelContext_8);


    this_2->total_0 = this_2->total_0 + _S80;
    if(lightingCompiled_0)
    {

#line 668
        Parts_file_0(this_2, depth_2, cls_3, _S80);

#line 667
    }

    return;
}


#line 336
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_9)
{

#line 336
    bool _S81;

    if(any(isnan(rad_0)))
    {

#line 338
        _S81 = true;

#line 338
    }
    else
    {

#line 338
        _S81 = any(isinf(rad_0));

#line 338
    }

#line 338
    if(_S81)
    {

#line 339
        return;
    }

#line 340
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S82 = kernelContext_9->lighting_0+o_0;

#line 341
    *_S82 = *_S82 + rad_0.x;
    float device* _S83 = kernelContext_9->lighting_0+(o_0 + 1U);

#line 342
    *_S83 = *_S83 + rad_0.y;
    float device* _S84 = kernelContext_9->lighting_0+(o_0 + 2U);

#line 343
    *_S84 = *_S84 + rad_0.z;
    return;
}


#line 397
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 390
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_1 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_2);
    return float3(kernelContext_11->envPixels_0[o_1], kernelContext_11->envPixels_0[o_1 + 1U], kernelContext_11->envPixels_0[o_1 + 2U]);
}


#line 303
float lum_0(float3 c_3)
{

#line 303
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 441
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_3;

#line 443
    thread uint j_2;

#line 443
    envCoords_0(d_1, &i_3, &j_2, kernelContext_12);

#line 443
    float3 _S85 = envTexel_0(i_3, j_2, kernelContext_12);

    float _S86 = lum_0(_S85);

#line 445
    float _S87 = pf_0(26U, kernelContext_12);

#line 445
    return _S86 * _S87;
}


#line 416
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    uint w_3 = kernelContext_13->params_0[int(24)];
    uint h_3 = kernelContext_13->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S88 = h_3 - 1U;

#line 423
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S88));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S89 = int(w_3);

#line 428
    int _S90 = i0_0 % _S89;

#line 428
    int _S91 = (_S90 + _S89) % _S89;

#line 428
    uint x0_0 = uint(_S91);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S88)));
    uint _S92 = min(y0_0 + 1U, _S88);

#line 431
    float3 _S93 = envTexel_0(x0_0, y0_0, kernelContext_13);

#line 431
    float3 _S94 = envTexel_0(x1_0, y0_0, kernelContext_13);

#line 431
    float3 _S95 = envTexel_0(x0_0, _S92, kernelContext_13);

#line 431
    float3 _S96 = envTexel_0(x1_0, _S92, kernelContext_13);

#line 436
    float3 _S97 = float3(tx_0) ;

#line 436
    return mix(mix(_S93, _S94, _S97), mix(_S95, _S96, _S97), float3(ty_0) );
}


#line 407
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 409
    thread uint j_3;

#line 409
    envCoords_0(d_3, &i_4, &j_3, kernelContext_14);

#line 409
    float3 _S98 = envTexel_0(i_4, j_3, kernelContext_14);

    return _S98;
}


#line 157
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 171
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_15)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 155
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_16)
{

#line 155
    uint _S99 = 3U * v_3;

#line 155
    return float3(kernelContext_16->positions_0[_S99], kernelContext_16->positions_0[_S99 + 1U], kernelContext_16->positions_0[_S99 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_1)
{
    return float3(dot(xf_1->r0_0.xyz, p_1) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_1) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_1) + xf_1->r2_0.w);
}


#line 472
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 728
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_18)
{
    uint _S100 = instIdx_0 * 16U;

#line 730
    uint mi_0 = kernelContext_18->instances_0[_S100 + 2U] * 44U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 732
    bool _S101;
    if(tex_1 > 0U)
    {

#line 733
        _S101 = op_0 > 0.0f;

#line 733
    }
    else
    {

#line 733
        _S101 = false;

#line 733
    }

#line 733
    float op_1;

#line 733
    if(_S101)
    {
        uint tri_0 = kernelContext_18->instances_0[_S100 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_18->instances_0[_S100];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S102 = tri_0 + 1U;
        uint _S103 = tri_0 + 2U;

#line 739
        float3 _S104 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S102] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S102] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S103] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S103] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 739
        op_1 = op_0 * _S104.x;

#line 733
    }
    else
    {

#line 733
        op_1 = op_0;

#line 733
    }

#line 742
    return op_1;
}


#line 66
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 747
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_19)
{
    bool _S105 = kernelContext_19->params_0[int(81)] == 0U;

#line 749
    uint layer_0 = 0U;

#line 749
    float3 _S106 = o_2;

#line 749
    float _S107 = tmax_0;
    for(;;)
    {

#line 750
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 750
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S106;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S107;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_19->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 759
            bool _S108 = ((&q_2)->next());

#line 759
            if(_S108)
            {
            }
            else
            {

#line 759
                break;
            }

#line 759
        }
        uint _S109 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 760
        if(_S109 != 1U)
        {

#line 761
            return false;
        }

#line 762
        if(_S105)
        {

#line 763
            return true;
        }

#line 764
        uint _S110 = ((&q_2)->get_committed_instance_id());

#line 764
        uint _S111 = ((&q_2)->get_committed_primitive_id());

#line 764
        float2 _S112 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 764
        float _S113 = opacityAt_0(_S110, _S111, _S112, kernelContext_19);
        if(_S113 >= 1.0f)
        {

#line 766
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S106.x))) * 73856093U) ^ ((as_type<uint>((_S106.y))) * 19349663U)) ^ ((as_type<uint>((_S106.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S113)
        {

#line 775
            return true;
        }

#line 776
        float _S114 = ((&q_2)->get_committed_distance());

#line 776
        float adv_0 = _S114 + 9.9999997473787516e-05f;
        float3 _S115 = _S106 + d_4 * float3(adv_0) ;
        float _S116 = _S107 - adv_0;
        if(_S116 <= 0.0f)
        {

#line 780
            return false;
        }

#line 750
        layer_0 = layer_0 + 1U;

#line 750
        _S106 = _S115;

#line 750
        _S107 = _S116;

#line 750
    }

#line 782
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_2, float3 ng_0, float rayT_0)
{

    return p_2 + ng_0 * float3(max(max(max(abs(p_2.x), abs(p_2.y)), max(abs(p_2.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1242 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1242
    return pixel_4 * 80U + 56U;
}


#line 216
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_20)
{

#line 216
    uint _S117 = 3U * v_4;

#line 216
    return float3(kernelContext_20->vnormals_0[_S117], kernelContext_20->vnormals_0[_S117 + 1U], kernelContext_20->vnormals_0[_S117 + 2U]);
}


#line 164
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 188
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S118 = xf_2->r1_0.xyz;

#line 190
    float3 _S119 = xf_2->r2_0.xyz;

#line 190
    float3 c0_1 = cross(_S118, _S119);
    float3 _S120 = xf_2->r0_0.xyz;

#line 191
    float s_2;

#line 191
    if((dot(_S120, c0_1)) < 0.0f)
    {

#line 191
        s_2 = -1.0f;

#line 191
    }
    else
    {

#line 191
        s_2 = 1.0f;

#line 191
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_2)  * c0_1;
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S119, _S120);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S120, _S118);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_1)
{
    return float3(dot(nx_1->c0_0, n_1), dot(nx_1->c1_0, n_1), dot(nx_1->c2_0, n_1));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_5, float3 n_2)
{
    float l_0 = dot(n_2, n_2);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S121 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S121), 0.0f))  * _S121;
}

float3 shadingPointOffset_0(float3 p_3, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S122 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S123 = float3(b1_0) ;

#line 20
    float3 _S124 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S122 * n0_0 + _S123 * n1_0 + _S124 * n2_0, ng_1)) < 0.0f)
    {

#line 24
        s_3 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_3 = 1.0f;

#line 24
    }
    return p_3 + _S122 * terminatorLift_0(p_3 - p0_0, float3(s_3)  * n0_0) + _S123 * terminatorLift_0(p_3 - p1_0, float3(s_3)  * n1_0) + _S124 * terminatorLift_0(p_3 - p2_0, float3(s_3)  * n2_0);
}


#line 317 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_21)
{

#line 317
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 20U + 5888U + 2U * inst_1 + 1U];
}


#line 316
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_22)
{

#line 316
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 20U + 5888U + 2U * inst_2];
}


uint emitterLightGroup_0(float packed_0)
{

#line 320
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 321
float emitterSpreadCos_0(float packed_1)
{

#line 321
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 328
        return 1.0f;
    }

#line 329
    if(cosOut_0 <= cosHalf_0)
    {

#line 330
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 791
float3 spectralWeight_0(float u_1)
{
    float lam_0 = 660.0f - 220.0f * u_1;
    float dr_0 = (lam_0 - 615.0f) / 42.0f;
    float dv_0 = (lam_0 - 445.0f) / 16.0f;
    float dg_0 = (lam_0 - 540.0f) / 42.0f;
    float db_0 = (lam_0 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}



float dispersiveIor_0(float ior_0, float dispersion_0, float u_2)
{
    float lam_1 = 660.0f - 220.0f * u_2;


    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 272
void basis_0(float3 n_3, float3 thread* t_1, float3 thread* b_0)
{

#line 272
    float3 a_1;

    if((abs(n_3.x)) > 0.89999997615814209f)
    {

#line 274
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 274
    }
    else
    {

#line 274
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 274
    }
    float3 _S125 = normalize(cross(n_3, a_1));

#line 275
    *b_0 = _S125;
    *t_1 = cross(_S125, n_3);
    return;
}


#line 261
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 265
        return 1.0f;
    }

#line 266
    float cost_0 = sqrt(1.0f - s2_0);
    float _S126 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S126) / (cosi_0 + _S126);
    float _S127 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S127 - cost_0) / (_S127 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 314
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_23)
{

#line 314
    return (as_type<float>((kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 20U + i_5])));
}


#line 512
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_24)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S128 = min(uint(x_1), 30U);
    uint _S129 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S128);
    float fy_1 = y_0 - float(_S129);
    uint _S130 = _S129 * 32U + _S128;

#line 520
    float _S131 = albedoAt_0(_S130, kernelContext_24);

#line 520
    float _S132 = albedoAt_0(_S130 + 1U, kernelContext_24);

#line 520
    float a_2 = mix(_S131, _S132, fx_1);
    uint _S133 = (_S129 + 1U) * 32U + _S128;

#line 521
    float _S134 = albedoAt_0(_S133, kernelContext_24);

#line 521
    float _S135 = albedoAt_0(_S133 + 1U, kernelContext_24);
    return mix(a_2, mix(_S134, _S135, fx_1), fy_1);
}


#line 539
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_1, bool outside_0, KernelContext_0 thread* kernelContext_25)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_1 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S136 = min(uint(x_2), 14U);
    uint _S137 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S138 = x_2 - float(_S136);
    float _S139 = y_1 - float(_S137);
    float fz_0 = z_0 - float(z0_0);

#line 549
    uint k_0;
    if(outside_0)
    {

#line 550
        k_0 = 0U;

#line 550
    }
    else
    {

#line 550
        k_0 = 9U;

#line 550
    }

#line 550
    uint _S140 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 551
    k_0 = 0U;
    for(;;)
    {

#line 552
        if(k_0 < 2U)
        {
        }
        else
        {

#line 552
            break;
        }

        uint _S141 = 1280U + (_S140 + ((z0_0 + k_0) * 16U + _S137) * 16U + _S136);

#line 555
        float _S142 = albedoAt_0(_S141, kernelContext_25);

#line 555
        float _S143 = albedoAt_0(_S141 + 1U, kernelContext_25);

#line 555
        float a_3 = mix(_S142, _S143, _S138);
        uint _S144 = _S141 + 16U;

#line 556
        float _S145 = albedoAt_0(_S144, kernelContext_25);

#line 556
        float _S146 = albedoAt_0(_S144 + 1U, kernelContext_25);
        c_4[k_0] = mix(a_3, mix(_S145, _S146, _S138), _S139);

#line 552
        k_0 = k_0 + 1U;

#line 552
    }

#line 559
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_26)
{
    float x_3 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_2) * 15.0f;
    uint _S147 = min(uint(x_3), 14U);
    uint _S148 = min(uint(y_2), 14U);
    float fx_2 = x_3 - float(_S147);
    float fy_2 = y_2 - float(_S148);
    uint _S149 = 1024U + _S148 * 16U + _S147;

#line 571
    float _S150 = albedoAt_0(_S149, kernelContext_26);

#line 571
    float _S151 = albedoAt_0(_S149 + 1U, kernelContext_26);

#line 571
    float a_4 = mix(_S150, _S151, fx_2);
    uint _S152 = 1024U + (_S148 + 1U) * 16U + _S147;

#line 572
    float _S153 = albedoAt_0(_S152, kernelContext_26);

#line 572
    float _S154 = albedoAt_0(_S152 + 1U, kernelContext_26);
    return mix(a_4, mix(_S153, _S154, fx_2), fy_2);
}


#line 218
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 204
float3 transformPoint_0(uint base_1, float3 p_4, KernelContext_0 thread* kernelContext_27)
{

#line 204
    InstXform_0 _S155 = loadInstXform_0(base_1, kernelContext_27);

#line 204
    thread InstXform_0 _S156 = _S155;

#line 204
    float3 _S157 = xformPoint_0(&_S156, p_4);

    return _S157;
}


#line 1018
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_28)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_28->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_28->instances_0[inst_3];
    uint _S158 = inst_3 + 4U;

#line 1023
    float3 _S159 = vertexPos_0(kernelContext_28->indices_0[tri_1] + vo_1, kernelContext_28);

#line 1023
    float3 _S160 = transformPoint_0(_S158, _S159, kernelContext_28);

#line 1023
    float3 _S161 = vertexPos_0(kernelContext_28->indices_0[tri_1 + 1U] + vo_1, kernelContext_28);

#line 1023
    float3 _S162 = transformPoint_0(_S158, _S161, kernelContext_28);

#line 1023
    float3 _S163 = vertexPos_0(kernelContext_28->indices_0[tri_1 + 2U] + vo_1, kernelContext_28);

#line 1023
    float3 _S164 = transformPoint_0(_S158, _S163, kernelContext_28);


    float3 c_5 = cross(_S162 - _S160, _S164 - _S160);
    float l2_0 = dot(c_5, c_5);

#line 1027
    float3 _S165;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1028
        _S165 = c_5 * float3(rsqrt(l2_0)) ;

#line 1028
    }
    else
    {

#line 1028
        _S165 = float3(0.0f, 1.0f, 0.0f);

#line 1028
    }

#line 1028
    return _S165;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_29)
{

#line 1046
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1049
    uint hop_0 = 0U;

#line 1049
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1050
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1050
            break;
        }
        float rem_0 = tMax_2 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1054
            return false;
        }

#line 1055
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_29->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1062
            bool _S166 = ((&q_3)->next());

#line 1062
            if(_S166)
            {
            }
            else
            {

#line 1062
                break;
            }

#line 1062
        }
        uint _S167 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1063
        if(_S167 != 1U)
        {

#line 1064
            return false;
        }

#line 1065
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S168 = ((&q_3)->get_committed_instance_id());

#line 1066
        if(_S168 == targetInst_0)
        {
            uint prim_2 = ((&q_3)->get_committed_primitive_id());

#line 1068
            float3 _S169 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_29);

            if((dot(rd_0, _S169)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S169;
                *exitPrim_0 = prim_2;
                float2 _S170 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1075
                *exitBary_0 = _S170;
                return true;
            }

#line 1066
        }

#line 1079
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1050
        hop_0 = hop_0 + 1U;

#line 1050
        walked_0 = walked_1;

#line 1050
    }

#line 1081
    return false;
}


#line 211
float3 transformNormal_0(uint base_2, float3 n_4, KernelContext_0 thread* kernelContext_30)
{

#line 211
    InstXform_0 _S171 = loadInstXform_0(base_2, kernelContext_30);

#line 211
    thread InstXform_0 _S172 = _S171;

#line 211
    NormalXform_0 _S173 = makeNormalXform_0(&_S172);

#line 211
    thread NormalXform_0 _S174 = _S173;

#line 211
    float3 _S175 = xformNormal_0(&_S174, n_4);

    return _S175;
}


#line 1086
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_2, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_31)
{
    uint inst_4 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_31->instances_0[inst_4 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_31->instances_0[inst_4];
    uint i0_1 = kernelContext_31->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_31->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_31->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_2.x;
    float b2_1 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1096
    float3 _S176 = vertexNormal_0(i0_1, kernelContext_31);
    float3 _S177 = float3(b0_0)  * _S176;

#line 1097
    float3 _S178 = vertexNormal_0(i1_0, kernelContext_31);

#line 1097
    float3 _S179 = _S177 + float3(b1_1)  * _S178;

#line 1097
    float3 _S180 = vertexNormal_0(i2_0, kernelContext_31);

#line 1097
    float3 nsObj_0 = _S179 + float3(b2_1)  * _S180;

#line 1097
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1099
        float3 _S181 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_31);

        float3 ns_1 = normalize(_S181);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1102
            ns_0 = - ns_1;

#line 1102
        }
        else
        {

#line 1102
            ns_0 = ns_1;

#line 1102
        }

#line 1099
    }
    else
    {

#line 1099
        ns_0 = ngOut_0;

#line 1099
    }

#line 1105
    uint mi_1 = kernelContext_31->instances_0[inst_4 + 2U] * 44U;
    uint texNm_0 = uint(kernelContext_31->materials_0[mi_1 + 13U]);

#line 1106
    bool _S182;
    if(texNm_0 > 0U)
    {

#line 1107
        _S182 = bumpWeight_0 > 0.0099999997764825821f;

#line 1107
    }
    else
    {

#line 1107
        _S182 = false;

#line 1107
    }

#line 1107
    if(_S182)
    {
        uint _S183 = inst_4 + 4U;

#line 1109
        float3 _S184 = vertexPos_0(i0_1, kernelContext_31);

#line 1109
        float3 _S185 = transformPoint_0(_S183, _S184, kernelContext_31);

#line 1109
        float3 _S186 = vertexPos_0(i1_0, kernelContext_31);

#line 1109
        float3 _S187 = transformPoint_0(_S183, _S186, kernelContext_31);

#line 1109
        float3 _S188 = vertexPos_0(i2_0, kernelContext_31);

#line 1109
        float3 _S189 = transformPoint_0(_S183, _S188, kernelContext_31);


        float3 e1_0 = _S187 - _S185;
        float3 e2_0 = _S189 - _S185;
        uint _S190 = 8U * i0_1;

#line 1114
        float2 uv0_1 = float2(kernelContext_31->uvs_0[_S190], kernelContext_31->uvs_0[_S190 + 1U]);
        uint _S191 = 8U * i1_0;
        uint _S192 = 8U * i2_0;
        float2 _S193 = float2(kernelContext_31->uvs_0[_S191], kernelContext_31->uvs_0[_S191 + 1U]) - uv0_1;

#line 1117
        float2 _S194 = float2(kernelContext_31->uvs_0[_S192], kernelContext_31->uvs_0[_S192 + 1U]) - uv0_1;

#line 1117
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S193 + float2(b2_1)  * _S194;


        float _S195 = _S193.x;

#line 1120
        float _S196 = _S194.y;

#line 1120
        float _S197 = _S194.x;

#line 1120
        float _S198 = _S193.y;

#line 1120
        float det_0 = _S195 * _S196 - _S197 * _S198;

#line 1120
        float3 _S199 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S196)  - e2_0 * float3(_S198) ) / _S199;
        float3 dPdv_0 = (e2_0 * float3(_S195)  - e1_0 * float3(_S197) ) / _S199;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1124
            _S182 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1124
        }
        else
        {

#line 1124
            _S182 = false;

#line 1124
        }

#line 1124
        if(_S182)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1127
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1128
                bt_1 = - bt_0;

#line 1128
            }
            else
            {

#line 1128
                bt_1 = bt_0;

#line 1128
            }

#line 1128
            float3 _S200 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_31);

            float3 nt_0 = _S200 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_31->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1131
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1124
        }

#line 1107
    }

#line 1135
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1135
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1135
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_32)
{

#line 1155
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S201 = float3(1.0f) ;

#line 1158
    *rwThr_0 = _S201;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1159
    float3 _S202 = float3(1.0f) ;

    float3 sssAlpha_0 = _S202 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S203 = float3(9.9999997473787516e-05f) ;
    float3 _S204 = _S202 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S201 - sssAlpha_0), _S203)), float3(0.18000000715255737f) , _S201), _S203);


    float _S205 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S206 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S207 = - ngIn_0;

#line 1172
    thread float3 tIn_0;

#line 1172
    thread float3 bIn_0;
    basis_0(_S207, &tIn_0, &bIn_0);
    float _S208 = Rng_next_0(rng_2);

#line 1174
    float _S209 = Rng_next_0(rng_2);

#line 1174
    float3 dLoc_0 = cosineLocal_0(_S208, _S209);

#line 1174
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S207);

#line 1174
    uint step_0 = 0U;

#line 1174
    float3 pos_0 = _S206;


    for(;;)
    {

#line 1177
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1177
            break;
        }
        float3 _S210 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S210.x + _S210.y + _S210.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1182
            return false;
        }

#line 1183
        float3 cpdf_0 = _S210 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S211 = cpdf_0.x;

#line 1185
        uint ch_0;

#line 1185
        if(uc_0 < _S211)
        {

#line 1185
            ch_0 = 0U;

#line 1185
        }
        else
        {

#line 1185
            if(uc_0 < (_S211 + cpdf_0.y))
            {

#line 1185
                ch_0 = 1U;

#line 1185
            }
            else
            {

#line 1185
                ch_0 = 2U;

#line 1185
            }

#line 1185
        }

        float _S212 = Rng_next_0(rng_2);

#line 1187
        float tStep_0 = - log(max(1.0f - _S212, 9.99999997475242708e-07f)) / _S204[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1192
        bool _S213 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_32);
        if(_S213)
        {
            float3 tr_0 = exp(- _S204 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1198
                return false;
            }

#line 1199
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1201
            float3 _S214 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S205, kernelContext_32);
            *nExitShade_0 = _S214;
            return true;
        }

#line 1203
        float3 _S215 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S215;
        float3 tr_1 = exp(- _S204 * _S215);
        float pdfScat_0 = dot(cpdf_0, _S204 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1210
            return false;
        }

#line 1211
        *rwThr_0 = *rwThr_0 * (_S204 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S216 = Rng_next_0(rng_2);

#line 1214
        float cosT_0 = 1.0f - 2.0f * _S216;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S217 = Rng_next_0(rng_2);

#line 1216
        float phi_1 = 6.2831854820251465f * _S217;
        float3 _S218 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S219 = Rng_next_0(rng_2);

#line 1223
            if(_S219 > pr_0)
            {

#line 1224
                return false;
            }

#line 1225
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1220
        }

#line 1177
        uint _S220 = step_0 + 1U;

#line 1177
        rd_1 = _S218;

#line 1177
        step_0 = _S220;

#line 1177
        pos_0 = pos_1;

#line 1177
    }

#line 1228
    return false;
}


#line 63
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 147
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_33)
{
    uint w_4 = kernelContext_33->params_0[int(0)];
    uint _S221 = pixel_5 / w_4;

#line 150
    uint _S222 = _S221 * 32U / kernelContext_33->params_0[int(1)];

#line 150
    uint _S223 = _S222 * 32U;

#line 150
    uint _S224 = pixel_5 % w_4;

#line 150
    uint _S225 = _S224 * 32U / w_4;

#line 150
    uint tile_0 = _S223 + _S225;
    return ((kernelContext_33->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 348
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_34)
{
    float _S226 = dot(d_6, float3((as_type<float>((kernelContext_34->lights_0[po_0]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 2U])))));
    float _S227 = dot(d_6, float3((as_type<float>((kernelContext_34->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_34->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 353
    float ph_0;
    if((abs(_S226) + abs(_S227)) > 1.00000001168609742e-07f)
    {

#line 354
        ph_0 = degrees_0(atan2(_S227, _S226));

#line 354
    }
    else
    {

#line 354
        ph_0 = 0.0f;

#line 354
    }
    if(ph_0 < 0.0f)
    {

#line 355
        ph_0 = ph_0 + 360.0f;

#line 355
    }

    uint _S228 = min(uint(th_0), 179U);
    uint _S229 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S228);

    uint t_2 = po_0 + 9U;
    uint _S230 = t_2 + _S229 * 181U + _S228;
    uint _S231 = t_2 + (_S229 + 1U) * 181U + _S228;
    return mix(mix((as_type<float>((kernelContext_34->lights_0[_S230]))), (as_type<float>((kernelContext_34->lights_0[_S230 + 1U]))), ft_0), mix((as_type<float>((kernelContext_34->lights_0[_S231]))), (as_type<float>((kernelContext_34->lights_0[_S231 + 1U]))), ft_0), ph_0 - float(_S229));
}


#line 245
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S232 = h_7.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S232 * _S232;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S233 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S234 = v_5.x;

#line 235
    float _S235 = v_5.y;

#line 235
    return 2.0f * _S233 / (_S233 + sqrt(ax_1 * ax_1 * _S234 * _S234 + ay_1 * ay_1 * _S235 * _S235 + _S233 * _S233));
}


#line 253
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 482
struct Surface_0
{
    float3 albedo_1;
    float metallic_0;
    float alpha_1;
    float alphaX_0;
    float alphaY_0;
    float transmission_1;
    float ior_2;
    float eta_1;
    float fSel_0;
    float fSelEval_0;
    float tComp_0;
    float coat_0;
    float coatAlpha_0;
    float3 sheenColor_0;
    float sheenAlpha_0;
    float sheenP_0;
    float coatP_0;
    float coatAtten_0;
};


#line 529
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_35)
{
    if(kernelContext_35->params_0[int(29)] == 0U)
    {

#line 532
        return float3(1.0f) ;
    }

#line 532
    float3 _S236 = s_4->albedo_1;

#line 532
    float _S237 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_35);

    return float3(1.0f)  + _S236 * float3((1.0f / max(_S237, 0.05000000074505806f) - 1.0f)) ;
}


#line 578
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_2)
{



    return (2.0f + 1.0f / alpha_2) * pow(sqrt(max(1.0f - hz_0 * hz_0, 0.0f)), 1.0f / alpha_2) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 238
float D_0(float hz_1, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_8 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_8 * d_8);
}


#line 225
float G1_0(float cosT_1, float alpha_4)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 504
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 588
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_36)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S238 = max(dot(woL_0, hh_0), 0.0f);

    float _S239 = woL_0.z;

#line 593
    float _S240 = 4.0f * _S239;

#line 593
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S240;

#line 593
    float _S241 = s_5->transmission_1;

    thread Lobes_0 l_1;

#line 595
    float _S242 = s_5->metallic_0;

#line 595
    float3 _S243 = s_5->albedo_1;
    float3 _S244 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_1, _S238);

#line 596
    float3 _S245 = multiscatterFactor_0(s_5, _S239, kernelContext_36);
    float _S246 = 1.0f - _S242;

#line 597
    float _S247 = 1.0f - _S241;

#line 596
    (&l_1)->specular_1 = _S244 * _S245 * float3(core_0)  + float3((_S246 * (_S241 * fresnelDielectric_0(_S238, s_5->eta_1) * s_5->tComp_0 + _S247 * fresnelDielectric_0(_S238, s_5->ior_2)) * core_0)) ;

    float _S248 = wiL_0.z;

#line 598
    (&l_1)->diffuse_0 = float3((_S246 * _S247 * (1.0f - s_5->fSelEval_0)))  * _S243 * float3((_S248 / 3.1415927410125732f)) ;

#line 598
    float _S249 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 600
        float3 _S250 = float3((1.0f - _S249)) ;

        (&l_1)->specular_1 = _S250 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S239, _S248, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S250;

#line 600
    }

#line 600
    float _S251 = s_5->coat_0;

#line 605
    if((s_5->coat_0) > 0.0f)
    {

#line 605
        float3 _S252 = float3((1.0f - s_5->coatAtten_0)) ;



        (&l_1)->specular_1 = _S252 * (&l_1)->specular_1 + float3((_S251 * fresnelDielectric_0(_S238, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S239, s_5->coatAlpha_0) * G1_0(_S248, s_5->coatAlpha_0) / _S240))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S252;

#line 605
    }

#line 612
    return l_1;
}


#line 672
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_37)
{
    if(depth_3 > 0U)
    {

#line 674
        float3 _S253 = clampIndirect_0(depth_3, c_7, kernelContext_37);


        this_3->total_0 = this_3->total_0 + _S253;
        if(lightingCompiled_0)
        {

#line 679
            Parts_file_0(this_3, depth_3, cls_4, _S253);

#line 678
        }

#line 674
    }
    else
    {

#line 683
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 684
        }

#line 674
    }

#line 690
    return;
}


#line 369
void addSlot_0(uint pixel_6, uint slot_0, float3 u_3, float3 s_6, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_38)
{

#line 369
    bool _S254;

    if(any(isnan(u_3)))
    {

#line 371
        _S254 = true;

#line 371
    }
    else
    {

#line 371
        _S254 = any(isinf(u_3));

#line 371
    }

#line 371
    if(_S254)
    {

#line 371
        _S254 = true;

#line 371
    }
    else
    {

#line 371
        _S254 = any(isnan(s_6));

#line 371
    }

#line 371
    if(_S254)
    {

#line 371
        _S254 = true;

#line 371
    }
    else
    {

#line 371
        _S254 = any(isinf(s_6));

#line 371
    }

#line 371
    if(_S254)
    {

#line 372
        return;
    }

#line 373
    uint o_3 = 89U * pixel_6 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_6);
    float device* _S255 = kernelContext_38->lighting_0+o_3;

#line 376
    *_S255 = *_S255 + u_3.x;
    float device* _S256 = kernelContext_38->lighting_0+(o_3 + 1U);

#line 377
    *_S256 = *_S256 + u_3.y;
    float device* _S257 = kernelContext_38->lighting_0+(o_3 + 2U);

#line 378
    *_S257 = *_S257 + u_3.z;
    float device* _S258 = kernelContext_38->lighting_0+(o_3 + 3U);

#line 379
    *_S258 = *_S258 + w_5;
    float device* _S259 = kernelContext_38->lighting_0+(o_3 + 4U);

#line 380
    *_S259 = *_S259 + w_5 * r_5;
    float device* _S260 = kernelContext_38->lighting_0+(o_3 + 5U);

#line 381
    *_S260 = *_S260 + s_6.x;
    float device* _S261 = kernelContext_38->lighting_0+(o_3 + 6U);

#line 382
    *_S261 = *_S261 + s_6.y;
    float device* _S262 = kernelContext_38->lighting_0+(o_3 + 7U);

#line 383
    *_S262 = *_S262 + s_6.z;
    float device* _S263 = kernelContext_38->lighting_0+(o_3 + 8U);

#line 384
    *_S263 = *_S263 + wd_0 * wi_0.x;
    float device* _S264 = kernelContext_38->lighting_0+(o_3 + 9U);

#line 385
    *_S264 = *_S264 + wd_0 * wi_0.y;
    float device* _S265 = kernelContext_38->lighting_0+(o_3 + 10U);

#line 386
    *_S265 = *_S265 + wd_0 * wi_0.z;
    float device* _S266 = kernelContext_38->lighting_0+(o_3 + 11U);

#line 387
    *_S266 = *_S266 + wd_0 * lit_0;
    return;
}


#line 617
float3 evalTransmissive_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1)
{

#line 617
    float _S267 = s_7->transmission_1;

#line 617
    bool _S268;

    if((s_7->transmission_1) <= 0.0f)
    {

#line 619
        _S268 = true;

#line 619
    }
    else
    {

#line 619
        _S268 = (s_7->metallic_0) >= 1.0f;

#line 619
    }

#line 619
    if(_S268)
    {

#line 619
        _S268 = true;

#line 619
    }
    else
    {

#line 619
        _S268 = (s_7->alpha_1) < 0.0020000000949949026f;

#line 619
    }

#line 619
    if(_S268)
    {

#line 619
        _S268 = true;

#line 619
    }
    else
    {

#line 619
        _S268 = (wiL_1.z) >= 0.0f;

#line 619
    }

#line 619
    if(_S268)
    {

#line 620
        return float3(0.0f) ;
    }

#line 620
    float _S269 = s_7->eta_1;
    if((abs(s_7->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 622
        return float3(0.0f) ;
    }

#line 623
    float3 ht_0 = - (woL_1 + float3(_S269)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 626
        return float3(0.0f) ;
    }

#line 627
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 627
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 628
        ht_2 = - ht_1;

#line 628
    }
    else
    {

#line 628
        ht_2 = ht_1;

#line 628
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 632
        _S268 = true;

#line 632
    }
    else
    {

#line 632
        _S268 = lh_0 >= 0.0f;

#line 632
    }

#line 632
    if(_S268)
    {

#line 633
        return float3(0.0f) ;
    }

#line 634
    float denom_0 = vh_0 + _S269 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 637
        return float3(0.0f) ;
    }



    return s_7->albedo_1 * float3(((1.0f - s_7->metallic_0) * _S267 * (1.0f - s_7->sheenP_0) * (1.0f - s_7->coatAtten_0) * s_7->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S269)) * DAniso_0(ht_2, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_1, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_1, s_7->alphaX_0, s_7->alphaY_0)) / denom2_0))) ;
}


#line 1244
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1244
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1514
void restirGbuffer_0(uint pixel_7, float3 p_5, float3 n_5, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_39)
{
    uint co_1 = restirBase_0(pixel_7, kernelContext_39->params_0[int(6)] & 1U);
    *(kernelContext_39->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_39->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_39->restir_0+(co_1 + 8U)) = p_5.x;
    *(kernelContext_39->restir_0+(co_1 + 9U)) = p_5.y;
    *(kernelContext_39->restir_0+(co_1 + 10U)) = p_5.z;
    *(kernelContext_39->restir_0+(co_1 + 11U)) = n_5.x;
    *(kernelContext_39->restir_0+(co_1 + 12U)) = n_5.y;
    *(kernelContext_39->restir_0+(co_1 + 13U)) = n_5.z;
    *(kernelContext_39->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_39->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1267
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S270 = Rng_next_0(rng_3);

#line 1275
    float angle_0 = _S270 * 6.2831854820251465f;
    float _S271 = Rng_next_0(rng_3);

#line 1276
    float rad_1 = sqrt(_S271) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1278
    bool _S272;
    if((*dx_0) != int(0))
    {

#line 1279
        _S272 = true;

#line 1279
    }
    else
    {

#line 1279
        _S272 = (*dy_0) != int(0);

#line 1279
    }

#line 1279
    return _S272;
}


#line 1247
bool restirCompatible_0(uint ro_1, float3 p_6, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_40)
{
    if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1250
        return false;
    }
    if((dot(float3(*(kernelContext_40->restir_0+(ro_1 + 11U)), *(kernelContext_40->restir_0+(ro_1 + 12U)), *(kernelContext_40->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1253
        return false;
    }

#line 1254
    if((abs(*(kernelContext_40->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1255
        return false;
    }

#line 1256
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_40->restir_0+(ro_1 + 15U));

#line 1258
        bool _S273;

        if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1260
            _S273 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1260
        }
        else
        {

#line 1260
            _S273 = false;

#line 1260
        }

#line 1259
        return _S273;
    }


    return (length(float3(*(kernelContext_40->restir_0+(ro_1 + 8U)), *(kernelContext_40->restir_0+(ro_1 + 9U)), *(kernelContext_40->restir_0+(ro_1 + 10U))) - p_6)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 645
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_41)
{

#line 645
    Lobes_0 _S274 = evalLobes_0(s_8, woL_2, wiL_2, kernelContext_41);


    return _S274.specular_1 + _S274.diffuse_0;
}


#line 1533
void restirGIPrepare_0(uint pixel_8, uint objMat_2, float3 p_7, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_42)
{
    uint w_6 = kernelContext_42->params_0[int(0)];
    uint _S275 = kernelContext_42->params_0[int(6)] & 1U;
    float _S276 = float(max(kernelContext_42->params_0[int(38)], 1U));



    float3 _S277 = float3(0.0f) ;

#line 1541
    bool hasHistory_0;



    if(kernelContext_42->params_0[int(6)] > 0U)
    {

#line 1545
        hasHistory_0 = true;

#line 1545
    }
    else
    {

#line 1545
        hasHistory_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1545
    }

#line 1545
    uint k_1;

#line 1545
    float pSel_0;

#line 1545
    float mTotal_0;

#line 1545
    float wsum_0;

#line 1545
    float3 cSel_0;

#line 1545
    float3 xSel_0;

#line 1545
    float3 nSel_0;

#line 1545
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1546
        bool crossFrame_0;

        if(kernelContext_42->params_0[int(6)] == 0U)
        {

#line 1548
            crossFrame_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1548
        }
        else
        {

#line 1548
            crossFrame_0 = false;

#line 1548
        }
        uint _S278 = pixel_8 % w_6;

#line 1549
        int nx_2 = int(_S278);
        uint _S279 = pixel_8 / w_6;

#line 1550
        int ny_0 = int(_S279);

#line 1550
        uint _S280;

        if(crossFrame_0)
        {

#line 1552
            _S280 = 0U;

#line 1552
        }
        else
        {

#line 1552
            _S280 = kernelContext_42->params_0[int(85)];

#line 1552
        }
        int _S281 = int(kernelContext_42->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_42->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_42->params_0[int(43)] * 1759714724U)));

#line 1556
        pSel_0 = 0.0f;

#line 1556
        cSel_0 = _S277;

#line 1556
        xSel_0 = _S277;

#line 1556
        nSel_0 = _S277;

#line 1556
        lSel_0 = _S277;

#line 1556
        k_1 = 0U;

#line 1556
        mTotal_0 = 0.0f;

#line 1556
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1557
            if(k_1 < (1U + _S280))
            {
            }
            else
            {

#line 1557
                break;
            }

#line 1557
            bool _S282;

#line 1557
            bool _S283;

#line 1557
            int ny_1;

#line 1557
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1563
                thread int dy_1;
                bool _S284 = sampleDiskOffset_0(_S281, &nrng_0, &dx_1, &dy_1);

#line 1564
                if(!_S284)
                {

#line 1565
                    k_1 = k_1 + 1U;

#line 1557
                    continue;
                }

#line 1566
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1568
                    hasHistory_0 = true;

#line 1568
                }
                else
                {

#line 1568
                    hasHistory_0 = ny_2 < int(0);

#line 1568
                }

#line 1568
                if(hasHistory_0)
                {

#line 1568
                    _S282 = true;

#line 1568
                }
                else
                {

#line 1568
                    _S282 = nx_4 >= int(w_6);

#line 1568
                }

#line 1568
                if(_S282)
                {

#line 1568
                    _S283 = true;

#line 1568
                }
                else
                {

#line 1568
                    _S283 = ny_2 >= int(kernelContext_42->params_0[int(1)]);

#line 1568
                }

#line 1568
                if(_S283)
                {

#line 1569
                    k_1 = k_1 + 1U;

#line 1557
                    continue;
                }

#line 1557
                ny_1 = ny_2;

#line 1557
                nx_3 = nx_4;



            }
            else
            {

#line 1561
                ny_1 = ny_0;

#line 1561
                nx_3 = nx_2;

#line 1561
            }

#line 1571
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S275 ^ 1U);

#line 1571
            float _S285 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1572
                hasHistory_0 = k_1 == 0U;

#line 1572
            }
            else
            {

#line 1572
                hasHistory_0 = false;

#line 1572
            }

#line 1572
            bool _S286 = restirCompatible_0(ro_2, p_7, n_7, pHitT_2, _S285, objMat_2, hasHistory_0, kernelContext_42);

#line 1572
            if(!_S286)
            {

#line 1573
                k_1 = k_1 + 1U;

#line 1557
                continue;
            }

#line 1574
            float _S287 = min(*(kernelContext_42->restir_0+(ro_2 + 26U)), _S276);
            if(_S287 <= 0.0f)
            {

#line 1576
                k_1 = k_1 + 1U;

#line 1557
                continue;
            }

#line 1577
            float mTotal_1 = mTotal_0 + _S287;
            if((as_type<uint>((*(kernelContext_42->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1578
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1557
                continue;
            }

#line 1580
            float3 pq_0 = float3(*(kernelContext_42->restir_0+(ro_2 + 8U)), *(kernelContext_42->restir_0+(ro_2 + 9U)), *(kernelContext_42->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_42->restir_0+(ro_2 + 16U)), *(kernelContext_42->restir_0+(ro_2 + 17U)), *(kernelContext_42->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_42->restir_0+(ro_2 + 19U)), *(kernelContext_42->restir_0+(ro_2 + 20U)), *(kernelContext_42->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_42->restir_0+(ro_2 + 22U)), *(kernelContext_42->restir_0+(ro_2 + 23U)), *(kernelContext_42->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_7;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_7, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1591
                _S282 = true;

#line 1591
            }
            else
            {

#line 1591
                _S282 = dR_0 < 0.0010000000474974513f;

#line 1591
            }

#line 1591
            if(_S282)
            {

#line 1591
                _S283 = true;

#line 1591
            }
            else
            {

#line 1591
                _S283 = dQ_0 < 0.0010000000474974513f;

#line 1591
            }

#line 1591
            bool _S288;

#line 1591
            if(_S283)
            {

#line 1591
                _S288 = true;

#line 1591
            }
            else
            {

#line 1591
                _S288 = cosR_0 < 0.05000000074505806f;

#line 1591
            }

#line 1591
            bool _S289;

#line 1591
            if(_S288)
            {

#line 1591
                _S289 = true;

#line 1591
            }
            else
            {

#line 1591
                _S289 = cosQ_0 < 0.05000000074505806f;

#line 1591
            }

#line 1591
            if(_S289)
            {

#line 1591
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1557
                continue;
            }

#line 1593
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1593
            bool _S290;
            if(jac_0 > 5.0f)
            {

#line 1594
                _S290 = true;

#line 1594
            }
            else
            {

#line 1594
                _S290 = jac_0 < 0.20000000298023224f;

#line 1594
            }

#line 1594
            if(_S290)
            {

#line 1594
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1557
                continue;
            }

#line 1557
            float3 _S291 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_42);

#line 1596
            float3 c_8 = _S291 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1597
            bool _S292;
            if(phat_0 <= 0.0f)
            {

#line 1598
                _S292 = true;

#line 1598
            }
            else
            {

#line 1598
                _S292 = !isfinite(phat_0);

#line 1598
            }

#line 1598
            bool _S293;

#line 1598
            if(_S292)
            {

#line 1598
                _S293 = true;

#line 1598
            }
            else
            {

#line 1598
                bool _S294 = occluded_0(p_7, wi_1, dR_0 * 0.99900001287460327f, kernelContext_42);

#line 1598
                _S293 = _S294;

#line 1598
            }

#line 1598
            if(_S293)
            {

#line 1598
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1557
                continue;
            }

#line 1600
            float wgt_0 = phat_0 * *(kernelContext_42->restir_0+(ro_2 + 25U)) * _S287 * jac_0;

#line 1600
            bool _S295;
            if(!isfinite(wgt_0))
            {

#line 1601
                _S295 = true;

#line 1601
            }
            else
            {

#line 1601
                _S295 = wgt_0 <= 0.0f;

#line 1601
            }

#line 1601
            if(_S295)
            {

#line 1601
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1557
                continue;
            }

#line 1603
            float wsum_1 = wsum_0 + wgt_0;
            float _S296 = Rng_next_0(rng_4);

#line 1604
            float pSel_1;

#line 1604
            float3 cSel_1;

#line 1604
            float3 xSel_1;

#line 1604
            float3 nSel_1;

#line 1604
            float3 lSel_1;

#line 1604
            if((_S296 * wsum_1) < wgt_0)
            {

#line 1604
                pSel_1 = phat_0;

#line 1604
                cSel_1 = c_8;

#line 1604
                xSel_1 = x2_0;

#line 1604
                nSel_1 = n2_1;

#line 1604
                lSel_1 = l2_1;

#line 1604
            }
            else
            {

#line 1604
                pSel_1 = pSel_0;

#line 1604
                cSel_1 = cSel_0;

#line 1604
                xSel_1 = xSel_0;

#line 1604
                nSel_1 = nSel_0;

#line 1604
                lSel_1 = lSel_0;

#line 1604
            }

#line 1604
            pSel_0 = pSel_1;

#line 1604
            cSel_0 = cSel_1;

#line 1604
            xSel_0 = xSel_1;

#line 1604
            nSel_0 = nSel_1;

#line 1604
            lSel_0 = lSel_1;

#line 1604
            mTotal_0 = mTotal_1;

#line 1604
            wsum_0 = wsum_1;

#line 1557
            k_1 = k_1 + 1U;

#line 1557
        }

#line 1546
    }
    else
    {

#line 1546
        pSel_0 = 0.0f;

#line 1546
        cSel_0 = _S277;

#line 1546
        xSel_0 = _S277;

#line 1546
        nSel_0 = _S277;

#line 1546
        lSel_0 = _S277;

#line 1546
        wsum_0 = 0.0f;

#line 1546
        mTotal_0 = 0.0f;

#line 1546
    }

#line 1614
    uint so_0 = restirScratch_0(pixel_8);
    *(kernelContext_42->restir_0+so_0) = wsum_0;
    *(kernelContext_42->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_42->restir_0+(so_0 + 2U)) = pSel_0;

#line 1617
    k_1 = 0U;
    for(;;)
    {

#line 1618
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1618
            break;
        }
        *(kernelContext_42->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1618
        k_1 = k_1 + 1U;

#line 1618
    }

#line 1625
    *(kernelContext_42->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 448
uint sampleAlias_0(float device* table_0, uint base_3, uint n_8, float u_4)
{
    float x_4 = u_4 * float(n_8);
    uint _S297 = min(uint(x_4), n_8 - 1U);

    uint _S298 = base_3 + 2U * _S297;

#line 453
    uint _S299;

#line 453
    if((x_4 - float(_S297)) < table_0[_S298])
    {

#line 453
        _S299 = _S297;

#line 453
    }
    else
    {

#line 453
        _S299 = (as_type<uint>((table_0[_S298 + 1U])));

#line 453
    }

#line 453
    return _S299;
}


#line 1285
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_8, float3 n_9, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_43)
{
    uint o_4 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_43->emitters_0[o_4], kernelContext_43->emitters_0[o_4 + 1U], kernelContext_43->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_43->emitters_0[o_4 + 3U], kernelContext_43->emitters_0[o_4 + 4U], kernelContext_43->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_43->emitters_0[o_4 + 6U], kernelContext_43->emitters_0[o_4 + 7U], kernelContext_43->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_8;
    float d2_0 = dot(toL_0, toL_0);
    float _S300 = sqrt(d2_0);

#line 1293
    *dist_0 = _S300;
    float3 _S301 = toL_0 / float3(max(_S300, 9.99999997475242708e-07f)) ;

#line 1294
    *wi_2 = _S301;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S301));
    *cosi_1 = dot(n_9, _S301);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_43->emitters_0[o_4 + 15U]);
    *g_0 = float3(kernelContext_43->emitters_0[o_4 + 9U], kernelContext_43->emitters_0[o_4 + 10U], kernelContext_43->emitters_0[o_4 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_43->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_43->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1301
    bool _S302;

    if((*cosi_1) > 0.0f)
    {

#line 1303
        _S302 = cosl_0 > 9.9999997473787516e-06f;

#line 1303
    }
    else
    {

#line 1303
        _S302 = false;

#line 1303
    }

#line 1303
    if(_S302)
    {

#line 1303
        _S302 = sp_0 > 0.0f;

#line 1303
    }
    else
    {

#line 1303
        _S302 = false;

#line 1303
    }

#line 1303
    if(_S302)
    {

#line 1303
        _S302 = d2_0 > 9.999999960041972e-13f;

#line 1303
    }
    else
    {

#line 1303
        _S302 = false;

#line 1303
    }

#line 1303
    if(_S302)
    {

#line 1303
        _S302 = ((as_type<uint>((kernelContext_43->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1303
    }
    else
    {

#line 1303
        _S302 = false;

#line 1303
    }

#line 1303
    return _S302;
}


#line 707
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S303 = woL_4.z;

#line 711
    float _S304 = 4.0f * _S303;

    float _S305 = 1.0f - s_9->metallic_0;

#line 713
    float _S306 = 1.0f - s_9->transmission_1;
    float _S307 = wiL_3.z;
    float q_4 = (s_9->metallic_0 + _S305 * (s_9->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_9->eta_1) + _S306 * s_9->fSel_0)) * (G1Aniso_0(woL_4, s_9->alphaX_0, s_9->alphaY_0) * DAniso_0(hh_1, s_9->alphaX_0, s_9->alphaY_0) / _S304) + _S305 * _S306 * (1.0f - s_9->fSel_0) * _S307 / 3.1415927410125732f;

#line 715
    float _S308 = s_9->sheenP_0;

#line 715
    float q_5;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 716
        q_5 = (1.0f - _S308) * q_4 + _S308 * _S307 / 3.1415927410125732f;

#line 716
    }
    else
    {

#line 716
        q_5 = q_4;

#line 716
    }

    if((s_9->coat_0) > 0.0f)
    {

#line 718
        q_5 = (1.0f - s_9->coatP_0) * q_5 + s_9->coatP_0 * (G1_0(_S303, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / _S304);

#line 718
    }

#line 723
    return q_5;
}


#line 1307
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1307
    float _S309 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S310 = plsa_1 * plsa_1;

#line 1310
    return _S310 / max(_S310 + _S309 * _S309, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1327
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_9, float3 n_10, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_44)
{

#line 1327
    uint selE_0;

#line 1327
    float q_6;

#line 1327
    float phat_1;

#line 1327
    float selPhat_0;

#line 1327
    float3 selX_0;

#line 1327
    bool hasHistory_1;

    uint w_7 = kernelContext_44->params_0[int(0)];
    uint cur_0 = kernelContext_44->params_0[int(6)] & 1U;
    uint _S311 = kernelContext_44->params_0[int(23)];
    float _S312 = float(max(kernelContext_44->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_44->params_0[int(37)], 1U));



    float3 _S313 = float3(0.0f) ;

#line 1337
    uint selE_1 = 0U;

#line 1337
    float selPhat_1 = 0.0f;

#line 1337
    float3 selX_1 = _S313;

#line 1337
    uint k_2 = 0U;

#line 1337
    float mTotal_2 = 0.0f;

#line 1337
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1339
        if(k_2 < (max(kernelContext_44->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1339
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_44->emitCdf_0, 0U, _S311, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_44->emitters_0[o_5], kernelContext_44->emitters_0[o_5 + 1U], kernelContext_44->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_44->emitters_0[o_5 + 3U], kernelContext_44->emitters_0[o_5 + 4U], kernelContext_44->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_44->emitters_0[o_5 + 6U], kernelContext_44->emitters_0[o_5 + 7U], kernelContext_44->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_44->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1352
            q_6 = kernelContext_44->emitters_0[o_5 + 13U] / area_0;

#line 1352
        }
        else
        {

#line 1352
            q_6 = 0.0f;

#line 1352
        }
        thread float3 wi_3;

#line 1353
        thread float3 g_1;
        thread float dist_1;

#line 1354
        thread float cosi_2;

#line 1354
        thread float plsa_2;

        if(q_6 > 0.0f)
        {

#line 1356
            bool _S314 = restirLight_0(lo_0, recv_1, x_7, p_9, n_10, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_44);

#line 1356
            hasHistory_1 = _S314;

#line 1356
        }
        else
        {

#line 1356
            hasHistory_1 = false;

#line 1356
        }

#line 1356
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1358
            float3 _S315 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_44);
            float _S316 = lum_0(_S315 * g_1);

#line 1359
            float _S317 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1359
            phat_1 = _S316 * _S317;

#line 1356
        }
        else
        {

#line 1356
            phat_1 = 0.0f;

#line 1356
        }

#line 1361
        float wgt_1 = phat_1 / max(q_6, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S318 = Rng_next_0(rng_5);

#line 1366
            if((_S318 * wsum_3) < wgt_1)
            {

#line 1366
                selE_0 = lo_0 + 1U;

#line 1366
                selPhat_0 = phat_1;

#line 1366
                selX_0 = x_7;

#line 1366
            }
            else
            {

#line 1366
                selE_0 = selE_1;

#line 1366
                selPhat_0 = selPhat_1;

#line 1366
                selX_0 = selX_1;

#line 1366
            }

#line 1366
            selE_1 = selE_0;

#line 1366
            selPhat_1 = selPhat_0;

#line 1366
            selX_1 = selX_0;

#line 1366
            wsum_2 = wsum_3;

#line 1363
        }

#line 1339
        k_2 = k_2 + 1U;

#line 1339
        mTotal_2 = mTotal_3;

#line 1339
    }

#line 1375
    if(kernelContext_44->params_0[int(6)] > 0U)
    {

#line 1375
        hasHistory_1 = true;

#line 1375
    }
    else
    {

#line 1375
        hasHistory_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1375
    }

#line 1375
    uint k_3;

#line 1375
    bool crossFrame_1;

#line 1375
    bool _S319;

#line 1375
    bool _S320;

#line 1375
    bool _S321;

#line 1375
    int ny_3;

#line 1375
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_44->params_0[int(6)] == 0U)
        {

#line 1378
            crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1378
        }
        else
        {

#line 1378
            crossFrame_1 = false;

#line 1378
        }
        uint _S322 = pixel_9 % w_7;

#line 1379
        int nx_6 = int(_S322);
        uint _S323 = pixel_9 / w_7;

#line 1380
        int ny_4 = int(_S323);



        if(crossFrame_1)
        {

#line 1384
            k_2 = 0U;

#line 1384
        }
        else
        {

#line 1384
            k_2 = kernelContext_44->params_0[int(85)];

#line 1384
        }
        int _S324 = int(kernelContext_44->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1389
        k_3 = 0U;
        for(;;)
        {

#line 1390
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1390
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1396
                thread int dy_2;
                bool _S325 = sampleDiskOffset_0(_S324, &nrng_1, &dx_2, &dy_2);

#line 1397
                if(!_S325)
                {

#line 1398
                    k_3 = k_3 + 1U;

#line 1390
                    continue;
                }

#line 1399
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1401
                    _S319 = true;

#line 1401
                }
                else
                {

#line 1401
                    _S319 = ny_5 < int(0);

#line 1401
                }

#line 1401
                if(_S319)
                {

#line 1401
                    _S320 = true;

#line 1401
                }
                else
                {

#line 1401
                    _S320 = nx_7 >= int(w_7);

#line 1401
                }

#line 1401
                if(_S320)
                {

#line 1401
                    _S321 = true;

#line 1401
                }
                else
                {

#line 1401
                    _S321 = ny_5 >= int(kernelContext_44->params_0[int(1)]);

#line 1401
                }

#line 1401
                if(_S321)
                {

#line 1402
                    k_3 = k_3 + 1U;

#line 1390
                    continue;
                }

#line 1390
                ny_3 = ny_5;

#line 1390
                nx_5 = nx_7;



            }
            else
            {

#line 1394
                ny_3 = ny_4;

#line 1394
                nx_5 = nx_6;

#line 1394
            }

#line 1404
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1404
            float _S326 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1405
                _S319 = k_3 == 0U;

#line 1405
            }
            else
            {

#line 1405
                _S319 = false;

#line 1405
            }

#line 1405
            bool _S327 = restirCompatible_0(ro_3, p_9, n_10, pHitT_3, _S326, objMat_3, _S319, kernelContext_44);

#line 1405
            if(!_S327)
            {

#line 1406
                k_3 = k_3 + 1U;

#line 1390
                continue;
            }

#line 1407
            float _S328 = min(*(kernelContext_44->restir_0+(ro_3 + 5U)), _S312);
            if(_S328 <= 0.0f)
            {

#line 1409
                k_3 = k_3 + 1U;

#line 1390
                continue;
            }

#line 1410
            uint ei_0 = (as_type<uint>((*(kernelContext_44->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S328;
            if(ei_0 == 0U)
            {

#line 1412
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1390
                continue;
            }

#line 1414
            float3 xc_0 = float3(*(kernelContext_44->restir_0+(ro_3 + 1U)), *(kernelContext_44->restir_0+(ro_3 + 2U)), *(kernelContext_44->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1415
            thread float3 g_2;
            thread float dist_2;

#line 1416
            thread float cosi_3;

#line 1416
            thread float plsa_3;

#line 1416
            bool _S329 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_9, n_10, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_44);

            if(_S329)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1420
                float3 _S330 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_44);
                float _S331 = lum_0(_S330 * g_2);

#line 1421
                float _S332 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1421
                q_6 = _S331 * _S332;

#line 1418
            }
            else
            {

#line 1418
                q_6 = 0.0f;

#line 1418
            }

#line 1423
            float wgt_2 = q_6 * *(kernelContext_44->restir_0+(ro_3 + 4U)) * _S328;
            if(wgt_2 > 0.0f)
            {

#line 1424
                _S320 = isfinite(wgt_2);

#line 1424
            }
            else
            {

#line 1424
                _S320 = false;

#line 1424
            }

#line 1424
            if(_S320)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S333 = Rng_next_0(rng_5);

#line 1427
                if((_S333 * wsum_4) < wgt_2)
                {

#line 1427
                    selE_0 = ei_0;

#line 1427
                    phat_1 = q_6;

#line 1427
                    selX_0 = xc_0;

#line 1427
                }
                else
                {

#line 1427
                    selE_0 = selE_1;

#line 1427
                    phat_1 = selPhat_1;

#line 1427
                    selX_0 = selX_1;

#line 1427
                }

#line 1427
                selPhat_0 = wsum_4;

#line 1424
            }
            else
            {

#line 1424
                selE_0 = selE_1;

#line 1424
                phat_1 = selPhat_1;

#line 1424
                selX_0 = selX_1;

#line 1424
                selPhat_0 = wsum_2;

#line 1424
            }

#line 1424
            selE_1 = selE_0;

#line 1424
            selPhat_1 = phat_1;

#line 1424
            selX_1 = selX_0;

#line 1424
            mTotal_2 = mTotal_4;

#line 1424
            wsum_2 = selPhat_0;

#line 1390
            k_3 = k_3 + 1U;

#line 1390
        }

#line 1376
    }

#line 1436
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1437
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1437
    }
    else
    {

#line 1437
        crossFrame_1 = false;

#line 1437
    }

#line 1437
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S334 = selE_1 - 1U;

#line 1444
        thread float3 wi_5;

#line 1444
        thread float3 g_3;
        thread float dist_3;

#line 1445
        thread float cosi_4;

#line 1445
        thread float plsa_4;

#line 1445
        bool _S335 = restirLight_0(_S334, recv_1, selX_1, p_9, n_10, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_44);

#line 1445
        bool _S336 = occluded_0(p_9, wi_5, dist_3 * 0.99900001287460327f, kernelContext_44);

        (&r_6)->occ_0 = _S336;
        if(!_S336)
        {

#line 1454
            if(hasHistory_1)
            {
                if(kernelContext_44->params_0[int(6)] == 0U)
                {

#line 1456
                    crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1456
                }
                else
                {

#line 1456
                    crossFrame_1 = false;

#line 1456
                }
                uint _S337 = pixel_9 % w_7;

#line 1457
                int nx_8 = int(_S337);
                uint _S338 = pixel_9 / w_7;

#line 1458
                int ny_6 = int(_S338);
                if(crossFrame_1)
                {

#line 1459
                    k_2 = 0U;

#line 1459
                }
                else
                {

#line 1459
                    k_2 = kernelContext_44->params_0[int(85)];

#line 1459
                }
                int _S339 = int(kernelContext_44->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1462
                k_3 = 0U;

#line 1462
                q_6 = mInit_0;
                for(;;)
                {

#line 1463
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1463
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1469
                        thread int dy_3;
                        bool _S340 = sampleDiskOffset_0(_S339, &nrng_2, &dx_3, &dy_3);

#line 1470
                        if(!_S340)
                        {

#line 1471
                            k_3 = k_3 + 1U;

#line 1463
                            continue;
                        }

#line 1472
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1474
                            hasHistory_1 = true;

#line 1474
                        }
                        else
                        {

#line 1474
                            hasHistory_1 = ny_7 < int(0);

#line 1474
                        }

#line 1474
                        if(hasHistory_1)
                        {

#line 1474
                            _S319 = true;

#line 1474
                        }
                        else
                        {

#line 1474
                            _S319 = nx_9 >= int(w_7);

#line 1474
                        }

#line 1474
                        if(_S319)
                        {

#line 1474
                            _S320 = true;

#line 1474
                        }
                        else
                        {

#line 1474
                            _S320 = ny_7 >= int(kernelContext_44->params_0[int(1)]);

#line 1474
                        }

#line 1474
                        if(_S320)
                        {

#line 1475
                            k_3 = k_3 + 1U;

#line 1463
                            continue;
                        }

#line 1463
                        ny_3 = ny_7;

#line 1463
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1467
                        ny_3 = ny_6;

#line 1467
                        nx_5 = nx_8;

#line 1467
                    }

#line 1477
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1477
                    float _S341 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1478
                        hasHistory_1 = k_3 == 0U;

#line 1478
                    }
                    else
                    {

#line 1478
                        hasHistory_1 = false;

#line 1478
                    }

#line 1478
                    bool _S342 = restirCompatible_0(ro_4, p_9, n_10, pHitT_3, _S341, objMat_3, hasHistory_1, kernelContext_44);

#line 1478
                    if(!_S342)
                    {

#line 1479
                        k_3 = k_3 + 1U;

#line 1463
                        continue;
                    }

#line 1480
                    float _S343 = min(*(kernelContext_44->restir_0+(ro_4 + 5U)), _S312);
                    if(_S343 <= 0.0f)
                    {

#line 1482
                        k_3 = k_3 + 1U;

#line 1463
                        continue;
                    }

#line 1483
                    if(crossFrame_1)
                    {

#line 1483
                        _S319 = k_3 == 0U;

#line 1483
                    }
                    else
                    {

#line 1483
                        _S319 = false;

#line 1483
                    }

#line 1483
                    if(_S319)
                    {

#line 1483
                        selX_0 = p_9;

#line 1483
                    }
                    else
                    {

#line 1483
                        selX_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 8U)), *(kernelContext_44->restir_0+(ro_4 + 9U)), *(kernelContext_44->restir_0+(ro_4 + 10U)));

#line 1483
                    }
                    if(crossFrame_1)
                    {

#line 1484
                        _S320 = k_3 == 0U;

#line 1484
                    }
                    else
                    {

#line 1484
                        _S320 = false;

#line 1484
                    }

#line 1484
                    float3 qn_0;

#line 1484
                    if(_S320)
                    {

#line 1484
                        qn_0 = n_10;

#line 1484
                    }
                    else
                    {

#line 1484
                        qn_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 11U)), *(kernelContext_44->restir_0+(ro_4 + 12U)), *(kernelContext_44->restir_0+(ro_4 + 13U)));

#line 1484
                    }
                    if((length(selX_0 - p_9)) < 9.9999997473787516e-05f)
                    {

#line 1485
                        q_6 = q_6 + _S343;


                        k_3 = k_3 + 1U;

#line 1463
                        continue;
                    }

#line 1490
                    thread float3 qwi_0;

#line 1490
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1491
                    thread float qcosi_0;

#line 1491
                    thread float qplsa_0;

#line 1491
                    bool _S344 = restirLight_0(_S334, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_44);

                    if(_S344)
                    {

#line 1493
                        bool _S345 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_44);

#line 1493
                        _S321 = !_S345;

#line 1493
                    }
                    else
                    {

#line 1493
                        _S321 = false;

#line 1493
                    }

#line 1492
                    if(_S321)
                    {

#line 1492
                        phat_1 = q_6 + _S343;

#line 1492
                    }
                    else
                    {

#line 1492
                        phat_1 = q_6;

#line 1492
                    }

#line 1492
                    q_6 = phat_1;

#line 1463
                    k_3 = k_3 + 1U;

#line 1463
                }

#line 1454
            }
            else
            {

#line 1454
                q_6 = mInit_0;

#line 1454
            }

#line 1499
            float wOut_0 = wsum_2 / max(q_6 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1500
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1500
            }
            else
            {

#line 1500
                hasHistory_1 = false;

#line 1500
            }

#line 1500
            if(hasHistory_1)
            {

#line 1500
                selPhat_1 = wOut_0;

#line 1500
            }
            else
            {

#line 1500
                selPhat_1 = 0.0f;

#line 1500
            }

#line 1500
            (&r_6)->W_0 = selPhat_1;

#line 1448
        }

#line 1442
    }

#line 1503
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_44->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_44->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_44->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_44->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S346 = kernelContext_44->restir_0+(co_2 + 4U);

#line 1508
    if((&r_6)->occ_0)
    {

#line 1508
        selPhat_1 = 0.0f;

#line 1508
    }
    else
    {

#line 1508
        selPhat_1 = (&r_6)->W_0;

#line 1508
    }

#line 1508
    *_S346 = selPhat_1;
    *(kernelContext_44->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 456
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_45)
{
    uint w_8 = kernelContext_45->params_0[int(24)];
    uint h_8 = kernelContext_45->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_45->envMarginal_0, 0U, h_8, u1_1);
    uint i_6 = sampleAlias_0(kernelContext_45->envCond_0, j_4 * w_8 * 2U, w_8, u2_1);
    float phi_2 = ((float(i_6) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 464
    float3 _S347 = envTexel_0(i_6, j_4, kernelContext_45);
    *le_0 = _S347;
    float _S348 = lum_0(_S347);

#line 466
    float _S349 = pf_0(26U, kernelContext_45);

#line 466
    *pdf_0 = _S348 * _S349;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 144
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_46)
{

#line 144
    float _S350 = pf_0(45U, kernelContext_46);

#line 144
    float _S351 = pf_0(46U, kernelContext_46);

#line 144
    float _S352 = pf_0(47U, kernelContext_46);

#line 144
    float _S353 = pf_0(48U, kernelContext_46);

#line 144
    return float4(_S350, _S351, _S352, _S353);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_10, KernelContext_0 thread* kernelContext_47)
{

#line 53
    float4 _S354 = nrcBounds_0(kernelContext_47);

#line 53
    return saturate((p_10 - _S354.xyz) * float3(_S354.w) );
}


#line 29
float nrcLevelRes_0(uint l_2)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_2)));
}


#line 24
uint nrcHash_0(uint3 c_10, uint level_0)
{
    return ((((c_10.x) ^ (c_10.y * 2654435761U)) ^ (c_10.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_5, uint level_1, uint k_4, uint thread* slot_1, float thread* w_9)
{

    float3 s_10 = u_5 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_10);
    float3 t_3 = s_10 - f_0;
    uint _S355 = k_4 & 1U;

#line 47
    uint _S356 = (k_4 >> 1U) & 1U;

#line 47
    uint _S357 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_0) + uint3(_S355, _S356, _S357);

#line 48
    float _S358;
    if(_S355 != 0U)
    {

#line 49
        _S358 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S358 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S359;

#line 49
    if(_S356 != 0U)
    {

#line 49
        _S359 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S359 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S360 = _S358 * _S359;

#line 49
    if(_S357 != 0U)
    {

#line 49
        _S358 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S358 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_9 = _S360 * _S358;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S361;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S361 = x_8;

#line 55
    }
    else
    {

#line 55
        _S361 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S361;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_9;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_3;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_11, float3 n_11, KernelContext_0 thread* kernelContext_48)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S362 = nrcUnit_0(p_11, kernelContext_48);

#line 59
    uint l_3 = 0U;

    for(;;)
    {

#line 61
        if(l_3 < 8U)
        {
        }
        else
        {

#line 61
            break;
        }

#line 61
        k_5 = 0U;

#line 61
        f0_1 = 0.0f;

#line 61
        float f1_0 = 0.0f;


        for(;;)
        {

#line 64
            if(k_5 < 8U)
            {
            }
            else
            {

#line 64
                break;
            }
            thread uint slot_2;
            thread float w_10;
            nrcCorner_0(_S362, l_3, k_5, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_48->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_48->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S363 = 2U * l_3;

#line 72
        (&a_7)->x_9[_S363] = f0_1;
        (&a_7)->x_9[_S363 + 1U] = f1_0;

#line 61
        l_3 = l_3 + 1U;

#line 61
    }

#line 61
    k_5 = 0U;

#line 75
    for(;;)
    {

#line 75
        if(k_5 < 3U)
        {
        }
        else
        {

#line 75
            break;
        }

#line 76
        (&a_7)->x_9[16U + k_5] = n_11[k_5];

#line 75
        k_5 = k_5 + 1U;

#line 75
    }

#line 75
    uint j_5 = 0U;

    for(;;)
    {

#line 77
        if(j_5 < 32U)
        {
        }
        else
        {

#line 77
            break;
        }
        float device* _S364 = kernelContext_48->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S364;
        for(;;)
        {

#line 80
            if(k_5 < 19U)
            {
            }
            else
            {

#line 80
                break;
            }

#line 81
            float s_11 = f0_1 + *(kernelContext_48->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_7)->x_9[k_5];

#line 80
            k_5 = k_5 + 1U;

#line 80
            f0_1 = s_11;

#line 80
        }

        (&a_7)->a1_1[j_5] = max(f0_1, 0.0f);

#line 77
        j_5 = j_5 + 1U;

#line 77
    }

#line 77
    j_5 = 0U;

#line 84
    for(;;)
    {

#line 84
        if(j_5 < 32U)
        {
        }
        else
        {

#line 84
            break;
        }
        float device* _S365 = kernelContext_48->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S365;
        for(;;)
        {

#line 87
            if(k_5 < 32U)
            {
            }
            else
            {

#line 87
                break;
            }

#line 88
            float s_12 = f0_1 + *(kernelContext_48->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_7)->a1_1[k_5];

#line 87
            k_5 = k_5 + 1U;

#line 87
            f0_1 = s_12;

#line 87
        }

        (&a_7)->a2_1[j_5] = max(f0_1, 0.0f);

#line 84
        j_5 = j_5 + 1U;

#line 84
    }

#line 84
    uint o_6 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_6 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S366 = kernelContext_48->restir_0+(526080U + o_6);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S366;
        for(;;)
        {

#line 94
            if(k_5 < 32U)
            {
            }
            else
            {

#line 94
                break;
            }

#line 95
            float s_13 = f0_1 + *(kernelContext_48->restir_0+(525984U + o_6 * 32U + k_5)) * (&a_7)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_13;

#line 94
        }

        (&a_7)->pre3_0[o_6] = f0_1;
        (&a_7)->y_3[o_6] = nrcSoftplus_0(f0_1);

#line 91
        o_6 = o_6 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_12, float3 n_12, KernelContext_0 thread* kernelContext_49)
{

#line 102
    NrcAct_0 _S367 = nrcForward_0(p_12, n_12, kernelContext_49);

#line 102
    return _S367.y_3;
}


#line 280 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S368 = vh_1.x;

#line 283
    float _S369 = vh_1.y;

#line 283
    float lensq_0 = _S368 * _S368 + _S369 * _S369;

#line 283
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 284
        t1_0 = float3(- _S369, _S368, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 284
    }
    else
    {

#line 284
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 284
    }

    float r_7 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_8 = r_7 * cos(phi_3);

    float s_14 = 0.5f * (1.0f + vh_1.z);
    float _S370 = 1.0f - a_8 * a_8;

#line 291
    float b_2 = (1.0f - s_14) * sqrt(_S370) + s_14 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_0 + float3(b_2)  * cross(vh_1, t1_0) + float3(sqrt(max(0.0f, _S370 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_3, u2_3);
}


#line 1638
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_10, uint sampleIdx_1, KernelContext_0 thread* kernelContext_50)
{

#line 1638
    bool _S371;

#line 1638
    uint k_6;

#line 1638
    bool _S372;

#line 1638
    bool _S373;

#line 1638
    bool chooseEnv_0;

#line 1638
    bool _S374;

#line 1638
    bool _S375;

#line 1638
    bool suits_0;

#line 1638
    bool track_0;

#line 1638
    float dist_4;

#line 1638
    float vv_0;

#line 1638
    float us_0;

#line 1638
    float _S376;

#line 1638
    float _S377;

#line 1638
    float3 wi_6;

#line 1638
    float3 li_0;

#line 1638
    float3 li_1;

#line 1638
    float _S378 = pf_0(20U, kernelContext_50);

#line 1638
    float _S379 = pf_0(21U, kernelContext_50);

#line 1638
    float _S380 = pf_0(22U, kernelContext_50);

    float3 _S381 = float3(_S378, _S379, _S380);

#line 1640
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1641
        alive_0 = kernelContext_50->params_0[int(28)] != 0U;

#line 1641
    }
    else
    {

#line 1641
        alive_0 = false;

#line 1641
    }
    uint _S382 = kernelContext_50->params_0[int(5)];
    uint emitterCount_0 = kernelContext_50->params_0[int(23)];
    bool hasEnv_0 = kernelContext_50->params_0[int(24)] > 0U;

#line 1644
    float wDist_0;

    if(hasEnv_0)
    {

#line 1646
        if(emitterCount_0 > 0U)
        {

#line 1646
            wDist_0 = 0.5f;

#line 1646
        }
        else
        {

#line 1646
            wDist_0 = 1.0f;

#line 1646
        }

#line 1646
    }
    else
    {

#line 1646
        wDist_0 = 0.0f;

#line 1646
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = st_2->rng_0;

#line 1648
    uint cls_5 = st_2->cls_0;

#line 1648
    float3 dir_4 = st_2->dir_0;

#line 1648
    float3 org_4 = st_2->org_0;

#line 1648
    float lambda_1 = st_2->lambda_0;

#line 1648
    uint once_0 = 0U;

#line 1648
    float3 thr_1 = st_2->thr_0;

#line 1655
    for(;;)
    {

#line 1655
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1655
            alive_0 = true;

#line 1655
            break;
        }

#line 1655
        float wB_0;

#line 1655
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1659
                _S371 = depth_4 == 0U;

#line 1659
            }
            else
            {

#line 1659
                _S371 = false;

#line 1659
            }

#line 1659
            if(_S371)
            {

#line 1659
                _S371 = kernelContext_50->params_0[int(36)] != 0U;

#line 1659
            }
            else
            {

#line 1659
                _S371 = false;

#line 1659
            }

#line 1659
            if(_S371)
            {

#line 1659
                restirClear_0(pixel_10, kernelContext_50);

#line 1659
            }


            bool _S383 = depth_4 == 0U;

#line 1662
            if(_S383)
            {

#line 1662
                _S371 = kernelContext_50->params_0[int(42)] != 0U;

#line 1662
            }
            else
            {

#line 1662
                _S371 = false;

#line 1662
            }

#line 1662
            if(_S371)
            {

#line 1662
                alive_0 = false;


                break;
            }

            float3 _S384 = thr_1 * _S381;

#line 1668
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S384, kernelContext_50);
            if(alive_0)
            {

#line 1669
                addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, _S384, kernelContext_50);

#line 1669
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1676
                        _S371 = depth_4 == 1U;

#line 1676
                    }
                    else
                    {

#line 1676
                        _S371 = false;

#line 1676
                    }

#line 1676
                    if(_S371)
                    {

#line 1676
                        wDist_0 = 1.0f;

#line 1676
                    }

#line 1676
                    float _S385 = envPdf_0(dir_4, kernelContext_50);

#line 1676
                    float pl_0 = wDist_0 * _S385;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1678
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1678
                    }
                    else
                    {

#line 1678
                        wDist_0 = 1.0f;

#line 1678
                    }

#line 1678
                    wB_0 = wDist_0;

#line 1674
                }
                else
                {

#line 1674
                    wB_0 = 1.0f;

#line 1674
                }

#line 1680
                if(_S383)
                {

#line 1680
                    float3 _S386 = envRadianceBilinear_0(dir_4, kernelContext_50);

#line 1680
                    envCol_0 = _S386;

#line 1680
                }
                else
                {

#line 1680
                    float3 _S387 = envRadiance_0(dir_4, kernelContext_50);

#line 1680
                    envCol_0 = _S387;

#line 1680
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1681
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, envContrib_0, kernelContext_50);

                if(alive_0)
                {

#line 1683
                    addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, envContrib_0, kernelContext_50);

#line 1683
                }

#line 1671
            }

#line 1671
            alive_0 = false;

#line 1686
            break;
        }

#line 1686
        uint _S388 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S389 = inst_5 + 3U;

#line 1690
        uint instFlags_0 = kernelContext_50->instances_0[_S389] >> 24U;
        bool _S390 = depth_4 == 0U;

#line 1691
        if(_S390)
        {

#line 1691
            _S371 = (instFlags_0 & 32U) != 0U;

#line 1691
        }
        else
        {

#line 1691
            _S371 = false;

#line 1691
        }

#line 1691
        if(_S371)
        {

#line 1691
            alive_0 = false;



            break;
        }

#line 1695
        uint _S391 = hq_0->prim_0;

        uint tri_3 = kernelContext_50->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_50->instances_0[inst_5];
        uint i0_2 = kernelContext_50->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_50->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_50->indices_0[tri_3 + 2U] + vo_3;

#line 1701
        InstXform_0 _S392 = loadInstXform_0(inst_5 + 4U, kernelContext_50);

#line 1701
        float3 _S393 = vertexPos_0(i0_2, kernelContext_50);

#line 1701
        thread InstXform_0 _S394 = _S392;

#line 1701
        float3 _S395 = xformPoint_0(&_S394, _S393);

#line 1701
        float3 _S396 = vertexPos_0(i1_1, kernelContext_50);

#line 1701
        thread InstXform_0 _S397 = _S392;

#line 1701
        float3 _S398 = xformPoint_0(&_S397, _S396);

#line 1701
        float3 _S399 = vertexPos_0(i2_1, kernelContext_50);

#line 1701
        thread InstXform_0 _S400 = _S392;

#line 1701
        float3 _S401 = xformPoint_0(&_S400, _S399);

#line 1707
        float3 e1_1 = _S398 - _S395;
        float3 e2_1 = _S401 - _S395;
        float3 _S402 = cross(e1_1, e2_1);

#line 1709
        float3 nOut_0 = normalize(_S402);
        float3 wo_2 = - dir_4;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1712
            envCol_0 = nOut_0;

#line 1712
        }
        else
        {

#line 1712
            envCol_0 = - nOut_0;

#line 1712
        }

#line 1712
        float _S403 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_4 + dir_4 * float3(_S403) ;

#line 1715
        float b1_2;

#line 1715
        float b2_2;

#line 1721
        if(hq_0->hasBary_0)
        {

            float _S404 = hq_0->bary_0.y;

#line 1724
            b1_2 = hq_0->bary_0.x;

#line 1724
            b2_2 = _S404;

#line 1721
        }
        else
        {

#line 1728
            float3 e3_0 = hit_1 - _S395;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S405 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S406 = dot(e3_0, e1_1);

#line 1733
            float _S407 = dot(e3_0, e2_1);
            float _S408 = (d11_0 * _S407 - d12_0 * _S406) / _S405;

#line 1734
            b1_2 = (d22_0 * _S406 - d12_0 * _S407) / _S405;

#line 1734
            b2_2 = _S408;

#line 1721
        }

#line 1736
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1736
        bool _S409;

#line 1736
        uint lobeCls_0;

#line 1736
        float3 ns_2;

#line 1736
        float3 p_13;

#line 1736
        float3 n_13;

#line 1736
        float3 albedo_2;

        if(kernelContext_50->params_0[int(81)] != 0U)
        {

#line 1738
            float _S410 = opacityAt_0(_S388, _S391, float2(b1_2, b2_2), kernelContext_50);


            if(_S410 < 1.0f)
            {

#line 1741
                float _S411 = Rng_next_0(&rng_6);

#line 1741
                _S409 = _S411 >= _S410;

#line 1741
            }
            else
            {

#line 1741
                _S409 = false;

#line 1741
            }

#line 1741
            if(_S409)
            {
                uint miPass_0 = kernelContext_50->instances_0[inst_5 + 2U] * 44U;
                float volDens_0 = kernelContext_50->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1745
                    alive_0 = volDens_0 > 0.0f;

#line 1745
                }
                else
                {

#line 1745
                    alive_0 = false;

#line 1745
                }

#line 1745
                if(alive_0)
                {

#line 1745
                    alive_0 = outside_1;

#line 1745
                }
                else
                {

#line 1745
                    alive_0 = false;

#line 1745
                }

#line 1745
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_50->materials_0[miPass_0 + 28U], kernelContext_50->materials_0[miPass_0 + 29U], kernelContext_50->materials_0[miPass_0 + 30U]);
                    float3 _S412 = float3(1.0f) ;

#line 1748
                    float3 sigmaA_0 = ((_S412 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S413 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1749
                    k_6 = 0U;

#line 1749
                    ns_2 = _S413;

#line 1749
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1752
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1752
                            alive_0 = false;

#line 1752
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_4;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_50->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1761
                            bool _S414 = ((&wq_0)->next());

#line 1761
                            if(_S414)
                            {
                            }
                            else
                            {

#line 1761
                                break;
                            }

#line 1761
                        }
                        uint _S415 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1762
                        if(_S415 != 1U)
                        {

#line 1762
                            alive_0 = false;
                            break;
                        }

#line 1764
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S416 = ((&wq_0)->get_committed_instance_id());

#line 1766
                        uint _S417 = ((&wq_0)->get_committed_primitive_id());

#line 1766
                        float2 _S418 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1766
                        float _S419 = opacityAt_0(_S416, _S417, _S418, kernelContext_50);
                        if(_S419 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_4 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1770
                            ns_2 = wOrg_0;

#line 1770
                            wDist_0 = wDist_1;

#line 1752
                            continue;
                        }

#line 1752
                        alive_0 = true;

#line 1752
                        wDist_0 = wDist_1;

#line 1773
                        break;
                    }
                    if(alive_0)
                    {

#line 1775
                        p_13 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1775
                    }
                    else
                    {

#line 1775
                        p_13 = float3(0.0f) ;

#line 1775
                    }
                    if(hasEnv_0)
                    {

#line 1776
                        float3 _S420 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_50);

#line 1776
                        n_13 = _S420;

#line 1776
                    }
                    else
                    {

#line 1776
                        n_13 = _S381;

#line 1776
                    }

                    float3 _S421 = float3(0.0f) ;

#line 1778
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1779
                        if(lobeCls_0 < _S382)
                        {
                        }
                        else
                        {

#line 1779
                            albedo_2 = _S421;

#line 1779
                            break;
                        }
                        uint so_1 = lobeCls_0 * 20U;
                        if(kernelContext_50->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 7U])))));
                            float _S422 = sWi_0.y;

#line 1785
                            if(_S422 > 0.0f)
                            {

#line 1785
                                bool _S423 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_50);

#line 1785
                                _S371 = !_S423;

#line 1785
                            }
                            else
                            {

#line 1785
                                _S371 = false;

#line 1785
                            }

#line 1785
                            if(_S371)
                            {

#line 1785
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S422)) , _S421, float3(0.2800000011920929f) );

#line 1785
                            }
                            else
                            {

#line 1785
                                albedo_2 = _S421;

#line 1785
                            }

#line 1790
                            break;
                        }

#line 1779
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1779
                    }

#line 1779
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S412 - p_13) * (volAbs_0 * (float3(0.045000001788139343f)  * n_13 + albedo_2)), kernelContext_50);

#line 1795
                    if(!alive_0)
                    {

#line 1795
                        alive_0 = false;


                        break;
                    }

#line 1798
                    thr_1 = thr_1 * p_13;

#line 1745
                }

#line 1745
                org_4 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1745
                alive_0 = true;

#line 1803
                break;
            }

#line 1738
        }

#line 1806
        float3 _S424 = offsetRayT_0(hit_1, envCol_0, _S403);
        bool _S425 = depth_4 == 1U;

#line 1807
        if(_S425)
        {

#line 1807
            _S409 = st_2->gi_0;

#line 1807
        }
        else
        {

#line 1807
            _S409 = false;

#line 1807
        }

#line 1807
        if(_S409)
        {

            uint _S426 = restirBase_0(pixel_10, kernelContext_50->params_0[int(6)] & 1U);

#line 1810
            k_6 = 0U;
            for(;;)
            {

#line 1811
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1811
                    break;
                }
                *(kernelContext_50->restir_0+(_S426 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_50->restir_0+(_S426 + 19U + k_6)) = envCol_0[k_6];

#line 1811
                k_6 = k_6 + 1U;

#line 1811
            }

#line 1816
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 1807
        }

#line 1807
        float3 _S427 = vertexNormal_0(i0_2, kernelContext_50);

#line 1807
        float3 _S428 = vertexNormal_0(i1_1, kernelContext_50);

#line 1807
        float3 _S429 = vertexNormal_0(i2_1, kernelContext_50);

#line 1807
        float3 _S430 = float3(b0_1) ;

#line 1824
        float3 nsObj_1 = _S430 * _S427 + float3(b1_2)  * _S428 + float3(b2_2)  * _S429;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1826
            thread InstXform_0 _S431 = _S392;

#line 1826
            NormalXform_0 _S432 = makeNormalXform_0(&_S431);

#line 1826
            thread NormalXform_0 _S433 = _S432;

#line 1826
            float3 _S434 = xformNormal_0(&_S433, _S427);

#line 1826
            thread NormalXform_0 _S435 = _S432;

#line 1826
            float3 _S436 = xformNormal_0(&_S435, _S428);

#line 1826
            thread NormalXform_0 _S437 = _S432;

#line 1826
            float3 _S438 = xformNormal_0(&_S437, _S429);

#line 1832
            float3 ns_3 = normalize(_S430 * _S434 + float3(b1_2)  * _S436 + float3(b2_2)  * _S438);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1833
                ns_2 = - ns_3;

#line 1833
            }
            else
            {

#line 1833
                ns_2 = ns_3;

#line 1833
            }

#line 1833
            p_13 = offsetRayT_0(shadingPointOffset_0(hit_1, _S395, _S398, _S401, _S434, _S436, _S438, b1_2, b2_2, envCol_0), envCol_0, _S403);

#line 1826
        }
        else
        {

#line 1826
            ns_2 = nOut_0;

#line 1826
            p_13 = _S424;

#line 1826
        }

#line 1838
        if(outside_1)
        {

#line 1838
            n_13 = ns_2;

#line 1838
        }
        else
        {

#line 1838
            n_13 = - ns_2;

#line 1838
        }


        uint _S439 = inst_5 + 2U;

#line 1841
        uint mi_2 = kernelContext_50->instances_0[_S439] * 44U;
        uint matFlags_0 = (as_type<uint>((kernelContext_50->materials_0[mi_2 + 35U])));
        float3 albedo_3 = float3(kernelContext_50->materials_0[mi_2], kernelContext_50->materials_0[mi_2 + 1U], kernelContext_50->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S440 = 8U * i0_2;
            uint _S441 = 8U * i1_1;
            uint _S442 = 8U * i2_1;

#line 1848
            albedo_2 = albedo_3 * (_S430 * float3(kernelContext_50->uvs_0[_S440 + 4U], kernelContext_50->uvs_0[_S440 + 5U], kernelContext_50->uvs_0[_S440 + 6U]) + float3(b1_2)  * float3(kernelContext_50->uvs_0[_S441 + 4U], kernelContext_50->uvs_0[_S441 + 5U], kernelContext_50->uvs_0[_S441 + 6U]) + float3(b2_2)  * float3(kernelContext_50->uvs_0[_S442 + 4U], kernelContext_50->uvs_0[_S442 + 5U], kernelContext_50->uvs_0[_S442 + 6U]));

#line 1844
        }
        else
        {

#line 1844
            albedo_2 = albedo_3;

#line 1844
        }

#line 1852
        uint texBase_0 = uint(kernelContext_50->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_50->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_50->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_50->materials_0[mi_2 + 13U]);
        float aniso_0 = clamp(kernelContext_50->materials_0[mi_2 + 32U], 0.0f, 1.0f);
        float anisoRot_0 = kernelContext_50->materials_0[mi_2 + 33U];
        uint texAniso_0 = uint(kernelContext_50->materials_0[mi_2 + 34U]);
        uint texCoat_0 = uint(kernelContext_50->materials_0[mi_2 + 36U]);
        uint texCoatRough_0 = uint(kernelContext_50->materials_0[mi_2 + 37U]);
        uint texSheenCol_0 = uint(kernelContext_50->materials_0[mi_2 + 38U]);
        uint texSheenRough_0 = uint(kernelContext_50->materials_0[mi_2 + 39U]);
        uint texTrans_0 = uint(kernelContext_50->materials_0[mi_2 + 40U]);
        uint texSss_0 = uint(kernelContext_50->materials_0[mi_2 + 41U]);
        float2 _S443 = float2(1.0f) ;
        float3 _S444 = float3(1.0f) ;
        float3 _S445 = float3(1.0f, 0.5f, 1.0f);

#line 1874
        float3 _S446 = float3(0.0f) ;

#line 1874
        bool _S447;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0) > 0U)
        {

#line 1876
            _S447 = true;

#line 1876
        }
        else
        {

#line 1876
            _S447 = aniso_0 > 9.9999997473787516e-05f;

#line 1876
        }

#line 1876
        bool _S448;

#line 1876
        bool _S449;

#line 1876
        bool hasUvTg_0;

#line 1876
        float texCoatMul_0;

#line 1876
        float texCoatRoughMul_0;

#line 1876
        float texSheenRoughMul_0;

#line 1876
        float texTransMul_0;

#line 1876
        float texSssMul_0;

#line 1876
        float3 albedo_4;

#line 1876
        float3 texEmission_0;

#line 1876
        float3 anisoTexVal_0;

#line 1876
        float3 texSheenColMul_0;

#line 1876
        float3 n_14;

#line 1876
        float3 uvTg_0;

#line 1876
        float2 texRM_0;

#line 1876
        if(_S447)
        {
            uint _S450 = 8U * i0_2;

#line 1878
            float2 uv0_2 = float2(kernelContext_50->uvs_0[_S450], kernelContext_50->uvs_0[_S450 + 1U]);
            uint _S451 = 8U * i1_1;
            uint _S452 = 8U * i2_1;
            float2 _S453 = float2(kernelContext_50->uvs_0[_S451], kernelContext_50->uvs_0[_S451 + 1U]) - uv0_2;

#line 1881
            float2 _S454 = float2(kernelContext_50->uvs_0[_S452], kernelContext_50->uvs_0[_S452 + 1U]) - uv0_2;

#line 1881
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S453 + float2(b2_2)  * _S454;


            float _S455 = _S453.x;

#line 1884
            float _S456 = _S454.y;

#line 1884
            float _S457 = _S455 * _S456;

#line 1884
            float _S458 = _S453.y;

#line 1884
            float _S459 = _S454.x;

#line 1884
            float uvPerWorld_0 = sqrt(abs(_S457 - _S458 * _S459) / max(length(_S402), 9.99999968265522539e-21f));
            float _S460 = st_2->pathLen_0;

#line 1885
            float _S461 = pf_0(27U, kernelContext_50);

#line 1885
            float footprint_1 = _S460 * _S461 / max(abs(dot(nOut_0, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_50->uvs_0[_S450 + 2U], kernelContext_50->uvs_0[_S450 + 3U]);

#line 1891
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_50->uvs_0[_S451 + 2U], kernelContext_50->uvs_0[_S451 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_50->uvs_0[_S452 + 2U], kernelContext_50->uvs_0[_S452 + 3U]) - u10_0);

#line 1889
                }
                else
                {

#line 1889
                    texRM_0 = uv_2;

#line 1889
                }

#line 1889
                float3 _S462 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_50);

#line 1889
                albedo_4 = albedo_2 * _S462;

#line 1886
            }
            else
            {

#line 1886
                albedo_4 = albedo_2;

#line 1886
            }

#line 1898
            if(texMR_0 > 0U)
            {

#line 1898
                float3 _S463 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1898
                texRM_0 = _S463.yz;

#line 1898
            }
            else
            {

#line 1898
                texRM_0 = _S443;

#line 1898
            }

            if(texEm_0 > 0U)
            {

#line 1900
                float3 _S464 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1900
                texEmission_0 = _S464;

#line 1900
            }
            else
            {

#line 1900
                texEmission_0 = _S444;

#line 1900
            }

            if(texAniso_0 > 0U)
            {

#line 1902
                float3 _S465 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1902
                anisoTexVal_0 = _S465;

#line 1902
            }
            else
            {

#line 1902
                anisoTexVal_0 = _S445;

#line 1902
            }

            if(texCoat_0 > 0U)
            {

#line 1904
                float3 _S466 = sampleTexture_0(texCoat_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1904
                texCoatMul_0 = _S466.x;

#line 1904
            }
            else
            {

#line 1904
                texCoatMul_0 = 1.0f;

#line 1904
            }

            if(texCoatRough_0 > 0U)
            {

#line 1906
                float3 _S467 = sampleTexture_0(texCoatRough_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1906
                texCoatRoughMul_0 = _S467.y;

#line 1906
            }
            else
            {

#line 1906
                texCoatRoughMul_0 = 1.0f;

#line 1906
            }

            if(texSheenCol_0 > 0U)
            {

#line 1908
                float3 _S468 = sampleTexture_0(texSheenCol_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1908
                texSheenColMul_0 = _S468;

#line 1908
            }
            else
            {

#line 1908
                texSheenColMul_0 = _S444;

#line 1908
            }

            if(texSheenRough_0 > 0U)
            {

#line 1910
                float3 _S469 = sampleTexture_0(texSheenRough_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1910
                texSheenRoughMul_0 = _S469.x;

#line 1910
            }
            else
            {

#line 1910
                texSheenRoughMul_0 = 1.0f;

#line 1910
            }

            if(texTrans_0 > 0U)
            {

#line 1912
                float3 _S470 = sampleTexture_0(texTrans_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1912
                texTransMul_0 = _S470.x;

#line 1912
            }
            else
            {

#line 1912
                texTransMul_0 = 1.0f;

#line 1912
            }

            if(texSss_0 > 0U)
            {

#line 1914
                float3 _S471 = sampleTexture_0(texSss_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1914
                texSssMul_0 = _S471.x;

#line 1914
            }
            else
            {

#line 1914
                texSssMul_0 = 1.0f;

#line 1914
            }

            bool _S472 = texNm_1 > 0U;

#line 1916
            if(_S472)
            {

#line 1916
                _S448 = true;

#line 1916
            }
            else
            {

#line 1916
                _S448 = aniso_0 > 9.9999997473787516e-05f;

#line 1916
            }

#line 1916
            if(_S448)
            {

                float det_1 = _S457 - _S459 * _S458;

#line 1919
                float3 _S473 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S456)  - e2_1 * float3(_S458) ) / _S473;
                float3 dPdv_1 = (e2_1 * float3(_S455)  - e1_1 * float3(_S459) ) / _S473;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1923
                    _S449 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1923
                }
                else
                {

#line 1923
                    _S449 = false;

#line 1923
                }

#line 1923
                if(_S449)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S472)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1931
                            n_14 = - bt_2;

#line 1931
                        }
                        else
                        {

#line 1931
                            n_14 = bt_2;

#line 1931
                        }

#line 1931
                        float3 _S474 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_50);

                        float3 nt_1 = _S474 * float3(2.0f)  - float3(1.0f) ;
                        uint _S475 = mi_2 + 14U;

#line 1934
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_50->materials_0[_S475]))  * tg_3 + float3((nt_1.y * kernelContext_50->materials_0[_S475]))  * n_14 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1935
                            uvTg_0 = ns_4;

#line 1935
                        }
                        else
                        {

#line 1935
                            uvTg_0 = - ns_4;

#line 1935
                        }

#line 1935
                        n_14 = uvTg_0;

#line 1928
                    }
                    else
                    {

#line 1928
                        n_14 = n_13;

#line 1928
                    }

#line 1928
                    hasUvTg_0 = true;

#line 1928
                    uvTg_0 = tg_3;

#line 1923
                }
                else
                {

#line 1923
                    n_14 = n_13;

#line 1923
                    hasUvTg_0 = false;

#line 1923
                    uvTg_0 = _S446;

#line 1923
                }

#line 1916
            }
            else
            {

#line 1916
                n_14 = n_13;

#line 1916
                hasUvTg_0 = false;

#line 1916
                uvTg_0 = _S446;

#line 1916
            }

#line 1876
        }
        else
        {

#line 1876
            n_14 = n_13;

#line 1876
            texEmission_0 = _S444;

#line 1876
            texRM_0 = _S443;

#line 1876
            texTransMul_0 = 1.0f;

#line 1876
            texSssMul_0 = 1.0f;

#line 1876
            hasUvTg_0 = false;

#line 1876
            uvTg_0 = _S446;

#line 1876
            anisoTexVal_0 = _S445;

#line 1876
            texCoatMul_0 = 1.0f;

#line 1876
            texCoatRoughMul_0 = 1.0f;

#line 1876
            texSheenColMul_0 = _S444;

#line 1876
            texSheenRoughMul_0 = 1.0f;

#line 1876
            albedo_4 = albedo_2;

#line 1876
        }

#line 1942
        float woN_0 = dot(n_14, wo_2);

#line 1942
        float3 n_15;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1943
            n_15 = normalize(n_14 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1943
        }
        else
        {

#line 1943
            n_15 = n_14;

#line 1943
        }


        float3 _S476 = float3(kernelContext_50->materials_0[mi_2 + 3U], kernelContext_50->materials_0[mi_2 + 4U], kernelContext_50->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1948
            uint _S477 = emitMask_0(_S388, kernelContext_50);

#line 1948
            uint _S478 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_50);

#line 1948
            _S448 = (_S477 & _S478) == 0U;

#line 1948
        }
        else
        {

#line 1948
            _S448 = false;

#line 1948
        }

#line 1948
        float3 le_1;

#line 1948
        if(_S448)
        {

#line 1948
            le_1 = _S446;

#line 1948
        }
        else
        {

#line 1948
            le_1 = _S476;

#line 1948
        }

#line 1948
        float3 _S479 = float3(0.0f) ;

#line 1948
        float lambda_2;

        if(any(le_1 > _S479))
        {

            uint eb_0 = kernelContext_50->instances_0[_S389] & 16777215U;

            bool _S480 = eb_0 != 0U;

#line 1955
            if(_S480)
            {
                uint e_2 = (eb_0 - 1U + _S391) * 16U;
                float _S481 = max(abs(dot(nOut_0, dir_4)), 9.9999997473787516e-05f);
                float _S482 = areaSpreadFactor_0(_S481, kernelContext_50->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1962
                        _S449 = _S425;

#line 1962
                    }
                    else
                    {

#line 1962
                        _S449 = false;

#line 1962
                    }

#line 1962
                    if(_S449)
                    {

#line 1962
                        wB_0 = 1.0f;

#line 1962
                    }
                    else
                    {

#line 1962
                        wB_0 = 1.0f - wDist_0;

#line 1962
                    }

#line 1962
                    float pl_1 = wB_0 * kernelContext_50->emitters_0[e_2 + 13U] * _S403 * _S403 / (kernelContext_50->emitters_0[e_2 + 12U] * _S481);

#line 1962
                    wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1960
                }
                else
                {

#line 1960
                    wB_0 = 1.0f;

#line 1960
                }

#line 1952
                float _S483 = wB_0;

#line 1952
                wB_0 = _S482;

#line 1952
                lambda_2 = _S483;


            }
            else
            {

#line 1955
                wB_0 = 1.0f;

#line 1955
                lambda_2 = 1.0f;

#line 1955
            }

#line 1967
            float3 emitContrib_0 = thr_1 * (le_1 * float3(wB_0) ) * float3(lambda_2) ;

#line 1967
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, emitContrib_0, kernelContext_50);

            if(alive_0)
            {
                if(_S480)
                {

#line 1971
                    k_6 = emitterLightGroup_0(kernelContext_50->emitters_0[(eb_0 - 1U + _S391) * 16U + 15U]);

#line 1971
                }
                else
                {

#line 1971
                    k_6 = 0U;

#line 1971
                }

#line 1971
                addLightGroup_0(pixel_10, k_6, emitContrib_0, kernelContext_50);

#line 1969
            }

#line 1974
            if(_S425)
            {

#line 1974
                _S449 = st_2->gi_0;

#line 1974
            }
            else
            {

#line 1974
                _S449 = false;

#line 1974
            }

#line 1974
            if(_S449)
            {


                uint _S484 = restirScratch_0(pixel_10) + 18U;

#line 1978
                k_6 = 0U;
                for(;;)
                {

#line 1979
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1979
                        break;
                    }

#line 1980
                    float device* _S485 = kernelContext_50->restir_0+(_S484 + k_6);

#line 1980
                    *_S485 = *_S485 + emitContrib_0[k_6];

#line 1979
                    k_6 = k_6 + 1U;

#line 1979
                }

#line 1974
            }

#line 1950
        }

#line 1983
        float metallic_1 = kernelContext_50->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_50->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = clamp(kernelContext_50->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);
        float ior_3 = kernelContext_50->materials_0[mi_2 + 9U];
        float dispersion_1 = kernelContext_50->materials_0[mi_2 + 21U];
        if(dispersion_1 > 0.0f)
        {

#line 1988
            _S449 = transmission_2 > 0.0f;

#line 1988
        }
        else
        {

#line 1988
            _S449 = false;

#line 1988
        }

#line 1988
        float3 thr_2;

#line 1988
        if(_S449)
        {

#line 1994
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_50->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_3 = thr_1 * spectralWeight_0(lambda_3);

#line 1999
                wB_0 = lambda_3;

#line 1999
                thr_2 = thr_3;

#line 1994
            }
            else
            {

#line 1994
                wB_0 = lambda_1;

#line 1994
                thr_2 = thr_1;

#line 1994
            }

#line 1653
            float _S486 = wB_0;

#line 1653
            wB_0 = dispersiveIor_0(ior_3, dispersion_1, wB_0);

#line 1653
            lambda_2 = _S486;

#line 1988
        }
        else
        {

#line 1988
            wB_0 = ior_3;

#line 1988
            lambda_2 = lambda_1;

#line 1988
            thr_2 = thr_1;

#line 1988
        }

#line 1988
        bool _S487;

#line 2005
        if(_S425)
        {

#line 2005
            _S487 = st_2->gi_0;

#line 2005
        }
        else
        {

#line 2005
            _S487 = false;

#line 2005
        }

#line 2005
        bool _S488;

#line 2005
        if(_S487)
        {

#line 2005
            _S488 = transmission_2 > 0.0f;

#line 2005
        }
        else
        {

#line 2005
            _S488 = false;

#line 2005
        }

#line 2005
        if(_S488)
        {

#line 2006
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2005
        }

        float _S489 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2007
        float eta_2;
        if(outside_1)
        {

#line 2008
            eta_2 = wB_0;

#line 2008
        }
        else
        {

#line 2008
            eta_2 = 1.0f / wB_0;

#line 2008
        }

#line 2008
        float sss_0;

        if(sssCompiled_0)
        {

#line 2010
            sss_0 = clamp(kernelContext_50->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2010
        }
        else
        {

#line 2010
            sss_0 = 0.0f;

#line 2010
        }

#line 2010
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 2011
            sssRad_1 = float3(kernelContext_50->materials_0[mi_2 + 25U], kernelContext_50->materials_0[mi_2 + 26U], kernelContext_50->materials_0[mi_2 + 27U]);

#line 2011
        }
        else
        {

#line 2011
            sssRad_1 = _S446;

#line 2011
        }
        float _S490 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 2012
        bool _S491;
        if(sssCompiled_0)
        {

#line 2013
            _S491 = outside_1;

#line 2013
        }
        else
        {

#line 2013
            _S491 = false;

#line 2013
        }

#line 2013
        bool _S492;

#line 2013
        if(_S491)
        {

#line 2013
            _S492 = sss_0 > 0.0010000000474974513f;

#line 2013
        }
        else
        {

#line 2013
            _S492 = false;

#line 2013
        }

#line 2013
        bool _S493;

#line 2013
        if(_S492)
        {

#line 2013
            _S493 = _S490 > 9.9999997473787516e-06f;

#line 2013
        }
        else
        {

#line 2013
            _S493 = false;

#line 2013
        }

#line 2013
        bool _S494;

#line 2013
        if(_S493)
        {

#line 2013
            _S494 = metallic_1 < 0.99900001287460327f;

#line 2013
        }
        else
        {

#line 2013
            _S494 = false;

#line 2013
        }

#line 2013
        bool useRwSss_0;

#line 2013
        if(_S494)
        {

#line 2013
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 2013
        }
        else
        {

#line 2013
            useRwSss_0 = false;

#line 2013
        }

#line 2013
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2014
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2014
        }
        else
        {

#line 2014
            sssEff_0 = 0.0f;

#line 2014
        }

        thread float3 T_2;

#line 2016
        thread float3 B_2;

#line 2016
        float alphaX_1;

#line 2016
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_15 * float3(dot(n_15, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S495 = normalize(tg_4);

#line 2026
                    T_2 = _S495;
                    B_2 = cross(n_15, _S495);

#line 2024
                }
                else
                {

#line 2031
                    basis_0(n_15, &T_2, &B_2);

#line 2024
                }

#line 2021
            }
            else
            {

#line 2036
                basis_0(n_15, &T_2, &B_2);

#line 2021
            }

#line 2038
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S496 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S497 = mapDir_1.x;

#line 2048
                    float _S498 = mapDir_1.y;

#line 2048
                    qLobe_0 = float2(cs_1 * _S497 - sn_0 * _S498, sn_0 * _S497 + cs_1 * _S498);

#line 2045
                }
                else
                {

#line 2045
                    qLobe_0 = _S496;

#line 2045
                }

#line 2045
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2041
            }
            else
            {

#line 2041
                qLobe_0 = _S496;

#line 2041
                alphaX_1 = aniso_0;

#line 2041
            }

#line 2052
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_15, tRot_0);

#line 2054
            alphaX_1 = max(mix(_S489, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2019
        }
        else
        {

#line 2060
            basis_0(n_15, &T_2, &B_2);

#line 2060
            alphaX_1 = _S489;

#line 2019
        }

#line 2062
        float _S499 = max(dot(wo_2, n_15), 9.9999997473787516e-05f);

#line 2062
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S499);
        float fSel_1 = fresnelDielectric_0(_S499, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_4;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S489;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S489;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_2 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S489 * _S489));

#line 2074
        bool _S500;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2075
            _S500 = transmission_2 < 1.0f;

#line 2075
        }
        else
        {

#line 2075
            _S500 = false;

#line 2075
        }

#line 2075
        float _S501;
        if(_S500)
        {

#line 2076
            float _S502 = ggxAlbedo_0(_S499, alphaEff_0, kernelContext_50);

#line 2076
            _S501 = fSel_1 * _S502;

#line 2076
        }
        else
        {

#line 2076
            _S501 = fSel_1;

#line 2076
        }

#line 2075
        (&surf_3)->fSelEval_0 = _S501;

#line 2080
        (&surf_3)->tComp_0 = 1.0f;

#line 2080
        bool _S503;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2081
            _S503 = transmission_2 > 0.0f;

#line 2081
        }
        else
        {

#line 2081
            _S503 = false;

#line 2081
        }

#line 2081
        bool _S504;

#line 2081
        if(_S503)
        {

#line 2081
            _S504 = rough_1 > 0.0f;

#line 2081
        }
        else
        {

#line 2081
            _S504 = false;

#line 2081
        }

#line 2081
        if(_S504)
        {

#line 2081
            float _S505 = dielectricAlbedo_0(_S499, rough_1, wB_0, outside_1, kernelContext_50);
            (&surf_3)->tComp_0 = 1.0f / max(_S505, 0.10000000149011612f);

#line 2081
        }

#line 2081
        float _S506;


        if(outside_1)
        {

#line 2084
            _S506 = clamp(kernelContext_50->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2084
        }
        else
        {

#line 2084
            _S506 = 0.0f;

#line 2084
        }

#line 2084
        (&surf_3)->coat_0 = _S506;
        float coatR_0 = clamp(kernelContext_50->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
        (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S499, 1.5f);
        (&surf_3)->coatP_0 = _S506 * coatF_0;

#line 2088
        bool _S507;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2089
            _S507 = ((&surf_3)->coat_0) > 0.0f;

#line 2089
        }
        else
        {

#line 2089
            _S507 = false;

#line 2089
        }

#line 2089
        float _S508;
        if(_S507)
        {

#line 2090
            float _S509 = ggxAlbedo_0(_S499, (&surf_3)->coatAlpha_0, kernelContext_50);

#line 2090
            _S508 = (&surf_3)->coatP_0 * _S509;

#line 2090
        }
        else
        {

#line 2090
            _S508 = (&surf_3)->coatP_0;

#line 2090
        }

#line 2089
        (&surf_3)->coatAtten_0 = _S508;

#line 2089
        float3 _S510;


        if(outside_1)
        {

#line 2092
            _S510 = float3(kernelContext_50->materials_0[mi_2 + 18U], kernelContext_50->materials_0[mi_2 + 19U], kernelContext_50->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2092
        }
        else
        {

#line 2092
            _S510 = _S446;

#line 2092
        }

#line 2092
        (&surf_3)->sheenColor_0 = _S510;
        float _S511 = max(_S510.x, max(_S510.y, _S510.z));
        float _S512 = max(kernelContext_50->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S512 * _S512;

#line 2095
        float _S513;
        if(_S511 > 0.0f)
        {

#line 2096
            float _S514 = sheenAlbedo_0(_S499, _S512, kernelContext_50);

#line 2096
            _S513 = _S511 * _S514;

#line 2096
        }
        else
        {

#line 2096
            _S513 = 0.0f;

#line 2096
        }

#line 2096
        (&surf_3)->sheenP_0 = _S513;

#line 2096
        bool _S515;

#line 2103
        if(sssCompiled_0)
        {

#line 2103
            _S515 = sssEff_0 > 0.0f;

#line 2103
        }
        else
        {

#line 2103
            _S515 = false;

#line 2103
        }

#line 2103
        float metallic_2;

#line 2103
        float transmission_3;

#line 2103
        float diffSurfaceShare_0;

#line 2103
        float neeSurfaceScale_0;

#line 2103
        float fSel_2;

#line 2103
        float pSssBranch_0;

#line 2103
        float3 p_14;

#line 2103
        float3 n_16;

#line 2103
        float3 woL_8;

#line 2103
        float3 ng_2;

#line 2103
        float3 hit_2;

#line 2103
        float3 thr_4;

#line 2103
        float3 albedo_5;

#line 2103
        if(_S515)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S516 = Rng_next_0(&rng_6);

#line 2107
            if(_S516 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2109
                thread float3 ngExit_1;

#line 2109
                thread float3 nExit_1;

#line 2109
                thread float3 rwThr_1;

#line 2109
                bool _S517 = randomWalkSss_0(_S388, hit_1, envCol_0, albedo_4, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_50);
                if(!_S517)
                {

#line 2110
                    lambda_1 = lambda_2;

#line 2110
                    alive_0 = false;

#line 2110
                    thr_1 = thr_2;
                    break;
                }


                float3 _S518 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S519 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2123
                (&surf_3)->albedo_1 = _S444;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S446;

#line 2132
                metallic_2 = 0.0f;

#line 2132
                transmission_3 = 0.0f;

#line 2132
                p_14 = _S518;

#line 2132
                n_16 = nExit_1;

#line 2132
                woL_8 = _S519;

#line 2132
                diffSurfaceShare_0 = 1.0f;

#line 2132
                neeSurfaceScale_0 = 1.0f;

#line 2132
                ng_2 = ngExit_1;

#line 2132
                hit_2 = pExit_1;

#line 2132
                fSel_2 = 0.0f;

#line 2132
                pSssBranch_0 = 0.0f;

#line 2132
                thr_4 = thr_5;

#line 2132
                albedo_5 = _S444;

#line 2107
            }
            else
            {

#line 2137
                float _S520 = 1.0f - sssEff_0;
                float _S521 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2138
                metallic_2 = metallic_1;

#line 2138
                transmission_3 = transmission_2;

#line 2138
                p_14 = p_13;

#line 2138
                n_16 = n_15;

#line 2138
                woL_8 = woL_7;

#line 2138
                diffSurfaceShare_0 = _S520;

#line 2138
                neeSurfaceScale_0 = _S521;

#line 2138
                ng_2 = envCol_0;

#line 2138
                hit_2 = hit_1;

#line 2138
                fSel_2 = fSel_1;

#line 2138
                pSssBranch_0 = pSssBranch_1;

#line 2138
                thr_4 = thr_2;

#line 2138
                albedo_5 = albedo_4;

#line 2107
            }

#line 2103
        }
        else
        {

#line 2103
            metallic_2 = metallic_1;

#line 2103
            transmission_3 = transmission_2;

#line 2103
            p_14 = p_13;

#line 2103
            n_16 = n_15;

#line 2103
            woL_8 = woL_7;

#line 2103
            diffSurfaceShare_0 = 1.0f;

#line 2103
            neeSurfaceScale_0 = 1.0f;

#line 2103
            ng_2 = envCol_0;

#line 2103
            hit_2 = hit_1;

#line 2103
            fSel_2 = fSel_1;

#line 2103
            pSssBranch_0 = 0.0f;

#line 2103
            thr_4 = thr_2;

#line 2103
            albedo_5 = albedo_4;

#line 2103
        }

#line 2103
        bool _S522;

#line 2144
        if(nrcCompiled_0)
        {

#line 2144
            _S522 = kernelContext_50->params_0[int(44)] != 0U;

#line 2144
        }
        else
        {

#line 2144
            _S522 = false;

#line 2144
        }

#line 2144
        bool _S523;

#line 2144
        if(_S522)
        {

#line 2144
            _S523 = _S425;

#line 2144
        }
        else
        {

#line 2144
            _S523 = false;

#line 2144
        }

#line 2144
        bool _S524;

#line 2144
        if(_S523)
        {

#line 2144
            _S524 = cls_5 == 0U;

#line 2144
        }
        else
        {

#line 2144
            _S524 = false;

#line 2144
        }

#line 2144
        bool _S525;

#line 2144
        if(_S524)
        {

#line 2144
            _S525 = !st_2->gi_0;

#line 2144
        }
        else
        {

#line 2144
            _S525 = false;

#line 2144
        }

#line 2144
        bool _S526;

#line 2144
        if(_S525)
        {

#line 2144
            bool _S527 = nrcFallback_0(pixel_10, kernelContext_50);

#line 2144
            _S526 = !_S527;

#line 2144
        }
        else
        {

#line 2144
            _S526 = false;

#line 2144
        }

#line 2144
        bool _S528;
        if(_S526)
        {

#line 2145
            _S528 = metallic_2 == 0.0f;

#line 2145
        }
        else
        {

#line 2145
            _S528 = false;

#line 2145
        }

#line 2145
        bool _S529;

#line 2145
        if(_S528)
        {

#line 2145
            _S529 = transmission_3 == 0.0f;

#line 2145
        }
        else
        {

#line 2145
            _S529 = false;

#line 2145
        }

#line 2145
        bool _S530;

#line 2145
        if(_S529)
        {

#line 2145
            _S530 = ((&surf_3)->coat_0) == 0.0f;

#line 2145
        }
        else
        {

#line 2145
            _S530 = false;

#line 2145
        }

#line 2145
        bool _S531;

#line 2145
        if(_S530)
        {

#line 2145
            _S531 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2145
        }
        else
        {

#line 2145
            _S531 = false;

#line 2145
        }

#line 2145
        bool nrcCut_0;

#line 2145
        if(_S531)
        {

#line 2145
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2145
        }
        else
        {

#line 2145
            nrcCut_0 = false;

#line 2145
        }

#line 2145
        k_6 = 0U;



        for(;;)
        {

#line 2149
            if(k_6 < _S382)
            {
            }
            else
            {

#line 2149
                break;
            }
            uint o_7 = k_6 * 20U;
            float3 col_0 = float3((as_type<float>((kernelContext_50->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_50->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_50->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 2156
                if(alive_0)
                {

#line 2156
                    _S372 = _S390;

#line 2156
                }
                else
                {

#line 2156
                    _S372 = false;

#line 2156
                }

#line 2156
                _S372 = !_S372;

#line 2156
            }
            else
            {

#line 2156
                _S372 = false;

#line 2156
            }

#line 2156
            if(_S372)
            {

#line 2157
                k_6 = k_6 + 1U;

#line 2149
                continue;
            }

#line 2159
            uint _S532 = kernelContext_50->lights_0[o_7 + 14U];

#line 2159
            uint _S533 = recvMask_0(_S388, kernelContext_50);

#line 2159
            if((_S532 & _S533) == 0U)
            {

#line 2160
                k_6 = k_6 + 1U;

#line 2149
                continue;
            }

#line 2161
            float lRadius_0 = (as_type<float>((kernelContext_50->lights_0[o_7 + 16U])));



            if(kernelContext_50->lights_0[o_7] == 1U)
            {

#line 2165
                _S373 = true;

#line 2165
            }
            else
            {

#line 2165
                _S373 = virt_0;

#line 2165
            }

#line 2165
            if(_S373)
            {
                float3 wi_7 = - normalize(vec_0);
                if(kernelContext_50->lights_0[o_7] == 1U)
                {

#line 2168
                    chooseEnv_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 2168
                }
                else
                {

#line 2168
                    chooseEnv_0 = false;

#line 2168
                }

#line 2168
                if(chooseEnv_0)
                {
                    float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                    float u1_4 = Rng_next_0(&rng_6);
                    float u2_4 = Rng_next_0(&rng_6);
                    float cosT_3 = mix(cosMax_0, 1.0f, u1_4);
                    float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                    float phi_4 = 6.2831854820251465f * u2_4;
                    thread float3 lt_0;

#line 2176
                    thread float3 lb_0;
                    basis_0(wi_7, &lt_0, &lb_0);

#line 2177
                    wi_6 = normalize(lt_0 * float3((cos(phi_4) * sinT_1))  + lb_0 * float3((sin(phi_4) * sinT_1))  + wi_7 * float3(cosT_3) );

#line 2168
                }
                else
                {

#line 2168
                    wi_6 = wi_7;

#line 2168
                }

#line 2168
                dist_4 = 1.00000001504746622e+30f;

#line 2168
                li_0 = col_0;

#line 2165
            }
            else
            {

#line 2185
                float3 toL_1 = vec_0 - p_14;
                float _S534 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                float dist_5 = sqrt(_S534);
                float3 wi_8 = toL_1 / float3(dist_5) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 2189
                    chooseEnv_0 = dist_5 > lRadius_0;

#line 2189
                }
                else
                {

#line 2189
                    chooseEnv_0 = false;

#line 2189
                }

#line 2189
                if(chooseEnv_0)
                {
                    float _S535 = Rng_next_0(&rng_6);

#line 2191
                    float r_8 = lRadius_0 * sqrt(_S535);
                    float _S536 = Rng_next_0(&rng_6);

#line 2192
                    float phi_5 = 6.2831854820251465f * _S536;
                    thread float3 lt_1;

#line 2193
                    thread float3 lb_1;
                    basis_0(wi_8, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_5))  + lb_1 * float3(sin(phi_5)) ) * float3(r_8)  - p_14;

                    float dist_6 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2198
                    wi_6 = toS_0 / float3(dist_6) ;

#line 2198
                    dist_4 = dist_6;

#line 2189
                }
                else
                {

#line 2189
                    wi_6 = wi_8;

#line 2189
                    dist_4 = dist_5;

#line 2189
                }

#line 2201
                float3 li_2 = col_0 / float3(_S534) ;
                uint _S537 = o_7 + 15U;

#line 2202
                if(kernelContext_50->lights_0[_S537] != 0U)
                {

#line 2202
                    float _S538 = iesFactor_0(kernelContext_50->lights_0[_S537] - 1U, - wi_6, kernelContext_50);

#line 2202
                    li_0 = li_2 * float3(_S538) ;

#line 2202
                }
                else
                {

#line 2202
                    li_0 = li_2;

#line 2202
                }

                if(kernelContext_50->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_50->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 10U])))), - wi_6) * (as_type<float>((kernelContext_50->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_50->lights_0[o_7 + 12U]))));

#line 2207
                    li_1 = li_0 * float3((att_0 * att_0)) ;

#line 2204
                }
                else
                {

#line 2204
                    li_1 = li_0;

#line 2204
                }

#line 2204
                li_0 = li_1;

#line 2165
            }

#line 2211
            float c_12 = dot(n_16, wi_6);
            if(c_12 > 0.0f)
            {

#line 2212
                bool _S539 = occluded_0(p_14, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_50);


                if(alive_0)
                {

#line 2215
                    track_0 = _S390;

#line 2215
                }
                else
                {

#line 2215
                    track_0 = false;

#line 2215
                }
                bool _S540 = !_S539;

#line 2216
                if(_S540)
                {

#line 2216
                    chooseEnv_0 = true;

#line 2216
                }
                else
                {

#line 2216
                    chooseEnv_0 = track_0;

#line 2216
                }

#line 2216
                if(chooseEnv_0)
                {
                    float3 _S541 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2218
                    thread Surface_0 _S542 = surf_3;

#line 2218
                    Lobes_0 _S543 = evalLobes_0(&_S542, woL_8, _S541, kernelContext_50);

#line 2218
                    thread Lobes_0 l_4 = _S543;
                    float3 _S544 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2219
                    (&l_4)->diffuse_0 = _S544;
                    float3 cd_1 = thr_4 * _S544 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S540)
                    {

#line 2222
                        _S374 = !virt_0;

#line 2222
                    }
                    else
                    {

#line 2222
                        _S374 = false;

#line 2222
                    }

#line 2222
                    if(_S374)
                    {

#line 2222
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_50);

#line 2222
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2226
                            vv_0 = 0.0f;

#line 2226
                        }
                        else
                        {

#line 2226
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2226
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S539)
                        {

#line 2228
                            us_0 = 0.0f;

#line 2228
                        }
                        else
                        {

#line 2228
                            us_0 = vv_0;

#line 2228
                        }

#line 2228
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S545 = kernelContext_50->lights_0[o_7 + 13U];

#line 2229
                        float3 _S546 = float3(c_12) ;

#line 2229
                        float3 _S547 = cd_1 / _S546;

#line 2229
                        float3 _S548 = cs_2 / _S546;

#line 2229
                        if(_S539)
                        {

#line 2229
                            _S376 = 0.0f;

#line 2229
                        }
                        else
                        {

#line 2229
                            _S376 = 1.0f;

#line 2229
                        }

#line 2229
                        if(_S539)
                        {

#line 2229
                            _S377 = 0.0f;

#line 2229
                        }
                        else
                        {

#line 2229
                            _S377 = c_12;

#line 2229
                        }

#line 2229
                        addSlot_0(pixel_10, _S545, _S547, _S548, wi_6, _S376, _S377, kernelContext_50);
                        if(_S540)
                        {

#line 2230
                            _S375 = !virt_0;

#line 2230
                        }
                        else
                        {

#line 2230
                            _S375 = false;

#line 2230
                        }

#line 2230
                        if(_S375)
                        {

#line 2230
                            addLightGroup_0(pixel_10, kernelContext_50->lights_0[o_7 + 17U], cd_1 + cs_2, kernelContext_50);

#line 2230
                        }

#line 2224
                    }

#line 2216
                }

#line 2212
            }
            else
            {

#line 2235
                if(!virt_0)
                {

#line 2235
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2235
                }
                else
                {

#line 2235
                    chooseEnv_0 = false;

#line 2235
                }

#line 2235
                if(chooseEnv_0)
                {

#line 2235
                    _S374 = metallic_2 < 1.0f;

#line 2235
                }
                else
                {

#line 2235
                    _S374 = false;

#line 2235
                }

#line 2235
                if(_S374)
                {

#line 2235
                    _S375 = _S489 >= 0.0020000000949949026f;

#line 2235
                }
                else
                {

#line 2235
                    _S375 = false;

#line 2235
                }

#line 2235
                if(_S375)
                {

#line 2235
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2235
                }
                else
                {

#line 2235
                    suits_0 = false;

#line 2235
                }

#line 2235
                if(suits_0)
                {

#line 2235
                    bool _S549 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S403), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_50);


                    if(!_S549)
                    {
                        float3 _S550 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2240
                        thread Surface_0 _S551 = surf_3;

#line 2240
                        float3 _S552 = evalTransmissive_0(&_S551, woL_8, _S550);
                        float3 ct_0 = thr_4 * _S552 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S479))
                        {

#line 2243
                            if(_S390)
                            {

#line 2243
                                lobeCls_0 = 2U;

#line 2243
                            }
                            else
                            {

#line 2243
                                lobeCls_0 = cls_5;

#line 2243
                            }

#line 2243
                            Parts_add_0(&st_2->parts_0, depth_4, lobeCls_0, ct_0, kernelContext_50);

#line 2242
                        }

#line 2238
                    }

#line 2235
                }

#line 2212
            }

#line 2149
            k_6 = k_6 + 1U;

#line 2149
        }

#line 2251
        uint _S553 = _S388 + 1U;

#line 2251
        uint objMat_4 = packObjMat_0(_S553, kernelContext_50->instances_0[_S439] + 1U);

#line 2251
        float _S554 = pf_0(11U, kernelContext_50);

#line 2251
        float _S555 = pf_0(15U, kernelContext_50);

#line 2251
        float _S556 = pf_0(19U, kernelContext_50);
        float3 camOrg_0 = float3(_S554, _S555, _S556);

#line 2252
        float _S557 = pf_0(10U, kernelContext_50);

#line 2252
        float _S558 = pf_0(14U, kernelContext_50);

#line 2252
        float _S559 = pf_0(18U, kernelContext_50);

        float _S560 = max(dot(p_14 - camOrg_0, - float3(_S557, _S558, _S559)), 0.0f);
        if(restirCompiled_0)
        {

#line 2255
            _S372 = _S390;

#line 2255
        }
        else
        {

#line 2255
            _S372 = false;

#line 2255
        }

#line 2255
        if(_S372)
        {

#line 2255
            _S373 = kernelContext_50->params_0[int(36)] != 0U;

#line 2255
        }
        else
        {

#line 2255
            _S373 = false;

#line 2255
        }

#line 2255
        bool _S561;

#line 2255
        bool reDI_0;

#line 2255
        bool ok_0;

#line 2255
        if(_S373)
        {

#line 2255
            float _S562 = pf_0(3U, kernelContext_50);

            if(_S562 == 0.0f)
            {

#line 2257
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2257
            }
            else
            {

#line 2257
                chooseEnv_0 = false;

#line 2257
            }

#line 2257
            if(chooseEnv_0)
            {

#line 2257
                _S374 = sssEff_0 <= 0.0099999997764825821f;

#line 2257
            }
            else
            {

#line 2257
                _S374 = false;

#line 2257
            }

#line 2257
            if(_S374)
            {

#line 2257
                _S375 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2257
            }
            else
            {

#line 2257
                _S375 = false;

#line 2257
            }
            if(_S375)
            {

#line 2258
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2258
                    suits_0 = true;

#line 2258
                }
                else
                {

#line 2258
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2258
                }

#line 2258
            }
            else
            {

#line 2258
                suits_0 = false;

#line 2258
            }
            if(suits_0)
            {

#line 2259
                _S561 = (kernelContext_50->params_0[int(36)] & 1U) != 0U;

#line 2259
            }
            else
            {

#line 2259
                _S561 = false;

#line 2259
            }

#line 2259
            if(_S561)
            {

#line 2259
                reDI_0 = emitterCount_0 > 0U;

#line 2259
            }
            else
            {

#line 2259
                reDI_0 = false;

#line 2259
            }

            if(suits_0)
            {

#line 2261
                ok_0 = (kernelContext_50->params_0[int(36)] & 2U) != 0U;

#line 2261
            }
            else
            {

#line 2261
                ok_0 = false;

#line 2261
            }

#line 2261
            if(ok_0)
            {

#line 2261
                track_0 = !alive_0;

#line 2261
            }
            else
            {

#line 2261
                track_0 = false;

#line 2261
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 2264
                restirGbuffer_0(pixel_10, p_14, n_16, _S560, (&surf_3)->alpha_1, objMat_4, kernelContext_50);


                if(track_0)
                {

#line 2267
                    thread Surface_0 _S563 = surf_3;

#line 2267
                    restirGIPrepare_0(pixel_10, objMat_4, p_14, n_16, _S560, &_S563, T_2, B_2, woL_8, &rng_6, kernelContext_50);

#line 2267
                }

#line 2264
            }
            else
            {

#line 2264
                restirClear_0(pixel_10, kernelContext_50);

#line 2264
            }

#line 2255
        }
        else
        {

#line 2255
            reDI_0 = false;

#line 2255
        }

#line 2273
        if(reDI_0)
        {

#line 2273
            uint _S564 = recvMask_0(_S388, kernelContext_50);

#line 2273
            thread Surface_0 _S565 = surf_3;

#line 2273
            RestirPick_0 _S566 = restirDI_0(pixel_10, _S564, objMat_4, p_14, n_16, _S560, &_S565, T_2, B_2, woL_8, &rng_6, kernelContext_50);


            if(_S566.valid_0)
            {


                uint _S567 = _S566.e_1 - 1U;

#line 2280
                uint _S568 = recvMask_0(_S388, kernelContext_50);

#line 2278
                thread float3 wi_9;

#line 2278
                thread float3 g_4;
                thread float dist_7;

#line 2279
                thread float cosi_5;

#line 2279
                thread float plsa_5;

#line 2279
                bool _S569 = restirLight_0(_S567, _S568, _S566.x_6, p_14, n_16, &wi_9, &dist_7, &cosi_5, &g_4, &plsa_5, kernelContext_50);


                bool _S570 = !_S566.occ_0;

#line 2282
                if(_S570)
                {

#line 2282
                    chooseEnv_0 = true;

#line 2282
                }
                else
                {

#line 2282
                    chooseEnv_0 = alive_0;

#line 2282
                }

#line 2282
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_5);

#line 2284
                    thread Surface_0 _S571 = surf_3;

#line 2284
                    float _S572 = restirMis_0(&_S571, woL_8, wiL_7, plsa_5);

#line 2284
                    thread Surface_0 _S573 = surf_3;

#line 2284
                    Lobes_0 _S574 = evalLobes_0(&_S573, woL_8, wiL_7, kernelContext_50);

#line 2284
                    float3 _S575 = float3((_S572 * _S566.W_0)) ;


                    float3 cd_2 = thr_4 * _S574.diffuse_0 * g_4 * _S575;
                    float3 cs_3 = thr_4 * _S574.specular_1 * g_4 * _S575;
                    if(_S570)
                    {
                        float3 _S576 = cd_2 + cs_3;

#line 2291
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, _S576, cd_2, cs_3, kernelContext_50);
                        if(alive_0)
                        {

#line 2292
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_50->emitters_0[_S567 * 16U + 15U]), _S576, kernelContext_50);

#line 2292
                        }

#line 2289
                    }

#line 2295
                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S566.occ_0)
                        {

#line 2299
                            dist_4 = 0.0f;

#line 2299
                        }
                        else
                        {

#line 2299
                            dist_4 = vv_1;

#line 2299
                        }

#line 2299
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S577 = cd_2 / float3(cosi_5) ;

#line 2300
                        float3 _S578 = cs_3 / float3(cosi_5) ;

#line 2300
                        float3 _S579 = wi_9;

#line 2300
                        if(_S566.occ_0)
                        {

#line 2300
                            vv_0 = 0.0f;

#line 2300
                        }
                        else
                        {

#line 2300
                            vv_0 = 1.0f;

#line 2300
                        }

#line 2300
                        if(_S566.occ_0)
                        {

#line 2300
                            us_0 = 0.0f;

#line 2300
                        }
                        else
                        {

#line 2300
                            us_0 = cosi_5;

#line 2300
                        }

#line 2300
                        addSlot_0(pixel_10, 3U, _S577, _S578, _S579, vv_0, us_0, kernelContext_50);

#line 2295
                    }

#line 2282
                }

#line 2276
            }

#line 2273
        }

#line 2307
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2308
            if(hasEnv_0)
            {

#line 2308
                dist_4 = 1.0f;

#line 2308
            }
            else
            {

#line 2308
                dist_4 = 0.0f;

#line 2308
            }

#line 2308
        }
        else
        {

#line 2308
            dist_4 = wDist_0;

#line 2308
        }
        if(hasEnv_0)
        {

#line 2309
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2309
        }
        else
        {

#line 2309
            chooseEnv_0 = false;

#line 2309
        }
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_50->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2311
            _S374 = !chooseEnv_0;

#line 2311
        }
        else
        {

#line 2311
            _S374 = false;

#line 2311
        }

#line 2311
        if(_S374)
        {

#line 2311
            _S375 = !reDI_0;

#line 2311
        }
        else
        {

#line 2311
            _S375 = false;

#line 2311
        }

#line 2311
        if(_S375)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_4 < 2U)
            {

#line 2315
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2315
            }
            else
            {

#line 2316
                float _S580 = Rng_next_0(&rng_6);

#line 2316
                float _S581 = Rng_next_0(&rng_6);

#line 2316
                qLobe_0 = float2(_S580, _S581);

#line 2315
            }


            float ub_1 = qLobe_0.y;

            uint e_3 = sampleAlias_0(kernelContext_50->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_9 = float3(kernelContext_50->emitters_0[e_3], kernelContext_50->emitters_0[e_3 + 1U], kernelContext_50->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_50->emitters_0[e_3 + 3U], kernelContext_50->emitters_0[e_3 + 4U], kernelContext_50->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_50->emitters_0[e_3 + 6U], kernelContext_50->emitters_0[e_3 + 7U], kernelContext_50->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(qLobe_0.x);

            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_14;
            float d2_1 = dot(toL_2, toL_2);
            float dist_8 = sqrt(d2_1);
            float3 wi_10 = toL_2 / float3(dist_8) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_9, c_13 - a_9)), wi_10));
            float cosi_6 = dot(n_16, wi_10);
            uint _S582 = e_3 + 15U;

#line 2332
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_50->emitters_0[_S582]);
            if(cosi_6 > 0.0f)
            {

#line 2333
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2333
            }
            else
            {

#line 2333
                suits_0 = false;

#line 2333
            }

#line 2333
            if(suits_0)
            {

#line 2333
                _S561 = sp_1 > 0.0f;

#line 2333
            }
            else
            {

#line 2333
                _S561 = false;

#line 2333
            }

#line 2333
            if(_S561)
            {

#line 2333
                uint _S583 = (as_type<uint>((kernelContext_50->emitters_0[e_3 + 14U])));

#line 2333
                uint _S584 = recvMask_0(_S388, kernelContext_50);

#line 2333
                ok_0 = (_S583 & _S584) != 0U;

#line 2333
            }
            else
            {

#line 2333
                ok_0 = false;

#line 2333
            }

#line 2333
            if(ok_0)
            {

#line 2333
                bool _S585 = occluded_0(p_14, wi_10, dist_8 * 0.99900001287460327f, kernelContext_50);


                if(alive_0)
                {

#line 2336
                    track_0 = _S390;

#line 2336
                }
                else
                {

#line 2336
                    track_0 = false;

#line 2336
                }
                bool _S586 = !_S585;

#line 2337
                bool _S587;

#line 2337
                if(_S586)
                {

#line 2337
                    _S587 = true;

#line 2337
                }
                else
                {

#line 2337
                    _S587 = track_0;

#line 2337
                }

#line 2337
                if(_S587)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_50->emitters_0[e_3 + 13U] * d2_1 / (kernelContext_50->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_10, T_2), dot(wi_10, B_2), cosi_6);

#line 2340
                    thread Surface_0 _S588 = surf_3;

#line 2340
                    float _S589 = reflectivePdf_0(&_S588, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2342
                        vv_0 = 1.0f;

#line 2342
                    }
                    else
                    {

#line 2342
                        float _S590 = pl_2 * pl_2;

#line 2342
                        vv_0 = _S590 / (_S590 + _S589 * _S589);

#line 2342
                    }
                    float3 le_2 = float3(kernelContext_50->emitters_0[e_3 + 9U], kernelContext_50->emitters_0[e_3 + 10U], kernelContext_50->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2343
                    thread Surface_0 _S591 = surf_3;

#line 2343
                    Lobes_0 _S592 = evalLobes_0(&_S591, woL_8, wiL_8, kernelContext_50);
                    thread Lobes_0 l_5 = _S592;
                    float3 _S593 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2345
                    (&l_5)->diffuse_0 = _S593;

#line 2345
                    float3 _S594 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S593 * le_2 / _S594 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S594 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S586)
                    {

#line 2348
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_50);

#line 2348
                    }

                    if(track_0)
                    {
                        float3 _S595 = cd_3 + cs_4;

#line 2352
                        float vv_2 = lum_0(_S595);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S585)
                        {

#line 2354
                            us_0 = 0.0f;

#line 2354
                        }
                        else
                        {

#line 2354
                            us_0 = vv_2;

#line 2354
                        }

#line 2354
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2354
                        float3 _S596 = float3(cosi_6) ;
                        float3 _S597 = cd_3 / _S596;

#line 2355
                        float3 _S598 = cs_4 / _S596;

#line 2355
                        if(_S585)
                        {

#line 2355
                            _S376 = 0.0f;

#line 2355
                        }
                        else
                        {

#line 2355
                            _S376 = 1.0f;

#line 2355
                        }

#line 2355
                        if(_S585)
                        {

#line 2355
                            _S377 = 0.0f;

#line 2355
                        }
                        else
                        {

#line 2355
                            _S377 = cosi_6;

#line 2355
                        }

#line 2355
                        addSlot_0(pixel_10, 3U, _S597, _S598, wi_10, _S376, _S377, kernelContext_50);
                        if(_S586)
                        {

#line 2356
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_50->emitters_0[_S582]), _S595, kernelContext_50);

#line 2356
                        }

#line 2350
                    }

#line 2337
                }

#line 2333
            }

#line 2311
        }

#line 2363
        if(chooseEnv_0)
        {

            if(depth_4 < 2U)
            {

#line 2366
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2366
            }
            else
            {

#line 2367
                float _S599 = Rng_next_0(&rng_6);

#line 2367
                float _S600 = Rng_next_0(&rng_6);

#line 2367
                qLobe_0 = float2(_S599, _S600);

#line 2366
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2373
            float3 _S601 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_50);

            float cosi_7 = dot(n_16, _S601);
            if(pdfE_0 > 0.0f)
            {

#line 2376
                suits_0 = cosi_7 > 0.0f;

#line 2376
            }
            else
            {

#line 2376
                suits_0 = false;

#line 2376
            }

#line 2376
            if(suits_0)
            {

#line 2376
                bool _S602 = occluded_0(p_14, _S601, 1.00000001504746622e+30f, kernelContext_50);


                if(alive_0)
                {

#line 2379
                    track_0 = _S390;

#line 2379
                }
                else
                {

#line 2379
                    track_0 = false;

#line 2379
                }
                bool _S603 = !_S602;

#line 2380
                if(_S603)
                {

#line 2380
                    _S561 = true;

#line 2380
                }
                else
                {

#line 2380
                    _S561 = track_0;

#line 2380
                }

#line 2380
                if(_S561)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S601, T_2), dot(_S601, B_2), cosi_7);

#line 2383
                    thread Surface_0 _S604 = surf_3;

#line 2383
                    float _S605 = reflectivePdf_0(&_S604, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2385
                        vv_0 = 1.0f;

#line 2385
                    }
                    else
                    {

#line 2385
                        float _S606 = pl_3 * pl_3;

#line 2385
                        vv_0 = _S606 / (_S606 + _S605 * _S605);

#line 2385
                    }

#line 2385
                    thread Surface_0 _S607 = surf_3;

#line 2385
                    Lobes_0 _S608 = evalLobes_0(&_S607, woL_8, wiL_9, kernelContext_50);
                    thread Lobes_0 l_6 = _S608;
                    float3 _S609 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2387
                    (&l_6)->diffuse_0 = _S609;

#line 2387
                    float3 _S610 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S609 * leE_0 / _S610 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S610 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S603)
                    {

#line 2390
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_50);

#line 2390
                    }

                    if(track_0)
                    {
                        float3 _S611 = cd_4 + cs_5;

#line 2394
                        float vv_3 = lum_0(_S611);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S602)
                        {

#line 2396
                            us_0 = 0.0f;

#line 2396
                        }
                        else
                        {

#line 2396
                            us_0 = vv_3;

#line 2396
                        }

#line 2396
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_50->params_0[int(41)] == 0U)
                        {

#line 2397
                            float3 _S612 = float3(cosi_7) ;
                            float3 _S613 = cd_4 / _S612;

#line 2398
                            float3 _S614 = cs_5 / _S612;

#line 2398
                            if(_S602)
                            {

#line 2398
                                _S376 = 0.0f;

#line 2398
                            }
                            else
                            {

#line 2398
                                _S376 = 1.0f;

#line 2398
                            }

#line 2398
                            if(_S602)
                            {

#line 2398
                                _S377 = 0.0f;

#line 2398
                            }
                            else
                            {

#line 2398
                                _S377 = cosi_7;

#line 2398
                            }

#line 2398
                            addSlot_0(pixel_10, 3U, _S613, _S614, _S601, _S376, _S377, kernelContext_50);

#line 2397
                        }

                        if(_S603)
                        {

#line 2399
                            addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, _S611, kernelContext_50);

#line 2399
                        }

#line 2392
                    }

#line 2380
                }

#line 2376
            }

#line 2363
        }

#line 2406
        if(nrcCut_0)
        {

            float3 _S615 = thr_4 * albedo_5 * float3((1.0f - fSel_2)) ;

#line 2409
            float3 _S616 = nrcQuery_0(p_14, n_16, kernelContext_50);

#line 2409
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S615 * _S616, kernelContext_50);

#line 2409
            lambda_1 = lambda_2;

#line 2409
            alive_0 = false;

#line 2409
            thr_1 = thr_4;

            break;
        }



        bool _S617 = depth_4 < 2U;
        if(_S617)
        {

#line 2417
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 2417
        }
        else
        {

#line 2418
            float _S618 = Rng_next_0(&rng_6);

#line 2418
            float _S619 = Rng_next_0(&rng_6);

#line 2418
            qLobe_0 = float2(_S618, _S619);

#line 2417
        }

        float lobe_0 = qLobe_0.x;

#line 2419
        float2 qBsdf_0;

        if(_S617)
        {

#line 2421
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 2421
        }
        else
        {

#line 2422
            float _S620 = Rng_next_0(&rng_6);

#line 2422
            float _S621 = Rng_next_0(&rng_6);

#line 2422
            qBsdf_0 = float2(_S620, _S621);

#line 2421
        }

        float u1_5 = qBsdf_0.x;
        float u2_5 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2433
        if(sssCompiled_0)
        {

#line 2433
            suits_0 = pSssBranch_0 > 0.0f;

#line 2433
        }
        else
        {

#line 2433
            suits_0 = false;

#line 2433
        }

#line 2433
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S622 = pBase_0 * (1.0f - metallic_2);

#line 2441
            float pTrans_0 = _S622 * transmission_3;
            float pSpec_0 = _S622 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_9 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_0 = dot(woL_8, h_9);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_9 - woL_8;
                float _S623 = wiL_10.z;
                float3 _S624 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S623, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2450
                ok_0 = _S623 > 0.0f;

#line 2450
                lobeCls_0 = 1U;

#line 2450
                track_0 = false;

#line 2450
                wi_6 = wiL_10;

#line 2450
                li_0 = _S624;

#line 2444
            }
            else
            {

#line 2452
                float _S625 = pCoat_0 + pSheen_0;

#line 2452
                if(uLobe_0 < _S625)
                {
                    float3 wiL_11 = cosineLocal_0(u1_5, u2_5);

                    float _S626 = wiL_11.z;

#line 2456
                    float3 _S627 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S626, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S626 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2456
                    ok_0 = true;

#line 2456
                    lobeCls_0 = 1U;

#line 2456
                    track_0 = false;

#line 2456
                    wi_6 = wiL_11;

#line 2456
                    li_0 = _S627;

#line 2452
                }
                else
                {



                    float _S628 = _S625 + pMetal_0;

#line 2458
                    if(uLobe_0 < _S628)
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S489, u1_5, u2_5);
                        float woh_1 = dot(woL_8, h_10);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_10 - woL_8;
                        bool _S629 = (wiL_12.z) > 0.0f;
                        float3 _S630 = schlick_0(albedo_5, woh_1);

#line 2464
                        float _S631 = woL_8.z;

#line 2464
                        thread Surface_0 _S632 = surf_3;

#line 2464
                        float3 _S633 = multiscatterFactor_0(&_S632, _S631, kernelContext_50);

#line 2464
                        float3 _S634 = _S630 * _S633 * float3(G1Aniso_0(wiL_12, alphaX_1, _S489))  * float3(coatBaseScale_0) ;

#line 2464
                        ok_0 = _S629;

#line 2464
                        lobeCls_0 = 1U;

#line 2464
                        track_0 = false;

#line 2464
                        wi_6 = wiL_12;

#line 2464
                        li_0 = _S634;

#line 2458
                    }
                    else
                    {

#line 2466
                        float _S635 = _S628 + pTrans_0;

#line 2466
                        if(uLobe_0 < _S635)
                        {
                            float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S489, u1_5, u2_5);
                            float woh_2 = dot(woL_8, h_11);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_11 - woL_8;

                                float3 _S636 = float3((G1Aniso_0(wiL_13, alphaX_1, _S489) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2474
                                ok_0 = (wiL_13.z) > 0.0f;

#line 2474
                                lobeCls_0 = 1U;

#line 2474
                                track_0 = false;

#line 2474
                                wi_6 = wiL_13;

#line 2474
                                li_0 = _S636;

#line 2470
                            }
                            else
                            {

#line 2478
                                float r_9 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_9 * r_9 * (1.0f - woh_2 * woh_2);

#line 2479
                                float3 _S637 = float3(r_9) ;
                                float3 wiL_14 = - woL_8 * _S637 + float3((r_9 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_11;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2481
                                    _S561 = k_7 > 0.0f;

#line 2481
                                }
                                else
                                {

#line 2481
                                    _S561 = false;

#line 2481
                                }


                                float3 _S638 = albedo_5 * float3(G1Aniso_0(wiL_14, alphaX_1, _S489))  * _S637 * _S637 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2484
                                ok_0 = _S561;

#line 2484
                                lobeCls_0 = 2U;

#line 2484
                                track_0 = true;

#line 2484
                                wi_6 = wiL_14;

#line 2484
                                li_0 = _S638;

#line 2470
                            }

#line 2466
                        }
                        else
                        {

#line 2487
                            if(uLobe_0 < (_S635 + pSpec_0))
                            {
                                float3 h_12 = sampleVndfAniso_0(woL_8, alphaX_1, _S489, u1_5, u2_5);
                                float woh_3 = dot(woL_8, h_12);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_12 - woL_8;

                                float3 _S639 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S489) * coatBaseScale_0)) ;

#line 2493
                                ok_0 = (wiL_15.z) > 0.0f;

#line 2493
                                lobeCls_0 = 1U;

#line 2493
                                wi_6 = wiL_15;

#line 2493
                                li_0 = _S639;

#line 2487
                            }
                            else
                            {

#line 2497
                                float3 _S640 = cosineLocal_0(u1_5, u2_5);
                                float3 _S641 = albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2498
                                ok_0 = true;

#line 2498
                                lobeCls_0 = 0U;

#line 2498
                                wi_6 = _S640;

#line 2498
                                li_0 = _S641;

#line 2487
                            }

#line 2487
                            track_0 = false;

#line 2466
                        }

#line 2458
                    }

#line 2452
                }

#line 2444
            }

#line 2433
        }
        else
        {

#line 2504
            if(_S617)
            {

#line 2504
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2504
                    _S561 = true;

#line 2504
                }
                else
                {

#line 2504
                    _S561 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2504
                }

#line 2504
            }
            else
            {

#line 2504
                _S561 = false;

#line 2504
            }

#line 2504
            float2 qLayer_0;
            if(_S561)
            {

#line 2505
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

#line 2505
            }
            else
            {

#line 2505
                qLayer_0 = float2(1.0f, 1.0f);

#line 2505
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2507
                if(_S617)
                {

#line 2507
                    vv_0 = qLayer_0.x;

#line 2507
                }
                else
                {

#line 2507
                    float _S642 = Rng_next_0(&rng_6);

#line 2507
                    vv_0 = _S642;

#line 2507
                }

#line 2507
            }
            else
            {

#line 2507
                vv_0 = 1.0f;

#line 2507
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2508
                if(_S617)
                {

#line 2508
                    us_0 = qLayer_0.y;

#line 2508
                }
                else
                {

#line 2508
                    float _S643 = Rng_next_0(&rng_6);

#line 2508
                    us_0 = _S643;

#line 2508
                }

#line 2508
            }
            else
            {

#line 2508
                us_0 = 1.0f;

#line 2508
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_4 = dot(woL_8, h_13);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_13 - woL_8;
                float _S644 = wiL_16.z;
                float3 _S645 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S644, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2515
                ok_0 = _S644 > 0.0f;

#line 2515
                lobeCls_0 = 1U;

#line 2515
                track_0 = false;

#line 2515
                wi_6 = wiL_16;

#line 2515
                li_0 = _S645;

#line 2509
            }
            else
            {

#line 2517
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_5, u2_5);

                    float _S646 = wiL_17.z;

#line 2522
                    float3 _S647 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S646, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S646 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2522
                    ok_0 = true;

#line 2522
                    lobeCls_0 = 1U;

#line 2522
                    track_0 = false;

#line 2522
                    wi_6 = wiL_17;

#line 2522
                    li_0 = _S647;

#line 2517
                }
                else
                {

#line 2524
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S489, u1_5, u2_5);
                        float woh_5 = dot(woL_8, h_14);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_14 - woL_8;
                        bool _S648 = (wiL_18.z) > 0.0f;
                        float3 _S649 = schlick_0(albedo_5, woh_5);

#line 2530
                        float _S650 = woL_8.z;

#line 2530
                        thread Surface_0 _S651 = surf_3;

#line 2530
                        float3 _S652 = multiscatterFactor_0(&_S651, _S650, kernelContext_50);

#line 2530
                        float3 _S653 = _S649 * _S652 * float3(G1Aniso_0(wiL_18, alphaX_1, _S489))  * float3(coatBaseScale_0) ;

#line 2530
                        ok_0 = _S648;

#line 2530
                        lobeCls_0 = 1U;

#line 2530
                        track_0 = false;

#line 2530
                        wi_6 = wiL_18;

#line 2530
                        li_0 = _S653;

#line 2524
                    }
                    else
                    {

#line 2532
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S489, u1_5, u2_5);
                            float woh_6 = dot(woL_8, h_15);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_15 - woL_8;

                                float3 _S654 = float3((G1Aniso_0(wiL_19, alphaX_1, _S489) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2540
                                ok_0 = (wiL_19.z) > 0.0f;

#line 2540
                                lobeCls_0 = 1U;

#line 2540
                                track_0 = false;

#line 2540
                                wi_6 = wiL_19;

#line 2540
                                li_0 = _S654;

#line 2536
                            }
                            else
                            {

#line 2544
                                float r_10 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_10 * r_10 * (1.0f - woh_6 * woh_6);

#line 2545
                                float3 _S655 = float3(r_10) ;
                                float3 wiL_20 = - woL_8 * _S655 + float3((r_10 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_15;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2547
                                    ok_0 = k_8 > 0.0f;

#line 2547
                                }
                                else
                                {

#line 2547
                                    ok_0 = false;

#line 2547
                                }



                                float3 _S656 = albedo_5 * float3(G1Aniso_0(wiL_20, alphaX_1, _S489))  * _S655 * _S655 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2551
                                lobeCls_0 = 2U;

#line 2551
                                track_0 = true;

#line 2551
                                wi_6 = wiL_20;

#line 2551
                                li_0 = _S656;

#line 2536
                            }

#line 2532
                        }
                        else
                        {

#line 2554
                            if(u3_1 < fSel_2)
                            {
                                float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S489, u1_5, u2_5);
                                float woh_7 = dot(woL_8, h_16);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_16 - woL_8;

                                float3 _S657 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S489) * coatBaseScale_0)) ;

#line 2560
                                ok_0 = (wiL_21.z) > 0.0f;

#line 2560
                                lobeCls_0 = 1U;

#line 2560
                                wi_6 = wiL_21;

#line 2560
                                li_0 = _S657;

#line 2554
                            }
                            else
                            {

#line 2564
                                float3 _S658 = cosineLocal_0(u1_5, u2_5);
                                float3 _S659 = albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2565
                                ok_0 = true;

#line 2565
                                lobeCls_0 = 0U;

#line 2565
                                wi_6 = _S658;

#line 2565
                                li_0 = _S659;

#line 2554
                            }

#line 2554
                            track_0 = false;

#line 2532
                        }

#line 2524
                    }

#line 2517
                }

#line 2509
            }

#line 2433
        }

#line 2569
        if(!ok_0)
        {

#line 2569
            lambda_1 = lambda_2;

#line 2569
            alive_0 = false;

#line 2569
            thr_1 = thr_4;
            break;
        }

#line 2570
        uint cls_6;
        if(_S390)
        {

#line 2571
            cls_6 = lobeCls_0;

#line 2571
        }
        else
        {

#line 2571
            cls_6 = cls_5;

#line 2571
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2574
            vv_0 = 0.0f;

#line 2574
        }
        else
        {

#line 2574
            thread Surface_0 _S660 = surf_3;

#line 2574
            float _S661 = reflectivePdf_0(&_S660, woL_8, wi_6);

#line 2574
            vv_0 = _S661;

#line 2574
        }

#line 2574
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S553;

        float3 dir_5 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_16);

        float side_0 = dot(dir_5, ng_2);
        if(track_0)
        {

#line 2580
            _S561 = side_0 >= 0.0f;

#line 2580
        }
        else
        {

#line 2580
            _S561 = side_0 <= 0.0f;

#line 2580
        }

#line 2580
        if(_S561)
        {

#line 2580
            dir_4 = dir_5;

#line 2580
            cls_5 = cls_6;

#line 2580
            lambda_1 = lambda_2;

#line 2580
            alive_0 = false;

#line 2580
            thr_1 = thr_4;
            break;
        }

#line 2582
        if(side_0 > 0.0f)
        {

#line 2582
            li_1 = p_14;

#line 2582
        }
        else
        {

#line 2582
            li_1 = offsetRayT_0(hit_2, - ng_2, _S403);

#line 2582
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_50->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S662 = Rng_next_0(&rng_6);

#line 2588
            if(_S662 > pr_1)
            {

#line 2588
                org_4 = li_1;

#line 2588
                dir_4 = dir_5;

#line 2588
                cls_5 = cls_6;

#line 2588
                lambda_1 = lambda_2;

#line 2588
                alive_0 = false;

#line 2588
                thr_1 = thr_6;
                break;
            }

#line 2589
            thr_1 = thr_6 / float3(pr_1) ;

#line 2585
        }
        else
        {

#line 2585
            thr_1 = thr_6;

#line 2585
        }

#line 1655
        uint _S663 = once_0 + 1U;

#line 1655
        cls_5 = cls_6;

#line 1655
        dir_4 = dir_5;

#line 1655
        org_4 = li_1;

#line 1655
        lambda_1 = lambda_2;

#line 1655
        once_0 = _S663;

#line 1655
    }

#line 2593
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_4;
    st_2->dir_0 = dir_4;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->lambda_0 = lambda_1;
    if(depth_4 == 0U)
    {

#line 2599
        _S371 = st_2->gi_0;

#line 2599
    }
    else
    {

#line 2599
        _S371 = false;

#line 2599
    }

#line 2599
    if(_S371)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 2602
        k_6 = 0U;
        for(;;)
        {

#line 2603
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2603
                break;
            }
            *(kernelContext_50->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_50->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2603
            k_6 = k_6 + 1U;

#line 2603
        }

#line 2608
        *(kernelContext_50->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2599
    }

#line 2610
    return alive_0;
}


#line 2636
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_51)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_51->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_51->restir_0+so_3);
    float m_1 = *(kernelContext_51->restir_0+(so_3 + 1U)) + 1.0f;
    float _S664 = *(kernelContext_51->restir_0+(so_3 + 2U));
    float3 _S665 = float3(*(kernelContext_51->restir_0+(so_3 + 3U)), *(kernelContext_51->restir_0+(so_3 + 4U)), *(kernelContext_51->restir_0+(so_3 + 5U)));
    float3 _S666 = float3(*(kernelContext_51->restir_0+(so_3 + 6U)), *(kernelContext_51->restir_0+(so_3 + 7U)), *(kernelContext_51->restir_0+(so_3 + 8U)));
    float3 _S667 = float3(*(kernelContext_51->restir_0+(so_3 + 9U)), *(kernelContext_51->restir_0+(so_3 + 10U)), *(kernelContext_51->restir_0+(so_3 + 11U)));
    float3 _S668 = float3(*(kernelContext_51->restir_0+(so_3 + 12U)), *(kernelContext_51->restir_0+(so_3 + 13U)), *(kernelContext_51->restir_0+(so_3 + 14U)));
    float _S669 = *(kernelContext_51->restir_0+(so_3 + 15U));

#line 2647
    float _S670 = *(kernelContext_51->restir_0+(so_3 + 16U));

#line 2647
    float _S671 = *(kernelContext_51->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_51->restir_0+(so_3 + 18U)), *(kernelContext_51->restir_0+(so_3 + 19U)), *(kernelContext_51->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_51->restir_0+(so_3 + 21U));

#line 2649
    bool own_0;
    if((as_type<uint>((*(kernelContext_51->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2650
        own_0 = qPrev_1 > 0.0f;

#line 2650
    }
    else
    {

#line 2650
        own_0 = false;

#line 2650
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2651
    float pSel_2;

#line 2651
    float wsum_6;

#line 2651
    float W_1;

#line 2651
    float3 lSel_2;

#line 2651
    float3 cSel_2;

#line 2651
    float3 xSel_2;

#line 2651
    float3 nSel_2;

#line 2651
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_11;
            (&r_11)->state_0 = pcg_0(pixel_11 ^ (pcg_0(kernelContext_51->params_0[int(6)] * 2246822507U + 4660U + kernelContext_51->params_0[int(43)] * 1759714724U)));
            float _S672 = Rng_next_0(&r_11);

#line 2663
            if((_S672 * wsum_7) < wOwn_0)
            {


                float3 _S673 = float3(*(kernelContext_51->restir_0+(co_3 + 16U)), *(kernelContext_51->restir_0+(co_3 + 17U)), *(kernelContext_51->restir_0+(co_3 + 18U)));
                float3 _S674 = float3(*(kernelContext_51->restir_0+(co_3 + 19U)), *(kernelContext_51->restir_0+(co_3 + 20U)), *(kernelContext_51->restir_0+(co_3 + 21U)));
                if(_S669 > 9.9999997473787516e-05f)
                {

#line 2669
                    pSel_2 = giTotal_0.x / _S669;

#line 2669
                }
                else
                {

#line 2669
                    pSel_2 = 0.0f;

#line 2669
                }

#line 2669
                if(_S670 > 9.9999997473787516e-05f)
                {

#line 2669
                    wsum_6 = giTotal_0.y / _S670;

#line 2669
                }
                else
                {

#line 2669
                    wsum_6 = 0.0f;

#line 2669
                }

#line 2669
                if(_S671 > 9.9999997473787516e-05f)
                {

#line 2669
                    W_1 = giTotal_0.z / _S671;

#line 2669
                }
                else
                {

#line 2669
                    W_1 = 0.0f;

#line 2669
                }

#line 2669
                float3 _S675 = float3(pSel_2, wsum_6, W_1);

#line 2669
                pSel_2 = pOwn_0;

#line 2669
                lSel_2 = _S675;

#line 2669
                cSel_2 = cOwn_0;

#line 2669
                xSel_2 = _S673;

#line 2669
                nSel_2 = _S674;

#line 2663
            }
            else
            {

#line 2663
                pSel_2 = _S664;

#line 2663
                lSel_2 = _S668;

#line 2663
                cSel_2 = _S665;

#line 2663
                xSel_2 = _S666;

#line 2663
                nSel_2 = _S667;

#line 2663
            }

#line 2663
            wsum_6 = wsum_7;

#line 2657
        }
        else
        {

#line 2657
            pSel_2 = _S664;

#line 2657
            lSel_2 = _S668;

#line 2657
            cSel_2 = _S665;

#line 2657
            xSel_2 = _S666;

#line 2657
            nSel_2 = _S667;

#line 2657
            wsum_6 = wsum_5;

#line 2657
        }

#line 2657
        result_0 = d0_0;

#line 2653
    }
    else
    {

#line 2674
        float3 result_1 = d0_0 + giTotal_0;

#line 2674
        pSel_2 = _S664;

#line 2674
        lSel_2 = _S668;

#line 2674
        cSel_2 = _S665;

#line 2674
        xSel_2 = _S666;

#line 2674
        nSel_2 = _S667;

#line 2674
        wsum_6 = wsum_5;

#line 2674
        result_0 = result_1;

#line 2653
    }

#line 2679
    if(pSel_2 > 0.0f)
    {

#line 2679
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2679
    }
    else
    {

#line 2679
        W_1 = 0.0f;

#line 2679
    }
    if(!isfinite(W_1))
    {

#line 2680
        own_0 = true;

#line 2680
    }
    else
    {

#line 2680
        own_0 = W_1 < 0.0f;

#line 2680
    }

#line 2680
    if(own_0)
    {

#line 2680
        own_0 = true;

#line 2680
    }
    else
    {

#line 2680
        own_0 = any(isnan(lSel_2));

#line 2680
    }

#line 2680
    if(own_0)
    {

#line 2680
        own_0 = true;

#line 2680
    }
    else
    {

#line 2680
        own_0 = any(isinf(lSel_2));

#line 2680
    }

#line 2680
    if(own_0)
    {


        float3 _S676 = float3(0.0f) ;

#line 2684
        W_1 = 0.0f;

#line 2684
        lSel_2 = _S676;

#line 2684
        pSel_2 = 0.0f;

#line 2680
    }

#line 2686
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2686
    uint k_9 = 0U;
    for(;;)
    {

#line 2687
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2687
            break;
        }
        *(kernelContext_51->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_51->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_51->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2687
        k_9 = k_9 + 1U;

#line 2687
    }

#line 2693
    *(kernelContext_51->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_51->restir_0+(co_3 + 26U)) = m_1;
    float device* _S677 = kernelContext_51->restir_0+(co_3 + 27U);

#line 2695
    if(pSel_2 > 0.0f)
    {

#line 2695
        k_9 = 1U;

#line 2695
    }
    else
    {

#line 2695
        k_9 = 0U;

#line 2695
    }

#line 2695
    *_S677 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_52)
{

#line 2701
    Parts_0 _S678 = st_3->parts_0;

#line 2701
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2704
        visLit_1 = st_3->visLit_0;

#line 2704
    }
    else
    {

#line 2704
        visLit_1 = 0.0f;

#line 2704
    }

#line 2704
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2705
        visTotal_1 = st_3->visTotal_0;

#line 2705
    }
    else
    {

#line 2705
        visTotal_1 = 0.0f;

#line 2705
    }

#line 2705
    float3 _S679 = (&st_3->parts_0)->total_0;

#line 2705
    bool _S680;

    if(restirCompiled_0)
    {

#line 2707
        _S680 = st_3->gi_0;

#line 2707
    }
    else
    {

#line 2707
        _S680 = false;

#line 2707
    }

#line 2707
    float3 radiance_0;

#line 2707
    if(_S680)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 2712
            *(kernelContext_52->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 2711
        }

#line 2711
        float3 _S681 = giFinish_0(_S679, pixel_12, kernelContext_52);

#line 2711
        radiance_0 = _S681;

#line 2707
    }
    else
    {

#line 2707
        radiance_0 = _S679;

#line 2707
    }

#line 2715
    if(any(isnan(radiance_0)))
    {

#line 2715
        _S680 = true;

#line 2715
    }
    else
    {

#line 2715
        _S680 = any(isinf(radiance_0));

#line 2715
    }

#line 2715
    Parts_0 parts_1;

#line 2715
    if(_S680)
    {
        float3 _S682 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2718
            (&parts_1)->total_0 = _S682;

#line 2718
            (&parts_1)->directDiffuse_0 = _S682;

#line 2718
            (&parts_1)->indirectDiffuse_0 = _S682;

#line 2718
            (&parts_1)->specular_0 = _S682;

#line 2718
            (&parts_1)->transmission_0 = _S682;

#line 2718
            (&parts_1)->emission_0 = _S682;

#line 2718
            visLit_1 = 0.0f;

#line 2718
            visTotal_1 = 0.0f;

#line 2718
        }
        else
        {

#line 2718
            parts_1 = _S678;

#line 2718
        }

#line 2718
        radiance_0 = _S682;

#line 2715
    }
    else
    {

#line 2715
        parts_1 = _S678;

#line 2715
    }

#line 2726
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_52->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S683 = 3U * pixel_12;

#line 2730
        float device* _S684 = kernelContext_52->pixelStats_0+_S683;

#line 2730
        *_S684 = *_S684 + 1.0f;
        float device* _S685 = kernelContext_52->pixelStats_0+(_S683 + 1U);

#line 2731
        *_S685 = *_S685 + l_7;
        float device* _S686 = kernelContext_52->pixelStats_0+(_S683 + 2U);

#line 2732
        *_S686 = *_S686 + l_7 * l_7;

#line 2727
    }

#line 2735
    if(lightingCompiled_0)
    {

#line 2735
        _S680 = kernelContext_52->params_0[int(28)] != 0U;

#line 2735
    }
    else
    {

#line 2735
        _S680 = false;

#line 2735
    }

#line 2735
    if(_S680)
    {
        uint lo_1 = 89U * pixel_12;

#line 2703
        Parts_0 _S687 = parts_1;

#line 2738
        float3 _S688 = float3(0.0f) ;

#line 2738
        if(any((parts_1.directDiffuse_0) != _S688))
        {
            float device* _S689 = kernelContext_52->lighting_0+lo_1;

#line 2740
            *_S689 = *_S689 + _S687.directDiffuse_0.x;
            float device* _S690 = kernelContext_52->lighting_0+(lo_1 + 1U);

#line 2741
            *_S690 = *_S690 + _S687.directDiffuse_0.y;
            float device* _S691 = kernelContext_52->lighting_0+(lo_1 + 2U);

#line 2742
            *_S691 = *_S691 + _S687.directDiffuse_0.z;

#line 2738
        }

#line 2703
        Parts_0 _S692 = parts_1;

#line 2744
        if(any((parts_1.indirectDiffuse_0) != _S688))
        {
            float device* _S693 = kernelContext_52->lighting_0+(lo_1 + 3U);

#line 2746
            *_S693 = *_S693 + _S692.indirectDiffuse_0.x;
            float device* _S694 = kernelContext_52->lighting_0+(lo_1 + 4U);

#line 2747
            *_S694 = *_S694 + _S692.indirectDiffuse_0.y;
            float device* _S695 = kernelContext_52->lighting_0+(lo_1 + 5U);

#line 2748
            *_S695 = *_S695 + _S692.indirectDiffuse_0.z;

#line 2744
        }

#line 2703
        Parts_0 _S696 = parts_1;

#line 2750
        if(any((parts_1.specular_0) != _S688))
        {
            float device* _S697 = kernelContext_52->lighting_0+(lo_1 + 6U);

#line 2752
            *_S697 = *_S697 + _S696.specular_0.x;
            float device* _S698 = kernelContext_52->lighting_0+(lo_1 + 7U);

#line 2753
            *_S698 = *_S698 + _S696.specular_0.y;
            float device* _S699 = kernelContext_52->lighting_0+(lo_1 + 8U);

#line 2754
            *_S699 = *_S699 + _S696.specular_0.z;

#line 2750
        }

#line 2703
        Parts_0 _S700 = parts_1;

#line 2756
        if(any((parts_1.transmission_0) != _S688))
        {
            float device* _S701 = kernelContext_52->lighting_0+(lo_1 + 9U);

#line 2758
            *_S701 = *_S701 + _S700.transmission_0.x;
            float device* _S702 = kernelContext_52->lighting_0+(lo_1 + 10U);

#line 2759
            *_S702 = *_S702 + _S700.transmission_0.y;
            float device* _S703 = kernelContext_52->lighting_0+(lo_1 + 11U);

#line 2760
            *_S703 = *_S703 + _S700.transmission_0.z;

#line 2756
        }

#line 2703
        Parts_0 _S704 = parts_1;

#line 2762
        if(any((parts_1.emission_0) != _S688))
        {
            float device* _S705 = kernelContext_52->lighting_0+(lo_1 + 12U);

#line 2764
            *_S705 = *_S705 + _S704.emission_0.x;
            float device* _S706 = kernelContext_52->lighting_0+(lo_1 + 13U);

#line 2765
            *_S706 = *_S706 + _S704.emission_0.y;
            float device* _S707 = kernelContext_52->lighting_0+(lo_1 + 14U);

#line 2766
            *_S707 = *_S707 + _S704.emission_0.z;

#line 2762
        }

#line 2768
        if(visLit_1 != 0.0f)
        {

#line 2769
            float device* _S708 = kernelContext_52->lighting_0+(lo_1 + 15U);

#line 2769
            *_S708 = *_S708 + visLit_1;

#line 2768
        }

        if(visTotal_1 != 0.0f)
        {

#line 2771
            float device* _S709 = kernelContext_52->lighting_0+(lo_1 + 16U);

#line 2771
            *_S709 = *_S709 + visTotal_1;

#line 2770
        }

#line 2735
    }

#line 2773
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]])
{

#line 9
    thread KernelContext_0 kernelContext_53;

#line 9
    (&kernelContext_53)->params_0 = params_1;

#line 9
    (&kernelContext_53)->accum_0 = accum_1;

#line 9
    (&kernelContext_53)->pixelStats_0 = pixelStats_1;

#line 9
    (&kernelContext_53)->scene_0 = scene_1;

#line 9
    (&kernelContext_53)->restir_0 = restir_2;

#line 9
    (&kernelContext_53)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_53)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_53)->instances_0 = instances_1;

#line 9
    (&kernelContext_53)->indices_0 = indices_1;

#line 9
    (&kernelContext_53)->positions_0 = positions_1;

#line 9
    (&kernelContext_53)->materials_0 = materials_1;

#line 9
    (&kernelContext_53)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_53)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_53)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_53)->lights_0 = lights_1;

#line 9
    (&kernelContext_53)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_53)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_53)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_53)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_53)->envCond_0 = envCond_1;

    uint _S710 = tid_0.x;

#line 11
    bool ran_0;

#line 11
    if(_S710 >= params_1[int(0)])
    {

#line 11
        ran_0 = true;

#line 11
    }
    else
    {

#line 11
        ran_0 = (tid_0.y) >= ((&kernelContext_53)->params_0)[int(1)];

#line 11
    }

#line 11
    if(ran_0)
    {

#line 12
        return;
    }

#line 13
    uint _S711 = tid_0.y;

#line 13
    uint pixel_13 = _S711 * (&kernelContext_53)->params_0[int(0)] + _S710;
    uint o_8 = 3U * pixel_13;
    uint _S712 = o_8 + 1U;

#line 15
    uint _S713 = o_8 + 2U;

#line 15
    thread float3 accRad_1 = float3(*((&kernelContext_53)->accum_0+o_8), *((&kernelContext_53)->accum_0+_S712), *((&kernelContext_53)->accum_0+_S713));

#line 15
    ran_0 = false;

#line 15
    uint k_10 = 0U;

    for(;;)
    {

#line 17
        if(k_10 < ((&kernelContext_53)->params_0)[int(35)])
        {
        }
        else
        {

#line 17
            break;
        }

#line 17
        bool _S714;

        if((&kernelContext_53)->params_0[int(32)] != 0U)
        {

#line 19
            bool _S715 = pixelActive_0(pixel_13, &kernelContext_53);

#line 19
            _S714 = !_S715;

#line 19
        }
        else
        {

#line 19
            _S714 = false;

#line 19
        }

#line 19
        if(_S714)
        {

#line 20
            break;
        }

#line 21
        uint sampleIdx_2 = (&kernelContext_53)->params_0[int(6)] + k_10;

#line 21
        PathState_0 _S716 = generatePathFor_0(_S710, _S711, sampleIdx_2, &kernelContext_53);
        thread PathState_0 st_4 = _S716;

#line 22
        uint depth_5 = 0U;
        for(;;)
        {

#line 23
            if(depth_5 < ((&kernelContext_53)->params_0)[int(7)])
            {
            }
            else
            {

#line 23
                break;
            }

#line 23
            Hit_0 h_17;

            if(depth_5 == 0U)
            {

#line 25
                Hit_0 _S717 = tracePrimary_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_53);

#line 25
                h_17 = _S717;

#line 25
            }
            else
            {

#line 25
                Hit_0 _S718 = traceBounce_0((&st_4)->org_0, (&st_4)->dir_0, (&st_4)->cls_0, &kernelContext_53);

#line 25
                h_17 = _S718;

#line 25
            }

#line 25
            thread Hit_0 _S719 = h_17;

#line 25
            bool _S720 = shadePath_0(&st_4, &_S719, depth_5, pixel_13, sampleIdx_2, &kernelContext_53);
            if(!_S720)
            {

#line 27
                break;
            }

#line 23
            depth_5 = depth_5 + 1U;

#line 23
        }

#line 23
        thread PathState_0 _S721 = st_4;

#line 23
        finishPathInto_0(&_S721, pixel_13, &accRad_1, &kernelContext_53);

#line 17
        uint _S722 = k_10 + 1U;

#line 17
        ran_0 = true;

#line 17
        k_10 = _S722;

#line 17
    }

#line 32
    if(ran_0)
    {
        *((&kernelContext_53)->accum_0+o_8) = accRad_1.x;
        *((&kernelContext_53)->accum_0+_S712) = accRad_1.y;
        *((&kernelContext_53)->accum_0+_S713) = accRad_1.z;

#line 32
    }

#line 38
    return;
}

