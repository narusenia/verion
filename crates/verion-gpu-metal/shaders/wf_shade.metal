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


#line 73 "shaders/include/pt_core.slang"
constant bool fc_alphaCompiled_0 [[function_constant(6)]];
constant bool alphaCompiled_0 = is_function_constant_defined(fc_alphaCompiled_0) ? fc_alphaCompiled_0 : true;

#line 114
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


#line 91 "shaders/include/pt_core.slang"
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
    uint _S3 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S3].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S3].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
}

float pf_0(uint i_1, KernelContext_0 thread* kernelContext_1)
{

#line 132
    return (as_type<float>((kernelContext_1->params_0[i_1])));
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
    float _S4 = q_0.y * fn_0;

#line 1102
    float _S5 = min(floor(_S4), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S5 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S4 - _S5)) );
}


#line 98
struct Rng_0
{
    uint state_1;
};


#line 101
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S6 = pcg_0(this_0->state_1);

#line 103
    this_0->state_1 = _S6;
    return float(_S6 >> 8U) * 5.9604644775390625e-08f;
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


#line 1113
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1117
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 1118
        fullW_0 = kernelContext_2->params_0[int(108)];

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
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 1119
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 1119
    }
    else
    {

#line 1119
        fullH_0 = h_0;

#line 1119
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1125
    float _S7 = pf_0(2U, kernelContext_2);

#line 1125
    float _S8 = pf_0(105U, kernelContext_2);

#line 1125
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 1127
        float _S9 = pf_0(105U, kernelContext_2);

#line 1127
        pixelAspect_0 = _S9;

#line 1127
    }
    else
    {

#line 1127
        pixelAspect_0 = 1.0f;

#line 1127
    }
    float _S10 = float(fullW_0);

#line 1128
    float _S11 = float(fullH_0);

#line 1128
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 1129
    float _S13 = pf_0(39U, kernelContext_2);

#line 1129
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 1130
    float _S15 = pf_0(40U, kernelContext_2);

#line 1130
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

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
    float _S16 = pf_0(3U, kernelContext_2);

#line 1132
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 1138
        float _S18 = pf_0(104U, kernelContext_2);

#line 1138
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 1139
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 1143
            lens_0 = lens_1;

#line 1143
            dc_0 = _S20;

#line 1139
        }
        else
        {

#line 1147
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 1147
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 1149
            lens_0 = lens_2;

#line 1149
            dc_0 = _S23;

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
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 1160
        float st_0 = _S25 * _S24;

#line 1160
        float _S26 = pf_0(9U, kernelContext_2);

#line 1160
        float _S27 = pf_0(13U, kernelContext_2);

#line 1160
        float _S28 = pf_0(17U, kernelContext_2);

#line 1167
        float3 _S29 = float3(_S26, _S27, _S28);

#line 1167
        float _S30 = pf_0(87U, kernelContext_2);

#line 1167
        float _S31 = pf_0(91U, kernelContext_2);

#line 1167
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 1166
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 1166
        float _S34 = pf_0(10U, kernelContext_2);

#line 1166
        float _S35 = pf_0(14U, kernelContext_2);

#line 1166
        float _S36 = pf_0(18U, kernelContext_2);

#line 1172
        float3 _S37 = float3(_S34, _S35, _S36);

#line 1172
        float _S38 = pf_0(88U, kernelContext_2);

#line 1172
        float _S39 = pf_0(92U, kernelContext_2);

#line 1172
        float _S40 = pf_0(96U, kernelContext_2);

#line 1171
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 1171
        float _S41 = pf_0(11U, kernelContext_2);

#line 1171
        float _S42 = pf_0(15U, kernelContext_2);

#line 1171
        float _S43 = pf_0(19U, kernelContext_2);

#line 1177
        float3 _S44 = float3(_S41, _S42, _S43);

#line 1177
        float _S45 = pf_0(89U, kernelContext_2);

#line 1177
        float _S46 = pf_0(93U, kernelContext_2);

#line 1177
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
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
            uint _S48 = 4U * r_1;

#line 1191
            uint _S49 = 8U + _S48;

#line 1191
            uint _S50 = 9U + _S48;

#line 1191
            uint _S51 = 10U + _S48;

#line 1191
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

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

#line 1212
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 1212
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 1212
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 1212
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 1212
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 1212
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 3253
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 3253
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 3253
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


#line 69 "shaders/include/pt_core.slang"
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


#line 61 "shaders/include/pt_core.slang"
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1493
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1493
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1881
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S81 = (as_type<float>((0U)));

#line 1884
    *(kernelContext_8->restir_0+(co_0 + 14U)) = _S81;
    *(kernelContext_8->restir_0+(co_0 + 27U)) = _S81;
    return;
}


#line 134
float3 clampIndirect_0(uint depth_2, float3 c_0, KernelContext_0 thread* kernelContext_9)
{
    float limit_0 = (as_type<float>((kernelContext_9->params_0[int(83)])));

#line 136
    bool _S82;
    if(depth_2 > 0U)
    {

#line 137
        _S82 = limit_0 > 0.0f;

#line 137
    }
    else
    {

#line 137
        _S82 = false;

#line 137
    }

#line 137
    float3 _S83;

#line 137
    if(_S82)
    {
        float _S84 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S84 > limit_0)
        {

#line 140
            _S83 = c_0 * float3((limit_0 / _S84)) ;

#line 140
        }
        else
        {

#line 140
            _S83 = c_0;

#line 140
        }

#line 137
    }
    else
    {

#line 137
        _S83 = c_0;

#line 137
    }

#line 143
    return _S83;
}


#line 717
void Parts_file_0(Parts_0 thread* this_1, uint depth_3, uint cls_1, float3 c_1)
{
    if(depth_3 == 0U)
    {

#line 720
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 719
    }
    else
    {

#line 721
        if(cls_1 == 0U)
        {

#line 722
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 721
        }
        else
        {

#line 723
            if(cls_1 == 1U)
            {

#line 724
                this_1->specular_0 = this_1->specular_0 + c_1;

#line 723
            }
            else
            {
                this_1->transmission_0 = this_1->transmission_0 + c_1;

#line 723
            }

#line 721
        }

#line 719
    }

#line 727
    return;
}


#line 688
void Parts_add_0(Parts_0 thread* this_2, uint depth_4, uint cls_2, float3 c_2, KernelContext_0 thread* kernelContext_10)
{

#line 688
    float3 _S85 = clampIndirect_0(depth_4, c_2, kernelContext_10);


    this_2->total_0 = this_2->total_0 + _S85;
    if(lightingCompiled_0)
    {

#line 693
        Parts_file_0(this_2, depth_4, cls_2, _S85);

#line 692
    }

    return;
}


#line 343
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_11)
{

#line 343
    bool _S86;

    if(any(isnan(rad_0)))
    {

#line 345
        _S86 = true;

#line 345
    }
    else
    {

#line 345
        _S86 = any(isinf(rad_0));

#line 345
    }

#line 345
    if(_S86)
    {

#line 346
        return;
    }

#line 347
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S87 = kernelContext_11->lighting_0+o_0;

#line 348
    *_S87 = *_S87 + rad_0.x;
    float device* _S88 = kernelContext_11->lighting_0+(o_0 + 1U);

#line 349
    *_S88 = *_S88 + rad_0.y;
    float device* _S89 = kernelContext_11->lighting_0+(o_0 + 2U);

#line 350
    *_S89 = *_S89 + rad_0.z;
    return;
}


#line 404
void envCoords_0(float3 d_0, uint thread* i_2, uint thread* j_0, KernelContext_0 thread* kernelContext_12)
{
    uint w_2 = kernelContext_12->params_0[int(24)];
    uint h_1 = kernelContext_12->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_2 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_1)), h_1 - 1U);
    return;
}


#line 397
float3 envTexel_0(uint i_3, uint j_1, KernelContext_0 thread* kernelContext_13)
{
    uint o_1 = 3U * (j_1 * kernelContext_13->params_0[int(24)] + i_3);
    return float3(kernelContext_13->envPixels_0[o_1], kernelContext_13->envPixels_0[o_1 + 1U], kernelContext_13->envPixels_0[o_1 + 2U]);
}


#line 310
float lum_0(float3 c_3)
{

#line 310
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 448
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 450
    thread uint j_2;

#line 450
    envCoords_0(d_1, &i_4, &j_2, kernelContext_14);

#line 450
    float3 _S90 = envTexel_0(i_4, j_2, kernelContext_14);

    float _S91 = lum_0(_S90);

#line 452
    float _S92 = pf_0(26U, kernelContext_14);

#line 452
    return _S91 * _S92;
}


#line 423
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_15)
{
    uint w_3 = kernelContext_15->params_0[int(24)];
    uint h_2 = kernelContext_15->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S93 = h_2 - 1U;

#line 430
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_2) - 0.5f, 0.0f, float(_S93));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S94 = int(w_3);

#line 435
    int _S95 = i0_0 % _S94;

#line 435
    int _S96 = (_S95 + _S94) % _S94;

#line 435
    uint x0_0 = uint(_S96);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S93)));
    uint _S97 = min(y0_0 + 1U, _S93);

#line 438
    float3 _S98 = envTexel_0(x0_0, y0_0, kernelContext_15);

#line 438
    float3 _S99 = envTexel_0(x1_0, y0_0, kernelContext_15);

#line 438
    float3 _S100 = envTexel_0(x0_0, _S97, kernelContext_15);

#line 438
    float3 _S101 = envTexel_0(x1_0, _S97, kernelContext_15);

#line 443
    float3 _S102 = float3(tx_0) ;

#line 443
    return mix(mix(_S98, _S99, _S102), mix(_S100, _S101, _S102), float3(ty_0) );
}


#line 414
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_16)
{
    thread uint i_5;

#line 416
    thread uint j_3;

#line 416
    envCoords_0(d_3, &i_5, &j_3, kernelContext_16);

#line 416
    float3 _S103 = envTexel_0(i_5, j_3, kernelContext_16);

    return _S103;
}


#line 162
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 176
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_17)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_17->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_17->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 160
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_18)
{

#line 160
    uint _S104 = 3U * v_3;

#line 160
    return float3(kernelContext_18->positions_0[_S104], kernelContext_18->positions_0[_S104 + 1U], kernelContext_18->positions_0[_S104 + 2U]);
}


#line 185
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_3)
{
    return float3(dot(xf_1->r0_0.xyz, p_3) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_3) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_3) + xf_1->r2_0.w);
}


#line 479
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_19)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_19->texInfo_0[ti_0 + 1U], kernelContext_19->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_19->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_19->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_19->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 755
float opacityAt_0(uint instIdx_0, uint prim_0, float2 bary_0, KernelContext_0 thread* kernelContext_20)
{
    uint _S105 = instIdx_0 * 16U;

#line 757
    uint mi_0 = kernelContext_20->instances_0[_S105 + 2U] * 48U;
    float op_0 = kernelContext_20->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_20->materials_0[mi_0 + 23U]);

#line 759
    bool _S106;
    if(tex_1 > 0U)
    {

#line 760
        _S106 = op_0 > 0.0f;

#line 760
    }
    else
    {

#line 760
        _S106 = false;

#line 760
    }

#line 760
    float op_1;

#line 760
    if(_S106)
    {
        uint tri_0 = kernelContext_20->instances_0[_S105 + 1U] + 3U * prim_0;
        uint vo_0 = kernelContext_20->instances_0[_S105];
        float2 uv0_0 = float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[tri_0] + vo_0) + 1U]);
        uint _S107 = tri_0 + 1U;
        uint _S108 = tri_0 + 2U;

#line 766
        float3 _S109 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_0.x)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S107] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S107] + vo_0) + 1U]) - uv0_0) + float2(bary_0.y)  * (float2(kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S108] + vo_0)], kernelContext_20->uvs_0[8U * (kernelContext_20->indices_0[_S108] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_20);

#line 766
        op_1 = op_0 * _S109.x;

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


#line 66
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


#line 774 "shaders/include/pt_core.slang"
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_21)
{

#line 774
    bool _S110;

    if(!alphaCompiled_0)
    {

#line 776
        _S110 = true;

#line 776
    }
    else
    {

#line 776
        _S110 = kernelContext_21->params_0[int(81)] == 0U;

#line 776
    }

#line 776
    if(_S110)
    {
        thread RayDesc_0 ray_0;
        (&ray_0)->Origin_0 = o_2;
        (&ray_0)->Direction_0 = d_4;
        (&ray_0)->TMin_0 = 0.0f;
        (&ray_0)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_1;
        (&q_1)->reset({ (ray_0.Origin_0), (ray_0.Direction_0), (ray_0.TMin_0), (ray_0.TMax_0) }, (kernelContext_21->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 785
            bool _S111 = ((&q_1)->next());

#line 785
            if(_S111)
            {
            }
            else
            {

#line 785
                break;
            }

#line 785
        }
        uint _S112 = (_slang_committed_intersection_type_to_uint((&q_1)->get_committed_intersection_type()));

#line 786
        return _S112 == 1U;
    }

#line 786
    uint layer_0 = 0U;

#line 786
    float3 _S113 = o_2;

#line 786
    float _S114 = tmax_0;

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
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = _S113;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = _S114;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_21->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 797
            bool _S115 = ((&q_2)->next());

#line 797
            if(_S115)
            {
            }
            else
            {

#line 797
                break;
            }

#line 797
        }
        uint _S116 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 798
        if(_S116 != 1U)
        {

#line 799
            return false;
        }

#line 800
        uint _S117 = ((&q_2)->get_committed_instance_id());

#line 800
        uint _S118 = ((&q_2)->get_committed_primitive_id());

#line 800
        float2 _S119 = ((&q_2)->get_committed_triangle_barycentric_coord());

#line 800
        float _S120 = opacityAt_0(_S117, _S118, _S119, kernelContext_21);
        if(_S120 >= 1.0f)
        {

#line 802
            return true;
        }
        uint h_3 = (((((((as_type<uint>((_S113.x))) * 73856093U) ^ ((as_type<uint>((_S113.y))) * 19349663U)) ^ ((as_type<uint>((_S113.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_4 = (h_3 ^ (h_3 >> 16U)) * 2146121005U;

        uint h_5 = (h_4 ^ (h_4 >> 15U)) * 2221713035U;

        if((float((h_5 ^ (h_5 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S120)
        {

#line 811
            return true;
        }

#line 812
        float _S121 = ((&q_2)->get_committed_distance());

#line 812
        float adv_0 = _S121 + 9.9999997473787516e-05f;
        float3 _S122 = _S113 + d_4 * float3(adv_0) ;
        float _S123 = _S114 - adv_0;
        if(_S123 <= 0.0f)
        {

#line 816
            return false;
        }

#line 788
        layer_0 = layer_0 + 1U;

#line 788
        _S113 = _S122;

#line 788
        _S114 = _S123;

#line 788
    }

#line 818
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_4, float3 ng_0, float rayT_0)
{

    return p_4 + ng_0 * float3(max(max(max(abs(p_4.x), abs(p_4.y)), max(abs(p_4.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1494 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1494
    return pixel_4 * 80U + 56U;
}


#line 221
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_22)
{

#line 221
    uint _S124 = 3U * v_4;

#line 221
    return float3(kernelContext_22->vnormals_0[_S124], kernelContext_22->vnormals_0[_S124 + 1U], kernelContext_22->vnormals_0[_S124 + 2U]);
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
    float3 _S125 = xf_2->r1_0.xyz;

#line 195
    float3 _S126 = xf_2->r2_0.xyz;

#line 195
    float3 c0_1 = cross(_S125, _S126);
    float3 _S127 = xf_2->r0_0.xyz;

#line 196
    float s_3;

#line 196
    if((dot(_S127, c0_1)) < 0.0f)
    {

#line 196
        s_3 = -1.0f;

#line 196
    }
    else
    {

#line 196
        s_3 = 1.0f;

#line 196
    }
    thread NormalXform_0 nx_0;
    (&nx_0)->c0_0 = float3(s_3)  * c0_1;
    (&nx_0)->c1_0 = float3(s_3)  * cross(_S126, _S127);
    (&nx_0)->c2_0 = float3(s_3)  * cross(_S127, _S125);
    return nx_0;
}

float3 xformNormal_0(const NormalXform_0 thread* nx_1, float3 n_0)
{
    return float3(dot(nx_1->c0_0, n_0), dot(nx_1->c1_0, n_0), dot(nx_1->c2_0, n_0));
}


#line 11 "shaders/include/terminator.slang"
float3 terminatorLift_0(float3 d_5, float3 n_1)
{
    float l_0 = dot(n_1, n_1);
    if(l_0 < 9.99999968265522539e-21f)
    {

#line 15
        return float3(0.0f) ;
    }

#line 16
    float3 _S128 = n_1 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S128), 0.0f))  * _S128;
}

float3 shadingPointOffset_0(float3 p_5, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S129 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S130 = float3(b1_0) ;

#line 20
    float3 _S131 = float3(b2_0) ;

#line 20
    float s_4;



    if((dot(_S129 * n0_0 + _S130 * n1_0 + _S131 * n2_0, ng_1)) < 0.0f)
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
    return p_5 + _S129 * terminatorLift_0(p_5 - p0_0, float3(s_4)  * n0_0) + _S130 * terminatorLift_0(p_5 - p1_0, float3(s_4)  * n1_0) + _S131 * terminatorLift_0(p_5 - p2_0, float3(s_4)  * n2_0);
}


#line 72 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 324
uint emitMask_0(uint inst_0, KernelContext_0 thread* kernelContext_23)
{

#line 324
    return kernelContext_23->lights_0[kernelContext_23->params_0[int(5)] * 20U + 5888U + 2U * inst_0 + 1U];
}


#line 323
uint recvMask_0(uint inst_1, KernelContext_0 thread* kernelContext_24)
{

#line 323
    return kernelContext_24->lights_0[kernelContext_24->params_0[int(5)] * 20U + 5888U + 2U * inst_1];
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


#line 837
float3 unpackOct16_0(uint packed_3)
{
    float x_1 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_0 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S132 = 1.0f - abs(x_1) - abs(y_0);

#line 841
    thread float3 n_2 = float3(x_1, y_0, _S132);
    if(_S132 < 0.0f)
    {

#line 842
        float _S133;

        if((n_2.x) >= 0.0f)
        {

#line 844
            _S133 = 1.0f;

#line 844
        }
        else
        {

#line 844
            _S133 = -1.0f;

#line 844
        }

#line 844
        float _S134;

#line 844
        if((n_2.y) >= 0.0f)
        {

#line 844
            _S134 = 1.0f;

#line 844
        }
        else
        {

#line 844
            _S134 = -1.0f;

#line 844
        }
        n_2.xy = (float2(1.0f)  - abs(n_2.yx)) * float2(_S133, _S134);

#line 842
    }

#line 847
    return normalize(n_2);
}


#line 870
float lightTreeImportance_0(uint treeBase_0, uint nodeIdx_0, float3 p_6, float3 n_3, bool isTransmissive_0, KernelContext_0 thread* kernelContext_25)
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

#line 883
        return 0.0f;
    }

#line 883
    float3 _S135 = float3(0.5f) ;


    float r_2 = length(_S135 * (bmax_0 - bmin_0)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S135 * (bmin_0 + bmax_0) - p_6;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S136 = max(dist2_0, r_2 * r_2);



    bool _S137 = dist_0 > r_2;

#line 896
    float cosU_0;

#line 896
    float sinU_0;

#line 896
    if(_S137)
    {
        float _S138 = min(r_2 * invDist_0, 1.0f);

#line 898
        cosU_0 = sqrt(max(0.0f, 1.0f - _S138 * _S138));

#line 898
        sinU_0 = _S138;

#line 896
    }
    else
    {

#line 896
        cosU_0 = 0.0f;

#line 896
        sinU_0 = 1.0f;

#line 896
    }

#line 896
    bool _S139;

#line 903
    if(!isTransmissive_0)
    {

#line 903
        _S139 = _S137;

#line 903
    }
    else
    {

#line 903
        _S139 = false;

#line 903
    }

#line 903
    float cosIPrime_0;

#line 903
    if(_S139)
    {
        float cosI_0 = clamp(dot(n_3, ddir_0), -1.0f, 1.0f);
        if(cosI_0 < cosU_0)
        {

#line 906
            cosIPrime_0 = max(cosI_0 * cosU_0 + sqrt(max(0.0f, 1.0f - cosI_0 * cosI_0)) * sinU_0, 0.0f);

#line 906
        }
        else
        {

#line 906
            cosIPrime_0 = 1.0f;

#line 906
        }

#line 903
    }
    else
    {

#line 903
        cosIPrime_0 = 1.0f;

#line 903
    }

#line 912
    if(cosIPrime_0 <= 0.0f)
    {

#line 913
        return 0.0f;
    }

    if((flags_1 & 1U) == 0U)
    {

#line 916
        _S139 = _S137;

#line 916
    }
    else
    {

#line 916
        _S139 = false;

#line 916
    }

#line 916
    float emitFactor_0;

#line 916
    if(_S139)
    {

        if((flags_1 & 2U) != 0U)
        {

#line 919
            emitFactor_0 = clamp(abs(dot(axis_0, ddir_0)), 0.0f, 1.0f);

#line 919
        }
        else
        {

#line 919
            emitFactor_0 = clamp(- dot(axis_0, ddir_0), -1.0f, 1.0f);

#line 919
        }

#line 919
        float cosT1_0;

#line 919
        float sinT1_0;



        if(emitFactor_0 < cosU_0)
        {

            float cosT1_1 = clamp(emitFactor_0 * cosU_0 + sqrt(max(0.0f, 1.0f - emitFactor_0 * emitFactor_0)) * sinU_0, -1.0f, 1.0f);
            float _S140 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 927
            cosT1_0 = cosT1_1;

#line 927
            sinT1_0 = _S140;

#line 923
        }
        else
        {

#line 923
            cosT1_0 = 1.0f;

#line 923
            sinT1_0 = 0.0f;

#line 923
        }

#line 923
        float cosTPrime_0;

#line 930
        if(cosT1_0 < cosThetaO_0)
        {

#line 930
            cosTPrime_0 = clamp(cosT1_0 * cosThetaO_0 + sinT1_0 * sinThetaO_0, -1.0f, 1.0f);

#line 930
        }
        else
        {

#line 930
            cosTPrime_0 = 1.0f;

#line 930
        }

        if(cosTPrime_0 <= cosThetaE_0)
        {

#line 933
            return 0.0f;
        }

#line 933
        emitFactor_0 = max(cosTPrime_0, 9.9999997473787516e-05f);

#line 916
    }
    else
    {

#line 916
        emitFactor_0 = 1.0f;

#line 916
    }

#line 936
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S136;
}


#line 980
float lightTreePdf_0(uint triIdx_0, float3 p_7, float3 n_4, bool isTransmissive_1, KernelContext_0 thread* kernelContext_26)
{
    uint emitterCount_0 = kernelContext_26->params_0[int(23)];
    uint treeNodes_0 = kernelContext_26->params_0[int(111)];

#line 983
    bool _S141;
    if(treeNodes_0 == 0U)
    {

#line 984
        _S141 = true;

#line 984
    }
    else
    {

#line 984
        _S141 = triIdx_0 >= emitterCount_0;

#line 984
    }

#line 984
    if(_S141)
    {

#line 985
        return 0.0f;
    }

#line 986
    uint treeBase_1 = 2U * emitterCount_0;

    uint _S142 = (as_type<uint>((kernelContext_26->emitCdf_0[treeBase_1 + treeNodes_0 * 16U + triIdx_0])));

#line 988
    uint node_0 = 0U;

#line 988
    uint step_0 = 0U;

#line 988
    float pdf_0 = 1.0f;

#line 988
    uint trail_0 = _S142;


    for(;;)
    {

#line 991
        if(step_0 < 34U)
        {
        }
        else
        {

#line 991
            break;
        }
        uint o_4 = treeBase_1 + node_0 * 16U;
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_26->emitCdf_0[o_4 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 996
            return pdf_0;
        }

#line 997
        uint left_0 = (as_type<uint>((kernelContext_26->emitCdf_0[o_4 + 12U])));

#line 997
        float _S143 = lightTreeImportance_0(treeBase_1, left_0, p_7, n_4, isTransmissive_1, kernelContext_26);

#line 997
        float _S144 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_7, n_4, isTransmissive_1, kernelContext_26);



        float sum_0 = _S143 + _S144;
        if(sum_0 <= 0.0f)
        {

#line 1003
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_1 = pdf_0 * (_S144 / sum_0);

#line 1008
            node_0 = rightOrLeaf_0;

#line 1008
            pdf_0 = pdf_1;

#line 1006
        }
        else
        {

#line 1013
            float pdf_2 = pdf_0 * (_S143 / sum_0);

#line 1013
            node_0 = left_0;

#line 1013
            pdf_0 = pdf_2;

#line 1006
        }

#line 991
        step_0 = step_0 + 1U;

#line 991
        trail_0 = trail_1;

#line 991
    }

#line 1017
    return 0.0f;
}


#line 1035
float3 spectralWeight_0(float u_1)
{
    float lam_0 = 660.0f - 220.0f * u_1;
    float dr_0 = (lam_0 - 615.0f) / 42.0f;
    float dv_0 = (lam_0 - 445.0f) / 16.0f;
    float dg_0 = (lam_0 - 540.0f) / 42.0f;
    float db_0 = (lam_0 - 465.0f) / 40.0f;



    return float3((exp(-0.5f * dr_0 * dr_0) + 0.059999998658895493f * exp(-0.5f * dv_0 * dv_0)) * 2.3958141803741455f, exp(-0.5f * dg_0 * dg_0) * 2.1124515533447266f, exp(-0.5f * db_0 * db_0) * 2.9892928600311279f);
}



float dispersiveIor_0(float ior_0, float dispersion_0, float u_2)
{
    float lam_1 = 660.0f - 220.0f * u_2;


    return max(ior_0 + (ior_0 - 1.0f) * 0.05000000074505806f * dispersion_0 * ((1.0f / (lam_1 * lam_1) - 3.35317099597887136e-06f) / 1.91029403140419163e-06f), 1.0f);
}


#line 279
void basis_0(float3 n_5, float3 thread* t_0, float3 thread* b_0)
{

#line 279
    float3 a_1;

    if((abs(n_5.x)) > 0.89999997615814209f)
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
    float3 _S145 = normalize(cross(n_5, a_1));

#line 282
    *b_0 = _S145;
    *t_0 = cross(_S145, n_5);
    return;
}


#line 266
float fresnelDielectric_0(float cosi_0, float eta_0)
{
    float s2_0 = (1.0f - cosi_0 * cosi_0) / (eta_0 * eta_0);
    if(s2_0 >= 1.0f)
    {

#line 270
        return 1.0f;
    }

#line 271
    float cost_0 = sqrt(1.0f - s2_0);
    float _S146 = eta_0 * cost_0;

#line 272
    float rs_0 = (cosi_0 - _S146) / (cosi_0 + _S146);
    float _S147 = eta_0 * cosi_0;

#line 273
    float rp_0 = (_S147 - cost_0) / (_S147 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 321
float albedoAt_0(uint i_6, KernelContext_0 thread* kernelContext_27)
{

#line 321
    return (as_type<float>((kernelContext_27->lights_0[kernelContext_27->params_0[int(5)] * 20U + i_6])));
}


#line 522
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_28)
{
    float x_2 = saturate(cosO_0) * 31.0f;
    float y_1 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S148 = min(uint(x_2), 30U);
    uint _S149 = min(uint(y_1), 30U);
    float fx_1 = x_2 - float(_S148);
    float fy_1 = y_1 - float(_S149);
    uint _S150 = _S149 * 32U + _S148;

#line 530
    float _S151 = albedoAt_0(_S150, kernelContext_28);

#line 530
    float _S152 = albedoAt_0(_S150 + 1U, kernelContext_28);

#line 530
    float a_2 = mix(_S151, _S152, fx_1);
    uint _S153 = (_S149 + 1U) * 32U + _S148;

#line 531
    float _S154 = albedoAt_0(_S153, kernelContext_28);

#line 531
    float _S155 = albedoAt_0(_S153 + 1U, kernelContext_28);
    return mix(a_2, mix(_S154, _S155, fx_1), fy_1);
}


#line 549
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_1, bool outside_0, KernelContext_0 thread* kernelContext_29)
{
    float x_3 = saturate(cosO_1) * 15.0f;
    float y_2 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_1 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S156 = min(uint(x_3), 14U);
    uint _S157 = min(uint(y_2), 14U);
    uint z0_0 = uint(z_0);
    float _S158 = x_3 - float(_S156);
    float _S159 = y_2 - float(_S157);
    float fz_0 = z_0 - float(z0_0);

#line 559
    uint k_0;
    if(outside_0)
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
    uint _S160 = k_0 * 16U * 16U;
    thread array<float, int(2)> c_4;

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

        uint _S161 = 1280U + (_S160 + ((z0_0 + k_0) * 16U + _S157) * 16U + _S156);

#line 565
        float _S162 = albedoAt_0(_S161, kernelContext_29);

#line 565
        float _S163 = albedoAt_0(_S161 + 1U, kernelContext_29);

#line 565
        float a_3 = mix(_S162, _S163, _S158);
        uint _S164 = _S161 + 16U;

#line 566
        float _S165 = albedoAt_0(_S164, kernelContext_29);

#line 566
        float _S166 = albedoAt_0(_S164 + 1U, kernelContext_29);
        c_4[k_0] = mix(a_3, mix(_S165, _S166, _S158), _S159);

#line 562
        k_0 = k_0 + 1U;

#line 562
    }

#line 569
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_3, KernelContext_0 thread* kernelContext_30)
{
    float x_4 = saturate(cosO_2) * 15.0f;
    float y_3 = saturate(r_3) * 15.0f;
    uint _S167 = min(uint(x_4), 14U);
    uint _S168 = min(uint(y_3), 14U);
    float fx_2 = x_4 - float(_S167);
    float fy_2 = y_3 - float(_S168);
    uint _S169 = 1024U + _S168 * 16U + _S167;

#line 581
    float _S170 = albedoAt_0(_S169, kernelContext_30);

#line 581
    float _S171 = albedoAt_0(_S169 + 1U, kernelContext_30);

#line 581
    float a_4 = mix(_S170, _S171, fx_2);
    uint _S172 = 1024U + (_S168 + 1U) * 16U + _S167;

#line 582
    float _S173 = albedoAt_0(_S172, kernelContext_30);

#line 582
    float _S174 = albedoAt_0(_S172 + 1U, kernelContext_30);
    return mix(a_4, mix(_S173, _S174, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S175 = rgb_0.x;

#line 58
    float _S176 = rgb_0.y;

#line 58
    float _S177 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S175 - 0.014611000195145607f * _S176 + 0.039239998906850815f * _S177, -0.17695799469947815f * _S175 + 1.2392250299453735f * _S176 - 0.0622670017182827f * _S177, 0.048197001218795776f * _S175 - 0.034299999475479126f * _S176 + 0.98610299825668335f * _S177), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S178 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S178;
    float _S179 = n1_1 * cos1_0;

#line 110
    float _S180 = n2_1 * _S178;

#line 110
    *rs_1 = (_S179 - _S180) / max(_S179 + _S180, 9.99999997475242708e-07f);
    float _S181 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S181 - n1_1 * *cos2_0) / max(_S181 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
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
    float _S182 = lam_3 - 442.0f;

#line 22
    float _S183;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S183 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S183 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S182 * _S183;
    float _S184 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S183 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S183 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S184 * _S183;
    float _S185 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S183 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S183 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S185 * _S183;
    float x_5 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S186 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S183 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S183 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S186 * _S183;
    float _S187 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S183 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S183 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S187 * _S183;
    float y_4 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S188 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S183 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S183 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S188 * _S183;
    float _S189 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S183 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S183 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S189 * _S183;

    return float3(x_5, y_4, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S190 = xyz_0.x;

#line 43
    float _S191 = xyz_0.y;

#line 43
    float _S192 = xyz_0.z;



    return float3(3.2404541969299316f * _S190 - 1.5371384620666504f * _S191 - 0.49853140115737915f * _S192, -0.96926599740982056f * _S190 + 1.8760107755661011f * _S191 + 0.041556000709533691f * _S192, 0.055643398314714432f * _S190 - 0.20402589440345764f * _S191 + 1.057225227355957f * _S192) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_2, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_1, float3 albedo_0)
{

#line 177
    float3 _S193 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S193;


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


#line 223 "shaders/include/pt_core.slang"
float3 cosineLocal_0(float u1_1, float u2_1)
{
    float r_4 = sqrt(u1_1);
    float phi_0 = 6.2831854820251465f * u2_1;
    return float3(r_4 * cos(phi_0), r_4 * sin(phi_0), sqrt(max(0.0f, 1.0f - u1_1)));
}


#line 209
float3 transformPoint_0(uint base_1, float3 p_8, KernelContext_0 thread* kernelContext_31)
{

#line 209
    InstXform_0 _S194 = loadInstXform_0(base_1, kernelContext_31);

#line 209
    thread InstXform_0 _S195 = _S194;

#line 209
    float3 _S196 = xformPoint_0(&_S195, p_8);

    return _S196;
}


#line 1270
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_32)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_32->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_32->instances_0[inst_2];
    uint _S197 = inst_2 + 4U;

#line 1275
    float3 _S198 = vertexPos_0(kernelContext_32->indices_0[tri_1] + vo_1, kernelContext_32);

#line 1275
    float3 _S199 = transformPoint_0(_S197, _S198, kernelContext_32);

#line 1275
    float3 _S200 = vertexPos_0(kernelContext_32->indices_0[tri_1 + 1U] + vo_1, kernelContext_32);

#line 1275
    float3 _S201 = transformPoint_0(_S197, _S200, kernelContext_32);

#line 1275
    float3 _S202 = vertexPos_0(kernelContext_32->indices_0[tri_1 + 2U] + vo_1, kernelContext_32);

#line 1275
    float3 _S203 = transformPoint_0(_S197, _S202, kernelContext_32);


    float3 c_5 = cross(_S201 - _S199, _S203 - _S199);
    float l2_0 = dot(c_5, c_5);

#line 1279
    float3 _S204;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1280
        _S204 = c_5 * float3(rsqrt(l2_0)) ;

#line 1280
    }
    else
    {

#line 1280
        _S204 = float3(0.0f, 1.0f, 0.0f);

#line 1280
    }

#line 1280
    return _S204;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_33)
{

#line 1298
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1301
    uint hop_0 = 0U;

#line 1301
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1302
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1302
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1306
            return false;
        }

#line 1307
        thread RayDesc_0 r_5;
        (&r_5)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_5)->Direction_0 = rd_0;
        (&r_5)->TMin_0 = 0.0f;
        (&r_5)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_5.Origin_0), (r_5.Direction_0), (r_5.TMin_0), (r_5.TMax_0) }, (kernelContext_33->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1314
            bool _S205 = ((&q_3)->next());

#line 1314
            if(_S205)
            {
            }
            else
            {

#line 1314
                break;
            }

#line 1314
        }
        uint _S206 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1315
        if(_S206 != 1U)
        {

#line 1316
            return false;
        }

#line 1317
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S207 = ((&q_3)->get_committed_instance_id());

#line 1318
        if(_S207 == targetInst_0)
        {
            uint prim_1 = ((&q_3)->get_committed_primitive_id());

#line 1320
            float3 _S208 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_33);

            if((dot(rd_0, _S208)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S208;
                *exitPrim_0 = prim_1;
                float2 _S209 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1327
                *exitBary_0 = _S209;
                return true;
            }

#line 1318
        }

#line 1331
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1302
        hop_0 = hop_0 + 1U;

#line 1302
        walked_0 = walked_1;

#line 1302
    }

#line 1333
    return false;
}


#line 216
float3 transformNormal_0(uint base_2, float3 n_6, KernelContext_0 thread* kernelContext_34)
{

#line 216
    InstXform_0 _S210 = loadInstXform_0(base_2, kernelContext_34);

#line 216
    thread InstXform_0 _S211 = _S210;

#line 216
    NormalXform_0 _S212 = makeNormalXform_0(&_S211);

#line 216
    thread NormalXform_0 _S213 = _S212;

#line 216
    float3 _S214 = xformNormal_0(&_S213, n_6);

    return _S214;
}


#line 1338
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

#line 1348
    float3 _S215 = vertexNormal_0(i0_1, kernelContext_35);
    float3 _S216 = float3(b0_0)  * _S215;

#line 1349
    float3 _S217 = vertexNormal_0(i1_0, kernelContext_35);

#line 1349
    float3 _S218 = _S216 + float3(b1_1)  * _S217;

#line 1349
    float3 _S219 = vertexNormal_0(i2_0, kernelContext_35);

#line 1349
    float3 nsObj_0 = _S218 + float3(b2_1)  * _S219;

#line 1349
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1351
        float3 _S220 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_35);

        float3 ns_1 = normalize(_S220);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1354
            ns_0 = - ns_1;

#line 1354
        }
        else
        {

#line 1354
            ns_0 = ns_1;

#line 1354
        }

#line 1351
    }
    else
    {

#line 1351
        ns_0 = ngOut_0;

#line 1351
    }

#line 1357
    uint mi_1 = kernelContext_35->instances_0[inst_3 + 2U] * 48U;
    uint texNm_0 = uint(kernelContext_35->materials_0[mi_1 + 13U]);

#line 1358
    bool _S221;
    if(texNm_0 > 0U)
    {

#line 1359
        _S221 = bumpWeight_0 > 0.0099999997764825821f;

#line 1359
    }
    else
    {

#line 1359
        _S221 = false;

#line 1359
    }

#line 1359
    if(_S221)
    {
        uint _S222 = inst_3 + 4U;

#line 1361
        float3 _S223 = vertexPos_0(i0_1, kernelContext_35);

#line 1361
        float3 _S224 = transformPoint_0(_S222, _S223, kernelContext_35);

#line 1361
        float3 _S225 = vertexPos_0(i1_0, kernelContext_35);

#line 1361
        float3 _S226 = transformPoint_0(_S222, _S225, kernelContext_35);

#line 1361
        float3 _S227 = vertexPos_0(i2_0, kernelContext_35);

#line 1361
        float3 _S228 = transformPoint_0(_S222, _S227, kernelContext_35);


        float3 e1_0 = _S226 - _S224;
        float3 e2_0 = _S228 - _S224;
        uint _S229 = 8U * i0_1;

#line 1366
        float2 uv0_1 = float2(kernelContext_35->uvs_0[_S229], kernelContext_35->uvs_0[_S229 + 1U]);
        uint _S230 = 8U * i1_0;
        uint _S231 = 8U * i2_0;
        float2 _S232 = float2(kernelContext_35->uvs_0[_S230], kernelContext_35->uvs_0[_S230 + 1U]) - uv0_1;

#line 1369
        float2 _S233 = float2(kernelContext_35->uvs_0[_S231], kernelContext_35->uvs_0[_S231 + 1U]) - uv0_1;

#line 1369
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S232 + float2(b2_1)  * _S233;


        float _S234 = _S232.x;

#line 1372
        float _S235 = _S233.y;

#line 1372
        float _S236 = _S233.x;

#line 1372
        float _S237 = _S232.y;

#line 1372
        float det_0 = _S234 * _S235 - _S236 * _S237;

#line 1372
        float3 _S238 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S235)  - e2_0 * float3(_S237) ) / _S238;
        float3 dPdv_0 = (e2_0 * float3(_S234)  - e1_0 * float3(_S236) ) / _S238;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1376
            _S221 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1376
        }
        else
        {

#line 1376
            _S221 = false;

#line 1376
        }

#line 1376
        if(_S221)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1379
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1380
                bt_1 = - bt_0;

#line 1380
            }
            else
            {

#line 1380
                bt_1 = bt_0;

#line 1380
            }

#line 1380
            float3 _S239 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_35);

            float3 nt_0 = _S239 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_35->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1383
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1376
        }

#line 1359
    }

#line 1387
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1387
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1387
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_36)
{

#line 1407
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S240 = float3(1.0f) ;

#line 1410
    *rwThr_0 = _S240;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1411
    float3 _S241 = float3(1.0f) ;

    float3 sssAlpha_0 = _S241 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S242 = float3(9.9999997473787516e-05f) ;
    float3 _S243 = _S241 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S240 - sssAlpha_0), _S242)), float3(0.18000000715255737f) , _S240), _S242);


    float _S244 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S245 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S246 = - ngIn_0;

#line 1424
    thread float3 tIn_0;

#line 1424
    thread float3 bIn_0;
    basis_0(_S246, &tIn_0, &bIn_0);
    float _S247 = Rng_next_0(rng_2);

#line 1426
    float _S248 = Rng_next_0(rng_2);

#line 1426
    float3 dLoc_0 = cosineLocal_0(_S247, _S248);

#line 1426
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S246);

#line 1426
    uint step_1 = 0U;

#line 1426
    float3 pos_0 = _S245;


    for(;;)
    {

#line 1429
        if(step_1 < 48U)
        {
        }
        else
        {

#line 1429
            break;
        }
        float3 _S249 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S249.x + _S249.y + _S249.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1434
            return false;
        }

#line 1435
        float3 cpdf_0 = _S249 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S250 = cpdf_0.x;

#line 1437
        uint ch_0;

#line 1437
        if(uc_0 < _S250)
        {

#line 1437
            ch_0 = 0U;

#line 1437
        }
        else
        {

#line 1437
            if(uc_0 < (_S250 + cpdf_0.y))
            {

#line 1437
                ch_0 = 1U;

#line 1437
            }
            else
            {

#line 1437
                ch_0 = 2U;

#line 1437
            }

#line 1437
        }

        float _S251 = Rng_next_0(rng_2);

#line 1439
        float tStep_0 = - log(max(1.0f - _S251, 9.99999997475242708e-07f)) / _S243[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1444
        bool _S252 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_36);
        if(_S252)
        {
            float3 tr_0 = exp(- _S243 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1450
                return false;
            }

#line 1451
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1453
            float3 _S253 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S244, kernelContext_36);
            *nExitShade_0 = _S253;
            return true;
        }

#line 1455
        float3 _S254 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S254;
        float3 tr_1 = exp(- _S243 * _S254);
        float pdfScat_0 = dot(cpdf_0, _S243 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1462
            return false;
        }

#line 1463
        *rwThr_0 = *rwThr_0 * (_S243 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S255 = Rng_next_0(rng_2);

#line 1466
        float cosT_0 = 1.0f - 2.0f * _S255;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S256 = Rng_next_0(rng_2);

#line 1468
        float phi_1 = 6.2831854820251465f * _S256;
        float3 _S257 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_1 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S258 = Rng_next_0(rng_2);

#line 1475
            if(_S258 > pr_0)
            {

#line 1476
                return false;
            }

#line 1477
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1472
        }

#line 1429
        uint _S259 = step_1 + 1U;

#line 1429
        rd_1 = _S257;

#line 1429
        step_1 = _S259;

#line 1429
        pos_0 = pos_1;

#line 1429
    }

#line 1480
    return false;
}


#line 63
constant bool fc_nrcCompiled_0 [[function_constant(1)]];
constant bool nrcCompiled_0 = is_function_constant_defined(fc_nrcCompiled_0) ? fc_nrcCompiled_0 : true;

#line 152
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_37)
{
    uint w_4 = kernelContext_37->params_0[int(0)];
    uint _S260 = pixel_5 / w_4;

#line 155
    uint _S261 = _S260 * 32U / kernelContext_37->params_0[int(1)];

#line 155
    uint _S262 = _S261 * 32U;

#line 155
    uint _S263 = pixel_5 % w_4;

#line 155
    uint _S264 = _S263 * 32U / w_4;

#line 155
    uint tile_0 = _S262 + _S264;
    return ((kernelContext_37->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1496
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1496
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1766
void restirGbuffer_0(uint pixel_6, float3 p_9, float3 n_7, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_38)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_38->params_0[int(6)] & 1U);
    *(kernelContext_38->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_38->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_38->restir_0+(co_1 + 8U)) = p_9.x;
    *(kernelContext_38->restir_0+(co_1 + 9U)) = p_9.y;
    *(kernelContext_38->restir_0+(co_1 + 10U)) = p_9.z;
    *(kernelContext_38->restir_0+(co_1 + 11U)) = n_7.x;
    *(kernelContext_38->restir_0+(co_1 + 12U)) = n_7.y;
    *(kernelContext_38->restir_0+(co_1 + 13U)) = n_7.z;
    *(kernelContext_38->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_38->restir_0+(co_1 + 15U)) = pHitT_0;
    return;
}


#line 1519
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S265 = Rng_next_0(rng_3);

#line 1527
    float angle_0 = _S265 * 6.2831854820251465f;
    float _S266 = Rng_next_0(rng_3);

#line 1528
    float rad_1 = sqrt(_S266) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1530
    bool _S267;
    if((*dx_0) != int(0))
    {

#line 1531
        _S267 = true;

#line 1531
    }
    else
    {

#line 1531
        _S267 = (*dy_0) != int(0);

#line 1531
    }

#line 1531
    return _S267;
}


#line 1499
bool restirCompatible_0(uint ro_1, float3 p_10, float3 n_8, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_39)
{
    if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1502
        return false;
    }
    if((dot(float3(*(kernelContext_39->restir_0+(ro_1 + 11U)), *(kernelContext_39->restir_0+(ro_1 + 12U)), *(kernelContext_39->restir_0+(ro_1 + 13U))), n_8)) < 0.89999997615814209f)
    {

#line 1505
        return false;
    }

#line 1506
    if((abs(*(kernelContext_39->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1507
        return false;
    }

#line 1508
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_39->restir_0+(ro_1 + 15U));

#line 1510
        bool _S268;

        if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1512
            _S268 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1512
        }
        else
        {

#line 1512
            _S268 = false;

#line 1512
        }

#line 1511
        return _S268;
    }


    return (length(float3(*(kernelContext_39->restir_0+(ro_1 + 8U)), *(kernelContext_39->restir_0+(ro_1 + 9U)), *(kernelContext_39->restir_0+(ro_1 + 10U))) - p_10)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 250
float DAniso_0(float3 h_6, float ax_0, float ay_0)
{
    float hx_0 = h_6.x / ax_0;
    float hy_0 = h_6.y / ay_0;
    float _S269 = h_6.z;

#line 254
    float d_6 = hx_0 * hx_0 + hy_0 * hy_0 + _S269 * _S269;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_6 * d_6);
}


#line 237
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S270 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S271 = v_5.x;

#line 240
    float _S272 = v_5.y;

#line 240
    return 2.0f * _S270 / (_S270 + sqrt(ax_1 * ax_1 * _S271 * _S271 + ay_1 * ay_1 * _S272 * _S272 + _S270 * _S270));
}

float D_0(float hz_0, float alpha_3)
{
    float a2_0 = alpha_3 * alpha_3;
    float d_7 = hz_0 * hz_0 * (a2_0 - 1.0f) + 1.0f;
    return a2_0 / (3.1415927410125732f * d_7 * d_7);
}


#line 230
float G1_0(float cosT_1, float alpha_4)
{
    float c2_1 = cosT_1 * cosT_1;

    return 2.0f / (1.0f + sqrt(1.0f + alpha_4 * alpha_4 * ((1.0f - c2_1) / max(c2_1, 9.99999993922529029e-09f))));
}


#line 258
float3 schlick_0(float3 f0_0, float c_6)
{
    float m_0 = 1.0f - saturate(c_6);
    float m2_0 = m_0 * m_0;
    return f0_0 + (float3(1.0f)  - f0_0) * float3((m2_0 * m2_0 * m_0)) ;
}


#line 489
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


#line 539
float3 multiscatterFactor_0(const Surface_0 thread* s_5, float cosO_3, KernelContext_0 thread* kernelContext_40)
{
    if(kernelContext_40->params_0[int(29)] == 0U)
    {

#line 542
        return float3(1.0f) ;
    }

#line 542
    float3 _S273 = s_5->albedo_2;

#line 542
    float _S274 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_5->alphaX_0 * s_5->alphaX_0 + s_5->alphaY_0 * s_5->alphaY_0)), kernelContext_40);

    return float3(1.0f)  + _S273 * float3((1.0f / max(_S274, 0.05000000074505806f) - 1.0f)) ;
}


#line 588
float sheenCore_0(float woz_0, float wiz_0, float hz_1, float alpha_6)
{



    return (2.0f + 1.0f / alpha_6) * pow(sqrt(max(1.0f - hz_1 * hz_1, 0.0f)), 1.0f / alpha_6) / 6.2831854820251465f * (1.0f / (4.0f * (wiz_0 + woz_0 - wiz_0 * woz_0))) * wiz_0;
}


#line 514
struct Lobes_0
{
    float3 diffuse_0;
    float3 specular_1;
};


#line 598
Lobes_0 evalLobes_0(const Surface_0 thread* s_6, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_41)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S275 = max(dot(woL_0, hh_0), 0.0f);

#line 601
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 604
        core_0 = DAniso_0(hh_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(woL_0, s_6->alphaX_0, s_6->alphaY_0) * G1Aniso_0(wiL_0, s_6->alphaX_0, s_6->alphaY_0) / (4.0f * woL_0.z);

#line 604
    }
    else
    {

#line 605
        float _S276 = woL_0.z;

#line 605
        core_0 = D_0(hh_0.z, s_6->alpha_5) * G1_0(_S276, s_6->alpha_5) * G1_0(wiL_0.z, s_6->alpha_5) / (4.0f * _S276);

#line 604
    }

#line 604
    float t_1;

    if(transmissionCompiled_0)
    {

#line 606
        t_1 = s_6->transmission_1;

#line 606
    }
    else
    {

#line 606
        t_1 = 0.0f;

#line 606
    }

#line 606
    float3 _S277 = s_6->albedo_2;
    float3 fMetal_0 = schlick_0(s_6->albedo_2, _S275);

#line 607
    float _S278 = s_6->ior_2;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S275, s_6->ior_2)) ;

#line 608
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 609
        fDielTrans_0 = float3(fresnelDielectric_0(_S275, s_6->eta_2)) ;

#line 609
    }
    else
    {

#line 609
        fDielTrans_0 = fDielOpaque_0;

#line 609
    }

#line 609
    bool _S279;
    if(layeredBsdfCompiled_0)
    {

#line 610
        _S279 = (s_6->iridescence_0) > 0.0f;

#line 610
    }
    else
    {

#line 610
        _S279 = false;

#line 610
    }

#line 610
    float3 fMetal_1;

#line 610
    float3 fDielOpaque_1;

#line 610
    if(_S279)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S275, s_6->iridescenceIor_0, s_6->iridescenceThickness_0, _S278, s_6->metallic_2, _S277);
        float3 _S280 = float3(s_6->iridescence_0) ;
        float3 _S281 = mix(fDielOpaque_0, fIrid_0, _S280);
        float3 _S282 = mix(fDielTrans_0, fIrid_0, _S280);

#line 615
        fMetal_1 = mix(fMetal_0, fIrid_0, _S280);

#line 615
        fDielTrans_0 = _S282;

#line 615
        fDielOpaque_1 = _S281;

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
    float _S283 = s_6->metallic_2;
    float3 _S284 = float3(s_6->metallic_2)  * fMetal_1;

#line 618
    float _S285 = woL_0.z;

#line 618
    float3 _S286 = multiscatterFactor_0(s_6, _S285, kernelContext_41);
    float _S287 = 1.0f - _S283;

#line 619
    float _S288 = 1.0f - t_1;

#line 618
    (&l_1)->specular_1 = _S284 * _S286 * float3(core_0)  + float3(_S287)  * (float3(t_1)  * fDielTrans_0 * float3(s_6->tComp_0)  + float3(_S288)  * fDielOpaque_1) * float3(core_0) ;

    float _S289 = wiL_0.z;

#line 620
    (&l_1)->diffuse_0 = float3((_S287 * _S288 * (1.0f - s_6->fSelEval_0)))  * _S277 * float3((_S289 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 622
        _S279 = (s_6->sheenP_0) > 0.0f;

#line 622
    }
    else
    {

#line 622
        _S279 = false;

#line 622
    }

#line 622
    if(_S279)
    {

#line 622
        float3 _S290 = float3((1.0f - s_6->sheenP_0)) ;

        (&l_1)->specular_1 = _S290 * (&l_1)->specular_1 + s_6->sheenColor_0 * float3(sheenCore_0(_S285, _S289, hh_0.z, s_6->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S290;

#line 622
    }

#line 627
    if(layeredBsdfCompiled_0)
    {

#line 627
        _S279 = (s_6->coat_0) > 0.0f;

#line 627
    }
    else
    {

#line 627
        _S279 = false;

#line 627
    }

#line 627
    if(_S279)
    {

#line 627
        float3 _S291 = float3((1.0f - s_6->coatAtten_0)) ;



        (&l_1)->specular_1 = _S291 * (&l_1)->specular_1 + float3((s_6->coat_0 * fresnelDielectric_0(_S275, 1.5f) * (D_0(hh_0.z, s_6->coatAlpha_0) * G1_0(_S285, s_6->coatAlpha_0) * G1_0(_S289, s_6->coatAlpha_0) / (4.0f * _S285)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S291;

#line 627
    }

#line 634
    return l_1;
}


#line 670
float3 evalReflective_0(const Surface_0 thread* s_7, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_42)
{

#line 670
    Lobes_0 _S292 = evalLobes_0(s_7, woL_1, wiL_1, kernelContext_42);


    return _S292.specular_1 + _S292.diffuse_0;
}


#line 1785
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_11, float3 n_9, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_43)
{
    uint w_5 = kernelContext_43->params_0[int(0)];
    uint _S293 = kernelContext_43->params_0[int(6)] & 1U;
    float _S294 = float(max(kernelContext_43->params_0[int(38)], 1U));



    float3 _S295 = float3(0.0f) ;

#line 1793
    bool hasHistory_0;



    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1797
        hasHistory_0 = true;

#line 1797
    }
    else
    {

#line 1797
        hasHistory_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1797
    }

#line 1797
    uint k_2;

#line 1797
    float pSel_0;

#line 1797
    float mTotal_0;

#line 1797
    float wsum_0;

#line 1797
    float3 cSel_0;

#line 1797
    float3 xSel_0;

#line 1797
    float3 nSel_0;

#line 1797
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1798
        bool crossFrame_0;

        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1800
            crossFrame_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1800
        }
        else
        {

#line 1800
            crossFrame_0 = false;

#line 1800
        }
        uint _S296 = pixel_7 % w_5;

#line 1801
        int nx_2 = int(_S296);
        uint _S297 = pixel_7 / w_5;

#line 1802
        int ny_0 = int(_S297);

#line 1802
        uint _S298;

        if(crossFrame_0)
        {

#line 1804
            _S298 = 0U;

#line 1804
        }
        else
        {

#line 1804
            _S298 = kernelContext_43->params_0[int(85)];

#line 1804
        }
        int _S299 = int(kernelContext_43->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1808
        pSel_0 = 0.0f;

#line 1808
        cSel_0 = _S295;

#line 1808
        xSel_0 = _S295;

#line 1808
        nSel_0 = _S295;

#line 1808
        lSel_0 = _S295;

#line 1808
        k_2 = 0U;

#line 1808
        mTotal_0 = 0.0f;

#line 1808
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1809
            if(k_2 < (1U + _S298))
            {
            }
            else
            {

#line 1809
                break;
            }

#line 1809
            bool _S300;

#line 1809
            bool _S301;

#line 1809
            int ny_1;

#line 1809
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1815
                thread int dy_1;
                bool _S302 = sampleDiskOffset_0(_S299, &nrng_0, &dx_1, &dy_1);

#line 1816
                if(!_S302)
                {

#line 1817
                    k_2 = k_2 + 1U;

#line 1809
                    continue;
                }

#line 1818
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1820
                    hasHistory_0 = true;

#line 1820
                }
                else
                {

#line 1820
                    hasHistory_0 = ny_2 < int(0);

#line 1820
                }

#line 1820
                if(hasHistory_0)
                {

#line 1820
                    _S300 = true;

#line 1820
                }
                else
                {

#line 1820
                    _S300 = nx_4 >= int(w_5);

#line 1820
                }

#line 1820
                if(_S300)
                {

#line 1820
                    _S301 = true;

#line 1820
                }
                else
                {

#line 1820
                    _S301 = ny_2 >= int(kernelContext_43->params_0[int(1)]);

#line 1820
                }

#line 1820
                if(_S301)
                {

#line 1821
                    k_2 = k_2 + 1U;

#line 1809
                    continue;
                }

#line 1809
                ny_1 = ny_2;

#line 1809
                nx_3 = nx_4;



            }
            else
            {

#line 1813
                ny_1 = ny_0;

#line 1813
                nx_3 = nx_2;

#line 1813
            }

#line 1823
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_3), _S293 ^ 1U);

#line 1823
            float _S303 = surf_0->alpha_5;
            if(crossFrame_0)
            {

#line 1824
                hasHistory_0 = k_2 == 0U;

#line 1824
            }
            else
            {

#line 1824
                hasHistory_0 = false;

#line 1824
            }

#line 1824
            bool _S304 = restirCompatible_0(ro_2, p_11, n_9, pHitT_2, _S303, objMat_2, hasHistory_0, kernelContext_43);

#line 1824
            if(!_S304)
            {

#line 1825
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1826
            float _S305 = min(*(kernelContext_43->restir_0+(ro_2 + 26U)), _S294);
            if(_S305 <= 0.0f)
            {

#line 1828
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1829
            float mTotal_1 = mTotal_0 + _S305;
            if((as_type<uint>((*(kernelContext_43->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1830
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1832
            float3 pq_0 = float3(*(kernelContext_43->restir_0+(ro_2 + 8U)), *(kernelContext_43->restir_0+(ro_2 + 9U)), *(kernelContext_43->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_43->restir_0+(ro_2 + 16U)), *(kernelContext_43->restir_0+(ro_2 + 17U)), *(kernelContext_43->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_43->restir_0+(ro_2 + 19U)), *(kernelContext_43->restir_0+(ro_2 + 20U)), *(kernelContext_43->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_43->restir_0+(ro_2 + 22U)), *(kernelContext_43->restir_0+(ro_2 + 23U)), *(kernelContext_43->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_11;
            float dR_0 = length(toX_0);
            float3 wi_0 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_9, wi_0);
            float cosR_0 = abs(dot(n2_2, wi_0));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1843
                _S300 = true;

#line 1843
            }
            else
            {

#line 1843
                _S300 = dR_0 < 0.0010000000474974513f;

#line 1843
            }

#line 1843
            if(_S300)
            {

#line 1843
                _S301 = true;

#line 1843
            }
            else
            {

#line 1843
                _S301 = dQ_0 < 0.0010000000474974513f;

#line 1843
            }

#line 1843
            bool _S306;

#line 1843
            if(_S301)
            {

#line 1843
                _S306 = true;

#line 1843
            }
            else
            {

#line 1843
                _S306 = cosR_0 < 0.05000000074505806f;

#line 1843
            }

#line 1843
            bool _S307;

#line 1843
            if(_S306)
            {

#line 1843
                _S307 = true;

#line 1843
            }
            else
            {

#line 1843
                _S307 = cosQ_0 < 0.05000000074505806f;

#line 1843
            }

#line 1843
            if(_S307)
            {

#line 1843
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1845
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1845
            bool _S308;
            if(jac_0 > 5.0f)
            {

#line 1846
                _S308 = true;

#line 1846
            }
            else
            {

#line 1846
                _S308 = jac_0 < 0.20000000298023224f;

#line 1846
            }

#line 1846
            if(_S308)
            {

#line 1846
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1809
            float3 _S309 = evalReflective_0(surf_0, woL_2, float3(dot(wi_0, T_0), dot(wi_0, B_0), cosT_2), kernelContext_43);

#line 1848
            float3 c_7 = _S309 * l2_1;
            float phat_0 = lum_0(c_7);

#line 1849
            bool _S310;
            if(phat_0 <= 0.0f)
            {

#line 1850
                _S310 = true;

#line 1850
            }
            else
            {

#line 1850
                _S310 = !isfinite(phat_0);

#line 1850
            }

#line 1850
            bool _S311;

#line 1850
            if(_S310)
            {

#line 1850
                _S311 = true;

#line 1850
            }
            else
            {

#line 1850
                bool _S312 = occluded_0(p_11, wi_0, dR_0 * 0.99900001287460327f, kernelContext_43);

#line 1850
                _S311 = _S312;

#line 1850
            }

#line 1850
            if(_S311)
            {

#line 1850
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1852
            float wgt_0 = phat_0 * *(kernelContext_43->restir_0+(ro_2 + 25U)) * _S305 * jac_0;

#line 1852
            bool _S313;
            if(!isfinite(wgt_0))
            {

#line 1853
                _S313 = true;

#line 1853
            }
            else
            {

#line 1853
                _S313 = wgt_0 <= 0.0f;

#line 1853
            }

#line 1853
            if(_S313)
            {

#line 1853
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1855
            float wsum_1 = wsum_0 + wgt_0;
            float _S314 = Rng_next_0(rng_4);

#line 1856
            float pSel_1;

#line 1856
            float3 cSel_1;

#line 1856
            float3 xSel_1;

#line 1856
            float3 nSel_1;

#line 1856
            float3 lSel_1;

#line 1856
            if((_S314 * wsum_1) < wgt_0)
            {

#line 1856
                pSel_1 = phat_0;

#line 1856
                cSel_1 = c_7;

#line 1856
                xSel_1 = x2_0;

#line 1856
                nSel_1 = n2_2;

#line 1856
                lSel_1 = l2_1;

#line 1856
            }
            else
            {

#line 1856
                pSel_1 = pSel_0;

#line 1856
                cSel_1 = cSel_0;

#line 1856
                xSel_1 = xSel_0;

#line 1856
                nSel_1 = nSel_0;

#line 1856
                lSel_1 = lSel_0;

#line 1856
            }

#line 1856
            pSel_0 = pSel_1;

#line 1856
            cSel_0 = cSel_1;

#line 1856
            xSel_0 = xSel_1;

#line 1856
            nSel_0 = nSel_1;

#line 1856
            lSel_0 = lSel_1;

#line 1856
            mTotal_0 = mTotal_1;

#line 1856
            wsum_0 = wsum_1;

#line 1809
            k_2 = k_2 + 1U;

#line 1809
        }

#line 1798
    }
    else
    {

#line 1798
        pSel_0 = 0.0f;

#line 1798
        cSel_0 = _S295;

#line 1798
        xSel_0 = _S295;

#line 1798
        nSel_0 = _S295;

#line 1798
        lSel_0 = _S295;

#line 1798
        wsum_0 = 0.0f;

#line 1798
        mTotal_0 = 0.0f;

#line 1798
    }

#line 1866
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_43->restir_0+so_0) = wsum_0;
    *(kernelContext_43->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_43->restir_0+(so_0 + 2U)) = pSel_0;

#line 1869
    k_2 = 0U;
    for(;;)
    {

#line 1870
        if(k_2 < 3U)
        {
        }
        else
        {

#line 1870
            break;
        }
        *(kernelContext_43->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1870
        k_2 = k_2 + 1U;

#line 1870
    }

#line 1877
    *(kernelContext_43->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 823
uint packOct16_0(float3 n_10)
{
    float _S315 = n_10.z;
    float2 p_12 = n_10.xy * float2((1.0f / max(abs(n_10.x) + abs(n_10.y) + abs(_S315), 9.99999993922529029e-09f))) ;

#line 826
    float2 p_13;
    if(_S315 < 0.0f)
    {

#line 827
        float _S316;

        if((p_12.x) >= 0.0f)
        {

#line 829
            _S316 = 1.0f;

#line 829
        }
        else
        {

#line 829
            _S316 = -1.0f;

#line 829
        }

#line 829
        float _S317;

#line 829
        if((p_12.y) >= 0.0f)
        {

#line 829
            _S317 = 1.0f;

#line 829
        }
        else
        {

#line 829
            _S317 = -1.0f;

#line 829
        }

#line 829
        p_13 = (float2(1.0f)  - abs(p_12.yx)) * float2(_S316, _S317);

#line 827
    }
    else
    {

#line 827
        p_13 = p_12;

#line 827
    }

#line 834
    return (uint(int(round(clamp(p_13.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_13.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 939
bool lightTreeSample_0(uint treeBase_2, float3 p_14, float3 n_11, bool isTransmissive_2, float u_3, uint thread* taggedId_0, float thread* pdf_3, KernelContext_0 thread* kernelContext_44)
{

    *pdf_3 = 1.0f;
    *taggedId_0 = 0U;

#line 943
    uint node_1 = 0U;

#line 943
    float _S318 = u_3;

#line 943
    uint step_2 = 0U;
    for(;;)
    {

#line 944
        if(step_2 < 34U)
        {
        }
        else
        {

#line 944
            break;
        }
        uint o_5 = treeBase_2 + node_1 * 16U;
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 948
            float _S319 = lightTreeImportance_0(treeBase_2, node_1, p_14, n_11, isTransmissive_2, kernelContext_44);


            if(_S319 <= 0.0f)
            {

#line 952
                return false;
            }

#line 953
            *taggedId_0 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 12U])));
            return true;
        }
        uint left_1 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 12U])));

#line 956
        float _S320 = lightTreeImportance_0(treeBase_2, left_1, p_14, n_11, isTransmissive_2, kernelContext_44);

#line 956
        float _S321 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_14, n_11, isTransmissive_2, kernelContext_44);



        float sum_1 = _S320 + _S321;
        if(sum_1 <= 0.0f)
        {

#line 962
            return false;
        }

#line 963
        float pl_0 = _S320 / sum_1;
        if(_S318 < pl_0)
        {
            float _S322 = min(_S318 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * pl_0;

#line 967
            node_1 = left_1;

#line 967
            _S318 = _S322;

#line 964
        }
        else
        {

#line 972
            float _S323 = 1.0f - pl_0;

#line 972
            float _S324 = min((_S318 - pl_0) / max(_S323, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * _S323;

#line 973
            node_1 = rightOrLeaf_1;

#line 973
            _S318 = _S324;

#line 964
        }

#line 944
        step_2 = step_2 + 1U;

#line 944
    }

#line 977
    return false;
}


#line 355
float iesFactor_0(uint po_0, float3 d_8, KernelContext_0 thread* kernelContext_45)
{
    float _S325 = dot(d_8, float3((as_type<float>((kernelContext_45->lights_0[po_0]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 2U])))));
    float _S326 = dot(d_8, float3((as_type<float>((kernelContext_45->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_8, float3((as_type<float>((kernelContext_45->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_45->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 360
    float ph_0;
    if((abs(_S325) + abs(_S326)) > 1.00000001168609742e-07f)
    {

#line 361
        ph_0 = degrees_0(atan2(_S326, _S325));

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

    uint _S327 = min(uint(th_0), 179U);
    uint _S328 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S327);

    uint t_2 = po_0 + 9U;
    uint _S329 = t_2 + _S328 * 181U + _S327;
    uint _S330 = t_2 + (_S328 + 1U) * 181U + _S327;
    return mix(mix((as_type<float>((kernelContext_45->lights_0[_S329]))), (as_type<float>((kernelContext_45->lights_0[_S329 + 1U]))), ft_0), mix((as_type<float>((kernelContext_45->lights_0[_S330]))), (as_type<float>((kernelContext_45->lights_0[_S330 + 1U]))), ft_0), ph_0 - float(_S328));
}


#line 639
float3 evalTransmissive_0(const Surface_0 thread* s_8, float3 woL_3, float3 wiL_2)
{

#line 639
    bool _S331;

    if(!transmissionCompiled_0)
    {

#line 641
        _S331 = true;

#line 641
    }
    else
    {

#line 641
        _S331 = (s_8->transmission_1) <= 0.0f;

#line 641
    }

#line 641
    if(_S331)
    {

#line 641
        _S331 = true;

#line 641
    }
    else
    {

#line 641
        _S331 = (s_8->metallic_2) >= 1.0f;

#line 641
    }

#line 641
    if(_S331)
    {

#line 641
        _S331 = true;

#line 641
    }
    else
    {

#line 641
        _S331 = (s_8->alpha_5) < 0.0020000000949949026f;

#line 641
    }

#line 641
    if(_S331)
    {

#line 641
        _S331 = true;

#line 641
    }
    else
    {

#line 641
        _S331 = (wiL_2.z) >= 0.0f;

#line 641
    }

#line 641
    if(_S331)
    {

#line 642
        return float3(0.0f) ;
    }

#line 642
    float _S332 = s_8->eta_2;
    if((abs(s_8->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 644
        return float3(0.0f) ;
    }

#line 645
    float3 ht_0 = - (woL_3 + float3(_S332)  * wiL_2);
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
        _S331 = true;

#line 654
    }
    else
    {

#line 654
        _S331 = lh_0 >= 0.0f;

#line 654
    }

#line 654
    if(_S331)
    {

#line 655
        return float3(0.0f) ;
    }

#line 656
    float denom_0 = vh_0 + _S332 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 659
        return float3(0.0f) ;
    }

#line 660
    float F_0 = fresnelDielectric_0(vh_0, _S332);

#line 660
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 662
        dg_1 = DAniso_0(ht_2, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(woL_3, s_8->alphaX_0, s_8->alphaY_0) * G1Aniso_0(wiL_2, s_8->alphaX_0, s_8->alphaY_0);

#line 662
    }
    else
    {

#line 662
        dg_1 = D_0(ht_2.z, s_8->alpha_5) * G1_0(woL_3.z, s_8->alpha_5) * G1_0(abs(wiL_2.z), s_8->alpha_5);

#line 662
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S333 = (1.0f - s_8->metallic_2) * s_8->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 666
        dg_1 = (1.0f - s_8->sheenP_0) * (1.0f - s_8->coatAtten_0);

#line 666
    }
    else
    {

#line 666
        dg_1 = 1.0f;

#line 666
    }
    return s_8->albedo_2 * float3((_S333 * dg_1 * s_8->tComp_0 * btdfCos_0)) ;
}


#line 732
float reflectivePdf_0(const Surface_0 thread* s_9, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S334 = max(dot(woL_4, hh_1), 0.0f);

#line 735
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 737
        spec_0 = G1Aniso_0(woL_4, s_9->alphaX_0, s_9->alphaY_0) * DAniso_0(hh_1, s_9->alphaX_0, s_9->alphaY_0) / (4.0f * woL_4.z);

#line 737
    }
    else
    {

#line 738
        float _S335 = woL_4.z;

#line 738
        spec_0 = G1_0(_S335, s_9->alpha_5) * D_0(hh_1.z, s_9->alpha_5) / (4.0f * _S335);

#line 737
    }

#line 737
    float t_3;

    if(transmissionCompiled_0)
    {

#line 739
        t_3 = s_9->transmission_1;

#line 739
    }
    else
    {

#line 739
        t_3 = 0.0f;

#line 739
    }

#line 739
    float _S336 = s_9->metallic_2;
    float _S337 = 1.0f - s_9->metallic_2;

#line 740
    float q_4;

#line 740
    if(transmissionCompiled_0)
    {

#line 740
        q_4 = fresnelDielectric_0(_S334, s_9->eta_2);

#line 740
    }
    else
    {

#line 740
        q_4 = 0.0f;

#line 740
    }

#line 740
    float _S338 = 1.0f - t_3;
    float _S339 = wiL_3.z;
    float q_5 = (_S336 + _S337 * (t_3 * q_4 + _S338 * s_9->fSel_0)) * spec_0 + _S337 * _S338 * (1.0f - s_9->fSel_0) * _S339 / 3.1415927410125732f;

#line 742
    bool _S340;
    if(layeredBsdfCompiled_0)
    {

#line 743
        _S340 = (s_9->sheenP_0) > 0.0f;

#line 743
    }
    else
    {

#line 743
        _S340 = false;

#line 743
    }

#line 743
    if(_S340)
    {

#line 743
        q_4 = (1.0f - s_9->sheenP_0) * q_5 + s_9->sheenP_0 * _S339 / 3.1415927410125732f;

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
        _S340 = (s_9->coat_0) > 0.0f;

#line 745
    }
    else
    {

#line 745
        _S340 = false;

#line 745
    }

#line 745
    if(_S340)
    {
        float _S341 = woL_4.z;

#line 747
        q_4 = (1.0f - s_9->coatP_0) * q_4 + s_9->coatP_0 * (G1_0(_S341, s_9->coatAlpha_0) * D_0(hh_1.z, s_9->coatAlpha_0) / (4.0f * _S341));

#line 745
    }

#line 750
    return q_4;
}


#line 455
uint sampleAlias_0(float device* table_0, uint base_3, uint n_12, float u_4)
{
    float x_6 = u_4 * float(n_12);
    uint _S342 = min(uint(x_6), n_12 - 1U);

    uint _S343 = base_3 + 2U * _S342;

#line 460
    uint _S344;

#line 460
    if((x_6 - float(_S342)) < table_0[_S343])
    {

#line 460
        _S344 = _S342;

#line 460
    }
    else
    {

#line 460
        _S344 = (as_type<uint>((table_0[_S343 + 1U])));

#line 460
    }

#line 460
    return _S344;
}

float3 envSample_0(float u1_2, float u2_2, float u3_0, float u4_0, float thread* pdf_4, float3 thread* le_0, KernelContext_0 thread* kernelContext_46)
{
    uint w_6 = kernelContext_46->params_0[int(24)];
    uint h_7 = kernelContext_46->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_46->envMarginal_0, 0U, h_7, u1_2);
    uint i_7 = sampleAlias_0(kernelContext_46->envCond_0, j_4 * w_6 * 2U, w_6, u2_2);
    float phi_2 = ((float(i_7) + u3_0) / float(w_6) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_7) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 471
    float3 _S345 = envTexel_0(i_7, j_4, kernelContext_46);
    *le_0 = _S345;
    float _S346 = lum_0(_S345);

#line 473
    float _S347 = pf_0(26U, kernelContext_46);

#line 473
    *pdf_4 = _S346 * _S347;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 74
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

#line 697
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_8, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_47)
{
    if(depth_5 > 0U)
    {

#line 699
        float3 _S348 = clampIndirect_0(depth_5, c_8, kernelContext_47);


        this_3->total_0 = this_3->total_0 + _S348;
        if(lightingCompiled_0)
        {

#line 704
            Parts_file_0(this_3, depth_5, cls_3, _S348);

#line 703
        }

#line 699
    }
    else
    {

#line 708
        this_3->total_0 = this_3->total_0 + c_8;
        if(lightingCompiled_0)
        {
            this_3->directDiffuse_0 = this_3->directDiffuse_0 + cd_0;
            this_3->specular_0 = this_3->specular_0 + cs_0;

#line 709
        }

#line 699
    }

#line 715
    return;
}


#line 376
void addSlot_0(uint pixel_8, uint slot_0, float3 u_5, float3 s_10, float3 wi_1, float lit_0, float r_6, KernelContext_0 thread* kernelContext_48)
{

#line 376
    bool _S349;

    if(any(isnan(u_5)))
    {

#line 378
        _S349 = true;

#line 378
    }
    else
    {

#line 378
        _S349 = any(isinf(u_5));

#line 378
    }

#line 378
    if(_S349)
    {

#line 378
        _S349 = true;

#line 378
    }
    else
    {

#line 378
        _S349 = any(isnan(s_10));

#line 378
    }

#line 378
    if(_S349)
    {

#line 378
        _S349 = true;

#line 378
    }
    else
    {

#line 378
        _S349 = any(isinf(s_10));

#line 378
    }

#line 378
    if(_S349)
    {

#line 379
        return;
    }

#line 380
    uint o_6 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_7 = lum_0(u_5);
    float wd_0 = w_7 + lum_0(s_10);
    float device* _S350 = kernelContext_48->lighting_0+o_6;

#line 383
    *_S350 = *_S350 + u_5.x;
    float device* _S351 = kernelContext_48->lighting_0+(o_6 + 1U);

#line 384
    *_S351 = *_S351 + u_5.y;
    float device* _S352 = kernelContext_48->lighting_0+(o_6 + 2U);

#line 385
    *_S352 = *_S352 + u_5.z;
    float device* _S353 = kernelContext_48->lighting_0+(o_6 + 3U);

#line 386
    *_S353 = *_S353 + w_7;
    float device* _S354 = kernelContext_48->lighting_0+(o_6 + 4U);

#line 387
    *_S354 = *_S354 + w_7 * r_6;
    float device* _S355 = kernelContext_48->lighting_0+(o_6 + 5U);

#line 388
    *_S355 = *_S355 + s_10.x;
    float device* _S356 = kernelContext_48->lighting_0+(o_6 + 6U);

#line 389
    *_S356 = *_S356 + s_10.y;
    float device* _S357 = kernelContext_48->lighting_0+(o_6 + 7U);

#line 390
    *_S357 = *_S357 + s_10.z;
    float device* _S358 = kernelContext_48->lighting_0+(o_6 + 8U);

#line 391
    *_S358 = *_S358 + wd_0 * wi_1.x;
    float device* _S359 = kernelContext_48->lighting_0+(o_6 + 9U);

#line 392
    *_S359 = *_S359 + wd_0 * wi_1.y;
    float device* _S360 = kernelContext_48->lighting_0+(o_6 + 10U);

#line 393
    *_S360 = *_S360 + wd_0 * wi_1.z;
    float device* _S361 = kernelContext_48->lighting_0+(o_6 + 11U);

#line 394
    *_S361 = *_S361 + wd_0 * lit_0;
    return;
}


#line 1537
bool restirLight_0(uint e_0, uint recv_0, float3 x_7, float3 p_15, float3 n_13, float3 thread* wi_2, float thread* dist_1, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_49)
{
    uint o_7 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_49->emitters_0[o_7], kernelContext_49->emitters_0[o_7 + 1U], kernelContext_49->emitters_0[o_7 + 2U]);
    float3 b_1 = float3(kernelContext_49->emitters_0[o_7 + 3U], kernelContext_49->emitters_0[o_7 + 4U], kernelContext_49->emitters_0[o_7 + 5U]);
    float3 c_9 = float3(kernelContext_49->emitters_0[o_7 + 6U], kernelContext_49->emitters_0[o_7 + 7U], kernelContext_49->emitters_0[o_7 + 8U]);
    float3 toL_0 = x_7 - p_15;
    float d2_0 = dot(toL_0, toL_0);
    float _S362 = sqrt(d2_0);

#line 1545
    *dist_1 = _S362;
    float3 _S363 = toL_0 / float3(max(_S362, 9.99999997475242708e-07f)) ;

#line 1546
    *wi_2 = _S363;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S363));
    *cosi_1 = dot(n_13, _S363);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_49->emitters_0[o_7 + 15U]);
    *g_0 = float3(kernelContext_49->emitters_0[o_7 + 9U], kernelContext_49->emitters_0[o_7 + 10U], kernelContext_49->emitters_0[o_7 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_49->emitters_0[o_7 + 13U] * d2_0 / (max(kernelContext_49->emitters_0[o_7 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1553
    bool _S364;

    if((*cosi_1) > 0.0f)
    {

#line 1555
        _S364 = cosl_0 > 9.9999997473787516e-06f;

#line 1555
    }
    else
    {

#line 1555
        _S364 = false;

#line 1555
    }

#line 1555
    if(_S364)
    {

#line 1555
        _S364 = sp_0 > 0.0f;

#line 1555
    }
    else
    {

#line 1555
        _S364 = false;

#line 1555
    }

#line 1555
    if(_S364)
    {

#line 1555
        _S364 = d2_0 > 9.999999960041972e-13f;

#line 1555
    }
    else
    {

#line 1555
        _S364 = false;

#line 1555
    }

#line 1555
    if(_S364)
    {

#line 1555
        _S364 = ((as_type<uint>((kernelContext_49->emitters_0[o_7 + 14U]))) & recv_0) != 0U;

#line 1555
    }
    else
    {

#line 1555
        _S364 = false;

#line 1555
    }

#line 1555
    return _S364;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1559
    float _S365 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S366 = plsa_1 * plsa_1;

#line 1562
    return _S366 / max(_S366 + _S365 * _S365, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_8;
    float W_0;
    bool occ_0;
};


#line 1579
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_16, float3 n_14, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_50)
{

#line 1579
    uint selE_0;

#line 1579
    float q_6;

#line 1579
    float phat_1;

#line 1579
    float selPhat_0;

#line 1579
    float3 selX_0;

#line 1579
    bool hasHistory_1;

    uint w_8 = kernelContext_50->params_0[int(0)];
    uint cur_0 = kernelContext_50->params_0[int(6)] & 1U;
    uint _S367 = kernelContext_50->params_0[int(23)];
    float _S368 = float(max(kernelContext_50->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_50->params_0[int(37)], 1U));



    float3 _S369 = float3(0.0f) ;

#line 1589
    uint selE_1 = 0U;

#line 1589
    float selPhat_1 = 0.0f;

#line 1589
    float3 selX_1 = _S369;

#line 1589
    uint k_3 = 0U;

#line 1589
    float mTotal_2 = 0.0f;

#line 1589
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1591
        if(k_3 < (max(kernelContext_50->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1591
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_50->emitCdf_0, 0U, _S367, ue_0);
        uint o_8 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_9 = float3(kernelContext_50->emitters_0[o_8], kernelContext_50->emitters_0[o_8 + 1U], kernelContext_50->emitters_0[o_8 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_50->emitters_0[o_8 + 3U], kernelContext_50->emitters_0[o_8 + 4U], kernelContext_50->emitters_0[o_8 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_50->emitters_0[o_8 + 6U], kernelContext_50->emitters_0[o_8 + 7U], kernelContext_50->emitters_0[o_8 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_50->emitters_0[o_8 + 12U];
        if(area_0 > 0.0f)
        {

#line 1604
            q_6 = kernelContext_50->emitters_0[o_8 + 13U] / area_0;

#line 1604
        }
        else
        {

#line 1604
            q_6 = 0.0f;

#line 1604
        }
        thread float3 wi_3;

#line 1605
        thread float3 g_1;
        thread float dist_2;

#line 1606
        thread float cosi_2;

#line 1606
        thread float plsa_2;

        if(q_6 > 0.0f)
        {

#line 1608
            bool _S370 = restirLight_0(lo_0, recv_1, x_9, p_16, n_14, &wi_3, &dist_2, &cosi_2, &g_1, &plsa_2, kernelContext_50);

#line 1608
            hasHistory_1 = _S370;

#line 1608
        }
        else
        {

#line 1608
            hasHistory_1 = false;

#line 1608
        }

#line 1608
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_3, T_1), dot(wi_3, B_1), cosi_2);

#line 1610
            float3 _S371 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_50);
            float _S372 = lum_0(_S371 * g_1);

#line 1611
            float _S373 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1611
            phat_1 = _S372 * _S373;

#line 1608
        }
        else
        {

#line 1608
            phat_1 = 0.0f;

#line 1608
        }

#line 1613
        float wgt_1 = phat_1 / max(q_6, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S374 = Rng_next_0(rng_5);

#line 1618
            if((_S374 * wsum_3) < wgt_1)
            {

#line 1618
                selE_0 = lo_0 + 1U;

#line 1618
                selPhat_0 = phat_1;

#line 1618
                selX_0 = x_9;

#line 1618
            }
            else
            {

#line 1618
                selE_0 = selE_1;

#line 1618
                selPhat_0 = selPhat_1;

#line 1618
                selX_0 = selX_1;

#line 1618
            }

#line 1618
            selE_1 = selE_0;

#line 1618
            selPhat_1 = selPhat_0;

#line 1618
            selX_1 = selX_0;

#line 1618
            wsum_2 = wsum_3;

#line 1615
        }

#line 1591
        k_3 = k_3 + 1U;

#line 1591
        mTotal_2 = mTotal_3;

#line 1591
    }

#line 1627
    if(kernelContext_50->params_0[int(6)] > 0U)
    {

#line 1627
        hasHistory_1 = true;

#line 1627
    }
    else
    {

#line 1627
        hasHistory_1 = kernelContext_50->params_0[int(99)] != 0U;

#line 1627
    }

#line 1627
    uint k_4;

#line 1627
    bool crossFrame_1;

#line 1627
    bool _S375;

#line 1627
    bool _S376;

#line 1627
    bool _S377;

#line 1627
    int ny_3;

#line 1627
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_50->params_0[int(6)] == 0U)
        {

#line 1630
            crossFrame_1 = kernelContext_50->params_0[int(99)] != 0U;

#line 1630
        }
        else
        {

#line 1630
            crossFrame_1 = false;

#line 1630
        }
        uint _S378 = pixel_9 % w_8;

#line 1631
        int nx_6 = int(_S378);
        uint _S379 = pixel_9 / w_8;

#line 1632
        int ny_4 = int(_S379);



        if(crossFrame_1)
        {

#line 1636
            k_3 = 0U;

#line 1636
        }
        else
        {

#line 1636
            k_3 = kernelContext_50->params_0[int(85)];

#line 1636
        }
        int _S380 = int(kernelContext_50->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_50->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_50->params_0[int(43)] * 1759714724U)));

#line 1641
        k_4 = 0U;
        for(;;)
        {

#line 1642
            if(k_4 < (1U + k_3))
            {
            }
            else
            {

#line 1642
                break;
            }


            if(k_4 > 0U)
            {
                thread int dx_2;

#line 1648
                thread int dy_2;
                bool _S381 = sampleDiskOffset_0(_S380, &nrng_1, &dx_2, &dy_2);

#line 1649
                if(!_S381)
                {

#line 1650
                    k_4 = k_4 + 1U;

#line 1642
                    continue;
                }

#line 1651
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1653
                    _S375 = true;

#line 1653
                }
                else
                {

#line 1653
                    _S375 = ny_5 < int(0);

#line 1653
                }

#line 1653
                if(_S375)
                {

#line 1653
                    _S376 = true;

#line 1653
                }
                else
                {

#line 1653
                    _S376 = nx_7 >= int(w_8);

#line 1653
                }

#line 1653
                if(_S376)
                {

#line 1653
                    _S377 = true;

#line 1653
                }
                else
                {

#line 1653
                    _S377 = ny_5 >= int(kernelContext_50->params_0[int(1)]);

#line 1653
                }

#line 1653
                if(_S377)
                {

#line 1654
                    k_4 = k_4 + 1U;

#line 1642
                    continue;
                }

#line 1642
                ny_3 = ny_5;

#line 1642
                nx_5 = nx_7;



            }
            else
            {

#line 1646
                ny_3 = ny_4;

#line 1646
                nx_5 = nx_6;

#line 1646
            }

#line 1656
            uint ro_3 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1656
            float _S382 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1657
                _S375 = k_4 == 0U;

#line 1657
            }
            else
            {

#line 1657
                _S375 = false;

#line 1657
            }

#line 1657
            bool _S383 = restirCompatible_0(ro_3, p_16, n_14, pHitT_3, _S382, objMat_3, _S375, kernelContext_50);

#line 1657
            if(!_S383)
            {

#line 1658
                k_4 = k_4 + 1U;

#line 1642
                continue;
            }

#line 1659
            float _S384 = min(*(kernelContext_50->restir_0+(ro_3 + 5U)), _S368);
            if(_S384 <= 0.0f)
            {

#line 1661
                k_4 = k_4 + 1U;

#line 1642
                continue;
            }

#line 1662
            uint ei_0 = (as_type<uint>((*(kernelContext_50->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S384;
            if(ei_0 == 0U)
            {

#line 1664
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1642
                continue;
            }

#line 1666
            float3 xc_0 = float3(*(kernelContext_50->restir_0+(ro_3 + 1U)), *(kernelContext_50->restir_0+(ro_3 + 2U)), *(kernelContext_50->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1667
            thread float3 g_2;
            thread float dist_3;

#line 1668
            thread float cosi_3;

#line 1668
            thread float plsa_3;

#line 1668
            bool _S385 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_16, n_14, &wi_4, &dist_3, &cosi_3, &g_2, &plsa_3, kernelContext_50);

            if(_S385)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1672
                float3 _S386 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_50);
                float _S387 = lum_0(_S386 * g_2);

#line 1673
                float _S388 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1673
                q_6 = _S387 * _S388;

#line 1670
            }
            else
            {

#line 1670
                q_6 = 0.0f;

#line 1670
            }

#line 1675
            float wgt_2 = q_6 * *(kernelContext_50->restir_0+(ro_3 + 4U)) * _S384;
            if(wgt_2 > 0.0f)
            {

#line 1676
                _S376 = isfinite(wgt_2);

#line 1676
            }
            else
            {

#line 1676
                _S376 = false;

#line 1676
            }

#line 1676
            if(_S376)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S389 = Rng_next_0(rng_5);

#line 1679
                if((_S389 * wsum_4) < wgt_2)
                {

#line 1679
                    selE_0 = ei_0;

#line 1679
                    phat_1 = q_6;

#line 1679
                    selX_0 = xc_0;

#line 1679
                }
                else
                {

#line 1679
                    selE_0 = selE_1;

#line 1679
                    phat_1 = selPhat_1;

#line 1679
                    selX_0 = selX_1;

#line 1679
                }

#line 1679
                selPhat_0 = wsum_4;

#line 1676
            }
            else
            {

#line 1676
                selE_0 = selE_1;

#line 1676
                phat_1 = selPhat_1;

#line 1676
                selX_0 = selX_1;

#line 1676
                selPhat_0 = wsum_2;

#line 1676
            }

#line 1676
            selE_1 = selE_0;

#line 1676
            selPhat_1 = phat_1;

#line 1676
            selX_1 = selX_0;

#line 1676
            mTotal_2 = mTotal_4;

#line 1676
            wsum_2 = selPhat_0;

#line 1642
            k_4 = k_4 + 1U;

#line 1642
        }

#line 1628
    }

#line 1688
    thread RestirPick_0 r_7;
    if(selE_1 != 0U)
    {

#line 1689
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1689
    }
    else
    {

#line 1689
        crossFrame_1 = false;

#line 1689
    }

#line 1689
    (&r_7)->valid_0 = crossFrame_1;
    (&r_7)->e_1 = selE_1;
    (&r_7)->x_8 = selX_1;
    (&r_7)->W_0 = 0.0f;
    (&r_7)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S390 = selE_1 - 1U;

#line 1696
        thread float3 wi_5;

#line 1696
        thread float3 g_3;
        thread float dist_4;

#line 1697
        thread float cosi_4;

#line 1697
        thread float plsa_4;

#line 1697
        bool _S391 = restirLight_0(_S390, recv_1, selX_1, p_16, n_14, &wi_5, &dist_4, &cosi_4, &g_3, &plsa_4, kernelContext_50);

#line 1697
        bool _S392 = occluded_0(p_16, wi_5, dist_4 * 0.99900001287460327f, kernelContext_50);

        (&r_7)->occ_0 = _S392;
        if(!_S392)
        {

#line 1706
            if(hasHistory_1)
            {
                if(kernelContext_50->params_0[int(6)] == 0U)
                {

#line 1708
                    crossFrame_1 = kernelContext_50->params_0[int(99)] != 0U;

#line 1708
                }
                else
                {

#line 1708
                    crossFrame_1 = false;

#line 1708
                }
                uint _S393 = pixel_9 % w_8;

#line 1709
                int nx_8 = int(_S393);
                uint _S394 = pixel_9 / w_8;

#line 1710
                int ny_6 = int(_S394);
                if(crossFrame_1)
                {

#line 1711
                    k_3 = 0U;

#line 1711
                }
                else
                {

#line 1711
                    k_3 = kernelContext_50->params_0[int(85)];

#line 1711
                }
                int _S395 = int(kernelContext_50->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_50->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_50->params_0[int(43)] * 1759714724U)));

#line 1714
                k_4 = 0U;

#line 1714
                q_6 = mInit_0;
                for(;;)
                {

#line 1715
                    if(k_4 < (1U + k_3))
                    {
                    }
                    else
                    {

#line 1715
                        break;
                    }


                    if(k_4 > 0U)
                    {
                        thread int dx_3;

#line 1721
                        thread int dy_3;
                        bool _S396 = sampleDiskOffset_0(_S395, &nrng_2, &dx_3, &dy_3);

#line 1722
                        if(!_S396)
                        {

#line 1723
                            k_4 = k_4 + 1U;

#line 1715
                            continue;
                        }

#line 1724
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1726
                            hasHistory_1 = true;

#line 1726
                        }
                        else
                        {

#line 1726
                            hasHistory_1 = ny_7 < int(0);

#line 1726
                        }

#line 1726
                        if(hasHistory_1)
                        {

#line 1726
                            _S375 = true;

#line 1726
                        }
                        else
                        {

#line 1726
                            _S375 = nx_9 >= int(w_8);

#line 1726
                        }

#line 1726
                        if(_S375)
                        {

#line 1726
                            _S376 = true;

#line 1726
                        }
                        else
                        {

#line 1726
                            _S376 = ny_7 >= int(kernelContext_50->params_0[int(1)]);

#line 1726
                        }

#line 1726
                        if(_S376)
                        {

#line 1727
                            k_4 = k_4 + 1U;

#line 1715
                            continue;
                        }

#line 1715
                        ny_3 = ny_7;

#line 1715
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1719
                        ny_3 = ny_6;

#line 1719
                        nx_5 = nx_8;

#line 1719
                    }

#line 1729
                    uint ro_4 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1729
                    float _S397 = surf_2->alpha_5;
                    if(crossFrame_1)
                    {

#line 1730
                        hasHistory_1 = k_4 == 0U;

#line 1730
                    }
                    else
                    {

#line 1730
                        hasHistory_1 = false;

#line 1730
                    }

#line 1730
                    bool _S398 = restirCompatible_0(ro_4, p_16, n_14, pHitT_3, _S397, objMat_3, hasHistory_1, kernelContext_50);

#line 1730
                    if(!_S398)
                    {

#line 1731
                        k_4 = k_4 + 1U;

#line 1715
                        continue;
                    }

#line 1732
                    float _S399 = min(*(kernelContext_50->restir_0+(ro_4 + 5U)), _S368);
                    if(_S399 <= 0.0f)
                    {

#line 1734
                        k_4 = k_4 + 1U;

#line 1715
                        continue;
                    }

#line 1735
                    if(crossFrame_1)
                    {

#line 1735
                        _S375 = k_4 == 0U;

#line 1735
                    }
                    else
                    {

#line 1735
                        _S375 = false;

#line 1735
                    }

#line 1735
                    if(_S375)
                    {

#line 1735
                        selX_0 = p_16;

#line 1735
                    }
                    else
                    {

#line 1735
                        selX_0 = float3(*(kernelContext_50->restir_0+(ro_4 + 8U)), *(kernelContext_50->restir_0+(ro_4 + 9U)), *(kernelContext_50->restir_0+(ro_4 + 10U)));

#line 1735
                    }
                    if(crossFrame_1)
                    {

#line 1736
                        _S376 = k_4 == 0U;

#line 1736
                    }
                    else
                    {

#line 1736
                        _S376 = false;

#line 1736
                    }

#line 1736
                    float3 qn_0;

#line 1736
                    if(_S376)
                    {

#line 1736
                        qn_0 = n_14;

#line 1736
                    }
                    else
                    {

#line 1736
                        qn_0 = float3(*(kernelContext_50->restir_0+(ro_4 + 11U)), *(kernelContext_50->restir_0+(ro_4 + 12U)), *(kernelContext_50->restir_0+(ro_4 + 13U)));

#line 1736
                    }
                    if((length(selX_0 - p_16)) < 9.9999997473787516e-05f)
                    {

#line 1737
                        q_6 = q_6 + _S399;


                        k_4 = k_4 + 1U;

#line 1715
                        continue;
                    }

#line 1742
                    thread float3 qwi_0;

#line 1742
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1743
                    thread float qcosi_0;

#line 1743
                    thread float qplsa_0;

#line 1743
                    bool _S400 = restirLight_0(_S390, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_50);

                    if(_S400)
                    {

#line 1745
                        bool _S401 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_50);

#line 1745
                        _S377 = !_S401;

#line 1745
                    }
                    else
                    {

#line 1745
                        _S377 = false;

#line 1745
                    }

#line 1744
                    if(_S377)
                    {

#line 1744
                        phat_1 = q_6 + _S399;

#line 1744
                    }
                    else
                    {

#line 1744
                        phat_1 = q_6;

#line 1744
                    }

#line 1744
                    q_6 = phat_1;

#line 1715
                    k_4 = k_4 + 1U;

#line 1715
                }

#line 1706
            }
            else
            {

#line 1706
                q_6 = mInit_0;

#line 1706
            }

#line 1751
            float wOut_0 = wsum_2 / max(q_6 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1752
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1752
            }
            else
            {

#line 1752
                hasHistory_1 = false;

#line 1752
            }

#line 1752
            if(hasHistory_1)
            {

#line 1752
                selPhat_1 = wOut_0;

#line 1752
            }
            else
            {

#line 1752
                selPhat_1 = 0.0f;

#line 1752
            }

#line 1752
            (&r_7)->W_0 = selPhat_1;

#line 1700
        }

#line 1694
    }

#line 1755
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_50->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_50->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_50->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_50->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S402 = kernelContext_50->restir_0+(co_2 + 4U);

#line 1760
    if((&r_7)->occ_0)
    {

#line 1760
        selPhat_1 = 0.0f;

#line 1760
    }
    else
    {

#line 1760
        selPhat_1 = (&r_7)->W_0;

#line 1760
    }

#line 1760
    *_S402 = selPhat_1;
    *(kernelContext_50->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_7;
}


#line 149
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_51)
{

#line 149
    float _S403 = pf_0(45U, kernelContext_51);

#line 149
    float _S404 = pf_0(46U, kernelContext_51);

#line 149
    float _S405 = pf_0(47U, kernelContext_51);

#line 149
    float _S406 = pf_0(48U, kernelContext_51);

#line 149
    return float4(_S403, _S404, _S405, _S406);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_17, KernelContext_0 thread* kernelContext_52)
{

#line 53
    float4 _S407 = nrcBounds_0(kernelContext_52);

#line 53
    return saturate((p_17 - _S407.xyz) * float3(_S407.w) );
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
void nrcCorner_0(float3 u_6, uint level_1, uint k_5, uint thread* slot_1, float thread* w_9)
{

    float3 s_11 = u_6 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_2 = floor(s_11);
    float3 t_4 = s_11 - f_2;
    uint _S408 = k_5 & 1U;

#line 47
    uint _S409 = (k_5 >> 1U) & 1U;

#line 47
    uint _S410 = (k_5 >> 2U) & 1U;
    uint3 c_11 = uint3(f_2) + uint3(_S408, _S409, _S410);

#line 48
    float _S411;
    if(_S408 != 0U)
    {

#line 49
        _S411 = t_4.x;

#line 49
    }
    else
    {

#line 49
        _S411 = 1.0f - t_4.x;

#line 49
    }

#line 49
    float _S412;

#line 49
    if(_S409 != 0U)
    {

#line 49
        _S412 = t_4.y;

#line 49
    }
    else
    {

#line 49
        _S412 = 1.0f - t_4.y;

#line 49
    }

#line 49
    float _S413 = _S411 * _S412;

#line 49
    if(_S410 != 0U)
    {

#line 49
        _S411 = t_4.z;

#line 49
    }
    else
    {

#line 49
        _S411 = 1.0f - t_4.z;

#line 49
    }

#line 49
    *w_9 = _S413 * _S411;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_10)
{

#line 55
    float _S414;

#line 55
    if(x_10 > 20.0f)
    {

#line 55
        _S414 = x_10;

#line 55
    }
    else
    {

#line 55
        _S414 = log(1.0f + exp(x_10));

#line 55
    }

#line 55
    return _S414;
}


#line 31
struct NrcAct_0
{
    array<float, int(19)> x_11;
    array<float, int(32)> a1_1;
    array<float, int(32)> a2_1;
    array<float, int(3)> pre3_0;
    float3 y_5;
};


#line 57
NrcAct_0 nrcForward_0(float3 p_18, float3 n_15, KernelContext_0 thread* kernelContext_53)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S415 = nrcUnit_0(p_18, kernelContext_53);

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
            nrcCorner_0(_S415, l_3, k_6, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_53->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_53->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S416 = 2U * l_3;

#line 72
        (&a_7)->x_11[_S416] = f0_1;
        (&a_7)->x_11[_S416 + 1U] = f1_0;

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
        (&a_7)->x_11[16U + k_6] = n_15[k_6];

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
        float device* _S417 = kernelContext_53->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S417;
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
            float s_12 = f0_1 + *(kernelContext_53->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_11[k_6];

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
        float device* _S418 = kernelContext_53->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S418;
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
            float s_13 = f0_1 + *(kernelContext_53->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_7)->a1_1[k_6];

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
    uint o_9 = 0U;

#line 91
    for(;;)
    {

#line 91
        if(o_9 < 3U)
        {
        }
        else
        {

#line 91
            break;
        }
        float device* _S419 = kernelContext_53->restir_0+(526080U + o_9);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S419;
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
            float s_14 = f0_1 + *(kernelContext_53->restir_0+(525984U + o_9 * 32U + k_6)) * (&a_7)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_14;

#line 94
        }

        (&a_7)->pre3_0[o_9] = f0_1;
        (&a_7)->y_5[o_9] = nrcSoftplus_0(f0_1);

#line 91
        o_9 = o_9 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_19, float3 n_16, KernelContext_0 thread* kernelContext_54)
{

#line 102
    NrcAct_0 _S420 = nrcForward_0(p_19, n_16, kernelContext_54);

#line 102
    return _S420.y_5;
}


#line 287 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S421 = vh_1.x;

#line 290
    float _S422 = vh_1.y;

#line 290
    float lensq_0 = _S421 * _S421 + _S422 * _S422;

#line 290
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 291
        t1_1 = float3(- _S422, _S421, 0.0f) * float3(rsqrt(lensq_0)) ;

#line 291
    }
    else
    {

#line 291
        t1_1 = float3(1.0f, 0.0f, 0.0f);

#line 291
    }

    float r_8 = sqrt(u1_3);
    float phi_3 = 6.2831854820251465f * u2_3;
    float a_8 = r_8 * cos(phi_3);

    float s_15 = 0.5f * (1.0f + vh_1.z);
    float _S423 = 1.0f - a_8 * a_8;

#line 298
    float b_2 = (1.0f - s_15) * sqrt(_S423) + s_15 * (r_8 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_2)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S423 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_4, float u2_4)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_4, u2_4);
}


#line 1082
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_5;
    float2 bary_2;
    bool hasBary_0;
};


#line 1020
struct ShadowRay_0
{
    bool valid_1;
    float3 org_1;
    float tmax_1;
    float3 dir_1;
    float3 contrib_0;
};


#line 1891
bool shadePathCore_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, KernelContext_0 thread* kernelContext_55)
{

#line 1891
    bool _S424;

#line 1891
    uint k_7;

#line 1891
    float chosenW_0;

    shadowOut_0->valid_1 = false;
    float3 _S425 = float3(0.0f) ;

#line 1894
    shadowOut_0->org_1 = _S425;
    shadowOut_0->tmax_1 = 0.0f;
    shadowOut_0->dir_1 = _S425;
    shadowOut_0->contrib_0 = _S425;

#line 1897
    float _S426 = pf_0(20U, kernelContext_55);

#line 1897
    float _S427 = pf_0(21U, kernelContext_55);

#line 1897
    float _S428 = pf_0(22U, kernelContext_55);
    float3 _S429 = float3(_S426, _S427, _S428);

#line 1898
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1899
        alive_0 = kernelContext_55->params_0[int(28)] != 0U;

#line 1899
    }
    else
    {

#line 1899
        alive_0 = false;

#line 1899
    }
    uint _S430 = kernelContext_55->params_0[int(5)];
    uint emitterCount_1 = kernelContext_55->params_0[int(23)];
    bool hasEnv_0 = kernelContext_55->params_0[int(24)] > 0U;

#line 1902
    float envPickP_0;

    if(hasEnv_0)
    {

#line 1904
        if(emitterCount_1 > 0U)
        {

#line 1904
            envPickP_0 = 0.5f;

#line 1904
        }
        else
        {

#line 1904
            envPickP_0 = 1.0f;

#line 1904
        }

#line 1904
    }
    else
    {

#line 1904
        envPickP_0 = 0.0f;

#line 1904
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1906
    uint cls_4 = st_2->cls_0;

#line 1906
    float3 dir_2 = st_2->dir_0;

#line 1906
    float3 org_2 = st_2->org_0;

#line 1906
    float lambda_1 = st_2->lambda_0;

#line 1906
    uint once_0 = 0U;

#line 1906
    float3 thr_1 = st_2->thr_0;

#line 1913
    for(;;)
    {

#line 1913
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1913
            alive_0 = true;

#line 1913
            break;
        }

#line 1913
        float wB_0;

#line 1913
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1917
                _S424 = depth_6 == 0U;

#line 1917
            }
            else
            {

#line 1917
                _S424 = false;

#line 1917
            }

#line 1917
            if(_S424)
            {

#line 1917
                _S424 = kernelContext_55->params_0[int(36)] != 0U;

#line 1917
            }
            else
            {

#line 1917
                _S424 = false;

#line 1917
            }

#line 1917
            if(_S424)
            {

#line 1917
                restirClear_0(pixel_10, kernelContext_55);

#line 1917
            }


            bool _S431 = depth_6 == 0U;

#line 1920
            if(_S431)
            {

#line 1920
                _S424 = kernelContext_55->params_0[int(42)] != 0U;

#line 1920
            }
            else
            {

#line 1920
                _S424 = false;

#line 1920
            }

#line 1920
            if(_S424)
            {

#line 1920
                alive_0 = false;


                break;
            }

            float3 _S432 = thr_1 * _S429;

#line 1926
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S432, kernelContext_55);
            if(alive_0)
            {

#line 1927
                addLightGroup_0(pixel_10, kernelContext_55->params_0[int(110)] & 7U, _S432, kernelContext_55);

#line 1927
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1934
                        _S424 = depth_6 == 1U;

#line 1934
                    }
                    else
                    {

#line 1934
                        _S424 = false;

#line 1934
                    }
                    if(_S424)
                    {

#line 1935
                        envPickP_0 = 1.0f;

#line 1935
                    }
                    else
                    {

#line 1936
                        if(alive_0)
                        {
                        }
                        else
                        {

#line 1936
                            envPickP_0 = st_2->prevPEnv_0;

#line 1936
                        }

#line 1935
                    }

#line 1935
                    float _S433 = envPdf_0(dir_2, kernelContext_55);

                    float pl_1 = envPickP_0 * _S433;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1;
                    if(den_0 > 0.0f)
                    {

#line 1939
                        envPickP_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1939
                    }
                    else
                    {

#line 1939
                        envPickP_0 = 1.0f;

#line 1939
                    }

#line 1939
                    wB_0 = envPickP_0;

#line 1932
                }
                else
                {

#line 1932
                    wB_0 = 1.0f;

#line 1932
                }

#line 1941
                if(_S431)
                {

#line 1941
                    float3 _S434 = envRadianceBilinear_0(dir_2, kernelContext_55);

#line 1941
                    envCol_0 = _S434;

#line 1941
                }
                else
                {

#line 1941
                    float3 _S435 = envRadiance_0(dir_2, kernelContext_55);

#line 1941
                    envCol_0 = _S435;

#line 1941
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1942
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, envContrib_0, kernelContext_55);

                if(alive_0)
                {

#line 1944
                    addLightGroup_0(pixel_10, kernelContext_55->params_0[int(110)] & 7U, envContrib_0, kernelContext_55);

#line 1944
                }

#line 1929
            }

#line 1929
            alive_0 = false;

#line 1947
            break;
        }

#line 1947
        uint _S436 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S437 = inst_5 + 3U;

#line 1951
        uint instFlags_0 = kernelContext_55->instances_0[_S437] >> 24U;
        bool _S438 = depth_6 == 0U;

#line 1952
        if(_S438)
        {

#line 1952
            _S424 = (instFlags_0 & 32U) != 0U;

#line 1952
        }
        else
        {

#line 1952
            _S424 = false;

#line 1952
        }

#line 1952
        if(_S424)
        {

#line 1952
            alive_0 = false;



            break;
        }

#line 1956
        uint _S439 = hq_0->prim_2;

        uint tri_3 = kernelContext_55->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_55->instances_0[inst_5];
        uint i0_2 = kernelContext_55->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_55->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_55->indices_0[tri_3 + 2U] + vo_3;

#line 1962
        InstXform_0 _S440 = loadInstXform_0(inst_5 + 4U, kernelContext_55);

#line 1962
        float3 _S441 = vertexPos_0(i0_2, kernelContext_55);

#line 1962
        thread InstXform_0 _S442 = _S440;

#line 1962
        float3 _S443 = xformPoint_0(&_S442, _S441);

#line 1962
        float3 _S444 = vertexPos_0(i1_1, kernelContext_55);

#line 1962
        thread InstXform_0 _S445 = _S440;

#line 1962
        float3 _S446 = xformPoint_0(&_S445, _S444);

#line 1962
        float3 _S447 = vertexPos_0(i2_1, kernelContext_55);

#line 1962
        thread InstXform_0 _S448 = _S440;

#line 1962
        float3 _S449 = xformPoint_0(&_S448, _S447);

#line 1968
        float3 e1_1 = _S446 - _S443;
        float3 e2_1 = _S449 - _S443;
        float3 _S450 = cross(e1_1, e2_1);

#line 1970
        float3 nOut_0 = normalize(_S450);
        float3 wo_2 = - dir_2;
        float _S451 = dot(nOut_0, wo_2);

#line 1972
        bool outside_1 = _S451 > 0.0f;
        if(outside_1)
        {

#line 1973
            envCol_0 = nOut_0;

#line 1973
        }
        else
        {

#line 1973
            envCol_0 = - nOut_0;

#line 1973
        }

#line 1973
        float _S452 = hq_0->t_5;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_5;
        float3 hit_1 = org_2 + dir_2 * float3(_S452) ;

#line 1976
        float b1_2;

#line 1976
        float b2_2;

#line 1982
        if(hq_0->hasBary_0)
        {

            float _S453 = hq_0->bary_2.y;

#line 1985
            b1_2 = hq_0->bary_2.x;

#line 1985
            b2_2 = _S453;

#line 1982
        }
        else
        {

#line 1989
            float3 e3_0 = hit_1 - _S443;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S454 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S455 = dot(e3_0, e1_1);

#line 1994
            float _S456 = dot(e3_0, e2_1);
            float _S457 = (d11_0 * _S456 - d12_0 * _S455) / _S454;

#line 1995
            b1_2 = (d22_0 * _S455 - d12_0 * _S456) / _S454;

#line 1995
            b2_2 = _S457;

#line 1982
        }

#line 1997
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1997
        bool _S458;

        if(alphaCompiled_0)
        {

#line 1999
            _S458 = kernelContext_55->params_0[int(81)] != 0U;

#line 1999
        }
        else
        {

#line 1999
            _S458 = false;

#line 1999
        }

#line 1999
        bool _S459;

#line 1999
        uint texCoat_0;

#line 1999
        float3 ns_2;

#line 1999
        float3 p_20;

#line 1999
        float3 n_17;

#line 1999
        float3 albedo_3;

#line 1999
        if(_S458)
        {

#line 1999
            float _S460 = opacityAt_0(_S436, _S439, float2(b1_2, b2_2), kernelContext_55);


            if(_S460 < 1.0f)
            {

#line 2002
                float _S461 = Rng_next_0(&rng_6);

#line 2002
                _S459 = _S461 >= _S460;

#line 2002
            }
            else
            {

#line 2002
                _S459 = false;

#line 2002
            }

#line 2002
            if(_S459)
            {
                uint miPass_0 = kernelContext_55->instances_0[inst_5 + 2U] * 48U;
                float volDens_0 = kernelContext_55->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 2006
                    alive_0 = volDens_0 > 0.0f;

#line 2006
                }
                else
                {

#line 2006
                    alive_0 = false;

#line 2006
                }

#line 2006
                if(alive_0)
                {

#line 2006
                    alive_0 = outside_1;

#line 2006
                }
                else
                {

#line 2006
                    alive_0 = false;

#line 2006
                }

#line 2006
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_55->materials_0[miPass_0 + 28U], kernelContext_55->materials_0[miPass_0 + 29U], kernelContext_55->materials_0[miPass_0 + 30U]);
                    float3 _S462 = float3(1.0f) ;

#line 2009
                    float3 sigmaA_0 = ((_S462 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S463 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 2010
                    k_7 = 0U;

#line 2010
                    ns_2 = _S463;

#line 2010
                    envPickP_0 = 0.0f;


                    for(;;)
                    {

#line 2013
                        if(k_7 < 6U)
                        {
                        }
                        else
                        {

#line 2013
                            alive_0 = false;

#line 2013
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_2;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_55->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2022
                            bool _S464 = ((&wq_0)->next());

#line 2022
                            if(_S464)
                            {
                            }
                            else
                            {

#line 2022
                                break;
                            }

#line 2022
                        }
                        uint _S465 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2023
                        if(_S465 != 1U)
                        {

#line 2023
                            alive_0 = false;
                            break;
                        }

#line 2025
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S466 = ((&wq_0)->get_committed_instance_id());

#line 2027
                        uint _S467 = ((&wq_0)->get_committed_primitive_id());

#line 2027
                        float2 _S468 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2027
                        float _S469 = opacityAt_0(_S466, _S467, _S468, kernelContext_55);
                        if(_S469 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_2 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_7 = k_7 + 1U;

#line 2031
                            ns_2 = wOrg_0;

#line 2031
                            envPickP_0 = wDist_0;

#line 2013
                            continue;
                        }

#line 2013
                        alive_0 = true;

#line 2013
                        envPickP_0 = wDist_0;

#line 2034
                        break;
                    }
                    if(alive_0)
                    {

#line 2036
                        p_20 = exp(- sigmaA_0 * float3(envPickP_0) );

#line 2036
                    }
                    else
                    {

#line 2036
                        p_20 = _S425;

#line 2036
                    }
                    if(hasEnv_0)
                    {

#line 2037
                        float3 _S470 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_55);

#line 2037
                        n_17 = _S470;

#line 2037
                    }
                    else
                    {

#line 2037
                        n_17 = _S429;

#line 2037
                    }

#line 2037
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2040
                        if(texCoat_0 < _S430)
                        {
                        }
                        else
                        {

#line 2040
                            albedo_3 = _S425;

#line 2040
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_55->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 7U])))));
                            float _S471 = sWi_0.y;

#line 2046
                            if(_S471 > 0.0f)
                            {

#line 2046
                                bool _S472 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_55);

#line 2046
                                _S424 = !_S472;

#line 2046
                            }
                            else
                            {

#line 2046
                                _S424 = false;

#line 2046
                            }

#line 2046
                            if(_S424)
                            {

#line 2046
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_55->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S471)) , _S425, float3(0.2800000011920929f) );

#line 2046
                            }
                            else
                            {

#line 2046
                                albedo_3 = _S425;

#line 2046
                            }

#line 2051
                            break;
                        }

#line 2040
                        texCoat_0 = texCoat_0 + 1U;

#line 2040
                    }

#line 2040
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S462 - p_20) * (volAbs_0 * (float3(0.045000001788139343f)  * n_17 + albedo_3)), kernelContext_55);

#line 2056
                    if(!alive_0)
                    {

#line 2056
                        alive_0 = false;


                        break;
                    }

#line 2059
                    thr_1 = thr_1 * p_20;

#line 2006
                }

#line 2006
                org_2 = hit_1 + dir_2 * float3(9.9999997473787516e-05f) ;

#line 2006
                alive_0 = true;

#line 2064
                break;
            }

#line 1999
        }

#line 2067
        float3 _S473 = offsetRayT_0(hit_1, envCol_0, _S452);
        bool _S474 = depth_6 == 1U;

#line 2068
        if(_S474)
        {

#line 2068
            _S459 = st_2->gi_0;

#line 2068
        }
        else
        {

#line 2068
            _S459 = false;

#line 2068
        }

#line 2068
        if(_S459)
        {

            uint _S475 = restirBase_0(pixel_10, kernelContext_55->params_0[int(6)] & 1U);

#line 2071
            k_7 = 0U;
            for(;;)
            {

#line 2072
                if(k_7 < 3U)
                {
                }
                else
                {

#line 2072
                    break;
                }
                *(kernelContext_55->restir_0+(_S475 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_55->restir_0+(_S475 + 19U + k_7)) = envCol_0[k_7];

#line 2072
                k_7 = k_7 + 1U;

#line 2072
            }

#line 2077
            *(kernelContext_55->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2068
        }

#line 2068
        float3 _S476 = vertexNormal_0(i0_2, kernelContext_55);

#line 2068
        float3 _S477 = vertexNormal_0(i1_1, kernelContext_55);

#line 2068
        float3 _S478 = vertexNormal_0(i2_1, kernelContext_55);

#line 2068
        float3 _S479 = float3(b0_1) ;

#line 2085
        float3 nsObj_1 = _S479 * _S476 + float3(b1_2)  * _S477 + float3(b2_2)  * _S478;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2087
            thread InstXform_0 _S480 = _S440;

#line 2087
            NormalXform_0 _S481 = makeNormalXform_0(&_S480);

#line 2087
            thread NormalXform_0 _S482 = _S481;

#line 2087
            float3 _S483 = xformNormal_0(&_S482, _S476);

#line 2087
            thread NormalXform_0 _S484 = _S481;

#line 2087
            float3 _S485 = xformNormal_0(&_S484, _S477);

#line 2087
            thread NormalXform_0 _S486 = _S481;

#line 2087
            float3 _S487 = xformNormal_0(&_S486, _S478);

#line 2093
            float3 ns_3 = normalize(_S479 * _S483 + float3(b1_2)  * _S485 + float3(b2_2)  * _S487);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 2094
                ns_2 = - ns_3;

#line 2094
            }
            else
            {

#line 2094
                ns_2 = ns_3;

#line 2094
            }

#line 2094
            p_20 = offsetRayT_0(shadingPointOffset_0(hit_1, _S443, _S446, _S449, _S483, _S485, _S487, b1_2, b2_2, envCol_0), envCol_0, _S452);

#line 2087
        }
        else
        {

#line 2087
            ns_2 = nOut_0;

#line 2087
            p_20 = _S473;

#line 2087
        }

#line 2099
        if(outside_1)
        {

#line 2099
            n_17 = ns_2;

#line 2099
        }
        else
        {

#line 2099
            n_17 = - ns_2;

#line 2099
        }


        uint _S488 = inst_5 + 2U;

#line 2102
        uint mi_2 = kernelContext_55->instances_0[_S488] * 48U;
        uint matFlags_0 = (as_type<uint>((kernelContext_55->materials_0[mi_2 + 35U])));
        float3 albedo_4 = float3(kernelContext_55->materials_0[mi_2], kernelContext_55->materials_0[mi_2 + 1U], kernelContext_55->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S489 = 8U * i0_2;
            uint _S490 = 8U * i1_1;
            uint _S491 = 8U * i2_1;

#line 2109
            albedo_3 = albedo_4 * (_S479 * float3(kernelContext_55->uvs_0[_S489 + 4U], kernelContext_55->uvs_0[_S489 + 5U], kernelContext_55->uvs_0[_S489 + 6U]) + float3(b1_2)  * float3(kernelContext_55->uvs_0[_S490 + 4U], kernelContext_55->uvs_0[_S490 + 5U], kernelContext_55->uvs_0[_S490 + 6U]) + float3(b2_2)  * float3(kernelContext_55->uvs_0[_S491 + 4U], kernelContext_55->uvs_0[_S491 + 5U], kernelContext_55->uvs_0[_S491 + 6U]));

#line 2105
        }
        else
        {

#line 2105
            albedo_3 = albedo_4;

#line 2105
        }

#line 2113
        uint texBase_0 = uint(kernelContext_55->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_55->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_55->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_55->materials_0[mi_2 + 13U]);

#line 2116
        float aniso_0;
        if(layeredBsdfCompiled_0)
        {

#line 2117
            aniso_0 = clamp(kernelContext_55->materials_0[mi_2 + 32U], 0.0f, 1.0f);

#line 2117
        }
        else
        {

#line 2117
            aniso_0 = 0.0f;

#line 2117
        }

#line 2117
        float anisoRot_0;
        if(layeredBsdfCompiled_0)
        {

#line 2118
            anisoRot_0 = kernelContext_55->materials_0[mi_2 + 33U];

#line 2118
        }
        else
        {

#line 2118
            anisoRot_0 = 0.0f;

#line 2118
        }
        if(layeredBsdfCompiled_0)
        {

#line 2119
            k_7 = uint(kernelContext_55->materials_0[mi_2 + 34U]);

#line 2119
        }
        else
        {

#line 2119
            k_7 = 0U;

#line 2119
        }
        if(layeredBsdfCompiled_0)
        {

#line 2120
            texCoat_0 = uint(kernelContext_55->materials_0[mi_2 + 36U]);

#line 2120
        }
        else
        {

#line 2120
            texCoat_0 = 0U;

#line 2120
        }

#line 2120
        uint texCoatRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2121
            texCoatRough_0 = uint(kernelContext_55->materials_0[mi_2 + 37U]);

#line 2121
        }
        else
        {

#line 2121
            texCoatRough_0 = 0U;

#line 2121
        }

#line 2121
        uint texSheenCol_0;
        if(layeredBsdfCompiled_0)
        {

#line 2122
            texSheenCol_0 = uint(kernelContext_55->materials_0[mi_2 + 38U]);

#line 2122
        }
        else
        {

#line 2122
            texSheenCol_0 = 0U;

#line 2122
        }

#line 2122
        uint texSheenRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2123
            texSheenRough_0 = uint(kernelContext_55->materials_0[mi_2 + 39U]);

#line 2123
        }
        else
        {

#line 2123
            texSheenRough_0 = 0U;

#line 2123
        }

#line 2123
        uint texTrans_0;
        if(transmissionCompiled_0)
        {

#line 2124
            texTrans_0 = uint(kernelContext_55->materials_0[mi_2 + 40U]);

#line 2124
        }
        else
        {

#line 2124
            texTrans_0 = 0U;

#line 2124
        }

#line 2124
        uint texSss_0;
        if(sssCompiled_0)
        {

#line 2125
            texSss_0 = uint(kernelContext_55->materials_0[mi_2 + 41U]);

#line 2125
        }
        else
        {

#line 2125
            texSss_0 = 0U;

#line 2125
        }

#line 2125
        uint texIrid_0;
        if(layeredBsdfCompiled_0)
        {

#line 2126
            texIrid_0 = uint(kernelContext_55->materials_0[mi_2 + 46U]);

#line 2126
        }
        else
        {

#line 2126
            texIrid_0 = 0U;

#line 2126
        }

#line 2126
        uint texIridThick_0;
        if(layeredBsdfCompiled_0)
        {

#line 2127
            texIridThick_0 = uint(kernelContext_55->materials_0[mi_2 + 47U]);

#line 2127
        }
        else
        {

#line 2127
            texIridThick_0 = 0U;

#line 2127
        }
        float2 _S492 = float2(1.0f) ;
        float3 _S493 = float3(1.0f) ;
        float3 _S494 = float3(1.0f, 0.5f, 1.0f);

#line 2130
        bool _S495;

#line 2141
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0) > 0U)
        {

#line 2141
            _S495 = true;

#line 2141
        }
        else
        {

#line 2141
            _S495 = aniso_0 > 9.9999997473787516e-05f;

#line 2141
        }

#line 2141
        bool _S496;

#line 2141
        bool _S497;

#line 2141
        bool _S498;

#line 2141
        bool _S499;

#line 2141
        bool _S500;

#line 2141
        bool _S501;

#line 2141
        bool _S502;

#line 2141
        bool _S503;

#line 2141
        bool _S504;

#line 2141
        bool useRwSss_0;

#line 2141
        bool _S505;

#line 2141
        bool hasUvTg_0;

#line 2141
        float texCoatMul_0;

#line 2141
        float texCoatRoughMul_0;

#line 2141
        float texSheenRoughMul_0;

#line 2141
        float texTransMul_0;

#line 2141
        float texSssMul_0;

#line 2141
        float texIridMul_0;

#line 2141
        float texIridThickVal_0;

#line 2141
        float3 albedo_5;

#line 2141
        float3 texEmission_0;

#line 2141
        float3 anisoTexVal_0;

#line 2141
        float3 texSheenColMul_0;

#line 2141
        float3 n_18;

#line 2141
        float3 uvTg_0;

#line 2141
        float2 texRM_0;

#line 2141
        if(_S495)
        {
            uint _S506 = 8U * i0_2;

#line 2143
            float2 uv0_2 = float2(kernelContext_55->uvs_0[_S506], kernelContext_55->uvs_0[_S506 + 1U]);
            uint _S507 = 8U * i1_1;
            uint _S508 = 8U * i2_1;
            float2 _S509 = float2(kernelContext_55->uvs_0[_S507], kernelContext_55->uvs_0[_S507 + 1U]) - uv0_2;

#line 2146
            float2 _S510 = float2(kernelContext_55->uvs_0[_S508], kernelContext_55->uvs_0[_S508 + 1U]) - uv0_2;

#line 2146
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S509 + float2(b2_2)  * _S510;


            float _S511 = _S509.x;

#line 2149
            float _S512 = _S510.y;

#line 2149
            float _S513 = _S511 * _S512;

#line 2149
            float _S514 = _S509.y;

#line 2149
            float _S515 = _S510.x;

#line 2149
            float uvPerWorld_0 = sqrt(abs(_S513 - _S514 * _S515) / max(length(_S450), 9.99999968265522539e-21f));
            float _S516 = st_2->pathLen_0;

#line 2150
            float _S517 = pf_0(27U, kernelContext_55);

#line 2150
            float footprint_1 = _S516 * _S517 / max(abs(dot(nOut_0, dir_2)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_55->uvs_0[_S506 + 2U], kernelContext_55->uvs_0[_S506 + 3U]);

#line 2156
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_55->uvs_0[_S507 + 2U], kernelContext_55->uvs_0[_S507 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_55->uvs_0[_S508 + 2U], kernelContext_55->uvs_0[_S508 + 3U]) - u10_0);

#line 2154
                }
                else
                {

#line 2154
                    texRM_0 = uv_2;

#line 2154
                }

#line 2154
                float3 _S518 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_55);

#line 2154
                albedo_5 = albedo_3 * _S518;

#line 2151
            }
            else
            {

#line 2151
                albedo_5 = albedo_3;

#line 2151
            }

#line 2163
            if(texMR_0 > 0U)
            {

#line 2163
                float3 _S519 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2163
                texRM_0 = _S519.yz;

#line 2163
            }
            else
            {

#line 2163
                texRM_0 = _S492;

#line 2163
            }

            if(texEm_0 > 0U)
            {

#line 2165
                float3 _S520 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2165
                texEmission_0 = _S520;

#line 2165
            }
            else
            {

#line 2165
                texEmission_0 = _S493;

#line 2165
            }

            if(layeredBsdfCompiled_0)
            {

#line 2167
                _S496 = k_7 > 0U;

#line 2167
            }
            else
            {

#line 2167
                _S496 = false;

#line 2167
            }

#line 2167
            if(_S496)
            {

#line 2167
                float3 _S521 = sampleTexture_0(k_7 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2167
                anisoTexVal_0 = _S521;

#line 2167
            }
            else
            {

#line 2167
                anisoTexVal_0 = _S494;

#line 2167
            }

            if(layeredBsdfCompiled_0)
            {

#line 2169
                _S497 = texCoat_0 > 0U;

#line 2169
            }
            else
            {

#line 2169
                _S497 = false;

#line 2169
            }

#line 2169
            if(_S497)
            {

#line 2169
                float3 _S522 = sampleTexture_0(texCoat_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2169
                texCoatMul_0 = _S522.x;

#line 2169
            }
            else
            {

#line 2169
                texCoatMul_0 = 1.0f;

#line 2169
            }

            if(layeredBsdfCompiled_0)
            {

#line 2171
                _S498 = texCoatRough_0 > 0U;

#line 2171
            }
            else
            {

#line 2171
                _S498 = false;

#line 2171
            }

#line 2171
            if(_S498)
            {

#line 2171
                float3 _S523 = sampleTexture_0(texCoatRough_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2171
                texCoatRoughMul_0 = _S523.y;

#line 2171
            }
            else
            {

#line 2171
                texCoatRoughMul_0 = 1.0f;

#line 2171
            }

            if(layeredBsdfCompiled_0)
            {

#line 2173
                _S499 = texSheenCol_0 > 0U;

#line 2173
            }
            else
            {

#line 2173
                _S499 = false;

#line 2173
            }

#line 2173
            if(_S499)
            {

#line 2173
                float3 _S524 = sampleTexture_0(texSheenCol_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2173
                texSheenColMul_0 = _S524;

#line 2173
            }
            else
            {

#line 2173
                texSheenColMul_0 = _S493;

#line 2173
            }

            if(layeredBsdfCompiled_0)
            {

#line 2175
                _S500 = texSheenRough_0 > 0U;

#line 2175
            }
            else
            {

#line 2175
                _S500 = false;

#line 2175
            }

#line 2175
            if(_S500)
            {

#line 2175
                float3 _S525 = sampleTexture_0(texSheenRough_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2175
                texSheenRoughMul_0 = _S525.x;

#line 2175
            }
            else
            {

#line 2175
                texSheenRoughMul_0 = 1.0f;

#line 2175
            }

            if(transmissionCompiled_0)
            {

#line 2177
                _S501 = texTrans_0 > 0U;

#line 2177
            }
            else
            {

#line 2177
                _S501 = false;

#line 2177
            }

#line 2177
            if(_S501)
            {

#line 2177
                float3 _S526 = sampleTexture_0(texTrans_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2177
                texTransMul_0 = _S526.x;

#line 2177
            }
            else
            {

#line 2177
                texTransMul_0 = 1.0f;

#line 2177
            }

            if(sssCompiled_0)
            {

#line 2179
                _S502 = texSss_0 > 0U;

#line 2179
            }
            else
            {

#line 2179
                _S502 = false;

#line 2179
            }

#line 2179
            if(_S502)
            {

#line 2179
                float3 _S527 = sampleTexture_0(texSss_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2179
                texSssMul_0 = _S527.x;

#line 2179
            }
            else
            {

#line 2179
                texSssMul_0 = 1.0f;

#line 2179
            }

            if(layeredBsdfCompiled_0)
            {

#line 2181
                _S503 = texIrid_0 > 0U;

#line 2181
            }
            else
            {

#line 2181
                _S503 = false;

#line 2181
            }

#line 2181
            if(_S503)
            {

#line 2181
                float3 _S528 = sampleTexture_0(texIrid_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2181
                texIridMul_0 = _S528.x;

#line 2181
            }
            else
            {

#line 2181
                texIridMul_0 = 1.0f;

#line 2181
            }

            if(layeredBsdfCompiled_0)
            {

#line 2183
                _S504 = texIridThick_0 > 0U;

#line 2183
            }
            else
            {

#line 2183
                _S504 = false;

#line 2183
            }

#line 2183
            if(_S504)
            {

#line 2183
                float3 _S529 = sampleTexture_0(texIridThick_0 - 1U, uv_2, footprint_1, kernelContext_55);

#line 2183
                texIridThickVal_0 = _S529.y;

#line 2183
            }
            else
            {

#line 2183
                texIridThickVal_0 = 1.0f;

#line 2183
            }

            bool _S530 = texNm_1 > 0U;

#line 2185
            if(_S530)
            {

#line 2185
                useRwSss_0 = true;

#line 2185
            }
            else
            {

#line 2185
                if(layeredBsdfCompiled_0)
                {

#line 2185
                    useRwSss_0 = aniso_0 > 9.9999997473787516e-05f;

#line 2185
                }
                else
                {

#line 2185
                    useRwSss_0 = false;

#line 2185
                }

#line 2185
            }

#line 2185
            if(useRwSss_0)
            {

                float det_1 = _S513 - _S515 * _S514;

#line 2188
                float3 _S531 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S512)  - e2_1 * float3(_S514) ) / _S531;
                float3 dPdv_1 = (e2_1 * float3(_S511)  - e1_1 * float3(_S515) ) / _S531;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2192
                    _S505 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2192
                }
                else
                {

#line 2192
                    _S505 = false;

#line 2192
                }

#line 2192
                if(_S505)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S530)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2200
                            n_18 = - bt_2;

#line 2200
                        }
                        else
                        {

#line 2200
                            n_18 = bt_2;

#line 2200
                        }

#line 2200
                        float3 _S532 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_55);

                        float3 nt_1 = _S532 * float3(2.0f)  - float3(1.0f) ;
                        uint _S533 = mi_2 + 14U;

#line 2203
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_55->materials_0[_S533]))  * tg_3 + float3((nt_1.y * kernelContext_55->materials_0[_S533]))  * n_18 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 2204
                            uvTg_0 = ns_4;

#line 2204
                        }
                        else
                        {

#line 2204
                            uvTg_0 = - ns_4;

#line 2204
                        }

#line 2204
                        n_18 = uvTg_0;

#line 2197
                    }
                    else
                    {

#line 2197
                        n_18 = n_17;

#line 2197
                    }

#line 2197
                    hasUvTg_0 = true;

#line 2197
                    uvTg_0 = tg_3;

#line 2192
                }
                else
                {

#line 2192
                    n_18 = n_17;

#line 2192
                    hasUvTg_0 = false;

#line 2192
                    uvTg_0 = _S425;

#line 2192
                }

#line 2185
            }
            else
            {

#line 2185
                n_18 = n_17;

#line 2185
                hasUvTg_0 = false;

#line 2185
                uvTg_0 = _S425;

#line 2185
            }

#line 2141
        }
        else
        {

#line 2141
            n_18 = n_17;

#line 2141
            texEmission_0 = _S493;

#line 2141
            texRM_0 = _S492;

#line 2141
            texTransMul_0 = 1.0f;

#line 2141
            texSssMul_0 = 1.0f;

#line 2141
            hasUvTg_0 = false;

#line 2141
            uvTg_0 = _S425;

#line 2141
            anisoTexVal_0 = _S494;

#line 2141
            texCoatMul_0 = 1.0f;

#line 2141
            texCoatRoughMul_0 = 1.0f;

#line 2141
            texSheenColMul_0 = _S493;

#line 2141
            texSheenRoughMul_0 = 1.0f;

#line 2141
            texIridMul_0 = 1.0f;

#line 2141
            texIridThickVal_0 = 1.0f;

#line 2141
            albedo_5 = albedo_3;

#line 2141
        }

#line 2211
        float woN_0 = dot(n_18, wo_2);

#line 2211
        float3 n_19;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2212
            n_19 = normalize(n_18 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2212
        }
        else
        {

#line 2212
            n_19 = n_18;

#line 2212
        }


        float3 _S534 = float3(kernelContext_55->materials_0[mi_2 + 3U], kernelContext_55->materials_0[mi_2 + 4U], kernelContext_55->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2217
            uint _S535 = emitMask_0(_S436, kernelContext_55);

#line 2217
            uint _S536 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_55);

#line 2217
            _S496 = (_S535 & _S536) == 0U;

#line 2217
        }
        else
        {

#line 2217
            _S496 = false;

#line 2217
        }

#line 2217
        float3 le_1;

#line 2217
        if(_S496)
        {

#line 2217
            le_1 = _S425;

#line 2217
        }
        else
        {

#line 2217
            le_1 = _S534;

#line 2217
        }

#line 2217
        float3 _S537 = float3(0.0f) ;

#line 2217
        float dispersion_1;

#line 2217
        uint objMat_4;

        if(any(le_1 > _S537))
        {

            uint eb_0 = kernelContext_55->instances_0[_S437] & 16777215U;

            bool _S538 = eb_0 != 0U;

#line 2224
            if(_S538)
            {
                uint triIdx_1 = eb_0 - 1U + _S439;
                uint e_2 = triIdx_1 * 16U;

                float _S539 = max(abs(_S451), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S539, kernelContext_55->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2233
                        if(st_2->restir_1)
                        {

#line 2233
                            _S497 = _S474;

#line 2233
                        }
                        else
                        {

#line 2233
                            _S497 = false;

#line 2233
                        }

#line 2233
                        _S497 = !_S497;

#line 2233
                    }
                    else
                    {

#line 2233
                        _S497 = false;

#line 2233
                    }

#line 2233
                    if(_S497)
                    {

#line 2233
                        _S498 = kernelContext_55->params_0[int(111)] > 0U;

#line 2233
                    }
                    else
                    {

#line 2233
                        _S498 = false;

#line 2233
                    }

#line 2233
                    if(_S498)
                    {
                        if(_S539 > 9.9999997473787516e-06f)
                        {

#line 2235
                            _S499 = spHit_0 > 0.0f;

#line 2235
                        }
                        else
                        {

#line 2235
                            _S499 = false;

#line 2235
                        }

#line 2235
                        if(_S499)
                        {

#line 2235
                            float _S540 = lightTreePdf_0(triIdx_1, org_2, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_55);


                            float pl_2 = st_2->prevPTree_0 * _S540 * _S452 * _S452 / (max(kernelContext_55->emitters_0[e_2 + 12U], 1.00000000317107685e-30f) * _S539);
                            float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_2 * pl_2;
                            if(den_1 > 0.0f)
                            {

#line 2240
                                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 2240
                            }
                            else
                            {

#line 2240
                                wB_0 = 1.0f;

#line 2240
                            }

#line 2235
                        }
                        else
                        {

#line 2235
                            wB_0 = 1.0f;

#line 2235
                        }

#line 2233
                    }
                    else
                    {

#line 2245
                        if(st_2->restir_1)
                        {

#line 2245
                            _S499 = _S474;

#line 2245
                        }
                        else
                        {

#line 2245
                            _S499 = false;

#line 2245
                        }

#line 2245
                        if(_S499)
                        {

#line 2245
                            wB_0 = 1.0f;

#line 2245
                        }
                        else
                        {

#line 2245
                            wB_0 = 1.0f - envPickP_0;

#line 2245
                        }

#line 2245
                        float pl_3 = wB_0 * kernelContext_55->emitters_0[e_2 + 13U] * _S452 * _S452 / (kernelContext_55->emitters_0[e_2 + 12U] * _S539);

#line 2245
                        wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3);

#line 2233
                    }

#line 2231
                }
                else
                {

#line 2231
                    wB_0 = 1.0f;

#line 2231
                }

#line 2221
                float _S541 = wB_0;

#line 2221
                wB_0 = spHit_0;

#line 2221
                dispersion_1 = _S541;


            }
            else
            {

#line 2224
                wB_0 = 1.0f;

#line 2224
                dispersion_1 = 1.0f;

#line 2224
            }

#line 2251
            float3 emitContrib_0 = thr_1 * (le_1 * float3(wB_0) ) * float3(dispersion_1) ;

#line 2251
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, emitContrib_0, kernelContext_55);

            if(alive_0)
            {
                if(_S538)
                {

#line 2255
                    objMat_4 = emitterLightGroup_0(kernelContext_55->emitters_0[(eb_0 - 1U + _S439) * 16U + 15U]);

#line 2255
                }
                else
                {

#line 2255
                    objMat_4 = 0U;

#line 2255
                }

#line 2255
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_55);

#line 2253
            }

#line 2258
            if(_S474)
            {

#line 2258
                _S497 = st_2->gi_0;

#line 2258
            }
            else
            {

#line 2258
                _S497 = false;

#line 2258
            }

#line 2258
            if(_S497)
            {


                uint _S542 = restirScratch_0(pixel_10) + 18U;

#line 2262
                objMat_4 = 0U;
                for(;;)
                {

#line 2263
                    if(objMat_4 < 3U)
                    {
                    }
                    else
                    {

#line 2263
                        break;
                    }

#line 2264
                    float device* _S543 = kernelContext_55->restir_0+(_S542 + objMat_4);

#line 2264
                    *_S543 = *_S543 + emitContrib_0[objMat_4];

#line 2263
                    objMat_4 = objMat_4 + 1U;

#line 2263
                }

#line 2258
            }

#line 2219
        }

#line 2267
        float metallic_3 = kernelContext_55->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_55->materials_0[mi_2 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2269
            wB_0 = clamp(kernelContext_55->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2269
        }
        else
        {

#line 2269
            wB_0 = 0.0f;

#line 2269
        }
        float ior_3 = kernelContext_55->materials_0[mi_2 + 9U];
        if(transmissionCompiled_0)
        {

#line 2271
            dispersion_1 = kernelContext_55->materials_0[mi_2 + 21U];

#line 2271
        }
        else
        {

#line 2271
            dispersion_1 = 0.0f;

#line 2271
        }
        if(transmissionCompiled_0)
        {

#line 2272
            _S497 = dispersion_1 > 0.0f;

#line 2272
        }
        else
        {

#line 2272
            _S497 = false;

#line 2272
        }

#line 2272
        if(_S497)
        {

#line 2272
            _S498 = wB_0 > 0.0f;

#line 2272
        }
        else
        {

#line 2272
            _S498 = false;

#line 2272
        }

#line 2272
        float ior_4;

#line 2272
        float lambda_2;

#line 2272
        float3 thr_2;

#line 2272
        if(_S498)
        {

#line 2278
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_55->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_3 = thr_1 * spectralWeight_0(lambda_3);

#line 2283
                ior_4 = lambda_3;

#line 2283
                thr_2 = thr_3;

#line 2278
            }
            else
            {

#line 2278
                ior_4 = lambda_1;

#line 2278
                thr_2 = thr_1;

#line 2278
            }

#line 1911
            float _S544 = ior_4;

#line 1911
            ior_4 = dispersiveIor_0(ior_3, dispersion_1, ior_4);

#line 1911
            lambda_2 = _S544;

#line 2272
        }
        else
        {

#line 2272
            ior_4 = ior_3;

#line 2272
            lambda_2 = lambda_1;

#line 2272
            thr_2 = thr_1;

#line 2272
        }

#line 2289
        if(_S474)
        {

#line 2289
            _S499 = st_2->gi_0;

#line 2289
        }
        else
        {

#line 2289
            _S499 = false;

#line 2289
        }

#line 2289
        if(_S499)
        {

#line 2289
            _S500 = wB_0 > 0.0f;

#line 2289
        }
        else
        {

#line 2289
            _S500 = false;

#line 2289
        }

#line 2289
        if(_S500)
        {

#line 2290
            *(kernelContext_55->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2289
        }

        float _S545 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2291
        float eta_3;
        if(outside_1)
        {

#line 2292
            eta_3 = ior_4;

#line 2292
        }
        else
        {

#line 2292
            eta_3 = 1.0f / ior_4;

#line 2292
        }

#line 2292
        float sss_0;

        if(sssCompiled_0)
        {

#line 2294
            sss_0 = clamp(kernelContext_55->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2294
        }
        else
        {

#line 2294
            sss_0 = 0.0f;

#line 2294
        }

#line 2294
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 2295
            sssRad_1 = float3(kernelContext_55->materials_0[mi_2 + 25U], kernelContext_55->materials_0[mi_2 + 26U], kernelContext_55->materials_0[mi_2 + 27U]);

#line 2295
        }
        else
        {

#line 2295
            sssRad_1 = _S425;

#line 2295
        }
        float _S546 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));
        if(sssCompiled_0)
        {

#line 2297
            _S501 = outside_1;

#line 2297
        }
        else
        {

#line 2297
            _S501 = false;

#line 2297
        }

#line 2297
        if(_S501)
        {

#line 2297
            _S502 = sss_0 > 0.0010000000474974513f;

#line 2297
        }
        else
        {

#line 2297
            _S502 = false;

#line 2297
        }

#line 2297
        if(_S502)
        {

#line 2297
            _S503 = _S546 > 9.9999997473787516e-06f;

#line 2297
        }
        else
        {

#line 2297
            _S503 = false;

#line 2297
        }

#line 2297
        if(_S503)
        {

#line 2297
            _S504 = metallic_3 < 0.99900001287460327f;

#line 2297
        }
        else
        {

#line 2297
            _S504 = false;

#line 2297
        }

#line 2297
        if(_S504)
        {

#line 2297
            useRwSss_0 = wB_0 < 0.99900001287460327f;

#line 2297
        }
        else
        {

#line 2297
            useRwSss_0 = false;

#line 2297
        }

#line 2297
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2298
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2298
        }
        else
        {

#line 2298
            sssEff_0 = 0.0f;

#line 2298
        }

        thread float3 T_2;

#line 2300
        thread float3 B_2;


        if(layeredBsdfCompiled_0)
        {

#line 2303
            _S505 = aniso_0 > 9.9999997473787516e-05f;

#line 2303
        }
        else
        {

#line 2303
            _S505 = false;

#line 2303
        }

#line 2303
        float alphaX_1;

#line 2303
        float2 qLobe_0;

#line 2303
        if(_S505)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_19 * float3(dot(n_19, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S547 = normalize(tg_4);

#line 2310
                    T_2 = _S547;
                    B_2 = cross(n_19, _S547);

#line 2308
                }
                else
                {

#line 2315
                    basis_0(n_19, &T_2, &B_2);

#line 2308
                }

#line 2305
            }
            else
            {

#line 2320
                basis_0(n_19, &T_2, &B_2);

#line 2305
            }

#line 2322
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S548 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S549 = mapDir_1.x;

#line 2332
                    float _S550 = mapDir_1.y;

#line 2332
                    qLobe_0 = float2(cs_1 * _S549 - sn_0 * _S550, sn_0 * _S549 + cs_1 * _S550);

#line 2329
                }
                else
                {

#line 2329
                    qLobe_0 = _S548;

#line 2329
                }

#line 2329
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2325
            }
            else
            {

#line 2325
                qLobe_0 = _S548;

#line 2325
                alphaX_1 = aniso_0;

#line 2325
            }

#line 2336
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_19, tRot_0);

#line 2338
            alphaX_1 = max(mix(_S545, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2303
        }
        else
        {

#line 2344
            basis_0(n_19, &T_2, &B_2);

#line 2344
            alphaX_1 = _S545;

#line 2303
        }

#line 2346
        float _S551 = max(dot(wo_2, n_19), 9.9999997473787516e-05f);

#line 2346
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S551);
        float fSel_1 = fresnelDielectric_0(_S551, ior_4);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_3;
        (&surf_3)->alpha_5 = _S545;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S545;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_2 = ior_4;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S545 * _S545));

#line 2358
        bool _S552;
        if(kernelContext_55->params_0[int(29)] != 0U)
        {

#line 2359
            _S552 = wB_0 < 1.0f;

#line 2359
        }
        else
        {

#line 2359
            _S552 = false;

#line 2359
        }

#line 2359
        float _S553;
        if(_S552)
        {

#line 2360
            float _S554 = ggxAlbedo_0(_S551, alphaEff_0, kernelContext_55);

#line 2360
            _S553 = fSel_1 * _S554;

#line 2360
        }
        else
        {

#line 2360
            _S553 = fSel_1;

#line 2360
        }

#line 2359
        (&surf_3)->fSelEval_0 = _S553;

#line 2364
        (&surf_3)->tComp_0 = 1.0f;

#line 2364
        bool _S555;
        if(transmissionCompiled_0)
        {

#line 2365
            _S555 = kernelContext_55->params_0[int(29)] != 0U;

#line 2365
        }
        else
        {

#line 2365
            _S555 = false;

#line 2365
        }

#line 2365
        bool _S556;

#line 2365
        if(_S555)
        {

#line 2365
            _S556 = wB_0 > 0.0f;

#line 2365
        }
        else
        {

#line 2365
            _S556 = false;

#line 2365
        }

#line 2365
        bool _S557;

#line 2365
        if(_S556)
        {

#line 2365
            _S557 = rough_1 > 0.0f;

#line 2365
        }
        else
        {

#line 2365
            _S557 = false;

#line 2365
        }

#line 2365
        if(_S557)
        {

#line 2365
            float _S558 = dielectricAlbedo_0(_S551, rough_1, ior_4, outside_1, kernelContext_55);
            (&surf_3)->tComp_0 = 1.0f / max(_S558, 0.10000000149011612f);

#line 2365
        }

#line 2365
        bool _S559;

#line 2365
        bool _S560;

#line 2365
        bool _S561;

#line 2365
        float coatF_0;

#line 2365
        float metallic_4;

#line 2365
        float transmission_2;

#line 2365
        float diffSurfaceShare_0;

#line 2365
        float fSel_2;

#line 2365
        float3 p_21;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2371
                coatF_0 = clamp(kernelContext_55->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2371
            }
            else
            {

#line 2371
                coatF_0 = 0.0f;

#line 2371
            }

#line 2371
            (&surf_3)->coat_0 = coatF_0;
            float coatR_0 = clamp(kernelContext_55->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S551, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_55->params_0[int(29)] != 0U)
            {

#line 2376
                _S559 = ((&surf_3)->coat_0) > 0.0f;

#line 2376
            }
            else
            {

#line 2376
                _S559 = false;

#line 2376
            }
            if(_S559)
            {

#line 2377
                float _S562 = ggxAlbedo_0(_S551, (&surf_3)->coatAlpha_0, kernelContext_55);

#line 2377
                metallic_4 = (&surf_3)->coatP_0 * _S562;

#line 2377
            }
            else
            {

#line 2377
                metallic_4 = (&surf_3)->coatP_0;

#line 2377
            }

#line 2376
            (&surf_3)->coatAtten_0 = metallic_4;


            if(outside_1)
            {

#line 2379
                p_21 = float3(kernelContext_55->materials_0[mi_2 + 18U], kernelContext_55->materials_0[mi_2 + 19U], kernelContext_55->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2379
            }
            else
            {

#line 2379
                p_21 = _S425;

#line 2379
            }

#line 2379
            (&surf_3)->sheenColor_0 = p_21;
            float _S563 = max(p_21.x, max(p_21.y, p_21.z));
            float _S564 = max(kernelContext_55->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S564 * _S564;
            if(_S563 > 0.0f)
            {

#line 2383
                float _S565 = sheenAlbedo_0(_S551, _S564, kernelContext_55);

#line 2383
                transmission_2 = _S563 * _S565;

#line 2383
            }
            else
            {

#line 2383
                transmission_2 = 0.0f;

#line 2383
            }

#line 2383
            (&surf_3)->sheenP_0 = transmission_2;
            if(outside_1)
            {

#line 2384
                diffSurfaceShare_0 = clamp(kernelContext_55->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 2384
            }
            else
            {

#line 2384
                diffSurfaceShare_0 = 0.0f;

#line 2384
            }

#line 2384
            (&surf_3)->iridescence_0 = diffSurfaceShare_0;
            (&surf_3)->iridescenceIor_0 = max(kernelContext_55->materials_0[mi_2 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_55->materials_0[mi_2 + 44U], kernelContext_55->materials_0[mi_2 + 45U], texIridThickVal_0);
            if(diffSurfaceShare_0 > 0.0f)
            {

#line 2387
                _S560 = metallic_3 < 1.0f;

#line 2387
            }
            else
            {

#line 2387
                _S560 = false;

#line 2387
            }

#line 2387
            if(_S560)
            {

#line 2387
                _S561 = wB_0 < 1.0f;

#line 2387
            }
            else
            {

#line 2387
                _S561 = false;

#line 2387
            }

#line 2387
            if(_S561)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S551, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_5);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_55->params_0[int(29)] != 0U)
                {

#line 2393
                    float _S566 = ggxAlbedo_0(_S551, alphaEff_0, kernelContext_55);

#line 2393
                    fSel_2 = fSel_3 * _S566;

#line 2393
                }
                else
                {

#line 2393
                    fSel_2 = fSel_3;

#line 2393
                }

#line 2393
                (&surf_3)->fSelEval_0 = fSel_2;

#line 2393
                fSel_2 = fSel_3;

#line 2387
            }
            else
            {

#line 2387
                fSel_2 = fSel_1;

#line 2387
            }

#line 2387
            coatF_0 = coatF_1;

#line 2368
        }
        else
        {

#line 2398
            (&surf_3)->coat_0 = 0.0f;
            (&surf_3)->coatAlpha_0 = 1.0f;
            (&surf_3)->coatP_0 = 0.0f;
            (&surf_3)->coatAtten_0 = 0.0f;
            (&surf_3)->sheenColor_0 = _S425;
            (&surf_3)->sheenAlpha_0 = 1.0f;
            (&surf_3)->sheenP_0 = 0.0f;
            (&surf_3)->iridescence_0 = 0.0f;
            (&surf_3)->iridescenceIor_0 = 1.2999999523162842f;
            (&surf_3)->iridescenceThickness_0 = 0.0f;

#line 2407
            fSel_2 = fSel_1;

#line 2407
            coatF_0 = 0.039999999105930328f;

#line 2368
        }

#line 2415
        if(sssCompiled_0)
        {

#line 2415
            _S559 = sssEff_0 > 0.0f;

#line 2415
        }
        else
        {

#line 2415
            _S559 = false;

#line 2415
        }

#line 2415
        float neeSurfaceScale_0;

#line 2415
        float fSel_4;

#line 2415
        float pSssBranch_0;

#line 2415
        float3 n_20;

#line 2415
        float3 woL_8;

#line 2415
        float3 ng_2;

#line 2415
        float3 hit_2;

#line 2415
        float3 thr_4;

#line 2415
        float3 albedo_6;

#line 2415
        if(_S559)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_3) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S567 = Rng_next_0(&rng_6);

#line 2419
            if(_S567 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2421
                thread float3 ngExit_1;

#line 2421
                thread float3 nExit_1;

#line 2421
                thread float3 rwThr_1;

#line 2421
                bool _S568 = randomWalkSss_0(_S436, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_55);
                if(!_S568)
                {

#line 2422
                    lambda_1 = lambda_2;

#line 2422
                    alive_0 = false;

#line 2422
                    thr_1 = thr_2;
                    break;
                }


                float3 _S569 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S570 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2435
                (&surf_3)->albedo_2 = _S493;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S425;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2445
                metallic_4 = 0.0f;

#line 2445
                transmission_2 = 0.0f;

#line 2445
                p_21 = _S569;

#line 2445
                n_20 = nExit_1;

#line 2445
                woL_8 = _S570;

#line 2445
                diffSurfaceShare_0 = 1.0f;

#line 2445
                neeSurfaceScale_0 = 1.0f;

#line 2445
                ng_2 = ngExit_1;

#line 2445
                hit_2 = pExit_1;

#line 2445
                fSel_4 = 0.0f;

#line 2445
                pSssBranch_0 = 0.0f;

#line 2445
                thr_4 = thr_5;

#line 2445
                albedo_6 = _S493;

#line 2419
            }
            else
            {

#line 2450
                float _S571 = 1.0f - sssEff_0;
                float _S572 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2451
                metallic_4 = metallic_3;

#line 2451
                transmission_2 = wB_0;

#line 2451
                p_21 = p_20;

#line 2451
                n_20 = n_19;

#line 2451
                woL_8 = woL_7;

#line 2451
                diffSurfaceShare_0 = _S571;

#line 2451
                neeSurfaceScale_0 = _S572;

#line 2451
                ng_2 = envCol_0;

#line 2451
                hit_2 = hit_1;

#line 2451
                fSel_4 = fSel_2;

#line 2451
                pSssBranch_0 = pSssBranch_1;

#line 2451
                thr_4 = thr_2;

#line 2451
                albedo_6 = albedo_5;

#line 2419
            }

#line 2415
        }
        else
        {

#line 2415
            metallic_4 = metallic_3;

#line 2415
            transmission_2 = wB_0;

#line 2415
            p_21 = p_20;

#line 2415
            n_20 = n_19;

#line 2415
            woL_8 = woL_7;

#line 2415
            diffSurfaceShare_0 = 1.0f;

#line 2415
            neeSurfaceScale_0 = 1.0f;

#line 2415
            ng_2 = envCol_0;

#line 2415
            hit_2 = hit_1;

#line 2415
            fSel_4 = fSel_2;

#line 2415
            pSssBranch_0 = 0.0f;

#line 2415
            thr_4 = thr_2;

#line 2415
            albedo_6 = albedo_5;

#line 2415
        }

#line 2457
        if(nrcCompiled_0)
        {

#line 2457
            _S560 = kernelContext_55->params_0[int(44)] != 0U;

#line 2457
        }
        else
        {

#line 2457
            _S560 = false;

#line 2457
        }

#line 2457
        if(_S560)
        {

#line 2457
            _S561 = _S474;

#line 2457
        }
        else
        {

#line 2457
            _S561 = false;

#line 2457
        }

#line 2457
        bool _S573;

#line 2457
        if(_S561)
        {

#line 2457
            _S573 = cls_4 == 0U;

#line 2457
        }
        else
        {

#line 2457
            _S573 = false;

#line 2457
        }

#line 2457
        bool _S574;

#line 2457
        if(_S573)
        {

#line 2457
            _S574 = !st_2->gi_0;

#line 2457
        }
        else
        {

#line 2457
            _S574 = false;

#line 2457
        }

#line 2457
        bool _S575;

#line 2457
        if(_S574)
        {

#line 2457
            bool _S576 = nrcFallback_0(pixel_10, kernelContext_55);

#line 2457
            _S575 = !_S576;

#line 2457
        }
        else
        {

#line 2457
            _S575 = false;

#line 2457
        }

#line 2457
        bool _S577;
        if(_S575)
        {

#line 2458
            _S577 = metallic_4 == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S577 = false;

#line 2458
        }

#line 2458
        bool _S578;

#line 2458
        if(_S577)
        {

#line 2458
            _S578 = transmission_2 == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S578 = false;

#line 2458
        }

#line 2458
        bool _S579;

#line 2458
        if(_S578)
        {

#line 2458
            _S579 = ((&surf_3)->coat_0) == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S579 = false;

#line 2458
        }

#line 2458
        bool _S580;

#line 2458
        if(_S579)
        {

#line 2458
            _S580 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S580 = false;

#line 2458
        }

#line 2458
        bool nrcCut_0;

#line 2458
        if(_S580)
        {

#line 2458
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2458
        }
        else
        {

#line 2458
            nrcCut_0 = false;

#line 2458
        }

#line 2458
        bool _S581;

#line 2464
        if(restirCompiled_0)
        {

#line 2464
            _S581 = _S438;

#line 2464
        }
        else
        {

#line 2464
            _S581 = false;

#line 2464
        }

#line 2464
        bool _S582;

#line 2464
        if(_S581)
        {

#line 2464
            _S582 = kernelContext_55->params_0[int(36)] != 0U;

#line 2464
        }
        else
        {

#line 2464
            _S582 = false;

#line 2464
        }

#line 2464
        bool _S583;

#line 2464
        bool _S584;

#line 2464
        bool chooseEnv_0;

#line 2464
        bool isTrans_0;

#line 2464
        bool _S585;

#line 2464
        bool reDI_0;

#line 2464
        bool ok_0;

#line 2464
        bool ok_1;

#line 2464
        float camDepth_0;

#line 2464
        if(_S582)
        {
            uint objMat_5 = packObjMat_0(_S436 + 1U, kernelContext_55->instances_0[_S488] + 1U);

#line 2466
            float _S586 = pf_0(11U, kernelContext_55);

#line 2466
            float _S587 = pf_0(15U, kernelContext_55);

#line 2466
            float _S588 = pf_0(19U, kernelContext_55);
            float3 camOrg_0 = float3(_S586, _S587, _S588);

#line 2467
            float _S589 = pf_0(10U, kernelContext_55);

#line 2467
            float _S590 = pf_0(14U, kernelContext_55);

#line 2467
            float _S591 = pf_0(18U, kernelContext_55);

            float _S592 = max(dot(p_21 - camOrg_0, - float3(_S589, _S590, _S591)), 0.0f);

#line 2469
            float _S593 = pf_0(3U, kernelContext_55);
            if(_S593 == 0.0f)
            {

#line 2470
                _S583 = transmission_2 == 0.0f;

#line 2470
            }
            else
            {

#line 2470
                _S583 = false;

#line 2470
            }

#line 2470
            if(_S583)
            {

#line 2470
                _S584 = sssEff_0 <= 0.0099999997764825821f;

#line 2470
            }
            else
            {

#line 2470
                _S584 = false;

#line 2470
            }

#line 2470
            if(_S584)
            {

#line 2470
                chooseEnv_0 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 2470
            }
            else
            {

#line 2470
                chooseEnv_0 = false;

#line 2470
            }
            if(chooseEnv_0)
            {

#line 2471
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2471
                    isTrans_0 = true;

#line 2471
                }
                else
                {

#line 2471
                    isTrans_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2471
                }

#line 2471
            }
            else
            {

#line 2471
                isTrans_0 = false;

#line 2471
            }
            if(isTrans_0)
            {

#line 2472
                _S585 = (kernelContext_55->params_0[int(36)] & 1U) != 0U;

#line 2472
            }
            else
            {

#line 2472
                _S585 = false;

#line 2472
            }

#line 2472
            if(_S585)
            {

#line 2472
                reDI_0 = emitterCount_1 > 0U;

#line 2472
            }
            else
            {

#line 2472
                reDI_0 = false;

#line 2472
            }

            if(isTrans_0)
            {

#line 2474
                ok_0 = (kernelContext_55->params_0[int(36)] & 2U) != 0U;

#line 2474
            }
            else
            {

#line 2474
                ok_0 = false;

#line 2474
            }

#line 2474
            if(ok_0)
            {

#line 2474
                ok_1 = !alive_0;

#line 2474
            }
            else
            {

#line 2474
                ok_1 = false;

#line 2474
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = ok_1;
            if(isTrans_0)
            {

#line 2477
                restirGbuffer_0(pixel_10, p_21, n_20, _S592, (&surf_3)->alpha_5, objMat_5, kernelContext_55);


                if(ok_1)
                {

#line 2480
                    thread Surface_0 _S594 = surf_3;

#line 2480
                    restirGIPrepare_0(pixel_10, objMat_5, p_21, n_20, _S592, &_S594, T_2, B_2, woL_8, &rng_6, kernelContext_55);

#line 2480
                }

#line 2477
            }
            else
            {

#line 2477
                restirClear_0(pixel_10, kernelContext_55);

#line 2477
            }

#line 2477
            objMat_4 = objMat_5;

#line 2477
            camDepth_0 = _S592;

#line 2464
        }
        else
        {

#line 2464
            reDI_0 = false;

#line 2464
            objMat_4 = 0U;

#line 2464
            camDepth_0 = 0.0f;

#line 2464
        }

#line 2487
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_55->params_0[int(43)] * 1759714724U);

#line 2487
        uint _S595 = recvMask_0(_S436, kernelContext_55);

        if(!alive_0)
        {

#line 2489
            _S583 = !reDI_0;

#line 2489
        }
        else
        {

#line 2489
            _S583 = false;

#line 2489
        }

#line 2489
        bool refracted_0;

#line 2489
        bool haveShadow_0;

#line 2489
        float uc_1;

#line 2489
        float us_0;

#line 2489
        float g1_0;

#line 2489
        float pTree_0;

#line 2489
        float pEnvCat_0;

#line 2489
        uint lobeCls_0;

#line 2489
        uint cls_5;

#line 2489
        float3 wiL_7;

#line 2489
        float3 w_11;

#line 2489
        float3 wiL_8;

#line 2489
        float3 w_12;

#line 2489
        if(_S583)
        {


            uint treeNodes_1 = kernelContext_55->params_0[int(111)];
            uint distantCount_0 = kernelContext_55->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_20);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 2497
                _S584 = transmission_2 > 0.0f;

#line 2497
            }
            else
            {

#line 2497
                _S584 = false;

#line 2497
            }

#line 2497
            if(_S584)
            {

#line 2497
                chooseEnv_0 = metallic_4 < 1.0f;

#line 2497
            }
            else
            {

#line 2497
                chooseEnv_0 = false;

#line 2497
            }

#line 2497
            if(chooseEnv_0)
            {

#line 2497
                isTrans_0 = _S545 >= 0.0020000000949949026f;

#line 2497
            }
            else
            {

#line 2497
                isTrans_0 = false;

#line 2497
            }
            uint treeBase_3 = 2U * emitterCount_1;

            if(treeNodes_1 > 0U)
            {

#line 2500
                float _S596 = lightTreeImportance_0(treeBase_3, 0U, p_21, nTree_0, isTrans_0, kernelContext_55);

#line 2500
                uc_1 = _S596;

#line 2500
            }
            else
            {

#line 2500
                uc_1 = 0.0f;

#line 2500
            }

            if(distantCount_0 > 0U)
            {

#line 2502
                lobeCls_0 = 0U;

#line 2502
                us_0 = 0.0f;

                for(;;)
                {

#line 2504
                    if(lobeCls_0 < _S430)
                    {
                    }
                    else
                    {

#line 2504
                        break;
                    }
                    uint o_10 = lobeCls_0 * 20U;
                    if(kernelContext_55->lights_0[o_10] != 1U)
                    {

#line 2507
                        _S585 = true;

#line 2507
                    }
                    else
                    {

#line 2507
                        _S585 = (kernelContext_55->lights_0[o_10 + 14U] & _S595) == 0U;

#line 2507
                    }

#line 2507
                    if(_S585)
                    {

#line 2508
                        lobeCls_0 = lobeCls_0 + 1U;

#line 2504
                        continue;
                    }



                    float3 col_0 = float3((as_type<float>((kernelContext_55->lights_0[o_10 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_10 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[o_10 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 7U])))));
                    if(isTrans_0)
                    {

#line 2511
                        g1_0 = max(abs(dot(n_20, dWi_0)), 0.10000000149011612f);

#line 2511
                    }
                    else
                    {

#line 2511
                        g1_0 = max(dot(n_20, dWi_0), 0.0f);

#line 2511
                    }

#line 2511
                    us_0 = us_0 + lum_0(col_0) * g1_0;

#line 2504
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2504
                }

#line 2502
            }
            else
            {

#line 2502
                us_0 = 0.0f;

#line 2502
            }

#line 2515
            if(hasEnv_0)
            {

#line 2515
                float _S597 = pf_0(112U, kernelContext_55);

#line 2515
                g1_0 = max(_S597, 9.9999997473787516e-05f);

#line 2515
            }
            else
            {

#line 2515
                g1_0 = 0.0f;

#line 2515
            }

            float wSum_0 = uc_1 + us_0 + g1_0;



            bool _S598 = wSum_0 > 0.0f;

#line 2521
            float pDistant_0;

#line 2521
            uint chosenLi_0;

#line 2521
            if(_S598)
            {
                float pTree_1 = uc_1 / wSum_0;
                float pDistant_1 = us_0 / wSum_0;
                float pEnvCat_1 = g1_0 / wSum_0;

                bool _S599 = uc_1 > 0.0f;

#line 2527
                if(_S599)
                {

#line 2527
                    lobeCls_0 = 1U;

#line 2527
                }
                else
                {

#line 2527
                    lobeCls_0 = 0U;

#line 2527
                }

#line 2527
                bool _S600 = us_0 > 0.0f;

#line 2527
                if(_S600)
                {

#line 2527
                    cls_5 = 1U;

#line 2527
                }
                else
                {

#line 2527
                    cls_5 = 0U;

#line 2527
                }

#line 2527
                uint _S601 = lobeCls_0 + cls_5;

#line 2527
                bool _S602 = g1_0 > 0.0f;

#line 2527
                if(_S602)
                {

#line 2527
                    chosenLi_0 = 1U;

#line 2527
                }
                else
                {

#line 2527
                    chosenLi_0 = 0U;

#line 2527
                }

#line 2527
                uint nActive_0 = _S601 + chosenLi_0;
                if(nActive_0 > 1U)
                {

                    float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                    if(_S599)
                    {

#line 2532
                        pTree_0 = 0.15000000596046448f + freeMass_0 * pTree_1;

#line 2532
                    }
                    else
                    {

#line 2532
                        pTree_0 = 0.0f;

#line 2532
                    }
                    if(_S600)
                    {

#line 2533
                        pEnvCat_0 = 0.15000000596046448f + freeMass_0 * pDistant_1;

#line 2533
                    }
                    else
                    {

#line 2533
                        pEnvCat_0 = 0.0f;

#line 2533
                    }
                    if(_S602)
                    {

#line 2534
                        pDistant_0 = 0.15000000596046448f + freeMass_0 * pEnvCat_1;

#line 2534
                    }
                    else
                    {

#line 2534
                        pDistant_0 = 0.0f;

#line 2534
                    }

#line 2533
                    float _S603 = pEnvCat_0;

#line 2533
                    pEnvCat_0 = pDistant_0;

#line 2533
                    pDistant_0 = _S603;

#line 2528
                }
                else
                {

#line 2528
                    pTree_0 = pTree_1;

#line 2528
                    pEnvCat_0 = pEnvCat_1;

#line 2528
                    pDistant_0 = pDistant_1;

#line 2528
                }

#line 2521
            }
            else
            {

#line 2521
                pTree_0 = 0.0f;

#line 2521
                pEnvCat_0 = 0.0f;

#line 2521
                pDistant_0 = 0.0f;

#line 2521
            }

#line 2537
            st_2->prevN_0 = packedN_0;
            st_2->prevPTree_0 = pTree_0;
            st_2->prevPEnv_0 = pEnvCat_0;
            st_2->prevTransmissive_0 = isTrans_0;

            if(_S598)
            {
                float chooseCat_0 = Rng_next_0(&rng_6);

#line 2544
                float dist_5;

#line 2544
                float sTMax_0;

#line 2544
                uint sCls_0;

#line 2552
                if(chooseCat_0 < pTree_0)
                {
                    float ue_1 = Rng_next_0(&rng_6);
                    thread uint taggedId_1 = 0U;
                    thread float leafPdf_0 = 0.0f;

#line 2556
                    bool _S604 = lightTreeSample_0(treeBase_3, p_21, nTree_0, isTrans_0, ue_1, &taggedId_1, &leafPdf_0, kernelContext_55);
                    if(_S604)
                    {

#line 2557
                        _S585 = leafPdf_0 > 0.0f;

#line 2557
                    }
                    else
                    {

#line 2557
                        _S585 = false;

#line 2557
                    }

#line 2557
                    if(_S585)
                    {
                        float selPdf_0 = pTree_0 * leafPdf_0;
                        if((taggedId_1 & 2147483648U) != 0U)
                        {


                            uint o_11 = (taggedId_1 & 2147483647U) * 20U;
                            if((kernelContext_55->lights_0[o_11 + 14U] & _S595) != 0U)
                            {
                                float3 col_1 = float3((as_type<float>((kernelContext_55->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_11 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_55->lights_0[o_11 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 7U]))));
                                float lRadius_0 = (as_type<float>((kernelContext_55->lights_0[o_11 + 16U])));
                                float3 toL_1 = vec_0 - p_21;
                                float _S605 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_6 = sqrt(_S605);
                                float3 wi_6 = toL_1 / float3(dist_6) ;
                                if(lRadius_0 > 9.9999997473787516e-06f)
                                {

#line 2574
                                    ok_0 = dist_6 > lRadius_0;

#line 2574
                                }
                                else
                                {

#line 2574
                                    ok_0 = false;

#line 2574
                                }

#line 2574
                                if(ok_0)
                                {
                                    float _S606 = Rng_next_0(&rng_6);

#line 2576
                                    float r_9 = lRadius_0 * sqrt(_S606);
                                    float _S607 = Rng_next_0(&rng_6);

#line 2577
                                    float phi_4 = 6.2831854820251465f * _S607;
                                    thread float3 lt_0;

#line 2578
                                    thread float3 lb_0;
                                    basis_0(wi_6, &lt_0, &lb_0);

                                    float3 toS_0 = vec_0 + (lt_0 * float3(cos(phi_4))  + lb_0 * float3(sin(phi_4)) ) * float3(r_9)  - p_21;

                                    float dist_7 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2583
                                    wiL_7 = toS_0 / float3(dist_7) ;

#line 2583
                                    dist_5 = dist_7;

#line 2574
                                }
                                else
                                {

#line 2574
                                    wiL_7 = wi_6;

#line 2574
                                    dist_5 = dist_6;

#line 2574
                                }

#line 2586
                                float3 li_0 = col_1 / float3((_S605 * selPdf_0)) ;
                                uint _S608 = o_11 + 15U;

#line 2587
                                if(kernelContext_55->lights_0[_S608] != 0U)
                                {

#line 2587
                                    float _S609 = iesFactor_0(kernelContext_55->lights_0[_S608] - 1U, - wiL_7, kernelContext_55);

#line 2587
                                    w_11 = li_0 * float3(_S609) ;

#line 2587
                                }
                                else
                                {

#line 2587
                                    w_11 = li_0;

#line 2587
                                }

                                if(kernelContext_55->lights_0[o_11] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_55->lights_0[o_11 + 8U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 9U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_55->lights_0[o_11 + 11U]))) + (as_type<float>((kernelContext_55->lights_0[o_11 + 12U]))));

#line 2592
                                    wiL_8 = w_11 * float3((att_0 * att_0)) ;

#line 2589
                                }
                                else
                                {

#line 2589
                                    wiL_8 = w_11;

#line 2589
                                }

#line 2595
                                float c_12 = dot(n_20, wiL_7);

#line 2595
                                float3 sDir_0;

#line 2595
                                float3 sContrib_0;
                                if(c_12 > 0.0f)
                                {
                                    float3 _S610 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_12);

#line 2598
                                    thread Surface_0 _S611 = surf_3;

#line 2598
                                    Lobes_0 _S612 = evalLobes_0(&_S611, woL_8, _S610, kernelContext_55);

#line 2598
                                    thread Lobes_0 l_4 = _S612;
                                    float3 _S613 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2599
                                    (&l_4)->diffuse_0 = _S613;
                                    float3 contrib_1 = thr_4 * (_S613 + (&l_4)->specular_1) * wiL_8 * float3(neeSurfaceScale_0) ;
                                    bool _S614 = any(contrib_1 > _S537);

#line 2601
                                    if(_S614)
                                    {

#line 2601
                                        sTMax_0 = dist_5 - 0.0010000000474974513f;

#line 2601
                                        sDir_0 = wiL_7;

#line 2601
                                        w_12 = contrib_1;

#line 2601
                                    }
                                    else
                                    {

#line 2601
                                        sTMax_0 = 0.0f;

#line 2601
                                        sDir_0 = _S425;

#line 2601
                                        w_12 = _S425;

#line 2601
                                    }

#line 2549
                                    float3 _S615 = w_12;

#line 2549
                                    ok_1 = _S614;

#line 2549
                                    w_12 = p_21;

#line 2549
                                    sContrib_0 = _S615;

#line 2549
                                    sCls_0 = cls_4;

#line 2596
                                }
                                else
                                {

#line 2610
                                    if(isTrans_0)
                                    {

#line 2610
                                        ok_1 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2610
                                    }
                                    else
                                    {

#line 2610
                                        ok_1 = false;

#line 2610
                                    }

#line 2610
                                    if(ok_1)
                                    {
                                        float3 _S616 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_12);

#line 2612
                                        thread Surface_0 _S617 = surf_3;

#line 2612
                                        float3 _S618 = evalTransmissive_0(&_S617, woL_8, _S616);
                                        float3 ct_0 = thr_4 * _S618 * wiL_8 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S537))
                                        {

                                            float3 _S619 = offsetRayT_0(hit_2, - ng_2, _S452);

                                            float _S620 = dist_5 - 0.0010000000474974513f;

                                            if(_S438)
                                            {

#line 2621
                                                lobeCls_0 = 2U;

#line 2621
                                            }
                                            else
                                            {

#line 2621
                                                lobeCls_0 = cls_4;

#line 2621
                                            }

#line 2621
                                            haveShadow_0 = true;

#line 2621
                                            w_12 = _S619;

#line 2621
                                            sTMax_0 = _S620;

#line 2621
                                            sDir_0 = wiL_7;

#line 2621
                                            sContrib_0 = ct_0;

#line 2621
                                            sCls_0 = lobeCls_0;

#line 2614
                                        }
                                        else
                                        {

#line 2614
                                            haveShadow_0 = false;

#line 2614
                                            w_12 = p_21;

#line 2614
                                            sTMax_0 = 0.0f;

#line 2614
                                            sDir_0 = _S425;

#line 2614
                                            sContrib_0 = _S425;

#line 2614
                                            sCls_0 = cls_4;

#line 2614
                                        }

#line 2610
                                    }
                                    else
                                    {

#line 2610
                                        haveShadow_0 = false;

#line 2610
                                        w_12 = p_21;

#line 2610
                                        sTMax_0 = 0.0f;

#line 2610
                                        sDir_0 = _S425;

#line 2610
                                        sContrib_0 = _S425;

#line 2610
                                        sCls_0 = cls_4;

#line 2610
                                    }

#line 2610
                                    ok_1 = haveShadow_0;

#line 2596
                                }

#line 2596
                                w_11 = w_12;

#line 2596
                                wiL_8 = sDir_0;

#line 2596
                                w_12 = sContrib_0;

#line 2565
                            }
                            else
                            {

#line 2565
                                ok_1 = false;

#line 2565
                                w_11 = p_21;

#line 2565
                                sTMax_0 = 0.0f;

#line 2565
                                wiL_8 = _S425;

#line 2565
                                w_12 = _S425;

#line 2565
                                sCls_0 = cls_4;

#line 2565
                            }

#line 2560
                        }
                        else
                        {

#line 2629
                            uint e_3 = taggedId_1 * 16U;

                            if(depth_6 < 2U)
                            {

#line 2631
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2631
                            }
                            else
                            {

#line 2632
                                float _S621 = Rng_next_0(&rng_6);

#line 2632
                                float _S622 = Rng_next_0(&rng_6);

#line 2632
                                qLobe_0 = float2(_S621, _S622);

#line 2631
                            }

                            float su_1 = sqrt(qLobe_0.x);
                            float3 a_9 = float3(kernelContext_55->emitters_0[e_3], kernelContext_55->emitters_0[e_3 + 1U], kernelContext_55->emitters_0[e_3 + 2U]);
                            float3 b_3 = float3(kernelContext_55->emitters_0[e_3 + 3U], kernelContext_55->emitters_0[e_3 + 4U], kernelContext_55->emitters_0[e_3 + 5U]);
                            float3 cVert_0 = float3(kernelContext_55->emitters_0[e_3 + 6U], kernelContext_55->emitters_0[e_3 + 7U], kernelContext_55->emitters_0[e_3 + 8U]);
                            float _S623 = qLobe_0.y;

                            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - _S623)))  + cVert_0 * float3((su_1 * _S623))  - p_21;
                            float d2_1 = dot(toL_2, toL_2);
                            float dist_8 = sqrt(max(d2_1, 9.999999960041972e-13f));
                            float3 wi_7 = toL_2 / float3(dist_8) ;
                            float cosi_5 = dot(n_20, wi_7);
                            float cosl_1 = abs(dot(normalize(cross(b_3 - a_9, cVert_0 - a_9)), - wi_7));
                            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_55->emitters_0[e_3 + 15U]);
                            if(cosi_5 > 0.0f)
                            {

#line 2646
                                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2646
                            }
                            else
                            {

#line 2646
                                ok_0 = false;

#line 2646
                            }

#line 2646
                            if(ok_0)
                            {

#line 2646
                                ok_1 = sp_1 > 0.0f;

#line 2646
                            }
                            else
                            {

#line 2646
                                ok_1 = false;

#line 2646
                            }

#line 2646
                            if(ok_1)
                            {

#line 2646
                                refracted_0 = ((as_type<uint>((kernelContext_55->emitters_0[e_3 + 14U]))) & _S595) != 0U;

#line 2646
                            }
                            else
                            {

#line 2646
                                refracted_0 = false;

#line 2646
                            }

#line 2646
                            if(refracted_0)
                            {
                                float pl_4 = selPdf_0 * d2_1 / (max(kernelContext_55->emitters_0[e_3 + 12U], 1.00000000317107685e-30f) * cosl_1);
                                float3 wiL_9 = float3(dot(wi_7, T_2), dot(wi_7, B_2), cosi_5);

#line 2649
                                thread Surface_0 _S624 = surf_3;

#line 2649
                                float _S625 = reflectivePdf_0(&_S624, woL_8, wiL_9);

                                if(nrcCut_0)
                                {

#line 2651
                                    dist_5 = 1.0f;

#line 2651
                                }
                                else
                                {

#line 2651
                                    float _S626 = pl_4 * pl_4;

#line 2651
                                    dist_5 = _S626 / max(_S626 + _S625 * _S625, 1.00000000317107685e-30f);

#line 2651
                                }
                                float3 leE_0 = float3(kernelContext_55->emitters_0[e_3 + 9U], kernelContext_55->emitters_0[e_3 + 10U], kernelContext_55->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2652
                                thread Surface_0 _S627 = surf_3;

#line 2652
                                Lobes_0 _S628 = evalLobes_0(&_S627, woL_8, wiL_9, kernelContext_55);
                                thread Lobes_0 l_5 = _S628;
                                float3 _S629 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2654
                                (&l_5)->diffuse_0 = _S629;
                                float3 contrib_2 = thr_4 * (_S629 + (&l_5)->specular_1) * leE_0 * float3((dist_5 * neeSurfaceScale_0 / max(pl_4, 1.00000000317107685e-30f))) ;
                                bool _S630 = any(contrib_2 > _S537);

#line 2656
                                if(_S630)
                                {

#line 2656
                                    sTMax_0 = dist_8 * 0.99900001287460327f;

#line 2656
                                    wiL_8 = wi_7;

#line 2656
                                    w_12 = contrib_2;

#line 2656
                                }
                                else
                                {

#line 2656
                                    sTMax_0 = 0.0f;

#line 2656
                                    wiL_8 = _S425;

#line 2656
                                    w_12 = _S425;

#line 2656
                                }

#line 2656
                                haveShadow_0 = _S630;

#line 2646
                            }
                            else
                            {

#line 2646
                                haveShadow_0 = false;

#line 2646
                                sTMax_0 = 0.0f;

#line 2646
                                wiL_8 = _S425;

#line 2646
                                w_12 = _S425;

#line 2646
                            }

#line 2646
                            ok_1 = haveShadow_0;

#line 2646
                            w_11 = p_21;

#line 2646
                            sCls_0 = cls_4;

#line 2560
                        }

#line 2557
                    }
                    else
                    {

#line 2557
                        ok_1 = false;

#line 2557
                        w_11 = p_21;

#line 2557
                        sTMax_0 = 0.0f;

#line 2557
                        wiL_8 = _S425;

#line 2557
                        w_12 = _S425;

#line 2557
                        sCls_0 = cls_4;

#line 2557
                    }

#line 2552
                }
                else
                {

#line 2552
                    float accW_0;

#line 2668
                    if(chooseCat_0 < (pTree_0 + pDistant_0))
                    {

                        float _S631 = Rng_next_0(&rng_6);

#line 2671
                        float _S632 = _S631 * us_0;

#line 2671
                        dist_5 = 0.0f;

#line 2671
                        lobeCls_0 = 0U;

#line 2671
                        cls_5 = 0U;

#line 2671
                        accW_0 = 0.0f;



                        for(;;)
                        {

#line 2675
                            if(cls_5 < _S430)
                            {
                            }
                            else
                            {

#line 2675
                                chosenW_0 = dist_5;

#line 2675
                                chosenLi_0 = lobeCls_0;

#line 2675
                                break;
                            }
                            uint o_12 = cls_5 * 20U;
                            if(kernelContext_55->lights_0[o_12] != 1U)
                            {

#line 2678
                                _S585 = true;

#line 2678
                            }
                            else
                            {

#line 2678
                                _S585 = (kernelContext_55->lights_0[o_12 + 14U] & _S595) == 0U;

#line 2678
                            }

#line 2678
                            if(_S585)
                            {

#line 2679
                                cls_5 = cls_5 + 1U;

#line 2675
                                continue;
                            }



                            float3 col_2 = float3((as_type<float>((kernelContext_55->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_12 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 7U])))));
                            if(isTrans_0)
                            {

#line 2682
                                chosenW_0 = max(abs(dot(n_20, dWi_1)), 0.10000000149011612f);

#line 2682
                            }
                            else
                            {

#line 2682
                                chosenW_0 = max(dot(n_20, dWi_1), 0.0f);

#line 2682
                            }
                            float w_13 = lum_0(col_2) * chosenW_0;
                            if(w_13 <= 0.0f)
                            {

#line 2685
                                cls_5 = cls_5 + 1U;

#line 2675
                                continue;
                            }

#line 2686
                            float accW_1 = accW_0 + w_13;


                            if(_S632 <= accW_1)
                            {

#line 2689
                                chosenW_0 = w_13;

#line 2689
                                chosenLi_0 = cls_5;
                                break;
                            }

#line 2690
                            dist_5 = w_13;

#line 2690
                            lobeCls_0 = cls_5;

#line 2690
                            accW_0 = accW_1;

#line 2675
                            cls_5 = cls_5 + 1U;

#line 2675
                        }

#line 2692
                        if(chosenW_0 > 0.0f)
                        {
                            uint o_13 = chosenLi_0 * 20U;
                            float selPdf_1 = pDistant_0 * (chosenW_0 / us_0);
                            float3 col_3 = float3((as_type<float>((kernelContext_55->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_13 + 4U])))) ;
                            float3 wi_8 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 7U])))));
                            float lRadius_1 = (as_type<float>((kernelContext_55->lights_0[o_13 + 16U])));
                            if(lRadius_1 > 9.9999997473787516e-06f)
                            {
                                float cosMax_0 = cos(min(lRadius_1, 1.5697963237762451f));
                                float _S633 = Rng_next_0(&rng_6);

#line 2702
                                float cosT_3 = mix(cosMax_0, 1.0f, _S633);
                                float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                                float _S634 = Rng_next_0(&rng_6);

#line 2704
                                float phi_5 = 6.2831854820251465f * _S634;
                                thread float3 lt_1;

#line 2705
                                thread float3 lb_1;
                                basis_0(wi_8, &lt_1, &lb_1);

#line 2706
                                wiL_7 = normalize(lt_1 * float3((cos(phi_5) * sinT_1))  + lb_1 * float3((sin(phi_5) * sinT_1))  + wi_8 * float3(cosT_3) );

#line 2699
                            }
                            else
                            {

#line 2699
                                wiL_7 = wi_8;

#line 2699
                            }

#line 2709
                            float3 li_1 = col_3 / float3(selPdf_1) ;
                            float c_13 = dot(n_20, wiL_7);
                            if(c_13 > 0.0f)
                            {
                                float3 _S635 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2713
                                thread Surface_0 _S636 = surf_3;

#line 2713
                                Lobes_0 _S637 = evalLobes_0(&_S636, woL_8, _S635, kernelContext_55);

#line 2713
                                thread Lobes_0 l_6 = _S637;
                                float3 _S638 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2714
                                (&l_6)->diffuse_0 = _S638;
                                float3 contrib_3 = thr_4 * (_S638 + (&l_6)->specular_1) * li_1 * float3(neeSurfaceScale_0) ;
                                bool _S639 = any(contrib_3 > _S537);

#line 2716
                                if(_S639)
                                {

#line 2716
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 2716
                                    wiL_8 = wiL_7;

#line 2716
                                    w_11 = contrib_3;

#line 2716
                                }
                                else
                                {

#line 2716
                                    sTMax_0 = 0.0f;

#line 2716
                                    wiL_8 = _S425;

#line 2716
                                    w_11 = _S425;

#line 2716
                                }

#line 2549
                                float3 _S640 = w_11;

#line 2549
                                ok_1 = _S639;

#line 2549
                                w_11 = p_21;

#line 2549
                                w_12 = _S640;

#line 2549
                                sCls_0 = cls_4;

#line 2711
                            }
                            else
                            {

#line 2725
                                if(isTrans_0)
                                {

#line 2725
                                    _S585 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2725
                                }
                                else
                                {

#line 2725
                                    _S585 = false;

#line 2725
                                }

#line 2725
                                if(_S585)
                                {
                                    float3 _S641 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2727
                                    thread Surface_0 _S642 = surf_3;

#line 2727
                                    float3 _S643 = evalTransmissive_0(&_S642, woL_8, _S641);
                                    float3 ct_1 = thr_4 * _S643 * li_1 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S537))
                                    {

                                        float3 _S644 = offsetRayT_0(hit_2, - ng_2, _S452);



                                        if(_S438)
                                        {

#line 2736
                                            sCls_0 = 2U;

#line 2736
                                        }
                                        else
                                        {

#line 2736
                                            sCls_0 = cls_4;

#line 2736
                                        }

#line 2736
                                        ok_1 = true;

#line 2736
                                        w_11 = _S644;

#line 2736
                                        sTMax_0 = 1.00000001504746622e+30f;

#line 2736
                                        wiL_8 = wiL_7;

#line 2736
                                        w_12 = ct_1;

#line 2729
                                    }
                                    else
                                    {

#line 2729
                                        ok_1 = false;

#line 2729
                                        w_11 = p_21;

#line 2729
                                        sTMax_0 = 0.0f;

#line 2729
                                        wiL_8 = _S425;

#line 2729
                                        w_12 = _S425;

#line 2729
                                        sCls_0 = cls_4;

#line 2729
                                    }

#line 2725
                                }
                                else
                                {

#line 2725
                                    ok_1 = false;

#line 2725
                                    w_11 = p_21;

#line 2725
                                    sTMax_0 = 0.0f;

#line 2725
                                    wiL_8 = _S425;

#line 2725
                                    w_12 = _S425;

#line 2725
                                    sCls_0 = cls_4;

#line 2725
                                }

#line 2711
                            }

#line 2692
                        }
                        else
                        {

#line 2692
                            ok_1 = false;

#line 2692
                            w_11 = p_21;

#line 2692
                            sTMax_0 = 0.0f;

#line 2692
                            wiL_8 = _S425;

#line 2692
                            w_12 = _S425;

#line 2692
                            sCls_0 = cls_4;

#line 2692
                        }

#line 2668
                    }
                    else
                    {

#line 2741
                        if(hasEnv_0)
                        {

#line 2741
                            _S585 = pEnvCat_0 > 0.0f;

#line 2741
                        }
                        else
                        {

#line 2741
                            _S585 = false;

#line 2741
                        }

#line 2741
                        if(_S585)
                        {

                            if(depth_6 < 2U)
                            {

#line 2744
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2744
                            }
                            else
                            {

#line 2745
                                float _S645 = Rng_next_0(&rng_6);

#line 2745
                                float _S646 = Rng_next_0(&rng_6);

#line 2745
                                qLobe_0 = float2(_S645, _S646);

#line 2744
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_0;
                            thread float3 leE_1;

#line 2749
                            float3 _S647 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_0, &leE_1, kernelContext_55);

                            float cosi_6 = dot(n_20, _S647);
                            if(pdfE_0 > 0.0f)
                            {

#line 2752
                                ok_0 = cosi_6 > 0.0f;

#line 2752
                            }
                            else
                            {

#line 2752
                                ok_0 = false;

#line 2752
                            }

#line 2752
                            if(ok_0)
                            {
                                float pl_5 = pEnvCat_0 * pdfE_0;
                                float3 wiL_10 = float3(dot(_S647, T_2), dot(_S647, B_2), cosi_6);

#line 2755
                                thread Surface_0 _S648 = surf_3;

#line 2755
                                float _S649 = reflectivePdf_0(&_S648, woL_8, wiL_10);

                                if(nrcCut_0)
                                {

#line 2757
                                    dist_5 = 1.0f;

#line 2757
                                }
                                else
                                {

#line 2757
                                    float _S650 = pl_5 * pl_5;

#line 2757
                                    dist_5 = _S650 / max(_S650 + _S649 * _S649, 1.00000000317107685e-30f);

#line 2757
                                }

#line 2757
                                thread Surface_0 _S651 = surf_3;

#line 2757
                                Lobes_0 _S652 = evalLobes_0(&_S651, woL_8, wiL_10, kernelContext_55);
                                thread Lobes_0 l_7 = _S652;
                                float3 _S653 = (&l_7)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2759
                                (&l_7)->diffuse_0 = _S653;
                                float3 contrib_4 = thr_4 * (_S653 + (&l_7)->specular_1) * leE_1 * float3((dist_5 * neeSurfaceScale_0 / max(pl_5, 1.00000000317107685e-30f))) ;
                                bool _S654 = any(contrib_4 > _S537);

#line 2761
                                if(_S654)
                                {

#line 2761
                                    accW_0 = 1.00000001504746622e+30f;

#line 2761
                                    wiL_7 = _S647;

#line 2761
                                    w_11 = contrib_4;

#line 2761
                                }
                                else
                                {

#line 2761
                                    accW_0 = 0.0f;

#line 2761
                                    wiL_7 = _S425;

#line 2761
                                    w_11 = _S425;

#line 2761
                                }

#line 2761
                                ok_1 = _S654;

#line 2752
                            }
                            else
                            {

#line 2752
                                ok_1 = false;

#line 2752
                                accW_0 = 0.0f;

#line 2752
                                wiL_7 = _S425;

#line 2752
                                w_11 = _S425;

#line 2752
                            }

#line 2741
                        }
                        else
                        {

#line 2741
                            ok_1 = false;

#line 2741
                            accW_0 = 0.0f;

#line 2741
                            wiL_7 = _S425;

#line 2741
                            w_11 = _S425;

#line 2741
                        }

#line 2549
                        float3 _S655 = w_11;

#line 2549
                        w_11 = p_21;

#line 2549
                        sTMax_0 = accW_0;

#line 2549
                        wiL_8 = wiL_7;

#line 2549
                        w_12 = _S655;

#line 2549
                        sCls_0 = cls_4;

#line 2668
                    }

#line 2552
                }

#line 2772
                if(ok_1)
                {
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_1 = w_11;
                        shadowOut_0->tmax_1 = sTMax_0;
                        shadowOut_0->dir_1 = wiL_8;

#line 2779
                        float3 _S656 = clampIndirect_0(depth_6, w_12, kernelContext_55);
                        shadowOut_0->contrib_0 = _S656;

#line 2774
                    }
                    else
                    {

#line 2774
                        bool _S657 = occluded_0(w_11, wiL_8, sTMax_0, kernelContext_55);

#line 2784
                        if(!_S657)
                        {

#line 2784
                            Parts_add_0(&st_2->parts_0, depth_6, sCls_0, w_12, kernelContext_55);

#line 2784
                        }

#line 2774
                    }

#line 2772
                }

#line 2542
            }

#line 2489
        }
        else
        {

#line 2489
            lobeCls_0 = 0U;

#line 2793
            for(;;)
            {

#line 2793
                if(lobeCls_0 < _S430)
                {
                }
                else
                {

#line 2793
                    break;
                }
                uint o_14 = lobeCls_0 * 20U;
                float3 col_4 = float3((as_type<float>((kernelContext_55->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_14 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_55->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 7U]))));
                bool virt_0 = kernelContext_55->lights_0[o_14] == 3U;
                if(virt_0)
                {

#line 2799
                    if(alive_0)
                    {

#line 2799
                        _S584 = _S438;

#line 2799
                    }
                    else
                    {

#line 2799
                        _S584 = false;

#line 2799
                    }

#line 2799
                    _S584 = !_S584;

#line 2799
                }
                else
                {

#line 2799
                    _S584 = false;

#line 2799
                }

#line 2799
                if(_S584)
                {

#line 2800
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2793
                    continue;
                }

#line 2801
                if((kernelContext_55->lights_0[o_14 + 14U] & _S595) == 0U)
                {

#line 2802
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2793
                    continue;
                }

#line 2803
                float lRadius_2 = (as_type<float>((kernelContext_55->lights_0[o_14 + 16U])));



                if(kernelContext_55->lights_0[o_14] == 1U)
                {

#line 2807
                    chooseEnv_0 = true;

#line 2807
                }
                else
                {

#line 2807
                    chooseEnv_0 = virt_0;

#line 2807
                }

#line 2807
                if(chooseEnv_0)
                {
                    float3 wi_9 = - normalize(vec_1);
                    if(kernelContext_55->lights_0[o_14] == 1U)
                    {

#line 2810
                        isTrans_0 = lRadius_2 > 9.9999997473787516e-06f;

#line 2810
                    }
                    else
                    {

#line 2810
                        isTrans_0 = false;

#line 2810
                    }

#line 2810
                    if(isTrans_0)
                    {
                        float cosMax_1 = cos(min(lRadius_2, 1.5697963237762451f));
                        float u1_5 = Rng_next_0(&rng_6);
                        float u2_5 = Rng_next_0(&rng_6);
                        float cosT_4 = mix(cosMax_1, 1.0f, u1_5);
                        float sinT_2 = sqrt(max(1.0f - cosT_4 * cosT_4, 0.0f));
                        float phi_6 = 6.2831854820251465f * u2_5;
                        thread float3 lt_2;

#line 2818
                        thread float3 lb_2;
                        basis_0(wi_9, &lt_2, &lb_2);

#line 2819
                        wiL_7 = normalize(lt_2 * float3((cos(phi_6) * sinT_2))  + lb_2 * float3((sin(phi_6) * sinT_2))  + wi_9 * float3(cosT_4) );

#line 2810
                    }
                    else
                    {

#line 2810
                        wiL_7 = wi_9;

#line 2810
                    }

#line 2810
                    uc_1 = 1.00000001504746622e+30f;

#line 2810
                    w_11 = col_4;

#line 2807
                }
                else
                {

#line 2827
                    float3 toL_3 = vec_1 - p_21;
                    float _S658 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_9 = sqrt(_S658);
                    float3 wi_10 = toL_3 / float3(dist_9) ;
                    if(lRadius_2 > 9.9999997473787516e-06f)
                    {

#line 2831
                        isTrans_0 = dist_9 > lRadius_2;

#line 2831
                    }
                    else
                    {

#line 2831
                        isTrans_0 = false;

#line 2831
                    }

#line 2831
                    if(isTrans_0)
                    {
                        float _S659 = Rng_next_0(&rng_6);

#line 2833
                        float r_10 = lRadius_2 * sqrt(_S659);
                        float _S660 = Rng_next_0(&rng_6);

#line 2834
                        float phi_7 = 6.2831854820251465f * _S660;
                        thread float3 lt_3;

#line 2835
                        thread float3 lb_3;
                        basis_0(wi_10, &lt_3, &lb_3);

                        float3 toS_1 = vec_1 + (lt_3 * float3(cos(phi_7))  + lb_3 * float3(sin(phi_7)) ) * float3(r_10)  - p_21;

                        float dist_10 = sqrt(max(dot(toS_1, toS_1), 9.99999993922529029e-09f));

#line 2840
                        wiL_7 = toS_1 / float3(dist_10) ;

#line 2840
                        uc_1 = dist_10;

#line 2831
                    }
                    else
                    {

#line 2831
                        wiL_7 = wi_10;

#line 2831
                        uc_1 = dist_9;

#line 2831
                    }

#line 2843
                    float3 li_2 = col_4 / float3(_S658) ;
                    uint _S661 = o_14 + 15U;

#line 2844
                    if(kernelContext_55->lights_0[_S661] != 0U)
                    {

#line 2844
                        float _S662 = iesFactor_0(kernelContext_55->lights_0[_S661] - 1U, - wiL_7, kernelContext_55);

#line 2844
                        w_11 = li_2 * float3(_S662) ;

#line 2844
                    }
                    else
                    {

#line 2844
                        w_11 = li_2;

#line 2844
                    }

                    if(kernelContext_55->lights_0[o_14] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_55->lights_0[o_14 + 8U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 9U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_55->lights_0[o_14 + 11U]))) + (as_type<float>((kernelContext_55->lights_0[o_14 + 12U]))));

#line 2849
                        wiL_8 = w_11 * float3((att_1 * att_1)) ;

#line 2846
                    }
                    else
                    {

#line 2846
                        wiL_8 = w_11;

#line 2846
                    }

#line 2846
                    w_11 = wiL_8;

#line 2807
                }

#line 2853
                float c_14 = dot(n_20, wiL_7);
                if(c_14 > 0.0f)
                {

#line 2854
                    bool _S663 = occluded_0(p_21, wiL_7, uc_1 - 0.0010000000474974513f, kernelContext_55);


                    if(alive_0)
                    {

#line 2857
                        haveShadow_0 = _S438;

#line 2857
                    }
                    else
                    {

#line 2857
                        haveShadow_0 = false;

#line 2857
                    }
                    bool _S664 = !_S663;

#line 2858
                    if(_S664)
                    {

#line 2858
                        isTrans_0 = true;

#line 2858
                    }
                    else
                    {

#line 2858
                        isTrans_0 = haveShadow_0;

#line 2858
                    }

#line 2858
                    if(isTrans_0)
                    {
                        float3 _S665 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2860
                        thread Surface_0 _S666 = surf_3;

#line 2860
                        Lobes_0 _S667 = evalLobes_0(&_S666, woL_8, _S665, kernelContext_55);

#line 2860
                        thread Lobes_0 l_8 = _S667;
                        float3 _S668 = (&l_8)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2861
                        (&l_8)->diffuse_0 = _S668;
                        float3 cd_1 = thr_4 * _S668 * w_11 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_4 * (&l_8)->specular_1 * w_11 * float3(neeSurfaceScale_0) ;
                        if(_S664)
                        {

#line 2864
                            _S585 = !virt_0;

#line 2864
                        }
                        else
                        {

#line 2864
                            _S585 = false;

#line 2864
                        }

#line 2864
                        if(_S585)
                        {

#line 2864
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_55);

#line 2864
                        }

                        if(haveShadow_0)
                        {
                            if(virt_0)
                            {

#line 2868
                                us_0 = 0.0f;

#line 2868
                            }
                            else
                            {

#line 2868
                                us_0 = lum_0(cd_1 + cs_2);

#line 2868
                            }
                            st_2->visTotal_0 = st_2->visTotal_0 + us_0;
                            if(_S663)
                            {

#line 2870
                                g1_0 = 0.0f;

#line 2870
                            }
                            else
                            {

#line 2870
                                g1_0 = us_0;

#line 2870
                            }

#line 2870
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            uint _S669 = kernelContext_55->lights_0[o_14 + 13U];

#line 2871
                            float3 _S670 = float3(c_14) ;

#line 2871
                            float3 _S671 = cd_1 / _S670;

#line 2871
                            float3 _S672 = cs_2 / _S670;

#line 2871
                            if(_S663)
                            {

#line 2871
                                pTree_0 = 0.0f;

#line 2871
                            }
                            else
                            {

#line 2871
                                pTree_0 = 1.0f;

#line 2871
                            }

#line 2871
                            if(_S663)
                            {

#line 2871
                                pEnvCat_0 = 0.0f;

#line 2871
                            }
                            else
                            {

#line 2871
                                pEnvCat_0 = c_14;

#line 2871
                            }

#line 2871
                            addSlot_0(pixel_10, _S669, _S671, _S672, wiL_7, pTree_0, pEnvCat_0, kernelContext_55);
                            if(_S664)
                            {

#line 2872
                                ok_0 = !virt_0;

#line 2872
                            }
                            else
                            {

#line 2872
                                ok_0 = false;

#line 2872
                            }

#line 2872
                            if(ok_0)
                            {

#line 2872
                                addLightGroup_0(pixel_10, kernelContext_55->lights_0[o_14 + 17U], cd_1 + cs_2, kernelContext_55);

#line 2872
                            }

#line 2866
                        }

#line 2858
                    }

#line 2854
                }
                else
                {

#line 2877
                    if(transmissionCompiled_0)
                    {

#line 2877
                        isTrans_0 = !virt_0;

#line 2877
                    }
                    else
                    {

#line 2877
                        isTrans_0 = false;

#line 2877
                    }

#line 2877
                    if(isTrans_0)
                    {

#line 2877
                        _S585 = transmission_2 > 0.0f;

#line 2877
                    }
                    else
                    {

#line 2877
                        _S585 = false;

#line 2877
                    }

#line 2877
                    if(_S585)
                    {

#line 2877
                        ok_0 = metallic_4 < 1.0f;

#line 2877
                    }
                    else
                    {

#line 2877
                        ok_0 = false;

#line 2877
                    }

#line 2877
                    if(ok_0)
                    {

#line 2877
                        ok_1 = _S545 >= 0.0020000000949949026f;

#line 2877
                    }
                    else
                    {

#line 2877
                        ok_1 = false;

#line 2877
                    }

#line 2877
                    if(ok_1)
                    {

#line 2877
                        refracted_0 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2877
                    }
                    else
                    {

#line 2877
                        refracted_0 = false;

#line 2877
                    }

#line 2877
                    if(refracted_0)
                    {

#line 2877
                        bool _S673 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S452), wiL_7, uc_1 - 0.0010000000474974513f, kernelContext_55);


                        if(!_S673)
                        {
                            float3 _S674 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2882
                            thread Surface_0 _S675 = surf_3;

#line 2882
                            float3 _S676 = evalTransmissive_0(&_S675, woL_8, _S674);
                            float3 ct_2 = thr_4 * _S676 * w_11 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S537))
                            {

#line 2885
                                if(_S438)
                                {

#line 2885
                                    cls_5 = 2U;

#line 2885
                                }
                                else
                                {

#line 2885
                                    cls_5 = cls_4;

#line 2885
                                }

#line 2885
                                Parts_add_0(&st_2->parts_0, depth_6, cls_5, ct_2, kernelContext_55);

#line 2884
                            }

#line 2880
                        }

#line 2877
                    }

#line 2854
                }

#line 2793
                lobeCls_0 = lobeCls_0 + 1U;

#line 2793
            }

#line 2890
            if(restirCompiled_0)
            {

#line 2890
                _S584 = reDI_0;

#line 2890
            }
            else
            {

#line 2890
                _S584 = false;

#line 2890
            }

#line 2890
            if(_S584)
            {

#line 2890
                thread Surface_0 _S677 = surf_3;

#line 2890
                RestirPick_0 _S678 = restirDI_0(pixel_10, _S595, objMat_4, p_21, n_20, camDepth_0, &_S677, T_2, B_2, woL_8, &rng_6, kernelContext_55);


                if(_S678.valid_0)
                {


                    uint _S679 = _S678.e_1 - 1U;

#line 2895
                    thread float3 wi_11;

#line 2895
                    thread float3 g_4;
                    thread float dist_11;

#line 2896
                    thread float cosi_7;

#line 2896
                    thread float plsa_5;

#line 2896
                    bool _S680 = restirLight_0(_S679, _S595, _S678.x_8, p_21, n_20, &wi_11, &dist_11, &cosi_7, &g_4, &plsa_5, kernelContext_55);


                    bool _S681 = !_S678.occ_0;

#line 2899
                    if(_S681)
                    {

#line 2899
                        chooseEnv_0 = true;

#line 2899
                    }
                    else
                    {

#line 2899
                        chooseEnv_0 = alive_0;

#line 2899
                    }

#line 2899
                    if(chooseEnv_0)
                    {
                        float3 wiL_11 = float3(dot(wi_11, T_2), dot(wi_11, B_2), cosi_7);

#line 2901
                        thread Surface_0 _S682 = surf_3;

#line 2901
                        float _S683 = restirMis_0(&_S682, woL_8, wiL_11, plsa_5);

#line 2901
                        thread Surface_0 _S684 = surf_3;

#line 2901
                        Lobes_0 _S685 = evalLobes_0(&_S684, woL_8, wiL_11, kernelContext_55);

#line 2901
                        float3 _S686 = float3((_S683 * _S678.W_0)) ;


                        float3 cd_2 = thr_4 * _S685.diffuse_0 * g_4 * _S686;
                        float3 cs_3 = thr_4 * _S685.specular_1 * g_4 * _S686;
                        if(_S681)
                        {
                            float3 _S687 = cd_2 + cs_3;

#line 2908
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, _S687, cd_2, cs_3, kernelContext_55);
                            if(alive_0)
                            {

#line 2909
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_55->emitters_0[_S679 * 16U + 15U]), _S687, kernelContext_55);

#line 2909
                            }

#line 2906
                        }

#line 2912
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S678.occ_0)
                            {

#line 2916
                                uc_1 = 0.0f;

#line 2916
                            }
                            else
                            {

#line 2916
                                uc_1 = vv_0;

#line 2916
                            }

#line 2916
                            st_2->visLit_0 = st_2->visLit_0 + uc_1;
                            float3 _S688 = cd_2 / float3(cosi_7) ;

#line 2917
                            float3 _S689 = cs_3 / float3(cosi_7) ;

#line 2917
                            float3 _S690 = wi_11;

#line 2917
                            if(_S678.occ_0)
                            {

#line 2917
                                us_0 = 0.0f;

#line 2917
                            }
                            else
                            {

#line 2917
                                us_0 = 1.0f;

#line 2917
                            }

#line 2917
                            if(_S678.occ_0)
                            {

#line 2917
                                g1_0 = 0.0f;

#line 2917
                            }
                            else
                            {

#line 2917
                                g1_0 = cosi_7;

#line 2917
                            }

#line 2917
                            addSlot_0(pixel_10, 3U, _S688, _S689, _S690, us_0, g1_0, kernelContext_55);

#line 2912
                        }

#line 2899
                    }

#line 2893
                }

#line 2890
            }

#line 2923
            float chooseLight_0 = Rng_next_0(&rng_6);
            if(reDI_0)
            {

#line 2924
                if(hasEnv_0)
                {

#line 2924
                    uc_1 = 1.0f;

#line 2924
                }
                else
                {

#line 2924
                    uc_1 = 0.0f;

#line 2924
                }

#line 2924
            }
            else
            {

#line 2924
                uc_1 = envPickP_0;

#line 2924
            }
            if(hasEnv_0)
            {

#line 2925
                chooseEnv_0 = chooseLight_0 < uc_1;

#line 2925
            }
            else
            {

#line 2925
                chooseEnv_0 = false;

#line 2925
            }
            if(emitterCount_1 > 0U)
            {

#line 2926
                isTrans_0 = !chooseEnv_0;

#line 2926
            }
            else
            {

#line 2926
                isTrans_0 = false;

#line 2926
            }

#line 2926
            if(isTrans_0)
            {

#line 2926
                _S585 = !reDI_0;

#line 2926
            }
            else
            {

#line 2926
                _S585 = false;

#line 2926
            }

#line 2926
            if(_S585)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_6 < 2U)
                {

#line 2930
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2930
                }
                else
                {

#line 2931
                    float _S691 = Rng_next_0(&rng_6);

#line 2931
                    float _S692 = Rng_next_0(&rng_6);

#line 2931
                    qLobe_0 = float2(_S691, _S692);

#line 2930
                }


                float ub_1 = qLobe_0.y;

                uint e_4 = sampleAlias_0(kernelContext_55->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_10 = float3(kernelContext_55->emitters_0[e_4], kernelContext_55->emitters_0[e_4 + 1U], kernelContext_55->emitters_0[e_4 + 2U]);
                float3 b_4 = float3(kernelContext_55->emitters_0[e_4 + 3U], kernelContext_55->emitters_0[e_4 + 4U], kernelContext_55->emitters_0[e_4 + 5U]);
                float3 cVert_1 = float3(kernelContext_55->emitters_0[e_4 + 6U], kernelContext_55->emitters_0[e_4 + 7U], kernelContext_55->emitters_0[e_4 + 8U]);
                float su_2 = sqrt(qLobe_0.x);


                float3 toL_4 = a_10 * float3((1.0f - su_2))  + b_4 * float3((su_2 * (1.0f - ub_1)))  + cVert_1 * float3((su_2 * ub_1))  - p_21;
                float d2_2 = dot(toL_4, toL_4);
                float dist_12 = sqrt(d2_2);
                float3 wi_12 = toL_4 / float3(dist_12) ;
                float cosi_8 = dot(n_20, wi_12);
                float cosl_2 = dot(normalize(cross(b_4 - a_10, cVert_1 - a_10)), - wi_12);
                uint _S693 = e_4 + 15U;

#line 2948
                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_55->emitters_0[_S693]);
                if(cosi_8 > 0.0f)
                {

#line 2949
                    ok_0 = cosl_2 > 9.9999997473787516e-06f;

#line 2949
                }
                else
                {

#line 2949
                    ok_0 = false;

#line 2949
                }

#line 2949
                if(ok_0)
                {

#line 2949
                    ok_1 = sp_2 > 0.0f;

#line 2949
                }
                else
                {

#line 2949
                    ok_1 = false;

#line 2949
                }

#line 2949
                if(ok_1)
                {

#line 2949
                    refracted_0 = ((as_type<uint>((kernelContext_55->emitters_0[e_4 + 14U]))) & _S595) != 0U;

#line 2949
                }
                else
                {

#line 2949
                    refracted_0 = false;

#line 2949
                }

#line 2949
                if(refracted_0)
                {

#line 2949
                    bool _S694 = occluded_0(p_21, wi_12, dist_12 * 0.99900001287460327f, kernelContext_55);


                    if(alive_0)
                    {

#line 2952
                        haveShadow_0 = _S438;

#line 2952
                    }
                    else
                    {

#line 2952
                        haveShadow_0 = false;

#line 2952
                    }
                    bool _S695 = !_S694;

#line 2953
                    bool _S696;

#line 2953
                    if(_S695)
                    {

#line 2953
                        _S696 = true;

#line 2953
                    }
                    else
                    {

#line 2953
                        _S696 = haveShadow_0;

#line 2953
                    }

#line 2953
                    if(_S696)
                    {
                        float pl_6 = (1.0f - envPickP_0) * kernelContext_55->emitters_0[e_4 + 13U] * d2_2 / (kernelContext_55->emitters_0[e_4 + 12U] * cosl_2);
                        float3 wiL_12 = float3(dot(wi_12, T_2), dot(wi_12, B_2), cosi_8);

#line 2956
                        thread Surface_0 _S697 = surf_3;

#line 2956
                        float _S698 = reflectivePdf_0(&_S697, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 2958
                            us_0 = 1.0f;

#line 2958
                        }
                        else
                        {

#line 2958
                            float _S699 = pl_6 * pl_6;

#line 2958
                            us_0 = _S699 / (_S699 + _S698 * _S698);

#line 2958
                        }
                        float3 leE_2 = float3(kernelContext_55->emitters_0[e_4 + 9U], kernelContext_55->emitters_0[e_4 + 10U], kernelContext_55->emitters_0[e_4 + 11U]) * float3(sp_2) ;

#line 2959
                        thread Surface_0 _S700 = surf_3;

#line 2959
                        Lobes_0 _S701 = evalLobes_0(&_S700, woL_8, wiL_12, kernelContext_55);
                        thread Lobes_0 l_9 = _S701;
                        float3 _S702 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2961
                        (&l_9)->diffuse_0 = _S702;

#line 2961
                        float3 _S703 = float3(pl_6) ;
                        float3 cd_3 = thr_4 * _S702 * leE_2 / _S703 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_4 * (&l_9)->specular_1 * leE_2 / _S703 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S695)
                        {

#line 2964
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_55);

#line 2964
                        }

                        if(haveShadow_0)
                        {
                            float3 _S704 = cd_3 + cs_4;

#line 2968
                            float vv_1 = lum_0(_S704);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S694)
                            {

#line 2970
                                g1_0 = 0.0f;

#line 2970
                            }
                            else
                            {

#line 2970
                                g1_0 = vv_1;

#line 2970
                            }

#line 2970
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;

#line 2970
                            float3 _S705 = float3(cosi_8) ;
                            float3 _S706 = cd_3 / _S705;

#line 2971
                            float3 _S707 = cs_4 / _S705;

#line 2971
                            if(_S694)
                            {

#line 2971
                                pTree_0 = 0.0f;

#line 2971
                            }
                            else
                            {

#line 2971
                                pTree_0 = 1.0f;

#line 2971
                            }

#line 2971
                            if(_S694)
                            {

#line 2971
                                pEnvCat_0 = 0.0f;

#line 2971
                            }
                            else
                            {

#line 2971
                                pEnvCat_0 = cosi_8;

#line 2971
                            }

#line 2971
                            addSlot_0(pixel_10, 3U, _S706, _S707, wi_12, pTree_0, pEnvCat_0, kernelContext_55);
                            if(_S695)
                            {

#line 2972
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_55->emitters_0[_S693]), _S704, kernelContext_55);

#line 2972
                            }

#line 2966
                        }

#line 2953
                    }

#line 2949
                }

#line 2926
            }

#line 2979
            if(chooseEnv_0)
            {

                if(depth_6 < 2U)
                {

#line 2982
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2982
                }
                else
                {

#line 2983
                    float _S708 = Rng_next_0(&rng_6);

#line 2983
                    float _S709 = Rng_next_0(&rng_6);

#line 2983
                    qLobe_0 = float2(_S708, _S709);

#line 2982
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_1;
                thread float3 leE_3;

#line 2987
                float3 _S710 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_1, &leE_3, kernelContext_55);

                float cosi_9 = dot(n_20, _S710);
                if(pdfE_1 > 0.0f)
                {

#line 2990
                    ok_0 = cosi_9 > 0.0f;

#line 2990
                }
                else
                {

#line 2990
                    ok_0 = false;

#line 2990
                }

#line 2990
                if(ok_0)
                {

#line 2990
                    bool _S711 = occluded_0(p_21, _S710, 1.00000001504746622e+30f, kernelContext_55);


                    if(alive_0)
                    {

#line 2993
                        haveShadow_0 = _S438;

#line 2993
                    }
                    else
                    {

#line 2993
                        haveShadow_0 = false;

#line 2993
                    }
                    bool _S712 = !_S711;

#line 2994
                    if(_S712)
                    {

#line 2994
                        ok_1 = true;

#line 2994
                    }
                    else
                    {

#line 2994
                        ok_1 = haveShadow_0;

#line 2994
                    }

#line 2994
                    if(ok_1)
                    {
                        float pl_7 = uc_1 * pdfE_1;
                        float3 wiL_13 = float3(dot(_S710, T_2), dot(_S710, B_2), cosi_9);

#line 2997
                        thread Surface_0 _S713 = surf_3;

#line 2997
                        float _S714 = reflectivePdf_0(&_S713, woL_8, wiL_13);

                        if(nrcCut_0)
                        {

#line 2999
                            us_0 = 1.0f;

#line 2999
                        }
                        else
                        {

#line 2999
                            float _S715 = pl_7 * pl_7;

#line 2999
                            us_0 = _S715 / (_S715 + _S714 * _S714);

#line 2999
                        }

#line 2999
                        thread Surface_0 _S716 = surf_3;

#line 2999
                        Lobes_0 _S717 = evalLobes_0(&_S716, woL_8, wiL_13, kernelContext_55);
                        thread Lobes_0 l_10 = _S717;
                        float3 _S718 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3001
                        (&l_10)->diffuse_0 = _S718;

#line 3001
                        float3 _S719 = float3(pl_7) ;
                        float3 cd_4 = thr_4 * _S718 * leE_3 / _S719 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_4 * (&l_10)->specular_1 * leE_3 / _S719 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S712)
                        {

#line 3004
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_55);

#line 3004
                        }

                        if(haveShadow_0)
                        {
                            float3 _S720 = cd_4 + cs_5;

#line 3008
                            float vv_2 = lum_0(_S720);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S711)
                            {

#line 3010
                                g1_0 = 0.0f;

#line 3010
                            }
                            else
                            {

#line 3010
                                g1_0 = vv_2;

#line 3010
                            }

#line 3010
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            if(kernelContext_55->params_0[int(41)] == 0U)
                            {

#line 3011
                                float3 _S721 = float3(cosi_9) ;
                                float3 _S722 = cd_4 / _S721;

#line 3012
                                float3 _S723 = cs_5 / _S721;

#line 3012
                                if(_S711)
                                {

#line 3012
                                    pTree_0 = 0.0f;

#line 3012
                                }
                                else
                                {

#line 3012
                                    pTree_0 = 1.0f;

#line 3012
                                }

#line 3012
                                if(_S711)
                                {

#line 3012
                                    pEnvCat_0 = 0.0f;

#line 3012
                                }
                                else
                                {

#line 3012
                                    pEnvCat_0 = cosi_9;

#line 3012
                                }

#line 3012
                                addSlot_0(pixel_10, 3U, _S722, _S723, _S710, pTree_0, pEnvCat_0, kernelContext_55);

#line 3011
                            }

                            if(_S712)
                            {

#line 3013
                                addLightGroup_0(pixel_10, kernelContext_55->params_0[int(110)] & 7U, _S720, kernelContext_55);

#line 3013
                            }

#line 3006
                        }

#line 2994
                    }

#line 2990
                }

#line 2979
            }

#line 2489
        }

#line 3021
        if(nrcCut_0)
        {

            float3 _S724 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3024
            float3 _S725 = nrcQuery_0(p_21, n_20, kernelContext_55);

#line 3024
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S724 * _S725, kernelContext_55);

#line 3024
            lambda_1 = lambda_2;

#line 3024
            alive_0 = false;

#line 3024
            thr_1 = thr_4;

            break;
        }



        bool _S726 = depth_6 < 2U;
        if(_S726)
        {

#line 3032
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 3032
        }
        else
        {

#line 3033
            float _S727 = Rng_next_0(&rng_6);

#line 3033
            float _S728 = Rng_next_0(&rng_6);

#line 3033
            qLobe_0 = float2(_S727, _S728);

#line 3032
        }

        float lobe_0 = qLobe_0.x;

#line 3034
        float2 qBsdf_0;

        if(_S726)
        {

#line 3036
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 3036
        }
        else
        {

#line 3037
            float _S729 = Rng_next_0(&rng_6);

#line 3037
            float _S730 = Rng_next_0(&rng_6);

#line 3037
            qBsdf_0 = float2(_S729, _S730);

#line 3036
        }

        float u1_6 = qBsdf_0.x;
        float u2_6 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 3048
        if(sssCompiled_0)
        {

#line 3048
            _S584 = pSssBranch_0 > 0.0f;

#line 3048
        }
        else
        {

#line 3048
            _S584 = false;

#line 3048
        }

#line 3048
        if(_S584)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_4;
            float _S731 = pBase_0 * (1.0f - metallic_4);

#line 3056
            float pTrans_0 = _S731 * transmission_2;
            float pSpec_0 = _S731 * (1.0f - transmission_2) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_8 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_0 = dot(woL_8, h_8);
                float3 wiL_14 = float3((2.0f * woh_0))  * h_8 - woL_8;
                float _S732 = wiL_14.z;
                float3 _S733 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S732, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3065
                ok_0 = _S732 > 0.0f;

#line 3065
                lobeCls_0 = 1U;

#line 3065
                refracted_0 = false;

#line 3065
                wiL_7 = wiL_14;

#line 3065
                w_11 = _S733;

#line 3059
            }
            else
            {

#line 3067
                float _S734 = pCoat_0 + pSheen_0;

#line 3067
                if(uLobe_0 < _S734)
                {
                    float3 wiL_15 = cosineLocal_0(u1_6, u2_6);

                    float _S735 = wiL_15.z;

#line 3071
                    float3 _S736 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S735, normalize(woL_8 + wiL_15).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S735 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3071
                    ok_0 = true;

#line 3071
                    lobeCls_0 = 1U;

#line 3071
                    refracted_0 = false;

#line 3071
                    wiL_7 = wiL_15;

#line 3071
                    w_11 = _S736;

#line 3067
                }
                else
                {



                    float _S737 = _S734 + pMetal_0;

#line 3073
                    if(uLobe_0 < _S737)
                    {
                        float3 h_9 = sampleVndfAniso_0(woL_8, alphaX_1, _S545, u1_6, u2_6);
                        float woh_1 = dot(woL_8, h_9);
                        float3 wiL_16 = float3((2.0f * woh_1))  * h_9 - woL_8;
                        bool _S738 = (wiL_16.z) > 0.0f;
                        float3 _S739 = schlick_0(albedo_6, woh_1);

#line 3079
                        float _S740 = woL_8.z;

#line 3079
                        thread Surface_0 _S741 = surf_3;

#line 3079
                        float3 _S742 = multiscatterFactor_0(&_S741, _S740, kernelContext_55);

#line 3079
                        float3 _S743 = _S739 * _S742 * float3(G1Aniso_0(wiL_16, alphaX_1, _S545))  * float3(coatBaseScale_0) ;

#line 3079
                        ok_0 = _S738;

#line 3079
                        lobeCls_0 = 1U;

#line 3079
                        refracted_0 = false;

#line 3079
                        wiL_7 = wiL_16;

#line 3079
                        w_11 = _S743;

#line 3073
                    }
                    else
                    {

#line 3081
                        float _S744 = _S737 + pTrans_0;

#line 3081
                        if(uLobe_0 < _S744)
                        {
                            float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S545, u1_6, u2_6);
                            float woh_2 = dot(woL_8, h_10);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_17 = float3((2.0f * woh_2))  * h_10 - woL_8;

                                float3 _S745 = float3((G1Aniso_0(wiL_17, alphaX_1, _S545) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3089
                                ok_0 = (wiL_17.z) > 0.0f;

#line 3089
                                lobeCls_0 = 1U;

#line 3089
                                refracted_0 = false;

#line 3089
                                wiL_7 = wiL_17;

#line 3089
                                w_11 = _S745;

#line 3085
                            }
                            else
                            {

#line 3093
                                float r_11 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_11 * r_11 * (1.0f - woh_2 * woh_2);

#line 3094
                                float3 _S746 = float3(r_11) ;
                                float3 wiL_18 = - woL_8 * _S746 + float3((r_11 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_10;
                                if((wiL_18.z) < 0.0f)
                                {

#line 3096
                                    chooseEnv_0 = k_8 > 0.0f;

#line 3096
                                }
                                else
                                {

#line 3096
                                    chooseEnv_0 = false;

#line 3096
                                }


                                float3 _S747 = albedo_6 * float3(G1Aniso_0(wiL_18, alphaX_1, _S545))  * _S746 * _S746 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3099
                                ok_0 = chooseEnv_0;

#line 3099
                                lobeCls_0 = 2U;

#line 3099
                                refracted_0 = true;

#line 3099
                                wiL_7 = wiL_18;

#line 3099
                                w_11 = _S747;

#line 3085
                            }

#line 3081
                        }
                        else
                        {

#line 3102
                            if(uLobe_0 < (_S744 + pSpec_0))
                            {
                                float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S545, u1_6, u2_6);
                                float woh_3 = dot(woL_8, h_11);
                                float3 wiL_19 = float3((2.0f * woh_3))  * h_11 - woL_8;

                                float3 _S748 = float3((fresnelDielectric_0(woh_3, ior_4) / fSel_4 * G1Aniso_0(wiL_19, alphaX_1, _S545) * coatBaseScale_0)) ;

#line 3108
                                ok_0 = (wiL_19.z) > 0.0f;

#line 3108
                                lobeCls_0 = 1U;

#line 3108
                                wiL_7 = wiL_19;

#line 3108
                                w_11 = _S748;

#line 3102
                            }
                            else
                            {

#line 3112
                                float3 _S749 = cosineLocal_0(u1_6, u2_6);
                                float3 _S750 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3113
                                ok_0 = true;

#line 3113
                                lobeCls_0 = 0U;

#line 3113
                                wiL_7 = _S749;

#line 3113
                                w_11 = _S750;

#line 3102
                            }

#line 3102
                            refracted_0 = false;

#line 3081
                        }

#line 3073
                    }

#line 3067
                }

#line 3059
            }

#line 3048
        }
        else
        {

#line 3121
            if(layeredBsdfCompiled_0)
            {
                if(_S726)
                {

#line 3123
                    if(((&surf_3)->coat_0) > 0.0f)
                    {

#line 3123
                        chooseEnv_0 = true;

#line 3123
                    }
                    else
                    {

#line 3123
                        chooseEnv_0 = ((&surf_3)->sheenP_0) > 0.0f;

#line 3123
                    }

#line 3123
                }
                else
                {

#line 3123
                    chooseEnv_0 = false;

#line 3123
                }

#line 3123
                float2 qLayer_0;
                if(chooseEnv_0)
                {

#line 3124
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 3124
                }
                else
                {

#line 3124
                    qLayer_0 = float2(1.0f, 1.0f);

#line 3124
                }

                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 3126
                    if(_S726)
                    {

#line 3126
                        uc_1 = qLayer_0.x;

#line 3126
                    }
                    else
                    {

#line 3126
                        float _S751 = Rng_next_0(&rng_6);

#line 3126
                        uc_1 = _S751;

#line 3126
                    }

#line 3126
                }
                else
                {

#line 3126
                    uc_1 = 1.0f;

#line 3126
                }
                if(((&surf_3)->sheenP_0) > 0.0f)
                {

#line 3127
                    if(_S726)
                    {

#line 3127
                        us_0 = qLayer_0.y;

#line 3127
                    }
                    else
                    {

#line 3127
                        float _S752 = Rng_next_0(&rng_6);

#line 3127
                        us_0 = _S752;

#line 3127
                    }

#line 3127
                }
                else
                {

#line 3127
                    us_0 = 1.0f;

#line 3127
                }

#line 3121
            }
            else
            {

#line 3121
                uc_1 = 1.0f;

#line 3121
                us_0 = 1.0f;

#line 3121
            }

#line 3129
            if(layeredBsdfCompiled_0)
            {

#line 3129
                chooseEnv_0 = uc_1 < ((&surf_3)->coatP_0);

#line 3129
            }
            else
            {

#line 3129
                chooseEnv_0 = false;

#line 3129
            }

#line 3129
            if(chooseEnv_0)
            {
                float3 h_12 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_4 = dot(woL_8, h_12);
                float3 wiL_20 = float3((2.0f * woh_4))  * h_12 - woL_8;
                float _S753 = wiL_20.z;
                float3 _S754 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S753, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3135
                ok_0 = _S753 > 0.0f;

#line 3135
                lobeCls_0 = 1U;

#line 3135
                refracted_0 = false;

#line 3135
                wiL_7 = wiL_20;

#line 3135
                w_11 = _S754;

#line 3129
            }
            else
            {

#line 3137
                if(layeredBsdfCompiled_0)
                {

#line 3137
                    isTrans_0 = us_0 < ((&surf_3)->sheenP_0);

#line 3137
                }
                else
                {

#line 3137
                    isTrans_0 = false;

#line 3137
                }

#line 3137
                if(isTrans_0)
                {

                    float3 wiL_21 = cosineLocal_0(u1_6, u2_6);

                    float _S755 = wiL_21.z;

#line 3142
                    float3 _S756 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S755, normalize(woL_8 + wiL_21).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S755 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3142
                    ok_0 = true;

#line 3142
                    lobeCls_0 = 1U;

#line 3142
                    refracted_0 = false;

#line 3142
                    wiL_7 = wiL_21;

#line 3142
                    w_11 = _S756;

#line 3137
                }
                else
                {

#line 3144
                    if(lobe_0 < metallic_4)
                    {
                        if(layeredBsdfCompiled_0)
                        {

#line 3146
                            wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S545, u1_6, u2_6);

#line 3146
                        }
                        else
                        {

#line 3146
                            wiL_7 = sampleVndf_0(woL_8, _S545, u1_6, u2_6);

#line 3146
                        }
                        float woh_5 = dot(woL_8, wiL_7);
                        float3 wiL_22 = float3((2.0f * woh_5))  * wiL_7 - woL_8;
                        float _S757 = wiL_22.z;

#line 3149
                        bool _S758 = _S757 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3151
                            _S585 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3151
                        }
                        else
                        {

#line 3151
                            _S585 = false;

#line 3151
                        }

#line 3151
                        if(_S585)
                        {

#line 3151
                            w_11 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 1.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3151
                        }
                        else
                        {

#line 3151
                            w_11 = fM_0;

#line 3151
                        }

                        if(layeredBsdfCompiled_0)
                        {

#line 3153
                            g1_0 = G1Aniso_0(wiL_22, alphaX_1, _S545);

#line 3153
                        }
                        else
                        {

#line 3153
                            g1_0 = G1_0(max(_S757, 0.0f), _S545);

#line 3153
                        }
                        float _S759 = woL_8.z;

#line 3154
                        thread Surface_0 _S760 = surf_3;

#line 3154
                        float3 _S761 = multiscatterFactor_0(&_S760, _S759, kernelContext_55);

#line 3154
                        float3 _S762 = w_11 * _S761 * float3(g1_0)  * float3(coatBaseScale_0) ;

#line 3154
                        ok_0 = _S758;

#line 3154
                        lobeCls_0 = 1U;

#line 3154
                        refracted_0 = false;

#line 3154
                        wiL_7 = wiL_22;

#line 3154
                        w_11 = _S762;

#line 3144
                    }
                    else
                    {

#line 3156
                        if(transmissionCompiled_0)
                        {

#line 3156
                            _S585 = lobe_0 < (metallic_4 + (1.0f - metallic_4) * transmission_2);

#line 3156
                        }
                        else
                        {

#line 3156
                            _S585 = false;

#line 3156
                        }

#line 3156
                        if(_S585)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3158
                                wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S545, u1_6, u2_6);

#line 3158
                            }
                            else
                            {

#line 3158
                                wiL_7 = sampleVndf_0(woL_8, _S545, u1_6, u2_6);

#line 3158
                            }
                            float woh_6 = dot(woL_8, wiL_7);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_3);
                            if(layeredBsdfCompiled_0)
                            {

#line 3161
                                ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3161
                            }
                            else
                            {

#line 3161
                                ok_0 = false;

#line 3161
                            }
                            if(ok_0)
                            {

#line 3162
                                w_11 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3162
                            }
                            else
                            {

#line 3162
                                w_11 = float3(fDie_0) ;

#line 3162
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_23 = float3((2.0f * woh_6))  * wiL_7 - woL_8;
                                float _S763 = wiL_23.z;

#line 3167
                                bool _S764 = _S763 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3168
                                    g1_0 = G1Aniso_0(wiL_23, alphaX_1, _S545);

#line 3168
                                }
                                else
                                {

#line 3168
                                    g1_0 = G1_0(max(_S763, 0.0f), _S545);

#line 3168
                                }
                                float3 _S765 = w_11 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((g1_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3169
                                ok_1 = _S764;

#line 3169
                                lobeCls_0 = 1U;

#line 3169
                                refracted_0 = false;

#line 3169
                                wiL_8 = wiL_23;

#line 3169
                                w_12 = _S765;

#line 3164
                            }
                            else
                            {

#line 3173
                                float r_12 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_12 * r_12 * (1.0f - woh_6 * woh_6);
                                float3 wiL_24 = - woL_8 * float3(r_12)  + float3((r_12 * woh_6 - sqrt(max(k_9, 0.0f))))  * wiL_7;
                                float _S766 = wiL_24.z;

#line 3176
                                if(_S766 < 0.0f)
                                {

#line 3176
                                    ok_1 = k_9 > 0.0f;

#line 3176
                                }
                                else
                                {

#line 3176
                                    ok_1 = false;

#line 3176
                                }



                                if(layeredBsdfCompiled_0)
                                {

#line 3180
                                    g1_0 = G1Aniso_0(wiL_24, alphaX_1, _S545);

#line 3180
                                }
                                else
                                {

#line 3180
                                    g1_0 = G1_0(max(abs(_S766), 0.0f), _S545);

#line 3180
                                }
                                float3 _S767 = albedo_6 * ((float3(1.0f)  - w_11) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((g1_0 * r_12 * r_12 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3181
                                lobeCls_0 = 2U;

#line 3181
                                refracted_0 = true;

#line 3181
                                wiL_8 = wiL_24;

#line 3181
                                w_12 = _S767;

#line 3164
                            }

#line 3164
                            ok_0 = ok_1;

#line 3164
                            wiL_7 = wiL_8;

#line 3164
                            w_11 = w_12;

#line 3156
                        }
                        else
                        {

#line 3184
                            if(u3_1 < fSel_4)
                            {
                                if(layeredBsdfCompiled_0)
                                {

#line 3186
                                    wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S545, u1_6, u2_6);

#line 3186
                                }
                                else
                                {

#line 3186
                                    wiL_7 = sampleVndf_0(woL_8, _S545, u1_6, u2_6);

#line 3186
                                }
                                float woh_7 = dot(woL_8, wiL_7);
                                float3 wiL_25 = float3((2.0f * woh_7))  * wiL_7 - woL_8;
                                float _S768 = wiL_25.z;

#line 3189
                                bool _S769 = _S768 > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, ior_4)) ;
                                if(layeredBsdfCompiled_0)
                                {

#line 3191
                                    ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3191
                                }
                                else
                                {

#line 3191
                                    ok_0 = false;

#line 3191
                                }

#line 3191
                                if(ok_0)
                                {

#line 3191
                                    w_11 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3191
                                }
                                else
                                {

#line 3191
                                    w_11 = fD_0;

#line 3191
                                }

                                if(layeredBsdfCompiled_0)
                                {

#line 3193
                                    g1_0 = G1Aniso_0(wiL_25, alphaX_1, _S545);

#line 3193
                                }
                                else
                                {

#line 3193
                                    g1_0 = G1_0(max(_S768, 0.0f), _S545);

#line 3193
                                }
                                float3 _S770 = w_11 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((g1_0 * coatBaseScale_0)) ;

#line 3194
                                ok_0 = _S769;

#line 3194
                                lobeCls_0 = 1U;

#line 3194
                                wiL_7 = wiL_25;

#line 3194
                                w_11 = _S770;

#line 3184
                            }
                            else
                            {

#line 3198
                                float3 _S771 = cosineLocal_0(u1_6, u2_6);
                                float3 _S772 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3199
                                ok_0 = true;

#line 3199
                                lobeCls_0 = 0U;

#line 3199
                                wiL_7 = _S771;

#line 3199
                                w_11 = _S772;

#line 3184
                            }

#line 3184
                            refracted_0 = false;

#line 3156
                        }

#line 3144
                    }

#line 3137
                }

#line 3129
            }

#line 3048
        }

#line 3203
        if(!ok_0)
        {

#line 3203
            lambda_1 = lambda_2;

#line 3203
            alive_0 = false;

#line 3203
            thr_1 = thr_4;
            break;
        }

#line 3205
        if(_S438)
        {

#line 3205
            cls_5 = lobeCls_0;

#line 3205
        }
        else
        {

#line 3205
            cls_5 = cls_4;

#line 3205
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 3208
            uc_1 = 0.0f;

#line 3208
        }
        else
        {

#line 3208
            thread Surface_0 _S773 = surf_3;

#line 3208
            float _S774 = reflectivePdf_0(&_S773, woL_8, wiL_7);

#line 3208
            uc_1 = _S774;

#line 3208
        }

#line 3208
        st_2->qPrev_0 = uc_1;
        st_2->prevInst_0 = _S436 + 1U;

        float3 dir_3 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_20);

        float side_0 = dot(dir_3, ng_2);
        if(refracted_0)
        {

#line 3214
            chooseEnv_0 = side_0 >= 0.0f;

#line 3214
        }
        else
        {

#line 3214
            chooseEnv_0 = side_0 <= 0.0f;

#line 3214
        }

#line 3214
        if(chooseEnv_0)
        {

#line 3214
            dir_2 = dir_3;

#line 3214
            cls_4 = cls_5;

#line 3214
            lambda_1 = lambda_2;

#line 3214
            alive_0 = false;

#line 3214
            thr_1 = thr_4;
            break;
        }

#line 3216
        if(side_0 > 0.0f)
        {

#line 3216
            wiL_8 = p_21;

#line 3216
        }
        else
        {

#line 3216
            wiL_8 = offsetRayT_0(hit_2, - ng_2, _S452);

#line 3216
        }
        float3 thr_6 = thr_4 * w_11;

        if(depth_6 >= (kernelContext_55->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S775 = Rng_next_0(&rng_6);

#line 3222
            if(_S775 > pr_1)
            {

#line 3222
                org_2 = wiL_8;

#line 3222
                dir_2 = dir_3;

#line 3222
                cls_4 = cls_5;

#line 3222
                lambda_1 = lambda_2;

#line 3222
                alive_0 = false;

#line 3222
                thr_1 = thr_6;
                break;
            }

#line 3223
            thr_1 = thr_6 / float3(pr_1) ;

#line 3219
        }
        else
        {

#line 3219
            thr_1 = thr_6;

#line 3219
        }

#line 1913
        uint _S776 = once_0 + 1U;

#line 1913
        cls_4 = cls_5;

#line 1913
        dir_2 = dir_3;

#line 1913
        org_2 = wiL_8;

#line 1913
        lambda_1 = lambda_2;

#line 1913
        once_0 = _S776;

#line 1913
    }

#line 3227
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_2;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->lambda_0 = lambda_1;
    if(depth_6 == 0U)
    {

#line 3233
        _S424 = st_2->gi_0;

#line 3233
    }
    else
    {

#line 3233
        _S424 = false;

#line 3233
    }

#line 3233
    if(_S424)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 3236
        k_7 = 0U;
        for(;;)
        {

#line 3237
            if(k_7 < 3U)
            {
            }
            else
            {

#line 3237
                break;
            }
            *(kernelContext_55->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_55->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3237
            k_7 = k_7 + 1U;

#line 3237
        }

#line 3242
        *(kernelContext_55->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3233
    }

#line 3244
    return alive_0;
}


#line 34 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_22, float v_6, KernelContext_0 thread* kernelContext_56)
{

#line 34
    uint _S777 = pathCount_0(kernelContext_56);

#line 34
    *(kernelContext_56->state_0+(f_3 * _S777 + p_22)) = (as_type<uint>((v_6)));

#line 34
    return;
}


#line 36
void put3_0(uint f_4, uint p_23, float3 v_7, KernelContext_0 thread* kernelContext_57)
{

#line 36
    putF_0(f_4, p_23, v_7.x, kernelContext_57);

#line 36
    putF_0(f_4 + 1U, p_23, v_7.y, kernelContext_57);

#line 36
    putF_0(f_4 + 2U, p_23, v_7.z, kernelContext_57);

#line 36
    return;
}


#line 44
void storePath_0(const PathState_0 thread* s_16, uint p_24, KernelContext_0 thread* kernelContext_58)
{

#line 44
    uint _S778 = pathCount_0(kernelContext_58);

#line 44
    put3_0(0U, p_24, s_16->org_0, kernelContext_58);

#line 44
    put3_0(3U, p_24, s_16->dir_0, kernelContext_58);

#line 44
    put3_0(6U, p_24, s_16->thr_0, kernelContext_58);

#line 50
    *(kernelContext_58->state_0+(9U * _S778 + p_24)) = s_16->rng_0;
    uint device* _S779 = kernelContext_58->state_0+(10U * _S778 + p_24);

#line 51
    uint _S780 = s_16->cls_0;

#line 51
    uint _S781;
    if(s_16->misPrev_0)
    {

#line 52
        _S781 = 16U;

#line 52
    }
    else
    {

#line 52
        _S781 = 0U;

#line 52
    }

#line 52
    uint _S782 = _S780 | _S781;
    if(s_16->restir_1)
    {

#line 53
        _S781 = 32U;

#line 53
    }
    else
    {

#line 53
        _S781 = 0U;

#line 53
    }

#line 53
    uint _S783 = _S782 | _S781;
    if(s_16->gi_0)
    {

#line 54
        _S781 = 64U;

#line 54
    }
    else
    {

#line 54
        _S781 = 0U;

#line 54
    }

#line 54
    uint _S784 = _S783 | _S781;
    if(s_16->prevTransmissive_0)
    {

#line 55
        _S781 = 128U;

#line 55
    }
    else
    {

#line 55
        _S781 = 0U;

#line 55
    }

#line 51
    *_S779 = (_S784 | _S781) | ((s_16->prevInst_0) << 8U);

#line 51
    putF_0(11U, p_24, s_16->pathLen_0, kernelContext_58);

#line 51
    putF_0(12U, p_24, s_16->qPrev_0, kernelContext_58);

#line 51
    put3_0(13U, p_24, (&s_16->parts_0)->total_0, kernelContext_58);

#line 51
    putF_0(16U, p_24, s_16->lambda_0, kernelContext_58);

#line 61
    *(kernelContext_58->state_0+(17U * _S778 + p_24)) = s_16->prevN_0;

#line 61
    putF_0(18U, p_24, s_16->prevPTree_0, kernelContext_58);

#line 61
    putF_0(19U, p_24, s_16->prevPEnv_0, kernelContext_58);

#line 61
    bool _S785;


    if(lightingCompiled_0)
    {

#line 64
        _S785 = kernelContext_58->params_0[int(28)] != 0U;

#line 64
    }
    else
    {

#line 64
        _S785 = false;

#line 64
    }

#line 64
    if(_S785)
    {

#line 64
        put3_0(20U, p_24, (&s_16->parts_0)->directDiffuse_0, kernelContext_58);

#line 64
        put3_0(23U, p_24, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_58);

#line 64
        put3_0(26U, p_24, (&s_16->parts_0)->specular_0, kernelContext_58);

#line 64
        put3_0(29U, p_24, (&s_16->parts_0)->transmission_0, kernelContext_58);

#line 64
        put3_0(32U, p_24, (&s_16->parts_0)->emission_0, kernelContext_58);

#line 64
        putF_0(35U, p_24, s_16->visLit_0, kernelContext_58);

#line 64
        putF_0(36U, p_24, s_16->visTotal_0, kernelContext_58);

#line 64
    }

#line 74
    return;
}


#line 3276 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_59)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_59->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_59->restir_0+so_3);
    float m_1 = *(kernelContext_59->restir_0+(so_3 + 1U)) + 1.0f;
    float _S786 = *(kernelContext_59->restir_0+(so_3 + 2U));
    float3 _S787 = float3(*(kernelContext_59->restir_0+(so_3 + 3U)), *(kernelContext_59->restir_0+(so_3 + 4U)), *(kernelContext_59->restir_0+(so_3 + 5U)));
    float3 _S788 = float3(*(kernelContext_59->restir_0+(so_3 + 6U)), *(kernelContext_59->restir_0+(so_3 + 7U)), *(kernelContext_59->restir_0+(so_3 + 8U)));
    float3 _S789 = float3(*(kernelContext_59->restir_0+(so_3 + 9U)), *(kernelContext_59->restir_0+(so_3 + 10U)), *(kernelContext_59->restir_0+(so_3 + 11U)));
    float3 _S790 = float3(*(kernelContext_59->restir_0+(so_3 + 12U)), *(kernelContext_59->restir_0+(so_3 + 13U)), *(kernelContext_59->restir_0+(so_3 + 14U)));
    float _S791 = *(kernelContext_59->restir_0+(so_3 + 15U));

#line 3287
    float _S792 = *(kernelContext_59->restir_0+(so_3 + 16U));

#line 3287
    float _S793 = *(kernelContext_59->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_59->restir_0+(so_3 + 18U)), *(kernelContext_59->restir_0+(so_3 + 19U)), *(kernelContext_59->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_59->restir_0+(so_3 + 21U));

#line 3289
    bool own_0;
    if((as_type<uint>((*(kernelContext_59->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 3290
        own_0 = qPrev_1 > 0.0f;

#line 3290
    }
    else
    {

#line 3290
        own_0 = false;

#line 3290
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 3291
    float pSel_2;

#line 3291
    float wsum_6;

#line 3291
    float W_1;

#line 3291
    float3 lSel_2;

#line 3291
    float3 cSel_2;

#line 3291
    float3 xSel_2;

#line 3291
    float3 nSel_2;

#line 3291
    float3 result_0;

    if(own_0)
    {
        float3 cOwn_0 = giTotal_0 * float3(qPrev_1) ;
        float pOwn_0 = lum_0(cOwn_0);
        if(pOwn_0 > 0.0f)
        {
            float wOwn_0 = pOwn_0 / qPrev_1;
            float wsum_7 = wsum_5 + wOwn_0;
            thread Rng_0 r_13;
            (&r_13)->state_1 = pcg_0(pixel_11 ^ (pcg_0(kernelContext_59->params_0[int(6)] * 2246822507U + 4660U + kernelContext_59->params_0[int(43)] * 1759714724U)));
            float _S794 = Rng_next_0(&r_13);

#line 3303
            if((_S794 * wsum_7) < wOwn_0)
            {


                float3 _S795 = float3(*(kernelContext_59->restir_0+(co_3 + 16U)), *(kernelContext_59->restir_0+(co_3 + 17U)), *(kernelContext_59->restir_0+(co_3 + 18U)));
                float3 _S796 = float3(*(kernelContext_59->restir_0+(co_3 + 19U)), *(kernelContext_59->restir_0+(co_3 + 20U)), *(kernelContext_59->restir_0+(co_3 + 21U)));
                if(_S791 > 9.9999997473787516e-05f)
                {

#line 3309
                    pSel_2 = giTotal_0.x / _S791;

#line 3309
                }
                else
                {

#line 3309
                    pSel_2 = 0.0f;

#line 3309
                }

#line 3309
                if(_S792 > 9.9999997473787516e-05f)
                {

#line 3309
                    wsum_6 = giTotal_0.y / _S792;

#line 3309
                }
                else
                {

#line 3309
                    wsum_6 = 0.0f;

#line 3309
                }

#line 3309
                if(_S793 > 9.9999997473787516e-05f)
                {

#line 3309
                    W_1 = giTotal_0.z / _S793;

#line 3309
                }
                else
                {

#line 3309
                    W_1 = 0.0f;

#line 3309
                }

#line 3309
                float3 _S797 = float3(pSel_2, wsum_6, W_1);

#line 3309
                pSel_2 = pOwn_0;

#line 3309
                lSel_2 = _S797;

#line 3309
                cSel_2 = cOwn_0;

#line 3309
                xSel_2 = _S795;

#line 3309
                nSel_2 = _S796;

#line 3303
            }
            else
            {

#line 3303
                pSel_2 = _S786;

#line 3303
                lSel_2 = _S790;

#line 3303
                cSel_2 = _S787;

#line 3303
                xSel_2 = _S788;

#line 3303
                nSel_2 = _S789;

#line 3303
            }

#line 3303
            wsum_6 = wsum_7;

#line 3297
        }
        else
        {

#line 3297
            pSel_2 = _S786;

#line 3297
            lSel_2 = _S790;

#line 3297
            cSel_2 = _S787;

#line 3297
            xSel_2 = _S788;

#line 3297
            nSel_2 = _S789;

#line 3297
            wsum_6 = wsum_5;

#line 3297
        }

#line 3297
        result_0 = d0_0;

#line 3293
    }
    else
    {

#line 3314
        float3 result_1 = d0_0 + giTotal_0;

#line 3314
        pSel_2 = _S786;

#line 3314
        lSel_2 = _S790;

#line 3314
        cSel_2 = _S787;

#line 3314
        xSel_2 = _S788;

#line 3314
        nSel_2 = _S789;

#line 3314
        wsum_6 = wsum_5;

#line 3314
        result_0 = result_1;

#line 3293
    }

#line 3319
    if(pSel_2 > 0.0f)
    {

#line 3319
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 3319
    }
    else
    {

#line 3319
        W_1 = 0.0f;

#line 3319
    }
    if(!isfinite(W_1))
    {

#line 3320
        own_0 = true;

#line 3320
    }
    else
    {

#line 3320
        own_0 = W_1 < 0.0f;

#line 3320
    }

#line 3320
    if(own_0)
    {

#line 3320
        own_0 = true;

#line 3320
    }
    else
    {

#line 3320
        own_0 = any(isnan(lSel_2));

#line 3320
    }

#line 3320
    if(own_0)
    {

#line 3320
        own_0 = true;

#line 3320
    }
    else
    {

#line 3320
        own_0 = any(isinf(lSel_2));

#line 3320
    }

#line 3320
    if(own_0)
    {


        float3 _S798 = float3(0.0f) ;

#line 3324
        W_1 = 0.0f;

#line 3324
        lSel_2 = _S798;

#line 3324
        pSel_2 = 0.0f;

#line 3320
    }

#line 3326
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 3326
    uint k_10 = 0U;
    for(;;)
    {

#line 3327
        if(k_10 < 3U)
        {
        }
        else
        {

#line 3327
            break;
        }
        *(kernelContext_59->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_59->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_59->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 3327
        k_10 = k_10 + 1U;

#line 3327
    }

#line 3333
    *(kernelContext_59->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_59->restir_0+(co_3 + 26U)) = m_1;
    float device* _S799 = kernelContext_59->restir_0+(co_3 + 27U);

#line 3335
    if(pSel_2 > 0.0f)
    {

#line 3335
        k_10 = 1U;

#line 3335
    }
    else
    {

#line 3335
        k_10 = 0U;

#line 3335
    }

#line 3335
    *_S799 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_60)
{

#line 3341
    Parts_0 _S800 = st_3->parts_0;

#line 3341
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 3344
        visLit_1 = st_3->visLit_0;

#line 3344
    }
    else
    {

#line 3344
        visLit_1 = 0.0f;

#line 3344
    }

#line 3344
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 3345
        visTotal_1 = st_3->visTotal_0;

#line 3345
    }
    else
    {

#line 3345
        visTotal_1 = 0.0f;

#line 3345
    }

#line 3345
    float3 _S801 = (&st_3->parts_0)->total_0;

#line 3345
    bool _S802;

    if(restirCompiled_0)
    {

#line 3347
        _S802 = st_3->gi_0;

#line 3347
    }
    else
    {

#line 3347
        _S802 = false;

#line 3347
    }

#line 3347
    float3 radiance_0;

#line 3347
    if(_S802)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 3352
            *(kernelContext_60->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 3351
        }

#line 3351
        float3 _S803 = giFinish_0(_S801, pixel_12, kernelContext_60);

#line 3351
        radiance_0 = _S803;

#line 3347
    }
    else
    {

#line 3347
        radiance_0 = _S801;

#line 3347
    }

#line 3355
    if(any(isnan(radiance_0)))
    {

#line 3355
        _S802 = true;

#line 3355
    }
    else
    {

#line 3355
        _S802 = any(isinf(radiance_0));

#line 3355
    }

#line 3355
    Parts_0 parts_1;

#line 3355
    if(_S802)
    {
        float3 _S804 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 3358
            (&parts_1)->total_0 = _S804;

#line 3358
            (&parts_1)->directDiffuse_0 = _S804;

#line 3358
            (&parts_1)->indirectDiffuse_0 = _S804;

#line 3358
            (&parts_1)->specular_0 = _S804;

#line 3358
            (&parts_1)->transmission_0 = _S804;

#line 3358
            (&parts_1)->emission_0 = _S804;

#line 3358
            visLit_1 = 0.0f;

#line 3358
            visTotal_1 = 0.0f;

#line 3358
        }
        else
        {

#line 3358
            parts_1 = _S800;

#line 3358
        }

#line 3358
        radiance_0 = _S804;

#line 3355
    }
    else
    {

#line 3355
        parts_1 = _S800;

#line 3355
    }

#line 3366
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_60->params_0[int(32)] != 0U)
    {
        float l_11 = lum_0(radiance_0);
        uint _S805 = 3U * pixel_12;

#line 3370
        float device* _S806 = kernelContext_60->pixelStats_0+_S805;

#line 3370
        *_S806 = *_S806 + 1.0f;
        float device* _S807 = kernelContext_60->pixelStats_0+(_S805 + 1U);

#line 3371
        *_S807 = *_S807 + l_11;
        float device* _S808 = kernelContext_60->pixelStats_0+(_S805 + 2U);

#line 3372
        *_S808 = *_S808 + l_11 * l_11;

#line 3367
    }

#line 3375
    if(lightingCompiled_0)
    {

#line 3375
        _S802 = kernelContext_60->params_0[int(28)] != 0U;

#line 3375
    }
    else
    {

#line 3375
        _S802 = false;

#line 3375
    }

#line 3375
    if(_S802)
    {
        uint lo_1 = 89U * pixel_12;

#line 3343
        Parts_0 _S809 = parts_1;

#line 3378
        float3 _S810 = float3(0.0f) ;

#line 3378
        if(any((parts_1.directDiffuse_0) != _S810))
        {
            float device* _S811 = kernelContext_60->lighting_0+lo_1;

#line 3380
            *_S811 = *_S811 + _S809.directDiffuse_0.x;
            float device* _S812 = kernelContext_60->lighting_0+(lo_1 + 1U);

#line 3381
            *_S812 = *_S812 + _S809.directDiffuse_0.y;
            float device* _S813 = kernelContext_60->lighting_0+(lo_1 + 2U);

#line 3382
            *_S813 = *_S813 + _S809.directDiffuse_0.z;

#line 3378
        }

#line 3343
        Parts_0 _S814 = parts_1;

#line 3384
        if(any((parts_1.indirectDiffuse_0) != _S810))
        {
            float device* _S815 = kernelContext_60->lighting_0+(lo_1 + 3U);

#line 3386
            *_S815 = *_S815 + _S814.indirectDiffuse_0.x;
            float device* _S816 = kernelContext_60->lighting_0+(lo_1 + 4U);

#line 3387
            *_S816 = *_S816 + _S814.indirectDiffuse_0.y;
            float device* _S817 = kernelContext_60->lighting_0+(lo_1 + 5U);

#line 3388
            *_S817 = *_S817 + _S814.indirectDiffuse_0.z;

#line 3384
        }

#line 3343
        Parts_0 _S818 = parts_1;

#line 3390
        if(any((parts_1.specular_0) != _S810))
        {
            float device* _S819 = kernelContext_60->lighting_0+(lo_1 + 6U);

#line 3392
            *_S819 = *_S819 + _S818.specular_0.x;
            float device* _S820 = kernelContext_60->lighting_0+(lo_1 + 7U);

#line 3393
            *_S820 = *_S820 + _S818.specular_0.y;
            float device* _S821 = kernelContext_60->lighting_0+(lo_1 + 8U);

#line 3394
            *_S821 = *_S821 + _S818.specular_0.z;

#line 3390
        }

#line 3343
        Parts_0 _S822 = parts_1;

#line 3396
        if(any((parts_1.transmission_0) != _S810))
        {
            float device* _S823 = kernelContext_60->lighting_0+(lo_1 + 9U);

#line 3398
            *_S823 = *_S823 + _S822.transmission_0.x;
            float device* _S824 = kernelContext_60->lighting_0+(lo_1 + 10U);

#line 3399
            *_S824 = *_S824 + _S822.transmission_0.y;
            float device* _S825 = kernelContext_60->lighting_0+(lo_1 + 11U);

#line 3400
            *_S825 = *_S825 + _S822.transmission_0.z;

#line 3396
        }

#line 3343
        Parts_0 _S826 = parts_1;

#line 3402
        if(any((parts_1.emission_0) != _S810))
        {
            float device* _S827 = kernelContext_60->lighting_0+(lo_1 + 12U);

#line 3404
            *_S827 = *_S827 + _S826.emission_0.x;
            float device* _S828 = kernelContext_60->lighting_0+(lo_1 + 13U);

#line 3405
            *_S828 = *_S828 + _S826.emission_0.y;
            float device* _S829 = kernelContext_60->lighting_0+(lo_1 + 14U);

#line 3406
            *_S829 = *_S829 + _S826.emission_0.z;

#line 3402
        }

#line 3408
        if(visLit_1 != 0.0f)
        {

#line 3409
            float device* _S830 = kernelContext_60->lighting_0+(lo_1 + 15U);

#line 3409
            *_S830 = *_S830 + visLit_1;

#line 3408
        }

        if(visTotal_1 != 0.0f)
        {

#line 3411
            float device* _S831 = kernelContext_60->lighting_0+(lo_1 + 16U);

#line 3411
            *_S831 = *_S831 + visTotal_1;

#line 3410
        }

#line 3375
    }

#line 3413
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_13, KernelContext_0 thread* kernelContext_61)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 3418
    finishPathInto_0(st_4, pixel_13, &accRad_1, kernelContext_61);

    uint o_15 = 3U * pixel_13;
    float device* _S832 = kernelContext_61->accum_0+o_15;

#line 3421
    *_S832 = *_S832 + accRad_1.x;
    float device* _S833 = kernelContext_61->accum_0+(o_15 + 1U);

#line 3422
    *_S833 = *_S833 + accRad_1.y;
    float device* _S834 = kernelContext_61->accum_0+(o_15 + 2U);

#line 3423
    *_S834 = *_S834 + accRad_1.z;
    return;
}


#line 8 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* queueOut_1 [[buffer(23)]], uint device* shadowQueue_1 [[buffer(26)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 8
    thread KernelContext_0 kernelContext_62;

#line 8
    (&kernelContext_62)->params_0 = params_1;

#line 8
    (&kernelContext_62)->counts_0 = counts_1;

#line 8
    (&kernelContext_62)->queueIn_0 = queueIn_1;

#line 8
    (&kernelContext_62)->state_0 = state_2;

#line 8
    (&kernelContext_62)->hits_0 = hits_1;

#line 8
    (&kernelContext_62)->restir_0 = restir_2;

#line 8
    (&kernelContext_62)->lighting_0 = lighting_1;

#line 8
    (&kernelContext_62)->envPixels_0 = envPixels_1;

#line 8
    (&kernelContext_62)->instances_0 = instances_1;

#line 8
    (&kernelContext_62)->indices_0 = indices_1;

#line 8
    (&kernelContext_62)->positions_0 = positions_1;

#line 8
    (&kernelContext_62)->materials_0 = materials_1;

#line 8
    (&kernelContext_62)->uvs_0 = uvs_1;

#line 8
    (&kernelContext_62)->texInfo_0 = texInfo_1;

#line 8
    (&kernelContext_62)->texHeap_0 = texHeap_1;

#line 8
    (&kernelContext_62)->scene_0 = scene_1;

#line 8
    (&kernelContext_62)->lights_0 = lights_1;

#line 8
    (&kernelContext_62)->vnormals_0 = vnormals_1;

#line 8
    (&kernelContext_62)->emitters_0 = emitters_1;

#line 8
    (&kernelContext_62)->emitCdf_0 = emitCdf_1;

#line 8
    (&kernelContext_62)->envMarginal_0 = envMarginal_1;

#line 8
    (&kernelContext_62)->envCond_0 = envCond_1;

#line 8
    (&kernelContext_62)->queueOut_0 = queueOut_1;

#line 8
    (&kernelContext_62)->shadowQueue_0 = shadowQueue_1;

#line 8
    (&kernelContext_62)->pixelStats_0 = pixelStats_1;

#line 8
    (&kernelContext_62)->accum_0 = accum_1;

    uint d_9 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_9)))
    {

#line 13
        return;
    }

#line 13
    uint _S835 = queuedPath_0(i_8, d_9, &kernelContext_62);

#line 13
    PathState_0 _S836 = loadPath_0(_S835, d_9, &kernelContext_62);

    thread PathState_0 st_5 = _S836;
    uint ho_0 = 5U * _S835;
    uint device* _S837 = (&kernelContext_62)->hits_0+ho_0;

#line 17
    uint inst_6 = *_S837;
    thread Hit_0 h_13;
    bool _S838 = (*_S837) != 4294967295U;

#line 19
    (&h_13)->hit_0 = _S838;

#line 19
    uint _S839;
    if(_S838)
    {

#line 20
        _S839 = inst_6;

#line 20
    }
    else
    {

#line 20
        _S839 = 0U;

#line 20
    }

#line 20
    (&h_13)->inst_4 = _S839;
    (&h_13)->prim_2 = *((&kernelContext_62)->hits_0+(ho_0 + 1U));
    (&h_13)->t_5 = (as_type<float>((*((&kernelContext_62)->hits_0+(ho_0 + 2U)))));
    (&h_13)->bary_2 = float2((as_type<float>((*((&kernelContext_62)->hits_0+(ho_0 + 3U))))), (as_type<float>((*((&kernelContext_62)->hits_0+(ho_0 + 4U))))));
    (&h_13)->hasBary_0 = true;


    uint _S840 = (&kernelContext_62)->params_0[int(6)];

#line 27
    thread Hit_0 _S841 = h_13;

#line 26
    thread ShadowRay_0 shadow_0;

#line 26
    bool _S842 = shadePathCore_0(&st_5, &_S841, d_9, _S835, _S840, &shadow_0, &kernelContext_62);

#line 26
    bool cont_0;
    if(_S842)
    {

#line 27
        cont_0 = (d_9 + 1U) < ((&kernelContext_62)->params_0)[int(7)];

#line 27
    }
    else
    {

#line 27
        cont_0 = false;

#line 27
    }
    if(cont_0)
    {

#line 28
        thread PathState_0 _S843 = st_5;

#line 28
        storePath_0(&_S843, _S835, &kernelContext_62);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_62)->counts_0+(d_9 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_62)->queueOut_0+slot_3) = _S835;
        if(deferredShadowCompiled_0)
        {

#line 34
            cont_0 = (&shadow_0)->valid_1;

#line 34
        }
        else
        {

#line 34
            cont_0 = false;

#line 34
        }

#line 34
        if(cont_0)
        {

            uint sSlot_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_62)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_4 = 12U * sSlot_0;
            *((&kernelContext_62)->shadowQueue_0+so_4) = (as_type<uint>(((&shadow_0)->org_1.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 1U)) = (as_type<uint>(((&shadow_0)->org_1.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 2U)) = (as_type<uint>(((&shadow_0)->org_1.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_1)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 4U)) = (as_type<uint>(((&shadow_0)->dir_1.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 5U)) = (as_type<uint>(((&shadow_0)->dir_1.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 6U)) = (as_type<uint>(((&shadow_0)->dir_1.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 7U)) = _S835 << 1U;
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_0.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_0.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_0.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 11U)) = 0U;

#line 34
        }

#line 28
    }
    else
    {

#line 53
        if(deferredShadowCompiled_0)
        {

#line 53
            cont_0 = (&shadow_0)->valid_1;

#line 53
        }
        else
        {

#line 53
            cont_0 = false;

#line 53
        }

#line 53
        if(cont_0)
        {

#line 53
            put3_0(13U, _S835, (&(&st_5)->parts_0)->total_0, &kernelContext_62);

#line 59
            uint sSlot_1 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_62)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_5 = 12U * sSlot_1;
            *((&kernelContext_62)->shadowQueue_0+so_5) = (as_type<uint>(((&shadow_0)->org_1.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 1U)) = (as_type<uint>(((&shadow_0)->org_1.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 2U)) = (as_type<uint>(((&shadow_0)->org_1.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_1)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 4U)) = (as_type<uint>(((&shadow_0)->dir_1.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 5U)) = (as_type<uint>(((&shadow_0)->dir_1.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 6U)) = (as_type<uint>(((&shadow_0)->dir_1.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 7U)) = (_S835 << 1U) | 1U;
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_0.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_0.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_0.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 11U)) = 0U;

#line 53
        }
        else
        {

#line 53
            thread PathState_0 _S844 = st_5;

#line 53
            finishPath_0(&_S844, _S835, &kernelContext_62);

#line 53
        }

#line 28
    }

#line 78
    return;
}

