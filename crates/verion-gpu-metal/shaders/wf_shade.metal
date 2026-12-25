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
            

#line 77 "shaders/include/pt_core.slang"
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

#line 74
constant bool fc_transmissionCompiled_0 [[function_constant(4)]];
constant bool transmissionCompiled_0 = is_function_constant_defined(fc_transmissionCompiled_0) ? fc_transmissionCompiled_0 : true;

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


#line 76 "shaders/include/pt_core.slang"
constant bool fc_alphaCompiled_0 [[function_constant(6)]];
constant bool alphaCompiled_0 = is_function_constant_defined(fc_alphaCompiled_0) ? fc_alphaCompiled_0 : true;

#line 117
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


#line 41 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    uint device* counts_0;
    uint device* queueIn_0;
    uint device* state_0;
    uint device* hits_0;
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
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
    uint device* lights_0;
    float device* vnormals_0;
    float device* emitters_0;
    float device* emitCdf_0;
    float device* envMarginal_0;
    float device* envCond_0;
    uint device* guideGrid_0;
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


#line 94 "shaders/include/pt_core.slang"
uint pcg_0(uint v_0)
{
    uint s_0 = v_0 * 747796405U + 2891336453U;
    uint w_0 = ((s_0 >> ((s_0 >> 28U) + 4U)) ^ s_0) * 277803737U;
    return (w_0 >> 22U) ^ w_0;
}


#line 115
float2 r2Qmc_0(uint sampleIdx_0, uint pixelSeed_0, uint pairId_0)
{

#line 127
    uint _S3 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S3].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S3].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 135
    return (as_type<float>((kernelContext_1->params_0[i_1])));
}


#line 1168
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

#line 1177
    float _S5 = min(floor(_S4), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S5 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S4 - _S5)) );
}


#line 101
struct Rng_0
{
    uint state_1;
};


#line 104
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S6 = pcg_0(this_0->state_1);

#line 106
    this_0->state_1 = _S6;
    return float(_S6 >> 8U) * 5.9604644775390625e-08f;
}


#line 681
struct Parts_0
{
    float3 total_0;
    float3 directDiffuse_0;
    float3 indirectDiffuse_0;
    float3 specular_0;
    float3 transmission_0;
    float3 emission_0;
};


#line 1133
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


#line 1188
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1192
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 1193
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 1193
    }
    else
    {

#line 1193
        fullW_0 = w_1;

#line 1193
    }

#line 1193
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 1194
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 1194
    }
    else
    {

#line 1194
        fullH_0 = h_0;

#line 1194
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1200
    float _S7 = pf_0(2U, kernelContext_2);

#line 1200
    float _S8 = pf_0(105U, kernelContext_2);

#line 1200
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 1202
        float _S9 = pf_0(105U, kernelContext_2);

#line 1202
        pixelAspect_0 = _S9;

#line 1202
    }
    else
    {

#line 1202
        pixelAspect_0 = 1.0f;

#line 1202
    }
    float _S10 = float(fullW_0);

#line 1203
    float _S11 = float(fullH_0);

#line 1203
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 1204
    float _S13 = pf_0(39U, kernelContext_2);

#line 1204
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 1205
    float _S15 = pf_0(40U, kernelContext_2);

#line 1205
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 1206
    float3 lens_0;
    if(isOrtho_0)
    {

#line 1207
        lens_0 = float3(u_0, v_1, 0.0f);

#line 1207
    }
    else
    {

#line 1207
        lens_0 = float3(0.0f) ;

#line 1207
    }

#line 1207
    float _S16 = pf_0(3U, kernelContext_2);

#line 1207
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 1213
        float _S18 = pf_0(104U, kernelContext_2);

#line 1213
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 1214
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 1218
            lens_0 = lens_1;

#line 1218
            dc_0 = _S20;

#line 1214
        }
        else
        {

#line 1222
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 1222
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 1224
            lens_0 = lens_2;

#line 1224
            dc_0 = _S23;

#line 1214
        }

#line 1210
    }
    else
    {

#line 1229
        if(isOrtho_0)
        {

#line 1229
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 1229
        }
        else
        {

#line 1229
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 1229
        }

#line 1210
    }

#line 1231
    thread PathState_0 s_1;

#line 1231
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 1235
        float st_0 = _S25 * _S24;

#line 1235
        float _S26 = pf_0(9U, kernelContext_2);

#line 1235
        float _S27 = pf_0(13U, kernelContext_2);

#line 1235
        float _S28 = pf_0(17U, kernelContext_2);

#line 1242
        float3 _S29 = float3(_S26, _S27, _S28);

#line 1242
        float _S30 = pf_0(87U, kernelContext_2);

#line 1242
        float _S31 = pf_0(91U, kernelContext_2);

#line 1242
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 1241
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 1241
        float _S34 = pf_0(10U, kernelContext_2);

#line 1241
        float _S35 = pf_0(14U, kernelContext_2);

#line 1241
        float _S36 = pf_0(18U, kernelContext_2);

#line 1247
        float3 _S37 = float3(_S34, _S35, _S36);

#line 1247
        float _S38 = pf_0(88U, kernelContext_2);

#line 1247
        float _S39 = pf_0(92U, kernelContext_2);

#line 1247
        float _S40 = pf_0(96U, kernelContext_2);

#line 1246
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 1246
        float _S41 = pf_0(11U, kernelContext_2);

#line 1246
        float _S42 = pf_0(15U, kernelContext_2);

#line 1246
        float _S43 = pf_0(19U, kernelContext_2);

#line 1252
        float3 _S44 = float3(_S41, _S42, _S43);

#line 1252
        float _S45 = pf_0(89U, kernelContext_2);

#line 1252
        float _S46 = pf_0(93U, kernelContext_2);

#line 1252
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 1233
    }
    else
    {

#line 1233
        uint r_1 = 0U;

#line 1264
        for(;;)
        {

#line 1264
            if(r_1 < 3U)
            {
            }
            else
            {

#line 1264
                break;
            }
            uint _S48 = 4U * r_1;

#line 1266
            uint _S49 = 8U + _S48;

#line 1266
            uint _S50 = 9U + _S48;

#line 1266
            uint _S51 = 10U + _S48;

#line 1266
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

#line 1264
            r_1 = r_1 + 1U;

#line 1264
        }

#line 1269
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 1233
    }

#line 1271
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

#line 1287
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 1287
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 1287
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 1287
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 1287
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 1287
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 3462
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 3462
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 3462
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


#line 72 "shaders/include/pt_core.slang"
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


#line 64 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1568
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1568
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1956
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S81 = (as_type<float>((0U)));

#line 1959
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S81;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S81;
    return;
}


#line 137
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 139
    bool _S82;
    if(depth_2 > 0U)
    {

#line 140
        _S82 = limit_0 > 0.0f;

#line 140
    }
    else
    {

#line 140
        _S82 = false;

#line 140
    }

#line 140
    float3 _S83;

#line 140
    if(_S82)
    {
        float _S84 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S84 > limit_0)
        {

#line 143
            _S83 = c_0 * float3((limit_0 / _S84)) ;

#line 143
        }
        else
        {

#line 143
            _S83 = c_0;

#line 143
        }

#line 140
    }
    else
    {

#line 140
        _S83 = c_0;

#line 140
    }

#line 146
    return _S83;
}


#line 720
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 723
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 722
    }
    else
    {

#line 724
        if(cls_1 == 0U)
        {

#line 725
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 724
        }
        else
        {

#line 726
            if(cls_1 == 1U)
            {

#line 727
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 726
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 726
            }

#line 724
        }

#line 722
    }

#line 730
    return;
}


#line 691
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 691
    float3 _S85 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S85;
    if(lightingCompiled_0)
    {

#line 696
        Parts_file_0(this_2, depth_4, cls_2, _S85);

#line 695
    }

    return;
}


#line 346
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_11)
{

#line 346
    bool _S86;

    if(any(isnan(rad_0)))
    {

#line 348
        _S86 = true;

#line 348
    }
    else
    {

#line 348
        _S86 = any(isinf(rad_0));

#line 348
    }

#line 348
    if(_S86)
    {

#line 349
        return;
    }

#line 350
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S87 = kernelContext_11->lighting_0+o_0;

#line 351
    *_S87 = *_S87 + rad_0.x;
    float device* _S88 = kernelContext_11->lighting_0+(o_0 + 1U);

#line 352
    *_S88 = *_S88 + rad_0.y;
    float device* _S89 = kernelContext_11->lighting_0+(o_0 + 2U);

#line 353
    *_S89 = *_S89 + rad_0.z;
    return;
}


#line 407
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_12)
{
    uint w_2 = kernelContext_12->params_0[int(24)];
    uint h_1 = kernelContext_12->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_1)), h_1 - 1U);
    return;
}


#line 400
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_13)
{
    uint o_1 = 3U * (j_1 * kernelContext_13->params_0[int(24)] + i_3);
    return float3(kernelContext_13->envPixels_0[o_1], kernelContext_13->envPixels_0[o_1 + 1U], kernelContext_13->envPixels_0[o_1 + 2U]);
}


#line 313
float lum_0(float3 c_3)
{

#line 313
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 451
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 453
    thread uint j_2;

#line 453
    envCoords_0(d_1, &i_4, &j_2, kernelContext_14);

#line 453
    float3 _S90 = envTexel_0(i_4, j_2, kernelContext_14);

    float _S91 = lum_0(_S90);

#line 455
    float _S92 = pf_0(26U, kernelContext_14);

#line 455
    return _S91 * _S92;
}


#line 426
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_2 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S93 = h_2 - 1U;

#line 433
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S93));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S94 = int(w_3);

#line 438
    int _S95 = i0_0 % _S94;

#line 438
    int _S96 = (_S95 + _S94) % _S94;

#line 438
    uint x0_0 = uint(_S96);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S93)));
    uint _S97 = min(y0_0 + 1U, _S93);

#line 441
    float3 _S98 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 441
    float3 _S99 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 441
    float3 _S100 = envTexel_0(x0_0, _S97, kernelContext_15);

#line 441
    float3 _S101 = envTexel_0(x1_0, _S97, kernelContext_15);

#line 446
    float3 _S102 = float3(tx_0) ;

#line 446
    return mix(mix(_S98, _S99, _S102), mix(_S100, _S101, _S102), float3(ty_0) );
}


#line 417
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_16)
{
    thread uint i_5;

#line 419
    thread uint j_3;

#line 419
    envCoords_0(d_3, &i_5, &j_3, kernelContext_16);

#line 419
    float3 _S103 = envTexel_0(i_5, j_3, kernelContext_16);

    return _S103;
}


#line 53 "shaders/include/guiding.slang"
uint guideCellHash_0(int3 c_4, uint thread* tag_0)
{
    uint ux_0 = (as_type<uint>((c_4.x)));
    uint uy_0 = (as_type<uint>((c_4.y)));
    uint uz_0 = (as_type<uint>((c_4.z)));
    uint h_3 = ((ux_0 * 73856093U) ^ (uy_0 * 19349663U)) ^ (uz_0 * 83492791U);

    uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

    uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;
    uint h_6 = h_5 ^ (h_5 >> 16U);
    uint t_0 = ((ux_0 * 2654435761U) ^ (uy_0 * 2246822519U)) ^ (uz_0 * 3266489917U);
    uint t_1 = t_0 ^ (t_0 >> 16U);

#line 65
    uint _S104;
    if(t_1 == 0U)
    {

#line 66
        _S104 = 1U;

#line 66
    }
    else
    {

#line 66
        _S104 = t_1;

#line 66
    }

#line 66
    *tag_0 = _S104;
    return h_6 & 16383U;
}


#line 29
float2 guideEqualAreaSphereToSquare_0(float3 d_4)
{
    float _S105 = d_4.x;

#line 31
    float x_1 = abs(_S105);
    float _S106 = d_4.y;

#line 32
    float y_0 = abs(_S106);
    float _S107 = d_4.z;
    float r_2 = sqrt(max(1.0f - min(abs(_S107), 1.0f), 0.0f));
    float _S108 = max(x_1, y_0);

#line 35
    float b_0;
    if(_S108 == 0.0f)
    {

#line 36
        b_0 = 0.0f;

#line 36
    }
    else
    {

#line 36
        b_0 = min(x_1, y_0) / _S108;

#line 36
    }
    float phi_0 = atan(b_0) * 0.63661974668502808f;

#line 37
    float phi_1;
    if(x_1 < y_0)
    {

#line 38
        phi_1 = 1.0f - phi_0;

#line 38
    }
    else
    {

#line 38
        phi_1 = phi_0;

#line 38
    }

    float v_3 = phi_1 * r_2;
    float u_1 = r_2 - v_3;

#line 41
    float u_2;

#line 41
    float v_4;
    if(_S107 < 0.0f)
    {


        float _S109 = 1.0f - u_1;

#line 46
        u_2 = 1.0f - v_3;

#line 46
        v_4 = _S109;

#line 42
    }
    else
    {

#line 42
        u_2 = u_1;

#line 42
        v_4 = v_3;

#line 42
    }

#line 48
    if(_S105 < 0.0f)
    {

#line 48
        u_2 = - u_2;

#line 48
    }
    if(_S106 < 0.0f)
    {

#line 49
        v_4 = - v_4;

#line 49
    }
    return float2(saturate(0.5f * (u_2 + 1.0f)), saturate(0.5f * (v_4 + 1.0f)));
}


#line 70
uint guideDirBin_0(float3 dir_1)
{
    float2 uv_0 = guideEqualAreaSphereToSquare_0(dir_1);


    return min(uint(uv_0.y * 8.0f), 7U) * 8U + min(uint(uv_0.x * 8.0f), 7U);
}



void guideRecord_0(uint device* grid_0, uint writeHalf_0, float3 p_3, float3 dir_2, float invCellSize_0, float radLum_0)
{

#line 80
    bool _S110;

    if(!(radLum_0 > 9.9999997473787516e-06f))
    {

#line 82
        _S110 = true;

#line 82
    }
    else
    {

#line 82
        _S110 = isinf(radLum_0);

#line 82
    }

#line 82
    if(_S110)
    {

#line 82
        _S110 = true;

#line 82
    }
    else
    {

#line 82
        _S110 = isnan(radLum_0);

#line 82
    }

#line 82
    if(_S110)
    {

#line 83
        return;
    }
    thread uint tag_1;
    uint cell_0 = guideCellHash_0(int3(floor(p_3 * float3(invCellSize_0) )), &tag_1);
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
        _S110 = prevTag_0 != tag_1;

#line 90
    }
    else
    {

#line 90
        _S110 = false;

#line 90
    }

#line 90
    if(_S110)
    {

#line 91
        return;
    }

    uint _S111 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + guideDirBin_0(dir_2)))), clamp(uint(radLum_0 * 128.0f) + 1U, 1U, 32768U), memory_order_relaxed);
    uint _S112 = atomic_fetch_add_explicit(((atomic_uint device*)(grid_0+(cellBase_0 + 72U))), 1U, memory_order_relaxed);
    return;
}


#line 165 "shaders/include/pt_core.slang"
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 179
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_17)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 163
float3 vertexPos_0(uint v_5, KernelContext_0 thread* kernelContext_18)
{

#line 163
    uint _S113 = 3U * v_5;

#line 163
    return float3(kernelContext_18->positions_0[_S113], kernelContext_18->positions_0[_S113 + 1U], kernelContext_18->positions_0[_S113 + 2U]);
}


#line 188
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_4)
{
    return float3(dot(xf_1->r0_0.xyz, p_4) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_4) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_4) + xf_1->r2_0.w);
}


#line 482
float3 sampleTexture_0(uint tex_0, float2 uv_1, float footprint_0, KernelContext_0 thread* kernelContext_19)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_19->texInfo_0[ti_0 + 1U], kernelContext_19->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_19->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_19->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_1), level((lod_0)))).xyz;
}


#line 758
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_20)
{
    uint _S114 = instIdx_0 * 16U;

#line 760
    uint mi_0 = kernelContext_20->instances_0[_S114 + 2U] * 56U;
    float op_0 = kernelContext_20->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_20->materials_0[mi_0 + 23U]);

#line 762
    bool _S115;
    if(tex_1 > 0U)
    {

#line 763
        _S115 = op_0 > 0.0f;

#line 763
    }
    else
    {

#line 763
        _S115 = false;

#line 763
    }

#line 763
    float op_1;

#line 763
    if(_S115)
    {
        uint tri_0 = kernelContext_20->instances_0[_S114 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_20->instances_0[_S114];
        float2 uv0_0 = float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0) + 1U]);
        uint _S116 = tri_0 + 1U;
        uint _S117 = tri_0 + 2U;

#line 769
        float3 _S118 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S116] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S116] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S117] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S117] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_20);

#line 769
        op_1 = op_0 * _S118.x;

#line 763
    }
    else
    {

#line 763
        op_1 = op_0;

#line 763
    }

#line 772
    return op_1;
}


#line 69
constant bool fc_sssCompiled_0 [[function_constant(2)]];
constant bool sssCompiled_0 = is_function_constant_defined(fc_sssCompiled_0) ? fc_sssCompiled_0 : true;

#line 20995 "hlsl.meta.slang"
struct RayDesc_0
{
    float3 Origin_0;
    float TMin_0;
    float3 Direction_0;
    float TMax_0;
};


#line 777 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_5, float tmax_0, KernelContext_0 thread* kernelContext_21)
{

#line 777
    bool _S119;

    if(!alphaCompiled_0)
    {

#line 779
        _S119 = true;

#line 779
    }
    else
    {

#line 779
        _S119 = kernelContext_21->params_0[int(81)] == 0U;

#line 779
    }

#line 779
    if(_S119)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_2;
        (&ray_0)->Direction_0 = d_5;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_21->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 788
            bool _S120 = ((&q_1)->next());

#line 788
            if(_S120)
            {
            }
            else
            {

#line 788
                break;
            }

#line 788
        }
        uint _S121 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 789
        return _S121 == 1U;
    }

#line 789
    uint layer_0 = 0U;

#line 789
    float3 _S122 = o_2;

#line 789
    float _S123 = tmax_0;

    for(;;)
    {

#line 791
        if(layer_0 < 8U)
        {
        }
        else
        {

#line 791
            break;
        }
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S122;
        (&ray_1)->Direction_0 = d_5;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S123;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_21->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 800
            bool _S124 = ((&q_2)->next());

#line 800
            if(_S124)
            {
            }
            else
            {

#line 800
                break;
            }

#line 800
        }
        uint _S125 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 801
        if(_S125 != 1U)
        {

#line 802
            return false;
        }

#line 803
        uint _S126 = ((&q_2)->get_committed_instance_id());

#line 803
        uint _S127 = ((&q_2)->get_committed_primitive_id());

#line 803
        float2 _S128 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 803
        float _S129 = opacityAt_0(_S126, _S127, _S128, kernelContext_21);
        if(_S129 >= 1.0f)
        {

#line 805
            return true;
        }
        uint h_7 = (((((((as_type<uint>((_S122.x))) * 73856093U) ^ ((as_type<uint>((_S122.y))) * 19349663U)) ^ ((as_type<uint>((_S122.z))) * 83492791U)) ^ ((as_type<uint>((d_5.x))) * 2654435761U)) ^ ((as_type<uint>((d_5.y))) * 40503U)) ^ ((as_type<uint>((d_5.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_8 = (h_7 ^ (h_7 >> 16U)) * 2146121005U;

        uint h_9 = (h_8 ^ (h_8 >> 15U)) * 2221713035U;

        if((float((h_9 ^ (h_9 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S129)
        {

#line 814
            return true;
        }

#line 815
        float _S130 = ((&q_2)->get_committed_distance());

#line 815
        float adv_0 = _S130 + 9.9999997473787516e-05f;
        float3 _S131 = _S122 + d_5 * float3(adv_0) ;
        float _S132 = _S123 - adv_0;
        if(_S132 <= 0.0f)
        {

#line 819
            return false;
        }

#line 791
        layer_0 = layer_0 + 1U;

#line 791
        _S122 = _S131;

#line 791
        _S123 = _S132;

#line 791
    }

#line 821
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_5, float3 ng_0, float rayT_0)
{

    return p_5 + ng_0 * float3(max(max(max(abs(p_5.x), abs(p_5.y)), max(abs(p_5.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1569 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1569
    return pixel_4 * 80U + 56U;
}


#line 224
float3 vertexNormal_0(uint v_6, KernelContext_0 thread* kernelContext_22)
{

#line 224
    uint _S133 = 3U * v_6;

#line 224
    return float3(kernelContext_22->vnormals_0[_S133], kernelContext_22->vnormals_0[_S133 + 1U], kernelContext_22->vnormals_0[_S133 + 2U]);
}


#line 172
struct NormalXform_0
{
    float3 c0_0;
    float3 c1_0;
    float3 c2_0;
};


#line 196
NormalXform_0 makeNormalXform_0(const InstXform_0 thread* xf_2)
{
    float3 _S134 = xf_2->r1_0.xyz;

#line 198
    float3 _S135 = xf_2->r2_0.xyz;

#line 198
    float3 c0_1 = cross(_S134, _S135);
    float3 _S136 = xf_2->r0_0.xyz;

#line 199
    float s_3;

#line 199
    if((dot(_S136, c0_1)) < 0.0f)
    {

#line 199
        s_3 = -1.0f;

#line 199
    }
    else
    {

#line 199
        s_3 = 1.0f;

#line 199
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_3)  * c0_1;
    (&nx_0)->c1_0 = float3(s_3)  * cross(_S135, _S136);
    (&nx_0)->c2_0 = float3(s_3)  * cross(_S136, _S134);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_0, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_6, float3 n_1)
{
    float l_0 = dot(n_1, n_1);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S137 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_6, _S137), 0.0f))  * _S137;
}

float3 shadingPointOffset_0(float3 p_6, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S138 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S139 = float3(b1_0) ;

#line 20
    float3 _S140 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S138 * n0_0 + _S139 * n1_0 + _S140 * n2_0, ng_1)) < 0.0f)
    {

#line 24
        s_4 = -1.0f;

#line 24
    }
    else
    {

#line 24
        s_4 = 1.0f;

#line 24
    }
    return p_6 + _S138 * terminatorLift_0(p_6 - p0_0, float3(s_4)  * n0_0) + _S139 * terminatorLift_0(p_6 - p1_0, float3(s_4)  * n1_0) + _S140 * terminatorLift_0(p_6 - p2_0, float3(s_4)  * n2_0);
}


#line 75 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 327
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_23)
{

#line 327
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 20U + 5888U + 2U * inst_0 + 1U];
}


#line 326
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_24)
{

#line 326
    return kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 20U + 5888U + 2U * inst_1];
}


uint emitterLightGroup_0(float packed_0)
{

#line 330
    return uint(floor(max(packed_0, 0.0f) * 0.5f)) & 7U;
}


#line 331
float emitterSpreadCos_0(float packed_1)
{

#line 331
    return packed_1 - float(emitterLightGroup_0(packed_1) * 2U);
}

float areaSpreadFactor_0(float cosOut_0, float packed_2)
{
    float cosHalf_0 = emitterSpreadCos_0(packed_2);
    if(cosHalf_0 <= 0.0f)
    {

#line 338
        return 1.0f;
    }

#line 339
    if(cosOut_0 <= cosHalf_0)
    {

#line 340
        return 0.0f;
    }

    return saturate((cosOut_0 - cosHalf_0) / max(1.0f - cosHalf_0, 9.9999997473787516e-05f)) * (1.0f / max(1.0f - cosHalf_0 * cosHalf_0, 9.9999997473787516e-05f));
}


#line 912
float3 unpackOct16_0(uint packed_3)
{
    float x_2 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_1 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S141 = 1.0f - abs(x_2) - abs(y_1);

#line 916
    thread float3 n_2 = float3(x_2, y_1, _S141);
    if(_S141 < 0.0f)
    {

#line 917
        float _S142;

        if((n_2.x) >= 0.0f)
        {

#line 919
            _S142 = 1.0f;

#line 919
        }
        else
        {

#line 919
            _S142 = -1.0f;

#line 919
        }

#line 919
        float _S143;

#line 919
        if((n_2.y) >= 0.0f)
        {

#line 919
            _S143 = 1.0f;

#line 919
        }
        else
        {

#line 919
            _S143 = -1.0f;

#line 919
        }
        n_2.xy = (float2(1.0f)  - abs(n_2.yx)) * float2(_S142, _S143);

#line 917
    }

#line 922
    return normalize(n_2);
}


#line 945
float lightTreeImportance_0(uint treeBase_0, uint nodeIdx_0, float3 p_7, float3 n_3, bool isTransmissive_0, KernelContext_0 thread* kernelContext_25)
{
    uint o_3 = treeBase_0 + nodeIdx_0 * 16U;
    float3 bmin_0 = float3(kernelContext_25->emitCdf_0[o_3], kernelContext_25->emitCdf_0[o_3 + 1U], kernelContext_25->emitCdf_0[o_3 + 2U]);
    float energy_0 = kernelContext_25->emitCdf_0[o_3 + 3U];
    float3 bmax_0 = float3(kernelContext_25->emitCdf_0[o_3 + 4U], kernelContext_25->emitCdf_0[o_3 + 5U], kernelContext_25->emitCdf_0[o_3 + 6U]);
    float cosThetaO_0 = kernelContext_25->emitCdf_0[o_3 + 7U];
    float3 axis_0 = float3(kernelContext_25->emitCdf_0[o_3 + 8U], kernelContext_25->emitCdf_0[o_3 + 9U], kernelContext_25->emitCdf_0[o_3 + 10U]);
    float cosThetaE_0 = kernelContext_25->emitCdf_0[o_3 + 11U];
    uint flags_1 = (as_type<uint>((kernelContext_25->emitCdf_0[o_3 + 14U])));
    float sinThetaO_0 = kernelContext_25->emitCdf_0[o_3 + 15U];

    if(energy_0 <= 0.0f)
    {

#line 958
        return 0.0f;
    }

#line 958
    float3 _S144 = float3(0.5f) ;


    float r_3 = length(_S144 * (bmax_0 - bmin_0)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S144 * (bmin_0 + bmax_0) - p_7;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S145 = max(dist2_0, r_3 * r_3);



    bool _S146 = dist_0 > r_3;

#line 971
    float cosU_0;

#line 971
    float sinU_0;

#line 971
    if(_S146)
    {
        float _S147 = min(r_3 * invDist_0, 1.0f);

#line 973
        cosU_0 = sqrt(max(0.0f, 1.0f - _S147 * _S147));

#line 973
        sinU_0 = _S147;

#line 971
    }
    else
    {

#line 971
        cosU_0 = 0.0f;

#line 971
        sinU_0 = 1.0f;

#line 971
    }

#line 971
    bool _S148;

#line 978
    if(!isTransmissive_0)
    {

#line 978
        _S148 = _S146;

#line 978
    }
    else
    {

#line 978
        _S148 = false;

#line 978
    }

#line 978
    float cosIPrime_0;

#line 978
    if(_S148)
    {
        float cosI_0 = clamp(dot(n_3, ddir_0), -1.0f, 1.0f);
        if(cosI_0 < cosU_0)
        {

#line 981
            cosIPrime_0 = max(cosI_0 * cosU_0 + sqrt(max(0.0f, 1.0f - cosI_0 * cosI_0)) * sinU_0, 0.0f);

#line 981
        }
        else
        {

#line 981
            cosIPrime_0 = 1.0f;

#line 981
        }

#line 978
    }
    else
    {

#line 978
        cosIPrime_0 = 1.0f;

#line 978
    }

#line 987
    if(cosIPrime_0 <= 0.0f)
    {

#line 988
        return 0.0f;
    }

    if((flags_1 & 1U) == 0U)
    {

#line 991
        _S148 = _S146;

#line 991
    }
    else
    {

#line 991
        _S148 = false;

#line 991
    }

#line 991
    float emitFactor_0;

#line 991
    if(_S148)
    {

        if((flags_1 & 2U) != 0U)
        {

#line 994
            emitFactor_0 = clamp(abs(dot(axis_0, ddir_0)), 0.0f, 1.0f);

#line 994
        }
        else
        {

#line 994
            emitFactor_0 = clamp(- dot(axis_0, ddir_0), -1.0f, 1.0f);

#line 994
        }

#line 994
        float cosT1_0;

#line 994
        float sinT1_0;



        if(emitFactor_0 < cosU_0)
        {

            float cosT1_1 = clamp(emitFactor_0 * cosU_0 + sqrt(max(0.0f, 1.0f - emitFactor_0 * emitFactor_0)) * sinU_0, -1.0f, 1.0f);
            float _S149 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 1002
            cosT1_0 = cosT1_1;

#line 1002
            sinT1_0 = _S149;

#line 998
        }
        else
        {

#line 998
            cosT1_0 = 1.0f;

#line 998
            sinT1_0 = 0.0f;

#line 998
        }

#line 998
        float cosTPrime_0;

#line 1005
        if(cosT1_0 < cosThetaO_0)
        {

#line 1005
            cosTPrime_0 = clamp(cosT1_0 * cosThetaO_0 + sinT1_0 * sinThetaO_0, -1.0f, 1.0f);

#line 1005
        }
        else
        {

#line 1005
            cosTPrime_0 = 1.0f;

#line 1005
        }

        if(cosTPrime_0 <= cosThetaE_0)
        {

#line 1008
            return 0.0f;
        }

#line 1008
        emitFactor_0 = max(cosTPrime_0, 9.9999997473787516e-05f);

#line 991
    }
    else
    {

#line 991
        emitFactor_0 = 1.0f;

#line 991
    }

#line 1011
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S145;
}


#line 1055
float lightTreePdf_0(uint triIdx_0, float3 p_8, float3 n_4, bool isTransmissive_1, KernelContext_0 thread* kernelContext_26)
{
    uint emitterCount_0 = kernelContext_26->params_0[int(23)];
    uint treeNodes_0 = kernelContext_26->params_0[int(111)];

#line 1058
    bool _S150;
    if(treeNodes_0 == 0U)
    {

#line 1059
        _S150 = true;

#line 1059
    }
    else
    {

#line 1059
        _S150 = triIdx_0 >= emitterCount_0;

#line 1059
    }

#line 1059
    if(_S150)
    {

#line 1060
        return 0.0f;
    }

#line 1061
    uint treeBase_1 = 2U * emitterCount_0;

    uint _S151 = (as_type<uint>((kernelContext_26->emitCdf_0[treeBase_1 + treeNodes_0 * 16U + triIdx_0])));

#line 1063
    uint node_0 = 0U;

#line 1063
    uint step_0 = 0U;

#line 1063
    float pdf_0 = 1.0f;

#line 1063
    uint trail_0 = _S151;


    for(;;)
    {

#line 1066
        if(step_0 < 34U)
        {
        }
        else
        {

#line 1066
            break;
        }
        uint o_4 = treeBase_1 + node_0 * 16U;
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_26->emitCdf_0[o_4 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 1071
            return pdf_0;
        }

#line 1072
        uint left_0 = (as_type<uint>((kernelContext_26->emitCdf_0[o_4 + 12U])));

#line 1072
        float _S152 = lightTreeImportance_0(treeBase_1, left_0, p_8, n_4, isTransmissive_1, kernelContext_26);

#line 1072
        float _S153 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_8, n_4, isTransmissive_1, kernelContext_26);



        float sum_0 = _S152 + _S153;
        if(sum_0 <= 0.0f)
        {

#line 1078
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_1 = pdf_0 * (_S153 / sum_0);

#line 1083
            node_0 = rightOrLeaf_0;

#line 1083
            pdf_0 = pdf_1;

#line 1081
        }
        else
        {

#line 1088
            float pdf_2 = pdf_0 * (_S152 / sum_0);

#line 1088
            node_0 = left_0;

#line 1088
            pdf_0 = pdf_2;

#line 1081
        }

#line 1066
        step_0 = step_0 + 1U;

#line 1066
        trail_0 = trail_1;

#line 1066
    }

#line 1092
    return 0.0f;
}


#line 1110
float3 spectralWeight_0(float u_3)
{
    float lam_0 = 660.0f - 220.0f * u_3;
    float dr_0 = (lam_0 - 615.0f) / 42.0f;
    float dv_0 = (lam_0 - 445.0f) / 16.0f;
    float dg_0 = (lam_0 - 540.0f) / 42.0f;
    float db_0 = (lam_0 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}



float dispersiveIor_0(float ior_0, float dispersion_0, float u_4)
{
    float lam_1 = 660.0f - 220.0f * u_4;


    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 282
void basis_0(float3 n_5, float3 thread* t_2, float3 thread* b_1)
{

#line 282
    float3 a_1;

    if((abs(n_5.x)) > 0.89999997615814209f)
    {

#line 284
        a_1 = float3(0.0f, 1.0f, 0.0f);

#line 284
    }
    else
    {

#line 284
        a_1 = float3(1.0f, 0.0f, 0.0f);

#line 284
    }
    float3 _S154 = normalize(cross(n_5, a_1));

#line 285
    *b_1 = _S154;
    *t_2 = cross(_S154, n_5);
    return;
}


#line 269
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 273
        return 1.0f;
    }

#line 274
    float cost_0 = sqrt(1.0f - s2_0);
    float _S155 = eta_0 * cost_0;

#line 275
    float rs_0 = (cosi_0 - _S155) / (cosi_0 + _S155);
    float _S156 = eta_0 * cosi_0;

#line 276
    float rp_0 = (_S156 - cost_0) / (_S156 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 324
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_27)
{

#line 324
    return (as_type<float>((kernelContext_27->lights_0[kernelContext_27->params_0[int(5)] * 20U + i_6])));
}


#line 525
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_28)
{
    float x_3 = saturate(cosO_0) * 31.0f;
    float y_2 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S157 = min(uint(x_3), 30U);
    uint _S158 = min(uint(y_2), 30U);
    float fx_1 = x_3 - float(_S157);
    float fy_1 = y_2 - float(_S158);
    uint _S159 = _S158 * 32U + _S157;

#line 533
    float _S160 = albedoAt_0(_S159, kernelContext_28);

#line 533
    float _S161 = albedoAt_0(_S159 + 1U, kernelContext_28);

#line 533
    float a_2 = mix(_S160, _S161, fx_1);
    uint _S162 = (_S158 + 1U) * 32U + _S157;

#line 534
    float _S163 = albedoAt_0(_S162, kernelContext_28);

#line 534
    float _S164 = albedoAt_0(_S162 + 1U, kernelContext_28);
    return mix(a_2, mix(_S163, _S164, fx_1), fy_1);
}


#line 552
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_1, bool outside_0, KernelContext_0 thread* kernelContext_29)
{
    float x_4 = saturate(cosO_1) * 15.0f;
    float y_3 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_1 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S165 = min(uint(x_4), 14U);
    uint _S166 = min(uint(y_3), 14U);
    uint z0_0 = uint(z_0);
    float _S167 = x_4 - float(_S165);
    float _S168 = y_3 - float(_S166);
    float fz_0 = z_0 - float(z0_0);

#line 562
    uint k_0;
    if(outside_0)
    {

#line 563
        k_0 = 0U;

#line 563
    }
    else
    {

#line 563
        k_0 = 9U;

#line 563
    }

#line 563
    uint _S169 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_5;

#line 564
    k_0 = 0U;
    for(;;)
    {

#line 565
        if(k_0 < 2U)
        {
        }
        else
        {

#line 565
            break;
        }

        uint _S170 = 1280U + (_S169 + ((z0_0 + k_0) * 16U + _S166) * 16U + _S165);

#line 568
        float _S171 = albedoAt_0(_S170, kernelContext_29);

#line 568
        float _S172 = albedoAt_0(_S170 + 1U, kernelContext_29);

#line 568
        float a_3 = mix(_S171, _S172, _S167);
        uint _S173 = _S170 + 16U;

#line 569
        float _S174 = albedoAt_0(_S173, kernelContext_29);

#line 569
        float _S175 = albedoAt_0(_S173 + 1U, kernelContext_29);
        c_5[k_0] = mix(a_3, mix(_S174, _S175, _S167), _S168);

#line 565
        k_0 = k_0 + 1U;

#line 565
    }

#line 572
    return mix(c_5[int(0)], c_5[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_4, KernelContext_0 thread* kernelContext_30)
{
    float x_5 = saturate(cosO_2) * 15.0f;
    float y_4 = saturate(r_4) * 15.0f;
    uint _S176 = min(uint(x_5), 14U);
    uint _S177 = min(uint(y_4), 14U);
    float fx_2 = x_5 - float(_S176);
    float fy_2 = y_4 - float(_S177);
    uint _S178 = 1024U + _S177 * 16U + _S176;

#line 584
    float _S179 = albedoAt_0(_S178, kernelContext_30);

#line 584
    float _S180 = albedoAt_0(_S178 + 1U, kernelContext_30);

#line 584
    float a_4 = mix(_S179, _S180, fx_2);
    uint _S181 = 1024U + (_S177 + 1U) * 16U + _S176;

#line 585
    float _S182 = albedoAt_0(_S181, kernelContext_30);

#line 585
    float _S183 = albedoAt_0(_S181 + 1U, kernelContext_30);
    return mix(a_4, mix(_S182, _S183, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S184 = rgb_0.x;

#line 58
    float _S185 = rgb_0.y;

#line 58
    float _S186 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S184 - 0.014611000195145607f * _S185 + 0.039239998906850815f * _S186, -0.17695799469947815f * _S184 + 1.2392250299453735f * _S185 - 0.0622670017182827f * _S186, 0.048197001218795776f * _S184 - 0.034299999475479126f * _S185 + 0.98610299825668335f * _S186), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S187 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S187;
    float _S188 = n1_1 * cos1_0;

#line 110
    float _S189 = n2_1 * _S187;

#line 110
    *rs_1 = (_S188 - _S189) / max(_S188 + _S189, 9.99999997475242708e-07f);
    float _S190 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S190 - n1_1 * *cos2_0) / max(_S190 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
    return;
}


float airyReflectancePol_0(float r12_0, float r23_0, float cosDelta_0)
{
    float r12Sq_0 = r12_0 * r12_0;
    float r23Sq_0 = r23_0 * r23_0;
    float cross2_0 = 2.0f * r12_0 * r23_0 * cosDelta_0;


    return saturate((r12Sq_0 + r23Sq_0 + cross2_0) / max(1.0f + r12Sq_0 * r23Sq_0 + cross2_0, 9.99999997475242708e-07f));
}




float evalThinFilmAirySingle_0(float cosI_1, float iorFilm_0, float thicknessNm_0, float iorBase_0, float metallic_0, float baseF0Lam_0, float lamNm_0)
{

#line 139
    if(thicknessNm_0 <= 0.0010000000474974513f)
    {

#line 140
        return mix(fresnelDielectric_0(cosI_1, iorBase_0), baseF0Lam_0, metallic_0);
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
    float _S191 = lam_3 - 442.0f;

#line 22
    float _S192;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S192 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S192 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S191 * _S192;
    float _S193 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S192 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S192 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S193 * _S192;
    float _S194 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S192 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S192 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S194 * _S192;
    float x_6 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S195 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S192 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S192 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S195 * _S192;
    float _S196 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S192 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S192 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S196 * _S192;
    float y_5 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S197 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S192 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S192 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S197 * _S192;
    float _S198 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S192 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S192 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S198 * _S192;

    return float3(x_6, y_5, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S199 = xyz_0.x;

#line 43
    float _S200 = xyz_0.y;

#line 43
    float _S201 = xyz_0.z;



    return float3(3.2404541969299316f * _S199 - 1.5371384620666504f * _S200 - 0.49853140115737915f * _S201, -0.96926599740982056f * _S199 + 1.8760107755661011f * _S200 + 0.041556000709533691f * _S201, 0.055643398314714432f * _S199 - 0.20402589440345764f * _S200 + 1.057225227355957f * _S201) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_2, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_1, float3 albedo_0)
{

#line 177
    float3 _S202 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S202;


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

        float3 acc_1 = acc_0 + float3(evalThinFilmAirySingle_0(cosI_2, iorFilm_1, thicknessNm_1, iorBase_1, metallic_1, baseF0_0, lam_5))  * spectralCmfRgb_0(lam_5);

#line 180
        k_1 = k_1 + 1U;

#line 180
        acc_0 = acc_1;

#line 180
    }

#line 187
    return saturate(acc_0 * float3(0.125f) );
}


#line 226 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_1, float u2_1)
{
    float r_5 = sqrt(u1_1);
    float phi_2 = 6.2831854820251465f * u2_1;
    return float3(r_5 * cos(phi_2), r_5 * sin(phi_2), sqrt(max(0.0f, 1.0f - u1_1)));
}


#line 212
float3 transformPoint_0(uint base_1, float3 p_9, KernelContext_0 thread* kernelContext_31)
{

#line 212
    InstXform_0 _S203 = loadInstXform_0(base_1, kernelContext_31);

#line 212
    thread InstXform_0 _S204 = _S203;

#line 212
    float3 _S205 = xformPoint_0(&_S204, p_9);

    return _S205;
}


#line 1345
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_32)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_32->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_32->instances_0[inst_2];
    uint _S206 = inst_2 + 4U;

#line 1350
    float3 _S207 = vertexPos_0(kernelContext_32->indices_0[tri_1] + vo_1, kernelContext_32);

#line 1350
    float3 _S208 = transformPoint_0(_S206, _S207, kernelContext_32);

#line 1350
    float3 _S209 = vertexPos_0(kernelContext_32->indices_0[tri_1 + 1U] + vo_1, kernelContext_32);

#line 1350
    float3 _S210 = transformPoint_0(_S206, _S209, kernelContext_32);

#line 1350
    float3 _S211 = vertexPos_0(kernelContext_32->indices_0[tri_1 + 2U] + vo_1, kernelContext_32);

#line 1350
    float3 _S212 = transformPoint_0(_S206, _S211, kernelContext_32);


    float3 c_6 = cross(_S210 - _S208, _S212 - _S208);
    float l2_0 = dot(c_6, c_6);

#line 1354
    float3 _S213;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1355
        _S213 = c_6 * float3(rsqrt(l2_0)) ;

#line 1355
    }
    else
    {

#line 1355
        _S213 = float3(0.0f, 1.0f, 0.0f);

#line 1355
    }

#line 1355
    return _S213;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_33)
{

#line 1373
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1376
    uint hop_0 = 0U;

#line 1376
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1377
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1377
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1381
            return false;
        }

#line 1382
        thread RayDesc_0 r_6;
        (&r_6)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_6)->Direction_0 = rd_0;
        (&r_6)->TMin_0 = 0.0f;
        (&r_6)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_6.Origin_0), (r_6.Direction_0), (r_6.TMin_0), (r_6.TMax_0) }, (kernelContext_33->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1389
            bool _S214 = ((&q_3)->next());

#line 1389
            if(_S214)
            {
            }
            else
            {

#line 1389
                break;
            }

#line 1389
        }
        uint _S215 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1390
        if(_S215 != 1U)
        {

#line 1391
            return false;
        }

#line 1392
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S216 = ((&q_3)->get_committed_instance_id());

#line 1393
        if(_S216 == targetInst_0)
        {
            uint prim_1 = ((&q_3)->get_committed_primitive_id());

#line 1395
            float3 _S217 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_33);

            if((dot(rd_0, _S217)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S217;
                *exitPrim_0 = prim_1;
                float2 _S218 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1402
                *exitBary_0 = _S218;
                return true;
            }

#line 1393
        }

#line 1406
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1377
        hop_0 = hop_0 + 1U;

#line 1377
        walked_0 = walked_1;

#line 1377
    }

#line 1408
    return false;
}


#line 219
float3 transformNormal_0(uint base_2, float3 n_6, KernelContext_0 thread* kernelContext_34)
{

#line 219
    InstXform_0 _S219 = loadInstXform_0(base_2, kernelContext_34);

#line 219
    thread InstXform_0 _S220 = _S219;

#line 219
    NormalXform_0 _S221 = makeNormalXform_0(&_S220);

#line 219
    thread NormalXform_0 _S222 = _S221;

#line 219
    float3 _S223 = xformNormal_0(&_S222, n_6);

    return _S223;
}


#line 1413
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_1, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_35)
{
    uint inst_3 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_35->instances_0[inst_3 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_35->instances_0[inst_3];
    uint i0_1 = kernelContext_35->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_35->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_35->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_1.x;
    float b2_1 = bary_1.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1423
    float3 _S224 = vertexNormal_0(i0_1, kernelContext_35);
    float3 _S225 = float3(b0_0)  * _S224;

#line 1424
    float3 _S226 = vertexNormal_0(i1_0, kernelContext_35);

#line 1424
    float3 _S227 = _S225 + float3(b1_1)  * _S226;

#line 1424
    float3 _S228 = vertexNormal_0(i2_0, kernelContext_35);

#line 1424
    float3 nsObj_0 = _S227 + float3(b2_1)  * _S228;

#line 1424
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1426
        float3 _S229 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_35);

        float3 ns_1 = normalize(_S229);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1429
            ns_0 = - ns_1;

#line 1429
        }
        else
        {

#line 1429
            ns_0 = ns_1;

#line 1429
        }

#line 1426
    }
    else
    {

#line 1426
        ns_0 = ngOut_0;

#line 1426
    }

#line 1432
    uint mi_1 = kernelContext_35->instances_0[inst_3 + 2U] * 56U;
    uint texNm_0 = uint(kernelContext_35->materials_0[mi_1 + 13U]);

#line 1433
    bool _S230;
    if(texNm_0 > 0U)
    {

#line 1434
        _S230 = bumpWeight_0 > 0.0099999997764825821f;

#line 1434
    }
    else
    {

#line 1434
        _S230 = false;

#line 1434
    }

#line 1434
    if(_S230)
    {
        uint _S231 = inst_3 + 4U;

#line 1436
        float3 _S232 = vertexPos_0(i0_1, kernelContext_35);

#line 1436
        float3 _S233 = transformPoint_0(_S231, _S232, kernelContext_35);

#line 1436
        float3 _S234 = vertexPos_0(i1_0, kernelContext_35);

#line 1436
        float3 _S235 = transformPoint_0(_S231, _S234, kernelContext_35);

#line 1436
        float3 _S236 = vertexPos_0(i2_0, kernelContext_35);

#line 1436
        float3 _S237 = transformPoint_0(_S231, _S236, kernelContext_35);


        float3 e1_0 = _S235 - _S233;
        float3 e2_0 = _S237 - _S233;
        uint _S238 = 8U * i0_1;

#line 1441
        float2 uv0_1 = float2(kernelContext_35->uvs_0[_S238], kernelContext_35->uvs_0[_S238 + 1U]);
        uint _S239 = 8U * i1_0;
        uint _S240 = 8U * i2_0;
        float2 _S241 = float2(kernelContext_35->uvs_0[_S239], kernelContext_35->uvs_0[_S239 + 1U]) - uv0_1;

#line 1444
        float2 _S242 = float2(kernelContext_35->uvs_0[_S240], kernelContext_35->uvs_0[_S240 + 1U]) - uv0_1;

#line 1444
        float2 uv_2 = uv0_1 + float2(b1_1)  * _S241 + float2(b2_1)  * _S242;


        float _S243 = _S241.x;

#line 1447
        float _S244 = _S242.y;

#line 1447
        float _S245 = _S242.x;

#line 1447
        float _S246 = _S241.y;

#line 1447
        float det_0 = _S243 * _S244 - _S245 * _S246;

#line 1447
        float3 _S247 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S244)  - e2_0 * float3(_S246) ) / _S247;
        float3 dPdv_0 = (e2_0 * float3(_S243)  - e1_0 * float3(_S245) ) / _S247;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1451
            _S230 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1451
        }
        else
        {

#line 1451
            _S230 = false;

#line 1451
        }

#line 1451
        if(_S230)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1454
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1455
                bt_1 = - bt_0;

#line 1455
            }
            else
            {

#line 1455
                bt_1 = bt_0;

#line 1455
            }

#line 1455
            float3 _S248 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_35);

            float3 nt_0 = _S248 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_35->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1458
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1451
        }

#line 1434
    }

#line 1462
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1462
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1462
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_36)
{

#line 1482
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S249 = float3(1.0f) ;

#line 1485
    *rwThr_0 = _S249;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1486
    float3 _S250 = float3(1.0f) ;

    float3 sssAlpha_0 = _S250 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S251 = float3(9.9999997473787516e-05f) ;
    float3 _S252 = _S250 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S249 - sssAlpha_0), _S251)), float3(0.18000000715255737f) , _S249), _S251);


    float _S253 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S254 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S255 = - ngIn_0;

#line 1499
    thread float3 tIn_0;

#line 1499
    thread float3 bIn_0;
    basis_0(_S255, &tIn_0, &bIn_0);
    float _S256 = Rng_next_0(rng_2);

#line 1501
    float _S257 = Rng_next_0(rng_2);

#line 1501
    float3 dLoc_0 = cosineLocal_0(_S256, _S257);

#line 1501
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S255);

#line 1501
    uint step_1 = 0U;

#line 1501
    float3 pos_0 = _S254;


    for(;;)
    {

#line 1504
        if(step_1 < 48U)
        {
        }
        else
        {

#line 1504
            break;
        }
        float3 _S258 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S258.x + _S258.y + _S258.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1509
            return false;
        }

#line 1510
        float3 cpdf_0 = _S258 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S259 = cpdf_0.x;

#line 1512
        uint ch_0;

#line 1512
        if(uc_0 < _S259)
        {

#line 1512
            ch_0 = 0U;

#line 1512
        }
        else
        {

#line 1512
            if(uc_0 < (_S259 + cpdf_0.y))
            {

#line 1512
                ch_0 = 1U;

#line 1512
            }
            else
            {

#line 1512
                ch_0 = 2U;

#line 1512
            }

#line 1512
        }

        float _S260 = Rng_next_0(rng_2);

#line 1514
        float tStep_0 = - log(max(1.0f - _S260, 9.99999997475242708e-07f)) / _S252[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1519
        bool _S261 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_36);
        if(_S261)
        {
            float3 tr_0 = exp(- _S252 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1525
                return false;
            }

#line 1526
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1528
            float3 _S262 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S253, kernelContext_36);
            *nExitShade_0 = _S262;
            return true;
        }

#line 1530
        float3 _S263 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S263;
        float3 tr_1 = exp(- _S252 * _S263);
        float pdfScat_0 = dot(cpdf_0, _S252 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1537
            return false;
        }

#line 1538
        *rwThr_0 = *rwThr_0 * (_S252 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S264 = Rng_next_0(rng_2);

#line 1541
        float cosT_0 = 1.0f - 2.0f * _S264;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S265 = Rng_next_0(rng_2);

#line 1543
        float phi_3 = 6.2831854820251465f * _S265;
        float3 _S266 = float3(sinT_0 * cos(phi_3), sinT_0 * sin(phi_3), cosT_0);


        if(step_1 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S267 = Rng_next_0(rng_2);

#line 1550
            if(_S267 > pr_0)
            {

#line 1551
                return false;
            }

#line 1552
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1547
        }

#line 1504
        uint _S268 = step_1 + 1U;

#line 1504
        rd_1 = _S266;

#line 1504
        step_1 = _S268;

#line 1504
        pos_0 = pos_1;

#line 1504
    }

#line 1555
    return false;
}


#line 66
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 155
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_37)
{
    uint w_4 = kernelContext_37->params_0[int(0)];
    uint _S269 = pixel_5 / w_4;

#line 158
    uint _S270 = _S269 * 32U / kernelContext_37->params_0[int(1)];

#line 158
    uint _S271 = _S270 * 32U;

#line 158
    uint _S272 = pixel_5 % w_4;

#line 158
    uint _S273 = _S272 * 32U / w_4;

#line 158
    uint tile_0 = _S271 + _S273;
    return ((kernelContext_37->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1571
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1571
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1841
void restirGbuffer_0(uint pixel_6, float3 p_10, float3 n_7, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_38)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_38->params_0[int(6)] & 1U);
    *(kernelContext_38->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_38->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_38->restir_0+(co_1 + 8U)) = p_10.x;
    *(kernelContext_38->restir_0+(co_1 + 9U)) = p_10.y;
    *(kernelContext_38->restir_0+(co_1 + 10U)) = p_10.z;
    *(kernelContext_38->restir_0+(co_1 + 11U)) = n_7.x;
    *(kernelContext_38->restir_0+(co_1 + 12U)) = n_7.y;
    *(kernelContext_38->restir_0+(co_1 + 13U)) = n_7.z;
    *(kernelContext_38->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_38->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1594
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S274 = Rng_next_0(rng_3);

#line 1602
    float angle_0 = _S274 * 6.2831854820251465f;
    float _S275 = Rng_next_0(rng_3);

#line 1603
    float rad_1 = sqrt(_S275) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1605
    bool _S276;
    if((*dx_0) != int(0))
    {

#line 1606
        _S276 = true;

#line 1606
    }
    else
    {

#line 1606
        _S276 = (*dy_0) != int(0);

#line 1606
    }

#line 1606
    return _S276;
}


#line 1574
bool restirCompatible_0(uint ro_1, float3 p_11, float3 n_8, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_39)
{
    if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1577
        return false;
    }
    if((dot(float3(*(kernelContext_39->restir_0+(ro_1 + 11U)), *(kernelContext_39->restir_0+(ro_1 + 12U)), *(kernelContext_39->restir_0+(ro_1 + 13U))), n_8)) < 0.89999997615814209f)
    {

#line 1580
        return false;
    }

#line 1581
    if((abs(*(kernelContext_39->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1582
        return false;
    }

#line 1583
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_39->restir_0+(ro_1 + 15U));

#line 1585
        bool _S277;

        if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1587
            _S277 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1587
        }
        else
        {

#line 1587
            _S277 = false;

#line 1587
        }

#line 1586
        return _S277;
    }


    return (length(float3(*(kernelContext_39->restir_0+(ro_1 + 8U)), *(kernelContext_39->restir_0+(ro_1 + 9U)), *(kernelContext_39->restir_0+(ro_1 + 10U))) - p_11)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 253
float DAniso_0(float3 h_10, float ax_0, float ay_0)
{
    float hx_0 = h_10.x / ax_0;
    float hy_0 = h_10.y / ay_0;
    float _S278 = h_10.z;

#line 257
    float d_7 = hx_0 * hx_0 + hy_0 * hy_0 + _S278 * _S278;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_7 * d_7);
}


#line 240
float G1Aniso_0(float3 v_7, float ax_1, float ay_1)
{
    float _S279 = max(abs(v_7.z), 9.9999997473787516e-06f);
    float _S280 = v_7.x;

#line 243
    float _S281 = v_7.y;

#line 243
    return 2.0f * _S279 / (_S279 + sqrt(ax_1 * ax_1 * _S280 * _S280 + ay_1 * ay_1 * _S281 * _S281 + _S279 * _S279));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_8 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_8 * d_8);
}


#line 233
float G1_0(float cosT_1, float alpha_4)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 261
float3 schlick_0(float3 f0_0, float c_7)
{
    float m_0 = 1.0f - saturate(c_7);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 492
struct Surface_0
{
    float3 albedo_2;
    float metallic_2;
    float alpha_5;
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


#line 542
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_40)
{
    if(kernelContext_40->params_0[int(29)] == 0U)
    {

#line 545
        return float3(1.0f) ;
    }

#line 545
    float3 _S282 = s_5->albedo_2;

#line 545
    float _S283 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_5->alphaX_0 * s_5->alphaX_0 + s_5->alphaY_0 * s_5->alphaY_0)), kernelContext_40);

    return float3(1.0f)  + _S282 * float3((1.0f / max(_S283, 0.05000000074505806f) - 1.0f)) ;
}


#line 591
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_6)
{



    return (2.0f + 1.0f / alpha_6) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_6) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 517
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 601
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_41)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S284 = max(dot(woL_0, hh_0), 0.0f);

#line 604
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 607
        core_0 = DAniso_0(hh_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(woL_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(wiL_0, s_6->alphaX_0, s_6->alphaY_0) / (4.0f * woL_0.z);

#line 607
    }
    else
    {

#line 608
        float _S285 = woL_0.z;

#line 608
        core_0 = D_0(hh_0.z, s_6->alpha_5) * G1_0(_S285, s_6->alpha_5) * G1_0(wiL_0.z, s_6->alpha_5) / (4.0f * _S285);

#line 607
    }

#line 607
    float t_3;

    if(transmissionCompiled_0)
    {

#line 609
        t_3 = s_6->transmission_1;

#line 609
    }
    else
    {

#line 609
        t_3 = 0.0f;

#line 609
    }

#line 609
    float3 _S286 = s_6->albedo_2;
    float3 fMetal_0 = schlick_0(s_6->albedo_2, _S284);

#line 610
    float _S287 = s_6->ior_2;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S284, s_6->ior_2)) ;

#line 611
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 612
        fDielTrans_0 = float3(fresnelDielectric_0(_S284, s_6->eta_2)) ;

#line 612
    }
    else
    {

#line 612
        fDielTrans_0 = fDielOpaque_0;

#line 612
    }

#line 612
    bool _S288;
    if(layeredBsdfCompiled_0)
    {

#line 613
        _S288 = (s_6->iridescence_0) > 0.0f;

#line 613
    }
    else
    {

#line 613
        _S288 = false;

#line 613
    }

#line 613
    float3 fMetal_1;

#line 613
    float3 fDielOpaque_1;

#line 613
    if(_S288)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S284, s_6->iridescenceIor_0, s_6->iridescenceThickness_0, _S287, s_6->metallic_2, _S286);
        float3 _S289 = float3(s_6->iridescence_0) ;
        float3 _S290 = mix(fDielOpaque_0, fIrid_0, _S289);
        float3 _S291 = mix(fDielTrans_0, fIrid_0, _S289);

#line 618
        fMetal_1 = mix(fMetal_0, fIrid_0, _S289);

#line 618
        fDielTrans_0 = _S291;

#line 618
        fDielOpaque_1 = _S290;

#line 613
    }
    else
    {

#line 613
        fMetal_1 = fMetal_0;

#line 613
        fDielOpaque_1 = fDielOpaque_0;

#line 613
    }

#line 620
    thread Lobes_0 l_1;

#line 620
    float _S292 = s_6->metallic_2;
    float3 _S293 = float3(s_6->metallic_2)  * fMetal_1;

#line 621
    float _S294 = woL_0.z;

#line 621
    float3 _S295 = multiscatterFactor_0(s_6, _S294, kernelContext_41);
    float _S296 = 1.0f - _S292;

#line 622
    float _S297 = 1.0f - t_3;

#line 621
    (&l_1)->specular_1 = _S293 * _S295 * float3(core_0)  + float3(_S296)  * (float3(t_3)  * fDielTrans_0 * float3(s_6->tComp_0)  + float3(_S297)  * fDielOpaque_1) * float3(core_0) ;

    float _S298 = wiL_0.z;

#line 623
    (&l_1)->diffuse_0 = float3((_S296 * _S297 * (1.0f - s_6->fSelEval_0)))  * _S286 * float3((_S298 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 625
        _S288 = (s_6->sheenP_0) > 0.0f;

#line 625
    }
    else
    {

#line 625
        _S288 = false;

#line 625
    }

#line 625
    if(_S288)
    {

#line 625
        float3 _S299 = float3((1.0f - s_6->sheenP_0)) ;

        (&l_1)->specular_1 = _S299 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S294, _S298, hh_0.z, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S299;

#line 625
    }

#line 630
    if(layeredBsdfCompiled_0)
    {

#line 630
        _S288 = (s_6->coat_0) > 0.0f;

#line 630
    }
    else
    {

#line 630
        _S288 = false;

#line 630
    }

#line 630
    if(_S288)
    {

#line 630
        float3 _S300 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_1 = _S300 * (&l_1)->specular_1 + float3((s_6->coat_0 * fresnelDielectric_0(_S284, 1.5f) * (D_0(hh_0.z, s_6->coatAlpha_0) * G1_0(_S294, s_6->coatAlpha_0) * G1_0(_S298, s_6->coatAlpha_0) / (4.0f * _S294)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S300;

#line 630
    }

#line 637
    return l_1;
}


#line 673
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_42)
{

#line 673
    Lobes_0 _S301 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_42);


    return _S301.specular_1 + _S301.diffuse_0;
}


#line 1860
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_12, float3 n_9, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_43)
{
    uint w_5 = kernelContext_43->params_0[int(0)];
    uint _S302 = kernelContext_43->params_0[int(6)] & 1U;
    float _S303 = float(max(kernelContext_43->params_0[int(38)], 1U));



    float3 _S304 = float3(0.0f) ;

#line 1868
    bool hasHistory_0;



    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1872
        hasHistory_0 = true;

#line 1872
    }
    else
    {

#line 1872
        hasHistory_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1872
    }

#line 1872
    uint k_2;

#line 1872
    float pSel_0;

#line 1872
    float mTotal_0;

#line 1872
    float wsum_0;

#line 1872
    float3 cSel_0;

#line 1872
    float3 xSel_0;

#line 1872
    float3 nSel_0;

#line 1872
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1873
        bool crossFrame_0;

        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1875
            crossFrame_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1875
        }
        else
        {

#line 1875
            crossFrame_0 = false;

#line 1875
        }
        uint _S305 = pixel_7 % w_5;

#line 1876
        int nx_2 = int(_S305);
        uint _S306 = pixel_7 / w_5;

#line 1877
        int ny_0 = int(_S306);

#line 1877
        uint _S307;

        if(crossFrame_0)
        {

#line 1879
            _S307 = 0U;

#line 1879
        }
        else
        {

#line 1879
            _S307 = kernelContext_43->params_0[int(85)];

#line 1879
        }
        int _S308 = int(kernelContext_43->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1883
        pSel_0 = 0.0f;

#line 1883
        cSel_0 = _S304;

#line 1883
        xSel_0 = _S304;

#line 1883
        nSel_0 = _S304;

#line 1883
        lSel_0 = _S304;

#line 1883
        k_2 = 0U;

#line 1883
        mTotal_0 = 0.0f;

#line 1883
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1884
            if(k_2 < (1U + _S307))
            {
            }
            else
            {

#line 1884
                break;
            }

#line 1884
            bool _S309;

#line 1884
            bool _S310;

#line 1884
            int ny_1;

#line 1884
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1890
                thread int dy_1;
                bool _S311 = sampleDiskOffset_0(_S308, &nrng_0, &dx_1, &dy_1);

#line 1891
                if(!_S311)
                {

#line 1892
                    k_2 = k_2 + 1U;

#line 1884
                    continue;
                }

#line 1893
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1895
                    hasHistory_0 = true;

#line 1895
                }
                else
                {

#line 1895
                    hasHistory_0 = ny_2 < int(0);

#line 1895
                }

#line 1895
                if(hasHistory_0)
                {

#line 1895
                    _S309 = true;

#line 1895
                }
                else
                {

#line 1895
                    _S309 = nx_4 >= int(w_5);

#line 1895
                }

#line 1895
                if(_S309)
                {

#line 1895
                    _S310 = true;

#line 1895
                }
                else
                {

#line 1895
                    _S310 = ny_2 >= int(kernelContext_43->params_0[int(1)]);

#line 1895
                }

#line 1895
                if(_S310)
                {

#line 1896
                    k_2 = k_2 + 1U;

#line 1884
                    continue;
                }

#line 1884
                ny_1 = ny_2;

#line 1884
                nx_3 = nx_4;



            }
            else
            {

#line 1888
                ny_1 = ny_0;

#line 1888
                nx_3 = nx_2;

#line 1888
            }

#line 1898
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_3), _S302 ^ 1U);

#line 1898
            float _S312 = surf_0->alpha_5;
            if(crossFrame_0)
            {

#line 1899
                hasHistory_0 = k_2 == 0U;

#line 1899
            }
            else
            {

#line 1899
                hasHistory_0 = false;

#line 1899
            }

#line 1899
            bool _S313 = restirCompatible_0(ro_2, p_12, n_9, pHitT_2, _S312, objMat_2, hasHistory_0, kernelContext_43);

#line 1899
            if(!_S313)
            {

#line 1900
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1901
            float _S314 = min(*(kernelContext_43->restir_0+(ro_2 + 26U)), _S303);
            if(_S314 <= 0.0f)
            {

#line 1903
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1904
            float mTotal_1 = mTotal_0 + _S314;
            if((as_type<uint>((*(kernelContext_43->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1905
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1907
            float3 pq_0 = float3(*(kernelContext_43->restir_0+(ro_2 + 8U)), *(kernelContext_43->restir_0+(ro_2 + 9U)), *(kernelContext_43->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_43->restir_0+(ro_2 + 16U)), *(kernelContext_43->restir_0+(ro_2 + 17U)), *(kernelContext_43->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_43->restir_0+(ro_2 + 19U)), *(kernelContext_43->restir_0+(ro_2 + 20U)), *(kernelContext_43->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_43->restir_0+(ro_2 + 22U)), *(kernelContext_43->restir_0+(ro_2 + 23U)), *(kernelContext_43->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_12;
            float dR_0 = length(toX_0);
            float3 wi_0 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_9, wi_0);
            float cosR_0 = abs(dot(n2_2, wi_0));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1918
                _S309 = true;

#line 1918
            }
            else
            {

#line 1918
                _S309 = dR_0 < 0.0010000000474974513f;

#line 1918
            }

#line 1918
            if(_S309)
            {

#line 1918
                _S310 = true;

#line 1918
            }
            else
            {

#line 1918
                _S310 = dQ_0 < 0.0010000000474974513f;

#line 1918
            }

#line 1918
            bool _S315;

#line 1918
            if(_S310)
            {

#line 1918
                _S315 = true;

#line 1918
            }
            else
            {

#line 1918
                _S315 = cosR_0 < 0.05000000074505806f;

#line 1918
            }

#line 1918
            bool _S316;

#line 1918
            if(_S315)
            {

#line 1918
                _S316 = true;

#line 1918
            }
            else
            {

#line 1918
                _S316 = cosQ_0 < 0.05000000074505806f;

#line 1918
            }

#line 1918
            if(_S316)
            {

#line 1918
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1920
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1920
            bool _S317;
            if(jac_0 > 5.0f)
            {

#line 1921
                _S317 = true;

#line 1921
            }
            else
            {

#line 1921
                _S317 = jac_0 < 0.20000000298023224f;

#line 1921
            }

#line 1921
            if(_S317)
            {

#line 1921
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1884
            float3 _S318 = evalReflective_0(surf_0, woL_2, float3(dot(wi_0, T_0), dot(wi_0, B_0), cosT_2), kernelContext_43);

#line 1923
            float3 c_8 = _S318 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1924
            bool _S319;
            if(phat_0 <= 0.0f)
            {

#line 1925
                _S319 = true;

#line 1925
            }
            else
            {

#line 1925
                _S319 = !isfinite(phat_0);

#line 1925
            }

#line 1925
            bool _S320;

#line 1925
            if(_S319)
            {

#line 1925
                _S320 = true;

#line 1925
            }
            else
            {

#line 1925
                bool _S321 = occluded_0(p_12, wi_0, dR_0 * 0.99900001287460327f, kernelContext_43);

#line 1925
                _S320 = _S321;

#line 1925
            }

#line 1925
            if(_S320)
            {

#line 1925
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1927
            float wgt_0 = phat_0 * *(kernelContext_43->restir_0+(ro_2 + 25U)) * _S314 * jac_0;

#line 1927
            bool _S322;
            if(!isfinite(wgt_0))
            {

#line 1928
                _S322 = true;

#line 1928
            }
            else
            {

#line 1928
                _S322 = wgt_0 <= 0.0f;

#line 1928
            }

#line 1928
            if(_S322)
            {

#line 1928
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1884
                continue;
            }

#line 1930
            float wsum_1 = wsum_0 + wgt_0;
            float _S323 = Rng_next_0(rng_4);

#line 1931
            float pSel_1;

#line 1931
            float3 cSel_1;

#line 1931
            float3 xSel_1;

#line 1931
            float3 nSel_1;

#line 1931
            float3 lSel_1;

#line 1931
            if((_S323 * wsum_1) < wgt_0)
            {

#line 1931
                pSel_1 = phat_0;

#line 1931
                cSel_1 = c_8;

#line 1931
                xSel_1 = x2_0;

#line 1931
                nSel_1 = n2_2;

#line 1931
                lSel_1 = l2_1;

#line 1931
            }
            else
            {

#line 1931
                pSel_1 = pSel_0;

#line 1931
                cSel_1 = cSel_0;

#line 1931
                xSel_1 = xSel_0;

#line 1931
                nSel_1 = nSel_0;

#line 1931
                lSel_1 = lSel_0;

#line 1931
            }

#line 1931
            pSel_0 = pSel_1;

#line 1931
            cSel_0 = cSel_1;

#line 1931
            xSel_0 = xSel_1;

#line 1931
            nSel_0 = nSel_1;

#line 1931
            lSel_0 = lSel_1;

#line 1931
            mTotal_0 = mTotal_1;

#line 1931
            wsum_0 = wsum_1;

#line 1884
            k_2 = k_2 + 1U;

#line 1884
        }

#line 1873
    }
    else
    {

#line 1873
        pSel_0 = 0.0f;

#line 1873
        cSel_0 = _S304;

#line 1873
        xSel_0 = _S304;

#line 1873
        nSel_0 = _S304;

#line 1873
        lSel_0 = _S304;

#line 1873
        wsum_0 = 0.0f;

#line 1873
        mTotal_0 = 0.0f;

#line 1873
    }

#line 1941
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_43->restir_0+so_0) = wsum_0;
    *(kernelContext_43->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_43->restir_0+(so_0 + 2U)) = pSel_0;

#line 1944
    k_2 = 0U;
    for(;;)
    {

#line 1945
        if(k_2 < 3U)
        {
        }
        else
        {

#line 1945
            break;
        }
        *(kernelContext_43->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1945
        k_2 = k_2 + 1U;

#line 1945
    }

#line 1952
    *(kernelContext_43->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 99 "shaders/include/guiding.slang"
bool guideLookup_0(uint device* grid_1, uint readHalf_0, float3 p_13, float invCellSize_1, uint thread* cellBase_1, float thread* totalW_0)
{

    thread uint tag_2;
    uint cell_1 = guideCellHash_0(int3(floor(p_13 * float3(invCellSize_1) )), &tag_2);
    *cellBase_1 = readHalf_0 * 1245184U + cell_1 * 76U;
    *totalW_0 = 0.0f;
    if((*(grid_1+(*cellBase_1 + 73U))) != tag_2)
    {

#line 107
        return false;
    }

#line 108
    float _S324 = (as_type<float>((*(grid_1+(*cellBase_1 + 72U)))));

#line 108
    *totalW_0 = _S324;
    return _S324 > 0.0f;
}


#line 898 "shaders/include/pt_core.slang"
uint packOct16_0(float3 n_10)
{
    float _S325 = n_10.z;
    float2 p_14 = n_10.xy * float2((1.0f / max(abs(n_10.x) + abs(n_10.y) + abs(_S325), 9.99999993922529029e-09f))) ;

#line 901
    float2 p_15;
    if(_S325 < 0.0f)
    {

#line 902
        float _S326;

        if((p_14.x) >= 0.0f)
        {

#line 904
            _S326 = 1.0f;

#line 904
        }
        else
        {

#line 904
            _S326 = -1.0f;

#line 904
        }

#line 904
        float _S327;

#line 904
        if((p_14.y) >= 0.0f)
        {

#line 904
            _S327 = 1.0f;

#line 904
        }
        else
        {

#line 904
            _S327 = -1.0f;

#line 904
        }

#line 904
        p_15 = (float2(1.0f)  - abs(p_14.yx)) * float2(_S326, _S327);

#line 902
    }
    else
    {

#line 902
        p_15 = p_14;

#line 902
    }

#line 909
    return (uint(int(round(clamp(p_15.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_15.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 1014
bool lightTreeSample_0(uint treeBase_2, float3 p_16, float3 n_11, bool isTransmissive_2, float u_5, uint thread* taggedId_0, float thread* pdf_3, KernelContext_0 thread* kernelContext_44)
{

    *pdf_3 = 1.0f;
    *taggedId_0 = 0U;

#line 1018
    uint node_1 = 0U;

#line 1018
    float _S328 = u_5;

#line 1018
    uint step_2 = 0U;
    for(;;)
    {

#line 1019
        if(step_2 < 34U)
        {
        }
        else
        {

#line 1019
            break;
        }
        uint o_5 = treeBase_2 + node_1 * 16U;
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 1023
            float _S329 = lightTreeImportance_0(treeBase_2, node_1, p_16, n_11, isTransmissive_2, kernelContext_44);


            if(_S329 <= 0.0f)
            {

#line 1027
                return false;
            }

#line 1028
            *taggedId_0 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 12U])));
            return true;
        }
        uint left_1 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 12U])));

#line 1031
        float _S330 = lightTreeImportance_0(treeBase_2, left_1, p_16, n_11, isTransmissive_2, kernelContext_44);

#line 1031
        float _S331 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_16, n_11, isTransmissive_2, kernelContext_44);



        float sum_1 = _S330 + _S331;
        if(sum_1 <= 0.0f)
        {

#line 1037
            return false;
        }

#line 1038
        float pl_0 = _S330 / sum_1;
        if(_S328 < pl_0)
        {
            float _S332 = min(_S328 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * pl_0;

#line 1042
            node_1 = left_1;

#line 1042
            _S328 = _S332;

#line 1039
        }
        else
        {

#line 1047
            float _S333 = 1.0f - pl_0;

#line 1047
            float _S334 = min((_S328 - pl_0) / max(_S333, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * _S333;

#line 1048
            node_1 = rightOrLeaf_1;

#line 1048
            _S328 = _S334;

#line 1039
        }

#line 1019
        step_2 = step_2 + 1U;

#line 1019
    }

#line 1052
    return false;
}


#line 358
float iesFactor_0(uint po_0, float3 d_9, KernelContext_0 thread* kernelContext_45)
{
    float _S335 = dot(d_9, float3((as_type<float>((kernelContext_45->lights_0[po_0]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 2U])))));
    float _S336 = dot(d_9, float3((as_type<float>((kernelContext_45->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_9, float3((as_type<float>((kernelContext_45->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 363
    float ph_0;
    if((abs(_S335) + abs(_S336)) > 1.00000001168609742e-07f)
    {

#line 364
        ph_0 = degrees_0(atan2(_S336, _S335));

#line 364
    }
    else
    {

#line 364
        ph_0 = 0.0f;

#line 364
    }
    if(ph_0 < 0.0f)
    {

#line 365
        ph_0 = ph_0 + 360.0f;

#line 365
    }

    uint _S337 = min(uint(th_0), 179U);
    uint _S338 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S337);

    uint t_4 = po_0 + 9U;
    uint _S339 = t_4 + _S338 * 181U + _S337;
    uint _S340 = t_4 + (_S338 + 1U) * 181U + _S337;
    return mix(mix((as_type<float>((kernelContext_45->lights_0[_S339]))), (as_type<float>((kernelContext_45->lights_0[_S339 + 1U]))), ft_0), mix((as_type<float>((kernelContext_45->lights_0[_S340]))), (as_type<float>((kernelContext_45->lights_0[_S340 + 1U]))), ft_0), ph_0 - float(_S338));
}


#line 642
float3 evalTransmissive_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{

#line 642
    bool _S341;

    if(!transmissionCompiled_0)
    {

#line 644
        _S341 = true;

#line 644
    }
    else
    {

#line 644
        _S341 = (s_8->transmission_1) <= 0.0f;

#line 644
    }

#line 644
    if(_S341)
    {

#line 644
        _S341 = true;

#line 644
    }
    else
    {

#line 644
        _S341 = (s_8->metallic_2) >= 1.0f;

#line 644
    }

#line 644
    if(_S341)
    {

#line 644
        _S341 = true;

#line 644
    }
    else
    {

#line 644
        _S341 = (s_8->alpha_5) < 0.0020000000949949026f;

#line 644
    }

#line 644
    if(_S341)
    {

#line 644
        _S341 = true;

#line 644
    }
    else
    {

#line 644
        _S341 = (wiL_2.z) >= 0.0f;

#line 644
    }

#line 644
    if(_S341)
    {

#line 645
        return float3(0.0f) ;
    }

#line 645
    float _S342 = s_8->eta_2;
    if((abs(s_8->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 647
        return float3(0.0f) ;
    }

#line 648
    float3 ht_0 = - (woL_3 + float3(_S342)  * wiL_2);
    float hLen2_0 = dot(ht_0, ht_0);
    if(hLen2_0 < 9.999999960041972e-13f)
    {

#line 651
        return float3(0.0f) ;
    }

#line 652
    float3 ht_1 = ht_0 * float3(rsqrt(hLen2_0)) ;

#line 652
    float3 ht_2;
    if((ht_1.z) < 0.0f)
    {

#line 653
        ht_2 = - ht_1;

#line 653
    }
    else
    {

#line 653
        ht_2 = ht_1;

#line 653
    }

    float vh_0 = dot(woL_3, ht_2);
    float lh_0 = dot(wiL_2, ht_2);
    if(vh_0 <= 0.0f)
    {

#line 657
        _S341 = true;

#line 657
    }
    else
    {

#line 657
        _S341 = lh_0 >= 0.0f;

#line 657
    }

#line 657
    if(_S341)
    {

#line 658
        return float3(0.0f) ;
    }

#line 659
    float denom_0 = vh_0 + _S342 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 662
        return float3(0.0f) ;
    }

#line 663
    float F_0 = fresnelDielectric_0(vh_0, _S342);

#line 663
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 665
        dg_1 = DAniso_0(ht_2, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(woL_3, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(wiL_2, s_8->alphaX_0, s_8->alphaY_0);

#line 665
    }
    else
    {

#line 665
        dg_1 = D_0(ht_2.z, s_8->alpha_5) * G1_0(woL_3.z, s_8->alpha_5) * G1_0(abs(wiL_2.z), s_8->alpha_5);

#line 665
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S343 = (1.0f - s_8->metallic_2) * s_8->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 669
        dg_1 = (1.0f - s_8->sheenP_0) * (1.0f - s_8->coatAtten_0);

#line 669
    }
    else
    {

#line 669
        dg_1 = 1.0f;

#line 669
    }
    return s_8->albedo_2 * float3((_S343 * dg_1 * s_8->tComp_0 * btdfCos_0)) ;
}


#line 735
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S344 = max(dot(woL_4, hh_1), 0.0f);

#line 738
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 740
        spec_0 = G1Aniso_0(woL_4, s_9->alphaX_0, s_9->alphaY_0) * DAniso_0(hh_1, s_9->alphaX_0, s_9->alphaY_0) / (4.0f * woL_4.z);

#line 740
    }
    else
    {

#line 741
        float _S345 = woL_4.z;

#line 741
        spec_0 = G1_0(_S345, s_9->alpha_5) * D_0(hh_1.z, s_9->alpha_5) / (4.0f * _S345);

#line 740
    }

#line 740
    float t_5;

    if(transmissionCompiled_0)
    {

#line 742
        t_5 = s_9->transmission_1;

#line 742
    }
    else
    {

#line 742
        t_5 = 0.0f;

#line 742
    }

#line 742
    float _S346 = s_9->metallic_2;
    float _S347 = 1.0f - s_9->metallic_2;

#line 743
    float q_4;

#line 743
    if(transmissionCompiled_0)
    {

#line 743
        q_4 = fresnelDielectric_0(_S344, s_9->eta_2);

#line 743
    }
    else
    {

#line 743
        q_4 = 0.0f;

#line 743
    }

#line 743
    float _S348 = 1.0f - t_5;
    float _S349 = wiL_3.z;
    float q_5 = (_S346 + _S347 * (t_5 * q_4 + _S348 * s_9->fSel_0)) * spec_0 + _S347 * _S348 * (1.0f - s_9->fSel_0) * _S349 / 3.1415927410125732f;

#line 745
    bool _S350;
    if(layeredBsdfCompiled_0)
    {

#line 746
        _S350 = (s_9->sheenP_0) > 0.0f;

#line 746
    }
    else
    {

#line 746
        _S350 = false;

#line 746
    }

#line 746
    if(_S350)
    {

#line 746
        q_4 = (1.0f - s_9->sheenP_0) * q_5 + s_9->sheenP_0 * _S349 / 3.1415927410125732f;

#line 746
    }
    else
    {

#line 746
        q_4 = q_5;

#line 746
    }

    if(layeredBsdfCompiled_0)
    {

#line 748
        _S350 = (s_9->coat_0) > 0.0f;

#line 748
    }
    else
    {

#line 748
        _S350 = false;

#line 748
    }

#line 748
    if(_S350)
    {
        float _S351 = woL_4.z;

#line 750
        q_4 = (1.0f - s_9->coatP_0) * q_4 + s_9->coatP_0 * (G1_0(_S351, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / (4.0f * _S351));

#line 748
    }

#line 753
    return q_4;
}


#line 113 "shaders/include/guiding.slang"
float guidePdf_0(uint device* grid_2, uint cellBase_2, float totalW_1, float3 wi_1)
{


    return (as_type<float>((*(grid_2+(cellBase_2 + guideDirBin_0(wi_1)))))) / max(totalW_1, 9.999999960041972e-13f) * 5.0929579734802246f;
}


#line 458 "shaders/include/pt_core.slang"
uint sampleAlias_0(float device* table_0, uint base_3, uint n_12, float u_6)
{
    float x_7 = u_6 * float(n_12);
    uint _S352 = min(uint(x_7), n_12 - 1U);

    uint _S353 = base_3 + 2U * _S352;

#line 463
    uint _S354;

#line 463
    if((x_7 - float(_S352)) < table_0[_S353])
    {

#line 463
        _S354 = _S352;

#line 463
    }
    else
    {

#line 463
        _S354 = (as_type<uint>((table_0[_S353 + 1U])));

#line 463
    }

#line 463
    return _S354;
}

float3 envSample_0(float u1_2, float u2_2, float u3_0, float u4_0, float thread* pdf_4, float3 thread* le_0, KernelContext_0 thread* kernelContext_46)
{
    uint w_6 = kernelContext_46->params_0[int(24)];
    uint h_11 = kernelContext_46->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_46->envMarginal_0, 0U, h_11, u1_2);
    uint i_7 = sampleAlias_0(kernelContext_46->envCond_0, j_4 * w_6 * 2U, w_6, u2_2);
    float phi_4 = ((float(i_7) + u3_0) / float(w_6) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_11) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 474
    float3 _S355 = envTexel_0(i_7, j_4, kernelContext_46);
    *le_0 = _S355;
    float _S356 = lum_0(_S355);

#line 476
    float _S357 = pf_0(26U, kernelContext_46);

#line 476
    *pdf_4 = _S356 * _S357;
    return float3(st_1 * sin(phi_4), cos(theta_0), - st_1 * cos(phi_4));
}


#line 826
float3 shadowTransmittance_0(float3 o_6, float3 d_10, float tmax_1, KernelContext_0 thread* kernelContext_47)
{

#line 826
    bool _S358;

    if(!alphaCompiled_0)
    {

#line 828
        _S358 = true;

#line 828
    }
    else
    {

#line 828
        _S358 = kernelContext_47->params_0[int(81)] == 0U;

#line 828
    }

#line 828
    float3 _S359;

#line 828
    if(_S358)
    {
        thread RayDesc_0 ray_2;
        (&ray_2)->Origin_0 = o_6;
        (&ray_2)->Direction_0 = d_10;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = tmax_1;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_6;
        (&q_6)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_47->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 837
            bool _S360 = ((&q_6)->next());

#line 837
            if(_S360)
            {
            }
            else
            {

#line 837
                break;
            }

#line 837
        }
        uint _S361 = (_slang_committed_intersection_type_to_uint((&q_6)->get_committed_intersection_type()));

#line 838
        if(_S361 == 1U)
        {

#line 838
            _S359 = float3(0.0f) ;

#line 838
        }
        else
        {

#line 838
            _S359 = float3(1.0f) ;

#line 838
        }

#line 838
        return _S359;
    }
    float3 _S362 = float3(1.0f) ;

#line 840
    uint layer_1 = 0U;

#line 840
    _S359 = o_6;

#line 840
    float _S363 = tmax_1;

#line 840
    float3 tr_2 = _S362;
    for(;;)
    {

#line 841
        if(layer_1 < 8U)
        {
        }
        else
        {

#line 841
            break;
        }
        thread RayDesc_0 ray_3;
        (&ray_3)->Origin_0 = _S359;
        (&ray_3)->Direction_0 = d_10;
        (&ray_3)->TMin_0 = 0.0f;
        (&ray_3)->TMax_0 = _S363;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_7;
        (&q_7)->reset({ (ray_3.Origin_0), (ray_3.Direction_0), (ray_3.TMin_0), (ray_3.TMax_0) }, (kernelContext_47->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 850
            bool _S364 = ((&q_7)->next());

#line 850
            if(_S364)
            {
            }
            else
            {

#line 850
                break;
            }

#line 850
        }
        uint _S365 = (_slang_committed_intersection_type_to_uint((&q_7)->get_committed_intersection_type()));

#line 851
        if(_S365 != 1U)
        {

#line 852
            return tr_2;
        }

#line 853
        uint hitInst_0 = ((&q_7)->get_committed_instance_id());
        uint hitPrim_0 = ((&q_7)->get_committed_primitive_id());
        float2 bary_2 = ((&q_7)->get_committed_triangle_barycentric_coord());
        uint mi_2 = kernelContext_47->instances_0[hitInst_0 * 16U + 2U] * 56U;
        uint matFlags_0 = (as_type<uint>((kernelContext_47->materials_0[mi_2 + 35U])));

#line 857
        float trans_0;
        if(transmissionCompiled_0)
        {

#line 858
            trans_0 = kernelContext_47->materials_0[mi_2 + 8U];

#line 858
        }
        else
        {

#line 858
            trans_0 = 0.0f;

#line 858
        }
        float metallic_3 = kernelContext_47->materials_0[mi_2 + 6U];
        if(transmissionCompiled_0)
        {

#line 860
            _S358 = (matFlags_0 & 4U) != 0U;

#line 860
        }
        else
        {

#line 860
            _S358 = false;

#line 860
        }

#line 860
        bool _S366;

#line 860
        if(_S358)
        {

#line 860
            _S366 = trans_0 > 0.0f;

#line 860
        }
        else
        {

#line 860
            _S366 = false;

#line 860
        }

#line 860
        bool _S367;

#line 860
        if(_S366)
        {

#line 860
            _S367 = metallic_3 < 1.0f;

#line 860
        }
        else
        {

#line 860
            _S367 = false;

#line 860
        }

#line 860
        if(_S367)
        {

            float3 glassTint_0 = float3(kernelContext_47->materials_0[mi_2], kernelContext_47->materials_0[mi_2 + 1U], kernelContext_47->materials_0[mi_2 + 2U]);
            float _S368 = max(kernelContext_47->materials_0[mi_2 + 9U], 1.0f);

#line 864
            float3 _S369 = triOutwardNormal_0(hitInst_0, hitPrim_0, kernelContext_47);



            float3 tr_3 = tr_2 * (glassTint_0 * float3((trans_0 * (1.0f - metallic_3) * (1.0f - fresnelDielectric_0(max(abs(dot(_S369, d_10)), 0.05000000074505806f), _S368)))) );
            if((max(tr_3.x, max(tr_3.y, tr_3.z))) <= 0.0010000000474974513f)
            {

#line 870
                return float3(0.0f) ;
            }

#line 870
            tr_2 = tr_3;

#line 860
        }
        else
        {

#line 860
            float _S370 = opacityAt_0(hitInst_0, hitPrim_0, bary_2, kernelContext_47);

#line 875
            if(_S370 >= 1.0f)
            {

#line 876
                return float3(0.0f) ;
            }
            uint h_12 = (((((((as_type<uint>((_S359.x))) * 73856093U) ^ ((as_type<uint>((_S359.y))) * 19349663U)) ^ ((as_type<uint>((_S359.z))) * 83492791U)) ^ ((as_type<uint>((d_10.x))) * 2654435761U)) ^ ((as_type<uint>((d_10.y))) * 40503U)) ^ ((as_type<uint>((d_10.z))) * 2246822519U)) ^ (layer_1 * 3266489917U);

            uint h_13 = (h_12 ^ (h_12 >> 16U)) * 2146121005U;

            uint h_14 = (h_13 ^ (h_13 >> 15U)) * 2221713035U;

            if((float((h_14 ^ (h_14 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S370)
            {

#line 885
                return float3(0.0f) ;
            }

#line 860
        }

#line 887
        float _S371 = ((&q_7)->get_committed_distance());

#line 887
        float adv_1 = _S371 + 9.9999997473787516e-05f;
        float3 _S372 = _S359 + d_10 * float3(adv_1) ;
        float _S373 = _S363 - adv_1;
        if(_S373 <= 0.0f)
        {

#line 891
            return tr_2;
        }

#line 841
        layer_1 = layer_1 + 1U;

#line 841
        _S359 = _S372;

#line 841
        _S363 = _S373;

#line 841
    }

#line 893
    return float3(0.0f) ;
}


#line 700
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_9, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_48)
{
    if(depth_5 > 0U)
    {

#line 702
        float3 _S374 = clampIndirect_0(depth_5, c_9, kernelContext_48);


        this_3->total_0 = this_3->total_0 + _S374;
        if(lightingCompiled_0)
        {

#line 707
            Parts_file_0(this_3, depth_5, cls_3, _S374);

#line 706
        }

#line 702
    }
    else
    {

#line 711
        this_3->total_0 = this_3->total_0 + c_9;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 712
        }

#line 702
    }

#line 718
    return;
}


#line 379
void addSlot_0(uint pixel_8, uint slot_0, float3 u_7, float3 s_10, float3 wi_2, float lit_0, float r_7, KernelContext_0 thread* kernelContext_49)
{

#line 379
    bool _S375;

    if(any(isnan(u_7)))
    {

#line 381
        _S375 = true;

#line 381
    }
    else
    {

#line 381
        _S375 = any(isinf(u_7));

#line 381
    }

#line 381
    if(_S375)
    {

#line 381
        _S375 = true;

#line 381
    }
    else
    {

#line 381
        _S375 = any(isnan(s_10));

#line 381
    }

#line 381
    if(_S375)
    {

#line 381
        _S375 = true;

#line 381
    }
    else
    {

#line 381
        _S375 = any(isinf(s_10));

#line 381
    }

#line 381
    if(_S375)
    {

#line 382
        return;
    }

#line 383
    uint o_7 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_7 = lum_0(u_7);
    float wd_0 = w_7 + lum_0(s_10);
    float device* _S376 = kernelContext_49->lighting_0+o_7;

#line 386
    *_S376 = *_S376 + u_7.x;
    float device* _S377 = kernelContext_49->lighting_0+(o_7 + 1U);

#line 387
    *_S377 = *_S377 + u_7.y;
    float device* _S378 = kernelContext_49->lighting_0+(o_7 + 2U);

#line 388
    *_S378 = *_S378 + u_7.z;
    float device* _S379 = kernelContext_49->lighting_0+(o_7 + 3U);

#line 389
    *_S379 = *_S379 + w_7;
    float device* _S380 = kernelContext_49->lighting_0+(o_7 + 4U);

#line 390
    *_S380 = *_S380 + w_7 * r_7;
    float device* _S381 = kernelContext_49->lighting_0+(o_7 + 5U);

#line 391
    *_S381 = *_S381 + s_10.x;
    float device* _S382 = kernelContext_49->lighting_0+(o_7 + 6U);

#line 392
    *_S382 = *_S382 + s_10.y;
    float device* _S383 = kernelContext_49->lighting_0+(o_7 + 7U);

#line 393
    *_S383 = *_S383 + s_10.z;
    float device* _S384 = kernelContext_49->lighting_0+(o_7 + 8U);

#line 394
    *_S384 = *_S384 + wd_0 * wi_2.x;
    float device* _S385 = kernelContext_49->lighting_0+(o_7 + 9U);

#line 395
    *_S385 = *_S385 + wd_0 * wi_2.y;
    float device* _S386 = kernelContext_49->lighting_0+(o_7 + 10U);

#line 396
    *_S386 = *_S386 + wd_0 * wi_2.z;
    float device* _S387 = kernelContext_49->lighting_0+(o_7 + 11U);

#line 397
    *_S387 = *_S387 + wd_0 * lit_0;
    return;
}


#line 1612
bool restirLight_0(uint e_0, uint recv_0, float3 x_8, float3 p_17, float3 n_13, float3 thread* wi_3, float thread* dist_1, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_50)
{
    uint o_8 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_50->emitters_0[o_8], kernelContext_50->emitters_0[o_8 + 1U], kernelContext_50->emitters_0[o_8 + 2U]);
    float3 b_2 = float3(kernelContext_50->emitters_0[o_8 + 3U], kernelContext_50->emitters_0[o_8 + 4U], kernelContext_50->emitters_0[o_8 + 5U]);
    float3 c_10 = float3(kernelContext_50->emitters_0[o_8 + 6U], kernelContext_50->emitters_0[o_8 + 7U], kernelContext_50->emitters_0[o_8 + 8U]);
    float3 toL_0 = x_8 - p_17;
    float d2_0 = dot(toL_0, toL_0);
    float _S388 = sqrt(d2_0);

#line 1620
    *dist_1 = _S388;
    float3 _S389 = toL_0 / float3(max(_S388, 9.99999997475242708e-07f)) ;

#line 1621
    *wi_3 = _S389;
    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_10 - a_6)), _S389));
    *cosi_1 = dot(n_13, _S389);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_50->emitters_0[o_8 + 15U]);
    *g_0 = float3(kernelContext_50->emitters_0[o_8 + 9U], kernelContext_50->emitters_0[o_8 + 10U], kernelContext_50->emitters_0[o_8 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_50->emitters_0[o_8 + 13U] * d2_0 / (max(kernelContext_50->emitters_0[o_8 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1628
    bool _S390;

    if((*cosi_1) > 0.0f)
    {

#line 1630
        _S390 = cosl_0 > 9.9999997473787516e-06f;

#line 1630
    }
    else
    {

#line 1630
        _S390 = false;

#line 1630
    }

#line 1630
    if(_S390)
    {

#line 1630
        _S390 = sp_0 > 0.0f;

#line 1630
    }
    else
    {

#line 1630
        _S390 = false;

#line 1630
    }

#line 1630
    if(_S390)
    {

#line 1630
        _S390 = d2_0 > 9.999999960041972e-13f;

#line 1630
    }
    else
    {

#line 1630
        _S390 = false;

#line 1630
    }

#line 1630
    if(_S390)
    {

#line 1630
        _S390 = ((as_type<uint>((kernelContext_50->emitters_0[o_8 + 14U]))) & recv_0) != 0U;

#line 1630
    }
    else
    {

#line 1630
        _S390 = false;

#line 1630
    }

#line 1630
    return _S390;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1634
    float _S391 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S392 = plsa_1 * plsa_1;

#line 1637
    return _S392 / max(_S392 + _S391 * _S391, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_9;
    float W_0;
    bool occ_0;
};


#line 1654
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_18, float3 n_14, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_51)
{

#line 1654
    uint selE_0;

#line 1654
    float q_8;

#line 1654
    float phat_1;

#line 1654
    float selPhat_0;

#line 1654
    float3 selX_0;

#line 1654
    bool hasHistory_1;

    uint w_8 = kernelContext_51->params_0[int(0)];
    uint cur_0 = kernelContext_51->params_0[int(6)] & 1U;
    uint _S393 = kernelContext_51->params_0[int(23)];
    float _S394 = float(max(kernelContext_51->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_51->params_0[int(37)], 1U));



    float3 _S395 = float3(0.0f) ;

#line 1664
    uint selE_1 = 0U;

#line 1664
    float selPhat_1 = 0.0f;

#line 1664
    float3 selX_1 = _S395;

#line 1664
    uint k_3 = 0U;

#line 1664
    float mTotal_2 = 0.0f;

#line 1664
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1666
        if(k_3 < (max(kernelContext_51->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1666
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_51->emitCdf_0, 0U, _S393, ue_0);
        uint o_9 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_10 = float3(kernelContext_51->emitters_0[o_9], kernelContext_51->emitters_0[o_9 + 1U], kernelContext_51->emitters_0[o_9 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_51->emitters_0[o_9 + 3U], kernelContext_51->emitters_0[o_9 + 4U], kernelContext_51->emitters_0[o_9 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_51->emitters_0[o_9 + 6U], kernelContext_51->emitters_0[o_9 + 7U], kernelContext_51->emitters_0[o_9 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_51->emitters_0[o_9 + 12U];
        if(area_0 > 0.0f)
        {

#line 1679
            q_8 = kernelContext_51->emitters_0[o_9 + 13U] / area_0;

#line 1679
        }
        else
        {

#line 1679
            q_8 = 0.0f;

#line 1679
        }
        thread float3 wi_4;

#line 1680
        thread float3 g_1;
        thread float dist_2;

#line 1681
        thread float cosi_2;

#line 1681
        thread float plsa_2;

        if(q_8 > 0.0f)
        {

#line 1683
            bool _S396 = restirLight_0(lo_0, recv_1, x_10, p_18, n_14, &wi_4, &dist_2, &cosi_2, &g_1, &plsa_2, kernelContext_51);

#line 1683
            hasHistory_1 = _S396;

#line 1683
        }
        else
        {

#line 1683
            hasHistory_1 = false;

#line 1683
        }

#line 1683
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_2);

#line 1685
            float3 _S397 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_51);
            float _S398 = lum_0(_S397 * g_1);

#line 1686
            float _S399 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1686
            phat_1 = _S398 * _S399;

#line 1683
        }
        else
        {

#line 1683
            phat_1 = 0.0f;

#line 1683
        }

#line 1688
        float wgt_1 = phat_1 / max(q_8, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S400 = Rng_next_0(rng_5);

#line 1693
            if((_S400 * wsum_3) < wgt_1)
            {

#line 1693
                selE_0 = lo_0 + 1U;

#line 1693
                selPhat_0 = phat_1;

#line 1693
                selX_0 = x_10;

#line 1693
            }
            else
            {

#line 1693
                selE_0 = selE_1;

#line 1693
                selPhat_0 = selPhat_1;

#line 1693
                selX_0 = selX_1;

#line 1693
            }

#line 1693
            selE_1 = selE_0;

#line 1693
            selPhat_1 = selPhat_0;

#line 1693
            selX_1 = selX_0;

#line 1693
            wsum_2 = wsum_3;

#line 1690
        }

#line 1666
        k_3 = k_3 + 1U;

#line 1666
        mTotal_2 = mTotal_3;

#line 1666
    }

#line 1702
    if(kernelContext_51->params_0[int(6)] > 0U)
    {

#line 1702
        hasHistory_1 = true;

#line 1702
    }
    else
    {

#line 1702
        hasHistory_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1702
    }

#line 1702
    uint k_4;

#line 1702
    bool crossFrame_1;

#line 1702
    bool _S401;

#line 1702
    bool _S402;

#line 1702
    bool _S403;

#line 1702
    int ny_3;

#line 1702
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_51->params_0[int(6)] == 0U)
        {

#line 1705
            crossFrame_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1705
        }
        else
        {

#line 1705
            crossFrame_1 = false;

#line 1705
        }
        uint _S404 = pixel_9 % w_8;

#line 1706
        int nx_6 = int(_S404);
        uint _S405 = pixel_9 / w_8;

#line 1707
        int ny_4 = int(_S405);



        if(crossFrame_1)
        {

#line 1711
            k_3 = 0U;

#line 1711
        }
        else
        {

#line 1711
            k_3 = kernelContext_51->params_0[int(85)];

#line 1711
        }
        int _S406 = int(kernelContext_51->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_51->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_51->params_0[int(43)] * 1759714724U)));

#line 1716
        k_4 = 0U;
        for(;;)
        {

#line 1717
            if(k_4 < (1U + k_3))
            {
            }
            else
            {

#line 1717
                break;
            }


            if(k_4 > 0U)
            {
                thread int dx_2;

#line 1723
                thread int dy_2;
                bool _S407 = sampleDiskOffset_0(_S406, &nrng_1, &dx_2, &dy_2);

#line 1724
                if(!_S407)
                {

#line 1725
                    k_4 = k_4 + 1U;

#line 1717
                    continue;
                }

#line 1726
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1728
                    _S401 = true;

#line 1728
                }
                else
                {

#line 1728
                    _S401 = ny_5 < int(0);

#line 1728
                }

#line 1728
                if(_S401)
                {

#line 1728
                    _S402 = true;

#line 1728
                }
                else
                {

#line 1728
                    _S402 = nx_7 >= int(w_8);

#line 1728
                }

#line 1728
                if(_S402)
                {

#line 1728
                    _S403 = true;

#line 1728
                }
                else
                {

#line 1728
                    _S403 = ny_5 >= int(kernelContext_51->params_0[int(1)]);

#line 1728
                }

#line 1728
                if(_S403)
                {

#line 1729
                    k_4 = k_4 + 1U;

#line 1717
                    continue;
                }

#line 1717
                ny_3 = ny_5;

#line 1717
                nx_5 = nx_7;



            }
            else
            {

#line 1721
                ny_3 = ny_4;

#line 1721
                nx_5 = nx_6;

#line 1721
            }

#line 1731
            uint ro_3 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1731
            float _S408 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1732
                _S401 = k_4 == 0U;

#line 1732
            }
            else
            {

#line 1732
                _S401 = false;

#line 1732
            }

#line 1732
            bool _S409 = restirCompatible_0(ro_3, p_18, n_14, pHitT_3, _S408, objMat_3, _S401, kernelContext_51);

#line 1732
            if(!_S409)
            {

#line 1733
                k_4 = k_4 + 1U;

#line 1717
                continue;
            }

#line 1734
            float _S410 = min(*(kernelContext_51->restir_0+(ro_3 + 5U)), _S394);
            if(_S410 <= 0.0f)
            {

#line 1736
                k_4 = k_4 + 1U;

#line 1717
                continue;
            }

#line 1737
            uint ei_0 = (as_type<uint>((*(kernelContext_51->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S410;
            if(ei_0 == 0U)
            {

#line 1739
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1717
                continue;
            }

#line 1741
            float3 xc_0 = float3(*(kernelContext_51->restir_0+(ro_3 + 1U)), *(kernelContext_51->restir_0+(ro_3 + 2U)), *(kernelContext_51->restir_0+(ro_3 + 3U)));
            thread float3 wi_5;

#line 1742
            thread float3 g_2;
            thread float dist_3;

#line 1743
            thread float cosi_3;

#line 1743
            thread float plsa_3;

#line 1743
            bool _S411 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_18, n_14, &wi_5, &dist_3, &cosi_3, &g_2, &plsa_3, kernelContext_51);

            if(_S411)
            {
                float3 wiL_6 = float3(dot(wi_5, T_1), dot(wi_5, B_1), cosi_3);

#line 1747
                float3 _S412 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_51);
                float _S413 = lum_0(_S412 * g_2);

#line 1748
                float _S414 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1748
                q_8 = _S413 * _S414;

#line 1745
            }
            else
            {

#line 1745
                q_8 = 0.0f;

#line 1745
            }

#line 1750
            float wgt_2 = q_8 * *(kernelContext_51->restir_0+(ro_3 + 4U)) * _S410;
            if(wgt_2 > 0.0f)
            {

#line 1751
                _S402 = isfinite(wgt_2);

#line 1751
            }
            else
            {

#line 1751
                _S402 = false;

#line 1751
            }

#line 1751
            if(_S402)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S415 = Rng_next_0(rng_5);

#line 1754
                if((_S415 * wsum_4) < wgt_2)
                {

#line 1754
                    selE_0 = ei_0;

#line 1754
                    phat_1 = q_8;

#line 1754
                    selX_0 = xc_0;

#line 1754
                }
                else
                {

#line 1754
                    selE_0 = selE_1;

#line 1754
                    phat_1 = selPhat_1;

#line 1754
                    selX_0 = selX_1;

#line 1754
                }

#line 1754
                selPhat_0 = wsum_4;

#line 1751
            }
            else
            {

#line 1751
                selE_0 = selE_1;

#line 1751
                phat_1 = selPhat_1;

#line 1751
                selX_0 = selX_1;

#line 1751
                selPhat_0 = wsum_2;

#line 1751
            }

#line 1751
            selE_1 = selE_0;

#line 1751
            selPhat_1 = phat_1;

#line 1751
            selX_1 = selX_0;

#line 1751
            mTotal_2 = mTotal_4;

#line 1751
            wsum_2 = selPhat_0;

#line 1717
            k_4 = k_4 + 1U;

#line 1717
        }

#line 1703
    }

#line 1763
    thread RestirPick_0 r_8;
    if(selE_1 != 0U)
    {

#line 1764
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1764
    }
    else
    {

#line 1764
        crossFrame_1 = false;

#line 1764
    }

#line 1764
    (&r_8)->valid_0 = crossFrame_1;
    (&r_8)->e_1 = selE_1;
    (&r_8)->x_9 = selX_1;
    (&r_8)->W_0 = 0.0f;
    (&r_8)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S416 = selE_1 - 1U;

#line 1771
        thread float3 wi_6;

#line 1771
        thread float3 g_3;
        thread float dist_4;

#line 1772
        thread float cosi_4;

#line 1772
        thread float plsa_4;

#line 1772
        bool _S417 = restirLight_0(_S416, recv_1, selX_1, p_18, n_14, &wi_6, &dist_4, &cosi_4, &g_3, &plsa_4, kernelContext_51);

#line 1772
        bool _S418 = occluded_0(p_18, wi_6, dist_4 * 0.99900001287460327f, kernelContext_51);

        (&r_8)->occ_0 = _S418;
        if(!_S418)
        {

#line 1781
            if(hasHistory_1)
            {
                if(kernelContext_51->params_0[int(6)] == 0U)
                {

#line 1783
                    crossFrame_1 = kernelContext_51->params_0[int(99)] != 0U;

#line 1783
                }
                else
                {

#line 1783
                    crossFrame_1 = false;

#line 1783
                }
                uint _S419 = pixel_9 % w_8;

#line 1784
                int nx_8 = int(_S419);
                uint _S420 = pixel_9 / w_8;

#line 1785
                int ny_6 = int(_S420);
                if(crossFrame_1)
                {

#line 1786
                    k_3 = 0U;

#line 1786
                }
                else
                {

#line 1786
                    k_3 = kernelContext_51->params_0[int(85)];

#line 1786
                }
                int _S421 = int(kernelContext_51->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_51->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_51->params_0[int(43)] * 1759714724U)));

#line 1789
                k_4 = 0U;

#line 1789
                q_8 = mInit_0;
                for(;;)
                {

#line 1790
                    if(k_4 < (1U + k_3))
                    {
                    }
                    else
                    {

#line 1790
                        break;
                    }


                    if(k_4 > 0U)
                    {
                        thread int dx_3;

#line 1796
                        thread int dy_3;
                        bool _S422 = sampleDiskOffset_0(_S421, &nrng_2, &dx_3, &dy_3);

#line 1797
                        if(!_S422)
                        {

#line 1798
                            k_4 = k_4 + 1U;

#line 1790
                            continue;
                        }

#line 1799
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1801
                            hasHistory_1 = true;

#line 1801
                        }
                        else
                        {

#line 1801
                            hasHistory_1 = ny_7 < int(0);

#line 1801
                        }

#line 1801
                        if(hasHistory_1)
                        {

#line 1801
                            _S401 = true;

#line 1801
                        }
                        else
                        {

#line 1801
                            _S401 = nx_9 >= int(w_8);

#line 1801
                        }

#line 1801
                        if(_S401)
                        {

#line 1801
                            _S402 = true;

#line 1801
                        }
                        else
                        {

#line 1801
                            _S402 = ny_7 >= int(kernelContext_51->params_0[int(1)]);

#line 1801
                        }

#line 1801
                        if(_S402)
                        {

#line 1802
                            k_4 = k_4 + 1U;

#line 1790
                            continue;
                        }

#line 1790
                        ny_3 = ny_7;

#line 1790
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1794
                        ny_3 = ny_6;

#line 1794
                        nx_5 = nx_8;

#line 1794
                    }

#line 1804
                    uint ro_4 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1804
                    float _S423 = surf_2->alpha_5;
                    if(crossFrame_1)
                    {

#line 1805
                        hasHistory_1 = k_4 == 0U;

#line 1805
                    }
                    else
                    {

#line 1805
                        hasHistory_1 = false;

#line 1805
                    }

#line 1805
                    bool _S424 = restirCompatible_0(ro_4, p_18, n_14, pHitT_3, _S423, objMat_3, hasHistory_1, kernelContext_51);

#line 1805
                    if(!_S424)
                    {

#line 1806
                        k_4 = k_4 + 1U;

#line 1790
                        continue;
                    }

#line 1807
                    float _S425 = min(*(kernelContext_51->restir_0+(ro_4 + 5U)), _S394);
                    if(_S425 <= 0.0f)
                    {

#line 1809
                        k_4 = k_4 + 1U;

#line 1790
                        continue;
                    }

#line 1810
                    if(crossFrame_1)
                    {

#line 1810
                        _S401 = k_4 == 0U;

#line 1810
                    }
                    else
                    {

#line 1810
                        _S401 = false;

#line 1810
                    }

#line 1810
                    if(_S401)
                    {

#line 1810
                        selX_0 = p_18;

#line 1810
                    }
                    else
                    {

#line 1810
                        selX_0 = float3(*(kernelContext_51->restir_0+(ro_4 + 8U)), *(kernelContext_51->restir_0+(ro_4 + 9U)), *(kernelContext_51->restir_0+(ro_4 + 10U)));

#line 1810
                    }
                    if(crossFrame_1)
                    {

#line 1811
                        _S402 = k_4 == 0U;

#line 1811
                    }
                    else
                    {

#line 1811
                        _S402 = false;

#line 1811
                    }

#line 1811
                    float3 qn_0;

#line 1811
                    if(_S402)
                    {

#line 1811
                        qn_0 = n_14;

#line 1811
                    }
                    else
                    {

#line 1811
                        qn_0 = float3(*(kernelContext_51->restir_0+(ro_4 + 11U)), *(kernelContext_51->restir_0+(ro_4 + 12U)), *(kernelContext_51->restir_0+(ro_4 + 13U)));

#line 1811
                    }
                    if((length(selX_0 - p_18)) < 9.9999997473787516e-05f)
                    {

#line 1812
                        q_8 = q_8 + _S425;


                        k_4 = k_4 + 1U;

#line 1790
                        continue;
                    }

#line 1817
                    thread float3 qwi_0;

#line 1817
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1818
                    thread float qcosi_0;

#line 1818
                    thread float qplsa_0;

#line 1818
                    bool _S426 = restirLight_0(_S416, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_51);

                    if(_S426)
                    {

#line 1820
                        bool _S427 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_51);

#line 1820
                        _S403 = !_S427;

#line 1820
                    }
                    else
                    {

#line 1820
                        _S403 = false;

#line 1820
                    }

#line 1819
                    if(_S403)
                    {

#line 1819
                        phat_1 = q_8 + _S425;

#line 1819
                    }
                    else
                    {

#line 1819
                        phat_1 = q_8;

#line 1819
                    }

#line 1819
                    q_8 = phat_1;

#line 1790
                    k_4 = k_4 + 1U;

#line 1790
                }

#line 1781
            }
            else
            {

#line 1781
                q_8 = mInit_0;

#line 1781
            }

#line 1826
            float wOut_0 = wsum_2 / max(q_8 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1827
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1827
            }
            else
            {

#line 1827
                hasHistory_1 = false;

#line 1827
            }

#line 1827
            if(hasHistory_1)
            {

#line 1827
                selPhat_1 = wOut_0;

#line 1827
            }
            else
            {

#line 1827
                selPhat_1 = 0.0f;

#line 1827
            }

#line 1827
            (&r_8)->W_0 = selPhat_1;

#line 1775
        }

#line 1769
    }

#line 1830
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_51->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_51->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_51->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_51->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S428 = kernelContext_51->restir_0+(co_2 + 4U);

#line 1835
    if((&r_8)->occ_0)
    {

#line 1835
        selPhat_1 = 0.0f;

#line 1835
    }
    else
    {

#line 1835
        selPhat_1 = (&r_8)->W_0;

#line 1835
    }

#line 1835
    *_S428 = selPhat_1;
    *(kernelContext_51->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_8;
}


#line 152
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_52)
{

#line 152
    float _S429 = pf_0(45U, kernelContext_52);

#line 152
    float _S430 = pf_0(46U, kernelContext_52);

#line 152
    float _S431 = pf_0(47U, kernelContext_52);

#line 152
    float _S432 = pf_0(48U, kernelContext_52);

#line 152
    return float4(_S429, _S430, _S431, _S432);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_19, KernelContext_0 thread* kernelContext_53)
{

#line 53
    float4 _S433 = nrcBounds_0(kernelContext_53);

#line 53
    return saturate((p_19 - _S433.xyz) * float3(_S433.w) );
}


#line 29
float nrcLevelRes_0(uint l_2)
{

#line 29
    return floor(16.0f * pow(1.5f, float(l_2)));
}


#line 24
uint nrcHash_0(uint3 c_11, uint level_0)
{
    return ((((c_11.x) ^ (c_11.y * 2654435761U)) ^ (c_11.z * 805459861U)) ^ (level_0 * 2654435761U)) & 32767U;
}


#line 41
void nrcCorner_0(float3 u_8, uint level_1, uint k_5, uint thread* slot_1, float thread* w_9)
{

    float3 s_11 = u_8 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_11);
    float3 t_6 = s_11 - f_2;
    uint _S434 = k_5 & 1U;

#line 47
    uint _S435 = (k_5 >> 1U) & 1U;

#line 47
    uint _S436 = (k_5 >> 2U) & 1U;
    uint3 c_12 = uint3(f_2) + uint3(_S434, _S435, _S436);

#line 48
    float _S437;
    if(_S434 != 0U)
    {

#line 49
        _S437 = t_6.x;

#line 49
    }
    else
    {

#line 49
        _S437 = 1.0f - t_6.x;

#line 49
    }

#line 49
    float _S438;

#line 49
    if(_S435 != 0U)
    {

#line 49
        _S438 = t_6.y;

#line 49
    }
    else
    {

#line 49
        _S438 = 1.0f - t_6.y;

#line 49
    }

#line 49
    float _S439 = _S437 * _S438;

#line 49
    if(_S436 != 0U)
    {

#line 49
        _S437 = t_6.z;

#line 49
    }
    else
    {

#line 49
        _S437 = 1.0f - t_6.z;

#line 49
    }

#line 49
    *w_9 = _S439 * _S437;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_12, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_11)
{

#line 55
    float _S440;

#line 55
    if(x_11 > 20.0f)
    {

#line 55
        _S440 = x_11;

#line 55
    }
    else
    {

#line 55
        _S440 = log(1.0f + exp(x_11));

#line 55
    }

#line 55
    return _S440;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_12;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_6;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_20, float3 n_15, KernelContext_0 thread* kernelContext_54)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S441 = nrcUnit_0(p_20, kernelContext_54);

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
            nrcCorner_0(_S441, l_3, k_6, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_54->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_54->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S442 = 2U * l_3;

#line 72
        (&a_7)->x_12[_S442] = f0_1;
        (&a_7)->x_12[_S442 + 1U] = f1_0;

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
        (&a_7)->x_12[16U + k_6] = n_15[k_6];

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
        float device* _S443 = kernelContext_54->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S443;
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
            float s_12 = f0_1 + *(kernelContext_54->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_12[k_6];

#line 80
            k_6 = k_6 + 1U;

#line 80
            f0_1 = s_12;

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
        float device* _S444 = kernelContext_54->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S444;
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
            float s_13 = f0_1 + *(kernelContext_54->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_7)->a1_1[k_6];

#line 87
            k_6 = k_6 + 1U;

#line 87
            f0_1 = s_13;

#line 87
        }

        (&a_7)->a2_1[j_5] = max(f0_1, 0.0f);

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
        float device* _S445 = kernelContext_54->restir_0+(526080U + o_10);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S445;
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
            float s_14 = f0_1 + *(kernelContext_54->restir_0+(525984U + o_10 * 32U + k_6)) * (&a_7)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_14;

#line 94
        }

        (&a_7)->pre3_0[o_10] = f0_1;
        (&a_7)->y_6[o_10] = nrcSoftplus_0(f0_1);

#line 91
        o_10 = o_10 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_21, float3 n_16, KernelContext_0 thread* kernelContext_55)
{

#line 102
    NrcAct_0 _S446 = nrcForward_0(p_21, n_16, kernelContext_55);

#line 102
    return _S446.y_6;
}


#line 290 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S447 = vh_1.x;

#line 293
    float _S448 = vh_1.y;

#line 293
    float lensq_0 = _S447 * _S447 + _S448 * _S448;

#line 293
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 294
        t1_1 = float3(- _S448, _S447, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 294
    }
    else
    {

#line 294
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 294
    }

    float r_9 = sqrt(u1_3);
    float phi_5 = 6.2831854820251465f * u2_3;
    float a_8 = r_9 * cos(phi_5);

    float s_15 = 0.5f * (1.0f + vh_1.z);
    float _S449 = 1.0f - a_8 * a_8;

#line 301
    float b_3 = (1.0f - s_15) * sqrt(_S449) + s_15 * (r_9 * sin(phi_5));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_3)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S449 - b_3 * b_3)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_4, float u2_4)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_4, u2_4);
}


#line 12 "shaders/include/guiding.slang"
float3 guideEqualAreaSquareToSphere_0(float2 uv_3)
{
    float u_9 = 2.0f * uv_3.x - 1.0f;
    float v_8 = 2.0f * uv_3.y - 1.0f;
    float up_0 = abs(u_9);
    float vp_0 = abs(v_8);
    float signedDist_0 = 1.0f - (up_0 + vp_0);

    float r_10 = 1.0f - abs(signedDist_0);

#line 20
    float phi_6;
    if(r_10 == 0.0f)
    {

#line 21
        phi_6 = 1.0f;

#line 21
    }
    else
    {

#line 21
        phi_6 = ((vp_0 - up_0) / r_10 + 1.0f) * 0.78539818525314331f;

#line 21
    }

#line 21
    float _S450;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S450 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S450 = 1.0f;

#line 22
    }

#line 22
    float _S451 = r_10 * r_10;

#line 22
    float z_1 = _S450 * (1.0f - _S451);
    float rad_2 = r_10 * sqrt(max(2.0f - _S451, 0.0f));
    if(u_9 < 0.0f)
    {

#line 24
        _S450 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S450 = 1.0f;

#line 24
    }

#line 24
    float x_13 = _S450 * abs(cos(phi_6)) * rad_2;
    if(v_8 < 0.0f)
    {

#line 25
        _S450 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S450 = 1.0f;

#line 25
    }
    return normalize(float3(x_13, _S450 * abs(sin(phi_6)) * rad_2, z_1));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_5, float u2_5, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S452;

#line 122
    uint rx_0;

#line 122
    float binW_0;

    float targetY_0 = u1_5 * totalW_2;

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
        float _S453 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S453)
        {

#line 131
            _S452 = true;

#line 131
        }
        else
        {

#line 131
            _S452 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S452)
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
        accY_0 = _S453;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_5 * rowW_0;



    uint _S454 = cellBase_3 + ry_0 * 8U;

#line 145
    uint x_14 = 0U;

#line 145
    float accX_0 = 0.0f;
    for(;;)
    {

#line 146
        if(x_14 < 8U)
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
        float bw_0 = (as_type<float>((*(grid_3+(_S454 + x_14)))));
        float _S455 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S455)
        {

#line 149
            _S452 = true;

#line 149
        }
        else
        {

#line 149
            _S452 = x_14 == 7U;

#line 149
        }

#line 149
        if(_S452)
        {

#line 149
            binW_0 = bw_0;

#line 149
            rx_0 = x_14;



            break;
        }

#line 146
        x_14 = x_14 + 1U;

#line 146
        accX_0 = _S455;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1157 "shaders/include/pt_core.slang"
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_7;
    float2 bary_3;
    bool hasBary_0;
};


#line 1095
struct ShadowRay_0
{
    bool valid_1;
    float3 org_1;
    float tmax_2;
    float3 dir_3;
    float3 contrib_0;
};


#line 1967
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, KernelContext_0 thread* kernelContext_56)
{

#line 1967
    bool _S456;

#line 1967
    uint k_7;

#line 1972
    shadowOut_0->valid_1 = false;
    float3 _S457 = float3(0.0f) ;

#line 1973
    shadowOut_0->org_1 = _S457;
    shadowOut_0->tmax_2 = 0.0f;
    shadowOut_0->dir_3 = _S457;
    shadowOut_0->contrib_0 = _S457;

#line 1976
    float _S458 = pf_0(20U, kernelContext_56);

#line 1976
    float _S459 = pf_0(21U, kernelContext_56);

#line 1976
    float _S460 = pf_0(22U, kernelContext_56);
    float3 _S461 = float3(_S458, _S459, _S460);

#line 1977
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1978
        alive_0 = kernelContext_56->params_0[int(28)] != 0U;

#line 1978
    }
    else
    {

#line 1978
        alive_0 = false;

#line 1978
    }
    uint _S462 = kernelContext_56->params_0[int(5)];
    uint emitterCount_1 = kernelContext_56->params_0[int(23)];
    bool hasEnv_0 = kernelContext_56->params_0[int(24)] > 0U;

#line 1981
    float envPickP_0;

    if(hasEnv_0)
    {

#line 1983
        if(emitterCount_1 > 0U)
        {

#line 1983
            envPickP_0 = 0.5f;

#line 1983
        }
        else
        {

#line 1983
            envPickP_0 = 1.0f;

#line 1983
        }

#line 1983
    }
    else
    {

#line 1983
        envPickP_0 = 0.0f;

#line 1983
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1985
    uint cls_4 = st_2->cls_0;

#line 1985
    float3 dir_4 = st_2->dir_0;

#line 1985
    float3 org_2 = st_2->org_0;

#line 1985
    float lambda_1 = st_2->lambda_0;

#line 1985
    uint once_0 = 0U;

#line 1985
    float3 thr_1 = st_2->thr_0;

#line 1992
    for(;;)
    {

#line 1992
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1992
            alive_0 = true;

#line 1992
            break;
        }

#line 1992
        float wB_0;

#line 1992
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1996
                _S456 = depth_6 == 0U;

#line 1996
            }
            else
            {

#line 1996
                _S456 = false;

#line 1996
            }

#line 1996
            if(_S456)
            {

#line 1996
                _S456 = kernelContext_56->params_0[int(36)] != 0U;

#line 1996
            }
            else
            {

#line 1996
                _S456 = false;

#line 1996
            }

#line 1996
            if(_S456)
            {

#line 1996
                restirClear_0(pixel_10, kernelContext_56);

#line 1996
            }


            bool _S463 = depth_6 == 0U;

#line 1999
            if(_S463)
            {

#line 1999
                _S456 = kernelContext_56->params_0[int(42)] != 0U;

#line 1999
            }
            else
            {

#line 1999
                _S456 = false;

#line 1999
            }

#line 1999
            if(_S456)
            {

#line 1999
                alive_0 = false;


                break;
            }

            float3 _S464 = thr_1 * _S461;

#line 2005
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S464, kernelContext_56);
            if(alive_0)
            {

#line 2006
                addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, _S464, kernelContext_56);

#line 2006
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 2013
                        _S456 = depth_6 == 1U;

#line 2013
                    }
                    else
                    {

#line 2013
                        _S456 = false;

#line 2013
                    }
                    if(_S456)
                    {

#line 2014
                        envPickP_0 = 1.0f;

#line 2014
                    }
                    else
                    {

#line 2015
                        if(alive_0)
                        {
                        }
                        else
                        {

#line 2015
                            envPickP_0 = st_2->prevPEnv_0;

#line 2015
                        }

#line 2014
                    }

#line 2014
                    float _S465 = envPdf_0(dir_4, kernelContext_56);

                    float pl_1 = envPickP_0 * _S465;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1;
                    if(den_0 > 0.0f)
                    {

#line 2018
                        envPickP_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 2018
                    }
                    else
                    {

#line 2018
                        envPickP_0 = 1.0f;

#line 2018
                    }

#line 2018
                    wB_0 = envPickP_0;

#line 2011
                }
                else
                {

#line 2011
                    wB_0 = 1.0f;

#line 2011
                }

#line 2020
                if(_S463)
                {

#line 2020
                    float3 _S466 = envRadianceBilinear_0(dir_4, kernelContext_56);

#line 2020
                    envCol_0 = _S466;

#line 2020
                }
                else
                {

#line 2020
                    float3 _S467 = envRadiance_0(dir_4, kernelContext_56);

#line 2020
                    envCol_0 = _S467;

#line 2020
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 2021
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, envContrib_0, kernelContext_56);

                if(alive_0)
                {

#line 2023
                    addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, envContrib_0, kernelContext_56);

#line 2023
                }

#line 2008
            }

#line 2027
            if(depth_6 >= 1U)
            {

#line 2027
                alive_0 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 2027
            }
            else
            {

#line 2027
                alive_0 = false;

#line 2027
            }

#line 2027
            if(alive_0)
            {

#line 2027
                alive_0 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2027
            }
            else
            {

#line 2027
                alive_0 = false;

#line 2027
            }

#line 2027
            if(alive_0)
            {
                if(hasEnv_0)
                {

#line 2029
                    float3 _S468 = envRadiance_0(dir_4, kernelContext_56);

#line 2029
                    envCol_0 = _S468;

#line 2029
                }
                else
                {

#line 2029
                    envCol_0 = _S457;

#line 2029
                }

#line 2029
                float3 incBg_0 = _S461 + envCol_0;
                uint writeHalf_1 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2030
                float _S469 = pf_0(115U, kernelContext_56);
                guideRecord_0(guideGrid_1, writeHalf_1, org_2, dir_4, _S469, lum_0(incBg_0));

#line 2027
            }

#line 2027
            alive_0 = false;

#line 2034
            break;
        }

#line 2034
        uint _S470 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S471 = inst_5 + 3U;

#line 2038
        uint instFlags_0 = kernelContext_56->instances_0[_S471] >> 24U;
        bool _S472 = depth_6 == 0U;

#line 2039
        if(_S472)
        {

#line 2039
            _S456 = (instFlags_0 & 32U) != 0U;

#line 2039
        }
        else
        {

#line 2039
            _S456 = false;

#line 2039
        }

#line 2039
        if(_S456)
        {

#line 2039
            alive_0 = false;



            break;
        }

#line 2043
        uint _S473 = hq_0->prim_2;

        uint tri_3 = kernelContext_56->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_56->instances_0[inst_5];
        uint i0_2 = kernelContext_56->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_56->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_56->indices_0[tri_3 + 2U] + vo_3;

#line 2049
        InstXform_0 _S474 = loadInstXform_0(inst_5 + 4U, kernelContext_56);

#line 2049
        float3 _S475 = vertexPos_0(i0_2, kernelContext_56);

#line 2049
        thread InstXform_0 _S476 = _S474;

#line 2049
        float3 _S477 = xformPoint_0(&_S476, _S475);

#line 2049
        float3 _S478 = vertexPos_0(i1_1, kernelContext_56);

#line 2049
        thread InstXform_0 _S479 = _S474;

#line 2049
        float3 _S480 = xformPoint_0(&_S479, _S478);

#line 2049
        float3 _S481 = vertexPos_0(i2_1, kernelContext_56);

#line 2049
        thread InstXform_0 _S482 = _S474;

#line 2049
        float3 _S483 = xformPoint_0(&_S482, _S481);

#line 2055
        float3 e1_1 = _S480 - _S477;
        float3 e2_1 = _S483 - _S477;
        float3 _S484 = cross(e1_1, e2_1);

#line 2057
        float3 nOut_0 = normalize(_S484);
        float3 wo_2 = - dir_4;
        float _S485 = dot(nOut_0, wo_2);

#line 2059
        bool outside_1 = _S485 > 0.0f;
        if(outside_1)
        {

#line 2060
            envCol_0 = nOut_0;

#line 2060
        }
        else
        {

#line 2060
            envCol_0 = - nOut_0;

#line 2060
        }

#line 2060
        float _S486 = hq_0->t_7;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_7;
        float3 hit_1 = org_2 + dir_4 * float3(_S486) ;

#line 2063
        float b1_2;

#line 2063
        float b2_2;

#line 2069
        if(hq_0->hasBary_0)
        {

            float _S487 = hq_0->bary_3.y;

#line 2072
            b1_2 = hq_0->bary_3.x;

#line 2072
            b2_2 = _S487;

#line 2069
        }
        else
        {

#line 2076
            float3 e3_0 = hit_1 - _S477;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S488 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S489 = dot(e3_0, e1_1);

#line 2081
            float _S490 = dot(e3_0, e2_1);
            float _S491 = (d11_0 * _S490 - d12_0 * _S489) / _S488;

#line 2082
            b1_2 = (d22_0 * _S489 - d12_0 * _S490) / _S488;

#line 2082
            b2_2 = _S491;

#line 2069
        }

#line 2084
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2084
        bool _S492;

        if(alphaCompiled_0)
        {

#line 2086
            _S492 = kernelContext_56->params_0[int(81)] != 0U;

#line 2086
        }
        else
        {

#line 2086
            _S492 = false;

#line 2086
        }

#line 2086
        bool _S493;

#line 2086
        uint texCoat_0;

#line 2086
        float3 ns_2;

#line 2086
        float3 p_22;

#line 2086
        float3 n_17;

#line 2086
        float3 albedo_3;

#line 2086
        if(_S492)
        {

#line 2086
            float _S494 = opacityAt_0(_S470, _S473, float2(b1_2, b2_2), kernelContext_56);


            if(_S494 < 1.0f)
            {

#line 2089
                float _S495 = Rng_next_0(&rng_6);

#line 2089
                _S493 = _S495 >= _S494;

#line 2089
            }
            else
            {

#line 2089
                _S493 = false;

#line 2089
            }

#line 2089
            if(_S493)
            {
                uint miPass_0 = kernelContext_56->instances_0[inst_5 + 2U] * 56U;
                float volDens_0 = kernelContext_56->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 2093
                    alive_0 = volDens_0 > 0.0f;

#line 2093
                }
                else
                {

#line 2093
                    alive_0 = false;

#line 2093
                }

#line 2093
                if(alive_0)
                {

#line 2093
                    alive_0 = outside_1;

#line 2093
                }
                else
                {

#line 2093
                    alive_0 = false;

#line 2093
                }

#line 2093
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_56->materials_0[miPass_0 + 28U], kernelContext_56->materials_0[miPass_0 + 29U], kernelContext_56->materials_0[miPass_0 + 30U]);
                    float3 _S496 = float3(1.0f) ;

#line 2096
                    float3 sigmaA_0 = ((_S496 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S497 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 2097
                    k_7 = 0U;

#line 2097
                    ns_2 = _S497;

#line 2097
                    envPickP_0 = 0.0f;


                    for(;;)
                    {

#line 2100
                        if(k_7 < 6U)
                        {
                        }
                        else
                        {

#line 2100
                            alive_0 = false;

#line 2100
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_4;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_56->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2109
                            bool _S498 = ((&wq_0)->next());

#line 2109
                            if(_S498)
                            {
                            }
                            else
                            {

#line 2109
                                break;
                            }

#line 2109
                        }
                        uint _S499 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2110
                        if(_S499 != 1U)
                        {

#line 2110
                            alive_0 = false;
                            break;
                        }

#line 2112
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S500 = ((&wq_0)->get_committed_instance_id());

#line 2114
                        uint _S501 = ((&wq_0)->get_committed_primitive_id());

#line 2114
                        float2 _S502 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2114
                        float _S503 = opacityAt_0(_S500, _S501, _S502, kernelContext_56);
                        if(_S503 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_4 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_7 = k_7 + 1U;

#line 2118
                            ns_2 = wOrg_0;

#line 2118
                            envPickP_0 = wDist_0;

#line 2100
                            continue;
                        }

#line 2100
                        alive_0 = true;

#line 2100
                        envPickP_0 = wDist_0;

#line 2121
                        break;
                    }
                    if(alive_0)
                    {

#line 2123
                        p_22 = exp(- sigmaA_0 * float3(envPickP_0) );

#line 2123
                    }
                    else
                    {

#line 2123
                        p_22 = _S457;

#line 2123
                    }
                    if(hasEnv_0)
                    {

#line 2124
                        float3 _S504 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_56);

#line 2124
                        n_17 = _S504;

#line 2124
                    }
                    else
                    {

#line 2124
                        n_17 = _S461;

#line 2124
                    }

#line 2124
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2127
                        if(texCoat_0 < _S462)
                        {
                        }
                        else
                        {

#line 2127
                            albedo_3 = _S457;

#line 2127
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_56->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 7U])))));
                            float _S505 = sWi_0.y;

#line 2133
                            if(_S505 > 0.0f)
                            {

#line 2133
                                bool _S506 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_56);

#line 2133
                                _S456 = !_S506;

#line 2133
                            }
                            else
                            {

#line 2133
                                _S456 = false;

#line 2133
                            }

#line 2133
                            if(_S456)
                            {

#line 2133
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_56->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_56->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S505)) , _S457, float3(0.2800000011920929f) );

#line 2133
                            }
                            else
                            {

#line 2133
                                albedo_3 = _S457;

#line 2133
                            }

#line 2138
                            break;
                        }

#line 2127
                        texCoat_0 = texCoat_0 + 1U;

#line 2127
                    }

#line 2127
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S496 - p_22) * (volAbs_0 * (float3(0.045000001788139343f)  * n_17 + albedo_3)), kernelContext_56);

#line 2143
                    if(!alive_0)
                    {

#line 2143
                        alive_0 = false;


                        break;
                    }

#line 2146
                    thr_1 = thr_1 * p_22;

#line 2093
                }

#line 2093
                org_2 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 2093
                alive_0 = true;

#line 2151
                break;
            }

#line 2086
        }

#line 2154
        float3 _S507 = offsetRayT_0(hit_1, envCol_0, _S486);
        bool _S508 = depth_6 == 1U;

#line 2155
        if(_S508)
        {

#line 2155
            _S493 = st_2->gi_0;

#line 2155
        }
        else
        {

#line 2155
            _S493 = false;

#line 2155
        }

#line 2155
        if(_S493)
        {

            uint _S509 = restirBase_0(pixel_10, kernelContext_56->params_0[int(6)] & 1U);

#line 2158
            k_7 = 0U;
            for(;;)
            {

#line 2159
                if(k_7 < 3U)
                {
                }
                else
                {

#line 2159
                    break;
                }
                *(kernelContext_56->restir_0+(_S509 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_56->restir_0+(_S509 + 19U + k_7)) = envCol_0[k_7];

#line 2159
                k_7 = k_7 + 1U;

#line 2159
            }

#line 2164
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2155
        }

#line 2155
        float3 _S510 = vertexNormal_0(i0_2, kernelContext_56);

#line 2155
        float3 _S511 = vertexNormal_0(i1_1, kernelContext_56);

#line 2155
        float3 _S512 = vertexNormal_0(i2_1, kernelContext_56);

#line 2155
        float3 _S513 = float3(b0_1) ;

#line 2172
        float3 nsObj_1 = _S513 * _S510 + float3(b1_2)  * _S511 + float3(b2_2)  * _S512;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2174
            thread InstXform_0 _S514 = _S474;

#line 2174
            NormalXform_0 _S515 = makeNormalXform_0(&_S514);

#line 2174
            thread NormalXform_0 _S516 = _S515;

#line 2174
            float3 _S517 = xformNormal_0(&_S516, _S510);

#line 2174
            thread NormalXform_0 _S518 = _S515;

#line 2174
            float3 _S519 = xformNormal_0(&_S518, _S511);

#line 2174
            thread NormalXform_0 _S520 = _S515;

#line 2174
            float3 _S521 = xformNormal_0(&_S520, _S512);

#line 2180
            float3 ns_3 = normalize(_S513 * _S517 + float3(b1_2)  * _S519 + float3(b2_2)  * _S521);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 2181
                ns_2 = - ns_3;

#line 2181
            }
            else
            {

#line 2181
                ns_2 = ns_3;

#line 2181
            }

#line 2181
            p_22 = offsetRayT_0(shadingPointOffset_0(hit_1, _S477, _S480, _S483, _S517, _S519, _S521, b1_2, b2_2, envCol_0), envCol_0, _S486);

#line 2174
        }
        else
        {

#line 2174
            ns_2 = nOut_0;

#line 2174
            p_22 = _S507;

#line 2174
        }

#line 2186
        if(outside_1)
        {

#line 2186
            n_17 = ns_2;

#line 2186
        }
        else
        {

#line 2186
            n_17 = - ns_2;

#line 2186
        }


        uint _S522 = inst_5 + 2U;

#line 2189
        uint mi_3 = kernelContext_56->instances_0[_S522] * 56U;
        uint matFlags_1 = (as_type<uint>((kernelContext_56->materials_0[mi_3 + 35U])));
        float3 albedo_4 = float3(kernelContext_56->materials_0[mi_3], kernelContext_56->materials_0[mi_3 + 1U], kernelContext_56->materials_0[mi_3 + 2U]);
        if((matFlags_1 & 1U) != 0U)
        {
            uint _S523 = 8U * i0_2;
            uint _S524 = 8U * i1_1;
            uint _S525 = 8U * i2_1;

#line 2196
            albedo_3 = albedo_4 * (_S513 * float3(kernelContext_56->uvs_0[_S523 + 4U], kernelContext_56->uvs_0[_S523 + 5U], kernelContext_56->uvs_0[_S523 + 6U]) + float3(b1_2)  * float3(kernelContext_56->uvs_0[_S524 + 4U], kernelContext_56->uvs_0[_S524 + 5U], kernelContext_56->uvs_0[_S524 + 6U]) + float3(b2_2)  * float3(kernelContext_56->uvs_0[_S525 + 4U], kernelContext_56->uvs_0[_S525 + 5U], kernelContext_56->uvs_0[_S525 + 6U]));

#line 2192
        }
        else
        {

#line 2192
            albedo_3 = albedo_4;

#line 2192
        }

#line 2200
        uint texBase_0 = uint(kernelContext_56->materials_0[mi_3 + 10U]);
        uint texMR_0 = uint(kernelContext_56->materials_0[mi_3 + 11U]);
        uint texEm_0 = uint(kernelContext_56->materials_0[mi_3 + 12U]);
        uint texNm_1 = uint(kernelContext_56->materials_0[mi_3 + 13U]);

#line 2203
        float aniso_0;
        if(layeredBsdfCompiled_0)
        {

#line 2204
            aniso_0 = clamp(kernelContext_56->materials_0[mi_3 + 32U], 0.0f, 1.0f);

#line 2204
        }
        else
        {

#line 2204
            aniso_0 = 0.0f;

#line 2204
        }

#line 2204
        float anisoRot_0;
        if(layeredBsdfCompiled_0)
        {

#line 2205
            anisoRot_0 = kernelContext_56->materials_0[mi_3 + 33U];

#line 2205
        }
        else
        {

#line 2205
            anisoRot_0 = 0.0f;

#line 2205
        }
        if(layeredBsdfCompiled_0)
        {

#line 2206
            k_7 = uint(kernelContext_56->materials_0[mi_3 + 34U]);

#line 2206
        }
        else
        {

#line 2206
            k_7 = 0U;

#line 2206
        }
        if(layeredBsdfCompiled_0)
        {

#line 2207
            texCoat_0 = uint(kernelContext_56->materials_0[mi_3 + 36U]);

#line 2207
        }
        else
        {

#line 2207
            texCoat_0 = 0U;

#line 2207
        }

#line 2207
        uint texCoatRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2208
            texCoatRough_0 = uint(kernelContext_56->materials_0[mi_3 + 37U]);

#line 2208
        }
        else
        {

#line 2208
            texCoatRough_0 = 0U;

#line 2208
        }

#line 2208
        uint texSheenCol_0;
        if(layeredBsdfCompiled_0)
        {

#line 2209
            texSheenCol_0 = uint(kernelContext_56->materials_0[mi_3 + 38U]);

#line 2209
        }
        else
        {

#line 2209
            texSheenCol_0 = 0U;

#line 2209
        }

#line 2209
        uint texSheenRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2210
            texSheenRough_0 = uint(kernelContext_56->materials_0[mi_3 + 39U]);

#line 2210
        }
        else
        {

#line 2210
            texSheenRough_0 = 0U;

#line 2210
        }

#line 2210
        uint texTrans_0;
        if(transmissionCompiled_0)
        {

#line 2211
            texTrans_0 = uint(kernelContext_56->materials_0[mi_3 + 40U]);

#line 2211
        }
        else
        {

#line 2211
            texTrans_0 = 0U;

#line 2211
        }

#line 2211
        uint texSss_0;
        if(sssCompiled_0)
        {

#line 2212
            texSss_0 = uint(kernelContext_56->materials_0[mi_3 + 41U]);

#line 2212
        }
        else
        {

#line 2212
            texSss_0 = 0U;

#line 2212
        }

#line 2212
        uint texIrid_0;
        if(layeredBsdfCompiled_0)
        {

#line 2213
            texIrid_0 = uint(kernelContext_56->materials_0[mi_3 + 46U]);

#line 2213
        }
        else
        {

#line 2213
            texIrid_0 = 0U;

#line 2213
        }

#line 2213
        uint texIridThick_0;
        if(layeredBsdfCompiled_0)
        {

#line 2214
            texIridThick_0 = uint(kernelContext_56->materials_0[mi_3 + 47U]);

#line 2214
        }
        else
        {

#line 2214
            texIridThick_0 = 0U;

#line 2214
        }
        uint texOccl_0 = uint(kernelContext_56->materials_0[mi_3 + 48U]);
        float occlStrength_0 = kernelContext_56->materials_0[mi_3 + 49U];

        float2 _S526 = float2(1.0f) ;
        float3 _S527 = float3(1.0f) ;
        float3 _S528 = float3(1.0f, 0.5f, 1.0f);

#line 2220
        bool _S529;

#line 2231
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0 + texOccl_0) > 0U)
        {

#line 2231
            _S529 = true;

#line 2231
        }
        else
        {

#line 2231
            _S529 = aniso_0 > 9.9999997473787516e-05f;

#line 2231
        }

#line 2231
        bool _S530;

#line 2231
        bool _S531;

#line 2231
        bool _S532;

#line 2231
        bool _S533;

#line 2231
        bool _S534;

#line 2231
        bool _S535;

#line 2231
        bool _S536;

#line 2231
        bool _S537;

#line 2231
        bool _S538;

#line 2231
        bool useRwSss_0;

#line 2231
        bool _S539;

#line 2231
        bool hasUvTg_0;

#line 2231
        float texCoatMul_0;

#line 2231
        float texCoatRoughMul_0;

#line 2231
        float texSheenRoughMul_0;

#line 2231
        float texTransMul_0;

#line 2231
        float texSssMul_0;

#line 2231
        float texIridMul_0;

#line 2231
        float texIridThickVal_0;

#line 2231
        float occlFactor_0;

#line 2231
        float3 albedo_5;

#line 2231
        float3 texEmission_0;

#line 2231
        float3 anisoTexVal_0;

#line 2231
        float3 texSheenColMul_0;

#line 2231
        float3 n_18;

#line 2231
        float3 uvTg_0;

#line 2231
        float2 texRM_0;

#line 2231
        if(_S529)
        {
            uint _S540 = 8U * i0_2;

#line 2233
            float2 uv0_2 = float2(kernelContext_56->uvs_0[_S540], kernelContext_56->uvs_0[_S540 + 1U]);
            uint _S541 = 8U * i1_1;
            uint _S542 = 8U * i2_1;
            float2 _S543 = float2(kernelContext_56->uvs_0[_S541], kernelContext_56->uvs_0[_S541 + 1U]) - uv0_2;

#line 2236
            float2 _S544 = float2(kernelContext_56->uvs_0[_S542], kernelContext_56->uvs_0[_S542 + 1U]) - uv0_2;

#line 2236
            float2 uv_5 = uv0_2 + float2(b1_2)  * _S543 + float2(b2_2)  * _S544;


            float _S545 = _S543.x;

#line 2239
            float _S546 = _S544.y;

#line 2239
            float _S547 = _S545 * _S546;

#line 2239
            float _S548 = _S543.y;

#line 2239
            float _S549 = _S544.x;

#line 2239
            float uvPerWorld_0 = sqrt(abs(_S547 - _S548 * _S549) / max(length(_S484), 9.99999968265522539e-21f));
            float _S550 = st_2->pathLen_0;

#line 2240
            float _S551 = pf_0(27U, kernelContext_56);

#line 2240
            float footprint_1 = _S550 * _S551 / max(abs(dot(nOut_0, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_1 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_56->uvs_0[_S540 + 2U], kernelContext_56->uvs_0[_S540 + 3U]);

#line 2246
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_56->uvs_0[_S541 + 2U], kernelContext_56->uvs_0[_S541 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_56->uvs_0[_S542 + 2U], kernelContext_56->uvs_0[_S542 + 3U]) - u10_0);

#line 2244
                }
                else
                {

#line 2244
                    texRM_0 = uv_5;

#line 2244
                }

#line 2244
                float3 _S552 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_56);

#line 2244
                albedo_5 = albedo_3 * _S552;

#line 2241
            }
            else
            {

#line 2241
                albedo_5 = albedo_3;

#line 2241
            }

#line 2253
            if(texMR_0 > 0U)
            {

#line 2253
                float3 _S553 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2253
                texRM_0 = _S553.yz;

#line 2253
            }
            else
            {

#line 2253
                texRM_0 = _S526;

#line 2253
            }

            if(texEm_0 > 0U)
            {

#line 2255
                float3 _S554 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2255
                texEmission_0 = _S554;

#line 2255
            }
            else
            {

#line 2255
                texEmission_0 = _S527;

#line 2255
            }

            if(layeredBsdfCompiled_0)
            {

#line 2257
                _S530 = k_7 > 0U;

#line 2257
            }
            else
            {

#line 2257
                _S530 = false;

#line 2257
            }

#line 2257
            if(_S530)
            {

#line 2257
                float3 _S555 = sampleTexture_0(k_7 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2257
                anisoTexVal_0 = _S555;

#line 2257
            }
            else
            {

#line 2257
                anisoTexVal_0 = _S528;

#line 2257
            }

            if(layeredBsdfCompiled_0)
            {

#line 2259
                _S531 = texCoat_0 > 0U;

#line 2259
            }
            else
            {

#line 2259
                _S531 = false;

#line 2259
            }

#line 2259
            if(_S531)
            {

#line 2259
                float3 _S556 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2259
                texCoatMul_0 = _S556.x;

#line 2259
            }
            else
            {

#line 2259
                texCoatMul_0 = 1.0f;

#line 2259
            }

            if(layeredBsdfCompiled_0)
            {

#line 2261
                _S532 = texCoatRough_0 > 0U;

#line 2261
            }
            else
            {

#line 2261
                _S532 = false;

#line 2261
            }

#line 2261
            if(_S532)
            {

#line 2261
                float3 _S557 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2261
                texCoatRoughMul_0 = _S557.y;

#line 2261
            }
            else
            {

#line 2261
                texCoatRoughMul_0 = 1.0f;

#line 2261
            }

            if(layeredBsdfCompiled_0)
            {

#line 2263
                _S533 = texSheenCol_0 > 0U;

#line 2263
            }
            else
            {

#line 2263
                _S533 = false;

#line 2263
            }

#line 2263
            if(_S533)
            {

#line 2263
                float3 _S558 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2263
                texSheenColMul_0 = _S558;

#line 2263
            }
            else
            {

#line 2263
                texSheenColMul_0 = _S527;

#line 2263
            }

            if(layeredBsdfCompiled_0)
            {

#line 2265
                _S534 = texSheenRough_0 > 0U;

#line 2265
            }
            else
            {

#line 2265
                _S534 = false;

#line 2265
            }

#line 2265
            if(_S534)
            {

#line 2265
                float3 _S559 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2265
                texSheenRoughMul_0 = _S559.x;

#line 2265
            }
            else
            {

#line 2265
                texSheenRoughMul_0 = 1.0f;

#line 2265
            }

            if(transmissionCompiled_0)
            {

#line 2267
                _S535 = texTrans_0 > 0U;

#line 2267
            }
            else
            {

#line 2267
                _S535 = false;

#line 2267
            }

#line 2267
            if(_S535)
            {

#line 2267
                float3 _S560 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2267
                texTransMul_0 = _S560.x;

#line 2267
            }
            else
            {

#line 2267
                texTransMul_0 = 1.0f;

#line 2267
            }

            if(sssCompiled_0)
            {

#line 2269
                _S536 = texSss_0 > 0U;

#line 2269
            }
            else
            {

#line 2269
                _S536 = false;

#line 2269
            }

#line 2269
            if(_S536)
            {

#line 2269
                float3 _S561 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2269
                texSssMul_0 = _S561.x;

#line 2269
            }
            else
            {

#line 2269
                texSssMul_0 = 1.0f;

#line 2269
            }

            if(layeredBsdfCompiled_0)
            {

#line 2271
                _S537 = texIrid_0 > 0U;

#line 2271
            }
            else
            {

#line 2271
                _S537 = false;

#line 2271
            }

#line 2271
            if(_S537)
            {

#line 2271
                float3 _S562 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2271
                texIridMul_0 = _S562.x;

#line 2271
            }
            else
            {

#line 2271
                texIridMul_0 = 1.0f;

#line 2271
            }

            if(layeredBsdfCompiled_0)
            {

#line 2273
                _S538 = texIridThick_0 > 0U;

#line 2273
            }
            else
            {

#line 2273
                _S538 = false;

#line 2273
            }

#line 2273
            if(_S538)
            {

#line 2273
                float3 _S563 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2273
                texIridThickVal_0 = _S563.y;

#line 2273
            }
            else
            {

#line 2273
                texIridThickVal_0 = 1.0f;

#line 2273
            }

            if(texOccl_0 > 0U)
            {

#line 2275
                float3 _S564 = sampleTexture_0(texOccl_0 - 1U, uv_5, footprint_1, kernelContext_56);

#line 2275
                occlFactor_0 = mix(1.0f, _S564.x, occlStrength_0);

#line 2275
            }
            else
            {

#line 2275
                occlFactor_0 = 1.0f;

#line 2275
            }

            bool _S565 = texNm_1 > 0U;

#line 2277
            if(_S565)
            {

#line 2277
                useRwSss_0 = true;

#line 2277
            }
            else
            {

#line 2277
                if(layeredBsdfCompiled_0)
                {

#line 2277
                    useRwSss_0 = aniso_0 > 9.9999997473787516e-05f;

#line 2277
                }
                else
                {

#line 2277
                    useRwSss_0 = false;

#line 2277
                }

#line 2277
            }

#line 2277
            if(useRwSss_0)
            {

                float det_1 = _S547 - _S549 * _S548;

#line 2280
                float3 _S566 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S546)  - e2_1 * float3(_S548) ) / _S566;
                float3 dPdv_1 = (e2_1 * float3(_S545)  - e1_1 * float3(_S549) ) / _S566;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2284
                    _S539 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2284
                }
                else
                {

#line 2284
                    _S539 = false;

#line 2284
                }

#line 2284
                if(_S539)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S565)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2292
                            n_18 = - bt_2;

#line 2292
                        }
                        else
                        {

#line 2292
                            n_18 = bt_2;

#line 2292
                        }

#line 2292
                        float3 _S567 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_56);

                        float3 nt_1 = _S567 * float3(2.0f)  - float3(1.0f) ;
                        uint _S568 = mi_3 + 14U;

#line 2295
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_56->materials_0[_S568]))  * tg_3 + float3((nt_1.y * kernelContext_56->materials_0[_S568]))  * n_18 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 2296
                            uvTg_0 = ns_4;

#line 2296
                        }
                        else
                        {

#line 2296
                            uvTg_0 = - ns_4;

#line 2296
                        }

#line 2296
                        n_18 = uvTg_0;

#line 2289
                    }
                    else
                    {

#line 2289
                        n_18 = n_17;

#line 2289
                    }

#line 2289
                    hasUvTg_0 = true;

#line 2289
                    uvTg_0 = tg_3;

#line 2284
                }
                else
                {

#line 2284
                    n_18 = n_17;

#line 2284
                    hasUvTg_0 = false;

#line 2284
                    uvTg_0 = _S457;

#line 2284
                }

#line 2277
            }
            else
            {

#line 2277
                n_18 = n_17;

#line 2277
                hasUvTg_0 = false;

#line 2277
                uvTg_0 = _S457;

#line 2277
            }

#line 2231
        }
        else
        {

#line 2231
            n_18 = n_17;

#line 2231
            texEmission_0 = _S527;

#line 2231
            texRM_0 = _S526;

#line 2231
            texTransMul_0 = 1.0f;

#line 2231
            texSssMul_0 = 1.0f;

#line 2231
            hasUvTg_0 = false;

#line 2231
            uvTg_0 = _S457;

#line 2231
            anisoTexVal_0 = _S528;

#line 2231
            texCoatMul_0 = 1.0f;

#line 2231
            texCoatRoughMul_0 = 1.0f;

#line 2231
            texSheenColMul_0 = _S527;

#line 2231
            texSheenRoughMul_0 = 1.0f;

#line 2231
            texIridMul_0 = 1.0f;

#line 2231
            texIridThickVal_0 = 1.0f;

#line 2231
            occlFactor_0 = 1.0f;

#line 2231
            albedo_5 = albedo_3;

#line 2231
        }

#line 2303
        float woN_0 = dot(n_18, wo_2);

#line 2303
        float3 n_19;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2304
            n_19 = normalize(n_18 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2304
        }
        else
        {

#line 2304
            n_19 = n_18;

#line 2304
        }


        float3 _S569 = float3(kernelContext_56->materials_0[mi_3 + 3U], kernelContext_56->materials_0[mi_3 + 4U], kernelContext_56->materials_0[mi_3 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2309
            uint _S570 = emitMask_0(_S470, kernelContext_56);

#line 2309
            uint _S571 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_56);

#line 2309
            _S530 = (_S570 & _S571) == 0U;

#line 2309
        }
        else
        {

#line 2309
            _S530 = false;

#line 2309
        }

#line 2309
        float3 le_1;

#line 2309
        if(_S530)
        {

#line 2309
            le_1 = _S457;

#line 2309
        }
        else
        {

#line 2309
            le_1 = _S569;

#line 2309
        }

#line 2309
        float3 _S572 = float3(0.0f) ;

#line 2309
        float dispersion_1;

#line 2309
        uint objMat_4;

        if(any(le_1 > _S572))
        {

            uint eb_0 = kernelContext_56->instances_0[_S471] & 16777215U;

            bool _S573 = eb_0 != 0U;

#line 2316
            if(_S573)
            {
                uint triIdx_1 = eb_0 - 1U + _S473;
                uint e_2 = triIdx_1 * 16U;

                float _S574 = max(abs(_S485), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S574, kernelContext_56->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2325
                        if(st_2->restir_1)
                        {

#line 2325
                            _S531 = _S508;

#line 2325
                        }
                        else
                        {

#line 2325
                            _S531 = false;

#line 2325
                        }

#line 2325
                        _S531 = !_S531;

#line 2325
                    }
                    else
                    {

#line 2325
                        _S531 = false;

#line 2325
                    }

#line 2325
                    if(_S531)
                    {

#line 2325
                        _S532 = kernelContext_56->params_0[int(111)] > 0U;

#line 2325
                    }
                    else
                    {

#line 2325
                        _S532 = false;

#line 2325
                    }

#line 2325
                    if(_S532)
                    {
                        if(_S574 > 9.9999997473787516e-06f)
                        {

#line 2327
                            _S533 = spHit_0 > 0.0f;

#line 2327
                        }
                        else
                        {

#line 2327
                            _S533 = false;

#line 2327
                        }

#line 2327
                        if(_S533)
                        {

#line 2327
                            float _S575 = lightTreePdf_0(triIdx_1, org_2, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_56);


                            float pl_2 = st_2->prevPTree_0 * _S575 * _S486 * _S486 / (max(kernelContext_56->emitters_0[e_2 + 12U], 1.00000000317107685e-30f) * _S574);
                            float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_2 * pl_2;
                            if(den_1 > 0.0f)
                            {

#line 2332
                                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 2332
                            }
                            else
                            {

#line 2332
                                wB_0 = 1.0f;

#line 2332
                            }

#line 2327
                        }
                        else
                        {

#line 2327
                            wB_0 = 1.0f;

#line 2327
                        }

#line 2325
                    }
                    else
                    {

#line 2337
                        if(st_2->restir_1)
                        {

#line 2337
                            _S533 = _S508;

#line 2337
                        }
                        else
                        {

#line 2337
                            _S533 = false;

#line 2337
                        }

#line 2337
                        if(_S533)
                        {

#line 2337
                            wB_0 = 1.0f;

#line 2337
                        }
                        else
                        {

#line 2337
                            wB_0 = 1.0f - envPickP_0;

#line 2337
                        }

#line 2337
                        float pl_3 = wB_0 * kernelContext_56->emitters_0[e_2 + 13U] * _S486 * _S486 / (kernelContext_56->emitters_0[e_2 + 12U] * _S574);

#line 2337
                        wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3);

#line 2325
                    }

#line 2323
                }
                else
                {

#line 2323
                    wB_0 = 1.0f;

#line 2323
                }

#line 2313
                float _S576 = wB_0;

#line 2313
                wB_0 = spHit_0;

#line 2313
                dispersion_1 = _S576;


            }
            else
            {

#line 2316
                wB_0 = 1.0f;

#line 2316
                dispersion_1 = 1.0f;

#line 2316
            }

#line 2342
            float3 le_2 = le_1 * float3(wB_0) ;

            if(depth_6 >= 1U)
            {

#line 2344
                _S531 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 2344
            }
            else
            {

#line 2344
                _S531 = false;

#line 2344
            }

#line 2344
            if(_S531)
            {

#line 2344
                _S532 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2344
            }
            else
            {

#line 2344
                _S532 = false;

#line 2344
            }

#line 2344
            if(_S532)
            {
                uint writeHalf_2 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2346
                float _S577 = pf_0(115U, kernelContext_56);
                guideRecord_0(guideGrid_1, writeHalf_2, org_2, dir_4, _S577, lum_0(le_2));

#line 2344
            }

#line 2350
            float3 emitContrib_0 = thr_1 * le_2 * float3(dispersion_1) ;

#line 2350
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, emitContrib_0, kernelContext_56);

            if(alive_0)
            {
                if(_S573)
                {

#line 2354
                    objMat_4 = emitterLightGroup_0(kernelContext_56->emitters_0[(eb_0 - 1U + _S473) * 16U + 15U]);

#line 2354
                }
                else
                {

#line 2354
                    objMat_4 = 0U;

#line 2354
                }

#line 2354
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_56);

#line 2352
            }

#line 2357
            if(_S508)
            {

#line 2357
                _S533 = st_2->gi_0;

#line 2357
            }
            else
            {

#line 2357
                _S533 = false;

#line 2357
            }

#line 2357
            if(_S533)
            {


                uint _S578 = restirScratch_0(pixel_10) + 18U;

#line 2361
                objMat_4 = 0U;
                for(;;)
                {

#line 2362
                    if(objMat_4 < 3U)
                    {
                    }
                    else
                    {

#line 2362
                        break;
                    }

#line 2363
                    float device* _S579 = kernelContext_56->restir_0+(_S578 + objMat_4);

#line 2363
                    *_S579 = *_S579 + emitContrib_0[objMat_4];

#line 2362
                    objMat_4 = objMat_4 + 1U;

#line 2362
                }

#line 2357
            }

#line 2311
        }

#line 2366
        float metallic_4 = kernelContext_56->materials_0[mi_3 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_56->materials_0[mi_3 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2368
            wB_0 = clamp(kernelContext_56->materials_0[mi_3 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2368
        }
        else
        {

#line 2368
            wB_0 = 0.0f;

#line 2368
        }
        float ior_3 = kernelContext_56->materials_0[mi_3 + 9U];
        if(transmissionCompiled_0)
        {

#line 2370
            dispersion_1 = kernelContext_56->materials_0[mi_3 + 21U];

#line 2370
        }
        else
        {

#line 2370
            dispersion_1 = 0.0f;

#line 2370
        }
        if(transmissionCompiled_0)
        {

#line 2371
            _S531 = dispersion_1 > 0.0f;

#line 2371
        }
        else
        {

#line 2371
            _S531 = false;

#line 2371
        }

#line 2371
        if(_S531)
        {

#line 2371
            _S532 = wB_0 > 0.0f;

#line 2371
        }
        else
        {

#line 2371
            _S532 = false;

#line 2371
        }

#line 2371
        float ior_4;

#line 2371
        float lambda_2;

#line 2371
        float3 thr_2;

#line 2371
        if(_S532)
        {

#line 2377
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_56->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_3 = thr_1 * spectralWeight_0(lambda_3);

#line 2382
                ior_4 = lambda_3;

#line 2382
                thr_2 = thr_3;

#line 2377
            }
            else
            {

#line 2377
                ior_4 = lambda_1;

#line 2377
                thr_2 = thr_1;

#line 2377
            }

#line 1990
            float _S580 = ior_4;

#line 1990
            ior_4 = dispersiveIor_0(ior_3, dispersion_1, ior_4);

#line 1990
            lambda_2 = _S580;

#line 2371
        }
        else
        {

#line 2371
            ior_4 = ior_3;

#line 2371
            lambda_2 = lambda_1;

#line 2371
            thr_2 = thr_1;

#line 2371
        }

#line 2388
        if(_S508)
        {

#line 2388
            _S533 = st_2->gi_0;

#line 2388
        }
        else
        {

#line 2388
            _S533 = false;

#line 2388
        }

#line 2388
        if(_S533)
        {

#line 2388
            _S534 = wB_0 > 0.0f;

#line 2388
        }
        else
        {

#line 2388
            _S534 = false;

#line 2388
        }

#line 2388
        if(_S534)
        {

#line 2389
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2388
        }

        float _S581 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2390
        float eta_3;
        if(outside_1)
        {

#line 2391
            eta_3 = ior_4;

#line 2391
        }
        else
        {

#line 2391
            eta_3 = 1.0f / ior_4;

#line 2391
        }

#line 2391
        float sss_0;

        if(sssCompiled_0)
        {

#line 2393
            sss_0 = clamp(kernelContext_56->materials_0[mi_3 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2393
        }
        else
        {

#line 2393
            sss_0 = 0.0f;

#line 2393
        }

#line 2393
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 2394
            sssRad_1 = float3(kernelContext_56->materials_0[mi_3 + 25U], kernelContext_56->materials_0[mi_3 + 26U], kernelContext_56->materials_0[mi_3 + 27U]);

#line 2394
        }
        else
        {

#line 2394
            sssRad_1 = _S457;

#line 2394
        }
        float _S582 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));
        if(sssCompiled_0)
        {

#line 2396
            _S535 = outside_1;

#line 2396
        }
        else
        {

#line 2396
            _S535 = false;

#line 2396
        }

#line 2396
        if(_S535)
        {

#line 2396
            _S536 = sss_0 > 0.0010000000474974513f;

#line 2396
        }
        else
        {

#line 2396
            _S536 = false;

#line 2396
        }

#line 2396
        if(_S536)
        {

#line 2396
            _S537 = _S582 > 9.9999997473787516e-06f;

#line 2396
        }
        else
        {

#line 2396
            _S537 = false;

#line 2396
        }

#line 2396
        if(_S537)
        {

#line 2396
            _S538 = metallic_4 < 0.99900001287460327f;

#line 2396
        }
        else
        {

#line 2396
            _S538 = false;

#line 2396
        }

#line 2396
        if(_S538)
        {

#line 2396
            useRwSss_0 = wB_0 < 0.99900001287460327f;

#line 2396
        }
        else
        {

#line 2396
            useRwSss_0 = false;

#line 2396
        }

#line 2396
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2397
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2397
        }
        else
        {

#line 2397
            sssEff_0 = 0.0f;

#line 2397
        }

        thread float3 T_2;

#line 2399
        thread float3 B_2;


        if(layeredBsdfCompiled_0)
        {

#line 2402
            _S539 = aniso_0 > 9.9999997473787516e-05f;

#line 2402
        }
        else
        {

#line 2402
            _S539 = false;

#line 2402
        }

#line 2402
        float alphaX_1;

#line 2402
        float2 qLobe_0;

#line 2402
        if(_S539)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_19 * float3(dot(n_19, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S583 = normalize(tg_4);

#line 2409
                    T_2 = _S583;
                    B_2 = cross(n_19, _S583);

#line 2407
                }
                else
                {

#line 2414
                    basis_0(n_19, &T_2, &B_2);

#line 2407
                }

#line 2404
            }
            else
            {

#line 2419
                basis_0(n_19, &T_2, &B_2);

#line 2404
            }

#line 2421
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S584 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S585 = mapDir_1.x;

#line 2431
                    float _S586 = mapDir_1.y;

#line 2431
                    qLobe_0 = float2(cs_1 * _S585 - sn_0 * _S586, sn_0 * _S585 + cs_1 * _S586);

#line 2428
                }
                else
                {

#line 2428
                    qLobe_0 = _S584;

#line 2428
                }

#line 2428
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2424
            }
            else
            {

#line 2424
                qLobe_0 = _S584;

#line 2424
                alphaX_1 = aniso_0;

#line 2424
            }

#line 2435
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_19, tRot_0);

#line 2437
            alphaX_1 = max(mix(_S581, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2402
        }
        else
        {

#line 2443
            basis_0(n_19, &T_2, &B_2);

#line 2443
            alphaX_1 = _S581;

#line 2402
        }

#line 2445
        float _S587 = max(dot(wo_2, n_19), 9.9999997473787516e-05f);

#line 2445
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S587);
        float fSel_1 = fresnelDielectric_0(_S587, ior_4);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_4;
        (&surf_3)->alpha_5 = _S581;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S581;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_2 = ior_4;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S581 * _S581));

#line 2457
        bool _S588;
        if(kernelContext_56->params_0[int(29)] != 0U)
        {

#line 2458
            _S588 = wB_0 < 1.0f;

#line 2458
        }
        else
        {

#line 2458
            _S588 = false;

#line 2458
        }

#line 2458
        float _S589;
        if(_S588)
        {

#line 2459
            float _S590 = ggxAlbedo_0(_S587, alphaEff_0, kernelContext_56);

#line 2459
            _S589 = fSel_1 * _S590;

#line 2459
        }
        else
        {

#line 2459
            _S589 = fSel_1;

#line 2459
        }

#line 2458
        (&surf_3)->fSelEval_0 = _S589;

#line 2463
        (&surf_3)->tComp_0 = 1.0f;

#line 2463
        bool _S591;
        if(transmissionCompiled_0)
        {

#line 2464
            _S591 = kernelContext_56->params_0[int(29)] != 0U;

#line 2464
        }
        else
        {

#line 2464
            _S591 = false;

#line 2464
        }

#line 2464
        bool _S592;

#line 2464
        if(_S591)
        {

#line 2464
            _S592 = wB_0 > 0.0f;

#line 2464
        }
        else
        {

#line 2464
            _S592 = false;

#line 2464
        }

#line 2464
        bool _S593;

#line 2464
        if(_S592)
        {

#line 2464
            _S593 = rough_1 > 0.0f;

#line 2464
        }
        else
        {

#line 2464
            _S593 = false;

#line 2464
        }

#line 2464
        if(_S593)
        {

#line 2464
            float _S594 = dielectricAlbedo_0(_S587, rough_1, ior_4, outside_1, kernelContext_56);
            (&surf_3)->tComp_0 = 1.0f / max(_S594, 0.10000000149011612f);

#line 2464
        }

#line 2464
        bool _S595;

#line 2464
        bool _S596;

#line 2464
        bool _S597;

#line 2464
        float coatF_0;

#line 2464
        float aoIndirect_0;

#line 2464
        float metallic_5;

#line 2464
        float transmission_2;

#line 2464
        float fSel_2;

#line 2464
        float3 p_23;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2470
                coatF_0 = clamp(kernelContext_56->materials_0[mi_3 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2470
            }
            else
            {

#line 2470
                coatF_0 = 0.0f;

#line 2470
            }

#line 2470
            (&surf_3)->coat_0 = coatF_0;
            float coatR_0 = clamp(kernelContext_56->materials_0[mi_3 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S587, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_56->params_0[int(29)] != 0U)
            {

#line 2475
                _S595 = ((&surf_3)->coat_0) > 0.0f;

#line 2475
            }
            else
            {

#line 2475
                _S595 = false;

#line 2475
            }
            if(_S595)
            {

#line 2476
                float _S598 = ggxAlbedo_0(_S587, (&surf_3)->coatAlpha_0, kernelContext_56);

#line 2476
                aoIndirect_0 = (&surf_3)->coatP_0 * _S598;

#line 2476
            }
            else
            {

#line 2476
                aoIndirect_0 = (&surf_3)->coatP_0;

#line 2476
            }

#line 2475
            (&surf_3)->coatAtten_0 = aoIndirect_0;


            if(outside_1)
            {

#line 2478
                p_23 = float3(kernelContext_56->materials_0[mi_3 + 18U], kernelContext_56->materials_0[mi_3 + 19U], kernelContext_56->materials_0[mi_3 + 20U]) * texSheenColMul_0;

#line 2478
            }
            else
            {

#line 2478
                p_23 = _S457;

#line 2478
            }

#line 2478
            (&surf_3)->sheenColor_0 = p_23;
            float _S599 = max(p_23.x, max(p_23.y, p_23.z));
            float _S600 = max(kernelContext_56->materials_0[mi_3 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S600 * _S600;
            if(_S599 > 0.0f)
            {

#line 2482
                float _S601 = sheenAlbedo_0(_S587, _S600, kernelContext_56);

#line 2482
                metallic_5 = _S599 * _S601;

#line 2482
            }
            else
            {

#line 2482
                metallic_5 = 0.0f;

#line 2482
            }

#line 2482
            (&surf_3)->sheenP_0 = metallic_5;
            if(outside_1)
            {

#line 2483
                transmission_2 = clamp(kernelContext_56->materials_0[mi_3 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 2483
            }
            else
            {

#line 2483
                transmission_2 = 0.0f;

#line 2483
            }

#line 2483
            (&surf_3)->iridescence_0 = transmission_2;
            (&surf_3)->iridescenceIor_0 = max(kernelContext_56->materials_0[mi_3 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_56->materials_0[mi_3 + 44U], kernelContext_56->materials_0[mi_3 + 45U], texIridThickVal_0);
            if(transmission_2 > 0.0f)
            {

#line 2486
                _S596 = metallic_4 < 1.0f;

#line 2486
            }
            else
            {

#line 2486
                _S596 = false;

#line 2486
            }

#line 2486
            if(_S596)
            {

#line 2486
                _S597 = wB_0 < 1.0f;

#line 2486
            }
            else
            {

#line 2486
                _S597 = false;

#line 2486
            }

#line 2486
            if(_S597)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S587, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_5);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_56->params_0[int(29)] != 0U)
                {

#line 2492
                    float _S602 = ggxAlbedo_0(_S587, alphaEff_0, kernelContext_56);

#line 2492
                    fSel_2 = fSel_3 * _S602;

#line 2492
                }
                else
                {

#line 2492
                    fSel_2 = fSel_3;

#line 2492
                }

#line 2492
                (&surf_3)->fSelEval_0 = fSel_2;

#line 2492
                fSel_2 = fSel_3;

#line 2486
            }
            else
            {

#line 2486
                fSel_2 = fSel_1;

#line 2486
            }

#line 2486
            coatF_0 = coatF_1;

#line 2467
        }
        else
        {

#line 2497
            (&surf_3)->coat_0 = 0.0f;
            (&surf_3)->coatAlpha_0 = 1.0f;
            (&surf_3)->coatP_0 = 0.0f;
            (&surf_3)->coatAtten_0 = 0.0f;
            (&surf_3)->sheenColor_0 = _S457;
            (&surf_3)->sheenAlpha_0 = 1.0f;
            (&surf_3)->sheenP_0 = 0.0f;
            (&surf_3)->iridescence_0 = 0.0f;
            (&surf_3)->iridescenceIor_0 = 1.2999999523162842f;
            (&surf_3)->iridescenceThickness_0 = 0.0f;

#line 2506
            fSel_2 = fSel_1;

#line 2506
            coatF_0 = 0.039999999105930328f;

#line 2467
        }

#line 2511
        bool _S603 = depth_6 >= 1U;

#line 2511
        if(_S603)
        {

#line 2511
            aoIndirect_0 = occlFactor_0;

#line 2511
        }
        else
        {

#line 2511
            aoIndirect_0 = 1.0f;

#line 2511
        }

#line 2518
        if(sssCompiled_0)
        {

#line 2518
            _S595 = sssEff_0 > 0.0f;

#line 2518
        }
        else
        {

#line 2518
            _S595 = false;

#line 2518
        }

#line 2518
        float pSssBranch_0;

#line 2518
        float diffSurfaceShare_0;

#line 2518
        float neeSurfaceScale_0;

#line 2518
        float fSel_4;

#line 2518
        float3 n_20;

#line 2518
        float3 woL_8;

#line 2518
        float3 ng_2;

#line 2518
        float3 hit_2;

#line 2518
        float3 thr_4;

#line 2518
        float3 albedo_6;

#line 2518
        if(_S595)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_4) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S604 = Rng_next_0(&rng_6);

#line 2522
            if(_S604 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2524
                thread float3 ngExit_1;

#line 2524
                thread float3 nExit_1;

#line 2524
                thread float3 rwThr_1;

#line 2524
                bool _S605 = randomWalkSss_0(_S470, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_56);
                if(!_S605)
                {

#line 2525
                    lambda_1 = lambda_2;

#line 2525
                    alive_0 = false;

#line 2525
                    thr_1 = thr_2;
                    break;
                }


                float3 _S606 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S607 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2538
                (&surf_3)->albedo_2 = _S527;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S457;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2548
                metallic_5 = 0.0f;

#line 2548
                transmission_2 = 0.0f;

#line 2548
                p_23 = _S606;

#line 2548
                n_20 = nExit_1;

#line 2548
                woL_8 = _S607;

#line 2548
                pSssBranch_0 = 0.0f;

#line 2548
                diffSurfaceShare_0 = aoIndirect_0;

#line 2548
                neeSurfaceScale_0 = 1.0f;

#line 2548
                ng_2 = ngExit_1;

#line 2548
                hit_2 = pExit_1;

#line 2548
                fSel_4 = 0.0f;

#line 2548
                thr_4 = thr_5;

#line 2548
                albedo_6 = _S527;

#line 2522
            }
            else
            {

#line 2553
                float _S608 = 1.0f - sssEff_0;
                float _S609 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2554
                metallic_5 = metallic_4;

#line 2554
                transmission_2 = wB_0;

#line 2554
                p_23 = p_22;

#line 2554
                n_20 = n_19;

#line 2554
                woL_8 = woL_7;

#line 2554
                pSssBranch_0 = pSssBranch_1;

#line 2554
                diffSurfaceShare_0 = _S608;

#line 2554
                neeSurfaceScale_0 = _S609;

#line 2554
                ng_2 = envCol_0;

#line 2554
                hit_2 = hit_1;

#line 2554
                fSel_4 = fSel_2;

#line 2554
                thr_4 = thr_2;

#line 2554
                albedo_6 = albedo_5;

#line 2522
            }

#line 2518
        }
        else
        {

#line 2518
            metallic_5 = metallic_4;

#line 2518
            transmission_2 = wB_0;

#line 2518
            p_23 = p_22;

#line 2518
            n_20 = n_19;

#line 2518
            woL_8 = woL_7;

#line 2518
            pSssBranch_0 = 0.0f;

#line 2518
            diffSurfaceShare_0 = aoIndirect_0;

#line 2518
            neeSurfaceScale_0 = 1.0f;

#line 2518
            ng_2 = envCol_0;

#line 2518
            hit_2 = hit_1;

#line 2518
            fSel_4 = fSel_2;

#line 2518
            thr_4 = thr_2;

#line 2518
            albedo_6 = albedo_5;

#line 2518
        }

#line 2560
        if(nrcCompiled_0)
        {

#line 2560
            _S596 = kernelContext_56->params_0[int(44)] != 0U;

#line 2560
        }
        else
        {

#line 2560
            _S596 = false;

#line 2560
        }

#line 2560
        if(_S596)
        {

#line 2560
            _S597 = _S508;

#line 2560
        }
        else
        {

#line 2560
            _S597 = false;

#line 2560
        }

#line 2560
        bool _S610;

#line 2560
        if(_S597)
        {

#line 2560
            _S610 = cls_4 == 0U;

#line 2560
        }
        else
        {

#line 2560
            _S610 = false;

#line 2560
        }

#line 2560
        bool _S611;

#line 2560
        if(_S610)
        {

#line 2560
            _S611 = !st_2->gi_0;

#line 2560
        }
        else
        {

#line 2560
            _S611 = false;

#line 2560
        }

#line 2560
        bool _S612;

#line 2560
        if(_S611)
        {

#line 2560
            bool _S613 = nrcFallback_0(pixel_10, kernelContext_56);

#line 2560
            _S612 = !_S613;

#line 2560
        }
        else
        {

#line 2560
            _S612 = false;

#line 2560
        }

#line 2560
        bool _S614;
        if(_S612)
        {

#line 2561
            _S614 = metallic_5 == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S614 = false;

#line 2561
        }

#line 2561
        bool _S615;

#line 2561
        if(_S614)
        {

#line 2561
            _S615 = transmission_2 == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S615 = false;

#line 2561
        }

#line 2561
        bool _S616;

#line 2561
        if(_S615)
        {

#line 2561
            _S616 = ((&surf_3)->coat_0) == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S616 = false;

#line 2561
        }

#line 2561
        bool _S617;

#line 2561
        if(_S616)
        {

#line 2561
            _S617 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2561
        }
        else
        {

#line 2561
            _S617 = false;

#line 2561
        }

#line 2561
        bool nrcCut_0;

#line 2561
        if(_S617)
        {

#line 2561
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2561
        }
        else
        {

#line 2561
            nrcCut_0 = false;

#line 2561
        }

#line 2561
        bool _S618;

#line 2567
        if(restirCompiled_0)
        {

#line 2567
            _S618 = _S472;

#line 2567
        }
        else
        {

#line 2567
            _S618 = false;

#line 2567
        }

#line 2567
        bool _S619;

#line 2567
        if(_S618)
        {

#line 2567
            _S619 = kernelContext_56->params_0[int(36)] != 0U;

#line 2567
        }
        else
        {

#line 2567
            _S619 = false;

#line 2567
        }

#line 2567
        bool _S620;

#line 2567
        bool _S621;

#line 2567
        bool _S622;

#line 2567
        bool suits_0;

#line 2567
        bool _S623;

#line 2567
        bool reDI_0;

#line 2567
        bool _S624;

#line 2567
        bool hasGuideCell_0;

#line 2567
        float camDepth_0;

#line 2567
        if(_S619)
        {
            uint objMat_5 = packObjMat_0(_S470 + 1U, kernelContext_56->instances_0[_S522] + 1U);

#line 2569
            float _S625 = pf_0(11U, kernelContext_56);

#line 2569
            float _S626 = pf_0(15U, kernelContext_56);

#line 2569
            float _S627 = pf_0(19U, kernelContext_56);
            float3 camOrg_0 = float3(_S625, _S626, _S627);

#line 2570
            float _S628 = pf_0(10U, kernelContext_56);

#line 2570
            float _S629 = pf_0(14U, kernelContext_56);

#line 2570
            float _S630 = pf_0(18U, kernelContext_56);

            float _S631 = max(dot(p_23 - camOrg_0, - float3(_S628, _S629, _S630)), 0.0f);

#line 2572
            float _S632 = pf_0(3U, kernelContext_56);
            if(_S632 == 0.0f)
            {

#line 2573
                _S620 = transmission_2 == 0.0f;

#line 2573
            }
            else
            {

#line 2573
                _S620 = false;

#line 2573
            }

#line 2573
            if(_S620)
            {

#line 2573
                _S621 = sssEff_0 <= 0.0099999997764825821f;

#line 2573
            }
            else
            {

#line 2573
                _S621 = false;

#line 2573
            }

#line 2573
            if(_S621)
            {

#line 2573
                _S622 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 2573
            }
            else
            {

#line 2573
                _S622 = false;

#line 2573
            }
            if(_S622)
            {

#line 2574
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2574
                    suits_0 = true;

#line 2574
                }
                else
                {

#line 2574
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2574
                }

#line 2574
            }
            else
            {

#line 2574
                suits_0 = false;

#line 2574
            }
            if(suits_0)
            {

#line 2575
                _S623 = (kernelContext_56->params_0[int(36)] & 1U) != 0U;

#line 2575
            }
            else
            {

#line 2575
                _S623 = false;

#line 2575
            }

#line 2575
            if(_S623)
            {

#line 2575
                reDI_0 = emitterCount_1 > 0U;

#line 2575
            }
            else
            {

#line 2575
                reDI_0 = false;

#line 2575
            }

            if(suits_0)
            {

#line 2577
                _S624 = (kernelContext_56->params_0[int(36)] & 2U) != 0U;

#line 2577
            }
            else
            {

#line 2577
                _S624 = false;

#line 2577
            }

#line 2577
            if(_S624)
            {

#line 2577
                hasGuideCell_0 = !alive_0;

#line 2577
            }
            else
            {

#line 2577
                hasGuideCell_0 = false;

#line 2577
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = hasGuideCell_0;
            if(suits_0)
            {

#line 2580
                restirGbuffer_0(pixel_10, p_23, n_20, _S631, (&surf_3)->alpha_5, objMat_5, kernelContext_56);


                if(hasGuideCell_0)
                {

#line 2583
                    thread Surface_0 _S633 = surf_3;

#line 2583
                    restirGIPrepare_0(pixel_10, objMat_5, p_23, n_20, _S631, &_S633, T_2, B_2, woL_8, &rng_6, kernelContext_56);

#line 2583
                }

#line 2580
            }
            else
            {

#line 2580
                restirClear_0(pixel_10, kernelContext_56);

#line 2580
            }

#line 2580
            objMat_4 = objMat_5;

#line 2580
            camDepth_0 = _S631;

#line 2567
        }
        else
        {

#line 2567
            reDI_0 = false;

#line 2567
            objMat_4 = 0U;

#line 2567
            camDepth_0 = 0.0f;

#line 2567
        }

#line 2590
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_56->params_0[int(43)] * 1759714724U);

#line 2590
        uint _S634 = recvMask_0(_S470, kernelContext_56);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_56->params_0[int(114)] & 1U) != 0U)
        {

#line 2597
            if(sssCompiled_0)
            {

#line 2597
                _S620 = pSssBranch_0 > 0.0f;

#line 2597
            }
            else
            {

#line 2597
                _S620 = false;

#line 2597
            }

#line 2597
            _S620 = !_S620;

#line 2597
        }
        else
        {

#line 2597
            _S620 = false;

#line 2597
        }
        if(_S620)
        {

#line 2598
            _S621 = metallic_5 < 0.80000001192092896f;

#line 2598
        }
        else
        {

#line 2598
            _S621 = false;

#line 2598
        }
        if(_S621)
        {

#line 2599
            _S622 = transmission_2 < 0.5f;

#line 2599
        }
        else
        {

#line 2599
            _S622 = false;

#line 2599
        }
        if(_S622)
        {

#line 2600
            suits_0 = rough_1 > 0.25f;

#line 2600
        }
        else
        {

#line 2600
            suits_0 = false;

#line 2600
        }
        if(suits_0)
        {

#line 2601
            _S623 = ((&surf_3)->coat_0) == 0.0f;

#line 2601
        }
        else
        {

#line 2601
            _S623 = false;

#line 2601
        }
        if(_S623)
        {

#line 2602
            _S624 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2602
        }
        else
        {

#line 2602
            _S624 = false;

#line 2602
        }

#line 2596
        if(_S624)
        {

#line 2604
            uint readHalf_1 = (kernelContext_56->params_0[int(114)] >> 1U) & 1U;

#line 2604
            float _S635 = pf_0(115U, kernelContext_56);
            bool _S636 = guideLookup_0(guideGrid_1, readHalf_1, p_23, _S635, &gCellBase_0, &gTotalW_0);

#line 2605
            hasGuideCell_0 = _S636;

#line 2596
        }
        else
        {

#line 2596
            hasGuideCell_0 = false;

#line 2596
        }

#line 2596
        bool _S637;

#line 2608
        if(!alive_0)
        {

#line 2608
            _S637 = !reDI_0;

#line 2608
        }
        else
        {

#line 2608
            _S637 = false;

#line 2608
        }

#line 2608
        bool _S638;

#line 2608
        bool guidedUsed_0;

#line 2608
        bool refracted_0;

#line 2608
        bool _S639;

#line 2608
        bool ok_0;

#line 2608
        bool ok_1;

#line 2608
        bool refracted_1;

#line 2608
        bool haveShadow_0;

#line 2608
        float qFinal_0;

#line 2608
        float us_0;

#line 2608
        float g1_0;

#line 2608
        float pTree_0;

#line 2608
        float pEnvCat_0;

#line 2608
        uint lobeCls_0;

#line 2608
        uint lobeCls_1;

#line 2608
        uint cls_5;

#line 2608
        float3 wiL_7;

#line 2608
        float3 w_11;

#line 2608
        float3 wiL_8;

#line 2608
        float3 w_12;

#line 2608
        float3 sDir_0;

#line 2608
        if(_S637)
        {


            uint treeNodes_1 = kernelContext_56->params_0[int(111)];
            uint distantCount_0 = kernelContext_56->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_20);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 2616
                _S638 = transmission_2 > 0.0f;

#line 2616
            }
            else
            {

#line 2616
                _S638 = false;

#line 2616
            }

#line 2616
            if(_S638)
            {

#line 2616
                guidedUsed_0 = metallic_5 < 1.0f;

#line 2616
            }
            else
            {

#line 2616
                guidedUsed_0 = false;

#line 2616
            }

#line 2616
            if(guidedUsed_0)
            {

#line 2616
                refracted_0 = _S581 >= 0.0020000000949949026f;

#line 2616
            }
            else
            {

#line 2616
                refracted_0 = false;

#line 2616
            }
            uint treeBase_3 = 2U * emitterCount_1;

            if(treeNodes_1 > 0U)
            {

#line 2619
                float _S640 = lightTreeImportance_0(treeBase_3, 0U, p_23, nTree_0, refracted_0, kernelContext_56);

#line 2619
                qFinal_0 = _S640;

#line 2619
            }
            else
            {

#line 2619
                qFinal_0 = 0.0f;

#line 2619
            }

            if(distantCount_0 > 0U)
            {

#line 2621
                lobeCls_0 = 0U;

#line 2621
                us_0 = 0.0f;

                for(;;)
                {

#line 2623
                    if(lobeCls_0 < _S462)
                    {
                    }
                    else
                    {

#line 2623
                        break;
                    }
                    uint o_11 = lobeCls_0 * 20U;
                    if(kernelContext_56->lights_0[o_11] != 1U)
                    {

#line 2626
                        _S639 = true;

#line 2626
                    }
                    else
                    {

#line 2626
                        _S639 = (kernelContext_56->lights_0[o_11 + 14U] & _S634) == 0U;

#line 2626
                    }

#line 2626
                    if(_S639)
                    {

#line 2627
                        lobeCls_0 = lobeCls_0 + 1U;

#line 2623
                        continue;
                    }



                    float3 col_0 = float3((as_type<float>((kernelContext_56->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_11 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_11 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_11 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_11 + 7U])))));
                    if(refracted_0)
                    {

#line 2630
                        g1_0 = max(abs(dot(n_20, dWi_0)), 0.10000000149011612f);

#line 2630
                    }
                    else
                    {

#line 2630
                        g1_0 = max(dot(n_20, dWi_0), 0.0f);

#line 2630
                    }

#line 2630
                    us_0 = us_0 + lum_0(col_0) * g1_0;

#line 2623
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2623
                }

#line 2621
            }
            else
            {

#line 2621
                us_0 = 0.0f;

#line 2621
            }

#line 2634
            if(hasEnv_0)
            {

#line 2634
                float _S641 = pf_0(112U, kernelContext_56);

#line 2634
                g1_0 = max(_S641, 9.9999997473787516e-05f);

#line 2634
            }
            else
            {

#line 2634
                g1_0 = 0.0f;

#line 2634
            }

            float wSum_0 = qFinal_0 + us_0 + g1_0;



            bool _S642 = wSum_0 > 0.0f;

#line 2640
            float pDistant_0;

#line 2640
            if(_S642)
            {
                float pTree_1 = qFinal_0 / wSum_0;
                float pDistant_1 = us_0 / wSum_0;
                float pEnvCat_1 = g1_0 / wSum_0;

                bool _S643 = qFinal_0 > 0.0f;

#line 2646
                if(_S643)
                {

#line 2646
                    lobeCls_0 = 1U;

#line 2646
                }
                else
                {

#line 2646
                    lobeCls_0 = 0U;

#line 2646
                }

#line 2646
                bool _S644 = us_0 > 0.0f;

#line 2646
                if(_S644)
                {

#line 2646
                    lobeCls_1 = 1U;

#line 2646
                }
                else
                {

#line 2646
                    lobeCls_1 = 0U;

#line 2646
                }

#line 2646
                uint _S645 = lobeCls_0 + lobeCls_1;

#line 2646
                bool _S646 = g1_0 > 0.0f;

#line 2646
                if(_S646)
                {

#line 2646
                    cls_5 = 1U;

#line 2646
                }
                else
                {

#line 2646
                    cls_5 = 0U;

#line 2646
                }

#line 2646
                uint nActive_0 = _S645 + cls_5;
                if(nActive_0 > 1U)
                {

                    float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                    if(_S643)
                    {

#line 2651
                        pTree_0 = 0.15000000596046448f + freeMass_0 * pTree_1;

#line 2651
                    }
                    else
                    {

#line 2651
                        pTree_0 = 0.0f;

#line 2651
                    }
                    if(_S644)
                    {

#line 2652
                        pEnvCat_0 = 0.15000000596046448f + freeMass_0 * pDistant_1;

#line 2652
                    }
                    else
                    {

#line 2652
                        pEnvCat_0 = 0.0f;

#line 2652
                    }
                    if(_S646)
                    {

#line 2653
                        pDistant_0 = 0.15000000596046448f + freeMass_0 * pEnvCat_1;

#line 2653
                    }
                    else
                    {

#line 2653
                        pDistant_0 = 0.0f;

#line 2653
                    }

#line 2652
                    float _S647 = pEnvCat_0;

#line 2652
                    pEnvCat_0 = pDistant_0;

#line 2652
                    pDistant_0 = _S647;

#line 2647
                }
                else
                {

#line 2647
                    pTree_0 = pTree_1;

#line 2647
                    pEnvCat_0 = pEnvCat_1;

#line 2647
                    pDistant_0 = pDistant_1;

#line 2647
                }

#line 2640
            }
            else
            {

#line 2640
                pTree_0 = 0.0f;

#line 2640
                pEnvCat_0 = 0.0f;

#line 2640
                pDistant_0 = 0.0f;

#line 2640
            }

#line 2656
            st_2->prevN_0 = packedN_0;
            st_2->prevPTree_0 = pTree_0;
            st_2->prevPEnv_0 = pEnvCat_0;
            st_2->prevTransmissive_0 = refracted_0;

            if(_S642)
            {
                float chooseCat_0 = Rng_next_0(&rng_6);

#line 2663
                float dist_5;

#line 2663
                float wl_0;

#line 2663
                float sTMax_0;

#line 2663
                uint sCls_0;

#line 2671
                if(chooseCat_0 < pTree_0)
                {
                    float ue_1 = Rng_next_0(&rng_6);
                    thread uint taggedId_1 = 0U;
                    thread float leafPdf_0 = 0.0f;

#line 2675
                    bool _S648 = lightTreeSample_0(treeBase_3, p_23, nTree_0, refracted_0, ue_1, &taggedId_1, &leafPdf_0, kernelContext_56);
                    if(_S648)
                    {

#line 2676
                        _S639 = leafPdf_0 > 0.0f;

#line 2676
                    }
                    else
                    {

#line 2676
                        _S639 = false;

#line 2676
                    }

#line 2676
                    if(_S639)
                    {
                        float selPdf_0 = pTree_0 * leafPdf_0;
                        if((taggedId_1 & 2147483648U) != 0U)
                        {


                            uint o_12 = (taggedId_1 & 2147483647U) * 20U;
                            if((kernelContext_56->lights_0[o_12 + 14U] & _S634) != 0U)
                            {
                                float3 col_1 = float3((as_type<float>((kernelContext_56->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_12 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_56->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 7U]))));
                                float lRadius_0 = (as_type<float>((kernelContext_56->lights_0[o_12 + 16U])));
                                float3 toL_1 = vec_0 - p_23;
                                float _S649 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_6 = sqrt(_S649);
                                float3 wi_7 = toL_1 / float3(dist_6) ;
                                if(lRadius_0 > 9.9999997473787516e-06f)
                                {

#line 2693
                                    ok_0 = dist_6 > lRadius_0;

#line 2693
                                }
                                else
                                {

#line 2693
                                    ok_0 = false;

#line 2693
                                }

#line 2693
                                if(ok_0)
                                {
                                    float _S650 = Rng_next_0(&rng_6);

#line 2695
                                    float r_11 = lRadius_0 * sqrt(_S650);
                                    float _S651 = Rng_next_0(&rng_6);

#line 2696
                                    float phi_7 = 6.2831854820251465f * _S651;
                                    thread float3 lt_0;

#line 2697
                                    thread float3 lb_0;
                                    basis_0(wi_7, &lt_0, &lb_0);

                                    float3 toS_0 = vec_0 + (lt_0 * float3(cos(phi_7))  + lb_0 * float3(sin(phi_7)) ) * float3(r_11)  - p_23;

                                    float dist_7 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2702
                                    wiL_7 = toS_0 / float3(dist_7) ;

#line 2702
                                    dist_5 = dist_7;

#line 2693
                                }
                                else
                                {

#line 2693
                                    wiL_7 = wi_7;

#line 2693
                                    dist_5 = dist_6;

#line 2693
                                }

#line 2705
                                float3 li_0 = col_1 / float3((_S649 * selPdf_0)) ;
                                uint _S652 = o_12 + 15U;

#line 2706
                                if(kernelContext_56->lights_0[_S652] != 0U)
                                {

#line 2706
                                    float _S653 = iesFactor_0(kernelContext_56->lights_0[_S652] - 1U, - wiL_7, kernelContext_56);

#line 2706
                                    w_11 = li_0 * float3(_S653) ;

#line 2706
                                }
                                else
                                {

#line 2706
                                    w_11 = li_0;

#line 2706
                                }

                                if(kernelContext_56->lights_0[o_12] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_56->lights_0[o_12 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_12 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_56->lights_0[o_12 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_12 + 12U]))));

#line 2711
                                    wiL_8 = w_11 * float3((att_0 * att_0)) ;

#line 2708
                                }
                                else
                                {

#line 2708
                                    wiL_8 = w_11;

#line 2708
                                }

#line 2714
                                float c_13 = dot(n_20, wiL_7);

#line 2714
                                float3 sContrib_0;
                                if(c_13 > 0.0f)
                                {
                                    float3 _S654 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2717
                                    thread Surface_0 _S655 = surf_3;

#line 2717
                                    Lobes_0 _S656 = evalLobes_0(&_S655, woL_8, _S654, kernelContext_56);

#line 2717
                                    thread Lobes_0 l_4 = _S656;
                                    float3 _S657 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2718
                                    (&l_4)->diffuse_0 = _S657;
                                    float3 contrib_1 = thr_4 * (_S657 + (&l_4)->specular_1) * wiL_8 * float3(neeSurfaceScale_0) ;
                                    bool _S658 = any(contrib_1 > _S572);

#line 2720
                                    if(_S658)
                                    {



                                        float _S659 = dist_5 - 0.0010000000474974513f;

#line 2725
                                        sDir_0 = wiL_7;

#line 2725
                                        sTMax_0 = _S659;

#line 2725
                                        w_12 = contrib_1;

#line 2720
                                    }
                                    else
                                    {

#line 2720
                                        sDir_0 = _S457;

#line 2720
                                        sTMax_0 = 0.0f;

#line 2720
                                        w_12 = _S457;

#line 2720
                                    }

#line 2668
                                    float3 _S660 = w_12;

#line 2668
                                    ok_1 = _S658;

#line 2668
                                    w_12 = p_23;

#line 2668
                                    sContrib_0 = _S660;

#line 2668
                                    sCls_0 = cls_4;

#line 2715
                                }
                                else
                                {

#line 2729
                                    if(refracted_0)
                                    {

#line 2729
                                        ok_1 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2729
                                    }
                                    else
                                    {

#line 2729
                                        ok_1 = false;

#line 2729
                                    }

#line 2729
                                    if(ok_1)
                                    {
                                        float3 _S661 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2731
                                        thread Surface_0 _S662 = surf_3;

#line 2731
                                        float3 _S663 = evalTransmissive_0(&_S662, woL_8, _S661);
                                        float3 ct_0 = thr_4 * _S663 * wiL_8 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S572))
                                        {

                                            float3 _S664 = offsetRayT_0(hit_2, - ng_2, _S486);

                                            float _S665 = dist_5 - 0.0010000000474974513f;

                                            if(_S472)
                                            {

#line 2740
                                                lobeCls_0 = 2U;

#line 2740
                                            }
                                            else
                                            {

#line 2740
                                                lobeCls_0 = cls_4;

#line 2740
                                            }

#line 2740
                                            haveShadow_0 = true;

#line 2740
                                            w_12 = _S664;

#line 2740
                                            sDir_0 = wiL_7;

#line 2740
                                            sTMax_0 = _S665;

#line 2740
                                            sContrib_0 = ct_0;

#line 2740
                                            sCls_0 = lobeCls_0;

#line 2733
                                        }
                                        else
                                        {

#line 2733
                                            haveShadow_0 = false;

#line 2733
                                            w_12 = p_23;

#line 2733
                                            sDir_0 = _S457;

#line 2733
                                            sTMax_0 = 0.0f;

#line 2733
                                            sContrib_0 = _S457;

#line 2733
                                            sCls_0 = cls_4;

#line 2733
                                        }

#line 2729
                                    }
                                    else
                                    {

#line 2729
                                        haveShadow_0 = false;

#line 2729
                                        w_12 = p_23;

#line 2729
                                        sDir_0 = _S457;

#line 2729
                                        sTMax_0 = 0.0f;

#line 2729
                                        sContrib_0 = _S457;

#line 2729
                                        sCls_0 = cls_4;

#line 2729
                                    }

#line 2729
                                    ok_1 = haveShadow_0;

#line 2715
                                }

#line 2715
                                w_11 = w_12;

#line 2715
                                wiL_8 = sDir_0;

#line 2715
                                w_12 = sContrib_0;

#line 2684
                            }
                            else
                            {

#line 2684
                                ok_1 = false;

#line 2684
                                w_11 = p_23;

#line 2684
                                wiL_8 = _S457;

#line 2684
                                sTMax_0 = 0.0f;

#line 2684
                                w_12 = _S457;

#line 2684
                                sCls_0 = cls_4;

#line 2684
                            }

#line 2679
                        }
                        else
                        {

#line 2748
                            uint e_3 = taggedId_1 * 16U;

                            if(depth_6 < 2U)
                            {

#line 2750
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2750
                            }
                            else
                            {

#line 2751
                                float _S666 = Rng_next_0(&rng_6);

#line 2751
                                float _S667 = Rng_next_0(&rng_6);

#line 2751
                                qLobe_0 = float2(_S666, _S667);

#line 2750
                            }

                            float su_1 = sqrt(qLobe_0.x);
                            float3 a_9 = float3(kernelContext_56->emitters_0[e_3], kernelContext_56->emitters_0[e_3 + 1U], kernelContext_56->emitters_0[e_3 + 2U]);
                            float3 b_4 = float3(kernelContext_56->emitters_0[e_3 + 3U], kernelContext_56->emitters_0[e_3 + 4U], kernelContext_56->emitters_0[e_3 + 5U]);
                            float3 cVert_0 = float3(kernelContext_56->emitters_0[e_3 + 6U], kernelContext_56->emitters_0[e_3 + 7U], kernelContext_56->emitters_0[e_3 + 8U]);
                            float _S668 = qLobe_0.y;

                            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_4 * float3((su_1 * (1.0f - _S668)))  + cVert_0 * float3((su_1 * _S668))  - p_23;
                            float d2_1 = dot(toL_2, toL_2);
                            float dist_8 = sqrt(max(d2_1, 9.999999960041972e-13f));
                            float3 wi_8 = toL_2 / float3(dist_8) ;
                            float cosi_5 = dot(n_20, wi_8);
                            float cosl_1 = abs(dot(normalize(cross(b_4 - a_9, cVert_0 - a_9)), - wi_8));
                            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_56->emitters_0[e_3 + 15U]);
                            if(cosi_5 > 0.0f)
                            {

#line 2765
                                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2765
                            }
                            else
                            {

#line 2765
                                ok_0 = false;

#line 2765
                            }

#line 2765
                            if(ok_0)
                            {

#line 2765
                                ok_1 = sp_1 > 0.0f;

#line 2765
                            }
                            else
                            {

#line 2765
                                ok_1 = false;

#line 2765
                            }

#line 2765
                            if(ok_1)
                            {

#line 2765
                                refracted_1 = ((as_type<uint>((kernelContext_56->emitters_0[e_3 + 14U]))) & _S634) != 0U;

#line 2765
                            }
                            else
                            {

#line 2765
                                refracted_1 = false;

#line 2765
                            }

#line 2765
                            if(refracted_1)
                            {
                                float pl_4 = selPdf_0 * d2_1 / (max(kernelContext_56->emitters_0[e_3 + 12U], 1.00000000317107685e-30f) * cosl_1);
                                float3 wiL_9 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2768
                                thread Surface_0 _S669 = surf_3;

#line 2768
                                float _S670 = reflectivePdf_0(&_S669, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 2772
                                    float _S671 = 0.5f * _S670;

#line 2772
                                    float _S672 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_8);

#line 2772
                                    dist_5 = _S671 + 0.5f * _S672;

#line 2771
                                }
                                else
                                {

#line 2771
                                    dist_5 = _S670;

#line 2771
                                }


                                if(nrcCut_0)
                                {

#line 2774
                                    wl_0 = 1.0f;

#line 2774
                                }
                                else
                                {

#line 2774
                                    float _S673 = pl_4 * pl_4;

#line 2774
                                    wl_0 = _S673 / max(_S673 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2774
                                }
                                float3 leE_0 = float3(kernelContext_56->emitters_0[e_3 + 9U], kernelContext_56->emitters_0[e_3 + 10U], kernelContext_56->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2775
                                thread Surface_0 _S674 = surf_3;

#line 2775
                                Lobes_0 _S675 = evalLobes_0(&_S674, woL_8, wiL_9, kernelContext_56);
                                thread Lobes_0 l_5 = _S675;
                                float3 _S676 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2777
                                (&l_5)->diffuse_0 = _S676;
                                float3 contrib_2 = thr_4 * (_S676 + (&l_5)->specular_1) * leE_0 * float3((wl_0 * neeSurfaceScale_0 / max(pl_4, 1.00000000317107685e-30f))) ;
                                bool _S677 = any(contrib_2 > _S572);

#line 2779
                                if(_S677)
                                {



                                    float _S678 = dist_8 * 0.99900001287460327f;

#line 2784
                                    wiL_8 = wi_8;

#line 2784
                                    sTMax_0 = _S678;

#line 2784
                                    w_12 = contrib_2;

#line 2779
                                }
                                else
                                {

#line 2779
                                    wiL_8 = _S457;

#line 2779
                                    sTMax_0 = 0.0f;

#line 2779
                                    w_12 = _S457;

#line 2779
                                }

#line 2779
                                haveShadow_0 = _S677;

#line 2765
                            }
                            else
                            {

#line 2765
                                haveShadow_0 = false;

#line 2765
                                wiL_8 = _S457;

#line 2765
                                sTMax_0 = 0.0f;

#line 2765
                                w_12 = _S457;

#line 2765
                            }

#line 2765
                            ok_1 = haveShadow_0;

#line 2765
                            w_11 = p_23;

#line 2765
                            sCls_0 = cls_4;

#line 2679
                        }

#line 2676
                    }
                    else
                    {

#line 2676
                        ok_1 = false;

#line 2676
                        w_11 = p_23;

#line 2676
                        wiL_8 = _S457;

#line 2676
                        sTMax_0 = 0.0f;

#line 2676
                        w_12 = _S457;

#line 2676
                        sCls_0 = cls_4;

#line 2676
                    }

#line 2671
                }
                else
                {

#line 2671
                    float chosenW_0;

#line 2791
                    if(chooseCat_0 < (pTree_0 + pDistant_0))
                    {

                        float _S679 = Rng_next_0(&rng_6);

#line 2794
                        float _S680 = _S679 * us_0;

#line 2794
                        dist_5 = 0.0f;

#line 2794
                        lobeCls_0 = 0U;

#line 2794
                        lobeCls_1 = 0U;

#line 2794
                        wl_0 = 0.0f;



                        for(;;)
                        {

#line 2798
                            if(lobeCls_1 < _S462)
                            {
                            }
                            else
                            {

#line 2798
                                chosenW_0 = dist_5;

#line 2798
                                cls_5 = lobeCls_0;

#line 2798
                                break;
                            }
                            uint o_13 = lobeCls_1 * 20U;
                            if(kernelContext_56->lights_0[o_13] != 1U)
                            {

#line 2801
                                _S639 = true;

#line 2801
                            }
                            else
                            {

#line 2801
                                _S639 = (kernelContext_56->lights_0[o_13 + 14U] & _S634) == 0U;

#line 2801
                            }

#line 2801
                            if(_S639)
                            {

#line 2802
                                lobeCls_1 = lobeCls_1 + 1U;

#line 2798
                                continue;
                            }



                            float3 col_2 = float3((as_type<float>((kernelContext_56->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_13 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_13 + 7U])))));
                            if(refracted_0)
                            {

#line 2805
                                chosenW_0 = max(abs(dot(n_20, dWi_1)), 0.10000000149011612f);

#line 2805
                            }
                            else
                            {

#line 2805
                                chosenW_0 = max(dot(n_20, dWi_1), 0.0f);

#line 2805
                            }
                            float w_13 = lum_0(col_2) * chosenW_0;
                            if(w_13 <= 0.0f)
                            {

#line 2808
                                lobeCls_1 = lobeCls_1 + 1U;

#line 2798
                                continue;
                            }

#line 2809
                            float accW_0 = wl_0 + w_13;


                            if(_S680 <= accW_0)
                            {

#line 2812
                                chosenW_0 = w_13;

#line 2812
                                cls_5 = lobeCls_1;
                                break;
                            }

#line 2813
                            dist_5 = w_13;

#line 2813
                            lobeCls_0 = lobeCls_1;

#line 2813
                            wl_0 = accW_0;

#line 2798
                            lobeCls_1 = lobeCls_1 + 1U;

#line 2798
                        }

#line 2815
                        if(chosenW_0 > 0.0f)
                        {
                            uint o_14 = cls_5 * 20U;
                            float selPdf_1 = pDistant_0 * (chosenW_0 / us_0);
                            float3 col_3 = float3((as_type<float>((kernelContext_56->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_14 + 4U])))) ;
                            float3 wi_9 = - normalize(float3((as_type<float>((kernelContext_56->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_14 + 7U])))));
                            float lRadius_1 = (as_type<float>((kernelContext_56->lights_0[o_14 + 16U])));
                            if(lRadius_1 > 9.9999997473787516e-06f)
                            {
                                float cosMax_0 = cos(min(lRadius_1, 1.5697963237762451f));
                                float _S681 = Rng_next_0(&rng_6);

#line 2825
                                float cosT_3 = mix(cosMax_0, 1.0f, _S681);
                                float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                                float _S682 = Rng_next_0(&rng_6);

#line 2827
                                float phi_8 = 6.2831854820251465f * _S682;
                                thread float3 lt_1;

#line 2828
                                thread float3 lb_1;
                                basis_0(wi_9, &lt_1, &lb_1);

#line 2829
                                wiL_7 = normalize(lt_1 * float3((cos(phi_8) * sinT_1))  + lb_1 * float3((sin(phi_8) * sinT_1))  + wi_9 * float3(cosT_3) );

#line 2822
                            }
                            else
                            {

#line 2822
                                wiL_7 = wi_9;

#line 2822
                            }

#line 2832
                            float3 li_1 = col_3 / float3(selPdf_1) ;
                            float c_14 = dot(n_20, wiL_7);
                            if(c_14 > 0.0f)
                            {
                                float3 _S683 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2836
                                thread Surface_0 _S684 = surf_3;

#line 2836
                                Lobes_0 _S685 = evalLobes_0(&_S684, woL_8, _S683, kernelContext_56);

#line 2836
                                thread Lobes_0 l_6 = _S685;
                                float3 _S686 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2837
                                (&l_6)->diffuse_0 = _S686;
                                float3 contrib_3 = thr_4 * (_S686 + (&l_6)->specular_1) * li_1 * float3(neeSurfaceScale_0) ;
                                bool _S687 = any(contrib_3 > _S572);

#line 2839
                                if(_S687)
                                {

#line 2839
                                    wiL_8 = wiL_7;

#line 2839
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 2839
                                    w_11 = contrib_3;

#line 2839
                                }
                                else
                                {

#line 2839
                                    wiL_8 = _S457;

#line 2839
                                    sTMax_0 = 0.0f;

#line 2839
                                    w_11 = _S457;

#line 2839
                                }

#line 2668
                                float3 _S688 = w_11;

#line 2668
                                ok_1 = _S687;

#line 2668
                                w_11 = p_23;

#line 2668
                                w_12 = _S688;

#line 2668
                                sCls_0 = cls_4;

#line 2834
                            }
                            else
                            {

#line 2848
                                if(refracted_0)
                                {

#line 2848
                                    _S639 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2848
                                }
                                else
                                {

#line 2848
                                    _S639 = false;

#line 2848
                                }

#line 2848
                                if(_S639)
                                {
                                    float3 _S689 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2850
                                    thread Surface_0 _S690 = surf_3;

#line 2850
                                    float3 _S691 = evalTransmissive_0(&_S690, woL_8, _S689);
                                    float3 ct_1 = thr_4 * _S691 * li_1 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S572))
                                    {

                                        float3 _S692 = offsetRayT_0(hit_2, - ng_2, _S486);



                                        if(_S472)
                                        {

#line 2859
                                            sCls_0 = 2U;

#line 2859
                                        }
                                        else
                                        {

#line 2859
                                            sCls_0 = cls_4;

#line 2859
                                        }

#line 2859
                                        ok_1 = true;

#line 2859
                                        w_11 = _S692;

#line 2859
                                        wiL_8 = wiL_7;

#line 2859
                                        sTMax_0 = 1.00000001504746622e+30f;

#line 2859
                                        w_12 = ct_1;

#line 2852
                                    }
                                    else
                                    {

#line 2852
                                        ok_1 = false;

#line 2852
                                        w_11 = p_23;

#line 2852
                                        wiL_8 = _S457;

#line 2852
                                        sTMax_0 = 0.0f;

#line 2852
                                        w_12 = _S457;

#line 2852
                                        sCls_0 = cls_4;

#line 2852
                                    }

#line 2848
                                }
                                else
                                {

#line 2848
                                    ok_1 = false;

#line 2848
                                    w_11 = p_23;

#line 2848
                                    wiL_8 = _S457;

#line 2848
                                    sTMax_0 = 0.0f;

#line 2848
                                    w_12 = _S457;

#line 2848
                                    sCls_0 = cls_4;

#line 2848
                                }

#line 2834
                            }

#line 2815
                        }
                        else
                        {

#line 2815
                            ok_1 = false;

#line 2815
                            w_11 = p_23;

#line 2815
                            wiL_8 = _S457;

#line 2815
                            sTMax_0 = 0.0f;

#line 2815
                            w_12 = _S457;

#line 2815
                            sCls_0 = cls_4;

#line 2815
                        }

#line 2791
                    }
                    else
                    {

#line 2864
                        if(hasEnv_0)
                        {

#line 2864
                            _S639 = pEnvCat_0 > 0.0f;

#line 2864
                        }
                        else
                        {

#line 2864
                            _S639 = false;

#line 2864
                        }

#line 2864
                        if(_S639)
                        {

                            if(depth_6 < 2U)
                            {

#line 2867
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2867
                            }
                            else
                            {

#line 2868
                                float _S693 = Rng_next_0(&rng_6);

#line 2868
                                float _S694 = Rng_next_0(&rng_6);

#line 2868
                                qLobe_0 = float2(_S693, _S694);

#line 2867
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_0;
                            thread float3 leE_1;

#line 2872
                            float3 _S695 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_0, &leE_1, kernelContext_56);

                            float cosi_6 = dot(n_20, _S695);
                            if(pdfE_0 > 0.0f)
                            {

#line 2875
                                ok_0 = cosi_6 > 0.0f;

#line 2875
                            }
                            else
                            {

#line 2875
                                ok_0 = false;

#line 2875
                            }

#line 2875
                            if(ok_0)
                            {
                                float pl_5 = pEnvCat_0 * pdfE_0;
                                float3 wiL_10 = float3(dot(_S695, T_2), dot(_S695, B_2), cosi_6);

#line 2878
                                thread Surface_0 _S696 = surf_3;

#line 2878
                                float _S697 = reflectivePdf_0(&_S696, woL_8, wiL_10);


                                if(hasGuideCell_0)
                                {

#line 2882
                                    float _S698 = 0.5f * _S697;

#line 2882
                                    float _S699 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S695);

#line 2882
                                    dist_5 = _S698 + 0.5f * _S699;

#line 2881
                                }
                                else
                                {

#line 2881
                                    dist_5 = _S697;

#line 2881
                                }


                                if(nrcCut_0)
                                {

#line 2884
                                    wl_0 = 1.0f;

#line 2884
                                }
                                else
                                {

#line 2884
                                    float _S700 = pl_5 * pl_5;

#line 2884
                                    wl_0 = _S700 / max(_S700 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2884
                                }

#line 2884
                                thread Surface_0 _S701 = surf_3;

#line 2884
                                Lobes_0 _S702 = evalLobes_0(&_S701, woL_8, wiL_10, kernelContext_56);
                                thread Lobes_0 l_7 = _S702;
                                if(_S472)
                                {

#line 2886
                                    chosenW_0 = occlFactor_0;

#line 2886
                                }
                                else
                                {

#line 2886
                                    chosenW_0 = 1.0f;

#line 2886
                                }

#line 2886
                                float3 _S703 = (&l_7)->diffuse_0 * float3((diffSurfaceShare_0 * chosenW_0)) ;

#line 2886
                                (&l_7)->diffuse_0 = _S703;
                                float3 contrib_4 = thr_4 * (_S703 + (&l_7)->specular_1) * leE_1 * float3((wl_0 * neeSurfaceScale_0 / max(pl_5, 1.00000000317107685e-30f))) ;
                                bool _S704 = any(contrib_4 > _S572);

#line 2888
                                if(_S704)
                                {

#line 2888
                                    wiL_7 = _S695;

#line 2888
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 2888
                                    w_11 = contrib_4;

#line 2888
                                }
                                else
                                {

#line 2888
                                    wiL_7 = _S457;

#line 2888
                                    sTMax_0 = 0.0f;

#line 2888
                                    w_11 = _S457;

#line 2888
                                }

#line 2888
                                ok_1 = _S704;

#line 2875
                            }
                            else
                            {

#line 2875
                                ok_1 = false;

#line 2875
                                wiL_7 = _S457;

#line 2875
                                sTMax_0 = 0.0f;

#line 2875
                                w_11 = _S457;

#line 2875
                            }

#line 2864
                        }
                        else
                        {

#line 2864
                            ok_1 = false;

#line 2864
                            wiL_7 = _S457;

#line 2864
                            sTMax_0 = 0.0f;

#line 2864
                            w_11 = _S457;

#line 2864
                        }

#line 2668
                        float3 _S705 = w_11;

#line 2668
                        w_11 = p_23;

#line 2668
                        wiL_8 = wiL_7;

#line 2668
                        w_12 = _S705;

#line 2668
                        sCls_0 = cls_4;

#line 2791
                    }

#line 2671
                }

#line 2899
                if(!deferredShadowCompiled_0)
                {

#line 2899
                    _S639 = _S472;

#line 2899
                }
                else
                {

#line 2899
                    _S639 = false;

#line 2899
                }

#line 2899
                if(_S639)
                {

#line 2899
                    ok_0 = (instFlags_0 & 64U) != 0U;

#line 2899
                }
                else
                {

#line 2899
                    ok_0 = false;

#line 2899
                }

#line 2899
                if(ok_0)
                {

#line 2905
                    if(kernelContext_56->params_0[int(42)] != 0U)
                    {

#line 2905
                        wiL_7 = _S457;

#line 2905
                    }
                    else
                    {

#line 2906
                        if(hasEnv_0)
                        {

#line 2906
                            float3 _S706 = envRadianceBilinear_0(dir_4, kernelContext_56);

#line 2906
                            thr_1 = _S706;

#line 2906
                        }
                        else
                        {

#line 2906
                            thr_1 = _S457;

#line 2906
                        }

#line 2906
                        wiL_7 = _S461 + thr_1;

#line 2905
                    }


                    if(ok_1)
                    {

#line 2908
                        float3 _S707 = shadowTransmittance_0(w_11, wiL_8, sTMax_0, kernelContext_56);


                        float unlitL_0 = lum_0(w_12);
                        if(unlitL_0 > 9.99999997475242708e-07f)
                        {

#line 2912
                            envPickP_0 = saturate(lum_0(w_12 * _S707) / unlitL_0);

#line 2912
                        }
                        else
                        {

#line 2912
                            envPickP_0 = 1.0f;

#line 2912
                        }

#line 2908
                    }
                    else
                    {

#line 2908
                        envPickP_0 = 1.0f;

#line 2908
                    }

#line 2908
                    Parts_add_0(&st_2->parts_0, 0U, 0U, wiL_7 * float3(envPickP_0) , kernelContext_56);

#line 2908
                    lambda_1 = lambda_2;

#line 2908
                    alive_0 = false;

#line 2908
                    thr_1 = thr_4;

#line 2917
                    break;
                }
                if(ok_1)
                {
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_1 = w_11;
                        shadowOut_0->tmax_2 = sTMax_0;
                        shadowOut_0->dir_3 = wiL_8;

#line 2926
                        float3 _S708 = clampIndirect_0(depth_6, w_12, kernelContext_56);
                        shadowOut_0->contrib_0 = _S708;

#line 2921
                    }
                    else
                    {

#line 2921
                        float3 _S709 = shadowTransmittance_0(w_11, wiL_8, sTMax_0, kernelContext_56);

#line 2932
                        if(any(_S709 > _S572))
                        {
                            float3 litContrib_0 = w_12 * _S709;

#line 2934
                            Parts_add_0(&st_2->parts_0, depth_6, sCls_0, litContrib_0, kernelContext_56);


                            if(_S603)
                            {

#line 2937
                                refracted_1 = (kernelContext_56->params_0[int(114)] & 4U) != 0U;

#line 2937
                            }
                            else
                            {

#line 2937
                                refracted_1 = false;

#line 2937
                            }

#line 2937
                            if(refracted_1)
                            {

#line 2937
                                haveShadow_0 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2937
                            }
                            else
                            {

#line 2937
                                haveShadow_0 = false;

#line 2937
                            }

#line 2937
                            if(haveShadow_0)
                            {
                                uint writeHalf_3 = ((kernelContext_56->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S710 = max(lum_0(thr_4), 9.9999997473787516e-05f);

#line 2940
                                float _S711 = pf_0(115U, kernelContext_56);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_2, dir_4, _S711, lum_0(litContrib_0) / _S710);

#line 2937
                            }

#line 2932
                        }

#line 2921
                    }

#line 2919
                }

#line 2661
            }

#line 2608
        }
        else
        {

#line 2608
            lobeCls_0 = 0U;

#line 2952
            for(;;)
            {

#line 2952
                if(lobeCls_0 < _S462)
                {
                }
                else
                {

#line 2952
                    break;
                }
                uint o_15 = lobeCls_0 * 20U;
                float3 col_4 = float3((as_type<float>((kernelContext_56->lights_0[o_15 + 1U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 2U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 3U])))) * float3((as_type<float>((kernelContext_56->lights_0[o_15 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_56->lights_0[o_15 + 5U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 6U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 7U]))));
                bool virt_0 = kernelContext_56->lights_0[o_15] == 3U;
                if(virt_0)
                {

#line 2958
                    if(alive_0)
                    {

#line 2958
                        _S638 = _S472;

#line 2958
                    }
                    else
                    {

#line 2958
                        _S638 = false;

#line 2958
                    }

#line 2958
                    _S638 = !_S638;

#line 2958
                }
                else
                {

#line 2958
                    _S638 = false;

#line 2958
                }

#line 2958
                if(_S638)
                {

#line 2959
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2952
                    continue;
                }

#line 2960
                if((kernelContext_56->lights_0[o_15 + 14U] & _S634) == 0U)
                {

#line 2961
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2952
                    continue;
                }

#line 2962
                float lRadius_2 = (as_type<float>((kernelContext_56->lights_0[o_15 + 16U])));



                if(kernelContext_56->lights_0[o_15] == 1U)
                {

#line 2966
                    guidedUsed_0 = true;

#line 2966
                }
                else
                {

#line 2966
                    guidedUsed_0 = virt_0;

#line 2966
                }

#line 2966
                if(guidedUsed_0)
                {
                    float3 wi_10 = - normalize(vec_1);
                    if(kernelContext_56->lights_0[o_15] == 1U)
                    {

#line 2969
                        refracted_0 = lRadius_2 > 9.9999997473787516e-06f;

#line 2969
                    }
                    else
                    {

#line 2969
                        refracted_0 = false;

#line 2969
                    }

#line 2969
                    if(refracted_0)
                    {
                        float cosMax_1 = cos(min(lRadius_2, 1.5697963237762451f));
                        float u1_6 = Rng_next_0(&rng_6);
                        float u2_6 = Rng_next_0(&rng_6);
                        float cosT_4 = mix(cosMax_1, 1.0f, u1_6);
                        float sinT_2 = sqrt(max(1.0f - cosT_4 * cosT_4, 0.0f));
                        float phi_9 = 6.2831854820251465f * u2_6;
                        thread float3 lt_2;

#line 2977
                        thread float3 lb_2;
                        basis_0(wi_10, &lt_2, &lb_2);

#line 2978
                        wiL_7 = normalize(lt_2 * float3((cos(phi_9) * sinT_2))  + lb_2 * float3((sin(phi_9) * sinT_2))  + wi_10 * float3(cosT_4) );

#line 2969
                    }
                    else
                    {

#line 2969
                        wiL_7 = wi_10;

#line 2969
                    }

#line 2969
                    qFinal_0 = 1.00000001504746622e+30f;

#line 2969
                    w_11 = col_4;

#line 2966
                }
                else
                {

#line 2986
                    float3 toL_3 = vec_1 - p_23;
                    float _S712 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_9 = sqrt(_S712);
                    float3 wi_11 = toL_3 / float3(dist_9) ;
                    if(lRadius_2 > 9.9999997473787516e-06f)
                    {

#line 2990
                        refracted_0 = dist_9 > lRadius_2;

#line 2990
                    }
                    else
                    {

#line 2990
                        refracted_0 = false;

#line 2990
                    }

#line 2990
                    if(refracted_0)
                    {
                        float _S713 = Rng_next_0(&rng_6);

#line 2992
                        float r_12 = lRadius_2 * sqrt(_S713);
                        float _S714 = Rng_next_0(&rng_6);

#line 2993
                        float phi_10 = 6.2831854820251465f * _S714;
                        thread float3 lt_3;

#line 2994
                        thread float3 lb_3;
                        basis_0(wi_11, &lt_3, &lb_3);

                        float3 toS_1 = vec_1 + (lt_3 * float3(cos(phi_10))  + lb_3 * float3(sin(phi_10)) ) * float3(r_12)  - p_23;

                        float dist_10 = sqrt(max(dot(toS_1, toS_1), 9.99999993922529029e-09f));

#line 2999
                        wiL_7 = toS_1 / float3(dist_10) ;

#line 2999
                        qFinal_0 = dist_10;

#line 2990
                    }
                    else
                    {

#line 2990
                        wiL_7 = wi_11;

#line 2990
                        qFinal_0 = dist_9;

#line 2990
                    }

#line 3002
                    float3 li_2 = col_4 / float3(_S712) ;
                    uint _S715 = o_15 + 15U;

#line 3003
                    if(kernelContext_56->lights_0[_S715] != 0U)
                    {

#line 3003
                        float _S716 = iesFactor_0(kernelContext_56->lights_0[_S715] - 1U, - wiL_7, kernelContext_56);

#line 3003
                        w_11 = li_2 * float3(_S716) ;

#line 3003
                    }
                    else
                    {

#line 3003
                        w_11 = li_2;

#line 3003
                    }

                    if(kernelContext_56->lights_0[o_15] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_56->lights_0[o_15 + 8U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 9U]))), (as_type<float>((kernelContext_56->lights_0[o_15 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_56->lights_0[o_15 + 11U]))) + (as_type<float>((kernelContext_56->lights_0[o_15 + 12U]))));

#line 3008
                        wiL_8 = w_11 * float3((att_1 * att_1)) ;

#line 3005
                    }
                    else
                    {

#line 3005
                        wiL_8 = w_11;

#line 3005
                    }

#line 3005
                    w_11 = wiL_8;

#line 2966
                }

#line 3012
                float c_15 = dot(n_20, wiL_7);
                if(c_15 > 0.0f)
                {

#line 3013
                    bool _S717 = occluded_0(p_23, wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_56);


                    if(alive_0)
                    {

#line 3016
                        haveShadow_0 = _S472;

#line 3016
                    }
                    else
                    {

#line 3016
                        haveShadow_0 = false;

#line 3016
                    }
                    bool _S718 = !_S717;

#line 3017
                    if(_S718)
                    {

#line 3017
                        refracted_0 = true;

#line 3017
                    }
                    else
                    {

#line 3017
                        refracted_0 = haveShadow_0;

#line 3017
                    }

#line 3017
                    if(refracted_0)
                    {
                        float3 _S719 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 3019
                        thread Surface_0 _S720 = surf_3;

#line 3019
                        Lobes_0 _S721 = evalLobes_0(&_S720, woL_8, _S719, kernelContext_56);

#line 3019
                        thread Lobes_0 l_8 = _S721;
                        float3 _S722 = (&l_8)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3020
                        (&l_8)->diffuse_0 = _S722;
                        float3 cd_1 = thr_4 * _S722 * w_11 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_4 * (&l_8)->specular_1 * w_11 * float3(neeSurfaceScale_0) ;
                        if(_S718)
                        {

#line 3023
                            _S639 = !virt_0;

#line 3023
                        }
                        else
                        {

#line 3023
                            _S639 = false;

#line 3023
                        }

#line 3023
                        if(_S639)
                        {

#line 3023
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_56);

#line 3023
                        }

                        if(haveShadow_0)
                        {
                            if(virt_0)
                            {

#line 3027
                                us_0 = 0.0f;

#line 3027
                            }
                            else
                            {

#line 3027
                                us_0 = lum_0(cd_1 + cs_2);

#line 3027
                            }
                            st_2->visTotal_0 = st_2->visTotal_0 + us_0;
                            if(_S717)
                            {

#line 3029
                                g1_0 = 0.0f;

#line 3029
                            }
                            else
                            {

#line 3029
                                g1_0 = us_0;

#line 3029
                            }

#line 3029
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            uint _S723 = kernelContext_56->lights_0[o_15 + 13U];

#line 3030
                            float3 _S724 = float3(c_15) ;

#line 3030
                            float3 _S725 = cd_1 / _S724;

#line 3030
                            float3 _S726 = cs_2 / _S724;

#line 3030
                            if(_S717)
                            {

#line 3030
                                pTree_0 = 0.0f;

#line 3030
                            }
                            else
                            {

#line 3030
                                pTree_0 = 1.0f;

#line 3030
                            }

#line 3030
                            if(_S717)
                            {

#line 3030
                                pEnvCat_0 = 0.0f;

#line 3030
                            }
                            else
                            {

#line 3030
                                pEnvCat_0 = c_15;

#line 3030
                            }

#line 3030
                            addSlot_0(pixel_10, _S723, _S725, _S726, wiL_7, pTree_0, pEnvCat_0, kernelContext_56);
                            if(_S718)
                            {

#line 3031
                                ok_0 = !virt_0;

#line 3031
                            }
                            else
                            {

#line 3031
                                ok_0 = false;

#line 3031
                            }

#line 3031
                            if(ok_0)
                            {

#line 3031
                                addLightGroup_0(pixel_10, kernelContext_56->lights_0[o_15 + 17U], cd_1 + cs_2, kernelContext_56);

#line 3031
                            }

#line 3025
                        }

#line 3017
                    }

#line 3013
                }
                else
                {

#line 3036
                    if(transmissionCompiled_0)
                    {

#line 3036
                        refracted_0 = !virt_0;

#line 3036
                    }
                    else
                    {

#line 3036
                        refracted_0 = false;

#line 3036
                    }

#line 3036
                    if(refracted_0)
                    {

#line 3036
                        _S639 = transmission_2 > 0.0f;

#line 3036
                    }
                    else
                    {

#line 3036
                        _S639 = false;

#line 3036
                    }

#line 3036
                    if(_S639)
                    {

#line 3036
                        ok_0 = metallic_5 < 1.0f;

#line 3036
                    }
                    else
                    {

#line 3036
                        ok_0 = false;

#line 3036
                    }

#line 3036
                    if(ok_0)
                    {

#line 3036
                        ok_1 = _S581 >= 0.0020000000949949026f;

#line 3036
                    }
                    else
                    {

#line 3036
                        ok_1 = false;

#line 3036
                    }

#line 3036
                    if(ok_1)
                    {

#line 3036
                        refracted_1 = (dot(ng_2, wiL_7)) < 0.0f;

#line 3036
                    }
                    else
                    {

#line 3036
                        refracted_1 = false;

#line 3036
                    }

#line 3036
                    if(refracted_1)
                    {

#line 3036
                        bool _S727 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S486), wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_56);


                        if(!_S727)
                        {
                            float3 _S728 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 3041
                            thread Surface_0 _S729 = surf_3;

#line 3041
                            float3 _S730 = evalTransmissive_0(&_S729, woL_8, _S728);
                            float3 ct_2 = thr_4 * _S730 * w_11 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S572))
                            {

#line 3044
                                if(_S472)
                                {

#line 3044
                                    lobeCls_1 = 2U;

#line 3044
                                }
                                else
                                {

#line 3044
                                    lobeCls_1 = cls_4;

#line 3044
                                }

#line 3044
                                Parts_add_0(&st_2->parts_0, depth_6, lobeCls_1, ct_2, kernelContext_56);

#line 3043
                            }

#line 3039
                        }

#line 3036
                    }

#line 3013
                }

#line 2952
                lobeCls_0 = lobeCls_0 + 1U;

#line 2952
            }

#line 3049
            if(restirCompiled_0)
            {

#line 3049
                _S638 = reDI_0;

#line 3049
            }
            else
            {

#line 3049
                _S638 = false;

#line 3049
            }

#line 3049
            if(_S638)
            {

#line 3049
                thread Surface_0 _S731 = surf_3;

#line 3049
                RestirPick_0 _S732 = restirDI_0(pixel_10, _S634, objMat_4, p_23, n_20, camDepth_0, &_S731, T_2, B_2, woL_8, &rng_6, kernelContext_56);


                if(_S732.valid_0)
                {


                    uint _S733 = _S732.e_1 - 1U;

#line 3054
                    thread float3 wi_12;

#line 3054
                    thread float3 g_4;
                    thread float dist_11;

#line 3055
                    thread float cosi_7;

#line 3055
                    thread float plsa_5;

#line 3055
                    bool _S734 = restirLight_0(_S733, _S634, _S732.x_9, p_23, n_20, &wi_12, &dist_11, &cosi_7, &g_4, &plsa_5, kernelContext_56);


                    bool _S735 = !_S732.occ_0;

#line 3058
                    if(_S735)
                    {

#line 3058
                        guidedUsed_0 = true;

#line 3058
                    }
                    else
                    {

#line 3058
                        guidedUsed_0 = alive_0;

#line 3058
                    }

#line 3058
                    if(guidedUsed_0)
                    {
                        float3 wiL_11 = float3(dot(wi_12, T_2), dot(wi_12, B_2), cosi_7);

#line 3060
                        thread Surface_0 _S736 = surf_3;

#line 3060
                        float _S737 = restirMis_0(&_S736, woL_8, wiL_11, plsa_5);

#line 3060
                        thread Surface_0 _S738 = surf_3;

#line 3060
                        Lobes_0 _S739 = evalLobes_0(&_S738, woL_8, wiL_11, kernelContext_56);

#line 3060
                        float3 _S740 = float3((_S737 * _S732.W_0)) ;


                        float3 cd_2 = thr_4 * _S739.diffuse_0 * g_4 * _S740;
                        float3 cs_3 = thr_4 * _S739.specular_1 * g_4 * _S740;
                        if(_S735)
                        {
                            float3 _S741 = cd_2 + cs_3;

#line 3067
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, _S741, cd_2, cs_3, kernelContext_56);
                            if(alive_0)
                            {

#line 3068
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_56->emitters_0[_S733 * 16U + 15U]), _S741, kernelContext_56);

#line 3068
                            }

#line 3065
                        }

#line 3071
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S732.occ_0)
                            {

#line 3075
                                qFinal_0 = 0.0f;

#line 3075
                            }
                            else
                            {

#line 3075
                                qFinal_0 = vv_0;

#line 3075
                            }

#line 3075
                            st_2->visLit_0 = st_2->visLit_0 + qFinal_0;
                            float3 _S742 = cd_2 / float3(cosi_7) ;

#line 3076
                            float3 _S743 = cs_3 / float3(cosi_7) ;

#line 3076
                            float3 _S744 = wi_12;

#line 3076
                            if(_S732.occ_0)
                            {

#line 3076
                                us_0 = 0.0f;

#line 3076
                            }
                            else
                            {

#line 3076
                                us_0 = 1.0f;

#line 3076
                            }

#line 3076
                            if(_S732.occ_0)
                            {

#line 3076
                                g1_0 = 0.0f;

#line 3076
                            }
                            else
                            {

#line 3076
                                g1_0 = cosi_7;

#line 3076
                            }

#line 3076
                            addSlot_0(pixel_10, 3U, _S742, _S743, _S744, us_0, g1_0, kernelContext_56);

#line 3071
                        }

#line 3058
                    }

#line 3052
                }

#line 3049
            }

#line 3082
            float chooseLight_0 = Rng_next_0(&rng_6);
            if(reDI_0)
            {

#line 3083
                if(hasEnv_0)
                {

#line 3083
                    qFinal_0 = 1.0f;

#line 3083
                }
                else
                {

#line 3083
                    qFinal_0 = 0.0f;

#line 3083
                }

#line 3083
            }
            else
            {

#line 3083
                qFinal_0 = envPickP_0;

#line 3083
            }
            if(hasEnv_0)
            {

#line 3084
                guidedUsed_0 = chooseLight_0 < qFinal_0;

#line 3084
            }
            else
            {

#line 3084
                guidedUsed_0 = false;

#line 3084
            }
            if(emitterCount_1 > 0U)
            {

#line 3085
                refracted_0 = !guidedUsed_0;

#line 3085
            }
            else
            {

#line 3085
                refracted_0 = false;

#line 3085
            }

#line 3085
            if(refracted_0)
            {

#line 3085
                _S639 = !reDI_0;

#line 3085
            }
            else
            {

#line 3085
                _S639 = false;

#line 3085
            }

#line 3085
            if(_S639)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_6 < 2U)
                {

#line 3089
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 3089
                }
                else
                {

#line 3090
                    float _S745 = Rng_next_0(&rng_6);

#line 3090
                    float _S746 = Rng_next_0(&rng_6);

#line 3090
                    qLobe_0 = float2(_S745, _S746);

#line 3089
                }


                float ub_1 = qLobe_0.y;

                uint e_4 = sampleAlias_0(kernelContext_56->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_10 = float3(kernelContext_56->emitters_0[e_4], kernelContext_56->emitters_0[e_4 + 1U], kernelContext_56->emitters_0[e_4 + 2U]);
                float3 b_5 = float3(kernelContext_56->emitters_0[e_4 + 3U], kernelContext_56->emitters_0[e_4 + 4U], kernelContext_56->emitters_0[e_4 + 5U]);
                float3 cVert_1 = float3(kernelContext_56->emitters_0[e_4 + 6U], kernelContext_56->emitters_0[e_4 + 7U], kernelContext_56->emitters_0[e_4 + 8U]);
                float su_2 = sqrt(qLobe_0.x);


                float3 toL_4 = a_10 * float3((1.0f - su_2))  + b_5 * float3((su_2 * (1.0f - ub_1)))  + cVert_1 * float3((su_2 * ub_1))  - p_23;
                float d2_2 = dot(toL_4, toL_4);
                float dist_12 = sqrt(d2_2);
                float3 wi_13 = toL_4 / float3(dist_12) ;
                float cosi_8 = dot(n_20, wi_13);
                float cosl_2 = dot(normalize(cross(b_5 - a_10, cVert_1 - a_10)), - wi_13);
                uint _S747 = e_4 + 15U;

#line 3107
                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_56->emitters_0[_S747]);
                if(cosi_8 > 0.0f)
                {

#line 3108
                    ok_0 = cosl_2 > 9.9999997473787516e-06f;

#line 3108
                }
                else
                {

#line 3108
                    ok_0 = false;

#line 3108
                }

#line 3108
                if(ok_0)
                {

#line 3108
                    ok_1 = sp_2 > 0.0f;

#line 3108
                }
                else
                {

#line 3108
                    ok_1 = false;

#line 3108
                }

#line 3108
                if(ok_1)
                {

#line 3108
                    refracted_1 = ((as_type<uint>((kernelContext_56->emitters_0[e_4 + 14U]))) & _S634) != 0U;

#line 3108
                }
                else
                {

#line 3108
                    refracted_1 = false;

#line 3108
                }

#line 3108
                if(refracted_1)
                {

#line 3108
                    bool _S748 = occluded_0(p_23, wi_13, dist_12 * 0.99900001287460327f, kernelContext_56);


                    if(alive_0)
                    {

#line 3111
                        haveShadow_0 = _S472;

#line 3111
                    }
                    else
                    {

#line 3111
                        haveShadow_0 = false;

#line 3111
                    }
                    bool _S749 = !_S748;

#line 3112
                    bool _S750;

#line 3112
                    if(_S749)
                    {

#line 3112
                        _S750 = true;

#line 3112
                    }
                    else
                    {

#line 3112
                        _S750 = haveShadow_0;

#line 3112
                    }

#line 3112
                    if(_S750)
                    {
                        float pl_6 = (1.0f - envPickP_0) * kernelContext_56->emitters_0[e_4 + 13U] * d2_2 / (kernelContext_56->emitters_0[e_4 + 12U] * cosl_2);
                        float3 wiL_12 = float3(dot(wi_13, T_2), dot(wi_13, B_2), cosi_8);

#line 3115
                        thread Surface_0 _S751 = surf_3;

#line 3115
                        float _S752 = reflectivePdf_0(&_S751, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3117
                            us_0 = 1.0f;

#line 3117
                        }
                        else
                        {

#line 3117
                            float _S753 = pl_6 * pl_6;

#line 3117
                            us_0 = _S753 / (_S753 + _S752 * _S752);

#line 3117
                        }
                        float3 leE_2 = float3(kernelContext_56->emitters_0[e_4 + 9U], kernelContext_56->emitters_0[e_4 + 10U], kernelContext_56->emitters_0[e_4 + 11U]) * float3(sp_2) ;

#line 3118
                        thread Surface_0 _S754 = surf_3;

#line 3118
                        Lobes_0 _S755 = evalLobes_0(&_S754, woL_8, wiL_12, kernelContext_56);
                        thread Lobes_0 l_9 = _S755;
                        float3 _S756 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3120
                        (&l_9)->diffuse_0 = _S756;

#line 3120
                        float3 _S757 = float3(pl_6) ;
                        float3 cd_3 = thr_4 * _S756 * leE_2 / _S757 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_4 * (&l_9)->specular_1 * leE_2 / _S757 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S749)
                        {

#line 3123
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_56);

#line 3123
                        }

                        if(haveShadow_0)
                        {
                            float3 _S758 = cd_3 + cs_4;

#line 3127
                            float vv_1 = lum_0(_S758);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S748)
                            {

#line 3129
                                g1_0 = 0.0f;

#line 3129
                            }
                            else
                            {

#line 3129
                                g1_0 = vv_1;

#line 3129
                            }

#line 3129
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;

#line 3129
                            float3 _S759 = float3(cosi_8) ;
                            float3 _S760 = cd_3 / _S759;

#line 3130
                            float3 _S761 = cs_4 / _S759;

#line 3130
                            if(_S748)
                            {

#line 3130
                                pTree_0 = 0.0f;

#line 3130
                            }
                            else
                            {

#line 3130
                                pTree_0 = 1.0f;

#line 3130
                            }

#line 3130
                            if(_S748)
                            {

#line 3130
                                pEnvCat_0 = 0.0f;

#line 3130
                            }
                            else
                            {

#line 3130
                                pEnvCat_0 = cosi_8;

#line 3130
                            }

#line 3130
                            addSlot_0(pixel_10, 3U, _S760, _S761, wi_13, pTree_0, pEnvCat_0, kernelContext_56);
                            if(_S749)
                            {

#line 3131
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_56->emitters_0[_S747]), _S758, kernelContext_56);

#line 3131
                            }

#line 3125
                        }

#line 3112
                    }

#line 3108
                }

#line 3085
            }

#line 3138
            if(guidedUsed_0)
            {

                if(depth_6 < 2U)
                {

#line 3141
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 3141
                }
                else
                {

#line 3142
                    float _S762 = Rng_next_0(&rng_6);

#line 3142
                    float _S763 = Rng_next_0(&rng_6);

#line 3142
                    qLobe_0 = float2(_S762, _S763);

#line 3141
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_1;
                thread float3 leE_3;

#line 3146
                float3 _S764 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_1, &leE_3, kernelContext_56);

                float cosi_9 = dot(n_20, _S764);
                if(pdfE_1 > 0.0f)
                {

#line 3149
                    ok_0 = cosi_9 > 0.0f;

#line 3149
                }
                else
                {

#line 3149
                    ok_0 = false;

#line 3149
                }

#line 3149
                if(ok_0)
                {

#line 3149
                    bool _S765 = occluded_0(p_23, _S764, 1.00000001504746622e+30f, kernelContext_56);


                    if(alive_0)
                    {

#line 3152
                        haveShadow_0 = _S472;

#line 3152
                    }
                    else
                    {

#line 3152
                        haveShadow_0 = false;

#line 3152
                    }
                    bool _S766 = !_S765;

#line 3153
                    if(_S766)
                    {

#line 3153
                        ok_1 = true;

#line 3153
                    }
                    else
                    {

#line 3153
                        ok_1 = haveShadow_0;

#line 3153
                    }

#line 3153
                    if(ok_1)
                    {
                        float pl_7 = qFinal_0 * pdfE_1;
                        float3 wiL_13 = float3(dot(_S764, T_2), dot(_S764, B_2), cosi_9);

#line 3156
                        thread Surface_0 _S767 = surf_3;

#line 3156
                        float _S768 = reflectivePdf_0(&_S767, woL_8, wiL_13);

                        if(nrcCut_0)
                        {

#line 3158
                            us_0 = 1.0f;

#line 3158
                        }
                        else
                        {

#line 3158
                            float _S769 = pl_7 * pl_7;

#line 3158
                            us_0 = _S769 / (_S769 + _S768 * _S768);

#line 3158
                        }

#line 3158
                        thread Surface_0 _S770 = surf_3;

#line 3158
                        Lobes_0 _S771 = evalLobes_0(&_S770, woL_8, wiL_13, kernelContext_56);
                        thread Lobes_0 l_10 = _S771;
                        float3 _S772 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3160
                        (&l_10)->diffuse_0 = _S772;

#line 3160
                        float3 _S773 = float3(pl_7) ;
                        float3 cd_4 = thr_4 * _S772 * leE_3 / _S773 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_4 * (&l_10)->specular_1 * leE_3 / _S773 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S766)
                        {

#line 3163
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_56);

#line 3163
                        }

                        if(haveShadow_0)
                        {
                            float3 _S774 = cd_4 + cs_5;

#line 3167
                            float vv_2 = lum_0(_S774);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S765)
                            {

#line 3169
                                g1_0 = 0.0f;

#line 3169
                            }
                            else
                            {

#line 3169
                                g1_0 = vv_2;

#line 3169
                            }

#line 3169
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            if(kernelContext_56->params_0[int(41)] == 0U)
                            {

#line 3170
                                float3 _S775 = float3(cosi_9) ;
                                float3 _S776 = cd_4 / _S775;

#line 3171
                                float3 _S777 = cs_5 / _S775;

#line 3171
                                if(_S765)
                                {

#line 3171
                                    pTree_0 = 0.0f;

#line 3171
                                }
                                else
                                {

#line 3171
                                    pTree_0 = 1.0f;

#line 3171
                                }

#line 3171
                                if(_S765)
                                {

#line 3171
                                    pEnvCat_0 = 0.0f;

#line 3171
                                }
                                else
                                {

#line 3171
                                    pEnvCat_0 = cosi_9;

#line 3171
                                }

#line 3171
                                addSlot_0(pixel_10, 3U, _S776, _S777, _S764, pTree_0, pEnvCat_0, kernelContext_56);

#line 3170
                            }

                            if(_S766)
                            {

#line 3172
                                addLightGroup_0(pixel_10, kernelContext_56->params_0[int(110)] & 7U, _S774, kernelContext_56);

#line 3172
                            }

#line 3165
                        }

#line 3153
                    }

#line 3149
                }

#line 3138
            }

#line 2608
        }

#line 3180
        if(nrcCut_0)
        {

            float3 _S778 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3183
            float3 _S779 = nrcQuery_0(p_23, n_20, kernelContext_56);

#line 3183
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S778 * _S779, kernelContext_56);

#line 3183
            lambda_1 = lambda_2;

#line 3183
            alive_0 = false;

#line 3183
            thr_1 = thr_4;

            break;
        }



        bool _S780 = depth_6 < 2U;
        if(_S780)
        {

#line 3191
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 3191
        }
        else
        {

#line 3192
            float _S781 = Rng_next_0(&rng_6);

#line 3192
            float _S782 = Rng_next_0(&rng_6);

#line 3192
            qLobe_0 = float2(_S781, _S782);

#line 3191
        }

        float lobe_0 = qLobe_0.x;

#line 3193
        float2 qBsdf_0;

        if(_S780)
        {

#line 3195
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 3195
        }
        else
        {

#line 3196
            float _S783 = Rng_next_0(&rng_6);

#line 3196
            float _S784 = Rng_next_0(&rng_6);

#line 3196
            qBsdf_0 = float2(_S783, _S784);

#line 3195
        }

        float u1_7 = qBsdf_0.x;
        float u2_7 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 3207
        if(sssCompiled_0)
        {

#line 3207
            _S638 = pSssBranch_0 > 0.0f;

#line 3207
        }
        else
        {

#line 3207
            _S638 = false;

#line 3207
        }

#line 3207
        if(_S638)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_5;
            float _S785 = pBase_0 * (1.0f - metallic_5);

#line 3215
            float pTrans_0 = _S785 * transmission_2;
            float pSpec_0 = _S785 * (1.0f - transmission_2) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_15 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_0 = dot(woL_8, h_15);
                float3 wiL_14 = float3((2.0f * woh_0))  * h_15 - woL_8;
                float _S786 = wiL_14.z;
                float3 _S787 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S786, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3224
                ok_0 = _S786 > 0.0f;

#line 3224
                refracted_1 = false;

#line 3224
                wiL_7 = wiL_14;

#line 3224
                lobeCls_0 = 1U;

#line 3224
                w_11 = _S787;

#line 3218
            }
            else
            {

#line 3226
                float _S788 = pCoat_0 + pSheen_0;

#line 3226
                if(uLobe_0 < _S788)
                {
                    float3 wiL_15 = cosineLocal_0(u1_7, u2_7);

                    float _S789 = wiL_15.z;

#line 3230
                    float3 _S790 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S789, normalize(woL_8 + wiL_15).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S789 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3230
                    ok_0 = true;

#line 3230
                    refracted_1 = false;

#line 3230
                    wiL_7 = wiL_15;

#line 3230
                    lobeCls_0 = 1U;

#line 3230
                    w_11 = _S790;

#line 3226
                }
                else
                {



                    float _S791 = _S788 + pMetal_0;

#line 3232
                    if(uLobe_0 < _S791)
                    {
                        float3 h_16 = sampleVndfAniso_0(woL_8, alphaX_1, _S581, u1_7, u2_7);
                        float woh_1 = dot(woL_8, h_16);
                        float3 wiL_16 = float3((2.0f * woh_1))  * h_16 - woL_8;
                        bool _S792 = (wiL_16.z) > 0.0f;
                        float3 _S793 = schlick_0(albedo_6, woh_1);

#line 3238
                        float _S794 = woL_8.z;

#line 3238
                        thread Surface_0 _S795 = surf_3;

#line 3238
                        float3 _S796 = multiscatterFactor_0(&_S795, _S794, kernelContext_56);

#line 3238
                        float3 _S797 = _S793 * _S796 * float3(G1Aniso_0(wiL_16, alphaX_1, _S581))  * float3(coatBaseScale_0) ;

#line 3238
                        ok_0 = _S792;

#line 3238
                        refracted_1 = false;

#line 3238
                        wiL_7 = wiL_16;

#line 3238
                        lobeCls_0 = 1U;

#line 3238
                        w_11 = _S797;

#line 3232
                    }
                    else
                    {

#line 3240
                        float _S798 = _S791 + pTrans_0;

#line 3240
                        if(uLobe_0 < _S798)
                        {
                            float3 h_17 = sampleVndfAniso_0(woL_8, alphaX_1, _S581, u1_7, u2_7);
                            float woh_2 = dot(woL_8, h_17);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_17 = float3((2.0f * woh_2))  * h_17 - woL_8;

                                float3 _S799 = float3((G1Aniso_0(wiL_17, alphaX_1, _S581) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3248
                                ok_0 = (wiL_17.z) > 0.0f;

#line 3248
                                refracted_1 = false;

#line 3248
                                wiL_7 = wiL_17;

#line 3248
                                lobeCls_0 = 1U;

#line 3248
                                w_11 = _S799;

#line 3244
                            }
                            else
                            {

#line 3252
                                float r_13 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_13 * r_13 * (1.0f - woh_2 * woh_2);

#line 3253
                                float3 _S800 = float3(r_13) ;
                                float3 wiL_18 = - woL_8 * _S800 + float3((r_13 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_17;
                                if((wiL_18.z) < 0.0f)
                                {

#line 3255
                                    guidedUsed_0 = k_8 > 0.0f;

#line 3255
                                }
                                else
                                {

#line 3255
                                    guidedUsed_0 = false;

#line 3255
                                }


                                float3 _S801 = albedo_6 * float3(G1Aniso_0(wiL_18, alphaX_1, _S581))  * _S800 * _S800 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3258
                                ok_0 = guidedUsed_0;

#line 3258
                                refracted_1 = true;

#line 3258
                                wiL_7 = wiL_18;

#line 3258
                                lobeCls_0 = 2U;

#line 3258
                                w_11 = _S801;

#line 3244
                            }

#line 3240
                        }
                        else
                        {

#line 3261
                            if(uLobe_0 < (_S798 + pSpec_0))
                            {
                                float3 h_18 = sampleVndfAniso_0(woL_8, alphaX_1, _S581, u1_7, u2_7);
                                float woh_3 = dot(woL_8, h_18);
                                float3 wiL_19 = float3((2.0f * woh_3))  * h_18 - woL_8;

                                float3 _S802 = float3((fresnelDielectric_0(woh_3, ior_4) / fSel_4 * G1Aniso_0(wiL_19, alphaX_1, _S581) * coatBaseScale_0)) ;

#line 3267
                                ok_0 = (wiL_19.z) > 0.0f;

#line 3267
                                wiL_7 = wiL_19;

#line 3267
                                lobeCls_0 = 1U;

#line 3267
                                w_11 = _S802;

#line 3261
                            }
                            else
                            {

#line 3271
                                float3 _S803 = cosineLocal_0(u1_7, u2_7);
                                float3 _S804 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3272
                                ok_0 = true;

#line 3272
                                wiL_7 = _S803;

#line 3272
                                lobeCls_0 = 0U;

#line 3272
                                w_11 = _S804;

#line 3261
                            }

#line 3261
                            refracted_1 = false;

#line 3240
                        }

#line 3232
                    }

#line 3226
                }

#line 3218
            }

#line 3207
        }
        else
        {

#line 3280
            if(layeredBsdfCompiled_0)
            {
                if(_S780)
                {

#line 3282
                    if(((&surf_3)->coat_0) > 0.0f)
                    {

#line 3282
                        guidedUsed_0 = true;

#line 3282
                    }
                    else
                    {

#line 3282
                        guidedUsed_0 = ((&surf_3)->sheenP_0) > 0.0f;

#line 3282
                    }

#line 3282
                }
                else
                {

#line 3282
                    guidedUsed_0 = false;

#line 3282
                }

#line 3282
                float2 qLayer_0;
                if(guidedUsed_0)
                {

#line 3283
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 3283
                }
                else
                {

#line 3283
                    qLayer_0 = float2(1.0f, 1.0f);

#line 3283
                }

                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 3285
                    if(_S780)
                    {

#line 3285
                        qFinal_0 = qLayer_0.x;

#line 3285
                    }
                    else
                    {

#line 3285
                        float _S805 = Rng_next_0(&rng_6);

#line 3285
                        qFinal_0 = _S805;

#line 3285
                    }

#line 3285
                }
                else
                {

#line 3285
                    qFinal_0 = 1.0f;

#line 3285
                }
                if(((&surf_3)->sheenP_0) > 0.0f)
                {

#line 3286
                    if(_S780)
                    {

#line 3286
                        us_0 = qLayer_0.y;

#line 3286
                    }
                    else
                    {

#line 3286
                        float _S806 = Rng_next_0(&rng_6);

#line 3286
                        us_0 = _S806;

#line 3286
                    }

#line 3286
                }
                else
                {

#line 3286
                    us_0 = 1.0f;

#line 3286
                }

#line 3280
            }
            else
            {

#line 3280
                qFinal_0 = 1.0f;

#line 3280
                us_0 = 1.0f;

#line 3280
            }

#line 3288
            if(layeredBsdfCompiled_0)
            {

#line 3288
                guidedUsed_0 = qFinal_0 < ((&surf_3)->coatP_0);

#line 3288
            }
            else
            {

#line 3288
                guidedUsed_0 = false;

#line 3288
            }

#line 3288
            if(guidedUsed_0)
            {
                float3 h_19 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_4 = dot(woL_8, h_19);
                float3 wiL_20 = float3((2.0f * woh_4))  * h_19 - woL_8;
                float _S807 = wiL_20.z;
                float3 _S808 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S807, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3294
                ok_0 = _S807 > 0.0f;

#line 3294
                refracted_1 = false;

#line 3294
                wiL_7 = wiL_20;

#line 3294
                lobeCls_0 = 1U;

#line 3294
                w_11 = _S808;

#line 3288
            }
            else
            {

#line 3296
                if(layeredBsdfCompiled_0)
                {

#line 3296
                    refracted_0 = us_0 < ((&surf_3)->sheenP_0);

#line 3296
                }
                else
                {

#line 3296
                    refracted_0 = false;

#line 3296
                }

#line 3296
                if(refracted_0)
                {

                    float3 wiL_21 = cosineLocal_0(u1_7, u2_7);

                    float _S809 = wiL_21.z;

#line 3301
                    float3 _S810 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S809, normalize(woL_8 + wiL_21).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S809 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3301
                    ok_0 = true;

#line 3301
                    refracted_1 = false;

#line 3301
                    wiL_7 = wiL_21;

#line 3301
                    lobeCls_0 = 1U;

#line 3301
                    w_11 = _S810;

#line 3296
                }
                else
                {

#line 3303
                    if(lobe_0 < metallic_5)
                    {
                        if(layeredBsdfCompiled_0)
                        {

#line 3305
                            wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S581, u1_7, u2_7);

#line 3305
                        }
                        else
                        {

#line 3305
                            wiL_7 = sampleVndf_0(woL_8, _S581, u1_7, u2_7);

#line 3305
                        }
                        float woh_5 = dot(woL_8, wiL_7);
                        float3 wiL_22 = float3((2.0f * woh_5))  * wiL_7 - woL_8;
                        float _S811 = wiL_22.z;

#line 3308
                        bool _S812 = _S811 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3310
                            _S639 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3310
                        }
                        else
                        {

#line 3310
                            _S639 = false;

#line 3310
                        }

#line 3310
                        if(_S639)
                        {

#line 3310
                            w_11 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 1.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3310
                        }
                        else
                        {

#line 3310
                            w_11 = fM_0;

#line 3310
                        }

                        if(layeredBsdfCompiled_0)
                        {

#line 3312
                            g1_0 = G1Aniso_0(wiL_22, alphaX_1, _S581);

#line 3312
                        }
                        else
                        {

#line 3312
                            g1_0 = G1_0(max(_S811, 0.0f), _S581);

#line 3312
                        }
                        float _S813 = woL_8.z;

#line 3313
                        thread Surface_0 _S814 = surf_3;

#line 3313
                        float3 _S815 = multiscatterFactor_0(&_S814, _S813, kernelContext_56);

#line 3313
                        float3 _S816 = w_11 * _S815 * float3(g1_0)  * float3(coatBaseScale_0) ;

#line 3313
                        ok_0 = _S812;

#line 3313
                        refracted_1 = false;

#line 3313
                        wiL_7 = wiL_22;

#line 3313
                        lobeCls_0 = 1U;

#line 3313
                        w_11 = _S816;

#line 3303
                    }
                    else
                    {

#line 3315
                        if(transmissionCompiled_0)
                        {

#line 3315
                            _S639 = lobe_0 < (metallic_5 + (1.0f - metallic_5) * transmission_2);

#line 3315
                        }
                        else
                        {

#line 3315
                            _S639 = false;

#line 3315
                        }

#line 3315
                        if(_S639)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3317
                                wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S581, u1_7, u2_7);

#line 3317
                            }
                            else
                            {

#line 3317
                                wiL_7 = sampleVndf_0(woL_8, _S581, u1_7, u2_7);

#line 3317
                            }
                            float woh_6 = dot(woL_8, wiL_7);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_3);
                            if(layeredBsdfCompiled_0)
                            {

#line 3320
                                ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3320
                            }
                            else
                            {

#line 3320
                                ok_0 = false;

#line 3320
                            }
                            if(ok_0)
                            {

#line 3321
                                w_11 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3321
                            }
                            else
                            {

#line 3321
                                w_11 = float3(fDie_0) ;

#line 3321
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_23 = float3((2.0f * woh_6))  * wiL_7 - woL_8;
                                float _S817 = wiL_23.z;

#line 3326
                                bool _S818 = _S817 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3327
                                    g1_0 = G1Aniso_0(wiL_23, alphaX_1, _S581);

#line 3327
                                }
                                else
                                {

#line 3327
                                    g1_0 = G1_0(max(_S817, 0.0f), _S581);

#line 3327
                                }
                                float3 _S819 = w_11 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((g1_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3328
                                ok_1 = _S818;

#line 3328
                                refracted_1 = false;

#line 3328
                                wiL_8 = wiL_23;

#line 3328
                                lobeCls_0 = 1U;

#line 3328
                                w_12 = _S819;

#line 3323
                            }
                            else
                            {

#line 3332
                                float r_14 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_14 * r_14 * (1.0f - woh_6 * woh_6);
                                float3 wiL_24 = - woL_8 * float3(r_14)  + float3((r_14 * woh_6 - sqrt(max(k_9, 0.0f))))  * wiL_7;
                                float _S820 = wiL_24.z;

#line 3335
                                if(_S820 < 0.0f)
                                {

#line 3335
                                    ok_1 = k_9 > 0.0f;

#line 3335
                                }
                                else
                                {

#line 3335
                                    ok_1 = false;

#line 3335
                                }



                                if(layeredBsdfCompiled_0)
                                {

#line 3339
                                    g1_0 = G1Aniso_0(wiL_24, alphaX_1, _S581);

#line 3339
                                }
                                else
                                {

#line 3339
                                    g1_0 = G1_0(max(abs(_S820), 0.0f), _S581);

#line 3339
                                }
                                float3 _S821 = albedo_6 * ((float3(1.0f)  - w_11) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((g1_0 * r_14 * r_14 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3340
                                refracted_1 = true;

#line 3340
                                wiL_8 = wiL_24;

#line 3340
                                lobeCls_0 = 2U;

#line 3340
                                w_12 = _S821;

#line 3323
                            }

#line 3323
                            ok_0 = ok_1;

#line 3323
                            wiL_7 = wiL_8;

#line 3323
                            w_11 = w_12;

#line 3315
                        }
                        else
                        {

#line 3343
                            if(u3_1 < fSel_4)
                            {
                                if(layeredBsdfCompiled_0)
                                {

#line 3345
                                    wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S581, u1_7, u2_7);

#line 3345
                                }
                                else
                                {

#line 3345
                                    wiL_7 = sampleVndf_0(woL_8, _S581, u1_7, u2_7);

#line 3345
                                }
                                float woh_7 = dot(woL_8, wiL_7);
                                float3 wiL_25 = float3((2.0f * woh_7))  * wiL_7 - woL_8;
                                float _S822 = wiL_25.z;

#line 3348
                                bool _S823 = _S822 > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, ior_4)) ;
                                if(layeredBsdfCompiled_0)
                                {

#line 3350
                                    ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3350
                                }
                                else
                                {

#line 3350
                                    ok_0 = false;

#line 3350
                                }

#line 3350
                                if(ok_0)
                                {

#line 3350
                                    w_11 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3350
                                }
                                else
                                {

#line 3350
                                    w_11 = fD_0;

#line 3350
                                }

                                if(layeredBsdfCompiled_0)
                                {

#line 3352
                                    g1_0 = G1Aniso_0(wiL_25, alphaX_1, _S581);

#line 3352
                                }
                                else
                                {

#line 3352
                                    g1_0 = G1_0(max(_S822, 0.0f), _S581);

#line 3352
                                }
                                float3 _S824 = w_11 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((g1_0 * coatBaseScale_0)) ;

#line 3353
                                ok_0 = _S823;

#line 3353
                                wiL_7 = wiL_25;

#line 3353
                                lobeCls_0 = 1U;

#line 3353
                                w_11 = _S824;

#line 3343
                            }
                            else
                            {

#line 3357
                                float3 _S825 = cosineLocal_0(u1_7, u2_7);
                                float3 _S826 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3358
                                ok_0 = true;

#line 3358
                                wiL_7 = _S825;

#line 3358
                                lobeCls_0 = 0U;

#line 3358
                                w_11 = _S826;

#line 3343
                            }

#line 3343
                            refracted_1 = false;

#line 3315
                        }

#line 3303
                    }

#line 3296
                }

#line 3288
            }

#line 3207
        }

#line 3365
        if(hasGuideCell_0)
        {


            float _S827 = Rng_next_0(&rng_6);

#line 3369
            if(_S827 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_0 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_7, u2_7, &gPdf_0);
                float _S828 = dot(wiW_0, n_20);

#line 3374
                float3 gWiL_0 = float3(dot(wiW_0, T_2), dot(wiW_0, B_2), _S828);
                if(_S828 <= 9.9999997473787516e-05f)
                {

#line 3375
                    guidedUsed_0 = true;

#line 3375
                }
                else
                {

#line 3375
                    guidedUsed_0 = (dot(wiW_0, ng_2)) <= 0.0f;

#line 3375
                }

#line 3375
                if(guidedUsed_0)
                {

#line 3375
                    lobeCls_1 = lobeCls_0;

#line 3375
                    refracted_0 = refracted_1;

#line 3375
                    qFinal_0 = 0.0f;

#line 3375
                    wiL_8 = wiL_7;

#line 3375
                    w_12 = w_11;

#line 3375
                }
                else
                {

#line 3375
                    thread Surface_0 _S829 = surf_3;

#line 3375
                    float _S830 = reflectivePdf_0(&_S829, woL_8, gWiL_0);

#line 3385
                    float qFinal_1 = 0.5f * _S830 + 0.5f * gPdf_0;

#line 3385
                    thread Surface_0 _S831 = surf_3;

#line 3385
                    Lobes_0 _S832 = evalLobes_0(&_S831, woL_8, gWiL_0, kernelContext_56);

                    float3 _S833 = (_S832.diffuse_0 + _S832.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3387
                    lobeCls_1 = 0U;

#line 3387
                    refracted_0 = false;

#line 3387
                    qFinal_0 = qFinal_1;

#line 3387
                    wiL_8 = gWiL_0;

#line 3387
                    w_12 = _S833;

#line 3375
                }

#line 3375
                ok_1 = !guidedUsed_0;

#line 3369
            }
            else
            {

#line 3391
                if(ok_0)
                {

#line 3391
                    guidedUsed_0 = !refracted_1;

#line 3391
                }
                else
                {

#line 3391
                    guidedUsed_0 = false;

#line 3391
                }

#line 3391
                if(guidedUsed_0)
                {

                    float3 wiW_1 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_20);

#line 3394
                    thread Surface_0 _S834 = surf_3;

#line 3394
                    float _S835 = reflectivePdf_0(&_S834, woL_8, wiL_7);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_1);
                    float qFinal_2 = 0.5f * _S835 + 0.5f * gPdf_1;

#line 3397
                    thread Surface_0 _S836 = surf_3;

#line 3397
                    Lobes_0 _S837 = evalLobes_0(&_S836, woL_8, wiL_7, kernelContext_56);

                    float3 _S838 = (_S837.diffuse_0 + _S837.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3399
                    qFinal_0 = qFinal_2;

#line 3399
                    w_12 = _S838;

#line 3391
                }
                else
                {

#line 3391
                    qFinal_0 = 0.0f;

#line 3391
                    w_12 = w_11;

#line 3391
                }

#line 3391
                ok_1 = ok_0;

#line 3391
                lobeCls_1 = lobeCls_0;

#line 3391
                refracted_0 = refracted_1;

#line 3391
                wiL_8 = wiL_7;

#line 3369
            }

#line 3369
            guidedUsed_0 = true;

#line 3365
        }
        else
        {

#line 3365
            ok_1 = ok_0;

#line 3365
            lobeCls_1 = lobeCls_0;

#line 3365
            refracted_0 = refracted_1;

#line 3365
            guidedUsed_0 = false;

#line 3365
            qFinal_0 = 0.0f;

#line 3365
            wiL_8 = wiL_7;

#line 3365
            w_12 = w_11;

#line 3365
        }

#line 3404
        if(!ok_1)
        {

#line 3404
            lambda_1 = lambda_2;

#line 3404
            alive_0 = false;

#line 3404
            thr_1 = thr_4;
            break;
        }

#line 3406
        if(_S472)
        {

#line 3406
            cls_5 = lobeCls_1;

#line 3406
        }
        else
        {

#line 3406
            cls_5 = cls_4;

#line 3406
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 3409
            us_0 = 0.0f;

#line 3409
        }
        else
        {

#line 3409
            if(guidedUsed_0)
            {

#line 3409
                us_0 = qFinal_0;

#line 3409
            }
            else
            {

#line 3409
                thread Surface_0 _S839 = surf_3;

#line 3409
                float _S840 = reflectivePdf_0(&_S839, woL_8, wiL_8);

#line 3409
                us_0 = _S840;

#line 3409
            }

#line 3409
        }

#line 3409
        st_2->qPrev_0 = us_0;
        st_2->prevInst_0 = _S470 + 1U;

        float3 dir_5 = normalize(float3(wiL_8.x)  * T_2 + float3(wiL_8.y)  * B_2 + float3(wiL_8.z)  * n_20);

        float side_0 = dot(dir_5, ng_2);
        if(refracted_0)
        {

#line 3415
            _S639 = side_0 >= 0.0f;

#line 3415
        }
        else
        {

#line 3415
            _S639 = side_0 <= 0.0f;

#line 3415
        }

#line 3415
        if(_S639)
        {

#line 3415
            dir_4 = dir_5;

#line 3415
            cls_4 = cls_5;

#line 3415
            lambda_1 = lambda_2;

#line 3415
            alive_0 = false;

#line 3415
            thr_1 = thr_4;
            break;
        }

#line 3417
        if(side_0 > 0.0f)
        {

#line 3417
            sDir_0 = p_23;

#line 3417
        }
        else
        {

#line 3417
            sDir_0 = offsetRayT_0(hit_2, - ng_2, _S486);

#line 3417
        }
        float3 thr_6 = thr_4 * w_12;

        if(depth_6 >= (kernelContext_56->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S841 = Rng_next_0(&rng_6);

#line 3423
            if(_S841 > pr_1)
            {

#line 3423
                org_2 = sDir_0;

#line 3423
                dir_4 = dir_5;

#line 3423
                cls_4 = cls_5;

#line 3423
                lambda_1 = lambda_2;

#line 3423
                alive_0 = false;

#line 3423
                thr_1 = thr_6;
                break;
            }

#line 3424
            thr_1 = thr_6 / float3(pr_1) ;

#line 3420
        }
        else
        {

#line 3420
            thr_1 = thr_6;

#line 3420
        }

#line 1992
        uint _S842 = once_0 + 1U;

#line 1992
        cls_4 = cls_5;

#line 1992
        dir_4 = dir_5;

#line 1992
        org_2 = sDir_0;

#line 1992
        lambda_1 = lambda_2;

#line 1992
        once_0 = _S842;

#line 1992
    }

#line 3428
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_4;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->lambda_0 = lambda_1;
    if(depth_6 == 0U)
    {

#line 3434
        _S456 = st_2->gi_0;

#line 3434
    }
    else
    {

#line 3434
        _S456 = false;

#line 3434
    }

#line 3434
    if(_S456)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 3437
        k_7 = 0U;
        for(;;)
        {

#line 3438
            if(k_7 < 3U)
            {
            }
            else
            {

#line 3438
                break;
            }
            *(kernelContext_56->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_56->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3438
            k_7 = k_7 + 1U;

#line 3438
        }

#line 3443
        *(kernelContext_56->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3434
    }

#line 3445
    return alive_0;
}


#line 34 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_24, float v_9, KernelContext_0 thread* kernelContext_57)
{

#line 34
    uint _S843 = pathCount_0(kernelContext_57);

#line 34
    *(kernelContext_57->state_0+(f_3 * _S843 + p_24)) = (as_type<uint>((v_9)));

#line 34
    return;
}


#line 36
void put3_0(uint f_4, uint p_25, float3 v_10, KernelContext_0 thread* kernelContext_58)
{

#line 36
    putF_0(f_4, p_25, v_10.x, kernelContext_58);

#line 36
    putF_0(f_4 + 1U, p_25, v_10.y, kernelContext_58);

#line 36
    putF_0(f_4 + 2U, p_25, v_10.z, kernelContext_58);

#line 36
    return;
}


#line 44
void storePath_0(const PathState_0 thread* s_16, uint p_26, KernelContext_0 thread* kernelContext_59)
{

#line 44
    uint _S844 = pathCount_0(kernelContext_59);

#line 44
    put3_0(0U, p_26, s_16->org_0, kernelContext_59);

#line 44
    put3_0(3U, p_26, s_16->dir_0, kernelContext_59);

#line 44
    put3_0(6U, p_26, s_16->thr_0, kernelContext_59);

#line 50
    *(kernelContext_59->state_0+(9U * _S844 + p_26)) = s_16->rng_0;
    uint device* _S845 = kernelContext_59->state_0+(10U * _S844 + p_26);

#line 51
    uint _S846 = s_16->cls_0;

#line 51
    uint _S847;
    if(s_16->misPrev_0)
    {

#line 52
        _S847 = 16U;

#line 52
    }
    else
    {

#line 52
        _S847 = 0U;

#line 52
    }

#line 52
    uint _S848 = _S846 | _S847;
    if(s_16->restir_1)
    {

#line 53
        _S847 = 32U;

#line 53
    }
    else
    {

#line 53
        _S847 = 0U;

#line 53
    }

#line 53
    uint _S849 = _S848 | _S847;
    if(s_16->gi_0)
    {

#line 54
        _S847 = 64U;

#line 54
    }
    else
    {

#line 54
        _S847 = 0U;

#line 54
    }

#line 54
    uint _S850 = _S849 | _S847;
    if(s_16->prevTransmissive_0)
    {

#line 55
        _S847 = 128U;

#line 55
    }
    else
    {

#line 55
        _S847 = 0U;

#line 55
    }

#line 51
    *_S845 = (_S850 | _S847) | ((s_16->prevInst_0) << 8U);

#line 51
    putF_0(11U, p_26, s_16->pathLen_0, kernelContext_59);

#line 51
    putF_0(12U, p_26, s_16->qPrev_0, kernelContext_59);

#line 51
    put3_0(13U, p_26, (&s_16->parts_0)->total_0, kernelContext_59);

#line 51
    putF_0(16U, p_26, s_16->lambda_0, kernelContext_59);

#line 61
    *(kernelContext_59->state_0+(17U * _S844 + p_26)) = s_16->prevN_0;

#line 61
    putF_0(18U, p_26, s_16->prevPTree_0, kernelContext_59);

#line 61
    putF_0(19U, p_26, s_16->prevPEnv_0, kernelContext_59);

#line 61
    bool _S851;


    if(lightingCompiled_0)
    {

#line 64
        _S851 = kernelContext_59->params_0[int(28)] != 0U;

#line 64
    }
    else
    {

#line 64
        _S851 = false;

#line 64
    }

#line 64
    if(_S851)
    {

#line 64
        put3_0(20U, p_26, (&s_16->parts_0)->directDiffuse_0, kernelContext_59);

#line 64
        put3_0(23U, p_26, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_59);

#line 64
        put3_0(26U, p_26, (&s_16->parts_0)->specular_0, kernelContext_59);

#line 64
        put3_0(29U, p_26, (&s_16->parts_0)->transmission_0, kernelContext_59);

#line 64
        put3_0(32U, p_26, (&s_16->parts_0)->emission_0, kernelContext_59);

#line 64
        putF_0(35U, p_26, s_16->visLit_0, kernelContext_59);

#line 64
        putF_0(36U, p_26, s_16->visTotal_0, kernelContext_59);

#line 64
    }

#line 74
    return;
}


#line 3485 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_60)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_60->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_60->restir_0+so_3);
    float m_1 = *(kernelContext_60->restir_0+(so_3 + 1U)) + 1.0f;
    float _S852 = *(kernelContext_60->restir_0+(so_3 + 2U));
    float3 _S853 = float3(*(kernelContext_60->restir_0+(so_3 + 3U)), *(kernelContext_60->restir_0+(so_3 + 4U)), *(kernelContext_60->restir_0+(so_3 + 5U)));
    float3 _S854 = float3(*(kernelContext_60->restir_0+(so_3 + 6U)), *(kernelContext_60->restir_0+(so_3 + 7U)), *(kernelContext_60->restir_0+(so_3 + 8U)));
    float3 _S855 = float3(*(kernelContext_60->restir_0+(so_3 + 9U)), *(kernelContext_60->restir_0+(so_3 + 10U)), *(kernelContext_60->restir_0+(so_3 + 11U)));
    float3 _S856 = float3(*(kernelContext_60->restir_0+(so_3 + 12U)), *(kernelContext_60->restir_0+(so_3 + 13U)), *(kernelContext_60->restir_0+(so_3 + 14U)));
    float _S857 = *(kernelContext_60->restir_0+(so_3 + 15U));

#line 3496
    float _S858 = *(kernelContext_60->restir_0+(so_3 + 16U));

#line 3496
    float _S859 = *(kernelContext_60->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_60->restir_0+(so_3 + 18U)), *(kernelContext_60->restir_0+(so_3 + 19U)), *(kernelContext_60->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_60->restir_0+(so_3 + 21U));

#line 3498
    bool own_0;
    if((as_type<uint>((*(kernelContext_60->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 3499
        own_0 = qPrev_1 > 0.0f;

#line 3499
    }
    else
    {

#line 3499
        own_0 = false;

#line 3499
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 3500
    float pSel_2;

#line 3500
    float wsum_6;

#line 3500
    float W_1;

#line 3500
    float3 lSel_2;

#line 3500
    float3 cSel_2;

#line 3500
    float3 xSel_2;

#line 3500
    float3 nSel_2;

#line 3500
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_15;
            (&r_15)->state_1 = pcg_0(pixel_11 ^ (pcg_0(kernelContext_60->params_0[int(6)] * 2246822507U + 4660U + kernelContext_60->params_0[int(43)] * 1759714724U)));
            float _S860 = Rng_next_0(&r_15);

#line 3512
            if((_S860 * wsum_7) < wOwn_0)
            {


                float3 _S861 = float3(*(kernelContext_60->restir_0+(co_3 + 16U)), *(kernelContext_60->restir_0+(co_3 + 17U)), *(kernelContext_60->restir_0+(co_3 + 18U)));
                float3 _S862 = float3(*(kernelContext_60->restir_0+(co_3 + 19U)), *(kernelContext_60->restir_0+(co_3 + 20U)), *(kernelContext_60->restir_0+(co_3 + 21U)));
                if(_S857 > 9.9999997473787516e-05f)
                {

#line 3518
                    pSel_2 = giTotal_0.x / _S857;

#line 3518
                }
                else
                {

#line 3518
                    pSel_2 = 0.0f;

#line 3518
                }

#line 3518
                if(_S858 > 9.9999997473787516e-05f)
                {

#line 3518
                    wsum_6 = giTotal_0.y / _S858;

#line 3518
                }
                else
                {

#line 3518
                    wsum_6 = 0.0f;

#line 3518
                }

#line 3518
                if(_S859 > 9.9999997473787516e-05f)
                {

#line 3518
                    W_1 = giTotal_0.z / _S859;

#line 3518
                }
                else
                {

#line 3518
                    W_1 = 0.0f;

#line 3518
                }

#line 3518
                float3 _S863 = float3(pSel_2, wsum_6, W_1);

#line 3518
                pSel_2 = pOwn_0;

#line 3518
                lSel_2 = _S863;

#line 3518
                cSel_2 = cOwn_0;

#line 3518
                xSel_2 = _S861;

#line 3518
                nSel_2 = _S862;

#line 3512
            }
            else
            {

#line 3512
                pSel_2 = _S852;

#line 3512
                lSel_2 = _S856;

#line 3512
                cSel_2 = _S853;

#line 3512
                xSel_2 = _S854;

#line 3512
                nSel_2 = _S855;

#line 3512
            }

#line 3512
            wsum_6 = wsum_7;

#line 3506
        }
        else
        {

#line 3506
            pSel_2 = _S852;

#line 3506
            lSel_2 = _S856;

#line 3506
            cSel_2 = _S853;

#line 3506
            xSel_2 = _S854;

#line 3506
            nSel_2 = _S855;

#line 3506
            wsum_6 = wsum_5;

#line 3506
        }

#line 3506
        result_0 = d0_0;

#line 3502
    }
    else
    {

#line 3523
        float3 result_1 = d0_0 + giTotal_0;

#line 3523
        pSel_2 = _S852;

#line 3523
        lSel_2 = _S856;

#line 3523
        cSel_2 = _S853;

#line 3523
        xSel_2 = _S854;

#line 3523
        nSel_2 = _S855;

#line 3523
        wsum_6 = wsum_5;

#line 3523
        result_0 = result_1;

#line 3502
    }

#line 3528
    if(pSel_2 > 0.0f)
    {

#line 3528
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 3528
    }
    else
    {

#line 3528
        W_1 = 0.0f;

#line 3528
    }
    if(!isfinite(W_1))
    {

#line 3529
        own_0 = true;

#line 3529
    }
    else
    {

#line 3529
        own_0 = W_1 < 0.0f;

#line 3529
    }

#line 3529
    if(own_0)
    {

#line 3529
        own_0 = true;

#line 3529
    }
    else
    {

#line 3529
        own_0 = any(isnan(lSel_2));

#line 3529
    }

#line 3529
    if(own_0)
    {

#line 3529
        own_0 = true;

#line 3529
    }
    else
    {

#line 3529
        own_0 = any(isinf(lSel_2));

#line 3529
    }

#line 3529
    if(own_0)
    {


        float3 _S864 = float3(0.0f) ;

#line 3533
        W_1 = 0.0f;

#line 3533
        lSel_2 = _S864;

#line 3533
        pSel_2 = 0.0f;

#line 3529
    }

#line 3535
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 3535
    uint k_10 = 0U;
    for(;;)
    {

#line 3536
        if(k_10 < 3U)
        {
        }
        else
        {

#line 3536
            break;
        }
        *(kernelContext_60->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_60->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_60->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 3536
        k_10 = k_10 + 1U;

#line 3536
    }

#line 3542
    *(kernelContext_60->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_60->restir_0+(co_3 + 26U)) = m_1;
    float device* _S865 = kernelContext_60->restir_0+(co_3 + 27U);

#line 3544
    if(pSel_2 > 0.0f)
    {

#line 3544
        k_10 = 1U;

#line 3544
    }
    else
    {

#line 3544
        k_10 = 0U;

#line 3544
    }

#line 3544
    *_S865 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_61)
{

#line 3550
    Parts_0 _S866 = st_3->parts_0;

#line 3550
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 3553
        visLit_1 = st_3->visLit_0;

#line 3553
    }
    else
    {

#line 3553
        visLit_1 = 0.0f;

#line 3553
    }

#line 3553
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 3554
        visTotal_1 = st_3->visTotal_0;

#line 3554
    }
    else
    {

#line 3554
        visTotal_1 = 0.0f;

#line 3554
    }

#line 3554
    float3 _S867 = (&st_3->parts_0)->total_0;

#line 3554
    bool _S868;

    if(restirCompiled_0)
    {

#line 3556
        _S868 = st_3->gi_0;

#line 3556
    }
    else
    {

#line 3556
        _S868 = false;

#line 3556
    }

#line 3556
    float3 radiance_0;

#line 3556
    if(_S868)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 3561
            *(kernelContext_61->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 3560
        }

#line 3560
        float3 _S869 = giFinish_0(_S867, pixel_12, kernelContext_61);

#line 3560
        radiance_0 = _S869;

#line 3556
    }
    else
    {

#line 3556
        radiance_0 = _S867;

#line 3556
    }

#line 3564
    if(any(isnan(radiance_0)))
    {

#line 3564
        _S868 = true;

#line 3564
    }
    else
    {

#line 3564
        _S868 = any(isinf(radiance_0));

#line 3564
    }

#line 3564
    Parts_0 parts_1;

#line 3564
    if(_S868)
    {
        float3 _S870 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 3567
            (&parts_1)->total_0 = _S870;

#line 3567
            (&parts_1)->directDiffuse_0 = _S870;

#line 3567
            (&parts_1)->indirectDiffuse_0 = _S870;

#line 3567
            (&parts_1)->specular_0 = _S870;

#line 3567
            (&parts_1)->transmission_0 = _S870;

#line 3567
            (&parts_1)->emission_0 = _S870;

#line 3567
            visLit_1 = 0.0f;

#line 3567
            visTotal_1 = 0.0f;

#line 3567
        }
        else
        {

#line 3567
            parts_1 = _S866;

#line 3567
        }

#line 3567
        radiance_0 = _S870;

#line 3564
    }
    else
    {

#line 3564
        parts_1 = _S866;

#line 3564
    }

#line 3575
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_61->params_0[int(32)] != 0U)
    {
        float l_11 = lum_0(radiance_0);
        uint _S871 = 3U * pixel_12;

#line 3579
        float device* _S872 = kernelContext_61->pixelStats_0+_S871;

#line 3579
        *_S872 = *_S872 + 1.0f;
        float device* _S873 = kernelContext_61->pixelStats_0+(_S871 + 1U);

#line 3580
        *_S873 = *_S873 + l_11;
        float device* _S874 = kernelContext_61->pixelStats_0+(_S871 + 2U);

#line 3581
        *_S874 = *_S874 + l_11 * l_11;

#line 3576
    }

#line 3584
    if(lightingCompiled_0)
    {

#line 3584
        _S868 = kernelContext_61->params_0[int(28)] != 0U;

#line 3584
    }
    else
    {

#line 3584
        _S868 = false;

#line 3584
    }

#line 3584
    if(_S868)
    {
        uint lo_1 = 89U * pixel_12;

#line 3552
        Parts_0 _S875 = parts_1;

#line 3587
        float3 _S876 = float3(0.0f) ;

#line 3587
        if(any((parts_1.directDiffuse_0) != _S876))
        {
            float device* _S877 = kernelContext_61->lighting_0+lo_1;

#line 3589
            *_S877 = *_S877 + _S875.directDiffuse_0.x;
            float device* _S878 = kernelContext_61->lighting_0+(lo_1 + 1U);

#line 3590
            *_S878 = *_S878 + _S875.directDiffuse_0.y;
            float device* _S879 = kernelContext_61->lighting_0+(lo_1 + 2U);

#line 3591
            *_S879 = *_S879 + _S875.directDiffuse_0.z;

#line 3587
        }

#line 3552
        Parts_0 _S880 = parts_1;

#line 3593
        if(any((parts_1.indirectDiffuse_0) != _S876))
        {
            float device* _S881 = kernelContext_61->lighting_0+(lo_1 + 3U);

#line 3595
            *_S881 = *_S881 + _S880.indirectDiffuse_0.x;
            float device* _S882 = kernelContext_61->lighting_0+(lo_1 + 4U);

#line 3596
            *_S882 = *_S882 + _S880.indirectDiffuse_0.y;
            float device* _S883 = kernelContext_61->lighting_0+(lo_1 + 5U);

#line 3597
            *_S883 = *_S883 + _S880.indirectDiffuse_0.z;

#line 3593
        }

#line 3552
        Parts_0 _S884 = parts_1;

#line 3599
        if(any((parts_1.specular_0) != _S876))
        {
            float device* _S885 = kernelContext_61->lighting_0+(lo_1 + 6U);

#line 3601
            *_S885 = *_S885 + _S884.specular_0.x;
            float device* _S886 = kernelContext_61->lighting_0+(lo_1 + 7U);

#line 3602
            *_S886 = *_S886 + _S884.specular_0.y;
            float device* _S887 = kernelContext_61->lighting_0+(lo_1 + 8U);

#line 3603
            *_S887 = *_S887 + _S884.specular_0.z;

#line 3599
        }

#line 3552
        Parts_0 _S888 = parts_1;

#line 3605
        if(any((parts_1.transmission_0) != _S876))
        {
            float device* _S889 = kernelContext_61->lighting_0+(lo_1 + 9U);

#line 3607
            *_S889 = *_S889 + _S888.transmission_0.x;
            float device* _S890 = kernelContext_61->lighting_0+(lo_1 + 10U);

#line 3608
            *_S890 = *_S890 + _S888.transmission_0.y;
            float device* _S891 = kernelContext_61->lighting_0+(lo_1 + 11U);

#line 3609
            *_S891 = *_S891 + _S888.transmission_0.z;

#line 3605
        }

#line 3552
        Parts_0 _S892 = parts_1;

#line 3611
        if(any((parts_1.emission_0) != _S876))
        {
            float device* _S893 = kernelContext_61->lighting_0+(lo_1 + 12U);

#line 3613
            *_S893 = *_S893 + _S892.emission_0.x;
            float device* _S894 = kernelContext_61->lighting_0+(lo_1 + 13U);

#line 3614
            *_S894 = *_S894 + _S892.emission_0.y;
            float device* _S895 = kernelContext_61->lighting_0+(lo_1 + 14U);

#line 3615
            *_S895 = *_S895 + _S892.emission_0.z;

#line 3611
        }

#line 3617
        if(visLit_1 != 0.0f)
        {

#line 3618
            float device* _S896 = kernelContext_61->lighting_0+(lo_1 + 15U);

#line 3618
            *_S896 = *_S896 + visLit_1;

#line 3617
        }

        if(visTotal_1 != 0.0f)
        {

#line 3620
            float device* _S897 = kernelContext_61->lighting_0+(lo_1 + 16U);

#line 3620
            *_S897 = *_S897 + visTotal_1;

#line 3619
        }

#line 3584
    }

#line 3622
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_13, KernelContext_0 thread* kernelContext_62)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 3627
    finishPathInto_0(st_4, pixel_13, &accRad_1, kernelContext_62);

    uint o_16 = 3U * pixel_13;
    float device* _S898 = kernelContext_62->accum_0+o_16;

#line 3630
    *_S898 = *_S898 + accRad_1.x;
    float device* _S899 = kernelContext_62->accum_0+(o_16 + 1U);

#line 3631
    *_S899 = *_S899 + accRad_1.y;
    float device* _S900 = kernelContext_62->accum_0+(o_16 + 2U);

#line 3632
    *_S900 = *_S900 + accRad_1.z;
    return;
}


#line 11 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* guideGrid_2 [[buffer(27)]], uint device* queueOut_1 [[buffer(23)]], uint device* shadowQueue_1 [[buffer(26)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 11
    thread KernelContext_0 kernelContext_63;

#line 11
    (&kernelContext_63)->params_0 = params_1;

#line 11
    (&kernelContext_63)->counts_0 = counts_1;

#line 11
    (&kernelContext_63)->queueIn_0 = queueIn_1;

#line 11
    (&kernelContext_63)->state_0 = state_2;

#line 11
    (&kernelContext_63)->hits_0 = hits_1;

#line 11
    (&kernelContext_63)->restir_0 = restir_2;

#line 11
    (&kernelContext_63)->lighting_0 = lighting_1;

#line 11
    (&kernelContext_63)->envPixels_0 = envPixels_1;

#line 11
    (&kernelContext_63)->instances_0 = instances_1;

#line 11
    (&kernelContext_63)->indices_0 = indices_1;

#line 11
    (&kernelContext_63)->positions_0 = positions_1;

#line 11
    (&kernelContext_63)->materials_0 = materials_1;

#line 11
    (&kernelContext_63)->uvs_0 = uvs_1;

#line 11
    (&kernelContext_63)->texInfo_0 = texInfo_1;

#line 11
    (&kernelContext_63)->texHeap_0 = texHeap_1;

#line 11
    (&kernelContext_63)->scene_0 = scene_1;

#line 11
    (&kernelContext_63)->lights_0 = lights_1;

#line 11
    (&kernelContext_63)->vnormals_0 = vnormals_1;

#line 11
    (&kernelContext_63)->emitters_0 = emitters_1;

#line 11
    (&kernelContext_63)->emitCdf_0 = emitCdf_1;

#line 11
    (&kernelContext_63)->envMarginal_0 = envMarginal_1;

#line 11
    (&kernelContext_63)->envCond_0 = envCond_1;

#line 11
    (&kernelContext_63)->guideGrid_0 = guideGrid_2;

#line 11
    (&kernelContext_63)->queueOut_0 = queueOut_1;

#line 11
    (&kernelContext_63)->shadowQueue_0 = shadowQueue_1;

#line 11
    (&kernelContext_63)->pixelStats_0 = pixelStats_1;

#line 11
    (&kernelContext_63)->accum_0 = accum_1;

    uint d_11 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_11)))
    {

#line 16
        return;
    }

#line 16
    uint _S901 = queuedPath_0(i_8, d_11, &kernelContext_63);

#line 16
    PathState_0 _S902 = loadPath_0(_S901, d_11, &kernelContext_63);

    thread PathState_0 st_5 = _S902;
    uint ho_0 = 5U * _S901;
    uint device* _S903 = (&kernelContext_63)->hits_0+ho_0;

#line 20
    uint inst_6 = *_S903;
    thread Hit_0 h_20;
    bool _S904 = (*_S903) != 4294967295U;

#line 22
    (&h_20)->hit_0 = _S904;

#line 22
    uint _S905;
    if(_S904)
    {

#line 23
        _S905 = inst_6;

#line 23
    }
    else
    {

#line 23
        _S905 = 0U;

#line 23
    }

#line 23
    (&h_20)->inst_4 = _S905;
    (&h_20)->prim_2 = *((&kernelContext_63)->hits_0+(ho_0 + 1U));
    (&h_20)->t_7 = (as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 2U)))));
    (&h_20)->bary_3 = float2((as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 3U))))), (as_type<float>((*((&kernelContext_63)->hits_0+(ho_0 + 4U))))));
    (&h_20)->hasBary_0 = true;


    uint _S906 = (&kernelContext_63)->params_0[int(6)];

#line 30
    thread Hit_0 _S907 = h_20;

#line 29
    thread ShadowRay_0 shadow_0;

#line 29
    bool _S908 = shadePathCoreGuided_0(&st_5, &_S907, d_11, _S901, _S906, &shadow_0, (&kernelContext_63)->guideGrid_0, &kernelContext_63);

#line 29
    bool cont_0;
    if(_S908)
    {

#line 30
        cont_0 = (d_11 + 1U) < ((&kernelContext_63)->params_0)[int(7)];

#line 30
    }
    else
    {

#line 30
        cont_0 = false;

#line 30
    }
    if(cont_0)
    {

#line 31
        thread PathState_0 _S909 = st_5;

#line 31
        storePath_0(&_S909, _S901, &kernelContext_63);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_63)->counts_0+(d_11 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_63)->queueOut_0+slot_3) = _S901;
        if(deferredShadowCompiled_0)
        {

#line 37
            cont_0 = (&shadow_0)->valid_1;

#line 37
        }
        else
        {

#line 37
            cont_0 = false;

#line 37
        }

#line 37
        if(cont_0)
        {

            uint sSlot_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_63)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_4 = 12U * sSlot_0;
            *((&kernelContext_63)->shadowQueue_0+so_4) = (as_type<uint>(((&shadow_0)->org_1.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 1U)) = (as_type<uint>(((&shadow_0)->org_1.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 2U)) = (as_type<uint>(((&shadow_0)->org_1.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_2)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 4U)) = (as_type<uint>(((&shadow_0)->dir_3.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 5U)) = (as_type<uint>(((&shadow_0)->dir_3.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 6U)) = (as_type<uint>(((&shadow_0)->dir_3.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 7U)) = _S901 << 1U;
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_0.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_0.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_0.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_4 + 11U)) = 0U;

#line 37
        }

#line 31
    }
    else
    {

#line 56
        if(deferredShadowCompiled_0)
        {

#line 56
            cont_0 = (&shadow_0)->valid_1;

#line 56
        }
        else
        {

#line 56
            cont_0 = false;

#line 56
        }

#line 56
        if(cont_0)
        {

#line 56
            put3_0(13U, _S901, (&(&st_5)->parts_0)->total_0, &kernelContext_63);

#line 62
            uint sSlot_1 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_63)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_5 = 12U * sSlot_1;
            *((&kernelContext_63)->shadowQueue_0+so_5) = (as_type<uint>(((&shadow_0)->org_1.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 1U)) = (as_type<uint>(((&shadow_0)->org_1.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 2U)) = (as_type<uint>(((&shadow_0)->org_1.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_2)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 4U)) = (as_type<uint>(((&shadow_0)->dir_3.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 5U)) = (as_type<uint>(((&shadow_0)->dir_3.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 6U)) = (as_type<uint>(((&shadow_0)->dir_3.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 7U)) = (_S901 << 1U) | 1U;
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_0.x)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_0.y)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_0.z)));
            *((&kernelContext_63)->shadowQueue_0+(so_5 + 11U)) = 0U;

#line 56
        }
        else
        {

#line 56
            thread PathState_0 _S910 = st_5;

#line 56
            finishPath_0(&_S910, _S901, &kernelContext_63);

#line 56
        }

#line 31
    }

#line 81
    return;
}

