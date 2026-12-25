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
            

#line 71 "shaders/include/pt_core.slang"
constant bool fc_transmissionCompiled_0 [[function_constant(4)]];
constant bool transmissionCompiled_0 = is_function_constant_defined(fc_transmissionCompiled_0) ? fc_transmissionCompiled_0 : true;
constant bool fc_alphaCompiled_0 [[function_constant(6)]];
constant bool alphaCompiled_0 = is_function_constant_defined(fc_alphaCompiled_0) ? fc_alphaCompiled_0 : true;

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


#line 114 "shaders/include/pt_core.slang"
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


#line 38 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* vcmParams_0;
    uint device* vcmLightPaths_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    float device* envPixels_0;
    float device* lighting_0;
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


#line 69 "shaders/include/pt_core.slang"
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 91
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 112
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 124
    uint _S1 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S1].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S1].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_4)
{

#line 132
    return (as_type<float>((kernelContext_4->params_0[i_1])));
}


#line 1093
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

#line 1102
    float _S3 = min(floor(_S2), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S3 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S2 - _S3)) );
}


#line 98
struct Rng_0
{
    uint state_0;
};


#line 101
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S4 = pcg_0(this_0->state_0);

#line 103
    this_0->state_0 = _S4;
    return float(_S4 >> 8U) * 5.9604644775390625e-08f;
}


#line 678
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 1058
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
    uint prevN_0;
    float prevPTree_0;
    float prevPEnv_0;
    bool prevTransmissive_0;
    float visLit_0;
    float visTotal_0;
    Parts_0 parts_0;
};


#line 1113
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_1 = kernelContext_5->params_0[int(0)];
    uint h_0 = kernelContext_5->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1117
    uint fullW_0;
    if(kernelContext_5->params_0[int(108)] > 0U)
    {

#line 1118
        fullW_0 = kernelContext_5->params_0[int(108)];

#line 1118
    }
    else
    {

#line 1118
        fullW_0 = w_1;

#line 1118
    }

#line 1118
    uint fullH_0;
    if(kernelContext_5->params_0[int(109)] > 0U)
    {

#line 1119
        fullH_0 = kernelContext_5->params_0[int(109)];

#line 1119
    }
    else
    {

#line 1119
        fullH_0 = h_0;

#line 1119
    }
    float fpx_0 = float(px_0 + kernelContext_5->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_5->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_5->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_5->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1125
    float _S5 = pf_0(2U, kernelContext_5);

#line 1125
    float _S6 = pf_0(105U, kernelContext_5);

#line 1125
    float pixelAspect_0;

    if(_S6 > 0.0f)
    {

#line 1127
        float _S7 = pf_0(105U, kernelContext_5);

#line 1127
        pixelAspect_0 = _S7;

#line 1127
    }
    else
    {

#line 1127
        pixelAspect_0 = 1.0f;

#line 1127
    }
    float _S8 = float(fullW_0);

#line 1128
    float _S9 = float(fullH_0);

#line 1128
    float aspect_0 = _S8 / _S9 * pixelAspect_0;
    float _S10 = 2.0f * (fpx_0 + qPix_0.x) / _S8 - 1.0f;

#line 1129
    float _S11 = pf_0(39U, kernelContext_5);

#line 1129
    float u_0 = (_S10 + _S11) * aspect_0 * _S5;
    float _S12 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S9;

#line 1130
    float _S13 = pf_0(40U, kernelContext_5);

#line 1130
    float v_1 = (_S12 + _S13) * _S5;
    bool isOrtho_0 = (kernelContext_5->params_0[int(100)] & 1U) != 0U;

#line 1131
    float3 lens_0;
    if(isOrtho_0)
    {

#line 1132
        lens_0 = float3(u_0, v_1, 0.0f);

#line 1132
    }
    else
    {

#line 1132
        lens_0 = float3(0.0f) ;

#line 1132
    }

#line 1132
    float _S14 = pf_0(3U, kernelContext_5);

#line 1132
    float3 dc_0;


    if(_S14 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S15 = kernelContext_5->params_0[int(103)];

#line 1138
        float _S16 = pf_0(104U, kernelContext_5);

#line 1138
        float2 lp_0 = sampleAperture_0(qLens_0, _S14, _S15, _S16);
        if(isOrtho_0)
        {

#line 1139
            float _S17 = pf_0(4U, kernelContext_5);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S18 = normalize(float3(u_0, v_1, - _S17) - lens_1);

#line 1143
            lens_0 = lens_1;

#line 1143
            dc_0 = _S18;

#line 1139
        }
        else
        {

#line 1147
            float3 _S19 = float3(u_0, v_1, -1.0f);

#line 1147
            float _S20 = pf_0(4U, kernelContext_5);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S21 = normalize(_S19 * float3(_S20)  - lens_2);

#line 1149
            lens_0 = lens_2;

#line 1149
            dc_0 = _S21;

#line 1139
        }

#line 1135
    }
    else
    {

#line 1154
        if(isOrtho_0)
        {

#line 1154
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 1154
        }
        else
        {

#line 1154
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 1154
        }

#line 1135
    }

#line 1156
    thread PathState_0 s_1;

#line 1156
    float _S22 = pf_0(98U, kernelContext_5);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 1160
        float st_0 = _S23 * _S22;

#line 1160
        float _S24 = pf_0(9U, kernelContext_5);

#line 1160
        float _S25 = pf_0(13U, kernelContext_5);

#line 1160
        float _S26 = pf_0(17U, kernelContext_5);

#line 1167
        float3 _S27 = float3(_S24, _S25, _S26);

#line 1167
        float _S28 = pf_0(87U, kernelContext_5);

#line 1167
        float _S29 = pf_0(91U, kernelContext_5);

#line 1167
        float _S30 = pf_0(95U, kernelContext_5);

        float3 _S31 = float3(st_0) ;

#line 1166
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 1166
        float _S32 = pf_0(10U, kernelContext_5);

#line 1166
        float _S33 = pf_0(14U, kernelContext_5);

#line 1166
        float _S34 = pf_0(18U, kernelContext_5);

#line 1172
        float3 _S35 = float3(_S32, _S33, _S34);

#line 1172
        float _S36 = pf_0(88U, kernelContext_5);

#line 1172
        float _S37 = pf_0(92U, kernelContext_5);

#line 1172
        float _S38 = pf_0(96U, kernelContext_5);

#line 1171
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 1171
        float _S39 = pf_0(11U, kernelContext_5);

#line 1171
        float _S40 = pf_0(15U, kernelContext_5);

#line 1171
        float _S41 = pf_0(19U, kernelContext_5);

#line 1177
        float3 _S42 = float3(_S39, _S40, _S41);

#line 1177
        float _S43 = pf_0(89U, kernelContext_5);

#line 1177
        float _S44 = pf_0(93U, kernelContext_5);

#line 1177
        float _S45 = pf_0(97U, kernelContext_5);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 1158
    }
    else
    {

#line 1158
        uint r_1 = 0U;

#line 1189
        for(;;)
        {

#line 1189
            if(r_1 < 3U)
            {
            }
            else
            {

#line 1189
                break;
            }
            uint _S46 = 4U * r_1;

#line 1191
            uint _S47 = 8U + _S46;

#line 1191
            uint _S48 = 9U + _S46;

#line 1191
            uint _S49 = 10U + _S46;

#line 1191
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * lens_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * lens_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * lens_0.z + (as_type<float>((kernelContext_5->params_0[11U + _S46])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * dc_0.z;

#line 1189
            r_1 = r_1 + 1U;

#line 1189
        }

#line 1194
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 1158
    }

#line 1196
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
    (&s_1)->prevN_0 = 0U;
    (&s_1)->prevPTree_0 = 0.0f;
    (&s_1)->prevPEnv_0 = 0.0f;
    (&s_1)->prevTransmissive_0 = false;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S50 = float3(0.0f) ;

#line 1212
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 1212
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 1212
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 1212
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 1212
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 1212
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


#line 1082 "shaders/include/pt_core.slang"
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


#line 1216 "shaders/include/pt_core.slang"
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

#line 1225
        bool _S56 = ((&q_1)->next());

#line 1225
        if(_S56)
        {
        }
        else
        {

#line 1225
            break;
        }

#line 1225
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1227
    bool _S58 = _S57 == 1U;

#line 1227
    (&h_1)->hit_0 = _S58;

#line 1227
    uint _S59;
    if(_S58)
    {

#line 1228
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 1228
        _S59 = _S60;

#line 1228
    }
    else
    {

#line 1228
        _S59 = 0U;

#line 1228
    }

#line 1228
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 1229
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 1229
        _S59 = _S61;

#line 1229
    }
    else
    {

#line 1229
        _S59 = 0U;

#line 1229
    }

#line 1229
    (&h_1)->prim_0 = _S59;

#line 1229
    float _S62;
    if((&h_1)->hit_0)
    {

#line 1230
        float _S63 = ((&q_1)->get_committed_distance());

#line 1230
        _S62 = _S63;

#line 1230
    }
    else
    {

#line 1230
        _S62 = 0.0f;

#line 1230
    }

#line 1230
    (&h_1)->t_0 = _S62;

#line 1230
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 1231
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1231
        _S64 = _S65;

#line 1231
    }
    else
    {

#line 1231
        _S64 = float2(0.0f) ;

#line 1231
    }

#line 1231
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1252
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_8)
{

#line 1252
    float _S66 = pf_0(101U, kernelContext_8);

#line 1252
    float _S67 = pf_0(102U, kernelContext_8);

#line 1252
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1256
        _S68 = _S67 <= 0.0f;

#line 1256
    }
    else
    {

#line 1256
        _S68 = false;

#line 1256
    }

#line 1256
    if(_S68)
    {

#line 1256
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_8);
        return _S69;
    }

#line 1257
    float _S70 = pf_0(10U, kernelContext_8);

#line 1257
    float _S71 = pf_0(14U, kernelContext_8);

#line 1257
    float _S72 = pf_0(18U, kernelContext_8);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1259
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1260
        tMin_1 = _S66 / _S73;

#line 1260
    }
    else
    {

#line 1260
        tMin_1 = 0.0f;

#line 1260
    }

#line 1260
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1261
        tMax_1 = _S67 / _S73;

#line 1261
    }
    else
    {

#line 1261
        tMax_1 = 1.00000001504746622e+30f;

#line 1261
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1265
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_8);

    return _S74;
}


#line 1246
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_9)
{

#line 1246
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 1248
        rayMask_1 = 2U;

#line 1248
    }
    else
    {

#line 1248
        if(cls_1 == 1U)
        {

#line 1248
            rayMask_1 = 4U;

#line 1248
        }
        else
        {

#line 1248
            rayMask_1 = 8U;

#line 1248
        }

#line 1248
    }

#line 1248
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_9);
    return _S75;
}


#line 404
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 397
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_0 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_3);
    return float3(kernelContext_11->envPixels_0[o_0], kernelContext_11->envPixels_0[o_0 + 1U], kernelContext_11->envPixels_0[o_0 + 2U]);
}


#line 414
float3 envRadiance_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_4;

#line 416
    thread uint j_2;

#line 416
    envCoords_0(d_1, &i_4, &j_2, kernelContext_12);

#line 416
    float3 _S76 = envTexel_0(i_4, j_2, kernelContext_12);

    return _S76;
}


#line 310
float lum_0(float3 c_0)
{

#line 310
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 448
float envPdf_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_5;

#line 450
    thread uint j_3;

#line 450
    envCoords_0(d_2, &i_5, &j_3, kernelContext_13);

#line 450
    float3 _S77 = envTexel_0(i_5, j_3, kernelContext_13);

    float _S78 = lum_0(_S77);

#line 452
    float _S79 = pf_0(26U, kernelContext_13);

#line 452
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


#line 423 "shaders/include/pt_core.slang"
float3 envRadianceBilinear_0(float3 d_3, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_3 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_3.x, - d_3.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S89 = h_3 - 1U;

#line 430
    float fy_0 = clamp(acos(clamp(d_3.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S89));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S90 = int(w_3);

#line 435
    int _S91 = i0_0 % _S90;

#line 435
    int _S92 = (_S91 + _S90) % _S90;

#line 435
    uint x0_0 = uint(_S92);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S89)));
    uint _S93 = min(y0_0 + 1U, _S89);

#line 438
    float3 _S94 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 438
    float3 _S95 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 438
    float3 _S96 = envTexel_0(x0_0, _S93, kernelContext_15);

#line 438
    float3 _S97 = envTexel_0(x1_0, _S93, kernelContext_15);

#line 443
    float3 _S98 = float3(tx_0) ;

#line 443
    return mix(mix(_S94, _S95, _S98), mix(_S96, _S97, _S98), float3(ty_0) );
}


#line 134
float3 clampIndirect_0(uint depth_0, float3 c_1, KernelContext_0 thread* kernelContext_16)
{
    float limit_0 = (as_type<float>((kernelContext_16->params_0[int(83)])));

#line 136
    bool _S99;
    if(depth_0 > 0U)
    {

#line 137
        _S99 = limit_0 > 0.0f;

#line 137
    }
    else
    {

#line 137
        _S99 = false;

#line 137
    }

#line 137
    float3 _S100;

#line 137
    if(_S99)
    {
        float _S101 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S101 > limit_0)
        {

#line 140
            _S100 = c_1 * float3((limit_0 / _S101)) ;

#line 140
        }
        else
        {

#line 140
            _S100 = c_1;

#line 140
        }

#line 137
    }
    else
    {

#line 137
        _S100 = c_1;

#line 137
    }

#line 143
    return _S100;
}


#line 717
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_2)
{
    if(depth_1 == 0U)
    {

#line 720
        this_1->emission_0 = this_1->emission_0 + c_2;

#line 719
    }
    else
    {

#line 721
        if(cls_2 == 0U)
        {

#line 722
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_2;

#line 721
        }
        else
        {

#line 723
            if(cls_2 == 1U)
            {

#line 724
                this_1->specular_0 = this_1->specular_0 + c_2;

#line 723
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_2;

#line 723
            }

#line 721
        }

#line 719
    }

#line 727
    return;
}


#line 343
void addLightGroup_0(uint pixel_1, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_17)
{

#line 343
    bool _S102;

    if(any(isnan(rad_0)))
    {

#line 345
        _S102 = true;

#line 345
    }
    else
    {

#line 345
        _S102 = any(isinf(rad_0));

#line 345
    }

#line 345
    if(_S102)
    {

#line 346
        return;
    }

#line 347
    uint o_1 = 89U * pixel_1 + 65U + (group_0 & 7U) * 3U;
    float device* _S103 = kernelContext_17->lighting_0+o_1;

#line 348
    *_S103 = *_S103 + rad_0.x;
    float device* _S104 = kernelContext_17->lighting_0+(o_1 + 1U);

#line 349
    *_S104 = *_S104 + rad_0.y;
    float device* _S105 = kernelContext_17->lighting_0+(o_1 + 2U);

#line 350
    *_S105 = *_S105 + rad_0.z;
    return;
}


#line 479
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_18)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_18->texInfo_0[ti_0 + 1U], kernelContext_18->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_18->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_18->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 755
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_19)
{
    uint _S106 = instIdx_0 * 16U;

#line 757
    uint mi_0 = kernelContext_19->instances_0[_S106 + 2U] * 48U;
    float op_0 = kernelContext_19->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_19->materials_0[mi_0 + 23U]);

#line 759
    bool _S107;
    if(tex_1 > 0U)
    {

#line 760
        _S107 = op_0 > 0.0f;

#line 760
    }
    else
    {

#line 760
        _S107 = false;

#line 760
    }

#line 760
    float op_1;

#line 760
    if(_S107)
    {
        uint tri_0 = kernelContext_19->instances_0[_S106 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_19->instances_0[_S106];
        float2 uv0_0 = float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_0] + vo_0)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_0] + vo_0) + 1U]);
        uint _S108 = tri_0 + 1U;
        uint _S109 = tri_0 + 2U;

#line 766
        float3 _S110 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S108] + vo_0)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S108] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S109] + vo_0)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S109] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_19);

#line 766
        op_1 = op_0 * _S110.x;

#line 760
    }
    else
    {

#line 760
        op_1 = op_0;

#line 760
    }

#line 769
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
    float _S111 = f_0.x;

#line 384
    float _S112 = f_0.y;

#line 384
    float _S113 = 1.0f - abs(_S111) - abs(_S112);

#line 384
    thread float3 n_0 = float3(_S111, _S112, _S113);
    if(_S113 < 0.0f)
    {

#line 385
        float _S114;

        if((n_0.x) >= 0.0f)
        {

#line 387
            _S114 = 1.0f;

#line 387
        }
        else
        {

#line 387
            _S114 = -1.0f;

#line 387
        }

#line 387
        float _S115;

#line 387
        if((n_0.y) >= 0.0f)
        {

#line 387
            _S115 = 1.0f;

#line 387
        }
        else
        {

#line 387
            _S115 = -1.0f;

#line 387
        }
        n_0.xy = (float2(1.0f)  - abs(n_0.yx)) * float2(_S114, _S115);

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
VcmLightVertex_0 vcmLoadLightVertex_0(uint idx_0, KernelContext_0 thread* kernelContext_20)
{
    uint o_2 = idx_0 * 20U;
    thread VcmLightVertex_0 v_3;
    (&v_3)->pos_0 = float3((as_type<float>((*(kernelContext_20->vcmLightVerts_0+o_2)))), (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 1U))))), (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 2U))))));
    uint device* _S116 = kernelContext_20->vcmLightVerts_0+(o_2 + 3U);
    (&v_3)->pathLen_1 = (*_S116) & 255U;
    (&v_3)->flags_0 = ((*_S116) >> 8U) & 255U;
    (&v_3)->matIdx_0 = (*_S116) >> 16U;
    (&v_3)->thr_1 = float4((as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 4U))))), (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 5U))))), (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 6U))))), (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 7U))))));

#line 475
    (&v_3)->dVCM_0 = (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 8U)))));
    (&v_3)->dVC_0 = (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 9U)))));
    (&v_3)->dVM_0 = (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 10U)))));
    (&v_3)->lambdaHero_0 = (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 11U)))));
    (&v_3)->wo_0 = vcmOctDecode_0(*(kernelContext_20->vcmLightVerts_0+(o_2 + 12U)));
    (&v_3)->ns_0 = vcmOctDecode_0(*(kernelContext_20->vcmLightVerts_0+(o_2 + 13U)));
    (&v_3)->ng_0 = vcmOctDecode_0(*(kernelContext_20->vcmLightVerts_0+(o_2 + 14U)));
    float2 rg_0 = vcmUnpackHalf2_0(*(kernelContext_20->vcmLightVerts_0+(o_2 + 15U)));
    float2 br_0 = vcmUnpackHalf2_0(*(kernelContext_20->vcmLightVerts_0+(o_2 + 16U)));
    float2 mi_1 = vcmUnpackHalf2_0(*(kernelContext_20->vcmLightVerts_0+(o_2 + 17U)));
    float2 cc_0 = vcmUnpackHalf2_0(*(kernelContext_20->vcmLightVerts_0+(o_2 + 18U)));
    (&v_3)->albedo_0 = float3(rg_0.x, rg_0.y, br_0.x);
    (&v_3)->rough_0 = br_0.y;
    (&v_3)->metallic_0 = mi_1.x;
    (&v_3)->ior_0 = mi_1.y;
    (&v_3)->coat_0 = cc_0.x;
    (&v_3)->coatRough_0 = cc_0.y;
    (&v_3)->guideKey_0 = *(kernelContext_20->vcmLightVerts_0+(o_2 + 19U));
    return v_3;
}


#line 1043
float vcmHgPhase_0(float cosTheta_0, float g_0)
{
    float g2_0 = g_0 * g_0;
    float _S117 = max(1.0f + g2_0 - 2.0f * g_0 * cosTheta_0, 9.9999997473787516e-05f);
    return (1.0f - g2_0) / (12.566370964050293f * _S117 * sqrt(_S117));
}


#line 20 "shaders/include/spectral.slang"
float3 cie1931Xyz_0(float lam_0)
{
    float _S118 = lam_0 - 442.0f;

#line 22
    float _S119;

#line 22
    if(lam_0 < 442.0f)
    {

#line 22
        _S119 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S119 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S118 * _S119;
    float _S120 = lam_0 - 599.79998779296875f;

#line 23
    if(lam_0 < 599.79998779296875f)
    {

#line 23
        _S119 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S119 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S120 * _S119;
    float _S121 = lam_0 - 501.10000610351562f;

#line 24
    if(lam_0 < 501.10000610351562f)
    {

#line 24
        _S119 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S119 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S121 * _S119;
    float x_2 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S122 = lam_0 - 568.79998779296875f;

#line 27
    if(lam_0 < 568.79998779296875f)
    {

#line 27
        _S119 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S119 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S122 * _S119;
    float _S123 = lam_0 - 530.9000244140625f;

#line 28
    if(lam_0 < 530.9000244140625f)
    {

#line 28
        _S119 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S119 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S123 * _S119;
    float y_0 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S124 = lam_0 - 437.0f;

#line 31
    if(lam_0 < 437.0f)
    {

#line 31
        _S119 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S119 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S124 * _S119;
    float _S125 = lam_0 - 459.0f;

#line 32
    if(lam_0 < 459.0f)
    {

#line 32
        _S119 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S119 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S125 * _S119;

    return float3(x_2, y_0, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_1)
{
    float3 xyz_0 = cie1931Xyz_0(lam_1);

    float _S126 = xyz_0.x;

#line 43
    float _S127 = xyz_0.y;

#line 43
    float _S128 = xyz_0.z;



    return float3(3.2404541969299316f * _S126 - 1.5371384620666504f * _S127 - 0.49853140115737915f * _S128, -0.96926599740982056f * _S126 + 1.8760107755661011f * _S127 + 0.041556000709533691f * _S128, 0.055643398314714432f * _S126 - 0.20402589440345764f * _S127 + 1.057225227355957f * _S128) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}



float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_0 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S129 = rgb_0.x;

#line 58
    float _S130 = rgb_0.y;

#line 58
    float _S131 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S129 - 0.014611000195145607f * _S130 + 0.039239998906850815f * _S131, -0.17695799469947815f * _S129 + 1.2392250299453735f * _S130 - 0.0622670017182827f * _S131, 0.048197001218795776f * _S129 - 0.034299999475479126f * _S130 + 0.98610299825668335f * _S131), float3(s1_0 * s2_0, s1_0 * (1.0f - s2_0), 1.0f - s1_0)), 0.0f);
}


#line 328 "shaders/include/vcm_core.slang"
bool vcmSpectralEnabled_0(KernelContext_0 thread* kernelContext_21)
{

#line 328
    return (kernelContext_21->vcmParams_0[int(3)] & 16U) != 0U;
}


#line 10 "shaders/include/spectral.slang"
float4 sampleHeroWavelengths_0(float u_2)
{

#line 16
    return float4(380.0f)  + float4(fract(u_2), fract(u_2 + 0.25f), fract(u_2 + 0.5f), fract(u_2 + 0.75f)) * float4(340.0f) ;
}


#line 162 "shaders/include/pt_core.slang"
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 176
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_22)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_22->instances_0[base_0]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_22->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_22->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_22->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 160
float3 vertexPos_0(uint v_4, KernelContext_0 thread* kernelContext_23)
{

#line 160
    uint _S132 = 3U * v_4;

#line 160
    return float3(kernelContext_23->positions_0[_S132], kernelContext_23->positions_0[_S132 + 1U], kernelContext_23->positions_0[_S132 + 2U]);
}


#line 185
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_1, float3 ng_1, float rayT_0)
{

    return p_1 + ng_1 * float3(max(max(max(abs(p_1.x), abs(p_1.y)), max(abs(p_1.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 221 "shaders/include/pt_core.slang"
float3 vertexNormal_0(uint v_5, KernelContext_0 thread* kernelContext_24)
{

#line 221
    uint _S133 = 3U * v_5;

#line 221
    return float3(kernelContext_24->vnormals_0[_S133], kernelContext_24->vnormals_0[_S133 + 1U], kernelContext_24->vnormals_0[_S133 + 2U]);
}


#line 169
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 193
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S134 = xf_2->r1_0.xyz;

#line 195
    float3 _S135 = xf_2->r2_0.xyz;

#line 195
    float3 c0_1 = cross(_S134, _S135);
    float3 _S136 = xf_2->r0_0.xyz;

#line 196
    float s_2;

#line 196
    if((dot(_S136, c0_1)) < 0.0f)
    {

#line 196
        s_2 = -1.0f;

#line 196
    }
    else
    {

#line 196
        s_2 = 1.0f;

#line 196
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_2)  * c0_1;
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S135, _S136);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S136, _S134);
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
    float3 _S137 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_4, _S137), 0.0f))  * _S137;
}

float3 shadingPointOffset_0(float3 p_2, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_2)
{

#line 20
    float3 _S138 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S139 = float3(b1_0) ;

#line 20
    float3 _S140 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S138 * n0_0 + _S139 * n1_0 + _S140 * n2_0, ng_2)) < 0.0f)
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
    return p_2 + _S138 * terminatorLift_0(p_2 - p0_0, float3(s_3)  * n0_0) + _S139 * terminatorLift_0(p_2 - p1_0, float3(s_3)  * n1_0) + _S140 * terminatorLift_0(p_2 - p2_0, float3(s_3)  * n2_0);
}


#line 88 "shaders/include/spectral.slang"
float dispersiveIorNm_0(float ior_1, float dispersion_0, float lamNm_0)
{
    float lam_3 = clamp(lamNm_0, 380.0f, 720.0f);

    return max(ior_1 + (ior_1 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_3 * lam_3) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 279 "shaders/include/pt_core.slang"
void basis_0(float3 n_3, float3 thread* t_1, float3 thread* b_0)
{

#line 279
    float3 a_1;

    if((abs(n_3.x)) > 0.89999997615814209f)
    {

#line 281
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 281
    }
    else
    {

#line 281
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 281
    }
    float3 _S141 = normalize(cross(n_3, a_1));

#line 282
    *b_0 = _S141;
    *t_1 = cross(_S141, n_3);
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



VcmHitInfo_0 vcmDecodeHit_0(const Hit_0 thread* hq_0, float3 org_4, float3 dir_4, float pathLen_2, float lambdaDisp_0, KernelContext_0 thread* kernelContext_25)
{
    float3 _S142 = float3(0.0f) ;

#line 536
    thread VcmHitInfo_0 hi_0;

#line 536
    (&hi_0)->hit_1 = _S142;

#line 536
    (&hi_0)->p_3 = _S142;

#line 536
    (&hi_0)->nOut_0 = _S142;

#line 536
    (&hi_0)->ng_3 = _S142;

#line 536
    (&hi_0)->n_4 = _S142;

#line 536
    (&hi_0)->T_0 = _S142;

#line 536
    (&hi_0)->B_0 = _S142;

#line 536
    (&hi_0)->albedo_1 = _S142;

#line 536
    (&hi_0)->le_1 = _S142;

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
    (&hi_0)->sheenColor_0 = _S142;

#line 536
    (&hi_0)->sheenRough_0 = 0.0f;

#line 536
    (&hi_0)->iridescence_0 = 0.0f;

#line 536
    (&hi_0)->iridescenceIor_0 = 0.0f;

#line 536
    (&hi_0)->iridescenceThickness_0 = 0.0f;

#line 536
    (&hi_0)->volAbs_0 = _S142;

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
    float _S143 = hq_0->t_0;
    (&hi_0)->hitT_0 = hq_0->t_0;

    uint inst_1 = hq_0->inst_0 * 16U;
    uint tri_1 = kernelContext_25->instances_0[inst_1 + 1U] + 3U * hq_0->prim_0;
    uint vo_1 = kernelContext_25->instances_0[inst_1];
    uint i0_1 = kernelContext_25->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_25->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_25->indices_0[tri_1 + 2U] + vo_1;

#line 546
    InstXform_0 _S144 = loadInstXform_0(inst_1 + 4U, kernelContext_25);

#line 546
    float3 _S145 = vertexPos_0(i0_1, kernelContext_25);

#line 546
    thread InstXform_0 _S146 = _S144;

#line 546
    float3 _S147 = xformPoint_0(&_S146, _S145);

#line 546
    float3 _S148 = vertexPos_0(i1_0, kernelContext_25);

#line 546
    thread InstXform_0 _S149 = _S144;

#line 546
    float3 _S150 = xformPoint_0(&_S149, _S148);

#line 546
    float3 _S151 = vertexPos_0(i2_0, kernelContext_25);

#line 546
    thread InstXform_0 _S152 = _S144;

#line 546
    float3 _S153 = xformPoint_0(&_S152, _S151);

#line 551
    float3 e1_0 = _S150 - _S147;
    float3 e2_0 = _S153 - _S147;
    float3 _S154 = cross(e1_0, e2_0);

#line 553
    float3 nOut_1 = normalize(_S154);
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
    float3 hit_2 = org_4 + dir_4 * float3(_S143) ;
    float b1_1 = hq_0->bary_0.x;
    float b2_1 = hq_0->bary_0.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

    float3 _S155 = offsetRayT_0(hit_2, ng_4, _S143);

#line 562
    float3 _S156 = vertexNormal_0(i0_1, kernelContext_25);

#line 562
    float3 _S157 = vertexNormal_0(i1_0, kernelContext_25);

#line 562
    float3 _S158 = vertexNormal_0(i2_0, kernelContext_25);

#line 562
    float3 _S159 = float3(b0_0) ;

#line 562
    float3 _S160 = float3(b1_1) ;

#line 562
    float3 _S161 = float3(b2_1) ;



    float3 nsObj_0 = _S159 * _S156 + _S160 * _S157 + _S161 * _S158;

#line 566
    float3 ns_1;

#line 566
    float3 p_4;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 568
        thread InstXform_0 _S162 = _S144;

#line 568
        NormalXform_0 _S163 = makeNormalXform_0(&_S162);

#line 568
        thread NormalXform_0 _S164 = _S163;

#line 568
        float3 _S165 = xformNormal_0(&_S164, _S156);

#line 568
        thread NormalXform_0 _S166 = _S163;

#line 568
        float3 _S167 = xformNormal_0(&_S166, _S157);

#line 568
        thread NormalXform_0 _S168 = _S163;

#line 568
        float3 _S169 = xformNormal_0(&_S168, _S158);

#line 574
        float3 ns_2 = normalize(_S159 * _S165 + _S160 * _S167 + _S161 * _S169);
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
        p_4 = offsetRayT_0(shadingPointOffset_0(hit_2, _S147, _S150, _S153, _S165, _S167, _S169, b1_1, b2_1, ng_4), ng_4, _S143);

#line 568
    }
    else
    {

#line 568
        ns_1 = nOut_1;

#line 568
        p_4 = _S155;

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

    uint matIdx_2 = kernelContext_25->instances_0[inst_1 + 2U];
    uint mi_2 = matIdx_2 * 48U;
    uint matFlags_0 = (as_type<uint>((kernelContext_25->materials_0[mi_2 + 35U])));
    float3 albedo_2 = float3(kernelContext_25->materials_0[mi_2], kernelContext_25->materials_0[mi_2 + 1U], kernelContext_25->materials_0[mi_2 + 2U]);

#line 584
    float3 albedo_3;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S170 = 8U * i0_1;
        uint _S171 = 8U * i1_0;
        uint _S172 = 8U * i2_0;

#line 589
        albedo_3 = albedo_2 * (_S159 * float3(kernelContext_25->uvs_0[_S170 + 4U], kernelContext_25->uvs_0[_S170 + 5U], kernelContext_25->uvs_0[_S170 + 6U]) + _S160 * float3(kernelContext_25->uvs_0[_S171 + 4U], kernelContext_25->uvs_0[_S171 + 5U], kernelContext_25->uvs_0[_S171 + 6U]) + _S161 * float3(kernelContext_25->uvs_0[_S172 + 4U], kernelContext_25->uvs_0[_S172 + 5U], kernelContext_25->uvs_0[_S172 + 6U]));

#line 585
    }
    else
    {

#line 585
        albedo_3 = albedo_2;

#line 585
    }

#line 593
    uint texBase_0 = uint(kernelContext_25->materials_0[mi_2 + 10U]);
    uint texMR_0 = uint(kernelContext_25->materials_0[mi_2 + 11U]);
    uint texEm_0 = uint(kernelContext_25->materials_0[mi_2 + 12U]);
    uint texNm_0 = uint(kernelContext_25->materials_0[mi_2 + 13U]);
    float aniso_0 = clamp(kernelContext_25->materials_0[mi_2 + 32U], 0.0f, 1.0f);
    float anisoRot_0 = kernelContext_25->materials_0[mi_2 + 33U];
    uint texAniso_0 = uint(kernelContext_25->materials_0[mi_2 + 34U]);
    uint texCoat_0 = uint(kernelContext_25->materials_0[mi_2 + 36U]);
    uint texCoatRough_0 = uint(kernelContext_25->materials_0[mi_2 + 37U]);
    uint texSheenCol_0 = uint(kernelContext_25->materials_0[mi_2 + 38U]);
    uint texSheenRough_0 = uint(kernelContext_25->materials_0[mi_2 + 39U]);
    uint texTrans_0 = uint(kernelContext_25->materials_0[mi_2 + 40U]);
    uint texIrid_0 = uint(kernelContext_25->materials_0[mi_2 + 46U]);
    uint texIridThick_0 = uint(kernelContext_25->materials_0[mi_2 + 47U]);

    float2 _S173 = float2(1.0f) ;
    float3 _S174 = float3(1.0f) ;
    float3 _S175 = float3(1.0f, 0.5f, 1.0f);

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
        uint _S176 = 8U * i0_1;

#line 623
        float2 uv0_1 = float2(kernelContext_25->uvs_0[_S176], kernelContext_25->uvs_0[_S176 + 1U]);
        uint _S177 = 8U * i1_0;
        uint _S178 = 8U * i2_0;
        float2 _S179 = float2(kernelContext_25->uvs_0[_S177], kernelContext_25->uvs_0[_S177 + 1U]) - uv0_1;

#line 626
        float2 _S180 = float2(b1_1) ;

#line 626
        float2 _S181 = float2(kernelContext_25->uvs_0[_S178], kernelContext_25->uvs_0[_S178 + 1U]) - uv0_1;

#line 626
        float2 _S182 = float2(b2_1) ;

#line 626
        float2 uv_1 = uv0_1 + _S180 * _S179 + _S182 * _S181;


        float _S183 = _S179.x;

#line 629
        float _S184 = _S181.y;

#line 629
        float _S185 = _S183 * _S184;

#line 629
        float _S186 = _S179.y;

#line 629
        float _S187 = _S181.x;

#line 629
        float uvPerWorld_0 = sqrt(abs(_S185 - _S186 * _S187) / max(length(_S154), 9.99999968265522539e-21f));

#line 629
        float _S188 = pf_0(27U, kernelContext_25);
        float footprint_1 = pathLen_2 * _S188 / max(abs(dot(nOut_1, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
        if(texBase_0 > 0U)
        {

            if((matFlags_0 & 2U) != 0U)
            {
                float2 u10_0 = float2(kernelContext_25->uvs_0[_S176 + 2U], kernelContext_25->uvs_0[_S176 + 3U]);

#line 636
                texRM_0 = u10_0 + _S180 * (float2(kernelContext_25->uvs_0[_S177 + 2U], kernelContext_25->uvs_0[_S177 + 3U]) - u10_0) + _S182 * (float2(kernelContext_25->uvs_0[_S178 + 2U], kernelContext_25->uvs_0[_S178 + 3U]) - u10_0);

#line 634
            }
            else
            {

#line 634
                texRM_0 = uv_1;

#line 634
            }

#line 634
            float3 _S189 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_25);

#line 634
            albedo_3 = albedo_3 * _S189;

#line 631
        }

#line 643
        if(texMR_0 > 0U)
        {

#line 643
            float3 _S190 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 643
            texRM_0 = _S190.yz;

#line 643
        }
        else
        {

#line 643
            texRM_0 = _S173;

#line 643
        }

        if(texEm_0 > 0U)
        {

#line 645
            float3 _S191 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 645
            texEmission_0 = _S191;

#line 645
        }
        else
        {

#line 645
            texEmission_0 = _S174;

#line 645
        }

        if(texAniso_0 > 0U)
        {

#line 647
            float3 _S192 = sampleTexture_0(texAniso_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 647
            anisoTexVal_0 = _S192;

#line 647
        }
        else
        {

#line 647
            anisoTexVal_0 = _S175;

#line 647
        }

        if(texCoat_0 > 0U)
        {

#line 649
            float3 _S193 = sampleTexture_0(texCoat_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 649
            texCoatMul_0 = _S193.x;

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
            float3 _S194 = sampleTexture_0(texCoatRough_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 651
            texCoatRoughMul_0 = _S194.y;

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
            float3 _S195 = sampleTexture_0(texSheenCol_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 653
            texSheenColMul_0 = _S195;

#line 653
        }
        else
        {

#line 653
            texSheenColMul_0 = _S174;

#line 653
        }

        if(texSheenRough_0 > 0U)
        {

#line 655
            float3 _S196 = sampleTexture_0(texSheenRough_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 655
            texSheenRoughMul_0 = _S196.x;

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
            float3 _S197 = sampleTexture_0(texTrans_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 657
            texTransMul_0 = _S197.x;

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
            float3 _S198 = sampleTexture_0(texIrid_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 659
            texIridMul_0 = _S198.x;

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
            float3 _S199 = sampleTexture_0(texIridThick_0 - 1U, uv_1, footprint_1, kernelContext_25);

#line 661
            texIridThickVal_0 = _S199.y;

#line 661
        }
        else
        {

#line 661
            texIridThickVal_0 = 1.0f;

#line 661
        }

        bool _S200 = texNm_0 > 0U;

#line 663
        if(_S200)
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
            float det_0 = _S185 - _S187 * _S186;

#line 665
            float3 _S201 = float3(det_0) ;
            float3 dPdu_0 = (e1_0 * float3(_S184)  - e2_0 * float3(_S186) ) / _S201;
            float3 dPdv_0 = (e2_0 * float3(_S183)  - e1_0 * float3(_S187) ) / _S201;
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


                if(_S200)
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
                    float3 _S202 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_25);

                    float3 nt_0 = _S202 * float3(2.0f)  - float3(1.0f) ;
                    uint _S203 = mi_2 + 14U;

#line 680
                    float3 ns_3 = normalize(float3((nt_0.x * kernelContext_25->materials_0[_S203]))  * tg_1 + float3((nt_0.y * kernelContext_25->materials_0[_S203]))  * n_5 + float3(nt_0.z)  * ns_1);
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
                uvTg_0 = _S142;

#line 669
            }

#line 663
        }
        else
        {

#line 663
            hasUvTg_0 = false;

#line 663
            uvTg_0 = _S142;

#line 663
        }

#line 621
    }
    else
    {

#line 621
        texRM_0 = _S173;

#line 621
        texTransMul_0 = 1.0f;

#line 621
        hasUvTg_0 = false;

#line 621
        uvTg_0 = _S142;

#line 621
        anisoTexVal_0 = _S175;

#line 621
        texEmission_0 = _S174;

#line 621
        texCoatMul_0 = 1.0f;

#line 621
        texCoatRoughMul_0 = 1.0f;

#line 621
        texSheenColMul_0 = _S174;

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


    float metallic_2 = clamp(kernelContext_25->materials_0[mi_2 + 6U] * texRM_0.y, 0.0f, 1.0f);
    float rough_2 = clamp(kernelContext_25->materials_0[mi_2 + 7U] * texRM_0.x, 0.0f, 1.0f);
    float transmission_2 = clamp(kernelContext_25->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);
    float ior_3 = kernelContext_25->materials_0[mi_2 + 9U];
    float dispersion_2 = kernelContext_25->materials_0[mi_2 + 21U];

#line 695
    bool _S204;
    if(dispersion_2 > 0.0f)
    {

#line 696
        _S204 = transmission_2 > 0.0f;

#line 696
    }
    else
    {

#line 696
        _S204 = false;

#line 696
    }

#line 696
    if(_S204)
    {

#line 696
        _S204 = lambdaDisp_0 > 0.0f;

#line 696
    }
    else
    {

#line 696
        _S204 = false;

#line 696
    }

#line 696
    float ior_4;

#line 696
    if(_S204)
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


    float _S205 = max(rough_2 * rough_2, 0.0010000000474974513f);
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
                float3 _S206 = normalize(tg_2);

#line 710
                T_1 = _S206;
                B_1 = cross(n_5, _S206);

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
        float2 _S207 = float2(cs_0, sn_0);

#line 724
        float2 dir2_0;
        if(texAniso_0 > 0U)
        {
            float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S208 = mapDir_1.x;

#line 732
                float _S209 = mapDir_1.y;

#line 732
                dir2_0 = float2(cs_0 * _S208 - sn_0 * _S209, sn_0 * _S208 + cs_0 * _S209);

#line 729
            }
            else
            {

#line 729
                dir2_0 = _S207;

#line 729
            }

#line 729
            alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 725
        }
        else
        {

#line 725
            dir2_0 = _S207;

#line 725
            alphaX_1 = aniso_0;

#line 725
        }

#line 736
        float3 _S210 = normalize(float3(dir2_0.x)  * T_1 + float3(dir2_0.y)  * B_1);

#line 736
        T_1 = _S210;
        B_1 = cross(n_5, _S210);

#line 737
        alphaX_1 = max(mix(_S205, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 703
    }
    else
    {

#line 743
        basis_0(n_5, &T_1, &B_1);

#line 743
        alphaX_1 = _S205;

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
    (&hi_0)->le_1 = float3(kernelContext_25->materials_0[mi_2 + 3U], kernelContext_25->materials_0[mi_2 + 4U], kernelContext_25->materials_0[mi_2 + 5U]) * texEmission_0;
    (&hi_0)->metallic_1 = metallic_2;
    (&hi_0)->rough_1 = rough_2;
    (&hi_0)->alpha_0 = _S205;
    (&hi_0)->alphaX_0 = alphaX_1;
    (&hi_0)->alphaY_0 = _S205;
    (&hi_0)->transmission_1 = transmission_2;
    (&hi_0)->ior_2 = ior_4;
    (&hi_0)->dispersion_1 = dispersion_2;
    if(outside_1)
    {

#line 763
        texCoatMul_0 = clamp(kernelContext_25->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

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
    (&hi_0)->coatRough_1 = clamp(kernelContext_25->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
    if(outside_1)
    {

#line 765
        ng_4 = float3(kernelContext_25->materials_0[mi_2 + 18U], kernelContext_25->materials_0[mi_2 + 19U], kernelContext_25->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 765
    }
    else
    {

#line 765
        ng_4 = _S142;

#line 765
    }

#line 765
    (&hi_0)->sheenColor_0 = ng_4;
    (&hi_0)->sheenRough_0 = max(kernelContext_25->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
    if(outside_1)
    {

#line 767
        texCoatMul_0 = clamp(kernelContext_25->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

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
    (&hi_0)->iridescenceIor_0 = max(kernelContext_25->materials_0[mi_2 + 43U], 1.0f);
    (&hi_0)->iridescenceThickness_0 = mix(kernelContext_25->materials_0[mi_2 + 44U], kernelContext_25->materials_0[mi_2 + 45U], texIridThickVal_0);
    (&hi_0)->volAbs_0 = clamp(float3(kernelContext_25->materials_0[mi_2 + 28U], kernelContext_25->materials_0[mi_2 + 29U], kernelContext_25->materials_0[mi_2 + 30U]), _S142, _S174);
    (&hi_0)->volDensity_0 = max(kernelContext_25->materials_0[mi_2 + 31U], 0.0f);
    (&hi_0)->outside_0 = outside_1;
    (&hi_0)->matIdx_1 = matIdx_2;
    return hi_0;
}


#line 324 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_2, KernelContext_0 thread* kernelContext_26)
{

#line 324
    return kernelContext_26->lights_0[kernelContext_26->params_0[int(5)] * 20U + 5888U + 2U * inst_2 + 1U];
}


#line 323
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_27)
{

#line 323
    return kernelContext_27->lights_0[kernelContext_27->params_0[int(5)] * 20U + 5888U + 2U * inst_3];
}


uint emitterLightGroup_0(float packed_0)
{

#line 327
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 328
float emitterSpreadCos_0(float packed_1)
{

#line 328
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 335
        return 1.0f;
    }

#line 336
    if(cosOut_0 <= cosHalf_0)
    {

#line 337
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 266
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_1 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_1 >= 1.0f)
    {

#line 270
        return 1.0f;
    }

#line 271
    float cost_0 = sqrt(1.0f - s2_1);
    float _S211 = eta_0 * cost_0;

#line 272
    float rs_0 = (cosi_0 - _S211) / (cosi_0 + _S211);
    float _S212 = eta_0 * cosi_0;

#line 273
    float rp_0 = (_S212 - cost_0) / (_S212 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 321
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_28)
{

#line 321
    return (as_type<float>((kernelContext_28->lights_0[kernelContext_28->params_0[int(5)] * 20U + i_6])));
}


#line 522
float ggxAlbedo_0(float cosO_0, float alpha_1, KernelContext_0 thread* kernelContext_29)
{
    float x_3 = saturate(cosO_0) * 31.0f;
    float y_1 = saturate(sqrt(alpha_1)) * 31.0f;
    uint _S213 = min(uint(x_3), 30U);
    uint _S214 = min(uint(y_1), 30U);
    float fx_1 = x_3 - float(_S213);
    float fy_1 = y_1 - float(_S214);
    uint _S215 = _S214 * 32U + _S213;

#line 530
    float _S216 = albedoAt_0(_S215, kernelContext_29);

#line 530
    float _S217 = albedoAt_0(_S215 + 1U, kernelContext_29);

#line 530
    float a_2 = mix(_S216, _S217, fx_1);
    uint _S218 = (_S214 + 1U) * 32U + _S213;

#line 531
    float _S219 = albedoAt_0(_S218, kernelContext_29);

#line 531
    float _S220 = albedoAt_0(_S218 + 1U, kernelContext_29);
    return mix(a_2, mix(_S219, _S220, fx_1), fy_1);
}


#line 549
float dielectricAlbedo_0(float cosO_1, float rough_3, float ior_5, bool outside_2, KernelContext_0 thread* kernelContext_30)
{
    float x_4 = saturate(cosO_1) * 15.0f;
    float y_2 = saturate(rough_3) * 15.0f;
    float z_0 = clamp((ior_5 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S221 = min(uint(x_4), 14U);
    uint _S222 = min(uint(y_2), 14U);
    uint z0_0 = uint(z_0);
    float _S223 = x_4 - float(_S221);
    float _S224 = y_2 - float(_S222);
    float fz_0 = z_0 - float(z0_0);

#line 559
    uint k_0;
    if(outside_2)
    {

#line 560
        k_0 = 0U;

#line 560
    }
    else
    {

#line 560
        k_0 = 9U;

#line 560
    }

#line 560
    uint _S225 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_3;

#line 561
    k_0 = 0U;
    for(;;)
    {

#line 562
        if(k_0 < 2U)
        {
        }
        else
        {

#line 562
            break;
        }

        uint _S226 = 1280U + (_S225 + ((z0_0 + k_0) * 16U + _S222) * 16U + _S221);

#line 565
        float _S227 = albedoAt_0(_S226, kernelContext_30);

#line 565
        float _S228 = albedoAt_0(_S226 + 1U, kernelContext_30);

#line 565
        float a_3 = mix(_S227, _S228, _S223);
        uint _S229 = _S226 + 16U;

#line 566
        float _S230 = albedoAt_0(_S229, kernelContext_30);

#line 566
        float _S231 = albedoAt_0(_S229 + 1U, kernelContext_30);
        c_3[k_0] = mix(a_3, mix(_S230, _S231, _S223), _S224);

#line 562
        k_0 = k_0 + 1U;

#line 562
    }

#line 569
    return mix(c_3[int(0)], c_3[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_31)
{
    float x_5 = saturate(cosO_2) * 15.0f;
    float y_3 = saturate(r_2) * 15.0f;
    uint _S232 = min(uint(x_5), 14U);
    uint _S233 = min(uint(y_3), 14U);
    float fx_2 = x_5 - float(_S232);
    float fy_2 = y_3 - float(_S233);
    uint _S234 = 1024U + _S233 * 16U + _S232;

#line 581
    float _S235 = albedoAt_0(_S234, kernelContext_31);

#line 581
    float _S236 = albedoAt_0(_S234 + 1U, kernelContext_31);

#line 581
    float a_4 = mix(_S235, _S236, fx_2);
    uint _S237 = 1024U + (_S233 + 1U) * 16U + _S232;

#line 582
    float _S238 = albedoAt_0(_S237, kernelContext_31);

#line 582
    float _S239 = albedoAt_0(_S237 + 1U, kernelContext_31);
    return mix(a_4, mix(_S238, _S239, fx_2), fy_2);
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
    float _S240 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S240;
    float _S241 = n1_1 * cos1_0;

#line 110
    float _S242 = n2_1 * _S240;

#line 110
    *rs_1 = (_S241 - _S242) / max(_S241 + _S242, 9.99999997475242708e-07f);
    float _S243 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S243 - n1_1 * *cos2_0) / max(_S243 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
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
    float3 _S244 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S244;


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


#line 489 "shaders/include/pt_core.slang"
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
Surface_0 vcmMakeSurface_0(const VcmHitInfo_0 thread* hi_1, float3 woW_0, float3 thread* woL_0, KernelContext_0 thread* kernelContext_32)
{
    *woL_0 = float3(dot(woW_0, hi_1->T_0), dot(woW_0, hi_1->B_0), max(dot(woW_0, hi_1->n_4), 9.9999997473787516e-05f));
    thread Surface_0 s_4;

#line 781
    float3 _S245 = hi_1->albedo_1;
    (&s_4)->albedo_5 = hi_1->albedo_1;

#line 782
    float _S246 = hi_1->metallic_1;
    (&s_4)->metallic_5 = hi_1->metallic_1;
    (&s_4)->alpha_2 = hi_1->alpha_0;

#line 784
    float _S247 = hi_1->alphaX_0;
    (&s_4)->alphaX_2 = hi_1->alphaX_0;

#line 785
    float _S248 = hi_1->alphaY_0;
    (&s_4)->alphaY_1 = hi_1->alphaY_0;

#line 786
    float _S249 = hi_1->transmission_1;
    (&s_4)->transmission_3 = hi_1->transmission_1;

#line 787
    float _S250 = hi_1->ior_2;
    (&s_4)->ior_6 = hi_1->ior_2;

#line 788
    bool _S251 = hi_1->outside_0;

#line 788
    float _S252;
    if(hi_1->outside_0)
    {

#line 789
        _S252 = _S250;

#line 789
    }
    else
    {

#line 789
        _S252 = 1.0f / _S250;

#line 789
    }

#line 789
    (&s_4)->eta_2 = _S252;
    (&s_4)->fSel_0 = fresnelDielectric_0((*woL_0).z, _S250);
    float alphaEff_0 = sqrt(0.5f * (_S247 * _S247 + _S248 * _S248));

#line 791
    bool _S253;
    if(kernelContext_32->params_0[int(29)] != 0U)
    {

#line 792
        _S253 = _S249 < 1.0f;

#line 792
    }
    else
    {

#line 792
        _S253 = false;

#line 792
    }
    if(_S253)
    {

#line 793
        float _S254 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_32);

#line 793
        _S252 = (&s_4)->fSel_0 * _S254;

#line 793
    }
    else
    {

#line 793
        _S252 = (&s_4)->fSel_0;

#line 793
    }

#line 792
    (&s_4)->fSelEval_0 = _S252;


    (&s_4)->tComp_0 = 1.0f;
    if(kernelContext_32->params_0[int(29)] != 0U)
    {

#line 796
        _S253 = _S249 > 0.0f;

#line 796
    }
    else
    {

#line 796
        _S253 = false;

#line 796
    }

#line 796
    if(_S253)
    {

#line 796
        _S253 = (hi_1->rough_1) > 0.0f;

#line 796
    }
    else
    {

#line 796
        _S253 = false;

#line 796
    }

#line 796
    if(_S253)
    {

#line 796
        float _S255 = dielectricAlbedo_0((*woL_0).z, hi_1->rough_1, _S250, _S251, kernelContext_32);
        (&s_4)->tComp_0 = 1.0f / max(_S255, 0.10000000149011612f);

#line 796
    }

    (&s_4)->coat_2 = hi_1->coat_1;
    (&s_4)->coatAlpha_0 = max(hi_1->coatRough_1 * hi_1->coatRough_1, 0.0010000000474974513f);

    (&s_4)->coatP_0 = hi_1->coat_1 * fresnelDielectric_0((*woL_0).z, 1.5f);
    if(kernelContext_32->params_0[int(29)] != 0U)
    {

#line 802
        _S253 = ((&s_4)->coat_2) > 0.0f;

#line 802
    }
    else
    {

#line 802
        _S253 = false;

#line 802
    }
    if(_S253)
    {

#line 803
        float _S256 = ggxAlbedo_0((*woL_0).z, (&s_4)->coatAlpha_0, kernelContext_32);

#line 803
        _S252 = (&s_4)->coatP_0 * _S256;

#line 803
    }
    else
    {

#line 803
        _S252 = (&s_4)->coatP_0;

#line 803
    }

#line 802
    (&s_4)->coatAtten_0 = _S252;


    (&s_4)->sheenColor_1 = hi_1->sheenColor_0;
    float _S257 = max(hi_1->sheenColor_0.x, max(hi_1->sheenColor_0.y, hi_1->sheenColor_0.z));

#line 806
    float _S258 = hi_1->sheenRough_0;
    (&s_4)->sheenAlpha_0 = hi_1->sheenRough_0 * hi_1->sheenRough_0;
    if(_S257 > 0.0f)
    {

#line 808
        float _S259 = sheenAlbedo_0((*woL_0).z, _S258, kernelContext_32);

#line 808
        _S252 = _S257 * _S259;

#line 808
    }
    else
    {

#line 808
        _S252 = 0.0f;

#line 808
    }

#line 808
    (&s_4)->sheenP_0 = _S252;
    (&s_4)->iridescence_1 = hi_1->iridescence_0;
    (&s_4)->iridescenceIor_1 = hi_1->iridescenceIor_0;
    (&s_4)->iridescenceThickness_1 = hi_1->iridescenceThickness_0;
    if((hi_1->iridescence_0) > 0.0f)
    {

#line 812
        _S253 = _S246 < 1.0f;

#line 812
    }
    else
    {

#line 812
        _S253 = false;

#line 812
    }

#line 812
    if(_S253)
    {

#line 812
        _S253 = _S249 < 1.0f;

#line 812
    }
    else
    {

#line 812
        _S253 = false;

#line 812
    }

#line 812
    if(_S253)
    {
        float3 fIridV_0 = evalThinFilmFresnelRgb_0((*woL_0).z, (&s_4)->iridescenceIor_1, (&s_4)->iridescenceThickness_1, _S250, 0.0f, _S245);

        (&s_4)->fSel_0 = mix((&s_4)->fSel_0, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&s_4)->iridescence_1);
        if(kernelContext_32->params_0[int(29)] != 0U)
        {

#line 817
            float _S260 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_32);

#line 817
            _S252 = (&s_4)->fSel_0 * _S260;

#line 817
        }
        else
        {

#line 817
            _S252 = (&s_4)->fSel_0;

#line 817
        }

#line 817
        (&s_4)->fSelEval_0 = _S252;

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
bool vcmGuideEnabled_0(KernelContext_0 thread* kernelContext_33)
{

#line 327
    return (kernelContext_33->vcmParams_0[int(3)] & 8U) != 0U;
}


#line 87
float4 vcmLoadCaster_0(uint ci_0, KernelContext_0 thread* kernelContext_34)
{
    uint o_3 = kernelContext_34->vcmParams_0[int(19)] + ci_0 * 4U;
    return float4(kernelContext_34->vcmLightWeights_0[o_3], kernelContext_34->vcmLightWeights_0[o_3 + 1U], kernelContext_34->vcmLightWeights_0[o_3 + 2U], kernelContext_34->vcmLightWeights_0[o_3 + 3U]);
}


#line 292
float vcmDirLightPosPdf_0(float3 worldPos_0, float3 lightDir_0, KernelContext_0 thread* kernelContext_35)
{

#line 292
    float _S261 = vpf_0(4U, kernelContext_35);

#line 292
    float _S262 = vpf_0(5U, kernelContext_35);

#line 292
    float _S263 = vpf_0(6U, kernelContext_35);

    float3 sceneCenter_0 = float3(_S261, _S262, _S263);

#line 294
    float _S264 = vpf_0(7U, kernelContext_35);

    float fullDiskPdf_0 = 1.0f / (3.1415927410125732f * _S264 * _S264);

#line 296
    bool _S265 = vcmGuideEnabled_0(kernelContext_35);

#line 296
    uint casterCount_0;
    if(_S265)
    {

#line 297
        casterCount_0 = kernelContext_35->vcmParams_0[int(20)];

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
    if((dot(perpScene_0, perpScene_0)) <= (_S264 * _S264))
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
        float4 _S266 = vcmLoadCaster_0(ci_1, kernelContext_35);


        float3 dC_0 = worldPos_0 - _S266.xyz;
        float3 perpC_0 = dC_0 - lightDir_0 * float3(dot(dC_0, lightDir_0)) ;
        float _S267 = _S266.w;

#line 311
        if((dot(perpC_0, perpC_0)) <= (_S267 * _S267))
        {

#line 311
            casterPdfSum_0 = casterPdfSum_0 + 1.0f / (3.1415927410125732f * _S267 * _S267);

#line 311
        }

#line 306
        ci_1 = ci_1 + 1U;

#line 306
    }

#line 315
    return pdf_0 + 0.5f * (casterPdfSum_0 / float(casterCount_0));
}


#line 355 "shaders/include/pt_core.slang"
float iesFactor_0(uint po_0, float3 d_5, KernelContext_0 thread* kernelContext_36)
{
    float _S268 = dot(d_5, float3((as_type<float>((kernelContext_36->lights_0[po_0]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 2U])))));
    float _S269 = dot(d_5, float3((as_type<float>((kernelContext_36->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_5, float3((as_type<float>((kernelContext_36->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_36->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 360
    float ph_0;
    if((abs(_S268) + abs(_S269)) > 1.00000001168609742e-07f)
    {

#line 361
        ph_0 = degrees_0(atan2(_S269, _S268));

#line 361
    }
    else
    {

#line 361
        ph_0 = 0.0f;

#line 361
    }
    if(ph_0 < 0.0f)
    {

#line 362
        ph_0 = ph_0 + 360.0f;

#line 362
    }

    uint _S270 = min(uint(th_0), 179U);
    uint _S271 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S270);

    uint t_2 = po_0 + 9U;
    uint _S272 = t_2 + _S271 * 181U + _S270;
    uint _S273 = t_2 + (_S271 + 1U) * 181U + _S270;
    return mix(mix((as_type<float>((kernelContext_36->lights_0[_S272]))), (as_type<float>((kernelContext_36->lights_0[_S272 + 1U]))), ft_0), mix((as_type<float>((kernelContext_36->lights_0[_S273]))), (as_type<float>((kernelContext_36->lights_0[_S273 + 1U]))), ft_0), ph_0 - float(_S271));
}


#line 213 "shaders/include/vcm_core.slang"
float vcmSpotLightDirPdf_0(float3 lightPos_0, float3 spotAxis_0, float cosOuter_0, float3 dir_5, KernelContext_0 thread* kernelContext_37)
{

    if((dot(spotAxis_0, dir_5)) < cosOuter_0)
    {

#line 217
        return 0.0f;
    }

#line 218
    float unifPdf_0 = 1.0f / (6.2831854820251465f * max(1.0f - cosOuter_0, 9.9999997473787516e-06f));

#line 218
    bool _S274 = vcmGuideEnabled_0(kernelContext_37);

#line 218
    uint casterCount_1;
    if(_S274)
    {

#line 219
        casterCount_1 = kernelContext_37->vcmParams_0[int(20)];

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
        float4 _S275 = vcmLoadCaster_0(ci_2, kernelContext_37);


        float3 toC_0 = _S275.xyz - lightPos_0;
        float d2_0 = dot(toC_0, toC_0);
        float _S276 = _S275.w;

#line 229
        float r2_1 = _S276 * _S276;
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
uint vcmGuideReadBase_0(KernelContext_0 thread* kernelContext_38)
{

#line 48
    return (kernelContext_38->vcmParams_0[int(2)] & 1U) * 4112U;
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
float vcmPointLightDirPdf_0(uint li_0, float3 lightPos_1, float3 dir_7, KernelContext_0 thread* kernelContext_39)
{

#line 94
    bool _S277 = vcmGuideEnabled_0(kernelContext_39);

#line 94
    uint casterCount_2;

    if(_S277)
    {

#line 96
        casterCount_2 = kernelContext_39->vcmParams_0[int(20)];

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
    uint _S278 = vcmGuideReadBase_0(kernelContext_39);

#line 97
    bool _S279 = vcmGuideEnabled_0(kernelContext_39);

#line 97
    bool _S280;

    if(_S279)
    {

#line 99
        _S280 = slot_0 < 14U;

#line 99
    }
    else
    {

#line 99
        _S280 = false;

#line 99
    }

#line 99
    uint histTotal_0;

#line 99
    if(_S280)
    {

#line 99
        histTotal_0 = *(kernelContext_39->vcmGuideHist_0+(_S278 + 4096U + slot_0));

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
        _S280 = !hasHist_0;

#line 102
    }
    else
    {

#line 102
        _S280 = false;

#line 102
    }

#line 102
    if(_S280)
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
            float4 _S281 = vcmLoadCaster_0(ci_3, kernelContext_39);


            float3 toC_1 = _S281.xyz - lightPos_1;
            float d2_1 = dot(toC_1, toC_1);
            float _S282 = _S281.w;

#line 118
            float r2_2 = _S282 * _S282;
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
        pdf_2 = pdf_2 + wHist_0 * (float(*(kernelContext_39->vcmGuideHist_0+(_S278 + slot_0 * 256U + vcmDirToGuideBin_0(dir_7)))) / float(histTotal_0)) * 20.371831893920898f;

#line 133
    }

#line 139
    return pdf_2;
}


#line 774 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_4, float3 d_6, float tmax_0, KernelContext_0 thread* kernelContext_40)
{

#line 774
    bool _S283;

    if(!alphaCompiled_0)
    {

#line 776
        _S283 = true;

#line 776
    }
    else
    {

#line 776
        _S283 = kernelContext_40->params_0[int(81)] == 0U;

#line 776
    }

#line 776
    if(_S283)
    {
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = o_4;
        (&ray_1)->Direction_0 = d_6;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_40->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 785
            bool _S284 = ((&q_2)->next());

#line 785
            if(_S284)
            {
            }
            else
            {

#line 785
                break;
            }

#line 785
        }
        uint _S285 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 786
        return _S285 == 1U;
    }

#line 786
    uint layer_0 = 0U;

#line 786
    float3 _S286 = o_4;

#line 786
    float _S287 = tmax_0;

    for(;;)
    {

#line 788
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 788
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S286;
        (&ray_2)->Direction_0 = d_6;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S287;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_40->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 797
            bool _S288 = ((&q_3)->next());

#line 797
            if(_S288)
            {
            }
            else
            {

#line 797
                break;
            }

#line 797
        }
        uint _S289 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 798
        if(_S289 != 1U)
        {

#line 799
            return false;
        }

#line 800
        uint _S290 = ((&q_3)->get_committed_instance_id());

#line 800
        uint _S291 = ((&q_3)->get_committed_primitive_id());

#line 800
        float2 _S292 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 800
        float _S293 = opacityAt_0(_S290, _S291, _S292, kernelContext_40);
        if(_S293 >= 1.0f)
        {

#line 802
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S286.x))) * 73856093U) ^ ((as_type<uint>((_S286.y))) * 19349663U)) ^ ((as_type<uint>((_S286.z))) * 83492791U)) ^ ((as_type<uint>((d_6.x))) * 2654435761U)) ^ ((as_type<uint>((d_6.y))) * 40503U)) ^ ((as_type<uint>((d_6.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S293)
        {

#line 811
            return true;
        }

#line 812
        float _S294 = ((&q_3)->get_committed_distance());

#line 812
        float adv_0 = _S294 + 9.9999997473787516e-05f;
        float3 _S295 = _S286 + d_6 * float3(adv_0) ;
        float _S296 = _S287 - adv_0;
        if(_S296 <= 0.0f)
        {

#line 816
            return false;
        }

#line 788
        layer_0 = layer_0 + 1U;

#line 788
        _S286 = _S295;

#line 788
        _S287 = _S296;

#line 788
    }

#line 818
    return true;
}


#line 72
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 250
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S297 = h_7.z;

#line 254
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S297 * _S297;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 237
float G1Aniso_0(float3 v_6, float ax_1, float ay_1)
{
    float _S298 = max(abs(v_6.z), 9.9999997473787516e-06f);
    float _S299 = v_6.x;

#line 240
    float _S300 = v_6.y;

#line 240
    return 2.0f * _S298 / (_S298 + sqrt(ax_1 * ax_1 * _S299 * _S299 + ay_1 * ay_1 * _S300 * _S300 + _S298 * _S298));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_8 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_8 * d_8);
}


#line 230
float G1_0(float cosT_0, float alpha_4)
{
    float c2_1 = cosT_0 * cosT_0;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 258
float3 schlick_0(float3 f0_0, float c_4)
{
    float m_0 = 1.0f - saturate(c_4);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 539
float3 multiscatterFactor_0(const Surface_0 thread* s_6, float cosO_3, KernelContext_0 thread* kernelContext_41)
{
    if(kernelContext_41->params_0[int(29)] == 0U)
    {

#line 542
        return float3(1.0f) ;
    }

#line 542
    float3 _S301 = s_6->albedo_5;

#line 542
    float _S302 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_6->alphaX_2 * s_6->alphaX_2 + s_6->alphaY_1 * s_6->alphaY_1)), kernelContext_41);

    return float3(1.0f)  + _S301 * float3((1.0f / max(_S302, 0.05000000074505806f) - 1.0f)) ;
}


#line 588
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_5)
{



    return (2.0f + 1.0f / alpha_5) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_5) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 514
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 598
Lobes_0 evalLobes_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_0, KernelContext_0 thread* kernelContext_42)
{
    float3 hh_0 = normalize(woL_1 + wiL_0);
    float _S303 = max(dot(woL_1, hh_0), 0.0f);

#line 601
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 604
        core_0 = DAniso_0(hh_0, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(woL_1, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(wiL_0, s_7->alphaX_2, s_7->alphaY_1) / (4.0f * woL_1.z);

#line 604
    }
    else
    {

#line 605
        float _S304 = woL_1.z;

#line 605
        core_0 = D_0(hh_0.z, s_7->alpha_2) * G1_0(_S304, s_7->alpha_2) * G1_0(wiL_0.z, s_7->alpha_2) / (4.0f * _S304);

#line 604
    }

#line 604
    float t_3;

    if(transmissionCompiled_0)
    {

#line 606
        t_3 = s_7->transmission_3;

#line 606
    }
    else
    {

#line 606
        t_3 = 0.0f;

#line 606
    }

#line 606
    float3 _S305 = s_7->albedo_5;
    float3 fMetal_0 = schlick_0(s_7->albedo_5, _S303);

#line 607
    float _S306 = s_7->ior_6;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S303, s_7->ior_6)) ;

#line 608
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 609
        fDielTrans_0 = float3(fresnelDielectric_0(_S303, s_7->eta_2)) ;

#line 609
    }
    else
    {

#line 609
        fDielTrans_0 = fDielOpaque_0;

#line 609
    }

#line 609
    bool _S307;
    if(layeredBsdfCompiled_0)
    {

#line 610
        _S307 = (s_7->iridescence_1) > 0.0f;

#line 610
    }
    else
    {

#line 610
        _S307 = false;

#line 610
    }

#line 610
    float3 fMetal_1;

#line 610
    float3 fDielOpaque_1;

#line 610
    if(_S307)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S303, s_7->iridescenceIor_1, s_7->iridescenceThickness_1, _S306, s_7->metallic_5, _S305);
        float3 _S308 = float3(s_7->iridescence_1) ;
        float3 _S309 = mix(fDielOpaque_0, fIrid_0, _S308);
        float3 _S310 = mix(fDielTrans_0, fIrid_0, _S308);

#line 615
        fMetal_1 = mix(fMetal_0, fIrid_0, _S308);

#line 615
        fDielTrans_0 = _S310;

#line 615
        fDielOpaque_1 = _S309;

#line 610
    }
    else
    {

#line 610
        fMetal_1 = fMetal_0;

#line 610
        fDielOpaque_1 = fDielOpaque_0;

#line 610
    }

#line 617
    thread Lobes_0 l_1;

#line 617
    float _S311 = s_7->metallic_5;
    float3 _S312 = float3(s_7->metallic_5)  * fMetal_1;

#line 618
    float _S313 = woL_1.z;

#line 618
    float3 _S314 = multiscatterFactor_0(s_7, _S313, kernelContext_42);
    float _S315 = 1.0f - _S311;

#line 619
    float _S316 = 1.0f - t_3;

#line 618
    (&l_1)->specular_1 = _S312 * _S314 * float3(core_0)  + float3(_S315)  * (float3(t_3)  * fDielTrans_0 * float3(s_7->tComp_0)  + float3(_S316)  * fDielOpaque_1) * float3(core_0) ;

    float _S317 = wiL_0.z;

#line 620
    (&l_1)->diffuse_0 = float3((_S315 * _S316 * (1.0f - s_7->fSelEval_0)))  * _S305 * float3((_S317 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 622
        _S307 = (s_7->sheenP_0) > 0.0f;

#line 622
    }
    else
    {

#line 622
        _S307 = false;

#line 622
    }

#line 622
    if(_S307)
    {

#line 622
        float3 _S318 = float3((1.0f - s_7->sheenP_0)) ;

        (&l_1)->specular_1 = _S318 * (&l_1)->specular_1 + s_7->sheenColor_1 * float3(sheenCore_0(_S313, _S317, hh_0.z, s_7->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S318;

#line 622
    }

#line 627
    if(layeredBsdfCompiled_0)
    {

#line 627
        _S307 = (s_7->coat_2) > 0.0f;

#line 627
    }
    else
    {

#line 627
        _S307 = false;

#line 627
    }

#line 627
    if(_S307)
    {

#line 627
        float3 _S319 = float3((1.0f - s_7->coatAtten_0)) ;



        (&l_1)->specular_1 = _S319 * (&l_1)->specular_1 + float3((s_7->coat_2 * fresnelDielectric_0(_S303, 1.5f) * (D_0(hh_0.z, s_7->coatAlpha_0) * G1_0(_S313, s_7->coatAlpha_0) * G1_0(_S317, s_7->coatAlpha_0) / (4.0f * _S313)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S319;

#line 627
    }

#line 634
    return l_1;
}


#line 732
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_1)
{
    float3 hh_1 = normalize(woL_2 + wiL_1);
    float _S320 = max(dot(woL_2, hh_1), 0.0f);

#line 735
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 737
        spec_0 = G1Aniso_0(woL_2, s_8->alphaX_2, s_8->alphaY_1) * DAniso_0(hh_1, s_8->alphaX_2, s_8->alphaY_1) / (4.0f * woL_2.z);

#line 737
    }
    else
    {

#line 738
        float _S321 = woL_2.z;

#line 738
        spec_0 = G1_0(_S321, s_8->alpha_2) * D_0(hh_1.z, s_8->alpha_2) / (4.0f * _S321);

#line 737
    }

#line 737
    float t_4;

    if(transmissionCompiled_0)
    {

#line 739
        t_4 = s_8->transmission_3;

#line 739
    }
    else
    {

#line 739
        t_4 = 0.0f;

#line 739
    }

#line 739
    float _S322 = s_8->metallic_5;
    float _S323 = 1.0f - s_8->metallic_5;

#line 740
    float q_4;

#line 740
    if(transmissionCompiled_0)
    {

#line 740
        q_4 = fresnelDielectric_0(_S320, s_8->eta_2);

#line 740
    }
    else
    {

#line 740
        q_4 = 0.0f;

#line 740
    }

#line 740
    float _S324 = 1.0f - t_4;
    float _S325 = wiL_1.z;
    float q_5 = (_S322 + _S323 * (t_4 * q_4 + _S324 * s_8->fSel_0)) * spec_0 + _S323 * _S324 * (1.0f - s_8->fSel_0) * _S325 / 3.1415927410125732f;

#line 742
    bool _S326;
    if(layeredBsdfCompiled_0)
    {

#line 743
        _S326 = (s_8->sheenP_0) > 0.0f;

#line 743
    }
    else
    {

#line 743
        _S326 = false;

#line 743
    }

#line 743
    if(_S326)
    {

#line 743
        q_4 = (1.0f - s_8->sheenP_0) * q_5 + s_8->sheenP_0 * _S325 / 3.1415927410125732f;

#line 743
    }
    else
    {

#line 743
        q_4 = q_5;

#line 743
    }

    if(layeredBsdfCompiled_0)
    {

#line 745
        _S326 = (s_8->coat_2) > 0.0f;

#line 745
    }
    else
    {

#line 745
        _S326 = false;

#line 745
    }

#line 745
    if(_S326)
    {
        float _S327 = woL_2.z;

#line 747
        q_4 = (1.0f - s_8->coatP_0) * q_4 + s_8->coatP_0 * (G1_0(_S327, s_8->coatAlpha_0) * D_0(hh_1.z, s_8->coatAlpha_0) / (4.0f * _S327));

#line 745
    }

#line 750
    return q_4;
}


#line 697
void Parts_addLight_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_5, float3 cd_0, float3 cs_1, KernelContext_0 thread* kernelContext_43)
{
    if(depth_2 > 0U)
    {

#line 699
        float3 _S328 = clampIndirect_0(depth_2, c_5, kernelContext_43);


        this_2->total_0 = this_2->total_0 + _S328;
        if(lightingCompiled_0)
        {

#line 704
            Parts_file_0(this_2, depth_2, cls_3, _S328);

#line 703
        }

#line 699
    }
    else
    {

#line 708
        this_2->total_0 = this_2->total_0 + c_5;
        if(lightingCompiled_0)
        {
            this_2->directDiffuse_0 = this_2->directDiffuse_0 + cd_0;
            this_2->specular_0 = this_2->specular_0 + cs_1;

#line 709
        }

#line 699
    }

#line 715
    return;
}


#line 376
void addSlot_0(uint pixel_2, uint slot_1, float3 u_3, float3 s_9, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_44)
{

#line 376
    bool _S329;

    if(any(isnan(u_3)))
    {

#line 378
        _S329 = true;

#line 378
    }
    else
    {

#line 378
        _S329 = any(isinf(u_3));

#line 378
    }

#line 378
    if(_S329)
    {

#line 378
        _S329 = true;

#line 378
    }
    else
    {

#line 378
        _S329 = any(isnan(s_9));

#line 378
    }

#line 378
    if(_S329)
    {

#line 378
        _S329 = true;

#line 378
    }
    else
    {

#line 378
        _S329 = any(isinf(s_9));

#line 378
    }

#line 378
    if(_S329)
    {

#line 379
        return;
    }

#line 380
    uint o_5 = 89U * pixel_2 + 17U + 12U * slot_1;
    float w_4 = lum_0(u_3);
    float wd_0 = w_4 + lum_0(s_9);
    float device* _S330 = kernelContext_44->lighting_0+o_5;

#line 383
    *_S330 = *_S330 + u_3.x;
    float device* _S331 = kernelContext_44->lighting_0+(o_5 + 1U);

#line 384
    *_S331 = *_S331 + u_3.y;
    float device* _S332 = kernelContext_44->lighting_0+(o_5 + 2U);

#line 385
    *_S332 = *_S332 + u_3.z;
    float device* _S333 = kernelContext_44->lighting_0+(o_5 + 3U);

#line 386
    *_S333 = *_S333 + w_4;
    float device* _S334 = kernelContext_44->lighting_0+(o_5 + 4U);

#line 387
    *_S334 = *_S334 + w_4 * r_3;
    float device* _S335 = kernelContext_44->lighting_0+(o_5 + 5U);

#line 388
    *_S335 = *_S335 + s_9.x;
    float device* _S336 = kernelContext_44->lighting_0+(o_5 + 6U);

#line 389
    *_S336 = *_S336 + s_9.y;
    float device* _S337 = kernelContext_44->lighting_0+(o_5 + 7U);

#line 390
    *_S337 = *_S337 + s_9.z;
    float device* _S338 = kernelContext_44->lighting_0+(o_5 + 8U);

#line 391
    *_S338 = *_S338 + wd_0 * wi_0.x;
    float device* _S339 = kernelContext_44->lighting_0+(o_5 + 9U);

#line 392
    *_S339 = *_S339 + wd_0 * wi_0.y;
    float device* _S340 = kernelContext_44->lighting_0+(o_5 + 10U);

#line 393
    *_S340 = *_S340 + wd_0 * wi_0.z;
    float device* _S341 = kernelContext_44->lighting_0+(o_5 + 11U);

#line 394
    *_S341 = *_S341 + wd_0 * lit_0;
    return;
}


#line 639
float3 evalTransmissive_0(const Surface_0 thread* s_10, float3 woL_3, float3 wiL_2)
{

#line 639
    bool _S342;

    if(!transmissionCompiled_0)
    {

#line 641
        _S342 = true;

#line 641
    }
    else
    {

#line 641
        _S342 = (s_10->transmission_3) <= 0.0f;

#line 641
    }

#line 641
    if(_S342)
    {

#line 641
        _S342 = true;

#line 641
    }
    else
    {

#line 641
        _S342 = (s_10->metallic_5) >= 1.0f;

#line 641
    }

#line 641
    if(_S342)
    {

#line 641
        _S342 = true;

#line 641
    }
    else
    {

#line 641
        _S342 = (s_10->alpha_2) < 0.0020000000949949026f;

#line 641
    }

#line 641
    if(_S342)
    {

#line 641
        _S342 = true;

#line 641
    }
    else
    {

#line 641
        _S342 = (wiL_2.z) >= 0.0f;

#line 641
    }

#line 641
    if(_S342)
    {

#line 642
        return float3(0.0f) ;
    }

#line 642
    float _S343 = s_10->eta_2;
    if((abs(s_10->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 644
        return float3(0.0f) ;
    }

#line 645
    float3 ht_0 = - (woL_3 + float3(_S343)  * wiL_2);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 648
        return float3(0.0f) ;
    }

#line 649
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 649
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 650
        ht_2 = - ht_1;

#line 650
    }
    else
    {

#line 650
        ht_2 = ht_1;

#line 650
    }

    float vh_0 = dot(woL_3, ht_2);
    float lh_0 = dot(wiL_2, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 654
        _S342 = true;

#line 654
    }
    else
    {

#line 654
        _S342 = lh_0 >= 0.0f;

#line 654
    }

#line 654
    if(_S342)
    {

#line 655
        return float3(0.0f) ;
    }

#line 656
    float denom_0 = vh_0 + _S343 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 659
        return float3(0.0f) ;
    }

#line 660
    float F_0 = fresnelDielectric_0(vh_0, _S343);

#line 660
    float dg_0;

    if(layeredBsdfCompiled_0)
    {

#line 662
        dg_0 = DAniso_0(ht_2, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(woL_3, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(wiL_2, s_10->alphaX_2, s_10->alphaY_1);

#line 662
    }
    else
    {

#line 662
        dg_0 = D_0(ht_2.z, s_10->alpha_2) * G1_0(woL_3.z, s_10->alpha_2) * G1_0(abs(wiL_2.z), s_10->alpha_2);

#line 662
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_0) / denom2_0;
    float _S344 = (1.0f - s_10->metallic_5) * s_10->transmission_3;
    if(layeredBsdfCompiled_0)
    {

#line 666
        dg_0 = (1.0f - s_10->sheenP_0) * (1.0f - s_10->coatAtten_0);

#line 666
    }
    else
    {

#line 666
        dg_0 = 1.0f;

#line 666
    }
    return s_10->albedo_5 * float3((_S344 * dg_0 * s_10->tComp_0 * btdfCos_0)) ;
}


#line 455
uint sampleAlias_0(float device* table_0, uint base_1, uint n_6, float u_4)
{
    float x_6 = u_4 * float(n_6);
    uint _S345 = min(uint(x_6), n_6 - 1U);

    uint _S346 = base_1 + 2U * _S345;

#line 460
    uint _S347;

#line 460
    if((x_6 - float(_S345)) < table_0[_S346])
    {

#line 460
        _S347 = _S345;

#line 460
    }
    else
    {

#line 460
        _S347 = (as_type<uint>((table_0[_S346 + 1U])));

#line 460
    }

#line 460
    return _S347;
}

float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_3, float3 thread* le_2, KernelContext_0 thread* kernelContext_45)
{
    uint w_5 = kernelContext_45->params_0[int(24)];
    uint h_8 = kernelContext_45->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_45->envMarginal_0, 0U, h_8, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_45->envCond_0, j_4 * w_5 * 2U, w_5, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_5) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 471
    float3 _S348 = envTexel_0(i_7, j_4, kernelContext_45);
    *le_2 = _S348;
    float _S349 = lum_0(_S348);

#line 473
    float _S350 = pf_0(26U, kernelContext_45);

#line 473
    *pdf_3 = _S349 * _S350;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 670
float3 evalReflective_0(const Surface_0 thread* s_11, float3 woL_4, float3 wiL_3, KernelContext_0 thread* kernelContext_46)
{

#line 670
    Lobes_0 _S351 = evalLobes_0(s_11, woL_4, wiL_3, kernelContext_46);


    return _S351.specular_1 + _S351.diffuse_0;
}


#line 823 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeLightVertSurface_0(const VcmLightVertex_0 thread* lv_0, float3 woCamW_0, float3 thread* T_2, float3 thread* B_2, float3 thread* woCamL_0, KernelContext_0 thread* kernelContext_47)
{

#line 823
    float3 _S352 = lv_0->ns_0;

    basis_0(lv_0->ns_0, T_2, B_2);
    *woCamL_0 = float3(dot(woCamW_0, *T_2), dot(woCamW_0, *B_2), max(dot(woCamW_0, _S352), 9.9999997473787516e-05f));
    bool outside_3 = ((lv_0->flags_0) & 4U) != 0U;
    uint mi_3 = lv_0->matIdx_0 * 48U;

#line 828
    float _S353 = lv_0->rough_0;
    float _S354 = max(lv_0->rough_0 * lv_0->rough_0, 0.0010000000474974513f);
    float transmission_4 = clamp(kernelContext_47->materials_0[mi_3 + 8U], 0.0f, 1.0f);
    thread Surface_0 s_12;

#line 831
    float3 _S355 = lv_0->albedo_0;
    (&s_12)->albedo_5 = lv_0->albedo_0;

#line 832
    float _S356 = lv_0->metallic_0;
    (&s_12)->metallic_5 = lv_0->metallic_0;
    (&s_12)->alpha_2 = _S354;
    (&s_12)->alphaX_2 = _S354;
    (&s_12)->alphaY_1 = _S354;
    (&s_12)->transmission_3 = transmission_4;

#line 837
    float _S357 = lv_0->ior_0;
    (&s_12)->ior_6 = lv_0->ior_0;

#line 838
    float _S358;
    if(outside_3)
    {

#line 839
        _S358 = _S357;

#line 839
    }
    else
    {

#line 839
        _S358 = 1.0f / _S357;

#line 839
    }

#line 839
    (&s_12)->eta_2 = _S358;
    (&s_12)->fSel_0 = fresnelDielectric_0((*woCamL_0).z, _S357);

#line 840
    bool _S359;
    if(kernelContext_47->params_0[int(29)] != 0U)
    {

#line 841
        _S359 = transmission_4 < 1.0f;

#line 841
    }
    else
    {

#line 841
        _S359 = false;

#line 841
    }
    if(_S359)
    {

#line 842
        float _S360 = ggxAlbedo_0((*woCamL_0).z, _S354, kernelContext_47);

#line 842
        _S358 = (&s_12)->fSel_0 * _S360;

#line 842
    }
    else
    {

#line 842
        _S358 = (&s_12)->fSel_0;

#line 842
    }

#line 841
    (&s_12)->fSelEval_0 = _S358;


    (&s_12)->tComp_0 = 1.0f;
    if(kernelContext_47->params_0[int(29)] != 0U)
    {

#line 845
        _S359 = transmission_4 > 0.0f;

#line 845
    }
    else
    {

#line 845
        _S359 = false;

#line 845
    }

#line 845
    if(_S359)
    {

#line 845
        _S359 = _S353 > 0.0f;

#line 845
    }
    else
    {

#line 845
        _S359 = false;

#line 845
    }

#line 845
    if(_S359)
    {

#line 845
        float _S361 = dielectricAlbedo_0((*woCamL_0).z, _S353, _S357, outside_3, kernelContext_47);
        (&s_12)->tComp_0 = 1.0f / max(_S361, 0.10000000149011612f);

#line 845
    }

    (&s_12)->coat_2 = lv_0->coat_0;
    (&s_12)->coatAlpha_0 = max(lv_0->coatRough_0 * lv_0->coatRough_0, 0.0010000000474974513f);

    (&s_12)->coatP_0 = lv_0->coat_0 * fresnelDielectric_0((*woCamL_0).z, 1.5f);
    if(kernelContext_47->params_0[int(29)] != 0U)
    {

#line 851
        _S359 = ((&s_12)->coat_2) > 0.0f;

#line 851
    }
    else
    {

#line 851
        _S359 = false;

#line 851
    }
    if(_S359)
    {

#line 852
        float _S362 = ggxAlbedo_0((*woCamL_0).z, (&s_12)->coatAlpha_0, kernelContext_47);

#line 852
        _S358 = (&s_12)->coatP_0 * _S362;

#line 852
    }
    else
    {

#line 852
        _S358 = (&s_12)->coatP_0;

#line 852
    }

#line 851
    (&s_12)->coatAtten_0 = _S358;

#line 851
    float3 _S363;


    if(outside_3)
    {

#line 854
        _S363 = float3(kernelContext_47->materials_0[mi_3 + 18U], kernelContext_47->materials_0[mi_3 + 19U], kernelContext_47->materials_0[mi_3 + 20U]);

#line 854
    }
    else
    {

#line 854
        _S363 = float3(0.0f) ;

#line 854
    }

#line 854
    (&s_12)->sheenColor_1 = _S363;
    float _S364 = max(_S363.x, max(_S363.y, _S363.z));
    float _S365 = max(kernelContext_47->materials_0[mi_3 + 17U], 0.070000000298023224f);
    (&s_12)->sheenAlpha_0 = _S365 * _S365;
    if(_S364 > 0.0f)
    {

#line 858
        float _S366 = sheenAlbedo_0((*woCamL_0).z, _S365, kernelContext_47);

#line 858
        _S358 = _S364 * _S366;

#line 858
    }
    else
    {

#line 858
        _S358 = 0.0f;

#line 858
    }

#line 858
    (&s_12)->sheenP_0 = _S358;
    if(outside_3)
    {

#line 859
        _S358 = clamp(kernelContext_47->materials_0[mi_3 + 42U], 0.0f, 1.0f);

#line 859
    }
    else
    {

#line 859
        _S358 = 0.0f;

#line 859
    }

#line 859
    (&s_12)->iridescence_1 = _S358;
    (&s_12)->iridescenceIor_1 = max(kernelContext_47->materials_0[mi_3 + 43U], 1.0f);
    (&s_12)->iridescenceThickness_1 = kernelContext_47->materials_0[mi_3 + 45U];
    if(_S358 > 0.0f)
    {

#line 862
        _S359 = _S356 < 1.0f;

#line 862
    }
    else
    {

#line 862
        _S359 = false;

#line 862
    }

#line 862
    if(_S359)
    {

#line 862
        _S359 = transmission_4 < 1.0f;

#line 862
    }
    else
    {

#line 862
        _S359 = false;

#line 862
    }

#line 862
    if(_S359)
    {
        float3 fIridV_1 = evalThinFilmFresnelRgb_0((*woCamL_0).z, (&s_12)->iridescenceIor_1, (&s_12)->iridescenceThickness_1, _S357, 0.0f, _S355);

        (&s_12)->fSel_0 = mix((&s_12)->fSel_0, clamp(max(fIridV_1.x, max(fIridV_1.y, fIridV_1.z)), 0.019999999552965164f, 0.99000000953674316f), (&s_12)->iridescence_1);
        if(kernelContext_47->params_0[int(29)] != 0U)
        {

#line 867
            float _S367 = ggxAlbedo_0((*woCamL_0).z, _S354, kernelContext_47);

#line 867
            _S358 = (&s_12)->fSel_0 * _S367;

#line 867
        }
        else
        {

#line 867
            _S358 = (&s_12)->fSel_0;

#line 867
        }

#line 867
        (&s_12)->fSelEval_0 = _S358;

#line 862
    }

#line 869
    return s_12;
}


#line 49
uint vcmGuideWriteBase_0(KernelContext_0 thread* kernelContext_48)
{

#line 49
    return ((kernelContext_48->vcmParams_0[int(2)] + 1U) & 1U) * 4112U;
}


#line 71
void vcmRecordGuideFeedback_0(uint guideKey_1, float3 contrib_0, KernelContext_0 thread* kernelContext_49)
{

#line 71
    bool _S368 = vcmGuideEnabled_0(kernelContext_49);

    if(!_S368)
    {

#line 74
        return;
    }

#line 75
    uint slot_2 = guideKey_1 >> 16U;
    if(slot_2 >= 14U)
    {

#line 77
        return;
    }

#line 78
    float l_2 = lum_0(contrib_0);

#line 78
    bool _S369;
    if(l_2 <= 9.99999997475242708e-07f)
    {

#line 79
        _S369 = true;

#line 79
    }
    else
    {

#line 79
        _S369 = isnan(l_2);

#line 79
    }

#line 79
    if(_S369)
    {

#line 79
        _S369 = true;

#line 79
    }
    else
    {

#line 79
        _S369 = isinf(l_2);

#line 79
    }

#line 79
    if(_S369)
    {

#line 80
        return;
    }

#line 81
    uint bin_0 = guideKey_1 & 255U;
    uint score_0 = clamp(uint(l_2 * 32.0f) + 1U, 1U, 512U);

#line 82
    uint _S370 = vcmGuideWriteBase_0(kernelContext_49);
    uint _S371 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_49->vcmGuideHist_0+(_S370 + slot_2 * 256U + bin_0))), score_0, memory_order_relaxed);
    return;
}


#line 287 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_2, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_2.x, ay_2 * wo_2.y, wo_2.z));
    float _S372 = vh_1.x;

#line 290
    float _S373 = vh_1.y;

#line 290
    float lensq_0 = _S372 * _S372 + _S373 * _S373;

#line 290
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 291
        t1_1 = float3(- _S373, _S372, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 291
    }
    else
    {

#line 291
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 291
    }

    float r_4 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_5 = r_4 * cos(phi_3);

    float s_13 = 0.5f * (1.0f + vh_1.z);
    float _S374 = 1.0f - a_5 * a_5;

#line 298
    float b_1 = (1.0f - s_13) * sqrt(_S374) + s_13 * (r_4 * sin(phi_3));
    float3 nh_0 = float3(a_5)  * t1_1 + float3(b_1)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S374 - b_1 * b_1)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_3, float alpha_6, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_3, alpha_6, alpha_6, u1_3, u2_3);
}


#line 223
float3 cosineLocal_0(float u1_4, float u2_4)
{
    float r_5 = sqrt(u1_4);
    float phi_4 = 6.2831854820251465f * u2_4;
    return float3(r_5 * cos(phi_4), r_5 * sin(phi_4), sqrt(max(0.0f, 1.0f - u1_4)));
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

VcmBsdfSample_0 vcmSampleBsdf_0(const VcmHitInfo_0 thread* hi_2, float3 woW_1, bool isLightPath_0, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_50)
{
    float3 _S375 = float3(0.0f) ;

#line 899
    thread VcmBsdfSample_0 res_0;

#line 899
    (&res_0)->ok_0 = false;

#line 899
    (&res_0)->wiWorld_0 = _S375;

#line 899
    (&res_0)->weight_0 = _S375;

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
    Surface_0 _S376 = vcmMakeSurface_0(hi_2, woW_1, &woL_5, kernelContext_50);

    float coatF_0 = fresnelDielectric_0(woL_5.z, 1.5f);
    float coatBaseScale_0 = (1.0f - _S376.coatAtten_0) / max(1.0f - _S376.coatP_0, 9.9999997473787516e-05f);
    float diffMsScale_0 = (1.0f - _S376.fSelEval_0) / max(1.0f - _S376.fSel_0, 9.9999997473787516e-05f);

#line 904
    float uc_0;

    if((_S376.coat_2) > 0.0f)
    {

#line 906
        float _S377 = Rng_next_0(rng_2);

#line 906
        uc_0 = _S377;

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
    if((_S376.sheenP_0) > 0.0f)
    {

#line 907
        float _S378 = Rng_next_0(rng_2);

#line 907
        us_0 = _S378;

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
    float3 w_6;

#line 911
    bool ok_1;

#line 911
    bool refracted_1;

#line 911
    uint lobeCls_1;

#line 919
    if(uc_0 < (_S376.coatP_0))
    {
        float3 h_9 = sampleVndf_0(woL_5, _S376.coatAlpha_0, u1_5, u2_5);
        float woh_0 = dot(woL_5, h_9);
        float3 wiL_5 = float3((2.0f * woh_0))  * h_9 - woL_5;
        float _S379 = wiL_5.z;
        float3 _S380 = float3((fresnelDielectric_0(woh_0, 1.5f) / max(coatF_0, 9.9999997473787516e-06f) * G1_0(max(_S379, 0.0f), _S376.coatAlpha_0))) ;

#line 925
        ok_1 = _S379 > 0.0f;

#line 925
        wiL_4 = wiL_5;

#line 925
        refracted_1 = false;

#line 925
        lobeCls_1 = 1U;

#line 925
        w_6 = _S380;

#line 919
    }
    else
    {

#line 927
        if(us_0 < (_S376.sheenP_0))
        {
            float3 wiL_6 = cosineLocal_0(u1_5, u2_5);

            float _S381 = wiL_6.z;

#line 931
            float3 _S382 = _S376.sheenColor_1 * float3(sheenCore_0(woL_5.z, _S381, normalize(woL_5 + wiL_6).z, _S376.sheenAlpha_0))  * float3(3.1415927410125732f)  / float3(max(_S381 * _S376.sheenP_0, 9.99999997475242708e-07f))  * float3(coatBaseScale_0) ;

#line 931
            ok_1 = true;

#line 931
            wiL_4 = wiL_6;

#line 931
            refracted_1 = false;

#line 931
            lobeCls_1 = 1U;

#line 931
            w_6 = _S382;

#line 927
        }
        else
        {



            if(lobe_0 < (_S376.metallic_5))
            {
                float3 h_10 = sampleVndfAniso_0(woL_5, _S376.alphaX_2, _S376.alphaY_1, u1_5, u2_5);
                float woh_1 = dot(woL_5, h_10);
                float3 wiL_7 = float3((2.0f * woh_1))  * h_10 - woL_5;
                bool _S383 = (wiL_7.z) > 0.0f;
                float3 fM_0 = schlick_0(_S376.albedo_5, woh_1);
                if((_S376.iridescence_1) > 0.0f)
                {

#line 940
                    wiL_4 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_1, _S376.iridescenceIor_1, _S376.iridescenceThickness_1, _S376.ior_6, 1.0f, _S376.albedo_5), float3(_S376.iridescence_1) );

#line 940
                }
                else
                {

#line 940
                    wiL_4 = fM_0;

#line 940
                }

                float _S384 = woL_5.z;

#line 942
                thread Surface_0 _S385 = _S376;

#line 942
                float3 _S386 = multiscatterFactor_0(&_S385, _S384, kernelContext_50);

#line 942
                float3 _S387 = wiL_4 * _S386 * float3(G1Aniso_0(wiL_7, _S376.alphaX_2, _S376.alphaY_1))  * float3(coatBaseScale_0) ;

#line 942
                ok_1 = _S383;

#line 942
                wiL_4 = wiL_7;

#line 942
                refracted_1 = false;

#line 942
                lobeCls_1 = 1U;

#line 942
                w_6 = _S387;

#line 933
            }
            else
            {

#line 944
                if(lobe_0 < (_S376.metallic_5 + (1.0f - _S376.metallic_5) * _S376.transmission_3))
                {
                    float3 h_11 = sampleVndfAniso_0(woL_5, _S376.alphaX_2, _S376.alphaY_1, u1_5, u2_5);
                    float woh_2 = dot(woL_5, h_11);
                    float fDie_0 = fresnelDielectric_0(woh_2, _S376.eta_2);

                    if((_S376.iridescence_1) > 0.0f)
                    {

#line 950
                        wiL_4 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_2, _S376.iridescenceIor_1, _S376.iridescenceThickness_1, _S376.ior_6, 0.0f, _S376.albedo_5), float3(_S376.iridescence_1) );

#line 950
                    }
                    else
                    {

#line 950
                        wiL_4 = float3(fDie_0) ;

#line 950
                    }

#line 950
                    float3 w_7;

                    if(u3_1 < fDie_0)
                    {
                        float3 wiL_8 = float3((2.0f * woh_2))  * h_11 - woL_5;

                        float3 _S388 = wiL_4 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_8, _S376.alphaX_2, _S376.alphaY_1) * _S376.tComp_0 * coatBaseScale_0)) ;

#line 956
                        ok_1 = (wiL_8.z) > 0.0f;

#line 956
                        w_6 = wiL_8;

#line 956
                        refracted_1 = false;

#line 956
                        lobeCls_1 = 1U;

#line 956
                        w_7 = _S388;

#line 952
                    }
                    else
                    {

#line 960
                        float r_6 = 1.0f / _S376.eta_2;
                        float _S389 = r_6 * r_6;

#line 961
                        float k_2 = 1.0f - _S389 * (1.0f - woh_2 * woh_2);
                        float3 wiL_9 = - woL_5 * float3(r_6)  + float3((r_6 * woh_2 - sqrt(max(k_2, 0.0f))))  * h_11;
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
                            pdfFwd_1 = _S389;

#line 968
                        }
                        float3 _S390 = _S376.albedo_5 * ((float3(1.0f)  - wiL_4) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((G1Aniso_0(wiL_9, _S376.alphaX_2, _S376.alphaY_1) * pdfFwd_1 * _S376.tComp_0 * coatBaseScale_0)) ;

#line 969
                        w_6 = wiL_9;

#line 969
                        refracted_1 = true;

#line 969
                        lobeCls_1 = 2U;

#line 969
                        w_7 = _S390;

#line 952
                    }

#line 952
                    wiL_4 = w_6;

#line 952
                    w_6 = w_7;

#line 944
                }
                else
                {

#line 972
                    if(u3_1 < (_S376.fSel_0))
                    {
                        float3 h_12 = sampleVndfAniso_0(woL_5, _S376.alphaX_2, _S376.alphaY_1, u1_5, u2_5);
                        float woh_3 = dot(woL_5, h_12);
                        float3 wiL_10 = float3((2.0f * woh_3))  * h_12 - woL_5;
                        bool _S391 = (wiL_10.z) > 0.0f;
                        float3 fD_0 = float3(fresnelDielectric_0(woh_3, _S376.ior_6)) ;
                        if((_S376.iridescence_1) > 0.0f)
                        {

#line 979
                            wiL_4 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_3, _S376.iridescenceIor_1, _S376.iridescenceThickness_1, _S376.ior_6, 0.0f, _S376.albedo_5), float3(_S376.iridescence_1) );

#line 979
                        }
                        else
                        {

#line 979
                            wiL_4 = fD_0;

#line 979
                        }

                        float3 _S392 = wiL_4 / float3(max(_S376.fSel_0, 9.9999997473787516e-06f))  * float3((G1Aniso_0(wiL_10, _S376.alphaX_2, _S376.alphaY_1) * coatBaseScale_0)) ;

#line 981
                        ok_1 = _S391;

#line 981
                        wiL_4 = wiL_10;

#line 981
                        lobeCls_1 = 1U;

#line 981
                        w_6 = _S392;

#line 972
                    }
                    else
                    {

#line 985
                        float3 _S393 = cosineLocal_0(u1_5, u2_5);
                        float3 _S394 = _S376.albedo_5 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 986
                        ok_1 = true;

#line 986
                        wiL_4 = _S393;

#line 986
                        lobeCls_1 = 0U;

#line 986
                        w_6 = _S394;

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
    float _S395 = wiL_4.z;

#line 993
    float3 _S396 = hi_2->n_4;

#line 993
    float3 wiWorld_1 = normalize(float3(wiL_4.x)  * hi_2->T_0 + float3(wiL_4.y)  * hi_2->B_0 + float3(_S395)  * hi_2->n_4);

#line 993
    float3 _S397 = hi_2->ng_3;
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
    thread Surface_0 _S398 = _S376;

#line 996
    bool _S399 = vcmIsPureSpecular_0(&_S398);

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
        isDelta_1 = _S399;

#line 999
    }
    float _S400 = max(abs(_S395), 9.9999997473787516e-05f);

#line 1000
    float pdfRev_1;



    if(!isDelta_1)
    {

#line 1004
        thread Surface_0 _S401 = _S376;

#line 1004
        float _S402 = reflectivePdf_0(&_S401, woL_5, wiL_4);

        float _S403 = max(_S402, 9.99999997475242708e-07f);
        thread float3 revWoL_0;

#line 1007
        Surface_0 _S404 = vcmMakeSurface_0(hi_2, wiWorld_1, &revWoL_0, kernelContext_50);

#line 1007
        thread Surface_0 _S405 = _S404;

#line 1007
        float _S406 = reflectivePdf_0(&_S405, revWoL_0, woL_5);

        float _S407 = max(_S406, 9.99999997475242708e-07f);

        if(isLightPath_0)
        {

#line 1011
            thread Surface_0 _S408 = _S404;

#line 1011
            float3 _S409 = evalReflective_0(&_S408, revWoL_0, woL_5, kernelContext_50);

#line 1011
            w_6 = _S409 / float3(_S403)  * float3((abs(side_0) / max(abs(dot(woW_1, _S397)), 9.9999997473787516e-05f))) ;

#line 1011
        }

#line 1011
        pdfFwd_1 = _S403;

#line 1011
        pdfRev_1 = _S407;

#line 1004
    }
    else
    {

#line 1021
        if(isLightPath_0)
        {

#line 1021
            w_6 = w_6 * float3(clamp(abs(dot(woW_1, _S396)) * abs(side_0) / max(abs(dot(woW_1, _S397)) * abs(dot(wiWorld_1, _S396)), 9.9999997473787516e-05f), 0.0f, 4.0f)) ;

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
    (&res_0)->weight_0 = w_6;
    (&res_0)->pdfFwd_0 = pdfFwd_1;
    (&res_0)->pdfRev_0 = pdfRev_1;
    (&res_0)->cosOut_1 = _S400;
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
[[kernel]] void vcm_camera_trace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* vcmParams_1 [[buffer(20)]], uint device* vcmLightPaths_1 [[buffer(22)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* envPixels_1 [[buffer(11)]], float device* lighting_1 [[buffer(17)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* vcmGridCounts_1 [[buffer(26)]], uint device* vcmGridSorted_1 [[buffer(27)]], uint device* vcmLightVerts_1 [[buffer(21)]], float device* positions_1 [[buffer(2)]], float device* vnormals_1 [[buffer(16)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* vcmLightWeights_1 [[buffer(25)]], uint device* vcmGuideHist_1 [[buffer(28)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* accum_1 [[buffer(8)]])
{

#line 9
    float visTotal_1;

#line 9
    float visLit_1;

#line 9
    float3 radiance_0;

#line 9
    bool track_0;

#line 9
    bool _S410;

#line 9
    bool _S411;

#line 9
    bool track_1;

#line 9
    float emissionPdfW_1;

#line 9
    float directPdfW_1;

#line 9
    float misWeight_0;

#line 9
    thread KernelContext_0 kernelContext_51;

#line 9
    (&kernelContext_51)->params_0 = params_1;

#line 9
    (&kernelContext_51)->vcmParams_0 = vcmParams_1;

#line 9
    (&kernelContext_51)->vcmLightPaths_0 = vcmLightPaths_1;

#line 9
    (&kernelContext_51)->scene_0 = scene_1;

#line 9
    (&kernelContext_51)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_51)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_51)->instances_0 = instances_1;

#line 9
    (&kernelContext_51)->materials_0 = materials_1;

#line 9
    (&kernelContext_51)->indices_0 = indices_1;

#line 9
    (&kernelContext_51)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_51)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_51)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_51)->vcmGridCounts_0 = vcmGridCounts_1;

#line 9
    (&kernelContext_51)->vcmGridSorted_0 = vcmGridSorted_1;

#line 9
    (&kernelContext_51)->vcmLightVerts_0 = vcmLightVerts_1;

#line 9
    (&kernelContext_51)->positions_0 = positions_1;

#line 9
    (&kernelContext_51)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_51)->lights_0 = lights_1;

#line 9
    (&kernelContext_51)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_51)->vcmLightWeights_0 = vcmLightWeights_1;

#line 9
    (&kernelContext_51)->vcmGuideHist_0 = vcmGuideHist_1;

#line 9
    (&kernelContext_51)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_51)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_51)->envCond_0 = envCond_1;

#line 9
    (&kernelContext_51)->accum_0 = accum_1;

    uint w_8 = params_1[int(0)];
    uint h_13 = params_1[int(1)];
    uint _S412 = tid_0.x;

#line 13
    bool lightingOn_0;

#line 13
    if(_S412 >= w_8)
    {

#line 13
        lightingOn_0 = true;

#line 13
    }
    else
    {

#line 13
        lightingOn_0 = (tid_0.y) >= h_13;

#line 13
    }

#line 13
    if(lightingOn_0)
    {

#line 14
        return;
    }
    uint _S413 = tid_0.y;

#line 16
    uint pixel_3 = _S413 * w_8 + _S412;
    uint iteration_0 = (&kernelContext_51)->vcmParams_0[int(2)];
    uint _S414 = (&kernelContext_51)->params_0[int(7)];
    uint lightPathCount_0 = (&kernelContext_51)->vcmParams_0[int(0)];

#line 19
    float _S415 = vpf_0(8U, &kernelContext_51);

#line 19
    float _S416 = vpf_0(9U, &kernelContext_51);

#line 19
    float _S417 = vpf_0(10U, &kernelContext_51);

#line 19
    float _S418 = vpf_0(11U, &kernelContext_51);

#line 19
    float _S419 = vpf_0(12U, &kernelContext_51);

#line 19
    float _S420 = vpf_0(13U, &kernelContext_51);

#line 19
    float _S421 = vpf_0(14U, &kernelContext_51);

#line 19
    float _S422 = vpf_0(15U, &kernelContext_51);

#line 28
    uint _S423 = (&kernelContext_51)->vcmParams_0[int(16)];

#line 28
    float _S424 = vpf_0(18U, &kernelContext_51);

#line 28
    float _S425 = vpf_0(24U, &kernelContext_51);

#line 28
    float _S426 = vpf_0(26U, &kernelContext_51);

#line 28
    float _S427 = vpf_0(7U, &kernelContext_51);

#line 28
    bool _S428 = vcmVcEnabled_0(&kernelContext_51);

#line 28
    bool _S429 = vcmVmEnabled_0(&kernelContext_51);

#line 28
    bool _S430 = vcmLtEnabled_0(&kernelContext_51);

#line 36
    if(lightingCompiled_0)
    {

#line 36
        lightingOn_0 = (&kernelContext_51)->params_0[int(28)] != 0U;

#line 36
    }
    else
    {

#line 36
        lightingOn_0 = false;

#line 36
    }

#line 36
    PathState_0 _S431 = generatePathFor_0(_S412, _S413, iteration_0, &kernelContext_51);

#line 42
    float3 _S432 = float3(1.0f) ;
    thread Rng_0 rng_3;
    (&rng_3)->state_0 = _S431.rng_0;

#line 44
    float _S433 = vcmCameraRayPdfW_0(_S431.dir_0, &kernelContext_51);



    thread VcmMisState_0 mis_0;

#line 48
    float pEnvNee_1;
    if(_S430)
    {

#line 49
        pEnvNee_1 = vcmMis_0(float(lightPathCount_0) / max(_S433, 9.999999960041972e-13f));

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
    float3 _S434 = float3(0.0f) ;

#line 63
    thread Parts_0 parts_1;

#line 63
    (&parts_1)->total_0 = _S434;

#line 63
    (&parts_1)->directDiffuse_0 = _S434;

#line 63
    (&parts_1)->indirectDiffuse_0 = _S434;

#line 63
    (&parts_1)->specular_0 = _S434;

#line 63
    (&parts_1)->transmission_0 = _S434;

#line 63
    (&parts_1)->emission_0 = _S434;

#line 68
    bool _S435 = lightPathCount_0 > 0U;

#line 68
    uint pairedPath_0;

#line 68
    if(_S435)
    {

#line 68
        uint _S436 = pixel_3 % lightPathCount_0;

#line 68
        pairedPath_0 = _S436;

#line 68
    }
    else
    {

#line 68
        pairedPath_0 = 0U;

#line 68
    }

#line 68
    bool hasBg_0;
    if(_S428)
    {

#line 69
        hasBg_0 = _S435;

#line 69
    }
    else
    {

#line 69
        hasBg_0 = false;

#line 69
    }

#line 69
    uint _S437;

#line 69
    if(hasBg_0)
    {

#line 69
        _S437 = *((&kernelContext_51)->vcmLightPaths_0+2U * pairedPath_0);

#line 69
    }
    else
    {

#line 69
        _S437 = 0U;

#line 69
    }
    if(_S428)
    {

#line 70
        hasBg_0 = _S435;

#line 70
    }
    else
    {

#line 70
        hasBg_0 = false;

#line 70
    }

#line 70
    if(hasBg_0)
    {

#line 70
        pairedPath_0 = *((&kernelContext_51)->vcmLightPaths_0+(2U * pairedPath_0 + 1U));

#line 70
    }
    else
    {

#line 70
        pairedPath_0 = 0U;

#line 70
    }

    uint emitterCount_1 = (&kernelContext_51)->params_0[int(23)];

#line 72
    float _S438 = pf_0(20U, &kernelContext_51);

#line 72
    float _S439 = pf_0(21U, &kernelContext_51);

#line 72
    float _S440 = pf_0(22U, &kernelContext_51);
    float3 sky_1 = float3(_S438, _S439, _S440);
    bool hasEnv_1 = (&kernelContext_51)->params_0[int(24)] > 0U;
    if(hasEnv_1)
    {

#line 75
        hasBg_0 = true;

#line 75
    }
    else
    {

#line 75
        hasBg_0 = any(sky_1 > (float3(0.0f) ));

#line 75
    }
    if(hasBg_0)
    {

#line 76
        if(emitterCount_1 > 0U)
        {

#line 76
            pEnvNee_1 = 0.5f;

#line 76
        }
        else
        {

#line 76
            pEnvNee_1 = 1.0f;

#line 76
        }

#line 76
    }
    else
    {

#line 76
        pEnvNee_1 = 0.0f;

#line 76
    }
    bool _S441 = emitterCount_1 > 0U;

#line 77
    float _S442;

#line 77
    if(_S441)
    {

#line 77
        _S442 = 1.0f - pEnvNee_1;

#line 77
    }
    else
    {

#line 77
        _S442 = 0.0f;

#line 77
    }

#line 77
    float3 org_5 = _S431.org_0;

#line 77
    float3 dir_8 = _S431.dir_0;

#line 77
    uint cls_4 = 0U;

#line 77
    bool inVolume_0 = false;

#line 77
    float volDensity_2 = 0.0f;

#line 77
    float3 volSigmaA_0 = _S434;

#line 77
    float heroLam_0 = 0.0f;

#line 77
    float3 volTint_0 = _S432;

#line 77
    uint prevInst_1 = 0U;

#line 77
    bool hasSpecularCam_0 = false;

#line 77
    uint depth_3 = 0U;

#line 77
    float3 thr_2 = _S432;

#line 77
    float3 radiance_1 = _S434;

#line 77
    float pathLen_3 = 0.0f;

#line 77
    float visTotal_2 = 0.0f;

#line 77
    float visLit_2 = 0.0f;

    for(;;)
    {

#line 79
        if(depth_3 < _S414)
        {
        }
        else
        {

#line 79
            radiance_0 = radiance_1;

#line 79
            visLit_1 = visLit_2;

#line 79
            visTotal_1 = visTotal_2;

#line 79
            break;
        }
        uint _S443 = depth_3 + 2U;
        bool _S444 = depth_3 == 0U;

#line 82
        Hit_0 hq_1;

#line 82
        if(_S444)
        {

#line 82
            Hit_0 _S445 = tracePrimary_0(org_5, dir_8, &kernelContext_51);

#line 82
            hq_1 = _S445;

#line 82
        }
        else
        {

#line 82
            Hit_0 _S446 = traceBounce_0(org_5, dir_8, cls_4, &kernelContext_51);

#line 82
            hq_1 = _S446;

#line 82
        }

#line 82
        float misWeight_1;

        if(!hq_1.hit_0)
        {
            if(_S444)
            {

#line 86
                hasBg_0 = (&kernelContext_51)->params_0[int(42)] != 0U;

#line 86
            }
            else
            {

#line 86
                hasBg_0 = false;

#line 86
            }

#line 86
            if(hasBg_0)
            {

#line 86
                radiance_0 = radiance_1;

#line 86
                visLit_1 = visLit_2;

#line 86
                visTotal_1 = visTotal_2;
                break;
            }

#line 88
            thread float3 bgLe_0;
            thread float pdfDir_1;

#line 89
            thread float directPdfW_2;

#line 89
            thread float emissionPdfW_2;

#line 89
            vcmEvalBackground_0(dir_8, &bgLe_0, &pdfDir_1, &directPdfW_2, &emissionPdfW_2, &kernelContext_51);

            if(_S444)
            {

#line 91
                hasBg_0 = hasEnv_1;

#line 91
            }
            else
            {

#line 91
                hasBg_0 = false;

#line 91
            }

#line 91
            if(hasBg_0)
            {

#line 91
                float3 _S447 = envRadianceBilinear_0(dir_8, &kernelContext_51);
                bgLe_0 = _S447 + sky_1;

#line 91
            }



            if(depth_3 > 0U)
            {

#line 95
                misWeight_1 = 1.0f / (1.0f + (vcmMis_0(directPdfW_2) * (&mis_0)->dVCM_1 + vcmMis_0(emissionPdfW_2) * (&mis_0)->dVC_1));

#line 95
            }
            else
            {

#line 95
                misWeight_1 = 1.0f;

#line 95
            }

#line 95
            float3 _S448 = clampIndirect_0(depth_3, thr_2 * bgLe_0 * float3(misWeight_1) , &kernelContext_51);

#line 101
            float3 radiance_2 = radiance_1 + _S448;
            if(lightingOn_0)
            {
                Parts_file_0(&parts_1, depth_3, cls_4, _S448);

#line 104
                addLightGroup_0(pixel_3, (&kernelContext_51)->params_0[int(110)] & 7U, _S448, &kernelContext_51);

#line 102
            }

#line 102
            radiance_0 = radiance_2;

#line 102
            visLit_1 = visLit_2;

#line 102
            visTotal_1 = visTotal_2;

#line 107
            break;
        }

#line 82
        Hit_0 _S449 = hq_1;

#line 111
        uint _S450 = hq_1.inst_0 * 16U;

#line 111
        uint _S451 = _S450 + 3U;

#line 111
        uint instFlags_0 = (&kernelContext_51)->instances_0[_S451] >> 24U;

#line 111
        bool _S452;
        if(_S444)
        {

#line 112
            _S452 = (instFlags_0 & 32U) != 0U;

#line 112
        }
        else
        {

#line 112
            _S452 = false;

#line 112
        }

#line 112
        if(_S452)
        {

#line 112
            radiance_0 = radiance_1;

#line 112
            visLit_1 = visLit_2;

#line 112
            visTotal_1 = visTotal_2;
            break;
        }

#line 113
        bool _S453;

#line 113
        bool inVolume_1;

#line 113
        float3 thr_3;

#line 113
        float3 volSigmaA_1;

#line 113
        float3 volTint_1;


        if((&kernelContext_51)->params_0[int(81)] != 0U)
        {

#line 116
            float _S454 = opacityAt_0(_S449.inst_0, hq_1.prim_0, hq_1.bary_0, &kernelContext_51);


            if(_S454 < 1.0f)
            {

#line 119
                float _S455 = Rng_next_0(&rng_3);

#line 119
                _S453 = _S455 >= _S454;

#line 119
            }
            else
            {

#line 119
                _S453 = false;

#line 119
            }

#line 119
            if(_S453)
            {

                float pathLen_4 = pathLen_3 + hq_1.t_0;

#line 122
                org_5 = org_5 + dir_8 * float3((hq_1.t_0 + 9.9999997473787516e-05f)) ;

#line 122
                inVolume_1 = inVolume_0;

#line 122
                misWeight_1 = volDensity_2;

#line 122
                volSigmaA_1 = volSigmaA_0;

#line 122
                volTint_1 = volTint_0;

#line 122
                thr_3 = thr_2;

#line 122
                radiance_0 = radiance_1;

#line 122
                pathLen_3 = pathLen_4;

#line 122
                visTotal_1 = visTotal_2;

#line 122
                visLit_1 = visLit_2;

#line 79
                uint _S456 = depth_3 + 1U;

#line 79
                inVolume_0 = inVolume_1;

#line 79
                volDensity_2 = misWeight_1;

#line 79
                volSigmaA_0 = volSigmaA_1;

#line 79
                volTint_0 = volTint_1;

#line 79
                depth_3 = _S456;

#line 79
                thr_2 = thr_3;

#line 79
                radiance_1 = radiance_0;

#line 79
                visTotal_2 = visTotal_1;

#line 79
                visLit_2 = visLit_1;

#line 79
                continue;
            }

#line 116
        }

#line 82
        Hit_0 _S457 = hq_1;

#line 127
        float pathLen_5 = pathLen_3 + hq_1.t_0;



        if(inVolume_0)
        {

#line 131
            _S453 = volDensity_2 > 0.0f;

#line 131
        }
        else
        {

#line 131
            _S453 = false;

#line 131
        }

#line 131
        bool _S458;

#line 131
        bool _S459;

#line 131
        uint cls_5;

#line 131
        uint si_0;

#line 131
        float3 radiance_3;

#line 131
        float3 thr_4;

#line 131
        float3 le_3;

#line 131
        int dz_0;

#line 131
        int dy_0;

#line 131
        int dx_0;

#line 131
        if(_S453)
        {
            float _S460 = min(_S457.t_0, 32.0f);
            float sigmaS_0 = clamp(volDensity_2 * 0.25f, 0.0f, 2.0f);
            if(_S429)
            {

#line 135
                _S458 = sigmaS_0 > 9.9999997473787516e-05f;

#line 135
            }
            else
            {

#line 135
                _S458 = false;

#line 135
            }

#line 135
            if(_S458)
            {

#line 135
                _S459 = _S460 > 9.9999997473787516e-05f;

#line 135
            }
            else
            {

#line 135
                _S459 = false;

#line 135
            }

#line 135
            if(_S459)
            {

                float _S461 = _S415 * _S415;

                float _S462 = 15.0f / max(25.132741928100586f * _S415 * _S415 * _S415 * float(lightPathCount_0), 9.99999993922529029e-09f);

                float _S463 = _S460 / 4.0f;

#line 142
                cls_5 = 0U;

#line 142
                radiance_3 = _S434;

                for(;;)
                {

#line 144
                    if(cls_5 < 4U)
                    {
                    }
                    else
                    {

#line 144
                        break;
                    }
                    float _S464 = float(cls_5);

#line 146
                    float _S465 = Rng_next_0(&rng_3);

#line 146
                    float3 _S466 = float3(((_S464 + _S465) * _S463)) ;
                    float3 pCam_0 = org_5 + dir_8 * _S466;
                    float3 _S467 = exp(- (volSigmaA_0 + float3(sigmaS_0) ) * _S466);

                    int3 _S468 = int3(floor(pCam_0 * float3(_S424)  - float3(0.5f) ));

#line 150
                    dz_0 = int(0);
                    for(;;)
                    {

#line 151
                        if(dz_0 <= int(1))
                        {
                        }
                        else
                        {

#line 151
                            break;
                        }

#line 151
                        dy_0 = int(0);

#line 151
                        thr_3 = radiance_3;
                        for(;;)
                        {

#line 152
                            if(dy_0 <= int(1))
                            {
                            }
                            else
                            {

#line 152
                                break;
                            }

#line 152
                            dx_0 = int(0);
                            for(;;)
                            {

#line 153
                                if(dx_0 <= int(1))
                                {
                                }
                                else
                                {

#line 153
                                    break;
                                }

                                uint _S469 = 262144U + vcmCellHash_0(_S468 + int3(dx_0, dy_0, dz_0));
                                uint _S470 = *((&kernelContext_51)->vcmGridCounts_0+(_S469 + 1U));

#line 157
                                si_0 = *((&kernelContext_51)->vcmGridCounts_0+_S469);

#line 157
                                thr_4 = thr_3;
                                for(;;)
                                {

#line 158
                                    if(si_0 < _S470)
                                    {
                                    }
                                    else
                                    {

#line 158
                                        break;
                                    }

#line 158
                                    VcmLightVertex_0 _S471 = vcmLoadLightVertex_0(*((&kernelContext_51)->vcmGridSorted_0+si_0), &kernelContext_51);


                                    if(((_S471.flags_0) & 2U) == 0U)
                                    {

#line 162
                                        si_0 = si_0 + 1U;

#line 158
                                        continue;
                                    }



                                    float3 diff_0 = pCam_0 - _S471.pos_0;
                                    float d2_2 = dot(diff_0, diff_0);
                                    if(d2_2 >= _S461)
                                    {

#line 166
                                        si_0 = si_0 + 1U;

#line 158
                                        continue;
                                    }

#line 167
                                    float phase_0 = vcmHgPhase_0(dot(- dir_8, _S471.wo_0), 0.44999998807907104f);
                                    float k3d_0 = (1.0f - d2_2 / _S461) * _S462;

                                    if((_S471.lambdaHero_0) > 0.0f)
                                    {

#line 170
                                        le_3 = spectralCmfRgb_0(_S471.lambdaHero_0) * float3((_S471.thr_1.x * phase_0 * k3d_0)) ;

#line 170
                                    }
                                    else
                                    {

#line 170
                                        le_3 = _S471.thr_1.xyz * float3((phase_0 * k3d_0)) ;

#line 170
                                    }

#line 170
                                    thr_4 = thr_4 + _S467 * le_3 * float3(_S463) ;

#line 158
                                    si_0 = si_0 + 1U;

#line 158
                                }

#line 153
                                dx_0 = dx_0 + int(1);

#line 153
                                thr_3 = thr_4;

#line 153
                            }

#line 152
                            dy_0 = dy_0 + int(1);

#line 152
                        }

#line 151
                        dz_0 = dz_0 + int(1);

#line 151
                        radiance_3 = thr_3;

#line 151
                    }

#line 144
                    cls_5 = cls_5 + 1U;

#line 144
                }

#line 179
                uint _S472 = depth_3 + 1U;

#line 179
                float3 _S473 = clampIndirect_0(_S472, thr_2 * radiance_3, &kernelContext_51);
                float3 radiance_4 = radiance_1 + _S473;
                if(lightingOn_0)
                {

#line 182
                    if(_S444)
                    {

#line 182
                        si_0 = 2U;

#line 182
                    }
                    else
                    {

#line 182
                        si_0 = cls_4;

#line 182
                    }

#line 182
                    Parts_file_0(&parts_1, _S472, si_0, _S473);

#line 181
                }

#line 181
                radiance_3 = radiance_4;

#line 135
            }
            else
            {

#line 135
                radiance_3 = radiance_1;

#line 135
            }

#line 185
            if(heroLam_0 > 0.0f)
            {

#line 185
                thr_3 = thr_2 * float3(exp(- (- log(max(spectralUpsample_0(volTint_0, heroLam_0), 0.0020000000949949026f)) * volDensity_2 + sigmaS_0) * _S460)) ;

#line 185
            }
            else
            {

#line 185
                thr_3 = thr_2 * exp(- (volSigmaA_0 + float3(sigmaS_0) ) * float3(_S460) );

#line 185
            }

#line 194
            if((max(thr_3.x, max(thr_3.y, thr_3.z))) <= 1.00000001168609742e-07f)
            {

#line 194
                radiance_0 = radiance_3;

#line 194
                visLit_1 = visLit_2;

#line 194
                visTotal_1 = visTotal_2;
                break;
            }

#line 131
        }
        else
        {

#line 131
            thr_3 = thr_2;

#line 131
            radiance_3 = radiance_1;

#line 131
        }

#line 200
        uint miCheck_0 = (&kernelContext_51)->instances_0[_S450 + 2U] * 48U;
        if(heroLam_0 == 0.0f)
        {

#line 201
            bool _S474 = vcmSpectralEnabled_0(&kernelContext_51);

#line 201
            _S458 = _S474;

#line 201
        }
        else
        {

#line 201
            _S458 = false;

#line 201
        }

#line 201
        if(_S458)
        {

#line 201
            _S459 = (&kernelContext_51)->materials_0[miCheck_0 + 21U] > 0.0f;

#line 201
        }
        else
        {

#line 201
            _S459 = false;

#line 201
        }

#line 201
        bool _S475;

#line 201
        if(_S459)
        {

#line 201
            _S475 = (&kernelContext_51)->materials_0[miCheck_0 + 8U] > 0.0f;

#line 201
        }
        else
        {

#line 201
            _S475 = false;

#line 201
        }

#line 201
        float heroLam_1;

#line 201
        if(_S475)
        {



            float heroLam_2 = sampleHeroWavelengths_0(fract(float(pcg_0((pixel_3 ^ ((&kernelContext_51)->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(iteration_0) * 0.6180340051651001f)).x;
            float3 thr_5 = thr_3 * spectralCmfRgb_0(heroLam_2);

#line 207
            heroLam_1 = heroLam_2;

#line 207
            thr_4 = thr_5;

#line 201
        }
        else
        {

#line 201
            heroLam_1 = heroLam_0;

#line 201
            thr_4 = thr_3;

#line 201
        }

#line 201
        thread Hit_0 _S476 = hq_1;

#line 201
        VcmHitInfo_0 _S477 = vcmDecodeHit_0(&_S476, org_5, dir_8, pathLen_5, heroLam_1, &kernelContext_51);

#line 211
        float3 wo_4 = - dir_8;

#line 216
        float invCosInMis_0 = 1.0f / vcmMis_0(max(abs(dot(_S477.n_4, wo_4)), 9.9999997473787516e-05f));
        (&mis_0)->dVCM_1 = (&mis_0)->dVCM_1 * vcmMis_0(_S457.t_0 * _S457.t_0) * invCosInMis_0;
        (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * invCosInMis_0;
        (&mis_0)->dVM_1 = (&mis_0)->dVM_1 * invCosInMis_0;

#line 219
        bool _S478;

#line 225
        if(prevInst_1 != 0U)
        {

#line 225
            uint _S479 = emitMask_0(_S449.inst_0, &kernelContext_51);

#line 225
            uint _S480 = recvMask_0(prevInst_1 - 1U, &kernelContext_51);

#line 225
            _S478 = (_S479 & _S480) == 0U;

#line 225
        }
        else
        {

#line 225
            _S478 = false;

#line 225
        }

#line 225
        if(_S478)
        {

#line 225
            le_3 = _S434;

#line 225
        }
        else
        {

#line 225
            le_3 = _S477.le_1;

#line 225
        }

#line 225
        float visLit_3;

#line 225
        float3 radiance_5;

        if(any(le_3 > (float3(0.0f) )))
        {
            uint eb_0 = (&kernelContext_51)->instances_0[_S451] & 16777215U;


            bool _S481 = eb_0 != 0U;

#line 232
            if(_S481)
            {
                uint e_1 = (eb_0 - 1U + hq_1.prim_0) * 16U;
                float _S482 = max(abs(dot(_S477.nOut_0, dir_8)), 9.9999997473787516e-06f);
                float _S483 = areaSpreadFactor_0(_S482, (&kernelContext_51)->emitters_0[e_1 + 15U]);
                if(depth_3 > 0U)
                {
                    float _S484 = max((&kernelContext_51)->emitters_0[e_1 + 12U], 1.00000001335143196e-10f);
                    float selPdf_0 = (&kernelContext_51)->emitters_0[e_1 + 13U];

#line 240
                    misWeight_1 = 1.0f / (1.0f + (vcmMis_0(_S442 * selPdf_0 / _S484) * (&mis_0)->dVCM_1 + vcmMis_0(_S421 * (selPdf_0 / _S484) * (0.5f * _S482 / 3.1415927410125732f)) * (&mis_0)->dVC_1));

#line 237
                }
                else
                {

#line 237
                    misWeight_1 = 1.0f;

#line 237
                }

#line 231
                float _S485 = misWeight_1;

#line 231
                misWeight_1 = _S483;

#line 231
                visLit_3 = _S485;
            }
            else
            {

#line 232
                misWeight_1 = 1.0f;

#line 232
                visLit_3 = 1.0f;

#line 232
            }

#line 232
            float3 _S486 = clampIndirect_0(depth_3, thr_4 * le_3 * float3(misWeight_1)  * float3(visLit_3) , &kernelContext_51);

#line 248
            float3 radiance_6 = radiance_3 + _S486;
            if(lightingOn_0)
            {
                Parts_file_0(&parts_1, depth_3, cls_4, _S486);
                if(_S481)
                {

#line 252
                    cls_5 = emitterLightGroup_0((&kernelContext_51)->emitters_0[(eb_0 - 1U + hq_1.prim_0) * 16U + 15U]);

#line 252
                }
                else
                {

#line 252
                    cls_5 = 0U;

#line 252
                }

#line 252
                addLightGroup_0(pixel_3, cls_5, _S486, &kernelContext_51);

#line 249
            }

#line 249
            radiance_5 = radiance_6;

#line 227
        }
        else
        {

#line 227
            radiance_5 = radiance_3;

#line 227
        }

#line 258
        uint _S487 = depth_3 + 1U;

#line 258
        if(_S487 >= _S414)
        {

#line 258
            radiance_0 = radiance_5;

#line 258
            visLit_1 = visLit_2;

#line 258
            visTotal_1 = visTotal_2;
            break;
        }

#line 259
        thread VcmHitInfo_0 _S488 = _S477;

        thread float3 woL_6;

#line 261
        Surface_0 _S489 = vcmMakeSurface_0(&_S488, wo_4, &woL_6, &kernelContext_51);

#line 261
        thread Surface_0 _S490 = _S489;

#line 261
        bool _S491 = vcmIsPureSpecular_0(&_S490);

#line 261
        bool _S492;

#line 261
        bool chooseEnv_0;

#line 261
        bool hasSpecularCam_1;

#line 261
        bool _S493;

#line 261
        float3 thr_6;

#line 261
        float3 vmDirect_0;



        if(!_S491)
        {

#line 272
            uint _S494 = (&kernelContext_51)->params_0[int(5)];

#line 272
            cls_5 = 0U;

#line 272
            thr_6 = radiance_5;

#line 272
            misWeight_1 = visTotal_2;

#line 272
            visLit_3 = visLit_2;
            for(;;)
            {

#line 273
                if(cls_5 < _S494)
                {
                }
                else
                {

#line 273
                    break;
                }
                uint o_6 = cls_5 * 20U;
                uint kind_0 = (&kernelContext_51)->lights_0[o_6];
                bool virt_0 = kind_0 == 3U;
                if(virt_0)
                {

#line 278
                    if(lightingOn_0)
                    {

#line 278
                        _S492 = _S444;

#line 278
                    }
                    else
                    {

#line 278
                        _S492 = false;

#line 278
                    }

#line 278
                    _S492 = !_S492;

#line 278
                }
                else
                {

#line 278
                    _S492 = false;

#line 278
                }

#line 278
                if(_S492)
                {

#line 278
                    radiance_0 = thr_6;

#line 278
                    visTotal_1 = misWeight_1;

#line 278
                    visLit_1 = visLit_3;
                    cls_5 = cls_5 + 1U;

#line 279
                    thr_6 = radiance_0;

#line 279
                    misWeight_1 = visTotal_1;

#line 279
                    visLit_3 = visLit_1;

#line 273
                    continue;
                }

#line 280
                uint _S495 = (&kernelContext_51)->lights_0[o_6 + 14U];

#line 280
                uint _S496 = recvMask_0(_S449.inst_0, &kernelContext_51);

#line 280
                if((_S495 & _S496) == 0U)
                {

#line 280
                    radiance_0 = thr_6;

#line 280
                    visTotal_1 = misWeight_1;

#line 280
                    visLit_1 = visLit_3;
                    cls_5 = cls_5 + 1U;

#line 281
                    thr_6 = radiance_0;

#line 281
                    misWeight_1 = visTotal_1;

#line 281
                    visLit_3 = visLit_1;

#line 273
                    continue;
                }

#line 283
                float3 col_0 = float3((as_type<float>(((&kernelContext_51)->lights_0[o_6 + 1U]))), (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 2U]))), (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 3U])))) * float3((as_type<float>(((&kernelContext_51)->lights_0[o_6 + 4U])))) ;
                float3 vec_0 = float3((as_type<float>(((&kernelContext_51)->lights_0[o_6 + 5U]))), (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 6U]))), (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 7U]))));
                bool _S497 = !virt_0;

#line 285
                if(_S497)
                {

#line 285
                    chooseEnv_0 = cls_5 < _S423;

#line 285
                }
                else
                {

#line 285
                    chooseEnv_0 = false;

#line 285
                }

#line 285
                if(chooseEnv_0)
                {

#line 285
                    visTotal_1 = (&kernelContext_51)->vcmLightWeights_0[cls_5];

#line 285
                }
                else
                {

#line 285
                    visTotal_1 = 0.0f;

#line 285
                }
                float lightPickProb_0 = _S420 * visTotal_1;

#line 294
                if(kind_0 == 1U)
                {

#line 294
                    hasSpecularCam_1 = true;

#line 294
                }
                else
                {

#line 294
                    hasSpecularCam_1 = virt_0;

#line 294
                }

#line 294
                if(hasSpecularCam_1)
                {
                    float3 wi_1 = - normalize(vec_0);


                    if(virt_0)
                    {

#line 299
                        visLit_1 = 0.0f;

#line 299
                    }
                    else
                    {

#line 299
                        float _S498 = vcmDirLightPosPdf_0(_S477.p_3, - wi_1, &kernelContext_51);

#line 299
                        visLit_1 = _S498;

#line 299
                    }
                    float _S499 = lightPickProb_0 * visLit_1;

#line 300
                    volSigmaA_1 = wi_1;

#line 300
                    visLit_1 = 1.00000001504746622e+30f;

#line 300
                    emissionPdfW_1 = _S499;

#line 300
                    directPdfW_1 = 1.0f;

#line 300
                    volTint_1 = col_0;

#line 294
                }
                else
                {

#line 305
                    float3 toL_0 = vec_0 - _S477.p_3;
                    float _S500 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                    float dist_0 = sqrt(_S500);
                    float3 wi_2 = toL_0 / float3(dist_0) ;
                    float3 liRad_0 = col_0 / float3(_S500) ;
                    uint _S501 = o_6 + 15U;

#line 310
                    if((&kernelContext_51)->lights_0[_S501] != 0U)
                    {

#line 310
                        float _S502 = iesFactor_0((&kernelContext_51)->lights_0[_S501] - 1U, - wi_2, &kernelContext_51);

#line 310
                        volSigmaA_1 = liRad_0 * float3(_S502) ;

#line 310
                    }
                    else
                    {

#line 310
                        volSigmaA_1 = liRad_0;

#line 310
                    }


                    if(kind_0 == 2U)
                    {
                        float3 axis_0 = normalize(float3((as_type<float>(((&kernelContext_51)->lights_0[o_6 + 8U]))), (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 9U]))), (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 10U])))));
                        float scale_0 = (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 11U])));
                        float offset_0 = (as_type<float>(((&kernelContext_51)->lights_0[o_6 + 12U])));
                        float3 _S503 = - wi_2;

#line 318
                        float att_0 = saturate(dot(axis_0, _S503) * scale_0 + offset_0);
                        float3 liRad_1 = volSigmaA_1 * float3((att_0 * att_0)) ;

#line 319
                        float _S504 = vcmSpotLightDirPdf_0(vec_0, axis_0, clamp(- offset_0 / max(scale_0, 9.9999997473787516e-06f), -1.0f, 0.99989998340606689f), _S503, &kernelContext_51);

#line 319
                        visLit_1 = _S504;

#line 319
                        volTint_1 = liRad_1;

#line 313
                    }
                    else
                    {

#line 313
                        float _S505 = vcmPointLightDirPdf_0(cls_5, vec_0, - wi_2, &kernelContext_51);

#line 313
                        visLit_1 = _S505;

#line 313
                        volTint_1 = volSigmaA_1;

#line 313
                    }

#line 327
                    float _S506 = lightPickProb_0 * visLit_1;

#line 327
                    volSigmaA_1 = wi_2;

#line 327
                    visLit_1 = dist_0;

#line 327
                    emissionPdfW_1 = _S506;

#line 327
                    directPdfW_1 = _S500;

#line 294
                }

#line 331
                float cosi_1 = dot(_S477.n_4, volSigmaA_1);
                if(cosi_1 > 9.9999997473787516e-06f)
                {

#line 332
                    _S493 = (dot(_S477.ng_3, volSigmaA_1)) > 0.0f;

#line 332
                }
                else
                {

#line 332
                    _S493 = false;

#line 332
                }

#line 332
                if(_S493)
                {

#line 332
                    inVolume_1 = (volTint_1.x + volTint_1.y + volTint_1.z) > 0.0f;

#line 332
                }
                else
                {

#line 332
                    inVolume_1 = false;

#line 332
                }

#line 332
                float visTotal_3;

#line 332
                float visLit_4;

#line 332
                if(inVolume_1)
                {

#line 332
                    bool _S507 = occluded_0(_S477.p_3, volSigmaA_1, visLit_1 - 0.0010000000474974513f, &kernelContext_51);


                    if(lightingOn_0)
                    {

#line 335
                        track_0 = _S444;

#line 335
                    }
                    else
                    {

#line 335
                        track_0 = false;

#line 335
                    }
                    bool _S508 = !_S507;

#line 336
                    if(_S508)
                    {

#line 336
                        _S410 = true;

#line 336
                    }
                    else
                    {

#line 336
                        _S410 = track_0;

#line 336
                    }

#line 336
                    if(_S410)
                    {
                        float3 wiL_11 = float3(dot(volSigmaA_1, _S477.T_0), dot(volSigmaA_1, _S477.B_0), cosi_1);

#line 338
                        thread Surface_0 _S509 = _S489;

#line 338
                        Lobes_0 _S510 = evalLobes_0(&_S509, woL_6, wiL_11, &kernelContext_51);


                        if(_S497)
                        {

#line 341
                            thread VcmHitInfo_0 _S511 = _S477;

                            thread float3 revWoL_1;

#line 343
                            Surface_0 _S512 = vcmMakeSurface_0(&_S511, volSigmaA_1, &revWoL_1, &kernelContext_51);

#line 343
                            thread Surface_0 _S513 = _S512;

#line 343
                            float _S514 = reflectivePdf_0(&_S513, revWoL_1, woL_6);

#line 343
                            misWeight_0 = 1.0f / (1.0f + vcmMis_0(emissionPdfW_1 * cosi_1 / max(directPdfW_1, 9.999999960041972e-13f)) * (_S418 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S514)));

#line 341
                        }
                        else
                        {

#line 341
                            misWeight_0 = 1.0f;

#line 341
                        }

#line 350
                        float3 _S515 = thr_4 * _S510.diffuse_0 * volTint_1;

#line 350
                        float3 cd_1 = _S515 * float3(misWeight_0) ;
                        float3 _S516 = thr_4 * _S510.specular_1 * volTint_1;

#line 351
                        float3 cs_2 = _S516 * float3(misWeight_0) ;
                        if(_S508)
                        {

#line 352
                            _S411 = _S497;

#line 352
                        }
                        else
                        {

#line 352
                            _S411 = false;

#line 352
                        }

#line 352
                        if(_S411)
                        {

#line 352
                            float3 _S517 = clampIndirect_0(depth_3, cd_1 + cs_2, &kernelContext_51);


                            float3 radiance_7 = thr_6 + _S517;
                            if(lightingOn_0)
                            {

#line 356
                                Parts_addLight_0(&parts_1, depth_3, cls_4, _S517, cd_1, cs_2, &kernelContext_51);

#line 356
                            }

#line 356
                            radiance_0 = radiance_7;

#line 352
                        }
                        else
                        {

#line 352
                            radiance_0 = thr_6;

#line 352
                        }

#line 359
                        if(track_0)
                        {
                            if(virt_0)
                            {

#line 361
                                visTotal_3 = 0.0f;

#line 361
                            }
                            else
                            {

#line 361
                                visTotal_3 = lum_0(cd_1 + cs_2);

#line 361
                            }
                            float visTotal_4 = misWeight_1 + visTotal_3;
                            if(_S507)
                            {

#line 363
                                visLit_4 = 0.0f;

#line 363
                            }
                            else
                            {

#line 363
                                visLit_4 = visTotal_3;

#line 363
                            }

#line 363
                            float visLit_5 = visLit_3 + visLit_4;

#line 368
                            uint _S518 = (&kernelContext_51)->lights_0[o_6 + 13U];

#line 368
                            float3 _S519 = float3(cosi_1) ;

#line 368
                            float3 _S520 = _S515 / _S519;

#line 368
                            float3 _S521 = _S516 / _S519;

#line 368
                            float _S522;

#line 368
                            if(_S507)
                            {

#line 368
                                _S522 = 0.0f;

#line 368
                            }
                            else
                            {

#line 368
                                _S522 = 1.0f;

#line 368
                            }

#line 368
                            float _S523;

#line 368
                            if(_S507)
                            {

#line 368
                                _S523 = 0.0f;

#line 368
                            }
                            else
                            {

#line 368
                                _S523 = cosi_1;

#line 368
                            }

#line 368
                            addSlot_0(pixel_3, _S518, _S520, _S521, volSigmaA_1, _S522, _S523, &kernelContext_51);
                            if(_S508)
                            {

#line 369
                                track_1 = _S497;

#line 369
                            }
                            else
                            {

#line 369
                                track_1 = false;

#line 369
                            }

#line 369
                            if(track_1)
                            {

#line 369
                                addLightGroup_0(pixel_3, (&kernelContext_51)->lights_0[o_6 + 17U], cd_1 + cs_2, &kernelContext_51);

#line 369
                            }

#line 369
                            visTotal_3 = visTotal_4;

#line 369
                            visLit_4 = visLit_5;

#line 359
                        }
                        else
                        {

#line 359
                            visTotal_3 = misWeight_1;

#line 359
                            visLit_4 = visLit_3;

#line 359
                        }

#line 336
                    }
                    else
                    {

#line 336
                        radiance_0 = thr_6;

#line 336
                        visTotal_3 = misWeight_1;

#line 336
                        visLit_4 = visLit_3;

#line 336
                    }

#line 332
                }
                else
                {

#line 374
                    if(_S497)
                    {

#line 374
                        track_0 = (_S489.transmission_3) > 0.0f;

#line 374
                    }
                    else
                    {

#line 374
                        track_0 = false;

#line 374
                    }

#line 374
                    if(track_0)
                    {

#line 374
                        _S410 = (_S489.metallic_5) < 1.0f;

#line 374
                    }
                    else
                    {

#line 374
                        _S410 = false;

#line 374
                    }

#line 374
                    if(_S410)
                    {

#line 374
                        _S411 = (_S489.alpha_2) >= 0.0020000000949949026f;

#line 374
                    }
                    else
                    {

#line 374
                        _S411 = false;

#line 374
                    }

#line 374
                    if(_S411)
                    {

#line 374
                        track_1 = (dot(_S477.ng_3, volSigmaA_1)) < 0.0f;

#line 374
                    }
                    else
                    {

#line 374
                        track_1 = false;

#line 374
                    }

#line 374
                    if(track_1)
                    {

#line 374
                        bool _S524 = occluded_0(offsetRayT_0(_S477.hit_1, - _S477.ng_3, _S477.hitT_0), volSigmaA_1, visLit_1 - 0.0010000000474974513f, &kernelContext_51);



                        if(!_S524)
                        {
                            float3 _S525 = float3(dot(volSigmaA_1, _S477.T_0), dot(volSigmaA_1, _S477.B_0), cosi_1);

#line 380
                            thread Surface_0 _S526 = _S489;

#line 380
                            float3 _S527 = evalTransmissive_0(&_S526, woL_6, _S525);

#line 380
                            float3 _S528 = clampIndirect_0(depth_3, thr_4 * _S527 * volTint_1, &kernelContext_51);

                            float3 radiance_8 = thr_6 + _S528;
                            if(lightingOn_0)
                            {

#line 384
                                if(_S444)
                                {

#line 384
                                    si_0 = 2U;

#line 384
                                }
                                else
                                {

#line 384
                                    si_0 = cls_4;

#line 384
                                }

#line 384
                                Parts_file_0(&parts_1, _S487, si_0, _S528);

#line 383
                            }

#line 383
                            radiance_0 = radiance_8;

#line 378
                        }
                        else
                        {

#line 378
                            radiance_0 = thr_6;

#line 378
                        }

#line 374
                    }
                    else
                    {

#line 374
                        radiance_0 = thr_6;

#line 374
                    }

#line 374
                    visTotal_3 = misWeight_1;

#line 374
                    visLit_4 = visLit_3;

#line 332
                }

#line 332
                visTotal_1 = visTotal_3;

#line 332
                visLit_1 = visLit_4;

#line 273
                cls_5 = cls_5 + 1U;

#line 273
                thr_6 = radiance_0;

#line 273
                misWeight_1 = visTotal_1;

#line 273
                visLit_3 = visLit_1;

#line 273
            }

#line 390
            if(_S441)
            {

#line 390
                _S492 = true;

#line 390
            }
            else
            {

#line 390
                _S492 = hasBg_0;

#line 390
            }

#line 390
            if(_S492)
            {
                if(hasBg_0)
                {

#line 392
                    float _S529 = Rng_next_0(&rng_3);

#line 392
                    chooseEnv_0 = _S529 < pEnvNee_1;

#line 392
                }
                else
                {

#line 392
                    chooseEnv_0 = false;

#line 392
                }
                if(!chooseEnv_0)
                {

#line 393
                    hasSpecularCam_1 = _S441;

#line 393
                }
                else
                {

#line 393
                    hasSpecularCam_1 = false;

#line 393
                }

#line 393
                if(hasSpecularCam_1)
                {
                    float _S530 = Rng_next_0(&rng_3);
                    uint e_2 = sampleAlias_0((&kernelContext_51)->emitCdf_0, 0U, emitterCount_1, _S530) * 16U;
                    float3 a_6 = float3((&kernelContext_51)->emitters_0[e_2], (&kernelContext_51)->emitters_0[e_2 + 1U], (&kernelContext_51)->emitters_0[e_2 + 2U]);
                    float3 b_2 = float3((&kernelContext_51)->emitters_0[e_2 + 3U], (&kernelContext_51)->emitters_0[e_2 + 4U], (&kernelContext_51)->emitters_0[e_2 + 5U]);
                    float3 c_6 = float3((&kernelContext_51)->emitters_0[e_2 + 6U], (&kernelContext_51)->emitters_0[e_2 + 7U], (&kernelContext_51)->emitters_0[e_2 + 8U]);
                    float area_0 = (&kernelContext_51)->emitters_0[e_2 + 12U];
                    float selPdf_1 = (&kernelContext_51)->emitters_0[e_2 + 13U];
                    float _S531 = Rng_next_0(&rng_3);

#line 402
                    float su_0 = sqrt(_S531);
                    float ub_0 = Rng_next_0(&rng_3);

                    float3 toL_1 = a_6 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - ub_0)))  + c_6 * float3((su_0 * ub_0))  - _S477.p_3;
                    float d2_3 = dot(toL_1, toL_1);
                    float dist_1 = sqrt(d2_3);
                    float3 wi_3 = toL_1 / float3(max(dist_1, 9.99999997475242708e-07f)) ;
                    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_6 - a_6)), wi_3));
                    float cosi_2 = dot(_S477.n_4, wi_3);
                    uint _S532 = e_2 + 15U;

#line 411
                    float sp_0 = areaSpreadFactor_0(cosl_0, (&kernelContext_51)->emitters_0[_S532]);

                    if(area_0 > 1.00000001335143196e-10f)
                    {

#line 413
                        _S493 = cosi_2 > 9.9999997473787516e-06f;

#line 413
                    }
                    else
                    {

#line 413
                        _S493 = false;

#line 413
                    }

#line 413
                    if(_S493)
                    {

#line 413
                        inVolume_1 = (dot(_S477.ng_3, wi_3)) > 0.0f;

#line 413
                    }
                    else
                    {

#line 413
                        inVolume_1 = false;

#line 413
                    }

#line 413
                    if(inVolume_1)
                    {

#line 413
                        track_0 = cosl_0 > 9.9999997473787516e-06f;

#line 413
                    }
                    else
                    {

#line 413
                        track_0 = false;

#line 413
                    }

#line 413
                    if(track_0)
                    {

#line 413
                        _S410 = sp_0 > 0.0f;

#line 413
                    }
                    else
                    {

#line 413
                        _S410 = false;

#line 413
                    }
                    if(_S410)
                    {

#line 414
                        uint _S533 = (as_type<uint>(((&kernelContext_51)->emitters_0[e_2 + 14U])));

#line 414
                        uint _S534 = recvMask_0(_S449.inst_0, &kernelContext_51);

#line 414
                        _S411 = (_S533 & _S534) != 0U;

#line 414
                    }
                    else
                    {

#line 414
                        _S411 = false;

#line 414
                    }

#line 413
                    if(_S411)
                    {

#line 413
                        bool _S535 = occluded_0(_S477.p_3, wi_3, dist_1 * 0.99900001287460327f, &kernelContext_51);



                        if(lightingOn_0)
                        {

#line 417
                            track_1 = _S444;

#line 417
                        }
                        else
                        {

#line 417
                            track_1 = false;

#line 417
                        }
                        bool _S536 = !_S535;

#line 418
                        bool _S537;

#line 418
                        if(_S536)
                        {

#line 418
                            _S537 = true;

#line 418
                        }
                        else
                        {

#line 418
                            _S537 = track_1;

#line 418
                        }

#line 418
                        if(_S537)
                        {

                            float directPdfW_3 = _S442 * selPdf_1 / area_0 * d2_3 / cosl_0;
                            float emissionPdfW_3 = _S421 * (selPdf_1 / area_0) * (0.5f * cosl_0 / 3.1415927410125732f);

                            float3 wiL_12 = float3(dot(wi_3, _S477.T_0), dot(wi_3, _S477.B_0), cosi_2);

#line 424
                            thread Surface_0 _S538 = _S489;

#line 424
                            float _S539 = reflectivePdf_0(&_S538, woL_6, wiL_12);

#line 424
                            thread VcmHitInfo_0 _S540 = _S477;

                            thread float3 revWoL_2;

#line 426
                            Surface_0 _S541 = vcmMakeSurface_0(&_S540, wi_3, &revWoL_2, &kernelContext_51);

#line 426
                            thread Surface_0 _S542 = _S541;

#line 426
                            float _S543 = reflectivePdf_0(&_S542, revWoL_2, woL_6);



                            float _S544 = max(directPdfW_3, 9.999999960041972e-13f);


                            float misWeight_2 = 1.0f / (vcmMis_0(_S539 / _S544) + 1.0f + vcmMis_0(emissionPdfW_3 * cosi_2 / max(directPdfW_3 * cosl_0, 9.999999960041972e-13f)) * (_S418 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S543)));

                            float3 le_4 = float3((&kernelContext_51)->emitters_0[e_2 + 9U], (&kernelContext_51)->emitters_0[e_2 + 10U], (&kernelContext_51)->emitters_0[e_2 + 11U]) * float3(sp_0) ;

#line 435
                            thread Surface_0 _S545 = _S489;

#line 435
                            Lobes_0 _S546 = evalLobes_0(&_S545, woL_6, wiL_12, &kernelContext_51);

#line 435
                            float3 _S547 = float3((misWeight_2 / _S544)) ;


                            float3 cd_2 = thr_4 * _S546.diffuse_0 * le_4 * _S547;
                            float3 cs_3 = thr_4 * _S546.specular_1 * le_4 * _S547;
                            if(_S536)
                            {

#line 440
                                float3 _S548 = clampIndirect_0(depth_3, cd_2 + cs_3, &kernelContext_51);


                                float3 radiance_9 = thr_6 + _S548;
                                if(lightingOn_0)
                                {

#line 444
                                    Parts_addLight_0(&parts_1, depth_3, cls_4, _S548, cd_2, cs_3, &kernelContext_51);

#line 444
                                }

#line 444
                                radiance_0 = radiance_9;

#line 440
                            }
                            else
                            {

#line 440
                                radiance_0 = thr_6;

#line 440
                            }

#line 447
                            if(track_1)
                            {
                                float3 _S549 = cd_2 + cs_3;

#line 449
                                float vv_0 = lum_0(_S549);
                                float visTotal_5 = misWeight_1 + vv_0;
                                if(_S535)
                                {

#line 451
                                    visTotal_1 = 0.0f;

#line 451
                                }
                                else
                                {

#line 451
                                    visTotal_1 = vv_0;

#line 451
                                }

#line 451
                                float visLit_6 = visLit_3 + visTotal_1;

#line 451
                                float3 _S550 = float3(cosi_2) ;
                                float3 _S551 = cd_2 / _S550;

#line 452
                                float3 _S552 = cs_3 / _S550;

#line 452
                                if(_S535)
                                {

#line 452
                                    visLit_1 = 0.0f;

#line 452
                                }
                                else
                                {

#line 452
                                    visLit_1 = 1.0f;

#line 452
                                }

#line 452
                                if(_S535)
                                {

#line 452
                                    emissionPdfW_1 = 0.0f;

#line 452
                                }
                                else
                                {

#line 452
                                    emissionPdfW_1 = cosi_2;

#line 452
                                }

#line 452
                                addSlot_0(pixel_3, 3U, _S551, _S552, wi_3, visLit_1, emissionPdfW_1, &kernelContext_51);
                                if(_S536)
                                {

#line 453
                                    addLightGroup_0(pixel_3, emitterLightGroup_0((&kernelContext_51)->emitters_0[_S532]), _S549, &kernelContext_51);

#line 453
                                }

#line 453
                                visTotal_1 = visTotal_5;

#line 453
                                visLit_1 = visLit_6;

#line 447
                            }
                            else
                            {

#line 447
                                visTotal_1 = misWeight_1;

#line 447
                                visLit_1 = visLit_3;

#line 447
                            }

#line 418
                        }
                        else
                        {

#line 418
                            radiance_0 = thr_6;

#line 418
                            visTotal_1 = misWeight_1;

#line 418
                            visLit_1 = visLit_3;

#line 418
                        }

#line 413
                    }
                    else
                    {

#line 413
                        radiance_0 = thr_6;

#line 413
                        visTotal_1 = misWeight_1;

#line 413
                        visLit_1 = visLit_3;

#line 413
                    }

#line 393
                }
                else
                {

#line 459
                    if(chooseEnv_0)
                    {


                        thread float pdfDir_2;
                        if(hasEnv_1)
                        {

                            float _S553 = Rng_next_0(&rng_3);

#line 467
                            float _S554 = Rng_next_0(&rng_3);

#line 467
                            float _S555 = Rng_next_0(&rng_3);

#line 467
                            float _S556 = Rng_next_0(&rng_3);

#line 466
                            thread float3 envLe_0;

#line 466
                            float3 _S557 = envSample_0(_S553, _S554, _S555, _S556, &pdfDir_2, &envLe_0, &kernelContext_51);

                            float3 _S558 = envLe_0 + sky_1;

#line 468
                            volSigmaA_1 = _S557;

#line 468
                            volTint_1 = _S558;

#line 464
                        }
                        else
                        {

#line 472
                            float _S559 = Rng_next_0(&rng_3);

#line 472
                            float cosT_1 = 1.0f - 2.0f * _S559;
                            float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
                            float _S560 = Rng_next_0(&rng_3);

#line 474
                            float phi_5 = 6.2831854820251465f * _S560;
                            float3 _S561 = float3(sinT_0 * cos(phi_5), cosT_1, sinT_0 * sin(phi_5));

                            pdfDir_2 = 0.07957746833562851f;

#line 477
                            volSigmaA_1 = _S561;

#line 477
                            volTint_1 = sky_1;

#line 464
                        }

#line 479
                        float cosi_3 = dot(_S477.n_4, volSigmaA_1);
                        if(pdfDir_2 > 9.999999960041972e-13f)
                        {

#line 480
                            _S493 = cosi_3 > 9.9999997473787516e-06f;

#line 480
                        }
                        else
                        {

#line 480
                            _S493 = false;

#line 480
                        }

#line 480
                        if(_S493)
                        {

#line 480
                            inVolume_1 = (dot(_S477.ng_3, volSigmaA_1)) > 0.0f;

#line 480
                        }
                        else
                        {

#line 480
                            inVolume_1 = false;

#line 480
                        }

#line 480
                        if(inVolume_1)
                        {

#line 480
                            bool _S562 = occluded_0(_S477.p_3, volSigmaA_1, 1.00000001504746622e+30f, &kernelContext_51);


                            if(lightingOn_0)
                            {

#line 483
                                track_0 = _S444;

#line 483
                            }
                            else
                            {

#line 483
                                track_0 = false;

#line 483
                            }
                            bool _S563 = !_S562;

#line 484
                            if(_S563)
                            {

#line 484
                                _S410 = true;

#line 484
                            }
                            else
                            {

#line 484
                                _S410 = track_0;

#line 484
                            }

#line 484
                            if(_S410)
                            {
                                float directPdfW_4 = pEnvNee_1 * pdfDir_2;

                                float emissionPdfW_4 = _S422 * pdfDir_2 * (1.0f / (3.1415927410125732f * _S427 * _S427));

                                float3 wiL_13 = float3(dot(volSigmaA_1, _S477.T_0), dot(volSigmaA_1, _S477.B_0), cosi_3);

#line 490
                                thread Surface_0 _S564 = _S489;

#line 490
                                float _S565 = reflectivePdf_0(&_S564, woL_6, wiL_13);

#line 490
                                thread VcmHitInfo_0 _S566 = _S477;

                                thread float3 revWoL_3;

#line 492
                                Surface_0 _S567 = vcmMakeSurface_0(&_S566, volSigmaA_1, &revWoL_3, &kernelContext_51);

#line 492
                                thread Surface_0 _S568 = _S567;

#line 492
                                float _S569 = reflectivePdf_0(&_S568, revWoL_3, woL_6);



                                float _S570 = max(directPdfW_4, 9.999999960041972e-13f);



                                float misWeight_3 = 1.0f / (vcmMis_0(_S565 / _S570) + 1.0f + vcmMis_0(emissionPdfW_4 * cosi_3 / _S570) * (_S418 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S569)));

#line 500
                                thread Surface_0 _S571 = _S489;

#line 500
                                Lobes_0 _S572 = evalLobes_0(&_S571, woL_6, wiL_13, &kernelContext_51);

#line 500
                                float3 _S573 = float3((misWeight_3 / _S570)) ;



                                float3 cd_3 = thr_4 * _S572.diffuse_0 * volTint_1 * _S573;
                                float3 cs_4 = thr_4 * _S572.specular_1 * volTint_1 * _S573;
                                if(_S563)
                                {

#line 506
                                    float3 _S574 = clampIndirect_0(depth_3, cd_3 + cs_4, &kernelContext_51);


                                    float3 radiance_10 = thr_6 + _S574;
                                    if(lightingOn_0)
                                    {

#line 510
                                        Parts_addLight_0(&parts_1, depth_3, cls_4, _S574, cd_3, cs_4, &kernelContext_51);

#line 510
                                    }

#line 510
                                    radiance_0 = radiance_10;

#line 506
                                }
                                else
                                {

#line 506
                                    radiance_0 = thr_6;

#line 506
                                }

#line 513
                                if(track_0)
                                {
                                    float3 _S575 = cd_3 + cs_4;

#line 515
                                    float vv_1 = lum_0(_S575);
                                    float visTotal_6 = misWeight_1 + vv_1;
                                    if(_S562)
                                    {

#line 517
                                        visTotal_1 = 0.0f;

#line 517
                                    }
                                    else
                                    {

#line 517
                                        visTotal_1 = vv_1;

#line 517
                                    }

#line 517
                                    float visLit_7 = visLit_3 + visTotal_1;
                                    if((&kernelContext_51)->params_0[int(41)] == 0U)
                                    {

#line 518
                                        float3 _S576 = float3(cosi_3) ;
                                        float3 _S577 = cd_3 / _S576;

#line 519
                                        float3 _S578 = cs_4 / _S576;

#line 519
                                        if(_S562)
                                        {

#line 519
                                            visLit_1 = 0.0f;

#line 519
                                        }
                                        else
                                        {

#line 519
                                            visLit_1 = 1.0f;

#line 519
                                        }

#line 519
                                        if(_S562)
                                        {

#line 519
                                            emissionPdfW_1 = 0.0f;

#line 519
                                        }
                                        else
                                        {

#line 519
                                            emissionPdfW_1 = cosi_3;

#line 519
                                        }

#line 519
                                        addSlot_0(pixel_3, 3U, _S577, _S578, volSigmaA_1, visLit_1, emissionPdfW_1, &kernelContext_51);

#line 518
                                    }

                                    if(_S563)
                                    {

#line 520
                                        addLightGroup_0(pixel_3, (&kernelContext_51)->params_0[int(110)] & 7U, _S575, &kernelContext_51);

#line 520
                                    }

#line 520
                                    visTotal_1 = visTotal_6;

#line 520
                                    visLit_1 = visLit_7;

#line 513
                                }
                                else
                                {

#line 513
                                    visTotal_1 = misWeight_1;

#line 513
                                    visLit_1 = visLit_3;

#line 513
                                }

#line 484
                            }
                            else
                            {

#line 484
                                radiance_0 = thr_6;

#line 484
                                visTotal_1 = misWeight_1;

#line 484
                                visLit_1 = visLit_3;

#line 484
                            }

#line 480
                        }
                        else
                        {

#line 480
                            radiance_0 = thr_6;

#line 480
                            visTotal_1 = misWeight_1;

#line 480
                            visLit_1 = visLit_3;

#line 480
                        }

#line 459
                    }
                    else
                    {

#line 459
                        radiance_0 = thr_6;

#line 459
                        visTotal_1 = misWeight_1;

#line 459
                        visLit_1 = visLit_3;

#line 459
                    }

#line 393
                }

#line 390
            }
            else
            {

#line 390
                radiance_0 = thr_6;

#line 390
                visTotal_1 = misWeight_1;

#line 390
                visLit_1 = visLit_3;

#line 390
            }

#line 531
            if(_S428)
            {

#line 531
                chooseEnv_0 = pairedPath_0 > 0U;

#line 531
            }
            else
            {

#line 531
                chooseEnv_0 = false;

#line 531
            }

#line 531
            if(chooseEnv_0)
            {

#line 531
                si_0 = 0U;

#line 531
                volSigmaA_1 = radiance_0;

                for(;;)
                {

#line 533
                    if(si_0 < pairedPath_0)
                    {
                    }
                    else
                    {

#line 533
                        break;
                    }

#line 533
                    VcmLightVertex_0 _S579 = vcmLoadLightVertex_0(_S437 + si_0, &kernelContext_51);


                    if(((_S579.flags_0) & 2U) != 0U)
                    {

#line 537
                        si_0 = si_0 + 1U;

#line 533
                        continue;
                    }



                    if((_S579.pathLen_1 + _S443 - 1U) > _S414)
                    {

#line 539
                        break;
                    }
                    float3 toLight_0 = _S579.pos_0 - _S477.p_3;
                    float d2_4 = dot(toLight_0, toLight_0);
                    if(d2_4 < 9.99999993922529029e-09f)
                    {

#line 544
                        si_0 = si_0 + 1U;

#line 533
                        continue;
                    }

#line 545
                    float dist_2 = sqrt(d2_4);
                    float3 wi_4 = toLight_0 / float3(dist_2) ;
                    float3 wiLightToCam_0 = - wi_4;

                    float cosCam_0 = dot(_S477.n_4, wi_4);
                    float cosCamGeo_0 = dot(_S477.ng_3, wi_4);
                    float cosLight_0 = dot(_S579.ns_0, wiLightToCam_0);
                    float cosLightGeo_0 = dot(_S579.ng_0, wiLightToCam_0);
                    if(cosCam_0 <= 9.9999997473787516e-06f)
                    {

#line 553
                        hasSpecularCam_1 = true;

#line 553
                    }
                    else
                    {

#line 553
                        hasSpecularCam_1 = cosCamGeo_0 <= 9.9999997473787516e-06f;

#line 553
                    }

#line 553
                    if(hasSpecularCam_1)
                    {

#line 553
                        _S493 = true;

#line 553
                    }
                    else
                    {

#line 553
                        _S493 = cosLight_0 <= 9.9999997473787516e-06f;

#line 553
                    }

#line 553
                    if(_S493)
                    {

#line 553
                        inVolume_1 = true;

#line 553
                    }
                    else
                    {

#line 553
                        inVolume_1 = cosLightGeo_0 <= 9.9999997473787516e-06f;

#line 553
                    }

#line 553
                    if(inVolume_1)
                    {

#line 554
                        si_0 = si_0 + 1U;

#line 533
                        continue;
                    }

#line 557
                    float3 wiCamL_0 = float3(dot(wi_4, _S477.T_0), dot(wi_4, _S477.B_0), cosCam_0);

#line 557
                    thread Surface_0 _S580 = _S489;

#line 557
                    float3 _S581 = evalReflective_0(&_S580, woL_6, wiCamL_0, &kernelContext_51);

                    if((_S581.x + _S581.y + _S581.z) <= 0.0f)
                    {

#line 560
                        si_0 = si_0 + 1U;

#line 533
                        continue;
                    }

#line 533
                    thread VcmLightVertex_0 _S582 = _S579;

#line 563
                    thread float3 lT_0;

#line 563
                    thread float3 lB_0;

#line 563
                    thread float3 lWoCamL_0;

#line 563
                    Surface_0 _S583 = vcmMakeLightVertSurface_0(&_S582, wiLightToCam_0, &lT_0, &lB_0, &lWoCamL_0, &kernelContext_51);

                    float3 lWiLightL_0 = float3(dot(_S579.wo_0, lT_0), dot(_S579.wo_0, lB_0), max(dot(_S579.wo_0, _S579.ns_0), 9.9999997473787516e-06f));

#line 565
                    thread Surface_0 _S584 = _S583;

#line 565
                    float3 _S585 = evalReflective_0(&_S584, lWoCamL_0, lWiLightL_0, &kernelContext_51);

                    if((_S585.x + _S585.y + _S585.z) <= 0.0f)
                    {

#line 568
                        si_0 = si_0 + 1U;

#line 533
                        continue;
                    }

#line 533
                    bool _S586 = occluded_0(_S477.p_3, wi_4, dist_2 * 0.99900001287460327f, &kernelContext_51);

#line 570
                    if(_S586)
                    {

#line 571
                        si_0 = si_0 + 1U;

#line 533
                        continue;
                    }

#line 533
                    thread Surface_0 _S587 = _S489;

#line 533
                    float _S588 = reflectivePdf_0(&_S587, woL_6, wiCamL_0);

#line 533
                    thread VcmHitInfo_0 _S589 = _S477;

#line 575
                    thread float3 camRevWoL_0;

#line 575
                    Surface_0 _S590 = vcmMakeSurface_0(&_S589, wi_4, &camRevWoL_0, &kernelContext_51);

#line 575
                    thread Surface_0 _S591 = _S590;

#line 575
                    float _S592 = reflectivePdf_0(&_S591, camRevWoL_0, woL_6);

#line 575
                    thread Surface_0 _S593 = _S583;

#line 575
                    float _S594 = reflectivePdf_0(&_S593, lWoCamL_0, lWiLightL_0);

#line 575
                    thread VcmLightVertex_0 _S595 = _S579;

#line 581
                    thread float3 lT2_0;

#line 581
                    thread float3 lB2_0;

#line 581
                    thread float3 lWoLightL_0;

#line 581
                    Surface_0 _S596 = vcmMakeLightVertSurface_0(&_S595, _S579.wo_0, &lT2_0, &lB2_0, &lWoLightL_0, &kernelContext_51);

                    float3 lWiCamL_0 = float3(dot(wiLightToCam_0, lT2_0), dot(wiLightToCam_0, lB2_0), cosLight_0);

#line 583
                    thread Surface_0 _S597 = _S596;

#line 583
                    float _S598 = reflectivePdf_0(&_S597, lWoLightL_0, lWiCamL_0);


                    float camDirPdfA_0 = _S588 * cosLight_0 / d2_4;
                    float lightDirPdfA_0 = _S598 * cosCam_0 / d2_4;

                    if(((_S579.flags_0) & 1U) != 0U)
                    {

#line 589
                        float _S599 = vpf_0(25U, &kernelContext_51);

#line 589
                        emissionPdfW_1 = _S599;

#line 589
                    }
                    else
                    {

#line 589
                        emissionPdfW_1 = _S418;

#line 589
                    }

#line 594
                    float misWeight_4 = 1.0f / (vcmMis_0(camDirPdfA_0) * (emissionPdfW_1 + _S579.dVCM_0 + _S579.dVC_0 * vcmMis_0(_S594)) + 1.0f + vcmMis_0(lightDirPdfA_0) * (_S418 + (&mis_0)->dVCM_1 + (&mis_0)->dVC_1 * vcmMis_0(_S592)));



                    float geom_0 = cosLightGeo_0 / max(abs(dot(_S579.wo_0, _S579.ng_0)) * d2_4, 9.99999993922529029e-09f);

                    if((_S579.lambdaHero_0) > 0.0f)
                    {

#line 600
                        volTint_1 = thr_4 * spectralCmfRgb_0(_S579.lambdaHero_0) * float3((_S579.thr_1.x * spectralUpsample_0(_S581, _S579.lambdaHero_0) * spectralUpsample_0(_S585, _S579.lambdaHero_0) * geom_0 * misWeight_4)) ;

#line 600
                    }
                    else
                    {

#line 600
                        volTint_1 = thr_4 * _S579.thr_1.xyz * _S581 * _S585 * float3((geom_0 * misWeight_4)) ;

#line 600
                    }

#line 600
                    float3 _S600 = clampIndirect_0(_S487, volTint_1, &kernelContext_51);

#line 611
                    float3 radiance_11 = volSigmaA_1 + _S600;
                    if(lightingOn_0)
                    {

#line 612
                        uint _S601;
                        if(_S444)
                        {

#line 613
                            _S601 = 0U;

#line 613
                        }
                        else
                        {

#line 613
                            _S601 = cls_4;

#line 613
                        }

#line 613
                        Parts_file_0(&parts_1, _S487, _S601, _S600);

#line 612
                    }

#line 612
                    vcmRecordGuideFeedback_0(_S579.guideKey_0, max(volTint_1, _S434), &kernelContext_51);

#line 612
                    volSigmaA_1 = radiance_11;

#line 533
                    si_0 = si_0 + 1U;

#line 533
                }

#line 531
            }
            else
            {

#line 531
                volSigmaA_1 = radiance_0;

#line 531
            }

#line 622
            if(_S429)
            {

#line 622
                hasSpecularCam_1 = _S417 > 9.99999993922529029e-09f;

#line 622
            }
            else
            {

#line 622
                hasSpecularCam_1 = false;

#line 622
            }

#line 622
            if(hasSpecularCam_1)
            {
                float _S602 = _S415 * _S415;
                float _S603 = _S416 * _S416;

                int3 _S604 = int3(floor(_S477.p_3 * float3(_S424)  - float3(0.5f) ));

#line 627
                dz_0 = int(0);

#line 627
                volTint_1 = _S434;

#line 627
                vmDirect_0 = _S434;

#line 627
                float3 vmIndirect_0 = _S434;

#line 632
                for(;;)
                {

#line 632
                    if(dz_0 <= int(1))
                    {
                    }
                    else
                    {

#line 632
                        break;
                    }

#line 632
                    dy_0 = int(0);
                    for(;;)
                    {

#line 633
                        if(dy_0 <= int(1))
                        {
                        }
                        else
                        {

#line 633
                            break;
                        }

#line 633
                        dx_0 = int(0);

#line 633
                        float3 vmSum_0 = volTint_1;

#line 633
                        float3 vmDirect_1 = vmDirect_0;

#line 633
                        float3 vmIndirect_1 = vmIndirect_0;
                        for(;;)
                        {

#line 634
                            if(dx_0 <= int(1))
                            {
                            }
                            else
                            {

#line 634
                                break;
                            }

                            uint _S605 = 262144U + vcmCellHash_0(_S604 + int3(dx_0, dy_0, dz_0));
                            uint _S606 = *((&kernelContext_51)->vcmGridCounts_0+(_S605 + 1U));

#line 638
                            si_0 = *((&kernelContext_51)->vcmGridCounts_0+_S605);

#line 638
                            float3 vmSum_1 = vmSum_0;

#line 638
                            float3 vmDirect_2 = vmDirect_1;

#line 638
                            float3 vmIndirect_2 = vmIndirect_1;
                            for(;;)
                            {

#line 639
                                if(si_0 < _S606)
                                {
                                }
                                else
                                {

#line 639
                                    break;
                                }

#line 639
                                VcmLightVertex_0 _S607 = vcmLoadLightVertex_0(*((&kernelContext_51)->vcmGridSorted_0+si_0), &kernelContext_51);

#line 639
                                float3 vmDirect_3;

#line 639
                                float3 vmIndirect_3;



                                if(((_S607.flags_0) & 2U) != 0U)
                                {

#line 643
                                    vmDirect_3 = vmDirect_2;

#line 643
                                    vmIndirect_3 = vmIndirect_2;
                                    si_0 = si_0 + 1U;

#line 644
                                    vmDirect_2 = vmDirect_3;

#line 644
                                    vmIndirect_2 = vmIndirect_3;

#line 639
                                    continue;
                                }

#line 646
                                if((_S607.pathLen_1 + _S443 - 2U) > _S414)
                                {

#line 646
                                    vmDirect_3 = vmDirect_2;

#line 646
                                    vmIndirect_3 = vmIndirect_2;
                                    si_0 = si_0 + 1U;

#line 647
                                    vmDirect_2 = vmDirect_3;

#line 647
                                    vmIndirect_2 = vmIndirect_3;

#line 639
                                    continue;
                                }

#line 649
                                bool isCaustic_0 = ((_S607.flags_0) & 1U) != 0U;
                                if(isCaustic_0)
                                {

#line 650
                                    emissionPdfW_1 = _S603;

#line 650
                                }
                                else
                                {

#line 650
                                    emissionPdfW_1 = _S602;

#line 650
                                }
                                float3 diff_1 = _S477.p_3 - _S607.pos_0;
                                float dist2_0 = dot(diff_1, diff_1);
                                if(dist2_0 >= emissionPdfW_1)
                                {

#line 653
                                    vmDirect_3 = vmDirect_2;

#line 653
                                    vmIndirect_3 = vmIndirect_2;
                                    si_0 = si_0 + 1U;

#line 654
                                    vmDirect_2 = vmDirect_3;

#line 654
                                    vmIndirect_2 = vmIndirect_3;

#line 639
                                    continue;
                                }

#line 655
                                if((dot(_S477.ng_3, _S607.ng_0)) < 0.5f)
                                {

#line 655
                                    vmDirect_3 = vmDirect_2;

#line 655
                                    vmIndirect_3 = vmIndirect_2;
                                    si_0 = si_0 + 1U;

#line 656
                                    vmDirect_2 = vmDirect_3;

#line 656
                                    vmIndirect_2 = vmIndirect_3;

#line 639
                                    continue;
                                }

#line 658
                                float cosLight_1 = dot(_S477.n_4, _S607.wo_0);
                                float cosLightGeo_1 = dot(_S477.ng_3, _S607.wo_0);
                                if(cosLight_1 <= 9.9999997473787516e-06f)
                                {

#line 660
                                    _S493 = true;

#line 660
                                }
                                else
                                {

#line 660
                                    _S493 = cosLightGeo_1 <= 9.9999997473787516e-06f;

#line 660
                                }

#line 660
                                if(_S493)
                                {

#line 660
                                    vmDirect_3 = vmDirect_2;

#line 660
                                    vmIndirect_3 = vmIndirect_2;
                                    si_0 = si_0 + 1U;

#line 661
                                    vmDirect_2 = vmDirect_3;

#line 661
                                    vmIndirect_2 = vmIndirect_3;

#line 639
                                    continue;
                                }

#line 663
                                float3 wiL_14 = float3(dot(_S607.wo_0, _S477.T_0), dot(_S607.wo_0, _S477.B_0), cosLight_1);

#line 663
                                thread Surface_0 _S608 = _S489;

#line 663
                                float3 _S609 = evalReflective_0(&_S608, woL_6, wiL_14, &kernelContext_51);

                                if((_S609.x + _S609.y + _S609.z) <= 0.0f)
                                {

#line 665
                                    vmDirect_3 = vmDirect_2;

#line 665
                                    vmIndirect_3 = vmIndirect_2;
                                    si_0 = si_0 + 1U;

#line 666
                                    vmDirect_2 = vmDirect_3;

#line 666
                                    vmIndirect_2 = vmIndirect_3;

#line 639
                                    continue;
                                }

#line 639
                                thread Surface_0 _S610 = _S489;

#line 639
                                float _S611 = reflectivePdf_0(&_S610, woL_6, wiL_14);

#line 639
                                thread VcmHitInfo_0 _S612 = _S477;

#line 669
                                thread float3 revWoL_4;

#line 669
                                Surface_0 _S613 = vcmMakeSurface_0(&_S612, _S607.wo_0, &revWoL_4, &kernelContext_51);

#line 669
                                thread Surface_0 _S614 = _S613;

#line 669
                                float _S615 = reflectivePdf_0(&_S614, revWoL_4, woL_6);



                                if(isCaustic_0)
                                {

#line 673
                                    directPdfW_1 = _S426;

#line 673
                                }
                                else
                                {

#line 673
                                    directPdfW_1 = _S419;

#line 673
                                }
                                if(isCaustic_0)
                                {

#line 674
                                    misWeight_0 = _S425;

#line 674
                                }
                                else
                                {

#line 674
                                    misWeight_0 = _S417;

#line 674
                                }


                                float misWeight_5 = 1.0f / (_S607.dVCM_0 * directPdfW_1 + _S607.dVM_0 * vcmMis_0(_S611) + 1.0f + ((&mis_0)->dVCM_1 * directPdfW_1 + (&mis_0)->dVM_1 * vcmMis_0(_S615)));


                                float kernelNorm_0 = 2.0f * (1.0f - dist2_0 / emissionPdfW_1) / max(misWeight_0, 9.99999993922529029e-09f);

#line 680
                                float3 contrib_1;

                                if((_S607.lambdaHero_0) > 0.0f)
                                {

#line 682
                                    contrib_1 = spectralCmfRgb_0(_S607.lambdaHero_0) * float3((_S607.thr_1.x * (spectralUpsample_0(_S609, _S607.lambdaHero_0) / cosLightGeo_1) * (kernelNorm_0 * misWeight_5))) ;

#line 682
                                }
                                else
                                {

#line 682
                                    contrib_1 = _S607.thr_1.xyz * (_S609 / float3(cosLightGeo_1) ) * float3((kernelNorm_0 * misWeight_5)) ;

#line 682
                                }

#line 692
                                float3 vmSum_2 = vmSum_1 + contrib_1;
                                if(lightingOn_0)
                                {

#line 693
                                    inVolume_1 = _S444;

#line 693
                                }
                                else
                                {

#line 693
                                    inVolume_1 = false;

#line 693
                                }

#line 693
                                if(inVolume_1)
                                {
                                    if((_S607.pathLen_1) == 2U)
                                    {

#line 695
                                        track_0 = !isCaustic_0;

#line 695
                                    }
                                    else
                                    {

#line 695
                                        track_0 = false;

#line 695
                                    }

#line 695
                                    if(track_0)
                                    {

#line 695
                                        vmDirect_3 = vmDirect_2 + contrib_1;

#line 695
                                        vmIndirect_3 = vmIndirect_2;

#line 695
                                    }
                                    else
                                    {
                                        float3 vmIndirect_4 = vmIndirect_2 + contrib_1;

#line 698
                                        vmDirect_3 = vmDirect_2;

#line 698
                                        vmIndirect_3 = vmIndirect_4;

#line 695
                                    }

#line 693
                                }
                                else
                                {

#line 693
                                    vmDirect_3 = vmDirect_2;

#line 693
                                    vmIndirect_3 = vmIndirect_2;

#line 693
                                }

#line 693
                                vcmRecordGuideFeedback_0(_S607.guideKey_0, max(thr_4 * contrib_1, _S434), &kernelContext_51);

#line 693
                                vmSum_1 = vmSum_2;

#line 639
                                si_0 = si_0 + 1U;

#line 639
                                vmDirect_2 = vmDirect_3;

#line 639
                                vmIndirect_2 = vmIndirect_3;

#line 639
                            }

#line 634
                            dx_0 = dx_0 + int(1);

#line 634
                            vmSum_0 = vmSum_1;

#line 634
                            vmDirect_1 = vmDirect_2;

#line 634
                            vmIndirect_1 = vmIndirect_2;

#line 634
                        }

#line 633
                        dy_0 = dy_0 + int(1);

#line 633
                        volTint_1 = vmSum_0;

#line 633
                        vmDirect_0 = vmDirect_1;

#line 633
                        vmIndirect_0 = vmIndirect_1;

#line 633
                    }

#line 632
                    dz_0 = dz_0 + int(1);

#line 632
                }

#line 632
                float3 _S616 = clampIndirect_0(_S487, thr_4 * volTint_1, &kernelContext_51);

#line 704
                float3 radiance_12 = volSigmaA_1 + _S616;
                if(lightingOn_0)
                {
                    if(_S444)
                    {
                        (&parts_1)->directDiffuse_0 = (&parts_1)->directDiffuse_0 + thr_4 * vmDirect_0;

#line 709
                        float3 _S617 = clampIndirect_0(1U, thr_4 * vmIndirect_0, &kernelContext_51);
                        (&parts_1)->indirectDiffuse_0 = (&parts_1)->indirectDiffuse_0 + _S617;

#line 707
                    }
                    else
                    {

#line 714
                        Parts_file_0(&parts_1, _S487, cls_4, _S616);

#line 707
                    }

#line 705
                }

#line 705
                volTint_1 = radiance_12;

#line 622
            }
            else
            {

#line 622
                volTint_1 = volSigmaA_1;

#line 622
            }

#line 622
            radiance_0 = volTint_1;

#line 265
        }
        else
        {

#line 265
            radiance_0 = radiance_5;

#line 265
            visTotal_1 = visTotal_2;

#line 265
            visLit_1 = visLit_2;

#line 265
        }

#line 265
        thread VcmHitInfo_0 _S618 = _S477;

#line 265
        VcmBsdfSample_0 _S619 = vcmSampleBsdf_0(&_S618, wo_4, false, &rng_3, &kernelContext_51);

#line 724
        if(!_S619.ok_0)
        {

#line 725
            break;
        }
        if(_S444)
        {

#line 727
            cls_5 = _S619.lobeCls_0;

#line 727
        }
        else
        {

#line 727
            cls_5 = cls_4;

#line 727
        }


        float3 thr_7 = thr_4 * _S619.weight_0;
        if(any(isnan(thr_7)))
        {

#line 731
            _S492 = true;

#line 731
        }
        else
        {

#line 731
            _S492 = any(isinf(thr_7));

#line 731
        }

#line 731
        if(_S492)
        {

#line 731
            chooseEnv_0 = true;

#line 731
        }
        else
        {

#line 731
            chooseEnv_0 = (thr_7.x + thr_7.y + thr_7.z) <= 0.0f;

#line 731
        }

#line 731
        if(chooseEnv_0)
        {

#line 732
            break;
        }
        if(_S619.isDelta_0)
        {

            (&mis_0)->dVCM_1 = 0.0f;
            float cMis_0 = vcmMis_0(_S619.cosOut_1);
            (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * cMis_0;
            (&mis_0)->dVM_1 = (&mis_0)->dVM_1 * cMis_0;

#line 740
            hasSpecularCam_1 = true;

#line 734
        }
        else
        {

#line 744
            float invPdf_0 = 1.0f / max(_S619.pdfFwd_0, 9.99999997475242708e-07f);
            float factor_0 = vcmMis_0(_S619.cosOut_1 * invPdf_0);
            float revMis_0 = vcmMis_0(_S619.pdfRev_0);
            (&mis_0)->dVC_1 = factor_0 * ((&mis_0)->dVC_1 * revMis_0 + (&mis_0)->dVCM_1 + _S418);
            (&mis_0)->dVM_1 = factor_0 * ((&mis_0)->dVM_1 * revMis_0 + (&mis_0)->dVCM_1 * _S419 + 1.0f);
            (&mis_0)->dVCM_1 = vcmMis_0(invPdf_0);

#line 749
            hasSpecularCam_1 = hasSpecularCam_0;

#line 734
        }

#line 753
        if(depth_3 >= ((&kernelContext_51)->params_0)[int(82)])
        {
            float _S620 = max(thr_7.x, max(thr_7.y, thr_7.z));
            if(_S619.isDelta_0)
            {

#line 756
                _S493 = true;

#line 756
            }
            else
            {

#line 756
                _S493 = hasSpecularCam_1;

#line 756
            }
            if(_S493)
            {

#line 757
                misWeight_1 = clamp(_S620, 0.85000002384185791f, 0.98000001907348633f);

#line 757
            }
            else
            {

#line 757
                misWeight_1 = clamp(_S620, 0.10000000149011612f, 0.94999998807907104f);

#line 757
            }

            float _S621 = Rng_next_0(&rng_3);

#line 759
            if(_S621 > misWeight_1)
            {

#line 760
                break;
            }

#line 760
            thr_6 = thr_7 / float3(misWeight_1) ;

#line 753
        }
        else
        {

#line 753
            thr_6 = thr_7;

#line 753
        }

#line 765
        if(_S619.refracted_0)
        {
            if(_S477.outside_0)
            {

#line 767
                _S493 = (_S477.volDensity_0) > 0.0f;

#line 767
            }
            else
            {

#line 767
                _S493 = false;

#line 767
            }

#line 767
            if(_S493)
            {



                float3 _S622 = vcmBeerLambertSigmaA_0(_S477.volAbs_0, _S477.volDensity_0);

#line 772
                inVolume_1 = true;

#line 772
                misWeight_1 = _S477.volDensity_0;

#line 772
                volSigmaA_1 = _S622;

#line 772
                volTint_1 = _S477.volAbs_0;

#line 767
            }
            else
            {

#line 774
                if(!_S477.outside_0)
                {

#line 774
                    inVolume_1 = false;

#line 774
                    misWeight_1 = 0.0f;

#line 774
                    volSigmaA_1 = _S434;

#line 774
                }
                else
                {

#line 774
                    inVolume_1 = inVolume_0;

#line 774
                    misWeight_1 = volDensity_2;

#line 774
                    volSigmaA_1 = volSigmaA_0;

#line 774
                }

#line 774
                volTint_1 = volTint_0;

#line 767
            }

#line 765
        }
        else
        {

#line 765
            inVolume_1 = inVolume_0;

#line 765
            misWeight_1 = volDensity_2;

#line 765
            volSigmaA_1 = volSigmaA_0;

#line 765
            volTint_1 = volTint_0;

#line 765
        }

#line 782
        uint _S623 = _S449.inst_0 + 1U;

        if(_S619.refracted_0)
        {

#line 784
            vmDirect_0 = offsetRayT_0(_S477.hit_1, - _S477.ng_3, _S477.hitT_0);

#line 784
        }
        else
        {

#line 784
            vmDirect_0 = _S477.p_3;

#line 784
        }

#line 784
        org_5 = vmDirect_0;

#line 784
        dir_8 = _S619.wiWorld_0;

#line 784
        cls_4 = cls_5;

#line 784
        heroLam_0 = heroLam_1;

#line 784
        prevInst_1 = _S623;

#line 784
        hasSpecularCam_0 = hasSpecularCam_1;

#line 784
        thr_3 = thr_6;

#line 784
        pathLen_3 = pathLen_5;

#line 79
        uint _S456 = depth_3 + 1U;

#line 79
        inVolume_0 = inVolume_1;

#line 79
        volDensity_2 = misWeight_1;

#line 79
        volSigmaA_0 = volSigmaA_1;

#line 79
        volTint_0 = volTint_1;

#line 79
        depth_3 = _S456;

#line 79
        thr_2 = thr_3;

#line 79
        radiance_1 = radiance_0;

#line 79
        visTotal_2 = visTotal_1;

#line 79
        visLit_2 = visLit_1;

#line 79
    }

#line 787
    if(any(isnan(radiance_0)))
    {

#line 787
        hasBg_0 = true;

#line 787
    }
    else
    {

#line 787
        hasBg_0 = any(isinf(radiance_0));

#line 787
    }

#line 787
    if(hasBg_0)
    {

        if(lightingOn_0)
        {

#line 790
            (&parts_1)->total_0 = _S434;

#line 790
            (&parts_1)->directDiffuse_0 = _S434;

#line 790
            (&parts_1)->indirectDiffuse_0 = _S434;

#line 790
            (&parts_1)->specular_0 = _S434;

#line 790
            (&parts_1)->transmission_0 = _S434;

#line 790
            (&parts_1)->emission_0 = _S434;

#line 790
            visLit_1 = 0.0f;

#line 790
            visTotal_1 = 0.0f;

#line 790
        }

#line 790
        radiance_0 = _S434;

#line 787
    }

#line 798
    uint o_7 = 3U * pixel_3;
    float device* _S624 = (&kernelContext_51)->accum_0+o_7;

#line 799
    *_S624 = *_S624 + radiance_0.x;
    float device* _S625 = (&kernelContext_51)->accum_0+(o_7 + 1U);

#line 800
    *_S625 = *_S625 + radiance_0.y;
    float device* _S626 = (&kernelContext_51)->accum_0+(o_7 + 2U);

#line 801
    *_S626 = *_S626 + radiance_0.z;

    if(lightingOn_0)
    {
        uint lo_0 = 89U * pixel_3;
        if(any(((&parts_1)->directDiffuse_0) != _S434))
        {
            float device* _S627 = (&kernelContext_51)->lighting_0+lo_0;

#line 808
            *_S627 = *_S627 + (&parts_1)->directDiffuse_0.x;
            float device* _S628 = (&kernelContext_51)->lighting_0+(lo_0 + 1U);

#line 809
            *_S628 = *_S628 + (&parts_1)->directDiffuse_0.y;
            float device* _S629 = (&kernelContext_51)->lighting_0+(lo_0 + 2U);

#line 810
            *_S629 = *_S629 + (&parts_1)->directDiffuse_0.z;

#line 806
        }

#line 812
        if(any(((&parts_1)->indirectDiffuse_0) != _S434))
        {
            float device* _S630 = (&kernelContext_51)->lighting_0+(lo_0 + 3U);

#line 814
            *_S630 = *_S630 + (&parts_1)->indirectDiffuse_0.x;
            float device* _S631 = (&kernelContext_51)->lighting_0+(lo_0 + 4U);

#line 815
            *_S631 = *_S631 + (&parts_1)->indirectDiffuse_0.y;
            float device* _S632 = (&kernelContext_51)->lighting_0+(lo_0 + 5U);

#line 816
            *_S632 = *_S632 + (&parts_1)->indirectDiffuse_0.z;

#line 812
        }

#line 818
        if(any(((&parts_1)->specular_0) != _S434))
        {
            float device* _S633 = (&kernelContext_51)->lighting_0+(lo_0 + 6U);

#line 820
            *_S633 = *_S633 + (&parts_1)->specular_0.x;
            float device* _S634 = (&kernelContext_51)->lighting_0+(lo_0 + 7U);

#line 821
            *_S634 = *_S634 + (&parts_1)->specular_0.y;
            float device* _S635 = (&kernelContext_51)->lighting_0+(lo_0 + 8U);

#line 822
            *_S635 = *_S635 + (&parts_1)->specular_0.z;

#line 818
        }

#line 824
        if(any(((&parts_1)->transmission_0) != _S434))
        {
            float device* _S636 = (&kernelContext_51)->lighting_0+(lo_0 + 9U);

#line 826
            *_S636 = *_S636 + (&parts_1)->transmission_0.x;
            float device* _S637 = (&kernelContext_51)->lighting_0+(lo_0 + 10U);

#line 827
            *_S637 = *_S637 + (&parts_1)->transmission_0.y;
            float device* _S638 = (&kernelContext_51)->lighting_0+(lo_0 + 11U);

#line 828
            *_S638 = *_S638 + (&parts_1)->transmission_0.z;

#line 824
        }

#line 830
        if(any(((&parts_1)->emission_0) != _S434))
        {
            float device* _S639 = (&kernelContext_51)->lighting_0+(lo_0 + 12U);

#line 832
            *_S639 = *_S639 + (&parts_1)->emission_0.x;
            float device* _S640 = (&kernelContext_51)->lighting_0+(lo_0 + 13U);

#line 833
            *_S640 = *_S640 + (&parts_1)->emission_0.y;
            float device* _S641 = (&kernelContext_51)->lighting_0+(lo_0 + 14U);

#line 834
            *_S641 = *_S641 + (&parts_1)->emission_0.z;

#line 830
        }

#line 836
        if(visLit_1 != 0.0f)
        {

#line 837
            float device* _S642 = (&kernelContext_51)->lighting_0+(lo_0 + 15U);

#line 837
            *_S642 = *_S642 + visLit_1;

#line 836
        }

        if(visTotal_1 != 0.0f)
        {

#line 839
            float device* _S643 = (&kernelContext_51)->lighting_0+(lo_0 + 16U);

#line 839
            *_S643 = *_S643 + visTotal_1;

#line 838
        }

#line 803
    }

#line 841
    return;
}

