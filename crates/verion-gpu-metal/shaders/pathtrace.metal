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


#line 2587
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 2587
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 2590
        return true;
    }

#line 2591
    uint _S2 = 3U * p_0;

#line 2591
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 2591
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2593
        return true;
    }

#line 2594
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2596
    float _S5 = pf_0(33U, kernelContext_1);

#line 2596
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


#line 817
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

#line 826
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


#line 786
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


#line 837
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 841
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 842
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 842
    }
    else
    {

#line 842
        fullW_0 = w_1;

#line 842
    }

#line 842
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 843
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 843
    }
    else
    {

#line 843
        fullH_0 = h_0;

#line 843
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 849
    float _S10 = pf_0(2U, kernelContext_2);

#line 849
    float _S11 = pf_0(105U, kernelContext_2);

#line 849
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 851
        float _S12 = pf_0(105U, kernelContext_2);

#line 851
        pixelAspect_0 = _S12;

#line 851
    }
    else
    {

#line 851
        pixelAspect_0 = 1.0f;

#line 851
    }
    float _S13 = float(fullW_0);

#line 852
    float _S14 = float(fullH_0);

#line 852
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 853
    float _S16 = pf_0(39U, kernelContext_2);

#line 853
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 854
    float _S18 = pf_0(40U, kernelContext_2);

#line 854
    float v_1 = (_S17 + _S18) * _S10;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 855
    float3 lens_0;
    if(isOrtho_0)
    {

#line 856
        lens_0 = float3(u_0, v_1, 0.0f);

#line 856
    }
    else
    {

#line 856
        lens_0 = float3(0.0f) ;

#line 856
    }

#line 856
    float _S19 = pf_0(3U, kernelContext_2);

#line 856
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 862
        float _S21 = pf_0(104U, kernelContext_2);

#line 862
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 863
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 867
            lens_0 = lens_1;

#line 867
            dc_0 = _S23;

#line 863
        }
        else
        {

#line 871
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 871
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 873
            lens_0 = lens_2;

#line 873
            dc_0 = _S26;

#line 863
        }

#line 859
    }
    else
    {

#line 878
        if(isOrtho_0)
        {

#line 878
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 878
        }
        else
        {

#line 878
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 878
        }

#line 859
    }

#line 880
    thread PathState_0 s_1;

#line 880
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 884
        float st_0 = _S28 * _S27;

#line 884
        float _S29 = pf_0(9U, kernelContext_2);

#line 884
        float _S30 = pf_0(13U, kernelContext_2);

#line 884
        float _S31 = pf_0(17U, kernelContext_2);

#line 891
        float3 _S32 = float3(_S29, _S30, _S31);

#line 891
        float _S33 = pf_0(87U, kernelContext_2);

#line 891
        float _S34 = pf_0(91U, kernelContext_2);

#line 891
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 890
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 890
        float _S37 = pf_0(10U, kernelContext_2);

#line 890
        float _S38 = pf_0(14U, kernelContext_2);

#line 890
        float _S39 = pf_0(18U, kernelContext_2);

#line 896
        float3 _S40 = float3(_S37, _S38, _S39);

#line 896
        float _S41 = pf_0(88U, kernelContext_2);

#line 896
        float _S42 = pf_0(92U, kernelContext_2);

#line 896
        float _S43 = pf_0(96U, kernelContext_2);

#line 895
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 895
        float _S44 = pf_0(11U, kernelContext_2);

#line 895
        float _S45 = pf_0(15U, kernelContext_2);

#line 895
        float _S46 = pf_0(19U, kernelContext_2);

#line 901
        float3 _S47 = float3(_S44, _S45, _S46);

#line 901
        float _S48 = pf_0(89U, kernelContext_2);

#line 901
        float _S49 = pf_0(93U, kernelContext_2);

#line 901
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 882
    }
    else
    {

#line 882
        uint r_1 = 0U;

#line 913
        for(;;)
        {

#line 913
            if(r_1 < 3U)
            {
            }
            else
            {

#line 913
                break;
            }
            uint _S51 = 4U * r_1;

#line 915
            uint _S52 = 8U + _S51;

#line 915
            uint _S53 = 9U + _S51;

#line 915
            uint _S54 = 10U + _S51;

#line 915
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

#line 913
            r_1 = r_1 + 1U;

#line 913
        }

#line 918
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 882
    }

#line 920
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
    float3 _S55 = float3(0.0f) ;

#line 932
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 932
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 932
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 932
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 932
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 932
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 806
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


#line 936 "shaders/include/pt_core.slang"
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

#line 945
        bool _S56 = ((&q_1)->next());

#line 945
        if(_S56)
        {
        }
        else
        {

#line 945
            break;
        }

#line 945
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 947
    bool _S58 = _S57 == 1U;

#line 947
    (&h_1)->hit_0 = _S58;

#line 947
    uint _S59;
    if(_S58)
    {

#line 948
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 948
        _S59 = _S60;

#line 948
    }
    else
    {

#line 948
        _S59 = 0U;

#line 948
    }

#line 948
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 949
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 949
        _S59 = _S61;

#line 949
    }
    else
    {

#line 949
        _S59 = 0U;

#line 949
    }

#line 949
    (&h_1)->prim_0 = _S59;

#line 949
    float _S62;
    if((&h_1)->hit_0)
    {

#line 950
        float _S63 = ((&q_1)->get_committed_distance());

#line 950
        _S62 = _S63;

#line 950
    }
    else
    {

#line 950
        _S62 = 0.0f;

#line 950
    }

#line 950
    (&h_1)->t_0 = _S62;

#line 950
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 951
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 951
        _S64 = _S65;

#line 951
    }
    else
    {

#line 951
        _S64 = float2(0.0f) ;

#line 951
    }

#line 951
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 972
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 972
    float _S66 = pf_0(101U, kernelContext_4);

#line 972
    float _S67 = pf_0(102U, kernelContext_4);

#line 972
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 976
        _S68 = _S67 <= 0.0f;

#line 976
    }
    else
    {

#line 976
        _S68 = false;

#line 976
    }

#line 976
    if(_S68)
    {

#line 976
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 977
    float _S70 = pf_0(10U, kernelContext_4);

#line 977
    float _S71 = pf_0(14U, kernelContext_4);

#line 977
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 979
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 980
        tMin_1 = _S66 / _S73;

#line 980
    }
    else
    {

#line 980
        tMin_1 = 0.0f;

#line 980
    }

#line 980
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 981
        tMax_1 = _S67 / _S73;

#line 981
    }
    else
    {

#line 981
        tMax_1 = 1.00000001504746622e+30f;

#line 981
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 985
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 966
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 966
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 968
        rayMask_1 = 2U;

#line 968
    }
    else
    {

#line 968
        if(cls_1 == 1U)
        {

#line 968
            rayMask_1 = 4U;

#line 968
        }
        else
        {

#line 968
            rayMask_1 = 8U;

#line 968
        }

#line 968
    }

#line 968
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 69
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1213
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1213
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1601
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1604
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


#line 1214 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1214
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
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_25)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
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


#line 990
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_28)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_28->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_28->instances_0[inst_3];
    uint _S158 = inst_3 + 4U;

#line 995
    float3 _S159 = vertexPos_0(kernelContext_28->indices_0[tri_1] + vo_1, kernelContext_28);

#line 995
    float3 _S160 = transformPoint_0(_S158, _S159, kernelContext_28);

#line 995
    float3 _S161 = vertexPos_0(kernelContext_28->indices_0[tri_1 + 1U] + vo_1, kernelContext_28);

#line 995
    float3 _S162 = transformPoint_0(_S158, _S161, kernelContext_28);

#line 995
    float3 _S163 = vertexPos_0(kernelContext_28->indices_0[tri_1 + 2U] + vo_1, kernelContext_28);

#line 995
    float3 _S164 = transformPoint_0(_S158, _S163, kernelContext_28);


    float3 c_5 = cross(_S162 - _S160, _S164 - _S160);
    float l2_0 = dot(c_5, c_5);

#line 999
    float3 _S165;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1000
        _S165 = c_5 * float3(rsqrt(l2_0)) ;

#line 1000
    }
    else
    {

#line 1000
        _S165 = float3(0.0f, 1.0f, 0.0f);

#line 1000
    }

#line 1000
    return _S165;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_29)
{

#line 1018
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1021
    uint hop_0 = 0U;

#line 1021
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1022
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1022
            break;
        }
        float rem_0 = tMax_2 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1026
            return false;
        }

#line 1027
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_29->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1034
            bool _S166 = ((&q_3)->next());

#line 1034
            if(_S166)
            {
            }
            else
            {

#line 1034
                break;
            }

#line 1034
        }
        uint _S167 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1035
        if(_S167 != 1U)
        {

#line 1036
            return false;
        }

#line 1037
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S168 = ((&q_3)->get_committed_instance_id());

#line 1038
        if(_S168 == targetInst_0)
        {
            uint prim_2 = ((&q_3)->get_committed_primitive_id());

#line 1040
            float3 _S169 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_29);

            if((dot(rd_0, _S169)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S169;
                *exitPrim_0 = prim_2;
                float2 _S170 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1047
                *exitBary_0 = _S170;
                return true;
            }

#line 1038
        }

#line 1051
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1022
        hop_0 = hop_0 + 1U;

#line 1022
        walked_0 = walked_1;

#line 1022
    }

#line 1053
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


#line 1058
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

#line 1068
    float3 _S176 = vertexNormal_0(i0_1, kernelContext_31);
    float3 _S177 = float3(b0_0)  * _S176;

#line 1069
    float3 _S178 = vertexNormal_0(i1_0, kernelContext_31);

#line 1069
    float3 _S179 = _S177 + float3(b1_1)  * _S178;

#line 1069
    float3 _S180 = vertexNormal_0(i2_0, kernelContext_31);

#line 1069
    float3 nsObj_0 = _S179 + float3(b2_1)  * _S180;

#line 1069
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1071
        float3 _S181 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_31);

        float3 ns_1 = normalize(_S181);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1074
            ns_0 = - ns_1;

#line 1074
        }
        else
        {

#line 1074
            ns_0 = ns_1;

#line 1074
        }

#line 1071
    }
    else
    {

#line 1071
        ns_0 = ngOut_0;

#line 1071
    }

#line 1077
    uint mi_1 = kernelContext_31->instances_0[inst_4 + 2U] * 44U;
    uint texNm_0 = uint(kernelContext_31->materials_0[mi_1 + 13U]);

#line 1078
    bool _S182;
    if(texNm_0 > 0U)
    {

#line 1079
        _S182 = bumpWeight_0 > 0.0099999997764825821f;

#line 1079
    }
    else
    {

#line 1079
        _S182 = false;

#line 1079
    }

#line 1079
    if(_S182)
    {
        uint _S183 = inst_4 + 4U;

#line 1081
        float3 _S184 = vertexPos_0(i0_1, kernelContext_31);

#line 1081
        float3 _S185 = transformPoint_0(_S183, _S184, kernelContext_31);

#line 1081
        float3 _S186 = vertexPos_0(i1_0, kernelContext_31);

#line 1081
        float3 _S187 = transformPoint_0(_S183, _S186, kernelContext_31);

#line 1081
        float3 _S188 = vertexPos_0(i2_0, kernelContext_31);

#line 1081
        float3 _S189 = transformPoint_0(_S183, _S188, kernelContext_31);


        float3 e1_0 = _S187 - _S185;
        float3 e2_0 = _S189 - _S185;
        uint _S190 = 8U * i0_1;

#line 1086
        float2 uv0_1 = float2(kernelContext_31->uvs_0[_S190], kernelContext_31->uvs_0[_S190 + 1U]);
        uint _S191 = 8U * i1_0;
        uint _S192 = 8U * i2_0;
        float2 _S193 = float2(kernelContext_31->uvs_0[_S191], kernelContext_31->uvs_0[_S191 + 1U]) - uv0_1;

#line 1089
        float2 _S194 = float2(kernelContext_31->uvs_0[_S192], kernelContext_31->uvs_0[_S192 + 1U]) - uv0_1;

#line 1089
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S193 + float2(b2_1)  * _S194;


        float _S195 = _S193.x;

#line 1092
        float _S196 = _S194.y;

#line 1092
        float _S197 = _S194.x;

#line 1092
        float _S198 = _S193.y;

#line 1092
        float det_0 = _S195 * _S196 - _S197 * _S198;

#line 1092
        float3 _S199 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S196)  - e2_0 * float3(_S198) ) / _S199;
        float3 dPdv_0 = (e2_0 * float3(_S195)  - e1_0 * float3(_S197) ) / _S199;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1096
            _S182 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1096
        }
        else
        {

#line 1096
            _S182 = false;

#line 1096
        }

#line 1096
        if(_S182)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1099
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1100
                bt_1 = - bt_0;

#line 1100
            }
            else
            {

#line 1100
                bt_1 = bt_0;

#line 1100
            }

#line 1100
            float3 _S200 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_31);

            float3 nt_0 = _S200 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_31->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1103
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1096
        }

#line 1079
    }

#line 1107
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1107
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1107
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_32)
{

#line 1127
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S201 = float3(1.0f) ;

#line 1130
    *rwThr_0 = _S201;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1131
    float3 _S202 = float3(1.0f) ;

    float3 sssAlpha_0 = _S202 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S203 = float3(9.9999997473787516e-05f) ;
    float3 _S204 = _S202 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S201 - sssAlpha_0), _S203)), float3(0.18000000715255737f) , _S201), _S203);


    float _S205 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S206 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S207 = - ngIn_0;

#line 1144
    thread float3 tIn_0;

#line 1144
    thread float3 bIn_0;
    basis_0(_S207, &tIn_0, &bIn_0);
    float _S208 = Rng_next_0(rng_2);

#line 1146
    float _S209 = Rng_next_0(rng_2);

#line 1146
    float3 dLoc_0 = cosineLocal_0(_S208, _S209);

#line 1146
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S207);

#line 1146
    uint step_0 = 0U;

#line 1146
    float3 pos_0 = _S206;


    for(;;)
    {

#line 1149
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1149
            break;
        }
        float3 _S210 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S210.x + _S210.y + _S210.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1154
            return false;
        }

#line 1155
        float3 cpdf_0 = _S210 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S211 = cpdf_0.x;

#line 1157
        uint ch_0;

#line 1157
        if(uc_0 < _S211)
        {

#line 1157
            ch_0 = 0U;

#line 1157
        }
        else
        {

#line 1157
            if(uc_0 < (_S211 + cpdf_0.y))
            {

#line 1157
                ch_0 = 1U;

#line 1157
            }
            else
            {

#line 1157
                ch_0 = 2U;

#line 1157
            }

#line 1157
        }

        float _S212 = Rng_next_0(rng_2);

#line 1159
        float tStep_0 = - log(max(1.0f - _S212, 9.99999997475242708e-07f)) / _S204[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1164
        bool _S213 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_32);
        if(_S213)
        {
            float3 tr_0 = exp(- _S204 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1170
                return false;
            }

#line 1171
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1173
            float3 _S214 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S205, kernelContext_32);
            *nExitShade_0 = _S214;
            return true;
        }

#line 1175
        float3 _S215 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S215;
        float3 tr_1 = exp(- _S204 * _S215);
        float pdfScat_0 = dot(cpdf_0, _S204 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1182
            return false;
        }

#line 1183
        *rwThr_0 = *rwThr_0 * (_S204 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S216 = Rng_next_0(rng_2);

#line 1186
        float cosT_0 = 1.0f - 2.0f * _S216;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S217 = Rng_next_0(rng_2);

#line 1188
        float phi_1 = 6.2831854820251465f * _S217;
        float3 _S218 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S219 = Rng_next_0(rng_2);

#line 1195
            if(_S219 > pr_0)
            {

#line 1196
                return false;
            }

#line 1197
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1192
        }

#line 1149
        uint _S220 = step_0 + 1U;

#line 1149
        rd_1 = _S218;

#line 1149
        step_0 = _S220;

#line 1149
        pos_0 = pos_1;

#line 1149
    }

#line 1200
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
    float ior_1;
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
    (&l_1)->specular_1 = _S244 * _S245 * float3(core_0)  + float3((_S246 * (_S241 * fresnelDielectric_0(_S238, s_5->eta_1) * s_5->tComp_0 + _S247 * fresnelDielectric_0(_S238, s_5->ior_1)) * core_0)) ;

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
void addSlot_0(uint pixel_6, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_38)
{

#line 369
    bool _S254;

    if(any(isnan(u_1)))
    {

#line 371
        _S254 = true;

#line 371
    }
    else
    {

#line 371
        _S254 = any(isinf(u_1));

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
    float w_5 = lum_0(u_1);
    float wd_0 = w_5 + lum_0(s_6);
    float device* _S255 = kernelContext_38->lighting_0+o_3;

#line 376
    *_S255 = *_S255 + u_1.x;
    float device* _S256 = kernelContext_38->lighting_0+(o_3 + 1U);

#line 377
    *_S256 = *_S256 + u_1.y;
    float device* _S257 = kernelContext_38->lighting_0+(o_3 + 2U);

#line 378
    *_S257 = *_S257 + u_1.z;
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


#line 1216
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1216
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1486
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


#line 1239
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S270 = Rng_next_0(rng_3);

#line 1247
    float angle_0 = _S270 * 6.2831854820251465f;
    float _S271 = Rng_next_0(rng_3);

#line 1248
    float rad_1 = sqrt(_S271) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1250
    bool _S272;
    if((*dx_0) != int(0))
    {

#line 1251
        _S272 = true;

#line 1251
    }
    else
    {

#line 1251
        _S272 = (*dy_0) != int(0);

#line 1251
    }

#line 1251
    return _S272;
}


#line 1219
bool restirCompatible_0(uint ro_1, float3 p_6, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_40)
{
    if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1222
        return false;
    }
    if((dot(float3(*(kernelContext_40->restir_0+(ro_1 + 11U)), *(kernelContext_40->restir_0+(ro_1 + 12U)), *(kernelContext_40->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1225
        return false;
    }

#line 1226
    if((abs(*(kernelContext_40->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1227
        return false;
    }

#line 1228
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_40->restir_0+(ro_1 + 15U));

#line 1230
        bool _S273;

        if((as_type<uint>((*(kernelContext_40->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1232
            _S273 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1232
        }
        else
        {

#line 1232
            _S273 = false;

#line 1232
        }

#line 1231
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


#line 1505
void restirGIPrepare_0(uint pixel_8, uint objMat_2, float3 p_7, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_42)
{
    uint w_6 = kernelContext_42->params_0[int(0)];
    uint _S275 = kernelContext_42->params_0[int(6)] & 1U;
    float _S276 = float(max(kernelContext_42->params_0[int(38)], 1U));



    float3 _S277 = float3(0.0f) ;

#line 1513
    bool hasHistory_0;



    if(kernelContext_42->params_0[int(6)] > 0U)
    {

#line 1517
        hasHistory_0 = true;

#line 1517
    }
    else
    {

#line 1517
        hasHistory_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1517
    }

#line 1517
    uint k_1;

#line 1517
    float pSel_0;

#line 1517
    float mTotal_0;

#line 1517
    float wsum_0;

#line 1517
    float3 cSel_0;

#line 1517
    float3 xSel_0;

#line 1517
    float3 nSel_0;

#line 1517
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1518
        bool crossFrame_0;

        if(kernelContext_42->params_0[int(6)] == 0U)
        {

#line 1520
            crossFrame_0 = kernelContext_42->params_0[int(99)] != 0U;

#line 1520
        }
        else
        {

#line 1520
            crossFrame_0 = false;

#line 1520
        }
        uint _S278 = pixel_8 % w_6;

#line 1521
        int nx_2 = int(_S278);
        uint _S279 = pixel_8 / w_6;

#line 1522
        int ny_0 = int(_S279);

#line 1522
        uint _S280;

        if(crossFrame_0)
        {

#line 1524
            _S280 = 0U;

#line 1524
        }
        else
        {

#line 1524
            _S280 = kernelContext_42->params_0[int(85)];

#line 1524
        }
        int _S281 = int(kernelContext_42->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_42->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_42->params_0[int(43)] * 1759714724U)));

#line 1528
        pSel_0 = 0.0f;

#line 1528
        cSel_0 = _S277;

#line 1528
        xSel_0 = _S277;

#line 1528
        nSel_0 = _S277;

#line 1528
        lSel_0 = _S277;

#line 1528
        k_1 = 0U;

#line 1528
        mTotal_0 = 0.0f;

#line 1528
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1529
            if(k_1 < (1U + _S280))
            {
            }
            else
            {

#line 1529
                break;
            }

#line 1529
            bool _S282;

#line 1529
            bool _S283;

#line 1529
            int ny_1;

#line 1529
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1535
                thread int dy_1;
                bool _S284 = sampleDiskOffset_0(_S281, &nrng_0, &dx_1, &dy_1);

#line 1536
                if(!_S284)
                {

#line 1537
                    k_1 = k_1 + 1U;

#line 1529
                    continue;
                }

#line 1538
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1540
                    hasHistory_0 = true;

#line 1540
                }
                else
                {

#line 1540
                    hasHistory_0 = ny_2 < int(0);

#line 1540
                }

#line 1540
                if(hasHistory_0)
                {

#line 1540
                    _S282 = true;

#line 1540
                }
                else
                {

#line 1540
                    _S282 = nx_4 >= int(w_6);

#line 1540
                }

#line 1540
                if(_S282)
                {

#line 1540
                    _S283 = true;

#line 1540
                }
                else
                {

#line 1540
                    _S283 = ny_2 >= int(kernelContext_42->params_0[int(1)]);

#line 1540
                }

#line 1540
                if(_S283)
                {

#line 1541
                    k_1 = k_1 + 1U;

#line 1529
                    continue;
                }

#line 1529
                ny_1 = ny_2;

#line 1529
                nx_3 = nx_4;



            }
            else
            {

#line 1533
                ny_1 = ny_0;

#line 1533
                nx_3 = nx_2;

#line 1533
            }

#line 1543
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S275 ^ 1U);

#line 1543
            float _S285 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1544
                hasHistory_0 = k_1 == 0U;

#line 1544
            }
            else
            {

#line 1544
                hasHistory_0 = false;

#line 1544
            }

#line 1544
            bool _S286 = restirCompatible_0(ro_2, p_7, n_7, pHitT_2, _S285, objMat_2, hasHistory_0, kernelContext_42);

#line 1544
            if(!_S286)
            {

#line 1545
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1546
            float _S287 = min(*(kernelContext_42->restir_0+(ro_2 + 26U)), _S276);
            if(_S287 <= 0.0f)
            {

#line 1548
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1549
            float mTotal_1 = mTotal_0 + _S287;
            if((as_type<uint>((*(kernelContext_42->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1550
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1552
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

#line 1563
                _S282 = true;

#line 1563
            }
            else
            {

#line 1563
                _S282 = dR_0 < 0.0010000000474974513f;

#line 1563
            }

#line 1563
            if(_S282)
            {

#line 1563
                _S283 = true;

#line 1563
            }
            else
            {

#line 1563
                _S283 = dQ_0 < 0.0010000000474974513f;

#line 1563
            }

#line 1563
            bool _S288;

#line 1563
            if(_S283)
            {

#line 1563
                _S288 = true;

#line 1563
            }
            else
            {

#line 1563
                _S288 = cosR_0 < 0.05000000074505806f;

#line 1563
            }

#line 1563
            bool _S289;

#line 1563
            if(_S288)
            {

#line 1563
                _S289 = true;

#line 1563
            }
            else
            {

#line 1563
                _S289 = cosQ_0 < 0.05000000074505806f;

#line 1563
            }

#line 1563
            if(_S289)
            {

#line 1563
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1565
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1565
            bool _S290;
            if(jac_0 > 5.0f)
            {

#line 1566
                _S290 = true;

#line 1566
            }
            else
            {

#line 1566
                _S290 = jac_0 < 0.20000000298023224f;

#line 1566
            }

#line 1566
            if(_S290)
            {

#line 1566
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1529
            float3 _S291 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_42);

#line 1568
            float3 c_8 = _S291 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1569
            bool _S292;
            if(phat_0 <= 0.0f)
            {

#line 1570
                _S292 = true;

#line 1570
            }
            else
            {

#line 1570
                _S292 = !isfinite(phat_0);

#line 1570
            }

#line 1570
            bool _S293;

#line 1570
            if(_S292)
            {

#line 1570
                _S293 = true;

#line 1570
            }
            else
            {

#line 1570
                bool _S294 = occluded_0(p_7, wi_1, dR_0 * 0.99900001287460327f, kernelContext_42);

#line 1570
                _S293 = _S294;

#line 1570
            }

#line 1570
            if(_S293)
            {

#line 1570
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1572
            float wgt_0 = phat_0 * *(kernelContext_42->restir_0+(ro_2 + 25U)) * _S287 * jac_0;

#line 1572
            bool _S295;
            if(!isfinite(wgt_0))
            {

#line 1573
                _S295 = true;

#line 1573
            }
            else
            {

#line 1573
                _S295 = wgt_0 <= 0.0f;

#line 1573
            }

#line 1573
            if(_S295)
            {

#line 1573
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1529
                continue;
            }

#line 1575
            float wsum_1 = wsum_0 + wgt_0;
            float _S296 = Rng_next_0(rng_4);

#line 1576
            float pSel_1;

#line 1576
            float3 cSel_1;

#line 1576
            float3 xSel_1;

#line 1576
            float3 nSel_1;

#line 1576
            float3 lSel_1;

#line 1576
            if((_S296 * wsum_1) < wgt_0)
            {

#line 1576
                pSel_1 = phat_0;

#line 1576
                cSel_1 = c_8;

#line 1576
                xSel_1 = x2_0;

#line 1576
                nSel_1 = n2_1;

#line 1576
                lSel_1 = l2_1;

#line 1576
            }
            else
            {

#line 1576
                pSel_1 = pSel_0;

#line 1576
                cSel_1 = cSel_0;

#line 1576
                xSel_1 = xSel_0;

#line 1576
                nSel_1 = nSel_0;

#line 1576
                lSel_1 = lSel_0;

#line 1576
            }

#line 1576
            pSel_0 = pSel_1;

#line 1576
            cSel_0 = cSel_1;

#line 1576
            xSel_0 = xSel_1;

#line 1576
            nSel_0 = nSel_1;

#line 1576
            lSel_0 = lSel_1;

#line 1576
            mTotal_0 = mTotal_1;

#line 1576
            wsum_0 = wsum_1;

#line 1529
            k_1 = k_1 + 1U;

#line 1529
        }

#line 1518
    }
    else
    {

#line 1518
        pSel_0 = 0.0f;

#line 1518
        cSel_0 = _S277;

#line 1518
        xSel_0 = _S277;

#line 1518
        nSel_0 = _S277;

#line 1518
        lSel_0 = _S277;

#line 1518
        wsum_0 = 0.0f;

#line 1518
        mTotal_0 = 0.0f;

#line 1518
    }

#line 1586
    uint so_0 = restirScratch_0(pixel_8);
    *(kernelContext_42->restir_0+so_0) = wsum_0;
    *(kernelContext_42->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_42->restir_0+(so_0 + 2U)) = pSel_0;

#line 1589
    k_1 = 0U;
    for(;;)
    {

#line 1590
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1590
            break;
        }
        *(kernelContext_42->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_42->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1590
        k_1 = k_1 + 1U;

#line 1590
    }

#line 1597
    *(kernelContext_42->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 448
uint sampleAlias_0(float device* table_0, uint base_3, uint n_8, float u_2)
{
    float x_4 = u_2 * float(n_8);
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


#line 1257
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_8, float3 n_9, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_43)
{
    uint o_4 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_43->emitters_0[o_4], kernelContext_43->emitters_0[o_4 + 1U], kernelContext_43->emitters_0[o_4 + 2U]);
    float3 b_1 = float3(kernelContext_43->emitters_0[o_4 + 3U], kernelContext_43->emitters_0[o_4 + 4U], kernelContext_43->emitters_0[o_4 + 5U]);
    float3 c_9 = float3(kernelContext_43->emitters_0[o_4 + 6U], kernelContext_43->emitters_0[o_4 + 7U], kernelContext_43->emitters_0[o_4 + 8U]);
    float3 toL_0 = x_5 - p_8;
    float d2_0 = dot(toL_0, toL_0);
    float _S300 = sqrt(d2_0);

#line 1265
    *dist_0 = _S300;
    float3 _S301 = toL_0 / float3(max(_S300, 9.99999997475242708e-07f)) ;

#line 1266
    *wi_2 = _S301;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S301));
    *cosi_1 = dot(n_9, _S301);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_43->emitters_0[o_4 + 15U]);
    *g_0 = float3(kernelContext_43->emitters_0[o_4 + 9U], kernelContext_43->emitters_0[o_4 + 10U], kernelContext_43->emitters_0[o_4 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_43->emitters_0[o_4 + 13U] * d2_0 / (max(kernelContext_43->emitters_0[o_4 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1273
    bool _S302;

    if((*cosi_1) > 0.0f)
    {

#line 1275
        _S302 = cosl_0 > 9.9999997473787516e-06f;

#line 1275
    }
    else
    {

#line 1275
        _S302 = false;

#line 1275
    }

#line 1275
    if(_S302)
    {

#line 1275
        _S302 = sp_0 > 0.0f;

#line 1275
    }
    else
    {

#line 1275
        _S302 = false;

#line 1275
    }

#line 1275
    if(_S302)
    {

#line 1275
        _S302 = d2_0 > 9.999999960041972e-13f;

#line 1275
    }
    else
    {

#line 1275
        _S302 = false;

#line 1275
    }

#line 1275
    if(_S302)
    {

#line 1275
        _S302 = ((as_type<uint>((kernelContext_43->emitters_0[o_4 + 14U]))) & recv_0) != 0U;

#line 1275
    }
    else
    {

#line 1275
        _S302 = false;

#line 1275
    }

#line 1275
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


#line 1279
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1279
    float _S309 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S310 = plsa_1 * plsa_1;

#line 1282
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


#line 1299
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_9, float3 n_10, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_44)
{

#line 1299
    uint selE_0;

#line 1299
    float q_6;

#line 1299
    float phat_1;

#line 1299
    float selPhat_0;

#line 1299
    float3 selX_0;

#line 1299
    bool hasHistory_1;

    uint w_7 = kernelContext_44->params_0[int(0)];
    uint cur_0 = kernelContext_44->params_0[int(6)] & 1U;
    uint _S311 = kernelContext_44->params_0[int(23)];
    float _S312 = float(max(kernelContext_44->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_44->params_0[int(37)], 1U));



    float3 _S313 = float3(0.0f) ;

#line 1309
    uint selE_1 = 0U;

#line 1309
    float selPhat_1 = 0.0f;

#line 1309
    float3 selX_1 = _S313;

#line 1309
    uint k_2 = 0U;

#line 1309
    float mTotal_2 = 0.0f;

#line 1309
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1311
        if(k_2 < (max(kernelContext_44->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1311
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

#line 1324
            q_6 = kernelContext_44->emitters_0[o_5 + 13U] / area_0;

#line 1324
        }
        else
        {

#line 1324
            q_6 = 0.0f;

#line 1324
        }
        thread float3 wi_3;

#line 1325
        thread float3 g_1;
        thread float dist_1;

#line 1326
        thread float cosi_2;

#line 1326
        thread float plsa_2;

        if(q_6 > 0.0f)
        {

#line 1328
            bool _S314 = restirLight_0(lo_0, recv_1, x_7, p_9, n_10, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_44);

#line 1328
            hasHistory_1 = _S314;

#line 1328
        }
        else
        {

#line 1328
            hasHistory_1 = false;

#line 1328
        }

#line 1328
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1330
            float3 _S315 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_44);
            float _S316 = lum_0(_S315 * g_1);

#line 1331
            float _S317 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1331
            phat_1 = _S316 * _S317;

#line 1328
        }
        else
        {

#line 1328
            phat_1 = 0.0f;

#line 1328
        }

#line 1333
        float wgt_1 = phat_1 / max(q_6, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S318 = Rng_next_0(rng_5);

#line 1338
            if((_S318 * wsum_3) < wgt_1)
            {

#line 1338
                selE_0 = lo_0 + 1U;

#line 1338
                selPhat_0 = phat_1;

#line 1338
                selX_0 = x_7;

#line 1338
            }
            else
            {

#line 1338
                selE_0 = selE_1;

#line 1338
                selPhat_0 = selPhat_1;

#line 1338
                selX_0 = selX_1;

#line 1338
            }

#line 1338
            selE_1 = selE_0;

#line 1338
            selPhat_1 = selPhat_0;

#line 1338
            selX_1 = selX_0;

#line 1338
            wsum_2 = wsum_3;

#line 1335
        }

#line 1311
        k_2 = k_2 + 1U;

#line 1311
        mTotal_2 = mTotal_3;

#line 1311
    }

#line 1347
    if(kernelContext_44->params_0[int(6)] > 0U)
    {

#line 1347
        hasHistory_1 = true;

#line 1347
    }
    else
    {

#line 1347
        hasHistory_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1347
    }

#line 1347
    uint k_3;

#line 1347
    bool crossFrame_1;

#line 1347
    bool _S319;

#line 1347
    bool _S320;

#line 1347
    bool _S321;

#line 1347
    int ny_3;

#line 1347
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_44->params_0[int(6)] == 0U)
        {

#line 1350
            crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1350
        }
        else
        {

#line 1350
            crossFrame_1 = false;

#line 1350
        }
        uint _S322 = pixel_9 % w_7;

#line 1351
        int nx_6 = int(_S322);
        uint _S323 = pixel_9 / w_7;

#line 1352
        int ny_4 = int(_S323);



        if(crossFrame_1)
        {

#line 1356
            k_2 = 0U;

#line 1356
        }
        else
        {

#line 1356
            k_2 = kernelContext_44->params_0[int(85)];

#line 1356
        }
        int _S324 = int(kernelContext_44->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1361
        k_3 = 0U;
        for(;;)
        {

#line 1362
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1362
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1368
                thread int dy_2;
                bool _S325 = sampleDiskOffset_0(_S324, &nrng_1, &dx_2, &dy_2);

#line 1369
                if(!_S325)
                {

#line 1370
                    k_3 = k_3 + 1U;

#line 1362
                    continue;
                }

#line 1371
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1373
                    _S319 = true;

#line 1373
                }
                else
                {

#line 1373
                    _S319 = ny_5 < int(0);

#line 1373
                }

#line 1373
                if(_S319)
                {

#line 1373
                    _S320 = true;

#line 1373
                }
                else
                {

#line 1373
                    _S320 = nx_7 >= int(w_7);

#line 1373
                }

#line 1373
                if(_S320)
                {

#line 1373
                    _S321 = true;

#line 1373
                }
                else
                {

#line 1373
                    _S321 = ny_5 >= int(kernelContext_44->params_0[int(1)]);

#line 1373
                }

#line 1373
                if(_S321)
                {

#line 1374
                    k_3 = k_3 + 1U;

#line 1362
                    continue;
                }

#line 1362
                ny_3 = ny_5;

#line 1362
                nx_5 = nx_7;



            }
            else
            {

#line 1366
                ny_3 = ny_4;

#line 1366
                nx_5 = nx_6;

#line 1366
            }

#line 1376
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1376
            float _S326 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1377
                _S319 = k_3 == 0U;

#line 1377
            }
            else
            {

#line 1377
                _S319 = false;

#line 1377
            }

#line 1377
            bool _S327 = restirCompatible_0(ro_3, p_9, n_10, pHitT_3, _S326, objMat_3, _S319, kernelContext_44);

#line 1377
            if(!_S327)
            {

#line 1378
                k_3 = k_3 + 1U;

#line 1362
                continue;
            }

#line 1379
            float _S328 = min(*(kernelContext_44->restir_0+(ro_3 + 5U)), _S312);
            if(_S328 <= 0.0f)
            {

#line 1381
                k_3 = k_3 + 1U;

#line 1362
                continue;
            }

#line 1382
            uint ei_0 = (as_type<uint>((*(kernelContext_44->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S328;
            if(ei_0 == 0U)
            {

#line 1384
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1362
                continue;
            }

#line 1386
            float3 xc_0 = float3(*(kernelContext_44->restir_0+(ro_3 + 1U)), *(kernelContext_44->restir_0+(ro_3 + 2U)), *(kernelContext_44->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1387
            thread float3 g_2;
            thread float dist_2;

#line 1388
            thread float cosi_3;

#line 1388
            thread float plsa_3;

#line 1388
            bool _S329 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_9, n_10, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_44);

            if(_S329)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1392
                float3 _S330 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_44);
                float _S331 = lum_0(_S330 * g_2);

#line 1393
                float _S332 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1393
                q_6 = _S331 * _S332;

#line 1390
            }
            else
            {

#line 1390
                q_6 = 0.0f;

#line 1390
            }

#line 1395
            float wgt_2 = q_6 * *(kernelContext_44->restir_0+(ro_3 + 4U)) * _S328;
            if(wgt_2 > 0.0f)
            {

#line 1396
                _S320 = isfinite(wgt_2);

#line 1396
            }
            else
            {

#line 1396
                _S320 = false;

#line 1396
            }

#line 1396
            if(_S320)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S333 = Rng_next_0(rng_5);

#line 1399
                if((_S333 * wsum_4) < wgt_2)
                {

#line 1399
                    selE_0 = ei_0;

#line 1399
                    phat_1 = q_6;

#line 1399
                    selX_0 = xc_0;

#line 1399
                }
                else
                {

#line 1399
                    selE_0 = selE_1;

#line 1399
                    phat_1 = selPhat_1;

#line 1399
                    selX_0 = selX_1;

#line 1399
                }

#line 1399
                selPhat_0 = wsum_4;

#line 1396
            }
            else
            {

#line 1396
                selE_0 = selE_1;

#line 1396
                phat_1 = selPhat_1;

#line 1396
                selX_0 = selX_1;

#line 1396
                selPhat_0 = wsum_2;

#line 1396
            }

#line 1396
            selE_1 = selE_0;

#line 1396
            selPhat_1 = phat_1;

#line 1396
            selX_1 = selX_0;

#line 1396
            mTotal_2 = mTotal_4;

#line 1396
            wsum_2 = selPhat_0;

#line 1362
            k_3 = k_3 + 1U;

#line 1362
        }

#line 1348
    }

#line 1408
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1409
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1409
    }
    else
    {

#line 1409
        crossFrame_1 = false;

#line 1409
    }

#line 1409
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S334 = selE_1 - 1U;

#line 1416
        thread float3 wi_5;

#line 1416
        thread float3 g_3;
        thread float dist_3;

#line 1417
        thread float cosi_4;

#line 1417
        thread float plsa_4;

#line 1417
        bool _S335 = restirLight_0(_S334, recv_1, selX_1, p_9, n_10, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_44);

#line 1417
        bool _S336 = occluded_0(p_9, wi_5, dist_3 * 0.99900001287460327f, kernelContext_44);

        (&r_6)->occ_0 = _S336;
        if(!_S336)
        {

#line 1426
            if(hasHistory_1)
            {
                if(kernelContext_44->params_0[int(6)] == 0U)
                {

#line 1428
                    crossFrame_1 = kernelContext_44->params_0[int(99)] != 0U;

#line 1428
                }
                else
                {

#line 1428
                    crossFrame_1 = false;

#line 1428
                }
                uint _S337 = pixel_9 % w_7;

#line 1429
                int nx_8 = int(_S337);
                uint _S338 = pixel_9 / w_7;

#line 1430
                int ny_6 = int(_S338);
                if(crossFrame_1)
                {

#line 1431
                    k_2 = 0U;

#line 1431
                }
                else
                {

#line 1431
                    k_2 = kernelContext_44->params_0[int(85)];

#line 1431
                }
                int _S339 = int(kernelContext_44->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_44->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_44->params_0[int(43)] * 1759714724U)));

#line 1434
                k_3 = 0U;

#line 1434
                q_6 = mInit_0;
                for(;;)
                {

#line 1435
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1435
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1441
                        thread int dy_3;
                        bool _S340 = sampleDiskOffset_0(_S339, &nrng_2, &dx_3, &dy_3);

#line 1442
                        if(!_S340)
                        {

#line 1443
                            k_3 = k_3 + 1U;

#line 1435
                            continue;
                        }

#line 1444
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1446
                            hasHistory_1 = true;

#line 1446
                        }
                        else
                        {

#line 1446
                            hasHistory_1 = ny_7 < int(0);

#line 1446
                        }

#line 1446
                        if(hasHistory_1)
                        {

#line 1446
                            _S319 = true;

#line 1446
                        }
                        else
                        {

#line 1446
                            _S319 = nx_9 >= int(w_7);

#line 1446
                        }

#line 1446
                        if(_S319)
                        {

#line 1446
                            _S320 = true;

#line 1446
                        }
                        else
                        {

#line 1446
                            _S320 = ny_7 >= int(kernelContext_44->params_0[int(1)]);

#line 1446
                        }

#line 1446
                        if(_S320)
                        {

#line 1447
                            k_3 = k_3 + 1U;

#line 1435
                            continue;
                        }

#line 1435
                        ny_3 = ny_7;

#line 1435
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1439
                        ny_3 = ny_6;

#line 1439
                        nx_5 = nx_8;

#line 1439
                    }

#line 1449
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1449
                    float _S341 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1450
                        hasHistory_1 = k_3 == 0U;

#line 1450
                    }
                    else
                    {

#line 1450
                        hasHistory_1 = false;

#line 1450
                    }

#line 1450
                    bool _S342 = restirCompatible_0(ro_4, p_9, n_10, pHitT_3, _S341, objMat_3, hasHistory_1, kernelContext_44);

#line 1450
                    if(!_S342)
                    {

#line 1451
                        k_3 = k_3 + 1U;

#line 1435
                        continue;
                    }

#line 1452
                    float _S343 = min(*(kernelContext_44->restir_0+(ro_4 + 5U)), _S312);
                    if(_S343 <= 0.0f)
                    {

#line 1454
                        k_3 = k_3 + 1U;

#line 1435
                        continue;
                    }

#line 1455
                    if(crossFrame_1)
                    {

#line 1455
                        _S319 = k_3 == 0U;

#line 1455
                    }
                    else
                    {

#line 1455
                        _S319 = false;

#line 1455
                    }

#line 1455
                    if(_S319)
                    {

#line 1455
                        selX_0 = p_9;

#line 1455
                    }
                    else
                    {

#line 1455
                        selX_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 8U)), *(kernelContext_44->restir_0+(ro_4 + 9U)), *(kernelContext_44->restir_0+(ro_4 + 10U)));

#line 1455
                    }
                    if(crossFrame_1)
                    {

#line 1456
                        _S320 = k_3 == 0U;

#line 1456
                    }
                    else
                    {

#line 1456
                        _S320 = false;

#line 1456
                    }

#line 1456
                    float3 qn_0;

#line 1456
                    if(_S320)
                    {

#line 1456
                        qn_0 = n_10;

#line 1456
                    }
                    else
                    {

#line 1456
                        qn_0 = float3(*(kernelContext_44->restir_0+(ro_4 + 11U)), *(kernelContext_44->restir_0+(ro_4 + 12U)), *(kernelContext_44->restir_0+(ro_4 + 13U)));

#line 1456
                    }
                    if((length(selX_0 - p_9)) < 9.9999997473787516e-05f)
                    {

#line 1457
                        q_6 = q_6 + _S343;


                        k_3 = k_3 + 1U;

#line 1435
                        continue;
                    }

#line 1462
                    thread float3 qwi_0;

#line 1462
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1463
                    thread float qcosi_0;

#line 1463
                    thread float qplsa_0;

#line 1463
                    bool _S344 = restirLight_0(_S334, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_44);

                    if(_S344)
                    {

#line 1465
                        bool _S345 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_44);

#line 1465
                        _S321 = !_S345;

#line 1465
                    }
                    else
                    {

#line 1465
                        _S321 = false;

#line 1465
                    }

#line 1464
                    if(_S321)
                    {

#line 1464
                        phat_1 = q_6 + _S343;

#line 1464
                    }
                    else
                    {

#line 1464
                        phat_1 = q_6;

#line 1464
                    }

#line 1464
                    q_6 = phat_1;

#line 1435
                    k_3 = k_3 + 1U;

#line 1435
                }

#line 1426
            }
            else
            {

#line 1426
                q_6 = mInit_0;

#line 1426
            }

#line 1471
            float wOut_0 = wsum_2 / max(q_6 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1472
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1472
            }
            else
            {

#line 1472
                hasHistory_1 = false;

#line 1472
            }

#line 1472
            if(hasHistory_1)
            {

#line 1472
                selPhat_1 = wOut_0;

#line 1472
            }
            else
            {

#line 1472
                selPhat_1 = 0.0f;

#line 1472
            }

#line 1472
            (&r_6)->W_0 = selPhat_1;

#line 1420
        }

#line 1414
    }

#line 1475
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_44->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_44->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_44->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_44->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S346 = kernelContext_44->restir_0+(co_2 + 4U);

#line 1480
    if((&r_6)->occ_0)
    {

#line 1480
        selPhat_1 = 0.0f;

#line 1480
    }
    else
    {

#line 1480
        selPhat_1 = (&r_6)->W_0;

#line 1480
    }

#line 1480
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
void nrcCorner_0(float3 u_3, uint level_1, uint k_4, uint thread* slot_1, float thread* w_9)
{

    float3 s_10 = u_3 * float3(nrcLevelRes_0(level_1)) ;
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


#line 1610
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_10, uint sampleIdx_1, KernelContext_0 thread* kernelContext_50)
{

#line 1610
    bool _S371;

#line 1610
    uint k_6;

#line 1610
    int chan_1;

#line 1610
    bool _S372;

#line 1610
    bool _S373;

#line 1610
    bool chooseEnv_0;

#line 1610
    bool _S374;

#line 1610
    bool _S375;

#line 1610
    bool suits_0;

#line 1610
    bool track_0;

#line 1610
    float dist_4;

#line 1610
    float vv_0;

#line 1610
    float us_0;

#line 1610
    float _S376;

#line 1610
    float _S377;

#line 1610
    float3 wi_6;

#line 1610
    float3 li_0;

#line 1610
    float3 li_1;

#line 1610
    float _S378 = pf_0(20U, kernelContext_50);

#line 1610
    float _S379 = pf_0(21U, kernelContext_50);

#line 1610
    float _S380 = pf_0(22U, kernelContext_50);

    float3 _S381 = float3(_S378, _S379, _S380);

#line 1612
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1613
        alive_0 = kernelContext_50->params_0[int(28)] != 0U;

#line 1613
    }
    else
    {

#line 1613
        alive_0 = false;

#line 1613
    }
    uint _S382 = kernelContext_50->params_0[int(5)];
    uint emitterCount_0 = kernelContext_50->params_0[int(23)];
    bool hasEnv_0 = kernelContext_50->params_0[int(24)] > 0U;

#line 1616
    float wDist_0;

    if(hasEnv_0)
    {

#line 1618
        if(emitterCount_0 > 0U)
        {

#line 1618
            wDist_0 = 0.5f;

#line 1618
        }
        else
        {

#line 1618
            wDist_0 = 1.0f;

#line 1618
        }

#line 1618
    }
    else
    {

#line 1618
        wDist_0 = 0.0f;

#line 1618
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = st_2->rng_0;

#line 1620
    uint cls_5 = st_2->cls_0;

#line 1620
    float3 dir_4 = st_2->dir_0;

#line 1620
    float3 org_4 = st_2->org_0;

#line 1620
    int chan_2 = st_2->chan_0;

#line 1620
    uint once_0 = 0U;

#line 1620
    float3 thr_1 = st_2->thr_0;

#line 1627
    for(;;)
    {

#line 1627
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1627
            chan_1 = chan_2;

#line 1627
            alive_0 = true;

#line 1627
            break;
        }

#line 1627
        float wB_0;

#line 1627
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1631
                _S371 = depth_4 == 0U;

#line 1631
            }
            else
            {

#line 1631
                _S371 = false;

#line 1631
            }

#line 1631
            if(_S371)
            {

#line 1631
                _S371 = kernelContext_50->params_0[int(36)] != 0U;

#line 1631
            }
            else
            {

#line 1631
                _S371 = false;

#line 1631
            }

#line 1631
            if(_S371)
            {

#line 1631
                restirClear_0(pixel_10, kernelContext_50);

#line 1631
            }


            bool _S383 = depth_4 == 0U;

#line 1634
            if(_S383)
            {

#line 1634
                _S371 = kernelContext_50->params_0[int(42)] != 0U;

#line 1634
            }
            else
            {

#line 1634
                _S371 = false;

#line 1634
            }

#line 1634
            if(_S371)
            {

#line 1634
                chan_1 = chan_2;

#line 1634
                alive_0 = false;


                break;
            }

            float3 _S384 = thr_1 * _S381;

#line 1640
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S384, kernelContext_50);
            if(alive_0)
            {

#line 1641
                addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, _S384, kernelContext_50);

#line 1641
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1648
                        _S371 = depth_4 == 1U;

#line 1648
                    }
                    else
                    {

#line 1648
                        _S371 = false;

#line 1648
                    }

#line 1648
                    if(_S371)
                    {

#line 1648
                        wDist_0 = 1.0f;

#line 1648
                    }

#line 1648
                    float _S385 = envPdf_0(dir_4, kernelContext_50);

#line 1648
                    float pl_0 = wDist_0 * _S385;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1650
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1650
                    }
                    else
                    {

#line 1650
                        wDist_0 = 1.0f;

#line 1650
                    }

#line 1650
                    wB_0 = wDist_0;

#line 1646
                }
                else
                {

#line 1646
                    wB_0 = 1.0f;

#line 1646
                }

#line 1652
                if(_S383)
                {

#line 1652
                    float3 _S386 = envRadianceBilinear_0(dir_4, kernelContext_50);

#line 1652
                    envCol_0 = _S386;

#line 1652
                }
                else
                {

#line 1652
                    float3 _S387 = envRadiance_0(dir_4, kernelContext_50);

#line 1652
                    envCol_0 = _S387;

#line 1652
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1653
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, envContrib_0, kernelContext_50);

                if(alive_0)
                {

#line 1655
                    addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, envContrib_0, kernelContext_50);

#line 1655
                }

#line 1643
            }

#line 1643
            chan_1 = chan_2;

#line 1643
            alive_0 = false;

#line 1658
            break;
        }

#line 1658
        uint _S388 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S389 = inst_5 + 3U;

#line 1662
        uint instFlags_0 = kernelContext_50->instances_0[_S389] >> 24U;
        bool _S390 = depth_4 == 0U;

#line 1663
        if(_S390)
        {

#line 1663
            _S371 = (instFlags_0 & 32U) != 0U;

#line 1663
        }
        else
        {

#line 1663
            _S371 = false;

#line 1663
        }

#line 1663
        if(_S371)
        {

#line 1663
            chan_1 = chan_2;

#line 1663
            alive_0 = false;



            break;
        }

#line 1667
        uint _S391 = hq_0->prim_0;

        uint tri_3 = kernelContext_50->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_50->instances_0[inst_5];
        uint i0_2 = kernelContext_50->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_50->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_50->indices_0[tri_3 + 2U] + vo_3;

#line 1673
        InstXform_0 _S392 = loadInstXform_0(inst_5 + 4U, kernelContext_50);

#line 1673
        float3 _S393 = vertexPos_0(i0_2, kernelContext_50);

#line 1673
        thread InstXform_0 _S394 = _S392;

#line 1673
        float3 _S395 = xformPoint_0(&_S394, _S393);

#line 1673
        float3 _S396 = vertexPos_0(i1_1, kernelContext_50);

#line 1673
        thread InstXform_0 _S397 = _S392;

#line 1673
        float3 _S398 = xformPoint_0(&_S397, _S396);

#line 1673
        float3 _S399 = vertexPos_0(i2_1, kernelContext_50);

#line 1673
        thread InstXform_0 _S400 = _S392;

#line 1673
        float3 _S401 = xformPoint_0(&_S400, _S399);

#line 1679
        float3 e1_1 = _S398 - _S395;
        float3 e2_1 = _S401 - _S395;
        float3 _S402 = cross(e1_1, e2_1);

#line 1681
        float3 nOut_0 = normalize(_S402);
        float3 wo_2 = - dir_4;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1684
            envCol_0 = nOut_0;

#line 1684
        }
        else
        {

#line 1684
            envCol_0 = - nOut_0;

#line 1684
        }

#line 1684
        float _S403 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_4 + dir_4 * float3(_S403) ;

#line 1687
        float b1_2;

#line 1687
        float b2_2;

#line 1693
        if(hq_0->hasBary_0)
        {

            float _S404 = hq_0->bary_0.y;

#line 1696
            b1_2 = hq_0->bary_0.x;

#line 1696
            b2_2 = _S404;

#line 1693
        }
        else
        {

#line 1700
            float3 e3_0 = hit_1 - _S395;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S405 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S406 = dot(e3_0, e1_1);

#line 1705
            float _S407 = dot(e3_0, e2_1);
            float _S408 = (d11_0 * _S407 - d12_0 * _S406) / _S405;

#line 1706
            b1_2 = (d22_0 * _S406 - d12_0 * _S407) / _S405;

#line 1706
            b2_2 = _S408;

#line 1693
        }

#line 1708
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1708
        bool _S409;

#line 1708
        uint lobeCls_0;

#line 1708
        float3 ns_2;

#line 1708
        float3 p_13;

#line 1708
        float3 n_13;

#line 1708
        float3 albedo_2;

        if(kernelContext_50->params_0[int(81)] != 0U)
        {

#line 1710
            float _S410 = opacityAt_0(_S388, _S391, float2(b1_2, b2_2), kernelContext_50);


            if(_S410 < 1.0f)
            {

#line 1713
                float _S411 = Rng_next_0(&rng_6);

#line 1713
                _S409 = _S411 >= _S410;

#line 1713
            }
            else
            {

#line 1713
                _S409 = false;

#line 1713
            }

#line 1713
            if(_S409)
            {
                uint miPass_0 = kernelContext_50->instances_0[inst_5 + 2U] * 44U;
                float volDens_0 = kernelContext_50->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1717
                    alive_0 = volDens_0 > 0.0f;

#line 1717
                }
                else
                {

#line 1717
                    alive_0 = false;

#line 1717
                }

#line 1717
                if(alive_0)
                {

#line 1717
                    alive_0 = outside_1;

#line 1717
                }
                else
                {

#line 1717
                    alive_0 = false;

#line 1717
                }

#line 1717
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_50->materials_0[miPass_0 + 28U], kernelContext_50->materials_0[miPass_0 + 29U], kernelContext_50->materials_0[miPass_0 + 30U]);
                    float3 _S412 = float3(1.0f) ;

#line 1720
                    float3 sigmaA_0 = ((_S412 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S413 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1721
                    k_6 = 0U;

#line 1721
                    ns_2 = _S413;

#line 1721
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1724
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1724
                            alive_0 = false;

#line 1724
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

#line 1733
                            bool _S414 = ((&wq_0)->next());

#line 1733
                            if(_S414)
                            {
                            }
                            else
                            {

#line 1733
                                break;
                            }

#line 1733
                        }
                        uint _S415 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1734
                        if(_S415 != 1U)
                        {

#line 1734
                            alive_0 = false;
                            break;
                        }

#line 1736
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S416 = ((&wq_0)->get_committed_instance_id());

#line 1738
                        uint _S417 = ((&wq_0)->get_committed_primitive_id());

#line 1738
                        float2 _S418 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1738
                        float _S419 = opacityAt_0(_S416, _S417, _S418, kernelContext_50);
                        if(_S419 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_4 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1742
                            ns_2 = wOrg_0;

#line 1742
                            wDist_0 = wDist_1;

#line 1724
                            continue;
                        }

#line 1724
                        alive_0 = true;

#line 1724
                        wDist_0 = wDist_1;

#line 1745
                        break;
                    }
                    if(alive_0)
                    {

#line 1747
                        p_13 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1747
                    }
                    else
                    {

#line 1747
                        p_13 = float3(0.0f) ;

#line 1747
                    }
                    if(hasEnv_0)
                    {

#line 1748
                        float3 _S420 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_50);

#line 1748
                        n_13 = _S420;

#line 1748
                    }
                    else
                    {

#line 1748
                        n_13 = _S381;

#line 1748
                    }

                    float3 _S421 = float3(0.0f) ;

#line 1750
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1751
                        if(lobeCls_0 < _S382)
                        {
                        }
                        else
                        {

#line 1751
                            albedo_2 = _S421;

#line 1751
                            break;
                        }
                        uint so_1 = lobeCls_0 * 20U;
                        if(kernelContext_50->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 7U])))));
                            float _S422 = sWi_0.y;

#line 1757
                            if(_S422 > 0.0f)
                            {

#line 1757
                                bool _S423 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_50);

#line 1757
                                _S371 = !_S423;

#line 1757
                            }
                            else
                            {

#line 1757
                                _S371 = false;

#line 1757
                            }

#line 1757
                            if(_S371)
                            {

#line 1757
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_50->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_50->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S422)) , _S421, float3(0.2800000011920929f) );

#line 1757
                            }
                            else
                            {

#line 1757
                                albedo_2 = _S421;

#line 1757
                            }

#line 1762
                            break;
                        }

#line 1751
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1751
                    }

#line 1751
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S412 - p_13) * (volAbs_0 * (float3(0.045000001788139343f)  * n_13 + albedo_2)), kernelContext_50);

#line 1767
                    if(!alive_0)
                    {

#line 1767
                        chan_1 = chan_2;

#line 1767
                        alive_0 = false;


                        break;
                    }

#line 1770
                    thr_1 = thr_1 * p_13;

#line 1717
                }

#line 1717
                org_4 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1717
                chan_1 = chan_2;

#line 1717
                alive_0 = true;

#line 1775
                break;
            }

#line 1710
        }

#line 1778
        float3 _S424 = offsetRayT_0(hit_1, envCol_0, _S403);
        bool _S425 = depth_4 == 1U;

#line 1779
        if(_S425)
        {

#line 1779
            _S409 = st_2->gi_0;

#line 1779
        }
        else
        {

#line 1779
            _S409 = false;

#line 1779
        }

#line 1779
        if(_S409)
        {

            uint _S426 = restirBase_0(pixel_10, kernelContext_50->params_0[int(6)] & 1U);

#line 1782
            k_6 = 0U;
            for(;;)
            {

#line 1783
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1783
                    break;
                }
                *(kernelContext_50->restir_0+(_S426 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_50->restir_0+(_S426 + 19U + k_6)) = envCol_0[k_6];

#line 1783
                k_6 = k_6 + 1U;

#line 1783
            }

#line 1788
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 1779
        }

#line 1779
        float3 _S427 = vertexNormal_0(i0_2, kernelContext_50);

#line 1779
        float3 _S428 = vertexNormal_0(i1_1, kernelContext_50);

#line 1779
        float3 _S429 = vertexNormal_0(i2_1, kernelContext_50);

#line 1779
        float3 _S430 = float3(b0_1) ;

#line 1796
        float3 nsObj_1 = _S430 * _S427 + float3(b1_2)  * _S428 + float3(b2_2)  * _S429;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1798
            thread InstXform_0 _S431 = _S392;

#line 1798
            NormalXform_0 _S432 = makeNormalXform_0(&_S431);

#line 1798
            thread NormalXform_0 _S433 = _S432;

#line 1798
            float3 _S434 = xformNormal_0(&_S433, _S427);

#line 1798
            thread NormalXform_0 _S435 = _S432;

#line 1798
            float3 _S436 = xformNormal_0(&_S435, _S428);

#line 1798
            thread NormalXform_0 _S437 = _S432;

#line 1798
            float3 _S438 = xformNormal_0(&_S437, _S429);

#line 1804
            float3 ns_3 = normalize(_S430 * _S434 + float3(b1_2)  * _S436 + float3(b2_2)  * _S438);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1805
                ns_2 = - ns_3;

#line 1805
            }
            else
            {

#line 1805
                ns_2 = ns_3;

#line 1805
            }

#line 1805
            p_13 = offsetRayT_0(shadingPointOffset_0(hit_1, _S395, _S398, _S401, _S434, _S436, _S438, b1_2, b2_2, envCol_0), envCol_0, _S403);

#line 1798
        }
        else
        {

#line 1798
            ns_2 = nOut_0;

#line 1798
            p_13 = _S424;

#line 1798
        }

#line 1810
        if(outside_1)
        {

#line 1810
            n_13 = ns_2;

#line 1810
        }
        else
        {

#line 1810
            n_13 = - ns_2;

#line 1810
        }


        uint _S439 = inst_5 + 2U;

#line 1813
        uint mi_2 = kernelContext_50->instances_0[_S439] * 44U;
        uint matFlags_0 = (as_type<uint>((kernelContext_50->materials_0[mi_2 + 35U])));
        float3 albedo_3 = float3(kernelContext_50->materials_0[mi_2], kernelContext_50->materials_0[mi_2 + 1U], kernelContext_50->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S440 = 8U * i0_2;
            uint _S441 = 8U * i1_1;
            uint _S442 = 8U * i2_1;

#line 1820
            albedo_2 = albedo_3 * (_S430 * float3(kernelContext_50->uvs_0[_S440 + 4U], kernelContext_50->uvs_0[_S440 + 5U], kernelContext_50->uvs_0[_S440 + 6U]) + float3(b1_2)  * float3(kernelContext_50->uvs_0[_S441 + 4U], kernelContext_50->uvs_0[_S441 + 5U], kernelContext_50->uvs_0[_S441 + 6U]) + float3(b2_2)  * float3(kernelContext_50->uvs_0[_S442 + 4U], kernelContext_50->uvs_0[_S442 + 5U], kernelContext_50->uvs_0[_S442 + 6U]));

#line 1816
        }
        else
        {

#line 1816
            albedo_2 = albedo_3;

#line 1816
        }

#line 1824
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

#line 1846
        float3 _S446 = float3(0.0f) ;

#line 1846
        bool _S447;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0) > 0U)
        {

#line 1848
            _S447 = true;

#line 1848
        }
        else
        {

#line 1848
            _S447 = aniso_0 > 9.9999997473787516e-05f;

#line 1848
        }

#line 1848
        bool _S448;

#line 1848
        bool _S449;

#line 1848
        bool hasUvTg_0;

#line 1848
        float texCoatMul_0;

#line 1848
        float texCoatRoughMul_0;

#line 1848
        float texSheenRoughMul_0;

#line 1848
        float texTransMul_0;

#line 1848
        float texSssMul_0;

#line 1848
        float3 albedo_4;

#line 1848
        float3 texEmission_0;

#line 1848
        float3 anisoTexVal_0;

#line 1848
        float3 texSheenColMul_0;

#line 1848
        float3 n_14;

#line 1848
        float3 uvTg_0;

#line 1848
        float2 texRM_0;

#line 1848
        if(_S447)
        {
            uint _S450 = 8U * i0_2;

#line 1850
            float2 uv0_2 = float2(kernelContext_50->uvs_0[_S450], kernelContext_50->uvs_0[_S450 + 1U]);
            uint _S451 = 8U * i1_1;
            uint _S452 = 8U * i2_1;
            float2 _S453 = float2(kernelContext_50->uvs_0[_S451], kernelContext_50->uvs_0[_S451 + 1U]) - uv0_2;

#line 1853
            float2 _S454 = float2(kernelContext_50->uvs_0[_S452], kernelContext_50->uvs_0[_S452 + 1U]) - uv0_2;

#line 1853
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S453 + float2(b2_2)  * _S454;


            float _S455 = _S453.x;

#line 1856
            float _S456 = _S454.y;

#line 1856
            float _S457 = _S455 * _S456;

#line 1856
            float _S458 = _S453.y;

#line 1856
            float _S459 = _S454.x;

#line 1856
            float uvPerWorld_0 = sqrt(abs(_S457 - _S458 * _S459) / max(length(_S402), 9.99999968265522539e-21f));
            float _S460 = st_2->pathLen_0;

#line 1857
            float _S461 = pf_0(27U, kernelContext_50);

#line 1857
            float footprint_1 = _S460 * _S461 / max(abs(dot(nOut_0, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_50->uvs_0[_S450 + 2U], kernelContext_50->uvs_0[_S450 + 3U]);

#line 1863
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_50->uvs_0[_S451 + 2U], kernelContext_50->uvs_0[_S451 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_50->uvs_0[_S452 + 2U], kernelContext_50->uvs_0[_S452 + 3U]) - u10_0);

#line 1861
                }
                else
                {

#line 1861
                    texRM_0 = uv_2;

#line 1861
                }

#line 1861
                float3 _S462 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_50);

#line 1861
                albedo_4 = albedo_2 * _S462;

#line 1858
            }
            else
            {

#line 1858
                albedo_4 = albedo_2;

#line 1858
            }

#line 1870
            if(texMR_0 > 0U)
            {

#line 1870
                float3 _S463 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1870
                texRM_0 = _S463.yz;

#line 1870
            }
            else
            {

#line 1870
                texRM_0 = _S443;

#line 1870
            }

            if(texEm_0 > 0U)
            {

#line 1872
                float3 _S464 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1872
                texEmission_0 = _S464;

#line 1872
            }
            else
            {

#line 1872
                texEmission_0 = _S444;

#line 1872
            }

            if(texAniso_0 > 0U)
            {

#line 1874
                float3 _S465 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1874
                anisoTexVal_0 = _S465;

#line 1874
            }
            else
            {

#line 1874
                anisoTexVal_0 = _S445;

#line 1874
            }

            if(texCoat_0 > 0U)
            {

#line 1876
                float3 _S466 = sampleTexture_0(texCoat_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1876
                texCoatMul_0 = _S466.x;

#line 1876
            }
            else
            {

#line 1876
                texCoatMul_0 = 1.0f;

#line 1876
            }

            if(texCoatRough_0 > 0U)
            {

#line 1878
                float3 _S467 = sampleTexture_0(texCoatRough_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1878
                texCoatRoughMul_0 = _S467.y;

#line 1878
            }
            else
            {

#line 1878
                texCoatRoughMul_0 = 1.0f;

#line 1878
            }

            if(texSheenCol_0 > 0U)
            {

#line 1880
                float3 _S468 = sampleTexture_0(texSheenCol_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1880
                texSheenColMul_0 = _S468;

#line 1880
            }
            else
            {

#line 1880
                texSheenColMul_0 = _S444;

#line 1880
            }

            if(texSheenRough_0 > 0U)
            {

#line 1882
                float3 _S469 = sampleTexture_0(texSheenRough_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1882
                texSheenRoughMul_0 = _S469.x;

#line 1882
            }
            else
            {

#line 1882
                texSheenRoughMul_0 = 1.0f;

#line 1882
            }

            if(texTrans_0 > 0U)
            {

#line 1884
                float3 _S470 = sampleTexture_0(texTrans_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1884
                texTransMul_0 = _S470.x;

#line 1884
            }
            else
            {

#line 1884
                texTransMul_0 = 1.0f;

#line 1884
            }

            if(texSss_0 > 0U)
            {

#line 1886
                float3 _S471 = sampleTexture_0(texSss_0 - 1U, uv_2, footprint_1, kernelContext_50);

#line 1886
                texSssMul_0 = _S471.x;

#line 1886
            }
            else
            {

#line 1886
                texSssMul_0 = 1.0f;

#line 1886
            }

            bool _S472 = texNm_1 > 0U;

#line 1888
            if(_S472)
            {

#line 1888
                _S448 = true;

#line 1888
            }
            else
            {

#line 1888
                _S448 = aniso_0 > 9.9999997473787516e-05f;

#line 1888
            }

#line 1888
            if(_S448)
            {

                float det_1 = _S457 - _S459 * _S458;

#line 1891
                float3 _S473 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S456)  - e2_1 * float3(_S458) ) / _S473;
                float3 dPdv_1 = (e2_1 * float3(_S455)  - e1_1 * float3(_S459) ) / _S473;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1895
                    _S449 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1895
                }
                else
                {

#line 1895
                    _S449 = false;

#line 1895
                }

#line 1895
                if(_S449)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S472)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1903
                            n_14 = - bt_2;

#line 1903
                        }
                        else
                        {

#line 1903
                            n_14 = bt_2;

#line 1903
                        }

#line 1903
                        float3 _S474 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_50);

                        float3 nt_1 = _S474 * float3(2.0f)  - float3(1.0f) ;
                        uint _S475 = mi_2 + 14U;

#line 1906
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_50->materials_0[_S475]))  * tg_3 + float3((nt_1.y * kernelContext_50->materials_0[_S475]))  * n_14 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1907
                            uvTg_0 = ns_4;

#line 1907
                        }
                        else
                        {

#line 1907
                            uvTg_0 = - ns_4;

#line 1907
                        }

#line 1907
                        n_14 = uvTg_0;

#line 1900
                    }
                    else
                    {

#line 1900
                        n_14 = n_13;

#line 1900
                    }

#line 1900
                    hasUvTg_0 = true;

#line 1900
                    uvTg_0 = tg_3;

#line 1895
                }
                else
                {

#line 1895
                    n_14 = n_13;

#line 1895
                    hasUvTg_0 = false;

#line 1895
                    uvTg_0 = _S446;

#line 1895
                }

#line 1888
            }
            else
            {

#line 1888
                n_14 = n_13;

#line 1888
                hasUvTg_0 = false;

#line 1888
                uvTg_0 = _S446;

#line 1888
            }

#line 1848
        }
        else
        {

#line 1848
            n_14 = n_13;

#line 1848
            texEmission_0 = _S444;

#line 1848
            texRM_0 = _S443;

#line 1848
            texTransMul_0 = 1.0f;

#line 1848
            texSssMul_0 = 1.0f;

#line 1848
            hasUvTg_0 = false;

#line 1848
            uvTg_0 = _S446;

#line 1848
            anisoTexVal_0 = _S445;

#line 1848
            texCoatMul_0 = 1.0f;

#line 1848
            texCoatRoughMul_0 = 1.0f;

#line 1848
            texSheenColMul_0 = _S444;

#line 1848
            texSheenRoughMul_0 = 1.0f;

#line 1848
            albedo_4 = albedo_2;

#line 1848
        }

#line 1914
        float woN_0 = dot(n_14, wo_2);

#line 1914
        float3 n_15;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1915
            n_15 = normalize(n_14 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1915
        }
        else
        {

#line 1915
            n_15 = n_14;

#line 1915
        }


        float3 _S476 = float3(kernelContext_50->materials_0[mi_2 + 3U], kernelContext_50->materials_0[mi_2 + 4U], kernelContext_50->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1920
            uint _S477 = emitMask_0(_S388, kernelContext_50);

#line 1920
            uint _S478 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_50);

#line 1920
            _S448 = (_S477 & _S478) == 0U;

#line 1920
        }
        else
        {

#line 1920
            _S448 = false;

#line 1920
        }

#line 1920
        float3 le_1;

#line 1920
        if(_S448)
        {

#line 1920
            le_1 = _S446;

#line 1920
        }
        else
        {

#line 1920
            le_1 = _S476;

#line 1920
        }

#line 1920
        float3 _S479 = float3(0.0f) ;

#line 1920
        float eta_2;

        if(any(le_1 > _S479))
        {

            uint eb_0 = kernelContext_50->instances_0[_S389] & 16777215U;

            bool _S480 = eb_0 != 0U;

#line 1927
            if(_S480)
            {
                uint e_2 = (eb_0 - 1U + _S391) * 16U;
                float _S481 = max(abs(dot(nOut_0, dir_4)), 9.9999997473787516e-05f);
                float _S482 = areaSpreadFactor_0(_S481, kernelContext_50->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1934
                        _S449 = _S425;

#line 1934
                    }
                    else
                    {

#line 1934
                        _S449 = false;

#line 1934
                    }

#line 1934
                    if(_S449)
                    {

#line 1934
                        wB_0 = 1.0f;

#line 1934
                    }
                    else
                    {

#line 1934
                        wB_0 = 1.0f - wDist_0;

#line 1934
                    }

#line 1934
                    float pl_1 = wB_0 * kernelContext_50->emitters_0[e_2 + 13U] * _S403 * _S403 / (kernelContext_50->emitters_0[e_2 + 12U] * _S481);

#line 1934
                    wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1932
                }
                else
                {

#line 1932
                    wB_0 = 1.0f;

#line 1932
                }

#line 1924
                float _S483 = wB_0;

#line 1924
                wB_0 = _S482;

#line 1924
                eta_2 = _S483;


            }
            else
            {

#line 1927
                wB_0 = 1.0f;

#line 1927
                eta_2 = 1.0f;

#line 1927
            }

#line 1939
            float3 emitContrib_0 = thr_1 * (le_1 * float3(wB_0) ) * float3(eta_2) ;

#line 1939
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, emitContrib_0, kernelContext_50);

            if(alive_0)
            {
                if(_S480)
                {

#line 1943
                    k_6 = emitterLightGroup_0(kernelContext_50->emitters_0[(eb_0 - 1U + _S391) * 16U + 15U]);

#line 1943
                }
                else
                {

#line 1943
                    k_6 = 0U;

#line 1943
                }

#line 1943
                addLightGroup_0(pixel_10, k_6, emitContrib_0, kernelContext_50);

#line 1941
            }

#line 1946
            if(_S425)
            {

#line 1946
                _S449 = st_2->gi_0;

#line 1946
            }
            else
            {

#line 1946
                _S449 = false;

#line 1946
            }

#line 1946
            if(_S449)
            {


                uint _S484 = restirScratch_0(pixel_10) + 18U;

#line 1950
                k_6 = 0U;
                for(;;)
                {

#line 1951
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1951
                        break;
                    }

#line 1952
                    float device* _S485 = kernelContext_50->restir_0+(_S484 + k_6);

#line 1952
                    *_S485 = *_S485 + emitContrib_0[k_6];

#line 1951
                    k_6 = k_6 + 1U;

#line 1951
                }

#line 1946
            }

#line 1922
        }

#line 1955
        float metallic_1 = kernelContext_50->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_50->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = clamp(kernelContext_50->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);
        float ior_2 = kernelContext_50->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_50->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1960
            _S449 = transmission_2 > 0.0f;

#line 1960
        }
        else
        {

#line 1960
            _S449 = false;

#line 1960
        }

#line 1960
        float sss_0;

#line 1960
        float3 thr_2;

#line 1960
        if(_S449)
        {


            if(chan_2 < int(0))
            {
                float _S486 = Rng_next_0(&rng_6);

#line 1966
                int _S487 = min(int(_S486 * 3.0f), int(2));
                if(_S487 == int(0))
                {

#line 1967
                    wB_0 = 1.0f;

#line 1967
                }
                else
                {

#line 1967
                    wB_0 = 0.0f;

#line 1967
                }

#line 1967
                if(_S487 == int(1))
                {

#line 1967
                    eta_2 = 1.0f;

#line 1967
                }
                else
                {

#line 1967
                    eta_2 = 0.0f;

#line 1967
                }

#line 1967
                if(_S487 == int(2))
                {

#line 1967
                    sss_0 = 1.0f;

#line 1967
                }
                else
                {

#line 1967
                    sss_0 = 0.0f;

#line 1967
                }

#line 1967
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1967
                chan_1 = _S487;

#line 1967
                thr_2 = thr_3;

#line 1964
            }
            else
            {

#line 1964
                chan_1 = chan_2;

#line 1964
                thr_2 = thr_1;

#line 1964
            }

#line 1964
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1960
        }
        else
        {

#line 1960
            wB_0 = ior_2;

#line 1960
            chan_1 = chan_2;

#line 1960
            thr_2 = thr_1;

#line 1960
        }

#line 1960
        bool _S488;

#line 1973
        if(_S425)
        {

#line 1973
            _S488 = st_2->gi_0;

#line 1973
        }
        else
        {

#line 1973
            _S488 = false;

#line 1973
        }

#line 1973
        bool _S489;

#line 1973
        if(_S488)
        {

#line 1973
            _S489 = transmission_2 > 0.0f;

#line 1973
        }
        else
        {

#line 1973
            _S489 = false;

#line 1973
        }

#line 1973
        if(_S489)
        {

#line 1974
            *(kernelContext_50->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 1973
        }

        float _S490 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1976
            eta_2 = wB_0;

#line 1976
        }
        else
        {

#line 1976
            eta_2 = 1.0f / wB_0;

#line 1976
        }

        if(sssCompiled_0)
        {

#line 1978
            sss_0 = clamp(kernelContext_50->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 1978
        }
        else
        {

#line 1978
            sss_0 = 0.0f;

#line 1978
        }

#line 1978
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1979
            sssRad_1 = float3(kernelContext_50->materials_0[mi_2 + 25U], kernelContext_50->materials_0[mi_2 + 26U], kernelContext_50->materials_0[mi_2 + 27U]);

#line 1979
        }
        else
        {

#line 1979
            sssRad_1 = _S446;

#line 1979
        }
        float _S491 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1980
        bool _S492;
        if(sssCompiled_0)
        {

#line 1981
            _S492 = outside_1;

#line 1981
        }
        else
        {

#line 1981
            _S492 = false;

#line 1981
        }

#line 1981
        bool _S493;

#line 1981
        if(_S492)
        {

#line 1981
            _S493 = sss_0 > 0.0010000000474974513f;

#line 1981
        }
        else
        {

#line 1981
            _S493 = false;

#line 1981
        }

#line 1981
        bool _S494;

#line 1981
        if(_S493)
        {

#line 1981
            _S494 = _S491 > 9.9999997473787516e-06f;

#line 1981
        }
        else
        {

#line 1981
            _S494 = false;

#line 1981
        }

#line 1981
        bool _S495;

#line 1981
        if(_S494)
        {

#line 1981
            _S495 = metallic_1 < 0.99900001287460327f;

#line 1981
        }
        else
        {

#line 1981
            _S495 = false;

#line 1981
        }

#line 1981
        bool useRwSss_0;

#line 1981
        if(_S495)
        {

#line 1981
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1981
        }
        else
        {

#line 1981
            useRwSss_0 = false;

#line 1981
        }

#line 1981
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1982
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1982
        }
        else
        {

#line 1982
            sssEff_0 = 0.0f;

#line 1982
        }

        thread float3 T_2;

#line 1984
        thread float3 B_2;

#line 1984
        float alphaX_1;

#line 1984
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_15 * float3(dot(n_15, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S496 = normalize(tg_4);

#line 1994
                    T_2 = _S496;
                    B_2 = cross(n_15, _S496);

#line 1992
                }
                else
                {

#line 1999
                    basis_0(n_15, &T_2, &B_2);

#line 1992
                }

#line 1989
            }
            else
            {

#line 2004
                basis_0(n_15, &T_2, &B_2);

#line 1989
            }

#line 2006
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S497 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S498 = mapDir_1.x;

#line 2016
                    float _S499 = mapDir_1.y;

#line 2016
                    qLobe_0 = float2(cs_1 * _S498 - sn_0 * _S499, sn_0 * _S498 + cs_1 * _S499);

#line 2013
                }
                else
                {

#line 2013
                    qLobe_0 = _S497;

#line 2013
                }

#line 2013
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2009
            }
            else
            {

#line 2009
                qLobe_0 = _S497;

#line 2009
                alphaX_1 = aniso_0;

#line 2009
            }

#line 2020
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_15, tRot_0);

#line 2022
            alphaX_1 = max(mix(_S490, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1987
        }
        else
        {

#line 2028
            basis_0(n_15, &T_2, &B_2);

#line 2028
            alphaX_1 = _S490;

#line 1987
        }

#line 2030
        float _S500 = max(dot(wo_2, n_15), 9.9999997473787516e-05f);

#line 2030
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S500);
        float fSel_1 = fresnelDielectric_0(_S500, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_4;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S490;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S490;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S490 * _S490));

#line 2042
        bool _S501;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2043
            _S501 = transmission_2 < 1.0f;

#line 2043
        }
        else
        {

#line 2043
            _S501 = false;

#line 2043
        }

#line 2043
        float _S502;
        if(_S501)
        {

#line 2044
            float _S503 = ggxAlbedo_0(_S500, alphaEff_0, kernelContext_50);

#line 2044
            _S502 = fSel_1 * _S503;

#line 2044
        }
        else
        {

#line 2044
            _S502 = fSel_1;

#line 2044
        }

#line 2043
        (&surf_3)->fSelEval_0 = _S502;

#line 2048
        (&surf_3)->tComp_0 = 1.0f;

#line 2048
        bool _S504;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2049
            _S504 = transmission_2 > 0.0f;

#line 2049
        }
        else
        {

#line 2049
            _S504 = false;

#line 2049
        }

#line 2049
        bool _S505;

#line 2049
        if(_S504)
        {

#line 2049
            _S505 = rough_1 > 0.0f;

#line 2049
        }
        else
        {

#line 2049
            _S505 = false;

#line 2049
        }

#line 2049
        if(_S505)
        {

#line 2049
            float _S506 = dielectricAlbedo_0(_S500, rough_1, wB_0, outside_1, kernelContext_50);
            (&surf_3)->tComp_0 = 1.0f / max(_S506, 0.10000000149011612f);

#line 2049
        }

#line 2049
        float _S507;


        if(outside_1)
        {

#line 2052
            _S507 = clamp(kernelContext_50->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2052
        }
        else
        {

#line 2052
            _S507 = 0.0f;

#line 2052
        }

#line 2052
        (&surf_3)->coat_0 = _S507;
        float coatR_0 = clamp(kernelContext_50->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
        (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S500, 1.5f);
        (&surf_3)->coatP_0 = _S507 * coatF_0;

#line 2056
        bool _S508;
        if(kernelContext_50->params_0[int(29)] != 0U)
        {

#line 2057
            _S508 = ((&surf_3)->coat_0) > 0.0f;

#line 2057
        }
        else
        {

#line 2057
            _S508 = false;

#line 2057
        }

#line 2057
        float _S509;
        if(_S508)
        {

#line 2058
            float _S510 = ggxAlbedo_0(_S500, (&surf_3)->coatAlpha_0, kernelContext_50);

#line 2058
            _S509 = (&surf_3)->coatP_0 * _S510;

#line 2058
        }
        else
        {

#line 2058
            _S509 = (&surf_3)->coatP_0;

#line 2058
        }

#line 2057
        (&surf_3)->coatAtten_0 = _S509;

#line 2057
        float3 _S511;


        if(outside_1)
        {

#line 2060
            _S511 = float3(kernelContext_50->materials_0[mi_2 + 18U], kernelContext_50->materials_0[mi_2 + 19U], kernelContext_50->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2060
        }
        else
        {

#line 2060
            _S511 = _S446;

#line 2060
        }

#line 2060
        (&surf_3)->sheenColor_0 = _S511;
        float _S512 = max(_S511.x, max(_S511.y, _S511.z));
        float _S513 = max(kernelContext_50->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S513 * _S513;

#line 2063
        float _S514;
        if(_S512 > 0.0f)
        {

#line 2064
            float _S515 = sheenAlbedo_0(_S500, _S513, kernelContext_50);

#line 2064
            _S514 = _S512 * _S515;

#line 2064
        }
        else
        {

#line 2064
            _S514 = 0.0f;

#line 2064
        }

#line 2064
        (&surf_3)->sheenP_0 = _S514;

#line 2064
        bool _S516;

#line 2071
        if(sssCompiled_0)
        {

#line 2071
            _S516 = sssEff_0 > 0.0f;

#line 2071
        }
        else
        {

#line 2071
            _S516 = false;

#line 2071
        }

#line 2071
        float metallic_2;

#line 2071
        float transmission_3;

#line 2071
        float diffSurfaceShare_0;

#line 2071
        float neeSurfaceScale_0;

#line 2071
        float fSel_2;

#line 2071
        float pSssBranch_0;

#line 2071
        float3 p_14;

#line 2071
        float3 n_16;

#line 2071
        float3 woL_8;

#line 2071
        float3 ng_2;

#line 2071
        float3 hit_2;

#line 2071
        float3 thr_4;

#line 2071
        float3 albedo_5;

#line 2071
        if(_S516)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S517 = Rng_next_0(&rng_6);

#line 2075
            if(_S517 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2077
                thread float3 ngExit_1;

#line 2077
                thread float3 nExit_1;

#line 2077
                thread float3 rwThr_1;

#line 2077
                bool _S518 = randomWalkSss_0(_S388, hit_1, envCol_0, albedo_4, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_50);
                if(!_S518)
                {

#line 2078
                    alive_0 = false;

#line 2078
                    thr_1 = thr_2;
                    break;
                }


                float3 _S519 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S520 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2091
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

#line 2100
                metallic_2 = 0.0f;

#line 2100
                transmission_3 = 0.0f;

#line 2100
                p_14 = _S519;

#line 2100
                n_16 = nExit_1;

#line 2100
                woL_8 = _S520;

#line 2100
                diffSurfaceShare_0 = 1.0f;

#line 2100
                neeSurfaceScale_0 = 1.0f;

#line 2100
                ng_2 = ngExit_1;

#line 2100
                hit_2 = pExit_1;

#line 2100
                fSel_2 = 0.0f;

#line 2100
                pSssBranch_0 = 0.0f;

#line 2100
                thr_4 = thr_5;

#line 2100
                albedo_5 = _S444;

#line 2075
            }
            else
            {

#line 2105
                float _S521 = 1.0f - sssEff_0;
                float _S522 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2106
                metallic_2 = metallic_1;

#line 2106
                transmission_3 = transmission_2;

#line 2106
                p_14 = p_13;

#line 2106
                n_16 = n_15;

#line 2106
                woL_8 = woL_7;

#line 2106
                diffSurfaceShare_0 = _S521;

#line 2106
                neeSurfaceScale_0 = _S522;

#line 2106
                ng_2 = envCol_0;

#line 2106
                hit_2 = hit_1;

#line 2106
                fSel_2 = fSel_1;

#line 2106
                pSssBranch_0 = pSssBranch_1;

#line 2106
                thr_4 = thr_2;

#line 2106
                albedo_5 = albedo_4;

#line 2075
            }

#line 2071
        }
        else
        {

#line 2071
            metallic_2 = metallic_1;

#line 2071
            transmission_3 = transmission_2;

#line 2071
            p_14 = p_13;

#line 2071
            n_16 = n_15;

#line 2071
            woL_8 = woL_7;

#line 2071
            diffSurfaceShare_0 = 1.0f;

#line 2071
            neeSurfaceScale_0 = 1.0f;

#line 2071
            ng_2 = envCol_0;

#line 2071
            hit_2 = hit_1;

#line 2071
            fSel_2 = fSel_1;

#line 2071
            pSssBranch_0 = 0.0f;

#line 2071
            thr_4 = thr_2;

#line 2071
            albedo_5 = albedo_4;

#line 2071
        }

#line 2071
        bool _S523;

#line 2112
        if(nrcCompiled_0)
        {

#line 2112
            _S523 = kernelContext_50->params_0[int(44)] != 0U;

#line 2112
        }
        else
        {

#line 2112
            _S523 = false;

#line 2112
        }

#line 2112
        bool _S524;

#line 2112
        if(_S523)
        {

#line 2112
            _S524 = _S425;

#line 2112
        }
        else
        {

#line 2112
            _S524 = false;

#line 2112
        }

#line 2112
        bool _S525;

#line 2112
        if(_S524)
        {

#line 2112
            _S525 = cls_5 == 0U;

#line 2112
        }
        else
        {

#line 2112
            _S525 = false;

#line 2112
        }

#line 2112
        bool _S526;

#line 2112
        if(_S525)
        {

#line 2112
            _S526 = !st_2->gi_0;

#line 2112
        }
        else
        {

#line 2112
            _S526 = false;

#line 2112
        }

#line 2112
        bool _S527;

#line 2112
        if(_S526)
        {

#line 2112
            bool _S528 = nrcFallback_0(pixel_10, kernelContext_50);

#line 2112
            _S527 = !_S528;

#line 2112
        }
        else
        {

#line 2112
            _S527 = false;

#line 2112
        }

#line 2112
        bool _S529;
        if(_S527)
        {

#line 2113
            _S529 = metallic_2 == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S529 = false;

#line 2113
        }

#line 2113
        bool _S530;

#line 2113
        if(_S529)
        {

#line 2113
            _S530 = transmission_3 == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S530 = false;

#line 2113
        }

#line 2113
        bool _S531;

#line 2113
        if(_S530)
        {

#line 2113
            _S531 = ((&surf_3)->coat_0) == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S531 = false;

#line 2113
        }

#line 2113
        bool _S532;

#line 2113
        if(_S531)
        {

#line 2113
            _S532 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2113
        }
        else
        {

#line 2113
            _S532 = false;

#line 2113
        }

#line 2113
        bool nrcCut_0;

#line 2113
        if(_S532)
        {

#line 2113
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2113
        }
        else
        {

#line 2113
            nrcCut_0 = false;

#line 2113
        }

#line 2113
        k_6 = 0U;



        for(;;)
        {

#line 2117
            if(k_6 < _S382)
            {
            }
            else
            {

#line 2117
                break;
            }
            uint o_7 = k_6 * 20U;
            float3 col_0 = float3((as_type<float>((kernelContext_50->lights_0[o_7 + 1U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 2U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 3U])))) * float3((as_type<float>((kernelContext_50->lights_0[o_7 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_50->lights_0[o_7 + 5U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 6U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 7U]))));

            bool virt_0 = kernelContext_50->lights_0[o_7] == 3U;
            if(virt_0)
            {

#line 2124
                if(alive_0)
                {

#line 2124
                    _S372 = _S390;

#line 2124
                }
                else
                {

#line 2124
                    _S372 = false;

#line 2124
                }

#line 2124
                _S372 = !_S372;

#line 2124
            }
            else
            {

#line 2124
                _S372 = false;

#line 2124
            }

#line 2124
            if(_S372)
            {

#line 2125
                k_6 = k_6 + 1U;

#line 2117
                continue;
            }

#line 2127
            uint _S533 = kernelContext_50->lights_0[o_7 + 14U];

#line 2127
            uint _S534 = recvMask_0(_S388, kernelContext_50);

#line 2127
            if((_S533 & _S534) == 0U)
            {

#line 2128
                k_6 = k_6 + 1U;

#line 2117
                continue;
            }

#line 2129
            float lRadius_0 = (as_type<float>((kernelContext_50->lights_0[o_7 + 16U])));



            if(kernelContext_50->lights_0[o_7] == 1U)
            {

#line 2133
                _S373 = true;

#line 2133
            }
            else
            {

#line 2133
                _S373 = virt_0;

#line 2133
            }

#line 2133
            if(_S373)
            {
                float3 wi_7 = - normalize(vec_0);
                if(kernelContext_50->lights_0[o_7] == 1U)
                {

#line 2136
                    chooseEnv_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 2136
                }
                else
                {

#line 2136
                    chooseEnv_0 = false;

#line 2136
                }

#line 2136
                if(chooseEnv_0)
                {
                    float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                    float u1_4 = Rng_next_0(&rng_6);
                    float u2_4 = Rng_next_0(&rng_6);
                    float cosT_3 = mix(cosMax_0, 1.0f, u1_4);
                    float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                    float phi_4 = 6.2831854820251465f * u2_4;
                    thread float3 lt_0;

#line 2144
                    thread float3 lb_0;
                    basis_0(wi_7, &lt_0, &lb_0);

#line 2145
                    wi_6 = normalize(lt_0 * float3((cos(phi_4) * sinT_1))  + lb_0 * float3((sin(phi_4) * sinT_1))  + wi_7 * float3(cosT_3) );

#line 2136
                }
                else
                {

#line 2136
                    wi_6 = wi_7;

#line 2136
                }

#line 2136
                dist_4 = 1.00000001504746622e+30f;

#line 2136
                li_0 = col_0;

#line 2133
            }
            else
            {

#line 2153
                float3 toL_1 = vec_0 - p_14;
                float _S535 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                float dist_5 = sqrt(_S535);
                float3 wi_8 = toL_1 / float3(dist_5) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 2157
                    chooseEnv_0 = dist_5 > lRadius_0;

#line 2157
                }
                else
                {

#line 2157
                    chooseEnv_0 = false;

#line 2157
                }

#line 2157
                if(chooseEnv_0)
                {
                    float _S536 = Rng_next_0(&rng_6);

#line 2159
                    float r_8 = lRadius_0 * sqrt(_S536);
                    float _S537 = Rng_next_0(&rng_6);

#line 2160
                    float phi_5 = 6.2831854820251465f * _S537;
                    thread float3 lt_1;

#line 2161
                    thread float3 lb_1;
                    basis_0(wi_8, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_5))  + lb_1 * float3(sin(phi_5)) ) * float3(r_8)  - p_14;

                    float dist_6 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2166
                    wi_6 = toS_0 / float3(dist_6) ;

#line 2166
                    dist_4 = dist_6;

#line 2157
                }
                else
                {

#line 2157
                    wi_6 = wi_8;

#line 2157
                    dist_4 = dist_5;

#line 2157
                }

#line 2169
                float3 li_2 = col_0 / float3(_S535) ;
                uint _S538 = o_7 + 15U;

#line 2170
                if(kernelContext_50->lights_0[_S538] != 0U)
                {

#line 2170
                    float _S539 = iesFactor_0(kernelContext_50->lights_0[_S538] - 1U, - wi_6, kernelContext_50);

#line 2170
                    li_0 = li_2 * float3(_S539) ;

#line 2170
                }
                else
                {

#line 2170
                    li_0 = li_2;

#line 2170
                }

                if(kernelContext_50->lights_0[o_7] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_50->lights_0[o_7 + 8U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 9U]))), (as_type<float>((kernelContext_50->lights_0[o_7 + 10U])))), - wi_6) * (as_type<float>((kernelContext_50->lights_0[o_7 + 11U]))) + (as_type<float>((kernelContext_50->lights_0[o_7 + 12U]))));

#line 2175
                    li_1 = li_0 * float3((att_0 * att_0)) ;

#line 2172
                }
                else
                {

#line 2172
                    li_1 = li_0;

#line 2172
                }

#line 2172
                li_0 = li_1;

#line 2133
            }

#line 2179
            float c_12 = dot(n_16, wi_6);
            if(c_12 > 0.0f)
            {

#line 2180
                bool _S540 = occluded_0(p_14, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_50);


                if(alive_0)
                {

#line 2183
                    track_0 = _S390;

#line 2183
                }
                else
                {

#line 2183
                    track_0 = false;

#line 2183
                }
                bool _S541 = !_S540;

#line 2184
                if(_S541)
                {

#line 2184
                    chooseEnv_0 = true;

#line 2184
                }
                else
                {

#line 2184
                    chooseEnv_0 = track_0;

#line 2184
                }

#line 2184
                if(chooseEnv_0)
                {
                    float3 _S542 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2186
                    thread Surface_0 _S543 = surf_3;

#line 2186
                    Lobes_0 _S544 = evalLobes_0(&_S543, woL_8, _S542, kernelContext_50);

#line 2186
                    thread Lobes_0 l_4 = _S544;
                    float3 _S545 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2187
                    (&l_4)->diffuse_0 = _S545;
                    float3 cd_1 = thr_4 * _S545 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S541)
                    {

#line 2190
                        _S374 = !virt_0;

#line 2190
                    }
                    else
                    {

#line 2190
                        _S374 = false;

#line 2190
                    }

#line 2190
                    if(_S374)
                    {

#line 2190
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_50);

#line 2190
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2194
                            vv_0 = 0.0f;

#line 2194
                        }
                        else
                        {

#line 2194
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2194
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S540)
                        {

#line 2196
                            us_0 = 0.0f;

#line 2196
                        }
                        else
                        {

#line 2196
                            us_0 = vv_0;

#line 2196
                        }

#line 2196
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S546 = kernelContext_50->lights_0[o_7 + 13U];

#line 2197
                        float3 _S547 = float3(c_12) ;

#line 2197
                        float3 _S548 = cd_1 / _S547;

#line 2197
                        float3 _S549 = cs_2 / _S547;

#line 2197
                        if(_S540)
                        {

#line 2197
                            _S376 = 0.0f;

#line 2197
                        }
                        else
                        {

#line 2197
                            _S376 = 1.0f;

#line 2197
                        }

#line 2197
                        if(_S540)
                        {

#line 2197
                            _S377 = 0.0f;

#line 2197
                        }
                        else
                        {

#line 2197
                            _S377 = c_12;

#line 2197
                        }

#line 2197
                        addSlot_0(pixel_10, _S546, _S548, _S549, wi_6, _S376, _S377, kernelContext_50);
                        if(_S541)
                        {

#line 2198
                            _S375 = !virt_0;

#line 2198
                        }
                        else
                        {

#line 2198
                            _S375 = false;

#line 2198
                        }

#line 2198
                        if(_S375)
                        {

#line 2198
                            addLightGroup_0(pixel_10, kernelContext_50->lights_0[o_7 + 17U], cd_1 + cs_2, kernelContext_50);

#line 2198
                        }

#line 2192
                    }

#line 2184
                }

#line 2180
            }
            else
            {

#line 2203
                if(!virt_0)
                {

#line 2203
                    chooseEnv_0 = transmission_3 > 0.0f;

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

#line 2203
                    _S374 = metallic_2 < 1.0f;

#line 2203
                }
                else
                {

#line 2203
                    _S374 = false;

#line 2203
                }

#line 2203
                if(_S374)
                {

#line 2203
                    _S375 = _S490 >= 0.0020000000949949026f;

#line 2203
                }
                else
                {

#line 2203
                    _S375 = false;

#line 2203
                }

#line 2203
                if(_S375)
                {

#line 2203
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2203
                }
                else
                {

#line 2203
                    suits_0 = false;

#line 2203
                }

#line 2203
                if(suits_0)
                {

#line 2203
                    bool _S550 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S403), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_50);


                    if(!_S550)
                    {
                        float3 _S551 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2208
                        thread Surface_0 _S552 = surf_3;

#line 2208
                        float3 _S553 = evalTransmissive_0(&_S552, woL_8, _S551);
                        float3 ct_0 = thr_4 * _S553 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S479))
                        {

#line 2211
                            if(_S390)
                            {

#line 2211
                                lobeCls_0 = 2U;

#line 2211
                            }
                            else
                            {

#line 2211
                                lobeCls_0 = cls_5;

#line 2211
                            }

#line 2211
                            Parts_add_0(&st_2->parts_0, depth_4, lobeCls_0, ct_0, kernelContext_50);

#line 2210
                        }

#line 2206
                    }

#line 2203
                }

#line 2180
            }

#line 2117
            k_6 = k_6 + 1U;

#line 2117
        }

#line 2219
        uint _S554 = _S388 + 1U;

#line 2219
        uint objMat_4 = packObjMat_0(_S554, kernelContext_50->instances_0[_S439] + 1U);

#line 2219
        float _S555 = pf_0(11U, kernelContext_50);

#line 2219
        float _S556 = pf_0(15U, kernelContext_50);

#line 2219
        float _S557 = pf_0(19U, kernelContext_50);
        float3 camOrg_0 = float3(_S555, _S556, _S557);

#line 2220
        float _S558 = pf_0(10U, kernelContext_50);

#line 2220
        float _S559 = pf_0(14U, kernelContext_50);

#line 2220
        float _S560 = pf_0(18U, kernelContext_50);

        float _S561 = max(dot(p_14 - camOrg_0, - float3(_S558, _S559, _S560)), 0.0f);
        if(restirCompiled_0)
        {

#line 2223
            _S372 = _S390;

#line 2223
        }
        else
        {

#line 2223
            _S372 = false;

#line 2223
        }

#line 2223
        if(_S372)
        {

#line 2223
            _S373 = kernelContext_50->params_0[int(36)] != 0U;

#line 2223
        }
        else
        {

#line 2223
            _S373 = false;

#line 2223
        }

#line 2223
        bool _S562;

#line 2223
        bool reDI_0;

#line 2223
        bool ok_0;

#line 2223
        if(_S373)
        {

#line 2223
            float _S563 = pf_0(3U, kernelContext_50);

            if(_S563 == 0.0f)
            {

#line 2225
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2225
            }
            else
            {

#line 2225
                chooseEnv_0 = false;

#line 2225
            }

#line 2225
            if(chooseEnv_0)
            {

#line 2225
                _S374 = sssEff_0 <= 0.0099999997764825821f;

#line 2225
            }
            else
            {

#line 2225
                _S374 = false;

#line 2225
            }

#line 2225
            if(_S374)
            {

#line 2225
                _S375 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2225
            }
            else
            {

#line 2225
                _S375 = false;

#line 2225
            }
            if(_S375)
            {

#line 2226
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2226
                    suits_0 = true;

#line 2226
                }
                else
                {

#line 2226
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2226
                }

#line 2226
            }
            else
            {

#line 2226
                suits_0 = false;

#line 2226
            }
            if(suits_0)
            {

#line 2227
                _S562 = (kernelContext_50->params_0[int(36)] & 1U) != 0U;

#line 2227
            }
            else
            {

#line 2227
                _S562 = false;

#line 2227
            }

#line 2227
            if(_S562)
            {

#line 2227
                reDI_0 = emitterCount_0 > 0U;

#line 2227
            }
            else
            {

#line 2227
                reDI_0 = false;

#line 2227
            }

            if(suits_0)
            {

#line 2229
                ok_0 = (kernelContext_50->params_0[int(36)] & 2U) != 0U;

#line 2229
            }
            else
            {

#line 2229
                ok_0 = false;

#line 2229
            }

#line 2229
            if(ok_0)
            {

#line 2229
                track_0 = !alive_0;

#line 2229
            }
            else
            {

#line 2229
                track_0 = false;

#line 2229
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 2232
                restirGbuffer_0(pixel_10, p_14, n_16, _S561, (&surf_3)->alpha_1, objMat_4, kernelContext_50);


                if(track_0)
                {

#line 2235
                    thread Surface_0 _S564 = surf_3;

#line 2235
                    restirGIPrepare_0(pixel_10, objMat_4, p_14, n_16, _S561, &_S564, T_2, B_2, woL_8, &rng_6, kernelContext_50);

#line 2235
                }

#line 2232
            }
            else
            {

#line 2232
                restirClear_0(pixel_10, kernelContext_50);

#line 2232
            }

#line 2223
        }
        else
        {

#line 2223
            reDI_0 = false;

#line 2223
        }

#line 2241
        if(reDI_0)
        {

#line 2241
            uint _S565 = recvMask_0(_S388, kernelContext_50);

#line 2241
            thread Surface_0 _S566 = surf_3;

#line 2241
            RestirPick_0 _S567 = restirDI_0(pixel_10, _S565, objMat_4, p_14, n_16, _S561, &_S566, T_2, B_2, woL_8, &rng_6, kernelContext_50);


            if(_S567.valid_0)
            {


                uint _S568 = _S567.e_1 - 1U;

#line 2248
                uint _S569 = recvMask_0(_S388, kernelContext_50);

#line 2246
                thread float3 wi_9;

#line 2246
                thread float3 g_4;
                thread float dist_7;

#line 2247
                thread float cosi_5;

#line 2247
                thread float plsa_5;

#line 2247
                bool _S570 = restirLight_0(_S568, _S569, _S567.x_6, p_14, n_16, &wi_9, &dist_7, &cosi_5, &g_4, &plsa_5, kernelContext_50);


                bool _S571 = !_S567.occ_0;

#line 2250
                if(_S571)
                {

#line 2250
                    chooseEnv_0 = true;

#line 2250
                }
                else
                {

#line 2250
                    chooseEnv_0 = alive_0;

#line 2250
                }

#line 2250
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_5);

#line 2252
                    thread Surface_0 _S572 = surf_3;

#line 2252
                    float _S573 = restirMis_0(&_S572, woL_8, wiL_7, plsa_5);

#line 2252
                    thread Surface_0 _S574 = surf_3;

#line 2252
                    Lobes_0 _S575 = evalLobes_0(&_S574, woL_8, wiL_7, kernelContext_50);

#line 2252
                    float3 _S576 = float3((_S573 * _S567.W_0)) ;


                    float3 cd_2 = thr_4 * _S575.diffuse_0 * g_4 * _S576;
                    float3 cs_3 = thr_4 * _S575.specular_1 * g_4 * _S576;
                    if(_S571)
                    {
                        float3 _S577 = cd_2 + cs_3;

#line 2259
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, _S577, cd_2, cs_3, kernelContext_50);
                        if(alive_0)
                        {

#line 2260
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_50->emitters_0[_S568 * 16U + 15U]), _S577, kernelContext_50);

#line 2260
                        }

#line 2257
                    }

#line 2263
                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S567.occ_0)
                        {

#line 2267
                            dist_4 = 0.0f;

#line 2267
                        }
                        else
                        {

#line 2267
                            dist_4 = vv_1;

#line 2267
                        }

#line 2267
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S578 = cd_2 / float3(cosi_5) ;

#line 2268
                        float3 _S579 = cs_3 / float3(cosi_5) ;

#line 2268
                        float3 _S580 = wi_9;

#line 2268
                        if(_S567.occ_0)
                        {

#line 2268
                            vv_0 = 0.0f;

#line 2268
                        }
                        else
                        {

#line 2268
                            vv_0 = 1.0f;

#line 2268
                        }

#line 2268
                        if(_S567.occ_0)
                        {

#line 2268
                            us_0 = 0.0f;

#line 2268
                        }
                        else
                        {

#line 2268
                            us_0 = cosi_5;

#line 2268
                        }

#line 2268
                        addSlot_0(pixel_10, 3U, _S578, _S579, _S580, vv_0, us_0, kernelContext_50);

#line 2263
                    }

#line 2250
                }

#line 2244
            }

#line 2241
        }

#line 2275
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2276
            if(hasEnv_0)
            {

#line 2276
                dist_4 = 1.0f;

#line 2276
            }
            else
            {

#line 2276
                dist_4 = 0.0f;

#line 2276
            }

#line 2276
        }
        else
        {

#line 2276
            dist_4 = wDist_0;

#line 2276
        }
        if(hasEnv_0)
        {

#line 2277
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2277
        }
        else
        {

#line 2277
            chooseEnv_0 = false;

#line 2277
        }
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_50->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2279
            _S374 = !chooseEnv_0;

#line 2279
        }
        else
        {

#line 2279
            _S374 = false;

#line 2279
        }

#line 2279
        if(_S374)
        {

#line 2279
            _S375 = !reDI_0;

#line 2279
        }
        else
        {

#line 2279
            _S375 = false;

#line 2279
        }

#line 2279
        if(_S375)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_4 < 2U)
            {

#line 2283
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2283
            }
            else
            {

#line 2284
                float _S581 = Rng_next_0(&rng_6);

#line 2284
                float _S582 = Rng_next_0(&rng_6);

#line 2284
                qLobe_0 = float2(_S581, _S582);

#line 2283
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
            uint _S583 = e_3 + 15U;

#line 2300
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_50->emitters_0[_S583]);
            if(cosi_6 > 0.0f)
            {

#line 2301
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2301
            }
            else
            {

#line 2301
                suits_0 = false;

#line 2301
            }

#line 2301
            if(suits_0)
            {

#line 2301
                _S562 = sp_1 > 0.0f;

#line 2301
            }
            else
            {

#line 2301
                _S562 = false;

#line 2301
            }

#line 2301
            if(_S562)
            {

#line 2301
                uint _S584 = (as_type<uint>((kernelContext_50->emitters_0[e_3 + 14U])));

#line 2301
                uint _S585 = recvMask_0(_S388, kernelContext_50);

#line 2301
                ok_0 = (_S584 & _S585) != 0U;

#line 2301
            }
            else
            {

#line 2301
                ok_0 = false;

#line 2301
            }

#line 2301
            if(ok_0)
            {

#line 2301
                bool _S586 = occluded_0(p_14, wi_10, dist_8 * 0.99900001287460327f, kernelContext_50);


                if(alive_0)
                {

#line 2304
                    track_0 = _S390;

#line 2304
                }
                else
                {

#line 2304
                    track_0 = false;

#line 2304
                }
                bool _S587 = !_S586;

#line 2305
                bool _S588;

#line 2305
                if(_S587)
                {

#line 2305
                    _S588 = true;

#line 2305
                }
                else
                {

#line 2305
                    _S588 = track_0;

#line 2305
                }

#line 2305
                if(_S588)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_50->emitters_0[e_3 + 13U] * d2_1 / (kernelContext_50->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_10, T_2), dot(wi_10, B_2), cosi_6);

#line 2308
                    thread Surface_0 _S589 = surf_3;

#line 2308
                    float _S590 = reflectivePdf_0(&_S589, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2310
                        vv_0 = 1.0f;

#line 2310
                    }
                    else
                    {

#line 2310
                        float _S591 = pl_2 * pl_2;

#line 2310
                        vv_0 = _S591 / (_S591 + _S590 * _S590);

#line 2310
                    }
                    float3 le_2 = float3(kernelContext_50->emitters_0[e_3 + 9U], kernelContext_50->emitters_0[e_3 + 10U], kernelContext_50->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2311
                    thread Surface_0 _S592 = surf_3;

#line 2311
                    Lobes_0 _S593 = evalLobes_0(&_S592, woL_8, wiL_8, kernelContext_50);
                    thread Lobes_0 l_5 = _S593;
                    float3 _S594 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2313
                    (&l_5)->diffuse_0 = _S594;

#line 2313
                    float3 _S595 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S594 * le_2 / _S595 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S595 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S587)
                    {

#line 2316
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_50);

#line 2316
                    }

                    if(track_0)
                    {
                        float3 _S596 = cd_3 + cs_4;

#line 2320
                        float vv_2 = lum_0(_S596);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S586)
                        {

#line 2322
                            us_0 = 0.0f;

#line 2322
                        }
                        else
                        {

#line 2322
                            us_0 = vv_2;

#line 2322
                        }

#line 2322
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2322
                        float3 _S597 = float3(cosi_6) ;
                        float3 _S598 = cd_3 / _S597;

#line 2323
                        float3 _S599 = cs_4 / _S597;

#line 2323
                        if(_S586)
                        {

#line 2323
                            _S376 = 0.0f;

#line 2323
                        }
                        else
                        {

#line 2323
                            _S376 = 1.0f;

#line 2323
                        }

#line 2323
                        if(_S586)
                        {

#line 2323
                            _S377 = 0.0f;

#line 2323
                        }
                        else
                        {

#line 2323
                            _S377 = cosi_6;

#line 2323
                        }

#line 2323
                        addSlot_0(pixel_10, 3U, _S598, _S599, wi_10, _S376, _S377, kernelContext_50);
                        if(_S587)
                        {

#line 2324
                            addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_50->emitters_0[_S583]), _S596, kernelContext_50);

#line 2324
                        }

#line 2318
                    }

#line 2305
                }

#line 2301
            }

#line 2279
        }

#line 2331
        if(chooseEnv_0)
        {

            if(depth_4 < 2U)
            {

#line 2334
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2334
            }
            else
            {

#line 2335
                float _S600 = Rng_next_0(&rng_6);

#line 2335
                float _S601 = Rng_next_0(&rng_6);

#line 2335
                qLobe_0 = float2(_S600, _S601);

#line 2334
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2341
            float3 _S602 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_50);

            float cosi_7 = dot(n_16, _S602);
            if(pdfE_0 > 0.0f)
            {

#line 2344
                suits_0 = cosi_7 > 0.0f;

#line 2344
            }
            else
            {

#line 2344
                suits_0 = false;

#line 2344
            }

#line 2344
            if(suits_0)
            {

#line 2344
                bool _S603 = occluded_0(p_14, _S602, 1.00000001504746622e+30f, kernelContext_50);


                if(alive_0)
                {

#line 2347
                    track_0 = _S390;

#line 2347
                }
                else
                {

#line 2347
                    track_0 = false;

#line 2347
                }
                bool _S604 = !_S603;

#line 2348
                if(_S604)
                {

#line 2348
                    _S562 = true;

#line 2348
                }
                else
                {

#line 2348
                    _S562 = track_0;

#line 2348
                }

#line 2348
                if(_S562)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S602, T_2), dot(_S602, B_2), cosi_7);

#line 2351
                    thread Surface_0 _S605 = surf_3;

#line 2351
                    float _S606 = reflectivePdf_0(&_S605, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2353
                        vv_0 = 1.0f;

#line 2353
                    }
                    else
                    {

#line 2353
                        float _S607 = pl_3 * pl_3;

#line 2353
                        vv_0 = _S607 / (_S607 + _S606 * _S606);

#line 2353
                    }

#line 2353
                    thread Surface_0 _S608 = surf_3;

#line 2353
                    Lobes_0 _S609 = evalLobes_0(&_S608, woL_8, wiL_9, kernelContext_50);
                    thread Lobes_0 l_6 = _S609;
                    float3 _S610 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2355
                    (&l_6)->diffuse_0 = _S610;

#line 2355
                    float3 _S611 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S610 * leE_0 / _S611 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S611 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S604)
                    {

#line 2358
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_50);

#line 2358
                    }

                    if(track_0)
                    {
                        float3 _S612 = cd_4 + cs_5;

#line 2362
                        float vv_3 = lum_0(_S612);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S603)
                        {

#line 2364
                            us_0 = 0.0f;

#line 2364
                        }
                        else
                        {

#line 2364
                            us_0 = vv_3;

#line 2364
                        }

#line 2364
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_50->params_0[int(41)] == 0U)
                        {

#line 2365
                            float3 _S613 = float3(cosi_7) ;
                            float3 _S614 = cd_4 / _S613;

#line 2366
                            float3 _S615 = cs_5 / _S613;

#line 2366
                            if(_S603)
                            {

#line 2366
                                _S376 = 0.0f;

#line 2366
                            }
                            else
                            {

#line 2366
                                _S376 = 1.0f;

#line 2366
                            }

#line 2366
                            if(_S603)
                            {

#line 2366
                                _S377 = 0.0f;

#line 2366
                            }
                            else
                            {

#line 2366
                                _S377 = cosi_7;

#line 2366
                            }

#line 2366
                            addSlot_0(pixel_10, 3U, _S614, _S615, _S602, _S376, _S377, kernelContext_50);

#line 2365
                        }

                        if(_S604)
                        {

#line 2367
                            addLightGroup_0(pixel_10, kernelContext_50->params_0[int(110)] & 7U, _S612, kernelContext_50);

#line 2367
                        }

#line 2360
                    }

#line 2348
                }

#line 2344
            }

#line 2331
        }

#line 2374
        if(nrcCut_0)
        {

            float3 _S616 = thr_4 * albedo_5 * float3((1.0f - fSel_2)) ;

#line 2377
            float3 _S617 = nrcQuery_0(p_14, n_16, kernelContext_50);

#line 2377
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S616 * _S617, kernelContext_50);

#line 2377
            alive_0 = false;

#line 2377
            thr_1 = thr_4;

            break;
        }



        bool _S618 = depth_4 < 2U;
        if(_S618)
        {

#line 2385
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 2385
        }
        else
        {

#line 2386
            float _S619 = Rng_next_0(&rng_6);

#line 2386
            float _S620 = Rng_next_0(&rng_6);

#line 2386
            qLobe_0 = float2(_S619, _S620);

#line 2385
        }

        float lobe_0 = qLobe_0.x;

#line 2387
        float2 qBsdf_0;

        if(_S618)
        {

#line 2389
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 2389
        }
        else
        {

#line 2390
            float _S621 = Rng_next_0(&rng_6);

#line 2390
            float _S622 = Rng_next_0(&rng_6);

#line 2390
            qBsdf_0 = float2(_S621, _S622);

#line 2389
        }

        float u1_5 = qBsdf_0.x;
        float u2_5 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2401
        if(sssCompiled_0)
        {

#line 2401
            suits_0 = pSssBranch_0 > 0.0f;

#line 2401
        }
        else
        {

#line 2401
            suits_0 = false;

#line 2401
        }

#line 2401
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S623 = pBase_0 * (1.0f - metallic_2);

#line 2409
            float pTrans_0 = _S623 * transmission_3;
            float pSpec_0 = _S623 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_9 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_0 = dot(woL_8, h_9);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_9 - woL_8;
                float _S624 = wiL_10.z;
                float3 _S625 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S624, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2418
                ok_0 = _S624 > 0.0f;

#line 2418
                lobeCls_0 = 1U;

#line 2418
                track_0 = false;

#line 2418
                wi_6 = wiL_10;

#line 2418
                li_0 = _S625;

#line 2412
            }
            else
            {

#line 2420
                float _S626 = pCoat_0 + pSheen_0;

#line 2420
                if(uLobe_0 < _S626)
                {
                    float3 wiL_11 = cosineLocal_0(u1_5, u2_5);

                    float _S627 = wiL_11.z;

#line 2424
                    float3 _S628 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S627, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S627 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2424
                    ok_0 = true;

#line 2424
                    lobeCls_0 = 1U;

#line 2424
                    track_0 = false;

#line 2424
                    wi_6 = wiL_11;

#line 2424
                    li_0 = _S628;

#line 2420
                }
                else
                {



                    float _S629 = _S626 + pMetal_0;

#line 2426
                    if(uLobe_0 < _S629)
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S490, u1_5, u2_5);
                        float woh_1 = dot(woL_8, h_10);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_10 - woL_8;
                        bool _S630 = (wiL_12.z) > 0.0f;
                        float3 _S631 = schlick_0(albedo_5, woh_1);

#line 2432
                        float _S632 = woL_8.z;

#line 2432
                        thread Surface_0 _S633 = surf_3;

#line 2432
                        float3 _S634 = multiscatterFactor_0(&_S633, _S632, kernelContext_50);

#line 2432
                        float3 _S635 = _S631 * _S634 * float3(G1Aniso_0(wiL_12, alphaX_1, _S490))  * float3(coatBaseScale_0) ;

#line 2432
                        ok_0 = _S630;

#line 2432
                        lobeCls_0 = 1U;

#line 2432
                        track_0 = false;

#line 2432
                        wi_6 = wiL_12;

#line 2432
                        li_0 = _S635;

#line 2426
                    }
                    else
                    {

#line 2434
                        float _S636 = _S629 + pTrans_0;

#line 2434
                        if(uLobe_0 < _S636)
                        {
                            float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S490, u1_5, u2_5);
                            float woh_2 = dot(woL_8, h_11);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_11 - woL_8;

                                float3 _S637 = float3((G1Aniso_0(wiL_13, alphaX_1, _S490) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2442
                                ok_0 = (wiL_13.z) > 0.0f;

#line 2442
                                lobeCls_0 = 1U;

#line 2442
                                track_0 = false;

#line 2442
                                wi_6 = wiL_13;

#line 2442
                                li_0 = _S637;

#line 2438
                            }
                            else
                            {

#line 2446
                                float r_9 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_9 * r_9 * (1.0f - woh_2 * woh_2);

#line 2447
                                float3 _S638 = float3(r_9) ;
                                float3 wiL_14 = - woL_8 * _S638 + float3((r_9 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_11;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2449
                                    _S562 = k_7 > 0.0f;

#line 2449
                                }
                                else
                                {

#line 2449
                                    _S562 = false;

#line 2449
                                }


                                float3 _S639 = albedo_5 * float3(G1Aniso_0(wiL_14, alphaX_1, _S490))  * _S638 * _S638 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2452
                                ok_0 = _S562;

#line 2452
                                lobeCls_0 = 2U;

#line 2452
                                track_0 = true;

#line 2452
                                wi_6 = wiL_14;

#line 2452
                                li_0 = _S639;

#line 2438
                            }

#line 2434
                        }
                        else
                        {

#line 2455
                            if(uLobe_0 < (_S636 + pSpec_0))
                            {
                                float3 h_12 = sampleVndfAniso_0(woL_8, alphaX_1, _S490, u1_5, u2_5);
                                float woh_3 = dot(woL_8, h_12);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_12 - woL_8;

                                float3 _S640 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S490) * coatBaseScale_0)) ;

#line 2461
                                ok_0 = (wiL_15.z) > 0.0f;

#line 2461
                                lobeCls_0 = 1U;

#line 2461
                                wi_6 = wiL_15;

#line 2461
                                li_0 = _S640;

#line 2455
                            }
                            else
                            {

#line 2465
                                float3 _S641 = cosineLocal_0(u1_5, u2_5);
                                float3 _S642 = albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2466
                                ok_0 = true;

#line 2466
                                lobeCls_0 = 0U;

#line 2466
                                wi_6 = _S641;

#line 2466
                                li_0 = _S642;

#line 2455
                            }

#line 2455
                            track_0 = false;

#line 2434
                        }

#line 2426
                    }

#line 2420
                }

#line 2412
            }

#line 2401
        }
        else
        {

#line 2472
            if(_S618)
            {

#line 2472
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2472
                    _S562 = true;

#line 2472
                }
                else
                {

#line 2472
                    _S562 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2472
                }

#line 2472
            }
            else
            {

#line 2472
                _S562 = false;

#line 2472
            }

#line 2472
            float2 qLayer_0;
            if(_S562)
            {

#line 2473
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

#line 2473
            }
            else
            {

#line 2473
                qLayer_0 = float2(1.0f, 1.0f);

#line 2473
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2475
                if(_S618)
                {

#line 2475
                    vv_0 = qLayer_0.x;

#line 2475
                }
                else
                {

#line 2475
                    float _S643 = Rng_next_0(&rng_6);

#line 2475
                    vv_0 = _S643;

#line 2475
                }

#line 2475
            }
            else
            {

#line 2475
                vv_0 = 1.0f;

#line 2475
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2476
                if(_S618)
                {

#line 2476
                    us_0 = qLayer_0.y;

#line 2476
                }
                else
                {

#line 2476
                    float _S644 = Rng_next_0(&rng_6);

#line 2476
                    us_0 = _S644;

#line 2476
                }

#line 2476
            }
            else
            {

#line 2476
                us_0 = 1.0f;

#line 2476
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_4 = dot(woL_8, h_13);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_13 - woL_8;
                float _S645 = wiL_16.z;
                float3 _S646 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S645, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2483
                ok_0 = _S645 > 0.0f;

#line 2483
                lobeCls_0 = 1U;

#line 2483
                track_0 = false;

#line 2483
                wi_6 = wiL_16;

#line 2483
                li_0 = _S646;

#line 2477
            }
            else
            {

#line 2485
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_5, u2_5);

                    float _S647 = wiL_17.z;

#line 2490
                    float3 _S648 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S647, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S647 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2490
                    ok_0 = true;

#line 2490
                    lobeCls_0 = 1U;

#line 2490
                    track_0 = false;

#line 2490
                    wi_6 = wiL_17;

#line 2490
                    li_0 = _S648;

#line 2485
                }
                else
                {

#line 2492
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S490, u1_5, u2_5);
                        float woh_5 = dot(woL_8, h_14);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_14 - woL_8;
                        bool _S649 = (wiL_18.z) > 0.0f;
                        float3 _S650 = schlick_0(albedo_5, woh_5);

#line 2498
                        float _S651 = woL_8.z;

#line 2498
                        thread Surface_0 _S652 = surf_3;

#line 2498
                        float3 _S653 = multiscatterFactor_0(&_S652, _S651, kernelContext_50);

#line 2498
                        float3 _S654 = _S650 * _S653 * float3(G1Aniso_0(wiL_18, alphaX_1, _S490))  * float3(coatBaseScale_0) ;

#line 2498
                        ok_0 = _S649;

#line 2498
                        lobeCls_0 = 1U;

#line 2498
                        track_0 = false;

#line 2498
                        wi_6 = wiL_18;

#line 2498
                        li_0 = _S654;

#line 2492
                    }
                    else
                    {

#line 2500
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S490, u1_5, u2_5);
                            float woh_6 = dot(woL_8, h_15);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_15 - woL_8;

                                float3 _S655 = float3((G1Aniso_0(wiL_19, alphaX_1, _S490) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2508
                                ok_0 = (wiL_19.z) > 0.0f;

#line 2508
                                lobeCls_0 = 1U;

#line 2508
                                track_0 = false;

#line 2508
                                wi_6 = wiL_19;

#line 2508
                                li_0 = _S655;

#line 2504
                            }
                            else
                            {

#line 2512
                                float r_10 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_10 * r_10 * (1.0f - woh_6 * woh_6);

#line 2513
                                float3 _S656 = float3(r_10) ;
                                float3 wiL_20 = - woL_8 * _S656 + float3((r_10 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_15;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2515
                                    ok_0 = k_8 > 0.0f;

#line 2515
                                }
                                else
                                {

#line 2515
                                    ok_0 = false;

#line 2515
                                }



                                float3 _S657 = albedo_5 * float3(G1Aniso_0(wiL_20, alphaX_1, _S490))  * _S656 * _S656 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2519
                                lobeCls_0 = 2U;

#line 2519
                                track_0 = true;

#line 2519
                                wi_6 = wiL_20;

#line 2519
                                li_0 = _S657;

#line 2504
                            }

#line 2500
                        }
                        else
                        {

#line 2522
                            if(u3_1 < fSel_2)
                            {
                                float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S490, u1_5, u2_5);
                                float woh_7 = dot(woL_8, h_16);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_16 - woL_8;

                                float3 _S658 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S490) * coatBaseScale_0)) ;

#line 2528
                                ok_0 = (wiL_21.z) > 0.0f;

#line 2528
                                lobeCls_0 = 1U;

#line 2528
                                wi_6 = wiL_21;

#line 2528
                                li_0 = _S658;

#line 2522
                            }
                            else
                            {

#line 2532
                                float3 _S659 = cosineLocal_0(u1_5, u2_5);
                                float3 _S660 = albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2533
                                ok_0 = true;

#line 2533
                                lobeCls_0 = 0U;

#line 2533
                                wi_6 = _S659;

#line 2533
                                li_0 = _S660;

#line 2522
                            }

#line 2522
                            track_0 = false;

#line 2500
                        }

#line 2492
                    }

#line 2485
                }

#line 2477
            }

#line 2401
        }

#line 2537
        if(!ok_0)
        {

#line 2537
            alive_0 = false;

#line 2537
            thr_1 = thr_4;
            break;
        }

#line 2538
        uint cls_6;
        if(_S390)
        {

#line 2539
            cls_6 = lobeCls_0;

#line 2539
        }
        else
        {

#line 2539
            cls_6 = cls_5;

#line 2539
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2542
            vv_0 = 0.0f;

#line 2542
        }
        else
        {

#line 2542
            thread Surface_0 _S661 = surf_3;

#line 2542
            float _S662 = reflectivePdf_0(&_S661, woL_8, wi_6);

#line 2542
            vv_0 = _S662;

#line 2542
        }

#line 2542
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S554;

        float3 dir_5 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_16);

        float side_0 = dot(dir_5, ng_2);
        if(track_0)
        {

#line 2548
            _S562 = side_0 >= 0.0f;

#line 2548
        }
        else
        {

#line 2548
            _S562 = side_0 <= 0.0f;

#line 2548
        }

#line 2548
        if(_S562)
        {

#line 2548
            dir_4 = dir_5;

#line 2548
            cls_5 = cls_6;

#line 2548
            alive_0 = false;

#line 2548
            thr_1 = thr_4;
            break;
        }

#line 2550
        if(side_0 > 0.0f)
        {

#line 2550
            li_1 = p_14;

#line 2550
        }
        else
        {

#line 2550
            li_1 = offsetRayT_0(hit_2, - ng_2, _S403);

#line 2550
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_50->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S663 = Rng_next_0(&rng_6);

#line 2556
            if(_S663 > pr_1)
            {

#line 2556
                org_4 = li_1;

#line 2556
                dir_4 = dir_5;

#line 2556
                cls_5 = cls_6;

#line 2556
                alive_0 = false;

#line 2556
                thr_1 = thr_6;
                break;
            }

#line 2557
            thr_1 = thr_6 / float3(pr_1) ;

#line 2553
        }
        else
        {

#line 2553
            thr_1 = thr_6;

#line 2553
        }

#line 1627
        uint _S664 = once_0 + 1U;

#line 1627
        cls_5 = cls_6;

#line 1627
        dir_4 = dir_5;

#line 1627
        org_4 = li_1;

#line 1627
        chan_2 = chan_1;

#line 1627
        once_0 = _S664;

#line 1627
    }

#line 2561
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_4;
    st_2->dir_0 = dir_4;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 2567
        _S371 = st_2->gi_0;

#line 2567
    }
    else
    {

#line 2567
        _S371 = false;

#line 2567
    }

#line 2567
    if(_S371)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 2570
        k_6 = 0U;
        for(;;)
        {

#line 2571
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2571
                break;
            }
            *(kernelContext_50->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_50->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2571
            k_6 = k_6 + 1U;

#line 2571
        }

#line 2576
        *(kernelContext_50->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2567
    }

#line 2578
    return alive_0;
}


#line 2604
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_51)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_51->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_51->restir_0+so_3);
    float m_1 = *(kernelContext_51->restir_0+(so_3 + 1U)) + 1.0f;
    float _S665 = *(kernelContext_51->restir_0+(so_3 + 2U));
    float3 _S666 = float3(*(kernelContext_51->restir_0+(so_3 + 3U)), *(kernelContext_51->restir_0+(so_3 + 4U)), *(kernelContext_51->restir_0+(so_3 + 5U)));
    float3 _S667 = float3(*(kernelContext_51->restir_0+(so_3 + 6U)), *(kernelContext_51->restir_0+(so_3 + 7U)), *(kernelContext_51->restir_0+(so_3 + 8U)));
    float3 _S668 = float3(*(kernelContext_51->restir_0+(so_3 + 9U)), *(kernelContext_51->restir_0+(so_3 + 10U)), *(kernelContext_51->restir_0+(so_3 + 11U)));
    float3 _S669 = float3(*(kernelContext_51->restir_0+(so_3 + 12U)), *(kernelContext_51->restir_0+(so_3 + 13U)), *(kernelContext_51->restir_0+(so_3 + 14U)));
    float _S670 = *(kernelContext_51->restir_0+(so_3 + 15U));

#line 2615
    float _S671 = *(kernelContext_51->restir_0+(so_3 + 16U));

#line 2615
    float _S672 = *(kernelContext_51->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_51->restir_0+(so_3 + 18U)), *(kernelContext_51->restir_0+(so_3 + 19U)), *(kernelContext_51->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_51->restir_0+(so_3 + 21U));

#line 2617
    bool own_0;
    if((as_type<uint>((*(kernelContext_51->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2618
        own_0 = qPrev_1 > 0.0f;

#line 2618
    }
    else
    {

#line 2618
        own_0 = false;

#line 2618
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2619
    float pSel_2;

#line 2619
    float wsum_6;

#line 2619
    float W_1;

#line 2619
    float3 lSel_2;

#line 2619
    float3 cSel_2;

#line 2619
    float3 xSel_2;

#line 2619
    float3 nSel_2;

#line 2619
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
            float _S673 = Rng_next_0(&r_11);

#line 2631
            if((_S673 * wsum_7) < wOwn_0)
            {


                float3 _S674 = float3(*(kernelContext_51->restir_0+(co_3 + 16U)), *(kernelContext_51->restir_0+(co_3 + 17U)), *(kernelContext_51->restir_0+(co_3 + 18U)));
                float3 _S675 = float3(*(kernelContext_51->restir_0+(co_3 + 19U)), *(kernelContext_51->restir_0+(co_3 + 20U)), *(kernelContext_51->restir_0+(co_3 + 21U)));
                if(_S670 > 9.9999997473787516e-05f)
                {

#line 2637
                    pSel_2 = giTotal_0.x / _S670;

#line 2637
                }
                else
                {

#line 2637
                    pSel_2 = 0.0f;

#line 2637
                }

#line 2637
                if(_S671 > 9.9999997473787516e-05f)
                {

#line 2637
                    wsum_6 = giTotal_0.y / _S671;

#line 2637
                }
                else
                {

#line 2637
                    wsum_6 = 0.0f;

#line 2637
                }

#line 2637
                if(_S672 > 9.9999997473787516e-05f)
                {

#line 2637
                    W_1 = giTotal_0.z / _S672;

#line 2637
                }
                else
                {

#line 2637
                    W_1 = 0.0f;

#line 2637
                }

#line 2637
                float3 _S676 = float3(pSel_2, wsum_6, W_1);

#line 2637
                pSel_2 = pOwn_0;

#line 2637
                lSel_2 = _S676;

#line 2637
                cSel_2 = cOwn_0;

#line 2637
                xSel_2 = _S674;

#line 2637
                nSel_2 = _S675;

#line 2631
            }
            else
            {

#line 2631
                pSel_2 = _S665;

#line 2631
                lSel_2 = _S669;

#line 2631
                cSel_2 = _S666;

#line 2631
                xSel_2 = _S667;

#line 2631
                nSel_2 = _S668;

#line 2631
            }

#line 2631
            wsum_6 = wsum_7;

#line 2625
        }
        else
        {

#line 2625
            pSel_2 = _S665;

#line 2625
            lSel_2 = _S669;

#line 2625
            cSel_2 = _S666;

#line 2625
            xSel_2 = _S667;

#line 2625
            nSel_2 = _S668;

#line 2625
            wsum_6 = wsum_5;

#line 2625
        }

#line 2625
        result_0 = d0_0;

#line 2621
    }
    else
    {

#line 2642
        float3 result_1 = d0_0 + giTotal_0;

#line 2642
        pSel_2 = _S665;

#line 2642
        lSel_2 = _S669;

#line 2642
        cSel_2 = _S666;

#line 2642
        xSel_2 = _S667;

#line 2642
        nSel_2 = _S668;

#line 2642
        wsum_6 = wsum_5;

#line 2642
        result_0 = result_1;

#line 2621
    }

#line 2647
    if(pSel_2 > 0.0f)
    {

#line 2647
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2647
    }
    else
    {

#line 2647
        W_1 = 0.0f;

#line 2647
    }
    if(!isfinite(W_1))
    {

#line 2648
        own_0 = true;

#line 2648
    }
    else
    {

#line 2648
        own_0 = W_1 < 0.0f;

#line 2648
    }

#line 2648
    if(own_0)
    {

#line 2648
        own_0 = true;

#line 2648
    }
    else
    {

#line 2648
        own_0 = any(isnan(lSel_2));

#line 2648
    }

#line 2648
    if(own_0)
    {

#line 2648
        own_0 = true;

#line 2648
    }
    else
    {

#line 2648
        own_0 = any(isinf(lSel_2));

#line 2648
    }

#line 2648
    if(own_0)
    {


        float3 _S677 = float3(0.0f) ;

#line 2652
        W_1 = 0.0f;

#line 2652
        lSel_2 = _S677;

#line 2652
        pSel_2 = 0.0f;

#line 2648
    }

#line 2654
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2654
    uint k_9 = 0U;
    for(;;)
    {

#line 2655
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2655
            break;
        }
        *(kernelContext_51->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_51->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_51->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2655
        k_9 = k_9 + 1U;

#line 2655
    }

#line 2661
    *(kernelContext_51->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_51->restir_0+(co_3 + 26U)) = m_1;
    float device* _S678 = kernelContext_51->restir_0+(co_3 + 27U);

#line 2663
    if(pSel_2 > 0.0f)
    {

#line 2663
        k_9 = 1U;

#line 2663
    }
    else
    {

#line 2663
        k_9 = 0U;

#line 2663
    }

#line 2663
    *_S678 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_52)
{

#line 2669
    Parts_0 _S679 = st_3->parts_0;

#line 2669
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2672
        visLit_1 = st_3->visLit_0;

#line 2672
    }
    else
    {

#line 2672
        visLit_1 = 0.0f;

#line 2672
    }

#line 2672
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2673
        visTotal_1 = st_3->visTotal_0;

#line 2673
    }
    else
    {

#line 2673
        visTotal_1 = 0.0f;

#line 2673
    }

#line 2673
    float3 _S680 = (&st_3->parts_0)->total_0;

#line 2673
    bool _S681;

    if(restirCompiled_0)
    {

#line 2675
        _S681 = st_3->gi_0;

#line 2675
    }
    else
    {

#line 2675
        _S681 = false;

#line 2675
    }

#line 2675
    float3 radiance_0;

#line 2675
    if(_S681)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2680
            *(kernelContext_52->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 2679
        }

#line 2679
        float3 _S682 = giFinish_0(_S680, pixel_12, kernelContext_52);

#line 2679
        radiance_0 = _S682;

#line 2675
    }
    else
    {

#line 2675
        radiance_0 = _S680;

#line 2675
    }

#line 2683
    if(any(isnan(radiance_0)))
    {

#line 2683
        _S681 = true;

#line 2683
    }
    else
    {

#line 2683
        _S681 = any(isinf(radiance_0));

#line 2683
    }

#line 2683
    Parts_0 parts_1;

#line 2683
    if(_S681)
    {
        float3 _S683 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2686
            (&parts_1)->total_0 = _S683;

#line 2686
            (&parts_1)->directDiffuse_0 = _S683;

#line 2686
            (&parts_1)->indirectDiffuse_0 = _S683;

#line 2686
            (&parts_1)->specular_0 = _S683;

#line 2686
            (&parts_1)->transmission_0 = _S683;

#line 2686
            (&parts_1)->emission_0 = _S683;

#line 2686
            visLit_1 = 0.0f;

#line 2686
            visTotal_1 = 0.0f;

#line 2686
        }
        else
        {

#line 2686
            parts_1 = _S679;

#line 2686
        }

#line 2686
        radiance_0 = _S683;

#line 2683
    }
    else
    {

#line 2683
        parts_1 = _S679;

#line 2683
    }

#line 2694
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_52->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S684 = 3U * pixel_12;

#line 2698
        float device* _S685 = kernelContext_52->pixelStats_0+_S684;

#line 2698
        *_S685 = *_S685 + 1.0f;
        float device* _S686 = kernelContext_52->pixelStats_0+(_S684 + 1U);

#line 2699
        *_S686 = *_S686 + l_7;
        float device* _S687 = kernelContext_52->pixelStats_0+(_S684 + 2U);

#line 2700
        *_S687 = *_S687 + l_7 * l_7;

#line 2695
    }

#line 2703
    if(lightingCompiled_0)
    {

#line 2703
        _S681 = kernelContext_52->params_0[int(28)] != 0U;

#line 2703
    }
    else
    {

#line 2703
        _S681 = false;

#line 2703
    }

#line 2703
    if(_S681)
    {
        uint lo_1 = 89U * pixel_12;

#line 2671
        Parts_0 _S688 = parts_1;

#line 2706
        float3 _S689 = float3(0.0f) ;

#line 2706
        if(any((parts_1.directDiffuse_0) != _S689))
        {
            float device* _S690 = kernelContext_52->lighting_0+lo_1;

#line 2708
            *_S690 = *_S690 + _S688.directDiffuse_0.x;
            float device* _S691 = kernelContext_52->lighting_0+(lo_1 + 1U);

#line 2709
            *_S691 = *_S691 + _S688.directDiffuse_0.y;
            float device* _S692 = kernelContext_52->lighting_0+(lo_1 + 2U);

#line 2710
            *_S692 = *_S692 + _S688.directDiffuse_0.z;

#line 2706
        }

#line 2671
        Parts_0 _S693 = parts_1;

#line 2712
        if(any((parts_1.indirectDiffuse_0) != _S689))
        {
            float device* _S694 = kernelContext_52->lighting_0+(lo_1 + 3U);

#line 2714
            *_S694 = *_S694 + _S693.indirectDiffuse_0.x;
            float device* _S695 = kernelContext_52->lighting_0+(lo_1 + 4U);

#line 2715
            *_S695 = *_S695 + _S693.indirectDiffuse_0.y;
            float device* _S696 = kernelContext_52->lighting_0+(lo_1 + 5U);

#line 2716
            *_S696 = *_S696 + _S693.indirectDiffuse_0.z;

#line 2712
        }

#line 2671
        Parts_0 _S697 = parts_1;

#line 2718
        if(any((parts_1.specular_0) != _S689))
        {
            float device* _S698 = kernelContext_52->lighting_0+(lo_1 + 6U);

#line 2720
            *_S698 = *_S698 + _S697.specular_0.x;
            float device* _S699 = kernelContext_52->lighting_0+(lo_1 + 7U);

#line 2721
            *_S699 = *_S699 + _S697.specular_0.y;
            float device* _S700 = kernelContext_52->lighting_0+(lo_1 + 8U);

#line 2722
            *_S700 = *_S700 + _S697.specular_0.z;

#line 2718
        }

#line 2671
        Parts_0 _S701 = parts_1;

#line 2724
        if(any((parts_1.transmission_0) != _S689))
        {
            float device* _S702 = kernelContext_52->lighting_0+(lo_1 + 9U);

#line 2726
            *_S702 = *_S702 + _S701.transmission_0.x;
            float device* _S703 = kernelContext_52->lighting_0+(lo_1 + 10U);

#line 2727
            *_S703 = *_S703 + _S701.transmission_0.y;
            float device* _S704 = kernelContext_52->lighting_0+(lo_1 + 11U);

#line 2728
            *_S704 = *_S704 + _S701.transmission_0.z;

#line 2724
        }

#line 2671
        Parts_0 _S705 = parts_1;

#line 2730
        if(any((parts_1.emission_0) != _S689))
        {
            float device* _S706 = kernelContext_52->lighting_0+(lo_1 + 12U);

#line 2732
            *_S706 = *_S706 + _S705.emission_0.x;
            float device* _S707 = kernelContext_52->lighting_0+(lo_1 + 13U);

#line 2733
            *_S707 = *_S707 + _S705.emission_0.y;
            float device* _S708 = kernelContext_52->lighting_0+(lo_1 + 14U);

#line 2734
            *_S708 = *_S708 + _S705.emission_0.z;

#line 2730
        }

#line 2736
        if(visLit_1 != 0.0f)
        {

#line 2737
            float device* _S709 = kernelContext_52->lighting_0+(lo_1 + 15U);

#line 2737
            *_S709 = *_S709 + visLit_1;

#line 2736
        }

        if(visTotal_1 != 0.0f)
        {

#line 2739
            float device* _S710 = kernelContext_52->lighting_0+(lo_1 + 16U);

#line 2739
            *_S710 = *_S710 + visTotal_1;

#line 2738
        }

#line 2703
    }

#line 2741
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

    uint _S711 = tid_0.x;

#line 11
    bool ran_0;

#line 11
    if(_S711 >= params_1[int(0)])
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
    uint _S712 = tid_0.y;

#line 13
    uint pixel_13 = _S712 * (&kernelContext_53)->params_0[int(0)] + _S711;
    uint o_8 = 3U * pixel_13;
    uint _S713 = o_8 + 1U;

#line 15
    uint _S714 = o_8 + 2U;

#line 15
    thread float3 accRad_1 = float3(*((&kernelContext_53)->accum_0+o_8), *((&kernelContext_53)->accum_0+_S713), *((&kernelContext_53)->accum_0+_S714));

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
        bool _S715;

        if((&kernelContext_53)->params_0[int(32)] != 0U)
        {

#line 19
            bool _S716 = pixelActive_0(pixel_13, &kernelContext_53);

#line 19
            _S715 = !_S716;

#line 19
        }
        else
        {

#line 19
            _S715 = false;

#line 19
        }

#line 19
        if(_S715)
        {

#line 20
            break;
        }

#line 21
        uint sampleIdx_2 = (&kernelContext_53)->params_0[int(6)] + k_10;

#line 21
        PathState_0 _S717 = generatePathFor_0(_S711, _S712, sampleIdx_2, &kernelContext_53);
        thread PathState_0 st_4 = _S717;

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
                Hit_0 _S718 = tracePrimary_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_53);

#line 25
                h_17 = _S718;

#line 25
            }
            else
            {

#line 25
                Hit_0 _S719 = traceBounce_0((&st_4)->org_0, (&st_4)->dir_0, (&st_4)->cls_0, &kernelContext_53);

#line 25
                h_17 = _S719;

#line 25
            }

#line 25
            thread Hit_0 _S720 = h_17;

#line 25
            bool _S721 = shadePath_0(&st_4, &_S720, depth_5, pixel_13, sampleIdx_2, &kernelContext_53);
            if(!_S721)
            {

#line 27
                break;
            }

#line 23
            depth_5 = depth_5 + 1U;

#line 23
        }

#line 23
        thread PathState_0 _S722 = st_4;

#line 23
        finishPathInto_0(&_S722, pixel_13, &accRad_1, &kernelContext_53);

#line 17
        uint _S723 = k_10 + 1U;

#line 17
        ran_0 = true;

#line 17
        k_10 = _S723;

#line 17
    }

#line 32
    if(ran_0)
    {
        *((&kernelContext_53)->accum_0+o_8) = accRad_1.x;
        *((&kernelContext_53)->accum_0+_S713) = accRad_1.y;
        *((&kernelContext_53)->accum_0+_S714) = accRad_1.z;

#line 32
    }

#line 38
    return;
}

