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
            

#line 79 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 78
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


#line 123 "shaders/include/pt_core.slang"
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


#line 45 "shaders/include/pt_core.slang"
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


#line 325 "shaders/include/vcm_core.slang"
float vpf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 325
    return (as_type<float>((kernelContext_0->vcmParams_0[i_0])));
}


#line 326
bool vcmVcEnabled_0(KernelContext_0 thread* kernelContext_1)
{

#line 326
    return (kernelContext_1->vcmParams_0[int(3)] & 1U) != 0U;
}


#line 327
bool vcmVmEnabled_0(KernelContext_0 thread* kernelContext_2)
{

#line 327
    return (kernelContext_2->vcmParams_0[int(3)] & 2U) != 0U;
}


#line 328
bool vcmLtEnabled_0(KernelContext_0 thread* kernelContext_3)
{

#line 328
    return (kernelContext_3->vcmParams_0[int(3)] & 4U) != 0U;
}


#line 76 "shaders/include/pt_core.slang"
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 100
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 121
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 133
    uint _S1 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S1].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S1].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_4)
{

#line 141
    return (as_type<float>((kernelContext_4->params_0[i_1])));
}


#line 1174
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

#line 1183
    float _S3 = min(floor(_S2), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S3 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S2 - _S3)) );
}


#line 107
struct Rng_0
{
    uint state_0;
};


#line 110
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S4 = pcg_0(this_0->state_0);

#line 112
    this_0->state_0 = _S4;
    return float(_S4 >> 8U) * 5.9604644775390625e-08f;
}


#line 687
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 1139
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


#line 1194
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_5)
{
    uint w_1 = kernelContext_5->params_0[int(0)];
    uint h_0 = kernelContext_5->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1198
    uint fullW_0;
    if(kernelContext_5->params_0[int(108)] > 0U)
    {

#line 1199
        fullW_0 = kernelContext_5->params_0[int(108)];

#line 1199
    }
    else
    {

#line 1199
        fullW_0 = w_1;

#line 1199
    }

#line 1199
    uint fullH_0;
    if(kernelContext_5->params_0[int(109)] > 0U)
    {

#line 1200
        fullH_0 = kernelContext_5->params_0[int(109)];

#line 1200
    }
    else
    {

#line 1200
        fullH_0 = h_0;

#line 1200
    }
    float fpx_0 = float(px_0 + kernelContext_5->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_5->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_5->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_5->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1206
    float _S5 = pf_0(2U, kernelContext_5);

#line 1206
    float _S6 = pf_0(105U, kernelContext_5);

#line 1206
    float pixelAspect_0;

    if(_S6 > 0.0f)
    {

#line 1208
        float _S7 = pf_0(105U, kernelContext_5);

#line 1208
        pixelAspect_0 = _S7;

#line 1208
    }
    else
    {

#line 1208
        pixelAspect_0 = 1.0f;

#line 1208
    }
    float _S8 = float(fullW_0);

#line 1209
    float _S9 = float(fullH_0);

#line 1209
    float aspect_0 = _S8 / _S9 * pixelAspect_0;
    float _S10 = 2.0f * (fpx_0 + qPix_0.x) / _S8 - 1.0f;

#line 1210
    float _S11 = pf_0(39U, kernelContext_5);

#line 1210
    float u_0 = (_S10 + _S11) * aspect_0 * _S5;
    float _S12 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S9;

#line 1211
    float _S13 = pf_0(40U, kernelContext_5);

#line 1211
    float v_1 = (_S12 + _S13) * _S5;
    bool isOrtho_0 = (kernelContext_5->params_0[int(100)] & 1U) != 0U;

#line 1212
    float3 lens_0;
    if(isOrtho_0)
    {

#line 1213
        lens_0 = float3(u_0, v_1, 0.0f);

#line 1213
    }
    else
    {

#line 1213
        lens_0 = float3(0.0f) ;

#line 1213
    }

#line 1213
    float _S14 = pf_0(3U, kernelContext_5);

#line 1213
    float3 dc_0;


    if(_S14 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S15 = kernelContext_5->params_0[int(103)];

#line 1219
        float _S16 = pf_0(104U, kernelContext_5);

#line 1219
        float2 lp_0 = sampleAperture_0(qLens_0, _S14, _S15, _S16);
        if(isOrtho_0)
        {

#line 1220
            float _S17 = pf_0(4U, kernelContext_5);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S18 = normalize(float3(u_0, v_1, - _S17) - lens_1);

#line 1224
            lens_0 = lens_1;

#line 1224
            dc_0 = _S18;

#line 1220
        }
        else
        {

#line 1228
            float3 _S19 = float3(u_0, v_1, -1.0f);

#line 1228
            float _S20 = pf_0(4U, kernelContext_5);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S21 = normalize(_S19 * float3(_S20)  - lens_2);

#line 1230
            lens_0 = lens_2;

#line 1230
            dc_0 = _S21;

#line 1220
        }

#line 1216
    }
    else
    {

#line 1235
        if(isOrtho_0)
        {

#line 1235
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 1235
        }
        else
        {

#line 1235
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 1235
        }

#line 1216
    }

#line 1237
    thread PathState_0 s_1;

#line 1237
    float _S22 = pf_0(98U, kernelContext_5);

    if(_S22 > 0.0f)
    {
        float _S23 = Rng_next_0(&rng_1);

#line 1241
        float st_0 = _S23 * _S22;

#line 1241
        float _S24 = pf_0(9U, kernelContext_5);

#line 1241
        float _S25 = pf_0(13U, kernelContext_5);

#line 1241
        float _S26 = pf_0(17U, kernelContext_5);

#line 1248
        float3 _S27 = float3(_S24, _S25, _S26);

#line 1248
        float _S28 = pf_0(87U, kernelContext_5);

#line 1248
        float _S29 = pf_0(91U, kernelContext_5);

#line 1248
        float _S30 = pf_0(95U, kernelContext_5);

        float3 _S31 = float3(st_0) ;

#line 1247
        float3 cy_0 = mix(_S27, float3(_S28, _S29, _S30), _S31);

#line 1247
        float _S32 = pf_0(10U, kernelContext_5);

#line 1247
        float _S33 = pf_0(14U, kernelContext_5);

#line 1247
        float _S34 = pf_0(18U, kernelContext_5);

#line 1253
        float3 _S35 = float3(_S32, _S33, _S34);

#line 1253
        float _S36 = pf_0(88U, kernelContext_5);

#line 1253
        float _S37 = pf_0(92U, kernelContext_5);

#line 1253
        float _S38 = pf_0(96U, kernelContext_5);

#line 1252
        float3 cz_0 = mix(_S35, float3(_S36, _S37, _S38), _S31);

#line 1252
        float _S39 = pf_0(11U, kernelContext_5);

#line 1252
        float _S40 = pf_0(15U, kernelContext_5);

#line 1252
        float _S41 = pf_0(19U, kernelContext_5);

#line 1258
        float3 _S42 = float3(_S39, _S40, _S41);

#line 1258
        float _S43 = pf_0(89U, kernelContext_5);

#line 1258
        float _S44 = pf_0(93U, kernelContext_5);

#line 1258
        float _S45 = pf_0(97U, kernelContext_5);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S42, float3(_S43, _S44, _S45), _S31);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 1239
    }
    else
    {

#line 1239
        uint r_1 = 0U;

#line 1270
        for(;;)
        {

#line 1270
            if(r_1 < 3U)
            {
            }
            else
            {

#line 1270
                break;
            }
            uint _S46 = 4U * r_1;

#line 1272
            uint _S47 = 8U + _S46;

#line 1272
            uint _S48 = 9U + _S46;

#line 1272
            uint _S49 = 10U + _S46;

#line 1272
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * lens_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * lens_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * lens_0.z + (as_type<float>((kernelContext_5->params_0[11U + _S46])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_5->params_0[_S47]))) * dc_0.x + (as_type<float>((kernelContext_5->params_0[_S48]))) * dc_0.y + (as_type<float>((kernelContext_5->params_0[_S49]))) * dc_0.z;

#line 1270
            r_1 = r_1 + 1U;

#line 1270
        }

#line 1275
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 1239
    }

#line 1277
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

#line 1293
    (&(&s_1)->parts_0)->total_0 = _S50;

#line 1293
    (&(&s_1)->parts_0)->directDiffuse_0 = _S50;

#line 1293
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S50;

#line 1293
    (&(&s_1)->parts_0)->specular_0 = _S50;

#line 1293
    (&(&s_1)->parts_0)->transmission_0 = _S50;

#line 1293
    (&(&s_1)->parts_0)->emission_0 = _S50;
    return s_1;
}


#line 1254 "shaders/include/vcm_core.slang"
float vcmCameraRayPdfW_0(float3 rayDir_0, KernelContext_0 thread* kernelContext_6)
{

#line 1254
    float _S51 = vpf_0(21U, kernelContext_6);



    if((kernelContext_6->params_0[int(100)] & 1U) != 0U)
    {

#line 1259
        return 1.0f / max(_S51, 9.999999960041972e-13f);
    }

#line 1259
    float _S52 = pf_0(10U, kernelContext_6);

#line 1259
    float _S53 = pf_0(14U, kernelContext_6);

#line 1259
    float _S54 = pf_0(18U, kernelContext_6);

    float _S55 = max(dot(rayDir_0, normalize(- float3(_S52, _S53, _S54))), 9.9999997473787516e-05f);
    return 1.0f / max(_S51 * _S55 * _S55 * _S55, 9.999999960041972e-13f);
}


#line 333
float vcmMis_0(float x_1)
{

#line 333
    return x_1 * x_1;
}


#line 1163 "shaders/include/pt_core.slang"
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


#line 1297 "shaders/include/pt_core.slang"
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

#line 1306
        bool _S56 = ((&q_1)->next());

#line 1306
        if(_S56)
        {
        }
        else
        {

#line 1306
            break;
        }

#line 1306
    }
    thread Hit_0 h_1;
    uint _S57 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 1308
    bool _S58 = _S57 == 1U;

#line 1308
    (&h_1)->hit_0 = _S58;

#line 1308
    uint _S59;
    if(_S58)
    {

#line 1309
        uint _S60 = ((&q_1)->get_committed_instance_id());

#line 1309
        _S59 = _S60;

#line 1309
    }
    else
    {

#line 1309
        _S59 = 0U;

#line 1309
    }

#line 1309
    (&h_1)->inst_0 = _S59;
    if((&h_1)->hit_0)
    {

#line 1310
        uint _S61 = ((&q_1)->get_committed_primitive_id());

#line 1310
        _S59 = _S61;

#line 1310
    }
    else
    {

#line 1310
        _S59 = 0U;

#line 1310
    }

#line 1310
    (&h_1)->prim_0 = _S59;

#line 1310
    float _S62;
    if((&h_1)->hit_0)
    {

#line 1311
        float _S63 = ((&q_1)->get_committed_distance());

#line 1311
        _S62 = _S63;

#line 1311
    }
    else
    {

#line 1311
        _S62 = 0.0f;

#line 1311
    }

#line 1311
    (&h_1)->t_0 = _S62;

#line 1311
    float2 _S64;
    if((&h_1)->hit_0)
    {

#line 1312
        float2 _S65 = ((&q_1)->get_committed_triangle_barycentric_coord());

#line 1312
        _S64 = _S65;

#line 1312
    }
    else
    {

#line 1312
        _S64 = float2(0.0f) ;

#line 1312
    }

#line 1312
    (&h_1)->bary_0 = _S64;
    (&h_1)->hasBary_0 = true;
    return h_1;
}


#line 1333
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_8)
{

#line 1333
    float _S66 = pf_0(101U, kernelContext_8);

#line 1333
    float _S67 = pf_0(102U, kernelContext_8);

#line 1333
    bool _S68;



    if(_S66 <= 0.0f)
    {

#line 1337
        _S68 = _S67 <= 0.0f;

#line 1337
    }
    else
    {

#line 1337
        _S68 = false;

#line 1337
    }

#line 1337
    if(_S68)
    {

#line 1337
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_8);
        return _S69;
    }

#line 1338
    float _S70 = pf_0(10U, kernelContext_8);

#line 1338
    float _S71 = pf_0(14U, kernelContext_8);

#line 1338
    float _S72 = pf_0(18U, kernelContext_8);

    float _S73 = max(dot(dir_2, normalize(- float3(_S70, _S71, _S72))), 9.9999997473787516e-06f);

#line 1340
    float tMin_1;
    if(_S66 > 0.0f)
    {

#line 1341
        tMin_1 = _S66 / _S73;

#line 1341
    }
    else
    {

#line 1341
        tMin_1 = 0.0f;

#line 1341
    }

#line 1341
    float tMax_1;
    if(_S67 > 0.0f)
    {

#line 1342
        tMax_1 = _S67 / _S73;

#line 1342
    }
    else
    {

#line 1342
        tMax_1 = 1.00000001504746622e+30f;

#line 1342
    }
    if(tMax_1 <= tMin_1)
    {
        Hit_0 empty_0 = { false, 0U, 0U, 0.0f, float2(0.0f) , false };
        return empty_0;
    }

#line 1346
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_8);

    return _S74;
}


#line 1327
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_9)
{

#line 1327
    uint rayMask_1;

    if(cls_1 == 0U)
    {

#line 1329
        rayMask_1 = 2U;

#line 1329
    }
    else
    {

#line 1329
        if(cls_1 == 1U)
        {

#line 1329
            rayMask_1 = 4U;

#line 1329
        }
        else
        {

#line 1329
            rayMask_1 = 8U;

#line 1329
        }

#line 1329
    }

#line 1329
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_9);
    return _S75;
}


#line 413
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 406
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_0 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_3);
    return float3(kernelContext_11->envPixels_0[o_0], kernelContext_11->envPixels_0[o_0 + 1U], kernelContext_11->envPixels_0[o_0 + 2U]);
}


#line 423
float3 envRadiance_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_4;

#line 425
    thread uint j_2;

#line 425
    envCoords_0(d_1, &i_4, &j_2, kernelContext_12);

#line 425
    float3 _S76 = envTexel_0(i_4, j_2, kernelContext_12);

    return _S76;
}


#line 319
float lum_0(float3 c_0)
{

#line 319
    return dot(c_0, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 457
float envPdf_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    thread uint i_5;

#line 459
    thread uint j_3;

#line 459
    envCoords_0(d_2, &i_5, &j_3, kernelContext_13);

#line 459
    float3 _S77 = envTexel_0(i_5, j_3, kernelContext_13);

    float _S78 = lum_0(_S77);

#line 461
    float _S79 = pf_0(26U, kernelContext_13);

#line 461
    return _S78 * _S79;
}


#line 1289 "shaders/include/vcm_core.slang"
void vcmEvalBackground_0(float3 dirToSky_0, float3 thread* le_0, float thread* pdfDir_0, float thread* directPdfW_0, float thread* emissionPdfW_0, KernelContext_0 thread* kernelContext_14)
{

#line 1289
    float _S80 = pf_0(20U, kernelContext_14);

#line 1289
    float _S81 = pf_0(21U, kernelContext_14);

#line 1289
    float _S82 = pf_0(22U, kernelContext_14);

    float3 sky_0 = float3(_S80, _S81, _S82);
    bool hasEnv_0 = kernelContext_14->params_0[int(24)] > 0U;
    uint emitterCount_0 = kernelContext_14->params_0[int(23)];

#line 1293
    bool _S83;
    if(hasEnv_0)
    {

#line 1294
        _S83 = true;

#line 1294
    }
    else
    {

#line 1294
        _S83 = any(sky_0 > (float3(0.0f) ));

#line 1294
    }

#line 1294
    float pEnvNee_0;

#line 1294
    if(_S83)
    {

#line 1294
        if(emitterCount_0 > 0U)
        {

#line 1294
            pEnvNee_0 = 0.5f;

#line 1294
        }
        else
        {

#line 1294
            pEnvNee_0 = 1.0f;

#line 1294
        }

#line 1294
    }
    else
    {

#line 1294
        pEnvNee_0 = 0.0f;

#line 1294
    }

#line 1294
    float _S84 = vpf_0(15U, kernelContext_14);

#line 1294
    float _S85 = vpf_0(7U, kernelContext_14);


    float pdfPos_0 = 1.0f / (3.1415927410125732f * _S85 * _S85);

    if(hasEnv_0)
    {

#line 1299
        float3 _S86 = envRadiance_0(dirToSky_0, kernelContext_14);

        *le_0 = _S86 + sky_0;

#line 1301
        float _S87 = envPdf_0(dirToSky_0, kernelContext_14);
        *pdfDir_0 = _S87;

#line 1299
    }
    else
    {

#line 1306
        *le_0 = sky_0;

#line 1306
        float _S88;
        if(any(sky_0 > (float3(0.0f) )))
        {

#line 1307
            _S88 = 0.07957746833562851f;

#line 1307
        }
        else
        {

#line 1307
            _S88 = 0.0f;

#line 1307
        }

#line 1307
        *pdfDir_0 = _S88;

#line 1299
    }

#line 1309
    *directPdfW_0 = pEnvNee_0 * *pdfDir_0;
    *emissionPdfW_0 = _S84 * *pdfDir_0 * pdfPos_0;
    return;
}


#line 432 "shaders/include/pt_core.slang"
float3 envRadianceBilinear_0(float3 d_3, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_3 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_3.x, - d_3.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S89 = h_3 - 1U;

#line 439
    float fy_0 = clamp(acos(clamp(d_3.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S89));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S90 = int(w_3);

#line 444
    int _S91 = i0_0 % _S90;

#line 444
    int _S92 = (_S91 + _S90) % _S90;

#line 444
    uint x0_0 = uint(_S92);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S89)));
    uint _S93 = min(y0_0 + 1U, _S89);

#line 447
    float3 _S94 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 447
    float3 _S95 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 447
    float3 _S96 = envTexel_0(x0_0, _S93, kernelContext_15);

#line 447
    float3 _S97 = envTexel_0(x1_0, _S93, kernelContext_15);

#line 452
    float3 _S98 = float3(tx_0) ;

#line 452
    return mix(mix(_S94, _S95, _S98), mix(_S96, _S97, _S98), float3(ty_0) );
}


#line 143
float3 clampIndirect_0(uint depth_0, float3 c_1, KernelContext_0 thread* kernelContext_16)
{
    float limit_0 = (as_type<float>((kernelContext_16->params_0[int(83)])));

#line 145
    bool _S99;
    if(depth_0 > 0U)
    {

#line 146
        _S99 = limit_0 > 0.0f;

#line 146
    }
    else
    {

#line 146
        _S99 = false;

#line 146
    }

#line 146
    float3 _S100;

#line 146
    if(_S99)
    {
        float _S101 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S101 > limit_0)
        {

#line 149
            _S100 = c_1 * float3((limit_0 / _S101)) ;

#line 149
        }
        else
        {

#line 149
            _S100 = c_1;

#line 149
        }

#line 146
    }
    else
    {

#line 146
        _S100 = c_1;

#line 146
    }

#line 152
    return _S100;
}


#line 726
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_2)
{
    if(depth_1 == 0U)
    {

#line 729
        this_1->emission_0 = this_1->emission_0 + c_2;

#line 728
    }
    else
    {

#line 730
        if(cls_2 == 0U)
        {

#line 731
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_2;

#line 730
        }
        else
        {

#line 732
            if(cls_2 == 1U)
            {

#line 733
                this_1->specular_0 = this_1->specular_0 + c_2;

#line 732
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_2;

#line 732
            }

#line 730
        }

#line 728
    }

#line 736
    return;
}


#line 352
void addLightGroup_0(uint pixel_1, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_17)
{

#line 352
    bool _S102;

    if(any(isnan(rad_0)))
    {

#line 354
        _S102 = true;

#line 354
    }
    else
    {

#line 354
        _S102 = any(isinf(rad_0));

#line 354
    }

#line 354
    if(_S102)
    {

#line 355
        return;
    }

#line 356
    uint o_1 = 89U * pixel_1 + 65U + (group_0 & 7U) * 3U;
    float device* _S103 = kernelContext_17->lighting_0+o_1;

#line 357
    *_S103 = *_S103 + rad_0.x;
    float device* _S104 = kernelContext_17->lighting_0+(o_1 + 1U);

#line 358
    *_S104 = *_S104 + rad_0.y;
    float device* _S105 = kernelContext_17->lighting_0+(o_1 + 2U);

#line 359
    *_S105 = *_S105 + rad_0.z;
    return;
}


#line 488
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_18)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_18->texInfo_0[ti_0 + 1U], kernelContext_18->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_18->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_18->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_18->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 764
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_19)
{
    uint _S106 = instIdx_0 * 16U;

#line 766
    uint mi_0 = kernelContext_19->instances_0[_S106 + 2U] * 56U;
    float op_0 = kernelContext_19->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_19->materials_0[mi_0 + 23U]);

#line 768
    bool _S107;
    if(tex_1 > 0U)
    {

#line 769
        _S107 = op_0 > 0.0f;

#line 769
    }
    else
    {

#line 769
        _S107 = false;

#line 769
    }

#line 769
    float op_1;

#line 769
    if(_S107)
    {
        uint tri_0 = kernelContext_19->instances_0[_S106 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_19->instances_0[_S106];
        float2 uv0_0 = float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_0] + vo_0)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[tri_0] + vo_0) + 1U]);
        uint _S108 = tri_0 + 1U;
        uint _S109 = tri_0 + 2U;

#line 775
        float3 _S110 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S108] + vo_0)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S108] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S109] + vo_0)], kernelContext_19->uvs_0[8U * (kernelContext_19->indices_0[_S109] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_19);

#line 775
        op_1 = op_0 * _S110.x;

#line 769
    }
    else
    {

#line 769
        op_1 = op_0;

#line 769
    }

#line 778
    return op_1;
}


#line 41 "shaders/include/vcm_core.slang"
uint vcmCellHash_0(int3 cell_0)
{

    return (((uint(cell_0.x) * 73856093U) ^ (uint(cell_0.y) * 19349663U)) ^ (uint(cell_0.z) * 83492791U)) & 262143U;
}


#line 463
void vcmLoadLightVertexHeader_0(uint idx_0, float3 thread* pos_0, uint thread* pathLen_1, uint thread* flags_0, KernelContext_0 thread* kernelContext_20)
{
    uint o_2 = idx_0 * 20U;
    *pos_0 = float3((as_type<float>((*(kernelContext_20->vcmLightVerts_0+o_2)))), (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 1U))))), (as_type<float>((*(kernelContext_20->vcmLightVerts_0+(o_2 + 2U))))));
    uint device* _S111 = kernelContext_20->vcmLightVerts_0+(o_2 + 3U);

#line 467
    uint meta_0 = *_S111;
    *pathLen_1 = (*_S111) & 255U;
    *flags_0 = (meta_0 >> 8U) & 255U;
    return;
}


#line 381
float3 vcmOctDecode_0(uint e_0)
{


    float2 f_0 = float2(float(int(e_0 << 16U) >> 16U), float(int(e_0) >> 16U)) * float2(3.0518509447574615e-05f) ;
    float _S112 = f_0.x;

#line 386
    float _S113 = f_0.y;

#line 386
    float _S114 = 1.0f - abs(_S112) - abs(_S113);

#line 386
    thread float3 n_0 = float3(_S112, _S113, _S114);
    if(_S114 < 0.0f)
    {

#line 387
        float _S115;

        if((n_0.x) >= 0.0f)
        {

#line 389
            _S115 = 1.0f;

#line 389
        }
        else
        {

#line 389
            _S115 = -1.0f;

#line 389
        }

#line 389
        float _S116;

#line 389
        if((n_0.y) >= 0.0f)
        {

#line 389
            _S116 = 1.0f;

#line 389
        }
        else
        {

#line 389
            _S116 = -1.0f;

#line 389
        }
        n_0.xy = (float2(1.0f)  - abs(n_0.yx)) * float2(_S115, _S116);

#line 387
    }

#line 392
    return normalize(n_0);
}


#line 473
void vcmLoadLightVertexForVm_0(uint idx_1, float4 thread* thr_1, float thread* dVCM_0, float thread* dVM_0, float thread* lambdaHero_0, float3 thread* wo_0, float3 thread* ng_0, uint thread* guideKey_0, KernelContext_0 thread* kernelContext_21)
{

#line 484
    uint o_3 = idx_1 * 20U;
    *thr_1 = float4((as_type<float>((*(kernelContext_21->vcmLightVerts_0+(o_3 + 4U))))), (as_type<float>((*(kernelContext_21->vcmLightVerts_0+(o_3 + 5U))))), (as_type<float>((*(kernelContext_21->vcmLightVerts_0+(o_3 + 6U))))), (as_type<float>((*(kernelContext_21->vcmLightVerts_0+(o_3 + 7U))))));

#line 491
    *dVCM_0 = (as_type<float>((*(kernelContext_21->vcmLightVerts_0+(o_3 + 8U)))));
    *dVM_0 = (as_type<float>((*(kernelContext_21->vcmLightVerts_0+(o_3 + 10U)))));
    *lambdaHero_0 = (as_type<float>((*(kernelContext_21->vcmLightVerts_0+(o_3 + 11U)))));
    *wo_0 = vcmOctDecode_0(*(kernelContext_21->vcmLightVerts_0+(o_3 + 12U)));
    *ng_0 = vcmOctDecode_0(*(kernelContext_21->vcmLightVerts_0+(o_3 + 14U)));
    *guideKey_0 = *(kernelContext_21->vcmLightVerts_0+(o_3 + 19U));
    return;
}


#line 1082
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


#line 330 "shaders/include/vcm_core.slang"
bool vcmSpectralEnabled_0(KernelContext_0 thread* kernelContext_22)
{

#line 330
    return (kernelContext_22->vcmParams_0[int(3)] & 16U) != 0U;
}


#line 10 "shaders/include/spectral.slang"
float4 sampleHeroWavelengths_0(float u_1)
{

#line 16
    return float4(380.0f)  + float4(fract(u_1), fract(u_1 + 0.25f), fract(u_1 + 0.5f), fract(u_1 + 0.75f)) * float4(340.0f) ;
}


#line 171 "shaders/include/pt_core.slang"
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 185
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_23)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_23->instances_0[base_0]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_23->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_23->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_23->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 169
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_24)
{

#line 169
    uint _S132 = 3U * v_3;

#line 169
    return float3(kernelContext_24->positions_0[_S132], kernelContext_24->positions_0[_S132 + 1U], kernelContext_24->positions_0[_S132 + 2U]);
}


#line 194
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_0)
{
    return float3(dot(xf_1->r0_0.xyz, p_0) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_0) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_0) + xf_1->r2_0.w);
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_1, float3 ng_1, float rayT_0)
{

    return p_1 + ng_1 * float3(max(max(max(abs(p_1.x), abs(p_1.y)), max(abs(p_1.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 230 "shaders/include/pt_core.slang"
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_25)
{

#line 230
    uint _S133 = 3U * v_4;

#line 230
    return float3(kernelContext_25->vnormals_0[_S133], kernelContext_25->vnormals_0[_S133 + 1U], kernelContext_25->vnormals_0[_S133 + 2U]);
}


#line 178
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 202
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S134 = xf_2->r1_0.xyz;

#line 204
    float3 _S135 = xf_2->r2_0.xyz;

#line 204
    float3 c0_1 = cross(_S134, _S135);
    float3 _S136 = xf_2->r0_0.xyz;

#line 205
    float s_2;

#line 205
    if((dot(_S136, c0_1)) < 0.0f)
    {

#line 205
        s_2 = -1.0f;

#line 205
    }
    else
    {

#line 205
        s_2 = 1.0f;

#line 205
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
float dispersiveIorNm_0(float ior_0, float dispersion_0, float lamNm_0)
{
    float lam_3 = clamp(lamNm_0, 380.0f, 720.0f);

    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_3 * lam_3) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 288 "shaders/include/pt_core.slang"
void basis_0(float3 n_3, float3 thread* t_1, float3 thread* b_0)
{

#line 288
    float3 a_1;

    if((abs(n_3.x)) > 0.89999997615814209f)
    {

#line 290
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 290
    }
    else
    {

#line 290
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 290
    }
    float3 _S141 = normalize(cross(n_3, a_1));

#line 291
    *b_0 = _S141;
    *t_1 = cross(_S141, n_3);
    return;
}


#line 536 "shaders/include/vcm_core.slang"
struct VcmHitInfo_0
{
    float3 hit_1;
    float3 p_3;
    float3 nOut_0;
    float3 ng_3;
    float3 n_4;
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
    float iridescence_0;
    float iridescenceIor_0;
    float iridescenceThickness_0;
    float3 volAbs_0;
    float volDensity_0;
    bool outside_0;
    uint instIdx_1;
    uint primIdx_0;
    uint matIdx_0;
    float hitT_0;
};



VcmHitInfo_0 vcmDecodeHit_0(const Hit_0 thread* hq_0, float3 org_4, float3 dir_4, float pathLen_2, float lambdaDisp_0, KernelContext_0 thread* kernelContext_26)
{
    float3 _S142 = float3(0.0f) ;

#line 575
    thread VcmHitInfo_0 hi_0;

#line 575
    (&hi_0)->hit_1 = _S142;

#line 575
    (&hi_0)->p_3 = _S142;

#line 575
    (&hi_0)->nOut_0 = _S142;

#line 575
    (&hi_0)->ng_3 = _S142;

#line 575
    (&hi_0)->n_4 = _S142;

#line 575
    (&hi_0)->T_0 = _S142;

#line 575
    (&hi_0)->B_0 = _S142;

#line 575
    (&hi_0)->albedo_0 = _S142;

#line 575
    (&hi_0)->le_1 = _S142;

#line 575
    (&hi_0)->metallic_0 = 0.0f;

#line 575
    (&hi_0)->rough_0 = 0.0f;

#line 575
    (&hi_0)->alpha_0 = 0.0f;

#line 575
    (&hi_0)->alphaX_0 = 0.0f;

#line 575
    (&hi_0)->alphaY_0 = 0.0f;

#line 575
    (&hi_0)->transmission_1 = 0.0f;

#line 575
    (&hi_0)->ior_1 = 0.0f;

#line 575
    (&hi_0)->dispersion_1 = 0.0f;

#line 575
    (&hi_0)->coat_0 = 0.0f;

#line 575
    (&hi_0)->coatRough_0 = 0.0f;

#line 575
    (&hi_0)->sheenColor_0 = _S142;

#line 575
    (&hi_0)->sheenRough_0 = 0.0f;

#line 575
    (&hi_0)->iridescence_0 = 0.0f;

#line 575
    (&hi_0)->iridescenceIor_0 = 0.0f;

#line 575
    (&hi_0)->iridescenceThickness_0 = 0.0f;

#line 575
    (&hi_0)->volAbs_0 = _S142;

#line 575
    (&hi_0)->volDensity_0 = 0.0f;

#line 575
    (&hi_0)->outside_0 = false;

#line 575
    (&hi_0)->instIdx_1 = 0U;

#line 575
    (&hi_0)->primIdx_0 = 0U;

#line 575
    (&hi_0)->matIdx_0 = 0U;

#line 575
    (&hi_0)->hitT_0 = 0.0f;
    (&hi_0)->instIdx_1 = hq_0->inst_0;
    (&hi_0)->primIdx_0 = hq_0->prim_0;

#line 577
    float _S143 = hq_0->t_0;
    (&hi_0)->hitT_0 = hq_0->t_0;

    uint inst_1 = hq_0->inst_0 * 16U;
    uint tri_1 = kernelContext_26->instances_0[inst_1 + 1U] + 3U * hq_0->prim_0;
    uint vo_1 = kernelContext_26->instances_0[inst_1];
    uint i0_1 = kernelContext_26->indices_0[tri_1] + vo_1;
    uint i1_0 = kernelContext_26->indices_0[tri_1 + 1U] + vo_1;
    uint i2_0 = kernelContext_26->indices_0[tri_1 + 2U] + vo_1;

#line 585
    InstXform_0 _S144 = loadInstXform_0(inst_1 + 4U, kernelContext_26);

#line 585
    float3 _S145 = vertexPos_0(i0_1, kernelContext_26);

#line 585
    thread InstXform_0 _S146 = _S144;

#line 585
    float3 _S147 = xformPoint_0(&_S146, _S145);

#line 585
    float3 _S148 = vertexPos_0(i1_0, kernelContext_26);

#line 585
    thread InstXform_0 _S149 = _S144;

#line 585
    float3 _S150 = xformPoint_0(&_S149, _S148);

#line 585
    float3 _S151 = vertexPos_0(i2_0, kernelContext_26);

#line 585
    thread InstXform_0 _S152 = _S144;

#line 585
    float3 _S153 = xformPoint_0(&_S152, _S151);

#line 590
    float3 e1_0 = _S150 - _S147;
    float3 e2_0 = _S153 - _S147;
    float3 _S154 = cross(e1_0, e2_0);

#line 592
    float3 nOut_1 = normalize(_S154);
    float3 wo_1 = - dir_4;
    bool outside_1 = (dot(nOut_1, wo_1)) > 0.0f;

#line 594
    float3 ng_4;
    if(outside_1)
    {

#line 595
        ng_4 = nOut_1;

#line 595
    }
    else
    {

#line 595
        ng_4 = - nOut_1;

#line 595
    }
    float3 hit_2 = org_4 + dir_4 * float3(_S143) ;
    float b1_1 = hq_0->bary_0.x;
    float b2_1 = hq_0->bary_0.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

    float3 _S155 = offsetRayT_0(hit_2, ng_4, _S143);

#line 601
    float3 _S156 = vertexNormal_0(i0_1, kernelContext_26);

#line 601
    float3 _S157 = vertexNormal_0(i1_0, kernelContext_26);

#line 601
    float3 _S158 = vertexNormal_0(i2_0, kernelContext_26);

#line 601
    float3 _S159 = float3(b0_0) ;

#line 601
    float3 _S160 = float3(b1_1) ;

#line 601
    float3 _S161 = float3(b2_1) ;



    float3 nsObj_0 = _S159 * _S156 + _S160 * _S157 + _S161 * _S158;

#line 605
    float3 ns_0;

#line 605
    float3 p_4;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 607
        thread InstXform_0 _S162 = _S144;

#line 607
        NormalXform_0 _S163 = makeNormalXform_0(&_S162);

#line 607
        thread NormalXform_0 _S164 = _S163;

#line 607
        float3 _S165 = xformNormal_0(&_S164, _S156);

#line 607
        thread NormalXform_0 _S166 = _S163;

#line 607
        float3 _S167 = xformNormal_0(&_S166, _S157);

#line 607
        thread NormalXform_0 _S168 = _S163;

#line 607
        float3 _S169 = xformNormal_0(&_S168, _S158);

#line 613
        float3 ns_1 = normalize(_S159 * _S165 + _S160 * _S167 + _S161 * _S169);
        if((dot(ns_1, nOut_1)) < 0.0f)
        {

#line 614
            ns_0 = - ns_1;

#line 614
        }
        else
        {

#line 614
            ns_0 = ns_1;

#line 614
        }

#line 614
        p_4 = offsetRayT_0(shadingPointOffset_0(hit_2, _S147, _S150, _S153, _S165, _S167, _S169, b1_1, b2_1, ng_4), ng_4, _S143);

#line 607
    }
    else
    {

#line 607
        ns_0 = nOut_1;

#line 607
        p_4 = _S155;

#line 607
    }

#line 607
    float3 n_5;

#line 618
    if(outside_1)
    {

#line 618
        n_5 = ns_0;

#line 618
    }
    else
    {

#line 618
        n_5 = - ns_0;

#line 618
    }

    uint matIdx_1 = kernelContext_26->instances_0[inst_1 + 2U];
    uint mi_1 = matIdx_1 * 56U;
    uint matFlags_0 = (as_type<uint>((kernelContext_26->materials_0[mi_1 + 35U])));
    float3 albedo_1 = float3(kernelContext_26->materials_0[mi_1], kernelContext_26->materials_0[mi_1 + 1U], kernelContext_26->materials_0[mi_1 + 2U]);

#line 623
    float3 albedo_2;
    if((matFlags_0 & 1U) != 0U)
    {
        uint _S170 = 8U * i0_1;
        uint _S171 = 8U * i1_0;
        uint _S172 = 8U * i2_0;

#line 628
        albedo_2 = albedo_1 * (_S159 * float3(kernelContext_26->uvs_0[_S170 + 4U], kernelContext_26->uvs_0[_S170 + 5U], kernelContext_26->uvs_0[_S170 + 6U]) + _S160 * float3(kernelContext_26->uvs_0[_S171 + 4U], kernelContext_26->uvs_0[_S171 + 5U], kernelContext_26->uvs_0[_S171 + 6U]) + _S161 * float3(kernelContext_26->uvs_0[_S172 + 4U], kernelContext_26->uvs_0[_S172 + 5U], kernelContext_26->uvs_0[_S172 + 6U]));

#line 624
    }
    else
    {

#line 624
        albedo_2 = albedo_1;

#line 624
    }

#line 632
    uint texBase_0 = uint(kernelContext_26->materials_0[mi_1 + 10U]);
    uint texMR_0 = uint(kernelContext_26->materials_0[mi_1 + 11U]);
    uint texEm_0 = uint(kernelContext_26->materials_0[mi_1 + 12U]);
    uint texNm_0 = uint(kernelContext_26->materials_0[mi_1 + 13U]);
    float aniso_0 = clamp(kernelContext_26->materials_0[mi_1 + 32U], 0.0f, 1.0f);
    float anisoRot_0 = kernelContext_26->materials_0[mi_1 + 33U];
    uint texAniso_0 = uint(kernelContext_26->materials_0[mi_1 + 34U]);
    uint texCoat_0 = uint(kernelContext_26->materials_0[mi_1 + 36U]);
    uint texCoatRough_0 = uint(kernelContext_26->materials_0[mi_1 + 37U]);
    uint texSheenCol_0 = uint(kernelContext_26->materials_0[mi_1 + 38U]);
    uint texSheenRough_0 = uint(kernelContext_26->materials_0[mi_1 + 39U]);
    uint texTrans_0 = uint(kernelContext_26->materials_0[mi_1 + 40U]);
    uint texIrid_0 = uint(kernelContext_26->materials_0[mi_1 + 46U]);
    uint texIridThick_0 = uint(kernelContext_26->materials_0[mi_1 + 47U]);

    float2 _S173 = float2(1.0f) ;
    float3 _S174 = float3(1.0f) ;
    float3 _S175 = float3(1.0f, 0.5f, 1.0f);

#line 649
    bool hasUvTg_0;

#line 660
    if((texBase_0 + texMR_0 + texEm_0 + texNm_0 + texAniso_0 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texIrid_0 + texIridThick_0) > 0U)
    {

#line 660
        hasUvTg_0 = true;

#line 660
    }
    else
    {

#line 660
        hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 660
    }

#line 660
    float3 texEmission_0;

#line 660
    float3 anisoTexVal_0;

#line 660
    float3 texSheenColMul_0;

#line 660
    float3 uvTg_0;

#line 660
    float2 texRM_0;

#line 660
    float texCoatMul_0;

#line 660
    float texCoatRoughMul_0;

#line 660
    float texSheenRoughMul_0;

#line 660
    float texTransMul_0;

#line 660
    float texIridMul_0;

#line 660
    float texIridThickVal_0;

#line 660
    if(hasUvTg_0)
    {
        uint _S176 = 8U * i0_1;

#line 662
        float2 uv0_1 = float2(kernelContext_26->uvs_0[_S176], kernelContext_26->uvs_0[_S176 + 1U]);
        uint _S177 = 8U * i1_0;
        uint _S178 = 8U * i2_0;
        float2 _S179 = float2(kernelContext_26->uvs_0[_S177], kernelContext_26->uvs_0[_S177 + 1U]) - uv0_1;

#line 665
        float2 _S180 = float2(b1_1) ;

#line 665
        float2 _S181 = float2(kernelContext_26->uvs_0[_S178], kernelContext_26->uvs_0[_S178 + 1U]) - uv0_1;

#line 665
        float2 _S182 = float2(b2_1) ;

#line 665
        float2 uv_1 = uv0_1 + _S180 * _S179 + _S182 * _S181;


        float _S183 = _S179.x;

#line 668
        float _S184 = _S181.y;

#line 668
        float _S185 = _S183 * _S184;

#line 668
        float _S186 = _S179.y;

#line 668
        float _S187 = _S181.x;

#line 668
        float uvPerWorld_0 = sqrt(abs(_S185 - _S186 * _S187) / max(length(_S154), 9.99999968265522539e-21f));

#line 668
        float _S188 = pf_0(27U, kernelContext_26);
        float footprint_1 = pathLen_2 * _S188 / max(abs(dot(nOut_1, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
        if(texBase_0 > 0U)
        {

            if((matFlags_0 & 2U) != 0U)
            {
                float2 u10_0 = float2(kernelContext_26->uvs_0[_S176 + 2U], kernelContext_26->uvs_0[_S176 + 3U]);

#line 675
                texRM_0 = u10_0 + _S180 * (float2(kernelContext_26->uvs_0[_S177 + 2U], kernelContext_26->uvs_0[_S177 + 3U]) - u10_0) + _S182 * (float2(kernelContext_26->uvs_0[_S178 + 2U], kernelContext_26->uvs_0[_S178 + 3U]) - u10_0);

#line 673
            }
            else
            {

#line 673
                texRM_0 = uv_1;

#line 673
            }

#line 673
            float3 _S189 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_26);

#line 673
            albedo_2 = albedo_2 * _S189;

#line 670
        }

#line 682
        if(texMR_0 > 0U)
        {

#line 682
            float3 _S190 = sampleTexture_0(texMR_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 682
            texRM_0 = _S190.yz;

#line 682
        }
        else
        {

#line 682
            texRM_0 = _S173;

#line 682
        }

        if(texEm_0 > 0U)
        {

#line 684
            float3 _S191 = sampleTexture_0(texEm_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 684
            texEmission_0 = _S191;

#line 684
        }
        else
        {

#line 684
            texEmission_0 = _S174;

#line 684
        }

        if(texAniso_0 > 0U)
        {

#line 686
            float3 _S192 = sampleTexture_0(texAniso_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 686
            anisoTexVal_0 = _S192;

#line 686
        }
        else
        {

#line 686
            anisoTexVal_0 = _S175;

#line 686
        }

        if(texCoat_0 > 0U)
        {

#line 688
            float3 _S193 = sampleTexture_0(texCoat_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 688
            texCoatMul_0 = _S193.x;

#line 688
        }
        else
        {

#line 688
            texCoatMul_0 = 1.0f;

#line 688
        }

        if(texCoatRough_0 > 0U)
        {

#line 690
            float3 _S194 = sampleTexture_0(texCoatRough_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 690
            texCoatRoughMul_0 = _S194.y;

#line 690
        }
        else
        {

#line 690
            texCoatRoughMul_0 = 1.0f;

#line 690
        }

        if(texSheenCol_0 > 0U)
        {

#line 692
            float3 _S195 = sampleTexture_0(texSheenCol_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 692
            texSheenColMul_0 = _S195;

#line 692
        }
        else
        {

#line 692
            texSheenColMul_0 = _S174;

#line 692
        }

        if(texSheenRough_0 > 0U)
        {

#line 694
            float3 _S196 = sampleTexture_0(texSheenRough_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 694
            texSheenRoughMul_0 = _S196.x;

#line 694
        }
        else
        {

#line 694
            texSheenRoughMul_0 = 1.0f;

#line 694
        }

        if(texTrans_0 > 0U)
        {

#line 696
            float3 _S197 = sampleTexture_0(texTrans_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 696
            texTransMul_0 = _S197.x;

#line 696
        }
        else
        {

#line 696
            texTransMul_0 = 1.0f;

#line 696
        }

        if(texIrid_0 > 0U)
        {

#line 698
            float3 _S198 = sampleTexture_0(texIrid_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 698
            texIridMul_0 = _S198.x;

#line 698
        }
        else
        {

#line 698
            texIridMul_0 = 1.0f;

#line 698
        }

        if(texIridThick_0 > 0U)
        {

#line 700
            float3 _S199 = sampleTexture_0(texIridThick_0 - 1U, uv_1, footprint_1, kernelContext_26);

#line 700
            texIridThickVal_0 = _S199.y;

#line 700
        }
        else
        {

#line 700
            texIridThickVal_0 = 1.0f;

#line 700
        }

        bool _S200 = texNm_0 > 0U;

#line 702
        if(_S200)
        {

#line 702
            hasUvTg_0 = true;

#line 702
        }
        else
        {

#line 702
            hasUvTg_0 = aniso_0 > 9.9999997473787516e-05f;

#line 702
        }

#line 702
        if(hasUvTg_0)
        {
            float det_0 = _S185 - _S187 * _S186;

#line 704
            float3 _S201 = float3(det_0) ;
            float3 dPdu_0 = (e1_0 * float3(_S184)  - e2_0 * float3(_S186) ) / _S201;
            float3 dPdv_0 = (e2_0 * float3(_S183)  - e1_0 * float3(_S187) ) / _S201;
            float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
            if((abs(det_0)) > 9.99999968265522539e-21f)
            {

#line 708
                hasUvTg_0 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 708
            }
            else
            {

#line 708
                hasUvTg_0 = false;

#line 708
            }

#line 708
            if(hasUvTg_0)
            {
                float3 tg_1 = normalize(tg_0);


                if(_S200)
                {
                    float3 bt_0 = cross(ns_0, tg_1);
                    if((dot(bt_0, dPdv_0)) > 0.0f)
                    {

#line 716
                        n_5 = - bt_0;

#line 716
                    }
                    else
                    {

#line 716
                        n_5 = bt_0;

#line 716
                    }

#line 716
                    float3 _S202 = sampleTexture_0(texNm_0 - 1U, uv_1, footprint_1, kernelContext_26);

                    float3 nt_0 = _S202 * float3(2.0f)  - float3(1.0f) ;
                    uint _S203 = mi_1 + 14U;

#line 719
                    float3 ns_2 = normalize(float3((nt_0.x * kernelContext_26->materials_0[_S203]))  * tg_1 + float3((nt_0.y * kernelContext_26->materials_0[_S203]))  * n_5 + float3(nt_0.z)  * ns_0);
                    if(outside_1)
                    {

#line 720
                        ns_0 = ns_2;

#line 720
                    }
                    else
                    {

#line 720
                        ns_0 = - ns_2;

#line 720
                    }

#line 720
                    n_5 = ns_0;

#line 713
                }

#line 713
                hasUvTg_0 = true;

#line 713
                uvTg_0 = tg_1;

#line 708
            }
            else
            {

#line 708
                hasUvTg_0 = false;

#line 708
                uvTg_0 = _S142;

#line 708
            }

#line 702
        }
        else
        {

#line 702
            hasUvTg_0 = false;

#line 702
            uvTg_0 = _S142;

#line 702
        }

#line 660
    }
    else
    {

#line 660
        texRM_0 = _S173;

#line 660
        texTransMul_0 = 1.0f;

#line 660
        hasUvTg_0 = false;

#line 660
        uvTg_0 = _S142;

#line 660
        anisoTexVal_0 = _S175;

#line 660
        texEmission_0 = _S174;

#line 660
        texCoatMul_0 = 1.0f;

#line 660
        texCoatRoughMul_0 = 1.0f;

#line 660
        texSheenColMul_0 = _S174;

#line 660
        texSheenRoughMul_0 = 1.0f;

#line 660
        texIridMul_0 = 1.0f;

#line 660
        texIridThickVal_0 = 1.0f;

#line 660
    }

#line 726
    float woN_0 = dot(n_5, wo_1);
    if(woN_0 < 0.05000000074505806f)
    {

#line 727
        n_5 = normalize(n_5 + wo_1 * float3((0.05000000074505806f - woN_0)) );

#line 727
    }


    float metallic_1 = clamp(kernelContext_26->materials_0[mi_1 + 6U] * texRM_0.y, 0.0f, 1.0f);
    float rough_1 = clamp(kernelContext_26->materials_0[mi_1 + 7U] * texRM_0.x, 0.0f, 1.0f);
    float transmission_2 = clamp(kernelContext_26->materials_0[mi_1 + 8U] * texTransMul_0, 0.0f, 1.0f);
    float ior_2 = kernelContext_26->materials_0[mi_1 + 9U];
    float dispersion_2 = kernelContext_26->materials_0[mi_1 + 21U];

#line 734
    bool _S204;
    if(dispersion_2 > 0.0f)
    {

#line 735
        _S204 = transmission_2 > 0.0f;

#line 735
    }
    else
    {

#line 735
        _S204 = false;

#line 735
    }

#line 735
    if(_S204)
    {

#line 735
        _S204 = lambdaDisp_0 > 0.0f;

#line 735
    }
    else
    {

#line 735
        _S204 = false;

#line 735
    }

#line 735
    float ior_3;

#line 735
    if(_S204)
    {

#line 735
        ior_3 = dispersiveIorNm_0(ior_2, dispersion_2, lambdaDisp_0);

#line 735
    }
    else
    {

#line 735
        ior_3 = ior_2;

#line 735
    }


    float _S205 = max(rough_1 * rough_1, 0.0010000000474974513f);
    thread float3 T_1;

#line 739
    thread float3 B_1;

#line 739
    float alphaX_1;


    if(aniso_0 > 9.9999997473787516e-05f)
    {
        if(hasUvTg_0)
        {
            float3 tg_2 = uvTg_0 - n_5 * float3(dot(n_5, uvTg_0)) ;
            if((dot(tg_2, tg_2)) > 9.999999960041972e-13f)
            {
                float3 _S206 = normalize(tg_2);

#line 749
                T_1 = _S206;
                B_1 = cross(n_5, _S206);

#line 747
            }
            else
            {

#line 754
                basis_0(n_5, &T_1, &B_1);

#line 747
            }

#line 744
        }
        else
        {

#line 759
            basis_0(n_5, &T_1, &B_1);

#line 744
        }

#line 761
        float cs_0 = cos(anisoRot_0);
        float sn_0 = sin(anisoRot_0);
        float2 _S207 = float2(cs_0, sn_0);

#line 763
        float2 dir2_0;
        if(texAniso_0 > 0U)
        {
            float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
            float mLen_0 = length(mapDir_0);
            if(mLen_0 > 9.9999997473787516e-05f)
            {
                float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                float _S208 = mapDir_1.x;

#line 771
                float _S209 = mapDir_1.y;

#line 771
                dir2_0 = float2(cs_0 * _S208 - sn_0 * _S209, sn_0 * _S208 + cs_0 * _S209);

#line 768
            }
            else
            {

#line 768
                dir2_0 = _S207;

#line 768
            }

#line 768
            alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 764
        }
        else
        {

#line 764
            dir2_0 = _S207;

#line 764
            alphaX_1 = aniso_0;

#line 764
        }

#line 775
        float3 _S210 = normalize(float3(dir2_0.x)  * T_1 + float3(dir2_0.y)  * B_1);

#line 775
        T_1 = _S210;
        B_1 = cross(n_5, _S210);

#line 776
        alphaX_1 = max(mix(_S205, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 742
    }
    else
    {

#line 782
        basis_0(n_5, &T_1, &B_1);

#line 782
        alphaX_1 = _S205;

#line 742
    }

#line 785
    (&hi_0)->hit_1 = hit_2;
    (&hi_0)->p_3 = p_4;
    (&hi_0)->nOut_0 = nOut_1;
    (&hi_0)->ng_3 = ng_4;
    (&hi_0)->n_4 = n_5;
    (&hi_0)->T_0 = T_1;
    (&hi_0)->B_0 = B_1;
    (&hi_0)->albedo_0 = albedo_2;
    (&hi_0)->le_1 = float3(kernelContext_26->materials_0[mi_1 + 3U], kernelContext_26->materials_0[mi_1 + 4U], kernelContext_26->materials_0[mi_1 + 5U]) * texEmission_0;
    (&hi_0)->metallic_0 = metallic_1;
    (&hi_0)->rough_0 = rough_1;
    (&hi_0)->alpha_0 = _S205;
    (&hi_0)->alphaX_0 = alphaX_1;
    (&hi_0)->alphaY_0 = _S205;
    (&hi_0)->transmission_1 = transmission_2;
    (&hi_0)->ior_1 = ior_3;
    (&hi_0)->dispersion_1 = dispersion_2;
    if(outside_1)
    {

#line 802
        texCoatMul_0 = clamp(kernelContext_26->materials_0[mi_1 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 802
    }
    else
    {

#line 802
        texCoatMul_0 = 0.0f;

#line 802
    }

#line 802
    (&hi_0)->coat_0 = texCoatMul_0;
    (&hi_0)->coatRough_0 = clamp(kernelContext_26->materials_0[mi_1 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
    if(outside_1)
    {

#line 804
        ng_4 = float3(kernelContext_26->materials_0[mi_1 + 18U], kernelContext_26->materials_0[mi_1 + 19U], kernelContext_26->materials_0[mi_1 + 20U]) * texSheenColMul_0;

#line 804
    }
    else
    {

#line 804
        ng_4 = _S142;

#line 804
    }

#line 804
    (&hi_0)->sheenColor_0 = ng_4;
    (&hi_0)->sheenRough_0 = max(kernelContext_26->materials_0[mi_1 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
    if(outside_1)
    {

#line 806
        texCoatMul_0 = clamp(kernelContext_26->materials_0[mi_1 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 806
    }
    else
    {

#line 806
        texCoatMul_0 = 0.0f;

#line 806
    }

#line 806
    (&hi_0)->iridescence_0 = texCoatMul_0;
    (&hi_0)->iridescenceIor_0 = max(kernelContext_26->materials_0[mi_1 + 43U], 1.0f);
    (&hi_0)->iridescenceThickness_0 = mix(kernelContext_26->materials_0[mi_1 + 44U], kernelContext_26->materials_0[mi_1 + 45U], texIridThickVal_0);
    (&hi_0)->volAbs_0 = clamp(float3(kernelContext_26->materials_0[mi_1 + 28U], kernelContext_26->materials_0[mi_1 + 29U], kernelContext_26->materials_0[mi_1 + 30U]), _S142, _S174);
    (&hi_0)->volDensity_0 = max(kernelContext_26->materials_0[mi_1 + 31U], 0.0f);
    (&hi_0)->outside_0 = outside_1;
    (&hi_0)->matIdx_0 = matIdx_1;
    return hi_0;
}


#line 333 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_2, KernelContext_0 thread* kernelContext_27)
{

#line 333
    return kernelContext_27->lights_0[kernelContext_27->params_0[int(5)] * 20U + 5888U + 2U * inst_2 + 1U];
}


#line 332
uint recvMask_0(uint inst_3, KernelContext_0 thread* kernelContext_28)
{

#line 332
    return kernelContext_28->lights_0[kernelContext_28->params_0[int(5)] * 20U + 5888U + 2U * inst_3];
}


uint emitterLightGroup_0(float packed_0)
{

#line 336
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 337
float emitterSpreadCos_0(float packed_1)
{

#line 337
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 344
        return 1.0f;
    }

#line 345
    if(cosOut_0 <= cosHalf_0)
    {

#line 346
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 275
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_1 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_1 >= 1.0f)
    {

#line 279
        return 1.0f;
    }

#line 280
    float cost_0 = sqrt(1.0f - s2_1);
    float _S211 = eta_0 * cost_0;

#line 281
    float rs_0 = (cosi_0 - _S211) / (cosi_0 + _S211);
    float _S212 = eta_0 * cosi_0;

#line 282
    float rp_0 = (_S212 - cost_0) / (_S212 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 330
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_29)
{

#line 330
    return (as_type<float>((kernelContext_29->lights_0[kernelContext_29->params_0[int(5)] * 20U + i_6])));
}


#line 531
float ggxAlbedo_0(float cosO_0, float alpha_1, KernelContext_0 thread* kernelContext_30)
{
    float x_3 = saturate(cosO_0) * 31.0f;
    float y_1 = saturate(sqrt(alpha_1)) * 31.0f;
    uint _S213 = min(uint(x_3), 30U);
    uint _S214 = min(uint(y_1), 30U);
    float fx_1 = x_3 - float(_S213);
    float fy_1 = y_1 - float(_S214);
    uint _S215 = _S214 * 32U + _S213;

#line 539
    float _S216 = albedoAt_0(_S215, kernelContext_30);

#line 539
    float _S217 = albedoAt_0(_S215 + 1U, kernelContext_30);

#line 539
    float a_2 = mix(_S216, _S217, fx_1);
    uint _S218 = (_S214 + 1U) * 32U + _S213;

#line 540
    float _S219 = albedoAt_0(_S218, kernelContext_30);

#line 540
    float _S220 = albedoAt_0(_S218 + 1U, kernelContext_30);
    return mix(a_2, mix(_S219, _S220, fx_1), fy_1);
}


#line 558
float dielectricAlbedo_0(float cosO_1, float rough_2, float ior_4, bool outside_2, KernelContext_0 thread* kernelContext_31)
{
    float x_4 = saturate(cosO_1) * 15.0f;
    float y_2 = saturate(rough_2) * 15.0f;
    float z_0 = clamp((ior_4 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S221 = min(uint(x_4), 14U);
    uint _S222 = min(uint(y_2), 14U);
    uint z0_0 = uint(z_0);
    float _S223 = x_4 - float(_S221);
    float _S224 = y_2 - float(_S222);
    float fz_0 = z_0 - float(z0_0);

#line 568
    uint k_0;
    if(outside_2)
    {

#line 569
        k_0 = 0U;

#line 569
    }
    else
    {

#line 569
        k_0 = 9U;

#line 569
    }

#line 569
    uint _S225 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_3;

#line 570
    k_0 = 0U;
    for(;;)
    {

#line 571
        if(k_0 < 2U)
        {
        }
        else
        {

#line 571
            break;
        }

        uint _S226 = 1280U + (_S225 + ((z0_0 + k_0) * 16U + _S222) * 16U + _S221);

#line 574
        float _S227 = albedoAt_0(_S226, kernelContext_31);

#line 574
        float _S228 = albedoAt_0(_S226 + 1U, kernelContext_31);

#line 574
        float a_3 = mix(_S227, _S228, _S223);
        uint _S229 = _S226 + 16U;

#line 575
        float _S230 = albedoAt_0(_S229, kernelContext_31);

#line 575
        float _S231 = albedoAt_0(_S229 + 1U, kernelContext_31);
        c_3[k_0] = mix(a_3, mix(_S230, _S231, _S223), _S224);

#line 571
        k_0 = k_0 + 1U;

#line 571
    }

#line 578
    return mix(c_3[int(0)], c_3[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_2, KernelContext_0 thread* kernelContext_32)
{
    float x_5 = saturate(cosO_2) * 15.0f;
    float y_3 = saturate(r_2) * 15.0f;
    uint _S232 = min(uint(x_5), 14U);
    uint _S233 = min(uint(y_3), 14U);
    float fx_2 = x_5 - float(_S232);
    float fy_2 = y_3 - float(_S233);
    uint _S234 = 1024U + _S233 * 16U + _S232;

#line 590
    float _S235 = albedoAt_0(_S234, kernelContext_32);

#line 590
    float _S236 = albedoAt_0(_S234 + 1U, kernelContext_32);

#line 590
    float a_4 = mix(_S235, _S236, fx_2);
    uint _S237 = 1024U + (_S233 + 1U) * 16U + _S232;

#line 591
    float _S238 = albedoAt_0(_S237, kernelContext_32);

#line 591
    float _S239 = albedoAt_0(_S237 + 1U, kernelContext_32);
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




float evalThinFilmAirySingle_0(float cosI_0, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_2, float baseF0Lam_0, float lamNm_1)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_0, iorBase_0), baseF0Lam_0, metallic_2);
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

    if(metallic_2 <= 9.9999997473787516e-05f)
    {

#line 156
        return rDiel_0;
    }


    float r23Metal_0 = - sqrt(saturate(baseF0Lam_0 + (1.0f - baseF0Lam_0) * pow(1.0f - saturate(cos2_1), 5.0f)));

    return mix(rDiel_0, 0.5f * (airyReflectancePol_0(r12s_0, r23Metal_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23Metal_0, cosDelta_1)), metallic_2);
}




float3 evalThinFilmFresnelRgb_0(float cosI_1, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_3, float3 albedo_3)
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
        if(metallic_3 > 9.9999997473787516e-05f)
        {

#line 183
            baseF0_0 = spectralUpsample_0(albedo_3, lam_4);

#line 183
        }
        else
        {

#line 183
            baseF0_0 = 0.039999999105930328f;

#line 183
        }

        float3 acc_1 = acc_0 + float3(evalThinFilmAirySingle_0(cosI_1, iorFilm_1, thicknessNm_1, iorBase_1, metallic_3, baseF0_0, lam_4))  * spectralCmfRgb_0(lam_4);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_0 = acc_1;

#line 180
    }

#line 187
    return saturate(acc_0 * float3(0.125f) );
}


#line 498 "shaders/include/pt_core.slang"
struct Surface_0
{
    float3 albedo_4;
    float metallic_4;
    float alpha_2;
    float alphaX_2;
    float alphaY_1;
    float transmission_3;
    float ior_5;
    float eta_2;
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
    float iridescence_1;
    float iridescenceIor_1;
    float iridescenceThickness_1;
};


#line 817 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeSurface_0(const VcmHitInfo_0 thread* hi_1, float3 woW_0, float3 thread* woL_0, KernelContext_0 thread* kernelContext_33)
{
    *woL_0 = float3(dot(woW_0, hi_1->T_0), dot(woW_0, hi_1->B_0), max(dot(woW_0, hi_1->n_4), 9.9999997473787516e-05f));
    thread Surface_0 s_4;

#line 820
    float3 _S245 = hi_1->albedo_0;
    (&s_4)->albedo_4 = hi_1->albedo_0;

#line 821
    float _S246 = hi_1->metallic_0;
    (&s_4)->metallic_4 = hi_1->metallic_0;
    (&s_4)->alpha_2 = hi_1->alpha_0;

#line 823
    float _S247 = hi_1->alphaX_0;
    (&s_4)->alphaX_2 = hi_1->alphaX_0;

#line 824
    float _S248 = hi_1->alphaY_0;
    (&s_4)->alphaY_1 = hi_1->alphaY_0;

#line 825
    float _S249 = hi_1->transmission_1;
    (&s_4)->transmission_3 = hi_1->transmission_1;

#line 826
    float _S250 = hi_1->ior_1;
    (&s_4)->ior_5 = hi_1->ior_1;

#line 827
    bool _S251 = hi_1->outside_0;

#line 827
    float _S252;
    if(hi_1->outside_0)
    {

#line 828
        _S252 = _S250;

#line 828
    }
    else
    {

#line 828
        _S252 = 1.0f / _S250;

#line 828
    }

#line 828
    (&s_4)->eta_2 = _S252;
    (&s_4)->fSel_0 = fresnelDielectric_0((*woL_0).z, _S250);
    float alphaEff_0 = sqrt(0.5f * (_S247 * _S247 + _S248 * _S248));

#line 830
    bool _S253;
    if(kernelContext_33->params_0[int(29)] != 0U)
    {

#line 831
        _S253 = _S249 < 1.0f;

#line 831
    }
    else
    {

#line 831
        _S253 = false;

#line 831
    }
    if(_S253)
    {

#line 832
        float _S254 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_33);

#line 832
        _S252 = (&s_4)->fSel_0 * _S254;

#line 832
    }
    else
    {

#line 832
        _S252 = (&s_4)->fSel_0;

#line 832
    }

#line 831
    (&s_4)->fSelEval_0 = _S252;


    (&s_4)->tComp_0 = 1.0f;
    if(kernelContext_33->params_0[int(29)] != 0U)
    {

#line 835
        _S253 = _S249 > 0.0f;

#line 835
    }
    else
    {

#line 835
        _S253 = false;

#line 835
    }

#line 835
    if(_S253)
    {

#line 835
        _S253 = (hi_1->rough_0) > 0.0f;

#line 835
    }
    else
    {

#line 835
        _S253 = false;

#line 835
    }

#line 835
    if(_S253)
    {

#line 835
        float _S255 = dielectricAlbedo_0((*woL_0).z, hi_1->rough_0, _S250, _S251, kernelContext_33);
        (&s_4)->tComp_0 = 1.0f / max(_S255, 0.10000000149011612f);

#line 835
    }

    (&s_4)->coat_1 = hi_1->coat_0;
    (&s_4)->coatAlpha_0 = max(hi_1->coatRough_0 * hi_1->coatRough_0, 0.0010000000474974513f);

    (&s_4)->coatP_0 = hi_1->coat_0 * fresnelDielectric_0((*woL_0).z, 1.5f);
    if(kernelContext_33->params_0[int(29)] != 0U)
    {

#line 841
        _S253 = ((&s_4)->coat_1) > 0.0f;

#line 841
    }
    else
    {

#line 841
        _S253 = false;

#line 841
    }
    if(_S253)
    {

#line 842
        float _S256 = ggxAlbedo_0((*woL_0).z, (&s_4)->coatAlpha_0, kernelContext_33);

#line 842
        _S252 = (&s_4)->coatP_0 * _S256;

#line 842
    }
    else
    {

#line 842
        _S252 = (&s_4)->coatP_0;

#line 842
    }

#line 841
    (&s_4)->coatAtten_0 = _S252;


    (&s_4)->sheenColor_1 = hi_1->sheenColor_0;
    float _S257 = max(hi_1->sheenColor_0.x, max(hi_1->sheenColor_0.y, hi_1->sheenColor_0.z));

#line 845
    float _S258 = hi_1->sheenRough_0;
    (&s_4)->sheenAlpha_0 = hi_1->sheenRough_0 * hi_1->sheenRough_0;
    if(_S257 > 0.0f)
    {

#line 847
        float _S259 = sheenAlbedo_0((*woL_0).z, _S258, kernelContext_33);

#line 847
        _S252 = _S257 * _S259;

#line 847
    }
    else
    {

#line 847
        _S252 = 0.0f;

#line 847
    }

#line 847
    (&s_4)->sheenP_0 = _S252;
    (&s_4)->iridescence_1 = hi_1->iridescence_0;
    (&s_4)->iridescenceIor_1 = hi_1->iridescenceIor_0;
    (&s_4)->iridescenceThickness_1 = hi_1->iridescenceThickness_0;
    if((hi_1->iridescence_0) > 0.0f)
    {

#line 851
        _S253 = _S246 < 1.0f;

#line 851
    }
    else
    {

#line 851
        _S253 = false;

#line 851
    }

#line 851
    if(_S253)
    {

#line 851
        _S253 = _S249 < 1.0f;

#line 851
    }
    else
    {

#line 851
        _S253 = false;

#line 851
    }

#line 851
    if(_S253)
    {
        float3 fIridV_0 = evalThinFilmFresnelRgb_0((*woL_0).z, (&s_4)->iridescenceIor_1, (&s_4)->iridescenceThickness_1, _S250, 0.0f, _S245);

        (&s_4)->fSel_0 = mix((&s_4)->fSel_0, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&s_4)->iridescence_1);
        if(kernelContext_33->params_0[int(29)] != 0U)
        {

#line 856
            float _S260 = ggxAlbedo_0((*woL_0).z, alphaEff_0, kernelContext_33);

#line 856
            _S252 = (&s_4)->fSel_0 * _S260;

#line 856
        }
        else
        {

#line 856
            _S252 = (&s_4)->fSel_0;

#line 856
        }

#line 856
        (&s_4)->fSelEval_0 = _S252;

#line 851
    }

#line 858
    return s_4;
}


#line 912
bool vcmIsPureSpecular_0(const Surface_0 thread* s_5)
{
    bool sharpBase_0 = (max(s_5->alphaX_2, s_5->alphaY_1)) < 0.0099999997764825821f;

#line 914
    bool sharpCoat_0;
    if((s_5->coat_1) <= 0.0f)
    {

#line 915
        sharpCoat_0 = true;

#line 915
    }
    else
    {

#line 915
        sharpCoat_0 = (s_5->coatAlpha_0) < 0.0099999997764825821f;

#line 915
    }

#line 915
    bool noDiffuse_0;
    if((s_5->metallic_4) >= 0.99900001287460327f)
    {

#line 916
        noDiffuse_0 = true;

#line 916
    }
    else
    {

#line 916
        noDiffuse_0 = (s_5->transmission_3) >= 0.99900001287460327f;

#line 916
    }
    bool noSheen_0 = (s_5->sheenP_0) <= 9.9999997473787516e-05f;
    if(sharpBase_0)
    {
    }
    else
    {

#line 918
        sharpCoat_0 = false;

#line 918
    }

#line 918
    if(sharpCoat_0)
    {

#line 918
        sharpCoat_0 = noDiffuse_0;

#line 918
    }
    else
    {

#line 918
        sharpCoat_0 = false;

#line 918
    }

#line 918
    if(sharpCoat_0)
    {

#line 918
        sharpCoat_0 = noSheen_0;

#line 918
    }
    else
    {

#line 918
        sharpCoat_0 = false;

#line 918
    }

#line 918
    return sharpCoat_0;
}


#line 329
bool vcmGuideEnabled_0(KernelContext_0 thread* kernelContext_34)
{

#line 329
    return (kernelContext_34->vcmParams_0[int(3)] & 8U) != 0U;
}


#line 89
float4 vcmLoadCaster_0(uint ci_0, KernelContext_0 thread* kernelContext_35)
{
    uint o_4 = kernelContext_35->vcmParams_0[int(19)] + ci_0 * 4U;
    return float4(kernelContext_35->vcmLightWeights_0[o_4], kernelContext_35->vcmLightWeights_0[o_4 + 1U], kernelContext_35->vcmLightWeights_0[o_4 + 2U], kernelContext_35->vcmLightWeights_0[o_4 + 3U]);
}


#line 294
float vcmDirLightPosPdf_0(float3 worldPos_0, float3 lightDir_0, KernelContext_0 thread* kernelContext_36)
{

#line 294
    float _S261 = vpf_0(4U, kernelContext_36);

#line 294
    float _S262 = vpf_0(5U, kernelContext_36);

#line 294
    float _S263 = vpf_0(6U, kernelContext_36);

    float3 sceneCenter_0 = float3(_S261, _S262, _S263);

#line 296
    float _S264 = vpf_0(7U, kernelContext_36);

    float fullDiskPdf_0 = 1.0f / (3.1415927410125732f * _S264 * _S264);

#line 298
    bool _S265 = vcmGuideEnabled_0(kernelContext_36);

#line 298
    uint casterCount_0;
    if(_S265)
    {

#line 299
        casterCount_0 = kernelContext_36->vcmParams_0[int(20)];

#line 299
    }
    else
    {

#line 299
        casterCount_0 = 0U;

#line 299
    }
    if(casterCount_0 == 0U)
    {

#line 301
        return fullDiskPdf_0;
    }
    float3 dScene_0 = worldPos_0 - sceneCenter_0;
    float3 perpScene_0 = dScene_0 - lightDir_0 * float3(dot(dScene_0, lightDir_0)) ;

#line 304
    float pdf_0;
    if((dot(perpScene_0, perpScene_0)) <= (_S264 * _S264))
    {

#line 305
        pdf_0 = 0.5f * fullDiskPdf_0;

#line 305
    }
    else
    {

#line 305
        pdf_0 = 0.0f;

#line 305
    }

#line 305
    uint ci_1 = 0U;

#line 305
    float casterPdfSum_0 = 0.0f;


    for(;;)
    {

#line 308
        if(ci_1 < casterCount_0)
        {
        }
        else
        {

#line 308
            break;
        }

#line 308
        float4 _S266 = vcmLoadCaster_0(ci_1, kernelContext_36);


        float3 dC_0 = worldPos_0 - _S266.xyz;
        float3 perpC_0 = dC_0 - lightDir_0 * float3(dot(dC_0, lightDir_0)) ;
        float _S267 = _S266.w;

#line 313
        if((dot(perpC_0, perpC_0)) <= (_S267 * _S267))
        {

#line 313
            casterPdfSum_0 = casterPdfSum_0 + 1.0f / (3.1415927410125732f * _S267 * _S267);

#line 313
        }

#line 308
        ci_1 = ci_1 + 1U;

#line 308
    }

#line 317
    return pdf_0 + 0.5f * (casterPdfSum_0 / float(casterCount_0));
}


#line 364 "shaders/include/pt_core.slang"
float iesFactor_0(uint po_0, float3 d_5, KernelContext_0 thread* kernelContext_37)
{
    float _S268 = dot(d_5, float3((as_type<float>((kernelContext_37->lights_0[po_0]))), (as_type<float>((kernelContext_37->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_37->lights_0[po_0 + 2U])))));
    float _S269 = dot(d_5, float3((as_type<float>((kernelContext_37->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_37->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_37->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_5, float3((as_type<float>((kernelContext_37->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_37->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_37->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 369
    float ph_0;
    if((abs(_S268) + abs(_S269)) > 1.00000001168609742e-07f)
    {

#line 370
        ph_0 = degrees_0(atan2(_S269, _S268));

#line 370
    }
    else
    {

#line 370
        ph_0 = 0.0f;

#line 370
    }
    if(ph_0 < 0.0f)
    {

#line 371
        ph_0 = ph_0 + 360.0f;

#line 371
    }

    uint _S270 = min(uint(th_0), 179U);
    uint _S271 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S270);

    uint t_2 = po_0 + 9U;
    uint _S272 = t_2 + _S271 * 181U + _S270;
    uint _S273 = t_2 + (_S271 + 1U) * 181U + _S270;
    return mix(mix((as_type<float>((kernelContext_37->lights_0[_S272]))), (as_type<float>((kernelContext_37->lights_0[_S272 + 1U]))), ft_0), mix((as_type<float>((kernelContext_37->lights_0[_S273]))), (as_type<float>((kernelContext_37->lights_0[_S273 + 1U]))), ft_0), ph_0 - float(_S271));
}


#line 215 "shaders/include/vcm_core.slang"
float vcmSpotLightDirPdf_0(float3 lightPos_0, float3 spotAxis_0, float cosOuter_0, float3 dir_5, KernelContext_0 thread* kernelContext_38)
{

    if((dot(spotAxis_0, dir_5)) < cosOuter_0)
    {

#line 219
        return 0.0f;
    }

#line 220
    float unifPdf_0 = 1.0f / (6.2831854820251465f * max(1.0f - cosOuter_0, 9.9999997473787516e-06f));

#line 220
    bool _S274 = vcmGuideEnabled_0(kernelContext_38);

#line 220
    uint casterCount_1;
    if(_S274)
    {

#line 221
        casterCount_1 = kernelContext_38->vcmParams_0[int(20)];

#line 221
    }
    else
    {

#line 221
        casterCount_1 = 0U;

#line 221
    }
    if(casterCount_1 == 0U)
    {

#line 223
        return unifPdf_0;
    }

#line 223
    uint ci_2 = 0U;

#line 223
    float casterPdfSum_1 = 0.0f;


    for(;;)
    {

#line 226
        if(ci_2 < casterCount_1)
        {
        }
        else
        {

#line 226
            break;
        }

#line 226
        float4 _S275 = vcmLoadCaster_0(ci_2, kernelContext_38);


        float3 toC_0 = _S275.xyz - lightPos_0;
        float d2_0 = dot(toC_0, toC_0);
        float _S276 = _S275.w;

#line 231
        float r2_1 = _S276 * _S276;
        if(d2_0 <= (r2_1 * 1.0399999618530273f))
        {

#line 232
            casterPdfSum_1 = casterPdfSum_1 + unifPdf_0;

#line 232
        }
        else
        {

#line 239
            float cosMax_0 = sqrt(max(0.0f, 1.0f - r2_1 / d2_0));

#line 239
            float casterPdfSum_2;
            if((dot(dir_5, toC_0 / float3(sqrt(d2_0)) )) >= cosMax_0)
            {

#line 240
                casterPdfSum_2 = casterPdfSum_1 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_0, 9.99999997475242708e-07f));

#line 240
            }
            else
            {

#line 240
                casterPdfSum_2 = casterPdfSum_1;

#line 240
            }

#line 240
            casterPdfSum_1 = casterPdfSum_2;

#line 232
        }

#line 226
        ci_2 = ci_2 + 1U;

#line 226
    }

#line 244
    return 0.5f * unifPdf_0 + 0.5f * (casterPdfSum_1 / float(casterCount_1));
}


#line 48
uint vcmGuideReadBase_0(KernelContext_0 thread* kernelContext_39)
{

#line 48
    return (kernelContext_39->vcmParams_0[int(2)] & 1U) * 4112U;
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


#line 96
float vcmPointLightDirPdf_0(uint li_0, float3 lightPos_1, float3 dir_7, KernelContext_0 thread* kernelContext_40)
{

#line 96
    bool _S277 = vcmGuideEnabled_0(kernelContext_40);

#line 96
    uint casterCount_2;

    if(_S277)
    {

#line 98
        casterCount_2 = kernelContext_40->vcmParams_0[int(20)];

#line 98
    }
    else
    {

#line 98
        casterCount_2 = 0U;

#line 98
    }
    uint slot_0 = li_0 & 15U;

#line 99
    uint _S278 = vcmGuideReadBase_0(kernelContext_40);

#line 99
    bool _S279 = vcmGuideEnabled_0(kernelContext_40);

#line 99
    bool _S280;

    if(_S279)
    {

#line 101
        _S280 = slot_0 < 14U;

#line 101
    }
    else
    {

#line 101
        _S280 = false;

#line 101
    }

#line 101
    uint histTotal_0;

#line 101
    if(_S280)
    {

#line 101
        histTotal_0 = *(kernelContext_40->vcmGuideHist_0+(_S278 + 4096U + slot_0));

#line 101
    }
    else
    {

#line 101
        histTotal_0 = 0U;

#line 101
    }
    bool hasCasters_0 = casterCount_2 > 0U;
    bool hasHist_0 = histTotal_0 >= 64U;
    if(!hasCasters_0)
    {

#line 104
        _S280 = !hasHist_0;

#line 104
    }
    else
    {

#line 104
        _S280 = false;

#line 104
    }

#line 104
    if(_S280)
    {

#line 105
        return 0.07957746833562851f;
    }

#line 105
    float wCaster_0;

    if(hasCasters_0)
    {

#line 107
        wCaster_0 = 0.5f;

#line 107
    }
    else
    {

#line 107
        wCaster_0 = 0.0f;

#line 107
    }

#line 107
    float wHist_0;
    if(hasHist_0)
    {

#line 108
        if(hasCasters_0)
        {

#line 108
            wHist_0 = 0.25f;

#line 108
        }
        else
        {

#line 108
            wHist_0 = 0.40000000596046448f;

#line 108
        }

#line 108
    }
    else
    {

#line 108
        wHist_0 = 0.0f;

#line 108
    }


    float pdf_1 = (1.0f - wCaster_0 - wHist_0) * 0.07957746833562851f;

#line 111
    float pdf_2;
    if(hasCasters_0)
    {

#line 112
        uint ci_3 = 0U;

#line 112
        pdf_2 = 0.0f;


        for(;;)
        {

#line 115
            if(ci_3 < casterCount_2)
            {
            }
            else
            {

#line 115
                break;
            }

#line 115
            float4 _S281 = vcmLoadCaster_0(ci_3, kernelContext_40);


            float3 toC_1 = _S281.xyz - lightPos_1;
            float d2_1 = dot(toC_1, toC_1);
            float _S282 = _S281.w;

#line 120
            float r2_2 = _S282 * _S282;
            if(d2_1 <= (r2_2 * 1.0399999618530273f))
            {

#line 121
                pdf_2 = pdf_2 + 0.07957746833562851f;

#line 121
            }
            else
            {

#line 128
                float cosMax_1 = sqrt(max(0.0f, 1.0f - r2_2 / d2_1));

#line 128
                float casterPdfSum_3;
                if((dot(dir_7, toC_1 / float3(sqrt(d2_1)) )) >= cosMax_1)
                {

#line 129
                    casterPdfSum_3 = pdf_2 + 1.0f / (6.2831854820251465f * max(1.0f - cosMax_1, 9.99999997475242708e-07f));

#line 129
                }
                else
                {

#line 129
                    casterPdfSum_3 = pdf_2;

#line 129
                }

#line 129
                pdf_2 = casterPdfSum_3;

#line 121
            }

#line 115
            ci_3 = ci_3 + 1U;

#line 115
        }

#line 115
        pdf_2 = pdf_1 + wCaster_0 * (pdf_2 / float(casterCount_2));

#line 112
    }
    else
    {

#line 112
        pdf_2 = pdf_1;

#line 112
    }

#line 135
    if(hasHist_0)
    {

#line 135
        pdf_2 = pdf_2 + wHist_0 * (float(*(kernelContext_40->vcmGuideHist_0+(_S278 + slot_0 * 256U + vcmDirToGuideBin_0(dir_7)))) / float(histTotal_0)) * 20.371831893920898f;

#line 135
    }

#line 141
    return pdf_2;
}


#line 783 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_5, float3 d_6, float tmax_0, KernelContext_0 thread* kernelContext_41)
{

#line 783
    bool _S283;

    if(!alphaCompiled_0)
    {

#line 785
        _S283 = true;

#line 785
    }
    else
    {

#line 785
        _S283 = kernelContext_41->params_0[int(81)] == 0U;

#line 785
    }

#line 785
    if(_S283)
    {
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = o_5;
        (&ray_1)->Direction_0 = d_6;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_41->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 794
            bool _S284 = ((&q_2)->next());

#line 794
            if(_S284)
            {
            }
            else
            {

#line 794
                break;
            }

#line 794
        }
        uint _S285 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 795
        return _S285 == 1U;
    }

#line 795
    uint layer_0 = 0U;

#line 795
    float3 _S286 = o_5;

#line 795
    float _S287 = tmax_0;

    for(;;)
    {

#line 797
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 797
            break;
        }
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = _S286;
        (&ray_2)->Direction_0 = d_6;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S287;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_41->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 806
            bool _S288 = ((&q_3)->next());

#line 806
            if(_S288)
            {
            }
            else
            {

#line 806
                break;
            }

#line 806
        }
        uint _S289 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 807
        if(_S289 != 1U)
        {

#line 808
            return false;
        }

#line 809
        uint _S290 = ((&q_3)->get_committed_instance_id());

#line 809
        uint _S291 = ((&q_3)->get_committed_primitive_id());

#line 809
        float2 _S292 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 809
        float _S293 = opacityAt_0(_S290, _S291, _S292, kernelContext_41);
        if(_S293 >= 1.0f)
        {

#line 811
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S286.x))) * 73856093U) ^ ((as_type<uint>((_S286.y))) * 19349663U)) ^ ((as_type<uint>((_S286.z))) * 83492791U)) ^ ((as_type<uint>((d_6.x))) * 2654435761U)) ^ ((as_type<uint>((d_6.y))) * 40503U)) ^ ((as_type<uint>((d_6.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S293)
        {

#line 820
            return true;
        }

#line 821
        float _S294 = ((&q_3)->get_committed_distance());

#line 821
        float adv_0 = _S294 + 9.9999997473787516e-05f;
        float3 _S295 = _S286 + d_6 * float3(adv_0) ;
        float _S296 = _S287 - adv_0;
        if(_S296 <= 0.0f)
        {

#line 825
            return false;
        }

#line 797
        layer_0 = layer_0 + 1U;

#line 797
        _S286 = _S295;

#line 797
        _S287 = _S296;

#line 797
    }

#line 827
    return true;
}


#line 259
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S297 = h_7.z;

#line 263
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S297 * _S297;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 246
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S298 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S299 = v_5.x;

#line 249
    float _S300 = v_5.y;

#line 249
    return 2.0f * _S298 / (_S298 + sqrt(ax_1 * ax_1 * _S299 * _S299 + ay_1 * ay_1 * _S300 * _S300 + _S298 * _S298));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_8 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_8 * d_8);
}


#line 239
float G1_0(float cosT_0, float alpha_4)
{
    float c2_1 = cosT_0 * cosT_0;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 267
float3 schlick_0(float3 f0_0, float c_4)
{
    float m_0 = 1.0f - saturate(c_4);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 548
float3 multiscatterFactor_0(const Surface_0 thread* s_6, float cosO_3, KernelContext_0 thread* kernelContext_42)
{
    if(kernelContext_42->params_0[int(29)] == 0U)
    {

#line 551
        return float3(1.0f) ;
    }

#line 551
    float3 _S301 = s_6->albedo_4;

#line 551
    float _S302 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_6->alphaX_2 * s_6->alphaX_2 + s_6->alphaY_1 * s_6->alphaY_1)), kernelContext_42);

    return float3(1.0f)  + _S301 * float3((1.0f / max(_S302, 0.05000000074505806f) - 1.0f)) ;
}


#line 597
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_5)
{



    return (2.0f + 1.0f / alpha_5) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_5) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 523
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 607
Lobes_0 evalLobes_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_0, KernelContext_0 thread* kernelContext_43)
{
    float3 hh_0 = normalize(woL_1 + wiL_0);
    float _S303 = max(dot(woL_1, hh_0), 0.0f);

#line 610
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 613
        core_0 = DAniso_0(hh_0, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(woL_1, s_7->alphaX_2, s_7->alphaY_1) * G1Aniso_0(wiL_0, s_7->alphaX_2, s_7->alphaY_1) / (4.0f * woL_1.z);

#line 613
    }
    else
    {

#line 614
        float _S304 = woL_1.z;

#line 614
        core_0 = D_0(hh_0.z, s_7->alpha_2) * G1_0(_S304, s_7->alpha_2) * G1_0(wiL_0.z, s_7->alpha_2) / (4.0f * _S304);

#line 613
    }

#line 613
    float t_3;

    if(transmissionCompiled_0)
    {

#line 615
        t_3 = s_7->transmission_3;

#line 615
    }
    else
    {

#line 615
        t_3 = 0.0f;

#line 615
    }

#line 615
    float3 _S305 = s_7->albedo_4;
    float3 fMetal_0 = schlick_0(s_7->albedo_4, _S303);

#line 616
    float _S306 = s_7->ior_5;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S303, s_7->ior_5)) ;

#line 617
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 618
        fDielTrans_0 = float3(fresnelDielectric_0(_S303, s_7->eta_2)) ;

#line 618
    }
    else
    {

#line 618
        fDielTrans_0 = fDielOpaque_0;

#line 618
    }

#line 618
    bool _S307;
    if(layeredBsdfCompiled_0)
    {

#line 619
        _S307 = (s_7->iridescence_1) > 0.0f;

#line 619
    }
    else
    {

#line 619
        _S307 = false;

#line 619
    }

#line 619
    float3 fMetal_1;

#line 619
    float3 fDielOpaque_1;

#line 619
    if(_S307)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S303, s_7->iridescenceIor_1, s_7->iridescenceThickness_1, _S306, s_7->metallic_4, _S305);
        float3 _S308 = float3(s_7->iridescence_1) ;
        float3 _S309 = mix(fDielOpaque_0, fIrid_0, _S308);
        float3 _S310 = mix(fDielTrans_0, fIrid_0, _S308);

#line 624
        fMetal_1 = mix(fMetal_0, fIrid_0, _S308);

#line 624
        fDielTrans_0 = _S310;

#line 624
        fDielOpaque_1 = _S309;

#line 619
    }
    else
    {

#line 619
        fMetal_1 = fMetal_0;

#line 619
        fDielOpaque_1 = fDielOpaque_0;

#line 619
    }

#line 626
    thread Lobes_0 l_1;

#line 626
    float _S311 = s_7->metallic_4;
    float3 _S312 = float3(s_7->metallic_4)  * fMetal_1;

#line 627
    float _S313 = woL_1.z;

#line 627
    float3 _S314 = multiscatterFactor_0(s_7, _S313, kernelContext_43);
    float _S315 = 1.0f - _S311;

#line 628
    float _S316 = 1.0f - t_3;

#line 627
    (&l_1)->specular_1 = _S312 * _S314 * float3(core_0)  + float3(_S315)  * (float3(t_3)  * fDielTrans_0 * float3(s_7->tComp_0)  + float3(_S316)  * fDielOpaque_1) * float3(core_0) ;

    float _S317 = wiL_0.z;

#line 629
    (&l_1)->diffuse_0 = float3((_S315 * _S316 * (1.0f - s_7->fSelEval_0)))  * _S305 * float3((_S317 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 631
        _S307 = (s_7->sheenP_0) > 0.0f;

#line 631
    }
    else
    {

#line 631
        _S307 = false;

#line 631
    }

#line 631
    if(_S307)
    {

#line 631
        float3 _S318 = float3((1.0f - s_7->sheenP_0)) ;

        (&l_1)->specular_1 = _S318 * (&l_1)->specular_1 + s_7->sheenColor_1 * float3(sheenCore_0(_S313, _S317, hh_0.z, s_7->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S318;

#line 631
    }

#line 636
    if(layeredBsdfCompiled_0)
    {

#line 636
        _S307 = (s_7->coat_1) > 0.0f;

#line 636
    }
    else
    {

#line 636
        _S307 = false;

#line 636
    }

#line 636
    if(_S307)
    {

#line 636
        float3 _S319 = float3((1.0f - s_7->coatAtten_0)) ;



        (&l_1)->specular_1 = _S319 * (&l_1)->specular_1 + float3((s_7->coat_1 * fresnelDielectric_0(_S303, 1.5f) * (D_0(hh_0.z, s_7->coatAlpha_0) * G1_0(_S313, s_7->coatAlpha_0) * G1_0(_S317, s_7->coatAlpha_0) / (4.0f * _S313)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S319;

#line 636
    }

#line 643
    return l_1;
}


#line 741
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_2, float3 wiL_1)
{
    float3 hh_1 = normalize(woL_2 + wiL_1);
    float _S320 = max(dot(woL_2, hh_1), 0.0f);

#line 744
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 746
        spec_0 = G1Aniso_0(woL_2, s_8->alphaX_2, s_8->alphaY_1) * DAniso_0(hh_1, s_8->alphaX_2, s_8->alphaY_1) / (4.0f * woL_2.z);

#line 746
    }
    else
    {

#line 747
        float _S321 = woL_2.z;

#line 747
        spec_0 = G1_0(_S321, s_8->alpha_2) * D_0(hh_1.z, s_8->alpha_2) / (4.0f * _S321);

#line 746
    }

#line 746
    float t_4;

    if(transmissionCompiled_0)
    {

#line 748
        t_4 = s_8->transmission_3;

#line 748
    }
    else
    {

#line 748
        t_4 = 0.0f;

#line 748
    }

#line 748
    float _S322 = s_8->metallic_4;
    float _S323 = 1.0f - s_8->metallic_4;

#line 749
    float q_4;

#line 749
    if(transmissionCompiled_0)
    {

#line 749
        q_4 = fresnelDielectric_0(_S320, s_8->eta_2);

#line 749
    }
    else
    {

#line 749
        q_4 = 0.0f;

#line 749
    }

#line 749
    float _S324 = 1.0f - t_4;
    float _S325 = wiL_1.z;
    float q_5 = (_S322 + _S323 * (t_4 * q_4 + _S324 * s_8->fSel_0)) * spec_0 + _S323 * _S324 * (1.0f - s_8->fSel_0) * _S325 / 3.1415927410125732f;

#line 751
    bool _S326;
    if(layeredBsdfCompiled_0)
    {

#line 752
        _S326 = (s_8->sheenP_0) > 0.0f;

#line 752
    }
    else
    {

#line 752
        _S326 = false;

#line 752
    }

#line 752
    if(_S326)
    {

#line 752
        q_4 = (1.0f - s_8->sheenP_0) * q_5 + s_8->sheenP_0 * _S325 / 3.1415927410125732f;

#line 752
    }
    else
    {

#line 752
        q_4 = q_5;

#line 752
    }

    if(layeredBsdfCompiled_0)
    {

#line 754
        _S326 = (s_8->coat_1) > 0.0f;

#line 754
    }
    else
    {

#line 754
        _S326 = false;

#line 754
    }

#line 754
    if(_S326)
    {
        float _S327 = woL_2.z;

#line 756
        q_4 = (1.0f - s_8->coatP_0) * q_4 + s_8->coatP_0 * (G1_0(_S327, s_8->coatAlpha_0) * D_0(hh_1.z, s_8->coatAlpha_0) / (4.0f * _S327));

#line 754
    }

#line 759
    return q_4;
}


#line 706
void Parts_addLight_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_5, float3 cd_0, float3 cs_1, KernelContext_0 thread* kernelContext_44)
{
    if(depth_2 > 0U)
    {

#line 708
        float3 _S328 = clampIndirect_0(depth_2, c_5, kernelContext_44);


        this_2->total_0 = this_2->total_0 + _S328;
        if(lightingCompiled_0)
        {

#line 713
            Parts_file_0(this_2, depth_2, cls_3, _S328);

#line 712
        }

#line 708
    }
    else
    {

#line 717
        this_2->total_0 = this_2->total_0 + c_5;
        if(lightingCompiled_0)
        {
            this_2->directDiffuse_0 = this_2->directDiffuse_0 + cd_0;
            this_2->specular_0 = this_2->specular_0 + cs_1;

#line 718
        }

#line 708
    }

#line 724
    return;
}


#line 385
void addSlot_0(uint pixel_2, uint slot_1, float3 u_2, float3 s_9, float3 wi_0, float lit_0, float r_3, KernelContext_0 thread* kernelContext_45)
{

#line 385
    bool _S329;

    if(any(isnan(u_2)))
    {

#line 387
        _S329 = true;

#line 387
    }
    else
    {

#line 387
        _S329 = any(isinf(u_2));

#line 387
    }

#line 387
    if(_S329)
    {

#line 387
        _S329 = true;

#line 387
    }
    else
    {

#line 387
        _S329 = any(isnan(s_9));

#line 387
    }

#line 387
    if(_S329)
    {

#line 387
        _S329 = true;

#line 387
    }
    else
    {

#line 387
        _S329 = any(isinf(s_9));

#line 387
    }

#line 387
    if(_S329)
    {

#line 388
        return;
    }

#line 389
    uint o_6 = 89U * pixel_2 + 17U + 12U * slot_1;
    float w_4 = lum_0(u_2);
    float wd_0 = w_4 + lum_0(s_9);
    float device* _S330 = kernelContext_45->lighting_0+o_6;

#line 392
    *_S330 = *_S330 + u_2.x;
    float device* _S331 = kernelContext_45->lighting_0+(o_6 + 1U);

#line 393
    *_S331 = *_S331 + u_2.y;
    float device* _S332 = kernelContext_45->lighting_0+(o_6 + 2U);

#line 394
    *_S332 = *_S332 + u_2.z;
    float device* _S333 = kernelContext_45->lighting_0+(o_6 + 3U);

#line 395
    *_S333 = *_S333 + w_4;
    float device* _S334 = kernelContext_45->lighting_0+(o_6 + 4U);

#line 396
    *_S334 = *_S334 + w_4 * r_3;
    float device* _S335 = kernelContext_45->lighting_0+(o_6 + 5U);

#line 397
    *_S335 = *_S335 + s_9.x;
    float device* _S336 = kernelContext_45->lighting_0+(o_6 + 6U);

#line 398
    *_S336 = *_S336 + s_9.y;
    float device* _S337 = kernelContext_45->lighting_0+(o_6 + 7U);

#line 399
    *_S337 = *_S337 + s_9.z;
    float device* _S338 = kernelContext_45->lighting_0+(o_6 + 8U);

#line 400
    *_S338 = *_S338 + wd_0 * wi_0.x;
    float device* _S339 = kernelContext_45->lighting_0+(o_6 + 9U);

#line 401
    *_S339 = *_S339 + wd_0 * wi_0.y;
    float device* _S340 = kernelContext_45->lighting_0+(o_6 + 10U);

#line 402
    *_S340 = *_S340 + wd_0 * wi_0.z;
    float device* _S341 = kernelContext_45->lighting_0+(o_6 + 11U);

#line 403
    *_S341 = *_S341 + wd_0 * lit_0;
    return;
}


#line 648
float3 evalTransmissive_0(const Surface_0 thread* s_10, float3 woL_3, float3 wiL_2)
{

#line 648
    bool _S342;

    if(!transmissionCompiled_0)
    {

#line 650
        _S342 = true;

#line 650
    }
    else
    {

#line 650
        _S342 = (s_10->transmission_3) <= 0.0f;

#line 650
    }

#line 650
    if(_S342)
    {

#line 650
        _S342 = true;

#line 650
    }
    else
    {

#line 650
        _S342 = (s_10->metallic_4) >= 1.0f;

#line 650
    }

#line 650
    if(_S342)
    {

#line 650
        _S342 = true;

#line 650
    }
    else
    {

#line 650
        _S342 = (s_10->alpha_2) < 0.0020000000949949026f;

#line 650
    }

#line 650
    if(_S342)
    {

#line 650
        _S342 = true;

#line 650
    }
    else
    {

#line 650
        _S342 = (wiL_2.z) >= 0.0f;

#line 650
    }

#line 650
    if(_S342)
    {

#line 651
        return float3(0.0f) ;
    }

#line 651
    float _S343 = s_10->eta_2;
    if((abs(s_10->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 653
        return float3(0.0f) ;
    }

#line 654
    float3 ht_0 = - (woL_3 + float3(_S343)  * wiL_2);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 657
        return float3(0.0f) ;
    }

#line 658
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 658
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 659
        ht_2 = - ht_1;

#line 659
    }
    else
    {

#line 659
        ht_2 = ht_1;

#line 659
    }

    float vh_0 = dot(woL_3, ht_2);
    float lh_0 = dot(wiL_2, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 663
        _S342 = true;

#line 663
    }
    else
    {

#line 663
        _S342 = lh_0 >= 0.0f;

#line 663
    }

#line 663
    if(_S342)
    {

#line 664
        return float3(0.0f) ;
    }

#line 665
    float denom_0 = vh_0 + _S343 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 668
        return float3(0.0f) ;
    }

#line 669
    float F_0 = fresnelDielectric_0(vh_0, _S343);

#line 669
    float dg_0;

    if(layeredBsdfCompiled_0)
    {

#line 671
        dg_0 = DAniso_0(ht_2, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(woL_3, s_10->alphaX_2, s_10->alphaY_1) * G1Aniso_0(wiL_2, s_10->alphaX_2, s_10->alphaY_1);

#line 671
    }
    else
    {

#line 671
        dg_0 = D_0(ht_2.z, s_10->alpha_2) * G1_0(woL_3.z, s_10->alpha_2) * G1_0(abs(wiL_2.z), s_10->alpha_2);

#line 671
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_0) / denom2_0;
    float _S344 = (1.0f - s_10->metallic_4) * s_10->transmission_3;
    if(layeredBsdfCompiled_0)
    {

#line 675
        dg_0 = (1.0f - s_10->sheenP_0) * (1.0f - s_10->coatAtten_0);

#line 675
    }
    else
    {

#line 675
        dg_0 = 1.0f;

#line 675
    }
    return s_10->albedo_4 * float3((_S344 * dg_0 * s_10->tComp_0 * btdfCos_0)) ;
}


#line 464
uint sampleAlias_0(float device* table_0, uint base_1, uint n_6, float u_3)
{
    float x_6 = u_3 * float(n_6);
    uint _S345 = min(uint(x_6), n_6 - 1U);

    uint _S346 = base_1 + 2U * _S345;

#line 469
    uint _S347;

#line 469
    if((x_6 - float(_S345)) < table_0[_S346])
    {

#line 469
        _S347 = _S345;

#line 469
    }
    else
    {

#line 469
        _S347 = (as_type<uint>((table_0[_S346 + 1U])));

#line 469
    }

#line 469
    return _S347;
}

float3 envSample_0(float u1_1, float u2_1, float u3_0, float u4_0, float thread* pdf_3, float3 thread* le_2, KernelContext_0 thread* kernelContext_46)
{
    uint w_5 = kernelContext_46->params_0[int(24)];
    uint h_8 = kernelContext_46->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_46->envMarginal_0, 0U, h_8, u1_1);
    uint i_7 = sampleAlias_0(kernelContext_46->envCond_0, j_4 * w_5 * 2U, w_5, u2_1);
    float phi_2 = ((float(i_7) + u3_0) / float(w_5) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 480
    float3 _S348 = envTexel_0(i_7, j_4, kernelContext_46);
    *le_2 = _S348;
    float _S349 = lum_0(_S348);

#line 482
    float _S350 = pf_0(26U, kernelContext_46);

#line 482
    *pdf_3 = _S349 * _S350;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 400 "shaders/include/vcm_core.slang"
float2 vcmUnpackHalf2_0(uint u_4)
{
    return float2((float(as_type<half>((ushort)((u_4 & 65535U))))), (float(as_type<half>((ushort)((u_4 >> 16U))))));
}


#line 414
struct VcmLightVertex_0
{
    float3 pos_1;
    uint pathLen_3;
    uint flags_1;
    uint matIdx_2;
    float4 thr_2;
    float dVCM_1;
    float dVC_0;
    float dVM_1;
    float lambdaHero_1;
    float3 wo_2;
    float3 ns_3;
    float3 ng_5;
    float3 albedo_5;
    float rough_3;
    float metallic_5;
    float ior_6;
    float coat_2;
    float coatRough_1;
    uint guideKey_1;
};


#line 499
VcmLightVertex_0 vcmLoadLightVertex_0(uint idx_2, KernelContext_0 thread* kernelContext_47)
{
    uint o_7 = idx_2 * 20U;
    thread VcmLightVertex_0 v_6;
    (&v_6)->pos_1 = float3((as_type<float>((*(kernelContext_47->vcmLightVerts_0+o_7)))), (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 1U))))), (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 2U))))));
    uint device* _S351 = kernelContext_47->vcmLightVerts_0+(o_7 + 3U);
    (&v_6)->pathLen_3 = (*_S351) & 255U;
    (&v_6)->flags_1 = ((*_S351) >> 8U) & 255U;
    (&v_6)->matIdx_2 = (*_S351) >> 16U;
    (&v_6)->thr_2 = float4((as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 4U))))), (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 5U))))), (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 6U))))), (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 7U))))));

#line 514
    (&v_6)->dVCM_1 = (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 8U)))));
    (&v_6)->dVC_0 = (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 9U)))));
    (&v_6)->dVM_1 = (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 10U)))));
    (&v_6)->lambdaHero_1 = (as_type<float>((*(kernelContext_47->vcmLightVerts_0+(o_7 + 11U)))));
    (&v_6)->wo_2 = vcmOctDecode_0(*(kernelContext_47->vcmLightVerts_0+(o_7 + 12U)));
    (&v_6)->ns_3 = vcmOctDecode_0(*(kernelContext_47->vcmLightVerts_0+(o_7 + 13U)));
    (&v_6)->ng_5 = vcmOctDecode_0(*(kernelContext_47->vcmLightVerts_0+(o_7 + 14U)));
    float2 rg_0 = vcmUnpackHalf2_0(*(kernelContext_47->vcmLightVerts_0+(o_7 + 15U)));
    float2 br_0 = vcmUnpackHalf2_0(*(kernelContext_47->vcmLightVerts_0+(o_7 + 16U)));
    float2 mi_2 = vcmUnpackHalf2_0(*(kernelContext_47->vcmLightVerts_0+(o_7 + 17U)));
    float2 cc_0 = vcmUnpackHalf2_0(*(kernelContext_47->vcmLightVerts_0+(o_7 + 18U)));
    (&v_6)->albedo_5 = float3(rg_0.x, rg_0.y, br_0.x);
    (&v_6)->rough_3 = br_0.y;
    (&v_6)->metallic_5 = mi_2.x;
    (&v_6)->ior_6 = mi_2.y;
    (&v_6)->coat_2 = cc_0.x;
    (&v_6)->coatRough_1 = cc_0.y;
    (&v_6)->guideKey_1 = *(kernelContext_47->vcmLightVerts_0+(o_7 + 19U));
    return v_6;
}


#line 679 "shaders/include/pt_core.slang"
float3 evalReflective_0(const Surface_0 thread* s_11, float3 woL_4, float3 wiL_3, KernelContext_0 thread* kernelContext_48)
{

#line 679
    Lobes_0 _S352 = evalLobes_0(s_11, woL_4, wiL_3, kernelContext_48);


    return _S352.specular_1 + _S352.diffuse_0;
}


#line 862 "shaders/include/vcm_core.slang"
Surface_0 vcmMakeLightVertSurface_0(const VcmLightVertex_0 thread* lv_0, float3 woCamW_0, float3 thread* T_2, float3 thread* B_2, float3 thread* woCamL_0, KernelContext_0 thread* kernelContext_49)
{

#line 862
    float3 _S353 = lv_0->ns_3;

    basis_0(lv_0->ns_3, T_2, B_2);
    *woCamL_0 = float3(dot(woCamW_0, *T_2), dot(woCamW_0, *B_2), max(dot(woCamW_0, _S353), 9.9999997473787516e-05f));
    bool outside_3 = ((lv_0->flags_1) & 4U) != 0U;
    uint mi_3 = lv_0->matIdx_2 * 56U;

#line 867
    float _S354 = lv_0->rough_3;
    float _S355 = max(lv_0->rough_3 * lv_0->rough_3, 0.0010000000474974513f);
    float transmission_4 = clamp(kernelContext_49->materials_0[mi_3 + 8U], 0.0f, 1.0f);
    thread Surface_0 s_12;

#line 870
    float3 _S356 = lv_0->albedo_5;
    (&s_12)->albedo_4 = lv_0->albedo_5;

#line 871
    float _S357 = lv_0->metallic_5;
    (&s_12)->metallic_4 = lv_0->metallic_5;
    (&s_12)->alpha_2 = _S355;
    (&s_12)->alphaX_2 = _S355;
    (&s_12)->alphaY_1 = _S355;
    (&s_12)->transmission_3 = transmission_4;

#line 876
    float _S358 = lv_0->ior_6;
    (&s_12)->ior_5 = lv_0->ior_6;

#line 877
    float _S359;
    if(outside_3)
    {

#line 878
        _S359 = _S358;

#line 878
    }
    else
    {

#line 878
        _S359 = 1.0f / _S358;

#line 878
    }

#line 878
    (&s_12)->eta_2 = _S359;
    (&s_12)->fSel_0 = fresnelDielectric_0((*woCamL_0).z, _S358);

#line 879
    bool _S360;
    if(kernelContext_49->params_0[int(29)] != 0U)
    {

#line 880
        _S360 = transmission_4 < 1.0f;

#line 880
    }
    else
    {

#line 880
        _S360 = false;

#line 880
    }
    if(_S360)
    {

#line 881
        float _S361 = ggxAlbedo_0((*woCamL_0).z, _S355, kernelContext_49);

#line 881
        _S359 = (&s_12)->fSel_0 * _S361;

#line 881
    }
    else
    {

#line 881
        _S359 = (&s_12)->fSel_0;

#line 881
    }

#line 880
    (&s_12)->fSelEval_0 = _S359;


    (&s_12)->tComp_0 = 1.0f;
    if(kernelContext_49->params_0[int(29)] != 0U)
    {

#line 884
        _S360 = transmission_4 > 0.0f;

#line 884
    }
    else
    {

#line 884
        _S360 = false;

#line 884
    }

#line 884
    if(_S360)
    {

#line 884
        _S360 = _S354 > 0.0f;

#line 884
    }
    else
    {

#line 884
        _S360 = false;

#line 884
    }

#line 884
    if(_S360)
    {

#line 884
        float _S362 = dielectricAlbedo_0((*woCamL_0).z, _S354, _S358, outside_3, kernelContext_49);
        (&s_12)->tComp_0 = 1.0f / max(_S362, 0.10000000149011612f);

#line 884
    }

    (&s_12)->coat_1 = lv_0->coat_2;
    (&s_12)->coatAlpha_0 = max(lv_0->coatRough_1 * lv_0->coatRough_1, 0.0010000000474974513f);

    (&s_12)->coatP_0 = lv_0->coat_2 * fresnelDielectric_0((*woCamL_0).z, 1.5f);
    if(kernelContext_49->params_0[int(29)] != 0U)
    {

#line 890
        _S360 = ((&s_12)->coat_1) > 0.0f;

#line 890
    }
    else
    {

#line 890
        _S360 = false;

#line 890
    }
    if(_S360)
    {

#line 891
        float _S363 = ggxAlbedo_0((*woCamL_0).z, (&s_12)->coatAlpha_0, kernelContext_49);

#line 891
        _S359 = (&s_12)->coatP_0 * _S363;

#line 891
    }
    else
    {

#line 891
        _S359 = (&s_12)->coatP_0;

#line 891
    }

#line 890
    (&s_12)->coatAtten_0 = _S359;

#line 890
    float3 _S364;


    if(outside_3)
    {

#line 893
        _S364 = float3(kernelContext_49->materials_0[mi_3 + 18U], kernelContext_49->materials_0[mi_3 + 19U], kernelContext_49->materials_0[mi_3 + 20U]);

#line 893
    }
    else
    {

#line 893
        _S364 = float3(0.0f) ;

#line 893
    }

#line 893
    (&s_12)->sheenColor_1 = _S364;
    float _S365 = max(_S364.x, max(_S364.y, _S364.z));
    float _S366 = max(kernelContext_49->materials_0[mi_3 + 17U], 0.070000000298023224f);
    (&s_12)->sheenAlpha_0 = _S366 * _S366;
    if(_S365 > 0.0f)
    {

#line 897
        float _S367 = sheenAlbedo_0((*woCamL_0).z, _S366, kernelContext_49);

#line 897
        _S359 = _S365 * _S367;

#line 897
    }
    else
    {

#line 897
        _S359 = 0.0f;

#line 897
    }

#line 897
    (&s_12)->sheenP_0 = _S359;
    if(outside_3)
    {

#line 898
        _S359 = clamp(kernelContext_49->materials_0[mi_3 + 42U], 0.0f, 1.0f);

#line 898
    }
    else
    {

#line 898
        _S359 = 0.0f;

#line 898
    }

#line 898
    (&s_12)->iridescence_1 = _S359;
    (&s_12)->iridescenceIor_1 = max(kernelContext_49->materials_0[mi_3 + 43U], 1.0f);
    (&s_12)->iridescenceThickness_1 = kernelContext_49->materials_0[mi_3 + 45U];
    if(_S359 > 0.0f)
    {

#line 901
        _S360 = _S357 < 1.0f;

#line 901
    }
    else
    {

#line 901
        _S360 = false;

#line 901
    }

#line 901
    if(_S360)
    {

#line 901
        _S360 = transmission_4 < 1.0f;

#line 901
    }
    else
    {

#line 901
        _S360 = false;

#line 901
    }

#line 901
    if(_S360)
    {
        float3 fIridV_1 = evalThinFilmFresnelRgb_0((*woCamL_0).z, (&s_12)->iridescenceIor_1, (&s_12)->iridescenceThickness_1, _S358, 0.0f, _S356);

        (&s_12)->fSel_0 = mix((&s_12)->fSel_0, clamp(max(fIridV_1.x, max(fIridV_1.y, fIridV_1.z)), 0.019999999552965164f, 0.99000000953674316f), (&s_12)->iridescence_1);
        if(kernelContext_49->params_0[int(29)] != 0U)
        {

#line 906
            float _S368 = ggxAlbedo_0((*woCamL_0).z, _S355, kernelContext_49);

#line 906
            _S359 = (&s_12)->fSel_0 * _S368;

#line 906
        }
        else
        {

#line 906
            _S359 = (&s_12)->fSel_0;

#line 906
        }

#line 906
        (&s_12)->fSelEval_0 = _S359;

#line 901
    }

#line 908
    return s_12;
}


#line 49
uint vcmGuideWriteBase_0(KernelContext_0 thread* kernelContext_50)
{

#line 49
    return ((kernelContext_50->vcmParams_0[int(2)] + 1U) & 1U) * 4112U;
}


#line 71
void vcmRecordGuideFeedback_0(uint guideKey_2, float3 contrib_0, KernelContext_0 thread* kernelContext_51)
{

#line 71
    bool _S369 = vcmGuideEnabled_0(kernelContext_51);

#line 71
    bool _S370;



    if(!_S369)
    {

#line 75
        _S370 = true;

#line 75
    }
    else
    {

#line 75
        _S370 = kernelContext_51->vcmParams_0[int(2)] >= 32U;

#line 75
    }

#line 75
    if(_S370)
    {

#line 76
        return;
    }

#line 77
    uint slot_2 = guideKey_2 >> 16U;
    if(slot_2 >= 14U)
    {

#line 79
        return;
    }

#line 80
    float l_2 = lum_0(contrib_0);
    if(l_2 <= 9.99999997475242708e-07f)
    {

#line 81
        _S370 = true;

#line 81
    }
    else
    {

#line 81
        _S370 = isnan(l_2);

#line 81
    }

#line 81
    if(_S370)
    {

#line 81
        _S370 = true;

#line 81
    }
    else
    {

#line 81
        _S370 = isinf(l_2);

#line 81
    }

#line 81
    if(_S370)
    {

#line 82
        return;
    }

#line 83
    uint bin_0 = guideKey_2 & 255U;
    uint score_0 = clamp(uint(l_2 * 32.0f) + 1U, 1U, 512U);

#line 84
    uint _S371 = vcmGuideWriteBase_0(kernelContext_51);
    uint _S372 = atomic_fetch_add_explicit(((atomic_uint device*)(kernelContext_51->vcmGuideHist_0+(_S371 + slot_2 * 256U + bin_0))), score_0, memory_order_relaxed);
    return;
}


#line 296 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_3, float ax_2, float ay_2, float u1_2, float u2_2)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_3.x, ay_2 * wo_3.y, wo_3.z));
    float _S373 = vh_1.x;

#line 299
    float _S374 = vh_1.y;

#line 299
    float lensq_0 = _S373 * _S373 + _S374 * _S374;

#line 299
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 300
        t1_1 = float3(- _S374, _S373, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 300
    }
    else
    {

#line 300
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 300
    }

    float r_4 = sqrt(u1_2);
    float phi_3 = 6.2831854820251465f * u2_2;
    float a_5 = r_4 * cos(phi_3);

    float s_13 = 0.5f * (1.0f + vh_1.z);
    float _S375 = 1.0f - a_5 * a_5;

#line 307
    float b_1 = (1.0f - s_13) * sqrt(_S375) + s_13 * (r_4 * sin(phi_3));
    float3 nh_0 = float3(a_5)  * t1_1 + float3(b_1)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S375 - b_1 * b_1)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_4, float alpha_6, float u1_3, float u2_3)
{
    return sampleVndfAniso_0(wo_4, alpha_6, alpha_6, u1_3, u2_3);
}


#line 232
float3 cosineLocal_0(float u1_4, float u2_4)
{
    float r_5 = sqrt(u1_4);
    float phi_4 = 6.2831854820251465f * u2_4;
    return float3(r_5 * cos(phi_4), r_5 * sin(phi_4), sqrt(max(0.0f, 1.0f - u1_4)));
}


#line 923 "shaders/include/vcm_core.slang"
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

VcmBsdfSample_0 vcmSampleBsdf_0(const VcmHitInfo_0 thread* hi_2, float3 woW_1, bool isLightPath_0, Rng_0 thread* rng_2, KernelContext_0 thread* kernelContext_52)
{
    float3 _S376 = float3(0.0f) ;

#line 938
    thread VcmBsdfSample_0 res_0;

#line 938
    (&res_0)->ok_0 = false;

#line 938
    (&res_0)->wiWorld_0 = _S376;

#line 938
    (&res_0)->weight_0 = _S376;

#line 938
    (&res_0)->pdfFwd_0 = 0.0f;

#line 938
    (&res_0)->pdfRev_0 = 0.0f;

#line 938
    (&res_0)->cosOut_1 = 0.0f;

#line 938
    (&res_0)->isDelta_0 = false;

#line 938
    (&res_0)->refracted_0 = false;

#line 938
    (&res_0)->lobeCls_0 = 0U;
    thread float3 woL_5;

#line 939
    Surface_0 _S377 = vcmMakeSurface_0(hi_2, woW_1, &woL_5, kernelContext_52);

    float coatF_0 = fresnelDielectric_0(woL_5.z, 1.5f);
    float coatBaseScale_0 = (1.0f - _S377.coatAtten_0) / max(1.0f - _S377.coatP_0, 9.9999997473787516e-05f);
    float diffMsScale_0 = (1.0f - _S377.fSelEval_0) / max(1.0f - _S377.fSel_0, 9.9999997473787516e-05f);

#line 943
    float uc_0;

    if((_S377.coat_1) > 0.0f)
    {

#line 945
        float _S378 = Rng_next_0(rng_2);

#line 945
        uc_0 = _S378;

#line 945
    }
    else
    {

#line 945
        uc_0 = 1.0f;

#line 945
    }

#line 945
    float us_0;
    if((_S377.sheenP_0) > 0.0f)
    {

#line 946
        float _S379 = Rng_next_0(rng_2);

#line 946
        us_0 = _S379;

#line 946
    }
    else
    {

#line 946
        us_0 = 1.0f;

#line 946
    }
    float lobe_0 = Rng_next_0(rng_2);
    float u1_5 = Rng_next_0(rng_2);
    float u2_5 = Rng_next_0(rng_2);
    float u3_1 = Rng_next_0(rng_2);

#line 950
    float pdfFwd_1;

#line 950
    float3 wiL_4;

#line 950
    float3 w_6;

#line 950
    bool ok_1;

#line 950
    bool refracted_1;

#line 950
    uint lobeCls_1;

#line 958
    if(uc_0 < (_S377.coatP_0))
    {
        float3 h_9 = sampleVndf_0(woL_5, _S377.coatAlpha_0, u1_5, u2_5);
        float woh_0 = dot(woL_5, h_9);
        float3 wiL_5 = float3((2.0f * woh_0))  * h_9 - woL_5;
        float _S380 = wiL_5.z;
        float3 _S381 = float3((fresnelDielectric_0(woh_0, 1.5f) / max(coatF_0, 9.9999997473787516e-06f) * G1_0(max(_S380, 0.0f), _S377.coatAlpha_0))) ;

#line 964
        ok_1 = _S380 > 0.0f;

#line 964
        wiL_4 = wiL_5;

#line 964
        refracted_1 = false;

#line 964
        lobeCls_1 = 1U;

#line 964
        w_6 = _S381;

#line 958
    }
    else
    {

#line 966
        if(us_0 < (_S377.sheenP_0))
        {
            float3 wiL_6 = cosineLocal_0(u1_5, u2_5);

            float _S382 = wiL_6.z;

#line 970
            float3 _S383 = _S377.sheenColor_1 * float3(sheenCore_0(woL_5.z, _S382, normalize(woL_5 + wiL_6).z, _S377.sheenAlpha_0))  * float3(3.1415927410125732f)  / float3(max(_S382 * _S377.sheenP_0, 9.99999997475242708e-07f))  * float3(coatBaseScale_0) ;

#line 970
            ok_1 = true;

#line 970
            wiL_4 = wiL_6;

#line 970
            refracted_1 = false;

#line 970
            lobeCls_1 = 1U;

#line 970
            w_6 = _S383;

#line 966
        }
        else
        {



            if(lobe_0 < (_S377.metallic_4))
            {
                float3 h_10 = sampleVndfAniso_0(woL_5, _S377.alphaX_2, _S377.alphaY_1, u1_5, u2_5);
                float woh_1 = dot(woL_5, h_10);
                float3 wiL_7 = float3((2.0f * woh_1))  * h_10 - woL_5;
                bool _S384 = (wiL_7.z) > 0.0f;
                float3 fM_0 = schlick_0(_S377.albedo_4, woh_1);
                if((_S377.iridescence_1) > 0.0f)
                {

#line 979
                    wiL_4 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_1, _S377.iridescenceIor_1, _S377.iridescenceThickness_1, _S377.ior_5, 1.0f, _S377.albedo_4), float3(_S377.iridescence_1) );

#line 979
                }
                else
                {

#line 979
                    wiL_4 = fM_0;

#line 979
                }

                float _S385 = woL_5.z;

#line 981
                thread Surface_0 _S386 = _S377;

#line 981
                float3 _S387 = multiscatterFactor_0(&_S386, _S385, kernelContext_52);

#line 981
                float3 _S388 = wiL_4 * _S387 * float3(G1Aniso_0(wiL_7, _S377.alphaX_2, _S377.alphaY_1))  * float3(coatBaseScale_0) ;

#line 981
                ok_1 = _S384;

#line 981
                wiL_4 = wiL_7;

#line 981
                refracted_1 = false;

#line 981
                lobeCls_1 = 1U;

#line 981
                w_6 = _S388;

#line 972
            }
            else
            {

#line 983
                if(lobe_0 < (_S377.metallic_4 + (1.0f - _S377.metallic_4) * _S377.transmission_3))
                {
                    float3 h_11 = sampleVndfAniso_0(woL_5, _S377.alphaX_2, _S377.alphaY_1, u1_5, u2_5);
                    float woh_2 = dot(woL_5, h_11);
                    float fDie_0 = fresnelDielectric_0(woh_2, _S377.eta_2);

                    if((_S377.iridescence_1) > 0.0f)
                    {

#line 989
                        wiL_4 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_2, _S377.iridescenceIor_1, _S377.iridescenceThickness_1, _S377.ior_5, 0.0f, _S377.albedo_4), float3(_S377.iridescence_1) );

#line 989
                    }
                    else
                    {

#line 989
                        wiL_4 = float3(fDie_0) ;

#line 989
                    }

#line 989
                    float3 w_7;

                    if(u3_1 < fDie_0)
                    {
                        float3 wiL_8 = float3((2.0f * woh_2))  * h_11 - woL_5;

                        float3 _S389 = wiL_4 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((G1Aniso_0(wiL_8, _S377.alphaX_2, _S377.alphaY_1) * _S377.tComp_0 * coatBaseScale_0)) ;

#line 995
                        ok_1 = (wiL_8.z) > 0.0f;

#line 995
                        w_6 = wiL_8;

#line 995
                        refracted_1 = false;

#line 995
                        lobeCls_1 = 1U;

#line 995
                        w_7 = _S389;

#line 991
                    }
                    else
                    {

#line 999
                        float r_6 = 1.0f / _S377.eta_2;
                        float _S390 = r_6 * r_6;

#line 1000
                        float k_2 = 1.0f - _S390 * (1.0f - woh_2 * woh_2);
                        float3 wiL_9 = - woL_5 * float3(r_6)  + float3((r_6 * woh_2 - sqrt(max(k_2, 0.0f))))  * h_11;
                        if((wiL_9.z) < 0.0f)
                        {

#line 1002
                            ok_1 = k_2 > 0.0f;

#line 1002
                        }
                        else
                        {

#line 1002
                            ok_1 = false;

#line 1002
                        }

#line 1007
                        if(isLightPath_0)
                        {

#line 1007
                            pdfFwd_1 = 1.0f;

#line 1007
                        }
                        else
                        {

#line 1007
                            pdfFwd_1 = _S390;

#line 1007
                        }
                        float3 _S391 = _S377.albedo_4 * ((float3(1.0f)  - wiL_4) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((G1Aniso_0(wiL_9, _S377.alphaX_2, _S377.alphaY_1) * pdfFwd_1 * _S377.tComp_0 * coatBaseScale_0)) ;

#line 1008
                        w_6 = wiL_9;

#line 1008
                        refracted_1 = true;

#line 1008
                        lobeCls_1 = 2U;

#line 1008
                        w_7 = _S391;

#line 991
                    }

#line 991
                    wiL_4 = w_6;

#line 991
                    w_6 = w_7;

#line 983
                }
                else
                {

#line 1011
                    if(u3_1 < (_S377.fSel_0))
                    {
                        float3 h_12 = sampleVndfAniso_0(woL_5, _S377.alphaX_2, _S377.alphaY_1, u1_5, u2_5);
                        float woh_3 = dot(woL_5, h_12);
                        float3 wiL_10 = float3((2.0f * woh_3))  * h_12 - woL_5;
                        bool _S392 = (wiL_10.z) > 0.0f;
                        float3 fD_0 = float3(fresnelDielectric_0(woh_3, _S377.ior_5)) ;
                        if((_S377.iridescence_1) > 0.0f)
                        {

#line 1018
                            wiL_4 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_3, _S377.iridescenceIor_1, _S377.iridescenceThickness_1, _S377.ior_5, 0.0f, _S377.albedo_4), float3(_S377.iridescence_1) );

#line 1018
                        }
                        else
                        {

#line 1018
                            wiL_4 = fD_0;

#line 1018
                        }

                        float3 _S393 = wiL_4 / float3(max(_S377.fSel_0, 9.9999997473787516e-06f))  * float3((G1Aniso_0(wiL_10, _S377.alphaX_2, _S377.alphaY_1) * coatBaseScale_0)) ;

#line 1020
                        ok_1 = _S392;

#line 1020
                        wiL_4 = wiL_10;

#line 1020
                        lobeCls_1 = 1U;

#line 1020
                        w_6 = _S393;

#line 1011
                    }
                    else
                    {

#line 1024
                        float3 _S394 = cosineLocal_0(u1_5, u2_5);
                        float3 _S395 = _S377.albedo_4 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 1025
                        ok_1 = true;

#line 1025
                        wiL_4 = _S394;

#line 1025
                        lobeCls_1 = 0U;

#line 1025
                        w_6 = _S395;

#line 1011
                    }

#line 1011
                    refracted_1 = false;

#line 983
                }

#line 972
            }

#line 966
        }

#line 958
    }

#line 1029
    if(!ok_1)
    {

#line 1030
        return res_0;
    }
    float _S396 = wiL_4.z;

#line 1032
    float3 _S397 = hi_2->n_4;

#line 1032
    float3 wiWorld_1 = normalize(float3(wiL_4.x)  * hi_2->T_0 + float3(wiL_4.y)  * hi_2->B_0 + float3(_S396)  * hi_2->n_4);

#line 1032
    float3 _S398 = hi_2->ng_3;
    float side_0 = dot(wiWorld_1, hi_2->ng_3);
    if(refracted_1)
    {

#line 1034
        ok_1 = side_0 >= 0.0f;

#line 1034
    }
    else
    {

#line 1034
        ok_1 = side_0 <= 0.0f;

#line 1034
    }

#line 1034
    if(ok_1)
    {

#line 1035
        return res_0;
    }

#line 1035
    thread Surface_0 _S399 = _S377;

#line 1035
    bool _S400 = vcmIsPureSpecular_0(&_S399);

#line 1035
    bool isDelta_1;


    if(refracted_1)
    {

#line 1038
        isDelta_1 = true;

#line 1038
    }
    else
    {

#line 1038
        isDelta_1 = _S400;

#line 1038
    }
    float _S401 = max(abs(_S396), 9.9999997473787516e-05f);

#line 1039
    float pdfRev_1;



    if(!isDelta_1)
    {

#line 1043
        thread Surface_0 _S402 = _S377;

#line 1043
        float _S403 = reflectivePdf_0(&_S402, woL_5, wiL_4);

        float _S404 = max(_S403, 9.99999997475242708e-07f);
        thread float3 revWoL_0;

#line 1046
        Surface_0 _S405 = vcmMakeSurface_0(hi_2, wiWorld_1, &revWoL_0, kernelContext_52);

#line 1046
        thread Surface_0 _S406 = _S405;

#line 1046
        float _S407 = reflectivePdf_0(&_S406, revWoL_0, woL_5);

        float _S408 = max(_S407, 9.99999997475242708e-07f);

        if(isLightPath_0)
        {

#line 1050
            thread Surface_0 _S409 = _S405;

#line 1050
            float3 _S410 = evalReflective_0(&_S409, revWoL_0, woL_5, kernelContext_52);

#line 1050
            w_6 = _S410 / float3(_S404)  * float3((abs(side_0) / max(abs(dot(woW_1, _S398)), 9.9999997473787516e-05f))) ;

#line 1050
        }

#line 1050
        pdfFwd_1 = _S404;

#line 1050
        pdfRev_1 = _S408;

#line 1043
    }
    else
    {

#line 1060
        if(isLightPath_0)
        {

#line 1060
            w_6 = w_6 * float3(clamp(abs(dot(woW_1, _S397)) * abs(side_0) / max(abs(dot(woW_1, _S398)) * abs(dot(wiWorld_1, _S397)), 9.9999997473787516e-05f), 0.0f, 4.0f)) ;

#line 1060
        }

#line 1060
        pdfFwd_1 = 1.0f;

#line 1060
        pdfRev_1 = 1.0f;

#line 1043
    }

#line 1069
    (&res_0)->ok_0 = true;
    (&res_0)->wiWorld_0 = wiWorld_1;
    (&res_0)->weight_0 = w_6;
    (&res_0)->pdfFwd_0 = pdfFwd_1;
    (&res_0)->pdfRev_0 = pdfRev_1;
    (&res_0)->cosOut_1 = _S401;
    (&res_0)->isDelta_0 = isDelta_1;
    (&res_0)->refracted_0 = refracted_1;
    (&res_0)->lobeCls_0 = lobeCls_1;
    return res_0;
}


#line 1091
float3 vcmBeerLambertSigmaA_0(float3 volAbs_1, float volDensity_1)
{
    return - log(max(volAbs_1, float3(0.0020000000949949026f) )) * float3(volDensity_1) ;
}


#line 406
struct VcmMisState_0
{
    float dVCM_2;
    float dVC_1;
    float dVM_2;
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
    bool _S411;

#line 9
    bool _S412;

#line 9
    bool track_1;

#line 9
    float emissionPdfW_1;

#line 9
    float directPdfW_1;

#line 9
    float misWeight_0;

#line 9
    float visTotal_2;

#line 9
    float visLit_2;

#line 9
    float etaHere_0;

#line 9
    thread KernelContext_0 kernelContext_53;

#line 9
    (&kernelContext_53)->params_0 = params_1;

#line 9
    (&kernelContext_53)->vcmParams_0 = vcmParams_1;

#line 9
    (&kernelContext_53)->vcmLightPaths_0 = vcmLightPaths_1;

#line 9
    (&kernelContext_53)->scene_0 = scene_1;

#line 9
    (&kernelContext_53)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_53)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_53)->instances_0 = instances_1;

#line 9
    (&kernelContext_53)->materials_0 = materials_1;

#line 9
    (&kernelContext_53)->indices_0 = indices_1;

#line 9
    (&kernelContext_53)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_53)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_53)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_53)->vcmGridCounts_0 = vcmGridCounts_1;

#line 9
    (&kernelContext_53)->vcmGridSorted_0 = vcmGridSorted_1;

#line 9
    (&kernelContext_53)->vcmLightVerts_0 = vcmLightVerts_1;

#line 9
    (&kernelContext_53)->positions_0 = positions_1;

#line 9
    (&kernelContext_53)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_53)->lights_0 = lights_1;

#line 9
    (&kernelContext_53)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_53)->vcmLightWeights_0 = vcmLightWeights_1;

#line 9
    (&kernelContext_53)->vcmGuideHist_0 = vcmGuideHist_1;

#line 9
    (&kernelContext_53)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_53)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_53)->envCond_0 = envCond_1;

#line 9
    (&kernelContext_53)->accum_0 = accum_1;

    uint w_8 = params_1[int(0)];
    uint h_13 = params_1[int(1)];
    uint _S413 = tid_0.x;

#line 13
    bool lightingOn_0;

#line 13
    if(_S413 >= w_8)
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
    uint _S414 = tid_0.y;

#line 16
    uint pixel_3 = _S414 * w_8 + _S413;
    uint iteration_0 = (&kernelContext_53)->vcmParams_0[int(2)];
    uint _S415 = (&kernelContext_53)->params_0[int(7)];
    uint lightPathCount_0 = (&kernelContext_53)->vcmParams_0[int(0)];

#line 19
    float _S416 = vpf_0(8U, &kernelContext_53);

#line 19
    float _S417 = vpf_0(9U, &kernelContext_53);

#line 19
    float _S418 = vpf_0(10U, &kernelContext_53);

#line 19
    float _S419 = vpf_0(11U, &kernelContext_53);

#line 19
    float _S420 = vpf_0(12U, &kernelContext_53);

#line 19
    float _S421 = vpf_0(13U, &kernelContext_53);

#line 19
    float _S422 = vpf_0(14U, &kernelContext_53);

#line 19
    float _S423 = vpf_0(15U, &kernelContext_53);

#line 28
    uint _S424 = (&kernelContext_53)->vcmParams_0[int(16)];

#line 28
    float _S425 = vpf_0(18U, &kernelContext_53);

#line 28
    float _S426 = vpf_0(24U, &kernelContext_53);

#line 28
    float _S427 = vpf_0(26U, &kernelContext_53);

#line 28
    float _S428 = vpf_0(7U, &kernelContext_53);

#line 28
    bool _S429 = vcmVcEnabled_0(&kernelContext_53);

#line 28
    bool _S430 = vcmVmEnabled_0(&kernelContext_53);

#line 28
    bool _S431 = vcmLtEnabled_0(&kernelContext_53);

#line 36
    if(lightingCompiled_0)
    {

#line 36
        lightingOn_0 = (&kernelContext_53)->params_0[int(28)] != 0U;

#line 36
    }
    else
    {

#line 36
        lightingOn_0 = false;

#line 36
    }

#line 36
    PathState_0 _S432 = generatePathFor_0(_S413, _S414, iteration_0, &kernelContext_53);

#line 42
    float3 _S433 = float3(1.0f) ;
    thread Rng_0 rng_3;
    (&rng_3)->state_0 = _S432.rng_0;

#line 44
    float _S434 = vcmCameraRayPdfW_0(_S432.dir_0, &kernelContext_53);



    thread VcmMisState_0 mis_0;

#line 48
    float pEnvNee_1;
    if(_S431)
    {

#line 49
        pEnvNee_1 = vcmMis_0(float(lightPathCount_0) / max(_S434, 9.999999960041972e-13f));

#line 49
    }
    else
    {

#line 49
        pEnvNee_1 = 0.0f;

#line 49
    }

#line 49
    (&mis_0)->dVCM_2 = pEnvNee_1;
    (&mis_0)->dVC_1 = 0.0f;
    (&mis_0)->dVM_2 = 0.0f;

#line 56
    float3 _S435 = float3(0.0f) ;

#line 63
    thread Parts_0 parts_1;

#line 63
    (&parts_1)->total_0 = _S435;

#line 63
    (&parts_1)->directDiffuse_0 = _S435;

#line 63
    (&parts_1)->indirectDiffuse_0 = _S435;

#line 63
    (&parts_1)->specular_0 = _S435;

#line 63
    (&parts_1)->transmission_0 = _S435;

#line 63
    (&parts_1)->emission_0 = _S435;

#line 69
    bool _S436 = lightPathCount_0 > 0U;

#line 69
    uint pairedPath_0;

#line 69
    if(_S436)
    {

#line 69
        uint _S437 = (pixel_3 ^ (pcg_0(iteration_0 * 2654435769U + 1367130551U))) % lightPathCount_0;

#line 69
        pairedPath_0 = _S437;

#line 69
    }
    else
    {

#line 69
        pairedPath_0 = 0U;

#line 69
    }

#line 69
    bool hasBg_0;
    if(_S429)
    {

#line 70
        hasBg_0 = _S436;

#line 70
    }
    else
    {

#line 70
        hasBg_0 = false;

#line 70
    }

#line 70
    uint _S438;

#line 70
    if(hasBg_0)
    {

#line 70
        _S438 = *((&kernelContext_53)->vcmLightPaths_0+2U * pairedPath_0);

#line 70
    }
    else
    {

#line 70
        _S438 = 0U;

#line 70
    }
    if(_S429)
    {

#line 71
        hasBg_0 = _S436;

#line 71
    }
    else
    {

#line 71
        hasBg_0 = false;

#line 71
    }

#line 71
    if(hasBg_0)
    {

#line 71
        pairedPath_0 = *((&kernelContext_53)->vcmLightPaths_0+(2U * pairedPath_0 + 1U));

#line 71
    }
    else
    {

#line 71
        pairedPath_0 = 0U;

#line 71
    }

    uint emitterCount_1 = (&kernelContext_53)->params_0[int(23)];

#line 73
    float _S439 = pf_0(20U, &kernelContext_53);

#line 73
    float _S440 = pf_0(21U, &kernelContext_53);

#line 73
    float _S441 = pf_0(22U, &kernelContext_53);
    float3 sky_1 = float3(_S439, _S440, _S441);
    bool hasEnv_1 = (&kernelContext_53)->params_0[int(24)] > 0U;
    if(hasEnv_1)
    {

#line 76
        hasBg_0 = true;

#line 76
    }
    else
    {

#line 76
        hasBg_0 = any(sky_1 > (float3(0.0f) ));

#line 76
    }
    if(hasBg_0)
    {

#line 77
        if(emitterCount_1 > 0U)
        {

#line 77
            pEnvNee_1 = 0.5f;

#line 77
        }
        else
        {

#line 77
            pEnvNee_1 = 1.0f;

#line 77
        }

#line 77
    }
    else
    {

#line 77
        pEnvNee_1 = 0.0f;

#line 77
    }
    bool _S442 = emitterCount_1 > 0U;

#line 78
    float _S443;

#line 78
    if(_S442)
    {

#line 78
        _S443 = 1.0f - pEnvNee_1;

#line 78
    }
    else
    {

#line 78
        _S443 = 0.0f;

#line 78
    }

#line 78
    float3 org_5 = _S432.org_0;

#line 78
    float3 dir_8 = _S432.dir_0;

#line 78
    uint cls_4 = 0U;

#line 78
    bool inVolume_0 = false;

#line 78
    float volDensity_2 = 0.0f;

#line 78
    float3 volSigmaA_0 = _S435;

#line 78
    float heroLam_0 = 0.0f;

#line 78
    float3 volTint_0 = _S433;

#line 78
    uint prevInst_1 = 0U;

#line 78
    bool hasSpecularCam_0 = false;

#line 78
    uint depth_3 = 0U;

#line 78
    float3 thr_3 = _S433;

#line 78
    float3 radiance_1 = _S435;

#line 78
    float pathLen_4 = 0.0f;

#line 78
    float visTotal_3 = 0.0f;

#line 78
    float visLit_3 = 0.0f;

    for(;;)
    {

#line 80
        if(depth_3 < _S415)
        {
        }
        else
        {

#line 80
            radiance_0 = radiance_1;

#line 80
            visLit_1 = visLit_3;

#line 80
            visTotal_1 = visTotal_3;

#line 80
            break;
        }
        uint _S444 = depth_3 + 2U;
        bool _S445 = depth_3 == 0U;

#line 83
        Hit_0 hq_1;

#line 83
        if(_S445)
        {

#line 83
            Hit_0 _S446 = tracePrimary_0(org_5, dir_8, &kernelContext_53);

#line 83
            hq_1 = _S446;

#line 83
        }
        else
        {

#line 83
            Hit_0 _S447 = traceBounce_0(org_5, dir_8, cls_4, &kernelContext_53);

#line 83
            hq_1 = _S447;

#line 83
        }

#line 83
        float misWeight_1;

        if(!hq_1.hit_0)
        {
            if(_S445)
            {

#line 87
                hasBg_0 = (&kernelContext_53)->params_0[int(42)] != 0U;

#line 87
            }
            else
            {

#line 87
                hasBg_0 = false;

#line 87
            }

#line 87
            if(hasBg_0)
            {

#line 87
                radiance_0 = radiance_1;

#line 87
                visLit_1 = visLit_3;

#line 87
                visTotal_1 = visTotal_3;
                break;
            }

#line 89
            thread float3 bgLe_0;
            thread float pdfDir_1;

#line 90
            thread float directPdfW_2;

#line 90
            thread float emissionPdfW_2;

#line 90
            vcmEvalBackground_0(dir_8, &bgLe_0, &pdfDir_1, &directPdfW_2, &emissionPdfW_2, &kernelContext_53);

            if(_S445)
            {

#line 92
                hasBg_0 = hasEnv_1;

#line 92
            }
            else
            {

#line 92
                hasBg_0 = false;

#line 92
            }

#line 92
            if(hasBg_0)
            {

#line 92
                float3 _S448 = envRadianceBilinear_0(dir_8, &kernelContext_53);
                bgLe_0 = _S448 + sky_1;

#line 92
            }



            if(depth_3 > 0U)
            {

#line 96
                misWeight_1 = 1.0f / (1.0f + (vcmMis_0(directPdfW_2) * (&mis_0)->dVCM_2 + vcmMis_0(emissionPdfW_2) * (&mis_0)->dVC_1));

#line 96
            }
            else
            {

#line 96
                misWeight_1 = 1.0f;

#line 96
            }

#line 96
            float3 _S449 = clampIndirect_0(depth_3, thr_3 * bgLe_0 * float3(misWeight_1) , &kernelContext_53);

#line 102
            float3 radiance_2 = radiance_1 + _S449;
            if(lightingOn_0)
            {
                Parts_file_0(&parts_1, depth_3, cls_4, _S449);

#line 105
                addLightGroup_0(pixel_3, (&kernelContext_53)->params_0[int(110)] & 7U, _S449, &kernelContext_53);

#line 103
            }

#line 103
            radiance_0 = radiance_2;

#line 103
            visLit_1 = visLit_3;

#line 103
            visTotal_1 = visTotal_3;

#line 108
            break;
        }

#line 83
        Hit_0 _S450 = hq_1;

#line 112
        uint _S451 = hq_1.inst_0 * 16U;

#line 112
        uint _S452 = _S451 + 3U;

#line 112
        uint instFlags_0 = (&kernelContext_53)->instances_0[_S452] >> 24U;

#line 112
        bool _S453;
        if(_S445)
        {

#line 113
            _S453 = (instFlags_0 & 32U) != 0U;

#line 113
        }
        else
        {

#line 113
            _S453 = false;

#line 113
        }

#line 113
        if(_S453)
        {

#line 113
            radiance_0 = radiance_1;

#line 113
            visLit_1 = visLit_3;

#line 113
            visTotal_1 = visTotal_3;
            break;
        }

#line 114
        bool _S454;

#line 114
        bool inVolume_1;

#line 114
        float3 thr_4;

#line 114
        float3 volSigmaA_1;

#line 114
        float3 volTint_1;


        if((&kernelContext_53)->params_0[int(81)] != 0U)
        {

#line 117
            float _S455 = opacityAt_0(_S450.inst_0, hq_1.prim_0, hq_1.bary_0, &kernelContext_53);


            if(_S455 < 1.0f)
            {

#line 120
                float _S456 = Rng_next_0(&rng_3);

#line 120
                _S454 = _S456 >= _S455;

#line 120
            }
            else
            {

#line 120
                _S454 = false;

#line 120
            }

#line 120
            if(_S454)
            {

                float pathLen_5 = pathLen_4 + hq_1.t_0;

#line 123
                org_5 = org_5 + dir_8 * float3((hq_1.t_0 + 9.9999997473787516e-05f)) ;

#line 123
                inVolume_1 = inVolume_0;

#line 123
                misWeight_1 = volDensity_2;

#line 123
                volSigmaA_1 = volSigmaA_0;

#line 123
                volTint_1 = volTint_0;

#line 123
                thr_4 = thr_3;

#line 123
                radiance_0 = radiance_1;

#line 123
                pathLen_4 = pathLen_5;

#line 123
                visTotal_1 = visTotal_3;

#line 123
                visLit_1 = visLit_3;

#line 80
                uint _S457 = depth_3 + 1U;

#line 80
                inVolume_0 = inVolume_1;

#line 80
                volDensity_2 = misWeight_1;

#line 80
                volSigmaA_0 = volSigmaA_1;

#line 80
                volTint_0 = volTint_1;

#line 80
                depth_3 = _S457;

#line 80
                thr_3 = thr_4;

#line 80
                radiance_1 = radiance_0;

#line 80
                visTotal_3 = visTotal_1;

#line 80
                visLit_3 = visLit_1;

#line 80
                continue;
            }

#line 117
        }

#line 83
        Hit_0 _S458 = hq_1;

#line 128
        float pathLen_6 = pathLen_4 + hq_1.t_0;



        if(inVolume_0)
        {

#line 132
            _S454 = volDensity_2 > 0.0f;

#line 132
        }
        else
        {

#line 132
            _S454 = false;

#line 132
        }

#line 132
        bool _S459;

#line 132
        bool _S460;

#line 132
        float heroLam_1;

#line 132
        uint cls_5;

#line 132
        uint pk_0;

#line 132
        uint si_0;

#line 132
        float3 radiance_3;

#line 132
        float3 thr_5;

#line 132
        float3 le_3;

#line 132
        float3 radiance_4;

#line 132
        int dz_0;

#line 132
        int dy_0;

#line 132
        int dx_0;

#line 132
        if(_S454)
        {
            float _S461 = min(_S458.t_0, 32.0f);
            float sigmaS_0 = clamp(volDensity_2 * 0.25f, 0.0f, 2.0f);
            if(_S430)
            {

#line 136
                _S459 = sigmaS_0 > 9.9999997473787516e-05f;

#line 136
            }
            else
            {

#line 136
                _S459 = false;

#line 136
            }

#line 136
            if(_S459)
            {

#line 136
                _S460 = _S461 > 9.9999997473787516e-05f;

#line 136
            }
            else
            {

#line 136
                _S460 = false;

#line 136
            }

#line 136
            if(_S460)
            {

                float _S462 = _S416 * _S416;

                float _S463 = 15.0f / max(25.132741928100586f * _S416 * _S416 * _S416 * float(lightPathCount_0), 9.99999993922529029e-09f);

                float _S464 = _S461 / 4.0f;

#line 143
                cls_5 = 0U;

#line 143
                radiance_3 = _S435;

                for(;;)
                {

#line 145
                    if(cls_5 < 4U)
                    {
                    }
                    else
                    {

#line 145
                        break;
                    }
                    float _S465 = float(cls_5);

#line 147
                    float _S466 = Rng_next_0(&rng_3);

#line 147
                    float3 _S467 = float3(((_S465 + _S466) * _S464)) ;
                    float3 pCam_0 = org_5 + dir_8 * _S467;
                    float3 _S468 = exp(- (volSigmaA_0 + float3(sigmaS_0) ) * _S467);

                    int3 _S469 = int3(floor(pCam_0 * float3(_S425)  - float3(0.5f) ));

#line 151
                    dz_0 = int(0);
                    for(;;)
                    {

#line 152
                        if(dz_0 <= int(1))
                        {
                        }
                        else
                        {

#line 152
                            break;
                        }

#line 152
                        dy_0 = int(0);

#line 152
                        thr_4 = radiance_3;
                        for(;;)
                        {

#line 153
                            if(dy_0 <= int(1))
                            {
                            }
                            else
                            {

#line 153
                                break;
                            }

#line 153
                            dx_0 = int(0);

#line 153
                            thr_5 = thr_4;
                            for(;;)
                            {

#line 154
                                if(dx_0 <= int(1))
                                {
                                }
                                else
                                {

#line 154
                                    break;
                                }

                                uint _S470 = 262144U + vcmCellHash_0(_S469 + int3(dx_0, dy_0, dz_0));

#line 157
                                uint device* _S471 = (&kernelContext_53)->vcmGridCounts_0+_S470;

#line 157
                                uint cStart_0 = *_S471;

                                uint cellLen_0 = *((&kernelContext_53)->vcmGridCounts_0+(_S470 + 1U)) - *_S471;
                                if(cellLen_0 == 0U)
                                {

#line 160
                                    le_3 = thr_5;
                                    dx_0 = dx_0 + int(1);

#line 161
                                    thr_5 = le_3;

#line 154
                                    continue;
                                }

#line 163
                                uint _S472 = min(cellLen_0, 24U);
                                float cellStep_0 = float(cellLen_0) / float(_S472);
                                bool _S473 = cellLen_0 > 24U;

#line 165
                                if(_S473)
                                {

#line 165
                                    float _S474 = Rng_next_0(&rng_3);

#line 165
                                    heroLam_1 = _S474;

#line 165
                                }
                                else
                                {

#line 165
                                    heroLam_1 = 0.0f;

#line 165
                                }
                                if(_S473)
                                {

#line 166
                                    misWeight_1 = cellStep_0;

#line 166
                                }
                                else
                                {

#line 166
                                    misWeight_1 = 1.0f;

#line 166
                                }

#line 166
                                pk_0 = 0U;

#line 166
                                le_3 = thr_5;
                                for(;;)
                                {

#line 167
                                    if(pk_0 < _S472)
                                    {
                                    }
                                    else
                                    {

#line 167
                                        break;
                                    }

                                    if(_S473)
                                    {

#line 170
                                        si_0 = cStart_0 + min(uint((float(pk_0) + heroLam_1) * cellStep_0), cellLen_0 - 1U);

#line 170
                                    }
                                    else
                                    {

#line 170
                                        si_0 = cStart_0 + pk_0;

#line 170
                                    }

                                    uint device* _S475 = (&kernelContext_53)->vcmGridSorted_0+si_0;

#line 172
                                    uint vIdx_0 = *_S475;
                                    thread float3 lvPos_0;
                                    thread uint lvPathLen_0;

#line 174
                                    thread uint lvFlags_0;

#line 174
                                    vcmLoadLightVertexHeader_0(*_S475, &lvPos_0, &lvPathLen_0, &lvFlags_0, &kernelContext_53);

                                    if((lvFlags_0 & 2U) == 0U)
                                    {

#line 177
                                        pk_0 = pk_0 + 1U;

#line 167
                                        continue;
                                    }

#line 178
                                    float3 diff_0 = pCam_0 - lvPos_0;
                                    float d2_2 = dot(diff_0, diff_0);
                                    if(d2_2 >= _S462)
                                    {

#line 181
                                        pk_0 = pk_0 + 1U;

#line 167
                                        continue;
                                    }

#line 182
                                    thread float4 lvThr_0;
                                    thread float lvDVCM_0;

#line 183
                                    thread float lvDVM_0;

#line 183
                                    thread float lvLambdaHero_0;
                                    thread float3 lvWo_0;

#line 184
                                    thread float3 lvNg_0;
                                    thread uint lvGuideKey_0;

#line 185
                                    vcmLoadLightVertexForVm_0(vIdx_0, &lvThr_0, &lvDVCM_0, &lvDVM_0, &lvLambdaHero_0, &lvWo_0, &lvNg_0, &lvGuideKey_0, &kernelContext_53);

                                    float phase_0 = vcmHgPhase_0(dot(- dir_8, lvWo_0), 0.44999998807907104f);
                                    float k3d_0 = (1.0f - d2_2 / _S462) * _S463;

                                    if(lvLambdaHero_0 > 0.0f)
                                    {

#line 190
                                        radiance_4 = spectralCmfRgb_0(lvLambdaHero_0) * float3((lvThr_0.x * phase_0 * k3d_0)) ;

#line 190
                                    }
                                    else
                                    {

#line 190
                                        radiance_4 = lvThr_0.xyz * float3((phase_0 * k3d_0)) ;

#line 190
                                    }

#line 190
                                    le_3 = le_3 + _S468 * radiance_4 * float3((_S464 * misWeight_1)) ;

#line 167
                                    pk_0 = pk_0 + 1U;

#line 167
                                }

#line 154
                                dx_0 = dx_0 + int(1);

#line 154
                                thr_5 = le_3;

#line 154
                            }

#line 153
                            dy_0 = dy_0 + int(1);

#line 153
                            thr_4 = thr_5;

#line 153
                        }

#line 152
                        dz_0 = dz_0 + int(1);

#line 152
                        radiance_3 = thr_4;

#line 152
                    }

#line 145
                    cls_5 = cls_5 + 1U;

#line 145
                }

#line 199
                uint _S476 = depth_3 + 1U;

#line 199
                float3 _S477 = clampIndirect_0(_S476, thr_3 * radiance_3, &kernelContext_53);
                float3 radiance_5 = radiance_1 + _S477;
                if(lightingOn_0)
                {

#line 202
                    if(_S445)
                    {

#line 202
                        pk_0 = 2U;

#line 202
                    }
                    else
                    {

#line 202
                        pk_0 = cls_4;

#line 202
                    }

#line 202
                    Parts_file_0(&parts_1, _S476, pk_0, _S477);

#line 201
                }

#line 201
                radiance_3 = radiance_5;

#line 136
            }
            else
            {

#line 136
                radiance_3 = radiance_1;

#line 136
            }

#line 205
            if(heroLam_0 > 0.0f)
            {

#line 205
                thr_4 = thr_3 * float3(exp(- (- log(max(spectralUpsample_0(volTint_0, heroLam_0), 0.0020000000949949026f)) * volDensity_2 + sigmaS_0) * _S461)) ;

#line 205
            }
            else
            {

#line 205
                thr_4 = thr_3 * exp(- (volSigmaA_0 + float3(sigmaS_0) ) * float3(_S461) );

#line 205
            }

#line 214
            if((max(thr_4.x, max(thr_4.y, thr_4.z))) <= 1.00000001168609742e-07f)
            {

#line 214
                radiance_0 = radiance_3;

#line 214
                visLit_1 = visLit_3;

#line 214
                visTotal_1 = visTotal_3;
                break;
            }

#line 132
        }
        else
        {

#line 132
            thr_4 = thr_3;

#line 132
            radiance_3 = radiance_1;

#line 132
        }

#line 220
        uint miCheck_0 = (&kernelContext_53)->instances_0[_S451 + 2U] * 56U;
        if(heroLam_0 == 0.0f)
        {

#line 221
            bool _S478 = vcmSpectralEnabled_0(&kernelContext_53);

#line 221
            _S459 = _S478;

#line 221
        }
        else
        {

#line 221
            _S459 = false;

#line 221
        }

#line 221
        if(_S459)
        {

#line 221
            _S460 = (&kernelContext_53)->materials_0[miCheck_0 + 21U] > 0.0f;

#line 221
        }
        else
        {

#line 221
            _S460 = false;

#line 221
        }

#line 221
        bool _S479;

#line 221
        if(_S460)
        {

#line 221
            _S479 = (&kernelContext_53)->materials_0[miCheck_0 + 8U] > 0.0f;

#line 221
        }
        else
        {

#line 221
            _S479 = false;

#line 221
        }

#line 221
        if(_S479)
        {



            float heroLam_2 = sampleHeroWavelengths_0(fract(float(pcg_0((pixel_3 ^ ((&kernelContext_53)->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(iteration_0) * 0.6180340051651001f)).x;
            float3 thr_6 = thr_4 * spectralCmfRgb_0(heroLam_2);

#line 227
            heroLam_1 = heroLam_2;

#line 227
            thr_5 = thr_6;

#line 221
        }
        else
        {

#line 221
            heroLam_1 = heroLam_0;

#line 221
            thr_5 = thr_4;

#line 221
        }

#line 221
        thread Hit_0 _S480 = hq_1;

#line 221
        VcmHitInfo_0 _S481 = vcmDecodeHit_0(&_S480, org_5, dir_8, pathLen_6, heroLam_1, &kernelContext_53);

#line 231
        float3 wo_5 = - dir_8;

#line 236
        float invCosInMis_0 = 1.0f / vcmMis_0(max(abs(dot(_S481.n_4, wo_5)), 9.9999997473787516e-05f));
        (&mis_0)->dVCM_2 = (&mis_0)->dVCM_2 * vcmMis_0(_S458.t_0 * _S458.t_0) * invCosInMis_0;
        (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * invCosInMis_0;
        (&mis_0)->dVM_2 = (&mis_0)->dVM_2 * invCosInMis_0;

#line 239
        bool _S482;

#line 245
        if(prevInst_1 != 0U)
        {

#line 245
            uint _S483 = emitMask_0(_S450.inst_0, &kernelContext_53);

#line 245
            uint _S484 = recvMask_0(prevInst_1 - 1U, &kernelContext_53);

#line 245
            _S482 = (_S483 & _S484) == 0U;

#line 245
        }
        else
        {

#line 245
            _S482 = false;

#line 245
        }

#line 245
        if(_S482)
        {

#line 245
            le_3 = _S435;

#line 245
        }
        else
        {

#line 245
            le_3 = _S481.le_1;

#line 245
        }

#line 245
        float visLit_4;

        if(any(le_3 > (float3(0.0f) )))
        {
            uint eb_0 = (&kernelContext_53)->instances_0[_S452] & 16777215U;


            bool _S485 = eb_0 != 0U;

#line 252
            if(_S485)
            {
                uint e_1 = (eb_0 - 1U + hq_1.prim_0) * 16U;
                float _S486 = max(abs(dot(_S481.nOut_0, dir_8)), 9.9999997473787516e-06f);
                float _S487 = areaSpreadFactor_0(_S486, (&kernelContext_53)->emitters_0[e_1 + 15U]);
                if(depth_3 > 0U)
                {
                    float _S488 = max((&kernelContext_53)->emitters_0[e_1 + 12U], 1.00000001335143196e-10f);
                    float selPdf_0 = (&kernelContext_53)->emitters_0[e_1 + 13U];

#line 260
                    misWeight_1 = 1.0f / (1.0f + (vcmMis_0(_S443 * selPdf_0 / _S488) * (&mis_0)->dVCM_2 + vcmMis_0(_S422 * (selPdf_0 / _S488) * (0.5f * _S486 / 3.1415927410125732f)) * (&mis_0)->dVC_1));

#line 257
                }
                else
                {

#line 257
                    misWeight_1 = 1.0f;

#line 257
                }

#line 251
                float _S489 = misWeight_1;

#line 251
                misWeight_1 = _S487;

#line 251
                visLit_4 = _S489;
            }
            else
            {

#line 252
                misWeight_1 = 1.0f;

#line 252
                visLit_4 = 1.0f;

#line 252
            }

#line 252
            float3 _S490 = clampIndirect_0(depth_3, thr_5 * le_3 * float3(misWeight_1)  * float3(visLit_4) , &kernelContext_53);

#line 268
            float3 radiance_6 = radiance_3 + _S490;
            if(lightingOn_0)
            {
                Parts_file_0(&parts_1, depth_3, cls_4, _S490);
                if(_S485)
                {

#line 272
                    cls_5 = emitterLightGroup_0((&kernelContext_53)->emitters_0[(eb_0 - 1U + hq_1.prim_0) * 16U + 15U]);

#line 272
                }
                else
                {

#line 272
                    cls_5 = 0U;

#line 272
                }

#line 272
                addLightGroup_0(pixel_3, cls_5, _S490, &kernelContext_53);

#line 269
            }

#line 269
            radiance_4 = radiance_6;

#line 247
        }
        else
        {

#line 247
            radiance_4 = radiance_3;

#line 247
        }

#line 278
        uint _S491 = depth_3 + 1U;

#line 278
        if(_S491 >= _S415)
        {

#line 278
            radiance_0 = radiance_4;

#line 278
            visLit_1 = visLit_3;

#line 278
            visTotal_1 = visTotal_3;
            break;
        }

#line 279
        thread VcmHitInfo_0 _S492 = _S481;

        thread float3 woL_6;

#line 281
        Surface_0 _S493 = vcmMakeSurface_0(&_S492, wo_5, &woL_6, &kernelContext_53);

#line 281
        thread Surface_0 _S494 = _S493;

#line 281
        bool _S495 = vcmIsPureSpecular_0(&_S494);

#line 281
        bool _S496;

#line 281
        bool chooseEnv_0;

#line 281
        bool hasSpecularCam_1;

#line 281
        bool _S497;

#line 281
        float3 thr_7;

#line 281
        float3 vmDirect_0;



        if(!_S495)
        {

#line 292
            uint _S498 = (&kernelContext_53)->params_0[int(5)];

#line 292
            cls_5 = 0U;

#line 292
            thr_7 = radiance_4;

#line 292
            misWeight_1 = visTotal_3;

#line 292
            visLit_4 = visLit_3;
            for(;;)
            {

#line 293
                if(cls_5 < _S498)
                {
                }
                else
                {

#line 293
                    break;
                }
                uint o_8 = cls_5 * 20U;
                uint kind_0 = (&kernelContext_53)->lights_0[o_8];
                bool virt_0 = kind_0 == 3U;
                if(virt_0)
                {

#line 298
                    if(lightingOn_0)
                    {

#line 298
                        _S496 = _S445;

#line 298
                    }
                    else
                    {

#line 298
                        _S496 = false;

#line 298
                    }

#line 298
                    _S496 = !_S496;

#line 298
                }
                else
                {

#line 298
                    _S496 = false;

#line 298
                }

#line 298
                if(_S496)
                {

#line 298
                    radiance_0 = thr_7;

#line 298
                    visTotal_1 = misWeight_1;

#line 298
                    visLit_1 = visLit_4;
                    cls_5 = cls_5 + 1U;

#line 299
                    thr_7 = radiance_0;

#line 299
                    misWeight_1 = visTotal_1;

#line 299
                    visLit_4 = visLit_1;

#line 293
                    continue;
                }

#line 300
                uint _S499 = (&kernelContext_53)->lights_0[o_8 + 14U];

#line 300
                uint _S500 = recvMask_0(_S450.inst_0, &kernelContext_53);

#line 300
                if((_S499 & _S500) == 0U)
                {

#line 300
                    radiance_0 = thr_7;

#line 300
                    visTotal_1 = misWeight_1;

#line 300
                    visLit_1 = visLit_4;
                    cls_5 = cls_5 + 1U;

#line 301
                    thr_7 = radiance_0;

#line 301
                    misWeight_1 = visTotal_1;

#line 301
                    visLit_4 = visLit_1;

#line 293
                    continue;
                }

#line 303
                float3 col_0 = float3((as_type<float>(((&kernelContext_53)->lights_0[o_8 + 1U]))), (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 2U]))), (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 3U])))) * float3((as_type<float>(((&kernelContext_53)->lights_0[o_8 + 4U])))) ;
                float3 vec_0 = float3((as_type<float>(((&kernelContext_53)->lights_0[o_8 + 5U]))), (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 6U]))), (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 7U]))));
                bool _S501 = !virt_0;

#line 305
                if(_S501)
                {

#line 305
                    chooseEnv_0 = cls_5 < _S424;

#line 305
                }
                else
                {

#line 305
                    chooseEnv_0 = false;

#line 305
                }

#line 305
                if(chooseEnv_0)
                {

#line 305
                    visTotal_1 = (&kernelContext_53)->vcmLightWeights_0[cls_5];

#line 305
                }
                else
                {

#line 305
                    visTotal_1 = 0.0f;

#line 305
                }
                float lightPickProb_0 = _S421 * visTotal_1;

#line 314
                if(kind_0 == 1U)
                {

#line 314
                    hasSpecularCam_1 = true;

#line 314
                }
                else
                {

#line 314
                    hasSpecularCam_1 = virt_0;

#line 314
                }

#line 314
                if(hasSpecularCam_1)
                {
                    float3 wi_1 = - normalize(vec_0);


                    if(virt_0)
                    {

#line 319
                        visLit_1 = 0.0f;

#line 319
                    }
                    else
                    {

#line 319
                        float _S502 = vcmDirLightPosPdf_0(_S481.p_3, - wi_1, &kernelContext_53);

#line 319
                        visLit_1 = _S502;

#line 319
                    }
                    float _S503 = lightPickProb_0 * visLit_1;

#line 320
                    volSigmaA_1 = wi_1;

#line 320
                    visLit_1 = 1.00000001504746622e+30f;

#line 320
                    emissionPdfW_1 = _S503;

#line 320
                    directPdfW_1 = 1.0f;

#line 320
                    volTint_1 = col_0;

#line 314
                }
                else
                {

#line 325
                    float3 toL_0 = vec_0 - _S481.p_3;
                    float _S504 = max(dot(toL_0, toL_0), 9.99999993922529029e-09f);
                    float dist_0 = sqrt(_S504);
                    float3 wi_2 = toL_0 / float3(dist_0) ;
                    float3 liRad_0 = col_0 / float3(_S504) ;
                    uint _S505 = o_8 + 15U;

#line 330
                    if((&kernelContext_53)->lights_0[_S505] != 0U)
                    {

#line 330
                        float _S506 = iesFactor_0((&kernelContext_53)->lights_0[_S505] - 1U, - wi_2, &kernelContext_53);

#line 330
                        volSigmaA_1 = liRad_0 * float3(_S506) ;

#line 330
                    }
                    else
                    {

#line 330
                        volSigmaA_1 = liRad_0;

#line 330
                    }


                    if(kind_0 == 2U)
                    {
                        float3 axis_0 = normalize(float3((as_type<float>(((&kernelContext_53)->lights_0[o_8 + 8U]))), (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 9U]))), (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 10U])))));
                        float scale_0 = (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 11U])));
                        float offset_0 = (as_type<float>(((&kernelContext_53)->lights_0[o_8 + 12U])));
                        float3 _S507 = - wi_2;

#line 338
                        float att_0 = saturate(dot(axis_0, _S507) * scale_0 + offset_0);
                        float3 liRad_1 = volSigmaA_1 * float3((att_0 * att_0)) ;

#line 339
                        float _S508 = vcmSpotLightDirPdf_0(vec_0, axis_0, clamp(- offset_0 / max(scale_0, 9.9999997473787516e-06f), -1.0f, 0.99989998340606689f), _S507, &kernelContext_53);

#line 339
                        visLit_1 = _S508;

#line 339
                        volTint_1 = liRad_1;

#line 333
                    }
                    else
                    {

#line 333
                        float _S509 = vcmPointLightDirPdf_0(cls_5, vec_0, - wi_2, &kernelContext_53);

#line 333
                        visLit_1 = _S509;

#line 333
                        volTint_1 = volSigmaA_1;

#line 333
                    }

#line 347
                    float _S510 = lightPickProb_0 * visLit_1;

#line 347
                    volSigmaA_1 = wi_2;

#line 347
                    visLit_1 = dist_0;

#line 347
                    emissionPdfW_1 = _S510;

#line 347
                    directPdfW_1 = _S504;

#line 314
                }

#line 351
                float cosi_1 = dot(_S481.n_4, volSigmaA_1);
                if(cosi_1 > 9.9999997473787516e-06f)
                {

#line 352
                    _S497 = (dot(_S481.ng_3, volSigmaA_1)) > 0.0f;

#line 352
                }
                else
                {

#line 352
                    _S497 = false;

#line 352
                }

#line 352
                if(_S497)
                {

#line 352
                    inVolume_1 = (volTint_1.x + volTint_1.y + volTint_1.z) > 0.0f;

#line 352
                }
                else
                {

#line 352
                    inVolume_1 = false;

#line 352
                }

#line 352
                if(inVolume_1)
                {

#line 352
                    bool _S511 = occluded_0(_S481.p_3, volSigmaA_1, visLit_1 - 0.0010000000474974513f, &kernelContext_53);


                    if(lightingOn_0)
                    {

#line 355
                        track_0 = _S445;

#line 355
                    }
                    else
                    {

#line 355
                        track_0 = false;

#line 355
                    }
                    bool _S512 = !_S511;

#line 356
                    if(_S512)
                    {

#line 356
                        _S411 = true;

#line 356
                    }
                    else
                    {

#line 356
                        _S411 = track_0;

#line 356
                    }

#line 356
                    if(_S411)
                    {
                        float3 wiL_11 = float3(dot(volSigmaA_1, _S481.T_0), dot(volSigmaA_1, _S481.B_0), cosi_1);

#line 358
                        thread Surface_0 _S513 = _S493;

#line 358
                        Lobes_0 _S514 = evalLobes_0(&_S513, woL_6, wiL_11, &kernelContext_53);


                        if(_S501)
                        {

#line 361
                            thread VcmHitInfo_0 _S515 = _S481;

                            thread float3 revWoL_1;

#line 363
                            Surface_0 _S516 = vcmMakeSurface_0(&_S515, volSigmaA_1, &revWoL_1, &kernelContext_53);

#line 363
                            thread Surface_0 _S517 = _S516;

#line 363
                            float _S518 = reflectivePdf_0(&_S517, revWoL_1, woL_6);

#line 363
                            misWeight_0 = 1.0f / (1.0f + vcmMis_0(emissionPdfW_1 * cosi_1 / max(directPdfW_1, 9.999999960041972e-13f)) * (_S419 + (&mis_0)->dVCM_2 + (&mis_0)->dVC_1 * vcmMis_0(_S518)));

#line 361
                        }
                        else
                        {

#line 361
                            misWeight_0 = 1.0f;

#line 361
                        }

#line 370
                        float3 _S519 = thr_5 * _S514.diffuse_0 * volTint_1;

#line 370
                        float3 cd_1 = _S519 * float3(misWeight_0) ;
                        float3 _S520 = thr_5 * _S514.specular_1 * volTint_1;

#line 371
                        float3 cs_2 = _S520 * float3(misWeight_0) ;
                        if(_S512)
                        {

#line 372
                            _S412 = _S501;

#line 372
                        }
                        else
                        {

#line 372
                            _S412 = false;

#line 372
                        }

#line 372
                        if(_S412)
                        {

#line 372
                            float3 _S521 = clampIndirect_0(depth_3, cd_1 + cs_2, &kernelContext_53);


                            float3 radiance_7 = thr_7 + _S521;
                            if(lightingOn_0)
                            {

#line 376
                                Parts_addLight_0(&parts_1, depth_3, cls_4, _S521, cd_1, cs_2, &kernelContext_53);

#line 376
                            }

#line 376
                            radiance_0 = radiance_7;

#line 372
                        }
                        else
                        {

#line 372
                            radiance_0 = thr_7;

#line 372
                        }

#line 379
                        if(track_0)
                        {
                            if(virt_0)
                            {

#line 381
                                visTotal_2 = 0.0f;

#line 381
                            }
                            else
                            {

#line 381
                                visTotal_2 = lum_0(cd_1 + cs_2);

#line 381
                            }
                            float visTotal_4 = misWeight_1 + visTotal_2;
                            if(_S511)
                            {

#line 383
                                visLit_2 = 0.0f;

#line 383
                            }
                            else
                            {

#line 383
                                visLit_2 = visTotal_2;

#line 383
                            }

#line 383
                            float visLit_5 = visLit_4 + visLit_2;

#line 388
                            uint _S522 = (&kernelContext_53)->lights_0[o_8 + 13U];

#line 388
                            float3 _S523 = float3(cosi_1) ;

#line 388
                            float3 _S524 = _S519 / _S523;

#line 388
                            float3 _S525 = _S520 / _S523;

#line 388
                            if(_S511)
                            {

#line 388
                                etaHere_0 = 0.0f;

#line 388
                            }
                            else
                            {

#line 388
                                etaHere_0 = 1.0f;

#line 388
                            }

#line 388
                            float _S526;

#line 388
                            if(_S511)
                            {

#line 388
                                _S526 = 0.0f;

#line 388
                            }
                            else
                            {

#line 388
                                _S526 = cosi_1;

#line 388
                            }

#line 388
                            addSlot_0(pixel_3, _S522, _S524, _S525, volSigmaA_1, etaHere_0, _S526, &kernelContext_53);
                            if(_S512)
                            {

#line 389
                                track_1 = _S501;

#line 389
                            }
                            else
                            {

#line 389
                                track_1 = false;

#line 389
                            }

#line 389
                            if(track_1)
                            {

#line 389
                                addLightGroup_0(pixel_3, (&kernelContext_53)->lights_0[o_8 + 17U], cd_1 + cs_2, &kernelContext_53);

#line 389
                            }

#line 389
                            visTotal_2 = visTotal_4;

#line 389
                            visLit_2 = visLit_5;

#line 379
                        }
                        else
                        {

#line 379
                            visTotal_2 = misWeight_1;

#line 379
                            visLit_2 = visLit_4;

#line 379
                        }

#line 356
                    }
                    else
                    {

#line 356
                        radiance_0 = thr_7;

#line 356
                        visTotal_2 = misWeight_1;

#line 356
                        visLit_2 = visLit_4;

#line 356
                    }

#line 352
                }
                else
                {

#line 394
                    if(_S501)
                    {

#line 394
                        track_0 = (_S493.transmission_3) > 0.0f;

#line 394
                    }
                    else
                    {

#line 394
                        track_0 = false;

#line 394
                    }

#line 394
                    if(track_0)
                    {

#line 394
                        _S411 = (_S493.metallic_4) < 1.0f;

#line 394
                    }
                    else
                    {

#line 394
                        _S411 = false;

#line 394
                    }

#line 394
                    if(_S411)
                    {

#line 394
                        _S412 = (_S493.alpha_2) >= 0.0020000000949949026f;

#line 394
                    }
                    else
                    {

#line 394
                        _S412 = false;

#line 394
                    }

#line 394
                    if(_S412)
                    {

#line 394
                        track_1 = (dot(_S481.ng_3, volSigmaA_1)) < 0.0f;

#line 394
                    }
                    else
                    {

#line 394
                        track_1 = false;

#line 394
                    }

#line 394
                    if(track_1)
                    {

#line 394
                        bool _S527 = occluded_0(offsetRayT_0(_S481.hit_1, - _S481.ng_3, _S481.hitT_0), volSigmaA_1, visLit_1 - 0.0010000000474974513f, &kernelContext_53);



                        if(!_S527)
                        {
                            float3 _S528 = float3(dot(volSigmaA_1, _S481.T_0), dot(volSigmaA_1, _S481.B_0), cosi_1);

#line 400
                            thread Surface_0 _S529 = _S493;

#line 400
                            float3 _S530 = evalTransmissive_0(&_S529, woL_6, _S528);

#line 400
                            float3 _S531 = clampIndirect_0(depth_3, thr_5 * _S530 * volTint_1, &kernelContext_53);

                            float3 radiance_8 = thr_7 + _S531;
                            if(lightingOn_0)
                            {

#line 404
                                if(_S445)
                                {

#line 404
                                    pk_0 = 2U;

#line 404
                                }
                                else
                                {

#line 404
                                    pk_0 = cls_4;

#line 404
                                }

#line 404
                                Parts_file_0(&parts_1, _S491, pk_0, _S531);

#line 403
                            }

#line 403
                            radiance_0 = radiance_8;

#line 398
                        }
                        else
                        {

#line 398
                            radiance_0 = thr_7;

#line 398
                        }

#line 394
                    }
                    else
                    {

#line 394
                        radiance_0 = thr_7;

#line 394
                    }

#line 394
                    visTotal_2 = misWeight_1;

#line 394
                    visLit_2 = visLit_4;

#line 352
                }

#line 352
                visTotal_1 = visTotal_2;

#line 352
                visLit_1 = visLit_2;

#line 293
                cls_5 = cls_5 + 1U;

#line 293
                thr_7 = radiance_0;

#line 293
                misWeight_1 = visTotal_1;

#line 293
                visLit_4 = visLit_1;

#line 293
            }

#line 410
            if(_S442)
            {

#line 410
                _S496 = true;

#line 410
            }
            else
            {

#line 410
                _S496 = hasBg_0;

#line 410
            }

#line 410
            if(_S496)
            {
                if(hasBg_0)
                {

#line 412
                    float _S532 = Rng_next_0(&rng_3);

#line 412
                    chooseEnv_0 = _S532 < pEnvNee_1;

#line 412
                }
                else
                {

#line 412
                    chooseEnv_0 = false;

#line 412
                }
                if(!chooseEnv_0)
                {

#line 413
                    hasSpecularCam_1 = _S442;

#line 413
                }
                else
                {

#line 413
                    hasSpecularCam_1 = false;

#line 413
                }

#line 413
                if(hasSpecularCam_1)
                {
                    float _S533 = Rng_next_0(&rng_3);
                    uint e_2 = sampleAlias_0((&kernelContext_53)->emitCdf_0, 0U, emitterCount_1, _S533) * 16U;
                    float3 a_6 = float3((&kernelContext_53)->emitters_0[e_2], (&kernelContext_53)->emitters_0[e_2 + 1U], (&kernelContext_53)->emitters_0[e_2 + 2U]);
                    float3 b_2 = float3((&kernelContext_53)->emitters_0[e_2 + 3U], (&kernelContext_53)->emitters_0[e_2 + 4U], (&kernelContext_53)->emitters_0[e_2 + 5U]);
                    float3 c_6 = float3((&kernelContext_53)->emitters_0[e_2 + 6U], (&kernelContext_53)->emitters_0[e_2 + 7U], (&kernelContext_53)->emitters_0[e_2 + 8U]);
                    float area_0 = (&kernelContext_53)->emitters_0[e_2 + 12U];
                    float selPdf_1 = (&kernelContext_53)->emitters_0[e_2 + 13U];
                    float _S534 = Rng_next_0(&rng_3);

#line 422
                    float su_0 = sqrt(_S534);
                    float ub_0 = Rng_next_0(&rng_3);

                    float3 toL_1 = a_6 * float3((1.0f - su_0))  + b_2 * float3((su_0 * (1.0f - ub_0)))  + c_6 * float3((su_0 * ub_0))  - _S481.p_3;
                    float d2_3 = dot(toL_1, toL_1);
                    float dist_1 = sqrt(d2_3);
                    float3 wi_3 = toL_1 / float3(max(dist_1, 9.99999997475242708e-07f)) ;
                    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_6 - a_6)), wi_3));
                    float cosi_2 = dot(_S481.n_4, wi_3);
                    uint _S535 = e_2 + 15U;

#line 431
                    float sp_0 = areaSpreadFactor_0(cosl_0, (&kernelContext_53)->emitters_0[_S535]);

                    if(area_0 > 1.00000001335143196e-10f)
                    {

#line 433
                        _S497 = cosi_2 > 9.9999997473787516e-06f;

#line 433
                    }
                    else
                    {

#line 433
                        _S497 = false;

#line 433
                    }

#line 433
                    if(_S497)
                    {

#line 433
                        inVolume_1 = (dot(_S481.ng_3, wi_3)) > 0.0f;

#line 433
                    }
                    else
                    {

#line 433
                        inVolume_1 = false;

#line 433
                    }

#line 433
                    if(inVolume_1)
                    {

#line 433
                        track_0 = cosl_0 > 9.9999997473787516e-06f;

#line 433
                    }
                    else
                    {

#line 433
                        track_0 = false;

#line 433
                    }

#line 433
                    if(track_0)
                    {

#line 433
                        _S411 = sp_0 > 0.0f;

#line 433
                    }
                    else
                    {

#line 433
                        _S411 = false;

#line 433
                    }
                    if(_S411)
                    {

#line 434
                        uint _S536 = (as_type<uint>(((&kernelContext_53)->emitters_0[e_2 + 14U])));

#line 434
                        uint _S537 = recvMask_0(_S450.inst_0, &kernelContext_53);

#line 434
                        _S412 = (_S536 & _S537) != 0U;

#line 434
                    }
                    else
                    {

#line 434
                        _S412 = false;

#line 434
                    }

#line 433
                    if(_S412)
                    {

#line 433
                        bool _S538 = occluded_0(_S481.p_3, wi_3, dist_1 * 0.99900001287460327f, &kernelContext_53);



                        if(lightingOn_0)
                        {

#line 437
                            track_1 = _S445;

#line 437
                        }
                        else
                        {

#line 437
                            track_1 = false;

#line 437
                        }
                        bool _S539 = !_S538;

#line 438
                        bool _S540;

#line 438
                        if(_S539)
                        {

#line 438
                            _S540 = true;

#line 438
                        }
                        else
                        {

#line 438
                            _S540 = track_1;

#line 438
                        }

#line 438
                        if(_S540)
                        {

                            float directPdfW_3 = _S443 * selPdf_1 / area_0 * d2_3 / cosl_0;
                            float emissionPdfW_3 = _S422 * (selPdf_1 / area_0) * (0.5f * cosl_0 / 3.1415927410125732f);

                            float3 wiL_12 = float3(dot(wi_3, _S481.T_0), dot(wi_3, _S481.B_0), cosi_2);

#line 444
                            thread Surface_0 _S541 = _S493;

#line 444
                            float _S542 = reflectivePdf_0(&_S541, woL_6, wiL_12);

#line 444
                            thread VcmHitInfo_0 _S543 = _S481;

                            thread float3 revWoL_2;

#line 446
                            Surface_0 _S544 = vcmMakeSurface_0(&_S543, wi_3, &revWoL_2, &kernelContext_53);

#line 446
                            thread Surface_0 _S545 = _S544;

#line 446
                            float _S546 = reflectivePdf_0(&_S545, revWoL_2, woL_6);



                            float _S547 = max(directPdfW_3, 9.999999960041972e-13f);


                            float misWeight_2 = 1.0f / (vcmMis_0(_S542 / _S547) + 1.0f + vcmMis_0(emissionPdfW_3 * cosi_2 / max(directPdfW_3 * cosl_0, 9.999999960041972e-13f)) * (_S419 + (&mis_0)->dVCM_2 + (&mis_0)->dVC_1 * vcmMis_0(_S546)));

                            float3 le_4 = float3((&kernelContext_53)->emitters_0[e_2 + 9U], (&kernelContext_53)->emitters_0[e_2 + 10U], (&kernelContext_53)->emitters_0[e_2 + 11U]) * float3(sp_0) ;

#line 455
                            thread Surface_0 _S548 = _S493;

#line 455
                            Lobes_0 _S549 = evalLobes_0(&_S548, woL_6, wiL_12, &kernelContext_53);

#line 455
                            float3 _S550 = float3((misWeight_2 / _S547)) ;


                            float3 cd_2 = thr_5 * _S549.diffuse_0 * le_4 * _S550;
                            float3 cs_3 = thr_5 * _S549.specular_1 * le_4 * _S550;
                            if(_S539)
                            {

#line 460
                                float3 _S551 = clampIndirect_0(depth_3, cd_2 + cs_3, &kernelContext_53);


                                float3 radiance_9 = thr_7 + _S551;
                                if(lightingOn_0)
                                {

#line 464
                                    Parts_addLight_0(&parts_1, depth_3, cls_4, _S551, cd_2, cs_3, &kernelContext_53);

#line 464
                                }

#line 464
                                radiance_0 = radiance_9;

#line 460
                            }
                            else
                            {

#line 460
                                radiance_0 = thr_7;

#line 460
                            }

#line 467
                            if(track_1)
                            {
                                float3 _S552 = cd_2 + cs_3;

#line 469
                                float vv_0 = lum_0(_S552);
                                float visTotal_5 = misWeight_1 + vv_0;
                                if(_S538)
                                {

#line 471
                                    visTotal_1 = 0.0f;

#line 471
                                }
                                else
                                {

#line 471
                                    visTotal_1 = vv_0;

#line 471
                                }

#line 471
                                float visLit_6 = visLit_4 + visTotal_1;

#line 471
                                float3 _S553 = float3(cosi_2) ;
                                float3 _S554 = cd_2 / _S553;

#line 472
                                float3 _S555 = cs_3 / _S553;

#line 472
                                if(_S538)
                                {

#line 472
                                    visLit_1 = 0.0f;

#line 472
                                }
                                else
                                {

#line 472
                                    visLit_1 = 1.0f;

#line 472
                                }

#line 472
                                if(_S538)
                                {

#line 472
                                    emissionPdfW_1 = 0.0f;

#line 472
                                }
                                else
                                {

#line 472
                                    emissionPdfW_1 = cosi_2;

#line 472
                                }

#line 472
                                addSlot_0(pixel_3, 3U, _S554, _S555, wi_3, visLit_1, emissionPdfW_1, &kernelContext_53);
                                if(_S539)
                                {

#line 473
                                    addLightGroup_0(pixel_3, emitterLightGroup_0((&kernelContext_53)->emitters_0[_S535]), _S552, &kernelContext_53);

#line 473
                                }

#line 473
                                visTotal_1 = visTotal_5;

#line 473
                                visLit_1 = visLit_6;

#line 467
                            }
                            else
                            {

#line 467
                                visTotal_1 = misWeight_1;

#line 467
                                visLit_1 = visLit_4;

#line 467
                            }

#line 438
                        }
                        else
                        {

#line 438
                            radiance_0 = thr_7;

#line 438
                            visTotal_1 = misWeight_1;

#line 438
                            visLit_1 = visLit_4;

#line 438
                        }

#line 433
                    }
                    else
                    {

#line 433
                        radiance_0 = thr_7;

#line 433
                        visTotal_1 = misWeight_1;

#line 433
                        visLit_1 = visLit_4;

#line 433
                    }

#line 413
                }
                else
                {

#line 479
                    if(chooseEnv_0)
                    {


                        thread float pdfDir_2;
                        if(hasEnv_1)
                        {

                            float _S556 = Rng_next_0(&rng_3);

#line 487
                            float _S557 = Rng_next_0(&rng_3);

#line 487
                            float _S558 = Rng_next_0(&rng_3);

#line 487
                            float _S559 = Rng_next_0(&rng_3);

#line 486
                            thread float3 envLe_0;

#line 486
                            float3 _S560 = envSample_0(_S556, _S557, _S558, _S559, &pdfDir_2, &envLe_0, &kernelContext_53);

                            float3 _S561 = envLe_0 + sky_1;

#line 488
                            volSigmaA_1 = _S560;

#line 488
                            volTint_1 = _S561;

#line 484
                        }
                        else
                        {

#line 492
                            float _S562 = Rng_next_0(&rng_3);

#line 492
                            float cosT_1 = 1.0f - 2.0f * _S562;
                            float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
                            float _S563 = Rng_next_0(&rng_3);

#line 494
                            float phi_5 = 6.2831854820251465f * _S563;
                            float3 _S564 = float3(sinT_0 * cos(phi_5), cosT_1, sinT_0 * sin(phi_5));

                            pdfDir_2 = 0.07957746833562851f;

#line 497
                            volSigmaA_1 = _S564;

#line 497
                            volTint_1 = sky_1;

#line 484
                        }

#line 499
                        float cosi_3 = dot(_S481.n_4, volSigmaA_1);
                        if(pdfDir_2 > 9.999999960041972e-13f)
                        {

#line 500
                            _S497 = cosi_3 > 9.9999997473787516e-06f;

#line 500
                        }
                        else
                        {

#line 500
                            _S497 = false;

#line 500
                        }

#line 500
                        if(_S497)
                        {

#line 500
                            inVolume_1 = (dot(_S481.ng_3, volSigmaA_1)) > 0.0f;

#line 500
                        }
                        else
                        {

#line 500
                            inVolume_1 = false;

#line 500
                        }

#line 500
                        if(inVolume_1)
                        {

#line 500
                            bool _S565 = occluded_0(_S481.p_3, volSigmaA_1, 1.00000001504746622e+30f, &kernelContext_53);


                            if(lightingOn_0)
                            {

#line 503
                                track_0 = _S445;

#line 503
                            }
                            else
                            {

#line 503
                                track_0 = false;

#line 503
                            }
                            bool _S566 = !_S565;

#line 504
                            if(_S566)
                            {

#line 504
                                _S411 = true;

#line 504
                            }
                            else
                            {

#line 504
                                _S411 = track_0;

#line 504
                            }

#line 504
                            if(_S411)
                            {
                                float directPdfW_4 = pEnvNee_1 * pdfDir_2;

                                float emissionPdfW_4 = _S423 * pdfDir_2 * (1.0f / (3.1415927410125732f * _S428 * _S428));

                                float3 wiL_13 = float3(dot(volSigmaA_1, _S481.T_0), dot(volSigmaA_1, _S481.B_0), cosi_3);

#line 510
                                thread Surface_0 _S567 = _S493;

#line 510
                                float _S568 = reflectivePdf_0(&_S567, woL_6, wiL_13);

#line 510
                                thread VcmHitInfo_0 _S569 = _S481;

                                thread float3 revWoL_3;

#line 512
                                Surface_0 _S570 = vcmMakeSurface_0(&_S569, volSigmaA_1, &revWoL_3, &kernelContext_53);

#line 512
                                thread Surface_0 _S571 = _S570;

#line 512
                                float _S572 = reflectivePdf_0(&_S571, revWoL_3, woL_6);



                                float _S573 = max(directPdfW_4, 9.999999960041972e-13f);



                                float misWeight_3 = 1.0f / (vcmMis_0(_S568 / _S573) + 1.0f + vcmMis_0(emissionPdfW_4 * cosi_3 / _S573) * (_S419 + (&mis_0)->dVCM_2 + (&mis_0)->dVC_1 * vcmMis_0(_S572)));

#line 520
                                thread Surface_0 _S574 = _S493;

#line 520
                                Lobes_0 _S575 = evalLobes_0(&_S574, woL_6, wiL_13, &kernelContext_53);

#line 520
                                float3 _S576 = float3((misWeight_3 / _S573)) ;



                                float3 cd_3 = thr_5 * _S575.diffuse_0 * volTint_1 * _S576;
                                float3 cs_4 = thr_5 * _S575.specular_1 * volTint_1 * _S576;
                                if(_S566)
                                {

#line 526
                                    float3 _S577 = clampIndirect_0(depth_3, cd_3 + cs_4, &kernelContext_53);


                                    float3 radiance_10 = thr_7 + _S577;
                                    if(lightingOn_0)
                                    {

#line 530
                                        Parts_addLight_0(&parts_1, depth_3, cls_4, _S577, cd_3, cs_4, &kernelContext_53);

#line 530
                                    }

#line 530
                                    radiance_0 = radiance_10;

#line 526
                                }
                                else
                                {

#line 526
                                    radiance_0 = thr_7;

#line 526
                                }

#line 533
                                if(track_0)
                                {
                                    float3 _S578 = cd_3 + cs_4;

#line 535
                                    float vv_1 = lum_0(_S578);
                                    float visTotal_6 = misWeight_1 + vv_1;
                                    if(_S565)
                                    {

#line 537
                                        visTotal_1 = 0.0f;

#line 537
                                    }
                                    else
                                    {

#line 537
                                        visTotal_1 = vv_1;

#line 537
                                    }

#line 537
                                    float visLit_7 = visLit_4 + visTotal_1;
                                    if((&kernelContext_53)->params_0[int(41)] == 0U)
                                    {

#line 538
                                        float3 _S579 = float3(cosi_3) ;
                                        float3 _S580 = cd_3 / _S579;

#line 539
                                        float3 _S581 = cs_4 / _S579;

#line 539
                                        if(_S565)
                                        {

#line 539
                                            visLit_1 = 0.0f;

#line 539
                                        }
                                        else
                                        {

#line 539
                                            visLit_1 = 1.0f;

#line 539
                                        }

#line 539
                                        if(_S565)
                                        {

#line 539
                                            emissionPdfW_1 = 0.0f;

#line 539
                                        }
                                        else
                                        {

#line 539
                                            emissionPdfW_1 = cosi_3;

#line 539
                                        }

#line 539
                                        addSlot_0(pixel_3, 3U, _S580, _S581, volSigmaA_1, visLit_1, emissionPdfW_1, &kernelContext_53);

#line 538
                                    }

                                    if(_S566)
                                    {

#line 540
                                        addLightGroup_0(pixel_3, (&kernelContext_53)->params_0[int(110)] & 7U, _S578, &kernelContext_53);

#line 540
                                    }

#line 540
                                    visTotal_1 = visTotal_6;

#line 540
                                    visLit_1 = visLit_7;

#line 533
                                }
                                else
                                {

#line 533
                                    visTotal_1 = misWeight_1;

#line 533
                                    visLit_1 = visLit_4;

#line 533
                                }

#line 504
                            }
                            else
                            {

#line 504
                                radiance_0 = thr_7;

#line 504
                                visTotal_1 = misWeight_1;

#line 504
                                visLit_1 = visLit_4;

#line 504
                            }

#line 500
                        }
                        else
                        {

#line 500
                            radiance_0 = thr_7;

#line 500
                            visTotal_1 = misWeight_1;

#line 500
                            visLit_1 = visLit_4;

#line 500
                        }

#line 479
                    }
                    else
                    {

#line 479
                        radiance_0 = thr_7;

#line 479
                        visTotal_1 = misWeight_1;

#line 479
                        visLit_1 = visLit_4;

#line 479
                    }

#line 413
                }

#line 410
            }
            else
            {

#line 410
                radiance_0 = thr_7;

#line 410
                visTotal_1 = misWeight_1;

#line 410
                visLit_1 = visLit_4;

#line 410
            }

#line 551
            if(_S429)
            {

#line 551
                chooseEnv_0 = pairedPath_0 > 0U;

#line 551
            }
            else
            {

#line 551
                chooseEnv_0 = false;

#line 551
            }

#line 551
            if(chooseEnv_0)
            {

#line 551
                pk_0 = 0U;

#line 551
                volSigmaA_1 = radiance_0;

                for(;;)
                {

#line 553
                    if(pk_0 < pairedPath_0)
                    {
                    }
                    else
                    {

#line 553
                        break;
                    }

#line 553
                    VcmLightVertex_0 _S582 = vcmLoadLightVertex_0(_S438 + pk_0, &kernelContext_53);


                    if(((_S582.flags_1) & 2U) != 0U)
                    {

#line 557
                        pk_0 = pk_0 + 1U;

#line 553
                        continue;
                    }



                    if((_S582.pathLen_3 + _S444 - 1U) > _S415)
                    {

#line 559
                        break;
                    }
                    float3 toLight_0 = _S582.pos_1 - _S481.p_3;
                    float d2_4 = dot(toLight_0, toLight_0);
                    if(d2_4 < 9.99999993922529029e-09f)
                    {

#line 564
                        pk_0 = pk_0 + 1U;

#line 553
                        continue;
                    }

#line 565
                    float dist_2 = sqrt(d2_4);
                    float3 wi_4 = toLight_0 / float3(dist_2) ;
                    float3 wiLightToCam_0 = - wi_4;

                    float cosCam_0 = dot(_S481.n_4, wi_4);
                    float cosCamGeo_0 = dot(_S481.ng_3, wi_4);
                    float cosLight_0 = dot(_S582.ns_3, wiLightToCam_0);
                    float cosLightGeo_0 = dot(_S582.ng_5, wiLightToCam_0);
                    if(cosCam_0 <= 9.9999997473787516e-06f)
                    {

#line 573
                        hasSpecularCam_1 = true;

#line 573
                    }
                    else
                    {

#line 573
                        hasSpecularCam_1 = cosCamGeo_0 <= 9.9999997473787516e-06f;

#line 573
                    }

#line 573
                    if(hasSpecularCam_1)
                    {

#line 573
                        _S497 = true;

#line 573
                    }
                    else
                    {

#line 573
                        _S497 = cosLight_0 <= 9.9999997473787516e-06f;

#line 573
                    }

#line 573
                    if(_S497)
                    {

#line 573
                        inVolume_1 = true;

#line 573
                    }
                    else
                    {

#line 573
                        inVolume_1 = cosLightGeo_0 <= 9.9999997473787516e-06f;

#line 573
                    }

#line 573
                    if(inVolume_1)
                    {

#line 574
                        pk_0 = pk_0 + 1U;

#line 553
                        continue;
                    }

#line 577
                    float3 wiCamL_0 = float3(dot(wi_4, _S481.T_0), dot(wi_4, _S481.B_0), cosCam_0);

#line 577
                    thread Surface_0 _S583 = _S493;

#line 577
                    float3 _S584 = evalReflective_0(&_S583, woL_6, wiCamL_0, &kernelContext_53);

                    if((_S584.x + _S584.y + _S584.z) <= 0.0f)
                    {

#line 580
                        pk_0 = pk_0 + 1U;

#line 553
                        continue;
                    }

#line 553
                    thread VcmLightVertex_0 _S585 = _S582;

#line 583
                    thread float3 lT_0;

#line 583
                    thread float3 lB_0;

#line 583
                    thread float3 lWoCamL_0;

#line 583
                    Surface_0 _S586 = vcmMakeLightVertSurface_0(&_S585, wiLightToCam_0, &lT_0, &lB_0, &lWoCamL_0, &kernelContext_53);

                    float3 lWiLightL_0 = float3(dot(_S582.wo_2, lT_0), dot(_S582.wo_2, lB_0), max(dot(_S582.wo_2, _S582.ns_3), 9.9999997473787516e-06f));

#line 585
                    thread Surface_0 _S587 = _S586;

#line 585
                    float3 _S588 = evalReflective_0(&_S587, lWoCamL_0, lWiLightL_0, &kernelContext_53);

                    if((_S588.x + _S588.y + _S588.z) <= 0.0f)
                    {

#line 588
                        pk_0 = pk_0 + 1U;

#line 553
                        continue;
                    }

#line 553
                    bool _S589 = occluded_0(_S481.p_3, wi_4, dist_2 * 0.99900001287460327f, &kernelContext_53);

#line 590
                    if(_S589)
                    {

#line 591
                        pk_0 = pk_0 + 1U;

#line 553
                        continue;
                    }

#line 553
                    thread Surface_0 _S590 = _S493;

#line 553
                    float _S591 = reflectivePdf_0(&_S590, woL_6, wiCamL_0);

#line 553
                    thread VcmHitInfo_0 _S592 = _S481;

#line 595
                    thread float3 camRevWoL_0;

#line 595
                    Surface_0 _S593 = vcmMakeSurface_0(&_S592, wi_4, &camRevWoL_0, &kernelContext_53);

#line 595
                    thread Surface_0 _S594 = _S593;

#line 595
                    float _S595 = reflectivePdf_0(&_S594, camRevWoL_0, woL_6);

#line 595
                    thread Surface_0 _S596 = _S586;

#line 595
                    float _S597 = reflectivePdf_0(&_S596, lWoCamL_0, lWiLightL_0);

#line 595
                    thread VcmLightVertex_0 _S598 = _S582;

#line 601
                    thread float3 lT2_0;

#line 601
                    thread float3 lB2_0;

#line 601
                    thread float3 lWoLightL_0;

#line 601
                    Surface_0 _S599 = vcmMakeLightVertSurface_0(&_S598, _S582.wo_2, &lT2_0, &lB2_0, &lWoLightL_0, &kernelContext_53);

                    float3 lWiCamL_0 = float3(dot(wiLightToCam_0, lT2_0), dot(wiLightToCam_0, lB2_0), cosLight_0);

#line 603
                    thread Surface_0 _S600 = _S599;

#line 603
                    float _S601 = reflectivePdf_0(&_S600, lWoLightL_0, lWiCamL_0);


                    float camDirPdfA_0 = _S591 * cosLight_0 / d2_4;
                    float lightDirPdfA_0 = _S601 * cosCam_0 / d2_4;

                    if(((_S582.flags_1) & 1U) != 0U)
                    {

#line 609
                        float _S602 = vpf_0(25U, &kernelContext_53);

#line 609
                        emissionPdfW_1 = _S602;

#line 609
                    }
                    else
                    {

#line 609
                        emissionPdfW_1 = _S419;

#line 609
                    }

#line 614
                    float misWeight_4 = 1.0f / (vcmMis_0(camDirPdfA_0) * (emissionPdfW_1 + _S582.dVCM_1 + _S582.dVC_0 * vcmMis_0(_S597)) + 1.0f + vcmMis_0(lightDirPdfA_0) * (_S419 + (&mis_0)->dVCM_2 + (&mis_0)->dVC_1 * vcmMis_0(_S595)));



                    float geom_0 = cosLightGeo_0 / max(abs(dot(_S582.wo_2, _S582.ng_5)) * d2_4, 9.99999993922529029e-09f);

                    if((_S582.lambdaHero_1) > 0.0f)
                    {

#line 620
                        volTint_1 = thr_5 * spectralCmfRgb_0(_S582.lambdaHero_1) * float3((_S582.thr_2.x * spectralUpsample_0(_S584, _S582.lambdaHero_1) * spectralUpsample_0(_S588, _S582.lambdaHero_1) * geom_0 * misWeight_4)) ;

#line 620
                    }
                    else
                    {

#line 620
                        volTint_1 = thr_5 * _S582.thr_2.xyz * _S584 * _S588 * float3((geom_0 * misWeight_4)) ;

#line 620
                    }

#line 620
                    float3 _S603 = clampIndirect_0(_S491, volTint_1, &kernelContext_53);

#line 631
                    float3 radiance_11 = volSigmaA_1 + _S603;
                    if(lightingOn_0)
                    {

#line 633
                        if(_S445)
                        {

#line 633
                            si_0 = 0U;

#line 633
                        }
                        else
                        {

#line 633
                            si_0 = cls_4;

#line 633
                        }

#line 633
                        Parts_file_0(&parts_1, _S491, si_0, _S603);

#line 632
                    }

#line 632
                    vcmRecordGuideFeedback_0(_S582.guideKey_1, max(volTint_1, _S435), &kernelContext_53);

#line 632
                    volSigmaA_1 = radiance_11;

#line 553
                    pk_0 = pk_0 + 1U;

#line 553
                }

#line 551
            }
            else
            {

#line 551
                volSigmaA_1 = radiance_0;

#line 551
            }

#line 642
            if(_S430)
            {

#line 642
                hasSpecularCam_1 = _S418 > 9.99999993922529029e-09f;

#line 642
            }
            else
            {

#line 642
                hasSpecularCam_1 = false;

#line 642
            }

#line 642
            if(hasSpecularCam_1)
            {
                float _S604 = _S416 * _S416;
                float _S605 = _S417 * _S417;

                int3 _S606 = int3(floor(_S481.p_3 * float3(_S425)  - float3(0.5f) ));

#line 647
                dz_0 = int(0);

#line 647
                volTint_1 = _S435;

#line 647
                vmDirect_0 = _S435;

#line 647
                float3 vmIndirect_0 = _S435;

#line 652
                for(;;)
                {

#line 652
                    if(dz_0 <= int(1))
                    {
                    }
                    else
                    {

#line 652
                        break;
                    }

#line 652
                    dy_0 = int(0);
                    for(;;)
                    {

#line 653
                        if(dy_0 <= int(1))
                        {
                        }
                        else
                        {

#line 653
                            break;
                        }

#line 653
                        dx_0 = int(0);

#line 653
                        float3 vmSum_0 = volTint_1;

#line 653
                        float3 vmDirect_1 = vmDirect_0;

#line 653
                        float3 vmIndirect_1 = vmIndirect_0;
                        for(;;)
                        {

#line 654
                            if(dx_0 <= int(1))
                            {
                            }
                            else
                            {

#line 654
                                break;
                            }

                            uint _S607 = 262144U + vcmCellHash_0(_S606 + int3(dx_0, dy_0, dz_0));

#line 657
                            uint device* _S608 = (&kernelContext_53)->vcmGridCounts_0+_S607;

#line 657
                            uint cStart_1 = *_S608;

                            uint cellLen_1 = *((&kernelContext_53)->vcmGridCounts_0+(_S607 + 1U)) - *_S608;

#line 659
                            float3 vmSum_1;

#line 659
                            float3 vmDirect_2;

#line 659
                            float3 vmIndirect_2;
                            if(cellLen_1 == 0U)
                            {

#line 660
                                vmSum_1 = vmSum_0;

#line 660
                                vmDirect_2 = vmDirect_1;

#line 660
                                vmIndirect_2 = vmIndirect_1;
                                dx_0 = dx_0 + int(1);

#line 661
                                vmSum_0 = vmSum_1;

#line 661
                                vmDirect_1 = vmDirect_2;

#line 661
                                vmIndirect_1 = vmIndirect_2;

#line 654
                                continue;
                            }

#line 665
                            uint _S609 = min(cellLen_1, 24U);
                            float cellStep_1 = float(cellLen_1) / float(_S609);
                            bool _S610 = cellLen_1 > 24U;

#line 667
                            if(_S610)
                            {

#line 667
                                float _S611 = Rng_next_0(&rng_3);

#line 667
                                emissionPdfW_1 = _S611;

#line 667
                            }
                            else
                            {

#line 667
                                emissionPdfW_1 = 0.0f;

#line 667
                            }
                            if(_S610)
                            {

#line 668
                                directPdfW_1 = cellStep_1;

#line 668
                            }
                            else
                            {

#line 668
                                directPdfW_1 = 1.0f;

#line 668
                            }

#line 668
                            pk_0 = 0U;

#line 668
                            vmSum_1 = vmSum_0;

#line 668
                            float3 vmDirect_3 = vmDirect_1;

#line 668
                            float3 vmIndirect_3 = vmIndirect_1;

                            for(;;)
                            {

#line 670
                                if(pk_0 < _S609)
                                {
                                }
                                else
                                {

#line 670
                                    break;
                                }

                                if(_S610)
                                {

#line 673
                                    si_0 = cStart_1 + min(uint((float(pk_0) + emissionPdfW_1) * cellStep_1), cellLen_1 - 1U);

#line 673
                                }
                                else
                                {

#line 673
                                    si_0 = cStart_1 + pk_0;

#line 673
                                }

                                uint device* _S612 = (&kernelContext_53)->vcmGridSorted_0+si_0;

#line 675
                                uint vIdx_1 = *_S612;

                                thread float3 lvPos_1;
                                thread uint lvPathLen_1;

#line 678
                                thread uint lvFlags_1;

#line 678
                                vcmLoadLightVertexHeader_0(*_S612, &lvPos_1, &lvPathLen_1, &lvFlags_1, &kernelContext_53);

                                if((lvFlags_1 & 2U) != 0U)
                                {

#line 680
                                    vmDirect_2 = vmDirect_3;

#line 680
                                    vmIndirect_2 = vmIndirect_3;
                                    pk_0 = pk_0 + 1U;

#line 681
                                    vmDirect_3 = vmDirect_2;

#line 681
                                    vmIndirect_3 = vmIndirect_2;

#line 670
                                    continue;
                                }

#line 683
                                if((lvPathLen_1 + _S444 - 2U) > _S415)
                                {

#line 683
                                    vmDirect_2 = vmDirect_3;

#line 683
                                    vmIndirect_2 = vmIndirect_3;
                                    pk_0 = pk_0 + 1U;

#line 684
                                    vmDirect_3 = vmDirect_2;

#line 684
                                    vmIndirect_3 = vmIndirect_2;

#line 670
                                    continue;
                                }

#line 686
                                bool isCaustic_0 = (lvFlags_1 & 1U) != 0U;
                                if(isCaustic_0)
                                {

#line 687
                                    misWeight_0 = _S605;

#line 687
                                }
                                else
                                {

#line 687
                                    misWeight_0 = _S604;

#line 687
                                }
                                float3 diff_1 = _S481.p_3 - lvPos_1;
                                float dist2_0 = dot(diff_1, diff_1);
                                if(dist2_0 >= misWeight_0)
                                {

#line 690
                                    vmDirect_2 = vmDirect_3;

#line 690
                                    vmIndirect_2 = vmIndirect_3;
                                    pk_0 = pk_0 + 1U;

#line 691
                                    vmDirect_3 = vmDirect_2;

#line 691
                                    vmIndirect_3 = vmIndirect_2;

#line 670
                                    continue;
                                }

#line 693
                                thread float4 lvThr_1;
                                thread float lvDVCM_1;

#line 694
                                thread float lvDVM_1;

#line 694
                                thread float lvLambdaHero_1;
                                thread float3 lvWo_1;

#line 695
                                thread float3 lvNg_1;
                                thread uint lvGuideKey_1;

#line 696
                                vcmLoadLightVertexForVm_0(vIdx_1, &lvThr_1, &lvDVCM_1, &lvDVM_1, &lvLambdaHero_1, &lvWo_1, &lvNg_1, &lvGuideKey_1, &kernelContext_53);

                                if((dot(_S481.ng_3, lvNg_1)) < 0.5f)
                                {

#line 698
                                    vmDirect_2 = vmDirect_3;

#line 698
                                    vmIndirect_2 = vmIndirect_3;
                                    pk_0 = pk_0 + 1U;

#line 699
                                    vmDirect_3 = vmDirect_2;

#line 699
                                    vmIndirect_3 = vmIndirect_2;

#line 670
                                    continue;
                                }

#line 701
                                float cosLight_1 = dot(_S481.n_4, lvWo_1);
                                float cosLightGeo_1 = dot(_S481.ng_3, lvWo_1);
                                if(cosLight_1 <= 9.9999997473787516e-06f)
                                {

#line 703
                                    _S497 = true;

#line 703
                                }
                                else
                                {

#line 703
                                    _S497 = cosLightGeo_1 <= 9.9999997473787516e-06f;

#line 703
                                }

#line 703
                                if(_S497)
                                {

#line 703
                                    vmDirect_2 = vmDirect_3;

#line 703
                                    vmIndirect_2 = vmIndirect_3;
                                    pk_0 = pk_0 + 1U;

#line 704
                                    vmDirect_3 = vmDirect_2;

#line 704
                                    vmIndirect_3 = vmIndirect_2;

#line 670
                                    continue;
                                }

#line 706
                                float3 wiL_14 = float3(dot(lvWo_1, _S481.T_0), dot(lvWo_1, _S481.B_0), cosLight_1);

#line 706
                                thread Surface_0 _S613 = _S493;

#line 706
                                float3 _S614 = evalReflective_0(&_S613, woL_6, wiL_14, &kernelContext_53);

                                if((_S614.x + _S614.y + _S614.z) <= 0.0f)
                                {

#line 708
                                    vmDirect_2 = vmDirect_3;

#line 708
                                    vmIndirect_2 = vmIndirect_3;
                                    pk_0 = pk_0 + 1U;

#line 709
                                    vmDirect_3 = vmDirect_2;

#line 709
                                    vmIndirect_3 = vmIndirect_2;

#line 670
                                    continue;
                                }

#line 670
                                thread Surface_0 _S615 = _S493;

#line 670
                                float _S616 = reflectivePdf_0(&_S615, woL_6, wiL_14);

#line 713
                                if(!layeredBsdfCompiled_0)
                                {

#line 713
                                    if(!transmissionCompiled_0)
                                    {

#line 713
                                        inVolume_1 = true;

#line 713
                                    }
                                    else
                                    {

#line 713
                                        inVolume_1 = (_S493.transmission_3) == 0.0f;

#line 713
                                    }

#line 713
                                }
                                else
                                {

#line 713
                                    inVolume_1 = false;

#line 713
                                }

#line 713
                                if(inVolume_1)
                                {

                                    thread Surface_0 revSurf_0 = _S493;
                                    (&revSurf_0)->fSel_0 = fresnelDielectric_0(cosLight_1, _S493.ior_5);

#line 717
                                    thread Surface_0 _S617 = revSurf_0;

#line 717
                                    float _S618 = reflectivePdf_0(&_S617, wiL_14, woL_6);

#line 717
                                    visTotal_2 = _S618;

#line 713
                                }
                                else
                                {

#line 713
                                    thread VcmHitInfo_0 _S619 = _S481;

#line 722
                                    thread float3 revWoL_4;

#line 722
                                    Surface_0 _S620 = vcmMakeSurface_0(&_S619, lvWo_1, &revWoL_4, &kernelContext_53);

#line 722
                                    thread Surface_0 _S621 = _S620;

#line 722
                                    float _S622 = reflectivePdf_0(&_S621, revWoL_4, woL_6);

#line 722
                                    visTotal_2 = _S622;

#line 713
                                }

#line 727
                                if(isCaustic_0)
                                {

#line 727
                                    visLit_2 = _S427;

#line 727
                                }
                                else
                                {

#line 727
                                    visLit_2 = _S420;

#line 727
                                }
                                if(isCaustic_0)
                                {

#line 728
                                    etaHere_0 = _S426;

#line 728
                                }
                                else
                                {

#line 728
                                    etaHere_0 = _S418;

#line 728
                                }


                                float misWeight_5 = 1.0f / (lvDVCM_1 * visLit_2 + lvDVM_1 * vcmMis_0(_S616) + 1.0f + ((&mis_0)->dVCM_2 * visLit_2 + (&mis_0)->dVM_2 * vcmMis_0(visTotal_2)));


                                float kernelNorm_0 = 2.0f * (1.0f - dist2_0 / misWeight_0) / max(etaHere_0, 9.99999993922529029e-09f) * directPdfW_1;

#line 734
                                float3 contrib_1;

                                if(lvLambdaHero_1 > 0.0f)
                                {

#line 736
                                    contrib_1 = spectralCmfRgb_0(lvLambdaHero_1) * float3((lvThr_1.x * (spectralUpsample_0(_S614, lvLambdaHero_1) / cosLightGeo_1) * (kernelNorm_0 * misWeight_5))) ;

#line 736
                                }
                                else
                                {

#line 736
                                    contrib_1 = lvThr_1.xyz * (_S614 / float3(cosLightGeo_1) ) * float3((kernelNorm_0 * misWeight_5)) ;

#line 736
                                }

#line 746
                                float3 vmSum_2 = vmSum_1 + contrib_1;
                                if(lightingOn_0)
                                {

#line 747
                                    track_0 = _S445;

#line 747
                                }
                                else
                                {

#line 747
                                    track_0 = false;

#line 747
                                }

#line 747
                                if(track_0)
                                {
                                    if(lvPathLen_1 == 2U)
                                    {

#line 749
                                        _S411 = !isCaustic_0;

#line 749
                                    }
                                    else
                                    {

#line 749
                                        _S411 = false;

#line 749
                                    }

#line 749
                                    if(_S411)
                                    {

#line 749
                                        vmDirect_2 = vmDirect_3 + contrib_1;

#line 749
                                        vmIndirect_2 = vmIndirect_3;

#line 749
                                    }
                                    else
                                    {
                                        float3 vmIndirect_4 = vmIndirect_3 + contrib_1;

#line 752
                                        vmDirect_2 = vmDirect_3;

#line 752
                                        vmIndirect_2 = vmIndirect_4;

#line 749
                                    }

#line 747
                                }
                                else
                                {

#line 747
                                    vmDirect_2 = vmDirect_3;

#line 747
                                    vmIndirect_2 = vmIndirect_3;

#line 747
                                }

#line 754
                                if(iteration_0 < 32U)
                                {

#line 754
                                    _S411 = ((pixel_3 + pk_0) & 7U) == 0U;

#line 754
                                }
                                else
                                {

#line 754
                                    _S411 = false;

#line 754
                                }

#line 754
                                if(_S411)
                                {

#line 754
                                    vcmRecordGuideFeedback_0(lvGuideKey_1, max(thr_5 * contrib_1, _S435), &kernelContext_53);

#line 754
                                }

#line 754
                                vmSum_1 = vmSum_2;

#line 670
                                pk_0 = pk_0 + 1U;

#line 670
                                vmDirect_3 = vmDirect_2;

#line 670
                                vmIndirect_3 = vmIndirect_2;

#line 670
                            }

#line 670
                            vmDirect_2 = vmDirect_3;

#line 670
                            vmIndirect_2 = vmIndirect_3;

#line 654
                            dx_0 = dx_0 + int(1);

#line 654
                            vmSum_0 = vmSum_1;

#line 654
                            vmDirect_1 = vmDirect_2;

#line 654
                            vmIndirect_1 = vmIndirect_2;

#line 654
                        }

#line 653
                        dy_0 = dy_0 + int(1);

#line 653
                        volTint_1 = vmSum_0;

#line 653
                        vmDirect_0 = vmDirect_1;

#line 653
                        vmIndirect_0 = vmIndirect_1;

#line 653
                    }

#line 652
                    dz_0 = dz_0 + int(1);

#line 652
                }

#line 652
                float3 _S623 = clampIndirect_0(_S491, thr_5 * volTint_1, &kernelContext_53);

#line 759
                float3 radiance_12 = volSigmaA_1 + _S623;
                if(lightingOn_0)
                {
                    if(_S445)
                    {
                        (&parts_1)->directDiffuse_0 = (&parts_1)->directDiffuse_0 + thr_5 * vmDirect_0;

#line 764
                        float3 _S624 = clampIndirect_0(1U, thr_5 * vmIndirect_0, &kernelContext_53);
                        (&parts_1)->indirectDiffuse_0 = (&parts_1)->indirectDiffuse_0 + _S624;

#line 762
                    }
                    else
                    {

#line 769
                        Parts_file_0(&parts_1, _S491, cls_4, _S623);

#line 762
                    }

#line 760
                }

#line 760
                volTint_1 = radiance_12;

#line 642
            }
            else
            {

#line 642
                volTint_1 = volSigmaA_1;

#line 642
            }

#line 642
            radiance_0 = volTint_1;

#line 285
        }
        else
        {

#line 285
            radiance_0 = radiance_4;

#line 285
            visTotal_1 = visTotal_3;

#line 285
            visLit_1 = visLit_3;

#line 285
        }

#line 285
        thread VcmHitInfo_0 _S625 = _S481;

#line 285
        VcmBsdfSample_0 _S626 = vcmSampleBsdf_0(&_S625, wo_5, false, &rng_3, &kernelContext_53);

#line 779
        if(!_S626.ok_0)
        {

#line 780
            break;
        }
        if(_S445)
        {

#line 782
            cls_5 = _S626.lobeCls_0;

#line 782
        }
        else
        {

#line 782
            cls_5 = cls_4;

#line 782
        }


        float3 thr_8 = thr_5 * _S626.weight_0;
        if(any(isnan(thr_8)))
        {

#line 786
            _S496 = true;

#line 786
        }
        else
        {

#line 786
            _S496 = any(isinf(thr_8));

#line 786
        }

#line 786
        if(_S496)
        {

#line 786
            chooseEnv_0 = true;

#line 786
        }
        else
        {

#line 786
            chooseEnv_0 = (thr_8.x + thr_8.y + thr_8.z) <= 0.0f;

#line 786
        }

#line 786
        if(chooseEnv_0)
        {

#line 787
            break;
        }
        if(_S626.isDelta_0)
        {

            (&mis_0)->dVCM_2 = 0.0f;
            float cMis_0 = vcmMis_0(_S626.cosOut_1);
            (&mis_0)->dVC_1 = (&mis_0)->dVC_1 * cMis_0;
            (&mis_0)->dVM_2 = (&mis_0)->dVM_2 * cMis_0;

#line 795
            hasSpecularCam_1 = true;

#line 789
        }
        else
        {

#line 799
            float invPdf_0 = 1.0f / max(_S626.pdfFwd_0, 9.99999997475242708e-07f);
            float factor_0 = vcmMis_0(_S626.cosOut_1 * invPdf_0);
            float revMis_0 = vcmMis_0(_S626.pdfRev_0);
            (&mis_0)->dVC_1 = factor_0 * ((&mis_0)->dVC_1 * revMis_0 + (&mis_0)->dVCM_2 + _S419);
            (&mis_0)->dVM_2 = factor_0 * ((&mis_0)->dVM_2 * revMis_0 + (&mis_0)->dVCM_2 * _S420 + 1.0f);
            (&mis_0)->dVCM_2 = vcmMis_0(invPdf_0);

#line 804
            hasSpecularCam_1 = hasSpecularCam_0;

#line 789
        }

#line 808
        if(depth_3 >= ((&kernelContext_53)->params_0)[int(82)])
        {
            float _S627 = max(thr_8.x, max(thr_8.y, thr_8.z));
            if(_S626.isDelta_0)
            {

#line 811
                _S497 = true;

#line 811
            }
            else
            {

#line 811
                _S497 = hasSpecularCam_1;

#line 811
            }
            if(_S497)
            {

#line 812
                misWeight_1 = clamp(_S627, 0.85000002384185791f, 0.98000001907348633f);

#line 812
            }
            else
            {

#line 812
                misWeight_1 = clamp(_S627, 0.10000000149011612f, 0.94999998807907104f);

#line 812
            }

            float _S628 = Rng_next_0(&rng_3);

#line 814
            if(_S628 > misWeight_1)
            {

#line 815
                break;
            }

#line 815
            thr_7 = thr_8 / float3(misWeight_1) ;

#line 808
        }
        else
        {

#line 808
            thr_7 = thr_8;

#line 808
        }

#line 820
        if(_S626.refracted_0)
        {
            if(_S481.outside_0)
            {

#line 822
                _S497 = (_S481.volDensity_0) > 0.0f;

#line 822
            }
            else
            {

#line 822
                _S497 = false;

#line 822
            }

#line 822
            if(_S497)
            {



                float3 _S629 = vcmBeerLambertSigmaA_0(_S481.volAbs_0, _S481.volDensity_0);

#line 827
                inVolume_1 = true;

#line 827
                misWeight_1 = _S481.volDensity_0;

#line 827
                volSigmaA_1 = _S629;

#line 827
                volTint_1 = _S481.volAbs_0;

#line 822
            }
            else
            {

#line 829
                if(!_S481.outside_0)
                {

#line 829
                    inVolume_1 = false;

#line 829
                    misWeight_1 = 0.0f;

#line 829
                    volSigmaA_1 = _S435;

#line 829
                }
                else
                {

#line 829
                    inVolume_1 = inVolume_0;

#line 829
                    misWeight_1 = volDensity_2;

#line 829
                    volSigmaA_1 = volSigmaA_0;

#line 829
                }

#line 829
                volTint_1 = volTint_0;

#line 822
            }

#line 820
        }
        else
        {

#line 820
            inVolume_1 = inVolume_0;

#line 820
            misWeight_1 = volDensity_2;

#line 820
            volSigmaA_1 = volSigmaA_0;

#line 820
            volTint_1 = volTint_0;

#line 820
        }

#line 837
        uint _S630 = _S450.inst_0 + 1U;

        if(_S626.refracted_0)
        {

#line 839
            vmDirect_0 = offsetRayT_0(_S481.hit_1, - _S481.ng_3, _S481.hitT_0);

#line 839
        }
        else
        {

#line 839
            vmDirect_0 = _S481.p_3;

#line 839
        }

#line 839
        org_5 = vmDirect_0;

#line 839
        dir_8 = _S626.wiWorld_0;

#line 839
        cls_4 = cls_5;

#line 839
        heroLam_0 = heroLam_1;

#line 839
        prevInst_1 = _S630;

#line 839
        hasSpecularCam_0 = hasSpecularCam_1;

#line 839
        thr_4 = thr_7;

#line 839
        pathLen_4 = pathLen_6;

#line 80
        uint _S457 = depth_3 + 1U;

#line 80
        inVolume_0 = inVolume_1;

#line 80
        volDensity_2 = misWeight_1;

#line 80
        volSigmaA_0 = volSigmaA_1;

#line 80
        volTint_0 = volTint_1;

#line 80
        depth_3 = _S457;

#line 80
        thr_3 = thr_4;

#line 80
        radiance_1 = radiance_0;

#line 80
        visTotal_3 = visTotal_1;

#line 80
        visLit_3 = visLit_1;

#line 80
    }

#line 842
    if(any(isnan(radiance_0)))
    {

#line 842
        hasBg_0 = true;

#line 842
    }
    else
    {

#line 842
        hasBg_0 = any(isinf(radiance_0));

#line 842
    }

#line 842
    if(hasBg_0)
    {

        if(lightingOn_0)
        {

#line 845
            (&parts_1)->total_0 = _S435;

#line 845
            (&parts_1)->directDiffuse_0 = _S435;

#line 845
            (&parts_1)->indirectDiffuse_0 = _S435;

#line 845
            (&parts_1)->specular_0 = _S435;

#line 845
            (&parts_1)->transmission_0 = _S435;

#line 845
            (&parts_1)->emission_0 = _S435;

#line 845
            visLit_1 = 0.0f;

#line 845
            visTotal_1 = 0.0f;

#line 845
        }

#line 845
        radiance_0 = _S435;

#line 842
    }

#line 853
    uint o_9 = 3U * pixel_3;
    float device* _S631 = (&kernelContext_53)->accum_0+o_9;

#line 854
    *_S631 = *_S631 + radiance_0.x;
    float device* _S632 = (&kernelContext_53)->accum_0+(o_9 + 1U);

#line 855
    *_S632 = *_S632 + radiance_0.y;
    float device* _S633 = (&kernelContext_53)->accum_0+(o_9 + 2U);

#line 856
    *_S633 = *_S633 + radiance_0.z;

    if(lightingOn_0)
    {
        uint lo_0 = 89U * pixel_3;
        if(any(((&parts_1)->directDiffuse_0) != _S435))
        {
            float device* _S634 = (&kernelContext_53)->lighting_0+lo_0;

#line 863
            *_S634 = *_S634 + (&parts_1)->directDiffuse_0.x;
            float device* _S635 = (&kernelContext_53)->lighting_0+(lo_0 + 1U);

#line 864
            *_S635 = *_S635 + (&parts_1)->directDiffuse_0.y;
            float device* _S636 = (&kernelContext_53)->lighting_0+(lo_0 + 2U);

#line 865
            *_S636 = *_S636 + (&parts_1)->directDiffuse_0.z;

#line 861
        }

#line 867
        if(any(((&parts_1)->indirectDiffuse_0) != _S435))
        {
            float device* _S637 = (&kernelContext_53)->lighting_0+(lo_0 + 3U);

#line 869
            *_S637 = *_S637 + (&parts_1)->indirectDiffuse_0.x;
            float device* _S638 = (&kernelContext_53)->lighting_0+(lo_0 + 4U);

#line 870
            *_S638 = *_S638 + (&parts_1)->indirectDiffuse_0.y;
            float device* _S639 = (&kernelContext_53)->lighting_0+(lo_0 + 5U);

#line 871
            *_S639 = *_S639 + (&parts_1)->indirectDiffuse_0.z;

#line 867
        }

#line 873
        if(any(((&parts_1)->specular_0) != _S435))
        {
            float device* _S640 = (&kernelContext_53)->lighting_0+(lo_0 + 6U);

#line 875
            *_S640 = *_S640 + (&parts_1)->specular_0.x;
            float device* _S641 = (&kernelContext_53)->lighting_0+(lo_0 + 7U);

#line 876
            *_S641 = *_S641 + (&parts_1)->specular_0.y;
            float device* _S642 = (&kernelContext_53)->lighting_0+(lo_0 + 8U);

#line 877
            *_S642 = *_S642 + (&parts_1)->specular_0.z;

#line 873
        }

#line 879
        if(any(((&parts_1)->transmission_0) != _S435))
        {
            float device* _S643 = (&kernelContext_53)->lighting_0+(lo_0 + 9U);

#line 881
            *_S643 = *_S643 + (&parts_1)->transmission_0.x;
            float device* _S644 = (&kernelContext_53)->lighting_0+(lo_0 + 10U);

#line 882
            *_S644 = *_S644 + (&parts_1)->transmission_0.y;
            float device* _S645 = (&kernelContext_53)->lighting_0+(lo_0 + 11U);

#line 883
            *_S645 = *_S645 + (&parts_1)->transmission_0.z;

#line 879
        }

#line 885
        if(any(((&parts_1)->emission_0) != _S435))
        {
            float device* _S646 = (&kernelContext_53)->lighting_0+(lo_0 + 12U);

#line 887
            *_S646 = *_S646 + (&parts_1)->emission_0.x;
            float device* _S647 = (&kernelContext_53)->lighting_0+(lo_0 + 13U);

#line 888
            *_S647 = *_S647 + (&parts_1)->emission_0.y;
            float device* _S648 = (&kernelContext_53)->lighting_0+(lo_0 + 14U);

#line 889
            *_S648 = *_S648 + (&parts_1)->emission_0.z;

#line 885
        }

#line 891
        if(visLit_1 != 0.0f)
        {

#line 892
            float device* _S649 = (&kernelContext_53)->lighting_0+(lo_0 + 15U);

#line 892
            *_S649 = *_S649 + visLit_1;

#line 891
        }

        if(visTotal_1 != 0.0f)
        {

#line 894
            float device* _S650 = (&kernelContext_53)->lighting_0+(lo_0 + 16U);

#line 894
            *_S650 = *_S650 + visTotal_1;

#line 893
        }

#line 858
    }

#line 896
    return;
}

