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


#line 675 "shaders/vcm_camera_trace.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* vcmParams_0;
    uint device* vcmLightPaths_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* envPixels_0;
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    uint device* vcmGridCounts_0;
    uint device* vcmGridSorted_0;
    uint device* vcmLightVerts_0;
    float device* positions_0;
    float device* vnormals_0;
    uint device* lights_0;
    float device* emitters_0;
    float device* vcmLightWeights_0;
    uint device* vcmGuideHist_0;
    float device* emitCdf_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* accum_0;
};


#line 323 "shaders/include/vcm_core.slang"
float vpf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 323
    return (as_type<float>((kernelContext_0->vcmParams_0[i_0])));
}


#line 324
bool vcmVcEnabled_0(KernelContext_0 thread* kernelContext_1)
{

#line 324
    return (kernelContext_1->vcmParams_0[int(3)] & 1U) != 0U;
}


#line 325
bool vcmVmEnabled_0(KernelContext_0 thread* kernelContext_2)
{

#line 325
    return (kernelContext_2->vcmParams_0[int(3)] & 2U) != 0U;
}


#line 326
bool vcmLtEnabled_0(KernelContext_0 thread* kernelContext_3)
{

#line 326
    return (kernelContext_3->vcmParams_0[int(3)] & 4U) != 0U;
}


#line 86 "shaders/include/pt_core.slang"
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
    uint _S1 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S1].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S1].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_4)
{

#line 127
    return (as_type<float>((kernelContext_4->params_0[i_1])));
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
    float _S2 = q_0.y * fn_0;

#line 869
    float _S3 = min(floor(_S2), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S3 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S2 - _S3)) );
}


#line 93
struct Rng_0
{
    uint state_0;
};


#line 96
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S4 = pcg_0(this_0->state_0);

#line 98
    this_0->state_0 = _S4;
    return float(_S4 >> 8U) * 5.9604644775390625e-08f;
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
    bool restir_0;
    float qPrev_0;
    uint prevInst_0;
    float visLit_0;
    float visTotal_0;
    Parts_0 parts_0;
};


#line 880
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_1 = kernelContext_5->params_0[int(0)];
    uint h_0 = kernelContext_5->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 884
    uint fullW_0;
    if(kernelContext_5->params_0[int(108)] > 0U)
    {

#line 885
        fullW_0 = kernelContext_5->params_0[int(108)];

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
    if(kernelContext_5->params_0[int(109)] > 0U)
    {

#line 886
        fullH_0 = kernelContext_5->params_0[int(109)];

#line 886
    }
    else
    {

#line 886
        fullH_0 = h_0;

#line 886
    }
    float fpx_0 = float(px_0 + kernelContext_5->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_5->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_5->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_5->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 892
    float _S5 = pf_0(2U, kernelContext_5);

#line 892
    float _S6 = pf_0(105U, kernelContext_5);

#line 892
    float pixelAspect_0;

    if(_S6 > 0.0f)
    {

#line 894
        float _S7 = pf_0(105U, kernelContext_5);

#line 894
        pixelAspect_0 = _S7;

#line 894
    }
    else
    {

#line 894
        pixelAspect_0 = 1.0f;

#line 894
    }
    float _S8 = float(fullW_0);

#line 895
    float _S9 = float(fullH_0);

#line 895
    float aspect_0 = _S8 / _S9 * pixelAspect_0;
    float _S10 = 2.0f * (fpx_0 + qPix_0.x) / _S8 - 1.0f;

#line 896
    float _S11 = pf_0(39U, kernelContext_5);

#line 896
    float u_0 = (_S10 + _S11) * aspect_0 * _S5;
    float _S12 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S9;

#line 897
    float _S13 = pf_0(40U, kernelContext_5);

#line 897
    float v_1 = (_S12 + _S13) * _S5;
    bool isOrtho_0 = (kernelContext_5->params_0[int(100)] & 1U) != 0U;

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
    float _S14 = pf_0(3U, kernelContext_5);

#line 899
    float3 dc_0;


    if(_S14 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S15 = kernelContext_5->params_0[int(103)];

#line 905
        float _S16 = pf_0(104U, kernelContext_5);

#line 905
        float2 lp_0 = sampleAperture_0(qLens_0, _S14, _S15, _S16);
        if(isOrtho_0)
        {

#line 906
            float _S17 = pf_0(4U, kernelContext_5);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S18 = normalize(float3(u_0, v_1, - _S17) - lens_1);

#line 910
            lens_0 = lens_1;

#line 910
            dc_0 = _S18;

#line 906
        }
        else
        {

#line 914
            float3 _S19 = float3(u_0, v_1, -1.0f);

#line 914
            float _S20 = pf_0(4U, kernelContext_5);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S21 = normalize(_S19 * float3(_S20)  - lens_2);

#line 916
            lens_0 = lens_2;

#line 916
            dc_0 = _S21;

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
    float _S22 = pf_0(98U, kernelContext_5);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 927
        float st_0 = _S23 * _S22;

#line 927
        float _S24 = pf_0(9U, kernelContext_5);

#line 927
        float _S25 = pf_0(13U, kernelContext_5);

#line 927
        float _S26 = pf_0(17U, kernelContext_5);

#line 934
        float3 _S27 = float3(_S24, _S25, _S26);

#line 934
        float _S28 = pf_0(87U, kernelContext_5);

#line 934
        float _S29 = pf_0(91U, kernelContext_5);

#line 934
        float _S30 = pf_0(95U, kernelContext_5);

        float3 _S31 = float3(st_0) ;

#line 933
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 933
        float _S32 = pf_0(10U, kernelContext_5);

#line 933
        float _S33 = pf_0(14U, kernelContext_5);

#line 933
        float _S34 = pf_0(18U, kernelContext_5);

#line 939
        float3 _S35 = float3(_S32, _S33, _S34);

#line 939
        float _S36 = pf_0(88U, kernelContext_5);

#line 939
        float _S37 = pf_0(92U, kernelContext_5);

#line 939
        float _S38 = pf_0(96U, kernelContext_5);

#line 938
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 938
        float _S39 = pf_0(11U, kernelContext_5);

#line 938
        float _S40 = pf_0(15U, kernelContext_5);

#line 938
        float _S41 = pf_0(19U, kernelContext_5);

#line 944
        float3 _S42 = float3(_S39, _S40, _S41);

#line 944
        float _S43 = pf_0(89U, kernelContext_5);

#line 944
        float _S44 = pf_0(93U, kernelContext_5);

#line 944
        float _S45 = pf_0(97U, kernelContext_5);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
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
            uint _S46 = 4U * r_1;

#line 958
            uint _S47 = 8U + _S46;

#line 958
            uint _S48 = 9U + _S46;

#line 958
            uint _S49 = 10U + _S46;

#line 958
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * lens_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * lens_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * lens_0.z + (as_type<float>((kernelContext_5->params_0[11U + _S46])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * dc_0.z;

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
    (&s_1)->restir_0 = false;
    (&s_1)->gi_0 = false;
    (&s_1)->qPrev_0 = 0.0f;
    (&s_1)->prevInst_0 = 0U;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S50 = float3(0.0f) ;

#line 975
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 975
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 975
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 975
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 975
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 975
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 1215 "shaders/include/vcm_core.slang"
float vcmCameraRayPdfW_0(float3 rayDir_0, KernelContext_0 thread* kernelContext_6)
{

#line 1215
    float _S51 = vpf_0(21U, kernelContext_6);



    if((kernelContext_6->params_0[int(100)] & 1U) != 0U)
    {

#line 1220
        return 1.0f / max(_S51, 9.999999960041972e-13f);
    }

#line 1220
    float _S52 = pf_0(10U, kernelContext_6);

#line 1220
    float _S53 = pf_0(14U, kernelContext_6);

#line 1220
    float _S54 = pf_0(18U, kernelContext_6);

    float _S55 = max(dot(rayDir_0, normalize(- float3(_S52, _S53, _S54))), 9.9999997473787516e-05f);
    return 1.0f / max(_S51 * _S55 * _S55 * _S55, 9.999999960041972e-13f);
}


#line 331
float vcmMis_0(float x_1)
{

#line 331
    return x_1 * x_1;
}


#line 849 "shaders/include/pt_core.slang"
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
Hit_0 traceClosestMasked_0(float3 org_1, float3 dir_1, float tMin_0, float tMax_0, uint rayMask_0, KernelContext_0 thread* kernelContext_7)
{
    thread RayDesc_0 ray_0;
    (&ray_0)->Origin_0 = org_1;
    (&ray_0)->Direction_0 = dir_1;
    (&ray_0)->TMin_0 = tMin_0;
    (&ray_0)->TMax_0 = tMax_0;
    thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
    (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_7->scene_0), (rayMask_0), _slang_ray_flags_to_intersection_params((1U)));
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
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_8)
{

#line 1015
    float _S66 = pf_0(101U, kernelContext_8);

#line 1015
    float _S67 = pf_0(102U, kernelContext_8);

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
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_8);
        return _S69;
    }

#line 1020
    float _S70 = pf_0(10U, kernelContext_8);

#line 1020
    float _S71 = pf_0(14U, kernelContext_8);

#line 1020
    float _S72 = pf_0(18U, kernelContext_8);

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
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_8);

    return _S74;
}


#line 1009
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_9)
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
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_9);
    return _S75;
}


#line 399
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 392
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_0 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_3);
    return float3(kernelContext_11->envPixels_0[o_0], kernelContext_11->envPixels_0[o_0 + 1U], kernelContext_11->envPixels_0[o_0 + 2U]);
}


#line 409
float3 envRadiance_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_4;

#line 411
    thread uint j_2;

#line 411
    envCoords_0(d_1, &i_4, &j_2, kernelContext_12);

#line 411
    float3 _S76 = envTexel_0(i_4, j_2, kernelContext_12);

    return _S76;
}


#line 305
float lum_0(float3 c_0)
{

#line 305
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 443
float envPdf_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_5;

#line 445
    thread uint j_3;

#line 445
    envCoords_0(d_2, &i_5, &j_3, kernelContext_13);

#line 445
    float3 _S77 = envTexel_0(i_5, j_3, kernelContext_13);

    float _S78 = lum_0(_S77);

#line 447
    float _S79 = pf_0(26U, kernelContext_13);

#line 447
    return _S78 * _S79;
}


#line 1250 "shaders/include/vcm_core.slang"
void vcmEvalBackground_0(float3 dirToSky_0, float3 thread* le_0, float thread* pdfDir_0, float thread* directPdfW_0, float thread* emissionPdfW_0, KernelContext_0 thread* kernelContext_14)
{

#line 1250
    float _S80 = pf_0(20U, kernelContext_14);

#line 1250
    float _S81 = pf_0(21U, kernelContext_14);

#line 1250
    float _S82 = pf_0(22U, kernelContext_14);

    float3 sky_0 = float3(_S80, _S81, _S82);
    bool hasEnv_0 = kernelContext_14->params_0[int(24)] > 0U;
    uint emitterCount_0 = kernelContext_14->params_0[int(23)];

#line 1254
    bool _S83;
    if(hasEnv_0)
    {

#line 1255
        _S83 = true;

#line 1255
    }
    else
    {

#line 1255
        _S83 = any(sky_0 > (float3(0.0f) ));

#line 1255
    }

#line 1255
    float pEnvNee_0;

#line 1255
    if(_S83)
    {

#line 1255
        if(emitterCount_0 > 0U)
        {

#line 1255
            pEnvNee_0 = 0.5f;

#line 1255
        }
        else
        {

#line 1255
            pEnvNee_0 = 1.0f;

#line 1255
        }

#line 1255
    }
    else
    {

#line 1255
        pEnvNee_0 = 0.0f;

#line 1255
    }

#line 1255
    float _S84 = vpf_0(15U, kernelContext_14);

#line 1255
    float _S85 = vpf_0(7U, kernelContext_14);


    float pdfPos_0 = 1.0f / (3.1415927410125732f * _S85 * _S85);

    if(hasEnv_0)
    {

#line 1260
        float3 _S86 = envRadiance_0(dirToSky_0, kernelContext_14);

        *le_0 = _S86 + sky_0;

#line 1262
        float _S87 = envPdf_0(dirToSky_0, kernelContext_14);
        *pdfDir_0 = _S87;

#line 1260
    }
    else
    {

#line 1267
        *le_0 = sky_0;

#line 1267
        float _S88;
        if(any(sky_0 > (float3(0.0f) )))
        {

#line 1268
            _S88 = 0.07957746833562851f;

#line 1268
        }
        else
        {

#line 1268
            _S88 = 0.0f;

#line 1268
        }

#line 1268
        *pdfDir_0 = _S88;

#line 1260
    }

#line 1270
    *directPdfW_0 = pEnvNee_0 * *pdfDir_0;
    *emissionPdfW_0 = _S84 * *pdfDir_0 * pdfPos_0;
    return;
}


#line 418 "shaders/include/pt_core.slang"
float3 envRadianceBilinear_0(float3 d_3, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_3 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_3.x, - d_3.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S89 = h_3 - 1U;

#line 425
    float fy_0 = clamp(acos(clamp(d_3.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S89));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S90 = int(w_3);

#line 430
    int _S91 = i0_0 % _S90;

#line 430
    int _S92 = (_S91 + _S90) % _S90;

#line 430
    uint x0_0 = uint(_S92);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S89)));
    uint _S93 = min(y0_0 + 1U, _S89);

#line 433
    float3 _S94 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 433
    float3 _S95 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 433
    float3 _S96 = envTexel_0(x0_0, _S93, kernelContext_15);

#line 433
    float3 _S97 = envTexel_0(x1_0, _S93, kernelContext_15);

#line 438
    float3 _S98 = float3(tx_0) ;

#line 438
    return mix(mix(_S94, _S95, _S98), mix(_S96, _S97, _S98), float3(ty_0) );
}


#line 129
float3 clampIndirect_0(uint depth_0, float3 c_1, KernelContext_0 thread* kernelContext_16)
{
    float limit_0 = (as_type<float>((kernelContext_16->params_0[int(83)])));

#line 131
    bool _S99;
    if(depth_0 > 0U)
    {

#line 132
        _S99 = limit_0 > 0.0f;

#line 132
    }
    else
    {

#line 132
        _S99 = false;

#line 132
    }

#line 132
    float3 _S100;

#line 132
    if(_S99)
    {
        float _S101 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S101 > limit_0)
        {

#line 135
            _S100 = c_1 * float3((limit_0 / _S101)) ;

#line 135
        }
        else
        {

#line 135
            _S100 = c_1;

#line 135
        }

#line 132
    }
    else
    {

#line 132
        _S100 = c_1;

#line 132
    }

#line 138
    return _S100;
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
    uint _S102 = instIdx_0 * 16U;

#line 745
    uint mi_0 = kernelContext_18->instances_0[_S102 + 2U] * 48U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 747
    bool _S103;
    if(tex_1 > 0U)
    {

#line 748
        _S103 = op_0 > 0.0f;

#line 748
    }
    else
    {

#line 748
        _S103 = false;

#line 748
    }

#line 748
    float op_1;

#line 748
    if(_S103)
    {
        uint tri_0 = kernelContext_18->instances_0[_S102 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_18->instances_0[_S102];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S104 = tri_0 + 1U;
        uint _S105 = tri_0 + 2U;

#line 754
        float3 _S106 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S104] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S104] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S105] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S105] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 754
        op_1 = op_0 * _S106.x;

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


#line 41 "shaders/include/vcm_core.slang"
uint vcmCellHash_0(int3 cell_0)
{

    return (((uint(cell_0.x) * 73856093U) ^ (uint(cell_0.y) * 19349663U)) ^ (uint(cell_0.z) * 83492791U)) & 262143U;
}


#line 379
float3 vcmOctDecode_0(uint e_0)
{


    float2 f_0 = float2(float(int(e_0 << 16U) >> 16U), float(int(e_0) >> 16U)) * float2(3.0518509447574615e-05f) ;
    float _S107 = f_0.x;

#line 384
    float _S108 = f_0.y;

#line 384
    float _S109 = 1.0f - abs(_S107) - abs(_S108);

#line 384
    thread float3 n_0 = float3(_S107, _S108, _S109);
    if(_S109 < 0.0f)
    {

#line 385
        float _S110;

        if((n_0.x) >= 0.0f)
        {

#line 387
            _S110 = 1.0f;

#line 387
        }
        else
        {

#line 387
            _S110 = -1.0f;

#line 387
        }

#line 387
        float _S111;

#line 387
        if((n_0.y) >= 0.0f)
        {

#line 387
            _S111 = 1.0f;

#line 387
        }
        else
        {

#line 387
            _S111 = -1.0f;

#line 387
        }
        n_0.xy = (float2(1.0f)  - abs(n_0.yx)) * float2(_S110, _S111);

#line 385
    }

#line 390
    return normalize(n_0);
}


#line 398
float2 vcmUnpackHalf2_0(uint u_1)
{
    return float2((float(as_type<half>((ushort)((u_1 & 65535U))))), (float(as_type<half>((ushort)((u_1 >> 16U))))));
}


#line 412
struct VcmLightVertex_0
{
    float3 pos_0;
    uint pathLen_1;
    uint flags_0;
    uint matIdx_0;
    float4 thr_1;
    float dVCM_0;
    float dVC_0;
    float dVM_0;
    float lambdaHero_0;
    float3 wo_0;
    float3 ns_0;
    float3 ng_0;
    float3 albedo_0;
    float rough_0;
    float metallic_0;
    float ior_0;
    float coat_0;
    float coatRough_0;
    uint guideKey_0;
};


#line 460
VcmLightVertex_0 vcmLoadLightVertex_0(uint idx_0, KernelContext_0 thread* kernelContext_19)
{
    uint o_1 = idx_0 * 20U;
    thread VcmLightVertex_0 v_3;
    (&v_3)->pos_0 = float3((as_type<float>((*(kernelContext_19->vcmLightVerts_0+o_1)))), (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 1U))))), (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 2U))))));
    uint device* _S112 = kernelContext_19->vcmLightVerts_0+(o_1 + 3U);
    (&v_3)->pathLen_1 = (*_S112) & 255U;
    (&v_3)->flags_0 = ((*_S112) >> 8U) & 255U;
    (&v_3)->matIdx_0 = (*_S112) >> 16U;
    (&v_3)->thr_1 = float4((as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 4U))))), (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 5U))))), (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 6U))))), (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 7U))))));

#line 475
    (&v_3)->dVCM_0 = (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 8U)))));
    (&v_3)->dVC_0 = (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 9U)))));
    (&v_3)->dVM_0 = (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 10U)))));
    (&v_3)->lambdaHero_0 = (as_type<float>((*(kernelContext_19->vcmLightVerts_0+(o_1 + 11U)))));
    (&v_3)->wo_0 = vcmOctDecode_0(*(kernelContext_19->vcmLightVerts_0+(o_1 + 12U)));
    (&v_3)->ns_0 = vcmOctDecode_0(*(kernelContext_19->vcmLightVerts_0+(o_1 + 13U)));
    (&v_3)->ng_0 = vcmOctDecode_0(*(kernelContext_19->vcmLightVerts_0+(o_1 + 14U)));
    float2 rg_0 = vcmUnpackHalf2_0(*(kernelContext_19->vcmLightVerts_0+(o_1 + 15U)));
    float2 br_0 = vcmUnpackHalf2_0(*(kernelContext_19->vcmLightVerts_0+(o_1 + 16U)));
    float2 mi_1 = vcmUnpackHalf2_0(*(kernelContext_19->vcmLightVerts_0+(o_1 + 17U)));
    float2 cc_0 = vcmUnpackHalf2_0(*(kernelContext_19->vcmLightVerts_0+(o_1 + 18U)));
    (&v_3)->albedo_0 = float3(rg_0.x, rg_0.y, br_0.x);
    (&v_3)->rough_0 = br_0.y;
    (&v_3)->metallic_0 = mi_1.x;
    (&v_3)->ior_0 = mi_1.y;
    (&v_3)->coat_0 = cc_0.x;
    (&v_3)->coatRough_0 = cc_0.y;
    (&v_3)->guideKey_0 = *(kernelContext_19->vcmLightVerts_0+(o_1 + 19U));
    return v_3;
}


#line 1043
float vcmHgPhase_0(float cosTheta_0, float g_0)
{
    float g2_0 = g_0 * g_0;
    float _S113 = max(1.0f + g2_0 - 2.0f * g_0 * cosTheta_0, 9.9999997473787516e-05f);
    return (1.0f - g2_0) / (12.566370964050293f * _S113 * sqrt(_S113));
}


#line 20 "shaders/include/spectral.slang"
float3 cie1931Xyz_0(float lam_0)
{
    float _S114 = lam_0 - 442.0f;

#line 22
    float _S115;

#line 22
    if(lam_0 < 442.0f)
    {

#line 22
        _S115 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S115 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S114 * _S115;
    float _S116 = lam_0 - 599.79998779296875f;

#line 23
    if(lam_0 < 599.79998779296875f)
    {

#line 23
        _S115 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S115 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S116 * _S115;
    float _S117 = lam_0 - 501.10000610351562f;

#line 24
    if(lam_0 < 501.10000610351562f)
    {

#line 24
        _S115 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S115 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S117 * _S115;
    float x_2 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S118 = lam_0 - 568.79998779296875f;

#line 27
    if(lam_0 < 568.79998779296875f)
    {

#line 27
        _S115 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S115 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S118 * _S115;
    float _S119 = lam_0 - 530.9000244140625f;

#line 28
    if(lam_0 < 530.9000244140625f)
    {

#line 28
        _S115 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S115 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S119 * _S115;
    float y_0 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S120 = lam_0 - 437.0f;

#line 31
    if(lam_0 < 437.0f)
    {

#line 31
        _S115 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S115 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S120 * _S115;
    float _S121 = lam_0 - 459.0f;

#line 32
    if(lam_0 < 459.0f)
    {

#line 32
        _S115 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S115 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S121 * _S115;

    return float3(x_2, y_0, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_1)
{
    float3 xyz_0 = cie1931Xyz_0(lam_1);

    float _S122 = xyz_0.x;

#line 43
    float _S123 = xyz_0.y;

#line 43
    float _S124 = xyz_0.z;



    return float3(3.2404541969299316f * _S122 - 1.5371384620666504f * _S123 - 0.49853140115737915f * _S124, -0.96926599740982056f * _S122 + 1.8760107755661011f * _S123 + 0.041556000709533691f * _S124, 0.055643398314714432f * _S122 - 0.20402589440345764f * _S123 + 1.057225227355957f * _S124) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}



float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_0 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S125 = rgb_0.x;

#line 58
    float _S126 = rgb_0.y;

#line 58
    float _S127 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S125 - 0.014611000195145607f * _S126 + 0.039239998906850815f * _S127, -0.17695799469947815f * _S125 + 1.2392250299453735f * _S126 - 0.0622670017182827f * _S127, 0.048197001218795776f * _S125 - 0.034299999475479126f * _S126 + 0.98610299825668335f * _S127), float3(s1_0 * s2_0, s1_0 * (1.0f - s2_0), 1.0f - s1_0)), 0.0f);
}


#line 328 "shaders/include/vcm_core.slang"
bool vcmSpectralEnabled_0(KernelContext_0 thread* kernelContext_20)
{

#line 328
    return (kernelContext_20->vcmParams_0[int(3)] & 16U) != 0U;
}


#line 10 "shaders/include/spectral.slang"
float4 sampleHeroWavelengths_0(float u_2)
{

#line 16
    return float4(380.0f)  + float4(fract(u_2), fract(u_2 + 0.25f), fract(u_2 + 0.5f), fract(u_2 + 0.75f)) * float4(340.0f) ;
}


#line 157 "shaders/include/pt_core.slang"
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 171
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_21)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_21->instances_0[base_0]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_21->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_21->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_21->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 155
float3 vertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_22)
{

#line 155
    uint _S128 = 3U * v_4;

#line 155
    return float3(kernelContext_22->positions_0[_S128], kernelContext_22->positions_0[_S128 + 1U], kernelContext_22->positions_0[_S128 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_1, float3 ng_1, float rayT_0)
{

    return p_1 + ng_1 * float3(max(max(max(abs(p_1.x), abs(p_1.y)), max(abs(p_1.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 216 "shaders/include/pt_core.slang"
float3 vertexNormal_0(uint v_5, KernelContext_0 thread* kernelContext_23)
{

#line 216
    uint _S129 = 3U * v_5;

#line 216
    return float3(kernelContext_23->vnormals_0[_S129], kernelContext_23->vnormals_0[_S129 + 1U], kernelContext_23->vnormals_0[_S129 + 2U]);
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
    float3 _S130 = xf_2->r1_0.xyz;

#line 190
    float3 _S131 = xf_2->r2_0.xyz;

#line 190
    float3 c0_1 = cross(_S130, _S131);
    float3 _S132 = xf_2->r0_0.xyz;

#line 191
    float s_2;

#line 191
    if((dot(_S132, c0_1)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S131, _S132);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S132, _S130);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_1)
{
    return float3(dot(nx_1->c0_0, n_1), dot(nx_1->c1_0, n_1), dot(nx_1->c2_0, n_1));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_4, float3 n_2)
{
    float l_0 = dot(n_2, n_2);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S133 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_4, _S133), 0.0f))  * _S133;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_2)
{

#line 20
    float3 _S134 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S135 = float3(b1_0) ;

#line 20
    float3 _S136 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S134 * n0_0 + _S135 * n1_0 + _S136 * n2_0, ng_2)) < 0.0f)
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
    return p_2 + _S134 * terminatorLift_0(p_2 - p0_0, float3(s_3)  * n0_0) + _S135 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S136 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 88 "shaders/include/spectral.slang"
float dispersiveIorNm_0(float ior_1, float dispersion_0, float lamNm_0)
{
    float lam_3 = clamp(lamNm_0, 380.0f, 720.0f);

    return max(ior_1 + (ior_1 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_3 * lam_3) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 274 "shaders/include/pt_core.slang"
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
    float3 _S137 = normalize(cross(n_3, a_1));

#line 277
    *b_0 = _S137;
    *t_1 = cross(_S137, n_3);
    return;
}


#line 497 "shaders/include/vcm_core.slang"
struct VcmHitInfo_0
{
    float3 hit_1;
    float3 p_3;
    float3 nOut_0;
    float3 ng_3;
    float3 n_4;
    float3 T_0;
    float3 B_0;
    float3 albedo_1;
    float3 le_1;
    float metallic_1;
    float rough_1;
    float alpha_0;
    float alphaX_0;
    float alphaY_0;
    float transmission_1;
    float ior_2;
    float dispersion_1;
    float coat_1;
    float coatRough_1;
    float3 sheenColor_0;
    float sheenRough_0;
    float iridescence_0;
    float iridescenceIor_0;
    float iridescenceThickness_0;
    float3 volAbs_0;
    float volDensity_0;
    bool outside_0;
    uint instIdx_1;
    uint primIdx_0;
    uint matIdx_1;
    float hitT_0;
};



VcmHitInfo_0 vcmDecodeHit_0(const Hit_0 thread* hq_0, float3 org_4, float3 dir_4, float pathLen_2, float lambdaDisp_0, KernelContext_0 thread* kernelContext_24)
{
    float3 _S138 = float3(0.0f) ;

#line 536
    thread VcmHitInfo_0 hi_0;

#line 536
    (&hi_0)->hit_1 = _S138;

#line 536
    (&hi_0)->p_3 = _S138;

#line 536
    (&hi_0)->nOut_0 = _S138;

#line 536
    (&hi_0)->ng_3 = _S138;

#line 536
    (&hi_0)->n_4 = _S138;

#line 536
    (&hi_0)->T_0 = _S138;

#line 536
    (&hi_0)->B_0 = _S138;

#line 536
    (&hi_0)->albedo_1 = _S138;

#line 536
    (&hi_0)->le_1 = _S138;

#line 536
    (&hi_0)->metallic_1 = 0.0f;

#line 536
    (&hi_0)->rough_1 = 0.0f;

#line 536
    (&hi_0)->alpha_0 = 0.0f;

#line 536
    (&hi_0)->alphaX_0 = 0.0f;

#line 536
    (&hi_0)->alphaY_0 = 0.0f;

#line 536
    (&hi_0)->transmission_1 = 0.0f;

#line 536
    (&hi_0)->ior_2 = 0.0f;

#line 536
    (&hi_0)->dispersion_1 = 0.0f;

#line 536
    (&hi_0)->coat_1 = 0.0f;

#line 536
    (&hi_0)->coatRough_1 = 0.0f;

#line 536
    (&hi_0)->sheenColor_0 = _S138;

#line 536
    (&hi_0)->sheenRough_0 = 0.0f;

#line 536
    (&hi_0)->iridescence_0 = 0.0f;

#line 536
    (&hi_0)->iridescenceIor_0 = 0.0f;

#line 536
    (&hi_0)->iridescenceThickness_0 = 0.0f;

#line 536
    (&hi_0)->volAbs_0 = _S138;

#line 536
    (&hi_0)->volDensity_0 = 0.0f;

#line 536
    (&hi_0)->outside_0 = false;

#line 536
    (&hi_0)->instIdx_1 = 0U;

#line 536
    (&hi_0)->primIdx_0 = 0U;

#line 536
    (&hi_0)->matIdx_1 = 0U;

#line 536
    (&hi_0)->hitT_0 = 0.0f;
    (&hi_0)->instIdx_1 = hq_0->inst_0;
    (&hi_0)->primIdx_0 = hq_0->prim_0;

#line 538
    float _S139 = hq_0->t_0;
    (&hi_0)->hitT_0 = hq_0->t_0;

    uint inst_1 = hq_0->inst_0 * 16U;
    uint tri_1 = kernelContext_24->instances_0[inst_1 + 1U] + 3U * hq_0->prim_0;
    uint vo_1 = kernelContext_24->instances_0[inst_1];
    uint i0_1 = kernelContext_24->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_24->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_24->indices_0[tri_1 + 2U] + vo_1;

#line 546
    InstXform_0 _S140 = loadInstXform_0(inst_1 + 4U, kernelContext_24);

#line 546
    float3 _S141 = vertexPos_0(i0_1, kernelContext_24);

#line 546
    thread InstXform_0 _S142 = _S140;

#line 546
    float3 _S143 = xformPoint_0(&_S142, _S141);

#line 546
    float3 _S144 = vertexPos_0(i1_0, kernelContext_24);

#line 546
    thread InstXform_0 _S145 = _S140;

#line 546
    float3 _S146 = xformPoint_0(&_S145, _S144);

#line 546
    float3 _S147 = vertexPos_0(i2_0, kernelContext_24);

#line 546
    thread InstXform_0 _S148 = _S140;

#line 546
    float3 _S149 = xformPoint_0(&_S148, _S147);

#line 551
    float3 e1_0 = _S146 - _S143;
    float3 e2_0 = _S149 - _S143;
    float3 _S150 = cross(e1_0, e2_0);

#line 553
    float3 nOut_1 = normalize(_S150);
    float3 wo_1 = - dir_4;
    bool outside_1 = (dot(nOut_1, wo_1)) > 0.0f;

#line 555
    float3 ng_4;
    if(outside_1)
    {

#line 556
        ng_4 = nOut_1;

#line 556
    }
    else
    {

#line 556
        ng_4 = - nOut_1;

#line 556
    }
    float3 hit_2 = org_4 + dir_4 * float3(_S139) ;
    float b1_1 = hq_0->bary_0.x;
    float b2_1 = hq_0->bary_0.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

    float3 _S151 = offsetRayT_0(hit_2, ng_4, _S139);

#line 562
    float3 _S152 = vertexNormal_0(i0_1, kernelContext_24);

#line 562
    float3 _S153 = vertexNormal_0(i1_0, kernelContext_24);

#line 562
    float3 _S154 = vertexNormal_0(i2_0, kernelContext_24);

#line 562
    float3 _S155 = float3(b0_0) ;

#line 562
    float3 _S156 = float3(b1_1) ;

#line 562
    float3 _S157 = float3(b2_1) ;



    float3 nsObj_0 = _S155 * _S152 + _S156 * _S153 + _S157 * _S154;

#line 566
    float3 ns_1;

#line 566
    float3 p_4;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 568
        thread InstXform_0 _S158 = _S140;

#line 568
        NormalXform_0 _S159 = makeNormalXform_0(&_S158);

#line 568
        thread NormalXform_0 _S160 = _S159;

#line 568
        float3 _S161 = xformNormal_0(&_S160, _S152);

#line 568
        thread NormalXform_0 _S162 = _S159;

#line 568
        float3 _S163 = xformNormal_0(&_S162, _S153);

#line 568
        thread NormalXform_0 _S164 = _S159;

#line 568
        float3 _S165 = xformNormal_0(&_S164, _S154);

#line 574
        float3 ns_2 = normalize(_S155 * _S161 + _S156 * _S163 + _S157 * _S165);
        if((dot(ns_2, nOut_1)) < 0.0f)
        {

#line 575
            ns_1 = - ns_2;

#line 575
        }
        else
        {

#line 575
            ns_1 = ns_2;

#line 575
        }

#line 575
        p_4 = offsetRayT_0(shadingPointOffset_0(hit_2, _S143, _S146, _S149, _S161, _S163, _S165, b1_1, b2_1, ng_4), ng_4, _S139);

#line 568
    }
    else
    {

#line 568
        ns_1 = nOut_1;

#line 568
        p_4 = _S151;

#line 568
    }

#line 568
    float3 n_5;

#line 579
    if(outside_1)
    {

#line 579
        n_5 = ns_1;

#line 579
    }
    else
    {

#line 579
        n_5 = - ns_1;

#line 579
    }

    uint matIdx_2 = kernelContext_24->instances_0[inst_1 + 2U];
    uint mi_2 = matIdx_2 * 48U;
    uint matFlags_0 = (as_type<uint>((kernelContext_24->materials_0[mi_2 + 35U])));
    float3 albedo_2 = float3(kernelContext_24->materials_0[mi_2], kernelContext_24->materials_0[mi_2 + 1U], kernelContext_24->materials_0[mi_2 + 2U]);

#line 584
    float3 albedo_3;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S166 = 8U * i0_1;
        uint _S167 = 8U * i1_0;
        uint _S168 = 8U * i2_0;

#line 589
        albedo_3 = albedo_2 * (_S155 * float3(kernelContext_24->uvs_0[_S166 + 4U], kernelContext_24->uvs_0[_S166 + 5U], kernelContext_24->uvs_0[_S166 + 6U]) + _S156 * float3(kernelContext_24->uvs_0[_S167 + 4U], kernelContext_24->uvs_0[_S167 + 5U], kernelContext_24->uvs_0[_S167 + 6U]) + _S157 * float3(kernelContext_24->uvs_0[_S168 + 4U], kernelContext_24->uvs_0[_S168 + 5U], kernelContext_24->uvs_0[_S168 + 6U]));

#line 585
    }
    else
    {

#line 585
        albedo_3 = albedo_2;

#line 585
    }

#line 593
    uint texBase_0 = uint(kernelContext_24->materials_0[mi_2 + 10U]);
    uint texMR_0 = uint(kernelContext_24->materials_0[mi_2 + 11U]);
    uint texEm_0 = uint(kernelContext_24->materials_0[mi_2 + 12U]);
    uint texNm_0 = uint(kernelContext_24->materials_0[mi_2 + 13U]);
    float aniso_0 = clamp(kernelContext_24->materials_0[mi_2 + 32U], 0.0f, 1.0f);
    float anisoRot_0 = kernelContext_24->materials_0[mi_2 + 33U];
    uint texAniso_0 = uint(kernelContext_24->materials_0[mi_2 + 34U]);
    uint texCoat_0 = uint(kernelContext_24->materials_0[mi_2 + 36U]);
    uint texCoatRough_0 = uint(kernelContext_24->materials_0[mi_2 + 37U]);
    uint texSheenCol_0 = uint(kernelContext_24->materials_0[mi_2 + 38U]);
    uint texSheenRough_0 = uint(kernelContext_24->materials_0[mi_2 + 39U]);
    uint texTrans_0 = uint(kernelContext_24->materials_0[mi_2 + 40U]);
    uint texIrid_0 = uint(kernelContext_24->materials_0[mi_2 + 46U]);
    uint texIridThick_0 = uint(kernelContext_24->materials_0[mi_2 + 47U]);

    float2 _S169 = float2(1.0f) ;
    float3 _S170 = float3(1.0f) ;
    float3 _S171 = float3(1.0f, 0.5f, 1.0f);

#line 610
    bool hasUvTg_0;

#line 621
    if((texBase_0 + texMR_0 + texEm_0 + texNm_0 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texIrid_0 + texIridThick_0) > 0U)
    {

#line 621
        hasUvTg_0 = true;

#line 621
    }
    else
    {

#line 621
        hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 621
    }

#line 621
    float3 texEmission_0;

#line 621
    float3 anisoTexVal_0;

#line 621
    float3 texSheenColMul_0;

#line 621
    float3 uvTg_0;

#line 621
    float2 texRM_0;

#line 621
    float texCoatMul_0;

#line 621
    float texCoatRoughMul_0;

#line 621
    float texSheenRoughMul_0;

#line 621
    float texTransMul_0;

#line 621
    float texIridMul_0;

#line 621
    float texIridThickVal_0;

#line 621
    if(hasUvTg_0)
    {
        uint _S172 = 8U * i0_1;

#line 623
        float2 uv0_1 = float2(kernelContext_24->uvs_0[_S172], kernelContext_24->uvs_0[_S172 + 1U]);
        uint _S173 = 8U * i1_0;
        uint _S174 = 8U * i2_0;
        float2 _S175 = float2(kernelContext_24->uvs_0[_S173], kernelContext_24->uvs_0[_S173 + 1U]) - uv0_1;

#line 626
        float2 _S176 = float2(b1_1) ;

#line 626
        float2 _S177 = float2(kernelContext_24->uvs_0[_S174], kernelContext_24->uvs_0[_S174 + 1U]) - uv0_1;

#line 626
        float2 _S178 = float2(b2_1) ;

#line 626
        float2 uv_1 = uv0_1 + _S176 * _S175 + _S178 * _S177;


        float _S179 = _S175.x;

#line 629
        float _S180 = _S177.y;

#line 629
        float _S181 = _S179 * _S180;

#line 629
        float _S182 = _S175.y;

#line 629
        float _S183 = _S177.x;

#line 629
        float uvPerWorld_0 = sqrt(abs(_S181 - _S182 * _S183) / max(length(_S150), 9.99999968265522539e-21f));

#line 629
        float _S184 = pf_0(27U, kernelContext_24);
        float footprint_1 = pathLen_2 * _S184 / max(abs(dot(nOut_1, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
        if(texBase_0 > 0U)
        {

            if((matFlags_0 & 2U) != 0U)
            {
                float2 u10_0 = float2(kernelContext_24->uvs_0[_S172 + 2U], kernelContext_24->uvs_0[_S172 + 3U]);

#line 636
                texRM_0 = u10_0 + _S176 * (float2(kernelContext_24->uvs_0[_S173 + 2U], kernelContext_24->uvs_0[_S173 + 3U]) - u10_0) + _S178 * (float2(kernelContext_24->uvs_0[_S174 + 2U], kernelContext_24->uvs_0[_S174 + 3U]) - u10_0);

#line 634
            }
            else
            {

#line 634
                texRM_0 = uv_1;

#line 634
            }

#line 634
            float3 _S185 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_24);

#line 634
            albedo_3 = albedo_3 * _S185;

#line 631
        }

#line 643
        if(texMR_0 > 0U)
        {

#line 643
            float3 _S186 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 643
            texRM_0 = _S186.yz;

#line 643
        }
        else
        {

#line 643
            texRM_0 = _S169;

#line 643
        }

        if(texEm_0 > 0U)
        {

#line 645
            float3 _S187 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 645
            texEmission_0 = _S187;

#line 645
        }
        else
        {

#line 645
            texEmission_0 = _S170;

#line 645
        }

        if(texAniso_0 > 0U)
        {

#line 647
            float3 _S188 = sampleTexture_0(texAniso_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 647
            anisoTexVal_0 = _S188;

#line 647
        }
        else
        {

#line 647
            anisoTexVal_0 = _S171;

#line 647
        }

        if(texCoat_0 > 0U)
        {

#line 649
            float3 _S189 = sampleTexture_0(texCoat_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 649
            texCoatMul_0 = _S189.x;

#line 649
        }
        else
        {

#line 649
            texCoatMul_0 = 1.0f;

#line 649
        }

        if(texCoatRough_0 > 0U)
        {

#line 651
            float3 _S190 = sampleTexture_0(texCoatRough_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 651
            texCoatRoughMul_0 = _S190.y;

#line 651
        }
        else
        {

#line 651
            texCoatRoughMul_0 = 1.0f;

#line 651
        }

        if(texSheenCol_0 > 0U)
        {

#line 653
            float3 _S191 = sampleTexture_0(texSheenCol_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 653
            texSheenColMul_0 = _S191;

#line 653
        }
        else
        {

#line 653
            texSheenColMul_0 = _S170;

#line 653
        }

        if(texSheenRough_0 > 0U)
        {

#line 655
            float3 _S192 = sampleTexture_0(texSheenRough_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 655
            texSheenRoughMul_0 = _S192.x;

#line 655
        }
        else
        {

#line 655
            texSheenRoughMul_0 = 1.0f;

#line 655
        }

        if(texTrans_0 > 0U)
        {

#line 657
            float3 _S193 = sampleTexture_0(texTrans_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 657
            texTransMul_0 = _S193.x;

#line 657
        }
        else
        {

#line 657
            texTransMul_0 = 1.0f;

#line 657
        }

        if(texIrid_0 > 0U)
        {

#line 659
            float3 _S194 = sampleTexture_0(texIrid_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 659
            texIridMul_0 = _S194.x;

#line 659
        }
        else
        {

#line 659
            texIridMul_0 = 1.0f;

#line 659
        }

        if(texIridThick_0 > 0U)
        {

#line 661
            float3 _S195 = sampleTexture_0(texIridThick_0 - 1U, uv_1, footprint_1, kernelContext_24);

#line 661
            texIridThickVal_0 = _S195.y;

#line 661
        }
        else
        {

#line 661
            texIridThickVal_0 = 1.0f;

#line 661
        }

        bool _S196 = texNm_0 > 0U;

#line 663
        if(_S196)
        {

#line 663
            hasUvTg_0 = true;

#line 663
        }
        else
        {

#line 663
            hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 663
        }

#line 663
        if(hasUvTg_0)
        {
            float det_0 = _S181 - _S183 * _S182;

#line 665
            float3 _S197 = float3(det_0) ;
            float3 dPdu_0 = (e1_0 * float3(_S180)  - e2_0 * float3(_S182) ) / _S197;
            float3 dPdv_0 = (e2_0 * float3(_S179)  - e1_0 * float3(_S183) ) / _S197;
            float3 tg_0 = dPdu_0 - ns_1 * float3(dot(ns_1, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 669
                hasUvTg_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 669
            }
            else
            {

#line 669
                hasUvTg_0 = false;

#line 669
            }

#line 669
            if(hasUvTg_0)
            {
                float3 tg_1 = normalize(tg_0);


                if(_S196)
                {
                    float3 bt_0 = cross(ns_1, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 677
                        n_5 = - bt_0;

#line 677
                    }
                    else
                    {

#line 677
                        n_5 = bt_0;

#line 677
                    }

#line 677
                    float3 _S198 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_24);

                    float3 nt_0 = _S198 * float3(2.0f)  - float3(1.0f) ;
                    uint _S199 = mi_2 + 14U;

#line 680
                    float3 ns_3 = normalize(float3((nt_0.x * kernelContext_24->materials_0[_S199]))  * tg_1 + float3((nt_0.y * kernelContext_24->materials_0[_S199]))  * n_5 + float3(nt_0.z)  * ns_1);
                    if(outside_1)
                    {

#line 681
                        ns_1 = ns_3;

#line 681
                    }
                    else
                    {

#line 681
                        ns_1 = - ns_3;

#line 681
                    }

#line 681
                    n_5 = ns_1;

#line 674
                }

#line 674
                hasUvTg_0 = true;

#line 674
                uvTg_0 = tg_1;

#line 669
            }
            else
            {

#line 669
                hasUvTg_0 = false;

#line 669
                uvTg_0 = _S138;

#line 669
            }

#line 663
        }
        else
        {

#line 663
            hasUvTg_0 = false;

#line 663
            uvTg_0 = _S138;

#line 663
        }

#line 621
    }
    else
    {

#line 621
        texRM_0 = _S169;

#line 621
        texTransMul_0 = 1.0f;

#line 621
        hasUvTg_0 = false;

#line 621
        uvTg_0 = _S138;

#line 621
        anisoTexVal_0 = _S171;

#line 621
        texEmission_0 = _S170;

#line 621
        texCoatMul_0 = 1.0f;

#line 621
        texCoatRoughMul_0 = 1.0f;

#line 621
        texSheenColMul_0 = _S170;

#line 621
        texSheenRoughMul_0 = 1.0f;

#line 621
        texIridMul_0 = 1.0f;

#line 621
        texIridThickVal_0 = 1.0f;

#line 621
    }

#line 687
    float woN_0 = dot(n_5, wo_1);
    if(woN_0 < 0.05000000074505806f)
    {

#line 688
        n_5 = normalize(n_5 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 688
    }


    float metallic_2 = clamp(kernelContext_24->materials_0[mi_2 + 6U] * texRM_0.y, 0.0f, 1.0f);
    float rough_2 = clamp(kernelContext_24->materials_0[mi_2 + 7U] * texRM_0.x, 0.0f, 1.0f);
    float transmission_2 = clamp(kernelContext_24->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);
    float ior_3 = kernelContext_24->materials_0[mi_2 + 9U];
    float dispersion_2 = kernelContext_24->materials_0[mi_2 + 21U];

#line 695
    bool _S200;
    if(dispersion_2 > 0.0f)
    {

#line 696
        _S200 = transmission_2 > 0.0f;

#line 696
    }
    else
    {

#line 696
        _S200 = false;

#line 696
    }

#line 696
    if(_S200)
    {

#line 696
        _S200 = lambdaDisp_0 > 0.0f;

#line 696
    }
    else
    {

#line 696
        _S200 = false;

#line 696
    }

#line 696
    float ior_4;

#line 696
    if(_S200)
    {

#line 696
        ior_4 = dispersiveIorNm_0(ior_3, dispersion_2, lambdaDisp_0);

#line 696
    }
    else
    {

#line 696
        ior_4 = ior_3;

#line 696
    }


    float _S201 = max(rough_2 * rough_2, 0.0010000000474974513f);
    thread float3 T_1;

#line 700
    thread float3 B_1;

#line 700
    float alphaX_1;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        if(hasUvTg_0)
        {
            float3 tg_2 = uvTg_0 - n_5 * float3(dot(n_5, uvTg_0)) ;
            if((dot(tg_2, tg_2)) > 9.999999960041972e-13f)
            {
                float3 _S202 = normalize(tg_2);

#line 710
                T_1 = _S202;
                B_1 = cross(n_5, _S202);

#line 708
            }
            else
            {

#line 715
                basis_0(n_5, &T_1, &B_1);

#line 708
            }

#line 705
        }
        else
        {

#line 720
            basis_0(n_5, &T_1, &B_1);

#line 705
        }

#line 722
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S203 = float2(cs_0, sn_0);

#line 724
        float2 dir2_0;
        if(texAniso_0 > 0U)
        {
            float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S204 = mapDir_1.x;

#line 732
                float _S205 = mapDir_1.y;

#line 732
                dir2_0 = float2(cs_0 * _S204 - sn_0 * _S205, sn_0 * _S204 + cs_0 * _S205);

#line 729
            }
            else
            {

#line 729
                dir2_0 = _S203;

#line 729
            }

#line 729
            alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 725
        }
        else
        {

#line 725
            dir2_0 = _S203;

#line 725
            alphaX_1 = aniso_0;

#line 725
        }

#line 736
        float3 _S206 = normalize(float3(dir2_0.x)  * T_1 + float3(dir2_0.y)  * B_1);

#line 736
        T_1 = _S206;
        B_1 = cross(n_5, _S206);

#line 737
        alphaX_1 = max(mix(_S201, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 703
    }
    else
    {

#line 743
        basis_0(n_5, &T_1, &B_1);

#line 743
        alphaX_1 = _S201;

#line 703
    }

#line 746
    (&hi_0)->hit_1 = hit_2;
    (&hi_0)->p_3 = p_4;
    (&hi_0)->nOut_0 = nOut_1;
    (&hi_0)->ng_3 = ng_4;
    (&hi_0)->n_4 = n_5;
    (&hi_0)->T_0 = T_1;
    (&hi_0)->B_0 = B_1;
    (&hi_0)->albedo_1 = albedo_3;
    (&hi_0)->le_1 = float3(kernelContext_24->materials_0[mi_2 + 3U], kernelContext_24->materials_0[mi_2 + 4U], kernelContext_24->materials_0[mi_2 + 5U]) * texEmission_0;
    (&hi_0)->metallic_1 = metallic_2;
    (&hi_0)->rough_1 = rough_2;
    (&hi_0)->alpha_0 = _S201;
    (&hi_0)->alphaX_0 = alphaX_1;
    (&hi_0)->alphaY_0 = _S201;
    (&hi_0)->transmission_1 = transmission_2;
    (&hi_0)->ior_2 = ior_4;
    (&hi_0)->dispersion_1 = dispersion_2;
    if(outside_1)
    {

#line 763
        texCoatMul_0 = clamp(kernelContext_24->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 763
    }
    else
    {

#line 763
        texCoatMul_0 = 0.0f;

#line 763
    }

#line 763
    (&hi_0)->coat_1 = texCoatMul_0;
    (&hi_0)->coatRough_1 = clamp(kernelContext_24->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
    if(outside_1)
    {

#line 765
        ng_4 = float3(kernelContext_24->materials_0[mi_2 + 18U], kernelContext_24->materials_0[mi_2 + 19U], kernelContext_24->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 765
    }
    else
    {

#line 765
        ng_4 = _S138;

#line 765
    }

#line 765
    (&hi_0)->sheenColor_0 = ng_4;
    (&hi_0)->sheenRough_0 = max(kernelContext_24->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
    if(outside_1)
    {

#line 767
        texCoatMul_0 = clamp(kernelContext_24->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 767
    }
    else
    {

#line 767
        texCoatMul_0 = 0.0f;

#line 767
    }

#line 767
    (&hi_0)->iridescence_0 = texCoatMul_0;
    (&hi_0)->iridescenceIor_0 = max(kernelContext_24->materials_0[mi_2 + 43U], 1.0f);
    (&hi_0)->iridescenceThickness_0 = mix(kernelContext_24->materials_0[mi_2 + 44U], kernelContext_24->materials_0[mi_2 + 45U], texIridThickVal_0);
    (&hi_0)->volAbs_0 = clamp(float3(kernelContext_24->materials_0[mi_2 + 28U], kernelContext_24->materials_0[mi_2 + 29U], kernelContext_24->materials_0[mi_2 + 30U]), _S138, _S170);
    (&hi_0)->volDensity_0 = max(kernelContext_24->materials_0[mi_2 + 31U], 0.0f);
    (&hi_0)->outside_0 = outside_1;
    (&hi_0)->matIdx_1 = matIdx_2;
    return hi_0;
}


#line 319 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_2, KernelContext_0 thread* kernelContext_25)
{

#line 319
    return kernelContext_25->lights_0[kernelContext_25->params_0[int(5)] * 20U + 5888U + 2U * inst_2 + 1U];
}


#line 318
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_26)
{

#line 318
    return kernelContext_26->lights_0[kernelContext_26->params_0[int(5)] * 20U + 5888U + 2U * inst_3];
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


#line 261
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_1 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_1 >= 1.0f)
    {

#line 265
        return 1.0f;
    }

#line 266
    float cost_0 = sqrt(1.0f - s2_1);
    float _S207 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S207) / (cosi_0 + _S207);
    float _S208 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S208 - cost_0) / (_S208 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 316
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_27)
{

#line 316
    return (as_type<float>((kernelContext_27->lights_0[kernelContext_27->params_0[int(5)] * 20U + i_6])));
}


#line 517
float ggxAlbedo_0(float cosO_0, float alpha_1, KernelContext_0 thread* kernelContext_28)
{
    float x_3 = saturate(cosO_0) * 31.0f;
    float y_1 = saturate(sqrt(alpha_1)) * 31.0f;
    uint _S209 = min(uint(x_3), 30U);
    uint _S210 = min(uint(y_1), 30U);
    float fx_1 = x_3 - float(_S209);
    float fy_1 = y_1 - float(_S210);
    uint _S211 = _S210 * 32U + _S209;

#line 525
    float _S212 = albedoAt_0(_S211, kernelContext_28);

#line 525
    float _S213 = albedoAt_0(_S211 + 1U, kernelContext_28);

#line 525
    float a_2 = mix(_S212, _S213, fx_1);
    uint _S214 = (_S210 + 1U) * 32U + _S209;

#line 526
    float _S215 = albedoAt_0(_S214, kernelContext_28);

#line 526
    float _S216 = albedoAt_0(_S214 + 1U, kernelContext_28);
    return mix(a_2, mix(_S215, _S216, fx_1), fy_1);
}


#line 544
float dielectricAlbedo_0(float cosO_1, float rough_3, float ior_5, bool outside_2, KernelContext_0 thread* kernelContext_29)
{
    float x_4 = saturate(cosO_1) * 15.0f;
    float y_2 = saturate(rough_3) * 15.0f;
    float z_0 = clamp((ior_5 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S217 = min(uint(x_4), 14U);
    uint _S218 = min(uint(y_2), 14U);
    uint z0_0 = uint(z_0);
    float _S219 = x_4 - float(_S217);
    float _S220 = y_2 - float(_S218);
    float fz_0 = z_0 - float(z0_0);

#line 554
    uint k_0;
    if(outside_2)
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
    uint _S221 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_2;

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

        uint _S222 = 1280U + (_S221 + ((z0_0 + k_0) * 16U + _S218) * 16U + _S217);

#line 560
        float _S223 = albedoAt_0(_S222, kernelContext_29);

#line 560
        float _S224 = albedoAt_0(_S222 + 1U, kernelContext_29);

#line 560
        float a_3 = mix(_S223, _S224, _S219);
        uint _S225 = _S222 + 16U;

#line 561
        float _S226 = albedoAt_0(_S225, kernelContext_29);

#line 561
        float _S227 = albedoAt_0(_S225 + 1U, kernelContext_29);
        c_2[k_0] = mix(a_3, mix(_S226, _S227, _S219), _S220);

#line 557
        k_0 = k_0 + 1U;

#line 557
    }

#line 564
    return mix(c_2[int(0)], c_2[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_30)
{
    float x_5 = saturate(cosO_2) * 15.0f;
    float y_3 = saturate(r_2) * 15.0f;
    uint _S228 = min(uint(x_5), 14U);
    uint _S229 = min(uint(y_3), 14U);
    float fx_2 = x_5 - float(_S228);
    float fy_2 = y_3 - float(_S229);
    uint _S230 = 1024U + _S229 * 16U + _S228;

#line 576
    float _S231 = albedoAt_0(_S230, kernelContext_30);

#line 576
    float _S232 = albedoAt_0(_S230 + 1U, kernelContext_30);

#line 576
    float a_4 = mix(_S231, _S232, fx_2);
    uint _S233 = 1024U + (_S229 + 1U) * 16U + _S228;

#line 577
    float _S234 = albedoAt_0(_S233, kernelContext_30);

#line 577
    float _S235 = albedoAt_0(_S233 + 1U, kernelContext_30);
    return mix(a_4, mix(_S234, _S235, fx_2), fy_2);
}


#line 97 "shaders/include/spectral.slang"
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
    float _S236 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S236;
    float _S237 = n1_1 * cos1_0;

#line 110
    float _S238 = n2_1 * _S236;

#line 110
    *rs_1 = (_S237 - _S238) / max(_S237 + _S238, 9.99999997475242708e-07f);
    float _S239 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S239 - n1_1 * *cos2_0) / max(_S239 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
    return;
}


float airyReflectancePol_0(float r12_0, float r23_0, float cosDelta_0)
{
    float r12Sq_0 = r12_0 * r12_0;
    float r23Sq_0 = r23_0 * r23_0;
    float cross2_0 = 2.0f * r12_0 * r23_0 * cosDelta_0;


    return saturate((r12Sq_0 + r23Sq_0 + cross2_0) / max(1.0f + r12Sq_0 * r23Sq_0 + cross2_0, 9.99999997475242708e-07f));
}




float evalThinFilmAirySingle_0(float cosI_0, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_3, float baseF0Lam_0, float lamNm_1)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_0, iorBase_0), baseF0Lam_0, metallic_3);
    }
    thread float r12s_0;

#line 142
    thread float r12p_0;

#line 142
    thread float cos2_1;
    fresnelAmplitudesDielectric_0(cosI_0, 1.0f, iorFilm_0, &r12s_0, &r12p_0, &cos2_1);

#line 148
    float cosDelta_1 = cos(6.2831854820251465f * (2.0f * iorFilm_0 * thicknessNm_0 * cos2_1) / max(lamNm_1, 100.0f));


    thread float r23sD_0;

#line 151
    thread float r23pD_0;

#line 151
    thread float cos3_0;
    fresnelAmplitudesDielectric_0(cos2_1, iorFilm_0, iorBase_0, &r23sD_0, &r23pD_0, &cos3_0);
    float rDiel_0 = 0.5f * (airyReflectancePol_0(r12s_0, r23sD_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23pD_0, cosDelta_1));

    if(metallic_3 <= 9.9999997473787516e-05f)
    {

#line 156
        return rDiel_0;
    }


    float r23Metal_0 = - sqrt(saturate(baseF0Lam_0 + (1.0f - baseF0Lam_0) * pow(1.0f - saturate(cos2_1), 5.0f)));

    return mix(rDiel_0, 0.5f * (airyReflectancePol_0(r12s_0, r23Metal_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23Metal_0, cosDelta_1)), metallic_3);
}




float3 evalThinFilmFresnelRgb_0(float cosI_1, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_4, float3 albedo_4)
{

#line 177
    float3 _S240 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S240;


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
        float lam_4 = 380.0f + (float(k_1) + 0.5f) * 42.5f;

#line 182
        float baseF0_0;
        if(metallic_4 > 9.9999997473787516e-05f)
        {

#line 183
            baseF0_0 = spectralUpsample_0(albedo_4, lam_4);

#line 183
        }
        else
        {

#line 183
            baseF0_0 = 0.039999999105930328f;

#line 183
        }

        float3 acc_1 = acc_0 + float3(evalThinFilmAirySingle_0(cosI_1, iorFilm_1, thicknessNm_1, iorBase_1, metallic_4, baseF0_0, lam_4))  * spectralCmfRgb_0(lam_4);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_0 = acc_1;

#line 180
    }

#line 187
    return saturate(acc_0 * float3(0.125f) );
}


#line 484 "shaders/include/pt_core.slang"
struct Surface_0
{
    float3 albedo_5;
    float metallic_5;
    float alpha_2;
    float alphaX_2;
    float alphaY_1;
    float transmission_3;
    float ior_6;
    float eta_2;
    float fSel_0;
    float fSelEval_0;
    float tComp_0;
    float coat_2;
    float coatAlpha_0;
    float3 sheenColor_1;
    float sheenAlpha_0;
    float sheenP_0;
    float coatP_0;
    float coatAtten_0;
    float iridescence_1;
    float iridescenceIor_1;
    float iridescenceThickness_1;
};


#line 778 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeSurface_0(const VcmHitInfo_0 thread* hi_1, float3 woW_0, float3 thread* woL_0, KernelContext_0 thread* kernelContext_31)
{
    *woL_0 = float3(dot(woW_0, hi_1->T_0), dot(woW_0, hi_1->B_0), max(dot(woW_0, hi_1->n_4), 9.9999997473787516e-05f));
    thread Surface_0 s_4;

#line 781
    float3 _S241 = hi_1->albedo_1;
    (&s_4)->albedo_5 = hi_1->albedo_1;

#line 782
    float _S242 = hi_1->metallic_1;
    (&s_4)->metallic_5 = hi_1->metallic_1;
    (&s_4)->alpha_2 = hi_1->alpha_0;

#line 784
    float _S243 = hi_1->alphaX_0;
    (&s_4)->alphaX_2 = hi_1->alphaX_0;

#line 785
    float _S244 = hi_1->alphaY_0;
    (&s_4)->alphaY_1 = hi_1->alphaY_0;

#line 786
    float _S245 = hi_1->transmission_1;
    (&s_4)->transmission_3 = hi_1->transmission_1;

#line 787
    float _S246 = hi_1->ior_2;
    (&s_4)->ior_6 = hi_1->ior_2;

#line 788
    bool _S247 = hi_1->outside_0;

#line 788
    float _S248;
    if(hi_1->outside_0)
    {

#line 789
        _S248 = _S246;

#line 789
    }
    else
    {

#line 789
        _S248 = 1.0f / _S246;

#line 789
    }

#line 789
    (&s_4)->eta_2 = _S248;
    (&s_4)->fSel_0 = fresnelDielectric_0((*woL_0).z, _S246);
    float alphaEff_0 = sqrt(0.5f * (_S243 * _S243 + _S244 * _S244));

#line 791
    bool _S249;
    if(kernelContext_31->params_0[int(29)] != 0U)
    {

#line 792
        _S249 = _S245 < 1.0f;

#line 792
    }
    else
    {

#line 792
        _S249 = false;

#line 792
    }
    if(_S249)
    {

#line 793
        float _S250 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_31);

#line 793
        _S248 = (&s_4)->fSel_0 * _S250;

#line 793
    }
    else
    {

#line 793
        _S248 = (&s_4)->fSel_0;

#line 793
    }

#line 792
    (&s_4)->fSelEval_0 = _S248;


    (&s_4)->tComp_0 = 1.0f;
    if(kernelContext_31->params_0[int(29)] != 0U)
    {

#line 796
        _S249 = _S245 > 0.0f;

#line 796
    }
    else
    {

#line 796
        _S249 = false;

#line 796
    }

#line 796
    if(_S249)
    {

#line 796
        _S249 = (hi_1->rough_1) > 0.0f;

#line 796
    }
    else
    {

#line 796
        _S249 = false;

#line 796
    }

#line 796
    if(_S249)
    {

#line 796
        float _S251 = dielectricAlbedo_0((*woL_0).z, hi_1->rough_1, _S246, _S247, kernelContext_31);
        (&s_4)->tComp_0 = 1.0f / max(_S251, 0.10000000149011612f);

#line 796
    }

    (&s_4)->coat_2 = hi_1->coat_1;
    (&s_4)->coatAlpha_0 = max(hi_1->coatRough_1 * hi_1->coatRough_1, 0.0010000000474974513f);

    (&s_4)->coatP_0 = hi_1->coat_1 * fresnelDielectric_0((*woL_0).z, 1.5f);
    if(kernelContext_31->params_0[int(29)] != 0U)
    {

#line 802
        _S249 = ((&s_4)->coat_2) > 0.0f;

#line 802
    }
    else
    {

#line 802
        _S249 = false;

#line 802
    }
    if(_S249)
    {

#line 803
        float _S252 = ggxAlbedo_0((*woL_0).z, (&s_4)->coatAlpha_0, kernelContext_31);

#line 803
        _S248 = (&s_4)->coatP_0 * _S252;

#line 803
    }
    else
    {

#line 803
        _S248 = (&s_4)->coatP_0;

#line 803
    }

#line 802
    (&s_4)->coatAtten_0 = _S248;


    (&s_4)->sheenColor_1 = hi_1->sheenColor_0;
    float _S253 = max(hi_1->sheenColor_0.x, max(hi_1->sheenColor_0.y, hi_1->sheenColor_0.z));

#line 806
    float _S254 = hi_1->sheenRough_0;
    (&s_4)->sheenAlpha_0 = hi_1->sheenRough_0 * hi_1->sheenRough_0;
    if(_S253 > 0.0f)
    {

#line 808
        float _S255 = sheenAlbedo_0((*woL_0).z, _S254, kernelContext_31);

#line 808
        _S248 = _S253 * _S255;

#line 808
    }
    else
    {

#line 808
        _S248 = 0.0f;

#line 808
    }

#line 808
    (&s_4)->sheenP_0 = _S248;
    (&s_4)->iridescence_1 = hi_1->iridescence_0;
    (&s_4)->iridescenceIor_1 = hi_1->iridescenceIor_0;
    (&s_4)->iridescenceThickness_1 = hi_1->iridescenceThickness_0;
    if((hi_1->iridescence_0) > 0.0f)
    {

#line 812
        _S249 = _S242 < 1.0f;

#line 812
    }
    else
    {

#line 812
        _S249 = false;

#line 812
    }

#line 812
    if(_S249)
    {

#line 812
        _S249 = _S245 < 1.0f;

#line 812
    }
    else
    {

#line 812
        _S249 = false;

#line 812
    }

#line 812
    if(_S249)
    {
        float3 fIridV_0 = evalThinFilmFresnelRgb_0((*woL_0).z, (&s_4)->iridescenceIor_1, (&s_4)->iridescenceThickness_1, _S246, 0.0f, _S241);

        (&s_4)->fSel_0 = mix((&s_4)->fSel_0, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&s_4)->iridescence_1);
        if(kernelContext_31->params_0[int(29)] != 0U)
        {

#line 817
            float _S256 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_31);

#line 817
            _S248 = (&s_4)->fSel_0 * _S256;

#line 817
        }
        else
        {

#line 817
            _S248 = (&s_4)->fSel_0;

#line 817
        }

#line 817
        (&s_4)->fSelEval_0 = _S248;

#line 812
    }

#line 819
    return s_4;
}


#line 873
bool vcmIsPureSpecular_0(const Surface_0 thread* s_5)
{
    bool sharpBase_0 = (max(s_5->alphaX_2, s_5->alphaY_1)) < 0.0099999997764825821f;

#line 875
    bool sharpCoat_0;
    if((s_5->coat_2) <= 0.0f)
    {

#line 876
        sharpCoat_0 = true;

#line 876
    }
    else
    {

#line 876
        sharpCoat_0 = (s_5->coatAlpha_0) < 0.0099999997764825821f;

#line 876
    }

#line 876
    bool noDiffuse_0;
    if((s_5->metallic_5) >= 0.99900001287460327f)
    {

#line 877
        noDiffuse_0 = true;

#line 877
    }
    else
    {

#line 877
        noDiffuse_0 = (s_5->transmission_3) >= 0.99900001287460327f;

#line 877
    }
    bool noSheen_0 = (s_5->sheenP_0) <= 9.9999997473787516e-05f;
    if(sharpBase_0)
    {
    }
    else
    {

#line 879
        sharpCoat_0 = false;

#line 879
    }

#line 879
    if(sharpCoat_0)
    {

#line 879
        sharpCoat_0 = noDiffuse_0;

#line 879
    }
    else
    {

#line 879
        sharpCoat_0 = false;

#line 879
    }

#line 879
    if(sharpCoat_0)
    {

#line 879
        sharpCoat_0 = noSheen_0;

#line 879
    }
    else
    {

#line 879
        sharpCoat_0 = false;

#line 879
    }

#line 879
    return sharpCoat_0;
}


#line 327
bool vcmGuideEnabled_0(KernelContext_0 thread* kernelContext_32)
{

#line 327
    return (kernelContext_32->vcmParams_0[int(3)] & 8U) != 0U;
}


#line 87
float4 vcmLoadCaster_0(uint ci_0, KernelContext_0 thread* kernelContext_33)
{
    uint o_2 = kernelContext_33->vcmParams_0[int(19)] + ci_0 * 4U;
    return float4(kernelContext_33->vcmLightWeights_0[o_2], kernelContext_33->vcmLightWeights_0[o_2 + 1U], kernelContext_33->vcmLightWeights_0[o_2 + 2U], kernelContext_33->vcmLightWeights_0[o_2 + 3U]);
}


#line 292
float vcmDirLightPosPdf_0(float3 worldPos_0, float3 lightDir_0, KernelContext_0 thread* kernelContext_34)
{

#line 292
    float _S257 = vpf_0(4U, kernelContext_34);

#line 292
    float _S258 = vpf_0(5U, kernelContext_34);

#line 292
    float _S259 = vpf_0(6U, kernelContext_34);

    float3 sceneCenter_0 = float3(_S257, _S258, _S259);

#line 294
    float _S260 = vpf_0(7U, kernelContext_34);

    float fullDiskPdf_0 = 1.0f / (3.1415927410125732f * _S260 * _S260);

#line 296
    bool _S261 = vcmGuideEnabled_0(kernelContext_34);

#line 296
    uint casterCount_0;
    if(_S261)
    {

#line 297
        casterCount_0 = kernelContext_34->vcmParams_0[int(20)];

#line 297
    }
    else
    {

#line 297
        casterCount_0 = 0U;

#line 297
    }
    if(casterCount_0 == 0U)
    {

#line 299
        return fullDiskPdf_0;
    }
    float3 dScene_0 = worldPos_0 - sceneCenter_0;
    float3 perpScene_0 = dScene_0 - lightDir_0 * float3(dot(dScene_0, lightDir_0)) ;

#line 302
    float pdf_0;
    if((dot(perpScene_0, perpScene_0)) <= (_S260 * _S260))
    {

#line 303
        pdf_0 = 0.5f * fullDiskPdf_0;

#line 303
    }
    else
    {

#line 303
        pdf_0 = 0.0f;

#line 303
    }

#line 303
    uint ci_1 = 0U;

#line 303
    float casterPdfSum_0 = 0.0f;


    for(;;)
    {

#line 306
        if(ci_1 < casterCount_0)
        {
        }
        else
        {

#line 306
            break;
        }

#line 306
        float4 _S262 = vcmLoadCaster_0(ci_1, kernelContext_34);


        float3 dC_0 = worldPos_0 - _S262.xyz;
        float3 perpC_0 = dC_0 - lightDir_0 * float3(dot(dC_0, lightDir_0)) ;
        float _S263 = _S262.w;

#line 311
        if((dot(perpC_0, perpC_0)) <= (_S263 * _S263))
        {

#line 311
            casterPdfSum_0 = casterPdfSum_0 + 1.0f / (3.1415927410125732f * _S263 * _S263);

#line 311
        }

#line 306
        ci_1 = ci_1 + 1U;

#line 306
    }

#line 315
    return pdf_0 + 0.5f * (casterPdfSum_0 / float(casterCount_0));
}


#line 350 "shaders/include/pt_core.slang"
float iesFactor_0(uint po_0, float3 d_5, KernelContext_0 thread* kernelContext_35)
{
    float _S264 = dot(d_5, float3((as_type<float>((kernelContext_35->lights_0[po_0]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 2U])))));
    float _S265 = dot(d_5, float3((as_type<float>((kernelContext_35->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_5, float3((as_type<float>((kernelContext_35->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_35->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 355
    float ph_0;
    if((abs(_S264) + abs(_S265)) > 1.00000001168609742e-07f)
    {

#line 356
        ph_0 = degrees_0(atan2(_S265, _S264));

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

    uint _S266 = min(uint(th_0), 179U);
    uint _S267 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S266);

    uint t_2 = po_0 + 9U;
    uint _S268 = t_2 + _S267 * 181U + _S266;
    uint _S269 = t_2 + (_S267 + 1U) * 181U + _S266;
    return mix(mix((as_type<float>((kernelContext_35->lights_0[_S268]))), (as_type<float>((kernelContext_35->lights_0[_S268 + 1U]))), ft_0), mix((as_type<float>((kernelContext_35->lights_0[_S269]))), (as_type<float>((kernelContext_35->lights_0[_S269 + 1U]))), ft_0), ph_0 - float(_S267));
}


#line 213 "shaders/include/vcm_core.slang"
float vcmSpotLightDirPdf_0(float3 lightPos_0, float3 spotAxis_0, float cosOuter_0, float3 dir_5, KernelContext_0 thread* kernelContext_36)
{

    if((dot(spotAxis_0, dir_5)) < cosOuter_0)
    {

#line 217
        return 0.0f;
    }

#line 218
    float unifPdf_0 = 1.0f / (6.2831854820251465f * max(1.0f - cosOuter_0, 9.9999997473787516e-06f));

#line 218
    bool _S270 = vcmGuideEnabled_0(kernelContext_36);

#line 218
    uint casterCount_1;
    if(_S270)
    {

#line 219
        casterCount_1 = kernelContext_36->vcmParams_0[int(20)];

#line 219
    }
    else
    {

#line 219
        casterCount_1 = 0U;

#line 219
    }
    if(casterCount_1 == 0U)
    {

#line 221
        return unifPdf_0;
    }

#line 221
    uint ci_2 = 0U;

#line 221
    float casterPdfSum_1 = 0.0f;


    for(;;)
    {

#line 224
        if(ci_2 < casterCount_1)
        {
        }
        else
        {

#line 224
            break;
        }

#line 224
        float4 _S271 = vcmLoadCaster_0(ci_2, kernelContext_36);


        float3 toC_0 = _S271.xyz - lightPos_0;
        float d2_0 = dot(toC_0, toC_0);
        float _S272 = _S271.w;

#line 229
        float r2_1 = _S272 * _S272;
        if(d2_0 <= (r2_1 * 1.0399999618530273f))
        {

#line 230
            casterPdfSum_1 = casterPdfSum_1 + unifPdf_0;

#line 230
        }
        else
        {

#line 237
            float cosMax_0 = sqrt(max(0.0f, 1.0f - r2_1 / d2_0));

#line 237
            float casterPdfSum_2;
            if((dot(dir_5, toC_0 / float3(sqrt(d2_0)) )) >= cosMax_0)
            {

#line 238
                casterPdfSum_2 = casterPdfSum_1 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_0, 9.99999997475242708e-07f));

#line 238
            }
            else
            {

#line 238
                casterPdfSum_2 = casterPdfSum_1;

#line 238
            }

#line 238
            casterPdfSum_1 = casterPdfSum_2;

#line 230
        }

#line 224
        ci_2 = ci_2 + 1U;

#line 224
    }

#line 242
    return 0.5f * unifPdf_0 + 0.5f * (casterPdfSum_1 / float(casterCount_1));
}


#line 48
uint vcmGuideReadBase_0(KernelContext_0 thread* kernelContext_37)
{

#line 48
    return (kernelContext_37->vcmParams_0[int(2)] & 1U) * 4112U;
}

uint vcmDirToGuideBin_0(float3 dir_6)
{
    float phi_0 = atan2(dir_6.z, dir_6.x);

#line 53
    float phi_1;
    if(phi_0 < 0.0f)
    {

#line 54
        phi_1 = phi_0 + 6.2831854820251465f;

#line 54
    }
    else
    {

#line 54
        phi_1 = phi_0;

#line 54
    }



    return min(uint((clamp(dir_6.y, -1.0f, 1.0f) * 0.5f + 0.5f) * 16.0f), 15U) * 16U + min(uint(phi_1 * 2.5464789867401123f), 15U);
}


#line 94
float vcmPointLightDirPdf_0(uint li_0, float3 lightPos_1, float3 dir_7, KernelContext_0 thread* kernelContext_38)
{

#line 94
    bool _S273 = vcmGuideEnabled_0(kernelContext_38);

#line 94
    uint casterCount_2;

    if(_S273)
    {

#line 96
        casterCount_2 = kernelContext_38->vcmParams_0[int(20)];

#line 96
    }
    else
    {

#line 96
        casterCount_2 = 0U;

#line 96
    }
    uint slot_0 = li_0 & 15U;

#line 97
    uint _S274 = vcmGuideReadBase_0(kernelContext_38);

#line 97
    bool _S275 = vcmGuideEnabled_0(kernelContext_38);

#line 97
    bool _S276;

    if(_S275)
    {

#line 99
        _S276 = slot_0 < 14U;

#line 99
    }
    else
    {

#line 99
        _S276 = false;

#line 99
    }

#line 99
    uint histTotal_0;

#line 99
    if(_S276)
    {

#line 99
        histTotal_0 = *(kernelContext_38->vcmGuideHist_0+(_S274 + 4096U + slot_0));

#line 99
    }
    else
    {

#line 99
        histTotal_0 = 0U;

#line 99
    }
    bool hasCasters_0 = casterCount_2 > 0U;
    bool hasHist_0 = histTotal_0 >= 64U;
    if(!hasCasters_0)
    {

#line 102
        _S276 = !hasHist_0;

#line 102
    }
    else
    {

#line 102
        _S276 = false;

#line 102
    }

#line 102
    if(_S276)
    {

#line 103
        return 0.07957746833562851f;
    }

#line 103
    float wCaster_0;

    if(hasCasters_0)
    {

#line 105
        wCaster_0 = 0.5f;

#line 105
    }
    else
    {

#line 105
        wCaster_0 = 0.0f;

#line 105
    }

#line 105
    float wHist_0;
    if(hasHist_0)
    {

#line 106
        if(hasCasters_0)
        {

#line 106
            wHist_0 = 0.25f;

#line 106
        }
        else
        {

#line 106
            wHist_0 = 0.40000000596046448f;

#line 106
        }

#line 106
    }
    else
    {

#line 106
        wHist_0 = 0.0f;

#line 106
    }


    float pdf_1 = (1.0f - wCaster_0 - wHist_0) * 0.07957746833562851f;

#line 109
    float pdf_2;
    if(hasCasters_0)
    {

#line 110
        uint ci_3 = 0U;

#line 110
        pdf_2 = 0.0f;


        for(;;)
        {

#line 113
            if(ci_3 < casterCount_2)
            {
            }
            else
            {

#line 113
                break;
            }

#line 113
            float4 _S277 = vcmLoadCaster_0(ci_3, kernelContext_38);


            float3 toC_1 = _S277.xyz - lightPos_1;
            float d2_1 = dot(toC_1, toC_1);
            float _S278 = _S277.w;

#line 118
            float r2_2 = _S278 * _S278;
            if(d2_1 <= (r2_2 * 1.0399999618530273f))
            {

#line 119
                pdf_2 = pdf_2 + 0.07957746833562851f;

#line 119
            }
            else
            {

#line 126
                float cosMax_1 = sqrt(max(0.0f, 1.0f - r2_2 / d2_1));

#line 126
                float casterPdfSum_3;
                if((dot(dir_7, toC_1 / float3(sqrt(d2_1)) )) >= cosMax_1)
                {

#line 127
                    casterPdfSum_3 = pdf_2 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_1, 9.99999997475242708e-07f));

#line 127
                }
                else
                {

#line 127
                    casterPdfSum_3 = pdf_2;

#line 127
                }

#line 127
                pdf_2 = casterPdfSum_3;

#line 119
            }

#line 113
            ci_3 = ci_3 + 1U;

#line 113
        }

#line 113
        pdf_2 = pdf_1 + wCaster_0 * (pdf_2 / float(casterCount_2));

#line 110
    }
    else
    {

#line 110
        pdf_2 = pdf_1;

#line 110
    }

#line 133
    if(hasHist_0)
    {

#line 133
        pdf_2 = pdf_2 + wHist_0 * (float(*(kernelContext_38->vcmGuideHist_0+(_S274 + slot_0 * 256U + vcmDirToGuideBin_0(dir_7)))) / float(histTotal_0)) * 20.371831893920898f;

#line 133
    }

#line 139
    return pdf_2;
}


#line 762 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_3, float3 d_6, float tmax_0, KernelContext_0 thread* kernelContext_39)
{
    bool _S279 = kernelContext_39->params_0[int(81)] == 0U;

#line 764
    uint layer_0 = 0U;

#line 764
    float3 _S280 = o_3;

#line 764
    float _S281 = tmax_0;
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
        (&ray_1)->Origin_0 = _S280;
        (&ray_1)->Direction_0 = d_6;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S281;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_39->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 774
            bool _S282 = ((&q_2)->next());

#line 774
            if(_S282)
            {
            }
            else
            {

#line 774
                break;
            }

#line 774
        }
        uint _S283 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 775
        if(_S283 != 1U)
        {

#line 776
            return false;
        }

#line 777
        if(_S279)
        {

#line 778
            return true;
        }

#line 779
        uint _S284 = ((&q_2)->get_committed_instance_id());

#line 779
        uint _S285 = ((&q_2)->get_committed_primitive_id());

#line 779
        float2 _S286 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 779
        float _S287 = opacityAt_0(_S284, _S285, _S286, kernelContext_39);
        if(_S287 >= 1.0f)
        {

#line 781
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S280.x))) * 73856093U) ^ ((as_type<uint>((_S280.y))) * 19349663U)) ^ ((as_type<uint>((_S280.z))) * 83492791U)) ^ ((as_type<uint>((d_6.x))) * 2654435761U)) ^ ((as_type<uint>((d_6.y))) * 40503U)) ^ ((as_type<uint>((d_6.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S287)
        {

#line 790
            return true;
        }

#line 791
        float _S288 = ((&q_2)->get_committed_distance());

#line 791
        float adv_0 = _S288 + 9.9999997473787516e-05f;
        float3 _S289 = _S280 + d_6 * float3(adv_0) ;
        float _S290 = _S281 - adv_0;
        if(_S290 <= 0.0f)
        {

#line 795
            return false;
        }

#line 765
        layer_0 = layer_0 + 1U;

#line 765
        _S280 = _S289;

#line 765
        _S281 = _S290;

#line 765
    }

#line 797
    return true;
}


#line 245
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S291 = h_7.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S291 * _S291;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_6, float ax_1, float ay_1)
{
    float _S292 = max(abs(v_6.z), 9.9999997473787516e-06f);
    float _S293 = v_6.x;

#line 235
    float _S294 = v_6.y;

#line 235
    return 2.0f * _S292 / (_S292 + sqrt(ax_1 * ax_1 * _S293 * _S293 + ay_1 * ay_1 * _S294 * _S294 + _S292 * _S292));
}


#line 253
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - saturate(c_3);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 534
float3 multiscatterFactor_0(const Surface_0 thread* s_6, float cosO_3, KernelContext_0 thread* kernelContext_40)
{
    if(kernelContext_40->params_0[int(29)] == 0U)
    {

#line 537
        return float3(1.0f) ;
    }

#line 537
    float3 _S295 = s_6->albedo_5;

#line 537
    float _S296 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_6->alphaX_2 * s_6->alphaX_2 + s_6->alphaY_1 * s_6->alphaY_1)), kernelContext_40);

    return float3(1.0f)  + _S295 * float3((1.0f / max(_S296, 0.05000000074505806f) - 1.0f)) ;
}


#line 583
float sheenCore_0(float woz_0, float wiz_0, float hz_0, float alpha_3)
{



    return (2.0f + 1.0f / alpha_3) * pow(sqrt(max(1.0f - hz_0 * hz_0, 0.0f)), 1.0f / alpha_3) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 238
float D_0(float hz_1, float alpha_4)
{
    float a2_0 = alpha_4 * alpha_4;
    float d_8 = hz_1 * hz_1 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_8 * d_8);
}


#line 225
float G1_0(float cosT_0, float alpha_5)
{
    float c2_1 = cosT_0 * cosT_0;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_5 * alpha_5 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 509
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 593
Lobes_0 evalLobes_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_0, KernelContext_0 thread* kernelContext_41)
{
    float3 hh_0 = normalize(woL_1 + wiL_0);
    float _S297 = max(dot(woL_1, hh_0), 0.0f);

    float _S298 = woL_1.z;

#line 598
    float _S299 = 4.0f * _S298;

#line 598
    float core_0 = DAniso_0(hh_0, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(woL_1, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(wiL_0, s_7->alphaX_2, s_7->alphaY_1) / _S299;

#line 598
    float _S300 = s_7->transmission_3;

#line 598
    float3 _S301 = s_7->albedo_5;

    float3 fMetal_0 = schlick_0(s_7->albedo_5, _S297);

#line 600
    float _S302 = s_7->ior_6;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S297, s_7->ior_6)) ;
    float3 fDielTrans_0 = float3(fresnelDielectric_0(_S297, s_7->eta_2)) ;

#line 602
    float _S303 = s_7->iridescence_1;

#line 602
    float3 fMetal_1;

#line 602
    float3 fDielTrans_1;

#line 602
    float3 fDielOpaque_1;
    if((s_7->iridescence_1) > 0.0f)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S297, s_7->iridescenceIor_1, s_7->iridescenceThickness_1, _S302, s_7->metallic_5, _S301);
        float3 _S304 = float3(_S303) ;
        float3 _S305 = mix(fDielOpaque_0, fIrid_0, _S304);
        float3 _S306 = mix(fDielTrans_0, fIrid_0, _S304);

#line 608
        fMetal_1 = mix(fMetal_0, fIrid_0, _S304);

#line 608
        fDielTrans_1 = _S306;

#line 608
        fDielOpaque_1 = _S305;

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
    float _S307 = s_7->metallic_5;
    float3 _S308 = float3(s_7->metallic_5)  * fMetal_1;

#line 611
    float3 _S309 = multiscatterFactor_0(s_7, _S298, kernelContext_41);

#line 611
    float3 _S310 = float3(core_0) ;
    float _S311 = 1.0f - _S307;

#line 612
    float _S312 = 1.0f - _S300;

#line 611
    (&l_1)->specular_1 = _S308 * _S309 * _S310 + float3(_S311)  * (float3(_S300)  * fDielTrans_1 * float3(s_7->tComp_0)  + float3(_S312)  * fDielOpaque_1) * _S310;

    float _S313 = wiL_0.z;

#line 613
    (&l_1)->diffuse_0 = float3((_S311 * _S312 * (1.0f - s_7->fSelEval_0)))  * _S301 * float3((_S313 / 3.1415927410125732f)) ;

#line 613
    float _S314 = s_7->sheenP_0;

    if((s_7->sheenP_0) > 0.0f)
    {

#line 615
        float3 _S315 = float3((1.0f - _S314)) ;

        (&l_1)->specular_1 = _S315 * (&l_1)->specular_1 + s_7->sheenColor_1 * float3(sheenCore_0(_S298, _S313, hh_0.z, s_7->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S315;

#line 615
    }

#line 615
    float _S316 = s_7->coat_2;

#line 620
    if((s_7->coat_2) > 0.0f)
    {

#line 620
        float3 _S317 = float3((1.0f - s_7->coatAtten_0)) ;



        (&l_1)->specular_1 = _S317 * (&l_1)->specular_1 + float3((_S316 * fresnelDielectric_0(_S297, 1.5f) * (D_0(hh_0.z, s_7->coatAlpha_0) * G1_0(_S298, s_7->coatAlpha_0) * G1_0(_S313, s_7->coatAlpha_0) / _S299))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S317;

#line 620
    }

#line 627
    return l_1;
}


#line 660
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_1, KernelContext_0 thread* kernelContext_42)
{

#line 660
    Lobes_0 _S318 = evalLobes_0(s_8, woL_2, wiL_1, kernelContext_42);


    return _S318.specular_1 + _S318.diffuse_0;
}


#line 722
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S319 = woL_3.z;

#line 726
    float _S320 = 4.0f * _S319;

    float _S321 = 1.0f - s_9->metallic_5;

#line 728
    float _S322 = 1.0f - s_9->transmission_3;
    float _S323 = wiL_2.z;
    float q_3 = (s_9->metallic_5 + _S321 * (s_9->transmission_3 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_9->eta_2) + _S322 * s_9->fSel_0)) * (G1Aniso_0(woL_3, s_9->alphaX_2, s_9->alphaY_1) * DAniso_0(hh_1, s_9->alphaX_2, s_9->alphaY_1) / _S320) + _S321 * _S322 * (1.0f - s_9->fSel_0) * _S323 / 3.1415927410125732f;

#line 730
    float _S324 = s_9->sheenP_0;

#line 730
    float q_4;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 731
        q_4 = (1.0f - _S324) * q_3 + _S324 * _S323 / 3.1415927410125732f;

#line 731
    }
    else
    {

#line 731
        q_4 = q_3;

#line 731
    }

    if((s_9->coat_2) > 0.0f)
    {

#line 733
        q_4 = (1.0f - s_9->coatP_0) * q_4 + s_9->coatP_0 * (G1_0(_S319, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / _S320);

#line 733
    }

#line 738
    return q_4;
}


#line 632
float3 evalTransmissive_0(const Surface_0 thread* s_10, float3 woL_4, float3 wiL_3)
{

#line 632
    float _S325 = s_10->transmission_3;

#line 632
    bool _S326;

    if((s_10->transmission_3) <= 0.0f)
    {

#line 634
        _S326 = true;

#line 634
    }
    else
    {

#line 634
        _S326 = (s_10->metallic_5) >= 1.0f;

#line 634
    }

#line 634
    if(_S326)
    {

#line 634
        _S326 = true;

#line 634
    }
    else
    {

#line 634
        _S326 = (s_10->alpha_2) < 0.0020000000949949026f;

#line 634
    }

#line 634
    if(_S326)
    {

#line 634
        _S326 = true;

#line 634
    }
    else
    {

#line 634
        _S326 = (wiL_3.z) >= 0.0f;

#line 634
    }

#line 634
    if(_S326)
    {

#line 635
        return float3(0.0f) ;
    }

#line 635
    float _S327 = s_10->eta_2;
    if((abs(s_10->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 637
        return float3(0.0f) ;
    }

#line 638
    float3 ht_0 = - (woL_4 + float3(_S327)  * wiL_3);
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

    float vh_0 = dot(woL_4, ht_2);
    float lh_0 = dot(wiL_3, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 647
        _S326 = true;

#line 647
    }
    else
    {

#line 647
        _S326 = lh_0 >= 0.0f;

#line 647
    }

#line 647
    if(_S326)
    {

#line 648
        return float3(0.0f) ;
    }

#line 649
    float denom_0 = vh_0 + _S327 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 652
        return float3(0.0f) ;
    }



    return s_10->albedo_5 * float3(((1.0f - s_10->metallic_5) * _S325 * (1.0f - s_10->sheenP_0) * (1.0f - s_10->coatAtten_0) * s_10->tComp_0 * (vh_0 * abs(lh_0) / max(woL_4.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S327)) * DAniso_0(ht_2, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(woL_4, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(wiL_3, s_10->alphaX_2, s_10->alphaY_1)) / denom2_0))) ;
}


#line 450
uint sampleAlias_0(float device* table_0, uint base_1, uint n_6, float u_3)
{
    float x_6 = u_3 * float(n_6);
    uint _S328 = min(uint(x_6), n_6 - 1U);

    uint _S329 = base_1 + 2U * _S328;

#line 455
    uint _S330;

#line 455
    if((x_6 - float(_S328)) < table_0[_S329])
    {

#line 455
        _S330 = _S328;

#line 455
    }
    else
    {

#line 455
        _S330 = (as_type<uint>((table_0[_S329 + 1U])));

#line 455
    }

#line 455
    return _S330;
}

float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_3, float3 thread* le_2, KernelContext_0 thread* kernelContext_43)
{
    uint w_4 = kernelContext_43->params_0[int(24)];
    uint h_8 = kernelContext_43->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_43->envMarginal_0, 0U, h_8, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_43->envCond_0, j_4 * w_4 * 2U, w_4, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_4) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 466
    float3 _S331 = envTexel_0(i_7, j_4, kernelContext_43);
    *le_2 = _S331;
    float _S332 = lum_0(_S331);

#line 468
    float _S333 = pf_0(26U, kernelContext_43);

#line 468
    *pdf_3 = _S332 * _S333;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 823 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeLightVertSurface_0(const VcmLightVertex_0 thread* lv_0, float3 woCamW_0, float3 thread* T_2, float3 thread* B_2, float3 thread* woCamL_0, KernelContext_0 thread* kernelContext_44)
{

#line 823
    float3 _S334 = lv_0->ns_0;

    basis_0(lv_0->ns_0, T_2, B_2);
    *woCamL_0 = float3(dot(woCamW_0, *T_2), dot(woCamW_0, *B_2), max(dot(woCamW_0, _S334), 9.9999997473787516e-05f));
    bool outside_3 = ((lv_0->flags_0) & 4U) != 0U;
    uint mi_3 = lv_0->matIdx_0 * 48U;

#line 828
    float _S335 = lv_0->rough_0;
    float _S336 = max(lv_0->rough_0 * lv_0->rough_0, 0.0010000000474974513f);
    float transmission_4 = clamp(kernelContext_44->materials_0[mi_3 + 8U], 0.0f, 1.0f);
    thread Surface_0 s_11;

#line 831
    float3 _S337 = lv_0->albedo_0;
    (&s_11)->albedo_5 = lv_0->albedo_0;

#line 832
    float _S338 = lv_0->metallic_0;
    (&s_11)->metallic_5 = lv_0->metallic_0;
    (&s_11)->alpha_2 = _S336;
    (&s_11)->alphaX_2 = _S336;
    (&s_11)->alphaY_1 = _S336;
    (&s_11)->transmission_3 = transmission_4;

#line 837
    float _S339 = lv_0->ior_0;
    (&s_11)->ior_6 = lv_0->ior_0;

#line 838
    float _S340;
    if(outside_3)
    {

#line 839
        _S340 = _S339;

#line 839
    }
    else
    {

#line 839
        _S340 = 1.0f / _S339;

#line 839
    }

#line 839
    (&s_11)->eta_2 = _S340;
    (&s_11)->fSel_0 = fresnelDielectric_0((*woCamL_0).z, _S339);

#line 840
    bool _S341;
    if(kernelContext_44->params_0[int(29)] != 0U)
    {

#line 841
        _S341 = transmission_4 < 1.0f;

#line 841
    }
    else
    {

#line 841
        _S341 = false;

#line 841
    }
    if(_S341)
    {

#line 842
        float _S342 = ggxAlbedo_0((*woCamL_0).z, _S336, kernelContext_44);

#line 842
        _S340 = (&s_11)->fSel_0 * _S342;

#line 842
    }
    else
    {

#line 842
        _S340 = (&s_11)->fSel_0;

#line 842
    }

#line 841
    (&s_11)->fSelEval_0 = _S340;


    (&s_11)->tComp_0 = 1.0f;
    if(kernelContext_44->params_0[int(29)] != 0U)
    {

#line 845
        _S341 = transmission_4 > 0.0f;

#line 845
    }
    else
    {

#line 845
        _S341 = false;

#line 845
    }

#line 845
    if(_S341)
    {

#line 845
        _S341 = _S335 > 0.0f;

#line 845
    }
    else
    {

#line 845
        _S341 = false;

#line 845
    }

#line 845
    if(_S341)
    {

#line 845
        float _S343 = dielectricAlbedo_0((*woCamL_0).z, _S335, _S339, outside_3, kernelContext_44);
        (&s_11)->tComp_0 = 1.0f / max(_S343, 0.10000000149011612f);

#line 845
    }

    (&s_11)->coat_2 = lv_0->coat_0;
    (&s_11)->coatAlpha_0 = max(lv_0->coatRough_0 * lv_0->coatRough_0, 0.0010000000474974513f);

    (&s_11)->coatP_0 = lv_0->coat_0 * fresnelDielectric_0((*woCamL_0).z, 1.5f);
    if(kernelContext_44->params_0[int(29)] != 0U)
    {

#line 851
        _S341 = ((&s_11)->coat_2) > 0.0f;

#line 851
    }
    else
    {

#line 851
        _S341 = false;

#line 851
    }
    if(_S341)
    {

#line 852
        float _S344 = ggxAlbedo_0((*woCamL_0).z, (&s_11)->coatAlpha_0, kernelContext_44);

#line 852
        _S340 = (&s_11)->coatP_0 * _S344;

#line 852
    }
    else
    {

#line 852
        _S340 = (&s_11)->coatP_0;

#line 852
    }

#line 851
    (&s_11)->coatAtten_0 = _S340;

#line 851
    float3 _S345;


    if(outside_3)
    {

#line 854
        _S345 = float3(kernelContext_44->materials_0[mi_3 + 18U], kernelContext_44->materials_0[mi_3 + 19U], kernelContext_44->materials_0[mi_3 + 20U]);

#line 854
    }
    else
    {

#line 854
        _S345 = float3(0.0f) ;

#line 854
    }

#line 854
    (&s_11)->sheenColor_1 = _S345;
    float _S346 = max(_S345.x, max(_S345.y, _S345.z));
    float _S347 = max(kernelContext_44->materials_0[mi_3 + 17U], 0.070000000298023224f);
    (&s_11)->sheenAlpha_0 = _S347 * _S347;
    if(_S346 > 0.0f)
    {

#line 858
        float _S348 = sheenAlbedo_0((*woCamL_0).z, _S347, kernelContext_44);

#line 858
        _S340 = _S346 * _S348;

#line 858
    }
    else
    {

#line 858
        _S340 = 0.0f;

#line 858
    }

#line 858
    (&s_11)->sheenP_0 = _S340;
    if(outside_3)
    {

#line 859
        _S340 = clamp(kernelContext_44->materials_0[mi_3 + 42U], 0.0f, 1.0f);

#line 859
    }
    else
    {

#line 859
        _S340 = 0.0f;

#line 859
    }

#line 859
    (&s_11)->iridescence_1 = _S340;
    (&s_11)->iridescenceIor_1 = max(kernelContext_44->materials_0[mi_3 + 43U], 1.0f);
    (&s_11)->iridescenceThickness_1 = kernelContext_44->materials_0[mi_3 + 45U];
    if(_S340 > 0.0f)
    {

#line 862
        _S341 = _S338 < 1.0f;

#line 862
    }
    else
    {

#line 862
        _S341 = false;

#line 862
    }

#line 862
    if(_S341)
    {

#line 862
        _S341 = transmission_4 < 1.0f;

#line 862
    }
    else
    {

#line 862
        _S341 = false;

#line 862
    }

#line 862
    if(_S341)
    {
        float3 fIridV_1 = evalThinFilmFresnelRgb_0((*woCamL_0).z, (&s_11)->iridescenceIor_1, (&s_11)->iridescenceThickness_1, _S339, 0.0f, _S337);

        (&s_11)->fSel_0 = mix((&s_11)->fSel_0, clamp(max(fIridV_1.x, max(fIridV_1.y, fIridV_1.z)), 0.019999999552965164f, 0.99000000953674316f), (&s_11)->iridescence_1);
        if(kernelContext_44->params_0[int(29)] != 0U)
        {

#line 867
            float _S349 = ggxAlbedo_0((*woCamL_0).z, _S336, kernelContext_44);

#line 867
            _S340 = (&s_11)->fSel_0 * _S349;

#line 867
        }
        else
        {

#line 867
            _S340 = (&s_11)->fSel_0;

#line 867
        }

#line 867
        (&s_11)->fSelEval_0 = _S340;

#line 862
    }

#line 869
    return s_11;
}


#line 49
uint vcmGuideWriteBase_0(KernelContext_0 thread* kernelContext_45)
{

#line 49
    return ((kernelContext_45->vcmParams_0[int(2)] + 1U) & 1U) * 4112U;
}


#line 71
void vcmRecordGuideFeedback_0(uint guideKey_1, float3 contrib_0, KernelContext_0 thread* kernelContext_46)
{

#line 71
    bool _S350 = vcmGuideEnabled_0(kernelContext_46);

    if(!_S350)
    {

#line 74
        return;
    }

#line 75
    uint slot_1 = guideKey_1 >> 16U;
    if(slot_1 >= 14U)
    {

#line 77
        return;
    }

#line 78
    float l_2 = lum_0(contrib_0);

#line 78
    bool _S351;
    if(l_2 <= 9.99999997475242708e-07f)
    {

#line 79
        _S351 = true;

#line 79
    }
    else
    {

#line 79
        _S351 = isnan(l_2);

#line 79
    }

#line 79
    if(_S351)
    {

#line 79
        _S351 = true;

#line 79
    }
    else
    {

#line 79
        _S351 = isinf(l_2);

#line 79
    }

#line 79
    if(_S351)
    {

#line 80
        return;
    }

#line 81
    uint bin_0 = guideKey_1 & 255U;
    uint score_0 = clamp(uint(l_2 * 32.0f) + 1U, 1U, 512U);

#line 82
    uint _S352 = vcmGuideWriteBase_0(kernelContext_46);
    uint _S353 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_46->vcmGuideHist_0+(_S352 + slot_1 * 256U + bin_0))), score_0, memory_order_relaxed);
    return;
}


#line 282 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_2, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_2.x, ay_2 * wo_2.y, wo_2.z));
    float _S354 = vh_1.x;

#line 285
    float _S355 = vh_1.y;

#line 285
    float lensq_0 = _S354 * _S354 + _S355 * _S355;

#line 285
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 286
        t1_1 = float3(- _S355, _S354, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 286
    }
    else
    {

#line 286
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 286
    }

    float r_3 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_5 = r_3 * cos(phi_3);

    float s_12 = 0.5f * (1.0f + vh_1.z);
    float _S356 = 1.0f - a_5 * a_5;

#line 293
    float b_1 = (1.0f - s_12) * sqrt(_S356) + s_12 * (r_3 * sin(phi_3));
    float3 nh_0 = float3(a_5)  * t1_1 + float3(b_1)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S356 - b_1 * b_1)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_3, float alpha_6, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_3, alpha_6, alpha_6, u1_3, u2_3);
}


#line 218
float3 cosineLocal_0(float u1_4, float u2_4)
{
    float r_4 = sqrt(u1_4);
    float phi_4 = 6.2831854820251465f * u2_4;
    return float3(r_4 * cos(phi_4), r_4 * sin(phi_4), sqrt(max(0.0f, 1.0f - u1_4)));
}


#line 884 "shaders/include/vcm_core.slang"
struct VcmBsdfSample_0
{
    bool ok_0;
    float3 wiWorld_0;
    float3 weight_0;
    float pdfFwd_0;
    float pdfRev_0;
    float cosOut_1;
    bool isDelta_0;
    bool refracted_0;
    uint lobeCls_0;
};

VcmBsdfSample_0 vcmSampleBsdf_0(const VcmHitInfo_0 thread* hi_2, float3 woW_1, bool isLightPath_0, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_47)
{
    float3 _S357 = float3(0.0f) ;

#line 899
    thread VcmBsdfSample_0 res_0;

#line 899
    (&res_0)->ok_0 = false;

#line 899
    (&res_0)->wiWorld_0 = _S357;

#line 899
    (&res_0)->weight_0 = _S357;

#line 899
    (&res_0)->pdfFwd_0 = 0.0f;

#line 899
    (&res_0)->pdfRev_0 = 0.0f;

#line 899
    (&res_0)->cosOut_1 = 0.0f;

#line 899
    (&res_0)->isDelta_0 = false;

#line 899
    (&res_0)->refracted_0 = false;

#line 899
    (&res_0)->lobeCls_0 = 0U;
    thread float3 woL_5;

#line 900
    Surface_0 _S358 = vcmMakeSurface_0(hi_2, woW_1, &woL_5, kernelContext_47);

    float coatF_0 = fresnelDielectric_0(woL_5.z, 1.5f);
    float coatBaseScale_0 = (1.0f - _S358.coatAtten_0) / max(1.0f - _S358.coatP_0, 9.9999997473787516e-05f);
    float diffMsScale_0 = (1.0f - _S358.fSelEval_0) / max(1.0f - _S358.fSel_0, 9.9999997473787516e-05f);

#line 904
    float uc_0;

    if((_S358.coat_2) > 0.0f)
    {

#line 906
        float _S359 = Rng_next_0(rng_2);

#line 906
        uc_0 = _S359;

#line 906
    }
    else
    {

#line 906
        uc_0 = 1.0f;

#line 906
    }

#line 906
    float us_0;
    if((_S358.sheenP_0) > 0.0f)
    {

#line 907
        float _S360 = Rng_next_0(rng_2);

#line 907
        us_0 = _S360;

#line 907
    }
    else
    {

#line 907
        us_0 = 1.0f;

#line 907
    }
    float lobe_0 = Rng_next_0(rng_2);
    float u1_5 = Rng_next_0(rng_2);
    float u2_5 = Rng_next_0(rng_2);
    float u3_1 = Rng_next_0(rng_2);

#line 911
    float pdfFwd_1;

#line 911
    float3 wiL_4;

#line 911
    float3 w_5;

#line 911
    bool ok_1;

#line 911
    bool refracted_1;

#line 911
    uint lobeCls_1;

#line 919
    if(uc_0 < (_S358.coatP_0))
    {
        float3 h_9 = sampleVndf_0(woL_5, _S358.coatAlpha_0, u1_5, u2_5);
        float woh_0 = dot(woL_5, h_9);
        float3 wiL_5 = float3((2.0f * woh_0))  * h_9 - woL_5;
        float _S361 = wiL_5.z;
        float3 _S362 = float3((fresnelDielectric_0(woh_0, 1.5f) / max(coatF_0, 9.9999997473787516e-06f) * G1_0(max(_S361, 0.0f), _S358.coatAlpha_0))) ;

#line 925
        ok_1 = _S361 > 0.0f;

#line 925
        wiL_4 = wiL_5;

#line 925
        refracted_1 = false;

#line 925
        lobeCls_1 = 1U;

#line 925
        w_5 = _S362;

#line 919
    }
    else
    {

#line 927
        if(us_0 < (_S358.sheenP_0))
        {
            float3 wiL_6 = cosineLocal_0(u1_5, u2_5);

            float _S363 = wiL_6.z;

#line 931
            float3 _S364 = _S358.sheenColor_1 * float3(sheenCore_0(woL_5.z, _S363, normalize(woL_5 + wiL_6).z, _S358.sheenAlpha_0))  * float3(3.1415927410125732f)  / float3(max(_S363 * _S358.sheenP_0, 9.99999997475242708e-07f))  * float3(coatBaseScale_0) ;

#line 931
            ok_1 = true;

#line 931
            wiL_4 = wiL_6;

#line 931
            refracted_1 = false;

#line 931
            lobeCls_1 = 1U;

#line 931
            w_5 = _S364;

#line 927
        }
        else
        {



            if(lobe_0 < (_S358.metallic_5))
            {
                float3 h_10 = sampleVndfAniso_0(woL_5, _S358.alphaX_2, _S358.alphaY_1, u1_5, u2_5);
                float woh_1 = dot(woL_5, h_10);
                float3 wiL_7 = float3((2.0f * woh_1))  * h_10 - woL_5;
                bool _S365 = (wiL_7.z) > 0.0f;
                float3 fM_0 = schlick_0(_S358.albedo_5, woh_1);
                if((_S358.iridescence_1) > 0.0f)
                {

#line 940
                    wiL_4 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_1, _S358.iridescenceIor_1, _S358.iridescenceThickness_1, _S358.ior_6, 1.0f, _S358.albedo_5), float3(_S358.iridescence_1) );

#line 940
                }
                else
                {

#line 940
                    wiL_4 = fM_0;

#line 940
                }

                float _S366 = woL_5.z;

#line 942
                thread Surface_0 _S367 = _S358;

#line 942
                float3 _S368 = multiscatterFactor_0(&_S367, _S366, kernelContext_47);

#line 942
                float3 _S369 = wiL_4 * _S368 * float3(G1Aniso_0(wiL_7, _S358.alphaX_2, _S358.alphaY_1))  * float3(coatBaseScale_0) ;

#line 942
                ok_1 = _S365;

#line 942
                wiL_4 = wiL_7;

#line 942
                refracted_1 = false;

#line 942
                lobeCls_1 = 1U;

#line 942
                w_5 = _S369;

#line 933
            }
            else
            {

#line 944
                if(lobe_0 < (_S358.metallic_5 + (1.0f - _S358.metallic_5) * _S358.transmission_3))
                {
                    float3 h_11 = sampleVndfAniso_0(woL_5, _S358.alphaX_2, _S358.alphaY_1, u1_5, u2_5);
                    float woh_2 = dot(woL_5, h_11);
                    float fDie_0 = fresnelDielectric_0(woh_2, _S358.eta_2);

                    if((_S358.iridescence_1) > 0.0f)
                    {

#line 950
                        wiL_4 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_2, _S358.iridescenceIor_1, _S358.iridescenceThickness_1, _S358.ior_6, 0.0f, _S358.albedo_5), float3(_S358.iridescence_1) );

#line 950
                    }
                    else
                    {

#line 950
                        wiL_4 = float3(fDie_0) ;

#line 950
                    }

#line 950
                    float3 w_6;

                    if(u3_1 < fDie_0)
                    {
                        float3 wiL_8 = float3((2.0f * woh_2))  * h_11 - woL_5;

                        float3 _S370 = wiL_4 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_8, _S358.alphaX_2, _S358.alphaY_1) * _S358.tComp_0 * coatBaseScale_0)) ;

#line 956
                        ok_1 = (wiL_8.z) > 0.0f;

#line 956
                        w_5 = wiL_8;

#line 956
                        refracted_1 = false;

#line 956
                        lobeCls_1 = 1U;

#line 956
                        w_6 = _S370;

#line 952
                    }
                    else
                    {

#line 960
                        float r_5 = 1.0f / _S358.eta_2;
                        float _S371 = r_5 * r_5;

#line 961
                        float k_2 = 1.0f - _S371 * (1.0f - woh_2 * woh_2);
                        float3 wiL_9 = - woL_5 * float3(r_5)  + float3((r_5 * woh_2 - sqrt(max(k_2, 0.0f))))  * h_11;
                        if((wiL_9.z) < 0.0f)
                        {

#line 963
                            ok_1 = k_2 > 0.0f;

#line 963
                        }
                        else
                        {

#line 963
                            ok_1 = false;

#line 963
                        }

#line 968
                        if(isLightPath_0)
                        {

#line 968
                            pdfFwd_1 = 1.0f;

#line 968
                        }
                        else
                        {

#line 968
                            pdfFwd_1 = _S371;

#line 968
                        }
                        float3 _S372 = _S358.albedo_5 * ((float3(1.0f)  - wiL_4) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((G1Aniso_0(wiL_9, _S358.alphaX_2, _S358.alphaY_1) * pdfFwd_1 * _S358.tComp_0 * coatBaseScale_0)) ;

#line 969
                        w_5 = wiL_9;

#line 969
                        refracted_1 = true;

#line 969
                        lobeCls_1 = 2U;

#line 969
                        w_6 = _S372;

#line 952
                    }

#line 952
                    wiL_4 = w_5;

#line 952
                    w_5 = w_6;

#line 944
                }
                else
                {

#line 972
                    if(u3_1 < (_S358.fSel_0))
                    {
                        float3 h_12 = sampleVndfAniso_0(woL_5, _S358.alphaX_2, _S358.alphaY_1, u1_5, u2_5);
                        float woh_3 = dot(woL_5, h_12);
                        float3 wiL_10 = float3((2.0f * woh_3))  * h_12 - woL_5;
                        bool _S373 = (wiL_10.z) > 0.0f;
                        float3 fD_0 = float3(fresnelDielectric_0(woh_3, _S358.ior_6)) ;
                        if((_S358.iridescence_1) > 0.0f)
                        {

#line 979
                            wiL_4 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_3, _S358.iridescenceIor_1, _S358.iridescenceThickness_1, _S358.ior_6, 0.0f, _S358.albedo_5), float3(_S358.iridescence_1) );

#line 979
                        }
                        else
                        {

#line 979
                            wiL_4 = fD_0;

#line 979
                        }

                        float3 _S374 = wiL_4 / float3(max(_S358.fSel_0, 9.9999997473787516e-06f))  * float3((G1Aniso_0(wiL_10, _S358.alphaX_2, _S358.alphaY_1) * coatBaseScale_0)) ;

#line 981
                        ok_1 = _S373;

#line 981
                        wiL_4 = wiL_10;

#line 981
                        lobeCls_1 = 1U;

#line 981
                        w_5 = _S374;

#line 972
                    }
                    else
                    {

#line 985
                        float3 _S375 = cosineLocal_0(u1_5, u2_5);
                        float3 _S376 = _S358.albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 986
                        ok_1 = true;

#line 986
                        wiL_4 = _S375;

#line 986
                        lobeCls_1 = 0U;

#line 986
                        w_5 = _S376;

#line 972
                    }

#line 972
                    refracted_1 = false;

#line 944
                }

#line 933
            }

#line 927
        }

#line 919
    }

#line 990
    if(!ok_1)
    {

#line 991
        return res_0;
    }
    float _S377 = wiL_4.z;

#line 993
    float3 _S378 = hi_2->n_4;

#line 993
    float3 wiWorld_1 = normalize(float3(wiL_4.x)  * hi_2->T_0 + float3(wiL_4.y)  * hi_2->B_0 + float3(_S377)  * hi_2->n_4);

#line 993
    float3 _S379 = hi_2->ng_3;
    float side_0 = dot(wiWorld_1, hi_2->ng_3);
    if(refracted_1)
    {

#line 995
        ok_1 = side_0 >= 0.0f;

#line 995
    }
    else
    {

#line 995
        ok_1 = side_0 <= 0.0f;

#line 995
    }

#line 995
    if(ok_1)
    {

#line 996
        return res_0;
    }

#line 996
    thread Surface_0 _S380 = _S358;

#line 996
    bool _S381 = vcmIsPureSpecular_0(&_S380);

#line 996
    bool isDelta_1;


    if(refracted_1)
    {

#line 999
        isDelta_1 = true;

#line 999
    }
    else
    {

#line 999
        isDelta_1 = _S381;

#line 999
    }
    float _S382 = max(abs(_S377), 9.9999997473787516e-05f);

#line 1000
    float pdfRev_1;



    if(!isDelta_1)
    {

#line 1004
        thread Surface_0 _S383 = _S358;

#line 1004
        float _S384 = reflectivePdf_0(&_S383, woL_5, wiL_4);

        float _S385 = max(_S384, 9.99999997475242708e-07f);
        thread float3 revWoL_0;

#line 1007
        Surface_0 _S386 = vcmMakeSurface_0(hi_2, wiWorld_1, &revWoL_0, kernelContext_47);

#line 1007
        thread Surface_0 _S387 = _S386;

#line 1007
        float _S388 = reflectivePdf_0(&_S387, revWoL_0, woL_5);

        float _S389 = max(_S388, 9.99999997475242708e-07f);

        if(isLightPath_0)
        {

#line 1011
            thread Surface_0 _S390 = _S386;

#line 1011
            float3 _S391 = evalReflective_0(&_S390, revWoL_0, woL_5, kernelContext_47);

#line 1011
            w_5 = _S391 / float3(_S385)  * float3((abs(side_0) / max(abs(dot(woW_1, _S379)), 9.9999997473787516e-05f))) ;

#line 1011
        }

#line 1011
        pdfFwd_1 = _S385;

#line 1011
        pdfRev_1 = _S389;

#line 1004
    }
    else
    {

#line 1021
        if(isLightPath_0)
        {

#line 1021
            w_5 = w_5 * float3(clamp(abs(dot(woW_1, _S378)) * abs(side_0) / max(abs(dot(woW_1, _S379)) * abs(dot(wiWorld_1, _S378)), 9.9999997473787516e-05f), 0.0f, 4.0f)) ;

#line 1021
        }

#line 1021
        pdfFwd_1 = 1.0f;

#line 1021
        pdfRev_1 = 1.0f;

#line 1004
    }

#line 1030
    (&res_0)->ok_0 = true;
    (&res_0)->wiWorld_0 = wiWorld_1;
    (&res_0)->weight_0 = w_5;
    (&res_0)->pdfFwd_0 = pdfFwd_1;
    (&res_0)->pdfRev_0 = pdfRev_1;
    (&res_0)->cosOut_1 = _S382;
    (&res_0)->isDelta_0 = isDelta_1;
    (&res_0)->refracted_0 = refracted_1;
    (&res_0)->lobeCls_0 = lobeCls_1;
    return res_0;
}


#line 1052
float3 vcmBeerLambertSigmaA_0(float3 volAbs_1, float volDensity_1)
{
    return - log(max(volAbs_1, float3(0.0020000000949949026f) )) * float3(volDensity_1) ;
}


#line 404
struct VcmMisState_0
{
    float dVCM_1;
    float dVC_1;
    float dVM_1;
};


#line 9 "shaders/vcm_camera_trace.slang"
[[kernel]] void vcm_camera_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* vcmParams_1 [[buffer(20)]], uint device* vcmLightPaths_1 [[buffer(22)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* vcmGridCounts_1 [[buffer(26)]], uint device* vcmGridSorted_1 [[buffer(27)]], uint device* vcmLightVerts_1 [[buffer(21)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* vcmLightWeights_1 [[buffer(25)]], uint device* vcmGuideHist_1 [[buffer(28)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* accum_1 [[buffer(8)]])
{

#line 9
    float3 radiance_0;

#line 9
    float directPdfW_1;

#line 9
    thread KernelContext_0 kernelContext_48;

#line 9
    (&kernelContext_48)->params_0 = params_1;

#line 9
    (&kernelContext_48)->vcmParams_0 = vcmParams_1;

#line 9
    (&kernelContext_48)->vcmLightPaths_0 = vcmLightPaths_1;

#line 9
    (&kernelContext_48)->scene_0 = scene_1;

#line 9
    (&kernelContext_48)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_48)->instances_0 = instances_1;

#line 9
    (&kernelContext_48)->materials_0 = materials_1;

#line 9
    (&kernelContext_48)->indices_0 = indices_1;

#line 9
    (&kernelContext_48)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_48)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_48)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_48)->vcmGridCounts_0 = vcmGridCounts_1;

#line 9
    (&kernelContext_48)->vcmGridSorted_0 = vcmGridSorted_1;

#line 9
    (&kernelContext_48)->vcmLightVerts_0 = vcmLightVerts_1;

#line 9
    (&kernelContext_48)->positions_0 = positions_1;

#line 9
    (&kernelContext_48)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_48)->lights_0 = lights_1;

#line 9
    (&kernelContext_48)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_48)->vcmLightWeights_0 = vcmLightWeights_1;

#line 9
    (&kernelContext_48)->vcmGuideHist_0 = vcmGuideHist_1;

#line 9
    (&kernelContext_48)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_48)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_48)->envCond_0 = envCond_1;

#line 9
    (&kernelContext_48)->accum_0 = accum_1;

    uint w_7 = params_1[int(0)];
    uint h_13 = params_1[int(1)];
    uint _S392 = tid_0.x;

#line 13
    bool hasBg_0;

#line 13
    if(_S392 >= w_7)
    {

#line 13
        hasBg_0 = true;

#line 13
    }
    else
    {

#line 13
        hasBg_0 = (tid_0.y) >= h_13;

#line 13
    }

#line 13
    if(hasBg_0)
    {

#line 14
        return;
    }
    uint _S393 = tid_0.y;

#line 16
    uint pixel_1 = _S393 * w_7 + _S392;
    uint iteration_0 = (&kernelContext_48)->vcmParams_0[int(2)];
    uint _S394 = (&kernelContext_48)->params_0[int(7)];
    uint lightPathCount_0 = (&kernelContext_48)->vcmParams_0[int(0)];

#line 19
    float _S395 = vpf_0(8U, &kernelContext_48);

#line 19
    float _S396 = vpf_0(9U, &kernelContext_48);

#line 19
    float _S397 = vpf_0(10U, &kernelContext_48);

#line 19
    float _S398 = vpf_0(11U, &kernelContext_48);

#line 19
    float _S399 = vpf_0(12U, &kernelContext_48);

#line 19
    float _S400 = vpf_0(13U, &kernelContext_48);

#line 19
    float _S401 = vpf_0(14U, &kernelContext_48);

#line 19
    float _S402 = vpf_0(15U, &kernelContext_48);

#line 28
    uint _S403 = (&kernelContext_48)->vcmParams_0[int(16)];

#line 28
    float _S404 = vpf_0(18U, &kernelContext_48);

#line 28
    float _S405 = vpf_0(24U, &kernelContext_48);

#line 28
    float _S406 = vpf_0(26U, &kernelContext_48);

#line 28
    float _S407 = vpf_0(7U, &kernelContext_48);

#line 28
    bool _S408 = vcmVcEnabled_0(&kernelContext_48);

#line 28
    bool _S409 = vcmVmEnabled_0(&kernelContext_48);

#line 28
    bool _S410 = vcmLtEnabled_0(&kernelContext_48);

#line 28
    PathState_0 _S411 = generatePathFor_0(_S392, _S393, iteration_0, &kernelContext_48);

#line 42
    float3 _S412 = float3(1.0f) ;
    thread Rng_0 rng_3;
    (&rng_3)->state_0 = _S411.rng_0;

#line 44
    float _S413 = vcmCameraRayPdfW_0(_S411.dir_0, &kernelContext_48);



    thread VcmMisState_0 mis_0;

#line 48
    float pEnvNee_1;
    if(_S410)
    {

#line 49
        pEnvNee_1 = vcmMis_0(float(lightPathCount_0) / max(_S413, 9.999999960041972e-13f));

#line 49
    }
    else
    {

#line 49
        pEnvNee_1 = 0.0f;

#line 49
    }

#line 49
    (&mis_0)->dVCM_1 = pEnvNee_1;
    (&mis_0)->dVC_1 = 0.0f;
    (&mis_0)->dVM_1 = 0.0f;

#line 56
    float3 _S414 = float3(0.0f) ;

#line 65
    bool _S415 = lightPathCount_0 > 0U;

#line 65
    uint pairedPath_0;

#line 65
    if(_S415)
    {

#line 65
        uint _S416 = pixel_1 % lightPathCount_0;

#line 65
        pairedPath_0 = _S416;

#line 65
    }
    else
    {

#line 65
        pairedPath_0 = 0U;

#line 65
    }
    if(_S408)
    {

#line 66
        hasBg_0 = _S415;

#line 66
    }
    else
    {

#line 66
        hasBg_0 = false;

#line 66
    }

#line 66
    uint _S417;

#line 66
    if(hasBg_0)
    {

#line 66
        _S417 = *((&kernelContext_48)->vcmLightPaths_0+2U * pairedPath_0);

#line 66
    }
    else
    {

#line 66
        _S417 = 0U;

#line 66
    }
    if(_S408)
    {

#line 67
        hasBg_0 = _S415;

#line 67
    }
    else
    {

#line 67
        hasBg_0 = false;

#line 67
    }

#line 67
    if(hasBg_0)
    {

#line 67
        pairedPath_0 = *((&kernelContext_48)->vcmLightPaths_0+(2U * pairedPath_0 + 1U));

#line 67
    }
    else
    {

#line 67
        pairedPath_0 = 0U;

#line 67
    }

    uint emitterCount_1 = (&kernelContext_48)->params_0[int(23)];

#line 69
    float _S418 = pf_0(20U, &kernelContext_48);

#line 69
    float _S419 = pf_0(21U, &kernelContext_48);

#line 69
    float _S420 = pf_0(22U, &kernelContext_48);
    float3 sky_1 = float3(_S418, _S419, _S420);
    bool hasEnv_1 = (&kernelContext_48)->params_0[int(24)] > 0U;
    if(hasEnv_1)
    {

#line 72
        hasBg_0 = true;

#line 72
    }
    else
    {

#line 72
        hasBg_0 = any(sky_1 > (float3(0.0f) ));

#line 72
    }
    if(hasBg_0)
    {

#line 73
        if(emitterCount_1 > 0U)
        {

#line 73
            pEnvNee_1 = 0.5f;

#line 73
        }
        else
        {

#line 73
            pEnvNee_1 = 1.0f;

#line 73
        }

#line 73
    }
    else
    {

#line 73
        pEnvNee_1 = 0.0f;

#line 73
    }
    bool _S421 = emitterCount_1 > 0U;

#line 74
    float _S422;

#line 74
    if(_S421)
    {

#line 74
        _S422 = 1.0f - pEnvNee_1;

#line 74
    }
    else
    {

#line 74
        _S422 = 0.0f;

#line 74
    }

#line 74
    float3 org_5 = _S411.org_0;

#line 74
    float3 dir_8 = _S411.dir_0;

#line 74
    uint cls_2 = 0U;

#line 74
    bool inVolume_0 = false;

#line 74
    float volDensity_2 = 0.0f;

#line 74
    float3 volSigmaA_0 = _S414;

#line 74
    float heroLam_0 = 0.0f;

#line 74
    float3 volTint_0 = _S412;

#line 74
    uint prevInst_1 = 0U;

#line 74
    bool hasSpecularCam_0 = false;

#line 74
    uint depth_1 = 0U;

#line 74
    float3 thr_2 = _S412;

#line 74
    float3 radiance_1 = _S414;

#line 74
    float pathLen_3 = 0.0f;

    for(;;)
    {

#line 76
        if(depth_1 < _S394)
        {
        }
        else
        {

#line 76
            radiance_0 = radiance_1;

#line 76
            break;
        }
        uint _S423 = depth_1 + 2U;
        bool _S424 = depth_1 == 0U;

#line 79
        Hit_0 hq_1;

#line 79
        if(_S424)
        {

#line 79
            Hit_0 _S425 = tracePrimary_0(org_5, dir_8, &kernelContext_48);

#line 79
            hq_1 = _S425;

#line 79
        }
        else
        {

#line 79
            Hit_0 _S426 = traceBounce_0(org_5, dir_8, cls_2, &kernelContext_48);

#line 79
            hq_1 = _S426;

#line 79
        }

#line 79
        float misWeight_0;

        if(!hq_1.hit_0)
        {
            if(_S424)
            {

#line 83
                hasBg_0 = (&kernelContext_48)->params_0[int(42)] != 0U;

#line 83
            }
            else
            {

#line 83
                hasBg_0 = false;

#line 83
            }

#line 83
            if(hasBg_0)
            {

#line 83
                radiance_0 = radiance_1;
                break;
            }

#line 85
            thread float3 bgLe_0;
            thread float pdfDir_1;

#line 86
            thread float directPdfW_2;

#line 86
            thread float emissionPdfW_1;

#line 86
            vcmEvalBackground_0(dir_8, &bgLe_0, &pdfDir_1, &directPdfW_2, &emissionPdfW_1, &kernelContext_48);

            if(_S424)
            {

#line 88
                hasBg_0 = hasEnv_1;

#line 88
            }
            else
            {

#line 88
                hasBg_0 = false;

#line 88
            }

#line 88
            if(hasBg_0)
            {

#line 88
                float3 _S427 = envRadianceBilinear_0(dir_8, &kernelContext_48);
                bgLe_0 = _S427 + sky_1;

#line 88
            }



            if(depth_1 > 0U)
            {

#line 92
                misWeight_0 = 1.0f / (1.0f + (vcmMis_0(directPdfW_2) * (&mis_0)->dVCM_1 + vcmMis_0(emissionPdfW_1) * (&mis_0)->dVC_1));

#line 92
            }
            else
            {

#line 92
                misWeight_0 = 1.0f;

#line 92
            }

#line 92
            float3 _S428 = clampIndirect_0(depth_1, thr_2 * bgLe_0 * float3(misWeight_0) , &kernelContext_48);

#line 92
            radiance_0 = radiance_1 + _S428;

#line 98
            break;
        }

#line 79
        Hit_0 _S429 = hq_1;

#line 102
        uint _S430 = hq_1.inst_0 * 16U;

#line 102
        uint _S431 = _S430 + 3U;

#line 102
        uint instFlags_0 = (&kernelContext_48)->instances_0[_S431] >> 24U;

#line 102
        bool _S432;
        if(_S424)
        {

#line 103
            _S432 = (instFlags_0 & 32U) != 0U;

#line 103
        }
        else
        {

#line 103
            _S432 = false;

#line 103
        }

#line 103
        if(_S432)
        {

#line 103
            radiance_0 = radiance_1;
            break;
        }

#line 104
        bool _S433;

#line 104
        bool inVolume_1;

#line 104
        float3 thr_3;

#line 104
        float3 volSigmaA_1;

#line 104
        float3 volTint_1;


        if((&kernelContext_48)->params_0[int(81)] != 0U)
        {

#line 107
            float _S434 = opacityAt_0(_S429.inst_0, hq_1.prim_0, hq_1.bary_0, &kernelContext_48);


            if(_S434 < 1.0f)
            {

#line 110
                float _S435 = Rng_next_0(&rng_3);

#line 110
                _S433 = _S435 >= _S434;

#line 110
            }
            else
            {

#line 110
                _S433 = false;

#line 110
            }

#line 110
            if(_S433)
            {

                float pathLen_4 = pathLen_3 + hq_1.t_0;

#line 113
                org_5 = org_5 + dir_8 * float3((hq_1.t_0 + 9.9999997473787516e-05f)) ;

#line 113
                inVolume_1 = inVolume_0;

#line 113
                misWeight_0 = volDensity_2;

#line 113
                volSigmaA_1 = volSigmaA_0;

#line 113
                volTint_1 = volTint_0;

#line 113
                thr_3 = thr_2;

#line 113
                radiance_0 = radiance_1;

#line 113
                pathLen_3 = pathLen_4;

#line 76
                uint _S436 = depth_1 + 1U;

#line 76
                inVolume_0 = inVolume_1;

#line 76
                volDensity_2 = misWeight_0;

#line 76
                volSigmaA_0 = volSigmaA_1;

#line 76
                volTint_0 = volTint_1;

#line 76
                depth_1 = _S436;

#line 76
                thr_2 = thr_3;

#line 76
                radiance_1 = radiance_0;

#line 76
                continue;
            }

#line 107
        }

#line 79
        Hit_0 _S437 = hq_1;

#line 118
        float pathLen_5 = pathLen_3 + hq_1.t_0;



        if(inVolume_0)
        {

#line 122
            _S433 = volDensity_2 > 0.0f;

#line 122
        }
        else
        {

#line 122
            _S433 = false;

#line 122
        }

#line 122
        bool _S438;

#line 122
        bool _S439;

#line 122
        uint cls_3;

#line 122
        uint si_0;

#line 122
        float3 radiance_2;

#line 122
        float3 thr_4;

#line 122
        float3 le_3;

#line 122
        int dz_0;

#line 122
        int dy_0;

#line 122
        int dx_0;

#line 122
        if(_S433)
        {
            float _S440 = min(_S437.t_0, 32.0f);
            float sigmaS_0 = clamp(volDensity_2 * 0.25f, 0.0f, 2.0f);
            if(_S409)
            {

#line 126
                _S438 = sigmaS_0 > 9.9999997473787516e-05f;

#line 126
            }
            else
            {

#line 126
                _S438 = false;

#line 126
            }

#line 126
            if(_S438)
            {

#line 126
                _S439 = _S440 > 9.9999997473787516e-05f;

#line 126
            }
            else
            {

#line 126
                _S439 = false;

#line 126
            }

#line 126
            if(_S439)
            {

                float _S441 = _S395 * _S395;

                float _S442 = 15.0f / max(25.132741928100586f * _S395 * _S395 * _S395 * float(lightPathCount_0), 9.99999993922529029e-09f);

                float _S443 = _S440 / 4.0f;

#line 133
                cls_3 = 0U;

#line 133
                radiance_2 = _S414;

                for(;;)
                {

#line 135
                    if(cls_3 < 4U)
                    {
                    }
                    else
                    {

#line 135
                        break;
                    }
                    float _S444 = float(cls_3);

#line 137
                    float _S445 = Rng_next_0(&rng_3);

#line 137
                    float3 _S446 = float3(((_S444 + _S445) * _S443)) ;
                    float3 pCam_0 = org_5 + dir_8 * _S446;
                    float3 _S447 = exp(- (volSigmaA_0 + float3(sigmaS_0) ) * _S446);

                    int3 _S448 = int3(floor(pCam_0 * float3(_S404)  - float3(0.5f) ));

#line 141
                    dz_0 = int(0);
                    for(;;)
                    {

#line 142
                        if(dz_0 <= int(1))
                        {
                        }
                        else
                        {

#line 142
                            break;
                        }

#line 142
                        dy_0 = int(0);

#line 142
                        thr_3 = radiance_2;
                        for(;;)
                        {

#line 143
                            if(dy_0 <= int(1))
                            {
                            }
                            else
                            {

#line 143
                                break;
                            }

#line 143
                            dx_0 = int(0);
                            for(;;)
                            {

#line 144
                                if(dx_0 <= int(1))
                                {
                                }
                                else
                                {

#line 144
                                    break;
                                }

                                uint _S449 = 262144U + vcmCellHash_0(_S448 + int3(dx_0, dy_0, dz_0));
                                uint _S450 = *((&kernelContext_48)->vcmGridCounts_0+(_S449 + 1U));

#line 148
                                si_0 = *((&kernelContext_48)->vcmGridCounts_0+_S449);

#line 148
                                thr_4 = thr_3;
                                for(;;)
                                {

#line 149
                                    if(si_0 < _S450)
                                    {
                                    }
                                    else
                                    {

#line 149
                                        break;
                                    }

#line 149
                                    VcmLightVertex_0 _S451 = vcmLoadLightVertex_0(*((&kernelContext_48)->vcmGridSorted_0+si_0), &kernelContext_48);


                                    if(((_S451.flags_0) & 2U) == 0U)
                                    {

#line 153
                                        si_0 = si_0 + 1U;

#line 149
                                        continue;
                                    }



                                    float3 diff_0 = pCam_0 - _S451.pos_0;
                                    float d2_2 = dot(diff_0, diff_0);
                                    if(d2_2 >= _S441)
                                    {

#line 157
                                        si_0 = si_0 + 1U;

#line 149
                                        continue;
                                    }

#line 158
                                    float phase_0 = vcmHgPhase_0(dot(- dir_8, _S451.wo_0), 0.44999998807907104f);
                                    float k3d_0 = (1.0f - d2_2 / _S441) * _S442;

                                    if((_S451.lambdaHero_0) > 0.0f)
                                    {

#line 161
                                        le_3 = spectralCmfRgb_0(_S451.lambdaHero_0) * float3((_S451.thr_1.x * phase_0 * k3d_0)) ;

#line 161
                                    }
                                    else
                                    {

#line 161
                                        le_3 = _S451.thr_1.xyz * float3((phase_0 * k3d_0)) ;

#line 161
                                    }

#line 161
                                    thr_4 = thr_4 + _S447 * le_3 * float3(_S443) ;

#line 149
                                    si_0 = si_0 + 1U;

#line 149
                                }

#line 144
                                dx_0 = dx_0 + int(1);

#line 144
                                thr_3 = thr_4;

#line 144
                            }

#line 143
                            dy_0 = dy_0 + int(1);

#line 143
                        }

#line 142
                        dz_0 = dz_0 + int(1);

#line 142
                        radiance_2 = thr_3;

#line 142
                    }

#line 135
                    cls_3 = cls_3 + 1U;

#line 135
                }

#line 135
                float3 _S452 = clampIndirect_0(depth_1 + 1U, thr_2 * radiance_2, &kernelContext_48);

#line 135
                radiance_2 = radiance_1 + _S452;

#line 126
            }
            else
            {

#line 126
                radiance_2 = radiance_1;

#line 126
            }

#line 173
            if(heroLam_0 > 0.0f)
            {

#line 173
                thr_3 = thr_2 * float3(exp(- (- log(max(spectralUpsample_0(volTint_0, heroLam_0), 0.0020000000949949026f)) * volDensity_2 + sigmaS_0) * _S440)) ;

#line 173
            }
            else
            {

#line 173
                thr_3 = thr_2 * exp(- (volSigmaA_0 + float3(sigmaS_0) ) * float3(_S440) );

#line 173
            }

#line 182
            if((max(thr_3.x, max(thr_3.y, thr_3.z))) <= 1.00000001168609742e-07f)
            {

#line 182
                radiance_0 = radiance_2;
                break;
            }

#line 122
        }
        else
        {

#line 122
            thr_3 = thr_2;

#line 122
            radiance_2 = radiance_1;

#line 122
        }

#line 188
        uint miCheck_0 = (&kernelContext_48)->instances_0[_S430 + 2U] * 48U;
        if(heroLam_0 == 0.0f)
        {

#line 189
            bool _S453 = vcmSpectralEnabled_0(&kernelContext_48);

#line 189
            _S438 = _S453;

#line 189
        }
        else
        {

#line 189
            _S438 = false;

#line 189
        }

#line 189
        if(_S438)
        {

#line 189
            _S439 = (&kernelContext_48)->materials_0[miCheck_0 + 21U] > 0.0f;

#line 189
        }
        else
        {

#line 189
            _S439 = false;

#line 189
        }

#line 189
        bool _S454;

#line 189
        if(_S439)
        {

#line 189
            _S454 = (&kernelContext_48)->materials_0[miCheck_0 + 8U] > 0.0f;

#line 189
        }
        else
        {

#line 189
            _S454 = false;

#line 189
        }

#line 189
        float heroLam_1;

#line 189
        if(_S454)
        {



            float heroLam_2 = sampleHeroWavelengths_0(fract(float(pcg_0((pixel_1 ^ ((&kernelContext_48)->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(iteration_0) * 0.6180340051651001f)).x;
            float3 thr_5 = thr_3 * spectralCmfRgb_0(heroLam_2);

#line 195
            heroLam_1 = heroLam_2;

#line 195
            thr_4 = thr_5;

#line 189
        }
        else
        {

#line 189
            heroLam_1 = heroLam_0;

#line 189
            thr_4 = thr_3;

#line 189
        }

#line 189
        thread Hit_0 _S455 = hq_1;

#line 189
        VcmHitInfo_0 _S456 = vcmDecodeHit_0(&_S455, org_5, dir_8, pathLen_5, heroLam_1, &kernelContext_48);

#line 199
        float3 wo_4 = - dir_8;

#line 204
        float invCosInMis_0 = 1.0f / vcmMis_0(max(abs(dot(_S456.n_4, wo_4)), 9.9999997473787516e-05f));
        (&mis_0)->dVCM_1 = (&mis_0)->dVCM_1 * vcmMis_0(_S437.t_0 * _S437.t_0) * invCosInMis_0;
        (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * invCosInMis_0;
        (&mis_0)->dVM_1 = (&mis_0)->dVM_1 * invCosInMis_0;

#line 207
        bool _S457;

#line 213
        if(prevInst_1 != 0U)
        {

#line 213
            uint _S458 = emitMask_0(_S429.inst_0, &kernelContext_48);

#line 213
            uint _S459 = recvMask_0(prevInst_1 - 1U, &kernelContext_48);

#line 213
            _S457 = (_S458 & _S459) == 0U;

#line 213
        }
        else
        {

#line 213
            _S457 = false;

#line 213
        }

#line 213
        if(_S457)
        {

#line 213
            le_3 = _S414;

#line 213
        }
        else
        {

#line 213
            le_3 = _S456.le_1;

#line 213
        }

#line 213
        float emissionPdfW_2;

#line 213
        float3 radiance_3;

        if(any(le_3 > (float3(0.0f) )))
        {
            uint eb_0 = (&kernelContext_48)->instances_0[_S431] & 16777215U;


            if(eb_0 != 0U)
            {
                uint e_1 = (eb_0 - 1U + hq_1.prim_0) * 16U;
                float _S460 = max(abs(dot(_S456.nOut_0, dir_8)), 9.9999997473787516e-06f);
                float _S461 = areaSpreadFactor_0(_S460, (&kernelContext_48)->emitters_0[e_1 + 15U]);
                if(depth_1 > 0U)
                {
                    float _S462 = max((&kernelContext_48)->emitters_0[e_1 + 12U], 1.00000001335143196e-10f);
                    float selPdf_0 = (&kernelContext_48)->emitters_0[e_1 + 13U];

#line 228
                    misWeight_0 = 1.0f / (1.0f + (vcmMis_0(_S422 * selPdf_0 / _S462) * (&mis_0)->dVCM_1 + vcmMis_0(_S401 * (selPdf_0 / _S462) * (0.5f * _S460 / 3.1415927410125732f)) * (&mis_0)->dVC_1));

#line 225
                }
                else
                {

#line 225
                    misWeight_0 = 1.0f;

#line 225
                }

#line 219
                float _S463 = misWeight_0;

#line 219
                misWeight_0 = _S461;

#line 219
                emissionPdfW_2 = _S463;
            }
            else
            {

#line 220
                misWeight_0 = 1.0f;

#line 220
                emissionPdfW_2 = 1.0f;

#line 220
            }

#line 220
            float3 _S464 = clampIndirect_0(depth_1, thr_4 * le_3 * float3(misWeight_0)  * float3(emissionPdfW_2) , &kernelContext_48);

#line 220
            radiance_3 = radiance_2 + _S464;

#line 215
        }
        else
        {

#line 215
            radiance_3 = radiance_2;

#line 215
        }

#line 239
        uint _S465 = depth_1 + 1U;

#line 239
        if(_S465 >= _S394)
        {

#line 239
            radiance_0 = radiance_3;
            break;
        }

#line 240
        thread VcmHitInfo_0 _S466 = _S456;

        thread float3 woL_6;

#line 242
        Surface_0 _S467 = vcmMakeSurface_0(&_S466, wo_4, &woL_6, &kernelContext_48);

#line 242
        thread Surface_0 _S468 = _S467;

#line 242
        bool _S469 = vcmIsPureSpecular_0(&_S468);

#line 242
        bool _S470;

#line 242
        bool chooseEnv_0;

#line 242
        bool hasSpecularCam_1;

#line 242
        bool _S471;

#line 242
        float3 thr_6;

#line 242
        float3 vmSum_0;



        if(!_S469)
        {

#line 246
            cls_3 = 0U;

#line 246
            thr_6 = radiance_3;

#line 253
            for(;;)
            {

#line 253
                if(cls_3 < _S403)
                {
                }
                else
                {

#line 253
                    break;
                }
                uint o_4 = cls_3 * 20U;
                uint kind_0 = (&kernelContext_48)->lights_0[o_4];
                if(kind_0 == 3U)
                {

#line 257
                    radiance_0 = thr_6;
                    cls_3 = cls_3 + 1U;

#line 258
                    thr_6 = radiance_0;

#line 253
                    continue;
                }

#line 259
                uint _S472 = (&kernelContext_48)->lights_0[o_4 + 14U];

#line 259
                uint _S473 = recvMask_0(_S429.inst_0, &kernelContext_48);

#line 259
                if((_S472 & _S473) == 0U)
                {

#line 259
                    radiance_0 = thr_6;
                    cls_3 = cls_3 + 1U;

#line 260
                    thr_6 = radiance_0;

#line 253
                    continue;
                }

#line 262
                float3 col_0 = float3((as_type<float>(((&kernelContext_48)->lights_0[o_4 + 1U]))), (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 2U]))), (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 3U])))) * float3((as_type<float>(((&kernelContext_48)->lights_0[o_4 + 4U])))) ;
                float3 vec_0 = float3((as_type<float>(((&kernelContext_48)->lights_0[o_4 + 5U]))), (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 6U]))), (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 7U]))));

                float lightPickProb_0 = _S400 * (&kernelContext_48)->vcmLightWeights_0[cls_3];

#line 273
                if(kind_0 == 1U)
                {
                    float3 wi_0 = - normalize(vec_0);

#line 275
                    float _S474 = vcmDirLightPosPdf_0(_S456.p_3, - wi_0, &kernelContext_48);



                    float _S475 = lightPickProb_0 * _S474;

#line 279
                    volSigmaA_1 = wi_0;

#line 279
                    misWeight_0 = 1.00000001504746622e+30f;

#line 279
                    emissionPdfW_2 = _S475;

#line 279
                    directPdfW_1 = 1.0f;

#line 279
                    volTint_1 = col_0;

#line 273
                }
                else
                {

#line 284
                    float3 toL_0 = vec_0 - _S456.p_3;
                    float _S476 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                    float dist_0 = sqrt(_S476);
                    float3 wi_1 = toL_0 / float3(dist_0) ;
                    float3 liRad_0 = col_0 / float3(_S476) ;
                    uint _S477 = o_4 + 15U;

#line 289
                    if((&kernelContext_48)->lights_0[_S477] != 0U)
                    {

#line 289
                        float _S478 = iesFactor_0((&kernelContext_48)->lights_0[_S477] - 1U, - wi_1, &kernelContext_48);

#line 289
                        volSigmaA_1 = liRad_0 * float3(_S478) ;

#line 289
                    }
                    else
                    {

#line 289
                        volSigmaA_1 = liRad_0;

#line 289
                    }


                    if(kind_0 == 2U)
                    {
                        float3 axis_0 = normalize(float3((as_type<float>(((&kernelContext_48)->lights_0[o_4 + 8U]))), (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 9U]))), (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 10U])))));
                        float scale_0 = (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 11U])));
                        float offset_0 = (as_type<float>(((&kernelContext_48)->lights_0[o_4 + 12U])));
                        float3 _S479 = - wi_1;

#line 297
                        float att_0 = saturate(dot(axis_0, _S479) * scale_0 + offset_0);
                        float3 liRad_1 = volSigmaA_1 * float3((att_0 * att_0)) ;

#line 298
                        float _S480 = vcmSpotLightDirPdf_0(vec_0, axis_0, clamp(- offset_0 / max(scale_0, 9.9999997473787516e-06f), -1.0f, 0.99989998340606689f), _S479, &kernelContext_48);

#line 298
                        misWeight_0 = _S480;

#line 298
                        volTint_1 = liRad_1;

#line 292
                    }
                    else
                    {

#line 292
                        float _S481 = vcmPointLightDirPdf_0(cls_3, vec_0, - wi_1, &kernelContext_48);

#line 292
                        misWeight_0 = _S481;

#line 292
                        volTint_1 = volSigmaA_1;

#line 292
                    }

#line 306
                    float _S482 = lightPickProb_0 * misWeight_0;

#line 306
                    volSigmaA_1 = wi_1;

#line 306
                    misWeight_0 = dist_0;

#line 306
                    emissionPdfW_2 = _S482;

#line 306
                    directPdfW_1 = _S476;

#line 273
                }

#line 310
                float cosi_1 = dot(_S456.n_4, volSigmaA_1);
                if(cosi_1 > 9.9999997473787516e-06f)
                {

#line 311
                    _S470 = (dot(_S456.ng_3, volSigmaA_1)) > 0.0f;

#line 311
                }
                else
                {

#line 311
                    _S470 = false;

#line 311
                }

#line 311
                if(_S470)
                {

#line 311
                    chooseEnv_0 = (volTint_1.x + volTint_1.y + volTint_1.z) > 0.0f;

#line 311
                }
                else
                {

#line 311
                    chooseEnv_0 = false;

#line 311
                }

#line 311
                if(chooseEnv_0)
                {

#line 311
                    bool _S483 = occluded_0(_S456.p_3, volSigmaA_1, misWeight_0 - 0.0010000000474974513f, &kernelContext_48);

                    if(!_S483)
                    {
                        float3 wiL_11 = float3(dot(volSigmaA_1, _S456.T_0), dot(volSigmaA_1, _S456.B_0), cosi_1);

#line 315
                        thread Surface_0 _S484 = _S467;

#line 315
                        float3 _S485 = evalReflective_0(&_S484, woL_6, wiL_11, &kernelContext_48);

#line 315
                        thread VcmHitInfo_0 _S486 = _S456;

                        thread float3 revWoL_1;

#line 317
                        Surface_0 _S487 = vcmMakeSurface_0(&_S486, volSigmaA_1, &revWoL_1, &kernelContext_48);

#line 317
                        thread Surface_0 _S488 = _S487;

#line 317
                        float _S489 = reflectivePdf_0(&_S488, revWoL_1, woL_6);

#line 317
                        float3 _S490 = clampIndirect_0(depth_1, thr_4 * _S485 * volTint_1 * float3((1.0f / (1.0f + vcmMis_0(emissionPdfW_2 * cosi_1 / max(directPdfW_1, 9.999999960041972e-13f)) * (_S398 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S489))))) , &kernelContext_48);

#line 317
                        radiance_0 = thr_6 + _S490;

#line 313
                    }
                    else
                    {

#line 313
                        radiance_0 = thr_6;

#line 313
                    }

#line 311
                }
                else
                {

#line 327
                    if((_S467.transmission_3) > 0.0f)
                    {

#line 327
                        hasSpecularCam_1 = (_S467.metallic_5) < 1.0f;

#line 327
                    }
                    else
                    {

#line 327
                        hasSpecularCam_1 = false;

#line 327
                    }

#line 327
                    if(hasSpecularCam_1)
                    {

#line 327
                        _S471 = (_S467.alpha_2) >= 0.0020000000949949026f;

#line 327
                    }
                    else
                    {

#line 327
                        _S471 = false;

#line 327
                    }

#line 327
                    if(_S471)
                    {

#line 327
                        inVolume_1 = (dot(_S456.ng_3, volSigmaA_1)) < 0.0f;

#line 327
                    }
                    else
                    {

#line 327
                        inVolume_1 = false;

#line 327
                    }

#line 327
                    if(inVolume_1)
                    {

#line 327
                        bool _S491 = occluded_0(offsetRayT_0(_S456.hit_1, - _S456.ng_3, _S456.hitT_0), volSigmaA_1, misWeight_0 - 0.0010000000474974513f, &kernelContext_48);



                        if(!_S491)
                        {
                            float3 _S492 = float3(dot(volSigmaA_1, _S456.T_0), dot(volSigmaA_1, _S456.B_0), cosi_1);

#line 333
                            thread Surface_0 _S493 = _S467;

#line 333
                            float3 _S494 = evalTransmissive_0(&_S493, woL_6, _S492);

#line 333
                            float3 _S495 = clampIndirect_0(depth_1, thr_4 * _S494 * volTint_1, &kernelContext_48);

#line 333
                            radiance_0 = thr_6 + _S495;

#line 331
                        }
                        else
                        {

#line 331
                            radiance_0 = thr_6;

#line 331
                        }

#line 327
                    }
                    else
                    {

#line 327
                        radiance_0 = thr_6;

#line 327
                    }

#line 311
                }

#line 253
                cls_3 = cls_3 + 1U;

#line 253
                thr_6 = radiance_0;

#line 253
            }

#line 340
            if(_S421)
            {

#line 340
                _S470 = true;

#line 340
            }
            else
            {

#line 340
                _S470 = hasBg_0;

#line 340
            }

#line 340
            if(_S470)
            {
                if(hasBg_0)
                {

#line 342
                    float _S496 = Rng_next_0(&rng_3);

#line 342
                    chooseEnv_0 = _S496 < pEnvNee_1;

#line 342
                }
                else
                {

#line 342
                    chooseEnv_0 = false;

#line 342
                }
                if(!chooseEnv_0)
                {

#line 343
                    hasSpecularCam_1 = _S421;

#line 343
                }
                else
                {

#line 343
                    hasSpecularCam_1 = false;

#line 343
                }

#line 343
                if(hasSpecularCam_1)
                {
                    float _S497 = Rng_next_0(&rng_3);
                    uint e_2 = sampleAlias_0((&kernelContext_48)->emitCdf_0, 0U, emitterCount_1, _S497) * 16U;
                    float3 a_6 = float3((&kernelContext_48)->emitters_0[e_2], (&kernelContext_48)->emitters_0[e_2 + 1U], (&kernelContext_48)->emitters_0[e_2 + 2U]);
                    float3 b_2 = float3((&kernelContext_48)->emitters_0[e_2 + 3U], (&kernelContext_48)->emitters_0[e_2 + 4U], (&kernelContext_48)->emitters_0[e_2 + 5U]);
                    float3 c_4 = float3((&kernelContext_48)->emitters_0[e_2 + 6U], (&kernelContext_48)->emitters_0[e_2 + 7U], (&kernelContext_48)->emitters_0[e_2 + 8U]);
                    float area_0 = (&kernelContext_48)->emitters_0[e_2 + 12U];
                    float selPdf_1 = (&kernelContext_48)->emitters_0[e_2 + 13U];
                    float _S498 = Rng_next_0(&rng_3);

#line 352
                    float su_0 = sqrt(_S498);
                    float ub_0 = Rng_next_0(&rng_3);

                    float3 toL_1 = a_6 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - ub_0)))  + c_4 * float3((su_0 * ub_0))  - _S456.p_3;
                    float d2_3 = dot(toL_1, toL_1);
                    float dist_1 = sqrt(d2_3);
                    float3 wi_2 = toL_1 / float3(max(dist_1, 9.99999997475242708e-07f)) ;
                    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_4 - a_6)), wi_2));
                    float cosi_2 = dot(_S456.n_4, wi_2);
                    float sp_0 = areaSpreadFactor_0(cosl_0, (&kernelContext_48)->emitters_0[e_2 + 15U]);

                    if(area_0 > 1.00000001335143196e-10f)
                    {

#line 363
                        _S471 = cosi_2 > 9.9999997473787516e-06f;

#line 363
                    }
                    else
                    {

#line 363
                        _S471 = false;

#line 363
                    }

#line 363
                    if(_S471)
                    {

#line 363
                        inVolume_1 = (dot(_S456.ng_3, wi_2)) > 0.0f;

#line 363
                    }
                    else
                    {

#line 363
                        inVolume_1 = false;

#line 363
                    }

#line 363
                    bool _S499;

#line 363
                    if(inVolume_1)
                    {

#line 363
                        _S499 = cosl_0 > 9.9999997473787516e-06f;

#line 363
                    }
                    else
                    {

#line 363
                        _S499 = false;

#line 363
                    }

#line 363
                    bool _S500;

#line 363
                    if(_S499)
                    {

#line 363
                        _S500 = sp_0 > 0.0f;

#line 363
                    }
                    else
                    {

#line 363
                        _S500 = false;

#line 363
                    }

#line 363
                    bool _S501;
                    if(_S500)
                    {

#line 364
                        uint _S502 = (as_type<uint>(((&kernelContext_48)->emitters_0[e_2 + 14U])));

#line 364
                        uint _S503 = recvMask_0(_S429.inst_0, &kernelContext_48);

#line 364
                        _S501 = (_S502 & _S503) != 0U;

#line 364
                    }
                    else
                    {

#line 364
                        _S501 = false;

#line 364
                    }

#line 363
                    if(_S501)
                    {

#line 363
                        bool _S504 = occluded_0(_S456.p_3, wi_2, dist_1 * 0.99900001287460327f, &kernelContext_48);


                        if(!_S504)
                        {

                            float directPdfW_3 = _S422 * selPdf_1 / area_0 * d2_3 / cosl_0;
                            float emissionPdfW_3 = _S401 * (selPdf_1 / area_0) * (0.5f * cosl_0 / 3.1415927410125732f);

                            float3 wiL_12 = float3(dot(wi_2, _S456.T_0), dot(wi_2, _S456.B_0), cosi_2);

#line 372
                            thread Surface_0 _S505 = _S467;

#line 372
                            float _S506 = reflectivePdf_0(&_S505, woL_6, wiL_12);

#line 372
                            thread VcmHitInfo_0 _S507 = _S456;

                            thread float3 revWoL_2;

#line 374
                            Surface_0 _S508 = vcmMakeSurface_0(&_S507, wi_2, &revWoL_2, &kernelContext_48);

#line 374
                            thread Surface_0 _S509 = _S508;

#line 374
                            float _S510 = reflectivePdf_0(&_S509, revWoL_2, woL_6);



                            float _S511 = max(directPdfW_3, 9.999999960041972e-13f);


                            float misWeight_1 = 1.0f / (vcmMis_0(_S506 / _S511) + 1.0f + vcmMis_0(emissionPdfW_3 * cosi_2 / max(directPdfW_3 * cosl_0, 9.999999960041972e-13f)) * (_S398 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S510)));

                            float3 le_4 = float3((&kernelContext_48)->emitters_0[e_2 + 9U], (&kernelContext_48)->emitters_0[e_2 + 10U], (&kernelContext_48)->emitters_0[e_2 + 11U]) * float3(sp_0) ;

#line 383
                            thread Surface_0 _S512 = _S467;

#line 383
                            float3 _S513 = evalReflective_0(&_S512, woL_6, wiL_12, &kernelContext_48);

#line 383
                            float3 _S514 = clampIndirect_0(depth_1, thr_4 * _S513 * (le_4 / float3(_S511) ) * float3(misWeight_1) , &kernelContext_48);

#line 383
                            radiance_0 = thr_6 + _S514;

#line 366
                        }
                        else
                        {

#line 366
                            radiance_0 = thr_6;

#line 366
                        }

#line 363
                    }
                    else
                    {

#line 363
                        radiance_0 = thr_6;

#line 363
                    }

#line 343
                }
                else
                {

#line 389
                    if(chooseEnv_0)
                    {


                        thread float pdfDir_2;
                        if(hasEnv_1)
                        {

                            float _S515 = Rng_next_0(&rng_3);

#line 397
                            float _S516 = Rng_next_0(&rng_3);

#line 397
                            float _S517 = Rng_next_0(&rng_3);

#line 397
                            float _S518 = Rng_next_0(&rng_3);

#line 396
                            thread float3 envLe_0;

#line 396
                            float3 _S519 = envSample_0(_S515, _S516, _S517, _S518, &pdfDir_2, &envLe_0, &kernelContext_48);

                            float3 _S520 = envLe_0 + sky_1;

#line 398
                            volSigmaA_1 = _S519;

#line 398
                            volTint_1 = _S520;

#line 394
                        }
                        else
                        {

#line 402
                            float _S521 = Rng_next_0(&rng_3);

#line 402
                            float cosT_1 = 1.0f - 2.0f * _S521;
                            float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
                            float _S522 = Rng_next_0(&rng_3);

#line 404
                            float phi_5 = 6.2831854820251465f * _S522;
                            float3 _S523 = float3(sinT_0 * cos(phi_5), cosT_1, sinT_0 * sin(phi_5));

                            pdfDir_2 = 0.07957746833562851f;

#line 407
                            volSigmaA_1 = _S523;

#line 407
                            volTint_1 = sky_1;

#line 394
                        }

#line 409
                        float cosi_3 = dot(_S456.n_4, volSigmaA_1);
                        if(pdfDir_2 > 9.999999960041972e-13f)
                        {

#line 410
                            _S471 = cosi_3 > 9.9999997473787516e-06f;

#line 410
                        }
                        else
                        {

#line 410
                            _S471 = false;

#line 410
                        }

#line 410
                        if(_S471)
                        {

#line 410
                            inVolume_1 = (dot(_S456.ng_3, volSigmaA_1)) > 0.0f;

#line 410
                        }
                        else
                        {

#line 410
                            inVolume_1 = false;

#line 410
                        }

#line 410
                        if(inVolume_1)
                        {

#line 410
                            bool _S524 = occluded_0(_S456.p_3, volSigmaA_1, 1.00000001504746622e+30f, &kernelContext_48);

                            if(!_S524)
                            {
                                float directPdfW_4 = pEnvNee_1 * pdfDir_2;

                                float emissionPdfW_4 = _S402 * pdfDir_2 * (1.0f / (3.1415927410125732f * _S407 * _S407));

                                float3 wiL_13 = float3(dot(volSigmaA_1, _S456.T_0), dot(volSigmaA_1, _S456.B_0), cosi_3);

#line 418
                                thread Surface_0 _S525 = _S467;

#line 418
                                float _S526 = reflectivePdf_0(&_S525, woL_6, wiL_13);

#line 418
                                thread VcmHitInfo_0 _S527 = _S456;

                                thread float3 revWoL_3;

#line 420
                                Surface_0 _S528 = vcmMakeSurface_0(&_S527, volSigmaA_1, &revWoL_3, &kernelContext_48);

#line 420
                                thread Surface_0 _S529 = _S528;

#line 420
                                float _S530 = reflectivePdf_0(&_S529, revWoL_3, woL_6);



                                float _S531 = max(directPdfW_4, 9.999999960041972e-13f);



                                float misWeight_2 = 1.0f / (vcmMis_0(_S526 / _S531) + 1.0f + vcmMis_0(emissionPdfW_4 * cosi_3 / _S531) * (_S398 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S530)));

#line 428
                                thread Surface_0 _S532 = _S467;

#line 428
                                float3 _S533 = evalReflective_0(&_S532, woL_6, wiL_13, &kernelContext_48);

#line 428
                                float3 _S534 = clampIndirect_0(depth_1, thr_4 * _S533 * (volTint_1 / float3(_S531) ) * float3(misWeight_2) , &kernelContext_48);

#line 428
                                radiance_0 = thr_6 + _S534;

#line 412
                            }
                            else
                            {

#line 412
                                radiance_0 = thr_6;

#line 412
                            }

#line 410
                        }
                        else
                        {

#line 410
                            radiance_0 = thr_6;

#line 410
                        }

#line 389
                    }
                    else
                    {

#line 389
                        radiance_0 = thr_6;

#line 389
                    }

#line 343
                }

#line 340
            }
            else
            {

#line 340
                radiance_0 = thr_6;

#line 340
            }

#line 440
            if(_S408)
            {

#line 440
                chooseEnv_0 = pairedPath_0 > 0U;

#line 440
            }
            else
            {

#line 440
                chooseEnv_0 = false;

#line 440
            }

#line 440
            if(chooseEnv_0)
            {

#line 440
                si_0 = 0U;

#line 440
                volSigmaA_1 = radiance_0;

                for(;;)
                {

#line 442
                    if(si_0 < pairedPath_0)
                    {
                    }
                    else
                    {

#line 442
                        break;
                    }

#line 442
                    VcmLightVertex_0 _S535 = vcmLoadLightVertex_0(_S417 + si_0, &kernelContext_48);


                    if(((_S535.flags_0) & 2U) != 0U)
                    {

#line 446
                        si_0 = si_0 + 1U;

#line 442
                        continue;
                    }



                    if((_S535.pathLen_1 + _S423 - 1U) > _S394)
                    {

#line 448
                        break;
                    }
                    float3 toLight_0 = _S535.pos_0 - _S456.p_3;
                    float d2_4 = dot(toLight_0, toLight_0);
                    if(d2_4 < 9.99999993922529029e-09f)
                    {

#line 453
                        si_0 = si_0 + 1U;

#line 442
                        continue;
                    }

#line 454
                    float dist_2 = sqrt(d2_4);
                    float3 wi_3 = toLight_0 / float3(dist_2) ;
                    float3 wiLightToCam_0 = - wi_3;

                    float cosCam_0 = dot(_S456.n_4, wi_3);
                    float cosCamGeo_0 = dot(_S456.ng_3, wi_3);
                    float cosLight_0 = dot(_S535.ns_0, wiLightToCam_0);
                    float cosLightGeo_0 = dot(_S535.ng_0, wiLightToCam_0);
                    if(cosCam_0 <= 9.9999997473787516e-06f)
                    {

#line 462
                        hasSpecularCam_1 = true;

#line 462
                    }
                    else
                    {

#line 462
                        hasSpecularCam_1 = cosCamGeo_0 <= 9.9999997473787516e-06f;

#line 462
                    }

#line 462
                    if(hasSpecularCam_1)
                    {

#line 462
                        _S471 = true;

#line 462
                    }
                    else
                    {

#line 462
                        _S471 = cosLight_0 <= 9.9999997473787516e-06f;

#line 462
                    }

#line 462
                    if(_S471)
                    {

#line 462
                        inVolume_1 = true;

#line 462
                    }
                    else
                    {

#line 462
                        inVolume_1 = cosLightGeo_0 <= 9.9999997473787516e-06f;

#line 462
                    }

#line 462
                    if(inVolume_1)
                    {

#line 463
                        si_0 = si_0 + 1U;

#line 442
                        continue;
                    }

#line 466
                    float3 wiCamL_0 = float3(dot(wi_3, _S456.T_0), dot(wi_3, _S456.B_0), cosCam_0);

#line 466
                    thread Surface_0 _S536 = _S467;

#line 466
                    float3 _S537 = evalReflective_0(&_S536, woL_6, wiCamL_0, &kernelContext_48);

                    if((_S537.x + _S537.y + _S537.z) <= 0.0f)
                    {

#line 469
                        si_0 = si_0 + 1U;

#line 442
                        continue;
                    }

#line 442
                    thread VcmLightVertex_0 _S538 = _S535;

#line 472
                    thread float3 lT_0;

#line 472
                    thread float3 lB_0;

#line 472
                    thread float3 lWoCamL_0;

#line 472
                    Surface_0 _S539 = vcmMakeLightVertSurface_0(&_S538, wiLightToCam_0, &lT_0, &lB_0, &lWoCamL_0, &kernelContext_48);

                    float3 lWiLightL_0 = float3(dot(_S535.wo_0, lT_0), dot(_S535.wo_0, lB_0), max(dot(_S535.wo_0, _S535.ns_0), 9.9999997473787516e-06f));

#line 474
                    thread Surface_0 _S540 = _S539;

#line 474
                    float3 _S541 = evalReflective_0(&_S540, lWoCamL_0, lWiLightL_0, &kernelContext_48);

                    if((_S541.x + _S541.y + _S541.z) <= 0.0f)
                    {

#line 477
                        si_0 = si_0 + 1U;

#line 442
                        continue;
                    }

#line 442
                    bool _S542 = occluded_0(_S456.p_3, wi_3, dist_2 * 0.99900001287460327f, &kernelContext_48);

#line 479
                    if(_S542)
                    {

#line 480
                        si_0 = si_0 + 1U;

#line 442
                        continue;
                    }

#line 442
                    thread Surface_0 _S543 = _S467;

#line 442
                    float _S544 = reflectivePdf_0(&_S543, woL_6, wiCamL_0);

#line 442
                    thread VcmHitInfo_0 _S545 = _S456;

#line 484
                    thread float3 camRevWoL_0;

#line 484
                    Surface_0 _S546 = vcmMakeSurface_0(&_S545, wi_3, &camRevWoL_0, &kernelContext_48);

#line 484
                    thread Surface_0 _S547 = _S546;

#line 484
                    float _S548 = reflectivePdf_0(&_S547, camRevWoL_0, woL_6);

#line 484
                    thread Surface_0 _S549 = _S539;

#line 484
                    float _S550 = reflectivePdf_0(&_S549, lWoCamL_0, lWiLightL_0);

#line 484
                    thread VcmLightVertex_0 _S551 = _S535;

#line 490
                    thread float3 lT2_0;

#line 490
                    thread float3 lB2_0;

#line 490
                    thread float3 lWoLightL_0;

#line 490
                    Surface_0 _S552 = vcmMakeLightVertSurface_0(&_S551, _S535.wo_0, &lT2_0, &lB2_0, &lWoLightL_0, &kernelContext_48);

                    float3 lWiCamL_0 = float3(dot(wiLightToCam_0, lT2_0), dot(wiLightToCam_0, lB2_0), cosLight_0);

#line 492
                    thread Surface_0 _S553 = _S552;

#line 492
                    float _S554 = reflectivePdf_0(&_S553, lWoLightL_0, lWiCamL_0);


                    float camDirPdfA_0 = _S544 * cosLight_0 / d2_4;
                    float lightDirPdfA_0 = _S554 * cosCam_0 / d2_4;

                    if(((_S535.flags_0) & 1U) != 0U)
                    {

#line 498
                        float _S555 = vpf_0(25U, &kernelContext_48);

#line 498
                        misWeight_0 = _S555;

#line 498
                    }
                    else
                    {

#line 498
                        misWeight_0 = _S398;

#line 498
                    }

#line 503
                    float misWeight_3 = 1.0f / (vcmMis_0(camDirPdfA_0) * (misWeight_0 + _S535.dVCM_0 + _S535.dVC_0 * vcmMis_0(_S550)) + 1.0f + vcmMis_0(lightDirPdfA_0) * (_S398 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S548)));



                    float geom_0 = cosLightGeo_0 / max(abs(dot(_S535.wo_0, _S535.ng_0)) * d2_4, 9.99999993922529029e-09f);

                    if((_S535.lambdaHero_0) > 0.0f)
                    {

#line 509
                        volTint_1 = thr_4 * spectralCmfRgb_0(_S535.lambdaHero_0) * float3((_S535.thr_1.x * spectralUpsample_0(_S537, _S535.lambdaHero_0) * spectralUpsample_0(_S541, _S535.lambdaHero_0) * geom_0 * misWeight_3)) ;

#line 509
                    }
                    else
                    {

#line 509
                        volTint_1 = thr_4 * _S535.thr_1.xyz * _S537 * _S541 * float3((geom_0 * misWeight_3)) ;

#line 509
                    }

#line 509
                    float3 _S556 = clampIndirect_0(_S465, volTint_1, &kernelContext_48);

#line 519
                    float3 radiance_4 = volSigmaA_1 + _S556;

#line 519
                    vcmRecordGuideFeedback_0(_S535.guideKey_0, max(volTint_1, _S414), &kernelContext_48);

#line 519
                    volSigmaA_1 = radiance_4;

#line 442
                    si_0 = si_0 + 1U;

#line 442
                }

#line 440
            }
            else
            {

#line 440
                volSigmaA_1 = radiance_0;

#line 440
            }

#line 528
            if(_S409)
            {

#line 528
                hasSpecularCam_1 = _S397 > 9.99999993922529029e-09f;

#line 528
            }
            else
            {

#line 528
                hasSpecularCam_1 = false;

#line 528
            }

#line 528
            if(hasSpecularCam_1)
            {
                float _S557 = _S395 * _S395;
                float _S558 = _S396 * _S396;

                int3 _S559 = int3(floor(_S456.p_3 * float3(_S404)  - float3(0.5f) ));

#line 533
                dz_0 = int(0);

#line 533
                volTint_1 = _S414;


                for(;;)
                {

#line 536
                    if(dz_0 <= int(1))
                    {
                    }
                    else
                    {

#line 536
                        break;
                    }

#line 536
                    dy_0 = int(0);
                    for(;;)
                    {

#line 537
                        if(dy_0 <= int(1))
                        {
                        }
                        else
                        {

#line 537
                            break;
                        }

#line 537
                        dx_0 = int(0);

#line 537
                        vmSum_0 = volTint_1;
                        for(;;)
                        {

#line 538
                            if(dx_0 <= int(1))
                            {
                            }
                            else
                            {

#line 538
                                break;
                            }

                            uint _S560 = 262144U + vcmCellHash_0(_S559 + int3(dx_0, dy_0, dz_0));
                            uint _S561 = *((&kernelContext_48)->vcmGridCounts_0+(_S560 + 1U));

#line 542
                            si_0 = *((&kernelContext_48)->vcmGridCounts_0+_S560);

#line 542
                            float3 vmSum_1 = vmSum_0;
                            for(;;)
                            {

#line 543
                                if(si_0 < _S561)
                                {
                                }
                                else
                                {

#line 543
                                    break;
                                }

#line 543
                                VcmLightVertex_0 _S562 = vcmLoadLightVertex_0(*((&kernelContext_48)->vcmGridSorted_0+si_0), &kernelContext_48);



                                if(((_S562.flags_0) & 2U) != 0U)
                                {

#line 548
                                    si_0 = si_0 + 1U;

#line 543
                                    continue;
                                }

#line 550
                                if((_S562.pathLen_1 + _S423 - 2U) > _S394)
                                {

#line 551
                                    si_0 = si_0 + 1U;

#line 543
                                    continue;
                                }

#line 553
                                bool isCaustic_0 = ((_S562.flags_0) & 1U) != 0U;
                                if(isCaustic_0)
                                {

#line 554
                                    misWeight_0 = _S558;

#line 554
                                }
                                else
                                {

#line 554
                                    misWeight_0 = _S557;

#line 554
                                }
                                float3 diff_1 = _S456.p_3 - _S562.pos_0;
                                float dist2_0 = dot(diff_1, diff_1);
                                if(dist2_0 >= misWeight_0)
                                {

#line 558
                                    si_0 = si_0 + 1U;

#line 543
                                    continue;
                                }

#line 559
                                if((dot(_S456.ng_3, _S562.ng_0)) < 0.5f)
                                {

#line 560
                                    si_0 = si_0 + 1U;

#line 543
                                    continue;
                                }

#line 562
                                float cosLight_1 = dot(_S456.n_4, _S562.wo_0);
                                float cosLightGeo_1 = dot(_S456.ng_3, _S562.wo_0);
                                if(cosLight_1 <= 9.9999997473787516e-06f)
                                {

#line 564
                                    _S471 = true;

#line 564
                                }
                                else
                                {

#line 564
                                    _S471 = cosLightGeo_1 <= 9.9999997473787516e-06f;

#line 564
                                }

#line 564
                                if(_S471)
                                {

#line 565
                                    si_0 = si_0 + 1U;

#line 543
                                    continue;
                                }

#line 567
                                float3 wiL_14 = float3(dot(_S562.wo_0, _S456.T_0), dot(_S562.wo_0, _S456.B_0), cosLight_1);

#line 567
                                thread Surface_0 _S563 = _S467;

#line 567
                                float3 _S564 = evalReflective_0(&_S563, woL_6, wiL_14, &kernelContext_48);

                                if((_S564.x + _S564.y + _S564.z) <= 0.0f)
                                {

#line 570
                                    si_0 = si_0 + 1U;

#line 543
                                    continue;
                                }

#line 543
                                thread Surface_0 _S565 = _S467;

#line 543
                                float _S566 = reflectivePdf_0(&_S565, woL_6, wiL_14);

#line 543
                                thread VcmHitInfo_0 _S567 = _S456;

#line 573
                                thread float3 revWoL_4;

#line 573
                                Surface_0 _S568 = vcmMakeSurface_0(&_S567, _S562.wo_0, &revWoL_4, &kernelContext_48);

#line 573
                                thread Surface_0 _S569 = _S568;

#line 573
                                float _S570 = reflectivePdf_0(&_S569, revWoL_4, woL_6);



                                if(isCaustic_0)
                                {

#line 577
                                    emissionPdfW_2 = _S406;

#line 577
                                }
                                else
                                {

#line 577
                                    emissionPdfW_2 = _S399;

#line 577
                                }
                                if(isCaustic_0)
                                {

#line 578
                                    directPdfW_1 = _S405;

#line 578
                                }
                                else
                                {

#line 578
                                    directPdfW_1 = _S397;

#line 578
                                }


                                float misWeight_4 = 1.0f / (_S562.dVCM_0 * emissionPdfW_2 + _S562.dVM_0 * vcmMis_0(_S566) + 1.0f + ((&mis_0)->dVCM_1 * emissionPdfW_2 + (&mis_0)->dVM_1 * vcmMis_0(_S570)));


                                float kernelNorm_0 = 2.0f * (1.0f - dist2_0 / misWeight_0) / max(directPdfW_1, 9.99999993922529029e-09f);

#line 584
                                float3 contrib_1;

                                if((_S562.lambdaHero_0) > 0.0f)
                                {

#line 586
                                    contrib_1 = spectralCmfRgb_0(_S562.lambdaHero_0) * float3((_S562.thr_1.x * (spectralUpsample_0(_S564, _S562.lambdaHero_0) / cosLightGeo_1) * (kernelNorm_0 * misWeight_4))) ;

#line 586
                                }
                                else
                                {

#line 586
                                    contrib_1 = _S562.thr_1.xyz * (_S564 / float3(cosLightGeo_1) ) * float3((kernelNorm_0 * misWeight_4)) ;

#line 586
                                }

#line 596
                                float3 vmSum_2 = vmSum_1 + contrib_1;

#line 596
                                vcmRecordGuideFeedback_0(_S562.guideKey_0, max(thr_4 * contrib_1, _S414), &kernelContext_48);

#line 596
                                vmSum_1 = vmSum_2;

#line 543
                                si_0 = si_0 + 1U;

#line 543
                            }

#line 538
                            dx_0 = dx_0 + int(1);

#line 538
                            vmSum_0 = vmSum_1;

#line 538
                        }

#line 537
                        dy_0 = dy_0 + int(1);

#line 537
                        volTint_1 = vmSum_0;

#line 537
                    }

#line 536
                    dz_0 = dz_0 + int(1);

#line 536
                }

#line 536
                float3 _S571 = clampIndirect_0(_S465, thr_4 * volTint_1, &kernelContext_48);

#line 536
                volTint_1 = volSigmaA_1 + _S571;

#line 528
            }
            else
            {

#line 528
                volTint_1 = volSigmaA_1;

#line 528
            }

#line 528
            radiance_0 = volTint_1;

#line 246
        }
        else
        {

#line 246
            radiance_0 = radiance_3;

#line 246
        }

#line 246
        thread VcmHitInfo_0 _S572 = _S456;

#line 246
        VcmBsdfSample_0 _S573 = vcmSampleBsdf_0(&_S572, wo_4, false, &rng_3, &kernelContext_48);

#line 608
        if(!_S573.ok_0)
        {

#line 609
            break;
        }
        if(_S424)
        {

#line 611
            cls_3 = _S573.lobeCls_0;

#line 611
        }
        else
        {

#line 611
            cls_3 = cls_2;

#line 611
        }


        float3 thr_7 = thr_4 * _S573.weight_0;
        if(any(isnan(thr_7)))
        {

#line 615
            _S470 = true;

#line 615
        }
        else
        {

#line 615
            _S470 = any(isinf(thr_7));

#line 615
        }

#line 615
        if(_S470)
        {

#line 615
            chooseEnv_0 = true;

#line 615
        }
        else
        {

#line 615
            chooseEnv_0 = (thr_7.x + thr_7.y + thr_7.z) <= 0.0f;

#line 615
        }

#line 615
        if(chooseEnv_0)
        {

#line 616
            break;
        }
        if(_S573.isDelta_0)
        {

            (&mis_0)->dVCM_1 = 0.0f;
            float cMis_0 = vcmMis_0(_S573.cosOut_1);
            (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * cMis_0;
            (&mis_0)->dVM_1 = (&mis_0)->dVM_1 * cMis_0;

#line 624
            hasSpecularCam_1 = true;

#line 618
        }
        else
        {

#line 628
            float invPdf_0 = 1.0f / max(_S573.pdfFwd_0, 9.99999997475242708e-07f);
            float factor_0 = vcmMis_0(_S573.cosOut_1 * invPdf_0);
            float revMis_0 = vcmMis_0(_S573.pdfRev_0);
            (&mis_0)->dVC_1 = factor_0 * ((&mis_0)->dVC_1 * revMis_0 + (&mis_0)->dVCM_1 + _S398);
            (&mis_0)->dVM_1 = factor_0 * ((&mis_0)->dVM_1 * revMis_0 + (&mis_0)->dVCM_1 * _S399 + 1.0f);
            (&mis_0)->dVCM_1 = vcmMis_0(invPdf_0);

#line 633
            hasSpecularCam_1 = hasSpecularCam_0;

#line 618
        }

#line 637
        if(depth_1 >= ((&kernelContext_48)->params_0)[int(82)])
        {
            float _S574 = max(thr_7.x, max(thr_7.y, thr_7.z));
            if(_S573.isDelta_0)
            {

#line 640
                _S471 = true;

#line 640
            }
            else
            {

#line 640
                _S471 = hasSpecularCam_1;

#line 640
            }
            if(_S471)
            {

#line 641
                misWeight_0 = clamp(_S574, 0.85000002384185791f, 0.98000001907348633f);

#line 641
            }
            else
            {

#line 641
                misWeight_0 = clamp(_S574, 0.10000000149011612f, 0.94999998807907104f);

#line 641
            }

            float _S575 = Rng_next_0(&rng_3);

#line 643
            if(_S575 > misWeight_0)
            {

#line 644
                break;
            }

#line 644
            thr_6 = thr_7 / float3(misWeight_0) ;

#line 637
        }
        else
        {

#line 637
            thr_6 = thr_7;

#line 637
        }

#line 649
        if(_S573.refracted_0)
        {
            if(_S456.outside_0)
            {

#line 651
                _S471 = (_S456.volDensity_0) > 0.0f;

#line 651
            }
            else
            {

#line 651
                _S471 = false;

#line 651
            }

#line 651
            if(_S471)
            {



                float3 _S576 = vcmBeerLambertSigmaA_0(_S456.volAbs_0, _S456.volDensity_0);

#line 656
                inVolume_1 = true;

#line 656
                misWeight_0 = _S456.volDensity_0;

#line 656
                volSigmaA_1 = _S576;

#line 656
                volTint_1 = _S456.volAbs_0;

#line 651
            }
            else
            {

#line 658
                if(!_S456.outside_0)
                {

#line 658
                    inVolume_1 = false;

#line 658
                    misWeight_0 = 0.0f;

#line 658
                    volSigmaA_1 = _S414;

#line 658
                }
                else
                {

#line 658
                    inVolume_1 = inVolume_0;

#line 658
                    misWeight_0 = volDensity_2;

#line 658
                    volSigmaA_1 = volSigmaA_0;

#line 658
                }

#line 658
                volTint_1 = volTint_0;

#line 651
            }

#line 649
        }
        else
        {

#line 649
            inVolume_1 = inVolume_0;

#line 649
            misWeight_0 = volDensity_2;

#line 649
            volSigmaA_1 = volSigmaA_0;

#line 649
            volTint_1 = volTint_0;

#line 649
        }

#line 666
        uint _S577 = _S429.inst_0 + 1U;

        if(_S573.refracted_0)
        {

#line 668
            vmSum_0 = offsetRayT_0(_S456.hit_1, - _S456.ng_3, _S456.hitT_0);

#line 668
        }
        else
        {

#line 668
            vmSum_0 = _S456.p_3;

#line 668
        }

#line 668
        org_5 = vmSum_0;

#line 668
        dir_8 = _S573.wiWorld_0;

#line 668
        cls_2 = cls_3;

#line 668
        heroLam_0 = heroLam_1;

#line 668
        prevInst_1 = _S577;

#line 668
        hasSpecularCam_0 = hasSpecularCam_1;

#line 668
        thr_3 = thr_6;

#line 668
        pathLen_3 = pathLen_5;

#line 76
        uint _S436 = depth_1 + 1U;

#line 76
        inVolume_0 = inVolume_1;

#line 76
        volDensity_2 = misWeight_0;

#line 76
        volSigmaA_0 = volSigmaA_1;

#line 76
        volTint_0 = volTint_1;

#line 76
        depth_1 = _S436;

#line 76
        thr_2 = thr_3;

#line 76
        radiance_1 = radiance_0;

#line 76
    }

#line 671
    if(any(isnan(radiance_0)))
    {

#line 671
        hasBg_0 = true;

#line 671
    }
    else
    {

#line 671
        hasBg_0 = any(isinf(radiance_0));

#line 671
    }

#line 671
    if(hasBg_0)
    {

#line 671
        radiance_0 = _S414;

#line 671
    }


    uint o_5 = 3U * pixel_1;
    float device* _S578 = (&kernelContext_48)->accum_0+o_5;

#line 675
    *_S578 = *_S578 + radiance_0.x;
    float device* _S579 = (&kernelContext_48)->accum_0+(o_5 + 1U);

#line 676
    *_S579 = *_S579 + radiance_0.y;
    float device* _S580 = (&kernelContext_48)->accum_0+(o_5 + 2U);

#line 677
    *_S580 = *_S580 + radiance_0.z;
    return;
}

