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
            

#line 81 "shaders/include/pt_core.slang"
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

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
    uint device* counts_0;
    uint device* queueIn_0;
    uint device* state_0;
    uint device* hits_0;
    float device* lighting_0;
    float device* emitCdf_0;
    uint device* lights_0;
    float device* emitters_0;
    float device* envMarginal_0;
    float device* envCond_0;
    float device* envPixels_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* instances_0;
    float device* materials_0;
    uint device* indices_0;
    float device* positions_0;
    float device* uvs_0;
    uint device* texInfo_0;
    TexHeap_default_0 constant* texHeap_0;
    float device* restir_0;
    float device* vnormals_0;
    uint device* guideGrid_0;
    uint device* sceneExt_0;
    uint device* queueOut_0;
    uint device* shadowQueue_0;
    float device* pixelStats_0;
    float device* accum_0;
};


#line 118 "shaders/include/wf_state.slang"
uint queuedPath_0(uint i_0, uint depth_0, KernelContext_0 thread* kernelContext_0)
{

#line 118
    bool _S1;

#line 118
    if(depth_0 == 0U)
    {

#line 118
        _S1 = kernelContext_0->params_0[int(32)] == 0U;

#line 118
    }
    else
    {

#line 118
        _S1 = false;

#line 118
    }

#line 118
    uint _S2;

#line 118
    if(_S1)
    {

#line 118
        _S2 = i_0;

#line 118
    }
    else
    {

#line 118
        _S2 = kernelContext_0->queueIn_0[i_0];

#line 118
    }

#line 118
    return _S2;
}


#line 100 "shaders/include/pt_core.slang"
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
    uint _S3 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S3].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S3].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 141
    return (as_type<float>((kernelContext_1->params_0[i_1])));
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
    float _S4 = q_0.y * fn_0;

#line 1183
    float _S5 = min(floor(_S4), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S5 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S4 - _S5)) );
}


#line 107
struct Rng_0
{
    uint state_1;
};


#line 110
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S6 = pcg_0(this_0->state_1);

#line 112
    this_0->state_1 = _S6;
    return float(_S6 >> 8U) * 5.9604644775390625e-08f;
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
    bool restir_1;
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
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1198
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 1199
        fullW_0 = kernelContext_2->params_0[int(108)];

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
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 1200
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 1200
    }
    else
    {

#line 1200
        fullH_0 = h_0;

#line 1200
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1206
    float _S7 = pf_0(2U, kernelContext_2);

#line 1206
    float _S8 = pf_0(105U, kernelContext_2);

#line 1206
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 1208
        float _S9 = pf_0(105U, kernelContext_2);

#line 1208
        pixelAspect_0 = _S9;

#line 1208
    }
    else
    {

#line 1208
        pixelAspect_0 = 1.0f;

#line 1208
    }
    float _S10 = float(fullW_0);

#line 1209
    float _S11 = float(fullH_0);

#line 1209
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 1210
    float _S13 = pf_0(39U, kernelContext_2);

#line 1210
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 1211
    float _S15 = pf_0(40U, kernelContext_2);

#line 1211
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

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
    float _S16 = pf_0(3U, kernelContext_2);

#line 1213
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 1219
        float _S18 = pf_0(104U, kernelContext_2);

#line 1219
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 1220
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 1224
            lens_0 = lens_1;

#line 1224
            dc_0 = _S20;

#line 1220
        }
        else
        {

#line 1228
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 1228
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 1230
            lens_0 = lens_2;

#line 1230
            dc_0 = _S23;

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
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 1241
        float st_0 = _S25 * _S24;

#line 1241
        float _S26 = pf_0(9U, kernelContext_2);

#line 1241
        float _S27 = pf_0(13U, kernelContext_2);

#line 1241
        float _S28 = pf_0(17U, kernelContext_2);

#line 1248
        float3 _S29 = float3(_S26, _S27, _S28);

#line 1248
        float _S30 = pf_0(87U, kernelContext_2);

#line 1248
        float _S31 = pf_0(91U, kernelContext_2);

#line 1248
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 1247
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 1247
        float _S34 = pf_0(10U, kernelContext_2);

#line 1247
        float _S35 = pf_0(14U, kernelContext_2);

#line 1247
        float _S36 = pf_0(18U, kernelContext_2);

#line 1253
        float3 _S37 = float3(_S34, _S35, _S36);

#line 1253
        float _S38 = pf_0(88U, kernelContext_2);

#line 1253
        float _S39 = pf_0(92U, kernelContext_2);

#line 1253
        float _S40 = pf_0(96U, kernelContext_2);

#line 1252
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 1252
        float _S41 = pf_0(11U, kernelContext_2);

#line 1252
        float _S42 = pf_0(15U, kernelContext_2);

#line 1252
        float _S43 = pf_0(19U, kernelContext_2);

#line 1258
        float3 _S44 = float3(_S41, _S42, _S43);

#line 1258
        float _S45 = pf_0(89U, kernelContext_2);

#line 1258
        float _S46 = pf_0(93U, kernelContext_2);

#line 1258
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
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
            uint _S48 = 4U * r_1;

#line 1272
            uint _S49 = 8U + _S48;

#line 1272
            uint _S50 = 9U + _S48;

#line 1272
            uint _S51 = 10U + _S48;

#line 1272
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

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
    (&s_1)->rng_0 = (&rng_1)->state_1;
    (&s_1)->cls_0 = 0U;
    (&s_1)->lambda_0 = -1.0f;
    (&s_1)->pathLen_0 = 0.0f;
    (&s_1)->misPrev_0 = false;
    (&s_1)->restir_1 = false;
    (&s_1)->gi_0 = false;
    (&s_1)->qPrev_0 = 0.0f;
    (&s_1)->prevInst_0 = 0U;
    (&s_1)->prevN_0 = 0U;
    (&s_1)->prevPTree_0 = 0.0f;
    (&s_1)->prevPEnv_0 = 0.0f;
    (&s_1)->prevTransmissive_0 = false;
    (&s_1)->visLit_0 = 0.0f;
    (&s_1)->visTotal_0 = 0.0f;
    float3 _S52 = float3(0.0f) ;

#line 1293
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 1293
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 1293
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 1293
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 1293
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 1293
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 3983
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 3983
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 3983
    return _S53;
}


#line 32 "shaders/include/wf_state.slang"
uint pathCount_0(KernelContext_0 thread* kernelContext_4)
{

#line 32
    return kernelContext_4->params_0[int(31)];
}

float getF_0(uint f_0, uint p_0, KernelContext_0 thread* kernelContext_5)
{

#line 35
    uint _S54 = pathCount_0(kernelContext_5);

#line 35
    return (as_type<float>((*(kernelContext_5->state_0+(f_0 * _S54 + p_0)))));
}


#line 37
float3 get3_0(uint f_1, uint p_1, KernelContext_0 thread* kernelContext_6)
{

#line 37
    float _S55 = getF_0(f_1, p_1, kernelContext_6);

#line 37
    float _S56 = getF_0(f_1 + 1U, p_1, kernelContext_6);

#line 37
    float _S57 = getF_0(f_1 + 2U, p_1, kernelContext_6);

#line 37
    return float3(_S55, _S56, _S57);
}


#line 76 "shaders/include/pt_core.slang"
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 76 "shaders/include/wf_state.slang"
PathState_0 loadPath_0(uint p_2, uint depth_1, KernelContext_0 thread* kernelContext_7)
{
    if(depth_1 == 0U)
    {

#line 79
        uint _S58 = p_2 % kernelContext_7->params_0[int(0)];

#line 79
        uint _S59 = p_2 / kernelContext_7->params_0[int(0)];

#line 79
        PathState_0 _S60 = generatePath_0(_S58, _S59, kernelContext_7);

#line 79
        return _S60;
    }

#line 79
    uint _S61 = pathCount_0(kernelContext_7);

    thread PathState_0 s_2;

#line 81
    float3 _S62 = get3_0(0U, p_2, kernelContext_7);
    (&s_2)->org_0 = _S62;

#line 82
    float3 _S63 = get3_0(3U, p_2, kernelContext_7);
    (&s_2)->dir_0 = _S63;

#line 83
    float3 _S64 = get3_0(6U, p_2, kernelContext_7);
    (&s_2)->thr_0 = _S64;
    (&s_2)->rng_0 = *(kernelContext_7->state_0+(9U * _S61 + p_2));
    uint device* _S65 = kernelContext_7->state_0+(10U * _S61 + p_2);

#line 86
    uint flags_0 = *_S65;
    (&s_2)->cls_0 = (*_S65) & 3U;

#line 87
    float _S66 = getF_0(16U, p_2, kernelContext_7);
    (&s_2)->lambda_0 = _S66;
    (&s_2)->misPrev_0 = (flags_0 & 16U) != 0U;
    (&s_2)->restir_1 = (flags_0 & 32U) != 0U;
    (&s_2)->gi_0 = (flags_0 & 64U) != 0U;
    (&s_2)->prevTransmissive_0 = (flags_0 & 128U) != 0U;
    (&s_2)->prevInst_0 = flags_0 >> 8U;

#line 93
    float _S67 = getF_0(11U, p_2, kernelContext_7);
    (&s_2)->pathLen_0 = _S67;

#line 94
    float _S68 = getF_0(12U, p_2, kernelContext_7);
    (&s_2)->qPrev_0 = _S68;
    (&s_2)->prevN_0 = *(kernelContext_7->state_0+(17U * _S61 + p_2));

#line 96
    float _S69 = getF_0(18U, p_2, kernelContext_7);
    (&s_2)->prevPTree_0 = _S69;

#line 97
    float _S70 = getF_0(19U, p_2, kernelContext_7);
    (&s_2)->prevPEnv_0 = _S70;
    float3 _S71 = float3(0.0f) ;

#line 99
    (&(&s_2)->parts_0)->total_0 = _S71;

#line 99
    (&(&s_2)->parts_0)->directDiffuse_0 = _S71;

#line 99
    (&(&s_2)->parts_0)->indirectDiffuse_0 = _S71;

#line 99
    (&(&s_2)->parts_0)->specular_0 = _S71;

#line 99
    (&(&s_2)->parts_0)->transmission_0 = _S71;

#line 99
    (&(&s_2)->parts_0)->emission_0 = _S71;

#line 99
    float3 _S72 = get3_0(13U, p_2, kernelContext_7);
    (&(&s_2)->parts_0)->total_0 = _S72;
    (&s_2)->visLit_0 = 0.0f;
    (&s_2)->visTotal_0 = 0.0f;

#line 102
    bool _S73;
    if(lightingCompiled_0)
    {

#line 103
        _S73 = kernelContext_7->params_0[int(28)] != 0U;

#line 103
    }
    else
    {

#line 103
        _S73 = false;

#line 103
    }

#line 103
    if(_S73)
    {

#line 103
        float3 _S74 = get3_0(20U, p_2, kernelContext_7);

        (&(&s_2)->parts_0)->directDiffuse_0 = _S74;

#line 105
        float3 _S75 = get3_0(23U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->indirectDiffuse_0 = _S75;

#line 106
        float3 _S76 = get3_0(26U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->specular_0 = _S76;

#line 107
        float3 _S77 = get3_0(29U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->transmission_0 = _S77;

#line 108
        float3 _S78 = get3_0(32U, p_2, kernelContext_7);
        (&(&s_2)->parts_0)->emission_0 = _S78;

#line 109
        float _S79 = getF_0(35U, p_2, kernelContext_7);
        (&s_2)->visLit_0 = _S79;

#line 110
        float _S80 = getF_0(36U, p_2, kernelContext_7);
        (&s_2)->visTotal_0 = _S80;

#line 103
    }

#line 113
    return s_2;
}


#line 82 "shaders/include/pt_core.slang"
constant bool fc_volumesCompiled_0 [[function_constant(8)]];
constant bool volumesCompiled_0 = is_function_constant_defined(fc_volumesCompiled_0) ? fc_volumesCompiled_0 : false;

#line 13 "shaders/include/volume.slang"
struct VolumeHeader_0
{
    float3 bmin_0;
    float densityScale_0;
    float3 bmax_0;
    float emissionScale_0;
    float3 albedo_0;
    float anisotropy_0;
    uint3 dim_0;
    uint flags_1;
    float majGlobal_0;
    uint3 mdim_0;
    uint macroOff_0;
    uint densOff_0;
    uint emOff_0;
};

VolumeHeader_0 loadVolumeHeader_0(uint device* sceneExt_1, uint volBase_0, uint vi_0)
{
    uint h_1 = volBase_0 + vi_0 * 24U;
    thread VolumeHeader_0 v_2;
    (&v_2)->bmin_0 = float3((as_type<float>((sceneExt_1[h_1]))), (as_type<float>((sceneExt_1[h_1 + 1U]))), (as_type<float>((sceneExt_1[h_1 + 2U]))));
    (&v_2)->densityScale_0 = (as_type<float>((sceneExt_1[h_1 + 3U])));
    (&v_2)->bmax_0 = float3((as_type<float>((sceneExt_1[h_1 + 4U]))), (as_type<float>((sceneExt_1[h_1 + 5U]))), (as_type<float>((sceneExt_1[h_1 + 6U]))));
    (&v_2)->emissionScale_0 = (as_type<float>((sceneExt_1[h_1 + 7U])));
    (&v_2)->albedo_0 = float3((as_type<float>((sceneExt_1[h_1 + 8U]))), (as_type<float>((sceneExt_1[h_1 + 9U]))), (as_type<float>((sceneExt_1[h_1 + 10U]))));
    (&v_2)->anisotropy_0 = (as_type<float>((sceneExt_1[h_1 + 11U])));
    (&v_2)->dim_0 = uint3(sceneExt_1[h_1 + 12U], sceneExt_1[h_1 + 13U], sceneExt_1[h_1 + 14U]);
    (&v_2)->flags_1 = sceneExt_1[h_1 + 15U];
    (&v_2)->majGlobal_0 = (as_type<float>((sceneExt_1[h_1 + 16U])));
    (&v_2)->mdim_0 = uint3(sceneExt_1[h_1 + 17U], sceneExt_1[h_1 + 18U], sceneExt_1[h_1 + 19U]);
    (&v_2)->macroOff_0 = sceneExt_1[h_1 + 20U];
    (&v_2)->densOff_0 = sceneExt_1[h_1 + 21U];
    (&v_2)->emOff_0 = sceneExt_1[h_1 + 22U];
    return v_2;
}

bool volumeIntersectAABB_0(float3 org_1, float3 dir_1, float3 bmin_1, float3 bmax_1, float tMax_0, float thread* t0_0, float thread* t1_0)
{

    float _S81 = dir_1.x;

#line 53
    float _S82;

#line 53
    if((abs(_S81)) > 9.99999993922529029e-09f)
    {

#line 53
        _S82 = 1.0f / _S81;

#line 53
    }
    else
    {

#line 53
        _S82 = 1.00000001504746622e+30f;

#line 53
    }
    float _S83 = dir_1.y;

#line 54
    float _S84;

#line 54
    if((abs(_S83)) > 9.99999993922529029e-09f)
    {

#line 54
        _S84 = 1.0f / _S83;

#line 54
    }
    else
    {

#line 54
        _S84 = 1.00000001504746622e+30f;

#line 54
    }
    float _S85 = dir_1.z;

#line 55
    float _S86;

#line 55
    if((abs(_S85)) > 9.99999993922529029e-09f)
    {

#line 55
        _S86 = 1.0f / _S85;

#line 55
    }
    else
    {

#line 55
        _S86 = 1.00000001504746622e+30f;

#line 55
    }

#line 52
    float3 invD_0 = float3(_S82, _S84, _S86);

#line 57
    float3 ta_0 = (bmin_1 - org_1) * invD_0;
    float3 tb_0 = (bmax_1 - org_1) * invD_0;
    float3 _S87 = min(ta_0, tb_0);
    float3 _S88 = max(ta_0, tb_0);
    *t0_0 = max(9.9999997473787516e-06f, max(_S87.x, max(_S87.y, _S87.z)));
    float _S89 = min(tMax_0, min(_S88.x, min(_S88.y, _S88.z)));

#line 62
    *t1_0 = _S89;
    return _S89 > (*t0_0 + 9.99999997475242708e-07f);
}


#line 105
float3 volumeSampleEmission_0(uint device* sceneExt_2, const VolumeHeader_0 thread* v_3, float3 p_3)
{

#line 105
    bool _S90;

    if(((v_3->flags_1) & 1U) == 0U)
    {

#line 107
        _S90 = true;

#line 107
    }
    else
    {

#line 107
        _S90 = (v_3->emissionScale_0) <= 0.0f;

#line 107
    }

#line 107
    if(_S90)
    {

#line 108
        return float3(0.0f) ;
    }
    float3 f_2 = saturate((p_3 - v_3->bmin_0) / (v_3->bmax_0 - v_3->bmin_0)) * float3(v_3->dim_0) - float3(0.5f) ;

#line 110
    int3 _S91 = int3(int(1)) ;
    int3 _S92 = int3(v_3->dim_0) - _S91;

#line 111
    int3 i0_0 = clamp(int3(floor(f_2)), int3(int(0), int(0), int(0)), _S92);
    int3 _S93 = min(i0_0 + _S91, _S92);
    float3 w_2 = saturate(f_2 - float3(i0_0));

    uint nx_0 = v_3->dim_0.x;
    uint ny_0 = v_3->dim_0.y;
    uint z0_0 = uint(i0_0.z) * ny_0;
    uint z1_0 = uint(_S93.z) * ny_0;
    uint _S94 = uint(i0_0.y);

#line 119
    uint y00_0 = (_S94 + z0_0) * nx_0;
    uint _S95 = uint(_S93.y);

#line 120
    uint y10_0 = (_S95 + z0_0) * nx_0;
    uint y01_0 = (_S94 + z1_0) * nx_0;
    uint y11_0 = (_S95 + z1_0) * nx_0;
    uint x0_0 = uint(i0_0.x);
    uint x1_0 = uint(_S93.x);

    uint o000_0 = v_3->emOff_0 + 3U * (y00_0 + x0_0);
    uint o100_0 = v_3->emOff_0 + 3U * (y00_0 + x1_0);
    uint o010_0 = v_3->emOff_0 + 3U * (y10_0 + x0_0);
    uint o110_0 = v_3->emOff_0 + 3U * (y10_0 + x1_0);
    uint o001_0 = v_3->emOff_0 + 3U * (y01_0 + x0_0);
    uint o101_0 = v_3->emOff_0 + 3U * (y01_0 + x1_0);
    uint o011_0 = v_3->emOff_0 + 3U * (y11_0 + x0_0);
    uint o111_0 = v_3->emOff_0 + 3U * (y11_0 + x1_0);

#line 144
    float3 _S96 = float3(w_2.x) ;



    float3 _S97 = float3(w_2.y) ;

    return max(float3(0.0f) , mix(mix(mix(float3((as_type<float>((sceneExt_2[o000_0]))), (as_type<float>((sceneExt_2[o000_0 + 1U]))), (as_type<float>((sceneExt_2[o000_0 + 2U])))), float3((as_type<float>((sceneExt_2[o100_0]))), (as_type<float>((sceneExt_2[o100_0 + 1U]))), (as_type<float>((sceneExt_2[o100_0 + 2U])))), _S96), mix(float3((as_type<float>((sceneExt_2[o010_0]))), (as_type<float>((sceneExt_2[o010_0 + 1U]))), (as_type<float>((sceneExt_2[o010_0 + 2U])))), float3((as_type<float>((sceneExt_2[o110_0]))), (as_type<float>((sceneExt_2[o110_0 + 1U]))), (as_type<float>((sceneExt_2[o110_0 + 2U])))), _S96), _S97), mix(mix(float3((as_type<float>((sceneExt_2[o001_0]))), (as_type<float>((sceneExt_2[o001_0 + 1U]))), (as_type<float>((sceneExt_2[o001_0 + 2U])))), float3((as_type<float>((sceneExt_2[o101_0]))), (as_type<float>((sceneExt_2[o101_0 + 1U]))), (as_type<float>((sceneExt_2[o101_0 + 2U])))), _S96), mix(float3((as_type<float>((sceneExt_2[o011_0]))), (as_type<float>((sceneExt_2[o011_0 + 1U]))), (as_type<float>((sceneExt_2[o011_0 + 2U])))), float3((as_type<float>((sceneExt_2[o111_0]))), (as_type<float>((sceneExt_2[o111_0 + 1U]))), (as_type<float>((sceneExt_2[o111_0 + 2U])))), _S96), _S97), float3(w_2.z) ) * float3(v_3->emissionScale_0) );
}


#line 66
float volumeSampleSigmaT_0(uint device* sceneExt_3, const VolumeHeader_0 thread* v_4, float3 p_4)
{

#line 66
    float _S98 = v_4->densityScale_0;

    if((v_4->densityScale_0) <= 0.0f)
    {

#line 69
        return 0.0f;
    }
    float3 f_3 = saturate((p_4 - v_4->bmin_0) / (v_4->bmax_0 - v_4->bmin_0)) * float3(v_4->dim_0) - float3(0.5f) ;

#line 71
    int3 _S99 = int3(int(1)) ;
    int3 _S100 = int3(v_4->dim_0) - _S99;

#line 72
    int3 i0_1 = clamp(int3(floor(f_3)), int3(int(0), int(0), int(0)), _S100);
    int3 _S101 = min(i0_1 + _S99, _S100);
    float3 w_3 = saturate(f_3 - float3(i0_1));

    uint nx_1 = v_4->dim_0.x;
    uint ny_1 = v_4->dim_0.y;
    uint z0_1 = uint(i0_1.z) * ny_1;
    uint z1_1 = uint(_S101.z) * ny_1;
    uint _S102 = uint(i0_1.y);
    uint _S103 = uint(_S101.y);


    uint x0_1 = uint(i0_1.x);
    uint x1_1 = uint(_S101.x);

    uint _S104 = v_4->densOff_0 + (_S102 + z0_1) * nx_1;

    uint _S105 = v_4->densOff_0 + (_S103 + z0_1) * nx_1;

    uint _S106 = v_4->densOff_0 + (_S102 + z1_1) * nx_1;

    uint _S107 = v_4->densOff_0 + (_S103 + z1_1) * nx_1;


    float _S108 = w_3.x;



    float _S109 = w_3.y;

    return max(0.0f, mix(mix(mix((as_type<float>((sceneExt_3[_S104 + x0_1]))), (as_type<float>((sceneExt_3[_S104 + x1_1]))), _S108), mix((as_type<float>((sceneExt_3[_S105 + x0_1]))), (as_type<float>((sceneExt_3[_S105 + x1_1]))), _S108), _S109), mix(mix((as_type<float>((sceneExt_3[_S106 + x0_1]))), (as_type<float>((sceneExt_3[_S106 + x1_1]))), _S108), mix((as_type<float>((sceneExt_3[_S107 + x0_1]))), (as_type<float>((sceneExt_3[_S107 + x1_1]))), _S108), _S109), w_3.z) * _S98);
}


#line 304
bool volumeDeltaTrackOne_0(uint device* sceneExt_4, const VolumeHeader_0 thread* v_5, float3 org_2, float3 dir_2, float tMax_1, uint thread* rngState_0, float thread* tScatter_0, float3 thread* emitted_0)
{

#line 315
    *tScatter_0 = tMax_1;

#line 315
    float3 _S110 = v_5->bmin_0;

#line 315
    float3 _S111 = v_5->bmax_0;
    thread float tEnter_0;

#line 316
    thread float tExit_0;
    bool _S112 = volumeIntersectAABB_0(org_2, dir_2, v_5->bmin_0, v_5->bmax_0, tMax_1, &tEnter_0, &tExit_0);

#line 317
    if(!_S112)
    {

#line 318
        return false;
    }

#line 319
    if((v_5->majGlobal_0) <= 0.0f)
    {

#line 320
        return false;
    }

#line 320
    bool _S113;

    if(((v_5->flags_1) & 1U) != 0U)
    {

#line 322
        _S113 = (v_5->emissionScale_0) > 0.0f;

#line 322
    }
    else
    {

#line 322
        _S113 = false;

#line 322
    }
    float3 extent_0 = _S111 - _S110;

#line 323
    uint3 _S114 = v_5->mdim_0;
    float3 _S115 = float3(v_5->mdim_0);

#line 324
    float3 cellSize_0 = extent_0 / _S115;

    thread int3 c_0 = clamp(int3(floor(saturate((org_2 + dir_2 * float3(tEnter_0)  - _S110) / extent_0) * _S115)), int3(int(0), int(0), int(0)), int3(v_5->mdim_0) - int3(int(1)) );
    float _S116 = dir_2.x;

#line 327
    int _S117;

#line 327
    if(_S116 >= 0.0f)
    {

#line 327
        _S117 = int(1);

#line 327
    }
    else
    {

#line 327
        _S117 = int(-1);

#line 327
    }

#line 327
    float _S118 = dir_2.y;

#line 327
    int _S119;

#line 327
    if(_S118 >= 0.0f)
    {

#line 327
        _S119 = int(1);

#line 327
    }
    else
    {

#line 327
        _S119 = int(-1);

#line 327
    }

#line 327
    float _S120 = dir_2.z;

#line 327
    int _S121;

#line 327
    if(_S120 >= 0.0f)
    {

#line 327
        _S121 = int(1);

#line 327
    }
    else
    {

#line 327
        _S121 = int(-1);

#line 327
    }

    bool _S122 = (abs(_S116)) > 9.99999993922529029e-09f;

#line 329
    float _S123;

#line 329
    if(_S122)
    {

#line 329
        _S123 = abs(cellSize_0.x / _S116);

#line 329
    }
    else
    {

#line 329
        _S123 = 1.00000001504746622e+30f;

#line 329
    }
    bool _S124 = (abs(_S118)) > 9.99999993922529029e-09f;

#line 330
    float _S125;

#line 330
    if(_S124)
    {

#line 330
        _S125 = abs(cellSize_0.y / _S118);

#line 330
    }
    else
    {

#line 330
        _S125 = 1.00000001504746622e+30f;

#line 330
    }
    bool _S126 = (abs(_S120)) > 9.99999993922529029e-09f;

#line 331
    float _S127;

#line 331
    if(_S126)
    {

#line 331
        _S127 = abs(cellSize_0.z / _S120);

#line 331
    }
    else
    {

#line 331
        _S127 = 1.00000001504746622e+30f;

#line 331
    }


    int _S128 = c_0.x;

#line 334
    int _S129;

#line 334
    if(_S117 > int(0))
    {

#line 334
        _S129 = int(1);

#line 334
    }
    else
    {

#line 334
        _S129 = int(0);

#line 334
    }

#line 334
    float _S130 = float(_S128 + _S129);
    int _S131 = c_0.y;

#line 335
    if(_S119 > int(0))
    {

#line 335
        _S129 = int(1);

#line 335
    }
    else
    {

#line 335
        _S129 = int(0);

#line 335
    }

#line 335
    float _S132 = float(_S131 + _S129);
    int _S133 = c_0.z;

#line 336
    if(_S121 > int(0))
    {

#line 336
        _S129 = int(1);

#line 336
    }
    else
    {

#line 336
        _S129 = int(0);

#line 336
    }

#line 333
    float3 nextPlane_0 = _S110 + float3(_S130, _S132, float(_S133 + _S129)) * cellSize_0;

#line 338
    thread float3 tNext_0;

#line 338
    float t_0;
    if(_S122)
    {

#line 339
        t_0 = (nextPlane_0.x - org_2.x) / _S116;

#line 339
    }
    else
    {

#line 339
        t_0 = 1.00000001504746622e+30f;

#line 339
    }

#line 339
    float ts_0;
    if(_S124)
    {

#line 340
        ts_0 = (nextPlane_0.y - org_2.y) / _S118;

#line 340
    }
    else
    {

#line 340
        ts_0 = 1.00000001504746622e+30f;

#line 340
    }

#line 340
    float _S134;
    if(_S126)
    {

#line 341
        _S134 = (nextPlane_0.z - org_2.z) / _S120;

#line 341
    }
    else
    {

#line 341
        _S134 = 1.00000001504746622e+30f;

#line 341
    }

#line 338
    tNext_0 = float3(t_0, ts_0, _S134);

#line 338
    t_0 = tEnter_0;

#line 338
    uint s_3 = 0U;

#line 345
    for(;;)
    {

#line 345
        if(s_3 < 96U)
        {
        }
        else
        {

#line 345
            break;
        }
        float _S135 = min(tExit_0, min(tNext_0.x, min(tNext_0.y, tNext_0.z)));
        if(_S135 > t_0)
        {

            float maj_0 = (as_type<float>((sceneExt_4[v_5->macroOff_0 + (uint(c_0.x) + _S114.x * (uint(c_0.y) + _S114.y * uint(c_0.z)))])));
            if(maj_0 > 0.0f)
            {

#line 352
                uint n_0 = 0U;

#line 352
                ts_0 = t_0;


                for(;;)
                {

#line 355
                    if(n_0 < 256U)
                    {
                    }
                    else
                    {

#line 355
                        break;
                    }
                    uint _S136 = *rngState_0 * 747796405U + 2891336453U;

#line 357
                    *rngState_0 = _S136;
                    uint w_4 = ((_S136 >> ((_S136 >> 28U) + 4U)) ^ _S136) * 277803737U;

                    float ts_1 = ts_0 - log(max(1.0f - float(((w_4 >> 22U) ^ w_4) >> 8U) * 5.9604644775390625e-08f, 1.00000001168609742e-07f)) / maj_0;
                    if(ts_1 >= _S135)
                    {

#line 362
                        break;
                    }

#line 363
                    float3 p_5 = org_2 + dir_2 * float3(ts_1) ;
                    if(_S113)
                    {

#line 364
                        float3 _S137 = volumeSampleEmission_0(sceneExt_4, v_5, p_5);
                        *emitted_0 = *emitted_0 + _S137 / float3(maj_0) ;

#line 364
                    }

#line 364
                    float _S138 = volumeSampleSigmaT_0(sceneExt_4, v_5, p_5);


                    if(_S138 > 0.0f)
                    {
                        uint _S139 = *rngState_0 * 747796405U + 2891336453U;

#line 369
                        *rngState_0 = _S139;
                        uint w2_0 = ((_S139 >> ((_S139 >> 28U) + 4U)) ^ _S139) * 277803737U;

                        if((float(((w2_0 >> 22U) ^ w2_0) >> 8U) * 5.9604644775390625e-08f * maj_0) < _S138)
                        {
                            *tScatter_0 = ts_1;
                            return true;
                        }

#line 367
                    }

#line 355
                    n_0 = n_0 + 1U;

#line 355
                    ts_0 = ts_1;

#line 355
                }

#line 352
            }

#line 348
        }

#line 382
        if(_S135 >= (tExit_0 - 9.99999997475242708e-07f))
        {

#line 383
            break;
        }

#line 384
        float eps_0 = _S135 + 9.99999997475242708e-07f;
        if((tNext_0.x) <= eps_0)
        {

#line 385
            c_0.x = c_0.x + _S117;

#line 385
            tNext_0.x = tNext_0.x + _S123;

#line 385
        }
        if((tNext_0.y) <= eps_0)
        {

#line 386
            c_0.y = c_0.y + _S119;

#line 386
            tNext_0.y = tNext_0.y + _S125;

#line 386
        }
        if((tNext_0.z) <= eps_0)
        {

#line 387
            c_0.z = c_0.z + _S121;

#line 387
            tNext_0.z = tNext_0.z + _S127;

#line 387
        }

#line 387
        bool _S140;
        if((c_0.x) < int(0))
        {

#line 388
            _S140 = true;

#line 388
        }
        else
        {

#line 388
            _S140 = (c_0.y) < int(0);

#line 388
        }

#line 388
        bool _S141;

#line 388
        if(_S140)
        {

#line 388
            _S141 = true;

#line 388
        }
        else
        {

#line 388
            _S141 = (c_0.z) < int(0);

#line 388
        }

#line 388
        bool _S142;

#line 388
        if(_S141)
        {

#line 388
            _S142 = true;

#line 388
        }
        else
        {

#line 388
            _S142 = (c_0.x) >= int(_S114.x);

#line 388
        }

#line 388
        bool _S143;

#line 388
        if(_S142)
        {

#line 388
            _S143 = true;

#line 388
        }
        else
        {

#line 388
            _S143 = (c_0.y) >= int(_S114.y);

#line 388
        }

#line 388
        bool _S144;

#line 388
        if(_S143)
        {

#line 388
            _S144 = true;

#line 388
        }
        else
        {

#line 388
            _S144 = (c_0.z) >= int(_S114.z);

#line 388
        }

#line 388
        if(_S144)
        {

#line 389
            break;
        }

#line 345
        uint _S145 = s_3 + 1U;

#line 345
        t_0 = _S135;

#line 345
        s_3 = _S145;

#line 345
    }

#line 391
    return false;
}


#line 293
struct VolumeScatter_0
{
    bool scattered_0;
    float tScatter_1;
    float3 albedo_1;
    float anisotropy_1;
    float3 emitted_1;
};


#line 394
VolumeScatter_0 volumeSampleAll_0(uint device* sceneExt_5, uint volCount_0, uint volBase_1, float3 org_3, float3 dir_3, float tMax_2, uint thread* rngState_1)
{

#line 401
    uint pos_0;


    thread VolumeScatter_0 res_0;
    (&res_0)->scattered_0 = false;
    (&res_0)->tScatter_1 = tMax_2;
    float3 _S146 = float3(0.0f) ;

#line 407
    (&res_0)->albedo_1 = _S146;
    (&res_0)->anisotropy_1 = 0.0f;
    (&res_0)->emitted_1 = _S146;

    uint _S147 = min(volCount_0, 16U);
    if(_S147 == 1U)
    {
        VolumeHeader_0 v_6 = loadVolumeHeader_0(sceneExt_5, volBase_1, 0U);

#line 414
        thread VolumeHeader_0 _S148 = v_6;
        thread float ts_2;

#line 415
        bool _S149 = volumeDeltaTrackOne_0(sceneExt_5, &_S148, org_3, dir_3, tMax_2, rngState_1, &ts_2, &(&res_0)->emitted_1);
        if(_S149)
        {
            (&res_0)->scattered_0 = true;
            (&res_0)->tScatter_1 = ts_2;
            (&res_0)->albedo_1 = v_6.albedo_0;
            (&res_0)->anisotropy_1 = v_6.anisotropy_0;

#line 416
        }

#line 423
        return res_0;
    }



    thread array<uint, int(16)> order_0;
    thread array<float, int(16)> enters_0;

#line 429
    uint z_0 = 0U;
    for(;;)
    {

#line 430
        if(z_0 < 16U)
        {
        }
        else
        {

#line 430
            break;
        }
        order_0[z_0] = 0U;
        enters_0[z_0] = 1.00000001504746622e+30f;

#line 430
        z_0 = z_0 + 1U;

#line 430
    }

#line 430
    uint vi_1 = 0U;

#line 430
    uint nHit_0 = 0U;

#line 436
    for(;;)
    {

#line 436
        if(vi_1 < _S147)
        {
        }
        else
        {

#line 436
            break;
        }
        VolumeHeader_0 v_7 = loadVolumeHeader_0(sceneExt_5, volBase_1, vi_1);
        thread float t0_1;

#line 439
        thread float t1_1;
        bool _S150 = volumeIntersectAABB_0(org_3, dir_3, v_7.bmin_0, v_7.bmax_0, tMax_2, &t0_1, &t1_1);

#line 440
        if(_S150)
        {

#line 440
            pos_0 = nHit_0;


            for(;;)
            {

#line 443
                bool _S151;

#line 443
                if(pos_0 > 0U)
                {

#line 443
                    _S151 = (enters_0[pos_0 - 1U]) > t0_1;

#line 443
                }
                else
                {

#line 443
                    _S151 = false;

#line 443
                }

#line 443
                if(_S151)
                {
                }
                else
                {

#line 443
                    break;
                }
                uint _S152 = pos_0 - 1U;

#line 445
                enters_0[pos_0] = enters_0[_S152];
                order_0[pos_0] = order_0[_S152];

#line 446
                pos_0 = _S152;

#line 443
            }

#line 449
            enters_0[pos_0] = t0_1;
            order_0[pos_0] = vi_1;

#line 450
            nHit_0 = nHit_0 + 1U;

#line 440
        }

#line 436
        vi_1 = vi_1 + 1U;

#line 436
    }

#line 436
    float bestT_0 = tMax_2;

#line 436
    pos_0 = 0U;

#line 456
    for(;;)
    {

#line 456
        if(pos_0 < nHit_0)
        {
        }
        else
        {

#line 456
            break;
        }
        if((enters_0[pos_0]) >= bestT_0)
        {

#line 459
            break;
        }

#line 460
        VolumeHeader_0 v_8 = loadVolumeHeader_0(sceneExt_5, volBase_1, order_0[pos_0]);

#line 460
        thread VolumeHeader_0 _S153 = v_8;
        thread float ts_3;

#line 461
        bool _S154 = volumeDeltaTrackOne_0(sceneExt_5, &_S153, org_3, dir_3, bestT_0, rngState_1, &ts_3, &(&res_0)->emitted_1);
        if(_S154)
        {
            (&res_0)->scattered_0 = true;

            (&res_0)->tScatter_1 = ts_3;
            (&res_0)->albedo_1 = v_8.albedo_0;
            (&res_0)->anisotropy_1 = v_8.anisotropy_0;

#line 468
            bestT_0 = ts_3;

#line 462
        }

#line 456
        pos_0 = pos_0 + 1U;

#line 456
    }

#line 471
    return res_0;
}


#line 143 "shaders/include/pt_core.slang"
float3 clampIndirect_0(uint depth_2, float3 c_1, KernelContext_0 thread* kernelContext_8)
{
    float limit_0 = (as_type<float>((kernelContext_8->params_0[int(83)])));

#line 145
    bool _S155;
    if(depth_2 > 0U)
    {

#line 146
        _S155 = limit_0 > 0.0f;

#line 146
    }
    else
    {

#line 146
        _S155 = false;

#line 146
    }

#line 146
    float3 _S156;

#line 146
    if(_S155)
    {
        float _S157 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S157 > limit_0)
        {

#line 149
            _S156 = c_1 * float3((limit_0 / _S157)) ;

#line 149
        }
        else
        {

#line 149
            _S156 = c_1;

#line 149
        }

#line 146
    }
    else
    {

#line 146
        _S156 = c_1;

#line 146
    }

#line 152
    return _S156;
}


#line 726
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_2)
{
    if(depth_3 == 0U)
    {

#line 729
        this_1->emission_0 = this_1->emission_0 + c_2;

#line 728
    }
    else
    {

#line 730
        if(cls_1 == 0U)
        {

#line 731
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_2;

#line 730
        }
        else
        {

#line 732
            if(cls_1 == 1U)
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


#line 697
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_3, KernelContext_0 thread* kernelContext_9)
{

#line 697
    float3 _S158 = clampIndirect_0(depth_4, c_3, kernelContext_9);


    this_2->total_0 = this_2->total_0 + _S158;
    if(lightingCompiled_0)
    {

#line 702
        Parts_file_0(this_2, depth_4, cls_2, _S158);

#line 701
    }

    return;
}


#line 352
void addLightGroup_0(uint pixel_1, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_10)
{

#line 352
    bool _S159;

    if(any(isnan(rad_0)))
    {

#line 354
        _S159 = true;

#line 354
    }
    else
    {

#line 354
        _S159 = any(isinf(rad_0));

#line 354
    }

#line 354
    if(_S159)
    {

#line 355
        return;
    }

#line 356
    uint o_0 = 89U * pixel_1 + 65U + (group_0 & 7U) * 3U;
    float device* _S160 = kernelContext_10->lighting_0+o_0;

#line 357
    *_S160 = *_S160 + rad_0.x;
    float device* _S161 = kernelContext_10->lighting_0+(o_0 + 1U);

#line 358
    *_S161 = *_S161 + rad_0.y;
    float device* _S162 = kernelContext_10->lighting_0+(o_0 + 2U);

#line 359
    *_S162 = *_S162 + rad_0.z;
    return;
}


#line 951
float lightTreeImportance_0(uint treeBase_0, uint nodeIdx_0, float3 p_6, float3 n_1, bool isTransmissive_0, KernelContext_0 thread* kernelContext_11)
{
    uint o_1 = treeBase_0 + nodeIdx_0 * 16U;
    float3 bmin_2 = float3(kernelContext_11->emitCdf_0[o_1], kernelContext_11->emitCdf_0[o_1 + 1U], kernelContext_11->emitCdf_0[o_1 + 2U]);
    float energy_0 = kernelContext_11->emitCdf_0[o_1 + 3U];
    float3 bmax_2 = float3(kernelContext_11->emitCdf_0[o_1 + 4U], kernelContext_11->emitCdf_0[o_1 + 5U], kernelContext_11->emitCdf_0[o_1 + 6U]);
    float cosThetaO_0 = kernelContext_11->emitCdf_0[o_1 + 7U];
    float3 axis_0 = float3(kernelContext_11->emitCdf_0[o_1 + 8U], kernelContext_11->emitCdf_0[o_1 + 9U], kernelContext_11->emitCdf_0[o_1 + 10U]);
    float cosThetaE_0 = kernelContext_11->emitCdf_0[o_1 + 11U];
    uint flags_2 = (as_type<uint>((kernelContext_11->emitCdf_0[o_1 + 14U])));
    float sinThetaO_0 = kernelContext_11->emitCdf_0[o_1 + 15U];

    if(energy_0 <= 0.0f)
    {

#line 964
        return 0.0f;
    }

#line 964
    float3 _S163 = float3(0.5f) ;


    float r_2 = length(_S163 * (bmax_2 - bmin_2)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S163 * (bmin_2 + bmax_2) - p_6;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S164 = max(dist2_0, r_2 * r_2);



    bool _S165 = dist_0 > r_2;

#line 977
    float cosU_0;

#line 977
    float sinU_0;

#line 977
    if(_S165)
    {
        float _S166 = min(r_2 * invDist_0, 1.0f);

#line 979
        cosU_0 = sqrt(max(0.0f, 1.0f - _S166 * _S166));

#line 979
        sinU_0 = _S166;

#line 977
    }
    else
    {

#line 977
        cosU_0 = 0.0f;

#line 977
        sinU_0 = 1.0f;

#line 977
    }

#line 977
    bool _S167;

#line 984
    if(!isTransmissive_0)
    {

#line 984
        _S167 = _S165;

#line 984
    }
    else
    {

#line 984
        _S167 = false;

#line 984
    }

#line 984
    float cosIPrime_0;

#line 984
    if(_S167)
    {
        float cosI_0 = clamp(dot(n_1, ddir_0), -1.0f, 1.0f);
        if(cosI_0 < cosU_0)
        {

#line 987
            cosIPrime_0 = max(cosI_0 * cosU_0 + sqrt(max(0.0f, 1.0f - cosI_0 * cosI_0)) * sinU_0, 0.0f);

#line 987
        }
        else
        {

#line 987
            cosIPrime_0 = 1.0f;

#line 987
        }

#line 984
    }
    else
    {

#line 984
        cosIPrime_0 = 1.0f;

#line 984
    }

#line 993
    if(cosIPrime_0 <= 0.0f)
    {

#line 994
        return 0.0f;
    }

    if((flags_2 & 1U) == 0U)
    {

#line 997
        _S167 = _S165;

#line 997
    }
    else
    {

#line 997
        _S167 = false;

#line 997
    }

#line 997
    float emitFactor_0;

#line 997
    if(_S167)
    {

        if((flags_2 & 2U) != 0U)
        {

#line 1000
            emitFactor_0 = clamp(abs(dot(axis_0, ddir_0)), 0.0f, 1.0f);

#line 1000
        }
        else
        {

#line 1000
            emitFactor_0 = clamp(- dot(axis_0, ddir_0), -1.0f, 1.0f);

#line 1000
        }

#line 1000
        float cosT1_0;

#line 1000
        float sinT1_0;



        if(emitFactor_0 < cosU_0)
        {

            float cosT1_1 = clamp(emitFactor_0 * cosU_0 + sqrt(max(0.0f, 1.0f - emitFactor_0 * emitFactor_0)) * sinU_0, -1.0f, 1.0f);
            float _S168 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 1008
            cosT1_0 = cosT1_1;

#line 1008
            sinT1_0 = _S168;

#line 1004
        }
        else
        {

#line 1004
            cosT1_0 = 1.0f;

#line 1004
            sinT1_0 = 0.0f;

#line 1004
        }

#line 1004
        float cosTPrime_0;

#line 1011
        if(cosT1_0 < cosThetaO_0)
        {

#line 1011
            cosTPrime_0 = clamp(cosT1_0 * cosThetaO_0 + sinT1_0 * sinThetaO_0, -1.0f, 1.0f);

#line 1011
        }
        else
        {

#line 1011
            cosTPrime_0 = 1.0f;

#line 1011
        }

        if(cosTPrime_0 <= cosThetaE_0)
        {

#line 1014
            return 0.0f;
        }

#line 1014
        emitFactor_0 = max(cosTPrime_0, 9.9999997473787516e-05f);

#line 997
    }
    else
    {

#line 997
        emitFactor_0 = 1.0f;

#line 997
    }

#line 1017
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S164;
}


#line 319
float lum_0(float3 c_4)
{

#line 319
    return dot(c_4, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 904
uint packOct16_0(float3 n_2)
{
    float _S169 = n_2.z;
    float2 p_7 = n_2.xy * float2((1.0f / max(abs(n_2.x) + abs(n_2.y) + abs(_S169), 9.99999993922529029e-09f))) ;

#line 907
    float2 p_8;
    if(_S169 < 0.0f)
    {

#line 908
        float _S170;

        if((p_7.x) >= 0.0f)
        {

#line 910
            _S170 = 1.0f;

#line 910
        }
        else
        {

#line 910
            _S170 = -1.0f;

#line 910
        }

#line 910
        float _S171;

#line 910
        if((p_7.y) >= 0.0f)
        {

#line 910
            _S171 = 1.0f;

#line 910
        }
        else
        {

#line 910
            _S171 = -1.0f;

#line 910
        }

#line 910
        p_8 = (float2(1.0f)  - abs(p_7.yx)) * float2(_S170, _S171);

#line 908
    }
    else
    {

#line 908
        p_8 = p_7;

#line 908
    }

#line 915
    return (uint(int(round(clamp(p_8.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_8.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 1020
bool lightTreeSample_0(uint treeBase_1, float3 p_9, float3 n_3, bool isTransmissive_1, float u_1, uint thread* taggedId_0, float thread* pdf_0, KernelContext_0 thread* kernelContext_12)
{

    *pdf_0 = 1.0f;
    *taggedId_0 = 0U;

#line 1024
    uint node_0 = 0U;

#line 1024
    float _S172 = u_1;

#line 1024
    uint step_0 = 0U;
    for(;;)
    {

#line 1025
        if(step_0 < 34U)
        {
        }
        else
        {

#line 1025
            break;
        }
        uint o_2 = treeBase_1 + node_0 * 16U;
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_12->emitCdf_0[o_2 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 1029
            float _S173 = lightTreeImportance_0(treeBase_1, node_0, p_9, n_3, isTransmissive_1, kernelContext_12);


            if(_S173 <= 0.0f)
            {

#line 1033
                return false;
            }

#line 1034
            *taggedId_0 = (as_type<uint>((kernelContext_12->emitCdf_0[o_2 + 12U])));
            return true;
        }
        uint left_0 = (as_type<uint>((kernelContext_12->emitCdf_0[o_2 + 12U])));

#line 1037
        float _S174 = lightTreeImportance_0(treeBase_1, left_0, p_9, n_3, isTransmissive_1, kernelContext_12);

#line 1037
        float _S175 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_9, n_3, isTransmissive_1, kernelContext_12);



        float sum_0 = _S174 + _S175;
        if(sum_0 <= 0.0f)
        {

#line 1043
            return false;
        }

#line 1044
        float pl_0 = _S174 / sum_0;
        if(_S172 < pl_0)
        {
            float _S176 = min(_S172 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * pl_0;

#line 1048
            node_0 = left_0;

#line 1048
            _S172 = _S176;

#line 1045
        }
        else
        {

#line 1053
            float _S177 = 1.0f - pl_0;

#line 1053
            float _S178 = min((_S172 - pl_0) / max(_S177, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * _S177;

#line 1054
            node_0 = rightOrLeaf_0;

#line 1054
            _S172 = _S178;

#line 1045
        }

#line 1025
        step_0 = step_0 + 1U;

#line 1025
    }

#line 1058
    return false;
}


#line 364
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_13)
{
    float _S179 = dot(d_0, float3((as_type<float>((kernelContext_13->lights_0[po_0]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 2U])))));
    float _S180 = dot(d_0, float3((as_type<float>((kernelContext_13->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_13->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 369
    float ph_0;
    if((abs(_S179) + abs(_S180)) > 1.00000001168609742e-07f)
    {

#line 370
        ph_0 = degrees_0(atan2(_S180, _S179));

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

    uint _S181 = min(uint(th_0), 179U);
    uint _S182 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S181);

    uint t_1 = po_0 + 9U;
    uint _S183 = t_1 + _S182 * 181U + _S181;
    uint _S184 = t_1 + (_S182 + 1U) * 181U + _S181;
    return mix(mix((as_type<float>((kernelContext_13->lights_0[_S183]))), (as_type<float>((kernelContext_13->lights_0[_S183 + 1U]))), ft_0), mix((as_type<float>((kernelContext_13->lights_0[_S184]))), (as_type<float>((kernelContext_13->lights_0[_S184 + 1U]))), ft_0), ph_0 - float(_S182));
}


#line 155 "shaders/include/volume.slang"
float evalHG_0(float cosTheta_0, float g_0)
{
    float g2_0 = g_0 * g_0;
    float _S185 = max(1.0f + g2_0 - 2.0f * g_0 * cosTheta_0, 9.9999997473787516e-06f);
    return (1.0f - g2_0) / (12.566370964050293f * _S185 * sqrt(_S185));
}


#line 336 "shaders/include/pt_core.slang"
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


#line 288
void basis_0(float3 n_4, float3 thread* t_2, float3 thread* b_0)
{

#line 288
    float3 a_1;

    if((abs(n_4.x)) > 0.89999997615814209f)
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
    float3 _S186 = normalize(cross(n_4, a_1));

#line 291
    *b_0 = _S186;
    *t_2 = cross(_S186, n_4);
    return;
}


#line 464
uint sampleAlias_0(float device* table_0, uint base_0, uint n_5, float u_2)
{
    float x_1 = u_2 * float(n_5);
    uint _S187 = min(uint(x_1), n_5 - 1U);

    uint _S188 = base_0 + 2U * _S187;

#line 469
    uint _S189;

#line 469
    if((x_1 - float(_S187)) < table_0[_S188])
    {

#line 469
        _S189 = _S187;

#line 469
    }
    else
    {

#line 469
        _S189 = (as_type<uint>((table_0[_S188 + 1U])));

#line 469
    }

#line 469
    return _S189;
}


#line 406
float3 envTexel_0(uint i_2, uint j_0, KernelContext_0 thread* kernelContext_14)
{
    uint o_3 = 3U * (j_0 * kernelContext_14->params_0[int(24)] + i_2);
    return float3(kernelContext_14->envPixels_0[o_3], kernelContext_14->envPixels_0[o_3 + 1U], kernelContext_14->envPixels_0[o_3 + 2U]);
}


#line 472
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_1, float3 thread* le_0, KernelContext_0 thread* kernelContext_15)
{
    uint w_5 = kernelContext_15->params_0[int(24)];
    uint h_2 = kernelContext_15->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_15->envMarginal_0, 0U, h_2, u1_0);
    uint i_3 = sampleAlias_0(kernelContext_15->envCond_0, j_1 * w_5 * 2U, w_5, u2_0);
    float phi_0 = ((float(i_3) + u3_0) / float(w_5) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_2) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 480
    float3 _S190 = envTexel_0(i_3, j_1, kernelContext_15);
    *le_0 = _S190;
    float _S191 = lum_0(_S190);

#line 482
    float _S192 = pf_0(26U, kernelContext_15);

#line 482
    *pdf_1 = _S191 * _S192;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 169
float3 vertexPos_0(uint v_9, KernelContext_0 thread* kernelContext_16)
{

#line 169
    uint _S193 = 3U * v_9;

#line 169
    return float3(kernelContext_16->positions_0[_S193], kernelContext_16->positions_0[_S193 + 1U], kernelContext_16->positions_0[_S193 + 2U]);
}


#line 171
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 185
InstXform_0 loadInstXform_0(uint base_1, KernelContext_0 thread* kernelContext_17)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_17->instances_0[base_1]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 1U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 2U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_17->instances_0[base_1 + 4U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 5U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 6U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_17->instances_0[base_1 + 8U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 9U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 10U]))), (as_type<float>((kernelContext_17->instances_0[base_1 + 11U]))));
    return xf_0;
}

float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_10)
{
    return float3(dot(xf_1->r0_0.xyz, p_10) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_10) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_10) + xf_1->r2_0.w);
}


#line 218
float3 transformPoint_0(uint base_2, float3 p_11, KernelContext_0 thread* kernelContext_18)
{

#line 218
    InstXform_0 _S194 = loadInstXform_0(base_2, kernelContext_18);

#line 218
    thread InstXform_0 _S195 = _S194;

#line 218
    float3 _S196 = xformPoint_0(&_S195, p_11);

    return _S196;
}


#line 1351
float3 triOutwardNormal_0(uint instIdx_0, uint primIdx_0, KernelContext_0 thread* kernelContext_19)
{
    uint inst_0 = instIdx_0 * 16U;
    uint tri_0 = kernelContext_19->instances_0[inst_0 + 1U] + 3U * primIdx_0;
    uint vo_0 = kernelContext_19->instances_0[inst_0];
    uint _S197 = inst_0 + 4U;

#line 1356
    float3 _S198 = vertexPos_0(kernelContext_19->indices_0[tri_0] + vo_0, kernelContext_19);

#line 1356
    float3 _S199 = transformPoint_0(_S197, _S198, kernelContext_19);

#line 1356
    float3 _S200 = vertexPos_0(kernelContext_19->indices_0[tri_0 + 1U] + vo_0, kernelContext_19);

#line 1356
    float3 _S201 = transformPoint_0(_S197, _S200, kernelContext_19);

#line 1356
    float3 _S202 = vertexPos_0(kernelContext_19->indices_0[tri_0 + 2U] + vo_0, kernelContext_19);

#line 1356
    float3 _S203 = transformPoint_0(_S197, _S202, kernelContext_19);


    float3 c_5 = cross(_S201 - _S199, _S203 - _S199);
    float l2_0 = dot(c_5, c_5);

#line 1360
    float3 _S204;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1361
        _S204 = c_5 * float3(rsqrt(l2_0)) ;

#line 1361
    }
    else
    {

#line 1361
        _S204 = float3(0.0f, 1.0f, 0.0f);

#line 1361
    }

#line 1361
    return _S204;
}


#line 275
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 279
        return 1.0f;
    }

#line 280
    float cost_0 = sqrt(1.0f - s2_0);
    float _S205 = eta_0 * cost_0;

#line 281
    float rs_0 = (cosi_0 - _S205) / (cosi_0 + _S205);
    float _S206 = eta_0 * cosi_0;

#line 282
    float rp_0 = (_S206 - cost_0) / (_S206 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 488
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_20)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_20->texInfo_0[ti_0 + 1U], kernelContext_20->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_20->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_20->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_20->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 764
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_21)
{
    uint _S207 = instIdx_1 * 16U;

#line 766
    uint mi_0 = kernelContext_21->instances_0[_S207 + 2U] * 56U;
    float op_0 = kernelContext_21->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_21->materials_0[mi_0 + 23U]);

#line 768
    bool _S208;
    if(tex_1 > 0U)
    {

#line 769
        _S208 = op_0 > 0.0f;

#line 769
    }
    else
    {

#line 769
        _S208 = false;

#line 769
    }

#line 769
    float op_1;

#line 769
    if(_S208)
    {
        uint tri_1 = kernelContext_21->instances_0[_S207 + 1U] + 3U * prim_0;
        uint vo_1 = kernelContext_21->instances_0[_S207];
        float2 uv0_0 = float2(kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[tri_1] + vo_1)], kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[tri_1] + vo_1) + 1U]);
        uint _S209 = tri_1 + 1U;
        uint _S210 = tri_1 + 2U;

#line 775
        float3 _S211 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S209] + vo_1)], kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S209] + vo_1) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S210] + vo_1)], kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S210] + vo_1) + 1U]) - uv0_0), 0.0f, kernelContext_21);

#line 775
        op_1 = op_0 * _S211.x;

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


#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 832 "shaders/include/pt_core.slang"
float3 shadowTransmittance_0(float3 o_4, float3 d_1, float tmax_0, KernelContext_0 thread* kernelContext_22)
{

#line 832
    bool _S212;

    if(!alphaCompiled_0)
    {

#line 834
        _S212 = true;

#line 834
    }
    else
    {

#line 834
        _S212 = kernelContext_22->params_0[int(81)] == 0U;

#line 834
    }

#line 834
    float3 _S213;

#line 834
    if(_S212)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_4;
        (&ray_0)->Direction_0 = d_1;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_22->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 843
            bool _S214 = ((&q_1)->next());

#line 843
            if(_S214)
            {
            }
            else
            {

#line 843
                break;
            }

#line 843
        }
        uint _S215 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 844
        if(_S215 == 1U)
        {

#line 844
            _S213 = float3(0.0f) ;

#line 844
        }
        else
        {

#line 844
            _S213 = float3(1.0f) ;

#line 844
        }

#line 844
        return _S213;
    }
    float3 _S216 = float3(1.0f) ;

#line 846
    uint layer_0 = 0U;

#line 846
    _S213 = o_4;

#line 846
    float _S217 = tmax_0;

#line 846
    float3 tr_0 = _S216;
    for(;;)
    {

#line 847
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 847
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S213;
        (&ray_1)->Direction_0 = d_1;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S217;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_22->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 856
            bool _S218 = ((&q_2)->next());

#line 856
            if(_S218)
            {
            }
            else
            {

#line 856
                break;
            }

#line 856
        }
        uint _S219 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 857
        if(_S219 != 1U)
        {

#line 858
            return tr_0;
        }

#line 859
        uint hitInst_0 = ((&q_2)->get_committed_instance_id());
        uint hitPrim_0 = ((&q_2)->get_committed_primitive_id());
        float2 bary_1 = ((&q_2)->get_committed_triangle_barycentric_coord());
        uint mi_1 = kernelContext_22->instances_0[hitInst_0 * 16U + 2U] * 56U;
        uint matFlags_0 = (as_type<uint>((kernelContext_22->materials_0[mi_1 + 35U])));

#line 863
        float trans_0;
        if(transmissionCompiled_0)
        {

#line 864
            trans_0 = kernelContext_22->materials_0[mi_1 + 8U];

#line 864
        }
        else
        {

#line 864
            trans_0 = 0.0f;

#line 864
        }
        float metallic_0 = kernelContext_22->materials_0[mi_1 + 6U];
        if(transmissionCompiled_0)
        {

#line 866
            _S212 = (matFlags_0 & 4U) != 0U;

#line 866
        }
        else
        {

#line 866
            _S212 = false;

#line 866
        }

#line 866
        bool _S220;

#line 866
        if(_S212)
        {

#line 866
            _S220 = trans_0 > 0.0f;

#line 866
        }
        else
        {

#line 866
            _S220 = false;

#line 866
        }

#line 866
        bool _S221;

#line 866
        if(_S220)
        {

#line 866
            _S221 = metallic_0 < 1.0f;

#line 866
        }
        else
        {

#line 866
            _S221 = false;

#line 866
        }

#line 866
        if(_S221)
        {

            float3 glassTint_0 = float3(kernelContext_22->materials_0[mi_1], kernelContext_22->materials_0[mi_1 + 1U], kernelContext_22->materials_0[mi_1 + 2U]);
            float _S222 = max(kernelContext_22->materials_0[mi_1 + 9U], 1.0f);

#line 870
            float3 _S223 = triOutwardNormal_0(hitInst_0, hitPrim_0, kernelContext_22);



            float3 tr_1 = tr_0 * (glassTint_0 * float3((trans_0 * (1.0f - metallic_0) * (1.0f - fresnelDielectric_0(max(abs(dot(_S223, d_1)), 0.05000000074505806f), _S222)))) );
            if((max(tr_1.x, max(tr_1.y, tr_1.z))) <= 0.0010000000474974513f)
            {

#line 876
                return float3(0.0f) ;
            }

#line 876
            tr_0 = tr_1;

#line 866
        }
        else
        {

#line 866
            float _S224 = opacityAt_0(hitInst_0, hitPrim_0, bary_1, kernelContext_22);

#line 881
            if(_S224 >= 1.0f)
            {

#line 882
                return float3(0.0f) ;
            }
            uint h_3 = (((((((as_type<uint>((_S213.x))) * 73856093U) ^ ((as_type<uint>((_S213.y))) * 19349663U)) ^ ((as_type<uint>((_S213.z))) * 83492791U)) ^ ((as_type<uint>((d_1.x))) * 2654435761U)) ^ ((as_type<uint>((d_1.y))) * 40503U)) ^ ((as_type<uint>((d_1.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

            uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

            uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

            if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S224)
            {

#line 891
                return float3(0.0f) ;
            }

#line 866
        }

#line 893
        float _S225 = ((&q_2)->get_committed_distance());

#line 893
        float adv_0 = _S225 + 9.9999997473787516e-05f;
        float3 _S226 = _S213 + d_1 * float3(adv_0) ;
        float _S227 = _S217 - adv_0;
        if(_S227 <= 0.0f)
        {

#line 897
            return tr_0;
        }

#line 847
        layer_0 = layer_0 + 1U;

#line 847
        _S213 = _S226;

#line 847
        _S217 = _S227;

#line 847
    }

#line 899
    return float3(0.0f) ;
}


#line 187 "shaders/include/volume.slang"
float volumeRatioTransmittanceOne_0(uint device* sceneExt_6, const VolumeHeader_0 thread* v_10, float3 org_4, float3 dir_4, float tMax_3, uint thread* rngState_2)
{

#line 193
    float tr_2;

#line 193
    float3 _S228 = v_10->bmin_0;

#line 193
    float3 _S229 = v_10->bmax_0;


    thread float tEnter_1;

#line 196
    thread float tExit_1;
    bool _S230 = volumeIntersectAABB_0(org_4, dir_4, v_10->bmin_0, v_10->bmax_0, tMax_3, &tEnter_1, &tExit_1);

#line 197
    if(!_S230)
    {

#line 198
        return 1.0f;
    }

#line 199
    if((v_10->majGlobal_0) <= 0.0f)
    {

#line 200
        return 1.0f;
    }
    float3 extent_1 = _S229 - _S228;

#line 202
    uint3 _S231 = v_10->mdim_0;
    float3 _S232 = float3(v_10->mdim_0);

#line 203
    float3 cellSize_1 = extent_1 / _S232;

    thread int3 c_6 = clamp(int3(floor(saturate((org_4 + dir_4 * float3(tEnter_1)  - _S228) / extent_1) * _S232)), int3(int(0), int(0), int(0)), int3(v_10->mdim_0) - int3(int(1)) );
    float _S233 = dir_4.x;

#line 206
    int _S234;

#line 206
    if(_S233 >= 0.0f)
    {

#line 206
        _S234 = int(1);

#line 206
    }
    else
    {

#line 206
        _S234 = int(-1);

#line 206
    }

#line 206
    float _S235 = dir_4.y;

#line 206
    int _S236;

#line 206
    if(_S235 >= 0.0f)
    {

#line 206
        _S236 = int(1);

#line 206
    }
    else
    {

#line 206
        _S236 = int(-1);

#line 206
    }

#line 206
    float _S237 = dir_4.z;

#line 206
    int _S238;

#line 206
    if(_S237 >= 0.0f)
    {

#line 206
        _S238 = int(1);

#line 206
    }
    else
    {

#line 206
        _S238 = int(-1);

#line 206
    }

    bool _S239 = (abs(_S233)) > 9.99999993922529029e-09f;

#line 208
    float _S240;

#line 208
    if(_S239)
    {

#line 208
        _S240 = abs(cellSize_1.x / _S233);

#line 208
    }
    else
    {

#line 208
        _S240 = 1.00000001504746622e+30f;

#line 208
    }
    bool _S241 = (abs(_S235)) > 9.99999993922529029e-09f;

#line 209
    float _S242;

#line 209
    if(_S241)
    {

#line 209
        _S242 = abs(cellSize_1.y / _S235);

#line 209
    }
    else
    {

#line 209
        _S242 = 1.00000001504746622e+30f;

#line 209
    }
    bool _S243 = (abs(_S237)) > 9.99999993922529029e-09f;

#line 210
    float _S244;

#line 210
    if(_S243)
    {

#line 210
        _S244 = abs(cellSize_1.z / _S237);

#line 210
    }
    else
    {

#line 210
        _S244 = 1.00000001504746622e+30f;

#line 210
    }


    int _S245 = c_6.x;

#line 213
    int _S246;

#line 213
    if(_S234 > int(0))
    {

#line 213
        _S246 = int(1);

#line 213
    }
    else
    {

#line 213
        _S246 = int(0);

#line 213
    }

#line 213
    float _S247 = float(_S245 + _S246);
    int _S248 = c_6.y;

#line 214
    if(_S236 > int(0))
    {

#line 214
        _S246 = int(1);

#line 214
    }
    else
    {

#line 214
        _S246 = int(0);

#line 214
    }

#line 214
    float _S249 = float(_S248 + _S246);
    int _S250 = c_6.z;

#line 215
    if(_S238 > int(0))
    {

#line 215
        _S246 = int(1);

#line 215
    }
    else
    {

#line 215
        _S246 = int(0);

#line 215
    }

#line 212
    float3 nextPlane_1 = _S228 + float3(_S247, _S249, float(_S250 + _S246)) * cellSize_1;

#line 217
    thread float3 tNext_1;

#line 217
    float t_3;
    if(_S239)
    {

#line 218
        t_3 = (nextPlane_1.x - org_4.x) / _S233;

#line 218
    }
    else
    {

#line 218
        t_3 = 1.00000001504746622e+30f;

#line 218
    }

#line 218
    float tr_3;
    if(_S241)
    {

#line 219
        tr_3 = (nextPlane_1.y - org_4.y) / _S235;

#line 219
    }
    else
    {

#line 219
        tr_3 = 1.00000001504746622e+30f;

#line 219
    }

#line 219
    float ts_4;
    if(_S243)
    {

#line 220
        ts_4 = (nextPlane_1.z - org_4.z) / _S237;

#line 220
    }
    else
    {

#line 220
        ts_4 = 1.00000001504746622e+30f;

#line 220
    }

#line 217
    tNext_1 = float3(t_3, tr_3, ts_4);

#line 217
    t_3 = tEnter_1;

#line 217
    uint s_4 = 0U;

#line 217
    tr_3 = 1.0f;

#line 225
    for(;;)
    {

#line 225
        if(s_4 < 96U)
        {
        }
        else
        {

#line 225
            tr_2 = tr_3;

#line 225
            break;
        }
        float _S251 = min(tExit_1, min(tNext_1.x, min(tNext_1.y, tNext_1.z)));
        if(_S251 > t_3)
        {

            float maj_1 = (as_type<float>((sceneExt_6[v_10->macroOff_0 + (uint(c_6.x) + _S231.x * (uint(c_6.y) + _S231.y * uint(c_6.z)))])));
            if(maj_1 > 0.0f)
            {

#line 232
                uint n_6 = 0U;

#line 232
                ts_4 = t_3;

#line 232
                tr_2 = tr_3;


                for(;;)
                {

#line 235
                    if(n_6 < 256U)
                    {
                    }
                    else
                    {

#line 235
                        break;
                    }
                    uint _S252 = *rngState_2 * 747796405U + 2891336453U;

#line 237
                    *rngState_2 = _S252;
                    uint w_6 = ((_S252 >> ((_S252 >> 28U) + 4U)) ^ _S252) * 277803737U;

                    float ts_5 = ts_4 - log(max(1.0f - float(((w_6 >> 22U) ^ w_6) >> 8U) * 5.9604644775390625e-08f, 1.00000001168609742e-07f)) / maj_1;
                    if(ts_5 >= _S251)
                    {

#line 242
                        break;
                    }

#line 242
                    float _S253 = volumeSampleSigmaT_0(sceneExt_6, v_10, org_4 + dir_4 * float3(ts_5) );

                    float tr_4 = tr_2 * saturate(1.0f - _S253 / maj_1);
                    if(tr_4 < 0.0010000000474974513f)
                    {

                        uint _S254 = *rngState_2 * 747796405U + 2891336453U;

#line 248
                        *rngState_2 = _S254;
                        uint w2_1 = ((_S254 >> ((_S254 >> 28U) + 4U)) ^ _S254) * 277803737U;

                        if((float(((w2_1 >> 22U) ^ w2_1) >> 8U) * 5.9604644775390625e-08f) >= 0.5f)
                        {

#line 252
                            return 0.0f;
                        }

#line 252
                        tr_2 = tr_4 * 2.0f;

#line 245
                    }
                    else
                    {

#line 245
                        tr_2 = tr_4;

#line 245
                    }

#line 235
                    n_6 = n_6 + 1U;

#line 235
                    ts_4 = ts_5;

#line 235
                }

#line 232
            }
            else
            {

#line 232
                tr_2 = tr_3;

#line 232
            }

#line 228
        }
        else
        {

#line 228
            tr_2 = tr_3;

#line 228
        }

#line 259
        if(_S251 >= (tExit_1 - 9.99999997475242708e-07f))
        {

#line 260
            break;
        }

#line 261
        float eps_1 = _S251 + 9.99999997475242708e-07f;
        if((tNext_1.x) <= eps_1)
        {

#line 262
            c_6.x = c_6.x + _S234;

#line 262
            tNext_1.x = tNext_1.x + _S240;

#line 262
        }
        if((tNext_1.y) <= eps_1)
        {

#line 263
            c_6.y = c_6.y + _S236;

#line 263
            tNext_1.y = tNext_1.y + _S242;

#line 263
        }
        if((tNext_1.z) <= eps_1)
        {

#line 264
            c_6.z = c_6.z + _S238;

#line 264
            tNext_1.z = tNext_1.z + _S244;

#line 264
        }

#line 264
        bool _S255;
        if((c_6.x) < int(0))
        {

#line 265
            _S255 = true;

#line 265
        }
        else
        {

#line 265
            _S255 = (c_6.y) < int(0);

#line 265
        }

#line 265
        bool _S256;

#line 265
        if(_S255)
        {

#line 265
            _S256 = true;

#line 265
        }
        else
        {

#line 265
            _S256 = (c_6.z) < int(0);

#line 265
        }

#line 265
        bool _S257;

#line 265
        if(_S256)
        {

#line 265
            _S257 = true;

#line 265
        }
        else
        {

#line 265
            _S257 = (c_6.x) >= int(_S231.x);

#line 265
        }

#line 265
        bool _S258;

#line 265
        if(_S257)
        {

#line 265
            _S258 = true;

#line 265
        }
        else
        {

#line 265
            _S258 = (c_6.y) >= int(_S231.y);

#line 265
        }

#line 265
        bool _S259;

#line 265
        if(_S258)
        {

#line 265
            _S259 = true;

#line 265
        }
        else
        {

#line 265
            _S259 = (c_6.z) >= int(_S231.z);

#line 265
        }

#line 265
        if(_S259)
        {

#line 266
            break;
        }

#line 225
        uint _S260 = s_4 + 1U;

#line 225
        t_3 = _S251;

#line 225
        s_4 = _S260;

#line 225
        tr_3 = tr_2;

#line 225
    }

#line 268
    return tr_2;
}

float volumeRatioTransmittanceAll_0(uint device* sceneExt_7, uint volCount_1, uint volBase_2, float3 org_5, float3 dir_5, float tMax_4, uint thread* rngState_3)
{

#line 282
    uint _S261 = min(volCount_1, 16U);

#line 282
    uint vi_2 = 0U;

#line 282
    float tr_5 = 1.0f;
    for(;;)
    {

#line 283
        if(vi_2 < _S261)
        {
        }
        else
        {

#line 283
            break;
        }

#line 283
        thread VolumeHeader_0 _S262 = loadVolumeHeader_0(sceneExt_7, volBase_2, vi_2);

#line 283
        float _S263 = volumeRatioTransmittanceOne_0(sceneExt_7, &_S262, org_5, dir_5, tMax_4, rngState_3);


        float tr_6 = tr_5 * _S263;
        if(tr_6 <= 0.0f)
        {

#line 288
            return 0.0f;
        }

#line 283
        vi_2 = vi_2 + 1U;

#line 283
        tr_5 = tr_6;

#line 283
    }

#line 290
    return tr_5;
}


#line 163
float3 sampleHG_0(float3 fwd_0, float g_1, float u1_1, float u2_1, float thread* pdf_2)
{

#line 163
    float cosTheta_1;


    if((abs(g_1)) < 0.0010000000474974513f)
    {

#line 166
        cosTheta_1 = 1.0f - 2.0f * u1_1;

#line 166
    }
    else
    {



        float _S264 = g_1 * g_1;

#line 172
        float _S265 = 2.0f * g_1;

#line 172
        float sqrTerm_0 = (1.0f - _S264) / max(1.0f + g_1 - _S265 * u1_1, 9.99999997475242708e-07f);

#line 172
        cosTheta_1 = clamp((1.0f + _S264 - sqrTerm_0 * sqrTerm_0) / _S265, -1.0f, 1.0f);

#line 166
    }

#line 175
    float sinTheta_0 = sqrt(max(0.0f, 1.0f - cosTheta_1 * cosTheta_1));
    float phi_1 = 6.2831854820251465f * u2_1;

#line 176
    float3 up_0;
    if((abs(fwd_0.y)) < 0.99900001287460327f)
    {

#line 177
        up_0 = float3(0.0f, 1.0f, 0.0f);

#line 177
    }
    else
    {

#line 177
        up_0 = float3(1.0f, 0.0f, 0.0f);

#line 177
    }
    float3 tx_0 = normalize(cross(up_0, fwd_0));

    float3 wi_0 = normalize(float3((sinTheta_0 * cos(phi_1)))  * tx_0 + float3((sinTheta_0 * sin(phi_1)))  * cross(fwd_0, tx_0) + float3(cosTheta_1)  * fwd_0);
    *pdf_2 = evalHG_0(cosTheta_1, g_1);
    return wi_0;
}


#line 68 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1574
uint restirBase_0(uint pixel_2, uint which_0)
{

#line 1574
    return pixel_2 * 80U + which_0 * 28U;
}


#line 1962
void restirClear_0(uint pixel_3, KernelContext_0 thread* kernelContext_23)
{
    uint co_0 = restirBase_0(pixel_3, kernelContext_23->params_0[int(6)] & 1U);
    float _S266 = (as_type<float>((0U)));

#line 1965
    *(kernelContext_23->restir_0+(co_0 + 14U)) = _S266;
    *(kernelContext_23->restir_0+(co_0 + 27U)) = _S266;
    return;
}


#line 413
void envCoords_0(float3 d_2, uint thread* i_4, uint thread* j_2, KernelContext_0 thread* kernelContext_24)
{
    uint w_7 = kernelContext_24->params_0[int(24)];
    uint h_6 = kernelContext_24->params_0[int(25)];

    float v_11 = acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_4 = min(uint((atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_7)), w_7 - 1U);
    *j_2 = min(uint(v_11 * float(h_6)), h_6 - 1U);
    return;
}


#line 457
float envPdf_0(float3 d_3, KernelContext_0 thread* kernelContext_25)
{
    thread uint i_5;

#line 459
    thread uint j_3;

#line 459
    envCoords_0(d_3, &i_5, &j_3, kernelContext_25);

#line 459
    float3 _S267 = envTexel_0(i_5, j_3, kernelContext_25);

    float _S268 = lum_0(_S267);

#line 461
    float _S269 = pf_0(26U, kernelContext_25);

#line 461
    return _S268 * _S269;
}


#line 432
float3 envRadianceBilinear_0(float3 d_4, KernelContext_0 thread* kernelContext_26)
{
    uint w_8 = kernelContext_26->params_0[int(24)];
    uint h_7 = kernelContext_26->params_0[int(25)];


    float fx_0 = (atan2(d_4.x, - d_4.z) * 0.15915493667125702f + 0.5f) * float(w_8) - 0.5f;
    uint _S270 = h_7 - 1U;

#line 439
    float fy_0 = clamp(acos(clamp(d_4.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_7) - 0.5f, 0.0f, float(_S270));
    int i0_2 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_1 = fx_0 - float(i0_2);
    float ty_0 = fy_0 - float(j0_0);
    int _S271 = int(w_8);

#line 444
    int _S272 = i0_2 % _S271;

#line 444
    int _S273 = (_S272 + _S271) % _S271;

#line 444
    uint x0_2 = uint(_S273);
    uint x1_2 = (x0_2 + 1U) % w_8;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S270)));
    uint _S274 = min(y0_0 + 1U, _S270);

#line 447
    float3 _S275 = envTexel_0(x0_2, y0_0, kernelContext_26);

#line 447
    float3 _S276 = envTexel_0(x1_2, y0_0, kernelContext_26);

#line 447
    float3 _S277 = envTexel_0(x0_2, _S274, kernelContext_26);

#line 447
    float3 _S278 = envTexel_0(x1_2, _S274, kernelContext_26);

#line 452
    float3 _S279 = float3(tx_1) ;

#line 452
    return mix(mix(_S275, _S276, _S279), mix(_S277, _S278, _S279), float3(ty_0) );
}


#line 423
float3 envRadiance_0(float3 d_5, KernelContext_0 thread* kernelContext_27)
{
    thread uint i_6;

#line 425
    thread uint j_4;

#line 425
    envCoords_0(d_5, &i_6, &j_4, kernelContext_27);

#line 425
    float3 _S280 = envTexel_0(i_6, j_4, kernelContext_27);

    return _S280;
}


#line 53 "shaders/include/guiding.slang"
uint guideCellHash_0(int3 c_7, uint thread* tag_0)
{
    uint ux_0 = (as_type<uint>((c_7.x)));
    uint uy_0 = (as_type<uint>((c_7.y)));
    uint uz_0 = (as_type<uint>((c_7.z)));
    uint h_8 = ((ux_0 * 73856093U) ^ (uy_0 * 19349663U)) ^ (uz_0 * 83492791U);

    uint h_9 = (h_8 ^ (h_8 >> 16U)) * 2146121005U;

    uint h_10 = (h_9 ^ (h_9 >> 15U)) * 2221713035U;
    uint h_11 = h_10 ^ (h_10 >> 16U);
    uint t_4 = ((ux_0 * 2654435761U) ^ (uy_0 * 2246822519U)) ^ (uz_0 * 3266489917U);
    uint t_5 = t_4 ^ (t_4 >> 16U);

#line 65
    uint _S281;
    if(t_5 == 0U)
    {

#line 66
        _S281 = 1U;

#line 66
    }
    else
    {

#line 66
        _S281 = t_5;

#line 66
    }

#line 66
    *tag_0 = _S281;
    return h_11 & 16383U;
}


#line 29
float2 guideEqualAreaSphereToSquare_0(float3 d_6)
{
    float _S282 = d_6.x;

#line 31
    float x_2 = abs(_S282);
    float _S283 = d_6.y;

#line 32
    float y_0 = abs(_S283);
    float _S284 = d_6.z;
    float r_3 = sqrt(max(1.0f - min(abs(_S284), 1.0f), 0.0f));
    float _S285 = max(x_2, y_0);

#line 35
    float b_1;
    if(_S285 == 0.0f)
    {

#line 36
        b_1 = 0.0f;

#line 36
    }
    else
    {

#line 36
        b_1 = min(x_2, y_0) / _S285;

#line 36
    }
    float phi_2 = atan(b_1) * 0.63661974668502808f;

#line 37
    float phi_3;
    if(x_2 < y_0)
    {

#line 38
        phi_3 = 1.0f - phi_2;

#line 38
    }
    else
    {

#line 38
        phi_3 = phi_2;

#line 38
    }

    float v_12 = phi_3 * r_3;
    float u_3 = r_3 - v_12;

#line 41
    float u_4;

#line 41
    float v_13;
    if(_S284 < 0.0f)
    {


        float _S286 = 1.0f - u_3;

#line 46
        u_4 = 1.0f - v_12;

#line 46
        v_13 = _S286;

#line 42
    }
    else
    {

#line 42
        u_4 = u_3;

#line 42
        v_13 = v_12;

#line 42
    }

#line 48
    if(_S282 < 0.0f)
    {

#line 48
        u_4 = - u_4;

#line 48
    }
    if(_S283 < 0.0f)
    {

#line 49
        v_13 = - v_13;

#line 49
    }
    return float2(saturate(0.5f * (u_4 + 1.0f)), saturate(0.5f * (v_13 + 1.0f)));
}


#line 70
uint guideDirBin_0(float3 dir_6)
{
    float2 uv_1 = guideEqualAreaSphereToSquare_0(dir_6);


    return min(uint(uv_1.y * 8.0f), 7U) * 8U + min(uint(uv_1.x * 8.0f), 7U);
}



void guideRecord_0(uint device* grid_0, uint writeHalf_0, float3 p_12, float3 dir_7, float invCellSize_0, float radLum_0)
{

#line 80
    bool _S287;

    if(!(radLum_0 > 9.9999997473787516e-06f))
    {

#line 82
        _S287 = true;

#line 82
    }
    else
    {

#line 82
        _S287 = isinf(radLum_0);

#line 82
    }

#line 82
    if(_S287)
    {

#line 82
        _S287 = true;

#line 82
    }
    else
    {

#line 82
        _S287 = isnan(radLum_0);

#line 82
    }

#line 82
    if(_S287)
    {

#line 83
        return;
    }
    thread uint tag_1;
    uint cell_0 = guideCellHash_0(int3(floor(p_12 * float3(invCellSize_0) )), &tag_1);
    uint cellBase_0 = writeHalf_0 * 1245184U + cell_0 * 76U;

    uint prevTag_0;
    {
    uint _metal_cas_comparand = 0U;
    atomic_compare_exchange_weak_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + 73U))), &_metal_cas_comparand, tag_1, memory_order_relaxed, memory_order_relaxed);
    prevTag_0 = _metal_cas_comparand;
    }

#line 90
    if(prevTag_0 != 0U)
    {

#line 90
        _S287 = prevTag_0 != tag_1;

#line 90
    }
    else
    {

#line 90
        _S287 = false;

#line 90
    }

#line 90
    if(_S287)
    {

#line 91
        return;
    }

    uint _S288 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + guideDirBin_0(dir_7)))), clamp(uint(radLum_0 * 128.0f) + 1U, 1U, 32768U), memory_order_relaxed);
    uint _S289 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + 72U))), 1U, memory_order_relaxed);
    return;
}


#line 73 "shaders/include/pt_core.slang"
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 783
bool occluded_0(float3 o_5, float3 d_7, float tmax_1, KernelContext_0 thread* kernelContext_28)
{

#line 783
    bool _S290;

    if(!alphaCompiled_0)
    {

#line 785
        _S290 = true;

#line 785
    }
    else
    {

#line 785
        _S290 = kernelContext_28->params_0[int(81)] == 0U;

#line 785
    }

#line 785
    if(_S290)
    {
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = o_5;
        (&ray_2)->Direction_0 = d_7;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = tmax_1;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_28->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 794
            bool _S291 = ((&q_3)->next());

#line 794
            if(_S291)
            {
            }
            else
            {

#line 794
                break;
            }

#line 794
        }
        uint _S292 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 795
        return _S292 == 1U;
    }

#line 795
    uint layer_1 = 0U;

#line 795
    float3 _S293 = o_5;

#line 795
    float _S294 = tmax_1;

    for(;;)
    {

#line 797
        if(layer_1 < 8U)
        {
        }
        else
        {

#line 797
            break;
        }
        thread RayDesc_0 ray_3;
        (&ray_3)->Origin_0 = _S293;
        (&ray_3)->Direction_0 = d_7;
        (&ray_3)->TMin_0 = 0.0f;
        (&ray_3)->TMax_0 = _S294;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_4;
        (&q_4)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_28->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 806
            bool _S295 = ((&q_4)->next());

#line 806
            if(_S295)
            {
            }
            else
            {

#line 806
                break;
            }

#line 806
        }
        uint _S296 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 807
        if(_S296 != 1U)
        {

#line 808
            return false;
        }

#line 809
        uint _S297 = ((&q_4)->get_committed_instance_id());

#line 809
        uint _S298 = ((&q_4)->get_committed_primitive_id());

#line 809
        float2 _S299 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 809
        float _S300 = opacityAt_0(_S297, _S298, _S299, kernelContext_28);
        if(_S300 >= 1.0f)
        {

#line 811
            return true;
        }
        uint h_12 = (((((((as_type<uint>((_S293.x))) * 73856093U) ^ ((as_type<uint>((_S293.y))) * 19349663U)) ^ ((as_type<uint>((_S293.z))) * 83492791U)) ^ ((as_type<uint>((d_7.x))) * 2654435761U)) ^ ((as_type<uint>((d_7.y))) * 40503U)) ^ ((as_type<uint>((d_7.z))) * 2246822519U)) ^ (layer_1 * 3266489917U);

        uint h_13 = (h_12 ^ (h_12 >> 16U)) * 2146121005U;

        uint h_14 = (h_13 ^ (h_13 >> 15U)) * 2221713035U;

        if((float((h_14 ^ (h_14 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S300)
        {

#line 820
            return true;
        }

#line 821
        float _S301 = ((&q_4)->get_committed_distance());

#line 821
        float adv_1 = _S301 + 9.9999997473787516e-05f;
        float3 _S302 = _S293 + d_7 * float3(adv_1) ;
        float _S303 = _S294 - adv_1;
        if(_S303 <= 0.0f)
        {

#line 825
            return false;
        }

#line 797
        layer_1 = layer_1 + 1U;

#line 797
        _S293 = _S302;

#line 797
        _S294 = _S303;

#line 797
    }

#line 827
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_13, float3 ng_0, float rayT_0)
{

    return p_13 + ng_0 * float3(max(max(max(abs(p_13.x), abs(p_13.y)), max(abs(p_13.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1575 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1575
    return pixel_4 * 80U + 56U;
}


#line 230
float3 vertexNormal_0(uint v_14, KernelContext_0 thread* kernelContext_29)
{

#line 230
    uint _S304 = 3U * v_14;

#line 230
    return float3(kernelContext_29->vnormals_0[_S304], kernelContext_29->vnormals_0[_S304 + 1U], kernelContext_29->vnormals_0[_S304 + 2U]);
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
    float3 _S305 = xf_2->r1_0.xyz;

#line 204
    float3 _S306 = xf_2->r2_0.xyz;

#line 204
    float3 c0_1 = cross(_S305, _S306);
    float3 _S307 = xf_2->r0_0.xyz;

#line 205
    float s_5;

#line 205
    if((dot(_S307, c0_1)) < 0.0f)
    {

#line 205
        s_5 = -1.0f;

#line 205
    }
    else
    {

#line 205
        s_5 = 1.0f;

#line 205
    }
    thread NormalXform_0 nx_2;
    (&nx_2)->c0_0 = float3(s_5)  * c0_1;
    (&nx_2)->c1_0 = float3(s_5)  * cross(_S306, _S307);
    (&nx_2)->c2_0 = float3(s_5)  * cross(_S307, _S305);
    return nx_2;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_3, float3 n_7)
{
    return float3(dot(nx_3->c0_0, n_7), dot(nx_3->c1_0, n_7), dot(nx_3->c2_0, n_7));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_8, float3 n_8)
{
    float l_0 = dot(n_8, n_8);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S308 = n_8 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_8, _S308), 0.0f))  * _S308;
}

float3 shadingPointOffset_0(float3 p_14, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S309 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S310 = float3(b1_0) ;

#line 20
    float3 _S311 = float3(b2_0) ;

#line 20
    float s_6;



    if((dot(_S309 * n0_0 + _S310 * n1_0 + _S311 * n2_0, ng_1)) < 0.0f)
    {

#line 24
        s_6 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_6 = 1.0f;

#line 24
    }
    return p_14 + _S309 * terminatorLift_0(p_14 - p0_0, float3(s_6)  * n0_0) + _S310 * terminatorLift_0(p_14 - p1_0, float3(s_6)  * n1_0) + _S311 * terminatorLift_0(p_14 - p2_0, float3(s_6)  * n2_0);
}


#line 79 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 333
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_30)
{

#line 333
    return kernelContext_30->lights_0[kernelContext_30->params_0[int(5)] * 20U + 5888U + 2U * inst_1 + 1U];
}


#line 332
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_31)
{

#line 332
    return kernelContext_31->lights_0[kernelContext_31->params_0[int(5)] * 20U + 5888U + 2U * inst_2];
}


#line 918
float3 unpackOct16_0(uint packed_3)
{
    float x_3 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_1 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S312 = 1.0f - abs(x_3) - abs(y_1);

#line 922
    thread float3 n_9 = float3(x_3, y_1, _S312);
    if(_S312 < 0.0f)
    {

#line 923
        float _S313;

        if((n_9.x) >= 0.0f)
        {

#line 925
            _S313 = 1.0f;

#line 925
        }
        else
        {

#line 925
            _S313 = -1.0f;

#line 925
        }

#line 925
        float _S314;

#line 925
        if((n_9.y) >= 0.0f)
        {

#line 925
            _S314 = 1.0f;

#line 925
        }
        else
        {

#line 925
            _S314 = -1.0f;

#line 925
        }
        n_9.xy = (float2(1.0f)  - abs(n_9.yx)) * float2(_S313, _S314);

#line 923
    }

#line 928
    return normalize(n_9);
}


#line 1061
float lightTreePdf_0(uint triIdx_0, float3 p_15, float3 n_10, bool isTransmissive_2, KernelContext_0 thread* kernelContext_32)
{
    uint emitterCount_0 = kernelContext_32->params_0[int(23)];
    uint treeNodes_0 = kernelContext_32->params_0[int(111)];

#line 1064
    bool _S315;
    if(treeNodes_0 == 0U)
    {

#line 1065
        _S315 = true;

#line 1065
    }
    else
    {

#line 1065
        _S315 = triIdx_0 >= emitterCount_0;

#line 1065
    }

#line 1065
    if(_S315)
    {

#line 1066
        return 0.0f;
    }

#line 1067
    uint treeBase_2 = 2U * emitterCount_0;

    uint _S316 = (as_type<uint>((kernelContext_32->emitCdf_0[treeBase_2 + treeNodes_0 * 16U + triIdx_0])));

#line 1069
    uint node_1 = 0U;

#line 1069
    uint step_1 = 0U;

#line 1069
    float pdf_3 = 1.0f;

#line 1069
    uint trail_0 = _S316;


    for(;;)
    {

#line 1072
        if(step_1 < 34U)
        {
        }
        else
        {

#line 1072
            break;
        }
        uint o_6 = treeBase_2 + node_1 * 16U;
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_32->emitCdf_0[o_6 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 1077
            return pdf_3;
        }

#line 1078
        uint left_1 = (as_type<uint>((kernelContext_32->emitCdf_0[o_6 + 12U])));

#line 1078
        float _S317 = lightTreeImportance_0(treeBase_2, left_1, p_15, n_10, isTransmissive_2, kernelContext_32);

#line 1078
        float _S318 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_15, n_10, isTransmissive_2, kernelContext_32);



        float sum_1 = _S317 + _S318;
        if(sum_1 <= 0.0f)
        {

#line 1084
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_4 = pdf_3 * (_S318 / sum_1);

#line 1089
            node_1 = rightOrLeaf_1;

#line 1089
            pdf_3 = pdf_4;

#line 1087
        }
        else
        {

#line 1094
            float pdf_5 = pdf_3 * (_S317 / sum_1);

#line 1094
            node_1 = left_1;

#line 1094
            pdf_3 = pdf_5;

#line 1087
        }

#line 1072
        step_1 = step_1 + 1U;

#line 1072
        trail_0 = trail_1;

#line 1072
    }

#line 1098
    return 0.0f;
}


#line 126 "shaders/include/hair_bsdf.slang"
float3 hairSigmaA_0(float3 baseColor_0, float melanin_0, float redness_0, float betaN_0)
{
    if(melanin_0 > 9.9999997473787516e-05f)
    {

        float qty_0 = - log(max(1.0f - clamp(melanin_0, 0.0f, 0.99900001287460327f), 9.9999997473787516e-05f));
        float r_4 = clamp(redness_0, 0.0f, 1.0f);



        return float3((qty_0 * (1.0f - r_4)))  * float3(0.41899999976158142f, 0.69700002670288086f, 1.3700000047683716f) + float3((qty_0 * r_4))  * float3(0.18700000643730164f, 0.40000000596046448f, 1.0499999523162842f);
    }

    float bn_0 = clamp(betaN_0, 0.019999999552965164f, 1.0f);
    float bn2_0 = bn_0 * bn_0;

    float bn4_0 = bn2_0 * bn2_0;



    float3 lnC_0 = log(clamp(baseColor_0, float3(9.9999997473787516e-05f) , float3(1.0f) )) / float3(max(5.9689998626708984f - 0.21500000357627869f * bn_0 + 2.5320000648498535f * bn2_0 - 10.729999542236328f * (bn2_0 * bn_0) + 5.5739998817443848f * bn4_0 + 0.24500000476837158f * (bn4_0 * bn_0), 0.10000000149011612f)) ;
    return lnC_0 * lnC_0;
}


#line 113
float hairFresnel_0(float cosThetaI_0, float eta_1)
{
    float _S319 = clamp(cosThetaI_0, 0.0f, 1.0f);
    float sin2T_0 = (1.0f - _S319 * _S319) / (eta_1 * eta_1);
    if(sin2T_0 >= 1.0f)
    {

#line 118
        return 1.0f;
    }

#line 119
    float cosThetaT_0 = sqrt(max(0.0f, 1.0f - sin2T_0));
    float _S320 = eta_1 * _S319;

#line 120
    float rParl_0 = (_S320 - cosThetaT_0) / max(_S320 + cosThetaT_0, 1.00000001168609742e-07f);
    float _S321 = eta_1 * cosThetaT_0;

#line 121
    float rPerp_0 = (_S319 - _S321) / max(_S319 + _S321, 1.00000001168609742e-07f);
    return 0.5f * (rParl_0 * rParl_0 + rPerp_0 * rPerp_0);
}


#line 17
struct HairParams_0
{
    float3 sigmaA_0;
    float betaM_0;
    float betaN_1;
    float ior_0;
    float alphaRad_0;
    float h_15;
    float coat_0;
};


#line 150
void hairLobeParams_0(const HairParams_0 thread* hp_0, float sinThetaO_1, float cosThetaO_1, array<float, int(4)> thread* v_15, float thread* s_7, float thread* gammaO_0, float thread* gammaT_0, array<float3, int(4)> thread* ap_0, array<float, int(4)> thread* apPdf_0)
{

#line 162
    float bm_0 = clamp(hp_0->betaM_0, 0.039999999105930328f, 1.0f);
    float bn_1 = clamp(hp_0->betaN_1, 0.039999999105930328f, 1.0f);
    float bm2_0 = bm_0 * bm_0;
    float _S322 = 0.72600001096725464f * bm_0 + 0.81199997663497925f * bm2_0 + 3.7000000476837158f * bm2_0 * bm_0;
    float _S323 = max(_S322 * _S322, 9.9999997473787516e-05f);
    (*v_15)[int(0)] = _S323;
    (*v_15)[int(1)] = 0.25f * _S323;
    float _S324 = 4.0f * _S323;

#line 169
    (*v_15)[int(2)] = _S324;
    (*v_15)[int(3)] = _S324;

    float bn2_1 = bn_1 * bn_1;
    float bn4_1 = bn2_1 * bn2_1;
    float bn8_0 = bn4_1 * bn4_1;

    *s_7 = max(0.62665706872940063f * (0.26499998569488525f * bn_1 + 1.1940000057220459f * bn2_1 + 5.3720002174377441f * (bn8_0 * bn8_0 * bn4_1 * bn2_1)), 0.0010000000474974513f);

    float _S325 = max(hp_0->ior_0, 1.0499999523162842f);
    float sinThetaT_0 = sinThetaO_1 / _S325;
    float cosThetaT_1 = sqrt(max(1.0f - sinThetaT_0 * sinThetaT_0, 9.99999997475242708e-07f));

#line 180
    float _S326 = hp_0->h_15;

    float sinGammaT_0 = clamp(hp_0->h_15 / max(sqrt(max(_S325 * _S325 - sinThetaO_1 * sinThetaO_1, 9.99999997475242708e-07f)) / max(cosThetaO_1, 9.9999997473787516e-05f), 9.9999997473787516e-05f), -0.99989998340606689f, 0.99989998340606689f);
    float cosGammaT_0 = sqrt(max(1.0f - sinGammaT_0 * sinGammaT_0, 9.99999997475242708e-07f));
    *gammaO_0 = asin(clamp(hp_0->h_15, -0.99989998340606689f, 0.99989998340606689f));
    *gammaT_0 = asin(sinGammaT_0);


    float f_4 = hairFresnel_0(cosThetaO_1 * sqrt(max(1.0f - _S326 * _S326, 9.99999997475242708e-07f)), _S325);

#line 188
    float _S327 = hp_0->coat_0;

#line 188
    float f_5;
    if((hp_0->coat_0) > 0.0f)
    {

#line 189
        f_5 = mix(f_4, min(f_4 * 1.6000000238418579f + 0.039999999105930328f, 0.94999998807907104f), _S327);

#line 189
    }
    else
    {

#line 189
        f_5 = f_4;

#line 189
    }

    float3 tAbs_0 = exp(- hp_0->sigmaA_0 * float3((2.0f * cosGammaT_0 / cosThetaT_1)) );

    (*ap_0)[int(0)] = float3(f_5) ;
    float _S328 = 1.0f - f_5;

#line 194
    float3 _S329 = float3((_S328 * _S328))  * tAbs_0;

#line 194
    (*ap_0)[int(1)] = _S329;
    float3 _S330 = _S329 * tAbs_0 * float3(f_5) ;

#line 195
    (*ap_0)[int(2)] = _S330;
    (*ap_0)[int(3)] = _S330 * float3(f_5)  * tAbs_0 / max(float3(1.0f)  - float3(f_5)  * tAbs_0, float3(9.9999997473787516e-06f) );

#line 196
    int p_16 = int(0);

#line 196
    float sumL_0 = 0.0f;


    for(;;)
    {

#line 199
        if(p_16 < int(4))
        {
        }
        else
        {

#line 199
            break;
        }
        float l_1 = 0.2125999927520752f * (*ap_0)[p_16].x + 0.71520000696182251f * (*ap_0)[p_16].y + 0.072200000286102295f * (*ap_0)[p_16].z;
        (*apPdf_0)[p_16] = l_1;
        float sumL_1 = sumL_0 + l_1;

#line 199
        p_16 = p_16 + int(1);

#line 199
        sumL_0 = sumL_1;

#line 199
    }

#line 205
    bool _S331 = sumL_0 > 9.999999960041972e-13f;

#line 205
    if(_S331)
    {

#line 205
        f_5 = 1.0f / sumL_0;

#line 205
    }
    else
    {

#line 205
        f_5 = 0.25f;

#line 205
    }

#line 205
    p_16 = int(0);
    for(;;)
    {

#line 206
        if(p_16 < int(4))
        {
        }
        else
        {

#line 206
            break;
        }

#line 206
        int _S332 = p_16;
        if(_S331)
        {

#line 207
            sumL_0 = (*apPdf_0)[_S332] * f_5;

#line 207
        }
        else
        {

#line 207
            sumL_0 = 0.25f;

#line 207
        }

#line 207
        (*apPdf_0)[_S332] = sumL_0;

#line 206
        p_16 = p_16 + int(1);

#line 206
    }

    return;
}

void hairTiltThetaO_0(int p_17, float alphaRad_1, float sinThetaO_2, float cosThetaO_2, float thread* sinOp_0, float thread* cosOp_0)
{

#line 211
    float tilt_0;


    if(p_17 == int(0))
    {

#line 214
        tilt_0 = -2.0f * alphaRad_1;

#line 214
    }
    else
    {

#line 215
        if(p_17 == int(1))
        {

#line 215
            tilt_0 = alphaRad_1;

#line 215
        }
        else
        {

#line 216
            if(p_17 == int(2))
            {

#line 216
                tilt_0 = 4.0f * alphaRad_1;

#line 216
            }
            else
            {

#line 216
                tilt_0 = 0.0f;

#line 216
            }

#line 215
        }

#line 214
    }


    if((abs(tilt_0)) < 9.99999997475242708e-07f)
    {
        *sinOp_0 = sinThetaO_2;
        *cosOp_0 = cosThetaO_2;
        return;
    }


    float _S333 = clamp(sinThetaO_2 * cos(tilt_0) - cosThetaO_2 * sin(tilt_0), -0.99989998340606689f, 0.99989998340606689f);

#line 225
    *sinOp_0 = _S333;
    *cosOp_0 = sqrt(max(1.0f - _S333 * _S333, 9.99999997475242708e-07f));
    return;
}


#line 28
float hairBesselI0_0(float x_4)
{

#line 28
    int i_7 = int(0);

#line 28
    float ifact_0 = 1.0f;

#line 28
    float x2i_0 = 1.0f;

#line 28
    float i4_0 = 1.0f;

#line 28
    float val_0 = 0.0f;

#line 34
    for(;;)
    {

#line 34
        if(i_7 < int(10))
        {
        }
        else
        {

#line 34
            break;
        }
        if(i_7 > int(1))
        {

#line 36
            ifact_0 = ifact_0 * float(i_7);

#line 36
        }

        float val_1 = val_0 + x2i_0 / (i4_0 * ifact_0 * ifact_0);
        float x2i_1 = x2i_0 * (x_4 * x_4);
        float i4_1 = i4_0 * 4.0f;

#line 34
        i_7 = i_7 + int(1);

#line 34
        x2i_0 = x2i_1;

#line 34
        i4_0 = i4_1;

#line 34
        val_0 = val_1;

#line 34
    }

#line 42
    return val_0;
}

float hairLogI0_0(float x_5)
{
    if(x_5 > 12.0f)
    {

#line 48
        return x_5 + 0.5f * (- log(6.2831854820251465f) + log(1.0f / x_5) + 1.0f / (8.0f * x_5));
    }

#line 49
    return log(max(hairBesselI0_0(x_5), 1.00000000317107685e-30f));
}

float hairMp_0(float cosThetaI_1, float cosThetaO_3, float sinThetaI_0, float sinThetaO_3, float v_16)
{
    float a_2 = cosThetaI_1 * cosThetaO_3 / v_16;
    float b_2 = sinThetaI_0 * sinThetaO_3 / v_16;
    if(v_16 <= 0.10000000149011612f)
    {
        return exp(hairLogI0_0(a_2) - b_2 - 1.0f / v_16 + 0.69314718246459961f + log(1.0f / (2.0f * v_16)));
    }
    else
    {
        float invV_0 = 1.0f / v_16;

        return exp(- b_2) * hairBesselI0_0(a_2) / max(0.5f * (exp(invV_0) - exp(- invV_0)) * 2.0f * v_16, 1.00000000317107685e-30f);
    }

#line 64
}


#line 100
float hairPhiDeflect_0(int p_18, float gammaO_1, float gammaT_1)
{
    float _S334 = float(p_18);

#line 102
    return 2.0f * _S334 * gammaT_1 - 2.0f * gammaO_1 + _S334 * 3.1415927410125732f;
}


#line 93
float hairWrapPhi_0(float phi_4)
{

#line 93
    float _S335 = phi_4;

    for(;;)
    {

#line 95
        if(_S335 > 3.1415927410125732f)
        {
        }
        else
        {

#line 95
            break;
        }

#line 95
        _S335 = _S335 - 6.2831854820251465f;

#line 95
    }
    for(;;)
    {

#line 96
        if(_S335 < -3.1415927410125732f)
        {
        }
        else
        {

#line 96
            break;
        }

#line 96
        _S335 = _S335 + 6.2831854820251465f;

#line 96
    }
    return _S335;
}


#line 68
float hairLogistic_0(float x_6, float s_8)
{

    float e_0 = exp(- abs(x_6) / s_8);
    float _S336 = 1.0f + e_0;
    return e_0 / max(s_8 * _S336 * _S336, 1.00000000317107685e-30f);
}

float hairLogisticCdf_0(float x_7, float s_9)
{
    return 1.0f / (1.0f + exp(- x_7 / s_9));
}

float hairTrimmedLogistic_0(float x_8, float s_10, float a_3, float b_3)
{
    return hairLogistic_0(x_8, s_10) / max(hairLogisticCdf_0(b_3, s_10) - hairLogisticCdf_0(a_3, s_10), 1.00000000317107685e-30f);
}


#line 105
float hairNp_0(float phi_5, int p_19, float s_11, float gammaO_2, float gammaT_2)
{
    if(p_19 >= int(3))
    {

#line 108
        return 0.15915493667125702f;
    }
    return hairTrimmedLogistic_0(hairWrapPhi_0(phi_5 - hairPhiDeflect_0(p_19, gammaO_2, gammaT_2)), s_11, -3.1415927410125732f, 3.1415927410125732f);
}


#line 231
float3 evalHairBsdf_0(const HairParams_0 thread* hp_1, float3 woF_0, float3 wiF_0, float thread* pdfOut_0)
{
    float sinThetaO_4 = clamp(woF_0.x, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaO_4 = sqrt(max(1.0f - sinThetaO_4 * sinThetaO_4, 9.99999997475242708e-07f));
    float sinThetaI_1 = clamp(wiF_0.x, -0.99989998340606689f, 0.99989998340606689f);
    float _S337 = sqrt(max(1.0f - sinThetaI_1 * sinThetaI_1, 9.99999997475242708e-07f));


    float _S338 = atan2(wiF_0.z, wiF_0.y) - atan2(woF_0.z, woF_0.y);

    thread array<float, int(4)> v_17;
    thread float s_12;

#line 242
    thread float gammaO_3;

#line 242
    thread float gammaT_3;
    thread array<float3, int(4)> ap_1;
    thread array<float, int(4)> apPdf_1;

#line 244
    hairLobeParams_0(hp_1, sinThetaO_4, cosThetaO_4, &v_17, &s_12, &gammaO_3, &gammaT_3, &ap_1, &apPdf_1);


    float3 _S339 = float3(0.0f) ;

#line 247
    int p_20 = int(0);

#line 247
    float3 fSum_0 = _S339;

#line 247
    float pSum_0 = 0.0f;

    for(;;)
    {

#line 249
        if(p_20 < int(4))
        {
        }
        else
        {

#line 249
            break;
        }
        thread float sinOp_1;

#line 251
        thread float cosOp_1;
        hairTiltThetaO_0(p_20, hp_1->alphaRad_0, sinThetaO_4, cosThetaO_4, &sinOp_1, &cosOp_1);


        float contrib_0 = hairMp_0(_S337, cosOp_1, sinThetaI_1, sinOp_1, v_17[p_20]) * hairNp_0(_S338, p_20, s_12, gammaO_3, gammaT_3);
        float3 fSum_1 = fSum_0 + ap_1[p_20] * float3(contrib_0) ;
        float pSum_1 = pSum_0 + apPdf_1[p_20] * contrib_0;

#line 249
        p_20 = p_20 + int(1);

#line 249
        fSum_0 = fSum_1;

#line 249
        pSum_0 = pSum_1;

#line 249
    }

#line 259
    *pdfOut_0 = pSum_0;
    return fSum_0;
}


#line 86
float hairSampleTrimmedLogistic_0(float u_5, float s_13, float a_4, float b_4)
{
    float _S340 = hairLogisticCdf_0(a_4, s_13);

    return clamp(- s_13 * log(max(1.0f / max(u_5 * (hairLogisticCdf_0(b_4, s_13) - _S340) + _S340, 1.00000001168609742e-07f) - 1.0f, 1.00000001168609742e-07f)), a_4, b_4);
}


#line 265
float3 sampleHairBsdf_0(const HairParams_0 thread* hp_2, float3 woF_1, float uLobe_0, float u1_2, float u2_2, float uPhi_0, float thread* pdfOut_1, float3 thread* weightOut_0, int thread* pSel_0)
{

#line 277
    float sinThetaO_5 = clamp(woF_1.x, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaO_5 = sqrt(max(1.0f - sinThetaO_5 * sinThetaO_5, 9.99999997475242708e-07f));
    float phiO_0 = atan2(woF_1.z, woF_1.y);

    thread array<float, int(4)> v_18;
    thread float s_14;

#line 282
    thread float gammaO_4;

#line 282
    thread float gammaT_4;
    thread array<float3, int(4)> ap_2;
    thread array<float, int(4)> apPdf_2;

#line 284
    hairLobeParams_0(hp_2, sinThetaO_5, cosThetaO_5, &v_18, &s_14, &gammaO_4, &gammaT_4, &ap_2, &apPdf_2);



    *pSel_0 = int(3);

#line 288
    int p_21 = int(0);

#line 288
    float acc_0 = 0.0f;

    for(;;)
    {

#line 290
        if(p_21 < int(3))
        {
        }
        else
        {

#line 290
            break;
        }
        float acc_1 = acc_0 + apPdf_2[p_21];
        if(uLobe_0 < acc_1)
        {
            *pSel_0 = p_21;
            break;
        }

#line 290
        p_21 = p_21 + int(1);

#line 290
        acc_0 = acc_1;

#line 290
    }

#line 290
    float _S341 = hp_2->alphaRad_0;

#line 301
    thread float sinOp_2;

#line 301
    thread float cosOp_2;
    hairTiltThetaO_0(*pSel_0, hp_2->alphaRad_0, sinThetaO_5, cosThetaO_5, &sinOp_2, &cosOp_2);

    float _S342 = max(u1_2, 9.9999997473787516e-06f);

    float cosTheta_2 = clamp(1.0f + v_18[*pSel_0] * log(_S342 + (1.0f - _S342) * exp(-2.0f / v_18[*pSel_0])), -1.0f, 1.0f);


    float sinThetaI_2 = clamp(- cosTheta_2 * sinOp_2 + sqrt(max(1.0f - cosTheta_2 * cosTheta_2, 0.0f)) * cos(6.2831854820251465f * u2_2) * cosOp_2, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaI_2 = sqrt(max(1.0f - sinThetaI_2 * sinThetaI_2, 9.99999997475242708e-07f));

#line 310
    float dPhi_0;



    if((*pSel_0) < int(3))
    {

#line 314
        dPhi_0 = hairPhiDeflect_0(*pSel_0, gammaO_4, gammaT_4) + hairSampleTrimmedLogistic_0(uPhi_0, s_14, -3.1415927410125732f, 3.1415927410125732f);

#line 314
    }
    else
    {

#line 314
        dPhi_0 = 6.2831854820251465f * uPhi_0;

#line 314
    }



    float phiI_0 = phiO_0 + dPhi_0;
    float3 wiF_1 = normalize(float3(sinThetaI_2, cosThetaI_2 * cos(phiI_0), cosThetaI_2 * sin(phiI_0)));


    float3 _S343 = float3(0.0f) ;

#line 322
    p_21 = int(0);

#line 322
    float3 fSum_2 = _S343;

#line 322
    float pSum_2 = 0.0f;

    for(;;)
    {

#line 324
        if(p_21 < int(4))
        {
        }
        else
        {

#line 324
            break;
        }
        thread float sOp_0;

#line 326
        thread float cOp_0;
        hairTiltThetaO_0(p_21, _S341, sinThetaO_5, cosThetaO_5, &sOp_0, &cOp_0);


        float contrib_1 = hairMp_0(cosThetaI_2, cOp_0, sinThetaI_2, sOp_0, v_18[p_21]) * hairNp_0(dPhi_0, p_21, s_14, gammaO_4, gammaT_4);
        float3 fSum_3 = fSum_2 + ap_2[p_21] * float3(contrib_1) ;
        float pSum_3 = pSum_2 + apPdf_2[p_21] * contrib_1;

#line 324
        p_21 = p_21 + int(1);

#line 324
        fSum_2 = fSum_3;

#line 324
        pSum_2 = pSum_3;

#line 324
    }

#line 334
    *pdfOut_1 = max(pSum_2, 9.999999960041972e-13f);
    if(pSum_2 > 9.999999960041972e-13f)
    {

#line 335
        fSum_2 = fSum_2 / float3(pSum_2) ;

#line 335
    }
    else
    {

#line 335
        fSum_2 = _S343;

#line 335
    }

#line 335
    *weightOut_0 = fSum_2;
    return wiF_1;
}


#line 1116 "shaders/include/pt_core.slang"
float3 spectralWeight_0(float u_6)
{
    float lam_0 = 660.0f - 220.0f * u_6;
    float dr_0 = (lam_0 - 615.0f) / 42.0f;
    float dv_0 = (lam_0 - 445.0f) / 16.0f;
    float dg_0 = (lam_0 - 540.0f) / 42.0f;
    float db_0 = (lam_0 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}



float dispersiveIor_0(float ior_1, float dispersion_0, float u_7)
{
    float lam_1 = 660.0f - 220.0f * u_7;


    return max(ior_1 + (ior_1 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 330
float albedoAt_0(uint i_8, KernelContext_0 thread* kernelContext_33)
{

#line 330
    return (as_type<float>((kernelContext_33->lights_0[kernelContext_33->params_0[int(5)] * 20U + i_8])));
}


#line 531
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_34)
{
    float x_9 = saturate(cosO_0) * 31.0f;
    float y_2 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S344 = min(uint(x_9), 30U);
    uint _S345 = min(uint(y_2), 30U);
    float fx_1 = x_9 - float(_S344);
    float fy_1 = y_2 - float(_S345);
    uint _S346 = _S345 * 32U + _S344;

#line 539
    float _S347 = albedoAt_0(_S346, kernelContext_34);

#line 539
    float _S348 = albedoAt_0(_S346 + 1U, kernelContext_34);

#line 539
    float a_5 = mix(_S347, _S348, fx_1);
    uint _S349 = (_S345 + 1U) * 32U + _S344;

#line 540
    float _S350 = albedoAt_0(_S349, kernelContext_34);

#line 540
    float _S351 = albedoAt_0(_S349 + 1U, kernelContext_34);
    return mix(a_5, mix(_S350, _S351, fx_1), fy_1);
}


#line 558
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_2, bool outside_0, KernelContext_0 thread* kernelContext_35)
{
    float x_10 = saturate(cosO_1) * 15.0f;
    float y_3 = saturate(rough_0) * 15.0f;
    float z_1 = clamp((ior_2 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S352 = min(uint(x_10), 14U);
    uint _S353 = min(uint(y_3), 14U);
    uint z0_2 = uint(z_1);
    float _S354 = x_10 - float(_S352);
    float _S355 = y_3 - float(_S353);
    float fz_0 = z_1 - float(z0_2);

#line 568
    uint k_0;
    if(outside_0)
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
    uint _S356 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_8;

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

        uint _S357 = 1280U + (_S356 + ((z0_2 + k_0) * 16U + _S353) * 16U + _S352);

#line 574
        float _S358 = albedoAt_0(_S357, kernelContext_35);

#line 574
        float _S359 = albedoAt_0(_S357 + 1U, kernelContext_35);

#line 574
        float a_6 = mix(_S358, _S359, _S354);
        uint _S360 = _S357 + 16U;

#line 575
        float _S361 = albedoAt_0(_S360, kernelContext_35);

#line 575
        float _S362 = albedoAt_0(_S360 + 1U, kernelContext_35);
        c_8[k_0] = mix(a_6, mix(_S361, _S362, _S354), _S355);

#line 571
        k_0 = k_0 + 1U;

#line 571
    }

#line 578
    return mix(c_8[int(0)], c_8[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_5, KernelContext_0 thread* kernelContext_36)
{
    float x_11 = saturate(cosO_2) * 15.0f;
    float y_4 = saturate(r_5) * 15.0f;
    uint _S363 = min(uint(x_11), 14U);
    uint _S364 = min(uint(y_4), 14U);
    float fx_2 = x_11 - float(_S363);
    float fy_2 = y_4 - float(_S364);
    uint _S365 = 1024U + _S364 * 16U + _S363;

#line 590
    float _S366 = albedoAt_0(_S365, kernelContext_36);

#line 590
    float _S367 = albedoAt_0(_S365 + 1U, kernelContext_36);

#line 590
    float a_7 = mix(_S366, _S367, fx_2);
    uint _S368 = 1024U + (_S364 + 1U) * 16U + _S363;

#line 591
    float _S369 = albedoAt_0(_S368, kernelContext_36);

#line 591
    float _S370 = albedoAt_0(_S368 + 1U, kernelContext_36);
    return mix(a_7, mix(_S369, _S370, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S371 = rgb_0.x;

#line 58
    float _S372 = rgb_0.y;

#line 58
    float _S373 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S371 - 0.014611000195145607f * _S372 + 0.039239998906850815f * _S373, -0.17695799469947815f * _S371 + 1.2392250299453735f * _S372 - 0.0622670017182827f * _S373, 0.048197001218795776f * _S371 - 0.034299999475479126f * _S372 + 0.98610299825668335f * _S373), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
}


#line 97
void fresnelAmplitudesDielectric_0(float cos1_0, float n1_1, float n2_1, float thread* rs_1, float thread* rp_1, float thread* cos2_0)
{
    float eta_2 = n1_1 / max(n2_1, 9.9999997473787516e-05f);
    float sin2Sq_0 = eta_2 * eta_2 * max(0.0f, 1.0f - cos1_0 * cos1_0);
    if(sin2Sq_0 >= 1.0f)
    {

        *rs_1 = 1.0f;
        *rp_1 = 1.0f;
        *cos2_0 = 0.0f;
        return;
    }
    float _S374 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S374;
    float _S375 = n1_1 * cos1_0;

#line 110
    float _S376 = n2_1 * _S374;

#line 110
    *rs_1 = (_S375 - _S376) / max(_S375 + _S376, 9.99999997475242708e-07f);
    float _S377 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S377 - n1_1 * *cos2_0) / max(_S377 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
    return;
}


float airyReflectancePol_0(float r12_0, float r23_0, float cosDelta_0)
{
    float r12Sq_0 = r12_0 * r12_0;
    float r23Sq_0 = r23_0 * r23_0;
    float cross2_0 = 2.0f * r12_0 * r23_0 * cosDelta_0;


    return saturate((r12Sq_0 + r23Sq_0 + cross2_0) / max(1.0f + r12Sq_0 * r23Sq_0 + cross2_0, 9.99999997475242708e-07f));
}




float evalThinFilmAirySingle_0(float cosI_1, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_1, float baseF0Lam_0, float lamNm_0)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_1, iorBase_0), baseF0Lam_0, metallic_1);
    }
    thread float r12s_0;

#line 142
    thread float r12p_0;

#line 142
    thread float cos2_1;
    fresnelAmplitudesDielectric_0(cosI_1, 1.0f, iorFilm_0, &r12s_0, &r12p_0, &cos2_1);

#line 148
    float cosDelta_1 = cos(6.2831854820251465f * (2.0f * iorFilm_0 * thicknessNm_0 * cos2_1) / max(lamNm_0, 100.0f));


    thread float r23sD_0;

#line 151
    thread float r23pD_0;

#line 151
    thread float cos3_0;
    fresnelAmplitudesDielectric_0(cos2_1, iorFilm_0, iorBase_0, &r23sD_0, &r23pD_0, &cos3_0);
    float rDiel_0 = 0.5f * (airyReflectancePol_0(r12s_0, r23sD_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23pD_0, cosDelta_1));

    if(metallic_1 <= 9.9999997473787516e-05f)
    {

#line 156
        return rDiel_0;
    }


    float r23Metal_0 = - sqrt(saturate(baseF0Lam_0 + (1.0f - baseF0Lam_0) * pow(1.0f - saturate(cos2_1), 5.0f)));

    return mix(rDiel_0, 0.5f * (airyReflectancePol_0(r12s_0, r23Metal_0, cosDelta_1) + airyReflectancePol_0(r12p_0, r23Metal_0, cosDelta_1)), metallic_1);
}


#line 20
float3 cie1931Xyz_0(float lam_3)
{
    float _S378 = lam_3 - 442.0f;

#line 22
    float _S379;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S379 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S379 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_2 = _S378 * _S379;
    float _S380 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S379 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S379 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S380 * _S379;
    float _S381 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S379 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S379 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S381 * _S379;
    float x_12 = 0.3619999885559082f * exp(-0.5f * t1_2 * t1_2) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S382 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S379 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S379 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_3 = _S382 * _S379;
    float _S383 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S379 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S379 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_3 = _S383 * _S379;
    float y_5 = 0.82099997997283936f * exp(-0.5f * u1_3 * u1_3) + 0.28600001335144043f * exp(-0.5f * u2_3 * u2_3);

    float _S384 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S379 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S379 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S384 * _S379;
    float _S385 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S379 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S379 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S385 * _S379;

    return float3(x_12, y_5, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S386 = xyz_0.x;

#line 43
    float _S387 = xyz_0.y;

#line 43
    float _S388 = xyz_0.z;



    return float3(3.2404541969299316f * _S386 - 1.5371384620666504f * _S387 - 0.49853140115737915f * _S388, -0.96926599740982056f * _S386 + 1.8760107755661011f * _S387 + 0.041556000709533691f * _S388, 0.055643398314714432f * _S386 - 0.20402589440345764f * _S387 + 1.057225227355957f * _S388) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_2, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_2, float3 albedo_2)
{

#line 177
    float3 _S389 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_2 = _S389;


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
        if(metallic_2 > 9.9999997473787516e-05f)
        {

#line 183
            baseF0_0 = spectralUpsample_0(albedo_2, lam_5);

#line 183
        }
        else
        {

#line 183
            baseF0_0 = 0.039999999105930328f;

#line 183
        }

        float3 acc_3 = acc_2 + float3(evalThinFilmAirySingle_0(cosI_2, iorFilm_1, thicknessNm_1, iorBase_1, metallic_2, baseF0_0, lam_5))  * spectralCmfRgb_0(lam_5);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_2 = acc_3;

#line 180
    }

#line 187
    return saturate(acc_2 * float3(0.125f) );
}


#line 232 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_4, float u2_4)
{
    float r_6 = sqrt(u1_4);
    float phi_6 = 6.2831854820251465f * u2_4;
    return float3(r_6 * cos(phi_6), r_6 * sin(phi_6), sqrt(max(0.0f, 1.0f - u1_4)));
}


#line 1367
bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_5, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_37)
{

#line 1379
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1382
    uint hop_0 = 0U;

#line 1382
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1383
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1383
            break;
        }
        float rem_0 = tMax_5 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1387
            return false;
        }

#line 1388
        thread RayDesc_0 r_7;
        (&r_7)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_7)->Direction_0 = rd_0;
        (&r_7)->TMin_0 = 0.0f;
        (&r_7)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_5;
        (&q_5)->reset({ (r_7.Origin_0), (r_7.Direction_0), (r_7.TMin_0), (r_7.TMax_0) }, (kernelContext_37->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1395
            bool _S390 = ((&q_5)->next());

#line 1395
            if(_S390)
            {
            }
            else
            {

#line 1395
                break;
            }

#line 1395
        }
        uint _S391 = (_slang_committed_intersection_type_to_uint((&q_5)->get_committed_intersection_type()));

#line 1396
        if(_S391 != 1U)
        {

#line 1397
            return false;
        }

#line 1398
        float dt_0 = ((&q_5)->get_committed_distance());
        uint _S392 = ((&q_5)->get_committed_instance_id());

#line 1399
        if(_S392 == targetInst_0)
        {
            uint prim_1 = ((&q_5)->get_committed_primitive_id());

#line 1401
            float3 _S393 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_37);

            if((dot(rd_0, _S393)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S393;
                *exitPrim_0 = prim_1;
                float2 _S394 = ((&q_5)->get_committed_triangle_barycentric_coord());

#line 1408
                *exitBary_0 = _S394;
                return true;
            }

#line 1399
        }

#line 1412
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1383
        hop_0 = hop_0 + 1U;

#line 1383
        walked_0 = walked_1;

#line 1383
    }

#line 1414
    return false;
}


#line 225
float3 transformNormal_0(uint base_3, float3 n_11, KernelContext_0 thread* kernelContext_38)
{

#line 225
    InstXform_0 _S395 = loadInstXform_0(base_3, kernelContext_38);

#line 225
    thread InstXform_0 _S396 = _S395;

#line 225
    NormalXform_0 _S397 = makeNormalXform_0(&_S396);

#line 225
    thread NormalXform_0 _S398 = _S397;

#line 225
    float3 _S399 = xformNormal_0(&_S398, n_11);

    return _S399;
}


#line 1419
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_2, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_39)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_39->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_39->instances_0[inst_3];
    uint i0_3 = kernelContext_39->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_39->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_39->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_2.x;
    float b2_1 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1429
    float3 _S400 = vertexNormal_0(i0_3, kernelContext_39);
    float3 _S401 = float3(b0_0)  * _S400;

#line 1430
    float3 _S402 = vertexNormal_0(i1_0, kernelContext_39);

#line 1430
    float3 _S403 = _S401 + float3(b1_1)  * _S402;

#line 1430
    float3 _S404 = vertexNormal_0(i2_0, kernelContext_39);

#line 1430
    float3 nsObj_0 = _S403 + float3(b2_1)  * _S404;

#line 1430
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1432
        float3 _S405 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_39);

        float3 ns_1 = normalize(_S405);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1435
            ns_0 = - ns_1;

#line 1435
        }
        else
        {

#line 1435
            ns_0 = ns_1;

#line 1435
        }

#line 1432
    }
    else
    {

#line 1432
        ns_0 = ngOut_0;

#line 1432
    }

#line 1438
    uint mi_2 = kernelContext_39->instances_0[inst_3 + 2U] * 56U;
    uint texNm_0 = uint(kernelContext_39->materials_0[mi_2 + 13U]);

#line 1439
    bool _S406;
    if(texNm_0 > 0U)
    {

#line 1440
        _S406 = bumpWeight_0 > 0.0099999997764825821f;

#line 1440
    }
    else
    {

#line 1440
        _S406 = false;

#line 1440
    }

#line 1440
    if(_S406)
    {
        uint _S407 = inst_3 + 4U;

#line 1442
        float3 _S408 = vertexPos_0(i0_3, kernelContext_39);

#line 1442
        float3 _S409 = transformPoint_0(_S407, _S408, kernelContext_39);

#line 1442
        float3 _S410 = vertexPos_0(i1_0, kernelContext_39);

#line 1442
        float3 _S411 = transformPoint_0(_S407, _S410, kernelContext_39);

#line 1442
        float3 _S412 = vertexPos_0(i2_0, kernelContext_39);

#line 1442
        float3 _S413 = transformPoint_0(_S407, _S412, kernelContext_39);


        float3 e1_0 = _S411 - _S409;
        float3 e2_0 = _S413 - _S409;
        uint _S414 = 8U * i0_3;

#line 1447
        float2 uv0_1 = float2(kernelContext_39->uvs_0[_S414], kernelContext_39->uvs_0[_S414 + 1U]);
        uint _S415 = 8U * i1_0;
        uint _S416 = 8U * i2_0;
        float2 _S417 = float2(kernelContext_39->uvs_0[_S415], kernelContext_39->uvs_0[_S415 + 1U]) - uv0_1;

#line 1450
        float2 _S418 = float2(kernelContext_39->uvs_0[_S416], kernelContext_39->uvs_0[_S416 + 1U]) - uv0_1;

#line 1450
        float2 uv_2 = uv0_1 + float2(b1_1)  * _S417 + float2(b2_1)  * _S418;


        float _S419 = _S417.x;

#line 1453
        float _S420 = _S418.y;

#line 1453
        float _S421 = _S418.x;

#line 1453
        float _S422 = _S417.y;

#line 1453
        float det_0 = _S419 * _S420 - _S421 * _S422;

#line 1453
        float3 _S423 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S420)  - e2_0 * float3(_S422) ) / _S423;
        float3 dPdv_0 = (e2_0 * float3(_S419)  - e1_0 * float3(_S421) ) / _S423;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1457
            _S406 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1457
        }
        else
        {

#line 1457
            _S406 = false;

#line 1457
        }

#line 1457
        if(_S406)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1460
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1461
                bt_1 = - bt_0;

#line 1461
            }
            else
            {

#line 1461
                bt_1 = bt_0;

#line 1461
            }

#line 1461
            float3 _S424 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_39);

            float3 nt_0 = _S424 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_39->materials_0[mi_2 + 14U] * bumpWeight_0;

#line 1464
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1457
        }

#line 1440
    }

#line 1468
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1468
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1468
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_3, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_40)
{

#line 1488
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S425 = float3(1.0f) ;

#line 1491
    *rwThr_0 = _S425;
    float3 a_8 = clamp(albedo_3, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1492
    float3 _S426 = float3(1.0f) ;

    float3 sssAlpha_0 = _S426 - exp(a_8 * (float3(-5.094059944152832f)  + a_8 * (float3(2.6118800640106201f)  - a_8 * float3(4.3180499076843262f) )));


    float3 _S427 = float3(9.9999997473787516e-05f) ;
    float3 _S428 = _S426 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S425 - sssAlpha_0), _S427)), float3(0.18000000715255737f) , _S425), _S427);


    float _S429 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S430 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S431 = - ngIn_0;

#line 1505
    thread float3 tIn_0;

#line 1505
    thread float3 bIn_0;
    basis_0(_S431, &tIn_0, &bIn_0);
    float _S432 = Rng_next_0(rng_2);

#line 1507
    float _S433 = Rng_next_0(rng_2);

#line 1507
    float3 dLoc_0 = cosineLocal_0(_S432, _S433);

#line 1507
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S431);

#line 1507
    uint step_2 = 0U;

#line 1507
    float3 pos_1 = _S430;


    for(;;)
    {

#line 1510
        if(step_2 < 48U)
        {
        }
        else
        {

#line 1510
            break;
        }
        float3 _S434 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S434.x + _S434.y + _S434.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1515
            return false;
        }

#line 1516
        float3 cpdf_0 = _S434 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S435 = cpdf_0.x;

#line 1518
        uint ch_0;

#line 1518
        if(uc_0 < _S435)
        {

#line 1518
            ch_0 = 0U;

#line 1518
        }
        else
        {

#line 1518
            if(uc_0 < (_S435 + cpdf_0.y))
            {

#line 1518
                ch_0 = 1U;

#line 1518
            }
            else
            {

#line 1518
                ch_0 = 2U;

#line 1518
            }

#line 1518
        }

        float _S436 = Rng_next_0(rng_2);

#line 1520
        float tStep_0 = - log(max(1.0f - _S436, 9.99999997475242708e-07f)) / _S428[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1525
        bool _S437 = traceSameInstanceExit_0(targetInst_1, pos_1, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_40);
        if(_S437)
        {
            float3 tr_7 = exp(- _S428 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_7);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1531
                return false;
            }

#line 1532
            *rwThr_0 = *rwThr_0 * (tr_7 / float3(pdfExit_0) );
            *pExit_0 = pos_1 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1534
            float3 _S438 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S429, kernelContext_40);
            *nExitShade_0 = _S438;
            return true;
        }

#line 1536
        float3 _S439 = float3(tStep_0) ;


        float3 pos_2 = pos_1 + rd_1 * _S439;
        float3 tr_8 = exp(- _S428 * _S439);
        float pdfScat_0 = dot(cpdf_0, _S428 * tr_8);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1543
            return false;
        }

#line 1544
        *rwThr_0 = *rwThr_0 * (_S428 * sssAlpha_0 * tr_8 / float3(pdfScat_0) );


        float _S440 = Rng_next_0(rng_2);

#line 1547
        float cosT_0 = 1.0f - 2.0f * _S440;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S441 = Rng_next_0(rng_2);

#line 1549
        float phi_7 = 6.2831854820251465f * _S441;
        float3 _S442 = float3(sinT_0 * cos(phi_7), sinT_0 * sin(phi_7), cosT_0);


        if(step_2 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S443 = Rng_next_0(rng_2);

#line 1556
            if(_S443 > pr_0)
            {

#line 1557
                return false;
            }

#line 1558
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1553
        }

#line 1510
        uint _S444 = step_2 + 1U;

#line 1510
        rd_1 = _S442;

#line 1510
        step_2 = _S444;

#line 1510
        pos_1 = pos_2;

#line 1510
    }

#line 1561
    return false;
}


#line 70
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 161
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_41)
{
    uint w_9 = kernelContext_41->params_0[int(0)];
    uint _S445 = pixel_5 / w_9;

#line 164
    uint _S446 = _S445 * 32U / kernelContext_41->params_0[int(1)];

#line 164
    uint _S447 = _S446 * 32U;

#line 164
    uint _S448 = pixel_5 % w_9;

#line 164
    uint _S449 = _S448 * 32U / w_9;

#line 164
    uint tile_0 = _S447 + _S449;
    return ((kernelContext_41->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1577
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1577
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1847
void restirGbuffer_0(uint pixel_6, float3 p_22, float3 n_12, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_42)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_42->params_0[int(6)] & 1U);
    *(kernelContext_42->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_42->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_42->restir_0+(co_1 + 8U)) = p_22.x;
    *(kernelContext_42->restir_0+(co_1 + 9U)) = p_22.y;
    *(kernelContext_42->restir_0+(co_1 + 10U)) = p_22.z;
    *(kernelContext_42->restir_0+(co_1 + 11U)) = n_12.x;
    *(kernelContext_42->restir_0+(co_1 + 12U)) = n_12.y;
    *(kernelContext_42->restir_0+(co_1 + 13U)) = n_12.z;
    *(kernelContext_42->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_42->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1600
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S450 = Rng_next_0(rng_3);

#line 1608
    float angle_0 = _S450 * 6.2831854820251465f;
    float _S451 = Rng_next_0(rng_3);

#line 1609
    float rad_1 = sqrt(_S451) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1611
    bool _S452;
    if((*dx_0) != int(0))
    {

#line 1612
        _S452 = true;

#line 1612
    }
    else
    {

#line 1612
        _S452 = (*dy_0) != int(0);

#line 1612
    }

#line 1612
    return _S452;
}


#line 1580
bool restirCompatible_0(uint ro_1, float3 p_23, float3 n_13, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_43)
{
    if((as_type<uint>((*(kernelContext_43->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1583
        return false;
    }
    if((dot(float3(*(kernelContext_43->restir_0+(ro_1 + 11U)), *(kernelContext_43->restir_0+(ro_1 + 12U)), *(kernelContext_43->restir_0+(ro_1 + 13U))), n_13)) < 0.89999997615814209f)
    {

#line 1586
        return false;
    }

#line 1587
    if((abs(*(kernelContext_43->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1588
        return false;
    }

#line 1589
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_43->restir_0+(ro_1 + 15U));

#line 1591
        bool _S453;

        if((as_type<uint>((*(kernelContext_43->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1593
            _S453 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1593
        }
        else
        {

#line 1593
            _S453 = false;

#line 1593
        }

#line 1592
        return _S453;
    }


    return (length(float3(*(kernelContext_43->restir_0+(ro_1 + 8U)), *(kernelContext_43->restir_0+(ro_1 + 9U)), *(kernelContext_43->restir_0+(ro_1 + 10U))) - p_23)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 259
float DAniso_0(float3 h_16, float ax_0, float ay_0)
{
    float hx_0 = h_16.x / ax_0;
    float hy_0 = h_16.y / ay_0;
    float _S454 = h_16.z;

#line 263
    float d_9 = hx_0 * hx_0 + hy_0 * hy_0 + _S454 * _S454;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_9 * d_9);
}


#line 246
float G1Aniso_0(float3 v_19, float ax_1, float ay_1)
{
    float _S455 = max(abs(v_19.z), 9.9999997473787516e-06f);
    float _S456 = v_19.x;

#line 249
    float _S457 = v_19.y;

#line 249
    return 2.0f * _S455 / (_S455 + sqrt(ax_1 * ax_1 * _S456 * _S456 + ay_1 * ay_1 * _S457 * _S457 + _S455 * _S455));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_10 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_10 * d_10);
}


#line 239
float G1_0(float cosT_1, float alpha_4)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 267
float3 schlick_0(float3 f0_0, float c_9)
{
    float m_0 = 1.0f - saturate(c_9);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 498
struct Surface_0
{
    float3 albedo_4;
    float metallic_3;
    float alpha_5;
    float alphaX_0;
    float alphaY_0;
    float transmission_1;
    float ior_3;
    float eta_3;
    float fSel_0;
    float fSelEval_0;
    float tComp_0;
    float coat_1;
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


#line 548
float3 multiscatterFactor_0(const Surface_0 thread* s_15, float cosO_3, KernelContext_0 thread* kernelContext_44)
{
    if(kernelContext_44->params_0[int(29)] == 0U)
    {

#line 551
        return float3(1.0f) ;
    }

#line 551
    float3 _S458 = s_15->albedo_4;

#line 551
    float _S459 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_15->alphaX_0 * s_15->alphaX_0 + s_15->alphaY_0 * s_15->alphaY_0)), kernelContext_44);

    return float3(1.0f)  + _S458 * float3((1.0f / max(_S459, 0.05000000074505806f) - 1.0f)) ;
}


#line 597
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_6)
{



    return (2.0f + 1.0f / alpha_6) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_6) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 523
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 607
Lobes_0 evalLobes_0(const Surface_0 thread* s_16, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_45)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S460 = max(dot(woL_0, hh_0), 0.0f);

#line 610
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 613
        core_0 = DAniso_0(hh_0, s_16->alphaX_0, s_16->alphaY_0) * G1Aniso_0(woL_0, s_16->alphaX_0, s_16->alphaY_0) * G1Aniso_0(wiL_0, s_16->alphaX_0, s_16->alphaY_0) / (4.0f * woL_0.z);

#line 613
    }
    else
    {

#line 614
        float _S461 = woL_0.z;

#line 614
        core_0 = D_0(hh_0.z, s_16->alpha_5) * G1_0(_S461, s_16->alpha_5) * G1_0(wiL_0.z, s_16->alpha_5) / (4.0f * _S461);

#line 613
    }

#line 613
    float t_6;

    if(transmissionCompiled_0)
    {

#line 615
        t_6 = s_16->transmission_1;

#line 615
    }
    else
    {

#line 615
        t_6 = 0.0f;

#line 615
    }

#line 615
    float3 _S462 = s_16->albedo_4;
    float3 fMetal_0 = schlick_0(s_16->albedo_4, _S460);

#line 616
    float _S463 = s_16->ior_3;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S460, s_16->ior_3)) ;

#line 617
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 618
        fDielTrans_0 = float3(fresnelDielectric_0(_S460, s_16->eta_3)) ;

#line 618
    }
    else
    {

#line 618
        fDielTrans_0 = fDielOpaque_0;

#line 618
    }

#line 618
    bool _S464;
    if(layeredBsdfCompiled_0)
    {

#line 619
        _S464 = (s_16->iridescence_0) > 0.0f;

#line 619
    }
    else
    {

#line 619
        _S464 = false;

#line 619
    }

#line 619
    float3 fMetal_1;

#line 619
    float3 fDielOpaque_1;

#line 619
    if(_S464)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S460, s_16->iridescenceIor_0, s_16->iridescenceThickness_0, _S463, s_16->metallic_3, _S462);
        float3 _S465 = float3(s_16->iridescence_0) ;
        float3 _S466 = mix(fDielOpaque_0, fIrid_0, _S465);
        float3 _S467 = mix(fDielTrans_0, fIrid_0, _S465);

#line 624
        fMetal_1 = mix(fMetal_0, fIrid_0, _S465);

#line 624
        fDielTrans_0 = _S467;

#line 624
        fDielOpaque_1 = _S466;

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
    thread Lobes_0 l_2;

#line 626
    float _S468 = s_16->metallic_3;
    float3 _S469 = float3(s_16->metallic_3)  * fMetal_1;

#line 627
    float _S470 = woL_0.z;

#line 627
    float3 _S471 = multiscatterFactor_0(s_16, _S470, kernelContext_45);
    float _S472 = 1.0f - _S468;

#line 628
    float _S473 = 1.0f - t_6;

#line 627
    (&l_2)->specular_1 = _S469 * _S471 * float3(core_0)  + float3(_S472)  * (float3(t_6)  * fDielTrans_0 * float3(s_16->tComp_0)  + float3(_S473)  * fDielOpaque_1) * float3(core_0) ;

    float _S474 = wiL_0.z;

#line 629
    (&l_2)->diffuse_0 = float3((_S472 * _S473 * (1.0f - s_16->fSelEval_0)))  * _S462 * float3((_S474 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 631
        _S464 = (s_16->sheenP_0) > 0.0f;

#line 631
    }
    else
    {

#line 631
        _S464 = false;

#line 631
    }

#line 631
    if(_S464)
    {

#line 631
        float3 _S475 = float3((1.0f - s_16->sheenP_0)) ;

        (&l_2)->specular_1 = _S475 * (&l_2)->specular_1 + s_16->sheenColor_0 * float3(sheenCore_0(_S470, _S474, hh_0.z, s_16->sheenAlpha_0)) ;
        (&l_2)->diffuse_0 = (&l_2)->diffuse_0 * _S475;

#line 631
    }

#line 636
    if(layeredBsdfCompiled_0)
    {

#line 636
        _S464 = (s_16->coat_1) > 0.0f;

#line 636
    }
    else
    {

#line 636
        _S464 = false;

#line 636
    }

#line 636
    if(_S464)
    {

#line 636
        float3 _S476 = float3((1.0f - s_16->coatAtten_0)) ;



        (&l_2)->specular_1 = _S476 * (&l_2)->specular_1 + float3((s_16->coat_1 * fresnelDielectric_0(_S460, 1.5f) * (D_0(hh_0.z, s_16->coatAlpha_0) * G1_0(_S470, s_16->coatAlpha_0) * G1_0(_S474, s_16->coatAlpha_0) / (4.0f * _S470)))) ;
        (&l_2)->diffuse_0 = (&l_2)->diffuse_0 * _S476;

#line 636
    }

#line 643
    return l_2;
}


#line 679
float3 evalReflective_0(const Surface_0 thread* s_17, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_46)
{

#line 679
    Lobes_0 _S477 = evalLobes_0(s_17, woL_1, wiL_1, kernelContext_46);


    return _S477.specular_1 + _S477.diffuse_0;
}


#line 1866
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_24, float3 n_14, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_47)
{
    uint w_10 = kernelContext_47->params_0[int(0)];
    uint _S478 = kernelContext_47->params_0[int(6)] & 1U;
    float _S479 = float(max(kernelContext_47->params_0[int(38)], 1U));



    float3 _S480 = float3(0.0f) ;

#line 1874
    bool hasHistory_0;



    if(kernelContext_47->params_0[int(6)] > 0U)
    {

#line 1878
        hasHistory_0 = true;

#line 1878
    }
    else
    {

#line 1878
        hasHistory_0 = kernelContext_47->params_0[int(99)] != 0U;

#line 1878
    }

#line 1878
    uint k_2;

#line 1878
    float pSel_1;

#line 1878
    float mTotal_0;

#line 1878
    float wsum_0;

#line 1878
    float3 cSel_0;

#line 1878
    float3 xSel_0;

#line 1878
    float3 nSel_0;

#line 1878
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1879
        bool crossFrame_0;

        if(kernelContext_47->params_0[int(6)] == 0U)
        {

#line 1881
            crossFrame_0 = kernelContext_47->params_0[int(99)] != 0U;

#line 1881
        }
        else
        {

#line 1881
            crossFrame_0 = false;

#line 1881
        }
        uint _S481 = pixel_7 % w_10;

#line 1882
        int nx_4 = int(_S481);
        uint _S482 = pixel_7 / w_10;

#line 1883
        int ny_2 = int(_S482);

#line 1883
        uint _S483;

        if(crossFrame_0)
        {

#line 1885
            _S483 = 0U;

#line 1885
        }
        else
        {

#line 1885
            _S483 = kernelContext_47->params_0[int(85)];

#line 1885
        }
        int _S484 = int(kernelContext_47->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_47->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_47->params_0[int(43)] * 1759714724U)));

#line 1889
        pSel_1 = 0.0f;

#line 1889
        cSel_0 = _S480;

#line 1889
        xSel_0 = _S480;

#line 1889
        nSel_0 = _S480;

#line 1889
        lSel_0 = _S480;

#line 1889
        k_2 = 0U;

#line 1889
        mTotal_0 = 0.0f;

#line 1889
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1890
            if(k_2 < (1U + _S483))
            {
            }
            else
            {

#line 1890
                break;
            }

#line 1890
            bool _S485;

#line 1890
            bool _S486;

#line 1890
            int ny_3;

#line 1890
            int nx_5;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1896
                thread int dy_1;
                bool _S487 = sampleDiskOffset_0(_S484, &nrng_0, &dx_1, &dy_1);

#line 1897
                if(!_S487)
                {

#line 1898
                    k_2 = k_2 + 1U;

#line 1890
                    continue;
                }

#line 1899
                int nx_6 = nx_4 + dx_1;
                int ny_4 = ny_2 + dy_1;
                if(nx_6 < int(0))
                {

#line 1901
                    hasHistory_0 = true;

#line 1901
                }
                else
                {

#line 1901
                    hasHistory_0 = ny_4 < int(0);

#line 1901
                }

#line 1901
                if(hasHistory_0)
                {

#line 1901
                    _S485 = true;

#line 1901
                }
                else
                {

#line 1901
                    _S485 = nx_6 >= int(w_10);

#line 1901
                }

#line 1901
                if(_S485)
                {

#line 1901
                    _S486 = true;

#line 1901
                }
                else
                {

#line 1901
                    _S486 = ny_4 >= int(kernelContext_47->params_0[int(1)]);

#line 1901
                }

#line 1901
                if(_S486)
                {

#line 1902
                    k_2 = k_2 + 1U;

#line 1890
                    continue;
                }

#line 1890
                ny_3 = ny_4;

#line 1890
                nx_5 = nx_6;



            }
            else
            {

#line 1894
                ny_3 = ny_2;

#line 1894
                nx_5 = nx_4;

#line 1894
            }

#line 1904
            uint ro_2 = restirBase_0(uint(ny_3) * w_10 + uint(nx_5), _S478 ^ 1U);

#line 1904
            float _S488 = surf_0->alpha_5;
            if(crossFrame_0)
            {

#line 1905
                hasHistory_0 = k_2 == 0U;

#line 1905
            }
            else
            {

#line 1905
                hasHistory_0 = false;

#line 1905
            }

#line 1905
            bool _S489 = restirCompatible_0(ro_2, p_24, n_14, pHitT_2, _S488, objMat_2, hasHistory_0, kernelContext_47);

#line 1905
            if(!_S489)
            {

#line 1906
                k_2 = k_2 + 1U;

#line 1890
                continue;
            }

#line 1907
            float _S490 = min(*(kernelContext_47->restir_0+(ro_2 + 26U)), _S479);
            if(_S490 <= 0.0f)
            {

#line 1909
                k_2 = k_2 + 1U;

#line 1890
                continue;
            }

#line 1910
            float mTotal_1 = mTotal_0 + _S490;
            if((as_type<uint>((*(kernelContext_47->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1911
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1890
                continue;
            }

#line 1913
            float3 pq_0 = float3(*(kernelContext_47->restir_0+(ro_2 + 8U)), *(kernelContext_47->restir_0+(ro_2 + 9U)), *(kernelContext_47->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_47->restir_0+(ro_2 + 16U)), *(kernelContext_47->restir_0+(ro_2 + 17U)), *(kernelContext_47->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_47->restir_0+(ro_2 + 19U)), *(kernelContext_47->restir_0+(ro_2 + 20U)), *(kernelContext_47->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_47->restir_0+(ro_2 + 22U)), *(kernelContext_47->restir_0+(ro_2 + 23U)), *(kernelContext_47->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_24;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_14, wi_1);
            float cosR_0 = abs(dot(n2_2, wi_1));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1924
                _S485 = true;

#line 1924
            }
            else
            {

#line 1924
                _S485 = dR_0 < 0.0010000000474974513f;

#line 1924
            }

#line 1924
            if(_S485)
            {

#line 1924
                _S486 = true;

#line 1924
            }
            else
            {

#line 1924
                _S486 = dQ_0 < 0.0010000000474974513f;

#line 1924
            }

#line 1924
            bool _S491;

#line 1924
            if(_S486)
            {

#line 1924
                _S491 = true;

#line 1924
            }
            else
            {

#line 1924
                _S491 = cosR_0 < 0.05000000074505806f;

#line 1924
            }

#line 1924
            bool _S492;

#line 1924
            if(_S491)
            {

#line 1924
                _S492 = true;

#line 1924
            }
            else
            {

#line 1924
                _S492 = cosQ_0 < 0.05000000074505806f;

#line 1924
            }

#line 1924
            if(_S492)
            {

#line 1924
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1890
                continue;
            }

#line 1926
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1926
            bool _S493;
            if(jac_0 > 5.0f)
            {

#line 1927
                _S493 = true;

#line 1927
            }
            else
            {

#line 1927
                _S493 = jac_0 < 0.20000000298023224f;

#line 1927
            }

#line 1927
            if(_S493)
            {

#line 1927
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1890
                continue;
            }

#line 1890
            float3 _S494 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_2), kernelContext_47);

#line 1929
            float3 c_10 = _S494 * l2_1;
            float phat_0 = lum_0(c_10);

#line 1930
            bool _S495;
            if(phat_0 <= 0.0f)
            {

#line 1931
                _S495 = true;

#line 1931
            }
            else
            {

#line 1931
                _S495 = !isfinite(phat_0);

#line 1931
            }

#line 1931
            bool _S496;

#line 1931
            if(_S495)
            {

#line 1931
                _S496 = true;

#line 1931
            }
            else
            {

#line 1931
                bool _S497 = occluded_0(p_24, wi_1, dR_0 * 0.99900001287460327f, kernelContext_47);

#line 1931
                _S496 = _S497;

#line 1931
            }

#line 1931
            if(_S496)
            {

#line 1931
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1890
                continue;
            }

#line 1933
            float wgt_0 = phat_0 * *(kernelContext_47->restir_0+(ro_2 + 25U)) * _S490 * jac_0;

#line 1933
            bool _S498;
            if(!isfinite(wgt_0))
            {

#line 1934
                _S498 = true;

#line 1934
            }
            else
            {

#line 1934
                _S498 = wgt_0 <= 0.0f;

#line 1934
            }

#line 1934
            if(_S498)
            {

#line 1934
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1890
                continue;
            }

#line 1936
            float wsum_1 = wsum_0 + wgt_0;
            float _S499 = Rng_next_0(rng_4);

#line 1937
            float pSel_2;

#line 1937
            float3 cSel_1;

#line 1937
            float3 xSel_1;

#line 1937
            float3 nSel_1;

#line 1937
            float3 lSel_1;

#line 1937
            if((_S499 * wsum_1) < wgt_0)
            {

#line 1937
                pSel_2 = phat_0;

#line 1937
                cSel_1 = c_10;

#line 1937
                xSel_1 = x2_0;

#line 1937
                nSel_1 = n2_2;

#line 1937
                lSel_1 = l2_1;

#line 1937
            }
            else
            {

#line 1937
                pSel_2 = pSel_1;

#line 1937
                cSel_1 = cSel_0;

#line 1937
                xSel_1 = xSel_0;

#line 1937
                nSel_1 = nSel_0;

#line 1937
                lSel_1 = lSel_0;

#line 1937
            }

#line 1937
            pSel_1 = pSel_2;

#line 1937
            cSel_0 = cSel_1;

#line 1937
            xSel_0 = xSel_1;

#line 1937
            nSel_0 = nSel_1;

#line 1937
            lSel_0 = lSel_1;

#line 1937
            mTotal_0 = mTotal_1;

#line 1937
            wsum_0 = wsum_1;

#line 1890
            k_2 = k_2 + 1U;

#line 1890
        }

#line 1879
    }
    else
    {

#line 1879
        pSel_1 = 0.0f;

#line 1879
        cSel_0 = _S480;

#line 1879
        xSel_0 = _S480;

#line 1879
        nSel_0 = _S480;

#line 1879
        lSel_0 = _S480;

#line 1879
        wsum_0 = 0.0f;

#line 1879
        mTotal_0 = 0.0f;

#line 1879
    }

#line 1947
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_47->restir_0+so_0) = wsum_0;
    *(kernelContext_47->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_47->restir_0+(so_0 + 2U)) = pSel_1;

#line 1950
    k_2 = 0U;
    for(;;)
    {

#line 1951
        if(k_2 < 3U)
        {
        }
        else
        {

#line 1951
            break;
        }
        *(kernelContext_47->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_47->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_47->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_47->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1951
        k_2 = k_2 + 1U;

#line 1951
    }

#line 1958
    *(kernelContext_47->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 99 "shaders/include/guiding.slang"
bool guideLookup_0(uint device* grid_1, uint readHalf_0, float3 p_25, float invCellSize_1, uint thread* cellBase_1, float thread* totalW_0)
{

    thread uint tag_2;
    uint cell_1 = guideCellHash_0(int3(floor(p_25 * float3(invCellSize_1) )), &tag_2);
    *cellBase_1 = readHalf_0 * 1245184U + cell_1 * 76U;
    *totalW_0 = 0.0f;
    if((*(grid_1+(*cellBase_1 + 73U))) != tag_2)
    {

#line 107
        return false;
    }

#line 108
    float _S500 = (as_type<float>((*(grid_1+(*cellBase_1 + 72U)))));

#line 108
    *totalW_0 = _S500;
    return _S500 > 0.0f;
}


#line 648 "shaders/include/pt_core.slang"
float3 evalTransmissive_0(const Surface_0 thread* s_18, float3 woL_3, float3 wiL_2)
{

#line 648
    bool _S501;

    if(!transmissionCompiled_0)
    {

#line 650
        _S501 = true;

#line 650
    }
    else
    {

#line 650
        _S501 = (s_18->transmission_1) <= 0.0f;

#line 650
    }

#line 650
    if(_S501)
    {

#line 650
        _S501 = true;

#line 650
    }
    else
    {

#line 650
        _S501 = (s_18->metallic_3) >= 1.0f;

#line 650
    }

#line 650
    if(_S501)
    {

#line 650
        _S501 = true;

#line 650
    }
    else
    {

#line 650
        _S501 = (s_18->alpha_5) < 0.0020000000949949026f;

#line 650
    }

#line 650
    if(_S501)
    {

#line 650
        _S501 = true;

#line 650
    }
    else
    {

#line 650
        _S501 = (wiL_2.z) >= 0.0f;

#line 650
    }

#line 650
    if(_S501)
    {

#line 651
        return float3(0.0f) ;
    }

#line 651
    float _S502 = s_18->eta_3;
    if((abs(s_18->eta_3 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 653
        return float3(0.0f) ;
    }

#line 654
    float3 ht_0 = - (woL_3 + float3(_S502)  * wiL_2);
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
        _S501 = true;

#line 663
    }
    else
    {

#line 663
        _S501 = lh_0 >= 0.0f;

#line 663
    }

#line 663
    if(_S501)
    {

#line 664
        return float3(0.0f) ;
    }

#line 665
    float denom_0 = vh_0 + _S502 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 668
        return float3(0.0f) ;
    }

#line 669
    float F_0 = fresnelDielectric_0(vh_0, _S502);

#line 669
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 671
        dg_1 = DAniso_0(ht_2, s_18->alphaX_0, s_18->alphaY_0) * G1Aniso_0(woL_3, s_18->alphaX_0, s_18->alphaY_0) * G1Aniso_0(wiL_2, s_18->alphaX_0, s_18->alphaY_0);

#line 671
    }
    else
    {

#line 671
        dg_1 = D_0(ht_2.z, s_18->alpha_5) * G1_0(woL_3.z, s_18->alpha_5) * G1_0(abs(wiL_2.z), s_18->alpha_5);

#line 671
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S503 = (1.0f - s_18->metallic_3) * s_18->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 675
        dg_1 = (1.0f - s_18->sheenP_0) * (1.0f - s_18->coatAtten_0);

#line 675
    }
    else
    {

#line 675
        dg_1 = 1.0f;

#line 675
    }
    return s_18->albedo_4 * float3((_S503 * dg_1 * s_18->tComp_0 * btdfCos_0)) ;
}


#line 741
float reflectivePdf_0(const Surface_0 thread* s_19, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S504 = max(dot(woL_4, hh_1), 0.0f);

#line 744
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 746
        spec_0 = G1Aniso_0(woL_4, s_19->alphaX_0, s_19->alphaY_0) * DAniso_0(hh_1, s_19->alphaX_0, s_19->alphaY_0) / (4.0f * woL_4.z);

#line 746
    }
    else
    {

#line 747
        float _S505 = woL_4.z;

#line 747
        spec_0 = G1_0(_S505, s_19->alpha_5) * D_0(hh_1.z, s_19->alpha_5) / (4.0f * _S505);

#line 746
    }

#line 746
    float t_7;

    if(transmissionCompiled_0)
    {

#line 748
        t_7 = s_19->transmission_1;

#line 748
    }
    else
    {

#line 748
        t_7 = 0.0f;

#line 748
    }

#line 748
    float _S506 = s_19->metallic_3;
    float _S507 = 1.0f - s_19->metallic_3;

#line 749
    float q_6;

#line 749
    if(transmissionCompiled_0)
    {

#line 749
        q_6 = fresnelDielectric_0(_S504, s_19->eta_3);

#line 749
    }
    else
    {

#line 749
        q_6 = 0.0f;

#line 749
    }

#line 749
    float _S508 = 1.0f - t_7;
    float _S509 = wiL_3.z;
    float q_7 = (_S506 + _S507 * (t_7 * q_6 + _S508 * s_19->fSel_0)) * spec_0 + _S507 * _S508 * (1.0f - s_19->fSel_0) * _S509 / 3.1415927410125732f;

#line 751
    bool _S510;
    if(layeredBsdfCompiled_0)
    {

#line 752
        _S510 = (s_19->sheenP_0) > 0.0f;

#line 752
    }
    else
    {

#line 752
        _S510 = false;

#line 752
    }

#line 752
    if(_S510)
    {

#line 752
        q_6 = (1.0f - s_19->sheenP_0) * q_7 + s_19->sheenP_0 * _S509 / 3.1415927410125732f;

#line 752
    }
    else
    {

#line 752
        q_6 = q_7;

#line 752
    }

    if(layeredBsdfCompiled_0)
    {

#line 754
        _S510 = (s_19->coat_1) > 0.0f;

#line 754
    }
    else
    {

#line 754
        _S510 = false;

#line 754
    }

#line 754
    if(_S510)
    {
        float _S511 = woL_4.z;

#line 756
        q_6 = (1.0f - s_19->coatP_0) * q_6 + s_19->coatP_0 * (G1_0(_S511, s_19->coatAlpha_0) * D_0(hh_1.z, s_19->coatAlpha_0) / (4.0f * _S511));

#line 754
    }

#line 759
    return q_6;
}


#line 113 "shaders/include/guiding.slang"
float guidePdf_0(uint device* grid_2, uint cellBase_2, float totalW_1, float3 wi_2)
{


    return (as_type<float>((*(grid_2+(cellBase_2 + guideDirBin_0(wi_2)))))) / max(totalW_1, 9.999999960041972e-13f) * 5.0929579734802246f;
}


#line 706 "shaders/include/pt_core.slang"
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_11, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_48)
{
    if(depth_5 > 0U)
    {

#line 708
        float3 _S512 = clampIndirect_0(depth_5, c_11, kernelContext_48);


        this_3->total_0 = this_3->total_0 + _S512;
        if(lightingCompiled_0)
        {

#line 713
            Parts_file_0(this_3, depth_5, cls_3, _S512);

#line 712
        }

#line 708
    }
    else
    {

#line 717
        this_3->total_0 = this_3->total_0 + c_11;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 718
        }

#line 708
    }

#line 724
    return;
}


#line 385
void addSlot_0(uint pixel_8, uint slot_0, float3 u_8, float3 s_20, float3 wi_3, float lit_0, float r_8, KernelContext_0 thread* kernelContext_49)
{

#line 385
    bool _S513;

    if(any(isnan(u_8)))
    {

#line 387
        _S513 = true;

#line 387
    }
    else
    {

#line 387
        _S513 = any(isinf(u_8));

#line 387
    }

#line 387
    if(_S513)
    {

#line 387
        _S513 = true;

#line 387
    }
    else
    {

#line 387
        _S513 = any(isnan(s_20));

#line 387
    }

#line 387
    if(_S513)
    {

#line 387
        _S513 = true;

#line 387
    }
    else
    {

#line 387
        _S513 = any(isinf(s_20));

#line 387
    }

#line 387
    if(_S513)
    {

#line 388
        return;
    }

#line 389
    uint o_7 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_11 = lum_0(u_8);
    float wd_0 = w_11 + lum_0(s_20);
    float device* _S514 = kernelContext_49->lighting_0+o_7;

#line 392
    *_S514 = *_S514 + u_8.x;
    float device* _S515 = kernelContext_49->lighting_0+(o_7 + 1U);

#line 393
    *_S515 = *_S515 + u_8.y;
    float device* _S516 = kernelContext_49->lighting_0+(o_7 + 2U);

#line 394
    *_S516 = *_S516 + u_8.z;
    float device* _S517 = kernelContext_49->lighting_0+(o_7 + 3U);

#line 395
    *_S517 = *_S517 + w_11;
    float device* _S518 = kernelContext_49->lighting_0+(o_7 + 4U);

#line 396
    *_S518 = *_S518 + w_11 * r_8;
    float device* _S519 = kernelContext_49->lighting_0+(o_7 + 5U);

#line 397
    *_S519 = *_S519 + s_20.x;
    float device* _S520 = kernelContext_49->lighting_0+(o_7 + 6U);

#line 398
    *_S520 = *_S520 + s_20.y;
    float device* _S521 = kernelContext_49->lighting_0+(o_7 + 7U);

#line 399
    *_S521 = *_S521 + s_20.z;
    float device* _S522 = kernelContext_49->lighting_0+(o_7 + 8U);

#line 400
    *_S522 = *_S522 + wd_0 * wi_3.x;
    float device* _S523 = kernelContext_49->lighting_0+(o_7 + 9U);

#line 401
    *_S523 = *_S523 + wd_0 * wi_3.y;
    float device* _S524 = kernelContext_49->lighting_0+(o_7 + 10U);

#line 402
    *_S524 = *_S524 + wd_0 * wi_3.z;
    float device* _S525 = kernelContext_49->lighting_0+(o_7 + 11U);

#line 403
    *_S525 = *_S525 + wd_0 * lit_0;
    return;
}


#line 1618
bool restirLight_0(uint e_1, uint recv_0, float3 x_13, float3 p_26, float3 n_15, float3 thread* wi_4, float thread* dist_1, float thread* cosi_1, float3 thread* g_2, float thread* plsa_0, KernelContext_0 thread* kernelContext_50)
{
    uint o_8 = e_1 * 16U;
    float3 a_9 = float3(kernelContext_50->emitters_0[o_8], kernelContext_50->emitters_0[o_8 + 1U], kernelContext_50->emitters_0[o_8 + 2U]);
    float3 b_5 = float3(kernelContext_50->emitters_0[o_8 + 3U], kernelContext_50->emitters_0[o_8 + 4U], kernelContext_50->emitters_0[o_8 + 5U]);
    float3 c_12 = float3(kernelContext_50->emitters_0[o_8 + 6U], kernelContext_50->emitters_0[o_8 + 7U], kernelContext_50->emitters_0[o_8 + 8U]);
    float3 toL_0 = x_13 - p_26;
    float d2_0 = dot(toL_0, toL_0);
    float _S526 = sqrt(d2_0);

#line 1626
    *dist_1 = _S526;
    float3 _S527 = toL_0 / float3(max(_S526, 9.99999997475242708e-07f)) ;

#line 1627
    *wi_4 = _S527;
    float cosl_0 = abs(dot(normalize(cross(b_5 - a_9, c_12 - a_9)), _S527));
    *cosi_1 = dot(n_15, _S527);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_50->emitters_0[o_8 + 15U]);
    *g_2 = float3(kernelContext_50->emitters_0[o_8 + 9U], kernelContext_50->emitters_0[o_8 + 10U], kernelContext_50->emitters_0[o_8 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_50->emitters_0[o_8 + 13U] * d2_0 / (max(kernelContext_50->emitters_0[o_8 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1634
    bool _S528;

    if((*cosi_1) > 0.0f)
    {

#line 1636
        _S528 = cosl_0 > 9.9999997473787516e-06f;

#line 1636
    }
    else
    {

#line 1636
        _S528 = false;

#line 1636
    }

#line 1636
    if(_S528)
    {

#line 1636
        _S528 = sp_0 > 0.0f;

#line 1636
    }
    else
    {

#line 1636
        _S528 = false;

#line 1636
    }

#line 1636
    if(_S528)
    {

#line 1636
        _S528 = d2_0 > 9.999999960041972e-13f;

#line 1636
    }
    else
    {

#line 1636
        _S528 = false;

#line 1636
    }

#line 1636
    if(_S528)
    {

#line 1636
        _S528 = ((as_type<uint>((kernelContext_50->emitters_0[o_8 + 14U]))) & recv_0) != 0U;

#line 1636
    }
    else
    {

#line 1636
        _S528 = false;

#line 1636
    }

#line 1636
    return _S528;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1640
    float _S529 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S530 = plsa_1 * plsa_1;

#line 1643
    return _S530 / max(_S530 + _S529 * _S529, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_2;
    float3 x_14;
    float W_0;
    bool occ_0;
};


#line 1660
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_27, float3 n_16, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_51)
{

#line 1660
    uint selE_0;

#line 1660
    float q_8;

#line 1660
    float phat_1;

#line 1660
    float selPhat_0;

#line 1660
    float3 selX_0;

#line 1660
    bool hasHistory_1;

    uint w_12 = kernelContext_51->params_0[int(0)];
    uint cur_0 = kernelContext_51->params_0[int(6)] & 1U;
    uint _S531 = kernelContext_51->params_0[int(23)];
    float _S532 = float(max(kernelContext_51->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_51->params_0[int(37)], 1U));



    float3 _S533 = float3(0.0f) ;

#line 1670
    uint selE_1 = 0U;

#line 1670
    float selPhat_1 = 0.0f;

#line 1670
    float3 selX_1 = _S533;

#line 1670
    uint k_3 = 0U;

#line 1670
    float mTotal_2 = 0.0f;

#line 1670
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1672
        if(k_3 < (max(kernelContext_51->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1672
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_51->emitCdf_0, 0U, _S531, ue_0);
        uint o_9 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_15 = float3(kernelContext_51->emitters_0[o_9], kernelContext_51->emitters_0[o_9 + 1U], kernelContext_51->emitters_0[o_9 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_51->emitters_0[o_9 + 3U], kernelContext_51->emitters_0[o_9 + 4U], kernelContext_51->emitters_0[o_9 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_51->emitters_0[o_9 + 6U], kernelContext_51->emitters_0[o_9 + 7U], kernelContext_51->emitters_0[o_9 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_51->emitters_0[o_9 + 12U];
        if(area_0 > 0.0f)
        {

#line 1685
            q_8 = kernelContext_51->emitters_0[o_9 + 13U] / area_0;

#line 1685
        }
        else
        {

#line 1685
            q_8 = 0.0f;

#line 1685
        }
        thread float3 wi_5;

#line 1686
        thread float3 g_3;
        thread float dist_2;

#line 1687
        thread float cosi_2;

#line 1687
        thread float plsa_2;

        if(q_8 > 0.0f)
        {

#line 1689
            bool _S534 = restirLight_0(lo_0, recv_1, x_15, p_27, n_16, &wi_5, &dist_2, &cosi_2, &g_3, &plsa_2, kernelContext_51);

#line 1689
            hasHistory_1 = _S534;

#line 1689
        }
        else
        {

#line 1689
            hasHistory_1 = false;

#line 1689
        }

#line 1689
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_5, T_1), dot(wi_5, B_1), cosi_2);

#line 1691
            float3 _S535 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_51);
            float _S536 = lum_0(_S535 * g_3);

#line 1692
            float _S537 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1692
            phat_1 = _S536 * _S537;

#line 1689
        }
        else
        {

#line 1689
            phat_1 = 0.0f;

#line 1689
        }

#line 1694
        float wgt_1 = phat_1 / max(q_8, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S538 = Rng_next_0(rng_5);

#line 1699
            if((_S538 * wsum_3) < wgt_1)
            {

#line 1699
                selE_0 = lo_0 + 1U;

#line 1699
                selPhat_0 = phat_1;

#line 1699
                selX_0 = x_15;

#line 1699
            }
            else
            {

#line 1699
                selE_0 = selE_1;

#line 1699
                selPhat_0 = selPhat_1;

#line 1699
                selX_0 = selX_1;

#line 1699
            }

#line 1699
            selE_1 = selE_0;

#line 1699
            selPhat_1 = selPhat_0;

#line 1699
            selX_1 = selX_0;

#line 1699
            wsum_2 = wsum_3;

#line 1696
        }

#line 1672
        k_3 = k_3 + 1U;

#line 1672
        mTotal_2 = mTotal_3;

#line 1672
    }

#line 1708
    if(kernelContext_51->params_0[int(6)] > 0U)
    {

#line 1708
        hasHistory_1 = true;

#line 1708
    }
    else
    {

#line 1708
        hasHistory_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1708
    }

#line 1708
    uint k_4;

#line 1708
    bool crossFrame_1;

#line 1708
    bool _S539;

#line 1708
    bool _S540;

#line 1708
    bool _S541;

#line 1708
    int ny_5;

#line 1708
    int nx_7;
    if(hasHistory_1)
    {
        if(kernelContext_51->params_0[int(6)] == 0U)
        {

#line 1711
            crossFrame_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1711
        }
        else
        {

#line 1711
            crossFrame_1 = false;

#line 1711
        }
        uint _S542 = pixel_9 % w_12;

#line 1712
        int nx_8 = int(_S542);
        uint _S543 = pixel_9 / w_12;

#line 1713
        int ny_6 = int(_S543);



        if(crossFrame_1)
        {

#line 1717
            k_3 = 0U;

#line 1717
        }
        else
        {

#line 1717
            k_3 = kernelContext_51->params_0[int(85)];

#line 1717
        }
        int _S544 = int(kernelContext_51->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_51->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_51->params_0[int(43)] * 1759714724U)));

#line 1722
        k_4 = 0U;
        for(;;)
        {

#line 1723
            if(k_4 < (1U + k_3))
            {
            }
            else
            {

#line 1723
                break;
            }


            if(k_4 > 0U)
            {
                thread int dx_2;

#line 1729
                thread int dy_2;
                bool _S545 = sampleDiskOffset_0(_S544, &nrng_1, &dx_2, &dy_2);

#line 1730
                if(!_S545)
                {

#line 1731
                    k_4 = k_4 + 1U;

#line 1723
                    continue;
                }

#line 1732
                int nx_9 = nx_8 + dx_2;
                int ny_7 = ny_6 + dy_2;
                if(nx_9 < int(0))
                {

#line 1734
                    _S539 = true;

#line 1734
                }
                else
                {

#line 1734
                    _S539 = ny_7 < int(0);

#line 1734
                }

#line 1734
                if(_S539)
                {

#line 1734
                    _S540 = true;

#line 1734
                }
                else
                {

#line 1734
                    _S540 = nx_9 >= int(w_12);

#line 1734
                }

#line 1734
                if(_S540)
                {

#line 1734
                    _S541 = true;

#line 1734
                }
                else
                {

#line 1734
                    _S541 = ny_7 >= int(kernelContext_51->params_0[int(1)]);

#line 1734
                }

#line 1734
                if(_S541)
                {

#line 1735
                    k_4 = k_4 + 1U;

#line 1723
                    continue;
                }

#line 1723
                ny_5 = ny_7;

#line 1723
                nx_7 = nx_9;



            }
            else
            {

#line 1727
                ny_5 = ny_6;

#line 1727
                nx_7 = nx_8;

#line 1727
            }

#line 1737
            uint ro_3 = restirBase_0(uint(ny_5) * w_12 + uint(nx_7), cur_0 ^ 1U);

#line 1737
            float _S546 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1738
                _S539 = k_4 == 0U;

#line 1738
            }
            else
            {

#line 1738
                _S539 = false;

#line 1738
            }

#line 1738
            bool _S547 = restirCompatible_0(ro_3, p_27, n_16, pHitT_3, _S546, objMat_3, _S539, kernelContext_51);

#line 1738
            if(!_S547)
            {

#line 1739
                k_4 = k_4 + 1U;

#line 1723
                continue;
            }

#line 1740
            float _S548 = min(*(kernelContext_51->restir_0+(ro_3 + 5U)), _S532);
            if(_S548 <= 0.0f)
            {

#line 1742
                k_4 = k_4 + 1U;

#line 1723
                continue;
            }

#line 1743
            uint ei_0 = (as_type<uint>((*(kernelContext_51->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S548;
            if(ei_0 == 0U)
            {

#line 1745
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1723
                continue;
            }

#line 1747
            float3 xc_0 = float3(*(kernelContext_51->restir_0+(ro_3 + 1U)), *(kernelContext_51->restir_0+(ro_3 + 2U)), *(kernelContext_51->restir_0+(ro_3 + 3U)));
            thread float3 wi_6;

#line 1748
            thread float3 g_4;
            thread float dist_3;

#line 1749
            thread float cosi_3;

#line 1749
            thread float plsa_3;

#line 1749
            bool _S549 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_27, n_16, &wi_6, &dist_3, &cosi_3, &g_4, &plsa_3, kernelContext_51);

            if(_S549)
            {
                float3 wiL_6 = float3(dot(wi_6, T_1), dot(wi_6, B_1), cosi_3);

#line 1753
                float3 _S550 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_51);
                float _S551 = lum_0(_S550 * g_4);

#line 1754
                float _S552 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1754
                q_8 = _S551 * _S552;

#line 1751
            }
            else
            {

#line 1751
                q_8 = 0.0f;

#line 1751
            }

#line 1756
            float wgt_2 = q_8 * *(kernelContext_51->restir_0+(ro_3 + 4U)) * _S548;
            if(wgt_2 > 0.0f)
            {

#line 1757
                _S540 = isfinite(wgt_2);

#line 1757
            }
            else
            {

#line 1757
                _S540 = false;

#line 1757
            }

#line 1757
            if(_S540)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S553 = Rng_next_0(rng_5);

#line 1760
                if((_S553 * wsum_4) < wgt_2)
                {

#line 1760
                    selE_0 = ei_0;

#line 1760
                    phat_1 = q_8;

#line 1760
                    selX_0 = xc_0;

#line 1760
                }
                else
                {

#line 1760
                    selE_0 = selE_1;

#line 1760
                    phat_1 = selPhat_1;

#line 1760
                    selX_0 = selX_1;

#line 1760
                }

#line 1760
                selPhat_0 = wsum_4;

#line 1757
            }
            else
            {

#line 1757
                selE_0 = selE_1;

#line 1757
                phat_1 = selPhat_1;

#line 1757
                selX_0 = selX_1;

#line 1757
                selPhat_0 = wsum_2;

#line 1757
            }

#line 1757
            selE_1 = selE_0;

#line 1757
            selPhat_1 = phat_1;

#line 1757
            selX_1 = selX_0;

#line 1757
            mTotal_2 = mTotal_4;

#line 1757
            wsum_2 = selPhat_0;

#line 1723
            k_4 = k_4 + 1U;

#line 1723
        }

#line 1709
    }

#line 1769
    thread RestirPick_0 r_9;
    if(selE_1 != 0U)
    {

#line 1770
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1770
    }
    else
    {

#line 1770
        crossFrame_1 = false;

#line 1770
    }

#line 1770
    (&r_9)->valid_0 = crossFrame_1;
    (&r_9)->e_2 = selE_1;
    (&r_9)->x_14 = selX_1;
    (&r_9)->W_0 = 0.0f;
    (&r_9)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S554 = selE_1 - 1U;

#line 1777
        thread float3 wi_7;

#line 1777
        thread float3 g_5;
        thread float dist_4;

#line 1778
        thread float cosi_4;

#line 1778
        thread float plsa_4;

#line 1778
        bool _S555 = restirLight_0(_S554, recv_1, selX_1, p_27, n_16, &wi_7, &dist_4, &cosi_4, &g_5, &plsa_4, kernelContext_51);

#line 1778
        bool _S556 = occluded_0(p_27, wi_7, dist_4 * 0.99900001287460327f, kernelContext_51);

        (&r_9)->occ_0 = _S556;
        if(!_S556)
        {

#line 1787
            if(hasHistory_1)
            {
                if(kernelContext_51->params_0[int(6)] == 0U)
                {

#line 1789
                    crossFrame_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1789
                }
                else
                {

#line 1789
                    crossFrame_1 = false;

#line 1789
                }
                uint _S557 = pixel_9 % w_12;

#line 1790
                int nx_10 = int(_S557);
                uint _S558 = pixel_9 / w_12;

#line 1791
                int ny_8 = int(_S558);
                if(crossFrame_1)
                {

#line 1792
                    k_3 = 0U;

#line 1792
                }
                else
                {

#line 1792
                    k_3 = kernelContext_51->params_0[int(85)];

#line 1792
                }
                int _S559 = int(kernelContext_51->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_51->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_51->params_0[int(43)] * 1759714724U)));

#line 1795
                k_4 = 0U;

#line 1795
                q_8 = mInit_0;
                for(;;)
                {

#line 1796
                    if(k_4 < (1U + k_3))
                    {
                    }
                    else
                    {

#line 1796
                        break;
                    }


                    if(k_4 > 0U)
                    {
                        thread int dx_3;

#line 1802
                        thread int dy_3;
                        bool _S560 = sampleDiskOffset_0(_S559, &nrng_2, &dx_3, &dy_3);

#line 1803
                        if(!_S560)
                        {

#line 1804
                            k_4 = k_4 + 1U;

#line 1796
                            continue;
                        }

#line 1805
                        int nx_11 = nx_10 + dx_3;
                        int ny_9 = ny_8 + dy_3;
                        if(nx_11 < int(0))
                        {

#line 1807
                            hasHistory_1 = true;

#line 1807
                        }
                        else
                        {

#line 1807
                            hasHistory_1 = ny_9 < int(0);

#line 1807
                        }

#line 1807
                        if(hasHistory_1)
                        {

#line 1807
                            _S539 = true;

#line 1807
                        }
                        else
                        {

#line 1807
                            _S539 = nx_11 >= int(w_12);

#line 1807
                        }

#line 1807
                        if(_S539)
                        {

#line 1807
                            _S540 = true;

#line 1807
                        }
                        else
                        {

#line 1807
                            _S540 = ny_9 >= int(kernelContext_51->params_0[int(1)]);

#line 1807
                        }

#line 1807
                        if(_S540)
                        {

#line 1808
                            k_4 = k_4 + 1U;

#line 1796
                            continue;
                        }

#line 1796
                        ny_5 = ny_9;

#line 1796
                        nx_7 = nx_11;



                    }
                    else
                    {

#line 1800
                        ny_5 = ny_8;

#line 1800
                        nx_7 = nx_10;

#line 1800
                    }

#line 1810
                    uint ro_4 = restirBase_0(uint(ny_5) * w_12 + uint(nx_7), cur_0 ^ 1U);

#line 1810
                    float _S561 = surf_2->alpha_5;
                    if(crossFrame_1)
                    {

#line 1811
                        hasHistory_1 = k_4 == 0U;

#line 1811
                    }
                    else
                    {

#line 1811
                        hasHistory_1 = false;

#line 1811
                    }

#line 1811
                    bool _S562 = restirCompatible_0(ro_4, p_27, n_16, pHitT_3, _S561, objMat_3, hasHistory_1, kernelContext_51);

#line 1811
                    if(!_S562)
                    {

#line 1812
                        k_4 = k_4 + 1U;

#line 1796
                        continue;
                    }

#line 1813
                    float _S563 = min(*(kernelContext_51->restir_0+(ro_4 + 5U)), _S532);
                    if(_S563 <= 0.0f)
                    {

#line 1815
                        k_4 = k_4 + 1U;

#line 1796
                        continue;
                    }

#line 1816
                    if(crossFrame_1)
                    {

#line 1816
                        _S539 = k_4 == 0U;

#line 1816
                    }
                    else
                    {

#line 1816
                        _S539 = false;

#line 1816
                    }

#line 1816
                    if(_S539)
                    {

#line 1816
                        selX_0 = p_27;

#line 1816
                    }
                    else
                    {

#line 1816
                        selX_0 = float3(*(kernelContext_51->restir_0+(ro_4 + 8U)), *(kernelContext_51->restir_0+(ro_4 + 9U)), *(kernelContext_51->restir_0+(ro_4 + 10U)));

#line 1816
                    }
                    if(crossFrame_1)
                    {

#line 1817
                        _S540 = k_4 == 0U;

#line 1817
                    }
                    else
                    {

#line 1817
                        _S540 = false;

#line 1817
                    }

#line 1817
                    float3 qn_0;

#line 1817
                    if(_S540)
                    {

#line 1817
                        qn_0 = n_16;

#line 1817
                    }
                    else
                    {

#line 1817
                        qn_0 = float3(*(kernelContext_51->restir_0+(ro_4 + 11U)), *(kernelContext_51->restir_0+(ro_4 + 12U)), *(kernelContext_51->restir_0+(ro_4 + 13U)));

#line 1817
                    }
                    if((length(selX_0 - p_27)) < 9.9999997473787516e-05f)
                    {

#line 1818
                        q_8 = q_8 + _S563;


                        k_4 = k_4 + 1U;

#line 1796
                        continue;
                    }

#line 1823
                    thread float3 qwi_0;

#line 1823
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1824
                    thread float qcosi_0;

#line 1824
                    thread float qplsa_0;

#line 1824
                    bool _S564 = restirLight_0(_S554, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_51);

                    if(_S564)
                    {

#line 1826
                        bool _S565 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_51);

#line 1826
                        _S541 = !_S565;

#line 1826
                    }
                    else
                    {

#line 1826
                        _S541 = false;

#line 1826
                    }

#line 1825
                    if(_S541)
                    {

#line 1825
                        phat_1 = q_8 + _S563;

#line 1825
                    }
                    else
                    {

#line 1825
                        phat_1 = q_8;

#line 1825
                    }

#line 1825
                    q_8 = phat_1;

#line 1796
                    k_4 = k_4 + 1U;

#line 1796
                }

#line 1787
            }
            else
            {

#line 1787
                q_8 = mInit_0;

#line 1787
            }

#line 1832
            float wOut_0 = wsum_2 / max(q_8 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1833
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1833
            }
            else
            {

#line 1833
                hasHistory_1 = false;

#line 1833
            }

#line 1833
            if(hasHistory_1)
            {

#line 1833
                selPhat_1 = wOut_0;

#line 1833
            }
            else
            {

#line 1833
                selPhat_1 = 0.0f;

#line 1833
            }

#line 1833
            (&r_9)->W_0 = selPhat_1;

#line 1781
        }

#line 1775
    }

#line 1836
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_51->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_51->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_51->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_51->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S566 = kernelContext_51->restir_0+(co_2 + 4U);

#line 1841
    if((&r_9)->occ_0)
    {

#line 1841
        selPhat_1 = 0.0f;

#line 1841
    }
    else
    {

#line 1841
        selPhat_1 = (&r_9)->W_0;

#line 1841
    }

#line 1841
    *_S566 = selPhat_1;
    *(kernelContext_51->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_9;
}


#line 158
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_52)
{

#line 158
    float _S567 = pf_0(45U, kernelContext_52);

#line 158
    float _S568 = pf_0(46U, kernelContext_52);

#line 158
    float _S569 = pf_0(47U, kernelContext_52);

#line 158
    float _S570 = pf_0(48U, kernelContext_52);

#line 158
    return float4(_S567, _S568, _S569, _S570);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_28, KernelContext_0 thread* kernelContext_53)
{

#line 53
    float4 _S571 = nrcBounds_0(kernelContext_53);

#line 53
    return saturate((p_28 - _S571.xyz) * float3(_S571.w) );
}


#line 29
float nrcLevelRes_0(uint l_3)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_3)));
}


#line 24
uint nrcHash_0(uint3 c_13, uint level_0)
{
    return ((((c_13.x) ^ (c_13.y * 2654435761U)) ^ (c_13.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_9, uint level_1, uint k_5, uint thread* slot_1, float thread* w_13)
{

    float3 s_21 = u_9 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_6 = floor(s_21);
    float3 t_8 = s_21 - f_6;
    uint _S572 = k_5 & 1U;

#line 47
    uint _S573 = (k_5 >> 1U) & 1U;

#line 47
    uint _S574 = (k_5 >> 2U) & 1U;
    uint3 c_14 = uint3(f_6) + uint3(_S572, _S573, _S574);

#line 48
    float _S575;
    if(_S572 != 0U)
    {

#line 49
        _S575 = t_8.x;

#line 49
    }
    else
    {

#line 49
        _S575 = 1.0f - t_8.x;

#line 49
    }

#line 49
    float _S576;

#line 49
    if(_S573 != 0U)
    {

#line 49
        _S576 = t_8.y;

#line 49
    }
    else
    {

#line 49
        _S576 = 1.0f - t_8.y;

#line 49
    }

#line 49
    float _S577 = _S575 * _S576;

#line 49
    if(_S574 != 0U)
    {

#line 49
        _S575 = t_8.z;

#line 49
    }
    else
    {

#line 49
        _S575 = 1.0f - t_8.z;

#line 49
    }

#line 49
    *w_13 = _S577 * _S575;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_14, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_16)
{

#line 55
    float _S578;

#line 55
    if(x_16 > 20.0f)
    {

#line 55
        _S578 = x_16;

#line 55
    }
    else
    {

#line 55
        _S578 = log(1.0f + exp(x_16));

#line 55
    }

#line 55
    return _S578;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_17;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_6;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_29, float3 n_17, KernelContext_0 thread* kernelContext_54)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_10;

#line 59
    float3 _S579 = nrcUnit_0(p_29, kernelContext_54);

#line 59
    uint l_4 = 0U;

    for(;;)
    {

#line 61
        if(l_4 < 8U)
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
            thread float w_14;
            nrcCorner_0(_S579, l_4, k_6, &slot_2, &w_14);
            float f0_2 = f0_1 + w_14 * *(kernelContext_54->restir_0+slot_2);
            float f1_1 = f1_0 + w_14 * *(kernelContext_54->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S580 = 2U * l_4;

#line 72
        (&a_10)->x_17[_S580] = f0_1;
        (&a_10)->x_17[_S580 + 1U] = f1_0;

#line 61
        l_4 = l_4 + 1U;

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
        (&a_10)->x_17[16U + k_6] = n_17[k_6];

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
        float device* _S581 = kernelContext_54->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S581;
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
            float s_22 = f0_1 + *(kernelContext_54->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_10)->x_17[k_6];

#line 80
            k_6 = k_6 + 1U;

#line 80
            f0_1 = s_22;

#line 80
        }

        (&a_10)->a1_1[j_5] = max(f0_1, 0.0f);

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
        float device* _S582 = kernelContext_54->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S582;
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
            float s_23 = f0_1 + *(kernelContext_54->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_10)->a1_1[k_6];

#line 87
            k_6 = k_6 + 1U;

#line 87
            f0_1 = s_23;

#line 87
        }

        (&a_10)->a2_1[j_5] = max(f0_1, 0.0f);

#line 84
        j_5 = j_5 + 1U;

#line 84
    }

#line 84
    uint o_10 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_10 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S583 = kernelContext_54->restir_0+(526080U + o_10);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S583;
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
            float s_24 = f0_1 + *(kernelContext_54->restir_0+(525984U + o_10 * 32U + k_6)) * (&a_10)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_24;

#line 94
        }

        (&a_10)->pre3_0[o_10] = f0_1;
        (&a_10)->y_6[o_10] = nrcSoftplus_0(f0_1);

#line 91
        o_10 = o_10 + 1U;

#line 91
    }

#line 99
    return a_10;
}

float3 nrcQuery_0(float3 p_30, float3 n_18, KernelContext_0 thread* kernelContext_55)
{

#line 102
    NrcAct_0 _S584 = nrcForward_0(p_30, n_18, kernelContext_55);

#line 102
    return _S584.y_6;
}


#line 296 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_5, float u2_5)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S585 = vh_1.x;

#line 299
    float _S586 = vh_1.y;

#line 299
    float lensq_0 = _S585 * _S585 + _S586 * _S586;

#line 299
    float3 t1_3;
    if(lensq_0 > 0.0f)
    {

#line 300
        t1_3 = float3(- _S586, _S585, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 300
    }
    else
    {

#line 300
        t1_3 = float3(1.0f, 0.0f, 0.0f);

#line 300
    }

    float r_10 = sqrt(u1_5);
    float phi_8 = 6.2831854820251465f * u2_5;
    float a_11 = r_10 * cos(phi_8);

    float s_25 = 0.5f * (1.0f + vh_1.z);
    float _S587 = 1.0f - a_11 * a_11;

#line 307
    float b_6 = (1.0f - s_25) * sqrt(_S587) + s_25 * (r_10 * sin(phi_8));
    float3 nh_0 = float3(a_11)  * t1_3 + float3(b_6)  * cross(vh_1, t1_3) + float3(sqrt(max(0.0f, _S587 - b_6 * b_6)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_6, float u2_6)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_6, u2_6);
}


#line 12 "shaders/include/guiding.slang"
float3 guideEqualAreaSquareToSphere_0(float2 uv_3)
{
    float u_10 = 2.0f * uv_3.x - 1.0f;
    float v_20 = 2.0f * uv_3.y - 1.0f;
    float up_1 = abs(u_10);
    float vp_0 = abs(v_20);
    float signedDist_0 = 1.0f - (up_1 + vp_0);

    float r_11 = 1.0f - abs(signedDist_0);

#line 20
    float phi_9;
    if(r_11 == 0.0f)
    {

#line 21
        phi_9 = 1.0f;

#line 21
    }
    else
    {

#line 21
        phi_9 = ((vp_0 - up_1) / r_11 + 1.0f) * 0.78539818525314331f;

#line 21
    }

#line 21
    float _S588;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S588 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S588 = 1.0f;

#line 22
    }

#line 22
    float _S589 = r_11 * r_11;

#line 22
    float z_2 = _S588 * (1.0f - _S589);
    float rad_2 = r_11 * sqrt(max(2.0f - _S589, 0.0f));
    if(u_10 < 0.0f)
    {

#line 24
        _S588 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S588 = 1.0f;

#line 24
    }

#line 24
    float x_18 = _S588 * abs(cos(phi_9)) * rad_2;
    if(v_20 < 0.0f)
    {

#line 25
        _S588 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S588 = 1.0f;

#line 25
    }
    return normalize(float3(x_18, _S588 * abs(sin(phi_9)) * rad_2, z_2));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_7, float u2_7, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S590;

#line 122
    uint rx_0;

#line 122
    float binW_0;

    float targetY_0 = u1_7 * totalW_2;

#line 124
    uint y_7 = 0U;

#line 124
    float accY_0 = 0.0f;



    for(;;)
    {

#line 128
        if(y_7 < 8U)
        {
        }
        else
        {

#line 128
            rowW_0 = 0.0f;

#line 128
            ry_0 = 7U;

#line 128
            break;
        }
        float rw_0 = (as_type<float>((*(grid_3+(cellBase_3 + 64U + y_7)))));
        float _S591 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S591)
        {

#line 131
            _S590 = true;

#line 131
        }
        else
        {

#line 131
            _S590 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S590)
        {

#line 131
            rowW_0 = rw_0;

#line 131
            ry_0 = y_7;



            break;
        }

#line 128
        y_7 = y_7 + 1U;

#line 128
        accY_0 = _S591;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_7 * rowW_0;



    uint _S592 = cellBase_3 + ry_0 * 8U;

#line 145
    uint x_19 = 0U;

#line 145
    float accX_0 = 0.0f;
    for(;;)
    {

#line 146
        if(x_19 < 8U)
        {
        }
        else
        {

#line 146
            binW_0 = 0.0f;

#line 146
            rx_0 = 7U;

#line 146
            break;
        }
        float bw_0 = (as_type<float>((*(grid_3+(_S592 + x_19)))));
        float _S593 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S593)
        {

#line 149
            _S590 = true;

#line 149
        }
        else
        {

#line 149
            _S590 = x_19 == 7U;

#line 149
        }

#line 149
        if(_S590)
        {

#line 149
            binW_0 = bw_0;

#line 149
            rx_0 = x_19;



            break;
        }

#line 146
        x_19 = x_19 + 1U;

#line 146
        accX_0 = _S593;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1163 "shaders/include/pt_core.slang"
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_9;
    float2 bary_3;
    bool hasBary_0;
};


#line 1101
struct ShadowRay_0
{
    bool valid_1;
    float3 org_6;
    float tmax_2;
    float3 dir_8;
    float3 contrib_2;
};


#line 1974
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, uint device* sceneExt_8, KernelContext_0 thread* kernelContext_56)
{

#line 1974
    bool _S594;

#line 1974
    uint k_7;

#line 1982
    shadowOut_0->valid_1 = false;
    float3 _S595 = float3(0.0f) ;

#line 1983
    shadowOut_0->org_6 = _S595;
    shadowOut_0->tmax_2 = 0.0f;
    shadowOut_0->dir_8 = _S595;
    shadowOut_0->contrib_2 = _S595;

#line 1986
    float _S596 = pf_0(20U, kernelContext_56);

#line 1986
    float _S597 = pf_0(21U, kernelContext_56);

#line 1986
    float _S598 = pf_0(22U, kernelContext_56);
    float3 _S599 = float3(_S596, _S597, _S598);

#line 1987
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1988
        alive_0 = kernelContext_56->params_0[int(28)] != 0U;

#line 1988
    }
    else
    {

#line 1988
        alive_0 = false;

#line 1988
    }
    uint _S600 = kernelContext_56->params_0[int(5)];
    uint emitterCount_1 = kernelContext_56->params_0[int(23)];
    bool hasEnv_0 = kernelContext_56->params_0[int(24)] > 0U;

#line 1991
    float envPickP_0;

    if(hasEnv_0)
    {

#line 1993
        if(emitterCount_1 > 0U)
        {

#line 1993
            envPickP_0 = 0.5f;

#line 1993
        }
        else
        {

#line 1993
            envPickP_0 = 1.0f;

#line 1993
        }

#line 1993
    }
    else
    {

#line 1993
        envPickP_0 = 0.0f;

#line 1993
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1995
    float3 org_7 = st_2->org_0;

#line 1995
    float3 dir_9 = st_2->dir_0;

#line 1995
    uint cls_4 = st_2->cls_0;

#line 1995
    float lambda_1 = st_2->lambda_0;

#line 1995
    uint once_0 = 0U;

#line 1995
    float3 thr_1 = st_2->thr_0;

#line 2002
    for(;;)
    {

#line 2002
        if(once_0 < 1U)
        {
        }
        else
        {

#line 2002
            alive_0 = true;

#line 2002
            break;
        }

        if(volumesCompiled_0)
        {

#line 2005
            _S594 = kernelContext_56->params_0[int(116)] > 0U;

#line 2005
        }
        else
        {

#line 2005
            _S594 = false;

#line 2005
        }

#line 2005
        float b1_2;

#line 2005
        float b2_2;

#line 2005
        float aniso_0;

#line 2005
        float anisoRot_0;

#line 2005
        float texCoatMul_0;

#line 2005
        float texCoatRoughMul_0;

#line 2005
        float texSheenRoughMul_0;

#line 2005
        float texTransMul_0;

#line 2005
        float3 envCol_0;

#line 2005
        float3 ns_2;

#line 2005
        if(_S594)
        {
            uint volCount_2 = kernelContext_56->params_0[int(116)];
            uint volBase_3 = kernelContext_56->params_0[int(117)];
            if(hq_0->hit_0)
            {

#line 2009
                b1_2 = hq_0->t_9;

#line 2009
            }
            else
            {

#line 2009
                b1_2 = 1.00000001504746622e+30f;

#line 2009
            }
            VolumeScatter_0 vol_0 = volumeSampleAll_0(sceneExt_8, volCount_2, volBase_3, org_7, dir_9, b1_2, &(&rng_6)->state_1);

#line 2010
            float3 _S601 = float3(0.0f) ;
            if(any((vol_0.emitted_1) > _S601))
            {

#line 2011
                float3 _S602 = clampIndirect_0(depth_6, thr_1 * vol_0.emitted_1, kernelContext_56);

#line 2011
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S602, kernelContext_56);



                if(alive_0)
                {

#line 2015
                    addLightGroup_0(pixel_10, 0U, _S602, kernelContext_56);

#line 2015
                }

#line 2011
            }

#line 2018
            if(vol_0.scattered_0)
            {
                float3 pVol_0 = org_7 + dir_9 * float3(vol_0.tScatter_1) ;
                st_2->pathLen_0 = st_2->pathLen_0 + vol_0.tScatter_1;
                float3 thr_2 = thr_1 * vol_0.albedo_1;



                uint distantCount_0 = kernelContext_56->params_0[int(113)];
                uint treeBase_3 = 2U * emitterCount_1;
                float3 nDummy_0 = float3(0.0f, 1.0f, 0.0f);
                if(kernelContext_56->params_0[int(111)] > 0U)
                {

#line 2029
                    float _S603 = lightTreeImportance_0(treeBase_3, 0U, pVol_0, nDummy_0, true, kernelContext_56);

#line 2029
                    envPickP_0 = _S603;

#line 2029
                }
                else
                {

#line 2029
                    envPickP_0 = 0.0f;

#line 2029
                }

                if(distantCount_0 > 0U)
                {

#line 2031
                    k_7 = 0U;

#line 2031
                    b2_2 = 0.0f;

                    for(;;)
                    {

#line 2033
                        if(k_7 < _S600)
                        {
                        }
                        else
                        {

#line 2033
                            break;
                        }
                        uint o_11 = k_7 * 20U;
                        if(kernelContext_56->lights_0[o_11] != 1U)
                        {

#line 2037
                            k_7 = k_7 + 1U;

#line 2033
                            continue;
                        }

#line 2033
                        b2_2 = b2_2 + lum_0(float3((as_type<float>((kernelContext_56->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_11 + 4U])))) );

#line 2033
                        k_7 = k_7 + 1U;

#line 2033
                    }

#line 2031
                }
                else
                {

#line 2031
                    b2_2 = 0.0f;

#line 2031
                }

#line 2042
                if(hasEnv_0)
                {

#line 2042
                    float _S604 = pf_0(112U, kernelContext_56);

#line 2042
                    aniso_0 = max(_S604, 9.9999997473787516e-05f);

#line 2042
                }
                else
                {

#line 2042
                    aniso_0 = 0.0f;

#line 2042
                }
                float wSum_0 = envPickP_0 + b2_2 + aniso_0;



                bool _S605 = wSum_0 > 0.0f;

#line 2047
                if(_S605)
                {
                    float pTree_0 = envPickP_0 / wSum_0;
                    float pDistant_0 = b2_2 / wSum_0;
                    float pEnvCat_0 = aniso_0 / wSum_0;
                    bool _S606 = envPickP_0 > 0.0f;

#line 2052
                    if(_S606)
                    {

#line 2052
                        once_0 = 1U;

#line 2052
                    }
                    else
                    {

#line 2052
                        once_0 = 0U;

#line 2052
                    }

#line 2052
                    bool _S607 = b2_2 > 0.0f;

#line 2052
                    if(_S607)
                    {

#line 2052
                        k_7 = 1U;

#line 2052
                    }
                    else
                    {

#line 2052
                        k_7 = 0U;

#line 2052
                    }

#line 2052
                    uint _S608 = once_0 + k_7;

#line 2052
                    bool _S609 = aniso_0 > 0.0f;

#line 2052
                    if(_S609)
                    {

#line 2052
                        once_0 = 1U;

#line 2052
                    }
                    else
                    {

#line 2052
                        once_0 = 0U;

#line 2052
                    }

#line 2052
                    uint nActive_0 = _S608 + once_0;
                    if(nActive_0 > 1U)
                    {

                        float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                        if(_S606)
                        {

#line 2057
                            envPickP_0 = 0.15000000596046448f + freeMass_0 * pTree_0;

#line 2057
                        }
                        else
                        {

#line 2057
                            envPickP_0 = 0.0f;

#line 2057
                        }
                        if(_S607)
                        {

#line 2058
                            b1_2 = 0.15000000596046448f + freeMass_0 * pDistant_0;

#line 2058
                        }
                        else
                        {

#line 2058
                            b1_2 = 0.0f;

#line 2058
                        }
                        if(_S609)
                        {

#line 2059
                            aniso_0 = 0.15000000596046448f + freeMass_0 * pEnvCat_0;

#line 2059
                        }
                        else
                        {

#line 2059
                            aniso_0 = 0.0f;

#line 2059
                        }

#line 2059
                        anisoRot_0 = envPickP_0;

#line 2059
                        texCoatMul_0 = aniso_0;

#line 2059
                        texCoatRoughMul_0 = b1_2;

#line 2053
                    }
                    else
                    {

#line 2053
                        anisoRot_0 = pTree_0;

#line 2053
                        texCoatMul_0 = pEnvCat_0;

#line 2053
                        texCoatRoughMul_0 = pDistant_0;

#line 2053
                    }

#line 2047
                }
                else
                {

#line 2047
                    anisoRot_0 = 0.0f;

#line 2047
                    texCoatMul_0 = 0.0f;

#line 2047
                    texCoatRoughMul_0 = 0.0f;

#line 2047
                }

#line 2062
                st_2->prevN_0 = packOct16_0(nDummy_0);
                st_2->prevPTree_0 = anisoRot_0;
                st_2->prevPEnv_0 = texCoatMul_0;
                st_2->prevTransmissive_0 = true;

                if(_S605)
                {
                    float chooseCat_0 = Rng_next_0(&rng_6);

#line 2075
                    if(chooseCat_0 < anisoRot_0)
                    {
                        thread uint taggedId_1 = 0U;
                        thread float leafPdf_0 = 0.0f;
                        float _S610 = Rng_next_0(&rng_6);

#line 2079
                        bool _S611 = lightTreeSample_0(treeBase_3, pVol_0, nDummy_0, true, _S610, &taggedId_1, &leafPdf_0, kernelContext_56);

#line 2079
                        if(_S611)
                        {

#line 2079
                            alive_0 = leafPdf_0 > 0.0f;

#line 2079
                        }
                        else
                        {

#line 2079
                            alive_0 = false;

#line 2079
                        }

#line 2079
                        if(alive_0)
                        {
                            float selPdf_0 = anisoRot_0 * leafPdf_0;
                            if((taggedId_1 & 2147483648U) != 0U)
                            {

                                uint o_12 = (taggedId_1 & 2147483647U) * 20U;
                                float3 col_0 = float3((as_type<float>((kernelContext_56->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_12 + 4U])))) ;

                                float3 toL_1 = float3((as_type<float>((kernelContext_56->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 7U])))) - pVol_0;
                                float _S612 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_5 = sqrt(_S612);
                                float3 wi_8 = toL_1 / float3(dist_5) ;

                                if(kernelContext_56->lights_0[o_12] == 2U)
                                {

                                    float ang_0 = saturate(dot(- wi_8, float3((as_type<float>((kernelContext_56->lights_0[o_12 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 10U]))))) * (as_type<float>((kernelContext_56->lights_0[o_12 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_12 + 12U]))));

#line 2096
                                    texSheenRoughMul_0 = ang_0 * ang_0;

#line 2093
                                }
                                else
                                {

#line 2093
                                    texSheenRoughMul_0 = 1.0f;

#line 2093
                                }

#line 2093
                                float _S613 = iesFactor_0(kernelContext_56->lights_0[o_12 + 15U], - wi_8, kernelContext_56);

#line 2099
                                float atten_0 = texSheenRoughMul_0 * _S613;
                                bool _S614 = atten_0 > 0.0f;

#line 2100
                                if(_S614)
                                {


                                    float _S615 = dist_5 * 0.99900001287460327f;

#line 2104
                                    envCol_0 = thr_2 * col_0 * float3((atten_0 * evalHG_0(dot(dir_9, wi_8), vol_0.anisotropy_1) / (_S612 * selPdf_0))) ;

#line 2104
                                    ns_2 = wi_8;

#line 2104
                                    texTransMul_0 = _S615;

#line 2100
                                }
                                else
                                {

#line 2100
                                    envCol_0 = _S595;

#line 2100
                                    ns_2 = _S595;

#line 2100
                                    texTransMul_0 = 0.0f;

#line 2100
                                }

#line 2100
                                alive_0 = _S614;

#line 2100
                                texSheenRoughMul_0 = texTransMul_0;

#line 2082
                            }
                            else
                            {

#line 2111
                                uint e_3 = taggedId_1 * 16U;
                                float3 a_12 = float3(kernelContext_56->emitters_0[e_3], kernelContext_56->emitters_0[e_3 + 1U], kernelContext_56->emitters_0[e_3 + 2U]);
                                float3 b_7 = float3(kernelContext_56->emitters_0[e_3 + 3U], kernelContext_56->emitters_0[e_3 + 4U], kernelContext_56->emitters_0[e_3 + 5U]);
                                float3 c_15 = float3(kernelContext_56->emitters_0[e_3 + 6U], kernelContext_56->emitters_0[e_3 + 7U], kernelContext_56->emitters_0[e_3 + 8U]);
                                float _S616 = Rng_next_0(&rng_6);

#line 2115
                                float su_1 = sqrt(_S616);
                                float sv_0 = Rng_next_0(&rng_6);


                                float3 toL_2 = a_12 * float3((1.0f - su_1))  + b_7 * float3((su_1 * (1.0f - sv_0)))  + c_15 * float3((su_1 * sv_0))  - pVol_0;
                                float d2_1 = dot(toL_2, toL_2);
                                float dist_6 = sqrt(max(d2_1, 9.999999960041972e-13f));
                                float3 wi_9 = toL_2 / float3(dist_6) ;
                                float cosl_1 = abs(dot(normalize(cross(b_7 - a_12, c_15 - a_12)), - wi_9));
                                float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_56->emitters_0[e_3 + 15U]);
                                if(cosl_1 > 9.9999997473787516e-05f)
                                {

#line 2125
                                    alive_0 = sp_1 > 0.0f;

#line 2125
                                }
                                else
                                {

#line 2125
                                    alive_0 = false;

#line 2125
                                }

#line 2125
                                if(alive_0)
                                {

                                    float pl_1 = selPdf_0 * d2_1 / (max(kernelContext_56->emitters_0[e_3 + 12U], 9.999999960041972e-13f) * cosl_1);
                                    float phase_0 = evalHG_0(dot(dir_9, wi_9), vol_0.anisotropy_1);
                                    float _S617 = pl_1 * pl_1;


                                    float _S618 = dist_6 * 0.99900001287460327f;

#line 2133
                                    envCol_0 = thr_2 * (float3(kernelContext_56->emitters_0[e_3 + 9U], kernelContext_56->emitters_0[e_3 + 10U], kernelContext_56->emitters_0[e_3 + 11U]) * float3(sp_1) ) * float3((phase_0 * (_S617 / max(_S617 + phase_0 * phase_0, 1.00000000317107685e-30f)) / max(pl_1, 1.00000000317107685e-30f))) ;

#line 2133
                                    ns_2 = wi_9;

#line 2133
                                    texSheenRoughMul_0 = _S618;

#line 2125
                                }
                                else
                                {

#line 2125
                                    envCol_0 = _S595;

#line 2125
                                    ns_2 = _S595;

#line 2125
                                    texSheenRoughMul_0 = 0.0f;

#line 2125
                                }

#line 2082
                            }

#line 2079
                        }
                        else
                        {

#line 2079
                            alive_0 = false;

#line 2079
                            envCol_0 = _S595;

#line 2079
                            ns_2 = _S595;

#line 2079
                            texSheenRoughMul_0 = 0.0f;

#line 2079
                        }

#line 2075
                    }
                    else
                    {

#line 2140
                        if(chooseCat_0 < (anisoRot_0 + texCoatRoughMul_0))
                        {

#line 2140
                            alive_0 = b2_2 > 0.0f;

#line 2140
                        }
                        else
                        {

#line 2140
                            alive_0 = false;

#line 2140
                        }

#line 2140
                        if(alive_0)
                        {
                            float _S619 = Rng_next_0(&rng_6);

#line 2142
                            float _S620 = _S619 * b2_2;

#line 2142
                            k_7 = 0U;

#line 2142
                            texSheenRoughMul_0 = 0.0f;

                            for(;;)
                            {

#line 2144
                                if(k_7 < _S600)
                                {
                                }
                                else
                                {

#line 2144
                                    alive_0 = false;

#line 2144
                                    envCol_0 = _S595;

#line 2144
                                    ns_2 = _S595;

#line 2144
                                    texTransMul_0 = 0.0f;

#line 2144
                                    break;
                                }
                                uint o_13 = k_7 * 20U;
                                if(kernelContext_56->lights_0[o_13] != 1U)
                                {

#line 2148
                                    k_7 = k_7 + 1U;

#line 2144
                                    continue;
                                }



                                float3 col_1 = float3((as_type<float>((kernelContext_56->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_13 + 4U])))) ;
                                float wl_0 = lum_0(col_1);
                                float accW_0 = texSheenRoughMul_0 + wl_0;
                                if(_S620 <= accW_0)
                                {

#line 2152
                                    alive_0 = true;

#line 2152
                                }
                                else
                                {

#line 2152
                                    alive_0 = (k_7 + 1U) == _S600;

#line 2152
                                }

#line 2152
                                if(alive_0)
                                {
                                    float3 wi_10 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 7U])))));
                                    float lRadius_0 = (as_type<float>((kernelContext_56->lights_0[o_13 + 16U])));
                                    if(lRadius_0 > 9.9999997473787516e-06f)
                                    {
                                        float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                                        float _S621 = Rng_next_0(&rng_6);

#line 2159
                                        float cosT_3 = mix(1.0f, cosMax_0, _S621);
                                        float sinT_1 = sqrt(max(0.0f, 1.0f - cosT_3 * cosT_3));
                                        float _S622 = Rng_next_0(&rng_6);

#line 2161
                                        float phi_10 = 6.2831854820251465f * _S622;
                                        thread float3 lt_0;

#line 2162
                                        thread float3 lb_0;
                                        basis_0(wi_10, &lt_0, &lb_0);

#line 2163
                                        envCol_0 = normalize((lt_0 * float3(cos(phi_10))  + lb_0 * float3(sin(phi_10)) ) * float3(sinT_1)  + wi_10 * float3(cosT_3) );

#line 2156
                                    }
                                    else
                                    {

#line 2156
                                        envCol_0 = wi_10;

#line 2156
                                    }

#line 2170
                                    float3 _S623 = thr_2 * col_1 * float3((evalHG_0(dot(dir_9, envCol_0), vol_0.anisotropy_1) / max(texCoatRoughMul_0 * (wl_0 / max(b2_2, 1.00000000317107685e-30f)), 1.00000000317107685e-30f))) ;

#line 2154
                                    float3 _S624 = envCol_0;

#line 2154
                                    alive_0 = true;

#line 2154
                                    envCol_0 = _S623;

#line 2154
                                    ns_2 = _S624;

#line 2154
                                    texTransMul_0 = 1.00000001504746622e+30f;

#line 2172
                                    break;
                                }

#line 2172
                                texSheenRoughMul_0 = accW_0;

#line 2144
                                k_7 = k_7 + 1U;

#line 2144
                            }

#line 2144
                            texSheenRoughMul_0 = texTransMul_0;

#line 2140
                        }
                        else
                        {

#line 2176
                            if(hasEnv_0)
                            {

#line 2176
                                alive_0 = texCoatMul_0 > 0.0f;

#line 2176
                            }
                            else
                            {

#line 2176
                                alive_0 = false;

#line 2176
                            }

#line 2176
                            if(alive_0)
                            {


                                float _S625 = Rng_next_0(&rng_6);

#line 2180
                                float _S626 = Rng_next_0(&rng_6);

#line 2180
                                float _S627 = Rng_next_0(&rng_6);

#line 2180
                                float _S628 = Rng_next_0(&rng_6);

#line 2178
                                thread float pdfE_0;
                                thread float3 leE_0;

#line 2179
                                float3 _S629 = envSample_0(_S625, _S626, _S627, _S628, &pdfE_0, &leE_0, kernelContext_56);

                                float pl_2 = texCoatMul_0 * pdfE_0;
                                bool _S630 = pl_2 > 9.999999960041972e-13f;

#line 2182
                                if(_S630)
                                {
                                    float phase_1 = evalHG_0(dot(dir_9, _S629), vol_0.anisotropy_1);
                                    float _S631 = pl_2 * pl_2;

#line 2185
                                    envCol_0 = thr_2 * leE_0 * float3((phase_1 * (_S631 / max(_S631 + phase_1 * phase_1, 1.00000000317107685e-30f)) / pl_2)) ;

#line 2185
                                    ns_2 = _S629;

#line 2185
                                    texSheenRoughMul_0 = 1.00000001504746622e+30f;

#line 2182
                                }
                                else
                                {

#line 2182
                                    envCol_0 = _S595;

#line 2182
                                    ns_2 = _S595;

#line 2182
                                    texSheenRoughMul_0 = 0.0f;

#line 2182
                                }

#line 2182
                                alive_0 = _S630;

#line 2176
                            }
                            else
                            {

#line 2176
                                alive_0 = false;

#line 2176
                                envCol_0 = _S595;

#line 2176
                                ns_2 = _S595;

#line 2176
                                texSheenRoughMul_0 = 0.0f;

#line 2176
                            }

#line 2140
                        }

#line 2075
                    }

#line 2193
                    if(alive_0)
                    {

#line 2193
                        alive_0 = any(envCol_0 > _S601);

#line 2193
                    }
                    else
                    {

#line 2193
                        alive_0 = false;

#line 2193
                    }

#line 2193
                    if(alive_0)
                    {

#line 2193
                        float3 _S632 = shadowTransmittance_0(pVol_0, ns_2, texSheenRoughMul_0, kernelContext_56);


                        float _S633 = volumeRatioTransmittanceAll_0(sceneExt_8, volCount_2, volBase_3, pVol_0, ns_2, texSheenRoughMul_0, &(&rng_6)->state_1);

#line 2196
                        float3 sTr_0 = _S632 * float3(_S633) ;
                        if(any(sTr_0 > _S601))
                        {

#line 2197
                            float3 _S634 = clampIndirect_0(depth_6, envCol_0 * sTr_0, kernelContext_56);

#line 2197
                            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S634, kernelContext_56);

#line 2197
                        }

#line 2193
                    }

#line 2067
                }

#line 2205
                if(depth_6 >= (kernelContext_56->params_0)[int(82)])
                {
                    float pr_1 = clamp(max(thr_2.x, max(thr_2.y, thr_2.z)), 0.05000000074505806f, 0.94999998807907104f);
                    float _S635 = Rng_next_0(&rng_6);

#line 2208
                    if(_S635 >= pr_1)
                    {

#line 2208
                        alive_0 = false;

#line 2208
                        thr_1 = thr_2;


                        break;
                    }

#line 2211
                    thr_1 = thr_2 / float3(pr_1) ;

#line 2205
                }
                else
                {

#line 2205
                    thr_1 = thr_2;

#line 2205
                }

#line 2217
                float _S636 = Rng_next_0(&rng_6);

#line 2217
                float _S637 = Rng_next_0(&rng_6);

#line 2216
                thread float phasePdf_0;
                float3 nextDir_0 = sampleHG_0(dir_9, vol_0.anisotropy_1, _S636, _S637, &phasePdf_0);
                st_2->org_0 = pVol_0;
                st_2->dir_0 = nextDir_0;
                st_2->thr_0 = thr_1;
                st_2->rng_0 = (&rng_6)->state_1;
                st_2->qPrev_0 = phasePdf_0;
                st_2->misPrev_0 = true;
                st_2->cls_0 = 0U;
                return true;
            }

#line 2005
        }

#line 2005
        float wB_0;

#line 2229
        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 2231
                _S594 = depth_6 == 0U;

#line 2231
            }
            else
            {

#line 2231
                _S594 = false;

#line 2231
            }

#line 2231
            if(_S594)
            {

#line 2231
                _S594 = kernelContext_56->params_0[int(36)] != 0U;

#line 2231
            }
            else
            {

#line 2231
                _S594 = false;

#line 2231
            }

#line 2231
            if(_S594)
            {

#line 2231
                restirClear_0(pixel_10, kernelContext_56);

#line 2231
            }


            bool _S638 = depth_6 == 0U;

#line 2234
            if(_S638)
            {

#line 2234
                _S594 = kernelContext_56->params_0[int(42)] != 0U;

#line 2234
            }
            else
            {

#line 2234
                _S594 = false;

#line 2234
            }

#line 2234
            if(_S594)
            {

#line 2234
                alive_0 = false;


                break;
            }

            float3 _S639 = thr_1 * _S599;

#line 2240
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S639, kernelContext_56);
            if(alive_0)
            {

#line 2241
                addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, _S639, kernelContext_56);

#line 2241
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 2248
                        _S594 = depth_6 == 1U;

#line 2248
                    }
                    else
                    {

#line 2248
                        _S594 = false;

#line 2248
                    }
                    if(_S594)
                    {

#line 2249
                        envPickP_0 = 1.0f;

#line 2249
                    }
                    else
                    {

#line 2250
                        if(alive_0)
                        {
                        }
                        else
                        {

#line 2250
                            envPickP_0 = st_2->prevPEnv_0;

#line 2250
                        }

#line 2249
                    }

#line 2249
                    float _S640 = envPdf_0(dir_9, kernelContext_56);

                    float pl_3 = envPickP_0 * _S640;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3;
                    if(den_0 > 0.0f)
                    {

#line 2253
                        envPickP_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 2253
                    }
                    else
                    {

#line 2253
                        envPickP_0 = 1.0f;

#line 2253
                    }

#line 2253
                    wB_0 = envPickP_0;

#line 2246
                }
                else
                {

#line 2246
                    wB_0 = 1.0f;

#line 2246
                }

#line 2255
                if(_S638)
                {

#line 2255
                    float3 _S641 = envRadianceBilinear_0(dir_9, kernelContext_56);

#line 2255
                    envCol_0 = _S641;

#line 2255
                }
                else
                {

#line 2255
                    float3 _S642 = envRadiance_0(dir_9, kernelContext_56);

#line 2255
                    envCol_0 = _S642;

#line 2255
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 2256
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, envContrib_0, kernelContext_56);

                if(alive_0)
                {

#line 2258
                    addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, envContrib_0, kernelContext_56);

#line 2258
                }

#line 2243
            }

#line 2262
            if(depth_6 >= 1U)
            {

#line 2262
                alive_0 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 2262
            }
            else
            {

#line 2262
                alive_0 = false;

#line 2262
            }

#line 2262
            if(alive_0)
            {

#line 2262
                alive_0 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2262
            }
            else
            {

#line 2262
                alive_0 = false;

#line 2262
            }

#line 2262
            if(alive_0)
            {
                if(hasEnv_0)
                {

#line 2264
                    float3 _S643 = envRadiance_0(dir_9, kernelContext_56);

#line 2264
                    envCol_0 = _S643;

#line 2264
                }
                else
                {

#line 2264
                    envCol_0 = _S595;

#line 2264
                }

#line 2264
                float3 incBg_0 = _S599 + envCol_0;
                uint writeHalf_1 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2265
                float _S644 = pf_0(115U, kernelContext_56);
                guideRecord_0(guideGrid_1, writeHalf_1, org_7, dir_9, _S644, lum_0(incBg_0));

#line 2262
            }

#line 2262
            alive_0 = false;

#line 2269
            break;
        }

#line 2269
        uint _S645 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S646 = inst_5 + 3U;

#line 2273
        uint instFlags_0 = kernelContext_56->instances_0[_S646] >> 24U;
        bool _S647 = depth_6 == 0U;

#line 2274
        bool _S648;

#line 2274
        if(_S647)
        {

#line 2274
            _S648 = (instFlags_0 & 32U) != 0U;

#line 2274
        }
        else
        {

#line 2274
            _S648 = false;

#line 2274
        }

#line 2274
        if(_S648)
        {

#line 2274
            alive_0 = false;



            break;
        }

#line 2278
        uint _S649 = hq_0->prim_2;

        uint tri_3 = kernelContext_56->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_56->instances_0[inst_5];
        uint i0_4 = kernelContext_56->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_56->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_56->indices_0[tri_3 + 2U] + vo_3;

#line 2284
        InstXform_0 _S650 = loadInstXform_0(inst_5 + 4U, kernelContext_56);

#line 2284
        float3 _S651 = vertexPos_0(i0_4, kernelContext_56);

#line 2284
        thread InstXform_0 _S652 = _S650;

#line 2284
        float3 _S653 = xformPoint_0(&_S652, _S651);

#line 2284
        float3 _S654 = vertexPos_0(i1_1, kernelContext_56);

#line 2284
        thread InstXform_0 _S655 = _S650;

#line 2284
        float3 _S656 = xformPoint_0(&_S655, _S654);

#line 2284
        float3 _S657 = vertexPos_0(i2_1, kernelContext_56);

#line 2284
        thread InstXform_0 _S658 = _S650;

#line 2284
        float3 _S659 = xformPoint_0(&_S658, _S657);

#line 2290
        float3 e1_1 = _S656 - _S653;
        float3 e2_1 = _S659 - _S653;
        float3 _S660 = cross(e1_1, e2_1);

#line 2292
        float3 nOut_0 = normalize(_S660);
        float3 wo_2 = - dir_9;
        float _S661 = dot(nOut_0, wo_2);

#line 2294
        bool outside_1 = _S661 > 0.0f;
        if(outside_1)
        {

#line 2295
            envCol_0 = nOut_0;

#line 2295
        }
        else
        {

#line 2295
            envCol_0 = - nOut_0;

#line 2295
        }

#line 2295
        float _S662 = hq_0->t_9;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_9;
        float3 hit_1 = org_7 + dir_9 * float3(_S662) ;

#line 2304
        if(hq_0->hasBary_0)
        {

            float _S663 = hq_0->bary_3.y;

#line 2307
            b1_2 = hq_0->bary_3.x;

#line 2307
            b2_2 = _S663;

#line 2304
        }
        else
        {

#line 2311
            float3 e3_0 = hit_1 - _S653;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S664 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S665 = dot(e3_0, e1_1);

#line 2316
            float _S666 = dot(e3_0, e2_1);
            float _S667 = (d11_0 * _S666 - d12_0 * _S665) / _S664;

#line 2317
            b1_2 = (d22_0 * _S665 - d12_0 * _S666) / _S664;

#line 2317
            b2_2 = _S667;

#line 2304
        }

#line 2319
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2319
        bool _S668;

        if(alphaCompiled_0)
        {

#line 2321
            _S668 = kernelContext_56->params_0[int(81)] != 0U;

#line 2321
        }
        else
        {

#line 2321
            _S668 = false;

#line 2321
        }

#line 2321
        bool _S669;

#line 2321
        float3 p_31;

#line 2321
        float3 n_19;

#line 2321
        float3 albedo_5;

#line 2321
        uint texCoat_0;

#line 2321
        if(_S668)
        {

#line 2321
            float _S670 = opacityAt_0(_S645, _S649, float2(b1_2, b2_2), kernelContext_56);


            if(_S670 < 1.0f)
            {

#line 2324
                float _S671 = Rng_next_0(&rng_6);

#line 2324
                _S669 = _S671 >= _S670;

#line 2324
            }
            else
            {

#line 2324
                _S669 = false;

#line 2324
            }

#line 2324
            if(_S669)
            {
                uint miPass_0 = kernelContext_56->instances_0[inst_5 + 2U] * 56U;
                float volDens_0 = kernelContext_56->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 2328
                    alive_0 = volDens_0 > 0.0f;

#line 2328
                }
                else
                {

#line 2328
                    alive_0 = false;

#line 2328
                }

#line 2328
                if(alive_0)
                {

#line 2328
                    alive_0 = outside_1;

#line 2328
                }
                else
                {

#line 2328
                    alive_0 = false;

#line 2328
                }

#line 2328
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_56->materials_0[miPass_0 + 28U], kernelContext_56->materials_0[miPass_0 + 29U], kernelContext_56->materials_0[miPass_0 + 30U]);
                    float3 _S672 = float3(1.0f) ;

#line 2331
                    float3 sigmaA_1 = ((_S672 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S673 = hit_1 + dir_9 * float3(9.9999997473787516e-05f) ;

#line 2332
                    k_7 = 0U;

#line 2332
                    ns_2 = _S673;

#line 2332
                    envPickP_0 = 0.0f;


                    for(;;)
                    {

#line 2335
                        if(k_7 < 6U)
                        {
                        }
                        else
                        {

#line 2335
                            alive_0 = false;

#line 2335
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_9;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_56->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2344
                            bool _S674 = ((&wq_0)->next());

#line 2344
                            if(_S674)
                            {
                            }
                            else
                            {

#line 2344
                                break;
                            }

#line 2344
                        }
                        uint _S675 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2345
                        if(_S675 != 1U)
                        {

#line 2345
                            alive_0 = false;
                            break;
                        }

#line 2347
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S676 = ((&wq_0)->get_committed_instance_id());

#line 2349
                        uint _S677 = ((&wq_0)->get_committed_primitive_id());

#line 2349
                        float2 _S678 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2349
                        float _S679 = opacityAt_0(_S676, _S677, _S678, kernelContext_56);
                        if(_S679 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_9 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_7 = k_7 + 1U;

#line 2353
                            ns_2 = wOrg_0;

#line 2353
                            envPickP_0 = wDist_0;

#line 2335
                            continue;
                        }

#line 2335
                        alive_0 = true;

#line 2335
                        envPickP_0 = wDist_0;

#line 2356
                        break;
                    }
                    if(alive_0)
                    {

#line 2358
                        p_31 = exp(- sigmaA_1 * float3(envPickP_0) );

#line 2358
                    }
                    else
                    {

#line 2358
                        p_31 = _S595;

#line 2358
                    }
                    if(hasEnv_0)
                    {

#line 2359
                        float3 _S680 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_56);

#line 2359
                        n_19 = _S680;

#line 2359
                    }
                    else
                    {

#line 2359
                        n_19 = _S599;

#line 2359
                    }

#line 2359
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2362
                        if(texCoat_0 < _S600)
                        {
                        }
                        else
                        {

#line 2362
                            albedo_5 = _S595;

#line 2362
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_56->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 7U])))));
                            float _S681 = sWi_0.y;

#line 2368
                            if(_S681 > 0.0f)
                            {

#line 2368
                                bool _S682 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_56);

#line 2368
                                _S594 = !_S682;

#line 2368
                            }
                            else
                            {

#line 2368
                                _S594 = false;

#line 2368
                            }

#line 2368
                            if(_S594)
                            {

#line 2368
                                albedo_5 = clamp(float3((as_type<float>((kernelContext_56->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S681)) , _S595, float3(0.2800000011920929f) );

#line 2368
                            }
                            else
                            {

#line 2368
                                albedo_5 = _S595;

#line 2368
                            }

#line 2373
                            break;
                        }

#line 2362
                        texCoat_0 = texCoat_0 + 1U;

#line 2362
                    }

#line 2362
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S672 - p_31) * (volAbs_0 * (float3(0.045000001788139343f)  * n_19 + albedo_5)), kernelContext_56);

#line 2378
                    if(!alive_0)
                    {

#line 2378
                        alive_0 = false;


                        break;
                    }

#line 2381
                    thr_1 = thr_1 * p_31;

#line 2328
                }

#line 2328
                org_7 = hit_1 + dir_9 * float3(9.9999997473787516e-05f) ;

#line 2328
                alive_0 = true;

#line 2386
                break;
            }

#line 2321
        }

#line 2389
        float3 _S683 = offsetRayT_0(hit_1, envCol_0, _S662);
        bool _S684 = depth_6 == 1U;

#line 2390
        if(_S684)
        {

#line 2390
            _S669 = st_2->gi_0;

#line 2390
        }
        else
        {

#line 2390
            _S669 = false;

#line 2390
        }

#line 2390
        if(_S669)
        {

            uint _S685 = restirBase_0(pixel_10, kernelContext_56->params_0[int(6)] & 1U);

#line 2393
            k_7 = 0U;
            for(;;)
            {

#line 2394
                if(k_7 < 3U)
                {
                }
                else
                {

#line 2394
                    break;
                }
                *(kernelContext_56->restir_0+(_S685 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_56->restir_0+(_S685 + 19U + k_7)) = envCol_0[k_7];

#line 2394
                k_7 = k_7 + 1U;

#line 2394
            }

#line 2399
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2390
        }

#line 2390
        float3 _S686 = vertexNormal_0(i0_4, kernelContext_56);

#line 2390
        float3 _S687 = vertexNormal_0(i1_1, kernelContext_56);

#line 2390
        float3 _S688 = vertexNormal_0(i2_1, kernelContext_56);

#line 2390
        float3 _S689 = float3(b0_1) ;

#line 2407
        float3 nsObj_1 = _S689 * _S686 + float3(b1_2)  * _S687 + float3(b2_2)  * _S688;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2409
            thread InstXform_0 _S690 = _S650;

#line 2409
            NormalXform_0 _S691 = makeNormalXform_0(&_S690);

#line 2409
            thread NormalXform_0 _S692 = _S691;

#line 2409
            float3 _S693 = xformNormal_0(&_S692, _S686);

#line 2409
            thread NormalXform_0 _S694 = _S691;

#line 2409
            float3 _S695 = xformNormal_0(&_S694, _S687);

#line 2409
            thread NormalXform_0 _S696 = _S691;

#line 2409
            float3 _S697 = xformNormal_0(&_S696, _S688);

#line 2415
            float3 ns_3 = normalize(_S689 * _S693 + float3(b1_2)  * _S695 + float3(b2_2)  * _S697);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 2416
                ns_2 = - ns_3;

#line 2416
            }
            else
            {

#line 2416
                ns_2 = ns_3;

#line 2416
            }

#line 2416
            p_31 = offsetRayT_0(shadingPointOffset_0(hit_1, _S653, _S656, _S659, _S693, _S695, _S697, b1_2, b2_2, envCol_0), envCol_0, _S662);

#line 2409
        }
        else
        {

#line 2409
            ns_2 = nOut_0;

#line 2409
            p_31 = _S683;

#line 2409
        }

#line 2421
        if(outside_1)
        {

#line 2421
            n_19 = ns_2;

#line 2421
        }
        else
        {

#line 2421
            n_19 = - ns_2;

#line 2421
        }


        uint _S698 = inst_5 + 2U;

#line 2424
        uint mi_3 = kernelContext_56->instances_0[_S698] * 56U;
        uint matFlags_1 = (as_type<uint>((kernelContext_56->materials_0[mi_3 + 35U])));
        float3 albedo_6 = float3(kernelContext_56->materials_0[mi_3], kernelContext_56->materials_0[mi_3 + 1U], kernelContext_56->materials_0[mi_3 + 2U]);
        if((matFlags_1 & 1U) != 0U)
        {
            uint _S699 = 8U * i0_4;
            uint _S700 = 8U * i1_1;
            uint _S701 = 8U * i2_1;

#line 2431
            albedo_5 = albedo_6 * (_S689 * float3(kernelContext_56->uvs_0[_S699 + 4U], kernelContext_56->uvs_0[_S699 + 5U], kernelContext_56->uvs_0[_S699 + 6U]) + float3(b1_2)  * float3(kernelContext_56->uvs_0[_S700 + 4U], kernelContext_56->uvs_0[_S700 + 5U], kernelContext_56->uvs_0[_S700 + 6U]) + float3(b2_2)  * float3(kernelContext_56->uvs_0[_S701 + 4U], kernelContext_56->uvs_0[_S701 + 5U], kernelContext_56->uvs_0[_S701 + 6U]));

#line 2427
        }
        else
        {

#line 2427
            albedo_5 = albedo_6;

#line 2427
        }

#line 2435
        uint texBase_0 = uint(kernelContext_56->materials_0[mi_3 + 10U]);
        uint texMR_0 = uint(kernelContext_56->materials_0[mi_3 + 11U]);
        uint texEm_0 = uint(kernelContext_56->materials_0[mi_3 + 12U]);
        uint texNm_1 = uint(kernelContext_56->materials_0[mi_3 + 13U]);
        if(layeredBsdfCompiled_0)
        {

#line 2439
            aniso_0 = clamp(kernelContext_56->materials_0[mi_3 + 32U], 0.0f, 1.0f);

#line 2439
        }
        else
        {

#line 2439
            aniso_0 = 0.0f;

#line 2439
        }
        if(layeredBsdfCompiled_0)
        {

#line 2440
            anisoRot_0 = kernelContext_56->materials_0[mi_3 + 33U];

#line 2440
        }
        else
        {

#line 2440
            anisoRot_0 = 0.0f;

#line 2440
        }
        if(layeredBsdfCompiled_0)
        {

#line 2441
            k_7 = uint(kernelContext_56->materials_0[mi_3 + 34U]);

#line 2441
        }
        else
        {

#line 2441
            k_7 = 0U;

#line 2441
        }
        if(layeredBsdfCompiled_0)
        {

#line 2442
            texCoat_0 = uint(kernelContext_56->materials_0[mi_3 + 36U]);

#line 2442
        }
        else
        {

#line 2442
            texCoat_0 = 0U;

#line 2442
        }

#line 2442
        uint texCoatRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2443
            texCoatRough_0 = uint(kernelContext_56->materials_0[mi_3 + 37U]);

#line 2443
        }
        else
        {

#line 2443
            texCoatRough_0 = 0U;

#line 2443
        }

#line 2443
        uint texSheenCol_0;
        if(layeredBsdfCompiled_0)
        {

#line 2444
            texSheenCol_0 = uint(kernelContext_56->materials_0[mi_3 + 38U]);

#line 2444
        }
        else
        {

#line 2444
            texSheenCol_0 = 0U;

#line 2444
        }

#line 2444
        uint texSheenRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2445
            texSheenRough_0 = uint(kernelContext_56->materials_0[mi_3 + 39U]);

#line 2445
        }
        else
        {

#line 2445
            texSheenRough_0 = 0U;

#line 2445
        }

#line 2445
        uint texTrans_0;
        if(transmissionCompiled_0)
        {

#line 2446
            texTrans_0 = uint(kernelContext_56->materials_0[mi_3 + 40U]);

#line 2446
        }
        else
        {

#line 2446
            texTrans_0 = 0U;

#line 2446
        }

#line 2446
        uint texSss_0;
        if(sssCompiled_0)
        {

#line 2447
            texSss_0 = uint(kernelContext_56->materials_0[mi_3 + 41U]);

#line 2447
        }
        else
        {

#line 2447
            texSss_0 = 0U;

#line 2447
        }

#line 2447
        uint texIrid_0;
        if(layeredBsdfCompiled_0)
        {

#line 2448
            texIrid_0 = uint(kernelContext_56->materials_0[mi_3 + 46U]);

#line 2448
        }
        else
        {

#line 2448
            texIrid_0 = 0U;

#line 2448
        }

#line 2448
        uint texIridThick_0;
        if(layeredBsdfCompiled_0)
        {

#line 2449
            texIridThick_0 = uint(kernelContext_56->materials_0[mi_3 + 47U]);

#line 2449
        }
        else
        {

#line 2449
            texIridThick_0 = 0U;

#line 2449
        }
        uint texOccl_0 = uint(kernelContext_56->materials_0[mi_3 + 48U]);
        float occlStrength_0 = kernelContext_56->materials_0[mi_3 + 49U];

        float2 _S702 = float2(1.0f) ;
        float3 _S703 = float3(1.0f) ;
        float3 _S704 = float3(1.0f, 0.5f, 1.0f);

#line 2455
        bool isHairMat_0;

#line 2468
        if(layeredBsdfCompiled_0)
        {

#line 2468
            isHairMat_0 = (matFlags_1 & 8U) != 0U;

#line 2468
        }
        else
        {

#line 2468
            isHairMat_0 = false;

#line 2468
        }

#line 2468
        bool _S705;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0 + texOccl_0) > 0U)
        {

#line 2469
            _S705 = true;

#line 2469
        }
        else
        {

#line 2469
            _S705 = aniso_0 > 9.9999997473787516e-05f;

#line 2469
        }

#line 2469
        bool _S706;

#line 2469
        if(_S705)
        {

#line 2469
            _S706 = true;

#line 2469
        }
        else
        {

#line 2469
            _S706 = isHairMat_0;

#line 2469
        }

#line 2469
        bool _S707;

#line 2469
        bool _S708;

#line 2469
        bool _S709;

#line 2469
        bool _S710;

#line 2469
        bool _S711;

#line 2469
        bool _S712;

#line 2469
        bool _S713;

#line 2469
        bool _S714;

#line 2469
        bool _S715;

#line 2469
        bool useRwSss_0;

#line 2469
        bool _S716;

#line 2469
        bool _S717;

#line 2469
        bool hasHairT_0;

#line 2469
        bool _S718;

#line 2469
        bool hasUvTg_0;

#line 2469
        float texSssMul_0;

#line 2469
        float texIridMul_0;

#line 2469
        float texIridThickVal_0;

#line 2469
        float occlFactor_0;

#line 2469
        float3 albedo_7;

#line 2469
        float3 texEmission_0;

#line 2469
        float3 anisoTexVal_0;

#line 2469
        float3 texSheenColMul_0;

#line 2469
        float3 uvHairT_0;

#line 2469
        float3 n_20;

#line 2469
        float3 uvTg_0;

#line 2469
        float2 texRM_0;

#line 2469
        if(_S706)
        {
            uint _S719 = 8U * i0_4;

#line 2471
            float2 uv0_2 = float2(kernelContext_56->uvs_0[_S719], kernelContext_56->uvs_0[_S719 + 1U]);
            uint _S720 = 8U * i1_1;
            uint _S721 = 8U * i2_1;
            float2 _S722 = float2(kernelContext_56->uvs_0[_S720], kernelContext_56->uvs_0[_S720 + 1U]) - uv0_2;

#line 2474
            float2 _S723 = float2(kernelContext_56->uvs_0[_S721], kernelContext_56->uvs_0[_S721 + 1U]) - uv0_2;

#line 2474
            float2 uv_5 = uv0_2 + float2(b1_2)  * _S722 + float2(b2_2)  * _S723;


            float _S724 = _S722.x;

#line 2477
            float _S725 = _S723.y;

#line 2477
            float _S726 = _S724 * _S725;

#line 2477
            float _S727 = _S722.y;

#line 2477
            float _S728 = _S723.x;

#line 2477
            float uvPerWorld_0 = sqrt(abs(_S726 - _S727 * _S728) / max(length(_S660), 9.99999968265522539e-21f));
            float _S729 = st_2->pathLen_0;

#line 2478
            float _S730 = pf_0(27U, kernelContext_56);

#line 2478
            float footprint_1 = _S729 * _S730 / max(abs(dot(nOut_0, dir_9)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_1 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_56->uvs_0[_S719 + 2U], kernelContext_56->uvs_0[_S719 + 3U]);

#line 2484
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_56->uvs_0[_S720 + 2U], kernelContext_56->uvs_0[_S720 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_56->uvs_0[_S721 + 2U], kernelContext_56->uvs_0[_S721 + 3U]) - u10_0);

#line 2482
                }
                else
                {

#line 2482
                    texRM_0 = uv_5;

#line 2482
                }

#line 2482
                float3 _S731 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_56);

#line 2482
                albedo_7 = albedo_5 * _S731;

#line 2479
            }
            else
            {

#line 2479
                albedo_7 = albedo_5;

#line 2479
            }

#line 2491
            if(texMR_0 > 0U)
            {

#line 2491
                float3 _S732 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2491
                texRM_0 = _S732.yz;

#line 2491
            }
            else
            {

#line 2491
                texRM_0 = _S702;

#line 2491
            }

            if(texEm_0 > 0U)
            {

#line 2493
                float3 _S733 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2493
                texEmission_0 = _S733;

#line 2493
            }
            else
            {

#line 2493
                texEmission_0 = _S703;

#line 2493
            }

            if(layeredBsdfCompiled_0)
            {

#line 2495
                _S707 = k_7 > 0U;

#line 2495
            }
            else
            {

#line 2495
                _S707 = false;

#line 2495
            }

#line 2495
            if(_S707)
            {

#line 2495
                float3 _S734 = sampleTexture_0(k_7 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2495
                anisoTexVal_0 = _S734;

#line 2495
            }
            else
            {

#line 2495
                anisoTexVal_0 = _S704;

#line 2495
            }

            if(layeredBsdfCompiled_0)
            {

#line 2497
                _S708 = texCoat_0 > 0U;

#line 2497
            }
            else
            {

#line 2497
                _S708 = false;

#line 2497
            }

#line 2497
            if(_S708)
            {

#line 2497
                float3 _S735 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2497
                texCoatMul_0 = _S735.x;

#line 2497
            }
            else
            {

#line 2497
                texCoatMul_0 = 1.0f;

#line 2497
            }

            if(layeredBsdfCompiled_0)
            {

#line 2499
                _S709 = texCoatRough_0 > 0U;

#line 2499
            }
            else
            {

#line 2499
                _S709 = false;

#line 2499
            }

#line 2499
            if(_S709)
            {

#line 2499
                float3 _S736 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2499
                texCoatRoughMul_0 = _S736.y;

#line 2499
            }
            else
            {

#line 2499
                texCoatRoughMul_0 = 1.0f;

#line 2499
            }

            if(layeredBsdfCompiled_0)
            {

#line 2501
                _S710 = texSheenCol_0 > 0U;

#line 2501
            }
            else
            {

#line 2501
                _S710 = false;

#line 2501
            }

#line 2501
            if(_S710)
            {

#line 2501
                float3 _S737 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2501
                texSheenColMul_0 = _S737;

#line 2501
            }
            else
            {

#line 2501
                texSheenColMul_0 = _S703;

#line 2501
            }

            if(layeredBsdfCompiled_0)
            {

#line 2503
                _S711 = texSheenRough_0 > 0U;

#line 2503
            }
            else
            {

#line 2503
                _S711 = false;

#line 2503
            }

#line 2503
            if(_S711)
            {

#line 2503
                float3 _S738 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2503
                texSheenRoughMul_0 = _S738.x;

#line 2503
            }
            else
            {

#line 2503
                texSheenRoughMul_0 = 1.0f;

#line 2503
            }

            if(transmissionCompiled_0)
            {

#line 2505
                _S712 = texTrans_0 > 0U;

#line 2505
            }
            else
            {

#line 2505
                _S712 = false;

#line 2505
            }

#line 2505
            if(_S712)
            {

#line 2505
                float3 _S739 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2505
                texTransMul_0 = _S739.x;

#line 2505
            }
            else
            {

#line 2505
                texTransMul_0 = 1.0f;

#line 2505
            }

            if(sssCompiled_0)
            {

#line 2507
                _S713 = texSss_0 > 0U;

#line 2507
            }
            else
            {

#line 2507
                _S713 = false;

#line 2507
            }

#line 2507
            if(_S713)
            {

#line 2507
                float3 _S740 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2507
                texSssMul_0 = _S740.x;

#line 2507
            }
            else
            {

#line 2507
                texSssMul_0 = 1.0f;

#line 2507
            }

            if(layeredBsdfCompiled_0)
            {

#line 2509
                _S714 = texIrid_0 > 0U;

#line 2509
            }
            else
            {

#line 2509
                _S714 = false;

#line 2509
            }

#line 2509
            if(_S714)
            {

#line 2509
                float3 _S741 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2509
                texIridMul_0 = _S741.x;

#line 2509
            }
            else
            {

#line 2509
                texIridMul_0 = 1.0f;

#line 2509
            }

            if(layeredBsdfCompiled_0)
            {

#line 2511
                _S715 = texIridThick_0 > 0U;

#line 2511
            }
            else
            {

#line 2511
                _S715 = false;

#line 2511
            }

#line 2511
            if(_S715)
            {

#line 2511
                float3 _S742 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2511
                texIridThickVal_0 = _S742.y;

#line 2511
            }
            else
            {

#line 2511
                texIridThickVal_0 = 1.0f;

#line 2511
            }

            if(texOccl_0 > 0U)
            {

#line 2513
                float3 _S743 = sampleTexture_0(texOccl_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2513
                occlFactor_0 = mix(1.0f, _S743.x, occlStrength_0);

#line 2513
            }
            else
            {

#line 2513
                occlFactor_0 = 1.0f;

#line 2513
            }

            bool _S744 = texNm_1 > 0U;

#line 2515
            if(_S744)
            {

#line 2515
                useRwSss_0 = true;

#line 2515
            }
            else
            {

#line 2515
                if(layeredBsdfCompiled_0)
                {

#line 2515
                    useRwSss_0 = aniso_0 > 9.9999997473787516e-05f;

#line 2515
                }
                else
                {

#line 2515
                    useRwSss_0 = false;

#line 2515
                }

#line 2515
            }

#line 2515
            if(useRwSss_0)
            {

#line 2515
                _S716 = true;

#line 2515
            }
            else
            {

#line 2515
                _S716 = isHairMat_0;

#line 2515
            }

#line 2515
            if(_S716)
            {

                float det_1 = _S726 - _S728 * _S727;

#line 2518
                float3 _S745 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S725)  - e2_1 * float3(_S727) ) / _S745;
                float3 dPdv_1 = (e2_1 * float3(_S724)  - e1_1 * float3(_S728) ) / _S745;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if(isHairMat_0)
                {

#line 2522
                    _S717 = (abs(det_1)) > 9.99999968265522539e-21f;

#line 2522
                }
                else
                {

#line 2522
                    _S717 = false;

#line 2522
                }

#line 2522
                if(_S717)
                {
                    float3 ht_3 = dPdv_1 - ns_2 * float3(dot(ns_2, dPdv_1)) ;
                    bool _S746 = (dot(ht_3, ht_3)) > 9.99999968265522539e-21f;

#line 2525
                    if(_S746)
                    {

#line 2525
                        uvHairT_0 = normalize(ht_3);

#line 2525
                    }
                    else
                    {

#line 2525
                        uvHairT_0 = _S595;

#line 2525
                    }

#line 2525
                    hasHairT_0 = _S746;

#line 2522
                }
                else
                {

#line 2522
                    hasHairT_0 = false;

#line 2522
                    uvHairT_0 = _S595;

#line 2522
                }

#line 2531
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2531
                    _S718 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2531
                }
                else
                {

#line 2531
                    _S718 = false;

#line 2531
                }

#line 2531
                if(_S718)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S744)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2539
                            n_20 = - bt_2;

#line 2539
                        }
                        else
                        {

#line 2539
                            n_20 = bt_2;

#line 2539
                        }

#line 2539
                        float3 _S747 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_56);

                        float3 nt_1 = _S747 * float3(2.0f)  - float3(1.0f) ;
                        uint _S748 = mi_3 + 14U;

#line 2542
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_56->materials_0[_S748]))  * tg_3 + float3((nt_1.y * kernelContext_56->materials_0[_S748]))  * n_20 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 2543
                            uvTg_0 = ns_4;

#line 2543
                        }
                        else
                        {

#line 2543
                            uvTg_0 = - ns_4;

#line 2543
                        }

#line 2543
                        n_20 = uvTg_0;

#line 2536
                    }
                    else
                    {

#line 2536
                        n_20 = n_19;

#line 2536
                    }

#line 2536
                    hasUvTg_0 = true;

#line 2536
                    uvTg_0 = tg_3;

#line 2531
                }
                else
                {

#line 2531
                    n_20 = n_19;

#line 2531
                    hasUvTg_0 = false;

#line 2531
                    uvTg_0 = _S595;

#line 2531
                }

#line 2515
            }
            else
            {

#line 2515
                n_20 = n_19;

#line 2515
                hasHairT_0 = false;

#line 2515
                uvHairT_0 = _S595;

#line 2515
                hasUvTg_0 = false;

#line 2515
                uvTg_0 = _S595;

#line 2515
            }

#line 2469
        }
        else
        {

#line 2469
            n_20 = n_19;

#line 2469
            texEmission_0 = _S703;

#line 2469
            texRM_0 = _S702;

#line 2469
            texTransMul_0 = 1.0f;

#line 2469
            hasHairT_0 = false;

#line 2469
            uvHairT_0 = _S595;

#line 2469
            texSssMul_0 = 1.0f;

#line 2469
            hasUvTg_0 = false;

#line 2469
            uvTg_0 = _S595;

#line 2469
            anisoTexVal_0 = _S704;

#line 2469
            texCoatMul_0 = 1.0f;

#line 2469
            texCoatRoughMul_0 = 1.0f;

#line 2469
            texSheenColMul_0 = _S703;

#line 2469
            texSheenRoughMul_0 = 1.0f;

#line 2469
            texIridMul_0 = 1.0f;

#line 2469
            texIridThickVal_0 = 1.0f;

#line 2469
            occlFactor_0 = 1.0f;

#line 2469
            albedo_7 = albedo_5;

#line 2469
        }

#line 2550
        float woN_0 = dot(n_20, wo_2);

#line 2550
        float3 n_21;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2551
            n_21 = normalize(n_20 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2551
        }
        else
        {

#line 2551
            n_21 = n_20;

#line 2551
        }


        float3 _S749 = float3(kernelContext_56->materials_0[mi_3 + 3U], kernelContext_56->materials_0[mi_3 + 4U], kernelContext_56->materials_0[mi_3 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2556
            uint _S750 = emitMask_0(_S645, kernelContext_56);

#line 2556
            uint _S751 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_56);

#line 2556
            _S707 = (_S750 & _S751) == 0U;

#line 2556
        }
        else
        {

#line 2556
            _S707 = false;

#line 2556
        }

#line 2556
        float3 le_1;

#line 2556
        if(_S707)
        {

#line 2556
            le_1 = _S595;

#line 2556
        }
        else
        {

#line 2556
            le_1 = _S749;

#line 2556
        }

#line 2556
        float3 _S752 = float3(0.0f) ;

#line 2556
        float hTMax_0;

#line 2556
        uint objMat_4;

        if(any(le_1 > _S752))
        {

            uint eb_0 = kernelContext_56->instances_0[_S646] & 16777215U;

            bool _S753 = eb_0 != 0U;

#line 2563
            if(_S753)
            {
                uint triIdx_1 = eb_0 - 1U + _S649;
                uint e_4 = triIdx_1 * 16U;

                float _S754 = max(abs(_S661), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S754, kernelContext_56->emitters_0[e_4 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2572
                        if(st_2->restir_1)
                        {

#line 2572
                            _S708 = _S684;

#line 2572
                        }
                        else
                        {

#line 2572
                            _S708 = false;

#line 2572
                        }

#line 2572
                        _S708 = !_S708;

#line 2572
                    }
                    else
                    {

#line 2572
                        _S708 = false;

#line 2572
                    }

#line 2572
                    if(_S708)
                    {

#line 2572
                        _S709 = kernelContext_56->params_0[int(111)] > 0U;

#line 2572
                    }
                    else
                    {

#line 2572
                        _S709 = false;

#line 2572
                    }

#line 2572
                    if(_S709)
                    {
                        if(_S754 > 9.9999997473787516e-06f)
                        {

#line 2574
                            _S710 = spHit_0 > 0.0f;

#line 2574
                        }
                        else
                        {

#line 2574
                            _S710 = false;

#line 2574
                        }

#line 2574
                        if(_S710)
                        {

#line 2574
                            float _S755 = lightTreePdf_0(triIdx_1, org_7, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_56);


                            float pl_4 = st_2->prevPTree_0 * _S755 * _S662 * _S662 / (max(kernelContext_56->emitters_0[e_4 + 12U], 1.00000000317107685e-30f) * _S754);
                            float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_4 * pl_4;
                            if(den_1 > 0.0f)
                            {

#line 2579
                                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 2579
                            }
                            else
                            {

#line 2579
                                wB_0 = 1.0f;

#line 2579
                            }

#line 2574
                        }
                        else
                        {

#line 2574
                            wB_0 = 1.0f;

#line 2574
                        }

#line 2572
                    }
                    else
                    {

#line 2584
                        if(st_2->restir_1)
                        {

#line 2584
                            _S710 = _S684;

#line 2584
                        }
                        else
                        {

#line 2584
                            _S710 = false;

#line 2584
                        }

#line 2584
                        if(_S710)
                        {

#line 2584
                            wB_0 = 1.0f;

#line 2584
                        }
                        else
                        {

#line 2584
                            wB_0 = 1.0f - envPickP_0;

#line 2584
                        }

#line 2584
                        float pl_5 = wB_0 * kernelContext_56->emitters_0[e_4 + 13U] * _S662 * _S662 / (kernelContext_56->emitters_0[e_4 + 12U] * _S754);

#line 2584
                        wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_5 * pl_5);

#line 2572
                    }

#line 2570
                }
                else
                {

#line 2570
                    wB_0 = 1.0f;

#line 2570
                }

#line 2560
                float _S756 = wB_0;

#line 2560
                wB_0 = spHit_0;

#line 2560
                hTMax_0 = _S756;


            }
            else
            {

#line 2563
                wB_0 = 1.0f;

#line 2563
                hTMax_0 = 1.0f;

#line 2563
            }

#line 2589
            float3 le_2 = le_1 * float3(wB_0) ;

            if(depth_6 >= 1U)
            {

#line 2591
                _S708 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 2591
            }
            else
            {

#line 2591
                _S708 = false;

#line 2591
            }

#line 2591
            if(_S708)
            {

#line 2591
                _S709 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2591
            }
            else
            {

#line 2591
                _S709 = false;

#line 2591
            }

#line 2591
            if(_S709)
            {
                uint writeHalf_2 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2593
                float _S757 = pf_0(115U, kernelContext_56);
                guideRecord_0(guideGrid_1, writeHalf_2, org_7, dir_9, _S757, lum_0(le_2));

#line 2591
            }

#line 2597
            float3 emitContrib_0 = thr_1 * le_2 * float3(hTMax_0) ;

#line 2597
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, emitContrib_0, kernelContext_56);

            if(alive_0)
            {
                if(_S753)
                {

#line 2601
                    objMat_4 = emitterLightGroup_0(kernelContext_56->emitters_0[(eb_0 - 1U + _S649) * 16U + 15U]);

#line 2601
                }
                else
                {

#line 2601
                    objMat_4 = 0U;

#line 2601
                }

#line 2601
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_56);

#line 2599
            }

#line 2604
            if(_S684)
            {

#line 2604
                _S710 = st_2->gi_0;

#line 2604
            }
            else
            {

#line 2604
                _S710 = false;

#line 2604
            }

#line 2604
            if(_S710)
            {


                uint _S758 = restirScratch_0(pixel_10) + 18U;

#line 2608
                objMat_4 = 0U;
                for(;;)
                {

#line 2609
                    if(objMat_4 < 3U)
                    {
                    }
                    else
                    {

#line 2609
                        break;
                    }

#line 2610
                    float device* _S759 = kernelContext_56->restir_0+(_S758 + objMat_4);

#line 2610
                    *_S759 = *_S759 + emitContrib_0[objMat_4];

#line 2609
                    objMat_4 = objMat_4 + 1U;

#line 2609
                }

#line 2604
            }

#line 2558
        }

#line 2613
        float metallic_4 = kernelContext_56->materials_0[mi_3 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_56->materials_0[mi_3 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2615
            wB_0 = clamp(kernelContext_56->materials_0[mi_3 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2615
        }
        else
        {

#line 2615
            wB_0 = 0.0f;

#line 2615
        }
        float ior_4 = kernelContext_56->materials_0[mi_3 + 9U];

#line 2616
        float hTMax_1;

#line 2616
        float wDistant_0;

#line 2616
        float wEnv_0;

#line 2616
        float pTree_1;

#line 2616
        float pEnvCat_1;

#line 2616
        float pDistant_1;

#line 2616
        float accW_1;

#line 2616
        float3 vAxis_0;

#line 2616
        float3 hContrib_0;

#line 2616
        float3 hDir_0;

#line 2616
        float3 sTr_1;

#line 2616
        uint li_0;

        if(isHairMat_0)
        {


            thread float3 uAxis_0;

            thread float3 wAxis_0;
            if(hasHairT_0)
            {
                float3 _S760 = normalize(uvHairT_0);

#line 2627
                uAxis_0 = _S760;
                float3 vp_1 = n_21 - _S760 * float3(dot(n_21, _S760)) ;
                if((dot(vp_1, vp_1)) > 1.00000001335143196e-10f)
                {

#line 2629
                    vAxis_0 = normalize(vp_1);

#line 2629
                }
                else
                {

#line 2629
                    if((abs(uAxis_0.y)) < 0.89999997615814209f)
                    {

#line 2629
                        ns_2 = float3(0.0f, 1.0f, 0.0f);

#line 2629
                    }
                    else
                    {

#line 2629
                        ns_2 = float3(1.0f, 0.0f, 0.0f);

#line 2629
                    }

#line 2629
                    vAxis_0 = normalize(cross(ns_2, uAxis_0));

#line 2629
                }
                wAxis_0 = cross(uAxis_0, vAxis_0);

#line 2625
            }
            else
            {

#line 2634
                basis_0(n_21, &uAxis_0, &wAxis_0);

#line 2634
                vAxis_0 = n_21;

#line 2625
            }

#line 2637
            float _S761 = dot(wo_2, vAxis_0);

#line 2637
            float _S762 = dot(wo_2, wAxis_0);

#line 2637
            float3 woF_2 = float3(dot(wo_2, uAxis_0), _S761, _S762);
            float _S763 = max(length(float2(_S761, _S762)), 9.9999997473787516e-06f);
            thread HairParams_0 hp_3;
            (&hp_3)->betaM_0 = clamp(rough_1, 0.039999999105930328f, 1.0f);
            float _S764 = clamp(kernelContext_56->materials_0[mi_3 + 54U], 0.039999999105930328f, 1.0f);

#line 2641
            (&hp_3)->betaN_1 = _S764;
            (&hp_3)->ior_0 = max(ior_4, 1.0499999523162842f);
            (&hp_3)->alphaRad_0 = 0.034906584769487381f;
            (&hp_3)->h_15 = clamp(- _S762 / _S763, -0.98000001907348633f, 0.98000001907348633f);
            (&hp_3)->coat_0 = clamp(kernelContext_56->materials_0[mi_3 + 55U], 0.0f, 1.0f);
            (&hp_3)->sigmaA_0 = hairSigmaA_0(albedo_7, kernelContext_56->materials_0[mi_3 + 52U], kernelContext_56->materials_0[mi_3 + 53U], _S764);

#line 2646
            uint _S765 = recvMask_0(_S645, kernelContext_56);

#line 2651
            uint distantCount_1 = kernelContext_56->params_0[int(113)];
            uint treeBase_4 = 2U * emitterCount_1;
            uint packedNH_0 = packOct16_0(n_21);
            float3 nTreeH_0 = unpackOct16_0(packedNH_0);
            if(kernelContext_56->params_0[int(111)] > 0U)
            {

#line 2655
                float _S766 = lightTreeImportance_0(treeBase_4, 0U, hit_1, nTreeH_0, true, kernelContext_56);

#line 2655
                envPickP_0 = _S766;

#line 2655
            }
            else
            {

#line 2655
                envPickP_0 = 0.0f;

#line 2655
            }

            if(distantCount_1 > 0U)
            {

#line 2657
                li_0 = 0U;

#line 2657
                wDistant_0 = 0.0f;

                for(;;)
                {

#line 2659
                    if(li_0 < _S600)
                    {
                    }
                    else
                    {

#line 2659
                        break;
                    }
                    uint o_14 = li_0 * 20U;
                    if(kernelContext_56->lights_0[o_14] != 1U)
                    {

#line 2662
                        alive_0 = true;

#line 2662
                    }
                    else
                    {

#line 2662
                        alive_0 = (kernelContext_56->lights_0[o_14 + 14U] & _S765) == 0U;

#line 2662
                    }

#line 2662
                    if(alive_0)
                    {

#line 2663
                        li_0 = li_0 + 1U;

#line 2659
                        continue;
                    }

#line 2659
                    wDistant_0 = wDistant_0 + lum_0(float3((as_type<float>((kernelContext_56->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_14 + 4U])))) );

#line 2659
                    li_0 = li_0 + 1U;

#line 2659
                }

#line 2657
            }
            else
            {

#line 2657
                wDistant_0 = 0.0f;

#line 2657
            }

#line 2668
            if(hasEnv_0)
            {

#line 2668
                float _S767 = pf_0(112U, kernelContext_56);

#line 2668
                wEnv_0 = max(_S767, 9.9999997473787516e-05f);

#line 2668
            }
            else
            {

#line 2668
                wEnv_0 = 0.0f;

#line 2668
            }
            float wSum_1 = envPickP_0 + wDistant_0 + wEnv_0;



            bool _S768 = wSum_1 > 0.0f;

#line 2673
            if(_S768)
            {
                float pTree_2 = envPickP_0 / wSum_1;
                float pDistant_2 = wDistant_0 / wSum_1;
                float pEnvCat_2 = wEnv_0 / wSum_1;
                bool _S769 = envPickP_0 > 0.0f;

#line 2678
                if(_S769)
                {

#line 2678
                    once_0 = 1U;

#line 2678
                }
                else
                {

#line 2678
                    once_0 = 0U;

#line 2678
                }

#line 2678
                bool _S770 = wDistant_0 > 0.0f;

#line 2678
                if(_S770)
                {

#line 2678
                    k_7 = 1U;

#line 2678
                }
                else
                {

#line 2678
                    k_7 = 0U;

#line 2678
                }

#line 2678
                uint _S771 = once_0 + k_7;

#line 2678
                bool _S772 = wEnv_0 > 0.0f;

#line 2678
                if(_S772)
                {

#line 2678
                    once_0 = 1U;

#line 2678
                }
                else
                {

#line 2678
                    once_0 = 0U;

#line 2678
                }

#line 2678
                uint nActive_1 = _S771 + once_0;
                if(nActive_1 > 1U)
                {

                    float freeMass_1 = 1.0f - 0.15000000596046448f * float(nActive_1);
                    if(_S769)
                    {

#line 2683
                        envPickP_0 = 0.15000000596046448f + freeMass_1 * pTree_2;

#line 2683
                    }
                    else
                    {

#line 2683
                        envPickP_0 = 0.0f;

#line 2683
                    }
                    if(_S770)
                    {

#line 2684
                        b1_2 = 0.15000000596046448f + freeMass_1 * pDistant_2;

#line 2684
                    }
                    else
                    {

#line 2684
                        b1_2 = 0.0f;

#line 2684
                    }
                    if(_S772)
                    {

#line 2685
                        b2_2 = 0.15000000596046448f + freeMass_1 * pEnvCat_2;

#line 2685
                    }
                    else
                    {

#line 2685
                        b2_2 = 0.0f;

#line 2685
                    }

#line 2685
                    pTree_1 = envPickP_0;

#line 2685
                    pEnvCat_1 = b2_2;

#line 2685
                    pDistant_1 = b1_2;

#line 2679
                }
                else
                {

#line 2679
                    pTree_1 = pTree_2;

#line 2679
                    pEnvCat_1 = pEnvCat_2;

#line 2679
                    pDistant_1 = pDistant_2;

#line 2679
                }

#line 2673
            }
            else
            {

#line 2673
                pTree_1 = 0.0f;

#line 2673
                pEnvCat_1 = 0.0f;

#line 2673
                pDistant_1 = 0.0f;

#line 2673
            }

#line 2688
            st_2->prevN_0 = packedNH_0;
            st_2->prevPTree_0 = pTree_1;
            st_2->prevPEnv_0 = pEnvCat_1;
            st_2->prevTransmissive_0 = true;

            if(_S768)
            {
                float chooseCat_1 = Rng_next_0(&rng_6);

#line 2701
                if(chooseCat_1 < pTree_1)
                {
                    thread uint taggedId_2 = 0U;
                    thread float leafPdf_1 = 0.0f;
                    float _S773 = Rng_next_0(&rng_6);

#line 2705
                    bool _S774 = lightTreeSample_0(treeBase_4, hit_1, nTreeH_0, true, _S773, &taggedId_2, &leafPdf_1, kernelContext_56);

#line 2705
                    if(_S774)
                    {

#line 2705
                        alive_0 = leafPdf_1 > 0.0f;

#line 2705
                    }
                    else
                    {

#line 2705
                        alive_0 = false;

#line 2705
                    }

#line 2705
                    if(alive_0)
                    {
                        float selPdf_1 = pTree_1 * leafPdf_1;
                        if((taggedId_2 & 2147483648U) != 0U)
                        {

                            uint o_15 = (taggedId_2 & 2147483647U) * 20U;
                            if((kernelContext_56->lights_0[o_15 + 14U] & _S765) != 0U)
                            {
                                float3 col_2 = float3((as_type<float>((kernelContext_56->lights_0[o_15 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_15 + 4U])))) ;

                                float3 toL_3 = float3((as_type<float>((kernelContext_56->lights_0[o_15 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 7U])))) - hit_1;
                                float _S775 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                                float dist_7 = sqrt(_S775);
                                float3 wi_11 = toL_3 / float3(dist_7) ;

                                if(kernelContext_56->lights_0[o_15] == 2U)
                                {

                                    float ang_1 = saturate(dot(- wi_11, float3((as_type<float>((kernelContext_56->lights_0[o_15 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 10U]))))) * (as_type<float>((kernelContext_56->lights_0[o_15 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_15 + 12U]))));

#line 2724
                                    hTMax_0 = ang_1 * ang_1;

#line 2721
                                }
                                else
                                {

#line 2721
                                    hTMax_0 = 1.0f;

#line 2721
                                }

#line 2721
                                float _S776 = iesFactor_0(kernelContext_56->lights_0[o_15 + 15U], - wi_11, kernelContext_56);

#line 2727
                                float atten_1 = hTMax_0 * _S776;
                                bool _S777 = atten_1 > 0.0f;

#line 2728
                                if(_S777)
                                {
                                    float3 wiF_2 = float3(dot(wi_11, uAxis_0), dot(wi_11, vAxis_0), dot(wi_11, wAxis_0));

#line 2730
                                    thread HairParams_0 _S778 = hp_3;
                                    thread float bPdf_0;

#line 2731
                                    float3 _S779 = evalHairBsdf_0(&_S778, woF_2, wiF_2, &bPdf_0);


                                    float _S780 = dist_7 * 0.99900001287460327f;

#line 2734
                                    hContrib_0 = thr_1 * _S779 * col_2 * float3((atten_1 / (_S775 * selPdf_1))) ;

#line 2734
                                    hDir_0 = wi_11;

#line 2734
                                    hTMax_1 = _S780;

#line 2728
                                }
                                else
                                {

#line 2728
                                    hContrib_0 = _S595;

#line 2728
                                    hDir_0 = _S595;

#line 2728
                                    hTMax_1 = 0.0f;

#line 2728
                                }

#line 2728
                                alive_0 = _S777;

#line 2728
                                hTMax_0 = hTMax_1;

#line 2712
                            }
                            else
                            {

#line 2712
                                alive_0 = false;

#line 2712
                                hContrib_0 = _S595;

#line 2712
                                hDir_0 = _S595;

#line 2712
                                hTMax_0 = 0.0f;

#line 2712
                            }

#line 2708
                        }
                        else
                        {

#line 2742
                            uint e_5 = taggedId_2 * 16U;
                            if(((as_type<uint>((kernelContext_56->emitters_0[e_5 + 14U]))) & _S765) != 0U)
                            {
                                float3 a_13 = float3(kernelContext_56->emitters_0[e_5], kernelContext_56->emitters_0[e_5 + 1U], kernelContext_56->emitters_0[e_5 + 2U]);
                                float3 b_8 = float3(kernelContext_56->emitters_0[e_5 + 3U], kernelContext_56->emitters_0[e_5 + 4U], kernelContext_56->emitters_0[e_5 + 5U]);
                                float3 c_16 = float3(kernelContext_56->emitters_0[e_5 + 6U], kernelContext_56->emitters_0[e_5 + 7U], kernelContext_56->emitters_0[e_5 + 8U]);
                                float _S781 = Rng_next_0(&rng_6);

#line 2748
                                float su_2 = sqrt(_S781);
                                float sv_1 = Rng_next_0(&rng_6);


                                float3 toL_4 = a_13 * float3((1.0f - su_2))  + b_8 * float3((su_2 * (1.0f - sv_1)))  + c_16 * float3((su_2 * sv_1))  - hit_1;
                                float d2_2 = dot(toL_4, toL_4);
                                float dist_8 = sqrt(max(d2_2, 9.999999960041972e-13f));
                                float3 wi_12 = toL_4 / float3(dist_8) ;
                                float cosl_2 = abs(dot(normalize(cross(b_8 - a_13, c_16 - a_13)), - wi_12));
                                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_56->emitters_0[e_5 + 15U]);
                                if(cosl_2 > 9.9999997473787516e-05f)
                                {

#line 2758
                                    alive_0 = sp_2 > 0.0f;

#line 2758
                                }
                                else
                                {

#line 2758
                                    alive_0 = false;

#line 2758
                                }

#line 2758
                                if(alive_0)
                                {

                                    float pl_6 = selPdf_1 * d2_2 / (max(kernelContext_56->emitters_0[e_5 + 12U], 9.999999960041972e-13f) * cosl_2);
                                    float3 wiF_3 = float3(dot(wi_12, uAxis_0), dot(wi_12, vAxis_0), dot(wi_12, wAxis_0));

#line 2762
                                    thread HairParams_0 _S782 = hp_3;
                                    thread float bPdf_1;

#line 2763
                                    float3 _S783 = evalHairBsdf_0(&_S782, woF_2, wiF_3, &bPdf_1);

                                    float _S784 = pl_6 * pl_6;


                                    float _S785 = dist_8 * 0.99900001287460327f;

#line 2768
                                    hContrib_0 = thr_1 * _S783 * (float3(kernelContext_56->emitters_0[e_5 + 9U], kernelContext_56->emitters_0[e_5 + 10U], kernelContext_56->emitters_0[e_5 + 11U]) * float3(sp_2) ) * float3((_S784 / max(_S784 + bPdf_1 * bPdf_1, 1.00000000317107685e-30f) / max(pl_6, 1.00000000317107685e-30f))) ;

#line 2768
                                    hDir_0 = wi_12;

#line 2768
                                    hTMax_0 = _S785;

#line 2758
                                }
                                else
                                {

#line 2758
                                    hContrib_0 = _S595;

#line 2758
                                    hDir_0 = _S595;

#line 2758
                                    hTMax_0 = 0.0f;

#line 2758
                                }

#line 2743
                            }
                            else
                            {

#line 2743
                                alive_0 = false;

#line 2743
                                hContrib_0 = _S595;

#line 2743
                                hDir_0 = _S595;

#line 2743
                                hTMax_0 = 0.0f;

#line 2743
                            }

#line 2708
                        }

#line 2705
                    }
                    else
                    {

#line 2705
                        alive_0 = false;

#line 2705
                        hContrib_0 = _S595;

#line 2705
                        hDir_0 = _S595;

#line 2705
                        hTMax_0 = 0.0f;

#line 2705
                    }

#line 2701
                }
                else
                {

#line 2776
                    if(chooseCat_1 < (pTree_1 + pDistant_1))
                    {

#line 2776
                        alive_0 = wDistant_0 > 0.0f;

#line 2776
                    }
                    else
                    {

#line 2776
                        alive_0 = false;

#line 2776
                    }

#line 2776
                    if(alive_0)
                    {
                        float _S786 = Rng_next_0(&rng_6);

#line 2778
                        float _S787 = _S786 * wDistant_0;

#line 2778
                        li_0 = 0U;

#line 2778
                        accW_1 = 0.0f;

                        for(;;)
                        {

#line 2780
                            if(li_0 < _S600)
                            {
                            }
                            else
                            {

#line 2780
                                alive_0 = false;

#line 2780
                                hContrib_0 = _S595;

#line 2780
                                hDir_0 = _S595;

#line 2780
                                hTMax_0 = 0.0f;

#line 2780
                                break;
                            }
                            uint o_16 = li_0 * 20U;
                            if(kernelContext_56->lights_0[o_16] != 1U)
                            {

#line 2783
                                alive_0 = true;

#line 2783
                            }
                            else
                            {

#line 2783
                                alive_0 = (kernelContext_56->lights_0[o_16 + 14U] & _S765) == 0U;

#line 2783
                            }

#line 2783
                            if(alive_0)
                            {

#line 2784
                                li_0 = li_0 + 1U;

#line 2780
                                continue;
                            }



                            float3 col_3 = float3((as_type<float>((kernelContext_56->lights_0[o_16 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_16 + 4U])))) ;
                            float wl_1 = lum_0(col_3);
                            float accW_2 = accW_1 + wl_1;
                            if(_S787 <= accW_2)
                            {

#line 2788
                                _S594 = true;

#line 2788
                            }
                            else
                            {

#line 2788
                                _S594 = (li_0 + 1U) == _S600;

#line 2788
                            }

#line 2788
                            if(_S594)
                            {
                                float3 wi_13 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_16 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 7U])))));
                                float pPick_0 = pDistant_1 * (wl_1 / max(wDistant_0, 1.00000000317107685e-30f));
                                float3 wiF_4 = float3(dot(wi_13, uAxis_0), dot(wi_13, vAxis_0), dot(wi_13, wAxis_0));

#line 2792
                                thread HairParams_0 _S788 = hp_3;
                                thread float bPdf_2;

#line 2793
                                float3 _S789 = evalHairBsdf_0(&_S788, woF_2, wiF_4, &bPdf_2);



                                float3 _S790 = thr_1 * _S789 * col_3 / float3(max(pPick_0, 1.00000000317107685e-30f)) ;

#line 2797
                                alive_0 = true;

#line 2797
                                hContrib_0 = _S790;

#line 2797
                                hDir_0 = wi_13;

#line 2797
                                hTMax_0 = 1.00000001504746622e+30f;

                                break;
                            }

#line 2799
                            accW_1 = accW_2;

#line 2780
                            li_0 = li_0 + 1U;

#line 2780
                        }

#line 2776
                    }
                    else
                    {

#line 2803
                        if(hasEnv_0)
                        {

#line 2803
                            alive_0 = pEnvCat_1 > 0.0f;

#line 2803
                        }
                        else
                        {

#line 2803
                            alive_0 = false;

#line 2803
                        }

#line 2803
                        if(alive_0)
                        {


                            float _S791 = Rng_next_0(&rng_6);

#line 2807
                            float _S792 = Rng_next_0(&rng_6);

#line 2807
                            float _S793 = Rng_next_0(&rng_6);

#line 2807
                            float _S794 = Rng_next_0(&rng_6);

#line 2805
                            thread float pdfE_1;
                            thread float3 leE_1;

#line 2806
                            float3 _S795 = envSample_0(_S791, _S792, _S793, _S794, &pdfE_1, &leE_1, kernelContext_56);

                            float pl_7 = pEnvCat_1 * pdfE_1;
                            bool _S796 = pl_7 > 9.999999960041972e-13f;

#line 2809
                            if(_S796)
                            {
                                float3 wiF_5 = float3(dot(_S795, uAxis_0), dot(_S795, vAxis_0), dot(_S795, wAxis_0));

#line 2811
                                thread HairParams_0 _S797 = hp_3;
                                thread float bPdf_3;

#line 2812
                                float3 _S798 = evalHairBsdf_0(&_S797, woF_2, wiF_5, &bPdf_3);

                                float _S799 = pl_7 * pl_7;

#line 2814
                                hContrib_0 = thr_1 * _S798 * leE_1 * float3((_S799 / max(_S799 + bPdf_3 * bPdf_3, 1.00000000317107685e-30f) / pl_7)) ;

#line 2814
                                hDir_0 = _S795;

#line 2814
                                hTMax_0 = 1.00000001504746622e+30f;

#line 2809
                            }
                            else
                            {

#line 2809
                                hContrib_0 = _S595;

#line 2809
                                hDir_0 = _S595;

#line 2809
                                hTMax_0 = 0.0f;

#line 2809
                            }

#line 2809
                            alive_0 = _S796;

#line 2803
                        }
                        else
                        {

#line 2803
                            alive_0 = false;

#line 2803
                            hContrib_0 = _S595;

#line 2803
                            hDir_0 = _S595;

#line 2803
                            hTMax_0 = 0.0f;

#line 2803
                        }

#line 2776
                    }

#line 2701
                }

#line 2822
                if(alive_0)
                {

#line 2822
                    alive_0 = any(hContrib_0 > _S752);

#line 2822
                }
                else
                {

#line 2822
                    alive_0 = false;

#line 2822
                }

#line 2822
                if(alive_0)
                {
                    if((dot(hDir_0, envCol_0)) >= 0.0f)
                    {

#line 2824
                        envPickP_0 = 0.00019999999494757503f;

#line 2824
                    }
                    else
                    {

#line 2824
                        envPickP_0 = -0.00019999999494757503f;

#line 2824
                    }

#line 2824
                    float3 hOrg_0 = hit_1 + envCol_0 * float3(envPickP_0) ;
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_6 = hOrg_0;
                        shadowOut_0->tmax_2 = hTMax_0;
                        shadowOut_0->dir_8 = hDir_0;

#line 2830
                        float3 _S800 = clampIndirect_0(depth_6, hContrib_0, kernelContext_56);
                        shadowOut_0->contrib_2 = _S800;

#line 2825
                    }
                    else
                    {

#line 2825
                        float3 _S801 = shadowTransmittance_0(hOrg_0, hDir_0, hTMax_0, kernelContext_56);

#line 2837
                        if(volumesCompiled_0)
                        {

#line 2837
                            alive_0 = kernelContext_56->params_0[int(116)] > 0U;

#line 2837
                        }
                        else
                        {

#line 2837
                            alive_0 = false;

#line 2837
                        }

#line 2837
                        if(alive_0)
                        {

#line 2837
                            alive_0 = any(_S801 > _S752);

#line 2837
                        }
                        else
                        {

#line 2837
                            alive_0 = false;

#line 2837
                        }

#line 2837
                        if(alive_0)
                        {

#line 2838
                            float _S802 = volumeRatioTransmittanceAll_0(sceneExt_8, kernelContext_56->params_0[int(116)], kernelContext_56->params_0[int(117)], hOrg_0, hDir_0, hTMax_0, &(&rng_6)->state_1);

#line 2838
                            sTr_1 = _S801 * float3(_S802) ;

#line 2837
                        }
                        else
                        {

#line 2837
                            sTr_1 = _S801;

#line 2837
                        }


                        if(any(sTr_1 > _S752))
                        {

#line 2840
                            float3 _S803 = clampIndirect_0(depth_6, hContrib_0 * sTr_1, kernelContext_56);

#line 2840
                            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S803, kernelContext_56);

#line 2840
                        }

#line 2825
                    }

#line 2822
                }

#line 2693
            }

#line 2850
            float _S804 = Rng_next_0(&rng_6);

#line 2850
            float _S805 = Rng_next_0(&rng_6);

#line 2850
            float _S806 = Rng_next_0(&rng_6);

#line 2850
            float _S807 = Rng_next_0(&rng_6);

#line 2850
            thread HairParams_0 _S808 = hp_3;

#line 2847
            thread float hairPdf_0;
            thread float3 hairW_0;
            thread int pSel_3;

#line 2849
            float3 _S809 = sampleHairBsdf_0(&_S808, woF_2, _S804, _S805, _S806, _S807, &hairPdf_0, &hairW_0, &pSel_3);

            float3 wiW_0 = normalize(float3(_S809.x)  * uAxis_0 + float3(_S809.y)  * vAxis_0 + float3(_S809.z)  * wAxis_0);
            float3 thr_3 = thr_1 * hairW_0;

            if(depth_6 >= (kernelContext_56->params_0)[int(82)])
            {
                float pr_2 = clamp(max(thr_3.x, max(thr_3.y, thr_3.z)), 0.05000000074505806f, 0.94999998807907104f);
                float _S810 = Rng_next_0(&rng_6);

#line 2857
                if(_S810 >= pr_2)
                {

#line 2857
                    alive_0 = false;

#line 2857
                    thr_1 = thr_3;


                    break;
                }

#line 2860
                thr_1 = thr_3 / float3(pr_2) ;

#line 2854
            }
            else
            {

#line 2854
                thr_1 = thr_3;

#line 2854
            }

#line 2865
            if((dot(wiW_0, envCol_0)) >= 0.0f)
            {

#line 2865
                envPickP_0 = 0.00019999999494757503f;

#line 2865
            }
            else
            {

#line 2865
                envPickP_0 = -0.00019999999494757503f;

#line 2865
            }

#line 2865
            st_2->org_0 = hit_1 + envCol_0 * float3(envPickP_0) ;
            st_2->dir_0 = wiW_0;
            st_2->thr_0 = thr_1;
            st_2->rng_0 = (&rng_6)->state_1;
            st_2->qPrev_0 = hairPdf_0;
            st_2->misPrev_0 = true;
            if(pSel_3 == int(0))
            {

#line 2871
                cls_4 = 1U;

#line 2871
            }
            else
            {

#line 2871
                cls_4 = 2U;

#line 2871
            }

#line 2871
            st_2->cls_0 = cls_4;
            st_2->prevInst_0 = _S645 + 1U;
            return true;
        }
        if(transmissionCompiled_0)
        {

#line 2875
            hTMax_0 = kernelContext_56->materials_0[mi_3 + 21U];

#line 2875
        }
        else
        {

#line 2875
            hTMax_0 = 0.0f;

#line 2875
        }
        if(transmissionCompiled_0)
        {

#line 2876
            _S708 = hTMax_0 > 0.0f;

#line 2876
        }
        else
        {

#line 2876
            _S708 = false;

#line 2876
        }

#line 2876
        if(_S708)
        {

#line 2876
            _S709 = wB_0 > 0.0f;

#line 2876
        }
        else
        {

#line 2876
            _S709 = false;

#line 2876
        }

#line 2876
        float lambda_2;

#line 2876
        if(_S709)
        {

#line 2882
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_56->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_4 = thr_1 * spectralWeight_0(lambda_3);

#line 2887
                hTMax_1 = lambda_3;

#line 2887
                vAxis_0 = thr_4;

#line 2882
            }
            else
            {

#line 2882
                hTMax_1 = lambda_1;

#line 2882
                vAxis_0 = thr_1;

#line 2882
            }

#line 2000
            float _S811 = hTMax_1;

#line 2000
            hTMax_1 = dispersiveIor_0(ior_4, hTMax_0, hTMax_1);

#line 2000
            lambda_2 = _S811;

#line 2876
        }
        else
        {

#line 2876
            hTMax_1 = ior_4;

#line 2876
            lambda_2 = lambda_1;

#line 2876
            vAxis_0 = thr_1;

#line 2876
        }

#line 2893
        if(_S684)
        {

#line 2893
            _S710 = st_2->gi_0;

#line 2893
        }
        else
        {

#line 2893
            _S710 = false;

#line 2893
        }

#line 2893
        if(_S710)
        {

#line 2893
            _S711 = wB_0 > 0.0f;

#line 2893
        }
        else
        {

#line 2893
            _S711 = false;

#line 2893
        }

#line 2893
        if(_S711)
        {

#line 2894
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2893
        }

        float _S812 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2895
        float eta_4;
        if(outside_1)
        {

#line 2896
            eta_4 = hTMax_1;

#line 2896
        }
        else
        {

#line 2896
            eta_4 = 1.0f / hTMax_1;

#line 2896
        }

#line 2896
        float sss_0;

        if(sssCompiled_0)
        {

#line 2898
            sss_0 = clamp(kernelContext_56->materials_0[mi_3 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2898
        }
        else
        {

#line 2898
            sss_0 = 0.0f;

#line 2898
        }
        if(sssCompiled_0)
        {

#line 2899
            hContrib_0 = float3(kernelContext_56->materials_0[mi_3 + 25U], kernelContext_56->materials_0[mi_3 + 26U], kernelContext_56->materials_0[mi_3 + 27U]);

#line 2899
        }
        else
        {

#line 2899
            hContrib_0 = _S595;

#line 2899
        }
        float _S813 = max(hContrib_0.x, max(hContrib_0.y, hContrib_0.z));
        if(sssCompiled_0)
        {

#line 2901
            _S712 = outside_1;

#line 2901
        }
        else
        {

#line 2901
            _S712 = false;

#line 2901
        }

#line 2901
        if(_S712)
        {

#line 2901
            _S713 = sss_0 > 0.0010000000474974513f;

#line 2901
        }
        else
        {

#line 2901
            _S713 = false;

#line 2901
        }

#line 2901
        if(_S713)
        {

#line 2901
            _S714 = _S813 > 9.9999997473787516e-06f;

#line 2901
        }
        else
        {

#line 2901
            _S714 = false;

#line 2901
        }

#line 2901
        if(_S714)
        {

#line 2901
            _S715 = metallic_4 < 0.99900001287460327f;

#line 2901
        }
        else
        {

#line 2901
            _S715 = false;

#line 2901
        }

#line 2901
        if(_S715)
        {

#line 2901
            useRwSss_0 = wB_0 < 0.99900001287460327f;

#line 2901
        }
        else
        {

#line 2901
            useRwSss_0 = false;

#line 2901
        }

#line 2901
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2902
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2902
        }
        else
        {

#line 2902
            sssEff_0 = 0.0f;

#line 2902
        }

        thread float3 T_2;

#line 2904
        thread float3 B_2;


        if(layeredBsdfCompiled_0)
        {

#line 2907
            _S716 = aniso_0 > 9.9999997473787516e-05f;

#line 2907
        }
        else
        {

#line 2907
            _S716 = false;

#line 2907
        }

#line 2907
        float alphaX_1;

#line 2907
        float2 qLobe_0;

#line 2907
        if(_S716)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_21 * float3(dot(n_21, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S814 = normalize(tg_4);

#line 2914
                    T_2 = _S814;
                    B_2 = cross(n_21, _S814);

#line 2912
                }
                else
                {

#line 2919
                    basis_0(n_21, &T_2, &B_2);

#line 2912
                }

#line 2909
            }
            else
            {

#line 2924
                basis_0(n_21, &T_2, &B_2);

#line 2909
            }

#line 2926
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S815 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S816 = mapDir_1.x;

#line 2936
                    float _S817 = mapDir_1.y;

#line 2936
                    qLobe_0 = float2(cs_1 * _S816 - sn_0 * _S817, sn_0 * _S816 + cs_1 * _S817);

#line 2933
                }
                else
                {

#line 2933
                    qLobe_0 = _S815;

#line 2933
                }

#line 2933
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2929
            }
            else
            {

#line 2929
                qLobe_0 = _S815;

#line 2929
                alphaX_1 = aniso_0;

#line 2929
            }

#line 2940
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_21, tRot_0);

#line 2942
            alphaX_1 = max(mix(_S812, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2907
        }
        else
        {

#line 2948
            basis_0(n_21, &T_2, &B_2);

#line 2948
            alphaX_1 = _S812;

#line 2907
        }

#line 2950
        float _S818 = max(dot(wo_2, n_21), 9.9999997473787516e-05f);

#line 2950
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S818);
        float fSel_1 = fresnelDielectric_0(_S818, hTMax_1);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_4 = albedo_7;
        (&surf_3)->metallic_3 = metallic_4;
        (&surf_3)->alpha_5 = _S812;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S812;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_3 = hTMax_1;
        (&surf_3)->eta_3 = eta_4;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S812 * _S812));
        if(kernelContext_56->params_0[int(29)] != 0U)
        {

#line 2963
            _S717 = wB_0 < 1.0f;

#line 2963
        }
        else
        {

#line 2963
            _S717 = false;

#line 2963
        }

#line 2963
        float _S819;
        if(_S717)
        {

#line 2964
            float _S820 = ggxAlbedo_0(_S818, alphaEff_0, kernelContext_56);

#line 2964
            _S819 = fSel_1 * _S820;

#line 2964
        }
        else
        {

#line 2964
            _S819 = fSel_1;

#line 2964
        }

#line 2963
        (&surf_3)->fSelEval_0 = _S819;

#line 2968
        (&surf_3)->tComp_0 = 1.0f;
        if(transmissionCompiled_0)
        {

#line 2969
            _S718 = kernelContext_56->params_0[int(29)] != 0U;

#line 2969
        }
        else
        {

#line 2969
            _S718 = false;

#line 2969
        }

#line 2969
        bool _S821;

#line 2969
        if(_S718)
        {

#line 2969
            _S821 = wB_0 > 0.0f;

#line 2969
        }
        else
        {

#line 2969
            _S821 = false;

#line 2969
        }

#line 2969
        bool _S822;

#line 2969
        if(_S821)
        {

#line 2969
            _S822 = rough_1 > 0.0f;

#line 2969
        }
        else
        {

#line 2969
            _S822 = false;

#line 2969
        }

#line 2969
        if(_S822)
        {

#line 2969
            float _S823 = dielectricAlbedo_0(_S818, rough_1, hTMax_1, outside_1, kernelContext_56);
            (&surf_3)->tComp_0 = 1.0f / max(_S823, 0.10000000149011612f);

#line 2969
        }

#line 2969
        bool _S824;

#line 2969
        bool _S825;

#line 2969
        bool _S826;

#line 2969
        float coatF_0;

#line 2969
        float aoIndirect_0;

#line 2969
        float metallic_5;

#line 2969
        float transmission_2;

#line 2969
        float fSel_2;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2975
                coatF_0 = clamp(kernelContext_56->materials_0[mi_3 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2975
            }
            else
            {

#line 2975
                coatF_0 = 0.0f;

#line 2975
            }

#line 2975
            (&surf_3)->coat_1 = coatF_0;
            float coatR_0 = clamp(kernelContext_56->materials_0[mi_3 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S818, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_56->params_0[int(29)] != 0U)
            {

#line 2980
                _S824 = ((&surf_3)->coat_1) > 0.0f;

#line 2980
            }
            else
            {

#line 2980
                _S824 = false;

#line 2980
            }
            if(_S824)
            {

#line 2981
                float _S827 = ggxAlbedo_0(_S818, (&surf_3)->coatAlpha_0, kernelContext_56);

#line 2981
                aoIndirect_0 = (&surf_3)->coatP_0 * _S827;

#line 2981
            }
            else
            {

#line 2981
                aoIndirect_0 = (&surf_3)->coatP_0;

#line 2981
            }

#line 2980
            (&surf_3)->coatAtten_0 = aoIndirect_0;


            if(outside_1)
            {

#line 2983
                hDir_0 = float3(kernelContext_56->materials_0[mi_3 + 18U], kernelContext_56->materials_0[mi_3 + 19U], kernelContext_56->materials_0[mi_3 + 20U]) * texSheenColMul_0;

#line 2983
            }
            else
            {

#line 2983
                hDir_0 = _S595;

#line 2983
            }

#line 2983
            (&surf_3)->sheenColor_0 = hDir_0;
            float _S828 = max(hDir_0.x, max(hDir_0.y, hDir_0.z));
            float _S829 = max(kernelContext_56->materials_0[mi_3 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S829 * _S829;
            if(_S828 > 0.0f)
            {

#line 2987
                float _S830 = sheenAlbedo_0(_S818, _S829, kernelContext_56);

#line 2987
                metallic_5 = _S828 * _S830;

#line 2987
            }
            else
            {

#line 2987
                metallic_5 = 0.0f;

#line 2987
            }

#line 2987
            (&surf_3)->sheenP_0 = metallic_5;
            if(outside_1)
            {

#line 2988
                transmission_2 = clamp(kernelContext_56->materials_0[mi_3 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 2988
            }
            else
            {

#line 2988
                transmission_2 = 0.0f;

#line 2988
            }

#line 2988
            (&surf_3)->iridescence_0 = transmission_2;
            (&surf_3)->iridescenceIor_0 = max(kernelContext_56->materials_0[mi_3 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_56->materials_0[mi_3 + 44U], kernelContext_56->materials_0[mi_3 + 45U], texIridThickVal_0);
            if(transmission_2 > 0.0f)
            {

#line 2991
                _S825 = metallic_4 < 1.0f;

#line 2991
            }
            else
            {

#line 2991
                _S825 = false;

#line 2991
            }

#line 2991
            if(_S825)
            {

#line 2991
                _S826 = wB_0 < 1.0f;

#line 2991
            }
            else
            {

#line 2991
                _S826 = false;

#line 2991
            }

#line 2991
            if(_S826)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S818, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 0.0f, albedo_7);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_56->params_0[int(29)] != 0U)
                {

#line 2997
                    float _S831 = ggxAlbedo_0(_S818, alphaEff_0, kernelContext_56);

#line 2997
                    fSel_2 = fSel_3 * _S831;

#line 2997
                }
                else
                {

#line 2997
                    fSel_2 = fSel_3;

#line 2997
                }

#line 2997
                (&surf_3)->fSelEval_0 = fSel_2;

#line 2997
                fSel_2 = fSel_3;

#line 2991
            }
            else
            {

#line 2991
                fSel_2 = fSel_1;

#line 2991
            }

#line 2991
            coatF_0 = coatF_1;

#line 2972
        }
        else
        {

#line 3002
            (&surf_3)->coat_1 = 0.0f;
            (&surf_3)->coatAlpha_0 = 1.0f;
            (&surf_3)->coatP_0 = 0.0f;
            (&surf_3)->coatAtten_0 = 0.0f;
            (&surf_3)->sheenColor_0 = _S595;
            (&surf_3)->sheenAlpha_0 = 1.0f;
            (&surf_3)->sheenP_0 = 0.0f;
            (&surf_3)->iridescence_0 = 0.0f;
            (&surf_3)->iridescenceIor_0 = 1.2999999523162842f;
            (&surf_3)->iridescenceThickness_0 = 0.0f;

#line 3011
            fSel_2 = fSel_1;

#line 3011
            coatF_0 = 0.039999999105930328f;

#line 2972
        }

#line 3016
        bool _S832 = depth_6 >= 1U;

#line 3016
        if(_S832)
        {

#line 3016
            aoIndirect_0 = occlFactor_0;

#line 3016
        }
        else
        {

#line 3016
            aoIndirect_0 = 1.0f;

#line 3016
        }

#line 3023
        if(sssCompiled_0)
        {

#line 3023
            _S824 = sssEff_0 > 0.0f;

#line 3023
        }
        else
        {

#line 3023
            _S824 = false;

#line 3023
        }

#line 3023
        float pSssBranch_0;

#line 3023
        float diffSurfaceShare_0;

#line 3023
        float neeSurfaceScale_0;

#line 3023
        float fSel_4;

#line 3023
        float3 n_22;

#line 3023
        float3 woL_8;

#line 3023
        float3 ng_2;

#line 3023
        float3 hit_2;

#line 3023
        float3 thr_5;

#line 3023
        float3 albedo_8;

#line 3023
        if(_S824)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_4) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S833 = Rng_next_0(&rng_6);

#line 3027
            if(_S833 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 3029
                thread float3 ngExit_1;

#line 3029
                thread float3 nExit_1;

#line 3029
                thread float3 rwThr_1;

#line 3029
                bool _S834 = randomWalkSss_0(_S645, hit_1, envCol_0, albedo_7, hContrib_0, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_56);
                if(!_S834)
                {

#line 3030
                    lambda_1 = lambda_2;

#line 3030
                    alive_0 = false;

#line 3030
                    thr_1 = vAxis_0;
                    break;
                }


                float3 _S835 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S836 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_6 = vAxis_0 * rwThr_1;

#line 3043
                (&surf_3)->albedo_4 = _S703;
                (&surf_3)->metallic_3 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_1 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S595;
                (&surf_3)->iridescence_0 = 0.0f;

#line 3053
                metallic_5 = 0.0f;

#line 3053
                transmission_2 = 0.0f;

#line 3053
                hDir_0 = _S835;

#line 3053
                n_22 = nExit_1;

#line 3053
                woL_8 = _S836;

#line 3053
                pSssBranch_0 = 0.0f;

#line 3053
                diffSurfaceShare_0 = aoIndirect_0;

#line 3053
                neeSurfaceScale_0 = 1.0f;

#line 3053
                ng_2 = ngExit_1;

#line 3053
                hit_2 = pExit_1;

#line 3053
                fSel_4 = 0.0f;

#line 3053
                thr_5 = thr_6;

#line 3053
                albedo_8 = _S703;

#line 3027
            }
            else
            {

#line 3058
                float _S837 = 1.0f - sssEff_0;
                float _S838 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 3059
                metallic_5 = metallic_4;

#line 3059
                transmission_2 = wB_0;

#line 3059
                hDir_0 = p_31;

#line 3059
                n_22 = n_21;

#line 3059
                woL_8 = woL_7;

#line 3059
                pSssBranch_0 = pSssBranch_1;

#line 3059
                diffSurfaceShare_0 = _S837;

#line 3059
                neeSurfaceScale_0 = _S838;

#line 3059
                ng_2 = envCol_0;

#line 3059
                hit_2 = hit_1;

#line 3059
                fSel_4 = fSel_2;

#line 3059
                thr_5 = vAxis_0;

#line 3059
                albedo_8 = albedo_7;

#line 3027
            }

#line 3023
        }
        else
        {

#line 3023
            metallic_5 = metallic_4;

#line 3023
            transmission_2 = wB_0;

#line 3023
            hDir_0 = p_31;

#line 3023
            n_22 = n_21;

#line 3023
            woL_8 = woL_7;

#line 3023
            pSssBranch_0 = 0.0f;

#line 3023
            diffSurfaceShare_0 = aoIndirect_0;

#line 3023
            neeSurfaceScale_0 = 1.0f;

#line 3023
            ng_2 = envCol_0;

#line 3023
            hit_2 = hit_1;

#line 3023
            fSel_4 = fSel_2;

#line 3023
            thr_5 = vAxis_0;

#line 3023
            albedo_8 = albedo_7;

#line 3023
        }

#line 3065
        if(nrcCompiled_0)
        {

#line 3065
            _S825 = kernelContext_56->params_0[int(44)] != 0U;

#line 3065
        }
        else
        {

#line 3065
            _S825 = false;

#line 3065
        }

#line 3065
        if(_S825)
        {

#line 3065
            _S826 = _S684;

#line 3065
        }
        else
        {

#line 3065
            _S826 = false;

#line 3065
        }

#line 3065
        bool _S839;

#line 3065
        if(_S826)
        {

#line 3065
            _S839 = cls_4 == 0U;

#line 3065
        }
        else
        {

#line 3065
            _S839 = false;

#line 3065
        }

#line 3065
        bool _S840;

#line 3065
        if(_S839)
        {

#line 3065
            _S840 = !st_2->gi_0;

#line 3065
        }
        else
        {

#line 3065
            _S840 = false;

#line 3065
        }

#line 3065
        bool _S841;

#line 3065
        if(_S840)
        {

#line 3065
            bool _S842 = nrcFallback_0(pixel_10, kernelContext_56);

#line 3065
            _S841 = !_S842;

#line 3065
        }
        else
        {

#line 3065
            _S841 = false;

#line 3065
        }

#line 3065
        bool _S843;
        if(_S841)
        {

#line 3066
            _S843 = metallic_5 == 0.0f;

#line 3066
        }
        else
        {

#line 3066
            _S843 = false;

#line 3066
        }

#line 3066
        bool _S844;

#line 3066
        if(_S843)
        {

#line 3066
            _S844 = transmission_2 == 0.0f;

#line 3066
        }
        else
        {

#line 3066
            _S844 = false;

#line 3066
        }

#line 3066
        bool _S845;

#line 3066
        if(_S844)
        {

#line 3066
            _S845 = ((&surf_3)->coat_1) == 0.0f;

#line 3066
        }
        else
        {

#line 3066
            _S845 = false;

#line 3066
        }

#line 3066
        bool _S846;

#line 3066
        if(_S845)
        {

#line 3066
            _S846 = ((&surf_3)->sheenP_0) == 0.0f;

#line 3066
        }
        else
        {

#line 3066
            _S846 = false;

#line 3066
        }

#line 3066
        bool nrcCut_0;

#line 3066
        if(_S846)
        {

#line 3066
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 3066
        }
        else
        {

#line 3066
            nrcCut_0 = false;

#line 3066
        }

#line 3066
        bool _S847;

#line 3072
        if(restirCompiled_0)
        {

#line 3072
            _S847 = _S647;

#line 3072
        }
        else
        {

#line 3072
            _S847 = false;

#line 3072
        }

#line 3072
        bool _S848;

#line 3072
        if(_S847)
        {

#line 3072
            _S848 = kernelContext_56->params_0[int(36)] != 0U;

#line 3072
        }
        else
        {

#line 3072
            _S848 = false;

#line 3072
        }

#line 3072
        bool _S849;

#line 3072
        bool _S850;

#line 3072
        bool _S851;

#line 3072
        bool suits_0;

#line 3072
        bool _S852;

#line 3072
        bool reDI_0;

#line 3072
        bool _S853;

#line 3072
        bool hasGuideCell_0;

#line 3072
        float camDepth_0;

#line 3072
        if(_S848)
        {
            uint objMat_5 = packObjMat_0(_S645 + 1U, kernelContext_56->instances_0[_S698] + 1U);

#line 3074
            float _S854 = pf_0(11U, kernelContext_56);

#line 3074
            float _S855 = pf_0(15U, kernelContext_56);

#line 3074
            float _S856 = pf_0(19U, kernelContext_56);
            float3 camOrg_0 = float3(_S854, _S855, _S856);

#line 3075
            float _S857 = pf_0(10U, kernelContext_56);

#line 3075
            float _S858 = pf_0(14U, kernelContext_56);

#line 3075
            float _S859 = pf_0(18U, kernelContext_56);

            float _S860 = max(dot(hDir_0 - camOrg_0, - float3(_S857, _S858, _S859)), 0.0f);

#line 3077
            float _S861 = pf_0(3U, kernelContext_56);
            if(_S861 == 0.0f)
            {

#line 3078
                _S849 = transmission_2 == 0.0f;

#line 3078
            }
            else
            {

#line 3078
                _S849 = false;

#line 3078
            }

#line 3078
            if(_S849)
            {

#line 3078
                _S850 = sssEff_0 <= 0.0099999997764825821f;

#line 3078
            }
            else
            {

#line 3078
                _S850 = false;

#line 3078
            }

#line 3078
            if(_S850)
            {

#line 3078
                _S851 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 3078
            }
            else
            {

#line 3078
                _S851 = false;

#line 3078
            }
            if(_S851)
            {

#line 3079
                if(((&surf_3)->coat_1) == 0.0f)
                {

#line 3079
                    suits_0 = true;

#line 3079
                }
                else
                {

#line 3079
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 3079
                }

#line 3079
            }
            else
            {

#line 3079
                suits_0 = false;

#line 3079
            }
            if(suits_0)
            {

#line 3080
                _S852 = (kernelContext_56->params_0[int(36)] & 1U) != 0U;

#line 3080
            }
            else
            {

#line 3080
                _S852 = false;

#line 3080
            }

#line 3080
            if(_S852)
            {

#line 3080
                reDI_0 = emitterCount_1 > 0U;

#line 3080
            }
            else
            {

#line 3080
                reDI_0 = false;

#line 3080
            }

            if(suits_0)
            {

#line 3082
                _S853 = (kernelContext_56->params_0[int(36)] & 2U) != 0U;

#line 3082
            }
            else
            {

#line 3082
                _S853 = false;

#line 3082
            }

#line 3082
            if(_S853)
            {

#line 3082
                hasGuideCell_0 = !alive_0;

#line 3082
            }
            else
            {

#line 3082
                hasGuideCell_0 = false;

#line 3082
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = hasGuideCell_0;
            if(suits_0)
            {

#line 3085
                restirGbuffer_0(pixel_10, hDir_0, n_22, _S860, (&surf_3)->alpha_5, objMat_5, kernelContext_56);


                if(hasGuideCell_0)
                {

#line 3088
                    thread Surface_0 _S862 = surf_3;

#line 3088
                    restirGIPrepare_0(pixel_10, objMat_5, hDir_0, n_22, _S860, &_S862, T_2, B_2, woL_8, &rng_6, kernelContext_56);

#line 3088
                }

#line 3085
            }
            else
            {

#line 3085
                restirClear_0(pixel_10, kernelContext_56);

#line 3085
            }

#line 3085
            objMat_4 = objMat_5;

#line 3085
            camDepth_0 = _S860;

#line 3072
        }
        else
        {

#line 3072
            reDI_0 = false;

#line 3072
            objMat_4 = 0U;

#line 3072
            camDepth_0 = 0.0f;

#line 3072
        }

#line 3095
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_56->params_0[int(43)] * 1759714724U);

#line 3095
        uint _S863 = recvMask_0(_S645, kernelContext_56);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_56->params_0[int(114)] & 1U) != 0U)
        {

#line 3102
            if(sssCompiled_0)
            {

#line 3102
                _S849 = pSssBranch_0 > 0.0f;

#line 3102
            }
            else
            {

#line 3102
                _S849 = false;

#line 3102
            }

#line 3102
            _S849 = !_S849;

#line 3102
        }
        else
        {

#line 3102
            _S849 = false;

#line 3102
        }
        if(_S849)
        {

#line 3103
            _S850 = metallic_5 < 0.80000001192092896f;

#line 3103
        }
        else
        {

#line 3103
            _S850 = false;

#line 3103
        }
        if(_S850)
        {

#line 3104
            _S851 = transmission_2 < 0.5f;

#line 3104
        }
        else
        {

#line 3104
            _S851 = false;

#line 3104
        }
        if(_S851)
        {

#line 3105
            suits_0 = rough_1 > 0.25f;

#line 3105
        }
        else
        {

#line 3105
            suits_0 = false;

#line 3105
        }
        if(suits_0)
        {

#line 3106
            _S852 = ((&surf_3)->coat_1) == 0.0f;

#line 3106
        }
        else
        {

#line 3106
            _S852 = false;

#line 3106
        }
        if(_S852)
        {

#line 3107
            _S853 = ((&surf_3)->sheenP_0) == 0.0f;

#line 3107
        }
        else
        {

#line 3107
            _S853 = false;

#line 3107
        }

#line 3101
        if(_S853)
        {

#line 3109
            uint readHalf_1 = (kernelContext_56->params_0[int(114)] >> 1U) & 1U;

#line 3109
            float _S864 = pf_0(115U, kernelContext_56);
            bool _S865 = guideLookup_0(guideGrid_1, readHalf_1, hDir_0, _S864, &gCellBase_0, &gTotalW_0);

#line 3110
            hasGuideCell_0 = _S865;

#line 3101
        }
        else
        {

#line 3101
            hasGuideCell_0 = false;

#line 3101
        }

#line 3101
        bool _S866;

#line 3113
        if(!alive_0)
        {

#line 3113
            _S866 = !reDI_0;

#line 3113
        }
        else
        {

#line 3113
            _S866 = false;

#line 3113
        }

#line 3113
        bool _S867;

#line 3113
        bool guidedUsed_0;

#line 3113
        bool refracted_0;

#line 3113
        bool _S868;

#line 3113
        bool ok_0;

#line 3113
        bool ok_1;

#line 3113
        bool refracted_1;

#line 3113
        bool haveShadow_0;

#line 3113
        bool _S869;

#line 3113
        float qFinal_0;

#line 3113
        float3 w_15;

#line 3113
        float3 wiL_7;

#line 3113
        float3 w_16;

#line 3113
        float3 sTr_2;

#line 3113
        uint lobeCls_0;

#line 3113
        uint cls_5;

#line 3113
        if(_S866)
        {


            uint treeNodes_1 = kernelContext_56->params_0[int(111)];
            uint distantCount_2 = kernelContext_56->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_22);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 3121
                _S867 = transmission_2 > 0.0f;

#line 3121
            }
            else
            {

#line 3121
                _S867 = false;

#line 3121
            }

#line 3121
            if(_S867)
            {

#line 3121
                guidedUsed_0 = metallic_5 < 1.0f;

#line 3121
            }
            else
            {

#line 3121
                guidedUsed_0 = false;

#line 3121
            }

#line 3121
            if(guidedUsed_0)
            {

#line 3121
                refracted_0 = _S812 >= 0.0020000000949949026f;

#line 3121
            }
            else
            {

#line 3121
                refracted_0 = false;

#line 3121
            }
            uint treeBase_5 = 2U * emitterCount_1;

            if(treeNodes_1 > 0U)
            {

#line 3124
                float _S870 = lightTreeImportance_0(treeBase_5, 0U, hDir_0, nTree_0, refracted_0, kernelContext_56);

#line 3124
                qFinal_0 = _S870;

#line 3124
            }
            else
            {

#line 3124
                qFinal_0 = 0.0f;

#line 3124
            }

            if(distantCount_2 > 0U)
            {

#line 3126
                li_0 = 0U;

#line 3126
                wDistant_0 = 0.0f;

                for(;;)
                {

#line 3128
                    if(li_0 < _S600)
                    {
                    }
                    else
                    {

#line 3128
                        break;
                    }
                    uint o_17 = li_0 * 20U;
                    if(kernelContext_56->lights_0[o_17] != 1U)
                    {

#line 3131
                        _S868 = true;

#line 3131
                    }
                    else
                    {

#line 3131
                        _S868 = (kernelContext_56->lights_0[o_17 + 14U] & _S863) == 0U;

#line 3131
                    }

#line 3131
                    if(_S868)
                    {

#line 3132
                        li_0 = li_0 + 1U;

#line 3128
                        continue;
                    }



                    float3 col_4 = float3((as_type<float>((kernelContext_56->lights_0[o_17 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_17 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_17 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 7U])))));
                    if(refracted_0)
                    {

#line 3135
                        wEnv_0 = max(abs(dot(n_22, dWi_0)), 0.10000000149011612f);

#line 3135
                    }
                    else
                    {

#line 3135
                        wEnv_0 = max(dot(n_22, dWi_0), 0.0f);

#line 3135
                    }

#line 3135
                    wDistant_0 = wDistant_0 + lum_0(col_4) * wEnv_0;

#line 3128
                    li_0 = li_0 + 1U;

#line 3128
                }

#line 3126
            }
            else
            {

#line 3126
                wDistant_0 = 0.0f;

#line 3126
            }

#line 3139
            if(hasEnv_0)
            {

#line 3139
                float _S871 = pf_0(112U, kernelContext_56);

#line 3139
                wEnv_0 = max(_S871, 9.9999997473787516e-05f);

#line 3139
            }
            else
            {

#line 3139
                wEnv_0 = 0.0f;

#line 3139
            }

            float wSum_2 = qFinal_0 + wDistant_0 + wEnv_0;



            bool _S872 = wSum_2 > 0.0f;

#line 3145
            if(_S872)
            {
                float pTree_3 = qFinal_0 / wSum_2;
                float pDistant_3 = wDistant_0 / wSum_2;
                float pEnvCat_3 = wEnv_0 / wSum_2;

                bool _S873 = qFinal_0 > 0.0f;

#line 3151
                if(_S873)
                {

#line 3151
                    li_0 = 1U;

#line 3151
                }
                else
                {

#line 3151
                    li_0 = 0U;

#line 3151
                }

#line 3151
                bool _S874 = wDistant_0 > 0.0f;

#line 3151
                if(_S874)
                {

#line 3151
                    lobeCls_0 = 1U;

#line 3151
                }
                else
                {

#line 3151
                    lobeCls_0 = 0U;

#line 3151
                }

#line 3151
                uint _S875 = li_0 + lobeCls_0;

#line 3151
                bool _S876 = wEnv_0 > 0.0f;

#line 3151
                if(_S876)
                {

#line 3151
                    cls_5 = 1U;

#line 3151
                }
                else
                {

#line 3151
                    cls_5 = 0U;

#line 3151
                }

#line 3151
                uint nActive_2 = _S875 + cls_5;
                if(nActive_2 > 1U)
                {

                    float freeMass_2 = 1.0f - 0.15000000596046448f * float(nActive_2);
                    if(_S873)
                    {

#line 3156
                        pTree_1 = 0.15000000596046448f + freeMass_2 * pTree_3;

#line 3156
                    }
                    else
                    {

#line 3156
                        pTree_1 = 0.0f;

#line 3156
                    }
                    if(_S874)
                    {

#line 3157
                        pEnvCat_1 = 0.15000000596046448f + freeMass_2 * pDistant_3;

#line 3157
                    }
                    else
                    {

#line 3157
                        pEnvCat_1 = 0.0f;

#line 3157
                    }
                    if(_S876)
                    {

#line 3158
                        pDistant_1 = 0.15000000596046448f + freeMass_2 * pEnvCat_3;

#line 3158
                    }
                    else
                    {

#line 3158
                        pDistant_1 = 0.0f;

#line 3158
                    }

#line 3157
                    float _S877 = pEnvCat_1;

#line 3157
                    pEnvCat_1 = pDistant_1;

#line 3157
                    pDistant_1 = _S877;

#line 3152
                }
                else
                {

#line 3152
                    pTree_1 = pTree_3;

#line 3152
                    pEnvCat_1 = pEnvCat_3;

#line 3152
                    pDistant_1 = pDistant_3;

#line 3152
                }

#line 3145
            }
            else
            {

#line 3145
                pTree_1 = 0.0f;

#line 3145
                pEnvCat_1 = 0.0f;

#line 3145
                pDistant_1 = 0.0f;

#line 3145
            }

#line 3161
            st_2->prevN_0 = packedN_0;
            st_2->prevPTree_0 = pTree_1;
            st_2->prevPEnv_0 = pEnvCat_1;
            st_2->prevTransmissive_0 = refracted_0;

            if(_S872)
            {
                float chooseCat_2 = Rng_next_0(&rng_6);

#line 3168
                float dist_9;

#line 3168
                float sTMax_0;

#line 3168
                uint sCls_0;

#line 3176
                if(chooseCat_2 < pTree_1)
                {
                    float ue_1 = Rng_next_0(&rng_6);
                    thread uint taggedId_3 = 0U;
                    thread float leafPdf_2 = 0.0f;

#line 3180
                    bool _S878 = lightTreeSample_0(treeBase_5, hDir_0, nTree_0, refracted_0, ue_1, &taggedId_3, &leafPdf_2, kernelContext_56);
                    if(_S878)
                    {

#line 3181
                        _S868 = leafPdf_2 > 0.0f;

#line 3181
                    }
                    else
                    {

#line 3181
                        _S868 = false;

#line 3181
                    }

#line 3181
                    if(_S868)
                    {
                        float selPdf_2 = pTree_1 * leafPdf_2;
                        if((taggedId_3 & 2147483648U) != 0U)
                        {


                            uint o_18 = (taggedId_3 & 2147483647U) * 20U;
                            if((kernelContext_56->lights_0[o_18 + 14U] & _S863) != 0U)
                            {
                                float3 col_5 = float3((as_type<float>((kernelContext_56->lights_0[o_18 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_18 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_56->lights_0[o_18 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 7U]))));
                                float lRadius_1 = (as_type<float>((kernelContext_56->lights_0[o_18 + 16U])));
                                float3 toL_5 = vec_0 - hDir_0;
                                float _S879 = max(dot(toL_5, toL_5), 9.99999993922529029e-09f);
                                float dist_10 = sqrt(_S879);
                                float3 wi_14 = toL_5 / float3(dist_10) ;
                                if(lRadius_1 > 9.9999997473787516e-06f)
                                {

#line 3198
                                    ok_0 = dist_10 > lRadius_1;

#line 3198
                                }
                                else
                                {

#line 3198
                                    ok_0 = false;

#line 3198
                                }

#line 3198
                                if(ok_0)
                                {
                                    float _S880 = Rng_next_0(&rng_6);

#line 3200
                                    float r_12 = lRadius_1 * sqrt(_S880);
                                    float _S881 = Rng_next_0(&rng_6);

#line 3201
                                    float phi_11 = 6.2831854820251465f * _S881;
                                    thread float3 lt_1;

#line 3202
                                    thread float3 lb_1;
                                    basis_0(wi_14, &lt_1, &lb_1);

                                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_11))  + lb_1 * float3(sin(phi_11)) ) * float3(r_12)  - hDir_0;

                                    float dist_11 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 3207
                                    sTr_1 = toS_0 / float3(dist_11) ;

#line 3207
                                    dist_9 = dist_11;

#line 3198
                                }
                                else
                                {

#line 3198
                                    sTr_1 = wi_14;

#line 3198
                                    dist_9 = dist_10;

#line 3198
                                }

#line 3210
                                float3 li_1 = col_5 / float3((_S879 * selPdf_2)) ;
                                uint _S882 = o_18 + 15U;

#line 3211
                                if(kernelContext_56->lights_0[_S882] != 0U)
                                {

#line 3211
                                    float _S883 = iesFactor_0(kernelContext_56->lights_0[_S882] - 1U, - sTr_1, kernelContext_56);

#line 3211
                                    w_15 = li_1 * float3(_S883) ;

#line 3211
                                }
                                else
                                {

#line 3211
                                    w_15 = li_1;

#line 3211
                                }

                                if(kernelContext_56->lights_0[o_18] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_56->lights_0[o_18 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 10U])))), - sTr_1) * (as_type<float>((kernelContext_56->lights_0[o_18 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_18 + 12U]))));

#line 3216
                                    wiL_7 = w_15 * float3((att_0 * att_0)) ;

#line 3213
                                }
                                else
                                {

#line 3213
                                    wiL_7 = w_15;

#line 3213
                                }

#line 3219
                                float c_17 = dot(n_22, sTr_1);

#line 3219
                                float3 sContrib_0;
                                if(c_17 > 0.0f)
                                {
                                    float3 _S884 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_17);

#line 3222
                                    thread Surface_0 _S885 = surf_3;

#line 3222
                                    Lobes_0 _S886 = evalLobes_0(&_S885, woL_8, _S884, kernelContext_56);

#line 3222
                                    thread Lobes_0 l_5 = _S886;
                                    float3 _S887 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3223
                                    (&l_5)->diffuse_0 = _S887;
                                    float3 contrib_3 = thr_5 * (_S887 + (&l_5)->specular_1) * wiL_7 * float3(neeSurfaceScale_0) ;
                                    bool _S888 = any(contrib_3 > _S752);

#line 3225
                                    if(_S888)
                                    {



                                        float _S889 = dist_9 - 0.0010000000474974513f;

#line 3230
                                        sTr_2 = sTr_1;

#line 3230
                                        sTMax_0 = _S889;

#line 3230
                                        w_16 = contrib_3;

#line 3225
                                    }
                                    else
                                    {

#line 3225
                                        sTr_2 = _S595;

#line 3225
                                        sTMax_0 = 0.0f;

#line 3225
                                        w_16 = _S595;

#line 3225
                                    }

#line 3173
                                    float3 _S890 = w_16;

#line 3173
                                    ok_1 = _S888;

#line 3173
                                    w_16 = hDir_0;

#line 3173
                                    sContrib_0 = _S890;

#line 3173
                                    sCls_0 = cls_4;

#line 3220
                                }
                                else
                                {

#line 3234
                                    if(refracted_0)
                                    {

#line 3234
                                        ok_1 = (dot(ng_2, sTr_1)) < 0.0f;

#line 3234
                                    }
                                    else
                                    {

#line 3234
                                        ok_1 = false;

#line 3234
                                    }

#line 3234
                                    if(ok_1)
                                    {
                                        float3 _S891 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_17);

#line 3236
                                        thread Surface_0 _S892 = surf_3;

#line 3236
                                        float3 _S893 = evalTransmissive_0(&_S892, woL_8, _S891);
                                        float3 ct_0 = thr_5 * _S893 * wiL_7 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S752))
                                        {

                                            float3 _S894 = offsetRayT_0(hit_2, - ng_2, _S662);

                                            float _S895 = dist_9 - 0.0010000000474974513f;

                                            if(_S647)
                                            {

#line 3245
                                                li_0 = 2U;

#line 3245
                                            }
                                            else
                                            {

#line 3245
                                                li_0 = cls_4;

#line 3245
                                            }

#line 3245
                                            haveShadow_0 = true;

#line 3245
                                            w_16 = _S894;

#line 3245
                                            sTr_2 = sTr_1;

#line 3245
                                            sTMax_0 = _S895;

#line 3245
                                            sContrib_0 = ct_0;

#line 3245
                                            sCls_0 = li_0;

#line 3238
                                        }
                                        else
                                        {

#line 3238
                                            haveShadow_0 = false;

#line 3238
                                            w_16 = hDir_0;

#line 3238
                                            sTr_2 = _S595;

#line 3238
                                            sTMax_0 = 0.0f;

#line 3238
                                            sContrib_0 = _S595;

#line 3238
                                            sCls_0 = cls_4;

#line 3238
                                        }

#line 3234
                                    }
                                    else
                                    {

#line 3234
                                        haveShadow_0 = false;

#line 3234
                                        w_16 = hDir_0;

#line 3234
                                        sTr_2 = _S595;

#line 3234
                                        sTMax_0 = 0.0f;

#line 3234
                                        sContrib_0 = _S595;

#line 3234
                                        sCls_0 = cls_4;

#line 3234
                                    }

#line 3234
                                    ok_1 = haveShadow_0;

#line 3220
                                }

#line 3220
                                w_15 = w_16;

#line 3220
                                wiL_7 = sTr_2;

#line 3220
                                w_16 = sContrib_0;

#line 3189
                            }
                            else
                            {

#line 3189
                                ok_1 = false;

#line 3189
                                w_15 = hDir_0;

#line 3189
                                wiL_7 = _S595;

#line 3189
                                sTMax_0 = 0.0f;

#line 3189
                                w_16 = _S595;

#line 3189
                                sCls_0 = cls_4;

#line 3189
                            }

#line 3184
                        }
                        else
                        {

#line 3253
                            uint e_6 = taggedId_3 * 16U;

                            if(depth_6 < 2U)
                            {

#line 3255
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 3255
                            }
                            else
                            {

#line 3256
                                float _S896 = Rng_next_0(&rng_6);

#line 3256
                                float _S897 = Rng_next_0(&rng_6);

#line 3256
                                qLobe_0 = float2(_S896, _S897);

#line 3255
                            }

                            float su_3 = sqrt(qLobe_0.x);
                            float3 a_14 = float3(kernelContext_56->emitters_0[e_6], kernelContext_56->emitters_0[e_6 + 1U], kernelContext_56->emitters_0[e_6 + 2U]);
                            float3 b_9 = float3(kernelContext_56->emitters_0[e_6 + 3U], kernelContext_56->emitters_0[e_6 + 4U], kernelContext_56->emitters_0[e_6 + 5U]);
                            float3 cVert_0 = float3(kernelContext_56->emitters_0[e_6 + 6U], kernelContext_56->emitters_0[e_6 + 7U], kernelContext_56->emitters_0[e_6 + 8U]);
                            float _S898 = qLobe_0.y;

                            float3 toL_6 = a_14 * float3((1.0f - su_3))  + b_9 * float3((su_3 * (1.0f - _S898)))  + cVert_0 * float3((su_3 * _S898))  - hDir_0;
                            float d2_3 = dot(toL_6, toL_6);
                            float dist_12 = sqrt(max(d2_3, 9.999999960041972e-13f));
                            float3 wi_15 = toL_6 / float3(dist_12) ;
                            float cosi_5 = dot(n_22, wi_15);
                            float cosl_3 = abs(dot(normalize(cross(b_9 - a_14, cVert_0 - a_14)), - wi_15));
                            float sp_3 = areaSpreadFactor_0(cosl_3, kernelContext_56->emitters_0[e_6 + 15U]);
                            if(cosi_5 > 0.0f)
                            {

#line 3270
                                ok_0 = cosl_3 > 9.9999997473787516e-06f;

#line 3270
                            }
                            else
                            {

#line 3270
                                ok_0 = false;

#line 3270
                            }

#line 3270
                            if(ok_0)
                            {

#line 3270
                                ok_1 = sp_3 > 0.0f;

#line 3270
                            }
                            else
                            {

#line 3270
                                ok_1 = false;

#line 3270
                            }

#line 3270
                            if(ok_1)
                            {

#line 3270
                                refracted_1 = ((as_type<uint>((kernelContext_56->emitters_0[e_6 + 14U]))) & _S863) != 0U;

#line 3270
                            }
                            else
                            {

#line 3270
                                refracted_1 = false;

#line 3270
                            }

#line 3270
                            if(refracted_1)
                            {
                                float pl_8 = selPdf_2 * d2_3 / (max(kernelContext_56->emitters_0[e_6 + 12U], 1.00000000317107685e-30f) * cosl_3);
                                float3 wiL_8 = float3(dot(wi_15, T_2), dot(wi_15, B_2), cosi_5);

#line 3273
                                thread Surface_0 _S899 = surf_3;

#line 3273
                                float _S900 = reflectivePdf_0(&_S899, woL_8, wiL_8);


                                if(hasGuideCell_0)
                                {

#line 3277
                                    float _S901 = 0.5f * _S900;

#line 3277
                                    float _S902 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_15);

#line 3277
                                    dist_9 = _S901 + 0.5f * _S902;

#line 3276
                                }
                                else
                                {

#line 3276
                                    dist_9 = _S900;

#line 3276
                                }


                                if(nrcCut_0)
                                {

#line 3279
                                    accW_1 = 1.0f;

#line 3279
                                }
                                else
                                {

#line 3279
                                    float _S903 = pl_8 * pl_8;

#line 3279
                                    accW_1 = _S903 / max(_S903 + dist_9 * dist_9, 1.00000000317107685e-30f);

#line 3279
                                }
                                float3 leE_2 = float3(kernelContext_56->emitters_0[e_6 + 9U], kernelContext_56->emitters_0[e_6 + 10U], kernelContext_56->emitters_0[e_6 + 11U]) * float3(sp_3) ;

#line 3280
                                thread Surface_0 _S904 = surf_3;

#line 3280
                                Lobes_0 _S905 = evalLobes_0(&_S904, woL_8, wiL_8, kernelContext_56);
                                thread Lobes_0 l_6 = _S905;
                                float3 _S906 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3282
                                (&l_6)->diffuse_0 = _S906;
                                float3 contrib_4 = thr_5 * (_S906 + (&l_6)->specular_1) * leE_2 * float3((accW_1 * neeSurfaceScale_0 / max(pl_8, 1.00000000317107685e-30f))) ;
                                bool _S907 = any(contrib_4 > _S752);

#line 3284
                                if(_S907)
                                {



                                    float _S908 = dist_12 * 0.99900001287460327f;

#line 3289
                                    wiL_7 = wi_15;

#line 3289
                                    sTMax_0 = _S908;

#line 3289
                                    w_16 = contrib_4;

#line 3284
                                }
                                else
                                {

#line 3284
                                    wiL_7 = _S595;

#line 3284
                                    sTMax_0 = 0.0f;

#line 3284
                                    w_16 = _S595;

#line 3284
                                }

#line 3284
                                haveShadow_0 = _S907;

#line 3270
                            }
                            else
                            {

#line 3270
                                haveShadow_0 = false;

#line 3270
                                wiL_7 = _S595;

#line 3270
                                sTMax_0 = 0.0f;

#line 3270
                                w_16 = _S595;

#line 3270
                            }

#line 3270
                            ok_1 = haveShadow_0;

#line 3270
                            w_15 = hDir_0;

#line 3270
                            sCls_0 = cls_4;

#line 3184
                        }

#line 3181
                    }
                    else
                    {

#line 3181
                        ok_1 = false;

#line 3181
                        w_15 = hDir_0;

#line 3181
                        wiL_7 = _S595;

#line 3181
                        sTMax_0 = 0.0f;

#line 3181
                        w_16 = _S595;

#line 3181
                        sCls_0 = cls_4;

#line 3181
                    }

#line 3176
                }
                else
                {

#line 3176
                    float chosenW_0;

#line 3296
                    if(chooseCat_2 < (pTree_1 + pDistant_1))
                    {

                        float _S909 = Rng_next_0(&rng_6);

#line 3299
                        float _S910 = _S909 * wDistant_0;

#line 3299
                        dist_9 = 0.0f;

#line 3299
                        li_0 = 0U;

#line 3299
                        lobeCls_0 = 0U;

#line 3299
                        accW_1 = 0.0f;



                        for(;;)
                        {

#line 3303
                            if(lobeCls_0 < _S600)
                            {
                            }
                            else
                            {

#line 3303
                                chosenW_0 = dist_9;

#line 3303
                                cls_5 = li_0;

#line 3303
                                break;
                            }
                            uint o_19 = lobeCls_0 * 20U;
                            if(kernelContext_56->lights_0[o_19] != 1U)
                            {

#line 3306
                                _S868 = true;

#line 3306
                            }
                            else
                            {

#line 3306
                                _S868 = (kernelContext_56->lights_0[o_19 + 14U] & _S863) == 0U;

#line 3306
                            }

#line 3306
                            if(_S868)
                            {

#line 3307
                                lobeCls_0 = lobeCls_0 + 1U;

#line 3303
                                continue;
                            }



                            float3 col_6 = float3((as_type<float>((kernelContext_56->lights_0[o_19 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_19 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_19 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 7U])))));
                            if(refracted_0)
                            {

#line 3310
                                chosenW_0 = max(abs(dot(n_22, dWi_1)), 0.10000000149011612f);

#line 3310
                            }
                            else
                            {

#line 3310
                                chosenW_0 = max(dot(n_22, dWi_1), 0.0f);

#line 3310
                            }
                            float w_17 = lum_0(col_6) * chosenW_0;
                            if(w_17 <= 0.0f)
                            {

#line 3313
                                lobeCls_0 = lobeCls_0 + 1U;

#line 3303
                                continue;
                            }

#line 3314
                            float accW_3 = accW_1 + w_17;


                            if(_S910 <= accW_3)
                            {

#line 3317
                                chosenW_0 = w_17;

#line 3317
                                cls_5 = lobeCls_0;
                                break;
                            }

#line 3318
                            dist_9 = w_17;

#line 3318
                            li_0 = lobeCls_0;

#line 3318
                            accW_1 = accW_3;

#line 3303
                            lobeCls_0 = lobeCls_0 + 1U;

#line 3303
                        }

#line 3320
                        if(chosenW_0 > 0.0f)
                        {
                            uint o_20 = cls_5 * 20U;
                            float selPdf_3 = pDistant_1 * (chosenW_0 / wDistant_0);
                            float3 col_7 = float3((as_type<float>((kernelContext_56->lights_0[o_20 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_20 + 4U])))) ;
                            float3 wi_16 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_20 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 7U])))));
                            float lRadius_2 = (as_type<float>((kernelContext_56->lights_0[o_20 + 16U])));
                            if(lRadius_2 > 9.9999997473787516e-06f)
                            {
                                float cosMax_1 = cos(min(lRadius_2, 1.5697963237762451f));
                                float _S911 = Rng_next_0(&rng_6);

#line 3330
                                float cosT_4 = mix(cosMax_1, 1.0f, _S911);
                                float sinT_2 = sqrt(max(1.0f - cosT_4 * cosT_4, 0.0f));
                                float _S912 = Rng_next_0(&rng_6);

#line 3332
                                float phi_12 = 6.2831854820251465f * _S912;
                                thread float3 lt_2;

#line 3333
                                thread float3 lb_2;
                                basis_0(wi_16, &lt_2, &lb_2);

#line 3334
                                sTr_1 = normalize(lt_2 * float3((cos(phi_12) * sinT_2))  + lb_2 * float3((sin(phi_12) * sinT_2))  + wi_16 * float3(cosT_4) );

#line 3327
                            }
                            else
                            {

#line 3327
                                sTr_1 = wi_16;

#line 3327
                            }

#line 3337
                            float3 li_2 = col_7 / float3(selPdf_3) ;
                            float c_18 = dot(n_22, sTr_1);
                            if(c_18 > 0.0f)
                            {
                                float3 _S913 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_18);

#line 3341
                                thread Surface_0 _S914 = surf_3;

#line 3341
                                Lobes_0 _S915 = evalLobes_0(&_S914, woL_8, _S913, kernelContext_56);

#line 3341
                                thread Lobes_0 l_7 = _S915;
                                float3 _S916 = (&l_7)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3342
                                (&l_7)->diffuse_0 = _S916;
                                float3 contrib_5 = thr_5 * (_S916 + (&l_7)->specular_1) * li_2 * float3(neeSurfaceScale_0) ;
                                bool _S917 = any(contrib_5 > _S752);

#line 3344
                                if(_S917)
                                {

#line 3344
                                    wiL_7 = sTr_1;

#line 3344
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 3344
                                    w_15 = contrib_5;

#line 3344
                                }
                                else
                                {

#line 3344
                                    wiL_7 = _S595;

#line 3344
                                    sTMax_0 = 0.0f;

#line 3344
                                    w_15 = _S595;

#line 3344
                                }

#line 3173
                                float3 _S918 = w_15;

#line 3173
                                ok_1 = _S917;

#line 3173
                                w_15 = hDir_0;

#line 3173
                                w_16 = _S918;

#line 3173
                                sCls_0 = cls_4;

#line 3339
                            }
                            else
                            {

#line 3353
                                if(refracted_0)
                                {

#line 3353
                                    _S868 = (dot(ng_2, sTr_1)) < 0.0f;

#line 3353
                                }
                                else
                                {

#line 3353
                                    _S868 = false;

#line 3353
                                }

#line 3353
                                if(_S868)
                                {
                                    float3 _S919 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_18);

#line 3355
                                    thread Surface_0 _S920 = surf_3;

#line 3355
                                    float3 _S921 = evalTransmissive_0(&_S920, woL_8, _S919);
                                    float3 ct_1 = thr_5 * _S921 * li_2 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S752))
                                    {

                                        float3 _S922 = offsetRayT_0(hit_2, - ng_2, _S662);



                                        if(_S647)
                                        {

#line 3364
                                            sCls_0 = 2U;

#line 3364
                                        }
                                        else
                                        {

#line 3364
                                            sCls_0 = cls_4;

#line 3364
                                        }

#line 3364
                                        ok_1 = true;

#line 3364
                                        w_15 = _S922;

#line 3364
                                        wiL_7 = sTr_1;

#line 3364
                                        sTMax_0 = 1.00000001504746622e+30f;

#line 3364
                                        w_16 = ct_1;

#line 3357
                                    }
                                    else
                                    {

#line 3357
                                        ok_1 = false;

#line 3357
                                        w_15 = hDir_0;

#line 3357
                                        wiL_7 = _S595;

#line 3357
                                        sTMax_0 = 0.0f;

#line 3357
                                        w_16 = _S595;

#line 3357
                                        sCls_0 = cls_4;

#line 3357
                                    }

#line 3353
                                }
                                else
                                {

#line 3353
                                    ok_1 = false;

#line 3353
                                    w_15 = hDir_0;

#line 3353
                                    wiL_7 = _S595;

#line 3353
                                    sTMax_0 = 0.0f;

#line 3353
                                    w_16 = _S595;

#line 3353
                                    sCls_0 = cls_4;

#line 3353
                                }

#line 3339
                            }

#line 3320
                        }
                        else
                        {

#line 3320
                            ok_1 = false;

#line 3320
                            w_15 = hDir_0;

#line 3320
                            wiL_7 = _S595;

#line 3320
                            sTMax_0 = 0.0f;

#line 3320
                            w_16 = _S595;

#line 3320
                            sCls_0 = cls_4;

#line 3320
                        }

#line 3296
                    }
                    else
                    {

#line 3369
                        if(hasEnv_0)
                        {

#line 3369
                            _S868 = pEnvCat_1 > 0.0f;

#line 3369
                        }
                        else
                        {

#line 3369
                            _S868 = false;

#line 3369
                        }

#line 3369
                        if(_S868)
                        {

                            if(depth_6 < 2U)
                            {

#line 3372
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 3372
                            }
                            else
                            {

#line 3373
                                float _S923 = Rng_next_0(&rng_6);

#line 3373
                                float _S924 = Rng_next_0(&rng_6);

#line 3373
                                qLobe_0 = float2(_S923, _S924);

#line 3372
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_2;
                            thread float3 leE_3;

#line 3377
                            float3 _S925 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_2, &leE_3, kernelContext_56);

                            float cosi_6 = dot(n_22, _S925);
                            if(pdfE_2 > 0.0f)
                            {

#line 3380
                                ok_0 = cosi_6 > 0.0f;

#line 3380
                            }
                            else
                            {

#line 3380
                                ok_0 = false;

#line 3380
                            }

#line 3380
                            if(ok_0)
                            {
                                float pl_9 = pEnvCat_1 * pdfE_2;
                                float3 wiL_9 = float3(dot(_S925, T_2), dot(_S925, B_2), cosi_6);

#line 3383
                                thread Surface_0 _S926 = surf_3;

#line 3383
                                float _S927 = reflectivePdf_0(&_S926, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 3387
                                    float _S928 = 0.5f * _S927;

#line 3387
                                    float _S929 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S925);

#line 3387
                                    dist_9 = _S928 + 0.5f * _S929;

#line 3386
                                }
                                else
                                {

#line 3386
                                    dist_9 = _S927;

#line 3386
                                }


                                if(nrcCut_0)
                                {

#line 3389
                                    accW_1 = 1.0f;

#line 3389
                                }
                                else
                                {

#line 3389
                                    float _S930 = pl_9 * pl_9;

#line 3389
                                    accW_1 = _S930 / max(_S930 + dist_9 * dist_9, 1.00000000317107685e-30f);

#line 3389
                                }

#line 3389
                                thread Surface_0 _S931 = surf_3;

#line 3389
                                Lobes_0 _S932 = evalLobes_0(&_S931, woL_8, wiL_9, kernelContext_56);
                                thread Lobes_0 l_8 = _S932;
                                if(_S647)
                                {

#line 3391
                                    chosenW_0 = occlFactor_0;

#line 3391
                                }
                                else
                                {

#line 3391
                                    chosenW_0 = 1.0f;

#line 3391
                                }

#line 3391
                                float3 _S933 = (&l_8)->diffuse_0 * float3((diffSurfaceShare_0 * chosenW_0)) ;

#line 3391
                                (&l_8)->diffuse_0 = _S933;
                                float3 contrib_6 = thr_5 * (_S933 + (&l_8)->specular_1) * leE_3 * float3((accW_1 * neeSurfaceScale_0 / max(pl_9, 1.00000000317107685e-30f))) ;
                                bool _S934 = any(contrib_6 > _S752);

#line 3393
                                if(_S934)
                                {

#line 3393
                                    sTr_1 = _S925;

#line 3393
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 3393
                                    w_15 = contrib_6;

#line 3393
                                }
                                else
                                {

#line 3393
                                    sTr_1 = _S595;

#line 3393
                                    sTMax_0 = 0.0f;

#line 3393
                                    w_15 = _S595;

#line 3393
                                }

#line 3393
                                ok_1 = _S934;

#line 3380
                            }
                            else
                            {

#line 3380
                                ok_1 = false;

#line 3380
                                sTr_1 = _S595;

#line 3380
                                sTMax_0 = 0.0f;

#line 3380
                                w_15 = _S595;

#line 3380
                            }

#line 3369
                        }
                        else
                        {

#line 3369
                            ok_1 = false;

#line 3369
                            sTr_1 = _S595;

#line 3369
                            sTMax_0 = 0.0f;

#line 3369
                            w_15 = _S595;

#line 3369
                        }

#line 3173
                        float3 _S935 = w_15;

#line 3173
                        w_15 = hDir_0;

#line 3173
                        wiL_7 = sTr_1;

#line 3173
                        w_16 = _S935;

#line 3173
                        sCls_0 = cls_4;

#line 3296
                    }

#line 3176
                }

#line 3404
                if(!deferredShadowCompiled_0)
                {

#line 3404
                    _S868 = _S647;

#line 3404
                }
                else
                {

#line 3404
                    _S868 = false;

#line 3404
                }

#line 3404
                if(_S868)
                {

#line 3404
                    ok_0 = (instFlags_0 & 64U) != 0U;

#line 3404
                }
                else
                {

#line 3404
                    ok_0 = false;

#line 3404
                }

#line 3404
                if(ok_0)
                {

#line 3410
                    if(kernelContext_56->params_0[int(42)] != 0U)
                    {

#line 3410
                        sTr_1 = _S595;

#line 3410
                    }
                    else
                    {

#line 3411
                        if(hasEnv_0)
                        {

#line 3411
                            float3 _S936 = envRadianceBilinear_0(dir_9, kernelContext_56);

#line 3411
                            thr_1 = _S936;

#line 3411
                        }
                        else
                        {

#line 3411
                            thr_1 = _S595;

#line 3411
                        }

#line 3411
                        sTr_1 = _S599 + thr_1;

#line 3410
                    }


                    if(ok_1)
                    {

#line 3413
                        float3 _S937 = shadowTransmittance_0(w_15, wiL_7, sTMax_0, kernelContext_56);



                        if(volumesCompiled_0)
                        {

#line 3417
                            alive_0 = kernelContext_56->params_0[int(116)] > 0U;

#line 3417
                        }
                        else
                        {

#line 3417
                            alive_0 = false;

#line 3417
                        }

#line 3417
                        if(alive_0)
                        {

#line 3417
                            alive_0 = any(_S937 > _S752);

#line 3417
                        }
                        else
                        {

#line 3417
                            alive_0 = false;

#line 3417
                        }

#line 3417
                        if(alive_0)
                        {

#line 3418
                            float _S938 = volumeRatioTransmittanceAll_0(sceneExt_8, kernelContext_56->params_0[int(116)], kernelContext_56->params_0[int(117)], w_15, wiL_7, sTMax_0, &(&rng_6)->state_1);

#line 3418
                            sTr_2 = _S937 * float3(_S938) ;

#line 3417
                        }
                        else
                        {

#line 3417
                            sTr_2 = _S937;

#line 3417
                        }


                        float unlitL_0 = lum_0(w_16);
                        if(unlitL_0 > 9.99999997475242708e-07f)
                        {

#line 3421
                            envPickP_0 = saturate(lum_0(w_16 * sTr_2) / unlitL_0);

#line 3421
                        }
                        else
                        {

#line 3421
                            envPickP_0 = 1.0f;

#line 3421
                        }

#line 3413
                    }
                    else
                    {

#line 3413
                        envPickP_0 = 1.0f;

#line 3413
                    }

#line 3413
                    Parts_add_0(&st_2->parts_0, 0U, 0U, sTr_1 * float3(envPickP_0) , kernelContext_56);

#line 3413
                    lambda_1 = lambda_2;

#line 3413
                    alive_0 = false;

#line 3413
                    thr_1 = thr_5;

#line 3426
                    break;
                }
                if(ok_1)
                {
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_6 = w_15;
                        shadowOut_0->tmax_2 = sTMax_0;
                        shadowOut_0->dir_8 = wiL_7;

#line 3435
                        float3 _S939 = clampIndirect_0(depth_6, w_16, kernelContext_56);
                        shadowOut_0->contrib_2 = _S939;

#line 3430
                    }
                    else
                    {

#line 3430
                        float3 _S940 = shadowTransmittance_0(w_15, wiL_7, sTMax_0, kernelContext_56);

#line 3442
                        if(volumesCompiled_0)
                        {

#line 3442
                            refracted_1 = kernelContext_56->params_0[int(116)] > 0U;

#line 3442
                        }
                        else
                        {

#line 3442
                            refracted_1 = false;

#line 3442
                        }

#line 3442
                        if(refracted_1)
                        {

#line 3442
                            haveShadow_0 = any(_S940 > _S752);

#line 3442
                        }
                        else
                        {

#line 3442
                            haveShadow_0 = false;

#line 3442
                        }

#line 3442
                        if(haveShadow_0)
                        {

#line 3443
                            float _S941 = volumeRatioTransmittanceAll_0(sceneExt_8, kernelContext_56->params_0[int(116)], kernelContext_56->params_0[int(117)], w_15, wiL_7, sTMax_0, &(&rng_6)->state_1);

#line 3443
                            sTr_1 = _S940 * float3(_S941) ;

#line 3442
                        }
                        else
                        {

#line 3442
                            sTr_1 = _S940;

#line 3442
                        }


                        if(any(sTr_1 > _S752))
                        {
                            float3 litContrib_0 = w_16 * sTr_1;

#line 3447
                            Parts_add_0(&st_2->parts_0, depth_6, sCls_0, litContrib_0, kernelContext_56);


                            if(_S832)
                            {

#line 3450
                                _S869 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 3450
                            }
                            else
                            {

#line 3450
                                _S869 = false;

#line 3450
                            }

#line 3450
                            bool _S942;

#line 3450
                            if(_S869)
                            {

#line 3450
                                _S942 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 3450
                            }
                            else
                            {

#line 3450
                                _S942 = false;

#line 3450
                            }

#line 3450
                            if(_S942)
                            {
                                uint writeHalf_3 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S943 = max(lum_0(thr_5), 9.9999997473787516e-05f);

#line 3453
                                float _S944 = pf_0(115U, kernelContext_56);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_7, dir_9, _S944, lum_0(litContrib_0) / _S943);

#line 3450
                            }

#line 3445
                        }

#line 3430
                    }

#line 3428
                }

#line 3166
            }

#line 3113
        }
        else
        {

#line 3113
            li_0 = 0U;

#line 3465
            for(;;)
            {

#line 3465
                if(li_0 < _S600)
                {
                }
                else
                {

#line 3465
                    break;
                }
                uint o_21 = li_0 * 20U;
                float3 col_8 = float3((as_type<float>((kernelContext_56->lights_0[o_21 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_21 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_56->lights_0[o_21 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 7U]))));
                bool virt_0 = kernelContext_56->lights_0[o_21] == 3U;
                if(virt_0)
                {

#line 3471
                    if(alive_0)
                    {

#line 3471
                        _S867 = _S647;

#line 3471
                    }
                    else
                    {

#line 3471
                        _S867 = false;

#line 3471
                    }

#line 3471
                    _S867 = !_S867;

#line 3471
                }
                else
                {

#line 3471
                    _S867 = false;

#line 3471
                }

#line 3471
                if(_S867)
                {

#line 3472
                    li_0 = li_0 + 1U;

#line 3465
                    continue;
                }

#line 3473
                if((kernelContext_56->lights_0[o_21 + 14U] & _S863) == 0U)
                {

#line 3474
                    li_0 = li_0 + 1U;

#line 3465
                    continue;
                }

#line 3475
                float lRadius_3 = (as_type<float>((kernelContext_56->lights_0[o_21 + 16U])));



                if(kernelContext_56->lights_0[o_21] == 1U)
                {

#line 3479
                    guidedUsed_0 = true;

#line 3479
                }
                else
                {

#line 3479
                    guidedUsed_0 = virt_0;

#line 3479
                }

#line 3479
                if(guidedUsed_0)
                {
                    float3 wi_17 = - normalize(vec_1);
                    if(kernelContext_56->lights_0[o_21] == 1U)
                    {

#line 3482
                        refracted_0 = lRadius_3 > 9.9999997473787516e-06f;

#line 3482
                    }
                    else
                    {

#line 3482
                        refracted_0 = false;

#line 3482
                    }

#line 3482
                    if(refracted_0)
                    {
                        float cosMax_2 = cos(min(lRadius_3, 1.5697963237762451f));
                        float u1_8 = Rng_next_0(&rng_6);
                        float u2_8 = Rng_next_0(&rng_6);
                        float cosT_5 = mix(cosMax_2, 1.0f, u1_8);
                        float sinT_3 = sqrt(max(1.0f - cosT_5 * cosT_5, 0.0f));
                        float phi_13 = 6.2831854820251465f * u2_8;
                        thread float3 lt_3;

#line 3490
                        thread float3 lb_3;
                        basis_0(wi_17, &lt_3, &lb_3);

#line 3491
                        sTr_1 = normalize(lt_3 * float3((cos(phi_13) * sinT_3))  + lb_3 * float3((sin(phi_13) * sinT_3))  + wi_17 * float3(cosT_5) );

#line 3482
                    }
                    else
                    {

#line 3482
                        sTr_1 = wi_17;

#line 3482
                    }

#line 3482
                    qFinal_0 = 1.00000001504746622e+30f;

#line 3482
                    w_15 = col_8;

#line 3479
                }
                else
                {

#line 3499
                    float3 toL_7 = vec_1 - hDir_0;
                    float _S945 = max(dot(toL_7, toL_7), 9.99999993922529029e-09f);
                    float dist_13 = sqrt(_S945);
                    float3 wi_18 = toL_7 / float3(dist_13) ;
                    if(lRadius_3 > 9.9999997473787516e-06f)
                    {

#line 3503
                        refracted_0 = dist_13 > lRadius_3;

#line 3503
                    }
                    else
                    {

#line 3503
                        refracted_0 = false;

#line 3503
                    }

#line 3503
                    if(refracted_0)
                    {
                        float _S946 = Rng_next_0(&rng_6);

#line 3505
                        float r_13 = lRadius_3 * sqrt(_S946);
                        float _S947 = Rng_next_0(&rng_6);

#line 3506
                        float phi_14 = 6.2831854820251465f * _S947;
                        thread float3 lt_4;

#line 3507
                        thread float3 lb_4;
                        basis_0(wi_18, &lt_4, &lb_4);

                        float3 toS_1 = vec_1 + (lt_4 * float3(cos(phi_14))  + lb_4 * float3(sin(phi_14)) ) * float3(r_13)  - hDir_0;

                        float dist_14 = sqrt(max(dot(toS_1, toS_1), 9.99999993922529029e-09f));

#line 3512
                        sTr_1 = toS_1 / float3(dist_14) ;

#line 3512
                        qFinal_0 = dist_14;

#line 3503
                    }
                    else
                    {

#line 3503
                        sTr_1 = wi_18;

#line 3503
                        qFinal_0 = dist_13;

#line 3503
                    }

#line 3515
                    float3 li_3 = col_8 / float3(_S945) ;
                    uint _S948 = o_21 + 15U;

#line 3516
                    if(kernelContext_56->lights_0[_S948] != 0U)
                    {

#line 3516
                        float _S949 = iesFactor_0(kernelContext_56->lights_0[_S948] - 1U, - sTr_1, kernelContext_56);

#line 3516
                        w_15 = li_3 * float3(_S949) ;

#line 3516
                    }
                    else
                    {

#line 3516
                        w_15 = li_3;

#line 3516
                    }

                    if(kernelContext_56->lights_0[o_21] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_56->lights_0[o_21 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 10U])))), - sTr_1) * (as_type<float>((kernelContext_56->lights_0[o_21 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_21 + 12U]))));

#line 3521
                        wiL_7 = w_15 * float3((att_1 * att_1)) ;

#line 3518
                    }
                    else
                    {

#line 3518
                        wiL_7 = w_15;

#line 3518
                    }

#line 3518
                    w_15 = wiL_7;

#line 3479
                }

#line 3525
                float c_19 = dot(n_22, sTr_1);
                if(c_19 > 0.0f)
                {

#line 3526
                    bool _S950 = occluded_0(hDir_0, sTr_1, qFinal_0 - 0.0010000000474974513f, kernelContext_56);


                    if(alive_0)
                    {

#line 3529
                        haveShadow_0 = _S647;

#line 3529
                    }
                    else
                    {

#line 3529
                        haveShadow_0 = false;

#line 3529
                    }
                    bool _S951 = !_S950;

#line 3530
                    if(_S951)
                    {

#line 3530
                        refracted_0 = true;

#line 3530
                    }
                    else
                    {

#line 3530
                        refracted_0 = haveShadow_0;

#line 3530
                    }

#line 3530
                    if(refracted_0)
                    {
                        float3 _S952 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_19);

#line 3532
                        thread Surface_0 _S953 = surf_3;

#line 3532
                        Lobes_0 _S954 = evalLobes_0(&_S953, woL_8, _S952, kernelContext_56);

#line 3532
                        thread Lobes_0 l_9 = _S954;
                        float3 _S955 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3533
                        (&l_9)->diffuse_0 = _S955;
                        float3 cd_1 = thr_5 * _S955 * w_15 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_5 * (&l_9)->specular_1 * w_15 * float3(neeSurfaceScale_0) ;
                        if(_S951)
                        {

#line 3536
                            _S868 = !virt_0;

#line 3536
                        }
                        else
                        {

#line 3536
                            _S868 = false;

#line 3536
                        }

#line 3536
                        if(_S868)
                        {

#line 3536
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_56);

#line 3536
                        }

                        if(haveShadow_0)
                        {
                            if(virt_0)
                            {

#line 3540
                                wDistant_0 = 0.0f;

#line 3540
                            }
                            else
                            {

#line 3540
                                wDistant_0 = lum_0(cd_1 + cs_2);

#line 3540
                            }
                            st_2->visTotal_0 = st_2->visTotal_0 + wDistant_0;
                            if(_S950)
                            {

#line 3542
                                wEnv_0 = 0.0f;

#line 3542
                            }
                            else
                            {

#line 3542
                                wEnv_0 = wDistant_0;

#line 3542
                            }

#line 3542
                            st_2->visLit_0 = st_2->visLit_0 + wEnv_0;
                            uint _S956 = kernelContext_56->lights_0[o_21 + 13U];

#line 3543
                            float3 _S957 = float3(c_19) ;

#line 3543
                            float3 _S958 = cd_1 / _S957;

#line 3543
                            float3 _S959 = cs_2 / _S957;

#line 3543
                            if(_S950)
                            {

#line 3543
                                pTree_1 = 0.0f;

#line 3543
                            }
                            else
                            {

#line 3543
                                pTree_1 = 1.0f;

#line 3543
                            }

#line 3543
                            if(_S950)
                            {

#line 3543
                                pEnvCat_1 = 0.0f;

#line 3543
                            }
                            else
                            {

#line 3543
                                pEnvCat_1 = c_19;

#line 3543
                            }

#line 3543
                            addSlot_0(pixel_10, _S956, _S958, _S959, sTr_1, pTree_1, pEnvCat_1, kernelContext_56);
                            if(_S951)
                            {

#line 3544
                                ok_0 = !virt_0;

#line 3544
                            }
                            else
                            {

#line 3544
                                ok_0 = false;

#line 3544
                            }

#line 3544
                            if(ok_0)
                            {

#line 3544
                                addLightGroup_0(pixel_10, kernelContext_56->lights_0[o_21 + 17U], cd_1 + cs_2, kernelContext_56);

#line 3544
                            }

#line 3538
                        }

#line 3530
                    }

#line 3526
                }
                else
                {

#line 3549
                    if(transmissionCompiled_0)
                    {

#line 3549
                        refracted_0 = !virt_0;

#line 3549
                    }
                    else
                    {

#line 3549
                        refracted_0 = false;

#line 3549
                    }

#line 3549
                    if(refracted_0)
                    {

#line 3549
                        _S868 = transmission_2 > 0.0f;

#line 3549
                    }
                    else
                    {

#line 3549
                        _S868 = false;

#line 3549
                    }

#line 3549
                    if(_S868)
                    {

#line 3549
                        ok_0 = metallic_5 < 1.0f;

#line 3549
                    }
                    else
                    {

#line 3549
                        ok_0 = false;

#line 3549
                    }

#line 3549
                    if(ok_0)
                    {

#line 3549
                        ok_1 = _S812 >= 0.0020000000949949026f;

#line 3549
                    }
                    else
                    {

#line 3549
                        ok_1 = false;

#line 3549
                    }

#line 3549
                    if(ok_1)
                    {

#line 3549
                        refracted_1 = (dot(ng_2, sTr_1)) < 0.0f;

#line 3549
                    }
                    else
                    {

#line 3549
                        refracted_1 = false;

#line 3549
                    }

#line 3549
                    if(refracted_1)
                    {

#line 3549
                        bool _S960 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S662), sTr_1, qFinal_0 - 0.0010000000474974513f, kernelContext_56);


                        if(!_S960)
                        {
                            float3 _S961 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_19);

#line 3554
                            thread Surface_0 _S962 = surf_3;

#line 3554
                            float3 _S963 = evalTransmissive_0(&_S962, woL_8, _S961);
                            float3 ct_2 = thr_5 * _S963 * w_15 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S752))
                            {

#line 3557
                                if(_S647)
                                {

#line 3557
                                    lobeCls_0 = 2U;

#line 3557
                                }
                                else
                                {

#line 3557
                                    lobeCls_0 = cls_4;

#line 3557
                                }

#line 3557
                                Parts_add_0(&st_2->parts_0, depth_6, lobeCls_0, ct_2, kernelContext_56);

#line 3556
                            }

#line 3552
                        }

#line 3549
                    }

#line 3526
                }

#line 3465
                li_0 = li_0 + 1U;

#line 3465
            }

#line 3562
            if(restirCompiled_0)
            {

#line 3562
                _S867 = reDI_0;

#line 3562
            }
            else
            {

#line 3562
                _S867 = false;

#line 3562
            }

#line 3562
            if(_S867)
            {

#line 3562
                thread Surface_0 _S964 = surf_3;

#line 3562
                RestirPick_0 _S965 = restirDI_0(pixel_10, _S863, objMat_4, hDir_0, n_22, camDepth_0, &_S964, T_2, B_2, woL_8, &rng_6, kernelContext_56);


                if(_S965.valid_0)
                {


                    uint _S966 = _S965.e_2 - 1U;

#line 3567
                    thread float3 wi_19;

#line 3567
                    thread float3 g_6;
                    thread float dist_15;

#line 3568
                    thread float cosi_7;

#line 3568
                    thread float plsa_5;

#line 3568
                    bool _S967 = restirLight_0(_S966, _S863, _S965.x_14, hDir_0, n_22, &wi_19, &dist_15, &cosi_7, &g_6, &plsa_5, kernelContext_56);


                    bool _S968 = !_S965.occ_0;

#line 3571
                    if(_S968)
                    {

#line 3571
                        guidedUsed_0 = true;

#line 3571
                    }
                    else
                    {

#line 3571
                        guidedUsed_0 = alive_0;

#line 3571
                    }

#line 3571
                    if(guidedUsed_0)
                    {
                        float3 wiL_10 = float3(dot(wi_19, T_2), dot(wi_19, B_2), cosi_7);

#line 3573
                        thread Surface_0 _S969 = surf_3;

#line 3573
                        float _S970 = restirMis_0(&_S969, woL_8, wiL_10, plsa_5);

#line 3573
                        thread Surface_0 _S971 = surf_3;

#line 3573
                        Lobes_0 _S972 = evalLobes_0(&_S971, woL_8, wiL_10, kernelContext_56);

#line 3573
                        float3 _S973 = float3((_S970 * _S965.W_0)) ;


                        float3 cd_2 = thr_5 * _S972.diffuse_0 * g_6 * _S973;
                        float3 cs_3 = thr_5 * _S972.specular_1 * g_6 * _S973;
                        if(_S968)
                        {
                            float3 _S974 = cd_2 + cs_3;

#line 3580
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, _S974, cd_2, cs_3, kernelContext_56);
                            if(alive_0)
                            {

#line 3581
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_56->emitters_0[_S966 * 16U + 15U]), _S974, kernelContext_56);

#line 3581
                            }

#line 3578
                        }

#line 3584
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S965.occ_0)
                            {

#line 3588
                                qFinal_0 = 0.0f;

#line 3588
                            }
                            else
                            {

#line 3588
                                qFinal_0 = vv_0;

#line 3588
                            }

#line 3588
                            st_2->visLit_0 = st_2->visLit_0 + qFinal_0;
                            float3 _S975 = cd_2 / float3(cosi_7) ;

#line 3589
                            float3 _S976 = cs_3 / float3(cosi_7) ;

#line 3589
                            float3 _S977 = wi_19;

#line 3589
                            if(_S965.occ_0)
                            {

#line 3589
                                wDistant_0 = 0.0f;

#line 3589
                            }
                            else
                            {

#line 3589
                                wDistant_0 = 1.0f;

#line 3589
                            }

#line 3589
                            if(_S965.occ_0)
                            {

#line 3589
                                wEnv_0 = 0.0f;

#line 3589
                            }
                            else
                            {

#line 3589
                                wEnv_0 = cosi_7;

#line 3589
                            }

#line 3589
                            addSlot_0(pixel_10, 3U, _S975, _S976, _S977, wDistant_0, wEnv_0, kernelContext_56);

#line 3584
                        }

#line 3571
                    }

#line 3565
                }

#line 3562
            }

#line 3595
            float chooseLight_0 = Rng_next_0(&rng_6);
            if(reDI_0)
            {

#line 3596
                if(hasEnv_0)
                {

#line 3596
                    qFinal_0 = 1.0f;

#line 3596
                }
                else
                {

#line 3596
                    qFinal_0 = 0.0f;

#line 3596
                }

#line 3596
            }
            else
            {

#line 3596
                qFinal_0 = envPickP_0;

#line 3596
            }
            if(hasEnv_0)
            {

#line 3597
                guidedUsed_0 = chooseLight_0 < qFinal_0;

#line 3597
            }
            else
            {

#line 3597
                guidedUsed_0 = false;

#line 3597
            }
            if(emitterCount_1 > 0U)
            {

#line 3598
                refracted_0 = !guidedUsed_0;

#line 3598
            }
            else
            {

#line 3598
                refracted_0 = false;

#line 3598
            }

#line 3598
            if(refracted_0)
            {

#line 3598
                _S868 = !reDI_0;

#line 3598
            }
            else
            {

#line 3598
                _S868 = false;

#line 3598
            }

#line 3598
            if(_S868)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_6 < 2U)
                {

#line 3602
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 3602
                }
                else
                {

#line 3603
                    float _S978 = Rng_next_0(&rng_6);

#line 3603
                    float _S979 = Rng_next_0(&rng_6);

#line 3603
                    qLobe_0 = float2(_S978, _S979);

#line 3602
                }


                float ub_1 = qLobe_0.y;

                uint e_7 = sampleAlias_0(kernelContext_56->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_15 = float3(kernelContext_56->emitters_0[e_7], kernelContext_56->emitters_0[e_7 + 1U], kernelContext_56->emitters_0[e_7 + 2U]);
                float3 b_10 = float3(kernelContext_56->emitters_0[e_7 + 3U], kernelContext_56->emitters_0[e_7 + 4U], kernelContext_56->emitters_0[e_7 + 5U]);
                float3 cVert_1 = float3(kernelContext_56->emitters_0[e_7 + 6U], kernelContext_56->emitters_0[e_7 + 7U], kernelContext_56->emitters_0[e_7 + 8U]);
                float su_4 = sqrt(qLobe_0.x);


                float3 toL_8 = a_15 * float3((1.0f - su_4))  + b_10 * float3((su_4 * (1.0f - ub_1)))  + cVert_1 * float3((su_4 * ub_1))  - hDir_0;
                float d2_4 = dot(toL_8, toL_8);
                float dist_16 = sqrt(d2_4);
                float3 wi_20 = toL_8 / float3(dist_16) ;
                float cosi_8 = dot(n_22, wi_20);
                float cosl_4 = dot(normalize(cross(b_10 - a_15, cVert_1 - a_15)), - wi_20);
                uint _S980 = e_7 + 15U;

#line 3620
                float sp_4 = areaSpreadFactor_0(cosl_4, kernelContext_56->emitters_0[_S980]);
                if(cosi_8 > 0.0f)
                {

#line 3621
                    ok_0 = cosl_4 > 9.9999997473787516e-06f;

#line 3621
                }
                else
                {

#line 3621
                    ok_0 = false;

#line 3621
                }

#line 3621
                if(ok_0)
                {

#line 3621
                    ok_1 = sp_4 > 0.0f;

#line 3621
                }
                else
                {

#line 3621
                    ok_1 = false;

#line 3621
                }

#line 3621
                if(ok_1)
                {

#line 3621
                    refracted_1 = ((as_type<uint>((kernelContext_56->emitters_0[e_7 + 14U]))) & _S863) != 0U;

#line 3621
                }
                else
                {

#line 3621
                    refracted_1 = false;

#line 3621
                }

#line 3621
                if(refracted_1)
                {

#line 3621
                    bool _S981 = occluded_0(hDir_0, wi_20, dist_16 * 0.99900001287460327f, kernelContext_56);


                    if(alive_0)
                    {

#line 3624
                        haveShadow_0 = _S647;

#line 3624
                    }
                    else
                    {

#line 3624
                        haveShadow_0 = false;

#line 3624
                    }
                    bool _S982 = !_S981;

#line 3625
                    if(_S982)
                    {

#line 3625
                        _S869 = true;

#line 3625
                    }
                    else
                    {

#line 3625
                        _S869 = haveShadow_0;

#line 3625
                    }

#line 3625
                    if(_S869)
                    {
                        float pl_10 = (1.0f - envPickP_0) * kernelContext_56->emitters_0[e_7 + 13U] * d2_4 / (kernelContext_56->emitters_0[e_7 + 12U] * cosl_4);
                        float3 wiL_11 = float3(dot(wi_20, T_2), dot(wi_20, B_2), cosi_8);

#line 3628
                        thread Surface_0 _S983 = surf_3;

#line 3628
                        float _S984 = reflectivePdf_0(&_S983, woL_8, wiL_11);

                        if(nrcCut_0)
                        {

#line 3630
                            wDistant_0 = 1.0f;

#line 3630
                        }
                        else
                        {

#line 3630
                            float _S985 = pl_10 * pl_10;

#line 3630
                            wDistant_0 = _S985 / (_S985 + _S984 * _S984);

#line 3630
                        }
                        float3 leE_4 = float3(kernelContext_56->emitters_0[e_7 + 9U], kernelContext_56->emitters_0[e_7 + 10U], kernelContext_56->emitters_0[e_7 + 11U]) * float3(sp_4) ;

#line 3631
                        thread Surface_0 _S986 = surf_3;

#line 3631
                        Lobes_0 _S987 = evalLobes_0(&_S986, woL_8, wiL_11, kernelContext_56);
                        thread Lobes_0 l_10 = _S987;
                        float3 _S988 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3633
                        (&l_10)->diffuse_0 = _S988;

#line 3633
                        float3 _S989 = float3(pl_10) ;
                        float3 cd_3 = thr_5 * _S988 * leE_4 / _S989 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_5 * (&l_10)->specular_1 * leE_4 / _S989 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        if(_S982)
                        {

#line 3636
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_56);

#line 3636
                        }

                        if(haveShadow_0)
                        {
                            float3 _S990 = cd_3 + cs_4;

#line 3640
                            float vv_1 = lum_0(_S990);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S981)
                            {

#line 3642
                                wEnv_0 = 0.0f;

#line 3642
                            }
                            else
                            {

#line 3642
                                wEnv_0 = vv_1;

#line 3642
                            }

#line 3642
                            st_2->visLit_0 = st_2->visLit_0 + wEnv_0;

#line 3642
                            float3 _S991 = float3(cosi_8) ;
                            float3 _S992 = cd_3 / _S991;

#line 3643
                            float3 _S993 = cs_4 / _S991;

#line 3643
                            if(_S981)
                            {

#line 3643
                                pTree_1 = 0.0f;

#line 3643
                            }
                            else
                            {

#line 3643
                                pTree_1 = 1.0f;

#line 3643
                            }

#line 3643
                            if(_S981)
                            {

#line 3643
                                pEnvCat_1 = 0.0f;

#line 3643
                            }
                            else
                            {

#line 3643
                                pEnvCat_1 = cosi_8;

#line 3643
                            }

#line 3643
                            addSlot_0(pixel_10, 3U, _S992, _S993, wi_20, pTree_1, pEnvCat_1, kernelContext_56);
                            if(_S982)
                            {

#line 3644
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_56->emitters_0[_S980]), _S990, kernelContext_56);

#line 3644
                            }

#line 3638
                        }

#line 3625
                    }

#line 3621
                }

#line 3598
            }

#line 3651
            if(guidedUsed_0)
            {

                if(depth_6 < 2U)
                {

#line 3654
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 3654
                }
                else
                {

#line 3655
                    float _S994 = Rng_next_0(&rng_6);

#line 3655
                    float _S995 = Rng_next_0(&rng_6);

#line 3655
                    qLobe_0 = float2(_S994, _S995);

#line 3654
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_3;
                thread float3 leE_5;

#line 3659
                float3 _S996 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_3, &leE_5, kernelContext_56);

                float cosi_9 = dot(n_22, _S996);
                if(pdfE_3 > 0.0f)
                {

#line 3662
                    ok_0 = cosi_9 > 0.0f;

#line 3662
                }
                else
                {

#line 3662
                    ok_0 = false;

#line 3662
                }

#line 3662
                if(ok_0)
                {

#line 3662
                    bool _S997 = occluded_0(hDir_0, _S996, 1.00000001504746622e+30f, kernelContext_56);


                    if(alive_0)
                    {

#line 3665
                        haveShadow_0 = _S647;

#line 3665
                    }
                    else
                    {

#line 3665
                        haveShadow_0 = false;

#line 3665
                    }
                    bool _S998 = !_S997;

#line 3666
                    if(_S998)
                    {

#line 3666
                        ok_1 = true;

#line 3666
                    }
                    else
                    {

#line 3666
                        ok_1 = haveShadow_0;

#line 3666
                    }

#line 3666
                    if(ok_1)
                    {
                        float pl_11 = qFinal_0 * pdfE_3;
                        float3 wiL_12 = float3(dot(_S996, T_2), dot(_S996, B_2), cosi_9);

#line 3669
                        thread Surface_0 _S999 = surf_3;

#line 3669
                        float _S1000 = reflectivePdf_0(&_S999, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3671
                            wDistant_0 = 1.0f;

#line 3671
                        }
                        else
                        {

#line 3671
                            float _S1001 = pl_11 * pl_11;

#line 3671
                            wDistant_0 = _S1001 / (_S1001 + _S1000 * _S1000);

#line 3671
                        }

#line 3671
                        thread Surface_0 _S1002 = surf_3;

#line 3671
                        Lobes_0 _S1003 = evalLobes_0(&_S1002, woL_8, wiL_12, kernelContext_56);
                        thread Lobes_0 l_11 = _S1003;
                        float3 _S1004 = (&l_11)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3673
                        (&l_11)->diffuse_0 = _S1004;

#line 3673
                        float3 _S1005 = float3(pl_11) ;
                        float3 cd_4 = thr_5 * _S1004 * leE_5 / _S1005 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_5 * (&l_11)->specular_1 * leE_5 / _S1005 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        if(_S998)
                        {

#line 3676
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_56);

#line 3676
                        }

                        if(haveShadow_0)
                        {
                            float3 _S1006 = cd_4 + cs_5;

#line 3680
                            float vv_2 = lum_0(_S1006);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S997)
                            {

#line 3682
                                wEnv_0 = 0.0f;

#line 3682
                            }
                            else
                            {

#line 3682
                                wEnv_0 = vv_2;

#line 3682
                            }

#line 3682
                            st_2->visLit_0 = st_2->visLit_0 + wEnv_0;
                            if(kernelContext_56->params_0[int(41)] == 0U)
                            {

#line 3683
                                float3 _S1007 = float3(cosi_9) ;
                                float3 _S1008 = cd_4 / _S1007;

#line 3684
                                float3 _S1009 = cs_5 / _S1007;

#line 3684
                                if(_S997)
                                {

#line 3684
                                    pTree_1 = 0.0f;

#line 3684
                                }
                                else
                                {

#line 3684
                                    pTree_1 = 1.0f;

#line 3684
                                }

#line 3684
                                if(_S997)
                                {

#line 3684
                                    pEnvCat_1 = 0.0f;

#line 3684
                                }
                                else
                                {

#line 3684
                                    pEnvCat_1 = cosi_9;

#line 3684
                                }

#line 3684
                                addSlot_0(pixel_10, 3U, _S1008, _S1009, _S996, pTree_1, pEnvCat_1, kernelContext_56);

#line 3683
                            }

                            if(_S998)
                            {

#line 3685
                                addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, _S1006, kernelContext_56);

#line 3685
                            }

#line 3678
                        }

#line 3666
                    }

#line 3662
                }

#line 3651
            }

#line 3113
        }

#line 3693
        if(nrcCut_0)
        {

            float3 _S1010 = thr_5 * albedo_8 * float3((1.0f - fSel_4)) ;

#line 3696
            float3 _S1011 = nrcQuery_0(hDir_0, n_22, kernelContext_56);

#line 3696
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S1010 * _S1011, kernelContext_56);

#line 3696
            lambda_1 = lambda_2;

#line 3696
            alive_0 = false;

#line 3696
            thr_1 = thr_5;

            break;
        }



        bool _S1012 = depth_6 < 2U;
        if(_S1012)
        {

#line 3704
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 3704
        }
        else
        {

#line 3705
            float _S1013 = Rng_next_0(&rng_6);

#line 3705
            float _S1014 = Rng_next_0(&rng_6);

#line 3705
            qLobe_0 = float2(_S1013, _S1014);

#line 3704
        }

        float lobe_0 = qLobe_0.x;

#line 3706
        float2 qBsdf_0;

        if(_S1012)
        {

#line 3708
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 3708
        }
        else
        {

#line 3709
            float _S1015 = Rng_next_0(&rng_6);

#line 3709
            float _S1016 = Rng_next_0(&rng_6);

#line 3709
            qBsdf_0 = float2(_S1015, _S1016);

#line 3708
        }

        float u1_9 = qBsdf_0.x;
        float u2_9 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 3720
        if(sssCompiled_0)
        {

#line 3720
            _S867 = pSssBranch_0 > 0.0f;

#line 3720
        }
        else
        {

#line 3720
            _S867 = false;

#line 3720
        }

#line 3720
        if(_S867)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_5;
            float _S1017 = pBase_0 * (1.0f - metallic_5);

#line 3728
            float pTrans_0 = _S1017 * transmission_2;
            float pSpec_0 = _S1017 * (1.0f - transmission_2) * fSel_4;
            float uLobe_1 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_1 < ((&surf_3)->coatP_0))
            {
                float3 h_17 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_9, u2_9);
                float woh_0 = dot(woL_8, h_17);
                float3 wiL_13 = float3((2.0f * woh_0))  * h_17 - woL_8;
                float _S1018 = wiL_13.z;
                float3 _S1019 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S1018, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3737
                ok_0 = _S1018 > 0.0f;

#line 3737
                refracted_1 = false;

#line 3737
                sTr_1 = wiL_13;

#line 3737
                li_0 = 1U;

#line 3737
                w_15 = _S1019;

#line 3731
            }
            else
            {

#line 3739
                float _S1020 = pCoat_0 + pSheen_0;

#line 3739
                if(uLobe_1 < _S1020)
                {
                    float3 wiL_14 = cosineLocal_0(u1_9, u2_9);

                    float _S1021 = wiL_14.z;

#line 3743
                    float3 _S1022 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S1021, normalize(woL_8 + wiL_14).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S1021 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3743
                    ok_0 = true;

#line 3743
                    refracted_1 = false;

#line 3743
                    sTr_1 = wiL_14;

#line 3743
                    li_0 = 1U;

#line 3743
                    w_15 = _S1022;

#line 3739
                }
                else
                {



                    float _S1023 = _S1020 + pMetal_0;

#line 3745
                    if(uLobe_1 < _S1023)
                    {
                        float3 h_18 = sampleVndfAniso_0(woL_8, alphaX_1, _S812, u1_9, u2_9);
                        float woh_1 = dot(woL_8, h_18);
                        float3 wiL_15 = float3((2.0f * woh_1))  * h_18 - woL_8;
                        bool _S1024 = (wiL_15.z) > 0.0f;
                        float3 _S1025 = schlick_0(albedo_8, woh_1);

#line 3751
                        float _S1026 = woL_8.z;

#line 3751
                        thread Surface_0 _S1027 = surf_3;

#line 3751
                        float3 _S1028 = multiscatterFactor_0(&_S1027, _S1026, kernelContext_56);

#line 3751
                        float3 _S1029 = _S1025 * _S1028 * float3(G1Aniso_0(wiL_15, alphaX_1, _S812))  * float3(coatBaseScale_0) ;

#line 3751
                        ok_0 = _S1024;

#line 3751
                        refracted_1 = false;

#line 3751
                        sTr_1 = wiL_15;

#line 3751
                        li_0 = 1U;

#line 3751
                        w_15 = _S1029;

#line 3745
                    }
                    else
                    {

#line 3753
                        float _S1030 = _S1023 + pTrans_0;

#line 3753
                        if(uLobe_1 < _S1030)
                        {
                            float3 h_19 = sampleVndfAniso_0(woL_8, alphaX_1, _S812, u1_9, u2_9);
                            float woh_2 = dot(woL_8, h_19);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_4)))
                            {
                                float3 wiL_16 = float3((2.0f * woh_2))  * h_19 - woL_8;

                                float3 _S1031 = float3((G1Aniso_0(wiL_16, alphaX_1, _S812) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3761
                                ok_0 = (wiL_16.z) > 0.0f;

#line 3761
                                refracted_1 = false;

#line 3761
                                sTr_1 = wiL_16;

#line 3761
                                li_0 = 1U;

#line 3761
                                w_15 = _S1031;

#line 3757
                            }
                            else
                            {

#line 3765
                                float r_14 = 1.0f / eta_4;
                                float k_8 = 1.0f - r_14 * r_14 * (1.0f - woh_2 * woh_2);

#line 3766
                                float3 _S1032 = float3(r_14) ;
                                float3 wiL_17 = - woL_8 * _S1032 + float3((r_14 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_19;
                                if((wiL_17.z) < 0.0f)
                                {

#line 3768
                                    guidedUsed_0 = k_8 > 0.0f;

#line 3768
                                }
                                else
                                {

#line 3768
                                    guidedUsed_0 = false;

#line 3768
                                }


                                float3 _S1033 = albedo_8 * float3(G1Aniso_0(wiL_17, alphaX_1, _S812))  * _S1032 * _S1032 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3771
                                ok_0 = guidedUsed_0;

#line 3771
                                refracted_1 = true;

#line 3771
                                sTr_1 = wiL_17;

#line 3771
                                li_0 = 2U;

#line 3771
                                w_15 = _S1033;

#line 3757
                            }

#line 3753
                        }
                        else
                        {

#line 3774
                            if(uLobe_1 < (_S1030 + pSpec_0))
                            {
                                float3 h_20 = sampleVndfAniso_0(woL_8, alphaX_1, _S812, u1_9, u2_9);
                                float woh_3 = dot(woL_8, h_20);
                                float3 wiL_18 = float3((2.0f * woh_3))  * h_20 - woL_8;

                                float3 _S1034 = float3((fresnelDielectric_0(woh_3, hTMax_1) / fSel_4 * G1Aniso_0(wiL_18, alphaX_1, _S812) * coatBaseScale_0)) ;

#line 3780
                                ok_0 = (wiL_18.z) > 0.0f;

#line 3780
                                sTr_1 = wiL_18;

#line 3780
                                li_0 = 1U;

#line 3780
                                w_15 = _S1034;

#line 3774
                            }
                            else
                            {

#line 3784
                                float3 _S1035 = cosineLocal_0(u1_9, u2_9);
                                float3 _S1036 = albedo_8 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3785
                                ok_0 = true;

#line 3785
                                sTr_1 = _S1035;

#line 3785
                                li_0 = 0U;

#line 3785
                                w_15 = _S1036;

#line 3774
                            }

#line 3774
                            refracted_1 = false;

#line 3753
                        }

#line 3745
                    }

#line 3739
                }

#line 3731
            }

#line 3720
        }
        else
        {

#line 3793
            if(layeredBsdfCompiled_0)
            {
                if(_S1012)
                {

#line 3795
                    if(((&surf_3)->coat_1) > 0.0f)
                    {

#line 3795
                        guidedUsed_0 = true;

#line 3795
                    }
                    else
                    {

#line 3795
                        guidedUsed_0 = ((&surf_3)->sheenP_0) > 0.0f;

#line 3795
                    }

#line 3795
                }
                else
                {

#line 3795
                    guidedUsed_0 = false;

#line 3795
                }

#line 3795
                float2 qLayer_0;
                if(guidedUsed_0)
                {

#line 3796
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 3796
                }
                else
                {

#line 3796
                    qLayer_0 = float2(1.0f, 1.0f);

#line 3796
                }

                if(((&surf_3)->coat_1) > 0.0f)
                {

#line 3798
                    if(_S1012)
                    {

#line 3798
                        qFinal_0 = qLayer_0.x;

#line 3798
                    }
                    else
                    {

#line 3798
                        float _S1037 = Rng_next_0(&rng_6);

#line 3798
                        qFinal_0 = _S1037;

#line 3798
                    }

#line 3798
                }
                else
                {

#line 3798
                    qFinal_0 = 1.0f;

#line 3798
                }
                if(((&surf_3)->sheenP_0) > 0.0f)
                {

#line 3799
                    if(_S1012)
                    {

#line 3799
                        wDistant_0 = qLayer_0.y;

#line 3799
                    }
                    else
                    {

#line 3799
                        float _S1038 = Rng_next_0(&rng_6);

#line 3799
                        wDistant_0 = _S1038;

#line 3799
                    }

#line 3799
                }
                else
                {

#line 3799
                    wDistant_0 = 1.0f;

#line 3799
                }

#line 3793
            }
            else
            {

#line 3793
                qFinal_0 = 1.0f;

#line 3793
                wDistant_0 = 1.0f;

#line 3793
            }

#line 3801
            if(layeredBsdfCompiled_0)
            {

#line 3801
                guidedUsed_0 = qFinal_0 < ((&surf_3)->coatP_0);

#line 3801
            }
            else
            {

#line 3801
                guidedUsed_0 = false;

#line 3801
            }

#line 3801
            if(guidedUsed_0)
            {
                float3 h_21 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_9, u2_9);
                float woh_4 = dot(woL_8, h_21);
                float3 wiL_19 = float3((2.0f * woh_4))  * h_21 - woL_8;
                float _S1039 = wiL_19.z;
                float3 _S1040 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S1039, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3807
                ok_0 = _S1039 > 0.0f;

#line 3807
                refracted_1 = false;

#line 3807
                sTr_1 = wiL_19;

#line 3807
                li_0 = 1U;

#line 3807
                w_15 = _S1040;

#line 3801
            }
            else
            {

#line 3809
                if(layeredBsdfCompiled_0)
                {

#line 3809
                    refracted_0 = wDistant_0 < ((&surf_3)->sheenP_0);

#line 3809
                }
                else
                {

#line 3809
                    refracted_0 = false;

#line 3809
                }

#line 3809
                if(refracted_0)
                {

                    float3 wiL_20 = cosineLocal_0(u1_9, u2_9);

                    float _S1041 = wiL_20.z;

#line 3814
                    float3 _S1042 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S1041, normalize(woL_8 + wiL_20).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S1041 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3814
                    ok_0 = true;

#line 3814
                    refracted_1 = false;

#line 3814
                    sTr_1 = wiL_20;

#line 3814
                    li_0 = 1U;

#line 3814
                    w_15 = _S1042;

#line 3809
                }
                else
                {

#line 3816
                    if(lobe_0 < metallic_5)
                    {
                        if(layeredBsdfCompiled_0)
                        {

#line 3818
                            sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S812, u1_9, u2_9);

#line 3818
                        }
                        else
                        {

#line 3818
                            sTr_1 = sampleVndf_0(woL_8, _S812, u1_9, u2_9);

#line 3818
                        }
                        float woh_5 = dot(woL_8, sTr_1);
                        float3 wiL_21 = float3((2.0f * woh_5))  * sTr_1 - woL_8;
                        float _S1043 = wiL_21.z;

#line 3821
                        bool _S1044 = _S1043 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_8, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3823
                            _S868 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3823
                        }
                        else
                        {

#line 3823
                            _S868 = false;

#line 3823
                        }

#line 3823
                        if(_S868)
                        {

#line 3823
                            w_15 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 1.0f, albedo_8), float3((&surf_3)->iridescence_0) );

#line 3823
                        }
                        else
                        {

#line 3823
                            w_15 = fM_0;

#line 3823
                        }

                        if(layeredBsdfCompiled_0)
                        {

#line 3825
                            wEnv_0 = G1Aniso_0(wiL_21, alphaX_1, _S812);

#line 3825
                        }
                        else
                        {

#line 3825
                            wEnv_0 = G1_0(max(_S1043, 0.0f), _S812);

#line 3825
                        }
                        float _S1045 = woL_8.z;

#line 3826
                        thread Surface_0 _S1046 = surf_3;

#line 3826
                        float3 _S1047 = multiscatterFactor_0(&_S1046, _S1045, kernelContext_56);

#line 3826
                        float3 _S1048 = w_15 * _S1047 * float3(wEnv_0)  * float3(coatBaseScale_0) ;

#line 3826
                        ok_0 = _S1044;

#line 3826
                        refracted_1 = false;

#line 3826
                        sTr_1 = wiL_21;

#line 3826
                        li_0 = 1U;

#line 3826
                        w_15 = _S1048;

#line 3816
                    }
                    else
                    {

#line 3828
                        if(transmissionCompiled_0)
                        {

#line 3828
                            _S868 = lobe_0 < (metallic_5 + (1.0f - metallic_5) * transmission_2);

#line 3828
                        }
                        else
                        {

#line 3828
                            _S868 = false;

#line 3828
                        }

#line 3828
                        if(_S868)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3830
                                sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S812, u1_9, u2_9);

#line 3830
                            }
                            else
                            {

#line 3830
                                sTr_1 = sampleVndf_0(woL_8, _S812, u1_9, u2_9);

#line 3830
                            }
                            float woh_6 = dot(woL_8, sTr_1);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_4);
                            if(layeredBsdfCompiled_0)
                            {

#line 3833
                                ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3833
                            }
                            else
                            {

#line 3833
                                ok_0 = false;

#line 3833
                            }
                            if(ok_0)
                            {

#line 3834
                                w_15 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 0.0f, albedo_8), float3((&surf_3)->iridescence_0) );

#line 3834
                            }
                            else
                            {

#line 3834
                                w_15 = float3(fDie_0) ;

#line 3834
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_22 = float3((2.0f * woh_6))  * sTr_1 - woL_8;
                                float _S1049 = wiL_22.z;

#line 3839
                                bool _S1050 = _S1049 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3840
                                    wEnv_0 = G1Aniso_0(wiL_22, alphaX_1, _S812);

#line 3840
                                }
                                else
                                {

#line 3840
                                    wEnv_0 = G1_0(max(_S1049, 0.0f), _S812);

#line 3840
                                }
                                float3 _S1051 = w_15 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((wEnv_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3841
                                ok_1 = _S1050;

#line 3841
                                refracted_1 = false;

#line 3841
                                wiL_7 = wiL_22;

#line 3841
                                li_0 = 1U;

#line 3841
                                w_16 = _S1051;

#line 3836
                            }
                            else
                            {

#line 3845
                                float r_15 = 1.0f / eta_4;
                                float k_9 = 1.0f - r_15 * r_15 * (1.0f - woh_6 * woh_6);
                                float3 wiL_23 = - woL_8 * float3(r_15)  + float3((r_15 * woh_6 - sqrt(max(k_9, 0.0f))))  * sTr_1;
                                float _S1052 = wiL_23.z;

#line 3848
                                if(_S1052 < 0.0f)
                                {

#line 3848
                                    ok_1 = k_9 > 0.0f;

#line 3848
                                }
                                else
                                {

#line 3848
                                    ok_1 = false;

#line 3848
                                }



                                if(layeredBsdfCompiled_0)
                                {

#line 3852
                                    wEnv_0 = G1Aniso_0(wiL_23, alphaX_1, _S812);

#line 3852
                                }
                                else
                                {

#line 3852
                                    wEnv_0 = G1_0(max(abs(_S1052), 0.0f), _S812);

#line 3852
                                }
                                float3 _S1053 = albedo_8 * ((float3(1.0f)  - w_15) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((wEnv_0 * r_15 * r_15 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3853
                                refracted_1 = true;

#line 3853
                                wiL_7 = wiL_23;

#line 3853
                                li_0 = 2U;

#line 3853
                                w_16 = _S1053;

#line 3836
                            }

#line 3836
                            ok_0 = ok_1;

#line 3836
                            sTr_1 = wiL_7;

#line 3836
                            w_15 = w_16;

#line 3828
                        }
                        else
                        {

#line 3856
                            if(u3_1 < fSel_4)
                            {
                                if(layeredBsdfCompiled_0)
                                {

#line 3858
                                    sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S812, u1_9, u2_9);

#line 3858
                                }
                                else
                                {

#line 3858
                                    sTr_1 = sampleVndf_0(woL_8, _S812, u1_9, u2_9);

#line 3858
                                }
                                float woh_7 = dot(woL_8, sTr_1);
                                float3 wiL_24 = float3((2.0f * woh_7))  * sTr_1 - woL_8;
                                float _S1054 = wiL_24.z;

#line 3861
                                bool _S1055 = _S1054 > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, hTMax_1)) ;
                                if(layeredBsdfCompiled_0)
                                {

#line 3863
                                    ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3863
                                }
                                else
                                {

#line 3863
                                    ok_0 = false;

#line 3863
                                }

#line 3863
                                if(ok_0)
                                {

#line 3863
                                    w_15 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 0.0f, albedo_8), float3((&surf_3)->iridescence_0) );

#line 3863
                                }
                                else
                                {

#line 3863
                                    w_15 = fD_0;

#line 3863
                                }

                                if(layeredBsdfCompiled_0)
                                {

#line 3865
                                    wEnv_0 = G1Aniso_0(wiL_24, alphaX_1, _S812);

#line 3865
                                }
                                else
                                {

#line 3865
                                    wEnv_0 = G1_0(max(_S1054, 0.0f), _S812);

#line 3865
                                }
                                float3 _S1056 = w_15 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((wEnv_0 * coatBaseScale_0)) ;

#line 3866
                                ok_0 = _S1055;

#line 3866
                                sTr_1 = wiL_24;

#line 3866
                                li_0 = 1U;

#line 3866
                                w_15 = _S1056;

#line 3856
                            }
                            else
                            {

#line 3870
                                float3 _S1057 = cosineLocal_0(u1_9, u2_9);
                                float3 _S1058 = albedo_8 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3871
                                ok_0 = true;

#line 3871
                                sTr_1 = _S1057;

#line 3871
                                li_0 = 0U;

#line 3871
                                w_15 = _S1058;

#line 3856
                            }

#line 3856
                            refracted_1 = false;

#line 3828
                        }

#line 3816
                    }

#line 3809
                }

#line 3801
            }

#line 3720
        }

#line 3878
        if(hasGuideCell_0)
        {


            float _S1059 = Rng_next_0(&rng_6);

#line 3882
            if(_S1059 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_1 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_9, u2_9, &gPdf_0);
                float _S1060 = dot(wiW_1, n_22);

#line 3887
                float3 gWiL_0 = float3(dot(wiW_1, T_2), dot(wiW_1, B_2), _S1060);
                if(_S1060 <= 9.9999997473787516e-05f)
                {

#line 3888
                    guidedUsed_0 = true;

#line 3888
                }
                else
                {

#line 3888
                    guidedUsed_0 = (dot(wiW_1, ng_2)) <= 0.0f;

#line 3888
                }

#line 3888
                if(guidedUsed_0)
                {

#line 3888
                    lobeCls_0 = li_0;

#line 3888
                    refracted_0 = refracted_1;

#line 3888
                    qFinal_0 = 0.0f;

#line 3888
                    wiL_7 = sTr_1;

#line 3888
                    w_16 = w_15;

#line 3888
                }
                else
                {

#line 3888
                    thread Surface_0 _S1061 = surf_3;

#line 3888
                    float _S1062 = reflectivePdf_0(&_S1061, woL_8, gWiL_0);

#line 3898
                    float qFinal_1 = 0.5f * _S1062 + 0.5f * gPdf_0;

#line 3898
                    thread Surface_0 _S1063 = surf_3;

#line 3898
                    Lobes_0 _S1064 = evalLobes_0(&_S1063, woL_8, gWiL_0, kernelContext_56);

                    float3 _S1065 = (_S1064.diffuse_0 + _S1064.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3900
                    lobeCls_0 = 0U;

#line 3900
                    refracted_0 = false;

#line 3900
                    qFinal_0 = qFinal_1;

#line 3900
                    wiL_7 = gWiL_0;

#line 3900
                    w_16 = _S1065;

#line 3888
                }

#line 3888
                ok_1 = !guidedUsed_0;

#line 3882
            }
            else
            {

#line 3904
                if(ok_0)
                {

#line 3904
                    guidedUsed_0 = !refracted_1;

#line 3904
                }
                else
                {

#line 3904
                    guidedUsed_0 = false;

#line 3904
                }

#line 3904
                if(guidedUsed_0)
                {

                    float3 wiW_2 = normalize(float3(sTr_1.x)  * T_2 + float3(sTr_1.y)  * B_2 + float3(sTr_1.z)  * n_22);

#line 3907
                    thread Surface_0 _S1066 = surf_3;

#line 3907
                    float _S1067 = reflectivePdf_0(&_S1066, woL_8, sTr_1);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_2);
                    float qFinal_2 = 0.5f * _S1067 + 0.5f * gPdf_1;

#line 3910
                    thread Surface_0 _S1068 = surf_3;

#line 3910
                    Lobes_0 _S1069 = evalLobes_0(&_S1068, woL_8, sTr_1, kernelContext_56);

                    float3 _S1070 = (_S1069.diffuse_0 + _S1069.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3912
                    qFinal_0 = qFinal_2;

#line 3912
                    w_16 = _S1070;

#line 3904
                }
                else
                {

#line 3904
                    qFinal_0 = 0.0f;

#line 3904
                    w_16 = w_15;

#line 3904
                }

#line 3904
                ok_1 = ok_0;

#line 3904
                lobeCls_0 = li_0;

#line 3904
                refracted_0 = refracted_1;

#line 3904
                wiL_7 = sTr_1;

#line 3882
            }

#line 3882
            guidedUsed_0 = true;

#line 3878
        }
        else
        {

#line 3878
            ok_1 = ok_0;

#line 3878
            lobeCls_0 = li_0;

#line 3878
            refracted_0 = refracted_1;

#line 3878
            guidedUsed_0 = false;

#line 3878
            qFinal_0 = 0.0f;

#line 3878
            wiL_7 = sTr_1;

#line 3878
            w_16 = w_15;

#line 3878
        }

#line 3917
        if(!ok_1)
        {

#line 3917
            lambda_1 = lambda_2;

#line 3917
            alive_0 = false;

#line 3917
            thr_1 = thr_5;
            break;
        }

#line 3919
        if(_S647)
        {

#line 3919
            cls_5 = lobeCls_0;

#line 3919
        }
        else
        {

#line 3919
            cls_5 = cls_4;

#line 3919
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 3922
            wDistant_0 = 0.0f;

#line 3922
        }
        else
        {

#line 3922
            if(guidedUsed_0)
            {

#line 3922
                wDistant_0 = qFinal_0;

#line 3922
            }
            else
            {

#line 3922
                thread Surface_0 _S1071 = surf_3;

#line 3922
                float _S1072 = reflectivePdf_0(&_S1071, woL_8, wiL_7);

#line 3922
                wDistant_0 = _S1072;

#line 3922
            }

#line 3922
        }

#line 3922
        st_2->qPrev_0 = wDistant_0;
        st_2->prevInst_0 = _S645 + 1U;

        float3 dir_10 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_22);

        float side_0 = dot(dir_10, ng_2);
        if(refracted_0)
        {

#line 3928
            _S868 = side_0 >= 0.0f;

#line 3928
        }
        else
        {

#line 3928
            _S868 = side_0 <= 0.0f;

#line 3928
        }

#line 3928
        if(_S868)
        {

#line 3928
            dir_9 = dir_10;

#line 3928
            cls_4 = cls_5;

#line 3928
            lambda_1 = lambda_2;

#line 3928
            alive_0 = false;

#line 3928
            thr_1 = thr_5;
            break;
        }

#line 3930
        if(side_0 > 0.0f)
        {

#line 3930
            sTr_2 = hDir_0;

#line 3930
        }
        else
        {

#line 3930
            sTr_2 = offsetRayT_0(hit_2, - ng_2, _S662);

#line 3930
        }
        float3 thr_7 = thr_5 * w_16;

        if(depth_6 >= (kernelContext_56->params_0)[int(82)])
        {
            float pr_3 = clamp(max(thr_7.x, max(thr_7.y, thr_7.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S1073 = Rng_next_0(&rng_6);

#line 3936
            if(_S1073 > pr_3)
            {

#line 3936
                org_7 = sTr_2;

#line 3936
                dir_9 = dir_10;

#line 3936
                cls_4 = cls_5;

#line 3936
                lambda_1 = lambda_2;

#line 3936
                alive_0 = false;

#line 3936
                thr_1 = thr_7;
                break;
            }

#line 3937
            thr_1 = thr_7 / float3(pr_3) ;

#line 3933
        }
        else
        {

#line 3933
            thr_1 = thr_7;

#line 3933
        }

#line 2002
        uint _S1074 = once_0 + 1U;

#line 2002
        org_7 = sTr_2;

#line 2002
        dir_9 = dir_10;

#line 2002
        cls_4 = cls_5;

#line 2002
        lambda_1 = lambda_2;

#line 2002
        once_0 = _S1074;

#line 2002
    }

#line 3941
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_7;
    st_2->dir_0 = dir_9;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->lambda_0 = lambda_1;
    if(depth_6 == 0U)
    {

#line 3947
        _S594 = st_2->gi_0;

#line 3947
    }
    else
    {

#line 3947
        _S594 = false;

#line 3947
    }

#line 3947
    if(_S594)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 3950
        k_7 = 0U;
        for(;;)
        {

#line 3951
            if(k_7 < 3U)
            {
            }
            else
            {

#line 3951
                break;
            }
            *(kernelContext_56->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_56->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3951
            k_7 = k_7 + 1U;

#line 3951
        }

#line 3956
        *(kernelContext_56->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3947
    }

#line 3958
    return alive_0;
}


#line 34 "shaders/include/wf_state.slang"
void putF_0(uint f_7, uint p_32, float v_21, KernelContext_0 thread* kernelContext_57)
{

#line 34
    uint _S1075 = pathCount_0(kernelContext_57);

#line 34
    *(kernelContext_57->state_0+(f_7 * _S1075 + p_32)) = (as_type<uint>((v_21)));

#line 34
    return;
}


#line 36
void put3_0(uint f_8, uint p_33, float3 v_22, KernelContext_0 thread* kernelContext_58)
{

#line 36
    putF_0(f_8, p_33, v_22.x, kernelContext_58);

#line 36
    putF_0(f_8 + 1U, p_33, v_22.y, kernelContext_58);

#line 36
    putF_0(f_8 + 2U, p_33, v_22.z, kernelContext_58);

#line 36
    return;
}


#line 44
void storePath_0(const PathState_0 thread* s_26, uint p_34, KernelContext_0 thread* kernelContext_59)
{

#line 44
    uint _S1076 = pathCount_0(kernelContext_59);

#line 44
    put3_0(0U, p_34, s_26->org_0, kernelContext_59);

#line 44
    put3_0(3U, p_34, s_26->dir_0, kernelContext_59);

#line 44
    put3_0(6U, p_34, s_26->thr_0, kernelContext_59);

#line 50
    *(kernelContext_59->state_0+(9U * _S1076 + p_34)) = s_26->rng_0;
    uint device* _S1077 = kernelContext_59->state_0+(10U * _S1076 + p_34);

#line 51
    uint _S1078 = s_26->cls_0;

#line 51
    uint _S1079;
    if(s_26->misPrev_0)
    {

#line 52
        _S1079 = 16U;

#line 52
    }
    else
    {

#line 52
        _S1079 = 0U;

#line 52
    }

#line 52
    uint _S1080 = _S1078 | _S1079;
    if(s_26->restir_1)
    {

#line 53
        _S1079 = 32U;

#line 53
    }
    else
    {

#line 53
        _S1079 = 0U;

#line 53
    }

#line 53
    uint _S1081 = _S1080 | _S1079;
    if(s_26->gi_0)
    {

#line 54
        _S1079 = 64U;

#line 54
    }
    else
    {

#line 54
        _S1079 = 0U;

#line 54
    }

#line 54
    uint _S1082 = _S1081 | _S1079;
    if(s_26->prevTransmissive_0)
    {

#line 55
        _S1079 = 128U;

#line 55
    }
    else
    {

#line 55
        _S1079 = 0U;

#line 55
    }

#line 51
    *_S1077 = (_S1082 | _S1079) | ((s_26->prevInst_0) << 8U);

#line 51
    putF_0(11U, p_34, s_26->pathLen_0, kernelContext_59);

#line 51
    putF_0(12U, p_34, s_26->qPrev_0, kernelContext_59);

#line 51
    put3_0(13U, p_34, (&s_26->parts_0)->total_0, kernelContext_59);

#line 51
    putF_0(16U, p_34, s_26->lambda_0, kernelContext_59);

#line 61
    *(kernelContext_59->state_0+(17U * _S1076 + p_34)) = s_26->prevN_0;

#line 61
    putF_0(18U, p_34, s_26->prevPTree_0, kernelContext_59);

#line 61
    putF_0(19U, p_34, s_26->prevPEnv_0, kernelContext_59);

#line 61
    bool _S1083;


    if(lightingCompiled_0)
    {

#line 64
        _S1083 = kernelContext_59->params_0[int(28)] != 0U;

#line 64
    }
    else
    {

#line 64
        _S1083 = false;

#line 64
    }

#line 64
    if(_S1083)
    {

#line 64
        put3_0(20U, p_34, (&s_26->parts_0)->directDiffuse_0, kernelContext_59);

#line 64
        put3_0(23U, p_34, (&s_26->parts_0)->indirectDiffuse_0, kernelContext_59);

#line 64
        put3_0(26U, p_34, (&s_26->parts_0)->specular_0, kernelContext_59);

#line 64
        put3_0(29U, p_34, (&s_26->parts_0)->transmission_0, kernelContext_59);

#line 64
        put3_0(32U, p_34, (&s_26->parts_0)->emission_0, kernelContext_59);

#line 64
        putF_0(35U, p_34, s_26->visLit_0, kernelContext_59);

#line 64
        putF_0(36U, p_34, s_26->visTotal_0, kernelContext_59);

#line 64
    }

#line 74
    return;
}


#line 4006 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_60)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_60->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_60->restir_0+so_3);
    float m_1 = *(kernelContext_60->restir_0+(so_3 + 1U)) + 1.0f;
    float _S1084 = *(kernelContext_60->restir_0+(so_3 + 2U));
    float3 _S1085 = float3(*(kernelContext_60->restir_0+(so_3 + 3U)), *(kernelContext_60->restir_0+(so_3 + 4U)), *(kernelContext_60->restir_0+(so_3 + 5U)));
    float3 _S1086 = float3(*(kernelContext_60->restir_0+(so_3 + 6U)), *(kernelContext_60->restir_0+(so_3 + 7U)), *(kernelContext_60->restir_0+(so_3 + 8U)));
    float3 _S1087 = float3(*(kernelContext_60->restir_0+(so_3 + 9U)), *(kernelContext_60->restir_0+(so_3 + 10U)), *(kernelContext_60->restir_0+(so_3 + 11U)));
    float3 _S1088 = float3(*(kernelContext_60->restir_0+(so_3 + 12U)), *(kernelContext_60->restir_0+(so_3 + 13U)), *(kernelContext_60->restir_0+(so_3 + 14U)));
    float _S1089 = *(kernelContext_60->restir_0+(so_3 + 15U));

#line 4017
    float _S1090 = *(kernelContext_60->restir_0+(so_3 + 16U));

#line 4017
    float _S1091 = *(kernelContext_60->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_60->restir_0+(so_3 + 18U)), *(kernelContext_60->restir_0+(so_3 + 19U)), *(kernelContext_60->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_60->restir_0+(so_3 + 21U));

#line 4019
    bool own_0;
    if((as_type<uint>((*(kernelContext_60->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 4020
        own_0 = qPrev_1 > 0.0f;

#line 4020
    }
    else
    {

#line 4020
        own_0 = false;

#line 4020
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 4021
    float pSel_4;

#line 4021
    float wsum_6;

#line 4021
    float W_1;

#line 4021
    float3 lSel_2;

#line 4021
    float3 cSel_2;

#line 4021
    float3 xSel_2;

#line 4021
    float3 nSel_2;

#line 4021
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_16;
            (&r_16)->state_1 = pcg_0(pixel_11 ^ (pcg_0(kernelContext_60->params_0[int(6)] * 2246822507U + 4660U + kernelContext_60->params_0[int(43)] * 1759714724U)));
            float _S1092 = Rng_next_0(&r_16);

#line 4033
            if((_S1092 * wsum_7) < wOwn_0)
            {


                float3 _S1093 = float3(*(kernelContext_60->restir_0+(co_3 + 16U)), *(kernelContext_60->restir_0+(co_3 + 17U)), *(kernelContext_60->restir_0+(co_3 + 18U)));
                float3 _S1094 = float3(*(kernelContext_60->restir_0+(co_3 + 19U)), *(kernelContext_60->restir_0+(co_3 + 20U)), *(kernelContext_60->restir_0+(co_3 + 21U)));
                if(_S1089 > 9.9999997473787516e-05f)
                {

#line 4039
                    pSel_4 = giTotal_0.x / _S1089;

#line 4039
                }
                else
                {

#line 4039
                    pSel_4 = 0.0f;

#line 4039
                }

#line 4039
                if(_S1090 > 9.9999997473787516e-05f)
                {

#line 4039
                    wsum_6 = giTotal_0.y / _S1090;

#line 4039
                }
                else
                {

#line 4039
                    wsum_6 = 0.0f;

#line 4039
                }

#line 4039
                if(_S1091 > 9.9999997473787516e-05f)
                {

#line 4039
                    W_1 = giTotal_0.z / _S1091;

#line 4039
                }
                else
                {

#line 4039
                    W_1 = 0.0f;

#line 4039
                }

#line 4039
                float3 _S1095 = float3(pSel_4, wsum_6, W_1);

#line 4039
                pSel_4 = pOwn_0;

#line 4039
                lSel_2 = _S1095;

#line 4039
                cSel_2 = cOwn_0;

#line 4039
                xSel_2 = _S1093;

#line 4039
                nSel_2 = _S1094;

#line 4033
            }
            else
            {

#line 4033
                pSel_4 = _S1084;

#line 4033
                lSel_2 = _S1088;

#line 4033
                cSel_2 = _S1085;

#line 4033
                xSel_2 = _S1086;

#line 4033
                nSel_2 = _S1087;

#line 4033
            }

#line 4033
            wsum_6 = wsum_7;

#line 4027
        }
        else
        {

#line 4027
            pSel_4 = _S1084;

#line 4027
            lSel_2 = _S1088;

#line 4027
            cSel_2 = _S1085;

#line 4027
            xSel_2 = _S1086;

#line 4027
            nSel_2 = _S1087;

#line 4027
            wsum_6 = wsum_5;

#line 4027
        }

#line 4027
        result_0 = d0_0;

#line 4023
    }
    else
    {

#line 4044
        float3 result_1 = d0_0 + giTotal_0;

#line 4044
        pSel_4 = _S1084;

#line 4044
        lSel_2 = _S1088;

#line 4044
        cSel_2 = _S1085;

#line 4044
        xSel_2 = _S1086;

#line 4044
        nSel_2 = _S1087;

#line 4044
        wsum_6 = wsum_5;

#line 4044
        result_0 = result_1;

#line 4023
    }

#line 4049
    if(pSel_4 > 0.0f)
    {

#line 4049
        W_1 = wsum_6 / (m_1 * pSel_4);

#line 4049
    }
    else
    {

#line 4049
        W_1 = 0.0f;

#line 4049
    }
    if(!isfinite(W_1))
    {

#line 4050
        own_0 = true;

#line 4050
    }
    else
    {

#line 4050
        own_0 = W_1 < 0.0f;

#line 4050
    }

#line 4050
    if(own_0)
    {

#line 4050
        own_0 = true;

#line 4050
    }
    else
    {

#line 4050
        own_0 = any(isnan(lSel_2));

#line 4050
    }

#line 4050
    if(own_0)
    {

#line 4050
        own_0 = true;

#line 4050
    }
    else
    {

#line 4050
        own_0 = any(isinf(lSel_2));

#line 4050
    }

#line 4050
    if(own_0)
    {


        float3 _S1096 = float3(0.0f) ;

#line 4054
        W_1 = 0.0f;

#line 4054
        lSel_2 = _S1096;

#line 4054
        pSel_4 = 0.0f;

#line 4050
    }

#line 4056
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 4056
    uint k_10 = 0U;
    for(;;)
    {

#line 4057
        if(k_10 < 3U)
        {
        }
        else
        {

#line 4057
            break;
        }
        *(kernelContext_60->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_60->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_60->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 4057
        k_10 = k_10 + 1U;

#line 4057
    }

#line 4063
    *(kernelContext_60->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_60->restir_0+(co_3 + 26U)) = m_1;
    float device* _S1097 = kernelContext_60->restir_0+(co_3 + 27U);

#line 4065
    if(pSel_4 > 0.0f)
    {

#line 4065
        k_10 = 1U;

#line 4065
    }
    else
    {

#line 4065
        k_10 = 0U;

#line 4065
    }

#line 4065
    *_S1097 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_61)
{

#line 4071
    Parts_0 _S1098 = st_3->parts_0;

#line 4071
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 4074
        visLit_1 = st_3->visLit_0;

#line 4074
    }
    else
    {

#line 4074
        visLit_1 = 0.0f;

#line 4074
    }

#line 4074
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 4075
        visTotal_1 = st_3->visTotal_0;

#line 4075
    }
    else
    {

#line 4075
        visTotal_1 = 0.0f;

#line 4075
    }

#line 4075
    float3 _S1099 = (&st_3->parts_0)->total_0;

#line 4075
    bool _S1100;

    if(restirCompiled_0)
    {

#line 4077
        _S1100 = st_3->gi_0;

#line 4077
    }
    else
    {

#line 4077
        _S1100 = false;

#line 4077
    }

#line 4077
    float3 radiance_0;

#line 4077
    if(_S1100)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 4082
            *(kernelContext_61->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 4081
        }

#line 4081
        float3 _S1101 = giFinish_0(_S1099, pixel_12, kernelContext_61);

#line 4081
        radiance_0 = _S1101;

#line 4077
    }
    else
    {

#line 4077
        radiance_0 = _S1099;

#line 4077
    }

#line 4085
    if(any(isnan(radiance_0)))
    {

#line 4085
        _S1100 = true;

#line 4085
    }
    else
    {

#line 4085
        _S1100 = any(isinf(radiance_0));

#line 4085
    }

#line 4085
    Parts_0 parts_1;

#line 4085
    if(_S1100)
    {
        float3 _S1102 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 4088
            (&parts_1)->total_0 = _S1102;

#line 4088
            (&parts_1)->directDiffuse_0 = _S1102;

#line 4088
            (&parts_1)->indirectDiffuse_0 = _S1102;

#line 4088
            (&parts_1)->specular_0 = _S1102;

#line 4088
            (&parts_1)->transmission_0 = _S1102;

#line 4088
            (&parts_1)->emission_0 = _S1102;

#line 4088
            visLit_1 = 0.0f;

#line 4088
            visTotal_1 = 0.0f;

#line 4088
        }
        else
        {

#line 4088
            parts_1 = _S1098;

#line 4088
        }

#line 4088
        radiance_0 = _S1102;

#line 4085
    }
    else
    {

#line 4085
        parts_1 = _S1098;

#line 4085
    }

#line 4096
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_61->params_0[int(32)] != 0U)
    {
        float l_12 = lum_0(radiance_0);
        uint _S1103 = 3U * pixel_12;

#line 4100
        float device* _S1104 = kernelContext_61->pixelStats_0+_S1103;

#line 4100
        *_S1104 = *_S1104 + 1.0f;
        float device* _S1105 = kernelContext_61->pixelStats_0+(_S1103 + 1U);

#line 4101
        *_S1105 = *_S1105 + l_12;
        float device* _S1106 = kernelContext_61->pixelStats_0+(_S1103 + 2U);

#line 4102
        *_S1106 = *_S1106 + l_12 * l_12;

#line 4097
    }

#line 4105
    if(lightingCompiled_0)
    {

#line 4105
        _S1100 = kernelContext_61->params_0[int(28)] != 0U;

#line 4105
    }
    else
    {

#line 4105
        _S1100 = false;

#line 4105
    }

#line 4105
    if(_S1100)
    {
        uint lo_1 = 89U * pixel_12;

#line 4073
        Parts_0 _S1107 = parts_1;

#line 4108
        float3 _S1108 = float3(0.0f) ;

#line 4108
        if(any((parts_1.directDiffuse_0) != _S1108))
        {
            float device* _S1109 = kernelContext_61->lighting_0+lo_1;

#line 4110
            *_S1109 = *_S1109 + _S1107.directDiffuse_0.x;
            float device* _S1110 = kernelContext_61->lighting_0+(lo_1 + 1U);

#line 4111
            *_S1110 = *_S1110 + _S1107.directDiffuse_0.y;
            float device* _S1111 = kernelContext_61->lighting_0+(lo_1 + 2U);

#line 4112
            *_S1111 = *_S1111 + _S1107.directDiffuse_0.z;

#line 4108
        }

#line 4073
        Parts_0 _S1112 = parts_1;

#line 4114
        if(any((parts_1.indirectDiffuse_0) != _S1108))
        {
            float device* _S1113 = kernelContext_61->lighting_0+(lo_1 + 3U);

#line 4116
            *_S1113 = *_S1113 + _S1112.indirectDiffuse_0.x;
            float device* _S1114 = kernelContext_61->lighting_0+(lo_1 + 4U);

#line 4117
            *_S1114 = *_S1114 + _S1112.indirectDiffuse_0.y;
            float device* _S1115 = kernelContext_61->lighting_0+(lo_1 + 5U);

#line 4118
            *_S1115 = *_S1115 + _S1112.indirectDiffuse_0.z;

#line 4114
        }

#line 4073
        Parts_0 _S1116 = parts_1;

#line 4120
        if(any((parts_1.specular_0) != _S1108))
        {
            float device* _S1117 = kernelContext_61->lighting_0+(lo_1 + 6U);

#line 4122
            *_S1117 = *_S1117 + _S1116.specular_0.x;
            float device* _S1118 = kernelContext_61->lighting_0+(lo_1 + 7U);

#line 4123
            *_S1118 = *_S1118 + _S1116.specular_0.y;
            float device* _S1119 = kernelContext_61->lighting_0+(lo_1 + 8U);

#line 4124
            *_S1119 = *_S1119 + _S1116.specular_0.z;

#line 4120
        }

#line 4073
        Parts_0 _S1120 = parts_1;

#line 4126
        if(any((parts_1.transmission_0) != _S1108))
        {
            float device* _S1121 = kernelContext_61->lighting_0+(lo_1 + 9U);

#line 4128
            *_S1121 = *_S1121 + _S1120.transmission_0.x;
            float device* _S1122 = kernelContext_61->lighting_0+(lo_1 + 10U);

#line 4129
            *_S1122 = *_S1122 + _S1120.transmission_0.y;
            float device* _S1123 = kernelContext_61->lighting_0+(lo_1 + 11U);

#line 4130
            *_S1123 = *_S1123 + _S1120.transmission_0.z;

#line 4126
        }

#line 4073
        Parts_0 _S1124 = parts_1;

#line 4132
        if(any((parts_1.emission_0) != _S1108))
        {
            float device* _S1125 = kernelContext_61->lighting_0+(lo_1 + 12U);

#line 4134
            *_S1125 = *_S1125 + _S1124.emission_0.x;
            float device* _S1126 = kernelContext_61->lighting_0+(lo_1 + 13U);

#line 4135
            *_S1126 = *_S1126 + _S1124.emission_0.y;
            float device* _S1127 = kernelContext_61->lighting_0+(lo_1 + 14U);

#line 4136
            *_S1127 = *_S1127 + _S1124.emission_0.z;

#line 4132
        }

#line 4138
        if(visLit_1 != 0.0f)
        {

#line 4139
            float device* _S1128 = kernelContext_61->lighting_0+(lo_1 + 15U);

#line 4139
            *_S1128 = *_S1128 + visLit_1;

#line 4138
        }

        if(visTotal_1 != 0.0f)
        {

#line 4141
            float device* _S1129 = kernelContext_61->lighting_0+(lo_1 + 16U);

#line 4141
            *_S1129 = *_S1129 + visTotal_1;

#line 4140
        }

#line 4105
    }

#line 4143
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_13, KernelContext_0 thread* kernelContext_62)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 4148
    finishPathInto_0(st_4, pixel_13, &accRad_1, kernelContext_62);

    uint o_22 = 3U * pixel_13;
    float device* _S1130 = kernelContext_62->accum_0+o_22;

#line 4151
    *_S1130 = *_S1130 + accRad_1.x;
    float device* _S1131 = kernelContext_62->accum_0+(o_22 + 1U);

#line 4152
    *_S1131 = *_S1131 + accRad_1.y;
    float device* _S1132 = kernelContext_62->accum_0+(o_22 + 2U);

#line 4153
    *_S1132 = *_S1132 + accRad_1.z;
    return;
}


#line 13 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* restir_2 [[buffer(19)]], float device* vnormals_1 [[buffer(16)]], uint device* guideGrid_2 [[buffer(27)]], uint device* sceneExt_9 [[buffer(28)]], uint device* queueOut_1 [[buffer(23)]], uint device* shadowQueue_1 [[buffer(26)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 13
    thread KernelContext_0 kernelContext_63;

#line 13
    (&kernelContext_63)->params_0 = params_1;

#line 13
    (&kernelContext_63)->counts_0 = counts_1;

#line 13
    (&kernelContext_63)->queueIn_0 = queueIn_1;

#line 13
    (&kernelContext_63)->state_0 = state_2;

#line 13
    (&kernelContext_63)->hits_0 = hits_1;

#line 13
    (&kernelContext_63)->lighting_0 = lighting_1;

#line 13
    (&kernelContext_63)->emitCdf_0 = emitCdf_1;

#line 13
    (&kernelContext_63)->lights_0 = lights_1;

#line 13
    (&kernelContext_63)->emitters_0 = emitters_1;

#line 13
    (&kernelContext_63)->envMarginal_0 = envMarginal_1;

#line 13
    (&kernelContext_63)->envCond_0 = envCond_1;

#line 13
    (&kernelContext_63)->envPixels_0 = envPixels_1;

#line 13
    (&kernelContext_63)->scene_0 = scene_1;

#line 13
    (&kernelContext_63)->instances_0 = instances_1;

#line 13
    (&kernelContext_63)->materials_0 = materials_1;

#line 13
    (&kernelContext_63)->indices_0 = indices_1;

#line 13
    (&kernelContext_63)->positions_0 = positions_1;

#line 13
    (&kernelContext_63)->uvs_0 = uvs_1;

#line 13
    (&kernelContext_63)->texInfo_0 = texInfo_1;

#line 13
    (&kernelContext_63)->texHeap_0 = texHeap_1;

#line 13
    (&kernelContext_63)->restir_0 = restir_2;

#line 13
    (&kernelContext_63)->vnormals_0 = vnormals_1;

#line 13
    (&kernelContext_63)->guideGrid_0 = guideGrid_2;

#line 13
    (&kernelContext_63)->sceneExt_0 = sceneExt_9;

#line 13
    (&kernelContext_63)->queueOut_0 = queueOut_1;

#line 13
    (&kernelContext_63)->shadowQueue_0 = shadowQueue_1;

#line 13
    (&kernelContext_63)->pixelStats_0 = pixelStats_1;

#line 13
    (&kernelContext_63)->accum_0 = accum_1;

    uint d_11 = params_1[int(30)];
    uint i_9 = tid_0.x;
    if(i_9 >= (*(counts_1+d_11)))
    {

#line 18
        return;
    }

#line 18
    uint _S1133 = queuedPath_0(i_9, d_11, &kernelContext_63);

#line 18
    PathState_0 _S1134 = loadPath_0(_S1133, d_11, &kernelContext_63);

    thread PathState_0 st_5 = _S1134;
    uint ho_0 = 5U * _S1133;
    uint device* _S1135 = (&kernelContext_63)->hits_0+ho_0;

#line 22
    uint inst_6 = *_S1135;
    thread Hit_0 h_22;
    bool _S1136 = (*_S1135) != 4294967295U;

#line 24
    (&h_22)->hit_0 = _S1136;

#line 24
    uint _S1137;
    if(_S1136)
    {

#line 25
        _S1137 = inst_6;

#line 25
    }
    else
    {

#line 25
        _S1137 = 0U;

#line 25
    }

#line 25
    (&h_22)->inst_4 = _S1137;
    (&h_22)->prim_2 = *((&kernelContext_63)->hits_0+(ho_0 + 1U));
    (&h_22)->t_9 = (as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 2U)))));
    (&h_22)->bary_3 = float2((as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 3U))))), (as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 4U))))));
    (&h_22)->hasBary_0 = true;


    uint _S1138 = (&kernelContext_63)->params_0[int(6)];

#line 32
    thread Hit_0 _S1139 = h_22;

#line 31
    thread ShadowRay_0 shadow_0;

#line 31
    bool _S1140 = shadePathCoreGuided_0(&st_5, &_S1139, d_11, _S1133, _S1138, &shadow_0, (&kernelContext_63)->guideGrid_0, (&kernelContext_63)->sceneExt_0, &kernelContext_63);

#line 31
    bool cont_0;
    if(_S1140)
    {

#line 32
        cont_0 = (d_11 + 1U) < ((&kernelContext_63)->params_0)[int(7)];

#line 32
    }
    else
    {

#line 32
        cont_0 = false;

#line 32
    }
    if(cont_0)
    {

#line 33
        thread PathState_0 _S1141 = st_5;

#line 33
        storePath_0(&_S1141, _S1133, &kernelContext_63);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_63)->counts_0+(d_11 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_63)->queueOut_0+slot_3) = _S1133;
        if(deferredShadowCompiled_0)
        {

#line 39
            cont_0 = (&shadow_0)->valid_1;

#line 39
        }
        else
        {

#line 39
            cont_0 = false;

#line 39
        }

#line 39
        if(cont_0)
        {

            uint sSlot_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_63)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_4 = 12U * sSlot_0;
            *((&kernelContext_63)->shadowQueue_0+so_4) = (as_type<uint>(((&shadow_0)->org_6.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 1U)) = (as_type<uint>(((&shadow_0)->org_6.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 2U)) = (as_type<uint>(((&shadow_0)->org_6.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_2)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 4U)) = (as_type<uint>(((&shadow_0)->dir_8.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 5U)) = (as_type<uint>(((&shadow_0)->dir_8.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 6U)) = (as_type<uint>(((&shadow_0)->dir_8.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 7U)) = _S1133 << 1U;
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_2.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_2.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_2.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 11U)) = 0U;

#line 39
        }

#line 33
    }
    else
    {

#line 58
        if(deferredShadowCompiled_0)
        {

#line 58
            cont_0 = (&shadow_0)->valid_1;

#line 58
        }
        else
        {

#line 58
            cont_0 = false;

#line 58
        }

#line 58
        if(cont_0)
        {

#line 58
            put3_0(13U, _S1133, (&(&st_5)->parts_0)->total_0, &kernelContext_63);

#line 64
            uint sSlot_1 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_63)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_5 = 12U * sSlot_1;
            *((&kernelContext_63)->shadowQueue_0+so_5) = (as_type<uint>(((&shadow_0)->org_6.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 1U)) = (as_type<uint>(((&shadow_0)->org_6.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 2U)) = (as_type<uint>(((&shadow_0)->org_6.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_2)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 4U)) = (as_type<uint>(((&shadow_0)->dir_8.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 5U)) = (as_type<uint>(((&shadow_0)->dir_8.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 6U)) = (as_type<uint>(((&shadow_0)->dir_8.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 7U)) = (_S1133 << 1U) | 1U;
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_2.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_2.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_2.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 11U)) = 0U;

#line 58
        }
        else
        {

#line 58
            thread PathState_0 _S1142 = st_5;

#line 58
            finishPath_0(&_S1142, _S1133, &kernelContext_63);

#line 58
        }

#line 33
    }

#line 83
    return;
}

