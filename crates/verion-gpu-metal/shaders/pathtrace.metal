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


#line 43 "shaders/include/pt_core.slang"
struct KernelContext_0
{
    uint device* params_0;
    float device* accum_0;
    float device* pixelStats_0;
    metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_0;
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
    uint device* lights_0;
    float device* vnormals_0;
    float device* emitters_0;
    float device* emitCdf_0;
    float device* envMarginal_0;
    float device* envCond_0;
};


#line 132
float pf_0(uint i_0, KernelContext_0 thread* kernelContext_0)
{

#line 132
    return (as_type<float>((kernelContext_0->params_0[i_0])));
}


#line 3259
bool pixelActive_0(uint p_0, KernelContext_0 thread* kernelContext_1)
{

#line 3259
    float _S1 = pf_0(33U, kernelContext_1);

    if(_S1 <= 0.0f)
    {

#line 3262
        return true;
    }

#line 3263
    uint _S2 = 3U * p_0;

#line 3263
    float device* _S3 = kernelContext_1->pixelStats_0+_S2;

#line 3263
    float n_0 = *_S3;
    if((*_S3) < float(kernelContext_1->params_0[int(34)]))
    {

#line 3265
        return true;
    }

#line 3266
    float mean_0 = *(kernelContext_1->pixelStats_0+(_S2 + 1U)) / n_0;

    float _S4 = sqrt(max(*(kernelContext_1->pixelStats_0+(_S2 + 2U)) / n_0 - mean_0 * mean_0, 0.0f) * n_0 / (n_0 - 1.0f) / n_0);

#line 3268
    float _S5 = pf_0(33U, kernelContext_1);

#line 3268
    return _S4 > (_S5 * max(mean_0, 0.05000000074505806f));
}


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
    uint _S6 = pairId_0 & 7U;
    uint h1_0 = pcg_0(pixelSeed_0 ^ (pairId_0 * 2654435769U + 608135816U));



    return float2(float((h1_0 + sampleIdx_0 * LATTICE_0[_S6].x) >> 8U), float((pcg_0(h1_0 ^ 2246822507U) + sampleIdx_0 * LATTICE_0[_S6].y) >> 8U)) * float2(5.9604644775390625e-08f) ;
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
    float _S7 = q_0.y * fn_0;

#line 1102
    float _S8 = min(floor(_S7), fn_0 - 1.0f);

    float dTheta_0 = 6.2831854820251465f / fn_0;
    float a0_0 = _S8 * dTheta_0 + rot_0;
    float a1_0 = a0_0 + dTheta_0;


    return float2((aperture_0 * sqrt(q_0.x)))  * mix(float2(cos(a0_0), sin(a0_0)), float2(cos(a1_0), sin(a1_0)), float2((_S7 - _S8)) );
}


#line 98
struct Rng_0
{
    uint state_0;
};


#line 101
float Rng_next_0(Rng_0 thread* this_0)
{
    uint _S9 = pcg_0(this_0->state_0);

#line 103
    this_0->state_0 = _S9;
    return float(_S9 >> 8U) * 5.9604644775390625e-08f;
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
    (&rng_1)->state_0 = pcg_0(pixel_0 ^ (pcg_0(sample_0 * 2654435769U + 2135587861U + kernelContext_2->params_0[int(43)] * 1759714724U)));
    uint pixelSeed_1 = pixel_0 ^ (kernelContext_2->params_0[int(43)] * 1759714724U);
    float2 qPix_0 = r2Qmc_0(sample_0, pixelSeed_1, 0U);

#line 1125
    float _S10 = pf_0(2U, kernelContext_2);

#line 1125
    float _S11 = pf_0(105U, kernelContext_2);

#line 1125
    float pixelAspect_0;

    if(_S11 > 0.0f)
    {

#line 1127
        float _S12 = pf_0(105U, kernelContext_2);

#line 1127
        pixelAspect_0 = _S12;

#line 1127
    }
    else
    {

#line 1127
        pixelAspect_0 = 1.0f;

#line 1127
    }
    float _S13 = float(fullW_0);

#line 1128
    float _S14 = float(fullH_0);

#line 1128
    float aspect_0 = _S13 / _S14 * pixelAspect_0;
    float _S15 = 2.0f * (fpx_0 + qPix_0.x) / _S13 - 1.0f;

#line 1129
    float _S16 = pf_0(39U, kernelContext_2);

#line 1129
    float u_0 = (_S15 + _S16) * aspect_0 * _S10;
    float _S17 = 1.0f - 2.0f * (fpy_0 + qPix_0.y) / _S14;

#line 1130
    float _S18 = pf_0(40U, kernelContext_2);

#line 1130
    float v_1 = (_S17 + _S18) * _S10;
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
    float _S19 = pf_0(3U, kernelContext_2);

#line 1132
    float3 dc_0;


    if(_S19 > 0.0f)
    {
        float2 qLens_0 = r2Qmc_0(sample_0, pixelSeed_1, 1U);
        uint _S20 = kernelContext_2->params_0[int(103)];

#line 1138
        float _S21 = pf_0(104U, kernelContext_2);

#line 1138
        float2 lp_0 = sampleAperture_0(qLens_0, _S19, _S20, _S21);
        if(isOrtho_0)
        {

#line 1139
            float _S22 = pf_0(4U, kernelContext_2);


            float3 lens_1 = float3(u_0 + lp_0.x, v_1 + lp_0.y, 0.0f);
            float3 _S23 = normalize(float3(u_0, v_1, - _S22) - lens_1);

#line 1143
            lens_0 = lens_1;

#line 1143
            dc_0 = _S23;

#line 1139
        }
        else
        {

#line 1147
            float3 _S24 = float3(u_0, v_1, -1.0f);

#line 1147
            float _S25 = pf_0(4U, kernelContext_2);
            float3 lens_2 = float3(lp_0.x, lp_0.y, 0.0f);
            float3 _S26 = normalize(_S24 * float3(_S25)  - lens_2);

#line 1149
            lens_0 = lens_2;

#line 1149
            dc_0 = _S26;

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
    float _S27 = pf_0(98U, kernelContext_2);

    if(_S27 > 0.0f)
    {
        float _S28 = Rng_next_0(&rng_1);

#line 1160
        float st_0 = _S28 * _S27;

#line 1160
        float _S29 = pf_0(9U, kernelContext_2);

#line 1160
        float _S30 = pf_0(13U, kernelContext_2);

#line 1160
        float _S31 = pf_0(17U, kernelContext_2);

#line 1167
        float3 _S32 = float3(_S29, _S30, _S31);

#line 1167
        float _S33 = pf_0(87U, kernelContext_2);

#line 1167
        float _S34 = pf_0(91U, kernelContext_2);

#line 1167
        float _S35 = pf_0(95U, kernelContext_2);

        float3 _S36 = float3(st_0) ;

#line 1166
        float3 cy_0 = mix(_S32, float3(_S33, _S34, _S35), _S36);

#line 1166
        float _S37 = pf_0(10U, kernelContext_2);

#line 1166
        float _S38 = pf_0(14U, kernelContext_2);

#line 1166
        float _S39 = pf_0(18U, kernelContext_2);

#line 1172
        float3 _S40 = float3(_S37, _S38, _S39);

#line 1172
        float _S41 = pf_0(88U, kernelContext_2);

#line 1172
        float _S42 = pf_0(92U, kernelContext_2);

#line 1172
        float _S43 = pf_0(96U, kernelContext_2);

#line 1171
        float3 cz_0 = mix(_S40, float3(_S41, _S42, _S43), _S36);

#line 1171
        float _S44 = pf_0(11U, kernelContext_2);

#line 1171
        float _S45 = pf_0(15U, kernelContext_2);

#line 1171
        float _S46 = pf_0(19U, kernelContext_2);

#line 1177
        float3 _S47 = float3(_S44, _S45, _S46);

#line 1177
        float _S48 = pf_0(89U, kernelContext_2);

#line 1177
        float _S49 = pf_0(93U, kernelContext_2);

#line 1177
        float _S50 = pf_0(97U, kernelContext_2);



        float3 cz_1 = normalize(cz_0);
        float3 cx_0 = normalize(cross(cy_0, cz_1));
        float3 cy_1 = cross(cz_1, cx_0);
        (&s_1)->org_0 = cx_0 * float3(lens_0.x)  + cy_1 * float3(lens_0.y)  + cz_1 * float3(lens_0.z)  + mix(_S47, float3(_S48, _S49, _S50), _S36);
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
            uint _S51 = 4U * r_1;

#line 1191
            uint _S52 = 8U + _S51;

#line 1191
            uint _S53 = 9U + _S51;

#line 1191
            uint _S54 = 10U + _S51;

#line 1191
            (&s_1)->org_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * lens_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * lens_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * lens_0.z + (as_type<float>((kernelContext_2->params_0[11U + _S51])));
            (&s_1)->dir_0[r_1] = (as_type<float>((kernelContext_2->params_0[_S52]))) * dc_0.x + (as_type<float>((kernelContext_2->params_0[_S53]))) * dc_0.y + (as_type<float>((kernelContext_2->params_0[_S54]))) * dc_0.z;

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
    float3 _S55 = float3(0.0f) ;

#line 1212
    (&(&s_1)->parts_0)->total_0 = _S55;

#line 1212
    (&(&s_1)->parts_0)->directDiffuse_0 = _S55;

#line 1212
    (&(&s_1)->parts_0)->indirectDiffuse_0 = _S55;

#line 1212
    (&(&s_1)->parts_0)->specular_0 = _S55;

#line 1212
    (&(&s_1)->parts_0)->transmission_0 = _S55;

#line 1212
    (&(&s_1)->parts_0)->emission_0 = _S55;
    return s_1;
}


#line 1082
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
Hit_0 tracePrimary_0(float3 org_2, float3 dir_2, KernelContext_0 thread* kernelContext_4)
{

#line 1252
    float _S66 = pf_0(101U, kernelContext_4);

#line 1252
    float _S67 = pf_0(102U, kernelContext_4);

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
        Hit_0 _S69 = traceClosestMasked_0(org_2, dir_2, 0.0f, 1.00000001504746622e+30f, 1U, kernelContext_4);
        return _S69;
    }

#line 1257
    float _S70 = pf_0(10U, kernelContext_4);

#line 1257
    float _S71 = pf_0(14U, kernelContext_4);

#line 1257
    float _S72 = pf_0(18U, kernelContext_4);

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
    Hit_0 _S74 = traceClosestMasked_0(org_2, dir_2, tMin_1, tMax_1, 1U, kernelContext_4);

    return _S74;
}


#line 1246
Hit_0 traceBounce_0(float3 org_3, float3 dir_3, uint cls_1, KernelContext_0 thread* kernelContext_5)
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
    Hit_0 _S75 = traceClosestMasked_0(org_3, dir_3, 0.0f, 1.00000001504746622e+30f, rayMask_1, kernelContext_5);
    return _S75;
}


#line 69
constant bool fc_lightingCompiled_0 [[function_constant(3)]];
constant bool lightingCompiled_0 = is_function_constant_defined(fc_lightingCompiled_0) ? fc_lightingCompiled_0 : true;

#line 61
constant bool fc_restirCompiled_0 [[function_constant(0)]];
constant bool restirCompiled_0 = is_function_constant_defined(fc_restirCompiled_0) ? fc_restirCompiled_0 : true;

#line 1493
uint restirBase_0(uint pixel_1, uint which_0)
{

#line 1493
    return pixel_1 * 80U + which_0 * 28U;
}


#line 1881
void restirClear_0(uint pixel_2, KernelContext_0 thread* kernelContext_6)
{
    uint co_0 = restirBase_0(pixel_2, kernelContext_6->params_0[int(6)] & 1U);
    float _S76 = (as_type<float>((0U)));

#line 1884
    *(kernelContext_6->restir_0+(co_0 + 14U)) = _S76;
    *(kernelContext_6->restir_0+(co_0 + 27U)) = _S76;
    return;
}


#line 134
float3 clampIndirect_0(uint depth_0, float3 c_0, KernelContext_0 thread* kernelContext_7)
{
    float limit_0 = (as_type<float>((kernelContext_7->params_0[int(83)])));

#line 136
    bool _S77;
    if(depth_0 > 0U)
    {

#line 137
        _S77 = limit_0 > 0.0f;

#line 137
    }
    else
    {

#line 137
        _S77 = false;

#line 137
    }

#line 137
    float3 _S78;

#line 137
    if(_S77)
    {
        float _S79 = max(c_0.x, max(c_0.y, c_0.z));
        if(_S79 > limit_0)
        {

#line 140
            _S78 = c_0 * float3((limit_0 / _S79)) ;

#line 140
        }
        else
        {

#line 140
            _S78 = c_0;

#line 140
        }

#line 137
    }
    else
    {

#line 137
        _S78 = c_0;

#line 137
    }

#line 143
    return _S78;
}


#line 717
void Parts_file_0(Parts_0 thread* this_1, uint depth_1, uint cls_2, float3 c_1)
{
    if(depth_1 == 0U)
    {

#line 720
        this_1->emission_0 = this_1->emission_0 + c_1;

#line 719
    }
    else
    {

#line 721
        if(cls_2 == 0U)
        {

#line 722
            this_1->indirectDiffuse_0 = this_1->indirectDiffuse_0 + c_1;

#line 721
        }
        else
        {

#line 723
            if(cls_2 == 1U)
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
void Parts_add_0(Parts_0 thread* this_2, uint depth_2, uint cls_3, float3 c_2, KernelContext_0 thread* kernelContext_8)
{

#line 688
    float3 _S80 = clampIndirect_0(depth_2, c_2, kernelContext_8);


    this_2->total_0 = this_2->total_0 + _S80;
    if(lightingCompiled_0)
    {

#line 693
        Parts_file_0(this_2, depth_2, cls_3, _S80);

#line 692
    }

    return;
}


#line 343
void addLightGroup_0(uint pixel_3, uint group_0, float3 rad_0, KernelContext_0 thread* kernelContext_9)
{

#line 343
    bool _S81;

    if(any(isnan(rad_0)))
    {

#line 345
        _S81 = true;

#line 345
    }
    else
    {

#line 345
        _S81 = any(isinf(rad_0));

#line 345
    }

#line 345
    if(_S81)
    {

#line 346
        return;
    }

#line 347
    uint o_0 = 89U * pixel_3 + 65U + (group_0 & 7U) * 3U;
    float device* _S82 = kernelContext_9->lighting_0+o_0;

#line 348
    *_S82 = *_S82 + rad_0.x;
    float device* _S83 = kernelContext_9->lighting_0+(o_0 + 1U);

#line 349
    *_S83 = *_S83 + rad_0.y;
    float device* _S84 = kernelContext_9->lighting_0+(o_0 + 2U);

#line 350
    *_S84 = *_S84 + rad_0.z;
    return;
}


#line 404
void envCoords_0(float3 d_0, uint thread* i_1, uint thread* j_0, KernelContext_0 thread* kernelContext_10)
{
    uint w_2 = kernelContext_10->params_0[int(24)];
    uint h_2 = kernelContext_10->params_0[int(25)];

    float v_2 = acos(clamp(d_0.y, -1.0f, 1.0f)) / 3.1415927410125732f;
    *i_1 = min(uint((atan2(d_0.x, - d_0.z) * 0.15915493667125702f + 0.5f) * float(w_2)), w_2 - 1U);
    *j_0 = min(uint(v_2 * float(h_2)), h_2 - 1U);
    return;
}


#line 397
float3 envTexel_0(uint i_2, uint j_1, KernelContext_0 thread* kernelContext_11)
{
    uint o_1 = 3U * (j_1 * kernelContext_11->params_0[int(24)] + i_2);
    return float3(kernelContext_11->envPixels_0[o_1], kernelContext_11->envPixels_0[o_1 + 1U], kernelContext_11->envPixels_0[o_1 + 2U]);
}


#line 310
float lum_0(float3 c_3)
{

#line 310
    return dot(c_3, float3(0.2125999927520752f, 0.71520000696182251f, 0.072200000286102295f));
}


#line 448
float envPdf_0(float3 d_1, KernelContext_0 thread* kernelContext_12)
{
    thread uint i_3;

#line 450
    thread uint j_2;

#line 450
    envCoords_0(d_1, &i_3, &j_2, kernelContext_12);

#line 450
    float3 _S85 = envTexel_0(i_3, j_2, kernelContext_12);

    float _S86 = lum_0(_S85);

#line 452
    float _S87 = pf_0(26U, kernelContext_12);

#line 452
    return _S86 * _S87;
}


#line 423
float3 envRadianceBilinear_0(float3 d_2, KernelContext_0 thread* kernelContext_13)
{
    uint w_3 = kernelContext_13->params_0[int(24)];
    uint h_3 = kernelContext_13->params_0[int(25)];


    float fx_0 = (atan2(d_2.x, - d_2.z) * 0.15915493667125702f + 0.5f) * float(w_3) - 0.5f;
    uint _S88 = h_3 - 1U;

#line 430
    float fy_0 = clamp(acos(clamp(d_2.y, -1.0f, 1.0f)) / 3.1415927410125732f * float(h_3) - 0.5f, 0.0f, float(_S88));
    int i0_0 = int(floor(fx_0));
    int j0_0 = int(floor(fy_0));
    float tx_0 = fx_0 - float(i0_0);
    float ty_0 = fy_0 - float(j0_0);
    int _S89 = int(w_3);

#line 435
    int _S90 = i0_0 % _S89;

#line 435
    int _S91 = (_S90 + _S89) % _S89;

#line 435
    uint x0_0 = uint(_S91);
    uint x1_0 = (x0_0 + 1U) % w_3;
    uint y0_0 = uint(clamp(j0_0, int(0), int(_S88)));
    uint _S92 = min(y0_0 + 1U, _S88);

#line 438
    float3 _S93 = envTexel_0(x0_0, y0_0, kernelContext_13);

#line 438
    float3 _S94 = envTexel_0(x1_0, y0_0, kernelContext_13);

#line 438
    float3 _S95 = envTexel_0(x0_0, _S92, kernelContext_13);

#line 438
    float3 _S96 = envTexel_0(x1_0, _S92, kernelContext_13);

#line 443
    float3 _S97 = float3(tx_0) ;

#line 443
    return mix(mix(_S93, _S94, _S97), mix(_S95, _S96, _S97), float3(ty_0) );
}


#line 414
float3 envRadiance_0(float3 d_3, KernelContext_0 thread* kernelContext_14)
{
    thread uint i_4;

#line 416
    thread uint j_3;

#line 416
    envCoords_0(d_3, &i_4, &j_3, kernelContext_14);

#line 416
    float3 _S98 = envTexel_0(i_4, j_3, kernelContext_14);

    return _S98;
}


#line 162
struct InstXform_0
{
    float4 r0_0;
    float4 r1_0;
    float4 r2_0;
};


#line 176
InstXform_0 loadInstXform_0(uint base_0, KernelContext_0 thread* kernelContext_15)
{
    thread InstXform_0 xf_0;
    (&xf_0)->r0_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 1U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 2U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 3U]))));
    (&xf_0)->r1_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 4U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 5U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 6U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 7U]))));
    (&xf_0)->r2_0 = float4((as_type<float>((kernelContext_15->instances_0[base_0 + 8U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 9U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 10U]))), (as_type<float>((kernelContext_15->instances_0[base_0 + 11U]))));
    return xf_0;
}


#line 160
float3 vertexPos_0(uint v_3, KernelContext_0 thread* kernelContext_16)
{

#line 160
    uint _S99 = 3U * v_3;

#line 160
    return float3(kernelContext_16->positions_0[_S99], kernelContext_16->positions_0[_S99 + 1U], kernelContext_16->positions_0[_S99 + 2U]);
}


#line 185
float3 xformPoint_0(const InstXform_0 thread* xf_1, float3 p_1)
{
    return float3(dot(xf_1->r0_0.xyz, p_1) + xf_1->r0_0.w, dot(xf_1->r1_0.xyz, p_1) + xf_1->r1_0.w, dot(xf_1->r2_0.xyz, p_1) + xf_1->r2_0.w);
}


#line 479
float3 sampleTexture_0(uint tex_0, float2 uv_0, float footprint_0, KernelContext_0 thread* kernelContext_17)
{
    uint ti_0 = tex_0 * 4U;



    float lod_0 = clamp(log2(max(footprint_0 * float(max(kernelContext_17->texInfo_0[ti_0 + 1U], kernelContext_17->texInfo_0[ti_0 + 2U])), 9.99999993922529029e-09f)), 0.0f, float(kernelContext_17->texInfo_0[ti_0 + 3U] - 1U));
    return (((&kernelContext_17->texHeap_0->textures_0)->data_0[tex_0]).sample((kernelContext_17->texHeap_0->linearSampler_0), (uv_0), level((lod_0)))).xyz;
}


#line 755
float opacityAt_0(uint instIdx_0, uint prim_1, float2 bary_1, KernelContext_0 thread* kernelContext_18)
{
    uint _S100 = instIdx_0 * 16U;

#line 757
    uint mi_0 = kernelContext_18->instances_0[_S100 + 2U] * 48U;
    float op_0 = kernelContext_18->materials_0[mi_0 + 22U];
    uint tex_1 = uint(kernelContext_18->materials_0[mi_0 + 23U]);

#line 759
    bool _S101;
    if(tex_1 > 0U)
    {

#line 760
        _S101 = op_0 > 0.0f;

#line 760
    }
    else
    {

#line 760
        _S101 = false;

#line 760
    }

#line 760
    float op_1;

#line 760
    if(_S101)
    {
        uint tri_0 = kernelContext_18->instances_0[_S100 + 1U] + 3U * prim_1;
        uint vo_0 = kernelContext_18->instances_0[_S100];
        float2 uv0_0 = float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[tri_0] + vo_0) + 1U]);
        uint _S102 = tri_0 + 1U;
        uint _S103 = tri_0 + 2U;

#line 766
        float3 _S104 = sampleTexture_0(tex_1 - 1U, uv0_0 + float2(bary_1.x)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S102] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S102] + vo_0) + 1U]) - uv0_0) + float2(bary_1.y)  * (float2(kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S103] + vo_0)], kernelContext_18->uvs_0[8U * (kernelContext_18->indices_0[_S103] + vo_0) + 1U]) - uv0_0), 0.0f, kernelContext_18);

#line 766
        op_1 = op_0 * _S104.x;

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

#line 774
bool occluded_0(float3 o_2, float3 d_4, float tmax_0, KernelContext_0 thread* kernelContext_19)
{

#line 774
    bool _S105;

    if(!alphaCompiled_0)
    {

#line 776
        _S105 = true;

#line 776
    }
    else
    {

#line 776
        _S105 = kernelContext_19->params_0[int(81)] == 0U;

#line 776
    }

#line 776
    if(_S105)
    {
        thread RayDesc_0 ray_1;
        (&ray_1)->Origin_0 = o_2;
        (&ray_1)->Direction_0 = d_4;
        (&ray_1)->TMin_0 = 0.0f;
        (&ray_1)->TMax_0 = tmax_0;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_2;
        (&q_2)->reset({ (ray_1.Origin_0), (ray_1.Direction_0), (ray_1.TMin_0), (ray_1.TMax_0) }, (kernelContext_19->scene_0), (16U), _slang_ray_flags_to_intersection_params((5U)));
        for(;;)
        {

#line 785
            bool _S106 = ((&q_2)->next());

#line 785
            if(_S106)
            {
            }
            else
            {

#line 785
                break;
            }

#line 785
        }
        uint _S107 = (_slang_committed_intersection_type_to_uint((&q_2)->get_committed_intersection_type()));

#line 786
        return _S107 == 1U;
    }

#line 786
    uint layer_0 = 0U;

#line 786
    float3 _S108 = o_2;

#line 786
    float _S109 = tmax_0;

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
        (&ray_2)->Origin_0 = _S108;
        (&ray_2)->Direction_0 = d_4;
        (&ray_2)->TMin_0 = 0.0f;
        (&ray_2)->TMax_0 = _S109;
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_3;
        (&q_3)->reset({ (ray_2.Origin_0), (ray_2.Direction_0), (ray_2.TMin_0), (ray_2.TMax_0) }, (kernelContext_19->scene_0), (16U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 797
            bool _S110 = ((&q_3)->next());

#line 797
            if(_S110)
            {
            }
            else
            {

#line 797
                break;
            }

#line 797
        }
        uint _S111 = (_slang_committed_intersection_type_to_uint((&q_3)->get_committed_intersection_type()));

#line 798
        if(_S111 != 1U)
        {

#line 799
            return false;
        }

#line 800
        uint _S112 = ((&q_3)->get_committed_instance_id());

#line 800
        uint _S113 = ((&q_3)->get_committed_primitive_id());

#line 800
        float2 _S114 = ((&q_3)->get_committed_triangle_barycentric_coord());

#line 800
        float _S115 = opacityAt_0(_S112, _S113, _S114, kernelContext_19);
        if(_S115 >= 1.0f)
        {

#line 802
            return true;
        }
        uint h_4 = (((((((as_type<uint>((_S108.x))) * 73856093U) ^ ((as_type<uint>((_S108.y))) * 19349663U)) ^ ((as_type<uint>((_S108.z))) * 83492791U)) ^ ((as_type<uint>((d_4.x))) * 2654435761U)) ^ ((as_type<uint>((d_4.y))) * 40503U)) ^ ((as_type<uint>((d_4.z))) * 2246822519U)) ^ (layer_0 * 3266489917U);

        uint h_5 = (h_4 ^ (h_4 >> 16U)) * 2146121005U;

        uint h_6 = (h_5 ^ (h_5 >> 15U)) * 2221713035U;

        if((float((h_6 ^ (h_6 >> 16U)) >> 8U) * 5.9604644775390625e-08f) < _S115)
        {

#line 811
            return true;
        }

#line 812
        float _S116 = ((&q_3)->get_committed_distance());

#line 812
        float adv_0 = _S116 + 9.9999997473787516e-05f;
        float3 _S117 = _S108 + d_4 * float3(adv_0) ;
        float _S118 = _S109 - adv_0;
        if(_S118 <= 0.0f)
        {

#line 816
            return false;
        }

#line 788
        layer_0 = layer_0 + 1U;

#line 788
        _S108 = _S117;

#line 788
        _S109 = _S118;

#line 788
    }

#line 818
    return true;
}


#line 49 "shaders/include/terminator.slang"
float3 offsetRayT_0(float3 p_2, float3 ng_0, float rayT_0)
{

    return p_2 + ng_0 * float3(max(max(max(abs(p_2.x), abs(p_2.y)), max(abs(p_2.z), rayT_0)) * 1.9999999494757503e-05f, 9.99999997475242708e-07f)) ;
}


#line 1494 "shaders/include/pt_core.slang"
uint restirScratch_0(uint pixel_4)
{

#line 1494
    return pixel_4 * 80U + 56U;
}


#line 221
float3 vertexNormal_0(uint v_4, KernelContext_0 thread* kernelContext_20)
{

#line 221
    uint _S119 = 3U * v_4;

#line 221
    return float3(kernelContext_20->vnormals_0[_S119], kernelContext_20->vnormals_0[_S119 + 1U], kernelContext_20->vnormals_0[_S119 + 2U]);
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
    float3 _S120 = xf_2->r1_0.xyz;

#line 195
    float3 _S121 = xf_2->r2_0.xyz;

#line 195
    float3 c0_1 = cross(_S120, _S121);
    float3 _S122 = xf_2->r0_0.xyz;

#line 196
    float s_2;

#line 196
    if((dot(_S122, c0_1)) < 0.0f)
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
    (&nx_0)->c1_0 = float3(s_2)  * cross(_S121, _S122);
    (&nx_0)->c2_0 = float3(s_2)  * cross(_S122, _S120);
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
    float3 _S123 = n_2 * float3(rsqrt(l_0)) ;
    return float3(- min(dot(d_5, _S123), 0.0f))  * _S123;
}

float3 shadingPointOffset_0(float3 p_3, float3 p0_0, float3 p1_0, float3 p2_0, float3 n0_0, float3 n1_0, float3 n2_0, float b1_0, float b2_0, float3 ng_1)
{

#line 20
    float3 _S124 = float3((1.0f - b1_0 - b2_0)) ;

#line 20
    float3 _S125 = float3(b1_0) ;

#line 20
    float3 _S126 = float3(b2_0) ;

#line 20
    float s_3;



    if((dot(_S124 * n0_0 + _S125 * n1_0 + _S126 * n2_0, ng_1)) < 0.0f)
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
    return p_3 + _S124 * terminatorLift_0(p_3 - p0_0, float3(s_3)  * n0_0) + _S125 * terminatorLift_0(p_3 - p1_0, float3(s_3)  * n1_0) + _S126 * terminatorLift_0(p_3 - p2_0, float3(s_3)  * n2_0);
}


#line 72 "shaders/include/pt_core.slang"
constant bool fc_layeredBsdfCompiled_0 [[function_constant(5)]];
constant bool layeredBsdfCompiled_0 = is_function_constant_defined(fc_layeredBsdfCompiled_0) ? fc_layeredBsdfCompiled_0 : true;

#line 324
uint emitMask_0(uint inst_1, KernelContext_0 thread* kernelContext_21)
{

#line 324
    return kernelContext_21->lights_0[kernelContext_21->params_0[int(5)] * 20U + 5888U + 2U * inst_1 + 1U];
}


#line 323
uint recvMask_0(uint inst_2, KernelContext_0 thread* kernelContext_22)
{

#line 323
    return kernelContext_22->lights_0[kernelContext_22->params_0[int(5)] * 20U + 5888U + 2U * inst_2];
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
    float _S127 = 1.0f - abs(x_1) - abs(y_0);

#line 841
    thread float3 n_3 = float3(x_1, y_0, _S127);
    if(_S127 < 0.0f)
    {

#line 842
        float _S128;

        if((n_3.x) >= 0.0f)
        {

#line 844
            _S128 = 1.0f;

#line 844
        }
        else
        {

#line 844
            _S128 = -1.0f;

#line 844
        }

#line 844
        float _S129;

#line 844
        if((n_3.y) >= 0.0f)
        {

#line 844
            _S129 = 1.0f;

#line 844
        }
        else
        {

#line 844
            _S129 = -1.0f;

#line 844
        }
        n_3.xy = (float2(1.0f)  - abs(n_3.yx)) * float2(_S128, _S129);

#line 842
    }

#line 847
    return normalize(n_3);
}


#line 870
float lightTreeImportance_0(uint treeBase_0, uint nodeIdx_0, float3 p_4, float3 n_4, bool isTransmissive_0, KernelContext_0 thread* kernelContext_23)
{
    uint o_3 = treeBase_0 + nodeIdx_0 * 16U;
    float3 bmin_0 = float3(kernelContext_23->emitCdf_0[o_3], kernelContext_23->emitCdf_0[o_3 + 1U], kernelContext_23->emitCdf_0[o_3 + 2U]);
    float energy_0 = kernelContext_23->emitCdf_0[o_3 + 3U];
    float3 bmax_0 = float3(kernelContext_23->emitCdf_0[o_3 + 4U], kernelContext_23->emitCdf_0[o_3 + 5U], kernelContext_23->emitCdf_0[o_3 + 6U]);
    float cosThetaO_0 = kernelContext_23->emitCdf_0[o_3 + 7U];
    float3 axis_0 = float3(kernelContext_23->emitCdf_0[o_3 + 8U], kernelContext_23->emitCdf_0[o_3 + 9U], kernelContext_23->emitCdf_0[o_3 + 10U]);
    float cosThetaE_0 = kernelContext_23->emitCdf_0[o_3 + 11U];
    uint flags_0 = (as_type<uint>((kernelContext_23->emitCdf_0[o_3 + 14U])));
    float sinThetaO_0 = kernelContext_23->emitCdf_0[o_3 + 15U];

    if(energy_0 <= 0.0f)
    {

#line 883
        return 0.0f;
    }

#line 883
    float3 _S130 = float3(0.5f) ;


    float r_2 = length(_S130 * (bmax_0 - bmin_0)) * 1.0019999742507935f + 9.9999997473787516e-05f;
    float3 dvec_0 = _S130 * (bmin_0 + bmax_0) - p_4;
    float dist2_0 = dot(dvec_0, dvec_0);
    float dist_0 = sqrt(max(dist2_0, 9.999999960041972e-13f));
    float invDist_0 = 1.0f / dist_0;
    float3 ddir_0 = dvec_0 * float3(invDist_0) ;
    float _S131 = max(dist2_0, r_2 * r_2);



    bool _S132 = dist_0 > r_2;

#line 896
    float cosU_0;

#line 896
    float sinU_0;

#line 896
    if(_S132)
    {
        float _S133 = min(r_2 * invDist_0, 1.0f);

#line 898
        cosU_0 = sqrt(max(0.0f, 1.0f - _S133 * _S133));

#line 898
        sinU_0 = _S133;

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
    bool _S134;

#line 903
    if(!isTransmissive_0)
    {

#line 903
        _S134 = _S132;

#line 903
    }
    else
    {

#line 903
        _S134 = false;

#line 903
    }

#line 903
    float cosIPrime_0;

#line 903
    if(_S134)
    {
        float cosI_0 = clamp(dot(n_4, ddir_0), -1.0f, 1.0f);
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

    if((flags_0 & 1U) == 0U)
    {

#line 916
        _S134 = _S132;

#line 916
    }
    else
    {

#line 916
        _S134 = false;

#line 916
    }

#line 916
    float emitFactor_0;

#line 916
    if(_S134)
    {

        if((flags_0 & 2U) != 0U)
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
            float _S135 = sqrt(max(0.0f, 1.0f - cosT1_1 * cosT1_1));

#line 927
            cosT1_0 = cosT1_1;

#line 927
            sinT1_0 = _S135;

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
    return energy_0 * cosIPrime_0 * emitFactor_0 / _S131;
}


#line 980
float lightTreePdf_0(uint triIdx_0, float3 p_5, float3 n_5, bool isTransmissive_1, KernelContext_0 thread* kernelContext_24)
{
    uint emitterCount_0 = kernelContext_24->params_0[int(23)];
    uint treeNodes_0 = kernelContext_24->params_0[int(111)];

#line 983
    bool _S136;
    if(treeNodes_0 == 0U)
    {

#line 984
        _S136 = true;

#line 984
    }
    else
    {

#line 984
        _S136 = triIdx_0 >= emitterCount_0;

#line 984
    }

#line 984
    if(_S136)
    {

#line 985
        return 0.0f;
    }

#line 986
    uint treeBase_1 = 2U * emitterCount_0;

    uint _S137 = (as_type<uint>((kernelContext_24->emitCdf_0[treeBase_1 + treeNodes_0 * 16U + triIdx_0])));

#line 988
    uint node_0 = 0U;

#line 988
    uint step_0 = 0U;

#line 988
    float pdf_0 = 1.0f;

#line 988
    uint trail_0 = _S137;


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
        uint rightOrLeaf_0 = (as_type<uint>((kernelContext_24->emitCdf_0[o_4 + 13U])));
        if((rightOrLeaf_0 & 2147483648U) != 0U)
        {

#line 996
            return pdf_0;
        }

#line 997
        uint left_0 = (as_type<uint>((kernelContext_24->emitCdf_0[o_4 + 12U])));

#line 997
        float _S138 = lightTreeImportance_0(treeBase_1, left_0, p_5, n_5, isTransmissive_1, kernelContext_24);

#line 997
        float _S139 = lightTreeImportance_0(treeBase_1, rightOrLeaf_0, p_5, n_5, isTransmissive_1, kernelContext_24);



        float sum_0 = _S138 + _S139;
        if(sum_0 <= 0.0f)
        {

#line 1003
            return 0.0f;
        }
        uint trail_1 = trail_0 >> 1U;
        if((trail_0 & 1U) != 0U)
        {
            float pdf_1 = pdf_0 * (_S139 / sum_0);

#line 1008
            node_0 = rightOrLeaf_0;

#line 1008
            pdf_0 = pdf_1;

#line 1006
        }
        else
        {

#line 1013
            float pdf_2 = pdf_0 * (_S138 / sum_0);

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
void basis_0(float3 n_6, float3 thread* t_1, float3 thread* b_0)
{

#line 279
    float3 a_1;

    if((abs(n_6.x)) > 0.89999997615814209f)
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
    float3 _S140 = normalize(cross(n_6, a_1));

#line 282
    *b_0 = _S140;
    *t_1 = cross(_S140, n_6);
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
    float _S141 = eta_0 * cost_0;

#line 272
    float rs_0 = (cosi_0 - _S141) / (cosi_0 + _S141);
    float _S142 = eta_0 * cosi_0;

#line 273
    float rp_0 = (_S142 - cost_0) / (_S142 + cost_0);
    return 0.5f * (rs_0 * rs_0 + rp_0 * rp_0);
}


#line 321
float albedoAt_0(uint i_5, KernelContext_0 thread* kernelContext_25)
{

#line 321
    return (as_type<float>((kernelContext_25->lights_0[kernelContext_25->params_0[int(5)] * 20U + i_5])));
}


#line 522
float ggxAlbedo_0(float cosO_0, float alpha_0, KernelContext_0 thread* kernelContext_26)
{
    float x_2 = saturate(cosO_0) * 31.0f;
    float y_1 = saturate(sqrt(alpha_0)) * 31.0f;
    uint _S143 = min(uint(x_2), 30U);
    uint _S144 = min(uint(y_1), 30U);
    float fx_1 = x_2 - float(_S143);
    float fy_1 = y_1 - float(_S144);
    uint _S145 = _S144 * 32U + _S143;

#line 530
    float _S146 = albedoAt_0(_S145, kernelContext_26);

#line 530
    float _S147 = albedoAt_0(_S145 + 1U, kernelContext_26);

#line 530
    float a_2 = mix(_S146, _S147, fx_1);
    uint _S148 = (_S144 + 1U) * 32U + _S143;

#line 531
    float _S149 = albedoAt_0(_S148, kernelContext_26);

#line 531
    float _S150 = albedoAt_0(_S148 + 1U, kernelContext_26);
    return mix(a_2, mix(_S149, _S150, fx_1), fy_1);
}


#line 549
float dielectricAlbedo_0(float cosO_1, float rough_0, float ior_1, bool outside_0, KernelContext_0 thread* kernelContext_27)
{
    float x_3 = saturate(cosO_1) * 15.0f;
    float y_2 = saturate(rough_0) * 15.0f;
    float z_0 = clamp((ior_1 - 1.0f) * 4.0f, 0.0f, 7.999000072479248f);
    uint _S151 = min(uint(x_3), 14U);
    uint _S152 = min(uint(y_2), 14U);
    uint z0_0 = uint(z_0);
    float _S153 = x_3 - float(_S151);
    float _S154 = y_2 - float(_S152);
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
    uint _S155 = k_0 * 16U * 16U;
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

        uint _S156 = 1280U + (_S155 + ((z0_0 + k_0) * 16U + _S152) * 16U + _S151);

#line 565
        float _S157 = albedoAt_0(_S156, kernelContext_27);

#line 565
        float _S158 = albedoAt_0(_S156 + 1U, kernelContext_27);

#line 565
        float a_3 = mix(_S157, _S158, _S153);
        uint _S159 = _S156 + 16U;

#line 566
        float _S160 = albedoAt_0(_S159, kernelContext_27);

#line 566
        float _S161 = albedoAt_0(_S159 + 1U, kernelContext_27);
        c_4[k_0] = mix(a_3, mix(_S160, _S161, _S153), _S154);

#line 562
        k_0 = k_0 + 1U;

#line 562
    }

#line 569
    return mix(c_4[int(0)], c_4[int(1)], fz_0);
}


float sheenAlbedo_0(float cosO_2, float r_3, KernelContext_0 thread* kernelContext_28)
{
    float x_4 = saturate(cosO_2) * 15.0f;
    float y_3 = saturate(r_3) * 15.0f;
    uint _S162 = min(uint(x_4), 14U);
    uint _S163 = min(uint(y_3), 14U);
    float fx_2 = x_4 - float(_S162);
    float fy_2 = y_3 - float(_S163);
    uint _S164 = 1024U + _S163 * 16U + _S162;

#line 581
    float _S165 = albedoAt_0(_S164, kernelContext_28);

#line 581
    float _S166 = albedoAt_0(_S164 + 1U, kernelContext_28);

#line 581
    float a_4 = mix(_S165, _S166, fx_2);
    uint _S167 = 1024U + (_S163 + 1U) * 16U + _S162;

#line 582
    float _S168 = albedoAt_0(_S167, kernelContext_28);

#line 582
    float _S169 = albedoAt_0(_S167 + 1U, kernelContext_28);
    return mix(a_4, mix(_S168, _S169, fx_2), fy_2);
}


#line 52 "shaders/include/spectral.slang"
float spectralUpsample_0(float3 rgb_0, float lam_2)
{
    float s1_0 = 1.0f / (1.0f + exp(- (lam_2 - 495.0f) / 14.0f));
    float s2_1 = 1.0f / (1.0f + exp(- (lam_2 - 578.0f) / 16.0f));


    float _S170 = rgb_0.x;

#line 58
    float _S171 = rgb_0.y;

#line 58
    float _S172 = rgb_0.z;



    return max(dot(float3(0.97537100315093994f * _S170 - 0.014611000195145607f * _S171 + 0.039239998906850815f * _S172, -0.17695799469947815f * _S170 + 1.2392250299453735f * _S171 - 0.0622670017182827f * _S172, 0.048197001218795776f * _S170 - 0.034299999475479126f * _S171 + 0.98610299825668335f * _S172), float3(s1_0 * s2_1, s1_0 * (1.0f - s2_1), 1.0f - s1_0)), 0.0f);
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
    float _S173 = sqrt(1.0f - sin2Sq_0);

#line 109
    *cos2_0 = _S173;
    float _S174 = n1_1 * cos1_0;

#line 110
    float _S175 = n2_1 * _S173;

#line 110
    *rs_1 = (_S174 - _S175) / max(_S174 + _S175, 9.99999997475242708e-07f);
    float _S176 = n2_1 * cos1_0;

#line 111
    *rp_1 = (_S176 - n1_1 * *cos2_0) / max(_S176 + n1_1 * *cos2_0, 9.99999997475242708e-07f);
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
    float _S177 = lam_3 - 442.0f;

#line 22
    float _S178;

#line 22
    if(lam_3 < 442.0f)
    {

#line 22
        _S178 = 0.062399998307228088f;

#line 22
    }
    else
    {

#line 22
        _S178 = 0.037399999797344208f;

#line 22
    }

#line 22
    float t1_0 = _S177 * _S178;
    float _S179 = lam_3 - 599.79998779296875f;

#line 23
    if(lam_3 < 599.79998779296875f)
    {

#line 23
        _S178 = 0.026399999856948853f;

#line 23
    }
    else
    {

#line 23
        _S178 = 0.03229999914765358f;

#line 23
    }

#line 23
    float t2_0 = _S179 * _S178;
    float _S180 = lam_3 - 501.10000610351562f;

#line 24
    if(lam_3 < 501.10000610351562f)
    {

#line 24
        _S178 = 0.048999998718500137f;

#line 24
    }
    else
    {

#line 24
        _S178 = 0.038199998438358307f;

#line 24
    }

#line 24
    float t3_0 = _S180 * _S178;
    float x_5 = 0.3619999885559082f * exp(-0.5f * t1_0 * t1_0) + 1.0559999942779541f * exp(-0.5f * t2_0 * t2_0) - 0.064999997615814209f * exp(-0.5f * t3_0 * t3_0);

    float _S181 = lam_3 - 568.79998779296875f;

#line 27
    if(lam_3 < 568.79998779296875f)
    {

#line 27
        _S178 = 0.021299999207258224f;

#line 27
    }
    else
    {

#line 27
        _S178 = 0.024700000882148743f;

#line 27
    }

#line 27
    float u1_0 = _S181 * _S178;
    float _S182 = lam_3 - 530.9000244140625f;

#line 28
    if(lam_3 < 530.9000244140625f)
    {

#line 28
        _S178 = 0.061299998313188553f;

#line 28
    }
    else
    {

#line 28
        _S178 = 0.032200001180171967f;

#line 28
    }

#line 28
    float u2_0 = _S182 * _S178;
    float y_4 = 0.82099997997283936f * exp(-0.5f * u1_0 * u1_0) + 0.28600001335144043f * exp(-0.5f * u2_0 * u2_0);

    float _S183 = lam_3 - 437.0f;

#line 31
    if(lam_3 < 437.0f)
    {

#line 31
        _S178 = 0.08449999988079071f;

#line 31
    }
    else
    {

#line 31
        _S178 = 0.027799999341368675f;

#line 31
    }

#line 31
    float v1_0 = _S183 * _S178;
    float _S184 = lam_3 - 459.0f;

#line 32
    if(lam_3 < 459.0f)
    {

#line 32
        _S178 = 0.038499999791383743f;

#line 32
    }
    else
    {

#line 32
        _S178 = 0.072499997913837433f;

#line 32
    }

#line 32
    float v2_0 = _S184 * _S178;

    return float3(x_5, y_4, 1.2170000076293945f * exp(-0.5f * v1_0 * v1_0) + 0.6809999942779541f * exp(-0.5f * v2_0 * v2_0));
}



float3 spectralCmfRgb_0(float lam_4)
{
    float3 xyz_0 = cie1931Xyz_0(lam_4);

    float _S185 = xyz_0.x;

#line 43
    float _S186 = xyz_0.y;

#line 43
    float _S187 = xyz_0.z;



    return float3(3.2404541969299316f * _S185 - 1.5371384620666504f * _S186 - 0.49853140115737915f * _S187, -0.96926599740982056f * _S185 + 1.8760107755661011f * _S186 + 0.041556000709533691f * _S187, 0.055643398314714432f * _S185 - 0.20402589440345764f * _S186 + 1.057225227355957f * _S187) * float3(2.6528232097625732f, 3.3457438945770264f, 3.5037717819213867f);
}


#line 168
float3 evalThinFilmFresnelRgb_0(float cosI_2, float iorFilm_1, float thicknessNm_1, float iorBase_1, float metallic_1, float3 albedo_0)
{

#line 177
    float3 _S188 = float3(0.0f) ;

#line 177
    uint k_1 = 0U;

#line 177
    float3 acc_0 = _S188;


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
float3 transformPoint_0(uint base_1, float3 p_6, KernelContext_0 thread* kernelContext_29)
{

#line 209
    InstXform_0 _S189 = loadInstXform_0(base_1, kernelContext_29);

#line 209
    thread InstXform_0 _S190 = _S189;

#line 209
    float3 _S191 = xformPoint_0(&_S190, p_6);

    return _S191;
}


#line 1270
float3 triOutwardNormal_0(uint instIdx_1, uint primIdx_0, KernelContext_0 thread* kernelContext_30)
{
    uint inst_3 = instIdx_1 * 16U;
    uint tri_1 = kernelContext_30->instances_0[inst_3 + 1U] + 3U * primIdx_0;
    uint vo_1 = kernelContext_30->instances_0[inst_3];
    uint _S192 = inst_3 + 4U;

#line 1275
    float3 _S193 = vertexPos_0(kernelContext_30->indices_0[tri_1] + vo_1, kernelContext_30);

#line 1275
    float3 _S194 = transformPoint_0(_S192, _S193, kernelContext_30);

#line 1275
    float3 _S195 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 1U] + vo_1, kernelContext_30);

#line 1275
    float3 _S196 = transformPoint_0(_S192, _S195, kernelContext_30);

#line 1275
    float3 _S197 = vertexPos_0(kernelContext_30->indices_0[tri_1 + 2U] + vo_1, kernelContext_30);

#line 1275
    float3 _S198 = transformPoint_0(_S192, _S197, kernelContext_30);


    float3 c_5 = cross(_S196 - _S194, _S198 - _S194);
    float l2_0 = dot(c_5, c_5);

#line 1279
    float3 _S199;
    if(l2_0 > 9.99999968265522539e-21f)
    {

#line 1280
        _S199 = c_5 * float3(rsqrt(l2_0)) ;

#line 1280
    }
    else
    {

#line 1280
        _S199 = float3(0.0f, 1.0f, 0.0f);

#line 1280
    }

#line 1280
    return _S199;
}




bool traceSameInstanceExit_0(uint targetInst_0, float3 ro_0, float3 rd_0, float tMax_2, float thread* tHit_0, float3 thread* nExit_0, uint thread* exitPrim_0, float2 thread* exitBary_0, KernelContext_0 thread* kernelContext_31)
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
        float rem_0 = tMax_2 - walked_0;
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
        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> q_4;
        (&q_4)->reset({ (r_5.Origin_0), (r_5.Direction_0), (r_5.TMin_0), (r_5.TMax_0) }, (kernelContext_31->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
        for(;;)
        {

#line 1314
            bool _S200 = ((&q_4)->next());

#line 1314
            if(_S200)
            {
            }
            else
            {

#line 1314
                break;
            }

#line 1314
        }
        uint _S201 = (_slang_committed_intersection_type_to_uint((&q_4)->get_committed_intersection_type()));

#line 1315
        if(_S201 != 1U)
        {

#line 1316
            return false;
        }

#line 1317
        float dt_0 = ((&q_4)->get_committed_distance());
        uint _S202 = ((&q_4)->get_committed_instance_id());

#line 1318
        if(_S202 == targetInst_0)
        {
            uint prim_2 = ((&q_4)->get_committed_primitive_id());

#line 1320
            float3 _S203 = triOutwardNormal_0(targetInst_0, prim_2, kernelContext_31);

            if((dot(rd_0, _S203)) > 0.0f)
            {
                *tHit_0 = walked_0 + dt_0;
                *nExit_0 = _S203;
                *exitPrim_0 = prim_2;
                float2 _S204 = ((&q_4)->get_committed_triangle_barycentric_coord());

#line 1327
                *exitBary_0 = _S204;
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
float3 transformNormal_0(uint base_2, float3 n_7, KernelContext_0 thread* kernelContext_32)
{

#line 216
    InstXform_0 _S205 = loadInstXform_0(base_2, kernelContext_32);

#line 216
    thread InstXform_0 _S206 = _S205;

#line 216
    NormalXform_0 _S207 = makeNormalXform_0(&_S206);

#line 216
    thread NormalXform_0 _S208 = _S207;

#line 216
    float3 _S209 = xformNormal_0(&_S208, n_7);

    return _S209;
}


#line 1338
float3 sssExitShadingNormal_0(uint instIdx_2, uint primIdx_1, float2 bary_2, float3 ngOut_0, float bumpWeight_0, KernelContext_0 thread* kernelContext_33)
{
    uint inst_4 = instIdx_2 * 16U;
    uint tri_2 = kernelContext_33->instances_0[inst_4 + 1U] + 3U * primIdx_1;
    uint vo_2 = kernelContext_33->instances_0[inst_4];
    uint i0_1 = kernelContext_33->indices_0[tri_2] + vo_2;
    uint i1_0 = kernelContext_33->indices_0[tri_2 + 1U] + vo_2;
    uint i2_0 = kernelContext_33->indices_0[tri_2 + 2U] + vo_2;
    float b1_1 = bary_2.x;
    float b2_1 = bary_2.y;
    float b0_0 = 1.0f - b1_1 - b2_1;

#line 1348
    float3 _S210 = vertexNormal_0(i0_1, kernelContext_33);
    float3 _S211 = float3(b0_0)  * _S210;

#line 1349
    float3 _S212 = vertexNormal_0(i1_0, kernelContext_33);

#line 1349
    float3 _S213 = _S211 + float3(b1_1)  * _S212;

#line 1349
    float3 _S214 = vertexNormal_0(i2_0, kernelContext_33);

#line 1349
    float3 nsObj_0 = _S213 + float3(b2_1)  * _S214;

#line 1349
    float3 ns_0;

    if((dot(nsObj_0, nsObj_0)) > 9.999999960041972e-13f)
    {

#line 1351
        float3 _S215 = transformNormal_0(inst_4 + 4U, nsObj_0, kernelContext_33);

        float3 ns_1 = normalize(_S215);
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
    uint mi_1 = kernelContext_33->instances_0[inst_4 + 2U] * 48U;
    uint texNm_0 = uint(kernelContext_33->materials_0[mi_1 + 13U]);

#line 1358
    bool _S216;
    if(texNm_0 > 0U)
    {

#line 1359
        _S216 = bumpWeight_0 > 0.0099999997764825821f;

#line 1359
    }
    else
    {

#line 1359
        _S216 = false;

#line 1359
    }

#line 1359
    if(_S216)
    {
        uint _S217 = inst_4 + 4U;

#line 1361
        float3 _S218 = vertexPos_0(i0_1, kernelContext_33);

#line 1361
        float3 _S219 = transformPoint_0(_S217, _S218, kernelContext_33);

#line 1361
        float3 _S220 = vertexPos_0(i1_0, kernelContext_33);

#line 1361
        float3 _S221 = transformPoint_0(_S217, _S220, kernelContext_33);

#line 1361
        float3 _S222 = vertexPos_0(i2_0, kernelContext_33);

#line 1361
        float3 _S223 = transformPoint_0(_S217, _S222, kernelContext_33);


        float3 e1_0 = _S221 - _S219;
        float3 e2_0 = _S223 - _S219;
        uint _S224 = 8U * i0_1;

#line 1366
        float2 uv0_1 = float2(kernelContext_33->uvs_0[_S224], kernelContext_33->uvs_0[_S224 + 1U]);
        uint _S225 = 8U * i1_0;
        uint _S226 = 8U * i2_0;
        float2 _S227 = float2(kernelContext_33->uvs_0[_S225], kernelContext_33->uvs_0[_S225 + 1U]) - uv0_1;

#line 1369
        float2 _S228 = float2(kernelContext_33->uvs_0[_S226], kernelContext_33->uvs_0[_S226 + 1U]) - uv0_1;

#line 1369
        float2 uv_1 = uv0_1 + float2(b1_1)  * _S227 + float2(b2_1)  * _S228;


        float _S229 = _S227.x;

#line 1372
        float _S230 = _S228.y;

#line 1372
        float _S231 = _S228.x;

#line 1372
        float _S232 = _S227.y;

#line 1372
        float det_0 = _S229 * _S230 - _S231 * _S232;

#line 1372
        float3 _S233 = float3(det_0) ;
        float3 dPdu_0 = (e1_0 * float3(_S230)  - e2_0 * float3(_S232) ) / _S233;
        float3 dPdv_0 = (e2_0 * float3(_S229)  - e1_0 * float3(_S231) ) / _S233;
        float3 tg_0 = dPdu_0 - ns_0 * float3(dot(ns_0, dPdu_0)) ;
        if((abs(det_0)) > 9.99999968265522539e-21f)
        {

#line 1376
            _S216 = (dot(tg_0, tg_0)) > 9.99999968265522539e-21f;

#line 1376
        }
        else
        {

#line 1376
            _S216 = false;

#line 1376
        }

#line 1376
        if(_S216)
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
            float3 _S234 = sampleTexture_0(texNm_0 - 1U, uv_1, 0.0f, kernelContext_33);

            float3 nt_0 = _S234 * float3(2.0f)  - float3(1.0f) ;
            float sc_0 = kernelContext_33->materials_0[mi_1 + 14U] * bumpWeight_0;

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



bool randomWalkSss_0(uint targetInst_1, float3 hitPos_0, float3 ngIn_0, float3 albedo_1, float3 sssRad_0, Rng_0 thread* rng_2, float3 thread* pExit_0, float3 thread* ngExitOut_0, float3 thread* nExitShade_0, float3 thread* rwThr_0, KernelContext_0 thread* kernelContext_34)
{

#line 1407
    *pExit_0 = hitPos_0;
    *ngExitOut_0 = ngIn_0;
    *nExitShade_0 = ngIn_0;
    float3 _S235 = float3(1.0f) ;

#line 1410
    *rwThr_0 = _S235;
    float3 a_5 = clamp(albedo_1, float3(0.0010000000474974513f) , float3(0.99900001287460327f) );

#line 1411
    float3 _S236 = float3(1.0f) ;

    float3 sssAlpha_0 = _S236 - exp(a_5 * (float3(-5.094059944152832f)  + a_5 * (float3(2.6118800640106201f)  - a_5 * float3(4.3180499076843262f) )));


    float3 _S237 = float3(9.9999997473787516e-05f) ;
    float3 _S238 = _S236 / max(sssRad_0 * clamp(sqrt(max(float3(3.0f)  * (_S235 - sssAlpha_0), _S237)), float3(0.18000000715255737f) , _S235), _S237);


    float _S239 = clamp(1.0f - (sssRad_0.x + sssRad_0.y + sssRad_0.z) * 0.3333333432674408f * 4.5f, 0.44999998807907104f, 0.94999998807907104f);


    float3 _S240 = hitPos_0 - ngIn_0 * float3(0.00050000002374872565f) ;

    float3 _S241 = - ngIn_0;

#line 1424
    thread float3 tIn_0;

#line 1424
    thread float3 bIn_0;
    basis_0(_S241, &tIn_0, &bIn_0);
    float _S242 = Rng_next_0(rng_2);

#line 1426
    float _S243 = Rng_next_0(rng_2);

#line 1426
    float3 dLoc_0 = cosineLocal_0(_S242, _S243);

#line 1426
    float3 rd_1 = normalize(float3(dLoc_0.x)  * tIn_0 + float3(dLoc_0.y)  * bIn_0 + float3(dLoc_0.z)  * _S241);

#line 1426
    uint step_1 = 0U;

#line 1426
    float3 pos_0 = _S240;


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
        float3 _S244 = max(*rwThr_0, float3(0.0f) );
        float csum_0 = _S244.x + _S244.y + _S244.z;
        if(csum_0 <= 9.99999997475242708e-07f)
        {

#line 1434
            return false;
        }

#line 1435
        float3 cpdf_0 = _S244 / float3(csum_0) ;
        float uc_0 = Rng_next_0(rng_2);
        float _S245 = cpdf_0.x;

#line 1437
        uint ch_0;

#line 1437
        if(uc_0 < _S245)
        {

#line 1437
            ch_0 = 0U;

#line 1437
        }
        else
        {

#line 1437
            if(uc_0 < (_S245 + cpdf_0.y))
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

        float _S246 = Rng_next_0(rng_2);

#line 1439
        float tStep_0 = - log(max(1.0f - _S246, 9.99999997475242708e-07f)) / _S238[ch_0];

        thread float tHit_1;
        thread float3 ngExit_0;
        thread uint exitPrim_1;
        thread float2 exitBary_1;

#line 1444
        bool _S247 = traceSameInstanceExit_0(targetInst_1, pos_0, rd_1, tStep_0, &tHit_1, &ngExit_0, &exitPrim_1, &exitBary_1, kernelContext_34);
        if(_S247)
        {
            float3 tr_0 = exp(- _S238 * float3(tHit_1) );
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
            float3 _S248 = sssExitShadingNormal_0(targetInst_1, exitPrim_1, exitBary_1, ngExit_0, _S239, kernelContext_34);
            *nExitShade_0 = _S248;
            return true;
        }

#line 1455
        float3 _S249 = float3(tStep_0) ;


        float3 pos_1 = pos_0 + rd_1 * _S249;
        float3 tr_1 = exp(- _S238 * _S249);
        float pdfScat_0 = dot(cpdf_0, _S238 * tr_1);
        if(pdfScat_0 <= 9.99999993922529029e-09f)
        {

#line 1462
            return false;
        }

#line 1463
        *rwThr_0 = *rwThr_0 * (_S238 * sssAlpha_0 * tr_1 / float3(pdfScat_0) );


        float _S250 = Rng_next_0(rng_2);

#line 1466
        float cosT_0 = 1.0f - 2.0f * _S250;
        float sinT_0 = sqrt(max(0.0f, 1.0f - cosT_0 * cosT_0));
        float _S251 = Rng_next_0(rng_2);

#line 1468
        float phi_1 = 6.2831854820251465f * _S251;
        float3 _S252 = float3(sinT_0 * cos(phi_1), sinT_0 * sin(phi_1), cosT_0);


        if(step_1 >= 6U)
        {
            float pr_0 = clamp(max((*rwThr_0).x, max((*rwThr_0).y, (*rwThr_0).z)), 0.05000000074505806f, 0.95999997854232788f);
            float _S253 = Rng_next_0(rng_2);

#line 1475
            if(_S253 > pr_0)
            {

#line 1476
                return false;
            }

#line 1477
            *rwThr_0 = *rwThr_0 / float3(pr_0) ;

#line 1472
        }

#line 1429
        uint _S254 = step_1 + 1U;

#line 1429
        rd_1 = _S252;

#line 1429
        step_1 = _S254;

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
bool nrcFallback_0(uint pixel_5, KernelContext_0 thread* kernelContext_35)
{
    uint w_4 = kernelContext_35->params_0[int(0)];
    uint _S255 = pixel_5 / w_4;

#line 155
    uint _S256 = _S255 * 32U / kernelContext_35->params_0[int(1)];

#line 155
    uint _S257 = _S256 * 32U;

#line 155
    uint _S258 = pixel_5 % w_4;

#line 155
    uint _S259 = _S258 * 32U / w_4;

#line 155
    uint tile_0 = _S257 + _S259;
    return ((kernelContext_35->params_0[49U + tile_0 / 32U] >> (tile_0 % 32U)) & 1U) != 0U;
}


#line 1496
uint packObjMat_0(uint objId_0, uint matId_0)
{

#line 1496
    return ((objId_0 & 65535U) << 16U) | (matId_0 & 65535U);
}


#line 1766
void restirGbuffer_0(uint pixel_6, float3 p_7, float3 n_8, float pHitT_0, float alpha_1, uint objMat_0, KernelContext_0 thread* kernelContext_36)
{
    uint co_1 = restirBase_0(pixel_6, kernelContext_36->params_0[int(6)] & 1U);
    *(kernelContext_36->restir_0+(co_1 + 6U)) = alpha_1;
    *(kernelContext_36->restir_0+(co_1 + 7U)) = (as_type<float>((objMat_0)));
    *(kernelContext_36->restir_0+(co_1 + 8U)) = p_7.x;
    *(kernelContext_36->restir_0+(co_1 + 9U)) = p_7.y;
    *(kernelContext_36->restir_0+(co_1 + 10U)) = p_7.z;
    *(kernelContext_36->restir_0+(co_1 + 11U)) = n_8.x;
    *(kernelContext_36->restir_0+(co_1 + 12U)) = n_8.y;
    *(kernelContext_36->restir_0+(co_1 + 13U)) = n_8.z;
    *(kernelContext_36->restir_0+(co_1 + 14U)) = (as_type<float>((1U)));
    *(kernelContext_36->restir_0+(co_1 + 15U)) = pHitT_0;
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
    float _S260 = Rng_next_0(rng_3);

#line 1527
    float angle_0 = _S260 * 6.2831854820251465f;
    float _S261 = Rng_next_0(rng_3);

#line 1528
    float rad_1 = sqrt(_S261) * float(spRadius_0);
    *dx_0 = int(round(cos(angle_0) * rad_1));
    *dy_0 = int(round(sin(angle_0) * rad_1));

#line 1530
    bool _S262;
    if((*dx_0) != int(0))
    {

#line 1531
        _S262 = true;

#line 1531
    }
    else
    {

#line 1531
        _S262 = (*dy_0) != int(0);

#line 1531
    }

#line 1531
    return _S262;
}


#line 1499
bool restirCompatible_0(uint ro_1, float3 p_8, float3 n_9, float pHitT_1, float alpha_2, uint objMat_1, bool crossFrameCenter_0, KernelContext_0 thread* kernelContext_37)
{
    if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 14U))))) == 0U)
    {

#line 1502
        return false;
    }
    if((dot(float3(*(kernelContext_37->restir_0+(ro_1 + 11U)), *(kernelContext_37->restir_0+(ro_1 + 12U)), *(kernelContext_37->restir_0+(ro_1 + 13U))), n_9)) < 0.89999997615814209f)
    {

#line 1505
        return false;
    }

#line 1506
    if((abs(*(kernelContext_37->restir_0+(ro_1 + 6U)) - alpha_2)) > 0.25f)
    {

#line 1507
        return false;
    }

#line 1508
    if(crossFrameCenter_0)
    {
        float prevDepth_0 = *(kernelContext_37->restir_0+(ro_1 + 15U));

#line 1510
        bool _S263;

        if((as_type<uint>((*(kernelContext_37->restir_0+(ro_1 + 7U))))) == objMat_1)
        {

#line 1512
            _S263 = (abs(prevDepth_0 - pHitT_1)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));

#line 1512
        }
        else
        {

#line 1512
            _S263 = false;

#line 1512
        }

#line 1511
        return _S263;
    }


    return (length(float3(*(kernelContext_37->restir_0+(ro_1 + 8U)), *(kernelContext_37->restir_0+(ro_1 + 9U)), *(kernelContext_37->restir_0+(ro_1 + 10U))) - p_8)) <= (0.05000000074505806f * max(pHitT_1, 0.0099999997764825821f));
}


#line 250
float DAniso_0(float3 h_7, float ax_0, float ay_0)
{
    float hx_0 = h_7.x / ax_0;
    float hy_0 = h_7.y / ay_0;
    float _S264 = h_7.z;

#line 254
    float d_6 = hx_0 * hx_0 + hy_0 * hy_0 + _S264 * _S264;
    return 1.0f / (3.1415927410125732f * ax_0 * ay_0 * d_6 * d_6);
}


#line 237
float G1Aniso_0(float3 v_5, float ax_1, float ay_1)
{
    float _S265 = max(abs(v_5.z), 9.9999997473787516e-06f);
    float _S266 = v_5.x;

#line 240
    float _S267 = v_5.y;

#line 240
    return 2.0f * _S265 / (_S265 + sqrt(ax_1 * ax_1 * _S266 * _S266 + ay_1 * ay_1 * _S267 * _S267 + _S265 * _S265));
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
float3 multiscatterFactor_0(const Surface_0 thread* s_4, float cosO_3, KernelContext_0 thread* kernelContext_38)
{
    if(kernelContext_38->params_0[int(29)] == 0U)
    {

#line 542
        return float3(1.0f) ;
    }

#line 542
    float3 _S268 = s_4->albedo_2;

#line 542
    float _S269 = ggxAlbedo_0(cosO_3, sqrt(0.5f * (s_4->alphaX_0 * s_4->alphaX_0 + s_4->alphaY_0 * s_4->alphaY_0)), kernelContext_38);

    return float3(1.0f)  + _S268 * float3((1.0f / max(_S269, 0.05000000074505806f) - 1.0f)) ;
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
Lobes_0 evalLobes_0(const Surface_0 thread* s_5, float3 woL_0, float3 wiL_0, KernelContext_0 thread* kernelContext_39)
{
    float3 hh_0 = normalize(woL_0 + wiL_0);
    float _S270 = max(dot(woL_0, hh_0), 0.0f);

#line 601
    float core_0;


    if(layeredBsdfCompiled_0)
    {

#line 604
        core_0 = DAniso_0(hh_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(woL_0, s_5->alphaX_0, s_5->alphaY_0) * G1Aniso_0(wiL_0, s_5->alphaX_0, s_5->alphaY_0) / (4.0f * woL_0.z);

#line 604
    }
    else
    {

#line 605
        float _S271 = woL_0.z;

#line 605
        core_0 = D_0(hh_0.z, s_5->alpha_5) * G1_0(_S271, s_5->alpha_5) * G1_0(wiL_0.z, s_5->alpha_5) / (4.0f * _S271);

#line 604
    }

#line 604
    float t_2;

    if(transmissionCompiled_0)
    {

#line 606
        t_2 = s_5->transmission_1;

#line 606
    }
    else
    {

#line 606
        t_2 = 0.0f;

#line 606
    }

#line 606
    float3 _S272 = s_5->albedo_2;
    float3 fMetal_0 = schlick_0(s_5->albedo_2, _S270);

#line 607
    float _S273 = s_5->ior_2;
    float3 fDielOpaque_0 = float3(fresnelDielectric_0(_S270, s_5->ior_2)) ;

#line 608
    float3 fDielTrans_0;
    if(transmissionCompiled_0)
    {

#line 609
        fDielTrans_0 = float3(fresnelDielectric_0(_S270, s_5->eta_2)) ;

#line 609
    }
    else
    {

#line 609
        fDielTrans_0 = fDielOpaque_0;

#line 609
    }

#line 609
    bool _S274;
    if(layeredBsdfCompiled_0)
    {

#line 610
        _S274 = (s_5->iridescence_0) > 0.0f;

#line 610
    }
    else
    {

#line 610
        _S274 = false;

#line 610
    }

#line 610
    float3 fMetal_1;

#line 610
    float3 fDielOpaque_1;

#line 610
    if(_S274)
    {
        float3 fIrid_0 = evalThinFilmFresnelRgb_0(_S270, s_5->iridescenceIor_0, s_5->iridescenceThickness_0, _S273, s_5->metallic_2, _S272);
        float3 _S275 = float3(s_5->iridescence_0) ;
        float3 _S276 = mix(fDielOpaque_0, fIrid_0, _S275);
        float3 _S277 = mix(fDielTrans_0, fIrid_0, _S275);

#line 615
        fMetal_1 = mix(fMetal_0, fIrid_0, _S275);

#line 615
        fDielTrans_0 = _S277;

#line 615
        fDielOpaque_1 = _S276;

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
    float _S278 = s_5->metallic_2;
    float3 _S279 = float3(s_5->metallic_2)  * fMetal_1;

#line 618
    float _S280 = woL_0.z;

#line 618
    float3 _S281 = multiscatterFactor_0(s_5, _S280, kernelContext_39);
    float _S282 = 1.0f - _S278;

#line 619
    float _S283 = 1.0f - t_2;

#line 618
    (&l_1)->specular_1 = _S279 * _S281 * float3(core_0)  + float3(_S282)  * (float3(t_2)  * fDielTrans_0 * float3(s_5->tComp_0)  + float3(_S283)  * fDielOpaque_1) * float3(core_0) ;

    float _S284 = wiL_0.z;

#line 620
    (&l_1)->diffuse_0 = float3((_S282 * _S283 * (1.0f - s_5->fSelEval_0)))  * _S272 * float3((_S284 / 3.1415927410125732f)) ;

    if(layeredBsdfCompiled_0)
    {

#line 622
        _S274 = (s_5->sheenP_0) > 0.0f;

#line 622
    }
    else
    {

#line 622
        _S274 = false;

#line 622
    }

#line 622
    if(_S274)
    {

#line 622
        float3 _S285 = float3((1.0f - s_5->sheenP_0)) ;

        (&l_1)->specular_1 = _S285 * (&l_1)->specular_1 + s_5->sheenColor_0 * float3(sheenCore_0(_S280, _S284, hh_0.z, s_5->sheenAlpha_0)) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S285;

#line 622
    }

#line 627
    if(layeredBsdfCompiled_0)
    {

#line 627
        _S274 = (s_5->coat_0) > 0.0f;

#line 627
    }
    else
    {

#line 627
        _S274 = false;

#line 627
    }

#line 627
    if(_S274)
    {

#line 627
        float3 _S286 = float3((1.0f - s_5->coatAtten_0)) ;



        (&l_1)->specular_1 = _S286 * (&l_1)->specular_1 + float3((s_5->coat_0 * fresnelDielectric_0(_S270, 1.5f) * (D_0(hh_0.z, s_5->coatAlpha_0) * G1_0(_S280, s_5->coatAlpha_0) * G1_0(_S284, s_5->coatAlpha_0) / (4.0f * _S280)))) ;
        (&l_1)->diffuse_0 = (&l_1)->diffuse_0 * _S286;

#line 627
    }

#line 634
    return l_1;
}


#line 670
float3 evalReflective_0(const Surface_0 thread* s_6, float3 woL_1, float3 wiL_1, KernelContext_0 thread* kernelContext_40)
{

#line 670
    Lobes_0 _S287 = evalLobes_0(s_6, woL_1, wiL_1, kernelContext_40);


    return _S287.specular_1 + _S287.diffuse_0;
}


#line 1785
void restirGIPrepare_0(uint pixel_7, uint objMat_2, float3 p_9, float3 n_10, float pHitT_2, const Surface_0 thread* surf_0, float3 T_0, float3 B_0, float3 woL_2, Rng_0 thread* rng_4, KernelContext_0 thread* kernelContext_41)
{
    uint w_5 = kernelContext_41->params_0[int(0)];
    uint _S288 = kernelContext_41->params_0[int(6)] & 1U;
    float _S289 = float(max(kernelContext_41->params_0[int(38)], 1U));



    float3 _S290 = float3(0.0f) ;

#line 1793
    bool hasHistory_0;



    if(kernelContext_41->params_0[int(6)] > 0U)
    {

#line 1797
        hasHistory_0 = true;

#line 1797
    }
    else
    {

#line 1797
        hasHistory_0 = kernelContext_41->params_0[int(99)] != 0U;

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

        if(kernelContext_41->params_0[int(6)] == 0U)
        {

#line 1800
            crossFrame_0 = kernelContext_41->params_0[int(99)] != 0U;

#line 1800
        }
        else
        {

#line 1800
            crossFrame_0 = false;

#line 1800
        }
        uint _S291 = pixel_7 % w_5;

#line 1801
        int nx_2 = int(_S291);
        uint _S292 = pixel_7 / w_5;

#line 1802
        int ny_0 = int(_S292);

#line 1802
        uint _S293;

        if(crossFrame_0)
        {

#line 1804
            _S293 = 0U;

#line 1804
        }
        else
        {

#line 1804
            _S293 = kernelContext_41->params_0[int(85)];

#line 1804
        }
        int _S294 = int(kernelContext_41->params_0[int(84)]);

        thread Rng_0 nrng_0;
        (&nrng_0)->state_0 = pcg_0(pixel_7 ^ (pcg_0(kernelContext_41->params_0[int(6)] * 2654435769U + 1367130551U + kernelContext_41->params_0[int(43)] * 1759714724U)));

#line 1808
        pSel_0 = 0.0f;

#line 1808
        cSel_0 = _S290;

#line 1808
        xSel_0 = _S290;

#line 1808
        nSel_0 = _S290;

#line 1808
        lSel_0 = _S290;

#line 1808
        k_2 = 0U;

#line 1808
        mTotal_0 = 0.0f;

#line 1808
        wsum_0 = 0.0f;
        for(;;)
        {

#line 1809
            if(k_2 < (1U + _S293))
            {
            }
            else
            {

#line 1809
                break;
            }

#line 1809
            bool _S295;

#line 1809
            bool _S296;

#line 1809
            int ny_1;

#line 1809
            int nx_3;



            if(k_2 > 0U)
            {
                thread int dx_1;

#line 1815
                thread int dy_1;
                bool _S297 = sampleDiskOffset_0(_S294, &nrng_0, &dx_1, &dy_1);

#line 1816
                if(!_S297)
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
                    _S295 = true;

#line 1820
                }
                else
                {

#line 1820
                    _S295 = nx_4 >= int(w_5);

#line 1820
                }

#line 1820
                if(_S295)
                {

#line 1820
                    _S296 = true;

#line 1820
                }
                else
                {

#line 1820
                    _S296 = ny_2 >= int(kernelContext_41->params_0[int(1)]);

#line 1820
                }

#line 1820
                if(_S296)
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
            uint ro_2 = restirBase_0(uint(ny_1) * w_5 + uint(nx_3), _S288 ^ 1U);

#line 1823
            float _S298 = surf_0->alpha_5;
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
            bool _S299 = restirCompatible_0(ro_2, p_9, n_10, pHitT_2, _S298, objMat_2, hasHistory_0, kernelContext_41);

#line 1824
            if(!_S299)
            {

#line 1825
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1826
            float _S300 = min(*(kernelContext_41->restir_0+(ro_2 + 26U)), _S289);
            if(_S300 <= 0.0f)
            {

#line 1828
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1829
            float mTotal_1 = mTotal_0 + _S300;
            if((as_type<uint>((*(kernelContext_41->restir_0+(ro_2 + 27U))))) == 0U)
            {

#line 1830
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1832
            float3 pq_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 8U)), *(kernelContext_41->restir_0+(ro_2 + 9U)), *(kernelContext_41->restir_0+(ro_2 + 10U)));
            float3 x2_0 = float3(*(kernelContext_41->restir_0+(ro_2 + 16U)), *(kernelContext_41->restir_0+(ro_2 + 17U)), *(kernelContext_41->restir_0+(ro_2 + 18U)));
            float3 n2_2 = float3(*(kernelContext_41->restir_0+(ro_2 + 19U)), *(kernelContext_41->restir_0+(ro_2 + 20U)), *(kernelContext_41->restir_0+(ro_2 + 21U)));
            float3 l2_1 = float3(*(kernelContext_41->restir_0+(ro_2 + 22U)), *(kernelContext_41->restir_0+(ro_2 + 23U)), *(kernelContext_41->restir_0+(ro_2 + 24U)));
            float3 toX_0 = x2_0 - p_9;
            float dR_0 = length(toX_0);
            float3 wi_0 = toX_0 / float3(max(dR_0, 9.99999997475242708e-07f)) ;
            float dQ_0 = length(x2_0 - pq_0);
            float cosT_2 = dot(n_10, wi_0);
            float cosR_0 = abs(dot(n2_2, wi_0));
            float cosQ_0 = abs(dot(n2_2, normalize(pq_0 - x2_0)));
            if(cosT_2 <= 0.0f)
            {

#line 1843
                _S295 = true;

#line 1843
            }
            else
            {

#line 1843
                _S295 = dR_0 < 0.0010000000474974513f;

#line 1843
            }

#line 1843
            if(_S295)
            {

#line 1843
                _S296 = true;

#line 1843
            }
            else
            {

#line 1843
                _S296 = dQ_0 < 0.0010000000474974513f;

#line 1843
            }

#line 1843
            bool _S301;

#line 1843
            if(_S296)
            {

#line 1843
                _S301 = true;

#line 1843
            }
            else
            {

#line 1843
                _S301 = cosR_0 < 0.05000000074505806f;

#line 1843
            }

#line 1843
            bool _S302;

#line 1843
            if(_S301)
            {

#line 1843
                _S302 = true;

#line 1843
            }
            else
            {

#line 1843
                _S302 = cosQ_0 < 0.05000000074505806f;

#line 1843
            }

#line 1843
            if(_S302)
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
            bool _S303;
            if(jac_0 > 5.0f)
            {

#line 1846
                _S303 = true;

#line 1846
            }
            else
            {

#line 1846
                _S303 = jac_0 < 0.20000000298023224f;

#line 1846
            }

#line 1846
            if(_S303)
            {

#line 1846
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1809
            float3 _S304 = evalReflective_0(surf_0, woL_2, float3(dot(wi_0, T_0), dot(wi_0, B_0), cosT_2), kernelContext_41);

#line 1848
            float3 c_7 = _S304 * l2_1;
            float phat_0 = lum_0(c_7);

#line 1849
            bool _S305;
            if(phat_0 <= 0.0f)
            {

#line 1850
                _S305 = true;

#line 1850
            }
            else
            {

#line 1850
                _S305 = !isfinite(phat_0);

#line 1850
            }

#line 1850
            bool _S306;

#line 1850
            if(_S305)
            {

#line 1850
                _S306 = true;

#line 1850
            }
            else
            {

#line 1850
                bool _S307 = occluded_0(p_9, wi_0, dR_0 * 0.99900001287460327f, kernelContext_41);

#line 1850
                _S306 = _S307;

#line 1850
            }

#line 1850
            if(_S306)
            {

#line 1850
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1852
            float wgt_0 = phat_0 * *(kernelContext_41->restir_0+(ro_2 + 25U)) * _S300 * jac_0;

#line 1852
            bool _S308;
            if(!isfinite(wgt_0))
            {

#line 1853
                _S308 = true;

#line 1853
            }
            else
            {

#line 1853
                _S308 = wgt_0 <= 0.0f;

#line 1853
            }

#line 1853
            if(_S308)
            {

#line 1853
                mTotal_0 = mTotal_1;
                k_2 = k_2 + 1U;

#line 1809
                continue;
            }

#line 1855
            float wsum_1 = wsum_0 + wgt_0;
            float _S309 = Rng_next_0(rng_4);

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
            if((_S309 * wsum_1) < wgt_0)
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
        cSel_0 = _S290;

#line 1798
        xSel_0 = _S290;

#line 1798
        nSel_0 = _S290;

#line 1798
        lSel_0 = _S290;

#line 1798
        wsum_0 = 0.0f;

#line 1798
        mTotal_0 = 0.0f;

#line 1798
    }

#line 1866
    uint so_0 = restirScratch_0(pixel_7);
    *(kernelContext_41->restir_0+so_0) = wsum_0;
    *(kernelContext_41->restir_0+(so_0 + 1U)) = mTotal_0;
    *(kernelContext_41->restir_0+(so_0 + 2U)) = pSel_0;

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
        *(kernelContext_41->restir_0+(so_0 + 3U + k_2)) = cSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 6U + k_2)) = xSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 9U + k_2)) = nSel_0[k_2];
        *(kernelContext_41->restir_0+(so_0 + 12U + k_2)) = lSel_0[k_2];

#line 1870
        k_2 = k_2 + 1U;

#line 1870
    }

#line 1877
    *(kernelContext_41->restir_0+(so_0 + 22U)) = (as_type<float>((0U)));
    return;
}


#line 823
uint packOct16_0(float3 n_11)
{
    float _S310 = n_11.z;
    float2 p_10 = n_11.xy * float2((1.0f / max(abs(n_11.x) + abs(n_11.y) + abs(_S310), 9.99999993922529029e-09f))) ;

#line 826
    float2 p_11;
    if(_S310 < 0.0f)
    {

#line 827
        float _S311;

        if((p_10.x) >= 0.0f)
        {

#line 829
            _S311 = 1.0f;

#line 829
        }
        else
        {

#line 829
            _S311 = -1.0f;

#line 829
        }

#line 829
        float _S312;

#line 829
        if((p_10.y) >= 0.0f)
        {

#line 829
            _S312 = 1.0f;

#line 829
        }
        else
        {

#line 829
            _S312 = -1.0f;

#line 829
        }

#line 829
        p_11 = (float2(1.0f)  - abs(p_10.yx)) * float2(_S311, _S312);

#line 827
    }
    else
    {

#line 827
        p_11 = p_10;

#line 827
    }

#line 834
    return (uint(int(round(clamp(p_11.x, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) | ((uint(int(round(clamp(p_11.y, -1.0f, 1.0f) * 32767.0f)) + int(32767)) & 65535U) << 16U);
}


#line 939
bool lightTreeSample_0(uint treeBase_2, float3 p_12, float3 n_12, bool isTransmissive_2, float u_3, uint thread* taggedId_0, float thread* pdf_3, KernelContext_0 thread* kernelContext_42)
{

    *pdf_3 = 1.0f;
    *taggedId_0 = 0U;

#line 943
    uint node_1 = 0U;

#line 943
    float _S313 = u_3;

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
        uint rightOrLeaf_1 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 13U])));
        if((rightOrLeaf_1 & 2147483648U) != 0U)
        {

#line 948
            float _S314 = lightTreeImportance_0(treeBase_2, node_1, p_12, n_12, isTransmissive_2, kernelContext_42);


            if(_S314 <= 0.0f)
            {

#line 952
                return false;
            }

#line 953
            *taggedId_0 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 12U])));
            return true;
        }
        uint left_1 = (as_type<uint>((kernelContext_42->emitCdf_0[o_5 + 12U])));

#line 956
        float _S315 = lightTreeImportance_0(treeBase_2, left_1, p_12, n_12, isTransmissive_2, kernelContext_42);

#line 956
        float _S316 = lightTreeImportance_0(treeBase_2, rightOrLeaf_1, p_12, n_12, isTransmissive_2, kernelContext_42);



        float sum_1 = _S315 + _S316;
        if(sum_1 <= 0.0f)
        {

#line 962
            return false;
        }

#line 963
        float pl_0 = _S315 / sum_1;
        if(_S313 < pl_0)
        {
            float _S317 = min(_S313 / max(pl_0, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * pl_0;

#line 967
            node_1 = left_1;

#line 967
            _S313 = _S317;

#line 964
        }
        else
        {

#line 972
            float _S318 = 1.0f - pl_0;

#line 972
            float _S319 = min((_S313 - pl_0) / max(_S318, 9.999999960041972e-13f), 0.99999898672103882f);
            *pdf_3 = *pdf_3 * _S318;

#line 973
            node_1 = rightOrLeaf_1;

#line 973
            _S313 = _S319;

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
float iesFactor_0(uint po_0, float3 d_8, KernelContext_0 thread* kernelContext_43)
{
    float _S320 = dot(d_8, float3((as_type<float>((kernelContext_43->lights_0[po_0]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 1U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 2U])))));
    float _S321 = dot(d_8, float3((as_type<float>((kernelContext_43->lights_0[po_0 + 3U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 4U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 5U])))));

    float th_0 = degrees_0(acos(clamp(- dot(d_8, float3((as_type<float>((kernelContext_43->lights_0[po_0 + 6U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 7U]))), (as_type<float>((kernelContext_43->lights_0[po_0 + 8U]))))), -1.0f, 1.0f)));

#line 360
    float ph_0;
    if((abs(_S320) + abs(_S321)) > 1.00000001168609742e-07f)
    {

#line 361
        ph_0 = degrees_0(atan2(_S321, _S320));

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

    uint _S322 = min(uint(th_0), 179U);
    uint _S323 = min(uint(ph_0), 359U);
    float ft_0 = th_0 - float(_S322);

    uint t_3 = po_0 + 9U;
    uint _S324 = t_3 + _S323 * 181U + _S322;
    uint _S325 = t_3 + (_S323 + 1U) * 181U + _S322;
    return mix(mix((as_type<float>((kernelContext_43->lights_0[_S324]))), (as_type<float>((kernelContext_43->lights_0[_S324 + 1U]))), ft_0), mix((as_type<float>((kernelContext_43->lights_0[_S325]))), (as_type<float>((kernelContext_43->lights_0[_S325 + 1U]))), ft_0), ph_0 - float(_S323));
}


#line 639
float3 evalTransmissive_0(const Surface_0 thread* s_7, float3 woL_3, float3 wiL_2)
{

#line 639
    bool _S326;

    if(!transmissionCompiled_0)
    {

#line 641
        _S326 = true;

#line 641
    }
    else
    {

#line 641
        _S326 = (s_7->transmission_1) <= 0.0f;

#line 641
    }

#line 641
    if(_S326)
    {

#line 641
        _S326 = true;

#line 641
    }
    else
    {

#line 641
        _S326 = (s_7->metallic_2) >= 1.0f;

#line 641
    }

#line 641
    if(_S326)
    {

#line 641
        _S326 = true;

#line 641
    }
    else
    {

#line 641
        _S326 = (s_7->alpha_5) < 0.0020000000949949026f;

#line 641
    }

#line 641
    if(_S326)
    {

#line 641
        _S326 = true;

#line 641
    }
    else
    {

#line 641
        _S326 = (wiL_2.z) >= 0.0f;

#line 641
    }

#line 641
    if(_S326)
    {

#line 642
        return float3(0.0f) ;
    }

#line 642
    float _S327 = s_7->eta_2;
    if((abs(s_7->eta_2 - 1.0f)) < 9.9999997473787516e-05f)
    {

#line 644
        return float3(0.0f) ;
    }

#line 645
    float3 ht_0 = - (woL_3 + float3(_S327)  * wiL_2);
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
        _S326 = true;

#line 654
    }
    else
    {

#line 654
        _S326 = lh_0 >= 0.0f;

#line 654
    }

#line 654
    if(_S326)
    {

#line 655
        return float3(0.0f) ;
    }

#line 656
    float denom_0 = vh_0 + _S327 * lh_0;
    float denom2_0 = denom_0 * denom_0;
    if(denom2_0 < 9.99999997475242708e-07f)
    {

#line 659
        return float3(0.0f) ;
    }

#line 660
    float F_0 = fresnelDielectric_0(vh_0, _S327);

#line 660
    float dg_1;

    if(layeredBsdfCompiled_0)
    {

#line 662
        dg_1 = DAniso_0(ht_2, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(woL_3, s_7->alphaX_0, s_7->alphaY_0) * G1Aniso_0(wiL_2, s_7->alphaX_0, s_7->alphaY_0);

#line 662
    }
    else
    {

#line 662
        dg_1 = D_0(ht_2.z, s_7->alpha_5) * G1_0(woL_3.z, s_7->alpha_5) * G1_0(abs(wiL_2.z), s_7->alpha_5);

#line 662
    }

    float btdfCos_0 = vh_0 * abs(lh_0) / max(woL_3.z, 9.9999997473787516e-05f) * ((1.0f - F_0) * dg_1) / denom2_0;
    float _S328 = (1.0f - s_7->metallic_2) * s_7->transmission_1;
    if(layeredBsdfCompiled_0)
    {

#line 666
        dg_1 = (1.0f - s_7->sheenP_0) * (1.0f - s_7->coatAtten_0);

#line 666
    }
    else
    {

#line 666
        dg_1 = 1.0f;

#line 666
    }
    return s_7->albedo_2 * float3((_S328 * dg_1 * s_7->tComp_0 * btdfCos_0)) ;
}


#line 732
float reflectivePdf_0(const Surface_0 thread* s_8, float3 woL_4, float3 wiL_3)
{
    float3 hh_1 = normalize(woL_4 + wiL_3);
    float _S329 = max(dot(woL_4, hh_1), 0.0f);

#line 735
    float spec_0;

    if(layeredBsdfCompiled_0)
    {

#line 737
        spec_0 = G1Aniso_0(woL_4, s_8->alphaX_0, s_8->alphaY_0) * DAniso_0(hh_1, s_8->alphaX_0, s_8->alphaY_0) / (4.0f * woL_4.z);

#line 737
    }
    else
    {

#line 738
        float _S330 = woL_4.z;

#line 738
        spec_0 = G1_0(_S330, s_8->alpha_5) * D_0(hh_1.z, s_8->alpha_5) / (4.0f * _S330);

#line 737
    }

#line 737
    float t_4;

    if(transmissionCompiled_0)
    {

#line 739
        t_4 = s_8->transmission_1;

#line 739
    }
    else
    {

#line 739
        t_4 = 0.0f;

#line 739
    }

#line 739
    float _S331 = s_8->metallic_2;
    float _S332 = 1.0f - s_8->metallic_2;

#line 740
    float q_5;

#line 740
    if(transmissionCompiled_0)
    {

#line 740
        q_5 = fresnelDielectric_0(_S329, s_8->eta_2);

#line 740
    }
    else
    {

#line 740
        q_5 = 0.0f;

#line 740
    }

#line 740
    float _S333 = 1.0f - t_4;
    float _S334 = wiL_3.z;
    float q_6 = (_S331 + _S332 * (t_4 * q_5 + _S333 * s_8->fSel_0)) * spec_0 + _S332 * _S333 * (1.0f - s_8->fSel_0) * _S334 / 3.1415927410125732f;

#line 742
    bool _S335;
    if(layeredBsdfCompiled_0)
    {

#line 743
        _S335 = (s_8->sheenP_0) > 0.0f;

#line 743
    }
    else
    {

#line 743
        _S335 = false;

#line 743
    }

#line 743
    if(_S335)
    {

#line 743
        q_5 = (1.0f - s_8->sheenP_0) * q_6 + s_8->sheenP_0 * _S334 / 3.1415927410125732f;

#line 743
    }
    else
    {

#line 743
        q_5 = q_6;

#line 743
    }

    if(layeredBsdfCompiled_0)
    {

#line 745
        _S335 = (s_8->coat_0) > 0.0f;

#line 745
    }
    else
    {

#line 745
        _S335 = false;

#line 745
    }

#line 745
    if(_S335)
    {
        float _S336 = woL_4.z;

#line 747
        q_5 = (1.0f - s_8->coatP_0) * q_5 + s_8->coatP_0 * (G1_0(_S336, s_8->coatAlpha_0) * D_0(hh_1.z, s_8->coatAlpha_0) / (4.0f * _S336));

#line 745
    }

#line 750
    return q_5;
}


#line 455
uint sampleAlias_0(float device* table_0, uint base_3, uint n_13, float u_4)
{
    float x_6 = u_4 * float(n_13);
    uint _S337 = min(uint(x_6), n_13 - 1U);

    uint _S338 = base_3 + 2U * _S337;

#line 460
    uint _S339;

#line 460
    if((x_6 - float(_S337)) < table_0[_S338])
    {

#line 460
        _S339 = _S337;

#line 460
    }
    else
    {

#line 460
        _S339 = (as_type<uint>((table_0[_S338 + 1U])));

#line 460
    }

#line 460
    return _S339;
}

float3 envSample_0(float u1_2, float u2_2, float u3_0, float u4_0, float thread* pdf_4, float3 thread* le_0, KernelContext_0 thread* kernelContext_44)
{
    uint w_6 = kernelContext_44->params_0[int(24)];
    uint h_8 = kernelContext_44->params_0[int(25)];
    uint j_4 = sampleAlias_0(kernelContext_44->envMarginal_0, 0U, h_8, u1_2);
    uint i_6 = sampleAlias_0(kernelContext_44->envCond_0, j_4 * w_6 * 2U, w_6, u2_2);
    float phi_2 = ((float(i_6) + u3_0) / float(w_6) - 0.5f) * 2.0f * 3.1415927410125732f;
    float theta_0 = (float(j_4) + u4_0) / float(h_8) * 3.1415927410125732f;
    float st_1 = sin(theta_0);

#line 471
    float3 _S340 = envTexel_0(i_6, j_4, kernelContext_44);
    *le_0 = _S340;
    float _S341 = lum_0(_S340);

#line 473
    float _S342 = pf_0(26U, kernelContext_44);

#line 473
    *pdf_4 = _S341 * _S342;
    return float3(st_1 * sin(phi_2), cos(theta_0), - st_1 * cos(phi_2));
}


#line 74
constant bool fc_deferredShadowCompiled_0 [[function_constant(7)]];
constant bool deferredShadowCompiled_0 = is_function_constant_defined(fc_deferredShadowCompiled_0) ? fc_deferredShadowCompiled_0 : false;

#line 697
void Parts_addLight_0(Parts_0 thread* this_3, uint depth_3, uint cls_4, float3 c_8, float3 cd_0, float3 cs_0, KernelContext_0 thread* kernelContext_45)
{
    if(depth_3 > 0U)
    {

#line 699
        float3 _S343 = clampIndirect_0(depth_3, c_8, kernelContext_45);


        this_3->total_0 = this_3->total_0 + _S343;
        if(lightingCompiled_0)
        {

#line 704
            Parts_file_0(this_3, depth_3, cls_4, _S343);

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
void addSlot_0(uint pixel_8, uint slot_0, float3 u_5, float3 s_9, float3 wi_1, float lit_0, float r_6, KernelContext_0 thread* kernelContext_46)
{

#line 376
    bool _S344;

    if(any(isnan(u_5)))
    {

#line 378
        _S344 = true;

#line 378
    }
    else
    {

#line 378
        _S344 = any(isinf(u_5));

#line 378
    }

#line 378
    if(_S344)
    {

#line 378
        _S344 = true;

#line 378
    }
    else
    {

#line 378
        _S344 = any(isnan(s_9));

#line 378
    }

#line 378
    if(_S344)
    {

#line 378
        _S344 = true;

#line 378
    }
    else
    {

#line 378
        _S344 = any(isinf(s_9));

#line 378
    }

#line 378
    if(_S344)
    {

#line 379
        return;
    }

#line 380
    uint o_6 = 89U * pixel_8 + 17U + 12U * slot_0;
    float w_7 = lum_0(u_5);
    float wd_0 = w_7 + lum_0(s_9);
    float device* _S345 = kernelContext_46->lighting_0+o_6;

#line 383
    *_S345 = *_S345 + u_5.x;
    float device* _S346 = kernelContext_46->lighting_0+(o_6 + 1U);

#line 384
    *_S346 = *_S346 + u_5.y;
    float device* _S347 = kernelContext_46->lighting_0+(o_6 + 2U);

#line 385
    *_S347 = *_S347 + u_5.z;
    float device* _S348 = kernelContext_46->lighting_0+(o_6 + 3U);

#line 386
    *_S348 = *_S348 + w_7;
    float device* _S349 = kernelContext_46->lighting_0+(o_6 + 4U);

#line 387
    *_S349 = *_S349 + w_7 * r_6;
    float device* _S350 = kernelContext_46->lighting_0+(o_6 + 5U);

#line 388
    *_S350 = *_S350 + s_9.x;
    float device* _S351 = kernelContext_46->lighting_0+(o_6 + 6U);

#line 389
    *_S351 = *_S351 + s_9.y;
    float device* _S352 = kernelContext_46->lighting_0+(o_6 + 7U);

#line 390
    *_S352 = *_S352 + s_9.z;
    float device* _S353 = kernelContext_46->lighting_0+(o_6 + 8U);

#line 391
    *_S353 = *_S353 + wd_0 * wi_1.x;
    float device* _S354 = kernelContext_46->lighting_0+(o_6 + 9U);

#line 392
    *_S354 = *_S354 + wd_0 * wi_1.y;
    float device* _S355 = kernelContext_46->lighting_0+(o_6 + 10U);

#line 393
    *_S355 = *_S355 + wd_0 * wi_1.z;
    float device* _S356 = kernelContext_46->lighting_0+(o_6 + 11U);

#line 394
    *_S356 = *_S356 + wd_0 * lit_0;
    return;
}


#line 1537
bool restirLight_0(uint e_0, uint recv_0, float3 x_7, float3 p_13, float3 n_14, float3 thread* wi_2, float thread* dist_1, float thread* cosi_1, float3 thread* g_0, float thread* plsa_0, KernelContext_0 thread* kernelContext_47)
{
    uint o_7 = e_0 * 16U;
    float3 a_6 = float3(kernelContext_47->emitters_0[o_7], kernelContext_47->emitters_0[o_7 + 1U], kernelContext_47->emitters_0[o_7 + 2U]);
    float3 b_1 = float3(kernelContext_47->emitters_0[o_7 + 3U], kernelContext_47->emitters_0[o_7 + 4U], kernelContext_47->emitters_0[o_7 + 5U]);
    float3 c_9 = float3(kernelContext_47->emitters_0[o_7 + 6U], kernelContext_47->emitters_0[o_7 + 7U], kernelContext_47->emitters_0[o_7 + 8U]);
    float3 toL_0 = x_7 - p_13;
    float d2_0 = dot(toL_0, toL_0);
    float _S357 = sqrt(d2_0);

#line 1545
    *dist_1 = _S357;
    float3 _S358 = toL_0 / float3(max(_S357, 9.99999997475242708e-07f)) ;

#line 1546
    *wi_2 = _S358;
    float cosl_0 = abs(dot(normalize(cross(b_1 - a_6, c_9 - a_6)), _S358));
    *cosi_1 = dot(n_14, _S358);
    float sp_0 = areaSpreadFactor_0(cosl_0, kernelContext_47->emitters_0[o_7 + 15U]);
    *g_0 = float3(kernelContext_47->emitters_0[o_7 + 9U], kernelContext_47->emitters_0[o_7 + 10U], kernelContext_47->emitters_0[o_7 + 11U]) * float3((sp_0 * cosl_0 / max(d2_0, 9.999999960041972e-13f))) ;


    *plsa_0 = kernelContext_47->emitters_0[o_7 + 13U] * d2_0 / (max(kernelContext_47->emitters_0[o_7 + 12U], 1.00000000317107685e-30f) * max(cosl_0, 9.9999997473787516e-06f));

#line 1553
    bool _S359;

    if((*cosi_1) > 0.0f)
    {

#line 1555
        _S359 = cosl_0 > 9.9999997473787516e-06f;

#line 1555
    }
    else
    {

#line 1555
        _S359 = false;

#line 1555
    }

#line 1555
    if(_S359)
    {

#line 1555
        _S359 = sp_0 > 0.0f;

#line 1555
    }
    else
    {

#line 1555
        _S359 = false;

#line 1555
    }

#line 1555
    if(_S359)
    {

#line 1555
        _S359 = d2_0 > 9.999999960041972e-13f;

#line 1555
    }
    else
    {

#line 1555
        _S359 = false;

#line 1555
    }

#line 1555
    if(_S359)
    {

#line 1555
        _S359 = ((as_type<uint>((kernelContext_47->emitters_0[o_7 + 14U]))) & recv_0) != 0U;

#line 1555
    }
    else
    {

#line 1555
        _S359 = false;

#line 1555
    }

#line 1555
    return _S359;
}


float restirMis_0(const Surface_0 thread* surf_1, float3 woL_5, float3 wiL_4, float plsa_1)
{

#line 1559
    float _S360 = reflectivePdf_0(surf_1, woL_5, wiL_4);


    float _S361 = plsa_1 * plsa_1;

#line 1562
    return _S361 / max(_S361 + _S360 * _S360, 1.00000000317107685e-30f);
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
RestirPick_0 restirDI_0(uint pixel_9, uint recv_1, uint objMat_3, float3 p_14, float3 n_15, float pHitT_3, const Surface_0 thread* surf_2, float3 T_1, float3 B_1, float3 woL_6, Rng_0 thread* rng_5, KernelContext_0 thread* kernelContext_48)
{

#line 1579
    uint selE_0;

#line 1579
    float q_7;

#line 1579
    float phat_1;

#line 1579
    float selPhat_0;

#line 1579
    float3 selX_0;

#line 1579
    bool hasHistory_1;

    uint w_8 = kernelContext_48->params_0[int(0)];
    uint cur_0 = kernelContext_48->params_0[int(6)] & 1U;
    uint _S362 = kernelContext_48->params_0[int(23)];
    float _S363 = float(max(kernelContext_48->params_0[int(38)], 1U));
    float mInit_0 = float(max(kernelContext_48->params_0[int(37)], 1U));



    float3 _S364 = float3(0.0f) ;

#line 1589
    uint selE_1 = 0U;

#line 1589
    float selPhat_1 = 0.0f;

#line 1589
    float3 selX_1 = _S364;

#line 1589
    uint k_3 = 0U;

#line 1589
    float mTotal_2 = 0.0f;

#line 1589
    float wsum_2 = 0.0f;

    for(;;)
    {

#line 1591
        if(k_3 < (max(kernelContext_48->params_0[int(37)], 1U)))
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
        uint lo_0 = sampleAlias_0(kernelContext_48->emitCdf_0, 0U, _S362, ue_0);
        uint o_8 = lo_0 * 16U;



        float su_0 = sqrt(ua_0);
        float3 x_9 = float3(kernelContext_48->emitters_0[o_8], kernelContext_48->emitters_0[o_8 + 1U], kernelContext_48->emitters_0[o_8 + 2U]) * float3((1.0f - su_0))  + float3(kernelContext_48->emitters_0[o_8 + 3U], kernelContext_48->emitters_0[o_8 + 4U], kernelContext_48->emitters_0[o_8 + 5U]) * float3((su_0 * (1.0f - ub_0)))  + float3(kernelContext_48->emitters_0[o_8 + 6U], kernelContext_48->emitters_0[o_8 + 7U], kernelContext_48->emitters_0[o_8 + 8U]) * float3((su_0 * ub_0)) ;
        float area_0 = kernelContext_48->emitters_0[o_8 + 12U];
        if(area_0 > 0.0f)
        {

#line 1604
            q_7 = kernelContext_48->emitters_0[o_8 + 13U] / area_0;

#line 1604
        }
        else
        {

#line 1604
            q_7 = 0.0f;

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

        if(q_7 > 0.0f)
        {

#line 1608
            bool _S365 = restirLight_0(lo_0, recv_1, x_9, p_14, n_15, &wi_3, &dist_2, &cosi_2, &g_1, &plsa_2, kernelContext_48);

#line 1608
            hasHistory_1 = _S365;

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
            float3 _S366 = evalReflective_0(surf_2, woL_6, wiL_5, kernelContext_48);
            float _S367 = lum_0(_S366 * g_1);

#line 1611
            float _S368 = restirMis_0(surf_2, woL_6, wiL_5, plsa_2);

#line 1611
            phat_1 = _S367 * _S368;

#line 1608
        }
        else
        {

#line 1608
            phat_1 = 0.0f;

#line 1608
        }

#line 1613
        float wgt_1 = phat_1 / max(q_7, 1.00000000317107685e-30f);
        float mTotal_3 = mTotal_2 + 1.0f;
        if(phat_1 > 0.0f)
        {
            float wsum_3 = wsum_2 + wgt_1;
            float _S369 = Rng_next_0(rng_5);

#line 1618
            if((_S369 * wsum_3) < wgt_1)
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
    if(kernelContext_48->params_0[int(6)] > 0U)
    {

#line 1627
        hasHistory_1 = true;

#line 1627
    }
    else
    {

#line 1627
        hasHistory_1 = kernelContext_48->params_0[int(99)] != 0U;

#line 1627
    }

#line 1627
    uint k_4;

#line 1627
    bool crossFrame_1;

#line 1627
    bool _S370;

#line 1627
    bool _S371;

#line 1627
    bool _S372;

#line 1627
    int ny_3;

#line 1627
    int nx_5;
    if(hasHistory_1)
    {
        if(kernelContext_48->params_0[int(6)] == 0U)
        {

#line 1630
            crossFrame_1 = kernelContext_48->params_0[int(99)] != 0U;

#line 1630
        }
        else
        {

#line 1630
            crossFrame_1 = false;

#line 1630
        }
        uint _S373 = pixel_9 % w_8;

#line 1631
        int nx_6 = int(_S373);
        uint _S374 = pixel_9 / w_8;

#line 1632
        int ny_4 = int(_S374);



        if(crossFrame_1)
        {

#line 1636
            k_3 = 0U;

#line 1636
        }
        else
        {

#line 1636
            k_3 = kernelContext_48->params_0[int(85)];

#line 1636
        }
        int _S375 = int(kernelContext_48->params_0[int(84)]);


        thread Rng_0 nrng_1;
        (&nrng_1)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_48->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_48->params_0[int(43)] * 1759714724U)));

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
                bool _S376 = sampleDiskOffset_0(_S375, &nrng_1, &dx_2, &dy_2);

#line 1649
                if(!_S376)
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
                    _S370 = true;

#line 1653
                }
                else
                {

#line 1653
                    _S370 = ny_5 < int(0);

#line 1653
                }

#line 1653
                if(_S370)
                {

#line 1653
                    _S371 = true;

#line 1653
                }
                else
                {

#line 1653
                    _S371 = nx_7 >= int(w_8);

#line 1653
                }

#line 1653
                if(_S371)
                {

#line 1653
                    _S372 = true;

#line 1653
                }
                else
                {

#line 1653
                    _S372 = ny_5 >= int(kernelContext_48->params_0[int(1)]);

#line 1653
                }

#line 1653
                if(_S372)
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
            float _S377 = surf_2->alpha_5;
            if(crossFrame_1)
            {

#line 1657
                _S370 = k_4 == 0U;

#line 1657
            }
            else
            {

#line 1657
                _S370 = false;

#line 1657
            }

#line 1657
            bool _S378 = restirCompatible_0(ro_3, p_14, n_15, pHitT_3, _S377, objMat_3, _S370, kernelContext_48);

#line 1657
            if(!_S378)
            {

#line 1658
                k_4 = k_4 + 1U;

#line 1642
                continue;
            }

#line 1659
            float _S379 = min(*(kernelContext_48->restir_0+(ro_3 + 5U)), _S363);
            if(_S379 <= 0.0f)
            {

#line 1661
                k_4 = k_4 + 1U;

#line 1642
                continue;
            }

#line 1662
            uint ei_0 = (as_type<uint>((*(kernelContext_48->restir_0+ro_3))));
            float mTotal_4 = mTotal_2 + _S379;
            if(ei_0 == 0U)
            {

#line 1664
                mTotal_2 = mTotal_4;
                k_4 = k_4 + 1U;

#line 1642
                continue;
            }

#line 1666
            float3 xc_0 = float3(*(kernelContext_48->restir_0+(ro_3 + 1U)), *(kernelContext_48->restir_0+(ro_3 + 2U)), *(kernelContext_48->restir_0+(ro_3 + 3U)));
            thread float3 wi_4;

#line 1667
            thread float3 g_2;
            thread float dist_3;

#line 1668
            thread float cosi_3;

#line 1668
            thread float plsa_3;

#line 1668
            bool _S380 = restirLight_0(ei_0 - 1U, recv_1, xc_0, p_14, n_15, &wi_4, &dist_3, &cosi_3, &g_2, &plsa_3, kernelContext_48);

            if(_S380)
            {
                float3 wiL_6 = float3(dot(wi_4, T_1), dot(wi_4, B_1), cosi_3);

#line 1672
                float3 _S381 = evalReflective_0(surf_2, woL_6, wiL_6, kernelContext_48);
                float _S382 = lum_0(_S381 * g_2);

#line 1673
                float _S383 = restirMis_0(surf_2, woL_6, wiL_6, plsa_3);

#line 1673
                q_7 = _S382 * _S383;

#line 1670
            }
            else
            {

#line 1670
                q_7 = 0.0f;

#line 1670
            }

#line 1675
            float wgt_2 = q_7 * *(kernelContext_48->restir_0+(ro_3 + 4U)) * _S379;
            if(wgt_2 > 0.0f)
            {

#line 1676
                _S371 = isfinite(wgt_2);

#line 1676
            }
            else
            {

#line 1676
                _S371 = false;

#line 1676
            }

#line 1676
            if(_S371)
            {
                float wsum_4 = wsum_2 + wgt_2;
                float _S384 = Rng_next_0(rng_5);

#line 1679
                if((_S384 * wsum_4) < wgt_2)
                {

#line 1679
                    selE_0 = ei_0;

#line 1679
                    phat_1 = q_7;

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


        uint _S385 = selE_1 - 1U;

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
        bool _S386 = restirLight_0(_S385, recv_1, selX_1, p_14, n_15, &wi_5, &dist_4, &cosi_4, &g_3, &plsa_4, kernelContext_48);

#line 1697
        bool _S387 = occluded_0(p_14, wi_5, dist_4 * 0.99900001287460327f, kernelContext_48);

        (&r_7)->occ_0 = _S387;
        if(!_S387)
        {

#line 1706
            if(hasHistory_1)
            {
                if(kernelContext_48->params_0[int(6)] == 0U)
                {

#line 1708
                    crossFrame_1 = kernelContext_48->params_0[int(99)] != 0U;

#line 1708
                }
                else
                {

#line 1708
                    crossFrame_1 = false;

#line 1708
                }
                uint _S388 = pixel_9 % w_8;

#line 1709
                int nx_8 = int(_S388);
                uint _S389 = pixel_9 / w_8;

#line 1710
                int ny_6 = int(_S389);
                if(crossFrame_1)
                {

#line 1711
                    k_3 = 0U;

#line 1711
                }
                else
                {

#line 1711
                    k_3 = kernelContext_48->params_0[int(85)];

#line 1711
                }
                int _S390 = int(kernelContext_48->params_0[int(84)]);
                thread Rng_0 nrng_2;
                (&nrng_2)->state_0 = pcg_0(pixel_9 ^ (pcg_0(kernelContext_48->params_0[int(6)] * 2654435769U + 608135816U + kernelContext_48->params_0[int(43)] * 1759714724U)));

#line 1714
                k_4 = 0U;

#line 1714
                q_7 = mInit_0;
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
                        bool _S391 = sampleDiskOffset_0(_S390, &nrng_2, &dx_3, &dy_3);

#line 1722
                        if(!_S391)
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
                            _S370 = true;

#line 1726
                        }
                        else
                        {

#line 1726
                            _S370 = nx_9 >= int(w_8);

#line 1726
                        }

#line 1726
                        if(_S370)
                        {

#line 1726
                            _S371 = true;

#line 1726
                        }
                        else
                        {

#line 1726
                            _S371 = ny_7 >= int(kernelContext_48->params_0[int(1)]);

#line 1726
                        }

#line 1726
                        if(_S371)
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
                    float _S392 = surf_2->alpha_5;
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
                    bool _S393 = restirCompatible_0(ro_4, p_14, n_15, pHitT_3, _S392, objMat_3, hasHistory_1, kernelContext_48);

#line 1730
                    if(!_S393)
                    {

#line 1731
                        k_4 = k_4 + 1U;

#line 1715
                        continue;
                    }

#line 1732
                    float _S394 = min(*(kernelContext_48->restir_0+(ro_4 + 5U)), _S363);
                    if(_S394 <= 0.0f)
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
                        _S370 = k_4 == 0U;

#line 1735
                    }
                    else
                    {

#line 1735
                        _S370 = false;

#line 1735
                    }

#line 1735
                    if(_S370)
                    {

#line 1735
                        selX_0 = p_14;

#line 1735
                    }
                    else
                    {

#line 1735
                        selX_0 = float3(*(kernelContext_48->restir_0+(ro_4 + 8U)), *(kernelContext_48->restir_0+(ro_4 + 9U)), *(kernelContext_48->restir_0+(ro_4 + 10U)));

#line 1735
                    }
                    if(crossFrame_1)
                    {

#line 1736
                        _S371 = k_4 == 0U;

#line 1736
                    }
                    else
                    {

#line 1736
                        _S371 = false;

#line 1736
                    }

#line 1736
                    float3 qn_0;

#line 1736
                    if(_S371)
                    {

#line 1736
                        qn_0 = n_15;

#line 1736
                    }
                    else
                    {

#line 1736
                        qn_0 = float3(*(kernelContext_48->restir_0+(ro_4 + 11U)), *(kernelContext_48->restir_0+(ro_4 + 12U)), *(kernelContext_48->restir_0+(ro_4 + 13U)));

#line 1736
                    }
                    if((length(selX_0 - p_14)) < 9.9999997473787516e-05f)
                    {

#line 1737
                        q_7 = q_7 + _S394;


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
                    bool _S395 = restirLight_0(_S385, recv_1, selX_1, selX_0, qn_0, &qwi_0, &qdist_0, &qcosi_0, &qg_0, &qplsa_0, kernelContext_48);

                    if(_S395)
                    {

#line 1745
                        bool _S396 = occluded_0(selX_0, qwi_0, qdist_0 * 0.99900001287460327f, kernelContext_48);

#line 1745
                        _S372 = !_S396;

#line 1745
                    }
                    else
                    {

#line 1745
                        _S372 = false;

#line 1745
                    }

#line 1744
                    if(_S372)
                    {

#line 1744
                        phat_1 = q_7 + _S394;

#line 1744
                    }
                    else
                    {

#line 1744
                        phat_1 = q_7;

#line 1744
                    }

#line 1744
                    q_7 = phat_1;

#line 1715
                    k_4 = k_4 + 1U;

#line 1715
                }

#line 1706
            }
            else
            {

#line 1706
                q_7 = mInit_0;

#line 1706
            }

#line 1751
            float wOut_0 = wsum_2 / max(q_7 * selPhat_1, 1.00000000317107685e-30f);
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
    *(kernelContext_48->restir_0+co_2) = (as_type<float>((selE_1)));
    *(kernelContext_48->restir_0+(co_2 + 1U)) = selX_1.x;
    *(kernelContext_48->restir_0+(co_2 + 2U)) = selX_1.y;
    *(kernelContext_48->restir_0+(co_2 + 3U)) = selX_1.z;
    float device* _S397 = kernelContext_48->restir_0+(co_2 + 4U);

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
    *_S397 = selPhat_1;
    *(kernelContext_48->restir_0+(co_2 + 5U)) = mTotal_2;
    return r_7;
}


#line 149
float4 nrcBounds_0(KernelContext_0 thread* kernelContext_49)
{

#line 149
    float _S398 = pf_0(45U, kernelContext_49);

#line 149
    float _S399 = pf_0(46U, kernelContext_49);

#line 149
    float _S400 = pf_0(47U, kernelContext_49);

#line 149
    float _S401 = pf_0(48U, kernelContext_49);

#line 149
    return float4(_S398, _S399, _S400, _S401);
}


#line 53 "shaders/include/nrc_net.slang"
float3 nrcUnit_0(float3 p_15, KernelContext_0 thread* kernelContext_50)
{

#line 53
    float4 _S402 = nrcBounds_0(kernelContext_50);

#line 53
    return saturate((p_15 - _S402.xyz) * float3(_S402.w) );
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

    float3 s_10 = u_6 * float3(nrcLevelRes_0(level_1)) ;
    float3 f_0 = floor(s_10);
    float3 t_5 = s_10 - f_0;
    uint _S403 = k_5 & 1U;

#line 47
    uint _S404 = (k_5 >> 1U) & 1U;

#line 47
    uint _S405 = (k_5 >> 2U) & 1U;
    uint3 c_11 = uint3(f_0) + uint3(_S403, _S404, _S405);

#line 48
    float _S406;
    if(_S403 != 0U)
    {

#line 49
        _S406 = t_5.x;

#line 49
    }
    else
    {

#line 49
        _S406 = 1.0f - t_5.x;

#line 49
    }

#line 49
    float _S407;

#line 49
    if(_S404 != 0U)
    {

#line 49
        _S407 = t_5.y;

#line 49
    }
    else
    {

#line 49
        _S407 = 1.0f - t_5.y;

#line 49
    }

#line 49
    float _S408 = _S406 * _S407;

#line 49
    if(_S405 != 0U)
    {

#line 49
        _S406 = t_5.z;

#line 49
    }
    else
    {

#line 49
        _S406 = 1.0f - t_5.z;

#line 49
    }

#line 49
    *w_9 = _S408 * _S406;
    *slot_1 = (level_1 * 32768U + nrcHash_0(c_11, level_1)) * 2U;
    return;
}


float nrcSoftplus_0(float x_10)
{

#line 55
    float _S409;

#line 55
    if(x_10 > 20.0f)
    {

#line 55
        _S409 = x_10;

#line 55
    }
    else
    {

#line 55
        _S409 = log(1.0f + exp(x_10));

#line 55
    }

#line 55
    return _S409;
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
NrcAct_0 nrcForward_0(float3 p_16, float3 n_16, KernelContext_0 thread* kernelContext_51)
{

#line 57
    uint k_6;

#line 57
    float f0_1;

    thread NrcAct_0 a_7;

#line 59
    float3 _S410 = nrcUnit_0(p_16, kernelContext_51);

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
            nrcCorner_0(_S410, l_3, k_6, &slot_2, &w_10);
            float f0_2 = f0_1 + w_10 * *(kernelContext_51->restir_0+slot_2);
            float f1_1 = f1_0 + w_10 * *(kernelContext_51->restir_0+(slot_2 + 1U));

#line 64
            k_6 = k_6 + 1U;

#line 64
            f0_1 = f0_2;

#line 64
            f1_0 = f1_1;

#line 64
        }

#line 72
        uint _S411 = 2U * l_3;

#line 72
        (&a_7)->x_11[_S411] = f0_1;
        (&a_7)->x_11[_S411 + 1U] = f1_0;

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
        (&a_7)->x_11[16U + k_6] = n_16[k_6];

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
        float device* _S412 = kernelContext_51->restir_0+(524896U + j_5);

#line 79
        k_6 = 0U;

#line 79
        f0_1 = *_S412;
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
            float s_11 = f0_1 + *(kernelContext_51->restir_0+(524288U + j_5 * 19U + k_6)) * (&a_7)->x_11[k_6];

#line 80
            k_6 = k_6 + 1U;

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
        float device* _S413 = kernelContext_51->restir_0+(525952U + j_5);

#line 86
        k_6 = 0U;

#line 86
        f0_1 = *_S413;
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
            float s_12 = f0_1 + *(kernelContext_51->restir_0+(524928U + j_5 * 32U + k_6)) * (&a_7)->a1_1[k_6];

#line 87
            k_6 = k_6 + 1U;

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
        float device* _S414 = kernelContext_51->restir_0+(526080U + o_9);

#line 93
        k_6 = 0U;

#line 93
        f0_1 = *_S414;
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
            float s_13 = f0_1 + *(kernelContext_51->restir_0+(525984U + o_9 * 32U + k_6)) * (&a_7)->a2_1[k_6];

#line 94
            k_6 = k_6 + 1U;

#line 94
            f0_1 = s_13;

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

float3 nrcQuery_0(float3 p_17, float3 n_17, KernelContext_0 thread* kernelContext_52)
{

#line 102
    NrcAct_0 _S415 = nrcForward_0(p_17, n_17, kernelContext_52);

#line 102
    return _S415.y_5;
}


#line 287 "shaders/include/pt_core.slang"
float3 sampleVndfAniso_0(float3 wo_0, float ax_2, float ay_2, float u1_3, float u2_3)
{
    float3 vh_1 = normalize(float3(ax_2 * wo_0.x, ay_2 * wo_0.y, wo_0.z));
    float _S416 = vh_1.x;

#line 290
    float _S417 = vh_1.y;

#line 290
    float lensq_0 = _S416 * _S416 + _S417 * _S417;

#line 290
    float3 t1_1;
    if(lensq_0 > 0.0f)
    {

#line 291
        t1_1 = float3(- _S417, _S416, 0.0f) * float3(rsqrt(lensq_0)) ;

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

    float s_14 = 0.5f * (1.0f + vh_1.z);
    float _S418 = 1.0f - a_8 * a_8;

#line 298
    float b_2 = (1.0f - s_14) * sqrt(_S418) + s_14 * (r_8 * sin(phi_3));
    float3 nh_0 = float3(a_8)  * t1_1 + float3(b_2)  * cross(vh_1, t1_1) + float3(sqrt(max(0.0f, _S418 - b_2 * b_2)))  * vh_1;
    return normalize(float3(ax_2 * nh_0.x, ay_2 * nh_0.y, max(0.0f, nh_0.z)));
}

float3 sampleVndf_0(float3 wo_1, float alpha_7, float u1_4, float u2_4)
{
    return sampleVndfAniso_0(wo_1, alpha_7, alpha_7, u1_4, u2_4);
}


#line 1020
struct ShadowRay_0
{
    bool valid_1;
    float3 org_4;
    float tmax_1;
    float3 dir_4;
    float3 contrib_0;
};


#line 1891
bool shadePathCore_0(PathState_0 thread* st_2, const Hit_0 thread* hq_0, uint depth_4, uint pixel_10, uint sampleIdx_1, ShadowRay_0 thread* shadowOut_0, KernelContext_0 thread* kernelContext_53)
{

#line 1891
    bool _S419;

#line 1891
    uint k_7;

#line 1891
    float chosenW_0;

    shadowOut_0->valid_1 = false;
    float3 _S420 = float3(0.0f) ;

#line 1894
    shadowOut_0->org_4 = _S420;
    shadowOut_0->tmax_1 = 0.0f;
    shadowOut_0->dir_4 = _S420;
    shadowOut_0->contrib_0 = _S420;

#line 1897
    float _S421 = pf_0(20U, kernelContext_53);

#line 1897
    float _S422 = pf_0(21U, kernelContext_53);

#line 1897
    float _S423 = pf_0(22U, kernelContext_53);
    float3 _S424 = float3(_S421, _S422, _S423);

#line 1898
    bool alive_0;
    if(lightingCompiled_0)
    {

#line 1899
        alive_0 = kernelContext_53->params_0[int(28)] != 0U;

#line 1899
    }
    else
    {

#line 1899
        alive_0 = false;

#line 1899
    }
    uint _S425 = kernelContext_53->params_0[int(5)];
    uint emitterCount_1 = kernelContext_53->params_0[int(23)];
    bool hasEnv_0 = kernelContext_53->params_0[int(24)] > 0U;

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
    (&rng_6)->state_0 = st_2->rng_0;

#line 1906
    uint cls_5 = st_2->cls_0;

#line 1906
    float3 dir_5 = st_2->dir_0;

#line 1906
    float3 org_5 = st_2->org_0;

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
                _S419 = depth_4 == 0U;

#line 1917
            }
            else
            {

#line 1917
                _S419 = false;

#line 1917
            }

#line 1917
            if(_S419)
            {

#line 1917
                _S419 = kernelContext_53->params_0[int(36)] != 0U;

#line 1917
            }
            else
            {

#line 1917
                _S419 = false;

#line 1917
            }

#line 1917
            if(_S419)
            {

#line 1917
                restirClear_0(pixel_10, kernelContext_53);

#line 1917
            }


            bool _S426 = depth_4 == 0U;

#line 1920
            if(_S426)
            {

#line 1920
                _S419 = kernelContext_53->params_0[int(42)] != 0U;

#line 1920
            }
            else
            {

#line 1920
                _S419 = false;

#line 1920
            }

#line 1920
            if(_S419)
            {

#line 1920
                alive_0 = false;


                break;
            }

            float3 _S427 = thr_1 * _S424;

#line 1926
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S427, kernelContext_53);
            if(alive_0)
            {

#line 1927
                addLightGroup_0(pixel_10, kernelContext_53->params_0[int(110)] & 7U, _S427, kernelContext_53);

#line 1927
            }

            if(hasEnv_0)
            {

                if(st_2->misPrev_0)
                {
                    if(st_2->restir_1)
                    {

#line 1934
                        _S419 = depth_4 == 1U;

#line 1934
                    }
                    else
                    {

#line 1934
                        _S419 = false;

#line 1934
                    }
                    if(_S419)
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
                    float _S428 = envPdf_0(dir_5, kernelContext_53);

                    float pl_1 = envPickP_0 * _S428;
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
                if(_S426)
                {

#line 1941
                    float3 _S429 = envRadianceBilinear_0(dir_5, kernelContext_53);

#line 1941
                    envCol_0 = _S429;

#line 1941
                }
                else
                {

#line 1941
                    float3 _S430 = envRadiance_0(dir_5, kernelContext_53);

#line 1941
                    envCol_0 = _S430;

#line 1941
                }
                float3 envContrib_0 = thr_1 * envCol_0 * float3(wB_0) ;

#line 1942
                Parts_add_0(&st_2->parts_0, depth_4, cls_5, envContrib_0, kernelContext_53);

                if(alive_0)
                {

#line 1944
                    addLightGroup_0(pixel_10, kernelContext_53->params_0[int(110)] & 7U, envContrib_0, kernelContext_53);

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
        uint _S431 = hq_0->inst_0;


        uint inst_5 = hq_0->inst_0 * 16U;
        uint _S432 = inst_5 + 3U;

#line 1951
        uint instFlags_0 = kernelContext_53->instances_0[_S432] >> 24U;
        bool _S433 = depth_4 == 0U;

#line 1952
        if(_S433)
        {

#line 1952
            _S419 = (instFlags_0 & 32U) != 0U;

#line 1952
        }
        else
        {

#line 1952
            _S419 = false;

#line 1952
        }

#line 1952
        if(_S419)
        {

#line 1952
            alive_0 = false;



            break;
        }

#line 1956
        uint _S434 = hq_0->prim_0;

        uint tri_3 = kernelContext_53->instances_0[inst_5 + 1U] + 3U * hq_0->prim_0;
        uint vo_3 = kernelContext_53->instances_0[inst_5];
        uint i0_2 = kernelContext_53->indices_0[tri_3] + vo_3;
        uint i1_1 = kernelContext_53->indices_0[tri_3 + 1U] + vo_3;
        uint i2_1 = kernelContext_53->indices_0[tri_3 + 2U] + vo_3;

#line 1962
        InstXform_0 _S435 = loadInstXform_0(inst_5 + 4U, kernelContext_53);

#line 1962
        float3 _S436 = vertexPos_0(i0_2, kernelContext_53);

#line 1962
        thread InstXform_0 _S437 = _S435;

#line 1962
        float3 _S438 = xformPoint_0(&_S437, _S436);

#line 1962
        float3 _S439 = vertexPos_0(i1_1, kernelContext_53);

#line 1962
        thread InstXform_0 _S440 = _S435;

#line 1962
        float3 _S441 = xformPoint_0(&_S440, _S439);

#line 1962
        float3 _S442 = vertexPos_0(i2_1, kernelContext_53);

#line 1962
        thread InstXform_0 _S443 = _S435;

#line 1962
        float3 _S444 = xformPoint_0(&_S443, _S442);

#line 1968
        float3 e1_1 = _S441 - _S438;
        float3 e2_1 = _S444 - _S438;
        float3 _S445 = cross(e1_1, e2_1);

#line 1970
        float3 nOut_0 = normalize(_S445);
        float3 wo_2 = - dir_5;
        float _S446 = dot(nOut_0, wo_2);

#line 1972
        bool outside_1 = _S446 > 0.0f;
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
        float _S447 = hq_0->t_0;

        st_2->pathLen_0 = st_2->pathLen_0 + hq_0->t_0;
        float3 hit_1 = org_5 + dir_5 * float3(_S447) ;

#line 1976
        float b1_2;

#line 1976
        float b2_2;

#line 1982
        if(hq_0->hasBary_0)
        {

            float _S448 = hq_0->bary_0.y;

#line 1985
            b1_2 = hq_0->bary_0.x;

#line 1985
            b2_2 = _S448;

#line 1982
        }
        else
        {

#line 1989
            float3 e3_0 = hit_1 - _S438;
            float d11_0 = dot(e1_1, e1_1);
            float d12_0 = dot(e1_1, e2_1);
            float d22_0 = dot(e2_1, e2_1);
            float _S449 = max(d11_0 * d22_0 - d12_0 * d12_0, 9.99999968265522539e-21f);
            float _S450 = dot(e3_0, e1_1);

#line 1994
            float _S451 = dot(e3_0, e2_1);
            float _S452 = (d11_0 * _S451 - d12_0 * _S450) / _S449;

#line 1995
            b1_2 = (d22_0 * _S450 - d12_0 * _S451) / _S449;

#line 1995
            b2_2 = _S452;

#line 1982
        }

#line 1997
        float b0_1 = 1.0f - b1_2 - b2_2;

#line 1997
        bool _S453;

        if(alphaCompiled_0)
        {

#line 1999
            _S453 = kernelContext_53->params_0[int(81)] != 0U;

#line 1999
        }
        else
        {

#line 1999
            _S453 = false;

#line 1999
        }

#line 1999
        bool _S454;

#line 1999
        uint texCoat_0;

#line 1999
        float3 ns_2;

#line 1999
        float3 p_18;

#line 1999
        float3 n_18;

#line 1999
        float3 albedo_3;

#line 1999
        if(_S453)
        {

#line 1999
            float _S455 = opacityAt_0(_S431, _S434, float2(b1_2, b2_2), kernelContext_53);


            if(_S455 < 1.0f)
            {

#line 2002
                float _S456 = Rng_next_0(&rng_6);

#line 2002
                _S454 = _S456 >= _S455;

#line 2002
            }
            else
            {

#line 2002
                _S454 = false;

#line 2002
            }

#line 2002
            if(_S454)
            {
                uint miPass_0 = kernelContext_53->instances_0[inst_5 + 2U] * 48U;
                float volDens_0 = kernelContext_53->materials_0[miPass_0 + 31U];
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
                    float3 volAbs_0 = float3(kernelContext_53->materials_0[miPass_0 + 28U], kernelContext_53->materials_0[miPass_0 + 29U], kernelContext_53->materials_0[miPass_0 + 30U]);
                    float3 _S457 = float3(1.0f) ;

#line 2009
                    float3 sigmaA_0 = ((_S457 - volAbs_0) * float3(0.34000000357627869f)  + float3(0.05000000074505806f) ) * float3(volDens_0) ;
                    float3 _S458 = hit_1 + dir_5 * float3(9.9999997473787516e-05f) ;

#line 2010
                    k_7 = 0U;

#line 2010
                    ns_2 = _S458;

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
                        (&wRay_0)->Direction_0 = dir_5;
                        (&wRay_0)->TMin_0 = 0.0f;
                        (&wRay_0)->TMax_0 = 1.00000001504746622e+30f;
                        thread raytracing::intersection_query<raytracing::triangle_data, raytracing::instancing> wq_0;
                        (&wq_0)->reset({ (wRay_0.Origin_0), (wRay_0.Direction_0), (wRay_0.TMin_0), (wRay_0.TMax_0) }, (kernelContext_53->scene_0), (255U), _slang_ray_flags_to_intersection_params((1U)));
                        for(;;)
                        {

#line 2022
                            bool _S459 = ((&wq_0)->next());

#line 2022
                            if(_S459)
                            {
                            }
                            else
                            {

#line 2022
                                break;
                            }

#line 2022
                        }
                        uint _S460 = (_slang_committed_intersection_type_to_uint((&wq_0)->get_committed_intersection_type()));

#line 2023
                        if(_S460 != 1U)
                        {

#line 2023
                            alive_0 = false;
                            break;
                        }

#line 2025
                        float stepT_0 = ((&wq_0)->get_committed_distance());
                        float wDist_0 = envPickP_0 + stepT_0;
                        uint _S461 = ((&wq_0)->get_committed_instance_id());

#line 2027
                        uint _S462 = ((&wq_0)->get_committed_primitive_id());

#line 2027
                        float2 _S463 = ((&wq_0)->get_committed_triangle_barycentric_coord());

#line 2027
                        float _S464 = opacityAt_0(_S461, _S462, _S463, kernelContext_53);
                        if(_S464 < 0.004999999888241291f)
                        {
                            float3 wOrg_0 = ns_2 + dir_5 * float3((stepT_0 + 9.9999997473787516e-05f)) ;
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
                        p_18 = exp(- sigmaA_0 * float3(envPickP_0) );

#line 2036
                    }
                    else
                    {

#line 2036
                        p_18 = _S420;

#line 2036
                    }
                    if(hasEnv_0)
                    {

#line 2037
                        float3 _S465 = envRadiance_0(float3(0.0f, 1.0f, 0.0f), kernelContext_53);

#line 2037
                        n_18 = _S465;

#line 2037
                    }
                    else
                    {

#line 2037
                        n_18 = _S424;

#line 2037
                    }

#line 2037
                    texCoat_0 = 0U;


                    for(;;)
                    {

#line 2040
                        if(texCoat_0 < _S425)
                        {
                        }
                        else
                        {

#line 2040
                            albedo_3 = _S420;

#line 2040
                            break;
                        }
                        uint so_1 = texCoat_0 * 20U;
                        if(kernelContext_53->lights_0[so_1] == 1U)
                        {
                            float3 sWi_0 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[so_1 + 5U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 6U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 7U])))));
                            float _S466 = sWi_0.y;

#line 2046
                            if(_S466 > 0.0f)
                            {

#line 2046
                                bool _S467 = occluded_0(hit_1 + envCol_0 * float3(0.0020000000949949026f) , sWi_0, 1.00000001504746622e+30f, kernelContext_53);

#line 2046
                                _S419 = !_S467;

#line 2046
                            }
                            else
                            {

#line 2046
                                _S419 = false;

#line 2046
                            }

#line 2046
                            if(_S419)
                            {

#line 2046
                                albedo_3 = clamp(float3((as_type<float>((kernelContext_53->lights_0[so_1 + 1U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 2U]))), (as_type<float>((kernelContext_53->lights_0[so_1 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[so_1 + 4U]))))  * float3((0.012000000104308128f * _S466)) , _S420, float3(0.2800000011920929f) );

#line 2046
                            }
                            else
                            {

#line 2046
                                albedo_3 = _S420;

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
                    Parts_add_0(&st_2->parts_0, depth_4, cls_5, thr_1 * (_S457 - p_18) * (volAbs_0 * (float3(0.045000001788139343f)  * n_18 + albedo_3)), kernelContext_53);

#line 2056
                    if(!alive_0)
                    {

#line 2056
                        alive_0 = false;


                        break;
                    }

#line 2059
                    thr_1 = thr_1 * p_18;

#line 2006
                }

#line 2006
                org_5 = hit_1 + dir_5 * float3(9.9999997473787516e-05f) ;

#line 2006
                alive_0 = true;

#line 2064
                break;
            }

#line 1999
        }

#line 2067
        float3 _S468 = offsetRayT_0(hit_1, envCol_0, _S447);
        bool _S469 = depth_4 == 1U;

#line 2068
        if(_S469)
        {

#line 2068
            _S454 = st_2->gi_0;

#line 2068
        }
        else
        {

#line 2068
            _S454 = false;

#line 2068
        }

#line 2068
        if(_S454)
        {

            uint _S470 = restirBase_0(pixel_10, kernelContext_53->params_0[int(6)] & 1U);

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
                *(kernelContext_53->restir_0+(_S470 + 16U + k_7)) = hit_1[k_7];
                *(kernelContext_53->restir_0+(_S470 + 19U + k_7)) = envCol_0[k_7];

#line 2072
                k_7 = k_7 + 1U;

#line 2072
            }

#line 2077
            *(kernelContext_53->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((1U)));

#line 2068
        }

#line 2068
        float3 _S471 = vertexNormal_0(i0_2, kernelContext_53);

#line 2068
        float3 _S472 = vertexNormal_0(i1_1, kernelContext_53);

#line 2068
        float3 _S473 = vertexNormal_0(i2_1, kernelContext_53);

#line 2068
        float3 _S474 = float3(b0_1) ;

#line 2085
        float3 nsObj_1 = _S474 * _S471 + float3(b1_2)  * _S472 + float3(b2_2)  * _S473;

        if((dot(nsObj_1, nsObj_1)) > 9.999999960041972e-13f)
        {

#line 2087
            thread InstXform_0 _S475 = _S435;

#line 2087
            NormalXform_0 _S476 = makeNormalXform_0(&_S475);

#line 2087
            thread NormalXform_0 _S477 = _S476;

#line 2087
            float3 _S478 = xformNormal_0(&_S477, _S471);

#line 2087
            thread NormalXform_0 _S479 = _S476;

#line 2087
            float3 _S480 = xformNormal_0(&_S479, _S472);

#line 2087
            thread NormalXform_0 _S481 = _S476;

#line 2087
            float3 _S482 = xformNormal_0(&_S481, _S473);

#line 2093
            float3 ns_3 = normalize(_S474 * _S478 + float3(b1_2)  * _S480 + float3(b2_2)  * _S482);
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
            p_18 = offsetRayT_0(shadingPointOffset_0(hit_1, _S438, _S441, _S444, _S478, _S480, _S482, b1_2, b2_2, envCol_0), envCol_0, _S447);

#line 2087
        }
        else
        {

#line 2087
            ns_2 = nOut_0;

#line 2087
            p_18 = _S468;

#line 2087
        }

#line 2099
        if(outside_1)
        {

#line 2099
            n_18 = ns_2;

#line 2099
        }
        else
        {

#line 2099
            n_18 = - ns_2;

#line 2099
        }


        uint _S483 = inst_5 + 2U;

#line 2102
        uint mi_2 = kernelContext_53->instances_0[_S483] * 48U;
        uint matFlags_0 = (as_type<uint>((kernelContext_53->materials_0[mi_2 + 35U])));
        float3 albedo_4 = float3(kernelContext_53->materials_0[mi_2], kernelContext_53->materials_0[mi_2 + 1U], kernelContext_53->materials_0[mi_2 + 2U]);
        if((matFlags_0 & 1U) != 0U)
        {
            uint _S484 = 8U * i0_2;
            uint _S485 = 8U * i1_1;
            uint _S486 = 8U * i2_1;

#line 2109
            albedo_3 = albedo_4 * (_S474 * float3(kernelContext_53->uvs_0[_S484 + 4U], kernelContext_53->uvs_0[_S484 + 5U], kernelContext_53->uvs_0[_S484 + 6U]) + float3(b1_2)  * float3(kernelContext_53->uvs_0[_S485 + 4U], kernelContext_53->uvs_0[_S485 + 5U], kernelContext_53->uvs_0[_S485 + 6U]) + float3(b2_2)  * float3(kernelContext_53->uvs_0[_S486 + 4U], kernelContext_53->uvs_0[_S486 + 5U], kernelContext_53->uvs_0[_S486 + 6U]));

#line 2105
        }
        else
        {

#line 2105
            albedo_3 = albedo_4;

#line 2105
        }

#line 2113
        uint texBase_0 = uint(kernelContext_53->materials_0[mi_2 + 10U]);
        uint texMR_0 = uint(kernelContext_53->materials_0[mi_2 + 11U]);
        uint texEm_0 = uint(kernelContext_53->materials_0[mi_2 + 12U]);
        uint texNm_1 = uint(kernelContext_53->materials_0[mi_2 + 13U]);

#line 2116
        float aniso_0;
        if(layeredBsdfCompiled_0)
        {

#line 2117
            aniso_0 = clamp(kernelContext_53->materials_0[mi_2 + 32U], 0.0f, 1.0f);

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
            anisoRot_0 = kernelContext_53->materials_0[mi_2 + 33U];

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
            k_7 = uint(kernelContext_53->materials_0[mi_2 + 34U]);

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
            texCoat_0 = uint(kernelContext_53->materials_0[mi_2 + 36U]);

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
            texCoatRough_0 = uint(kernelContext_53->materials_0[mi_2 + 37U]);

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
            texSheenCol_0 = uint(kernelContext_53->materials_0[mi_2 + 38U]);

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
            texSheenRough_0 = uint(kernelContext_53->materials_0[mi_2 + 39U]);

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
            texTrans_0 = uint(kernelContext_53->materials_0[mi_2 + 40U]);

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
            texSss_0 = uint(kernelContext_53->materials_0[mi_2 + 41U]);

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
            texIrid_0 = uint(kernelContext_53->materials_0[mi_2 + 46U]);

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
            texIridThick_0 = uint(kernelContext_53->materials_0[mi_2 + 47U]);

#line 2127
        }
        else
        {

#line 2127
            texIridThick_0 = 0U;

#line 2127
        }
        float2 _S487 = float2(1.0f) ;
        float3 _S488 = float3(1.0f) ;
        float3 _S489 = float3(1.0f, 0.5f, 1.0f);

#line 2130
        bool _S490;

#line 2141
        if((texBase_0 + texMR_0 + texEm_0 + texNm_1 + k_7 + texCoat_0 + texCoatRough_0 + texSheenCol_0 + texSheenRough_0 + texTrans_0 + texSss_0 + texIrid_0 + texIridThick_0) > 0U)
        {

#line 2141
            _S490 = true;

#line 2141
        }
        else
        {

#line 2141
            _S490 = aniso_0 > 9.9999997473787516e-05f;

#line 2141
        }

#line 2141
        bool _S491;

#line 2141
        bool _S492;

#line 2141
        bool _S493;

#line 2141
        bool _S494;

#line 2141
        bool _S495;

#line 2141
        bool _S496;

#line 2141
        bool _S497;

#line 2141
        bool _S498;

#line 2141
        bool _S499;

#line 2141
        bool useRwSss_0;

#line 2141
        bool _S500;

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
        float3 n_19;

#line 2141
        float3 uvTg_0;

#line 2141
        float2 texRM_0;

#line 2141
        if(_S490)
        {
            uint _S501 = 8U * i0_2;

#line 2143
            float2 uv0_2 = float2(kernelContext_53->uvs_0[_S501], kernelContext_53->uvs_0[_S501 + 1U]);
            uint _S502 = 8U * i1_1;
            uint _S503 = 8U * i2_1;
            float2 _S504 = float2(kernelContext_53->uvs_0[_S502], kernelContext_53->uvs_0[_S502 + 1U]) - uv0_2;

#line 2146
            float2 _S505 = float2(kernelContext_53->uvs_0[_S503], kernelContext_53->uvs_0[_S503 + 1U]) - uv0_2;

#line 2146
            float2 uv_2 = uv0_2 + float2(b1_2)  * _S504 + float2(b2_2)  * _S505;


            float _S506 = _S504.x;

#line 2149
            float _S507 = _S505.y;

#line 2149
            float _S508 = _S506 * _S507;

#line 2149
            float _S509 = _S504.y;

#line 2149
            float _S510 = _S505.x;

#line 2149
            float uvPerWorld_0 = sqrt(abs(_S508 - _S509 * _S510) / max(length(_S445), 9.99999968265522539e-21f));
            float _S511 = st_2->pathLen_0;

#line 2150
            float _S512 = pf_0(27U, kernelContext_53);

#line 2150
            float footprint_1 = _S511 * _S512 / max(abs(dot(nOut_0, dir_5)), 0.10000000149011612f) * uvPerWorld_0;
            if(texBase_0 > 0U)
            {

                if((matFlags_0 & 2U) != 0U)
                {
                    float2 u10_0 = float2(kernelContext_53->uvs_0[_S501 + 2U], kernelContext_53->uvs_0[_S501 + 3U]);

#line 2156
                    texRM_0 = u10_0 + float2(b1_2)  * (float2(kernelContext_53->uvs_0[_S502 + 2U], kernelContext_53->uvs_0[_S502 + 3U]) - u10_0) + float2(b2_2)  * (float2(kernelContext_53->uvs_0[_S503 + 2U], kernelContext_53->uvs_0[_S503 + 3U]) - u10_0);

#line 2154
                }
                else
                {

#line 2154
                    texRM_0 = uv_2;

#line 2154
                }

#line 2154
                float3 _S513 = sampleTexture_0(texBase_0 - 1U, texRM_0, footprint_1, kernelContext_53);

#line 2154
                albedo_5 = albedo_3 * _S513;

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
                float3 _S514 = sampleTexture_0(texMR_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2163
                texRM_0 = _S514.yz;

#line 2163
            }
            else
            {

#line 2163
                texRM_0 = _S487;

#line 2163
            }

            if(texEm_0 > 0U)
            {

#line 2165
                float3 _S515 = sampleTexture_0(texEm_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2165
                texEmission_0 = _S515;

#line 2165
            }
            else
            {

#line 2165
                texEmission_0 = _S488;

#line 2165
            }

            if(layeredBsdfCompiled_0)
            {

#line 2167
                _S491 = k_7 > 0U;

#line 2167
            }
            else
            {

#line 2167
                _S491 = false;

#line 2167
            }

#line 2167
            if(_S491)
            {

#line 2167
                float3 _S516 = sampleTexture_0(k_7 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2167
                anisoTexVal_0 = _S516;

#line 2167
            }
            else
            {

#line 2167
                anisoTexVal_0 = _S489;

#line 2167
            }

            if(layeredBsdfCompiled_0)
            {

#line 2169
                _S492 = texCoat_0 > 0U;

#line 2169
            }
            else
            {

#line 2169
                _S492 = false;

#line 2169
            }

#line 2169
            if(_S492)
            {

#line 2169
                float3 _S517 = sampleTexture_0(texCoat_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2169
                texCoatMul_0 = _S517.x;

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
                _S493 = texCoatRough_0 > 0U;

#line 2171
            }
            else
            {

#line 2171
                _S493 = false;

#line 2171
            }

#line 2171
            if(_S493)
            {

#line 2171
                float3 _S518 = sampleTexture_0(texCoatRough_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2171
                texCoatRoughMul_0 = _S518.y;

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
                _S494 = texSheenCol_0 > 0U;

#line 2173
            }
            else
            {

#line 2173
                _S494 = false;

#line 2173
            }

#line 2173
            if(_S494)
            {

#line 2173
                float3 _S519 = sampleTexture_0(texSheenCol_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2173
                texSheenColMul_0 = _S519;

#line 2173
            }
            else
            {

#line 2173
                texSheenColMul_0 = _S488;

#line 2173
            }

            if(layeredBsdfCompiled_0)
            {

#line 2175
                _S495 = texSheenRough_0 > 0U;

#line 2175
            }
            else
            {

#line 2175
                _S495 = false;

#line 2175
            }

#line 2175
            if(_S495)
            {

#line 2175
                float3 _S520 = sampleTexture_0(texSheenRough_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2175
                texSheenRoughMul_0 = _S520.x;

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
                _S496 = texTrans_0 > 0U;

#line 2177
            }
            else
            {

#line 2177
                _S496 = false;

#line 2177
            }

#line 2177
            if(_S496)
            {

#line 2177
                float3 _S521 = sampleTexture_0(texTrans_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2177
                texTransMul_0 = _S521.x;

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
                _S497 = texSss_0 > 0U;

#line 2179
            }
            else
            {

#line 2179
                _S497 = false;

#line 2179
            }

#line 2179
            if(_S497)
            {

#line 2179
                float3 _S522 = sampleTexture_0(texSss_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2179
                texSssMul_0 = _S522.x;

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
                _S498 = texIrid_0 > 0U;

#line 2181
            }
            else
            {

#line 2181
                _S498 = false;

#line 2181
            }

#line 2181
            if(_S498)
            {

#line 2181
                float3 _S523 = sampleTexture_0(texIrid_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2181
                texIridMul_0 = _S523.x;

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
                _S499 = texIridThick_0 > 0U;

#line 2183
            }
            else
            {

#line 2183
                _S499 = false;

#line 2183
            }

#line 2183
            if(_S499)
            {

#line 2183
                float3 _S524 = sampleTexture_0(texIridThick_0 - 1U, uv_2, footprint_1, kernelContext_53);

#line 2183
                texIridThickVal_0 = _S524.y;

#line 2183
            }
            else
            {

#line 2183
                texIridThickVal_0 = 1.0f;

#line 2183
            }

            bool _S525 = texNm_1 > 0U;

#line 2185
            if(_S525)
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

                float det_1 = _S508 - _S510 * _S509;

#line 2188
                float3 _S526 = float3(det_1) ;
                float3 dPdu_1 = (e1_1 * float3(_S507)  - e2_1 * float3(_S509) ) / _S526;
                float3 dPdv_1 = (e2_1 * float3(_S506)  - e1_1 * float3(_S510) ) / _S526;
                float3 tg_2 = dPdu_1 - ns_2 * float3(dot(ns_2, dPdu_1)) ;
                if((abs(det_1)) > 9.99999968265522539e-21f)
                {

#line 2192
                    _S500 = (dot(tg_2, tg_2)) > 9.99999968265522539e-21f;

#line 2192
                }
                else
                {

#line 2192
                    _S500 = false;

#line 2192
                }

#line 2192
                if(_S500)
                {
                    float3 tg_3 = normalize(tg_2);


                    if(_S525)
                    {
                        float3 bt_2 = cross(ns_2, tg_3);
                        if((dot(bt_2, dPdv_1)) > 0.0f)
                        {

#line 2200
                            n_19 = - bt_2;

#line 2200
                        }
                        else
                        {

#line 2200
                            n_19 = bt_2;

#line 2200
                        }

#line 2200
                        float3 _S527 = sampleTexture_0(texNm_1 - 1U, uv_2, footprint_1, kernelContext_53);

                        float3 nt_1 = _S527 * float3(2.0f)  - float3(1.0f) ;
                        uint _S528 = mi_2 + 14U;

#line 2203
                        float3 ns_4 = normalize(float3((nt_1.x * kernelContext_53->materials_0[_S528]))  * tg_3 + float3((nt_1.y * kernelContext_53->materials_0[_S528]))  * n_19 + float3(nt_1.z)  * ns_2);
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
                        n_19 = uvTg_0;

#line 2197
                    }
                    else
                    {

#line 2197
                        n_19 = n_18;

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
                    n_19 = n_18;

#line 2192
                    hasUvTg_0 = false;

#line 2192
                    uvTg_0 = _S420;

#line 2192
                }

#line 2185
            }
            else
            {

#line 2185
                n_19 = n_18;

#line 2185
                hasUvTg_0 = false;

#line 2185
                uvTg_0 = _S420;

#line 2185
            }

#line 2141
        }
        else
        {

#line 2141
            n_19 = n_18;

#line 2141
            texEmission_0 = _S488;

#line 2141
            texRM_0 = _S487;

#line 2141
            texTransMul_0 = 1.0f;

#line 2141
            texSssMul_0 = 1.0f;

#line 2141
            hasUvTg_0 = false;

#line 2141
            uvTg_0 = _S420;

#line 2141
            anisoTexVal_0 = _S489;

#line 2141
            texCoatMul_0 = 1.0f;

#line 2141
            texCoatRoughMul_0 = 1.0f;

#line 2141
            texSheenColMul_0 = _S488;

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
        float woN_0 = dot(n_19, wo_2);

#line 2211
        float3 n_20;
        if(woN_0 < 0.05000000074505806f)
        {

#line 2212
            n_20 = normalize(n_19 + wo_2 * float3((0.05000000074505806f - woN_0)) );

#line 2212
        }
        else
        {

#line 2212
            n_20 = n_19;

#line 2212
        }


        float3 _S529 = float3(kernelContext_53->materials_0[mi_2 + 3U], kernelContext_53->materials_0[mi_2 + 4U], kernelContext_53->materials_0[mi_2 + 5U]) * texEmission_0;

        if((st_2->prevInst_0) != 0U)
        {

#line 2217
            uint _S530 = emitMask_0(_S431, kernelContext_53);

#line 2217
            uint _S531 = recvMask_0(st_2->prevInst_0 - 1U, kernelContext_53);

#line 2217
            _S491 = (_S530 & _S531) == 0U;

#line 2217
        }
        else
        {

#line 2217
            _S491 = false;

#line 2217
        }

#line 2217
        float3 le_1;

#line 2217
        if(_S491)
        {

#line 2217
            le_1 = _S420;

#line 2217
        }
        else
        {

#line 2217
            le_1 = _S529;

#line 2217
        }

#line 2217
        float3 _S532 = float3(0.0f) ;

#line 2217
        float dispersion_1;

#line 2217
        uint objMat_4;

        if(any(le_1 > _S532))
        {

            uint eb_0 = kernelContext_53->instances_0[_S432] & 16777215U;

            bool _S533 = eb_0 != 0U;

#line 2224
            if(_S533)
            {
                uint triIdx_1 = eb_0 - 1U + _S434;
                uint e_2 = triIdx_1 * 16U;

                float _S534 = max(abs(_S446), 9.9999997473787516e-05f);
                float spHit_0 = areaSpreadFactor_0(_S534, kernelContext_53->emitters_0[e_2 + 15U]);
                if(st_2->misPrev_0)
                {
                    if(!alive_0)
                    {

#line 2233
                        if(st_2->restir_1)
                        {

#line 2233
                            _S492 = _S469;

#line 2233
                        }
                        else
                        {

#line 2233
                            _S492 = false;

#line 2233
                        }

#line 2233
                        _S492 = !_S492;

#line 2233
                    }
                    else
                    {

#line 2233
                        _S492 = false;

#line 2233
                    }

#line 2233
                    if(_S492)
                    {

#line 2233
                        _S493 = kernelContext_53->params_0[int(111)] > 0U;

#line 2233
                    }
                    else
                    {

#line 2233
                        _S493 = false;

#line 2233
                    }

#line 2233
                    if(_S493)
                    {
                        if(_S534 > 9.9999997473787516e-06f)
                        {

#line 2235
                            _S494 = spHit_0 > 0.0f;

#line 2235
                        }
                        else
                        {

#line 2235
                            _S494 = false;

#line 2235
                        }

#line 2235
                        if(_S494)
                        {

#line 2235
                            float _S535 = lightTreePdf_0(triIdx_1, org_5, unpackOct16_0(st_2->prevN_0), st_2->prevTransmissive_0, kernelContext_53);


                            float pl_2 = st_2->prevPTree_0 * _S535 * _S447 * _S447 / (max(kernelContext_53->emitters_0[e_2 + 12U], 1.00000000317107685e-30f) * _S534);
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
                            _S494 = _S469;

#line 2245
                        }
                        else
                        {

#line 2245
                            _S494 = false;

#line 2245
                        }

#line 2245
                        if(_S494)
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
                        float pl_3 = wB_0 * kernelContext_53->emitters_0[e_2 + 13U] * _S447 * _S447 / (kernelContext_53->emitters_0[e_2 + 12U] * _S534);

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
                float _S536 = wB_0;

#line 2221
                wB_0 = spHit_0;

#line 2221
                dispersion_1 = _S536;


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
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, emitContrib_0, kernelContext_53);

            if(alive_0)
            {
                if(_S533)
                {

#line 2255
                    objMat_4 = emitterLightGroup_0(kernelContext_53->emitters_0[(eb_0 - 1U + _S434) * 16U + 15U]);

#line 2255
                }
                else
                {

#line 2255
                    objMat_4 = 0U;

#line 2255
                }

#line 2255
                addLightGroup_0(pixel_10, objMat_4, emitContrib_0, kernelContext_53);

#line 2253
            }

#line 2258
            if(_S469)
            {

#line 2258
                _S492 = st_2->gi_0;

#line 2258
            }
            else
            {

#line 2258
                _S492 = false;

#line 2258
            }

#line 2258
            if(_S492)
            {


                uint _S537 = restirScratch_0(pixel_10) + 18U;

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
                    float device* _S538 = kernelContext_53->restir_0+(_S537 + objMat_4);

#line 2264
                    *_S538 = *_S538 + emitContrib_0[objMat_4];

#line 2263
                    objMat_4 = objMat_4 + 1U;

#line 2263
                }

#line 2258
            }

#line 2219
        }

#line 2267
        float metallic_3 = kernelContext_53->materials_0[mi_2 + 6U] * texRM_0.y;
        float rough_1 = kernelContext_53->materials_0[mi_2 + 7U] * texRM_0.x;
        if(transmissionCompiled_0)
        {

#line 2269
            wB_0 = clamp(kernelContext_53->materials_0[mi_2 + 8U] * texTransMul_0, 0.0f, 1.0f);

#line 2269
        }
        else
        {

#line 2269
            wB_0 = 0.0f;

#line 2269
        }
        float ior_3 = kernelContext_53->materials_0[mi_2 + 9U];
        if(transmissionCompiled_0)
        {

#line 2271
            dispersion_1 = kernelContext_53->materials_0[mi_2 + 21U];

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
            _S492 = dispersion_1 > 0.0f;

#line 2272
        }
        else
        {

#line 2272
            _S492 = false;

#line 2272
        }

#line 2272
        if(_S492)
        {

#line 2272
            _S493 = wB_0 > 0.0f;

#line 2272
        }
        else
        {

#line 2272
            _S493 = false;

#line 2272
        }

#line 2272
        float ior_4;

#line 2272
        float lambda_2;

#line 2272
        float3 thr_2;

#line 2272
        if(_S493)
        {

#line 2278
            if(lambda_1 < 0.0f)
            {


                float lambda_3 = fract(float(pcg_0((pixel_10 ^ (kernelContext_53->params_0[int(43)] * 2654435769U)) ^ 1367130551U)) * 2.32830643653869629e-10f + float(sampleIdx_1) * 0.6180340051651001f);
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
            float _S539 = ior_4;

#line 1911
            ior_4 = dispersiveIor_0(ior_3, dispersion_1, ior_4);

#line 1911
            lambda_2 = _S539;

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
        if(_S469)
        {

#line 2289
            _S494 = st_2->gi_0;

#line 2289
        }
        else
        {

#line 2289
            _S494 = false;

#line 2289
        }

#line 2289
        if(_S494)
        {

#line 2289
            _S495 = wB_0 > 0.0f;

#line 2289
        }
        else
        {

#line 2289
            _S495 = false;

#line 2289
        }

#line 2289
        if(_S495)
        {

#line 2290
            *(kernelContext_53->restir_0+(restirScratch_0(pixel_10) + 22U)) = (as_type<float>((0U)));

#line 2289
        }

        float _S540 = max(rough_1 * rough_1, 0.0010000000474974513f);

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
            sss_0 = clamp(kernelContext_53->materials_0[mi_2 + 24U] * texSssMul_0, 0.0f, 1.0f);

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
            sssRad_1 = float3(kernelContext_53->materials_0[mi_2 + 25U], kernelContext_53->materials_0[mi_2 + 26U], kernelContext_53->materials_0[mi_2 + 27U]);

#line 2295
        }
        else
        {

#line 2295
            sssRad_1 = _S420;

#line 2295
        }
        float _S541 = max(sssRad_1.x, max(sssRad_1.y, sssRad_1.z));
        if(sssCompiled_0)
        {

#line 2297
            _S496 = outside_1;

#line 2297
        }
        else
        {

#line 2297
            _S496 = false;

#line 2297
        }

#line 2297
        if(_S496)
        {

#line 2297
            _S497 = sss_0 > 0.0010000000474974513f;

#line 2297
        }
        else
        {

#line 2297
            _S497 = false;

#line 2297
        }

#line 2297
        if(_S497)
        {

#line 2297
            _S498 = _S541 > 9.9999997473787516e-06f;

#line 2297
        }
        else
        {

#line 2297
            _S498 = false;

#line 2297
        }

#line 2297
        if(_S498)
        {

#line 2297
            _S499 = metallic_3 < 0.99900001287460327f;

#line 2297
        }
        else
        {

#line 2297
            _S499 = false;

#line 2297
        }

#line 2297
        if(_S499)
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
            _S500 = aniso_0 > 9.9999997473787516e-05f;

#line 2303
        }
        else
        {

#line 2303
            _S500 = false;

#line 2303
        }

#line 2303
        float alphaX_1;

#line 2303
        float2 qLobe_0;

#line 2303
        if(_S500)
        {
            if(hasUvTg_0)
            {
                float3 tg_4 = uvTg_0 - n_20 * float3(dot(n_20, uvTg_0)) ;
                if((dot(tg_4, tg_4)) > 9.999999960041972e-13f)
                {
                    float3 _S542 = normalize(tg_4);

#line 2310
                    T_2 = _S542;
                    B_2 = cross(n_20, _S542);

#line 2308
                }
                else
                {

#line 2315
                    basis_0(n_20, &T_2, &B_2);

#line 2308
                }

#line 2305
            }
            else
            {

#line 2320
                basis_0(n_20, &T_2, &B_2);

#line 2305
            }

#line 2322
            float cs_1 = cos(anisoRot_0);
            float sn_0 = sin(anisoRot_0);
            float2 _S543 = float2(cs_1, sn_0);
            if(k_7 > 0U)
            {
                float2 mapDir_0 = anisoTexVal_0.xy * float2(2.0f)  - float2(1.0f) ;
                float mLen_0 = length(mapDir_0);
                if(mLen_0 > 9.9999997473787516e-05f)
                {
                    float2 mapDir_1 = mapDir_0 / float2(mLen_0) ;
                    float _S544 = mapDir_1.x;

#line 2332
                    float _S545 = mapDir_1.y;

#line 2332
                    qLobe_0 = float2(cs_1 * _S544 - sn_0 * _S545, sn_0 * _S544 + cs_1 * _S545);

#line 2329
                }
                else
                {

#line 2329
                    qLobe_0 = _S543;

#line 2329
                }

#line 2329
                alphaX_1 = clamp(aniso_0 * anisoTexVal_0.z, 0.0f, 1.0f);

#line 2325
            }
            else
            {

#line 2325
                qLobe_0 = _S543;

#line 2325
                alphaX_1 = aniso_0;

#line 2325
            }

#line 2336
            float3 tRot_0 = normalize(float3(qLobe_0.x)  * T_2 + float3(qLobe_0.y)  * B_2);
            T_2 = tRot_0;
            B_2 = cross(n_20, tRot_0);

#line 2338
            alphaX_1 = max(mix(_S540, 1.0f, alphaX_1 * alphaX_1), 0.0010000000474974513f);

#line 2303
        }
        else
        {

#line 2344
            basis_0(n_20, &T_2, &B_2);

#line 2344
            alphaX_1 = _S540;

#line 2303
        }

#line 2346
        float _S546 = max(dot(wo_2, n_20), 9.9999997473787516e-05f);

#line 2346
        float3 woL_7 = float3(dot(wo_2, T_2), dot(wo_2, B_2), _S546);
        float fSel_1 = fresnelDielectric_0(_S546, ior_4);
        thread Surface_0 surf_3;
        (&surf_3)->albedo_2 = albedo_5;
        (&surf_3)->metallic_2 = metallic_3;
        (&surf_3)->alpha_5 = _S540;
        (&surf_3)->alphaX_0 = alphaX_1;
        (&surf_3)->alphaY_0 = _S540;
        (&surf_3)->transmission_1 = wB_0;
        (&surf_3)->ior_2 = ior_4;
        (&surf_3)->eta_2 = eta_3;
        (&surf_3)->fSel_0 = fSel_1;
        float alphaEff_0 = sqrt(0.5f * (alphaX_1 * alphaX_1 + _S540 * _S540));

#line 2358
        bool _S547;
        if(kernelContext_53->params_0[int(29)] != 0U)
        {

#line 2359
            _S547 = wB_0 < 1.0f;

#line 2359
        }
        else
        {

#line 2359
            _S547 = false;

#line 2359
        }

#line 2359
        float _S548;
        if(_S547)
        {

#line 2360
            float _S549 = ggxAlbedo_0(_S546, alphaEff_0, kernelContext_53);

#line 2360
            _S548 = fSel_1 * _S549;

#line 2360
        }
        else
        {

#line 2360
            _S548 = fSel_1;

#line 2360
        }

#line 2359
        (&surf_3)->fSelEval_0 = _S548;

#line 2364
        (&surf_3)->tComp_0 = 1.0f;

#line 2364
        bool _S550;
        if(transmissionCompiled_0)
        {

#line 2365
            _S550 = kernelContext_53->params_0[int(29)] != 0U;

#line 2365
        }
        else
        {

#line 2365
            _S550 = false;

#line 2365
        }

#line 2365
        bool _S551;

#line 2365
        if(_S550)
        {

#line 2365
            _S551 = wB_0 > 0.0f;

#line 2365
        }
        else
        {

#line 2365
            _S551 = false;

#line 2365
        }

#line 2365
        bool _S552;

#line 2365
        if(_S551)
        {

#line 2365
            _S552 = rough_1 > 0.0f;

#line 2365
        }
        else
        {

#line 2365
            _S552 = false;

#line 2365
        }

#line 2365
        if(_S552)
        {

#line 2365
            float _S553 = dielectricAlbedo_0(_S546, rough_1, ior_4, outside_1, kernelContext_53);
            (&surf_3)->tComp_0 = 1.0f / max(_S553, 0.10000000149011612f);

#line 2365
        }

#line 2365
        bool _S554;

#line 2365
        bool _S555;

#line 2365
        bool _S556;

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
        float3 p_19;


        if(layeredBsdfCompiled_0)
        {

            if(outside_1)
            {

#line 2371
                coatF_0 = clamp(kernelContext_53->materials_0[mi_2 + 15U] * texCoatMul_0, 0.0f, 1.0f);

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
            float coatR_0 = clamp(kernelContext_53->materials_0[mi_2 + 16U] * texCoatRoughMul_0, 0.0f, 1.0f);
            (&surf_3)->coatAlpha_0 = max(coatR_0 * coatR_0, 0.0010000000474974513f);
            float coatF_1 = fresnelDielectric_0(_S546, 1.5f);
            (&surf_3)->coatP_0 = coatF_0 * coatF_1;
            if(kernelContext_53->params_0[int(29)] != 0U)
            {

#line 2376
                _S554 = ((&surf_3)->coat_0) > 0.0f;

#line 2376
            }
            else
            {

#line 2376
                _S554 = false;

#line 2376
            }
            if(_S554)
            {

#line 2377
                float _S557 = ggxAlbedo_0(_S546, (&surf_3)->coatAlpha_0, kernelContext_53);

#line 2377
                metallic_4 = (&surf_3)->coatP_0 * _S557;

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
                p_19 = float3(kernelContext_53->materials_0[mi_2 + 18U], kernelContext_53->materials_0[mi_2 + 19U], kernelContext_53->materials_0[mi_2 + 20U]) * texSheenColMul_0;

#line 2379
            }
            else
            {

#line 2379
                p_19 = _S420;

#line 2379
            }

#line 2379
            (&surf_3)->sheenColor_0 = p_19;
            float _S558 = max(p_19.x, max(p_19.y, p_19.z));
            float _S559 = max(kernelContext_53->materials_0[mi_2 + 17U] * texSheenRoughMul_0, 0.070000000298023224f);
            (&surf_3)->sheenAlpha_0 = _S559 * _S559;
            if(_S558 > 0.0f)
            {

#line 2383
                float _S560 = sheenAlbedo_0(_S546, _S559, kernelContext_53);

#line 2383
                transmission_2 = _S558 * _S560;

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
                diffSurfaceShare_0 = clamp(kernelContext_53->materials_0[mi_2 + 42U] * texIridMul_0, 0.0f, 1.0f);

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
            (&surf_3)->iridescenceIor_0 = max(kernelContext_53->materials_0[mi_2 + 43U], 1.0f);
            (&surf_3)->iridescenceThickness_0 = mix(kernelContext_53->materials_0[mi_2 + 44U], kernelContext_53->materials_0[mi_2 + 45U], texIridThickVal_0);
            if(diffSurfaceShare_0 > 0.0f)
            {

#line 2387
                _S555 = metallic_3 < 1.0f;

#line 2387
            }
            else
            {

#line 2387
                _S555 = false;

#line 2387
            }

#line 2387
            if(_S555)
            {

#line 2387
                _S556 = wB_0 < 1.0f;

#line 2387
            }
            else
            {

#line 2387
                _S556 = false;

#line 2387
            }

#line 2387
            if(_S556)
            {
                float3 fIridV_0 = evalThinFilmFresnelRgb_0(_S546, (&surf_3)->iridescenceIor_0, (&surf_3)->iridescenceThickness_0, ior_4, 0.0f, albedo_5);

                float fSel_3 = mix(fSel_1, clamp(max(fIridV_0.x, max(fIridV_0.y, fIridV_0.z)), 0.019999999552965164f, 0.99000000953674316f), (&surf_3)->iridescence_0);
                (&surf_3)->fSel_0 = fSel_3;
                if(kernelContext_53->params_0[int(29)] != 0U)
                {

#line 2393
                    float _S561 = ggxAlbedo_0(_S546, alphaEff_0, kernelContext_53);

#line 2393
                    fSel_2 = fSel_3 * _S561;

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
            (&surf_3)->sheenColor_0 = _S420;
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
            _S554 = sssEff_0 > 0.0f;

#line 2415
        }
        else
        {

#line 2415
            _S554 = false;

#line 2415
        }

#line 2415
        float neeSurfaceScale_0;

#line 2415
        float fSel_4;

#line 2415
        float pSssBranch_0;

#line 2415
        float3 n_21;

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
        if(_S554)
        {

            float pSssBranch_1 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0) * (1.0f - metallic_3) * (1.0f - wB_0) * (1.0f - fSel_2) * sssEff_0;
            float _S562 = Rng_next_0(&rng_6);

#line 2419
            if(_S562 < pSssBranch_1)
            {
                thread float3 pExit_1;

#line 2421
                thread float3 ngExit_1;

#line 2421
                thread float3 nExit_1;

#line 2421
                thread float3 rwThr_1;

#line 2421
                bool _S563 = randomWalkSss_0(_S431, hit_1, envCol_0, albedo_5, sssRad_1, &rng_6, &pExit_1, &ngExit_1, &nExit_1, &rwThr_1, kernelContext_53);
                if(!_S563)
                {

#line 2422
                    lambda_1 = lambda_2;

#line 2422
                    alive_0 = false;

#line 2422
                    thr_1 = thr_2;
                    break;
                }


                float3 _S564 = pExit_1 + ngExit_1 * float3(0.00050000002374872565f) ;
                basis_0(nExit_1, &T_2, &B_2);
                float3 _S565 = float3(0.0f, 0.0f, 1.0f);
                float3 thr_5 = thr_2 * rwThr_1;

#line 2435
                (&surf_3)->albedo_2 = _S488;
                (&surf_3)->metallic_2 = 0.0f;
                (&surf_3)->transmission_1 = 0.0f;
                (&surf_3)->fSel_0 = 0.0f;
                (&surf_3)->fSelEval_0 = 0.0f;
                (&surf_3)->coat_0 = 0.0f;
                (&surf_3)->coatP_0 = 0.0f;
                (&surf_3)->coatAtten_0 = 0.0f;
                (&surf_3)->sheenP_0 = 0.0f;
                (&surf_3)->sheenColor_0 = _S420;
                (&surf_3)->iridescence_0 = 0.0f;

#line 2445
                metallic_4 = 0.0f;

#line 2445
                transmission_2 = 0.0f;

#line 2445
                p_19 = _S564;

#line 2445
                n_21 = nExit_1;

#line 2445
                woL_8 = _S565;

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
                albedo_6 = _S488;

#line 2419
            }
            else
            {

#line 2450
                float _S566 = 1.0f - sssEff_0;
                float _S567 = 1.0f / max(1.0f - pSssBranch_1, 9.9999997473787516e-05f);

#line 2451
                metallic_4 = metallic_3;

#line 2451
                transmission_2 = wB_0;

#line 2451
                p_19 = p_18;

#line 2451
                n_21 = n_20;

#line 2451
                woL_8 = woL_7;

#line 2451
                diffSurfaceShare_0 = _S566;

#line 2451
                neeSurfaceScale_0 = _S567;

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
            p_19 = p_18;

#line 2415
            n_21 = n_20;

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
            _S555 = kernelContext_53->params_0[int(44)] != 0U;

#line 2457
        }
        else
        {

#line 2457
            _S555 = false;

#line 2457
        }

#line 2457
        if(_S555)
        {

#line 2457
            _S556 = _S469;

#line 2457
        }
        else
        {

#line 2457
            _S556 = false;

#line 2457
        }

#line 2457
        bool _S568;

#line 2457
        if(_S556)
        {

#line 2457
            _S568 = cls_5 == 0U;

#line 2457
        }
        else
        {

#line 2457
            _S568 = false;

#line 2457
        }

#line 2457
        bool _S569;

#line 2457
        if(_S568)
        {

#line 2457
            _S569 = !st_2->gi_0;

#line 2457
        }
        else
        {

#line 2457
            _S569 = false;

#line 2457
        }

#line 2457
        bool _S570;

#line 2457
        if(_S569)
        {

#line 2457
            bool _S571 = nrcFallback_0(pixel_10, kernelContext_53);

#line 2457
            _S570 = !_S571;

#line 2457
        }
        else
        {

#line 2457
            _S570 = false;

#line 2457
        }

#line 2457
        bool _S572;
        if(_S570)
        {

#line 2458
            _S572 = metallic_4 == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S572 = false;

#line 2458
        }

#line 2458
        bool _S573;

#line 2458
        if(_S572)
        {

#line 2458
            _S573 = transmission_2 == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S573 = false;

#line 2458
        }

#line 2458
        bool _S574;

#line 2458
        if(_S573)
        {

#line 2458
            _S574 = ((&surf_3)->coat_0) == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S574 = false;

#line 2458
        }

#line 2458
        bool _S575;

#line 2458
        if(_S574)
        {

#line 2458
            _S575 = ((&surf_3)->sheenP_0) == 0.0f;

#line 2458
        }
        else
        {

#line 2458
            _S575 = false;

#line 2458
        }

#line 2458
        bool nrcCut_0;

#line 2458
        if(_S575)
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
        bool _S576;

#line 2464
        if(restirCompiled_0)
        {

#line 2464
            _S576 = _S433;

#line 2464
        }
        else
        {

#line 2464
            _S576 = false;

#line 2464
        }

#line 2464
        bool _S577;

#line 2464
        if(_S576)
        {

#line 2464
            _S577 = kernelContext_53->params_0[int(36)] != 0U;

#line 2464
        }
        else
        {

#line 2464
            _S577 = false;

#line 2464
        }

#line 2464
        bool _S578;

#line 2464
        bool _S579;

#line 2464
        bool chooseEnv_0;

#line 2464
        bool isTrans_0;

#line 2464
        bool _S580;

#line 2464
        bool reDI_0;

#line 2464
        bool ok_0;

#line 2464
        bool ok_1;

#line 2464
        float camDepth_0;

#line 2464
        if(_S577)
        {
            uint objMat_5 = packObjMat_0(_S431 + 1U, kernelContext_53->instances_0[_S483] + 1U);

#line 2466
            float _S581 = pf_0(11U, kernelContext_53);

#line 2466
            float _S582 = pf_0(15U, kernelContext_53);

#line 2466
            float _S583 = pf_0(19U, kernelContext_53);
            float3 camOrg_0 = float3(_S581, _S582, _S583);

#line 2467
            float _S584 = pf_0(10U, kernelContext_53);

#line 2467
            float _S585 = pf_0(14U, kernelContext_53);

#line 2467
            float _S586 = pf_0(18U, kernelContext_53);

            float _S587 = max(dot(p_19 - camOrg_0, - float3(_S584, _S585, _S586)), 0.0f);

#line 2469
            float _S588 = pf_0(3U, kernelContext_53);
            if(_S588 == 0.0f)
            {

#line 2470
                _S578 = transmission_2 == 0.0f;

#line 2470
            }
            else
            {

#line 2470
                _S578 = false;

#line 2470
            }

#line 2470
            if(_S578)
            {

#line 2470
                _S579 = sssEff_0 <= 0.0099999997764825821f;

#line 2470
            }
            else
            {

#line 2470
                _S579 = false;

#line 2470
            }

#line 2470
            if(_S579)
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
                _S580 = (kernelContext_53->params_0[int(36)] & 1U) != 0U;

#line 2472
            }
            else
            {

#line 2472
                _S580 = false;

#line 2472
            }

#line 2472
            if(_S580)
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
                ok_0 = (kernelContext_53->params_0[int(36)] & 2U) != 0U;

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
                restirGbuffer_0(pixel_10, p_19, n_21, _S587, (&surf_3)->alpha_5, objMat_5, kernelContext_53);


                if(ok_1)
                {

#line 2480
                    thread Surface_0 _S589 = surf_3;

#line 2480
                    restirGIPrepare_0(pixel_10, objMat_5, p_19, n_21, _S587, &_S589, T_2, B_2, woL_8, &rng_6, kernelContext_53);

#line 2480
                }

#line 2477
            }
            else
            {

#line 2477
                restirClear_0(pixel_10, kernelContext_53);

#line 2477
            }

#line 2477
            objMat_4 = objMat_5;

#line 2477
            camDepth_0 = _S587;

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
        uint qmcPixelSeed_0 = pixel_10 ^ (kernelContext_53->params_0[int(43)] * 1759714724U);

#line 2487
        uint _S590 = recvMask_0(_S431, kernelContext_53);

        if(!alive_0)
        {

#line 2489
            _S578 = !reDI_0;

#line 2489
        }
        else
        {

#line 2489
            _S578 = false;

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
        uint cls_6;

#line 2489
        float3 wiL_7;

#line 2489
        float3 w_11;

#line 2489
        float3 wiL_8;

#line 2489
        float3 w_12;

#line 2489
        if(_S578)
        {


            uint treeNodes_1 = kernelContext_53->params_0[int(111)];
            uint distantCount_0 = kernelContext_53->params_0[int(113)];
            uint packedN_0 = packOct16_0(n_21);
            float3 nTree_0 = unpackOct16_0(packedN_0);
            if(transmissionCompiled_0)
            {

#line 2497
                _S579 = transmission_2 > 0.0f;

#line 2497
            }
            else
            {

#line 2497
                _S579 = false;

#line 2497
            }

#line 2497
            if(_S579)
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
                isTrans_0 = _S540 >= 0.0020000000949949026f;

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
                float _S591 = lightTreeImportance_0(treeBase_3, 0U, p_19, nTree_0, isTrans_0, kernelContext_53);

#line 2500
                uc_1 = _S591;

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
                    if(lobeCls_0 < _S425)
                    {
                    }
                    else
                    {

#line 2504
                        break;
                    }
                    uint o_10 = lobeCls_0 * 20U;
                    if(kernelContext_53->lights_0[o_10] != 1U)
                    {

#line 2507
                        _S580 = true;

#line 2507
                    }
                    else
                    {

#line 2507
                        _S580 = (kernelContext_53->lights_0[o_10 + 14U] & _S590) == 0U;

#line 2507
                    }

#line 2507
                    if(_S580)
                    {

#line 2508
                        lobeCls_0 = lobeCls_0 + 1U;

#line 2504
                        continue;
                    }



                    float3 col_0 = float3((as_type<float>((kernelContext_53->lights_0[o_10 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_10 + 4U])))) ;
                    float3 dWi_0 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[o_10 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_10 + 7U])))));
                    if(isTrans_0)
                    {

#line 2511
                        g1_0 = max(abs(dot(n_21, dWi_0)), 0.10000000149011612f);

#line 2511
                    }
                    else
                    {

#line 2511
                        g1_0 = max(dot(n_21, dWi_0), 0.0f);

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
                float _S592 = pf_0(112U, kernelContext_53);

#line 2515
                g1_0 = max(_S592, 9.9999997473787516e-05f);

#line 2515
            }
            else
            {

#line 2515
                g1_0 = 0.0f;

#line 2515
            }

            float wSum_0 = uc_1 + us_0 + g1_0;



            bool _S593 = wSum_0 > 0.0f;

#line 2521
            float pDistant_0;

#line 2521
            uint chosenLi_0;

#line 2521
            if(_S593)
            {
                float pTree_1 = uc_1 / wSum_0;
                float pDistant_1 = us_0 / wSum_0;
                float pEnvCat_1 = g1_0 / wSum_0;

                bool _S594 = uc_1 > 0.0f;

#line 2527
                if(_S594)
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
                bool _S595 = us_0 > 0.0f;

#line 2527
                if(_S595)
                {

#line 2527
                    cls_6 = 1U;

#line 2527
                }
                else
                {

#line 2527
                    cls_6 = 0U;

#line 2527
                }

#line 2527
                uint _S596 = lobeCls_0 + cls_6;

#line 2527
                bool _S597 = g1_0 > 0.0f;

#line 2527
                if(_S597)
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
                uint nActive_0 = _S596 + chosenLi_0;
                if(nActive_0 > 1U)
                {

                    float freeMass_0 = 1.0f - 0.15000000596046448f * float(nActive_0);
                    if(_S594)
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
                    if(_S595)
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
                    if(_S597)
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
                    float _S598 = pEnvCat_0;

#line 2533
                    pEnvCat_0 = pDistant_0;

#line 2533
                    pDistant_0 = _S598;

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

            if(_S593)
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
                    bool _S599 = lightTreeSample_0(treeBase_3, p_19, nTree_0, isTrans_0, ue_1, &taggedId_1, &leafPdf_0, kernelContext_53);
                    if(_S599)
                    {

#line 2557
                        _S580 = leafPdf_0 > 0.0f;

#line 2557
                    }
                    else
                    {

#line 2557
                        _S580 = false;

#line 2557
                    }

#line 2557
                    if(_S580)
                    {
                        float selPdf_0 = pTree_0 * leafPdf_0;
                        if((taggedId_1 & 2147483648U) != 0U)
                        {


                            uint o_11 = (taggedId_1 & 2147483647U) * 20U;
                            if((kernelContext_53->lights_0[o_11 + 14U] & _S590) != 0U)
                            {
                                float3 col_1 = float3((as_type<float>((kernelContext_53->lights_0[o_11 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_11 + 4U])))) ;
                                float3 vec_0 = float3((as_type<float>((kernelContext_53->lights_0[o_11 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 7U]))));
                                float lRadius_0 = (as_type<float>((kernelContext_53->lights_0[o_11 + 16U])));
                                float3 toL_1 = vec_0 - p_19;
                                float _S600 = max(dot(toL_1, toL_1), 9.99999993922529029e-09f);
                                float dist_6 = sqrt(_S600);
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
                                    float _S601 = Rng_next_0(&rng_6);

#line 2576
                                    float r_9 = lRadius_0 * sqrt(_S601);
                                    float _S602 = Rng_next_0(&rng_6);

#line 2577
                                    float phi_4 = 6.2831854820251465f * _S602;
                                    thread float3 lt_0;

#line 2578
                                    thread float3 lb_0;
                                    basis_0(wi_6, &lt_0, &lb_0);

                                    float3 toS_0 = vec_0 + (lt_0 * float3(cos(phi_4))  + lb_0 * float3(sin(phi_4)) ) * float3(r_9)  - p_19;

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
                                float3 li_0 = col_1 / float3((_S600 * selPdf_0)) ;
                                uint _S603 = o_11 + 15U;

#line 2587
                                if(kernelContext_53->lights_0[_S603] != 0U)
                                {

#line 2587
                                    float _S604 = iesFactor_0(kernelContext_53->lights_0[_S603] - 1U, - wiL_7, kernelContext_53);

#line 2587
                                    w_11 = li_0 * float3(_S604) ;

#line 2587
                                }
                                else
                                {

#line 2587
                                    w_11 = li_0;

#line 2587
                                }

                                if(kernelContext_53->lights_0[o_11] == 2U)
                                {

                                    float att_0 = saturate(dot(float3((as_type<float>((kernelContext_53->lights_0[o_11 + 8U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 9U]))), (as_type<float>((kernelContext_53->lights_0[o_11 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_53->lights_0[o_11 + 11U]))) + (as_type<float>((kernelContext_53->lights_0[o_11 + 12U]))));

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
                                float c_12 = dot(n_21, wiL_7);

#line 2595
                                float3 sDir_0;

#line 2595
                                float3 sContrib_0;
                                if(c_12 > 0.0f)
                                {
                                    float3 _S605 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_12);

#line 2598
                                    thread Surface_0 _S606 = surf_3;

#line 2598
                                    Lobes_0 _S607 = evalLobes_0(&_S606, woL_8, _S605, kernelContext_53);

#line 2598
                                    thread Lobes_0 l_4 = _S607;
                                    float3 _S608 = (&l_4)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2599
                                    (&l_4)->diffuse_0 = _S608;
                                    float3 contrib_1 = thr_4 * (_S608 + (&l_4)->specular_1) * wiL_8 * float3(neeSurfaceScale_0) ;
                                    bool _S609 = any(contrib_1 > _S532);

#line 2601
                                    if(_S609)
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
                                        sDir_0 = _S420;

#line 2601
                                        w_12 = _S420;

#line 2601
                                    }

#line 2549
                                    float3 _S610 = w_12;

#line 2549
                                    ok_1 = _S609;

#line 2549
                                    w_12 = p_19;

#line 2549
                                    sContrib_0 = _S610;

#line 2549
                                    sCls_0 = cls_5;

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
                                        float3 _S611 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_12);

#line 2612
                                        thread Surface_0 _S612 = surf_3;

#line 2612
                                        float3 _S613 = evalTransmissive_0(&_S612, woL_8, _S611);
                                        float3 ct_0 = thr_4 * _S613 * wiL_8 * float3(neeSurfaceScale_0) ;
                                        if(any(ct_0 > _S532))
                                        {

                                            float3 _S614 = offsetRayT_0(hit_2, - ng_2, _S447);

                                            float _S615 = dist_5 - 0.0010000000474974513f;

                                            if(_S433)
                                            {

#line 2621
                                                lobeCls_0 = 2U;

#line 2621
                                            }
                                            else
                                            {

#line 2621
                                                lobeCls_0 = cls_5;

#line 2621
                                            }

#line 2621
                                            haveShadow_0 = true;

#line 2621
                                            w_12 = _S614;

#line 2621
                                            sTMax_0 = _S615;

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
                                            w_12 = p_19;

#line 2614
                                            sTMax_0 = 0.0f;

#line 2614
                                            sDir_0 = _S420;

#line 2614
                                            sContrib_0 = _S420;

#line 2614
                                            sCls_0 = cls_5;

#line 2614
                                        }

#line 2610
                                    }
                                    else
                                    {

#line 2610
                                        haveShadow_0 = false;

#line 2610
                                        w_12 = p_19;

#line 2610
                                        sTMax_0 = 0.0f;

#line 2610
                                        sDir_0 = _S420;

#line 2610
                                        sContrib_0 = _S420;

#line 2610
                                        sCls_0 = cls_5;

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
                                w_11 = p_19;

#line 2565
                                sTMax_0 = 0.0f;

#line 2565
                                wiL_8 = _S420;

#line 2565
                                w_12 = _S420;

#line 2565
                                sCls_0 = cls_5;

#line 2565
                            }

#line 2560
                        }
                        else
                        {

#line 2629
                            uint e_3 = taggedId_1 * 16U;

                            if(depth_4 < 2U)
                            {

#line 2631
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2631
                            }
                            else
                            {

#line 2632
                                float _S616 = Rng_next_0(&rng_6);

#line 2632
                                float _S617 = Rng_next_0(&rng_6);

#line 2632
                                qLobe_0 = float2(_S616, _S617);

#line 2631
                            }

                            float su_1 = sqrt(qLobe_0.x);
                            float3 a_9 = float3(kernelContext_53->emitters_0[e_3], kernelContext_53->emitters_0[e_3 + 1U], kernelContext_53->emitters_0[e_3 + 2U]);
                            float3 b_3 = float3(kernelContext_53->emitters_0[e_3 + 3U], kernelContext_53->emitters_0[e_3 + 4U], kernelContext_53->emitters_0[e_3 + 5U]);
                            float3 cVert_0 = float3(kernelContext_53->emitters_0[e_3 + 6U], kernelContext_53->emitters_0[e_3 + 7U], kernelContext_53->emitters_0[e_3 + 8U]);
                            float _S618 = qLobe_0.y;

                            float3 toL_2 = a_9 * float3((1.0f - su_1))  + b_3 * float3((su_1 * (1.0f - _S618)))  + cVert_0 * float3((su_1 * _S618))  - p_19;
                            float d2_1 = dot(toL_2, toL_2);
                            float dist_8 = sqrt(max(d2_1, 9.999999960041972e-13f));
                            float3 wi_7 = toL_2 / float3(dist_8) ;
                            float cosi_5 = dot(n_21, wi_7);
                            float cosl_1 = abs(dot(normalize(cross(b_3 - a_9, cVert_0 - a_9)), - wi_7));
                            float sp_1 = areaSpreadFactor_0(cosl_1, kernelContext_53->emitters_0[e_3 + 15U]);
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
                                refracted_0 = ((as_type<uint>((kernelContext_53->emitters_0[e_3 + 14U]))) & _S590) != 0U;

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
                                float pl_4 = selPdf_0 * d2_1 / (max(kernelContext_53->emitters_0[e_3 + 12U], 1.00000000317107685e-30f) * cosl_1);
                                float3 wiL_9 = float3(dot(wi_7, T_2), dot(wi_7, B_2), cosi_5);

#line 2649
                                thread Surface_0 _S619 = surf_3;

#line 2649
                                float _S620 = reflectivePdf_0(&_S619, woL_8, wiL_9);

                                if(nrcCut_0)
                                {

#line 2651
                                    dist_5 = 1.0f;

#line 2651
                                }
                                else
                                {

#line 2651
                                    float _S621 = pl_4 * pl_4;

#line 2651
                                    dist_5 = _S621 / max(_S621 + _S620 * _S620, 1.00000000317107685e-30f);

#line 2651
                                }
                                float3 leE_0 = float3(kernelContext_53->emitters_0[e_3 + 9U], kernelContext_53->emitters_0[e_3 + 10U], kernelContext_53->emitters_0[e_3 + 11U]) * float3(sp_1) ;

#line 2652
                                thread Surface_0 _S622 = surf_3;

#line 2652
                                Lobes_0 _S623 = evalLobes_0(&_S622, woL_8, wiL_9, kernelContext_53);
                                thread Lobes_0 l_5 = _S623;
                                float3 _S624 = (&l_5)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2654
                                (&l_5)->diffuse_0 = _S624;
                                float3 contrib_2 = thr_4 * (_S624 + (&l_5)->specular_1) * leE_0 * float3((dist_5 * neeSurfaceScale_0 / max(pl_4, 1.00000000317107685e-30f))) ;
                                bool _S625 = any(contrib_2 > _S532);

#line 2656
                                if(_S625)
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
                                    wiL_8 = _S420;

#line 2656
                                    w_12 = _S420;

#line 2656
                                }

#line 2656
                                haveShadow_0 = _S625;

#line 2646
                            }
                            else
                            {

#line 2646
                                haveShadow_0 = false;

#line 2646
                                sTMax_0 = 0.0f;

#line 2646
                                wiL_8 = _S420;

#line 2646
                                w_12 = _S420;

#line 2646
                            }

#line 2646
                            ok_1 = haveShadow_0;

#line 2646
                            w_11 = p_19;

#line 2646
                            sCls_0 = cls_5;

#line 2560
                        }

#line 2557
                    }
                    else
                    {

#line 2557
                        ok_1 = false;

#line 2557
                        w_11 = p_19;

#line 2557
                        sTMax_0 = 0.0f;

#line 2557
                        wiL_8 = _S420;

#line 2557
                        w_12 = _S420;

#line 2557
                        sCls_0 = cls_5;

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

                        float _S626 = Rng_next_0(&rng_6);

#line 2671
                        float _S627 = _S626 * us_0;

#line 2671
                        dist_5 = 0.0f;

#line 2671
                        lobeCls_0 = 0U;

#line 2671
                        cls_6 = 0U;

#line 2671
                        accW_0 = 0.0f;



                        for(;;)
                        {

#line 2675
                            if(cls_6 < _S425)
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
                            uint o_12 = cls_6 * 20U;
                            if(kernelContext_53->lights_0[o_12] != 1U)
                            {

#line 2678
                                _S580 = true;

#line 2678
                            }
                            else
                            {

#line 2678
                                _S580 = (kernelContext_53->lights_0[o_12 + 14U] & _S590) == 0U;

#line 2678
                            }

#line 2678
                            if(_S580)
                            {

#line 2679
                                cls_6 = cls_6 + 1U;

#line 2675
                                continue;
                            }



                            float3 col_2 = float3((as_type<float>((kernelContext_53->lights_0[o_12 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_12 + 4U])))) ;
                            float3 dWi_1 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[o_12 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_12 + 7U])))));
                            if(isTrans_0)
                            {

#line 2682
                                chosenW_0 = max(abs(dot(n_21, dWi_1)), 0.10000000149011612f);

#line 2682
                            }
                            else
                            {

#line 2682
                                chosenW_0 = max(dot(n_21, dWi_1), 0.0f);

#line 2682
                            }
                            float w_13 = lum_0(col_2) * chosenW_0;
                            if(w_13 <= 0.0f)
                            {

#line 2685
                                cls_6 = cls_6 + 1U;

#line 2675
                                continue;
                            }

#line 2686
                            float accW_1 = accW_0 + w_13;


                            if(_S627 <= accW_1)
                            {

#line 2689
                                chosenW_0 = w_13;

#line 2689
                                chosenLi_0 = cls_6;
                                break;
                            }

#line 2690
                            dist_5 = w_13;

#line 2690
                            lobeCls_0 = cls_6;

#line 2690
                            accW_0 = accW_1;

#line 2675
                            cls_6 = cls_6 + 1U;

#line 2675
                        }

#line 2692
                        if(chosenW_0 > 0.0f)
                        {
                            uint o_13 = chosenLi_0 * 20U;
                            float selPdf_1 = pDistant_0 * (chosenW_0 / us_0);
                            float3 col_3 = float3((as_type<float>((kernelContext_53->lights_0[o_13 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_13 + 4U])))) ;
                            float3 wi_8 = - normalize(float3((as_type<float>((kernelContext_53->lights_0[o_13 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_13 + 7U])))));
                            float lRadius_1 = (as_type<float>((kernelContext_53->lights_0[o_13 + 16U])));
                            if(lRadius_1 > 9.9999997473787516e-06f)
                            {
                                float cosMax_0 = cos(min(lRadius_1, 1.5697963237762451f));
                                float _S628 = Rng_next_0(&rng_6);

#line 2702
                                float cosT_3 = mix(cosMax_0, 1.0f, _S628);
                                float sinT_1 = sqrt(max(1.0f - cosT_3 * cosT_3, 0.0f));
                                float _S629 = Rng_next_0(&rng_6);

#line 2704
                                float phi_5 = 6.2831854820251465f * _S629;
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
                            float c_13 = dot(n_21, wiL_7);
                            if(c_13 > 0.0f)
                            {
                                float3 _S630 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2713
                                thread Surface_0 _S631 = surf_3;

#line 2713
                                Lobes_0 _S632 = evalLobes_0(&_S631, woL_8, _S630, kernelContext_53);

#line 2713
                                thread Lobes_0 l_6 = _S632;
                                float3 _S633 = (&l_6)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2714
                                (&l_6)->diffuse_0 = _S633;
                                float3 contrib_3 = thr_4 * (_S633 + (&l_6)->specular_1) * li_1 * float3(neeSurfaceScale_0) ;
                                bool _S634 = any(contrib_3 > _S532);

#line 2716
                                if(_S634)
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
                                    wiL_8 = _S420;

#line 2716
                                    w_11 = _S420;

#line 2716
                                }

#line 2549
                                float3 _S635 = w_11;

#line 2549
                                ok_1 = _S634;

#line 2549
                                w_11 = p_19;

#line 2549
                                w_12 = _S635;

#line 2549
                                sCls_0 = cls_5;

#line 2711
                            }
                            else
                            {

#line 2725
                                if(isTrans_0)
                                {

#line 2725
                                    _S580 = (dot(ng_2, wiL_7)) < 0.0f;

#line 2725
                                }
                                else
                                {

#line 2725
                                    _S580 = false;

#line 2725
                                }

#line 2725
                                if(_S580)
                                {
                                    float3 _S636 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_13);

#line 2727
                                    thread Surface_0 _S637 = surf_3;

#line 2727
                                    float3 _S638 = evalTransmissive_0(&_S637, woL_8, _S636);
                                    float3 ct_1 = thr_4 * _S638 * li_1 * float3(neeSurfaceScale_0) ;
                                    if(any(ct_1 > _S532))
                                    {

                                        float3 _S639 = offsetRayT_0(hit_2, - ng_2, _S447);



                                        if(_S433)
                                        {

#line 2736
                                            sCls_0 = 2U;

#line 2736
                                        }
                                        else
                                        {

#line 2736
                                            sCls_0 = cls_5;

#line 2736
                                        }

#line 2736
                                        ok_1 = true;

#line 2736
                                        w_11 = _S639;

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
                                        w_11 = p_19;

#line 2729
                                        sTMax_0 = 0.0f;

#line 2729
                                        wiL_8 = _S420;

#line 2729
                                        w_12 = _S420;

#line 2729
                                        sCls_0 = cls_5;

#line 2729
                                    }

#line 2725
                                }
                                else
                                {

#line 2725
                                    ok_1 = false;

#line 2725
                                    w_11 = p_19;

#line 2725
                                    sTMax_0 = 0.0f;

#line 2725
                                    wiL_8 = _S420;

#line 2725
                                    w_12 = _S420;

#line 2725
                                    sCls_0 = cls_5;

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
                            w_11 = p_19;

#line 2692
                            sTMax_0 = 0.0f;

#line 2692
                            wiL_8 = _S420;

#line 2692
                            w_12 = _S420;

#line 2692
                            sCls_0 = cls_5;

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
                            _S580 = pEnvCat_0 > 0.0f;

#line 2741
                        }
                        else
                        {

#line 2741
                            _S580 = false;

#line 2741
                        }

#line 2741
                        if(_S580)
                        {

                            if(depth_4 < 2U)
                            {

#line 2744
                                qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2744
                            }
                            else
                            {

#line 2745
                                float _S640 = Rng_next_0(&rng_6);

#line 2745
                                float _S641 = Rng_next_0(&rng_6);

#line 2745
                                qLobe_0 = float2(_S640, _S641);

#line 2744
                            }

                            float e3_1 = Rng_next_0(&rng_6);
                            float e4_0 = Rng_next_0(&rng_6);
                            thread float pdfE_0;
                            thread float3 leE_1;

#line 2749
                            float3 _S642 = envSample_0(qLobe_0.x, qLobe_0.y, e3_1, e4_0, &pdfE_0, &leE_1, kernelContext_53);

                            float cosi_6 = dot(n_21, _S642);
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
                                float3 wiL_10 = float3(dot(_S642, T_2), dot(_S642, B_2), cosi_6);

#line 2755
                                thread Surface_0 _S643 = surf_3;

#line 2755
                                float _S644 = reflectivePdf_0(&_S643, woL_8, wiL_10);

                                if(nrcCut_0)
                                {

#line 2757
                                    dist_5 = 1.0f;

#line 2757
                                }
                                else
                                {

#line 2757
                                    float _S645 = pl_5 * pl_5;

#line 2757
                                    dist_5 = _S645 / max(_S645 + _S644 * _S644, 1.00000000317107685e-30f);

#line 2757
                                }

#line 2757
                                thread Surface_0 _S646 = surf_3;

#line 2757
                                Lobes_0 _S647 = evalLobes_0(&_S646, woL_8, wiL_10, kernelContext_53);
                                thread Lobes_0 l_7 = _S647;
                                float3 _S648 = (&l_7)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2759
                                (&l_7)->diffuse_0 = _S648;
                                float3 contrib_4 = thr_4 * (_S648 + (&l_7)->specular_1) * leE_1 * float3((dist_5 * neeSurfaceScale_0 / max(pl_5, 1.00000000317107685e-30f))) ;
                                bool _S649 = any(contrib_4 > _S532);

#line 2761
                                if(_S649)
                                {

#line 2761
                                    accW_0 = 1.00000001504746622e+30f;

#line 2761
                                    wiL_7 = _S642;

#line 2761
                                    w_11 = contrib_4;

#line 2761
                                }
                                else
                                {

#line 2761
                                    accW_0 = 0.0f;

#line 2761
                                    wiL_7 = _S420;

#line 2761
                                    w_11 = _S420;

#line 2761
                                }

#line 2761
                                ok_1 = _S649;

#line 2752
                            }
                            else
                            {

#line 2752
                                ok_1 = false;

#line 2752
                                accW_0 = 0.0f;

#line 2752
                                wiL_7 = _S420;

#line 2752
                                w_11 = _S420;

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
                            wiL_7 = _S420;

#line 2741
                            w_11 = _S420;

#line 2741
                        }

#line 2549
                        float3 _S650 = w_11;

#line 2549
                        w_11 = p_19;

#line 2549
                        sTMax_0 = accW_0;

#line 2549
                        wiL_8 = wiL_7;

#line 2549
                        w_12 = _S650;

#line 2549
                        sCls_0 = cls_5;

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
                        shadowOut_0->org_4 = w_11;
                        shadowOut_0->tmax_1 = sTMax_0;
                        shadowOut_0->dir_4 = wiL_8;

#line 2779
                        float3 _S651 = clampIndirect_0(depth_4, w_12, kernelContext_53);
                        shadowOut_0->contrib_0 = _S651;

#line 2774
                    }
                    else
                    {

#line 2774
                        bool _S652 = occluded_0(w_11, wiL_8, sTMax_0, kernelContext_53);

#line 2784
                        if(!_S652)
                        {

#line 2784
                            Parts_add_0(&st_2->parts_0, depth_4, sCls_0, w_12, kernelContext_53);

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
                if(lobeCls_0 < _S425)
                {
                }
                else
                {

#line 2793
                    break;
                }
                uint o_14 = lobeCls_0 * 20U;
                float3 col_4 = float3((as_type<float>((kernelContext_53->lights_0[o_14 + 1U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 2U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 3U])))) * float3((as_type<float>((kernelContext_53->lights_0[o_14 + 4U])))) ;
                float3 vec_1 = float3((as_type<float>((kernelContext_53->lights_0[o_14 + 5U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 6U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 7U]))));
                bool virt_0 = kernelContext_53->lights_0[o_14] == 3U;
                if(virt_0)
                {

#line 2799
                    if(alive_0)
                    {

#line 2799
                        _S579 = _S433;

#line 2799
                    }
                    else
                    {

#line 2799
                        _S579 = false;

#line 2799
                    }

#line 2799
                    _S579 = !_S579;

#line 2799
                }
                else
                {

#line 2799
                    _S579 = false;

#line 2799
                }

#line 2799
                if(_S579)
                {

#line 2800
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2793
                    continue;
                }

#line 2801
                if((kernelContext_53->lights_0[o_14 + 14U] & _S590) == 0U)
                {

#line 2802
                    lobeCls_0 = lobeCls_0 + 1U;

#line 2793
                    continue;
                }

#line 2803
                float lRadius_2 = (as_type<float>((kernelContext_53->lights_0[o_14 + 16U])));



                if(kernelContext_53->lights_0[o_14] == 1U)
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
                    if(kernelContext_53->lights_0[o_14] == 1U)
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
                    float3 toL_3 = vec_1 - p_19;
                    float _S653 = max(dot(toL_3, toL_3), 9.99999993922529029e-09f);
                    float dist_9 = sqrt(_S653);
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
                        float _S654 = Rng_next_0(&rng_6);

#line 2833
                        float r_10 = lRadius_2 * sqrt(_S654);
                        float _S655 = Rng_next_0(&rng_6);

#line 2834
                        float phi_7 = 6.2831854820251465f * _S655;
                        thread float3 lt_3;

#line 2835
                        thread float3 lb_3;
                        basis_0(wi_10, &lt_3, &lb_3);

                        float3 toS_1 = vec_1 + (lt_3 * float3(cos(phi_7))  + lb_3 * float3(sin(phi_7)) ) * float3(r_10)  - p_19;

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
                    float3 li_2 = col_4 / float3(_S653) ;
                    uint _S656 = o_14 + 15U;

#line 2844
                    if(kernelContext_53->lights_0[_S656] != 0U)
                    {

#line 2844
                        float _S657 = iesFactor_0(kernelContext_53->lights_0[_S656] - 1U, - wiL_7, kernelContext_53);

#line 2844
                        w_11 = li_2 * float3(_S657) ;

#line 2844
                    }
                    else
                    {

#line 2844
                        w_11 = li_2;

#line 2844
                    }

                    if(kernelContext_53->lights_0[o_14] == 2U)
                    {

                        float att_1 = saturate(dot(float3((as_type<float>((kernelContext_53->lights_0[o_14 + 8U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 9U]))), (as_type<float>((kernelContext_53->lights_0[o_14 + 10U])))), - wiL_7) * (as_type<float>((kernelContext_53->lights_0[o_14 + 11U]))) + (as_type<float>((kernelContext_53->lights_0[o_14 + 12U]))));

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
                float c_14 = dot(n_21, wiL_7);
                if(c_14 > 0.0f)
                {

#line 2854
                    bool _S658 = occluded_0(p_19, wiL_7, uc_1 - 0.0010000000474974513f, kernelContext_53);


                    if(alive_0)
                    {

#line 2857
                        haveShadow_0 = _S433;

#line 2857
                    }
                    else
                    {

#line 2857
                        haveShadow_0 = false;

#line 2857
                    }
                    bool _S659 = !_S658;

#line 2858
                    if(_S659)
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
                        float3 _S660 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2860
                        thread Surface_0 _S661 = surf_3;

#line 2860
                        Lobes_0 _S662 = evalLobes_0(&_S661, woL_8, _S660, kernelContext_53);

#line 2860
                        thread Lobes_0 l_8 = _S662;
                        float3 _S663 = (&l_8)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2861
                        (&l_8)->diffuse_0 = _S663;
                        float3 cd_1 = thr_4 * _S663 * w_11 * float3(neeSurfaceScale_0) ;
                        float3 cs_2 = thr_4 * (&l_8)->specular_1 * w_11 * float3(neeSurfaceScale_0) ;
                        if(_S659)
                        {

#line 2864
                            _S580 = !virt_0;

#line 2864
                        }
                        else
                        {

#line 2864
                            _S580 = false;

#line 2864
                        }

#line 2864
                        if(_S580)
                        {

#line 2864
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_1 + cs_2, cd_1, cs_2, kernelContext_53);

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
                            if(_S658)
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
                            uint _S664 = kernelContext_53->lights_0[o_14 + 13U];

#line 2871
                            float3 _S665 = float3(c_14) ;

#line 2871
                            float3 _S666 = cd_1 / _S665;

#line 2871
                            float3 _S667 = cs_2 / _S665;

#line 2871
                            if(_S658)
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
                            if(_S658)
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
                            addSlot_0(pixel_10, _S664, _S666, _S667, wiL_7, pTree_0, pEnvCat_0, kernelContext_53);
                            if(_S659)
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
                                addLightGroup_0(pixel_10, kernelContext_53->lights_0[o_14 + 17U], cd_1 + cs_2, kernelContext_53);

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
                        _S580 = transmission_2 > 0.0f;

#line 2877
                    }
                    else
                    {

#line 2877
                        _S580 = false;

#line 2877
                    }

#line 2877
                    if(_S580)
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
                        ok_1 = _S540 >= 0.0020000000949949026f;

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
                        bool _S668 = occluded_0(offsetRayT_0(hit_2, - ng_2, _S447), wiL_7, uc_1 - 0.0010000000474974513f, kernelContext_53);


                        if(!_S668)
                        {
                            float3 _S669 = float3(dot(wiL_7, T_2), dot(wiL_7, B_2), c_14);

#line 2882
                            thread Surface_0 _S670 = surf_3;

#line 2882
                            float3 _S671 = evalTransmissive_0(&_S670, woL_8, _S669);
                            float3 ct_2 = thr_4 * _S671 * w_11 * float3(neeSurfaceScale_0) ;
                            if(any(ct_2 > _S532))
                            {

#line 2885
                                if(_S433)
                                {

#line 2885
                                    cls_6 = 2U;

#line 2885
                                }
                                else
                                {

#line 2885
                                    cls_6 = cls_5;

#line 2885
                                }

#line 2885
                                Parts_add_0(&st_2->parts_0, depth_4, cls_6, ct_2, kernelContext_53);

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
                _S579 = reDI_0;

#line 2890
            }
            else
            {

#line 2890
                _S579 = false;

#line 2890
            }

#line 2890
            if(_S579)
            {

#line 2890
                thread Surface_0 _S672 = surf_3;

#line 2890
                RestirPick_0 _S673 = restirDI_0(pixel_10, _S590, objMat_4, p_19, n_21, camDepth_0, &_S672, T_2, B_2, woL_8, &rng_6, kernelContext_53);


                if(_S673.valid_0)
                {


                    uint _S674 = _S673.e_1 - 1U;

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
                    bool _S675 = restirLight_0(_S674, _S590, _S673.x_8, p_19, n_21, &wi_11, &dist_11, &cosi_7, &g_4, &plsa_5, kernelContext_53);


                    bool _S676 = !_S673.occ_0;

#line 2899
                    if(_S676)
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
                        thread Surface_0 _S677 = surf_3;

#line 2901
                        float _S678 = restirMis_0(&_S677, woL_8, wiL_11, plsa_5);

#line 2901
                        thread Surface_0 _S679 = surf_3;

#line 2901
                        Lobes_0 _S680 = evalLobes_0(&_S679, woL_8, wiL_11, kernelContext_53);

#line 2901
                        float3 _S681 = float3((_S678 * _S673.W_0)) ;


                        float3 cd_2 = thr_4 * _S680.diffuse_0 * g_4 * _S681;
                        float3 cs_3 = thr_4 * _S680.specular_1 * g_4 * _S681;
                        if(_S676)
                        {
                            float3 _S682 = cd_2 + cs_3;

#line 2908
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, _S682, cd_2, cs_3, kernelContext_53);
                            if(alive_0)
                            {

#line 2909
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_53->emitters_0[_S674 * 16U + 15U]), _S682, kernelContext_53);

#line 2909
                            }

#line 2906
                        }

#line 2912
                        if(alive_0)
                        {
                            float vv_0 = lum_0(cd_2 + cs_3);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_0;
                            if(_S673.occ_0)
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
                            float3 _S683 = cd_2 / float3(cosi_7) ;

#line 2917
                            float3 _S684 = cs_3 / float3(cosi_7) ;

#line 2917
                            float3 _S685 = wi_11;

#line 2917
                            if(_S673.occ_0)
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
                            if(_S673.occ_0)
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
                            addSlot_0(pixel_10, 3U, _S683, _S684, _S685, us_0, g1_0, kernelContext_53);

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
                _S580 = !reDI_0;

#line 2926
            }
            else
            {

#line 2926
                _S580 = false;

#line 2926
            }

#line 2926
            if(_S580)
            {
                float ue_2 = Rng_next_0(&rng_6);

                if(depth_4 < 2U)
                {

#line 2930
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2930
                }
                else
                {

#line 2931
                    float _S686 = Rng_next_0(&rng_6);

#line 2931
                    float _S687 = Rng_next_0(&rng_6);

#line 2931
                    qLobe_0 = float2(_S686, _S687);

#line 2930
                }


                float ub_1 = qLobe_0.y;

                uint e_4 = sampleAlias_0(kernelContext_53->emitCdf_0, 0U, emitterCount_1, ue_2) * 16U;
                float3 a_10 = float3(kernelContext_53->emitters_0[e_4], kernelContext_53->emitters_0[e_4 + 1U], kernelContext_53->emitters_0[e_4 + 2U]);
                float3 b_4 = float3(kernelContext_53->emitters_0[e_4 + 3U], kernelContext_53->emitters_0[e_4 + 4U], kernelContext_53->emitters_0[e_4 + 5U]);
                float3 cVert_1 = float3(kernelContext_53->emitters_0[e_4 + 6U], kernelContext_53->emitters_0[e_4 + 7U], kernelContext_53->emitters_0[e_4 + 8U]);
                float su_2 = sqrt(qLobe_0.x);


                float3 toL_4 = a_10 * float3((1.0f - su_2))  + b_4 * float3((su_2 * (1.0f - ub_1)))  + cVert_1 * float3((su_2 * ub_1))  - p_19;
                float d2_2 = dot(toL_4, toL_4);
                float dist_12 = sqrt(d2_2);
                float3 wi_12 = toL_4 / float3(dist_12) ;
                float cosi_8 = dot(n_21, wi_12);
                float cosl_2 = dot(normalize(cross(b_4 - a_10, cVert_1 - a_10)), - wi_12);
                uint _S688 = e_4 + 15U;

#line 2948
                float sp_2 = areaSpreadFactor_0(cosl_2, kernelContext_53->emitters_0[_S688]);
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
                    refracted_0 = ((as_type<uint>((kernelContext_53->emitters_0[e_4 + 14U]))) & _S590) != 0U;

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
                    bool _S689 = occluded_0(p_19, wi_12, dist_12 * 0.99900001287460327f, kernelContext_53);


                    if(alive_0)
                    {

#line 2952
                        haveShadow_0 = _S433;

#line 2952
                    }
                    else
                    {

#line 2952
                        haveShadow_0 = false;

#line 2952
                    }
                    bool _S690 = !_S689;

#line 2953
                    bool _S691;

#line 2953
                    if(_S690)
                    {

#line 2953
                        _S691 = true;

#line 2953
                    }
                    else
                    {

#line 2953
                        _S691 = haveShadow_0;

#line 2953
                    }

#line 2953
                    if(_S691)
                    {
                        float pl_6 = (1.0f - envPickP_0) * kernelContext_53->emitters_0[e_4 + 13U] * d2_2 / (kernelContext_53->emitters_0[e_4 + 12U] * cosl_2);
                        float3 wiL_12 = float3(dot(wi_12, T_2), dot(wi_12, B_2), cosi_8);

#line 2956
                        thread Surface_0 _S692 = surf_3;

#line 2956
                        float _S693 = reflectivePdf_0(&_S692, woL_8, wiL_12);

                        if(nrcCut_0)
                        {

#line 2958
                            us_0 = 1.0f;

#line 2958
                        }
                        else
                        {

#line 2958
                            float _S694 = pl_6 * pl_6;

#line 2958
                            us_0 = _S694 / (_S694 + _S693 * _S693);

#line 2958
                        }
                        float3 leE_2 = float3(kernelContext_53->emitters_0[e_4 + 9U], kernelContext_53->emitters_0[e_4 + 10U], kernelContext_53->emitters_0[e_4 + 11U]) * float3(sp_2) ;

#line 2959
                        thread Surface_0 _S695 = surf_3;

#line 2959
                        Lobes_0 _S696 = evalLobes_0(&_S695, woL_8, wiL_12, kernelContext_53);
                        thread Lobes_0 l_9 = _S696;
                        float3 _S697 = (&l_9)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 2961
                        (&l_9)->diffuse_0 = _S697;

#line 2961
                        float3 _S698 = float3(pl_6) ;
                        float3 cd_3 = thr_4 * _S697 * leE_2 / _S698 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_4 = thr_4 * (&l_9)->specular_1 * leE_2 / _S698 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S690)
                        {

#line 2964
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_3 + cs_4, cd_3, cs_4, kernelContext_53);

#line 2964
                        }

                        if(haveShadow_0)
                        {
                            float3 _S699 = cd_3 + cs_4;

#line 2968
                            float vv_1 = lum_0(_S699);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_1;
                            if(_S689)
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
                            float3 _S700 = float3(cosi_8) ;
                            float3 _S701 = cd_3 / _S700;

#line 2971
                            float3 _S702 = cs_4 / _S700;

#line 2971
                            if(_S689)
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
                            if(_S689)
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
                            addSlot_0(pixel_10, 3U, _S701, _S702, wi_12, pTree_0, pEnvCat_0, kernelContext_53);
                            if(_S690)
                            {

#line 2972
                                addLightGroup_0(pixel_10, emitterLightGroup_0(kernelContext_53->emitters_0[_S688]), _S699, kernelContext_53);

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

                if(depth_4 < 2U)
                {

#line 2982
                    qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 2U + depth_4 * 2U);

#line 2982
                }
                else
                {

#line 2983
                    float _S703 = Rng_next_0(&rng_6);

#line 2983
                    float _S704 = Rng_next_0(&rng_6);

#line 2983
                    qLobe_0 = float2(_S703, _S704);

#line 2982
                }

                float e3_2 = Rng_next_0(&rng_6);
                float e4_1 = Rng_next_0(&rng_6);
                thread float pdfE_1;
                thread float3 leE_3;

#line 2987
                float3 _S705 = envSample_0(qLobe_0.x, qLobe_0.y, e3_2, e4_1, &pdfE_1, &leE_3, kernelContext_53);

                float cosi_9 = dot(n_21, _S705);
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
                    bool _S706 = occluded_0(p_19, _S705, 1.00000001504746622e+30f, kernelContext_53);


                    if(alive_0)
                    {

#line 2993
                        haveShadow_0 = _S433;

#line 2993
                    }
                    else
                    {

#line 2993
                        haveShadow_0 = false;

#line 2993
                    }
                    bool _S707 = !_S706;

#line 2994
                    if(_S707)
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
                        float3 wiL_13 = float3(dot(_S705, T_2), dot(_S705, B_2), cosi_9);

#line 2997
                        thread Surface_0 _S708 = surf_3;

#line 2997
                        float _S709 = reflectivePdf_0(&_S708, woL_8, wiL_13);

                        if(nrcCut_0)
                        {

#line 2999
                            us_0 = 1.0f;

#line 2999
                        }
                        else
                        {

#line 2999
                            float _S710 = pl_7 * pl_7;

#line 2999
                            us_0 = _S710 / (_S710 + _S709 * _S709);

#line 2999
                        }

#line 2999
                        thread Surface_0 _S711 = surf_3;

#line 2999
                        Lobes_0 _S712 = evalLobes_0(&_S711, woL_8, wiL_13, kernelContext_53);
                        thread Lobes_0 l_10 = _S712;
                        float3 _S713 = (&l_10)->diffuse_0 * float3(diffSurfaceShare_0) ;

#line 3001
                        (&l_10)->diffuse_0 = _S713;

#line 3001
                        float3 _S714 = float3(pl_7) ;
                        float3 cd_4 = thr_4 * _S713 * leE_3 / _S714 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        float3 cs_5 = thr_4 * (&l_10)->specular_1 * leE_3 / _S714 * float3(us_0)  * float3(neeSurfaceScale_0) ;
                        if(_S707)
                        {

#line 3004
                            Parts_addLight_0(&st_2->parts_0, depth_4, cls_5, cd_4 + cs_5, cd_4, cs_5, kernelContext_53);

#line 3004
                        }

                        if(haveShadow_0)
                        {
                            float3 _S715 = cd_4 + cs_5;

#line 3008
                            float vv_2 = lum_0(_S715);
                            st_2->visTotal_0 = st_2->visTotal_0 + vv_2;
                            if(_S706)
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
                            if(kernelContext_53->params_0[int(41)] == 0U)
                            {

#line 3011
                                float3 _S716 = float3(cosi_9) ;
                                float3 _S717 = cd_4 / _S716;

#line 3012
                                float3 _S718 = cs_5 / _S716;

#line 3012
                                if(_S706)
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
                                if(_S706)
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
                                addSlot_0(pixel_10, 3U, _S717, _S718, _S705, pTree_0, pEnvCat_0, kernelContext_53);

#line 3011
                            }

                            if(_S707)
                            {

#line 3013
                                addLightGroup_0(pixel_10, kernelContext_53->params_0[int(110)] & 7U, _S715, kernelContext_53);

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

            float3 _S719 = thr_4 * albedo_6 * float3((1.0f - fSel_4)) ;

#line 3024
            float3 _S720 = nrcQuery_0(p_19, n_21, kernelContext_53);

#line 3024
            Parts_add_0(&st_2->parts_0, depth_4, cls_5, _S719 * _S720, kernelContext_53);

#line 3024
            lambda_1 = lambda_2;

#line 3024
            alive_0 = false;

#line 3024
            thr_1 = thr_4;

            break;
        }



        bool _S721 = depth_4 < 2U;
        if(_S721)
        {

#line 3032
            qLobe_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 6U + depth_4 * 2U);

#line 3032
        }
        else
        {

#line 3033
            float _S722 = Rng_next_0(&rng_6);

#line 3033
            float _S723 = Rng_next_0(&rng_6);

#line 3033
            qLobe_0 = float2(_S722, _S723);

#line 3032
        }

        float lobe_0 = qLobe_0.x;

#line 3034
        float2 qBsdf_0;

        if(_S721)
        {

#line 3036
            qBsdf_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 3U + depth_4 * 2U);

#line 3036
        }
        else
        {

#line 3037
            float _S724 = Rng_next_0(&rng_6);

#line 3037
            float _S725 = Rng_next_0(&rng_6);

#line 3037
            qBsdf_0 = float2(_S724, _S725);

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
            _S579 = pSssBranch_0 > 0.0f;

#line 3048
        }
        else
        {

#line 3048
            _S579 = false;

#line 3048
        }

#line 3048
        if(_S579)
        {


            float pBase_0 = (1.0f - (&surf_3)->coatP_0) * (1.0f - (&surf_3)->sheenP_0);
            float pCoat_0 = (&surf_3)->coatP_0;
            float pSheen_0 = (1.0f - (&surf_3)->coatP_0) * (&surf_3)->sheenP_0;
            float pMetal_0 = pBase_0 * metallic_4;
            float _S726 = pBase_0 * (1.0f - metallic_4);

#line 3056
            float pTrans_0 = _S726 * transmission_2;
            float pSpec_0 = _S726 * (1.0f - transmission_2) * fSel_4;
            float uLobe_0 = lobe_0 * max(1.0f - pSssBranch_0, 9.9999997473787516e-05f);
            if(uLobe_0 < ((&surf_3)->coatP_0))
            {
                float3 h_9 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_0 = dot(woL_8, h_9);
                float3 wiL_14 = float3((2.0f * woh_0))  * h_9 - woL_8;
                float _S727 = wiL_14.z;
                float3 _S728 = float3((fresnelDielectric_0(woh_0, 1.5f) / coatF_0 * G1_0(max(_S727, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3065
                ok_0 = _S727 > 0.0f;

#line 3065
                lobeCls_0 = 1U;

#line 3065
                refracted_0 = false;

#line 3065
                wiL_7 = wiL_14;

#line 3065
                w_11 = _S728;

#line 3059
            }
            else
            {

#line 3067
                float _S729 = pCoat_0 + pSheen_0;

#line 3067
                if(uLobe_0 < _S729)
                {
                    float3 wiL_15 = cosineLocal_0(u1_6, u2_6);

                    float _S730 = wiL_15.z;

#line 3071
                    float3 _S731 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S730, normalize(woL_8 + wiL_15).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S730 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3071
                    ok_0 = true;

#line 3071
                    lobeCls_0 = 1U;

#line 3071
                    refracted_0 = false;

#line 3071
                    wiL_7 = wiL_15;

#line 3071
                    w_11 = _S731;

#line 3067
                }
                else
                {



                    float _S732 = _S729 + pMetal_0;

#line 3073
                    if(uLobe_0 < _S732)
                    {
                        float3 h_10 = sampleVndfAniso_0(woL_8, alphaX_1, _S540, u1_6, u2_6);
                        float woh_1 = dot(woL_8, h_10);
                        float3 wiL_16 = float3((2.0f * woh_1))  * h_10 - woL_8;
                        bool _S733 = (wiL_16.z) > 0.0f;
                        float3 _S734 = schlick_0(albedo_6, woh_1);

#line 3079
                        float _S735 = woL_8.z;

#line 3079
                        thread Surface_0 _S736 = surf_3;

#line 3079
                        float3 _S737 = multiscatterFactor_0(&_S736, _S735, kernelContext_53);

#line 3079
                        float3 _S738 = _S734 * _S737 * float3(G1Aniso_0(wiL_16, alphaX_1, _S540))  * float3(coatBaseScale_0) ;

#line 3079
                        ok_0 = _S733;

#line 3079
                        lobeCls_0 = 1U;

#line 3079
                        refracted_0 = false;

#line 3079
                        wiL_7 = wiL_16;

#line 3079
                        w_11 = _S738;

#line 3073
                    }
                    else
                    {

#line 3081
                        float _S739 = _S732 + pTrans_0;

#line 3081
                        if(uLobe_0 < _S739)
                        {
                            float3 h_11 = sampleVndfAniso_0(woL_8, alphaX_1, _S540, u1_6, u2_6);
                            float woh_2 = dot(woL_8, h_11);
                            if(u3_1 < (fresnelDielectric_0(woh_2, eta_3)))
                            {
                                float3 wiL_17 = float3((2.0f * woh_2))  * h_11 - woL_8;

                                float3 _S740 = float3((G1Aniso_0(wiL_17, alphaX_1, _S540) * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3089
                                ok_0 = (wiL_17.z) > 0.0f;

#line 3089
                                lobeCls_0 = 1U;

#line 3089
                                refracted_0 = false;

#line 3089
                                wiL_7 = wiL_17;

#line 3089
                                w_11 = _S740;

#line 3085
                            }
                            else
                            {

#line 3093
                                float r_11 = 1.0f / eta_3;
                                float k_8 = 1.0f - r_11 * r_11 * (1.0f - woh_2 * woh_2);

#line 3094
                                float3 _S741 = float3(r_11) ;
                                float3 wiL_18 = - woL_8 * _S741 + float3((r_11 * woh_2 - sqrt(max(k_8, 0.0f))))  * h_11;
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


                                float3 _S742 = albedo_6 * float3(G1Aniso_0(wiL_18, alphaX_1, _S540))  * _S741 * _S741 * float3((&surf_3)->tComp_0)  * float3(coatBaseScale_0) ;

#line 3099
                                ok_0 = chooseEnv_0;

#line 3099
                                lobeCls_0 = 2U;

#line 3099
                                refracted_0 = true;

#line 3099
                                wiL_7 = wiL_18;

#line 3099
                                w_11 = _S742;

#line 3085
                            }

#line 3081
                        }
                        else
                        {

#line 3102
                            if(uLobe_0 < (_S739 + pSpec_0))
                            {
                                float3 h_12 = sampleVndfAniso_0(woL_8, alphaX_1, _S540, u1_6, u2_6);
                                float woh_3 = dot(woL_8, h_12);
                                float3 wiL_19 = float3((2.0f * woh_3))  * h_12 - woL_8;

                                float3 _S743 = float3((fresnelDielectric_0(woh_3, ior_4) / fSel_4 * G1Aniso_0(wiL_19, alphaX_1, _S540) * coatBaseScale_0)) ;

#line 3108
                                ok_0 = (wiL_19.z) > 0.0f;

#line 3108
                                lobeCls_0 = 1U;

#line 3108
                                wiL_7 = wiL_19;

#line 3108
                                w_11 = _S743;

#line 3102
                            }
                            else
                            {

#line 3112
                                float3 _S744 = cosineLocal_0(u1_6, u2_6);
                                float3 _S745 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3113
                                ok_0 = true;

#line 3113
                                lobeCls_0 = 0U;

#line 3113
                                wiL_7 = _S744;

#line 3113
                                w_11 = _S745;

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
                if(_S721)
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
                    qLayer_0 = r2Qmc_0(sampleIdx_1, qmcPixelSeed_0, 7U + depth_4 * 2U);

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
                    if(_S721)
                    {

#line 3126
                        uc_1 = qLayer_0.x;

#line 3126
                    }
                    else
                    {

#line 3126
                        float _S746 = Rng_next_0(&rng_6);

#line 3126
                        uc_1 = _S746;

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
                    if(_S721)
                    {

#line 3127
                        us_0 = qLayer_0.y;

#line 3127
                    }
                    else
                    {

#line 3127
                        float _S747 = Rng_next_0(&rng_6);

#line 3127
                        us_0 = _S747;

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
                float3 h_13 = sampleVndf_0(woL_8, (&surf_3)->coatAlpha_0, u1_6, u2_6);
                float woh_4 = dot(woL_8, h_13);
                float3 wiL_20 = float3((2.0f * woh_4))  * h_13 - woL_8;
                float _S748 = wiL_20.z;
                float3 _S749 = float3((fresnelDielectric_0(woh_4, 1.5f) / coatF_0 * G1_0(max(_S748, 0.0f), (&surf_3)->coatAlpha_0))) ;

#line 3135
                ok_0 = _S748 > 0.0f;

#line 3135
                lobeCls_0 = 1U;

#line 3135
                refracted_0 = false;

#line 3135
                wiL_7 = wiL_20;

#line 3135
                w_11 = _S749;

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

                    float _S750 = wiL_21.z;

#line 3142
                    float3 _S751 = (&surf_3)->sheenColor_0 * float3(sheenCore_0(woL_8.z, _S750, normalize(woL_8 + wiL_21).z, (&surf_3)->sheenAlpha_0))  * float3(3.1415927410125732f)  / float3((_S750 * (&surf_3)->sheenP_0))  * float3(coatBaseScale_0) ;

#line 3142
                    ok_0 = true;

#line 3142
                    lobeCls_0 = 1U;

#line 3142
                    refracted_0 = false;

#line 3142
                    wiL_7 = wiL_21;

#line 3142
                    w_11 = _S751;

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
                            wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S540, u1_6, u2_6);

#line 3146
                        }
                        else
                        {

#line 3146
                            wiL_7 = sampleVndf_0(woL_8, _S540, u1_6, u2_6);

#line 3146
                        }
                        float woh_5 = dot(woL_8, wiL_7);
                        float3 wiL_22 = float3((2.0f * woh_5))  * wiL_7 - woL_8;
                        float _S752 = wiL_22.z;

#line 3149
                        bool _S753 = _S752 > 0.0f;
                        float3 fM_0 = schlick_0(albedo_6, woh_5);
                        if(layeredBsdfCompiled_0)
                        {

#line 3151
                            _S580 = ((&surf_3)->iridescence_0) > 0.0f;

#line 3151
                        }
                        else
                        {

#line 3151
                            _S580 = false;

#line 3151
                        }

#line 3151
                        if(_S580)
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
                            g1_0 = G1Aniso_0(wiL_22, alphaX_1, _S540);

#line 3153
                        }
                        else
                        {

#line 3153
                            g1_0 = G1_0(max(_S752, 0.0f), _S540);

#line 3153
                        }
                        float _S754 = woL_8.z;

#line 3154
                        thread Surface_0 _S755 = surf_3;

#line 3154
                        float3 _S756 = multiscatterFactor_0(&_S755, _S754, kernelContext_53);

#line 3154
                        float3 _S757 = w_11 * _S756 * float3(g1_0)  * float3(coatBaseScale_0) ;

#line 3154
                        ok_0 = _S753;

#line 3154
                        lobeCls_0 = 1U;

#line 3154
                        refracted_0 = false;

#line 3154
                        wiL_7 = wiL_22;

#line 3154
                        w_11 = _S757;

#line 3144
                    }
                    else
                    {

#line 3156
                        if(transmissionCompiled_0)
                        {

#line 3156
                            _S580 = lobe_0 < (metallic_4 + (1.0f - metallic_4) * transmission_2);

#line 3156
                        }
                        else
                        {

#line 3156
                            _S580 = false;

#line 3156
                        }

#line 3156
                        if(_S580)
                        {
                            if(layeredBsdfCompiled_0)
                            {

#line 3158
                                wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S540, u1_6, u2_6);

#line 3158
                            }
                            else
                            {

#line 3158
                                wiL_7 = sampleVndf_0(woL_8, _S540, u1_6, u2_6);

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
                                float _S758 = wiL_23.z;

#line 3167
                                bool _S759 = _S758 > 0.0f;
                                if(layeredBsdfCompiled_0)
                                {

#line 3168
                                    g1_0 = G1Aniso_0(wiL_23, alphaX_1, _S540);

#line 3168
                                }
                                else
                                {

#line 3168
                                    g1_0 = G1_0(max(_S758, 0.0f), _S540);

#line 3168
                                }
                                float3 _S760 = w_11 / float3(max(fDie_0, 9.9999997473787516e-05f))  * float3((g1_0 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3169
                                ok_1 = _S759;

#line 3169
                                lobeCls_0 = 1U;

#line 3169
                                refracted_0 = false;

#line 3169
                                wiL_8 = wiL_23;

#line 3169
                                w_12 = _S760;

#line 3164
                            }
                            else
                            {

#line 3173
                                float r_12 = 1.0f / eta_3;
                                float k_9 = 1.0f - r_12 * r_12 * (1.0f - woh_6 * woh_6);
                                float3 wiL_24 = - woL_8 * float3(r_12)  + float3((r_12 * woh_6 - sqrt(max(k_9, 0.0f))))  * wiL_7;
                                float _S761 = wiL_24.z;

#line 3176
                                if(_S761 < 0.0f)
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
                                    g1_0 = G1Aniso_0(wiL_24, alphaX_1, _S540);

#line 3180
                                }
                                else
                                {

#line 3180
                                    g1_0 = G1_0(max(abs(_S761), 0.0f), _S540);

#line 3180
                                }
                                float3 _S762 = albedo_6 * ((float3(1.0f)  - w_11) / float3(max(1.0f - fDie_0, 9.9999997473787516e-05f)) ) * float3((g1_0 * r_12 * r_12 * (&surf_3)->tComp_0 * coatBaseScale_0)) ;

#line 3181
                                lobeCls_0 = 2U;

#line 3181
                                refracted_0 = true;

#line 3181
                                wiL_8 = wiL_24;

#line 3181
                                w_12 = _S762;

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
                                    wiL_7 = sampleVndfAniso_0(woL_8, alphaX_1, _S540, u1_6, u2_6);

#line 3186
                                }
                                else
                                {

#line 3186
                                    wiL_7 = sampleVndf_0(woL_8, _S540, u1_6, u2_6);

#line 3186
                                }
                                float woh_7 = dot(woL_8, wiL_7);
                                float3 wiL_25 = float3((2.0f * woh_7))  * wiL_7 - woL_8;
                                float _S763 = wiL_25.z;

#line 3189
                                bool _S764 = _S763 > 0.0f;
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
                                    g1_0 = G1Aniso_0(wiL_25, alphaX_1, _S540);

#line 3193
                                }
                                else
                                {

#line 3193
                                    g1_0 = G1_0(max(_S763, 0.0f), _S540);

#line 3193
                                }
                                float3 _S765 = w_11 / float3(max(fSel_4, 9.9999997473787516e-05f))  * float3((g1_0 * coatBaseScale_0)) ;

#line 3194
                                ok_0 = _S764;

#line 3194
                                lobeCls_0 = 1U;

#line 3194
                                wiL_7 = wiL_25;

#line 3194
                                w_11 = _S765;

#line 3184
                            }
                            else
                            {

#line 3198
                                float3 _S766 = cosineLocal_0(u1_6, u2_6);
                                float3 _S767 = albedo_6 * float3((diffMsScale_0 * coatBaseScale_0)) ;

#line 3199
                                ok_0 = true;

#line 3199
                                lobeCls_0 = 0U;

#line 3199
                                wiL_7 = _S766;

#line 3199
                                w_11 = _S767;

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
        if(_S433)
        {

#line 3205
            cls_6 = lobeCls_0;

#line 3205
        }
        else
        {

#line 3205
            cls_6 = cls_5;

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
            thread Surface_0 _S768 = surf_3;

#line 3208
            float _S769 = reflectivePdf_0(&_S768, woL_8, wiL_7);

#line 3208
            uc_1 = _S769;

#line 3208
        }

#line 3208
        st_2->qPrev_0 = uc_1;
        st_2->prevInst_0 = _S431 + 1U;

        float3 dir_6 = normalize(float3(wiL_7.x)  * T_2 + float3(wiL_7.y)  * B_2 + float3(wiL_7.z)  * n_21);

        float side_0 = dot(dir_6, ng_2);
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
            dir_5 = dir_6;

#line 3214
            cls_5 = cls_6;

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
            wiL_8 = p_19;

#line 3216
        }
        else
        {

#line 3216
            wiL_8 = offsetRayT_0(hit_2, - ng_2, _S447);

#line 3216
        }
        float3 thr_6 = thr_4 * w_11;

        if(depth_4 >= (kernelContext_53->params_0)[int(82)])
        {
            float pr_1 = clamp(max(thr_6.x, max(thr_6.y, thr_6.z)), 0.05000000074505806f, 0.94999998807907104f);
            float _S770 = Rng_next_0(&rng_6);

#line 3222
            if(_S770 > pr_1)
            {

#line 3222
                org_5 = wiL_8;

#line 3222
                dir_5 = dir_6;

#line 3222
                cls_5 = cls_6;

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
        uint _S771 = once_0 + 1U;

#line 1913
        cls_5 = cls_6;

#line 1913
        dir_5 = dir_6;

#line 1913
        org_5 = wiL_8;

#line 1913
        lambda_1 = lambda_2;

#line 1913
        once_0 = _S771;

#line 1913
    }

#line 3227
    st_2->rng_0 = (&rng_6)->state_0;
    st_2->org_0 = org_5;
    st_2->dir_0 = dir_5;
    st_2->thr_0 = thr_1;
    st_2->cls_0 = cls_5;
    st_2->lambda_0 = lambda_1;
    if(depth_4 == 0U)
    {

#line 3233
        _S419 = st_2->gi_0;

#line 3233
    }
    else
    {

#line 3233
        _S419 = false;

#line 3233
    }

#line 3233
    if(_S419)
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
            *(kernelContext_53->restir_0+(so_2 + 15U + k_7)) = thr_1[k_7];
            *(kernelContext_53->restir_0+(so_2 + 18U + k_7)) = (&st_2->parts_0)->total_0[k_7];

#line 3237
            k_7 = k_7 + 1U;

#line 3237
        }

#line 3242
        *(kernelContext_53->restir_0+(so_2 + 21U)) = st_2->qPrev_0;

#line 3233
    }

#line 3244
    return alive_0;
}

bool shadePath_0(PathState_0 thread* st_3, const Hit_0 thread* hq_1, uint depth_5, uint pixel_11, uint sampleIdx_2, KernelContext_0 thread* kernelContext_54)
{
    thread ShadowRay_0 unusedShadow_0;

#line 3249
    bool _S772 = shadePathCore_0(st_3, hq_1, depth_5, pixel_11, sampleIdx_2, &unusedShadow_0, kernelContext_54);
    return _S772;
}


#line 3276
float3 giFinish_0(float3 pathTotal_0, uint pixel_12, KernelContext_0 thread* kernelContext_55)
{
    uint co_3 = restirBase_0(pixel_12, kernelContext_55->params_0[int(6)] & 1U);
    uint so_3 = restirScratch_0(pixel_12);
    float wsum_5 = *(kernelContext_55->restir_0+so_3);
    float m_1 = *(kernelContext_55->restir_0+(so_3 + 1U)) + 1.0f;
    float _S773 = *(kernelContext_55->restir_0+(so_3 + 2U));
    float3 _S774 = float3(*(kernelContext_55->restir_0+(so_3 + 3U)), *(kernelContext_55->restir_0+(so_3 + 4U)), *(kernelContext_55->restir_0+(so_3 + 5U)));
    float3 _S775 = float3(*(kernelContext_55->restir_0+(so_3 + 6U)), *(kernelContext_55->restir_0+(so_3 + 7U)), *(kernelContext_55->restir_0+(so_3 + 8U)));
    float3 _S776 = float3(*(kernelContext_55->restir_0+(so_3 + 9U)), *(kernelContext_55->restir_0+(so_3 + 10U)), *(kernelContext_55->restir_0+(so_3 + 11U)));
    float3 _S777 = float3(*(kernelContext_55->restir_0+(so_3 + 12U)), *(kernelContext_55->restir_0+(so_3 + 13U)), *(kernelContext_55->restir_0+(so_3 + 14U)));
    float _S778 = *(kernelContext_55->restir_0+(so_3 + 15U));

#line 3287
    float _S779 = *(kernelContext_55->restir_0+(so_3 + 16U));

#line 3287
    float _S780 = *(kernelContext_55->restir_0+(so_3 + 17U));
    float3 d0_0 = float3(*(kernelContext_55->restir_0+(so_3 + 18U)), *(kernelContext_55->restir_0+(so_3 + 19U)), *(kernelContext_55->restir_0+(so_3 + 20U)));
    float qPrev_1 = *(kernelContext_55->restir_0+(so_3 + 21U));

#line 3289
    bool own_0;
    if((as_type<uint>((*(kernelContext_55->restir_0+(so_3 + 22U))))) != 0U)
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
            (&r_13)->state_0 = pcg_0(pixel_12 ^ (pcg_0(kernelContext_55->params_0[int(6)] * 2246822507U + 4660U + kernelContext_55->params_0[int(43)] * 1759714724U)));
            float _S781 = Rng_next_0(&r_13);

#line 3303
            if((_S781 * wsum_7) < wOwn_0)
            {


                float3 _S782 = float3(*(kernelContext_55->restir_0+(co_3 + 16U)), *(kernelContext_55->restir_0+(co_3 + 17U)), *(kernelContext_55->restir_0+(co_3 + 18U)));
                float3 _S783 = float3(*(kernelContext_55->restir_0+(co_3 + 19U)), *(kernelContext_55->restir_0+(co_3 + 20U)), *(kernelContext_55->restir_0+(co_3 + 21U)));
                if(_S778 > 9.9999997473787516e-05f)
                {

#line 3309
                    pSel_2 = giTotal_0.x / _S778;

#line 3309
                }
                else
                {

#line 3309
                    pSel_2 = 0.0f;

#line 3309
                }

#line 3309
                if(_S779 > 9.9999997473787516e-05f)
                {

#line 3309
                    wsum_6 = giTotal_0.y / _S779;

#line 3309
                }
                else
                {

#line 3309
                    wsum_6 = 0.0f;

#line 3309
                }

#line 3309
                if(_S780 > 9.9999997473787516e-05f)
                {

#line 3309
                    W_1 = giTotal_0.z / _S780;

#line 3309
                }
                else
                {

#line 3309
                    W_1 = 0.0f;

#line 3309
                }

#line 3309
                float3 _S784 = float3(pSel_2, wsum_6, W_1);

#line 3309
                pSel_2 = pOwn_0;

#line 3309
                lSel_2 = _S784;

#line 3309
                cSel_2 = cOwn_0;

#line 3309
                xSel_2 = _S782;

#line 3309
                nSel_2 = _S783;

#line 3303
            }
            else
            {

#line 3303
                pSel_2 = _S773;

#line 3303
                lSel_2 = _S777;

#line 3303
                cSel_2 = _S774;

#line 3303
                xSel_2 = _S775;

#line 3303
                nSel_2 = _S776;

#line 3303
            }

#line 3303
            wsum_6 = wsum_7;

#line 3297
        }
        else
        {

#line 3297
            pSel_2 = _S773;

#line 3297
            lSel_2 = _S777;

#line 3297
            cSel_2 = _S774;

#line 3297
            xSel_2 = _S775;

#line 3297
            nSel_2 = _S776;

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
        pSel_2 = _S773;

#line 3314
        lSel_2 = _S777;

#line 3314
        cSel_2 = _S774;

#line 3314
        xSel_2 = _S775;

#line 3314
        nSel_2 = _S776;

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


        float3 _S785 = float3(0.0f) ;

#line 3324
        W_1 = 0.0f;

#line 3324
        lSel_2 = _S785;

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
        *(kernelContext_55->restir_0+(co_3 + 16U + k_10)) = xSel_2[k_10];
        *(kernelContext_55->restir_0+(co_3 + 19U + k_10)) = nSel_2[k_10];
        *(kernelContext_55->restir_0+(co_3 + 22U + k_10)) = lSel_2[k_10];

#line 3327
        k_10 = k_10 + 1U;

#line 3327
    }

#line 3333
    *(kernelContext_55->restir_0+(co_3 + 25U)) = W_1;
    *(kernelContext_55->restir_0+(co_3 + 26U)) = m_1;
    float device* _S786 = kernelContext_55->restir_0+(co_3 + 27U);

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
    *_S786 = (as_type<float>((k_10)));
    return result_2;
}



void finishPathInto_0(const PathState_0 thread* st_4, uint pixel_13, float3 thread* accRad_0, KernelContext_0 thread* kernelContext_56)
{

#line 3341
    Parts_0 _S787 = st_4->parts_0;

#line 3341
    float visLit_1;


    if(lightingCompiled_0)
    {

#line 3344
        visLit_1 = st_4->visLit_0;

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
        visTotal_1 = st_4->visTotal_0;

#line 3345
    }
    else
    {

#line 3345
        visTotal_1 = 0.0f;

#line 3345
    }

#line 3345
    float3 _S788 = (&st_4->parts_0)->total_0;

#line 3345
    bool _S789;

    if(restirCompiled_0)
    {

#line 3347
        _S789 = st_4->gi_0;

#line 3347
    }
    else
    {

#line 3347
        _S789 = false;

#line 3347
    }

#line 3347
    float3 radiance_0;

#line 3347
    if(_S789)
    {


        if((st_4->lambda_0) >= 0.0f)
        {

#line 3352
            *(kernelContext_56->restir_0+(restirScratch_0(pixel_13) + 22U)) = (as_type<float>((0U)));

#line 3351
        }

#line 3351
        float3 _S790 = giFinish_0(_S788, pixel_13, kernelContext_56);

#line 3351
        radiance_0 = _S790;

#line 3347
    }
    else
    {

#line 3347
        radiance_0 = _S788;

#line 3347
    }

#line 3355
    if(any(isnan(radiance_0)))
    {

#line 3355
        _S789 = true;

#line 3355
    }
    else
    {

#line 3355
        _S789 = any(isinf(radiance_0));

#line 3355
    }

#line 3355
    Parts_0 parts_1;

#line 3355
    if(_S789)
    {
        float3 _S791 = float3(0.0f) ;
        if(lightingCompiled_0)
        {

#line 3358
            (&parts_1)->total_0 = _S791;

#line 3358
            (&parts_1)->directDiffuse_0 = _S791;

#line 3358
            (&parts_1)->indirectDiffuse_0 = _S791;

#line 3358
            (&parts_1)->specular_0 = _S791;

#line 3358
            (&parts_1)->transmission_0 = _S791;

#line 3358
            (&parts_1)->emission_0 = _S791;

#line 3358
            visLit_1 = 0.0f;

#line 3358
            visTotal_1 = 0.0f;

#line 3358
        }
        else
        {

#line 3358
            parts_1 = _S787;

#line 3358
        }

#line 3358
        radiance_0 = _S791;

#line 3355
    }
    else
    {

#line 3355
        parts_1 = _S787;

#line 3355
    }

#line 3366
    *accRad_0 = *accRad_0 + radiance_0;
    if(kernelContext_56->params_0[int(32)] != 0U)
    {
        float l_11 = lum_0(radiance_0);
        uint _S792 = 3U * pixel_13;

#line 3370
        float device* _S793 = kernelContext_56->pixelStats_0+_S792;

#line 3370
        *_S793 = *_S793 + 1.0f;
        float device* _S794 = kernelContext_56->pixelStats_0+(_S792 + 1U);

#line 3371
        *_S794 = *_S794 + l_11;
        float device* _S795 = kernelContext_56->pixelStats_0+(_S792 + 2U);

#line 3372
        *_S795 = *_S795 + l_11 * l_11;

#line 3367
    }

#line 3375
    if(lightingCompiled_0)
    {

#line 3375
        _S789 = kernelContext_56->params_0[int(28)] != 0U;

#line 3375
    }
    else
    {

#line 3375
        _S789 = false;

#line 3375
    }

#line 3375
    if(_S789)
    {
        uint lo_1 = 89U * pixel_13;

#line 3343
        Parts_0 _S796 = parts_1;

#line 3378
        float3 _S797 = float3(0.0f) ;

#line 3378
        if(any((parts_1.directDiffuse_0) != _S797))
        {
            float device* _S798 = kernelContext_56->lighting_0+lo_1;

#line 3380
            *_S798 = *_S798 + _S796.directDiffuse_0.x;
            float device* _S799 = kernelContext_56->lighting_0+(lo_1 + 1U);

#line 3381
            *_S799 = *_S799 + _S796.directDiffuse_0.y;
            float device* _S800 = kernelContext_56->lighting_0+(lo_1 + 2U);

#line 3382
            *_S800 = *_S800 + _S796.directDiffuse_0.z;

#line 3378
        }

#line 3343
        Parts_0 _S801 = parts_1;

#line 3384
        if(any((parts_1.indirectDiffuse_0) != _S797))
        {
            float device* _S802 = kernelContext_56->lighting_0+(lo_1 + 3U);

#line 3386
            *_S802 = *_S802 + _S801.indirectDiffuse_0.x;
            float device* _S803 = kernelContext_56->lighting_0+(lo_1 + 4U);

#line 3387
            *_S803 = *_S803 + _S801.indirectDiffuse_0.y;
            float device* _S804 = kernelContext_56->lighting_0+(lo_1 + 5U);

#line 3388
            *_S804 = *_S804 + _S801.indirectDiffuse_0.z;

#line 3384
        }

#line 3343
        Parts_0 _S805 = parts_1;

#line 3390
        if(any((parts_1.specular_0) != _S797))
        {
            float device* _S806 = kernelContext_56->lighting_0+(lo_1 + 6U);

#line 3392
            *_S806 = *_S806 + _S805.specular_0.x;
            float device* _S807 = kernelContext_56->lighting_0+(lo_1 + 7U);

#line 3393
            *_S807 = *_S807 + _S805.specular_0.y;
            float device* _S808 = kernelContext_56->lighting_0+(lo_1 + 8U);

#line 3394
            *_S808 = *_S808 + _S805.specular_0.z;

#line 3390
        }

#line 3343
        Parts_0 _S809 = parts_1;

#line 3396
        if(any((parts_1.transmission_0) != _S797))
        {
            float device* _S810 = kernelContext_56->lighting_0+(lo_1 + 9U);

#line 3398
            *_S810 = *_S810 + _S809.transmission_0.x;
            float device* _S811 = kernelContext_56->lighting_0+(lo_1 + 10U);

#line 3399
            *_S811 = *_S811 + _S809.transmission_0.y;
            float device* _S812 = kernelContext_56->lighting_0+(lo_1 + 11U);

#line 3400
            *_S812 = *_S812 + _S809.transmission_0.z;

#line 3396
        }

#line 3343
        Parts_0 _S813 = parts_1;

#line 3402
        if(any((parts_1.emission_0) != _S797))
        {
            float device* _S814 = kernelContext_56->lighting_0+(lo_1 + 12U);

#line 3404
            *_S814 = *_S814 + _S813.emission_0.x;
            float device* _S815 = kernelContext_56->lighting_0+(lo_1 + 13U);

#line 3405
            *_S815 = *_S815 + _S813.emission_0.y;
            float device* _S816 = kernelContext_56->lighting_0+(lo_1 + 14U);

#line 3406
            *_S816 = *_S816 + _S813.emission_0.z;

#line 3402
        }

#line 3408
        if(visLit_1 != 0.0f)
        {

#line 3409
            float device* _S817 = kernelContext_56->lighting_0+(lo_1 + 15U);

#line 3409
            *_S817 = *_S817 + visLit_1;

#line 3408
        }

        if(visTotal_1 != 0.0f)
        {

#line 3411
            float device* _S818 = kernelContext_56->lighting_0+(lo_1 + 16U);

#line 3411
            *_S818 = *_S818 + visTotal_1;

#line 3410
        }

#line 3375
    }

#line 3413
    return;
}


#line 9 "shaders/pathtrace.slang"
[[kernel]] void pathtrace(uint3 tid_0 [[thread_position_in_grid]], uint device* params_1 [[buffer(7)]], float device* accum_1 [[buffer(8)]], float device* pixelStats_1 [[buffer(18)]], metal::raytracing::acceleration_structure<metal::raytracing::instancing> scene_1 [[buffer(1)]], float device* restir_2 [[buffer(19)]], float device* lighting_1 [[buffer(17)]], float device* envPixels_1 [[buffer(11)]], uint device* instances_1 [[buffer(4)]], uint device* indices_1 [[buffer(3)]], float device* positions_1 [[buffer(2)]], float device* materials_1 [[buffer(5)]], float device* uvs_1 [[buffer(14)]], uint device* texInfo_1 [[buffer(15)]], TexHeap_default_0 constant* texHeap_1 [[buffer(0)]], uint device* lights_1 [[buffer(6)]], float device* vnormals_1 [[buffer(16)]], float device* emitters_1 [[buffer(9)]], float device* emitCdf_1 [[buffer(10)]], float device* envMarginal_1 [[buffer(12)]], float device* envCond_1 [[buffer(13)]])
{

#line 9
    thread KernelContext_0 kernelContext_57;

#line 9
    (&kernelContext_57)->params_0 = params_1;

#line 9
    (&kernelContext_57)->accum_0 = accum_1;

#line 9
    (&kernelContext_57)->pixelStats_0 = pixelStats_1;

#line 9
    (&kernelContext_57)->scene_0 = scene_1;

#line 9
    (&kernelContext_57)->restir_0 = restir_2;

#line 9
    (&kernelContext_57)->lighting_0 = lighting_1;

#line 9
    (&kernelContext_57)->envPixels_0 = envPixels_1;

#line 9
    (&kernelContext_57)->instances_0 = instances_1;

#line 9
    (&kernelContext_57)->indices_0 = indices_1;

#line 9
    (&kernelContext_57)->positions_0 = positions_1;

#line 9
    (&kernelContext_57)->materials_0 = materials_1;

#line 9
    (&kernelContext_57)->uvs_0 = uvs_1;

#line 9
    (&kernelContext_57)->texInfo_0 = texInfo_1;

#line 9
    (&kernelContext_57)->texHeap_0 = texHeap_1;

#line 9
    (&kernelContext_57)->lights_0 = lights_1;

#line 9
    (&kernelContext_57)->vnormals_0 = vnormals_1;

#line 9
    (&kernelContext_57)->emitters_0 = emitters_1;

#line 9
    (&kernelContext_57)->emitCdf_0 = emitCdf_1;

#line 9
    (&kernelContext_57)->envMarginal_0 = envMarginal_1;

#line 9
    (&kernelContext_57)->envCond_0 = envCond_1;

    uint _S819 = tid_0.x;

#line 11
    bool ran_0;

#line 11
    if(_S819 >= params_1[int(0)])
    {

#line 11
        ran_0 = true;

#line 11
    }
    else
    {

#line 11
        ran_0 = (tid_0.y) >= ((&kernelContext_57)->params_0)[int(1)];

#line 11
    }

#line 11
    if(ran_0)
    {

#line 12
        return;
    }

#line 13
    uint _S820 = tid_0.y;

#line 13
    uint pixel_14 = _S820 * (&kernelContext_57)->params_0[int(0)] + _S819;
    uint o_15 = 3U * pixel_14;
    uint _S821 = o_15 + 1U;

#line 15
    uint _S822 = o_15 + 2U;

#line 15
    thread float3 accRad_1 = float3(*((&kernelContext_57)->accum_0+o_15), *((&kernelContext_57)->accum_0+_S821), *((&kernelContext_57)->accum_0+_S822));

#line 15
    ran_0 = false;

#line 15
    uint k_11 = 0U;

    for(;;)
    {

#line 17
        if(k_11 < ((&kernelContext_57)->params_0)[int(35)])
        {
        }
        else
        {

#line 17
            break;
        }

#line 17
        bool _S823;

        if((&kernelContext_57)->params_0[int(32)] != 0U)
        {

#line 19
            bool _S824 = pixelActive_0(pixel_14, &kernelContext_57);

#line 19
            _S823 = !_S824;

#line 19
        }
        else
        {

#line 19
            _S823 = false;

#line 19
        }

#line 19
        if(_S823)
        {

#line 20
            break;
        }

#line 21
        uint sampleIdx_3 = (&kernelContext_57)->params_0[int(6)] + k_11;

#line 21
        PathState_0 _S825 = generatePathFor_0(_S819, _S820, sampleIdx_3, &kernelContext_57);
        thread PathState_0 st_5 = _S825;

#line 22
        uint depth_6 = 0U;
        for(;;)
        {

#line 23
            if(depth_6 < ((&kernelContext_57)->params_0)[int(7)])
            {
            }
            else
            {

#line 23
                break;
            }

#line 23
            Hit_0 h_14;

            if(depth_6 == 0U)
            {

#line 25
                Hit_0 _S826 = tracePrimary_0((&st_5)->org_0, (&st_5)->dir_0, &kernelContext_57);

#line 25
                h_14 = _S826;

#line 25
            }
            else
            {

#line 25
                Hit_0 _S827 = traceBounce_0((&st_5)->org_0, (&st_5)->dir_0, (&st_5)->cls_0, &kernelContext_57);

#line 25
                h_14 = _S827;

#line 25
            }

#line 25
            thread Hit_0 _S828 = h_14;

#line 25
            bool _S829 = shadePath_0(&st_5, &_S828, depth_6, pixel_14, sampleIdx_3, &kernelContext_57);
            if(!_S829)
            {

#line 27
                break;
            }

#line 23
            depth_6 = depth_6 + 1U;

#line 23
        }

#line 23
        thread PathState_0 _S830 = st_5;

#line 23
        finishPathInto_0(&_S830, pixel_14, &accRad_1, &kernelContext_57);

#line 17
        uint _S831 = k_11 + 1U;

#line 17
        ran_0 = true;

#line 17
        k_11 = _S831;

#line 17
    }

#line 32
    if(ran_0)
    {
        *((&kernelContext_57)->accum_0+o_15) = accRad_1.x;
        *((&kernelContext_57)->accum_0+_S821) = accRad_1.y;
        *((&kernelContext_57)->accum_0+_S822) = accRad_1.z;

#line 32
    }

#line 38
    return;
}

