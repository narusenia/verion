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


#line 557 "shaders/vcm_camera_trace.slang"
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
    float device* positions_0;
    float device* vnormals_0;
    uint device* lights_0;
    float device* emitters_0;
    float device* vcmLightWeights_0;
    uint device* vcmGuideHist_0;
    float device* emitCdf_0;
    float device* envMarginal_0;
    float device* envCond_0;
    uint device* vcmLightVerts_0;
    uint device* vcmGridCounts_0;
    uint device* vcmGridSorted_0;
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
    float _S2 = q_0.y * fn_0;

#line 854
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
    bool restir_0;
    float qPrev_0;
    uint prevInst_0;
    float visLit_0;
    float visTotal_0;
    Parts_0 parts_0;
};


#line 865
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_1 = kernelContext_5->params_0[int(0)];
    uint h_0 = kernelContext_5->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 869
    uint fullW_0;
    if(kernelContext_5->params_0[int(108)] > 0U)
    {

#line 870
        fullW_0 = kernelContext_5->params_0[int(108)];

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
    if(kernelContext_5->params_0[int(109)] > 0U)
    {

#line 871
        fullH_0 = kernelContext_5->params_0[int(109)];

#line 871
    }
    else
    {

#line 871
        fullH_0 = h_0;

#line 871
    }
    float fpx_0 = float(px_0 + kernelContext_5->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_5->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_5->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_5->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 877
    float _S5 = pf_0(2U, kernelContext_5);

#line 877
    float _S6 = pf_0(105U, kernelContext_5);

#line 877
    float pixelAspect_0;

    if(_S6 > 0.0f)
    {

#line 879
        float _S7 = pf_0(105U, kernelContext_5);

#line 879
        pixelAspect_0 = _S7;

#line 879
    }
    else
    {

#line 879
        pixelAspect_0 = 1.0f;

#line 879
    }
    float _S8 = float(fullW_0);

#line 880
    float _S9 = float(fullH_0);

#line 880
    float aspect_0 = _S8 / _S9 * pixelAspect_0;
    float _S10 = 2.0f * (fpx_0 + qPix_0.x) / _S8 - 1.0f;

#line 881
    float _S11 = pf_0(39U, kernelContext_5);

#line 881
    float u_0 = (_S10 + _S11) * aspect_0 * _S5;
    float _S12 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S9;

#line 882
    float _S13 = pf_0(40U, kernelContext_5);

#line 882
    float v_1 = (_S12 + _S13) * _S5;
    bool isOrtho_0 = (kernelContext_5->params_0[int(100)] & 1U) != 0U;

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
    float _S14 = pf_0(3U, kernelContext_5);

#line 884
    float3 dc_0;


    if(_S14 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S15 = kernelContext_5->params_0[int(103)];

#line 890
        float _S16 = pf_0(104U, kernelContext_5);

#line 890
        float2 lp_0 = sampleAperture_0(qLens_0, _S14, _S15, _S16);
        if(isOrtho_0)
        {

#line 891
            float _S17 = pf_0(4U, kernelContext_5);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S18 = normalize(float3(u_0, v_1, - _S17) - lens_1);

#line 895
            lens_0 = lens_1;

#line 895
            dc_0 = _S18;

#line 891
        }
        else
        {

#line 899
            float3 _S19 = float3(u_0, v_1, -1.0f);

#line 899
            float _S20 = pf_0(4U, kernelContext_5);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S21 = normalize(_S19 * float3(_S20)  - lens_2);

#line 901
            lens_0 = lens_2;

#line 901
            dc_0 = _S21;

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
    float _S22 = pf_0(98U, kernelContext_5);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 912
        float st_0 = _S23 * _S22;

#line 912
        float _S24 = pf_0(9U, kernelContext_5);

#line 912
        float _S25 = pf_0(13U, kernelContext_5);

#line 912
        float _S26 = pf_0(17U, kernelContext_5);

#line 919
        float3 _S27 = float3(_S24, _S25, _S26);

#line 919
        float _S28 = pf_0(87U, kernelContext_5);

#line 919
        float _S29 = pf_0(91U, kernelContext_5);

#line 919
        float _S30 = pf_0(95U, kernelContext_5);

        float3 _S31 = float3(st_0) ;

#line 918
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 918
        float _S32 = pf_0(10U, kernelContext_5);

#line 918
        float _S33 = pf_0(14U, kernelContext_5);

#line 918
        float _S34 = pf_0(18U, kernelContext_5);

#line 924
        float3 _S35 = float3(_S32, _S33, _S34);

#line 924
        float _S36 = pf_0(88U, kernelContext_5);

#line 924
        float _S37 = pf_0(92U, kernelContext_5);

#line 924
        float _S38 = pf_0(96U, kernelContext_5);

#line 923
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 923
        float _S39 = pf_0(11U, kernelContext_5);

#line 923
        float _S40 = pf_0(15U, kernelContext_5);

#line 923
        float _S41 = pf_0(19U, kernelContext_5);

#line 929
        float3 _S42 = float3(_S39, _S40, _S41);

#line 929
        float _S43 = pf_0(89U, kernelContext_5);

#line 929
        float _S44 = pf_0(93U, kernelContext_5);

#line 929
        float _S45 = pf_0(97U, kernelContext_5);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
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
            uint _S46 = 4U * r_1;

#line 943
            uint _S47 = 8U + _S46;

#line 943
            uint _S48 = 9U + _S46;

#line 943
            uint _S49 = 10U + _S46;

#line 943
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * lens_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * lens_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * lens_0.z + (as_type<float>((kernelContext_5->params_0[11U + _S46])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * dc_0.z;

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
    (&s_1)->restir_0 = false;
    (&s_1)->gi_0 = false;
    (&s_1)->qPrev_0 = 0.0f;
    (&s_1)->prevInst_0 = 0U;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S50 = float3(0.0f) ;

#line 960
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 960
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 960
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 960
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 960
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 960
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 1143 "shaders/include/vcm_core.slang"
float vcmCameraRayPdfW_0(float3 rayDir_0, KernelContext_0 thread* kernelContext_6)
{

#line 1143
    float _S51 = vpf_0(21U, kernelContext_6);



    if((kernelContext_6->params_0[int(100)] & 1U) != 0U)
    {

#line 1148
        return 1.0f / max(_S51, 9.999999960041972e-13f);
    }

#line 1148
    float _S52 = pf_0(10U, kernelContext_6);

#line 1148
    float _S53 = pf_0(14U, kernelContext_6);

#line 1148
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


#line 834 "shaders/include/pt_core.slang"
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
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_8)
{

#line 1000
    float _S66 = pf_0(101U, kernelContext_8);

#line 1000
    float _S67 = pf_0(102U, kernelContext_8);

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
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_8);
        return _S69;
    }

#line 1005
    float _S70 = pf_0(10U, kernelContext_8);

#line 1005
    float _S71 = pf_0(14U, kernelContext_8);

#line 1005
    float _S72 = pf_0(18U, kernelContext_8);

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
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_8);

    return _S74;
}


#line 994
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_9)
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
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_9);
    return _S75;
}


#line 397
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 390
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_0 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_3);
    return float3(kernelContext_11->envPixels_0[o_0], kernelContext_11->envPixels_0[o_0 + 1U], kernelContext_11->envPixels_0[o_0 + 2U]);
}


#line 407
float3 envRadiance_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_4;

#line 409
    thread uint j_2;

#line 409
    envCoords_0(d_1, &i_4, &j_2, kernelContext_12);

#line 409
    float3 _S76 = envTexel_0(i_4, j_2, kernelContext_12);

    return _S76;
}


#line 303
float lum_0(float3 c_0)
{

#line 303
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 441
float envPdf_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_5;

#line 443
    thread uint j_3;

#line 443
    envCoords_0(d_2, &i_5, &j_3, kernelContext_13);

#line 443
    float3 _S77 = envTexel_0(i_5, j_3, kernelContext_13);

    float _S78 = lum_0(_S77);

#line 445
    float _S79 = pf_0(26U, kernelContext_13);

#line 445
    return _S78 * _S79;
}


#line 1178 "shaders/include/vcm_core.slang"
void vcmEvalBackground_0(float3 dirToSky_0, float3 thread* le_0, float thread* pdfDir_0, float thread* directPdfW_0, float thread* emissionPdfW_0, KernelContext_0 thread* kernelContext_14)
{

#line 1178
    float _S80 = pf_0(20U, kernelContext_14);

#line 1178
    float _S81 = pf_0(21U, kernelContext_14);

#line 1178
    float _S82 = pf_0(22U, kernelContext_14);

    float3 sky_0 = float3(_S80, _S81, _S82);
    bool hasEnv_0 = kernelContext_14->params_0[int(24)] > 0U;
    uint emitterCount_0 = kernelContext_14->params_0[int(23)];

#line 1182
    bool _S83;
    if(hasEnv_0)
    {

#line 1183
        _S83 = true;

#line 1183
    }
    else
    {

#line 1183
        _S83 = any(sky_0 > (float3(0.0f) ));

#line 1183
    }

#line 1183
    float pEnvNee_0;

#line 1183
    if(_S83)
    {

#line 1183
        if(emitterCount_0 > 0U)
        {

#line 1183
            pEnvNee_0 = 0.5f;

#line 1183
        }
        else
        {

#line 1183
            pEnvNee_0 = 1.0f;

#line 1183
        }

#line 1183
    }
    else
    {

#line 1183
        pEnvNee_0 = 0.0f;

#line 1183
    }

#line 1183
    float _S84 = vpf_0(15U, kernelContext_14);

#line 1183
    float _S85 = vpf_0(7U, kernelContext_14);


    float pdfPos_0 = 1.0f / (3.1415927410125732f * _S85 * _S85);

    if(hasEnv_0)
    {

#line 1188
        float3 _S86 = envRadiance_0(dirToSky_0, kernelContext_14);

        *le_0 = _S86 + sky_0;

#line 1190
        float _S87 = envPdf_0(dirToSky_0, kernelContext_14);
        *pdfDir_0 = _S87;

#line 1188
    }
    else
    {

#line 1195
        *le_0 = sky_0;

#line 1195
        float _S88;
        if(any(sky_0 > (float3(0.0f) )))
        {

#line 1196
            _S88 = 0.07957746833562851f;

#line 1196
        }
        else
        {

#line 1196
            _S88 = 0.0f;

#line 1196
        }

#line 1196
        *pdfDir_0 = _S88;

#line 1188
    }

#line 1198
    *directPdfW_0 = pEnvNee_0 * *pdfDir_0;
    *emissionPdfW_0 = _S84 * *pdfDir_0 * pdfPos_0;
    return;
}


#line 416 "shaders/include/pt_core.slang"
float3 envRadianceBilinear_0(float3 d_3, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_3 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_3.x, - d_3.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S89 = h_3 - 1U;

#line 423
    float fy_0 = clamp(acos(clamp(d_3.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S89));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S90 = int(w_3);

#line 428
    int _S91 = i0_0 % _S90;

#line 428
    int _S92 = (_S91 + _S90) % _S90;

#line 428
    uint x0_0 = uint(_S92);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S89)));
    uint _S93 = min(y0_0 + 1U, _S89);

#line 431
    float3 _S94 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 431
    float3 _S95 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 431
    float3 _S96 = envTexel_0(x0_0, _S93, kernelContext_15);

#line 431
    float3 _S97 = envTexel_0(x1_0, _S93, kernelContext_15);

#line 436
    float3 _S98 = float3(tx_0) ;

#line 436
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
    uint _S102 = instIdx_0 * 16U;

#line 730
    uint mi_0 = kernelContext_18->instances_0[_S102 + 2U] * 44U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 732
    bool _S103;
    if(tex_1 > 0U)
    {

#line 733
        _S103 = op_0 > 0.0f;

#line 733
    }
    else
    {

#line 733
        _S103 = false;

#line 733
    }

#line 733
    float op_1;

#line 733
    if(_S103)
    {
        uint tri_0 = kernelContext_18->instances_0[_S102 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_18->instances_0[_S102];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S104 = tri_0 + 1U;
        uint _S105 = tri_0 + 2U;

#line 739
        float3 _S106 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S104] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S104] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S105] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S105] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 739
        op_1 = op_0 * _S106.x;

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


#line 157
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 171
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_19)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_19->instances_0[base_0]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_19->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_19->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_19->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 155
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_20)
{

#line 155
    uint _S107 = 3U * v_3;

#line 155
    return float3(kernelContext_20->positions_0[_S107], kernelContext_20->positions_0[_S107 + 1U], kernelContext_20->positions_0[_S107 + 2U]);
}


#line 180
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_1, float3 ng_0, float rayT_0)
{

    return p_1 + ng_0 * float3(max(max(max(abs(p_1.x), abs(p_1.y)), max(abs(p_1.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 216 "shaders/include/pt_core.slang"
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_21)
{

#line 216
    uint _S108 = 3U * v_4;

#line 216
    return float3(kernelContext_21->vnormals_0[_S108], kernelContext_21->vnormals_0[_S108 + 1U], kernelContext_21->vnormals_0[_S108 + 2U]);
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
    float3 _S109 = xf_2->r1_0.xyz;

#line 190
    float3 _S110 = xf_2->r2_0.xyz;

#line 190
    float3 c0_1 = cross(_S109, _S110);
    float3 _S111 = xf_2->r0_0.xyz;

#line 191
    float s_2;

#line 191
    if((dot(_S111, c0_1)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S110, _S111);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S111, _S109);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_0, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_4, float3 n_1)
{
    float l_0 = dot(n_1, n_1);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S112 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_4, _S112), 0.0f))  * _S112;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S113 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S114 = float3(b1_0) ;

#line 20
    float3 _S115 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S113 * n0_0 + _S114 * n1_0 + _S115 * n2_0, ng_1)) < 0.0f)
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
    return p_2 + _S113 * terminatorLift_0(p_2 - p0_0, float3(s_3)  * n0_0) + _S114 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S115 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 806 "shaders/include/pt_core.slang"
float dispersiveIor_0(float ior_0, float dispersion_0, float u_2)
{
    float lam_1 = 660.0f - 220.0f * u_2;


    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 272
void basis_0(float3 n_2, float3 thread* t_1, float3 thread* b_0)
{

#line 272
    float3 a_1;

    if((abs(n_2.x)) > 0.89999997615814209f)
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
    float3 _S116 = normalize(cross(n_2, a_1));

#line 275
    *b_0 = _S116;
    *t_1 = cross(_S116, n_2);
    return;
}


#line 496 "shaders/include/vcm_core.slang"
struct VcmHitInfo_0
{
    float3 hit_1;
    float3 p_3;
    float3 nOut_0;
    float3 ng_2;
    float3 n_3;
    float3 T_0;
    float3 B_0;
    float3 albedo_0;
    float3 le_1;
    float metallic_0;
    float rough_0;
    float alpha_0;
    float alphaX_0;
    float alphaY_0;
    float transmission_1;
    float ior_1;
    float dispersion_1;
    float coat_0;
    float coatRough_0;
    float3 sheenColor_0;
    float sheenRough_0;
    bool outside_0;
    uint instIdx_1;
    uint primIdx_0;
    uint matIdx_0;
    float hitT_0;
};



VcmHitInfo_0 vcmDecodeHit_0(const Hit_0 thread* hq_0, float3 org_4, float3 dir_4, float pathLen_1, float lambdaDisp_0, KernelContext_0 thread* kernelContext_22)
{
    float3 _S117 = float3(0.0f) ;

#line 530
    thread VcmHitInfo_0 hi_0;

#line 530
    (&hi_0)->hit_1 = _S117;

#line 530
    (&hi_0)->p_3 = _S117;

#line 530
    (&hi_0)->nOut_0 = _S117;

#line 530
    (&hi_0)->ng_2 = _S117;

#line 530
    (&hi_0)->n_3 = _S117;

#line 530
    (&hi_0)->T_0 = _S117;

#line 530
    (&hi_0)->B_0 = _S117;

#line 530
    (&hi_0)->albedo_0 = _S117;

#line 530
    (&hi_0)->le_1 = _S117;

#line 530
    (&hi_0)->metallic_0 = 0.0f;

#line 530
    (&hi_0)->rough_0 = 0.0f;

#line 530
    (&hi_0)->alpha_0 = 0.0f;

#line 530
    (&hi_0)->alphaX_0 = 0.0f;

#line 530
    (&hi_0)->alphaY_0 = 0.0f;

#line 530
    (&hi_0)->transmission_1 = 0.0f;

#line 530
    (&hi_0)->ior_1 = 0.0f;

#line 530
    (&hi_0)->dispersion_1 = 0.0f;

#line 530
    (&hi_0)->coat_0 = 0.0f;

#line 530
    (&hi_0)->coatRough_0 = 0.0f;

#line 530
    (&hi_0)->sheenColor_0 = _S117;

#line 530
    (&hi_0)->sheenRough_0 = 0.0f;

#line 530
    (&hi_0)->outside_0 = false;

#line 530
    (&hi_0)->instIdx_1 = 0U;

#line 530
    (&hi_0)->primIdx_0 = 0U;

#line 530
    (&hi_0)->matIdx_0 = 0U;

#line 530
    (&hi_0)->hitT_0 = 0.0f;
    (&hi_0)->instIdx_1 = hq_0->inst_0;
    (&hi_0)->primIdx_0 = hq_0->prim_0;

#line 532
    float _S118 = hq_0->t_0;
    (&hi_0)->hitT_0 = hq_0->t_0;

    uint inst_1 = hq_0->inst_0 * 16U;
    uint tri_1 = kernelContext_22->instances_0[inst_1 + 1U] + 3U * hq_0->prim_0;
    uint vo_1 = kernelContext_22->instances_0[inst_1];
    uint i0_1 = kernelContext_22->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_22->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_22->indices_0[tri_1 + 2U] + vo_1;

#line 540
    InstXform_0 _S119 = loadInstXform_0(inst_1 + 4U, kernelContext_22);

#line 540
    float3 _S120 = vertexPos_0(i0_1, kernelContext_22);

#line 540
    thread InstXform_0 _S121 = _S119;

#line 540
    float3 _S122 = xformPoint_0(&_S121, _S120);

#line 540
    float3 _S123 = vertexPos_0(i1_0, kernelContext_22);

#line 540
    thread InstXform_0 _S124 = _S119;

#line 540
    float3 _S125 = xformPoint_0(&_S124, _S123);

#line 540
    float3 _S126 = vertexPos_0(i2_0, kernelContext_22);

#line 540
    thread InstXform_0 _S127 = _S119;

#line 540
    float3 _S128 = xformPoint_0(&_S127, _S126);

#line 545
    float3 e1_0 = _S125 - _S122;
    float3 e2_0 = _S128 - _S122;
    float3 _S129 = cross(e1_0, e2_0);

#line 547
    float3 nOut_1 = normalize(_S129);
    float3 wo_0 = - dir_4;
    bool outside_1 = (dot(nOut_1, wo_0)) > 0.0f;

#line 549
    float3 ng_3;
    if(outside_1)
    {

#line 550
        ng_3 = nOut_1;

#line 550
    }
    else
    {

#line 550
        ng_3 = - nOut_1;

#line 550
    }
    float3 hit_2 = org_4 + dir_4 * float3(_S118) ;
    float b1_1 = hq_0->bary_0.x;
    float b2_1 = hq_0->bary_0.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

    float3 _S130 = offsetRayT_0(hit_2, ng_3, _S118);

#line 556
    float3 _S131 = vertexNormal_0(i0_1, kernelContext_22);

#line 556
    float3 _S132 = vertexNormal_0(i1_0, kernelContext_22);

#line 556
    float3 _S133 = vertexNormal_0(i2_0, kernelContext_22);

#line 556
    float3 _S134 = float3(b0_0) ;

#line 556
    float3 _S135 = float3(b1_1) ;

#line 556
    float3 _S136 = float3(b2_1) ;



    float3 nsObj_0 = _S134 * _S131 + _S135 * _S132 + _S136 * _S133;

#line 560
    float3 ns_0;

#line 560
    float3 p_4;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 562
        thread InstXform_0 _S137 = _S119;

#line 562
        NormalXform_0 _S138 = makeNormalXform_0(&_S137);

#line 562
        thread NormalXform_0 _S139 = _S138;

#line 562
        float3 _S140 = xformNormal_0(&_S139, _S131);

#line 562
        thread NormalXform_0 _S141 = _S138;

#line 562
        float3 _S142 = xformNormal_0(&_S141, _S132);

#line 562
        thread NormalXform_0 _S143 = _S138;

#line 562
        float3 _S144 = xformNormal_0(&_S143, _S133);

#line 568
        float3 ns_1 = normalize(_S134 * _S140 + _S135 * _S142 + _S136 * _S144);
        if((dot(ns_1, nOut_1)) < 0.0f)
        {

#line 569
            ns_0 = - ns_1;

#line 569
        }
        else
        {

#line 569
            ns_0 = ns_1;

#line 569
        }

#line 569
        p_4 = offsetRayT_0(shadingPointOffset_0(hit_2, _S122, _S125, _S128, _S140, _S142, _S144, b1_1, b2_1, ng_3), ng_3, _S118);

#line 562
    }
    else
    {

#line 562
        ns_0 = nOut_1;

#line 562
        p_4 = _S130;

#line 562
    }

#line 562
    float3 n_4;

#line 573
    if(outside_1)
    {

#line 573
        n_4 = ns_0;

#line 573
    }
    else
    {

#line 573
        n_4 = - ns_0;

#line 573
    }

    uint matIdx_1 = kernelContext_22->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_1 * 44U;
    uint matFlags_0 = (as_type<uint>((kernelContext_22->materials_0[mi_1 + 35U])));
    float3 albedo_1 = float3(kernelContext_22->materials_0[mi_1], kernelContext_22->materials_0[mi_1 + 1U], kernelContext_22->materials_0[mi_1 + 2U]);

#line 578
    float3 albedo_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S145 = 8U * i0_1;
        uint _S146 = 8U * i1_0;
        uint _S147 = 8U * i2_0;

#line 583
        albedo_2 = albedo_1 * (_S134 * float3(kernelContext_22->uvs_0[_S145 + 4U], kernelContext_22->uvs_0[_S145 + 5U], kernelContext_22->uvs_0[_S145 + 6U]) + _S135 * float3(kernelContext_22->uvs_0[_S146 + 4U], kernelContext_22->uvs_0[_S146 + 5U], kernelContext_22->uvs_0[_S146 + 6U]) + _S136 * float3(kernelContext_22->uvs_0[_S147 + 4U], kernelContext_22->uvs_0[_S147 + 5U], kernelContext_22->uvs_0[_S147 + 6U]));

#line 579
    }
    else
    {

#line 579
        albedo_2 = albedo_1;

#line 579
    }

#line 587
    uint texBase_0 = uint(kernelContext_22->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_22->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_22->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint(kernelContext_22->materials_0[mi_1 + 13U]);
    float aniso_0 = clamp(kernelContext_22->materials_0[mi_1 + 32U], 0.0f, 1.0f);
    float anisoRot_0 = kernelContext_22->materials_0[mi_1 + 33U];
    uint texAniso_0 = uint(kernelContext_22->materials_0[mi_1 + 34U]);
    uint texCoat_0 = uint(kernelContext_22->materials_0[mi_1 + 36U]);
    uint texCoatRough_0 = uint(kernelContext_22->materials_0[mi_1 + 37U]);
    uint texSheenCol_0 = uint(kernelContext_22->materials_0[mi_1 + 38U]);
    uint texSheenRough_0 = uint(kernelContext_22->materials_0[mi_1 + 39U]);
    uint texTrans_0 = uint(kernelContext_22->materials_0[mi_1 + 40U]);

    float2 _S148 = float2(1.0f) ;
    float3 _S149 = float3(1.0f) ;
    float3 _S150 = float3(1.0f, 0.5f, 1.0f);

#line 602
    bool hasUvTg_0;

#line 611
    if((texBase_0 + texMR_0 + texEm_0 + texNm_0 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0) > 0U)
    {

#line 611
        hasUvTg_0 = true;

#line 611
    }
    else
    {

#line 611
        hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 611
    }

#line 611
    float3 texEmission_0;

#line 611
    float3 anisoTexVal_0;

#line 611
    float3 texSheenColMul_0;

#line 611
    float3 uvTg_0;

#line 611
    float2 texRM_0;

#line 611
    float texCoatMul_0;

#line 611
    float texCoatRoughMul_0;

#line 611
    float texSheenRoughMul_0;

#line 611
    float texTransMul_0;

#line 611
    if(hasUvTg_0)
    {
        uint _S151 = 8U * i0_1;

#line 613
        float2 uv0_1 = float2(kernelContext_22->uvs_0[_S151], kernelContext_22->uvs_0[_S151 + 1U]);
        uint _S152 = 8U * i1_0;
        uint _S153 = 8U * i2_0;
        float2 _S154 = float2(kernelContext_22->uvs_0[_S152], kernelContext_22->uvs_0[_S152 + 1U]) - uv0_1;

#line 616
        float2 _S155 = float2(b1_1) ;

#line 616
        float2 _S156 = float2(kernelContext_22->uvs_0[_S153], kernelContext_22->uvs_0[_S153 + 1U]) - uv0_1;

#line 616
        float2 _S157 = float2(b2_1) ;

#line 616
        float2 uv_1 = uv0_1 + _S155 * _S154 + _S157 * _S156;


        float _S158 = _S154.x;

#line 619
        float _S159 = _S156.y;

#line 619
        float _S160 = _S158 * _S159;

#line 619
        float _S161 = _S154.y;

#line 619
        float _S162 = _S156.x;

#line 619
        float uvPerWorld_0 = sqrt(abs(_S160 - _S161 * _S162) / max(length(_S129), 9.99999968265522539e-21f));

#line 619
        float _S163 = pf_0(27U, kernelContext_22);
        float footprint_1 = pathLen_1 * _S163 / max(abs(dot(nOut_1, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
        if(texBase_0 > 0U)
        {

            if((matFlags_0 & 2U) != 0U)
            {
                float2 u10_0 = float2(kernelContext_22->uvs_0[_S151 + 2U], kernelContext_22->uvs_0[_S151 + 3U]);

#line 626
                texRM_0 = u10_0 + _S155 * (float2(kernelContext_22->uvs_0[_S152 + 2U], kernelContext_22->uvs_0[_S152 + 3U]) - u10_0) + _S157 * (float2(kernelContext_22->uvs_0[_S153 + 2U], kernelContext_22->uvs_0[_S153 + 3U]) - u10_0);

#line 624
            }
            else
            {

#line 624
                texRM_0 = uv_1;

#line 624
            }

#line 624
            float3 _S164 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_22);

#line 624
            albedo_2 = albedo_2 * _S164;

#line 621
        }

#line 633
        if(texMR_0 > 0U)
        {

#line 633
            float3 _S165 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 633
            texRM_0 = _S165.yz;

#line 633
        }
        else
        {

#line 633
            texRM_0 = _S148;

#line 633
        }

        if(texEm_0 > 0U)
        {

#line 635
            float3 _S166 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 635
            texEmission_0 = _S166;

#line 635
        }
        else
        {

#line 635
            texEmission_0 = _S149;

#line 635
        }

        if(texAniso_0 > 0U)
        {

#line 637
            float3 _S167 = sampleTexture_0(texAniso_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 637
            anisoTexVal_0 = _S167;

#line 637
        }
        else
        {

#line 637
            anisoTexVal_0 = _S150;

#line 637
        }

        if(texCoat_0 > 0U)
        {

#line 639
            float3 _S168 = sampleTexture_0(texCoat_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 639
            texCoatMul_0 = _S168.x;

#line 639
        }
        else
        {

#line 639
            texCoatMul_0 = 1.0f;

#line 639
        }

        if(texCoatRough_0 > 0U)
        {

#line 641
            float3 _S169 = sampleTexture_0(texCoatRough_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 641
            texCoatRoughMul_0 = _S169.y;

#line 641
        }
        else
        {

#line 641
            texCoatRoughMul_0 = 1.0f;

#line 641
        }

        if(texSheenCol_0 > 0U)
        {

#line 643
            float3 _S170 = sampleTexture_0(texSheenCol_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 643
            texSheenColMul_0 = _S170;

#line 643
        }
        else
        {

#line 643
            texSheenColMul_0 = _S149;

#line 643
        }

        if(texSheenRough_0 > 0U)
        {

#line 645
            float3 _S171 = sampleTexture_0(texSheenRough_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 645
            texSheenRoughMul_0 = _S171.x;

#line 645
        }
        else
        {

#line 645
            texSheenRoughMul_0 = 1.0f;

#line 645
        }

        if(texTrans_0 > 0U)
        {

#line 647
            float3 _S172 = sampleTexture_0(texTrans_0 - 1U, uv_1, footprint_1, kernelContext_22);

#line 647
            texTransMul_0 = _S172.x;

#line 647
        }
        else
        {

#line 647
            texTransMul_0 = 1.0f;

#line 647
        }

        bool _S173 = texNm_0 > 0U;

#line 649
        if(_S173)
        {

#line 649
            hasUvTg_0 = true;

#line 649
        }
        else
        {

#line 649
            hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 649
        }

#line 649
        if(hasUvTg_0)
        {
            float det_0 = _S160 - _S162 * _S161;

#line 651
            float3 _S174 = float3(det_0) ;
            float3 dPdu_0 = (e1_0 * float3(_S159)  - e2_0 * float3(_S161) ) / _S174;
            float3 dPdv_0 = (e2_0 * float3(_S158)  - e1_0 * float3(_S162) ) / _S174;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 655
                hasUvTg_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 655
            }
            else
            {

#line 655
                hasUvTg_0 = false;

#line 655
            }

#line 655
            if(hasUvTg_0)
            {
                float3 tg_1 = normalize(tg_0);


                if(_S173)
                {
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 663
                        n_4 = - bt_0;

#line 663
                    }
                    else
                    {

#line 663
                        n_4 = bt_0;

#line 663
                    }

#line 663
                    float3 _S175 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_22);

                    float3 nt_0 = _S175 * float3(2.0f)  - float3(1.0f) ;
                    uint _S176 = mi_1 + 14U;

#line 666
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_22->materials_0[_S176]))  * tg_1 + float3((nt_0.y * kernelContext_22->materials_0[_S176]))  * n_4 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 667
                        ns_0 = ns_2;

#line 667
                    }
                    else
                    {

#line 667
                        ns_0 = - ns_2;

#line 667
                    }

#line 667
                    n_4 = ns_0;

#line 660
                }

#line 660
                hasUvTg_0 = true;

#line 660
                uvTg_0 = tg_1;

#line 655
            }
            else
            {

#line 655
                hasUvTg_0 = false;

#line 655
                uvTg_0 = _S117;

#line 655
            }

#line 649
        }
        else
        {

#line 649
            hasUvTg_0 = false;

#line 649
            uvTg_0 = _S117;

#line 649
        }

#line 611
    }
    else
    {

#line 611
        texRM_0 = _S148;

#line 611
        texTransMul_0 = 1.0f;

#line 611
        hasUvTg_0 = false;

#line 611
        uvTg_0 = _S117;

#line 611
        anisoTexVal_0 = _S150;

#line 611
        texEmission_0 = _S149;

#line 611
        texCoatMul_0 = 1.0f;

#line 611
        texCoatRoughMul_0 = 1.0f;

#line 611
        texSheenColMul_0 = _S149;

#line 611
        texSheenRoughMul_0 = 1.0f;

#line 611
    }

#line 673
    float woN_0 = dot(n_4, wo_0);
    if(woN_0 < 0.05000000074505806f)
    {

#line 674
        n_4 = normalize(n_4 + wo_0 * float3((0.05000000074505806f - woN_0)) );

#line 674
    }


    float metallic_1 = clamp(kernelContext_22->materials_0[mi_1 + 6U] * texRM_0.y, 0.0f, 1.0f);
    float rough_1 = clamp(kernelContext_22->materials_0[mi_1 + 7U] * texRM_0.x, 0.0f, 1.0f);
    float transmission_2 = clamp(kernelContext_22->materials_0[mi_1 + 8U] * texTransMul_0, 0.0f, 1.0f);
    float ior_2 = kernelContext_22->materials_0[mi_1 + 9U];
    float dispersion_2 = kernelContext_22->materials_0[mi_1 + 21U];

#line 681
    bool _S177;
    if(dispersion_2 > 0.0f)
    {

#line 682
        _S177 = transmission_2 > 0.0f;

#line 682
    }
    else
    {

#line 682
        _S177 = false;

#line 682
    }

#line 682
    if(_S177)
    {

#line 682
        _S177 = lambdaDisp_0 >= 0.0f;

#line 682
    }
    else
    {

#line 682
        _S177 = false;

#line 682
    }

#line 682
    float ior_3;

#line 682
    if(_S177)
    {

#line 682
        ior_3 = dispersiveIor_0(ior_2, dispersion_2, lambdaDisp_0);

#line 682
    }
    else
    {

#line 682
        ior_3 = ior_2;

#line 682
    }


    float _S178 = max(rough_1 * rough_1, 0.0010000000474974513f);
    thread float3 T_1;

#line 686
    thread float3 B_1;

#line 686
    float alphaX_1;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        if(hasUvTg_0)
        {
            float3 tg_2 = uvTg_0 - n_4 * float3(dot(n_4, uvTg_0)) ;
            if((dot(tg_2, tg_2)) > 9.999999960041972e-13f)
            {
                float3 _S179 = normalize(tg_2);

#line 696
                T_1 = _S179;
                B_1 = cross(n_4, _S179);

#line 694
            }
            else
            {

#line 701
                basis_0(n_4, &T_1, &B_1);

#line 694
            }

#line 691
        }
        else
        {

#line 706
            basis_0(n_4, &T_1, &B_1);

#line 691
        }

#line 708
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S180 = float2(cs_0, sn_0);

#line 710
        float2 dir2_0;
        if(texAniso_0 > 0U)
        {
            float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S181 = mapDir_1.x;

#line 718
                float _S182 = mapDir_1.y;

#line 718
                dir2_0 = float2(cs_0 * _S181 - sn_0 * _S182, sn_0 * _S181 + cs_0 * _S182);

#line 715
            }
            else
            {

#line 715
                dir2_0 = _S180;

#line 715
            }

#line 715
            alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 711
        }
        else
        {

#line 711
            dir2_0 = _S180;

#line 711
            alphaX_1 = aniso_0;

#line 711
        }

#line 722
        float3 _S183 = normalize(float3(dir2_0.x)  * T_1 + float3(dir2_0.y)  * B_1);

#line 722
        T_1 = _S183;
        B_1 = cross(n_4, _S183);

#line 723
        alphaX_1 = max(mix(_S178, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 689
    }
    else
    {

#line 729
        basis_0(n_4, &T_1, &B_1);

#line 729
        alphaX_1 = _S178;

#line 689
    }

#line 732
    (&hi_0)->hit_1 = hit_2;
    (&hi_0)->p_3 = p_4;
    (&hi_0)->nOut_0 = nOut_1;
    (&hi_0)->ng_2 = ng_3;
    (&hi_0)->n_3 = n_4;
    (&hi_0)->T_0 = T_1;
    (&hi_0)->B_0 = B_1;
    (&hi_0)->albedo_0 = albedo_2;
    (&hi_0)->le_1 = float3(kernelContext_22->materials_0[mi_1 + 3U], kernelContext_22->materials_0[mi_1 + 4U], kernelContext_22->materials_0[mi_1 + 5U]) * texEmission_0;
    (&hi_0)->metallic_0 = metallic_1;
    (&hi_0)->rough_0 = rough_1;
    (&hi_0)->alpha_0 = _S178;
    (&hi_0)->alphaX_0 = alphaX_1;
    (&hi_0)->alphaY_0 = _S178;
    (&hi_0)->transmission_1 = transmission_2;
    (&hi_0)->ior_1 = ior_3;
    (&hi_0)->dispersion_1 = dispersion_2;
    if(outside_1)
    {

#line 749
        texCoatMul_0 = clamp(kernelContext_22->materials_0[mi_1 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 749
    }
    else
    {

#line 749
        texCoatMul_0 = 0.0f;

#line 749
    }

#line 749
    (&hi_0)->coat_0 = texCoatMul_0;
    (&hi_0)->coatRough_0 = clamp(kernelContext_22->materials_0[mi_1 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
    if(outside_1)
    {

#line 751
        ng_3 = float3(kernelContext_22->materials_0[mi_1 + 18U], kernelContext_22->materials_0[mi_1 + 19U], kernelContext_22->materials_0[mi_1 + 20U]) * texSheenColMul_0;

#line 751
    }
    else
    {

#line 751
        ng_3 = _S117;

#line 751
    }

#line 751
    (&hi_0)->sheenColor_0 = ng_3;
    (&hi_0)->sheenRough_0 = max(kernelContext_22->materials_0[mi_1 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
    (&hi_0)->outside_0 = outside_1;
    (&hi_0)->matIdx_0 = matIdx_1;
    return hi_0;
}


#line 317 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_2, KernelContext_0 thread* kernelContext_23)
{

#line 317
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 20U + 5888U + 2U * inst_2 + 1U];
}


#line 316
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_24)
{

#line 316
    return kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 20U + 5888U + 2U * inst_3];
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
    float _S184 = eta_0 * cost_0;

#line 267
    float rs_0 = (cosi_0 - _S184) / (cosi_0 + _S184);
    float _S185 = eta_0 * cosi_0;

#line 268
    float rp_0 = (_S185 - cost_0) / (_S185 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 314
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_25)
{

#line 314
    return (as_type<float>((kernelContext_25->lights_0[kernelContext_25->params_0[int(5)] * 20U + i_6])));
}


#line 512
float ggxAlbedo_0(float cosO_0, float alpha_1, KernelContext_0 thread* kernelContext_26)
{
    float x_2 = saturate(cosO_0) * 31.0f;
    float y_0 = saturate(sqrt(alpha_1)) * 31.0f;
    uint _S186 = min(uint(x_2), 30U);
    uint _S187 = min(uint(y_0), 30U);
    float fx_1 = x_2 - float(_S186);
    float fy_1 = y_0 - float(_S187);
    uint _S188 = _S187 * 32U + _S186;

#line 520
    float _S189 = albedoAt_0(_S188, kernelContext_26);

#line 520
    float _S190 = albedoAt_0(_S188 + 1U, kernelContext_26);

#line 520
    float a_2 = mix(_S189, _S190, fx_1);
    uint _S191 = (_S187 + 1U) * 32U + _S186;

#line 521
    float _S192 = albedoAt_0(_S191, kernelContext_26);

#line 521
    float _S193 = albedoAt_0(_S191 + 1U, kernelContext_26);
    return mix(a_2, mix(_S192, _S193, fx_1), fy_1);
}


#line 539
float dielectricAlbedo_0(float cosO_1, float rough_2, float ior_4, bool outside_2, KernelContext_0 thread* kernelContext_27)
{
    float x_3 = saturate(cosO_1) * 15.0f;
    float y_1 = saturate(rough_2) * 15.0f;
    float z_0 = clamp((ior_4 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S194 = min(uint(x_3), 14U);
    uint _S195 = min(uint(y_1), 14U);
    uint z0_0 = uint(z_0);
    float _S196 = x_3 - float(_S194);
    float _S197 = y_1 - float(_S195);
    float fz_0 = z_0 - float(z0_0);

#line 549
    uint k_0;
    if(outside_2)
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
    uint _S198 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_2;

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

        uint _S199 = 1280U + (_S198 + ((z0_0 + k_0) * 16U + _S195) * 16U + _S194);

#line 555
        float _S200 = albedoAt_0(_S199, kernelContext_27);

#line 555
        float _S201 = albedoAt_0(_S199 + 1U, kernelContext_27);

#line 555
        float a_3 = mix(_S200, _S201, _S196);
        uint _S202 = _S199 + 16U;

#line 556
        float _S203 = albedoAt_0(_S202, kernelContext_27);

#line 556
        float _S204 = albedoAt_0(_S202 + 1U, kernelContext_27);
        c_2[k_0] = mix(a_3, mix(_S203, _S204, _S196), _S197);

#line 552
        k_0 = k_0 + 1U;

#line 552
    }

#line 559
    return mix(c_2[int(0)], c_2[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_28)
{
    float x_4 = saturate(cosO_2) * 15.0f;
    float y_2 = saturate(r_2) * 15.0f;
    uint _S205 = min(uint(x_4), 14U);
    uint _S206 = min(uint(y_2), 14U);
    float fx_2 = x_4 - float(_S205);
    float fy_2 = y_2 - float(_S206);
    uint _S207 = 1024U + _S206 * 16U + _S205;

#line 571
    float _S208 = albedoAt_0(_S207, kernelContext_28);

#line 571
    float _S209 = albedoAt_0(_S207 + 1U, kernelContext_28);

#line 571
    float a_4 = mix(_S208, _S209, fx_2);
    uint _S210 = 1024U + (_S206 + 1U) * 16U + _S205;

#line 572
    float _S211 = albedoAt_0(_S210, kernelContext_28);

#line 572
    float _S212 = albedoAt_0(_S210 + 1U, kernelContext_28);
    return mix(a_4, mix(_S211, _S212, fx_2), fy_2);
}


#line 482
struct Surface_0
{
    float3 albedo_3;
    float metallic_2;
    float alpha_2;
    float alphaX_2;
    float alphaY_1;
    float transmission_3;
    float ior_5;
    float eta_1;
    float fSel_0;
    float fSelEval_0;
    float tComp_0;
    float coat_1;
    float coatAlpha_0;
    float3 sheenColor_1;
    float sheenAlpha_0;
    float sheenP_0;
    float coatP_0;
    float coatAtten_0;
};


#line 759 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeSurface_0(const VcmHitInfo_0 thread* hi_1, float3 woW_0, float3 thread* woL_0, KernelContext_0 thread* kernelContext_29)
{
    *woL_0 = float3(dot(woW_0, hi_1->T_0), dot(woW_0, hi_1->B_0), max(dot(woW_0, hi_1->n_3), 9.9999997473787516e-05f));
    thread Surface_0 s_4;
    (&s_4)->albedo_3 = hi_1->albedo_0;
    (&s_4)->metallic_2 = hi_1->metallic_0;
    (&s_4)->alpha_2 = hi_1->alpha_0;

#line 765
    float _S213 = hi_1->alphaX_0;
    (&s_4)->alphaX_2 = hi_1->alphaX_0;

#line 766
    float _S214 = hi_1->alphaY_0;
    (&s_4)->alphaY_1 = hi_1->alphaY_0;

#line 767
    float _S215 = hi_1->transmission_1;
    (&s_4)->transmission_3 = hi_1->transmission_1;

#line 768
    float _S216 = hi_1->ior_1;
    (&s_4)->ior_5 = hi_1->ior_1;

#line 769
    bool _S217 = hi_1->outside_0;

#line 769
    float _S218;
    if(hi_1->outside_0)
    {

#line 770
        _S218 = _S216;

#line 770
    }
    else
    {

#line 770
        _S218 = 1.0f / _S216;

#line 770
    }

#line 770
    (&s_4)->eta_1 = _S218;
    (&s_4)->fSel_0 = fresnelDielectric_0((*woL_0).z, _S216);
    float alphaEff_0 = sqrt(0.5f * (_S213 * _S213 + _S214 * _S214));

#line 772
    bool _S219;
    if(kernelContext_29->params_0[int(29)] != 0U)
    {

#line 773
        _S219 = _S215 < 1.0f;

#line 773
    }
    else
    {

#line 773
        _S219 = false;

#line 773
    }
    if(_S219)
    {

#line 774
        float _S220 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_29);

#line 774
        _S218 = (&s_4)->fSel_0 * _S220;

#line 774
    }
    else
    {

#line 774
        _S218 = (&s_4)->fSel_0;

#line 774
    }

#line 773
    (&s_4)->fSelEval_0 = _S218;


    (&s_4)->tComp_0 = 1.0f;
    if(kernelContext_29->params_0[int(29)] != 0U)
    {

#line 777
        _S219 = _S215 > 0.0f;

#line 777
    }
    else
    {

#line 777
        _S219 = false;

#line 777
    }

#line 777
    if(_S219)
    {

#line 777
        _S219 = (hi_1->rough_0) > 0.0f;

#line 777
    }
    else
    {

#line 777
        _S219 = false;

#line 777
    }

#line 777
    if(_S219)
    {

#line 777
        float _S221 = dielectricAlbedo_0((*woL_0).z, hi_1->rough_0, _S216, _S217, kernelContext_29);
        (&s_4)->tComp_0 = 1.0f / max(_S221, 0.10000000149011612f);

#line 777
    }

    (&s_4)->coat_1 = hi_1->coat_0;
    (&s_4)->coatAlpha_0 = max(hi_1->coatRough_0 * hi_1->coatRough_0, 0.0010000000474974513f);

    (&s_4)->coatP_0 = hi_1->coat_0 * fresnelDielectric_0((*woL_0).z, 1.5f);
    if(kernelContext_29->params_0[int(29)] != 0U)
    {

#line 783
        _S219 = ((&s_4)->coat_1) > 0.0f;

#line 783
    }
    else
    {

#line 783
        _S219 = false;

#line 783
    }
    if(_S219)
    {

#line 784
        float _S222 = ggxAlbedo_0((*woL_0).z, (&s_4)->coatAlpha_0, kernelContext_29);

#line 784
        _S218 = (&s_4)->coatP_0 * _S222;

#line 784
    }
    else
    {

#line 784
        _S218 = (&s_4)->coatP_0;

#line 784
    }

#line 783
    (&s_4)->coatAtten_0 = _S218;


    (&s_4)->sheenColor_1 = hi_1->sheenColor_0;
    float _S223 = max(hi_1->sheenColor_0.x, max(hi_1->sheenColor_0.y, hi_1->sheenColor_0.z));

#line 787
    float _S224 = hi_1->sheenRough_0;
    (&s_4)->sheenAlpha_0 = hi_1->sheenRough_0 * hi_1->sheenRough_0;
    if(_S223 > 0.0f)
    {

#line 789
        float _S225 = sheenAlbedo_0((*woL_0).z, _S224, kernelContext_29);

#line 789
        _S218 = _S223 * _S225;

#line 789
    }
    else
    {

#line 789
        _S218 = 0.0f;

#line 789
    }

#line 789
    (&s_4)->sheenP_0 = _S218;
    return s_4;
}


#line 834
bool vcmIsPureSpecular_0(const Surface_0 thread* s_5)
{
    bool sharpBase_0 = (max(s_5->alphaX_2, s_5->alphaY_1)) < 0.0099999997764825821f;

#line 836
    bool sharpCoat_0;
    if((s_5->coat_1) <= 0.0f)
    {

#line 837
        sharpCoat_0 = true;

#line 837
    }
    else
    {

#line 837
        sharpCoat_0 = (s_5->coatAlpha_0) < 0.0099999997764825821f;

#line 837
    }

#line 837
    bool noDiffuse_0;
    if((s_5->metallic_2) >= 0.99900001287460327f)
    {

#line 838
        noDiffuse_0 = true;

#line 838
    }
    else
    {

#line 838
        noDiffuse_0 = (s_5->transmission_3) >= 0.99900001287460327f;

#line 838
    }
    bool noSheen_0 = (s_5->sheenP_0) <= 9.9999997473787516e-05f;
    if(sharpBase_0)
    {
    }
    else
    {

#line 840
        sharpCoat_0 = false;

#line 840
    }

#line 840
    if(sharpCoat_0)
    {

#line 840
        sharpCoat_0 = noDiffuse_0;

#line 840
    }
    else
    {

#line 840
        sharpCoat_0 = false;

#line 840
    }

#line 840
    if(sharpCoat_0)
    {

#line 840
        sharpCoat_0 = noSheen_0;

#line 840
    }
    else
    {

#line 840
        sharpCoat_0 = false;

#line 840
    }

#line 840
    return sharpCoat_0;
}


#line 327
bool vcmGuideEnabled_0(KernelContext_0 thread* kernelContext_30)
{

#line 327
    return (kernelContext_30->vcmParams_0[int(3)] & 8U) != 0U;
}


#line 87
float4 vcmLoadCaster_0(uint ci_0, KernelContext_0 thread* kernelContext_31)
{
    uint o_1 = kernelContext_31->vcmParams_0[int(19)] + ci_0 * 4U;
    return float4(kernelContext_31->vcmLightWeights_0[o_1], kernelContext_31->vcmLightWeights_0[o_1 + 1U], kernelContext_31->vcmLightWeights_0[o_1 + 2U], kernelContext_31->vcmLightWeights_0[o_1 + 3U]);
}


#line 292
float vcmDirLightPosPdf_0(float3 worldPos_0, float3 lightDir_0, KernelContext_0 thread* kernelContext_32)
{

#line 292
    float _S226 = vpf_0(4U, kernelContext_32);

#line 292
    float _S227 = vpf_0(5U, kernelContext_32);

#line 292
    float _S228 = vpf_0(6U, kernelContext_32);

    float3 sceneCenter_0 = float3(_S226, _S227, _S228);

#line 294
    float _S229 = vpf_0(7U, kernelContext_32);

    float fullDiskPdf_0 = 1.0f / (3.1415927410125732f * _S229 * _S229);

#line 296
    bool _S230 = vcmGuideEnabled_0(kernelContext_32);

#line 296
    uint casterCount_0;
    if(_S230)
    {

#line 297
        casterCount_0 = kernelContext_32->vcmParams_0[int(20)];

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
    if((dot(perpScene_0, perpScene_0)) <= (_S229 * _S229))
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
        float4 _S231 = vcmLoadCaster_0(ci_1, kernelContext_32);


        float3 dC_0 = worldPos_0 - _S231.xyz;
        float3 perpC_0 = dC_0 - lightDir_0 * float3(dot(dC_0, lightDir_0)) ;
        float _S232 = _S231.w;

#line 311
        if((dot(perpC_0, perpC_0)) <= (_S232 * _S232))
        {

#line 311
            casterPdfSum_0 = casterPdfSum_0 + 1.0f / (3.1415927410125732f * _S232 * _S232);

#line 311
        }

#line 306
        ci_1 = ci_1 + 1U;

#line 306
    }

#line 315
    return pdf_0 + 0.5f * (casterPdfSum_0 / float(casterCount_0));
}


#line 348 "shaders/include/pt_core.slang"
float iesFactor_0(uint po_0, float3 d_5, KernelContext_0 thread* kernelContext_33)
{
    float _S233 = dot(d_5, float3((as_type<float>((kernelContext_33->lights_0[po_0]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 2U])))));
    float _S234 = dot(d_5, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_5, float3((as_type<float>((kernelContext_33->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_33->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 353
    float ph_0;
    if((abs(_S233) + abs(_S234)) > 1.00000001168609742e-07f)
    {

#line 354
        ph_0 = degrees_0(atan2(_S234, _S233));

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

    uint _S235 = min(uint(th_0), 179U);
    uint _S236 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S235);

    uint t_2 = po_0 + 9U;
    uint _S237 = t_2 + _S236 * 181U + _S235;
    uint _S238 = t_2 + (_S236 + 1U) * 181U + _S235;
    return mix(mix((as_type<float>((kernelContext_33->lights_0[_S237]))), (as_type<float>((kernelContext_33->lights_0[_S237 + 1U]))), ft_0), mix((as_type<float>((kernelContext_33->lights_0[_S238]))), (as_type<float>((kernelContext_33->lights_0[_S238 + 1U]))), ft_0), ph_0 - float(_S236));
}


#line 213 "shaders/include/vcm_core.slang"
float vcmSpotLightDirPdf_0(float3 lightPos_0, float3 spotAxis_0, float cosOuter_0, float3 dir_5, KernelContext_0 thread* kernelContext_34)
{

    if((dot(spotAxis_0, dir_5)) < cosOuter_0)
    {

#line 217
        return 0.0f;
    }

#line 218
    float unifPdf_0 = 1.0f / (6.2831854820251465f * max(1.0f - cosOuter_0, 9.9999997473787516e-06f));

#line 218
    bool _S239 = vcmGuideEnabled_0(kernelContext_34);

#line 218
    uint casterCount_1;
    if(_S239)
    {

#line 219
        casterCount_1 = kernelContext_34->vcmParams_0[int(20)];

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
        float4 _S240 = vcmLoadCaster_0(ci_2, kernelContext_34);


        float3 toC_0 = _S240.xyz - lightPos_0;
        float d2_0 = dot(toC_0, toC_0);
        float _S241 = _S240.w;

#line 229
        float r2_1 = _S241 * _S241;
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
uint vcmGuideReadBase_0(KernelContext_0 thread* kernelContext_35)
{

#line 48
    return (kernelContext_35->vcmParams_0[int(2)] & 1U) * 4112U;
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
float vcmPointLightDirPdf_0(uint li_0, float3 lightPos_1, float3 dir_7, KernelContext_0 thread* kernelContext_36)
{

#line 94
    bool _S242 = vcmGuideEnabled_0(kernelContext_36);

#line 94
    uint casterCount_2;

    if(_S242)
    {

#line 96
        casterCount_2 = kernelContext_36->vcmParams_0[int(20)];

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
    uint _S243 = vcmGuideReadBase_0(kernelContext_36);

#line 97
    bool _S244 = vcmGuideEnabled_0(kernelContext_36);

#line 97
    bool _S245;

    if(_S244)
    {

#line 99
        _S245 = slot_0 < 14U;

#line 99
    }
    else
    {

#line 99
        _S245 = false;

#line 99
    }

#line 99
    uint histTotal_0;

#line 99
    if(_S245)
    {

#line 99
        histTotal_0 = *(kernelContext_36->vcmGuideHist_0+(_S243 + 4096U + slot_0));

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
        _S245 = !hasHist_0;

#line 102
    }
    else
    {

#line 102
        _S245 = false;

#line 102
    }

#line 102
    if(_S245)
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
            float4 _S246 = vcmLoadCaster_0(ci_3, kernelContext_36);


            float3 toC_1 = _S246.xyz - lightPos_1;
            float d2_1 = dot(toC_1, toC_1);
            float _S247 = _S246.w;

#line 118
            float r2_2 = _S247 * _S247;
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
        pdf_2 = pdf_2 + wHist_0 * (float(*(kernelContext_36->vcmGuideHist_0+(_S243 + slot_0 * 256U + vcmDirToGuideBin_0(dir_7)))) / float(histTotal_0)) * 20.371831893920898f;

#line 133
    }

#line 139
    return pdf_2;
}


#line 747 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_6, float tmax_0, KernelContext_0 thread* kernelContext_37)
{
    bool _S248 = kernelContext_37->params_0[int(81)] == 0U;

#line 749
    uint layer_0 = 0U;

#line 749
    float3 _S249 = o_2;

#line 749
    float _S250 = tmax_0;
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
        (&ray_1)->Origin_0 = _S249;
        (&ray_1)->Direction_0 = d_6;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S250;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_37->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 759
            bool _S251 = ((&q_2)->next());

#line 759
            if(_S251)
            {
            }
            else
            {

#line 759
                break;
            }

#line 759
        }
        uint _S252 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 760
        if(_S252 != 1U)
        {

#line 761
            return false;
        }

#line 762
        if(_S248)
        {

#line 763
            return true;
        }

#line 764
        uint _S253 = ((&q_2)->get_committed_instance_id());

#line 764
        uint _S254 = ((&q_2)->get_committed_primitive_id());

#line 764
        float2 _S255 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 764
        float _S256 = opacityAt_0(_S253, _S254, _S255, kernelContext_37);
        if(_S256 >= 1.0f)
        {

#line 766
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S249.x))) * 73856093U) ^ ((as_type<uint>((_S249.y))) * 19349663U)) ^ ((as_type<uint>((_S249.z))) * 83492791U)) ^ ((as_type<uint>((d_6.x))) * 2654435761U)) ^ ((as_type<uint>((d_6.y))) * 40503U)) ^ ((as_type<uint>((d_6.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S256)
        {

#line 775
            return true;
        }

#line 776
        float _S257 = ((&q_2)->get_committed_distance());

#line 776
        float adv_0 = _S257 + 9.9999997473787516e-05f;
        float3 _S258 = _S249 + d_6 * float3(adv_0) ;
        float _S259 = _S250 - adv_0;
        if(_S259 <= 0.0f)
        {

#line 780
            return false;
        }

#line 750
        layer_0 = layer_0 + 1U;

#line 750
        _S249 = _S258;

#line 750
        _S250 = _S259;

#line 750
    }

#line 782
    return true;
}


#line 245
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S260 = h_7.z;

#line 249
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S260 * _S260;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 232
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S261 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S262 = v_5.x;

#line 235
    float _S263 = v_5.y;

#line 235
    return 2.0f * _S261 / (_S261 + sqrt(ax_1 * ax_1 * _S262 * _S262 + ay_1 * ay_1 * _S263 * _S263 + _S261 * _S261));
}


#line 253
float3 schlick_0(float3 f0_0, float c_3)
{
    float m_0 = 1.0f - saturate(c_3);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 529
float3 multiscatterFactor_0(const Surface_0 thread* s_6, float cosO_3, KernelContext_0 thread* kernelContext_38)
{
    if(kernelContext_38->params_0[int(29)] == 0U)
    {

#line 532
        return float3(1.0f) ;
    }

#line 532
    float3 _S264 = s_6->albedo_3;

#line 532
    float _S265 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_6->alphaX_2 * s_6->alphaX_2 + s_6->alphaY_1 * s_6->alphaY_1)), kernelContext_38);

    return float3(1.0f)  + _S264 * float3((1.0f / max(_S265, 0.05000000074505806f) - 1.0f)) ;
}


#line 578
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


#line 504
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 588
Lobes_0 evalLobes_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_0, KernelContext_0 thread* kernelContext_39)
{
    float3 hh_0 = normalize(woL_1 + wiL_0);
    float _S266 = max(dot(woL_1, hh_0), 0.0f);

    float _S267 = woL_1.z;

#line 593
    float _S268 = 4.0f * _S267;

#line 593
    float core_0 = DAniso_0(hh_0, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(woL_1, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(wiL_0, s_7->alphaX_2, s_7->alphaY_1) / _S268;

#line 593
    float _S269 = s_7->transmission_3;

    thread Lobes_0 l_1;

#line 595
    float _S270 = s_7->metallic_2;

#line 595
    float3 _S271 = s_7->albedo_3;
    float3 _S272 = float3(s_7->metallic_2)  * schlick_0(s_7->albedo_3, _S266);

#line 596
    float3 _S273 = multiscatterFactor_0(s_7, _S267, kernelContext_39);
    float _S274 = 1.0f - _S270;

#line 597
    float _S275 = 1.0f - _S269;

#line 596
    (&l_1)->specular_1 = _S272 * _S273 * float3(core_0)  + float3((_S274 * (_S269 * fresnelDielectric_0(_S266, s_7->eta_1) * s_7->tComp_0 + _S275 * fresnelDielectric_0(_S266, s_7->ior_5)) * core_0)) ;

    float _S276 = wiL_0.z;

#line 598
    (&l_1)->diffuse_0 = float3((_S274 * _S275 * (1.0f - s_7->fSelEval_0)))  * _S271 * float3((_S276 / 3.1415927410125732f)) ;

#line 598
    float _S277 = s_7->sheenP_0;

    if((s_7->sheenP_0) > 0.0f)
    {

#line 600
        float3 _S278 = float3((1.0f - _S277)) ;

        (&l_1)->specular_1 = _S278 * (&l_1)->specular_1 + s_7->sheenColor_1 * float3(sheenCore_0(_S267, _S276, hh_0.z, s_7->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S278;

#line 600
    }

#line 600
    float _S279 = s_7->coat_1;

#line 605
    if((s_7->coat_1) > 0.0f)
    {

#line 605
        float3 _S280 = float3((1.0f - s_7->coatAtten_0)) ;



        (&l_1)->specular_1 = _S280 * (&l_1)->specular_1 + float3((_S279 * fresnelDielectric_0(_S266, 1.5f) * (D_0(hh_0.z, s_7->coatAlpha_0) * G1_0(_S267, s_7->coatAlpha_0) * G1_0(_S276, s_7->coatAlpha_0) / _S268))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S280;

#line 605
    }

#line 612
    return l_1;
}


#line 645
float3 evalReflective_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_1, KernelContext_0 thread* kernelContext_40)
{

#line 645
    Lobes_0 _S281 = evalLobes_0(s_8, woL_2, wiL_1, kernelContext_40);


    return _S281.specular_1 + _S281.diffuse_0;
}


#line 707
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_3, float3 wiL_2)
{
    float3 hh_1 = normalize(woL_3 + wiL_2);

    float _S282 = woL_3.z;

#line 711
    float _S283 = 4.0f * _S282;

    float _S284 = 1.0f - s_9->metallic_2;

#line 713
    float _S285 = 1.0f - s_9->transmission_3;
    float _S286 = wiL_2.z;
    float q_3 = (s_9->metallic_2 + _S284 * (s_9->transmission_3 * fresnelDielectric_0(max(dot(woL_3, hh_1), 0.0f), s_9->eta_1) + _S285 * s_9->fSel_0)) * (G1Aniso_0(woL_3, s_9->alphaX_2, s_9->alphaY_1) * DAniso_0(hh_1, s_9->alphaX_2, s_9->alphaY_1) / _S283) + _S284 * _S285 * (1.0f - s_9->fSel_0) * _S286 / 3.1415927410125732f;

#line 715
    float _S287 = s_9->sheenP_0;

#line 715
    float q_4;
    if((s_9->sheenP_0) > 0.0f)
    {

#line 716
        q_4 = (1.0f - _S287) * q_3 + _S287 * _S286 / 3.1415927410125732f;

#line 716
    }
    else
    {

#line 716
        q_4 = q_3;

#line 716
    }

    if((s_9->coat_1) > 0.0f)
    {

#line 718
        q_4 = (1.0f - s_9->coatP_0) * q_4 + s_9->coatP_0 * (G1_0(_S282, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / _S283);

#line 718
    }

#line 723
    return q_4;
}


#line 617
float3 evalTransmissive_0(const Surface_0 thread* s_10, float3 woL_4, float3 wiL_3)
{

#line 617
    float _S288 = s_10->transmission_3;

#line 617
    bool _S289;

    if((s_10->transmission_3) <= 0.0f)
    {

#line 619
        _S289 = true;

#line 619
    }
    else
    {

#line 619
        _S289 = (s_10->metallic_2) >= 1.0f;

#line 619
    }

#line 619
    if(_S289)
    {

#line 619
        _S289 = true;

#line 619
    }
    else
    {

#line 619
        _S289 = (s_10->alpha_2) < 0.0020000000949949026f;

#line 619
    }

#line 619
    if(_S289)
    {

#line 619
        _S289 = true;

#line 619
    }
    else
    {

#line 619
        _S289 = (wiL_3.z) >= 0.0f;

#line 619
    }

#line 619
    if(_S289)
    {

#line 620
        return float3(0.0f) ;
    }

#line 620
    float _S290 = s_10->eta_1;
    if((abs(s_10->eta_1 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 622
        return float3(0.0f) ;
    }

#line 623
    float3 ht_0 = - (woL_4 + float3(_S290)  * wiL_3);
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

    float vh_0 = dot(woL_4, ht_2);
    float lh_0 = dot(wiL_3, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 632
        _S289 = true;

#line 632
    }
    else
    {

#line 632
        _S289 = lh_0 >= 0.0f;

#line 632
    }

#line 632
    if(_S289)
    {

#line 633
        return float3(0.0f) ;
    }

#line 634
    float denom_0 = vh_0 + _S290 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 637
        return float3(0.0f) ;
    }



    return s_10->albedo_3 * float3(((1.0f - s_10->metallic_2) * _S288 * (1.0f - s_10->sheenP_0) * (1.0f - s_10->coatAtten_0) * s_10->tComp_0 * (vh_0 * abs(lh_0) / max(woL_4.z, 9.9999997473787516e-05f) * ((1.0f - fresnelDielectric_0(vh_0, _S290)) * DAniso_0(ht_2, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(woL_4, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(wiL_3, s_10->alphaX_2, s_10->alphaY_1)) / denom2_0))) ;
}


#line 448
uint sampleAlias_0(float device* table_0, uint base_1, uint n_5, float u_3)
{
    float x_5 = u_3 * float(n_5);
    uint _S291 = min(uint(x_5), n_5 - 1U);

    uint _S292 = base_1 + 2U * _S291;

#line 453
    uint _S293;

#line 453
    if((x_5 - float(_S291)) < table_0[_S292])
    {

#line 453
        _S293 = _S291;

#line 453
    }
    else
    {

#line 453
        _S293 = (as_type<uint>((table_0[_S292 + 1U])));

#line 453
    }

#line 453
    return _S293;
}

float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_3, float3 thread* le_2, KernelContext_0 thread* kernelContext_41)
{
    uint w_4 = kernelContext_41->params_0[int(24)];
    uint h_8 = kernelContext_41->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_41->envMarginal_0, 0U, h_8, u1_0);
    uint i_7 = sampleAlias_0(kernelContext_41->envCond_0, j_4 * w_4 * 2U, w_4, u2_0);
    float phi_2 = ((float(i_7) + u3_0) / float(w_4) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 464
    float3 _S294 = envTexel_0(i_7, j_4, kernelContext_41);
    *le_2 = _S294;
    float _S295 = lum_0(_S294);

#line 466
    float _S296 = pf_0(26U, kernelContext_41);

#line 466
    *pdf_3 = _S295 * _S296;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 378 "shaders/include/vcm_core.slang"
float3 vcmOctDecode_0(uint e_0)
{


    float2 f_0 = float2(float(int(e_0 << 16U) >> 16U), float(int(e_0) >> 16U)) * float2(3.0518509447574615e-05f) ;
    float _S297 = f_0.x;

#line 383
    float _S298 = f_0.y;

#line 383
    float _S299 = 1.0f - abs(_S297) - abs(_S298);

#line 383
    thread float3 n_6 = float3(_S297, _S298, _S299);
    if(_S299 < 0.0f)
    {

#line 384
        float _S300;

        if((n_6.x) >= 0.0f)
        {

#line 386
            _S300 = 1.0f;

#line 386
        }
        else
        {

#line 386
            _S300 = -1.0f;

#line 386
        }

#line 386
        float _S301;

#line 386
        if((n_6.y) >= 0.0f)
        {

#line 386
            _S301 = 1.0f;

#line 386
        }
        else
        {

#line 386
            _S301 = -1.0f;

#line 386
        }
        n_6.xy = (float2(1.0f)  - abs(n_6.yx)) * float2(_S300, _S301);

#line 384
    }

#line 389
    return normalize(n_6);
}


#line 397
float2 vcmUnpackHalf2_0(uint u_4)
{
    return float2((float(as_type<half>((ushort)((u_4 & 65535U))))), (float(as_type<half>((ushort)((u_4 >> 16U))))));
}


#line 411
struct VcmLightVertex_0
{
    float3 pos_0;
    uint pathLen_2;
    uint flags_0;
    uint matIdx_2;
    float4 thr_1;
    float dVCM_0;
    float dVC_0;
    float dVM_0;
    float lambdaHero_0;
    float3 wo_1;
    float3 ns_3;
    float3 ng_4;
    float3 albedo_4;
    float rough_3;
    float metallic_3;
    float ior_6;
    float coat_2;
    float coatRough_1;
    uint guideKey_0;
};


#line 459
VcmLightVertex_0 vcmLoadLightVertex_0(uint idx_0, KernelContext_0 thread* kernelContext_42)
{
    uint o_3 = idx_0 * 20U;
    thread VcmLightVertex_0 v_6;
    (&v_6)->pos_0 = float3((as_type<float>((*(kernelContext_42->vcmLightVerts_0+o_3)))), (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 1U))))), (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 2U))))));
    uint device* _S302 = kernelContext_42->vcmLightVerts_0+(o_3 + 3U);
    (&v_6)->pathLen_2 = (*_S302) & 255U;
    (&v_6)->flags_0 = ((*_S302) >> 8U) & 255U;
    (&v_6)->matIdx_2 = (*_S302) >> 16U;
    (&v_6)->thr_1 = float4((as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 4U))))), (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 5U))))), (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 6U))))), (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 7U))))));

#line 474
    (&v_6)->dVCM_0 = (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 8U)))));
    (&v_6)->dVC_0 = (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 9U)))));
    (&v_6)->dVM_0 = (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 10U)))));
    (&v_6)->lambdaHero_0 = (as_type<float>((*(kernelContext_42->vcmLightVerts_0+(o_3 + 11U)))));
    (&v_6)->wo_1 = vcmOctDecode_0(*(kernelContext_42->vcmLightVerts_0+(o_3 + 12U)));
    (&v_6)->ns_3 = vcmOctDecode_0(*(kernelContext_42->vcmLightVerts_0+(o_3 + 13U)));
    (&v_6)->ng_4 = vcmOctDecode_0(*(kernelContext_42->vcmLightVerts_0+(o_3 + 14U)));
    float2 rg_0 = vcmUnpackHalf2_0(*(kernelContext_42->vcmLightVerts_0+(o_3 + 15U)));
    float2 br_0 = vcmUnpackHalf2_0(*(kernelContext_42->vcmLightVerts_0+(o_3 + 16U)));
    float2 mi_2 = vcmUnpackHalf2_0(*(kernelContext_42->vcmLightVerts_0+(o_3 + 17U)));
    float2 cc_0 = vcmUnpackHalf2_0(*(kernelContext_42->vcmLightVerts_0+(o_3 + 18U)));
    (&v_6)->albedo_4 = float3(rg_0.x, rg_0.y, br_0.x);
    (&v_6)->rough_3 = br_0.y;
    (&v_6)->metallic_3 = mi_2.x;
    (&v_6)->ior_6 = mi_2.y;
    (&v_6)->coat_2 = cc_0.x;
    (&v_6)->coatRough_1 = cc_0.y;
    (&v_6)->guideKey_0 = *(kernelContext_42->vcmLightVerts_0+(o_3 + 19U));
    return v_6;
}


#line 794
Surface_0 vcmMakeLightVertSurface_0(const VcmLightVertex_0 thread* lv_0, float3 woCamW_0, float3 thread* T_2, float3 thread* B_2, float3 thread* woCamL_0, KernelContext_0 thread* kernelContext_43)
{

#line 794
    float3 _S303 = lv_0->ns_3;

    basis_0(lv_0->ns_3, T_2, B_2);
    *woCamL_0 = float3(dot(woCamW_0, *T_2), dot(woCamW_0, *B_2), max(dot(woCamW_0, _S303), 9.9999997473787516e-05f));
    bool outside_3 = ((lv_0->flags_0) & 4U) != 0U;
    uint mi_3 = lv_0->matIdx_2 * 44U;

#line 799
    float _S304 = lv_0->rough_3;
    float _S305 = max(lv_0->rough_3 * lv_0->rough_3, 0.0010000000474974513f);
    float transmission_4 = clamp(kernelContext_43->materials_0[mi_3 + 8U], 0.0f, 1.0f);
    thread Surface_0 s_11;
    (&s_11)->albedo_3 = lv_0->albedo_4;
    (&s_11)->metallic_2 = lv_0->metallic_3;
    (&s_11)->alpha_2 = _S305;
    (&s_11)->alphaX_2 = _S305;
    (&s_11)->alphaY_1 = _S305;
    (&s_11)->transmission_3 = transmission_4;

#line 808
    float _S306 = lv_0->ior_6;
    (&s_11)->ior_5 = lv_0->ior_6;

#line 809
    float _S307;
    if(outside_3)
    {

#line 810
        _S307 = _S306;

#line 810
    }
    else
    {

#line 810
        _S307 = 1.0f / _S306;

#line 810
    }

#line 810
    (&s_11)->eta_1 = _S307;
    (&s_11)->fSel_0 = fresnelDielectric_0((*woCamL_0).z, _S306);

#line 811
    bool _S308;
    if(kernelContext_43->params_0[int(29)] != 0U)
    {

#line 812
        _S308 = transmission_4 < 1.0f;

#line 812
    }
    else
    {

#line 812
        _S308 = false;

#line 812
    }
    if(_S308)
    {

#line 813
        float _S309 = ggxAlbedo_0((*woCamL_0).z, _S305, kernelContext_43);

#line 813
        _S307 = (&s_11)->fSel_0 * _S309;

#line 813
    }
    else
    {

#line 813
        _S307 = (&s_11)->fSel_0;

#line 813
    }

#line 812
    (&s_11)->fSelEval_0 = _S307;


    (&s_11)->tComp_0 = 1.0f;
    if(kernelContext_43->params_0[int(29)] != 0U)
    {

#line 816
        _S308 = transmission_4 > 0.0f;

#line 816
    }
    else
    {

#line 816
        _S308 = false;

#line 816
    }

#line 816
    if(_S308)
    {

#line 816
        _S308 = _S304 > 0.0f;

#line 816
    }
    else
    {

#line 816
        _S308 = false;

#line 816
    }

#line 816
    if(_S308)
    {

#line 816
        float _S310 = dielectricAlbedo_0((*woCamL_0).z, _S304, _S306, outside_3, kernelContext_43);
        (&s_11)->tComp_0 = 1.0f / max(_S310, 0.10000000149011612f);

#line 816
    }

    (&s_11)->coat_1 = lv_0->coat_2;
    (&s_11)->coatAlpha_0 = max(lv_0->coatRough_1 * lv_0->coatRough_1, 0.0010000000474974513f);

    (&s_11)->coatP_0 = lv_0->coat_2 * fresnelDielectric_0((*woCamL_0).z, 1.5f);
    if(kernelContext_43->params_0[int(29)] != 0U)
    {

#line 822
        _S308 = ((&s_11)->coat_1) > 0.0f;

#line 822
    }
    else
    {

#line 822
        _S308 = false;

#line 822
    }
    if(_S308)
    {

#line 823
        float _S311 = ggxAlbedo_0((*woCamL_0).z, (&s_11)->coatAlpha_0, kernelContext_43);

#line 823
        _S307 = (&s_11)->coatP_0 * _S311;

#line 823
    }
    else
    {

#line 823
        _S307 = (&s_11)->coatP_0;

#line 823
    }

#line 822
    (&s_11)->coatAtten_0 = _S307;

#line 822
    float3 _S312;


    if(outside_3)
    {

#line 825
        _S312 = float3(kernelContext_43->materials_0[mi_3 + 18U], kernelContext_43->materials_0[mi_3 + 19U], kernelContext_43->materials_0[mi_3 + 20U]);

#line 825
    }
    else
    {

#line 825
        _S312 = float3(0.0f) ;

#line 825
    }

#line 825
    (&s_11)->sheenColor_1 = _S312;
    float _S313 = max(_S312.x, max(_S312.y, _S312.z));
    float _S314 = max(kernelContext_43->materials_0[mi_3 + 17U], 0.070000000298023224f);
    (&s_11)->sheenAlpha_0 = _S314 * _S314;
    if(_S313 > 0.0f)
    {

#line 829
        float _S315 = sheenAlbedo_0((*woCamL_0).z, _S314, kernelContext_43);

#line 829
        _S307 = _S313 * _S315;

#line 829
    }
    else
    {

#line 829
        _S307 = 0.0f;

#line 829
    }

#line 829
    (&s_11)->sheenP_0 = _S307;
    return s_11;
}


#line 49
uint vcmGuideWriteBase_0(KernelContext_0 thread* kernelContext_44)
{

#line 49
    return ((kernelContext_44->vcmParams_0[int(2)] + 1U) & 1U) * 4112U;
}


#line 71
void vcmRecordGuideFeedback_0(uint guideKey_1, float3 contrib_0, KernelContext_0 thread* kernelContext_45)
{

#line 71
    bool _S316 = vcmGuideEnabled_0(kernelContext_45);

    if(!_S316)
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
    bool _S317;
    if(l_2 <= 9.99999997475242708e-07f)
    {

#line 79
        _S317 = true;

#line 79
    }
    else
    {

#line 79
        _S317 = isnan(l_2);

#line 79
    }

#line 79
    if(_S317)
    {

#line 79
        _S317 = true;

#line 79
    }
    else
    {

#line 79
        _S317 = isinf(l_2);

#line 79
    }

#line 79
    if(_S317)
    {

#line 80
        return;
    }

#line 81
    uint bin_0 = guideKey_1 & 255U;
    uint score_0 = clamp(uint(l_2 * 32.0f) + 1U, 1U, 512U);

#line 82
    uint _S318 = vcmGuideWriteBase_0(kernelContext_45);
    uint _S319 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_45->vcmGuideHist_0+(_S318 + slot_1 * 256U + bin_0))), score_0, memory_order_relaxed);
    return;
}


#line 41
uint vcmCellHash_0(int3 cell_0)
{

    return (((uint(cell_0.x) * 73856093U) ^ (uint(cell_0.y) * 19349663U)) ^ (uint(cell_0.z) * 83492791U)) & 262143U;
}


#line 280 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_2, float ax_2, float ay_2, float u1_1, float u2_1)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_2.x, ay_2 * wo_2.y, wo_2.z));
    float _S320 = vh_1.x;

#line 283
    float _S321 = vh_1.y;

#line 283
    float lensq_0 = _S320 * _S320 + _S321 * _S321;

#line 283
    float3 t1_0;
    if(lensq_0 > 0.0f)
    {

#line 284
        t1_0 = float3(- _S321, _S320, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 284
    }
    else
    {

#line 284
        t1_0 = float3(1.0f, 0.0f, 0.0f);

#line 284
    }

    float r_3 = sqrt(u1_1);
    float phi_3 = 6.2831854820251465f * u2_1;
    float a_5 = r_3 * cos(phi_3);

    float s_12 = 0.5f * (1.0f + vh_1.z);
    float _S322 = 1.0f - a_5 * a_5;

#line 291
    float b_1 = (1.0f - s_12) * sqrt(_S322) + s_12 * (r_3 * sin(phi_3));
    float3 nh_0 = float3(a_5)  * t1_0 + float3(b_1)  * cross(vh_1, t1_0) + float3(sqrt(max(0.0f, _S322 - b_1 * b_1)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_3, float alpha_6, float u1_2, float u2_2)
{
    return sampleVndfAniso_0(wo_3, alpha_6, alpha_6, u1_2, u2_2);
}


#line 218
float3 cosineLocal_0(float u1_3, float u2_3)
{
    float r_4 = sqrt(u1_3);
    float phi_4 = 6.2831854820251465f * u2_3;
    return float3(r_4 * cos(phi_4), r_4 * sin(phi_4), sqrt(max(0.0f, 1.0f - u1_3)));
}


#line 845 "shaders/include/vcm_core.slang"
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

VcmBsdfSample_0 vcmSampleBsdf_0(const VcmHitInfo_0 thread* hi_2, float3 woW_1, bool isLightPath_0, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_46)
{
    float3 _S323 = float3(0.0f) ;

#line 860
    thread VcmBsdfSample_0 res_0;

#line 860
    (&res_0)->ok_0 = false;

#line 860
    (&res_0)->wiWorld_0 = _S323;

#line 860
    (&res_0)->weight_0 = _S323;

#line 860
    (&res_0)->pdfFwd_0 = 0.0f;

#line 860
    (&res_0)->pdfRev_0 = 0.0f;

#line 860
    (&res_0)->cosOut_1 = 0.0f;

#line 860
    (&res_0)->isDelta_0 = false;

#line 860
    (&res_0)->refracted_0 = false;

#line 860
    (&res_0)->lobeCls_0 = 0U;
    thread float3 woL_5;

#line 861
    Surface_0 _S324 = vcmMakeSurface_0(hi_2, woW_1, &woL_5, kernelContext_46);

    float coatF_0 = fresnelDielectric_0(woL_5.z, 1.5f);
    float coatBaseScale_0 = (1.0f - _S324.coatAtten_0) / max(1.0f - _S324.coatP_0, 9.9999997473787516e-05f);
    float diffMsScale_0 = (1.0f - _S324.fSelEval_0) / max(1.0f - _S324.fSel_0, 9.9999997473787516e-05f);

#line 865
    float uc_0;

    if((_S324.coat_1) > 0.0f)
    {

#line 867
        float _S325 = Rng_next_0(rng_2);

#line 867
        uc_0 = _S325;

#line 867
    }
    else
    {

#line 867
        uc_0 = 1.0f;

#line 867
    }

#line 867
    float us_0;
    if((_S324.sheenP_0) > 0.0f)
    {

#line 868
        float _S326 = Rng_next_0(rng_2);

#line 868
        us_0 = _S326;

#line 868
    }
    else
    {

#line 868
        us_0 = 1.0f;

#line 868
    }
    float lobe_0 = Rng_next_0(rng_2);
    float u1_4 = Rng_next_0(rng_2);
    float u2_4 = Rng_next_0(rng_2);
    float u3_1 = Rng_next_0(rng_2);

#line 872
    float pdfFwd_1;

#line 872
    bool ok_1;

#line 872
    bool refracted_1;

#line 872
    float3 wiL_4;

#line 872
    float3 w_5;

#line 872
    uint lobeCls_1;

#line 880
    if(uc_0 < (_S324.coatP_0))
    {
        float3 h_9 = sampleVndf_0(woL_5, _S324.coatAlpha_0, u1_4, u2_4);
        float woh_0 = dot(woL_5, h_9);
        float3 wiL_5 = float3((2.0f * woh_0))  * h_9 - woL_5;
        float _S327 = wiL_5.z;
        float3 _S328 = float3((fresnelDielectric_0(woh_0, 1.5f) / max(coatF_0, 9.9999997473787516e-06f) * G1_0(max(_S327, 0.0f), _S324.coatAlpha_0))) ;

#line 886
        ok_1 = _S327 > 0.0f;

#line 886
        wiL_4 = wiL_5;

#line 886
        refracted_1 = false;

#line 886
        lobeCls_1 = 1U;

#line 886
        w_5 = _S328;

#line 880
    }
    else
    {

#line 888
        if(us_0 < (_S324.sheenP_0))
        {
            float3 wiL_6 = cosineLocal_0(u1_4, u2_4);

            float _S329 = wiL_6.z;

#line 892
            float3 _S330 = _S324.sheenColor_1 * float3(sheenCore_0(woL_5.z, _S329, normalize(woL_5 + wiL_6).z, _S324.sheenAlpha_0))  * float3(3.1415927410125732f)  / float3(max(_S329 * _S324.sheenP_0, 9.99999997475242708e-07f))  * float3(coatBaseScale_0) ;

#line 892
            ok_1 = true;

#line 892
            wiL_4 = wiL_6;

#line 892
            refracted_1 = false;

#line 892
            lobeCls_1 = 1U;

#line 892
            w_5 = _S330;

#line 888
        }
        else
        {



            if(lobe_0 < (_S324.metallic_2))
            {
                float3 h_10 = sampleVndfAniso_0(woL_5, _S324.alphaX_2, _S324.alphaY_1, u1_4, u2_4);
                float woh_1 = dot(woL_5, h_10);
                float3 wiL_7 = float3((2.0f * woh_1))  * h_10 - woL_5;
                bool _S331 = (wiL_7.z) > 0.0f;
                float3 _S332 = schlick_0(_S324.albedo_3, woh_1);

#line 900
                float _S333 = woL_5.z;

#line 900
                thread Surface_0 _S334 = _S324;

#line 900
                float3 _S335 = multiscatterFactor_0(&_S334, _S333, kernelContext_46);

#line 900
                float3 _S336 = _S332 * _S335 * float3(G1Aniso_0(wiL_7, _S324.alphaX_2, _S324.alphaY_1))  * float3(coatBaseScale_0) ;

#line 900
                ok_1 = _S331;

#line 900
                wiL_4 = wiL_7;

#line 900
                refracted_1 = false;

#line 900
                lobeCls_1 = 1U;

#line 900
                w_5 = _S336;

#line 894
            }
            else
            {

#line 902
                if(lobe_0 < (_S324.metallic_2 + (1.0f - _S324.metallic_2) * _S324.transmission_3))
                {
                    float3 h_11 = sampleVndfAniso_0(woL_5, _S324.alphaX_2, _S324.alphaY_1, u1_4, u2_4);
                    float woh_2 = dot(woL_5, h_11);
                    if(u3_1 < (fresnelDielectric_0(woh_2, _S324.eta_1)))
                    {
                        float3 wiL_8 = float3((2.0f * woh_2))  * h_11 - woL_5;

                        float3 _S337 = float3((G1Aniso_0(wiL_8, _S324.alphaX_2, _S324.alphaY_1) * _S324.tComp_0 * coatBaseScale_0)) ;

#line 910
                        ok_1 = (wiL_8.z) > 0.0f;

#line 910
                        wiL_4 = wiL_8;

#line 910
                        refracted_1 = false;

#line 910
                        lobeCls_1 = 1U;

#line 910
                        w_5 = _S337;

#line 906
                    }
                    else
                    {

#line 914
                        float r_5 = 1.0f / _S324.eta_1;
                        float _S338 = r_5 * r_5;

#line 915
                        float k_1 = 1.0f - _S338 * (1.0f - woh_2 * woh_2);
                        float3 wiL_9 = - woL_5 * float3(r_5)  + float3((r_5 * woh_2 - sqrt(max(k_1, 0.0f))))  * h_11;
                        if((wiL_9.z) < 0.0f)
                        {

#line 917
                            ok_1 = k_1 > 0.0f;

#line 917
                        }
                        else
                        {

#line 917
                            ok_1 = false;

#line 917
                        }

#line 922
                        if(isLightPath_0)
                        {

#line 922
                            pdfFwd_1 = 1.0f;

#line 922
                        }
                        else
                        {

#line 922
                            pdfFwd_1 = _S338;

#line 922
                        }
                        float3 _S339 = _S324.albedo_3 * float3(G1Aniso_0(wiL_9, _S324.alphaX_2, _S324.alphaY_1))  * float3(pdfFwd_1)  * float3(_S324.tComp_0)  * float3(coatBaseScale_0) ;

#line 923
                        wiL_4 = wiL_9;

#line 923
                        refracted_1 = true;

#line 923
                        lobeCls_1 = 2U;

#line 923
                        w_5 = _S339;

#line 906
                    }

#line 902
                }
                else
                {

#line 926
                    if(u3_1 < (_S324.fSel_0))
                    {
                        float3 h_12 = sampleVndfAniso_0(woL_5, _S324.alphaX_2, _S324.alphaY_1, u1_4, u2_4);
                        float woh_3 = dot(woL_5, h_12);
                        float3 wiL_10 = float3((2.0f * woh_3))  * h_12 - woL_5;

                        float3 _S340 = float3((fresnelDielectric_0(woh_3, _S324.ior_5) / max(_S324.fSel_0, 9.9999997473787516e-06f) * G1Aniso_0(wiL_10, _S324.alphaX_2, _S324.alphaY_1) * coatBaseScale_0)) ;

#line 932
                        ok_1 = (wiL_10.z) > 0.0f;

#line 932
                        wiL_4 = wiL_10;

#line 932
                        lobeCls_1 = 1U;

#line 932
                        w_5 = _S340;

#line 926
                    }
                    else
                    {

#line 936
                        float3 _S341 = cosineLocal_0(u1_4, u2_4);
                        float3 _S342 = _S324.albedo_3 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 937
                        ok_1 = true;

#line 937
                        wiL_4 = _S341;

#line 937
                        lobeCls_1 = 0U;

#line 937
                        w_5 = _S342;

#line 926
                    }

#line 926
                    refracted_1 = false;

#line 902
                }

#line 894
            }

#line 888
        }

#line 880
    }

#line 941
    if(!ok_1)
    {

#line 942
        return res_0;
    }
    float _S343 = wiL_4.z;

#line 944
    float3 _S344 = hi_2->n_3;

#line 944
    float3 wiWorld_1 = normalize(float3(wiL_4.x)  * hi_2->T_0 + float3(wiL_4.y)  * hi_2->B_0 + float3(_S343)  * hi_2->n_3);

#line 944
    float3 _S345 = hi_2->ng_2;
    float side_0 = dot(wiWorld_1, hi_2->ng_2);
    if(refracted_1)
    {

#line 946
        ok_1 = side_0 >= 0.0f;

#line 946
    }
    else
    {

#line 946
        ok_1 = side_0 <= 0.0f;

#line 946
    }

#line 946
    if(ok_1)
    {

#line 947
        return res_0;
    }

#line 947
    thread Surface_0 _S346 = _S324;

#line 947
    bool _S347 = vcmIsPureSpecular_0(&_S346);

#line 947
    bool isDelta_1;


    if(refracted_1)
    {

#line 950
        isDelta_1 = true;

#line 950
    }
    else
    {

#line 950
        isDelta_1 = _S347;

#line 950
    }
    float _S348 = max(abs(_S343), 9.9999997473787516e-05f);

#line 951
    float pdfRev_1;



    if(!isDelta_1)
    {

#line 955
        thread Surface_0 _S349 = _S324;

#line 955
        float _S350 = reflectivePdf_0(&_S349, woL_5, wiL_4);

        float _S351 = max(_S350, 9.99999997475242708e-07f);
        thread float3 revWoL_0;

#line 958
        Surface_0 _S352 = vcmMakeSurface_0(hi_2, wiWorld_1, &revWoL_0, kernelContext_46);

#line 958
        thread Surface_0 _S353 = _S352;

#line 958
        float _S354 = reflectivePdf_0(&_S353, revWoL_0, woL_5);

        float _S355 = max(_S354, 9.99999997475242708e-07f);

        if(isLightPath_0)
        {

#line 962
            thread Surface_0 _S356 = _S352;

#line 962
            float3 _S357 = evalReflective_0(&_S356, revWoL_0, woL_5, kernelContext_46);

#line 962
            w_5 = _S357 / float3(_S351)  * float3((abs(side_0) / max(abs(dot(woW_1, _S345)), 9.9999997473787516e-05f))) ;

#line 962
        }

#line 962
        pdfFwd_1 = _S351;

#line 962
        pdfRev_1 = _S355;

#line 955
    }
    else
    {

#line 972
        if(isLightPath_0)
        {

#line 972
            w_5 = w_5 * float3(clamp(abs(dot(woW_1, _S344)) * abs(side_0) / max(abs(dot(woW_1, _S345)) * abs(dot(wiWorld_1, _S344)), 9.9999997473787516e-05f), 0.0f, 4.0f)) ;

#line 972
        }

#line 972
        pdfFwd_1 = 1.0f;

#line 972
        pdfRev_1 = 1.0f;

#line 955
    }

#line 981
    (&res_0)->ok_0 = true;
    (&res_0)->wiWorld_0 = wiWorld_1;
    (&res_0)->weight_0 = w_5;
    (&res_0)->pdfFwd_0 = pdfFwd_1;
    (&res_0)->pdfRev_0 = pdfRev_1;
    (&res_0)->cosOut_1 = _S348;
    (&res_0)->isDelta_0 = isDelta_1;
    (&res_0)->refracted_0 = refracted_1;
    (&res_0)->lobeCls_0 = lobeCls_1;
    return res_0;
}


#line 403
struct VcmMisState_0
{
    float dVCM_1;
    float dVC_1;
    float dVM_1;
};


#line 9 "shaders/vcm_camera_trace.slang"
[[kernel]] void vcm_camera_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* vcmParams_1 [[buffer(20)]], uint device* vcmLightPaths_1 [[buffer(22)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* vcmLightWeights_1 [[buffer(25)]], uint device* vcmGuideHist_1 [[buffer(28)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* vcmLightVerts_1 [[buffer(21)]], uint device* vcmGridCounts_1 [[buffer(26)]], uint device* vcmGridSorted_1 [[buffer(27)]], float device* accum_1 [[buffer(8)]])
{

#line 9
    float3 radiance_0;

#line 9
    bool _S358;

#line 9
    bool _S359;

#line 9
    bool _S360;

#line 9
    float directPdfW_1;

#line 9
    float3 liRad_0;

#line 9
    thread KernelContext_0 kernelContext_47;

#line 9
    (&kernelContext_47)->params_0 = params_1;

#line 9
    (&kernelContext_47)->vcmParams_0 = vcmParams_1;

#line 9
    (&kernelContext_47)->vcmLightPaths_0 = vcmLightPaths_1;

#line 9
    (&kernelContext_47)->scene_0 = scene_1;

#line 9
    (&kernelContext_47)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_47)->instances_0 = instances_1;

#line 9
    (&kernelContext_47)->materials_0 = materials_1;

#line 9
    (&kernelContext_47)->indices_0 = indices_1;

#line 9
    (&kernelContext_47)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_47)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_47)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_47)->positions_0 = positions_1;

#line 9
    (&kernelContext_47)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_47)->lights_0 = lights_1;

#line 9
    (&kernelContext_47)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_47)->vcmLightWeights_0 = vcmLightWeights_1;

#line 9
    (&kernelContext_47)->vcmGuideHist_0 = vcmGuideHist_1;

#line 9
    (&kernelContext_47)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_47)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_47)->envCond_0 = envCond_1;

#line 9
    (&kernelContext_47)->vcmLightVerts_0 = vcmLightVerts_1;

#line 9
    (&kernelContext_47)->vcmGridCounts_0 = vcmGridCounts_1;

#line 9
    (&kernelContext_47)->vcmGridSorted_0 = vcmGridSorted_1;

#line 9
    (&kernelContext_47)->accum_0 = accum_1;

    uint w_6 = params_1[int(0)];
    uint h_13 = params_1[int(1)];
    uint _S361 = tid_0.x;

#line 13
    bool hasBg_0;

#line 13
    if(_S361 >= w_6)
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
    uint _S362 = tid_0.y;

#line 16
    uint pixel_1 = _S362 * w_6 + _S361;
    uint iteration_0 = (&kernelContext_47)->vcmParams_0[int(2)];
    uint _S363 = (&kernelContext_47)->params_0[int(7)];
    uint lightPathCount_0 = (&kernelContext_47)->vcmParams_0[int(0)];

#line 19
    float _S364 = vpf_0(8U, &kernelContext_47);

#line 19
    float _S365 = vpf_0(9U, &kernelContext_47);

#line 19
    float _S366 = vpf_0(10U, &kernelContext_47);

#line 19
    float _S367 = vpf_0(11U, &kernelContext_47);

#line 19
    float _S368 = vpf_0(12U, &kernelContext_47);

#line 19
    float _S369 = vpf_0(13U, &kernelContext_47);

#line 19
    float _S370 = vpf_0(14U, &kernelContext_47);

#line 19
    float _S371 = vpf_0(15U, &kernelContext_47);

#line 28
    uint _S372 = (&kernelContext_47)->vcmParams_0[int(16)];

#line 28
    float _S373 = vpf_0(18U, &kernelContext_47);

#line 28
    float _S374 = vpf_0(24U, &kernelContext_47);

#line 28
    float _S375 = vpf_0(26U, &kernelContext_47);

#line 28
    float _S376 = vpf_0(7U, &kernelContext_47);

#line 28
    bool _S377 = vcmVcEnabled_0(&kernelContext_47);

#line 28
    bool _S378 = vcmVmEnabled_0(&kernelContext_47);

#line 28
    bool _S379 = vcmLtEnabled_0(&kernelContext_47);

#line 28
    PathState_0 _S380 = generatePathFor_0(_S361, _S362, iteration_0, &kernelContext_47);

#line 42
    float3 _S381 = float3(1.0f) ;
    thread Rng_0 rng_3;
    (&rng_3)->state_0 = _S380.rng_0;

#line 44
    float _S382 = vcmCameraRayPdfW_0(_S380.dir_0, &kernelContext_47);



    thread VcmMisState_0 mis_0;

#line 48
    float pEnvNee_1;
    if(_S379)
    {

#line 49
        pEnvNee_1 = vcmMis_0(float(lightPathCount_0) / max(_S382, 9.999999960041972e-13f));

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

#line 57
    float3 _S383 = float3(0.0f) ;


    bool _S384 = lightPathCount_0 > 0U;

#line 60
    uint pairedPath_0;

#line 60
    if(_S384)
    {

#line 60
        uint _S385 = pixel_1 % lightPathCount_0;

#line 60
        pairedPath_0 = _S385;

#line 60
    }
    else
    {

#line 60
        pairedPath_0 = 0U;

#line 60
    }
    if(_S377)
    {

#line 61
        hasBg_0 = _S384;

#line 61
    }
    else
    {

#line 61
        hasBg_0 = false;

#line 61
    }

#line 61
    uint _S386;

#line 61
    if(hasBg_0)
    {

#line 61
        _S386 = *((&kernelContext_47)->vcmLightPaths_0+2U * pairedPath_0);

#line 61
    }
    else
    {

#line 61
        _S386 = 0U;

#line 61
    }
    if(_S377)
    {

#line 62
        hasBg_0 = _S384;

#line 62
    }
    else
    {

#line 62
        hasBg_0 = false;

#line 62
    }

#line 62
    if(hasBg_0)
    {

#line 62
        pairedPath_0 = *((&kernelContext_47)->vcmLightPaths_0+(2U * pairedPath_0 + 1U));

#line 62
    }
    else
    {

#line 62
        pairedPath_0 = 0U;

#line 62
    }

    uint emitterCount_1 = (&kernelContext_47)->params_0[int(23)];

#line 64
    float _S387 = pf_0(20U, &kernelContext_47);

#line 64
    float _S388 = pf_0(21U, &kernelContext_47);

#line 64
    float _S389 = pf_0(22U, &kernelContext_47);
    float3 sky_1 = float3(_S387, _S388, _S389);
    bool hasEnv_1 = (&kernelContext_47)->params_0[int(24)] > 0U;
    if(hasEnv_1)
    {

#line 67
        hasBg_0 = true;

#line 67
    }
    else
    {

#line 67
        hasBg_0 = any(sky_1 > (float3(0.0f) ));

#line 67
    }
    if(hasBg_0)
    {

#line 68
        if(emitterCount_1 > 0U)
        {

#line 68
            pEnvNee_1 = 0.5f;

#line 68
        }
        else
        {

#line 68
            pEnvNee_1 = 1.0f;

#line 68
        }

#line 68
    }
    else
    {

#line 68
        pEnvNee_1 = 0.0f;

#line 68
    }
    bool _S390 = emitterCount_1 > 0U;

#line 69
    float _S391;

#line 69
    if(_S390)
    {

#line 69
        _S391 = 1.0f - pEnvNee_1;

#line 69
    }
    else
    {

#line 69
        _S391 = 0.0f;

#line 69
    }

#line 69
    float3 org_5 = _S380.org_0;

#line 69
    float3 dir_8 = _S380.dir_0;

#line 69
    uint cls_2 = 0U;

#line 69
    float lambdaDisp_1 = -1.0f;

#line 69
    uint prevInst_1 = 0U;

#line 69
    uint depth_1 = 0U;

#line 69
    float3 thr_2 = _S381;

#line 69
    float3 radiance_1 = _S383;

#line 69
    float pathLen_3 = 0.0f;

    for(;;)
    {

#line 71
        if(depth_1 < _S363)
        {
        }
        else
        {

#line 71
            radiance_0 = radiance_1;

#line 71
            break;
        }
        uint _S392 = depth_1 + 2U;
        bool _S393 = depth_1 == 0U;

#line 74
        Hit_0 hq_1;

#line 74
        if(_S393)
        {

#line 74
            Hit_0 _S394 = tracePrimary_0(org_5, dir_8, &kernelContext_47);

#line 74
            hq_1 = _S394;

#line 74
        }
        else
        {

#line 74
            Hit_0 _S395 = traceBounce_0(org_5, dir_8, cls_2, &kernelContext_47);

#line 74
            hq_1 = _S395;

#line 74
        }

#line 74
        float misWeight_0;

        if(!hq_1.hit_0)
        {
            if(_S393)
            {

#line 78
                hasBg_0 = (&kernelContext_47)->params_0[int(42)] != 0U;

#line 78
            }
            else
            {

#line 78
                hasBg_0 = false;

#line 78
            }

#line 78
            if(hasBg_0)
            {

#line 78
                radiance_0 = radiance_1;
                break;
            }

#line 80
            thread float3 bgLe_0;
            thread float pdfDir_1;

#line 81
            thread float directPdfW_2;

#line 81
            thread float emissionPdfW_1;

#line 81
            vcmEvalBackground_0(dir_8, &bgLe_0, &pdfDir_1, &directPdfW_2, &emissionPdfW_1, &kernelContext_47);

            if(_S393)
            {

#line 83
                hasBg_0 = hasEnv_1;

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
                float3 _S396 = envRadianceBilinear_0(dir_8, &kernelContext_47);
                bgLe_0 = _S396 + sky_1;

#line 83
            }



            if(depth_1 > 0U)
            {

#line 87
                misWeight_0 = 1.0f / (1.0f + (vcmMis_0(directPdfW_2) * (&mis_0)->dVCM_1 + vcmMis_0(emissionPdfW_1) * (&mis_0)->dVC_1));

#line 87
            }
            else
            {

#line 87
                misWeight_0 = 1.0f;

#line 87
            }

#line 87
            float3 _S397 = clampIndirect_0(depth_1, thr_2 * bgLe_0 * float3(misWeight_0) , &kernelContext_47);

#line 87
            radiance_0 = radiance_1 + _S397;

#line 93
            break;
        }

#line 74
        Hit_0 _S398 = hq_1;

#line 97
        uint _S399 = hq_1.inst_0 * 16U;

#line 97
        uint _S400 = _S399 + 3U;

#line 97
        uint instFlags_0 = (&kernelContext_47)->instances_0[_S400] >> 24U;

#line 97
        bool _S401;
        if(_S393)
        {

#line 98
            _S401 = (instFlags_0 & 32U) != 0U;

#line 98
        }
        else
        {

#line 98
            _S401 = false;

#line 98
        }

#line 98
        if(_S401)
        {

#line 98
            radiance_0 = radiance_1;
            break;
        }

#line 99
        bool _S402;


        if((&kernelContext_47)->params_0[int(81)] != 0U)
        {

#line 102
            float _S403 = opacityAt_0(_S398.inst_0, hq_1.prim_0, hq_1.bary_0, &kernelContext_47);


            if(_S403 < 1.0f)
            {

#line 105
                float _S404 = Rng_next_0(&rng_3);

#line 105
                _S402 = _S404 >= _S403;

#line 105
            }
            else
            {

#line 105
                _S402 = false;

#line 105
            }

#line 105
            if(_S402)
            {

                float pathLen_4 = pathLen_3 + hq_1.t_0;

#line 108
                org_5 = org_5 + dir_8 * float3((hq_1.t_0 + 9.9999997473787516e-05f)) ;

#line 108
                radiance_0 = radiance_1;

#line 108
                pathLen_3 = pathLen_4;
                depth_1 = depth_1 + 1U;

#line 109
                radiance_1 = radiance_0;

#line 71
                continue;
            }

#line 102
        }

#line 74
        Hit_0 _S405 = hq_1;

#line 113
        float pathLen_5 = pathLen_3 + hq_1.t_0;


        uint miCheck_0 = (&kernelContext_47)->instances_0[_S399 + 2U] * 44U;
        if(lambdaDisp_1 < 0.0f)
        {

#line 117
            _S402 = (&kernelContext_47)->materials_0[miCheck_0 + 21U] > 0.0f;

#line 117
        }
        else
        {

#line 117
            _S402 = false;

#line 117
        }

#line 117
        bool _S406;

#line 117
        if(_S402)
        {

#line 117
            _S406 = (&kernelContext_47)->materials_0[miCheck_0 + 8U] > 0.0f;

#line 117
        }
        else
        {

#line 117
            _S406 = false;

#line 117
        }

#line 117
        float lambdaDisp_2;

#line 117
        float3 thr_3;

#line 117
        if(_S406)
        {


            float lambdaDisp_3 = fract(float(pcg_0((pixel_1 ^ ((&kernelContext_47)->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(iteration_0) * 0.6180340051651001f);
            float3 thr_4 = thr_2 * spectralWeight_0(lambdaDisp_3);

#line 122
            lambdaDisp_2 = lambdaDisp_3;

#line 122
            thr_3 = thr_4;

#line 117
        }
        else
        {

#line 117
            lambdaDisp_2 = lambdaDisp_1;

#line 117
            thr_3 = thr_2;

#line 117
        }

#line 117
        thread Hit_0 _S407 = hq_1;

#line 117
        VcmHitInfo_0 _S408 = vcmDecodeHit_0(&_S407, org_5, dir_8, pathLen_5, lambdaDisp_2, &kernelContext_47);

#line 126
        float3 wo_4 = - dir_8;

#line 131
        float invCosInMis_0 = 1.0f / vcmMis_0(max(abs(dot(_S408.n_3, wo_4)), 9.9999997473787516e-05f));
        (&mis_0)->dVCM_1 = (&mis_0)->dVCM_1 * vcmMis_0(_S405.t_0 * _S405.t_0) * invCosInMis_0;
        (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * invCosInMis_0;
        (&mis_0)->dVM_1 = (&mis_0)->dVM_1 * invCosInMis_0;

#line 134
        bool _S409;

#line 140
        if(prevInst_1 != 0U)
        {

#line 140
            uint _S410 = emitMask_0(_S398.inst_0, &kernelContext_47);

#line 140
            uint _S411 = recvMask_0(prevInst_1 - 1U, &kernelContext_47);

#line 140
            _S409 = (_S410 & _S411) == 0U;

#line 140
        }
        else
        {

#line 140
            _S409 = false;

#line 140
        }

#line 140
        float3 le_3;

#line 140
        if(_S409)
        {

#line 140
            le_3 = _S383;

#line 140
        }
        else
        {

#line 140
            le_3 = _S408.le_1;

#line 140
        }

#line 140
        float emissionPdfW_2;

#line 140
        float3 radiance_2;

        if(any(le_3 > (float3(0.0f) )))
        {
            uint eb_0 = (&kernelContext_47)->instances_0[_S400] & 16777215U;


            if(eb_0 != 0U)
            {
                uint e_1 = (eb_0 - 1U + hq_1.prim_0) * 16U;
                float _S412 = max(abs(dot(_S408.nOut_0, dir_8)), 9.9999997473787516e-06f);
                float _S413 = areaSpreadFactor_0(_S412, (&kernelContext_47)->emitters_0[e_1 + 15U]);
                if(depth_1 > 0U)
                {
                    float _S414 = max((&kernelContext_47)->emitters_0[e_1 + 12U], 1.00000001335143196e-10f);
                    float selPdf_0 = (&kernelContext_47)->emitters_0[e_1 + 13U];

#line 155
                    misWeight_0 = 1.0f / (1.0f + (vcmMis_0(_S391 * selPdf_0 / _S414) * (&mis_0)->dVCM_1 + vcmMis_0(_S370 * (selPdf_0 / _S414) * (0.5f * _S412 / 3.1415927410125732f)) * (&mis_0)->dVC_1));

#line 152
                }
                else
                {

#line 152
                    misWeight_0 = 1.0f;

#line 152
                }

#line 146
                float _S415 = misWeight_0;

#line 146
                misWeight_0 = _S413;

#line 146
                emissionPdfW_2 = _S415;
            }
            else
            {

#line 147
                misWeight_0 = 1.0f;

#line 147
                emissionPdfW_2 = 1.0f;

#line 147
            }

#line 147
            float3 _S416 = clampIndirect_0(depth_1, thr_3 * le_3 * float3(misWeight_0)  * float3(emissionPdfW_2) , &kernelContext_47);

#line 147
            radiance_2 = radiance_1 + _S416;

#line 142
        }
        else
        {

#line 142
            radiance_2 = radiance_1;

#line 142
        }

#line 166
        uint _S417 = depth_1 + 1U;

#line 166
        if(_S417 >= _S363)
        {

#line 166
            radiance_0 = radiance_2;
            break;
        }

#line 167
        thread VcmHitInfo_0 _S418 = _S408;

        thread float3 woL_6;

#line 169
        Surface_0 _S419 = vcmMakeSurface_0(&_S418, wo_4, &woL_6, &kernelContext_47);

#line 169
        thread Surface_0 _S420 = _S419;

#line 169
        bool _S421 = vcmIsPureSpecular_0(&_S420);

#line 169
        bool _S422;

#line 169
        bool chooseEnv_0;

#line 169
        uint cls_3;

#line 169
        float3 thr_5;

#line 169
        float3 wi_0;



        if(!_S421)
        {

#line 173
            cls_3 = 0U;

#line 173
            thr_5 = radiance_2;

#line 180
            for(;;)
            {

#line 180
                if(cls_3 < _S372)
                {
                }
                else
                {

#line 180
                    break;
                }
                uint o_4 = cls_3 * 20U;
                uint kind_0 = (&kernelContext_47)->lights_0[o_4];
                if(kind_0 == 3U)
                {

#line 184
                    radiance_0 = thr_5;
                    cls_3 = cls_3 + 1U;

#line 185
                    thr_5 = radiance_0;

#line 180
                    continue;
                }

#line 186
                uint _S423 = (&kernelContext_47)->lights_0[o_4 + 14U];

#line 186
                uint _S424 = recvMask_0(_S398.inst_0, &kernelContext_47);

#line 186
                if((_S423 & _S424) == 0U)
                {

#line 186
                    radiance_0 = thr_5;
                    cls_3 = cls_3 + 1U;

#line 187
                    thr_5 = radiance_0;

#line 180
                    continue;
                }

#line 189
                float3 col_0 = float3((as_type<float>(((&kernelContext_47)->lights_0[o_4 + 1U]))), (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 2U]))), (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 3U])))) * float3((as_type<float>(((&kernelContext_47)->lights_0[o_4 + 4U])))) ;
                float3 vec_0 = float3((as_type<float>(((&kernelContext_47)->lights_0[o_4 + 5U]))), (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 6U]))), (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 7U]))));

                float lightPickProb_0 = _S369 * (&kernelContext_47)->vcmLightWeights_0[cls_3];

#line 200
                if(kind_0 == 1U)
                {
                    float3 wi_1 = - normalize(vec_0);

#line 202
                    float _S425 = vcmDirLightPosPdf_0(_S408.p_3, - wi_1, &kernelContext_47);



                    float _S426 = lightPickProb_0 * _S425;

#line 206
                    wi_0 = wi_1;

#line 206
                    misWeight_0 = 1.00000001504746622e+30f;

#line 206
                    emissionPdfW_2 = _S426;

#line 206
                    directPdfW_1 = 1.0f;

#line 206
                    liRad_0 = col_0;

#line 200
                }
                else
                {

#line 211
                    float3 toL_0 = vec_0 - _S408.p_3;
                    float _S427 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                    float dist_0 = sqrt(_S427);
                    float3 wi_2 = toL_0 / float3(dist_0) ;
                    float3 liRad_1 = col_0 / float3(_S427) ;
                    uint _S428 = o_4 + 15U;

#line 216
                    if((&kernelContext_47)->lights_0[_S428] != 0U)
                    {

#line 216
                        float _S429 = iesFactor_0((&kernelContext_47)->lights_0[_S428] - 1U, - wi_2, &kernelContext_47);

#line 216
                        wi_0 = liRad_1 * float3(_S429) ;

#line 216
                    }
                    else
                    {

#line 216
                        wi_0 = liRad_1;

#line 216
                    }


                    if(kind_0 == 2U)
                    {
                        float3 axis_0 = normalize(float3((as_type<float>(((&kernelContext_47)->lights_0[o_4 + 8U]))), (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 9U]))), (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 10U])))));
                        float scale_0 = (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 11U])));
                        float offset_0 = (as_type<float>(((&kernelContext_47)->lights_0[o_4 + 12U])));
                        float3 _S430 = - wi_2;

#line 224
                        float att_0 = saturate(dot(axis_0, _S430) * scale_0 + offset_0);
                        float3 liRad_2 = wi_0 * float3((att_0 * att_0)) ;

#line 225
                        float _S431 = vcmSpotLightDirPdf_0(vec_0, axis_0, clamp(- offset_0 / max(scale_0, 9.9999997473787516e-06f), -1.0f, 0.99989998340606689f), _S430, &kernelContext_47);

#line 225
                        misWeight_0 = _S431;

#line 225
                        liRad_0 = liRad_2;

#line 219
                    }
                    else
                    {

#line 219
                        float _S432 = vcmPointLightDirPdf_0(cls_3, vec_0, - wi_2, &kernelContext_47);

#line 219
                        misWeight_0 = _S432;

#line 219
                        liRad_0 = wi_0;

#line 219
                    }

#line 233
                    float _S433 = lightPickProb_0 * misWeight_0;

#line 233
                    wi_0 = wi_2;

#line 233
                    misWeight_0 = dist_0;

#line 233
                    emissionPdfW_2 = _S433;

#line 233
                    directPdfW_1 = _S427;

#line 200
                }

#line 237
                float cosi_1 = dot(_S408.n_3, wi_0);
                if(cosi_1 > 9.9999997473787516e-06f)
                {

#line 238
                    _S422 = (dot(_S408.ng_2, wi_0)) > 0.0f;

#line 238
                }
                else
                {

#line 238
                    _S422 = false;

#line 238
                }

#line 238
                if(_S422)
                {

#line 238
                    chooseEnv_0 = (liRad_0.x + liRad_0.y + liRad_0.z) > 0.0f;

#line 238
                }
                else
                {

#line 238
                    chooseEnv_0 = false;

#line 238
                }

#line 238
                if(chooseEnv_0)
                {

#line 238
                    bool _S434 = occluded_0(_S408.p_3, wi_0, misWeight_0 - 0.0010000000474974513f, &kernelContext_47);

                    if(!_S434)
                    {
                        float3 wiL_11 = float3(dot(wi_0, _S408.T_0), dot(wi_0, _S408.B_0), cosi_1);

#line 242
                        thread Surface_0 _S435 = _S419;

#line 242
                        float3 _S436 = evalReflective_0(&_S435, woL_6, wiL_11, &kernelContext_47);

#line 242
                        thread VcmHitInfo_0 _S437 = _S408;

                        thread float3 revWoL_1;

#line 244
                        Surface_0 _S438 = vcmMakeSurface_0(&_S437, wi_0, &revWoL_1, &kernelContext_47);

#line 244
                        thread Surface_0 _S439 = _S438;

#line 244
                        float _S440 = reflectivePdf_0(&_S439, revWoL_1, woL_6);

#line 244
                        float3 _S441 = clampIndirect_0(depth_1, thr_3 * _S436 * liRad_0 * float3((1.0f / (1.0f + vcmMis_0(emissionPdfW_2 * cosi_1 / max(directPdfW_1, 9.999999960041972e-13f)) * (_S367 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S440))))) , &kernelContext_47);

#line 244
                        radiance_0 = thr_5 + _S441;

#line 240
                    }
                    else
                    {

#line 240
                        radiance_0 = thr_5;

#line 240
                    }

#line 238
                }
                else
                {

#line 254
                    if((_S419.transmission_3) > 0.0f)
                    {

#line 254
                        _S358 = (_S419.metallic_2) < 1.0f;

#line 254
                    }
                    else
                    {

#line 254
                        _S358 = false;

#line 254
                    }

#line 254
                    if(_S358)
                    {

#line 254
                        _S359 = (_S419.alpha_2) >= 0.0020000000949949026f;

#line 254
                    }
                    else
                    {

#line 254
                        _S359 = false;

#line 254
                    }

#line 254
                    if(_S359)
                    {

#line 254
                        _S360 = (dot(_S408.ng_2, wi_0)) < 0.0f;

#line 254
                    }
                    else
                    {

#line 254
                        _S360 = false;

#line 254
                    }

#line 254
                    if(_S360)
                    {

#line 254
                        bool _S442 = occluded_0(offsetRayT_0(_S408.hit_1, - _S408.ng_2, _S408.hitT_0), wi_0, misWeight_0 - 0.0010000000474974513f, &kernelContext_47);



                        if(!_S442)
                        {
                            float3 _S443 = float3(dot(wi_0, _S408.T_0), dot(wi_0, _S408.B_0), cosi_1);

#line 260
                            thread Surface_0 _S444 = _S419;

#line 260
                            float3 _S445 = evalTransmissive_0(&_S444, woL_6, _S443);

#line 260
                            float3 _S446 = clampIndirect_0(depth_1, thr_3 * _S445 * liRad_0, &kernelContext_47);

#line 260
                            radiance_0 = thr_5 + _S446;

#line 258
                        }
                        else
                        {

#line 258
                            radiance_0 = thr_5;

#line 258
                        }

#line 254
                    }
                    else
                    {

#line 254
                        radiance_0 = thr_5;

#line 254
                    }

#line 238
                }

#line 180
                cls_3 = cls_3 + 1U;

#line 180
                thr_5 = radiance_0;

#line 180
            }

#line 267
            if(_S390)
            {

#line 267
                _S422 = true;

#line 267
            }
            else
            {

#line 267
                _S422 = hasBg_0;

#line 267
            }

#line 267
            if(_S422)
            {
                if(hasBg_0)
                {

#line 269
                    float _S447 = Rng_next_0(&rng_3);

#line 269
                    chooseEnv_0 = _S447 < pEnvNee_1;

#line 269
                }
                else
                {

#line 269
                    chooseEnv_0 = false;

#line 269
                }
                if(!chooseEnv_0)
                {

#line 270
                    _S358 = _S390;

#line 270
                }
                else
                {

#line 270
                    _S358 = false;

#line 270
                }

#line 270
                if(_S358)
                {
                    float _S448 = Rng_next_0(&rng_3);
                    uint e_2 = sampleAlias_0((&kernelContext_47)->emitCdf_0, 0U, emitterCount_1, _S448) * 16U;
                    float3 a_6 = float3((&kernelContext_47)->emitters_0[e_2], (&kernelContext_47)->emitters_0[e_2 + 1U], (&kernelContext_47)->emitters_0[e_2 + 2U]);
                    float3 b_2 = float3((&kernelContext_47)->emitters_0[e_2 + 3U], (&kernelContext_47)->emitters_0[e_2 + 4U], (&kernelContext_47)->emitters_0[e_2 + 5U]);
                    float3 c_4 = float3((&kernelContext_47)->emitters_0[e_2 + 6U], (&kernelContext_47)->emitters_0[e_2 + 7U], (&kernelContext_47)->emitters_0[e_2 + 8U]);
                    float area_0 = (&kernelContext_47)->emitters_0[e_2 + 12U];
                    float selPdf_1 = (&kernelContext_47)->emitters_0[e_2 + 13U];
                    float _S449 = Rng_next_0(&rng_3);

#line 279
                    float su_0 = sqrt(_S449);
                    float ub_0 = Rng_next_0(&rng_3);

                    float3 toL_1 = a_6 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - ub_0)))  + c_4 * float3((su_0 * ub_0))  - _S408.p_3;
                    float d2_2 = dot(toL_1, toL_1);
                    float dist_1 = sqrt(d2_2);
                    float3 wi_3 = toL_1 / float3(max(dist_1, 9.99999997475242708e-07f)) ;
                    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_4 - a_6)), wi_3));
                    float cosi_2 = dot(_S408.n_3, wi_3);
                    float sp_0 = areaSpreadFactor_0(cosl_0, (&kernelContext_47)->emitters_0[e_2 + 15U]);

                    if(area_0 > 1.00000001335143196e-10f)
                    {

#line 290
                        _S359 = cosi_2 > 9.9999997473787516e-06f;

#line 290
                    }
                    else
                    {

#line 290
                        _S359 = false;

#line 290
                    }

#line 290
                    if(_S359)
                    {

#line 290
                        _S360 = (dot(_S408.ng_2, wi_3)) > 0.0f;

#line 290
                    }
                    else
                    {

#line 290
                        _S360 = false;

#line 290
                    }

#line 290
                    bool _S450;

#line 290
                    if(_S360)
                    {

#line 290
                        _S450 = cosl_0 > 9.9999997473787516e-06f;

#line 290
                    }
                    else
                    {

#line 290
                        _S450 = false;

#line 290
                    }

#line 290
                    bool _S451;

#line 290
                    if(_S450)
                    {

#line 290
                        _S451 = sp_0 > 0.0f;

#line 290
                    }
                    else
                    {

#line 290
                        _S451 = false;

#line 290
                    }

#line 290
                    bool _S452;
                    if(_S451)
                    {

#line 291
                        uint _S453 = (as_type<uint>(((&kernelContext_47)->emitters_0[e_2 + 14U])));

#line 291
                        uint _S454 = recvMask_0(_S398.inst_0, &kernelContext_47);

#line 291
                        _S452 = (_S453 & _S454) != 0U;

#line 291
                    }
                    else
                    {

#line 291
                        _S452 = false;

#line 291
                    }

#line 290
                    if(_S452)
                    {

#line 290
                        bool _S455 = occluded_0(_S408.p_3, wi_3, dist_1 * 0.99900001287460327f, &kernelContext_47);


                        if(!_S455)
                        {

                            float directPdfW_3 = _S391 * selPdf_1 / area_0 * d2_2 / cosl_0;
                            float emissionPdfW_3 = _S370 * (selPdf_1 / area_0) * (0.5f * cosl_0 / 3.1415927410125732f);

                            float3 wiL_12 = float3(dot(wi_3, _S408.T_0), dot(wi_3, _S408.B_0), cosi_2);

#line 299
                            thread Surface_0 _S456 = _S419;

#line 299
                            float _S457 = reflectivePdf_0(&_S456, woL_6, wiL_12);

#line 299
                            thread VcmHitInfo_0 _S458 = _S408;

                            thread float3 revWoL_2;

#line 301
                            Surface_0 _S459 = vcmMakeSurface_0(&_S458, wi_3, &revWoL_2, &kernelContext_47);

#line 301
                            thread Surface_0 _S460 = _S459;

#line 301
                            float _S461 = reflectivePdf_0(&_S460, revWoL_2, woL_6);



                            float _S462 = max(directPdfW_3, 9.999999960041972e-13f);


                            float misWeight_1 = 1.0f / (vcmMis_0(_S457 / _S462) + 1.0f + vcmMis_0(emissionPdfW_3 * cosi_2 / max(directPdfW_3 * cosl_0, 9.999999960041972e-13f)) * (_S367 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S461)));

                            float3 le_4 = float3((&kernelContext_47)->emitters_0[e_2 + 9U], (&kernelContext_47)->emitters_0[e_2 + 10U], (&kernelContext_47)->emitters_0[e_2 + 11U]) * float3(sp_0) ;

#line 310
                            thread Surface_0 _S463 = _S419;

#line 310
                            float3 _S464 = evalReflective_0(&_S463, woL_6, wiL_12, &kernelContext_47);

#line 310
                            float3 _S465 = clampIndirect_0(depth_1, thr_3 * _S464 * (le_4 / float3(_S462) ) * float3(misWeight_1) , &kernelContext_47);

#line 310
                            radiance_0 = thr_5 + _S465;

#line 293
                        }
                        else
                        {

#line 293
                            radiance_0 = thr_5;

#line 293
                        }

#line 290
                    }
                    else
                    {

#line 290
                        radiance_0 = thr_5;

#line 290
                    }

#line 270
                }
                else
                {

#line 316
                    if(chooseEnv_0)
                    {


                        thread float pdfDir_2;
                        if(hasEnv_1)
                        {

                            float _S466 = Rng_next_0(&rng_3);

#line 324
                            float _S467 = Rng_next_0(&rng_3);

#line 324
                            float _S468 = Rng_next_0(&rng_3);

#line 324
                            float _S469 = Rng_next_0(&rng_3);

#line 323
                            thread float3 envLe_0;

#line 323
                            float3 _S470 = envSample_0(_S466, _S467, _S468, _S469, &pdfDir_2, &envLe_0, &kernelContext_47);

                            float3 _S471 = envLe_0 + sky_1;

#line 325
                            wi_0 = _S470;

#line 325
                            liRad_0 = _S471;

#line 321
                        }
                        else
                        {

#line 329
                            float _S472 = Rng_next_0(&rng_3);

#line 329
                            float cosT_1 = 1.0f - 2.0f * _S472;
                            float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
                            float _S473 = Rng_next_0(&rng_3);

#line 331
                            float phi_5 = 6.2831854820251465f * _S473;
                            float3 _S474 = float3(sinT_0 * cos(phi_5), cosT_1, sinT_0 * sin(phi_5));

                            pdfDir_2 = 0.07957746833562851f;

#line 334
                            wi_0 = _S474;

#line 334
                            liRad_0 = sky_1;

#line 321
                        }

#line 336
                        float cosi_3 = dot(_S408.n_3, wi_0);
                        if(pdfDir_2 > 9.999999960041972e-13f)
                        {

#line 337
                            _S359 = cosi_3 > 9.9999997473787516e-06f;

#line 337
                        }
                        else
                        {

#line 337
                            _S359 = false;

#line 337
                        }

#line 337
                        if(_S359)
                        {

#line 337
                            _S360 = (dot(_S408.ng_2, wi_0)) > 0.0f;

#line 337
                        }
                        else
                        {

#line 337
                            _S360 = false;

#line 337
                        }

#line 337
                        if(_S360)
                        {

#line 337
                            bool _S475 = occluded_0(_S408.p_3, wi_0, 1.00000001504746622e+30f, &kernelContext_47);

                            if(!_S475)
                            {
                                float directPdfW_4 = pEnvNee_1 * pdfDir_2;

                                float emissionPdfW_4 = _S371 * pdfDir_2 * (1.0f / (3.1415927410125732f * _S376 * _S376));

                                float3 wiL_13 = float3(dot(wi_0, _S408.T_0), dot(wi_0, _S408.B_0), cosi_3);

#line 345
                                thread Surface_0 _S476 = _S419;

#line 345
                                float _S477 = reflectivePdf_0(&_S476, woL_6, wiL_13);

#line 345
                                thread VcmHitInfo_0 _S478 = _S408;

                                thread float3 revWoL_3;

#line 347
                                Surface_0 _S479 = vcmMakeSurface_0(&_S478, wi_0, &revWoL_3, &kernelContext_47);

#line 347
                                thread Surface_0 _S480 = _S479;

#line 347
                                float _S481 = reflectivePdf_0(&_S480, revWoL_3, woL_6);



                                float _S482 = max(directPdfW_4, 9.999999960041972e-13f);



                                float misWeight_2 = 1.0f / (vcmMis_0(_S477 / _S482) + 1.0f + vcmMis_0(emissionPdfW_4 * cosi_3 / _S482) * (_S367 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S481)));

#line 355
                                thread Surface_0 _S483 = _S419;

#line 355
                                float3 _S484 = evalReflective_0(&_S483, woL_6, wiL_13, &kernelContext_47);

#line 355
                                float3 _S485 = clampIndirect_0(depth_1, thr_3 * _S484 * (liRad_0 / float3(_S482) ) * float3(misWeight_2) , &kernelContext_47);

#line 355
                                radiance_0 = thr_5 + _S485;

#line 339
                            }
                            else
                            {

#line 339
                                radiance_0 = thr_5;

#line 339
                            }

#line 337
                        }
                        else
                        {

#line 337
                            radiance_0 = thr_5;

#line 337
                        }

#line 316
                    }
                    else
                    {

#line 316
                        radiance_0 = thr_5;

#line 316
                    }

#line 270
                }

#line 267
            }
            else
            {

#line 267
                radiance_0 = thr_5;

#line 267
            }

#line 367
            if(_S377)
            {

#line 367
                chooseEnv_0 = pairedPath_0 > 0U;

#line 367
            }
            else
            {

#line 367
                chooseEnv_0 = false;

#line 367
            }

#line 367
            uint si_0;

#line 367
            if(chooseEnv_0)
            {

#line 367
                si_0 = 0U;

#line 367
                wi_0 = radiance_0;

                for(;;)
                {

#line 369
                    if(si_0 < pairedPath_0)
                    {
                    }
                    else
                    {

#line 369
                        break;
                    }

#line 369
                    VcmLightVertex_0 _S486 = vcmLoadLightVertex_0(_S386 + si_0, &kernelContext_47);


                    if((_S486.pathLen_2 + _S392 - 1U) > _S363)
                    {

#line 373
                        break;
                    }
                    float3 toLight_0 = _S486.pos_0 - _S408.p_3;
                    float d2_3 = dot(toLight_0, toLight_0);
                    if(d2_3 < 9.99999993922529029e-09f)
                    {

#line 378
                        si_0 = si_0 + 1U;

#line 369
                        continue;
                    }

#line 379
                    float dist_2 = sqrt(d2_3);
                    float3 wi_4 = toLight_0 / float3(dist_2) ;
                    float3 wiLightToCam_0 = - wi_4;

                    float cosCam_0 = dot(_S408.n_3, wi_4);
                    float cosCamGeo_0 = dot(_S408.ng_2, wi_4);
                    float cosLight_0 = dot(_S486.ns_3, wiLightToCam_0);
                    float cosLightGeo_0 = dot(_S486.ng_4, wiLightToCam_0);
                    if(cosCam_0 <= 9.9999997473787516e-06f)
                    {

#line 387
                        _S358 = true;

#line 387
                    }
                    else
                    {

#line 387
                        _S358 = cosCamGeo_0 <= 9.9999997473787516e-06f;

#line 387
                    }

#line 387
                    if(_S358)
                    {

#line 387
                        _S359 = true;

#line 387
                    }
                    else
                    {

#line 387
                        _S359 = cosLight_0 <= 9.9999997473787516e-06f;

#line 387
                    }

#line 387
                    if(_S359)
                    {

#line 387
                        _S360 = true;

#line 387
                    }
                    else
                    {

#line 387
                        _S360 = cosLightGeo_0 <= 9.9999997473787516e-06f;

#line 387
                    }

#line 387
                    if(_S360)
                    {

#line 388
                        si_0 = si_0 + 1U;

#line 369
                        continue;
                    }

#line 391
                    float3 wiCamL_0 = float3(dot(wi_4, _S408.T_0), dot(wi_4, _S408.B_0), cosCam_0);

#line 391
                    thread Surface_0 _S487 = _S419;

#line 391
                    float3 _S488 = evalReflective_0(&_S487, woL_6, wiCamL_0, &kernelContext_47);

                    if((_S488.x + _S488.y + _S488.z) <= 0.0f)
                    {

#line 394
                        si_0 = si_0 + 1U;

#line 369
                        continue;
                    }

#line 369
                    thread VcmLightVertex_0 _S489 = _S486;

#line 397
                    thread float3 lT_0;

#line 397
                    thread float3 lB_0;

#line 397
                    thread float3 lWoCamL_0;

#line 397
                    Surface_0 _S490 = vcmMakeLightVertSurface_0(&_S489, wiLightToCam_0, &lT_0, &lB_0, &lWoCamL_0, &kernelContext_47);

                    float3 lWiLightL_0 = float3(dot(_S486.wo_1, lT_0), dot(_S486.wo_1, lB_0), max(dot(_S486.wo_1, _S486.ns_3), 9.9999997473787516e-06f));

#line 399
                    thread Surface_0 _S491 = _S490;

#line 399
                    float3 _S492 = evalReflective_0(&_S491, lWoCamL_0, lWiLightL_0, &kernelContext_47);

                    if((_S492.x + _S492.y + _S492.z) <= 0.0f)
                    {

#line 402
                        si_0 = si_0 + 1U;

#line 369
                        continue;
                    }

#line 369
                    bool _S493 = occluded_0(_S408.p_3, wi_4, dist_2 * 0.99900001287460327f, &kernelContext_47);

#line 404
                    if(_S493)
                    {

#line 405
                        si_0 = si_0 + 1U;

#line 369
                        continue;
                    }

#line 369
                    thread Surface_0 _S494 = _S419;

#line 369
                    float _S495 = reflectivePdf_0(&_S494, woL_6, wiCamL_0);

#line 369
                    thread VcmHitInfo_0 _S496 = _S408;

#line 409
                    thread float3 camRevWoL_0;

#line 409
                    Surface_0 _S497 = vcmMakeSurface_0(&_S496, wi_4, &camRevWoL_0, &kernelContext_47);

#line 409
                    thread Surface_0 _S498 = _S497;

#line 409
                    float _S499 = reflectivePdf_0(&_S498, camRevWoL_0, woL_6);

#line 409
                    thread Surface_0 _S500 = _S490;

#line 409
                    float _S501 = reflectivePdf_0(&_S500, lWoCamL_0, lWiLightL_0);

#line 409
                    thread VcmLightVertex_0 _S502 = _S486;

#line 415
                    thread float3 lT2_0;

#line 415
                    thread float3 lB2_0;

#line 415
                    thread float3 lWoLightL_0;

#line 415
                    Surface_0 _S503 = vcmMakeLightVertSurface_0(&_S502, _S486.wo_1, &lT2_0, &lB2_0, &lWoLightL_0, &kernelContext_47);

                    float3 lWiCamL_0 = float3(dot(wiLightToCam_0, lT2_0), dot(wiLightToCam_0, lB2_0), cosLight_0);

#line 417
                    thread Surface_0 _S504 = _S503;

#line 417
                    float _S505 = reflectivePdf_0(&_S504, lWoLightL_0, lWiCamL_0);


                    float camDirPdfA_0 = _S495 * cosLight_0 / d2_3;
                    float lightDirPdfA_0 = _S505 * cosCam_0 / d2_3;

                    if(((_S486.flags_0) & 1U) != 0U)
                    {

#line 423
                        float _S506 = vpf_0(25U, &kernelContext_47);

#line 423
                        misWeight_0 = _S506;

#line 423
                    }
                    else
                    {

#line 423
                        misWeight_0 = _S367;

#line 423
                    }

#line 433
                    float3 contrib_1 = thr_3 * _S486.thr_1.xyz * _S488 * _S492 * float3((cosLightGeo_0 / max(abs(dot(_S486.wo_1, _S486.ng_4)) * d2_3, 9.99999993922529029e-09f) * (1.0f / (vcmMis_0(camDirPdfA_0) * (misWeight_0 + _S486.dVCM_0 + _S486.dVC_0 * vcmMis_0(_S501)) + 1.0f + vcmMis_0(lightDirPdfA_0) * (_S367 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S499)))))) ;

#line 433
                    float3 _S507 = clampIndirect_0(_S417, contrib_1, &kernelContext_47);
                    float3 radiance_3 = wi_0 + _S507;

#line 434
                    vcmRecordGuideFeedback_0(_S486.guideKey_0, contrib_1, &kernelContext_47);

#line 434
                    wi_0 = radiance_3;

#line 369
                    si_0 = si_0 + 1U;

#line 369
                }

#line 367
            }
            else
            {

#line 367
                wi_0 = radiance_0;

#line 367
            }

#line 443
            if(_S378)
            {

#line 443
                _S358 = _S366 > 9.99999993922529029e-09f;

#line 443
            }
            else
            {

#line 443
                _S358 = false;

#line 443
            }

#line 443
            if(_S358)
            {
                float _S508 = _S364 * _S364;
                float _S509 = _S365 * _S365;

                int3 _S510 = int3(floor(_S408.p_3 * float3(_S373)  - float3(0.5f) ));

#line 448
                int dz_0 = int(0);

#line 448
                liRad_0 = _S383;


                for(;;)
                {

#line 451
                    if(dz_0 <= int(1))
                    {
                    }
                    else
                    {

#line 451
                        break;
                    }

#line 451
                    int dy_0 = int(0);
                    for(;;)
                    {

#line 452
                        if(dy_0 <= int(1))
                        {
                        }
                        else
                        {

#line 452
                            break;
                        }

#line 452
                        int dx_0 = int(0);

#line 452
                        float3 vmSum_0 = liRad_0;
                        for(;;)
                        {

#line 453
                            if(dx_0 <= int(1))
                            {
                            }
                            else
                            {

#line 453
                                break;
                            }

                            uint _S511 = 262144U + vcmCellHash_0(_S510 + int3(dx_0, dy_0, dz_0));
                            uint _S512 = *((&kernelContext_47)->vcmGridCounts_0+(_S511 + 1U));

#line 457
                            si_0 = *((&kernelContext_47)->vcmGridCounts_0+_S511);

#line 457
                            float3 vmSum_1 = vmSum_0;
                            for(;;)
                            {

#line 458
                                if(si_0 < _S512)
                                {
                                }
                                else
                                {

#line 458
                                    break;
                                }

#line 458
                                VcmLightVertex_0 _S513 = vcmLoadLightVertex_0(*((&kernelContext_47)->vcmGridSorted_0+si_0), &kernelContext_47);

#line 463
                                if((_S513.pathLen_2 + _S392 - 2U) > _S363)
                                {

#line 464
                                    si_0 = si_0 + 1U;

#line 458
                                    continue;
                                }

#line 466
                                bool isCaustic_0 = ((_S513.flags_0) & 1U) != 0U;
                                if(isCaustic_0)
                                {

#line 467
                                    misWeight_0 = _S509;

#line 467
                                }
                                else
                                {

#line 467
                                    misWeight_0 = _S508;

#line 467
                                }
                                float3 diff_0 = _S408.p_3 - _S513.pos_0;
                                float dist2_0 = dot(diff_0, diff_0);
                                if(dist2_0 >= misWeight_0)
                                {

#line 471
                                    si_0 = si_0 + 1U;

#line 458
                                    continue;
                                }

#line 472
                                if((dot(_S408.ng_2, _S513.ng_4)) < 0.5f)
                                {

#line 473
                                    si_0 = si_0 + 1U;

#line 458
                                    continue;
                                }

#line 475
                                float cosLight_1 = dot(_S408.n_3, _S513.wo_1);
                                float cosLightGeo_1 = dot(_S408.ng_2, _S513.wo_1);
                                if(cosLight_1 <= 9.9999997473787516e-06f)
                                {

#line 477
                                    _S359 = true;

#line 477
                                }
                                else
                                {

#line 477
                                    _S359 = cosLightGeo_1 <= 9.9999997473787516e-06f;

#line 477
                                }

#line 477
                                if(_S359)
                                {

#line 478
                                    si_0 = si_0 + 1U;

#line 458
                                    continue;
                                }

#line 480
                                float3 wiL_14 = float3(dot(_S513.wo_1, _S408.T_0), dot(_S513.wo_1, _S408.B_0), cosLight_1);

#line 480
                                thread Surface_0 _S514 = _S419;

#line 480
                                float3 _S515 = evalReflective_0(&_S514, woL_6, wiL_14, &kernelContext_47);

                                if((_S515.x + _S515.y + _S515.z) <= 0.0f)
                                {

#line 483
                                    si_0 = si_0 + 1U;

#line 458
                                    continue;
                                }

#line 458
                                thread Surface_0 _S516 = _S419;

#line 458
                                float _S517 = reflectivePdf_0(&_S516, woL_6, wiL_14);

#line 458
                                thread VcmHitInfo_0 _S518 = _S408;

#line 486
                                thread float3 revWoL_4;

#line 486
                                Surface_0 _S519 = vcmMakeSurface_0(&_S518, _S513.wo_1, &revWoL_4, &kernelContext_47);

#line 486
                                thread Surface_0 _S520 = _S519;

#line 486
                                float _S521 = reflectivePdf_0(&_S520, revWoL_4, woL_6);



                                if(isCaustic_0)
                                {

#line 490
                                    emissionPdfW_2 = _S375;

#line 490
                                }
                                else
                                {

#line 490
                                    emissionPdfW_2 = _S368;

#line 490
                                }
                                if(isCaustic_0)
                                {

#line 491
                                    directPdfW_1 = _S374;

#line 491
                                }
                                else
                                {

#line 491
                                    directPdfW_1 = _S366;

#line 491
                                }

#line 498
                                float3 contrib_2 = _S513.thr_1.xyz * (_S515 / float3(cosLightGeo_1) ) * float3((2.0f * (1.0f - dist2_0 / misWeight_0) / max(directPdfW_1, 9.99999993922529029e-09f) * (1.0f / (_S513.dVCM_0 * emissionPdfW_2 + _S513.dVM_0 * vcmMis_0(_S517) + 1.0f + ((&mis_0)->dVCM_1 * emissionPdfW_2 + (&mis_0)->dVM_1 * vcmMis_0(_S521)))))) ;
                                float3 vmSum_2 = vmSum_1 + contrib_2;

#line 499
                                vcmRecordGuideFeedback_0(_S513.guideKey_0, thr_3 * contrib_2, &kernelContext_47);

#line 499
                                vmSum_1 = vmSum_2;

#line 458
                                si_0 = si_0 + 1U;

#line 458
                            }

#line 453
                            dx_0 = dx_0 + int(1);

#line 453
                            vmSum_0 = vmSum_1;

#line 453
                        }

#line 452
                        dy_0 = dy_0 + int(1);

#line 452
                        liRad_0 = vmSum_0;

#line 452
                    }

#line 451
                    dz_0 = dz_0 + int(1);

#line 451
                }

#line 451
                float3 _S522 = clampIndirect_0(_S417, thr_3 * liRad_0, &kernelContext_47);

#line 451
                liRad_0 = wi_0 + _S522;

#line 443
            }
            else
            {

#line 443
                liRad_0 = wi_0;

#line 443
            }

#line 443
            radiance_0 = liRad_0;

#line 173
        }
        else
        {

#line 173
            radiance_0 = radiance_2;

#line 173
        }

#line 173
        thread VcmHitInfo_0 _S523 = _S408;

#line 173
        VcmBsdfSample_0 _S524 = vcmSampleBsdf_0(&_S523, wo_4, false, &rng_3, &kernelContext_47);

#line 511
        if(!_S524.ok_0)
        {

#line 512
            break;
        }
        if(_S393)
        {

#line 514
            cls_3 = _S524.lobeCls_0;

#line 514
        }
        else
        {

#line 514
            cls_3 = cls_2;

#line 514
        }


        float3 thr_6 = thr_3 * _S524.weight_0;
        if(any(isnan(thr_6)))
        {

#line 518
            _S422 = true;

#line 518
        }
        else
        {

#line 518
            _S422 = any(isinf(thr_6));

#line 518
        }

#line 518
        if(_S422)
        {

#line 518
            chooseEnv_0 = true;

#line 518
        }
        else
        {

#line 518
            chooseEnv_0 = (thr_6.x + thr_6.y + thr_6.z) <= 0.0f;

#line 518
        }

#line 518
        if(chooseEnv_0)
        {

#line 519
            break;
        }
        if(_S524.isDelta_0)
        {
            (&mis_0)->dVCM_1 = 0.0f;
            float cMis_0 = vcmMis_0(_S524.cosOut_1);
            (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * cMis_0;
            (&mis_0)->dVM_1 = (&mis_0)->dVM_1 * cMis_0;

#line 521
        }
        else
        {

#line 530
            float invPdf_0 = 1.0f / max(_S524.pdfFwd_0, 9.99999997475242708e-07f);
            float factor_0 = vcmMis_0(_S524.cosOut_1 * invPdf_0);
            float revMis_0 = vcmMis_0(_S524.pdfRev_0);
            (&mis_0)->dVC_1 = factor_0 * ((&mis_0)->dVC_1 * revMis_0 + (&mis_0)->dVCM_1 + _S367);
            (&mis_0)->dVM_1 = factor_0 * ((&mis_0)->dVM_1 * revMis_0 + (&mis_0)->dVCM_1 * _S368 + 1.0f);
            (&mis_0)->dVCM_1 = vcmMis_0(invPdf_0);

#line 521
        }

#line 540
        if(depth_1 >= ((&kernelContext_47)->params_0)[int(82)])
        {
            float pr_0 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S525 = Rng_next_0(&rng_3);

#line 543
            if(_S525 > pr_0)
            {

#line 544
                break;
            }

#line 544
            thr_5 = thr_6 / float3(pr_0) ;

#line 540
        }
        else
        {

#line 540
            thr_5 = thr_6;

#line 540
        }

#line 548
        uint _S526 = _S398.inst_0 + 1U;

        if(_S524.refracted_0)
        {

#line 550
            wi_0 = offsetRayT_0(_S408.hit_1, - _S408.ng_2, _S408.hitT_0);

#line 550
        }
        else
        {

#line 550
            wi_0 = _S408.p_3;

#line 550
        }

#line 550
        org_5 = wi_0;

#line 550
        dir_8 = _S524.wiWorld_0;

#line 550
        cls_2 = cls_3;

#line 550
        lambdaDisp_1 = lambdaDisp_2;

#line 550
        prevInst_1 = _S526;

#line 550
        thr_2 = thr_5;

#line 550
        pathLen_3 = pathLen_5;

#line 71
        depth_1 = depth_1 + 1U;

#line 71
        radiance_1 = radiance_0;

#line 71
    }

#line 553
    if(any(isnan(radiance_0)))
    {

#line 553
        hasBg_0 = true;

#line 553
    }
    else
    {

#line 553
        hasBg_0 = any(isinf(radiance_0));

#line 553
    }

#line 553
    if(hasBg_0)
    {

#line 553
        radiance_0 = _S383;

#line 553
    }


    uint o_5 = 3U * pixel_1;
    float device* _S527 = (&kernelContext_47)->accum_0+o_5;

#line 557
    *_S527 = *_S527 + radiance_0.x;
    float device* _S528 = (&kernelContext_47)->accum_0+(o_5 + 1U);

#line 558
    *_S528 = *_S528 + radiance_0.y;
    float device* _S529 = (&kernelContext_47)->accum_0+(o_5 + 2U);

#line 559
    *_S529 = *_S529 + radiance_0.z;
    return;
}

