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
            

#line 82 "shaders/include/pt_core.slang"
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

#line 79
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


#line 124 "shaders/include/pt_core.slang"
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


#line 46 "shaders/include/pt_core.slang"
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


#line 101 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 122
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 134
    uint _S3 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S3].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S3].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 142
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 1175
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

#line 1184
    float _S5 = min(floor(_S4), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S5 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S4 - _S5)) );
}


#line 108
struct Rng_0
{
    uint state_1;
};


#line 111
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S6 = pcg_0(this_0->state_1);

#line 113
    this_0->state_1 = _S6;
    return float(_S6 >> 8U) * 5.9604644775390625e-08f;
}


#line 688
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 1140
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


#line 1195
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1199
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 1200
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 1200
    }
    else
    {

#line 1200
        fullW_0 = w_1;

#line 1200
    }

#line 1200
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 1201
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 1201
    }
    else
    {

#line 1201
        fullH_0 = h_0;

#line 1201
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1207
    float _S7 = pf_0(2U, kernelContext_2);

#line 1207
    float _S8 = pf_0(105U, kernelContext_2);

#line 1207
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 1209
        float _S9 = pf_0(105U, kernelContext_2);

#line 1209
        pixelAspect_0 = _S9;

#line 1209
    }
    else
    {

#line 1209
        pixelAspect_0 = 1.0f;

#line 1209
    }
    float _S10 = float(fullW_0);

#line 1210
    float _S11 = float(fullH_0);

#line 1210
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 1211
    float _S13 = pf_0(39U, kernelContext_2);

#line 1211
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 1212
    float _S15 = pf_0(40U, kernelContext_2);

#line 1212
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 1213
    float3 lens_0;
    if(isOrtho_0)
    {

#line 1214
        lens_0 = float3(u_0, v_1, 0.0f);

#line 1214
    }
    else
    {

#line 1214
        lens_0 = float3(0.0f) ;

#line 1214
    }

#line 1214
    float _S16 = pf_0(3U, kernelContext_2);

#line 1214
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 1220
        float _S18 = pf_0(104U, kernelContext_2);

#line 1220
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 1221
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 1225
            lens_0 = lens_1;

#line 1225
            dc_0 = _S20;

#line 1221
        }
        else
        {

#line 1229
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 1229
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 1231
            lens_0 = lens_2;

#line 1231
            dc_0 = _S23;

#line 1221
        }

#line 1217
    }
    else
    {

#line 1236
        if(isOrtho_0)
        {

#line 1236
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 1236
        }
        else
        {

#line 1236
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 1236
        }

#line 1217
    }

#line 1238
    thread PathState_0 s_1;

#line 1238
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 1242
        float st_0 = _S25 * _S24;

#line 1242
        float _S26 = pf_0(9U, kernelContext_2);

#line 1242
        float _S27 = pf_0(13U, kernelContext_2);

#line 1242
        float _S28 = pf_0(17U, kernelContext_2);

#line 1249
        float3 _S29 = float3(_S26, _S27, _S28);

#line 1249
        float _S30 = pf_0(87U, kernelContext_2);

#line 1249
        float _S31 = pf_0(91U, kernelContext_2);

#line 1249
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 1248
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 1248
        float _S34 = pf_0(10U, kernelContext_2);

#line 1248
        float _S35 = pf_0(14U, kernelContext_2);

#line 1248
        float _S36 = pf_0(18U, kernelContext_2);

#line 1254
        float3 _S37 = float3(_S34, _S35, _S36);

#line 1254
        float _S38 = pf_0(88U, kernelContext_2);

#line 1254
        float _S39 = pf_0(92U, kernelContext_2);

#line 1254
        float _S40 = pf_0(96U, kernelContext_2);

#line 1253
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 1253
        float _S41 = pf_0(11U, kernelContext_2);

#line 1253
        float _S42 = pf_0(15U, kernelContext_2);

#line 1253
        float _S43 = pf_0(19U, kernelContext_2);

#line 1259
        float3 _S44 = float3(_S41, _S42, _S43);

#line 1259
        float _S45 = pf_0(89U, kernelContext_2);

#line 1259
        float _S46 = pf_0(93U, kernelContext_2);

#line 1259
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 1240
    }
    else
    {

#line 1240
        uint r_1 = 0U;

#line 1271
        for(;;)
        {

#line 1271
            if(r_1 < 3U)
            {
            }
            else
            {

#line 1271
                break;
            }
            uint _S48 = 4U * r_1;

#line 1273
            uint _S49 = 8U + _S48;

#line 1273
            uint _S50 = 9U + _S48;

#line 1273
            uint _S51 = 10U + _S48;

#line 1273
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

#line 1271
            r_1 = r_1 + 1U;

#line 1271
        }

#line 1276
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 1240
    }

#line 1278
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

#line 1294
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 1294
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 1294
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 1294
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 1294
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 1294
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 4010
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 4010
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 4010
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


#line 77 "shaders/include/pt_core.slang"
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


#line 83 "shaders/include/pt_core.slang"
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


#line 144 "shaders/include/pt_core.slang"
float3 clampIndirect_0(uint depth_2, float3 c_1, KernelContext_0 thread* kernelContext_8)
{
    float limit_0 = (as_type<float>((kernelContext_8->params_0[int(83)])));

#line 146
    bool _S155;
    if(depth_2 > 0U)
    {

#line 147
        _S155 = limit_0 > 0.0f;

#line 147
    }
    else
    {

#line 147
        _S155 = false;

#line 147
    }

#line 147
    float3 _S156;

#line 147
    if(_S155)
    {
        float _S157 = max(c_1.x, max(c_1.y, c_1.z));
        if(_S157 > limit_0)
        {

#line 150
            _S156 = c_1 * float3((limit_0 / _S157)) ;

#line 150
        }
        else
        {

#line 150
            _S156 = c_1;

#line 150
        }

#line 147
    }
    else
    {

#line 147
        _S156 = c_1;

#line 147
    }

#line 153
    return _S156;
}


#line 727
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_2)
{
    if(depth_3 == 0U)
    {

#line 730
        this_1->emission_0 = this_1->emission_0 + c_2;

#line 729
    }
    else
    {

#line 731
        if(cls_1 == 0U)
        {

#line 732
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_2;

#line 731
        }
        else
        {

#line 733
            if(cls_1 == 1U)
            {

#line 734
                this_1->specular_0 = this_1->specular_0 + c_2;

#line 733
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_2;

#line 733
            }

#line 731
        }

#line 729
    }

#line 737
    return;
}


#line 698
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_3, KernelContext_0 thread* kernelContext_9)
{

#line 698
    float3 _S158 = clampIndirect_0(depth_4, c_3, kernelContext_9);


    this_2->total_0 = this_2->total_0 + _S158;
    if(lightingCompiled_0)
    {

#line 703
        Parts_file_0(this_2, depth_4, cls_2, _S158);

#line 702
    }

    return;
}


#line 353
void addLightGroup_0(uint pixel_1, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_10)
{

#line 353
    bool _S159;

    if(any(isnan(rad_0)))
    {

#line 355
        _S159 = true;

#line 355
    }
    else
    {

#line 355
        _S159 = any(isinf(rad_0));

#line 355
    }

#line 355
    if(_S159)
    {

#line 356
        return;
    }

#line 357
    uint o_0 = 89U * pixel_1 + 65U + (group_0 & 7U) * 3U;
    float device* _S160 = kernelContext_10->lighting_0+o_0;

#line 358
    *_S160 = *_S160 + rad_0.x;
    float device* _S161 = kernelContext_10->lighting_0+(o_0 + 1U);

#line 359
    *_S161 = *_S161 + rad_0.y;
    float device* _S162 = kernelContext_10->lighting_0+(o_0 + 2U);

#line 360
    *_S162 = *_S162 + rad_0.z;
    return;
}


#line 952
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

#line 965
        return 0.0f;
    }

#line 965
    float3 _S163 = float3(0.5f) ;


    float r_2 = length(_S163 * (bmax_2 - bmin_2)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S163 * (bmin_2 + bmax_2) - p_6;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S164 = max(dist2_0, r_2 * r_2);



    bool _S165 = dist_0 > r_2;

#line 978
    float cosU_0;

#line 978
    float sinU_0;

#line 978
    if(_S165)
    {
        float _S166 = min(r_2 * invDist_0, 1.0f);

#line 980
        cosU_0 = sqrt(max(0.0f, 1.0f - _S166 * _S166));

#line 980
        sinU_0 = _S166;

#line 978
    }
    else
    {

#line 978
        cosU_0 = 0.0f;

#line 978
        sinU_0 = 1.0f;

#line 978
    }

#line 978
    bool _S167;

#line 985
    if(!isTransmissive_0)
    {

#line 985
        _S167 = _S165;

#line 985
    }
    else
    {

#line 985
        _S167 = false;

#line 985
    }

#line 985
    float cosIPrime_0;

#line 985
    if(_S167)
    {
        float cosI_0 = clamp(dot(n_1, ddir_0), -1.0f, 1.0f);
        if(cosI_0 < cosU_0)
        {

#line 988
            cosIPrime_0 = max(cosI_0 * cosU_0 + sqrt(max(0.0f, 1.0f - cosI_0 * cosI_0)) * sinU_0, 0.0f);

#line 988
        }
        else
        {

#line 988
            cosIPrime_0 = 1.0f;

#line 988
        }

#line 985
    }
    else
    {

#line 985
        cosIPrime_0 = 1.0f;

#line 985
    }

#line 994
    if(cosIPrime_0 <= 0.0f)
    {

#line 995
        return 0.0f;
    }

    if((flags_2 & 1U) == 0U)
    {

#line 998
        _S167 = _S165;

#line 998
    }
    else
    {

#line 998
        _S167 = false;

#line 998
    }

#line 998
    float emitFactor_0;

#line 998
    if(_S167)
    {

        if((flags_2 & 2U) != 0U)
        {

#line 1001
            emitFactor_0 = clamp(abs(dot(axis_0, ddir_0)), 0.0f, 1.0f);

#line 1001
        }
        else
        {

#line 1001
            emitFactor_0 = clamp(- dot(axis_0, ddir_0), -1.0f, 1.0f);

#line 1001
        }

#line 1001
        float cosT1_0;

#line 1001
        float sinT1_0;



        if(emitFactor_0 < cosU_0)
        {

            float cosT1_1 = clamp(emitFactor_0 * cosU_0 + sqrt(max(0.0f, 1.0f - emitFactor_0 * emitFactor_0)) * sinU_0, -1.0f, 1.0f);
            float _S168 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 1009
            cosT1_0 = cosT1_1;

#line 1009
            sinT1_0 = _S168;

#line 1005
        }
        else
        {

#line 1005
            cosT1_0 = 1.0f;

#line 1005
            sinT1_0 = 0.0f;

#line 1005
        }

#line 1005
        float cosTPrime_0;

#line 1012
        if(cosT1_0 < cosThetaO_0)
        {

#line 1012
            cosTPrime_0 = clamp(cosT1_0 * cosThetaO_0 + sinT1_0 * sinThetaO_0, -1.0f, 1.0f);

#line 1012
        }
        else
        {

#line 1012
            cosTPrime_0 = 1.0f;

#line 1012
        }

        if(cosTPrime_0 <= cosThetaE_0)
        {

#line 1015
            return 0.0f;
        }

#line 1015
        emitFactor_0 = max(cosTPrime_0, 9.9999997473787516e-05f);

#line 998
    }
    else
    {

#line 998
        emitFactor_0 = 1.0f;

#line 998
    }

#line 1018
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S164;
}


#line 320
float lum_0(float3 c_4)
{

#line 320
    return dot(c_4, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 905
uint packOct16_0(float3 n_2)
{
    float _S169 = n_2.z;
    float2 p_7 = n_2.xy * float2((1.0f / max(abs(n_2.x) + abs(n_2.y) + abs(_S169), 9.99999993922529029e-09f))) ;

#line 908
    float2 p_8;
    if(_S169 < 0.0f)
    {

#line 909
        float _S170;

        if((p_7.x) >= 0.0f)
        {

#line 911
            _S170 = 1.0f;

#line 911
        }
        else
        {

#line 911
            _S170 = -1.0f;

#line 911
        }

#line 911
        float _S171;

#line 911
        if((p_7.y) >= 0.0f)
        {

#line 911
            _S171 = 1.0f;

#line 911
        }
        else
        {

#line 911
            _S171 = -1.0f;

#line 911
        }

#line 911
        p_8 = (float2(1.0f)  - abs(p_7.yx)) * float2(_S170, _S171);

#line 909
    }
    else
    {

#line 909
        p_8 = p_7;

#line 909
    }

#line 916
    return (uint(int(round(clamp(p_8.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_8.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 1021
bool lightTreeSample_0(uint treeBase_1, float3 p_9, float3 n_3, bool isTransmissive_1, float u_1, uint thread* taggedId_0, float thread* pdf_0, KernelContext_0 thread* kernelContext_12)
{

    *pdf_0 = 1.0f;
    *taggedId_0 = 0U;

#line 1025
    uint node_0 = 0U;

#line 1025
    float _S172 = u_1;

#line 1025
    uint step_0 = 0U;
    for(;;)
    {

#line 1026
        if(step_0 < 34U)
        {
        }
        else
        {

#line 1026
            break;
        }
        uint o_2 = treeBase_1 + node_0 * 16U;
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_12->emitCdf_0[o_2 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 1030
            float _S173 = lightTreeImportance_0(treeBase_1, node_0, p_9, n_3, isTransmissive_1, kernelContext_12);


            if(_S173 <= 0.0f)
            {

#line 1034
                return false;
            }

#line 1035
            *taggedId_0 = (as_type<uint>((kernelContext_12->emitCdf_0[o_2 + 12U])));
            return true;
        }
        uint left_0 = (as_type<uint>((kernelContext_12->emitCdf_0[o_2 + 12U])));

#line 1038
        float _S174 = lightTreeImportance_0(treeBase_1, left_0, p_9, n_3, isTransmissive_1, kernelContext_12);

#line 1038
        float _S175 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_9, n_3, isTransmissive_1, kernelContext_12);



        float sum_0 = _S174 + _S175;
        if(sum_0 <= 0.0f)
        {

#line 1044
            return false;
        }

#line 1045
        float pl_0 = _S174 / sum_0;
        if(_S172 < pl_0)
        {
            float _S176 = min(_S172 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * pl_0;

#line 1049
            node_0 = left_0;

#line 1049
            _S172 = _S176;

#line 1046
        }
        else
        {

#line 1054
            float _S177 = 1.0f - pl_0;

#line 1054
            float _S178 = min((_S172 - pl_0) / max(_S177, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_0 = *pdf_0 * _S177;

#line 1055
            node_0 = rightOrLeaf_0;

#line 1055
            _S172 = _S178;

#line 1046
        }

#line 1026
        step_0 = step_0 + 1U;

#line 1026
    }

#line 1059
    return false;
}


#line 365
float iesFactor_0(uint po_0, float3 d_0, KernelContext_0 thread* kernelContext_13)
{
    float _S179 = dot(d_0, float3((as_type<float>((kernelContext_13->lights_0[po_0]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 2U])))));
    float _S180 = dot(d_0, float3((as_type<float>((kernelContext_13->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_0, float3((as_type<float>((kernelContext_13->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_13->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 370
    float ph_0;
    if((abs(_S179) + abs(_S180)) > 1.00000001168609742e-07f)
    {

#line 371
        ph_0 = degrees_0(atan2(_S180, _S179));

#line 371
    }
    else
    {

#line 371
        ph_0 = 0.0f;

#line 371
    }
    if(ph_0 < 0.0f)
    {

#line 372
        ph_0 = ph_0 + 360.0f;

#line 372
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


#line 337 "shaders/include/pt_core.slang"
uint emitterLightGroup_0(float packed_0)
{

#line 337
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 338
float emitterSpreadCos_0(float packed_1)
{

#line 338
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 345
        return 1.0f;
    }

#line 346
    if(cosOut_0 <= cosHalf_0)
    {

#line 347
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 289
void basis_0(float3 n_4, float3 thread* t_2, float3 thread* b_0)
{

#line 289
    float3 a_1;

    if((abs(n_4.x)) > 0.89999997615814209f)
    {

#line 291
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 291
    }
    else
    {

#line 291
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 291
    }
    float3 _S186 = normalize(cross(n_4, a_1));

#line 292
    *b_0 = _S186;
    *t_2 = cross(_S186, n_4);
    return;
}


#line 465
uint sampleAlias_0(float device* table_0, uint base_0, uint n_5, float u_2)
{
    float x_1 = u_2 * float(n_5);
    uint _S187 = min(uint(x_1), n_5 - 1U);

    uint _S188 = base_0 + 2U * _S187;

#line 470
    uint _S189;

#line 470
    if((x_1 - float(_S187)) < table_0[_S188])
    {

#line 470
        _S189 = _S187;

#line 470
    }
    else
    {

#line 470
        _S189 = (as_type<uint>((table_0[_S188 + 1U])));

#line 470
    }

#line 470
    return _S189;
}


#line 407
float3 envTexel_0(uint i_2, uint j_0, KernelContext_0 thread* kernelContext_14)
{
    uint o_3 = 3U * (j_0 * kernelContext_14->params_0[int(24)] + i_2);
    return float3(kernelContext_14->envPixels_0[o_3], kernelContext_14->envPixels_0[o_3 + 1U], kernelContext_14->envPixels_0[o_3 + 2U]);
}


#line 473
float3 envSample_0(float u1_0, float u2_0, float u3_0, float u4_0, float thread* pdf_1, float3 thread* le_0, KernelContext_0 thread* kernelContext_15)
{
    uint w_5 = kernelContext_15->params_0[int(24)];
    uint h_2 = kernelContext_15->params_0[int(25)];
    uint j_1 = sampleAlias_0(kernelContext_15->envMarginal_0, 0U, h_2, u1_0);
    uint i_3 = sampleAlias_0(kernelContext_15->envCond_0, j_1 * w_5 * 2U, w_5, u2_0);
    float phi_0 = ((float(i_3) + u3_0) / float(w_5) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_1) + u4_0) / float(h_2) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 481
    float3 _S190 = envTexel_0(i_3, j_1, kernelContext_15);
    *le_0 = _S190;
    float _S191 = lum_0(_S190);

#line 483
    float _S192 = pf_0(26U, kernelContext_15);

#line 483
    *pdf_1 = _S191 * _S192;
    return float3(st_1 * sin(phi_0), cos(theta_0), - st_1 * cos(phi_0));
}


#line 170
float3 vertexPos_0(uint v_9, KernelContext_0 thread* kernelContext_16)
{

#line 170
    uint _S193 = 3U * v_9;

#line 170
    return float3(kernelContext_16->positions_0[_S193], kernelContext_16->positions_0[_S193 + 1U], kernelContext_16->positions_0[_S193 + 2U]);
}


#line 172
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 186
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


#line 219
float3 transformPoint_0(uint base_2, float3 p_11, KernelContext_0 thread* kernelContext_18)
{

#line 219
    InstXform_0 _S194 = loadInstXform_0(base_2, kernelContext_18);

#line 219
    thread InstXform_0 _S195 = _S194;

#line 219
    float3 _S196 = xformPoint_0(&_S195, p_11);

    return _S196;
}


#line 1352
float3 triOutwardNormal_0(uint instIdx_0, uint primIdx_0, KernelContext_0 thread* kernelContext_19)
{
    uint inst_0 = instIdx_0 * 16U;
    uint tri_0 = kernelContext_19->instances_0[inst_0 + 1U] + 3U * primIdx_0;
    uint vo_0 = kernelContext_19->instances_0[inst_0];
    uint _S197 = inst_0 + 4U;

#line 1357
    float3 _S198 = vertexPos_0(kernelContext_19->indices_0[tri_0] + vo_0, kernelContext_19);

#line 1357
    float3 _S199 = transformPoint_0(_S197, _S198, kernelContext_19);

#line 1357
    float3 _S200 = vertexPos_0(kernelContext_19->indices_0[tri_0 + 1U] + vo_0, kernelContext_19);

#line 1357
    float3 _S201 = transformPoint_0(_S197, _S200, kernelContext_19);

#line 1357
    float3 _S202 = vertexPos_0(kernelContext_19->indices_0[tri_0 + 2U] + vo_0, kernelContext_19);

#line 1357
    float3 _S203 = transformPoint_0(_S197, _S202, kernelContext_19);


    float3 c_5 = cross(_S201 - _S199, _S203 - _S199);
    float l2_0 = dot(c_5, c_5);

#line 1361
    float3 _S204;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1362
        _S204 = c_5 * float3(rsqrt(l2_0)) ;

#line 1362
    }
    else
    {

#line 1362
        _S204 = float3(0.0f, 1.0f, 0.0f);

#line 1362
    }

#line 1362
    return _S204;
}


#line 276
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 280
        return 1.0f;
    }

#line 281
    float cost_0 = sqrt(1.0f - s2_0);
    float _S205 = eta_0 * cost_0;

#line 282
    float rs_0 = (cosi_0 - _S205) / (cosi_0 + _S205);
    float _S206 = eta_0 * cosi_0;

#line 283
    float rp_0 = (_S206 - cost_0) / (_S206 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 489
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_20)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_20->texInfo_0[ti_0 + 1U], kernelContext_20->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_20->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_20->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_20->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 765
float opacityAt_0(uint instIdx_1, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_21)
{
    uint _S207 = instIdx_1 * 16U;

#line 767
    uint mi_0 = kernelContext_21->instances_0[_S207 + 2U] * 56U;
    float op_0 = kernelContext_21->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_21->materials_0[mi_0 + 23U]);

#line 769
    bool _S208;
    if(tex_1 > 0U)
    {

#line 770
        _S208 = op_0 > 0.0f;

#line 770
    }
    else
    {

#line 770
        _S208 = false;

#line 770
    }

#line 770
    float op_1;

#line 770
    if(_S208)
    {
        uint tri_1 = kernelContext_21->instances_0[_S207 + 1U] + 3U * prim_0;
        uint vo_1 = kernelContext_21->instances_0[_S207];
        float2 uv0_0 = float2(kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[tri_1] + vo_1)], kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[tri_1] + vo_1) + 1U]);
        uint _S209 = tri_1 + 1U;
        uint _S210 = tri_1 + 2U;

#line 776
        float3 _S211 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S209] + vo_1)], kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S209] + vo_1) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S210] + vo_1)], kernelContext_21->uvs_0[8U * (kernelContext_21->indices_0[_S210] + vo_1) + 1U]) - uv0_0), 0.0f, kernelContext_21);

#line 776
        op_1 = op_0 * _S211.x;

#line 770
    }
    else
    {

#line 770
        op_1 = op_0;

#line 770
    }

#line 779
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


#line 833 "shaders/include/pt_core.slang"
float3 shadowTransmittance_0(float3 o_4, float3 d_1, float tmax_0, KernelContext_0 thread* kernelContext_22)
{

#line 833
    bool _S212;

    if(!alphaCompiled_0)
    {

#line 835
        _S212 = true;

#line 835
    }
    else
    {

#line 835
        _S212 = kernelContext_22->params_0[int(81)] == 0U;

#line 835
    }

#line 835
    float3 _S213;

#line 835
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

#line 844
            bool _S214 = ((&q_1)->next());

#line 844
            if(_S214)
            {
            }
            else
            {

#line 844
                break;
            }

#line 844
        }
        uint _S215 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 845
        if(_S215 == 1U)
        {

#line 845
            _S213 = float3(0.0f) ;

#line 845
        }
        else
        {

#line 845
            _S213 = float3(1.0f) ;

#line 845
        }

#line 845
        return _S213;
    }
    float3 _S216 = float3(1.0f) ;

#line 847
    uint layer_0 = 0U;

#line 847
    _S213 = o_4;

#line 847
    float _S217 = tmax_0;

#line 847
    float3 tr_0 = _S216;
    for(;;)
    {

#line 848
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 848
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

#line 857
            bool _S218 = ((&q_2)->next());

#line 857
            if(_S218)
            {
            }
            else
            {

#line 857
                break;
            }

#line 857
        }
        uint _S219 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 858
        if(_S219 != 1U)
        {

#line 859
            return tr_0;
        }

#line 860
        uint hitInst_0 = ((&q_2)->get_committed_instance_id());
        uint hitPrim_0 = ((&q_2)->get_committed_primitive_id());
        float2 bary_1 = ((&q_2)->get_committed_triangle_barycentric_coord());
        uint mi_1 = kernelContext_22->instances_0[hitInst_0 * 16U + 2U] * 56U;
        uint matFlags_0 = (as_type<uint>((kernelContext_22->materials_0[mi_1 + 35U])));

#line 864
        float trans_0;
        if(transmissionCompiled_0)
        {

#line 865
            trans_0 = kernelContext_22->materials_0[mi_1 + 8U];

#line 865
        }
        else
        {

#line 865
            trans_0 = 0.0f;

#line 865
        }
        float metallic_0 = kernelContext_22->materials_0[mi_1 + 6U];
        if(transmissionCompiled_0)
        {

#line 867
            _S212 = (matFlags_0 & 4U) != 0U;

#line 867
        }
        else
        {

#line 867
            _S212 = false;

#line 867
        }

#line 867
        bool _S220;

#line 867
        if(_S212)
        {

#line 867
            _S220 = trans_0 > 0.0f;

#line 867
        }
        else
        {

#line 867
            _S220 = false;

#line 867
        }

#line 867
        bool _S221;

#line 867
        if(_S220)
        {

#line 867
            _S221 = metallic_0 < 1.0f;

#line 867
        }
        else
        {

#line 867
            _S221 = false;

#line 867
        }

#line 867
        if(_S221)
        {

            float3 glassTint_0 = float3(kernelContext_22->materials_0[mi_1], kernelContext_22->materials_0[mi_1 + 1U], kernelContext_22->materials_0[mi_1 + 2U]);
            float _S222 = max(kernelContext_22->materials_0[mi_1 + 9U], 1.0f);

#line 871
            float3 _S223 = triOutwardNormal_0(hitInst_0, hitPrim_0, kernelContext_22);



            float3 tr_1 = tr_0 * (glassTint_0 * float3((trans_0 * (1.0f - metallic_0) * (1.0f - fresnelDielectric_0(max(abs(dot(_S223, d_1)), 0.05000000074505806f), _S222)))) );
            if((max(tr_1.x, max(tr_1.y, tr_1.z))) <= 0.0010000000474974513f)
            {

#line 877
                return float3(0.0f) ;
            }

#line 877
            tr_0 = tr_1;

#line 867
        }
        else
        {

#line 867
            float _S224 = opacityAt_0(hitInst_0, hitPrim_0, bary_1, kernelContext_22);

#line 882
            if(_S224 >= 1.0f)
            {

#line 883
                return float3(0.0f) ;
            }
            uint h_3 = (((((((as_type<uint>((_S213.x))) * 73856093U) ^ ((as_type<uint>((_S213.y))) * 19349663U)) ^ ((as_type<uint>((_S213.z))) * 83492791U)) ^ ((as_type<uint>((d_1.x))) * 2654435761U)) ^ ((as_type<uint>((d_1.y))) * 40503U)) ^ ((as_type<uint>((d_1.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

            uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

            uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

            if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S224)
            {

#line 892
                return float3(0.0f) ;
            }

#line 867
        }

#line 894
        float _S225 = ((&q_2)->get_committed_distance());

#line 894
        float adv_0 = _S225 + 9.9999997473787516e-05f;
        float3 _S226 = _S213 + d_1 * float3(adv_0) ;
        float _S227 = _S217 - adv_0;
        if(_S227 <= 0.0f)
        {

#line 898
            return tr_0;
        }

#line 848
        layer_0 = layer_0 + 1U;

#line 848
        _S213 = _S226;

#line 848
        _S217 = _S227;

#line 848
    }

#line 900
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


#line 69 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1575
uint restirBase_0(uint pixel_2, uint which_0)
{

#line 1575
    return pixel_2 * 80U + which_0 * 28U;
}


#line 1963
void restirClear_0(uint pixel_3, KernelContext_0 thread* kernelContext_23)
{
    uint co_0 = restirBase_0(pixel_3, kernelContext_23->params_0[int(6)] & 1U);
    float _S266 = (as_type<float>((0U)));

#line 1966
    *(kernelContext_23->restir_0+(co_0 + 14U)) = _S266;
    *(kernelContext_23->restir_0+(co_0 + 27U)) = _S266;
    return;
}


#line 414
void envCoords_0(float3 d_2, uint thread* i_4, uint thread* j_2, KernelContext_0 thread* kernelContext_24)
{
    uint w_7 = kernelContext_24->params_0[int(24)];
    uint h_6 = kernelContext_24->params_0[int(25)];

    float v_11 = acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_4 = min(uint((atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_7)), w_7 - 1U);
    *j_2 = min(uint(v_11 * float(h_6)), h_6 - 1U);
    return;
}


#line 458
float envPdf_0(float3 d_3, KernelContext_0 thread* kernelContext_25)
{
    thread uint i_5;

#line 460
    thread uint j_3;

#line 460
    envCoords_0(d_3, &i_5, &j_3, kernelContext_25);

#line 460
    float3 _S267 = envTexel_0(i_5, j_3, kernelContext_25);

    float _S268 = lum_0(_S267);

#line 462
    float _S269 = pf_0(26U, kernelContext_25);

#line 462
    return _S268 * _S269;
}


#line 433
float3 envRadianceBilinear_0(float3 d_4, KernelContext_0 thread* kernelContext_26)
{
    uint w_8 = kernelContext_26->params_0[int(24)];
    uint h_7 = kernelContext_26->params_0[int(25)];


    float fx_0 = (atan2(d_4.x, - d_4.z) * 0.15915493667125702f + 0.5f) * float(w_8) - 0.5f;
    uint _S270 = h_7 - 1U;

#line 440
    float fy_0 = clamp(acos(clamp(d_4.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_7) - 0.5f, 0.0f, float(_S270));
    int i0_2 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_1 = fx_0 - float(i0_2);
    float ty_0 = fy_0 - float(j0_0);
    int _S271 = int(w_8);

#line 445
    int _S272 = i0_2 % _S271;

#line 445
    int _S273 = (_S272 + _S271) % _S271;

#line 445
    uint x0_2 = uint(_S273);
    uint x1_2 = (x0_2 + 1U) % w_8;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S270)));
    uint _S274 = min(y0_0 + 1U, _S270);

#line 448
    float3 _S275 = envTexel_0(x0_2, y0_0, kernelContext_26);

#line 448
    float3 _S276 = envTexel_0(x1_2, y0_0, kernelContext_26);

#line 448
    float3 _S277 = envTexel_0(x0_2, _S274, kernelContext_26);

#line 448
    float3 _S278 = envTexel_0(x1_2, _S274, kernelContext_26);

#line 453
    float3 _S279 = float3(tx_1) ;

#line 453
    return mix(mix(_S275, _S276, _S279), mix(_S277, _S278, _S279), float3(ty_0) );
}


#line 424
float3 envRadiance_0(float3 d_5, KernelContext_0 thread* kernelContext_27)
{
    thread uint i_6;

#line 426
    thread uint j_4;

#line 426
    envCoords_0(d_5, &i_6, &j_4, kernelContext_27);

#line 426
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


#line 74 "shaders/include/pt_core.slang"
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 784
bool occluded_0(float3 o_5, float3 d_7, float tmax_1, KernelContext_0 thread* kernelContext_28)
{

#line 784
    bool _S290;

    if(!alphaCompiled_0)
    {

#line 786
        _S290 = true;

#line 786
    }
    else
    {

#line 786
        _S290 = kernelContext_28->params_0[int(81)] == 0U;

#line 786
    }

#line 786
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

#line 795
            bool _S291 = ((&q_3)->next());

#line 795
            if(_S291)
            {
            }
            else
            {

#line 795
                break;
            }

#line 795
        }
        uint _S292 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 796
        return _S292 == 1U;
    }

#line 796
    uint layer_1 = 0U;

#line 796
    float3 _S293 = o_5;

#line 796
    float _S294 = tmax_1;

    for(;;)
    {

#line 798
        if(layer_1 < 8U)
        {
        }
        else
        {

#line 798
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

#line 807
            bool _S295 = ((&q_4)->next());

#line 807
            if(_S295)
            {
            }
            else
            {

#line 807
                break;
            }

#line 807
        }
        uint _S296 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 808
        if(_S296 != 1U)
        {

#line 809
            return false;
        }

#line 810
        uint _S297 = ((&q_4)->get_committed_instance_id());

#line 810
        uint _S298 = ((&q_4)->get_committed_primitive_id());

#line 810
        float2 _S299 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 810
        float _S300 = opacityAt_0(_S297, _S298, _S299, kernelContext_28);
        if(_S300 >= 1.0f)
        {

#line 812
            return true;
        }
        uint h_12 = (((((((as_type<uint>((_S293.x))) * 73856093U) ^ ((as_type<uint>((_S293.y))) * 19349663U)) ^ ((as_type<uint>((_S293.z))) * 83492791U)) ^ ((as_type<uint>((d_7.x))) * 2654435761U)) ^ ((as_type<uint>((d_7.y))) * 40503U)) ^ ((as_type<uint>((d_7.z))) * 2246822519U)) ^ (layer_1 * 3266489917U);

        uint h_13 = (h_12 ^ (h_12 >> 16U)) * 2146121005U;

        uint h_14 = (h_13 ^ (h_13 >> 15U)) * 2221713035U;

        if((float((h_14 ^ (h_14 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S300)
        {

#line 821
            return true;
        }

#line 822
        float _S301 = ((&q_4)->get_committed_distance());

#line 822
        float adv_1 = _S301 + 9.9999997473787516e-05f;
        float3 _S302 = _S293 + d_7 * float3(adv_1) ;
        float _S303 = _S294 - adv_1;
        if(_S303 <= 0.0f)
        {

#line 826
            return false;
        }

#line 798
        layer_1 = layer_1 + 1U;

#line 798
        _S293 = _S302;

#line 798
        _S294 = _S303;

#line 798
    }

#line 828
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_13, float3 ng_0, float rayT_0)
{

    return p_13 + ng_0 * float3(max(max(max(abs(p_13.x), abs(p_13.y)), max(abs(p_13.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1576 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1576
    return pixel_4 * 80U + 56U;
}


#line 231
float3 vertexNormal_0(uint v_14, KernelContext_0 thread* kernelContext_29)
{

#line 231
    uint _S304 = 3U * v_14;

#line 231
    return float3(kernelContext_29->vnormals_0[_S304], kernelContext_29->vnormals_0[_S304 + 1U], kernelContext_29->vnormals_0[_S304 + 2U]);
}


#line 179
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 203
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S305 = xf_2->r1_0.xyz;

#line 205
    float3 _S306 = xf_2->r2_0.xyz;

#line 205
    float3 c0_1 = cross(_S305, _S306);
    float3 _S307 = xf_2->r0_0.xyz;

#line 206
    float s_5;

#line 206
    if((dot(_S307, c0_1)) < 0.0f)
    {

#line 206
        s_5 = -1.0f;

#line 206
    }
    else
    {

#line 206
        s_5 = 1.0f;

#line 206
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


#line 80 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;


constant bool fc_shaderGraphCompiled_0 [[function_constant(9)]];
constant bool shaderGraphCompiled_0 = is_function_constant_defined(fc_shaderGraphCompiled_0) ? fc_shaderGraphCompiled_0 : false;

#line 40 "shaders/include/shader_graph.slang"
float sgHash31_0(int3 p_15)
{
    uint h_15 = uint(p_15.x) * 374761393U + uint(p_15.y) * 668265263U + uint(p_15.z) * 2147483647U;
    uint h_16 = (h_15 ^ (h_15 >> 13U)) * 1274126177U;

    return float((h_16 ^ (h_16 >> 16U)) & 16777215U) * 5.9604644775390625e-08f;
}

float sgValueNoise3_0(float3 p_16)
{
    int3 _S312 = int3(floor(p_16));
    float3 f_4 = p_16 - float3(_S312);
    float3 u_5 = f_4 * f_4 * (float3(3.0f)  - float3(2.0f)  * f_4);

#line 63
    float _S313 = u_5.x;



    float _S314 = u_5.y;

#line 67
    return mix(mix(mix(sgHash31_0(_S312), sgHash31_0(_S312 + int3(int(1), int(0), int(0))), _S313), mix(sgHash31_0(_S312 + int3(int(0), int(1), int(0))), sgHash31_0(_S312 + int3(int(1), int(1), int(0))), _S313), _S314), mix(mix(sgHash31_0(_S312 + int3(int(0), int(0), int(1))), sgHash31_0(_S312 + int3(int(1), int(0), int(1))), _S313), mix(sgHash31_0(_S312 + int3(int(0), int(1), int(1))), sgHash31_0(_S312 + int3(int(1), int(1), int(1))), _S313), _S314), u_5.z);
}

float sgFbm3_0(float3 p_17, float detail_0, float roughness_0)
{
    uint _S315 = clamp(uint(ceil(max(detail_0, 1.0f))), 1U, 8U);
    float _S316 = clamp(roughness_0, 0.10000000149011612f, 0.89999997615814209f);

#line 73
    float3 _S317 = p_17;

#line 73
    uint o_6 = 0U;

#line 73
    float amp_0 = 0.5f;

#line 73
    float sum_1 = 0.0f;

#line 73
    float norm_0 = 0.0f;



    for(;;)
    {

#line 77
        if(o_6 < _S315)
        {
        }
        else
        {

#line 77
            break;
        }
        float sum_2 = sum_1 + amp_0 * sgValueNoise3_0(_S317);
        float norm_1 = norm_0 + amp_0;
        float3 _S318 = _S317 * float3(2.0299999713897705f)  + float3(17.100000381469727f, -9.6999998092651367f, 13.300000190734863f);
        float amp_1 = amp_0 * _S316;

#line 77
        uint _S319 = o_6 + 1U;

#line 77
        _S317 = _S318;

#line 77
        o_6 = _S319;

#line 77
        amp_0 = amp_1;

#line 77
        sum_1 = sum_2;

#line 77
        norm_0 = norm_1;

#line 77
    }

#line 84
    if(norm_0 > 0.0f)
    {

#line 84
        amp_0 = sum_1 / norm_0;

#line 84
    }
    else
    {

#line 84
        amp_0 = 0.0f;

#line 84
    }

#line 84
    return amp_0;
}


#line 28
float3 sgHash33_0(int3 p_18)
{
    uint3 u_6 = uint3(p_18) * uint3(374761393U, 668265263U, 2147483647U);
    uint h1_1 = (((u_6.x) ^ (u_6.y)) ^ (u_6.z)) * 1274126177U;
    uint h1_2 = h1_1 ^ (h1_1 >> 16U);
    uint h2_0 = (h1_2 * 2246822519U) ^ 2654435769U;
    uint h2_1 = h2_0 ^ (h2_0 >> 15U);
    uint h3_0 = (h2_1 * 3266489917U) ^ 2246822507U;

    return float3(float(h1_2 & 16777215U), float(h2_1 & 16777215U), float((h3_0 ^ (h3_0 >> 16U)) & 16777215U)) * float3(5.9604644775390625e-08f) ;
}


#line 87
float4 sgVoronoi3_0(float3 p_19, float randomness_0, uint mode_0)
{

#line 87
    float d1_0;

#line 87
    float smoothAcc_0;

#line 87
    int dy_0;

#line 87
    int dx_0;

    int3 _S320 = int3(floor(p_19));
    float3 _S321 = p_19 - float3(_S320);
    float _S322 = clamp(randomness_0, 0.0f, 1.0f);


    float3 _S323 = float3(0.0f) ;

#line 94
    float d1_1 = 8.0f;

#line 94
    float3 bestOffset_0 = _S323;

#line 94
    float3 bestColor_0 = _S323;

#line 94
    int dz_0 = int(-1);

#line 94
    float smoothAcc_1 = 0.0f;



    for(;;)
    {

#line 98
        if(dz_0 <= int(1))
        {
        }
        else
        {

#line 98
            break;
        }

#line 98
        dy_0 = int(-1);

        for(;;)
        {

#line 100
            if(dy_0 <= int(1))
            {
            }
            else
            {

#line 100
                break;
            }

#line 100
            d1_0 = d1_1;

#line 100
            float3 bestOffset_1 = bestOffset_0;

#line 100
            float3 bestColor_1 = bestColor_0;

#line 100
            dx_0 = int(-1);

#line 100
            smoothAcc_0 = smoothAcc_1;

            for(;;)
            {

#line 102
                if(dx_0 <= int(1))
                {
                }
                else
                {

#line 102
                    break;
                }

                float3 rnd_0 = sgHash33_0(_S320 + int3(dx_0, dy_0, dz_0));
                float3 off_0 = float3(float(dx_0), float(dy_0), float(dz_0)) + rnd_0 * float3(_S322)  - _S321;
                float d_9 = length(off_0);
                if(mode_0 == 1U)
                {

#line 108
                    smoothAcc_0 = smoothAcc_0 + exp(-12.0f * d_9);

#line 108
                }



                if(d_9 < d1_0)
                {

#line 112
                    d1_0 = d_9;

#line 112
                    bestOffset_1 = off_0;

#line 112
                    bestColor_1 = rnd_0;

#line 112
                }

#line 102
                dx_0 = dx_0 + int(1);

#line 102
            }

#line 100
            int _S324 = dy_0 + int(1);

#line 100
            d1_1 = d1_0;

#line 100
            bestOffset_0 = bestOffset_1;

#line 100
            bestColor_0 = bestColor_1;

#line 100
            dy_0 = _S324;

#line 100
            smoothAcc_1 = smoothAcc_0;

#line 100
        }

#line 98
        dz_0 = dz_0 + int(1);

#line 98
    }

#line 123
    if(mode_0 == 1U)
    {

#line 123
        d1_0 = max(- log(max(smoothAcc_1, 1.00000001168609742e-07f)) / 12.0f, 0.0f);

#line 123
    }
    else
    {

        if(mode_0 == 2U)
        {

#line 127
            d1_0 = 8.0f;

#line 127
            dz_0 = int(-1);



            for(;;)
            {

#line 131
                if(dz_0 <= int(1))
                {
                }
                else
                {

#line 131
                    break;
                }

#line 131
                dy_0 = int(-1);

                for(;;)
                {

#line 133
                    if(dy_0 <= int(1))
                    {
                    }
                    else
                    {

#line 133
                        break;
                    }

#line 133
                    smoothAcc_0 = d1_0;

#line 133
                    dx_0 = int(-1);

                    for(;;)
                    {

#line 135
                        if(dx_0 <= int(1))
                        {
                        }
                        else
                        {

#line 135
                            break;
                        }


                        float3 off_1 = float3(float(dx_0), float(dy_0), float(dz_0)) + sgHash33_0(_S320 + int3(dx_0, dy_0, dz_0)) * float3(_S322)  - _S321;
                        float3 diff_0 = off_1 - bestOffset_0;
                        if((dot(diff_0, diff_0)) > 9.99999997475242708e-07f)
                        {

#line 141
                            smoothAcc_0 = min(smoothAcc_0, dot(float3(0.5f)  * (bestOffset_0 + off_1), normalize(diff_0)));

#line 141
                        }

#line 135
                        dx_0 = dx_0 + int(1);

#line 135
                    }

#line 133
                    int _S325 = dy_0 + int(1);

#line 133
                    d1_0 = smoothAcc_0;

#line 133
                    dy_0 = _S325;

#line 133
                }

#line 131
                dz_0 = dz_0 + int(1);

#line 131
            }

#line 131
            d1_0 = max(d1_0, 0.0f);

#line 127
        }
        else
        {

#line 127
            d1_0 = d1_1;

#line 127
        }

#line 123
    }

#line 151
    return float4(d1_0, bestColor_0);
}

struct ShaderGraphContext_0
{
    float3 worldPos_0;
    float3 objectPos_0;
    float2 uv0_1;
    float3 normal_0;
    float3 incoming_0;
    uint depth_5;
    uint cls_3;
};

void evalShaderGraph_0(uint device* sceneExt_8, uint progBase_0, uint opCount_0, const ShaderGraphContext_0 thread* ctx_0, float3 thread* albedo_2, float thread* rough_0, float thread* metallic_1, float3 thread* le_1, float3 thread* n_9)
{

#line 177
    thread array<float4, int(16)> r_4;

#line 177
    uint k_0 = 0U;
    for(;;)
    {

#line 178
        if(k_0 < 16U)
        {
        }
        else
        {

#line 178
            break;
        }

#line 179
        r_4[k_0] = float4(0.0f) ;

#line 178
        k_0 = k_0 + 1U;

#line 178
    }


    uint _S326 = min(opCount_0, 64U);

#line 181
    uint pc_0 = 0U;
    for(;;)
    {

#line 182
        if(pc_0 < _S326)
        {
        }
        else
        {

#line 182
            break;
        }
        uint base_3 = progBase_0 + pc_0 * 8U;
        uint w0_0 = sceneExt_8[base_3];
        uint op_2 = w0_0 & 255U;
        uint dst_0 = (w0_0 >> 8U) & 15U;
        uint srcA_0 = (w0_0 >> 16U) & 15U;
        uint srcB_0 = (w0_0 >> 24U) & 255U;
        uint aux_0 = sceneExt_8[base_3 + 1U];
        float p0_1 = (as_type<float>((sceneExt_8[base_3 + 2U])));
        float p1_1 = (as_type<float>((sceneExt_8[base_3 + 3U])));
        float p2_1 = (as_type<float>((sceneExt_8[base_3 + 4U])));
        float p3_0 = (as_type<float>((sceneExt_8[base_3 + 5U])));
        float p4_0 = (as_type<float>((sceneExt_8[base_3 + 6U])));
        uint _S327 = base_3 + 7U;

#line 196
        float p5_0 = (as_type<float>((sceneExt_8[_S327])));

        if(op_2 == 1U)
        {
            if(aux_0 == 0U)
            {

#line 200
                r_4[dst_0] = float4(ctx_0->worldPos_0, 1.0f);

#line 200
            }
            else
            {

#line 201
                if(aux_0 == 1U)
                {

#line 201
                    r_4[dst_0] = float4(ctx_0->objectPos_0, 1.0f);

#line 201
                }
                else
                {

#line 202
                    if(aux_0 == 2U)
                    {

#line 202
                        r_4[dst_0] = float4(ctx_0->uv0_1, 0.0f, 1.0f);

#line 202
                    }
                    else
                    {

#line 203
                        if(aux_0 == 3U)
                        {

#line 203
                            r_4[dst_0] = float4(ctx_0->normal_0, 0.0f);

#line 203
                        }
                        else
                        {

#line 204
                            r_4[dst_0] = float4(ctx_0->incoming_0, 0.0f);

#line 203
                        }

#line 202
                    }

#line 201
                }

#line 200
            }

#line 198
        }
        else
        {

#line 206
            if(op_2 == 2U)
            {

                r_4[dst_0] = float4(r_4[srcA_0].xyz * float3(p0_1, p1_1, p2_1) + float3(p3_0, p4_0, p5_0), 1.0f);

#line 206
            }
            else
            {


                if(op_2 == 3U)
                {
                    r_4[dst_0] = float4(p0_1, p1_1, p2_1, p3_0);

#line 211
                }
                else
                {

#line 211
                    float3 p_20;



                    if(op_2 == 4U)
                    {
                        float3 p_21 = r_4[srcA_0].xyz * float3(p0_1) ;
                        if((abs(p3_0)) > 9.9999997473787516e-05f)
                        {

#line 218
                            p_20 = p_21 + (float3(sgValueNoise3_0(p_21 + float3(3.0999999046325684f, 7.4000000953674316f, -2.2000000476837158f)), sgValueNoise3_0(p_21 + float3(-5.6999998092651367f, 1.8999999761581421f, 6.3000001907348633f)), sgValueNoise3_0(p_21 + float3(8.1999998092651367f, -4.0999999046325684f, 2.7000000476837158f))) * float3(2.0f)  - float3(1.0f) ) * float3(p3_0) ;

#line 218
                        }
                        else
                        {

#line 218
                            p_20 = p_21;

#line 218
                        }

#line 227
                        float f_5 = sgFbm3_0(p_20, p1_1, p2_1);


                        r_4[dst_0] = float4(f_5, f_5, sgFbm3_0(p_20 + float3(11.300000190734863f, 5.6999998092651367f, -3.0999999046325684f), p1_1, p2_1), sgFbm3_0(p_20 + float3(-7.9000000953674316f, 13.100000381469727f, 4.6999998092651367f), p1_1, p2_1));

#line 215
                    }
                    else
                    {

#line 232
                        if(op_2 == 5U)
                        {

                            r_4[dst_0] = sgVoronoi3_0(r_4[srcA_0].xyz * float3(p0_1) , p1_1, aux_0);

#line 232
                        }
                        else
                        {

#line 232
                            float coordVal_0;

#line 232
                            float coordVal_1;

#line 237
                            if(op_2 == 6U)
                            {
                                float3 p_22 = r_4[srcA_0].xyz * float3(p0_1) ;
                                if(aux_0 != 0U)
                                {

#line 240
                                    coordVal_0 = length(p_22) * 6.2831854820251465f;

#line 240
                                }
                                else
                                {

#line 240
                                    coordVal_0 = (p_22.x + p_22.y + p_22.z) * 3.1415927410125732f;

#line 240
                                }
                                if((abs(p1_1)) > 9.9999997473787516e-05f)
                                {

#line 241
                                    coordVal_1 = coordVal_0 + p1_1 * (sgFbm3_0(p_22 * float3(1.3999999761581421f) , p2_1, 0.55000001192092896f) * 2.0f - 1.0f);

#line 241
                                }
                                else
                                {

#line 241
                                    coordVal_1 = coordVal_0;

#line 241
                                }

                                float w_9 = 0.5f + 0.5f * sin(coordVal_1);
                                r_4[dst_0] = float4(w_9, w_9, w_9, 1.0f);

#line 237
                            }
                            else
                            {

#line 246
                                if(op_2 == 7U)
                                {
                                    float3 p_23 = floor(r_4[srcA_0].xyz * float3(p0_1)  + float3(9.9999997473787516e-05f) );
                                    int parity_0 = (int(p_23.x) + int(p_23.y) + int(p_23.z)) & int(1);
                                    float3 cA_0 = float3(p1_1, p2_1, p3_0);

                                    float3 cB_0 = float3(float(aux_0 & 255U), float((aux_0 >> 8U) & 255U), float((aux_0 >> 16U) & 255U)) * float3(0.0039215688593685627f) ;
                                    if(parity_0 == int(0))
                                    {

#line 253
                                        p_20 = cA_0;

#line 253
                                    }
                                    else
                                    {

#line 253
                                        p_20 = cB_0;

#line 253
                                    }

#line 253
                                    r_4[dst_0] = float4(p_20, float(parity_0));

#line 246
                                }
                                else
                                {

#line 255
                                    if(op_2 == 8U)
                                    {



                                        float t_6 = saturate((r_4[srcA_0].x - p0_1) / max(p4_0 - p0_1, 9.9999997473787516e-06f));
                                        if(aux_0 != 0U)
                                        {

#line 261
                                            coordVal_0 = t_6 * t_6 * (3.0f - 2.0f * t_6);

#line 261
                                        }
                                        else
                                        {

#line 261
                                            coordVal_0 = t_6;

#line 261
                                        }

#line 266
                                        uint c1Bits_0 = sceneExt_8[_S327];

#line 272
                                        r_4[dst_0] = float4(mix(float3(p1_1, p2_1, p3_0), float3(float(c1Bits_0 & 1023U) * 0.00097751710563898087f, float((c1Bits_0 >> 10U) & 1023U) * 0.00097751710563898087f, float((c1Bits_0 >> 20U) & 1023U) * 0.00097751710563898087f), float3(coordVal_0) ), coordVal_0);

#line 255
                                    }
                                    else
                                    {

#line 274
                                        if(op_2 == 9U)
                                        {
                                            float4 a_2 = r_4[srcA_0];
                                            float4 b_2 = r_4[srcB_0 & 15U];
                                            uint facReg_0 = aux_0 & 255U;
                                            uint mode_1 = (aux_0 >> 8U) & 255U;
                                            if(facReg_0 < 16U)
                                            {

#line 280
                                                coordVal_0 = saturate(r_4[facReg_0].x);

#line 280
                                            }
                                            else
                                            {

#line 280
                                                coordVal_0 = saturate(p0_1);

#line 280
                                            }
                                            if(mode_1 == 1U)
                                            {

#line 281
                                                r_4[dst_0] = mix(a_2, a_2 * b_2, float4(coordVal_0) );

#line 281
                                            }
                                            else
                                            {

#line 282
                                                if(mode_1 == 2U)
                                                {

#line 282
                                                    r_4[dst_0] = a_2 + b_2 * float4(coordVal_0) ;

#line 282
                                                }
                                                else
                                                {

#line 283
                                                    if(mode_1 == 3U)
                                                    {

#line 283
                                                        float4 _S328 = float4(1.0f) ;

#line 283
                                                        r_4[dst_0] = mix(a_2, _S328 - (_S328 - a_2) * (_S328 - b_2), float4(coordVal_0) );

#line 283
                                                    }
                                                    else
                                                    {

#line 284
                                                        r_4[dst_0] = mix(a_2, b_2, float4(coordVal_0) );

#line 283
                                                    }

#line 282
                                                }

#line 281
                                            }

#line 274
                                        }
                                        else
                                        {

#line 286
                                            if(op_2 == 10U)
                                            {
                                                float4 a_3 = r_4[srcA_0];

#line 288
                                                float4 b_3;
                                                if(srcB_0 < 16U)
                                                {

#line 289
                                                    b_3 = r_4[srcB_0];

#line 289
                                                }
                                                else
                                                {

#line 289
                                                    b_3 = float4(p0_1) ;

#line 289
                                                }
                                                if(aux_0 == 0U)
                                                {

#line 290
                                                    r_4[dst_0] = a_3 + b_3;

#line 290
                                                }
                                                else
                                                {

#line 291
                                                    if(aux_0 == 1U)
                                                    {

#line 291
                                                        r_4[dst_0] = a_3 - b_3;

#line 291
                                                    }
                                                    else
                                                    {

#line 292
                                                        if(aux_0 == 2U)
                                                        {

#line 292
                                                            r_4[dst_0] = a_3 * b_3;

#line 292
                                                        }
                                                        else
                                                        {

#line 293
                                                            if(aux_0 == 3U)
                                                            {

#line 293
                                                                r_4[dst_0] = a_3 / max(abs(b_3), float4(9.9999997473787516e-06f) ) * float4((vec<int,4>(sign((b_3 + float4(1.00000001168609742e-07f) )))));

#line 293
                                                            }
                                                            else
                                                            {

#line 294
                                                                if(aux_0 == 4U)
                                                                {

#line 294
                                                                    r_4[dst_0] = pow(max(a_3, float4(0.0f) ), b_3);

#line 294
                                                                }
                                                                else
                                                                {

#line 295
                                                                    if(aux_0 == 5U)
                                                                    {

#line 295
                                                                        r_4[dst_0] = sin(a_3);

#line 295
                                                                    }
                                                                    else
                                                                    {

#line 296
                                                                        if(aux_0 == 6U)
                                                                        {

#line 296
                                                                            r_4[dst_0] = cos(a_3);

#line 296
                                                                        }
                                                                        else
                                                                        {

#line 297
                                                                            if(aux_0 == 7U)
                                                                            {

#line 297
                                                                                r_4[dst_0] = abs(a_3);

#line 297
                                                                            }
                                                                            else
                                                                            {

#line 298
                                                                                if(aux_0 == 8U)
                                                                                {

#line 298
                                                                                    r_4[dst_0] = saturate(a_3);

#line 298
                                                                                }
                                                                                else
                                                                                {

#line 299
                                                                                    if(aux_0 == 9U)
                                                                                    {

#line 299
                                                                                        r_4[dst_0] = float4(1.0f)  - a_3;

#line 299
                                                                                    }
                                                                                    else
                                                                                    {

#line 300
                                                                                        if(aux_0 == 10U)
                                                                                        {

#line 300
                                                                                            r_4[dst_0] = min(a_3, b_3);

#line 300
                                                                                        }
                                                                                        else
                                                                                        {

#line 301
                                                                                            if(aux_0 == 11U)
                                                                                            {

#line 301
                                                                                                r_4[dst_0] = max(a_3, b_3);

#line 301
                                                                                            }
                                                                                            else
                                                                                            {

#line 302
                                                                                                if(aux_0 == 12U)
                                                                                                {

#line 302
                                                                                                    r_4[dst_0] = fract(a_3);

#line 302
                                                                                                }
                                                                                                else
                                                                                                {

#line 303
                                                                                                    r_4[dst_0] = float4(a_3.x) ;

#line 302
                                                                                                }

#line 301
                                                                                            }

#line 300
                                                                                        }

#line 299
                                                                                    }

#line 298
                                                                                }

#line 297
                                                                            }

#line 296
                                                                        }

#line 295
                                                                    }

#line 294
                                                                }

#line 293
                                                            }

#line 292
                                                        }

#line 291
                                                    }

#line 290
                                                }

#line 286
                                            }
                                            else
                                            {

#line 305
                                                if(op_2 == 11U)
                                                {
                                                    float _S329 = max(p0_1, 1.0010000467300415f);
                                                    float cosI_1 = clamp(dot(*n_9, ctx_0->incoming_0), 0.0f, 1.0f);
                                                    float sin2T_0 = (1.0f - cosI_1 * cosI_1) / (_S329 * _S329);

                                                    if(sin2T_0 < 1.0f)
                                                    {
                                                        float cosT_0 = sqrt(max(0.0f, 1.0f - sin2T_0));
                                                        float _S330 = _S329 * cosI_1;

#line 314
                                                        float rParl_0 = (_S330 - cosT_0) / max(_S330 + cosT_0, 9.99999997475242708e-07f);
                                                        float _S331 = _S329 * cosT_0;

#line 315
                                                        float rPerp_0 = (cosI_1 - _S331) / max(cosI_1 + _S331, 9.99999997475242708e-07f);

#line 315
                                                        coordVal_0 = 0.5f * (rParl_0 * rParl_0 + rPerp_0 * rPerp_0);

#line 311
                                                    }
                                                    else
                                                    {

#line 311
                                                        coordVal_0 = 1.0f;

#line 311
                                                    }

#line 318
                                                    r_4[dst_0] = float4(coordVal_0, coordVal_0, coordVal_0, 1.0f);

#line 305
                                                }
                                                else
                                                {

#line 320
                                                    if(op_2 == 12U)
                                                    {

#line 320
                                                        uint _S332 = ctx_0->depth_5;


                                                        if((ctx_0->depth_5) == 0U)
                                                        {

#line 323
                                                            coordVal_0 = 1.0f;

#line 323
                                                        }
                                                        else
                                                        {

#line 323
                                                            coordVal_0 = 0.0f;

#line 323
                                                        }
                                                        bool _S333 = _S332 > 0U;

#line 324
                                                        bool _S334;

#line 324
                                                        if(_S333)
                                                        {

#line 324
                                                            _S334 = (ctx_0->cls_3) == 0U;

#line 324
                                                        }
                                                        else
                                                        {

#line 324
                                                            _S334 = false;

#line 324
                                                        }

#line 324
                                                        if(_S334)
                                                        {

#line 324
                                                            coordVal_1 = 1.0f;

#line 324
                                                        }
                                                        else
                                                        {

#line 324
                                                            coordVal_1 = 0.0f;

#line 324
                                                        }

#line 324
                                                        bool _S335;
                                                        if(_S333)
                                                        {

#line 325
                                                            _S335 = (ctx_0->cls_3) == 1U;

#line 325
                                                        }
                                                        else
                                                        {

#line 325
                                                            _S335 = false;

#line 325
                                                        }

#line 325
                                                        float _S336;

#line 325
                                                        if(_S335)
                                                        {

#line 325
                                                            _S336 = 1.0f;

#line 325
                                                        }
                                                        else
                                                        {

#line 325
                                                            _S336 = 0.0f;

#line 325
                                                        }

#line 325
                                                        bool _S337;
                                                        if(_S333)
                                                        {

#line 326
                                                            _S337 = (ctx_0->cls_3) == 2U;

#line 326
                                                        }
                                                        else
                                                        {

#line 326
                                                            _S337 = false;

#line 326
                                                        }

#line 326
                                                        float _S338;

#line 326
                                                        if(_S337)
                                                        {

#line 326
                                                            _S338 = 1.0f;

#line 326
                                                        }
                                                        else
                                                        {

#line 326
                                                            _S338 = 0.0f;

#line 326
                                                        }

#line 322
                                                        r_4[dst_0] = float4(coordVal_0, coordVal_1, _S336, _S338);

#line 320
                                                    }
                                                    else
                                                    {

#line 329
                                                        if(op_2 == 13U)
                                                        {
                                                            float3 coord_0 = r_4[srcA_0].xyz * float3(p0_1) ;

                                                            float3 _S339 = float3(0.014999999664723873f, 0.0f, 0.0f);
                                                            float3 _S340 = float3(0.0f, 0.014999999664723873f, 0.0f);
                                                            float3 _S341 = float3(0.0f, 0.0f, 0.014999999664723873f);
                                                            float3 grad_0 = float3(sgFbm3_0(coord_0 + _S339, p1_1, 0.5f) - sgFbm3_0(coord_0 - _S339, p1_1, 0.5f), sgFbm3_0(coord_0 + _S340, p1_1, 0.5f) - sgFbm3_0(coord_0 - _S340, p1_1, 0.5f), sgFbm3_0(coord_0 + _S341, p1_1, 0.5f) - sgFbm3_0(coord_0 - _S341, p1_1, 0.5f)) / float3(0.029999999329447746f) ;


                                                            *n_9 = normalize(*n_9 - (grad_0 - *n_9 * float3(dot(grad_0, *n_9)) ) * float3(p2_1) );

#line 329
                                                        }
                                                        else
                                                        {

#line 341
                                                            if(op_2 == 14U)
                                                            {
                                                                float4 v_15 = r_4[srcA_0];
                                                                if(aux_0 == 0U)
                                                                {

#line 344
                                                                    *albedo_2 = max(v_15.xyz, float3(0.0f) );

#line 344
                                                                }
                                                                else
                                                                {

#line 345
                                                                    if(aux_0 == 1U)
                                                                    {

#line 345
                                                                        *rough_0 = clamp(v_15.x, 0.0099999997764825821f, 1.0f);

#line 345
                                                                    }
                                                                    else
                                                                    {

#line 346
                                                                        if(aux_0 == 2U)
                                                                        {

#line 346
                                                                            *metallic_1 = clamp(v_15.x, 0.0f, 1.0f);

#line 346
                                                                        }
                                                                        else
                                                                        {

#line 347
                                                                            if(aux_0 == 3U)
                                                                            {

#line 347
                                                                                *le_1 = *le_1 + max(v_15.xyz, float3(0.0f) ) * float3(p0_1) ;

#line 347
                                                                            }

#line 346
                                                                        }

#line 345
                                                                    }

#line 344
                                                                }

#line 341
                                                            }

#line 329
                                                        }

#line 320
                                                    }

#line 305
                                                }

#line 286
                                            }

#line 274
                                        }

#line 255
                                    }

#line 246
                                }

#line 237
                            }

#line 232
                        }

#line 215
                    }

#line 211
                }

#line 206
            }

#line 198
        }

#line 182
        pc_0 = pc_0 + 1U;

#line 182
    }

#line 350
    return;
}


#line 334 "shaders/include/pt_core.slang"
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_30)
{

#line 334
    return kernelContext_30->lights_0[kernelContext_30->params_0[int(5)] * 20U + 5888U + 2U * inst_1 + 1U];
}


#line 333
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_31)
{

#line 333
    return kernelContext_31->lights_0[kernelContext_31->params_0[int(5)] * 20U + 5888U + 2U * inst_2];
}


#line 919
float3 unpackOct16_0(uint packed_3)
{
    float x_3 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_1 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S342 = 1.0f - abs(x_3) - abs(y_1);

#line 923
    thread float3 n_10 = float3(x_3, y_1, _S342);
    if(_S342 < 0.0f)
    {

#line 924
        float _S343;

        if((n_10.x) >= 0.0f)
        {

#line 926
            _S343 = 1.0f;

#line 926
        }
        else
        {

#line 926
            _S343 = -1.0f;

#line 926
        }

#line 926
        float _S344;

#line 926
        if((n_10.y) >= 0.0f)
        {

#line 926
            _S344 = 1.0f;

#line 926
        }
        else
        {

#line 926
            _S344 = -1.0f;

#line 926
        }
        n_10.xy = (float2(1.0f)  - abs(n_10.yx)) * float2(_S343, _S344);

#line 924
    }

#line 929
    return normalize(n_10);
}


#line 1062
float lightTreePdf_0(uint triIdx_0, float3 p_24, float3 n_11, bool isTransmissive_2, KernelContext_0 thread* kernelContext_32)
{
    uint emitterCount_0 = kernelContext_32->params_0[int(23)];
    uint treeNodes_0 = kernelContext_32->params_0[int(111)];

#line 1065
    bool _S345;
    if(treeNodes_0 == 0U)
    {

#line 1066
        _S345 = true;

#line 1066
    }
    else
    {

#line 1066
        _S345 = triIdx_0 >= emitterCount_0;

#line 1066
    }

#line 1066
    if(_S345)
    {

#line 1067
        return 0.0f;
    }

#line 1068
    uint treeBase_2 = 2U * emitterCount_0;

    uint _S346 = (as_type<uint>((kernelContext_32->emitCdf_0[treeBase_2 + treeNodes_0 * 16U + triIdx_0])));

#line 1070
    uint node_1 = 0U;

#line 1070
    uint step_1 = 0U;

#line 1070
    float pdf_3 = 1.0f;

#line 1070
    uint trail_0 = _S346;


    for(;;)
    {

#line 1073
        if(step_1 < 34U)
        {
        }
        else
        {

#line 1073
            break;
        }
        uint o_7 = treeBase_2 + node_1 * 16U;
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_32->emitCdf_0[o_7 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 1078
            return pdf_3;
        }

#line 1079
        uint left_1 = (as_type<uint>((kernelContext_32->emitCdf_0[o_7 + 12U])));

#line 1079
        float _S347 = lightTreeImportance_0(treeBase_2, left_1, p_24, n_11, isTransmissive_2, kernelContext_32);

#line 1079
        float _S348 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_24, n_11, isTransmissive_2, kernelContext_32);



        float sum_3 = _S347 + _S348;
        if(sum_3 <= 0.0f)
        {

#line 1085
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_4 = pdf_3 * (_S348 / sum_3);

#line 1090
            node_1 = rightOrLeaf_1;

#line 1090
            pdf_3 = pdf_4;

#line 1088
        }
        else
        {

#line 1095
            float pdf_5 = pdf_3 * (_S347 / sum_3);

#line 1095
            node_1 = left_1;

#line 1095
            pdf_3 = pdf_5;

#line 1088
        }

#line 1073
        step_1 = step_1 + 1U;

#line 1073
        trail_0 = trail_1;

#line 1073
    }

#line 1099
    return 0.0f;
}


#line 126 "shaders/include/hair_bsdf.slang"
float3 hairSigmaA_0(float3 baseColor_0, float melanin_0, float redness_0, float betaN_0)
{
    if(melanin_0 > 9.9999997473787516e-05f)
    {

        float qty_0 = - log(max(1.0f - clamp(melanin_0, 0.0f, 0.99900001287460327f), 9.9999997473787516e-05f));
        float r_5 = clamp(redness_0, 0.0f, 1.0f);



        return float3((qty_0 * (1.0f - r_5)))  * float3(0.41899999976158142f, 0.69700002670288086f, 1.3700000047683716f) + float3((qty_0 * r_5))  * float3(0.18700000643730164f, 0.40000000596046448f, 1.0499999523162842f);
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
    float _S349 = clamp(cosThetaI_0, 0.0f, 1.0f);
    float sin2T_1 = (1.0f - _S349 * _S349) / (eta_1 * eta_1);
    if(sin2T_1 >= 1.0f)
    {

#line 118
        return 1.0f;
    }

#line 119
    float cosThetaT_0 = sqrt(max(0.0f, 1.0f - sin2T_1));
    float _S350 = eta_1 * _S349;

#line 120
    float rParl_1 = (_S350 - cosThetaT_0) / max(_S350 + cosThetaT_0, 1.00000001168609742e-07f);
    float _S351 = eta_1 * cosThetaT_0;

#line 121
    float rPerp_1 = (_S349 - _S351) / max(_S349 + _S351, 1.00000001168609742e-07f);
    return 0.5f * (rParl_1 * rParl_1 + rPerp_1 * rPerp_1);
}


#line 17
struct HairParams_0
{
    float3 sigmaA_0;
    float betaM_0;
    float betaN_1;
    float ior_0;
    float alphaRad_0;
    float h_17;
    float coat_0;
};


#line 150
void hairLobeParams_0(const HairParams_0 thread* hp_0, float sinThetaO_1, float cosThetaO_1, array<float, int(4)> thread* v_16, float thread* s_7, float thread* gammaO_0, float thread* gammaT_0, array<float3, int(4)> thread* ap_0, array<float, int(4)> thread* apPdf_0)
{

#line 162
    float bm_0 = clamp(hp_0->betaM_0, 0.039999999105930328f, 1.0f);
    float bn_1 = clamp(hp_0->betaN_1, 0.039999999105930328f, 1.0f);
    float bm2_0 = bm_0 * bm_0;
    float _S352 = 0.72600001096725464f * bm_0 + 0.81199997663497925f * bm2_0 + 3.7000000476837158f * bm2_0 * bm_0;
    float _S353 = max(_S352 * _S352, 9.9999997473787516e-05f);
    (*v_16)[int(0)] = _S353;
    (*v_16)[int(1)] = 0.25f * _S353;
    float _S354 = 4.0f * _S353;

#line 169
    (*v_16)[int(2)] = _S354;
    (*v_16)[int(3)] = _S354;

    float bn2_1 = bn_1 * bn_1;
    float bn4_1 = bn2_1 * bn2_1;
    float bn8_0 = bn4_1 * bn4_1;

    *s_7 = max(0.62665706872940063f * (0.26499998569488525f * bn_1 + 1.1940000057220459f * bn2_1 + 5.3720002174377441f * (bn8_0 * bn8_0 * bn4_1 * bn2_1)), 0.0010000000474974513f);

    float _S355 = max(hp_0->ior_0, 1.0499999523162842f);
    float sinThetaT_0 = sinThetaO_1 / _S355;
    float cosThetaT_1 = sqrt(max(1.0f - sinThetaT_0 * sinThetaT_0, 9.99999997475242708e-07f));

#line 180
    float _S356 = hp_0->h_17;

    float sinGammaT_0 = clamp(hp_0->h_17 / max(sqrt(max(_S355 * _S355 - sinThetaO_1 * sinThetaO_1, 9.99999997475242708e-07f)) / max(cosThetaO_1, 9.9999997473787516e-05f), 9.9999997473787516e-05f), -0.99989998340606689f, 0.99989998340606689f);
    float cosGammaT_0 = sqrt(max(1.0f - sinGammaT_0 * sinGammaT_0, 9.99999997475242708e-07f));
    *gammaO_0 = asin(clamp(hp_0->h_17, -0.99989998340606689f, 0.99989998340606689f));
    *gammaT_0 = asin(sinGammaT_0);


    float f_6 = hairFresnel_0(cosThetaO_1 * sqrt(max(1.0f - _S356 * _S356, 9.99999997475242708e-07f)), _S355);

#line 188
    float _S357 = hp_0->coat_0;

#line 188
    float f_7;
    if((hp_0->coat_0) > 0.0f)
    {

#line 189
        f_7 = mix(f_6, min(f_6 * 1.6000000238418579f + 0.039999999105930328f, 0.94999998807907104f), _S357);

#line 189
    }
    else
    {

#line 189
        f_7 = f_6;

#line 189
    }

    float3 tAbs_0 = exp(- hp_0->sigmaA_0 * float3((2.0f * cosGammaT_0 / cosThetaT_1)) );

    (*ap_0)[int(0)] = float3(f_7) ;
    float _S358 = 1.0f - f_7;

#line 194
    float3 _S359 = float3((_S358 * _S358))  * tAbs_0;

#line 194
    (*ap_0)[int(1)] = _S359;
    float3 _S360 = _S359 * tAbs_0 * float3(f_7) ;

#line 195
    (*ap_0)[int(2)] = _S360;
    (*ap_0)[int(3)] = _S360 * float3(f_7)  * tAbs_0 / max(float3(1.0f)  - float3(f_7)  * tAbs_0, float3(9.9999997473787516e-06f) );

#line 196
    int p_25 = int(0);

#line 196
    float sumL_0 = 0.0f;


    for(;;)
    {

#line 199
        if(p_25 < int(4))
        {
        }
        else
        {

#line 199
            break;
        }
        float l_1 = 0.2125999927520752f * (*ap_0)[p_25].x + 0.71520000696182251f * (*ap_0)[p_25].y + 0.072200000286102295f * (*ap_0)[p_25].z;
        (*apPdf_0)[p_25] = l_1;
        float sumL_1 = sumL_0 + l_1;

#line 199
        p_25 = p_25 + int(1);

#line 199
        sumL_0 = sumL_1;

#line 199
    }

#line 205
    bool _S361 = sumL_0 > 9.999999960041972e-13f;

#line 205
    if(_S361)
    {

#line 205
        f_7 = 1.0f / sumL_0;

#line 205
    }
    else
    {

#line 205
        f_7 = 0.25f;

#line 205
    }

#line 205
    p_25 = int(0);
    for(;;)
    {

#line 206
        if(p_25 < int(4))
        {
        }
        else
        {

#line 206
            break;
        }

#line 206
        int _S362 = p_25;
        if(_S361)
        {

#line 207
            sumL_0 = (*apPdf_0)[_S362] * f_7;

#line 207
        }
        else
        {

#line 207
            sumL_0 = 0.25f;

#line 207
        }

#line 207
        (*apPdf_0)[_S362] = sumL_0;

#line 206
        p_25 = p_25 + int(1);

#line 206
    }

    return;
}

void hairTiltThetaO_0(int p_26, float alphaRad_1, float sinThetaO_2, float cosThetaO_2, float thread* sinOp_0, float thread* cosOp_0)
{

#line 211
    float tilt_0;


    if(p_26 == int(0))
    {

#line 214
        tilt_0 = -2.0f * alphaRad_1;

#line 214
    }
    else
    {

#line 215
        if(p_26 == int(1))
        {

#line 215
            tilt_0 = alphaRad_1;

#line 215
        }
        else
        {

#line 216
            if(p_26 == int(2))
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


    float _S363 = clamp(sinThetaO_2 * cos(tilt_0) - cosThetaO_2 * sin(tilt_0), -0.99989998340606689f, 0.99989998340606689f);

#line 225
    *sinOp_0 = _S363;
    *cosOp_0 = sqrt(max(1.0f - _S363 * _S363, 9.99999997475242708e-07f));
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

float hairMp_0(float cosThetaI_1, float cosThetaO_3, float sinThetaI_0, float sinThetaO_3, float v_17)
{
    float a_4 = cosThetaI_1 * cosThetaO_3 / v_17;
    float b_4 = sinThetaI_0 * sinThetaO_3 / v_17;
    if(v_17 <= 0.10000000149011612f)
    {
        return exp(hairLogI0_0(a_4) - b_4 - 1.0f / v_17 + 0.69314718246459961f + log(1.0f / (2.0f * v_17)));
    }
    else
    {
        float invV_0 = 1.0f / v_17;

        return exp(- b_4) * hairBesselI0_0(a_4) / max(0.5f * (exp(invV_0) - exp(- invV_0)) * 2.0f * v_17, 1.00000000317107685e-30f);
    }

#line 64
}


#line 100
float hairPhiDeflect_0(int p_27, float gammaO_1, float gammaT_1)
{
    float _S364 = float(p_27);

#line 102
    return 2.0f * _S364 * gammaT_1 - 2.0f * gammaO_1 + _S364 * 3.1415927410125732f;
}


#line 93
float hairWrapPhi_0(float phi_4)
{

#line 93
    float _S365 = phi_4;

    for(;;)
    {

#line 95
        if(_S365 > 3.1415927410125732f)
        {
        }
        else
        {

#line 95
            break;
        }

#line 95
        _S365 = _S365 - 6.2831854820251465f;

#line 95
    }
    for(;;)
    {

#line 96
        if(_S365 < -3.1415927410125732f)
        {
        }
        else
        {

#line 96
            break;
        }

#line 96
        _S365 = _S365 + 6.2831854820251465f;

#line 96
    }
    return _S365;
}


#line 68
float hairLogistic_0(float x_6, float s_8)
{

    float e_0 = exp(- abs(x_6) / s_8);
    float _S366 = 1.0f + e_0;
    return e_0 / max(s_8 * _S366 * _S366, 1.00000000317107685e-30f);
}

float hairLogisticCdf_0(float x_7, float s_9)
{
    return 1.0f / (1.0f + exp(- x_7 / s_9));
}

float hairTrimmedLogistic_0(float x_8, float s_10, float a_5, float b_5)
{
    return hairLogistic_0(x_8, s_10) / max(hairLogisticCdf_0(b_5, s_10) - hairLogisticCdf_0(a_5, s_10), 1.00000000317107685e-30f);
}


#line 105
float hairNp_0(float phi_5, int p_28, float s_11, float gammaO_2, float gammaT_2)
{
    if(p_28 >= int(3))
    {

#line 108
        return 0.15915493667125702f;
    }
    return hairTrimmedLogistic_0(hairWrapPhi_0(phi_5 - hairPhiDeflect_0(p_28, gammaO_2, gammaT_2)), s_11, -3.1415927410125732f, 3.1415927410125732f);
}


#line 231
float3 evalHairBsdf_0(const HairParams_0 thread* hp_1, float3 woF_0, float3 wiF_0, float thread* pdfOut_0)
{
    float sinThetaO_4 = clamp(woF_0.x, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaO_4 = sqrt(max(1.0f - sinThetaO_4 * sinThetaO_4, 9.99999997475242708e-07f));
    float sinThetaI_1 = clamp(wiF_0.x, -0.99989998340606689f, 0.99989998340606689f);
    float _S367 = sqrt(max(1.0f - sinThetaI_1 * sinThetaI_1, 9.99999997475242708e-07f));


    float _S368 = atan2(wiF_0.z, wiF_0.y) - atan2(woF_0.z, woF_0.y);

    thread array<float, int(4)> v_18;
    thread float s_12;

#line 242
    thread float gammaO_3;

#line 242
    thread float gammaT_3;
    thread array<float3, int(4)> ap_1;
    thread array<float, int(4)> apPdf_1;

#line 244
    hairLobeParams_0(hp_1, sinThetaO_4, cosThetaO_4, &v_18, &s_12, &gammaO_3, &gammaT_3, &ap_1, &apPdf_1);


    float3 _S369 = float3(0.0f) ;

#line 247
    int p_29 = int(0);

#line 247
    float3 fSum_0 = _S369;

#line 247
    float pSum_0 = 0.0f;

    for(;;)
    {

#line 249
        if(p_29 < int(4))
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
        hairTiltThetaO_0(p_29, hp_1->alphaRad_0, sinThetaO_4, cosThetaO_4, &sinOp_1, &cosOp_1);


        float contrib_0 = hairMp_0(_S367, cosOp_1, sinThetaI_1, sinOp_1, v_18[p_29]) * hairNp_0(_S368, p_29, s_12, gammaO_3, gammaT_3);
        float3 fSum_1 = fSum_0 + ap_1[p_29] * float3(contrib_0) ;
        float pSum_1 = pSum_0 + apPdf_1[p_29] * contrib_0;

#line 249
        p_29 = p_29 + int(1);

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
float hairSampleTrimmedLogistic_0(float u_7, float s_13, float a_6, float b_6)
{
    float _S370 = hairLogisticCdf_0(a_6, s_13);

    return clamp(- s_13 * log(max(1.0f / max(u_7 * (hairLogisticCdf_0(b_6, s_13) - _S370) + _S370, 1.00000001168609742e-07f) - 1.0f, 1.00000001168609742e-07f)), a_6, b_6);
}


#line 265
float3 sampleHairBsdf_0(const HairParams_0 thread* hp_2, float3 woF_1, float uLobe_0, float u1_2, float u2_2, float uPhi_0, float thread* pdfOut_1, float3 thread* weightOut_0, int thread* pSel_0)
{

#line 277
    float sinThetaO_5 = clamp(woF_1.x, -0.99989998340606689f, 0.99989998340606689f);
    float cosThetaO_5 = sqrt(max(1.0f - sinThetaO_5 * sinThetaO_5, 9.99999997475242708e-07f));
    float phiO_0 = atan2(woF_1.z, woF_1.y);

    thread array<float, int(4)> v_19;
    thread float s_14;

#line 282
    thread float gammaO_4;

#line 282
    thread float gammaT_4;
    thread array<float3, int(4)> ap_2;
    thread array<float, int(4)> apPdf_2;

#line 284
    hairLobeParams_0(hp_2, sinThetaO_5, cosThetaO_5, &v_19, &s_14, &gammaO_4, &gammaT_4, &ap_2, &apPdf_2);



    *pSel_0 = int(3);

#line 288
    int p_30 = int(0);

#line 288
    float acc_0 = 0.0f;

    for(;;)
    {

#line 290
        if(p_30 < int(3))
        {
        }
        else
        {

#line 290
            break;
        }
        float acc_1 = acc_0 + apPdf_2[p_30];
        if(uLobe_0 < acc_1)
        {
            *pSel_0 = p_30;
            break;
        }

#line 290
        p_30 = p_30 + int(1);

#line 290
        acc_0 = acc_1;

#line 290
    }

#line 290
    float _S371 = hp_2->alphaRad_0;

#line 301
    thread float sinOp_2;

#line 301
    thread float cosOp_2;
    hairTiltThetaO_0(*pSel_0, hp_2->alphaRad_0, sinThetaO_5, cosThetaO_5, &sinOp_2, &cosOp_2);

    float _S372 = max(u1_2, 9.9999997473787516e-06f);

    float cosTheta_2 = clamp(1.0f + v_19[*pSel_0] * log(_S372 + (1.0f - _S372) * exp(-2.0f / v_19[*pSel_0])), -1.0f, 1.0f);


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


    float3 _S373 = float3(0.0f) ;

#line 322
    p_30 = int(0);

#line 322
    float3 fSum_2 = _S373;

#line 322
    float pSum_2 = 0.0f;

    for(;;)
    {

#line 324
        if(p_30 < int(4))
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
        hairTiltThetaO_0(p_30, _S371, sinThetaO_5, cosThetaO_5, &sOp_0, &cOp_0);


        float contrib_1 = hairMp_0(cosThetaI_2, cOp_0, sinThetaI_2, sOp_0, v_19[p_30]) * hairNp_0(dPhi_0, p_30, s_14, gammaO_4, gammaT_4);
        float3 fSum_3 = fSum_2 + ap_2[p_30] * float3(contrib_1) ;
        float pSum_3 = pSum_2 + apPdf_2[p_30] * contrib_1;

#line 324
        p_30 = p_30 + int(1);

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
        fSum_2 = _S373;

#line 335
    }

#line 335
    *weightOut_0 = fSum_2;
    return wiF_1;
}


#line 1117 "shaders/include/pt_core.slang"
float3 spectralWeight_0(float u_8)
{
    float lam_0 = 660.0f - 220.0f * u_8;
    float dr_0 = (lam_0 - 615.0f) / 42.0f;
    float dv_0 = (lam_0 - 445.0f) / 16.0f;
    float dg_0 = (lam_0 - 540.0f) / 42.0f;
    float db_0 = (lam_0 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}



float dispersiveIor_0(float ior_1, float dispersion_0, float u_9)
{
    float lam_1 = 660.0f - 220.0f * u_9;


    return max(ior_1 + (ior_1 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 331
float albedoAt_0(uint i_8, KernelContext_0 thread* kernelContext_33)
{

#line 331
    return (as_type<float>((kernelContext_33->lights_0[kernelContext_33->params_0[int(5)] * 20U + i_8])));
}


#line 532
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_34)
{
    float x_9 = saturate(cosO_0) * 31.0f;
    float y_2 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S374 = min(uint(x_9), 30U);
    uint _S375 = min(uint(y_2), 30U);
    float fx_1 = x_9 - float(_S374);
    float fy_1 = y_2 - float(_S375);
    uint _S376 = _S375 * 32U + _S374;

#line 540
    float _S377 = albedoAt_0(_S376, kernelContext_34);

#line 540
    float _S378 = albedoAt_0(_S376 + 1U, kernelContext_34);

#line 540
    float a_7 = mix(_S377, _S378, fx_1);
    uint _S379 = (_S375 + 1U) * 32U + _S374;

#line 541
    float _S380 = albedoAt_0(_S379, kernelContext_34);

#line 541
    float _S381 = albedoAt_0(_S379 + 1U, kernelContext_34);
    return mix(a_7, mix(_S380, _S381, fx_1), fy_1);
}


#line 559
float dielectricAlbedo_0(float cosO_1, float rough_1, float ior_2, bool outside_0, KernelContext_0 thread* kernelContext_35)
{
    float x_10 = saturate(cosO_1) * 15.0f;
    float y_3 = saturate(rough_1) * 15.0f;
    float z_1 = clamp((ior_2 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S382 = min(uint(x_10), 14U);
    uint _S383 = min(uint(y_3), 14U);
    uint z0_2 = uint(z_1);
    float _S384 = x_10 - float(_S382);
    float _S385 = y_3 - float(_S383);
    float fz_0 = z_1 - float(z0_2);

#line 569
    uint k_1;
    if(outside_0)
    {

#line 570
        k_1 = 0U;

#line 570
    }
    else
    {

#line 570
        k_1 = 9U;

#line 570
    }

#line 570
    uint _S386 = k_1 * 16U * 16U;
    thread array<float, int(2)> c_8;

#line 571
    k_1 = 0U;
    for(;;)
    {

#line 572
        if(k_1 < 2U)
        {
        }
        else
        {

#line 572
            break;
        }

        uint _S387 = 1280U + (_S386 + ((z0_2 + k_1) * 16U + _S383) * 16U + _S382);

#line 575
        float _S388 = albedoAt_0(_S387, kernelContext_35);

#line 575
        float _S389 = albedoAt_0(_S387 + 1U, kernelContext_35);

#line 575
        float a_8 = mix(_S388, _S389, _S384);
        uint _S390 = _S387 + 16U;

#line 576
        float _S391 = albedoAt_0(_S390, kernelContext_35);

#line 576
        float _S392 = albedoAt_0(_S390 + 1U, kernelContext_35);
        c_8[k_1] = mix(a_8, mix(_S391, _S392, _S384), _S385);

#line 572
        k_1 = k_1 + 1U;

#line 572
    }

#line 579
    return mix(c_8[int(0)], c_8[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_6, KernelContext_0 thread* kernelContext_36)
{
    float x_11 = saturate(cosO_2) * 15.0f;
    float y_4 = saturate(r_6) * 15.0f;
    uint _S393 = min(uint(x_11), 14U);
    uint _S394 = min(uint(y_4), 14U);
    float fx_2 = x_11 - float(_S393);
    float fy_2 = y_4 - float(_S394);
    uint _S395 = 1024U + _S394 * 16U + _S393;

#line 591
    float _S396 = albedoAt_0(_S395, kernelContext_36);

#line 591
    float _S397 = albedoAt_0(_S395 + 1U, kernelContext_36);

#line 591
    float a_9 = mix(_S396, _S397, fx_2);
    uint _S398 = 1024U + (_S394 + 1U) * 16U + _S393;

#line 592
    float _S399 = albedoAt_0(_S398, kernelContext_36);

#line 592
    float _S400 = albedoAt_0(_S398 + 1U, kernelContext_36);
    return mix(a_9, mix(_S399, _S400, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S401 = rgb_0.x;

#line 58
    float _S402 = rgb_0.y;

#line 58
    float _S403 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S401 - 0.014611000195145607f * _S402 + 0.039239998906850815f * _S403, -0.17695799469947815f * _S401 + 1.2392250299453735f * _S402 - 0.0622670017182827f * _S403, 0.048197001218795776f * _S401 - 0.034299999475479126f * _S402 + 0.98610299825668335f * _S403), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S404 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S404;
    float _S405 = n1_1 * cos1_0;

#line 110
    float _S406 = n2_1 * _S404;

#line 110
    *rs_1 = (_S405 - _S406) / max(_S405 + _S406, 9.99999997475242708e-07f);
    float _S407 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S407 - n1_1 * *cos2_0) / max(_S407 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
    return;
}


float airyReflectancePol_0(float r12_0, float r23_0, float cosDelta_0)
{
    float r12Sq_0 = r12_0 * r12_0;
    float r23Sq_0 = r23_0 * r23_0;
    float cross2_0 = 2.0f * r12_0 * r23_0 * cosDelta_0;


    return saturate((r12Sq_0 + r23Sq_0 + cross2_0) / max(1.0f + r12Sq_0 * r23Sq_0 + cross2_0, 9.99999997475242708e-07f));
}




float evalThinFilmAirySingle_0(float cosI_2, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_2, float baseF0Lam_0, float lamNm_0)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_2, iorBase_0), baseF0Lam_0, metallic_2);
    }
    thread float r12s_0;

#line 142
    thread float r12p_0;

#line 142
    thread float cos2_1;
    fresnelAmplitudesDielectric_0(cosI_2, 1.0f, iorFilm_0, &r12s_0, &r12p_0, &cos2_1);

#line 148
    float cosDelta_1 = cos(6.2831854820251465f * (2.0f * iorFilm_0 * thicknessNm_0 * cos2_1) / max(lamNm_0, 100.0f));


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


#line 20
float3 cie1931Xyz_0(float lam_3)
{
    float _S408 = lam_3 - 442.0f;

#line 22
    float _S409;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S409 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S409 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_2 = _S408 * _S409;
    float _S410 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S409 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S409 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S410 * _S409;
    float _S411 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S409 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S409 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S411 * _S409;
    float x_12 = 0.3619999885559082f * exp(-0.5f * t1_2 * t1_2) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S412 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S409 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S409 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_3 = _S412 * _S409;
    float _S413 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S409 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S409 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_3 = _S413 * _S409;
    float y_5 = 0.82099997997283936f * exp(-0.5f * u1_3 * u1_3) + 0.28600001335144043f * exp(-0.5f * u2_3 * u2_3);

    float _S414 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S409 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S409 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S414 * _S409;
    float _S415 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S409 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S409 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S415 * _S409;

    return float3(x_12, y_5, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S416 = xyz_0.x;

#line 43
    float _S417 = xyz_0.y;

#line 43
    float _S418 = xyz_0.z;



    return float3(3.2404541969299316f * _S416 - 1.5371384620666504f * _S417 - 0.49853140115737915f * _S418, -0.96926599740982056f * _S416 + 1.8760107755661011f * _S417 + 0.041556000709533691f * _S418, 0.055643398314714432f * _S416 - 0.20402589440345764f * _S417 + 1.057225227355957f * _S418) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_3, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_3, float3 albedo_3)
{

#line 177
    float3 _S419 = float3(0.0f) ;

#line 177
    uint k_2 = 0U;

#line 177
    float3 acc_2 = _S419;


    for(;;)
    {

#line 180
        if(k_2 < 8U)
        {
        }
        else
        {

#line 180
            break;
        }
        float lam_5 = 380.0f + (float(k_2) + 0.5f) * 42.5f;

#line 182
        float baseF0_0;
        if(metallic_3 > 9.9999997473787516e-05f)
        {

#line 183
            baseF0_0 = spectralUpsample_0(albedo_3, lam_5);

#line 183
        }
        else
        {

#line 183
            baseF0_0 = 0.039999999105930328f;

#line 183
        }

        float3 acc_3 = acc_2 + float3(evalThinFilmAirySingle_0(cosI_3, iorFilm_1, thicknessNm_1, iorBase_1, metallic_3, baseF0_0, lam_5))  * spectralCmfRgb_0(lam_5);

#line 180
        k_2 = k_2 + 1U;

#line 180
        acc_2 = acc_3;

#line 180
    }

#line 187
    return saturate(acc_2 * float3(0.125f) );
}


#line 233 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_4, float u2_4)
{
    float r_7 = sqrt(u1_4);
    float phi_6 = 6.2831854820251465f * u2_4;
    return float3(r_7 * cos(phi_6), r_7 * sin(phi_6), sqrt(max(0.0f, 1.0f - u1_4)));
}


#line 1368
bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_5, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_37)
{

#line 1380
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1383
    uint hop_0 = 0U;

#line 1383
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1384
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1384
            break;
        }
        float rem_0 = tMax_5 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1388
            return false;
        }

#line 1389
        thread RayDesc_0 r_8;
        (&r_8)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_8)->Direction_0 = rd_0;
        (&r_8)->TMin_0 = 0.0f;
        (&r_8)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_5;
        (&q_5)->reset({ (r_8.Origin_0), (r_8.Direction_0), (r_8.TMin_0), (r_8.TMax_0) }, (kernelContext_37->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1396
            bool _S420 = ((&q_5)->next());

#line 1396
            if(_S420)
            {
            }
            else
            {

#line 1396
                break;
            }

#line 1396
        }
        uint _S421 = (_slang_committed_intersection_type_to_uint((&q_5)->get_committed_intersection_type()));

#line 1397
        if(_S421 != 1U)
        {

#line 1398
            return false;
        }

#line 1399
        float dt_0 = ((&q_5)->get_committed_distance());
        uint _S422 = ((&q_5)->get_committed_instance_id());

#line 1400
        if(_S422 == targetInst_0)
        {
            uint prim_1 = ((&q_5)->get_committed_primitive_id());

#line 1402
            float3 _S423 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_37);

            if((dot(rd_0, _S423)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S423;
                *exitPrim_0 = prim_1;
                float2 _S424 = ((&q_5)->get_committed_triangle_barycentric_coord());

#line 1409
                *exitBary_0 = _S424;
                return true;
            }

#line 1400
        }

#line 1413
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1384
        hop_0 = hop_0 + 1U;

#line 1384
        walked_0 = walked_1;

#line 1384
    }

#line 1415
    return false;
}


#line 226
float3 transformNormal_0(uint base_4, float3 n_12, KernelContext_0 thread* kernelContext_38)
{

#line 226
    InstXform_0 _S425 = loadInstXform_0(base_4, kernelContext_38);

#line 226
    thread InstXform_0 _S426 = _S425;

#line 226
    NormalXform_0 _S427 = makeNormalXform_0(&_S426);

#line 226
    thread NormalXform_0 _S428 = _S427;

#line 226
    float3 _S429 = xformNormal_0(&_S428, n_12);

    return _S429;
}


#line 1420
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

#line 1430
    float3 _S430 = vertexNormal_0(i0_3, kernelContext_39);
    float3 _S431 = float3(b0_0)  * _S430;

#line 1431
    float3 _S432 = vertexNormal_0(i1_0, kernelContext_39);

#line 1431
    float3 _S433 = _S431 + float3(b1_1)  * _S432;

#line 1431
    float3 _S434 = vertexNormal_0(i2_0, kernelContext_39);

#line 1431
    float3 nsObj_0 = _S433 + float3(b2_1)  * _S434;

#line 1431
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1433
        float3 _S435 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_39);

        float3 ns_1 = normalize(_S435);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1436
            ns_0 = - ns_1;

#line 1436
        }
        else
        {

#line 1436
            ns_0 = ns_1;

#line 1436
        }

#line 1433
    }
    else
    {

#line 1433
        ns_0 = ngOut_0;

#line 1433
    }

#line 1439
    uint mi_2 = kernelContext_39->instances_0[inst_3 + 2U] * 56U;
    uint texNm_0 = uint(kernelContext_39->materials_0[mi_2 + 13U]);

#line 1440
    bool _S436;
    if(texNm_0 > 0U)
    {

#line 1441
        _S436 = bumpWeight_0 > 0.0099999997764825821f;

#line 1441
    }
    else
    {

#line 1441
        _S436 = false;

#line 1441
    }

#line 1441
    if(_S436)
    {
        uint _S437 = inst_3 + 4U;

#line 1443
        float3 _S438 = vertexPos_0(i0_3, kernelContext_39);

#line 1443
        float3 _S439 = transformPoint_0(_S437, _S438, kernelContext_39);

#line 1443
        float3 _S440 = vertexPos_0(i1_0, kernelContext_39);

#line 1443
        float3 _S441 = transformPoint_0(_S437, _S440, kernelContext_39);

#line 1443
        float3 _S442 = vertexPos_0(i2_0, kernelContext_39);

#line 1443
        float3 _S443 = transformPoint_0(_S437, _S442, kernelContext_39);


        float3 e1_0 = _S441 - _S439;
        float3 e2_0 = _S443 - _S439;
        uint _S444 = 8U * i0_3;

#line 1448
        float2 uv0_2 = float2(kernelContext_39->uvs_0[_S444], kernelContext_39->uvs_0[_S444 + 1U]);
        uint _S445 = 8U * i1_0;
        uint _S446 = 8U * i2_0;
        float2 _S447 = float2(kernelContext_39->uvs_0[_S445], kernelContext_39->uvs_0[_S445 + 1U]) - uv0_2;

#line 1451
        float2 _S448 = float2(kernelContext_39->uvs_0[_S446], kernelContext_39->uvs_0[_S446 + 1U]) - uv0_2;

#line 1451
        float2 uv_2 = uv0_2 + float2(b1_1)  * _S447 + float2(b2_1)  * _S448;


        float _S449 = _S447.x;

#line 1454
        float _S450 = _S448.y;

#line 1454
        float _S451 = _S448.x;

#line 1454
        float _S452 = _S447.y;

#line 1454
        float det_0 = _S449 * _S450 - _S451 * _S452;

#line 1454
        float3 _S453 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S450)  - e2_0 * float3(_S452) ) / _S453;
        float3 dPdv_0 = (e2_0 * float3(_S449)  - e1_0 * float3(_S451) ) / _S453;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1458
            _S436 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1458
        }
        else
        {

#line 1458
            _S436 = false;

#line 1458
        }

#line 1458
        if(_S436)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1461
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1462
                bt_1 = - bt_0;

#line 1462
            }
            else
            {

#line 1462
                bt_1 = bt_0;

#line 1462
            }

#line 1462
            float3 _S454 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_39);

            float3 nt_0 = _S454 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_39->materials_0[mi_2 + 14U] * bumpWeight_0;

#line 1465
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1458
        }

#line 1441
    }

#line 1469
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1469
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1469
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_4, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_40)
{

#line 1489
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S455 = float3(1.0f) ;

#line 1492
    *rwThr_0 = _S455;
    float3 a_10 = clamp(albedo_4, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1493
    float3 _S456 = float3(1.0f) ;

    float3 sssAlpha_0 = _S456 - exp(a_10 * (float3(-5.094059944152832f)  + a_10 * (float3(2.6118800640106201f)  - a_10 * float3(4.3180499076843262f) )));


    float3 _S457 = float3(9.9999997473787516e-05f) ;
    float3 _S458 = _S456 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S455 - sssAlpha_0), _S457)), float3(0.18000000715255737f) , _S455), _S457);


    float _S459 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S460 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S461 = - ngIn_0;

#line 1506
    thread float3 tIn_0;

#line 1506
    thread float3 bIn_0;
    basis_0(_S461, &tIn_0, &bIn_0);
    float _S462 = Rng_next_0(rng_2);

#line 1508
    float _S463 = Rng_next_0(rng_2);

#line 1508
    float3 dLoc_0 = cosineLocal_0(_S462, _S463);

#line 1508
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S461);

#line 1508
    uint step_2 = 0U;

#line 1508
    float3 pos_1 = _S460;


    for(;;)
    {

#line 1511
        if(step_2 < 48U)
        {
        }
        else
        {

#line 1511
            break;
        }
        float3 _S464 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S464.x + _S464.y + _S464.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1516
            return false;
        }

#line 1517
        float3 cpdf_0 = _S464 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S465 = cpdf_0.x;

#line 1519
        uint ch_0;

#line 1519
        if(uc_0 < _S465)
        {

#line 1519
            ch_0 = 0U;

#line 1519
        }
        else
        {

#line 1519
            if(uc_0 < (_S465 + cpdf_0.y))
            {

#line 1519
                ch_0 = 1U;

#line 1519
            }
            else
            {

#line 1519
                ch_0 = 2U;

#line 1519
            }

#line 1519
        }

        float _S466 = Rng_next_0(rng_2);

#line 1521
        float tStep_0 = - log(max(1.0f - _S466, 9.99999997475242708e-07f)) / _S458[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1526
        bool _S467 = traceSameInstanceExit_0(targetInst_1, pos_1, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_40);
        if(_S467)
        {
            float3 tr_7 = exp(- _S458 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_7);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1532
                return false;
            }

#line 1533
            *rwThr_0 = *rwThr_0 * (tr_7 / float3(pdfExit_0) );
            *pExit_0 = pos_1 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1535
            float3 _S468 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S459, kernelContext_40);
            *nExitShade_0 = _S468;
            return true;
        }

#line 1537
        float3 _S469 = float3(tStep_0) ;


        float3 pos_2 = pos_1 + rd_1 * _S469;
        float3 tr_8 = exp(- _S458 * _S469);
        float pdfScat_0 = dot(cpdf_0, _S458 * tr_8);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1544
            return false;
        }

#line 1545
        *rwThr_0 = *rwThr_0 * (_S458 * sssAlpha_0 * tr_8 / float3(pdfScat_0) );


        float _S470 = Rng_next_0(rng_2);

#line 1548
        float cosT_1 = 1.0f - 2.0f * _S470;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_1 * cosT_1));
        float _S471 = Rng_next_0(rng_2);

#line 1550
        float phi_7 = 6.2831854820251465f * _S471;
        float3 _S472 = float3(sinT_0 * cos(phi_7), sinT_0 * sin(phi_7), cosT_1);


        if(step_2 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S473 = Rng_next_0(rng_2);

#line 1557
            if(_S473 > pr_0)
            {

#line 1558
                return false;
            }

#line 1559
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1554
        }

#line 1511
        uint _S474 = step_2 + 1U;

#line 1511
        rd_1 = _S472;

#line 1511
        step_2 = _S474;

#line 1511
        pos_1 = pos_2;

#line 1511
    }

#line 1562
    return false;
}


#line 71
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 162
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_41)
{
    uint w_10 = kernelContext_41->params_0[int(0)];
    uint _S475 = pixel_5 / w_10;

#line 165
    uint _S476 = _S475 * 32U / kernelContext_41->params_0[int(1)];

#line 165
    uint _S477 = _S476 * 32U;

#line 165
    uint _S478 = pixel_5 % w_10;

#line 165
    uint _S479 = _S478 * 32U / w_10;

#line 165
    uint tile_0 = _S477 + _S479;
    return ((kernelContext_41->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1578
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1578
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1848
void restirGbuffer_0(uint pixel_6, float3 p_31, float3 n_13, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_42)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_42->params_0[int(6)] & 1U);
    *(kernelContext_42->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_42->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_42->restir_0+(co_1 + 8U)) = p_31.x;
    *(kernelContext_42->restir_0+(co_1 + 9U)) = p_31.y;
    *(kernelContext_42->restir_0+(co_1 + 10U)) = p_31.z;
    *(kernelContext_42->restir_0+(co_1 + 11U)) = n_13.x;
    *(kernelContext_42->restir_0+(co_1 + 12U)) = n_13.y;
    *(kernelContext_42->restir_0+(co_1 + 13U)) = n_13.z;
    *(kernelContext_42->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_42->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1601
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_1, int thread* dy_1)
{
    if(spRadius_0 <= int(0))
    {
        *dx_1 = int(0);
        *dy_1 = int(0);
        return false;
    }
    float _S480 = Rng_next_0(rng_3);

#line 1609
    float angle_0 = _S480 * 6.2831854820251465f;
    float _S481 = Rng_next_0(rng_3);

#line 1610
    float rad_1 = sqrt(_S481) * float(spRadius_0);
    *dx_1 = int(round(cos(angle_0) * rad_1));
    *dy_1 = int(round(sin(angle_0) * rad_1));

#line 1612
    bool _S482;
    if((*dx_1) != int(0))
    {

#line 1613
        _S482 = true;

#line 1613
    }
    else
    {

#line 1613
        _S482 = (*dy_1) != int(0);

#line 1613
    }

#line 1613
    return _S482;
}


#line 1581
bool restirCompatible_0(uint ro_1, float3 p_32, float3 n_14, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_43)
{
    if((as_type<uint>((*(kernelContext_43->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1584
        return false;
    }
    if((dot(float3(*(kernelContext_43->restir_0+(ro_1 + 11U)), *(kernelContext_43->restir_0+(ro_1 + 12U)), *(kernelContext_43->restir_0+(ro_1 + 13U))), n_14)) < 0.89999997615814209f)
    {

#line 1587
        return false;
    }

#line 1588
    if((abs(*(kernelContext_43->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1589
        return false;
    }

#line 1590
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_43->restir_0+(ro_1 + 15U));

#line 1592
        bool _S483;

        if((as_type<uint>((*(kernelContext_43->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1594
            _S483 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1594
        }
        else
        {

#line 1594
            _S483 = false;

#line 1594
        }

#line 1593
        return _S483;
    }


    return (length(float3(*(kernelContext_43->restir_0+(ro_1 + 8U)), *(kernelContext_43->restir_0+(ro_1 + 9U)), *(kernelContext_43->restir_0+(ro_1 + 10U))) - p_32)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 260
float DAniso_0(float3 h_18, float ax_0, float ay_0)
{
    float hx_0 = h_18.x / ax_0;
    float hy_0 = h_18.y / ay_0;
    float _S484 = h_18.z;

#line 264
    float d_10 = hx_0 * hx_0 + hy_0 * hy_0 + _S484 * _S484;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_10 * d_10);
}


#line 247
float G1Aniso_0(float3 v_20, float ax_1, float ay_1)
{
    float _S485 = max(abs(v_20.z), 9.9999997473787516e-06f);
    float _S486 = v_20.x;

#line 250
    float _S487 = v_20.y;

#line 250
    return 2.0f * _S485 / (_S485 + sqrt(ax_1 * ax_1 * _S486 * _S486 + ay_1 * ay_1 * _S487 * _S487 + _S485 * _S485));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_11 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_11 * d_11);
}


#line 240
float G1_0(float cosT_2, float alpha_4)
{
    float c2_1 = cosT_2 * cosT_2;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 268
float3 schlick_0(float3 f0_0, float c_9)
{
    float m_0 = 1.0f - saturate(c_9);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 499
struct Surface_0
{
    float3 albedo_5;
    float metallic_4;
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


#line 549
float3 multiscatterFactor_0(const Surface_0 thread* s_15, float cosO_3, KernelContext_0 thread* kernelContext_44)
{
    if(kernelContext_44->params_0[int(29)] == 0U)
    {

#line 552
        return float3(1.0f) ;
    }

#line 552
    float3 _S488 = s_15->albedo_5;

#line 552
    float _S489 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_15->alphaX_0 * s_15->alphaX_0 + s_15->alphaY_0 * s_15->alphaY_0)), kernelContext_44);

    return float3(1.0f)  + _S488 * float3((1.0f / max(_S489, 0.05000000074505806f) - 1.0f)) ;
}


#line 598
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_6)
{



    return (2.0f + 1.0f / alpha_6) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_6) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 524
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 608
Lobes_0 evalLobes_0(const Surface_0 thread* s_16, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_45)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S490 = max(dot(woL_0, hh_0), 0.0f);

#line 611
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 614
        core_0 = DAniso_0(hh_0, s_16->alphaX_0, s_16->alphaY_0) * G1Aniso_0(woL_0, s_16->alphaX_0, s_16->alphaY_0) * G1Aniso_0(wiL_0, s_16->alphaX_0, s_16->alphaY_0) / (4.0f * woL_0.z);

#line 614
    }
    else
    {

#line 615
        float _S491 = woL_0.z;

#line 615
        core_0 = D_0(hh_0.z, s_16->alpha_5) * G1_0(_S491, s_16->alpha_5) * G1_0(wiL_0.z, s_16->alpha_5) / (4.0f * _S491);

#line 614
    }

#line 614
    float t_7;

    if(transmissionCompiled_0)
    {

#line 616
        t_7 = s_16->transmission_1;

#line 616
    }
    else
    {

#line 616
        t_7 = 0.0f;

#line 616
    }

#line 616
    float3 _S492 = s_16->albedo_5;
    float3 fMetal_0 = schlick_0(s_16->albedo_5, _S490);

#line 617
    float _S493 = s_16->ior_3;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S490, s_16->ior_3)) ;

#line 618
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 619
        fDielTrans_0 = float3(fresnelDielectric_0(_S490, s_16->eta_3)) ;

#line 619
    }
    else
    {

#line 619
        fDielTrans_0 = fDielOpaque_0;

#line 619
    }

#line 619
    bool _S494;
    if(layeredBsdfCompiled_0)
    {

#line 620
        _S494 = (s_16->iridescence_0) > 0.0f;

#line 620
    }
    else
    {

#line 620
        _S494 = false;

#line 620
    }

#line 620
    float3 fMetal_1;

#line 620
    float3 fDielOpaque_1;

#line 620
    if(_S494)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S490, s_16->iridescenceIor_0, s_16->iridescenceThickness_0, _S493, s_16->metallic_4, _S492);
        float3 _S495 = float3(s_16->iridescence_0) ;
        float3 _S496 = mix(fDielOpaque_0, fIrid_0, _S495);
        float3 _S497 = mix(fDielTrans_0, fIrid_0, _S495);

#line 625
        fMetal_1 = mix(fMetal_0, fIrid_0, _S495);

#line 625
        fDielTrans_0 = _S497;

#line 625
        fDielOpaque_1 = _S496;

#line 620
    }
    else
    {

#line 620
        fMetal_1 = fMetal_0;

#line 620
        fDielOpaque_1 = fDielOpaque_0;

#line 620
    }

#line 627
    thread Lobes_0 l_2;

#line 627
    float _S498 = s_16->metallic_4;
    float3 _S499 = float3(s_16->metallic_4)  * fMetal_1;

#line 628
    float _S500 = woL_0.z;

#line 628
    float3 _S501 = multiscatterFactor_0(s_16, _S500, kernelContext_45);
    float _S502 = 1.0f - _S498;

#line 629
    float _S503 = 1.0f - t_7;

#line 628
    (&l_2)->specular_1 = _S499 * _S501 * float3(core_0)  + float3(_S502)  * (float3(t_7)  * fDielTrans_0 * float3(s_16->tComp_0)  + float3(_S503)  * fDielOpaque_1) * float3(core_0) ;

    float _S504 = wiL_0.z;

#line 630
    (&l_2)->diffuse_0 = float3((_S502 * _S503 * (1.0f - s_16->fSelEval_0)))  * _S492 * float3((_S504 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 632
        _S494 = (s_16->sheenP_0) > 0.0f;

#line 632
    }
    else
    {

#line 632
        _S494 = false;

#line 632
    }

#line 632
    if(_S494)
    {

#line 632
        float3 _S505 = float3((1.0f - s_16->sheenP_0)) ;

        (&l_2)->specular_1 = _S505 * (&l_2)->specular_1 + s_16->sheenColor_0 * float3(sheenCore_0(_S500, _S504, hh_0.z, s_16->sheenAlpha_0)) ;
        (&l_2)->diffuse_0 = (&l_2)->diffuse_0 * _S505;

#line 632
    }

#line 637
    if(layeredBsdfCompiled_0)
    {

#line 637
        _S494 = (s_16->coat_1) > 0.0f;

#line 637
    }
    else
    {

#line 637
        _S494 = false;

#line 637
    }

#line 637
    if(_S494)
    {

#line 637
        float3 _S506 = float3((1.0f - s_16->coatAtten_0)) ;



        (&l_2)->specular_1 = _S506 * (&l_2)->specular_1 + float3((s_16->coat_1 * fresnelDielectric_0(_S490, 1.5f) * (D_0(hh_0.z, s_16->coatAlpha_0) * G1_0(_S500, s_16->coatAlpha_0) * G1_0(_S504, s_16->coatAlpha_0) / (4.0f * _S500)))) ;
        (&l_2)->diffuse_0 = (&l_2)->diffuse_0 * _S506;

#line 637
    }

#line 644
    return l_2;
}


#line 680
float3 evalReflective_0(const Surface_0 thread* s_17, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_46)
{

#line 680
    Lobes_0 _S507 = evalLobes_0(s_17, woL_1, wiL_1, kernelContext_46);


    return _S507.specular_1 + _S507.diffuse_0;
}


#line 1867
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_33, float3 n_15, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_47)
{
    uint w_11 = kernelContext_47->params_0[int(0)];
    uint _S508 = kernelContext_47->params_0[int(6)] & 1U;
    float _S509 = float(max(kernelContext_47->params_0[int(38)], 1U));



    float3 _S510 = float3(0.0f) ;

#line 1875
    bool hasHistory_0;



    if(kernelContext_47->params_0[int(6)] > 0U)
    {

#line 1879
        hasHistory_0 = true;

#line 1879
    }
    else
    {

#line 1879
        hasHistory_0 = kernelContext_47->params_0[int(99)] != 0U;

#line 1879
    }

#line 1879
    uint k_3;

#line 1879
    float pSel_1;

#line 1879
    float mTotal_0;

#line 1879
    float wsum_0;

#line 1879
    float3 cSel_0;

#line 1879
    float3 xSel_0;

#line 1879
    float3 nSel_0;

#line 1879
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1880
        bool crossFrame_0;

        if(kernelContext_47->params_0[int(6)] == 0U)
        {

#line 1882
            crossFrame_0 = kernelContext_47->params_0[int(99)] != 0U;

#line 1882
        }
        else
        {

#line 1882
            crossFrame_0 = false;

#line 1882
        }
        uint _S511 = pixel_7 % w_11;

#line 1883
        int nx_4 = int(_S511);
        uint _S512 = pixel_7 / w_11;

#line 1884
        int ny_2 = int(_S512);

#line 1884
        uint _S513;

        if(crossFrame_0)
        {

#line 1886
            _S513 = 0U;

#line 1886
        }
        else
        {

#line 1886
            _S513 = kernelContext_47->params_0[int(85)];

#line 1886
        }
        int _S514 = int(kernelContext_47->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_47->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_47->params_0[int(43)] * 1759714724U)));

#line 1890
        pSel_1 = 0.0f;

#line 1890
        cSel_0 = _S510;

#line 1890
        xSel_0 = _S510;

#line 1890
        nSel_0 = _S510;

#line 1890
        lSel_0 = _S510;

#line 1890
        k_3 = 0U;

#line 1890
        mTotal_0 = 0.0f;

#line 1890
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1891
            if(k_3 < (1U + _S513))
            {
            }
            else
            {

#line 1891
                break;
            }

#line 1891
            bool _S515;

#line 1891
            bool _S516;

#line 1891
            int ny_3;

#line 1891
            int nx_5;



            if(k_3 > 0U)
            {
                thread int dx_2;

#line 1897
                thread int dy_2;
                bool _S517 = sampleDiskOffset_0(_S514, &nrng_0, &dx_2, &dy_2);

#line 1898
                if(!_S517)
                {

#line 1899
                    k_3 = k_3 + 1U;

#line 1891
                    continue;
                }

#line 1900
                int nx_6 = nx_4 + dx_2;
                int ny_4 = ny_2 + dy_2;
                if(nx_6 < int(0))
                {

#line 1902
                    hasHistory_0 = true;

#line 1902
                }
                else
                {

#line 1902
                    hasHistory_0 = ny_4 < int(0);

#line 1902
                }

#line 1902
                if(hasHistory_0)
                {

#line 1902
                    _S515 = true;

#line 1902
                }
                else
                {

#line 1902
                    _S515 = nx_6 >= int(w_11);

#line 1902
                }

#line 1902
                if(_S515)
                {

#line 1902
                    _S516 = true;

#line 1902
                }
                else
                {

#line 1902
                    _S516 = ny_4 >= int(kernelContext_47->params_0[int(1)]);

#line 1902
                }

#line 1902
                if(_S516)
                {

#line 1903
                    k_3 = k_3 + 1U;

#line 1891
                    continue;
                }

#line 1891
                ny_3 = ny_4;

#line 1891
                nx_5 = nx_6;



            }
            else
            {

#line 1895
                ny_3 = ny_2;

#line 1895
                nx_5 = nx_4;

#line 1895
            }

#line 1905
            uint ro_2 = restirBase_0(uint(ny_3) * w_11 + uint(nx_5), _S508 ^ 1U);

#line 1905
            float _S518 = surf_0->alpha_5;
            if(crossFrame_0)
            {

#line 1906
                hasHistory_0 = k_3 == 0U;

#line 1906
            }
            else
            {

#line 1906
                hasHistory_0 = false;

#line 1906
            }

#line 1906
            bool _S519 = restirCompatible_0(ro_2, p_33, n_15, pHitT_2, _S518, objMat_2, hasHistory_0, kernelContext_47);

#line 1906
            if(!_S519)
            {

#line 1907
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1908
            float _S520 = min(*(kernelContext_47->restir_0+(ro_2 + 26U)), _S509);
            if(_S520 <= 0.0f)
            {

#line 1910
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1911
            float mTotal_1 = mTotal_0 + _S520;
            if((as_type<uint>((*(kernelContext_47->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1912
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1914
            float3 pq_0 = float3(*(kernelContext_47->restir_0+(ro_2 + 8U)), *(kernelContext_47->restir_0+(ro_2 + 9U)), *(kernelContext_47->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_47->restir_0+(ro_2 + 16U)), *(kernelContext_47->restir_0+(ro_2 + 17U)), *(kernelContext_47->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_47->restir_0+(ro_2 + 19U)), *(kernelContext_47->restir_0+(ro_2 + 20U)), *(kernelContext_47->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_47->restir_0+(ro_2 + 22U)), *(kernelContext_47->restir_0+(ro_2 + 23U)), *(kernelContext_47->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_33;
            float dR_0 = length(toX_0);
            float3 wi_1 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_3 = dot(n_15, wi_1);
            float cosR_0 = abs(dot(n2_2, wi_1));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_3 <= 0.0f)
            {

#line 1925
                _S515 = true;

#line 1925
            }
            else
            {

#line 1925
                _S515 = dR_0 < 0.0010000000474974513f;

#line 1925
            }

#line 1925
            if(_S515)
            {

#line 1925
                _S516 = true;

#line 1925
            }
            else
            {

#line 1925
                _S516 = dQ_0 < 0.0010000000474974513f;

#line 1925
            }

#line 1925
            bool _S521;

#line 1925
            if(_S516)
            {

#line 1925
                _S521 = true;

#line 1925
            }
            else
            {

#line 1925
                _S521 = cosR_0 < 0.05000000074505806f;

#line 1925
            }

#line 1925
            bool _S522;

#line 1925
            if(_S521)
            {

#line 1925
                _S522 = true;

#line 1925
            }
            else
            {

#line 1925
                _S522 = cosQ_0 < 0.05000000074505806f;

#line 1925
            }

#line 1925
            if(_S522)
            {

#line 1925
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1927
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1927
            bool _S523;
            if(jac_0 > 5.0f)
            {

#line 1928
                _S523 = true;

#line 1928
            }
            else
            {

#line 1928
                _S523 = jac_0 < 0.20000000298023224f;

#line 1928
            }

#line 1928
            if(_S523)
            {

#line 1928
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1891
            float3 _S524 = evalReflective_0(surf_0, woL_2, float3(dot(wi_1, T_0), dot(wi_1, B_0), cosT_3), kernelContext_47);

#line 1930
            float3 c_10 = _S524 * l2_1;
            float phat_0 = lum_0(c_10);

#line 1931
            bool _S525;
            if(phat_0 <= 0.0f)
            {

#line 1932
                _S525 = true;

#line 1932
            }
            else
            {

#line 1932
                _S525 = !isfinite(phat_0);

#line 1932
            }

#line 1932
            bool _S526;

#line 1932
            if(_S525)
            {

#line 1932
                _S526 = true;

#line 1932
            }
            else
            {

#line 1932
                bool _S527 = occluded_0(p_33, wi_1, dR_0 * 0.99900001287460327f, kernelContext_47);

#line 1932
                _S526 = _S527;

#line 1932
            }

#line 1932
            if(_S526)
            {

#line 1932
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1934
            float wgt_0 = phat_0 * *(kernelContext_47->restir_0+(ro_2 + 25U)) * _S520 * jac_0;

#line 1934
            bool _S528;
            if(!isfinite(wgt_0))
            {

#line 1935
                _S528 = true;

#line 1935
            }
            else
            {

#line 1935
                _S528 = wgt_0 <= 0.0f;

#line 1935
            }

#line 1935
            if(_S528)
            {

#line 1935
                mTotal_0 = mTotal_1;
                k_3 = k_3 + 1U;

#line 1891
                continue;
            }

#line 1937
            float wsum_1 = wsum_0 + wgt_0;
            float _S529 = Rng_next_0(rng_4);

#line 1938
            float pSel_2;

#line 1938
            float3 cSel_1;

#line 1938
            float3 xSel_1;

#line 1938
            float3 nSel_1;

#line 1938
            float3 lSel_1;

#line 1938
            if((_S529 * wsum_1) < wgt_0)
            {

#line 1938
                pSel_2 = phat_0;

#line 1938
                cSel_1 = c_10;

#line 1938
                xSel_1 = x2_0;

#line 1938
                nSel_1 = n2_2;

#line 1938
                lSel_1 = l2_1;

#line 1938
            }
            else
            {

#line 1938
                pSel_2 = pSel_1;

#line 1938
                cSel_1 = cSel_0;

#line 1938
                xSel_1 = xSel_0;

#line 1938
                nSel_1 = nSel_0;

#line 1938
                lSel_1 = lSel_0;

#line 1938
            }

#line 1938
            pSel_1 = pSel_2;

#line 1938
            cSel_0 = cSel_1;

#line 1938
            xSel_0 = xSel_1;

#line 1938
            nSel_0 = nSel_1;

#line 1938
            lSel_0 = lSel_1;

#line 1938
            mTotal_0 = mTotal_1;

#line 1938
            wsum_0 = wsum_1;

#line 1891
            k_3 = k_3 + 1U;

#line 1891
        }

#line 1880
    }
    else
    {

#line 1880
        pSel_1 = 0.0f;

#line 1880
        cSel_0 = _S510;

#line 1880
        xSel_0 = _S510;

#line 1880
        nSel_0 = _S510;

#line 1880
        lSel_0 = _S510;

#line 1880
        wsum_0 = 0.0f;

#line 1880
        mTotal_0 = 0.0f;

#line 1880
    }

#line 1948
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_47->restir_0+so_0) = wsum_0;
    *(kernelContext_47->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_47->restir_0+(so_0 + 2U)) = pSel_1;

#line 1951
    k_3 = 0U;
    for(;;)
    {

#line 1952
        if(k_3 < 3U)
        {
        }
        else
        {

#line 1952
            break;
        }
        *(kernelContext_47->restir_0+(so_0 + 3U + k_3)) = cSel_0[k_3];
        *(kernelContext_47->restir_0+(so_0 + 6U + k_3)) = xSel_0[k_3];
        *(kernelContext_47->restir_0+(so_0 + 9U + k_3)) = nSel_0[k_3];
        *(kernelContext_47->restir_0+(so_0 + 12U + k_3)) = lSel_0[k_3];

#line 1952
        k_3 = k_3 + 1U;

#line 1952
    }

#line 1959
    *(kernelContext_47->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 99 "shaders/include/guiding.slang"
bool guideLookup_0(uint device* grid_1, uint readHalf_0, float3 p_34, float invCellSize_1, uint thread* cellBase_1, float thread* totalW_0)
{

    thread uint tag_2;
    uint cell_1 = guideCellHash_0(int3(floor(p_34 * float3(invCellSize_1) )), &tag_2);
    *cellBase_1 = readHalf_0 * 1245184U + cell_1 * 76U;
    *totalW_0 = 0.0f;
    if((*(grid_1+(*cellBase_1 + 73U))) != tag_2)
    {

#line 107
        return false;
    }

#line 108
    float _S530 = (as_type<float>((*(grid_1+(*cellBase_1 + 72U)))));

#line 108
    *totalW_0 = _S530;
    return _S530 > 0.0f;
}


#line 649 "shaders/include/pt_core.slang"
float3 evalTransmissive_0(const Surface_0 thread* s_18, float3 woL_3, float3 wiL_2)
{

#line 649
    bool _S531;

    if(!transmissionCompiled_0)
    {

#line 651
        _S531 = true;

#line 651
    }
    else
    {

#line 651
        _S531 = (s_18->transmission_1) <= 0.0f;

#line 651
    }

#line 651
    if(_S531)
    {

#line 651
        _S531 = true;

#line 651
    }
    else
    {

#line 651
        _S531 = (s_18->metallic_4) >= 1.0f;

#line 651
    }

#line 651
    if(_S531)
    {

#line 651
        _S531 = true;

#line 651
    }
    else
    {

#line 651
        _S531 = (s_18->alpha_5) < 0.0020000000949949026f;

#line 651
    }

#line 651
    if(_S531)
    {

#line 651
        _S531 = true;

#line 651
    }
    else
    {

#line 651
        _S531 = (wiL_2.z) >= 0.0f;

#line 651
    }

#line 651
    if(_S531)
    {

#line 652
        return float3(0.0f) ;
    }

#line 652
    float _S532 = s_18->eta_3;
    if((abs(s_18->eta_3 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 654
        return float3(0.0f) ;
    }

#line 655
    float3 ht_0 = - (woL_3 + float3(_S532)  * wiL_2);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 658
        return float3(0.0f) ;
    }

#line 659
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 659
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 660
        ht_2 = - ht_1;

#line 660
    }
    else
    {

#line 660
        ht_2 = ht_1;

#line 660
    }

    float vh_0 = dot(woL_3, ht_2);
    float lh_0 = dot(wiL_2, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 664
        _S531 = true;

#line 664
    }
    else
    {

#line 664
        _S531 = lh_0 >= 0.0f;

#line 664
    }

#line 664
    if(_S531)
    {

#line 665
        return float3(0.0f) ;
    }

#line 666
    float denom_0 = vh_0 + _S532 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 669
        return float3(0.0f) ;
    }

#line 670
    float F_0 = fresnelDielectric_0(vh_0, _S532);

#line 670
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 672
        dg_1 = DAniso_0(ht_2, s_18->alphaX_0, s_18->alphaY_0) * G1Aniso_0(woL_3, s_18->alphaX_0, s_18->alphaY_0) * G1Aniso_0(wiL_2, s_18->alphaX_0, s_18->alphaY_0);

#line 672
    }
    else
    {

#line 672
        dg_1 = D_0(ht_2.z, s_18->alpha_5) * G1_0(woL_3.z, s_18->alpha_5) * G1_0(abs(wiL_2.z), s_18->alpha_5);

#line 672
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S533 = (1.0f - s_18->metallic_4) * s_18->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 676
        dg_1 = (1.0f - s_18->sheenP_0) * (1.0f - s_18->coatAtten_0);

#line 676
    }
    else
    {

#line 676
        dg_1 = 1.0f;

#line 676
    }
    return s_18->albedo_5 * float3((_S533 * dg_1 * s_18->tComp_0 * btdfCos_0)) ;
}


#line 742
float reflectivePdf_0(const Surface_0 thread* s_19, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S534 = max(dot(woL_4, hh_1), 0.0f);

#line 745
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 747
        spec_0 = G1Aniso_0(woL_4, s_19->alphaX_0, s_19->alphaY_0) * DAniso_0(hh_1, s_19->alphaX_0, s_19->alphaY_0) / (4.0f * woL_4.z);

#line 747
    }
    else
    {

#line 748
        float _S535 = woL_4.z;

#line 748
        spec_0 = G1_0(_S535, s_19->alpha_5) * D_0(hh_1.z, s_19->alpha_5) / (4.0f * _S535);

#line 747
    }

#line 747
    float t_8;

    if(transmissionCompiled_0)
    {

#line 749
        t_8 = s_19->transmission_1;

#line 749
    }
    else
    {

#line 749
        t_8 = 0.0f;

#line 749
    }

#line 749
    float _S536 = s_19->metallic_4;
    float _S537 = 1.0f - s_19->metallic_4;

#line 750
    float q_6;

#line 750
    if(transmissionCompiled_0)
    {

#line 750
        q_6 = fresnelDielectric_0(_S534, s_19->eta_3);

#line 750
    }
    else
    {

#line 750
        q_6 = 0.0f;

#line 750
    }

#line 750
    float _S538 = 1.0f - t_8;
    float _S539 = wiL_3.z;
    float q_7 = (_S536 + _S537 * (t_8 * q_6 + _S538 * s_19->fSel_0)) * spec_0 + _S537 * _S538 * (1.0f - s_19->fSel_0) * _S539 / 3.1415927410125732f;

#line 752
    bool _S540;
    if(layeredBsdfCompiled_0)
    {

#line 753
        _S540 = (s_19->sheenP_0) > 0.0f;

#line 753
    }
    else
    {

#line 753
        _S540 = false;

#line 753
    }

#line 753
    if(_S540)
    {

#line 753
        q_6 = (1.0f - s_19->sheenP_0) * q_7 + s_19->sheenP_0 * _S539 / 3.1415927410125732f;

#line 753
    }
    else
    {

#line 753
        q_6 = q_7;

#line 753
    }

    if(layeredBsdfCompiled_0)
    {

#line 755
        _S540 = (s_19->coat_1) > 0.0f;

#line 755
    }
    else
    {

#line 755
        _S540 = false;

#line 755
    }

#line 755
    if(_S540)
    {
        float _S541 = woL_4.z;

#line 757
        q_6 = (1.0f - s_19->coatP_0) * q_6 + s_19->coatP_0 * (G1_0(_S541, s_19->coatAlpha_0) * D_0(hh_1.z, s_19->coatAlpha_0) / (4.0f * _S541));

#line 755
    }

#line 760
    return q_6;
}


#line 113 "shaders/include/guiding.slang"
float guidePdf_0(uint device* grid_2, uint cellBase_2, float totalW_1, float3 wi_2)
{


    return (as_type<float>((*(grid_2+(cellBase_2 + guideDirBin_0(wi_2)))))) / max(totalW_1, 9.999999960041972e-13f) * 5.0929579734802246f;
}


#line 707 "shaders/include/pt_core.slang"
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_6, uint cls_4, float3 c_11, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_48)
{
    if(depth_6 > 0U)
    {

#line 709
        float3 _S542 = clampIndirect_0(depth_6, c_11, kernelContext_48);


        this_3->total_0 = this_3->total_0 + _S542;
        if(lightingCompiled_0)
        {

#line 714
            Parts_file_0(this_3, depth_6, cls_4, _S542);

#line 713
        }

#line 709
    }
    else
    {

#line 718
        this_3->total_0 = this_3->total_0 + c_11;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 719
        }

#line 709
    }

#line 725
    return;
}


#line 386
void addSlot_0(uint pixel_8, uint slot_0, float3 u_10, float3 s_20, float3 wi_3, float lit_0, float r_9, KernelContext_0 thread* kernelContext_49)
{

#line 386
    bool _S543;

    if(any(isnan(u_10)))
    {

#line 388
        _S543 = true;

#line 388
    }
    else
    {

#line 388
        _S543 = any(isinf(u_10));

#line 388
    }

#line 388
    if(_S543)
    {

#line 388
        _S543 = true;

#line 388
    }
    else
    {

#line 388
        _S543 = any(isnan(s_20));

#line 388
    }

#line 388
    if(_S543)
    {

#line 388
        _S543 = true;

#line 388
    }
    else
    {

#line 388
        _S543 = any(isinf(s_20));

#line 388
    }

#line 388
    if(_S543)
    {

#line 389
        return;
    }

#line 390
    uint o_8 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_12 = lum_0(u_10);
    float wd_0 = w_12 + lum_0(s_20);
    float device* _S544 = kernelContext_49->lighting_0+o_8;

#line 393
    *_S544 = *_S544 + u_10.x;
    float device* _S545 = kernelContext_49->lighting_0+(o_8 + 1U);

#line 394
    *_S545 = *_S545 + u_10.y;
    float device* _S546 = kernelContext_49->lighting_0+(o_8 + 2U);

#line 395
    *_S546 = *_S546 + u_10.z;
    float device* _S547 = kernelContext_49->lighting_0+(o_8 + 3U);

#line 396
    *_S547 = *_S547 + w_12;
    float device* _S548 = kernelContext_49->lighting_0+(o_8 + 4U);

#line 397
    *_S548 = *_S548 + w_12 * r_9;
    float device* _S549 = kernelContext_49->lighting_0+(o_8 + 5U);

#line 398
    *_S549 = *_S549 + s_20.x;
    float device* _S550 = kernelContext_49->lighting_0+(o_8 + 6U);

#line 399
    *_S550 = *_S550 + s_20.y;
    float device* _S551 = kernelContext_49->lighting_0+(o_8 + 7U);

#line 400
    *_S551 = *_S551 + s_20.z;
    float device* _S552 = kernelContext_49->lighting_0+(o_8 + 8U);

#line 401
    *_S552 = *_S552 + wd_0 * wi_3.x;
    float device* _S553 = kernelContext_49->lighting_0+(o_8 + 9U);

#line 402
    *_S553 = *_S553 + wd_0 * wi_3.y;
    float device* _S554 = kernelContext_49->lighting_0+(o_8 + 10U);

#line 403
    *_S554 = *_S554 + wd_0 * wi_3.z;
    float device* _S555 = kernelContext_49->lighting_0+(o_8 + 11U);

#line 404
    *_S555 = *_S555 + wd_0 * lit_0;
    return;
}


#line 1619
bool restirLight_0(uint e_1, uint recv_0, float3 x_13, float3 p_35, float3 n_16, float3 thread* wi_4, float thread* dist_1, float thread* cosi_1, float3 thread* g_2, float thread* plsa_0, KernelContext_0 thread* kernelContext_50)
{
    uint o_9 = e_1 * 16U;
    float3 a_11 = float3(kernelContext_50->emitters_0[o_9], kernelContext_50->emitters_0[o_9 + 1U], kernelContext_50->emitters_0[o_9 + 2U]);
    float3 b_7 = float3(kernelContext_50->emitters_0[o_9 + 3U], kernelContext_50->emitters_0[o_9 + 4U], kernelContext_50->emitters_0[o_9 + 5U]);
    float3 c_12 = float3(kernelContext_50->emitters_0[o_9 + 6U], kernelContext_50->emitters_0[o_9 + 7U], kernelContext_50->emitters_0[o_9 + 8U]);
    float3 toL_0 = x_13 - p_35;
    float d2_0 = dot(toL_0, toL_0);
    float _S556 = sqrt(d2_0);

#line 1627
    *dist_1 = _S556;
    float3 _S557 = toL_0 / float3(max(_S556, 9.99999997475242708e-07f)) ;

#line 1628
    *wi_4 = _S557;
    float cosl_0 = abs(dot(normalize(cross(b_7 - a_11, c_12 - a_11)), _S557));
    *cosi_1 = dot(n_16, _S557);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_50->emitters_0[o_9 + 15U]);
    *g_2 = float3(kernelContext_50->emitters_0[o_9 + 9U], kernelContext_50->emitters_0[o_9 + 10U], kernelContext_50->emitters_0[o_9 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_50->emitters_0[o_9 + 13U] * d2_0 / (max(kernelContext_50->emitters_0[o_9 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1635
    bool _S558;

    if((*cosi_1) > 0.0f)
    {

#line 1637
        _S558 = cosl_0 > 9.9999997473787516e-06f;

#line 1637
    }
    else
    {

#line 1637
        _S558 = false;

#line 1637
    }

#line 1637
    if(_S558)
    {

#line 1637
        _S558 = sp_0 > 0.0f;

#line 1637
    }
    else
    {

#line 1637
        _S558 = false;

#line 1637
    }

#line 1637
    if(_S558)
    {

#line 1637
        _S558 = d2_0 > 9.999999960041972e-13f;

#line 1637
    }
    else
    {

#line 1637
        _S558 = false;

#line 1637
    }

#line 1637
    if(_S558)
    {

#line 1637
        _S558 = ((as_type<uint>((kernelContext_50->emitters_0[o_9 + 14U]))) & recv_0) != 0U;

#line 1637
    }
    else
    {

#line 1637
        _S558 = false;

#line 1637
    }

#line 1637
    return _S558;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1641
    float _S559 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S560 = plsa_1 * plsa_1;

#line 1644
    return _S560 / max(_S560 + _S559 * _S559, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_2;
    float3 x_14;
    float W_0;
    bool occ_0;
};


#line 1661
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_36, float3 n_17, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_51)
{

#line 1661
    uint selE_0;

#line 1661
    float q_8;

#line 1661
    float phat_1;

#line 1661
    float selPhat_0;

#line 1661
    float3 selX_0;

#line 1661
    bool hasHistory_1;

    uint w_13 = kernelContext_51->params_0[int(0)];
    uint cur_0 = kernelContext_51->params_0[int(6)] & 1U;
    uint _S561 = kernelContext_51->params_0[int(23)];
    float _S562 = float(max(kernelContext_51->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_51->params_0[int(37)], 1U));



    float3 _S563 = float3(0.0f) ;

#line 1671
    uint selE_1 = 0U;

#line 1671
    float selPhat_1 = 0.0f;

#line 1671
    float3 selX_1 = _S563;

#line 1671
    uint k_4 = 0U;

#line 1671
    float mTotal_2 = 0.0f;

#line 1671
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1673
        if(k_4 < (max(kernelContext_51->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1673
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_51->emitCdf_0, 0U, _S561, ue_0);
        uint o_10 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_15 = float3(kernelContext_51->emitters_0[o_10], kernelContext_51->emitters_0[o_10 + 1U], kernelContext_51->emitters_0[o_10 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_51->emitters_0[o_10 + 3U], kernelContext_51->emitters_0[o_10 + 4U], kernelContext_51->emitters_0[o_10 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_51->emitters_0[o_10 + 6U], kernelContext_51->emitters_0[o_10 + 7U], kernelContext_51->emitters_0[o_10 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_51->emitters_0[o_10 + 12U];
        if(area_0 > 0.0f)
        {

#line 1686
            q_8 = kernelContext_51->emitters_0[o_10 + 13U] / area_0;

#line 1686
        }
        else
        {

#line 1686
            q_8 = 0.0f;

#line 1686
        }
        thread float3 wi_5;

#line 1687
        thread float3 g_3;
        thread float dist_2;

#line 1688
        thread float cosi_2;

#line 1688
        thread float plsa_2;

        if(q_8 > 0.0f)
        {

#line 1690
            bool _S564 = restirLight_0(lo_0, recv_1, x_15, p_36, n_17, &wi_5, &dist_2, &cosi_2, &g_3, &plsa_2, kernelContext_51);

#line 1690
            hasHistory_1 = _S564;

#line 1690
        }
        else
        {

#line 1690
            hasHistory_1 = false;

#line 1690
        }

#line 1690
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_5, T_1), dot(wi_5, B_1), cosi_2);

#line 1692
            float3 _S565 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_51);
            float _S566 = lum_0(_S565 * g_3);

#line 1693
            float _S567 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1693
            phat_1 = _S566 * _S567;

#line 1690
        }
        else
        {

#line 1690
            phat_1 = 0.0f;

#line 1690
        }

#line 1695
        float wgt_1 = phat_1 / max(q_8, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S568 = Rng_next_0(rng_5);

#line 1700
            if((_S568 * wsum_3) < wgt_1)
            {

#line 1700
                selE_0 = lo_0 + 1U;

#line 1700
                selPhat_0 = phat_1;

#line 1700
                selX_0 = x_15;

#line 1700
            }
            else
            {

#line 1700
                selE_0 = selE_1;

#line 1700
                selPhat_0 = selPhat_1;

#line 1700
                selX_0 = selX_1;

#line 1700
            }

#line 1700
            selE_1 = selE_0;

#line 1700
            selPhat_1 = selPhat_0;

#line 1700
            selX_1 = selX_0;

#line 1700
            wsum_2 = wsum_3;

#line 1697
        }

#line 1673
        k_4 = k_4 + 1U;

#line 1673
        mTotal_2 = mTotal_3;

#line 1673
    }

#line 1709
    if(kernelContext_51->params_0[int(6)] > 0U)
    {

#line 1709
        hasHistory_1 = true;

#line 1709
    }
    else
    {

#line 1709
        hasHistory_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1709
    }

#line 1709
    uint k_5;

#line 1709
    bool crossFrame_1;

#line 1709
    bool _S569;

#line 1709
    bool _S570;

#line 1709
    bool _S571;

#line 1709
    int ny_5;

#line 1709
    int nx_7;
    if(hasHistory_1)
    {
        if(kernelContext_51->params_0[int(6)] == 0U)
        {

#line 1712
            crossFrame_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1712
        }
        else
        {

#line 1712
            crossFrame_1 = false;

#line 1712
        }
        uint _S572 = pixel_9 % w_13;

#line 1713
        int nx_8 = int(_S572);
        uint _S573 = pixel_9 / w_13;

#line 1714
        int ny_6 = int(_S573);



        if(crossFrame_1)
        {

#line 1718
            k_4 = 0U;

#line 1718
        }
        else
        {

#line 1718
            k_4 = kernelContext_51->params_0[int(85)];

#line 1718
        }
        int _S574 = int(kernelContext_51->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_51->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_51->params_0[int(43)] * 1759714724U)));

#line 1723
        k_5 = 0U;
        for(;;)
        {

#line 1724
            if(k_5 < (1U + k_4))
            {
            }
            else
            {

#line 1724
                break;
            }


            if(k_5 > 0U)
            {
                thread int dx_3;

#line 1730
                thread int dy_3;
                bool _S575 = sampleDiskOffset_0(_S574, &nrng_1, &dx_3, &dy_3);

#line 1731
                if(!_S575)
                {

#line 1732
                    k_5 = k_5 + 1U;

#line 1724
                    continue;
                }

#line 1733
                int nx_9 = nx_8 + dx_3;
                int ny_7 = ny_6 + dy_3;
                if(nx_9 < int(0))
                {

#line 1735
                    _S569 = true;

#line 1735
                }
                else
                {

#line 1735
                    _S569 = ny_7 < int(0);

#line 1735
                }

#line 1735
                if(_S569)
                {

#line 1735
                    _S570 = true;

#line 1735
                }
                else
                {

#line 1735
                    _S570 = nx_9 >= int(w_13);

#line 1735
                }

#line 1735
                if(_S570)
                {

#line 1735
                    _S571 = true;

#line 1735
                }
                else
                {

#line 1735
                    _S571 = ny_7 >= int(kernelContext_51->params_0[int(1)]);

#line 1735
                }

#line 1735
                if(_S571)
                {

#line 1736
                    k_5 = k_5 + 1U;

#line 1724
                    continue;
                }

#line 1724
                ny_5 = ny_7;

#line 1724
                nx_7 = nx_9;



            }
            else
            {

#line 1728
                ny_5 = ny_6;

#line 1728
                nx_7 = nx_8;

#line 1728
            }

#line 1738
            uint ro_3 = restirBase_0(uint(ny_5) * w_13 + uint(nx_7), cur_0 ^ 1U);

#line 1738
            float _S576 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1739
                _S569 = k_5 == 0U;

#line 1739
            }
            else
            {

#line 1739
                _S569 = false;

#line 1739
            }

#line 1739
            bool _S577 = restirCompatible_0(ro_3, p_36, n_17, pHitT_3, _S576, objMat_3, _S569, kernelContext_51);

#line 1739
            if(!_S577)
            {

#line 1740
                k_5 = k_5 + 1U;

#line 1724
                continue;
            }

#line 1741
            float _S578 = min(*(kernelContext_51->restir_0+(ro_3 + 5U)), _S562);
            if(_S578 <= 0.0f)
            {

#line 1743
                k_5 = k_5 + 1U;

#line 1724
                continue;
            }

#line 1744
            uint ei_0 = (as_type<uint>((*(kernelContext_51->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S578;
            if(ei_0 == 0U)
            {

#line 1746
                mTotal_2 = mTotal_4;
                k_5 = k_5 + 1U;

#line 1724
                continue;
            }

#line 1748
            float3 xc_0 = float3(*(kernelContext_51->restir_0+(ro_3 + 1U)), *(kernelContext_51->restir_0+(ro_3 + 2U)), *(kernelContext_51->restir_0+(ro_3 + 3U)));
            thread float3 wi_6;

#line 1749
            thread float3 g_4;
            thread float dist_3;

#line 1750
            thread float cosi_3;

#line 1750
            thread float plsa_3;

#line 1750
            bool _S579 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_36, n_17, &wi_6, &dist_3, &cosi_3, &g_4, &plsa_3, kernelContext_51);

            if(_S579)
            {
                float3 wiL_6 = float3(dot(wi_6, T_1), dot(wi_6, B_1), cosi_3);

#line 1754
                float3 _S580 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_51);
                float _S581 = lum_0(_S580 * g_4);

#line 1755
                float _S582 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1755
                q_8 = _S581 * _S582;

#line 1752
            }
            else
            {

#line 1752
                q_8 = 0.0f;

#line 1752
            }

#line 1757
            float wgt_2 = q_8 * *(kernelContext_51->restir_0+(ro_3 + 4U)) * _S578;
            if(wgt_2 > 0.0f)
            {

#line 1758
                _S570 = isfinite(wgt_2);

#line 1758
            }
            else
            {

#line 1758
                _S570 = false;

#line 1758
            }

#line 1758
            if(_S570)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S583 = Rng_next_0(rng_5);

#line 1761
                if((_S583 * wsum_4) < wgt_2)
                {

#line 1761
                    selE_0 = ei_0;

#line 1761
                    phat_1 = q_8;

#line 1761
                    selX_0 = xc_0;

#line 1761
                }
                else
                {

#line 1761
                    selE_0 = selE_1;

#line 1761
                    phat_1 = selPhat_1;

#line 1761
                    selX_0 = selX_1;

#line 1761
                }

#line 1761
                selPhat_0 = wsum_4;

#line 1758
            }
            else
            {

#line 1758
                selE_0 = selE_1;

#line 1758
                phat_1 = selPhat_1;

#line 1758
                selX_0 = selX_1;

#line 1758
                selPhat_0 = wsum_2;

#line 1758
            }

#line 1758
            selE_1 = selE_0;

#line 1758
            selPhat_1 = phat_1;

#line 1758
            selX_1 = selX_0;

#line 1758
            mTotal_2 = mTotal_4;

#line 1758
            wsum_2 = selPhat_0;

#line 1724
            k_5 = k_5 + 1U;

#line 1724
        }

#line 1710
    }

#line 1770
    thread RestirPick_0 r_10;
    if(selE_1 != 0U)
    {

#line 1771
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1771
    }
    else
    {

#line 1771
        crossFrame_1 = false;

#line 1771
    }

#line 1771
    (&r_10)->valid_0 = crossFrame_1;
    (&r_10)->e_2 = selE_1;
    (&r_10)->x_14 = selX_1;
    (&r_10)->W_0 = 0.0f;
    (&r_10)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S584 = selE_1 - 1U;

#line 1778
        thread float3 wi_7;

#line 1778
        thread float3 g_5;
        thread float dist_4;

#line 1779
        thread float cosi_4;

#line 1779
        thread float plsa_4;

#line 1779
        bool _S585 = restirLight_0(_S584, recv_1, selX_1, p_36, n_17, &wi_7, &dist_4, &cosi_4, &g_5, &plsa_4, kernelContext_51);

#line 1779
        bool _S586 = occluded_0(p_36, wi_7, dist_4 * 0.99900001287460327f, kernelContext_51);

        (&r_10)->occ_0 = _S586;
        if(!_S586)
        {

#line 1788
            if(hasHistory_1)
            {
                if(kernelContext_51->params_0[int(6)] == 0U)
                {

#line 1790
                    crossFrame_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1790
                }
                else
                {

#line 1790
                    crossFrame_1 = false;

#line 1790
                }
                uint _S587 = pixel_9 % w_13;

#line 1791
                int nx_10 = int(_S587);
                uint _S588 = pixel_9 / w_13;

#line 1792
                int ny_8 = int(_S588);
                if(crossFrame_1)
                {

#line 1793
                    k_4 = 0U;

#line 1793
                }
                else
                {

#line 1793
                    k_4 = kernelContext_51->params_0[int(85)];

#line 1793
                }
                int _S589 = int(kernelContext_51->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_51->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_51->params_0[int(43)] * 1759714724U)));

#line 1796
                k_5 = 0U;

#line 1796
                q_8 = mInit_0;
                for(;;)
                {

#line 1797
                    if(k_5 < (1U + k_4))
                    {
                    }
                    else
                    {

#line 1797
                        break;
                    }


                    if(k_5 > 0U)
                    {
                        thread int dx_4;

#line 1803
                        thread int dy_4;
                        bool _S590 = sampleDiskOffset_0(_S589, &nrng_2, &dx_4, &dy_4);

#line 1804
                        if(!_S590)
                        {

#line 1805
                            k_5 = k_5 + 1U;

#line 1797
                            continue;
                        }

#line 1806
                        int nx_11 = nx_10 + dx_4;
                        int ny_9 = ny_8 + dy_4;
                        if(nx_11 < int(0))
                        {

#line 1808
                            hasHistory_1 = true;

#line 1808
                        }
                        else
                        {

#line 1808
                            hasHistory_1 = ny_9 < int(0);

#line 1808
                        }

#line 1808
                        if(hasHistory_1)
                        {

#line 1808
                            _S569 = true;

#line 1808
                        }
                        else
                        {

#line 1808
                            _S569 = nx_11 >= int(w_13);

#line 1808
                        }

#line 1808
                        if(_S569)
                        {

#line 1808
                            _S570 = true;

#line 1808
                        }
                        else
                        {

#line 1808
                            _S570 = ny_9 >= int(kernelContext_51->params_0[int(1)]);

#line 1808
                        }

#line 1808
                        if(_S570)
                        {

#line 1809
                            k_5 = k_5 + 1U;

#line 1797
                            continue;
                        }

#line 1797
                        ny_5 = ny_9;

#line 1797
                        nx_7 = nx_11;



                    }
                    else
                    {

#line 1801
                        ny_5 = ny_8;

#line 1801
                        nx_7 = nx_10;

#line 1801
                    }

#line 1811
                    uint ro_4 = restirBase_0(uint(ny_5) * w_13 + uint(nx_7), cur_0 ^ 1U);

#line 1811
                    float _S591 = surf_2->alpha_5;
                    if(crossFrame_1)
                    {

#line 1812
                        hasHistory_1 = k_5 == 0U;

#line 1812
                    }
                    else
                    {

#line 1812
                        hasHistory_1 = false;

#line 1812
                    }

#line 1812
                    bool _S592 = restirCompatible_0(ro_4, p_36, n_17, pHitT_3, _S591, objMat_3, hasHistory_1, kernelContext_51);

#line 1812
                    if(!_S592)
                    {

#line 1813
                        k_5 = k_5 + 1U;

#line 1797
                        continue;
                    }

#line 1814
                    float _S593 = min(*(kernelContext_51->restir_0+(ro_4 + 5U)), _S562);
                    if(_S593 <= 0.0f)
                    {

#line 1816
                        k_5 = k_5 + 1U;

#line 1797
                        continue;
                    }

#line 1817
                    if(crossFrame_1)
                    {

#line 1817
                        _S569 = k_5 == 0U;

#line 1817
                    }
                    else
                    {

#line 1817
                        _S569 = false;

#line 1817
                    }

#line 1817
                    if(_S569)
                    {

#line 1817
                        selX_0 = p_36;

#line 1817
                    }
                    else
                    {

#line 1817
                        selX_0 = float3(*(kernelContext_51->restir_0+(ro_4 + 8U)), *(kernelContext_51->restir_0+(ro_4 + 9U)), *(kernelContext_51->restir_0+(ro_4 + 10U)));

#line 1817
                    }
                    if(crossFrame_1)
                    {

#line 1818
                        _S570 = k_5 == 0U;

#line 1818
                    }
                    else
                    {

#line 1818
                        _S570 = false;

#line 1818
                    }

#line 1818
                    float3 qn_0;

#line 1818
                    if(_S570)
                    {

#line 1818
                        qn_0 = n_17;

#line 1818
                    }
                    else
                    {

#line 1818
                        qn_0 = float3(*(kernelContext_51->restir_0+(ro_4 + 11U)), *(kernelContext_51->restir_0+(ro_4 + 12U)), *(kernelContext_51->restir_0+(ro_4 + 13U)));

#line 1818
                    }
                    if((length(selX_0 - p_36)) < 9.9999997473787516e-05f)
                    {

#line 1819
                        q_8 = q_8 + _S593;


                        k_5 = k_5 + 1U;

#line 1797
                        continue;
                    }

#line 1824
                    thread float3 qwi_0;

#line 1824
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1825
                    thread float qcosi_0;

#line 1825
                    thread float qplsa_0;

#line 1825
                    bool _S594 = restirLight_0(_S584, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_51);

                    if(_S594)
                    {

#line 1827
                        bool _S595 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_51);

#line 1827
                        _S571 = !_S595;

#line 1827
                    }
                    else
                    {

#line 1827
                        _S571 = false;

#line 1827
                    }

#line 1826
                    if(_S571)
                    {

#line 1826
                        phat_1 = q_8 + _S593;

#line 1826
                    }
                    else
                    {

#line 1826
                        phat_1 = q_8;

#line 1826
                    }

#line 1826
                    q_8 = phat_1;

#line 1797
                    k_5 = k_5 + 1U;

#line 1797
                }

#line 1788
            }
            else
            {

#line 1788
                q_8 = mInit_0;

#line 1788
            }

#line 1833
            float wOut_0 = wsum_2 / max(q_8 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1834
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1834
            }
            else
            {

#line 1834
                hasHistory_1 = false;

#line 1834
            }

#line 1834
            if(hasHistory_1)
            {

#line 1834
                selPhat_1 = wOut_0;

#line 1834
            }
            else
            {

#line 1834
                selPhat_1 = 0.0f;

#line 1834
            }

#line 1834
            (&r_10)->W_0 = selPhat_1;

#line 1782
        }

#line 1776
    }

#line 1837
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_51->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_51->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_51->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_51->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S596 = kernelContext_51->restir_0+(co_2 + 4U);

#line 1842
    if((&r_10)->occ_0)
    {

#line 1842
        selPhat_1 = 0.0f;

#line 1842
    }
    else
    {

#line 1842
        selPhat_1 = (&r_10)->W_0;

#line 1842
    }

#line 1842
    *_S596 = selPhat_1;
    *(kernelContext_51->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_10;
}


#line 159
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_52)
{

#line 159
    float _S597 = pf_0(45U, kernelContext_52);

#line 159
    float _S598 = pf_0(46U, kernelContext_52);

#line 159
    float _S599 = pf_0(47U, kernelContext_52);

#line 159
    float _S600 = pf_0(48U, kernelContext_52);

#line 159
    return float4(_S597, _S598, _S599, _S600);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_37, KernelContext_0 thread* kernelContext_53)
{

#line 53
    float4 _S601 = nrcBounds_0(kernelContext_53);

#line 53
    return saturate((p_37 - _S601.xyz) * float3(_S601.w) );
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
void nrcCorner_0(float3 u_11, uint level_1, uint k_6, uint thread* slot_1, float thread* w_14)
{

    float3 s_21 = u_11 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_8 = floor(s_21);
    float3 t_9 = s_21 - f_8;
    uint _S602 = k_6 & 1U;

#line 47
    uint _S603 = (k_6 >> 1U) & 1U;

#line 47
    uint _S604 = (k_6 >> 2U) & 1U;
    uint3 c_14 = uint3(f_8) + uint3(_S602, _S603, _S604);

#line 48
    float _S605;
    if(_S602 != 0U)
    {

#line 49
        _S605 = t_9.x;

#line 49
    }
    else
    {

#line 49
        _S605 = 1.0f - t_9.x;

#line 49
    }

#line 49
    float _S606;

#line 49
    if(_S603 != 0U)
    {

#line 49
        _S606 = t_9.y;

#line 49
    }
    else
    {

#line 49
        _S606 = 1.0f - t_9.y;

#line 49
    }

#line 49
    float _S607 = _S605 * _S606;

#line 49
    if(_S604 != 0U)
    {

#line 49
        _S605 = t_9.z;

#line 49
    }
    else
    {

#line 49
        _S605 = 1.0f - t_9.z;

#line 49
    }

#line 49
    *w_14 = _S607 * _S605;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_14, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_16)
{

#line 55
    float _S608;

#line 55
    if(x_16 > 20.0f)
    {

#line 55
        _S608 = x_16;

#line 55
    }
    else
    {

#line 55
        _S608 = log(1.0f + exp(x_16));

#line 55
    }

#line 55
    return _S608;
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
NrcAct_0 nrcForward_0(float3 p_38, float3 n_18, KernelContext_0 thread* kernelContext_54)
{

#line 57
    uint k_7;

#line 57
    float f0_1;

    thread NrcAct_0 a_12;

#line 59
    float3 _S609 = nrcUnit_0(p_38, kernelContext_54);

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
        k_7 = 0U;

#line 61
        f0_1 = 0.0f;

#line 61
        float f1_0 = 0.0f;


        for(;;)
        {

#line 64
            if(k_7 < 8U)
            {
            }
            else
            {

#line 64
                break;
            }
            thread uint slot_2;
            thread float w_15;
            nrcCorner_0(_S609, l_4, k_7, &slot_2, &w_15);
            float f0_2 = f0_1 + w_15 * *(kernelContext_54->restir_0+slot_2);
            float f1_1 = f1_0 + w_15 * *(kernelContext_54->restir_0+(slot_2 + 1U));

#line 64
            k_7 = k_7 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S610 = 2U * l_4;

#line 72
        (&a_12)->x_17[_S610] = f0_1;
        (&a_12)->x_17[_S610 + 1U] = f1_0;

#line 61
        l_4 = l_4 + 1U;

#line 61
    }

#line 61
    k_7 = 0U;

#line 75
    for(;;)
    {

#line 75
        if(k_7 < 3U)
        {
        }
        else
        {

#line 75
            break;
        }

#line 76
        (&a_12)->x_17[16U + k_7] = n_18[k_7];

#line 75
        k_7 = k_7 + 1U;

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
        float device* _S611 = kernelContext_54->restir_0+(524896U + j_5);

#line 79
        k_7 = 0U;

#line 79
        f0_1 = *_S611;
        for(;;)
        {

#line 80
            if(k_7 < 19U)
            {
            }
            else
            {

#line 80
                break;
            }

#line 81
            float s_22 = f0_1 + *(kernelContext_54->restir_0+(524288U + j_5 * 19U + k_7)) * (&a_12)->x_17[k_7];

#line 80
            k_7 = k_7 + 1U;

#line 80
            f0_1 = s_22;

#line 80
        }

        (&a_12)->a1_1[j_5] = max(f0_1, 0.0f);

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
        float device* _S612 = kernelContext_54->restir_0+(525952U + j_5);

#line 86
        k_7 = 0U;

#line 86
        f0_1 = *_S612;
        for(;;)
        {

#line 87
            if(k_7 < 32U)
            {
            }
            else
            {

#line 87
                break;
            }

#line 88
            float s_23 = f0_1 + *(kernelContext_54->restir_0+(524928U + j_5 * 32U + k_7)) * (&a_12)->a1_1[k_7];

#line 87
            k_7 = k_7 + 1U;

#line 87
            f0_1 = s_23;

#line 87
        }

        (&a_12)->a2_1[j_5] = max(f0_1, 0.0f);

#line 84
        j_5 = j_5 + 1U;

#line 84
    }

#line 84
    uint o_11 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_11 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S613 = kernelContext_54->restir_0+(526080U + o_11);

#line 93
        k_7 = 0U;

#line 93
        f0_1 = *_S613;
        for(;;)
        {

#line 94
            if(k_7 < 32U)
            {
            }
            else
            {

#line 94
                break;
            }

#line 95
            float s_24 = f0_1 + *(kernelContext_54->restir_0+(525984U + o_11 * 32U + k_7)) * (&a_12)->a2_1[k_7];

#line 94
            k_7 = k_7 + 1U;

#line 94
            f0_1 = s_24;

#line 94
        }

        (&a_12)->pre3_0[o_11] = f0_1;
        (&a_12)->y_6[o_11] = nrcSoftplus_0(f0_1);

#line 91
        o_11 = o_11 + 1U;

#line 91
    }

#line 99
    return a_12;
}

float3 nrcQuery_0(float3 p_39, float3 n_19, KernelContext_0 thread* kernelContext_55)
{

#line 102
    NrcAct_0 _S614 = nrcForward_0(p_39, n_19, kernelContext_55);

#line 102
    return _S614.y_6;
}


#line 297 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_5, float u2_5)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S615 = vh_1.x;

#line 300
    float _S616 = vh_1.y;

#line 300
    float lensq_0 = _S615 * _S615 + _S616 * _S616;

#line 300
    float3 t1_3;
    if(lensq_0 > 0.0f)
    {

#line 301
        t1_3 = float3(- _S616, _S615, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 301
    }
    else
    {

#line 301
        t1_3 = float3(1.0f, 0.0f, 0.0f);

#line 301
    }

    float r_11 = sqrt(u1_5);
    float phi_8 = 6.2831854820251465f * u2_5;
    float a_13 = r_11 * cos(phi_8);

    float s_25 = 0.5f * (1.0f + vh_1.z);
    float _S617 = 1.0f - a_13 * a_13;

#line 308
    float b_8 = (1.0f - s_25) * sqrt(_S617) + s_25 * (r_11 * sin(phi_8));
    float3 nh_0 = float3(a_13)  * t1_3 + float3(b_8)  * cross(vh_1, t1_3) + float3(sqrt(max(0.0f, _S617 - b_8 * b_8)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_6, float u2_6)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_6, u2_6);
}


#line 12 "shaders/include/guiding.slang"
float3 guideEqualAreaSquareToSphere_0(float2 uv_3)
{
    float u_12 = 2.0f * uv_3.x - 1.0f;
    float v_21 = 2.0f * uv_3.y - 1.0f;
    float up_1 = abs(u_12);
    float vp_0 = abs(v_21);
    float signedDist_0 = 1.0f - (up_1 + vp_0);

    float r_12 = 1.0f - abs(signedDist_0);

#line 20
    float phi_9;
    if(r_12 == 0.0f)
    {

#line 21
        phi_9 = 1.0f;

#line 21
    }
    else
    {

#line 21
        phi_9 = ((vp_0 - up_1) / r_12 + 1.0f) * 0.78539818525314331f;

#line 21
    }

#line 21
    float _S618;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S618 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S618 = 1.0f;

#line 22
    }

#line 22
    float _S619 = r_12 * r_12;

#line 22
    float z_2 = _S618 * (1.0f - _S619);
    float rad_2 = r_12 * sqrt(max(2.0f - _S619, 0.0f));
    if(u_12 < 0.0f)
    {

#line 24
        _S618 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S618 = 1.0f;

#line 24
    }

#line 24
    float x_18 = _S618 * abs(cos(phi_9)) * rad_2;
    if(v_21 < 0.0f)
    {

#line 25
        _S618 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S618 = 1.0f;

#line 25
    }
    return normalize(float3(x_18, _S618 * abs(sin(phi_9)) * rad_2, z_2));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_7, float u2_7, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S620;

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
        float _S621 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S621)
        {

#line 131
            _S620 = true;

#line 131
        }
        else
        {

#line 131
            _S620 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S620)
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
        accY_0 = _S621;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_7 * rowW_0;



    uint _S622 = cellBase_3 + ry_0 * 8U;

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
        float bw_0 = (as_type<float>((*(grid_3+(_S622 + x_19)))));
        float _S623 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S623)
        {

#line 149
            _S620 = true;

#line 149
        }
        else
        {

#line 149
            _S620 = x_19 == 7U;

#line 149
        }

#line 149
        if(_S620)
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
        accX_0 = _S623;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1164 "shaders/include/pt_core.slang"
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_10;
    float2 bary_3;
    bool hasBary_0;
};


#line 1102
struct ShadowRay_0
{
    bool valid_1;
    float3 org_6;
    float tmax_2;
    float3 dir_8;
    float3 contrib_2;
};


#line 1975
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_7, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, uint device* sceneExt_9, KernelContext_0 thread* kernelContext_56)
{

#line 1975
    bool _S624;

#line 1975
    uint k_8;

#line 1983
    shadowOut_0->valid_1 = false;
    float3 _S625 = float3(0.0f) ;

#line 1984
    shadowOut_0->org_6 = _S625;
    shadowOut_0->tmax_2 = 0.0f;
    shadowOut_0->dir_8 = _S625;
    shadowOut_0->contrib_2 = _S625;

#line 1987
    float _S626 = pf_0(20U, kernelContext_56);

#line 1987
    float _S627 = pf_0(21U, kernelContext_56);

#line 1987
    float _S628 = pf_0(22U, kernelContext_56);
    float3 _S629 = float3(_S626, _S627, _S628);

#line 1988
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1989
        alive_0 = kernelContext_56->params_0[int(28)] != 0U;

#line 1989
    }
    else
    {

#line 1989
        alive_0 = false;

#line 1989
    }
    uint _S630 = kernelContext_56->params_0[int(5)];
    uint emitterCount_1 = kernelContext_56->params_0[int(23)];
    bool hasEnv_0 = kernelContext_56->params_0[int(24)] > 0U;

#line 1992
    float envPickP_0;

    if(hasEnv_0)
    {

#line 1994
        if(emitterCount_1 > 0U)
        {

#line 1994
            envPickP_0 = 0.5f;

#line 1994
        }
        else
        {

#line 1994
            envPickP_0 = 1.0f;

#line 1994
        }

#line 1994
    }
    else
    {

#line 1994
        envPickP_0 = 0.0f;

#line 1994
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1996
    float3 org_7 = st_2->org_0;

#line 1996
    float3 dir_9 = st_2->dir_0;

#line 1996
    uint cls_5 = st_2->cls_0;

#line 1996
    float lambda_1 = st_2->lambda_0;

#line 1996
    uint once_0 = 0U;

#line 1996
    float3 thr_1 = st_2->thr_0;

#line 2003
    for(;;)
    {

#line 2003
        if(once_0 < 1U)
        {
        }
        else
        {

#line 2003
            alive_0 = true;

#line 2003
            break;
        }

        if(volumesCompiled_0)
        {

#line 2006
            _S624 = kernelContext_56->params_0[int(116)] > 0U;

#line 2006
        }
        else
        {

#line 2006
            _S624 = false;

#line 2006
        }

#line 2006
        float b1_2;

#line 2006
        float b2_2;

#line 2006
        float aniso_0;

#line 2006
        float anisoRot_0;

#line 2006
        float texCoatMul_0;

#line 2006
        float texCoatRoughMul_0;

#line 2006
        float texSheenRoughMul_0;

#line 2006
        float texTransMul_0;

#line 2006
        float3 envCol_0;

#line 2006
        float3 ns_2;

#line 2006
        if(_S624)
        {
            uint volCount_2 = kernelContext_56->params_0[int(116)];
            uint volBase_3 = kernelContext_56->params_0[int(117)];
            if(hq_0->hit_0)
            {

#line 2010
                b1_2 = hq_0->t_10;

#line 2010
            }
            else
            {

#line 2010
                b1_2 = 1.00000001504746622e+30f;

#line 2010
            }
            VolumeScatter_0 vol_0 = volumeSampleAll_0(sceneExt_9, volCount_2, volBase_3, org_7, dir_9, b1_2, &(&rng_6)->state_1);

#line 2011
            float3 _S631 = float3(0.0f) ;
            if(any((vol_0.emitted_1) > _S631))
            {

#line 2012
                float3 _S632 = clampIndirect_0(depth_7, thr_1 * vol_0.emitted_1, kernelContext_56);

#line 2012
                Parts_add_0(&st_2->parts_0, depth_7, cls_5, _S632, kernelContext_56);



                if(alive_0)
                {

#line 2016
                    addLightGroup_0(pixel_10, 0U, _S632, kernelContext_56);

#line 2016
                }

#line 2012
            }

#line 2019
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

#line 2030
                    float _S633 = lightTreeImportance_0(treeBase_3, 0U, pVol_0, nDummy_0, true, kernelContext_56);

#line 2030
                    envPickP_0 = _S633;

#line 2030
                }
                else
                {

#line 2030
                    envPickP_0 = 0.0f;

#line 2030
                }

                if(distantCount_0 > 0U)
                {

#line 2032
                    k_8 = 0U;

#line 2032
                    b2_2 = 0.0f;

                    for(;;)
                    {

#line 2034
                        if(k_8 < _S630)
                        {
                        }
                        else
                        {

#line 2034
                            break;
                        }
                        uint o_12 = k_8 * 20U;
                        if(kernelContext_56->lights_0[o_12] != 1U)
                        {

#line 2038
                            k_8 = k_8 + 1U;

#line 2034
                            continue;
                        }

#line 2034
                        b2_2 = b2_2 + lum_0(float3((as_type<float>((kernelContext_56->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_12 + 4U])))) );

#line 2034
                        k_8 = k_8 + 1U;

#line 2034
                    }

#line 2032
                }
                else
                {

#line 2032
                    b2_2 = 0.0f;

#line 2032
                }

#line 2043
                if(hasEnv_0)
                {

#line 2043
                    float _S634 = pf_0(112U, kernelContext_56);

#line 2043
                    aniso_0 = max(_S634, 9.9999997473787516e-05f);

#line 2043
                }
                else
                {

#line 2043
                    aniso_0 = 0.0f;

#line 2043
                }
                float wSum_0 = envPickP_0 + b2_2 + aniso_0;



                bool _S635 = wSum_0 > 0.0f;

#line 2048
                if(_S635)
                {
                    float pTree_0 = envPickP_0 / wSum_0;
                    float pDistant_0 = b2_2 / wSum_0;
                    float pEnvCat_0 = aniso_0 / wSum_0;
                    bool _S636 = envPickP_0 > 0.0f;

#line 2053
                    if(_S636)
                    {

#line 2053
                        once_0 = 1U;

#line 2053
                    }
                    else
                    {

#line 2053
                        once_0 = 0U;

#line 2053
                    }

#line 2053
                    bool _S637 = b2_2 > 0.0f;

#line 2053
                    if(_S637)
                    {

#line 2053
                        k_8 = 1U;

#line 2053
                    }
                    else
                    {

#line 2053
                        k_8 = 0U;

#line 2053
                    }

#line 2053
                    uint _S638 = once_0 + k_8;

#line 2053
                    bool _S639 = aniso_0 > 0.0f;

#line 2053
                    if(_S639)
                    {

#line 2053
                        once_0 = 1U;

#line 2053
                    }
                    else
                    {

#line 2053
                        once_0 = 0U;

#line 2053
                    }

#line 2053
                    uint nActive_0 = _S638 + once_0;
                    if(nActive_0 > 1U)
                    {

                        float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                        if(_S636)
                        {

#line 2058
                            envPickP_0 = 0.15000000596046448f + freeMass_0 * pTree_0;

#line 2058
                        }
                        else
                        {

#line 2058
                            envPickP_0 = 0.0f;

#line 2058
                        }
                        if(_S637)
                        {

#line 2059
                            b1_2 = 0.15000000596046448f + freeMass_0 * pDistant_0;

#line 2059
                        }
                        else
                        {

#line 2059
                            b1_2 = 0.0f;

#line 2059
                        }
                        if(_S639)
                        {

#line 2060
                            aniso_0 = 0.15000000596046448f + freeMass_0 * pEnvCat_0;

#line 2060
                        }
                        else
                        {

#line 2060
                            aniso_0 = 0.0f;

#line 2060
                        }

#line 2060
                        anisoRot_0 = envPickP_0;

#line 2060
                        texCoatMul_0 = aniso_0;

#line 2060
                        texCoatRoughMul_0 = b1_2;

#line 2054
                    }
                    else
                    {

#line 2054
                        anisoRot_0 = pTree_0;

#line 2054
                        texCoatMul_0 = pEnvCat_0;

#line 2054
                        texCoatRoughMul_0 = pDistant_0;

#line 2054
                    }

#line 2048
                }
                else
                {

#line 2048
                    anisoRot_0 = 0.0f;

#line 2048
                    texCoatMul_0 = 0.0f;

#line 2048
                    texCoatRoughMul_0 = 0.0f;

#line 2048
                }

#line 2063
                st_2->prevN_0 = packOct16_0(nDummy_0);
                st_2->prevPTree_0 = anisoRot_0;
                st_2->prevPEnv_0 = texCoatMul_0;
                st_2->prevTransmissive_0 = true;

                if(_S635)
                {
                    float chooseCat_0 = Rng_next_0(&rng_6);

#line 2076
                    if(chooseCat_0 < anisoRot_0)
                    {
                        thread uint taggedId_1 = 0U;
                        thread float leafPdf_0 = 0.0f;
                        float _S640 = Rng_next_0(&rng_6);

#line 2080
                        bool _S641 = lightTreeSample_0(treeBase_3, pVol_0, nDummy_0, true, _S640, &taggedId_1, &leafPdf_0, kernelContext_56);

#line 2080
                        if(_S641)
                        {

#line 2080
                            alive_0 = leafPdf_0 > 0.0f;

#line 2080
                        }
                        else
                        {

#line 2080
                            alive_0 = false;

#line 2080
                        }

#line 2080
                        if(alive_0)
                        {
                            float selPdf_0 = anisoRot_0 * leafPdf_0;
                            if((taggedId_1 & 2147483648U) != 0U)
                            {

                                uint o_13 = (taggedId_1 & 2147483647U) * 20U;
                                float3 col_0 = float3((as_type<float>((kernelContext_56->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_13 + 4U])))) ;

                                float3 toL_1 = float3((as_type<float>((kernelContext_56->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 7U])))) - pVol_0;
                                float _S642 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_5 = sqrt(_S642);
                                float3 wi_8 = toL_1 / float3(dist_5) ;

                                if(kernelContext_56->lights_0[o_13] == 2U)
                                {

                                    float ang_0 = saturate(dot(- wi_8, float3((as_type<float>((kernelContext_56->lights_0[o_13 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 10U]))))) * (as_type<float>((kernelContext_56->lights_0[o_13 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_13 + 12U]))));

#line 2097
                                    texSheenRoughMul_0 = ang_0 * ang_0;

#line 2094
                                }
                                else
                                {

#line 2094
                                    texSheenRoughMul_0 = 1.0f;

#line 2094
                                }

#line 2094
                                float _S643 = iesFactor_0(kernelContext_56->lights_0[o_13 + 15U], - wi_8, kernelContext_56);

#line 2100
                                float atten_0 = texSheenRoughMul_0 * _S643;
                                bool _S644 = atten_0 > 0.0f;

#line 2101
                                if(_S644)
                                {


                                    float _S645 = dist_5 * 0.99900001287460327f;

#line 2105
                                    envCol_0 = thr_2 * col_0 * float3((atten_0 * evalHG_0(dot(dir_9, wi_8), vol_0.anisotropy_1) / (_S642 * selPdf_0))) ;

#line 2105
                                    ns_2 = wi_8;

#line 2105
                                    texTransMul_0 = _S645;

#line 2101
                                }
                                else
                                {

#line 2101
                                    envCol_0 = _S625;

#line 2101
                                    ns_2 = _S625;

#line 2101
                                    texTransMul_0 = 0.0f;

#line 2101
                                }

#line 2101
                                alive_0 = _S644;

#line 2101
                                texSheenRoughMul_0 = texTransMul_0;

#line 2083
                            }
                            else
                            {

#line 2112
                                uint e_3 = taggedId_1 * 16U;
                                float3 a_14 = float3(kernelContext_56->emitters_0[e_3], kernelContext_56->emitters_0[e_3 + 1U], kernelContext_56->emitters_0[e_3 + 2U]);
                                float3 b_9 = float3(kernelContext_56->emitters_0[e_3 + 3U], kernelContext_56->emitters_0[e_3 + 4U], kernelContext_56->emitters_0[e_3 + 5U]);
                                float3 c_15 = float3(kernelContext_56->emitters_0[e_3 + 6U], kernelContext_56->emitters_0[e_3 + 7U], kernelContext_56->emitters_0[e_3 + 8U]);
                                float _S646 = Rng_next_0(&rng_6);

#line 2116
                                float su_1 = sqrt(_S646);
                                float sv_0 = Rng_next_0(&rng_6);


                                float3 toL_2 = a_14 * float3((1.0f - su_1))  + b_9 * float3((su_1 * (1.0f - sv_0)))  + c_15 * float3((su_1 * sv_0))  - pVol_0;
                                float d2_1 = dot(toL_2, toL_2);
                                float dist_6 = sqrt(max(d2_1, 9.999999960041972e-13f));
                                float3 wi_9 = toL_2 / float3(dist_6) ;
                                float cosl_1 = abs(dot(normalize(cross(b_9 - a_14, c_15 - a_14)), - wi_9));
                                float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_56->emitters_0[e_3 + 15U]);
                                if(cosl_1 > 9.9999997473787516e-05f)
                                {

#line 2126
                                    alive_0 = sp_1 > 0.0f;

#line 2126
                                }
                                else
                                {

#line 2126
                                    alive_0 = false;

#line 2126
                                }

#line 2126
                                if(alive_0)
                                {

                                    float pl_1 = selPdf_0 * d2_1 / (max(kernelContext_56->emitters_0[e_3 + 12U], 9.999999960041972e-13f) * cosl_1);
                                    float phase_0 = evalHG_0(dot(dir_9, wi_9), vol_0.anisotropy_1);
                                    float _S647 = pl_1 * pl_1;


                                    float _S648 = dist_6 * 0.99900001287460327f;

#line 2134
                                    envCol_0 = thr_2 * (float3(kernelContext_56->emitters_0[e_3 + 9U], kernelContext_56->emitters_0[e_3 + 10U], kernelContext_56->emitters_0[e_3 + 11U]) * float3(sp_1) ) * float3((phase_0 * (_S647 / max(_S647 + phase_0 * phase_0, 1.00000000317107685e-30f)) / max(pl_1, 1.00000000317107685e-30f))) ;

#line 2134
                                    ns_2 = wi_9;

#line 2134
                                    texSheenRoughMul_0 = _S648;

#line 2126
                                }
                                else
                                {

#line 2126
                                    envCol_0 = _S625;

#line 2126
                                    ns_2 = _S625;

#line 2126
                                    texSheenRoughMul_0 = 0.0f;

#line 2126
                                }

#line 2083
                            }

#line 2080
                        }
                        else
                        {

#line 2080
                            alive_0 = false;

#line 2080
                            envCol_0 = _S625;

#line 2080
                            ns_2 = _S625;

#line 2080
                            texSheenRoughMul_0 = 0.0f;

#line 2080
                        }

#line 2076
                    }
                    else
                    {

#line 2141
                        if(chooseCat_0 < (anisoRot_0 + texCoatRoughMul_0))
                        {

#line 2141
                            alive_0 = b2_2 > 0.0f;

#line 2141
                        }
                        else
                        {

#line 2141
                            alive_0 = false;

#line 2141
                        }

#line 2141
                        if(alive_0)
                        {
                            float _S649 = Rng_next_0(&rng_6);

#line 2143
                            float _S650 = _S649 * b2_2;

#line 2143
                            k_8 = 0U;

#line 2143
                            texSheenRoughMul_0 = 0.0f;

                            for(;;)
                            {

#line 2145
                                if(k_8 < _S630)
                                {
                                }
                                else
                                {

#line 2145
                                    alive_0 = false;

#line 2145
                                    envCol_0 = _S625;

#line 2145
                                    ns_2 = _S625;

#line 2145
                                    texTransMul_0 = 0.0f;

#line 2145
                                    break;
                                }
                                uint o_14 = k_8 * 20U;
                                if(kernelContext_56->lights_0[o_14] != 1U)
                                {

#line 2149
                                    k_8 = k_8 + 1U;

#line 2145
                                    continue;
                                }



                                float3 col_1 = float3((as_type<float>((kernelContext_56->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_14 + 4U])))) ;
                                float wl_0 = lum_0(col_1);
                                float accW_0 = texSheenRoughMul_0 + wl_0;
                                if(_S650 <= accW_0)
                                {

#line 2153
                                    alive_0 = true;

#line 2153
                                }
                                else
                                {

#line 2153
                                    alive_0 = (k_8 + 1U) == _S630;

#line 2153
                                }

#line 2153
                                if(alive_0)
                                {
                                    float3 wi_10 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 7U])))));
                                    float lRadius_0 = (as_type<float>((kernelContext_56->lights_0[o_14 + 16U])));
                                    if(lRadius_0 > 9.9999997473787516e-06f)
                                    {
                                        float cosMax_0 = cos(min(lRadius_0, 1.5697963237762451f));
                                        float _S651 = Rng_next_0(&rng_6);

#line 2160
                                        float cosT_4 = mix(1.0f, cosMax_0, _S651);
                                        float sinT_1 = sqrt(max(0.0f, 1.0f - cosT_4 * cosT_4));
                                        float _S652 = Rng_next_0(&rng_6);

#line 2162
                                        float phi_10 = 6.2831854820251465f * _S652;
                                        thread float3 lt_0;

#line 2163
                                        thread float3 lb_0;
                                        basis_0(wi_10, &lt_0, &lb_0);

#line 2164
                                        envCol_0 = normalize((lt_0 * float3(cos(phi_10))  + lb_0 * float3(sin(phi_10)) ) * float3(sinT_1)  + wi_10 * float3(cosT_4) );

#line 2157
                                    }
                                    else
                                    {

#line 2157
                                        envCol_0 = wi_10;

#line 2157
                                    }

#line 2171
                                    float3 _S653 = thr_2 * col_1 * float3((evalHG_0(dot(dir_9, envCol_0), vol_0.anisotropy_1) / max(texCoatRoughMul_0 * (wl_0 / max(b2_2, 1.00000000317107685e-30f)), 1.00000000317107685e-30f))) ;

#line 2155
                                    float3 _S654 = envCol_0;

#line 2155
                                    alive_0 = true;

#line 2155
                                    envCol_0 = _S653;

#line 2155
                                    ns_2 = _S654;

#line 2155
                                    texTransMul_0 = 1.00000001504746622e+30f;

#line 2173
                                    break;
                                }

#line 2173
                                texSheenRoughMul_0 = accW_0;

#line 2145
                                k_8 = k_8 + 1U;

#line 2145
                            }

#line 2145
                            texSheenRoughMul_0 = texTransMul_0;

#line 2141
                        }
                        else
                        {

#line 2177
                            if(hasEnv_0)
                            {

#line 2177
                                alive_0 = texCoatMul_0 > 0.0f;

#line 2177
                            }
                            else
                            {

#line 2177
                                alive_0 = false;

#line 2177
                            }

#line 2177
                            if(alive_0)
                            {


                                float _S655 = Rng_next_0(&rng_6);

#line 2181
                                float _S656 = Rng_next_0(&rng_6);

#line 2181
                                float _S657 = Rng_next_0(&rng_6);

#line 2181
                                float _S658 = Rng_next_0(&rng_6);

#line 2179
                                thread float pdfE_0;
                                thread float3 leE_0;

#line 2180
                                float3 _S659 = envSample_0(_S655, _S656, _S657, _S658, &pdfE_0, &leE_0, kernelContext_56);

                                float pl_2 = texCoatMul_0 * pdfE_0;
                                bool _S660 = pl_2 > 9.999999960041972e-13f;

#line 2183
                                if(_S660)
                                {
                                    float phase_1 = evalHG_0(dot(dir_9, _S659), vol_0.anisotropy_1);
                                    float _S661 = pl_2 * pl_2;

#line 2186
                                    envCol_0 = thr_2 * leE_0 * float3((phase_1 * (_S661 / max(_S661 + phase_1 * phase_1, 1.00000000317107685e-30f)) / pl_2)) ;

#line 2186
                                    ns_2 = _S659;

#line 2186
                                    texSheenRoughMul_0 = 1.00000001504746622e+30f;

#line 2183
                                }
                                else
                                {

#line 2183
                                    envCol_0 = _S625;

#line 2183
                                    ns_2 = _S625;

#line 2183
                                    texSheenRoughMul_0 = 0.0f;

#line 2183
                                }

#line 2183
                                alive_0 = _S660;

#line 2177
                            }
                            else
                            {

#line 2177
                                alive_0 = false;

#line 2177
                                envCol_0 = _S625;

#line 2177
                                ns_2 = _S625;

#line 2177
                                texSheenRoughMul_0 = 0.0f;

#line 2177
                            }

#line 2141
                        }

#line 2076
                    }

#line 2194
                    if(alive_0)
                    {

#line 2194
                        alive_0 = any(envCol_0 > _S631);

#line 2194
                    }
                    else
                    {

#line 2194
                        alive_0 = false;

#line 2194
                    }

#line 2194
                    if(alive_0)
                    {

#line 2194
                        float3 _S662 = shadowTransmittance_0(pVol_0, ns_2, texSheenRoughMul_0, kernelContext_56);


                        float _S663 = volumeRatioTransmittanceAll_0(sceneExt_9, volCount_2, volBase_3, pVol_0, ns_2, texSheenRoughMul_0, &(&rng_6)->state_1);

#line 2197
                        float3 sTr_0 = _S662 * float3(_S663) ;
                        if(any(sTr_0 > _S631))
                        {

#line 2198
                            float3 _S664 = clampIndirect_0(depth_7, envCol_0 * sTr_0, kernelContext_56);

#line 2198
                            Parts_add_0(&st_2->parts_0, depth_7, cls_5, _S664, kernelContext_56);

#line 2198
                        }

#line 2194
                    }

#line 2068
                }

#line 2206
                if(depth_7 >= (kernelContext_56->params_0)[int(82)])
                {
                    float pr_1 = clamp(max(thr_2.x, max(thr_2.y, thr_2.z)), 0.05000000074505806f, 0.94999998807907104f);
                    float _S665 = Rng_next_0(&rng_6);

#line 2209
                    if(_S665 >= pr_1)
                    {

#line 2209
                        alive_0 = false;

#line 2209
                        thr_1 = thr_2;


                        break;
                    }

#line 2212
                    thr_1 = thr_2 / float3(pr_1) ;

#line 2206
                }
                else
                {

#line 2206
                    thr_1 = thr_2;

#line 2206
                }

#line 2218
                float _S666 = Rng_next_0(&rng_6);

#line 2218
                float _S667 = Rng_next_0(&rng_6);

#line 2217
                thread float phasePdf_0;
                float3 nextDir_0 = sampleHG_0(dir_9, vol_0.anisotropy_1, _S666, _S667, &phasePdf_0);
                st_2->org_0 = pVol_0;
                st_2->dir_0 = nextDir_0;
                st_2->thr_0 = thr_1;
                st_2->rng_0 = (&rng_6)->state_1;
                st_2->qPrev_0 = phasePdf_0;
                st_2->misPrev_0 = true;
                st_2->cls_0 = 0U;
                return true;
            }

#line 2006
        }

#line 2006
        float wB_0;

#line 2230
        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 2232
                _S624 = depth_7 == 0U;

#line 2232
            }
            else
            {

#line 2232
                _S624 = false;

#line 2232
            }

#line 2232
            if(_S624)
            {

#line 2232
                _S624 = kernelContext_56->params_0[int(36)] != 0U;

#line 2232
            }
            else
            {

#line 2232
                _S624 = false;

#line 2232
            }

#line 2232
            if(_S624)
            {

#line 2232
                restirClear_0(pixel_10, kernelContext_56);

#line 2232
            }


            bool _S668 = depth_7 == 0U;

#line 2235
            if(_S668)
            {

#line 2235
                _S624 = kernelContext_56->params_0[int(42)] != 0U;

#line 2235
            }
            else
            {

#line 2235
                _S624 = false;

#line 2235
            }

#line 2235
            if(_S624)
            {

#line 2235
                alive_0 = false;


                break;
            }

            float3 _S669 = thr_1 * _S629;

#line 2241
            Parts_add_0(&st_2->parts_0, depth_7, cls_5, _S669, kernelContext_56);
            if(alive_0)
            {

#line 2242
                addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, _S669, kernelContext_56);

#line 2242
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 2249
                        _S624 = depth_7 == 1U;

#line 2249
                    }
                    else
                    {

#line 2249
                        _S624 = false;

#line 2249
                    }
                    if(_S624)
                    {

#line 2250
                        envPickP_0 = 1.0f;

#line 2250
                    }
                    else
                    {

#line 2251
                        if(alive_0)
                        {
                        }
                        else
                        {

#line 2251
                            envPickP_0 = st_2->prevPEnv_0;

#line 2251
                        }

#line 2250
                    }

#line 2250
                    float _S670 = envPdf_0(dir_9, kernelContext_56);

                    float pl_3 = envPickP_0 * _S670;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3;
                    if(den_0 > 0.0f)
                    {

#line 2254
                        envPickP_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 2254
                    }
                    else
                    {

#line 2254
                        envPickP_0 = 1.0f;

#line 2254
                    }

#line 2254
                    wB_0 = envPickP_0;

#line 2247
                }
                else
                {

#line 2247
                    wB_0 = 1.0f;

#line 2247
                }

#line 2256
                if(_S668)
                {

#line 2256
                    float3 _S671 = envRadianceBilinear_0(dir_9, kernelContext_56);

#line 2256
                    envCol_0 = _S671;

#line 2256
                }
                else
                {

#line 2256
                    float3 _S672 = envRadiance_0(dir_9, kernelContext_56);

#line 2256
                    envCol_0 = _S672;

#line 2256
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 2257
                Parts_add_0(&st_2->parts_0, depth_7, cls_5, envContrib_0, kernelContext_56);

                if(alive_0)
                {

#line 2259
                    addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, envContrib_0, kernelContext_56);

#line 2259
                }

#line 2244
            }

#line 2263
            if(depth_7 >= 1U)
            {

#line 2263
                alive_0 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 2263
            }
            else
            {

#line 2263
                alive_0 = false;

#line 2263
            }

#line 2263
            if(alive_0)
            {

#line 2263
                alive_0 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2263
            }
            else
            {

#line 2263
                alive_0 = false;

#line 2263
            }

#line 2263
            if(alive_0)
            {
                if(hasEnv_0)
                {

#line 2265
                    float3 _S673 = envRadiance_0(dir_9, kernelContext_56);

#line 2265
                    envCol_0 = _S673;

#line 2265
                }
                else
                {

#line 2265
                    envCol_0 = _S625;

#line 2265
                }

#line 2265
                float3 incBg_0 = _S629 + envCol_0;
                uint writeHalf_1 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2266
                float _S674 = pf_0(115U, kernelContext_56);
                guideRecord_0(guideGrid_1, writeHalf_1, org_7, dir_9, _S674, lum_0(incBg_0));

#line 2263
            }

#line 2263
            alive_0 = false;

#line 2270
            break;
        }

#line 2270
        uint _S675 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S676 = inst_5 + 3U;

#line 2274
        uint instFlags_0 = kernelContext_56->instances_0[_S676] >> 24U;
        bool _S677 = depth_7 == 0U;

#line 2275
        bool _S678;

#line 2275
        if(_S677)
        {

#line 2275
            _S678 = (instFlags_0 & 32U) != 0U;

#line 2275
        }
        else
        {

#line 2275
            _S678 = false;

#line 2275
        }

#line 2275
        if(_S678)
        {

#line 2275
            alive_0 = false;



            break;
        }

#line 2279
        uint _S679 = hq_0->prim_2;

        uint tri_3 = kernelContext_56->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_56->instances_0[inst_5];
        uint i0_4 = kernelContext_56->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_56->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_56->indices_0[tri_3 + 2U] + vo_3;

#line 2285
        InstXform_0 _S680 = loadInstXform_0(inst_5 + 4U, kernelContext_56);

#line 2285
        float3 _S681 = vertexPos_0(i0_4, kernelContext_56);

#line 2285
        thread InstXform_0 _S682 = _S680;

#line 2285
        float3 _S683 = xformPoint_0(&_S682, _S681);

#line 2285
        float3 _S684 = vertexPos_0(i1_1, kernelContext_56);

#line 2285
        thread InstXform_0 _S685 = _S680;

#line 2285
        float3 _S686 = xformPoint_0(&_S685, _S684);

#line 2285
        float3 _S687 = vertexPos_0(i2_1, kernelContext_56);

#line 2285
        thread InstXform_0 _S688 = _S680;

#line 2285
        float3 _S689 = xformPoint_0(&_S688, _S687);

#line 2291
        float3 e1_1 = _S686 - _S683;
        float3 e2_1 = _S689 - _S683;
        float3 _S690 = cross(e1_1, e2_1);

#line 2293
        float3 nOut_0 = normalize(_S690);
        float3 wo_2 = - dir_9;
        float _S691 = dot(nOut_0, wo_2);

#line 2295
        bool outside_1 = _S691 > 0.0f;
        if(outside_1)
        {

#line 2296
            envCol_0 = nOut_0;

#line 2296
        }
        else
        {

#line 2296
            envCol_0 = - nOut_0;

#line 2296
        }

#line 2296
        float _S692 = hq_0->t_10;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_10;
        float3 hit_1 = org_7 + dir_9 * float3(_S692) ;

#line 2305
        if(hq_0->hasBary_0)
        {

            float _S693 = hq_0->bary_3.y;

#line 2308
            b1_2 = hq_0->bary_3.x;

#line 2308
            b2_2 = _S693;

#line 2305
        }
        else
        {

#line 2312
            float3 e3_0 = hit_1 - _S683;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S694 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S695 = dot(e3_0, e1_1);

#line 2317
            float _S696 = dot(e3_0, e2_1);
            float _S697 = (d11_0 * _S696 - d12_0 * _S695) / _S694;

#line 2318
            b1_2 = (d22_0 * _S695 - d12_0 * _S696) / _S694;

#line 2318
            b2_2 = _S697;

#line 2305
        }

#line 2320
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2320
        bool _S698;

        if(alphaCompiled_0)
        {

#line 2322
            _S698 = kernelContext_56->params_0[int(81)] != 0U;

#line 2322
        }
        else
        {

#line 2322
            _S698 = false;

#line 2322
        }

#line 2322
        bool _S699;

#line 2322
        float3 p_40;

#line 2322
        float3 vAxis_0;

#line 2322
        float3 texEmission_0;

#line 2322
        uint texCoat_0;

#line 2322
        if(_S698)
        {

#line 2322
            float _S700 = opacityAt_0(_S675, _S679, float2(b1_2, b2_2), kernelContext_56);


            if(_S700 < 1.0f)
            {

#line 2325
                float _S701 = Rng_next_0(&rng_6);

#line 2325
                _S699 = _S701 >= _S700;

#line 2325
            }
            else
            {

#line 2325
                _S699 = false;

#line 2325
            }

#line 2325
            if(_S699)
            {
                uint miPass_0 = kernelContext_56->instances_0[inst_5 + 2U] * 56U;
                float volDens_0 = kernelContext_56->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 2329
                    alive_0 = volDens_0 > 0.0f;

#line 2329
                }
                else
                {

#line 2329
                    alive_0 = false;

#line 2329
                }

#line 2329
                if(alive_0)
                {

#line 2329
                    alive_0 = outside_1;

#line 2329
                }
                else
                {

#line 2329
                    alive_0 = false;

#line 2329
                }

#line 2329
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_56->materials_0[miPass_0 + 28U], kernelContext_56->materials_0[miPass_0 + 29U], kernelContext_56->materials_0[miPass_0 + 30U]);
                    float3 _S702 = float3(1.0f) ;

#line 2332
                    float3 sigmaA_1 = ((_S702 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S703 = hit_1 + dir_9 * float3(9.9999997473787516e-05f) ;

#line 2333
                    k_8 = 0U;

#line 2333
                    ns_2 = _S703;

#line 2333
                    envPickP_0 = 0.0f;


                    for(;;)
                    {

#line 2336
                        if(k_8 < 6U)
                        {
                        }
                        else
                        {

#line 2336
                            alive_0 = false;

#line 2336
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

#line 2345
                            bool _S704 = ((&wq_0)->next());

#line 2345
                            if(_S704)
                            {
                            }
                            else
                            {

#line 2345
                                break;
                            }

#line 2345
                        }
                        uint _S705 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2346
                        if(_S705 != 1U)
                        {

#line 2346
                            alive_0 = false;
                            break;
                        }

#line 2348
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S706 = ((&wq_0)->get_committed_instance_id());

#line 2350
                        uint _S707 = ((&wq_0)->get_committed_primitive_id());

#line 2350
                        float2 _S708 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2350
                        float _S709 = opacityAt_0(_S706, _S707, _S708, kernelContext_56);
                        if(_S709 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_9 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_8 = k_8 + 1U;

#line 2354
                            ns_2 = wOrg_0;

#line 2354
                            envPickP_0 = wDist_0;

#line 2336
                            continue;
                        }

#line 2336
                        alive_0 = true;

#line 2336
                        envPickP_0 = wDist_0;

#line 2357
                        break;
                    }
                    if(alive_0)
                    {

#line 2359
                        p_40 = exp(- sigmaA_1 * float3(envPickP_0) );

#line 2359
                    }
                    else
                    {

#line 2359
                        p_40 = _S625;

#line 2359
                    }
                    if(hasEnv_0)
                    {

#line 2360
                        float3 _S710 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_56);

#line 2360
                        vAxis_0 = _S710;

#line 2360
                    }
                    else
                    {

#line 2360
                        vAxis_0 = _S629;

#line 2360
                    }

#line 2360
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2363
                        if(texCoat_0 < _S630)
                        {
                        }
                        else
                        {

#line 2363
                            texEmission_0 = _S625;

#line 2363
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_56->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 7U])))));
                            float _S711 = sWi_0.y;

#line 2369
                            if(_S711 > 0.0f)
                            {

#line 2369
                                bool _S712 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_56);

#line 2369
                                _S624 = !_S712;

#line 2369
                            }
                            else
                            {

#line 2369
                                _S624 = false;

#line 2369
                            }

#line 2369
                            if(_S624)
                            {

#line 2369
                                texEmission_0 = clamp(float3((as_type<float>((kernelContext_56->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S711)) , _S625, float3(0.2800000011920929f) );

#line 2369
                            }
                            else
                            {

#line 2369
                                texEmission_0 = _S625;

#line 2369
                            }

#line 2374
                            break;
                        }

#line 2363
                        texCoat_0 = texCoat_0 + 1U;

#line 2363
                    }

#line 2363
                    Parts_add_0(&st_2->parts_0, depth_7, cls_5, thr_1 * (_S702 - p_40) * (volAbs_0 * (float3(0.045000001788139343f)  * vAxis_0 + texEmission_0)), kernelContext_56);

#line 2379
                    if(!alive_0)
                    {

#line 2379
                        alive_0 = false;


                        break;
                    }

#line 2382
                    thr_1 = thr_1 * p_40;

#line 2329
                }

#line 2329
                org_7 = hit_1 + dir_9 * float3(9.9999997473787516e-05f) ;

#line 2329
                alive_0 = true;

#line 2387
                break;
            }

#line 2322
        }

#line 2390
        float3 _S713 = offsetRayT_0(hit_1, envCol_0, _S692);
        bool _S714 = depth_7 == 1U;

#line 2391
        if(_S714)
        {

#line 2391
            _S699 = st_2->gi_0;

#line 2391
        }
        else
        {

#line 2391
            _S699 = false;

#line 2391
        }

#line 2391
        if(_S699)
        {

            uint _S715 = restirBase_0(pixel_10, kernelContext_56->params_0[int(6)] & 1U);

#line 2394
            k_8 = 0U;
            for(;;)
            {

#line 2395
                if(k_8 < 3U)
                {
                }
                else
                {

#line 2395
                    break;
                }
                *(kernelContext_56->restir_0+(_S715 + 16U + k_8)) = hit_1[k_8];
                *(kernelContext_56->restir_0+(_S715 + 19U + k_8)) = envCol_0[k_8];

#line 2395
                k_8 = k_8 + 1U;

#line 2395
            }

#line 2400
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2391
        }

#line 2391
        float3 _S716 = vertexNormal_0(i0_4, kernelContext_56);

#line 2391
        float3 _S717 = vertexNormal_0(i1_1, kernelContext_56);

#line 2391
        float3 _S718 = vertexNormal_0(i2_1, kernelContext_56);

#line 2391
        float3 _S719 = float3(b0_1) ;

#line 2408
        float3 nsObj_1 = _S719 * _S716 + float3(b1_2)  * _S717 + float3(b2_2)  * _S718;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2410
            thread InstXform_0 _S720 = _S680;

#line 2410
            NormalXform_0 _S721 = makeNormalXform_0(&_S720);

#line 2410
            thread NormalXform_0 _S722 = _S721;

#line 2410
            float3 _S723 = xformNormal_0(&_S722, _S716);

#line 2410
            thread NormalXform_0 _S724 = _S721;

#line 2410
            float3 _S725 = xformNormal_0(&_S724, _S717);

#line 2410
            thread NormalXform_0 _S726 = _S721;

#line 2410
            float3 _S727 = xformNormal_0(&_S726, _S718);

#line 2416
            float3 ns_3 = normalize(_S719 * _S723 + float3(b1_2)  * _S725 + float3(b2_2)  * _S727);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 2417
                ns_2 = - ns_3;

#line 2417
            }
            else
            {

#line 2417
                ns_2 = ns_3;

#line 2417
            }

#line 2417
            p_40 = offsetRayT_0(shadingPointOffset_0(hit_1, _S683, _S686, _S689, _S723, _S725, _S727, b1_2, b2_2, envCol_0), envCol_0, _S692);

#line 2410
        }
        else
        {

#line 2410
            ns_2 = nOut_0;

#line 2410
            p_40 = _S713;

#line 2410
        }

#line 2422
        thread float3 n_20;

#line 2422
        if(outside_1)
        {

#line 2422
            vAxis_0 = ns_2;

#line 2422
        }
        else
        {

#line 2422
            vAxis_0 = - ns_2;

#line 2422
        }

#line 2422
        n_20 = vAxis_0;


        uint _S728 = inst_5 + 2U;

#line 2425
        uint mi_3 = kernelContext_56->instances_0[_S728] * 56U;
        uint matFlags_1 = (as_type<uint>((kernelContext_56->materials_0[mi_3 + 35U])));
        thread float3 albedo_6 = float3(kernelContext_56->materials_0[mi_3], kernelContext_56->materials_0[mi_3 + 1U], kernelContext_56->materials_0[mi_3 + 2U]);
        if((matFlags_1 & 1U) != 0U)
        {
            uint _S729 = 8U * i0_4;
            uint _S730 = 8U * i1_1;
            uint _S731 = 8U * i2_1;
            albedo_6 = albedo_6 * (_S719 * float3(kernelContext_56->uvs_0[_S729 + 4U], kernelContext_56->uvs_0[_S729 + 5U], kernelContext_56->uvs_0[_S729 + 6U]) + float3(b1_2)  * float3(kernelContext_56->uvs_0[_S730 + 4U], kernelContext_56->uvs_0[_S730 + 5U], kernelContext_56->uvs_0[_S730 + 6U]) + float3(b2_2)  * float3(kernelContext_56->uvs_0[_S731 + 4U], kernelContext_56->uvs_0[_S731 + 5U], kernelContext_56->uvs_0[_S731 + 6U]));

#line 2428
        }

#line 2436
        uint texBase_0 = uint(kernelContext_56->materials_0[mi_3 + 10U]);
        uint texMR_0 = uint(kernelContext_56->materials_0[mi_3 + 11U]);
        uint texEm_0 = uint(kernelContext_56->materials_0[mi_3 + 12U]);
        uint texNm_1 = uint(kernelContext_56->materials_0[mi_3 + 13U]);
        if(layeredBsdfCompiled_0)
        {

#line 2440
            aniso_0 = clamp(kernelContext_56->materials_0[mi_3 + 32U], 0.0f, 1.0f);

#line 2440
        }
        else
        {

#line 2440
            aniso_0 = 0.0f;

#line 2440
        }
        if(layeredBsdfCompiled_0)
        {

#line 2441
            anisoRot_0 = kernelContext_56->materials_0[mi_3 + 33U];

#line 2441
        }
        else
        {

#line 2441
            anisoRot_0 = 0.0f;

#line 2441
        }
        if(layeredBsdfCompiled_0)
        {

#line 2442
            k_8 = uint(kernelContext_56->materials_0[mi_3 + 34U]);

#line 2442
        }
        else
        {

#line 2442
            k_8 = 0U;

#line 2442
        }
        if(layeredBsdfCompiled_0)
        {

#line 2443
            texCoat_0 = uint(kernelContext_56->materials_0[mi_3 + 36U]);

#line 2443
        }
        else
        {

#line 2443
            texCoat_0 = 0U;

#line 2443
        }

#line 2443
        uint texCoatRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2444
            texCoatRough_0 = uint(kernelContext_56->materials_0[mi_3 + 37U]);

#line 2444
        }
        else
        {

#line 2444
            texCoatRough_0 = 0U;

#line 2444
        }

#line 2444
        uint texSheenCol_0;
        if(layeredBsdfCompiled_0)
        {

#line 2445
            texSheenCol_0 = uint(kernelContext_56->materials_0[mi_3 + 38U]);

#line 2445
        }
        else
        {

#line 2445
            texSheenCol_0 = 0U;

#line 2445
        }

#line 2445
        uint texSheenRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2446
            texSheenRough_0 = uint(kernelContext_56->materials_0[mi_3 + 39U]);

#line 2446
        }
        else
        {

#line 2446
            texSheenRough_0 = 0U;

#line 2446
        }

#line 2446
        uint texTrans_0;
        if(transmissionCompiled_0)
        {

#line 2447
            texTrans_0 = uint(kernelContext_56->materials_0[mi_3 + 40U]);

#line 2447
        }
        else
        {

#line 2447
            texTrans_0 = 0U;

#line 2447
        }

#line 2447
        uint texSss_0;
        if(sssCompiled_0)
        {

#line 2448
            texSss_0 = uint(kernelContext_56->materials_0[mi_3 + 41U]);

#line 2448
        }
        else
        {

#line 2448
            texSss_0 = 0U;

#line 2448
        }

#line 2448
        uint texIrid_0;
        if(layeredBsdfCompiled_0)
        {

#line 2449
            texIrid_0 = uint(kernelContext_56->materials_0[mi_3 + 46U]);

#line 2449
        }
        else
        {

#line 2449
            texIrid_0 = 0U;

#line 2449
        }

#line 2449
        uint texIridThick_0;
        if(layeredBsdfCompiled_0)
        {

#line 2450
            texIridThick_0 = uint(kernelContext_56->materials_0[mi_3 + 47U]);

#line 2450
        }
        else
        {

#line 2450
            texIridThick_0 = 0U;

#line 2450
        }
        uint texOccl_0 = uint(kernelContext_56->materials_0[mi_3 + 48U]);
        float occlStrength_0 = kernelContext_56->materials_0[mi_3 + 49U];

        float2 _S732 = float2(1.0f) ;
        float3 _S733 = float3(1.0f) ;
        float3 _S734 = float3(1.0f, 0.5f, 1.0f);

#line 2456
        bool isHairMat_0;

#line 2469
        if(layeredBsdfCompiled_0)
        {

#line 2469
            isHairMat_0 = (matFlags_1 & 8U) != 0U;

#line 2469
        }
        else
        {

#line 2469
            isHairMat_0 = false;

#line 2469
        }

#line 2469
        bool _S735;
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_8 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0 + texOccl_0) > 0U)
        {

#line 2470
            _S735 = true;

#line 2470
        }
        else
        {

#line 2470
            _S735 = aniso_0 > 9.9999997473787516e-05f;

#line 2470
        }

#line 2470
        bool _S736;

#line 2470
        if(_S735)
        {

#line 2470
            _S736 = true;

#line 2470
        }
        else
        {

#line 2470
            _S736 = isHairMat_0;

#line 2470
        }

#line 2470
        bool _S737;

#line 2470
        bool _S738;

#line 2470
        bool _S739;

#line 2470
        bool _S740;

#line 2470
        bool _S741;

#line 2470
        bool _S742;

#line 2470
        bool _S743;

#line 2470
        bool _S744;

#line 2470
        bool _S745;

#line 2470
        bool useRwSss_0;

#line 2470
        bool _S746;

#line 2470
        bool _S747;

#line 2470
        bool hasHairT_0;

#line 2470
        bool _S748;

#line 2470
        bool hasUvTg_0;

#line 2470
        float texSssMul_0;

#line 2470
        float texIridMul_0;

#line 2470
        float texIridThickVal_0;

#line 2470
        float occlFactor_0;

#line 2470
        float3 anisoTexVal_0;

#line 2470
        float3 texSheenColMul_0;

#line 2470
        float3 uvHairT_0;

#line 2470
        float3 uvTg_0;

#line 2470
        float3 hContrib_0;

#line 2470
        float2 texRM_0;

#line 2470
        if(_S736)
        {
            uint _S749 = 8U * i0_4;

#line 2472
            float2 uv0_3 = float2(kernelContext_56->uvs_0[_S749], kernelContext_56->uvs_0[_S749 + 1U]);
            uint _S750 = 8U * i1_1;
            uint _S751 = 8U * i2_1;
            float2 _S752 = float2(kernelContext_56->uvs_0[_S750], kernelContext_56->uvs_0[_S750 + 1U]) - uv0_3;

#line 2475
            float2 _S753 = float2(kernelContext_56->uvs_0[_S751], kernelContext_56->uvs_0[_S751 + 1U]) - uv0_3;

#line 2475
            float2 uv_5 = uv0_3 + float2(b1_2)  * _S752 + float2(b2_2)  * _S753;


            float _S754 = _S752.x;

#line 2478
            float _S755 = _S753.y;

#line 2478
            float _S756 = _S754 * _S755;

#line 2478
            float _S757 = _S752.y;

#line 2478
            float _S758 = _S753.x;

#line 2478
            float uvPerWorld_0 = sqrt(abs(_S756 - _S757 * _S758) / max(length(_S690), 9.99999968265522539e-21f));
            float _S759 = st_2->pathLen_0;

#line 2479
            float _S760 = pf_0(27U, kernelContext_56);

#line 2479
            float footprint_1 = _S759 * _S760 / max(abs(dot(nOut_0, dir_9)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_1 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_56->uvs_0[_S749 + 2U], kernelContext_56->uvs_0[_S749 + 3U]);

#line 2485
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_56->uvs_0[_S750 + 2U], kernelContext_56->uvs_0[_S750 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_56->uvs_0[_S751 + 2U], kernelContext_56->uvs_0[_S751 + 3U]) - u10_0);

#line 2483
                }
                else
                {

#line 2483
                    texRM_0 = uv_5;

#line 2483
                }

#line 2483
                float3 _S761 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_56);

#line 2490
                albedo_6 = albedo_6 * _S761;

#line 2480
            }

#line 2492
            if(texMR_0 > 0U)
            {

#line 2492
                float3 _S762 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2492
                texRM_0 = _S762.yz;

#line 2492
            }
            else
            {

#line 2492
                texRM_0 = _S732;

#line 2492
            }

            if(texEm_0 > 0U)
            {

#line 2494
                float3 _S763 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2494
                texEmission_0 = _S763;

#line 2494
            }
            else
            {

#line 2494
                texEmission_0 = _S733;

#line 2494
            }

            if(layeredBsdfCompiled_0)
            {

#line 2496
                _S737 = k_8 > 0U;

#line 2496
            }
            else
            {

#line 2496
                _S737 = false;

#line 2496
            }

#line 2496
            if(_S737)
            {

#line 2496
                float3 _S764 = sampleTexture_0(k_8 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2496
                anisoTexVal_0 = _S764;

#line 2496
            }
            else
            {

#line 2496
                anisoTexVal_0 = _S734;

#line 2496
            }

            if(layeredBsdfCompiled_0)
            {

#line 2498
                _S738 = texCoat_0 > 0U;

#line 2498
            }
            else
            {

#line 2498
                _S738 = false;

#line 2498
            }

#line 2498
            if(_S738)
            {

#line 2498
                float3 _S765 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2498
                texCoatMul_0 = _S765.x;

#line 2498
            }
            else
            {

#line 2498
                texCoatMul_0 = 1.0f;

#line 2498
            }

            if(layeredBsdfCompiled_0)
            {

#line 2500
                _S739 = texCoatRough_0 > 0U;

#line 2500
            }
            else
            {

#line 2500
                _S739 = false;

#line 2500
            }

#line 2500
            if(_S739)
            {

#line 2500
                float3 _S766 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2500
                texCoatRoughMul_0 = _S766.y;

#line 2500
            }
            else
            {

#line 2500
                texCoatRoughMul_0 = 1.0f;

#line 2500
            }

            if(layeredBsdfCompiled_0)
            {

#line 2502
                _S740 = texSheenCol_0 > 0U;

#line 2502
            }
            else
            {

#line 2502
                _S740 = false;

#line 2502
            }

#line 2502
            if(_S740)
            {

#line 2502
                float3 _S767 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2502
                texSheenColMul_0 = _S767;

#line 2502
            }
            else
            {

#line 2502
                texSheenColMul_0 = _S733;

#line 2502
            }

            if(layeredBsdfCompiled_0)
            {

#line 2504
                _S741 = texSheenRough_0 > 0U;

#line 2504
            }
            else
            {

#line 2504
                _S741 = false;

#line 2504
            }

#line 2504
            if(_S741)
            {

#line 2504
                float3 _S768 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2504
                texSheenRoughMul_0 = _S768.x;

#line 2504
            }
            else
            {

#line 2504
                texSheenRoughMul_0 = 1.0f;

#line 2504
            }

            if(transmissionCompiled_0)
            {

#line 2506
                _S742 = texTrans_0 > 0U;

#line 2506
            }
            else
            {

#line 2506
                _S742 = false;

#line 2506
            }

#line 2506
            if(_S742)
            {

#line 2506
                float3 _S769 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2506
                texTransMul_0 = _S769.x;

#line 2506
            }
            else
            {

#line 2506
                texTransMul_0 = 1.0f;

#line 2506
            }

            if(sssCompiled_0)
            {

#line 2508
                _S743 = texSss_0 > 0U;

#line 2508
            }
            else
            {

#line 2508
                _S743 = false;

#line 2508
            }

#line 2508
            if(_S743)
            {

#line 2508
                float3 _S770 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2508
                texSssMul_0 = _S770.x;

#line 2508
            }
            else
            {

#line 2508
                texSssMul_0 = 1.0f;

#line 2508
            }

            if(layeredBsdfCompiled_0)
            {

#line 2510
                _S744 = texIrid_0 > 0U;

#line 2510
            }
            else
            {

#line 2510
                _S744 = false;

#line 2510
            }

#line 2510
            if(_S744)
            {

#line 2510
                float3 _S771 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2510
                texIridMul_0 = _S771.x;

#line 2510
            }
            else
            {

#line 2510
                texIridMul_0 = 1.0f;

#line 2510
            }

            if(layeredBsdfCompiled_0)
            {

#line 2512
                _S745 = texIridThick_0 > 0U;

#line 2512
            }
            else
            {

#line 2512
                _S745 = false;

#line 2512
            }

#line 2512
            if(_S745)
            {

#line 2512
                float3 _S772 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2512
                texIridThickVal_0 = _S772.y;

#line 2512
            }
            else
            {

#line 2512
                texIridThickVal_0 = 1.0f;

#line 2512
            }

            if(texOccl_0 > 0U)
            {

#line 2514
                float3 _S773 = sampleTexture_0(texOccl_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2514
                occlFactor_0 = mix(1.0f, _S773.x, occlStrength_0);

#line 2514
            }
            else
            {

#line 2514
                occlFactor_0 = 1.0f;

#line 2514
            }

            bool _S774 = texNm_1 > 0U;

#line 2516
            if(_S774)
            {

#line 2516
                useRwSss_0 = true;

#line 2516
            }
            else
            {

#line 2516
                if(layeredBsdfCompiled_0)
                {

#line 2516
                    useRwSss_0 = aniso_0 > 9.9999997473787516e-05f;

#line 2516
                }
                else
                {

#line 2516
                    useRwSss_0 = false;

#line 2516
                }

#line 2516
            }

#line 2516
            if(useRwSss_0)
            {

#line 2516
                _S746 = true;

#line 2516
            }
            else
            {

#line 2516
                _S746 = isHairMat_0;

#line 2516
            }

#line 2516
            if(_S746)
            {

                float det_1 = _S756 - _S758 * _S757;

#line 2519
                float3 _S775 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S755)  - e2_1 * float3(_S757) ) / _S775;
                float3 dPdv_1 = (e2_1 * float3(_S754)  - e1_1 * float3(_S758) ) / _S775;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if(isHairMat_0)
                {

#line 2523
                    _S747 = (abs(det_1)) > 9.99999968265522539e-21f;

#line 2523
                }
                else
                {

#line 2523
                    _S747 = false;

#line 2523
                }

#line 2523
                if(_S747)
                {
                    float3 ht_3 = dPdv_1 - ns_2 * float3(dot(ns_2, dPdv_1)) ;
                    bool _S776 = (dot(ht_3, ht_3)) > 9.99999968265522539e-21f;

#line 2526
                    if(_S776)
                    {

#line 2526
                        uvHairT_0 = normalize(ht_3);

#line 2526
                    }
                    else
                    {

#line 2526
                        uvHairT_0 = _S625;

#line 2526
                    }

#line 2526
                    hasHairT_0 = _S776;

#line 2523
                }
                else
                {

#line 2523
                    hasHairT_0 = false;

#line 2523
                    uvHairT_0 = _S625;

#line 2523
                }

#line 2532
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2532
                    _S748 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2532
                }
                else
                {

#line 2532
                    _S748 = false;

#line 2532
                }

#line 2532
                if(_S748)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S774)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2540
                            uvTg_0 = - bt_2;

#line 2540
                        }
                        else
                        {

#line 2540
                            uvTg_0 = bt_2;

#line 2540
                        }

#line 2540
                        float3 _S777 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_56);

                        float3 nt_1 = _S777 * float3(2.0f)  - float3(1.0f) ;
                        uint _S778 = mi_3 + 14U;

#line 2543
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_56->materials_0[_S778]))  * tg_3 + float3((nt_1.y * kernelContext_56->materials_0[_S778]))  * uvTg_0 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 2544
                            hContrib_0 = ns_4;

#line 2544
                        }
                        else
                        {

#line 2544
                            hContrib_0 = - ns_4;

#line 2544
                        }

#line 2544
                        n_20 = hContrib_0;

#line 2537
                    }

#line 2537
                    hasUvTg_0 = true;

#line 2537
                    uvTg_0 = tg_3;

#line 2532
                }
                else
                {

#line 2532
                    hasUvTg_0 = false;

#line 2532
                    uvTg_0 = _S625;

#line 2532
                }

#line 2516
            }
            else
            {

#line 2516
                hasHairT_0 = false;

#line 2516
                uvHairT_0 = _S625;

#line 2516
                hasUvTg_0 = false;

#line 2516
                uvTg_0 = _S625;

#line 2516
            }

#line 2470
        }
        else
        {

#line 2470
            texEmission_0 = _S733;

#line 2470
            texRM_0 = _S732;

#line 2470
            texTransMul_0 = 1.0f;

#line 2470
            hasHairT_0 = false;

#line 2470
            uvHairT_0 = _S625;

#line 2470
            texSssMul_0 = 1.0f;

#line 2470
            hasUvTg_0 = false;

#line 2470
            uvTg_0 = _S625;

#line 2470
            anisoTexVal_0 = _S734;

#line 2470
            texCoatMul_0 = 1.0f;

#line 2470
            texCoatRoughMul_0 = 1.0f;

#line 2470
            texSheenColMul_0 = _S733;

#line 2470
            texSheenRoughMul_0 = 1.0f;

#line 2470
            texIridMul_0 = 1.0f;

#line 2470
            texIridThickVal_0 = 1.0f;

#line 2470
            occlFactor_0 = 1.0f;

#line 2470
        }

#line 2551
        float woN_0 = dot(n_20, wo_2);
        if(woN_0 < 0.05000000074505806f)
        {

#line 2553
            n_20 = normalize(n_20 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2552
        }


        thread float3 le_2 = float3(kernelContext_56->materials_0[mi_3 + 3U], kernelContext_56->materials_0[mi_3 + 4U], kernelContext_56->materials_0[mi_3 + 5U]) * texEmission_0;
        thread float metallic_5 = kernelContext_56->materials_0[mi_3 + 6U] * texRM_0.y;
        thread float rough_2 = kernelContext_56->materials_0[mi_3 + 7U] * texRM_0.x;

        if(shaderGraphCompiled_0)
        {
            uint sgCount_0 = (as_type<uint>((kernelContext_56->materials_0[mi_3 + 51U])));
            if(sgCount_0 > 0U)
            {
                uint sgProg_0 = kernelContext_56->params_0[int(118)] + (as_type<uint>((kernelContext_56->materials_0[mi_3 + 50U])));

#line 2564
                float3 _S779 = vertexPos_0(i0_4, kernelContext_56);
                float3 _S780 = _S719 * _S779;

#line 2565
                float3 _S781 = vertexPos_0(i1_1, kernelContext_56);

#line 2565
                float3 _S782 = _S780 + float3(b1_2)  * _S781;

#line 2565
                float3 _S783 = vertexPos_0(i2_1, kernelContext_56);

#line 2565
                float3 objPos_0 = _S782 + float3(b2_2)  * _S783;
                uint _S784 = 8U * i0_4;
                uint _S785 = 8U * i1_1;
                uint _S786 = 8U * i2_1;

#line 2568
                float2 uv0Hit_0 = float2(b0_1)  * float2(kernelContext_56->uvs_0[_S784], kernelContext_56->uvs_0[_S784 + 1U]) + float2(b1_2)  * float2(kernelContext_56->uvs_0[_S785], kernelContext_56->uvs_0[_S785 + 1U]) + float2(b2_2)  * float2(kernelContext_56->uvs_0[_S786], kernelContext_56->uvs_0[_S786 + 1U]);
                thread ShaderGraphContext_0 sgCtx_0;
                (&sgCtx_0)->worldPos_0 = hit_1;
                (&sgCtx_0)->objectPos_0 = objPos_0;
                (&sgCtx_0)->uv0_1 = uv0Hit_0;
                (&sgCtx_0)->normal_0 = n_20;
                (&sgCtx_0)->incoming_0 = wo_2;
                (&sgCtx_0)->depth_5 = depth_7;
                (&sgCtx_0)->cls_3 = cls_5;

#line 2576
                thread ShaderGraphContext_0 _S787 = sgCtx_0;

#line 2576
                evalShaderGraph_0(sceneExt_9, sgProg_0, sgCount_0, &_S787, &albedo_6, &rough_2, &metallic_5, &le_2, &n_20);

                float woNSg_0 = dot(n_20, wo_2);
                if(woNSg_0 < 0.05000000074505806f)
                {

#line 2580
                    n_20 = normalize(n_20 + wo_2 * float3((0.05000000074505806f - woNSg_0)) );

#line 2579
                }

#line 2562
            }

#line 2559
        }

#line 2585
        if((st_2->prevInst_0) != 0U)
        {

#line 2585
            uint _S788 = emitMask_0(_S675, kernelContext_56);

#line 2585
            uint _S789 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_56);

#line 2585
            _S737 = (_S788 & _S789) == 0U;

#line 2585
        }
        else
        {

#line 2585
            _S737 = false;

#line 2585
        }

#line 2585
        if(_S737)
        {

#line 2586
            le_2 = _S625;

#line 2585
        }

#line 2585
        float3 _S790 = float3(0.0f) ;

#line 2585
        float hTMax_0;

#line 2585
        uint objMat_4;

        if(any(le_2 > _S790))
        {

            uint eb_0 = kernelContext_56->instances_0[_S676] & 16777215U;

            bool _S791 = eb_0 != 0U;

#line 2592
            if(_S791)
            {
                uint triIdx_1 = eb_0 - 1U + _S679;
                uint e_4 = triIdx_1 * 16U;

                float _S792 = max(abs(_S691), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S792, kernelContext_56->emitters_0[e_4 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2601
                        if(st_2->restir_1)
                        {

#line 2601
                            _S738 = _S714;

#line 2601
                        }
                        else
                        {

#line 2601
                            _S738 = false;

#line 2601
                        }

#line 2601
                        _S738 = !_S738;

#line 2601
                    }
                    else
                    {

#line 2601
                        _S738 = false;

#line 2601
                    }

#line 2601
                    if(_S738)
                    {

#line 2601
                        _S739 = kernelContext_56->params_0[int(111)] > 0U;

#line 2601
                    }
                    else
                    {

#line 2601
                        _S739 = false;

#line 2601
                    }

#line 2601
                    if(_S739)
                    {
                        if(_S792 > 9.9999997473787516e-06f)
                        {

#line 2603
                            _S740 = spHit_0 > 0.0f;

#line 2603
                        }
                        else
                        {

#line 2603
                            _S740 = false;

#line 2603
                        }

#line 2603
                        if(_S740)
                        {

#line 2603
                            float _S793 = lightTreePdf_0(triIdx_1, org_7, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_56);


                            float pl_4 = st_2->prevPTree_0 * _S793 * _S692 * _S692 / (max(kernelContext_56->emitters_0[e_4 + 12U], 1.00000000317107685e-30f) * _S792);
                            float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_4 * pl_4;
                            if(den_1 > 0.0f)
                            {

#line 2608
                                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 2608
                            }
                            else
                            {

#line 2608
                                wB_0 = 1.0f;

#line 2608
                            }

#line 2603
                        }
                        else
                        {

#line 2603
                            wB_0 = 1.0f;

#line 2603
                        }

#line 2601
                    }
                    else
                    {

#line 2613
                        if(st_2->restir_1)
                        {

#line 2613
                            _S740 = _S714;

#line 2613
                        }
                        else
                        {

#line 2613
                            _S740 = false;

#line 2613
                        }

#line 2613
                        if(_S740)
                        {

#line 2613
                            wB_0 = 1.0f;

#line 2613
                        }
                        else
                        {

#line 2613
                            wB_0 = 1.0f - envPickP_0;

#line 2613
                        }

#line 2613
                        float pl_5 = wB_0 * kernelContext_56->emitters_0[e_4 + 13U] * _S692 * _S692 / (kernelContext_56->emitters_0[e_4 + 12U] * _S792);

#line 2613
                        wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_5 * pl_5);

#line 2601
                    }

#line 2599
                }
                else
                {

#line 2599
                    wB_0 = 1.0f;

#line 2599
                }

#line 2589
                float _S794 = wB_0;

#line 2589
                wB_0 = spHit_0;

#line 2589
                hTMax_0 = _S794;


            }
            else
            {

#line 2592
                wB_0 = 1.0f;

#line 2592
                hTMax_0 = 1.0f;

#line 2592
            }

#line 2618
            le_2 = le_2 * float3(wB_0) ;

            if(depth_7 >= 1U)
            {

#line 2620
                _S738 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 2620
            }
            else
            {

#line 2620
                _S738 = false;

#line 2620
            }

#line 2620
            if(_S738)
            {

#line 2620
                _S739 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2620
            }
            else
            {

#line 2620
                _S739 = false;

#line 2620
            }

#line 2620
            if(_S739)
            {
                uint writeHalf_2 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2622
                float _S795 = pf_0(115U, kernelContext_56);
                guideRecord_0(guideGrid_1, writeHalf_2, org_7, dir_9, _S795, lum_0(le_2));

#line 2620
            }

#line 2626
            float3 emitContrib_0 = thr_1 * le_2 * float3(hTMax_0) ;

#line 2626
            Parts_add_0(&st_2->parts_0, depth_7, cls_5, emitContrib_0, kernelContext_56);

            if(alive_0)
            {
                if(_S791)
                {

#line 2630
                    objMat_4 = emitterLightGroup_0(kernelContext_56->emitters_0[(eb_0 - 1U + _S679) * 16U + 15U]);

#line 2630
                }
                else
                {

#line 2630
                    objMat_4 = 0U;

#line 2630
                }

#line 2630
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_56);

#line 2628
            }

#line 2633
            if(_S714)
            {

#line 2633
                _S740 = st_2->gi_0;

#line 2633
            }
            else
            {

#line 2633
                _S740 = false;

#line 2633
            }

#line 2633
            if(_S740)
            {


                uint _S796 = restirScratch_0(pixel_10) + 18U;

#line 2637
                objMat_4 = 0U;
                for(;;)
                {

#line 2638
                    if(objMat_4 < 3U)
                    {
                    }
                    else
                    {

#line 2638
                        break;
                    }

#line 2639
                    float device* _S797 = kernelContext_56->restir_0+(_S796 + objMat_4);

#line 2639
                    *_S797 = *_S797 + (thr_1 * le_2 * float3(hTMax_0) )[objMat_4];

#line 2638
                    objMat_4 = objMat_4 + 1U;

#line 2638
                }

#line 2633
            }

#line 2587
        }

#line 2642
        if(transmissionCompiled_0)
        {

#line 2642
            wB_0 = clamp(kernelContext_56->materials_0[mi_3 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2642
        }
        else
        {

#line 2642
            wB_0 = 0.0f;

#line 2642
        }
        float ior_4 = kernelContext_56->materials_0[mi_3 + 9U];

#line 2643
        float hTMax_1;

#line 2643
        float wDistant_0;

#line 2643
        float wEnv_0;

#line 2643
        float pTree_1;

#line 2643
        float pEnvCat_1;

#line 2643
        float pDistant_1;

#line 2643
        float accW_1;

#line 2643
        float3 hDir_0;

#line 2643
        float3 sTr_1;

#line 2643
        uint li_0;

        if(isHairMat_0)
        {


            thread float3 uAxis_0;

            thread float3 wAxis_0;
            if(hasHairT_0)
            {
                float3 _S798 = normalize(uvHairT_0);

#line 2654
                uAxis_0 = _S798;
                float3 vp_1 = n_20 - _S798 * float3(dot(n_20, _S798)) ;
                if((dot(vp_1, vp_1)) > 1.00000001335143196e-10f)
                {

#line 2656
                    vAxis_0 = normalize(vp_1);

#line 2656
                }
                else
                {

#line 2656
                    if((abs(uAxis_0.y)) < 0.89999997615814209f)
                    {

#line 2656
                        ns_2 = float3(0.0f, 1.0f, 0.0f);

#line 2656
                    }
                    else
                    {

#line 2656
                        ns_2 = float3(1.0f, 0.0f, 0.0f);

#line 2656
                    }

#line 2656
                    vAxis_0 = normalize(cross(ns_2, uAxis_0));

#line 2656
                }
                wAxis_0 = cross(uAxis_0, vAxis_0);

#line 2652
            }
            else
            {

#line 2661
                basis_0(n_20, &uAxis_0, &wAxis_0);

#line 2661
                vAxis_0 = n_20;

#line 2652
            }

#line 2664
            float _S799 = dot(wo_2, vAxis_0);

#line 2664
            float _S800 = dot(wo_2, wAxis_0);

#line 2664
            float3 woF_2 = float3(dot(wo_2, uAxis_0), _S799, _S800);
            float _S801 = max(length(float2(_S799, _S800)), 9.9999997473787516e-06f);
            thread HairParams_0 hp_3;
            (&hp_3)->betaM_0 = clamp(rough_2, 0.039999999105930328f, 1.0f);
            float _S802 = clamp(kernelContext_56->materials_0[mi_3 + 54U], 0.039999999105930328f, 1.0f);

#line 2668
            (&hp_3)->betaN_1 = _S802;
            (&hp_3)->ior_0 = max(ior_4, 1.0499999523162842f);
            (&hp_3)->alphaRad_0 = 0.034906584769487381f;
            (&hp_3)->h_17 = clamp(- _S800 / _S801, -0.98000001907348633f, 0.98000001907348633f);
            (&hp_3)->coat_0 = clamp(kernelContext_56->materials_0[mi_3 + 55U], 0.0f, 1.0f);
            (&hp_3)->sigmaA_0 = hairSigmaA_0(albedo_6, kernelContext_56->materials_0[mi_3 + 52U], kernelContext_56->materials_0[mi_3 + 53U], _S802);

#line 2673
            uint _S803 = recvMask_0(_S675, kernelContext_56);

#line 2678
            uint distantCount_1 = kernelContext_56->params_0[int(113)];
            uint treeBase_4 = 2U * emitterCount_1;
            uint packedNH_0 = packOct16_0(n_20);
            float3 nTreeH_0 = unpackOct16_0(packedNH_0);
            if(kernelContext_56->params_0[int(111)] > 0U)
            {

#line 2682
                float _S804 = lightTreeImportance_0(treeBase_4, 0U, hit_1, nTreeH_0, true, kernelContext_56);

#line 2682
                envPickP_0 = _S804;

#line 2682
            }
            else
            {

#line 2682
                envPickP_0 = 0.0f;

#line 2682
            }

            if(distantCount_1 > 0U)
            {

#line 2684
                li_0 = 0U;

#line 2684
                wDistant_0 = 0.0f;

                for(;;)
                {

#line 2686
                    if(li_0 < _S630)
                    {
                    }
                    else
                    {

#line 2686
                        break;
                    }
                    uint o_15 = li_0 * 20U;
                    if(kernelContext_56->lights_0[o_15] != 1U)
                    {

#line 2689
                        alive_0 = true;

#line 2689
                    }
                    else
                    {

#line 2689
                        alive_0 = (kernelContext_56->lights_0[o_15 + 14U] & _S803) == 0U;

#line 2689
                    }

#line 2689
                    if(alive_0)
                    {

#line 2690
                        li_0 = li_0 + 1U;

#line 2686
                        continue;
                    }

#line 2686
                    wDistant_0 = wDistant_0 + lum_0(float3((as_type<float>((kernelContext_56->lights_0[o_15 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_15 + 4U])))) );

#line 2686
                    li_0 = li_0 + 1U;

#line 2686
                }

#line 2684
            }
            else
            {

#line 2684
                wDistant_0 = 0.0f;

#line 2684
            }

#line 2695
            if(hasEnv_0)
            {

#line 2695
                float _S805 = pf_0(112U, kernelContext_56);

#line 2695
                wEnv_0 = max(_S805, 9.9999997473787516e-05f);

#line 2695
            }
            else
            {

#line 2695
                wEnv_0 = 0.0f;

#line 2695
            }
            float wSum_1 = envPickP_0 + wDistant_0 + wEnv_0;



            bool _S806 = wSum_1 > 0.0f;

#line 2700
            if(_S806)
            {
                float pTree_2 = envPickP_0 / wSum_1;
                float pDistant_2 = wDistant_0 / wSum_1;
                float pEnvCat_2 = wEnv_0 / wSum_1;
                bool _S807 = envPickP_0 > 0.0f;

#line 2705
                if(_S807)
                {

#line 2705
                    once_0 = 1U;

#line 2705
                }
                else
                {

#line 2705
                    once_0 = 0U;

#line 2705
                }

#line 2705
                bool _S808 = wDistant_0 > 0.0f;

#line 2705
                if(_S808)
                {

#line 2705
                    k_8 = 1U;

#line 2705
                }
                else
                {

#line 2705
                    k_8 = 0U;

#line 2705
                }

#line 2705
                uint _S809 = once_0 + k_8;

#line 2705
                bool _S810 = wEnv_0 > 0.0f;

#line 2705
                if(_S810)
                {

#line 2705
                    once_0 = 1U;

#line 2705
                }
                else
                {

#line 2705
                    once_0 = 0U;

#line 2705
                }

#line 2705
                uint nActive_1 = _S809 + once_0;
                if(nActive_1 > 1U)
                {

                    float freeMass_1 = 1.0f - 0.15000000596046448f * float(nActive_1);
                    if(_S807)
                    {

#line 2710
                        envPickP_0 = 0.15000000596046448f + freeMass_1 * pTree_2;

#line 2710
                    }
                    else
                    {

#line 2710
                        envPickP_0 = 0.0f;

#line 2710
                    }
                    if(_S808)
                    {

#line 2711
                        b1_2 = 0.15000000596046448f + freeMass_1 * pDistant_2;

#line 2711
                    }
                    else
                    {

#line 2711
                        b1_2 = 0.0f;

#line 2711
                    }
                    if(_S810)
                    {

#line 2712
                        b2_2 = 0.15000000596046448f + freeMass_1 * pEnvCat_2;

#line 2712
                    }
                    else
                    {

#line 2712
                        b2_2 = 0.0f;

#line 2712
                    }

#line 2712
                    pTree_1 = envPickP_0;

#line 2712
                    pEnvCat_1 = b2_2;

#line 2712
                    pDistant_1 = b1_2;

#line 2706
                }
                else
                {

#line 2706
                    pTree_1 = pTree_2;

#line 2706
                    pEnvCat_1 = pEnvCat_2;

#line 2706
                    pDistant_1 = pDistant_2;

#line 2706
                }

#line 2700
            }
            else
            {

#line 2700
                pTree_1 = 0.0f;

#line 2700
                pEnvCat_1 = 0.0f;

#line 2700
                pDistant_1 = 0.0f;

#line 2700
            }

#line 2715
            st_2->prevN_0 = packedNH_0;
            st_2->prevPTree_0 = pTree_1;
            st_2->prevPEnv_0 = pEnvCat_1;
            st_2->prevTransmissive_0 = true;

            if(_S806)
            {
                float chooseCat_1 = Rng_next_0(&rng_6);

#line 2728
                if(chooseCat_1 < pTree_1)
                {
                    thread uint taggedId_2 = 0U;
                    thread float leafPdf_1 = 0.0f;
                    float _S811 = Rng_next_0(&rng_6);

#line 2732
                    bool _S812 = lightTreeSample_0(treeBase_4, hit_1, nTreeH_0, true, _S811, &taggedId_2, &leafPdf_1, kernelContext_56);

#line 2732
                    if(_S812)
                    {

#line 2732
                        alive_0 = leafPdf_1 > 0.0f;

#line 2732
                    }
                    else
                    {

#line 2732
                        alive_0 = false;

#line 2732
                    }

#line 2732
                    if(alive_0)
                    {
                        float selPdf_1 = pTree_1 * leafPdf_1;
                        if((taggedId_2 & 2147483648U) != 0U)
                        {

                            uint o_16 = (taggedId_2 & 2147483647U) * 20U;
                            if((kernelContext_56->lights_0[o_16 + 14U] & _S803) != 0U)
                            {
                                float3 col_2 = float3((as_type<float>((kernelContext_56->lights_0[o_16 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_16 + 4U])))) ;

                                float3 toL_3 = float3((as_type<float>((kernelContext_56->lights_0[o_16 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 7U])))) - hit_1;
                                float _S813 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                                float dist_7 = sqrt(_S813);
                                float3 wi_11 = toL_3 / float3(dist_7) ;

                                if(kernelContext_56->lights_0[o_16] == 2U)
                                {

                                    float ang_1 = saturate(dot(- wi_11, float3((as_type<float>((kernelContext_56->lights_0[o_16 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_16 + 10U]))))) * (as_type<float>((kernelContext_56->lights_0[o_16 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_16 + 12U]))));

#line 2751
                                    hTMax_0 = ang_1 * ang_1;

#line 2748
                                }
                                else
                                {

#line 2748
                                    hTMax_0 = 1.0f;

#line 2748
                                }

#line 2748
                                float _S814 = iesFactor_0(kernelContext_56->lights_0[o_16 + 15U], - wi_11, kernelContext_56);

#line 2754
                                float atten_1 = hTMax_0 * _S814;
                                bool _S815 = atten_1 > 0.0f;

#line 2755
                                if(_S815)
                                {
                                    float3 wiF_2 = float3(dot(wi_11, uAxis_0), dot(wi_11, vAxis_0), dot(wi_11, wAxis_0));

#line 2757
                                    thread HairParams_0 _S816 = hp_3;
                                    thread float bPdf_0;

#line 2758
                                    float3 _S817 = evalHairBsdf_0(&_S816, woF_2, wiF_2, &bPdf_0);


                                    float _S818 = dist_7 * 0.99900001287460327f;

#line 2761
                                    hContrib_0 = thr_1 * _S817 * col_2 * float3((atten_1 / (_S813 * selPdf_1))) ;

#line 2761
                                    hDir_0 = wi_11;

#line 2761
                                    hTMax_1 = _S818;

#line 2755
                                }
                                else
                                {

#line 2755
                                    hContrib_0 = _S625;

#line 2755
                                    hDir_0 = _S625;

#line 2755
                                    hTMax_1 = 0.0f;

#line 2755
                                }

#line 2755
                                alive_0 = _S815;

#line 2755
                                hTMax_0 = hTMax_1;

#line 2739
                            }
                            else
                            {

#line 2739
                                alive_0 = false;

#line 2739
                                hContrib_0 = _S625;

#line 2739
                                hDir_0 = _S625;

#line 2739
                                hTMax_0 = 0.0f;

#line 2739
                            }

#line 2735
                        }
                        else
                        {

#line 2769
                            uint e_5 = taggedId_2 * 16U;
                            if(((as_type<uint>((kernelContext_56->emitters_0[e_5 + 14U]))) & _S803) != 0U)
                            {
                                float3 a_15 = float3(kernelContext_56->emitters_0[e_5], kernelContext_56->emitters_0[e_5 + 1U], kernelContext_56->emitters_0[e_5 + 2U]);
                                float3 b_10 = float3(kernelContext_56->emitters_0[e_5 + 3U], kernelContext_56->emitters_0[e_5 + 4U], kernelContext_56->emitters_0[e_5 + 5U]);
                                float3 c_16 = float3(kernelContext_56->emitters_0[e_5 + 6U], kernelContext_56->emitters_0[e_5 + 7U], kernelContext_56->emitters_0[e_5 + 8U]);
                                float _S819 = Rng_next_0(&rng_6);

#line 2775
                                float su_2 = sqrt(_S819);
                                float sv_1 = Rng_next_0(&rng_6);


                                float3 toL_4 = a_15 * float3((1.0f - su_2))  + b_10 * float3((su_2 * (1.0f - sv_1)))  + c_16 * float3((su_2 * sv_1))  - hit_1;
                                float d2_2 = dot(toL_4, toL_4);
                                float dist_8 = sqrt(max(d2_2, 9.999999960041972e-13f));
                                float3 wi_12 = toL_4 / float3(dist_8) ;
                                float cosl_2 = abs(dot(normalize(cross(b_10 - a_15, c_16 - a_15)), - wi_12));
                                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_56->emitters_0[e_5 + 15U]);
                                if(cosl_2 > 9.9999997473787516e-05f)
                                {

#line 2785
                                    alive_0 = sp_2 > 0.0f;

#line 2785
                                }
                                else
                                {

#line 2785
                                    alive_0 = false;

#line 2785
                                }

#line 2785
                                if(alive_0)
                                {

                                    float pl_6 = selPdf_1 * d2_2 / (max(kernelContext_56->emitters_0[e_5 + 12U], 9.999999960041972e-13f) * cosl_2);
                                    float3 wiF_3 = float3(dot(wi_12, uAxis_0), dot(wi_12, vAxis_0), dot(wi_12, wAxis_0));

#line 2789
                                    thread HairParams_0 _S820 = hp_3;
                                    thread float bPdf_1;

#line 2790
                                    float3 _S821 = evalHairBsdf_0(&_S820, woF_2, wiF_3, &bPdf_1);

                                    float _S822 = pl_6 * pl_6;


                                    float _S823 = dist_8 * 0.99900001287460327f;

#line 2795
                                    hContrib_0 = thr_1 * _S821 * (float3(kernelContext_56->emitters_0[e_5 + 9U], kernelContext_56->emitters_0[e_5 + 10U], kernelContext_56->emitters_0[e_5 + 11U]) * float3(sp_2) ) * float3((_S822 / max(_S822 + bPdf_1 * bPdf_1, 1.00000000317107685e-30f) / max(pl_6, 1.00000000317107685e-30f))) ;

#line 2795
                                    hDir_0 = wi_12;

#line 2795
                                    hTMax_0 = _S823;

#line 2785
                                }
                                else
                                {

#line 2785
                                    hContrib_0 = _S625;

#line 2785
                                    hDir_0 = _S625;

#line 2785
                                    hTMax_0 = 0.0f;

#line 2785
                                }

#line 2770
                            }
                            else
                            {

#line 2770
                                alive_0 = false;

#line 2770
                                hContrib_0 = _S625;

#line 2770
                                hDir_0 = _S625;

#line 2770
                                hTMax_0 = 0.0f;

#line 2770
                            }

#line 2735
                        }

#line 2732
                    }
                    else
                    {

#line 2732
                        alive_0 = false;

#line 2732
                        hContrib_0 = _S625;

#line 2732
                        hDir_0 = _S625;

#line 2732
                        hTMax_0 = 0.0f;

#line 2732
                    }

#line 2728
                }
                else
                {

#line 2803
                    if(chooseCat_1 < (pTree_1 + pDistant_1))
                    {

#line 2803
                        alive_0 = wDistant_0 > 0.0f;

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
                        float _S824 = Rng_next_0(&rng_6);

#line 2805
                        float _S825 = _S824 * wDistant_0;

#line 2805
                        li_0 = 0U;

#line 2805
                        accW_1 = 0.0f;

                        for(;;)
                        {

#line 2807
                            if(li_0 < _S630)
                            {
                            }
                            else
                            {

#line 2807
                                alive_0 = false;

#line 2807
                                hContrib_0 = _S625;

#line 2807
                                hDir_0 = _S625;

#line 2807
                                hTMax_0 = 0.0f;

#line 2807
                                break;
                            }
                            uint o_17 = li_0 * 20U;
                            if(kernelContext_56->lights_0[o_17] != 1U)
                            {

#line 2810
                                alive_0 = true;

#line 2810
                            }
                            else
                            {

#line 2810
                                alive_0 = (kernelContext_56->lights_0[o_17 + 14U] & _S803) == 0U;

#line 2810
                            }

#line 2810
                            if(alive_0)
                            {

#line 2811
                                li_0 = li_0 + 1U;

#line 2807
                                continue;
                            }



                            float3 col_3 = float3((as_type<float>((kernelContext_56->lights_0[o_17 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_17 + 4U])))) ;
                            float wl_1 = lum_0(col_3);
                            float accW_2 = accW_1 + wl_1;
                            if(_S825 <= accW_2)
                            {

#line 2815
                                _S624 = true;

#line 2815
                            }
                            else
                            {

#line 2815
                                _S624 = (li_0 + 1U) == _S630;

#line 2815
                            }

#line 2815
                            if(_S624)
                            {
                                float3 wi_13 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_17 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_17 + 7U])))));
                                float pPick_0 = pDistant_1 * (wl_1 / max(wDistant_0, 1.00000000317107685e-30f));
                                float3 wiF_4 = float3(dot(wi_13, uAxis_0), dot(wi_13, vAxis_0), dot(wi_13, wAxis_0));

#line 2819
                                thread HairParams_0 _S826 = hp_3;
                                thread float bPdf_2;

#line 2820
                                float3 _S827 = evalHairBsdf_0(&_S826, woF_2, wiF_4, &bPdf_2);



                                float3 _S828 = thr_1 * _S827 * col_3 / float3(max(pPick_0, 1.00000000317107685e-30f)) ;

#line 2824
                                alive_0 = true;

#line 2824
                                hContrib_0 = _S828;

#line 2824
                                hDir_0 = wi_13;

#line 2824
                                hTMax_0 = 1.00000001504746622e+30f;

                                break;
                            }

#line 2826
                            accW_1 = accW_2;

#line 2807
                            li_0 = li_0 + 1U;

#line 2807
                        }

#line 2803
                    }
                    else
                    {

#line 2830
                        if(hasEnv_0)
                        {

#line 2830
                            alive_0 = pEnvCat_1 > 0.0f;

#line 2830
                        }
                        else
                        {

#line 2830
                            alive_0 = false;

#line 2830
                        }

#line 2830
                        if(alive_0)
                        {


                            float _S829 = Rng_next_0(&rng_6);

#line 2834
                            float _S830 = Rng_next_0(&rng_6);

#line 2834
                            float _S831 = Rng_next_0(&rng_6);

#line 2834
                            float _S832 = Rng_next_0(&rng_6);

#line 2832
                            thread float pdfE_1;
                            thread float3 leE_1;

#line 2833
                            float3 _S833 = envSample_0(_S829, _S830, _S831, _S832, &pdfE_1, &leE_1, kernelContext_56);

                            float pl_7 = pEnvCat_1 * pdfE_1;
                            bool _S834 = pl_7 > 9.999999960041972e-13f;

#line 2836
                            if(_S834)
                            {
                                float3 wiF_5 = float3(dot(_S833, uAxis_0), dot(_S833, vAxis_0), dot(_S833, wAxis_0));

#line 2838
                                thread HairParams_0 _S835 = hp_3;
                                thread float bPdf_3;

#line 2839
                                float3 _S836 = evalHairBsdf_0(&_S835, woF_2, wiF_5, &bPdf_3);

                                float _S837 = pl_7 * pl_7;

#line 2841
                                hContrib_0 = thr_1 * _S836 * leE_1 * float3((_S837 / max(_S837 + bPdf_3 * bPdf_3, 1.00000000317107685e-30f) / pl_7)) ;

#line 2841
                                hDir_0 = _S833;

#line 2841
                                hTMax_0 = 1.00000001504746622e+30f;

#line 2836
                            }
                            else
                            {

#line 2836
                                hContrib_0 = _S625;

#line 2836
                                hDir_0 = _S625;

#line 2836
                                hTMax_0 = 0.0f;

#line 2836
                            }

#line 2836
                            alive_0 = _S834;

#line 2830
                        }
                        else
                        {

#line 2830
                            alive_0 = false;

#line 2830
                            hContrib_0 = _S625;

#line 2830
                            hDir_0 = _S625;

#line 2830
                            hTMax_0 = 0.0f;

#line 2830
                        }

#line 2803
                    }

#line 2728
                }

#line 2849
                if(alive_0)
                {

#line 2849
                    alive_0 = any(hContrib_0 > _S790);

#line 2849
                }
                else
                {

#line 2849
                    alive_0 = false;

#line 2849
                }

#line 2849
                if(alive_0)
                {
                    if((dot(hDir_0, envCol_0)) >= 0.0f)
                    {

#line 2851
                        envPickP_0 = 0.00019999999494757503f;

#line 2851
                    }
                    else
                    {

#line 2851
                        envPickP_0 = -0.00019999999494757503f;

#line 2851
                    }

#line 2851
                    float3 hOrg_0 = hit_1 + envCol_0 * float3(envPickP_0) ;
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_6 = hOrg_0;
                        shadowOut_0->tmax_2 = hTMax_0;
                        shadowOut_0->dir_8 = hDir_0;

#line 2857
                        float3 _S838 = clampIndirect_0(depth_7, hContrib_0, kernelContext_56);
                        shadowOut_0->contrib_2 = _S838;

#line 2852
                    }
                    else
                    {

#line 2852
                        float3 _S839 = shadowTransmittance_0(hOrg_0, hDir_0, hTMax_0, kernelContext_56);

#line 2864
                        if(volumesCompiled_0)
                        {

#line 2864
                            alive_0 = kernelContext_56->params_0[int(116)] > 0U;

#line 2864
                        }
                        else
                        {

#line 2864
                            alive_0 = false;

#line 2864
                        }

#line 2864
                        if(alive_0)
                        {

#line 2864
                            alive_0 = any(_S839 > _S790);

#line 2864
                        }
                        else
                        {

#line 2864
                            alive_0 = false;

#line 2864
                        }

#line 2864
                        if(alive_0)
                        {

#line 2865
                            float _S840 = volumeRatioTransmittanceAll_0(sceneExt_9, kernelContext_56->params_0[int(116)], kernelContext_56->params_0[int(117)], hOrg_0, hDir_0, hTMax_0, &(&rng_6)->state_1);

#line 2865
                            sTr_1 = _S839 * float3(_S840) ;

#line 2864
                        }
                        else
                        {

#line 2864
                            sTr_1 = _S839;

#line 2864
                        }


                        if(any(sTr_1 > _S790))
                        {

#line 2867
                            float3 _S841 = clampIndirect_0(depth_7, hContrib_0 * sTr_1, kernelContext_56);

#line 2867
                            Parts_add_0(&st_2->parts_0, depth_7, cls_5, _S841, kernelContext_56);

#line 2867
                        }

#line 2852
                    }

#line 2849
                }

#line 2720
            }

#line 2877
            float _S842 = Rng_next_0(&rng_6);

#line 2877
            float _S843 = Rng_next_0(&rng_6);

#line 2877
            float _S844 = Rng_next_0(&rng_6);

#line 2877
            float _S845 = Rng_next_0(&rng_6);

#line 2877
            thread HairParams_0 _S846 = hp_3;

#line 2874
            thread float hairPdf_0;
            thread float3 hairW_0;
            thread int pSel_3;

#line 2876
            float3 _S847 = sampleHairBsdf_0(&_S846, woF_2, _S842, _S843, _S844, _S845, &hairPdf_0, &hairW_0, &pSel_3);

            float3 wiW_0 = normalize(float3(_S847.x)  * uAxis_0 + float3(_S847.y)  * vAxis_0 + float3(_S847.z)  * wAxis_0);
            float3 thr_3 = thr_1 * hairW_0;

            if(depth_7 >= (kernelContext_56->params_0)[int(82)])
            {
                float pr_2 = clamp(max(thr_3.x, max(thr_3.y, thr_3.z)), 0.05000000074505806f, 0.94999998807907104f);
                float _S848 = Rng_next_0(&rng_6);

#line 2884
                if(_S848 >= pr_2)
                {

#line 2884
                    alive_0 = false;

#line 2884
                    thr_1 = thr_3;


                    break;
                }

#line 2887
                thr_1 = thr_3 / float3(pr_2) ;

#line 2881
            }
            else
            {

#line 2881
                thr_1 = thr_3;

#line 2881
            }

#line 2892
            if((dot(wiW_0, envCol_0)) >= 0.0f)
            {

#line 2892
                envPickP_0 = 0.00019999999494757503f;

#line 2892
            }
            else
            {

#line 2892
                envPickP_0 = -0.00019999999494757503f;

#line 2892
            }

#line 2892
            st_2->org_0 = hit_1 + envCol_0 * float3(envPickP_0) ;
            st_2->dir_0 = wiW_0;
            st_2->thr_0 = thr_1;
            st_2->rng_0 = (&rng_6)->state_1;
            st_2->qPrev_0 = hairPdf_0;
            st_2->misPrev_0 = true;
            if(pSel_3 == int(0))
            {

#line 2898
                cls_5 = 1U;

#line 2898
            }
            else
            {

#line 2898
                cls_5 = 2U;

#line 2898
            }

#line 2898
            st_2->cls_0 = cls_5;
            st_2->prevInst_0 = _S675 + 1U;
            return true;
        }
        if(transmissionCompiled_0)
        {

#line 2902
            hTMax_0 = kernelContext_56->materials_0[mi_3 + 21U];

#line 2902
        }
        else
        {

#line 2902
            hTMax_0 = 0.0f;

#line 2902
        }
        if(transmissionCompiled_0)
        {

#line 2903
            _S738 = hTMax_0 > 0.0f;

#line 2903
        }
        else
        {

#line 2903
            _S738 = false;

#line 2903
        }

#line 2903
        if(_S738)
        {

#line 2903
            _S739 = wB_0 > 0.0f;

#line 2903
        }
        else
        {

#line 2903
            _S739 = false;

#line 2903
        }

#line 2903
        float lambda_2;

#line 2903
        if(_S739)
        {

#line 2909
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_56->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_4 = thr_1 * spectralWeight_0(lambda_3);

#line 2914
                hTMax_1 = lambda_3;

#line 2914
                hContrib_0 = thr_4;

#line 2909
            }
            else
            {

#line 2909
                hTMax_1 = lambda_1;

#line 2909
                hContrib_0 = thr_1;

#line 2909
            }

#line 2001
            float _S849 = hTMax_1;

#line 2001
            hTMax_1 = dispersiveIor_0(ior_4, hTMax_0, hTMax_1);

#line 2001
            lambda_2 = _S849;

#line 2903
        }
        else
        {

#line 2903
            hTMax_1 = ior_4;

#line 2903
            lambda_2 = lambda_1;

#line 2903
            hContrib_0 = thr_1;

#line 2903
        }

#line 2920
        if(_S714)
        {

#line 2920
            _S740 = st_2->gi_0;

#line 2920
        }
        else
        {

#line 2920
            _S740 = false;

#line 2920
        }

#line 2920
        if(_S740)
        {

#line 2920
            _S741 = wB_0 > 0.0f;

#line 2920
        }
        else
        {

#line 2920
            _S741 = false;

#line 2920
        }

#line 2920
        if(_S741)
        {

#line 2921
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2920
        }

        float _S850 = max(rough_2 * rough_2, 0.0010000000474974513f);

#line 2922
        float eta_4;
        if(outside_1)
        {

#line 2923
            eta_4 = hTMax_1;

#line 2923
        }
        else
        {

#line 2923
            eta_4 = 1.0f / hTMax_1;

#line 2923
        }

#line 2923
        float sss_0;

        if(sssCompiled_0)
        {

#line 2925
            sss_0 = clamp(kernelContext_56->materials_0[mi_3 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2925
        }
        else
        {

#line 2925
            sss_0 = 0.0f;

#line 2925
        }
        if(sssCompiled_0)
        {

#line 2926
            hDir_0 = float3(kernelContext_56->materials_0[mi_3 + 25U], kernelContext_56->materials_0[mi_3 + 26U], kernelContext_56->materials_0[mi_3 + 27U]);

#line 2926
        }
        else
        {

#line 2926
            hDir_0 = _S625;

#line 2926
        }
        float _S851 = max(hDir_0.x, max(hDir_0.y, hDir_0.z));
        if(sssCompiled_0)
        {

#line 2928
            _S742 = outside_1;

#line 2928
        }
        else
        {

#line 2928
            _S742 = false;

#line 2928
        }

#line 2928
        if(_S742)
        {

#line 2928
            _S743 = sss_0 > 0.0010000000474974513f;

#line 2928
        }
        else
        {

#line 2928
            _S743 = false;

#line 2928
        }

#line 2928
        if(_S743)
        {

#line 2928
            _S744 = _S851 > 9.9999997473787516e-06f;

#line 2928
        }
        else
        {

#line 2928
            _S744 = false;

#line 2928
        }

#line 2928
        if(_S744)
        {

#line 2928
            _S745 = metallic_5 < 0.99900001287460327f;

#line 2928
        }
        else
        {

#line 2928
            _S745 = false;

#line 2928
        }

#line 2928
        if(_S745)
        {

#line 2928
            useRwSss_0 = wB_0 < 0.99900001287460327f;

#line 2928
        }
        else
        {

#line 2928
            useRwSss_0 = false;

#line 2928
        }

#line 2928
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2929
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2929
        }
        else
        {

#line 2929
            sssEff_0 = 0.0f;

#line 2929
        }

        thread float3 T_2;

#line 2931
        thread float3 B_2;


        if(layeredBsdfCompiled_0)
        {

#line 2934
            _S746 = aniso_0 > 9.9999997473787516e-05f;

#line 2934
        }
        else
        {

#line 2934
            _S746 = false;

#line 2934
        }

#line 2934
        float alphaX_1;

#line 2934
        float2 qLobe_0;

#line 2934
        if(_S746)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_20 * float3(dot(n_20, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S852 = normalize(tg_4);

#line 2941
                    T_2 = _S852;
                    B_2 = cross(n_20, _S852);

#line 2939
                }
                else
                {

#line 2946
                    basis_0(n_20, &T_2, &B_2);

#line 2939
                }

#line 2936
            }
            else
            {

#line 2951
                basis_0(n_20, &T_2, &B_2);

#line 2936
            }

#line 2953
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S853 = float2(cs_1, sn_0);
            if(k_8 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S854 = mapDir_1.x;

#line 2963
                    float _S855 = mapDir_1.y;

#line 2963
                    qLobe_0 = float2(cs_1 * _S854 - sn_0 * _S855, sn_0 * _S854 + cs_1 * _S855);

#line 2960
                }
                else
                {

#line 2960
                    qLobe_0 = _S853;

#line 2960
                }

#line 2960
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2956
            }
            else
            {

#line 2956
                qLobe_0 = _S853;

#line 2956
                alphaX_1 = aniso_0;

#line 2956
            }

#line 2967
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_20, tRot_0);

#line 2969
            alphaX_1 = max(mix(_S850, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2934
        }
        else
        {

#line 2975
            basis_0(n_20, &T_2, &B_2);

#line 2975
            alphaX_1 = _S850;

#line 2934
        }

#line 2977
        float _S856 = max(dot(wo_2, n_20), 9.9999997473787516e-05f);

#line 2977
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S856);
        float fSel_1 = fresnelDielectric_0(_S856, hTMax_1);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_5 = albedo_6;
        (&surf_3)->metallic_4 = metallic_5;
        (&surf_3)->alpha_5 = _S850;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S850;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_3 = hTMax_1;
        (&surf_3)->eta_3 = eta_4;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S850 * _S850));
        if(kernelContext_56->params_0[int(29)] != 0U)
        {

#line 2990
            _S747 = wB_0 < 1.0f;

#line 2990
        }
        else
        {

#line 2990
            _S747 = false;

#line 2990
        }

#line 2990
        float _S857;
        if(_S747)
        {

#line 2991
            float _S858 = ggxAlbedo_0(_S856, alphaEff_0, kernelContext_56);

#line 2991
            _S857 = fSel_1 * _S858;

#line 2991
        }
        else
        {

#line 2991
            _S857 = fSel_1;

#line 2991
        }

#line 2990
        (&surf_3)->fSelEval_0 = _S857;

#line 2995
        (&surf_3)->tComp_0 = 1.0f;
        if(transmissionCompiled_0)
        {

#line 2996
            _S748 = kernelContext_56->params_0[int(29)] != 0U;

#line 2996
        }
        else
        {

#line 2996
            _S748 = false;

#line 2996
        }

#line 2996
        bool _S859;

#line 2996
        if(_S748)
        {

#line 2996
            _S859 = wB_0 > 0.0f;

#line 2996
        }
        else
        {

#line 2996
            _S859 = false;

#line 2996
        }

#line 2996
        bool _S860;

#line 2996
        if(_S859)
        {

#line 2996
            _S860 = rough_2 > 0.0f;

#line 2996
        }
        else
        {

#line 2996
            _S860 = false;

#line 2996
        }

#line 2996
        if(_S860)
        {

#line 2996
            float _S861 = dielectricAlbedo_0(_S856, rough_2, hTMax_1, outside_1, kernelContext_56);
            (&surf_3)->tComp_0 = 1.0f / max(_S861, 0.10000000149011612f);

#line 2996
        }

#line 2996
        bool _S862;

#line 2996
        bool _S863;

#line 2996
        bool _S864;

#line 2996
        float coatF_0;

#line 2996
        float aoIndirect_0;

#line 2996
        float transmission_2;

#line 2996
        float pSssBranch_0;

#line 2996
        float fSel_2;

#line 2996
        float3 p_41;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 3002
                coatF_0 = clamp(kernelContext_56->materials_0[mi_3 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 3002
            }
            else
            {

#line 3002
                coatF_0 = 0.0f;

#line 3002
            }

#line 3002
            (&surf_3)->coat_1 = coatF_0;
            float coatR_0 = clamp(kernelContext_56->materials_0[mi_3 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S856, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_56->params_0[int(29)] != 0U)
            {

#line 3007
                _S862 = ((&surf_3)->coat_1) > 0.0f;

#line 3007
            }
            else
            {

#line 3007
                _S862 = false;

#line 3007
            }
            if(_S862)
            {

#line 3008
                float _S865 = ggxAlbedo_0(_S856, (&surf_3)->coatAlpha_0, kernelContext_56);

#line 3008
                aoIndirect_0 = (&surf_3)->coatP_0 * _S865;

#line 3008
            }
            else
            {

#line 3008
                aoIndirect_0 = (&surf_3)->coatP_0;

#line 3008
            }

#line 3007
            (&surf_3)->coatAtten_0 = aoIndirect_0;


            if(outside_1)
            {

#line 3010
                p_41 = float3(kernelContext_56->materials_0[mi_3 + 18U], kernelContext_56->materials_0[mi_3 + 19U], kernelContext_56->materials_0[mi_3 + 20U]) * texSheenColMul_0;

#line 3010
            }
            else
            {

#line 3010
                p_41 = _S625;

#line 3010
            }

#line 3010
            (&surf_3)->sheenColor_0 = p_41;
            float _S866 = max(p_41.x, max(p_41.y, p_41.z));
            float _S867 = max(kernelContext_56->materials_0[mi_3 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S867 * _S867;
            if(_S866 > 0.0f)
            {

#line 3014
                float _S868 = sheenAlbedo_0(_S856, _S867, kernelContext_56);

#line 3014
                transmission_2 = _S866 * _S868;

#line 3014
            }
            else
            {

#line 3014
                transmission_2 = 0.0f;

#line 3014
            }

#line 3014
            (&surf_3)->sheenP_0 = transmission_2;
            if(outside_1)
            {

#line 3015
                pSssBranch_0 = clamp(kernelContext_56->materials_0[mi_3 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 3015
            }
            else
            {

#line 3015
                pSssBranch_0 = 0.0f;

#line 3015
            }

#line 3015
            (&surf_3)->iridescence_0 = pSssBranch_0;
            (&surf_3)->iridescenceIor_0 = max(kernelContext_56->materials_0[mi_3 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_56->materials_0[mi_3 + 44U], kernelContext_56->materials_0[mi_3 + 45U], texIridThickVal_0);
            if(pSssBranch_0 > 0.0f)
            {

#line 3018
                _S863 = metallic_5 < 1.0f;

#line 3018
            }
            else
            {

#line 3018
                _S863 = false;

#line 3018
            }

#line 3018
            if(_S863)
            {

#line 3018
                _S864 = wB_0 < 1.0f;

#line 3018
            }
            else
            {

#line 3018
                _S864 = false;

#line 3018
            }

#line 3018
            if(_S864)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S856, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 0.0f, albedo_6);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_56->params_0[int(29)] != 0U)
                {

#line 3024
                    float _S869 = ggxAlbedo_0(_S856, alphaEff_0, kernelContext_56);

#line 3024
                    fSel_2 = fSel_3 * _S869;

#line 3024
                }
                else
                {

#line 3024
                    fSel_2 = fSel_3;

#line 3024
                }

#line 3024
                (&surf_3)->fSelEval_0 = fSel_2;

#line 3024
                fSel_2 = fSel_3;

#line 3018
            }
            else
            {

#line 3018
                fSel_2 = fSel_1;

#line 3018
            }

#line 3018
            coatF_0 = coatF_1;

#line 2999
        }
        else
        {

#line 3029
            (&surf_3)->coat_1 = 0.0f;
            (&surf_3)->coatAlpha_0 = 1.0f;
            (&surf_3)->coatP_0 = 0.0f;
            (&surf_3)->coatAtten_0 = 0.0f;
            (&surf_3)->sheenColor_0 = _S625;
            (&surf_3)->sheenAlpha_0 = 1.0f;
            (&surf_3)->sheenP_0 = 0.0f;
            (&surf_3)->iridescence_0 = 0.0f;
            (&surf_3)->iridescenceIor_0 = 1.2999999523162842f;
            (&surf_3)->iridescenceThickness_0 = 0.0f;

#line 3038
            fSel_2 = fSel_1;

#line 3038
            coatF_0 = 0.039999999105930328f;

#line 2999
        }

#line 3043
        bool _S870 = depth_7 >= 1U;

#line 3043
        if(_S870)
        {

#line 3043
            aoIndirect_0 = occlFactor_0;

#line 3043
        }
        else
        {

#line 3043
            aoIndirect_0 = 1.0f;

#line 3043
        }

#line 3050
        if(sssCompiled_0)
        {

#line 3050
            _S862 = sssEff_0 > 0.0f;

#line 3050
        }
        else
        {

#line 3050
            _S862 = false;

#line 3050
        }

#line 3050
        float diffSurfaceShare_0;

#line 3050
        float neeSurfaceScale_0;

#line 3050
        float fSel_4;

#line 3050
        float3 woL_8;

#line 3050
        float3 ng_2;

#line 3050
        float3 hit_2;

#line 3050
        float3 thr_5;

#line 3050
        if(_S862)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_5) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S871 = Rng_next_0(&rng_6);

#line 3054
            if(_S871 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 3056
                thread float3 ngExit_1;

#line 3056
                thread float3 nExit_1;

#line 3056
                thread float3 rwThr_1;

#line 3056
                bool _S872 = randomWalkSss_0(_S675, hit_1, envCol_0, albedo_6, hDir_0, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_56);
                if(!_S872)
                {

#line 3057
                    lambda_1 = lambda_2;

#line 3057
                    alive_0 = false;

#line 3057
                    thr_1 = hContrib_0;
                    break;
                }

                n_20 = nExit_1;
                float3 _S873 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S874 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_6 = hContrib_0 * rwThr_1;
                albedo_6 = _S733;
                metallic_5 = 0.0f;


                (&surf_3)->albedo_5 = _S733;
                (&surf_3)->metallic_4 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_1 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S625;
                (&surf_3)->iridescence_0 = 0.0f;

#line 3080
                transmission_2 = 0.0f;

#line 3080
                p_41 = _S873;

#line 3080
                woL_8 = _S874;

#line 3080
                pSssBranch_0 = 0.0f;

#line 3080
                diffSurfaceShare_0 = aoIndirect_0;

#line 3080
                neeSurfaceScale_0 = 1.0f;

#line 3080
                ng_2 = ngExit_1;

#line 3080
                hit_2 = pExit_1;

#line 3080
                fSel_4 = 0.0f;

#line 3080
                thr_5 = thr_6;

#line 3054
            }
            else
            {

#line 3085
                float _S875 = 1.0f - sssEff_0;
                float _S876 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 3086
                transmission_2 = wB_0;

#line 3086
                p_41 = p_40;

#line 3086
                woL_8 = woL_7;

#line 3086
                pSssBranch_0 = pSssBranch_1;

#line 3086
                diffSurfaceShare_0 = _S875;

#line 3086
                neeSurfaceScale_0 = _S876;

#line 3086
                ng_2 = envCol_0;

#line 3086
                hit_2 = hit_1;

#line 3086
                fSel_4 = fSel_2;

#line 3086
                thr_5 = hContrib_0;

#line 3054
            }

#line 3050
        }
        else
        {

#line 3050
            transmission_2 = wB_0;

#line 3050
            p_41 = p_40;

#line 3050
            woL_8 = woL_7;

#line 3050
            pSssBranch_0 = 0.0f;

#line 3050
            diffSurfaceShare_0 = aoIndirect_0;

#line 3050
            neeSurfaceScale_0 = 1.0f;

#line 3050
            ng_2 = envCol_0;

#line 3050
            hit_2 = hit_1;

#line 3050
            fSel_4 = fSel_2;

#line 3050
            thr_5 = hContrib_0;

#line 3050
        }

#line 3092
        if(nrcCompiled_0)
        {

#line 3092
            _S863 = kernelContext_56->params_0[int(44)] != 0U;

#line 3092
        }
        else
        {

#line 3092
            _S863 = false;

#line 3092
        }

#line 3092
        if(_S863)
        {

#line 3092
            _S864 = _S714;

#line 3092
        }
        else
        {

#line 3092
            _S864 = false;

#line 3092
        }

#line 3092
        bool _S877;

#line 3092
        if(_S864)
        {

#line 3092
            _S877 = cls_5 == 0U;

#line 3092
        }
        else
        {

#line 3092
            _S877 = false;

#line 3092
        }

#line 3092
        bool _S878;

#line 3092
        if(_S877)
        {

#line 3092
            _S878 = !st_2->gi_0;

#line 3092
        }
        else
        {

#line 3092
            _S878 = false;

#line 3092
        }

#line 3092
        bool _S879;

#line 3092
        if(_S878)
        {

#line 3092
            bool _S880 = nrcFallback_0(pixel_10, kernelContext_56);

#line 3092
            _S879 = !_S880;

#line 3092
        }
        else
        {

#line 3092
            _S879 = false;

#line 3092
        }

#line 3092
        bool _S881;
        if(_S879)
        {

#line 3093
            _S881 = metallic_5 == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S881 = false;

#line 3093
        }

#line 3093
        bool _S882;

#line 3093
        if(_S881)
        {

#line 3093
            _S882 = transmission_2 == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S882 = false;

#line 3093
        }

#line 3093
        bool _S883;

#line 3093
        if(_S882)
        {

#line 3093
            _S883 = ((&surf_3)->coat_1) == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S883 = false;

#line 3093
        }

#line 3093
        bool _S884;

#line 3093
        if(_S883)
        {

#line 3093
            _S884 = ((&surf_3)->sheenP_0) == 0.0f;

#line 3093
        }
        else
        {

#line 3093
            _S884 = false;

#line 3093
        }

#line 3093
        bool nrcCut_0;

#line 3093
        if(_S884)
        {

#line 3093
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 3093
        }
        else
        {

#line 3093
            nrcCut_0 = false;

#line 3093
        }

#line 3093
        bool _S885;

#line 3099
        if(restirCompiled_0)
        {

#line 3099
            _S885 = _S677;

#line 3099
        }
        else
        {

#line 3099
            _S885 = false;

#line 3099
        }

#line 3099
        bool _S886;

#line 3099
        if(_S885)
        {

#line 3099
            _S886 = kernelContext_56->params_0[int(36)] != 0U;

#line 3099
        }
        else
        {

#line 3099
            _S886 = false;

#line 3099
        }

#line 3099
        bool _S887;

#line 3099
        bool _S888;

#line 3099
        bool _S889;

#line 3099
        bool suits_0;

#line 3099
        bool _S890;

#line 3099
        bool reDI_0;

#line 3099
        bool _S891;

#line 3099
        bool hasGuideCell_0;

#line 3099
        float camDepth_0;

#line 3099
        if(_S886)
        {
            uint objMat_5 = packObjMat_0(_S675 + 1U, kernelContext_56->instances_0[_S728] + 1U);

#line 3101
            float _S892 = pf_0(11U, kernelContext_56);

#line 3101
            float _S893 = pf_0(15U, kernelContext_56);

#line 3101
            float _S894 = pf_0(19U, kernelContext_56);
            float3 camOrg_0 = float3(_S892, _S893, _S894);

#line 3102
            float _S895 = pf_0(10U, kernelContext_56);

#line 3102
            float _S896 = pf_0(14U, kernelContext_56);

#line 3102
            float _S897 = pf_0(18U, kernelContext_56);

            float _S898 = max(dot(p_41 - camOrg_0, - float3(_S895, _S896, _S897)), 0.0f);

#line 3104
            float _S899 = pf_0(3U, kernelContext_56);
            if(_S899 == 0.0f)
            {

#line 3105
                _S887 = transmission_2 == 0.0f;

#line 3105
            }
            else
            {

#line 3105
                _S887 = false;

#line 3105
            }

#line 3105
            if(_S887)
            {

#line 3105
                _S888 = sssEff_0 <= 0.0099999997764825821f;

#line 3105
            }
            else
            {

#line 3105
                _S888 = false;

#line 3105
            }

#line 3105
            if(_S888)
            {

#line 3105
                _S889 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 3105
            }
            else
            {

#line 3105
                _S889 = false;

#line 3105
            }
            if(_S889)
            {

#line 3106
                if(((&surf_3)->coat_1) == 0.0f)
                {

#line 3106
                    suits_0 = true;

#line 3106
                }
                else
                {

#line 3106
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 3106
                }

#line 3106
            }
            else
            {

#line 3106
                suits_0 = false;

#line 3106
            }
            if(suits_0)
            {

#line 3107
                _S890 = (kernelContext_56->params_0[int(36)] & 1U) != 0U;

#line 3107
            }
            else
            {

#line 3107
                _S890 = false;

#line 3107
            }

#line 3107
            if(_S890)
            {

#line 3107
                reDI_0 = emitterCount_1 > 0U;

#line 3107
            }
            else
            {

#line 3107
                reDI_0 = false;

#line 3107
            }

            if(suits_0)
            {

#line 3109
                _S891 = (kernelContext_56->params_0[int(36)] & 2U) != 0U;

#line 3109
            }
            else
            {

#line 3109
                _S891 = false;

#line 3109
            }

#line 3109
            if(_S891)
            {

#line 3109
                hasGuideCell_0 = !alive_0;

#line 3109
            }
            else
            {

#line 3109
                hasGuideCell_0 = false;

#line 3109
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = hasGuideCell_0;
            if(suits_0)
            {

#line 3112
                restirGbuffer_0(pixel_10, p_41, n_20, _S898, (&surf_3)->alpha_5, objMat_5, kernelContext_56);


                if(hasGuideCell_0)
                {

#line 3115
                    thread Surface_0 _S900 = surf_3;

#line 3115
                    restirGIPrepare_0(pixel_10, objMat_5, p_41, n_20, _S898, &_S900, T_2, B_2, woL_8, &rng_6, kernelContext_56);

#line 3115
                }

#line 3112
            }
            else
            {

#line 3112
                restirClear_0(pixel_10, kernelContext_56);

#line 3112
            }

#line 3112
            objMat_4 = objMat_5;

#line 3112
            camDepth_0 = _S898;

#line 3099
        }
        else
        {

#line 3099
            reDI_0 = false;

#line 3099
            objMat_4 = 0U;

#line 3099
            camDepth_0 = 0.0f;

#line 3099
        }

#line 3122
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_56->params_0[int(43)] * 1759714724U);

#line 3122
        uint _S901 = recvMask_0(_S675, kernelContext_56);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_56->params_0[int(114)] & 1U) != 0U)
        {

#line 3129
            if(sssCompiled_0)
            {

#line 3129
                _S887 = pSssBranch_0 > 0.0f;

#line 3129
            }
            else
            {

#line 3129
                _S887 = false;

#line 3129
            }

#line 3129
            _S887 = !_S887;

#line 3129
        }
        else
        {

#line 3129
            _S887 = false;

#line 3129
        }
        if(_S887)
        {

#line 3130
            _S888 = metallic_5 < 0.80000001192092896f;

#line 3130
        }
        else
        {

#line 3130
            _S888 = false;

#line 3130
        }
        if(_S888)
        {

#line 3131
            _S889 = transmission_2 < 0.5f;

#line 3131
        }
        else
        {

#line 3131
            _S889 = false;

#line 3131
        }
        if(_S889)
        {

#line 3132
            suits_0 = rough_2 > 0.25f;

#line 3132
        }
        else
        {

#line 3132
            suits_0 = false;

#line 3132
        }
        if(suits_0)
        {

#line 3133
            _S890 = ((&surf_3)->coat_1) == 0.0f;

#line 3133
        }
        else
        {

#line 3133
            _S890 = false;

#line 3133
        }
        if(_S890)
        {

#line 3134
            _S891 = ((&surf_3)->sheenP_0) == 0.0f;

#line 3134
        }
        else
        {

#line 3134
            _S891 = false;

#line 3134
        }

#line 3128
        if(_S891)
        {

#line 3136
            uint readHalf_1 = (kernelContext_56->params_0[int(114)] >> 1U) & 1U;

#line 3136
            float _S902 = pf_0(115U, kernelContext_56);
            bool _S903 = guideLookup_0(guideGrid_1, readHalf_1, p_41, _S902, &gCellBase_0, &gTotalW_0);

#line 3137
            hasGuideCell_0 = _S903;

#line 3128
        }
        else
        {

#line 3128
            hasGuideCell_0 = false;

#line 3128
        }

#line 3128
        bool _S904;

#line 3140
        if(!alive_0)
        {

#line 3140
            _S904 = !reDI_0;

#line 3140
        }
        else
        {

#line 3140
            _S904 = false;

#line 3140
        }

#line 3140
        bool _S905;

#line 3140
        bool guidedUsed_0;

#line 3140
        bool refracted_0;

#line 3140
        bool _S906;

#line 3140
        bool ok_0;

#line 3140
        bool ok_1;

#line 3140
        bool refracted_1;

#line 3140
        bool haveShadow_0;

#line 3140
        bool _S907;

#line 3140
        float qFinal_0;

#line 3140
        float3 w_16;

#line 3140
        float3 wiL_7;

#line 3140
        float3 w_17;

#line 3140
        float3 sDir_0;

#line 3140
        uint lobeCls_0;

#line 3140
        uint cls_6;

#line 3140
        if(_S904)
        {


            uint treeNodes_1 = kernelContext_56->params_0[int(111)];
            uint distantCount_2 = kernelContext_56->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_20);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 3148
                _S905 = transmission_2 > 0.0f;

#line 3148
            }
            else
            {

#line 3148
                _S905 = false;

#line 3148
            }

#line 3148
            if(_S905)
            {

#line 3148
                guidedUsed_0 = metallic_5 < 1.0f;

#line 3148
            }
            else
            {

#line 3148
                guidedUsed_0 = false;

#line 3148
            }

#line 3148
            if(guidedUsed_0)
            {

#line 3148
                refracted_0 = _S850 >= 0.0020000000949949026f;

#line 3148
            }
            else
            {

#line 3148
                refracted_0 = false;

#line 3148
            }
            uint treeBase_5 = 2U * emitterCount_1;

            if(treeNodes_1 > 0U)
            {

#line 3151
                float _S908 = lightTreeImportance_0(treeBase_5, 0U, p_41, nTree_0, refracted_0, kernelContext_56);

#line 3151
                qFinal_0 = _S908;

#line 3151
            }
            else
            {

#line 3151
                qFinal_0 = 0.0f;

#line 3151
            }

            if(distantCount_2 > 0U)
            {

#line 3153
                li_0 = 0U;

#line 3153
                wDistant_0 = 0.0f;

                for(;;)
                {

#line 3155
                    if(li_0 < _S630)
                    {
                    }
                    else
                    {

#line 3155
                        break;
                    }
                    uint o_18 = li_0 * 20U;
                    if(kernelContext_56->lights_0[o_18] != 1U)
                    {

#line 3158
                        _S906 = true;

#line 3158
                    }
                    else
                    {

#line 3158
                        _S906 = (kernelContext_56->lights_0[o_18 + 14U] & _S901) == 0U;

#line 3158
                    }

#line 3158
                    if(_S906)
                    {

#line 3159
                        li_0 = li_0 + 1U;

#line 3155
                        continue;
                    }



                    float3 col_4 = float3((as_type<float>((kernelContext_56->lights_0[o_18 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_18 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_18 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_18 + 7U])))));
                    if(refracted_0)
                    {

#line 3162
                        wEnv_0 = max(abs(dot(n_20, dWi_0)), 0.10000000149011612f);

#line 3162
                    }
                    else
                    {

#line 3162
                        wEnv_0 = max(dot(n_20, dWi_0), 0.0f);

#line 3162
                    }

#line 3162
                    wDistant_0 = wDistant_0 + lum_0(col_4) * wEnv_0;

#line 3155
                    li_0 = li_0 + 1U;

#line 3155
                }

#line 3153
            }
            else
            {

#line 3153
                wDistant_0 = 0.0f;

#line 3153
            }

#line 3166
            if(hasEnv_0)
            {

#line 3166
                float _S909 = pf_0(112U, kernelContext_56);

#line 3166
                wEnv_0 = max(_S909, 9.9999997473787516e-05f);

#line 3166
            }
            else
            {

#line 3166
                wEnv_0 = 0.0f;

#line 3166
            }

            float wSum_2 = qFinal_0 + wDistant_0 + wEnv_0;



            bool _S910 = wSum_2 > 0.0f;

#line 3172
            if(_S910)
            {
                float pTree_3 = qFinal_0 / wSum_2;
                float pDistant_3 = wDistant_0 / wSum_2;
                float pEnvCat_3 = wEnv_0 / wSum_2;

                bool _S911 = qFinal_0 > 0.0f;

#line 3178
                if(_S911)
                {

#line 3178
                    li_0 = 1U;

#line 3178
                }
                else
                {

#line 3178
                    li_0 = 0U;

#line 3178
                }

#line 3178
                bool _S912 = wDistant_0 > 0.0f;

#line 3178
                if(_S912)
                {

#line 3178
                    lobeCls_0 = 1U;

#line 3178
                }
                else
                {

#line 3178
                    lobeCls_0 = 0U;

#line 3178
                }

#line 3178
                uint _S913 = li_0 + lobeCls_0;

#line 3178
                bool _S914 = wEnv_0 > 0.0f;

#line 3178
                if(_S914)
                {

#line 3178
                    cls_6 = 1U;

#line 3178
                }
                else
                {

#line 3178
                    cls_6 = 0U;

#line 3178
                }

#line 3178
                uint nActive_2 = _S913 + cls_6;
                if(nActive_2 > 1U)
                {

                    float freeMass_2 = 1.0f - 0.15000000596046448f * float(nActive_2);
                    if(_S911)
                    {

#line 3183
                        pTree_1 = 0.15000000596046448f + freeMass_2 * pTree_3;

#line 3183
                    }
                    else
                    {

#line 3183
                        pTree_1 = 0.0f;

#line 3183
                    }
                    if(_S912)
                    {

#line 3184
                        pEnvCat_1 = 0.15000000596046448f + freeMass_2 * pDistant_3;

#line 3184
                    }
                    else
                    {

#line 3184
                        pEnvCat_1 = 0.0f;

#line 3184
                    }
                    if(_S914)
                    {

#line 3185
                        pDistant_1 = 0.15000000596046448f + freeMass_2 * pEnvCat_3;

#line 3185
                    }
                    else
                    {

#line 3185
                        pDistant_1 = 0.0f;

#line 3185
                    }

#line 3184
                    float _S915 = pEnvCat_1;

#line 3184
                    pEnvCat_1 = pDistant_1;

#line 3184
                    pDistant_1 = _S915;

#line 3179
                }
                else
                {

#line 3179
                    pTree_1 = pTree_3;

#line 3179
                    pEnvCat_1 = pEnvCat_3;

#line 3179
                    pDistant_1 = pDistant_3;

#line 3179
                }

#line 3172
            }
            else
            {

#line 3172
                pTree_1 = 0.0f;

#line 3172
                pEnvCat_1 = 0.0f;

#line 3172
                pDistant_1 = 0.0f;

#line 3172
            }

#line 3188
            st_2->prevN_0 = packedN_0;
            st_2->prevPTree_0 = pTree_1;
            st_2->prevPEnv_0 = pEnvCat_1;
            st_2->prevTransmissive_0 = refracted_0;

            if(_S910)
            {
                float chooseCat_2 = Rng_next_0(&rng_6);

#line 3195
                float dist_9;

#line 3195
                float sTMax_0;

#line 3195
                uint sCls_0;

#line 3203
                if(chooseCat_2 < pTree_1)
                {
                    float ue_1 = Rng_next_0(&rng_6);
                    thread uint taggedId_3 = 0U;
                    thread float leafPdf_2 = 0.0f;

#line 3207
                    bool _S916 = lightTreeSample_0(treeBase_5, p_41, nTree_0, refracted_0, ue_1, &taggedId_3, &leafPdf_2, kernelContext_56);
                    if(_S916)
                    {

#line 3208
                        _S906 = leafPdf_2 > 0.0f;

#line 3208
                    }
                    else
                    {

#line 3208
                        _S906 = false;

#line 3208
                    }

#line 3208
                    if(_S906)
                    {
                        float selPdf_2 = pTree_1 * leafPdf_2;
                        if((taggedId_3 & 2147483648U) != 0U)
                        {


                            uint o_19 = (taggedId_3 & 2147483647U) * 20U;
                            if((kernelContext_56->lights_0[o_19 + 14U] & _S901) != 0U)
                            {
                                float3 col_5 = float3((as_type<float>((kernelContext_56->lights_0[o_19 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_19 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_56->lights_0[o_19 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 7U]))));
                                float lRadius_1 = (as_type<float>((kernelContext_56->lights_0[o_19 + 16U])));
                                float3 toL_5 = vec_0 - p_41;
                                float _S917 = max(dot(toL_5, toL_5), 9.99999993922529029e-09f);
                                float dist_10 = sqrt(_S917);
                                float3 wi_14 = toL_5 / float3(dist_10) ;
                                if(lRadius_1 > 9.9999997473787516e-06f)
                                {

#line 3225
                                    ok_0 = dist_10 > lRadius_1;

#line 3225
                                }
                                else
                                {

#line 3225
                                    ok_0 = false;

#line 3225
                                }

#line 3225
                                if(ok_0)
                                {
                                    float _S918 = Rng_next_0(&rng_6);

#line 3227
                                    float r_13 = lRadius_1 * sqrt(_S918);
                                    float _S919 = Rng_next_0(&rng_6);

#line 3228
                                    float phi_11 = 6.2831854820251465f * _S919;
                                    thread float3 lt_1;

#line 3229
                                    thread float3 lb_1;
                                    basis_0(wi_14, &lt_1, &lb_1);

                                    float3 toS_0 = vec_0 + (lt_1 * float3(cos(phi_11))  + lb_1 * float3(sin(phi_11)) ) * float3(r_13)  - p_41;

                                    float dist_11 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 3234
                                    sTr_1 = toS_0 / float3(dist_11) ;

#line 3234
                                    dist_9 = dist_11;

#line 3225
                                }
                                else
                                {

#line 3225
                                    sTr_1 = wi_14;

#line 3225
                                    dist_9 = dist_10;

#line 3225
                                }

#line 3237
                                float3 li_1 = col_5 / float3((_S917 * selPdf_2)) ;
                                uint _S920 = o_19 + 15U;

#line 3238
                                if(kernelContext_56->lights_0[_S920] != 0U)
                                {

#line 3238
                                    float _S921 = iesFactor_0(kernelContext_56->lights_0[_S920] - 1U, - sTr_1, kernelContext_56);

#line 3238
                                    w_16 = li_1 * float3(_S921) ;

#line 3238
                                }
                                else
                                {

#line 3238
                                    w_16 = li_1;

#line 3238
                                }

                                if(kernelContext_56->lights_0[o_19] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_56->lights_0[o_19 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_19 + 10U])))), - sTr_1) * (as_type<float>((kernelContext_56->lights_0[o_19 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_19 + 12U]))));

#line 3243
                                    wiL_7 = w_16 * float3((att_0 * att_0)) ;

#line 3240
                                }
                                else
                                {

#line 3240
                                    wiL_7 = w_16;

#line 3240
                                }

#line 3246
                                float c_17 = dot(n_20, sTr_1);

#line 3246
                                float3 sContrib_0;
                                if(c_17 > 0.0f)
                                {
                                    float3 _S922 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_17);

#line 3249
                                    thread Surface_0 _S923 = surf_3;

#line 3249
                                    Lobes_0 _S924 = evalLobes_0(&_S923, woL_8, _S922, kernelContext_56);

#line 3249
                                    thread Lobes_0 l_5 = _S924;
                                    float3 _S925 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3250
                                    (&l_5)->diffuse_0 = _S925;
                                    float3 contrib_3 = thr_5 * (_S925 + (&l_5)->specular_1) * wiL_7 * float3(neeSurfaceScale_0) ;
                                    bool _S926 = any(contrib_3 > _S790);

#line 3252
                                    if(_S926)
                                    {



                                        float _S927 = dist_9 - 0.0010000000474974513f;

#line 3257
                                        sDir_0 = sTr_1;

#line 3257
                                        sTMax_0 = _S927;

#line 3257
                                        w_17 = contrib_3;

#line 3252
                                    }
                                    else
                                    {

#line 3252
                                        sDir_0 = _S625;

#line 3252
                                        sTMax_0 = 0.0f;

#line 3252
                                        w_17 = _S625;

#line 3252
                                    }

#line 3200
                                    float3 _S928 = w_17;

#line 3200
                                    ok_1 = _S926;

#line 3200
                                    w_17 = p_41;

#line 3200
                                    sContrib_0 = _S928;

#line 3200
                                    sCls_0 = cls_5;

#line 3247
                                }
                                else
                                {

#line 3261
                                    if(refracted_0)
                                    {

#line 3261
                                        ok_1 = (dot(ng_2, sTr_1)) < 0.0f;

#line 3261
                                    }
                                    else
                                    {

#line 3261
                                        ok_1 = false;

#line 3261
                                    }

#line 3261
                                    if(ok_1)
                                    {
                                        float3 _S929 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_17);

#line 3263
                                        thread Surface_0 _S930 = surf_3;

#line 3263
                                        float3 _S931 = evalTransmissive_0(&_S930, woL_8, _S929);
                                        float3 ct_0 = thr_5 * _S931 * wiL_7 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S790))
                                        {

                                            float3 _S932 = offsetRayT_0(hit_2, - ng_2, _S692);

                                            float _S933 = dist_9 - 0.0010000000474974513f;

                                            if(_S677)
                                            {

#line 3272
                                                li_0 = 2U;

#line 3272
                                            }
                                            else
                                            {

#line 3272
                                                li_0 = cls_5;

#line 3272
                                            }

#line 3272
                                            haveShadow_0 = true;

#line 3272
                                            w_17 = _S932;

#line 3272
                                            sDir_0 = sTr_1;

#line 3272
                                            sTMax_0 = _S933;

#line 3272
                                            sContrib_0 = ct_0;

#line 3272
                                            sCls_0 = li_0;

#line 3265
                                        }
                                        else
                                        {

#line 3265
                                            haveShadow_0 = false;

#line 3265
                                            w_17 = p_41;

#line 3265
                                            sDir_0 = _S625;

#line 3265
                                            sTMax_0 = 0.0f;

#line 3265
                                            sContrib_0 = _S625;

#line 3265
                                            sCls_0 = cls_5;

#line 3265
                                        }

#line 3261
                                    }
                                    else
                                    {

#line 3261
                                        haveShadow_0 = false;

#line 3261
                                        w_17 = p_41;

#line 3261
                                        sDir_0 = _S625;

#line 3261
                                        sTMax_0 = 0.0f;

#line 3261
                                        sContrib_0 = _S625;

#line 3261
                                        sCls_0 = cls_5;

#line 3261
                                    }

#line 3261
                                    ok_1 = haveShadow_0;

#line 3247
                                }

#line 3247
                                w_16 = w_17;

#line 3247
                                wiL_7 = sDir_0;

#line 3247
                                w_17 = sContrib_0;

#line 3216
                            }
                            else
                            {

#line 3216
                                ok_1 = false;

#line 3216
                                w_16 = p_41;

#line 3216
                                wiL_7 = _S625;

#line 3216
                                sTMax_0 = 0.0f;

#line 3216
                                w_17 = _S625;

#line 3216
                                sCls_0 = cls_5;

#line 3216
                            }

#line 3211
                        }
                        else
                        {

#line 3280
                            uint e_6 = taggedId_3 * 16U;

                            if(depth_7 < 2U)
                            {

#line 3282
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_7 * 2U);

#line 3282
                            }
                            else
                            {

#line 3283
                                float _S934 = Rng_next_0(&rng_6);

#line 3283
                                float _S935 = Rng_next_0(&rng_6);

#line 3283
                                qLobe_0 = float2(_S934, _S935);

#line 3282
                            }

                            float su_3 = sqrt(qLobe_0.x);
                            float3 a_16 = float3(kernelContext_56->emitters_0[e_6], kernelContext_56->emitters_0[e_6 + 1U], kernelContext_56->emitters_0[e_6 + 2U]);
                            float3 b_11 = float3(kernelContext_56->emitters_0[e_6 + 3U], kernelContext_56->emitters_0[e_6 + 4U], kernelContext_56->emitters_0[e_6 + 5U]);
                            float3 cVert_0 = float3(kernelContext_56->emitters_0[e_6 + 6U], kernelContext_56->emitters_0[e_6 + 7U], kernelContext_56->emitters_0[e_6 + 8U]);
                            float _S936 = qLobe_0.y;

                            float3 toL_6 = a_16 * float3((1.0f - su_3))  + b_11 * float3((su_3 * (1.0f - _S936)))  + cVert_0 * float3((su_3 * _S936))  - p_41;
                            float d2_3 = dot(toL_6, toL_6);
                            float dist_12 = sqrt(max(d2_3, 9.999999960041972e-13f));
                            float3 wi_15 = toL_6 / float3(dist_12) ;
                            float cosi_5 = dot(n_20, wi_15);
                            float cosl_3 = abs(dot(normalize(cross(b_11 - a_16, cVert_0 - a_16)), - wi_15));
                            float sp_3 = areaSpreadFactor_0(cosl_3, kernelContext_56->emitters_0[e_6 + 15U]);
                            if(cosi_5 > 0.0f)
                            {

#line 3297
                                ok_0 = cosl_3 > 9.9999997473787516e-06f;

#line 3297
                            }
                            else
                            {

#line 3297
                                ok_0 = false;

#line 3297
                            }

#line 3297
                            if(ok_0)
                            {

#line 3297
                                ok_1 = sp_3 > 0.0f;

#line 3297
                            }
                            else
                            {

#line 3297
                                ok_1 = false;

#line 3297
                            }

#line 3297
                            if(ok_1)
                            {

#line 3297
                                refracted_1 = ((as_type<uint>((kernelContext_56->emitters_0[e_6 + 14U]))) & _S901) != 0U;

#line 3297
                            }
                            else
                            {

#line 3297
                                refracted_1 = false;

#line 3297
                            }

#line 3297
                            if(refracted_1)
                            {
                                float pl_8 = selPdf_2 * d2_3 / (max(kernelContext_56->emitters_0[e_6 + 12U], 1.00000000317107685e-30f) * cosl_3);
                                float3 wiL_8 = float3(dot(wi_15, T_2), dot(wi_15, B_2), cosi_5);

#line 3300
                                thread Surface_0 _S937 = surf_3;

#line 3300
                                float _S938 = reflectivePdf_0(&_S937, woL_8, wiL_8);


                                if(hasGuideCell_0)
                                {

#line 3304
                                    float _S939 = 0.5f * _S938;

#line 3304
                                    float _S940 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_15);

#line 3304
                                    dist_9 = _S939 + 0.5f * _S940;

#line 3303
                                }
                                else
                                {

#line 3303
                                    dist_9 = _S938;

#line 3303
                                }


                                if(nrcCut_0)
                                {

#line 3306
                                    accW_1 = 1.0f;

#line 3306
                                }
                                else
                                {

#line 3306
                                    float _S941 = pl_8 * pl_8;

#line 3306
                                    accW_1 = _S941 / max(_S941 + dist_9 * dist_9, 1.00000000317107685e-30f);

#line 3306
                                }
                                float3 leE_2 = float3(kernelContext_56->emitters_0[e_6 + 9U], kernelContext_56->emitters_0[e_6 + 10U], kernelContext_56->emitters_0[e_6 + 11U]) * float3(sp_3) ;

#line 3307
                                thread Surface_0 _S942 = surf_3;

#line 3307
                                Lobes_0 _S943 = evalLobes_0(&_S942, woL_8, wiL_8, kernelContext_56);
                                thread Lobes_0 l_6 = _S943;
                                float3 _S944 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3309
                                (&l_6)->diffuse_0 = _S944;
                                float3 contrib_4 = thr_5 * (_S944 + (&l_6)->specular_1) * leE_2 * float3((accW_1 * neeSurfaceScale_0 / max(pl_8, 1.00000000317107685e-30f))) ;
                                bool _S945 = any(contrib_4 > _S790);

#line 3311
                                if(_S945)
                                {



                                    float _S946 = dist_12 * 0.99900001287460327f;

#line 3316
                                    wiL_7 = wi_15;

#line 3316
                                    sTMax_0 = _S946;

#line 3316
                                    w_17 = contrib_4;

#line 3311
                                }
                                else
                                {

#line 3311
                                    wiL_7 = _S625;

#line 3311
                                    sTMax_0 = 0.0f;

#line 3311
                                    w_17 = _S625;

#line 3311
                                }

#line 3311
                                haveShadow_0 = _S945;

#line 3297
                            }
                            else
                            {

#line 3297
                                haveShadow_0 = false;

#line 3297
                                wiL_7 = _S625;

#line 3297
                                sTMax_0 = 0.0f;

#line 3297
                                w_17 = _S625;

#line 3297
                            }

#line 3297
                            ok_1 = haveShadow_0;

#line 3297
                            w_16 = p_41;

#line 3297
                            sCls_0 = cls_5;

#line 3211
                        }

#line 3208
                    }
                    else
                    {

#line 3208
                        ok_1 = false;

#line 3208
                        w_16 = p_41;

#line 3208
                        wiL_7 = _S625;

#line 3208
                        sTMax_0 = 0.0f;

#line 3208
                        w_17 = _S625;

#line 3208
                        sCls_0 = cls_5;

#line 3208
                    }

#line 3203
                }
                else
                {

#line 3203
                    float chosenW_0;

#line 3323
                    if(chooseCat_2 < (pTree_1 + pDistant_1))
                    {

                        float _S947 = Rng_next_0(&rng_6);

#line 3326
                        float _S948 = _S947 * wDistant_0;

#line 3326
                        dist_9 = 0.0f;

#line 3326
                        li_0 = 0U;

#line 3326
                        lobeCls_0 = 0U;

#line 3326
                        accW_1 = 0.0f;



                        for(;;)
                        {

#line 3330
                            if(lobeCls_0 < _S630)
                            {
                            }
                            else
                            {

#line 3330
                                chosenW_0 = dist_9;

#line 3330
                                cls_6 = li_0;

#line 3330
                                break;
                            }
                            uint o_20 = lobeCls_0 * 20U;
                            if(kernelContext_56->lights_0[o_20] != 1U)
                            {

#line 3333
                                _S906 = true;

#line 3333
                            }
                            else
                            {

#line 3333
                                _S906 = (kernelContext_56->lights_0[o_20 + 14U] & _S901) == 0U;

#line 3333
                            }

#line 3333
                            if(_S906)
                            {

#line 3334
                                lobeCls_0 = lobeCls_0 + 1U;

#line 3330
                                continue;
                            }



                            float3 col_6 = float3((as_type<float>((kernelContext_56->lights_0[o_20 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_20 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_20 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_20 + 7U])))));
                            if(refracted_0)
                            {

#line 3337
                                chosenW_0 = max(abs(dot(n_20, dWi_1)), 0.10000000149011612f);

#line 3337
                            }
                            else
                            {

#line 3337
                                chosenW_0 = max(dot(n_20, dWi_1), 0.0f);

#line 3337
                            }
                            float w_18 = lum_0(col_6) * chosenW_0;
                            if(w_18 <= 0.0f)
                            {

#line 3340
                                lobeCls_0 = lobeCls_0 + 1U;

#line 3330
                                continue;
                            }

#line 3341
                            float accW_3 = accW_1 + w_18;


                            if(_S948 <= accW_3)
                            {

#line 3344
                                chosenW_0 = w_18;

#line 3344
                                cls_6 = lobeCls_0;
                                break;
                            }

#line 3345
                            dist_9 = w_18;

#line 3345
                            li_0 = lobeCls_0;

#line 3345
                            accW_1 = accW_3;

#line 3330
                            lobeCls_0 = lobeCls_0 + 1U;

#line 3330
                        }

#line 3347
                        if(chosenW_0 > 0.0f)
                        {
                            uint o_21 = cls_6 * 20U;
                            float selPdf_3 = pDistant_1 * (chosenW_0 / wDistant_0);
                            float3 col_7 = float3((as_type<float>((kernelContext_56->lights_0[o_21 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_21 + 4U])))) ;
                            float3 wi_16 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_21 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_21 + 7U])))));
                            float lRadius_2 = (as_type<float>((kernelContext_56->lights_0[o_21 + 16U])));
                            if(lRadius_2 > 9.9999997473787516e-06f)
                            {
                                float cosMax_1 = cos(min(lRadius_2, 1.5697963237762451f));
                                float _S949 = Rng_next_0(&rng_6);

#line 3357
                                float cosT_5 = mix(cosMax_1, 1.0f, _S949);
                                float sinT_2 = sqrt(max(1.0f - cosT_5 * cosT_5, 0.0f));
                                float _S950 = Rng_next_0(&rng_6);

#line 3359
                                float phi_12 = 6.2831854820251465f * _S950;
                                thread float3 lt_2;

#line 3360
                                thread float3 lb_2;
                                basis_0(wi_16, &lt_2, &lb_2);

#line 3361
                                sTr_1 = normalize(lt_2 * float3((cos(phi_12) * sinT_2))  + lb_2 * float3((sin(phi_12) * sinT_2))  + wi_16 * float3(cosT_5) );

#line 3354
                            }
                            else
                            {

#line 3354
                                sTr_1 = wi_16;

#line 3354
                            }

#line 3364
                            float3 li_2 = col_7 / float3(selPdf_3) ;
                            float c_18 = dot(n_20, sTr_1);
                            if(c_18 > 0.0f)
                            {
                                float3 _S951 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_18);

#line 3368
                                thread Surface_0 _S952 = surf_3;

#line 3368
                                Lobes_0 _S953 = evalLobes_0(&_S952, woL_8, _S951, kernelContext_56);

#line 3368
                                thread Lobes_0 l_7 = _S953;
                                float3 _S954 = (&l_7)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3369
                                (&l_7)->diffuse_0 = _S954;
                                float3 contrib_5 = thr_5 * (_S954 + (&l_7)->specular_1) * li_2 * float3(neeSurfaceScale_0) ;
                                bool _S955 = any(contrib_5 > _S790);

#line 3371
                                if(_S955)
                                {

#line 3371
                                    wiL_7 = sTr_1;

#line 3371
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 3371
                                    w_16 = contrib_5;

#line 3371
                                }
                                else
                                {

#line 3371
                                    wiL_7 = _S625;

#line 3371
                                    sTMax_0 = 0.0f;

#line 3371
                                    w_16 = _S625;

#line 3371
                                }

#line 3200
                                float3 _S956 = w_16;

#line 3200
                                ok_1 = _S955;

#line 3200
                                w_16 = p_41;

#line 3200
                                w_17 = _S956;

#line 3200
                                sCls_0 = cls_5;

#line 3366
                            }
                            else
                            {

#line 3380
                                if(refracted_0)
                                {

#line 3380
                                    _S906 = (dot(ng_2, sTr_1)) < 0.0f;

#line 3380
                                }
                                else
                                {

#line 3380
                                    _S906 = false;

#line 3380
                                }

#line 3380
                                if(_S906)
                                {
                                    float3 _S957 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_18);

#line 3382
                                    thread Surface_0 _S958 = surf_3;

#line 3382
                                    float3 _S959 = evalTransmissive_0(&_S958, woL_8, _S957);
                                    float3 ct_1 = thr_5 * _S959 * li_2 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S790))
                                    {

                                        float3 _S960 = offsetRayT_0(hit_2, - ng_2, _S692);



                                        if(_S677)
                                        {

#line 3391
                                            sCls_0 = 2U;

#line 3391
                                        }
                                        else
                                        {

#line 3391
                                            sCls_0 = cls_5;

#line 3391
                                        }

#line 3391
                                        ok_1 = true;

#line 3391
                                        w_16 = _S960;

#line 3391
                                        wiL_7 = sTr_1;

#line 3391
                                        sTMax_0 = 1.00000001504746622e+30f;

#line 3391
                                        w_17 = ct_1;

#line 3384
                                    }
                                    else
                                    {

#line 3384
                                        ok_1 = false;

#line 3384
                                        w_16 = p_41;

#line 3384
                                        wiL_7 = _S625;

#line 3384
                                        sTMax_0 = 0.0f;

#line 3384
                                        w_17 = _S625;

#line 3384
                                        sCls_0 = cls_5;

#line 3384
                                    }

#line 3380
                                }
                                else
                                {

#line 3380
                                    ok_1 = false;

#line 3380
                                    w_16 = p_41;

#line 3380
                                    wiL_7 = _S625;

#line 3380
                                    sTMax_0 = 0.0f;

#line 3380
                                    w_17 = _S625;

#line 3380
                                    sCls_0 = cls_5;

#line 3380
                                }

#line 3366
                            }

#line 3347
                        }
                        else
                        {

#line 3347
                            ok_1 = false;

#line 3347
                            w_16 = p_41;

#line 3347
                            wiL_7 = _S625;

#line 3347
                            sTMax_0 = 0.0f;

#line 3347
                            w_17 = _S625;

#line 3347
                            sCls_0 = cls_5;

#line 3347
                        }

#line 3323
                    }
                    else
                    {

#line 3396
                        if(hasEnv_0)
                        {

#line 3396
                            _S906 = pEnvCat_1 > 0.0f;

#line 3396
                        }
                        else
                        {

#line 3396
                            _S906 = false;

#line 3396
                        }

#line 3396
                        if(_S906)
                        {

                            if(depth_7 < 2U)
                            {

#line 3399
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_7 * 2U);

#line 3399
                            }
                            else
                            {

#line 3400
                                float _S961 = Rng_next_0(&rng_6);

#line 3400
                                float _S962 = Rng_next_0(&rng_6);

#line 3400
                                qLobe_0 = float2(_S961, _S962);

#line 3399
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_2;
                            thread float3 leE_3;

#line 3404
                            float3 _S963 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_2, &leE_3, kernelContext_56);

                            float cosi_6 = dot(n_20, _S963);
                            if(pdfE_2 > 0.0f)
                            {

#line 3407
                                ok_0 = cosi_6 > 0.0f;

#line 3407
                            }
                            else
                            {

#line 3407
                                ok_0 = false;

#line 3407
                            }

#line 3407
                            if(ok_0)
                            {
                                float pl_9 = pEnvCat_1 * pdfE_2;
                                float3 wiL_9 = float3(dot(_S963, T_2), dot(_S963, B_2), cosi_6);

#line 3410
                                thread Surface_0 _S964 = surf_3;

#line 3410
                                float _S965 = reflectivePdf_0(&_S964, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 3414
                                    float _S966 = 0.5f * _S965;

#line 3414
                                    float _S967 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S963);

#line 3414
                                    dist_9 = _S966 + 0.5f * _S967;

#line 3413
                                }
                                else
                                {

#line 3413
                                    dist_9 = _S965;

#line 3413
                                }


                                if(nrcCut_0)
                                {

#line 3416
                                    accW_1 = 1.0f;

#line 3416
                                }
                                else
                                {

#line 3416
                                    float _S968 = pl_9 * pl_9;

#line 3416
                                    accW_1 = _S968 / max(_S968 + dist_9 * dist_9, 1.00000000317107685e-30f);

#line 3416
                                }

#line 3416
                                thread Surface_0 _S969 = surf_3;

#line 3416
                                Lobes_0 _S970 = evalLobes_0(&_S969, woL_8, wiL_9, kernelContext_56);
                                thread Lobes_0 l_8 = _S970;
                                if(_S677)
                                {

#line 3418
                                    chosenW_0 = occlFactor_0;

#line 3418
                                }
                                else
                                {

#line 3418
                                    chosenW_0 = 1.0f;

#line 3418
                                }

#line 3418
                                float3 _S971 = (&l_8)->diffuse_0 * float3((diffSurfaceShare_0 * chosenW_0)) ;

#line 3418
                                (&l_8)->diffuse_0 = _S971;
                                float3 contrib_6 = thr_5 * (_S971 + (&l_8)->specular_1) * leE_3 * float3((accW_1 * neeSurfaceScale_0 / max(pl_9, 1.00000000317107685e-30f))) ;
                                bool _S972 = any(contrib_6 > _S790);

#line 3420
                                if(_S972)
                                {

#line 3420
                                    sTr_1 = _S963;

#line 3420
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 3420
                                    w_16 = contrib_6;

#line 3420
                                }
                                else
                                {

#line 3420
                                    sTr_1 = _S625;

#line 3420
                                    sTMax_0 = 0.0f;

#line 3420
                                    w_16 = _S625;

#line 3420
                                }

#line 3420
                                ok_1 = _S972;

#line 3407
                            }
                            else
                            {

#line 3407
                                ok_1 = false;

#line 3407
                                sTr_1 = _S625;

#line 3407
                                sTMax_0 = 0.0f;

#line 3407
                                w_16 = _S625;

#line 3407
                            }

#line 3396
                        }
                        else
                        {

#line 3396
                            ok_1 = false;

#line 3396
                            sTr_1 = _S625;

#line 3396
                            sTMax_0 = 0.0f;

#line 3396
                            w_16 = _S625;

#line 3396
                        }

#line 3200
                        float3 _S973 = w_16;

#line 3200
                        w_16 = p_41;

#line 3200
                        wiL_7 = sTr_1;

#line 3200
                        w_17 = _S973;

#line 3200
                        sCls_0 = cls_5;

#line 3323
                    }

#line 3203
                }

#line 3431
                if(!deferredShadowCompiled_0)
                {

#line 3431
                    _S906 = _S677;

#line 3431
                }
                else
                {

#line 3431
                    _S906 = false;

#line 3431
                }

#line 3431
                if(_S906)
                {

#line 3431
                    ok_0 = (instFlags_0 & 64U) != 0U;

#line 3431
                }
                else
                {

#line 3431
                    ok_0 = false;

#line 3431
                }

#line 3431
                if(ok_0)
                {

#line 3437
                    if(kernelContext_56->params_0[int(42)] != 0U)
                    {

#line 3437
                        vAxis_0 = _S625;

#line 3437
                    }
                    else
                    {

#line 3438
                        if(hasEnv_0)
                        {

#line 3438
                            float3 _S974 = envRadianceBilinear_0(dir_9, kernelContext_56);

#line 3438
                            thr_1 = _S974;

#line 3438
                        }
                        else
                        {

#line 3438
                            thr_1 = _S625;

#line 3438
                        }

#line 3438
                        vAxis_0 = _S629 + thr_1;

#line 3437
                    }


                    if(ok_1)
                    {

#line 3440
                        float3 _S975 = shadowTransmittance_0(w_16, wiL_7, sTMax_0, kernelContext_56);



                        if(volumesCompiled_0)
                        {

#line 3444
                            alive_0 = kernelContext_56->params_0[int(116)] > 0U;

#line 3444
                        }
                        else
                        {

#line 3444
                            alive_0 = false;

#line 3444
                        }

#line 3444
                        if(alive_0)
                        {

#line 3444
                            alive_0 = any(_S975 > _S790);

#line 3444
                        }
                        else
                        {

#line 3444
                            alive_0 = false;

#line 3444
                        }

#line 3444
                        if(alive_0)
                        {

#line 3445
                            float _S976 = volumeRatioTransmittanceAll_0(sceneExt_9, kernelContext_56->params_0[int(116)], kernelContext_56->params_0[int(117)], w_16, wiL_7, sTMax_0, &(&rng_6)->state_1);

#line 3445
                            sTr_1 = _S975 * float3(_S976) ;

#line 3444
                        }
                        else
                        {

#line 3444
                            sTr_1 = _S975;

#line 3444
                        }


                        float unlitL_0 = lum_0(w_17);
                        if(unlitL_0 > 9.99999997475242708e-07f)
                        {

#line 3448
                            envPickP_0 = saturate(lum_0(w_17 * sTr_1) / unlitL_0);

#line 3448
                        }
                        else
                        {

#line 3448
                            envPickP_0 = 1.0f;

#line 3448
                        }

#line 3440
                    }
                    else
                    {

#line 3440
                        envPickP_0 = 1.0f;

#line 3440
                    }

#line 3440
                    Parts_add_0(&st_2->parts_0, 0U, 0U, vAxis_0 * float3(envPickP_0) , kernelContext_56);

#line 3440
                    lambda_1 = lambda_2;

#line 3440
                    alive_0 = false;

#line 3440
                    thr_1 = thr_5;

#line 3453
                    break;
                }
                if(ok_1)
                {
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_6 = w_16;
                        shadowOut_0->tmax_2 = sTMax_0;
                        shadowOut_0->dir_8 = wiL_7;

#line 3462
                        float3 _S977 = clampIndirect_0(depth_7, w_17, kernelContext_56);
                        shadowOut_0->contrib_2 = _S977;

#line 3457
                    }
                    else
                    {

#line 3457
                        float3 _S978 = shadowTransmittance_0(w_16, wiL_7, sTMax_0, kernelContext_56);

#line 3469
                        if(volumesCompiled_0)
                        {

#line 3469
                            refracted_1 = kernelContext_56->params_0[int(116)] > 0U;

#line 3469
                        }
                        else
                        {

#line 3469
                            refracted_1 = false;

#line 3469
                        }

#line 3469
                        if(refracted_1)
                        {

#line 3469
                            haveShadow_0 = any(_S978 > _S790);

#line 3469
                        }
                        else
                        {

#line 3469
                            haveShadow_0 = false;

#line 3469
                        }

#line 3469
                        if(haveShadow_0)
                        {

#line 3470
                            float _S979 = volumeRatioTransmittanceAll_0(sceneExt_9, kernelContext_56->params_0[int(116)], kernelContext_56->params_0[int(117)], w_16, wiL_7, sTMax_0, &(&rng_6)->state_1);

#line 3470
                            sTr_1 = _S978 * float3(_S979) ;

#line 3469
                        }
                        else
                        {

#line 3469
                            sTr_1 = _S978;

#line 3469
                        }


                        if(any(sTr_1 > _S790))
                        {
                            float3 litContrib_0 = w_17 * sTr_1;

#line 3474
                            Parts_add_0(&st_2->parts_0, depth_7, sCls_0, litContrib_0, kernelContext_56);


                            if(_S870)
                            {

#line 3477
                                _S907 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 3477
                            }
                            else
                            {

#line 3477
                                _S907 = false;

#line 3477
                            }

#line 3477
                            bool _S980;

#line 3477
                            if(_S907)
                            {

#line 3477
                                _S980 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 3477
                            }
                            else
                            {

#line 3477
                                _S980 = false;

#line 3477
                            }

#line 3477
                            if(_S980)
                            {
                                uint writeHalf_3 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S981 = max(lum_0(thr_5), 9.9999997473787516e-05f);

#line 3480
                                float _S982 = pf_0(115U, kernelContext_56);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_7, dir_9, _S982, lum_0(litContrib_0) / _S981);

#line 3477
                            }

#line 3472
                        }

#line 3457
                    }

#line 3455
                }

#line 3193
            }

#line 3140
        }
        else
        {

#line 3140
            li_0 = 0U;

#line 3492
            for(;;)
            {

#line 3492
                if(li_0 < _S630)
                {
                }
                else
                {

#line 3492
                    break;
                }
                uint o_22 = li_0 * 20U;
                float3 col_8 = float3((as_type<float>((kernelContext_56->lights_0[o_22 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_22 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_22 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_22 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_56->lights_0[o_22 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_22 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_22 + 7U]))));
                bool virt_0 = kernelContext_56->lights_0[o_22] == 3U;
                if(virt_0)
                {

#line 3498
                    if(alive_0)
                    {

#line 3498
                        _S905 = _S677;

#line 3498
                    }
                    else
                    {

#line 3498
                        _S905 = false;

#line 3498
                    }

#line 3498
                    _S905 = !_S905;

#line 3498
                }
                else
                {

#line 3498
                    _S905 = false;

#line 3498
                }

#line 3498
                if(_S905)
                {

#line 3499
                    li_0 = li_0 + 1U;

#line 3492
                    continue;
                }

#line 3500
                if((kernelContext_56->lights_0[o_22 + 14U] & _S901) == 0U)
                {

#line 3501
                    li_0 = li_0 + 1U;

#line 3492
                    continue;
                }

#line 3502
                float lRadius_3 = (as_type<float>((kernelContext_56->lights_0[o_22 + 16U])));



                if(kernelContext_56->lights_0[o_22] == 1U)
                {

#line 3506
                    guidedUsed_0 = true;

#line 3506
                }
                else
                {

#line 3506
                    guidedUsed_0 = virt_0;

#line 3506
                }

#line 3506
                if(guidedUsed_0)
                {
                    float3 wi_17 = - normalize(vec_1);
                    if(kernelContext_56->lights_0[o_22] == 1U)
                    {

#line 3509
                        refracted_0 = lRadius_3 > 9.9999997473787516e-06f;

#line 3509
                    }
                    else
                    {

#line 3509
                        refracted_0 = false;

#line 3509
                    }

#line 3509
                    if(refracted_0)
                    {
                        float cosMax_2 = cos(min(lRadius_3, 1.5697963237762451f));
                        float u1_8 = Rng_next_0(&rng_6);
                        float u2_8 = Rng_next_0(&rng_6);
                        float cosT_6 = mix(cosMax_2, 1.0f, u1_8);
                        float sinT_3 = sqrt(max(1.0f - cosT_6 * cosT_6, 0.0f));
                        float phi_13 = 6.2831854820251465f * u2_8;
                        thread float3 lt_3;

#line 3517
                        thread float3 lb_3;
                        basis_0(wi_17, &lt_3, &lb_3);

#line 3518
                        sTr_1 = normalize(lt_3 * float3((cos(phi_13) * sinT_3))  + lb_3 * float3((sin(phi_13) * sinT_3))  + wi_17 * float3(cosT_6) );

#line 3509
                    }
                    else
                    {

#line 3509
                        sTr_1 = wi_17;

#line 3509
                    }

#line 3509
                    qFinal_0 = 1.00000001504746622e+30f;

#line 3509
                    w_16 = col_8;

#line 3506
                }
                else
                {

#line 3526
                    float3 toL_7 = vec_1 - p_41;
                    float _S983 = max(dot(toL_7, toL_7), 9.99999993922529029e-09f);
                    float dist_13 = sqrt(_S983);
                    float3 wi_18 = toL_7 / float3(dist_13) ;
                    if(lRadius_3 > 9.9999997473787516e-06f)
                    {

#line 3530
                        refracted_0 = dist_13 > lRadius_3;

#line 3530
                    }
                    else
                    {

#line 3530
                        refracted_0 = false;

#line 3530
                    }

#line 3530
                    if(refracted_0)
                    {
                        float _S984 = Rng_next_0(&rng_6);

#line 3532
                        float r_14 = lRadius_3 * sqrt(_S984);
                        float _S985 = Rng_next_0(&rng_6);

#line 3533
                        float phi_14 = 6.2831854820251465f * _S985;
                        thread float3 lt_4;

#line 3534
                        thread float3 lb_4;
                        basis_0(wi_18, &lt_4, &lb_4);

                        float3 toS_1 = vec_1 + (lt_4 * float3(cos(phi_14))  + lb_4 * float3(sin(phi_14)) ) * float3(r_14)  - p_41;

                        float dist_14 = sqrt(max(dot(toS_1, toS_1), 9.99999993922529029e-09f));

#line 3539
                        sTr_1 = toS_1 / float3(dist_14) ;

#line 3539
                        qFinal_0 = dist_14;

#line 3530
                    }
                    else
                    {

#line 3530
                        sTr_1 = wi_18;

#line 3530
                        qFinal_0 = dist_13;

#line 3530
                    }

#line 3542
                    float3 li_3 = col_8 / float3(_S983) ;
                    uint _S986 = o_22 + 15U;

#line 3543
                    if(kernelContext_56->lights_0[_S986] != 0U)
                    {

#line 3543
                        float _S987 = iesFactor_0(kernelContext_56->lights_0[_S986] - 1U, - sTr_1, kernelContext_56);

#line 3543
                        w_16 = li_3 * float3(_S987) ;

#line 3543
                    }
                    else
                    {

#line 3543
                        w_16 = li_3;

#line 3543
                    }

                    if(kernelContext_56->lights_0[o_22] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_56->lights_0[o_22 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_22 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_22 + 10U])))), - sTr_1) * (as_type<float>((kernelContext_56->lights_0[o_22 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_22 + 12U]))));

#line 3548
                        wiL_7 = w_16 * float3((att_1 * att_1)) ;

#line 3545
                    }
                    else
                    {

#line 3545
                        wiL_7 = w_16;

#line 3545
                    }

#line 3545
                    w_16 = wiL_7;

#line 3506
                }

#line 3552
                float c_19 = dot(n_20, sTr_1);
                if(c_19 > 0.0f)
                {

#line 3553
                    bool _S988 = occluded_0(p_41, sTr_1, qFinal_0 - 0.0010000000474974513f, kernelContext_56);


                    if(alive_0)
                    {

#line 3556
                        haveShadow_0 = _S677;

#line 3556
                    }
                    else
                    {

#line 3556
                        haveShadow_0 = false;

#line 3556
                    }
                    bool _S989 = !_S988;

#line 3557
                    if(_S989)
                    {

#line 3557
                        refracted_0 = true;

#line 3557
                    }
                    else
                    {

#line 3557
                        refracted_0 = haveShadow_0;

#line 3557
                    }

#line 3557
                    if(refracted_0)
                    {
                        float3 _S990 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_19);

#line 3559
                        thread Surface_0 _S991 = surf_3;

#line 3559
                        Lobes_0 _S992 = evalLobes_0(&_S991, woL_8, _S990, kernelContext_56);

#line 3559
                        thread Lobes_0 l_9 = _S992;
                        float3 _S993 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3560
                        (&l_9)->diffuse_0 = _S993;
                        float3 cd_1 = thr_5 * _S993 * w_16 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_5 * (&l_9)->specular_1 * w_16 * float3(neeSurfaceScale_0) ;
                        if(_S989)
                        {

#line 3563
                            _S906 = !virt_0;

#line 3563
                        }
                        else
                        {

#line 3563
                            _S906 = false;

#line 3563
                        }

#line 3563
                        if(_S906)
                        {

#line 3563
                            Parts_addLight_0(&st_2->parts_0, depth_7, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_56);

#line 3563
                        }

                        if(haveShadow_0)
                        {
                            if(virt_0)
                            {

#line 3567
                                wDistant_0 = 0.0f;

#line 3567
                            }
                            else
                            {

#line 3567
                                wDistant_0 = lum_0(cd_1 + cs_2);

#line 3567
                            }
                            st_2->visTotal_0 = st_2->visTotal_0 + wDistant_0;
                            if(_S988)
                            {

#line 3569
                                wEnv_0 = 0.0f;

#line 3569
                            }
                            else
                            {

#line 3569
                                wEnv_0 = wDistant_0;

#line 3569
                            }

#line 3569
                            st_2->visLit_0 = st_2->visLit_0 + wEnv_0;
                            uint _S994 = kernelContext_56->lights_0[o_22 + 13U];

#line 3570
                            float3 _S995 = float3(c_19) ;

#line 3570
                            float3 _S996 = cd_1 / _S995;

#line 3570
                            float3 _S997 = cs_2 / _S995;

#line 3570
                            if(_S988)
                            {

#line 3570
                                pTree_1 = 0.0f;

#line 3570
                            }
                            else
                            {

#line 3570
                                pTree_1 = 1.0f;

#line 3570
                            }

#line 3570
                            if(_S988)
                            {

#line 3570
                                pEnvCat_1 = 0.0f;

#line 3570
                            }
                            else
                            {

#line 3570
                                pEnvCat_1 = c_19;

#line 3570
                            }

#line 3570
                            addSlot_0(pixel_10, _S994, _S996, _S997, sTr_1, pTree_1, pEnvCat_1, kernelContext_56);
                            if(_S989)
                            {

#line 3571
                                ok_0 = !virt_0;

#line 3571
                            }
                            else
                            {

#line 3571
                                ok_0 = false;

#line 3571
                            }

#line 3571
                            if(ok_0)
                            {

#line 3571
                                addLightGroup_0(pixel_10, kernelContext_56->lights_0[o_22 + 17U], cd_1 + cs_2, kernelContext_56);

#line 3571
                            }

#line 3565
                        }

#line 3557
                    }

#line 3553
                }
                else
                {

#line 3576
                    if(transmissionCompiled_0)
                    {

#line 3576
                        refracted_0 = !virt_0;

#line 3576
                    }
                    else
                    {

#line 3576
                        refracted_0 = false;

#line 3576
                    }

#line 3576
                    if(refracted_0)
                    {

#line 3576
                        _S906 = transmission_2 > 0.0f;

#line 3576
                    }
                    else
                    {

#line 3576
                        _S906 = false;

#line 3576
                    }

#line 3576
                    if(_S906)
                    {

#line 3576
                        ok_0 = metallic_5 < 1.0f;

#line 3576
                    }
                    else
                    {

#line 3576
                        ok_0 = false;

#line 3576
                    }

#line 3576
                    if(ok_0)
                    {

#line 3576
                        ok_1 = _S850 >= 0.0020000000949949026f;

#line 3576
                    }
                    else
                    {

#line 3576
                        ok_1 = false;

#line 3576
                    }

#line 3576
                    if(ok_1)
                    {

#line 3576
                        refracted_1 = (dot(ng_2, sTr_1)) < 0.0f;

#line 3576
                    }
                    else
                    {

#line 3576
                        refracted_1 = false;

#line 3576
                    }

#line 3576
                    if(refracted_1)
                    {

#line 3576
                        bool _S998 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S692), sTr_1, qFinal_0 - 0.0010000000474974513f, kernelContext_56);


                        if(!_S998)
                        {
                            float3 _S999 = float3(dot(sTr_1, T_2), dot(sTr_1, B_2), c_19);

#line 3581
                            thread Surface_0 _S1000 = surf_3;

#line 3581
                            float3 _S1001 = evalTransmissive_0(&_S1000, woL_8, _S999);
                            float3 ct_2 = thr_5 * _S1001 * w_16 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S790))
                            {

#line 3584
                                if(_S677)
                                {

#line 3584
                                    lobeCls_0 = 2U;

#line 3584
                                }
                                else
                                {

#line 3584
                                    lobeCls_0 = cls_5;

#line 3584
                                }

#line 3584
                                Parts_add_0(&st_2->parts_0, depth_7, lobeCls_0, ct_2, kernelContext_56);

#line 3583
                            }

#line 3579
                        }

#line 3576
                    }

#line 3553
                }

#line 3492
                li_0 = li_0 + 1U;

#line 3492
            }

#line 3589
            if(restirCompiled_0)
            {

#line 3589
                _S905 = reDI_0;

#line 3589
            }
            else
            {

#line 3589
                _S905 = false;

#line 3589
            }

#line 3589
            if(_S905)
            {

#line 3589
                thread Surface_0 _S1002 = surf_3;

#line 3589
                RestirPick_0 _S1003 = restirDI_0(pixel_10, _S901, objMat_4, p_41, n_20, camDepth_0, &_S1002, T_2, B_2, woL_8, &rng_6, kernelContext_56);


                if(_S1003.valid_0)
                {


                    uint _S1004 = _S1003.e_2 - 1U;

#line 3594
                    thread float3 wi_19;

#line 3594
                    thread float3 g_6;
                    thread float dist_15;

#line 3595
                    thread float cosi_7;

#line 3595
                    thread float plsa_5;

#line 3595
                    bool _S1005 = restirLight_0(_S1004, _S901, _S1003.x_14, p_41, n_20, &wi_19, &dist_15, &cosi_7, &g_6, &plsa_5, kernelContext_56);


                    bool _S1006 = !_S1003.occ_0;

#line 3598
                    if(_S1006)
                    {

#line 3598
                        guidedUsed_0 = true;

#line 3598
                    }
                    else
                    {

#line 3598
                        guidedUsed_0 = alive_0;

#line 3598
                    }

#line 3598
                    if(guidedUsed_0)
                    {
                        float3 wiL_10 = float3(dot(wi_19, T_2), dot(wi_19, B_2), cosi_7);

#line 3600
                        thread Surface_0 _S1007 = surf_3;

#line 3600
                        float _S1008 = restirMis_0(&_S1007, woL_8, wiL_10, plsa_5);

#line 3600
                        thread Surface_0 _S1009 = surf_3;

#line 3600
                        Lobes_0 _S1010 = evalLobes_0(&_S1009, woL_8, wiL_10, kernelContext_56);

#line 3600
                        float3 _S1011 = float3((_S1008 * _S1003.W_0)) ;


                        float3 cd_2 = thr_5 * _S1010.diffuse_0 * g_6 * _S1011;
                        float3 cs_3 = thr_5 * _S1010.specular_1 * g_6 * _S1011;
                        if(_S1006)
                        {
                            float3 _S1012 = cd_2 + cs_3;

#line 3607
                            Parts_addLight_0(&st_2->parts_0, depth_7, cls_5, _S1012, cd_2, cs_3, kernelContext_56);
                            if(alive_0)
                            {

#line 3608
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_56->emitters_0[_S1004 * 16U + 15U]), _S1012, kernelContext_56);

#line 3608
                            }

#line 3605
                        }

#line 3611
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S1003.occ_0)
                            {

#line 3615
                                qFinal_0 = 0.0f;

#line 3615
                            }
                            else
                            {

#line 3615
                                qFinal_0 = vv_0;

#line 3615
                            }

#line 3615
                            st_2->visLit_0 = st_2->visLit_0 + qFinal_0;
                            float3 _S1013 = cd_2 / float3(cosi_7) ;

#line 3616
                            float3 _S1014 = cs_3 / float3(cosi_7) ;

#line 3616
                            float3 _S1015 = wi_19;

#line 3616
                            if(_S1003.occ_0)
                            {

#line 3616
                                wDistant_0 = 0.0f;

#line 3616
                            }
                            else
                            {

#line 3616
                                wDistant_0 = 1.0f;

#line 3616
                            }

#line 3616
                            if(_S1003.occ_0)
                            {

#line 3616
                                wEnv_0 = 0.0f;

#line 3616
                            }
                            else
                            {

#line 3616
                                wEnv_0 = cosi_7;

#line 3616
                            }

#line 3616
                            addSlot_0(pixel_10, 3U, _S1013, _S1014, _S1015, wDistant_0, wEnv_0, kernelContext_56);

#line 3611
                        }

#line 3598
                    }

#line 3592
                }

#line 3589
            }

#line 3622
            float chooseLight_0 = Rng_next_0(&rng_6);
            if(reDI_0)
            {

#line 3623
                if(hasEnv_0)
                {

#line 3623
                    qFinal_0 = 1.0f;

#line 3623
                }
                else
                {

#line 3623
                    qFinal_0 = 0.0f;

#line 3623
                }

#line 3623
            }
            else
            {

#line 3623
                qFinal_0 = envPickP_0;

#line 3623
            }
            if(hasEnv_0)
            {

#line 3624
                guidedUsed_0 = chooseLight_0 < qFinal_0;

#line 3624
            }
            else
            {

#line 3624
                guidedUsed_0 = false;

#line 3624
            }
            if(emitterCount_1 > 0U)
            {

#line 3625
                refracted_0 = !guidedUsed_0;

#line 3625
            }
            else
            {

#line 3625
                refracted_0 = false;

#line 3625
            }

#line 3625
            if(refracted_0)
            {

#line 3625
                _S906 = !reDI_0;

#line 3625
            }
            else
            {

#line 3625
                _S906 = false;

#line 3625
            }

#line 3625
            if(_S906)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_7 < 2U)
                {

#line 3629
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_7 * 2U);

#line 3629
                }
                else
                {

#line 3630
                    float _S1016 = Rng_next_0(&rng_6);

#line 3630
                    float _S1017 = Rng_next_0(&rng_6);

#line 3630
                    qLobe_0 = float2(_S1016, _S1017);

#line 3629
                }


                float ub_1 = qLobe_0.y;

                uint e_7 = sampleAlias_0(kernelContext_56->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_17 = float3(kernelContext_56->emitters_0[e_7], kernelContext_56->emitters_0[e_7 + 1U], kernelContext_56->emitters_0[e_7 + 2U]);
                float3 b_12 = float3(kernelContext_56->emitters_0[e_7 + 3U], kernelContext_56->emitters_0[e_7 + 4U], kernelContext_56->emitters_0[e_7 + 5U]);
                float3 cVert_1 = float3(kernelContext_56->emitters_0[e_7 + 6U], kernelContext_56->emitters_0[e_7 + 7U], kernelContext_56->emitters_0[e_7 + 8U]);
                float su_4 = sqrt(qLobe_0.x);


                float3 toL_8 = a_17 * float3((1.0f - su_4))  + b_12 * float3((su_4 * (1.0f - ub_1)))  + cVert_1 * float3((su_4 * ub_1))  - p_41;
                float d2_4 = dot(toL_8, toL_8);
                float dist_16 = sqrt(d2_4);
                float3 wi_20 = toL_8 / float3(dist_16) ;
                float cosi_8 = dot(n_20, wi_20);
                float cosl_4 = dot(normalize(cross(b_12 - a_17, cVert_1 - a_17)), - wi_20);
                uint _S1018 = e_7 + 15U;

#line 3647
                float sp_4 = areaSpreadFactor_0(cosl_4, kernelContext_56->emitters_0[_S1018]);
                if(cosi_8 > 0.0f)
                {

#line 3648
                    ok_0 = cosl_4 > 9.9999997473787516e-06f;

#line 3648
                }
                else
                {

#line 3648
                    ok_0 = false;

#line 3648
                }

#line 3648
                if(ok_0)
                {

#line 3648
                    ok_1 = sp_4 > 0.0f;

#line 3648
                }
                else
                {

#line 3648
                    ok_1 = false;

#line 3648
                }

#line 3648
                if(ok_1)
                {

#line 3648
                    refracted_1 = ((as_type<uint>((kernelContext_56->emitters_0[e_7 + 14U]))) & _S901) != 0U;

#line 3648
                }
                else
                {

#line 3648
                    refracted_1 = false;

#line 3648
                }

#line 3648
                if(refracted_1)
                {

#line 3648
                    bool _S1019 = occluded_0(p_41, wi_20, dist_16 * 0.99900001287460327f, kernelContext_56);


                    if(alive_0)
                    {

#line 3651
                        haveShadow_0 = _S677;

#line 3651
                    }
                    else
                    {

#line 3651
                        haveShadow_0 = false;

#line 3651
                    }
                    bool _S1020 = !_S1019;

#line 3652
                    if(_S1020)
                    {

#line 3652
                        _S907 = true;

#line 3652
                    }
                    else
                    {

#line 3652
                        _S907 = haveShadow_0;

#line 3652
                    }

#line 3652
                    if(_S907)
                    {
                        float pl_10 = (1.0f - envPickP_0) * kernelContext_56->emitters_0[e_7 + 13U] * d2_4 / (kernelContext_56->emitters_0[e_7 + 12U] * cosl_4);
                        float3 wiL_11 = float3(dot(wi_20, T_2), dot(wi_20, B_2), cosi_8);

#line 3655
                        thread Surface_0 _S1021 = surf_3;

#line 3655
                        float _S1022 = reflectivePdf_0(&_S1021, woL_8, wiL_11);

                        if(nrcCut_0)
                        {

#line 3657
                            wDistant_0 = 1.0f;

#line 3657
                        }
                        else
                        {

#line 3657
                            float _S1023 = pl_10 * pl_10;

#line 3657
                            wDistant_0 = _S1023 / (_S1023 + _S1022 * _S1022);

#line 3657
                        }
                        float3 leE_4 = float3(kernelContext_56->emitters_0[e_7 + 9U], kernelContext_56->emitters_0[e_7 + 10U], kernelContext_56->emitters_0[e_7 + 11U]) * float3(sp_4) ;

#line 3658
                        thread Surface_0 _S1024 = surf_3;

#line 3658
                        Lobes_0 _S1025 = evalLobes_0(&_S1024, woL_8, wiL_11, kernelContext_56);
                        thread Lobes_0 l_10 = _S1025;
                        float3 _S1026 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3660
                        (&l_10)->diffuse_0 = _S1026;

#line 3660
                        float3 _S1027 = float3(pl_10) ;
                        float3 cd_3 = thr_5 * _S1026 * leE_4 / _S1027 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_5 * (&l_10)->specular_1 * leE_4 / _S1027 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        if(_S1020)
                        {

#line 3663
                            Parts_addLight_0(&st_2->parts_0, depth_7, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_56);

#line 3663
                        }

                        if(haveShadow_0)
                        {
                            float3 _S1028 = cd_3 + cs_4;

#line 3667
                            float vv_1 = lum_0(_S1028);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S1019)
                            {

#line 3669
                                wEnv_0 = 0.0f;

#line 3669
                            }
                            else
                            {

#line 3669
                                wEnv_0 = vv_1;

#line 3669
                            }

#line 3669
                            st_2->visLit_0 = st_2->visLit_0 + wEnv_0;

#line 3669
                            float3 _S1029 = float3(cosi_8) ;
                            float3 _S1030 = cd_3 / _S1029;

#line 3670
                            float3 _S1031 = cs_4 / _S1029;

#line 3670
                            if(_S1019)
                            {

#line 3670
                                pTree_1 = 0.0f;

#line 3670
                            }
                            else
                            {

#line 3670
                                pTree_1 = 1.0f;

#line 3670
                            }

#line 3670
                            if(_S1019)
                            {

#line 3670
                                pEnvCat_1 = 0.0f;

#line 3670
                            }
                            else
                            {

#line 3670
                                pEnvCat_1 = cosi_8;

#line 3670
                            }

#line 3670
                            addSlot_0(pixel_10, 3U, _S1030, _S1031, wi_20, pTree_1, pEnvCat_1, kernelContext_56);
                            if(_S1020)
                            {

#line 3671
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_56->emitters_0[_S1018]), _S1028, kernelContext_56);

#line 3671
                            }

#line 3665
                        }

#line 3652
                    }

#line 3648
                }

#line 3625
            }

#line 3678
            if(guidedUsed_0)
            {

                if(depth_7 < 2U)
                {

#line 3681
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_7 * 2U);

#line 3681
                }
                else
                {

#line 3682
                    float _S1032 = Rng_next_0(&rng_6);

#line 3682
                    float _S1033 = Rng_next_0(&rng_6);

#line 3682
                    qLobe_0 = float2(_S1032, _S1033);

#line 3681
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_3;
                thread float3 leE_5;

#line 3686
                float3 _S1034 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_3, &leE_5, kernelContext_56);

                float cosi_9 = dot(n_20, _S1034);
                if(pdfE_3 > 0.0f)
                {

#line 3689
                    ok_0 = cosi_9 > 0.0f;

#line 3689
                }
                else
                {

#line 3689
                    ok_0 = false;

#line 3689
                }

#line 3689
                if(ok_0)
                {

#line 3689
                    bool _S1035 = occluded_0(p_41, _S1034, 1.00000001504746622e+30f, kernelContext_56);


                    if(alive_0)
                    {

#line 3692
                        haveShadow_0 = _S677;

#line 3692
                    }
                    else
                    {

#line 3692
                        haveShadow_0 = false;

#line 3692
                    }
                    bool _S1036 = !_S1035;

#line 3693
                    if(_S1036)
                    {

#line 3693
                        ok_1 = true;

#line 3693
                    }
                    else
                    {

#line 3693
                        ok_1 = haveShadow_0;

#line 3693
                    }

#line 3693
                    if(ok_1)
                    {
                        float pl_11 = qFinal_0 * pdfE_3;
                        float3 wiL_12 = float3(dot(_S1034, T_2), dot(_S1034, B_2), cosi_9);

#line 3696
                        thread Surface_0 _S1037 = surf_3;

#line 3696
                        float _S1038 = reflectivePdf_0(&_S1037, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3698
                            wDistant_0 = 1.0f;

#line 3698
                        }
                        else
                        {

#line 3698
                            float _S1039 = pl_11 * pl_11;

#line 3698
                            wDistant_0 = _S1039 / (_S1039 + _S1038 * _S1038);

#line 3698
                        }

#line 3698
                        thread Surface_0 _S1040 = surf_3;

#line 3698
                        Lobes_0 _S1041 = evalLobes_0(&_S1040, woL_8, wiL_12, kernelContext_56);
                        thread Lobes_0 l_11 = _S1041;
                        float3 _S1042 = (&l_11)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3700
                        (&l_11)->diffuse_0 = _S1042;

#line 3700
                        float3 _S1043 = float3(pl_11) ;
                        float3 cd_4 = thr_5 * _S1042 * leE_5 / _S1043 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_5 * (&l_11)->specular_1 * leE_5 / _S1043 * float3(wDistant_0)  * float3(neeSurfaceScale_0) ;
                        if(_S1036)
                        {

#line 3703
                            Parts_addLight_0(&st_2->parts_0, depth_7, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_56);

#line 3703
                        }

                        if(haveShadow_0)
                        {
                            float3 _S1044 = cd_4 + cs_5;

#line 3707
                            float vv_2 = lum_0(_S1044);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S1035)
                            {

#line 3709
                                wEnv_0 = 0.0f;

#line 3709
                            }
                            else
                            {

#line 3709
                                wEnv_0 = vv_2;

#line 3709
                            }

#line 3709
                            st_2->visLit_0 = st_2->visLit_0 + wEnv_0;
                            if(kernelContext_56->params_0[int(41)] == 0U)
                            {

#line 3710
                                float3 _S1045 = float3(cosi_9) ;
                                float3 _S1046 = cd_4 / _S1045;

#line 3711
                                float3 _S1047 = cs_5 / _S1045;

#line 3711
                                if(_S1035)
                                {

#line 3711
                                    pTree_1 = 0.0f;

#line 3711
                                }
                                else
                                {

#line 3711
                                    pTree_1 = 1.0f;

#line 3711
                                }

#line 3711
                                if(_S1035)
                                {

#line 3711
                                    pEnvCat_1 = 0.0f;

#line 3711
                                }
                                else
                                {

#line 3711
                                    pEnvCat_1 = cosi_9;

#line 3711
                                }

#line 3711
                                addSlot_0(pixel_10, 3U, _S1046, _S1047, _S1034, pTree_1, pEnvCat_1, kernelContext_56);

#line 3710
                            }

                            if(_S1036)
                            {

#line 3712
                                addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, _S1044, kernelContext_56);

#line 3712
                            }

#line 3705
                        }

#line 3693
                    }

#line 3689
                }

#line 3678
            }

#line 3140
        }

#line 3720
        if(nrcCut_0)
        {

            float3 _S1048 = thr_5 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3723
            float3 _S1049 = nrcQuery_0(p_41, n_20, kernelContext_56);

#line 3723
            Parts_add_0(&st_2->parts_0, depth_7, cls_5, _S1048 * _S1049, kernelContext_56);

#line 3723
            lambda_1 = lambda_2;

#line 3723
            alive_0 = false;

#line 3723
            thr_1 = thr_5;

            break;
        }



        bool _S1050 = depth_7 < 2U;
        if(_S1050)
        {

#line 3731
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_7 * 2U);

#line 3731
        }
        else
        {

#line 3732
            float _S1051 = Rng_next_0(&rng_6);

#line 3732
            float _S1052 = Rng_next_0(&rng_6);

#line 3732
            qLobe_0 = float2(_S1051, _S1052);

#line 3731
        }

        float lobe_0 = qLobe_0.x;

#line 3733
        float2 qBsdf_0;

        if(_S1050)
        {

#line 3735
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_7 * 2U);

#line 3735
        }
        else
        {

#line 3736
            float _S1053 = Rng_next_0(&rng_6);

#line 3736
            float _S1054 = Rng_next_0(&rng_6);

#line 3736
            qBsdf_0 = float2(_S1053, _S1054);

#line 3735
        }

        float u1_9 = qBsdf_0.x;
        float u2_9 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 3747
        if(sssCompiled_0)
        {

#line 3747
            _S905 = pSssBranch_0 > 0.0f;

#line 3747
        }
        else
        {

#line 3747
            _S905 = false;

#line 3747
        }

#line 3747
        if(_S905)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_5;
            float pTrans_0 = pBase_0 * (1.0f - metallic_5) * transmission_2;
            float pSpec_0 = pBase_0 * (1.0f - metallic_5) * (1.0f - transmission_2) * fSel_4;
            float uLobe_1 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_1 < ((&surf_3)->coatP_0))
            {
                float3 h_19 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_9, u2_9);
                float woh_0 = dot(woL_8, h_19);
                float3 wiL_13 = float3((2.0f * woh_0))  * h_19 - woL_8;
                float _S1055 = wiL_13.z;
                float3 _S1056 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S1055, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3764
                ok_0 = _S1055 > 0.0f;

#line 3764
                refracted_1 = false;

#line 3764
                sTr_1 = wiL_13;

#line 3764
                li_0 = 1U;

#line 3764
                w_16 = _S1056;

#line 3758
            }
            else
            {

#line 3766
                float _S1057 = pCoat_0 + pSheen_0;

#line 3766
                if(uLobe_1 < _S1057)
                {
                    float3 wiL_14 = cosineLocal_0(u1_9, u2_9);

                    float _S1058 = wiL_14.z;

#line 3770
                    float3 _S1059 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S1058, normalize(woL_8 + wiL_14).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S1058 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3770
                    ok_0 = true;

#line 3770
                    refracted_1 = false;

#line 3770
                    sTr_1 = wiL_14;

#line 3770
                    li_0 = 1U;

#line 3770
                    w_16 = _S1059;

#line 3766
                }
                else
                {



                    float _S1060 = _S1057 + pMetal_0;

#line 3772
                    if(uLobe_1 < _S1060)
                    {
                        float3 h_20 = sampleVndfAniso_0(woL_8, alphaX_1, _S850, u1_9, u2_9);
                        float woh_1 = dot(woL_8, h_20);
                        float3 wiL_15 = float3((2.0f * woh_1))  * h_20 - woL_8;
                        bool _S1061 = (wiL_15.z) > 0.0f;
                        float3 _S1062 = schlick_0(albedo_6, woh_1);

#line 3778
                        float _S1063 = woL_8.z;

#line 3778
                        thread Surface_0 _S1064 = surf_3;

#line 3778
                        float3 _S1065 = multiscatterFactor_0(&_S1064, _S1063, kernelContext_56);

#line 3778
                        float3 _S1066 = _S1062 * _S1065 * float3(G1Aniso_0(wiL_15, alphaX_1, _S850))  * float3(coatBaseScale_0) ;

#line 3778
                        ok_0 = _S1061;

#line 3778
                        refracted_1 = false;

#line 3778
                        sTr_1 = wiL_15;

#line 3778
                        li_0 = 1U;

#line 3778
                        w_16 = _S1066;

#line 3772
                    }
                    else
                    {

#line 3780
                        float _S1067 = _S1060 + pTrans_0;

#line 3780
                        if(uLobe_1 < _S1067)
                        {
                            float3 h_21 = sampleVndfAniso_0(woL_8, alphaX_1, _S850, u1_9, u2_9);
                            float woh_2 = dot(woL_8, h_21);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_4)))
                            {
                                float3 wiL_16 = float3((2.0f * woh_2))  * h_21 - woL_8;

                                float3 _S1068 = float3((G1Aniso_0(wiL_16, alphaX_1, _S850) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3788
                                ok_0 = (wiL_16.z) > 0.0f;

#line 3788
                                refracted_1 = false;

#line 3788
                                sTr_1 = wiL_16;

#line 3788
                                li_0 = 1U;

#line 3788
                                w_16 = _S1068;

#line 3784
                            }
                            else
                            {

#line 3792
                                float r_15 = 1.0f / eta_4;
                                float k_9 = 1.0f - r_15 * r_15 * (1.0f - woh_2 * woh_2);

#line 3793
                                float3 _S1069 = float3(r_15) ;
                                float3 wiL_17 = - woL_8 * _S1069 + float3((r_15 * woh_2 - sqrt(max(k_9, 0.0f))))  * h_21;
                                if((wiL_17.z) < 0.0f)
                                {

#line 3795
                                    guidedUsed_0 = k_9 > 0.0f;

#line 3795
                                }
                                else
                                {

#line 3795
                                    guidedUsed_0 = false;

#line 3795
                                }


                                float3 _S1070 = albedo_6 * float3(G1Aniso_0(wiL_17, alphaX_1, _S850))  * _S1069 * _S1069 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3798
                                ok_0 = guidedUsed_0;

#line 3798
                                refracted_1 = true;

#line 3798
                                sTr_1 = wiL_17;

#line 3798
                                li_0 = 2U;

#line 3798
                                w_16 = _S1070;

#line 3784
                            }

#line 3780
                        }
                        else
                        {

#line 3801
                            if(uLobe_1 < (_S1067 + pSpec_0))
                            {
                                float3 h_22 = sampleVndfAniso_0(woL_8, alphaX_1, _S850, u1_9, u2_9);
                                float woh_3 = dot(woL_8, h_22);
                                float3 wiL_18 = float3((2.0f * woh_3))  * h_22 - woL_8;

                                float3 _S1071 = float3((fresnelDielectric_0(woh_3, hTMax_1) / fSel_4 * G1Aniso_0(wiL_18, alphaX_1, _S850) * coatBaseScale_0)) ;

#line 3807
                                ok_0 = (wiL_18.z) > 0.0f;

#line 3807
                                sTr_1 = wiL_18;

#line 3807
                                li_0 = 1U;

#line 3807
                                w_16 = _S1071;

#line 3801
                            }
                            else
                            {

#line 3811
                                float3 _S1072 = cosineLocal_0(u1_9, u2_9);
                                float3 _S1073 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3812
                                ok_0 = true;

#line 3812
                                sTr_1 = _S1072;

#line 3812
                                li_0 = 0U;

#line 3812
                                w_16 = _S1073;

#line 3801
                            }

#line 3801
                            refracted_1 = false;

#line 3780
                        }

#line 3772
                    }

#line 3766
                }

#line 3758
            }

#line 3747
        }
        else
        {

#line 3820
            if(layeredBsdfCompiled_0)
            {
                if(_S1050)
                {

#line 3822
                    if(((&surf_3)->coat_1) > 0.0f)
                    {

#line 3822
                        guidedUsed_0 = true;

#line 3822
                    }
                    else
                    {

#line 3822
                        guidedUsed_0 = ((&surf_3)->sheenP_0) > 0.0f;

#line 3822
                    }

#line 3822
                }
                else
                {

#line 3822
                    guidedUsed_0 = false;

#line 3822
                }

#line 3822
                float2 qLayer_0;
                if(guidedUsed_0)
                {

#line 3823
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_7 * 2U);

#line 3823
                }
                else
                {

#line 3823
                    qLayer_0 = float2(1.0f, 1.0f);

#line 3823
                }

                if(((&surf_3)->coat_1) > 0.0f)
                {

#line 3825
                    if(_S1050)
                    {

#line 3825
                        qFinal_0 = qLayer_0.x;

#line 3825
                    }
                    else
                    {

#line 3825
                        float _S1074 = Rng_next_0(&rng_6);

#line 3825
                        qFinal_0 = _S1074;

#line 3825
                    }

#line 3825
                }
                else
                {

#line 3825
                    qFinal_0 = 1.0f;

#line 3825
                }
                if(((&surf_3)->sheenP_0) > 0.0f)
                {

#line 3826
                    if(_S1050)
                    {

#line 3826
                        wDistant_0 = qLayer_0.y;

#line 3826
                    }
                    else
                    {

#line 3826
                        float _S1075 = Rng_next_0(&rng_6);

#line 3826
                        wDistant_0 = _S1075;

#line 3826
                    }

#line 3826
                }
                else
                {

#line 3826
                    wDistant_0 = 1.0f;

#line 3826
                }

#line 3820
            }
            else
            {

#line 3820
                qFinal_0 = 1.0f;

#line 3820
                wDistant_0 = 1.0f;

#line 3820
            }

#line 3828
            if(layeredBsdfCompiled_0)
            {

#line 3828
                guidedUsed_0 = qFinal_0 < ((&surf_3)->coatP_0);

#line 3828
            }
            else
            {

#line 3828
                guidedUsed_0 = false;

#line 3828
            }

#line 3828
            if(guidedUsed_0)
            {
                float3 h_23 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_9, u2_9);
                float woh_4 = dot(woL_8, h_23);
                float3 wiL_19 = float3((2.0f * woh_4))  * h_23 - woL_8;
                float _S1076 = wiL_19.z;
                float3 _S1077 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S1076, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3834
                ok_0 = _S1076 > 0.0f;

#line 3834
                refracted_1 = false;

#line 3834
                sTr_1 = wiL_19;

#line 3834
                li_0 = 1U;

#line 3834
                w_16 = _S1077;

#line 3828
            }
            else
            {

#line 3836
                if(layeredBsdfCompiled_0)
                {

#line 3836
                    refracted_0 = wDistant_0 < ((&surf_3)->sheenP_0);

#line 3836
                }
                else
                {

#line 3836
                    refracted_0 = false;

#line 3836
                }

#line 3836
                if(refracted_0)
                {

                    float3 wiL_20 = cosineLocal_0(u1_9, u2_9);

                    float _S1078 = wiL_20.z;

#line 3841
                    float3 _S1079 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S1078, normalize(woL_8 + wiL_20).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S1078 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3841
                    ok_0 = true;

#line 3841
                    refracted_1 = false;

#line 3841
                    sTr_1 = wiL_20;

#line 3841
                    li_0 = 1U;

#line 3841
                    w_16 = _S1079;

#line 3836
                }
                else
                {

#line 3843
                    if(lobe_0 < metallic_5)
                    {
                        if(layeredBsdfCompiled_0)
                        {

#line 3845
                            sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S850, u1_9, u2_9);

#line 3845
                        }
                        else
                        {

#line 3845
                            sTr_1 = sampleVndf_0(woL_8, _S850, u1_9, u2_9);

#line 3845
                        }
                        float woh_5 = dot(woL_8, sTr_1);
                        float3 wiL_21 = float3((2.0f * woh_5))  * sTr_1 - woL_8;
                        float _S1080 = wiL_21.z;

#line 3848
                        bool _S1081 = _S1080 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3850
                            _S906 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3850
                        }
                        else
                        {

#line 3850
                            _S906 = false;

#line 3850
                        }

#line 3850
                        if(_S906)
                        {

#line 3850
                            w_16 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 1.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3850
                        }
                        else
                        {

#line 3850
                            w_16 = fM_0;

#line 3850
                        }

                        if(layeredBsdfCompiled_0)
                        {

#line 3852
                            wEnv_0 = G1Aniso_0(wiL_21, alphaX_1, _S850);

#line 3852
                        }
                        else
                        {

#line 3852
                            wEnv_0 = G1_0(max(_S1080, 0.0f), _S850);

#line 3852
                        }
                        float _S1082 = woL_8.z;

#line 3853
                        thread Surface_0 _S1083 = surf_3;

#line 3853
                        float3 _S1084 = multiscatterFactor_0(&_S1083, _S1082, kernelContext_56);

#line 3853
                        float3 _S1085 = w_16 * _S1084 * float3(wEnv_0)  * float3(coatBaseScale_0) ;

#line 3853
                        ok_0 = _S1081;

#line 3853
                        refracted_1 = false;

#line 3853
                        sTr_1 = wiL_21;

#line 3853
                        li_0 = 1U;

#line 3853
                        w_16 = _S1085;

#line 3843
                    }
                    else
                    {

#line 3855
                        if(transmissionCompiled_0)
                        {

#line 3855
                            _S906 = lobe_0 < (metallic_5 + (1.0f - metallic_5) * transmission_2);

#line 3855
                        }
                        else
                        {

#line 3855
                            _S906 = false;

#line 3855
                        }

#line 3855
                        if(_S906)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3857
                                sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S850, u1_9, u2_9);

#line 3857
                            }
                            else
                            {

#line 3857
                                sTr_1 = sampleVndf_0(woL_8, _S850, u1_9, u2_9);

#line 3857
                            }
                            float woh_6 = dot(woL_8, sTr_1);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_4);
                            if(layeredBsdfCompiled_0)
                            {

#line 3860
                                ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3860
                            }
                            else
                            {

#line 3860
                                ok_0 = false;

#line 3860
                            }
                            if(ok_0)
                            {

#line 3861
                                w_16 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3861
                            }
                            else
                            {

#line 3861
                                w_16 = float3(fDie_0) ;

#line 3861
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_22 = float3((2.0f * woh_6))  * sTr_1 - woL_8;
                                float _S1086 = wiL_22.z;

#line 3866
                                bool _S1087 = _S1086 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3867
                                    wEnv_0 = G1Aniso_0(wiL_22, alphaX_1, _S850);

#line 3867
                                }
                                else
                                {

#line 3867
                                    wEnv_0 = G1_0(max(_S1086, 0.0f), _S850);

#line 3867
                                }
                                float3 _S1088 = w_16 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((wEnv_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3868
                                ok_1 = _S1087;

#line 3868
                                refracted_1 = false;

#line 3868
                                wiL_7 = wiL_22;

#line 3868
                                li_0 = 1U;

#line 3868
                                w_17 = _S1088;

#line 3863
                            }
                            else
                            {

#line 3872
                                float r_16 = 1.0f / eta_4;
                                float k_10 = 1.0f - r_16 * r_16 * (1.0f - woh_6 * woh_6);
                                float3 wiL_23 = - woL_8 * float3(r_16)  + float3((r_16 * woh_6 - sqrt(max(k_10, 0.0f))))  * sTr_1;
                                float _S1089 = wiL_23.z;

#line 3875
                                if(_S1089 < 0.0f)
                                {

#line 3875
                                    ok_1 = k_10 > 0.0f;

#line 3875
                                }
                                else
                                {

#line 3875
                                    ok_1 = false;

#line 3875
                                }



                                if(layeredBsdfCompiled_0)
                                {

#line 3879
                                    wEnv_0 = G1Aniso_0(wiL_23, alphaX_1, _S850);

#line 3879
                                }
                                else
                                {

#line 3879
                                    wEnv_0 = G1_0(max(abs(_S1089), 0.0f), _S850);

#line 3879
                                }
                                float3 _S1090 = albedo_6 * ((float3(1.0f)  - w_16) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((wEnv_0 * r_16 * r_16 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3880
                                refracted_1 = true;

#line 3880
                                wiL_7 = wiL_23;

#line 3880
                                li_0 = 2U;

#line 3880
                                w_17 = _S1090;

#line 3863
                            }

#line 3863
                            ok_0 = ok_1;

#line 3863
                            sTr_1 = wiL_7;

#line 3863
                            w_16 = w_17;

#line 3855
                        }
                        else
                        {

#line 3883
                            if(u3_1 < fSel_4)
                            {
                                if(layeredBsdfCompiled_0)
                                {

#line 3885
                                    sTr_1 = sampleVndfAniso_0(woL_8, alphaX_1, _S850, u1_9, u2_9);

#line 3885
                                }
                                else
                                {

#line 3885
                                    sTr_1 = sampleVndf_0(woL_8, _S850, u1_9, u2_9);

#line 3885
                                }
                                float woh_7 = dot(woL_8, sTr_1);
                                float3 wiL_24 = float3((2.0f * woh_7))  * sTr_1 - woL_8;
                                float _S1091 = wiL_24.z;

#line 3888
                                bool _S1092 = _S1091 > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, hTMax_1)) ;
                                if(layeredBsdfCompiled_0)
                                {

#line 3890
                                    ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3890
                                }
                                else
                                {

#line 3890
                                    ok_0 = false;

#line 3890
                                }

#line 3890
                                if(ok_0)
                                {

#line 3890
                                    w_16 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, hTMax_1, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3890
                                }
                                else
                                {

#line 3890
                                    w_16 = fD_0;

#line 3890
                                }

                                if(layeredBsdfCompiled_0)
                                {

#line 3892
                                    wEnv_0 = G1Aniso_0(wiL_24, alphaX_1, _S850);

#line 3892
                                }
                                else
                                {

#line 3892
                                    wEnv_0 = G1_0(max(_S1091, 0.0f), _S850);

#line 3892
                                }
                                float3 _S1093 = w_16 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((wEnv_0 * coatBaseScale_0)) ;

#line 3893
                                ok_0 = _S1092;

#line 3893
                                sTr_1 = wiL_24;

#line 3893
                                li_0 = 1U;

#line 3893
                                w_16 = _S1093;

#line 3883
                            }
                            else
                            {

#line 3897
                                float3 _S1094 = cosineLocal_0(u1_9, u2_9);
                                float3 _S1095 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3898
                                ok_0 = true;

#line 3898
                                sTr_1 = _S1094;

#line 3898
                                li_0 = 0U;

#line 3898
                                w_16 = _S1095;

#line 3883
                            }

#line 3883
                            refracted_1 = false;

#line 3855
                        }

#line 3843
                    }

#line 3836
                }

#line 3828
            }

#line 3747
        }

#line 3905
        if(hasGuideCell_0)
        {


            float _S1096 = Rng_next_0(&rng_6);

#line 3909
            if(_S1096 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_1 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_9, u2_9, &gPdf_0);
                float _S1097 = dot(wiW_1, n_20);

#line 3914
                float3 gWiL_0 = float3(dot(wiW_1, T_2), dot(wiW_1, B_2), _S1097);
                if(_S1097 <= 9.9999997473787516e-05f)
                {

#line 3915
                    guidedUsed_0 = true;

#line 3915
                }
                else
                {

#line 3915
                    guidedUsed_0 = (dot(wiW_1, ng_2)) <= 0.0f;

#line 3915
                }

#line 3915
                if(guidedUsed_0)
                {

#line 3915
                    lobeCls_0 = li_0;

#line 3915
                    refracted_0 = refracted_1;

#line 3915
                    qFinal_0 = 0.0f;

#line 3915
                    wiL_7 = sTr_1;

#line 3915
                    w_17 = w_16;

#line 3915
                }
                else
                {

#line 3915
                    thread Surface_0 _S1098 = surf_3;

#line 3915
                    float _S1099 = reflectivePdf_0(&_S1098, woL_8, gWiL_0);

#line 3925
                    float qFinal_1 = 0.5f * _S1099 + 0.5f * gPdf_0;

#line 3925
                    thread Surface_0 _S1100 = surf_3;

#line 3925
                    Lobes_0 _S1101 = evalLobes_0(&_S1100, woL_8, gWiL_0, kernelContext_56);

                    float3 _S1102 = (_S1101.diffuse_0 + _S1101.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3927
                    lobeCls_0 = 0U;

#line 3927
                    refracted_0 = false;

#line 3927
                    qFinal_0 = qFinal_1;

#line 3927
                    wiL_7 = gWiL_0;

#line 3927
                    w_17 = _S1102;

#line 3915
                }

#line 3915
                ok_1 = !guidedUsed_0;

#line 3909
            }
            else
            {

#line 3931
                if(ok_0)
                {

#line 3931
                    guidedUsed_0 = !refracted_1;

#line 3931
                }
                else
                {

#line 3931
                    guidedUsed_0 = false;

#line 3931
                }

#line 3931
                if(guidedUsed_0)
                {

                    float3 wiW_2 = normalize(float3(sTr_1.x)  * T_2 + float3(sTr_1.y)  * B_2 + float3(sTr_1.z)  * n_20);

#line 3934
                    thread Surface_0 _S1103 = surf_3;

#line 3934
                    float _S1104 = reflectivePdf_0(&_S1103, woL_8, sTr_1);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_2);
                    float qFinal_2 = 0.5f * _S1104 + 0.5f * gPdf_1;

#line 3937
                    thread Surface_0 _S1105 = surf_3;

#line 3937
                    Lobes_0 _S1106 = evalLobes_0(&_S1105, woL_8, sTr_1, kernelContext_56);

                    float3 _S1107 = (_S1106.diffuse_0 + _S1106.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3939
                    qFinal_0 = qFinal_2;

#line 3939
                    w_17 = _S1107;

#line 3931
                }
                else
                {

#line 3931
                    qFinal_0 = 0.0f;

#line 3931
                    w_17 = w_16;

#line 3931
                }

#line 3931
                ok_1 = ok_0;

#line 3931
                lobeCls_0 = li_0;

#line 3931
                refracted_0 = refracted_1;

#line 3931
                wiL_7 = sTr_1;

#line 3909
            }

#line 3909
            guidedUsed_0 = true;

#line 3905
        }
        else
        {

#line 3905
            ok_1 = ok_0;

#line 3905
            lobeCls_0 = li_0;

#line 3905
            refracted_0 = refracted_1;

#line 3905
            guidedUsed_0 = false;

#line 3905
            qFinal_0 = 0.0f;

#line 3905
            wiL_7 = sTr_1;

#line 3905
            w_17 = w_16;

#line 3905
        }

#line 3944
        if(!ok_1)
        {

#line 3944
            lambda_1 = lambda_2;

#line 3944
            alive_0 = false;

#line 3944
            thr_1 = thr_5;
            break;
        }

#line 3946
        if(_S677)
        {

#line 3946
            cls_6 = lobeCls_0;

#line 3946
        }
        else
        {

#line 3946
            cls_6 = cls_5;

#line 3946
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 3949
            wDistant_0 = 0.0f;

#line 3949
        }
        else
        {

#line 3949
            if(guidedUsed_0)
            {

#line 3949
                wDistant_0 = qFinal_0;

#line 3949
            }
            else
            {

#line 3949
                thread Surface_0 _S1108 = surf_3;

#line 3949
                float _S1109 = reflectivePdf_0(&_S1108, woL_8, wiL_7);

#line 3949
                wDistant_0 = _S1109;

#line 3949
            }

#line 3949
        }

#line 3949
        st_2->qPrev_0 = wDistant_0;
        st_2->prevInst_0 = _S675 + 1U;

        float3 dir_10 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_20);

        float side_0 = dot(dir_10, ng_2);
        if(refracted_0)
        {

#line 3955
            _S906 = side_0 >= 0.0f;

#line 3955
        }
        else
        {

#line 3955
            _S906 = side_0 <= 0.0f;

#line 3955
        }

#line 3955
        if(_S906)
        {

#line 3955
            dir_9 = dir_10;

#line 3955
            cls_5 = cls_6;

#line 3955
            lambda_1 = lambda_2;

#line 3955
            alive_0 = false;

#line 3955
            thr_1 = thr_5;
            break;
        }

#line 3957
        if(side_0 > 0.0f)
        {

#line 3957
            sDir_0 = p_41;

#line 3957
        }
        else
        {

#line 3957
            sDir_0 = offsetRayT_0(hit_2, - ng_2, _S692);

#line 3957
        }
        float3 thr_7 = thr_5 * w_17;

        if(depth_7 >= (kernelContext_56->params_0)[int(82)])
        {
            float pr_3 = clamp(max(thr_7.x, max(thr_7.y, thr_7.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S1110 = Rng_next_0(&rng_6);

#line 3963
            if(_S1110 > pr_3)
            {

#line 3963
                org_7 = sDir_0;

#line 3963
                dir_9 = dir_10;

#line 3963
                cls_5 = cls_6;

#line 3963
                lambda_1 = lambda_2;

#line 3963
                alive_0 = false;

#line 3963
                thr_1 = thr_7;
                break;
            }

#line 3964
            thr_1 = thr_7 / float3(pr_3) ;

#line 3960
        }
        else
        {

#line 3960
            thr_1 = thr_7;

#line 3960
        }

#line 2003
        uint _S1111 = once_0 + 1U;

#line 2003
        org_7 = sDir_0;

#line 2003
        dir_9 = dir_10;

#line 2003
        cls_5 = cls_6;

#line 2003
        lambda_1 = lambda_2;

#line 2003
        once_0 = _S1111;

#line 2003
    }

#line 3968
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_7;
    st_2->dir_0 = dir_9;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->lambda_0 = lambda_1;
    if(depth_7 == 0U)
    {

#line 3974
        _S624 = st_2->gi_0;

#line 3974
    }
    else
    {

#line 3974
        _S624 = false;

#line 3974
    }

#line 3974
    if(_S624)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 3977
        k_8 = 0U;
        for(;;)
        {

#line 3978
            if(k_8 < 3U)
            {
            }
            else
            {

#line 3978
                break;
            }
            *(kernelContext_56->restir_0+(so_2 + 15U + k_8)) = thr_1[k_8];
            *(kernelContext_56->restir_0+(so_2 + 18U + k_8)) = (&st_2->parts_0)->total_0[k_8];

#line 3978
            k_8 = k_8 + 1U;

#line 3978
        }

#line 3983
        *(kernelContext_56->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3974
    }

#line 3985
    return alive_0;
}


#line 34 "shaders/include/wf_state.slang"
void putF_0(uint f_9, uint p_42, float v_22, KernelContext_0 thread* kernelContext_57)
{

#line 34
    uint _S1112 = pathCount_0(kernelContext_57);

#line 34
    *(kernelContext_57->state_0+(f_9 * _S1112 + p_42)) = (as_type<uint>((v_22)));

#line 34
    return;
}


#line 36
void put3_0(uint f_10, uint p_43, float3 v_23, KernelContext_0 thread* kernelContext_58)
{

#line 36
    putF_0(f_10, p_43, v_23.x, kernelContext_58);

#line 36
    putF_0(f_10 + 1U, p_43, v_23.y, kernelContext_58);

#line 36
    putF_0(f_10 + 2U, p_43, v_23.z, kernelContext_58);

#line 36
    return;
}


#line 44
void storePath_0(const PathState_0 thread* s_26, uint p_44, KernelContext_0 thread* kernelContext_59)
{

#line 44
    uint _S1113 = pathCount_0(kernelContext_59);

#line 44
    put3_0(0U, p_44, s_26->org_0, kernelContext_59);

#line 44
    put3_0(3U, p_44, s_26->dir_0, kernelContext_59);

#line 44
    put3_0(6U, p_44, s_26->thr_0, kernelContext_59);

#line 50
    *(kernelContext_59->state_0+(9U * _S1113 + p_44)) = s_26->rng_0;
    uint device* _S1114 = kernelContext_59->state_0+(10U * _S1113 + p_44);

#line 51
    uint _S1115 = s_26->cls_0;

#line 51
    uint _S1116;
    if(s_26->misPrev_0)
    {

#line 52
        _S1116 = 16U;

#line 52
    }
    else
    {

#line 52
        _S1116 = 0U;

#line 52
    }

#line 52
    uint _S1117 = _S1115 | _S1116;
    if(s_26->restir_1)
    {

#line 53
        _S1116 = 32U;

#line 53
    }
    else
    {

#line 53
        _S1116 = 0U;

#line 53
    }

#line 53
    uint _S1118 = _S1117 | _S1116;
    if(s_26->gi_0)
    {

#line 54
        _S1116 = 64U;

#line 54
    }
    else
    {

#line 54
        _S1116 = 0U;

#line 54
    }

#line 54
    uint _S1119 = _S1118 | _S1116;
    if(s_26->prevTransmissive_0)
    {

#line 55
        _S1116 = 128U;

#line 55
    }
    else
    {

#line 55
        _S1116 = 0U;

#line 55
    }

#line 51
    *_S1114 = (_S1119 | _S1116) | ((s_26->prevInst_0) << 8U);

#line 51
    putF_0(11U, p_44, s_26->pathLen_0, kernelContext_59);

#line 51
    putF_0(12U, p_44, s_26->qPrev_0, kernelContext_59);

#line 51
    put3_0(13U, p_44, (&s_26->parts_0)->total_0, kernelContext_59);

#line 51
    putF_0(16U, p_44, s_26->lambda_0, kernelContext_59);

#line 61
    *(kernelContext_59->state_0+(17U * _S1113 + p_44)) = s_26->prevN_0;

#line 61
    putF_0(18U, p_44, s_26->prevPTree_0, kernelContext_59);

#line 61
    putF_0(19U, p_44, s_26->prevPEnv_0, kernelContext_59);

#line 61
    bool _S1120;


    if(lightingCompiled_0)
    {

#line 64
        _S1120 = kernelContext_59->params_0[int(28)] != 0U;

#line 64
    }
    else
    {

#line 64
        _S1120 = false;

#line 64
    }

#line 64
    if(_S1120)
    {

#line 64
        put3_0(20U, p_44, (&s_26->parts_0)->directDiffuse_0, kernelContext_59);

#line 64
        put3_0(23U, p_44, (&s_26->parts_0)->indirectDiffuse_0, kernelContext_59);

#line 64
        put3_0(26U, p_44, (&s_26->parts_0)->specular_0, kernelContext_59);

#line 64
        put3_0(29U, p_44, (&s_26->parts_0)->transmission_0, kernelContext_59);

#line 64
        put3_0(32U, p_44, (&s_26->parts_0)->emission_0, kernelContext_59);

#line 64
        putF_0(35U, p_44, s_26->visLit_0, kernelContext_59);

#line 64
        putF_0(36U, p_44, s_26->visTotal_0, kernelContext_59);

#line 64
    }

#line 74
    return;
}


#line 4033 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_60)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_60->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_60->restir_0+so_3);
    float m_1 = *(kernelContext_60->restir_0+(so_3 + 1U)) + 1.0f;
    float _S1121 = *(kernelContext_60->restir_0+(so_3 + 2U));
    float3 _S1122 = float3(*(kernelContext_60->restir_0+(so_3 + 3U)), *(kernelContext_60->restir_0+(so_3 + 4U)), *(kernelContext_60->restir_0+(so_3 + 5U)));
    float3 _S1123 = float3(*(kernelContext_60->restir_0+(so_3 + 6U)), *(kernelContext_60->restir_0+(so_3 + 7U)), *(kernelContext_60->restir_0+(so_3 + 8U)));
    float3 _S1124 = float3(*(kernelContext_60->restir_0+(so_3 + 9U)), *(kernelContext_60->restir_0+(so_3 + 10U)), *(kernelContext_60->restir_0+(so_3 + 11U)));
    float3 _S1125 = float3(*(kernelContext_60->restir_0+(so_3 + 12U)), *(kernelContext_60->restir_0+(so_3 + 13U)), *(kernelContext_60->restir_0+(so_3 + 14U)));
    float _S1126 = *(kernelContext_60->restir_0+(so_3 + 15U));

#line 4044
    float _S1127 = *(kernelContext_60->restir_0+(so_3 + 16U));

#line 4044
    float _S1128 = *(kernelContext_60->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_60->restir_0+(so_3 + 18U)), *(kernelContext_60->restir_0+(so_3 + 19U)), *(kernelContext_60->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_60->restir_0+(so_3 + 21U));

#line 4046
    bool own_0;
    if((as_type<uint>((*(kernelContext_60->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 4047
        own_0 = qPrev_1 > 0.0f;

#line 4047
    }
    else
    {

#line 4047
        own_0 = false;

#line 4047
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 4048
    float pSel_4;

#line 4048
    float wsum_6;

#line 4048
    float W_1;

#line 4048
    float3 lSel_2;

#line 4048
    float3 cSel_2;

#line 4048
    float3 xSel_2;

#line 4048
    float3 nSel_2;

#line 4048
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_17;
            (&r_17)->state_1 = pcg_0(pixel_11 ^ (pcg_0(kernelContext_60->params_0[int(6)] * 2246822507U + 4660U + kernelContext_60->params_0[int(43)] * 1759714724U)));
            float _S1129 = Rng_next_0(&r_17);

#line 4060
            if((_S1129 * wsum_7) < wOwn_0)
            {


                float3 _S1130 = float3(*(kernelContext_60->restir_0+(co_3 + 16U)), *(kernelContext_60->restir_0+(co_3 + 17U)), *(kernelContext_60->restir_0+(co_3 + 18U)));
                float3 _S1131 = float3(*(kernelContext_60->restir_0+(co_3 + 19U)), *(kernelContext_60->restir_0+(co_3 + 20U)), *(kernelContext_60->restir_0+(co_3 + 21U)));
                if(_S1126 > 9.9999997473787516e-05f)
                {

#line 4066
                    pSel_4 = giTotal_0.x / _S1126;

#line 4066
                }
                else
                {

#line 4066
                    pSel_4 = 0.0f;

#line 4066
                }

#line 4066
                if(_S1127 > 9.9999997473787516e-05f)
                {

#line 4066
                    wsum_6 = giTotal_0.y / _S1127;

#line 4066
                }
                else
                {

#line 4066
                    wsum_6 = 0.0f;

#line 4066
                }

#line 4066
                if(_S1128 > 9.9999997473787516e-05f)
                {

#line 4066
                    W_1 = giTotal_0.z / _S1128;

#line 4066
                }
                else
                {

#line 4066
                    W_1 = 0.0f;

#line 4066
                }

#line 4066
                float3 _S1132 = float3(pSel_4, wsum_6, W_1);

#line 4066
                pSel_4 = pOwn_0;

#line 4066
                lSel_2 = _S1132;

#line 4066
                cSel_2 = cOwn_0;

#line 4066
                xSel_2 = _S1130;

#line 4066
                nSel_2 = _S1131;

#line 4060
            }
            else
            {

#line 4060
                pSel_4 = _S1121;

#line 4060
                lSel_2 = _S1125;

#line 4060
                cSel_2 = _S1122;

#line 4060
                xSel_2 = _S1123;

#line 4060
                nSel_2 = _S1124;

#line 4060
            }

#line 4060
            wsum_6 = wsum_7;

#line 4054
        }
        else
        {

#line 4054
            pSel_4 = _S1121;

#line 4054
            lSel_2 = _S1125;

#line 4054
            cSel_2 = _S1122;

#line 4054
            xSel_2 = _S1123;

#line 4054
            nSel_2 = _S1124;

#line 4054
            wsum_6 = wsum_5;

#line 4054
        }

#line 4054
        result_0 = d0_0;

#line 4050
    }
    else
    {

#line 4071
        float3 result_1 = d0_0 + giTotal_0;

#line 4071
        pSel_4 = _S1121;

#line 4071
        lSel_2 = _S1125;

#line 4071
        cSel_2 = _S1122;

#line 4071
        xSel_2 = _S1123;

#line 4071
        nSel_2 = _S1124;

#line 4071
        wsum_6 = wsum_5;

#line 4071
        result_0 = result_1;

#line 4050
    }

#line 4076
    if(pSel_4 > 0.0f)
    {

#line 4076
        W_1 = wsum_6 / (m_1 * pSel_4);

#line 4076
    }
    else
    {

#line 4076
        W_1 = 0.0f;

#line 4076
    }
    if(!isfinite(W_1))
    {

#line 4077
        own_0 = true;

#line 4077
    }
    else
    {

#line 4077
        own_0 = W_1 < 0.0f;

#line 4077
    }

#line 4077
    if(own_0)
    {

#line 4077
        own_0 = true;

#line 4077
    }
    else
    {

#line 4077
        own_0 = any(isnan(lSel_2));

#line 4077
    }

#line 4077
    if(own_0)
    {

#line 4077
        own_0 = true;

#line 4077
    }
    else
    {

#line 4077
        own_0 = any(isinf(lSel_2));

#line 4077
    }

#line 4077
    if(own_0)
    {


        float3 _S1133 = float3(0.0f) ;

#line 4081
        W_1 = 0.0f;

#line 4081
        lSel_2 = _S1133;

#line 4081
        pSel_4 = 0.0f;

#line 4077
    }

#line 4083
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 4083
    uint k_11 = 0U;
    for(;;)
    {

#line 4084
        if(k_11 < 3U)
        {
        }
        else
        {

#line 4084
            break;
        }
        *(kernelContext_60->restir_0+(co_3 + 16U + k_11)) = xSel_2[k_11];
        *(kernelContext_60->restir_0+(co_3 + 19U + k_11)) = nSel_2[k_11];
        *(kernelContext_60->restir_0+(co_3 + 22U + k_11)) = lSel_2[k_11];

#line 4084
        k_11 = k_11 + 1U;

#line 4084
    }

#line 4090
    *(kernelContext_60->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_60->restir_0+(co_3 + 26U)) = m_1;
    float device* _S1134 = kernelContext_60->restir_0+(co_3 + 27U);

#line 4092
    if(pSel_4 > 0.0f)
    {

#line 4092
        k_11 = 1U;

#line 4092
    }
    else
    {

#line 4092
        k_11 = 0U;

#line 4092
    }

#line 4092
    *_S1134 = (as_type<float>((k_11)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_61)
{

#line 4098
    Parts_0 _S1135 = st_3->parts_0;

#line 4098
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 4101
        visLit_1 = st_3->visLit_0;

#line 4101
    }
    else
    {

#line 4101
        visLit_1 = 0.0f;

#line 4101
    }

#line 4101
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 4102
        visTotal_1 = st_3->visTotal_0;

#line 4102
    }
    else
    {

#line 4102
        visTotal_1 = 0.0f;

#line 4102
    }

#line 4102
    float3 _S1136 = (&st_3->parts_0)->total_0;

#line 4102
    bool _S1137;

    if(restirCompiled_0)
    {

#line 4104
        _S1137 = st_3->gi_0;

#line 4104
    }
    else
    {

#line 4104
        _S1137 = false;

#line 4104
    }

#line 4104
    float3 radiance_0;

#line 4104
    if(_S1137)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 4109
            *(kernelContext_61->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 4108
        }

#line 4108
        float3 _S1138 = giFinish_0(_S1136, pixel_12, kernelContext_61);

#line 4108
        radiance_0 = _S1138;

#line 4104
    }
    else
    {

#line 4104
        radiance_0 = _S1136;

#line 4104
    }

#line 4112
    if(any(isnan(radiance_0)))
    {

#line 4112
        _S1137 = true;

#line 4112
    }
    else
    {

#line 4112
        _S1137 = any(isinf(radiance_0));

#line 4112
    }

#line 4112
    Parts_0 parts_1;

#line 4112
    if(_S1137)
    {
        float3 _S1139 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 4115
            (&parts_1)->total_0 = _S1139;

#line 4115
            (&parts_1)->directDiffuse_0 = _S1139;

#line 4115
            (&parts_1)->indirectDiffuse_0 = _S1139;

#line 4115
            (&parts_1)->specular_0 = _S1139;

#line 4115
            (&parts_1)->transmission_0 = _S1139;

#line 4115
            (&parts_1)->emission_0 = _S1139;

#line 4115
            visLit_1 = 0.0f;

#line 4115
            visTotal_1 = 0.0f;

#line 4115
        }
        else
        {

#line 4115
            parts_1 = _S1135;

#line 4115
        }

#line 4115
        radiance_0 = _S1139;

#line 4112
    }
    else
    {

#line 4112
        parts_1 = _S1135;

#line 4112
    }

#line 4123
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_61->params_0[int(32)] != 0U)
    {
        float l_12 = lum_0(radiance_0);
        uint _S1140 = 3U * pixel_12;

#line 4127
        float device* _S1141 = kernelContext_61->pixelStats_0+_S1140;

#line 4127
        *_S1141 = *_S1141 + 1.0f;
        float device* _S1142 = kernelContext_61->pixelStats_0+(_S1140 + 1U);

#line 4128
        *_S1142 = *_S1142 + l_12;
        float device* _S1143 = kernelContext_61->pixelStats_0+(_S1140 + 2U);

#line 4129
        *_S1143 = *_S1143 + l_12 * l_12;

#line 4124
    }

#line 4132
    if(lightingCompiled_0)
    {

#line 4132
        _S1137 = kernelContext_61->params_0[int(28)] != 0U;

#line 4132
    }
    else
    {

#line 4132
        _S1137 = false;

#line 4132
    }

#line 4132
    if(_S1137)
    {
        uint lo_1 = 89U * pixel_12;

#line 4100
        Parts_0 _S1144 = parts_1;

#line 4135
        float3 _S1145 = float3(0.0f) ;

#line 4135
        if(any((parts_1.directDiffuse_0) != _S1145))
        {
            float device* _S1146 = kernelContext_61->lighting_0+lo_1;

#line 4137
            *_S1146 = *_S1146 + _S1144.directDiffuse_0.x;
            float device* _S1147 = kernelContext_61->lighting_0+(lo_1 + 1U);

#line 4138
            *_S1147 = *_S1147 + _S1144.directDiffuse_0.y;
            float device* _S1148 = kernelContext_61->lighting_0+(lo_1 + 2U);

#line 4139
            *_S1148 = *_S1148 + _S1144.directDiffuse_0.z;

#line 4135
        }

#line 4100
        Parts_0 _S1149 = parts_1;

#line 4141
        if(any((parts_1.indirectDiffuse_0) != _S1145))
        {
            float device* _S1150 = kernelContext_61->lighting_0+(lo_1 + 3U);

#line 4143
            *_S1150 = *_S1150 + _S1149.indirectDiffuse_0.x;
            float device* _S1151 = kernelContext_61->lighting_0+(lo_1 + 4U);

#line 4144
            *_S1151 = *_S1151 + _S1149.indirectDiffuse_0.y;
            float device* _S1152 = kernelContext_61->lighting_0+(lo_1 + 5U);

#line 4145
            *_S1152 = *_S1152 + _S1149.indirectDiffuse_0.z;

#line 4141
        }

#line 4100
        Parts_0 _S1153 = parts_1;

#line 4147
        if(any((parts_1.specular_0) != _S1145))
        {
            float device* _S1154 = kernelContext_61->lighting_0+(lo_1 + 6U);

#line 4149
            *_S1154 = *_S1154 + _S1153.specular_0.x;
            float device* _S1155 = kernelContext_61->lighting_0+(lo_1 + 7U);

#line 4150
            *_S1155 = *_S1155 + _S1153.specular_0.y;
            float device* _S1156 = kernelContext_61->lighting_0+(lo_1 + 8U);

#line 4151
            *_S1156 = *_S1156 + _S1153.specular_0.z;

#line 4147
        }

#line 4100
        Parts_0 _S1157 = parts_1;

#line 4153
        if(any((parts_1.transmission_0) != _S1145))
        {
            float device* _S1158 = kernelContext_61->lighting_0+(lo_1 + 9U);

#line 4155
            *_S1158 = *_S1158 + _S1157.transmission_0.x;
            float device* _S1159 = kernelContext_61->lighting_0+(lo_1 + 10U);

#line 4156
            *_S1159 = *_S1159 + _S1157.transmission_0.y;
            float device* _S1160 = kernelContext_61->lighting_0+(lo_1 + 11U);

#line 4157
            *_S1160 = *_S1160 + _S1157.transmission_0.z;

#line 4153
        }

#line 4100
        Parts_0 _S1161 = parts_1;

#line 4159
        if(any((parts_1.emission_0) != _S1145))
        {
            float device* _S1162 = kernelContext_61->lighting_0+(lo_1 + 12U);

#line 4161
            *_S1162 = *_S1162 + _S1161.emission_0.x;
            float device* _S1163 = kernelContext_61->lighting_0+(lo_1 + 13U);

#line 4162
            *_S1163 = *_S1163 + _S1161.emission_0.y;
            float device* _S1164 = kernelContext_61->lighting_0+(lo_1 + 14U);

#line 4163
            *_S1164 = *_S1164 + _S1161.emission_0.z;

#line 4159
        }

#line 4165
        if(visLit_1 != 0.0f)
        {

#line 4166
            float device* _S1165 = kernelContext_61->lighting_0+(lo_1 + 15U);

#line 4166
            *_S1165 = *_S1165 + visLit_1;

#line 4165
        }

        if(visTotal_1 != 0.0f)
        {

#line 4168
            float device* _S1166 = kernelContext_61->lighting_0+(lo_1 + 16U);

#line 4168
            *_S1166 = *_S1166 + visTotal_1;

#line 4167
        }

#line 4132
    }

#line 4170
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_13, KernelContext_0 thread* kernelContext_62)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 4175
    finishPathInto_0(st_4, pixel_13, &accRad_1, kernelContext_62);

    uint o_23 = 3U * pixel_13;
    float device* _S1167 = kernelContext_62->accum_0+o_23;

#line 4178
    *_S1167 = *_S1167 + accRad_1.x;
    float device* _S1168 = kernelContext_62->accum_0+(o_23 + 1U);

#line 4179
    *_S1168 = *_S1168 + accRad_1.y;
    float device* _S1169 = kernelContext_62->accum_0+(o_23 + 2U);

#line 4180
    *_S1169 = *_S1169 + accRad_1.z;
    return;
}


#line 13 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* lighting_1 [[buffer(17)]], float device* emitCdf_1 [[buffer(10)]], uint device* lights_1 [[buffer(6)]], float device* emitters_1 [[buffer(9)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], float device* envPixels_1 [[buffer(11)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* instances_1 [[buffer(4)]], float device* materials_1 [[buffer(5)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], float device* restir_2 [[buffer(19)]], float device* vnormals_1 [[buffer(16)]], uint device* guideGrid_2 [[buffer(27)]], uint device* sceneExt_10 [[buffer(28)]], uint device* queueOut_1 [[buffer(23)]], uint device* shadowQueue_1 [[buffer(26)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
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
    (&kernelContext_63)->sceneExt_0 = sceneExt_10;

#line 13
    (&kernelContext_63)->queueOut_0 = queueOut_1;

#line 13
    (&kernelContext_63)->shadowQueue_0 = shadowQueue_1;

#line 13
    (&kernelContext_63)->pixelStats_0 = pixelStats_1;

#line 13
    (&kernelContext_63)->accum_0 = accum_1;

    uint d_12 = params_1[int(30)];
    uint i_9 = tid_0.x;
    if(i_9 >= (*(counts_1+d_12)))
    {

#line 18
        return;
    }

#line 18
    uint _S1170 = queuedPath_0(i_9, d_12, &kernelContext_63);

#line 18
    PathState_0 _S1171 = loadPath_0(_S1170, d_12, &kernelContext_63);

    thread PathState_0 st_5 = _S1171;
    uint ho_0 = 5U * _S1170;
    uint device* _S1172 = (&kernelContext_63)->hits_0+ho_0;

#line 22
    uint inst_6 = *_S1172;
    thread Hit_0 h_24;
    bool _S1173 = (*_S1172) != 4294967295U;

#line 24
    (&h_24)->hit_0 = _S1173;

#line 24
    uint _S1174;
    if(_S1173)
    {

#line 25
        _S1174 = inst_6;

#line 25
    }
    else
    {

#line 25
        _S1174 = 0U;

#line 25
    }

#line 25
    (&h_24)->inst_4 = _S1174;
    (&h_24)->prim_2 = *((&kernelContext_63)->hits_0+(ho_0 + 1U));
    (&h_24)->t_10 = (as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 2U)))));
    (&h_24)->bary_3 = float2((as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 3U))))), (as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 4U))))));
    (&h_24)->hasBary_0 = true;


    uint _S1175 = (&kernelContext_63)->params_0[int(6)];

#line 32
    thread Hit_0 _S1176 = h_24;

#line 31
    thread ShadowRay_0 shadow_0;

#line 31
    bool _S1177 = shadePathCoreGuided_0(&st_5, &_S1176, d_12, _S1170, _S1175, &shadow_0, (&kernelContext_63)->guideGrid_0, (&kernelContext_63)->sceneExt_0, &kernelContext_63);

#line 31
    bool cont_0;
    if(_S1177)
    {

#line 32
        cont_0 = (d_12 + 1U) < ((&kernelContext_63)->params_0)[int(7)];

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
        thread PathState_0 _S1178 = st_5;

#line 33
        storePath_0(&_S1178, _S1170, &kernelContext_63);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_63)->counts_0+(d_12 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_63)->queueOut_0+slot_3) = _S1170;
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
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 7U)) = _S1170 << 1U;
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
            put3_0(13U, _S1170, (&(&st_5)->parts_0)->total_0, &kernelContext_63);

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
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 7U)) = (_S1170 << 1U) | 1U;
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_2.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_2.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_2.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 11U)) = 0U;

#line 58
        }
        else
        {

#line 58
            thread PathState_0 _S1179 = st_5;

#line 58
            finishPath_0(&_S1179, _S1170, &kernelContext_63);

#line 58
        }

#line 33
    }

#line 83
    return;
}

