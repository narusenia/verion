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
            

#line 74 "shaders/include/pt_core.slang"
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


#line 1096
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

#line 1105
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


#line 1061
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


#line 1116
PathState_0 generatePathFor_0(uint px_0, uint py_0, uint sample_0, KernelContext_0 thread* kernelContext_2)
{
    uint w_1 = kernelContext_2->params_0[int(0)];
    uint h_0 = kernelContext_2->params_0[int(1)];
    uint pixel_0 = py_0 * w_1 + px_0;

#line 1120
    uint fullW_0;
    if(kernelContext_2->params_0[int(108)] > 0U)
    {

#line 1121
        fullW_0 = kernelContext_2->params_0[int(108)];

#line 1121
    }
    else
    {

#line 1121
        fullW_0 = w_1;

#line 1121
    }

#line 1121
    uint fullH_0;
    if(kernelContext_2->params_0[int(109)] > 0U)
    {

#line 1122
        fullH_0 = kernelContext_2->params_0[int(109)];

#line 1122
    }
    else
    {

#line 1122
        fullH_0 = h_0;

#line 1122
    }
    float fpx_0 = float(px_0 + kernelContext_2->params_0[int(106)]);
    float fpy_0 = float(py_0 + kernelContext_2->params_0[int(107)]);
    thread Rng_0 rng_1;
    (&rng_1)->state_1 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1128
    float _S7 = pf_0(2U, kernelContext_2);

#line 1128
    float _S8 = pf_0(105U, kernelContext_2);

#line 1128
    float pixelAspect_0;

    if(_S8 > 0.0f)
    {

#line 1130
        float _S9 = pf_0(105U, kernelContext_2);

#line 1130
        pixelAspect_0 = _S9;

#line 1130
    }
    else
    {

#line 1130
        pixelAspect_0 = 1.0f;

#line 1130
    }
    float _S10 = float(fullW_0);

#line 1131
    float _S11 = float(fullH_0);

#line 1131
    float aspect_0 = _S10 / _S11 * pixelAspect_0;
    float _S12 = 2.0f * (fpx_0 + qPix_0.x) / _S10 - 1.0f;

#line 1132
    float _S13 = pf_0(39U, kernelContext_2);

#line 1132
    float u_0 = (_S12 + _S13) * aspect_0 * _S7;
    float _S14 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S11;

#line 1133
    float _S15 = pf_0(40U, kernelContext_2);

#line 1133
    float v_1 = (_S14 + _S15) * _S7;
    bool isOrtho_0 = (kernelContext_2->params_0[int(100)] & 1U) != 0U;

#line 1134
    float3 lens_0;
    if(isOrtho_0)
    {

#line 1135
        lens_0 = float3(u_0, v_1, 0.0f);

#line 1135
    }
    else
    {

#line 1135
        lens_0 = float3(0.0f) ;

#line 1135
    }

#line 1135
    float _S16 = pf_0(3U, kernelContext_2);

#line 1135
    float3 dc_0;


    if(_S16 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S17 = kernelContext_2->params_0[int(103)];

#line 1141
        float _S18 = pf_0(104U, kernelContext_2);

#line 1141
        float2 lp_0 = sampleAperture_0(qLens_0, _S16, _S17, _S18);
        if(isOrtho_0)
        {

#line 1142
            float _S19 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S20 = normalize(float3(u_0, v_1, - _S19) - lens_1);

#line 1146
            lens_0 = lens_1;

#line 1146
            dc_0 = _S20;

#line 1142
        }
        else
        {

#line 1150
            float3 _S21 = float3(u_0, v_1, -1.0f);

#line 1150
            float _S22 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S23 = normalize(_S21 * float3(_S22)  - lens_2);

#line 1152
            lens_0 = lens_2;

#line 1152
            dc_0 = _S23;

#line 1142
        }

#line 1138
    }
    else
    {

#line 1157
        if(isOrtho_0)
        {

#line 1157
            dc_0 = float3(0.0f, 0.0f, -1.0f);

#line 1157
        }
        else
        {

#line 1157
            dc_0 = normalize(float3(u_0, v_1, -1.0f));

#line 1157
        }

#line 1138
    }

#line 1159
    thread PathState_0 s_1;

#line 1159
    float _S24 = pf_0(98U, kernelContext_2);

    if(_S24 > 0.0f)
    {
        float _S25 = Rng_next_0(&rng_1);

#line 1163
        float st_0 = _S25 * _S24;

#line 1163
        float _S26 = pf_0(9U, kernelContext_2);

#line 1163
        float _S27 = pf_0(13U, kernelContext_2);

#line 1163
        float _S28 = pf_0(17U, kernelContext_2);

#line 1170
        float3 _S29 = float3(_S26, _S27, _S28);

#line 1170
        float _S30 = pf_0(87U, kernelContext_2);

#line 1170
        float _S31 = pf_0(91U, kernelContext_2);

#line 1170
        float _S32 = pf_0(95U, kernelContext_2);

        float3 _S33 = float3(st_0) ;

#line 1169
        float3 cy_0 = mix(_S29, float3(_S30, _S31, _S32), _S33);

#line 1169
        float _S34 = pf_0(10U, kernelContext_2);

#line 1169
        float _S35 = pf_0(14U, kernelContext_2);

#line 1169
        float _S36 = pf_0(18U, kernelContext_2);

#line 1175
        float3 _S37 = float3(_S34, _S35, _S36);

#line 1175
        float _S38 = pf_0(88U, kernelContext_2);

#line 1175
        float _S39 = pf_0(92U, kernelContext_2);

#line 1175
        float _S40 = pf_0(96U, kernelContext_2);

#line 1174
        float3 cz_0 = mix(_S37, float3(_S38, _S39, _S40), _S33);

#line 1174
        float _S41 = pf_0(11U, kernelContext_2);

#line 1174
        float _S42 = pf_0(15U, kernelContext_2);

#line 1174
        float _S43 = pf_0(19U, kernelContext_2);

#line 1180
        float3 _S44 = float3(_S41, _S42, _S43);

#line 1180
        float _S45 = pf_0(89U, kernelContext_2);

#line 1180
        float _S46 = pf_0(93U, kernelContext_2);

#line 1180
        float _S47 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S44, float3(_S45, _S46, _S47), _S33);
        (&s_1)->dir_0 = normalize(cx_0 * float3(dc_0.x)  + cy_1 * float3(dc_0.y)  + cz_1 * float3(dc_0.z) );

#line 1161
    }
    else
    {

#line 1161
        uint r_1 = 0U;

#line 1192
        for(;;)
        {

#line 1192
            if(r_1 < 3U)
            {
            }
            else
            {

#line 1192
                break;
            }
            uint _S48 = 4U * r_1;

#line 1194
            uint _S49 = 8U + _S48;

#line 1194
            uint _S50 = 9U + _S48;

#line 1194
            uint _S51 = 10U + _S48;

#line 1194
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S48])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S49]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S50]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S51]))) * dc_0.z;

#line 1192
            r_1 = r_1 + 1U;

#line 1192
        }

#line 1197
        (&s_1)->dir_0 = normalize((&s_1)->dir_0);

#line 1161
    }

#line 1199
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

#line 1215
    (&(&s_1)->parts_0)->total_0 = _S52;

#line 1215
    (&(&s_1)->parts_0)->directDiffuse_0 = _S52;

#line 1215
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S52;

#line 1215
    (&(&s_1)->parts_0)->specular_0 = _S52;

#line 1215
    (&(&s_1)->parts_0)->transmission_0 = _S52;

#line 1215
    (&(&s_1)->parts_0)->emission_0 = _S52;
    return s_1;
}


#line 3359
PathState_0 generatePath_0(uint px_1, uint py_1, KernelContext_0 thread* kernelContext_3)
{

#line 3359
    PathState_0 _S53 = generatePathFor_0(px_1, py_1, kernelContext_3->params_0[int(6)], kernelContext_3);

#line 3359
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

#line 1496
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1496
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1884
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_8)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_8->params_0[int(6)] & 1U);
    float _S81 = (as_type<float>((0U)));

#line 1887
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
    uint mi_0 = kernelContext_20->instances_0[_S114 + 2U] * 48U;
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


#line 1497 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1497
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


#line 840
float3 unpackOct16_0(uint packed_3)
{
    float x_2 = float(int(packed_3 & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float y_1 = float(int((packed_3 >> 16U) & 65535U) - int(32767)) * 3.0518509447574615e-05f;
    float _S141 = 1.0f - abs(x_2) - abs(y_1);

#line 844
    thread float3 n_2 = float3(x_2, y_1, _S141);
    if(_S141 < 0.0f)
    {

#line 845
        float _S142;

        if((n_2.x) >= 0.0f)
        {

#line 847
            _S142 = 1.0f;

#line 847
        }
        else
        {

#line 847
            _S142 = -1.0f;

#line 847
        }

#line 847
        float _S143;

#line 847
        if((n_2.y) >= 0.0f)
        {

#line 847
            _S143 = 1.0f;

#line 847
        }
        else
        {

#line 847
            _S143 = -1.0f;

#line 847
        }
        n_2.xy = (float2(1.0f)  - abs(n_2.yx)) * float2(_S142, _S143);

#line 845
    }

#line 850
    return normalize(n_2);
}


#line 873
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

#line 886
        return 0.0f;
    }

#line 886
    float3 _S144 = float3(0.5f) ;


    float r_3 = length(_S144 * (bmax_0 - bmin_0)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S144 * (bmin_0 + bmax_0) - p_7;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S145 = max(dist2_0, r_3 * r_3);



    bool _S146 = dist_0 > r_3;

#line 899
    float cosU_0;

#line 899
    float sinU_0;

#line 899
    if(_S146)
    {
        float _S147 = min(r_3 * invDist_0, 1.0f);

#line 901
        cosU_0 = sqrt(max(0.0f, 1.0f - _S147 * _S147));

#line 901
        sinU_0 = _S147;

#line 899
    }
    else
    {

#line 899
        cosU_0 = 0.0f;

#line 899
        sinU_0 = 1.0f;

#line 899
    }

#line 899
    bool _S148;

#line 906
    if(!isTransmissive_0)
    {

#line 906
        _S148 = _S146;

#line 906
    }
    else
    {

#line 906
        _S148 = false;

#line 906
    }

#line 906
    float cosIPrime_0;

#line 906
    if(_S148)
    {
        float cosI_0 = clamp(dot(n_3, ddir_0), -1.0f, 1.0f);
        if(cosI_0 < cosU_0)
        {

#line 909
            cosIPrime_0 = max(cosI_0 * cosU_0 + sqrt(max(0.0f, 1.0f - cosI_0 * cosI_0)) * sinU_0, 0.0f);

#line 909
        }
        else
        {

#line 909
            cosIPrime_0 = 1.0f;

#line 909
        }

#line 906
    }
    else
    {

#line 906
        cosIPrime_0 = 1.0f;

#line 906
    }

#line 915
    if(cosIPrime_0 <= 0.0f)
    {

#line 916
        return 0.0f;
    }

    if((flags_1 & 1U) == 0U)
    {

#line 919
        _S148 = _S146;

#line 919
    }
    else
    {

#line 919
        _S148 = false;

#line 919
    }

#line 919
    float emitFactor_0;

#line 919
    if(_S148)
    {

        if((flags_1 & 2U) != 0U)
        {

#line 922
            emitFactor_0 = clamp(abs(dot(axis_0, ddir_0)), 0.0f, 1.0f);

#line 922
        }
        else
        {

#line 922
            emitFactor_0 = clamp(- dot(axis_0, ddir_0), -1.0f, 1.0f);

#line 922
        }

#line 922
        float cosT1_0;

#line 922
        float sinT1_0;



        if(emitFactor_0 < cosU_0)
        {

            float cosT1_1 = clamp(emitFactor_0 * cosU_0 + sqrt(max(0.0f, 1.0f - emitFactor_0 * emitFactor_0)) * sinU_0, -1.0f, 1.0f);
            float _S149 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 930
            cosT1_0 = cosT1_1;

#line 930
            sinT1_0 = _S149;

#line 926
        }
        else
        {

#line 926
            cosT1_0 = 1.0f;

#line 926
            sinT1_0 = 0.0f;

#line 926
        }

#line 926
        float cosTPrime_0;

#line 933
        if(cosT1_0 < cosThetaO_0)
        {

#line 933
            cosTPrime_0 = clamp(cosT1_0 * cosThetaO_0 + sinT1_0 * sinThetaO_0, -1.0f, 1.0f);

#line 933
        }
        else
        {

#line 933
            cosTPrime_0 = 1.0f;

#line 933
        }

        if(cosTPrime_0 <= cosThetaE_0)
        {

#line 936
            return 0.0f;
        }

#line 936
        emitFactor_0 = max(cosTPrime_0, 9.9999997473787516e-05f);

#line 919
    }
    else
    {

#line 919
        emitFactor_0 = 1.0f;

#line 919
    }

#line 939
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S145;
}


#line 983
float lightTreePdf_0(uint triIdx_0, float3 p_8, float3 n_4, bool isTransmissive_1, KernelContext_0 thread* kernelContext_26)
{
    uint emitterCount_0 = kernelContext_26->params_0[int(23)];
    uint treeNodes_0 = kernelContext_26->params_0[int(111)];

#line 986
    bool _S150;
    if(treeNodes_0 == 0U)
    {

#line 987
        _S150 = true;

#line 987
    }
    else
    {

#line 987
        _S150 = triIdx_0 >= emitterCount_0;

#line 987
    }

#line 987
    if(_S150)
    {

#line 988
        return 0.0f;
    }

#line 989
    uint treeBase_1 = 2U * emitterCount_0;

    uint _S151 = (as_type<uint>((kernelContext_26->emitCdf_0[treeBase_1 + treeNodes_0 * 16U + triIdx_0])));

#line 991
    uint node_0 = 0U;

#line 991
    uint step_0 = 0U;

#line 991
    float pdf_0 = 1.0f;

#line 991
    uint trail_0 = _S151;


    for(;;)
    {

#line 994
        if(step_0 < 34U)
        {
        }
        else
        {

#line 994
            break;
        }
        uint o_4 = treeBase_1 + node_0 * 16U;
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_26->emitCdf_0[o_4 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 999
            return pdf_0;
        }

#line 1000
        uint left_0 = (as_type<uint>((kernelContext_26->emitCdf_0[o_4 + 12U])));

#line 1000
        float _S152 = lightTreeImportance_0(treeBase_1, left_0, p_8, n_4, isTransmissive_1, kernelContext_26);

#line 1000
        float _S153 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_8, n_4, isTransmissive_1, kernelContext_26);



        float sum_0 = _S152 + _S153;
        if(sum_0 <= 0.0f)
        {

#line 1006
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_1 = pdf_0 * (_S153 / sum_0);

#line 1011
            node_0 = rightOrLeaf_0;

#line 1011
            pdf_0 = pdf_1;

#line 1009
        }
        else
        {

#line 1016
            float pdf_2 = pdf_0 * (_S152 / sum_0);

#line 1016
            node_0 = left_0;

#line 1016
            pdf_0 = pdf_2;

#line 1009
        }

#line 994
        step_0 = step_0 + 1U;

#line 994
        trail_0 = trail_1;

#line 994
    }

#line 1020
    return 0.0f;
}


#line 1038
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


#line 1273
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_32)
{
    uint inst_2 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_32->instances_0[inst_2 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_32->instances_0[inst_2];
    uint _S206 = inst_2 + 4U;

#line 1278
    float3 _S207 = vertexPos_0(kernelContext_32->indices_0[tri_1] + vo_1, kernelContext_32);

#line 1278
    float3 _S208 = transformPoint_0(_S206, _S207, kernelContext_32);

#line 1278
    float3 _S209 = vertexPos_0(kernelContext_32->indices_0[tri_1 + 1U] + vo_1, kernelContext_32);

#line 1278
    float3 _S210 = transformPoint_0(_S206, _S209, kernelContext_32);

#line 1278
    float3 _S211 = vertexPos_0(kernelContext_32->indices_0[tri_1 + 2U] + vo_1, kernelContext_32);

#line 1278
    float3 _S212 = transformPoint_0(_S206, _S211, kernelContext_32);


    float3 c_6 = cross(_S210 - _S208, _S212 - _S208);
    float l2_0 = dot(c_6, c_6);

#line 1282
    float3 _S213;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1283
        _S213 = c_6 * float3(rsqrt(l2_0)) ;

#line 1283
    }
    else
    {

#line 1283
        _S213 = float3(0.0f, 1.0f, 0.0f);

#line 1283
    }

#line 1283
    return _S213;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_0, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_33)
{

#line 1301
    *tHit_0 = 0.0f;
    *nExit_0 = float3(0.0f, 1.0f, 0.0f);
    *exitPrim_0 = 0U;
    *exitBary_0 = float2(0.0f) ;

#line 1304
    uint hop_0 = 0U;

#line 1304
    float walked_0 = 0.0f;
    for(;;)
    {

#line 1305
        if(hop_0 < 4U)
        {
        }
        else
        {

#line 1305
            break;
        }
        float rem_0 = tMax_0 - walked_0;
        if(rem_0 <= 9.9999997473787516e-06f)
        {

#line 1309
            return false;
        }

#line 1310
        thread RayDesc_0 r_6;
        (&r_6)->Origin_0 = ro_0 + rd_0 * float3(walked_0) ;
        (&r_6)->Direction_0 = rd_0;
        (&r_6)->TMin_0 = 0.0f;
        (&r_6)->TMax_0 = rem_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (r_6.Origin_0), (r_6.Direction_0), (r_6.TMin_0), (r_6.TMax_0) }, (kernelContext_33->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1317
            bool _S214 = ((&q_3)->next());

#line 1317
            if(_S214)
            {
            }
            else
            {

#line 1317
                break;
            }

#line 1317
        }
        uint _S215 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 1318
        if(_S215 != 1U)
        {

#line 1319
            return false;
        }

#line 1320
        float dt_0 = ((&q_3)->get_committed_distance());
        uint _S216 = ((&q_3)->get_committed_instance_id());

#line 1321
        if(_S216 == targetInst_0)
        {
            uint prim_1 = ((&q_3)->get_committed_primitive_id());

#line 1323
            float3 _S217 = triOutwardNormal_0(targetInst_0, prim_1, kernelContext_33);

            if((dot(rd_0, _S217)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S217;
                *exitPrim_0 = prim_1;
                float2 _S218 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 1330
                *exitBary_0 = _S218;
                return true;
            }

#line 1321
        }

#line 1334
        float walked_1 = walked_0 + (dt_0 + 0.00019999999494757503f);

#line 1305
        hop_0 = hop_0 + 1U;

#line 1305
        walked_0 = walked_1;

#line 1305
    }

#line 1336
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


#line 1341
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

#line 1351
    float3 _S224 = vertexNormal_0(i0_1, kernelContext_35);
    float3 _S225 = float3(b0_0)  * _S224;

#line 1352
    float3 _S226 = vertexNormal_0(i1_0, kernelContext_35);

#line 1352
    float3 _S227 = _S225 + float3(b1_1)  * _S226;

#line 1352
    float3 _S228 = vertexNormal_0(i2_0, kernelContext_35);

#line 1352
    float3 nsObj_0 = _S227 + float3(b2_1)  * _S228;

#line 1352
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1354
        float3 _S229 = transformNormal_0(inst_3 + 4U, nsObj_0, kernelContext_35);

        float3 ns_1 = normalize(_S229);
        if((dot(ns_1, ngOut_0)) < 0.0f)
        {

#line 1357
            ns_0 = - ns_1;

#line 1357
        }
        else
        {

#line 1357
            ns_0 = ns_1;

#line 1357
        }

#line 1354
    }
    else
    {

#line 1354
        ns_0 = ngOut_0;

#line 1354
    }

#line 1360
    uint mi_1 = kernelContext_35->instances_0[inst_3 + 2U] * 48U;
    uint texNm_0 = uint(kernelContext_35->materials_0[mi_1 + 13U]);

#line 1361
    bool _S230;
    if(texNm_0 > 0U)
    {

#line 1362
        _S230 = bumpWeight_0 > 0.0099999997764825821f;

#line 1362
    }
    else
    {

#line 1362
        _S230 = false;

#line 1362
    }

#line 1362
    if(_S230)
    {
        uint _S231 = inst_3 + 4U;

#line 1364
        float3 _S232 = vertexPos_0(i0_1, kernelContext_35);

#line 1364
        float3 _S233 = transformPoint_0(_S231, _S232, kernelContext_35);

#line 1364
        float3 _S234 = vertexPos_0(i1_0, kernelContext_35);

#line 1364
        float3 _S235 = transformPoint_0(_S231, _S234, kernelContext_35);

#line 1364
        float3 _S236 = vertexPos_0(i2_0, kernelContext_35);

#line 1364
        float3 _S237 = transformPoint_0(_S231, _S236, kernelContext_35);


        float3 e1_0 = _S235 - _S233;
        float3 e2_0 = _S237 - _S233;
        uint _S238 = 8U * i0_1;

#line 1369
        float2 uv0_1 = float2(kernelContext_35->uvs_0[_S238], kernelContext_35->uvs_0[_S238 + 1U]);
        uint _S239 = 8U * i1_0;
        uint _S240 = 8U * i2_0;
        float2 _S241 = float2(kernelContext_35->uvs_0[_S239], kernelContext_35->uvs_0[_S239 + 1U]) - uv0_1;

#line 1372
        float2 _S242 = float2(kernelContext_35->uvs_0[_S240], kernelContext_35->uvs_0[_S240 + 1U]) - uv0_1;

#line 1372
        float2 uv_2 = uv0_1 + float2(b1_1)  * _S241 + float2(b2_1)  * _S242;


        float _S243 = _S241.x;

#line 1375
        float _S244 = _S242.y;

#line 1375
        float _S245 = _S242.x;

#line 1375
        float _S246 = _S241.y;

#line 1375
        float det_0 = _S243 * _S244 - _S245 * _S246;

#line 1375
        float3 _S247 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S244)  - e2_0 * float3(_S246) ) / _S247;
        float3 dPdv_0 = (e2_0 * float3(_S243)  - e1_0 * float3(_S245) ) / _S247;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1379
            _S230 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1379
        }
        else
        {

#line 1379
            _S230 = false;

#line 1379
        }

#line 1379
        if(_S230)
        {
            float3 tg_1 = normalize(tg_0);
            float3 bt_0 = cross(ns_0, tg_1);

#line 1382
            float3 bt_1;
            if((dot(bt_0, dPdv_0)) > 0.0f)
            {

#line 1383
                bt_1 = - bt_0;

#line 1383
            }
            else
            {

#line 1383
                bt_1 = bt_0;

#line 1383
            }

#line 1383
            float3 _S248 = sampleTexture_0(texNm_0 - 1U, uv_2, 0.0f, kernelContext_35);

            float3 nt_0 = _S248 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_35->materials_0[mi_1 + 14U] * bumpWeight_0;

#line 1386
            ns_0 = normalize(float3((nt_0.x * sc_0))  * tg_1 + float3((nt_0.y * sc_0))  * bt_1 + float3(nt_0.z)  * ns_0);

#line 1379
        }

#line 1362
    }

#line 1390
    if((dot(ns_0, ngOut_0)) < 0.05000000074505806f)
    {

#line 1390
        ns_0 = normalize(mix(ns_0, ngOut_0, float3(0.34999999403953552f) ));

#line 1390
    }

    return ns_0;
}



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_36)
{

#line 1410
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S249 = float3(1.0f) ;

#line 1413
    *rwThr_0 = _S249;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1414
    float3 _S250 = float3(1.0f) ;

    float3 sssAlpha_0 = _S250 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S251 = float3(9.9999997473787516e-05f) ;
    float3 _S252 = _S250 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S249 - sssAlpha_0), _S251)), float3(0.18000000715255737f) , _S249), _S251);


    float _S253 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S254 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S255 = - ngIn_0;

#line 1427
    thread float3 tIn_0;

#line 1427
    thread float3 bIn_0;
    basis_0(_S255, &tIn_0, &bIn_0);
    float _S256 = Rng_next_0(rng_2);

#line 1429
    float _S257 = Rng_next_0(rng_2);

#line 1429
    float3 dLoc_0 = cosineLocal_0(_S256, _S257);

#line 1429
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S255);

#line 1429
    uint step_1 = 0U;

#line 1429
    float3 pos_0 = _S254;


    for(;;)
    {

#line 1432
        if(step_1 < 48U)
        {
        }
        else
        {

#line 1432
            break;
        }
        float3 _S258 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S258.x + _S258.y + _S258.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1437
            return false;
        }

#line 1438
        float3 cpdf_0 = _S258 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S259 = cpdf_0.x;

#line 1440
        uint ch_0;

#line 1440
        if(uc_0 < _S259)
        {

#line 1440
            ch_0 = 0U;

#line 1440
        }
        else
        {

#line 1440
            if(uc_0 < (_S259 + cpdf_0.y))
            {

#line 1440
                ch_0 = 1U;

#line 1440
            }
            else
            {

#line 1440
                ch_0 = 2U;

#line 1440
            }

#line 1440
        }

        float _S260 = Rng_next_0(rng_2);

#line 1442
        float tStep_0 = - log(max(1.0f - _S260, 9.99999997475242708e-07f)) / _S252[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1447
        bool _S261 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_36);
        if(_S261)
        {
            float3 tr_0 = exp(- _S252 * float3(tHit_1) );
            float pdfExit_0 = dot(cpdf_0, tr_0);
            if(pdfExit_0 <= 9.99999993922529029e-09f)
            {

#line 1453
                return false;
            }

#line 1454
            *rwThr_0 = *rwThr_0 * (tr_0 / float3(pdfExit_0) );
            *pExit_0 = pos_0 + rd_1 * float3(tHit_1) ;
            *ngExitOut_0 = ngExit_0;

#line 1456
            float3 _S262 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S253, kernelContext_36);
            *nExitShade_0 = _S262;
            return true;
        }

#line 1458
        float3 _S263 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S263;
        float3 tr_1 = exp(- _S252 * _S263);
        float pdfScat_0 = dot(cpdf_0, _S252 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1465
            return false;
        }

#line 1466
        *rwThr_0 = *rwThr_0 * (_S252 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S264 = Rng_next_0(rng_2);

#line 1469
        float cosT_0 = 1.0f - 2.0f * _S264;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S265 = Rng_next_0(rng_2);

#line 1471
        float phi_3 = 6.2831854820251465f * _S265;
        float3 _S266 = float3(sinT_0 * cos(phi_3), sinT_0 * sin(phi_3), cosT_0);


        if(step_1 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S267 = Rng_next_0(rng_2);

#line 1478
            if(_S267 > pr_0)
            {

#line 1479
                return false;
            }

#line 1480
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1475
        }

#line 1432
        uint _S268 = step_1 + 1U;

#line 1432
        rd_1 = _S266;

#line 1432
        step_1 = _S268;

#line 1432
        pos_0 = pos_1;

#line 1432
    }

#line 1483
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


#line 1499
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1499
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1769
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


#line 1522
bool sampleDiskOffset_0(int spRadius_0, Rng_0 thread* rng_3, int thread* dx_0, int thread* dy_0)
{
    if(spRadius_0 <= int(0))
    {
        *dx_0 = int(0);
        *dy_0 = int(0);
        return false;
    }
    float _S274 = Rng_next_0(rng_3);

#line 1530
    float angle_0 = _S274 * 6.2831854820251465f;
    float _S275 = Rng_next_0(rng_3);

#line 1531
    float rad_1 = sqrt(_S275) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1533
    bool _S276;
    if((*dx_0) != int(0))
    {

#line 1534
        _S276 = true;

#line 1534
    }
    else
    {

#line 1534
        _S276 = (*dy_0) != int(0);

#line 1534
    }

#line 1534
    return _S276;
}


#line 1502
bool restirCompatible_0(uint ro_1, float3 p_11, float3 n_8, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_39)
{
    if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1505
        return false;
    }
    if((dot(float3(*(kernelContext_39->restir_0+(ro_1 + 11U)), *(kernelContext_39->restir_0+(ro_1 + 12U)), *(kernelContext_39->restir_0+(ro_1 + 13U))), n_8)) < 0.89999997615814209f)
    {

#line 1508
        return false;
    }

#line 1509
    if((abs(*(kernelContext_39->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1510
        return false;
    }

#line 1511
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_39->restir_0+(ro_1 + 15U));

#line 1513
        bool _S277;

        if((as_type<uint>((*(kernelContext_39->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1515
            _S277 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1515
        }
        else
        {

#line 1515
            _S277 = false;

#line 1515
        }

#line 1514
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


#line 1788
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_12, float3 n_9, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_43)
{
    uint w_5 = kernelContext_43->params_0[int(0)];
    uint _S302 = kernelContext_43->params_0[int(6)] & 1U;
    float _S303 = float(max(kernelContext_43->params_0[int(38)], 1U));



    float3 _S304 = float3(0.0f) ;

#line 1796
    bool hasHistory_0;



    if(kernelContext_43->params_0[int(6)] > 0U)
    {

#line 1800
        hasHistory_0 = true;

#line 1800
    }
    else
    {

#line 1800
        hasHistory_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1800
    }

#line 1800
    uint k_2;

#line 1800
    float pSel_0;

#line 1800
    float mTotal_0;

#line 1800
    float wsum_0;

#line 1800
    float3 cSel_0;

#line 1800
    float3 xSel_0;

#line 1800
    float3 nSel_0;

#line 1800
    float3 lSel_0;
    if(hasHistory_0)
    {

#line 1801
        bool crossFrame_0;

        if(kernelContext_43->params_0[int(6)] == 0U)
        {

#line 1803
            crossFrame_0 = kernelContext_43->params_0[int(99)] != 0U;

#line 1803
        }
        else
        {

#line 1803
            crossFrame_0 = false;

#line 1803
        }
        uint _S305 = pixel_7 % w_5;

#line 1804
        int nx_2 = int(_S305);
        uint _S306 = pixel_7 / w_5;

#line 1805
        int ny_0 = int(_S306);

#line 1805
        uint _S307;

        if(crossFrame_0)
        {

#line 1807
            _S307 = 0U;

#line 1807
        }
        else
        {

#line 1807
            _S307 = kernelContext_43->params_0[int(85)];

#line 1807
        }
        int _S308 = int(kernelContext_43->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_1 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_43->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_43->params_0[int(43)] * 1759714724U)));

#line 1811
        pSel_0 = 0.0f;

#line 1811
        cSel_0 = _S304;

#line 1811
        xSel_0 = _S304;

#line 1811
        nSel_0 = _S304;

#line 1811
        lSel_0 = _S304;

#line 1811
        k_2 = 0U;

#line 1811
        mTotal_0 = 0.0f;

#line 1811
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1812
            if(k_2 < (1U + _S307))
            {
            }
            else
            {

#line 1812
                break;
            }

#line 1812
            bool _S309;

#line 1812
            bool _S310;

#line 1812
            int ny_1;

#line 1812
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1818
                thread int dy_1;
                bool _S311 = sampleDiskOffset_0(_S308, &nrng_0, &dx_1, &dy_1);

#line 1819
                if(!_S311)
                {

#line 1820
                    k_2 = k_2 + 1U;

#line 1812
                    continue;
                }

#line 1821
                int nx_4 = nx_2 + dx_1;
                int ny_2 = ny_0 + dy_1;
                if(nx_4 < int(0))
                {

#line 1823
                    hasHistory_0 = true;

#line 1823
                }
                else
                {

#line 1823
                    hasHistory_0 = ny_2 < int(0);

#line 1823
                }

#line 1823
                if(hasHistory_0)
                {

#line 1823
                    _S309 = true;

#line 1823
                }
                else
                {

#line 1823
                    _S309 = nx_4 >= int(w_5);

#line 1823
                }

#line 1823
                if(_S309)
                {

#line 1823
                    _S310 = true;

#line 1823
                }
                else
                {

#line 1823
                    _S310 = ny_2 >= int(kernelContext_43->params_0[int(1)]);

#line 1823
                }

#line 1823
                if(_S310)
                {

#line 1824
                    k_2 = k_2 + 1U;

#line 1812
                    continue;
                }

#line 1812
                ny_1 = ny_2;

#line 1812
                nx_3 = nx_4;



            }
            else
            {

#line 1816
                ny_1 = ny_0;

#line 1816
                nx_3 = nx_2;

#line 1816
            }

#line 1826
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_3), _S302 ^ 1U);

#line 1826
            float _S312 = surf_0->alpha_5;
            if(crossFrame_0)
            {

#line 1827
                hasHistory_0 = k_2 == 0U;

#line 1827
            }
            else
            {

#line 1827
                hasHistory_0 = false;

#line 1827
            }

#line 1827
            bool _S313 = restirCompatible_0(ro_2, p_12, n_9, pHitT_2, _S312, objMat_2, hasHistory_0, kernelContext_43);

#line 1827
            if(!_S313)
            {

#line 1828
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1829
            float _S314 = min(*(kernelContext_43->restir_0+(ro_2 + 26U)), _S303);
            if(_S314 <= 0.0f)
            {

#line 1831
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1832
            float mTotal_1 = mTotal_0 + _S314;
            if((as_type<uint>((*(kernelContext_43->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1833
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1835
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

#line 1846
                _S309 = true;

#line 1846
            }
            else
            {

#line 1846
                _S309 = dR_0 < 0.0010000000474974513f;

#line 1846
            }

#line 1846
            if(_S309)
            {

#line 1846
                _S310 = true;

#line 1846
            }
            else
            {

#line 1846
                _S310 = dQ_0 < 0.0010000000474974513f;

#line 1846
            }

#line 1846
            bool _S315;

#line 1846
            if(_S310)
            {

#line 1846
                _S315 = true;

#line 1846
            }
            else
            {

#line 1846
                _S315 = cosR_0 < 0.05000000074505806f;

#line 1846
            }

#line 1846
            bool _S316;

#line 1846
            if(_S315)
            {

#line 1846
                _S316 = true;

#line 1846
            }
            else
            {

#line 1846
                _S316 = cosQ_0 < 0.05000000074505806f;

#line 1846
            }

#line 1846
            if(_S316)
            {

#line 1846
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1848
            float jac_0 = cosR_0 / cosQ_0 * (dQ_0 * dQ_0) / (dR_0 * dR_0);

#line 1848
            bool _S317;
            if(jac_0 > 5.0f)
            {

#line 1849
                _S317 = true;

#line 1849
            }
            else
            {

#line 1849
                _S317 = jac_0 < 0.20000000298023224f;

#line 1849
            }

#line 1849
            if(_S317)
            {

#line 1849
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1812
            float3 _S318 = evalReflective_0(surf_0, woL_2, float3(dot(wi_0, T_0), dot(wi_0, B_0), cosT_2), kernelContext_43);

#line 1851
            float3 c_8 = _S318 * l2_1;
            float phat_0 = lum_0(c_8);

#line 1852
            bool _S319;
            if(phat_0 <= 0.0f)
            {

#line 1853
                _S319 = true;

#line 1853
            }
            else
            {

#line 1853
                _S319 = !isfinite(phat_0);

#line 1853
            }

#line 1853
            bool _S320;

#line 1853
            if(_S319)
            {

#line 1853
                _S320 = true;

#line 1853
            }
            else
            {

#line 1853
                bool _S321 = occluded_0(p_12, wi_0, dR_0 * 0.99900001287460327f, kernelContext_43);

#line 1853
                _S320 = _S321;

#line 1853
            }

#line 1853
            if(_S320)
            {

#line 1853
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1855
            float wgt_0 = phat_0 * *(kernelContext_43->restir_0+(ro_2 + 25U)) * _S314 * jac_0;

#line 1855
            bool _S322;
            if(!isfinite(wgt_0))
            {

#line 1856
                _S322 = true;

#line 1856
            }
            else
            {

#line 1856
                _S322 = wgt_0 <= 0.0f;

#line 1856
            }

#line 1856
            if(_S322)
            {

#line 1856
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1812
                continue;
            }

#line 1858
            float wsum_1 = wsum_0 + wgt_0;
            float _S323 = Rng_next_0(rng_4);

#line 1859
            float pSel_1;

#line 1859
            float3 cSel_1;

#line 1859
            float3 xSel_1;

#line 1859
            float3 nSel_1;

#line 1859
            float3 lSel_1;

#line 1859
            if((_S323 * wsum_1) < wgt_0)
            {

#line 1859
                pSel_1 = phat_0;

#line 1859
                cSel_1 = c_8;

#line 1859
                xSel_1 = x2_0;

#line 1859
                nSel_1 = n2_2;

#line 1859
                lSel_1 = l2_1;

#line 1859
            }
            else
            {

#line 1859
                pSel_1 = pSel_0;

#line 1859
                cSel_1 = cSel_0;

#line 1859
                xSel_1 = xSel_0;

#line 1859
                nSel_1 = nSel_0;

#line 1859
                lSel_1 = lSel_0;

#line 1859
            }

#line 1859
            pSel_0 = pSel_1;

#line 1859
            cSel_0 = cSel_1;

#line 1859
            xSel_0 = xSel_1;

#line 1859
            nSel_0 = nSel_1;

#line 1859
            lSel_0 = lSel_1;

#line 1859
            mTotal_0 = mTotal_1;

#line 1859
            wsum_0 = wsum_1;

#line 1812
            k_2 = k_2 + 1U;

#line 1812
        }

#line 1801
    }
    else
    {

#line 1801
        pSel_0 = 0.0f;

#line 1801
        cSel_0 = _S304;

#line 1801
        xSel_0 = _S304;

#line 1801
        nSel_0 = _S304;

#line 1801
        lSel_0 = _S304;

#line 1801
        wsum_0 = 0.0f;

#line 1801
        mTotal_0 = 0.0f;

#line 1801
    }

#line 1869
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_43->restir_0+so_0) = wsum_0;
    *(kernelContext_43->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_43->restir_0+(so_0 + 2U)) = pSel_0;

#line 1872
    k_2 = 0U;
    for(;;)
    {

#line 1873
        if(k_2 < 3U)
        {
        }
        else
        {

#line 1873
            break;
        }
        *(kernelContext_43->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_43->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1873
        k_2 = k_2 + 1U;

#line 1873
    }

#line 1880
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


#line 826 "shaders/include/pt_core.slang"
uint packOct16_0(float3 n_10)
{
    float _S325 = n_10.z;
    float2 p_14 = n_10.xy * float2((1.0f / max(abs(n_10.x) + abs(n_10.y) + abs(_S325), 9.99999993922529029e-09f))) ;

#line 829
    float2 p_15;
    if(_S325 < 0.0f)
    {

#line 830
        float _S326;

        if((p_14.x) >= 0.0f)
        {

#line 832
            _S326 = 1.0f;

#line 832
        }
        else
        {

#line 832
            _S326 = -1.0f;

#line 832
        }

#line 832
        float _S327;

#line 832
        if((p_14.y) >= 0.0f)
        {

#line 832
            _S327 = 1.0f;

#line 832
        }
        else
        {

#line 832
            _S327 = -1.0f;

#line 832
        }

#line 832
        p_15 = (float2(1.0f)  - abs(p_14.yx)) * float2(_S326, _S327);

#line 830
    }
    else
    {

#line 830
        p_15 = p_14;

#line 830
    }

#line 837
    return (uint(int(round(clamp(p_15.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_15.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 942
bool lightTreeSample_0(uint treeBase_2, float3 p_16, float3 n_11, bool isTransmissive_2, float u_5, uint thread* taggedId_0, float thread* pdf_3, KernelContext_0 thread* kernelContext_44)
{

    *pdf_3 = 1.0f;
    *taggedId_0 = 0U;

#line 946
    uint node_1 = 0U;

#line 946
    float _S328 = u_5;

#line 946
    uint step_2 = 0U;
    for(;;)
    {

#line 947
        if(step_2 < 34U)
        {
        }
        else
        {

#line 947
            break;
        }
        uint o_5 = treeBase_2 + node_1 * 16U;
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 951
            float _S329 = lightTreeImportance_0(treeBase_2, node_1, p_16, n_11, isTransmissive_2, kernelContext_44);


            if(_S329 <= 0.0f)
            {

#line 955
                return false;
            }

#line 956
            *taggedId_0 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 12U])));
            return true;
        }
        uint left_1 = (as_type<uint>((kernelContext_44->emitCdf_0[o_5 + 12U])));

#line 959
        float _S330 = lightTreeImportance_0(treeBase_2, left_1, p_16, n_11, isTransmissive_2, kernelContext_44);

#line 959
        float _S331 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_16, n_11, isTransmissive_2, kernelContext_44);



        float sum_1 = _S330 + _S331;
        if(sum_1 <= 0.0f)
        {

#line 965
            return false;
        }

#line 966
        float pl_0 = _S330 / sum_1;
        if(_S328 < pl_0)
        {
            float _S332 = min(_S328 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * pl_0;

#line 970
            node_1 = left_1;

#line 970
            _S328 = _S332;

#line 967
        }
        else
        {

#line 975
            float _S333 = 1.0f - pl_0;

#line 975
            float _S334 = min((_S328 - pl_0) / max(_S333, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * _S333;

#line 976
            node_1 = rightOrLeaf_1;

#line 976
            _S328 = _S334;

#line 967
        }

#line 947
        step_2 = step_2 + 1U;

#line 947
    }

#line 980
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


#line 77
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

#line 700
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_5, uint cls_3, float3 c_9, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_47)
{
    if(depth_5 > 0U)
    {

#line 702
        float3 _S358 = clampIndirect_0(depth_5, c_9, kernelContext_47);


        this_3->total_0 = this_3->total_0 + _S358;
        if(lightingCompiled_0)
        {

#line 707
            Parts_file_0(this_3, depth_5, cls_3, _S358);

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
void addSlot_0(uint pixel_8, uint slot_0, float3 u_7, float3 s_10, float3 wi_2, float lit_0, float r_7, KernelContext_0 thread* kernelContext_48)
{

#line 379
    bool _S359;

    if(any(isnan(u_7)))
    {

#line 381
        _S359 = true;

#line 381
    }
    else
    {

#line 381
        _S359 = any(isinf(u_7));

#line 381
    }

#line 381
    if(_S359)
    {

#line 381
        _S359 = true;

#line 381
    }
    else
    {

#line 381
        _S359 = any(isnan(s_10));

#line 381
    }

#line 381
    if(_S359)
    {

#line 381
        _S359 = true;

#line 381
    }
    else
    {

#line 381
        _S359 = any(isinf(s_10));

#line 381
    }

#line 381
    if(_S359)
    {

#line 382
        return;
    }

#line 383
    uint o_6 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_7 = lum_0(u_7);
    float wd_0 = w_7 + lum_0(s_10);
    float device* _S360 = kernelContext_48->lighting_0+o_6;

#line 386
    *_S360 = *_S360 + u_7.x;
    float device* _S361 = kernelContext_48->lighting_0+(o_6 + 1U);

#line 387
    *_S361 = *_S361 + u_7.y;
    float device* _S362 = kernelContext_48->lighting_0+(o_6 + 2U);

#line 388
    *_S362 = *_S362 + u_7.z;
    float device* _S363 = kernelContext_48->lighting_0+(o_6 + 3U);

#line 389
    *_S363 = *_S363 + w_7;
    float device* _S364 = kernelContext_48->lighting_0+(o_6 + 4U);

#line 390
    *_S364 = *_S364 + w_7 * r_7;
    float device* _S365 = kernelContext_48->lighting_0+(o_6 + 5U);

#line 391
    *_S365 = *_S365 + s_10.x;
    float device* _S366 = kernelContext_48->lighting_0+(o_6 + 6U);

#line 392
    *_S366 = *_S366 + s_10.y;
    float device* _S367 = kernelContext_48->lighting_0+(o_6 + 7U);

#line 393
    *_S367 = *_S367 + s_10.z;
    float device* _S368 = kernelContext_48->lighting_0+(o_6 + 8U);

#line 394
    *_S368 = *_S368 + wd_0 * wi_2.x;
    float device* _S369 = kernelContext_48->lighting_0+(o_6 + 9U);

#line 395
    *_S369 = *_S369 + wd_0 * wi_2.y;
    float device* _S370 = kernelContext_48->lighting_0+(o_6 + 10U);

#line 396
    *_S370 = *_S370 + wd_0 * wi_2.z;
    float device* _S371 = kernelContext_48->lighting_0+(o_6 + 11U);

#line 397
    *_S371 = *_S371 + wd_0 * lit_0;
    return;
}


#line 1540
bool restirLight_0(uint e_0, uint recv_0, float3 x_8, float3 p_17, float3 n_13, float3 thread* wi_3, float thread* dist_1, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_49)
{
    uint o_7 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_49->emitters_0[o_7], kernelContext_49->emitters_0[o_7 + 1U], kernelContext_49->emitters_0[o_7 + 2U]);
    float3 b_2 = float3(kernelContext_49->emitters_0[o_7 + 3U], kernelContext_49->emitters_0[o_7 + 4U], kernelContext_49->emitters_0[o_7 + 5U]);
    float3 c_10 = float3(kernelContext_49->emitters_0[o_7 + 6U], kernelContext_49->emitters_0[o_7 + 7U], kernelContext_49->emitters_0[o_7 + 8U]);
    float3 toL_0 = x_8 - p_17;
    float d2_0 = dot(toL_0, toL_0);
    float _S372 = sqrt(d2_0);

#line 1548
    *dist_1 = _S372;
    float3 _S373 = toL_0 / float3(max(_S372, 9.99999997475242708e-07f)) ;

#line 1549
    *wi_3 = _S373;
    float cosl_0 = abs(dot(normalize(cross(b_2 - a_6, c_10 - a_6)), _S373));
    *cosi_1 = dot(n_13, _S373);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_49->emitters_0[o_7 + 15U]);
    *g_0 = float3(kernelContext_49->emitters_0[o_7 + 9U], kernelContext_49->emitters_0[o_7 + 10U], kernelContext_49->emitters_0[o_7 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_49->emitters_0[o_7 + 13U] * d2_0 / (max(kernelContext_49->emitters_0[o_7 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1556
    bool _S374;

    if((*cosi_1) > 0.0f)
    {

#line 1558
        _S374 = cosl_0 > 9.9999997473787516e-06f;

#line 1558
    }
    else
    {

#line 1558
        _S374 = false;

#line 1558
    }

#line 1558
    if(_S374)
    {

#line 1558
        _S374 = sp_0 > 0.0f;

#line 1558
    }
    else
    {

#line 1558
        _S374 = false;

#line 1558
    }

#line 1558
    if(_S374)
    {

#line 1558
        _S374 = d2_0 > 9.999999960041972e-13f;

#line 1558
    }
    else
    {

#line 1558
        _S374 = false;

#line 1558
    }

#line 1558
    if(_S374)
    {

#line 1558
        _S374 = ((as_type<uint>((kernelContext_49->emitters_0[o_7 + 14U]))) & recv_0) != 0U;

#line 1558
    }
    else
    {

#line 1558
        _S374 = false;

#line 1558
    }

#line 1558
    return _S374;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1562
    float _S375 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S376 = plsa_1 * plsa_1;

#line 1565
    return _S376 / max(_S376 + _S375 * _S375, 1.00000000317107685e-30f);
}

struct RestirPick_0
{
    bool valid_0;
    uint e_1;
    float3 x_9;
    float W_0;
    bool occ_0;
};


#line 1582
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_18, float3 n_14, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_50)
{

#line 1582
    uint selE_0;

#line 1582
    float q_6;

#line 1582
    float phat_1;

#line 1582
    float selPhat_0;

#line 1582
    float3 selX_0;

#line 1582
    bool hasHistory_1;

    uint w_8 = kernelContext_50->params_0[int(0)];
    uint cur_0 = kernelContext_50->params_0[int(6)] & 1U;
    uint _S377 = kernelContext_50->params_0[int(23)];
    float _S378 = float(max(kernelContext_50->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_50->params_0[int(37)], 1U));



    float3 _S379 = float3(0.0f) ;

#line 1592
    uint selE_1 = 0U;

#line 1592
    float selPhat_1 = 0.0f;

#line 1592
    float3 selX_1 = _S379;

#line 1592
    uint k_3 = 0U;

#line 1592
    float mTotal_2 = 0.0f;

#line 1592
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1594
        if(k_3 < (max(kernelContext_50->params_0[int(37)], 1U)))
        {
        }
        else
        {

#line 1594
            break;
        }
        float ue_0 = Rng_next_0(rng_5);
        float ua_0 = Rng_next_0(rng_5);
        float ub_0 = Rng_next_0(rng_5);
        uint lo_0 = sampleAlias_0(kernelContext_50->emitCdf_0, 0U, _S377, ue_0);
        uint o_8 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_10 = float3(kernelContext_50->emitters_0[o_8], kernelContext_50->emitters_0[o_8 + 1U], kernelContext_50->emitters_0[o_8 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_50->emitters_0[o_8 + 3U], kernelContext_50->emitters_0[o_8 + 4U], kernelContext_50->emitters_0[o_8 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_50->emitters_0[o_8 + 6U], kernelContext_50->emitters_0[o_8 + 7U], kernelContext_50->emitters_0[o_8 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_50->emitters_0[o_8 + 12U];
        if(area_0 > 0.0f)
        {

#line 1607
            q_6 = kernelContext_50->emitters_0[o_8 + 13U] / area_0;

#line 1607
        }
        else
        {

#line 1607
            q_6 = 0.0f;

#line 1607
        }
        thread float3 wi_4;

#line 1608
        thread float3 g_1;
        thread float dist_2;

#line 1609
        thread float cosi_2;

#line 1609
        thread float plsa_2;

        if(q_6 > 0.0f)
        {

#line 1611
            bool _S380 = restirLight_0(lo_0, recv_1, x_10, p_18, n_14, &wi_4, &dist_2, &cosi_2, &g_1, &plsa_2, kernelContext_50);

#line 1611
            hasHistory_1 = _S380;

#line 1611
        }
        else
        {

#line 1611
            hasHistory_1 = false;

#line 1611
        }

#line 1611
        if(hasHistory_1)
        {
            float3 wiL_5 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_2);

#line 1613
            float3 _S381 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_50);
            float _S382 = lum_0(_S381 * g_1);

#line 1614
            float _S383 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1614
            phat_1 = _S382 * _S383;

#line 1611
        }
        else
        {

#line 1611
            phat_1 = 0.0f;

#line 1611
        }

#line 1616
        float wgt_1 = phat_1 / max(q_6, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S384 = Rng_next_0(rng_5);

#line 1621
            if((_S384 * wsum_3) < wgt_1)
            {

#line 1621
                selE_0 = lo_0 + 1U;

#line 1621
                selPhat_0 = phat_1;

#line 1621
                selX_0 = x_10;

#line 1621
            }
            else
            {

#line 1621
                selE_0 = selE_1;

#line 1621
                selPhat_0 = selPhat_1;

#line 1621
                selX_0 = selX_1;

#line 1621
            }

#line 1621
            selE_1 = selE_0;

#line 1621
            selPhat_1 = selPhat_0;

#line 1621
            selX_1 = selX_0;

#line 1621
            wsum_2 = wsum_3;

#line 1618
        }

#line 1594
        k_3 = k_3 + 1U;

#line 1594
        mTotal_2 = mTotal_3;

#line 1594
    }

#line 1630
    if(kernelContext_50->params_0[int(6)] > 0U)
    {

#line 1630
        hasHistory_1 = true;

#line 1630
    }
    else
    {

#line 1630
        hasHistory_1 = kernelContext_50->params_0[int(99)] != 0U;

#line 1630
    }

#line 1630
    uint k_4;

#line 1630
    bool crossFrame_1;

#line 1630
    bool _S385;

#line 1630
    bool _S386;

#line 1630
    bool _S387;

#line 1630
    int ny_3;

#line 1630
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_50->params_0[int(6)] == 0U)
        {

#line 1633
            crossFrame_1 = kernelContext_50->params_0[int(99)] != 0U;

#line 1633
        }
        else
        {

#line 1633
            crossFrame_1 = false;

#line 1633
        }
        uint _S388 = pixel_9 % w_8;

#line 1634
        int nx_6 = int(_S388);
        uint _S389 = pixel_9 / w_8;

#line 1635
        int ny_4 = int(_S389);



        if(crossFrame_1)
        {

#line 1639
            k_3 = 0U;

#line 1639
        }
        else
        {

#line 1639
            k_3 = kernelContext_50->params_0[int(85)];

#line 1639
        }
        int _S390 = int(kernelContext_50->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_50->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_50->params_0[int(43)] * 1759714724U)));

#line 1644
        k_4 = 0U;
        for(;;)
        {

#line 1645
            if(k_4 < (1U + k_3))
            {
            }
            else
            {

#line 1645
                break;
            }


            if(k_4 > 0U)
            {
                thread int dx_2;

#line 1651
                thread int dy_2;
                bool _S391 = sampleDiskOffset_0(_S390, &nrng_1, &dx_2, &dy_2);

#line 1652
                if(!_S391)
                {

#line 1653
                    k_4 = k_4 + 1U;

#line 1645
                    continue;
                }

#line 1654
                int nx_7 = nx_6 + dx_2;
                int ny_5 = ny_4 + dy_2;
                if(nx_7 < int(0))
                {

#line 1656
                    _S385 = true;

#line 1656
                }
                else
                {

#line 1656
                    _S385 = ny_5 < int(0);

#line 1656
                }

#line 1656
                if(_S385)
                {

#line 1656
                    _S386 = true;

#line 1656
                }
                else
                {

#line 1656
                    _S386 = nx_7 >= int(w_8);

#line 1656
                }

#line 1656
                if(_S386)
                {

#line 1656
                    _S387 = true;

#line 1656
                }
                else
                {

#line 1656
                    _S387 = ny_5 >= int(kernelContext_50->params_0[int(1)]);

#line 1656
                }

#line 1656
                if(_S387)
                {

#line 1657
                    k_4 = k_4 + 1U;

#line 1645
                    continue;
                }

#line 1645
                ny_3 = ny_5;

#line 1645
                nx_5 = nx_7;



            }
            else
            {

#line 1649
                ny_3 = ny_4;

#line 1649
                nx_5 = nx_6;

#line 1649
            }

#line 1659
            uint ro_3 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1659
            float _S392 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1660
                _S385 = k_4 == 0U;

#line 1660
            }
            else
            {

#line 1660
                _S385 = false;

#line 1660
            }

#line 1660
            bool _S393 = restirCompatible_0(ro_3, p_18, n_14, pHitT_3, _S392, objMat_3, _S385, kernelContext_50);

#line 1660
            if(!_S393)
            {

#line 1661
                k_4 = k_4 + 1U;

#line 1645
                continue;
            }

#line 1662
            float _S394 = min(*(kernelContext_50->restir_0+(ro_3 + 5U)), _S378);
            if(_S394 <= 0.0f)
            {

#line 1664
                k_4 = k_4 + 1U;

#line 1645
                continue;
            }

#line 1665
            uint ei_0 = (as_type<uint>((*(kernelContext_50->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S394;
            if(ei_0 == 0U)
            {

#line 1667
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1645
                continue;
            }

#line 1669
            float3 xc_0 = float3(*(kernelContext_50->restir_0+(ro_3 + 1U)), *(kernelContext_50->restir_0+(ro_3 + 2U)), *(kernelContext_50->restir_0+(ro_3 + 3U)));
            thread float3 wi_5;

#line 1670
            thread float3 g_2;
            thread float dist_3;

#line 1671
            thread float cosi_3;

#line 1671
            thread float plsa_3;

#line 1671
            bool _S395 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_18, n_14, &wi_5, &dist_3, &cosi_3, &g_2, &plsa_3, kernelContext_50);

            if(_S395)
            {
                float3 wiL_6 = float3(dot(wi_5, T_1), dot(wi_5, B_1), cosi_3);

#line 1675
                float3 _S396 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_50);
                float _S397 = lum_0(_S396 * g_2);

#line 1676
                float _S398 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1676
                q_6 = _S397 * _S398;

#line 1673
            }
            else
            {

#line 1673
                q_6 = 0.0f;

#line 1673
            }

#line 1678
            float wgt_2 = q_6 * *(kernelContext_50->restir_0+(ro_3 + 4U)) * _S394;
            if(wgt_2 > 0.0f)
            {

#line 1679
                _S386 = isfinite(wgt_2);

#line 1679
            }
            else
            {

#line 1679
                _S386 = false;

#line 1679
            }

#line 1679
            if(_S386)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S399 = Rng_next_0(rng_5);

#line 1682
                if((_S399 * wsum_4) < wgt_2)
                {

#line 1682
                    selE_0 = ei_0;

#line 1682
                    phat_1 = q_6;

#line 1682
                    selX_0 = xc_0;

#line 1682
                }
                else
                {

#line 1682
                    selE_0 = selE_1;

#line 1682
                    phat_1 = selPhat_1;

#line 1682
                    selX_0 = selX_1;

#line 1682
                }

#line 1682
                selPhat_0 = wsum_4;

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
                selPhat_0 = wsum_2;

#line 1679
            }

#line 1679
            selE_1 = selE_0;

#line 1679
            selPhat_1 = phat_1;

#line 1679
            selX_1 = selX_0;

#line 1679
            mTotal_2 = mTotal_4;

#line 1679
            wsum_2 = selPhat_0;

#line 1645
            k_4 = k_4 + 1U;

#line 1645
        }

#line 1631
    }

#line 1691
    thread RestirPick_0 r_8;
    if(selE_1 != 0U)
    {

#line 1692
        crossFrame_1 = selPhat_1 > 0.0f;

#line 1692
    }
    else
    {

#line 1692
        crossFrame_1 = false;

#line 1692
    }

#line 1692
    (&r_8)->valid_0 = crossFrame_1;
    (&r_8)->e_1 = selE_1;
    (&r_8)->x_9 = selX_1;
    (&r_8)->W_0 = 0.0f;
    (&r_8)->occ_0 = false;
    if(crossFrame_1)
    {


        uint _S400 = selE_1 - 1U;

#line 1699
        thread float3 wi_6;

#line 1699
        thread float3 g_3;
        thread float dist_4;

#line 1700
        thread float cosi_4;

#line 1700
        thread float plsa_4;

#line 1700
        bool _S401 = restirLight_0(_S400, recv_1, selX_1, p_18, n_14, &wi_6, &dist_4, &cosi_4, &g_3, &plsa_4, kernelContext_50);

#line 1700
        bool _S402 = occluded_0(p_18, wi_6, dist_4 * 0.99900001287460327f, kernelContext_50);

        (&r_8)->occ_0 = _S402;
        if(!_S402)
        {

#line 1709
            if(hasHistory_1)
            {
                if(kernelContext_50->params_0[int(6)] == 0U)
                {

#line 1711
                    crossFrame_1 = kernelContext_50->params_0[int(99)] != 0U;

#line 1711
                }
                else
                {

#line 1711
                    crossFrame_1 = false;

#line 1711
                }
                uint _S403 = pixel_9 % w_8;

#line 1712
                int nx_8 = int(_S403);
                uint _S404 = pixel_9 / w_8;

#line 1713
                int ny_6 = int(_S404);
                if(crossFrame_1)
                {

#line 1714
                    k_3 = 0U;

#line 1714
                }
                else
                {

#line 1714
                    k_3 = kernelContext_50->params_0[int(85)];

#line 1714
                }
                int _S405 = int(kernelContext_50->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_1 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_50->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_50->params_0[int(43)] * 1759714724U)));

#line 1717
                k_4 = 0U;

#line 1717
                q_6 = mInit_0;
                for(;;)
                {

#line 1718
                    if(k_4 < (1U + k_3))
                    {
                    }
                    else
                    {

#line 1718
                        break;
                    }


                    if(k_4 > 0U)
                    {
                        thread int dx_3;

#line 1724
                        thread int dy_3;
                        bool _S406 = sampleDiskOffset_0(_S405, &nrng_2, &dx_3, &dy_3);

#line 1725
                        if(!_S406)
                        {

#line 1726
                            k_4 = k_4 + 1U;

#line 1718
                            continue;
                        }

#line 1727
                        int nx_9 = nx_8 + dx_3;
                        int ny_7 = ny_6 + dy_3;
                        if(nx_9 < int(0))
                        {

#line 1729
                            hasHistory_1 = true;

#line 1729
                        }
                        else
                        {

#line 1729
                            hasHistory_1 = ny_7 < int(0);

#line 1729
                        }

#line 1729
                        if(hasHistory_1)
                        {

#line 1729
                            _S385 = true;

#line 1729
                        }
                        else
                        {

#line 1729
                            _S385 = nx_9 >= int(w_8);

#line 1729
                        }

#line 1729
                        if(_S385)
                        {

#line 1729
                            _S386 = true;

#line 1729
                        }
                        else
                        {

#line 1729
                            _S386 = ny_7 >= int(kernelContext_50->params_0[int(1)]);

#line 1729
                        }

#line 1729
                        if(_S386)
                        {

#line 1730
                            k_4 = k_4 + 1U;

#line 1718
                            continue;
                        }

#line 1718
                        ny_3 = ny_7;

#line 1718
                        nx_5 = nx_9;



                    }
                    else
                    {

#line 1722
                        ny_3 = ny_6;

#line 1722
                        nx_5 = nx_8;

#line 1722
                    }

#line 1732
                    uint ro_4 = restirBase_0(uint(ny_3) * w_8 + uint(nx_5), cur_0 ^ 1U);

#line 1732
                    float _S407 = surf_2->alpha_5;
                    if(crossFrame_1)
                    {

#line 1733
                        hasHistory_1 = k_4 == 0U;

#line 1733
                    }
                    else
                    {

#line 1733
                        hasHistory_1 = false;

#line 1733
                    }

#line 1733
                    bool _S408 = restirCompatible_0(ro_4, p_18, n_14, pHitT_3, _S407, objMat_3, hasHistory_1, kernelContext_50);

#line 1733
                    if(!_S408)
                    {

#line 1734
                        k_4 = k_4 + 1U;

#line 1718
                        continue;
                    }

#line 1735
                    float _S409 = min(*(kernelContext_50->restir_0+(ro_4 + 5U)), _S378);
                    if(_S409 <= 0.0f)
                    {

#line 1737
                        k_4 = k_4 + 1U;

#line 1718
                        continue;
                    }

#line 1738
                    if(crossFrame_1)
                    {

#line 1738
                        _S385 = k_4 == 0U;

#line 1738
                    }
                    else
                    {

#line 1738
                        _S385 = false;

#line 1738
                    }

#line 1738
                    if(_S385)
                    {

#line 1738
                        selX_0 = p_18;

#line 1738
                    }
                    else
                    {

#line 1738
                        selX_0 = float3(*(kernelContext_50->restir_0+(ro_4 + 8U)), *(kernelContext_50->restir_0+(ro_4 + 9U)), *(kernelContext_50->restir_0+(ro_4 + 10U)));

#line 1738
                    }
                    if(crossFrame_1)
                    {

#line 1739
                        _S386 = k_4 == 0U;

#line 1739
                    }
                    else
                    {

#line 1739
                        _S386 = false;

#line 1739
                    }

#line 1739
                    float3 qn_0;

#line 1739
                    if(_S386)
                    {

#line 1739
                        qn_0 = n_14;

#line 1739
                    }
                    else
                    {

#line 1739
                        qn_0 = float3(*(kernelContext_50->restir_0+(ro_4 + 11U)), *(kernelContext_50->restir_0+(ro_4 + 12U)), *(kernelContext_50->restir_0+(ro_4 + 13U)));

#line 1739
                    }
                    if((length(selX_0 - p_18)) < 9.9999997473787516e-05f)
                    {

#line 1740
                        q_6 = q_6 + _S409;


                        k_4 = k_4 + 1U;

#line 1718
                        continue;
                    }

#line 1745
                    thread float3 qwi_0;

#line 1745
                    thread float3 qg_0;
                    thread float qdist_0;

#line 1746
                    thread float qcosi_0;

#line 1746
                    thread float qplsa_0;

#line 1746
                    bool _S410 = restirLight_0(_S400, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_50);

                    if(_S410)
                    {

#line 1748
                        bool _S411 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_50);

#line 1748
                        _S387 = !_S411;

#line 1748
                    }
                    else
                    {

#line 1748
                        _S387 = false;

#line 1748
                    }

#line 1747
                    if(_S387)
                    {

#line 1747
                        phat_1 = q_6 + _S409;

#line 1747
                    }
                    else
                    {

#line 1747
                        phat_1 = q_6;

#line 1747
                    }

#line 1747
                    q_6 = phat_1;

#line 1718
                    k_4 = k_4 + 1U;

#line 1718
                }

#line 1709
            }
            else
            {

#line 1709
                q_6 = mInit_0;

#line 1709
            }

#line 1754
            float wOut_0 = wsum_2 / max(q_6 * selPhat_1, 1.00000000317107685e-30f);
            if(isfinite(wOut_0))
            {

#line 1755
                hasHistory_1 = wOut_0 >= 0.0f;

#line 1755
            }
            else
            {

#line 1755
                hasHistory_1 = false;

#line 1755
            }

#line 1755
            if(hasHistory_1)
            {

#line 1755
                selPhat_1 = wOut_0;

#line 1755
            }
            else
            {

#line 1755
                selPhat_1 = 0.0f;

#line 1755
            }

#line 1755
            (&r_8)->W_0 = selPhat_1;

#line 1703
        }

#line 1697
    }

#line 1758
    uint co_2 = restirBase_0(pixel_9, cur_0);
    *(kernelContext_50->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_50->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_50->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_50->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S412 = kernelContext_50->restir_0+(co_2 + 4U);

#line 1763
    if((&r_8)->occ_0)
    {

#line 1763
        selPhat_1 = 0.0f;

#line 1763
    }
    else
    {

#line 1763
        selPhat_1 = (&r_8)->W_0;

#line 1763
    }

#line 1763
    *_S412 = selPhat_1;
    *(kernelContext_50->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_8;
}


#line 152
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_51)
{

#line 152
    float _S413 = pf_0(45U, kernelContext_51);

#line 152
    float _S414 = pf_0(46U, kernelContext_51);

#line 152
    float _S415 = pf_0(47U, kernelContext_51);

#line 152
    float _S416 = pf_0(48U, kernelContext_51);

#line 152
    return float4(_S413, _S414, _S415, _S416);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_19, KernelContext_0 thread* kernelContext_52)
{

#line 53
    float4 _S417 = nrcBounds_0(kernelContext_52);

#line 53
    return saturate((p_19 - _S417.xyz) * float3(_S417.w) );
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
    uint _S418 = k_5 & 1U;

#line 47
    uint _S419 = (k_5 >> 1U) & 1U;

#line 47
    uint _S420 = (k_5 >> 2U) & 1U;
    uint3 c_12 = uint3(f_2) + uint3(_S418, _S419, _S420);

#line 48
    float _S421;
    if(_S418 != 0U)
    {

#line 49
        _S421 = t_6.x;

#line 49
    }
    else
    {

#line 49
        _S421 = 1.0f - t_6.x;

#line 49
    }

#line 49
    float _S422;

#line 49
    if(_S419 != 0U)
    {

#line 49
        _S422 = t_6.y;

#line 49
    }
    else
    {

#line 49
        _S422 = 1.0f - t_6.y;

#line 49
    }

#line 49
    float _S423 = _S421 * _S422;

#line 49
    if(_S420 != 0U)
    {

#line 49
        _S421 = t_6.z;

#line 49
    }
    else
    {

#line 49
        _S421 = 1.0f - t_6.z;

#line 49
    }

#line 49
    *w_9 = _S423 * _S421;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_12, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_11)
{

#line 55
    float _S424;

#line 55
    if(x_11 > 20.0f)
    {

#line 55
        _S424 = x_11;

#line 55
    }
    else
    {

#line 55
        _S424 = log(1.0f + exp(x_11));

#line 55
    }

#line 55
    return _S424;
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
NrcAct_0 nrcForward_0(float3 p_20, float3 n_15, KernelContext_0 thread* kernelContext_53)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S425 = nrcUnit_0(p_20, kernelContext_53);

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
            nrcCorner_0(_S425, l_3, k_6, &slot_2, &w_10);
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
        uint _S426 = 2U * l_3;

#line 72
        (&a_7)->x_12[_S426] = f0_1;
        (&a_7)->x_12[_S426 + 1U] = f1_0;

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
        float device* _S427 = kernelContext_53->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S427;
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
            float s_12 = f0_1 + *(kernelContext_53->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_12[k_6];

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
        float device* _S428 = kernelContext_53->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S428;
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
        float device* _S429 = kernelContext_53->restir_0+(526080U + o_9);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S429;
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
        (&a_7)->y_6[o_9] = nrcSoftplus_0(f0_1);

#line 91
        o_9 = o_9 + 1U;

#line 91
    }

#line 99
    return a_7;
}

float3 nrcQuery_0(float3 p_21, float3 n_16, KernelContext_0 thread* kernelContext_54)
{

#line 102
    NrcAct_0 _S430 = nrcForward_0(p_21, n_16, kernelContext_54);

#line 102
    return _S430.y_6;
}


#line 290 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S431 = vh_1.x;

#line 293
    float _S432 = vh_1.y;

#line 293
    float lensq_0 = _S431 * _S431 + _S432 * _S432;

#line 293
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 294
        t1_1 = float3(- _S432, _S431, 0.0f) * float3(rsqrt(lensq_0)) ;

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
    float _S433 = 1.0f - a_8 * a_8;

#line 301
    float b_3 = (1.0f - s_15) * sqrt(_S433) + s_15 * (r_9 * sin(phi_5));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_3)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S433 - b_3 * b_3)))  * vh_1;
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
    float _S434;
    if(signedDist_0 < 0.0f)
    {

#line 22
        _S434 = -1.0f;

#line 22
    }
    else
    {

#line 22
        _S434 = 1.0f;

#line 22
    }

#line 22
    float _S435 = r_10 * r_10;

#line 22
    float z_1 = _S434 * (1.0f - _S435);
    float rad_2 = r_10 * sqrt(max(2.0f - _S435, 0.0f));
    if(u_9 < 0.0f)
    {

#line 24
        _S434 = -1.0f;

#line 24
    }
    else
    {

#line 24
        _S434 = 1.0f;

#line 24
    }

#line 24
    float x_13 = _S434 * abs(cos(phi_6)) * rad_2;
    if(v_8 < 0.0f)
    {

#line 25
        _S434 = -1.0f;

#line 25
    }
    else
    {

#line 25
        _S434 = 1.0f;

#line 25
    }
    return normalize(float3(x_13, _S434 * abs(sin(phi_6)) * rad_2, z_1));
}


#line 122
float3 guideSample_0(uint device* grid_3, uint cellBase_3, float totalW_2, float u1_5, float u2_5, float thread* pdfW_0)
{

#line 122
    uint ry_0;

#line 122
    float rowW_0;

#line 122
    bool _S436;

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
        float _S437 = accY_0 + rw_0;

#line 131
        if(targetY_0 <= _S437)
        {

#line 131
            _S436 = true;

#line 131
        }
        else
        {

#line 131
            _S436 = y_7 == 7U;

#line 131
        }

#line 131
        if(_S436)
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
        accY_0 = _S437;

#line 128
    }

#line 139
    float subY_0 = saturate((targetY_0 - accY_0) / max(rowW_0, 9.999999960041972e-13f));

    float targetX_0 = u2_5 * rowW_0;



    uint _S438 = cellBase_3 + ry_0 * 8U;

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
        float bw_0 = (as_type<float>((*(grid_3+(_S438 + x_14)))));
        float _S439 = accX_0 + bw_0;

#line 149
        if(targetX_0 <= _S439)
        {

#line 149
            _S436 = true;

#line 149
        }
        else
        {

#line 149
            _S436 = x_14 == 7U;

#line 149
        }

#line 149
        if(_S436)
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
        accX_0 = _S439;

#line 146
    }

#line 159
    float2 uv_4 = float2(float(rx_0) + saturate((targetX_0 - accX_0) / max(binW_0, 9.999999960041972e-13f)), float(ry_0) + subY_0) * float2(0.125f) ;
    *pdfW_0 = binW_0 / max(totalW_2, 9.999999960041972e-13f) * 5.0929579734802246f;
    return guideEqualAreaSquareToSphere_0(uv_4);
}


#line 1085 "shaders/include/pt_core.slang"
struct Hit_0
{
    bool hit_0;
    uint inst_4;
    uint prim_2;
    float t_7;
    float2 bary_2;
    bool hasBary_0;
};


#line 1023
struct ShadowRay_0
{
    bool valid_1;
    float3 org_1;
    float tmax_1;
    float3 dir_3;
    float3 contrib_0;
};


#line 1895
bool shadePathCoreGuided_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_6, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, uint device* guideGrid_1, KernelContext_0 thread* kernelContext_55)
{

#line 1895
    bool _S440;

#line 1895
    uint k_7;

#line 1900
    shadowOut_0->valid_1 = false;
    float3 _S441 = float3(0.0f) ;

#line 1901
    shadowOut_0->org_1 = _S441;
    shadowOut_0->tmax_1 = 0.0f;
    shadowOut_0->dir_3 = _S441;
    shadowOut_0->contrib_0 = _S441;

#line 1904
    float _S442 = pf_0(20U, kernelContext_55);

#line 1904
    float _S443 = pf_0(21U, kernelContext_55);

#line 1904
    float _S444 = pf_0(22U, kernelContext_55);
    float3 _S445 = float3(_S442, _S443, _S444);

#line 1905
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1906
        alive_0 = kernelContext_55->params_0[int(28)] != 0U;

#line 1906
    }
    else
    {

#line 1906
        alive_0 = false;

#line 1906
    }
    uint _S446 = kernelContext_55->params_0[int(5)];
    uint emitterCount_1 = kernelContext_55->params_0[int(23)];
    bool hasEnv_0 = kernelContext_55->params_0[int(24)] > 0U;

#line 1909
    float envPickP_0;

    if(hasEnv_0)
    {

#line 1911
        if(emitterCount_1 > 0U)
        {

#line 1911
            envPickP_0 = 0.5f;

#line 1911
        }
        else
        {

#line 1911
            envPickP_0 = 1.0f;

#line 1911
        }

#line 1911
    }
    else
    {

#line 1911
        envPickP_0 = 0.0f;

#line 1911
    }
    thread Rng_0 rng_6;
    (&rng_6)->state_1 = st_2->rng_0;

#line 1913
    uint cls_4 = st_2->cls_0;

#line 1913
    float3 dir_4 = st_2->dir_0;

#line 1913
    float3 org_2 = st_2->org_0;

#line 1913
    float lambda_1 = st_2->lambda_0;

#line 1913
    uint once_0 = 0U;

#line 1913
    float3 thr_1 = st_2->thr_0;

#line 1920
    for(;;)
    {

#line 1920
        if(once_0 < 1U)
        {
        }
        else
        {

#line 1920
            alive_0 = true;

#line 1920
            break;
        }

#line 1920
        float wB_0;

#line 1920
        float3 envCol_0;

        if(!hq_0->hit_0)
        {
            if(restirCompiled_0)
            {

#line 1924
                _S440 = depth_6 == 0U;

#line 1924
            }
            else
            {

#line 1924
                _S440 = false;

#line 1924
            }

#line 1924
            if(_S440)
            {

#line 1924
                _S440 = kernelContext_55->params_0[int(36)] != 0U;

#line 1924
            }
            else
            {

#line 1924
                _S440 = false;

#line 1924
            }

#line 1924
            if(_S440)
            {

#line 1924
                restirClear_0(pixel_10, kernelContext_55);

#line 1924
            }


            bool _S447 = depth_6 == 0U;

#line 1927
            if(_S447)
            {

#line 1927
                _S440 = kernelContext_55->params_0[int(42)] != 0U;

#line 1927
            }
            else
            {

#line 1927
                _S440 = false;

#line 1927
            }

#line 1927
            if(_S440)
            {

#line 1927
                alive_0 = false;


                break;
            }

            float3 _S448 = thr_1 * _S445;

#line 1933
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S448, kernelContext_55);
            if(alive_0)
            {

#line 1934
                addLightGroup_0(pixel_10, kernelContext_55->params_0[int(110)] & 7U, _S448, kernelContext_55);

#line 1934
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1941
                        _S440 = depth_6 == 1U;

#line 1941
                    }
                    else
                    {

#line 1941
                        _S440 = false;

#line 1941
                    }
                    if(_S440)
                    {

#line 1942
                        envPickP_0 = 1.0f;

#line 1942
                    }
                    else
                    {

#line 1943
                        if(alive_0)
                        {
                        }
                        else
                        {

#line 1943
                            envPickP_0 = st_2->prevPEnv_0;

#line 1943
                        }

#line 1942
                    }

#line 1942
                    float _S449 = envPdf_0(dir_4, kernelContext_55);

                    float pl_1 = envPickP_0 * _S449;
                    float den_0 = st_2->qPrev_0 * st_2->qPrev_0 + pl_1 * pl_1;
                    if(den_0 > 0.0f)
                    {

#line 1946
                        envPickP_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_0;

#line 1946
                    }
                    else
                    {

#line 1946
                        envPickP_0 = 1.0f;

#line 1946
                    }

#line 1946
                    wB_0 = envPickP_0;

#line 1939
                }
                else
                {

#line 1939
                    wB_0 = 1.0f;

#line 1939
                }

#line 1948
                if(_S447)
                {

#line 1948
                    float3 _S450 = envRadianceBilinear_0(dir_4, kernelContext_55);

#line 1948
                    envCol_0 = _S450;

#line 1948
                }
                else
                {

#line 1948
                    float3 _S451 = envRadiance_0(dir_4, kernelContext_55);

#line 1948
                    envCol_0 = _S451;

#line 1948
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1949
                Parts_add_0(&st_2->parts_0, depth_6, cls_4, envContrib_0, kernelContext_55);

                if(alive_0)
                {

#line 1951
                    addLightGroup_0(pixel_10, kernelContext_55->params_0[int(110)] & 7U, envContrib_0, kernelContext_55);

#line 1951
                }

#line 1936
            }

#line 1955
            if(depth_6 >= 1U)
            {

#line 1955
                alive_0 = (kernelContext_55->params_0[int(114)] & 4U) != 0U;

#line 1955
            }
            else
            {

#line 1955
                alive_0 = false;

#line 1955
            }

#line 1955
            if(alive_0)
            {

#line 1955
                alive_0 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 1955
            }
            else
            {

#line 1955
                alive_0 = false;

#line 1955
            }

#line 1955
            if(alive_0)
            {
                if(hasEnv_0)
                {

#line 1957
                    float3 _S452 = envRadiance_0(dir_4, kernelContext_55);

#line 1957
                    envCol_0 = _S452;

#line 1957
                }
                else
                {

#line 1957
                    envCol_0 = _S441;

#line 1957
                }

#line 1957
                float3 incBg_0 = _S445 + envCol_0;
                uint writeHalf_1 = ((kernelContext_55->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 1958
                float _S453 = pf_0(115U, kernelContext_55);
                guideRecord_0(guideGrid_1, writeHalf_1, org_2, dir_4, _S453, lum_0(incBg_0));

#line 1955
            }

#line 1955
            alive_0 = false;

#line 1962
            break;
        }

#line 1962
        uint _S454 = hq_0->inst_4;


        uint inst_5 = hq_0->inst_4 * 16U;
        uint _S455 = inst_5 + 3U;

#line 1966
        uint instFlags_0 = kernelContext_55->instances_0[_S455] >> 24U;
        bool _S456 = depth_6 == 0U;

#line 1967
        if(_S456)
        {

#line 1967
            _S440 = (instFlags_0 & 32U) != 0U;

#line 1967
        }
        else
        {

#line 1967
            _S440 = false;

#line 1967
        }

#line 1967
        if(_S440)
        {

#line 1967
            alive_0 = false;



            break;
        }

#line 1971
        uint _S457 = hq_0->prim_2;

        uint tri_3 = kernelContext_55->instances_0[inst_5 + 1U] + 3U * hq_0->prim_2;
        uint vo_3 = kernelContext_55->instances_0[inst_5];
        uint i0_2 = kernelContext_55->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_55->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_55->indices_0[tri_3 + 2U] + vo_3;

#line 1977
        InstXform_0 _S458 = loadInstXform_0(inst_5 + 4U, kernelContext_55);

#line 1977
        float3 _S459 = vertexPos_0(i0_2, kernelContext_55);

#line 1977
        thread InstXform_0 _S460 = _S458;

#line 1977
        float3 _S461 = xformPoint_0(&_S460, _S459);

#line 1977
        float3 _S462 = vertexPos_0(i1_1, kernelContext_55);

#line 1977
        thread InstXform_0 _S463 = _S458;

#line 1977
        float3 _S464 = xformPoint_0(&_S463, _S462);

#line 1977
        float3 _S465 = vertexPos_0(i2_1, kernelContext_55);

#line 1977
        thread InstXform_0 _S466 = _S458;

#line 1977
        float3 _S467 = xformPoint_0(&_S466, _S465);

#line 1983
        float3 e1_1 = _S464 - _S461;
        float3 e2_1 = _S467 - _S461;
        float3 _S468 = cross(e1_1, e2_1);

#line 1985
        float3 nOut_0 = normalize(_S468);
        float3 wo_2 = - dir_4;
        float _S469 = dot(nOut_0, wo_2);

#line 1987
        bool outside_1 = _S469 > 0.0f;
        if(outside_1)
        {

#line 1988
            envCol_0 = nOut_0;

#line 1988
        }
        else
        {

#line 1988
            envCol_0 = - nOut_0;

#line 1988
        }

#line 1988
        float _S470 = hq_0->t_7;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_7;
        float3 hit_1 = org_2 + dir_4 * float3(_S470) ;

#line 1991
        float b1_2;

#line 1991
        float b2_2;

#line 1997
        if(hq_0->hasBary_0)
        {

            float _S471 = hq_0->bary_2.y;

#line 2000
            b1_2 = hq_0->bary_2.x;

#line 2000
            b2_2 = _S471;

#line 1997
        }
        else
        {

#line 2004
            float3 e3_0 = hit_1 - _S461;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S472 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S473 = dot(e3_0, e1_1);

#line 2009
            float _S474 = dot(e3_0, e2_1);
            float _S475 = (d11_0 * _S474 - d12_0 * _S473) / _S472;

#line 2010
            b1_2 = (d22_0 * _S473 - d12_0 * _S474) / _S472;

#line 2010
            b2_2 = _S475;

#line 1997
        }

#line 2012
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 2012
        bool _S476;

        if(alphaCompiled_0)
        {

#line 2014
            _S476 = kernelContext_55->params_0[int(81)] != 0U;

#line 2014
        }
        else
        {

#line 2014
            _S476 = false;

#line 2014
        }

#line 2014
        bool _S477;

#line 2014
        uint texCoat_0;

#line 2014
        float3 ns_2;

#line 2014
        float3 p_22;

#line 2014
        float3 n_17;

#line 2014
        float3 albedo_3;

#line 2014
        if(_S476)
        {

#line 2014
            float _S478 = opacityAt_0(_S454, _S457, float2(b1_2, b2_2), kernelContext_55);


            if(_S478 < 1.0f)
            {

#line 2017
                float _S479 = Rng_next_0(&rng_6);

#line 2017
                _S477 = _S479 >= _S478;

#line 2017
            }
            else
            {

#line 2017
                _S477 = false;

#line 2017
            }

#line 2017
            if(_S477)
            {
                uint miPass_0 = kernelContext_55->instances_0[inst_5 + 2U] * 48U;
                float volDens_0 = kernelContext_55->materials_0[miPass_0 + 31U];
                if(sssCompiled_0)
                {

#line 2021
                    alive_0 = volDens_0 > 0.0f;

#line 2021
                }
                else
                {

#line 2021
                    alive_0 = false;

#line 2021
                }

#line 2021
                if(alive_0)
                {

#line 2021
                    alive_0 = outside_1;

#line 2021
                }
                else
                {

#line 2021
                    alive_0 = false;

#line 2021
                }

#line 2021
                if(alive_0)
                {
                    float3 volAbs_0 = float3(kernelContext_55->materials_0[miPass_0 + 28U], kernelContext_55->materials_0[miPass_0 + 29U], kernelContext_55->materials_0[miPass_0 + 30U]);
                    float3 _S480 = float3(1.0f) ;

#line 2024
                    float3 sigmaA_0 = ((_S480 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S481 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 2025
                    k_7 = 0U;

#line 2025
                    ns_2 = _S481;

#line 2025
                    envPickP_0 = 0.0f;


                    for(;;)
                    {

#line 2028
                        if(k_7 < 6U)
                        {
                        }
                        else
                        {

#line 2028
                            alive_0 = false;

#line 2028
                            break;
                        }
                        thread RayDesc_0 wRay_0;
                        (&wRay_0)->Origin_0 = ns_2;
                        (&wRay_0)->Direction_0 = dir_4;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_55->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2037
                            bool _S482 = ((&wq_0)->next());

#line 2037
                            if(_S482)
                            {
                            }
                            else
                            {

#line 2037
                                break;
                            }

#line 2037
                        }
                        uint _S483 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2038
                        if(_S483 != 1U)
                        {

#line 2038
                            alive_0 = false;
                            break;
                        }

#line 2040
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S484 = ((&wq_0)->get_committed_instance_id());

#line 2042
                        uint _S485 = ((&wq_0)->get_committed_primitive_id());

#line 2042
                        float2 _S486 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2042
                        float _S487 = opacityAt_0(_S484, _S485, _S486, kernelContext_55);
                        if(_S487 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_4 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
                            k_7 = k_7 + 1U;

#line 2046
                            ns_2 = wOrg_0;

#line 2046
                            envPickP_0 = wDist_0;

#line 2028
                            continue;
                        }

#line 2028
                        alive_0 = true;

#line 2028
                        envPickP_0 = wDist_0;

#line 2049
                        break;
                    }
                    if(alive_0)
                    {

#line 2051
                        p_22 = exp(- sigmaA_0 * float3(envPickP_0) );

#line 2051
                    }
                    else
                    {

#line 2051
                        p_22 = _S441;

#line 2051
                    }
                    if(hasEnv_0)
                    {

#line 2052
                        float3 _S488 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_55);

#line 2052
                        n_17 = _S488;

#line 2052
                    }
                    else
                    {

#line 2052
                        n_17 = _S445;

#line 2052
                    }

#line 2052
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2055
                        if(texCoat_0 < _S446)
                        {
                        }
                        else
                        {

#line 2055
                            albedo_3 = _S441;

#line 2055
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_55->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 7U])))));
                            float _S489 = sWi_0.y;

#line 2061
                            if(_S489 > 0.0f)
                            {

#line 2061
                                bool _S490 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_55);

#line 2061
                                _S440 = !_S490;

#line 2061
                            }
                            else
                            {

#line 2061
                                _S440 = false;

#line 2061
                            }

#line 2061
                            if(_S440)
                            {

#line 2061
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_55->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_55->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S489)) , _S441, float3(0.2800000011920929f) );

#line 2061
                            }
                            else
                            {

#line 2061
                                albedo_3 = _S441;

#line 2061
                            }

#line 2066
                            break;
                        }

#line 2055
                        texCoat_0 = texCoat_0 + 1U;

#line 2055
                    }

#line 2055
                    Parts_add_0(&st_2->parts_0, depth_6, cls_4, thr_1 * (_S480 - p_22) * (volAbs_0 * (float3(0.045000001788139343f)  * n_17 + albedo_3)), kernelContext_55);

#line 2071
                    if(!alive_0)
                    {

#line 2071
                        alive_0 = false;


                        break;
                    }

#line 2074
                    thr_1 = thr_1 * p_22;

#line 2021
                }

#line 2021
                org_2 = hit_1 + dir_4 * float3(9.9999997473787516e-05f) ;

#line 2021
                alive_0 = true;

#line 2079
                break;
            }

#line 2014
        }

#line 2082
        float3 _S491 = offsetRayT_0(hit_1, envCol_0, _S470);
        bool _S492 = depth_6 == 1U;

#line 2083
        if(_S492)
        {

#line 2083
            _S477 = st_2->gi_0;

#line 2083
        }
        else
        {

#line 2083
            _S477 = false;

#line 2083
        }

#line 2083
        if(_S477)
        {

            uint _S493 = restirBase_0(pixel_10, kernelContext_55->params_0[int(6)] & 1U);

#line 2086
            k_7 = 0U;
            for(;;)
            {

#line 2087
                if(k_7 < 3U)
                {
                }
                else
                {

#line 2087
                    break;
                }
                *(kernelContext_55->restir_0+(_S493 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_55->restir_0+(_S493 + 19U + k_7)) = envCol_0[k_7];

#line 2087
                k_7 = k_7 + 1U;

#line 2087
            }

#line 2092
            *(kernelContext_55->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2083
        }

#line 2083
        float3 _S494 = vertexNormal_0(i0_2, kernelContext_55);

#line 2083
        float3 _S495 = vertexNormal_0(i1_1, kernelContext_55);

#line 2083
        float3 _S496 = vertexNormal_0(i2_1, kernelContext_55);

#line 2083
        float3 _S497 = float3(b0_1) ;

#line 2100
        float3 nsObj_1 = _S497 * _S494 + float3(b1_2)  * _S495 + float3(b2_2)  * _S496;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2102
            thread InstXform_0 _S498 = _S458;

#line 2102
            NormalXform_0 _S499 = makeNormalXform_0(&_S498);

#line 2102
            thread NormalXform_0 _S500 = _S499;

#line 2102
            float3 _S501 = xformNormal_0(&_S500, _S494);

#line 2102
            thread NormalXform_0 _S502 = _S499;

#line 2102
            float3 _S503 = xformNormal_0(&_S502, _S495);

#line 2102
            thread NormalXform_0 _S504 = _S499;

#line 2102
            float3 _S505 = xformNormal_0(&_S504, _S496);

#line 2108
            float3 ns_3 = normalize(_S497 * _S501 + float3(b1_2)  * _S503 + float3(b2_2)  * _S505);
            if((dot(ns_3, nOut_0)) < 0.0f)
            {

#line 2109
                ns_2 = - ns_3;

#line 2109
            }
            else
            {

#line 2109
                ns_2 = ns_3;

#line 2109
            }

#line 2109
            p_22 = offsetRayT_0(shadingPointOffset_0(hit_1, _S461, _S464, _S467, _S501, _S503, _S505, b1_2, b2_2, envCol_0), envCol_0, _S470);

#line 2102
        }
        else
        {

#line 2102
            ns_2 = nOut_0;

#line 2102
            p_22 = _S491;

#line 2102
        }

#line 2114
        if(outside_1)
        {

#line 2114
            n_17 = ns_2;

#line 2114
        }
        else
        {

#line 2114
            n_17 = - ns_2;

#line 2114
        }


        uint _S506 = inst_5 + 2U;

#line 2117
        uint mi_2 = kernelContext_55->instances_0[_S506] * 48U;
        uint matFlags_0 = (as_type<uint>((kernelContext_55->materials_0[mi_2 + 35U])));
        float3 albedo_4 = float3(kernelContext_55->materials_0[mi_2], kernelContext_55->materials_0[mi_2 + 1U], kernelContext_55->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S507 = 8U * i0_2;
            uint _S508 = 8U * i1_1;
            uint _S509 = 8U * i2_1;

#line 2124
            albedo_3 = albedo_4 * (_S497 * float3(kernelContext_55->uvs_0[_S507 + 4U], kernelContext_55->uvs_0[_S507 + 5U], kernelContext_55->uvs_0[_S507 + 6U]) + float3(b1_2)  * float3(kernelContext_55->uvs_0[_S508 + 4U], kernelContext_55->uvs_0[_S508 + 5U], kernelContext_55->uvs_0[_S508 + 6U]) + float3(b2_2)  * float3(kernelContext_55->uvs_0[_S509 + 4U], kernelContext_55->uvs_0[_S509 + 5U], kernelContext_55->uvs_0[_S509 + 6U]));

#line 2120
        }
        else
        {

#line 2120
            albedo_3 = albedo_4;

#line 2120
        }

#line 2128
        uint texBase_0 = uint(kernelContext_55->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_55->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_55->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_55->materials_0[mi_2 + 13U]);

#line 2131
        float aniso_0;
        if(layeredBsdfCompiled_0)
        {

#line 2132
            aniso_0 = clamp(kernelContext_55->materials_0[mi_2 + 32U], 0.0f, 1.0f);

#line 2132
        }
        else
        {

#line 2132
            aniso_0 = 0.0f;

#line 2132
        }

#line 2132
        float anisoRot_0;
        if(layeredBsdfCompiled_0)
        {

#line 2133
            anisoRot_0 = kernelContext_55->materials_0[mi_2 + 33U];

#line 2133
        }
        else
        {

#line 2133
            anisoRot_0 = 0.0f;

#line 2133
        }
        if(layeredBsdfCompiled_0)
        {

#line 2134
            k_7 = uint(kernelContext_55->materials_0[mi_2 + 34U]);

#line 2134
        }
        else
        {

#line 2134
            k_7 = 0U;

#line 2134
        }
        if(layeredBsdfCompiled_0)
        {

#line 2135
            texCoat_0 = uint(kernelContext_55->materials_0[mi_2 + 36U]);

#line 2135
        }
        else
        {

#line 2135
            texCoat_0 = 0U;

#line 2135
        }

#line 2135
        uint texCoatRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2136
            texCoatRough_0 = uint(kernelContext_55->materials_0[mi_2 + 37U]);

#line 2136
        }
        else
        {

#line 2136
            texCoatRough_0 = 0U;

#line 2136
        }

#line 2136
        uint texSheenCol_0;
        if(layeredBsdfCompiled_0)
        {

#line 2137
            texSheenCol_0 = uint(kernelContext_55->materials_0[mi_2 + 38U]);

#line 2137
        }
        else
        {

#line 2137
            texSheenCol_0 = 0U;

#line 2137
        }

#line 2137
        uint texSheenRough_0;
        if(layeredBsdfCompiled_0)
        {

#line 2138
            texSheenRough_0 = uint(kernelContext_55->materials_0[mi_2 + 39U]);

#line 2138
        }
        else
        {

#line 2138
            texSheenRough_0 = 0U;

#line 2138
        }

#line 2138
        uint texTrans_0;
        if(transmissionCompiled_0)
        {

#line 2139
            texTrans_0 = uint(kernelContext_55->materials_0[mi_2 + 40U]);

#line 2139
        }
        else
        {

#line 2139
            texTrans_0 = 0U;

#line 2139
        }

#line 2139
        uint texSss_0;
        if(sssCompiled_0)
        {

#line 2140
            texSss_0 = uint(kernelContext_55->materials_0[mi_2 + 41U]);

#line 2140
        }
        else
        {

#line 2140
            texSss_0 = 0U;

#line 2140
        }

#line 2140
        uint texIrid_0;
        if(layeredBsdfCompiled_0)
        {

#line 2141
            texIrid_0 = uint(kernelContext_55->materials_0[mi_2 + 46U]);

#line 2141
        }
        else
        {

#line 2141
            texIrid_0 = 0U;

#line 2141
        }

#line 2141
        uint texIridThick_0;
        if(layeredBsdfCompiled_0)
        {

#line 2142
            texIridThick_0 = uint(kernelContext_55->materials_0[mi_2 + 47U]);

#line 2142
        }
        else
        {

#line 2142
            texIridThick_0 = 0U;

#line 2142
        }
        float2 _S510 = float2(1.0f) ;
        float3 _S511 = float3(1.0f) ;
        float3 _S512 = float3(1.0f, 0.5f, 1.0f);

#line 2145
        bool _S513;

#line 2156
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0) > 0U)
        {

#line 2156
            _S513 = true;

#line 2156
        }
        else
        {

#line 2156
            _S513 = aniso_0 > 9.9999997473787516e-05f;

#line 2156
        }

#line 2156
        bool _S514;

#line 2156
        bool _S515;

#line 2156
        bool _S516;

#line 2156
        bool _S517;

#line 2156
        bool _S518;

#line 2156
        bool _S519;

#line 2156
        bool _S520;

#line 2156
        bool _S521;

#line 2156
        bool _S522;

#line 2156
        bool useRwSss_0;

#line 2156
        bool _S523;

#line 2156
        bool hasUvTg_0;

#line 2156
        float texCoatMul_0;

#line 2156
        float texCoatRoughMul_0;

#line 2156
        float texSheenRoughMul_0;

#line 2156
        float texTransMul_0;

#line 2156
        float texSssMul_0;

#line 2156
        float texIridMul_0;

#line 2156
        float texIridThickVal_0;

#line 2156
        float3 albedo_5;

#line 2156
        float3 texEmission_0;

#line 2156
        float3 anisoTexVal_0;

#line 2156
        float3 texSheenColMul_0;

#line 2156
        float3 n_18;

#line 2156
        float3 uvTg_0;

#line 2156
        float2 texRM_0;

#line 2156
        if(_S513)
        {
            uint _S524 = 8U * i0_2;

#line 2158
            float2 uv0_2 = float2(kernelContext_55->uvs_0[_S524], kernelContext_55->uvs_0[_S524 + 1U]);
            uint _S525 = 8U * i1_1;
            uint _S526 = 8U * i2_1;
            float2 _S527 = float2(kernelContext_55->uvs_0[_S525], kernelContext_55->uvs_0[_S525 + 1U]) - uv0_2;

#line 2161
            float2 _S528 = float2(kernelContext_55->uvs_0[_S526], kernelContext_55->uvs_0[_S526 + 1U]) - uv0_2;

#line 2161
            float2 uv_5 = uv0_2 + float2(b1_2)  * _S527 + float2(b2_2)  * _S528;


            float _S529 = _S527.x;

#line 2164
            float _S530 = _S528.y;

#line 2164
            float _S531 = _S529 * _S530;

#line 2164
            float _S532 = _S527.y;

#line 2164
            float _S533 = _S528.x;

#line 2164
            float uvPerWorld_0 = sqrt(abs(_S531 - _S532 * _S533) / max(length(_S468), 9.99999968265522539e-21f));
            float _S534 = st_2->pathLen_0;

#line 2165
            float _S535 = pf_0(27U, kernelContext_55);

#line 2165
            float footprint_1 = _S534 * _S535 / max(abs(dot(nOut_0, dir_4)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_55->uvs_0[_S524 + 2U], kernelContext_55->uvs_0[_S524 + 3U]);

#line 2171
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_55->uvs_0[_S525 + 2U], kernelContext_55->uvs_0[_S525 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_55->uvs_0[_S526 + 2U], kernelContext_55->uvs_0[_S526 + 3U]) - u10_0);

#line 2169
                }
                else
                {

#line 2169
                    texRM_0 = uv_5;

#line 2169
                }

#line 2169
                float3 _S536 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_55);

#line 2169
                albedo_5 = albedo_3 * _S536;

#line 2166
            }
            else
            {

#line 2166
                albedo_5 = albedo_3;

#line 2166
            }

#line 2178
            if(texMR_0 > 0U)
            {

#line 2178
                float3 _S537 = sampleTexture_0(texMR_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2178
                texRM_0 = _S537.yz;

#line 2178
            }
            else
            {

#line 2178
                texRM_0 = _S510;

#line 2178
            }

            if(texEm_0 > 0U)
            {

#line 2180
                float3 _S538 = sampleTexture_0(texEm_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2180
                texEmission_0 = _S538;

#line 2180
            }
            else
            {

#line 2180
                texEmission_0 = _S511;

#line 2180
            }

            if(layeredBsdfCompiled_0)
            {

#line 2182
                _S514 = k_7 > 0U;

#line 2182
            }
            else
            {

#line 2182
                _S514 = false;

#line 2182
            }

#line 2182
            if(_S514)
            {

#line 2182
                float3 _S539 = sampleTexture_0(k_7 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2182
                anisoTexVal_0 = _S539;

#line 2182
            }
            else
            {

#line 2182
                anisoTexVal_0 = _S512;

#line 2182
            }

            if(layeredBsdfCompiled_0)
            {

#line 2184
                _S515 = texCoat_0 > 0U;

#line 2184
            }
            else
            {

#line 2184
                _S515 = false;

#line 2184
            }

#line 2184
            if(_S515)
            {

#line 2184
                float3 _S540 = sampleTexture_0(texCoat_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2184
                texCoatMul_0 = _S540.x;

#line 2184
            }
            else
            {

#line 2184
                texCoatMul_0 = 1.0f;

#line 2184
            }

            if(layeredBsdfCompiled_0)
            {

#line 2186
                _S516 = texCoatRough_0 > 0U;

#line 2186
            }
            else
            {

#line 2186
                _S516 = false;

#line 2186
            }

#line 2186
            if(_S516)
            {

#line 2186
                float3 _S541 = sampleTexture_0(texCoatRough_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2186
                texCoatRoughMul_0 = _S541.y;

#line 2186
            }
            else
            {

#line 2186
                texCoatRoughMul_0 = 1.0f;

#line 2186
            }

            if(layeredBsdfCompiled_0)
            {

#line 2188
                _S517 = texSheenCol_0 > 0U;

#line 2188
            }
            else
            {

#line 2188
                _S517 = false;

#line 2188
            }

#line 2188
            if(_S517)
            {

#line 2188
                float3 _S542 = sampleTexture_0(texSheenCol_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2188
                texSheenColMul_0 = _S542;

#line 2188
            }
            else
            {

#line 2188
                texSheenColMul_0 = _S511;

#line 2188
            }

            if(layeredBsdfCompiled_0)
            {

#line 2190
                _S518 = texSheenRough_0 > 0U;

#line 2190
            }
            else
            {

#line 2190
                _S518 = false;

#line 2190
            }

#line 2190
            if(_S518)
            {

#line 2190
                float3 _S543 = sampleTexture_0(texSheenRough_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2190
                texSheenRoughMul_0 = _S543.x;

#line 2190
            }
            else
            {

#line 2190
                texSheenRoughMul_0 = 1.0f;

#line 2190
            }

            if(transmissionCompiled_0)
            {

#line 2192
                _S519 = texTrans_0 > 0U;

#line 2192
            }
            else
            {

#line 2192
                _S519 = false;

#line 2192
            }

#line 2192
            if(_S519)
            {

#line 2192
                float3 _S544 = sampleTexture_0(texTrans_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2192
                texTransMul_0 = _S544.x;

#line 2192
            }
            else
            {

#line 2192
                texTransMul_0 = 1.0f;

#line 2192
            }

            if(sssCompiled_0)
            {

#line 2194
                _S520 = texSss_0 > 0U;

#line 2194
            }
            else
            {

#line 2194
                _S520 = false;

#line 2194
            }

#line 2194
            if(_S520)
            {

#line 2194
                float3 _S545 = sampleTexture_0(texSss_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2194
                texSssMul_0 = _S545.x;

#line 2194
            }
            else
            {

#line 2194
                texSssMul_0 = 1.0f;

#line 2194
            }

            if(layeredBsdfCompiled_0)
            {

#line 2196
                _S521 = texIrid_0 > 0U;

#line 2196
            }
            else
            {

#line 2196
                _S521 = false;

#line 2196
            }

#line 2196
            if(_S521)
            {

#line 2196
                float3 _S546 = sampleTexture_0(texIrid_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2196
                texIridMul_0 = _S546.x;

#line 2196
            }
            else
            {

#line 2196
                texIridMul_0 = 1.0f;

#line 2196
            }

            if(layeredBsdfCompiled_0)
            {

#line 2198
                _S522 = texIridThick_0 > 0U;

#line 2198
            }
            else
            {

#line 2198
                _S522 = false;

#line 2198
            }

#line 2198
            if(_S522)
            {

#line 2198
                float3 _S547 = sampleTexture_0(texIridThick_0 - 1U, uv_5, footprint_1, kernelContext_55);

#line 2198
                texIridThickVal_0 = _S547.y;

#line 2198
            }
            else
            {

#line 2198
                texIridThickVal_0 = 1.0f;

#line 2198
            }

            bool _S548 = texNm_1 > 0U;

#line 2200
            if(_S548)
            {

#line 2200
                useRwSss_0 = true;

#line 2200
            }
            else
            {

#line 2200
                if(layeredBsdfCompiled_0)
                {

#line 2200
                    useRwSss_0 = aniso_0 > 9.9999997473787516e-05f;

#line 2200
                }
                else
                {

#line 2200
                    useRwSss_0 = false;

#line 2200
                }

#line 2200
            }

#line 2200
            if(useRwSss_0)
            {

                float det_1 = _S531 - _S533 * _S532;

#line 2203
                float3 _S549 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S530)  - e2_1 * float3(_S532) ) / _S549;
                float3 dPdv_1 = (e2_1 * float3(_S529)  - e1_1 * float3(_S533) ) / _S549;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2207
                    _S523 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2207
                }
                else
                {

#line 2207
                    _S523 = false;

#line 2207
                }

#line 2207
                if(_S523)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S548)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2215
                            n_18 = - bt_2;

#line 2215
                        }
                        else
                        {

#line 2215
                            n_18 = bt_2;

#line 2215
                        }

#line 2215
                        float3 _S550 = sampleTexture_0(texNm_1 - 1U, uv_5, footprint_1, kernelContext_55);

                        float3 nt_1 = _S550 * float3(2.0f)  - float3(1.0f) ;
                        uint _S551 = mi_2 + 14U;

#line 2218
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_55->materials_0[_S551]))  * tg_3 + float3((nt_1.y * kernelContext_55->materials_0[_S551]))  * n_18 + float3(nt_1.z)  * ns_2);
                        if(outside_1)
                        {

#line 2219
                            uvTg_0 = ns_4;

#line 2219
                        }
                        else
                        {

#line 2219
                            uvTg_0 = - ns_4;

#line 2219
                        }

#line 2219
                        n_18 = uvTg_0;

#line 2212
                    }
                    else
                    {

#line 2212
                        n_18 = n_17;

#line 2212
                    }

#line 2212
                    hasUvTg_0 = true;

#line 2212
                    uvTg_0 = tg_3;

#line 2207
                }
                else
                {

#line 2207
                    n_18 = n_17;

#line 2207
                    hasUvTg_0 = false;

#line 2207
                    uvTg_0 = _S441;

#line 2207
                }

#line 2200
            }
            else
            {

#line 2200
                n_18 = n_17;

#line 2200
                hasUvTg_0 = false;

#line 2200
                uvTg_0 = _S441;

#line 2200
            }

#line 2156
        }
        else
        {

#line 2156
            n_18 = n_17;

#line 2156
            texEmission_0 = _S511;

#line 2156
            texRM_0 = _S510;

#line 2156
            texTransMul_0 = 1.0f;

#line 2156
            texSssMul_0 = 1.0f;

#line 2156
            hasUvTg_0 = false;

#line 2156
            uvTg_0 = _S441;

#line 2156
            anisoTexVal_0 = _S512;

#line 2156
            texCoatMul_0 = 1.0f;

#line 2156
            texCoatRoughMul_0 = 1.0f;

#line 2156
            texSheenColMul_0 = _S511;

#line 2156
            texSheenRoughMul_0 = 1.0f;

#line 2156
            texIridMul_0 = 1.0f;

#line 2156
            texIridThickVal_0 = 1.0f;

#line 2156
            albedo_5 = albedo_3;

#line 2156
        }

#line 2226
        float woN_0 = dot(n_18, wo_2);

#line 2226
        float3 n_19;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2227
            n_19 = normalize(n_18 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2227
        }
        else
        {

#line 2227
            n_19 = n_18;

#line 2227
        }


        float3 _S552 = float3(kernelContext_55->materials_0[mi_2 + 3U], kernelContext_55->materials_0[mi_2 + 4U], kernelContext_55->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2232
            uint _S553 = emitMask_0(_S454, kernelContext_55);

#line 2232
            uint _S554 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_55);

#line 2232
            _S514 = (_S553 & _S554) == 0U;

#line 2232
        }
        else
        {

#line 2232
            _S514 = false;

#line 2232
        }

#line 2232
        float3 le_1;

#line 2232
        if(_S514)
        {

#line 2232
            le_1 = _S441;

#line 2232
        }
        else
        {

#line 2232
            le_1 = _S552;

#line 2232
        }

#line 2232
        float3 _S555 = float3(0.0f) ;

#line 2232
        float dispersion_1;

#line 2232
        uint objMat_4;

        if(any(le_1 > _S555))
        {

            uint eb_0 = kernelContext_55->instances_0[_S455] & 16777215U;

            bool _S556 = eb_0 != 0U;

#line 2239
            if(_S556)
            {
                uint triIdx_1 = eb_0 - 1U + _S457;
                uint e_2 = triIdx_1 * 16U;

                float _S557 = max(abs(_S469), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S557, kernelContext_55->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2248
                        if(st_2->restir_1)
                        {

#line 2248
                            _S515 = _S492;

#line 2248
                        }
                        else
                        {

#line 2248
                            _S515 = false;

#line 2248
                        }

#line 2248
                        _S515 = !_S515;

#line 2248
                    }
                    else
                    {

#line 2248
                        _S515 = false;

#line 2248
                    }

#line 2248
                    if(_S515)
                    {

#line 2248
                        _S516 = kernelContext_55->params_0[int(111)] > 0U;

#line 2248
                    }
                    else
                    {

#line 2248
                        _S516 = false;

#line 2248
                    }

#line 2248
                    if(_S516)
                    {
                        if(_S557 > 9.9999997473787516e-06f)
                        {

#line 2250
                            _S517 = spHit_0 > 0.0f;

#line 2250
                        }
                        else
                        {

#line 2250
                            _S517 = false;

#line 2250
                        }

#line 2250
                        if(_S517)
                        {

#line 2250
                            float _S558 = lightTreePdf_0(triIdx_1, org_2, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_55);


                            float pl_2 = st_2->prevPTree_0 * _S558 * _S470 * _S470 / (max(kernelContext_55->emitters_0[e_2 + 12U], 1.00000000317107685e-30f) * _S557);
                            float den_1 = st_2->qPrev_0 * st_2->qPrev_0 + pl_2 * pl_2;
                            if(den_1 > 0.0f)
                            {

#line 2255
                                wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / den_1;

#line 2255
                            }
                            else
                            {

#line 2255
                                wB_0 = 1.0f;

#line 2255
                            }

#line 2250
                        }
                        else
                        {

#line 2250
                            wB_0 = 1.0f;

#line 2250
                        }

#line 2248
                    }
                    else
                    {

#line 2260
                        if(st_2->restir_1)
                        {

#line 2260
                            _S517 = _S492;

#line 2260
                        }
                        else
                        {

#line 2260
                            _S517 = false;

#line 2260
                        }

#line 2260
                        if(_S517)
                        {

#line 2260
                            wB_0 = 1.0f;

#line 2260
                        }
                        else
                        {

#line 2260
                            wB_0 = 1.0f - envPickP_0;

#line 2260
                        }

#line 2260
                        float pl_3 = wB_0 * kernelContext_55->emitters_0[e_2 + 13U] * _S470 * _S470 / (kernelContext_55->emitters_0[e_2 + 12U] * _S557);

#line 2260
                        wB_0 = st_2->qPrev_0 * st_2->qPrev_0 / (st_2->qPrev_0 * st_2->qPrev_0 + pl_3 * pl_3);

#line 2248
                    }

#line 2246
                }
                else
                {

#line 2246
                    wB_0 = 1.0f;

#line 2246
                }

#line 2236
                float _S559 = wB_0;

#line 2236
                wB_0 = spHit_0;

#line 2236
                dispersion_1 = _S559;


            }
            else
            {

#line 2239
                wB_0 = 1.0f;

#line 2239
                dispersion_1 = 1.0f;

#line 2239
            }

#line 2265
            float3 le_2 = le_1 * float3(wB_0) ;

            if(depth_6 >= 1U)
            {

#line 2267
                _S515 = (kernelContext_55->params_0[int(114)] & 4U) != 0U;

#line 2267
            }
            else
            {

#line 2267
                _S515 = false;

#line 2267
            }

#line 2267
            if(_S515)
            {

#line 2267
                _S516 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2267
            }
            else
            {

#line 2267
                _S516 = false;

#line 2267
            }

#line 2267
            if(_S516)
            {
                uint writeHalf_2 = ((kernelContext_55->params_0[int(114)] >> 1U) & 1U) ^ 1U;

#line 2269
                float _S560 = pf_0(115U, kernelContext_55);
                guideRecord_0(guideGrid_1, writeHalf_2, org_2, dir_4, _S560, lum_0(le_2));

#line 2267
            }

#line 2273
            float3 emitContrib_0 = thr_1 * le_2 * float3(dispersion_1) ;

#line 2273
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, emitContrib_0, kernelContext_55);

            if(alive_0)
            {
                if(_S556)
                {

#line 2277
                    objMat_4 = emitterLightGroup_0(kernelContext_55->emitters_0[(eb_0 - 1U + _S457) * 16U + 15U]);

#line 2277
                }
                else
                {

#line 2277
                    objMat_4 = 0U;

#line 2277
                }

#line 2277
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_55);

#line 2275
            }

#line 2280
            if(_S492)
            {

#line 2280
                _S517 = st_2->gi_0;

#line 2280
            }
            else
            {

#line 2280
                _S517 = false;

#line 2280
            }

#line 2280
            if(_S517)
            {


                uint _S561 = restirScratch_0(pixel_10) + 18U;

#line 2284
                objMat_4 = 0U;
                for(;;)
                {

#line 2285
                    if(objMat_4 < 3U)
                    {
                    }
                    else
                    {

#line 2285
                        break;
                    }

#line 2286
                    float device* _S562 = kernelContext_55->restir_0+(_S561 + objMat_4);

#line 2286
                    *_S562 = *_S562 + emitContrib_0[objMat_4];

#line 2285
                    objMat_4 = objMat_4 + 1U;

#line 2285
                }

#line 2280
            }

#line 2234
        }

#line 2289
        float metallic_3 = kernelContext_55->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_55->materials_0[mi_2 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2291
            wB_0 = clamp(kernelContext_55->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2291
        }
        else
        {

#line 2291
            wB_0 = 0.0f;

#line 2291
        }
        float ior_3 = kernelContext_55->materials_0[mi_2 + 9U];
        if(transmissionCompiled_0)
        {

#line 2293
            dispersion_1 = kernelContext_55->materials_0[mi_2 + 21U];

#line 2293
        }
        else
        {

#line 2293
            dispersion_1 = 0.0f;

#line 2293
        }
        if(transmissionCompiled_0)
        {

#line 2294
            _S515 = dispersion_1 > 0.0f;

#line 2294
        }
        else
        {

#line 2294
            _S515 = false;

#line 2294
        }

#line 2294
        if(_S515)
        {

#line 2294
            _S516 = wB_0 > 0.0f;

#line 2294
        }
        else
        {

#line 2294
            _S516 = false;

#line 2294
        }

#line 2294
        float ior_4;

#line 2294
        float lambda_2;

#line 2294
        float3 thr_2;

#line 2294
        if(_S516)
        {

#line 2300
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_55->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
                float3 thr_3 = thr_1 * spectralWeight_0(lambda_3);

#line 2305
                ior_4 = lambda_3;

#line 2305
                thr_2 = thr_3;

#line 2300
            }
            else
            {

#line 2300
                ior_4 = lambda_1;

#line 2300
                thr_2 = thr_1;

#line 2300
            }

#line 1918
            float _S563 = ior_4;

#line 1918
            ior_4 = dispersiveIor_0(ior_3, dispersion_1, ior_4);

#line 1918
            lambda_2 = _S563;

#line 2294
        }
        else
        {

#line 2294
            ior_4 = ior_3;

#line 2294
            lambda_2 = lambda_1;

#line 2294
            thr_2 = thr_1;

#line 2294
        }

#line 2311
        if(_S492)
        {

#line 2311
            _S517 = st_2->gi_0;

#line 2311
        }
        else
        {

#line 2311
            _S517 = false;

#line 2311
        }

#line 2311
        if(_S517)
        {

#line 2311
            _S518 = wB_0 > 0.0f;

#line 2311
        }
        else
        {

#line 2311
            _S518 = false;

#line 2311
        }

#line 2311
        if(_S518)
        {

#line 2312
            *(kernelContext_55->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2311
        }

        float _S564 = max(rough_1 * rough_1, 0.0010000000474974513f);

#line 2313
        float eta_3;
        if(outside_1)
        {

#line 2314
            eta_3 = ior_4;

#line 2314
        }
        else
        {

#line 2314
            eta_3 = 1.0f / ior_4;

#line 2314
        }

#line 2314
        float sss_0;

        if(sssCompiled_0)
        {

#line 2316
            sss_0 = clamp(kernelContext_55->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

#line 2316
        }
        else
        {

#line 2316
            sss_0 = 0.0f;

#line 2316
        }

#line 2316
        float3 sssRad_1;
        if(sssCompiled_0)
        {

#line 2317
            sssRad_1 = float3(kernelContext_55->materials_0[mi_2 + 25U], kernelContext_55->materials_0[mi_2 + 26U], kernelContext_55->materials_0[mi_2 + 27U]);

#line 2317
        }
        else
        {

#line 2317
            sssRad_1 = _S441;

#line 2317
        }
        float _S565 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));
        if(sssCompiled_0)
        {

#line 2319
            _S519 = outside_1;

#line 2319
        }
        else
        {

#line 2319
            _S519 = false;

#line 2319
        }

#line 2319
        if(_S519)
        {

#line 2319
            _S520 = sss_0 > 0.0010000000474974513f;

#line 2319
        }
        else
        {

#line 2319
            _S520 = false;

#line 2319
        }

#line 2319
        if(_S520)
        {

#line 2319
            _S521 = _S565 > 9.9999997473787516e-06f;

#line 2319
        }
        else
        {

#line 2319
            _S521 = false;

#line 2319
        }

#line 2319
        if(_S521)
        {

#line 2319
            _S522 = metallic_3 < 0.99900001287460327f;

#line 2319
        }
        else
        {

#line 2319
            _S522 = false;

#line 2319
        }

#line 2319
        if(_S522)
        {

#line 2319
            useRwSss_0 = wB_0 < 0.99900001287460327f;

#line 2319
        }
        else
        {

#line 2319
            useRwSss_0 = false;

#line 2319
        }

#line 2319
        float sssEff_0;
        if(useRwSss_0)
        {

#line 2320
            sssEff_0 = clamp(sss_0, 0.0f, 1.0f);

#line 2320
        }
        else
        {

#line 2320
            sssEff_0 = 0.0f;

#line 2320
        }

        thread float3 T_2;

#line 2322
        thread float3 B_2;


        if(layeredBsdfCompiled_0)
        {

#line 2325
            _S523 = aniso_0 > 9.9999997473787516e-05f;

#line 2325
        }
        else
        {

#line 2325
            _S523 = false;

#line 2325
        }

#line 2325
        float alphaX_1;

#line 2325
        float2 qLobe_0;

#line 2325
        if(_S523)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_19 * float3(dot(n_19, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S566 = normalize(tg_4);

#line 2332
                    T_2 = _S566;
                    B_2 = cross(n_19, _S566);

#line 2330
                }
                else
                {

#line 2337
                    basis_0(n_19, &T_2, &B_2);

#line 2330
                }

#line 2327
            }
            else
            {

#line 2342
                basis_0(n_19, &T_2, &B_2);

#line 2327
            }

#line 2344
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S567 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S568 = mapDir_1.x;

#line 2354
                    float _S569 = mapDir_1.y;

#line 2354
                    qLobe_0 = float2(cs_1 * _S568 - sn_0 * _S569, sn_0 * _S568 + cs_1 * _S569);

#line 2351
                }
                else
                {

#line 2351
                    qLobe_0 = _S567;

#line 2351
                }

#line 2351
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2347
            }
            else
            {

#line 2347
                qLobe_0 = _S567;

#line 2347
                alphaX_1 = aniso_0;

#line 2347
            }

#line 2358
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_19, tRot_0);

#line 2360
            alphaX_1 = max(mix(_S564, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2325
        }
        else
        {

#line 2366
            basis_0(n_19, &T_2, &B_2);

#line 2366
            alphaX_1 = _S564;

#line 2325
        }

#line 2368
        float _S570 = max(dot(wo_2, n_19), 9.9999997473787516e-05f);

#line 2368
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S570);
        float fSel_1 = fresnelDielectric_0(_S570, ior_4);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_3;
        (&surf_3)->alpha_5 = _S564;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S564;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_2 = ior_4;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S564 * _S564));

#line 2380
        bool _S571;
        if(kernelContext_55->params_0[int(29)] != 0U)
        {

#line 2381
            _S571 = wB_0 < 1.0f;

#line 2381
        }
        else
        {

#line 2381
            _S571 = false;

#line 2381
        }

#line 2381
        float _S572;
        if(_S571)
        {

#line 2382
            float _S573 = ggxAlbedo_0(_S570, alphaEff_0, kernelContext_55);

#line 2382
            _S572 = fSel_1 * _S573;

#line 2382
        }
        else
        {

#line 2382
            _S572 = fSel_1;

#line 2382
        }

#line 2381
        (&surf_3)->fSelEval_0 = _S572;

#line 2386
        (&surf_3)->tComp_0 = 1.0f;

#line 2386
        bool _S574;
        if(transmissionCompiled_0)
        {

#line 2387
            _S574 = kernelContext_55->params_0[int(29)] != 0U;

#line 2387
        }
        else
        {

#line 2387
            _S574 = false;

#line 2387
        }

#line 2387
        bool _S575;

#line 2387
        if(_S574)
        {

#line 2387
            _S575 = wB_0 > 0.0f;

#line 2387
        }
        else
        {

#line 2387
            _S575 = false;

#line 2387
        }

#line 2387
        bool _S576;

#line 2387
        if(_S575)
        {

#line 2387
            _S576 = rough_1 > 0.0f;

#line 2387
        }
        else
        {

#line 2387
            _S576 = false;

#line 2387
        }

#line 2387
        if(_S576)
        {

#line 2387
            float _S577 = dielectricAlbedo_0(_S570, rough_1, ior_4, outside_1, kernelContext_55);
            (&surf_3)->tComp_0 = 1.0f / max(_S577, 0.10000000149011612f);

#line 2387
        }

#line 2387
        bool _S578;

#line 2387
        bool _S579;

#line 2387
        bool _S580;

#line 2387
        float coatF_0;

#line 2387
        float metallic_4;

#line 2387
        float transmission_2;

#line 2387
        float pSssBranch_0;

#line 2387
        float fSel_2;

#line 2387
        float3 p_23;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2393
                coatF_0 = clamp(kernelContext_55->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

#line 2393
            }
            else
            {

#line 2393
                coatF_0 = 0.0f;

#line 2393
            }

#line 2393
            (&surf_3)->coat_0 = coatF_0;
            float coatR_0 = clamp(kernelContext_55->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S570, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_55->params_0[int(29)] != 0U)
            {

#line 2398
                _S578 = ((&surf_3)->coat_0) > 0.0f;

#line 2398
            }
            else
            {

#line 2398
                _S578 = false;

#line 2398
            }
            if(_S578)
            {

#line 2399
                float _S581 = ggxAlbedo_0(_S570, (&surf_3)->coatAlpha_0, kernelContext_55);

#line 2399
                metallic_4 = (&surf_3)->coatP_0 * _S581;

#line 2399
            }
            else
            {

#line 2399
                metallic_4 = (&surf_3)->coatP_0;

#line 2399
            }

#line 2398
            (&surf_3)->coatAtten_0 = metallic_4;


            if(outside_1)
            {

#line 2401
                p_23 = float3(kernelContext_55->materials_0[mi_2 + 18U], kernelContext_55->materials_0[mi_2 + 19U], kernelContext_55->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2401
            }
            else
            {

#line 2401
                p_23 = _S441;

#line 2401
            }

#line 2401
            (&surf_3)->sheenColor_0 = p_23;
            float _S582 = max(p_23.x, max(p_23.y, p_23.z));
            float _S583 = max(kernelContext_55->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S583 * _S583;
            if(_S582 > 0.0f)
            {

#line 2405
                float _S584 = sheenAlbedo_0(_S570, _S583, kernelContext_55);

#line 2405
                transmission_2 = _S582 * _S584;

#line 2405
            }
            else
            {

#line 2405
                transmission_2 = 0.0f;

#line 2405
            }

#line 2405
            (&surf_3)->sheenP_0 = transmission_2;
            if(outside_1)
            {

#line 2406
                pSssBranch_0 = clamp(kernelContext_55->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

#line 2406
            }
            else
            {

#line 2406
                pSssBranch_0 = 0.0f;

#line 2406
            }

#line 2406
            (&surf_3)->iridescence_0 = pSssBranch_0;
            (&surf_3)->iridescenceIor_0 = max(kernelContext_55->materials_0[mi_2 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_55->materials_0[mi_2 + 44U], kernelContext_55->materials_0[mi_2 + 45U], texIridThickVal_0);
            if(pSssBranch_0 > 0.0f)
            {

#line 2409
                _S579 = metallic_3 < 1.0f;

#line 2409
            }
            else
            {

#line 2409
                _S579 = false;

#line 2409
            }

#line 2409
            if(_S579)
            {

#line 2409
                _S580 = wB_0 < 1.0f;

#line 2409
            }
            else
            {

#line 2409
                _S580 = false;

#line 2409
            }

#line 2409
            if(_S580)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S570, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_5);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_55->params_0[int(29)] != 0U)
                {

#line 2415
                    float _S585 = ggxAlbedo_0(_S570, alphaEff_0, kernelContext_55);

#line 2415
                    fSel_2 = fSel_3 * _S585;

#line 2415
                }
                else
                {

#line 2415
                    fSel_2 = fSel_3;

#line 2415
                }

#line 2415
                (&surf_3)->fSelEval_0 = fSel_2;

#line 2415
                fSel_2 = fSel_3;

#line 2409
            }
            else
            {

#line 2409
                fSel_2 = fSel_1;

#line 2409
            }

#line 2409
            coatF_0 = coatF_1;

#line 2390
        }
        else
        {

#line 2420
            (&surf_3)->coat_0 = 0.0f;
            (&surf_3)->coatAlpha_0 = 1.0f;
            (&surf_3)->coatP_0 = 0.0f;
            (&surf_3)->coatAtten_0 = 0.0f;
            (&surf_3)->sheenColor_0 = _S441;
            (&surf_3)->sheenAlpha_0 = 1.0f;
            (&surf_3)->sheenP_0 = 0.0f;
            (&surf_3)->iridescence_0 = 0.0f;
            (&surf_3)->iridescenceIor_0 = 1.2999999523162842f;
            (&surf_3)->iridescenceThickness_0 = 0.0f;

#line 2429
            fSel_2 = fSel_1;

#line 2429
            coatF_0 = 0.039999999105930328f;

#line 2390
        }

#line 2437
        if(sssCompiled_0)
        {

#line 2437
            _S578 = sssEff_0 > 0.0f;

#line 2437
        }
        else
        {

#line 2437
            _S578 = false;

#line 2437
        }

#line 2437
        float diffSurfaceShare_0;

#line 2437
        float neeSurfaceScale_0;

#line 2437
        float fSel_4;

#line 2437
        float3 n_20;

#line 2437
        float3 woL_8;

#line 2437
        float3 ng_2;

#line 2437
        float3 hit_2;

#line 2437
        float3 thr_4;

#line 2437
        float3 albedo_6;

#line 2437
        if(_S578)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_3) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S586 = Rng_next_0(&rng_6);

#line 2441
            if(_S586 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2443
                thread float3 ngExit_1;

#line 2443
                thread float3 nExit_1;

#line 2443
                thread float3 rwThr_1;

#line 2443
                bool _S587 = randomWalkSss_0(_S454, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_55);
                if(!_S587)
                {

#line 2444
                    lambda_1 = lambda_2;

#line 2444
                    alive_0 = false;

#line 2444
                    thr_1 = thr_2;
                    break;
                }


                float3 _S588 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S589 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2457
                (&surf_3)->albedo_2 = _S511;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S441;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2467
                metallic_4 = 0.0f;

#line 2467
                transmission_2 = 0.0f;

#line 2467
                p_23 = _S588;

#line 2467
                n_20 = nExit_1;

#line 2467
                woL_8 = _S589;

#line 2467
                pSssBranch_0 = 0.0f;

#line 2467
                diffSurfaceShare_0 = 1.0f;

#line 2467
                neeSurfaceScale_0 = 1.0f;

#line 2467
                ng_2 = ngExit_1;

#line 2467
                hit_2 = pExit_1;

#line 2467
                fSel_4 = 0.0f;

#line 2467
                thr_4 = thr_5;

#line 2467
                albedo_6 = _S511;

#line 2441
            }
            else
            {

#line 2472
                float _S590 = 1.0f - sssEff_0;
                float _S591 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2473
                metallic_4 = metallic_3;

#line 2473
                transmission_2 = wB_0;

#line 2473
                p_23 = p_22;

#line 2473
                n_20 = n_19;

#line 2473
                woL_8 = woL_7;

#line 2473
                pSssBranch_0 = pSssBranch_1;

#line 2473
                diffSurfaceShare_0 = _S590;

#line 2473
                neeSurfaceScale_0 = _S591;

#line 2473
                ng_2 = envCol_0;

#line 2473
                hit_2 = hit_1;

#line 2473
                fSel_4 = fSel_2;

#line 2473
                thr_4 = thr_2;

#line 2473
                albedo_6 = albedo_5;

#line 2441
            }

#line 2437
        }
        else
        {

#line 2437
            metallic_4 = metallic_3;

#line 2437
            transmission_2 = wB_0;

#line 2437
            p_23 = p_22;

#line 2437
            n_20 = n_19;

#line 2437
            woL_8 = woL_7;

#line 2437
            pSssBranch_0 = 0.0f;

#line 2437
            diffSurfaceShare_0 = 1.0f;

#line 2437
            neeSurfaceScale_0 = 1.0f;

#line 2437
            ng_2 = envCol_0;

#line 2437
            hit_2 = hit_1;

#line 2437
            fSel_4 = fSel_2;

#line 2437
            thr_4 = thr_2;

#line 2437
            albedo_6 = albedo_5;

#line 2437
        }

#line 2479
        if(nrcCompiled_0)
        {

#line 2479
            _S579 = kernelContext_55->params_0[int(44)] != 0U;

#line 2479
        }
        else
        {

#line 2479
            _S579 = false;

#line 2479
        }

#line 2479
        if(_S579)
        {

#line 2479
            _S580 = _S492;

#line 2479
        }
        else
        {

#line 2479
            _S580 = false;

#line 2479
        }

#line 2479
        bool _S592;

#line 2479
        if(_S580)
        {

#line 2479
            _S592 = cls_4 == 0U;

#line 2479
        }
        else
        {

#line 2479
            _S592 = false;

#line 2479
        }

#line 2479
        bool _S593;

#line 2479
        if(_S592)
        {

#line 2479
            _S593 = !st_2->gi_0;

#line 2479
        }
        else
        {

#line 2479
            _S593 = false;

#line 2479
        }

#line 2479
        bool _S594;

#line 2479
        if(_S593)
        {

#line 2479
            bool _S595 = nrcFallback_0(pixel_10, kernelContext_55);

#line 2479
            _S594 = !_S595;

#line 2479
        }
        else
        {

#line 2479
            _S594 = false;

#line 2479
        }

#line 2479
        bool _S596;
        if(_S594)
        {

#line 2480
            _S596 = metallic_4 == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S596 = false;

#line 2480
        }

#line 2480
        bool _S597;

#line 2480
        if(_S596)
        {

#line 2480
            _S597 = transmission_2 == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S597 = false;

#line 2480
        }

#line 2480
        bool _S598;

#line 2480
        if(_S597)
        {

#line 2480
            _S598 = ((&surf_3)->coat_0) == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S598 = false;

#line 2480
        }

#line 2480
        bool _S599;

#line 2480
        if(_S598)
        {

#line 2480
            _S599 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2480
        }
        else
        {

#line 2480
            _S599 = false;

#line 2480
        }

#line 2480
        bool nrcCut_0;

#line 2480
        if(_S599)
        {

#line 2480
            nrcCut_0 = sssEff_0 <= 0.0099999997764825821f;

#line 2480
        }
        else
        {

#line 2480
            nrcCut_0 = false;

#line 2480
        }

#line 2480
        bool _S600;

#line 2486
        if(restirCompiled_0)
        {

#line 2486
            _S600 = _S456;

#line 2486
        }
        else
        {

#line 2486
            _S600 = false;

#line 2486
        }

#line 2486
        bool _S601;

#line 2486
        if(_S600)
        {

#line 2486
            _S601 = kernelContext_55->params_0[int(36)] != 0U;

#line 2486
        }
        else
        {

#line 2486
            _S601 = false;

#line 2486
        }

#line 2486
        bool _S602;

#line 2486
        bool _S603;

#line 2486
        bool _S604;

#line 2486
        bool suits_0;

#line 2486
        bool _S605;

#line 2486
        bool reDI_0;

#line 2486
        bool _S606;

#line 2486
        bool hasGuideCell_0;

#line 2486
        float camDepth_0;

#line 2486
        if(_S601)
        {
            uint objMat_5 = packObjMat_0(_S454 + 1U, kernelContext_55->instances_0[_S506] + 1U);

#line 2488
            float _S607 = pf_0(11U, kernelContext_55);

#line 2488
            float _S608 = pf_0(15U, kernelContext_55);

#line 2488
            float _S609 = pf_0(19U, kernelContext_55);
            float3 camOrg_0 = float3(_S607, _S608, _S609);

#line 2489
            float _S610 = pf_0(10U, kernelContext_55);

#line 2489
            float _S611 = pf_0(14U, kernelContext_55);

#line 2489
            float _S612 = pf_0(18U, kernelContext_55);

            float _S613 = max(dot(p_23 - camOrg_0, - float3(_S610, _S611, _S612)), 0.0f);

#line 2491
            float _S614 = pf_0(3U, kernelContext_55);
            if(_S614 == 0.0f)
            {

#line 2492
                _S602 = transmission_2 == 0.0f;

#line 2492
            }
            else
            {

#line 2492
                _S602 = false;

#line 2492
            }

#line 2492
            if(_S602)
            {

#line 2492
                _S603 = sssEff_0 <= 0.0099999997764825821f;

#line 2492
            }
            else
            {

#line 2492
                _S603 = false;

#line 2492
            }

#line 2492
            if(_S603)
            {

#line 2492
                _S604 = ((&surf_3)->alpha_5) >= 0.15000000596046448f;

#line 2492
            }
            else
            {

#line 2492
                _S604 = false;

#line 2492
            }
            if(_S604)
            {

#line 2493
                if(((&surf_3)->coat_0) == 0.0f)
                {

#line 2493
                    suits_0 = true;

#line 2493
                }
                else
                {

#line 2493
                    suits_0 = ((&surf_3)->coatAlpha_0) >= 0.15000000596046448f;

#line 2493
                }

#line 2493
            }
            else
            {

#line 2493
                suits_0 = false;

#line 2493
            }
            if(suits_0)
            {

#line 2494
                _S605 = (kernelContext_55->params_0[int(36)] & 1U) != 0U;

#line 2494
            }
            else
            {

#line 2494
                _S605 = false;

#line 2494
            }

#line 2494
            if(_S605)
            {

#line 2494
                reDI_0 = emitterCount_1 > 0U;

#line 2494
            }
            else
            {

#line 2494
                reDI_0 = false;

#line 2494
            }

            if(suits_0)
            {

#line 2496
                _S606 = (kernelContext_55->params_0[int(36)] & 2U) != 0U;

#line 2496
            }
            else
            {

#line 2496
                _S606 = false;

#line 2496
            }

#line 2496
            if(_S606)
            {

#line 2496
                hasGuideCell_0 = !alive_0;

#line 2496
            }
            else
            {

#line 2496
                hasGuideCell_0 = false;

#line 2496
            }
            st_2->restir_1 = reDI_0;
            st_2->gi_0 = hasGuideCell_0;
            if(suits_0)
            {

#line 2499
                restirGbuffer_0(pixel_10, p_23, n_20, _S613, (&surf_3)->alpha_5, objMat_5, kernelContext_55);


                if(hasGuideCell_0)
                {

#line 2502
                    thread Surface_0 _S615 = surf_3;

#line 2502
                    restirGIPrepare_0(pixel_10, objMat_5, p_23, n_20, _S613, &_S615, T_2, B_2, woL_8, &rng_6, kernelContext_55);

#line 2502
                }

#line 2499
            }
            else
            {

#line 2499
                restirClear_0(pixel_10, kernelContext_55);

#line 2499
            }

#line 2499
            objMat_4 = objMat_5;

#line 2499
            camDepth_0 = _S613;

#line 2486
        }
        else
        {

#line 2486
            reDI_0 = false;

#line 2486
            objMat_4 = 0U;

#line 2486
            camDepth_0 = 0.0f;

#line 2486
        }

#line 2509
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_55->params_0[int(43)] * 1759714724U);

#line 2509
        uint _S616 = recvMask_0(_S454, kernelContext_55);


        thread uint gCellBase_0 = 0U;
        thread float gTotalW_0 = 0.0f;


        if((kernelContext_55->params_0[int(114)] & 1U) != 0U)
        {

#line 2516
            if(sssCompiled_0)
            {

#line 2516
                _S602 = pSssBranch_0 > 0.0f;

#line 2516
            }
            else
            {

#line 2516
                _S602 = false;

#line 2516
            }

#line 2516
            _S602 = !_S602;

#line 2516
        }
        else
        {

#line 2516
            _S602 = false;

#line 2516
        }
        if(_S602)
        {

#line 2517
            _S603 = metallic_4 < 0.80000001192092896f;

#line 2517
        }
        else
        {

#line 2517
            _S603 = false;

#line 2517
        }
        if(_S603)
        {

#line 2518
            _S604 = transmission_2 < 0.5f;

#line 2518
        }
        else
        {

#line 2518
            _S604 = false;

#line 2518
        }
        if(_S604)
        {

#line 2519
            suits_0 = rough_1 > 0.25f;

#line 2519
        }
        else
        {

#line 2519
            suits_0 = false;

#line 2519
        }
        if(suits_0)
        {

#line 2520
            _S605 = ((&surf_3)->coat_0) == 0.0f;

#line 2520
        }
        else
        {

#line 2520
            _S605 = false;

#line 2520
        }
        if(_S605)
        {

#line 2521
            _S606 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2521
        }
        else
        {

#line 2521
            _S606 = false;

#line 2521
        }

#line 2515
        if(_S606)
        {

#line 2523
            uint readHalf_1 = (kernelContext_55->params_0[int(114)] >> 1U) & 1U;

#line 2523
            float _S617 = pf_0(115U, kernelContext_55);
            bool _S618 = guideLookup_0(guideGrid_1, readHalf_1, p_23, _S617, &gCellBase_0, &gTotalW_0);

#line 2524
            hasGuideCell_0 = _S618;

#line 2515
        }
        else
        {

#line 2515
            hasGuideCell_0 = false;

#line 2515
        }

#line 2515
        bool _S619;

#line 2527
        if(!alive_0)
        {

#line 2527
            _S619 = !reDI_0;

#line 2527
        }
        else
        {

#line 2527
            _S619 = false;

#line 2527
        }

#line 2527
        bool _S620;

#line 2527
        bool guidedUsed_0;

#line 2527
        bool refracted_0;

#line 2527
        bool _S621;

#line 2527
        bool ok_0;

#line 2527
        bool ok_1;

#line 2527
        bool refracted_1;

#line 2527
        bool haveShadow_0;

#line 2527
        float qFinal_0;

#line 2527
        float us_0;

#line 2527
        float g1_0;

#line 2527
        float pTree_0;

#line 2527
        float pEnvCat_0;

#line 2527
        uint lobeCls_0;

#line 2527
        uint lobeCls_1;

#line 2527
        uint cls_5;

#line 2527
        float3 wiL_7;

#line 2527
        float3 w_11;

#line 2527
        float3 wiL_8;

#line 2527
        float3 w_12;

#line 2527
        float3 sDir_0;

#line 2527
        if(_S619)
        {


            uint treeNodes_1 = kernelContext_55->params_0[int(111)];
            uint distantCount_0 = kernelContext_55->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_20);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 2535
                _S620 = transmission_2 > 0.0f;

#line 2535
            }
            else
            {

#line 2535
                _S620 = false;

#line 2535
            }

#line 2535
            if(_S620)
            {

#line 2535
                guidedUsed_0 = metallic_4 < 1.0f;

#line 2535
            }
            else
            {

#line 2535
                guidedUsed_0 = false;

#line 2535
            }

#line 2535
            if(guidedUsed_0)
            {

#line 2535
                refracted_0 = _S564 >= 0.0020000000949949026f;

#line 2535
            }
            else
            {

#line 2535
                refracted_0 = false;

#line 2535
            }
            uint treeBase_3 = 2U * emitterCount_1;

            if(treeNodes_1 > 0U)
            {

#line 2538
                float _S622 = lightTreeImportance_0(treeBase_3, 0U, p_23, nTree_0, refracted_0, kernelContext_55);

#line 2538
                qFinal_0 = _S622;

#line 2538
            }
            else
            {

#line 2538
                qFinal_0 = 0.0f;

#line 2538
            }

            if(distantCount_0 > 0U)
            {

#line 2540
                lobeCls_0 = 0U;

#line 2540
                us_0 = 0.0f;

                for(;;)
                {

#line 2542
                    if(lobeCls_0 < _S446)
                    {
                    }
                    else
                    {

#line 2542
                        break;
                    }
                    uint o_10 = lobeCls_0 * 20U;
                    if(kernelContext_55->lights_0[o_10] != 1U)
                    {

#line 2545
                        _S621 = true;

#line 2545
                    }
                    else
                    {

#line 2545
                        _S621 = (kernelContext_55->lights_0[o_10 + 14U] & _S616) == 0U;

#line 2545
                    }

#line 2545
                    if(_S621)
                    {

#line 2546
                        lobeCls_0 = lobeCls_0 + 1U;

#line 2542
                        continue;
                    }



                    float3 col_0 = float3((as_type<float>((kernelContext_55->lights_0[o_10 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_10 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[o_10 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_10 + 7U])))));
                    if(refracted_0)
                    {

#line 2549
                        g1_0 = max(abs(dot(n_20, dWi_0)), 0.10000000149011612f);

#line 2549
                    }
                    else
                    {

#line 2549
                        g1_0 = max(dot(n_20, dWi_0), 0.0f);

#line 2549
                    }

#line 2549
                    us_0 = us_0 + lum_0(col_0) * g1_0;

#line 2542
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2542
                }

#line 2540
            }
            else
            {

#line 2540
                us_0 = 0.0f;

#line 2540
            }

#line 2553
            if(hasEnv_0)
            {

#line 2553
                float _S623 = pf_0(112U, kernelContext_55);

#line 2553
                g1_0 = max(_S623, 9.9999997473787516e-05f);

#line 2553
            }
            else
            {

#line 2553
                g1_0 = 0.0f;

#line 2553
            }

            float wSum_0 = qFinal_0 + us_0 + g1_0;



            bool _S624 = wSum_0 > 0.0f;

#line 2559
            float pDistant_0;

#line 2559
            if(_S624)
            {
                float pTree_1 = qFinal_0 / wSum_0;
                float pDistant_1 = us_0 / wSum_0;
                float pEnvCat_1 = g1_0 / wSum_0;

                bool _S625 = qFinal_0 > 0.0f;

#line 2565
                if(_S625)
                {

#line 2565
                    lobeCls_0 = 1U;

#line 2565
                }
                else
                {

#line 2565
                    lobeCls_0 = 0U;

#line 2565
                }

#line 2565
                bool _S626 = us_0 > 0.0f;

#line 2565
                if(_S626)
                {

#line 2565
                    lobeCls_1 = 1U;

#line 2565
                }
                else
                {

#line 2565
                    lobeCls_1 = 0U;

#line 2565
                }

#line 2565
                uint _S627 = lobeCls_0 + lobeCls_1;

#line 2565
                bool _S628 = g1_0 > 0.0f;

#line 2565
                if(_S628)
                {

#line 2565
                    cls_5 = 1U;

#line 2565
                }
                else
                {

#line 2565
                    cls_5 = 0U;

#line 2565
                }

#line 2565
                uint nActive_0 = _S627 + cls_5;
                if(nActive_0 > 1U)
                {

                    float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                    if(_S625)
                    {

#line 2570
                        pTree_0 = 0.15000000596046448f + freeMass_0 * pTree_1;

#line 2570
                    }
                    else
                    {

#line 2570
                        pTree_0 = 0.0f;

#line 2570
                    }
                    if(_S626)
                    {

#line 2571
                        pEnvCat_0 = 0.15000000596046448f + freeMass_0 * pDistant_1;

#line 2571
                    }
                    else
                    {

#line 2571
                        pEnvCat_0 = 0.0f;

#line 2571
                    }
                    if(_S628)
                    {

#line 2572
                        pDistant_0 = 0.15000000596046448f + freeMass_0 * pEnvCat_1;

#line 2572
                    }
                    else
                    {

#line 2572
                        pDistant_0 = 0.0f;

#line 2572
                    }

#line 2571
                    float _S629 = pEnvCat_0;

#line 2571
                    pEnvCat_0 = pDistant_0;

#line 2571
                    pDistant_0 = _S629;

#line 2566
                }
                else
                {

#line 2566
                    pTree_0 = pTree_1;

#line 2566
                    pEnvCat_0 = pEnvCat_1;

#line 2566
                    pDistant_0 = pDistant_1;

#line 2566
                }

#line 2559
            }
            else
            {

#line 2559
                pTree_0 = 0.0f;

#line 2559
                pEnvCat_0 = 0.0f;

#line 2559
                pDistant_0 = 0.0f;

#line 2559
            }

#line 2575
            st_2->prevN_0 = packedN_0;
            st_2->prevPTree_0 = pTree_0;
            st_2->prevPEnv_0 = pEnvCat_0;
            st_2->prevTransmissive_0 = refracted_0;

            if(_S624)
            {
                float chooseCat_0 = Rng_next_0(&rng_6);

#line 2582
                float dist_5;

#line 2582
                float wl_0;

#line 2582
                float sTMax_0;

#line 2582
                uint sCls_0;

#line 2590
                if(chooseCat_0 < pTree_0)
                {
                    float ue_1 = Rng_next_0(&rng_6);
                    thread uint taggedId_1 = 0U;
                    thread float leafPdf_0 = 0.0f;

#line 2594
                    bool _S630 = lightTreeSample_0(treeBase_3, p_23, nTree_0, refracted_0, ue_1, &taggedId_1, &leafPdf_0, kernelContext_55);
                    if(_S630)
                    {

#line 2595
                        _S621 = leafPdf_0 > 0.0f;

#line 2595
                    }
                    else
                    {

#line 2595
                        _S621 = false;

#line 2595
                    }

#line 2595
                    if(_S621)
                    {
                        float selPdf_0 = pTree_0 * leafPdf_0;
                        if((taggedId_1 & 2147483648U) != 0U)
                        {


                            uint o_11 = (taggedId_1 & 2147483647U) * 20U;
                            if((kernelContext_55->lights_0[o_11 + 14U] & _S616) != 0U)
                            {
                                float3 col_1 = float3((as_type<float>((kernelContext_55->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_11 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_55->lights_0[o_11 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 7U]))));
                                float lRadius_0 = (as_type<float>((kernelContext_55->lights_0[o_11 + 16U])));
                                float3 toL_1 = vec_0 - p_23;
                                float _S631 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_6 = sqrt(_S631);
                                float3 wi_7 = toL_1 / float3(dist_6) ;
                                if(lRadius_0 > 9.9999997473787516e-06f)
                                {

#line 2612
                                    ok_0 = dist_6 > lRadius_0;

#line 2612
                                }
                                else
                                {

#line 2612
                                    ok_0 = false;

#line 2612
                                }

#line 2612
                                if(ok_0)
                                {
                                    float _S632 = Rng_next_0(&rng_6);

#line 2614
                                    float r_11 = lRadius_0 * sqrt(_S632);
                                    float _S633 = Rng_next_0(&rng_6);

#line 2615
                                    float phi_7 = 6.2831854820251465f * _S633;
                                    thread float3 lt_0;

#line 2616
                                    thread float3 lb_0;
                                    basis_0(wi_7, &lt_0, &lb_0);

                                    float3 toS_0 = vec_0 + (lt_0 * float3(cos(phi_7))  + lb_0 * float3(sin(phi_7)) ) * float3(r_11)  - p_23;

                                    float dist_7 = sqrt(max(dot(toS_0, toS_0), 9.99999993922529029e-09f));

#line 2621
                                    wiL_7 = toS_0 / float3(dist_7) ;

#line 2621
                                    dist_5 = dist_7;

#line 2612
                                }
                                else
                                {

#line 2612
                                    wiL_7 = wi_7;

#line 2612
                                    dist_5 = dist_6;

#line 2612
                                }

#line 2624
                                float3 li_0 = col_1 / float3((_S631 * selPdf_0)) ;
                                uint _S634 = o_11 + 15U;

#line 2625
                                if(kernelContext_55->lights_0[_S634] != 0U)
                                {

#line 2625
                                    float _S635 = iesFactor_0(kernelContext_55->lights_0[_S634] - 1U, - wiL_7, kernelContext_55);

#line 2625
                                    w_11 = li_0 * float3(_S635) ;

#line 2625
                                }
                                else
                                {

#line 2625
                                    w_11 = li_0;

#line 2625
                                }

                                if(kernelContext_55->lights_0[o_11] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_55->lights_0[o_11 + 8U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 9U]))), (as_type<float>((kernelContext_55->lights_0[o_11 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_55->lights_0[o_11 + 11U]))) + (as_type<float>((kernelContext_55->lights_0[o_11 + 12U]))));

#line 2630
                                    wiL_8 = w_11 * float3((att_0 * att_0)) ;

#line 2627
                                }
                                else
                                {

#line 2627
                                    wiL_8 = w_11;

#line 2627
                                }

#line 2633
                                float c_13 = dot(n_20, wiL_7);

#line 2633
                                float3 sContrib_0;
                                if(c_13 > 0.0f)
                                {
                                    float3 _S636 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2636
                                    thread Surface_0 _S637 = surf_3;

#line 2636
                                    Lobes_0 _S638 = evalLobes_0(&_S637, woL_8, _S636, kernelContext_55);

#line 2636
                                    thread Lobes_0 l_4 = _S638;
                                    float3 _S639 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2637
                                    (&l_4)->diffuse_0 = _S639;
                                    float3 contrib_1 = thr_4 * (_S639 + (&l_4)->specular_1) * wiL_8 * float3(neeSurfaceScale_0) ;
                                    bool _S640 = any(contrib_1 > _S555);

#line 2639
                                    if(_S640)
                                    {

#line 2639
                                        sTMax_0 = dist_5 - 0.0010000000474974513f;

#line 2639
                                        sDir_0 = wiL_7;

#line 2639
                                        w_12 = contrib_1;

#line 2639
                                    }
                                    else
                                    {

#line 2639
                                        sTMax_0 = 0.0f;

#line 2639
                                        sDir_0 = _S441;

#line 2639
                                        w_12 = _S441;

#line 2639
                                    }

#line 2587
                                    float3 _S641 = w_12;

#line 2587
                                    ok_1 = _S640;

#line 2587
                                    w_12 = p_23;

#line 2587
                                    sContrib_0 = _S641;

#line 2587
                                    sCls_0 = cls_4;

#line 2634
                                }
                                else
                                {

#line 2648
                                    if(refracted_0)
                                    {

#line 2648
                                        ok_1 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2648
                                    }
                                    else
                                    {

#line 2648
                                        ok_1 = false;

#line 2648
                                    }

#line 2648
                                    if(ok_1)
                                    {
                                        float3 _S642 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2650
                                        thread Surface_0 _S643 = surf_3;

#line 2650
                                        float3 _S644 = evalTransmissive_0(&_S643, woL_8, _S642);
                                        float3 ct_0 = thr_4 * _S644 * wiL_8 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S555))
                                        {

                                            float3 _S645 = offsetRayT_0(hit_2, - ng_2, _S470);

                                            float _S646 = dist_5 - 0.0010000000474974513f;

                                            if(_S456)
                                            {

#line 2659
                                                lobeCls_0 = 2U;

#line 2659
                                            }
                                            else
                                            {

#line 2659
                                                lobeCls_0 = cls_4;

#line 2659
                                            }

#line 2659
                                            haveShadow_0 = true;

#line 2659
                                            w_12 = _S645;

#line 2659
                                            sTMax_0 = _S646;

#line 2659
                                            sDir_0 = wiL_7;

#line 2659
                                            sContrib_0 = ct_0;

#line 2659
                                            sCls_0 = lobeCls_0;

#line 2652
                                        }
                                        else
                                        {

#line 2652
                                            haveShadow_0 = false;

#line 2652
                                            w_12 = p_23;

#line 2652
                                            sTMax_0 = 0.0f;

#line 2652
                                            sDir_0 = _S441;

#line 2652
                                            sContrib_0 = _S441;

#line 2652
                                            sCls_0 = cls_4;

#line 2652
                                        }

#line 2648
                                    }
                                    else
                                    {

#line 2648
                                        haveShadow_0 = false;

#line 2648
                                        w_12 = p_23;

#line 2648
                                        sTMax_0 = 0.0f;

#line 2648
                                        sDir_0 = _S441;

#line 2648
                                        sContrib_0 = _S441;

#line 2648
                                        sCls_0 = cls_4;

#line 2648
                                    }

#line 2648
                                    ok_1 = haveShadow_0;

#line 2634
                                }

#line 2634
                                w_11 = w_12;

#line 2634
                                wiL_8 = sDir_0;

#line 2634
                                w_12 = sContrib_0;

#line 2603
                            }
                            else
                            {

#line 2603
                                ok_1 = false;

#line 2603
                                w_11 = p_23;

#line 2603
                                sTMax_0 = 0.0f;

#line 2603
                                wiL_8 = _S441;

#line 2603
                                w_12 = _S441;

#line 2603
                                sCls_0 = cls_4;

#line 2603
                            }

#line 2598
                        }
                        else
                        {

#line 2667
                            uint e_3 = taggedId_1 * 16U;

                            if(depth_6 < 2U)
                            {

#line 2669
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2669
                            }
                            else
                            {

#line 2670
                                float _S647 = Rng_next_0(&rng_6);

#line 2670
                                float _S648 = Rng_next_0(&rng_6);

#line 2670
                                qLobe_0 = float2(_S647, _S648);

#line 2669
                            }

                            float su_1 = sqrt(qLobe_0.x);
                            float3 a_9 = float3(kernelContext_55->emitters_0[e_3], kernelContext_55->emitters_0[e_3 + 1U], kernelContext_55->emitters_0[e_3 + 2U]);
                            float3 b_4 = float3(kernelContext_55->emitters_0[e_3 + 3U], kernelContext_55->emitters_0[e_3 + 4U], kernelContext_55->emitters_0[e_3 + 5U]);
                            float3 cVert_0 = float3(kernelContext_55->emitters_0[e_3 + 6U], kernelContext_55->emitters_0[e_3 + 7U], kernelContext_55->emitters_0[e_3 + 8U]);
                            float _S649 = qLobe_0.y;

                            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_4 * float3((su_1 * (1.0f - _S649)))  + cVert_0 * float3((su_1 * _S649))  - p_23;
                            float d2_1 = dot(toL_2, toL_2);
                            float dist_8 = sqrt(max(d2_1, 9.999999960041972e-13f));
                            float3 wi_8 = toL_2 / float3(dist_8) ;
                            float cosi_5 = dot(n_20, wi_8);
                            float cosl_1 = abs(dot(normalize(cross(b_4 - a_9, cVert_0 - a_9)), - wi_8));
                            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_55->emitters_0[e_3 + 15U]);
                            if(cosi_5 > 0.0f)
                            {

#line 2684
                                ok_0 = cosl_1 > 9.9999997473787516e-06f;

#line 2684
                            }
                            else
                            {

#line 2684
                                ok_0 = false;

#line 2684
                            }

#line 2684
                            if(ok_0)
                            {

#line 2684
                                ok_1 = sp_1 > 0.0f;

#line 2684
                            }
                            else
                            {

#line 2684
                                ok_1 = false;

#line 2684
                            }

#line 2684
                            if(ok_1)
                            {

#line 2684
                                refracted_1 = ((as_type<uint>((kernelContext_55->emitters_0[e_3 + 14U]))) & _S616) != 0U;

#line 2684
                            }
                            else
                            {

#line 2684
                                refracted_1 = false;

#line 2684
                            }

#line 2684
                            if(refracted_1)
                            {
                                float pl_4 = selPdf_0 * d2_1 / (max(kernelContext_55->emitters_0[e_3 + 12U], 1.00000000317107685e-30f) * cosl_1);
                                float3 wiL_9 = float3(dot(wi_8, T_2), dot(wi_8, B_2), cosi_5);

#line 2687
                                thread Surface_0 _S650 = surf_3;

#line 2687
                                float _S651 = reflectivePdf_0(&_S650, woL_8, wiL_9);


                                if(hasGuideCell_0)
                                {

#line 2691
                                    float _S652 = 0.5f * _S651;

#line 2691
                                    float _S653 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wi_8);

#line 2691
                                    dist_5 = _S652 + 0.5f * _S653;

#line 2690
                                }
                                else
                                {

#line 2690
                                    dist_5 = _S651;

#line 2690
                                }


                                if(nrcCut_0)
                                {

#line 2693
                                    wl_0 = 1.0f;

#line 2693
                                }
                                else
                                {

#line 2693
                                    float _S654 = pl_4 * pl_4;

#line 2693
                                    wl_0 = _S654 / max(_S654 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2693
                                }
                                float3 leE_0 = float3(kernelContext_55->emitters_0[e_3 + 9U], kernelContext_55->emitters_0[e_3 + 10U], kernelContext_55->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2694
                                thread Surface_0 _S655 = surf_3;

#line 2694
                                Lobes_0 _S656 = evalLobes_0(&_S655, woL_8, wiL_9, kernelContext_55);
                                thread Lobes_0 l_5 = _S656;
                                float3 _S657 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2696
                                (&l_5)->diffuse_0 = _S657;
                                float3 contrib_2 = thr_4 * (_S657 + (&l_5)->specular_1) * leE_0 * float3((wl_0 * neeSurfaceScale_0 / max(pl_4, 1.00000000317107685e-30f))) ;
                                bool _S658 = any(contrib_2 > _S555);

#line 2698
                                if(_S658)
                                {

#line 2698
                                    sTMax_0 = dist_8 * 0.99900001287460327f;

#line 2698
                                    wiL_8 = wi_8;

#line 2698
                                    w_12 = contrib_2;

#line 2698
                                }
                                else
                                {

#line 2698
                                    sTMax_0 = 0.0f;

#line 2698
                                    wiL_8 = _S441;

#line 2698
                                    w_12 = _S441;

#line 2698
                                }

#line 2698
                                haveShadow_0 = _S658;

#line 2684
                            }
                            else
                            {

#line 2684
                                haveShadow_0 = false;

#line 2684
                                sTMax_0 = 0.0f;

#line 2684
                                wiL_8 = _S441;

#line 2684
                                w_12 = _S441;

#line 2684
                            }

#line 2684
                            ok_1 = haveShadow_0;

#line 2684
                            w_11 = p_23;

#line 2684
                            sCls_0 = cls_4;

#line 2598
                        }

#line 2595
                    }
                    else
                    {

#line 2595
                        ok_1 = false;

#line 2595
                        w_11 = p_23;

#line 2595
                        sTMax_0 = 0.0f;

#line 2595
                        wiL_8 = _S441;

#line 2595
                        w_12 = _S441;

#line 2595
                        sCls_0 = cls_4;

#line 2595
                    }

#line 2590
                }
                else
                {

#line 2590
                    float chosenW_0;

#line 2710
                    if(chooseCat_0 < (pTree_0 + pDistant_0))
                    {

                        float _S659 = Rng_next_0(&rng_6);

#line 2713
                        float _S660 = _S659 * us_0;

#line 2713
                        dist_5 = 0.0f;

#line 2713
                        lobeCls_0 = 0U;

#line 2713
                        lobeCls_1 = 0U;

#line 2713
                        wl_0 = 0.0f;



                        for(;;)
                        {

#line 2717
                            if(lobeCls_1 < _S446)
                            {
                            }
                            else
                            {

#line 2717
                                chosenW_0 = dist_5;

#line 2717
                                cls_5 = lobeCls_0;

#line 2717
                                break;
                            }
                            uint o_12 = lobeCls_1 * 20U;
                            if(kernelContext_55->lights_0[o_12] != 1U)
                            {

#line 2720
                                _S621 = true;

#line 2720
                            }
                            else
                            {

#line 2720
                                _S621 = (kernelContext_55->lights_0[o_12 + 14U] & _S616) == 0U;

#line 2720
                            }

#line 2720
                            if(_S621)
                            {

#line 2721
                                lobeCls_1 = lobeCls_1 + 1U;

#line 2717
                                continue;
                            }



                            float3 col_2 = float3((as_type<float>((kernelContext_55->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_12 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_12 + 7U])))));
                            if(refracted_0)
                            {

#line 2724
                                chosenW_0 = max(abs(dot(n_20, dWi_1)), 0.10000000149011612f);

#line 2724
                            }
                            else
                            {

#line 2724
                                chosenW_0 = max(dot(n_20, dWi_1), 0.0f);

#line 2724
                            }
                            float w_13 = lum_0(col_2) * chosenW_0;
                            if(w_13 <= 0.0f)
                            {

#line 2727
                                lobeCls_1 = lobeCls_1 + 1U;

#line 2717
                                continue;
                            }

#line 2728
                            float accW_0 = wl_0 + w_13;


                            if(_S660 <= accW_0)
                            {

#line 2731
                                chosenW_0 = w_13;

#line 2731
                                cls_5 = lobeCls_1;
                                break;
                            }

#line 2732
                            dist_5 = w_13;

#line 2732
                            lobeCls_0 = lobeCls_1;

#line 2732
                            wl_0 = accW_0;

#line 2717
                            lobeCls_1 = lobeCls_1 + 1U;

#line 2717
                        }

#line 2734
                        if(chosenW_0 > 0.0f)
                        {
                            uint o_13 = cls_5 * 20U;
                            float selPdf_1 = pDistant_0 * (chosenW_0 / us_0);
                            float3 col_3 = float3((as_type<float>((kernelContext_55->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_13 + 4U])))) ;
                            float3 wi_9 = - normalize(float3((as_type<float>((kernelContext_55->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_13 + 7U])))));
                            float lRadius_1 = (as_type<float>((kernelContext_55->lights_0[o_13 + 16U])));
                            if(lRadius_1 > 9.9999997473787516e-06f)
                            {
                                float cosMax_0 = cos(min(lRadius_1, 1.5697963237762451f));
                                float _S661 = Rng_next_0(&rng_6);

#line 2744
                                float cosT_3 = mix(cosMax_0, 1.0f, _S661);
                                float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                                float _S662 = Rng_next_0(&rng_6);

#line 2746
                                float phi_8 = 6.2831854820251465f * _S662;
                                thread float3 lt_1;

#line 2747
                                thread float3 lb_1;
                                basis_0(wi_9, &lt_1, &lb_1);

#line 2748
                                wiL_7 = normalize(lt_1 * float3((cos(phi_8) * sinT_1))  + lb_1 * float3((sin(phi_8) * sinT_1))  + wi_9 * float3(cosT_3) );

#line 2741
                            }
                            else
                            {

#line 2741
                                wiL_7 = wi_9;

#line 2741
                            }

#line 2751
                            float3 li_1 = col_3 / float3(selPdf_1) ;
                            float c_14 = dot(n_20, wiL_7);
                            if(c_14 > 0.0f)
                            {
                                float3 _S663 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2755
                                thread Surface_0 _S664 = surf_3;

#line 2755
                                Lobes_0 _S665 = evalLobes_0(&_S664, woL_8, _S663, kernelContext_55);

#line 2755
                                thread Lobes_0 l_6 = _S665;
                                float3 _S666 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2756
                                (&l_6)->diffuse_0 = _S666;
                                float3 contrib_3 = thr_4 * (_S666 + (&l_6)->specular_1) * li_1 * float3(neeSurfaceScale_0) ;
                                bool _S667 = any(contrib_3 > _S555);

#line 2758
                                if(_S667)
                                {

#line 2758
                                    sTMax_0 = 1.00000001504746622e+30f;

#line 2758
                                    wiL_8 = wiL_7;

#line 2758
                                    w_11 = contrib_3;

#line 2758
                                }
                                else
                                {

#line 2758
                                    sTMax_0 = 0.0f;

#line 2758
                                    wiL_8 = _S441;

#line 2758
                                    w_11 = _S441;

#line 2758
                                }

#line 2587
                                float3 _S668 = w_11;

#line 2587
                                ok_1 = _S667;

#line 2587
                                w_11 = p_23;

#line 2587
                                w_12 = _S668;

#line 2587
                                sCls_0 = cls_4;

#line 2753
                            }
                            else
                            {

#line 2767
                                if(refracted_0)
                                {

#line 2767
                                    _S621 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2767
                                }
                                else
                                {

#line 2767
                                    _S621 = false;

#line 2767
                                }

#line 2767
                                if(_S621)
                                {
                                    float3 _S669 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2769
                                    thread Surface_0 _S670 = surf_3;

#line 2769
                                    float3 _S671 = evalTransmissive_0(&_S670, woL_8, _S669);
                                    float3 ct_1 = thr_4 * _S671 * li_1 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S555))
                                    {

                                        float3 _S672 = offsetRayT_0(hit_2, - ng_2, _S470);



                                        if(_S456)
                                        {

#line 2778
                                            sCls_0 = 2U;

#line 2778
                                        }
                                        else
                                        {

#line 2778
                                            sCls_0 = cls_4;

#line 2778
                                        }

#line 2778
                                        ok_1 = true;

#line 2778
                                        w_11 = _S672;

#line 2778
                                        sTMax_0 = 1.00000001504746622e+30f;

#line 2778
                                        wiL_8 = wiL_7;

#line 2778
                                        w_12 = ct_1;

#line 2771
                                    }
                                    else
                                    {

#line 2771
                                        ok_1 = false;

#line 2771
                                        w_11 = p_23;

#line 2771
                                        sTMax_0 = 0.0f;

#line 2771
                                        wiL_8 = _S441;

#line 2771
                                        w_12 = _S441;

#line 2771
                                        sCls_0 = cls_4;

#line 2771
                                    }

#line 2767
                                }
                                else
                                {

#line 2767
                                    ok_1 = false;

#line 2767
                                    w_11 = p_23;

#line 2767
                                    sTMax_0 = 0.0f;

#line 2767
                                    wiL_8 = _S441;

#line 2767
                                    w_12 = _S441;

#line 2767
                                    sCls_0 = cls_4;

#line 2767
                                }

#line 2753
                            }

#line 2734
                        }
                        else
                        {

#line 2734
                            ok_1 = false;

#line 2734
                            w_11 = p_23;

#line 2734
                            sTMax_0 = 0.0f;

#line 2734
                            wiL_8 = _S441;

#line 2734
                            w_12 = _S441;

#line 2734
                            sCls_0 = cls_4;

#line 2734
                        }

#line 2710
                    }
                    else
                    {

#line 2783
                        if(hasEnv_0)
                        {

#line 2783
                            _S621 = pEnvCat_0 > 0.0f;

#line 2783
                        }
                        else
                        {

#line 2783
                            _S621 = false;

#line 2783
                        }

#line 2783
                        if(_S621)
                        {

                            if(depth_6 < 2U)
                            {

#line 2786
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2786
                            }
                            else
                            {

#line 2787
                                float _S673 = Rng_next_0(&rng_6);

#line 2787
                                float _S674 = Rng_next_0(&rng_6);

#line 2787
                                qLobe_0 = float2(_S673, _S674);

#line 2786
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_0;
                            thread float3 leE_1;

#line 2791
                            float3 _S675 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_0, &leE_1, kernelContext_55);

                            float cosi_6 = dot(n_20, _S675);
                            if(pdfE_0 > 0.0f)
                            {

#line 2794
                                ok_0 = cosi_6 > 0.0f;

#line 2794
                            }
                            else
                            {

#line 2794
                                ok_0 = false;

#line 2794
                            }

#line 2794
                            if(ok_0)
                            {
                                float pl_5 = pEnvCat_0 * pdfE_0;
                                float3 wiL_10 = float3(dot(_S675, T_2), dot(_S675, B_2), cosi_6);

#line 2797
                                thread Surface_0 _S676 = surf_3;

#line 2797
                                float _S677 = reflectivePdf_0(&_S676, woL_8, wiL_10);


                                if(hasGuideCell_0)
                                {

#line 2801
                                    float _S678 = 0.5f * _S677;

#line 2801
                                    float _S679 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, _S675);

#line 2801
                                    dist_5 = _S678 + 0.5f * _S679;

#line 2800
                                }
                                else
                                {

#line 2800
                                    dist_5 = _S677;

#line 2800
                                }


                                if(nrcCut_0)
                                {

#line 2803
                                    wl_0 = 1.0f;

#line 2803
                                }
                                else
                                {

#line 2803
                                    float _S680 = pl_5 * pl_5;

#line 2803
                                    wl_0 = _S680 / max(_S680 + dist_5 * dist_5, 1.00000000317107685e-30f);

#line 2803
                                }

#line 2803
                                thread Surface_0 _S681 = surf_3;

#line 2803
                                Lobes_0 _S682 = evalLobes_0(&_S681, woL_8, wiL_10, kernelContext_55);
                                thread Lobes_0 l_7 = _S682;
                                float3 _S683 = (&l_7)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2805
                                (&l_7)->diffuse_0 = _S683;
                                float3 contrib_4 = thr_4 * (_S683 + (&l_7)->specular_1) * leE_1 * float3((wl_0 * neeSurfaceScale_0 / max(pl_5, 1.00000000317107685e-30f))) ;
                                bool _S684 = any(contrib_4 > _S555);

#line 2807
                                if(_S684)
                                {

#line 2807
                                    chosenW_0 = 1.00000001504746622e+30f;

#line 2807
                                    wiL_7 = _S675;

#line 2807
                                    w_11 = contrib_4;

#line 2807
                                }
                                else
                                {

#line 2807
                                    chosenW_0 = 0.0f;

#line 2807
                                    wiL_7 = _S441;

#line 2807
                                    w_11 = _S441;

#line 2807
                                }

#line 2807
                                ok_1 = _S684;

#line 2794
                            }
                            else
                            {

#line 2794
                                ok_1 = false;

#line 2794
                                chosenW_0 = 0.0f;

#line 2794
                                wiL_7 = _S441;

#line 2794
                                w_11 = _S441;

#line 2794
                            }

#line 2783
                        }
                        else
                        {

#line 2783
                            ok_1 = false;

#line 2783
                            chosenW_0 = 0.0f;

#line 2783
                            wiL_7 = _S441;

#line 2783
                            w_11 = _S441;

#line 2783
                        }

#line 2587
                        float3 _S685 = w_11;

#line 2587
                        w_11 = p_23;

#line 2587
                        sTMax_0 = chosenW_0;

#line 2587
                        wiL_8 = wiL_7;

#line 2587
                        w_12 = _S685;

#line 2587
                        sCls_0 = cls_4;

#line 2710
                    }

#line 2590
                }

#line 2818
                if(ok_1)
                {
                    if(deferredShadowCompiled_0)
                    {
                        shadowOut_0->valid_1 = true;
                        shadowOut_0->org_1 = w_11;
                        shadowOut_0->tmax_1 = sTMax_0;
                        shadowOut_0->dir_3 = wiL_8;

#line 2825
                        float3 _S686 = clampIndirect_0(depth_6, w_12, kernelContext_55);
                        shadowOut_0->contrib_0 = _S686;

#line 2820
                    }
                    else
                    {

#line 2820
                        bool _S687 = occluded_0(w_11, wiL_8, sTMax_0, kernelContext_55);

#line 2830
                        if(!_S687)
                        {

#line 2830
                            Parts_add_0(&st_2->parts_0, depth_6, sCls_0, w_12, kernelContext_55);



                            if(depth_6 >= 1U)
                            {

#line 2834
                                _S621 = (kernelContext_55->params_0[int(114)] & 4U) != 0U;

#line 2834
                            }
                            else
                            {

#line 2834
                                _S621 = false;

#line 2834
                            }

#line 2834
                            if(_S621)
                            {

#line 2834
                                ok_0 = ((pixel_10 + sampleIdx_1) & 3U) == 0U;

#line 2834
                            }
                            else
                            {

#line 2834
                                ok_0 = false;

#line 2834
                            }

#line 2834
                            if(ok_0)
                            {
                                uint writeHalf_3 = ((kernelContext_55->params_0[int(114)] >> 1U) & 1U) ^ 1U;
                                float _S688 = max(lum_0(thr_4), 9.9999997473787516e-05f);

#line 2837
                                float _S689 = pf_0(115U, kernelContext_55);
                                guideRecord_0(guideGrid_1, writeHalf_3, org_2, dir_4, _S689, lum_0(w_12) / _S688);

#line 2834
                            }

#line 2830
                        }

#line 2820
                    }

#line 2818
                }

#line 2580
            }

#line 2527
        }
        else
        {

#line 2527
            lobeCls_0 = 0U;

#line 2849
            for(;;)
            {

#line 2849
                if(lobeCls_0 < _S446)
                {
                }
                else
                {

#line 2849
                    break;
                }
                uint o_14 = lobeCls_0 * 20U;
                float3 col_4 = float3((as_type<float>((kernelContext_55->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_55->lights_0[o_14 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_55->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 7U]))));
                bool virt_0 = kernelContext_55->lights_0[o_14] == 3U;
                if(virt_0)
                {

#line 2855
                    if(alive_0)
                    {

#line 2855
                        _S620 = _S456;

#line 2855
                    }
                    else
                    {

#line 2855
                        _S620 = false;

#line 2855
                    }

#line 2855
                    _S620 = !_S620;

#line 2855
                }
                else
                {

#line 2855
                    _S620 = false;

#line 2855
                }

#line 2855
                if(_S620)
                {

#line 2856
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2849
                    continue;
                }

#line 2857
                if((kernelContext_55->lights_0[o_14 + 14U] & _S616) == 0U)
                {

#line 2858
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2849
                    continue;
                }

#line 2859
                float lRadius_2 = (as_type<float>((kernelContext_55->lights_0[o_14 + 16U])));



                if(kernelContext_55->lights_0[o_14] == 1U)
                {

#line 2863
                    guidedUsed_0 = true;

#line 2863
                }
                else
                {

#line 2863
                    guidedUsed_0 = virt_0;

#line 2863
                }

#line 2863
                if(guidedUsed_0)
                {
                    float3 wi_10 = - normalize(vec_1);
                    if(kernelContext_55->lights_0[o_14] == 1U)
                    {

#line 2866
                        refracted_0 = lRadius_2 > 9.9999997473787516e-06f;

#line 2866
                    }
                    else
                    {

#line 2866
                        refracted_0 = false;

#line 2866
                    }

#line 2866
                    if(refracted_0)
                    {
                        float cosMax_1 = cos(min(lRadius_2, 1.5697963237762451f));
                        float u1_6 = Rng_next_0(&rng_6);
                        float u2_6 = Rng_next_0(&rng_6);
                        float cosT_4 = mix(cosMax_1, 1.0f, u1_6);
                        float sinT_2 = sqrt(max(1.0f - cosT_4 * cosT_4, 0.0f));
                        float phi_9 = 6.2831854820251465f * u2_6;
                        thread float3 lt_2;

#line 2874
                        thread float3 lb_2;
                        basis_0(wi_10, &lt_2, &lb_2);

#line 2875
                        wiL_7 = normalize(lt_2 * float3((cos(phi_9) * sinT_2))  + lb_2 * float3((sin(phi_9) * sinT_2))  + wi_10 * float3(cosT_4) );

#line 2866
                    }
                    else
                    {

#line 2866
                        wiL_7 = wi_10;

#line 2866
                    }

#line 2866
                    qFinal_0 = 1.00000001504746622e+30f;

#line 2866
                    w_11 = col_4;

#line 2863
                }
                else
                {

#line 2883
                    float3 toL_3 = vec_1 - p_23;
                    float _S690 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_9 = sqrt(_S690);
                    float3 wi_11 = toL_3 / float3(dist_9) ;
                    if(lRadius_2 > 9.9999997473787516e-06f)
                    {

#line 2887
                        refracted_0 = dist_9 > lRadius_2;

#line 2887
                    }
                    else
                    {

#line 2887
                        refracted_0 = false;

#line 2887
                    }

#line 2887
                    if(refracted_0)
                    {
                        float _S691 = Rng_next_0(&rng_6);

#line 2889
                        float r_12 = lRadius_2 * sqrt(_S691);
                        float _S692 = Rng_next_0(&rng_6);

#line 2890
                        float phi_10 = 6.2831854820251465f * _S692;
                        thread float3 lt_3;

#line 2891
                        thread float3 lb_3;
                        basis_0(wi_11, &lt_3, &lb_3);

                        float3 toS_1 = vec_1 + (lt_3 * float3(cos(phi_10))  + lb_3 * float3(sin(phi_10)) ) * float3(r_12)  - p_23;

                        float dist_10 = sqrt(max(dot(toS_1, toS_1), 9.99999993922529029e-09f));

#line 2896
                        wiL_7 = toS_1 / float3(dist_10) ;

#line 2896
                        qFinal_0 = dist_10;

#line 2887
                    }
                    else
                    {

#line 2887
                        wiL_7 = wi_11;

#line 2887
                        qFinal_0 = dist_9;

#line 2887
                    }

#line 2899
                    float3 li_2 = col_4 / float3(_S690) ;
                    uint _S693 = o_14 + 15U;

#line 2900
                    if(kernelContext_55->lights_0[_S693] != 0U)
                    {

#line 2900
                        float _S694 = iesFactor_0(kernelContext_55->lights_0[_S693] - 1U, - wiL_7, kernelContext_55);

#line 2900
                        w_11 = li_2 * float3(_S694) ;

#line 2900
                    }
                    else
                    {

#line 2900
                        w_11 = li_2;

#line 2900
                    }

                    if(kernelContext_55->lights_0[o_14] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_55->lights_0[o_14 + 8U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 9U]))), (as_type<float>((kernelContext_55->lights_0[o_14 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_55->lights_0[o_14 + 11U]))) + (as_type<float>((kernelContext_55->lights_0[o_14 + 12U]))));

#line 2905
                        wiL_8 = w_11 * float3((att_1 * att_1)) ;

#line 2902
                    }
                    else
                    {

#line 2902
                        wiL_8 = w_11;

#line 2902
                    }

#line 2902
                    w_11 = wiL_8;

#line 2863
                }

#line 2909
                float c_15 = dot(n_20, wiL_7);
                if(c_15 > 0.0f)
                {

#line 2910
                    bool _S695 = occluded_0(p_23, wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_55);


                    if(alive_0)
                    {

#line 2913
                        haveShadow_0 = _S456;

#line 2913
                    }
                    else
                    {

#line 2913
                        haveShadow_0 = false;

#line 2913
                    }
                    bool _S696 = !_S695;

#line 2914
                    if(_S696)
                    {

#line 2914
                        refracted_0 = true;

#line 2914
                    }
                    else
                    {

#line 2914
                        refracted_0 = haveShadow_0;

#line 2914
                    }

#line 2914
                    if(refracted_0)
                    {
                        float3 _S697 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 2916
                        thread Surface_0 _S698 = surf_3;

#line 2916
                        Lobes_0 _S699 = evalLobes_0(&_S698, woL_8, _S697, kernelContext_55);

#line 2916
                        thread Lobes_0 l_8 = _S699;
                        float3 _S700 = (&l_8)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2917
                        (&l_8)->diffuse_0 = _S700;
                        float3 cd_1 = thr_4 * _S700 * w_11 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_4 * (&l_8)->specular_1 * w_11 * float3(neeSurfaceScale_0) ;
                        if(_S696)
                        {

#line 2920
                            _S621 = !virt_0;

#line 2920
                        }
                        else
                        {

#line 2920
                            _S621 = false;

#line 2920
                        }

#line 2920
                        if(_S621)
                        {

#line 2920
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_1 + cs_2, cd_1, cs_2, kernelContext_55);

#line 2920
                        }

                        if(haveShadow_0)
                        {
                            if(virt_0)
                            {

#line 2924
                                us_0 = 0.0f;

#line 2924
                            }
                            else
                            {

#line 2924
                                us_0 = lum_0(cd_1 + cs_2);

#line 2924
                            }
                            st_2->visTotal_0 = st_2->visTotal_0 + us_0;
                            if(_S695)
                            {

#line 2926
                                g1_0 = 0.0f;

#line 2926
                            }
                            else
                            {

#line 2926
                                g1_0 = us_0;

#line 2926
                            }

#line 2926
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            uint _S701 = kernelContext_55->lights_0[o_14 + 13U];

#line 2927
                            float3 _S702 = float3(c_15) ;

#line 2927
                            float3 _S703 = cd_1 / _S702;

#line 2927
                            float3 _S704 = cs_2 / _S702;

#line 2927
                            if(_S695)
                            {

#line 2927
                                pTree_0 = 0.0f;

#line 2927
                            }
                            else
                            {

#line 2927
                                pTree_0 = 1.0f;

#line 2927
                            }

#line 2927
                            if(_S695)
                            {

#line 2927
                                pEnvCat_0 = 0.0f;

#line 2927
                            }
                            else
                            {

#line 2927
                                pEnvCat_0 = c_15;

#line 2927
                            }

#line 2927
                            addSlot_0(pixel_10, _S701, _S703, _S704, wiL_7, pTree_0, pEnvCat_0, kernelContext_55);
                            if(_S696)
                            {

#line 2928
                                ok_0 = !virt_0;

#line 2928
                            }
                            else
                            {

#line 2928
                                ok_0 = false;

#line 2928
                            }

#line 2928
                            if(ok_0)
                            {

#line 2928
                                addLightGroup_0(pixel_10, kernelContext_55->lights_0[o_14 + 17U], cd_1 + cs_2, kernelContext_55);

#line 2928
                            }

#line 2922
                        }

#line 2914
                    }

#line 2910
                }
                else
                {

#line 2933
                    if(transmissionCompiled_0)
                    {

#line 2933
                        refracted_0 = !virt_0;

#line 2933
                    }
                    else
                    {

#line 2933
                        refracted_0 = false;

#line 2933
                    }

#line 2933
                    if(refracted_0)
                    {

#line 2933
                        _S621 = transmission_2 > 0.0f;

#line 2933
                    }
                    else
                    {

#line 2933
                        _S621 = false;

#line 2933
                    }

#line 2933
                    if(_S621)
                    {

#line 2933
                        ok_0 = metallic_4 < 1.0f;

#line 2933
                    }
                    else
                    {

#line 2933
                        ok_0 = false;

#line 2933
                    }

#line 2933
                    if(ok_0)
                    {

#line 2933
                        ok_1 = _S564 >= 0.0020000000949949026f;

#line 2933
                    }
                    else
                    {

#line 2933
                        ok_1 = false;

#line 2933
                    }

#line 2933
                    if(ok_1)
                    {

#line 2933
                        refracted_1 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2933
                    }
                    else
                    {

#line 2933
                        refracted_1 = false;

#line 2933
                    }

#line 2933
                    if(refracted_1)
                    {

#line 2933
                        bool _S705 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S470), wiL_7, qFinal_0 - 0.0010000000474974513f, kernelContext_55);


                        if(!_S705)
                        {
                            float3 _S706 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_15);

#line 2938
                            thread Surface_0 _S707 = surf_3;

#line 2938
                            float3 _S708 = evalTransmissive_0(&_S707, woL_8, _S706);
                            float3 ct_2 = thr_4 * _S708 * w_11 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S555))
                            {

#line 2941
                                if(_S456)
                                {

#line 2941
                                    lobeCls_1 = 2U;

#line 2941
                                }
                                else
                                {

#line 2941
                                    lobeCls_1 = cls_4;

#line 2941
                                }

#line 2941
                                Parts_add_0(&st_2->parts_0, depth_6, lobeCls_1, ct_2, kernelContext_55);

#line 2940
                            }

#line 2936
                        }

#line 2933
                    }

#line 2910
                }

#line 2849
                lobeCls_0 = lobeCls_0 + 1U;

#line 2849
            }

#line 2946
            if(restirCompiled_0)
            {

#line 2946
                _S620 = reDI_0;

#line 2946
            }
            else
            {

#line 2946
                _S620 = false;

#line 2946
            }

#line 2946
            if(_S620)
            {

#line 2946
                thread Surface_0 _S709 = surf_3;

#line 2946
                RestirPick_0 _S710 = restirDI_0(pixel_10, _S616, objMat_4, p_23, n_20, camDepth_0, &_S709, T_2, B_2, woL_8, &rng_6, kernelContext_55);


                if(_S710.valid_0)
                {


                    uint _S711 = _S710.e_1 - 1U;

#line 2951
                    thread float3 wi_12;

#line 2951
                    thread float3 g_4;
                    thread float dist_11;

#line 2952
                    thread float cosi_7;

#line 2952
                    thread float plsa_5;

#line 2952
                    bool _S712 = restirLight_0(_S711, _S616, _S710.x_9, p_23, n_20, &wi_12, &dist_11, &cosi_7, &g_4, &plsa_5, kernelContext_55);


                    bool _S713 = !_S710.occ_0;

#line 2955
                    if(_S713)
                    {

#line 2955
                        guidedUsed_0 = true;

#line 2955
                    }
                    else
                    {

#line 2955
                        guidedUsed_0 = alive_0;

#line 2955
                    }

#line 2955
                    if(guidedUsed_0)
                    {
                        float3 wiL_11 = float3(dot(wi_12, T_2), dot(wi_12, B_2), cosi_7);

#line 2957
                        thread Surface_0 _S714 = surf_3;

#line 2957
                        float _S715 = restirMis_0(&_S714, woL_8, wiL_11, plsa_5);

#line 2957
                        thread Surface_0 _S716 = surf_3;

#line 2957
                        Lobes_0 _S717 = evalLobes_0(&_S716, woL_8, wiL_11, kernelContext_55);

#line 2957
                        float3 _S718 = float3((_S715 * _S710.W_0)) ;


                        float3 cd_2 = thr_4 * _S717.diffuse_0 * g_4 * _S718;
                        float3 cs_3 = thr_4 * _S717.specular_1 * g_4 * _S718;
                        if(_S713)
                        {
                            float3 _S719 = cd_2 + cs_3;

#line 2964
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, _S719, cd_2, cs_3, kernelContext_55);
                            if(alive_0)
                            {

#line 2965
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_55->emitters_0[_S711 * 16U + 15U]), _S719, kernelContext_55);

#line 2965
                            }

#line 2962
                        }

#line 2968
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S710.occ_0)
                            {

#line 2972
                                qFinal_0 = 0.0f;

#line 2972
                            }
                            else
                            {

#line 2972
                                qFinal_0 = vv_0;

#line 2972
                            }

#line 2972
                            st_2->visLit_0 = st_2->visLit_0 + qFinal_0;
                            float3 _S720 = cd_2 / float3(cosi_7) ;

#line 2973
                            float3 _S721 = cs_3 / float3(cosi_7) ;

#line 2973
                            float3 _S722 = wi_12;

#line 2973
                            if(_S710.occ_0)
                            {

#line 2973
                                us_0 = 0.0f;

#line 2973
                            }
                            else
                            {

#line 2973
                                us_0 = 1.0f;

#line 2973
                            }

#line 2973
                            if(_S710.occ_0)
                            {

#line 2973
                                g1_0 = 0.0f;

#line 2973
                            }
                            else
                            {

#line 2973
                                g1_0 = cosi_7;

#line 2973
                            }

#line 2973
                            addSlot_0(pixel_10, 3U, _S720, _S721, _S722, us_0, g1_0, kernelContext_55);

#line 2968
                        }

#line 2955
                    }

#line 2949
                }

#line 2946
            }

#line 2979
            float chooseLight_0 = Rng_next_0(&rng_6);
            if(reDI_0)
            {

#line 2980
                if(hasEnv_0)
                {

#line 2980
                    qFinal_0 = 1.0f;

#line 2980
                }
                else
                {

#line 2980
                    qFinal_0 = 0.0f;

#line 2980
                }

#line 2980
            }
            else
            {

#line 2980
                qFinal_0 = envPickP_0;

#line 2980
            }
            if(hasEnv_0)
            {

#line 2981
                guidedUsed_0 = chooseLight_0 < qFinal_0;

#line 2981
            }
            else
            {

#line 2981
                guidedUsed_0 = false;

#line 2981
            }
            if(emitterCount_1 > 0U)
            {

#line 2982
                refracted_0 = !guidedUsed_0;

#line 2982
            }
            else
            {

#line 2982
                refracted_0 = false;

#line 2982
            }

#line 2982
            if(refracted_0)
            {

#line 2982
                _S621 = !reDI_0;

#line 2982
            }
            else
            {

#line 2982
                _S621 = false;

#line 2982
            }

#line 2982
            if(_S621)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_6 < 2U)
                {

#line 2986
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 2986
                }
                else
                {

#line 2987
                    float _S723 = Rng_next_0(&rng_6);

#line 2987
                    float _S724 = Rng_next_0(&rng_6);

#line 2987
                    qLobe_0 = float2(_S723, _S724);

#line 2986
                }


                float ub_1 = qLobe_0.y;

                uint e_4 = sampleAlias_0(kernelContext_55->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_10 = float3(kernelContext_55->emitters_0[e_4], kernelContext_55->emitters_0[e_4 + 1U], kernelContext_55->emitters_0[e_4 + 2U]);
                float3 b_5 = float3(kernelContext_55->emitters_0[e_4 + 3U], kernelContext_55->emitters_0[e_4 + 4U], kernelContext_55->emitters_0[e_4 + 5U]);
                float3 cVert_1 = float3(kernelContext_55->emitters_0[e_4 + 6U], kernelContext_55->emitters_0[e_4 + 7U], kernelContext_55->emitters_0[e_4 + 8U]);
                float su_2 = sqrt(qLobe_0.x);


                float3 toL_4 = a_10 * float3((1.0f - su_2))  + b_5 * float3((su_2 * (1.0f - ub_1)))  + cVert_1 * float3((su_2 * ub_1))  - p_23;
                float d2_2 = dot(toL_4, toL_4);
                float dist_12 = sqrt(d2_2);
                float3 wi_13 = toL_4 / float3(dist_12) ;
                float cosi_8 = dot(n_20, wi_13);
                float cosl_2 = dot(normalize(cross(b_5 - a_10, cVert_1 - a_10)), - wi_13);
                uint _S725 = e_4 + 15U;

#line 3004
                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_55->emitters_0[_S725]);
                if(cosi_8 > 0.0f)
                {

#line 3005
                    ok_0 = cosl_2 > 9.9999997473787516e-06f;

#line 3005
                }
                else
                {

#line 3005
                    ok_0 = false;

#line 3005
                }

#line 3005
                if(ok_0)
                {

#line 3005
                    ok_1 = sp_2 > 0.0f;

#line 3005
                }
                else
                {

#line 3005
                    ok_1 = false;

#line 3005
                }

#line 3005
                if(ok_1)
                {

#line 3005
                    refracted_1 = ((as_type<uint>((kernelContext_55->emitters_0[e_4 + 14U]))) & _S616) != 0U;

#line 3005
                }
                else
                {

#line 3005
                    refracted_1 = false;

#line 3005
                }

#line 3005
                if(refracted_1)
                {

#line 3005
                    bool _S726 = occluded_0(p_23, wi_13, dist_12 * 0.99900001287460327f, kernelContext_55);


                    if(alive_0)
                    {

#line 3008
                        haveShadow_0 = _S456;

#line 3008
                    }
                    else
                    {

#line 3008
                        haveShadow_0 = false;

#line 3008
                    }
                    bool _S727 = !_S726;

#line 3009
                    bool _S728;

#line 3009
                    if(_S727)
                    {

#line 3009
                        _S728 = true;

#line 3009
                    }
                    else
                    {

#line 3009
                        _S728 = haveShadow_0;

#line 3009
                    }

#line 3009
                    if(_S728)
                    {
                        float pl_6 = (1.0f - envPickP_0) * kernelContext_55->emitters_0[e_4 + 13U] * d2_2 / (kernelContext_55->emitters_0[e_4 + 12U] * cosl_2);
                        float3 wiL_12 = float3(dot(wi_13, T_2), dot(wi_13, B_2), cosi_8);

#line 3012
                        thread Surface_0 _S729 = surf_3;

#line 3012
                        float _S730 = reflectivePdf_0(&_S729, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 3014
                            us_0 = 1.0f;

#line 3014
                        }
                        else
                        {

#line 3014
                            float _S731 = pl_6 * pl_6;

#line 3014
                            us_0 = _S731 / (_S731 + _S730 * _S730);

#line 3014
                        }
                        float3 leE_2 = float3(kernelContext_55->emitters_0[e_4 + 9U], kernelContext_55->emitters_0[e_4 + 10U], kernelContext_55->emitters_0[e_4 + 11U]) * float3(sp_2) ;

#line 3015
                        thread Surface_0 _S732 = surf_3;

#line 3015
                        Lobes_0 _S733 = evalLobes_0(&_S732, woL_8, wiL_12, kernelContext_55);
                        thread Lobes_0 l_9 = _S733;
                        float3 _S734 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3017
                        (&l_9)->diffuse_0 = _S734;

#line 3017
                        float3 _S735 = float3(pl_6) ;
                        float3 cd_3 = thr_4 * _S734 * leE_2 / _S735 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_4 * (&l_9)->specular_1 * leE_2 / _S735 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S727)
                        {

#line 3020
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_3 + cs_4, cd_3, cs_4, kernelContext_55);

#line 3020
                        }

                        if(haveShadow_0)
                        {
                            float3 _S736 = cd_3 + cs_4;

#line 3024
                            float vv_1 = lum_0(_S736);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S726)
                            {

#line 3026
                                g1_0 = 0.0f;

#line 3026
                            }
                            else
                            {

#line 3026
                                g1_0 = vv_1;

#line 3026
                            }

#line 3026
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;

#line 3026
                            float3 _S737 = float3(cosi_8) ;
                            float3 _S738 = cd_3 / _S737;

#line 3027
                            float3 _S739 = cs_4 / _S737;

#line 3027
                            if(_S726)
                            {

#line 3027
                                pTree_0 = 0.0f;

#line 3027
                            }
                            else
                            {

#line 3027
                                pTree_0 = 1.0f;

#line 3027
                            }

#line 3027
                            if(_S726)
                            {

#line 3027
                                pEnvCat_0 = 0.0f;

#line 3027
                            }
                            else
                            {

#line 3027
                                pEnvCat_0 = cosi_8;

#line 3027
                            }

#line 3027
                            addSlot_0(pixel_10, 3U, _S738, _S739, wi_13, pTree_0, pEnvCat_0, kernelContext_55);
                            if(_S727)
                            {

#line 3028
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_55->emitters_0[_S725]), _S736, kernelContext_55);

#line 3028
                            }

#line 3022
                        }

#line 3009
                    }

#line 3005
                }

#line 2982
            }

#line 3035
            if(guidedUsed_0)
            {

                if(depth_6 < 2U)
                {

#line 3038
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_6 * 2U);

#line 3038
                }
                else
                {

#line 3039
                    float _S740 = Rng_next_0(&rng_6);

#line 3039
                    float _S741 = Rng_next_0(&rng_6);

#line 3039
                    qLobe_0 = float2(_S740, _S741);

#line 3038
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_1;
                thread float3 leE_3;

#line 3043
                float3 _S742 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_1, &leE_3, kernelContext_55);

                float cosi_9 = dot(n_20, _S742);
                if(pdfE_1 > 0.0f)
                {

#line 3046
                    ok_0 = cosi_9 > 0.0f;

#line 3046
                }
                else
                {

#line 3046
                    ok_0 = false;

#line 3046
                }

#line 3046
                if(ok_0)
                {

#line 3046
                    bool _S743 = occluded_0(p_23, _S742, 1.00000001504746622e+30f, kernelContext_55);


                    if(alive_0)
                    {

#line 3049
                        haveShadow_0 = _S456;

#line 3049
                    }
                    else
                    {

#line 3049
                        haveShadow_0 = false;

#line 3049
                    }
                    bool _S744 = !_S743;

#line 3050
                    if(_S744)
                    {

#line 3050
                        ok_1 = true;

#line 3050
                    }
                    else
                    {

#line 3050
                        ok_1 = haveShadow_0;

#line 3050
                    }

#line 3050
                    if(ok_1)
                    {
                        float pl_7 = qFinal_0 * pdfE_1;
                        float3 wiL_13 = float3(dot(_S742, T_2), dot(_S742, B_2), cosi_9);

#line 3053
                        thread Surface_0 _S745 = surf_3;

#line 3053
                        float _S746 = reflectivePdf_0(&_S745, woL_8, wiL_13);

                        if(nrcCut_0)
                        {

#line 3055
                            us_0 = 1.0f;

#line 3055
                        }
                        else
                        {

#line 3055
                            float _S747 = pl_7 * pl_7;

#line 3055
                            us_0 = _S747 / (_S747 + _S746 * _S746);

#line 3055
                        }

#line 3055
                        thread Surface_0 _S748 = surf_3;

#line 3055
                        Lobes_0 _S749 = evalLobes_0(&_S748, woL_8, wiL_13, kernelContext_55);
                        thread Lobes_0 l_10 = _S749;
                        float3 _S750 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3057
                        (&l_10)->diffuse_0 = _S750;

#line 3057
                        float3 _S751 = float3(pl_7) ;
                        float3 cd_4 = thr_4 * _S750 * leE_3 / _S751 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_4 * (&l_10)->specular_1 * leE_3 / _S751 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S744)
                        {

#line 3060
                            Parts_addLight_0(&st_2->parts_0, depth_6, cls_4, cd_4 + cs_5, cd_4, cs_5, kernelContext_55);

#line 3060
                        }

                        if(haveShadow_0)
                        {
                            float3 _S752 = cd_4 + cs_5;

#line 3064
                            float vv_2 = lum_0(_S752);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S743)
                            {

#line 3066
                                g1_0 = 0.0f;

#line 3066
                            }
                            else
                            {

#line 3066
                                g1_0 = vv_2;

#line 3066
                            }

#line 3066
                            st_2->visLit_0 = st_2->visLit_0 + g1_0;
                            if(kernelContext_55->params_0[int(41)] == 0U)
                            {

#line 3067
                                float3 _S753 = float3(cosi_9) ;
                                float3 _S754 = cd_4 / _S753;

#line 3068
                                float3 _S755 = cs_5 / _S753;

#line 3068
                                if(_S743)
                                {

#line 3068
                                    pTree_0 = 0.0f;

#line 3068
                                }
                                else
                                {

#line 3068
                                    pTree_0 = 1.0f;

#line 3068
                                }

#line 3068
                                if(_S743)
                                {

#line 3068
                                    pEnvCat_0 = 0.0f;

#line 3068
                                }
                                else
                                {

#line 3068
                                    pEnvCat_0 = cosi_9;

#line 3068
                                }

#line 3068
                                addSlot_0(pixel_10, 3U, _S754, _S755, _S742, pTree_0, pEnvCat_0, kernelContext_55);

#line 3067
                            }

                            if(_S744)
                            {

#line 3069
                                addLightGroup_0(pixel_10, kernelContext_55->params_0[int(110)] & 7U, _S752, kernelContext_55);

#line 3069
                            }

#line 3062
                        }

#line 3050
                    }

#line 3046
                }

#line 3035
            }

#line 2527
        }

#line 3077
        if(nrcCut_0)
        {

            float3 _S756 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3080
            float3 _S757 = nrcQuery_0(p_23, n_20, kernelContext_55);

#line 3080
            Parts_add_0(&st_2->parts_0, depth_6, cls_4, _S756 * _S757, kernelContext_55);

#line 3080
            lambda_1 = lambda_2;

#line 3080
            alive_0 = false;

#line 3080
            thr_1 = thr_4;

            break;
        }



        bool _S758 = depth_6 < 2U;
        if(_S758)
        {

#line 3088
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_6 * 2U);

#line 3088
        }
        else
        {

#line 3089
            float _S759 = Rng_next_0(&rng_6);

#line 3089
            float _S760 = Rng_next_0(&rng_6);

#line 3089
            qLobe_0 = float2(_S759, _S760);

#line 3088
        }

        float lobe_0 = qLobe_0.x;

#line 3090
        float2 qBsdf_0;

        if(_S758)
        {

#line 3092
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_6 * 2U);

#line 3092
        }
        else
        {

#line 3093
            float _S761 = Rng_next_0(&rng_6);

#line 3093
            float _S762 = Rng_next_0(&rng_6);

#line 3093
            qBsdf_0 = float2(_S761, _S762);

#line 3092
        }

        float u1_7 = qBsdf_0.x;
        float u2_7 = qBsdf_0.y;
        float u3_1 = qLobe_0.y;
        float coatBaseScale_0 = (1.0f - (&surf_3)->coatAtten_0) / max(1.0f - (&surf_3)->coatP_0, 9.9999997473787516e-05f);
        float diffMsScale_0 = (1.0f - (&surf_3)->fSelEval_0) / max(1.0f - fSel_4, 9.9999997473787516e-05f);

#line 3104
        if(sssCompiled_0)
        {

#line 3104
            _S620 = pSssBranch_0 > 0.0f;

#line 3104
        }
        else
        {

#line 3104
            _S620 = false;

#line 3104
        }

#line 3104
        if(_S620)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_4;
            float _S763 = pBase_0 * (1.0f - metallic_4);

#line 3112
            float pTrans_0 = _S763 * transmission_2;
            float pSpec_0 = _S763 * (1.0f - transmission_2) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_12 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_0 = dot(woL_8, h_12);
                float3 wiL_14 = float3((2.0f * woh_0))  * h_12 - woL_8;
                float _S764 = wiL_14.z;
                float3 _S765 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S764, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3121
                ok_0 = _S764 > 0.0f;

#line 3121
                refracted_1 = false;

#line 3121
                wiL_7 = wiL_14;

#line 3121
                lobeCls_0 = 1U;

#line 3121
                w_11 = _S765;

#line 3115
            }
            else
            {

#line 3123
                float _S766 = pCoat_0 + pSheen_0;

#line 3123
                if(uLobe_0 < _S766)
                {
                    float3 wiL_15 = cosineLocal_0(u1_7, u2_7);

                    float _S767 = wiL_15.z;

#line 3127
                    float3 _S768 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S767, normalize(woL_8 + wiL_15).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S767 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3127
                    ok_0 = true;

#line 3127
                    refracted_1 = false;

#line 3127
                    wiL_7 = wiL_15;

#line 3127
                    lobeCls_0 = 1U;

#line 3127
                    w_11 = _S768;

#line 3123
                }
                else
                {



                    float _S769 = _S766 + pMetal_0;

#line 3129
                    if(uLobe_0 < _S769)
                    {
                        float3 h_13 = sampleVndfAniso_0(woL_8, alphaX_1, _S564, u1_7, u2_7);
                        float woh_1 = dot(woL_8, h_13);
                        float3 wiL_16 = float3((2.0f * woh_1))  * h_13 - woL_8;
                        bool _S770 = (wiL_16.z) > 0.0f;
                        float3 _S771 = schlick_0(albedo_6, woh_1);

#line 3135
                        float _S772 = woL_8.z;

#line 3135
                        thread Surface_0 _S773 = surf_3;

#line 3135
                        float3 _S774 = multiscatterFactor_0(&_S773, _S772, kernelContext_55);

#line 3135
                        float3 _S775 = _S771 * _S774 * float3(G1Aniso_0(wiL_16, alphaX_1, _S564))  * float3(coatBaseScale_0) ;

#line 3135
                        ok_0 = _S770;

#line 3135
                        refracted_1 = false;

#line 3135
                        wiL_7 = wiL_16;

#line 3135
                        lobeCls_0 = 1U;

#line 3135
                        w_11 = _S775;

#line 3129
                    }
                    else
                    {

#line 3137
                        float _S776 = _S769 + pTrans_0;

#line 3137
                        if(uLobe_0 < _S776)
                        {
                            float3 h_14 = sampleVndfAniso_0(woL_8, alphaX_1, _S564, u1_7, u2_7);
                            float woh_2 = dot(woL_8, h_14);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_17 = float3((2.0f * woh_2))  * h_14 - woL_8;

                                float3 _S777 = float3((G1Aniso_0(wiL_17, alphaX_1, _S564) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3145
                                ok_0 = (wiL_17.z) > 0.0f;

#line 3145
                                refracted_1 = false;

#line 3145
                                wiL_7 = wiL_17;

#line 3145
                                lobeCls_0 = 1U;

#line 3145
                                w_11 = _S777;

#line 3141
                            }
                            else
                            {

#line 3149
                                float r_13 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_13 * r_13 * (1.0f - woh_2 * woh_2);

#line 3150
                                float3 _S778 = float3(r_13) ;
                                float3 wiL_18 = - woL_8 * _S778 + float3((r_13 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_14;
                                if((wiL_18.z) < 0.0f)
                                {

#line 3152
                                    guidedUsed_0 = k_8 > 0.0f;

#line 3152
                                }
                                else
                                {

#line 3152
                                    guidedUsed_0 = false;

#line 3152
                                }


                                float3 _S779 = albedo_6 * float3(G1Aniso_0(wiL_18, alphaX_1, _S564))  * _S778 * _S778 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3155
                                ok_0 = guidedUsed_0;

#line 3155
                                refracted_1 = true;

#line 3155
                                wiL_7 = wiL_18;

#line 3155
                                lobeCls_0 = 2U;

#line 3155
                                w_11 = _S779;

#line 3141
                            }

#line 3137
                        }
                        else
                        {

#line 3158
                            if(uLobe_0 < (_S776 + pSpec_0))
                            {
                                float3 h_15 = sampleVndfAniso_0(woL_8, alphaX_1, _S564, u1_7, u2_7);
                                float woh_3 = dot(woL_8, h_15);
                                float3 wiL_19 = float3((2.0f * woh_3))  * h_15 - woL_8;

                                float3 _S780 = float3((fresnelDielectric_0(woh_3, ior_4) / fSel_4 * G1Aniso_0(wiL_19, alphaX_1, _S564) * coatBaseScale_0)) ;

#line 3164
                                ok_0 = (wiL_19.z) > 0.0f;

#line 3164
                                wiL_7 = wiL_19;

#line 3164
                                lobeCls_0 = 1U;

#line 3164
                                w_11 = _S780;

#line 3158
                            }
                            else
                            {

#line 3168
                                float3 _S781 = cosineLocal_0(u1_7, u2_7);
                                float3 _S782 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3169
                                ok_0 = true;

#line 3169
                                wiL_7 = _S781;

#line 3169
                                lobeCls_0 = 0U;

#line 3169
                                w_11 = _S782;

#line 3158
                            }

#line 3158
                            refracted_1 = false;

#line 3137
                        }

#line 3129
                    }

#line 3123
                }

#line 3115
            }

#line 3104
        }
        else
        {

#line 3177
            if(layeredBsdfCompiled_0)
            {
                if(_S758)
                {

#line 3179
                    if(((&surf_3)->coat_0) > 0.0f)
                    {

#line 3179
                        guidedUsed_0 = true;

#line 3179
                    }
                    else
                    {

#line 3179
                        guidedUsed_0 = ((&surf_3)->sheenP_0) > 0.0f;

#line 3179
                    }

#line 3179
                }
                else
                {

#line 3179
                    guidedUsed_0 = false;

#line 3179
                }

#line 3179
                float2 qLayer_0;
                if(guidedUsed_0)
                {

#line 3180
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_6 * 2U);

#line 3180
                }
                else
                {

#line 3180
                    qLayer_0 = float2(1.0f, 1.0f);

#line 3180
                }

                if(((&surf_3)->coat_0) > 0.0f)
                {

#line 3182
                    if(_S758)
                    {

#line 3182
                        qFinal_0 = qLayer_0.x;

#line 3182
                    }
                    else
                    {

#line 3182
                        float _S783 = Rng_next_0(&rng_6);

#line 3182
                        qFinal_0 = _S783;

#line 3182
                    }

#line 3182
                }
                else
                {

#line 3182
                    qFinal_0 = 1.0f;

#line 3182
                }
                if(((&surf_3)->sheenP_0) > 0.0f)
                {

#line 3183
                    if(_S758)
                    {

#line 3183
                        us_0 = qLayer_0.y;

#line 3183
                    }
                    else
                    {

#line 3183
                        float _S784 = Rng_next_0(&rng_6);

#line 3183
                        us_0 = _S784;

#line 3183
                    }

#line 3183
                }
                else
                {

#line 3183
                    us_0 = 1.0f;

#line 3183
                }

#line 3177
            }
            else
            {

#line 3177
                qFinal_0 = 1.0f;

#line 3177
                us_0 = 1.0f;

#line 3177
            }

#line 3185
            if(layeredBsdfCompiled_0)
            {

#line 3185
                guidedUsed_0 = qFinal_0 < ((&surf_3)->coatP_0);

#line 3185
            }
            else
            {

#line 3185
                guidedUsed_0 = false;

#line 3185
            }

#line 3185
            if(guidedUsed_0)
            {
                float3 h_16 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_7, u2_7);
                float woh_4 = dot(woL_8, h_16);
                float3 wiL_20 = float3((2.0f * woh_4))  * h_16 - woL_8;
                float _S785 = wiL_20.z;
                float3 _S786 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S785, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3191
                ok_0 = _S785 > 0.0f;

#line 3191
                refracted_1 = false;

#line 3191
                wiL_7 = wiL_20;

#line 3191
                lobeCls_0 = 1U;

#line 3191
                w_11 = _S786;

#line 3185
            }
            else
            {

#line 3193
                if(layeredBsdfCompiled_0)
                {

#line 3193
                    refracted_0 = us_0 < ((&surf_3)->sheenP_0);

#line 3193
                }
                else
                {

#line 3193
                    refracted_0 = false;

#line 3193
                }

#line 3193
                if(refracted_0)
                {

                    float3 wiL_21 = cosineLocal_0(u1_7, u2_7);

                    float _S787 = wiL_21.z;

#line 3198
                    float3 _S788 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S787, normalize(woL_8 + wiL_21).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S787 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3198
                    ok_0 = true;

#line 3198
                    refracted_1 = false;

#line 3198
                    wiL_7 = wiL_21;

#line 3198
                    lobeCls_0 = 1U;

#line 3198
                    w_11 = _S788;

#line 3193
                }
                else
                {

#line 3200
                    if(lobe_0 < metallic_4)
                    {
                        if(layeredBsdfCompiled_0)
                        {

#line 3202
                            wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S564, u1_7, u2_7);

#line 3202
                        }
                        else
                        {

#line 3202
                            wiL_7 = sampleVndf_0(woL_8, _S564, u1_7, u2_7);

#line 3202
                        }
                        float woh_5 = dot(woL_8, wiL_7);
                        float3 wiL_22 = float3((2.0f * woh_5))  * wiL_7 - woL_8;
                        float _S789 = wiL_22.z;

#line 3205
                        bool _S790 = _S789 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3207
                            _S621 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3207
                        }
                        else
                        {

#line 3207
                            _S621 = false;

#line 3207
                        }

#line 3207
                        if(_S621)
                        {

#line 3207
                            w_11 = mix(fM_0, evalThinFilmFresnelRgb_0(woh_5, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 1.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3207
                        }
                        else
                        {

#line 3207
                            w_11 = fM_0;

#line 3207
                        }

                        if(layeredBsdfCompiled_0)
                        {

#line 3209
                            g1_0 = G1Aniso_0(wiL_22, alphaX_1, _S564);

#line 3209
                        }
                        else
                        {

#line 3209
                            g1_0 = G1_0(max(_S789, 0.0f), _S564);

#line 3209
                        }
                        float _S791 = woL_8.z;

#line 3210
                        thread Surface_0 _S792 = surf_3;

#line 3210
                        float3 _S793 = multiscatterFactor_0(&_S792, _S791, kernelContext_55);

#line 3210
                        float3 _S794 = w_11 * _S793 * float3(g1_0)  * float3(coatBaseScale_0) ;

#line 3210
                        ok_0 = _S790;

#line 3210
                        refracted_1 = false;

#line 3210
                        wiL_7 = wiL_22;

#line 3210
                        lobeCls_0 = 1U;

#line 3210
                        w_11 = _S794;

#line 3200
                    }
                    else
                    {

#line 3212
                        if(transmissionCompiled_0)
                        {

#line 3212
                            _S621 = lobe_0 < (metallic_4 + (1.0f - metallic_4) * transmission_2);

#line 3212
                        }
                        else
                        {

#line 3212
                            _S621 = false;

#line 3212
                        }

#line 3212
                        if(_S621)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3214
                                wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S564, u1_7, u2_7);

#line 3214
                            }
                            else
                            {

#line 3214
                                wiL_7 = sampleVndf_0(woL_8, _S564, u1_7, u2_7);

#line 3214
                            }
                            float woh_6 = dot(woL_8, wiL_7);
                            float fDie_0 = fresnelDielectric_0(woh_6, eta_3);
                            if(layeredBsdfCompiled_0)
                            {

#line 3217
                                ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3217
                            }
                            else
                            {

#line 3217
                                ok_0 = false;

#line 3217
                            }
                            if(ok_0)
                            {

#line 3218
                                w_11 = mix(float3(fDie_0) , evalThinFilmFresnelRgb_0(woh_6, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3218
                            }
                            else
                            {

#line 3218
                                w_11 = float3(fDie_0) ;

#line 3218
                            }

                            if(u3_1 < fDie_0)
                            {
                                float3 wiL_23 = float3((2.0f * woh_6))  * wiL_7 - woL_8;
                                float _S795 = wiL_23.z;

#line 3223
                                bool _S796 = _S795 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3224
                                    g1_0 = G1Aniso_0(wiL_23, alphaX_1, _S564);

#line 3224
                                }
                                else
                                {

#line 3224
                                    g1_0 = G1_0(max(_S795, 0.0f), _S564);

#line 3224
                                }
                                float3 _S797 = w_11 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((g1_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3225
                                ok_1 = _S796;

#line 3225
                                refracted_1 = false;

#line 3225
                                wiL_8 = wiL_23;

#line 3225
                                lobeCls_0 = 1U;

#line 3225
                                w_12 = _S797;

#line 3220
                            }
                            else
                            {

#line 3229
                                float r_14 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_14 * r_14 * (1.0f - woh_6 * woh_6);
                                float3 wiL_24 = - woL_8 * float3(r_14)  + float3((r_14 * woh_6 - sqrt(max(k_9, 0.0f))))  * wiL_7;
                                float _S798 = wiL_24.z;

#line 3232
                                if(_S798 < 0.0f)
                                {

#line 3232
                                    ok_1 = k_9 > 0.0f;

#line 3232
                                }
                                else
                                {

#line 3232
                                    ok_1 = false;

#line 3232
                                }



                                if(layeredBsdfCompiled_0)
                                {

#line 3236
                                    g1_0 = G1Aniso_0(wiL_24, alphaX_1, _S564);

#line 3236
                                }
                                else
                                {

#line 3236
                                    g1_0 = G1_0(max(abs(_S798), 0.0f), _S564);

#line 3236
                                }
                                float3 _S799 = albedo_6 * ((float3(1.0f)  - w_11) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((g1_0 * r_14 * r_14 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3237
                                refracted_1 = true;

#line 3237
                                wiL_8 = wiL_24;

#line 3237
                                lobeCls_0 = 2U;

#line 3237
                                w_12 = _S799;

#line 3220
                            }

#line 3220
                            ok_0 = ok_1;

#line 3220
                            wiL_7 = wiL_8;

#line 3220
                            w_11 = w_12;

#line 3212
                        }
                        else
                        {

#line 3240
                            if(u3_1 < fSel_4)
                            {
                                if(layeredBsdfCompiled_0)
                                {

#line 3242
                                    wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S564, u1_7, u2_7);

#line 3242
                                }
                                else
                                {

#line 3242
                                    wiL_7 = sampleVndf_0(woL_8, _S564, u1_7, u2_7);

#line 3242
                                }
                                float woh_7 = dot(woL_8, wiL_7);
                                float3 wiL_25 = float3((2.0f * woh_7))  * wiL_7 - woL_8;
                                float _S800 = wiL_25.z;

#line 3245
                                bool _S801 = _S800 > 0.0f;
                                float3 fD_0 = float3(fresnelDielectric_0(woh_7, ior_4)) ;
                                if(layeredBsdfCompiled_0)
                                {

#line 3247
                                    ok_0 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3247
                                }
                                else
                                {

#line 3247
                                    ok_0 = false;

#line 3247
                                }

#line 3247
                                if(ok_0)
                                {

#line 3247
                                    w_11 = mix(fD_0, evalThinFilmFresnelRgb_0(woh_7, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_6), float3((&surf_3)->iridescence_0) );

#line 3247
                                }
                                else
                                {

#line 3247
                                    w_11 = fD_0;

#line 3247
                                }

                                if(layeredBsdfCompiled_0)
                                {

#line 3249
                                    g1_0 = G1Aniso_0(wiL_25, alphaX_1, _S564);

#line 3249
                                }
                                else
                                {

#line 3249
                                    g1_0 = G1_0(max(_S800, 0.0f), _S564);

#line 3249
                                }
                                float3 _S802 = w_11 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((g1_0 * coatBaseScale_0)) ;

#line 3250
                                ok_0 = _S801;

#line 3250
                                wiL_7 = wiL_25;

#line 3250
                                lobeCls_0 = 1U;

#line 3250
                                w_11 = _S802;

#line 3240
                            }
                            else
                            {

#line 3254
                                float3 _S803 = cosineLocal_0(u1_7, u2_7);
                                float3 _S804 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3255
                                ok_0 = true;

#line 3255
                                wiL_7 = _S803;

#line 3255
                                lobeCls_0 = 0U;

#line 3255
                                w_11 = _S804;

#line 3240
                            }

#line 3240
                            refracted_1 = false;

#line 3212
                        }

#line 3200
                    }

#line 3193
                }

#line 3185
            }

#line 3104
        }

#line 3262
        if(hasGuideCell_0)
        {


            float _S805 = Rng_next_0(&rng_6);

#line 3266
            if(_S805 < 0.5f)
            {

                thread float gPdf_0;
                float3 wiW_0 = guideSample_0(guideGrid_1, gCellBase_0, gTotalW_0, u1_7, u2_7, &gPdf_0);
                float _S806 = dot(wiW_0, n_20);

#line 3271
                float3 gWiL_0 = float3(dot(wiW_0, T_2), dot(wiW_0, B_2), _S806);
                if(_S806 <= 9.9999997473787516e-05f)
                {

#line 3272
                    guidedUsed_0 = true;

#line 3272
                }
                else
                {

#line 3272
                    guidedUsed_0 = (dot(wiW_0, ng_2)) <= 0.0f;

#line 3272
                }

#line 3272
                if(guidedUsed_0)
                {

#line 3272
                    lobeCls_1 = lobeCls_0;

#line 3272
                    refracted_0 = refracted_1;

#line 3272
                    qFinal_0 = 0.0f;

#line 3272
                    wiL_8 = wiL_7;

#line 3272
                    w_12 = w_11;

#line 3272
                }
                else
                {

#line 3272
                    thread Surface_0 _S807 = surf_3;

#line 3272
                    float _S808 = reflectivePdf_0(&_S807, woL_8, gWiL_0);

#line 3282
                    float qFinal_1 = 0.5f * _S808 + 0.5f * gPdf_0;

#line 3282
                    thread Surface_0 _S809 = surf_3;

#line 3282
                    Lobes_0 _S810 = evalLobes_0(&_S809, woL_8, gWiL_0, kernelContext_55);

                    float3 _S811 = (_S810.diffuse_0 + _S810.specular_1) / float3(max(qFinal_1, 9.999999960041972e-13f)) ;

#line 3284
                    lobeCls_1 = 0U;

#line 3284
                    refracted_0 = false;

#line 3284
                    qFinal_0 = qFinal_1;

#line 3284
                    wiL_8 = gWiL_0;

#line 3284
                    w_12 = _S811;

#line 3272
                }

#line 3272
                ok_1 = !guidedUsed_0;

#line 3266
            }
            else
            {

#line 3288
                if(ok_0)
                {

#line 3288
                    guidedUsed_0 = !refracted_1;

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

                    float3 wiW_1 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_20);

#line 3291
                    thread Surface_0 _S812 = surf_3;

#line 3291
                    float _S813 = reflectivePdf_0(&_S812, woL_8, wiL_7);

                    float gPdf_1 = guidePdf_0(guideGrid_1, gCellBase_0, gTotalW_0, wiW_1);
                    float qFinal_2 = 0.5f * _S813 + 0.5f * gPdf_1;

#line 3294
                    thread Surface_0 _S814 = surf_3;

#line 3294
                    Lobes_0 _S815 = evalLobes_0(&_S814, woL_8, wiL_7, kernelContext_55);

                    float3 _S816 = (_S815.diffuse_0 + _S815.specular_1) / float3(max(qFinal_2, 9.999999960041972e-13f)) ;

#line 3296
                    qFinal_0 = qFinal_2;

#line 3296
                    w_12 = _S816;

#line 3288
                }
                else
                {

#line 3288
                    qFinal_0 = 0.0f;

#line 3288
                    w_12 = w_11;

#line 3288
                }

#line 3288
                ok_1 = ok_0;

#line 3288
                lobeCls_1 = lobeCls_0;

#line 3288
                refracted_0 = refracted_1;

#line 3288
                wiL_8 = wiL_7;

#line 3266
            }

#line 3266
            guidedUsed_0 = true;

#line 3262
        }
        else
        {

#line 3262
            ok_1 = ok_0;

#line 3262
            lobeCls_1 = lobeCls_0;

#line 3262
            refracted_0 = refracted_1;

#line 3262
            guidedUsed_0 = false;

#line 3262
            qFinal_0 = 0.0f;

#line 3262
            wiL_8 = wiL_7;

#line 3262
            w_12 = w_11;

#line 3262
        }

#line 3301
        if(!ok_1)
        {

#line 3301
            lambda_1 = lambda_2;

#line 3301
            alive_0 = false;

#line 3301
            thr_1 = thr_4;
            break;
        }

#line 3303
        if(_S456)
        {

#line 3303
            cls_5 = lobeCls_1;

#line 3303
        }
        else
        {

#line 3303
            cls_5 = cls_4;

#line 3303
        }

        st_2->misPrev_0 = !refracted_0;
        if(refracted_0)
        {

#line 3306
            us_0 = 0.0f;

#line 3306
        }
        else
        {

#line 3306
            if(guidedUsed_0)
            {

#line 3306
                us_0 = qFinal_0;

#line 3306
            }
            else
            {

#line 3306
                thread Surface_0 _S817 = surf_3;

#line 3306
                float _S818 = reflectivePdf_0(&_S817, woL_8, wiL_8);

#line 3306
                us_0 = _S818;

#line 3306
            }

#line 3306
        }

#line 3306
        st_2->qPrev_0 = us_0;
        st_2->prevInst_0 = _S454 + 1U;

        float3 dir_5 = normalize(float3(wiL_8.x)  * T_2 + float3(wiL_8.y)  * B_2 + float3(wiL_8.z)  * n_20);

        float side_0 = dot(dir_5, ng_2);
        if(refracted_0)
        {

#line 3312
            _S621 = side_0 >= 0.0f;

#line 3312
        }
        else
        {

#line 3312
            _S621 = side_0 <= 0.0f;

#line 3312
        }

#line 3312
        if(_S621)
        {

#line 3312
            dir_4 = dir_5;

#line 3312
            cls_4 = cls_5;

#line 3312
            lambda_1 = lambda_2;

#line 3312
            alive_0 = false;

#line 3312
            thr_1 = thr_4;
            break;
        }

#line 3314
        if(side_0 > 0.0f)
        {

#line 3314
            sDir_0 = p_23;

#line 3314
        }
        else
        {

#line 3314
            sDir_0 = offsetRayT_0(hit_2, - ng_2, _S470);

#line 3314
        }
        float3 thr_6 = thr_4 * w_12;

        if(depth_6 >= (kernelContext_55->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S819 = Rng_next_0(&rng_6);

#line 3320
            if(_S819 > pr_1)
            {

#line 3320
                org_2 = sDir_0;

#line 3320
                dir_4 = dir_5;

#line 3320
                cls_4 = cls_5;

#line 3320
                lambda_1 = lambda_2;

#line 3320
                alive_0 = false;

#line 3320
                thr_1 = thr_6;
                break;
            }

#line 3321
            thr_1 = thr_6 / float3(pr_1) ;

#line 3317
        }
        else
        {

#line 3317
            thr_1 = thr_6;

#line 3317
        }

#line 1920
        uint _S820 = once_0 + 1U;

#line 1920
        cls_4 = cls_5;

#line 1920
        dir_4 = dir_5;

#line 1920
        org_2 = sDir_0;

#line 1920
        lambda_1 = lambda_2;

#line 1920
        once_0 = _S820;

#line 1920
    }

#line 3325
    st_2->rng_0 = (&rng_6)->state_1;
    st_2->org_0 = org_2;
    st_2->dir_0 = dir_4;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_4;
    st_2->lambda_0 = lambda_1;
    if(depth_6 == 0U)
    {

#line 3331
        _S440 = st_2->gi_0;

#line 3331
    }
    else
    {

#line 3331
        _S440 = false;

#line 3331
    }

#line 3331
    if(_S440)
    {

        uint so_2 = restirScratch_0(pixel_10);

#line 3334
        k_7 = 0U;
        for(;;)
        {

#line 3335
            if(k_7 < 3U)
            {
            }
            else
            {

#line 3335
                break;
            }
            *(kernelContext_55->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_55->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3335
            k_7 = k_7 + 1U;

#line 3335
        }

#line 3340
        *(kernelContext_55->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3331
    }

#line 3342
    return alive_0;
}


#line 34 "shaders/include/wf_state.slang"
void putF_0(uint f_3, uint p_24, float v_9, KernelContext_0 thread* kernelContext_56)
{

#line 34
    uint _S821 = pathCount_0(kernelContext_56);

#line 34
    *(kernelContext_56->state_0+(f_3 * _S821 + p_24)) = (as_type<uint>((v_9)));

#line 34
    return;
}


#line 36
void put3_0(uint f_4, uint p_25, float3 v_10, KernelContext_0 thread* kernelContext_57)
{

#line 36
    putF_0(f_4, p_25, v_10.x, kernelContext_57);

#line 36
    putF_0(f_4 + 1U, p_25, v_10.y, kernelContext_57);

#line 36
    putF_0(f_4 + 2U, p_25, v_10.z, kernelContext_57);

#line 36
    return;
}


#line 44
void storePath_0(const PathState_0 thread* s_16, uint p_26, KernelContext_0 thread* kernelContext_58)
{

#line 44
    uint _S822 = pathCount_0(kernelContext_58);

#line 44
    put3_0(0U, p_26, s_16->org_0, kernelContext_58);

#line 44
    put3_0(3U, p_26, s_16->dir_0, kernelContext_58);

#line 44
    put3_0(6U, p_26, s_16->thr_0, kernelContext_58);

#line 50
    *(kernelContext_58->state_0+(9U * _S822 + p_26)) = s_16->rng_0;
    uint device* _S823 = kernelContext_58->state_0+(10U * _S822 + p_26);

#line 51
    uint _S824 = s_16->cls_0;

#line 51
    uint _S825;
    if(s_16->misPrev_0)
    {

#line 52
        _S825 = 16U;

#line 52
    }
    else
    {

#line 52
        _S825 = 0U;

#line 52
    }

#line 52
    uint _S826 = _S824 | _S825;
    if(s_16->restir_1)
    {

#line 53
        _S825 = 32U;

#line 53
    }
    else
    {

#line 53
        _S825 = 0U;

#line 53
    }

#line 53
    uint _S827 = _S826 | _S825;
    if(s_16->gi_0)
    {

#line 54
        _S825 = 64U;

#line 54
    }
    else
    {

#line 54
        _S825 = 0U;

#line 54
    }

#line 54
    uint _S828 = _S827 | _S825;
    if(s_16->prevTransmissive_0)
    {

#line 55
        _S825 = 128U;

#line 55
    }
    else
    {

#line 55
        _S825 = 0U;

#line 55
    }

#line 51
    *_S823 = (_S828 | _S825) | ((s_16->prevInst_0) << 8U);

#line 51
    putF_0(11U, p_26, s_16->pathLen_0, kernelContext_58);

#line 51
    putF_0(12U, p_26, s_16->qPrev_0, kernelContext_58);

#line 51
    put3_0(13U, p_26, (&s_16->parts_0)->total_0, kernelContext_58);

#line 51
    putF_0(16U, p_26, s_16->lambda_0, kernelContext_58);

#line 61
    *(kernelContext_58->state_0+(17U * _S822 + p_26)) = s_16->prevN_0;

#line 61
    putF_0(18U, p_26, s_16->prevPTree_0, kernelContext_58);

#line 61
    putF_0(19U, p_26, s_16->prevPEnv_0, kernelContext_58);

#line 61
    bool _S829;


    if(lightingCompiled_0)
    {

#line 64
        _S829 = kernelContext_58->params_0[int(28)] != 0U;

#line 64
    }
    else
    {

#line 64
        _S829 = false;

#line 64
    }

#line 64
    if(_S829)
    {

#line 64
        put3_0(20U, p_26, (&s_16->parts_0)->directDiffuse_0, kernelContext_58);

#line 64
        put3_0(23U, p_26, (&s_16->parts_0)->indirectDiffuse_0, kernelContext_58);

#line 64
        put3_0(26U, p_26, (&s_16->parts_0)->specular_0, kernelContext_58);

#line 64
        put3_0(29U, p_26, (&s_16->parts_0)->transmission_0, kernelContext_58);

#line 64
        put3_0(32U, p_26, (&s_16->parts_0)->emission_0, kernelContext_58);

#line 64
        putF_0(35U, p_26, s_16->visLit_0, kernelContext_58);

#line 64
        putF_0(36U, p_26, s_16->visTotal_0, kernelContext_58);

#line 64
    }

#line 74
    return;
}


#line 3382 "shaders/include/pt_core.slang"
float3 giFinish_0(float3 pathTotal_0, uint pixel_11, KernelContext_0 thread* kernelContext_59)
{
    uint co_3 = restirBase_0(pixel_11, kernelContext_59->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_11);
    float wsum_5 = *(kernelContext_59->restir_0+so_3);
    float m_1 = *(kernelContext_59->restir_0+(so_3 + 1U)) + 1.0f;
    float _S830 = *(kernelContext_59->restir_0+(so_3 + 2U));
    float3 _S831 = float3(*(kernelContext_59->restir_0+(so_3 + 3U)), *(kernelContext_59->restir_0+(so_3 + 4U)), *(kernelContext_59->restir_0+(so_3 + 5U)));
    float3 _S832 = float3(*(kernelContext_59->restir_0+(so_3 + 6U)), *(kernelContext_59->restir_0+(so_3 + 7U)), *(kernelContext_59->restir_0+(so_3 + 8U)));
    float3 _S833 = float3(*(kernelContext_59->restir_0+(so_3 + 9U)), *(kernelContext_59->restir_0+(so_3 + 10U)), *(kernelContext_59->restir_0+(so_3 + 11U)));
    float3 _S834 = float3(*(kernelContext_59->restir_0+(so_3 + 12U)), *(kernelContext_59->restir_0+(so_3 + 13U)), *(kernelContext_59->restir_0+(so_3 + 14U)));
    float _S835 = *(kernelContext_59->restir_0+(so_3 + 15U));

#line 3393
    float _S836 = *(kernelContext_59->restir_0+(so_3 + 16U));

#line 3393
    float _S837 = *(kernelContext_59->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_59->restir_0+(so_3 + 18U)), *(kernelContext_59->restir_0+(so_3 + 19U)), *(kernelContext_59->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_59->restir_0+(so_3 + 21U));

#line 3395
    bool own_0;
    if((as_type<uint>((*(kernelContext_59->restir_0+(so_3 + 22U))))) != 0U)
    {

#line 3396
        own_0 = qPrev_1 > 0.0f;

#line 3396
    }
    else
    {

#line 3396
        own_0 = false;

#line 3396
    }
    float3 giTotal_0 = pathTotal_0 - d0_0;

#line 3397
    float pSel_2;

#line 3397
    float wsum_6;

#line 3397
    float W_1;

#line 3397
    float3 lSel_2;

#line 3397
    float3 cSel_2;

#line 3397
    float3 xSel_2;

#line 3397
    float3 nSel_2;

#line 3397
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
            (&r_15)->state_1 = pcg_0(pixel_11 ^ (pcg_0(kernelContext_59->params_0[int(6)] * 2246822507U + 4660U + kernelContext_59->params_0[int(43)] * 1759714724U)));
            float _S838 = Rng_next_0(&r_15);

#line 3409
            if((_S838 * wsum_7) < wOwn_0)
            {


                float3 _S839 = float3(*(kernelContext_59->restir_0+(co_3 + 16U)), *(kernelContext_59->restir_0+(co_3 + 17U)), *(kernelContext_59->restir_0+(co_3 + 18U)));
                float3 _S840 = float3(*(kernelContext_59->restir_0+(co_3 + 19U)), *(kernelContext_59->restir_0+(co_3 + 20U)), *(kernelContext_59->restir_0+(co_3 + 21U)));
                if(_S835 > 9.9999997473787516e-05f)
                {

#line 3415
                    pSel_2 = giTotal_0.x / _S835;

#line 3415
                }
                else
                {

#line 3415
                    pSel_2 = 0.0f;

#line 3415
                }

#line 3415
                if(_S836 > 9.9999997473787516e-05f)
                {

#line 3415
                    wsum_6 = giTotal_0.y / _S836;

#line 3415
                }
                else
                {

#line 3415
                    wsum_6 = 0.0f;

#line 3415
                }

#line 3415
                if(_S837 > 9.9999997473787516e-05f)
                {

#line 3415
                    W_1 = giTotal_0.z / _S837;

#line 3415
                }
                else
                {

#line 3415
                    W_1 = 0.0f;

#line 3415
                }

#line 3415
                float3 _S841 = float3(pSel_2, wsum_6, W_1);

#line 3415
                pSel_2 = pOwn_0;

#line 3415
                lSel_2 = _S841;

#line 3415
                cSel_2 = cOwn_0;

#line 3415
                xSel_2 = _S839;

#line 3415
                nSel_2 = _S840;

#line 3409
            }
            else
            {

#line 3409
                pSel_2 = _S830;

#line 3409
                lSel_2 = _S834;

#line 3409
                cSel_2 = _S831;

#line 3409
                xSel_2 = _S832;

#line 3409
                nSel_2 = _S833;

#line 3409
            }

#line 3409
            wsum_6 = wsum_7;

#line 3403
        }
        else
        {

#line 3403
            pSel_2 = _S830;

#line 3403
            lSel_2 = _S834;

#line 3403
            cSel_2 = _S831;

#line 3403
            xSel_2 = _S832;

#line 3403
            nSel_2 = _S833;

#line 3403
            wsum_6 = wsum_5;

#line 3403
        }

#line 3403
        result_0 = d0_0;

#line 3399
    }
    else
    {

#line 3420
        float3 result_1 = d0_0 + giTotal_0;

#line 3420
        pSel_2 = _S830;

#line 3420
        lSel_2 = _S834;

#line 3420
        cSel_2 = _S831;

#line 3420
        xSel_2 = _S832;

#line 3420
        nSel_2 = _S833;

#line 3420
        wsum_6 = wsum_5;

#line 3420
        result_0 = result_1;

#line 3399
    }

#line 3425
    if(pSel_2 > 0.0f)
    {

#line 3425
        W_1 = wsum_6 / (m_1 * pSel_2);

#line 3425
    }
    else
    {

#line 3425
        W_1 = 0.0f;

#line 3425
    }
    if(!isfinite(W_1))
    {

#line 3426
        own_0 = true;

#line 3426
    }
    else
    {

#line 3426
        own_0 = W_1 < 0.0f;

#line 3426
    }

#line 3426
    if(own_0)
    {

#line 3426
        own_0 = true;

#line 3426
    }
    else
    {

#line 3426
        own_0 = any(isnan(lSel_2));

#line 3426
    }

#line 3426
    if(own_0)
    {

#line 3426
        own_0 = true;

#line 3426
    }
    else
    {

#line 3426
        own_0 = any(isinf(lSel_2));

#line 3426
    }

#line 3426
    if(own_0)
    {


        float3 _S842 = float3(0.0f) ;

#line 3430
        W_1 = 0.0f;

#line 3430
        lSel_2 = _S842;

#line 3430
        pSel_2 = 0.0f;

#line 3426
    }

#line 3432
    float3 result_2 = result_0 + cSel_2 * float3(W_1) ;

#line 3432
    uint k_10 = 0U;
    for(;;)
    {

#line 3433
        if(k_10 < 3U)
        {
        }
        else
        {

#line 3433
            break;
        }
        *(kernelContext_59->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_59->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_59->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 3433
        k_10 = k_10 + 1U;

#line 3433
    }

#line 3439
    *(kernelContext_59->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_59->restir_0+(co_3 + 26U)) = m_1;
    float device* _S843 = kernelContext_59->restir_0+(co_3 + 27U);

#line 3441
    if(pSel_2 > 0.0f)
    {

#line 3441
        k_10 = 1U;

#line 3441
    }
    else
    {

#line 3441
        k_10 = 0U;

#line 3441
    }

#line 3441
    *_S843 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_3, uint pixel_12, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_60)
{

#line 3447
    Parts_0 _S844 = st_3->parts_0;

#line 3447
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 3450
        visLit_1 = st_3->visLit_0;

#line 3450
    }
    else
    {

#line 3450
        visLit_1 = 0.0f;

#line 3450
    }

#line 3450
    float visTotal_1;
    if(lightingCompiled_0)
    {

#line 3451
        visTotal_1 = st_3->visTotal_0;

#line 3451
    }
    else
    {

#line 3451
        visTotal_1 = 0.0f;

#line 3451
    }

#line 3451
    float3 _S845 = (&st_3->parts_0)->total_0;

#line 3451
    bool _S846;

    if(restirCompiled_0)
    {

#line 3453
        _S846 = st_3->gi_0;

#line 3453
    }
    else
    {

#line 3453
        _S846 = false;

#line 3453
    }

#line 3453
    float3 radiance_0;

#line 3453
    if(_S846)
    {


        if((st_3->lambda_0) >= 0.0f)
        {

#line 3458
            *(kernelContext_60->restir_0+(restirScratch_0(pixel_12) + 22U)) = (as_type<float>((0U)));

#line 3457
        }

#line 3457
        float3 _S847 = giFinish_0(_S845, pixel_12, kernelContext_60);

#line 3457
        radiance_0 = _S847;

#line 3453
    }
    else
    {

#line 3453
        radiance_0 = _S845;

#line 3453
    }

#line 3461
    if(any(isnan(radiance_0)))
    {

#line 3461
        _S846 = true;

#line 3461
    }
    else
    {

#line 3461
        _S846 = any(isinf(radiance_0));

#line 3461
    }

#line 3461
    Parts_0 parts_1;

#line 3461
    if(_S846)
    {
        float3 _S848 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 3464
            (&parts_1)->total_0 = _S848;

#line 3464
            (&parts_1)->directDiffuse_0 = _S848;

#line 3464
            (&parts_1)->indirectDiffuse_0 = _S848;

#line 3464
            (&parts_1)->specular_0 = _S848;

#line 3464
            (&parts_1)->transmission_0 = _S848;

#line 3464
            (&parts_1)->emission_0 = _S848;

#line 3464
            visLit_1 = 0.0f;

#line 3464
            visTotal_1 = 0.0f;

#line 3464
        }
        else
        {

#line 3464
            parts_1 = _S844;

#line 3464
        }

#line 3464
        radiance_0 = _S848;

#line 3461
    }
    else
    {

#line 3461
        parts_1 = _S844;

#line 3461
    }

#line 3472
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_60->params_0[int(32)] != 0U)
    {
        float l_11 = lum_0(radiance_0);
        uint _S849 = 3U * pixel_12;

#line 3476
        float device* _S850 = kernelContext_60->pixelStats_0+_S849;

#line 3476
        *_S850 = *_S850 + 1.0f;
        float device* _S851 = kernelContext_60->pixelStats_0+(_S849 + 1U);

#line 3477
        *_S851 = *_S851 + l_11;
        float device* _S852 = kernelContext_60->pixelStats_0+(_S849 + 2U);

#line 3478
        *_S852 = *_S852 + l_11 * l_11;

#line 3473
    }

#line 3481
    if(lightingCompiled_0)
    {

#line 3481
        _S846 = kernelContext_60->params_0[int(28)] != 0U;

#line 3481
    }
    else
    {

#line 3481
        _S846 = false;

#line 3481
    }

#line 3481
    if(_S846)
    {
        uint lo_1 = 89U * pixel_12;

#line 3449
        Parts_0 _S853 = parts_1;

#line 3484
        float3 _S854 = float3(0.0f) ;

#line 3484
        if(any((parts_1.directDiffuse_0) != _S854))
        {
            float device* _S855 = kernelContext_60->lighting_0+lo_1;

#line 3486
            *_S855 = *_S855 + _S853.directDiffuse_0.x;
            float device* _S856 = kernelContext_60->lighting_0+(lo_1 + 1U);

#line 3487
            *_S856 = *_S856 + _S853.directDiffuse_0.y;
            float device* _S857 = kernelContext_60->lighting_0+(lo_1 + 2U);

#line 3488
            *_S857 = *_S857 + _S853.directDiffuse_0.z;

#line 3484
        }

#line 3449
        Parts_0 _S858 = parts_1;

#line 3490
        if(any((parts_1.indirectDiffuse_0) != _S854))
        {
            float device* _S859 = kernelContext_60->lighting_0+(lo_1 + 3U);

#line 3492
            *_S859 = *_S859 + _S858.indirectDiffuse_0.x;
            float device* _S860 = kernelContext_60->lighting_0+(lo_1 + 4U);

#line 3493
            *_S860 = *_S860 + _S858.indirectDiffuse_0.y;
            float device* _S861 = kernelContext_60->lighting_0+(lo_1 + 5U);

#line 3494
            *_S861 = *_S861 + _S858.indirectDiffuse_0.z;

#line 3490
        }

#line 3449
        Parts_0 _S862 = parts_1;

#line 3496
        if(any((parts_1.specular_0) != _S854))
        {
            float device* _S863 = kernelContext_60->lighting_0+(lo_1 + 6U);

#line 3498
            *_S863 = *_S863 + _S862.specular_0.x;
            float device* _S864 = kernelContext_60->lighting_0+(lo_1 + 7U);

#line 3499
            *_S864 = *_S864 + _S862.specular_0.y;
            float device* _S865 = kernelContext_60->lighting_0+(lo_1 + 8U);

#line 3500
            *_S865 = *_S865 + _S862.specular_0.z;

#line 3496
        }

#line 3449
        Parts_0 _S866 = parts_1;

#line 3502
        if(any((parts_1.transmission_0) != _S854))
        {
            float device* _S867 = kernelContext_60->lighting_0+(lo_1 + 9U);

#line 3504
            *_S867 = *_S867 + _S866.transmission_0.x;
            float device* _S868 = kernelContext_60->lighting_0+(lo_1 + 10U);

#line 3505
            *_S868 = *_S868 + _S866.transmission_0.y;
            float device* _S869 = kernelContext_60->lighting_0+(lo_1 + 11U);

#line 3506
            *_S869 = *_S869 + _S866.transmission_0.z;

#line 3502
        }

#line 3449
        Parts_0 _S870 = parts_1;

#line 3508
        if(any((parts_1.emission_0) != _S854))
        {
            float device* _S871 = kernelContext_60->lighting_0+(lo_1 + 12U);

#line 3510
            *_S871 = *_S871 + _S870.emission_0.x;
            float device* _S872 = kernelContext_60->lighting_0+(lo_1 + 13U);

#line 3511
            *_S872 = *_S872 + _S870.emission_0.y;
            float device* _S873 = kernelContext_60->lighting_0+(lo_1 + 14U);

#line 3512
            *_S873 = *_S873 + _S870.emission_0.z;

#line 3508
        }

#line 3514
        if(visLit_1 != 0.0f)
        {

#line 3515
            float device* _S874 = kernelContext_60->lighting_0+(lo_1 + 15U);

#line 3515
            *_S874 = *_S874 + visLit_1;

#line 3514
        }

        if(visTotal_1 != 0.0f)
        {

#line 3517
            float device* _S875 = kernelContext_60->lighting_0+(lo_1 + 16U);

#line 3517
            *_S875 = *_S875 + visTotal_1;

#line 3516
        }

#line 3481
    }

#line 3519
    return;
}

void finishPath_0(const PathState_0 thread* st_4, uint pixel_13, KernelContext_0 thread* kernelContext_61)
{
    thread float3 accRad_1 = float3(0.0f) ;

#line 3524
    finishPathInto_0(st_4, pixel_13, &accRad_1, kernelContext_61);

    uint o_15 = 3U * pixel_13;
    float device* _S876 = kernelContext_61->accum_0+o_15;

#line 3527
    *_S876 = *_S876 + accRad_1.x;
    float device* _S877 = kernelContext_61->accum_0+(o_15 + 1U);

#line 3528
    *_S877 = *_S877 + accRad_1.y;
    float device* _S878 = kernelContext_61->accum_0+(o_15 + 2U);

#line 3529
    *_S878 = *_S878 + accRad_1.z;
    return;
}


#line 11 "shaders/wf_shade.slang"
[[kernel]] void wf_shade(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], uint device* counts_1 [[buffer(24)]], uint device* queueIn_1 [[buffer(22)]], uint device* state_2 [[buffer(20)]], uint device* hits_1 [[buffer(21)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]], uint device* guideGrid_2 [[buffer(27)]], uint device* queueOut_1 [[buffer(23)]], uint device* shadowQueue_1 [[buffer(26)]], float device* pixelStats_1 [[buffer(18)]], float device* accum_1 [[buffer(8)]])
{

#line 11
    thread KernelContext_0 kernelContext_62;

#line 11
    (&kernelContext_62)->params_0 = params_1;

#line 11
    (&kernelContext_62)->counts_0 = counts_1;

#line 11
    (&kernelContext_62)->queueIn_0 = queueIn_1;

#line 11
    (&kernelContext_62)->state_0 = state_2;

#line 11
    (&kernelContext_62)->hits_0 = hits_1;

#line 11
    (&kernelContext_62)->restir_0 = restir_2;

#line 11
    (&kernelContext_62)->lighting_0 = lighting_1;

#line 11
    (&kernelContext_62)->envPixels_0 = envPixels_1;

#line 11
    (&kernelContext_62)->instances_0 = instances_1;

#line 11
    (&kernelContext_62)->indices_0 = indices_1;

#line 11
    (&kernelContext_62)->positions_0 = positions_1;

#line 11
    (&kernelContext_62)->materials_0 = materials_1;

#line 11
    (&kernelContext_62)->uvs_0 = uvs_1;

#line 11
    (&kernelContext_62)->texInfo_0 = texInfo_1;

#line 11
    (&kernelContext_62)->texHeap_0 = texHeap_1;

#line 11
    (&kernelContext_62)->scene_0 = scene_1;

#line 11
    (&kernelContext_62)->lights_0 = lights_1;

#line 11
    (&kernelContext_62)->vnormals_0 = vnormals_1;

#line 11
    (&kernelContext_62)->emitters_0 = emitters_1;

#line 11
    (&kernelContext_62)->emitCdf_0 = emitCdf_1;

#line 11
    (&kernelContext_62)->envMarginal_0 = envMarginal_1;

#line 11
    (&kernelContext_62)->envCond_0 = envCond_1;

#line 11
    (&kernelContext_62)->guideGrid_0 = guideGrid_2;

#line 11
    (&kernelContext_62)->queueOut_0 = queueOut_1;

#line 11
    (&kernelContext_62)->shadowQueue_0 = shadowQueue_1;

#line 11
    (&kernelContext_62)->pixelStats_0 = pixelStats_1;

#line 11
    (&kernelContext_62)->accum_0 = accum_1;

    uint d_10 = params_1[int(30)];
    uint i_8 = tid_0.x;
    if(i_8 >= (*(counts_1+d_10)))
    {

#line 16
        return;
    }

#line 16
    uint _S879 = queuedPath_0(i_8, d_10, &kernelContext_62);

#line 16
    PathState_0 _S880 = loadPath_0(_S879, d_10, &kernelContext_62);

    thread PathState_0 st_5 = _S880;
    uint ho_0 = 5U * _S879;
    uint device* _S881 = (&kernelContext_62)->hits_0+ho_0;

#line 20
    uint inst_6 = *_S881;
    thread Hit_0 h_17;
    bool _S882 = (*_S881) != 4294967295U;

#line 22
    (&h_17)->hit_0 = _S882;

#line 22
    uint _S883;
    if(_S882)
    {

#line 23
        _S883 = inst_6;

#line 23
    }
    else
    {

#line 23
        _S883 = 0U;

#line 23
    }

#line 23
    (&h_17)->inst_4 = _S883;
    (&h_17)->prim_2 = *((&kernelContext_62)->hits_0+(ho_0 + 1U));
    (&h_17)->t_7 = (as_type<float>((*((&kernelContext_62)->hits_0+(ho_0 + 2U)))));
    (&h_17)->bary_2 = float2((as_type<float>((*((&kernelContext_62)->hits_0+(ho_0 + 3U))))), (as_type<float>((*((&kernelContext_62)->hits_0+(ho_0 + 4U))))));
    (&h_17)->hasBary_0 = true;


    uint _S884 = (&kernelContext_62)->params_0[int(6)];

#line 30
    thread Hit_0 _S885 = h_17;

#line 29
    thread ShadowRay_0 shadow_0;

#line 29
    bool _S886 = shadePathCoreGuided_0(&st_5, &_S885, d_10, _S879, _S884, &shadow_0, (&kernelContext_62)->guideGrid_0, &kernelContext_62);

#line 29
    bool cont_0;
    if(_S886)
    {

#line 30
        cont_0 = (d_10 + 1U) < ((&kernelContext_62)->params_0)[int(7)];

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
        thread PathState_0 _S887 = st_5;

#line 31
        storePath_0(&_S887, _S879, &kernelContext_62);



        uint slot_3 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_62)->counts_0+(d_10 + 1U))), 1U, memory_order_relaxed);
        *((&kernelContext_62)->queueOut_0+slot_3) = _S879;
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

            uint sSlot_0 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_62)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_4 = 12U * sSlot_0;
            *((&kernelContext_62)->shadowQueue_0+so_4) = (as_type<uint>(((&shadow_0)->org_1.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 1U)) = (as_type<uint>(((&shadow_0)->org_1.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 2U)) = (as_type<uint>(((&shadow_0)->org_1.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_1)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 4U)) = (as_type<uint>(((&shadow_0)->dir_3.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 5U)) = (as_type<uint>(((&shadow_0)->dir_3.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 6U)) = (as_type<uint>(((&shadow_0)->dir_3.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 7U)) = _S879 << 1U;
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_0.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_0.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_0.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_4 + 11U)) = 0U;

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
            put3_0(13U, _S879, (&(&st_5)->parts_0)->total_0, &kernelContext_62);

#line 62
            uint sSlot_1 = atomic_fetch_add_explicit(((atomic_uint device*)((&kernelContext_62)->counts_0+33U)), 1U, memory_order_relaxed);
            uint so_5 = 12U * sSlot_1;
            *((&kernelContext_62)->shadowQueue_0+so_5) = (as_type<uint>(((&shadow_0)->org_1.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 1U)) = (as_type<uint>(((&shadow_0)->org_1.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 2U)) = (as_type<uint>(((&shadow_0)->org_1.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 3U)) = (as_type<uint>(((&shadow_0)->tmax_1)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 4U)) = (as_type<uint>(((&shadow_0)->dir_3.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 5U)) = (as_type<uint>(((&shadow_0)->dir_3.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 6U)) = (as_type<uint>(((&shadow_0)->dir_3.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 7U)) = (_S879 << 1U) | 1U;
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 8U)) = (as_type<uint>(((&shadow_0)->contrib_0.x)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 9U)) = (as_type<uint>(((&shadow_0)->contrib_0.y)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 10U)) = (as_type<uint>(((&shadow_0)->contrib_0.z)));
            *((&kernelContext_62)->shadowQueue_0+(so_5 + 11U)) = 0U;

#line 56
        }
        else
        {

#line 56
            thread PathState_0 _S888 = st_5;

#line 56
            finishPath_0(&_S888, _S879, &kernelContext_62);

#line 56
        }

#line 31
    }

#line 81
    return;
}

