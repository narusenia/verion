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


#line 2508
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 2508
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 2511
        return true;
    }

#line 2512
    uint _S2 = 3U * p_0;

#line 2512
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 2512
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 2514
        return true;
    }

#line 2515
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 2517
    float _S5 = pf_0(33U, kernelContext_1);

#line 2517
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


#line 802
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

#line 811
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


#line 638
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 771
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


#line 822
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 826
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 827
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 827
    }
    else
    {

#line 827
        fullW_0 = w_1;

#line 827
    }

#line 827
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 828
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 828
    }
    else
    {

#line 828
        fullH_0 = h_0;

#line 828
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 834
    float _S10 = pf_0(2U, kernelContext_2);

#line 834
    float _S11 = pf_0(105U, kernelContext_2);

#line 834
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 836
        float _S12 = pf_0(105U, kernelContext_2);

#line 836
        pixelAspect_0 = _S12;

#line 836
    }
    else
    {

#line 836
        pixelAspect_0 = 1.0f;

#line 836
    }
    float _S13 = float(fullW_0);

#line 837
    float _S14 = float(fullH_0);

#line 837
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 838
    float _S16 = pf_0(39U, kernelContext_2);

#line 838
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 839
    float _S18 = pf_0(40U, kernelContext_2);

#line 839
    float v_1 = (_S17 + _S18) * _S10;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 840
    float3 lens_0;
    if(isOrtho_0)
    {

#line 841
        lens_0 = float3(u_0, v_1, 0.0f);

#line 841
    }
    else
    {

#line 841
        lens_0 = float3(0.0f) ;

#line 841
    }

#line 841
    float _S19 = pf_0(3U, kernelContext_2);

#line 841
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 847
        float _S21 = pf_0(104U, kernelContext_2);

#line 847
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 848
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 852
            lens_0 = lens_1;

#line 852
            dc_0 = _S23;

#line 848
        }
        else
        {

#line 856
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 856
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 858
            lens_0 = lens_2;

#line 858
            dc_0 = _S26;

#line 848
        }

#line 844
    }
    else
    {

#line 863
        if(isOrtho_0)
        {

#line 863
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 863
        }
        else
        {

#line 863
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 863
        }

#line 844
    }

#line 865
    thread PathState_0 s_1;

#line 865
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 869
        float st_0 = _S28 * _S27;

#line 869
        float _S29 = pf_0(9U, kernelContext_2);

#line 869
        float _S30 = pf_0(13U, kernelContext_2);

#line 869
        float _S31 = pf_0(17U, kernelContext_2);

#line 876
        float3 _S32 = float3(_S29, _S30, _S31);

#line 876
        float _S33 = pf_0(87U, kernelContext_2);

#line 876
        float _S34 = pf_0(91U, kernelContext_2);

#line 876
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 875
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 875
        float _S37 = pf_0(10U, kernelContext_2);

#line 875
        float _S38 = pf_0(14U, kernelContext_2);

#line 875
        float _S39 = pf_0(18U, kernelContext_2);

#line 881
        float3 _S40 = float3(_S37, _S38, _S39);

#line 881
        float _S41 = pf_0(88U, kernelContext_2);

#line 881
        float _S42 = pf_0(92U, kernelContext_2);

#line 881
        float _S43 = pf_0(96U, kernelContext_2);

#line 880
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 880
        float _S44 = pf_0(11U, kernelContext_2);

#line 880
        float _S45 = pf_0(15U, kernelContext_2);

#line 880
        float _S46 = pf_0(19U, kernelContext_2);

#line 886
        float3 _S47 = float3(_S44, _S45, _S46);

#line 886
        float _S48 = pf_0(89U, kernelContext_2);

#line 886
        float _S49 = pf_0(93U, kernelContext_2);

#line 886
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 867
    }
    else
    {

#line 867
        uint r_1 = 0U;

#line 898
        for(;;)
        {

#line 898
            if(r_1 < 3U)
            {
            }
            else
            {

#line 898
                break;
            }
            uint _S51 = 4U * r_1;

#line 900
            uint _S52 = 8U + _S51;

#line 900
            uint _S53 = 9U + _S51;

#line 900
            uint _S54 = 10U + _S51;

#line 900
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

#line 898
            r_1 = r_1 + 1U;

#line 898
        }

#line 903
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 867
    }

#line 905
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

#line 917
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 917
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 917
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 917
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 917
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 917
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 791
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


#line 921 "shaders/include/pt_core.slang"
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

#line 930
        bool _S56 = ((&q_1)->next());

#line 930
        if(_S56)
        {
        }
        else
        {

#line 930
            break;
        }

#line 930
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 932
    bool _S58 = _S57 == 1U;

#line 932
    (&h_1)->hit_0 = _S58;

#line 932
    uint _S59;
    if(_S58)
    {

#line 933
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 933
        _S59 = _S60;

#line 933
    }
    else
    {

#line 933
        _S59 = 0U;

#line 933
    }

#line 933
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 934
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 934
        _S59 = _S61;

#line 934
    }
    else
    {

#line 934
        _S59 = 0U;

#line 934
    }

#line 934
    (&h_1)->prim_0 = _S59;

#line 934
    float _S62;
    if((&h_1)->hit_0)
    {

#line 935
        float _S63 = ((&q_1)->get_committed_distance());

#line 935
        _S62 = _S63;

#line 935
    }
    else
    {

#line 935
        _S62 = 0.0f;

#line 935
    }

#line 935
    (&h_1)->t_0 = _S62;

#line 935
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 936
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 936
        _S64 = _S65;

#line 936
    }
    else
    {

#line 936
        _S64 = float2(0.0f) ;

#line 936
    }

#line 936
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 957
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 957
    float _S66 = pf_0(101U, kernelContext_4);

#line 957
    float _S67 = pf_0(102U, kernelContext_4);

#line 957
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 961
        _S68 = _S67 <= 0.0f;

#line 961
    }
    else
    {

#line 961
        _S68 = false;

#line 961
    }

#line 961
    if(_S68)
    {

#line 961
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 962
    float _S70 = pf_0(10U, kernelContext_4);

#line 962
    float _S71 = pf_0(14U, kernelContext_4);

#line 962
    float _S72 = pf_0(18U, kernelContext_4);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 964
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 965
        tMin_1 = _S66 / _S73;

#line 965
    }
    else
    {

#line 965
        tMin_1 = 0.0f;

#line 965
    }

#line 965
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 966
        tMax_1 = _S67 / _S73;

#line 966
    }
    else
    {

#line 966
        tMax_1 = 1.00000001504746622e+30f;

#line 966
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 970
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 951
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
{

#line 951
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 953
        rayMask_1 = 2U;

#line 953
    }
    else
    {

#line 953
        if(cls_1 == 1U)
        {

#line 953
            rayMask_1 = 4U;

#line 953
        }
        else
        {

#line 953
            rayMask_1 = 8U;

#line 953
        }

#line 953
    }

#line 953
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 69
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1198
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1198
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1586
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1589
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


#line 677
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_1)
{
    if(depth_1 == 0U)
    {

#line 680
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 679
    }
    else
    {

#line 681
        if(cls_2 == 0U)
        {

#line 682
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 681
        }
        else
        {

#line 683
            if(cls_2 == 1U)
            {

#line 684
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 683
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 683
            }

#line 681
        }

#line 679
    }

#line 687
    return;
}


#line 648
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_2, KernelContext_0 thread* kernelContext_8)
{

#line 648
    float3 _S80 = clampIndirect_0(depth_2, c_2, kernelContext_8);


    this_2->total_0 = this_2->total_0 + _S80;
    if(lightingCompiled_0)
    {

#line 653
        Parts_file_0(this_2, depth_2, cls_3, _S80);

#line 652
    }

    return;
}


#line 382
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_9)
{
    uint w_2 = kernelContext_9->params_0[int(24)];
    uint h_2 = kernelContext_9->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 375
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


#line 426
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_11)
{
    thread uint i_3;

#line 428
    thread uint j_2;

#line 428
    envCoords_0(d_1, &i_3, &j_2, kernelContext_11);

#line 428
    float3 _S81 = envTexel_0(i_3, j_2, kernelContext_11);

    float _S82 = lum_0(_S81);

#line 430
    float _S83 = pf_0(26U, kernelContext_11);

#line 430
    return _S82 * _S83;
}


#line 401
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_12)
{
    uint w_3 = kernelContext_12->params_0[int(24)];
    uint h_3 = kernelContext_12->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S84 = h_3 - 1U;

#line 408
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S84));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S85 = int(w_3);

#line 413
    int _S86 = i0_0 % _S85;

#line 413
    int _S87 = (_S86 + _S85) % _S85;

#line 413
    uint x0_0 = uint(_S87);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S84)));
    uint _S88 = min(y0_0 + 1U, _S84);

#line 416
    float3 _S89 = envTexel_0(x0_0, y0_0, kernelContext_12);

#line 416
    float3 _S90 = envTexel_0(x1_0, y0_0, kernelContext_12);

#line 416
    float3 _S91 = envTexel_0(x0_0, _S88, kernelContext_12);

#line 416
    float3 _S92 = envTexel_0(x1_0, _S88, kernelContext_12);

#line 421
    float3 _S93 = float3(tx_0) ;

#line 421
    return mix(mix(_S89, _S90, _S93), mix(_S91, _S92, _S93), float3(ty_0) );
}


#line 392
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_4;

#line 394
    thread uint j_3;

#line 394
    envCoords_0(d_3, &i_4, &j_3, kernelContext_13);

#line 394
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


#line 457
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_16)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_16->texInfo_0[ti_0 + 1U], kernelContext_16->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_16->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_16->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_16->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 713
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_17)
{
    uint _S96 = instIdx_0 * 16U;

#line 715
    uint mi_0 = kernelContext_17->instances_0[_S96 + 2U] * 36U;
    float op_0 = kernelContext_17->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_17->materials_0[mi_0 + 23U]);

#line 717
    bool _S97;
    if(tex_1 > 0U)
    {

#line 718
        _S97 = op_0 > 0.0f;

#line 718
    }
    else
    {

#line 718
        _S97 = false;

#line 718
    }

#line 718
    float op_1;

#line 718
    if(_S97)
    {
        uint tri_0 = kernelContext_17->instances_0[_S96 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_17->instances_0[_S96];
        float2 uv0_0 = float2(kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[tri_0] + vo_0)], kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[tri_0] + vo_0) + 1U]);
        uint _S98 = tri_0 + 1U;
        uint _S99 = tri_0 + 2U;

#line 724
        float3 _S100 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S98] + vo_0)], kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S98] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S99] + vo_0)], kernelContext_17->uvs_0[2U * (kernelContext_17->indices_0[_S99] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_17);

#line 724
        op_1 = op_0 * _S100.x;

#line 718
    }
    else
    {

#line 718
        op_1 = op_0;

#line 718
    }

#line 727
    return op_1;
}


#line 66
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 732
bool occluded_0(float3 o_1, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_18)
{
    bool _S101 = kernelContext_18->params_0[int(81)] == 0U;

#line 734
    uint layer_0 = 0U;

#line 734
    float3 _S102 = o_1;

#line 734
    float _S103 = tmax_0;
    for(;;)
    {

#line 735
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 735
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

#line 744
            bool _S104 = ((&q_2)->next());

#line 744
            if(_S104)
            {
            }
            else
            {

#line 744
                break;
            }

#line 744
        }
        uint _S105 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 745
        if(_S105 != 1U)
        {

#line 746
            return false;
        }

#line 747
        if(_S101)
        {

#line 748
            return true;
        }

#line 749
        uint _S106 = ((&q_2)->get_committed_instance_id());

#line 749
        uint _S107 = ((&q_2)->get_committed_primitive_id());

#line 749
        float2 _S108 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 749
        float _S109 = opacityAt_0(_S106, _S107, _S108, kernelContext_18);
        if(_S109 >= 1.0f)
        {

#line 751
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S102.x))) * 73856093U) ^ ((as_type<uint>((_S102.y))) * 19349663U)) ^ ((as_type<uint>((_S102.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S109)
        {

#line 760
            return true;
        }

#line 761
        float _S110 = ((&q_2)->get_committed_distance());

#line 761
        float adv_0 = _S110 + 9.9999997473787516e-05f;
        float3 _S111 = _S102 + d_4 * float3(adv_0) ;
        float _S112 = _S103 - adv_0;
        if(_S112 <= 0.0f)
        {

#line 765
            return false;
        }

#line 735
        layer_0 = layer_0 + 1U;

#line 735
        _S102 = _S111;

#line 735
        _S103 = _S112;

#line 735
    }

#line 767
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_2, float3 ng_0, float rayT_0)
{

    return p_2 + ng_0 * float3(max(max(max(abs(p_2.x), abs(p_2.y)), max(abs(p_2.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1199 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_3)
{

#line 1199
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
    return kernelContext_20->lights_0[kernelContext_20->params_0[int(5)] * 20U + 5888U + 2U * inst_1 + 1U];
}


#line 316
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_21)
{

#line 316
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 20U + 5888U + 2U * inst_2];
}


float areaSpreadFactor_0(float cosOut_0, float cosHalf_0)
{
    if(cosHalf_0 <= 0.0f)
    {

#line 323
        return 1.0f;
    }

#line 324
    if(cosOut_0 <= cosHalf_0)
    {

#line 325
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
    return (as_type<float>((kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 20U + i_5])));
}


#line 497
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_23)
{
    float x_1 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S124 = min(uint(x_1), 30U);
    uint _S125 = min(uint(y_0), 30U);
    float fx_1 = x_1 - float(_S124);
    float fy_1 = y_0 - float(_S125);
    uint _S126 = _S125 * 32U + _S124;

#line 505
    float _S127 = albedoAt_0(_S126, kernelContext_23);

#line 505
    float _S128 = albedoAt_0(_S126 + 1U, kernelContext_23);

#line 505
    float a_2 = mix(_S127, _S128, fx_1);
    uint _S129 = (_S125 + 1U) * 32U + _S124;

#line 506
    float _S130 = albedoAt_0(_S129, kernelContext_23);

#line 506
    float _S131 = albedoAt_0(_S129 + 1U, kernelContext_23);
    return mix(a_2, mix(_S130, _S131, fx_1), fy_1);
}


#line 524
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

#line 534
    uint k_0;
    if(outside_0)
    {

#line 535
        k_0 = 0U;

#line 535
    }
    else
    {

#line 535
        k_0 = 9U;

#line 535
    }

#line 535
    uint _S136 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

#line 536
    k_0 = 0U;
    for(;;)
    {

#line 537
        if(k_0 < 2U)
        {
        }
        else
        {

#line 537
            break;
        }

        uint _S137 = 1280U + (_S136 + ((z0_0 + k_0) * 16U + _S133) * 16U + _S132);

#line 540
        float _S138 = albedoAt_0(_S137, kernelContext_24);

#line 540
        float _S139 = albedoAt_0(_S137 + 1U, kernelContext_24);

#line 540
        float a_3 = mix(_S138, _S139, _S134);
        uint _S140 = _S137 + 16U;

#line 541
        float _S141 = albedoAt_0(_S140, kernelContext_24);

#line 541
        float _S142 = albedoAt_0(_S140 + 1U, kernelContext_24);
        c_4[k_0] = mix(a_3, mix(_S141, _S142, _S134), _S135);

#line 537
        k_0 = k_0 + 1U;

#line 537
    }

#line 544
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

#line 556
    float _S146 = albedoAt_0(_S145, kernelContext_25);

#line 556
    float _S147 = albedoAt_0(_S145 + 1U, kernelContext_25);

#line 556
    float a_4 = mix(_S146, _S147, fx_2);
    uint _S148 = 1024U + (_S144 + 1U) * 16U + _S143;

#line 557
    float _S149 = albedoAt_0(_S148, kernelContext_25);

#line 557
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


#line 975
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_27)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_27->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_27->instances_0[inst_3];
    uint _S154 = inst_3 + 4U;

#line 980
    float3 _S155 = vertexPos_0(kernelContext_27->indices_0[tri_1] + vo_1, kernelContext_27);

#line 980
    float3 _S156 = transformPoint_0(_S154, _S155, kernelContext_27);

#line 980
    float3 _S157 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 1U] + vo_1, kernelContext_27);

#line 980
    float3 _S158 = transformPoint_0(_S154, _S157, kernelContext_27);

#line 980
    float3 _S159 = vertexPos_0(kernelContext_27->indices_0[tri_1 + 2U] + vo_1, kernelContext_27);

#line 980
    float3 _S160 = transformPoint_0(_S154, _S159, kernelContext_27);


    float3 c_5 = cross(_S158 - _S156, _S160 - _S156);
    float l2_0 = dot(c_5, c_5);

#line 984
    float3 _S161;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 985
        _S161 = c_5 * float3(rsqrt(l2_0)) ;

#line 985
    }
    else
    {

#line 985
        _S161 = float3(0.0f, 1.0f, 0.0f);

#line 985
    }

#line 985
    return _S161;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_28)
{

#line 1003
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1006
    uint hop_0 = 0U;

#line 1006
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1007
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1007
            break;
        }
        float rem_0 = tMax_2 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1011
            return false;
        }

#line 1012
        thread RayDesc_0 r_4;
        (&r_4)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_4)->Direction_0 = rd_0;
        (&r_4)->TMin_0 = 0.0f;
        (&r_4)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_4.Origin_0), (r_4.Direction_0), (r_4.TMin_0), (r_4.TMax_0) }, (kernelContext_28->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1019
            bool _S162 = ((&q_3)->next());

#line 1019
            if(_S162)
            {
            }
            else
            {

#line 1019
                break;
            }

#line 1019
        }
        uint _S163 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1020
        if(_S163 != 1U)
        {

#line 1021
            return false;
        }

#line 1022
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S164 = ((&q_3)->get_committed_instance_id());

#line 1023
        if(_S164 == targetInst_0)
        {
            uint prim_2 = ((&q_3)->get_committed_primitive_id());

#line 1025
            float3 _S165 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_28);

            if((dot(rd_0, _S165)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S165;
                *exitPrim_0 = prim_2;
                float2 _S166 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1032
                *exitBary_0 = _S166;
                return true;
            }

#line 1023
        }

#line 1036
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1007
        hop_0 = hop_0 + 1U;

#line 1007
        walked_0 = walked_1;

#line 1007
    }

#line 1038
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


#line 1043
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

#line 1053
    float3 _S172 = vertexNormal_0(i0_1, kernelContext_30);
    float3 _S173 = float3(b0_0)  * _S172;

#line 1054
    float3 _S174 = vertexNormal_0(i1_0, kernelContext_30);

#line 1054
    float3 _S175 = _S173 + float3(b1_1)  * _S174;

#line 1054
    float3 _S176 = vertexNormal_0(i2_0, kernelContext_30);

#line 1054
    float3 nsObj_0 = _S175 + float3(b2_1)  * _S176;

#line 1054
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1056
        float3 _S177 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_30);

        float3 ns_1 = normalize(_S177);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1059
            ns_0 = - ns_1;

#line 1059
        }
        else
        {

#line 1059
            ns_0 = ns_1;

#line 1059
        }

#line 1056
    }
    else
    {

#line 1056
        ns_0 = ngOut_0;

#line 1056
    }

#line 1062
    uint mi_1 = kernelContext_30->instances_0[inst_4 + 2U] * 36U;
    uint texNm_0 = uint(kernelContext_30->materials_0[mi_1 + 13U]);

#line 1063
    bool _S178;
    if(texNm_0 > 0U)
    {

#line 1064
        _S178 = bumpWeight_0 > 0.0099999997764825821f;

#line 1064
    }
    else
    {

#line 1064
        _S178 = false;

#line 1064
    }

#line 1064
    if(_S178)
    {
        uint _S179 = inst_4 + 4U;

#line 1066
        float3 _S180 = vertexPos_0(i0_1, kernelContext_30);

#line 1066
        float3 _S181 = transformPoint_0(_S179, _S180, kernelContext_30);

#line 1066
        float3 _S182 = vertexPos_0(i1_0, kernelContext_30);

#line 1066
        float3 _S183 = transformPoint_0(_S179, _S182, kernelContext_30);

#line 1066
        float3 _S184 = vertexPos_0(i2_0, kernelContext_30);

#line 1066
        float3 _S185 = transformPoint_0(_S179, _S184, kernelContext_30);


        float3 e1_0 = _S183 - _S181;
        float3 e2_0 = _S185 - _S181;
        uint _S186 = 2U * i0_1;

#line 1071
        float2 uv0_1 = float2(kernelContext_30->uvs_0[_S186], kernelContext_30->uvs_0[_S186 + 1U]);
        uint _S187 = 2U * i1_0;
        uint _S188 = 2U * i2_0;
        float2 _S189 = float2(kernelContext_30->uvs_0[_S187], kernelContext_30->uvs_0[_S187 + 1U]) - uv0_1;

#line 1074
        float2 _S190 = float2(kernelContext_30->uvs_0[_S188], kernelContext_30->uvs_0[_S188 + 1U]) - uv0_1;

#line 1074
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S189 + float2(b2_1)  * _S190;


        float _S191 = _S189.x;

#line 1077
        float _S192 = _S190.y;

#line 1077
        float _S193 = _S190.x;

#line 1077
        float _S194 = _S189.y;

#line 1077
        float det_0 = _S191 * _S192 - _S193 * _S194;

#line 1077
        float3 _S195 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S192)  - e2_0 * float3(_S194) ) / _S195;
        float3 dPdv_0 = (e2_0 * float3(_S191)  - e1_0 * float3(_S193) ) / _S195;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1081
            _S178 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1081
        }
        else
        {

#line 1081
            _S178 = false;

#line 1081
        }

#line 1081
        if(_S178)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1084
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1085
                bt_1 = - bt_0;

#line 1085
            }
            else
            {

#line 1085
                bt_1 = bt_0;

#line 1085
            }

#line 1085
            float3 _S196 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_30);

            float3 nt_0 = _S196 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_30->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1088
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1081
        }

#line 1064
    }

#line 1092
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1092
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1092
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_0, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_31)
{

#line 1112
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S197 = float3(1.0f) ;

#line 1115
    *rwThr_0 = _S197;
    float3 a_5 = clamp(albedo_0, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1116
    float3 _S198 = float3(1.0f) ;

    float3 sssAlpha_0 = _S198 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S199 = float3(9.9999997473787516e-05f) ;
    float3 _S200 = _S198 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S197 - sssAlpha_0), _S199)), float3(0.18000000715255737f) , _S197), _S199);


    float _S201 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S202 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S203 = - ngIn_0;

#line 1129
    thread float3 tIn_0;

#line 1129
    thread float3 bIn_0;
    basis_0(_S203, &tIn_0, &bIn_0);
    float _S204 = Rng_next_0(rng_2);

#line 1131
    float _S205 = Rng_next_0(rng_2);

#line 1131
    float3 dLoc_0 = cosineLocal_0(_S204, _S205);

#line 1131
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S203);

#line 1131
    uint step_0 = 0U;

#line 1131
    float3 pos_0 = _S202;


    for(;;)
    {

#line 1134
        if(step_0 < 48U)
        {
        }
        else
        {

#line 1134
            break;
        }
        float3 _S206 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S206.x + _S206.y + _S206.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1139
            return false;
        }

#line 1140
        float3 cpdf_0 = _S206 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S207 = cpdf_0.x;

#line 1142
        uint ch_0;

#line 1142
        if(uc_0 < _S207)
        {

#line 1142
            ch_0 = 0U;

#line 1142
        }
        else
        {

#line 1142
            if(uc_0 < (_S207 + cpdf_0.y))
            {

#line 1142
                ch_0 = 1U;

#line 1142
            }
            else
            {

#line 1142
                ch_0 = 2U;

#line 1142
            }

#line 1142
        }

        float _S208 = Rng_next_0(rng_2);

#line 1144
        float tStep_0 = - log(max(1.0f - _S208, 9.99999997475242708e-07f)) / _S200[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1149
        bool _S209 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_31);
        if(_S209)
        {
            float3 tr_0 = exp(- _S200 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1155
                return false;
            }

#line 1156
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1158
            float3 _S210 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S201, kernelContext_31);
            *nExitShade_0 = _S210;
            return true;
        }

#line 1160
        float3 _S211 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S211;
        float3 tr_1 = exp(- _S200 * _S211);
        float pdfScat_0 = dot(cpdf_0, _S200 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1167
            return false;
        }

#line 1168
        *rwThr_0 = *rwThr_0 * (_S200 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S212 = Rng_next_0(rng_2);

#line 1171
        float cosT_0 = 1.0f - 2.0f * _S212;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S213 = Rng_next_0(rng_2);

#line 1173
        float phi_1 = 6.2831854820251465f * _S213;
        float3 _S214 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_0 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S215 = Rng_next_0(rng_2);

#line 1180
            if(_S215 > pr_0)
            {

#line 1181
                return false;
            }

#line 1182
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1177
        }

#line 1134
        uint _S216 = step_0 + 1U;

#line 1134
        rd_1 = _S214;

#line 1134
        step_0 = _S216;

#line 1134
        pos_0 = pos_1;

#line 1134
    }

#line 1185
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


#line 333
float iesFactor_0(uint po_0, float3 d_6, KernelContext_0 thread* kernelContext_33)
{
    float _S222 = dot(d_6, float3((as_type<float>((kernelContext_33->lights_0[po_0]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 2U])))));
    float _S223 = dot(d_6, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_6, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 338
    float ph_0;
    if((abs(_S222) + abs(_S223)) > 1.00000001168609742e-07f)
    {

#line 339
        ph_0 = degrees_0(atan2(_S223, _S222));

#line 339
    }
    else
    {

#line 339
        ph_0 = 0.0f;

#line 339
    }
    if(ph_0 < 0.0f)
    {

#line 340
        ph_0 = ph_0 + 360.0f;

#line 340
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


#line 467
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


#line 514
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_34)
{
    if(kernelContext_34->params_0[int(29)] == 0U)
    {

#line 517
        return float3(1.0f) ;
    }

#line 517
    float3 _S232 = s_4->albedo_1;

#line 517
    float _S233 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_34);

    return float3(1.0f)  + _S232 * float3((1.0f / max(_S233, 0.05000000074505806f) - 1.0f)) ;
}


#line 563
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


#line 489
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 573
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_35)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S234 = max(dot(woL_0, hh_0), 0.0f);

    float _S235 = woL_0.z;

#line 578
    float _S236 = 4.0f * _S235;

#line 578
    float core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / _S236;

#line 578
    float _S237 = s_5->transmission_1;

    thread Lobes_0 l_1;

#line 580
    float _S238 = s_5->metallic_0;

#line 580
    float3 _S239 = s_5->albedo_1;
    float3 _S240 = float3(s_5->metallic_0)  * schlick_0(s_5->albedo_1, _S234);

#line 581
    float3 _S241 = multiscatterFactor_0(s_5, _S235, kernelContext_35);
    float _S242 = 1.0f - _S238;

#line 582
    float _S243 = 1.0f - _S237;

#line 581
    (&l_1)->specular_1 = _S240 * _S241 * float3(core_0)  + float3((_S242 * (_S237 * fresnelDielectric_0(_S234, s_5->eta_1) * s_5->tComp_0 + _S243 * fresnelDielectric_0(_S234, s_5->ior_1)) * core_0)) ;

    float _S244 = wiL_0.z;

#line 583
    (&l_1)->diffuse_0 = float3((_S242 * _S243 * (1.0f - s_5->fSelEval_0)))  * _S239 * float3((_S244 / 3.1415927410125732f)) ;

#line 583
    float _S245 = s_5->sheenP_0;

    if((s_5->sheenP_0) > 0.0f)
    {

#line 585
        float3 _S246 = float3((1.0f - _S245)) ;

        (&l_1)->specular_1 = _S246 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S235, _S244, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S246;

#line 585
    }

#line 585
    float _S247 = s_5->coat_0;

#line 590
    if((s_5->coat_0) > 0.0f)
    {

#line 590
        float3 _S248 = float3((1.0f - s_5->coatAtten_0)) ;



        (&l_1)->specular_1 = _S248 * (&l_1)->specular_1 + float3((_S247 * fresnelDielectric_0(_S234, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S235, s_5->coatAlpha_0) * G1_0(_S244, s_5->coatAlpha_0) / _S236))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S248;

#line 590
    }

#line 597
    return l_1;
}


#line 657
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_7, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_36)
{
    if(depth_3 > 0U)
    {

#line 659
        float3 _S249 = clampIndirect_0(depth_3, c_7, kernelContext_36);


        this_3->total_0 = this_3->total_0 + _S249;
        if(lightingCompiled_0)
        {

#line 664
            Parts_file_0(this_3, depth_3, cls_4, _S249);

#line 663
        }

#line 659
    }
    else
    {

#line 668
        this_3->total_0 = this_3->total_0 + c_7;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 669
        }

#line 659
    }

#line 675
    return;
}


#line 354
void addSlot_0(uint pixel_5, uint slot_0, float3 u_1, float3 s_6, float3 wi_0, float lit_0, float r_5, KernelContext_0 thread* kernelContext_37)
{

#line 354
    bool _S250;

    if(any(isnan(u_1)))
    {

#line 356
        _S250 = true;

#line 356
    }
    else
    {

#line 356
        _S250 = any(isinf(u_1));

#line 356
    }

#line 356
    if(_S250)
    {

#line 356
        _S250 = true;

#line 356
    }
    else
    {

#line 356
        _S250 = any(isnan(s_6));

#line 356
    }

#line 356
    if(_S250)
    {

#line 356
        _S250 = true;

#line 356
    }
    else
    {

#line 356
        _S250 = any(isinf(s_6));

#line 356
    }

#line 356
    if(_S250)
    {

#line 357
        return;
    }

#line 358
    uint o_2 = 65U * pixel_5 + 17U + 12U * slot_0;
    float w_5 = lum_0(u_1);
    float wd_0 = w_5 + lum_0(s_6);
    float device* _S251 = kernelContext_37->lighting_0+o_2;

#line 361
    *_S251 = *_S251 + u_1.x;
    float device* _S252 = kernelContext_37->lighting_0+(o_2 + 1U);

#line 362
    *_S252 = *_S252 + u_1.y;
    float device* _S253 = kernelContext_37->lighting_0+(o_2 + 2U);

#line 363
    *_S253 = *_S253 + u_1.z;
    float device* _S254 = kernelContext_37->lighting_0+(o_2 + 3U);

#line 364
    *_S254 = *_S254 + w_5;
    float device* _S255 = kernelContext_37->lighting_0+(o_2 + 4U);

#line 365
    *_S255 = *_S255 + w_5 * r_5;
    float device* _S256 = kernelContext_37->lighting_0+(o_2 + 5U);

#line 366
    *_S256 = *_S256 + s_6.x;
    float device* _S257 = kernelContext_37->lighting_0+(o_2 + 6U);

#line 367
    *_S257 = *_S257 + s_6.y;
    float device* _S258 = kernelContext_37->lighting_0+(o_2 + 7U);

#line 368
    *_S258 = *_S258 + s_6.z;
    float device* _S259 = kernelContext_37->lighting_0+(o_2 + 8U);

#line 369
    *_S259 = *_S259 + wd_0 * wi_0.x;
    float device* _S260 = kernelContext_37->lighting_0+(o_2 + 9U);

#line 370
    *_S260 = *_S260 + wd_0 * wi_0.y;
    float device* _S261 = kernelContext_37->lighting_0+(o_2 + 10U);

#line 371
    *_S261 = *_S261 + wd_0 * wi_0.z;
    float device* _S262 = kernelContext_37->lighting_0+(o_2 + 11U);

#line 372
    *_S262 = *_S262 + wd_0 * lit_0;
    return;
}


#line 602
float3 evalTransmissive_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1)
{

#line 602
    float _S263 = s_7->transmission_1;

#line 602
    bool _S264;

    if((s_7->transmission_1) <= 0.0f)
    {

#line 604
        _S264 = true;

#line 604
    }
    else
    {

#line 604
        _S264 = (s_7->metallic_0) >= 1.0f;

#line 604
    }

#line 604
    if(_S264)
    {

#line 604
        _S264 = true;

#line 604
    }
    else
    {

#line 604
        _S264 = (s_7->alpha_1) < 0.0020000000949949026f;

#line 604
    }

#line 604
    if(_S264)
    {

#line 604
        _S264 = true;

#line 604
    }
    else
    {

#line 604
        _S264 = (wiL_1.z) >= 0.0f;

#line 604
    }

#line 604
    if(_S264)
    {

#line 605
        return float3(0.0f) ;
    }

#line 605
    float _S265 = s_7->eta_1;
    if((abs(s_7->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 607
        return float3(0.0f) ;
    }

#line 608
    float3 ht_0 = - (woL_1 + float3(_S265)  * wiL_1);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 611
        return float3(0.0f) ;
    }

#line 612
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 612
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 613
        ht_2 = - ht_1;

#line 613
    }
    else
    {

#line 613
        ht_2 = ht_1;

#line 613
    }

    float vh_0 = dot(woL_1, ht_2);
    float lh_0 = dot(wiL_1, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 617
        _S264 = true;

#line 617
    }
    else
    {

#line 617
        _S264 = lh_0 >= 0.0f;

#line 617
    }

#line 617
    if(_S264)
    {

#line 618
        return float3(0.0f) ;
    }

#line 619
    float denom_0 = vh_0 + _S265 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 622
        return float3(0.0f) ;
    }



    return s_7->albedo_1 * float3(((1.0f - s_7->metallic_0) * _S263 * (1.0f - s_7->sheenP_0) * (1.0f - s_7->coatAtten_0) * s_7->tComp_0 * (vh_0 * abs(lh_0) / max(woL_1.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S265)) * DAniso_0(ht_2, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_1, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_1, s_7->alphaX_0, s_7->alphaY_0)) / denom2_0))) ;
}


#line 1201
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1201
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1471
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


#line 1224
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S266 = Rng_next_0(rng_3);

#line 1232
    float angle_0 = _S266 * 6.2831854820251465f;
    float _S267 = Rng_next_0(rng_3);

#line 1233
    float rad_0 = sqrt(_S267) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_0));
    *dy_0 = int(round(sin(angle_0) * rad_0));

#line 1235
    bool _S268;
    if((*dx_0) != int(0))
    {

#line 1236
        _S268 = true;

#line 1236
    }
    else
    {

#line 1236
        _S268 = (*dy_0) != int(0);

#line 1236
    }

#line 1236
    return _S268;
}


#line 1204
bool restirCompatible_0(uint ro_1, float3 p_6, float3 n_6, float pHitT_1, float alpha_6, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_39)
{
    if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1207
        return false;
    }
    if((dot(float3(*(kernelContext_39->restir_0+(ro_1 + 11U)), *(kernelContext_39->restir_0+(ro_1 + 12U)), *(kernelContext_39->restir_0+(ro_1 + 13U))), n_6)) < 0.89999997615814209f)
    {

#line 1210
        return false;
    }

#line 1211
    if((abs(*(kernelContext_39->restir_0+(ro_1 + 6U)) - alpha_6)) > 0.25f)
    {

#line 1212
        return false;
    }

#line 1213
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_39->restir_0+(ro_1 + 15U));

#line 1215
        bool _S269;

        if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1217
            _S269 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1217
        }
        else
        {

#line 1217
            _S269 = false;

#line 1217
        }

#line 1216
        return _S269;
    }


    return (length(float3(*(kernelContext_39->restir_0+(ro_1 + 8U)), *(kernelContext_39->restir_0+(ro_1 + 9U)), *(kernelContext_39->restir_0+(ro_1 + 10U))) - p_6)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 630
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_2, KernelContext_0 thread* kernelContext_40)
{

#line 630
    Lobes_0 _S270 = evalLobes_0(s_8, woL_2, wiL_2, kernelContext_40);


    return _S270.specular_1 + _S270.diffuse_0;
}


#line 1490
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_7, float3 n_7, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_3, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_41)
{
    uint w_6 = kernelContext_41->params_0[int(0)];
    uint _S271 = kernelContext_41->params_0[int(6)] & 1U;
    float _S272 = float(max(kernelContext_41->params_0[int(38)], 1U));



    float3 _S273 = float3(0.0f) ;

#line 1498
    bool hasHistory_0;



    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1502
        hasHistory_0 = true;

#line 1502
    }
    else
    {

#line 1502
        hasHistory_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1502
    }

#line 1502
    uint k_1;

#line 1502
    float pSel_0;

#line 1502
    float mTotal_0;

#line 1502
    float wsum_0;

#line 1502
    float3 cSel_0;

#line 1502
    float3 xSel_0;

#line 1502
    float3 nSel_0;

#line 1502
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1503
        bool crossFrame_0;

        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1505
            crossFrame_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1505
        }
        else
        {

#line 1505
            crossFrame_0 = false;

#line 1505
        }
        uint _S274 = pixel_7 % w_6;

#line 1506
        int nx_2 = int(_S274);
        uint _S275 = pixel_7 / w_6;

#line 1507
        int ny_0 = int(_S275);

#line 1507
        uint _S276;

        if(crossFrame_0)
        {

#line 1509
            _S276 = 0U;

#line 1509
        }
        else
        {

#line 1509
            _S276 = kernelContext_41->params_0[int(85)];

#line 1509
        }
        int _S277 = int(kernelContext_41->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1513
        pSel_0 = 0.0f;

#line 1513
        cSel_0 = _S273;

#line 1513
        xSel_0 = _S273;

#line 1513
        nSel_0 = _S273;

#line 1513
        lSel_0 = _S273;

#line 1513
        k_1 = 0U;

#line 1513
        mTotal_0 = 0.0f;

#line 1513
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1514
            if(k_1 < (1U + _S276))
            {
            }
            else
            {

#line 1514
                break;
            }

#line 1514
            bool _S278;

#line 1514
            bool _S279;

#line 1514
            int ny_1;

#line 1514
            int nx_3;



            if(k_1 > 0U)
            {
                thread int dx_1;

#line 1520
                thread int dy_1;
                bool _S280 = sampleDiskOffset_0(_S277, &nrng_0, &dx_1, &dy_1);

#line 1521
                if(!_S280)
                {

#line 1522
                    k_1 = k_1 + 1U;

#line 1514
                    continue;
                }

#line 1523
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1525
                    hasHistory_0 = true;

#line 1525
                }
                else
                {

#line 1525
                    hasHistory_0 = ny_2 < int(0);

#line 1525
                }

#line 1525
                if(hasHistory_0)
                {

#line 1525
                    _S278 = true;

#line 1525
                }
                else
                {

#line 1525
                    _S278 = nx_4 >= int(w_6);

#line 1525
                }

#line 1525
                if(_S278)
                {

#line 1525
                    _S279 = true;

#line 1525
                }
                else
                {

#line 1525
                    _S279 = ny_2 >= int(kernelContext_41->params_0[int(1)]);

#line 1525
                }

#line 1525
                if(_S279)
                {

#line 1526
                    k_1 = k_1 + 1U;

#line 1514
                    continue;
                }

#line 1514
                ny_1 = ny_2;

#line 1514
                nx_3 = nx_4;



            }
            else
            {

#line 1518
                ny_1 = ny_0;

#line 1518
                nx_3 = nx_2;

#line 1518
            }

#line 1528
            uint ro_2 = restirBase_0(uint(ny_1) * w_6 + uint(nx_3), _S271 ^ 1U);

#line 1528
            float _S281 = surf_0->alpha_1;
            if(crossFrame_0)
            {

#line 1529
                hasHistory_0 = k_1 == 0U;

#line 1529
            }
            else
            {

#line 1529
                hasHistory_0 = false;

#line 1529
            }

#line 1529
            bool _S282 = restirCompatible_0(ro_2, p_7, n_7, pHitT_2, _S281, objMat_2, hasHistory_0, kernelContext_41);

#line 1529
            if(!_S282)
            {

#line 1530
                k_1 = k_1 + 1U;

#line 1514
                continue;
            }

#line 1531
            float _S283 = min(*(kernelContext_41->restir_0+(ro_2 + 26U)), _S272);
            if(_S283 <= 0.0f)
            {

#line 1533
                k_1 = k_1 + 1U;

#line 1514
                continue;
            }

#line 1534
            float mTotal_1 = mTotal_0 + _S283;
            if((as_type<uint>((*(kernelContext_41->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1535
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1514
                continue;
            }

#line 1537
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

#line 1548
                _S278 = true;

#line 1548
            }
            else
            {

#line 1548
                _S278 = dR_0 < 0.0010000000474974513f;

#line 1548
            }

#line 1548
            if(_S278)
            {

#line 1548
                _S279 = true;

#line 1548
            }
            else
            {

#line 1548
                _S279 = dQ_0 < 0.0010000000474974513f;

#line 1548
            }

#line 1548
            bool _S284;

#line 1548
            if(_S279)
            {

#line 1548
                _S284 = true;

#line 1548
            }
            else
            {

#line 1548
                _S284 = cosR_0 < 0.05000000074505806f;

#line 1548
            }

#line 1548
            bool _S285;

#line 1548
            if(_S284)
            {

#line 1548
                _S285 = true;

#line 1548
            }
            else
            {

#line 1548
                _S285 = cosQ_0 < 0.05000000074505806f;

#line 1548
            }

#line 1548
            if(_S285)
            {

#line 1548
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1514
                continue;
            }

#line 1550
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1550
            bool _S286;
            if(jac_0 > 5.0f)
            {

#line 1551
                _S286 = true;

#line 1551
            }
            else
            {

#line 1551
                _S286 = jac_0 < 0.20000000298023224f;

#line 1551
            }

#line 1551
            if(_S286)
            {

#line 1551
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1514
                continue;
            }

#line 1514
            float3 _S287 = evalReflective_0(surf_0, woL_3, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_41);

#line 1553
            float3 c_8 = _S287 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1554
            bool _S288;
            if(phat_0 <= 0.0f)
            {

#line 1555
                _S288 = true;

#line 1555
            }
            else
            {

#line 1555
                _S288 = !isfinite(phat_0);

#line 1555
            }

#line 1555
            bool _S289;

#line 1555
            if(_S288)
            {

#line 1555
                _S289 = true;

#line 1555
            }
            else
            {

#line 1555
                bool _S290 = occluded_0(p_7, wi_1, dR_0 * 0.99900001287460327f, kernelContext_41);

#line 1555
                _S289 = _S290;

#line 1555
            }

#line 1555
            if(_S289)
            {

#line 1555
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1514
                continue;
            }

#line 1557
            float wgt_0 = phat_0 * *(kernelContext_41->restir_0+(ro_2 + 25U)) * _S283 * jac_0;

#line 1557
            bool _S291;
            if(!isfinite(wgt_0))
            {

#line 1558
                _S291 = true;

#line 1558
            }
            else
            {

#line 1558
                _S291 = wgt_0 <= 0.0f;

#line 1558
            }

#line 1558
            if(_S291)
            {

#line 1558
                mTotal_0 = mTotal_1;
                k_1 = k_1 + 1U;

#line 1514
                continue;
            }

#line 1560
            float wsum_1 = wsum_0 + wgt_0;
            float _S292 = Rng_next_0(rng_4);

#line 1561
            float pSel_1;

#line 1561
            float3 cSel_1;

#line 1561
            float3 xSel_1;

#line 1561
            float3 nSel_1;

#line 1561
            float3 lSel_1;

#line 1561
            if((_S292 * wsum_1) < wgt_0)
            {

#line 1561
                pSel_1 = phat_0;

#line 1561
                cSel_1 = c_8;

#line 1561
                xSel_1 = x2_0;

#line 1561
                nSel_1 = n2_1;

#line 1561
                lSel_1 = l2_1;

#line 1561
            }
            else
            {

#line 1561
                pSel_1 = pSel_0;

#line 1561
                cSel_1 = cSel_0;

#line 1561
                xSel_1 = xSel_0;

#line 1561
                nSel_1 = nSel_0;

#line 1561
                lSel_1 = lSel_0;

#line 1561
            }

#line 1561
            pSel_0 = pSel_1;

#line 1561
            cSel_0 = cSel_1;

#line 1561
            xSel_0 = xSel_1;

#line 1561
            nSel_0 = nSel_1;

#line 1561
            lSel_0 = lSel_1;

#line 1561
            mTotal_0 = mTotal_1;

#line 1561
            wsum_0 = wsum_1;

#line 1514
            k_1 = k_1 + 1U;

#line 1514
        }

#line 1503
    }
    else
    {

#line 1503
        pSel_0 = 0.0f;

#line 1503
        cSel_0 = _S273;

#line 1503
        xSel_0 = _S273;

#line 1503
        nSel_0 = _S273;

#line 1503
        lSel_0 = _S273;

#line 1503
        wsum_0 = 0.0f;

#line 1503
        mTotal_0 = 0.0f;

#line 1503
    }

#line 1571
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_41->restir_0+so_0) = wsum_0;
    *(kernelContext_41->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_41->restir_0+(so_0 + 2U)) = pSel_0;

#line 1574
    k_1 = 0U;
    for(;;)
    {

#line 1575
        if(k_1 < 3U)
        {
        }
        else
        {

#line 1575
            break;
        }
        *(kernelContext_41->restir_0+(so_0 + 3U + k_1)) = cSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 6U + k_1)) = xSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 9U + k_1)) = nSel_0[k_1];
        *(kernelContext_41->restir_0+(so_0 + 12U + k_1)) = lSel_0[k_1];

#line 1575
        k_1 = k_1 + 1U;

#line 1575
    }

#line 1582
    *(kernelContext_41->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 433
uint sampleAlias_0(float device* table_0, uint base_3, uint n_8, float u_2)
{
    float x_4 = u_2 * float(n_8);
    uint _S293 = min(uint(x_4), n_8 - 1U);

    uint _S294 = base_3 + 2U * _S293;

#line 438
    uint _S295;

#line 438
    if((x_4 - float(_S293)) < table_0[_S294])
    {

#line 438
        _S295 = _S293;

#line 438
    }
    else
    {

#line 438
        _S295 = (as_type<uint>((table_0[_S294 + 1U])));

#line 438
    }

#line 438
    return _S295;
}


#line 1242
bool restirLight_0(uint e_0, uint recv_0, float3 x_5, float3 p_8, float3 n_9, float3 thread* wi_2, float thread* dist_0, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_42)
{
    uint o_3 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_42->emitters_0[o_3], kernelContext_42->emitters_0[o_3 + 1U], kernelContext_42->emitters_0[o_3 + 2U]);
    float3 b_1 = float3(kernelContext_42->emitters_0[o_3 + 3U], kernelContext_42->emitters_0[o_3 + 4U], kernelContext_42->emitters_0[o_3 + 5U]);
    float3 c_9 = float3(kernelContext_42->emitters_0[o_3 + 6U], kernelContext_42->emitters_0[o_3 + 7U], kernelContext_42->emitters_0[o_3 + 8U]);
    float3 toL_0 = x_5 - p_8;
    float d2_0 = dot(toL_0, toL_0);
    float _S296 = sqrt(d2_0);

#line 1250
    *dist_0 = _S296;
    float3 _S297 = toL_0 / float3(max(_S296, 9.99999997475242708e-07f)) ;

#line 1251
    *wi_2 = _S297;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S297));
    *cosi_1 = dot(n_9, _S297);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_42->emitters_0[o_3 + 15U]);
    *g_0 = float3(kernelContext_42->emitters_0[o_3 + 9U], kernelContext_42->emitters_0[o_3 + 10U], kernelContext_42->emitters_0[o_3 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_42->emitters_0[o_3 + 13U] * d2_0 / (max(kernelContext_42->emitters_0[o_3 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1258
    bool _S298;

    if((*cosi_1) > 0.0f)
    {

#line 1260
        _S298 = cosl_0 > 9.9999997473787516e-06f;

#line 1260
    }
    else
    {

#line 1260
        _S298 = false;

#line 1260
    }

#line 1260
    if(_S298)
    {

#line 1260
        _S298 = sp_0 > 0.0f;

#line 1260
    }
    else
    {

#line 1260
        _S298 = false;

#line 1260
    }

#line 1260
    if(_S298)
    {

#line 1260
        _S298 = d2_0 > 9.999999960041972e-13f;

#line 1260
    }
    else
    {

#line 1260
        _S298 = false;

#line 1260
    }

#line 1260
    if(_S298)
    {

#line 1260
        _S298 = ((as_type<uint>((kernelContext_42->emitters_0[o_3 + 14U]))) & recv_0) != 0U;

#line 1260
    }
    else
    {

#line 1260
        _S298 = false;

#line 1260
    }

#line 1260
    return _S298;
}


#line 692
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);

    float _S299 = woL_4.z;

#line 696
    float _S300 = 4.0f * _S299;

    float _S301 = 1.0f - s_9->metallic_0;

#line 698
    float _S302 = 1.0f - s_9->transmission_1;
    float _S303 = wiL_3.z;
    float q_4 = (s_9->metallic_0 + _S301 * (s_9->transmission_1 * fresnelDielectric_0(max(dot(woL_4, hh_1), 0.0f), s_9->eta_1) + _S302 * s_9->fSel_0)) * (G1Aniso_0(woL_4, s_9->alphaX_0, s_9->alphaY_0) * DAniso_0(hh_1, s_9->alphaX_0, s_9->alphaY_0) / _S300) + _S301 * _S302 * (1.0f - s_9->fSel_0) * _S303 / 3.1415927410125732f;

#line 700
    float _S304 = s_9->sheenP_0;

#line 700
    float q_5;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 701
        q_5 = (1.0f - _S304) * q_4 + _S304 * _S303 / 3.1415927410125732f;

#line 701
    }
    else
    {

#line 701
        q_5 = q_4;

#line 701
    }

    if((s_9->coat_0) > 0.0f)
    {

#line 703
        q_5 = (1.0f - s_9->coatP_0) * q_5 + s_9->coatP_0 * (G1_0(_S299, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / _S300);

#line 703
    }

#line 708
    return q_5;
}


#line 1264
float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1264
    float _S305 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S306 = plsa_1 * plsa_1;

#line 1267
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


#line 1284
RestirPick_0 restirDI_0(uint pixel_8, uint recv_1, uint objMat_3, float3 p_9, float3 n_10, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_43)
{

#line 1284
    uint selE_0;

#line 1284
    float q_6;

#line 1284
    float phat_1;

#line 1284
    float selPhat_0;

#line 1284
    float3 selX_0;

#line 1284
    bool hasHistory_1;

    uint w_7 = kernelContext_43->params_0[int(0)];
    uint cur_0 = kernelContext_43->params_0[int(6)] & 1U;
    uint _S307 = kernelContext_43->params_0[int(23)];
    float _S308 = float(max(kernelContext_43->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_43->params_0[int(37)], 1U));



    float3 _S309 = float3(0.0f) ;

#line 1294
    uint selE_1 = 0U;

#line 1294
    float selPhat_1 = 0.0f;

#line 1294
    float3 selX_1 = _S309;

#line 1294
    uint k_2 = 0U;

#line 1294
    float mTotal_2 = 0.0f;

#line 1294
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1296
        if(k_2 < (max(kernelContext_43->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1296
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

#line 1309
            q_6 = kernelContext_43->emitters_0[o_4 + 13U] / area_0;

#line 1309
        }
        else
        {

#line 1309
            q_6 = 0.0f;

#line 1309
        }
        thread float3 wi_3;

#line 1310
        thread float3 g_1;
        thread float dist_1;

#line 1311
        thread float cosi_2;

#line 1311
        thread float plsa_2;

        if(q_6 > 0.0f)
        {

#line 1313
            bool _S310 = restirLight_0(lo_0, recv_1, x_7, p_9, n_10, &wi_3, &dist_1, &cosi_2, &g_1, &plsa_2, kernelContext_43);

#line 1313
            hasHistory_1 = _S310;

#line 1313
        }
        else
        {

#line 1313
            hasHistory_1 = false;

#line 1313
        }

#line 1313
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1315
            float3 _S311 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_43);
            float _S312 = lum_0(_S311 * g_1);

#line 1316
            float _S313 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1316
            phat_1 = _S312 * _S313;

#line 1313
        }
        else
        {

#line 1313
            phat_1 = 0.0f;

#line 1313
        }

#line 1318
        float wgt_1 = phat_1 / max(q_6, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S314 = Rng_next_0(rng_5);

#line 1323
            if((_S314 * wsum_3) < wgt_1)
            {

#line 1323
                selE_0 = lo_0 + 1U;

#line 1323
                selPhat_0 = phat_1;

#line 1323
                selX_0 = x_7;

#line 1323
            }
            else
            {

#line 1323
                selE_0 = selE_1;

#line 1323
                selPhat_0 = selPhat_1;

#line 1323
                selX_0 = selX_1;

#line 1323
            }

#line 1323
            selE_1 = selE_0;

#line 1323
            selPhat_1 = selPhat_0;

#line 1323
            selX_1 = selX_0;

#line 1323
            wsum_2 = wsum_3;

#line 1320
        }

#line 1296
        k_2 = k_2 + 1U;

#line 1296
        mTotal_2 = mTotal_3;

#line 1296
    }

#line 1332
    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1332
        hasHistory_1 = true;

#line 1332
    }
    else
    {

#line 1332
        hasHistory_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1332
    }

#line 1332
    uint k_3;

#line 1332
    bool crossFrame_1;

#line 1332
    bool _S315;

#line 1332
    bool _S316;

#line 1332
    bool _S317;

#line 1332
    int ny_3;

#line 1332
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1335
            crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1335
        }
        else
        {

#line 1335
            crossFrame_1 = false;

#line 1335
        }
        uint _S318 = pixel_8 % w_7;

#line 1336
        int nx_6 = int(_S318);
        uint _S319 = pixel_8 / w_7;

#line 1337
        int ny_4 = int(_S319);



        if(crossFrame_1)
        {

#line 1341
            k_2 = 0U;

#line 1341
        }
        else
        {

#line 1341
            k_2 = kernelContext_43->params_0[int(85)];

#line 1341
        }
        int _S320 = int(kernelContext_43->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1346
        k_3 = 0U;
        for(;;)
        {

#line 1347
            if(k_3 < (1U + k_2))
            {
            }
            else
            {

#line 1347
                break;
            }


            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1353
                thread int dy_2;
                bool _S321 = sampleDiskOffset_0(_S320, &nrng_1, &dx_2, &dy_2);

#line 1354
                if(!_S321)
                {

#line 1355
                    k_3 = k_3 + 1U;

#line 1347
                    continue;
                }

#line 1356
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1358
                    _S315 = true;

#line 1358
                }
                else
                {

#line 1358
                    _S315 = ny_5 < int(0);

#line 1358
                }

#line 1358
                if(_S315)
                {

#line 1358
                    _S316 = true;

#line 1358
                }
                else
                {

#line 1358
                    _S316 = nx_7 >= int(w_7);

#line 1358
                }

#line 1358
                if(_S316)
                {

#line 1358
                    _S317 = true;

#line 1358
                }
                else
                {

#line 1358
                    _S317 = ny_5 >= int(kernelContext_43->params_0[int(1)]);

#line 1358
                }

#line 1358
                if(_S317)
                {

#line 1359
                    k_3 = k_3 + 1U;

#line 1347
                    continue;
                }

#line 1347
                ny_3 = ny_5;

#line 1347
                nx_5 = nx_7;



            }
            else
            {

#line 1351
                ny_3 = ny_4;

#line 1351
                nx_5 = nx_6;

#line 1351
            }

#line 1361
            uint ro_3 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1361
            float _S322 = surf_2->alpha_1;
            if(crossFrame_1)
            {

#line 1362
                _S315 = k_3 == 0U;

#line 1362
            }
            else
            {

#line 1362
                _S315 = false;

#line 1362
            }

#line 1362
            bool _S323 = restirCompatible_0(ro_3, p_9, n_10, pHitT_3, _S322, objMat_3, _S315, kernelContext_43);

#line 1362
            if(!_S323)
            {

#line 1363
                k_3 = k_3 + 1U;

#line 1347
                continue;
            }

#line 1364
            float _S324 = min(*(kernelContext_43->restir_0+(ro_3 + 5U)), _S308);
            if(_S324 <= 0.0f)
            {

#line 1366
                k_3 = k_3 + 1U;

#line 1347
                continue;
            }

#line 1367
            uint ei_0 = (as_type<uint>((*(kernelContext_43->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S324;
            if(ei_0 == 0U)
            {

#line 1369
                mTotal_2 = mTotal_4;
                k_3 = k_3 + 1U;

#line 1347
                continue;
            }

#line 1371
            float3 xc_0 = float3(*(kernelContext_43->restir_0+(ro_3 + 1U)), *(kernelContext_43->restir_0+(ro_3 + 2U)), *(kernelContext_43->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1372
            thread float3 g_2;
            thread float dist_2;

#line 1373
            thread float cosi_3;

#line 1373
            thread float plsa_3;

#line 1373
            bool _S325 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_9, n_10, &wi_4, &dist_2, &cosi_3, &g_2, &plsa_3, kernelContext_43);

            if(_S325)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1377
                float3 _S326 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_43);
                float _S327 = lum_0(_S326 * g_2);

#line 1378
                float _S328 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1378
                q_6 = _S327 * _S328;

#line 1375
            }
            else
            {

#line 1375
                q_6 = 0.0f;

#line 1375
            }

#line 1380
            float wgt_2 = q_6 * *(kernelContext_43->restir_0+(ro_3 + 4U)) * _S324;
            if(wgt_2 > 0.0f)
            {

#line 1381
                _S316 = isfinite(wgt_2);

#line 1381
            }
            else
            {

#line 1381
                _S316 = false;

#line 1381
            }

#line 1381
            if(_S316)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S329 = Rng_next_0(rng_5);

#line 1384
                if((_S329 * wsum_4) < wgt_2)
                {

#line 1384
                    selE_0 = ei_0;

#line 1384
                    phat_1 = q_6;

#line 1384
                    selX_0 = xc_0;

#line 1384
                }
                else
                {

#line 1384
                    selE_0 = selE_1;

#line 1384
                    phat_1 = selPhat_1;

#line 1384
                    selX_0 = selX_1;

#line 1384
                }

#line 1384
                selPhat_0 = wsum_4;

#line 1381
            }
            else
            {

#line 1381
                selE_0 = selE_1;

#line 1381
                phat_1 = selPhat_1;

#line 1381
                selX_0 = selX_1;

#line 1381
                selPhat_0 = wsum_2;

#line 1381
            }

#line 1381
            selE_1 = selE_0;

#line 1381
            selPhat_1 = phat_1;

#line 1381
            selX_1 = selX_0;

#line 1381
            mTotal_2 = mTotal_4;

#line 1381
            wsum_2 = selPhat_0;

#line 1347
            k_3 = k_3 + 1U;

#line 1347
        }

#line 1333
    }

#line 1393
    thread RestirPick_0 r_6;
    if(selE_1 != 0U)
    {

#line 1394
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1394
    }
    else
    {

#line 1394
        crossFrame_1 = false;

#line 1394
    }

#line 1394
    (&r_6)->valid_0 = crossFrame_1;
    (&r_6)->e_1 = selE_1;
    (&r_6)->x_6 = selX_1;
    (&r_6)->W_0 = 0.0f;
    (&r_6)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S330 = selE_1 - 1U;

#line 1401
        thread float3 wi_5;

#line 1401
        thread float3 g_3;
        thread float dist_3;

#line 1402
        thread float cosi_4;

#line 1402
        thread float plsa_4;

#line 1402
        bool _S331 = restirLight_0(_S330, recv_1, selX_1, p_9, n_10, &wi_5, &dist_3, &cosi_4, &g_3, &plsa_4, kernelContext_43);

#line 1402
        bool _S332 = occluded_0(p_9, wi_5, dist_3 * 0.99900001287460327f, kernelContext_43);

        (&r_6)->occ_0 = _S332;
        if(!_S332)
        {

#line 1411
            if(hasHistory_1)
            {
                if(kernelContext_43->params_0[int(6)] == 0U)
                {

#line 1413
                    crossFrame_1 = kernelContext_43->params_0[int(99)] != 0U;

#line 1413
                }
                else
                {

#line 1413
                    crossFrame_1 = false;

#line 1413
                }
                uint _S333 = pixel_8 % w_7;

#line 1414
                int nx_8 = int(_S333);
                uint _S334 = pixel_8 / w_7;

#line 1415
                int ny_6 = int(_S334);
                if(crossFrame_1)
                {

#line 1416
                    k_2 = 0U;

#line 1416
                }
                else
                {

#line 1416
                    k_2 = kernelContext_43->params_0[int(85)];

#line 1416
                }
                int _S335 = int(kernelContext_43->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_8 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1419
                k_3 = 0U;

#line 1419
                q_6 = mInit_0;
                for(;;)
                {

#line 1420
                    if(k_3 < (1U + k_2))
                    {
                    }
                    else
                    {

#line 1420
                        break;
                    }


                    if(k_3 > 0U)
                    {
                        thread int dx_3;

#line 1426
                        thread int dy_3;
                        bool _S336 = sampleDiskOffset_0(_S335, &nrng_2, &dx_3, &dy_3);

#line 1427
                        if(!_S336)
                        {

#line 1428
                            k_3 = k_3 + 1U;

#line 1420
                            continue;
                        }

#line 1429
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1431
                            hasHistory_1 = true;

#line 1431
                        }
                        else
                        {

#line 1431
                            hasHistory_1 = ny_7 < int(0);

#line 1431
                        }

#line 1431
                        if(hasHistory_1)
                        {

#line 1431
                            _S315 = true;

#line 1431
                        }
                        else
                        {

#line 1431
                            _S315 = nx_9 >= int(w_7);

#line 1431
                        }

#line 1431
                        if(_S315)
                        {

#line 1431
                            _S316 = true;

#line 1431
                        }
                        else
                        {

#line 1431
                            _S316 = ny_7 >= int(kernelContext_43->params_0[int(1)]);

#line 1431
                        }

#line 1431
                        if(_S316)
                        {

#line 1432
                            k_3 = k_3 + 1U;

#line 1420
                            continue;
                        }

#line 1420
                        ny_3 = ny_7;

#line 1420
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1424
                        ny_3 = ny_6;

#line 1424
                        nx_5 = nx_8;

#line 1424
                    }

#line 1434
                    uint ro_4 = restirBase_0(uint(ny_3) * w_7 + uint(nx_5), cur_0 ^ 1U);

#line 1434
                    float _S337 = surf_2->alpha_1;
                    if(crossFrame_1)
                    {

#line 1435
                        hasHistory_1 = k_3 == 0U;

#line 1435
                    }
                    else
                    {

#line 1435
                        hasHistory_1 = false;

#line 1435
                    }

#line 1435
                    bool _S338 = restirCompatible_0(ro_4, p_9, n_10, pHitT_3, _S337, objMat_3, hasHistory_1, kernelContext_43);

#line 1435
                    if(!_S338)
                    {

#line 1436
                        k_3 = k_3 + 1U;

#line 1420
                        continue;
                    }

#line 1437
                    float _S339 = min(*(kernelContext_43->restir_0+(ro_4 + 5U)), _S308);
                    if(_S339 <= 0.0f)
                    {

#line 1439
                        k_3 = k_3 + 1U;

#line 1420
                        continue;
                    }

#line 1440
                    if(crossFrame_1)
                    {

#line 1440
                        _S315 = k_3 == 0U;

#line 1440
                    }
                    else
                    {

#line 1440
                        _S315 = false;

#line 1440
                    }

#line 1440
                    if(_S315)
                    {

#line 1440
                        selX_0 = p_9;

#line 1440
                    }
                    else
                    {

#line 1440
                        selX_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 8U)), *(kernelContext_43->restir_0+(ro_4 + 9U)), *(kernelContext_43->restir_0+(ro_4 + 10U)));

#line 1440
                    }
                    if(crossFrame_1)
                    {

#line 1441
                        _S316 = k_3 == 0U;

#line 1441
                    }
                    else
                    {

#line 1441
                        _S316 = false;

#line 1441
                    }

#line 1441
                    float3 qn_0;

#line 1441
                    if(_S316)
                    {

#line 1441
                        qn_0 = n_10;

#line 1441
                    }
                    else
                    {

#line 1441
                        qn_0 = float3(*(kernelContext_43->restir_0+(ro_4 + 11U)), *(kernelContext_43->restir_0+(ro_4 + 12U)), *(kernelContext_43->restir_0+(ro_4 + 13U)));

#line 1441
                    }
                    if((length(selX_0 - p_9)) < 9.9999997473787516e-05f)
                    {

#line 1442
                        q_6 = q_6 + _S339;


                        k_3 = k_3 + 1U;

#line 1420
                        continue;
                    }

#line 1447
                    thread float3 qwi_0;

#line 1447
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1448
                    thread float qcosi_0;

#line 1448
                    thread float qplsa_0;

#line 1448
                    bool _S340 = restirLight_0(_S330, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_43);

                    if(_S340)
                    {

#line 1450
                        bool _S341 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_43);

#line 1450
                        _S317 = !_S341;

#line 1450
                    }
                    else
                    {

#line 1450
                        _S317 = false;

#line 1450
                    }

#line 1449
                    if(_S317)
                    {

#line 1449
                        phat_1 = q_6 + _S339;

#line 1449
                    }
                    else
                    {

#line 1449
                        phat_1 = q_6;

#line 1449
                    }

#line 1449
                    q_6 = phat_1;

#line 1420
                    k_3 = k_3 + 1U;

#line 1420
                }

#line 1411
            }
            else
            {

#line 1411
                q_6 = mInit_0;

#line 1411
            }

#line 1456
            float wOut_0 = wsum_2 / max(q_6 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1457
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1457
            }
            else
            {

#line 1457
                hasHistory_1 = false;

#line 1457
            }

#line 1457
            if(hasHistory_1)
            {

#line 1457
                selPhat_1 = wOut_0;

#line 1457
            }
            else
            {

#line 1457
                selPhat_1 = 0.0f;

#line 1457
            }

#line 1457
            (&r_6)->W_0 = selPhat_1;

#line 1405
        }

#line 1399
    }

#line 1460
    uint co_2 = restirBase_0(pixel_8, cur_0);
    *(kernelContext_43->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_43->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_43->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_43->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S342 = kernelContext_43->restir_0+(co_2 + 4U);

#line 1465
    if((&r_6)->occ_0)
    {

#line 1465
        selPhat_1 = 0.0f;

#line 1465
    }
    else
    {

#line 1465
        selPhat_1 = (&r_6)->W_0;

#line 1465
    }

#line 1465
    *_S342 = selPhat_1;
    *(kernelContext_43->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_6;
}


#line 441
float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_0, float3 thread* le_0, KernelContext_0 thread* kernelContext_44)
{
    uint w_8 = kernelContext_44->params_0[int(24)];
    uint h_8 = kernelContext_44->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_44->envMarginal_0, 0U, h_8, u1_1);
    uint i_6 = sampleAlias_0(kernelContext_44->envCond_0, j_4 * w_8 * 2U, w_8, u2_1);
    float phi_2 = ((float(i_6) + u3_0) / float(w_8) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 449
    float3 _S343 = envTexel_0(i_6, j_4, kernelContext_44);
    *le_0 = _S343;
    float _S344 = lum_0(_S343);

#line 451
    float _S345 = pf_0(26U, kernelContext_44);

#line 451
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


#line 1595
bool shadePath_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_9, uint sampleIdx_1, KernelContext_0 thread* kernelContext_49)
{

#line 1595
    bool _S367;

#line 1595
    uint k_6;

#line 1595
    int chan_1;

#line 1595
    bool _S368;

#line 1595
    bool _S369;

#line 1595
    bool chooseEnv_0;

#line 1595
    bool _S370;

#line 1595
    bool _S371;

#line 1595
    bool suits_0;

#line 1595
    bool track_0;

#line 1595
    float dist_4;

#line 1595
    float vv_0;

#line 1595
    float us_0;

#line 1595
    float _S372;

#line 1595
    float _S373;

#line 1595
    float3 wi_6;

#line 1595
    float3 li_0;

#line 1595
    float3 li_1;

#line 1595
    float _S374 = pf_0(20U, kernelContext_49);

#line 1595
    float _S375 = pf_0(21U, kernelContext_49);

#line 1595
    float _S376 = pf_0(22U, kernelContext_49);

    float3 _S377 = float3(_S374, _S375, _S376);

#line 1597
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1598
        alive_0 = kernelContext_49->params_0[int(28)] != 0U;

#line 1598
    }
    else
    {

#line 1598
        alive_0 = false;

#line 1598
    }
    uint _S378 = kernelContext_49->params_0[int(5)];
    uint emitterCount_0 = kernelContext_49->params_0[int(23)];
    bool hasEnv_0 = kernelContext_49->params_0[int(24)] > 0U;

#line 1601
    float wDist_0;

    if(hasEnv_0)
    {

#line 1603
        if(emitterCount_0 > 0U)
        {

#line 1603
            wDist_0 = 0.5f;

#line 1603
        }
        else
        {

#line 1603
            wDist_0 = 1.0f;

#line 1603
        }

#line 1603
    }
    else
    {

#line 1603
        wDist_0 = 0.0f;

#line 1603
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_0 = st_2->rng_0;

#line 1605
    uint cls_5 = st_2->cls_0;

#line 1605
    float3 dir_4 = st_2->dir_0;

#line 1605
    float3 org_4 = st_2->org_0;

#line 1605
    int chan_2 = st_2->chan_0;

#line 1605
    uint once_0 = 0U;

#line 1605
    float3 thr_1 = st_2->thr_0;

#line 1612
    for(;;)
    {

#line 1612
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1612
            chan_1 = chan_2;

#line 1612
            alive_0 = true;

#line 1612
            break;
        }

#line 1612
        float wB_0;

#line 1612
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1616
                alive_0 = depth_4 == 0U;

#line 1616
            }
            else
            {

#line 1616
                alive_0 = false;

#line 1616
            }

#line 1616
            if(alive_0)
            {

#line 1616
                alive_0 = kernelContext_49->params_0[int(36)] != 0U;

#line 1616
            }
            else
            {

#line 1616
                alive_0 = false;

#line 1616
            }

#line 1616
            if(alive_0)
            {

#line 1616
                restirClear_0(pixel_9, kernelContext_49);

#line 1616
            }


            bool _S379 = depth_4 == 0U;

#line 1619
            if(_S379)
            {

#line 1619
                alive_0 = kernelContext_49->params_0[int(42)] != 0U;

#line 1619
            }
            else
            {

#line 1619
                alive_0 = false;

#line 1619
            }

#line 1619
            if(alive_0)
            {

#line 1619
                chan_1 = chan_2;

#line 1619
                alive_0 = false;


                break;
            }

#line 1622
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * _S377, kernelContext_49);



            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1631
                        alive_0 = depth_4 == 1U;

#line 1631
                    }
                    else
                    {

#line 1631
                        alive_0 = false;

#line 1631
                    }

#line 1631
                    if(alive_0)
                    {

#line 1631
                        wDist_0 = 1.0f;

#line 1631
                    }

#line 1631
                    float _S380 = envPdf_0(dir_4, kernelContext_49);

#line 1631
                    float pl_0 = wDist_0 * _S380;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_0 * pl_0;
                    if(den_0 > 0.0f)
                    {

#line 1633
                        wDist_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1633
                    }
                    else
                    {

#line 1633
                        wDist_0 = 1.0f;

#line 1633
                    }

#line 1633
                    wB_0 = wDist_0;

#line 1629
                }
                else
                {

#line 1629
                    wB_0 = 1.0f;

#line 1629
                }

#line 1635
                if(_S379)
                {

#line 1635
                    float3 _S381 = envRadianceBilinear_0(dir_4, kernelContext_49);

#line 1635
                    envCol_0 = _S381;

#line 1635
                }
                else
                {

#line 1635
                    float3 _S382 = envRadiance_0(dir_4, kernelContext_49);

#line 1635
                    envCol_0 = _S382;

#line 1635
                }

#line 1635
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * envCol_0 * float3(wB_0) , kernelContext_49);

#line 1626
            }

#line 1626
            chan_1 = chan_2;

#line 1626
            alive_0 = false;

#line 1638
            break;
        }

#line 1638
        uint _S383 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S384 = inst_5 + 3U;

#line 1642
        uint instFlags_0 = kernelContext_49->instances_0[_S384] >> 24U;
        bool _S385 = depth_4 == 0U;

#line 1643
        if(_S385)
        {

#line 1643
            _S367 = (instFlags_0 & 32U) != 0U;

#line 1643
        }
        else
        {

#line 1643
            _S367 = false;

#line 1643
        }

#line 1643
        if(_S367)
        {

#line 1643
            chan_1 = chan_2;

#line 1643
            alive_0 = false;



            break;
        }

#line 1647
        uint _S386 = hq_0->prim_0;

        uint tri_3 = kernelContext_49->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_49->instances_0[inst_5];
        uint i0_2 = kernelContext_49->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_49->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_49->indices_0[tri_3 + 2U] + vo_3;

#line 1653
        InstXform_0 _S387 = loadInstXform_0(inst_5 + 4U, kernelContext_49);

#line 1653
        float3 _S388 = vertexPos_0(i0_2, kernelContext_49);

#line 1653
        thread InstXform_0 _S389 = _S387;

#line 1653
        float3 _S390 = xformPoint_0(&_S389, _S388);

#line 1653
        float3 _S391 = vertexPos_0(i1_1, kernelContext_49);

#line 1653
        thread InstXform_0 _S392 = _S387;

#line 1653
        float3 _S393 = xformPoint_0(&_S392, _S391);

#line 1653
        float3 _S394 = vertexPos_0(i2_1, kernelContext_49);

#line 1653
        thread InstXform_0 _S395 = _S387;

#line 1653
        float3 _S396 = xformPoint_0(&_S395, _S394);

#line 1659
        float3 e1_1 = _S393 - _S390;
        float3 e2_1 = _S396 - _S390;
        float3 _S397 = cross(e1_1, e2_1);

#line 1661
        float3 nOut_0 = normalize(_S397);
        float3 wo_2 = - dir_4;
        bool outside_1 = (dot(nOut_0, wo_2)) > 0.0f;
        if(outside_1)
        {

#line 1664
            envCol_0 = nOut_0;

#line 1664
        }
        else
        {

#line 1664
            envCol_0 = - nOut_0;

#line 1664
        }

#line 1664
        float _S398 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_4 + dir_4 * float3(_S398) ;

#line 1667
        float b1_2;

#line 1667
        float b2_2;

#line 1673
        if(hq_0->hasBary_0)
        {

            float _S399 = hq_0->bary_0.y;

#line 1676
            b1_2 = hq_0->bary_0.x;

#line 1676
            b2_2 = _S399;

#line 1673
        }
        else
        {

#line 1680
            float3 e3_0 = hit_1 - _S390;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S400 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S401 = dot(e3_0, e1_1);

#line 1685
            float _S402 = dot(e3_0, e2_1);
            float _S403 = (d11_0 * _S402 - d12_0 * _S401) / _S400;

#line 1686
            b1_2 = (d22_0 * _S401 - d12_0 * _S402) / _S400;

#line 1686
            b2_2 = _S403;

#line 1673
        }

#line 1688
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1688
        bool _S404;

#line 1688
        uint lobeCls_0;

#line 1688
        float3 ns_2;

#line 1688
        float3 p_13;

#line 1688
        float3 n_13;

#line 1688
        float3 albedo_2;

        if(kernelContext_49->params_0[int(81)] != 0U)
        {

#line 1690
            float _S405 = opacityAt_0(_S383, _S386, float2(b1_2, b2_2), kernelContext_49);


            if(_S405 < 1.0f)
            {

#line 1693
                float _S406 = Rng_next_0(&rng_6);

#line 1693
                _S404 = _S406 >= _S405;

#line 1693
            }
            else
            {

#line 1693
                _S404 = false;

#line 1693
            }

#line 1693
            if(_S404)
            {
                uint miPass_0 = kernelContext_49->instances_0[inst_5 + 2U] * 36U;
                float volDens_0 = kernelContext_49->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 1697
                    alive_0 = volDens_0 > 0.0f;

#line 1697
                }
                else
                {

#line 1697
                    alive_0 = false;

#line 1697
                }

#line 1697
                if(alive_0)
                {

#line 1697
                    alive_0 = outside_1;

#line 1697
                }
                else
                {

#line 1697
                    alive_0 = false;

#line 1697
                }

#line 1697
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_49->materials_0[miPass_0 + 28U], kernelContext_49->materials_0[miPass_0 + 29U], kernelContext_49->materials_0[miPass_0 + 30U]);
                    float3 _S407 = float3(1.0f) ;

#line 1700
                    float3 sigmaA_0 = ((_S407 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S408 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1701
                    k_6 = 0U;

#line 1701
                    ns_2 = _S408;

#line 1701
                    wDist_0 = 0.0f;


                    for(;;)
                    {

#line 1704
                        if(k_6 < 6U)
                        {
                        }
                        else
                        {

#line 1704
                            alive_0 = false;

#line 1704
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

#line 1713
                            bool _S409 = ((&wq_0)->next());

#line 1713
                            if(_S409)
                            {
                            }
                            else
                            {

#line 1713
                                break;
                            }

#line 1713
                        }
                        uint _S410 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 1714
                        if(_S410 != 1U)
                        {

#line 1714
                            alive_0 = false;
                            break;
                        }

#line 1716
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_1 = wDist_0 + stepT_0;
                        uint _S411 = ((&wq_0)->get_committed_instance_id());

#line 1718
                        uint _S412 = ((&wq_0)->get_committed_primitive_id());

#line 1718
                        float2 _S413 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 1718
                        float _S414 = opacityAt_0(_S411, _S412, _S413, kernelContext_49);
                        if(_S414 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_4 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_6 = k_6 + 1U;

#line 1722
                            ns_2 = wOrg_0;

#line 1722
                            wDist_0 = wDist_1;

#line 1704
                            continue;
                        }

#line 1704
                        alive_0 = true;

#line 1704
                        wDist_0 = wDist_1;

#line 1725
                        break;
                    }
                    if(alive_0)
                    {

#line 1727
                        p_13 = exp(- sigmaA_0 * float3(wDist_0) );

#line 1727
                    }
                    else
                    {

#line 1727
                        p_13 = float3(0.0f) ;

#line 1727
                    }
                    if(hasEnv_0)
                    {

#line 1728
                        float3 _S415 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_49);

#line 1728
                        n_13 = _S415;

#line 1728
                    }
                    else
                    {

#line 1728
                        n_13 = _S377;

#line 1728
                    }

                    float3 _S416 = float3(0.0f) ;

#line 1730
                    lobeCls_0 = 0U;
                    for(;;)
                    {

#line 1731
                        if(lobeCls_0 < _S378)
                        {
                        }
                        else
                        {

#line 1731
                            albedo_2 = _S416;

#line 1731
                            break;
                        }
                        uint so_1 = lobeCls_0 * 20U;
                        if(kernelContext_49->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 7U])))));
                            float _S417 = sWi_0.y;

#line 1737
                            if(_S417 > 0.0f)
                            {

#line 1737
                                bool _S418 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_49);

#line 1737
                                _S367 = !_S418;

#line 1737
                            }
                            else
                            {

#line 1737
                                _S367 = false;

#line 1737
                            }

#line 1737
                            if(_S367)
                            {

#line 1737
                                albedo_2 = clamp(float3((as_type<float>((kernelContext_49->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_49->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S417)) , _S416, float3(0.2800000011920929f) );

#line 1737
                            }
                            else
                            {

#line 1737
                                albedo_2 = _S416;

#line 1737
                            }

#line 1742
                            break;
                        }

#line 1731
                        lobeCls_0 = lobeCls_0 + 1U;

#line 1731
                    }

#line 1731
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S407 - p_13) * (volAbs_0 * (float3(0.045000001788139343f)  * n_13 + albedo_2)), kernelContext_49);

#line 1747
                    if(!alive_0)
                    {

#line 1747
                        chan_1 = chan_2;

#line 1747
                        alive_0 = false;


                        break;
                    }

#line 1750
                    thr_1 = thr_1 * p_13;

#line 1697
                }

#line 1697
                org_4 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 1697
                chan_1 = chan_2;

#line 1697
                alive_0 = true;

#line 1755
                break;
            }

#line 1690
        }

#line 1758
        float3 _S419 = offsetRayT_0(hit_1, envCol_0, _S398);
        bool _S420 = depth_4 == 1U;

#line 1759
        if(_S420)
        {

#line 1759
            _S404 = st_2->gi_0;

#line 1759
        }
        else
        {

#line 1759
            _S404 = false;

#line 1759
        }

#line 1759
        if(_S404)
        {

            uint _S421 = restirBase_0(pixel_9, kernelContext_49->params_0[int(6)] & 1U);

#line 1762
            k_6 = 0U;
            for(;;)
            {

#line 1763
                if(k_6 < 3U)
                {
                }
                else
                {

#line 1763
                    break;
                }
                *(kernelContext_49->restir_0+(_S421 + 16U + k_6)) = hit_1[k_6];
                *(kernelContext_49->restir_0+(_S421 + 19U + k_6)) = envCol_0[k_6];

#line 1763
                k_6 = k_6 + 1U;

#line 1763
            }

#line 1768
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((1U)));

#line 1759
        }

#line 1759
        float3 _S422 = vertexNormal_0(i0_2, kernelContext_49);

#line 1759
        float3 _S423 = vertexNormal_0(i1_1, kernelContext_49);

#line 1759
        float3 _S424 = vertexNormal_0(i2_1, kernelContext_49);

#line 1759
        float3 _S425 = float3(b0_1) ;

#line 1776
        float3 nsObj_1 = _S425 * _S422 + float3(b1_2)  * _S423 + float3(b2_2)  * _S424;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 1778
            thread InstXform_0 _S426 = _S387;

#line 1778
            NormalXform_0 _S427 = makeNormalXform_0(&_S426);

#line 1778
            thread NormalXform_0 _S428 = _S427;

#line 1778
            float3 _S429 = xformNormal_0(&_S428, _S422);

#line 1778
            thread NormalXform_0 _S430 = _S427;

#line 1778
            float3 _S431 = xformNormal_0(&_S430, _S423);

#line 1778
            thread NormalXform_0 _S432 = _S427;

#line 1778
            float3 _S433 = xformNormal_0(&_S432, _S424);

#line 1784
            float3 ns_3 = normalize(_S425 * _S429 + float3(b1_2)  * _S431 + float3(b2_2)  * _S433);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 1785
                ns_2 = - ns_3;

#line 1785
            }
            else
            {

#line 1785
                ns_2 = ns_3;

#line 1785
            }

#line 1785
            p_13 = offsetRayT_0(shadingPointOffset_0(hit_1, _S390, _S393, _S396, _S429, _S431, _S433, b1_2, b2_2, envCol_0), envCol_0, _S398);

#line 1778
        }
        else
        {

#line 1778
            ns_2 = nOut_0;

#line 1778
            p_13 = _S419;

#line 1778
        }

#line 1790
        if(outside_1)
        {

#line 1790
            n_13 = ns_2;

#line 1790
        }
        else
        {

#line 1790
            n_13 = - ns_2;

#line 1790
        }


        uint _S434 = inst_5 + 2U;

#line 1793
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

#line 1806
        bool _S439;

        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + texAniso_0) > 0U)
        {

#line 1808
            _S439 = true;

#line 1808
        }
        else
        {

#line 1808
            _S439 = aniso_0 > 9.9999997473787516e-05f;

#line 1808
        }

#line 1808
        bool _S440;

#line 1808
        bool _S441;

#line 1808
        bool hasUvTg_0;

#line 1808
        float3 texEmission_0;

#line 1808
        float3 anisoTexVal_0;

#line 1808
        float3 n_14;

#line 1808
        float3 uvTg_0;

#line 1808
        float2 texRM_0;

#line 1808
        if(_S439)
        {
            uint _S442 = 2U * i0_2;

#line 1810
            float2 uv0_2 = float2(kernelContext_49->uvs_0[_S442], kernelContext_49->uvs_0[_S442 + 1U]);
            uint _S443 = 2U * i1_1;
            uint _S444 = 2U * i2_1;
            float2 _S445 = float2(kernelContext_49->uvs_0[_S443], kernelContext_49->uvs_0[_S443 + 1U]) - uv0_2;

#line 1813
            float2 _S446 = float2(kernelContext_49->uvs_0[_S444], kernelContext_49->uvs_0[_S444 + 1U]) - uv0_2;

#line 1813
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S445 + float2(b2_2)  * _S446;


            float _S447 = _S445.x;

#line 1816
            float _S448 = _S446.y;

#line 1816
            float _S449 = _S447 * _S448;

#line 1816
            float _S450 = _S445.y;

#line 1816
            float _S451 = _S446.x;

#line 1816
            float uvPerWorld_0 = sqrt(abs(_S449 - _S450 * _S451) / max(length(_S397), 9.99999968265522539e-21f));
            float _S452 = st_2->pathLen_0;

#line 1817
            float _S453 = pf_0(27U, kernelContext_49);

#line 1817
            float footprint_1 = _S452 * _S453 / max(abs(dot(nOut_0, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

#line 1818
                float3 _S454 = sampleTexture_0(texBase_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1818
                albedo_2 = albedo_3 * _S454;

#line 1818
            }
            else
            {

#line 1818
                albedo_2 = albedo_3;

#line 1818
            }

            if(texMR_0 > 0U)
            {

#line 1820
                float3 _S455 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1820
                texRM_0 = _S455.yz;

#line 1820
            }
            else
            {

#line 1820
                texRM_0 = _S435;

#line 1820
            }

            if(texEm_0 > 0U)
            {

#line 1822
                float3 _S456 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1822
                texEmission_0 = _S456;

#line 1822
            }
            else
            {

#line 1822
                texEmission_0 = _S436;

#line 1822
            }

            if(texAniso_0 > 0U)
            {

#line 1824
                float3 _S457 = sampleTexture_0(texAniso_0 - 1U, uv_2, footprint_1, kernelContext_49);

#line 1824
                anisoTexVal_0 = _S457;

#line 1824
            }
            else
            {

#line 1824
                anisoTexVal_0 = _S437;

#line 1824
            }

            bool _S458 = texNm_1 > 0U;

#line 1826
            if(_S458)
            {

#line 1826
                _S440 = true;

#line 1826
            }
            else
            {

#line 1826
                _S440 = aniso_0 > 9.9999997473787516e-05f;

#line 1826
            }

#line 1826
            if(_S440)
            {

                float det_1 = _S449 - _S451 * _S450;

#line 1829
                float3 _S459 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S448)  - e2_1 * float3(_S450) ) / _S459;
                float3 dPdv_1 = (e2_1 * float3(_S447)  - e1_1 * float3(_S451) ) / _S459;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 1833
                    _S441 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 1833
                }
                else
                {

#line 1833
                    _S441 = false;

#line 1833
                }

#line 1833
                if(_S441)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S458)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 1841
                            n_14 = - bt_2;

#line 1841
                        }
                        else
                        {

#line 1841
                            n_14 = bt_2;

#line 1841
                        }

#line 1841
                        float3 _S460 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_49);

                        float3 nt_1 = _S460 * float3(2.0f)  - float3(1.0f) ;
                        uint _S461 = mi_2 + 14U;

#line 1844
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_49->materials_0[_S461]))  * tg_3 + float3((nt_1.y * kernelContext_49->materials_0[_S461]))  * n_14 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 1845
                            uvTg_0 = ns_4;

#line 1845
                        }
                        else
                        {

#line 1845
                            uvTg_0 = - ns_4;

#line 1845
                        }

#line 1845
                        n_14 = uvTg_0;

#line 1838
                    }
                    else
                    {

#line 1838
                        n_14 = n_13;

#line 1838
                    }

#line 1838
                    hasUvTg_0 = true;

#line 1838
                    uvTg_0 = tg_3;

#line 1833
                }
                else
                {

#line 1833
                    n_14 = n_13;

#line 1833
                    hasUvTg_0 = false;

#line 1833
                    uvTg_0 = _S438;

#line 1833
                }

#line 1826
            }
            else
            {

#line 1826
                n_14 = n_13;

#line 1826
                hasUvTg_0 = false;

#line 1826
                uvTg_0 = _S438;

#line 1826
            }

#line 1808
        }
        else
        {

#line 1808
            n_14 = n_13;

#line 1808
            texEmission_0 = _S436;

#line 1808
            texRM_0 = _S435;

#line 1808
            hasUvTg_0 = false;

#line 1808
            uvTg_0 = _S438;

#line 1808
            anisoTexVal_0 = _S437;

#line 1808
            albedo_2 = albedo_3;

#line 1808
        }

#line 1852
        float woN_0 = dot(n_14, wo_2);

#line 1852
        float3 n_15;
        if(woN_0 < 0.05000000074505806f)
        {

#line 1853
            n_15 = normalize(n_14 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 1853
        }
        else
        {

#line 1853
            n_15 = n_14;

#line 1853
        }


        float3 _S462 = float3(kernelContext_49->materials_0[mi_2 + 3U], kernelContext_49->materials_0[mi_2 + 4U], kernelContext_49->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 1858
            uint _S463 = emitMask_0(_S383, kernelContext_49);

#line 1858
            uint _S464 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_49);

#line 1858
            _S440 = (_S463 & _S464) == 0U;

#line 1858
        }
        else
        {

#line 1858
            _S440 = false;

#line 1858
        }

#line 1858
        float3 le_1;

#line 1858
        if(_S440)
        {

#line 1858
            le_1 = _S438;

#line 1858
        }
        else
        {

#line 1858
            le_1 = _S462;

#line 1858
        }

#line 1858
        float3 _S465 = float3(0.0f) ;

#line 1858
        float eta_2;

        if(any(le_1 > _S465))
        {

            uint eb_0 = kernelContext_49->instances_0[_S384] & 16777215U;

            if(eb_0 != 0U)
            {
                uint e_2 = (eb_0 - 1U + _S386) * 16U;
                float _S466 = max(abs(dot(nOut_0, dir_4)), 9.9999997473787516e-05f);
                float _S467 = areaSpreadFactor_0(_S466, kernelContext_49->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1872
                        _S441 = _S420;

#line 1872
                    }
                    else
                    {

#line 1872
                        _S441 = false;

#line 1872
                    }

#line 1872
                    if(_S441)
                    {

#line 1872
                        wB_0 = 1.0f;

#line 1872
                    }
                    else
                    {

#line 1872
                        wB_0 = 1.0f - wDist_0;

#line 1872
                    }

#line 1872
                    float pl_1 = wB_0 * kernelContext_49->emitters_0[e_2 + 13U] * _S398 * _S398 / (kernelContext_49->emitters_0[e_2 + 12U] * _S466);

#line 1872
                    wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1);

#line 1870
                }
                else
                {

#line 1870
                    wB_0 = 1.0f;

#line 1870
                }

#line 1862
                float _S468 = wB_0;

#line 1862
                wB_0 = _S467;

#line 1862
                eta_2 = _S468;


            }
            else
            {

#line 1865
                wB_0 = 1.0f;

#line 1865
                eta_2 = 1.0f;

#line 1865
            }

#line 1877
            float3 _S469 = thr_1 * (le_1 * float3(wB_0) ) * float3(eta_2) ;

#line 1877
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S469, kernelContext_49);
            if(_S420)
            {

#line 1878
                _S441 = st_2->gi_0;

#line 1878
            }
            else
            {

#line 1878
                _S441 = false;

#line 1878
            }

#line 1878
            if(_S441)
            {


                uint _S470 = restirScratch_0(pixel_9) + 18U;

#line 1882
                k_6 = 0U;
                for(;;)
                {

#line 1883
                    if(k_6 < 3U)
                    {
                    }
                    else
                    {

#line 1883
                        break;
                    }

#line 1884
                    float device* _S471 = kernelContext_49->restir_0+(_S470 + k_6);

#line 1884
                    *_S471 = *_S471 + _S469[k_6];

#line 1883
                    k_6 = k_6 + 1U;

#line 1883
                }

#line 1878
            }

#line 1860
        }

#line 1887
        float metallic_1 = kernelContext_49->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_49->materials_0[mi_2 + 7U] * texRM_0.x;
        float transmission_2 = kernelContext_49->materials_0[mi_2 + 8U];
        float ior_2 = kernelContext_49->materials_0[mi_2 + 9U];
        float dispersion_0 = kernelContext_49->materials_0[mi_2 + 21U];
        if(dispersion_0 > 0.0f)
        {

#line 1892
            _S441 = transmission_2 > 0.0f;

#line 1892
        }
        else
        {

#line 1892
            _S441 = false;

#line 1892
        }

#line 1892
        float sss_0;

#line 1892
        float3 thr_2;

#line 1892
        if(_S441)
        {


            if(chan_2 < int(0))
            {
                float _S472 = Rng_next_0(&rng_6);

#line 1898
                int _S473 = min(int(_S472 * 3.0f), int(2));
                if(_S473 == int(0))
                {

#line 1899
                    wB_0 = 1.0f;

#line 1899
                }
                else
                {

#line 1899
                    wB_0 = 0.0f;

#line 1899
                }

#line 1899
                if(_S473 == int(1))
                {

#line 1899
                    eta_2 = 1.0f;

#line 1899
                }
                else
                {

#line 1899
                    eta_2 = 0.0f;

#line 1899
                }

#line 1899
                if(_S473 == int(2))
                {

#line 1899
                    sss_0 = 1.0f;

#line 1899
                }
                else
                {

#line 1899
                    sss_0 = 0.0f;

#line 1899
                }

#line 1899
                float3 thr_3 = thr_1 * (float3(3.0f)  * float3(wB_0, eta_2, sss_0));

#line 1899
                chan_1 = _S473;

#line 1899
                thr_2 = thr_3;

#line 1896
            }
            else
            {

#line 1896
                chan_1 = chan_2;

#line 1896
                thr_2 = thr_1;

#line 1896
            }

#line 1896
            wB_0 = max(ior_2 + float(chan_1 - int(1)) * (ior_2 - 1.0f) * 0.02500000037252903f * dispersion_0, 1.0f);

#line 1892
        }
        else
        {

#line 1892
            wB_0 = ior_2;

#line 1892
            chan_1 = chan_2;

#line 1892
            thr_2 = thr_1;

#line 1892
        }

#line 1892
        bool _S474;

#line 1905
        if(_S420)
        {

#line 1905
            _S474 = st_2->gi_0;

#line 1905
        }
        else
        {

#line 1905
            _S474 = false;

#line 1905
        }

#line 1905
        bool _S475;

#line 1905
        if(_S474)
        {

#line 1905
            _S475 = transmission_2 > 0.0f;

#line 1905
        }
        else
        {

#line 1905
            _S475 = false;

#line 1905
        }

#line 1905
        if(_S475)
        {

#line 1906
            *(kernelContext_49->restir_0+(restirScratch_0(pixel_9) + 22U)) = (as_type<float>((0U)));

#line 1905
        }

        float _S476 = max(rough_1 * rough_1, 0.0010000000474974513f);
        if(outside_1)
        {

#line 1908
            eta_2 = wB_0;

#line 1908
        }
        else
        {

#line 1908
            eta_2 = 1.0f / wB_0;

#line 1908
        }

        if(sssCompiled_0)
        {

#line 1910
            sss_0 = kernelContext_49->materials_0[mi_2 + 24U];

#line 1910
        }
        else
        {

#line 1910
            sss_0 = 0.0f;

#line 1910
        }

#line 1910
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 1911
            sssRad_1 = float3(kernelContext_49->materials_0[mi_2 + 25U], kernelContext_49->materials_0[mi_2 + 26U], kernelContext_49->materials_0[mi_2 + 27U]);

#line 1911
        }
        else
        {

#line 1911
            sssRad_1 = _S438;

#line 1911
        }
        float _S477 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));

#line 1912
        bool _S478;
        if(sssCompiled_0)
        {

#line 1913
            _S478 = outside_1;

#line 1913
        }
        else
        {

#line 1913
            _S478 = false;

#line 1913
        }

#line 1913
        bool _S479;

#line 1913
        if(_S478)
        {

#line 1913
            _S479 = sss_0 > 0.0010000000474974513f;

#line 1913
        }
        else
        {

#line 1913
            _S479 = false;

#line 1913
        }

#line 1913
        bool _S480;

#line 1913
        if(_S479)
        {

#line 1913
            _S480 = _S477 > 9.9999997473787516e-06f;

#line 1913
        }
        else
        {

#line 1913
            _S480 = false;

#line 1913
        }

#line 1913
        bool _S481;

#line 1913
        if(_S480)
        {

#line 1913
            _S481 = metallic_1 < 0.99900001287460327f;

#line 1913
        }
        else
        {

#line 1913
            _S481 = false;

#line 1913
        }

#line 1913
        bool useRwSss_0;

#line 1913
        if(_S481)
        {

#line 1913
            useRwSss_0 = transmission_2 < 0.99900001287460327f;

#line 1913
        }
        else
        {

#line 1913
            useRwSss_0 = false;

#line 1913
        }

#line 1913
        float sssEff_0;
        if(useRwSss_0)
        {

#line 1914
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 1914
        }
        else
        {

#line 1914
            sssEff_0 = 0.0f;

#line 1914
        }

        thread float3 T_2;

#line 1916
        thread float3 B_2;

#line 1916
        float alphaX_1;

#line 1916
        float2 qLobe_0;


        if(aniso_0 > 9.9999997473787516e-05f)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_15 * float3(dot(n_15, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S482 = normalize(tg_4);

#line 1926
                    T_2 = _S482;
                    B_2 = cross(n_15, _S482);

#line 1924
                }
                else
                {

#line 1931
                    basis_0(n_15, &T_2, &B_2);

#line 1924
                }

#line 1921
            }
            else
            {

#line 1936
                basis_0(n_15, &T_2, &B_2);

#line 1921
            }

#line 1938
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S483 = float2(cs_1, sn_0);
            if(texAniso_0 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S484 = mapDir_1.x;

#line 1948
                    float _S485 = mapDir_1.y;

#line 1948
                    qLobe_0 = float2(cs_1 * _S484 - sn_0 * _S485, sn_0 * _S484 + cs_1 * _S485);

#line 1945
                }
                else
                {

#line 1945
                    qLobe_0 = _S483;

#line 1945
                }

#line 1945
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 1941
            }
            else
            {

#line 1941
                qLobe_0 = _S483;

#line 1941
                alphaX_1 = aniso_0;

#line 1941
            }

#line 1952
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_15, tRot_0);

#line 1954
            alphaX_1 = max(mix(_S476, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 1919
        }
        else
        {

#line 1960
            basis_0(n_15, &T_2, &B_2);

#line 1960
            alphaX_1 = _S476;

#line 1919
        }

#line 1962
        float _S486 = max(dot(wo_2, n_15), 9.9999997473787516e-05f);

#line 1962
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S486);
        float fSel_1 = fresnelDielectric_0(_S486, wB_0);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_1 = albedo_2;
        (&surf_3)->metallic_0 = metallic_1;
        (&surf_3)->alpha_1 = _S476;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S476;
        (&surf_3)->transmission_1 = transmission_2;
        (&surf_3)->ior_1 = wB_0;
        (&surf_3)->eta_1 = eta_2;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S476 * _S476));

#line 1974
        bool _S487;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1975
            _S487 = transmission_2 < 1.0f;

#line 1975
        }
        else
        {

#line 1975
            _S487 = false;

#line 1975
        }

#line 1975
        float _S488;
        if(_S487)
        {

#line 1976
            float _S489 = ggxAlbedo_0(_S486, alphaEff_0, kernelContext_49);

#line 1976
            _S488 = fSel_1 * _S489;

#line 1976
        }
        else
        {

#line 1976
            _S488 = fSel_1;

#line 1976
        }

#line 1975
        (&surf_3)->fSelEval_0 = _S488;

#line 1980
        (&surf_3)->tComp_0 = 1.0f;

#line 1980
        bool _S490;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1981
            _S490 = transmission_2 > 0.0f;

#line 1981
        }
        else
        {

#line 1981
            _S490 = false;

#line 1981
        }

#line 1981
        bool _S491;

#line 1981
        if(_S490)
        {

#line 1981
            _S491 = rough_1 > 0.0f;

#line 1981
        }
        else
        {

#line 1981
            _S491 = false;

#line 1981
        }

#line 1981
        if(_S491)
        {

#line 1981
            float _S492 = dielectricAlbedo_0(_S486, rough_1, wB_0, outside_1, kernelContext_49);
            (&surf_3)->tComp_0 = 1.0f / max(_S492, 0.10000000149011612f);

#line 1981
        }

#line 1981
        float _S493;


        if(outside_1)
        {

#line 1984
            _S493 = kernelContext_49->materials_0[mi_2 + 15U];

#line 1984
        }
        else
        {

#line 1984
            _S493 = 0.0f;

#line 1984
        }

#line 1984
        (&surf_3)->coat_0 = _S493;
        uint _S494 = mi_2 + 16U;

#line 1985
        (&surf_3)->coatAlpha_0 = max(kernelContext_49->materials_0[_S494] * kernelContext_49->materials_0[_S494], 0.0010000000474974513f);
        float coatF_0 = fresnelDielectric_0(_S486, 1.5f);
        (&surf_3)->coatP_0 = _S493 * coatF_0;

#line 1987
        bool _S495;
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 1988
            _S495 = ((&surf_3)->coat_0) > 0.0f;

#line 1988
        }
        else
        {

#line 1988
            _S495 = false;

#line 1988
        }

#line 1988
        float _S496;
        if(_S495)
        {

#line 1989
            float _S497 = ggxAlbedo_0(_S486, (&surf_3)->coatAlpha_0, kernelContext_49);

#line 1989
            _S496 = (&surf_3)->coatP_0 * _S497;

#line 1989
        }
        else
        {

#line 1989
            _S496 = (&surf_3)->coatP_0;

#line 1989
        }

#line 1988
        (&surf_3)->coatAtten_0 = _S496;

#line 1988
        float3 _S498;


        if(outside_1)
        {

#line 1991
            _S498 = float3(kernelContext_49->materials_0[mi_2 + 18U], kernelContext_49->materials_0[mi_2 + 19U], kernelContext_49->materials_0[mi_2 + 20U]);

#line 1991
        }
        else
        {

#line 1991
            _S498 = _S438;

#line 1991
        }

#line 1991
        (&surf_3)->sheenColor_0 = _S498;
        float _S499 = max(_S498.x, max(_S498.y, _S498.z));
        float _S500 = max(kernelContext_49->materials_0[mi_2 + 17U], 0.070000000298023224f);
        (&surf_3)->sheenAlpha_0 = _S500 * _S500;

#line 1994
        float _S501;
        if(_S499 > 0.0f)
        {

#line 1995
            float _S502 = sheenAlbedo_0(_S486, _S500, kernelContext_49);

#line 1995
            _S501 = _S499 * _S502;

#line 1995
        }
        else
        {

#line 1995
            _S501 = 0.0f;

#line 1995
        }

#line 1995
        (&surf_3)->sheenP_0 = _S501;

#line 1995
        bool _S503;

#line 2002
        if(sssCompiled_0)
        {

#line 2002
            _S503 = sssEff_0 > 0.0f;

#line 2002
        }
        else
        {

#line 2002
            _S503 = false;

#line 2002
        }

#line 2002
        float metallic_2;

#line 2002
        float transmission_3;

#line 2002
        float diffSurfaceShare_0;

#line 2002
        float neeSurfaceScale_0;

#line 2002
        float fSel_2;

#line 2002
        float pSssBranch_0;

#line 2002
        float3 p_14;

#line 2002
        float3 n_16;

#line 2002
        float3 woL_8;

#line 2002
        float3 ng_2;

#line 2002
        float3 hit_2;

#line 2002
        float3 thr_4;

#line 2002
        float3 albedo_4;

#line 2002
        if(_S503)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_1) * (1.0f - transmission_2) * (1.0f - fSel_1) * sssEff_0;
            float _S504 = Rng_next_0(&rng_6);

#line 2006
            if(_S504 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2008
                thread float3 ngExit_1;

#line 2008
                thread float3 nExit_1;

#line 2008
                thread float3 rwThr_1;

#line 2008
                bool _S505 = randomWalkSss_0(_S383, hit_1, envCol_0, albedo_2, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_49);
                if(!_S505)
                {

#line 2009
                    alive_0 = false;

#line 2009
                    thr_1 = thr_2;
                    break;
                }


                float3 _S506 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S507 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2022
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

#line 2031
                metallic_2 = 0.0f;

#line 2031
                transmission_3 = 0.0f;

#line 2031
                p_14 = _S506;

#line 2031
                n_16 = nExit_1;

#line 2031
                woL_8 = _S507;

#line 2031
                diffSurfaceShare_0 = 1.0f;

#line 2031
                neeSurfaceScale_0 = 1.0f;

#line 2031
                ng_2 = ngExit_1;

#line 2031
                hit_2 = pExit_1;

#line 2031
                fSel_2 = 0.0f;

#line 2031
                pSssBranch_0 = 0.0f;

#line 2031
                thr_4 = thr_5;

#line 2031
                albedo_4 = _S436;

#line 2006
            }
            else
            {

#line 2036
                float _S508 = 1.0f - sssEff_0;
                float _S509 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2037
                metallic_2 = metallic_1;

#line 2037
                transmission_3 = transmission_2;

#line 2037
                p_14 = p_13;

#line 2037
                n_16 = n_15;

#line 2037
                woL_8 = woL_7;

#line 2037
                diffSurfaceShare_0 = _S508;

#line 2037
                neeSurfaceScale_0 = _S509;

#line 2037
                ng_2 = envCol_0;

#line 2037
                hit_2 = hit_1;

#line 2037
                fSel_2 = fSel_1;

#line 2037
                pSssBranch_0 = pSssBranch_1;

#line 2037
                thr_4 = thr_2;

#line 2037
                albedo_4 = albedo_2;

#line 2006
            }

#line 2002
        }
        else
        {

#line 2002
            metallic_2 = metallic_1;

#line 2002
            transmission_3 = transmission_2;

#line 2002
            p_14 = p_13;

#line 2002
            n_16 = n_15;

#line 2002
            woL_8 = woL_7;

#line 2002
            diffSurfaceShare_0 = 1.0f;

#line 2002
            neeSurfaceScale_0 = 1.0f;

#line 2002
            ng_2 = envCol_0;

#line 2002
            hit_2 = hit_1;

#line 2002
            fSel_2 = fSel_1;

#line 2002
            pSssBranch_0 = 0.0f;

#line 2002
            thr_4 = thr_2;

#line 2002
            albedo_4 = albedo_2;

#line 2002
        }

#line 2002
        bool _S510;

#line 2043
        if(nrcCompiled_0)
        {

#line 2043
            _S510 = kernelContext_49->params_0[int(44)] != 0U;

#line 2043
        }
        else
        {

#line 2043
            _S510 = false;

#line 2043
        }

#line 2043
        bool _S511;

#line 2043
        if(_S510)
        {

#line 2043
            _S511 = _S420;

#line 2043
        }
        else
        {

#line 2043
            _S511 = false;

#line 2043
        }

#line 2043
        bool _S512;

#line 2043
        if(_S511)
        {

#line 2043
            _S512 = cls_5 == 0U;

#line 2043
        }
        else
        {

#line 2043
            _S512 = false;

#line 2043
        }

#line 2043
        bool _S513;

#line 2043
        if(_S512)
        {

#line 2043
            _S513 = !st_2->gi_0;

#line 2043
        }
        else
        {

#line 2043
            _S513 = false;

#line 2043
        }

#line 2043
        bool _S514;

#line 2043
        if(_S513)
        {

#line 2043
            bool _S515 = nrcFallback_0(pixel_9, kernelContext_49);

#line 2043
            _S514 = !_S515;

#line 2043
        }
        else
        {

#line 2043
            _S514 = false;

#line 2043
        }

#line 2043
        bool _S516;
        if(_S514)
        {

#line 2044
            _S516 = metallic_2 == 0.0f;

#line 2044
        }
        else
        {

#line 2044
            _S516 = false;

#line 2044
        }

#line 2044
        bool _S517;

#line 2044
        if(_S516)
        {

#line 2044
            _S517 = transmission_3 == 0.0f;

#line 2044
        }
        else
        {

#line 2044
            _S517 = false;

#line 2044
        }

#line 2044
        bool _S518;

#line 2044
        if(_S517)
        {

#line 2044
            _S518 = ((&surf_3)->coat_0) == 0.0f;

#line 2044
        }
        else
        {

#line 2044
            _S518 = false;

#line 2044
        }

#line 2044
        bool _S519;

#line 2044
        if(_S518)
        {

#line 2044
            _S519 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2044
        }
        else
        {

#line 2044
            _S519 = false;

#line 2044
        }

#line 2044
        bool nrcCut_0;

#line 2044
        if(_S519)
        {

#line 2044
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2044
        }
        else
        {

#line 2044
            nrcCut_0 = false;

#line 2044
        }

#line 2044
        k_6 = 0U;



        for(;;)
        {

#line 2048
            if(k_6 < _S378)
            {
            }
            else
            {

#line 2048
                break;
            }
            uint o_6 = k_6 * 20U;
            float3 col_0 = float3((as_type<float>((kernelContext_49->lights_0[o_6 + 1U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 2U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 3U])))) * float3((as_type<float>((kernelContext_49->lights_0[o_6 + 4U])))) ;
            float3 vec_0 = float3((as_type<float>((kernelContext_49->lights_0[o_6 + 5U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 6U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 7U]))));

            bool virt_0 = kernelContext_49->lights_0[o_6] == 3U;
            if(virt_0)
            {

#line 2055
                if(alive_0)
                {

#line 2055
                    _S368 = _S385;

#line 2055
                }
                else
                {

#line 2055
                    _S368 = false;

#line 2055
                }

#line 2055
                _S368 = !_S368;

#line 2055
            }
            else
            {

#line 2055
                _S368 = false;

#line 2055
            }

#line 2055
            if(_S368)
            {

#line 2056
                k_6 = k_6 + 1U;

#line 2048
                continue;
            }

#line 2058
            uint _S520 = kernelContext_49->lights_0[o_6 + 14U];

#line 2058
            uint _S521 = recvMask_0(_S383, kernelContext_49);

#line 2058
            if((_S520 & _S521) == 0U)
            {

#line 2059
                k_6 = k_6 + 1U;

#line 2048
                continue;
            }

#line 2060
            float lRadius_0 = (as_type<float>((kernelContext_49->lights_0[o_6 + 16U])));



            if(kernelContext_49->lights_0[o_6] == 1U)
            {

#line 2064
                _S369 = true;

#line 2064
            }
            else
            {

#line 2064
                _S369 = virt_0;

#line 2064
            }

#line 2064
            if(_S369)
            {
                float3 wi_7 = - normalize(vec_0);
                if(kernelContext_49->lights_0[o_6] == 1U)
                {

#line 2067
                    chooseEnv_0 = lRadius_0 > 9.9999997473787516e-06f;

#line 2067
                }
                else
                {

#line 2067
                    chooseEnv_0 = false;

#line 2067
                }

#line 2067
                if(chooseEnv_0)
                {
                    float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                    float u1_4 = Rng_next_0(&rng_6);
                    float u2_4 = Rng_next_0(&rng_6);
                    float cosT_3 = mix(cosMax_0, 1.0f, u1_4);
                    float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                    float phi_4 = 6.2831854820251465f * u2_4;
                    thread float3 lt_0;

#line 2075
                    thread float3 lb_0;
                    basis_0(wi_7, &lt_0, &lb_0);

#line 2076
                    wi_6 = normalize(lt_0 * float3((cos(phi_4) * sinT_1))  + lb_0 * float3((sin(phi_4) * sinT_1))  + wi_7 * float3(cosT_3) );

#line 2067
                }
                else
                {

#line 2067
                    wi_6 = wi_7;

#line 2067
                }

#line 2067
                dist_4 = 1.00000001504746622e+30f;

#line 2067
                li_0 = col_0;

#line 2064
            }
            else
            {

#line 2084
                float3 toL_1 = vec_0 - p_14;
                float _S522 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                float dist_5 = sqrt(_S522);
                float3 wi_8 = toL_1 / float3(dist_5) ;
                if(lRadius_0 > 9.9999997473787516e-06f)
                {

#line 2088
                    chooseEnv_0 = dist_5 > lRadius_0;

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
                    float _S523 = Rng_next_0(&rng_6);

#line 2090
                    float r_8 = lRadius_0 * sqrt(_S523);
                    float _S524 = Rng_next_0(&rng_6);

#line 2091
                    float phi_5 = 6.2831854820251465f * _S524;
                    thread float3 lt_1;

#line 2092
                    thread float3 lb_1;
                    basis_0(wi_8, &lt_1, &lb_1);

                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_5))  + lb_1 * float3(sin(phi_5)) ) * float3(r_8)  - p_14;

                    float dist_6 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2097
                    wi_6 = toS_0 / float3(dist_6) ;

#line 2097
                    dist_4 = dist_6;

#line 2088
                }
                else
                {

#line 2088
                    wi_6 = wi_8;

#line 2088
                    dist_4 = dist_5;

#line 2088
                }

#line 2100
                float3 li_2 = col_0 / float3(_S522) ;
                uint _S525 = o_6 + 15U;

#line 2101
                if(kernelContext_49->lights_0[_S525] != 0U)
                {

#line 2101
                    float _S526 = iesFactor_0(kernelContext_49->lights_0[_S525] - 1U, - wi_6, kernelContext_49);

#line 2101
                    li_0 = li_2 * float3(_S526) ;

#line 2101
                }
                else
                {

#line 2101
                    li_0 = li_2;

#line 2101
                }

                if(kernelContext_49->lights_0[o_6] == 2U)
                {

                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_49->lights_0[o_6 + 8U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 9U]))), (as_type<float>((kernelContext_49->lights_0[o_6 + 10U])))), - wi_6) * (as_type<float>((kernelContext_49->lights_0[o_6 + 11U]))) + (as_type<float>((kernelContext_49->lights_0[o_6 + 12U]))));

#line 2106
                    li_1 = li_0 * float3((att_0 * att_0)) ;

#line 2103
                }
                else
                {

#line 2103
                    li_1 = li_0;

#line 2103
                }

#line 2103
                li_0 = li_1;

#line 2064
            }

#line 2110
            float c_12 = dot(n_16, wi_6);
            if(c_12 > 0.0f)
            {

#line 2111
                bool _S527 = occluded_0(p_14, wi_6, dist_4 - 0.0010000000474974513f, kernelContext_49);


                if(alive_0)
                {

#line 2114
                    track_0 = _S385;

#line 2114
                }
                else
                {

#line 2114
                    track_0 = false;

#line 2114
                }
                bool _S528 = !_S527;

#line 2115
                if(_S528)
                {

#line 2115
                    chooseEnv_0 = true;

#line 2115
                }
                else
                {

#line 2115
                    chooseEnv_0 = track_0;

#line 2115
                }

#line 2115
                if(chooseEnv_0)
                {
                    float3 _S529 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2117
                    thread Surface_0 _S530 = surf_3;

#line 2117
                    Lobes_0 _S531 = evalLobes_0(&_S530, woL_8, _S529, kernelContext_49);

#line 2117
                    thread Lobes_0 l_4 = _S531;
                    float3 _S532 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2118
                    (&l_4)->diffuse_0 = _S532;
                    float3 cd_1 = thr_4 * _S532 * li_0 * float3(neeSurfaceScale_0) ;
                    float3 cs_2 = thr_4 * (&l_4)->specular_1 * li_0 * float3(neeSurfaceScale_0) ;
                    if(_S528)
                    {

#line 2121
                        _S370 = !virt_0;

#line 2121
                    }
                    else
                    {

#line 2121
                        _S370 = false;

#line 2121
                    }

#line 2121
                    if(_S370)
                    {

#line 2121
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_49);

#line 2121
                    }

                    if(track_0)
                    {
                        if(virt_0)
                        {

#line 2125
                            vv_0 = 0.0f;

#line 2125
                        }
                        else
                        {

#line 2125
                            vv_0 = lum_0(cd_1 + cs_2);

#line 2125
                        }
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                        if(_S527)
                        {

#line 2127
                            us_0 = 0.0f;

#line 2127
                        }
                        else
                        {

#line 2127
                            us_0 = vv_0;

#line 2127
                        }

#line 2127
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        uint _S533 = kernelContext_49->lights_0[o_6 + 13U];

#line 2128
                        float3 _S534 = float3(c_12) ;

#line 2128
                        float3 _S535 = cd_1 / _S534;

#line 2128
                        float3 _S536 = cs_2 / _S534;

#line 2128
                        if(_S527)
                        {

#line 2128
                            _S372 = 0.0f;

#line 2128
                        }
                        else
                        {

#line 2128
                            _S372 = 1.0f;

#line 2128
                        }

#line 2128
                        if(_S527)
                        {

#line 2128
                            _S373 = 0.0f;

#line 2128
                        }
                        else
                        {

#line 2128
                            _S373 = c_12;

#line 2128
                        }

#line 2128
                        addSlot_0(pixel_9, _S533, _S535, _S536, wi_6, _S372, _S373, kernelContext_49);

#line 2123
                    }

#line 2115
                }

#line 2111
            }
            else
            {

#line 2132
                if(!virt_0)
                {

#line 2132
                    chooseEnv_0 = transmission_3 > 0.0f;

#line 2132
                }
                else
                {

#line 2132
                    chooseEnv_0 = false;

#line 2132
                }

#line 2132
                if(chooseEnv_0)
                {

#line 2132
                    _S370 = metallic_2 < 1.0f;

#line 2132
                }
                else
                {

#line 2132
                    _S370 = false;

#line 2132
                }

#line 2132
                if(_S370)
                {

#line 2132
                    _S371 = _S476 >= 0.0020000000949949026f;

#line 2132
                }
                else
                {

#line 2132
                    _S371 = false;

#line 2132
                }

#line 2132
                if(_S371)
                {

#line 2132
                    suits_0 = (dot(ng_2, wi_6)) < 0.0f;

#line 2132
                }
                else
                {

#line 2132
                    suits_0 = false;

#line 2132
                }

#line 2132
                if(suits_0)
                {

#line 2132
                    bool _S537 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S398), wi_6, dist_4 - 0.0010000000474974513f, kernelContext_49);


                    if(!_S537)
                    {
                        float3 _S538 = float3(dot(wi_6, T_2), dot(wi_6, B_2), c_12);

#line 2137
                        thread Surface_0 _S539 = surf_3;

#line 2137
                        float3 _S540 = evalTransmissive_0(&_S539, woL_8, _S538);
                        float3 ct_0 = thr_4 * _S540 * li_0 * float3(neeSurfaceScale_0) ;
                        if(any(ct_0 > _S465))
                        {

#line 2140
                            if(_S385)
                            {

#line 2140
                                lobeCls_0 = 2U;

#line 2140
                            }
                            else
                            {

#line 2140
                                lobeCls_0 = cls_5;

#line 2140
                            }

#line 2140
                            Parts_add_0(&st_2->parts_0, depth_4, lobeCls_0, ct_0, kernelContext_49);

#line 2139
                        }

#line 2135
                    }

#line 2132
                }

#line 2111
            }

#line 2048
            k_6 = k_6 + 1U;

#line 2048
        }

#line 2148
        uint _S541 = _S383 + 1U;

#line 2148
        uint objMat_4 = packObjMat_0(_S541, kernelContext_49->instances_0[_S434] + 1U);

#line 2148
        float _S542 = pf_0(11U, kernelContext_49);

#line 2148
        float _S543 = pf_0(15U, kernelContext_49);

#line 2148
        float _S544 = pf_0(19U, kernelContext_49);
        float3 camOrg_0 = float3(_S542, _S543, _S544);

#line 2149
        float _S545 = pf_0(10U, kernelContext_49);

#line 2149
        float _S546 = pf_0(14U, kernelContext_49);

#line 2149
        float _S547 = pf_0(18U, kernelContext_49);

        float _S548 = max(dot(p_14 - camOrg_0, - float3(_S545, _S546, _S547)), 0.0f);
        if(restirCompiled_0)
        {

#line 2152
            _S368 = _S385;

#line 2152
        }
        else
        {

#line 2152
            _S368 = false;

#line 2152
        }

#line 2152
        if(_S368)
        {

#line 2152
            _S369 = kernelContext_49->params_0[int(36)] != 0U;

#line 2152
        }
        else
        {

#line 2152
            _S369 = false;

#line 2152
        }

#line 2152
        bool _S549;

#line 2152
        bool reDI_0;

#line 2152
        bool ok_0;

#line 2152
        if(_S369)
        {

#line 2152
            float _S550 = pf_0(3U, kernelContext_49);

            if(_S550 == 0.0f)
            {

#line 2154
                chooseEnv_0 = transmission_3 == 0.0f;

#line 2154
            }
            else
            {

#line 2154
                chooseEnv_0 = false;

#line 2154
            }

#line 2154
            if(chooseEnv_0)
            {

#line 2154
                _S370 = sssEff_0 <= 0.0099999997764825821f;

#line 2154
            }
            else
            {

#line 2154
                _S370 = false;

#line 2154
            }

#line 2154
            if(_S370)
            {

#line 2154
                _S371 = ((&surf_3)->alpha_1) >= 0.15000000596046448f;

#line 2154
            }
            else
            {

#line 2154
                _S371 = false;

#line 2154
            }
            if(_S371)
            {

#line 2155
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2155
                    suits_0 = true;

#line 2155
                }
                else
                {

#line 2155
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2155
                }

#line 2155
            }
            else
            {

#line 2155
                suits_0 = false;

#line 2155
            }
            if(suits_0)
            {

#line 2156
                _S549 = (kernelContext_49->params_0[int(36)] & 1U) != 0U;

#line 2156
            }
            else
            {

#line 2156
                _S549 = false;

#line 2156
            }

#line 2156
            if(_S549)
            {

#line 2156
                reDI_0 = emitterCount_0 > 0U;

#line 2156
            }
            else
            {

#line 2156
                reDI_0 = false;

#line 2156
            }

            if(suits_0)
            {

#line 2158
                ok_0 = (kernelContext_49->params_0[int(36)] & 2U) != 0U;

#line 2158
            }
            else
            {

#line 2158
                ok_0 = false;

#line 2158
            }

#line 2158
            if(ok_0)
            {

#line 2158
                track_0 = !alive_0;

#line 2158
            }
            else
            {

#line 2158
                track_0 = false;

#line 2158
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = track_0;
            if(suits_0)
            {

#line 2161
                restirGbuffer_0(pixel_9, p_14, n_16, _S548, (&surf_3)->alpha_1, objMat_4, kernelContext_49);


                if(track_0)
                {

#line 2164
                    thread Surface_0 _S551 = surf_3;

#line 2164
                    restirGIPrepare_0(pixel_9, objMat_4, p_14, n_16, _S548, &_S551, T_2, B_2, woL_8, &rng_6, kernelContext_49);

#line 2164
                }

#line 2161
            }
            else
            {

#line 2161
                restirClear_0(pixel_9, kernelContext_49);

#line 2161
            }

#line 2152
        }
        else
        {

#line 2152
            reDI_0 = false;

#line 2152
        }

#line 2170
        if(reDI_0)
        {

#line 2170
            uint _S552 = recvMask_0(_S383, kernelContext_49);

#line 2170
            thread Surface_0 _S553 = surf_3;

#line 2170
            RestirPick_0 _S554 = restirDI_0(pixel_9, _S552, objMat_4, p_14, n_16, _S548, &_S553, T_2, B_2, woL_8, &rng_6, kernelContext_49);


            if(_S554.valid_0)
            {


                uint _S555 = _S554.e_1 - 1U;

#line 2177
                uint _S556 = recvMask_0(_S383, kernelContext_49);

#line 2175
                thread float3 wi_9;

#line 2175
                thread float3 g_4;
                thread float dist_7;

#line 2176
                thread float cosi_5;

#line 2176
                thread float plsa_5;

#line 2176
                bool _S557 = restirLight_0(_S555, _S556, _S554.x_6, p_14, n_16, &wi_9, &dist_7, &cosi_5, &g_4, &plsa_5, kernelContext_49);


                bool _S558 = !_S554.occ_0;

#line 2179
                if(_S558)
                {

#line 2179
                    chooseEnv_0 = true;

#line 2179
                }
                else
                {

#line 2179
                    chooseEnv_0 = alive_0;

#line 2179
                }

#line 2179
                if(chooseEnv_0)
                {
                    float3 wiL_7 = float3(dot(wi_9, T_2), dot(wi_9, B_2), cosi_5);

#line 2181
                    thread Surface_0 _S559 = surf_3;

#line 2181
                    float _S560 = restirMis_0(&_S559, woL_8, wiL_7, plsa_5);

#line 2181
                    thread Surface_0 _S561 = surf_3;

#line 2181
                    Lobes_0 _S562 = evalLobes_0(&_S561, woL_8, wiL_7, kernelContext_49);

#line 2181
                    float3 _S563 = float3((_S560 * _S554.W_0)) ;


                    float3 cd_2 = thr_4 * _S562.diffuse_0 * g_4 * _S563;
                    float3 cs_3 = thr_4 * _S562.specular_1 * g_4 * _S563;
                    if(_S558)
                    {

#line 2186
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_2 + cs_3, cd_2, cs_3, kernelContext_49);

#line 2186
                    }

                    if(alive_0)
                    {
                        float vv_1 = lum_0(cd_2 + cs_3);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                        if(_S554.occ_0)
                        {

#line 2192
                            dist_4 = 0.0f;

#line 2192
                        }
                        else
                        {

#line 2192
                            dist_4 = vv_1;

#line 2192
                        }

#line 2192
                        st_2->visLit_0 = st_2->visLit_0 + dist_4;
                        float3 _S564 = cd_2 / float3(cosi_5) ;

#line 2193
                        float3 _S565 = cs_3 / float3(cosi_5) ;

#line 2193
                        float3 _S566 = wi_9;

#line 2193
                        if(_S554.occ_0)
                        {

#line 2193
                            vv_0 = 0.0f;

#line 2193
                        }
                        else
                        {

#line 2193
                            vv_0 = 1.0f;

#line 2193
                        }

#line 2193
                        if(_S554.occ_0)
                        {

#line 2193
                            us_0 = 0.0f;

#line 2193
                        }
                        else
                        {

#line 2193
                            us_0 = cosi_5;

#line 2193
                        }

#line 2193
                        addSlot_0(pixel_9, 3U, _S564, _S565, _S566, vv_0, us_0, kernelContext_49);

#line 2188
                    }

#line 2179
                }

#line 2173
            }

#line 2170
        }

#line 2200
        float chooseLight_0 = Rng_next_0(&rng_6);
        if(reDI_0)
        {

#line 2201
            if(hasEnv_0)
            {

#line 2201
                dist_4 = 1.0f;

#line 2201
            }
            else
            {

#line 2201
                dist_4 = 0.0f;

#line 2201
            }

#line 2201
        }
        else
        {

#line 2201
            dist_4 = wDist_0;

#line 2201
        }
        if(hasEnv_0)
        {

#line 2202
            chooseEnv_0 = chooseLight_0 < dist_4;

#line 2202
        }
        else
        {

#line 2202
            chooseEnv_0 = false;

#line 2202
        }
        uint qmcPixelSeed_0 = pixel_9 ^ (kernelContext_49->params_0[int(43)] * 1759714724U);
        if(emitterCount_0 > 0U)
        {

#line 2204
            _S370 = !chooseEnv_0;

#line 2204
        }
        else
        {

#line 2204
            _S370 = false;

#line 2204
        }

#line 2204
        if(_S370)
        {

#line 2204
            _S371 = !reDI_0;

#line 2204
        }
        else
        {

#line 2204
            _S371 = false;

#line 2204
        }

#line 2204
        if(_S371)
        {
            float ue_1 = Rng_next_0(&rng_6);

            if(depth_4 < 2U)
            {

#line 2208
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2208
            }
            else
            {

#line 2209
                float _S567 = Rng_next_0(&rng_6);

#line 2209
                float _S568 = Rng_next_0(&rng_6);

#line 2209
                qLobe_0 = float2(_S567, _S568);

#line 2208
            }


            float ub_1 = qLobe_0.y;

            uint e_3 = sampleAlias_0(kernelContext_49->emitCdf_0, 0U, emitterCount_0, ue_1) * 16U;
            float3 a_9 = float3(kernelContext_49->emitters_0[e_3], kernelContext_49->emitters_0[e_3 + 1U], kernelContext_49->emitters_0[e_3 + 2U]);
            float3 b_3 = float3(kernelContext_49->emitters_0[e_3 + 3U], kernelContext_49->emitters_0[e_3 + 4U], kernelContext_49->emitters_0[e_3 + 5U]);
            float3 c_13 = float3(kernelContext_49->emitters_0[e_3 + 6U], kernelContext_49->emitters_0[e_3 + 7U], kernelContext_49->emitters_0[e_3 + 8U]);
            float su_1 = sqrt(qLobe_0.x);

            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - ub_1)))  + c_13 * float3((su_1 * ub_1))  - p_14;
            float d2_1 = dot(toL_2, toL_2);
            float dist_8 = sqrt(d2_1);
            float3 wi_10 = toL_2 / float3(dist_8) ;
            float cosl_1 = abs(dot(normalize(cross(b_3 - a_9, c_13 - a_9)), wi_10));
            float cosi_6 = dot(n_16, wi_10);
            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_49->emitters_0[e_3 + 15U]);
            if(cosi_6 > 0.0f)
            {

#line 2226
                suits_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2226
            }
            else
            {

#line 2226
                suits_0 = false;

#line 2226
            }

#line 2226
            if(suits_0)
            {

#line 2226
                _S549 = sp_1 > 0.0f;

#line 2226
            }
            else
            {

#line 2226
                _S549 = false;

#line 2226
            }

#line 2226
            if(_S549)
            {

#line 2226
                uint _S569 = (as_type<uint>((kernelContext_49->emitters_0[e_3 + 14U])));

#line 2226
                uint _S570 = recvMask_0(_S383, kernelContext_49);

#line 2226
                ok_0 = (_S569 & _S570) != 0U;

#line 2226
            }
            else
            {

#line 2226
                ok_0 = false;

#line 2226
            }

#line 2226
            if(ok_0)
            {

#line 2226
                bool _S571 = occluded_0(p_14, wi_10, dist_8 * 0.99900001287460327f, kernelContext_49);


                if(alive_0)
                {

#line 2229
                    track_0 = _S385;

#line 2229
                }
                else
                {

#line 2229
                    track_0 = false;

#line 2229
                }
                bool _S572 = !_S571;

#line 2230
                bool _S573;

#line 2230
                if(_S572)
                {

#line 2230
                    _S573 = true;

#line 2230
                }
                else
                {

#line 2230
                    _S573 = track_0;

#line 2230
                }

#line 2230
                if(_S573)
                {
                    float pl_2 = (1.0f - wDist_0) * kernelContext_49->emitters_0[e_3 + 13U] * d2_1 / (kernelContext_49->emitters_0[e_3 + 12U] * cosl_1);
                    float3 wiL_8 = float3(dot(wi_10, T_2), dot(wi_10, B_2), cosi_6);

#line 2233
                    thread Surface_0 _S574 = surf_3;

#line 2233
                    float _S575 = reflectivePdf_0(&_S574, woL_8, wiL_8);

                    if(nrcCut_0)
                    {

#line 2235
                        vv_0 = 1.0f;

#line 2235
                    }
                    else
                    {

#line 2235
                        float _S576 = pl_2 * pl_2;

#line 2235
                        vv_0 = _S576 / (_S576 + _S575 * _S575);

#line 2235
                    }
                    float3 le_2 = float3(kernelContext_49->emitters_0[e_3 + 9U], kernelContext_49->emitters_0[e_3 + 10U], kernelContext_49->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2236
                    thread Surface_0 _S577 = surf_3;

#line 2236
                    Lobes_0 _S578 = evalLobes_0(&_S577, woL_8, wiL_8, kernelContext_49);
                    thread Lobes_0 l_5 = _S578;
                    float3 _S579 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2238
                    (&l_5)->diffuse_0 = _S579;

#line 2238
                    float3 _S580 = float3(pl_2) ;
                    float3 cd_3 = thr_4 * _S579 * le_2 / _S580 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_4 = thr_4 * (&l_5)->specular_1 * le_2 / _S580 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S572)
                    {

#line 2241
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_49);

#line 2241
                    }

                    if(track_0)
                    {
                        float vv_2 = lum_0(cd_3 + cs_4);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                        if(_S571)
                        {

#line 2247
                            us_0 = 0.0f;

#line 2247
                        }
                        else
                        {

#line 2247
                            us_0 = vv_2;

#line 2247
                        }

#line 2247
                        st_2->visLit_0 = st_2->visLit_0 + us_0;

#line 2247
                        float3 _S581 = float3(cosi_6) ;
                        float3 _S582 = cd_3 / _S581;

#line 2248
                        float3 _S583 = cs_4 / _S581;

#line 2248
                        if(_S571)
                        {

#line 2248
                            _S372 = 0.0f;

#line 2248
                        }
                        else
                        {

#line 2248
                            _S372 = 1.0f;

#line 2248
                        }

#line 2248
                        if(_S571)
                        {

#line 2248
                            _S373 = 0.0f;

#line 2248
                        }
                        else
                        {

#line 2248
                            _S373 = cosi_6;

#line 2248
                        }

#line 2248
                        addSlot_0(pixel_9, 3U, _S582, _S583, wi_10, _S372, _S373, kernelContext_49);

#line 2243
                    }

#line 2230
                }

#line 2226
            }

#line 2204
        }

#line 2254
        if(chooseEnv_0)
        {

            if(depth_4 < 2U)
            {

#line 2257
                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2257
            }
            else
            {

#line 2258
                float _S584 = Rng_next_0(&rng_6);

#line 2258
                float _S585 = Rng_next_0(&rng_6);

#line 2258
                qLobe_0 = float2(_S584, _S585);

#line 2257
            }

            float e1_2 = qLobe_0.x;
            float e2_2 = qLobe_0.y;
            float e3_1 = Rng_next_0(&rng_6);
            float e4_0 = Rng_next_0(&rng_6);
            thread float pdfE_0;
            thread float3 leE_0;

#line 2264
            float3 _S586 = envSample_0(e1_2, e2_2, e3_1, e4_0, &pdfE_0, &leE_0, kernelContext_49);

            float cosi_7 = dot(n_16, _S586);
            if(pdfE_0 > 0.0f)
            {

#line 2267
                suits_0 = cosi_7 > 0.0f;

#line 2267
            }
            else
            {

#line 2267
                suits_0 = false;

#line 2267
            }

#line 2267
            if(suits_0)
            {

#line 2267
                bool _S587 = occluded_0(p_14, _S586, 1.00000001504746622e+30f, kernelContext_49);


                if(alive_0)
                {

#line 2270
                    track_0 = _S385;

#line 2270
                }
                else
                {

#line 2270
                    track_0 = false;

#line 2270
                }
                bool _S588 = !_S587;

#line 2271
                if(_S588)
                {

#line 2271
                    _S549 = true;

#line 2271
                }
                else
                {

#line 2271
                    _S549 = track_0;

#line 2271
                }

#line 2271
                if(_S549)
                {
                    float pl_3 = dist_4 * pdfE_0;
                    float3 wiL_9 = float3(dot(_S586, T_2), dot(_S586, B_2), cosi_7);

#line 2274
                    thread Surface_0 _S589 = surf_3;

#line 2274
                    float _S590 = reflectivePdf_0(&_S589, woL_8, wiL_9);

                    if(nrcCut_0)
                    {

#line 2276
                        vv_0 = 1.0f;

#line 2276
                    }
                    else
                    {

#line 2276
                        float _S591 = pl_3 * pl_3;

#line 2276
                        vv_0 = _S591 / (_S591 + _S590 * _S590);

#line 2276
                    }

#line 2276
                    thread Surface_0 _S592 = surf_3;

#line 2276
                    Lobes_0 _S593 = evalLobes_0(&_S592, woL_8, wiL_9, kernelContext_49);
                    thread Lobes_0 l_6 = _S593;
                    float3 _S594 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2278
                    (&l_6)->diffuse_0 = _S594;

#line 2278
                    float3 _S595 = float3(pl_3) ;
                    float3 cd_4 = thr_4 * _S594 * leE_0 / _S595 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    float3 cs_5 = thr_4 * (&l_6)->specular_1 * leE_0 / _S595 * float3(vv_0)  * float3(neeSurfaceScale_0) ;
                    if(_S588)
                    {

#line 2281
                        Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_49);

#line 2281
                    }

                    if(track_0)
                    {
                        float vv_3 = lum_0(cd_4 + cs_5);
                        st_2->visTotal_0 = st_2->visTotal_0 + vv_3;
                        if(_S587)
                        {

#line 2287
                            us_0 = 0.0f;

#line 2287
                        }
                        else
                        {

#line 2287
                            us_0 = vv_3;

#line 2287
                        }

#line 2287
                        st_2->visLit_0 = st_2->visLit_0 + us_0;
                        if(kernelContext_49->params_0[int(41)] == 0U)
                        {

#line 2288
                            float3 _S596 = float3(cosi_7) ;
                            float3 _S597 = cd_4 / _S596;

#line 2289
                            float3 _S598 = cs_5 / _S596;

#line 2289
                            if(_S587)
                            {

#line 2289
                                _S372 = 0.0f;

#line 2289
                            }
                            else
                            {

#line 2289
                                _S372 = 1.0f;

#line 2289
                            }

#line 2289
                            if(_S587)
                            {

#line 2289
                                _S373 = 0.0f;

#line 2289
                            }
                            else
                            {

#line 2289
                                _S373 = cosi_7;

#line 2289
                            }

#line 2289
                            addSlot_0(pixel_9, 3U, _S597, _S598, _S586, _S372, _S373, kernelContext_49);

#line 2288
                        }

#line 2283
                    }

#line 2271
                }

#line 2267
            }

#line 2254
        }

#line 2295
        if(nrcCut_0)
        {

            float3 _S599 = thr_4 * albedo_4 * float3((1.0f - fSel_2)) ;

#line 2298
            float3 _S600 = nrcQuery_0(p_14, n_16, kernelContext_49);

#line 2298
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S599 * _S600, kernelContext_49);

#line 2298
            alive_0 = false;

#line 2298
            thr_1 = thr_4;

            break;
        }



        bool _S601 = depth_4 < 2U;
        if(_S601)
        {

#line 2306
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 2306
        }
        else
        {

#line 2307
            float _S602 = Rng_next_0(&rng_6);

#line 2307
            float _S603 = Rng_next_0(&rng_6);

#line 2307
            qLobe_0 = float2(_S602, _S603);

#line 2306
        }

        float lobe_0 = qLobe_0.x;

#line 2308
        float2 qBsdf_0;

        if(_S601)
        {

#line 2310
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 2310
        }
        else
        {

#line 2311
            float _S604 = Rng_next_0(&rng_6);

#line 2311
            float _S605 = Rng_next_0(&rng_6);

#line 2311
            qBsdf_0 = float2(_S604, _S605);

#line 2310
        }

        float u1_5 = qBsdf_0.x;
        float u2_5 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_2, 9.9999997473787516e-05f);

#line 2322
        if(sssCompiled_0)
        {

#line 2322
            suits_0 = pSssBranch_0 > 0.0f;

#line 2322
        }
        else
        {

#line 2322
            suits_0 = false;

#line 2322
        }

#line 2322
        if(suits_0)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_2;
            float _S606 = pBase_0 * (1.0f - metallic_2);

#line 2330
            float pTrans_0 = _S606 * transmission_3;
            float pSpec_0 = _S606 * (1.0f - transmission_3) * fSel_2;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_9 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_0 = dot(woL_8, h_9);
                float3 wiL_10 = float3((2.0f * woh_0))  * h_9 - woL_8;
                float _S607 = wiL_10.z;
                float3 _S608 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S607, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2339
                ok_0 = _S607 > 0.0f;

#line 2339
                lobeCls_0 = 1U;

#line 2339
                track_0 = false;

#line 2339
                wi_6 = wiL_10;

#line 2339
                li_0 = _S608;

#line 2333
            }
            else
            {

#line 2341
                float _S609 = pCoat_0 + pSheen_0;

#line 2341
                if(uLobe_0 < _S609)
                {
                    float3 wiL_11 = cosineLocal_0(u1_5, u2_5);

                    float _S610 = wiL_11.z;

#line 2345
                    float3 _S611 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S610, normalize(woL_8 + wiL_11).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S610 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2345
                    ok_0 = true;

#line 2345
                    lobeCls_0 = 1U;

#line 2345
                    track_0 = false;

#line 2345
                    wi_6 = wiL_11;

#line 2345
                    li_0 = _S611;

#line 2341
                }
                else
                {



                    float _S612 = _S609 + pMetal_0;

#line 2347
                    if(uLobe_0 < _S612)
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S476, u1_5, u2_5);
                        float woh_1 = dot(woL_8, h_10);
                        float3 wiL_12 = float3((2.0f * woh_1))  * h_10 - woL_8;
                        bool _S613 = (wiL_12.z) > 0.0f;
                        float3 _S614 = schlick_0(albedo_4, woh_1);

#line 2353
                        float _S615 = woL_8.z;

#line 2353
                        thread Surface_0 _S616 = surf_3;

#line 2353
                        float3 _S617 = multiscatterFactor_0(&_S616, _S615, kernelContext_49);

#line 2353
                        float3 _S618 = _S614 * _S617 * float3(G1Aniso_0(wiL_12, alphaX_1, _S476))  * float3(coatBaseScale_0) ;

#line 2353
                        ok_0 = _S613;

#line 2353
                        lobeCls_0 = 1U;

#line 2353
                        track_0 = false;

#line 2353
                        wi_6 = wiL_12;

#line 2353
                        li_0 = _S618;

#line 2347
                    }
                    else
                    {

#line 2355
                        float _S619 = _S612 + pTrans_0;

#line 2355
                        if(uLobe_0 < _S619)
                        {
                            float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S476, u1_5, u2_5);
                            float woh_2 = dot(woL_8, h_11);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_2)))
                            {
                                float3 wiL_13 = float3((2.0f * woh_2))  * h_11 - woL_8;

                                float3 _S620 = float3((G1Aniso_0(wiL_13, alphaX_1, _S476) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2363
                                ok_0 = (wiL_13.z) > 0.0f;

#line 2363
                                lobeCls_0 = 1U;

#line 2363
                                track_0 = false;

#line 2363
                                wi_6 = wiL_13;

#line 2363
                                li_0 = _S620;

#line 2359
                            }
                            else
                            {

#line 2367
                                float r_9 = 1.0f / eta_2;
                                float k_7 = 1.0f - r_9 * r_9 * (1.0f - woh_2 * woh_2);

#line 2368
                                float3 _S621 = float3(r_9) ;
                                float3 wiL_14 = - woL_8 * _S621 + float3((r_9 * woh_2 - sqrt(max(k_7, 0.0f))))  * h_11;
                                if((wiL_14.z) < 0.0f)
                                {

#line 2370
                                    _S549 = k_7 > 0.0f;

#line 2370
                                }
                                else
                                {

#line 2370
                                    _S549 = false;

#line 2370
                                }


                                float3 _S622 = albedo_4 * float3(G1Aniso_0(wiL_14, alphaX_1, _S476))  * _S621 * _S621 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2373
                                ok_0 = _S549;

#line 2373
                                lobeCls_0 = 2U;

#line 2373
                                track_0 = true;

#line 2373
                                wi_6 = wiL_14;

#line 2373
                                li_0 = _S622;

#line 2359
                            }

#line 2355
                        }
                        else
                        {

#line 2376
                            if(uLobe_0 < (_S619 + pSpec_0))
                            {
                                float3 h_12 = sampleVndfAniso_0(woL_8, alphaX_1, _S476, u1_5, u2_5);
                                float woh_3 = dot(woL_8, h_12);
                                float3 wiL_15 = float3((2.0f * woh_3))  * h_12 - woL_8;

                                float3 _S623 = float3((fresnelDielectric_0(woh_3, wB_0) / fSel_2 * G1Aniso_0(wiL_15, alphaX_1, _S476) * coatBaseScale_0)) ;

#line 2382
                                ok_0 = (wiL_15.z) > 0.0f;

#line 2382
                                lobeCls_0 = 1U;

#line 2382
                                wi_6 = wiL_15;

#line 2382
                                li_0 = _S623;

#line 2376
                            }
                            else
                            {

#line 2386
                                float3 _S624 = cosineLocal_0(u1_5, u2_5);
                                float3 _S625 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2387
                                ok_0 = true;

#line 2387
                                lobeCls_0 = 0U;

#line 2387
                                wi_6 = _S624;

#line 2387
                                li_0 = _S625;

#line 2376
                            }

#line 2376
                            track_0 = false;

#line 2355
                        }

#line 2347
                    }

#line 2341
                }

#line 2333
            }

#line 2322
        }
        else
        {

#line 2393
            if(_S601)
            {

#line 2393
                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 2393
                    _S549 = true;

#line 2393
                }
                else
                {

#line 2393
                    _S549 = ((&surf_3)->sheenP_0) > 0.0f;

#line 2393
                }

#line 2393
            }
            else
            {

#line 2393
                _S549 = false;

#line 2393
            }

#line 2393
            float2 qLayer_0;
            if(_S549)
            {

#line 2394
                qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

#line 2394
            }
            else
            {

#line 2394
                qLayer_0 = float2(1.0f, 1.0f);

#line 2394
            }

            if(((&surf_3)->coat_0) > 0.0f)
            {

#line 2396
                if(_S601)
                {

#line 2396
                    vv_0 = qLayer_0.x;

#line 2396
                }
                else
                {

#line 2396
                    float _S626 = Rng_next_0(&rng_6);

#line 2396
                    vv_0 = _S626;

#line 2396
                }

#line 2396
            }
            else
            {

#line 2396
                vv_0 = 1.0f;

#line 2396
            }
            if(((&surf_3)->sheenP_0) > 0.0f)
            {

#line 2397
                if(_S601)
                {

#line 2397
                    us_0 = qLayer_0.y;

#line 2397
                }
                else
                {

#line 2397
                    float _S627 = Rng_next_0(&rng_6);

#line 2397
                    us_0 = _S627;

#line 2397
                }

#line 2397
            }
            else
            {

#line 2397
                us_0 = 1.0f;

#line 2397
            }
            if(vv_0 < ((&surf_3)->coatP_0))
            {
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_5, u2_5);
                float woh_4 = dot(woL_8, h_13);
                float3 wiL_16 = float3((2.0f * woh_4))  * h_13 - woL_8;
                float _S628 = wiL_16.z;
                float3 _S629 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S628, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 2404
                ok_0 = _S628 > 0.0f;

#line 2404
                lobeCls_0 = 1U;

#line 2404
                track_0 = false;

#line 2404
                wi_6 = wiL_16;

#line 2404
                li_0 = _S629;

#line 2398
            }
            else
            {

#line 2406
                if(us_0 < ((&surf_3)->sheenP_0))
                {

                    float3 wiL_17 = cosineLocal_0(u1_5, u2_5);

                    float _S630 = wiL_17.z;

#line 2411
                    float3 _S631 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S630, normalize(woL_8 + wiL_17).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S630 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 2411
                    ok_0 = true;

#line 2411
                    lobeCls_0 = 1U;

#line 2411
                    track_0 = false;

#line 2411
                    wi_6 = wiL_17;

#line 2411
                    li_0 = _S631;

#line 2406
                }
                else
                {

#line 2413
                    if(lobe_0 < metallic_2)
                    {
                        float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S476, u1_5, u2_5);
                        float woh_5 = dot(woL_8, h_14);
                        float3 wiL_18 = float3((2.0f * woh_5))  * h_14 - woL_8;
                        bool _S632 = (wiL_18.z) > 0.0f;
                        float3 _S633 = schlick_0(albedo_4, woh_5);

#line 2419
                        float _S634 = woL_8.z;

#line 2419
                        thread Surface_0 _S635 = surf_3;

#line 2419
                        float3 _S636 = multiscatterFactor_0(&_S635, _S634, kernelContext_49);

#line 2419
                        float3 _S637 = _S633 * _S636 * float3(G1Aniso_0(wiL_18, alphaX_1, _S476))  * float3(coatBaseScale_0) ;

#line 2419
                        ok_0 = _S632;

#line 2419
                        lobeCls_0 = 1U;

#line 2419
                        track_0 = false;

#line 2419
                        wi_6 = wiL_18;

#line 2419
                        li_0 = _S637;

#line 2413
                    }
                    else
                    {

#line 2421
                        if(lobe_0 < (metallic_2 + (1.0f - metallic_2) * transmission_3))
                        {
                            float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S476, u1_5, u2_5);
                            float woh_6 = dot(woL_8, h_15);
                            if(u3_1 < (fresnelDielectric_0(woh_6, eta_2)))
                            {
                                float3 wiL_19 = float3((2.0f * woh_6))  * h_15 - woL_8;

                                float3 _S638 = float3((G1Aniso_0(wiL_19, alphaX_1, _S476) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 2429
                                ok_0 = (wiL_19.z) > 0.0f;

#line 2429
                                lobeCls_0 = 1U;

#line 2429
                                track_0 = false;

#line 2429
                                wi_6 = wiL_19;

#line 2429
                                li_0 = _S638;

#line 2425
                            }
                            else
                            {

#line 2433
                                float r_10 = 1.0f / eta_2;
                                float k_8 = 1.0f - r_10 * r_10 * (1.0f - woh_6 * woh_6);

#line 2434
                                float3 _S639 = float3(r_10) ;
                                float3 wiL_20 = - woL_8 * _S639 + float3((r_10 * woh_6 - sqrt(max(k_8, 0.0f))))  * h_15;
                                if((wiL_20.z) < 0.0f)
                                {

#line 2436
                                    ok_0 = k_8 > 0.0f;

#line 2436
                                }
                                else
                                {

#line 2436
                                    ok_0 = false;

#line 2436
                                }



                                float3 _S640 = albedo_4 * float3(G1Aniso_0(wiL_20, alphaX_1, _S476))  * _S639 * _S639 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 2440
                                lobeCls_0 = 2U;

#line 2440
                                track_0 = true;

#line 2440
                                wi_6 = wiL_20;

#line 2440
                                li_0 = _S640;

#line 2425
                            }

#line 2421
                        }
                        else
                        {

#line 2443
                            if(u3_1 < fSel_2)
                            {
                                float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S476, u1_5, u2_5);
                                float woh_7 = dot(woL_8, h_16);
                                float3 wiL_21 = float3((2.0f * woh_7))  * h_16 - woL_8;

                                float3 _S641 = float3((fresnelDielectric_0(woh_7, wB_0) / fSel_2 * G1Aniso_0(wiL_21, alphaX_1, _S476) * coatBaseScale_0)) ;

#line 2449
                                ok_0 = (wiL_21.z) > 0.0f;

#line 2449
                                lobeCls_0 = 1U;

#line 2449
                                wi_6 = wiL_21;

#line 2449
                                li_0 = _S641;

#line 2443
                            }
                            else
                            {

#line 2453
                                float3 _S642 = cosineLocal_0(u1_5, u2_5);
                                float3 _S643 = albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 2454
                                ok_0 = true;

#line 2454
                                lobeCls_0 = 0U;

#line 2454
                                wi_6 = _S642;

#line 2454
                                li_0 = _S643;

#line 2443
                            }

#line 2443
                            track_0 = false;

#line 2421
                        }

#line 2413
                    }

#line 2406
                }

#line 2398
            }

#line 2322
        }

#line 2458
        if(!ok_0)
        {

#line 2458
            alive_0 = false;

#line 2458
            thr_1 = thr_4;
            break;
        }

#line 2459
        uint cls_6;
        if(_S385)
        {

#line 2460
            cls_6 = lobeCls_0;

#line 2460
        }
        else
        {

#line 2460
            cls_6 = cls_5;

#line 2460
        }

        st_2->misPrev_0 = !track_0;
        if(track_0)
        {

#line 2463
            vv_0 = 0.0f;

#line 2463
        }
        else
        {

#line 2463
            thread Surface_0 _S644 = surf_3;

#line 2463
            float _S645 = reflectivePdf_0(&_S644, woL_8, wi_6);

#line 2463
            vv_0 = _S645;

#line 2463
        }

#line 2463
        st_2->qPrev_0 = vv_0;
        st_2->prevInst_0 = _S541;

        float3 dir_5 = normalize(float3(wi_6.x)  * T_2 + float3(wi_6.y)  * B_2 + float3(wi_6.z)  * n_16);

        float side_0 = dot(dir_5, ng_2);
        if(track_0)
        {

#line 2469
            _S549 = side_0 >= 0.0f;

#line 2469
        }
        else
        {

#line 2469
            _S549 = side_0 <= 0.0f;

#line 2469
        }

#line 2469
        if(_S549)
        {

#line 2469
            dir_4 = dir_5;

#line 2469
            cls_5 = cls_6;

#line 2469
            alive_0 = false;

#line 2469
            thr_1 = thr_4;
            break;
        }

#line 2471
        if(side_0 > 0.0f)
        {

#line 2471
            li_1 = p_14;

#line 2471
        }
        else
        {

#line 2471
            li_1 = offsetRayT_0(hit_2, - ng_2, _S398);

#line 2471
        }
        float3 thr_6 = thr_4 * li_0;

        if(depth_4 >= (kernelContext_49->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S646 = Rng_next_0(&rng_6);

#line 2477
            if(_S646 > pr_1)
            {

#line 2477
                org_4 = li_1;

#line 2477
                dir_4 = dir_5;

#line 2477
                cls_5 = cls_6;

#line 2477
                alive_0 = false;

#line 2477
                thr_1 = thr_6;
                break;
            }

#line 2478
            thr_1 = thr_6 / float3(pr_1) ;

#line 2474
        }
        else
        {

#line 2474
            thr_1 = thr_6;

#line 2474
        }

#line 1612
        uint _S647 = once_0 + 1U;

#line 1612
        cls_5 = cls_6;

#line 1612
        dir_4 = dir_5;

#line 1612
        org_4 = li_1;

#line 1612
        chan_2 = chan_1;

#line 1612
        once_0 = _S647;

#line 1612
    }

#line 2482
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_4;
    st_2->dir_0 = dir_4;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->chan_0 = chan_1;
    if(depth_4 == 0U)
    {

#line 2488
        _S367 = st_2->gi_0;

#line 2488
    }
    else
    {

#line 2488
        _S367 = false;

#line 2488
    }

#line 2488
    if(_S367)
    {

        uint so_2 = restirScratch_0(pixel_9);

#line 2491
        k_6 = 0U;
        for(;;)
        {

#line 2492
            if(k_6 < 3U)
            {
            }
            else
            {

#line 2492
                break;
            }
            *(kernelContext_49->restir_0+(so_2 + 15U + k_6)) = thr_1[k_6];
            *(kernelContext_49->restir_0+(so_2 + 18U + k_6)) = (&st_2->parts_0)->total_0[k_6];

#line 2492
            k_6 = k_6 + 1U;

#line 2492
        }

#line 2497
        *(kernelContext_49->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 2488
    }

#line 2499
    return alive_0;
}


#line 2525
float3 giFinish_0(float3 pathTotal_0, uint pixel_10, KernelContext_0 thread* kernelContext_50)
{
    uint co_3 = restirBase_0(pixel_10, kernelContext_50->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_10);
    float wsum_5 = *(kernelContext_50->restir_0+so_3);
    float m_1 = *(kernelContext_50->restir_0+(so_3 + 1U)) + 1.0f;
    float _S648 = *(kernelContext_50->restir_0+(so_3 + 2U));
    float3 _S649 = float3(*(kernelContext_50->restir_0+(so_3 + 3U)), *(kernelContext_50->restir_0+(so_3 + 4U)), *(kernelContext_50->restir_0+(so_3 + 5U)));
    float3 _S650 = float3(*(kernelContext_50->restir_0+(so_3 + 6U)), *(kernelContext_50->restir_0+(so_3 + 7U)), *(kernelContext_50->restir_0+(so_3 + 8U)));
    float3 _S651 = float3(*(kernelContext_50->restir_0+(so_3 + 9U)), *(kernelContext_50->restir_0+(so_3 + 10U)), *(kernelContext_50->restir_0+(so_3 + 11U)));
    float3 _S652 = float3(*(kernelContext_50->restir_0+(so_3 + 12U)), *(kernelContext_50->restir_0+(so_3 + 13U)), *(kernelContext_50->restir_0+(so_3 + 14U)));
    float _S653 = *(kernelContext_50->restir_0+(so_3 + 15U));

#line 2536
    float _S654 = *(kernelContext_50->restir_0+(so_3 + 16U));

#line 2536
    float _S655 = *(kernelContext_50->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_50->restir_0+(so_3 + 18U)), *(kernelContext_50->restir_0+(so_3 + 19U)), *(kernelContext_50->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_50->restir_0+(so_3 + 21U));

#line 2538
    bool own_0;
    if((as_type<uint>((*(kernelContext_50->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 2539
        own_0 = qPrev_1 > 0.0f;

#line 2539
    }
    else
    {

#line 2539
        own_0 = false;

#line 2539
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 2540
    float pSel_2;

#line 2540
    float wsum_6;

#line 2540
    float W_1;

#line 2540
    float3 lSel_2;

#line 2540
    float3 cSel_2;

#line 2540
    float3 xSel_2;

#line 2540
    float3 nSel_2;

#line 2540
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
            (&r_11)->state_0 = pcg_0(pixel_10 ^ (pcg_0(kernelContext_50->params_0[int(6)] * 2246822507U + 4660U + kernelContext_50->params_0[int(43)] * 1759714724U)));
            float _S656 = Rng_next_0(&r_11);

#line 2552
            if((_S656 * wsum_7) < wOwn_0)
            {


                float3 _S657 = float3(*(kernelContext_50->restir_0+(co_3 + 16U)), *(kernelContext_50->restir_0+(co_3 + 17U)), *(kernelContext_50->restir_0+(co_3 + 18U)));
                float3 _S658 = float3(*(kernelContext_50->restir_0+(co_3 + 19U)), *(kernelContext_50->restir_0+(co_3 + 20U)), *(kernelContext_50->restir_0+(co_3 + 21U)));
                if(_S653 > 9.9999997473787516e-05f)
                {

#line 2558
                    pSel_2 = giTotal_0.x / _S653;

#line 2558
                }
                else
                {

#line 2558
                    pSel_2 = 0.0f;

#line 2558
                }

#line 2558
                if(_S654 > 9.9999997473787516e-05f)
                {

#line 2558
                    wsum_6 = giTotal_0.y / _S654;

#line 2558
                }
                else
                {

#line 2558
                    wsum_6 = 0.0f;

#line 2558
                }

#line 2558
                if(_S655 > 9.9999997473787516e-05f)
                {

#line 2558
                    W_1 = giTotal_0.z / _S655;

#line 2558
                }
                else
                {

#line 2558
                    W_1 = 0.0f;

#line 2558
                }

#line 2558
                float3 _S659 = float3(pSel_2, wsum_6, W_1);

#line 2558
                pSel_2 = pOwn_0;

#line 2558
                lSel_2 = _S659;

#line 2558
                cSel_2 = cOwn_0;

#line 2558
                xSel_2 = _S657;

#line 2558
                nSel_2 = _S658;

#line 2552
            }
            else
            {

#line 2552
                pSel_2 = _S648;

#line 2552
                lSel_2 = _S652;

#line 2552
                cSel_2 = _S649;

#line 2552
                xSel_2 = _S650;

#line 2552
                nSel_2 = _S651;

#line 2552
            }

#line 2552
            wsum_6 = wsum_7;

#line 2546
        }
        else
        {

#line 2546
            pSel_2 = _S648;

#line 2546
            lSel_2 = _S652;

#line 2546
            cSel_2 = _S649;

#line 2546
            xSel_2 = _S650;

#line 2546
            nSel_2 = _S651;

#line 2546
            wsum_6 = wsum_5;

#line 2546
        }

#line 2546
        result_0 = d0_0;

#line 2542
    }
    else
    {

#line 2563
        float3 result_1 = d0_0 + giTotal_0;

#line 2563
        pSel_2 = _S648;

#line 2563
        lSel_2 = _S652;

#line 2563
        cSel_2 = _S649;

#line 2563
        xSel_2 = _S650;

#line 2563
        nSel_2 = _S651;

#line 2563
        wsum_6 = wsum_5;

#line 2563
        result_0 = result_1;

#line 2542
    }

#line 2568
    if(pSel_2 > 0.0f)
    {

#line 2568
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 2568
    }
    else
    {

#line 2568
        W_1 = 0.0f;

#line 2568
    }
    if(!isfinite(W_1))
    {

#line 2569
        own_0 = true;

#line 2569
    }
    else
    {

#line 2569
        own_0 = W_1 < 0.0f;

#line 2569
    }

#line 2569
    if(own_0)
    {

#line 2569
        own_0 = true;

#line 2569
    }
    else
    {

#line 2569
        own_0 = any(isnan(lSel_2));

#line 2569
    }

#line 2569
    if(own_0)
    {

#line 2569
        own_0 = true;

#line 2569
    }
    else
    {

#line 2569
        own_0 = any(isinf(lSel_2));

#line 2569
    }

#line 2569
    if(own_0)
    {


        float3 _S660 = float3(0.0f) ;

#line 2573
        W_1 = 0.0f;

#line 2573
        lSel_2 = _S660;

#line 2573
        pSel_2 = 0.0f;

#line 2569
    }

#line 2575
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 2575
    uint k_9 = 0U;
    for(;;)
    {

#line 2576
        if(k_9 < 3U)
        {
        }
        else
        {

#line 2576
            break;
        }
        *(kernelContext_50->restir_0+(co_3 + 16U + k_9)) = xSel_2[k_9];
        *(kernelContext_50->restir_0+(co_3 + 19U + k_9)) = nSel_2[k_9];
        *(kernelContext_50->restir_0+(co_3 + 22U + k_9)) = lSel_2[k_9];

#line 2576
        k_9 = k_9 + 1U;

#line 2576
    }

#line 2582
    *(kernelContext_50->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_50->restir_0+(co_3 + 26U)) = m_1;
    float device* _S661 = kernelContext_50->restir_0+(co_3 + 27U);

#line 2584
    if(pSel_2 > 0.0f)
    {

#line 2584
        k_9 = 1U;

#line 2584
    }
    else
    {

#line 2584
        k_9 = 0U;

#line 2584
    }

#line 2584
    *_S661 = (as_type<float>((k_9)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_11, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_51)
{

#line 2590
    Parts_0 _S662 = st_3->parts_0;

#line 2590
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 2593
        visLit_1 = st_3->visLit_0;

#line 2593
    }
    else
    {

#line 2593
        visLit_1 = 0.0f;

#line 2593
    }

#line 2593
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 2594
        visTotal_1 = st_3->visTotal_0;

#line 2594
    }
    else
    {

#line 2594
        visTotal_1 = 0.0f;

#line 2594
    }

#line 2594
    float3 _S663 = (&st_3->parts_0)->total_0;

#line 2594
    bool _S664;

    if(restirCompiled_0)
    {

#line 2596
        _S664 = st_3->gi_0;

#line 2596
    }
    else
    {

#line 2596
        _S664 = false;

#line 2596
    }

#line 2596
    float3 radiance_0;

#line 2596
    if(_S664)
    {


        if((st_3->chan_0) >= int(0))
        {

#line 2601
            *(kernelContext_51->restir_0+(restirScratch_0(pixel_11) + 22U)) = (as_type<float>((0U)));

#line 2600
        }

#line 2600
        float3 _S665 = giFinish_0(_S663, pixel_11, kernelContext_51);

#line 2600
        radiance_0 = _S665;

#line 2596
    }
    else
    {

#line 2596
        radiance_0 = _S663;

#line 2596
    }

#line 2604
    if(any(isnan(radiance_0)))
    {

#line 2604
        _S664 = true;

#line 2604
    }
    else
    {

#line 2604
        _S664 = any(isinf(radiance_0));

#line 2604
    }

#line 2604
    Parts_0 parts_1;

#line 2604
    if(_S664)
    {
        float3 _S666 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 2607
            (&parts_1)->total_0 = _S666;

#line 2607
            (&parts_1)->directDiffuse_0 = _S666;

#line 2607
            (&parts_1)->indirectDiffuse_0 = _S666;

#line 2607
            (&parts_1)->specular_0 = _S666;

#line 2607
            (&parts_1)->transmission_0 = _S666;

#line 2607
            (&parts_1)->emission_0 = _S666;

#line 2607
            visLit_1 = 0.0f;

#line 2607
            visTotal_1 = 0.0f;

#line 2607
        }
        else
        {

#line 2607
            parts_1 = _S662;

#line 2607
        }

#line 2607
        radiance_0 = _S666;

#line 2604
    }
    else
    {

#line 2604
        parts_1 = _S662;

#line 2604
    }

#line 2615
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_51->params_0[int(32)] != 0U)
    {
        float l_7 = lum_0(radiance_0);
        uint _S667 = 3U * pixel_11;

#line 2619
        float device* _S668 = kernelContext_51->pixelStats_0+_S667;

#line 2619
        *_S668 = *_S668 + 1.0f;
        float device* _S669 = kernelContext_51->pixelStats_0+(_S667 + 1U);

#line 2620
        *_S669 = *_S669 + l_7;
        float device* _S670 = kernelContext_51->pixelStats_0+(_S667 + 2U);

#line 2621
        *_S670 = *_S670 + l_7 * l_7;

#line 2616
    }

#line 2624
    if(lightingCompiled_0)
    {

#line 2624
        _S664 = kernelContext_51->params_0[int(28)] != 0U;

#line 2624
    }
    else
    {

#line 2624
        _S664 = false;

#line 2624
    }

#line 2624
    if(_S664)
    {
        uint lo_1 = 65U * pixel_11;

#line 2592
        Parts_0 _S671 = parts_1;

#line 2627
        float3 _S672 = float3(0.0f) ;

#line 2627
        if(any((parts_1.directDiffuse_0) != _S672))
        {
            float device* _S673 = kernelContext_51->lighting_0+lo_1;

#line 2629
            *_S673 = *_S673 + _S671.directDiffuse_0.x;
            float device* _S674 = kernelContext_51->lighting_0+(lo_1 + 1U);

#line 2630
            *_S674 = *_S674 + _S671.directDiffuse_0.y;
            float device* _S675 = kernelContext_51->lighting_0+(lo_1 + 2U);

#line 2631
            *_S675 = *_S675 + _S671.directDiffuse_0.z;

#line 2627
        }

#line 2592
        Parts_0 _S676 = parts_1;

#line 2633
        if(any((parts_1.indirectDiffuse_0) != _S672))
        {
            float device* _S677 = kernelContext_51->lighting_0+(lo_1 + 3U);

#line 2635
            *_S677 = *_S677 + _S676.indirectDiffuse_0.x;
            float device* _S678 = kernelContext_51->lighting_0+(lo_1 + 4U);

#line 2636
            *_S678 = *_S678 + _S676.indirectDiffuse_0.y;
            float device* _S679 = kernelContext_51->lighting_0+(lo_1 + 5U);

#line 2637
            *_S679 = *_S679 + _S676.indirectDiffuse_0.z;

#line 2633
        }

#line 2592
        Parts_0 _S680 = parts_1;

#line 2639
        if(any((parts_1.specular_0) != _S672))
        {
            float device* _S681 = kernelContext_51->lighting_0+(lo_1 + 6U);

#line 2641
            *_S681 = *_S681 + _S680.specular_0.x;
            float device* _S682 = kernelContext_51->lighting_0+(lo_1 + 7U);

#line 2642
            *_S682 = *_S682 + _S680.specular_0.y;
            float device* _S683 = kernelContext_51->lighting_0+(lo_1 + 8U);

#line 2643
            *_S683 = *_S683 + _S680.specular_0.z;

#line 2639
        }

#line 2592
        Parts_0 _S684 = parts_1;

#line 2645
        if(any((parts_1.transmission_0) != _S672))
        {
            float device* _S685 = kernelContext_51->lighting_0+(lo_1 + 9U);

#line 2647
            *_S685 = *_S685 + _S684.transmission_0.x;
            float device* _S686 = kernelContext_51->lighting_0+(lo_1 + 10U);

#line 2648
            *_S686 = *_S686 + _S684.transmission_0.y;
            float device* _S687 = kernelContext_51->lighting_0+(lo_1 + 11U);

#line 2649
            *_S687 = *_S687 + _S684.transmission_0.z;

#line 2645
        }

#line 2592
        Parts_0 _S688 = parts_1;

#line 2651
        if(any((parts_1.emission_0) != _S672))
        {
            float device* _S689 = kernelContext_51->lighting_0+(lo_1 + 12U);

#line 2653
            *_S689 = *_S689 + _S688.emission_0.x;
            float device* _S690 = kernelContext_51->lighting_0+(lo_1 + 13U);

#line 2654
            *_S690 = *_S690 + _S688.emission_0.y;
            float device* _S691 = kernelContext_51->lighting_0+(lo_1 + 14U);

#line 2655
            *_S691 = *_S691 + _S688.emission_0.z;

#line 2651
        }

#line 2657
        if(visLit_1 != 0.0f)
        {

#line 2658
            float device* _S692 = kernelContext_51->lighting_0+(lo_1 + 15U);

#line 2658
            *_S692 = *_S692 + visLit_1;

#line 2657
        }

        if(visTotal_1 != 0.0f)
        {

#line 2660
            float device* _S693 = kernelContext_51->lighting_0+(lo_1 + 16U);

#line 2660
            *_S693 = *_S693 + visTotal_1;

#line 2659
        }

#line 2624
    }

#line 2662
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

    uint _S694 = tid_0.x;

#line 11
    bool ran_0;

#line 11
    if(_S694 >= params_1[int(0)])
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
    uint _S695 = tid_0.y;

#line 13
    uint pixel_12 = _S695 * (&kernelContext_52)->params_0[int(0)] + _S694;
    uint o_7 = 3U * pixel_12;
    uint _S696 = o_7 + 1U;

#line 15
    uint _S697 = o_7 + 2U;

#line 15
    thread float3 accRad_1 = float3(*((&kernelContext_52)->accum_0+o_7), *((&kernelContext_52)->accum_0+_S696), *((&kernelContext_52)->accum_0+_S697));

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
        bool _S698;

        if((&kernelContext_52)->params_0[int(32)] != 0U)
        {

#line 19
            bool _S699 = pixelActive_0(pixel_12, &kernelContext_52);

#line 19
            _S698 = !_S699;

#line 19
        }
        else
        {

#line 19
            _S698 = false;

#line 19
        }

#line 19
        if(_S698)
        {

#line 20
            break;
        }

#line 21
        uint sampleIdx_2 = (&kernelContext_52)->params_0[int(6)] + k_10;

#line 21
        PathState_0 _S700 = generatePathFor_0(_S694, _S695, sampleIdx_2, &kernelContext_52);
        thread PathState_0 st_4 = _S700;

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
                Hit_0 _S701 = tracePrimary_0((&st_4)->org_0, (&st_4)->dir_0, &kernelContext_52);

#line 25
                h_17 = _S701;

#line 25
            }
            else
            {

#line 25
                Hit_0 _S702 = traceBounce_0((&st_4)->org_0, (&st_4)->dir_0, (&st_4)->cls_0, &kernelContext_52);

#line 25
                h_17 = _S702;

#line 25
            }

#line 25
            thread Hit_0 _S703 = h_17;

#line 25
            bool _S704 = shadePath_0(&st_4, &_S703, depth_5, pixel_12, sampleIdx_2, &kernelContext_52);
            if(!_S704)
            {

#line 27
                break;
            }

#line 23
            depth_5 = depth_5 + 1U;

#line 23
        }

#line 23
        thread PathState_0 _S705 = st_4;

#line 23
        finishPathInto_0(&_S705, pixel_12, &accRad_1, &kernelContext_52);

#line 17
        uint _S706 = k_10 + 1U;

#line 17
        ran_0 = true;

#line 17
        k_10 = _S706;

#line 17
    }

#line 32
    if(ran_0)
    {
        *((&kernelContext_52)->accum_0+o_7) = accRad_1.x;
        *((&kernelContext_52)->accum_0+_S696) = accRad_1.y;
        *((&kernelContext_52)->accum_0+_S697) = accRad_1.z;

#line 32
    }

#line 38
    return;
}

