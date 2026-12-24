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
    float device* lighting_0;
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


#line 2463
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 2463
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 2466
        return true;
    }

#line 2467
    uint _S2 = 3U * p_0;

#line 2467
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 2467
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2469
        return true;
    }

#line 2470
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2472
    float _S5 = pf_0(33U, kernelContext_1);

#line 2472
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


#line 790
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

#line 799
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


#line 626
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 759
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


#line 810
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 814
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 815
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 815
    }
    else
    {

#line 815
        fullW_0 = w_1;

#line 815
    }

#line 815
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 816
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 816
    }
    else
    {

#line 816
        fullH_0 = h_0;

#line 816
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 822
    float _S10 = pf_0(2U, kernelContext_2);

#line 822
    float _S11 = pf_0(105U, kernelContext_2);

#line 822
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 824
        float _S12 = pf_0(105U, kernelContext_2);

#line 824
        pixelAspect_0 = _S12;

#line 824
    }
    else
    {

#line 824
        pixelAspect_0 = 1.0f;

#line 824
    }
    float _S13 = float(fullW_0);

#line 825
    float _S14 = float(fullH_0);

#line 825
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 826
    float _S16 = pf_0(39U, kernelContext_2);

#line 826
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 827
    float _S18 = pf_0(40U, kernelContext_2);

#line 827
    float v_1 = (_S17 + _S18) * _S10;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 828
    float3 lens_0;
    if(isOrtho_0)
    {

#line 829
        lens_0 = float3(u_0, v_1, 0.0f);

#line 829
    }
    else
    {

#line 829
        lens_0 = float3(0.0f) ;

#line 829
    }

#line 829
    float _S19 = pf_0(3U, kernelContext_2);

#line 829
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 835
        float _S21 = pf_0(104U, kernelContext_2);

#line 835
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 836
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 840
            lens_0 = lens_1;

#line 840
            dc_0 = _S23;

#line 836
        }
        else
        {

#line 844
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 844
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 846
            lens_0 = lens_2;

#line 846
            dc_0 = _S26;

#line 836
        }

#line 832
    }
    else
    {

#line 851
        if(isOrtho_0)
        {

#line 851
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 851
        }
        else
        {

#line 851
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 851
        }

#line 832
    }

#line 853
    thread PathState_0 s_1;

#line 853
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 857
        float st_0 = _S28 * _S27;

#line 857
        float _S29 = pf_0(9U, kernelContext_2);

#line 857
        float _S30 = pf_0(13U, kernelContext_2);

#line 857
        float _S31 = pf_0(17U, kernelContext_2);

#line 864
        float3 _S32 = float3(_S29, _S30, _S31);

#line 864
        float _S33 = pf_0(87U, kernelContext_2);

#line 864
        float _S34 = pf_0(91U, kernelContext_2);

#line 864
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 863
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 863
        float _S37 = pf_0(10U, kernelContext_2);

#line 863
        float _S38 = pf_0(14U, kernelContext_2);

#line 863
        float _S39 = pf_0(18U, kernelContext_2);

#line 869
        float3 _S40 = float3(_S37, _S38, _S39);

#line 869
        float _S41 = pf_0(88U, kernelContext_2);

#line 869
        float _S42 = pf_0(92U, kernelContext_2);

#line 869
        float _S43 = pf_0(96U, kernelContext_2);

#line 868
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 868
        float _S44 = pf_0(11U, kernelContext_2);

#line 868
        float _S45 = pf_0(15U, kernelContext_2);

#line 868
        float _S46 = pf_0(19U, kernelContext_2);

#line 874
        float3 _S47 = float3(_S44, _S45, _S46);

#line 874
        float _S48 = pf_0(89U, kernelContext_2);

#line 874
        float _S49 = pf_0(93U, kernelContext_2);

#line 874
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 855
    }
    else
    {

#line 855
        uint r_1 = 0U;

#line 886
        for(;;)
        {

#line 886
            if(r_1 < 3U)
            {
            }
            else
            {

#line 886
                break;
            }
            uint _S51 = 4U * r_1;

#line 888
            uint _S52 = 8U + _S51;

#line 888
            uint _S53 = 9U + _S51;

#line 888
            uint _S54 = 10U + _S51;

#line 888
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

#line 886
            r_1 = r_1 + 1U;

#line 886
        }

#line 891
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 855
    }

#line 893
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

#line 905
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 905
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 905
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 905
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 905
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 905
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 779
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


#line 909 "shaders/include/pt_core.slang"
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

#line 918
        bool _S56 = ((&q_1)->next());

#line 918
        if(_S56)
        {
        }
        else
        {

#line 918
            break;
        }

#line 918
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 920
    bool _S58 = _S57 == 1U;

#line 920
    (&h_1)->hit_0 = _S58;

#line 920
    uint _S59;
    if(_S58)
    {

#line 921
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 921
        _S59 = _S60;

#line 921
    }
    else
    {

#line 921
        _S59 = 0U;

#line 921
    }

#line 921
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 922
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 922
        _S59 = _S61;

#line 922
    }
    else
    {

#line 922
        _S59 = 0U;

#line 922
    }

#line 922
    (&h_1)->prim_0 = _S59;

#line 922
    float _S62;
    if((&h_1)->hit_0)
    {

#line 923
        float _S63 = ((&q_1)->get_committed_distance());

#line 923
        _S62 = _S63;

#line 923
    }
    else
    {

#line 923
        _S62 = 0.0f;

#line 923
    }

#line 923
    (&h_1)->t_0 = _S62;

#line 923
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 924
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 924
        _S64 = _S65;

#line 924
    }
    else
    {

#line 924
        _S64 = float2(0.0f) ;

#line 924
    }

#line 924
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 945
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 945
    float _S66 = pf_0(101U, kernelContext_4);

#line 945
    float _S67 = pf_0(102U, kernelContext_4);

#line 945
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 949
        _S68 = _S67 <= 0.0f;

#line 949
    }
    else
    {

#line 949
        _S68 = false;

#line 949
    }

#line 949
    if(_S68)
    {

#line 949
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 950
    float _S70 = pf_0(10U, kernelContext_4);

#line 950
    float _S71 = pf_0(14U, kernelContext_4);

#line 950
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 952
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 953
        tMin_1 = _S66 / _S73;

#line 953
    }
    else
    {

#line 953
        tMin_1 = 0.0f;

#line 953
    }

#line 953
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 954
        tMax_1 = _S67 / _S73;

#line 954
    }
    else
    {

#line 954
        tMax_1 = 1.00000001504746622e+30f;

#line 954
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 958
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 939
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 939
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 941
        rayMask_1 = 2U;

#line 941
    }
    else
    {

#line 941
        if(cls_1 == 1U)
        {

#line 941
            rayMask_1 = 4U;

#line 941
        }
        else
        {

#line 941
            rayMask_1 = 8U;

#line 941
        }

#line 941
    }

#line 941
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 69
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1186
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1186
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1573
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1576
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


#line 665
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_1)
{
    if(depth_1 == 0U)
    {

#line 668
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 667
    }
    else
    {

#line 669
        if(cls_2 == 0U)
        {

#line 670
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 669
        }
        else
        {

#line 671
            if(cls_2 == 1U)
            {

#line 672
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 671
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 671
            }

#line 669
        }

#line 667
    }

#line 675
    return;
}


#line 636
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_2, KernelContext_0 thread* kernelContext_8)
{

#line 636
    float3 _S80 = clampIndirect_0(depth_2, c_2, kernelContext_8);


    this_2->total_0 = this_2->total_0 + _S80;
    if(lightingCompiled_0)
    {

#line 641
        Parts_file_0(this_2, depth_2, cls_3, _S80);

#line 640
    }

    return;
}


#line 370
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_9)
{
    uint w_2 = kernelContext_9->params_0[int(24)];
    uint h_2 = kernelContext_9->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 363
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_10)
{
    uint o_0 = 3U * (j_1 * kernelContext_10->params_0[int(24)] + i_2);
    return float3(kernelContext_10->envPixels_0[o_0], kernelContext_10->envPixels_0[o_0 + 1U], kernelContext_10->envPixels_0[o_0 + 2U]);
}


#line 303
float lum_0(float3 c_3)
{

#line 303
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 414
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_11)
{
    thread uint i_3;

#line 416
    thread uint j_2;

#line 416
    envCoords_0(d_1, &i_3, &j_2, kernelContext_11);

#line 416
    float3 _S81 = envTexel_0(i_3, j_2, kernelContext_11);

    float _S82 = lum_0(_S81);

#line 418
    float _S83 = pf_0(26U, kernelContext_11);

#line 418
    return _S82 * _S83;
}


#line 389
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_12)
{
    uint w_3 = kernelContext_12->params_0[int(24)];
    uint h_3 = kernelContext_12->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S84 = h_3 - 1U;

#line 396
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S84));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S85 = int(w_3);

#line 401
    int _S86 = i0_0 % _S85;

#line 401
    int _S87 = (_S86 + _S85) % _S85;

#line 401
    uint x0_0 = uint(_S87);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S84)));
    uint _S88 = min(y0_0 + 1U, _S84);

#line 404
    float3 _S89 = envTexel_0(x0_0, y0_0, kernelContext_12);

#line 404
    float3 _S90 = envTexel_0(x1_0, y0_0, kernelContext_12);

#line 404
    float3 _S91 = envTexel_0(x0_0, _S88, kernelContext_12);

#line 404
    float3 _S92 = envTexel_0(x1_0, _S88, kernelContext_12);

#line 409
    float3 _S93 = float3(tx_0) ;

#line 409
    return mix(mix(_S89, _S90, _S93), mix(_S91, _S92, _S93), float3(ty_0) );
}


#line 380
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 382
    thread uint j_3;

#line 382
    envCoords_0(d_3, &i_4, &j_3, kernelContext_13);

#line 382
    float3 _S94 = envTexel_0(i_4, j_3, kernelContext_13);

    return _S94;
}


#line 157
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 171
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_14)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_14->instances_0[base_0]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_14->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_14->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_14->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 155
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_15)
{

#line 155
    uint _S95 = 3U * v_3;

#line 155
    return float3(kernelContext_15->positions_0[_S95], kernelContext_15->positions_0[_S95 + 1U], kernelContext_15->positions_0[_S95 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_1)
{
    return float3(dot(xf_1->r0_0.xyz, p_1) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_1) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_1) + xf_1->r2_0.w);
}


#line 445
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_16)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_16->texInfo_0[ti_0 + 1U], kernelContext_16->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_16->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 701
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_17)
{
    uint _S96 = instIdx_0 * 16U;

#line 703
    uint mi_0 = kernelContext_17->instances_0[_S96 + 2U] * 36U;
    float op_0 = kernelContext_17->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_17->materials_0[mi_0 + 23U]);

#line 705
    bool _S97;
    if(tex_1 > 0U)
    {

#line 706
        _S97 = op_0 > 0.0f;

#line 706
    }
    else
    {

#line 706
        _S97 = false;

#line 706
    }

#line 706
    float op_1;

#line 706
    if(_S97)
    {
        uint tri_0 = kernelContext_17->instances_0[_S96 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_17->instances_0[_S96];
        float2 uv0_0 = float2(kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[tri_0] + vo_0)], kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[tri_0] + vo_0) + 1U]);
        uint _S98 = tri_0 + 1U;
        uint _S99 = tri_0 + 2U;

#line 712
        float3 _S100 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S98] + vo_0)], kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S98] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S99] + vo_0)], kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S99] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_17);

#line 712
        op_1 = op_0 * _S100.x;

#line 706
    }
    else
    {

#line 706
        op_1 = op_0;

#line 706
    }

#line 715
    return op_1;
}


#line 66
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 720
bool occluded_0(float3 o_1, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_18)
{
    bool _S101 = kernelContext_18->params_0[int(81)] == 0U;

#line 722
    uint layer_0 = 0U;

#line 722
    float3 _S102 = o_1;

#line 722
    float _S103 = tmax_0;
    for(;;)
    {

#line 723
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 723
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S102;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S103;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_18->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 732
            bool _S104 = ((&q_2)->next());

#line 732
            if(_S104)
            {
            }
            else
            {

#line 732
                break;
            }

#line 732
        }
        uint _S105 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 733
        if(_S105 != 1U)
        {

#line 734
            return false;
        }

#line 735
        if(_S101)
        {

#line 736
            return true;
        }

#line 737
        uint _S106 = ((&q_2)->get_committed_instance_id());

#line 737
        uint _S107 = ((&q_2)->get_committed_primitive_id());

#line 737
        float2 _S108 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 737
        float _S109 = opacityAt_0(_S106, _S107, _S108, kernelContext_18);
        if(_S109 >= 1.0f)
        {

#line 739
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S102.x))) * 73856093U) ^ ((as_type<uint>((_S102.y))) * 19349663U)) ^ ((as_type<uint>((_S102.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S109)
        {

#line 748
            return true;
        }

#line 749
        float _S110 = ((&q_2)->get_committed_distance());

#line 749
        float adv_0 = _S110 + 9.9999997473787516e-05f;
        float3 _S111 = _S102 + d_4 * float3(adv_0) ;
        float _S112 = _S103 - adv_0;
        if(_S112 <= 0.0f)
        {

#line 753
            return false;
        }

#line 723
        layer_0 = layer_0 + 1U;

#line 723
        _S102 = _S111;

#line 723
        _S103 = _S112;

#line 723
    }

#line 755
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_2, float3 ng_0, float rayT_0)
{

    return p_2 + ng_0 * float3(max(max(max(abs(p_2.x), abs(p_2.y)), max(abs(p_2.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1187 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_3)
{

#line 1187
    return pixel_3 * 80U + 56U;
}


#line 216
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_19)
{

#line 216
    uint _S113 = 3U * v_4;

#line 216
    return float3(kernelContext_19->vnormals_0[_S113], kernelContext_19->vnormals_0[_S113 + 1U], kernelContext_19->vnormals_0[_S113 + 2U]);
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
    float3 _S114 = xf_2->r1_0.xyz;

#line 190
    float3 _S115 = xf_2->r2_0.xyz;

#line 190
    float3 c0_1 = cross(_S114, _S115);
    float3 _S116 = xf_2->r0_0.xyz;

#line 191
    float s_2;

#line 191
    if((dot(_S116, c0_1)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S115, _S116);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S116, _S114);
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
    float3 _S117 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S117), 0.0f))  * _S117;
}

float3 shadingPointOffset_0(float3 p_3, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S118 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S119 = float3(b1_0) ;

#line 20
    float3 _S120 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S118 * n0_0 + _S119 * n1_0 + _S120 * n2_0, ng_1)) < 0.0f)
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
    return p_3 + _S118 * terminatorLift_0(p_3 - p0_0, float3(s_3)  * n0_0) + _S119 * terminatorLift_0(p_3 - p1_0, float3(s_3)  * n1_0) + _S120 * terminatorLift_0(p_3 - p2_0, float3(s_3)  * n2_0);
}


#line 317 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_20)
{

#line 317
    return kernelContext_20->lights_0[kernelContext_20->params_0[int(5)] * 16U + 5888U + 2U * inst_1 + 1U];
}


#line 316
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_21)
{

#line 316
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 16U + 5888U + 2U * inst_2];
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
    float3 _S121 = normalize(cross(n_3, a_1));

#line 275
    *b_0 = _S121;
    *t_1 = cross(_S121, n_3);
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
    float _S122 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S122) / (cosi_0 + _S122);
    float _S123 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S123 - cost_0) / (_S123 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 314
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_22)
{

#line 314
    return (as_type<float>((kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 16U + i_5])));
}


#line 485
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_23)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S124 = min(uint(x_1), 30U);
    uint _S125 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S124);
    float fy_1 = y_0 - float(_S125);
    uint _S126 = _S125 * 32U + _S124;

#line 493
    float _S127 = albedoAt_0(_S126, kernelContext_23);

#line 493
    float _S128 = albedoAt_0(_S126 + 1U, kernelContext_23);

#line 493
    float a_2 = mix(_S127, _S128, fx_1);
    uint _S129 = (_S125 + 1U) * 32U + _S124;

#line 494
    float _S130 = albedoAt_0(_S129, kernelContext_23);

#line 494
    float _S131 = albedoAt_0(_S129 + 1U, kernelContext_23);
    return mix(a_2, mix(_S130, _S131, fx_1), fy_1);
}


#line 512
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_0, bool outside_0, KernelContext_0 thread* kernelContext_24)
{
    float x_2 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_0 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S132 = min(uint(x_2), 14U);
    uint _S133 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S134 = x_2 - float(_S132);
    float _S135 = y_1 - float(_S133);
    float fz_0 = z_0 - float(z0_0);

#line 522
    uint k_0;
    if(outside_0)
    {

#line 523
        k_0 = 0U;

#line 523
    }
    else
    {

#line 523
        k_0 = 9U;

#line 523
    }

#line 523
    uint _S136 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 524
    k_0 = 0U;
    for(;;)
    {

#line 525
        if(k_0 < 2U)
        {
        }
        else
        {

#line 525
            break;
        }

        uint _S137 = 1280U + (_S136 + ((z0_0 + k_0) * 16U + _S133) * 16U + _S132);

#line 528
        float _S138 = albedoAt_0(_S137, kernelContext_24);

#line 528
        float _S139 = albedoAt_0(_S137 + 1U, kernelContext_24);

#line 528
        float a_3 = mix(_S138, _S139, _S134);
        uint _S140 = _S137 + 16U;

#line 529
        float _S141 = albedoAt_0(_S140, kernelContext_24);

#line 529
        float _S142 = albedoAt_0(_S140 + 1U, kernelContext_24);
        c_4[k_0] = mix(a_3, mix(_S141, _S142, _S134), _S135);

#line 525
        k_0 = k_0 + 1U;

#line 525
    }

#line 532
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_25)
{
    float x_3 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_2) * 15.0f;
    uint _S143 = min(uint(x_3), 14U);
    uint _S144 = min(uint(y_2), 14U);
    float fx_2 = x_3 - float(_S143);
    float fy_2 = y_2 - float(_S144);
    uint _S145 = 1024U + _S144 * 16U + _S143;

#line 544
    float _S146 = albedoAt_0(_S145, kernelContext_25);

#line 544
    float _S147 = albedoAt_0(_S145 + 1U, kernelContext_25);

#line 544
    float a_4 = mix(_S146, _S147, fx_2);
    uint _S148 = 1024U + (_S144 + 1U) * 16U + _S143;

#line 545
    float _S149 = albedoAt_0(_S148, kernelContext_25);

#line 545
    float _S150 = albedoAt_0(_S148 + 1U, kernelContext_25);
    return mix(a_4, mix(_S149, _S150, fx_2), fy_2);
}


#line 218
float3 cosineLocal_0(float u1_0, float u2_0)
{
    float r_3 = sqrt(u1_0);
    float phi_0 = 6.2831854820251465f * u2_0;
    return float3(r_3 * cos(phi_0), r_3 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_0)));
}


#line 204
float3 transformPoint_0(uint base_1, float3 p_4, KernelContext_0 thread* kernelContext_26)
{

#line 204
    InstXform_0 _S151 = loadInstXform_0(base_1, kernelContext_26);

#line 204
    thread InstXform_0 _S152 = _S151;

#line 204
    float3 _S153 = xformPoint_0(&_S152, p_4);

    return _S153;
}


#line 963
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_27)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_27->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_27->instances_0[inst_3];
    uint _S154 = inst_3 + 4U;

#line 968
    float3 _S155 = vertexPos_0(kernelContext_27->indices_0[tri_1] + vo_1, kernelContext_27);

#line 968
    float3 _S156 = transformPoint_0(_S154, _S155, kernelContext_27);

#line 968
    float3 _S157 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 1U] + vo_1, kernelContext_27);

#line 968
    float3 _S158 = transformPoint_0(_S154, _S157, kernelContext_27);

#line 968
    float3 _S159 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 2U] + vo_1, kernelContext_27);

#line 968
    float3 _S160 = transformPoint_0(_S154, _S159, kernelContext_27);


    float3 c_5 = cross(_S158 - _S156, _S160 - _S156);
    float l2_0 = dot(c_5, c_5);

#line 972
    float3 _S161;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 973
        _S161 = c_5 * float3(rsqrt(l2_0)) ;

#line 973
    }
    else
    {

#line 973
        _S161 = float3(0.0f, 1.0f, 0.0f);

#line 973
    }

#line 973
    return _S161;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_28)
{

#line 991
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 994
    uint hop_0 = 0U;

#line 994
    float walked_0 = 0.0f;
    for(;;)
    {

#line 995
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 995
            break;
        }
        float rem_0 = tMax_2 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 999
            return false;
        }

#line 1000
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_28->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1007
            bool _S162 = ((&q_3)->next());

#line 1007
            if(_S162)
            {
            }
            else
            {

#line 1007
                break;
            }

#line 1007
        }
        uint _S163 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1008
        if(_S163 != 1U)
        {

#line 1009
            return false;
        }

#line 1010
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S164 = ((&q_3)->get_committed_instance_id());

#line 1011
        if(_S164 == targetInst_0)
        {
            uint prim_2 = ((&q_3)->get_committed_primitive_id());

#line 1013
            float3 _S165 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_28);

            if((dot(rd_0, _S165)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S165;
                *exitPrim_0 = prim_2;
                float2 _S166 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1020
                *exitBary_0 = _S166;
                return true;
            }

#line 1011
        }

#line 1024
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 995
        hop_0 = hop_0 + 1U;

#line 995
        walked_0 = walked_1;

#line 995
    }

#line 1026
    return false;
}


#line 211
float3 transformNormal_0(uint base_2, float3 n_4, KernelContext_0 thread* kernelContext_29)
{

#line 211
    InstXform_0 _S167 = loadInstXform_0(base_2, kernelContext_29);

#line 211
    thread InstXform_0 _S168 = _S167;

#line 211
    NormalXform_0 _S169 = makeNormalXform_0(&_S168);

#line 211
    thread NormalXform_0 _S170 = _S169;

#line 211
    float3 _S171 = xformNormal_0(&_S170, n_4);

    return _S171;
}


#line 1031
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_2, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_30)
{
    uint inst_4 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_30->instances_0[inst_4 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_30->instances_0[inst_4];
    uint i0_1 = kernelContext_30->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_30->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_30->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_2.x;
    float b2_1 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1041
    float3 _S172 = vertexNormal_0(i0_1, kernelContext_30);
    float3 _S173 = float3(b0_0)  * _S172;

#line 1042
    float3 _S174 = vertexNormal_0(i1_0, kernelContext_30);

#line 1042
    float3 _S175 = _S173 + float3(b1_1)  * _S174;

#line 1042
    float3 _S176 = vertexNormal_0(i2_0, kernelContext_30);

#line 1042
    float3 nsObj_0 = _S175 + float3(b2_1)  * _S176;

#line 1042
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1044
        float3 _S177 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_30);

        float3 ns_1 = normalize(_S177);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1047
            ns_0 = - ns_1;

#line 1047
        }
        else
        {

#line 1047
            ns_0 = ns_1;

#line 1047
        }

#line 1044
    }
    else
    {

#line 1044
        ns_0 = ngOut_0;

#line 1044
    }

#line 1050
    uint mi_1 = kernelContext_30->instances_0[inst_4 + 2U] * 36U;
    uint texNm_0 = uint(kernelContext_30->materials_0[mi_1 + 13U]);

#line 1051
    bool _S178;
    if(texNm_0 > 0U)
    {

#line 1052
        _S178 = bumpWeight_0 > 0.0099999997764825821f;

#line 1052
    }
    else
    {

#line 1052
        _S178 = false;

#line 1052
    }

#line 1052
    if(_S178)
    {
        uint _S179 = inst_4 + 4U;

#line 1054
        float3 _S180 = vertexPos_0(i0_1, kernelContext_30);

#line 1054
        float3 _S181 = transformPoint_0(_S179, _S180, kernelContext_30);

#line 1054
        float3 _S182 = vertexPos_0(i1_0, kernelContext_30);

#line 1054
        float3 _S183 = transformPoint_0(_S179, _S182, kernelContext_30);

#line 1054
        float3 _S184 = vertexPos_0(i2_0, kernelContext_30);

#line 1054
        float3 _S185 = transformPoint_0(_S179, _S184, kernelContext_30);


        float3 e1_0 = _S183 - _S181;
        float3 e2_0 = _S185 - _S181;
        uint _S186 = 2U * i0_1;

#line 1059
        float2 uv0_1 = float2(kernelContext_30->uvs_0[_S186], kernelContext_30->uvs_0[_S186 + 1U]);
        uint _S187 = 2U * i1_0;
        uint _S188 = 2U * i2_0;
        float2 _S189 = float2(kernelContext_30->uvs_0[_S187], kernelContext_30->uvs_0[_S187 + 1U]) - uv0_1;

#line 1062
        float2 _S190 = float2(kernelContext_30->uvs_0[_S188], kernelContext_30->uvs_0[_S188 + 1U]) - uv0_1;

#line 1062
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S189 + float2(b2_1)  * _S190;


        float _S191 = _S189.x;

#line 1065
        float _S192 = _S190.y;

#line 1065
        float _S193 = _S190.x;

#line 1065
        float _S194 = _S189.y;

#line 1065
        float det_0 = _S191 * _S192 - _S193 * _S194;

#line 1065
        float3 _S195 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S192)  - e2_0 * float3(_S194) ) / _S195;
        float3 dPdv_0 = (e2_0 * float3(_S191)  - e1_0 * float3(_S193) ) / _S195;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1069
            _S178 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1069
        }
        else
        {

#line 1069
            _S178 = false;

#line 1069
        }

#line 1069
        if(_S178)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1072
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1073
                bt_1 = - bt_0;

#line 1073
            }
            else
            {

#line 1073
                bt_1 = bt_0;

#line 1073
            }

#line 1073
            float3 _S196 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_30);

            float3 nt_0 = _S196 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_30->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1076
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1069
        }

#line 1052
    }

#line 1080
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1080
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1080
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_31)
{

#line 1100
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S197 = float3(1.0f) ;

#line 1103
    *rwThr_0 = _S197;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1104
    float3 _S198 = float3(1.0f) ;

    float3 sssAlpha_0 = _S198 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S199 = float3(9.9999997473787516e-05f) ;
    float3 _S200 = _S198 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S197 - sssAlpha_0), _S199)), float3(0.18000000715255737f) , _S197), _S199);


    float _S201 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S202 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S203 = - ngIn_0;

#line 1117
    thread float3 tIn_0;

#line 1117
    thread float3 bIn_0;
    basis_0(_S203, &tIn_0, &bIn_0);
    float _S204 = Rng_next_0(rng_2);

#line 1119
    float _S205 = Rng_next_0(rng_2);

#line 1119
    float3 dLoc_0 = cosineLocal_0(_S204, _S205);

#line 1119
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S203);

#line 1119
    uint step_0 = 0U;

#line 1119
    float3 pos_0 = _S202;


    for(;;)
    {

#line 1122
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1122
            break;
        }
        float3 _S206 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S206.x + _S206.y + _S206.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1127
            return false;
        }

#line 1128
        float3 cpdf_0 = _S206 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S207 = cpdf_0.x;

#line 1130
        uint ch_0;

#line 1130
        if(uc_0 < _S207)
        {

#line 1130
            ch_0 = 0U;

#line 1130
        }
        else
        {

#line 1130
            if(uc_0 < (_S207 + cpdf_0.y))
            {

#line 1130
                ch_0 = 1U;

#line 1130
            }
            else
            {

#line 1130
                ch_0 = 2U;

#line 1130
            }

#line 1130
        }

        float _S208 = Rng_next_0(rng_2);

#line 1132
        float tStep_0 = - log(max(1.0f - _S208, 9.99999997475242708e-07f)) / _S200[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1137
        bool _S209 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_31);
        if(_S209)
        {
            float3 tr_0 = exp(- _S200 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1143
                return false;
            }

#line 1144
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1146
            float3 _S210 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S201, kernelContext_31);
            *nExitShade_0 = _S210;
            return true;
        }

#line 1148
        float3 _S211 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S211;
        float3 tr_1 = exp(- _S200 * _S211);
        float pdfScat_0 = dot(cpdf_0, _S200 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1155
            return false;
        }

#line 1156
        *rwThr_0 = *rwThr_0 * (_S200 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S212 = Rng_next_0(rng_2);

#line 1159
        float cosT_0 = 1.0f - 2.0f * _S212;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S213 = Rng_next_0(rng_2);

#line 1161
        float phi_1 = 6.2831854820251465f * _S213;
        float3 _S214 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S215 = Rng_next_0(rng_2);

#line 1168
            if(_S215 > pr_0)
            {

#line 1169
                return false;
            }

#line 1170
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1165
        }

#line 1122
        uint _S216 = step_0 + 1U;

#line 1122
        rd_1 = _S214;

#line 1122
        step_0 = _S216;

#line 1122
        pos_0 = pos_1;

#line 1122
    }

#line 1173
    return false;
}


#line 63
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 147
bool nrcFallback_0(uint pixel_4, KernelContext_0 thread* kernelContext_32)
{
    uint w_4 = kernelContext_32->params_0[int(0)];
    uint _S217 = pixel_4 / w_4;

#line 150
    uint _S218 = _S217 * 32U / kernelContext_32->params_0[int(1)];

#line 150
    uint _S219 = _S218 * 32U;

#line 150
    uint _S220 = pixel_4 % w_4;

#line 150
    uint _S221 = _S220 * 32U / w_4;

#line 150
    uint tile_0 = _S219 + _S221;
    return ((kernelContext_32->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 321
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_33)
{
    float _S222 = dot(d_6, float3((as_type<float>((kernelContext_33->lights_0[po_0]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 2U])))));
    float _S223 = dot(d_6, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 326
    float ph_0;
    if((abs(_S222) + abs(_S223)) > 1.00000001168609742e-07f)
    {

#line 327
        ph_0 = degrees_0(atan2(_S223, _S222));

#line 327
    }
    else
    {

#line 327
        ph_0 = 0.0f;

#line 327
    }
    if(ph_0 < 0.0f)
    {

#line 328
        ph_0 = ph_0 + 360.0f;

#line 328
    }

    uint _S224 = min(uint(th_0), 179U);
    uint _S225 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S224);

    uint t_2 = po_0 + 9U;
    uint _S226 = t_2 + _S225 * 181U + _S224;
    uint _S227 = t_2 + (_S225 + 1U) * 181U + _S224;
    return mix(mix((as_type<float>((kernelContext_33->lights_0[_S226]))), (as_type<float>((kernelContext_33->lights_0[_S226 + 1U]))), ft_0), mix((as_type<float>((kernelContext_33->lights_0[_S227]))), (as_type<float>((kernelContext_33->lights_0[_S227 + 1U]))), ft_0), ph_0 - float(_S225));
}


#line 245
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S228 = h_7.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S228 * _S228;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S229 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S230 = v_5.x;

#line 235
    float _S231 = v_5.y;

#line 235
    return 2.0f * _S229 / (_S229 + sqrt(ax_1 * ax_1 * _S230 * _S230 + ay_1 * ay_1 * _S231 * _S231 + _S229 * _S229));
}


#line 253
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 455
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


#line 502
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_34)
{
    if(kernelContext_34->params_0[int(29)] == 0U)
    {

#line 505
        return float3(1.0f) ;
    }

#line 505
    float3 _S232 = s_4->albedo_1;

#line 505
    float _S233 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_34);

    return float3(1.0f)  + _S232 * float3((1.0f / max(_S233, 0.05000000074505806f) - 1.0f)) ;
}


#line 551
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


#line 477
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 561
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_35)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S234 = max(dot(woL_0, hh_0), 0.0f);

    float _S235 = woL_0.z;

#line 566
    float _S236 = 4.0f * _S235;

#line 566
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S236;

#line 566
    float _S237 = s_5->transmission_1;

    thread Lobes_0 l_1;

#line 568
    float _S238 = s_5->metallic_0;

#line 568
    float3 _S239 = s_5->albedo_1;
    float3 _S240 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_1, _S234);

#line 569
    float3 _S241 = multiscatterFactor_0(s_5, _S235, kernelContext_35);
    float _S242 = 1.0f - _S238;

#line 570
    float _S243 = 1.0f - _S237;

#line 569
    (&l_1)->specular_1 = _S240 * _S241 * float3(core_0)  + float3((_S242 * (_S237 * fresnelDielectric_0(_S234, s_5->eta_1) * s_5->tComp_0 + _S243 * fresnelDielectric_0(_S234, s_5->ior_1)) * core_0)) ;

    float _S244 = wiL_0.z;

#line 571
    (&l_1)->diffuse_0 = float3((_S242 * _S243 * (1.0f - s_5->fSelEval_0)))  * _S239 * float3((_S244 / 3.1415927410125732f)) ;

#line 571
    float _S245 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 573
        float3 _S246 = float3((1.0f - _S245)) ;

        (&l_1)->specular_1 = _S246 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S235, _S244, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S246;

#line 573
    }

#line 573
    float _S247 = s_5->coat_0;

#line 578
    if((s_5->coat_0) > 0.0f)
    {

#line 578
        float3 _S248 = float3((1.0f - s_5->coatAtten_0)) ;



        (&l_1)->specular_1 = _S248 * (&l_1)->specular_1 + float3((_S247 * fresnelDielectric_0(_S234, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S235, s_5->coatAlpha_0) * G1_0(_S244, s_5->coatAlpha_0) / _S236))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S248;

#line 578
    }

#line 585
    return l_1;
}


#line 645
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_36)
{
    if(depth_3 > 0U)
    {

#line 647
        float3 _S249 = clampIndirect_0(depth_3, c_7, kernelContext_36);


        this_3->total_0 = this_3->total_0 + _S249;
        if(lightingCompiled_0)
        {

#line 652
            Parts_file_0(this_3, depth_3, cls_4, _S249);

#line 651
        }

#line 647
    }
    else
    {

#line 656
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 657
        }

#line 647
    }

#line 663
    return;
}


#line 342
void addSlot_0(uint pixel_5, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_37)
{

#line 342
    bool _S250;

    if(any(isnan(u_1)))
    {

#line 344
        _S250 = true;

#line 344
    }
    else
    {

#line 344
        _S250 = any(isinf(u_1));

#line 344
    }

#line 344
    if(_S250)
    {

#line 344
        _S250 = true;

#line 344
    }
    else
    {

#line 344
        _S250 = any(isnan(s_6));

#line 344
    }

#line 344
    if(_S250)
    {

#line 344
        _S250 = true;

#line 344
    }
    else
    {

#line 344
        _S250 = any(isinf(s_6));

#line 344
    }

#line 344
    if(_S250)
    {

#line 345
        return;
    }

#line 346
    uint o_2 = 65U * pixel_5 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_1);
    float wd_0 = w_5 + lum_0(s_6);
    float device* _S251 = kernelContext_37->lighting_0+o_2;

#line 349
    *_S251 = *_S251 + u_1.x;
    float device* _S252 = kernelContext_37->lighting_0+(o_2 + 1U);

#line 350
    *_S252 = *_S252 + u_1.y;
    float device* _S253 = kernelContext_37->lighting_0+(o_2 + 2U);

#line 351
    *_S253 = *_S253 + u_1.z;
    float device* _S254 = kernelContext_37->lighting_0+(o_2 + 3U);

#line 352
    *_S254 = *_S254 + w_5;
    float device* _S255 = kernelContext_37->lighting_0+(o_2 + 4U);

#line 353
    *_S255 = *_S255 + w_5 * r_5;
    float device* _S256 = kernelContext_37->lighting_0+(o_2 + 5U);

#line 354
    *_S256 = *_S256 + s_6.x;
    float device* _S257 = kernelContext_37->lighting_0+(o_2 + 6U);

#line 355
    *_S257 = *_S257 + s_6.y;
    float device* _S258 = kernelContext_37->lighting_0+(o_2 + 7U);

#line 356
    *_S258 = *_S258 + s_6.z;
    float device* _S259 = kernelContext_37->lighting_0+(o_2 + 8U);

#line 357
    *_S259 = *_S259 + wd_0 * wi_0.x;
    float device* _S260 = kernelContext_37->lighting_0+(o_2 + 9U);

#line 358
    *_S260 = *_S260 + wd_0 * wi_0.y;
    float device* _S261 = kernelContext_37->lighting_0+(o_2 + 10U);

#line 359
    *_S261 = *_S261 + wd_0 * wi_0.z;
    float device* _S262 = kernelContext_37->lighting_0+(o_2 + 11U);

#line 360
    *_S262 = *_S262 + wd_0 * lit_0;
    return;
}


#line 590
float3 evalTransmissive_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1)
{

#line 590
    float _S263 = s_7->transmission_1;

#line 590
    bool _S264;

    if((s_7->transmission_1) <= 0.0f)
    {

#line 592
        _S264 = true;

#line 592
    }
    else
    {

#line 592
        _S264 = (s_7->metallic_0) >= 1.0f;

#line 592
    }

#line 592
    if(_S264)
    {

#line 592
        _S264 = true;

#line 592
    }
    else
    {

#line 592
        _S264 = (s_7->alpha_1) < 0.0020000000949949026f;

#line 592
    }

#line 592
    if(_S264)
    {

#line 592
        _S264 = true;

#line 592
    }
    else
    {

#line 592
        _S264 = (wiL_1.z) >= 0.0f;

#line 592
    }

#line 592
    if(_S264)
    {

#line 593
        return float3(0.0f) ;
    }

#line 593
    float _S265 = s_7->eta_1;
    if((abs(s_7->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 595
        return float3(0.0f) ;
    }

#line 596
    float3 ht_0 = - (woL_1 + float3(_S265)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 599
        return float3(0.0f) ;
    }

#line 600
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 600
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 601
        ht_2 = - ht_1;

#line 601
    }
    else
    {

#line 601
        ht_2 = ht_1;

#line 601
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 605
        _S264 = true;

#line 605
    }
    else
    {

#line 605
        _S264 = lh_0 >= 0.0f;

#line 605
    }

#line 605
    if(_S264)
    {

#line 606
        return float3(0.0f) ;
    }

#line 607
    float denom_0 = vh_0 + _S265 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 610
        return float3(0.0f) ;
    }



    return s_7->albedo_1 * float3(((1.0f - s_7->metallic_0) * _S263 * (1.0f - s_7->sheenP_0) * (1.0f - s_7->coatAtten_0) * s_7->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S265)) * DAniso_0(ht_2, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_1, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_1, s_7->alphaX_0, s_7->alphaY_0)) / denom2_0))) ;
}


#line 1189
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1189
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1458
void restirGbuffer_0(uint pixel_6, float3 p_5, float3 n_5, float pHitT_0, float alpha_5, uint objMat_0, KernelContext_0 thread* kernelContext_38)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_38->params_0[int(6)] & 1U);
    *(kernelContext_38->restir_0+(co_1 + 6U)) = alpha_5;
    *(kernelContext_38->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_38->restir_0+(co_1 + 8U)) = p_5.x;
    *(kernelContext_38->restir_0+(co_1 + 9U)) = p_5.y;
    *(kernelContext_38->restir_0+(co_1 + 10U)) = p_5.z;
    *(kernelContext_38->restir_0+(co_1 + 11U)) = n_5.x;
    *(kernelContext_38->restir_0+(co_1 + 12U)) = n_5.y;
    *(kernelContext_38->restir_0+(co_1 + 13U)) = n_5.z;
    *(kernelContext_38->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_38->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1212
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S266 = Rng_next_0(rng_3);

#line 1220
    float angle_0 = _S266 * 6.2831854820251465f;
    float _S267 = Rng_next_0(rng_3);

#line 1221
    float rad_0 = sqrt(_S267) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1223
    bool _S268;
    if((*dx_0) != int(0))
    {

#line 1224
        _S268 = true;

#line 1224
    }
    else
    {

#line 1224
        _S268 = (*dy_0) != int(0);

#line 1224
    }

#line 1224
    return _S268;
}


#line 1192
bool restirCompatible_0(uint ro_1, float3 p_6, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_39)
{
    if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1195
        return false;
    }
    if((dot(float3(*(kernelContext_39->restir_0+(ro_1 + 11U)), *(kernelContext_39->restir_0+(ro_1 + 12U)), *(kernelContext_39->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1198
        return false;
    }

#line 1199
    if((abs(*(kernelContext_39->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1200
        return false;
    }

#line 1201
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_39->restir_0+(ro_1 + 15U));

#line 1203
        bool _S269;

        if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1205
            _S269 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1205
        }
        else
        {

#line 1205
            _S269 = false;

#line 1205
        }

#line 1204
        return _S269;
    }


    return (length(float3(*(kernelContext_39->restir_0+(ro_1 + 8U)), *(kernelContext_39->restir_0+(ro_1 + 9U)), *(kernelContext_39->restir_0+(ro_1 + 10U))) - p_6)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 618
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_40)
{

#line 618
    Lobes_0 _S270 = evalLobes_0(s_8, woL_2, wiL_2, kernelContext_40);


    return _S270.specular_1 + _S270.diffuse_0;
}


#line 1477
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_7, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_41)
{
    uint w_6 = kernelContext_41->params_0[int(0)];
    uint _S271 = kernelContext_41->params_0[int(6)] & 1U;
    float _S272 = float(max(kernelContext_41->params_0[int(38)], 1U));



    float3 _S273 = float3(0.0f) ;

#line 1485
    bool hasHistory_0;



    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1489
        hasHistory_0 = true;

#line 1489
    }
    else
    {

#line 1489
        hasHistory_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1489
    }

#line 1489
    uint k_1;

#line 1489
    float pSel_0;

#line 1489
    float mTotal_0;

#line 1489
    float wsum_0;

#line 1489
    float3 cSel_0;

#line 1489
    float3 xSel_0;

#line 1489
    float3 nSel_0;

#line 1489
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1490
        bool crossFrame_0;

        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1492
            crossFrame_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1492
        }
        else
        {

#line 1492
            crossFrame_0 = false;

#line 1492
        }
        uint _S274 = pixel_7 % w_6;

#line 1493
        int nx_2 = int(_S274);
        uint _S275 = pixel_7 / w_6;

#line 1494
        int ny_0 = int(_S275);

#line 1494
        uint _S276;

        if(crossFrame_0)
        {

#line 1496
            _S276 = 0U;

#line 1496
        }
        else
        {

#line 1496
            _S276 = kernelContext_41->params_0[int(85)];

#line 1496
        }
        int _S277 = int(kernelContext_41->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1500
        pSel_0 = 0.0f;

#line 1500
        cSel_0 = _S273;

#line 1500
        xSel_0 = _S273;

#line 1500
        nSel_0 = _S273;

#line 1500
        lSel_0 = _S273;

#line 1500
        k_1 = 0U;

#line 1500
        mTotal_0 = 0.0f;

#line 1500
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1501
            if(k_1 < (1U + _S276))
            {
            }
            else
            {

#line 1501
                break;
            }

#line 1501
            bool _S278;

#line 1501
            bool _S279;

#line 1501
            int ny_1;

#line 1501
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1507
                thread int dy_1;
                bool _S280 = sampleDiskOffset_0(_S277, &nrng_0, &dx_1, &dy_1);

#line 1508
                if(!_S280)
                {

#line 1509
                    k_1 = k_1 + 1U;

#line 1501
                    continue;
                }

#line 1510
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1512
                    hasHistory_0 = true;

#line 1512
                }
                else
                {

#line 1512
                    hasHistory_0 = ny_2 < int(0);

#line 1512
                }

#line 1512
                if(hasHistory_0)
                {

#line 1512
                    _S278 = true;

#line 1512
                }
                else
                {

#line 1512
                    _S278 = nx_4 >= int(w_6);

#line 1512
                }

#line 1512
                if(_S278)
                {

#line 1512
                    _S279 = true;

#line 1512
                }
                else
                {

#line 1512
                    _S279 = ny_2 >= int(kernelContext_41->params_0[int(1)]);

#line 1512
                }

#line 1512
                if(_S279)
                {

#line 1513
                    k_1 = k_1 + 1U;

#line 1501
                    continue;
                }

#line 1501
                ny_1 = ny_2;

#line 1501
                nx_3 = nx_4;



            }
            else
            {

#line 1505
                ny_1 = ny_0;

#line 1505
                nx_3 = nx_2;

#line 1505
            }

#line 1515
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S271 ^ 1U);

#line 1515
            float _S281 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1516
                hasHistory_0 = k_1 == 0U;

#line 1516
            }
            else
            {

#line 1516
                hasHistory_0 = false;

#line 1516
            }

#line 1516
            bool _S282 = restirCompatible_0(ro_2, p_7, n_7, pHitT_2, _S281, objMat_2, hasHistory_0, kernelContext_41);

#line 1516
            if(!_S282)
            {

#line 1517
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1518
            float _S283 = min(*(kernelContext_41->restir_0+(ro_2 + 26U)), _S272);
            if(_S283 <= 0.0f)
            {

#line 1520
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1521
            float mTotal_1 = mTotal_0 + _S283;
            if((as_type<uint>((*(kernelContext_41->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1522
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1524
            float3 pq_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 8U)), *(kernelContext_41->restir_0+(ro_2 + 9U)), *(kernelContext_41->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 16U)), *(kernelContext_41->restir_0+(ro_2 + 17U)), *(kernelContext_41->restir_0+(ro_2 + 18U)));
            float3 n2_1 = float3(*(kernelContext_41->restir_0+(ro_2 + 19U)), *(kernelContext_41->restir_0+(ro_2 + 20U)), *(kernelContext_41->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_41->restir_0+(ro_2 + 22U)), *(kernelContext_41->restir_0+(ro_2 + 23U)), *(kernelContext_41->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_7;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_7, wi_1);
            float cosR_0 = abs(dot(n2_1, wi_1));
            float cosQ_0 = abs(dot(n2_1, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1535
                _S278 = true;

#line 1535
            }
            else
            {

#line 1535
                _S278 = dR_0 < 0.0010000000474974513f;

#line 1535
            }

#line 1535
            if(_S278)
            {

#line 1535
                _S279 = true;

#line 1535
            }
            else
            {

#line 1535
                _S279 = dQ_0 < 0.0010000000474974513f;

#line 1535
            }

#line 1535
            bool _S284;

#line 1535
            if(_S279)
            {

#line 1535
                _S284 = true;

#line 1535
            }
            else
            {

#line 1535
                _S284 = cosR_0 < 0.05000000074505806f;

#line 1535
            }

#line 1535
            bool _S285;

#line 1535
            if(_S284)
            {

#line 1535
                _S285 = true;

#line 1535
            }
            else
            {

#line 1535
                _S285 = cosQ_0 < 0.05000000074505806f;

#line 1535
            }

#line 1535
            if(_S285)
            {

#line 1535
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1537
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1537
            bool _S286;
            if(jac_0 > 5.0f)
            {

#line 1538
                _S286 = true;

#line 1538
            }
            else
            {

#line 1538
                _S286 = jac_0 < 0.20000000298023224f;

#line 1538
            }

#line 1538
            if(_S286)
            {

#line 1538
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1501
            float3 _S287 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_41);

#line 1540
            float3 c_8 = _S287 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1541
            bool _S288;
            if(phat_0 <= 0.0f)
            {

#line 1542
                _S288 = true;

#line 1542
            }
            else
            {

#line 1542
                _S288 = !isfinite(phat_0);

#line 1542
            }

#line 1542
            bool _S289;

#line 1542
            if(_S288)
            {

#line 1542
                _S289 = true;

#line 1542
            }
            else
            {

#line 1542
                bool _S290 = occluded_0(p_7, wi_1, dR_0 * 0.99900001287460327f, kernelContext_41);

#line 1542
                _S289 = _S290;

#line 1542
            }

#line 1542
            if(_S289)
            {

#line 1542
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1544
            float wgt_0 = phat_0 * *(kernelContext_41->restir_0+(ro_2 + 25U)) * _S283 * jac_0;

#line 1544
            bool _S291;
            if(!isfinite(wgt_0))
            {

#line 1545
                _S291 = true;

#line 1545
            }
            else
            {

#line 1545
                _S291 = wgt_0 <= 0.0f;

#line 1545
            }

#line 1545
            if(_S291)
            {

#line 1545
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1501
                continue;
            }

#line 1547
            float wsum_1 = wsum_0 + wgt_0;
            float _S292 = Rng_next_0(rng_4);

#line 1548
            float pSel_1;

#line 1548
            float3 cSel_1;

#line 1548
            float3 xSel_1;

#line 1548
            float3 nSel_1;

#line 1548
            float3 lSel_1;

#line 1548
            if((_S292 * wsum_1) < wgt_0)
            {

#line 1548
                pSel_1 = phat_0;

#line 1548
                cSel_1 = c_8;

#line 1548
                xSel_1 = x2_0;

#line 1548
                nSel_1 = n2_1;

#line 1548
                lSel_1 = l2_1;

#line 1548
            }
            else
            {

#line 1548
                pSel_1 = pSel_0;

#line 1548
                cSel_1 = cSel_0;

#line 1548
                xSel_1 = xSel_0;

#line 1548
                nSel_1 = nSel_0;

#line 1548
                lSel_1 = lSel_0;

#line 1548
            }

#line 1548
            pSel_0 = pSel_1;

#line 1548
            cSel_0 = cSel_1;

#line 1548
            xSel_0 = xSel_1;

#line 1548
            nSel_0 = nSel_1;

#line 1548
            lSel_0 = lSel_1;

#line 1548
            mTotal_0 = mTotal_1;

#line 1548
            wsum_0 = wsum_1;

#line 1501
            k_1 = k_1 + 1U;

#line 1501
        }

#line 1490
    }
    else
    {

#line 1490
        pSel_0 = 0.0f;

#line 1490
        cSel_0 = _S273;

#line 1490
        xSel_0 = _S273;

#line 1490
        nSel_0 = _S273;

#line 1490
        lSel_0 = _S273;

#line 1490
        wsum_0 = 0.0f;

#line 1490
        mTotal_0 = 0.0f;

#line 1490
    }

#line 1558
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_41->restir_0+so_0) = wsum_0;
    *(kernelContext_41->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_41->restir_0+(so_0 + 2U)) = pSel_0;

#line 1561
    k_1 = 0U;
    for(;;)
    {

#line 1562
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1562
            break;
        }
        *(kernelContext_41->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1562
        k_1 = k_1 + 1U;

#line 1562
    }

#line 1569
    *(kernelContext_41->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 421
uint sampleAlias_0(float device* table_0, uint base_3, uint n_8, float u_2)
{
    float x_4 = u_2 * float(n_8);
    uint _S293 = min(uint(x_4), n_8 - 1U);

    uint _S294 = base_3 + 2U * _S293;

#line 426
    uint _S295;

#line 426
    if((x_4 - float(_S293)) < table_0[_S294])
    {

#line 426
        _S295 = _S293;

#line 426
    }
    else
    {

#line 426
        _S295 = (as_type<uint>((table_0[_S294 + 1U])));

#line 426
    }

#line 426
    return _S295;
}


#line 1230
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_8, float3 n_9, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_42)
{
    uint o_3 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_42->emitters_0[o_3], kernelContext_42->emitters_0[o_3 + 1U], kernelContext_42->emitters_0[o_3 + 2U]);
    float3 b_1 = float3(kernelContext_42->emitters_0[o_3 + 3U], kernelContext_42->emitters_0[o_3 + 4U], kernelContext_42->emitters_0[o_3 + 5U]);
    float3 c_9 = float3(kernelContext_42->emitters_0[o_3 + 6U], kernelContext_42->emitters_0[o_3 + 7U], kernelContext_42->emitters_0[o_3 + 8U]);
    float3 toL_0 = x_5 - p_8;
    float d2_0 = dot(toL_0, toL_0);
    float _S296 = sqrt(d2_0);

#line 1238
    *dist_0 = _S296;
    float3 _S297 = toL_0 / float3(max(_S296, 9.99999997475242708e-07f)) ;

#line 1239
    *wi_2 = _S297;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S297));
    *cosi_1 = dot(n_9, _S297);
    *g_0 = float3(kernelContext_42->emitters_0[o_3 + 9U], kernelContext_42->emitters_0[o_3 + 10U], kernelContext_42->emitters_0[o_3 + 11U]) * float3((cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_42->emitters_0[o_3 + 13U] * d2_0 / (max(kernelContext_42->emitters_0[o_3 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1245
    bool _S298;

    if((*cosi_1) > 0.0f)
    {

#line 1247
        _S298 = cosl_0 > 9.9999997473787516e-06f;

#line 1247
    }
    else
    {

#line 1247
        _S298 = false;

#line 1247
    }

#line 1247
    if(_S298)
    {

#line 1247
        _S298 = d2_0 > 9.999999960041972e-13f;

#line 1247
    }
    else
    {

#line 1247
        _S298 = false;

#line 1247
    }

#line 1247
    if(_S298)
    {

#line 1247
        _S298 = ((as_type<uint>((kernelContext_42->emitters_0[o_3 + 14U]))) & recv_0) != 0U;

#line 1247
    }
    else
    {

#line 1247
        _S298 = false;

#line 1247
    }

#line 1247
    return _S298;
}


#line 680
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S299 = woL_4.z;

#line 684
    float _S300 = 4.0f * _S299;

    float _S301 = 1.0f - s_9->metallic_0;

#line 686
    float _S302 = 1.0f - s_9->transmission_1;
    float _S303 = wiL_3.z;
    float q_4 = (s_9->metallic_0 + _S301 * (s_9->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_9->eta_1) + _S302 * s_9->fSel_0)) * (G1Aniso_0(woL_4, s_9->alphaX_0, s_9->alphaY_0) * DAniso_0(hh_1, s_9->alphaX_0, s_9->alphaY_0) / _S300) + _S301 * _S302 * (1.0f - s_9->fSel_0) * _S303 / 3.1415927410125732f;

#line 688
    float _S304 = s_9->sheenP_0;

#line 688
    float q_5;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 689
        q_5 = (1.0f - _S304) * q_4 + _S304 * _S303 / 3.1415927410125732f;

#line 689
    }
    else
    {

#line 689
        q_5 = q_4;

#line 689
    }

    if((s_9->coat_0) > 0.0f)
    {

#line 691
        q_5 = (1.0f - s_9->coatP_0) * q_5 + s_9->coatP_0 * (G1_0(_S299, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / _S300);

#line 691
    }

#line 696
    return q_5;
}


#line 1251
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1251
    float _S305 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S306 = plsa_1 * plsa_1;

#line 1254
    return _S306 / max(_S306 + _S305 * _S305, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_6;
    float W_0;
    bool occ_0;
};


#line 1271
RestirPick_0 restirDI_0(uint pixel_8, uint recv_1, uint objMat_3, float3 p_9, float3 n_10, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_43)
{

#line 1271
    uint selE_0;

#line 1271
    float q_6;

#line 1271
    float phat_1;

#line 1271
    float selPhat_0;

#line 1271
    float3 selX_0;

#line 1271
    bool hasHistory_1;

    uint w_7 = kernelContext_43->params_0[int(0)];
    uint cur_0 = kernelContext_43->params_0[int(6)] & 1U;
    uint _S307 = kernelContext_43->params_0[int(23)];
    float _S308 = float(max(kernelContext_43->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_43->params_0[int(37)], 1U));



    float3 _S309 = float3(0.0f) ;

#line 1281
    uint selE_1 = 0U;

#line 1281
    float selPhat_1 = 0.0f;

#line 1281
    float3 selX_1 = _S309;

#line 1281
    uint k_2 = 0U;

#line 1281
    float mTotal_2 = 0.0f;

#line 1281
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1283
        if(k_2 < (max(kernelContext_43->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1283
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_43->emitCdf_0, 0U, _S307, ue_0);
        uint o_4 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_7 = float3(kernelContext_43->emitters_0[o_4], kernelContext_43->emitters_0[o_4 + 1U], kernelContext_43->emitters_0[o_4 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_43->emitters_0[o_4 + 3U], kernelContext_43->emitters_0[o_4 + 4U], kernelContext_43->emitters_0[o_4 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_43->emitters_0[o_4 + 6U], kernelContext_43->emitters_0[o_4 + 7U], kernelContext_43->emitters_0[o_4 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_43->emitters_0[o_4 + 12U];
        if(area_0 > 0.0f)
        {

#line 1296
            q_6 = kernelContext_43->emitters_0[o_4 + 13U] / area_0;

#line 1296
        }
        else
        {

#line 1296
            q_6 = 0.0f;

#line 1296
        }
        thread float3 wi_3;

#line 1297
        thread float3 g_1;
        thread float dist_1;

#line 1298
        thread float cosi_2;

#line 1298
        thread float plsa_2;

        if(q_6 > 0.0f)
        {

#line 1300
            bool _S310 = restirLight_0(lo_0, recv_1, x_7, p_9, n_10, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_43);

#line 1300
            hasHistory_1 = _S310;

#line 1300
        }
        else
        {

#line 1300
            hasHistory_1 = false;

#line 1300
        }

#line 1300
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1302
            float3 _S311 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_43);
            float _S312 = lum_0(_S311 * g_1);

#line 1303
            float _S313 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1303
            phat_1 = _S312 * _S313;

#line 1300
        }
        else
        {

#line 1300
            phat_1 = 0.0f;

#line 1300
        }

#line 1305
        float wgt_1 = phat_1 / max(q_6, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S314 = Rng_next_0(rng_5);

#line 1310
            if((_S314 * wsum_3) < wgt_1)
            {

#line 1310
                selE_0 = lo_0 + 1U;

#line 1310
                selPhat_0 = phat_1;

#line 1310
                selX_0 = x_7;

#line 1310
            }
            else
            {

#line 1310
                selE_0 = selE_1;

#line 1310
                selPhat_0 = selPhat_1;

#line 1310
                selX_0 = selX_1;

#line 1310
            }

#line 1310
            selE_1 = selE_0;

#line 1310
            selPhat_1 = selPhat_0;

#line 1310
            selX_1 = selX_0;

#line 1310
            wsum_2 = wsum_3;

#line 1307
        }

#line 1283
        k_2 = k_2 + 1U;

#line 1283
        mTotal_2 = mTotal_3;

#line 1283
    }

#line 1319
    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1319
        hasHistory_1 = true;

#line 1319
    }
    else
    {

#line 1319
        hasHistory_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1319
    }

#line 1319
    uint k_3;

#line 1319
    bool crossFrame_1;

#line 1319
    bool _S315;

#line 1319
    bool _S316;

#line 1319
    bool _S317;

#line 1319
    int ny_3;

#line 1319
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1322
            crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1322
        }
        else
        {

#line 1322
            crossFrame_1 = false;

#line 1322
        }
        uint _S318 = pixel_8 % w_7;

#line 1323
        int nx_6 = int(_S318);
        uint _S319 = pixel_8 / w_7;

#line 1324
        int ny_4 = int(_S319);



        if(crossFrame_1)
        {

#line 1328
            k_2 = 0U;

#line 1328
        }
        else
        {

#line 1328
            k_2 = kernelContext_43->params_0[int(85)];

#line 1328
        }
        int _S320 = int(kernelContext_43->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1333
        k_3 = 0U;
        for(;;)
        {

#line 1334
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1334
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1340
                thread int dy_2;
                bool _S321 = sampleDiskOffset_0(_S320, &nrng_1, &dx_2, &dy_2);

#line 1341
                if(!_S321)
                {

#line 1342
                    k_3 = k_3 + 1U;

#line 1334
                    continue;
                }

#line 1343
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1345
                    _S315 = true;

#line 1345
                }
                else
                {

#line 1345
                    _S315 = ny_5 < int(0);

#line 1345
                }

#line 1345
                if(_S315)
                {

#line 1345
                    _S316 = true;

#line 1345
                }
                else
                {

#line 1345
                    _S316 = nx_7 >= int(w_7);

#line 1345
                }

#line 1345
                if(_S316)
                {

#line 1345
                    _S317 = true;

#line 1345
                }
                else
                {

#line 1345
                    _S317 = ny_5 >= int(kernelContext_43->params_0[int(1)]);

#line 1345
                }

#line 1345
                if(_S317)
                {

#line 1346
                    k_3 = k_3 + 1U;

#line 1334
                    continue;
                }

#line 1334
                ny_3 = ny_5;

#line 1334
                nx_5 = nx_7;



            }
            else
            {

#line 1338
                ny_3 = ny_4;

#line 1338
                nx_5 = nx_6;

#line 1338
            }

#line 1348
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1348
            float _S322 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1349
                _S315 = k_3 == 0U;

#line 1349
            }
            else
            {

#line 1349
                _S315 = false;

#line 1349
            }

#line 1349
            bool _S323 = restirCompatible_0(ro_3, p_9, n_10, pHitT_3, _S322, objMat_3, _S315, kernelContext_43);

#line 1349
            if(!_S323)
            {

#line 1350
                k_3 = k_3 + 1U;

#line 1334
                continue;
            }

#line 1351
            float _S324 = min(*(kernelContext_43->restir_0+(ro_3 + 5U)), _S308);
            if(_S324 <= 0.0f)
            {

#line 1353
                k_3 = k_3 + 1U;

#line 1334
                continue;
            }

#line 1354
            uint ei_0 = (as_type<uint>((*(kernelContext_43->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S324;
            if(ei_0 == 0U)
            {

#line 1356
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1334
                continue;
            }

#line 1358
            float3 xc_0 = float3(*(kernelContext_43->restir_0+(ro_3 + 1U)), *(kernelContext_43->restir_0+(ro_3 + 2U)), *(kernelContext_43->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1359
            thread float3 g_2;
            thread float dist_2;

#line 1360
            thread float cosi_3;

#line 1360
            thread float plsa_3;

#line 1360
            bool _S325 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_9, n_10, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_43);

            if(_S325)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1364
                float3 _S326 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_43);
                float _S327 = lum_0(_S326 * g_2);

#line 1365
                float _S328 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1365
                q_6 = _S327 * _S328;

#line 1362
            }
            else
            {

#line 1362
                q_6 = 0.0f;

#line 1362
            }

#line 1367
            float wgt_2 = q_6 * *(kernelContext_43->restir_0+(ro_3 + 4U)) * _S324;
            if(wgt_2 > 0.0f)
            {

#line 1368
                _S316 = isfinite(wgt_2);

#line 1368
            }
            else
            {

#line 1368
                _S316 = false;

#line 1368
            }

#line 1368
            if(_S316)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S329 = Rng_next_0(rng_5);

#line 1371
                if((_S329 * wsum_4) < wgt_2)
                {

#line 1371
                    selE_0 = ei_0;

#line 1371
                    phat_1 = q_6;

#line 1371
                    selX_0 = xc_0;

#line 1371
                }
                else
                {

#line 1371
                    selE_0 = selE_1;

#line 1371
                    phat_1 = selPhat_1;

#line 1371
                    selX_0 = selX_1;

#line 1371
                }

#line 1371
                selPhat_0 = wsum_4;

#line 1368
            }
            else
            {

#line 1368
                selE_0 = selE_1;

#line 1368
                phat_1 = selPhat_1;

#line 1368
                selX_0 = selX_1;

#line 1368
                selPhat_0 = wsum_2;

#line 1368
            }

#line 1368
            selE_1 = selE_0;

#line 1368
            selPhat_1 = phat_1;

#line 1368
            selX_1 = selX_0;

#line 1368
            mTotal_2 = mTotal_4;

#line 1368
            wsum_2 = selPhat_0;

#line 1334
            k_3 = k_3 + 1U;

#line 1334
        }

#line 1320
    }

#line 1380
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1381
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1381
    }
    else
    {

#line 1381
        crossFrame_1 = false;

#line 1381
    }

#line 1381
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S330 = selE_1 - 1U;

#line 1388
        thread float3 wi_5;

#line 1388
        thread float3 g_3;
        thread float dist_3;

#line 1389
        thread float cosi_4;

#line 1389
        thread float plsa_4;

#line 1389
        bool _S331 = restirLight_0(_S330, recv_1, selX_1, p_9, n_10, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_43);

#line 1389
        bool _S332 = occluded_0(p_9, wi_5, dist_3 * 0.99900001287460327f, kernelContext_43);

        (&r_6)->occ_0 = _S332;
        if(!_S332)
        {

#line 1398
            if(hasHistory_1)
            {
                if(kernelContext_43->params_0[int(6)] == 0U)
                {

#line 1400
                    crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1400
                }
                else
                {

#line 1400
                    crossFrame_1 = false;

#line 1400
                }
                uint _S333 = pixel_8 % w_7;

#line 1401
                int nx_8 = int(_S333);
                uint _S334 = pixel_8 / w_7;

#line 1402
                int ny_6 = int(_S334);
                if(crossFrame_1)
                {

#line 1403
                    k_2 = 0U;

#line 1403
                }
                else
                {

#line 1403
                    k_2 = kernelContext_43->params_0[int(85)];

#line 1403
                }
                int _S335 = int(kernelContext_43->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1406
                k_3 = 0U;

#line 1406
                q_6 = mInit_0;
                for(;;)
                {

#line 1407
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1407
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1413
                        thread int dy_3;
                        bool _S336 = sampleDiskOffset_0(_S335, &nrng_2, &dx_3, &dy_3);

#line 1414
                        if(!_S336)
                        {

#line 1415
                            k_3 = k_3 + 1U;

#line 1407
                            continue;
                        }

#line 1416
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1418
                            hasHistory_1 = true;

#line 1418
                        }
                        else
                        {

#line 1418
                            hasHistory_1 = ny_7 < int(0);

#line 1418
                        }

#line 1418
                        if(hasHistory_1)
                        {

#line 1418
                            _S315 = true;

#line 1418
                        }
                        else
                        {

#line 1418
                            _S315 = nx_9 >= int(w_7);

#line 1418
                        }

#line 1418
                        if(_S315)
                        {

#line 1418
                            _S316 = true;

#line 1418
                        }
                        else
                        {

#line 1418
                            _S316 = ny_7 >= int(kernelContext_43->params_0[int(1)]);

#line 1418
                        }

#line 1418
                        if(_S316)
                        {

#line 1419
                            k_3 = k_3 + 1U;

#line 1407
                            continue;
                        }

#line 1407
                        ny_3 = ny_7;

#line 1407
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1411
                        ny_3 = ny_6;

#line 1411
                        nx_5 = nx_8;

#line 1411
                    }

#line 1421
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1421
                    float _S337 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1422
                        hasHistory_1 = k_3 == 0U;

#line 1422
                    }
                    else
                    {

#line 1422
                        hasHistory_1 = false;

#line 1422
                    }

#line 1422
                    bool _S338 = restirCompatible_0(ro_4, p_9, n_10, pHitT_3, _S337, objMat_3, hasHistory_1, kernelContext_43);

#line 1422
                    if(!_S338)
                    {

#line 1423
                        k_3 = k_3 + 1U;

#line 1407
                        continue;
                    }

#line 1424
                    float _S339 = min(*(kernelContext_43->restir_0+(ro_4 + 5U)), _S308);
                    if(_S339 <= 0.0f)
                    {

#line 1426
                        k_3 = k_3 + 1U;

#line 1407
                        continue;
                    }

#line 1427
                    if(crossFrame_1)
                    {

#line 1427
                        _S315 = k_3 == 0U;

#line 1427
                    }
                    else
                    {

#line 1427
                        _S315 = false;

#line 1427
                    }

#line 1427
                    if(_S315)
                    {

#line 1427
                        selX_0 = p_9;

#line 1427
                    }
                    else
                    {

#line 1427
                        selX_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 8U)), *(kernelContext_43->restir_0+(ro_4 + 9U)), *(kernelContext_43->restir_0+(ro_4 + 10U)));

#line 1427
                    }
                    if(crossFrame_1)
                    {

#line 1428
                        _S316 = k_3 == 0U;

#line 1428
                    }
                    else
                    {

#line 1428
                        _S316 = false;

#line 1428
                    }

#line 1428
                    float3 qn_0;

#line 1428
                    if(_S316)
                    {

#line 1428
                        qn_0 = n_10;

#line 1428
                    }
                    else
                    {

#line 1428
                        qn_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 11U)), *(kernelContext_43->restir_0+(ro_4 + 12U)), *(kernelContext_43->restir_0+(ro_4 + 13U)));

#line 1428
                    }
                    if((length(selX_0 - p_9)) < 9.9999997473787516e-05f)
                    {

#line 1429
                        q_6 = q_6 + _S339;


                        k_3 = k_3 + 1U;

#line 1407
                        continue;
                    }

#line 1434
                    thread float3 qwi_0;

#line 1434
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1435
                    thread float qcosi_0;

#line 1435
                    thread float qplsa_0;

#line 1435
                    bool _S340 = restirLight_0(_S330, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_43);

                    if(_S340)
                    {

#line 1437
                        bool _S341 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_43);

#line 1437
                        _S317 = !_S341;

#line 1437
                    }
                    else
                    {

#line 1437
                        _S317 = false;

#line 1437
                    }

#line 1436
                    if(_S317)
                    {

#line 1436
                        phat_1 = q_6 + _S339;

#line 1436
                    }
                    else
                    {

#line 1436
                        phat_1 = q_6;

#line 1436
                    }

#line 1436
                    q_6 = phat_1;

#line 1407
                    k_3 = k_3 + 1U;

#line 1407
                }

#line 1398
            }
            else
            {

#line 1398
                q_6 = mInit_0;

#line 1398
            }

#line 1443
            float wOut_0 = wsum_2 / max(q_6 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1444
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1444
            }
            else
            {

#line 1444
                hasHistory_1 = false;

#line 1444
            }

#line 1444
            if(hasHistory_1)
            {

#line 1444
                selPhat_1 = wOut_0;

#line 1444
            }
            else
            {

#line 1444
                selPhat_1 = 0.0f;

#line 1444
            }

#line 1444
            (&r_6)->W_0 = selPhat_1;

#line 1392
        }

#line 1386
    }

#line 1447
    uint co_2 = restirBase_0(pixel_8, cur_0);
    *(kernelContext_43->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_43->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_43->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_43->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S342 = kernelContext_43->restir_0+(co_2 + 4U);

#line 1452
    if((&r_6)->occ_0)
    {

#line 1452
        selPhat_1 = 0.0f;

#line 1452
    }
    else
    {

#line 1452
        selPhat_1 = (&r_6)->W_0;

#line 1452
    }

#line 1452
    *_S342 = selPhat_1;
    *(kernelContext_43->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 429
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_44)
{
    uint w_8 = kernelContext_44->params_0[int(24)];
    uint h_8 = kernelContext_44->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_44->envMarginal_0, 0U, h_8, u1_1);
    uint i_6 = sampleAlias_0(kernelContext_44->envCond_0, j_4 * w_8 * 2U, w_8, u2_1);
    float phi_2 = ((float(i_6) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 437
    float3 _S343 = envTexel_0(i_6, j_4, kernelContext_44);
    *le_0 = _S343;
    float _S344 = lum_0(_S343);

#line 439
    float _S345 = pf_0(26U, kernelContext_44);

#line 439
    *pdf_0 = _S344 * _S345;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 144
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_45)
{

#line 144
    float _S346 = pf_0(45U, kernelContext_45);

#line 144
    float _S347 = pf_0(46U, kernelContext_45);

#line 144
    float _S348 = pf_0(47U, kernelContext_45);

#line 144
    float _S349 = pf_0(48U, kernelContext_45);

#line 144
    return float4(_S346, _S347, _S348, _S349);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_10, KernelContext_0 thread* kernelContext_46)
{

#line 53
    float4 _S350 = nrcBounds_0(kernelContext_46);

#line 53
    return saturate((p_10 - _S350.xyz) * float3(_S350.w) );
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
    uint _S351 = k_4 & 1U;

#line 47
    uint _S352 = (k_4 >> 1U) & 1U;

#line 47
    uint _S353 = (k_4 >> 2U) & 1U;
    uint3 c_11 = uint3(f_0) + uint3(_S351, _S352, _S353);

#line 48
    float _S354;
    if(_S351 != 0U)
    {

#line 49
        _S354 = t_3.x;

#line 49
    }
    else
    {

#line 49
        _S354 = 1.0f - t_3.x;

#line 49
    }

#line 49
    float _S355;

#line 49
    if(_S352 != 0U)
    {

#line 49
        _S355 = t_3.y;

#line 49
    }
    else
    {

#line 49
        _S355 = 1.0f - t_3.y;

#line 49
    }

#line 49
    float _S356 = _S354 * _S355;

#line 49
    if(_S353 != 0U)
    {

#line 49
        _S354 = t_3.z;

#line 49
    }
    else
    {

#line 49
        _S354 = 1.0f - t_3.z;

#line 49
    }

#line 49
    *w_9 = _S356 * _S354;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_8)
{

#line 55
    float _S357;

#line 55
    if(x_8 > 20.0f)
    {

#line 55
        _S357 = x_8;

#line 55
    }
    else
    {

#line 55
        _S357 = log(1.0f + exp(x_8));

#line 55
    }

#line 55
    return _S357;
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
NrcAct_0 nrcForward_0(float3 p_11, float3 n_11, KernelContext_0 thread* kernelContext_47)
{

#line 57
    uint k_5;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S358 = nrcUnit_0(p_11, kernelContext_47);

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
            nrcCorner_0(_S358, l_3, k_5, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_47->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_47->restir_0+(slot_2 + 1U));

#line 64
            k_5 = k_5 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S359 = 2U * l_3;

#line 72
        (&a_7)->x_9[_S359] = f0_1;
        (&a_7)->x_9[_S359 + 1U] = f1_0;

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
        float device* _S360 = kernelContext_47->restir_0+(524896U + j_5);

#line 79
        k_5 = 0U;

#line 79
        f0_1 = *_S360;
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
            float s_11 = f0_1 + *(kernelContext_47->restir_0+(524288U + j_5 * 19U + k_5)) * (&a_7)->x_9[k_5];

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
        float device* _S361 = kernelContext_47->restir_0+(525952U + j_5);

#line 86
        k_5 = 0U;

#line 86
        f0_1 = *_S361;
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
            float s_12 = f0_1 + *(kernelContext_47->restir_0+(524928U + j_5 * 32U + k_5)) * (&a_7)->a1_1[k_5];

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
    uint o_5 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_5 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S362 = kernelContext_47->restir_0+(526080U + o_5);

#line 93
        k_5 = 0U;

#line 93
        f0_1 = *_S362;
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
            float s_13 = f0_1 + *(kernelContext_47->restir_0+(525984U + o_5 * 32U + k_5)) * (&a_7)->a2_1[k_5];

#line 94
            k_5 = k_5 + 1U;

#line 94
            f0_1 = s_13;

#line 94
        }

        (&a_7)->pre3_0[o_5] = f0_1;
        (&a_7)->y_3[o_5] = nrcSoftplus_0(f0_1);

#line 91
        o_5 = o_5 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_12, float3 n_12, KernelContext_0 thread* kernelContext_48)
{

#line 102
    NrcAct_0 _S363 = nrcForward_0(p_12, n_12, kernelContext_48);

#line 102
    return _S363.y_3;
}


#line 280 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S364 = vh_1.x;

#line 283
    float _S365 = vh_1.y;

#line 283
    float lensq_0 = _S364 * _S364 + _S365 * _S365;

#line 283
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 284
        t1_0 = float3(- _S365, _S364, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S366 = 1.0f - a_8 * a_8;

#line 291
    float b_2 = (1.0f - s_14) * sqrt(_S366) + s_14 * (r_7 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_0 + float3(b_2)  * cross(vh_1, t1_0) + float3(sqrt(max(0.0f, _S366 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_3, u2_3);
}


#line 1582
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_9, uint sampleIdx_1, KernelContext_0 thread* kernelContext_49)
{

#line 1582
    bool _S367;

#line 1582
    uint k_6;

#line 1582
    int chan_1;

#line 1582
    bool _S368;

#line 1582
    bool _S369;

#line 1582
    bool chooseEnv_0;

#line 1582
    bool _S370;

#line 1582
    bool _S371;

#line 1582
    bool suits_0;

#line 1582
    bool track_0;

#line 1582
    float dist_4;

#line 1582
    float vv_0;

#line 1582
    float us_0;

#line 1582
    float _S372;

#line 1582
    float _S373;

#line 1582
    float3 wi_6;

#line 1582
    float3 li_0;

#line 1582
    float _S374 = pf_0(20U, kernelContext_49);

#line 1582
    float _S375 = pf_0(21U, kernelContext_49);

#line 1582
    float _S376 = pf_0(22U, kernelContext_49);

    float3 _S377 = float3(_S374, _S375, _S376);

#line 1584
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1585
        alive_0 = kernelContext_49->params_0[int(28)] != 0U;

#line 1585
    }
    else
    {

#line 1585
        alive_0 = false;

#line 1585
    }
    uint _S378 = kernelContext_49->params_0[int(5)];
    uint emitterCount_0 = kernelContext_49->params_0[int(23)];
    bool hasEnv_0 = kernelContext_49->params_0[int(24)] > 0U;

#line 1588
    float wDist_0;

    if(hasEnv_0)
    {

#line 1590
        if(emitterCount_0 > 0U)
        {

#line 1590
            wDist_0 = 0.5f;

#line 1590
        }
        else
        {

#line 1590
            wDist_0 = 1.0f;

#line 1590
        }

#line 1590
    }
    else
    {

#line 1590
        wDist_0 = 0.0f;

#line 1590
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = st_2->rng_0;

#line 1592
    uint cls_5 = st_2->cls_0;

#line 1592
    float3 dir_4 = st_2->dir_0;

#line 1592
    float3 org_4 = st_2->org_0;

#line 1592
    int chan_2 = st_2->chan_0;

#line 1592
    uint once_0 = 0U;

#line 1592
    float3 thr_1 = st_2->thr_0;

#line 1599
    for(;;)
    {

#line 1599
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1599
            chan_1 = chan_2;

#line 1599
            alive_0 = true;

#line 1599
            break;
        }

#line 1599
        float wB_0;

#line 1599
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1603
                alive_0 = depth_4 == 0U;

#line 1603
            }
            else
            {

#line 1603
                alive_0 = false;

#line 1603
            }

#line 1603
            if(alive_0)
            {

#line 1603
                alive_0 = kernelContext_49->params_0[int(36)] != 0U;

#line 1603
            }
            else
            {

#line 1603
                alive_0 = false;

#line 1603
            }

#line 1603
            if(alive_0)
            {

#line 1603
                restirClear_0(pixel_9, kernelContext_49);

#line 1603
            }


            bool _S379 = depth_4 == 0U;

#line 1606
            if(_S379)
            {

#line 1606
                alive_0 = kernelContext_49->params_0[int(42)] != 0U;

#line 1606
            }
            else
            {

#line 1606
                alive_0 = false;

#line 1606
            }

#line 1606
            if(alive_0)
            {

#line 1606
                chan_1 = chan_2;

#line 1606
                alive_0 = false;


                break;
            }

#line 1609
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * _S377, kernelContext_49);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1618
                        alive_0 = depth_4 == 1U;

#line 1618
                    }
                    else
                    {

#line 1618
                        alive_0 = false;

#line 1618
                    }

#line 1618
                    if(alive_0)
                    {

#line 1618
                        wDist_0 = 1.0f;

#line 1618
                    }

#line 1618
                    float _S380 = envPdf_0(dir_4, kernelContext_49);

#line 1618
                    float pl_0 = wDist_0 * _S380;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1620
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1620
                    }
                    else
                    {

#line 1620
                        wDist_0 = 1.0f;

#line 1620
                    }

#line 1620
                    wB_0 = wDist_0;

#line 1616
                }
                else
                {

#line 1616
                    wB_0 = 1.0f;

#line 1616
                }

#line 1622
                if(_S379)
                {

#line 1622
                    float3 _S381 = envRadianceBilinear_0(dir_4, kernelContext_49);

#line 1622
                    envCol_0 = _S381;

#line 1622
                }
                else
                {

#line 1622
                    float3 _S382 = envRadiance_0(dir_4, kernelContext_49);

#line 1622
                    envCol_0 = _S382;

#line 1622
                }

#line 1622
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * envCol_0 * float3(wB_0) , kernelContext_49);

#line 1613
            }

#line 1613
            chan_1 = chan_2;

#line 1613
            alive_0 = false;

#line 1625
            break;
        }

#line 1625
        uint _S383 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S384 = inst_5 + 3U;

#line 1629
        uint instFlags_0 = kernelContext_49->instances_0[_S384] >> 24U;
        bool _S385 = depth_4 == 0U;

#line 1630
        if(_S385)
        {

#line 1630
            _S367 = (instFlags_0 & 32U) != 0U;

#line 1630
        }
        else
        {

#line 1630
            _S367 = false;

#line 1630
        }

#line 1630
        if(_S367)
        {

#line 1630
            chan_1 = chan_2;

#line 1630
            alive_0 = false;



            break;
        }

#line 1634
        uint _S386 = hq_0->prim_0;

        uint tri_3 = kernelContext_49->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_49->instances_0[inst_5];
        uint i0_2 = kernelContext_49->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_49->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_49->indices_0[tri_3 + 2U] + vo_3;

#line 1640
        InstXform_0 _S387 = loadInstXform_0(inst_5 + 4U, kernelContext_49);

#line 1640
        float3 _S388 = vertexPos_0(i0_2, kernelContext_49);

#line 1640
        thread InstXform_0 _S389 = _S387;

#line 1640
        float3 _S390 = xformPoint_0(&_S389, _S388);

#line 1640
        float3 _S391 = vertexPos_0(i1_1, kernelContext_49);

#line 1640
        thread InstXform_0 _S392 = _S387;

#line 1640
        float3 _S393 = xformPoint_0(&_S392, _S391);

#line 1640
        float3 _S394 = vertexPos_0(i2_1, kernelContext_49);

#line 1640
        thread InstXform_0 _S395 = _S387;

#line 1640
        float3 _S396 = xformPoint_0(&_S395, _S394);

#line 1646
        float3 e1_1 = _S393 - _S390;
        float3 e2_1 = _S396 - _S390;
        float3 _S397 = cross(e1_1, e2_1);

#line 1648
        float3 nOut_0 = normalize(_S397);
        float3 wo_2 = - dir_4;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1651
            envCol_0 = nOut_0;

#line 1651
        }
        else
        {

#line 1651
            envCol_0 = - nOut_0;

#line 1651
        }

#line 1651
        float _S398 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_4 + dir_4 * float3(_S398) ;

#line 1654
        float b1_2;

#line 1654
        float b2_2;

#line 1660
        if(hq_0->hasBary_0)
        {

            float _S399 = hq_0->bary_0.y;

#line 1663
            b1_2 = hq_0->bary_0.x;

#line 1663
            b2_2 = _S399;

#line 1660
        }
        else
        {

#line 1667
            float3 e3_0 = hit_1 - _S390;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S400 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S401 = dot(e3_0, e1_1);

#line 1672
            float _S402 = dot(e3_0, e2_1);
            float _S403 = (d11_0 * _S402 - d12_0 * _S401) / _S400;

#line 1673
            b1_2 = (d22_0 * _S401 - d12_0 * _S402) / _S400;

#line 1673
            b2_2 = _S403;

#line 1660
        }

#line 1675
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1675
        bool _S404;

#line 1675
        uint lobeCls_0;

#line 1675
        float3 ns_2;

#line 1675
        float3 p_13;

#line 1675
        float3 n_13;

#line 1675
        float3 albedo_2;

        if(kernelContext_49->params_0[int(81)] != 0U)
        {

#line 1677
            float _S405 = opacityAt_0(_S383, _S386, float2(b1_2, b2_2), kernelContext_49);


            if(_S405 < 1.0f)
            {

#line 1680
                float _S406 = Rng_next_0(&rng_6);

#line 1680
                _S404 = _S406 >= _S405;

#line 1680
            }
            else
            {

#line 1680
                _S404 = false;

#line 1680
            }

#line 1680
            if(_S404)
            {
                uint miPass_0 = kernelContext_49->instances_0[inst_5 + 2U] * 36U;
                float volDens_0 = kernelContext_49->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1684
                    alive_0 = volDens_0 > 0.0f;

#line 1684
                }
                else
                {

#line 1684
                    alive_0 = false;

#line 1684
                }

#line 1684
                if(alive_0)
                {

#line 1684
                    alive_0 = outside_1;

#line 1684
                }
                else
                {

#line 1684
                    alive_0 = false;

#line 1684
                }

#line 1684
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_49->materials_0[miPass_0 + 28U], kernelContext_49->materials_0[miPass_0 + 29U], kernelContext_49->materials_0[miPass_0 + 30U]);
                    float3 _S407 = float3(1.0f) ;

#line 1687
                    float3 sigmaA_0 = ((_S407 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S408 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1688
                    k_6 = 0U;

#line 1688
                    ns_2 = _S408;

#line 1688
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1691
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1691
                            alive_0 = false;

#line 1691
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_4;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_49->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 1700
                            bool _S409 = ((&wq_0)->next());

#line 1700
                            if(_S409)
                            {
                            }
                            else
                            {

#line 1700
                                break;
                            }

#line 1700
                        }
                        uint _S410 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1701
                        if(_S410 != 1U)
                        {

#line 1701
                            alive_0 = false;
                            break;
                        }

#line 1703
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S411 = ((&wq_0)->get_committed_instance_id());

#line 1705
                        uint _S412 = ((&wq_0)->get_committed_primitive_id());

#line 1705
                        float2 _S413 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1705
                        float _S414 = opacityAt_0(_S411, _S412, _S413, kernelContext_49);
                        if(_S414 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_4 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1709
                            ns_2 = wOrg_0;

#line 1709
                            wDist_0 = wDist_1;

#line 1691
                            continue;
                        }

#line 1691
                        alive_0 = true;

#line 1691
                        wDist_0 = wDist_1;

#line 1712
                        break;
                    }
                    if(alive_0)
                    {

#line 1714
                        p_13 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1714
                    }
                    else
                    {

#line 1714
                        p_13 = float3(0.0f) ;

#line 1714
                    }
                    if(hasEnv_0)
                    {

#line 1715
                        float3 _S415 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_49);

#line 1715
                        n_13 = _S415;

#line 1715
                    }
                    else
                    {

#line 1715
                        n_13 = _S377;

#line 1715
                    }

                    float3 _S416 = float3(0.0f) ;

#line 1717
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1718
                        if(lobeCls_0 < _S378)
                        {
                        }
                        else
                        {

#line 1718
                            albedo_2 = _S416;

#line 1718
                            break;
                        }
                        uint so_1 = lobeCls_0 * 16U;
                        if(kernelContext_49->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 7U])))));
                            float _S417 = sWi_0.y;

#line 1724
                            if(_S417 > 0.0f)
                            {

#line 1724
                                bool _S418 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_49);

#line 1724
                                _S367 = !_S418;

#line 1724
                            }
                            else
                            {

#line 1724
                                _S367 = false;

#line 1724
                            }

#line 1724
                            if(_S367)
                            {

#line 1724
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S417)) , _S416, float3(0.2800000011920929f) );

#line 1724
                            }
                            else
                            {

#line 1724
                                albedo_2 = _S416;

#line 1724
                            }

#line 1729
                            break;
                        }

#line 1718
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1718
                    }

#line 1718
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S407 - p_13) * (volAbs_0 * (float3(0.045000001788139343f)  * n_13 + albedo_2)), kernelContext_49);

#line 1734
                    if(!alive_0)
                    {

#line 1734
                        chan_1 = chan_2;

#line 1734
                        alive_0 = false;


                        break;
                    }

#line 1737
                    thr_1 = thr_1 * p_13;

#line 1684
                }

#line 1684
                org_4 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1684
                chan_1 = chan_2;

#line 1684
                alive_0 = true;

#line 1742
                break;
            }

#line 1677
        }

#line 1745
        float3 _S419 = offsetRayT_0(hit_1, envCol_0, _S398);
        bool _S420 = depth_4 == 1U;

#line 1746
        if(_S420)
        {

#line 1746
            _S404 = st_2->gi_0;

#line 1746
        }
        else
        {

#line 1746
            _S404 = false;

#line 1746
        }

#line 1746
        if(_S404)
        {

            uint _S421 = restirBase_0(pixel_9, kernelContext_49->params_0[int(6)] & 1U);

#line 1749
            k_6 = 0U;
            for(;;)
            {

#line 1750
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1750
                    break;
                }
                *(kernelContext_49->restir_0+(_S421 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_49->restir_0+(_S421 + 19U + k_6)) = envCol_0[k_6];

#line 1750
                k_6 = k_6 + 1U;

#line 1750
            }

#line 1755
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((1U)));

#line 1746
        }

#line 1746
        float3 _S422 = vertexNormal_0(i0_2, kernelContext_49);

#line 1746
        float3 _S423 = vertexNormal_0(i1_1, kernelContext_49);

#line 1746
        float3 _S424 = vertexNormal_0(i2_1, kernelContext_49);

#line 1746
        float3 _S425 = float3(b0_1) ;

#line 1763
        float3 nsObj_1 = _S425 * _S422 + float3(b1_2)  * _S423 + float3(b2_2)  * _S424;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1765
            thread InstXform_0 _S426 = _S387;

#line 1765
            NormalXform_0 _S427 = makeNormalXform_0(&_S426);

#line 1765
            thread NormalXform_0 _S428 = _S427;

#line 1765
            float3 _S429 = xformNormal_0(&_S428, _S422);

#line 1765
            thread NormalXform_0 _S430 = _S427;

#line 1765
            float3 _S431 = xformNormal_0(&_S430, _S423);

#line 1765
            thread NormalXform_0 _S432 = _S427;

#line 1765
            float3 _S433 = xformNormal_0(&_S432, _S424);

#line 1771
            float3 ns_3 = normalize(_S425 * _S429 + float3(b1_2)  * _S431 + float3(b2_2)  * _S433);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1772
                ns_2 = - ns_3;

#line 1772
            }
            else
            {

#line 1772
                ns_2 = ns_3;

#line 1772
            }

#line 1772
            p_13 = offsetRayT_0(shadingPointOffset_0(hit_1, _S390, _S393, _S396, _S429, _S431, _S433, b1_2, b2_2, envCol_0), envCol_0, _S398);

#line 1765
        }
        else
        {

#line 1765
            ns_2 = nOut_0;

#line 1765
            p_13 = _S419;

#line 1765
        }

#line 1777
        if(outside_1)
        {

#line 1777
            n_13 = ns_2;

#line 1777
        }
        else
        {

#line 1777
            n_13 = - ns_2;

#line 1777
        }


        uint _S434 = inst_5 + 2U;

#line 1780
        uint mi_2 = kernelContext_49->instances_0[_S434] * 36U;
        float3 albedo_3 = float3(kernelContext_49->materials_0[mi_2], kernelContext_49->materials_0[mi_2 + 1U], kernelContext_49->materials_0[mi_2 + 2U]);

        uint texBase_0 = uint(kernelContext_49->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_49->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_49->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_49->materials_0[mi_2 + 13U]);
        float aniso_0 = clamp(kernelContext_49->materials_0[mi_2 + 32U], 0.0f, 1.0f);
        float anisoRot_0 = kernelContext_49->materials_0[mi_2 + 33U];
        uint texAniso_0 = uint(kernelContext_49->materials_0[mi_2 + 34U]);
        float2 _S435 = float2(1.0f) ;
        float3 _S436 = float3(1.0f) ;
        float3 _S437 = float3(1.0f, 0.5f, 1.0f);
        float3 _S438 = float3(0.0f) ;

#line 1793
        bool _S439;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0) > 0U)
        {

#line 1795
            _S439 = true;

#line 1795
        }
        else
        {

#line 1795
            _S439 = aniso_0 > 9.9999997473787516e-05f;

#line 1795
        }

#line 1795
        bool _S440;

#line 1795
        bool _S441;

#line 1795
        bool hasUvTg_0;

#line 1795
        float3 texEmission_0;

#line 1795
        float3 anisoTexVal_0;

#line 1795
        float3 n_14;

#line 1795
        float3 uvTg_0;

#line 1795
        float2 texRM_0;

#line 1795
        if(_S439)
        {
            uint _S442 = 2U * i0_2;

#line 1797
            float2 uv0_2 = float2(kernelContext_49->uvs_0[_S442], kernelContext_49->uvs_0[_S442 + 1U]);
            uint _S443 = 2U * i1_1;
            uint _S444 = 2U * i2_1;
            float2 _S445 = float2(kernelContext_49->uvs_0[_S443], kernelContext_49->uvs_0[_S443 + 1U]) - uv0_2;

#line 1800
            float2 _S446 = float2(kernelContext_49->uvs_0[_S444], kernelContext_49->uvs_0[_S444 + 1U]) - uv0_2;

#line 1800
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S445 + float2(b2_2)  * _S446;


            float _S447 = _S445.x;

#line 1803
            float _S448 = _S446.y;

#line 1803
            float _S449 = _S447 * _S448;

#line 1803
            float _S450 = _S445.y;

#line 1803
            float _S451 = _S446.x;

#line 1803
            float uvPerWorld_0 = sqrt(abs(_S449 - _S450 * _S451) / max(length(_S397), 9.99999968265522539e-21f));
            float _S452 = st_2->pathLen_0;

#line 1804
            float _S453 = pf_0(27U, kernelContext_49);

#line 1804
            float footprint_1 = _S452 * _S453 / max(abs(dot(nOut_0, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1805
                float3 _S454 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1805
                albedo_2 = albedo_3 * _S454;

#line 1805
            }
            else
            {

#line 1805
                albedo_2 = albedo_3;

#line 1805
            }

            if(texMR_0 > 0U)
            {

#line 1807
                float3 _S455 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1807
                texRM_0 = _S455.yz;

#line 1807
            }
            else
            {

#line 1807
                texRM_0 = _S435;

#line 1807
            }

            if(texEm_0 > 0U)
            {

#line 1809
                float3 _S456 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1809
                texEmission_0 = _S456;

#line 1809
            }
            else
            {

#line 1809
                texEmission_0 = _S436;

#line 1809
            }

            if(texAniso_0 > 0U)
            {

#line 1811
                float3 _S457 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1811
                anisoTexVal_0 = _S457;

#line 1811
            }
            else
            {

#line 1811
                anisoTexVal_0 = _S437;

#line 1811
            }

            bool _S458 = texNm_1 > 0U;

#line 1813
            if(_S458)
            {

#line 1813
                _S440 = true;

#line 1813
            }
            else
            {

#line 1813
                _S440 = aniso_0 > 9.9999997473787516e-05f;

#line 1813
            }

#line 1813
            if(_S440)
            {

                float det_1 = _S449 - _S451 * _S450;

#line 1816
                float3 _S459 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S448)  - e2_1 * float3(_S450) ) / _S459;
                float3 dPdv_1 = (e2_1 * float3(_S447)  - e1_1 * float3(_S451) ) / _S459;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1820
                    _S441 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1820
                }
                else
                {

#line 1820
                    _S441 = false;

#line 1820
                }

#line 1820
                if(_S441)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S458)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1828
                            n_14 = - bt_2;

#line 1828
                        }
                        else
                        {

#line 1828
                            n_14 = bt_2;

#line 1828
                        }

#line 1828
                        float3 _S460 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_49);

                        float3 nt_1 = _S460 * float3(2.0f)  - float3(1.0f) ;
                        uint _S461 = mi_2 + 14U;

#line 1831
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_49->materials_0[_S461]))  * tg_3 + float3((nt_1.y * kernelContext_49->materials_0[_S461]))  * n_14 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1832
                            uvTg_0 = ns_4;

#line 1832
                        }
                        else
                        {

#line 1832
                            uvTg_0 = - ns_4;

#line 1832
                        }

#line 1832
                        n_14 = uvTg_0;

#line 1825
                    }
                    else
                    {

#line 1825
                        n_14 = n_13;

#line 1825
                    }

#line 1825
                    hasUvTg_0 = true;

#line 1825
                    uvTg_0 = tg_3;

#line 1820
                }
                else
                {

#line 1820
                    n_14 = n_13;

#line 1820
                    hasUvTg_0 = false;

#line 1820
                    uvTg_0 = _S438;

#line 1820
                }

#line 1813
            }
            else
            {

#line 1813
                n_14 = n_13;

#line 1813
                hasUvTg_0 = false;

#line 1813
                uvTg_0 = _S438;

#line 1813
            }

#line 1795
        }
        else
        {

#line 1795
            n_14 = n_13;

#line 1795
            texEmission_0 = _S436;

#line 1795
            texRM_0 = _S435;

#line 1795
            hasUvTg_0 = false;

#line 1795
            uvTg_0 = _S438;

#line 1795
            anisoTexVal_0 = _S437;

#line 1795
            albedo_2 = albedo_3;

#line 1795
        }

#line 1839
        float woN_0 = dot(n_14, wo_2);

#line 1839
        float3 n_15;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1840
            n_15 = normalize(n_14 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1840
        }
        else
        {

#line 1840
            n_15 = n_14;

#line 1840
        }


        float3 _S462 = float3(kernelContext_49->materials_0[mi_2 + 3U], kernelContext_49->materials_0[mi_2 + 4U], kernelContext_49->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1845
            uint _S463 = emitMask_0(_S383, kernelContext_49);

#line 1845
            uint _S464 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_49);

#line 1845
            _S440 = (_S463 & _S464) == 0U;

#line 1845
        }
        else
        {

#line 1845
            _S440 = false;

#line 1845
        }

#line 1845
        float3 le_1;

#line 1845
        if(_S440)
        {

#line 1845
            le_1 = _S438;

#line 1845
        }
        else
        {

#line 1845
            le_1 = _S462;

#line 1845
        }

#line 1845
        float3 _S465 = float3(0.0f) ;

#line 1845
        bool _S466;

        if(any(le_1 > _S465))
        {

            uint eb_0 = kernelContext_49->instances_0[_S384] & 16777215U;
            if(st_2->misPrev_0)
            {

#line 1851
                _S441 = eb_0 != 0U;

#line 1851
            }
            else
            {

#line 1851
                _S441 = false;

#line 1851
            }

#line 1851
            if(_S441)
            {
                uint e_2 = (eb_0 - 1U + _S386) * 16U;
                float _S467 = max(abs(dot(nOut_0, dir_4)), 9.9999997473787516e-05f);
                if(st_2->restir_1)
                {

#line 1855
                    _S466 = _S420;

#line 1855
                }
                else
                {

#line 1855
                    _S466 = false;

#line 1855
                }

#line 1855
                if(_S466)
                {

#line 1855
                    wB_0 = 1.0f;

#line 1855
                }
                else
                {

#line 1855
                    wB_0 = 1.0f - wDist_0;

#line 1855
                }

#line 1855
                float pl_1 = wB_0 * kernelContext_49->emitters_0[e_2 + 13U] * _S398 * _S398 / (kernelContext_49->emitters_0[e_2 + 12U] * _S467);

#line 1855
                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1851
            }
            else
            {

#line 1851
                wB_0 = 1.0f;

#line 1851
            }

#line 1858
            float3 _S468 = thr_1 * le_1 * float3(wB_0) ;

#line 1858
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S468, kernelContext_49);
            if(_S420)
            {

#line 1859
                _S466 = st_2->gi_0;

#line 1859
            }
            else
            {

#line 1859
                _S466 = false;

#line 1859
            }

#line 1859
            if(_S466)
            {


                uint _S469 = restirScratch_0(pixel_9) + 18U;

#line 1863
                k_6 = 0U;
                for(;;)
                {

#line 1864
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1864
                        break;
                    }

#line 1865
                    float device* _S470 = kernelContext_49->restir_0+(_S469 + k_6);

#line 1865
                    *_S470 = *_S470 + _S468[k_6];

#line 1864
                    k_6 = k_6 + 1U;

#line 1864
                }

#line 1859
            }

#line 1847
        }

#line 1868
        float metallic_1 = kernelContext_49->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_49->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_49->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_49->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_49->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1873
            _S441 = transmission_2 > 0.0f;

#line 1873
        }
        else
        {

#line 1873
            _S441 = false;

#line 1873
        }

#line 1873
        float eta_2;

#line 1873
        float sss_0;

#line 1873
        float3 thr_2;

#line 1873
        if(_S441)
        {


            if(chan_2 < int(0))
            {
                float _S471 = Rng_next_0(&rng_6);

#line 1879
                int _S472 = min(int(_S471 * 3.0f), int(2));
                if(_S472 == int(0))
                {

#line 1880
                    wB_0 = 1.0f;

#line 1880
                }
                else
                {

#line 1880
                    wB_0 = 0.0f;

#line 1880
                }

#line 1880
                if(_S472 == int(1))
                {

#line 1880
                    eta_2 = 1.0f;

#line 1880
                }
                else
                {

#line 1880
                    eta_2 = 0.0f;

#line 1880
                }

#line 1880
                if(_S472 == int(2))
                {

#line 1880
                    sss_0 = 1.0f;

#line 1880
                }
                else
                {

#line 1880
                    sss_0 = 0.0f;

#line 1880
                }

#line 1880
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1880
                chan_1 = _S472;

#line 1880
                thr_2 = thr_3;

#line 1877
            }
            else
            {

#line 1877
                chan_1 = chan_2;

#line 1877
                thr_2 = thr_1;

#line 1877
            }

#line 1877
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1873
        }
        else
        {

#line 1873
            wB_0 = ior_2;

#line 1873
            chan_1 = chan_2;

#line 1873
            thr_2 = thr_1;

#line 1873
        }

#line 1886
        if(_S420)
        {

#line 1886
            _S466 = st_2->gi_0;

#line 1886
        }
        else
        {

#line 1886
            _S466 = false;

#line 1886
        }

#line 1886
        bool _S473;

#line 1886
        if(_S466)
        {

#line 1886
            _S473 = transmission_2 > 0.0f;

#line 1886
        }
        else
        {

#line 1886
            _S473 = false;

#line 1886
        }

#line 1886
        if(_S473)
        {

#line 1887
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((0U)));

#line 1886
        }

        float _S474 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1889
            eta_2 = wB_0;

#line 1889
        }
        else
        {

#line 1889
            eta_2 = 1.0f / wB_0;

#line 1889
        }

        if(sssCompiled_0)
        {

#line 1891
            sss_0 = kernelContext_49->materials_0[mi_2 + 24U];

#line 1891
        }
        else
        {

#line 1891
            sss_0 = 0.0f;

#line 1891
        }

#line 1891
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1892
            sssRad_1 = float3(kernelContext_49->materials_0[mi_2 + 25U], kernelContext_49->materials_0[mi_2 + 26U], kernelContext_49->materials_0[mi_2 + 27U]);

#line 1892
        }
        else
        {

#line 1892
            sssRad_1 = _S438;

#line 1892
        }
        float _S475 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1893
        bool _S476;
        if(sssCompiled_0)
        {

#line 1894
            _S476 = outside_1;

#line 1894
        }
        else
        {

#line 1894
            _S476 = false;

#line 1894
        }

#line 1894
        bool _S477;

#line 1894
        if(_S476)
        {

#line 1894
            _S477 = sss_0 > 0.0010000000474974513f;

#line 1894
        }
        else
        {

#line 1894
            _S477 = false;

#line 1894
        }

#line 1894
        bool _S478;

#line 1894
        if(_S477)
        {

#line 1894
            _S478 = _S475 > 9.9999997473787516e-06f;

#line 1894
        }
        else
        {

#line 1894
            _S478 = false;

#line 1894
        }

#line 1894
        bool _S479;

#line 1894
        if(_S478)
        {

#line 1894
            _S479 = metallic_1 < 0.99900001287460327f;

#line 1894
        }
        else
        {

#line 1894
            _S479 = false;

#line 1894
        }

#line 1894
        bool useRwSss_0;

#line 1894
        if(_S479)
        {

#line 1894
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1894
        }
        else
        {

#line 1894
            useRwSss_0 = false;

#line 1894
        }

#line 1894
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1895
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1895
        }
        else
        {

#line 1895
            sssEff_0 = 0.0f;

#line 1895
        }

        thread float3 T_2;

#line 1897
        thread float3 B_2;

#line 1897
        float alphaX_1;

#line 1897
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_15 * float3(dot(n_15, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S480 = normalize(tg_4);

#line 1907
                    T_2 = _S480;
                    B_2 = cross(n_15, _S480);

#line 1905
                }
                else
                {

#line 1912
                    basis_0(n_15, &T_2, &B_2);

#line 1905
                }

#line 1902
            }
            else
            {

#line 1917
                basis_0(n_15, &T_2, &B_2);

#line 1902
            }

#line 1919
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S481 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S482 = mapDir_1.x;

#line 1929
                    float _S483 = mapDir_1.y;

#line 1929
                    qLobe_0 = float2(cs_1 * _S482 - sn_0 * _S483, sn_0 * _S482 + cs_1 * _S483);

#line 1926
                }
                else
                {

#line 1926
                    qLobe_0 = _S481;

#line 1926
                }

#line 1926
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 1922
            }
            else
            {

#line 1922
                qLobe_0 = _S481;

#line 1922
                alphaX_1 = aniso_0;

#line 1922
            }

#line 1933
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_15, tRot_0);

#line 1935
            alphaX_1 = max(mix(_S474, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1900
        }
        else
        {

#line 1941
            basis_0(n_15, &T_2, &B_2);

#line 1941
            alphaX_1 = _S474;

#line 1900
        }

#line 1943
        float _S484 = max(dot(wo_2, n_15), 9.9999997473787516e-05f);

#line 1943
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S484);
        float fSel_1 = fresnelDielectric_0(_S484, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S474;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S474;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S474 * _S474));

#line 1955
        bool _S485;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1956
            _S485 = transmission_2 < 1.0f;

#line 1956
        }
        else
        {

#line 1956
            _S485 = false;

#line 1956
        }

#line 1956
        float _S486;
        if(_S485)
        {

#line 1957
            float _S487 = ggxAlbedo_0(_S484, alphaEff_0, kernelContext_49);

#line 1957
            _S486 = fSel_1 * _S487;

#line 1957
        }
        else
        {

#line 1957
            _S486 = fSel_1;

#line 1957
        }

#line 1956
        (&surf_3)->fSelEval_0 = _S486;

#line 1961
        (&surf_3)->tComp_0 = 1.0f;

#line 1961
        bool _S488;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1962
            _S488 = transmission_2 > 0.0f;

#line 1962
        }
        else
        {

#line 1962
            _S488 = false;

#line 1962
        }

#line 1962
        bool _S489;

#line 1962
        if(_S488)
        {

#line 1962
            _S489 = rough_1 > 0.0f;

#line 1962
        }
        else
        {

#line 1962
            _S489 = false;

#line 1962
        }

#line 1962
        if(_S489)
        {

#line 1962
            float _S490 = dielectricAlbedo_0(_S484, rough_1, wB_0, outside_1, kernelContext_49);
            (&surf_3)->tComp_0 = 1.0f / max(_S490, 0.10000000149011612f);

#line 1962
        }

#line 1962
        float _S491;


        if(outside_1)
        {

#line 1965
            _S491 = kernelContext_49->materials_0[mi_2 + 15U];

#line 1965
        }
        else
        {

#line 1965
            _S491 = 0.0f;

#line 1965
        }

#line 1965
        (&surf_3)->coat_0 = _S491;
        uint _S492 = mi_2 + 16U;

#line 1966
        (&surf_3)->coatAlpha_0 = max(kernelContext_49->materials_0[_S492] * kernelContext_49->materials_0[_S492], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S484, 1.5f);
        (&surf_3)->coatP_0 = _S491 * coatF_0;

#line 1968
        bool _S493;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1969
            _S493 = ((&surf_3)->coat_0) > 0.0f;

#line 1969
        }
        else
        {

#line 1969
            _S493 = false;

#line 1969
        }

#line 1969
        float _S494;
        if(_S493)
        {

#line 1970
            float _S495 = ggxAlbedo_0(_S484, (&surf_3)->coatAlpha_0, kernelContext_49);

#line 1970
            _S494 = (&surf_3)->coatP_0 * _S495;

#line 1970
        }
        else
        {

#line 1970
            _S494 = (&surf_3)->coatP_0;

#line 1970
        }

#line 1969
        (&surf_3)->coatAtten_0 = _S494;

#line 1969
        float3 _S496;


        if(outside_1)
        {

#line 1972
            _S496 = float3(kernelContext_49->materials_0[mi_2 + 18U], kernelContext_49->materials_0[mi_2 + 19U], kernelContext_49->materials_0[mi_2 + 20U]);

#line 1972
        }
        else
        {

#line 1972
            _S496 = _S438;

#line 1972
        }

#line 1972
        (&surf_3)->sheenColor_0 = _S496;
        float _S497 = max(_S496.x, max(_S496.y, _S496.z));
        float _S498 = max(kernelContext_49->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S498 * _S498;

#line 1975
        float _S499;
        if(_S497 > 0.0f)
        {

#line 1976
            float _S500 = sheenAlbedo_0(_S484, _S498, kernelContext_49);

#line 1976
            _S499 = _S497 * _S500;

#line 1976
        }
        else
        {

#line 1976
            _S499 = 0.0f;

#line 1976
        }

#line 1976
        (&surf_3)->sheenP_0 = _S499;

#line 1976
        bool _S501;

#line 1983
        if(sssCompiled_0)
        {

#line 1983
            _S501 = sssEff_0 > 0.0f;

#line 1983
        }
        else
        {

#line 1983
            _S501 = false;

#line 1983
        }

#line 1983
        float metallic_2;

#line 1983
        float transmission_3;

#line 1983
        float diffSurfaceShare_0;

#line 1983
        float neeSurfaceScale_0;

#line 1983
        float fSel_2;

#line 1983
        float pSssBranch_0;

#line 1983
        float3 p_14;

#line 1983
        float3 n_16;

#line 1983
        float3 woL_8;

#line 1983
        float3 ng_2;

#line 1983
        float3 hit_2;

#line 1983
        float3 thr_4;

#line 1983
        float3 albedo_4;

#line 1983
        if(_S501)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S502 = Rng_next_0(&rng_6);

#line 1987
            if(_S502 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 1989
                thread float3 ngExit_1;

#line 1989
                thread float3 nExit_1;

#line 1989
                thread float3 rwThr_1;

#line 1989
                bool _S503 = randomWalkSss_0(_S383, hit_1, envCol_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_49);
                if(!_S503)
                {

#line 1990
                    alive_0 = false;

#line 1990
                    thr_1 = thr_2;
                    break;
                }


                float3 _S504 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S505 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2003
                (&surf_3)->albedo_1 = _S436;
                (&surf_3)->metallic_0 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S438;

#line 2012
                metallic_2 = 0.0f;

#line 2012
                transmission_3 = 0.0f;

#line 2012
                p_14 = _S504;

#line 2012
                n_16 = nExit_1;

#line 2012
                woL_8 = _S505;

#line 2012
                diffSurfaceShare_0 = 1.0f;

#line 2012
                neeSurfaceScale_0 = 1.0f;

#line 2012
                ng_2 = ngExit_1;

#line 2012
                hit_2 = pExit_1;

#line 2012
                fSel_2 = 0.0f;

#line 2012
                pSssBranch_0 = 0.0f;

#line 2012
                thr_4 = thr_5;

#line 2012
                albedo_4 = _S436;

#line 1987
            }
            else
            {

#line 2017
                float _S506 = 1.0f - sssEff_0;
                float _S507 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2018
                metallic_2 = metallic_1;

#line 2018
                transmission_3 = transmission_2;

#line 2018
                p_14 = p_13;

#line 2018
                n_16 = n_15;

#line 2018
                woL_8 = woL_7;

#line 2018
                diffSurfaceShare_0 = _S506;

#line 2018
                neeSurfaceScale_0 = _S507;

#line 2018
                ng_2 = envCol_0;

#line 2018
                hit_2 = hit_1;

#line 2018
                fSel_2 = fSel_1;

#line 2018
                pSssBranch_0 = pSssBranch_1;

#line 2018
                thr_4 = thr_2;

#line 2018
                albedo_4 = albedo_2;

#line 1987
            }

#line 1983
        }
        else
        {

#line 1983
            metallic_2 = metallic_1;

#line 1983
            transmission_3 = transmission_2;

#line 1983
            p_14 = p_13;

#line 1983
            n_16 = n_15;

#line 1983
            woL_8 = woL_7;

#line 1983
            diffSurfaceShare_0 = 1.0f;

#line 1983
            neeSurfaceScale_0 = 1.0f;

#line 1983
            ng_2 = envCol_0;

#line 1983
            hit_2 = hit_1;

#line 1983
            fSel_2 = fSel_1;

#line 1983
            pSssBranch_0 = 0.0f;

#line 1983
            thr_4 = thr_2;

#line 1983
            albedo_4 = albedo_2;

#line 1983
        }

#line 1983
        bool _S508;

#line 2024
        if(nrcCompiled_0)
        {

#line 2024
            _S508 = kernelContext_49->params_0[int(44)] != 0U;

#line 2024
        }
        else
        {

#line 2024
            _S508 = false;

#line 2024
        }

#line 2024
        bool _S509;

#line 2024
        if(_S508)
        {

#line 2024
            _S509 = _S420;

#line 2024
        }
        else
        {

#line 2024
            _S509 = false;

#line 2024
        }

#line 2024
        bool _S510;

#line 2024
        if(_S509)
        {

#line 2024
            _S510 = cls_5 == 0U;

#line 2024
        }
        else
        {

#line 2024
            _S510 = false;

#line 2024
        }

#line 2024
        bool _S511;

#line 2024
        if(_S510)
        {

#line 2024
            _S511 = !st_2->gi_0;

#line 2024
        }
        else
        {

#line 2024
            _S511 = false;

#line 2024
        }

#line 2024
        bool _S512;

#line 2024
        if(_S511)
        {

#line 2024
            bool _S513 = nrcFallback_0(pixel_9, kernelContext_49);

#line 2024
            _S512 = !_S513;

#line 2024
        }
        else
        {

#line 2024
            _S512 = false;

#line 2024
        }

#line 2024
        bool _S514;
        if(_S512)
        {

#line 2025
            _S514 = metallic_2 == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S514 = false;

#line 2025
        }

#line 2025
        bool _S515;

#line 2025
        if(_S514)
        {

#line 2025
            _S515 = transmission_3 == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S515 = false;

#line 2025
        }

#line 2025
        bool _S516;

#line 2025
        if(_S515)
        {

#line 2025
            _S516 = ((&surf_3)->coat_0) == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S516 = false;

#line 2025
        }

#line 2025
        bool _S517;

#line 2025
        if(_S516)
        {

#line 2025
            _S517 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2025
        }
        else
        {

#line 2025
            _S517 = false;

#line 2025
        }

#line 2025
        bool nrcCut_0;

#line 2025
        if(_S517)
        {

#line 2025
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2025
        }
        else
        {

#line 2025
            nrcCut_0 = false;

#line 2025
        }

#line 2025
        k_6 = 0U;



        for(;;)
        {

#line 2029
            if(k_6 < _S378)
            {
            }
            else
            {

#line 2029
                break;
            }
            uint o_6 = k_6 * 16U;
            float3 col_0 = float3((as_type<float>((kernelContext_49->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[o_6 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_49->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 7U]))));

            bool virt_0 = kernelContext_49->lights_0[o_6] == 3U;
            if(virt_0)
            {

#line 2036
                if(alive_0)
                {

#line 2036
                    _S368 = _S385;

#line 2036
                }
                else
                {

#line 2036
                    _S368 = false;

#line 2036
                }

#line 2036
                _S368 = !_S368;

#line 2036
            }
            else
            {

#line 2036
                _S368 = false;

#line 2036
            }

#line 2036
            if(_S368)
            {

#line 2037
                k_6 = k_6 + 1U;

#line 2029
                continue;
            }

#line 2039
            uint _S518 = kernelContext_49->lights_0[o_6 + 14U];

#line 2039
            uint _S519 = recvMask_0(_S383, kernelContext_49);

#line 2039
            if((_S518 & _S519) == 0U)
            {

#line 2040
                k_6 = k_6 + 1U;

#line 2029
                continue;
            }

#line 2044
            if(kernelContext_49->lights_0[o_6] == 1U)
            {

#line 2044
                _S369 = true;

#line 2044
            }
            else
            {

#line 2044
                _S369 = virt_0;

#line 2044
            }

#line 2044
            if(_S369)
            {

#line 2044
                wi_6 = - normalize(vec_0);

#line 2044
                dist_4 = 1.00000001504746622e+30f;

#line 2044
                li_0 = col_0;

#line 2044
            }
            else
            {

#line 2052
                float3 toL_1 = vec_0 - p_14;
                float d2_1 = dot(toL_1, toL_1);
                float dist_5 = sqrt(d2_1);
                float3 wi_7 = toL_1 / float3(dist_5) ;
                float3 li_1 = col_0 / float3(d2_1) ;
                uint _S520 = o_6 + 15U;

#line 2057
                if(kernelContext_49->lights_0[_S520] != 0U)
                {

#line 2057
                    float _S521 = iesFactor_0(kernelContext_49->lights_0[_S520] - 1U, - wi_7, kernelContext_49);

#line 2057
                    wi_6 = li_1 * float3(_S521) ;

#line 2057
                }
                else
                {

#line 2057
                    wi_6 = li_1;

#line 2057
                }

                if(kernelContext_49->lights_0[o_6] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_49->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 10U])))), - wi_7) * (as_type<float>((kernelContext_49->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_49->lights_0[o_6 + 12U]))));

#line 2062
                    li_0 = wi_6 * float3((att_0 * att_0)) ;

#line 2059
                }
                else
                {

#line 2059
                    li_0 = wi_6;

#line 2059
                }

#line 2059
                wi_6 = wi_7;

#line 2059
                dist_4 = dist_5;

#line 2044
            }

#line 2066
            float c_12 = dot(n_16, wi_6);
            if(c_12 > 0.0f)
            {

#line 2067
                bool _S522 = occluded_0(p_14, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_49);


                if(alive_0)
                {

#line 2070
                    track_0 = _S385;

#line 2070
                }
                else
                {

#line 2070
                    track_0 = false;

#line 2070
                }
                bool _S523 = !_S522;

#line 2071
                if(_S523)
                {

#line 2071
                    chooseEnv_0 = true;

#line 2071
                }
                else
                {

#line 2071
                    chooseEnv_0 = track_0;

#line 2071
                }

#line 2071
                if(chooseEnv_0)
                {
                    float3 _S524 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2073
                    thread Surface_0 _S525 = surf_3;

#line 2073
                    Lobes_0 _S526 = evalLobes_0(&_S525, woL_8, _S524, kernelContext_49);

#line 2073
                    thread Lobes_0 l_4 = _S526;
                    float3 _S527 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2074
                    (&l_4)->diffuse_0 = _S527;
                    float3 cd_1 = thr_4 * _S527 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S523)
                    {

#line 2077
                        _S370 = !virt_0;

#line 2077
                    }
                    else
                    {

#line 2077
                        _S370 = false;

#line 2077
                    }

#line 2077
                    if(_S370)
                    {

#line 2077
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_49);

#line 2077
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2081
                            vv_0 = 0.0f;

#line 2081
                        }
                        else
                        {

#line 2081
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2081
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S522)
                        {

#line 2083
                            us_0 = 0.0f;

#line 2083
                        }
                        else
                        {

#line 2083
                            us_0 = vv_0;

#line 2083
                        }

#line 2083
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S528 = kernelContext_49->lights_0[o_6 + 13U];

#line 2084
                        float3 _S529 = float3(c_12) ;

#line 2084
                        float3 _S530 = cd_1 / _S529;

#line 2084
                        float3 _S531 = cs_2 / _S529;

#line 2084
                        if(_S522)
                        {

#line 2084
                            _S372 = 0.0f;

#line 2084
                        }
                        else
                        {

#line 2084
                            _S372 = 1.0f;

#line 2084
                        }

#line 2084
                        if(_S522)
                        {

#line 2084
                            _S373 = 0.0f;

#line 2084
                        }
                        else
                        {

#line 2084
                            _S373 = c_12;

#line 2084
                        }

#line 2084
                        addSlot_0(pixel_9, _S528, _S530, _S531, wi_6, _S372, _S373, kernelContext_49);

#line 2079
                    }

#line 2071
                }

#line 2067
            }
            else
            {

#line 2088
                if(!virt_0)
                {

#line 2088
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2088
                }
                else
                {

#line 2088
                    chooseEnv_0 = false;

#line 2088
                }

#line 2088
                if(chooseEnv_0)
                {

#line 2088
                    _S370 = metallic_2 < 1.0f;

#line 2088
                }
                else
                {

#line 2088
                    _S370 = false;

#line 2088
                }

#line 2088
                if(_S370)
                {

#line 2088
                    _S371 = _S474 >= 0.0020000000949949026f;

#line 2088
                }
                else
                {

#line 2088
                    _S371 = false;

#line 2088
                }

#line 2088
                if(_S371)
                {

#line 2088
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2088
                }
                else
                {

#line 2088
                    suits_0 = false;

#line 2088
                }

#line 2088
                if(suits_0)
                {

#line 2088
                    bool _S532 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S398), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_49);


                    if(!_S532)
                    {
                        float3 _S533 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2093
                        thread Surface_0 _S534 = surf_3;

#line 2093
                        float3 _S535 = evalTransmissive_0(&_S534, woL_8, _S533);
                        float3 ct_0 = thr_4 * _S535 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S465))
                        {

#line 2096
                            if(_S385)
                            {

#line 2096
                                lobeCls_0 = 2U;

#line 2096
                            }
                            else
                            {

#line 2096
                                lobeCls_0 = cls_5;

#line 2096
                            }

#line 2096
                            Parts_add_0(&st_2->parts_0, depth_4, lobeCls_0, ct_0, kernelContext_49);

#line 2095
                        }

#line 2091
                    }

#line 2088
                }

#line 2067
            }

#line 2029
            k_6 = k_6 + 1U;

#line 2029
        }

#line 2104
        uint _S536 = _S383 + 1U;

#line 2104
        uint objMat_4 = packObjMat_0(_S536, kernelContext_49->instances_0[_S434] + 1U);

#line 2104
        float _S537 = pf_0(11U, kernelContext_49);

#line 2104
        float _S538 = pf_0(15U, kernelContext_49);

#line 2104
        float _S539 = pf_0(19U, kernelContext_49);
        float3 camOrg_0 = float3(_S537, _S538, _S539);

#line 2105
        float _S540 = pf_0(10U, kernelContext_49);

#line 2105
        float _S541 = pf_0(14U, kernelContext_49);

#line 2105
        float _S542 = pf_0(18U, kernelContext_49);

        float _S543 = max(dot(p_14 - camOrg_0, - float3(_S540, _S541, _S542)), 0.0f);
        if(restirCompiled_0)
        {

#line 2108
            _S368 = _S385;

#line 2108
        }
        else
        {

#line 2108
            _S368 = false;

#line 2108
        }

#line 2108
        if(_S368)
        {

#line 2108
            _S369 = kernelContext_49->params_0[int(36)] != 0U;

#line 2108
        }
        else
        {

#line 2108
            _S369 = false;

#line 2108
        }

#line 2108
        bool _S544;

#line 2108
        bool reDI_0;

#line 2108
        bool refracted_0;

#line 2108
        if(_S369)
        {

#line 2108
            float _S545 = pf_0(3U, kernelContext_49);

            if(_S545 == 0.0f)
            {

#line 2110
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2110
            }
            else
            {

#line 2110
                chooseEnv_0 = false;

#line 2110
            }

#line 2110
            if(chooseEnv_0)
            {

#line 2110
                _S370 = sssEff_0 <= 0.0099999997764825821f;

#line 2110
            }
            else
            {

#line 2110
                _S370 = false;

#line 2110
            }

#line 2110
            if(_S370)
            {

#line 2110
                _S371 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2110
            }
            else
            {

#line 2110
                _S371 = false;

#line 2110
            }
            if(_S371)
            {

#line 2111
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2111
                    suits_0 = true;

#line 2111
                }
                else
                {

#line 2111
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2111
                }

#line 2111
            }
            else
            {

#line 2111
                suits_0 = false;

#line 2111
            }
            if(suits_0)
            {

#line 2112
                _S544 = (kernelContext_49->params_0[int(36)] & 1U) != 0U;

#line 2112
            }
            else
            {

#line 2112
                _S544 = false;

#line 2112
            }

#line 2112
            if(_S544)
            {

#line 2112
                reDI_0 = emitterCount_0 > 0U;

#line 2112
            }
            else
            {

#line 2112
                reDI_0 = false;

#line 2112
            }

            if(suits_0)
            {

#line 2114
                track_0 = (kernelContext_49->params_0[int(36)] & 2U) != 0U;

#line 2114
            }
            else
            {

#line 2114
                track_0 = false;

#line 2114
            }

#line 2114
            if(track_0)
            {

#line 2114
                refracted_0 = !alive_0;

#line 2114
            }
            else
            {

#line 2114
                refracted_0 = false;

#line 2114
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = refracted_0;
            if(suits_0)
            {

#line 2117
                restirGbuffer_0(pixel_9, p_14, n_16, _S543, (&surf_3)->alpha_1, objMat_4, kernelContext_49);


                if(refracted_0)
                {

#line 2120
                    thread Surface_0 _S546 = surf_3;

#line 2120
                    restirGIPrepare_0(pixel_9, objMat_4, p_14, n_16, _S543, &_S546, T_2, B_2, woL_8, &rng_6, kernelContext_49);

#line 2120
                }

#line 2117
            }
            else
            {

#line 2117
                restirClear_0(pixel_9, kernelContext_49);

#line 2117
            }

#line 2108
        }
        else
        {

#line 2108
            reDI_0 = false;

#line 2108
        }

#line 2126
        if(reDI_0)
        {

#line 2126
            uint _S547 = recvMask_0(_S383, kernelContext_49);

#line 2126
            thread Surface_0 _S548 = surf_3;

#line 2126
            RestirPick_0 _S549 = restirDI_0(pixel_9, _S547, objMat_4, p_14, n_16, _S543, &_S548, T_2, B_2, woL_8, &rng_6, kernelContext_49);


            if(_S549.valid_0)
            {


                uint _S550 = _S549.e_1 - 1U;

#line 2133
                uint _S551 = recvMask_0(_S383, kernelContext_49);

#line 2131
                thread float3 wi_8;

#line 2131
                thread float3 g_4;
                thread float dist_6;

#line 2132
                thread float cosi_5;

#line 2132
                thread float plsa_5;

#line 2132
                bool _S552 = restirLight_0(_S550, _S551, _S549.x_6, p_14, n_16, &wi_8, &dist_6, &cosi_5, &g_4, &plsa_5, kernelContext_49);


                bool _S553 = !_S549.occ_0;

#line 2135
                if(_S553)
                {

#line 2135
                    chooseEnv_0 = true;

#line 2135
                }
                else
                {

#line 2135
                    chooseEnv_0 = alive_0;

#line 2135
                }

#line 2135
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2137
                    thread Surface_0 _S554 = surf_3;

#line 2137
                    float _S555 = restirMis_0(&_S554, woL_8, wiL_7, plsa_5);

#line 2137
                    thread Surface_0 _S556 = surf_3;

#line 2137
                    Lobes_0 _S557 = evalLobes_0(&_S556, woL_8, wiL_7, kernelContext_49);

#line 2137
                    float3 _S558 = float3((_S555 * _S549.W_0)) ;


                    float3 cd_2 = thr_4 * _S557.diffuse_0 * g_4 * _S558;
                    float3 cs_3 = thr_4 * _S557.specular_1 * g_4 * _S558;
                    if(_S553)
                    {

#line 2142
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_2 + cs_3, cd_2, cs_3, kernelContext_49);

#line 2142
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S549.occ_0)
                        {

#line 2148
                            dist_4 = 0.0f;

#line 2148
                        }
                        else
                        {

#line 2148
                            dist_4 = vv_1;

#line 2148
                        }

#line 2148
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S559 = cd_2 / float3(cosi_5) ;

#line 2149
                        float3 _S560 = cs_3 / float3(cosi_5) ;

#line 2149
                        float3 _S561 = wi_8;

#line 2149
                        if(_S549.occ_0)
                        {

#line 2149
                            vv_0 = 0.0f;

#line 2149
                        }
                        else
                        {

#line 2149
                            vv_0 = 1.0f;

#line 2149
                        }

#line 2149
                        if(_S549.occ_0)
                        {

#line 2149
                            us_0 = 0.0f;

#line 2149
                        }
                        else
                        {

#line 2149
                            us_0 = cosi_5;

#line 2149
                        }

#line 2149
                        addSlot_0(pixel_9, 3U, _S559, _S560, _S561, vv_0, us_0, kernelContext_49);

#line 2144
                    }

#line 2135
                }

#line 2129
            }

#line 2126
        }

#line 2156
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2157
            if(hasEnv_0)
            {

#line 2157
                dist_4 = 1.0f;

#line 2157
            }
            else
            {

#line 2157
                dist_4 = 0.0f;

#line 2157
            }

#line 2157
        }
        else
        {

#line 2157
            dist_4 = wDist_0;

#line 2157
        }
        if(hasEnv_0)
        {

#line 2158
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2158
        }
        else
        {

#line 2158
            chooseEnv_0 = false;

#line 2158
        }
        uint qmcPixelSeed_0 = pixel_9 ^ (kernelContext_49->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2160
            _S370 = !chooseEnv_0;

#line 2160
        }
        else
        {

#line 2160
            _S370 = false;

#line 2160
        }

#line 2160
        if(_S370)
        {

#line 2160
            _S371 = !reDI_0;

#line 2160
        }
        else
        {

#line 2160
            _S371 = false;

#line 2160
        }

#line 2160
        if(_S371)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_4 < 2U)
            {

#line 2164
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2164
            }
            else
            {

#line 2165
                float _S562 = Rng_next_0(&rng_6);

#line 2165
                float _S563 = Rng_next_0(&rng_6);

#line 2165
                qLobe_0 = float2(_S562, _S563);

#line 2164
            }


            float ub_1 = qLobe_0.y;

            uint e_3 = sampleAlias_0(kernelContext_49->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_9 = float3(kernelContext_49->emitters_0[e_3], kernelContext_49->emitters_0[e_3 + 1U], kernelContext_49->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_49->emitters_0[e_3 + 3U], kernelContext_49->emitters_0[e_3 + 4U], kernelContext_49->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_49->emitters_0[e_3 + 6U], kernelContext_49->emitters_0[e_3 + 7U], kernelContext_49->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(qLobe_0.x);

            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_14;
            float d2_2 = dot(toL_2, toL_2);
            float dist_7 = sqrt(d2_2);
            float3 wi_9 = toL_2 / float3(dist_7) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_9, c_13 - a_9)), wi_9));
            float cosi_6 = dot(n_16, wi_9);
            if(cosi_6 > 0.0f)
            {

#line 2181
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2181
            }
            else
            {

#line 2181
                suits_0 = false;

#line 2181
            }

#line 2181
            if(suits_0)
            {

#line 2181
                uint _S564 = (as_type<uint>((kernelContext_49->emitters_0[e_3 + 14U])));

#line 2181
                uint _S565 = recvMask_0(_S383, kernelContext_49);

#line 2181
                _S544 = (_S564 & _S565) != 0U;

#line 2181
            }
            else
            {

#line 2181
                _S544 = false;

#line 2181
            }

#line 2181
            if(_S544)
            {

#line 2181
                bool _S566 = occluded_0(p_14, wi_9, dist_7 * 0.99900001287460327f, kernelContext_49);


                if(alive_0)
                {

#line 2184
                    track_0 = _S385;

#line 2184
                }
                else
                {

#line 2184
                    track_0 = false;

#line 2184
                }
                bool _S567 = !_S566;

#line 2185
                if(_S567)
                {

#line 2185
                    refracted_0 = true;

#line 2185
                }
                else
                {

#line 2185
                    refracted_0 = track_0;

#line 2185
                }

#line 2185
                if(refracted_0)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_49->emitters_0[e_3 + 13U] * d2_2 / (kernelContext_49->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_6);

#line 2188
                    thread Surface_0 _S568 = surf_3;

#line 2188
                    float _S569 = reflectivePdf_0(&_S568, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2190
                        vv_0 = 1.0f;

#line 2190
                    }
                    else
                    {

#line 2190
                        float _S570 = pl_2 * pl_2;

#line 2190
                        vv_0 = _S570 / (_S570 + _S569 * _S569);

#line 2190
                    }
                    float3 le_2 = float3(kernelContext_49->emitters_0[e_3 + 9U], kernelContext_49->emitters_0[e_3 + 10U], kernelContext_49->emitters_0[e_3 + 11U]);

#line 2191
                    thread Surface_0 _S571 = surf_3;

#line 2191
                    Lobes_0 _S572 = evalLobes_0(&_S571, woL_8, wiL_8, kernelContext_49);
                    thread Lobes_0 l_5 = _S572;
                    float3 _S573 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2193
                    (&l_5)->diffuse_0 = _S573;

#line 2193
                    float3 _S574 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S573 * le_2 / _S574 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S574 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S567)
                    {

#line 2196
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_49);

#line 2196
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S566)
                        {

#line 2202
                            us_0 = 0.0f;

#line 2202
                        }
                        else
                        {

#line 2202
                            us_0 = vv_2;

#line 2202
                        }

#line 2202
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2202
                        float3 _S575 = float3(cosi_6) ;
                        float3 _S576 = cd_3 / _S575;

#line 2203
                        float3 _S577 = cs_4 / _S575;

#line 2203
                        if(_S566)
                        {

#line 2203
                            _S372 = 0.0f;

#line 2203
                        }
                        else
                        {

#line 2203
                            _S372 = 1.0f;

#line 2203
                        }

#line 2203
                        if(_S566)
                        {

#line 2203
                            _S373 = 0.0f;

#line 2203
                        }
                        else
                        {

#line 2203
                            _S373 = cosi_6;

#line 2203
                        }

#line 2203
                        addSlot_0(pixel_9, 3U, _S576, _S577, wi_9, _S372, _S373, kernelContext_49);

#line 2198
                    }

#line 2185
                }

#line 2181
            }

#line 2160
        }

#line 2209
        if(chooseEnv_0)
        {

            if(depth_4 < 2U)
            {

#line 2212
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2212
            }
            else
            {

#line 2213
                float _S578 = Rng_next_0(&rng_6);

#line 2213
                float _S579 = Rng_next_0(&rng_6);

#line 2213
                qLobe_0 = float2(_S578, _S579);

#line 2212
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2219
            float3 _S580 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_49);

            float cosi_7 = dot(n_16, _S580);
            if(pdfE_0 > 0.0f)
            {

#line 2222
                suits_0 = cosi_7 > 0.0f;

#line 2222
            }
            else
            {

#line 2222
                suits_0 = false;

#line 2222
            }

#line 2222
            if(suits_0)
            {

#line 2222
                bool _S581 = occluded_0(p_14, _S580, 1.00000001504746622e+30f, kernelContext_49);


                if(alive_0)
                {

#line 2225
                    track_0 = _S385;

#line 2225
                }
                else
                {

#line 2225
                    track_0 = false;

#line 2225
                }
                bool _S582 = !_S581;

#line 2226
                if(_S582)
                {

#line 2226
                    _S544 = true;

#line 2226
                }
                else
                {

#line 2226
                    _S544 = track_0;

#line 2226
                }

#line 2226
                if(_S544)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S580, T_2), dot(_S580, B_2), cosi_7);

#line 2229
                    thread Surface_0 _S583 = surf_3;

#line 2229
                    float _S584 = reflectivePdf_0(&_S583, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2231
                        vv_0 = 1.0f;

#line 2231
                    }
                    else
                    {

#line 2231
                        float _S585 = pl_3 * pl_3;

#line 2231
                        vv_0 = _S585 / (_S585 + _S584 * _S584);

#line 2231
                    }

#line 2231
                    thread Surface_0 _S586 = surf_3;

#line 2231
                    Lobes_0 _S587 = evalLobes_0(&_S586, woL_8, wiL_9, kernelContext_49);
                    thread Lobes_0 l_6 = _S587;
                    float3 _S588 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2233
                    (&l_6)->diffuse_0 = _S588;

#line 2233
                    float3 _S589 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S588 * leE_0 / _S589 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S589 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S582)
                    {

#line 2236
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_49);

#line 2236
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_5);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S581)
                        {

#line 2242
                            us_0 = 0.0f;

#line 2242
                        }
                        else
                        {

#line 2242
                            us_0 = vv_3;

#line 2242
                        }

#line 2242
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_49->params_0[int(41)] == 0U)
                        {

#line 2243
                            float3 _S590 = float3(cosi_7) ;
                            float3 _S591 = cd_4 / _S590;

#line 2244
                            float3 _S592 = cs_5 / _S590;

#line 2244
                            if(_S581)
                            {

#line 2244
                                _S372 = 0.0f;

#line 2244
                            }
                            else
                            {

#line 2244
                                _S372 = 1.0f;

#line 2244
                            }

#line 2244
                            if(_S581)
                            {

#line 2244
                                _S373 = 0.0f;

#line 2244
                            }
                            else
                            {

#line 2244
                                _S373 = cosi_7;

#line 2244
                            }

#line 2244
                            addSlot_0(pixel_9, 3U, _S591, _S592, _S580, _S372, _S373, kernelContext_49);

#line 2243
                        }

#line 2238
                    }

#line 2226
                }

#line 2222
            }

#line 2209
        }

#line 2250
        if(nrcCut_0)
        {

            float3 _S593 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 2253
            float3 _S594 = nrcQuery_0(p_14, n_16, kernelContext_49);

#line 2253
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S593 * _S594, kernelContext_49);

#line 2253
            alive_0 = false;

#line 2253
            thr_1 = thr_4;

            break;
        }



        bool _S595 = depth_4 < 2U;
        if(_S595)
        {

#line 2261
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 2261
        }
        else
        {

#line 2262
            float _S596 = Rng_next_0(&rng_6);

#line 2262
            float _S597 = Rng_next_0(&rng_6);

#line 2262
            qLobe_0 = float2(_S596, _S597);

#line 2261
        }

        float lobe_0 = qLobe_0.x;

#line 2263
        float2 qBsdf_0;

        if(_S595)
        {

#line 2265
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 2265
        }
        else
        {

#line 2266
            float _S598 = Rng_next_0(&rng_6);

#line 2266
            float _S599 = Rng_next_0(&rng_6);

#line 2266
            qBsdf_0 = float2(_S598, _S599);

#line 2265
        }

        float u1_4 = qBsdf_0.x;
        float u2_4 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2277
        if(sssCompiled_0)
        {

#line 2277
            suits_0 = pSssBranch_0 > 0.0f;

#line 2277
        }
        else
        {

#line 2277
            suits_0 = false;

#line 2277
        }

#line 2277
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S600 = pBase_0 * (1.0f - metallic_2);

#line 2285
            float pTrans_0 = _S600 * transmission_3;
            float pSpec_0 = _S600 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_9 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_0 = dot(woL_8, h_9);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_9 - woL_8;
                float _S601 = wiL_10.z;
                float3 _S602 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S601, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2294
                track_0 = _S601 > 0.0f;

#line 2294
                lobeCls_0 = 1U;

#line 2294
                refracted_0 = false;

#line 2294
                wi_6 = wiL_10;

#line 2294
                li_0 = _S602;

#line 2288
            }
            else
            {

#line 2296
                float _S603 = pCoat_0 + pSheen_0;

#line 2296
                if(uLobe_0 < _S603)
                {
                    float3 wiL_11 = cosineLocal_0(u1_4, u2_4);

                    float _S604 = wiL_11.z;

#line 2300
                    float3 _S605 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S604, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S604 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2300
                    track_0 = true;

#line 2300
                    lobeCls_0 = 1U;

#line 2300
                    refracted_0 = false;

#line 2300
                    wi_6 = wiL_11;

#line 2300
                    li_0 = _S605;

#line 2296
                }
                else
                {



                    float _S606 = _S603 + pMetal_0;

#line 2302
                    if(uLobe_0 < _S606)
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S474, u1_4, u2_4);
                        float woh_1 = dot(woL_8, h_10);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_10 - woL_8;
                        bool _S607 = (wiL_12.z) > 0.0f;
                        float3 _S608 = schlick_0(albedo_4, woh_1);

#line 2308
                        float _S609 = woL_8.z;

#line 2308
                        thread Surface_0 _S610 = surf_3;

#line 2308
                        float3 _S611 = multiscatterFactor_0(&_S610, _S609, kernelContext_49);

#line 2308
                        float3 _S612 = _S608 * _S611 * float3(G1Aniso_0(wiL_12, alphaX_1, _S474))  * float3(coatBaseScale_0) ;

#line 2308
                        track_0 = _S607;

#line 2308
                        lobeCls_0 = 1U;

#line 2308
                        refracted_0 = false;

#line 2308
                        wi_6 = wiL_12;

#line 2308
                        li_0 = _S612;

#line 2302
                    }
                    else
                    {

#line 2310
                        float _S613 = _S606 + pTrans_0;

#line 2310
                        if(uLobe_0 < _S613)
                        {
                            float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S474, u1_4, u2_4);
                            float woh_2 = dot(woL_8, h_11);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_11 - woL_8;

                                float3 _S614 = float3((G1Aniso_0(wiL_13, alphaX_1, _S474) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2318
                                track_0 = (wiL_13.z) > 0.0f;

#line 2318
                                lobeCls_0 = 1U;

#line 2318
                                refracted_0 = false;

#line 2318
                                wi_6 = wiL_13;

#line 2318
                                li_0 = _S614;

#line 2314
                            }
                            else
                            {

#line 2322
                                float r_8 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_8 * r_8 * (1.0f - woh_2 * woh_2);

#line 2323
                                float3 _S615 = float3(r_8) ;
                                float3 wiL_14 = - woL_8 * _S615 + float3((r_8 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_11;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2325
                                    _S544 = k_7 > 0.0f;

#line 2325
                                }
                                else
                                {

#line 2325
                                    _S544 = false;

#line 2325
                                }


                                float3 _S616 = albedo_4 * float3(G1Aniso_0(wiL_14, alphaX_1, _S474))  * _S615 * _S615 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2328
                                track_0 = _S544;

#line 2328
                                lobeCls_0 = 2U;

#line 2328
                                refracted_0 = true;

#line 2328
                                wi_6 = wiL_14;

#line 2328
                                li_0 = _S616;

#line 2314
                            }

#line 2310
                        }
                        else
                        {

#line 2331
                            if(uLobe_0 < (_S613 + pSpec_0))
                            {
                                float3 h_12 = sampleVndfAniso_0(woL_8, alphaX_1, _S474, u1_4, u2_4);
                                float woh_3 = dot(woL_8, h_12);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_12 - woL_8;

                                float3 _S617 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S474) * coatBaseScale_0)) ;

#line 2337
                                track_0 = (wiL_15.z) > 0.0f;

#line 2337
                                lobeCls_0 = 1U;

#line 2337
                                wi_6 = wiL_15;

#line 2337
                                li_0 = _S617;

#line 2331
                            }
                            else
                            {

#line 2341
                                float3 _S618 = cosineLocal_0(u1_4, u2_4);
                                float3 _S619 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2342
                                track_0 = true;

#line 2342
                                lobeCls_0 = 0U;

#line 2342
                                wi_6 = _S618;

#line 2342
                                li_0 = _S619;

#line 2331
                            }

#line 2331
                            refracted_0 = false;

#line 2310
                        }

#line 2302
                    }

#line 2296
                }

#line 2288
            }

#line 2277
        }
        else
        {

#line 2348
            if(_S595)
            {

#line 2348
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2348
                    _S544 = true;

#line 2348
                }
                else
                {

#line 2348
                    _S544 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2348
                }

#line 2348
            }
            else
            {

#line 2348
                _S544 = false;

#line 2348
            }

#line 2348
            float2 qLayer_0;
            if(_S544)
            {

#line 2349
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

#line 2349
            }
            else
            {

#line 2349
                qLayer_0 = float2(1.0f, 1.0f);

#line 2349
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2351
                if(_S595)
                {

#line 2351
                    vv_0 = qLayer_0.x;

#line 2351
                }
                else
                {

#line 2351
                    float _S620 = Rng_next_0(&rng_6);

#line 2351
                    vv_0 = _S620;

#line 2351
                }

#line 2351
            }
            else
            {

#line 2351
                vv_0 = 1.0f;

#line 2351
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2352
                if(_S595)
                {

#line 2352
                    us_0 = qLayer_0.y;

#line 2352
                }
                else
                {

#line 2352
                    float _S621 = Rng_next_0(&rng_6);

#line 2352
                    us_0 = _S621;

#line 2352
                }

#line 2352
            }
            else
            {

#line 2352
                us_0 = 1.0f;

#line 2352
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_4, u2_4);
                float woh_4 = dot(woL_8, h_13);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_13 - woL_8;
                float _S622 = wiL_16.z;
                float3 _S623 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S622, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2359
                track_0 = _S622 > 0.0f;

#line 2359
                lobeCls_0 = 1U;

#line 2359
                refracted_0 = false;

#line 2359
                wi_6 = wiL_16;

#line 2359
                li_0 = _S623;

#line 2353
            }
            else
            {

#line 2361
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_4, u2_4);

                    float _S624 = wiL_17.z;

#line 2366
                    float3 _S625 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S624, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S624 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2366
                    track_0 = true;

#line 2366
                    lobeCls_0 = 1U;

#line 2366
                    refracted_0 = false;

#line 2366
                    wi_6 = wiL_17;

#line 2366
                    li_0 = _S625;

#line 2361
                }
                else
                {

#line 2368
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S474, u1_4, u2_4);
                        float woh_5 = dot(woL_8, h_14);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_14 - woL_8;
                        bool _S626 = (wiL_18.z) > 0.0f;
                        float3 _S627 = schlick_0(albedo_4, woh_5);

#line 2374
                        float _S628 = woL_8.z;

#line 2374
                        thread Surface_0 _S629 = surf_3;

#line 2374
                        float3 _S630 = multiscatterFactor_0(&_S629, _S628, kernelContext_49);

#line 2374
                        float3 _S631 = _S627 * _S630 * float3(G1Aniso_0(wiL_18, alphaX_1, _S474))  * float3(coatBaseScale_0) ;

#line 2374
                        track_0 = _S626;

#line 2374
                        lobeCls_0 = 1U;

#line 2374
                        refracted_0 = false;

#line 2374
                        wi_6 = wiL_18;

#line 2374
                        li_0 = _S631;

#line 2368
                    }
                    else
                    {

#line 2376
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S474, u1_4, u2_4);
                            float woh_6 = dot(woL_8, h_15);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_15 - woL_8;

                                float3 _S632 = float3((G1Aniso_0(wiL_19, alphaX_1, _S474) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2384
                                track_0 = (wiL_19.z) > 0.0f;

#line 2384
                                lobeCls_0 = 1U;

#line 2384
                                refracted_0 = false;

#line 2384
                                wi_6 = wiL_19;

#line 2384
                                li_0 = _S632;

#line 2380
                            }
                            else
                            {

#line 2388
                                float r_9 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_9 * r_9 * (1.0f - woh_6 * woh_6);

#line 2389
                                float3 _S633 = float3(r_9) ;
                                float3 wiL_20 = - woL_8 * _S633 + float3((r_9 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_15;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2391
                                    track_0 = k_8 > 0.0f;

#line 2391
                                }
                                else
                                {

#line 2391
                                    track_0 = false;

#line 2391
                                }



                                float3 _S634 = albedo_4 * float3(G1Aniso_0(wiL_20, alphaX_1, _S474))  * _S633 * _S633 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2395
                                lobeCls_0 = 2U;

#line 2395
                                refracted_0 = true;

#line 2395
                                wi_6 = wiL_20;

#line 2395
                                li_0 = _S634;

#line 2380
                            }

#line 2376
                        }
                        else
                        {

#line 2398
                            if(u3_1 < fSel_2)
                            {
                                float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S474, u1_4, u2_4);
                                float woh_7 = dot(woL_8, h_16);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_16 - woL_8;

                                float3 _S635 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S474) * coatBaseScale_0)) ;

#line 2404
                                track_0 = (wiL_21.z) > 0.0f;

#line 2404
                                lobeCls_0 = 1U;

#line 2404
                                wi_6 = wiL_21;

#line 2404
                                li_0 = _S635;

#line 2398
                            }
                            else
                            {

#line 2408
                                float3 _S636 = cosineLocal_0(u1_4, u2_4);
                                float3 _S637 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2409
                                track_0 = true;

#line 2409
                                lobeCls_0 = 0U;

#line 2409
                                wi_6 = _S636;

#line 2409
                                li_0 = _S637;

#line 2398
                            }

#line 2398
                            refracted_0 = false;

#line 2376
                        }

#line 2368
                    }

#line 2361
                }

#line 2353
            }

#line 2277
        }

#line 2413
        if(!track_0)
        {

#line 2413
            alive_0 = false;

#line 2413
            thr_1 = thr_4;
            break;
        }

#line 2414
        uint cls_6;
        if(_S385)
        {

#line 2415
            cls_6 = lobeCls_0;

#line 2415
        }
        else
        {

#line 2415
            cls_6 = cls_5;

#line 2415
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 2418
            vv_0 = 0.0f;

#line 2418
        }
        else
        {

#line 2418
            thread Surface_0 _S638 = surf_3;

#line 2418
            float _S639 = reflectivePdf_0(&_S638, woL_8, wi_6);

#line 2418
            vv_0 = _S639;

#line 2418
        }

#line 2418
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S536;

        float3 dir_5 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_16);

        float side_0 = dot(dir_5, ng_2);
        if(refracted_0)
        {

#line 2424
            _S544 = side_0 >= 0.0f;

#line 2424
        }
        else
        {

#line 2424
            _S544 = side_0 <= 0.0f;

#line 2424
        }

#line 2424
        if(_S544)
        {

#line 2424
            dir_4 = dir_5;

#line 2424
            cls_5 = cls_6;

#line 2424
            alive_0 = false;

#line 2424
            thr_1 = thr_4;
            break;
        }

#line 2425
        float3 _S640;
        if(side_0 > 0.0f)
        {

#line 2426
            _S640 = p_14;

#line 2426
        }
        else
        {

#line 2426
            _S640 = offsetRayT_0(hit_2, - ng_2, _S398);

#line 2426
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_49->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S641 = Rng_next_0(&rng_6);

#line 2432
            if(_S641 > pr_1)
            {

#line 2432
                org_4 = _S640;

#line 2432
                dir_4 = dir_5;

#line 2432
                cls_5 = cls_6;

#line 2432
                alive_0 = false;

#line 2432
                thr_1 = thr_6;
                break;
            }

#line 2433
            thr_1 = thr_6 / float3(pr_1) ;

#line 2429
        }
        else
        {

#line 2429
            thr_1 = thr_6;

#line 2429
        }

#line 1599
        uint _S642 = once_0 + 1U;

#line 1599
        cls_5 = cls_6;

#line 1599
        dir_4 = dir_5;

#line 1599
        org_4 = _S640;

#line 1599
        chan_2 = chan_1;

#line 1599
        once_0 = _S642;

#line 1599
    }

#line 2437
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_4;
    st_2->dir_0 = dir_4;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 2443
        _S367 = st_2->gi_0;

#line 2443
    }
    else
    {

#line 2443
        _S367 = false;

#line 2443
    }

#line 2443
    if(_S367)
    {

        uint so_2 = restirScratch_0(pixel_9);

#line 2446
        k_6 = 0U;
        for(;;)
        {

#line 2447
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2447
                break;
            }
            *(kernelContext_49->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_49->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2447
            k_6 = k_6 + 1U;

#line 2447
        }

#line 2452
        *(kernelContext_49->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2443
    }

#line 2454
    return alive_0;
}


#line 2480
float3 giFinish_0(float3 pathTotal_0, uint pixel_10, KernelContext_0 thread* kernelContext_50)
{
    uint co_3 = restirBase_0(pixel_10, kernelContext_50->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_10);
    float wsum_5 = *(kernelContext_50->restir_0+so_3);
    float m_1 = *(kernelContext_50->restir_0+(so_3 + 1U)) + 1.0f;
    float _S643 = *(kernelContext_50->restir_0+(so_3 + 2U));
    float3 _S644 = float3(*(kernelContext_50->restir_0+(so_3 + 3U)), *(kernelContext_50->restir_0+(so_3 + 4U)), *(kernelContext_50->restir_0+(so_3 + 5U)));
    float3 _S645 = float3(*(kernelContext_50->restir_0+(so_3 + 6U)), *(kernelContext_50->restir_0+(so_3 + 7U)), *(kernelContext_50->restir_0+(so_3 + 8U)));
    float3 _S646 = float3(*(kernelContext_50->restir_0+(so_3 + 9U)), *(kernelContext_50->restir_0+(so_3 + 10U)), *(kernelContext_50->restir_0+(so_3 + 11U)));
    float3 _S647 = float3(*(kernelContext_50->restir_0+(so_3 + 12U)), *(kernelContext_50->restir_0+(so_3 + 13U)), *(kernelContext_50->restir_0+(so_3 + 14U)));
    float _S648 = *(kernelContext_50->restir_0+(so_3 + 15U));

#line 2491
    float _S649 = *(kernelContext_50->restir_0+(so_3 + 16U));

#line 2491
    float _S650 = *(kernelContext_50->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_50->restir_0+(so_3 + 18U)), *(kernelContext_50->restir_0+(so_3 + 19U)), *(kernelContext_50->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_50->restir_0+(so_3 + 21U));

#line 2493
    bool own_0;
    if((as_type<uint>((*(kernelContext_50->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2494
        own_0 = qPrev_1 > 0.0f;

#line 2494
    }
    else
    {

#line 2494
        own_0 = false;

#line 2494
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2495
    float pSel_2;

#line 2495
    float wsum_6;

#line 2495
    float W_1;

#line 2495
    float3 lSel_2;

#line 2495
    float3 cSel_2;

#line 2495
    float3 xSel_2;

#line 2495
    float3 nSel_2;

#line 2495
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_10;
            (&r_10)->state_0 = pcg_0(pixel_10 ^ (pcg_0(kernelContext_50->params_0[int(6)] * 2246822507U + 4660U + kernelContext_50->params_0[int(43)] * 1759714724U)));
            float _S651 = Rng_next_0(&r_10);

#line 2507
            if((_S651 * wsum_7) < wOwn_0)
            {


                float3 _S652 = float3(*(kernelContext_50->restir_0+(co_3 + 16U)), *(kernelContext_50->restir_0+(co_3 + 17U)), *(kernelContext_50->restir_0+(co_3 + 18U)));
                float3 _S653 = float3(*(kernelContext_50->restir_0+(co_3 + 19U)), *(kernelContext_50->restir_0+(co_3 + 20U)), *(kernelContext_50->restir_0+(co_3 + 21U)));
                if(_S648 > 9.9999997473787516e-05f)
                {

#line 2513
                    pSel_2 = giTotal_0.x / _S648;

#line 2513
                }
                else
                {

#line 2513
                    pSel_2 = 0.0f;

#line 2513
                }

#line 2513
                if(_S649 > 9.9999997473787516e-05f)
                {

#line 2513
                    wsum_6 = giTotal_0.y / _S649;

#line 2513
                }
                else
                {

#line 2513
                    wsum_6 = 0.0f;

#line 2513
                }

#line 2513
                if(_S650 > 9.9999997473787516e-05f)
                {

#line 2513
                    W_1 = giTotal_0.z / _S650;

#line 2513
                }
                else
                {

#line 2513
                    W_1 = 0.0f;

#line 2513
                }

#line 2513
                float3 _S654 = float3(pSel_2, wsum_6, W_1);

#line 2513
                pSel_2 = pOwn_0;

#line 2513
                lSel_2 = _S654;

#line 2513
                cSel_2 = cOwn_0;

#line 2513
                xSel_2 = _S652;

#line 2513
                nSel_2 = _S653;

#line 2507
            }
            else
            {

#line 2507
                pSel_2 = _S643;

#line 2507
                lSel_2 = _S647;

#line 2507
                cSel_2 = _S644;

#line 2507
                xSel_2 = _S645;

#line 2507
                nSel_2 = _S646;

#line 2507
            }

#line 2507
            wsum_6 = wsum_7;

#line 2501
        }
        else
        {

#line 2501
            pSel_2 = _S643;

#line 2501
            lSel_2 = _S647;

#line 2501
            cSel_2 = _S644;

#line 2501
            xSel_2 = _S645;

#line 2501
            nSel_2 = _S646;

#line 2501
            wsum_6 = wsum_5;

#line 2501
        }

#line 2501
        result_0 = d0_0;

#line 2497
    }
    else
    {

#line 2518
        float3 result_1 = d0_0 + giTotal_0;

#line 2518
        pSel_2 = _S643;

#line 2518
        lSel_2 = _S647;

#line 2518
        cSel_2 = _S644;

#line 2518
        xSel_2 = _S645;

#line 2518
        nSel_2 = _S646;

#line 2518
        wsum_6 = wsum_5;

#line 2518
        result_0 = result_1;

#line 2497
    }

#line 2523
    if(pSel_2 > 0.0f)
    {

#line 2523
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2523
    }
    else
    {

#line 2523
        W_1 = 0.0f;

#line 2523
    }
    if(!isfinite(W_1))
    {

#line 2524
        own_0 = true;

#line 2524
    }
    else
    {

#line 2524
        own_0 = W_1 < 0.0f;

#line 2524
    }

#line 2524
    if(own_0)
    {

#line 2524
        own_0 = true;

#line 2524
    }
    else
    {

#line 2524
        own_0 = any(isnan(lSel_2));

#line 2524
    }

#line 2524
    if(own_0)
    {

#line 2524
        own_0 = true;

#line 2524
    }
    else
    {

#line 2524
        own_0 = any(isinf(lSel_2));

#line 2524
    }

#line 2524
    if(own_0)
    {


        float3 _S655 = float3(0.0f) ;

#line 2528
        W_1 = 0.0f;

#line 2528
        lSel_2 = _S655;

#line 2528
        pSel_2 = 0.0f;

#line 2524
    }

#line 2530
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2530
    uint k_9 = 0U;
    for(;;)
    {

#line 2531
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2531
            break;
        }
        *(kernelContext_50->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_50->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_50->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2531
        k_9 = k_9 + 1U;

#line 2531
    }

#line 2537
    *(kernelContext_50->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_50->restir_0+(co_3 + 26U)) = m_1;
    float device* _S656 = kernelContext_50->restir_0+(co_3 + 27U);

#line 2539
    if(pSel_2 > 0.0f)
    {

#line 2539
        k_9 = 1U;

#line 2539
    }
    else
    {

#line 2539
        k_9 = 0U;

#line 2539
    }

#line 2539
    *_S656 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_11, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_51)
{

#line 2545
    Parts_0 _S657 = st_3->parts_0;

#line 2545
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2548
        visLit_1 = st_3->visLit_0;

#line 2548
    }
    else
    {

#line 2548
        visLit_1 = 0.0f;

#line 2548
    }

#line 2548
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2549
        visTotal_1 = st_3->visTotal_0;

#line 2549
    }
    else
    {

#line 2549
        visTotal_1 = 0.0f;

#line 2549
    }

#line 2549
    float3 _S658 = (&st_3->parts_0)->total_0;

#line 2549
    bool _S659;

    if(restirCompiled_0)
    {

#line 2551
        _S659 = st_3->gi_0;

#line 2551
    }
    else
    {

#line 2551
        _S659 = false;

#line 2551
    }

#line 2551
    float3 radiance_0;

#line 2551
    if(_S659)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2556
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_11) + 22U)) = (as_type<float>((0U)));

#line 2555
        }

#line 2555
        float3 _S660 = giFinish_0(_S658, pixel_11, kernelContext_51);

#line 2555
        radiance_0 = _S660;

#line 2551
    }
    else
    {

#line 2551
        radiance_0 = _S658;

#line 2551
    }

#line 2559
    if(any(isnan(radiance_0)))
    {

#line 2559
        _S659 = true;

#line 2559
    }
    else
    {

#line 2559
        _S659 = any(isinf(radiance_0));

#line 2559
    }

#line 2559
    Parts_0 parts_1;

#line 2559
    if(_S659)
    {
        float3 _S661 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2562
            (&parts_1)->total_0 = _S661;

#line 2562
            (&parts_1)->directDiffuse_0 = _S661;

#line 2562
            (&parts_1)->indirectDiffuse_0 = _S661;

#line 2562
            (&parts_1)->specular_0 = _S661;

#line 2562
            (&parts_1)->transmission_0 = _S661;

#line 2562
            (&parts_1)->emission_0 = _S661;

#line 2562
            visLit_1 = 0.0f;

#line 2562
            visTotal_1 = 0.0f;

#line 2562
        }
        else
        {

#line 2562
            parts_1 = _S657;

#line 2562
        }

#line 2562
        radiance_0 = _S661;

#line 2559
    }
    else
    {

#line 2559
        parts_1 = _S657;

#line 2559
    }

#line 2570
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_51->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S662 = 3U * pixel_11;

#line 2574
        float device* _S663 = kernelContext_51->pixelStats_0+_S662;

#line 2574
        *_S663 = *_S663 + 1.0f;
        float device* _S664 = kernelContext_51->pixelStats_0+(_S662 + 1U);

#line 2575
        *_S664 = *_S664 + l_7;
        float device* _S665 = kernelContext_51->pixelStats_0+(_S662 + 2U);

#line 2576
        *_S665 = *_S665 + l_7 * l_7;

#line 2571
    }

#line 2579
    if(lightingCompiled_0)
    {

#line 2579
        _S659 = kernelContext_51->params_0[int(28)] != 0U;

#line 2579
    }
    else
    {

#line 2579
        _S659 = false;

#line 2579
    }

#line 2579
    if(_S659)
    {
        uint lo_1 = 65U * pixel_11;

#line 2547
        Parts_0 _S666 = parts_1;

#line 2582
        float3 _S667 = float3(0.0f) ;

#line 2582
        if(any((parts_1.directDiffuse_0) != _S667))
        {
            float device* _S668 = kernelContext_51->lighting_0+lo_1;

#line 2584
            *_S668 = *_S668 + _S666.directDiffuse_0.x;
            float device* _S669 = kernelContext_51->lighting_0+(lo_1 + 1U);

#line 2585
            *_S669 = *_S669 + _S666.directDiffuse_0.y;
            float device* _S670 = kernelContext_51->lighting_0+(lo_1 + 2U);

#line 2586
            *_S670 = *_S670 + _S666.directDiffuse_0.z;

#line 2582
        }

#line 2547
        Parts_0 _S671 = parts_1;

#line 2588
        if(any((parts_1.indirectDiffuse_0) != _S667))
        {
            float device* _S672 = kernelContext_51->lighting_0+(lo_1 + 3U);

#line 2590
            *_S672 = *_S672 + _S671.indirectDiffuse_0.x;
            float device* _S673 = kernelContext_51->lighting_0+(lo_1 + 4U);

#line 2591
            *_S673 = *_S673 + _S671.indirectDiffuse_0.y;
            float device* _S674 = kernelContext_51->lighting_0+(lo_1 + 5U);

#line 2592
            *_S674 = *_S674 + _S671.indirectDiffuse_0.z;

#line 2588
        }

#line 2547
        Parts_0 _S675 = parts_1;

#line 2594
        if(any((parts_1.specular_0) != _S667))
        {
            float device* _S676 = kernelContext_51->lighting_0+(lo_1 + 6U);

#line 2596
            *_S676 = *_S676 + _S675.specular_0.x;
            float device* _S677 = kernelContext_51->lighting_0+(lo_1 + 7U);

#line 2597
            *_S677 = *_S677 + _S675.specular_0.y;
            float device* _S678 = kernelContext_51->lighting_0+(lo_1 + 8U);

#line 2598
            *_S678 = *_S678 + _S675.specular_0.z;

#line 2594
        }

#line 2547
        Parts_0 _S679 = parts_1;

#line 2600
        if(any((parts_1.transmission_0) != _S667))
        {
            float device* _S680 = kernelContext_51->lighting_0+(lo_1 + 9U);

#line 2602
            *_S680 = *_S680 + _S679.transmission_0.x;
            float device* _S681 = kernelContext_51->lighting_0+(lo_1 + 10U);

#line 2603
            *_S681 = *_S681 + _S679.transmission_0.y;
            float device* _S682 = kernelContext_51->lighting_0+(lo_1 + 11U);

#line 2604
            *_S682 = *_S682 + _S679.transmission_0.z;

#line 2600
        }

#line 2547
        Parts_0 _S683 = parts_1;

#line 2606
        if(any((parts_1.emission_0) != _S667))
        {
            float device* _S684 = kernelContext_51->lighting_0+(lo_1 + 12U);

#line 2608
            *_S684 = *_S684 + _S683.emission_0.x;
            float device* _S685 = kernelContext_51->lighting_0+(lo_1 + 13U);

#line 2609
            *_S685 = *_S685 + _S683.emission_0.y;
            float device* _S686 = kernelContext_51->lighting_0+(lo_1 + 14U);

#line 2610
            *_S686 = *_S686 + _S683.emission_0.z;

#line 2606
        }

#line 2612
        if(visLit_1 != 0.0f)
        {

#line 2613
            float device* _S687 = kernelContext_51->lighting_0+(lo_1 + 15U);

#line 2613
            *_S687 = *_S687 + visLit_1;

#line 2612
        }

        if(visTotal_1 != 0.0f)
        {

#line 2615
            float device* _S688 = kernelContext_51->lighting_0+(lo_1 + 16U);

#line 2615
            *_S688 = *_S688 + visTotal_1;

#line 2614
        }

#line 2579
    }

#line 2617
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]])
{

#line 9
    thread KernelContext_0 kernelContext_52;

#line 9
    (&kernelContext_52)->params_0 = params_1;

#line 9
    (&kernelContext_52)->accum_0 = accum_1;

#line 9
    (&kernelContext_52)->pixelStats_0 = pixelStats_1;

#line 9
    (&kernelContext_52)->scene_0 = scene_1;

#line 9
    (&kernelContext_52)->restir_0 = restir_2;

#line 9
    (&kernelContext_52)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_52)->instances_0 = instances_1;

#line 9
    (&kernelContext_52)->indices_0 = indices_1;

#line 9
    (&kernelContext_52)->positions_0 = positions_1;

#line 9
    (&kernelContext_52)->materials_0 = materials_1;

#line 9
    (&kernelContext_52)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_52)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_52)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_52)->lights_0 = lights_1;

#line 9
    (&kernelContext_52)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_52)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_52)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_52)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_52)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_52)->envCond_0 = envCond_1;

    uint _S689 = tid_0.x;

#line 11
    bool ran_0;

#line 11
    if(_S689 >= params_1[int(0)])
    {

#line 11
        ran_0 = true;

#line 11
    }
    else
    {

#line 11
        ran_0 = (tid_0.y) >= ((&kernelContext_52)->params_0)[int(1)];

#line 11
    }

#line 11
    if(ran_0)
    {

#line 12
        return;
    }

#line 13
    uint _S690 = tid_0.y;

#line 13
    uint pixel_12 = _S690 * (&kernelContext_52)->params_0[int(0)] + _S689;
    uint o_7 = 3U * pixel_12;
    uint _S691 = o_7 + 1U;

#line 15
    uint _S692 = o_7 + 2U;

#line 15
    thread float3 accRad_1 = float3(*((&kernelContext_52)->accum_0+o_7), *((&kernelContext_52)->accum_0+_S691), *((&kernelContext_52)->accum_0+_S692));

#line 15
    ran_0 = false;

#line 15
    uint k_10 = 0U;

    for(;;)
    {

#line 17
        if(k_10 < ((&kernelContext_52)->params_0)[int(35)])
        {
        }
        else
        {

#line 17
            break;
        }

#line 17
        bool _S693;

        if((&kernelContext_52)->params_0[int(32)] != 0U)
        {

#line 19
            bool _S694 = pixelActive_0(pixel_12, &kernelContext_52);

#line 19
            _S693 = !_S694;

#line 19
        }
        else
        {

#line 19
            _S693 = false;

#line 19
        }

#line 19
        if(_S693)
        {

#line 20
            break;
        }

#line 21
        uint sampleIdx_2 = (&kernelContext_52)->params_0[int(6)] + k_10;

#line 21
        PathState_0 _S695 = generatePathFor_0(_S689, _S690, sampleIdx_2, &kernelContext_52);
        thread PathState_0 st_4 = _S695;

#line 22
        uint depth_5 = 0U;
        for(;;)
        {

#line 23
            if(depth_5 < ((&kernelContext_52)->params_0)[int(7)])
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
                Hit_0 _S696 = tracePrimary_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_52);

#line 25
                h_17 = _S696;

#line 25
            }
            else
            {

#line 25
                Hit_0 _S697 = traceBounce_0((&st_4)->org_0, (&st_4)->dir_0, (&st_4)->cls_0, &kernelContext_52);

#line 25
                h_17 = _S697;

#line 25
            }

#line 25
            thread Hit_0 _S698 = h_17;

#line 25
            bool _S699 = shadePath_0(&st_4, &_S698, depth_5, pixel_12, sampleIdx_2, &kernelContext_52);
            if(!_S699)
            {

#line 27
                break;
            }

#line 23
            depth_5 = depth_5 + 1U;

#line 23
        }

#line 23
        thread PathState_0 _S700 = st_4;

#line 23
        finishPathInto_0(&_S700, pixel_12, &accRad_1, &kernelContext_52);

#line 17
        uint _S701 = k_10 + 1U;

#line 17
        ran_0 = true;

#line 17
        k_10 = _S701;

#line 17
    }

#line 32
    if(ran_0)
    {
        *((&kernelContext_52)->accum_0+o_7) = accRad_1.x;
        *((&kernelContext_52)->accum_0+_S691) = accRad_1.y;
        *((&kernelContext_52)->accum_0+_S692) = accRad_1.z;

#line 32
    }

#line 38
    return;
}

