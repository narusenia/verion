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


#line 2664
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 2664
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 2667
        return true;
    }

#line 2668
    uint _S2 = 3U * p_0;

#line 2668
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 2668
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2670
        return true;
    }

#line 2671
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2673
    float _S5 = pf_0(33U, kernelContext_1);

#line 2673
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


#line 860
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

#line 869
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


#line 668
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 829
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


#line 880
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 884
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 885
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 885
    }
    else
    {

#line 885
        fullW_0 = w_1;

#line 885
    }

#line 885
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 886
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 886
    }
    else
    {

#line 886
        fullH_0 = h_0;

#line 886
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 892
    float _S10 = pf_0(2U, kernelContext_2);

#line 892
    float _S11 = pf_0(105U, kernelContext_2);

#line 892
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 894
        float _S12 = pf_0(105U, kernelContext_2);

#line 894
        pixelAspect_0 = _S12;

#line 894
    }
    else
    {

#line 894
        pixelAspect_0 = 1.0f;

#line 894
    }
    float _S13 = float(fullW_0);

#line 895
    float _S14 = float(fullH_0);

#line 895
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 896
    float _S16 = pf_0(39U, kernelContext_2);

#line 896
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 897
    float _S18 = pf_0(40U, kernelContext_2);

#line 897
    float v_1 = (_S17 + _S18) * _S10;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 898
    float3 lens_0;
    if(isOrtho_0)
    {

#line 899
        lens_0 = float3(u_0, v_1, 0.0f);

#line 899
    }
    else
    {

#line 899
        lens_0 = float3(0.0f) ;

#line 899
    }

#line 899
    float _S19 = pf_0(3U, kernelContext_2);

#line 899
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 905
        float _S21 = pf_0(104U, kernelContext_2);

#line 905
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 906
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 910
            lens_0 = lens_1;

#line 910
            dc_0 = _S23;

#line 906
        }
        else
        {

#line 914
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 914
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 916
            lens_0 = lens_2;

#line 916
            dc_0 = _S26;

#line 906
        }

#line 902
    }
    else
    {

#line 921
        if(isOrtho_0)
        {

#line 921
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 921
        }
        else
        {

#line 921
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 921
        }

#line 902
    }

#line 923
    thread PathState_0 s_1;

#line 923
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 927
        float st_0 = _S28 * _S27;

#line 927
        float _S29 = pf_0(9U, kernelContext_2);

#line 927
        float _S30 = pf_0(13U, kernelContext_2);

#line 927
        float _S31 = pf_0(17U, kernelContext_2);

#line 934
        float3 _S32 = float3(_S29, _S30, _S31);

#line 934
        float _S33 = pf_0(87U, kernelContext_2);

#line 934
        float _S34 = pf_0(91U, kernelContext_2);

#line 934
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 933
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 933
        float _S37 = pf_0(10U, kernelContext_2);

#line 933
        float _S38 = pf_0(14U, kernelContext_2);

#line 933
        float _S39 = pf_0(18U, kernelContext_2);

#line 939
        float3 _S40 = float3(_S37, _S38, _S39);

#line 939
        float _S41 = pf_0(88U, kernelContext_2);

#line 939
        float _S42 = pf_0(92U, kernelContext_2);

#line 939
        float _S43 = pf_0(96U, kernelContext_2);

#line 938
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 938
        float _S44 = pf_0(11U, kernelContext_2);

#line 938
        float _S45 = pf_0(15U, kernelContext_2);

#line 938
        float _S46 = pf_0(19U, kernelContext_2);

#line 944
        float3 _S47 = float3(_S44, _S45, _S46);

#line 944
        float _S48 = pf_0(89U, kernelContext_2);

#line 944
        float _S49 = pf_0(93U, kernelContext_2);

#line 944
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 925
    }
    else
    {

#line 925
        uint r_1 = 0U;

#line 956
        for(;;)
        {

#line 956
            if(r_1 < 3U)
            {
            }
            else
            {

#line 956
                break;
            }
            uint _S51 = 4U * r_1;

#line 958
            uint _S52 = 8U + _S51;

#line 958
            uint _S53 = 9U + _S51;

#line 958
            uint _S54 = 10U + _S51;

#line 958
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

#line 956
            r_1 = r_1 + 1U;

#line 956
        }

#line 961
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 925
    }

#line 963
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

#line 975
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 975
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 975
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 975
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 975
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 975
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 849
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


#line 979 "shaders/include/pt_core.slang"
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

#line 988
        bool _S56 = ((&q_1)->next());

#line 988
        if(_S56)
        {
        }
        else
        {

#line 988
            break;
        }

#line 988
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 990
    bool _S58 = _S57 == 1U;

#line 990
    (&h_1)->hit_0 = _S58;

#line 990
    uint _S59;
    if(_S58)
    {

#line 991
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 991
        _S59 = _S60;

#line 991
    }
    else
    {

#line 991
        _S59 = 0U;

#line 991
    }

#line 991
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 992
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 992
        _S59 = _S61;

#line 992
    }
    else
    {

#line 992
        _S59 = 0U;

#line 992
    }

#line 992
    (&h_1)->prim_0 = _S59;

#line 992
    float _S62;
    if((&h_1)->hit_0)
    {

#line 993
        float _S63 = ((&q_1)->get_committed_distance());

#line 993
        _S62 = _S63;

#line 993
    }
    else
    {

#line 993
        _S62 = 0.0f;

#line 993
    }

#line 993
    (&h_1)->t_0 = _S62;

#line 993
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 994
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 994
        _S64 = _S65;

#line 994
    }
    else
    {

#line 994
        _S64 = float2(0.0f) ;

#line 994
    }

#line 994
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1015
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 1015
    float _S66 = pf_0(101U, kernelContext_4);

#line 1015
    float _S67 = pf_0(102U, kernelContext_4);

#line 1015
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1019
        _S68 = _S67 <= 0.0f;

#line 1019
    }
    else
    {

#line 1019
        _S68 = false;

#line 1019
    }

#line 1019
    if(_S68)
    {

#line 1019
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 1020
    float _S70 = pf_0(10U, kernelContext_4);

#line 1020
    float _S71 = pf_0(14U, kernelContext_4);

#line 1020
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1022
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1023
        tMin_1 = _S66 / _S73;

#line 1023
    }
    else
    {

#line 1023
        tMin_1 = 0.0f;

#line 1023
    }

#line 1023
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1024
        tMax_1 = _S67 / _S73;

#line 1024
    }
    else
    {

#line 1024
        tMax_1 = 1.00000001504746622e+30f;

#line 1024
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1028
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 1009
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 1009
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 1011
        rayMask_1 = 2U;

#line 1011
    }
    else
    {

#line 1011
        if(cls_1 == 1U)
        {

#line 1011
            rayMask_1 = 4U;

#line 1011
        }
        else
        {

#line 1011
            rayMask_1 = 8U;

#line 1011
        }

#line 1011
    }

#line 1011
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 69
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1256
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1256
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1644
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1647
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


#line 707
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_1)
{
    if(depth_1 == 0U)
    {

#line 710
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 709
    }
    else
    {

#line 711
        if(cls_2 == 0U)
        {

#line 712
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 711
        }
        else
        {

#line 713
            if(cls_2 == 1U)
            {

#line 714
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 713
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 713
            }

#line 711
        }

#line 709
    }

#line 717
    return;
}


#line 678
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_2, KernelContext_0 thread* kernelContext_8)
{

#line 678
    float3 _S80 = clampIndirect_0(depth_2, c_2, kernelContext_8);


    this_2->total_0 = this_2->total_0 + _S80;
    if(lightingCompiled_0)
    {

#line 683
        Parts_file_0(this_2, depth_2, cls_3, _S80);

#line 682
    }

    return;
}


#line 338
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_9)
{

#line 338
    bool _S81;

    if(any(isnan(rad_0)))
    {

#line 340
        _S81 = true;

#line 340
    }
    else
    {

#line 340
        _S81 = any(isinf(rad_0));

#line 340
    }

#line 340
    if(_S81)
    {

#line 341
        return;
    }

#line 342
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S82 = kernelContext_9->lighting_0+o_0;

#line 343
    *_S82 = *_S82 + rad_0.x;
    float device* _S83 = kernelContext_9->lighting_0+(o_0 + 1U);

#line 344
    *_S83 = *_S83 + rad_0.y;
    float device* _S84 = kernelContext_9->lighting_0+(o_0 + 2U);

#line 345
    *_S84 = *_S84 + rad_0.z;
    return;
}


#line 399
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 392
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_1 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_2);
    return float3(kernelContext_11->envPixels_0[o_1], kernelContext_11->envPixels_0[o_1 + 1U], kernelContext_11->envPixels_0[o_1 + 2U]);
}


#line 305
float lum_0(float3 c_3)
{

#line 305
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 443
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_3;

#line 445
    thread uint j_2;

#line 445
    envCoords_0(d_1, &i_3, &j_2, kernelContext_12);

#line 445
    float3 _S85 = envTexel_0(i_3, j_2, kernelContext_12);

    float _S86 = lum_0(_S85);

#line 447
    float _S87 = pf_0(26U, kernelContext_12);

#line 447
    return _S86 * _S87;
}


#line 418
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    uint w_3 = kernelContext_13->params_0[int(24)];
    uint h_3 = kernelContext_13->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S88 = h_3 - 1U;

#line 425
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S88));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S89 = int(w_3);

#line 430
    int _S90 = i0_0 % _S89;

#line 430
    int _S91 = (_S90 + _S89) % _S89;

#line 430
    uint x0_0 = uint(_S91);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S88)));
    uint _S92 = min(y0_0 + 1U, _S88);

#line 433
    float3 _S93 = envTexel_0(x0_0, y0_0, kernelContext_13);

#line 433
    float3 _S94 = envTexel_0(x1_0, y0_0, kernelContext_13);

#line 433
    float3 _S95 = envTexel_0(x0_0, _S92, kernelContext_13);

#line 433
    float3 _S96 = envTexel_0(x1_0, _S92, kernelContext_13);

#line 438
    float3 _S97 = float3(tx_0) ;

#line 438
    return mix(mix(_S93, _S94, _S97), mix(_S95, _S96, _S97), float3(ty_0) );
}


#line 409
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 411
    thread uint j_3;

#line 411
    envCoords_0(d_3, &i_4, &j_3, kernelContext_14);

#line 411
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


#line 474
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 743
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_18)
{
    uint _S100 = instIdx_0 * 16U;

#line 745
    uint mi_0 = kernelContext_18->instances_0[_S100 + 2U] * 48U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 747
    bool _S101;
    if(tex_1 > 0U)
    {

#line 748
        _S101 = op_0 > 0.0f;

#line 748
    }
    else
    {

#line 748
        _S101 = false;

#line 748
    }

#line 748
    float op_1;

#line 748
    if(_S101)
    {
        uint tri_0 = kernelContext_18->instances_0[_S100 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_18->instances_0[_S100];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S102 = tri_0 + 1U;
        uint _S103 = tri_0 + 2U;

#line 754
        float3 _S104 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S102] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S102] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S103] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S103] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 754
        op_1 = op_0 * _S104.x;

#line 748
    }
    else
    {

#line 748
        op_1 = op_0;

#line 748
    }

#line 757
    return op_1;
}


#line 66
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 762
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_19)
{
    bool _S105 = kernelContext_19->params_0[int(81)] == 0U;

#line 764
    uint layer_0 = 0U;

#line 764
    float3 _S106 = o_2;

#line 764
    float _S107 = tmax_0;
    for(;;)
    {

#line 765
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 765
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

#line 774
            bool _S108 = ((&q_2)->next());

#line 774
            if(_S108)
            {
            }
            else
            {

#line 774
                break;
            }

#line 774
        }
        uint _S109 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 775
        if(_S109 != 1U)
        {

#line 776
            return false;
        }

#line 777
        if(_S105)
        {

#line 778
            return true;
        }

#line 779
        uint _S110 = ((&q_2)->get_committed_instance_id());

#line 779
        uint _S111 = ((&q_2)->get_committed_primitive_id());

#line 779
        float2 _S112 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 779
        float _S113 = opacityAt_0(_S110, _S111, _S112, kernelContext_19);
        if(_S113 >= 1.0f)
        {

#line 781
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S106.x))) * 73856093U) ^ ((as_type<uint>((_S106.y))) * 19349663U)) ^ ((as_type<uint>((_S106.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S113)
        {

#line 790
            return true;
        }

#line 791
        float _S114 = ((&q_2)->get_committed_distance());

#line 791
        float adv_0 = _S114 + 9.9999997473787516e-05f;
        float3 _S115 = _S106 + d_4 * float3(adv_0) ;
        float _S116 = _S107 - adv_0;
        if(_S116 <= 0.0f)
        {

#line 795
            return false;
        }

#line 765
        layer_0 = layer_0 + 1U;

#line 765
        _S106 = _S115;

#line 765
        _S107 = _S116;

#line 765
    }

#line 797
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_2, float3 ng_0, float rayT_0)
{

    return p_2 + ng_0 * float3(max(max(max(abs(p_2.x), abs(p_2.y)), max(abs(p_2.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1257 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1257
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


#line 319 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_21)
{

#line 319
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 20U + 5888U + 2U * inst_1 + 1U];
}


#line 318
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_22)
{

#line 318
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 20U + 5888U + 2U * inst_2];
}


uint emitterLightGroup_0(float packed_0)
{

#line 322
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 323
float emitterSpreadCos_0(float packed_1)
{

#line 323
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 330
        return 1.0f;
    }

#line 331
    if(cosOut_0 <= cosHalf_0)
    {

#line 332
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 806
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


#line 274
void basis_0(float3 n_3, float3 thread* t_1, float3 thread* b_0)
{

#line 274
    float3 a_1;

    if((abs(n_3.x)) > 0.89999997615814209f)
    {

#line 276
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 276
    }
    else
    {

#line 276
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 276
    }
    float3 _S125 = normalize(cross(n_3, a_1));

#line 277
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


#line 316
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_23)
{

#line 316
    return (as_type<float>((kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 20U + i_5])));
}


#line 517
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_24)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S128 = min(uint(x_1), 30U);
    uint _S129 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S128);
    float fy_1 = y_0 - float(_S129);
    uint _S130 = _S129 * 32U + _S128;

#line 525
    float _S131 = albedoAt_0(_S130, kernelContext_24);

#line 525
    float _S132 = albedoAt_0(_S130 + 1U, kernelContext_24);

#line 525
    float a_2 = mix(_S131, _S132, fx_1);
    uint _S133 = (_S129 + 1U) * 32U + _S128;

#line 526
    float _S134 = albedoAt_0(_S133, kernelContext_24);

#line 526
    float _S135 = albedoAt_0(_S133 + 1U, kernelContext_24);
    return mix(a_2, mix(_S134, _S135, fx_1), fy_1);
}


#line 544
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

#line 554
    uint k_0;
    if(outside_0)
    {

#line 555
        k_0 = 0U;

#line 555
    }
    else
    {

#line 555
        k_0 = 9U;

#line 555
    }

#line 555
    uint _S140 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 556
    k_0 = 0U;
    for(;;)
    {

#line 557
        if(k_0 < 2U)
        {
        }
        else
        {

#line 557
            break;
        }

        uint _S141 = 1280U + (_S140 + ((z0_0 + k_0) * 16U + _S137) * 16U + _S136);

#line 560
        float _S142 = albedoAt_0(_S141, kernelContext_25);

#line 560
        float _S143 = albedoAt_0(_S141 + 1U, kernelContext_25);

#line 560
        float a_3 = mix(_S142, _S143, _S138);
        uint _S144 = _S141 + 16U;

#line 561
        float _S145 = albedoAt_0(_S144, kernelContext_25);

#line 561
        float _S146 = albedoAt_0(_S144 + 1U, kernelContext_25);
        c_4[k_0] = mix(a_3, mix(_S145, _S146, _S138), _S139);

#line 557
        k_0 = k_0 + 1U;

#line 557
    }

#line 564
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

#line 576
    float _S150 = albedoAt_0(_S149, kernelContext_26);

#line 576
    float _S151 = albedoAt_0(_S149 + 1U, kernelContext_26);

#line 576
    float a_4 = mix(_S150, _S151, fx_2);
    uint _S152 = 1024U + (_S148 + 1U) * 16U + _S147;

#line 577
    float _S153 = albedoAt_0(_S152, kernelContext_26);

#line 577
    float _S154 = albedoAt_0(_S152 + 1U, kernelContext_26);
    return mix(a_4, mix(_S153, _S154, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S155 = rgb_0.x;

#line 58
    float _S156 = rgb_0.y;

#line 58
    float _S157 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S155 - 0.014611000195145607f * _S156 + 0.039239998906850815f * _S157, -0.17695799469947815f * _S155 + 1.2392250299453735f * _S156 - 0.0622670017182827f * _S157, 0.048197001218795776f * _S155 - 0.034299999475479126f * _S156 + 0.98610299825668335f * _S157), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
}


#line 97
void fresnelAmplitudesDielectric_0(float cos1_0, float n1_1, float n2_1, float thread* rs_1, float thread* rp_1, float thread* cos2_0)
{
    float eta_1 = n1_1 / max(n2_1, 9.9999997473787516e-05f);
    float sin2Sq_0 = eta_1 * eta_1 * max(0.0f, 1.0f - cos1_0 * cos1_0);
    if(sin2Sq_0 >= 1.0f)
    {

        *rs_1 = 1.0f;
        *rp_1 = 1.0f;
        *cos2_0 = 0.0f;
        return;
    }
    float _S158 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S158;
    float _S159 = n1_1 * cos1_0;

#line 110
    float _S160 = n2_1 * _S158;

#line 110
    *rs_1 = (_S159 - _S160) / max(_S159 + _S160, 9.99999997475242708e-07f);
    float _S161 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S161 - n1_1 * *cos2_0) / max(_S161 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
    return;
}


float airyReflectancePol_0(float r12_0, float r23_0, float cosDelta_0)
{
    float r12Sq_0 = r12_0 * r12_0;
    float r23Sq_0 = r23_0 * r23_0;
    float cross2_0 = 2.0f * r12_0 * r23_0 * cosDelta_0;


    return saturate((r12Sq_0 + r23Sq_0 + cross2_0) / max(1.0f + r12Sq_0 * r23Sq_0 + cross2_0, 9.99999997475242708e-07f));
}




float evalThinFilmAirySingle_0(float cosI_0, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_0, float baseF0Lam_0, float lamNm_0)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_0, iorBase_0), baseF0Lam_0, metallic_0);
    }
    thread float r12s_0;

#line 142
    thread float r12p_0;

#line 142
    thread float cos2_1;
    fresnelAmplitudesDielectric_0(cosI_0, 1.0f, iorFilm_0, &r12s_0, &r12p_0, &cos2_1);

#line 148
    float cosDelta_1 = cos(6.2831854820251465f * (2.0f * iorFilm_0 * thicknessNm_0 * cos2_1) / max(lamNm_0, 100.0f));


    thread float r23sD_0;

#line 151
    thread float r23pD_0;

#line 151
    thread float cos3_0;
    fresnelAmplitudesDielectric_0(cos2_1, iorFilm_0, iorBase_0, &r23sD_0, &r23pD_0, &cos3_0);
    float rDiel_0 = 0.5f * (airyReflectancePol_0(r12s_0, r23sD_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23pD_0, cosDelta_1));

    if(metallic_0 <= 9.9999997473787516e-05f)
    {

#line 156
        return rDiel_0;
    }


    float r23Metal_0 = - sqrt(saturate(baseF0Lam_0 + (1.0f - baseF0Lam_0) * pow(1.0f - saturate(cos2_1), 5.0f)));

    return mix(rDiel_0, 0.5f * (airyReflectancePol_0(r12s_0, r23Metal_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23Metal_0, cosDelta_1)), metallic_0);
}


#line 20
float3 cie1931Xyz_0(float lam_3)
{
    float _S162 = lam_3 - 442.0f;

#line 22
    float _S163;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S163 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S163 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S162 * _S163;
    float _S164 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S163 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S163 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S164 * _S163;
    float _S165 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S163 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S163 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S165 * _S163;
    float x_4 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S166 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S163 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S163 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S166 * _S163;
    float _S167 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S163 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S163 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S167 * _S163;
    float y_3 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S168 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S163 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S163 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S168 * _S163;
    float _S169 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S163 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S163 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S169 * _S163;

    return float3(x_4, y_3, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S170 = xyz_0.x;

#line 43
    float _S171 = xyz_0.y;

#line 43
    float _S172 = xyz_0.z;



    return float3(3.2404541969299316f * _S170 - 1.5371384620666504f * _S171 - 0.49853140115737915f * _S172, -0.96926599740982056f * _S170 + 1.8760107755661011f * _S171 + 0.041556000709533691f * _S172, 0.055643398314714432f * _S170 - 0.20402589440345764f * _S171 + 1.057225227355957f * _S172) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_1, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_1, float3 albedo_0)
{

#line 177
    float3 _S173 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S173;


    for(;;)
    {

#line 180
        if(k_1 < 8U)
        {
        }
        else
        {

#line 180
            break;
        }
        float lam_5 = 380.0f + (float(k_1) + 0.5f) * 42.5f;

#line 182
        float baseF0_0;
        if(metallic_1 > 9.9999997473787516e-05f)
        {

#line 183
            baseF0_0 = spectralUpsample_0(albedo_0, lam_5);

#line 183
        }
        else
        {

#line 183
            baseF0_0 = 0.039999999105930328f;

#line 183
        }

        float3 acc_1 = acc_0 + float3(evalThinFilmAirySingle_0(cosI_1, iorFilm_1, thicknessNm_1, iorBase_1, metallic_1, baseF0_0, lam_5))  * spectralCmfRgb_0(lam_5);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_0 = acc_1;

#line 180
    }

#line 187
    return saturate(acc_0 * float3(0.125f) );
}


#line 218 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_1, float u2_1)
{
    float r_3 = sqrt(u1_1);
    float phi_0 = 6.2831854820251465f * u2_1;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_1)));
}


#line 204
float3 transformPoint_0(uint base_1, float3 p_4, KernelContext_0 thread* kernelContext_27)
{

#line 204
    InstXform_0 _S174 = loadInstXform_0(base_1, kernelContext_27);

#line 204
    thread InstXform_0 _S175 = _S174;

#line 204
    float3 _S176 = xformPoint_0(&_S175, p_4);

    return _S176;
}


#line 1033
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_28)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_28->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_28->instances_0[inst_3];
    uint _S177 = inst_3 + 4U;

#line 1038
    float3 _S178 = vertexPos_0(kernelContext_28->indices_0[tri_1] + vo_1, kernelContext_28);

#line 1038
    float3 _S179 = transformPoint_0(_S177, _S178, kernelContext_28);

#line 1038
    float3 _S180 = vertexPos_0(kernelContext_28->indices_0[tri_1 + 1U] + vo_1, kernelContext_28);

#line 1038
    float3 _S181 = transformPoint_0(_S177, _S180, kernelContext_28);

#line 1038
    float3 _S182 = vertexPos_0(kernelContext_28->indices_0[tri_1 + 2U] + vo_1, kernelContext_28);

#line 1038
    float3 _S183 = transformPoint_0(_S177, _S182, kernelContext_28);


    float3 c_5 = cross(_S181 - _S179, _S183 - _S179);
    float l2_0 = dot(c_5, c_5);

#line 1042
    float3 _S184;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1043
        _S184 = c_5 * float3(rsqrt(l2_0)) ;

#line 1043
    }
    else
    {

#line 1043
        _S184 = float3(0.0f, 1.0f, 0.0f);

#line 1043
    }

#line 1043
    return _S184;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_29)
{

#line 1061
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1064
    uint hop_0 = 0U;

#line 1064
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1065
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1065
            break;
        }
        float rem_0 = tMax_2 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1069
            return false;
        }

#line 1070
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_29->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1077
            bool _S185 = ((&q_3)->next());

#line 1077
            if(_S185)
            {
            }
            else
            {

#line 1077
                break;
            }

#line 1077
        }
        uint _S186 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1078
        if(_S186 != 1U)
        {

#line 1079
            return false;
        }

#line 1080
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S187 = ((&q_3)->get_committed_instance_id());

#line 1081
        if(_S187 == targetInst_0)
        {
            uint prim_2 = ((&q_3)->get_committed_primitive_id());

#line 1083
            float3 _S188 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_29);

            if((dot(rd_0, _S188)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S188;
                *exitPrim_0 = prim_2;
                float2 _S189 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1090
                *exitBary_0 = _S189;
                return true;
            }

#line 1081
        }

#line 1094
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1065
        hop_0 = hop_0 + 1U;

#line 1065
        walked_0 = walked_1;

#line 1065
    }

#line 1096
    return false;
}


#line 211
float3 transformNormal_0(uint base_2, float3 n_4, KernelContext_0 thread* kernelContext_30)
{

#line 211
    InstXform_0 _S190 = loadInstXform_0(base_2, kernelContext_30);

#line 211
    thread InstXform_0 _S191 = _S190;

#line 211
    NormalXform_0 _S192 = makeNormalXform_0(&_S191);

#line 211
    thread NormalXform_0 _S193 = _S192;

#line 211
    float3 _S194 = xformNormal_0(&_S193, n_4);

    return _S194;
}


#line 1101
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

#line 1111
    float3 _S195 = vertexNormal_0(i0_1, kernelContext_31);
    float3 _S196 = float3(b0_0)  * _S195;

#line 1112
    float3 _S197 = vertexNormal_0(i1_0, kernelContext_31);

#line 1112
    float3 _S198 = _S196 + float3(b1_1)  * _S197;

#line 1112
    float3 _S199 = vertexNormal_0(i2_0, kernelContext_31);

#line 1112
    float3 nsObj_0 = _S198 + float3(b2_1)  * _S199;

#line 1112
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1114
        float3 _S200 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_31);

        float3 ns_1 = normalize(_S200);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1117
            ns_0 = - ns_1;

#line 1117
        }
        else
        {

#line 1117
            ns_0 = ns_1;

#line 1117
        }

#line 1114
    }
    else
    {

#line 1114
        ns_0 = ngOut_0;

#line 1114
    }

#line 1120
    uint mi_1 = kernelContext_31->instances_0[inst_4 + 2U] * 48U;
    uint texNm_0 = uint(kernelContext_31->materials_0[mi_1 + 13U]);

#line 1121
    bool _S201;
    if(texNm_0 > 0U)
    {

#line 1122
        _S201 = bumpWeight_0 > 0.0099999997764825821f;

#line 1122
    }
    else
    {

#line 1122
        _S201 = false;

#line 1122
    }

#line 1122
    if(_S201)
    {
        uint _S202 = inst_4 + 4U;

#line 1124
        float3 _S203 = vertexPos_0(i0_1, kernelContext_31);

#line 1124
        float3 _S204 = transformPoint_0(_S202, _S203, kernelContext_31);

#line 1124
        float3 _S205 = vertexPos_0(i1_0, kernelContext_31);

#line 1124
        float3 _S206 = transformPoint_0(_S202, _S205, kernelContext_31);

#line 1124
        float3 _S207 = vertexPos_0(i2_0, kernelContext_31);

#line 1124
        float3 _S208 = transformPoint_0(_S202, _S207, kernelContext_31);


        float3 e1_0 = _S206 - _S204;
        float3 e2_0 = _S208 - _S204;
        uint _S209 = 8U * i0_1;

#line 1129
        float2 uv0_1 = float2(kernelContext_31->uvs_0[_S209], kernelContext_31->uvs_0[_S209 + 1U]);
        uint _S210 = 8U * i1_0;
        uint _S211 = 8U * i2_0;
        float2 _S212 = float2(kernelContext_31->uvs_0[_S210], kernelContext_31->uvs_0[_S210 + 1U]) - uv0_1;

#line 1132
        float2 _S213 = float2(kernelContext_31->uvs_0[_S211], kernelContext_31->uvs_0[_S211 + 1U]) - uv0_1;

#line 1132
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S212 + float2(b2_1)  * _S213;


        float _S214 = _S212.x;

#line 1135
        float _S215 = _S213.y;

#line 1135
        float _S216 = _S213.x;

#line 1135
        float _S217 = _S212.y;

#line 1135
        float det_0 = _S214 * _S215 - _S216 * _S217;

#line 1135
        float3 _S218 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S215)  - e2_0 * float3(_S217) ) / _S218;
        float3 dPdv_0 = (e2_0 * float3(_S214)  - e1_0 * float3(_S216) ) / _S218;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1139
            _S201 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1139
        }
        else
        {

#line 1139
            _S201 = false;

#line 1139
        }

#line 1139
        if(_S201)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1142
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1143
                bt_1 = - bt_0;

#line 1143
            }
            else
            {

#line 1143
                bt_1 = bt_0;

#line 1143
            }

#line 1143
            float3 _S219 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_31);

            float3 nt_0 = _S219 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_31->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1146
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1139
        }

#line 1122
    }

#line 1150
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1150
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1150
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_32)
{

#line 1170
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S220 = float3(1.0f) ;

#line 1173
    *rwThr_0 = _S220;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1174
    float3 _S221 = float3(1.0f) ;

    float3 sssAlpha_0 = _S221 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S222 = float3(9.9999997473787516e-05f) ;
    float3 _S223 = _S221 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S220 - sssAlpha_0), _S222)), float3(0.18000000715255737f) , _S220), _S222);


    float _S224 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S225 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S226 = - ngIn_0;

#line 1187
    thread float3 tIn_0;

#line 1187
    thread float3 bIn_0;
    basis_0(_S226, &tIn_0, &bIn_0);
    float _S227 = Rng_next_0(rng_2);

#line 1189
    float _S228 = Rng_next_0(rng_2);

#line 1189
    float3 dLoc_0 = cosineLocal_0(_S227, _S228);

#line 1189
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S226);

#line 1189
    uint step_0 = 0U;

#line 1189
    float3 pos_0 = _S225;


    for(;;)
    {

#line 1192
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1192
            break;
        }
        float3 _S229 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S229.x + _S229.y + _S229.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1197
            return false;
        }

#line 1198
        float3 cpdf_0 = _S229 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S230 = cpdf_0.x;

#line 1200
        uint ch_0;

#line 1200
        if(uc_0 < _S230)
        {

#line 1200
            ch_0 = 0U;

#line 1200
        }
        else
        {

#line 1200
            if(uc_0 < (_S230 + cpdf_0.y))
            {

#line 1200
                ch_0 = 1U;

#line 1200
            }
            else
            {

#line 1200
                ch_0 = 2U;

#line 1200
            }

#line 1200
        }

        float _S231 = Rng_next_0(rng_2);

#line 1202
        float tStep_0 = - log(max(1.0f - _S231, 9.99999997475242708e-07f)) / _S223[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1207
        bool _S232 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_32);
        if(_S232)
        {
            float3 tr_0 = exp(- _S223 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1213
                return false;
            }

#line 1214
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1216
            float3 _S233 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S224, kernelContext_32);
            *nExitShade_0 = _S233;
            return true;
        }

#line 1218
        float3 _S234 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S234;
        float3 tr_1 = exp(- _S223 * _S234);
        float pdfScat_0 = dot(cpdf_0, _S223 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1225
            return false;
        }

#line 1226
        *rwThr_0 = *rwThr_0 * (_S223 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S235 = Rng_next_0(rng_2);

#line 1229
        float cosT_0 = 1.0f - 2.0f * _S235;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S236 = Rng_next_0(rng_2);

#line 1231
        float phi_1 = 6.2831854820251465f * _S236;
        float3 _S237 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S238 = Rng_next_0(rng_2);

#line 1238
            if(_S238 > pr_0)
            {

#line 1239
                return false;
            }

#line 1240
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1235
        }

#line 1192
        uint _S239 = step_0 + 1U;

#line 1192
        rd_1 = _S237;

#line 1192
        step_0 = _S239;

#line 1192
        pos_0 = pos_1;

#line 1192
    }

#line 1243
    return false;
}


#line 63
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 147
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_33)
{
    uint w_4 = kernelContext_33->params_0[int(0)];
    uint _S240 = pixel_5 / w_4;

#line 150
    uint _S241 = _S240 * 32U / kernelContext_33->params_0[int(1)];

#line 150
    uint _S242 = _S241 * 32U;

#line 150
    uint _S243 = pixel_5 % w_4;

#line 150
    uint _S244 = _S243 * 32U / w_4;

#line 150
    uint tile_0 = _S242 + _S244;
    return ((kernelContext_33->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 350
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_34)
{
    float _S245 = dot(d_6, float3((as_type<float>((kernelContext_34->lights_0[po_0]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 2U])))));
    float _S246 = dot(d_6, float3((as_type<float>((kernelContext_34->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_34->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_34->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 355
    float ph_0;
    if((abs(_S245) + abs(_S246)) > 1.00000001168609742e-07f)
    {

#line 356
        ph_0 = degrees_0(atan2(_S246, _S245));

#line 356
    }
    else
    {

#line 356
        ph_0 = 0.0f;

#line 356
    }
    if(ph_0 < 0.0f)
    {

#line 357
        ph_0 = ph_0 + 360.0f;

#line 357
    }

    uint _S247 = min(uint(th_0), 179U);
    uint _S248 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S247);

    uint t_2 = po_0 + 9U;
    uint _S249 = t_2 + _S248 * 181U + _S247;
    uint _S250 = t_2 + (_S248 + 1U) * 181U + _S247;
    return mix(mix((as_type<float>((kernelContext_34->lights_0[_S249]))), (as_type<float>((kernelContext_34->lights_0[_S249 + 1U]))), ft_0), mix((as_type<float>((kernelContext_34->lights_0[_S250]))), (as_type<float>((kernelContext_34->lights_0[_S250 + 1U]))), ft_0), ph_0 - float(_S248));
}


#line 245
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S251 = h_7.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S251 * _S251;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S252 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S253 = v_5.x;

#line 235
    float _S254 = v_5.y;

#line 235
    return 2.0f * _S252 / (_S252 + sqrt(ax_1 * ax_1 * _S253 * _S253 + ay_1 * ay_1 * _S254 * _S254 + _S252 * _S252));
}


#line 253
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 484
struct Surface_0
{
    float3 albedo_2;
    float metallic_2;
    float alpha_1;
    float alphaX_0;
    float alphaY_0;
    float transmission_1;
    float ior_2;
    float eta_2;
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
    float iridescence_0;
    float iridescenceIor_0;
    float iridescenceThickness_0;
};


#line 534
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_35)
{
    if(kernelContext_35->params_0[int(29)] == 0U)
    {

#line 537
        return float3(1.0f) ;
    }

#line 537
    float3 _S255 = s_4->albedo_2;

#line 537
    float _S256 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_35);

    return float3(1.0f)  + _S255 * float3((1.0f / max(_S256, 0.05000000074505806f) - 1.0f)) ;
}


#line 583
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


#line 509
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 593
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_36)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S257 = max(dot(woL_0, hh_0), 0.0f);

    float _S258 = woL_0.z;

#line 598
    float _S259 = 4.0f * _S258;

#line 598
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S259;

#line 598
    float _S260 = s_5->transmission_1;

#line 598
    float3 _S261 = s_5->albedo_2;

    float3 fMetal_0 = schlick_0(s_5->albedo_2, _S257);

#line 600
    float _S262 = s_5->ior_2;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S257, s_5->ior_2)) ;
    float3 fDielTrans_0 = float3(fresnelDielectric_0(_S257, s_5->eta_2)) ;

#line 602
    float _S263 = s_5->iridescence_0;

#line 602
    float3 fMetal_1;

#line 602
    float3 fDielTrans_1;

#line 602
    float3 fDielOpaque_1;
    if((s_5->iridescence_0) > 0.0f)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S257, s_5->iridescenceIor_0, s_5->iridescenceThickness_0, _S262, s_5->metallic_2, _S261);
        float3 _S264 = float3(_S263) ;
        float3 _S265 = mix(fDielOpaque_0, fIrid_0, _S264);
        float3 _S266 = mix(fDielTrans_0, fIrid_0, _S264);

#line 608
        fMetal_1 = mix(fMetal_0, fIrid_0, _S264);

#line 608
        fDielTrans_1 = _S266;

#line 608
        fDielOpaque_1 = _S265;

#line 603
    }
    else
    {

#line 603
        fMetal_1 = fMetal_0;

#line 603
        fDielTrans_1 = fDielTrans_0;

#line 603
        fDielOpaque_1 = fDielOpaque_0;

#line 603
    }

#line 610
    thread Lobes_0 l_1;

#line 610
    float _S267 = s_5->metallic_2;
    float3 _S268 = float3(s_5->metallic_2)  * fMetal_1;

#line 611
    float3 _S269 = multiscatterFactor_0(s_5, _S258, kernelContext_36);

#line 611
    float3 _S270 = float3(core_0) ;
    float _S271 = 1.0f - _S267;

#line 612
    float _S272 = 1.0f - _S260;

#line 611
    (&l_1)->specular_1 = _S268 * _S269 * _S270 + float3(_S271)  * (float3(_S260)  * fDielTrans_1 * float3(s_5->tComp_0)  + float3(_S272)  * fDielOpaque_1) * _S270;

    float _S273 = wiL_0.z;

#line 613
    (&l_1)->diffuse_0 = float3((_S271 * _S272 * (1.0f - s_5->fSelEval_0)))  * _S261 * float3((_S273 / 3.1415927410125732f)) ;

#line 613
    float _S274 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 615
        float3 _S275 = float3((1.0f - _S274)) ;

        (&l_1)->specular_1 = _S275 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S258, _S273, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S275;

#line 615
    }

#line 615
    float _S276 = s_5->coat_0;

#line 620
    if((s_5->coat_0) > 0.0f)
    {

#line 620
        float3 _S277 = float3((1.0f - s_5->coatAtten_0)) ;



        (&l_1)->specular_1 = _S277 * (&l_1)->specular_1 + float3((_S276 * fresnelDielectric_0(_S257, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S258, s_5->coatAlpha_0) * G1_0(_S273, s_5->coatAlpha_0) / _S259))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S277;

#line 620
    }

#line 627
    return l_1;
}


#line 687
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_37)
{
    if(depth_3 > 0U)
    {

#line 689
        float3 _S278 = clampIndirect_0(depth_3, c_7, kernelContext_37);


        this_3->total_0 = this_3->total_0 + _S278;
        if(lightingCompiled_0)
        {

#line 694
            Parts_file_0(this_3, depth_3, cls_4, _S278);

#line 693
        }

#line 689
    }
    else
    {

#line 698
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 699
        }

#line 689
    }

#line 705
    return;
}


#line 371
void addSlot_0(uint pixel_6, uint slot_0, float3 u_3, float3 s_6, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_38)
{

#line 371
    bool _S279;

    if(any(isnan(u_3)))
    {

#line 373
        _S279 = true;

#line 373
    }
    else
    {

#line 373
        _S279 = any(isinf(u_3));

#line 373
    }

#line 373
    if(_S279)
    {

#line 373
        _S279 = true;

#line 373
    }
    else
    {

#line 373
        _S279 = any(isnan(s_6));

#line 373
    }

#line 373
    if(_S279)
    {

#line 373
        _S279 = true;

#line 373
    }
    else
    {

#line 373
        _S279 = any(isinf(s_6));

#line 373
    }

#line 373
    if(_S279)
    {

#line 374
        return;
    }

#line 375
    uint o_3 = 89U * pixel_6 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_3);
    float wd_0 = w_5 + lum_0(s_6);
    float device* _S280 = kernelContext_38->lighting_0+o_3;

#line 378
    *_S280 = *_S280 + u_3.x;
    float device* _S281 = kernelContext_38->lighting_0+(o_3 + 1U);

#line 379
    *_S281 = *_S281 + u_3.y;
    float device* _S282 = kernelContext_38->lighting_0+(o_3 + 2U);

#line 380
    *_S282 = *_S282 + u_3.z;
    float device* _S283 = kernelContext_38->lighting_0+(o_3 + 3U);

#line 381
    *_S283 = *_S283 + w_5;
    float device* _S284 = kernelContext_38->lighting_0+(o_3 + 4U);

#line 382
    *_S284 = *_S284 + w_5 * r_5;
    float device* _S285 = kernelContext_38->lighting_0+(o_3 + 5U);

#line 383
    *_S285 = *_S285 + s_6.x;
    float device* _S286 = kernelContext_38->lighting_0+(o_3 + 6U);

#line 384
    *_S286 = *_S286 + s_6.y;
    float device* _S287 = kernelContext_38->lighting_0+(o_3 + 7U);

#line 385
    *_S287 = *_S287 + s_6.z;
    float device* _S288 = kernelContext_38->lighting_0+(o_3 + 8U);

#line 386
    *_S288 = *_S288 + wd_0 * wi_0.x;
    float device* _S289 = kernelContext_38->lighting_0+(o_3 + 9U);

#line 387
    *_S289 = *_S289 + wd_0 * wi_0.y;
    float device* _S290 = kernelContext_38->lighting_0+(o_3 + 10U);

#line 388
    *_S290 = *_S290 + wd_0 * wi_0.z;
    float device* _S291 = kernelContext_38->lighting_0+(o_3 + 11U);

#line 389
    *_S291 = *_S291 + wd_0 * lit_0;
    return;
}


#line 632
float3 evalTransmissive_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1)
{

#line 632
    float _S292 = s_7->transmission_1;

#line 632
    bool _S293;

    if((s_7->transmission_1) <= 0.0f)
    {

#line 634
        _S293 = true;

#line 634
    }
    else
    {

#line 634
        _S293 = (s_7->metallic_2) >= 1.0f;

#line 634
    }

#line 634
    if(_S293)
    {

#line 634
        _S293 = true;

#line 634
    }
    else
    {

#line 634
        _S293 = (s_7->alpha_1) < 0.0020000000949949026f;

#line 634
    }

#line 634
    if(_S293)
    {

#line 634
        _S293 = true;

#line 634
    }
    else
    {

#line 634
        _S293 = (wiL_1.z) >= 0.0f;

#line 634
    }

#line 634
    if(_S293)
    {

#line 635
        return float3(0.0f) ;
    }

#line 635
    float _S294 = s_7->eta_2;
    if((abs(s_7->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 637
        return float3(0.0f) ;
    }

#line 638
    float3 ht_0 = - (woL_1 + float3(_S294)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 641
        return float3(0.0f) ;
    }

#line 642
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 642
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 643
        ht_2 = - ht_1;

#line 643
    }
    else
    {

#line 643
        ht_2 = ht_1;

#line 643
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 647
        _S293 = true;

#line 647
    }
    else
    {

#line 647
        _S293 = lh_0 >= 0.0f;

#line 647
    }

#line 647
    if(_S293)
    {

#line 648
        return float3(0.0f) ;
    }

#line 649
    float denom_0 = vh_0 + _S294 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 652
        return float3(0.0f) ;
    }



    return s_7->albedo_2 * float3(((1.0f - s_7->metallic_2) * _S292 * (1.0f - s_7->sheenP_0) * (1.0f - s_7->coatAtten_0) * s_7->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S294)) * DAniso_0(ht_2, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_1, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_1, s_7->alphaX_0, s_7->alphaY_0)) / denom2_0))) ;
}


#line 1259
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1259
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1529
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


#line 1282
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S295 = Rng_next_0(rng_3);

#line 1290
    float angle_0 = _S295 * 6.2831854820251465f;
    float _S296 = Rng_next_0(rng_3);

#line 1291
    float rad_1 = sqrt(_S296) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1293
    bool _S297;
    if((*dx_0) != int(0))
    {

#line 1294
        _S297 = true;

#line 1294
    }
    else
    {

#line 1294
        _S297 = (*dy_0) != int(0);

#line 1294
    }

#line 1294
    return _S297;
}


#line 1262
bool restirCompatible_0(uint ro_1, float3 p_6, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_40)
{
    if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1265
        return false;
    }
    if((dot(float3(*(kernelContext_40->restir_0+(ro_1 + 11U)), *(kernelContext_40->restir_0+(ro_1 + 12U)), *(kernelContext_40->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1268
        return false;
    }

#line 1269
    if((abs(*(kernelContext_40->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1270
        return false;
    }

#line 1271
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_40->restir_0+(ro_1 + 15U));

#line 1273
        bool _S298;

        if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1275
            _S298 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1275
        }
        else
        {

#line 1275
            _S298 = false;

#line 1275
        }

#line 1274
        return _S298;
    }


    return (length(float3(*(kernelContext_40->restir_0+(ro_1 + 8U)), *(kernelContext_40->restir_0+(ro_1 + 9U)), *(kernelContext_40->restir_0+(ro_1 + 10U))) - p_6)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 660
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_41)
{

#line 660
    Lobes_0 _S299 = evalLobes_0(s_8, woL_2, wiL_2, kernelContext_41);


    return _S299.specular_1 + _S299.diffuse_0;
}


#line 1548
void restirGIPrepare_0(uint pixel_8, uint objMat_2, float3 p_7, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_42)
{
    uint w_6 = kernelContext_42->params_0[int(0)];
    uint _S300 = kernelContext_42->params_0[int(6)] & 1U;
    float _S301 = float(max(kernelContext_42->params_0[int(38)], 1U));



    float3 _S302 = float3(0.0f) ;

#line 1556
    bool hasHistory_0;



    if(kernelContext_42->params_0[int(6)] > 0U)
    {

#line 1560
        hasHistory_0 = true;

#line 1560
    }
    else
    {

#line 1560
        hasHistory_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1560
    }

#line 1560
    uint k_2;

#line 1560
    float pSel_0;

#line 1560
    float mTotal_0;

#line 1560
    float wsum_0;

#line 1560
    float3 cSel_0;

#line 1560
    float3 xSel_0;

#line 1560
    float3 nSel_0;

#line 1560
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1561
        bool crossFrame_0;

        if(kernelContext_42->params_0[int(6)] == 0U)
        {

#line 1563
            crossFrame_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1563
        }
        else
        {

#line 1563
            crossFrame_0 = false;

#line 1563
        }
        uint _S303 = pixel_8 % w_6;

#line 1564
        int nx_2 = int(_S303);
        uint _S304 = pixel_8 / w_6;

#line 1565
        int ny_0 = int(_S304);

#line 1565
        uint _S305;

        if(crossFrame_0)
        {

#line 1567
            _S305 = 0U;

#line 1567
        }
        else
        {

#line 1567
            _S305 = kernelContext_42->params_0[int(85)];

#line 1567
        }
        int _S306 = int(kernelContext_42->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_42->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_42->params_0[int(43)] * 1759714724U)));

#line 1571
        pSel_0 = 0.0f;

#line 1571
        cSel_0 = _S302;

#line 1571
        xSel_0 = _S302;

#line 1571
        nSel_0 = _S302;

#line 1571
        lSel_0 = _S302;

#line 1571
        k_2 = 0U;

#line 1571
        mTotal_0 = 0.0f;

#line 1571
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1572
            if(k_2 < (1U + _S305))
            {
            }
            else
            {

#line 1572
                break;
            }

#line 1572
            bool _S307;

#line 1572
            bool _S308;

#line 1572
            int ny_1;

#line 1572
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1578
                thread int dy_1;
                bool _S309 = sampleDiskOffset_0(_S306, &nrng_0, &dx_1, &dy_1);

#line 1579
                if(!_S309)
                {

#line 1580
                    k_2 = k_2 + 1U;

#line 1572
                    continue;
                }

#line 1581
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1583
                    hasHistory_0 = true;

#line 1583
                }
                else
                {

#line 1583
                    hasHistory_0 = ny_2 < int(0);

#line 1583
                }

#line 1583
                if(hasHistory_0)
                {

#line 1583
                    _S307 = true;

#line 1583
                }
                else
                {

#line 1583
                    _S307 = nx_4 >= int(w_6);

#line 1583
                }

#line 1583
                if(_S307)
                {

#line 1583
                    _S308 = true;

#line 1583
                }
                else
                {

#line 1583
                    _S308 = ny_2 >= int(kernelContext_42->params_0[int(1)]);

#line 1583
                }

#line 1583
                if(_S308)
                {

#line 1584
                    k_2 = k_2 + 1U;

#line 1572
                    continue;
                }

#line 1572
                ny_1 = ny_2;

#line 1572
                nx_3 = nx_4;



            }
            else
            {

#line 1576
                ny_1 = ny_0;

#line 1576
                nx_3 = nx_2;

#line 1576
            }

#line 1586
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S300 ^ 1U);

#line 1586
            float _S310 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1587
                hasHistory_0 = k_2 == 0U;

#line 1587
            }
            else
            {

#line 1587
                hasHistory_0 = false;

#line 1587
            }

#line 1587
            bool _S311 = restirCompatible_0(ro_2, p_7, n_7, pHitT_2, _S310, objMat_2, hasHistory_0, kernelContext_42);

#line 1587
            if(!_S311)
            {

#line 1588
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1589
            float _S312 = min(*(kernelContext_42->restir_0+(ro_2 + 26U)), _S301);
            if(_S312 <= 0.0f)
            {

#line 1591
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1592
            float mTotal_1 = mTotal_0 + _S312;
            if((as_type<uint>((*(kernelContext_42->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1593
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1595
            float3 pq_0 = float3(*(kernelContext_42->restir_0+(ro_2 + 8U)), *(kernelContext_42->restir_0+(ro_2 + 9U)), *(kernelContext_42->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_42->restir_0+(ro_2 + 16U)), *(kernelContext_42->restir_0+(ro_2 + 17U)), *(kernelContext_42->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_42->restir_0+(ro_2 + 19U)), *(kernelContext_42->restir_0+(ro_2 + 20U)), *(kernelContext_42->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_42->restir_0+(ro_2 + 22U)), *(kernelContext_42->restir_0+(ro_2 + 23U)), *(kernelContext_42->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_7;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_7, wi_1);
            float cosR_0 = abs(dot(n2_2, wi_1));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1606
                _S307 = true;

#line 1606
            }
            else
            {

#line 1606
                _S307 = dR_0 < 0.0010000000474974513f;

#line 1606
            }

#line 1606
            if(_S307)
            {

#line 1606
                _S308 = true;

#line 1606
            }
            else
            {

#line 1606
                _S308 = dQ_0 < 0.0010000000474974513f;

#line 1606
            }

#line 1606
            bool _S313;

#line 1606
            if(_S308)
            {

#line 1606
                _S313 = true;

#line 1606
            }
            else
            {

#line 1606
                _S313 = cosR_0 < 0.05000000074505806f;

#line 1606
            }

#line 1606
            bool _S314;

#line 1606
            if(_S313)
            {

#line 1606
                _S314 = true;

#line 1606
            }
            else
            {

#line 1606
                _S314 = cosQ_0 < 0.05000000074505806f;

#line 1606
            }

#line 1606
            if(_S314)
            {

#line 1606
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1608
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1608
            bool _S315;
            if(jac_0 > 5.0f)
            {

#line 1609
                _S315 = true;

#line 1609
            }
            else
            {

#line 1609
                _S315 = jac_0 < 0.20000000298023224f;

#line 1609
            }

#line 1609
            if(_S315)
            {

#line 1609
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1572
            float3 _S316 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_42);

#line 1611
            float3 c_8 = _S316 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1612
            bool _S317;
            if(phat_0 <= 0.0f)
            {

#line 1613
                _S317 = true;

#line 1613
            }
            else
            {

#line 1613
                _S317 = !isfinite(phat_0);

#line 1613
            }

#line 1613
            bool _S318;

#line 1613
            if(_S317)
            {

#line 1613
                _S318 = true;

#line 1613
            }
            else
            {

#line 1613
                bool _S319 = occluded_0(p_7, wi_1, dR_0 * 0.99900001287460327f, kernelContext_42);

#line 1613
                _S318 = _S319;

#line 1613
            }

#line 1613
            if(_S318)
            {

#line 1613
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1615
            float wgt_0 = phat_0 * *(kernelContext_42->restir_0+(ro_2 + 25U)) * _S312 * jac_0;

#line 1615
            bool _S320;
            if(!isfinite(wgt_0))
            {

#line 1616
                _S320 = true;

#line 1616
            }
            else
            {

#line 1616
                _S320 = wgt_0 <= 0.0f;

#line 1616
            }

#line 1616
            if(_S320)
            {

#line 1616
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1572
                continue;
            }

#line 1618
            float wsum_1 = wsum_0 + wgt_0;
            float _S321 = Rng_next_0(rng_4);

#line 1619
            float pSel_1;

#line 1619
            float3 cSel_1;

#line 1619
            float3 xSel_1;

#line 1619
            float3 nSel_1;

#line 1619
            float3 lSel_1;

#line 1619
            if((_S321 * wsum_1) < wgt_0)
            {

#line 1619
                pSel_1 = phat_0;

#line 1619
                cSel_1 = c_8;

#line 1619
                xSel_1 = x2_0;

#line 1619
                nSel_1 = n2_2;

#line 1619
                lSel_1 = l2_1;

#line 1619
            }
            else
            {

#line 1619
                pSel_1 = pSel_0;

#line 1619
                cSel_1 = cSel_0;

#line 1619
                xSel_1 = xSel_0;

#line 1619
                nSel_1 = nSel_0;

#line 1619
                lSel_1 = lSel_0;

#line 1619
            }

#line 1619
            pSel_0 = pSel_1;

#line 1619
            cSel_0 = cSel_1;

#line 1619
            xSel_0 = xSel_1;

#line 1619
            nSel_0 = nSel_1;

#line 1619
            lSel_0 = lSel_1;

#line 1619
            mTotal_0 = mTotal_1;

#line 1619
            wsum_0 = wsum_1;

#line 1572
            k_2 = k_2 + 1U;

#line 1572
        }

#line 1561
    }
    else
    {

#line 1561
        pSel_0 = 0.0f;

#line 1561
        cSel_0 = _S302;

#line 1561
        xSel_0 = _S302;

#line 1561
        nSel_0 = _S302;

#line 1561
        lSel_0 = _S302;

#line 1561
        wsum_0 = 0.0f;

#line 1561
        mTotal_0 = 0.0f;

#line 1561
    }

#line 1629
    uint so_0 = restirScratch_0(pixel_8);
    *(kernelContext_42->restir_0+so_0) = wsum_0;
    *(kernelContext_42->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_42->restir_0+(so_0 + 2U)) = pSel_0;

#line 1632
    k_2 = 0U;
    for(;;)
    {

#line 1633
        if(k_2 < 3U)
        {
        }
        else
        {

#line 1633
            break;
        }
        *(kernelContext_42->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_42->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_42->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_42->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1633
        k_2 = k_2 + 1U;

#line 1633
    }

#line 1640
    *(kernelContext_42->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 450
uint sampleAlias_0(float device* table_0, uint base_3, uint n_8, float u_4)
{
    float x_5 = u_4 * float(n_8);
    uint _S322 = min(uint(x_5), n_8 - 1U);

    uint _S323 = base_3 + 2U * _S322;

#line 455
    uint _S324;

#line 455
    if((x_5 - float(_S322)) < table_0[_S323])
    {

#line 455
        _S324 = _S322;

#line 455
    }
    else
    {

#line 455
        _S324 = (as_type<uint>((table_0[_S323 + 1U])));

#line 455
    }

#line 455
    return _S324;
}


#line 1300
bool restirLight_0(uint e_0, uint recv_0, float3 x_6, float3 p_8, float3 n_9, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_43)
{
    uint o_4 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_43->emitters_0[o_4], kernelContext_43->emitters_0[o_4 + 1U], kernelContext_43->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_43->emitters_0[o_4 + 3U], kernelContext_43->emitters_0[o_4 + 4U], kernelContext_43->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_43->emitters_0[o_4 + 6U], kernelContext_43->emitters_0[o_4 + 7U], kernelContext_43->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_6 - p_8;
    float d2_0 = dot(toL_0, toL_0);
    float _S325 = sqrt(d2_0);

#line 1308
    *dist_0 = _S325;
    float3 _S326 = toL_0 / float3(max(_S325, 9.99999997475242708e-07f)) ;

#line 1309
    *wi_2 = _S326;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S326));
    *cosi_1 = dot(n_9, _S326);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_43->emitters_0[o_4 + 15U]);
    *g_0 = float3(kernelContext_43->emitters_0[o_4 + 9U], kernelContext_43->emitters_0[o_4 + 10U], kernelContext_43->emitters_0[o_4 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_43->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_43->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1316
    bool _S327;

    if((*cosi_1) > 0.0f)
    {

#line 1318
        _S327 = cosl_0 > 9.9999997473787516e-06f;

#line 1318
    }
    else
    {

#line 1318
        _S327 = false;

#line 1318
    }

#line 1318
    if(_S327)
    {

#line 1318
        _S327 = sp_0 > 0.0f;

#line 1318
    }
    else
    {

#line 1318
        _S327 = false;

#line 1318
    }

#line 1318
    if(_S327)
    {

#line 1318
        _S327 = d2_0 > 9.999999960041972e-13f;

#line 1318
    }
    else
    {

#line 1318
        _S327 = false;

#line 1318
    }

#line 1318
    if(_S327)
    {

#line 1318
        _S327 = ((as_type<uint>((kernelContext_43->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1318
    }
    else
    {

#line 1318
        _S327 = false;

#line 1318
    }

#line 1318
    return _S327;
}


#line 722
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S328 = woL_4.z;

#line 726
    float _S329 = 4.0f * _S328;

    float _S330 = 1.0f - s_9->metallic_2;

#line 728
    float _S331 = 1.0f - s_9->transmission_1;
    float _S332 = wiL_3.z;
    float q_4 = (s_9->metallic_2 + _S330 * (s_9->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_9->eta_2) + _S331 * s_9->fSel_0)) * (G1Aniso_0(woL_4, s_9->alphaX_0, s_9->alphaY_0) * DAniso_0(hh_1, s_9->alphaX_0, s_9->alphaY_0) / _S329) + _S330 * _S331 * (1.0f - s_9->fSel_0) * _S332 / 3.1415927410125732f;

#line 730
    float _S333 = s_9->sheenP_0;

#line 730
    float q_5;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 731
        q_5 = (1.0f - _S333) * q_4 + _S333 * _S332 / 3.1415927410125732f;

#line 731
    }
    else
    {

#line 731
        q_5 = q_4;

#line 731
    }

    if((s_9->coat_0) > 0.0f)
    {

#line 733
        q_5 = (1.0f - s_9->coatP_0) * q_5 + s_9->coatP_0 * (G1_0(_S328, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / _S329);

#line 733
    }

#line 738
    return q_5;
}


#line 1322
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1322
    float _S334 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S335 = plsa_1 * plsa_1;

#line 1325
    return _S335 / max(_S335 + _S334 * _S334, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_7;
    float W_0;
    bool occ_0;
};


#line 1342
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_9, float3 n_10, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_44)
{

#line 1342
    uint selE_0;

#line 1342
    float q_6;

#line 1342
    float phat_1;

#line 1342
    float selPhat_0;

#line 1342
    float3 selX_0;

#line 1342
    bool hasHistory_1;

    uint w_7 = kernelContext_44->params_0[int(0)];
    uint cur_0 = kernelContext_44->params_0[int(6)] & 1U;
    uint _S336 = kernelContext_44->params_0[int(23)];
    float _S337 = float(max(kernelContext_44->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_44->params_0[int(37)], 1U));



    float3 _S338 = float3(0.0f) ;

#line 1352
    uint selE_1 = 0U;

#line 1352
    float selPhat_1 = 0.0f;

#line 1352
    float3 selX_1 = _S338;

#line 1352
    uint k_3 = 0U;

#line 1352
    float mTotal_2 = 0.0f;

#line 1352
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1354
        if(k_3 < (max(kernelContext_44->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1354
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_44->emitCdf_0, 0U, _S336, ue_0);
        uint o_5 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_8 = float3(kernelContext_44->emitters_0[o_5], kernelContext_44->emitters_0[o_5 + 1U], kernelContext_44->emitters_0[o_5 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_44->emitters_0[o_5 + 3U], kernelContext_44->emitters_0[o_5 + 4U], kernelContext_44->emitters_0[o_5 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_44->emitters_0[o_5 + 6U], kernelContext_44->emitters_0[o_5 + 7U], kernelContext_44->emitters_0[o_5 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_44->emitters_0[o_5 + 12U];
        if(area_0 > 0.0f)
        {

#line 1367
            q_6 = kernelContext_44->emitters_0[o_5 + 13U] / area_0;

#line 1367
        }
        else
        {

#line 1367
            q_6 = 0.0f;

#line 1367
        }
        thread float3 wi_3;

#line 1368
        thread float3 g_1;
        thread float dist_1;

#line 1369
        thread float cosi_2;

#line 1369
        thread float plsa_2;

        if(q_6 > 0.0f)
        {

#line 1371
            bool _S339 = restirLight_0(lo_0, recv_1, x_8, p_9, n_10, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_44);

#line 1371
            hasHistory_1 = _S339;

#line 1371
        }
        else
        {

#line 1371
            hasHistory_1 = false;

#line 1371
        }

#line 1371
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1373
            float3 _S340 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_44);
            float _S341 = lum_0(_S340 * g_1);

#line 1374
            float _S342 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1374
            phat_1 = _S341 * _S342;

#line 1371
        }
        else
        {

#line 1371
            phat_1 = 0.0f;

#line 1371
        }

#line 1376
        float wgt_1 = phat_1 / max(q_6, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S343 = Rng_next_0(rng_5);

#line 1381
            if((_S343 * wsum_3) < wgt_1)
            {

#line 1381
                selE_0 = lo_0 + 1U;

#line 1381
                selPhat_0 = phat_1;

#line 1381
                selX_0 = x_8;

#line 1381
            }
            else
            {

#line 1381
                selE_0 = selE_1;

#line 1381
                selPhat_0 = selPhat_1;

#line 1381
                selX_0 = selX_1;

#line 1381
            }

#line 1381
            selE_1 = selE_0;

#line 1381
            selPhat_1 = selPhat_0;

#line 1381
            selX_1 = selX_0;

#line 1381
            wsum_2 = wsum_3;

#line 1378
        }

#line 1354
        k_3 = k_3 + 1U;

#line 1354
        mTotal_2 = mTotal_3;

#line 1354
    }

#line 1390
    if(kernelContext_44->params_0[int(6)] > 0U)
    {

#line 1390
        hasHistory_1 = true;

#line 1390
    }
    else
    {

#line 1390
        hasHistory_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1390
    }

#line 1390
    uint k_4;

#line 1390
    bool crossFrame_1;

#line 1390
    bool _S344;

#line 1390
    bool _S345;

#line 1390
    bool _S346;

#line 1390
    int ny_3;

#line 1390
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_44->params_0[int(6)] == 0U)
        {

#line 1393
            crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1393
        }
        else
        {

#line 1393
            crossFrame_1 = false;

#line 1393
        }
        uint _S347 = pixel_9 % w_7;

#line 1394
        int nx_6 = int(_S347);
        uint _S348 = pixel_9 / w_7;

#line 1395
        int ny_4 = int(_S348);



        if(crossFrame_1)
        {

#line 1399
            k_3 = 0U;

#line 1399
        }
        else
        {

#line 1399
            k_3 = kernelContext_44->params_0[int(85)];

#line 1399
        }
        int _S349 = int(kernelContext_44->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1404
        k_4 = 0U;
        for(;;)
        {

#line 1405
            if(k_4 < (1U + k_3))
            {
            }
            else
            {

#line 1405
                break;
            }


            if(k_4 > 0U)
            {
                thread int dx_2;

#line 1411
                thread int dy_2;
                bool _S350 = sampleDiskOffset_0(_S349, &nrng_1, &dx_2, &dy_2);

#line 1412
                if(!_S350)
                {

#line 1413
                    k_4 = k_4 + 1U;

#line 1405
                    continue;
                }

#line 1414
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1416
                    _S344 = true;

#line 1416
                }
                else
                {

#line 1416
                    _S344 = ny_5 < int(0);

#line 1416
                }

#line 1416
                if(_S344)
                {

#line 1416
                    _S345 = true;

#line 1416
                }
                else
                {

#line 1416
                    _S345 = nx_7 >= int(w_7);

#line 1416
                }

#line 1416
                if(_S345)
                {

#line 1416
                    _S346 = true;

#line 1416
                }
                else
                {

#line 1416
                    _S346 = ny_5 >= int(kernelContext_44->params_0[int(1)]);

#line 1416
                }

#line 1416
                if(_S346)
                {

#line 1417
                    k_4 = k_4 + 1U;

#line 1405
                    continue;
                }

#line 1405
                ny_3 = ny_5;

#line 1405
                nx_5 = nx_7;



            }
            else
            {

#line 1409
                ny_3 = ny_4;

#line 1409
                nx_5 = nx_6;

#line 1409
            }

#line 1419
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1419
            float _S351 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1420
                _S344 = k_4 == 0U;

#line 1420
            }
            else
            {

#line 1420
                _S344 = false;

#line 1420
            }

#line 1420
            bool _S352 = restirCompatible_0(ro_3, p_9, n_10, pHitT_3, _S351, objMat_3, _S344, kernelContext_44);

#line 1420
            if(!_S352)
            {

#line 1421
                k_4 = k_4 + 1U;

#line 1405
                continue;
            }

#line 1422
            float _S353 = min(*(kernelContext_44->restir_0+(ro_3 + 5U)), _S337);
            if(_S353 <= 0.0f)
            {

#line 1424
                k_4 = k_4 + 1U;

#line 1405
                continue;
            }

#line 1425
            uint ei_0 = (as_type<uint>((*(kernelContext_44->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S353;
            if(ei_0 == 0U)
            {

#line 1427
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1405
                continue;
            }

#line 1429
            float3 xc_0 = float3(*(kernelContext_44->restir_0+(ro_3 + 1U)), *(kernelContext_44->restir_0+(ro_3 + 2U)), *(kernelContext_44->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1430
            thread float3 g_2;
            thread float dist_2;

#line 1431
            thread float cosi_3;

#line 1431
            thread float plsa_3;

#line 1431
            bool _S354 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_9, n_10, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_44);

            if(_S354)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1435
                float3 _S355 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_44);
                float _S356 = lum_0(_S355 * g_2);

#line 1436
                float _S357 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1436
                q_6 = _S356 * _S357;

#line 1433
            }
            else
            {

#line 1433
                q_6 = 0.0f;

#line 1433
            }

#line 1438
            float wgt_2 = q_6 * *(kernelContext_44->restir_0+(ro_3 + 4U)) * _S353;
            if(wgt_2 > 0.0f)
            {

#line 1439
                _S345 = isfinite(wgt_2);

#line 1439
            }
            else
            {

#line 1439
                _S345 = false;

#line 1439
            }

#line 1439
            if(_S345)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S358 = Rng_next_0(rng_5);

#line 1442
                if((_S358 * wsum_4) < wgt_2)
                {

#line 1442
                    selE_0 = ei_0;

#line 1442
                    phat_1 = q_6;

#line 1442
                    selX_0 = xc_0;

#line 1442
                }
                else
                {

#line 1442
                    selE_0 = selE_1;

#line 1442
                    phat_1 = selPhat_1;

#line 1442
                    selX_0 = selX_1;

#line 1442
                }

#line 1442
                selPhat_0 = wsum_4;

#line 1439
            }
            else
            {

#line 1439
                selE_0 = selE_1;

#line 1439
                phat_1 = selPhat_1;

#line 1439
                selX_0 = selX_1;

#line 1439
                selPhat_0 = wsum_2;

#line 1439
            }

#line 1439
            selE_1 = selE_0;

#line 1439
            selPhat_1 = phat_1;

#line 1439
            selX_1 = selX_0;

#line 1439
            mTotal_2 = mTotal_4;

#line 1439
            wsum_2 = selPhat_0;

#line 1405
            k_4 = k_4 + 1U;

#line 1405
        }

#line 1391
    }

#line 1451
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1452
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1452
    }
    else
    {

#line 1452
        crossFrame_1 = false;

#line 1452
    }

#line 1452
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_7 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S359 = selE_1 - 1U;

#line 1459
        thread float3 wi_5;

#line 1459
        thread float3 g_3;
        thread float dist_3;

#line 1460
        thread float cosi_4;

#line 1460
        thread float plsa_4;

#line 1460
        bool _S360 = restirLight_0(_S359, recv_1, selX_1, p_9, n_10, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_44);

#line 1460
        bool _S361 = occluded_0(p_9, wi_5, dist_3 * 0.99900001287460327f, kernelContext_44);

        (&r_6)->occ_0 = _S361;
        if(!_S361)
        {

#line 1469
            if(hasHistory_1)
            {
                if(kernelContext_44->params_0[int(6)] == 0U)
                {

#line 1471
                    crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1471
                }
                else
                {

#line 1471
                    crossFrame_1 = false;

#line 1471
                }
                uint _S362 = pixel_9 % w_7;

#line 1472
                int nx_8 = int(_S362);
                uint _S363 = pixel_9 / w_7;

#line 1473
                int ny_6 = int(_S363);
                if(crossFrame_1)
                {

#line 1474
                    k_3 = 0U;

#line 1474
                }
                else
                {

#line 1474
                    k_3 = kernelContext_44->params_0[int(85)];

#line 1474
                }
                int _S364 = int(kernelContext_44->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1477
                k_4 = 0U;

#line 1477
                q_6 = mInit_0;
                for(;;)
                {

#line 1478
                    if(k_4 < (1U + k_3))
                    {
                    }
                    else
                    {

#line 1478
                        break;
                    }


                    if(k_4 > 0U)
                    {
                        thread int dx_3;

#line 1484
                        thread int dy_3;
                        bool _S365 = sampleDiskOffset_0(_S364, &nrng_2, &dx_3, &dy_3);

#line 1485
                        if(!_S365)
                        {

#line 1486
                            k_4 = k_4 + 1U;

#line 1478
                            continue;
                        }

#line 1487
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1489
                            hasHistory_1 = true;

#line 1489
                        }
                        else
                        {

#line 1489
                            hasHistory_1 = ny_7 < int(0);

#line 1489
                        }

#line 1489
                        if(hasHistory_1)
                        {

#line 1489
                            _S344 = true;

#line 1489
                        }
                        else
                        {

#line 1489
                            _S344 = nx_9 >= int(w_7);

#line 1489
                        }

#line 1489
                        if(_S344)
                        {

#line 1489
                            _S345 = true;

#line 1489
                        }
                        else
                        {

#line 1489
                            _S345 = ny_7 >= int(kernelContext_44->params_0[int(1)]);

#line 1489
                        }

#line 1489
                        if(_S345)
                        {

#line 1490
                            k_4 = k_4 + 1U;

#line 1478
                            continue;
                        }

#line 1478
                        ny_3 = ny_7;

#line 1478
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1482
                        ny_3 = ny_6;

#line 1482
                        nx_5 = nx_8;

#line 1482
                    }

#line 1492
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1492
                    float _S366 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1493
                        hasHistory_1 = k_4 == 0U;

#line 1493
                    }
                    else
                    {

#line 1493
                        hasHistory_1 = false;

#line 1493
                    }

#line 1493
                    bool _S367 = restirCompatible_0(ro_4, p_9, n_10, pHitT_3, _S366, objMat_3, hasHistory_1, kernelContext_44);

#line 1493
                    if(!_S367)
                    {

#line 1494
                        k_4 = k_4 + 1U;

#line 1478
                        continue;
                    }

#line 1495
                    float _S368 = min(*(kernelContext_44->restir_0+(ro_4 + 5U)), _S337);
                    if(_S368 <= 0.0f)
                    {

#line 1497
                        k_4 = k_4 + 1U;

#line 1478
                        continue;
                    }

#line 1498
                    if(crossFrame_1)
                    {

#line 1498
                        _S344 = k_4 == 0U;

#line 1498
                    }
                    else
                    {

#line 1498
                        _S344 = false;

#line 1498
                    }

#line 1498
                    if(_S344)
                    {

#line 1498
                        selX_0 = p_9;

#line 1498
                    }
                    else
                    {

#line 1498
                        selX_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 8U)), *(kernelContext_44->restir_0+(ro_4 + 9U)), *(kernelContext_44->restir_0+(ro_4 + 10U)));

#line 1498
                    }
                    if(crossFrame_1)
                    {

#line 1499
                        _S345 = k_4 == 0U;

#line 1499
                    }
                    else
                    {

#line 1499
                        _S345 = false;

#line 1499
                    }

#line 1499
                    float3 qn_0;

#line 1499
                    if(_S345)
                    {

#line 1499
                        qn_0 = n_10;

#line 1499
                    }
                    else
                    {

#line 1499
                        qn_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 11U)), *(kernelContext_44->restir_0+(ro_4 + 12U)), *(kernelContext_44->restir_0+(ro_4 + 13U)));

#line 1499
                    }
                    if((length(selX_0 - p_9)) < 9.9999997473787516e-05f)
                    {

#line 1500
                        q_6 = q_6 + _S368;


                        k_4 = k_4 + 1U;

#line 1478
                        continue;
                    }

#line 1505
                    thread float3 qwi_0;

#line 1505
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1506
                    thread float qcosi_0;

#line 1506
                    thread float qplsa_0;

#line 1506
                    bool _S369 = restirLight_0(_S359, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_44);

                    if(_S369)
                    {

#line 1508
                        bool _S370 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_44);

#line 1508
                        _S346 = !_S370;

#line 1508
                    }
                    else
                    {

#line 1508
                        _S346 = false;

#line 1508
                    }

#line 1507
                    if(_S346)
                    {

#line 1507
                        phat_1 = q_6 + _S368;

#line 1507
                    }
                    else
                    {

#line 1507
                        phat_1 = q_6;

#line 1507
                    }

#line 1507
                    q_6 = phat_1;

#line 1478
                    k_4 = k_4 + 1U;

#line 1478
                }

#line 1469
            }
            else
            {

#line 1469
                q_6 = mInit_0;

#line 1469
            }

#line 1514
            float wOut_0 = wsum_2 / max(q_6 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1515
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1515
            }
            else
            {

#line 1515
                hasHistory_1 = false;

#line 1515
            }

#line 1515
            if(hasHistory_1)
            {

#line 1515
                selPhat_1 = wOut_0;

#line 1515
            }
            else
            {

#line 1515
                selPhat_1 = 0.0f;

#line 1515
            }

#line 1515
            (&r_6)->W_0 = selPhat_1;

#line 1463
        }

#line 1457
    }

#line 1518
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_44->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_44->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_44->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_44->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S371 = kernelContext_44->restir_0+(co_2 + 4U);

#line 1523
    if((&r_6)->occ_0)
    {

#line 1523
        selPhat_1 = 0.0f;

#line 1523
    }
    else
    {

#line 1523
        selPhat_1 = (&r_6)->W_0;

#line 1523
    }

#line 1523
    *_S371 = selPhat_1;
    *(kernelContext_44->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 458
float3 envSample_0(float u1_2, float u2_2, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_45)
{
    uint w_8 = kernelContext_45->params_0[int(24)];
    uint h_8 = kernelContext_45->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_45->envMarginal_0, 0U, h_8, u1_2);
    uint i_6 = sampleAlias_0(kernelContext_45->envCond_0, j_4 * w_8 * 2U, w_8, u2_2);
    float phi_2 = ((float(i_6) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 466
    float3 _S372 = envTexel_0(i_6, j_4, kernelContext_45);
    *le_0 = _S372;
    float _S373 = lum_0(_S372);

#line 468
    float _S374 = pf_0(26U, kernelContext_45);

#line 468
    *pdf_0 = _S373 * _S374;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 144
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_46)
{

#line 144
    float _S375 = pf_0(45U, kernelContext_46);

#line 144
    float _S376 = pf_0(46U, kernelContext_46);

#line 144
    float _S377 = pf_0(47U, kernelContext_46);

#line 144
    float _S378 = pf_0(48U, kernelContext_46);

#line 144
    return float4(_S375, _S376, _S377, _S378);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_10, KernelContext_0 thread* kernelContext_47)
{

#line 53
    float4 _S379 = nrcBounds_0(kernelContext_47);

#line 53
    return saturate((p_10 - _S379.xyz) * float3(_S379.w) );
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
void nrcCorner_0(float3 u_5, uint level_1, uint k_5, uint thread* slot_1, float thread* w_9)
{

    float3 s_10 = u_5 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_10);
    float3 t_3 = s_10 - f_0;
    uint _S380 = k_5 & 1U;

#line 47
    uint _S381 = (k_5 >> 1U) & 1U;

#line 47
    uint _S382 = (k_5 >> 2U) & 1U;
    uint3 c_11 = uint3(f_0) + uint3(_S380, _S381, _S382);

#line 48
    float _S383;
    if(_S380 != 0U)
    {

#line 49
        _S383 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S383 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S384;

#line 49
    if(_S381 != 0U)
    {

#line 49
        _S384 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S384 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S385 = _S383 * _S384;

#line 49
    if(_S382 != 0U)
    {

#line 49
        _S383 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S383 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_9 = _S385 * _S383;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_9)
{

#line 55
    float _S386;

#line 55
    if(x_9 > 20.0f)
    {

#line 55
        _S386 = x_9;

#line 55
    }
    else
    {

#line 55
        _S386 = log(1.0f + exp(x_9));

#line 55
    }

#line 55
    return _S386;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_10;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_4;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_11, float3 n_11, KernelContext_0 thread* kernelContext_48)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S387 = nrcUnit_0(p_11, kernelContext_48);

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
        k_6 = 0U;

#line 61
        f0_1 = 0.0f;

#line 61
        float f1_0 = 0.0f;


        for(;;)
        {

#line 64
            if(k_6 < 8U)
            {
            }
            else
            {

#line 64
                break;
            }
            thread uint slot_2;
            thread float w_10;
            nrcCorner_0(_S387, l_3, k_6, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_48->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_48->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S388 = 2U * l_3;

#line 72
        (&a_7)->x_10[_S388] = f0_1;
        (&a_7)->x_10[_S388 + 1U] = f1_0;

#line 61
        l_3 = l_3 + 1U;

#line 61
    }

#line 61
    k_6 = 0U;

#line 75
    for(;;)
    {

#line 75
        if(k_6 < 3U)
        {
        }
        else
        {

#line 75
            break;
        }

#line 76
        (&a_7)->x_10[16U + k_6] = n_11[k_6];

#line 75
        k_6 = k_6 + 1U;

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
        float device* _S389 = kernelContext_48->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S389;
        for(;;)
        {

#line 80
            if(k_6 < 19U)
            {
            }
            else
            {

#line 80
                break;
            }

#line 81
            float s_11 = f0_1 + *(kernelContext_48->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_10[k_6];

#line 80
            k_6 = k_6 + 1U;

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
        float device* _S390 = kernelContext_48->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S390;
        for(;;)
        {

#line 87
            if(k_6 < 32U)
            {
            }
            else
            {

#line 87
                break;
            }

#line 88
            float s_12 = f0_1 + *(kernelContext_48->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_7)->a1_1[k_6];

#line 87
            k_6 = k_6 + 1U;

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
        float device* _S391 = kernelContext_48->restir_0+(526080U + o_6);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S391;
        for(;;)
        {

#line 94
            if(k_6 < 32U)
            {
            }
            else
            {

#line 94
                break;
            }

#line 95
            float s_13 = f0_1 + *(kernelContext_48->restir_0+(525984U + o_6 * 32U + k_6)) * (&a_7)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_13;

#line 94
        }

        (&a_7)->pre3_0[o_6] = f0_1;
        (&a_7)->y_4[o_6] = nrcSoftplus_0(f0_1);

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
    NrcAct_0 _S392 = nrcForward_0(p_12, n_12, kernelContext_49);

#line 102
    return _S392.y_4;
}


#line 282 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S393 = vh_1.x;

#line 285
    float _S394 = vh_1.y;

#line 285
    float lensq_0 = _S393 * _S393 + _S394 * _S394;

#line 285
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 286
        t1_1 = float3(- _S394, _S393, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 286
    }
    else
    {

#line 286
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 286
    }

    float r_7 = sqrt(u1_3);
    float phi_3 = 6.2831854820251465f * u2_3;
    float a_8 = r_7 * cos(phi_3);

    float s_14 = 0.5f * (1.0f + vh_1.z);
    float _S395 = 1.0f - a_8 * a_8;

#line 293
    float b_2 = (1.0f - s_14) * sqrt(_S395) + s_14 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_2)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S395 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_4, float u2_4)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_4, u2_4);
}


#line 1653
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_10, uint sampleIdx_1, KernelContext_0 thread* kernelContext_50)
{

#line 1653
    bool _S396;

#line 1653
    uint k_7;

#line 1653
    bool _S397;

#line 1653
    bool _S398;

#line 1653
    bool chooseEnv_0;

#line 1653
    bool _S399;

#line 1653
    bool _S400;

#line 1653
    bool suits_0;

#line 1653
    bool track_0;

#line 1653
    float dist_4;

#line 1653
    float vv_0;

#line 1653
    float us_0;

#line 1653
    float _S401;

#line 1653
    float _S402;

#line 1653
    float3 wi_6;

#line 1653
    float3 li_0;

#line 1653
    float3 li_1;

#line 1653
    float _S403 = pf_0(20U, kernelContext_50);

#line 1653
    float _S404 = pf_0(21U, kernelContext_50);

#line 1653
    float _S405 = pf_0(22U, kernelContext_50);

    float3 _S406 = float3(_S403, _S404, _S405);

#line 1655
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1656
        alive_0 = kernelContext_50->params_0[int(28)] != 0U;

#line 1656
    }
    else
    {

#line 1656
        alive_0 = false;

#line 1656
    }
    uint _S407 = kernelContext_50->params_0[int(5)];
    uint emitterCount_0 = kernelContext_50->params_0[int(23)];
    bool hasEnv_0 = kernelContext_50->params_0[int(24)] > 0U;

#line 1659
    float wDist_0;

    if(hasEnv_0)
    {

#line 1661
        if(emitterCount_0 > 0U)
        {

#line 1661
            wDist_0 = 0.5f;

#line 1661
        }
        else
        {

#line 1661
            wDist_0 = 1.0f;

#line 1661
        }

#line 1661
    }
    else
    {

#line 1661
        wDist_0 = 0.0f;

#line 1661
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = st_2->rng_0;

#line 1663
    uint cls_5 = st_2->cls_0;

#line 1663
    float3 dir_4 = st_2->dir_0;

#line 1663
    float3 org_4 = st_2->org_0;

#line 1663
    float lambda_1 = st_2->lambda_0;

#line 1663
    uint once_0 = 0U;

#line 1663
    float3 thr_1 = st_2->thr_0;

#line 1670
    for(;;)
    {

#line 1670
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1670
            alive_0 = true;

#line 1670
            break;
        }

#line 1670
        float wB_0;

#line 1670
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1674
                _S396 = depth_4 == 0U;

#line 1674
            }
            else
            {

#line 1674
                _S396 = false;

#line 1674
            }

#line 1674
            if(_S396)
            {

#line 1674
                _S396 = kernelContext_50->params_0[int(36)] != 0U;

#line 1674
            }
            else
            {

#line 1674
                _S396 = false;

#line 1674
            }

#line 1674
            if(_S396)
            {

#line 1674
                restirClear_0(pixel_10, kernelContext_50);

#line 1674
            }


            bool _S408 = depth_4 == 0U;

#line 1677
            if(_S408)
            {

#line 1677
                _S396 = kernelContext_50->params_0[int(42)] != 0U;

#line 1677
            }
            else
            {

#line 1677
                _S396 = false;

#line 1677
            }

#line 1677
            if(_S396)
            {

#line 1677
                alive_0 = false;


                break;
            }

            float3 _S409 = thr_1 * _S406;

#line 1683
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S409, kernelContext_50);
            if(alive_0)
            {

#line 1684
                addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, _S409, kernelContext_50);

#line 1684
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1691
                        _S396 = depth_4 == 1U;

#line 1691
                    }
                    else
                    {

#line 1691
                        _S396 = false;

#line 1691
                    }

#line 1691
                    if(_S396)
                    {

#line 1691
                        wDist_0 = 1.0f;

#line 1691
                    }

#line 1691
                    float _S410 = envPdf_0(dir_4, kernelContext_50);

#line 1691
                    float pl_0 = wDist_0 * _S410;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1693
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1693
                    }
                    else
                    {

#line 1693
                        wDist_0 = 1.0f;

#line 1693
                    }

#line 1693
                    wB_0 = wDist_0;

#line 1689
                }
                else
                {

#line 1689
                    wB_0 = 1.0f;

#line 1689
                }

#line 1695
                if(_S408)
                {

#line 1695
                    float3 _S411 = envRadianceBilinear_0(dir_4, kernelContext_50);

#line 1695
                    envCol_0 = _S411;

#line 1695
                }
                else
                {

#line 1695
                    float3 _S412 = envRadiance_0(dir_4, kernelContext_50);

#line 1695
                    envCol_0 = _S412;

#line 1695
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1696
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, envContrib_0, kernelContext_50);

                if(alive_0)
                {

#line 1698
                    addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, envContrib_0, kernelContext_50);

#line 1698
                }

#line 1686
            }

#line 1686
            alive_0 = false;

#line 1701
            break;
        }

#line 1701
        uint _S413 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S414 = inst_5 + 3U;

#line 1705
        uint instFlags_0 = kernelContext_50->instances_0[_S414] >> 24U;
        bool _S415 = depth_4 == 0U;

#line 1706
        if(_S415)
        {

#line 1706
            _S396 = (instFlags_0 & 32U) != 0U;

#line 1706
        }
        else
        {

#line 1706
            _S396 = false;

#line 1706
        }

#line 1706
        if(_S396)
        {

#line 1706
            alive_0 = false;



            break;
        }

#line 1710
        uint _S416 = hq_0->prim_0;

        uint tri_3 = kernelContext_50->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_50->instances_0[inst_5];
        uint i0_2 = kernelContext_50->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_50->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_50->indices_0[tri_3 + 2U] + vo_3;

#line 1716
        InstXform_0 _S417 = loadInstXform_0(inst_5 + 4U, kernelContext_50);

#line 1716
        float3 _S418 = vertexPos_0(i0_2, kernelContext_50);

#line 1716
        thread InstXform_0 _S419 = _S417;

#line 1716
        float3 _S420 = xformPoint_0(&_S419, _S418);

#line 1716
        float3 _S421 = vertexPos_0(i1_1, kernelContext_50);

#line 1716
        thread InstXform_0 _S422 = _S417;

#line 1716
        float3 _S423 = xformPoint_0(&_S422, _S421);

#line 1716
        float3 _S424 = vertexPos_0(i2_1, kernelContext_50);

#line 1716
        thread InstXform_0 _S425 = _S417;

#line 1716
        float3 _S426 = xformPoint_0(&_S425, _S424);

#line 1722
        float3 e1_1 = _S423 - _S420;
        float3 e2_1 = _S426 - _S420;
        float3 _S427 = cross(e1_1, e2_1);

#line 1724
        float3 nOut_0 = normalize(_S427);
        float3 wo_2 = - dir_4;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1727
            envCol_0 = nOut_0;

#line 1727
        }
        else
        {

#line 1727
            envCol_0 = - nOut_0;

#line 1727
        }

#line 1727
        float _S428 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_4 + dir_4 * float3(_S428) ;

#line 1730
        float b1_2;

#line 1730
        float b2_2;

#line 1736
        if(hq_0->hasBary_0)
        {

            float _S429 = hq_0->bary_0.y;

#line 1739
            b1_2 = hq_0->bary_0.x;

#line 1739
            b2_2 = _S429;

#line 1736
        }
        else
        {

#line 1743
            float3 e3_0 = hit_1 - _S420;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S430 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S431 = dot(e3_0, e1_1);

#line 1748
            float _S432 = dot(e3_0, e2_1);
            float _S433 = (d11_0 * _S432 - d12_0 * _S431) / _S430;

#line 1749
            b1_2 = (d22_0 * _S431 - d12_0 * _S432) / _S430;

#line 1749
            b2_2 = _S433;

#line 1736
        }

#line 1751
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1751
        bool _S434;

#line 1751
        uint lobeCls_0;

#line 1751
        float3 ns_2;

#line 1751
        float3 p_13;

#line 1751
        float3 n_13;

#line 1751
        float3 albedo_3;

        if(kernelContext_50->params_0[int(81)] != 0U)
        {

#line 1753
            float _S435 = opacityAt_0(_S413, _S416, float2(b1_2, b2_2), kernelContext_50);


            if(_S435 < 1.0f)
            {

#line 1756
                float _S436 = Rng_next_0(&rng_6);

#line 1756
                _S434 = _S436 >= _S435;

#line 1756
            }
            else
            {

#line 1756
                _S434 = false;

#line 1756
            }

#line 1756
            if(_S434)
            {
                uint miPass_0 = kernelContext_50->instances_0[inst_5 + 2U] * 48U;
                float volDens_0 = kernelContext_50->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1760
                    alive_0 = volDens_0 > 0.0f;

#line 1760
                }
                else
                {

#line 1760
                    alive_0 = false;

#line 1760
                }

#line 1760
                if(alive_0)
                {

#line 1760
                    alive_0 = outside_1;

#line 1760
                }
                else
                {

#line 1760
                    alive_0 = false;

#line 1760
                }

#line 1760
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_50->materials_0[miPass_0 + 28U], kernelContext_50->materials_0[miPass_0 + 29U], kernelContext_50->materials_0[miPass_0 + 30U]);
                    float3 _S437 = float3(1.0f) ;

#line 1763
                    float3 sigmaA_0 = ((_S437 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S438 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1764
                    k_7 = 0U;

#line 1764
                    ns_2 = _S438;

#line 1764
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1767
                        if(k_7 < 6U)
                        {
                        }
                        else
                        {

#line 1767
                            alive_0 = false;

#line 1767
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

#line 1776
                            bool _S439 = ((&wq_0)->next());

#line 1776
                            if(_S439)
                            {
                            }
                            else
                            {

#line 1776
                                break;
                            }

#line 1776
                        }
                        uint _S440 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1777
                        if(_S440 != 1U)
                        {

#line 1777
                            alive_0 = false;
                            break;
                        }

#line 1779
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S441 = ((&wq_0)->get_committed_instance_id());

#line 1781
                        uint _S442 = ((&wq_0)->get_committed_primitive_id());

#line 1781
                        float2 _S443 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1781
                        float _S444 = opacityAt_0(_S441, _S442, _S443, kernelContext_50);
                        if(_S444 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_4 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_7 = k_7 + 1U;

#line 1785
                            ns_2 = wOrg_0;

#line 1785
                            wDist_0 = wDist_1;

#line 1767
                            continue;
                        }

#line 1767
                        alive_0 = true;

#line 1767
                        wDist_0 = wDist_1;

#line 1788
                        break;
                    }
                    if(alive_0)
                    {

#line 1790
                        p_13 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1790
                    }
                    else
                    {

#line 1790
                        p_13 = float3(0.0f) ;

#line 1790
                    }
                    if(hasEnv_0)
                    {

#line 1791
                        float3 _S445 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_50);

#line 1791
                        n_13 = _S445;

#line 1791
                    }
                    else
                    {

#line 1791
                        n_13 = _S406;

#line 1791
                    }

                    float3 _S446 = float3(0.0f) ;

#line 1793
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1794
                        if(lobeCls_0 < _S407)
                        {
                        }
                        else
                        {

#line 1794
                            albedo_3 = _S446;

#line 1794
                            break;
                        }
                        uint so_1 = lobeCls_0 * 20U;
                        if(kernelContext_50->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 7U])))));
                            float _S447 = sWi_0.y;

#line 1800
                            if(_S447 > 0.0f)
                            {

#line 1800
                                bool _S448 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_50);

#line 1800
                                _S396 = !_S448;

#line 1800
                            }
                            else
                            {

#line 1800
                                _S396 = false;

#line 1800
                            }

#line 1800
                            if(_S396)
                            {

#line 1800
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S447)) , _S446, float3(0.2800000011920929f) );

#line 1800
                            }
                            else
                            {

#line 1800
                                albedo_3 = _S446;

#line 1800
                            }

#line 1805
                            break;
                        }

#line 1794
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1794
                    }

#line 1794
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S437 - p_13) * (volAbs_0 * (float3(0.045000001788139343f)  * n_13 + albedo_3)), kernelContext_50);

#line 1810
                    if(!alive_0)
                    {

#line 1810
                        alive_0 = false;


                        break;
                    }

#line 1813
                    thr_1 = thr_1 * p_13;

#line 1760
                }

#line 1760
                org_4 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1760
                alive_0 = true;

#line 1818
                break;
            }

#line 1753
        }

#line 1821
        float3 _S449 = offsetRayT_0(hit_1, envCol_0, _S428);
        bool _S450 = depth_4 == 1U;

#line 1822
        if(_S450)
        {

#line 1822
            _S434 = st_2->gi_0;

#line 1822
        }
        else
        {

#line 1822
            _S434 = false;

#line 1822
        }

#line 1822
        if(_S434)
        {

            uint _S451 = restirBase_0(pixel_10, kernelContext_50->params_0[int(6)] & 1U);

#line 1825
            k_7 = 0U;
            for(;;)
            {

#line 1826
                if(k_7 < 3U)
                {
                }
                else
                {

#line 1826
                    break;
                }
                *(kernelContext_50->restir_0+(_S451 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_50->restir_0+(_S451 + 19U + k_7)) = envCol_0[k_7];

#line 1826
                k_7 = k_7 + 1U;

#line 1826
            }

#line 1831
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 1822
        }

#line 1822
        float3 _S452 = vertexNormal_0(i0_2, kernelContext_50);

#line 1822
        float3 _S453 = vertexNormal_0(i1_1, kernelContext_50);

#line 1822
        float3 _S454 = vertexNormal_0(i2_1, kernelContext_50);

#line 1822
        float3 _S455 = float3(b0_1) ;

#line 1839
        float3 nsObj_1 = _S455 * _S452 + float3(b1_2)  * _S453 + float3(b2_2)  * _S454;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1841
            thread InstXform_0 _S456 = _S417;

#line 1841
            NormalXform_0 _S457 = makeNormalXform_0(&_S456);

#line 1841
            thread NormalXform_0 _S458 = _S457;

#line 1841
            float3 _S459 = xformNormal_0(&_S458, _S452);

#line 1841
            thread NormalXform_0 _S460 = _S457;

#line 1841
            float3 _S461 = xformNormal_0(&_S460, _S453);

#line 1841
            thread NormalXform_0 _S462 = _S457;

#line 1841
            float3 _S463 = xformNormal_0(&_S462, _S454);

#line 1847
            float3 ns_3 = normalize(_S455 * _S459 + float3(b1_2)  * _S461 + float3(b2_2)  * _S463);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1848
                ns_2 = - ns_3;

#line 1848
            }
            else
            {

#line 1848
                ns_2 = ns_3;

#line 1848
            }

#line 1848
            p_13 = offsetRayT_0(shadingPointOffset_0(hit_1, _S420, _S423, _S426, _S459, _S461, _S463, b1_2, b2_2, envCol_0), envCol_0, _S428);

#line 1841
        }
        else
        {

#line 1841
            ns_2 = nOut_0;

#line 1841
            p_13 = _S449;

#line 1841
        }

#line 1853
        if(outside_1)
        {

#line 1853
            n_13 = ns_2;

#line 1853
        }
        else
        {

#line 1853
            n_13 = - ns_2;

#line 1853
        }


        uint _S464 = inst_5 + 2U;

#line 1856
        uint mi_2 = kernelContext_50->instances_0[_S464] * 48U;
        uint matFlags_0 = (as_type<uint>((kernelContext_50->materials_0[mi_2 + 35U])));
        float3 albedo_4 = float3(kernelContext_50->materials_0[mi_2], kernelContext_50->materials_0[mi_2 + 1U], kernelContext_50->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S465 = 8U * i0_2;
            uint _S466 = 8U * i1_1;
            uint _S467 = 8U * i2_1;

#line 1863
            albedo_3 = albedo_4 * (_S455 * float3(kernelContext_50->uvs_0[_S465 + 4U], kernelContext_50->uvs_0[_S465 + 5U], kernelContext_50->uvs_0[_S465 + 6U]) + float3(b1_2)  * float3(kernelContext_50->uvs_0[_S466 + 4U], kernelContext_50->uvs_0[_S466 + 5U], kernelContext_50->uvs_0[_S466 + 6U]) + float3(b2_2)  * float3(kernelContext_50->uvs_0[_S467 + 4U], kernelContext_50->uvs_0[_S467 + 5U], kernelContext_50->uvs_0[_S467 + 6U]));

#line 1859
        }
        else
        {

#line 1859
            albedo_3 = albedo_4;

#line 1859
        }

#line 1867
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
        uint texIrid_0 = uint(kernelContext_50->materials_0[mi_2 + 46U]);
        uint texIridThick_0 = uint(kernelContext_50->materials_0[mi_2 + 47U]);
        float2 _S468 = float2(1.0f) ;
        float3 _S469 = float3(1.0f) ;
        float3 _S470 = float3(1.0f, 0.5f, 1.0f);

#line 1893
        float3 _S471 = float3(0.0f) ;

#line 1893
        bool _S472;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0) > 0U)
        {

#line 1895
            _S472 = true;

#line 1895
        }
        else
        {

#line 1895
            _S472 = aniso_0 > 9.9999997473787516e-05f;

#line 1895
        }

#line 1895
        bool _S473;

#line 1895
        bool _S474;

#line 1895
        bool hasUvTg_0;

#line 1895
        float texCoatMul_0;

#line 1895
        float texCoatRoughMul_0;

#line 1895
        float texSheenRoughMul_0;

#line 1895
        float texTransMul_0;

#line 1895
        float texSssMul_0;

#line 1895
        float texIridMul_0;

#line 1895
        float texIridThickVal_0;

#line 1895
        float3 albedo_5;

#line 1895
        float3 texEmission_0;

#line 1895
        float3 anisoTexVal_0;

#line 1895
        float3 texSheenColMul_0;

#line 1895
        float3 n_14;

#line 1895
        float3 uvTg_0;

#line 1895
        float2 texRM_0;

#line 1895
        if(_S472)
        {
            uint _S475 = 8U * i0_2;

#line 1897
            float2 uv0_2 = float2(kernelContext_50->uvs_0[_S475], kernelContext_50->uvs_0[_S475 + 1U]);
            uint _S476 = 8U * i1_1;
            uint _S477 = 8U * i2_1;
            float2 _S478 = float2(kernelContext_50->uvs_0[_S476], kernelContext_50->uvs_0[_S476 + 1U]) - uv0_2;

#line 1900
            float2 _S479 = float2(kernelContext_50->uvs_0[_S477], kernelContext_50->uvs_0[_S477 + 1U]) - uv0_2;

#line 1900
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S478 + float2(b2_2)  * _S479;


            float _S480 = _S478.x;

#line 1903
            float _S481 = _S479.y;

#line 1903
            float _S482 = _S480 * _S481;

#line 1903
            float _S483 = _S478.y;

#line 1903
            float _S484 = _S479.x;

#line 1903
            float uvPerWorld_0 = sqrt(abs(_S482 - _S483 * _S484) / max(length(_S427), 9.99999968265522539e-21f));
            float _S485 = st_2->pathLen_0;

#line 1904
            float _S486 = pf_0(27U, kernelContext_50);

#line 1904
            float footprint_1 = _S485 * _S486 / max(abs(dot(nOut_0, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_50->uvs_0[_S475 + 2U], kernelContext_50->uvs_0[_S475 + 3U]);

#line 1910
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_50->uvs_0[_S476 + 2U], kernelContext_50->uvs_0[_S476 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_50->uvs_0[_S477 + 2U], kernelContext_50->uvs_0[_S477 + 3U]) - u10_0);

#line 1908
                }
                else
                {

#line 1908
                    texRM_0 = uv_2;

#line 1908
                }

#line 1908
                float3 _S487 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_50);

#line 1908
                albedo_5 = albedo_3 * _S487;

#line 1905
            }
            else
            {

#line 1905
                albedo_5 = albedo_3;

#line 1905
            }

#line 1917
            if(texMR_0 > 0U)
            {

#line 1917
                float3 _S488 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1917
                texRM_0 = _S488.yz;

#line 1917
            }
            else
            {

#line 1917
                texRM_0 = _S468;

#line 1917
            }

            if(texEm_0 > 0U)
            {

#line 1919
                float3 _S489 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1919
                texEmission_0 = _S489;

#line 1919
            }
            else
            {

#line 1919
                texEmission_0 = _S469;

#line 1919
            }

            if(texAniso_0 > 0U)
            {

#line 1921
                float3 _S490 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1921
                anisoTexVal_0 = _S490;

#line 1921
            }
            else
            {

#line 1921
                anisoTexVal_0 = _S470;

#line 1921
            }

            if(texCoat_0 > 0U)
            {

#line 1923
                float3 _S491 = sampleTexture_0(texCoat_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1923
                texCoatMul_0 = _S491.x;

#line 1923
            }
            else
            {

#line 1923
                texCoatMul_0 = 1.0f;

#line 1923
            }

            if(texCoatRough_0 > 0U)
            {

#line 1925
                float3 _S492 = sampleTexture_0(texCoatRough_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1925
                texCoatRoughMul_0 = _S492.y;

#line 1925
            }
            else
            {

#line 1925
                texCoatRoughMul_0 = 1.0f;

#line 1925
            }

            if(texSheenCol_0 > 0U)
            {

#line 1927
                float3 _S493 = sampleTexture_0(texSheenCol_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1927
                texSheenColMul_0 = _S493;

#line 1927
            }
            else
            {

#line 1927
                texSheenColMul_0 = _S469;

#line 1927
            }

            if(texSheenRough_0 > 0U)
            {

#line 1929
                float3 _S494 = sampleTexture_0(texSheenRough_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1929
                texSheenRoughMul_0 = _S494.x;

#line 1929
            }
            else
            {

#line 1929
                texSheenRoughMul_0 = 1.0f;

#line 1929
            }

            if(texTrans_0 > 0U)
            {

#line 1931
                float3 _S495 = sampleTexture_0(texTrans_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1931
                texTransMul_0 = _S495.x;

#line 1931
            }
            else
            {

#line 1931
                texTransMul_0 = 1.0f;

#line 1931
            }

            if(texSss_0 > 0U)
            {

#line 1933
                float3 _S496 = sampleTexture_0(texSss_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1933
                texSssMul_0 = _S496.x;

#line 1933
            }
            else
            {

#line 1933
                texSssMul_0 = 1.0f;

#line 1933
            }

            if(texIrid_0 > 0U)
            {

#line 1935
                float3 _S497 = sampleTexture_0(texIrid_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1935
                texIridMul_0 = _S497.x;

#line 1935
            }
            else
            {

#line 1935
                texIridMul_0 = 1.0f;

#line 1935
            }

            if(texIridThick_0 > 0U)
            {

#line 1937
                float3 _S498 = sampleTexture_0(texIridThick_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1937
                texIridThickVal_0 = _S498.y;

#line 1937
            }
            else
            {

#line 1937
                texIridThickVal_0 = 1.0f;

#line 1937
            }

            bool _S499 = texNm_1 > 0U;

#line 1939
            if(_S499)
            {

#line 1939
                _S473 = true;

#line 1939
            }
            else
            {

#line 1939
                _S473 = aniso_0 > 9.9999997473787516e-05f;

#line 1939
            }

#line 1939
            if(_S473)
            {

                float det_1 = _S482 - _S484 * _S483;

#line 1942
                float3 _S500 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S481)  - e2_1 * float3(_S483) ) / _S500;
                float3 dPdv_1 = (e2_1 * float3(_S480)  - e1_1 * float3(_S484) ) / _S500;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1946
                    _S474 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1946
                }
                else
                {

#line 1946
                    _S474 = false;

#line 1946
                }

#line 1946
                if(_S474)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S499)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1954
                            n_14 = - bt_2;

#line 1954
                        }
                        else
                        {

#line 1954
                            n_14 = bt_2;

#line 1954
                        }

#line 1954
                        float3 _S501 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_50);

                        float3 nt_1 = _S501 * float3(2.0f)  - float3(1.0f) ;
                        uint _S502 = mi_2 + 14U;

#line 1957
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_50->materials_0[_S502]))  * tg_3 + float3((nt_1.y * kernelContext_50->materials_0[_S502]))  * n_14 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1958
                            uvTg_0 = ns_4;

#line 1958
                        }
                        else
                        {

#line 1958
                            uvTg_0 = - ns_4;

#line 1958
                        }

#line 1958
                        n_14 = uvTg_0;

#line 1951
                    }
                    else
                    {

#line 1951
                        n_14 = n_13;

#line 1951
                    }

#line 1951
                    hasUvTg_0 = true;

#line 1951
                    uvTg_0 = tg_3;

#line 1946
                }
                else
                {

#line 1946
                    n_14 = n_13;

#line 1946
                    hasUvTg_0 = false;

#line 1946
                    uvTg_0 = _S471;

#line 1946
                }

#line 1939
            }
            else
            {

#line 1939
                n_14 = n_13;

#line 1939
                hasUvTg_0 = false;

#line 1939
                uvTg_0 = _S471;

#line 1939
            }

#line 1895
        }
        else
        {

#line 1895
            n_14 = n_13;

#line 1895
            texEmission_0 = _S469;

#line 1895
            texRM_0 = _S468;

#line 1895
            texTransMul_0 = 1.0f;

#line 1895
            texSssMul_0 = 1.0f;

#line 1895
            hasUvTg_0 = false;

#line 1895
            uvTg_0 = _S471;

#line 1895
            anisoTexVal_0 = _S470;

#line 1895
            texCoatMul_0 = 1.0f;

#line 1895
            texCoatRoughMul_0 = 1.0f;

#line 1895
            texSheenColMul_0 = _S469;

#line 1895
            texSheenRoughMul_0 = 1.0f;

#line 1895
            texIridMul_0 = 1.0f;

#line 1895
            texIridThickVal_0 = 1.0f;

#line 1895
            albedo_5 = albedo_3;

#line 1895
        }

#line 1965
        float woN_0 = dot(n_14, wo_2);

#line 1965
        float3 n_15;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1966
            n_15 = normalize(n_14 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1966
        }
        else
        {

#line 1966
            n_15 = n_14;

#line 1966
        }


        float3 _S503 = float3(kernelContext_50->materials_0[mi_2 + 3U], kernelContext_50->materials_0[mi_2 + 4U], kernelContext_50->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1971
            uint _S504 = emitMask_0(_S413, kernelContext_50);

#line 1971
            uint _S505 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_50);

#line 1971
            _S473 = (_S504 & _S505) == 0U;

#line 1971
        }
        else
        {

#line 1971
            _S473 = false;

#line 1971
        }

#line 1971
        float3 le_1;

#line 1971
        if(_S473)
        {

#line 1971
            le_1 = _S471;

#line 1971
        }
        else
        {

#line 1971
            le_1 = _S503;

#line 1971
        }

#line 1971
        float3 _S506 = float3(0.0f) ;

#line 1971
        float lambda_2;

        if(any(le_1 > _S506))
        {

            uint eb_0 = kernelContext_50->instances_0[_S414] & 16777215U;

            bool _S507 = eb_0 != 0U;

#line 1978
            if(_S507)
            {
                uint e_2 = (eb_0 - 1U + _S416) * 16U;
                float _S508 = max(abs(dot(nOut_0, dir_4)), 9.9999997473787516e-05f);
                float _S509 = areaSpreadFactor_0(_S508, kernelContext_50->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1985
                        _S474 = _S450;

#line 1985
                    }
                    else
                    {

#line 1985
                        _S474 = false;

#line 1985
                    }

#line 1985
                    if(_S474)
                    {

#line 1985
                        wB_0 = 1.0f;

#line 1985
                    }
                    else
                    {

#line 1985
                        wB_0 = 1.0f - wDist_0;

#line 1985
                    }

#line 1985
                    float pl_1 = wB_0 * kernelContext_50->emitters_0[e_2 + 13U] * _S428 * _S428 / (kernelContext_50->emitters_0[e_2 + 12U] * _S508);

#line 1985
                    wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1983
                }
                else
                {

#line 1983
                    wB_0 = 1.0f;

#line 1983
                }

#line 1975
                float _S510 = wB_0;

#line 1975
                wB_0 = _S509;

#line 1975
                lambda_2 = _S510;


            }
            else
            {

#line 1978
                wB_0 = 1.0f;

#line 1978
                lambda_2 = 1.0f;

#line 1978
            }

#line 1990
            float3 emitContrib_0 = thr_1 * (le_1 * float3(wB_0) ) * float3(lambda_2) ;

#line 1990
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, emitContrib_0, kernelContext_50);

            if(alive_0)
            {
                if(_S507)
                {

#line 1994
                    k_7 = emitterLightGroup_0(kernelContext_50->emitters_0[(eb_0 - 1U + _S416) * 16U + 15U]);

#line 1994
                }
                else
                {

#line 1994
                    k_7 = 0U;

#line 1994
                }

#line 1994
                addLightGroup_0(pixel_10, k_7, emitContrib_0, kernelContext_50);

#line 1992
            }

#line 1997
            if(_S450)
            {

#line 1997
                _S474 = st_2->gi_0;

#line 1997
            }
            else
            {

#line 1997
                _S474 = false;

#line 1997
            }

#line 1997
            if(_S474)
            {


                uint _S511 = restirScratch_0(pixel_10) + 18U;

#line 2001
                k_7 = 0U;
                for(;;)
                {

#line 2002
                    if(k_7 < 3U)
                    {
                    }
                    else
                    {

#line 2002
                        break;
                    }

#line 2003
                    float device* _S512 = kernelContext_50->restir_0+(_S511 + k_7);

#line 2003
                    *_S512 = *_S512 + emitContrib_0[k_7];

#line 2002
                    k_7 = k_7 + 1U;

#line 2002
                }

#line 1997
            }

#line 1973
        }

#line 2006
        float metallic_3 = kernelContext_50->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_50->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = clamp(kernelContext_50->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);
        float ior_3 = kernelContext_50->materials_0[mi_2 + 9U];
        float dispersion_1 = kernelContext_50->materials_0[mi_2 + 21U];
        if(dispersion_1 > 0.0f)
        {

#line 2011
            _S474 = transmission_2 > 0.0f;

#line 2011
        }
        else
        {

#line 2011
            _S474 = false;

#line 2011
        }

#line 2011
        float3 thr_2;

#line 2011
        if(_S474)
        {

#line 2017
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_50->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_3 = thr_1 * spectralWeight_0(lambda_3);

#line 2022
                wB_0 = lambda_3;

#line 2022
                thr_2 = thr_3;

#line 2017
            }
            else
            {

#line 2017
                wB_0 = lambda_1;

#line 2017
                thr_2 = thr_1;

#line 2017
            }

#line 1668
            float _S513 = wB_0;

#line 1668
            wB_0 = dispersiveIor_0(ior_3, dispersion_1, wB_0);

#line 1668
            lambda_2 = _S513;

#line 2011
        }
        else
        {

#line 2011
            wB_0 = ior_3;

#line 2011
            lambda_2 = lambda_1;

#line 2011
            thr_2 = thr_1;

#line 2011
        }

#line 2011
        bool _S514;

#line 2028
        if(_S450)
        {

#line 2028
            _S514 = st_2->gi_0;

#line 2028
        }
        else
        {

#line 2028
            _S514 = false;

#line 2028
        }

#line 2028
        bool _S515;

#line 2028
        if(_S514)
        {

#line 2028
            _S515 = transmission_2 > 0.0f;

#line 2028
        }
        else
        {

#line 2028
            _S515 = false;

#line 2028
        }

#line 2028
        if(_S515)
        {

#line 2029
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2028
        }

        float _S516 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2030
        float eta_3;
        if(outside_1)
        {

#line 2031
            eta_3 = wB_0;

#line 2031
        }
        else
        {

#line 2031
            eta_3 = 1.0f / wB_0;

#line 2031
        }

#line 2031
        float sss_0;

        if(sssCompiled_0)
        {

#line 2033
            sss_0 = clamp(kernelContext_50->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2033
        }
        else
        {

#line 2033
            sss_0 = 0.0f;

#line 2033
        }

#line 2033
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 2034
            sssRad_1 = float3(kernelContext_50->materials_0[mi_2 + 25U], kernelContext_50->materials_0[mi_2 + 26U], kernelContext_50->materials_0[mi_2 + 27U]);

#line 2034
        }
        else
        {

#line 2034
            sssRad_1 = _S471;

#line 2034
        }
        float _S517 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 2035
        bool _S518;
        if(sssCompiled_0)
        {

#line 2036
            _S518 = outside_1;

#line 2036
        }
        else
        {

#line 2036
            _S518 = false;

#line 2036
        }

#line 2036
        bool _S519;

#line 2036
        if(_S518)
        {

#line 2036
            _S519 = sss_0 > 0.0010000000474974513f;

#line 2036
        }
        else
        {

#line 2036
            _S519 = false;

#line 2036
        }

#line 2036
        bool _S520;

#line 2036
        if(_S519)
        {

#line 2036
            _S520 = _S517 > 9.9999997473787516e-06f;

#line 2036
        }
        else
        {

#line 2036
            _S520 = false;

#line 2036
        }

#line 2036
        bool _S521;

#line 2036
        if(_S520)
        {

#line 2036
            _S521 = metallic_3 < 0.99900001287460327f;

#line 2036
        }
        else
        {

#line 2036
            _S521 = false;

#line 2036
        }

#line 2036
        bool useRwSss_0;

#line 2036
        if(_S521)
        {

#line 2036
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 2036
        }
        else
        {

#line 2036
            useRwSss_0 = false;

#line 2036
        }

#line 2036
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2037
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2037
        }
        else
        {

#line 2037
            sssEff_0 = 0.0f;

#line 2037
        }

        thread float3 T_2;

#line 2039
        thread float3 B_2;

#line 2039
        float alphaX_1;

#line 2039
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_15 * float3(dot(n_15, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S522 = normalize(tg_4);

#line 2049
                    T_2 = _S522;
                    B_2 = cross(n_15, _S522);

#line 2047
                }
                else
                {

#line 2054
                    basis_0(n_15, &T_2, &B_2);

#line 2047
                }

#line 2044
            }
            else
            {

#line 2059
                basis_0(n_15, &T_2, &B_2);

#line 2044
            }

#line 2061
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S523 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S524 = mapDir_1.x;

#line 2071
                    float _S525 = mapDir_1.y;

#line 2071
                    qLobe_0 = float2(cs_1 * _S524 - sn_0 * _S525, sn_0 * _S524 + cs_1 * _S525);

#line 2068
                }
                else
                {

#line 2068
                    qLobe_0 = _S523;

#line 2068
                }

#line 2068
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2064
            }
            else
            {

#line 2064
                qLobe_0 = _S523;

#line 2064
                alphaX_1 = aniso_0;

#line 2064
            }

#line 2075
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_15, tRot_0);

#line 2077
            alphaX_1 = max(mix(_S516, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2042
        }
        else
        {

#line 2083
            basis_0(n_15, &T_2, &B_2);

#line 2083
            alphaX_1 = _S516;

#line 2042
        }

#line 2085
        float _S526 = max(dot(wo_2, n_15), 9.9999997473787516e-05f);

#line 2085
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S526);
        float fSel_1 = fresnelDielectric_0(_S526, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_3;
        (&surf_3)->alpha_1 = _S516;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S516;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_2 = wB_0;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S516 * _S516));

#line 2097
        bool _S527;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2098
            _S527 = transmission_2 < 1.0f;

#line 2098
        }
        else
        {

#line 2098
            _S527 = false;

#line 2098
        }

#line 2098
        float _S528;
        if(_S527)
        {

#line 2099
            float _S529 = ggxAlbedo_0(_S526, alphaEff_0, kernelContext_50);

#line 2099
            _S528 = fSel_1 * _S529;

#line 2099
        }
        else
        {

#line 2099
            _S528 = fSel_1;

#line 2099
        }

#line 2098
        (&surf_3)->fSelEval_0 = _S528;

#line 2103
        (&surf_3)->tComp_0 = 1.0f;

#line 2103
        bool _S530;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2104
            _S530 = transmission_2 > 0.0f;

#line 2104
        }
        else
        {

#line 2104
            _S530 = false;

#line 2104
        }

#line 2104
        bool _S531;

#line 2104
        if(_S530)
        {

#line 2104
            _S531 = rough_1 > 0.0f;

#line 2104
        }
        else
        {

#line 2104
            _S531 = false;

#line 2104
        }

#line 2104
        if(_S531)
        {

#line 2104
            float _S532 = dielectricAlbedo_0(_S526, rough_1, wB_0, outside_1, kernelContext_50);
            (&surf_3)->tComp_0 = 1.0f / max(_S532, 0.10000000149011612f);

#line 2104
        }

#line 2104
        float _S533;


        if(outside_1)
        {

#line 2107
            _S533 = clamp(kernelContext_50->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2107
        }
        else
        {

#line 2107
            _S533 = 0.0f;

#line 2107
        }

#line 2107
        (&surf_3)->coat_0 = _S533;
        float coatR_0 = clamp(kernelContext_50->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
        (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S526, 1.5f);
        (&surf_3)->coatP_0 = _S533 * coatF_0;

#line 2111
        bool _S534;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2112
            _S534 = ((&surf_3)->coat_0) > 0.0f;

#line 2112
        }
        else
        {

#line 2112
            _S534 = false;

#line 2112
        }

#line 2112
        float _S535;
        if(_S534)
        {

#line 2113
            float _S536 = ggxAlbedo_0(_S526, (&surf_3)->coatAlpha_0, kernelContext_50);

#line 2113
            _S535 = (&surf_3)->coatP_0 * _S536;

#line 2113
        }
        else
        {

#line 2113
            _S535 = (&surf_3)->coatP_0;

#line 2113
        }

#line 2112
        (&surf_3)->coatAtten_0 = _S535;

#line 2112
        float3 _S537;


        if(outside_1)
        {

#line 2115
            _S537 = float3(kernelContext_50->materials_0[mi_2 + 18U], kernelContext_50->materials_0[mi_2 + 19U], kernelContext_50->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2115
        }
        else
        {

#line 2115
            _S537 = _S471;

#line 2115
        }

#line 2115
        (&surf_3)->sheenColor_0 = _S537;
        float _S538 = max(_S537.x, max(_S537.y, _S537.z));
        float _S539 = max(kernelContext_50->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S539 * _S539;

#line 2118
        float _S540;
        if(_S538 > 0.0f)
        {

#line 2119
            float _S541 = sheenAlbedo_0(_S526, _S539, kernelContext_50);

#line 2119
            _S540 = _S538 * _S541;

#line 2119
        }
        else
        {

#line 2119
            _S540 = 0.0f;

#line 2119
        }

#line 2119
        (&surf_3)->sheenP_0 = _S540;

#line 2119
        float _S542;
        if(outside_1)
        {

#line 2120
            _S542 = clamp(kernelContext_50->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 2120
        }
        else
        {

#line 2120
            _S542 = 0.0f;

#line 2120
        }

#line 2120
        (&surf_3)->iridescence_0 = _S542;
        (&surf_3)->iridescenceIor_0 = max(kernelContext_50->materials_0[mi_2 + 43U], 1.0f);
        (&surf_3)->iridescenceThickness_0 = mix(kernelContext_50->materials_0[mi_2 + 44U], kernelContext_50->materials_0[mi_2 + 45U], texIridThickVal_0);

#line 2122
        bool _S543;
        if(_S542 > 0.0f)
        {

#line 2123
            _S543 = metallic_3 < 1.0f;

#line 2123
        }
        else
        {

#line 2123
            _S543 = false;

#line 2123
        }

#line 2123
        bool _S544;

#line 2123
        if(_S543)
        {

#line 2123
            _S544 = transmission_2 < 1.0f;

#line 2123
        }
        else
        {

#line 2123
            _S544 = false;

#line 2123
        }

#line 2123
        float fSel_2;

#line 2123
        if(_S544)
        {
            float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S526, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 0.0f, albedo_5);

            float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
            (&surf_3)->fSel_0 = fSel_3;
            if(kernelContext_50->params_0[int(29)] != 0U)
            {

#line 2129
                float _S545 = ggxAlbedo_0(_S526, alphaEff_0, kernelContext_50);

#line 2129
                fSel_2 = fSel_3 * _S545;

#line 2129
            }
            else
            {

#line 2129
                fSel_2 = fSel_3;

#line 2129
            }

#line 2129
            (&surf_3)->fSelEval_0 = fSel_2;

#line 2129
            fSel_2 = fSel_3;

#line 2123
        }
        else
        {

#line 2123
            fSel_2 = fSel_1;

#line 2123
        }

#line 2123
        bool _S546;

#line 2137
        if(sssCompiled_0)
        {

#line 2137
            _S546 = sssEff_0 > 0.0f;

#line 2137
        }
        else
        {

#line 2137
            _S546 = false;

#line 2137
        }

#line 2137
        float metallic_4;

#line 2137
        float transmission_3;

#line 2137
        float diffSurfaceShare_0;

#line 2137
        float neeSurfaceScale_0;

#line 2137
        float fSel_4;

#line 2137
        float pSssBranch_0;

#line 2137
        float3 p_14;

#line 2137
        float3 n_16;

#line 2137
        float3 woL_8;

#line 2137
        float3 ng_2;

#line 2137
        float3 hit_2;

#line 2137
        float3 thr_4;

#line 2137
        float3 albedo_6;

#line 2137
        if(_S546)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_3) * (1.0f - transmission_2) * (1.0f - fSel_2) * sssEff_0;
            float _S547 = Rng_next_0(&rng_6);

#line 2141
            if(_S547 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2143
                thread float3 ngExit_1;

#line 2143
                thread float3 nExit_1;

#line 2143
                thread float3 rwThr_1;

#line 2143
                bool _S548 = randomWalkSss_0(_S413, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_50);
                if(!_S548)
                {

#line 2144
                    lambda_1 = lambda_2;

#line 2144
                    alive_0 = false;

#line 2144
                    thr_1 = thr_2;
                    break;
                }


                float3 _S549 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S550 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2157
                (&surf_3)->albedo_2 = _S469;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S471;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2167
                metallic_4 = 0.0f;

#line 2167
                transmission_3 = 0.0f;

#line 2167
                p_14 = _S549;

#line 2167
                n_16 = nExit_1;

#line 2167
                woL_8 = _S550;

#line 2167
                diffSurfaceShare_0 = 1.0f;

#line 2167
                neeSurfaceScale_0 = 1.0f;

#line 2167
                ng_2 = ngExit_1;

#line 2167
                hit_2 = pExit_1;

#line 2167
                fSel_4 = 0.0f;

#line 2167
                pSssBranch_0 = 0.0f;

#line 2167
                thr_4 = thr_5;

#line 2167
                albedo_6 = _S469;

#line 2141
            }
            else
            {

#line 2172
                float _S551 = 1.0f - sssEff_0;
                float _S552 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2173
                metallic_4 = metallic_3;

#line 2173
                transmission_3 = transmission_2;

#line 2173
                p_14 = p_13;

#line 2173
                n_16 = n_15;

#line 2173
                woL_8 = woL_7;

#line 2173
                diffSurfaceShare_0 = _S551;

#line 2173
                neeSurfaceScale_0 = _S552;

#line 2173
                ng_2 = envCol_0;

#line 2173
                hit_2 = hit_1;

#line 2173
                fSel_4 = fSel_2;

#line 2173
                pSssBranch_0 = pSssBranch_1;

#line 2173
                thr_4 = thr_2;

#line 2173
                albedo_6 = albedo_5;

#line 2141
            }

#line 2137
        }
        else
        {

#line 2137
            metallic_4 = metallic_3;

#line 2137
            transmission_3 = transmission_2;

#line 2137
            p_14 = p_13;

#line 2137
            n_16 = n_15;

#line 2137
            woL_8 = woL_7;

#line 2137
            diffSurfaceShare_0 = 1.0f;

#line 2137
            neeSurfaceScale_0 = 1.0f;

#line 2137
            ng_2 = envCol_0;

#line 2137
            hit_2 = hit_1;

#line 2137
            fSel_4 = fSel_2;

#line 2137
            pSssBranch_0 = 0.0f;

#line 2137
            thr_4 = thr_2;

#line 2137
            albedo_6 = albedo_5;

#line 2137
        }

#line 2137
        bool _S553;

#line 2179
        if(nrcCompiled_0)
        {

#line 2179
            _S553 = kernelContext_50->params_0[int(44)] != 0U;

#line 2179
        }
        else
        {

#line 2179
            _S553 = false;

#line 2179
        }

#line 2179
        bool _S554;

#line 2179
        if(_S553)
        {

#line 2179
            _S554 = _S450;

#line 2179
        }
        else
        {

#line 2179
            _S554 = false;

#line 2179
        }

#line 2179
        bool _S555;

#line 2179
        if(_S554)
        {

#line 2179
            _S555 = cls_5 == 0U;

#line 2179
        }
        else
        {

#line 2179
            _S555 = false;

#line 2179
        }

#line 2179
        bool _S556;

#line 2179
        if(_S555)
        {

#line 2179
            _S556 = !st_2->gi_0;

#line 2179
        }
        else
        {

#line 2179
            _S556 = false;

#line 2179
        }

#line 2179
        bool _S557;

#line 2179
        if(_S556)
        {

#line 2179
            bool _S558 = nrcFallback_0(pixel_10, kernelContext_50);

#line 2179
            _S557 = !_S558;

#line 2179
        }
        else
        {

#line 2179
            _S557 = false;

#line 2179
        }

#line 2179
        bool _S559;
        if(_S557)
        {

#line 2180
            _S559 = metallic_4 == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S559 = false;

#line 2180
        }

#line 2180
        bool _S560;

#line 2180
        if(_S559)
        {

#line 2180
            _S560 = transmission_3 == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S560 = false;

#line 2180
        }

#line 2180
        bool _S561;

#line 2180
        if(_S560)
        {

#line 2180
            _S561 = ((&surf_3)->coat_0) == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S561 = false;

#line 2180
        }

#line 2180
        bool _S562;

#line 2180
        if(_S561)
        {

#line 2180
            _S562 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2180
        }
        else
        {

#line 2180
            _S562 = false;

#line 2180
        }

#line 2180
        bool nrcCut_0;

#line 2180
        if(_S562)
        {

#line 2180
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2180
        }
        else
        {

#line 2180
            nrcCut_0 = false;

#line 2180
        }

#line 2180
        k_7 = 0U;



        for(;;)
        {

#line 2184
            if(k_7 < _S407)
            {
            }
            else
            {

#line 2184
                break;
            }
            uint o_7 = k_7 * 20U;
            float3 col_0 = float3((as_type<float>((kernelContext_50->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_50->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_50->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 2191
                if(alive_0)
                {

#line 2191
                    _S397 = _S415;

#line 2191
                }
                else
                {

#line 2191
                    _S397 = false;

#line 2191
                }

#line 2191
                _S397 = !_S397;

#line 2191
            }
            else
            {

#line 2191
                _S397 = false;

#line 2191
            }

#line 2191
            if(_S397)
            {

#line 2192
                k_7 = k_7 + 1U;

#line 2184
                continue;
            }

#line 2194
            uint _S563 = kernelContext_50->lights_0[o_7 + 14U];

#line 2194
            uint _S564 = recvMask_0(_S413, kernelContext_50);

#line 2194
            if((_S563 & _S564) == 0U)
            {

#line 2195
                k_7 = k_7 + 1U;

#line 2184
                continue;
            }

#line 2196
            float lRadius_0 = (as_type<float>((kernelContext_50->lights_0[o_7 + 16U])));



            if(kernelContext_50->lights_0[o_7] == 1U)
            {

#line 2200
                _S398 = true;

#line 2200
            }
            else
            {

#line 2200
                _S398 = virt_0;

#line 2200
            }

#line 2200
            if(_S398)
            {
                float3 wi_7 = - normalize(vec_0);
                if(kernelContext_50->lights_0[o_7] == 1U)
                {

#line 2203
                    chooseEnv_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 2203
                }
                else
                {

#line 2203
                    chooseEnv_0 = false;

#line 2203
                }

#line 2203
                if(chooseEnv_0)
                {
                    float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                    float u1_5 = Rng_next_0(&rng_6);
                    float u2_5 = Rng_next_0(&rng_6);
                    float cosT_3 = mix(cosMax_0, 1.0f, u1_5);
                    float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                    float phi_4 = 6.2831854820251465f * u2_5;
                    thread float3 lt_0;

#line 2211
                    thread float3 lb_0;
                    basis_0(wi_7, &lt_0, &lb_0);

#line 2212
                    wi_6 = normalize(lt_0 * float3((cos(phi_4) * sinT_1))  + lb_0 * float3((sin(phi_4) * sinT_1))  + wi_7 * float3(cosT_3) );

#line 2203
                }
                else
                {

#line 2203
                    wi_6 = wi_7;

#line 2203
                }

#line 2203
                dist_4 = 1.00000001504746622e+30f;

#line 2203
                li_0 = col_0;

#line 2200
            }
            else
            {

#line 2220
                float3 toL_1 = vec_0 - p_14;
                float _S565 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                float dist_5 = sqrt(_S565);
                float3 wi_8 = toL_1 / float3(dist_5) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 2224
                    chooseEnv_0 = dist_5 > lRadius_0;

#line 2224
                }
                else
                {

#line 2224
                    chooseEnv_0 = false;

#line 2224
                }

#line 2224
                if(chooseEnv_0)
                {
                    float _S566 = Rng_next_0(&rng_6);

#line 2226
                    float r_8 = lRadius_0 * sqrt(_S566);
                    float _S567 = Rng_next_0(&rng_6);

#line 2227
                    float phi_5 = 6.2831854820251465f * _S567;
                    thread float3 lt_1;

#line 2228
                    thread float3 lb_1;
                    basis_0(wi_8, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_5))  + lb_1 * float3(sin(phi_5)) ) * float3(r_8)  - p_14;

                    float dist_6 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2233
                    wi_6 = toS_0 / float3(dist_6) ;

#line 2233
                    dist_4 = dist_6;

#line 2224
                }
                else
                {

#line 2224
                    wi_6 = wi_8;

#line 2224
                    dist_4 = dist_5;

#line 2224
                }

#line 2236
                float3 li_2 = col_0 / float3(_S565) ;
                uint _S568 = o_7 + 15U;

#line 2237
                if(kernelContext_50->lights_0[_S568] != 0U)
                {

#line 2237
                    float _S569 = iesFactor_0(kernelContext_50->lights_0[_S568] - 1U, - wi_6, kernelContext_50);

#line 2237
                    li_0 = li_2 * float3(_S569) ;

#line 2237
                }
                else
                {

#line 2237
                    li_0 = li_2;

#line 2237
                }

                if(kernelContext_50->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_50->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 10U])))), - wi_6) * (as_type<float>((kernelContext_50->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_50->lights_0[o_7 + 12U]))));

#line 2242
                    li_1 = li_0 * float3((att_0 * att_0)) ;

#line 2239
                }
                else
                {

#line 2239
                    li_1 = li_0;

#line 2239
                }

#line 2239
                li_0 = li_1;

#line 2200
            }

#line 2246
            float c_12 = dot(n_16, wi_6);
            if(c_12 > 0.0f)
            {

#line 2247
                bool _S570 = occluded_0(p_14, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_50);


                if(alive_0)
                {

#line 2250
                    track_0 = _S415;

#line 2250
                }
                else
                {

#line 2250
                    track_0 = false;

#line 2250
                }
                bool _S571 = !_S570;

#line 2251
                if(_S571)
                {

#line 2251
                    chooseEnv_0 = true;

#line 2251
                }
                else
                {

#line 2251
                    chooseEnv_0 = track_0;

#line 2251
                }

#line 2251
                if(chooseEnv_0)
                {
                    float3 _S572 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2253
                    thread Surface_0 _S573 = surf_3;

#line 2253
                    Lobes_0 _S574 = evalLobes_0(&_S573, woL_8, _S572, kernelContext_50);

#line 2253
                    thread Lobes_0 l_4 = _S574;
                    float3 _S575 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2254
                    (&l_4)->diffuse_0 = _S575;
                    float3 cd_1 = thr_4 * _S575 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S571)
                    {

#line 2257
                        _S399 = !virt_0;

#line 2257
                    }
                    else
                    {

#line 2257
                        _S399 = false;

#line 2257
                    }

#line 2257
                    if(_S399)
                    {

#line 2257
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_50);

#line 2257
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2261
                            vv_0 = 0.0f;

#line 2261
                        }
                        else
                        {

#line 2261
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2261
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S570)
                        {

#line 2263
                            us_0 = 0.0f;

#line 2263
                        }
                        else
                        {

#line 2263
                            us_0 = vv_0;

#line 2263
                        }

#line 2263
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S576 = kernelContext_50->lights_0[o_7 + 13U];

#line 2264
                        float3 _S577 = float3(c_12) ;

#line 2264
                        float3 _S578 = cd_1 / _S577;

#line 2264
                        float3 _S579 = cs_2 / _S577;

#line 2264
                        if(_S570)
                        {

#line 2264
                            _S401 = 0.0f;

#line 2264
                        }
                        else
                        {

#line 2264
                            _S401 = 1.0f;

#line 2264
                        }

#line 2264
                        if(_S570)
                        {

#line 2264
                            _S402 = 0.0f;

#line 2264
                        }
                        else
                        {

#line 2264
                            _S402 = c_12;

#line 2264
                        }

#line 2264
                        addSlot_0(pixel_10, _S576, _S578, _S579, wi_6, _S401, _S402, kernelContext_50);
                        if(_S571)
                        {

#line 2265
                            _S400 = !virt_0;

#line 2265
                        }
                        else
                        {

#line 2265
                            _S400 = false;

#line 2265
                        }

#line 2265
                        if(_S400)
                        {

#line 2265
                            addLightGroup_0(pixel_10, kernelContext_50->lights_0[o_7 + 17U], cd_1 + cs_2, kernelContext_50);

#line 2265
                        }

#line 2259
                    }

#line 2251
                }

#line 2247
            }
            else
            {

#line 2270
                if(!virt_0)
                {

#line 2270
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2270
                }
                else
                {

#line 2270
                    chooseEnv_0 = false;

#line 2270
                }

#line 2270
                if(chooseEnv_0)
                {

#line 2270
                    _S399 = metallic_4 < 1.0f;

#line 2270
                }
                else
                {

#line 2270
                    _S399 = false;

#line 2270
                }

#line 2270
                if(_S399)
                {

#line 2270
                    _S400 = _S516 >= 0.0020000000949949026f;

#line 2270
                }
                else
                {

#line 2270
                    _S400 = false;

#line 2270
                }

#line 2270
                if(_S400)
                {

#line 2270
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2270
                }
                else
                {

#line 2270
                    suits_0 = false;

#line 2270
                }

#line 2270
                if(suits_0)
                {

#line 2270
                    bool _S580 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S428), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_50);


                    if(!_S580)
                    {
                        float3 _S581 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2275
                        thread Surface_0 _S582 = surf_3;

#line 2275
                        float3 _S583 = evalTransmissive_0(&_S582, woL_8, _S581);
                        float3 ct_0 = thr_4 * _S583 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S506))
                        {

#line 2278
                            if(_S415)
                            {

#line 2278
                                lobeCls_0 = 2U;

#line 2278
                            }
                            else
                            {

#line 2278
                                lobeCls_0 = cls_5;

#line 2278
                            }

#line 2278
                            Parts_add_0(&st_2->parts_0, depth_4, lobeCls_0, ct_0, kernelContext_50);

#line 2277
                        }

#line 2273
                    }

#line 2270
                }

#line 2247
            }

#line 2184
            k_7 = k_7 + 1U;

#line 2184
        }

#line 2286
        uint _S584 = _S413 + 1U;

#line 2286
        uint objMat_4 = packObjMat_0(_S584, kernelContext_50->instances_0[_S464] + 1U);

#line 2286
        float _S585 = pf_0(11U, kernelContext_50);

#line 2286
        float _S586 = pf_0(15U, kernelContext_50);

#line 2286
        float _S587 = pf_0(19U, kernelContext_50);
        float3 camOrg_0 = float3(_S585, _S586, _S587);

#line 2287
        float _S588 = pf_0(10U, kernelContext_50);

#line 2287
        float _S589 = pf_0(14U, kernelContext_50);

#line 2287
        float _S590 = pf_0(18U, kernelContext_50);

        float _S591 = max(dot(p_14 - camOrg_0, - float3(_S588, _S589, _S590)), 0.0f);
        if(restirCompiled_0)
        {

#line 2290
            _S397 = _S415;

#line 2290
        }
        else
        {

#line 2290
            _S397 = false;

#line 2290
        }

#line 2290
        if(_S397)
        {

#line 2290
            _S398 = kernelContext_50->params_0[int(36)] != 0U;

#line 2290
        }
        else
        {

#line 2290
            _S398 = false;

#line 2290
        }

#line 2290
        bool _S592;

#line 2290
        bool reDI_0;

#line 2290
        bool ok_0;

#line 2290
        if(_S398)
        {

#line 2290
            float _S593 = pf_0(3U, kernelContext_50);

            if(_S593 == 0.0f)
            {

#line 2292
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2292
            }
            else
            {

#line 2292
                chooseEnv_0 = false;

#line 2292
            }

#line 2292
            if(chooseEnv_0)
            {

#line 2292
                _S399 = sssEff_0 <= 0.0099999997764825821f;

#line 2292
            }
            else
            {

#line 2292
                _S399 = false;

#line 2292
            }

#line 2292
            if(_S399)
            {

#line 2292
                _S400 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2292
            }
            else
            {

#line 2292
                _S400 = false;

#line 2292
            }
            if(_S400)
            {

#line 2293
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2293
                    suits_0 = true;

#line 2293
                }
                else
                {

#line 2293
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2293
                }

#line 2293
            }
            else
            {

#line 2293
                suits_0 = false;

#line 2293
            }
            if(suits_0)
            {

#line 2294
                _S592 = (kernelContext_50->params_0[int(36)] & 1U) != 0U;

#line 2294
            }
            else
            {

#line 2294
                _S592 = false;

#line 2294
            }

#line 2294
            if(_S592)
            {

#line 2294
                reDI_0 = emitterCount_0 > 0U;

#line 2294
            }
            else
            {

#line 2294
                reDI_0 = false;

#line 2294
            }

            if(suits_0)
            {

#line 2296
                ok_0 = (kernelContext_50->params_0[int(36)] & 2U) != 0U;

#line 2296
            }
            else
            {

#line 2296
                ok_0 = false;

#line 2296
            }

#line 2296
            if(ok_0)
            {

#line 2296
                track_0 = !alive_0;

#line 2296
            }
            else
            {

#line 2296
                track_0 = false;

#line 2296
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 2299
                restirGbuffer_0(pixel_10, p_14, n_16, _S591, (&surf_3)->alpha_1, objMat_4, kernelContext_50);


                if(track_0)
                {

#line 2302
                    thread Surface_0 _S594 = surf_3;

#line 2302
                    restirGIPrepare_0(pixel_10, objMat_4, p_14, n_16, _S591, &_S594, T_2, B_2, woL_8, &rng_6, kernelContext_50);

#line 2302
                }

#line 2299
            }
            else
            {

#line 2299
                restirClear_0(pixel_10, kernelContext_50);

#line 2299
            }

#line 2290
        }
        else
        {

#line 2290
            reDI_0 = false;

#line 2290
        }

#line 2308
        if(reDI_0)
        {

#line 2308
            uint _S595 = recvMask_0(_S413, kernelContext_50);

#line 2308
            thread Surface_0 _S596 = surf_3;

#line 2308
            RestirPick_0 _S597 = restirDI_0(pixel_10, _S595, objMat_4, p_14, n_16, _S591, &_S596, T_2, B_2, woL_8, &rng_6, kernelContext_50);


            if(_S597.valid_0)
            {


                uint _S598 = _S597.e_1 - 1U;

#line 2315
                uint _S599 = recvMask_0(_S413, kernelContext_50);

#line 2313
                thread float3 wi_9;

#line 2313
                thread float3 g_4;
                thread float dist_7;

#line 2314
                thread float cosi_5;

#line 2314
                thread float plsa_5;

#line 2314
                bool _S600 = restirLight_0(_S598, _S599, _S597.x_7, p_14, n_16, &wi_9, &dist_7, &cosi_5, &g_4, &plsa_5, kernelContext_50);


                bool _S601 = !_S597.occ_0;

#line 2317
                if(_S601)
                {

#line 2317
                    chooseEnv_0 = true;

#line 2317
                }
                else
                {

#line 2317
                    chooseEnv_0 = alive_0;

#line 2317
                }

#line 2317
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_5);

#line 2319
                    thread Surface_0 _S602 = surf_3;

#line 2319
                    float _S603 = restirMis_0(&_S602, woL_8, wiL_7, plsa_5);

#line 2319
                    thread Surface_0 _S604 = surf_3;

#line 2319
                    Lobes_0 _S605 = evalLobes_0(&_S604, woL_8, wiL_7, kernelContext_50);

#line 2319
                    float3 _S606 = float3((_S603 * _S597.W_0)) ;


                    float3 cd_2 = thr_4 * _S605.diffuse_0 * g_4 * _S606;
                    float3 cs_3 = thr_4 * _S605.specular_1 * g_4 * _S606;
                    if(_S601)
                    {
                        float3 _S607 = cd_2 + cs_3;

#line 2326
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, _S607, cd_2, cs_3, kernelContext_50);
                        if(alive_0)
                        {

#line 2327
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_50->emitters_0[_S598 * 16U + 15U]), _S607, kernelContext_50);

#line 2327
                        }

#line 2324
                    }

#line 2330
                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S597.occ_0)
                        {

#line 2334
                            dist_4 = 0.0f;

#line 2334
                        }
                        else
                        {

#line 2334
                            dist_4 = vv_1;

#line 2334
                        }

#line 2334
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S608 = cd_2 / float3(cosi_5) ;

#line 2335
                        float3 _S609 = cs_3 / float3(cosi_5) ;

#line 2335
                        float3 _S610 = wi_9;

#line 2335
                        if(_S597.occ_0)
                        {

#line 2335
                            vv_0 = 0.0f;

#line 2335
                        }
                        else
                        {

#line 2335
                            vv_0 = 1.0f;

#line 2335
                        }

#line 2335
                        if(_S597.occ_0)
                        {

#line 2335
                            us_0 = 0.0f;

#line 2335
                        }
                        else
                        {

#line 2335
                            us_0 = cosi_5;

#line 2335
                        }

#line 2335
                        addSlot_0(pixel_10, 3U, _S608, _S609, _S610, vv_0, us_0, kernelContext_50);

#line 2330
                    }

#line 2317
                }

#line 2311
            }

#line 2308
        }

#line 2342
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2343
            if(hasEnv_0)
            {

#line 2343
                dist_4 = 1.0f;

#line 2343
            }
            else
            {

#line 2343
                dist_4 = 0.0f;

#line 2343
            }

#line 2343
        }
        else
        {

#line 2343
            dist_4 = wDist_0;

#line 2343
        }
        if(hasEnv_0)
        {

#line 2344
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2344
        }
        else
        {

#line 2344
            chooseEnv_0 = false;

#line 2344
        }
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_50->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2346
            _S399 = !chooseEnv_0;

#line 2346
        }
        else
        {

#line 2346
            _S399 = false;

#line 2346
        }

#line 2346
        if(_S399)
        {

#line 2346
            _S400 = !reDI_0;

#line 2346
        }
        else
        {

#line 2346
            _S400 = false;

#line 2346
        }

#line 2346
        if(_S400)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_4 < 2U)
            {

#line 2350
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2350
            }
            else
            {

#line 2351
                float _S611 = Rng_next_0(&rng_6);

#line 2351
                float _S612 = Rng_next_0(&rng_6);

#line 2351
                qLobe_0 = float2(_S611, _S612);

#line 2350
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
            uint _S613 = e_3 + 15U;

#line 2367
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_50->emitters_0[_S613]);
            if(cosi_6 > 0.0f)
            {

#line 2368
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2368
            }
            else
            {

#line 2368
                suits_0 = false;

#line 2368
            }

#line 2368
            if(suits_0)
            {

#line 2368
                _S592 = sp_1 > 0.0f;

#line 2368
            }
            else
            {

#line 2368
                _S592 = false;

#line 2368
            }

#line 2368
            if(_S592)
            {

#line 2368
                uint _S614 = (as_type<uint>((kernelContext_50->emitters_0[e_3 + 14U])));

#line 2368
                uint _S615 = recvMask_0(_S413, kernelContext_50);

#line 2368
                ok_0 = (_S614 & _S615) != 0U;

#line 2368
            }
            else
            {

#line 2368
                ok_0 = false;

#line 2368
            }

#line 2368
            if(ok_0)
            {

#line 2368
                bool _S616 = occluded_0(p_14, wi_10, dist_8 * 0.99900001287460327f, kernelContext_50);


                if(alive_0)
                {

#line 2371
                    track_0 = _S415;

#line 2371
                }
                else
                {

#line 2371
                    track_0 = false;

#line 2371
                }
                bool _S617 = !_S616;

#line 2372
                bool _S618;

#line 2372
                if(_S617)
                {

#line 2372
                    _S618 = true;

#line 2372
                }
                else
                {

#line 2372
                    _S618 = track_0;

#line 2372
                }

#line 2372
                if(_S618)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_50->emitters_0[e_3 + 13U] * d2_1 / (kernelContext_50->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_10, T_2), dot(wi_10, B_2), cosi_6);

#line 2375
                    thread Surface_0 _S619 = surf_3;

#line 2375
                    float _S620 = reflectivePdf_0(&_S619, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2377
                        vv_0 = 1.0f;

#line 2377
                    }
                    else
                    {

#line 2377
                        float _S621 = pl_2 * pl_2;

#line 2377
                        vv_0 = _S621 / (_S621 + _S620 * _S620);

#line 2377
                    }
                    float3 le_2 = float3(kernelContext_50->emitters_0[e_3 + 9U], kernelContext_50->emitters_0[e_3 + 10U], kernelContext_50->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2378
                    thread Surface_0 _S622 = surf_3;

#line 2378
                    Lobes_0 _S623 = evalLobes_0(&_S622, woL_8, wiL_8, kernelContext_50);
                    thread Lobes_0 l_5 = _S623;
                    float3 _S624 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2380
                    (&l_5)->diffuse_0 = _S624;

#line 2380
                    float3 _S625 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S624 * le_2 / _S625 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S625 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S617)
                    {

#line 2383
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_50);

#line 2383
                    }

                    if(track_0)
                    {
                        float3 _S626 = cd_3 + cs_4;

#line 2387
                        float vv_2 = lum_0(_S626);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S616)
                        {

#line 2389
                            us_0 = 0.0f;

#line 2389
                        }
                        else
                        {

#line 2389
                            us_0 = vv_2;

#line 2389
                        }

#line 2389
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2389
                        float3 _S627 = float3(cosi_6) ;
                        float3 _S628 = cd_3 / _S627;

#line 2390
                        float3 _S629 = cs_4 / _S627;

#line 2390
                        if(_S616)
                        {

#line 2390
                            _S401 = 0.0f;

#line 2390
                        }
                        else
                        {

#line 2390
                            _S401 = 1.0f;

#line 2390
                        }

#line 2390
                        if(_S616)
                        {

#line 2390
                            _S402 = 0.0f;

#line 2390
                        }
                        else
                        {

#line 2390
                            _S402 = cosi_6;

#line 2390
                        }

#line 2390
                        addSlot_0(pixel_10, 3U, _S628, _S629, wi_10, _S401, _S402, kernelContext_50);
                        if(_S617)
                        {

#line 2391
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_50->emitters_0[_S613]), _S626, kernelContext_50);

#line 2391
                        }

#line 2385
                    }

#line 2372
                }

#line 2368
            }

#line 2346
        }

#line 2398
        if(chooseEnv_0)
        {

            if(depth_4 < 2U)
            {

#line 2401
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2401
            }
            else
            {

#line 2402
                float _S630 = Rng_next_0(&rng_6);

#line 2402
                float _S631 = Rng_next_0(&rng_6);

#line 2402
                qLobe_0 = float2(_S630, _S631);

#line 2401
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2408
            float3 _S632 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_50);

            float cosi_7 = dot(n_16, _S632);
            if(pdfE_0 > 0.0f)
            {

#line 2411
                suits_0 = cosi_7 > 0.0f;

#line 2411
            }
            else
            {

#line 2411
                suits_0 = false;

#line 2411
            }

#line 2411
            if(suits_0)
            {

#line 2411
                bool _S633 = occluded_0(p_14, _S632, 1.00000001504746622e+30f, kernelContext_50);


                if(alive_0)
                {

#line 2414
                    track_0 = _S415;

#line 2414
                }
                else
                {

#line 2414
                    track_0 = false;

#line 2414
                }
                bool _S634 = !_S633;

#line 2415
                if(_S634)
                {

#line 2415
                    _S592 = true;

#line 2415
                }
                else
                {

#line 2415
                    _S592 = track_0;

#line 2415
                }

#line 2415
                if(_S592)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S632, T_2), dot(_S632, B_2), cosi_7);

#line 2418
                    thread Surface_0 _S635 = surf_3;

#line 2418
                    float _S636 = reflectivePdf_0(&_S635, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2420
                        vv_0 = 1.0f;

#line 2420
                    }
                    else
                    {

#line 2420
                        float _S637 = pl_3 * pl_3;

#line 2420
                        vv_0 = _S637 / (_S637 + _S636 * _S636);

#line 2420
                    }

#line 2420
                    thread Surface_0 _S638 = surf_3;

#line 2420
                    Lobes_0 _S639 = evalLobes_0(&_S638, woL_8, wiL_9, kernelContext_50);
                    thread Lobes_0 l_6 = _S639;
                    float3 _S640 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2422
                    (&l_6)->diffuse_0 = _S640;

#line 2422
                    float3 _S641 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S640 * leE_0 / _S641 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S641 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S634)
                    {

#line 2425
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_50);

#line 2425
                    }

                    if(track_0)
                    {
                        float3 _S642 = cd_4 + cs_5;

#line 2429
                        float vv_3 = lum_0(_S642);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S633)
                        {

#line 2431
                            us_0 = 0.0f;

#line 2431
                        }
                        else
                        {

#line 2431
                            us_0 = vv_3;

#line 2431
                        }

#line 2431
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_50->params_0[int(41)] == 0U)
                        {

#line 2432
                            float3 _S643 = float3(cosi_7) ;
                            float3 _S644 = cd_4 / _S643;

#line 2433
                            float3 _S645 = cs_5 / _S643;

#line 2433
                            if(_S633)
                            {

#line 2433
                                _S401 = 0.0f;

#line 2433
                            }
                            else
                            {

#line 2433
                                _S401 = 1.0f;

#line 2433
                            }

#line 2433
                            if(_S633)
                            {

#line 2433
                                _S402 = 0.0f;

#line 2433
                            }
                            else
                            {

#line 2433
                                _S402 = cosi_7;

#line 2433
                            }

#line 2433
                            addSlot_0(pixel_10, 3U, _S644, _S645, _S632, _S401, _S402, kernelContext_50);

#line 2432
                        }

                        if(_S634)
                        {

#line 2434
                            addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, _S642, kernelContext_50);

#line 2434
                        }

#line 2427
                    }

#line 2415
                }

#line 2411
            }

#line 2398
        }

#line 2441
        if(nrcCut_0)
        {

            float3 _S646 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 2444
            float3 _S647 = nrcQuery_0(p_14, n_16, kernelContext_50);

#line 2444
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S646 * _S647, kernelContext_50);

#line 2444
            lambda_1 = lambda_2;

#line 2444
            alive_0 = false;

#line 2444
            thr_1 = thr_4;

            break;
        }



        bool _S648 = depth_4 < 2U;
        if(_S648)
        {

#line 2452
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 2452
        }
        else
        {

#line 2453
            float _S649 = Rng_next_0(&rng_6);

#line 2453
            float _S650 = Rng_next_0(&rng_6);

#line 2453
            qLobe_0 = float2(_S649, _S650);

#line 2452
        }

        float lobe_0 = qLobe_0.x;

#line 2454
        float2 qBsdf_0;

        if(_S648)
        {

#line 2456
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 2456
        }
        else
        {

#line 2457
            float _S651 = Rng_next_0(&rng_6);

#line 2457
            float _S652 = Rng_next_0(&rng_6);

#line 2457
            qBsdf_0 = float2(_S651, _S652);

#line 2456
        }

        float u1_6 = qBsdf_0.x;
        float u2_6 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 2468
        if(sssCompiled_0)
        {

#line 2468
            suits_0 = pSssBranch_0 > 0.0f;

#line 2468
        }
        else
        {

#line 2468
            suits_0 = false;

#line 2468
        }

#line 2468
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_4;
            float _S653 = pBase_0 * (1.0f - metallic_4);

#line 2476
            float pTrans_0 = _S653 * transmission_3;
            float pSpec_0 = _S653 * (1.0f - transmission_3) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_9 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_0 = dot(woL_8, h_9);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_9 - woL_8;
                float _S654 = wiL_10.z;
                float3 _S655 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S654, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2485
                ok_0 = _S654 > 0.0f;

#line 2485
                lobeCls_0 = 1U;

#line 2485
                track_0 = false;

#line 2485
                wi_6 = wiL_10;

#line 2485
                li_0 = _S655;

#line 2479
            }
            else
            {

#line 2487
                float _S656 = pCoat_0 + pSheen_0;

#line 2487
                if(uLobe_0 < _S656)
                {
                    float3 wiL_11 = cosineLocal_0(u1_6, u2_6);

                    float _S657 = wiL_11.z;

#line 2491
                    float3 _S658 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S657, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S657 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2491
                    ok_0 = true;

#line 2491
                    lobeCls_0 = 1U;

#line 2491
                    track_0 = false;

#line 2491
                    wi_6 = wiL_11;

#line 2491
                    li_0 = _S658;

#line 2487
                }
                else
                {



                    float _S659 = _S656 + pMetal_0;

#line 2493
                    if(uLobe_0 < _S659)
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S516, u1_6, u2_6);
                        float woh_1 = dot(woL_8, h_10);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_10 - woL_8;
                        bool _S660 = (wiL_12.z) > 0.0f;
                        float3 _S661 = schlick_0(albedo_6, woh_1);

#line 2499
                        float _S662 = woL_8.z;

#line 2499
                        thread Surface_0 _S663 = surf_3;

#line 2499
                        float3 _S664 = multiscatterFactor_0(&_S663, _S662, kernelContext_50);

#line 2499
                        float3 _S665 = _S661 * _S664 * float3(G1Aniso_0(wiL_12, alphaX_1, _S516))  * float3(coatBaseScale_0) ;

#line 2499
                        ok_0 = _S660;

#line 2499
                        lobeCls_0 = 1U;

#line 2499
                        track_0 = false;

#line 2499
                        wi_6 = wiL_12;

#line 2499
                        li_0 = _S665;

#line 2493
                    }
                    else
                    {

#line 2501
                        float _S666 = _S659 + pTrans_0;

#line 2501
                        if(uLobe_0 < _S666)
                        {
                            float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S516, u1_6, u2_6);
                            float woh_2 = dot(woL_8, h_11);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_11 - woL_8;

                                float3 _S667 = float3((G1Aniso_0(wiL_13, alphaX_1, _S516) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2509
                                ok_0 = (wiL_13.z) > 0.0f;

#line 2509
                                lobeCls_0 = 1U;

#line 2509
                                track_0 = false;

#line 2509
                                wi_6 = wiL_13;

#line 2509
                                li_0 = _S667;

#line 2505
                            }
                            else
                            {

#line 2513
                                float r_9 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_2 * woh_2);

#line 2514
                                float3 _S668 = float3(r_9) ;
                                float3 wiL_14 = - woL_8 * _S668 + float3((r_9 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_11;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2516
                                    _S592 = k_8 > 0.0f;

#line 2516
                                }
                                else
                                {

#line 2516
                                    _S592 = false;

#line 2516
                                }


                                float3 _S669 = albedo_6 * float3(G1Aniso_0(wiL_14, alphaX_1, _S516))  * _S668 * _S668 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2519
                                ok_0 = _S592;

#line 2519
                                lobeCls_0 = 2U;

#line 2519
                                track_0 = true;

#line 2519
                                wi_6 = wiL_14;

#line 2519
                                li_0 = _S669;

#line 2505
                            }

#line 2501
                        }
                        else
                        {

#line 2522
                            if(uLobe_0 < (_S666 + pSpec_0))
                            {
                                float3 h_12 = sampleVndfAniso_0(woL_8, alphaX_1, _S516, u1_6, u2_6);
                                float woh_3 = dot(woL_8, h_12);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_12 - woL_8;

                                float3 _S670 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_4 * G1Aniso_0(wiL_15, alphaX_1, _S516) * coatBaseScale_0)) ;

#line 2528
                                ok_0 = (wiL_15.z) > 0.0f;

#line 2528
                                lobeCls_0 = 1U;

#line 2528
                                wi_6 = wiL_15;

#line 2528
                                li_0 = _S670;

#line 2522
                            }
                            else
                            {

#line 2532
                                float3 _S671 = cosineLocal_0(u1_6, u2_6);
                                float3 _S672 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2533
                                ok_0 = true;

#line 2533
                                lobeCls_0 = 0U;

#line 2533
                                wi_6 = _S671;

#line 2533
                                li_0 = _S672;

#line 2522
                            }

#line 2522
                            track_0 = false;

#line 2501
                        }

#line 2493
                    }

#line 2487
                }

#line 2479
            }

#line 2468
        }
        else
        {

#line 2539
            if(_S648)
            {

#line 2539
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2539
                    _S592 = true;

#line 2539
                }
                else
                {

#line 2539
                    _S592 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2539
                }

#line 2539
            }
            else
            {

#line 2539
                _S592 = false;

#line 2539
            }

#line 2539
            float2 qLayer_0;
            if(_S592)
            {

#line 2540
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

#line 2540
            }
            else
            {

#line 2540
                qLayer_0 = float2(1.0f, 1.0f);

#line 2540
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2542
                if(_S648)
                {

#line 2542
                    vv_0 = qLayer_0.x;

#line 2542
                }
                else
                {

#line 2542
                    float _S673 = Rng_next_0(&rng_6);

#line 2542
                    vv_0 = _S673;

#line 2542
                }

#line 2542
            }
            else
            {

#line 2542
                vv_0 = 1.0f;

#line 2542
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2543
                if(_S648)
                {

#line 2543
                    us_0 = qLayer_0.y;

#line 2543
                }
                else
                {

#line 2543
                    float _S674 = Rng_next_0(&rng_6);

#line 2543
                    us_0 = _S674;

#line 2543
                }

#line 2543
            }
            else
            {

#line 2543
                us_0 = 1.0f;

#line 2543
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_4 = dot(woL_8, h_13);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_13 - woL_8;
                float _S675 = wiL_16.z;
                float3 _S676 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S675, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2550
                ok_0 = _S675 > 0.0f;

#line 2550
                lobeCls_0 = 1U;

#line 2550
                track_0 = false;

#line 2550
                wi_6 = wiL_16;

#line 2550
                li_0 = _S676;

#line 2544
            }
            else
            {

#line 2552
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_6, u2_6);

                    float _S677 = wiL_17.z;

#line 2557
                    float3 _S678 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S677, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S677 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2557
                    ok_0 = true;

#line 2557
                    lobeCls_0 = 1U;

#line 2557
                    track_0 = false;

#line 2557
                    wi_6 = wiL_17;

#line 2557
                    li_0 = _S678;

#line 2552
                }
                else
                {

#line 2559
                    if(lobe_0 < metallic_4)
                    {
                        float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S516, u1_6, u2_6);
                        float woh_5 = dot(woL_8, h_14);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_14 - woL_8;
                        bool _S679 = (wiL_18.z) > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(((&surf_3)->iridescence_0) > 0.0f)
                        {

#line 2566
                            wi_6 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 1.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 2566
                        }
                        else
                        {

#line 2566
                            wi_6 = fM_0;

#line 2566
                        }

                        float _S680 = woL_8.z;

#line 2568
                        thread Surface_0 _S681 = surf_3;

#line 2568
                        float3 _S682 = multiscatterFactor_0(&_S681, _S680, kernelContext_50);

#line 2568
                        float3 _S683 = wi_6 * _S682 * float3(G1Aniso_0(wiL_18, alphaX_1, _S516))  * float3(coatBaseScale_0) ;

#line 2568
                        ok_0 = _S679;

#line 2568
                        lobeCls_0 = 1U;

#line 2568
                        track_0 = false;

#line 2568
                        wi_6 = wiL_18;

#line 2568
                        li_0 = _S683;

#line 2559
                    }
                    else
                    {

#line 2570
                        if(lobe_0 < (metallic_4 + (1.0f - metallic_4) * transmission_3))
                        {
                            float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S516, u1_6, u2_6);
                            float woh_6 = dot(woL_8, h_15);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_3);

                            if(((&surf_3)->iridescence_0) > 0.0f)
                            {

#line 2576
                                wi_6 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 2576
                            }
                            else
                            {

#line 2576
                                wi_6 = float3(fDie_0) ;

#line 2576
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_15 - woL_8;

                                float3 _S684 = wi_6 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_19, alphaX_1, _S516) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2582
                                ok_0 = (wiL_19.z) > 0.0f;

#line 2582
                                lobeCls_0 = 1U;

#line 2582
                                track_0 = false;

#line 2582
                                li_0 = wiL_19;

#line 2582
                                li_1 = _S684;

#line 2578
                            }
                            else
                            {

#line 2586
                                float r_10 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_10 * r_10 * (1.0f - woh_6 * woh_6);
                                float3 wiL_20 = - woL_8 * float3(r_10)  + float3((r_10 * woh_6 - sqrt(max(k_9, 0.0f))))  * h_15;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2589
                                    ok_0 = k_9 > 0.0f;

#line 2589
                                }
                                else
                                {

#line 2589
                                    ok_0 = false;

#line 2589
                                }



                                float3 _S685 = albedo_6 * ((float3(1.0f)  - wi_6) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((G1Aniso_0(wiL_20, alphaX_1, _S516) * r_10 * r_10 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2593
                                lobeCls_0 = 2U;

#line 2593
                                track_0 = true;

#line 2593
                                li_0 = wiL_20;

#line 2593
                                li_1 = _S685;

#line 2578
                            }

#line 2578
                            wi_6 = li_0;

#line 2578
                            li_0 = li_1;

#line 2570
                        }
                        else
                        {

#line 2596
                            if(u3_1 < fSel_4)
                            {
                                float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S516, u1_6, u2_6);
                                float woh_7 = dot(woL_8, h_16);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_16 - woL_8;
                                bool _S686 = (wiL_21.z) > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, wB_0)) ;
                                if(((&surf_3)->iridescence_0) > 0.0f)
                                {

#line 2603
                                    wi_6 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, wB_0, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 2603
                                }
                                else
                                {

#line 2603
                                    wi_6 = fD_0;

#line 2603
                                }

                                float3 _S687 = wi_6 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_21, alphaX_1, _S516) * coatBaseScale_0)) ;

#line 2605
                                ok_0 = _S686;

#line 2605
                                lobeCls_0 = 1U;

#line 2605
                                wi_6 = wiL_21;

#line 2605
                                li_0 = _S687;

#line 2596
                            }
                            else
                            {

#line 2609
                                float3 _S688 = cosineLocal_0(u1_6, u2_6);
                                float3 _S689 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2610
                                ok_0 = true;

#line 2610
                                lobeCls_0 = 0U;

#line 2610
                                wi_6 = _S688;

#line 2610
                                li_0 = _S689;

#line 2596
                            }

#line 2596
                            track_0 = false;

#line 2570
                        }

#line 2559
                    }

#line 2552
                }

#line 2544
            }

#line 2468
        }

#line 2614
        if(!ok_0)
        {

#line 2614
            lambda_1 = lambda_2;

#line 2614
            alive_0 = false;

#line 2614
            thr_1 = thr_4;
            break;
        }

#line 2615
        uint cls_6;
        if(_S415)
        {

#line 2616
            cls_6 = lobeCls_0;

#line 2616
        }
        else
        {

#line 2616
            cls_6 = cls_5;

#line 2616
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2619
            vv_0 = 0.0f;

#line 2619
        }
        else
        {

#line 2619
            thread Surface_0 _S690 = surf_3;

#line 2619
            float _S691 = reflectivePdf_0(&_S690, woL_8, wi_6);

#line 2619
            vv_0 = _S691;

#line 2619
        }

#line 2619
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S584;

        float3 dir_5 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_16);

        float side_0 = dot(dir_5, ng_2);
        if(track_0)
        {

#line 2625
            _S592 = side_0 >= 0.0f;

#line 2625
        }
        else
        {

#line 2625
            _S592 = side_0 <= 0.0f;

#line 2625
        }

#line 2625
        if(_S592)
        {

#line 2625
            dir_4 = dir_5;

#line 2625
            cls_5 = cls_6;

#line 2625
            lambda_1 = lambda_2;

#line 2625
            alive_0 = false;

#line 2625
            thr_1 = thr_4;
            break;
        }

#line 2627
        if(side_0 > 0.0f)
        {

#line 2627
            li_1 = p_14;

#line 2627
        }
        else
        {

#line 2627
            li_1 = offsetRayT_0(hit_2, - ng_2, _S428);

#line 2627
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_50->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S692 = Rng_next_0(&rng_6);

#line 2633
            if(_S692 > pr_1)
            {

#line 2633
                org_4 = li_1;

#line 2633
                dir_4 = dir_5;

#line 2633
                cls_5 = cls_6;

#line 2633
                lambda_1 = lambda_2;

#line 2633
                alive_0 = false;

#line 2633
                thr_1 = thr_6;
                break;
            }

#line 2634
            thr_1 = thr_6 / float3(pr_1) ;

#line 2630
        }
        else
        {

#line 2630
            thr_1 = thr_6;

#line 2630
        }

#line 1670
        uint _S693 = once_0 + 1U;

#line 1670
        cls_5 = cls_6;

#line 1670
        dir_4 = dir_5;

#line 1670
        org_4 = li_1;

#line 1670
        lambda_1 = lambda_2;

#line 1670
        once_0 = _S693;

#line 1670
    }

#line 2638
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_4;
    st_2->dir_0 = dir_4;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->lambda_0 = lambda_1;
    if(depth_4 == 0U)
    {

#line 2644
        _S396 = st_2->gi_0;

#line 2644
    }
    else
    {

#line 2644
        _S396 = false;

#line 2644
    }

#line 2644
    if(_S396)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 2647
        k_7 = 0U;
        for(;;)
        {

#line 2648
            if(k_7 < 3U)
            {
            }
            else
            {

#line 2648
                break;
            }
            *(kernelContext_50->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_50->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 2648
            k_7 = k_7 + 1U;

#line 2648
        }

#line 2653
        *(kernelContext_50->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2644
    }

#line 2655
    return alive_0;
}


#line 2681
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_51)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_51->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_51->restir_0+so_3);
    float m_1 = *(kernelContext_51->restir_0+(so_3 + 1U)) + 1.0f;
    float _S694 = *(kernelContext_51->restir_0+(so_3 + 2U));
    float3 _S695 = float3(*(kernelContext_51->restir_0+(so_3 + 3U)), *(kernelContext_51->restir_0+(so_3 + 4U)), *(kernelContext_51->restir_0+(so_3 + 5U)));
    float3 _S696 = float3(*(kernelContext_51->restir_0+(so_3 + 6U)), *(kernelContext_51->restir_0+(so_3 + 7U)), *(kernelContext_51->restir_0+(so_3 + 8U)));
    float3 _S697 = float3(*(kernelContext_51->restir_0+(so_3 + 9U)), *(kernelContext_51->restir_0+(so_3 + 10U)), *(kernelContext_51->restir_0+(so_3 + 11U)));
    float3 _S698 = float3(*(kernelContext_51->restir_0+(so_3 + 12U)), *(kernelContext_51->restir_0+(so_3 + 13U)), *(kernelContext_51->restir_0+(so_3 + 14U)));
    float _S699 = *(kernelContext_51->restir_0+(so_3 + 15U));

#line 2692
    float _S700 = *(kernelContext_51->restir_0+(so_3 + 16U));

#line 2692
    float _S701 = *(kernelContext_51->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_51->restir_0+(so_3 + 18U)), *(kernelContext_51->restir_0+(so_3 + 19U)), *(kernelContext_51->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_51->restir_0+(so_3 + 21U));

#line 2694
    bool own_0;
    if((as_type<uint>((*(kernelContext_51->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2695
        own_0 = qPrev_1 > 0.0f;

#line 2695
    }
    else
    {

#line 2695
        own_0 = false;

#line 2695
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2696
    float pSel_2;

#line 2696
    float wsum_6;

#line 2696
    float W_1;

#line 2696
    float3 lSel_2;

#line 2696
    float3 cSel_2;

#line 2696
    float3 xSel_2;

#line 2696
    float3 nSel_2;

#line 2696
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
            float _S702 = Rng_next_0(&r_11);

#line 2708
            if((_S702 * wsum_7) < wOwn_0)
            {


                float3 _S703 = float3(*(kernelContext_51->restir_0+(co_3 + 16U)), *(kernelContext_51->restir_0+(co_3 + 17U)), *(kernelContext_51->restir_0+(co_3 + 18U)));
                float3 _S704 = float3(*(kernelContext_51->restir_0+(co_3 + 19U)), *(kernelContext_51->restir_0+(co_3 + 20U)), *(kernelContext_51->restir_0+(co_3 + 21U)));
                if(_S699 > 9.9999997473787516e-05f)
                {

#line 2714
                    pSel_2 = giTotal_0.x / _S699;

#line 2714
                }
                else
                {

#line 2714
                    pSel_2 = 0.0f;

#line 2714
                }

#line 2714
                if(_S700 > 9.9999997473787516e-05f)
                {

#line 2714
                    wsum_6 = giTotal_0.y / _S700;

#line 2714
                }
                else
                {

#line 2714
                    wsum_6 = 0.0f;

#line 2714
                }

#line 2714
                if(_S701 > 9.9999997473787516e-05f)
                {

#line 2714
                    W_1 = giTotal_0.z / _S701;

#line 2714
                }
                else
                {

#line 2714
                    W_1 = 0.0f;

#line 2714
                }

#line 2714
                float3 _S705 = float3(pSel_2, wsum_6, W_1);

#line 2714
                pSel_2 = pOwn_0;

#line 2714
                lSel_2 = _S705;

#line 2714
                cSel_2 = cOwn_0;

#line 2714
                xSel_2 = _S703;

#line 2714
                nSel_2 = _S704;

#line 2708
            }
            else
            {

#line 2708
                pSel_2 = _S694;

#line 2708
                lSel_2 = _S698;

#line 2708
                cSel_2 = _S695;

#line 2708
                xSel_2 = _S696;

#line 2708
                nSel_2 = _S697;

#line 2708
            }

#line 2708
            wsum_6 = wsum_7;

#line 2702
        }
        else
        {

#line 2702
            pSel_2 = _S694;

#line 2702
            lSel_2 = _S698;

#line 2702
            cSel_2 = _S695;

#line 2702
            xSel_2 = _S696;

#line 2702
            nSel_2 = _S697;

#line 2702
            wsum_6 = wsum_5;

#line 2702
        }

#line 2702
        result_0 = d0_0;

#line 2698
    }
    else
    {

#line 2719
        float3 result_1 = d0_0 + giTotal_0;

#line 2719
        pSel_2 = _S694;

#line 2719
        lSel_2 = _S698;

#line 2719
        cSel_2 = _S695;

#line 2719
        xSel_2 = _S696;

#line 2719
        nSel_2 = _S697;

#line 2719
        wsum_6 = wsum_5;

#line 2719
        result_0 = result_1;

#line 2698
    }

#line 2724
    if(pSel_2 > 0.0f)
    {

#line 2724
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2724
    }
    else
    {

#line 2724
        W_1 = 0.0f;

#line 2724
    }
    if(!isfinite(W_1))
    {

#line 2725
        own_0 = true;

#line 2725
    }
    else
    {

#line 2725
        own_0 = W_1 < 0.0f;

#line 2725
    }

#line 2725
    if(own_0)
    {

#line 2725
        own_0 = true;

#line 2725
    }
    else
    {

#line 2725
        own_0 = any(isnan(lSel_2));

#line 2725
    }

#line 2725
    if(own_0)
    {

#line 2725
        own_0 = true;

#line 2725
    }
    else
    {

#line 2725
        own_0 = any(isinf(lSel_2));

#line 2725
    }

#line 2725
    if(own_0)
    {


        float3 _S706 = float3(0.0f) ;

#line 2729
        W_1 = 0.0f;

#line 2729
        lSel_2 = _S706;

#line 2729
        pSel_2 = 0.0f;

#line 2725
    }

#line 2731
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2731
    uint k_10 = 0U;
    for(;;)
    {

#line 2732
        if(k_10 < 3U)
        {
        }
        else
        {

#line 2732
            break;
        }
        *(kernelContext_51->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_51->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_51->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 2732
        k_10 = k_10 + 1U;

#line 2732
    }

#line 2738
    *(kernelContext_51->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_51->restir_0+(co_3 + 26U)) = m_1;
    float device* _S707 = kernelContext_51->restir_0+(co_3 + 27U);

#line 2740
    if(pSel_2 > 0.0f)
    {

#line 2740
        k_10 = 1U;

#line 2740
    }
    else
    {

#line 2740
        k_10 = 0U;

#line 2740
    }

#line 2740
    *_S707 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_52)
{

#line 2746
    Parts_0 _S708 = st_3->parts_0;

#line 2746
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2749
        visLit_1 = st_3->visLit_0;

#line 2749
    }
    else
    {

#line 2749
        visLit_1 = 0.0f;

#line 2749
    }

#line 2749
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2750
        visTotal_1 = st_3->visTotal_0;

#line 2750
    }
    else
    {

#line 2750
        visTotal_1 = 0.0f;

#line 2750
    }

#line 2750
    float3 _S709 = (&st_3->parts_0)->total_0;

#line 2750
    bool _S710;

    if(restirCompiled_0)
    {

#line 2752
        _S710 = st_3->gi_0;

#line 2752
    }
    else
    {

#line 2752
        _S710 = false;

#line 2752
    }

#line 2752
    float3 radiance_0;

#line 2752
    if(_S710)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 2757
            *(kernelContext_52->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 2756
        }

#line 2756
        float3 _S711 = giFinish_0(_S709, pixel_12, kernelContext_52);

#line 2756
        radiance_0 = _S711;

#line 2752
    }
    else
    {

#line 2752
        radiance_0 = _S709;

#line 2752
    }

#line 2760
    if(any(isnan(radiance_0)))
    {

#line 2760
        _S710 = true;

#line 2760
    }
    else
    {

#line 2760
        _S710 = any(isinf(radiance_0));

#line 2760
    }

#line 2760
    Parts_0 parts_1;

#line 2760
    if(_S710)
    {
        float3 _S712 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2763
            (&parts_1)->total_0 = _S712;

#line 2763
            (&parts_1)->directDiffuse_0 = _S712;

#line 2763
            (&parts_1)->indirectDiffuse_0 = _S712;

#line 2763
            (&parts_1)->specular_0 = _S712;

#line 2763
            (&parts_1)->transmission_0 = _S712;

#line 2763
            (&parts_1)->emission_0 = _S712;

#line 2763
            visLit_1 = 0.0f;

#line 2763
            visTotal_1 = 0.0f;

#line 2763
        }
        else
        {

#line 2763
            parts_1 = _S708;

#line 2763
        }

#line 2763
        radiance_0 = _S712;

#line 2760
    }
    else
    {

#line 2760
        parts_1 = _S708;

#line 2760
    }

#line 2771
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_52->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S713 = 3U * pixel_12;

#line 2775
        float device* _S714 = kernelContext_52->pixelStats_0+_S713;

#line 2775
        *_S714 = *_S714 + 1.0f;
        float device* _S715 = kernelContext_52->pixelStats_0+(_S713 + 1U);

#line 2776
        *_S715 = *_S715 + l_7;
        float device* _S716 = kernelContext_52->pixelStats_0+(_S713 + 2U);

#line 2777
        *_S716 = *_S716 + l_7 * l_7;

#line 2772
    }

#line 2780
    if(lightingCompiled_0)
    {

#line 2780
        _S710 = kernelContext_52->params_0[int(28)] != 0U;

#line 2780
    }
    else
    {

#line 2780
        _S710 = false;

#line 2780
    }

#line 2780
    if(_S710)
    {
        uint lo_1 = 89U * pixel_12;

#line 2748
        Parts_0 _S717 = parts_1;

#line 2783
        float3 _S718 = float3(0.0f) ;

#line 2783
        if(any((parts_1.directDiffuse_0) != _S718))
        {
            float device* _S719 = kernelContext_52->lighting_0+lo_1;

#line 2785
            *_S719 = *_S719 + _S717.directDiffuse_0.x;
            float device* _S720 = kernelContext_52->lighting_0+(lo_1 + 1U);

#line 2786
            *_S720 = *_S720 + _S717.directDiffuse_0.y;
            float device* _S721 = kernelContext_52->lighting_0+(lo_1 + 2U);

#line 2787
            *_S721 = *_S721 + _S717.directDiffuse_0.z;

#line 2783
        }

#line 2748
        Parts_0 _S722 = parts_1;

#line 2789
        if(any((parts_1.indirectDiffuse_0) != _S718))
        {
            float device* _S723 = kernelContext_52->lighting_0+(lo_1 + 3U);

#line 2791
            *_S723 = *_S723 + _S722.indirectDiffuse_0.x;
            float device* _S724 = kernelContext_52->lighting_0+(lo_1 + 4U);

#line 2792
            *_S724 = *_S724 + _S722.indirectDiffuse_0.y;
            float device* _S725 = kernelContext_52->lighting_0+(lo_1 + 5U);

#line 2793
            *_S725 = *_S725 + _S722.indirectDiffuse_0.z;

#line 2789
        }

#line 2748
        Parts_0 _S726 = parts_1;

#line 2795
        if(any((parts_1.specular_0) != _S718))
        {
            float device* _S727 = kernelContext_52->lighting_0+(lo_1 + 6U);

#line 2797
            *_S727 = *_S727 + _S726.specular_0.x;
            float device* _S728 = kernelContext_52->lighting_0+(lo_1 + 7U);

#line 2798
            *_S728 = *_S728 + _S726.specular_0.y;
            float device* _S729 = kernelContext_52->lighting_0+(lo_1 + 8U);

#line 2799
            *_S729 = *_S729 + _S726.specular_0.z;

#line 2795
        }

#line 2748
        Parts_0 _S730 = parts_1;

#line 2801
        if(any((parts_1.transmission_0) != _S718))
        {
            float device* _S731 = kernelContext_52->lighting_0+(lo_1 + 9U);

#line 2803
            *_S731 = *_S731 + _S730.transmission_0.x;
            float device* _S732 = kernelContext_52->lighting_0+(lo_1 + 10U);

#line 2804
            *_S732 = *_S732 + _S730.transmission_0.y;
            float device* _S733 = kernelContext_52->lighting_0+(lo_1 + 11U);

#line 2805
            *_S733 = *_S733 + _S730.transmission_0.z;

#line 2801
        }

#line 2748
        Parts_0 _S734 = parts_1;

#line 2807
        if(any((parts_1.emission_0) != _S718))
        {
            float device* _S735 = kernelContext_52->lighting_0+(lo_1 + 12U);

#line 2809
            *_S735 = *_S735 + _S734.emission_0.x;
            float device* _S736 = kernelContext_52->lighting_0+(lo_1 + 13U);

#line 2810
            *_S736 = *_S736 + _S734.emission_0.y;
            float device* _S737 = kernelContext_52->lighting_0+(lo_1 + 14U);

#line 2811
            *_S737 = *_S737 + _S734.emission_0.z;

#line 2807
        }

#line 2813
        if(visLit_1 != 0.0f)
        {

#line 2814
            float device* _S738 = kernelContext_52->lighting_0+(lo_1 + 15U);

#line 2814
            *_S738 = *_S738 + visLit_1;

#line 2813
        }

        if(visTotal_1 != 0.0f)
        {

#line 2816
            float device* _S739 = kernelContext_52->lighting_0+(lo_1 + 16U);

#line 2816
            *_S739 = *_S739 + visTotal_1;

#line 2815
        }

#line 2780
    }

#line 2818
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

    uint _S740 = tid_0.x;

#line 11
    bool ran_0;

#line 11
    if(_S740 >= params_1[int(0)])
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
    uint _S741 = tid_0.y;

#line 13
    uint pixel_13 = _S741 * (&kernelContext_53)->params_0[int(0)] + _S740;
    uint o_8 = 3U * pixel_13;
    uint _S742 = o_8 + 1U;

#line 15
    uint _S743 = o_8 + 2U;

#line 15
    thread float3 accRad_1 = float3(*((&kernelContext_53)->accum_0+o_8), *((&kernelContext_53)->accum_0+_S742), *((&kernelContext_53)->accum_0+_S743));

#line 15
    ran_0 = false;

#line 15
    uint k_11 = 0U;

    for(;;)
    {

#line 17
        if(k_11 < ((&kernelContext_53)->params_0)[int(35)])
        {
        }
        else
        {

#line 17
            break;
        }

#line 17
        bool _S744;

        if((&kernelContext_53)->params_0[int(32)] != 0U)
        {

#line 19
            bool _S745 = pixelActive_0(pixel_13, &kernelContext_53);

#line 19
            _S744 = !_S745;

#line 19
        }
        else
        {

#line 19
            _S744 = false;

#line 19
        }

#line 19
        if(_S744)
        {

#line 20
            break;
        }

#line 21
        uint sampleIdx_2 = (&kernelContext_53)->params_0[int(6)] + k_11;

#line 21
        PathState_0 _S746 = generatePathFor_0(_S740, _S741, sampleIdx_2, &kernelContext_53);
        thread PathState_0 st_4 = _S746;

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
                Hit_0 _S747 = tracePrimary_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_53);

#line 25
                h_17 = _S747;

#line 25
            }
            else
            {

#line 25
                Hit_0 _S748 = traceBounce_0((&st_4)->org_0, (&st_4)->dir_0, (&st_4)->cls_0, &kernelContext_53);

#line 25
                h_17 = _S748;

#line 25
            }

#line 25
            thread Hit_0 _S749 = h_17;

#line 25
            bool _S750 = shadePath_0(&st_4, &_S749, depth_5, pixel_13, sampleIdx_2, &kernelContext_53);
            if(!_S750)
            {

#line 27
                break;
            }

#line 23
            depth_5 = depth_5 + 1U;

#line 23
        }

#line 23
        thread PathState_0 _S751 = st_4;

#line 23
        finishPathInto_0(&_S751, pixel_13, &accRad_1, &kernelContext_53);

#line 17
        uint _S752 = k_11 + 1U;

#line 17
        ran_0 = true;

#line 17
        k_11 = _S752;

#line 17
    }

#line 32
    if(ran_0)
    {
        *((&kernelContext_53)->accum_0+o_8) = accRad_1.x;
        *((&kernelContext_53)->accum_0+_S742) = accRad_1.y;
        *((&kernelContext_53)->accum_0+_S743) = accRad_1.z;

#line 32
    }

#line 38
    return;
}

